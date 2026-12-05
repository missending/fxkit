local M = ...

local function isVector(value, components)
    local kind = type(value)
    if kind == 'vector3' then return components == 3 end
    if kind == 'vector4' then return components == 4 end
    if kind ~= 'table' then return false end
    if type(value.x) ~= 'number' or type(value.y) ~= 'number' or type(value.z) ~= 'number' then
        return false
    end
    if components == 4 then
        return type(value.w) == 'number'
    end
    return value.w == nil
end

local function describe(value)
    local kind = type(value)
    if kind == 'table' then
        if isVector(value, 3) then return 'vector3' end
        if isVector(value, 4) then return 'vector4' end
    end
    return kind
end

local function matchesType(value, expected)
    if expected == 'any' then return true end
    if expected == 'number' then return type(value) == 'number' end
    if expected == 'integer' then return type(value) == 'number' and value % 1 == 0 end
    if expected == 'vector3' then return isVector(value, 3) end
    if expected == 'vector4' then return isVector(value, 4) end
    if expected == 'table' then return type(value) == 'table' and not isVector(value, 3) and not isVector(value, 4) end
    return type(value) == expected
end

local function size(value)
    if type(value) == 'string' then return #value end
    if type(value) == 'number' then return value end
    if type(value) == 'table' then
        local count = 0
        for _ in pairs(value) do count = count + 1 end
        return count
    end
    return nil
end

local function normalize(schema)
    if type(schema) ~= 'table' then
        error('schema must be a table', 3)
    end
    if schema.type == nil and schema.fields == nil and schema.items == nil then
        return { type = 'table', fields = schema }
    end
    if schema.type == nil then
        schema.type = 'table'
    end
    return schema
end

local check

local function checkFields(value, node, path, errors)
    for key, fieldNode in pairs(node.fields) do
        local childPath = path == '' and tostring(key) or ('%s.%s'):format(path, key)
        local fixed = check(value[key], fieldNode, childPath, errors)
        if fixed ~= nil and value[key] == nil then
            value[key] = fixed
        end
    end
    if node.strict then
        for key in pairs(value) do
            if node.fields[key] == nil then
                errors[#errors + 1] = ('%s: unknown field "%s"'):format(path == '' and 'config' or path, tostring(key))
            end
        end
    end
end

local function checkItems(value, node, path, errors)
    for index, item in ipairs(value) do
        local childPath = ('%s[%d]'):format(path, index)
        local fixed = check(item, node.items, childPath, errors)
        if fixed ~= nil and item == nil then
            value[index] = fixed
        end
    end
end

check = function(value, node, path, errors)
    local label = path == '' and 'config' or path
    local expected = node.type or 'any'

    if value == nil then
        if node.default ~= nil then
            if type(node.default) == 'table' then
                return fxkit.table.deepClone(node.default)
            end
            return node.default
        end
        if node.required ~= false then
            errors[#errors + 1] = ('%s: expected %s, got nil'):format(label, expected)
        end
        return nil
    end

    if not matchesType(value, expected) then
        errors[#errors + 1] = ('%s: expected %s, got %s'):format(label, expected, describe(value))
        return nil
    end

    if node.enum then
        local found = false
        for _, allowed in ipairs(node.enum) do
            if allowed == value then
                found = true
                break
            end
        end
        if not found then
            local options = {}
            for i, allowed in ipairs(node.enum) do options[i] = tostring(allowed) end
            errors[#errors + 1] = ('%s: expected one of [%s], got %s'):format(label, table.concat(options, ', '), tostring(value))
            return nil
        end
    end

    local measured = size(value)
    if node.min ~= nil and measured ~= nil and measured < node.min then
        errors[#errors + 1] = ('%s: must be at least %s, got %s'):format(label, node.min, measured)
    end
    if node.max ~= nil and measured ~= nil and measured > node.max then
        errors[#errors + 1] = ('%s: must be at most %s, got %s'):format(label, node.max, measured)
    end

    if node.pattern and type(value) == 'string' and not value:match(node.pattern) then
        errors[#errors + 1] = ('%s: "%s" does not match pattern %s'):format(label, value, node.pattern)
    end

    if node.items and type(value) == 'table' then
        checkItems(value, node, label, errors)
    end

    if node.fields and type(value) == 'table' then
        checkFields(value, node, path, errors)
    end

    if node.custom then
        local ok, message = node.custom(value)
        if not ok then
            errors[#errors + 1] = ('%s: %s'):format(label, message or 'failed custom validation')
        end
    end

    return nil
end

function M.validate(cfg, schema)
    local errors = {}
    check(cfg, normalize(schema), '', errors)
    return #errors == 0, errors
end

function M.apply(cfg, schema)
    local ok, errors = M.validate(cfg, schema)
    if not ok then
        error(('invalid config:\n  %s'):format(table.concat(errors, '\n  ')), 2)
    end
    return cfg
end

function M.load(name, schema)
    name = name or 'Config'
    local cfg = _ENV[name]
    if type(cfg) ~= 'table' then
        error(('config global "%s" not found in resource %s'):format(name, fxkit.resource), 2)
    end
    return M.apply(cfg, schema)
end
