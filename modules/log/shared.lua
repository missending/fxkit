local M = ...

local levels = { trace = 1, debug = 2, info = 3, warn = 4, error = 5 }
local colors = { trace = '^8', debug = '^5', info = '^7', warn = '^3', error = '^1' }
local names = { 'trace', 'debug', 'info', 'warn', 'error' }
local sinks = {}
local current = levels[GetConvar('fxkit:loglevel', 'info')] or levels.info

local function format(fmt, ...)
    if select('#', ...) == 0 then
        return tostring(fmt)
    end
    local ok, text = pcall(string.format, tostring(fmt), ...)
    if ok then
        return text
    end
    local parts = { tostring(fmt) }
    for i = 1, select('#', ...) do
        parts[#parts + 1] = tostring(select(i, ...))
    end
    return table.concat(parts, ' ')
end

local function write(prefix, level, fmt, ...)
    if levels[level] < current then return end
    local message = format(fmt, ...)
    print(('[%s] [%s] %s[%s]^7 %s'):format(os.date('%H:%M:%S'), prefix, colors[level], level:upper(), message))
    for i = 1, #sinks do
        sinks[i](level, prefix, message)
    end
end

local function bind(target, prefix)
    for _, level in ipairs(names) do
        target[level] = function(fmt, ...)
            write(prefix, level, fmt, ...)
        end
    end
    return target
end

bind(M, fxkit.resource)

function M.child(prefix)
    return bind({}, ('%s:%s'):format(fxkit.resource, prefix))
end

function M.setLevel(level)
    local value = levels[level]
    if not value then
        error(('unknown log level "%s"'):format(tostring(level)), 2)
    end
    current = value
end

function M.getLevel()
    return names[current]
end

function M.isEnabled(level)
    return levels[level] ~= nil and levels[level] >= current
end

function M.addSink(fn)
    sinks[#sinks + 1] = fn
end

M.levels = levels
