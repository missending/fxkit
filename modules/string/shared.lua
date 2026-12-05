local M = ...

local defaultCharset = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'

function M.trim(s)
    return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

function M.split(s, sep)
    sep = sep or ','
    local parts = {}
    local start = 1
    while true do
        local i, j = s:find(sep, start, true)
        if not i then
            parts[#parts + 1] = s:sub(start)
            break
        end
        parts[#parts + 1] = s:sub(start, i - 1)
        start = j + 1
    end
    return parts
end

function M.startsWith(s, prefix)
    return s:sub(1, #prefix) == prefix
end

function M.endsWith(s, suffix)
    return suffix == '' or s:sub(-#suffix) == suffix
end

function M.random(length, charset)
    charset = charset or defaultCharset
    local out = {}
    for i = 1, length do
        local index = math.random(1, #charset)
        out[i] = charset:sub(index, index)
    end
    return table.concat(out)
end

function M.formatMoney(amount, symbol)
    symbol = symbol or '$'
    local negative = amount < 0
    amount = math.abs(amount)
    local whole = math.floor(amount)
    local fraction = amount - whole
    local digits = tostring(whole)
    local grouped = digits:reverse():gsub('(%d%d%d)', '%1,'):reverse()
    if grouped:sub(1, 1) == ',' then
        grouped = grouped:sub(2)
    end
    if fraction > 0 then
        grouped = grouped .. ('%.2f'):format(fraction):sub(2)
    end
    return ('%s%s%s'):format(negative and '-' or '', symbol, grouped)
end

function M.truncate(s, length, suffix)
    suffix = suffix or '...'
    if #s <= length then
        return s
    end
    return s:sub(1, math.max(length - #suffix, 0)) .. suffix
end

function M.capitalize(s)
    return (s:gsub('^%l', string.upper))
end

function M.padLeft(s, length, char)
    s = tostring(s)
    return string.rep(char or ' ', length - #s) .. s
end
