local M = ...

local zones = {}
local counter = 0

local Zone = {}
Zone.__index = Zone

function Zone:remove()
    zones[self.id] = nil
    self.removed = true
end

local function register(kind, opts, contains)
    counter = counter + 1
    local zone = setmetatable({
        id = counter,
        kind = kind,
        name = opts.name or ('%s_%d'):format(kind, counter),
        data = opts.data,
        coords = opts.coords,
        contains = contains,
    }, Zone)
    zones[zone.id] = zone
    return zone
end

local function requireVector(value, field)
    if type(value) ~= 'table' and type(value) ~= 'vector3' then
        error(('zone: %s must be a vector3'):format(field), 3)
    end
    if type(value.x) ~= 'number' or type(value.y) ~= 'number' or type(value.z) ~= 'number' then
        error(('zone: %s must be a vector3'):format(field), 3)
    end
end

function M.sphere(opts)
    requireVector(opts.coords, 'coords')
    if type(opts.radius) ~= 'number' or opts.radius <= 0 then
        error('zone: radius must be a positive number', 2)
    end
    local center = opts.coords
    local radius = opts.radius
    local zone = register('sphere', opts, function(_, point)
        local dx = point.x - center.x
        local dy = point.y - center.y
        local dz = point.z - center.z
        return dx * dx + dy * dy + dz * dz <= radius * radius
    end)
    zone.radius = radius
    return zone
end

function M.box(opts)
    requireVector(opts.coords, 'coords')
    requireVector(opts.size, 'size')
    local center = opts.coords
    local half = { x = opts.size.x / 2, y = opts.size.y / 2, z = opts.size.z / 2 }
    local rad = -math.rad(opts.rotation or 0)
    local cos, sin = math.cos(rad), math.sin(rad)
    local zone = register('box', opts, function(_, point)
        local dx = point.x - center.x
        local dy = point.y - center.y
        local lx = dx * cos - dy * sin
        local ly = dx * sin + dy * cos
        return math.abs(lx) <= half.x and math.abs(ly) <= half.y and math.abs(point.z - center.z) <= half.z
    end)
    zone.size = opts.size
    zone.rotation = opts.rotation or 0
    return zone
end

function M.poly(opts)
    if type(opts.points) ~= 'table' or #opts.points < 3 then
        error('zone: poly needs at least 3 points', 2)
    end
    local points = opts.points
    local minZ, maxZ = opts.minZ, opts.maxZ
    local sumX, sumY, sumZ = 0, 0, 0
    for _, point in ipairs(points) do
        if type(point.x) ~= 'number' or type(point.y) ~= 'number' then
            error('zone: poly points must have x and y', 2)
        end
        sumX = sumX + point.x
        sumY = sumY + point.y
        sumZ = sumZ + (point.z or 0)
    end
    local count = #points
    opts.coords = opts.coords or { x = sumX / count, y = sumY / count, z = sumZ / count }
    local zone = register('poly', opts, function(_, point)
        if minZ and point.z < minZ then return false end
        if maxZ and point.z > maxZ then return false end
        local inside = false
        local j = count
        for i = 1, count do
            local a, b = points[i], points[j]
            if (a.y > point.y) ~= (b.y > point.y) then
                local x = (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x
                if point.x < x then
                    inside = not inside
                end
            end
            j = i
        end
        return inside
    end)
    zone.points = points
    zone.minZ = minZ
    zone.maxZ = maxZ
    return zone
end

function M.get(id)
    return zones[id]
end

function M.getAll()
    return zones
end

function M.at(point)
    local result = {}
    for _, zone in pairs(zones) do
        if zone:contains(point) then
            result[#result + 1] = zone
        end
    end
    return result
end

function M.removeAll()
    for id, zone in pairs(zones) do
        zone.removed = true
        zones[id] = nil
    end
end

M.Zone = Zone
