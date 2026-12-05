RegisterNetEvent('fxkit:notify', function(message, kind)
    local colors = { error = { 220, 80, 80 }, success = { 80, 200, 120 }, warning = { 230, 180, 60 } }
    TriggerEvent('chat:addMessage', {
        color = colors[kind] or { 120, 160, 255 },
        args = { 'Server', tostring(message) },
    })
end)

exports('getVersion', function()
    return fxkit.version
end)
