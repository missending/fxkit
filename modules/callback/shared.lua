local M = ...

M.timeout = 10000
M.rateLimit = 50

local pending = {}
local counter = 0

function M.request(name)
    counter = counter + 1
    local id = counter
    local p = promise.new()
    pending[id] = p
    SetTimeout(M.timeout, function()
        if pending[id] then
            pending[id] = nil
            p:reject(('callback %s timed out'):format(name))
        end
    end)
    return id, p
end

function M.settle(id, ok, ...)
    local p = pending[id]
    if not p then return end
    pending[id] = nil
    if ok then
        p:resolve(table.pack(...))
    else
        p:reject(select(1, ...) or 'callback failed')
    end
end

function M.wait(p)
    local results = Citizen.Await(p)
    return table.unpack(results, 1, results.n)
end

function M.deliver(cb, p)
    CreateThread(function()
        local results = table.pack(pcall(M.wait, p))
        if results[1] then
            cb(table.unpack(results, 2, results.n))
        else
            fxkit.log.error('%s', results[2])
        end
    end)
end
