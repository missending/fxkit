exports('getVersion', function()
    return fxkit.version
end)

exports('getFramework', function()
    return fxkit.framework.name
end)

RegisterCommand('fxkit', function(src)
    if src ~= 0 then return end
    print(('fxkit %s | framework: %s | log level: %s'):format(fxkit.version, fxkit.framework.name, fxkit.log.getLevel()))
end, true)
