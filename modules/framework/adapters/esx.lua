local function core()
    return exports.es_extended:getSharedObject()
end

local accounts = { cash = 'money', bank = 'bank' }

local function job(data)
    local current = data or {}
    return { name = current.name or 'unemployed', grade = current.grade or 0, label = current.label or 'Unemployed' }
end

if IsDuplicityVersion() then
    local function wrap(src, xPlayer)
        return {
            source = src,
            identifier = xPlayer.identifier,
            name = xPlayer.getName(),
            getMoney = function(_, account)
                local entry = xPlayer.getAccount(accounts[account] or account)
                return entry and entry.money or 0
            end,
            addMoney = function(_, account, amount, reason)
                xPlayer.addAccountMoney(accounts[account] or account, amount, reason)
                return true
            end,
            removeMoney = function(_, account, amount, reason)
                local entry = xPlayer.getAccount(accounts[account] or account)
                if not entry or entry.money < amount then
                    return false
                end
                xPlayer.removeAccountMoney(accounts[account] or account, amount, reason)
                return true
            end,
            getJob = function()
                return job(xPlayer.getJob())
            end,
            hasItem = function(_, name, count)
                local item = xPlayer.getInventoryItem(name)
                return item ~= nil and (item.count or 0) >= (count or 1)
            end,
            addItem = function(_, name, count, metadata)
                if xPlayer.canCarryItem and not xPlayer.canCarryItem(name, count or 1) then
                    return false
                end
                xPlayer.addInventoryItem(name, count or 1, metadata)
                return true
            end,
            removeItem = function(_, name, count)
                local item = xPlayer.getInventoryItem(name)
                if not item or (item.count or 0) < (count or 1) then
                    return false
                end
                xPlayer.removeInventoryItem(name, count or 1)
                return true
            end,
            notify = function(_, message, kind)
                xPlayer.showNotification(message, kind)
            end,
        }
    end

    return {
        getPlayer = function(src)
            local xPlayer = core().GetPlayerFromId(src)
            if not xPlayer then return nil end
            return wrap(src, xPlayer)
        end,
        getPlayerByIdentifier = function(identifier)
            local xPlayer = core().GetPlayerFromIdentifier(identifier)
            if not xPlayer then return nil end
            return wrap(xPlayer.source, xPlayer)
        end,
        getPlayers = function()
            local result = {}
            for i, xPlayer in ipairs(core().GetExtendedPlayers()) do
                result[i] = xPlayer.source
            end
            return result
        end,
        bind = function(framework)
            RegisterNetEvent('esx:playerLoaded', function(src)
                framework.emitLoaded(src)
            end)
        end,
    }
end

return {
    getPlayerData = function()
        local data = core().GetPlayerData()
        local cash, bank = 0, 0
        for _, account in ipairs(data.accounts or {}) do
            if account.name == 'money' then cash = account.money end
            if account.name == 'bank' then bank = account.money end
        end
        return {
            identifier = data.identifier,
            name = data.name or GetPlayerName(PlayerId()),
            job = job(data.job),
            money = { cash = cash, bank = bank },
        }
    end,
    isLoaded = function()
        return core().IsPlayerLoaded()
    end,
    notify = function(message, kind)
        core().ShowNotification(message, kind)
    end,
    bind = function(framework)
        RegisterNetEvent('esx:playerLoaded', function()
            framework.emitLoaded()
        end)
        RegisterNetEvent('esx:setJob', function(data)
            framework.emitJobUpdate(job(data))
        end)
    end,
}
