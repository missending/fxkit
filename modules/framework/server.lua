local M = ...

local loadedHandlers = {}
local droppedHandlers = {}

function M.getPlayer(src)
    if type(src) ~= 'number' then return nil end
    return M.call('getPlayer', src)
end

function M.getPlayerByIdentifier(identifier)
    if type(identifier) ~= 'string' then return nil end
    return M.call('getPlayerByIdentifier', identifier)
end

function M.getPlayers()
    local players = M.call('getPlayers')
    if type(players) == 'table' then
        return players
    end
    local result = {}
    for i, src in ipairs(GetPlayers()) do
        result[i] = tonumber(src)
    end
    return result
end

function M.onPlayerLoaded(fn)
    loadedHandlers[#loadedHandlers + 1] = fn
end

function M.onPlayerDropped(fn)
    droppedHandlers[#droppedHandlers + 1] = fn
end

function M.emitLoaded(src)
    for _, fn in ipairs(loadedHandlers) do
        local ok, err = pcall(fn, src)
        if not ok then
            fxkit.log.error('onPlayerLoaded handler failed: %s', err)
        end
    end
end

function M.emitDropped(src, reason)
    for _, fn in ipairs(droppedHandlers) do
        local ok, err = pcall(fn, src, reason)
        if not ok then
            fxkit.log.error('onPlayerDropped handler failed: %s', err)
        end
    end
end

AddEventHandler('playerDropped', function(reason)
    M.emitDropped(source, reason)
end)

local adapter = M.load()
if type(adapter.bind) == 'function' then
    pcall(adapter.bind, M)
end
