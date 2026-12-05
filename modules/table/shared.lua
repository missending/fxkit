local M = ...

function M.deepClone(value)
    if type(value) ~= 'table' then
        return value
    end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = M.deepClone(v)
    end
    return setmetatable(copy, getmetatable(value))
end

function M.merge(target, source, deep)
    for k, v in pairs(source) do
        if deep and type(v) == 'table' and type(target[k]) == 'table' then
            M.merge(target[k], v, true)
        else
            target[k] = v
        end
    end
    return target
end

function M.contains(tbl, value)
    for _, v in pairs(tbl) do
        if v == value then
            return true
        end
    end
    return false
end

function M.find(tbl, predicate)
    for k, v in pairs(tbl) do
        if predicate(v, k) then
            return v, k
        end
    end
    return nil
end

function M.map(tbl, fn)
    local result = {}
    for k, v in pairs(tbl) do
        result[k] = fn(v, k)
    end
    return result
end

function M.filter(tbl, predicate)
    local result = {}
    for i, v in ipairs(tbl) do
        if predicate(v, i) then
            result[#result + 1] = v
        end
    end
    return result
end

function M.keys(tbl)
    local result = {}
    for k in pairs(tbl) do
        result[#result + 1] = k
    end
    return result
end

function M.count(tbl)
    local n = 0
    for _ in pairs(tbl) do
        n = n + 1
    end
    return n
end

function M.isEmpty(tbl)
    return next(tbl) == nil
end

function M.freeze(tbl)
    return setmetatable({}, {
        __index = tbl,
        __newindex = function(_, k)
            error(('attempt to modify frozen table (key %s)'):format(tostring(k)), 2)
        end,
        __pairs = function()
            return pairs(tbl)
        end,
        __len = function()
            return #tbl
        end,
    })
end
