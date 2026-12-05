describe('framework', function()
    it('defaults to standalone', function()
        local fx = S.loadSide('server')
        expect(fx.framework.name).toBe('standalone')
        expect(fx.framework.is('standalone')).toBeTruthy()
    end)

    it('detects running frameworks', function()
        S.resources['qb-core'] = 'started'
        expect(S.loadSide('server').framework.name).toBe('qbcore')
        S.resources['qb-core'] = 'stopped'
        S.resources['es_extended'] = 'started'
        expect(S.loadSide('server').framework.name).toBe('esx')
        S.resources['es_extended'] = nil
        S.resources['ox_core'] = 'started'
        expect(S.loadSide('client').framework.name).toBe('ox')
    end)

    it('honours the convar override and warns on unknown names', function()
        S.resources['qb-core'] = 'started'
        S.convars['fxkit:framework'] = 'esx'
        expect(S.loadSide('server').framework.name).toBe('esx')
        S.convars['fxkit:framework'] = 'bananas'
        expect(S.loadSide('server').framework.name).toBe('qbcore')
        expect(S.printed('unknown framework "bananas"')).toBeTruthy()
    end)

    it('accepts a custom adapter', function()
        local fx = S.loadSide('server')
        fx.framework.use('mine', {
            getPlayer = function(src)
                return { source = src, identifier = 'custom:' .. src }
            end,
        })
        expect(fx.framework.name).toBe('mine')
        expect(fx.framework.getPlayer(3).identifier).toBe('custom:3')
        expect(fx.framework.getPlayerByIdentifier('x')).toBeNil()
        expect(S.printed('does not implement getPlayerByIdentifier')).toBeTruthy()
    end)

    it('catches adapter errors', function()
        local fx = S.loadSide('server')
        fx.framework.use('broken', {
            getPlayer = function()
                error('exports missing')
            end,
        })
        expect(fx.framework.getPlayer(1)).toBeNil()
        expect(S.printed('framework.getPlayer failed')).toBeTruthy()
    end)

    it('standalone server tracks money, items and jobs', function()
        local fx = S.loadSide('server')
        S.identifiers[1] = { 'steam:1', 'license:abc' }
        local player = fx.framework.getPlayer(1)
        expect(player.identifier).toBe('license:abc')
        expect(player.name).toBe('Player1')
        expect(player:getMoney('cash')).toBe(0)
        expect(player:addMoney('cash', 500)).toBeTruthy()
        expect(player:getMoney('cash')).toBe(500)
        expect(player:removeMoney('cash', 600)).toBeFalsy()
        expect(player:removeMoney('cash', 200)).toBeTruthy()
        expect(player:getMoney('cash')).toBe(300)
        expect(player:addMoney('cash', -5)).toBeFalsy()
        expect(player:hasItem('phone')).toBeFalsy()
        player:addItem('phone', 2)
        expect(player:hasItem('phone', 2)).toBeTruthy()
        expect(player:removeItem('phone', 3)).toBeFalsy()
        expect(player:removeItem('phone', 1)).toBeTruthy()
        expect(player:getJob().name).toBe('unemployed')
        player:setJob({ name = 'police', grade = 2, label = 'Police' })
        expect(fx.framework.getPlayer(1):getJob().grade).toBe(2)
        expect(fx.framework.getPlayerByIdentifier('license:abc').source).toBe(1)
        expect(fx.framework.getPlayerByIdentifier('license:zzz')).toBeNil()
        expect(fx.framework.getPlayers()).toEqual({ 1 })
        player:notify('hello', 'success')
        expect(S.lastClientEvent.name).toBe('fxkit:notify')
        expect(S.lastClientEvent.args[1]).toBe('hello')
    end)

    it('returns nil for players that are not connected', function()
        local fx = S.loadSide('server')
        S.names[7] = false
        expect(fx.framework.getPlayer(7)).toBeNil()
        expect(fx.framework.getPlayer('1')).toBeNil()
    end)

    it('standalone client fetches player data through a callback', function()
        local server = S.loadSide('server')
        server.framework.getPlayer(1):addMoney('bank', 1200)
        local client = S.loadSide('client')
        local data = client.framework.getPlayerData()
        expect(data.identifier).toBe('license:1')
        expect(data.money.bank).toBe(1200)
        expect(data.job.name).toBe('unemployed')
    end)

    it('emits loaded and job events', function()
        local server = S.loadSide('server')
        local loadedOnServer
        server.framework.onPlayerLoaded(function(src) loadedOnServer = src end)
        local client = S.loadSide('client')
        local loaded, job = false, nil
        client.framework.onLoaded(function() loaded = true end)
        client.framework.onJobUpdate(function(value) job = value end)
        S.advance(0)
        expect(loaded).toBeTruthy()
        expect(client.framework.isLoaded()).toBeTruthy()
        expect(loadedOnServer).toBe(1)
        server.framework.getPlayer(1):setJob({ name = 'police', grade = 1, label = 'Police' })
        expect(job.name).toBe('police')
        local late = false
        client.framework.onLoaded(function() late = true end)
        expect(late).toBeTruthy()
    end)

    it('tracks drops on the server', function()
        local fx = S.loadSide('server')
        local dropped
        fx.framework.onPlayerDropped(function(src, reason) dropped = { src, reason } end)
        TriggerEvent('playerDropped', 'timeout')
        expect(dropped).toEqual({ 1, 'timeout' })
    end)

    it('loads every bundled adapter on both sides', function()
        for _, name in ipairs({ 'qbcore', 'esx', 'ox', 'standalone' }) do
            for _, side in ipairs({ 'client', 'server' }) do
                S.reset()
                S.side = side
                S.convars['fxkit:framework'] = name
                local fx = S.load()
                expect(fx.framework.name).toBe(name)
                expect(type(fx.framework.adapter.bind)).toBe('function')
            end
        end
    end)
end)
