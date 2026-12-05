# fxkit

Lua utility library for FiveM resources. Works with QBCore, ESX, ox_core or standalone.

## Install

Put the folder in your resources as `fxkit` and add `ensure fxkit` before the resources that use it.

```lua
shared_script '@fxkit/import.lua'
```

## Usage

```lua
Config = fxkit.config.load('Config', {
    Price = { type = 'integer', min = 0 },
    Shop = { type = 'table', fields = { coords = { type = 'vector3' }, radius = { type = 'number', default = 3.0 } } },
})

fxkit.callback.register('shop:buy', function(source)
    local player = fxkit.framework.getPlayer(source)
    if not player then return false, 'no_player' end
    if fxkit.cooldown.isPlayerActive(source, 'buy') then return false, 'cooldown' end
    if not player:removeMoney('cash', Config.Price) then return false, 'money' end
    fxkit.cooldown.player(source, 'buy', 2000)
    player:addItem('water', 1)
    fxkit.log.info('%s bought water', player.name)
    return true
end)
```

```lua
fxkit.zone.sphere({ coords = Config.Shop.coords, radius = Config.Shop.radius })
    :onInside(function()
        if IsControlJustReleased(0, 38) then
            local ok, reason = fxkit.callback.await('shop:buy')
            fxkit.framework.notify(ok and 'Done' or reason, ok and 'success' or 'error')
        end
    end)
```

Modules: callback, cooldown, log, config, zone, framework, locale, table, string, math.

Convars: `fxkit:loglevel`, `fxkit:framework`, `fxkit:locale`.

Run the tests with `lua tests/run.lua`.

MIT
