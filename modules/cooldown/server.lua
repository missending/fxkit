local M = ...

local players = {}

local function bucket(src)
    local entries = players[src]
    if not entries then
        entries = {}
        players[src] = entries
    end
    return entries
end

function M.player(src, key, ms)
    if type(ms) ~= 'number' or ms <= 0 then
        error('cooldown duration must be a positive number', 2)
    end
    bucket(src)[key] = GetGameTimer() + ms
end

function M.playerRemaining(src, key)
    local entries = players[src]
    if not entries then return 0 end
    local expires = entries[key]
    if not expires then return 0 end
    local left = expires - GetGameTimer()
    if left <= 0 then
        entries[key] = nil
        return 0
    end
    return left
end

function M.isPlayerActive(src, key)
    return M.playerRemaining(src, key) > 0
end

function M.clearPlayer(src, key)
    local entries = players[src]
    if not entries then return end
    if key == nil then
        players[src] = nil
    else
        entries[key] = nil
    end
end

AddEventHandler('playerDropped', function()
    players[source] = nil
end)
