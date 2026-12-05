describe('callback', function()
    local function setup()
        local server = S.loadSide('server')
        local scb = S.bind('server', server.callback)
        local client = S.loadSide('client')
        local ccb = S.bind('client', client.callback)
        return scb, ccb
    end

    it('round trips client to server', function()
        local scb, ccb = setup()
        scb.register('add', function(src, a, b)
            return a + b, src
        end)
        local sum, src = ccb.await('add', 2, 3)
        expect(sum).toBe(5)
        expect(src).toBe(1)
    end)

    it('round trips server to client', function()
        local scb, ccb = setup()
        ccb.register('double', function(n)
            return n * 2
        end)
        expect(scb.await('double', 1, 21)).toBe(42)
    end)

    it('times out when nobody answers', function()
        local _, ccb = setup()
        expect(function() ccb.await('missing') end).toThrow('callback missing timed out')
    end)

    it('raises when the server handler errors', function()
        local scb, ccb = setup()
        scb.register('boom', function()
            error('nope')
        end)
        expect(function() ccb.await('boom') end).toThrow('callback boom failed')
        expect(S.printed('callback boom failed')).toBeTruthy()
    end)

    it('drops requests over the rate limit', function()
        local scb, ccb = setup()
        scb.rateLimit = 2
        scb.register('ping', function()
            return 'pong'
        end)
        expect(ccb.await('ping')).toBe('pong')
        expect(ccb.await('ping')).toBe('pong')
        expect(function() ccb.await('ping') end).toThrow('timed out')
        expect(S.printed('rate limit')).toBeTruthy()
        S.advance(1000)
        expect(ccb.await('ping')).toBe('pong')
    end)

    it('delivers trigger results through a callback', function()
        local scb, ccb = setup()
        scb.register('name', function(src)
            return 'Player' .. src
        end)
        local got
        ccb.trigger('name', function(value)
            got = value
        end)
        S.advance(0)
        expect(got).toBe('Player1')
    end)

    it('ignores responses from the wrong source', function()
        local scb, ccb = setup()
        ccb.register('echo', function(v)
            return v
        end)
        S.source = 2
        expect(function() scb.await('echo', 1, 'x') end).toThrow('timed out')
    end)

    it('replaces handlers on re-register', function()
        local scb, ccb = setup()
        scb.register('v', function() return 1 end)
        scb.register('v', function() return 2 end)
        expect(ccb.await('v')).toBe(2)
    end)

    it('rejects non-function handlers', function()
        local scb = setup()
        expect(function() scb.register('x', 'nope') end).toThrow('must be a function')
    end)
end)
