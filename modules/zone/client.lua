local M = ...

local Zone = M.Zone
local running = false
local baseRemove = Zone.remove

function Zone:onEnter(fn)
    self.enterFn = fn
    return self
end

function Zone:onExit(fn)
    self.exitFn = fn
    return self
end

function Zone:onInside(fn)
    self.insideFn = fn
    return self
end

function Zone:isInside()
    return self.inside == true
end

function Zone:remove()
    if self.inside and self.exitFn then
        self.inside = false
        self.exitFn(self)
    end
    baseRemove(self)
end

local function tick()
    local coords = GetEntityCoords(PlayerPedId())
    local fast = false
    for _, zone in pairs(M.getAll()) do
        local inside = zone:contains(coords)
        if inside and not zone.inside then
            zone.inside = true
            if zone.enterFn then zone.enterFn(zone, coords) end
        elseif not inside and zone.inside then
            zone.inside = false
            if zone.exitFn then zone.exitFn(zone, coords) end
        end
        if inside and zone.insideFn then
            fast = true
            zone.insideFn(zone, coords)
        end
    end
    return fast
end

local function start()
    if running then return end
    running = true
    CreateThread(function()
        while running do
            local fast = tick()
            if next(M.getAll()) == nil then
                running = false
                break
            end
            Wait(fast and 0 or 250)
        end
    end)
end

for _, kind in ipairs({ 'sphere', 'box', 'poly' }) do
    local create = M[kind]
    M[kind] = function(opts)
        local zone = create(opts)
        start()
        return zone
    end
end

M.tick = tick
