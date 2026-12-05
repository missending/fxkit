local M = ...

local loadedHandlers = {}
local jobHandlers = {}
local loaded = false

function M.getPlayerData()
    local data = M.call('getPlayerData')
    if type(data) ~= 'table' then
        return { identifier = nil, name = GetPlayerName(PlayerId()), job = { name = 'unemployed', grade = 0, label = 'Unemployed' }, money = { cash = 0, bank = 0 } }
    end
    data.job = data.job or { name = 'unemployed', grade = 0, label = 'Unemployed' }
    data.money = data.money or { cash = 0, bank = 0 }
    return data
end

function M.isLoaded()
    if loaded then return true end
    local result = M.call('isLoaded')
    return result == true
end

function M.onLoaded(fn)
    loadedHandlers[#loadedHandlers + 1] = fn
    if loaded then
        fn()
    end
end

function M.onJobUpdate(fn)
    jobHandlers[#jobHandlers + 1] = fn
end

function M.notify(message, kind)
    M.call('notify', tostring(message), kind or 'info')
end

function M.emitLoaded()
    loaded = true
    for _, fn in ipairs(loadedHandlers) do
        local ok, err = pcall(fn)
        if not ok then
            fxkit.log.error('onLoaded handler failed: %s', err)
        end
    end
end

function M.emitJobUpdate(job)
    for _, fn in ipairs(jobHandlers) do
        local ok, err = pcall(fn, job)
        if not ok then
            fxkit.log.error('onJobUpdate handler failed: %s', err)
        end
    end
end

local adapter = M.load()
if type(adapter.bind) == 'function' then
    pcall(adapter.bind, M)
end
