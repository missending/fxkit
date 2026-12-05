local log = fxkit.log

log.info('fxkit %s loaded on %s', fxkit.version, fxkit.context)

if fxkit.context == 'server' then
    log.info('framework adapter: %s', fxkit.framework.name)
    log.info('log level: %s', log.getLevel())
end
