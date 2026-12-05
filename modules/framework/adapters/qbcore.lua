local function core()
    return exports['qb-core']:GetCoreObject()
end

local function job(data)
    local current = data.job or {}
    local grade = current.grade or {}
    return { name = current.name or 'unemployed', grade = grade.level or 0, label = current.label or 'Unemployed' }
end

if IsDuplicityVersion() then
    local function wrap(src, player)
        local info = player.PlayerData.charinfo or {}
        return {
            source = src,
            identifier = player.PlayerData.citizenid,
            name = ('%s %s'):format(info.firstname or '', info.lastname or ''),
            getMoney = function(_, account)
                return player.Functions.GetMoney(account) or 0
            end,
            addMoney = function(_, account, amount, reason)
                return player.Functions.AddMoney(account, amount, reason) == true
            end,
            removeMoney = function(_, account, amount, reason)
                return player.Functions.RemoveMoney(account, amount, reason) == true
            end,
            getJob = function()
                return job(core().Functions.GetPlayer(src).PlayerData)
            end,
            hasItem = function(_, name, count)
                local item = player.Functions.GetItemByName(name)
                return item ~= nil and (item.amount or 0) >= (count or 1)
            end,
            addItem = function(_, name, count, metadata)
                return player.Functions.AddItem(name, count or 1, false, metadata) == true
            end,
            removeItem = function(_, name, count)
                return player.Functions.RemoveItem(name, count or 1) == true
            end,
            notify = function(_, message, kind)
                TriggerClientEvent('QBCore:Notify', src, message, kind or 'primary')
            end,
        }
    end

    return {
        getPlayer = function(src)
            local player = core().Functions.GetPlayer(src)
            if not player then return nil end
            return wrap(src, player)
        end,
        getPlayerByIdentifier = function(identifier)
            local player = core().Functions.GetPlayerByCitizenId(identifier)
            if not player then return nil end
            return wrap(player.PlayerData.source, player)
        end,
        getPlayers = function()
            return core().Functions.GetPlayers()
        end,
        bind = function(framework)
            RegisterNetEvent('QBCore:Server:PlayerLoaded', function(player)
                framework.emitLoaded(player.PlayerData.source)
            end)
        end,
    }
end

return {
    getPlayerData = function()
        local data = core().Functions.GetPlayerData()
        local info = data.charinfo or {}
        local money = data.money or {}
        return {
            identifier = data.citizenid,
            name = ('%s %s'):format(info.firstname or '', info.lastname or ''),
            job = job(data),
            money = { cash = money.cash or 0, bank = money.bank or 0 },
        }
    end,
    isLoaded = function()
        return LocalPlayer.state.isLoggedIn == true
    end,
    notify = function(message, kind)
        core().Functions.Notify(message, kind == 'info' and 'primary' or kind)
    end,
    bind = function(framework)
        RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
            framework.emitLoaded()
        end)
        RegisterNetEvent('QBCore:Client:OnJobUpdate', function(data)
            framework.emitJobUpdate(job({ job = data }))
        end)
    end,
}
