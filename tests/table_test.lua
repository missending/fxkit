describe('table', function()
    it('deep clones', function()
        local fx = S.load()
        local original = { a = { b = { 1, 2 } }, c = 'x' }
        local copy = fx.table.deepClone(original)
        copy.a.b[1] = 99
        expect(original.a.b[1]).toBe(1)
        expect(copy.c).toBe('x')
    end)

    it('merges shallow and deep', function()
        local fx = S.load()
        local target = { a = { x = 1 }, b = 1 }
        fx.table.merge(target, { a = { y = 2 }, b = 2 })
        expect(target.a.x).toBeNil()
        expect(target.b).toBe(2)
        target = { a = { x = 1 } }
        fx.table.merge(target, { a = { y = 2 } }, true)
        expect(target.a).toEqual({ x = 1, y = 2 })
    end)

    it('searches', function()
        local fx = S.load()
        local list = { 3, 5, 8 }
        expect(fx.table.contains(list, 5)).toBeTruthy()
        expect(fx.table.contains(list, 6)).toBeFalsy()
        local value, key = fx.table.find(list, function(v) return v > 4 end)
        expect(value).toBe(5)
        expect(key).toBe(2)
        expect(fx.table.find(list, function() return false end)).toBeNil()
    end)

    it('maps and filters', function()
        local fx = S.load()
        expect(fx.table.map({ 1, 2, 3 }, function(v) return v * 2 end)).toEqual({ 2, 4, 6 })
        expect(fx.table.filter({ 1, 2, 3, 4 }, function(v) return v % 2 == 0 end)).toEqual({ 2, 4 })
    end)

    it('inspects', function()
        local fx = S.load()
        local keys = fx.table.keys({ a = 1, b = 2 })
        table.sort(keys)
        expect(keys).toEqual({ 'a', 'b' })
        expect(fx.table.count({ a = 1, b = 2, 3 })).toBe(3)
        expect(fx.table.isEmpty({})).toBeTruthy()
        expect(fx.table.isEmpty({ 1 })).toBeFalsy()
    end)

    it('freezes', function()
        local fx = S.load()
        local frozen = fx.table.freeze({ a = 1, 'x' })
        expect(frozen.a).toBe(1)
        expect(#frozen).toBe(1)
        expect(function() frozen.a = 2 end).toThrow('frozen')
        local seen = 0
        for _ in pairs(frozen) do seen = seen + 1 end
        expect(seen).toBe(2)
    end)
end)
