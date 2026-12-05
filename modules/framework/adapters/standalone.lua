local defaultJob = { name = 'unemployed', grade = 0, label = 'Unemployed' }

if IsDuplicityVersion() then
    local wallets = {}
    local inventories = {}
    local jobs = {}

    local function identifierOf(src)
        for _, id in ipairs(GetPlayerIdentifiers(src)) do
            if id:sub(1, 8) == 'license:' then
                return id
            end
        end
        return ('player:%s'):format(src)
    end

    local function wallet(identifier)
        local entry = wallets[identifier]
        if not entry then
            entry = { cash = 0, bank = 0 }
            wallets[identifier] = entry
        end
        return entry
    end

    local function bag(identifier)
        local entry = inventories[identifier]
        if not entry then
            entry = {}
            inventories[identifier] = entry
        end
        return entry
    end

    local function wrap(src)
        local identifier = identifierOf(src)
        return {
            source = src,
            identifier = identifier,
            name = GetPlayerName(src),
            getMoney = function(_, account)
                return wallet(identifier)[account] or 0
            end,
            addMoney = function(_, account, amount)
                if type(amount) ~= 'number' or amount < 0 then return false end
                local entry = wallet(identifier)
                entry[account] = (entry[account] or 0) + amount
                return true
            end,
            removeMoney = function(_, account, amount)
                if type(amount) ~= 'number' or amount < 0 then return false end
                local entry = wallet(identifier)
                if (entry[account] or 0) < amount then return false end
                entry[account] = entry[account] - amount
                return true
            end,
            getJob = function()
                return jobs[identifier] or defaultJob
            end,
            setJob = function(_, value)
                jobs[identifier] = value
                TriggerClientEvent('fxkit:standalone:job', src, value)
            end,
            hasItem = function(_, name, count)
                return (bag(identifier)[name] or 0) >= (count or 1)
            end,
            addItem = function(_, name, count)
                local items = bag(identifier)
                items[name] = (items[name] or 0) + (count or 1)
                return true
            end,
            removeItem = function(_, name, count)
                local items = bag(identifier)
                if (items[name] or 0) < (count or 1) then return false end
                items[name] = items[name] - (count or 1)
                return true
            end,
            notify = function(_, message, kind)
                TriggerClientEvent('fxkit:notify', src, message, kind)
            end,
        }
    end

    return {
        getPlayer = function(src)
            if not GetPlayerName(src) then return nil end
            return wrap(src)
        end,
        getPlayerByIdentifier = function(identifier)
            for _, src in ipairs(GetPlayers()) do
                src = tonumber(src)
                if identifierOf(src) == identifier then
                    return wrap(src)
                end
            end
            return nil
        end,
        getPlayers = function()
            local result = {}
            for i, src in ipairs(GetPlayers()) do
                result[i] = tonumber(src)
            end
            return result
        end,
        bind = function(framework)
            fxkit.callback.register('fxkit:standalone:data', function(src)
                local player = wrap(src)
                return {
                    identifier = player.identifier,
                    name = player.name,
                    job = player:getJob(),
                    money = { cash = player:getMoney('cash'), bank = player:getMoney('bank') },
                }
            end)
            RegisterNetEvent('fxkit:standalone:loaded', function()
                framework.emitLoaded(source)
            end)
        end,
    }
end

return {
    getPlayerData = function()
        local data = fxkit.callback.await('fxkit:standalone:data')
        if type(data) ~= 'table' then
            return { identifier = nil, name = GetPlayerName(PlayerId()), job = defaultJob, money = { cash = 0, bank = 0 } }
        end
        return data
    end,
    isLoaded = function()
        return NetworkIsSessionStarted()
    end,
    notify = function(message, kind)
        TriggerEvent('fxkit:notify', message, kind)
    end,
    bind = function(framework)
        RegisterNetEvent('fxkit:standalone:job', function(value)
            framework.emitJobUpdate(value)
        end)
        CreateThread(function()
            while not NetworkIsSessionStarted() do
                Wait(500)
            end
            TriggerServerEvent('fxkit:standalone:loaded')
            framework.emitLoaded()
        end)
    end,
}
