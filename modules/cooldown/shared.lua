local M = ...

local entries = {}

function M.set(key, ms)
    if type(ms) ~= 'number' or ms <= 0 then
        error('cooldown duration must be a positive number', 2)
    end
    entries[key] = GetGameTimer() + ms
end

function M.remaining(key)
    local expires = entries[key]
    if not expires then return 0 end
    local left = expires - GetGameTimer()
    if left <= 0 then
        entries[key] = nil
        return 0
    end
    return left
end

function M.isActive(key)
    return M.remaining(key) > 0
end

function M.clear(key)
    entries[key] = nil
end

function M.clearAll()
    for key in pairs(entries) do
        entries[key] = nil
    end
end
