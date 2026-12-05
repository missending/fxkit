local S = {}

S.root = '.'

local function readFile(path)
    local file = io.open(path, 'rb')
    if not file then return nil end
    local content = file:read('a')
    file:close()
    return content
end

local Vector = {}
Vector.__index = Vector
Vector.__add = function(a, b) return S.vector3(a.x + b.x, a.y + b.y, a.z + b.z) end
Vector.__sub = function(a, b) return S.vector3(a.x - b.x, a.y - b.y, a.z - b.z) end
Vector.__mul = function(a, b)
    if type(b) == 'number' then return S.vector3(a.x * b, a.y * b, a.z * b) end
    return S.vector3(a * b.x, a * b.y, a * b.z)
end
Vector.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z and a.w == b.w end
Vector.__len = function(a) return math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z) end
Vector.__tostring = function(a)
    if a.w then return ('vector4(%s, %s, %s, %s)'):format(a.x, a.y, a.z, a.w) end
    return ('vector3(%s, %s, %s)'):format(a.x, a.y, a.z)
end

function S.vector3(x, y, z)
    return setmetatable({ x = x, y = y, z = z }, Vector)
end

function S.vector4(x, y, z, w)
    return setmetatable({ x = x, y = y, z = z, w = w }, Vector)
end

local Promise = {}
Promise.__index = Promise

function Promise:resolve(value)
    if self.state ~= 'pending' then return end
    self.state = 'resolved'
    self.value = value
end

function Promise:reject(err)
    if self.state ~= 'pending' then return end
    self.state = 'rejected'
    self.value = err
end

local function dispatch(side, name, ...)
    local handlers = S.events[side][name]
    if not handlers then return 0 end
    local previous = S.side
    S.side = side
    for _, fn in ipairs(handlers) do
        fn(...)
    end
    S.side = previous
    return #handlers
end

local function resume(thread)
    local ok, ms = coroutine.resume(thread.co)
    if not ok then
        error(ms, 0)
    end
    if coroutine.status(thread.co) == 'dead' then
        thread.done = true
    else
        thread.wake = S.time + (ms or 0)
    end
end

