local M = ...

local strings = {}
local language = 'en'

local function flatten(tbl, prefix, out)
    for key, value in pairs(tbl) do
        local path = prefix and ('%s.%s'):format(prefix, key) or tostring(key)
        if type(value) == 'table' then
            flatten(value, path, out)
        else
            out[path] = tostring(value)
        end
    end
end

function M.load(lang)
    language = lang or GetConvar('fxkit:locale', 'en')
    strings = {}
    local raw = LoadResourceFile(fxkit.resource, ('locales/%s.json'):format(language))
    if not raw then
        fxkit.log.warn('locale file locales/%s.json not found in %s', language, fxkit.resource)
        return false
    end
    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then
        fxkit.log.error('locale file locales/%s.json is not valid json', language)
        return false
    end
    flatten(data, nil, strings)
    return true
end

function M.t(key, vars)
    local text = strings[key]
    if not text then
        return key
    end
    if vars then
        text = text:gsub('{(%w+)}', function(name)
            local value = vars[name]
            if value == nil then
                return ('{%s}'):format(name)
            end
            return tostring(value)
        end)
    end
    return text
end

function M.has(key)
    return strings[key] ~= nil
end

function M.language()
    return language
end

function M.set(key, value)
    strings[key] = tostring(value)
end
