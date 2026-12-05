local M = ...

local embedColors = { trace = 9807270, debug = 3447003, info = 7506394, warn = 16776960, error = 15158332 }
local webhook
local minLevel = M.levels.error
local queue = {}
local scheduled = false
local schedule

local function flush()
    scheduled = false
    if #queue == 0 or not webhook then return end
    local batch = {}
    for i = 1, math.min(#queue, 10) do
        batch[i] = table.remove(queue, 1)
    end
    PerformHttpRequest(webhook, function(status)
        if status ~= 200 and status ~= 204 then
            print(('[fxkit] webhook request failed with status %s'):format(tostring(status)))
        end
    end, 'POST', json.encode({ embeds = batch }), { ['Content-Type'] = 'application/json' })
    if #queue > 0 then
        schedule()
    end
end

schedule = function()
    if scheduled then return end
    scheduled = true
    SetTimeout(5000, flush)
end

M.addSink(function(level, prefix, message)
    if not webhook or M.levels[level] < minLevel then return end
    queue[#queue + 1] = {
        title = level:upper(),
        description = message,
        color = embedColors[level],
        footer = { text = prefix },
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    }
    schedule()
end)

function M.setWebhook(url, level)
    if url ~= nil and type(url) ~= 'string' then
        error('webhook url must be a string or nil', 2)
    end
    webhook = url
    if level then
        if not M.levels[level] then
            error(('unknown log level "%s"'):format(tostring(level)), 2)
        end
        minLevel = M.levels[level]
    end
end

function M.flushWebhook()
    flush()
end
