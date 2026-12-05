local M = ...

local resource = fxkit.resource
local handlers = {}
local expected = {}
local buckets = {}

RegisterNetEvent(('fxkit:cb:res:%s'):format(resource), function(id, ok, ...)
    local src = source
    if expected[id] ~= src then return end
    expected[id] = nil
    M.settle(id, ok, ...)
end)

AddEventHandler('playerDropped', function()
    buckets[source] = nil
end)

local function allowed(src)
    local now = GetGameTimer()
    local bucket = buckets[src]
    if not bucket or now - bucket.start >= 1000 then
        bucket = { start = now, count = 0 }
        buckets[src] = bucket
    end
    bucket.count = bucket.count + 1
    return bucket.count <= M.rateLimit
end

function M.register(name, fn)
    if type(fn) ~= 'function' then
        error(('callback %s: handler must be a function'):format(name), 2)
    end
    local existing = handlers[name] ~= nil
    handlers[name] = fn
    if existing then return end
    RegisterNetEvent(('fxkit:cb:%s'):format(name), function(id, owner, ...)
        local src = source
        if type(id) ~= 'number' or type(owner) ~= 'string' then return end
        if not allowed(src) then
            fxkit.log.warn('dropped callback %s from %s: rate limit exceeded', name, src)
            return
        end
        local results = table.pack(pcall(handlers[name], src, ...))
        if not results[1] then
            fxkit.log.error('callback %s failed: %s', name, results[2])
            results[2] = ('callback %s failed'):format(name)
        end
        TriggerClientEvent(('fxkit:cb:res:%s'):format(owner), src, id, table.unpack(results, 1, results.n))
    end)
end

function M.await(name, src, ...)
    local id, p = M.request(name)
    expected[id] = src
    TriggerClientEvent(('fxkit:cb:%s'):format(name), src, id, resource, ...)
    return M.wait(p)
end

function M.trigger(name, src, cb, ...)
    local id, p = M.request(name)
    expected[id] = src
    TriggerClientEvent(('fxkit:cb:%s'):format(name), src, id, resource, ...)
    M.deliver(cb, p)
end
