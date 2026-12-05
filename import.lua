if fxkit then return end

local resource = GetCurrentResourceName()
local context = IsDuplicityVersion() and 'server' or 'client'
local env = _ENV

local function loadFile(path, ...)
    local chunk = LoadResourceFile('fxkit', path)
    if not chunk then
        return nil, false
    end
    local fn, err = load(chunk, ('@@fxkit/%s'):format(path), 't', env)
    if not fn then
        error(('fxkit: failed to load %s: %s'):format(path, err), 0)
    end
    return fn(...), true
end

local function loadModule(name)
    local mod = {}
    local _, shared = loadFile(('modules/%s/shared.lua'):format(name), mod)
    local _, specific = loadFile(('modules/%s/%s.lua'):format(name, context), mod)
    if not shared and not specific then
        error(('fxkit: unknown module "%s"'):format(name), 0)
    end
    return mod
end

fxkit = setmetatable({
    name = 'fxkit',
    version = '0.1.0',
    context = context,
    resource = resource,
}, {
    __index = function(self, key)
        if type(key) ~= 'string' then
            return nil
        end
        local mod = loadModule(key)
        rawset(self, key, mod)
        return mod
    end,
})

function fxkit.loadFile(path, ...)
    return (loadFile(path, ...))
end

function fxkit.require(name)
    return fxkit[name]
end
