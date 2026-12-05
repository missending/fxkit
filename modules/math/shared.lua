local M = ...

function M.clamp(value, min, max)
    if value < min then return min end
    if value > max then return max end
    return value
end

function M.round(value, decimals)
    if not decimals or decimals <= 0 then
        return math.floor(value + 0.5)
    end
    local factor = 10 ^ decimals
    return math.floor(value * factor + 0.5) / factor
end

function M.lerp(a, b, t)
    return a + (b - a) * t
end

function M.distance(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    local dz = (a.z or 0) - (b.z or 0)
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function M.distance2d(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end

function M.inRange(value, min, max)
    return value >= min and value <= max
end

function M.percent(part, total)
    if total == 0 then return 0 end
    return part / total * 100
end
