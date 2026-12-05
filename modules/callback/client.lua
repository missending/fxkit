local M = ...

local resource = fxkit.resource
local handlers = {}

RegisterNetEvent(('fxkit:cb:res:%s'):format(resource), function(id, ok, ...)
    M.settle(id, ok, ...)
end)

function M.register(name, fn)
    if type(fn) ~= 'function' then
        error(('callback %s: handler must be a function'):format(name), 2)
    end
    local existing = handlers[name] ~= nil
    handlers[name] = fn
    if existing then return end
    RegisterNetEvent(('fxkit:cb:%s'):format(name), function(id, owner, ...)
        local results = table.pack(pcall(handlers[name], ...))
        if not results[1] then
            fxkit.log.error('callback %s failed: %s', name, results[2])
            results[2] = ('callback %s failed'):format(name)
        end
        TriggerServerEvent(('fxkit:cb:res:%s'):format(owner), id, table.unpack(results, 1, results.n))
    end)
end

function M.await(name, ...)
    local id, p = M.request(name)
    TriggerServerEvent(('fxkit:cb:%s'):format(name), id, resource, ...)
    return M.wait(p)
end

function M.trigger(name, cb, ...)
    local id, p = M.request(name)
    TriggerServerEvent(('fxkit:cb:%s'):format(name), id, resource, ...)
    M.deliver(cb, p)
end
