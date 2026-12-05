describe('config', function()
    local schema = {
        Debug = { type = 'boolean', default = false },
        Locale = { type = 'string', default = 'en', pattern = '^%a%a$' },
        Fee = { type = 'integer', min = 0, max = 10000 },
        Mode = { type = 'string', enum = { 'public', 'job' } },
        Spawn = { type = 'vector3' },
        Garages = {
            type = 'table',
            items = {
                type = 'table',
                fields = {
                    label = { type = 'string', min = 1 },
                    coords = { type = 'vector3' },
                    radius = { type = 'number', min = 1, default = 10 },
                },
            },
        },
    }

    local function valid()
        return {
            Fee = 500,
            Mode = 'public',
            Spawn = vector3(1, 2, 3),
            Garages = {
                { label = 'Central', coords = vector3(0, 0, 0), radius = 20 },
                { label = 'North', coords = vector3(5, 5, 5) },
            },
        }
    end

    it('accepts a valid config', function()
        local fx = S.load()
        local ok, errors = fx.config.validate(valid(), schema)
        expect(errors).toEqual({})
        expect(ok).toBeTruthy()
    end)

    it('reports missing required fields', function()
        local fx = S.load()
        local cfg = valid()
        cfg.Fee = nil
        local ok, errors = fx.config.validate(cfg, schema)
        expect(ok).toBeFalsy()
        expect(errors).toContain('Fee: expected integer, got nil')
    end)

    it('reports type mismatches with paths', function()
        local fx = S.load()
        local cfg = valid()
        cfg.Garages[2].coords = 'nope'
        cfg.Spawn = { x = 1, y = 2 }
        local _, errors = fx.config.validate(cfg, schema)
        expect(errors).toContain('Garages[2].coords: expected vector3, got string')
        expect(errors).toContain('Spawn: expected vector3, got table')
    end)

    it('checks enum, min, max, pattern and integer', function()
        local fx = S.load()
        local cfg = valid()
        cfg.Mode = 'private'
        cfg.Fee = 20000
        cfg.Locale = 'english'
        cfg.Garages[1].radius = 0.5
        local _, errors = fx.config.validate(cfg, schema)
        expect(errors).toContain('Mode: expected one of [public, job], got private')
        expect(errors).toContain('Fee: must be at most 10000, got 20000')
        expect(errors).toContain('Locale: "english" does not match pattern ^%a%a$')
        expect(errors).toContain('Garages[1].radius: must be at least 1, got 0.5')
        cfg = valid()
        cfg.Fee = 1.5
        _, errors = fx.config.validate(cfg, schema)
        expect(errors).toContain('Fee: expected integer, got number')
    end)

    it('runs custom validators', function()
        local fx = S.load()
        local ok, errors = fx.config.validate({ Plate = 'ABC' }, {
            Plate = { type = 'string', custom = function(v) return #v == 8, 'plate must be 8 characters' end },
        })
        expect(ok).toBeFalsy()
        expect(errors).toContain('Plate: plate must be 8 characters')
    end)

    it('rejects unknown fields in strict mode', function()
        local fx = S.load()
        local ok, errors = fx.config.validate({ A = 1, B = 2 }, { type = 'table', strict = true, fields = { A = { type = 'number' } } })
        expect(ok).toBeFalsy()
        expect(errors).toContain('config: unknown field "B"')
    end)

    it('applies defaults and returns the config', function()
        local fx = S.load()
        local cfg = fx.config.apply(valid(), schema)
        expect(cfg.Debug).toBe(false)
        expect(cfg.Locale).toBe('en')
        expect(cfg.Garages[2].radius).toBe(10)
        expect(cfg.Garages[1].radius).toBe(20)
    end)

    it('clones table defaults', function()
        local fx = S.load()
        local fallback = { 'car' }
        local a = fx.config.apply({}, { Types = { type = 'table', default = fallback } })
        local b = fx.config.apply({}, { Types = { type = 'table', default = fallback } })
        a.Types[2] = 'bike'
        expect(#b.Types).toBe(1)
        expect(#fallback).toBe(1)
    end)

    it('raises with every problem listed', function()
        local fx = S.load()
        local cfg = valid()
        cfg.Fee = nil
        cfg.Mode = nil
        expect(function() fx.config.apply(cfg, schema) end).toThrow('Fee: expected integer, got nil')
        expect(function() fx.config.apply(cfg, schema) end).toThrow('Mode: expected string, got nil')
    end)

    it('loads a config global', function()
        local fx = S.load()
        Config = valid()
        local cfg = fx.config.load('Config', schema)
        expect(cfg).toBe(Config)
        expect(cfg.Locale).toBe('en')
        Config = nil
        expect(function() fx.config.load('Config', schema) end).toThrow('config global "Config" not found')
    end)

    it('accepts vector4 and any', function()
        local fx = S.load()
        local ok = fx.config.validate({ A = vector4(1, 2, 3, 4), B = 'x' }, { A = { type = 'vector4' }, B = { type = 'any' } })
        expect(ok).toBeTruthy()
        local bad = fx.config.validate({ A = vector3(1, 2, 3) }, { A = { type = 'vector4' } })
        expect(bad).toBeFalsy()
    end)
end)
