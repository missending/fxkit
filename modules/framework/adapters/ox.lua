local function core()
    local ok, Ox = pcall(require, '@ox_core/lib/init')
    if ok and type(Ox) == 'table' then
        return Ox
    end
    return exports.ox_core
end

local function inventory()
    return exports.ox_inventory
end

local function job(player)
    local groups = player and player.getGroups and player.getGroups() or {}
    local name, grade = next(groups)
    return { name = name or 'unemployed', grade = grade or 0, label = name or 'Unemployed' }
end

if IsDuplicityVersion() then
    local function bank(player)
        local ok, account = pcall(function()
            return player.getAccount()
        end)
        if ok and type(account) == 'table' then
            return account
        end
        return nil
    end

    local function wrap(src, player)
        return {
            source = src,
            identifier = tostring(player.charId or player.stateId),
            name = ('%s %s'):format(player.get('firstName') or '', player.get('lastName') or ''),
            getMoney = function(_, account)
                if account == 'cash' then
                    return inventory():GetItemCount(src, 'money') or 0
                end
                local entry = bank(player)
                return entry and entry.balance or 0
            end,
            addMoney = function(_, account, amount)
                if account == 'cash' then
                    return inventory():AddItem(src, 'money', amount) == true
                end
                local entry = bank(player)
                if not entry then return false end
                return entry.addBalance({ amount = amount }) == true
            end,
            removeMoney = function(_, account, amount)
                if account == 'cash' then
                    if (inventory():GetItemCount(src, 'money') or 0) < amount then
                        return false
                    end
                    return inventory():RemoveItem(src, 'money', amount) == true
                end
                local entry = bank(player)
                if not entry or (entry.balance or 0) < amount then return false end
                return entry.removeBalance({ amount = amount }) == true
            end,
            getJob = function()
                return job(player)
            end,
            hasItem = function(_, name, count)
                return (inventory():GetItemCount(src, name) or 0) >= (count or 1)
            end,
            addItem = function(_, name, count, metadata)
                return inventory():AddItem(src, name, count or 1, metadata) == true
            end,
            removeItem = function(_, name, count)
                return inventory():RemoveItem(src, name, count or 1) == true
            end,
            notify = function(_, message, kind)
                TriggerClientEvent('ox_lib:notify', src, { description = message, type = kind or 'inform' })
            end,
        }
    end

    return {
        getPlayer = function(src)
            local player = core().GetPlayer(src)
            if not player then return nil end
            return wrap(src, player)
        end,
        getPlayerByIdentifier = function(identifier)
            local player = core().GetPlayerFromFilter({ charId = tonumber(identifier) })
            if not player then return nil end
            return wrap(player.source, player)
        end,
        getPlayers = function()
            local result = {}
            for i, player in ipairs(core().GetPlayers()) do
                result[i] = player.source
            end
            return result
        end,
        bind = function(framework)
            RegisterNetEvent('ox:playerLoaded', function(src)
                framework.emitLoaded(src)
            end)
        end,
    }
end

return {
    getPlayerData = function()
        local player = core().GetPlayer()
        local cash = 0
        pcall(function()
            cash = inventory():Search('count', 'money') or 0
        end)
        return {
            identifier = tostring(player.charId or player.stateId),
            name = ('%s %s'):format(player.get('firstName') or '', player.get('lastName') or ''),
            job = job(player),
            money = { cash = cash, bank = 0 },
        }
    end,
    isLoaded = function()
        local player = core().GetPlayer()
        return player ~= nil and player.charId ~= nil
    end,
    notify = function(message, kind)
        exports.ox_lib:notify({ description = message, type = kind == 'info' and 'inform' or kind })
    end,
    bind = function(framework)
        RegisterNetEvent('ox:playerLoaded', function()
            framework.emitLoaded()
        end)
        RegisterNetEvent('ox:setGroup', function(name, grade)
            framework.emitJobUpdate({ name = name, grade = grade or 0, label = name })
        end)
    end,
}