function S.runDue()
    table.sort(S.timers, function(a, b) return a.at < b.at end)
    local due = {}
    local rest = {}
    for _, timer in ipairs(S.timers) do
        if timer.at <= S.time then due[#due + 1] = timer else rest[#rest + 1] = timer end
    end
    S.timers = rest
    for _, timer in ipairs(due) do
        timer.fn()
    end
    local alive = {}
    for _, thread in ipairs(S.threads) do
        if not thread.done and thread.wake <= S.time then
            resume(thread)
        end
        if not thread.done then alive[#alive + 1] = thread end
    end
    S.threads = alive
end

function S.advance(ms)
    local target = S.time + ms
    while true do
        local nextAt = target
        for _, timer in ipairs(S.timers) do
            if timer.at > S.time and timer.at < nextAt then nextAt = timer.at end
        end
        for _, thread in ipairs(S.threads) do
            if not thread.done and thread.wake > S.time and thread.wake < nextAt then nextAt = thread.wake end
        end
        S.time = nextAt
        S.runDue()
        if S.time >= target then break end
    end
end

function S.flush()
    local snapshot = {}
    for i, timer in ipairs(S.timers) do snapshot[i] = timer end
    table.sort(snapshot, function(a, b) return a.at < b.at end)
    for _, timer in ipairs(snapshot) do
        for i, pending in ipairs(S.timers) do
            if pending == timer then
                table.remove(S.timers, i)
                break
            end
        end
        if timer.at > S.time then S.time = timer.at end
        timer.fn()
    end
end

function S.reset()
    S.side = 'client'
    S.time = 1000
    S.timers = {}
    S.threads = {}
    S.events = { client = {}, server = {} }
    S.output = {}
    S.http = {}
    S.convars = {}
    S.resources = {}
    S.files = {}
    S.players = { '1' }
    S.identifiers = {}
    S.coords = {}
    S.names = {}
    S.resourceName = 'test'
    S.source = 1
    S.exports = {}
    S.sessionStarted = true

    fxkit = nil
    source = nil

    GetGameTimer = function() return S.time end
    GetCurrentResourceName = function() return S.resourceName end
    GetInvokingResource = function() return nil end
    IsDuplicityVersion = function() return S.side == 'server' end
    GetConvar = function(name, default)
        local value = S.convars[name]
        if value == nil then return default end
        return tostring(value)
    end
    GetConvarInt = function(name, default)
        local value = S.convars[name]
        if value == nil then return default end
        return math.tointeger(tonumber(value)) or default
    end
    LoadResourceFile = function(resource, path)
        if resource == 'fxkit' then
            return readFile(('%s/%s'):format(S.root, path))
        end
        return S.files[('%s/%s'):format(resource, path)]
    end
    GetResourceState = function(name)
        return S.resources[name] or 'missing'
    end
    RegisterNetEvent = function(name, fn)
        if fn then AddEventHandler(name, fn) end
    end
    AddEventHandler = function(name, fn)
        local registry = S.events[S.side]
        registry[name] = registry[name] or {}
        table.insert(registry[name], fn)
    end
    TriggerEvent = function(name, ...)
        local previous = source
        source = S.side == 'server' and S.source or nil
        dispatch(S.side, name, ...)
        source = previous
    end
    TriggerServerEvent = function(name, ...)
        local previous = source
        source = S.source
        dispatch('server', name, ...)
        source = previous
    end
    TriggerClientEvent = function(name, target, ...)
        local previous = source
        source = nil
        S.lastClientEvent = { name = name, target = target, args = table.pack(...) }
        dispatch('client', name, ...)
        source = previous
    end
    TriggerLatentClientEvent = function(name, target, _, ...)
        TriggerClientEvent(name, target, ...)
    end
    CreateThread = function(fn)
        table.insert(S.threads, { co = coroutine.create(fn), wake = S.time })
    end
    Wait = function(ms)
        if coroutine.isyieldable() then
            coroutine.yield(ms or 0)
        else
            S.time = S.time + (ms or 0)
        end
    end
    SetTimeout = function(ms, fn)
        table.insert(S.timers, { at = S.time + ms, fn = fn })
    end
    Citizen = {
        CreateThread = CreateThread,
        Wait = Wait,
        SetTimeout = SetTimeout,
        Await = function(p)
            if p.state == 'pending' then S.flush() end
            if p.state == 'pending' then error('await on pending promise', 0) end
            if p.state == 'rejected' then error(p.value, 0) end
            return p.value
        end,
    }
    promise = {
        new = function()
            return setmetatable({ state = 'pending' }, Promise)
        end,
    }
    json = require('json')
    vector3 = S.vector3
    vector4 = S.vector4
    PerformHttpRequest = function(url, cb, method, data, headers)
        table.insert(S.http, { url = url, method = method, body = data, headers = headers })
        if cb then cb(204, '', {}) end
    end
    GetPlayerName = function(src)
        if S.names[src] ~= nil then return S.names[src] end
        if src == 0 then return 'Local' end
        return ('Player%s'):format(src)
    end
    GetPlayerIdentifiers = function(src)
        return S.identifiers[src] or { ('license:%s'):format(src) }
    end
    GetPlayers = function() return S.players end
    PlayerId = function() return 0 end
    PlayerPedId = function() return 1 end
    GetPlayerPed = function(src) return src end
    GetEntityCoords = function(ped) return S.coords[ped] or S.vector3(0, 0, 0) end
    NetworkIsSessionStarted = function() return S.sessionStarted end
    GetHashKey = function(s)
        local hash = 0
        for i = 1, #s do hash = (hash * 31 + s:byte(i)) % 2147483647 end
        return hash
    end
    exports = setmetatable({}, { __index = function(_, k) return S.exports[k] end })
    LocalPlayer = { state = {} }
    RegisterCommand = function() end
    print = function(...)
        local parts = {}
        for i = 1, select('#', ...) do parts[i] = tostring(select(i, ...)) end
        table.insert(S.output, table.concat(parts, '\t'))
    end
end

function S.loadSide(side)
    S.side = side
    fxkit = nil
    dofile(('%s/import.lua'):format(S.root))
    return fxkit
end

function S.load()
    return S.loadSide(S.side)
end

function S.bind(side, tbl)
    return setmetatable({}, {
        __index = function(_, key)
            local value = tbl[key]
            if type(value) ~= 'function' then return value end
            return function(...)
                local previous = S.side
                S.side = side
                local results = table.pack(pcall(value, ...))
                S.side = previous
                if not results[1] then error(results[2], 0) end
                return table.unpack(results, 2, results.n)
            end
        end,
        __newindex = function(_, key, value)
            tbl[key] = value
        end,
    })
end

function S.printed(pattern)
    for _, line in ipairs(S.output) do
        if line:find(pattern) then return true end
    end
    return false
end

return S
