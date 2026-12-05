local M = ...

local bundled = {
    { name = 'qbcore', resource = 'qb-core' },
    { name = 'esx', resource = 'es_extended' },
    { name = 'ox', resource = 'ox_core' },
}

local known = { qbcore = true, esx = true, ox = true, standalone = true }
local custom = {}

local function detect()
    local override = GetConvar('fxkit:framework', '')
    if override ~= '' then
        if known[override] or custom[override] then
            return override
        end
        fxkit.log.warn('unknown framework "%s" in convar fxkit:framework, falling back to detection', override)
    end
    for _, entry in ipairs(bundled) do
        if GetResourceState(entry.resource) == 'started' then
            return entry.name
        end
    end
    return 'standalone'
end

function M.use(name, adapter)
    if type(name) ~= 'string' or type(adapter) ~= 'table' then
        error('framework.use(name, adapter) expects a name and an adapter table', 2)
    end
    custom[name] = adapter
    M.name = name
    M.adapter = adapter
end

function M.load()
    if M.adapter then return M.adapter end
    local name = detect()
    local adapter = custom[name]
    if not adapter then
        adapter = fxkit.loadFile(('modules/framework/adapters/%s.lua'):format(name))
    end
    if type(adapter) ~= 'table' then
        error(('fxkit: framework adapter "%s" could not be loaded'):format(name), 0)
    end
    M.name = name
    M.adapter = adapter
    return adapter
end

function M.call(fn, ...)
    local adapter = M.load()
    local impl = adapter[fn]
    if type(impl) ~= 'function' then
        fxkit.log.warn('framework adapter %s does not implement %s', M.name, fn)
        return nil
    end
    local results = table.pack(pcall(impl, ...))
    if not results[1] then
        fxkit.log.error('framework.%s failed: %s', fn, results[2])
        return nil
    end
    return table.unpack(results, 2, results.n)
end

function M.is(name)
    M.load()
    return M.name == name
end

M.load()
