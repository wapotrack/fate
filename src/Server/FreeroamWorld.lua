FreeroamStats = {}
FreeroamWorld = {}
FreeroamWorld.instances = {}
FreeroamWorld.roundAccum = {}

local MAP_MODE = 'deathmatch'
local DEFAULT_ROUND_TIME = (60 * 1000) * 4
local DEFAULT_WEAPONS = {
    {edf = 'deagle', ammo = 3000},
    {edf = 'shotgun', ammo = 3000},
    {edf = 'm4', ammo = 3000},
    {edf = 'sniper', ammo = 3000},
}

local FREEROAM_WORLDS = {
    {
        name = 'Freeroam',
        roundTime = DEFAULT_ROUND_TIME,
        weapons = DEFAULT_WEAPONS,
        headshot = false,
    },
    {
        name = 'Freeroam HS',
        roundTime = DEFAULT_ROUND_TIME,
        weapons = DEFAULT_WEAPONS,
        headshot = true,
    },
}

local db = exports.mysql:fetchdb()

function FreeroamStats.initDatabase()
    if not db then return end
    db:exec([[
        CREATE TABLE IF NOT EXISTS freeroam_stats (
            id INT AUTO_INCREMENT PRIMARY KEY,
            account_name VARCHAR(100) NOT NULL UNIQUE,
            kills INT DEFAULT 0,
            deaths INT DEFAULT 0,
            damage FLOAT DEFAULT 0,
            INDEX idx_kills (kills),
            INDEX idx_account (account_name)
        )
    ]])
    db:exec([[
        CREATE TABLE IF NOT EXISTS freeroam_gang_stats (
            id INT AUTO_INCREMENT PRIMARY KEY,
            gang_name VARCHAR(100) NOT NULL UNIQUE,
            kills INT DEFAULT 0,
            deaths INT DEFAULT 0,
            damage FLOAT DEFAULT 0,
            INDEX idx_kills (kills),
            INDEX idx_gang (gang_name)
        )
    ]])
    db:exec([[
        CREATE TABLE IF NOT EXISTS freeroam_maps_kills (
            id INT AUTO_INCREMENT PRIMARY KEY,
            gang_name VARCHAR(100) NOT NULL,
            map_name VARCHAR(100) NOT NULL,
            kills INT DEFAULT 0,
            deaths INT DEFAULT 0,
            damage FLOAT DEFAULT 0,
            UNIQUE KEY unique_gang_map (gang_name, map_name),
            INDEX idx_gang (gang_name),
            INDEX idx_map (map_name)
        )
    ]])
    db:exec([[
        CREATE TABLE IF NOT EXISTS freeroam_skins (
            id INT AUTO_INCREMENT PRIMARY KEY,
            account_name VARCHAR(100) NOT NULL UNIQUE,
            currentSkin INT DEFAULT 0,
            skins TEXT DEFAULT '[]',
            INDEX idx_account (account_name)
        )
    ]])
end

function FreeroamStats.getAccountName(player)
    if not isElement(player) then return nil end
    local ok, account = pcall(exports.accounts.getPlayerAccount, exports.accounts, player)
    if ok and account and account.username then return account.username end
    local acc = getPlayerAccount(player)
    if acc and not isGuestAccount(acc) then return getAccountName(acc) end
    return getPlayerName(player)
end

function FreeroamStats.getPlayerGang(player)
    if not isElement(player) then return nil end
    local ok, gang = pcall(exports.gangsystem.GetPlayerGang, exports.gangsystem, player)
    if ok and gang and gang ~= 'None' and gang ~= '' then
        return gang
    end
    return nil
end

function FreeroamStats.saveRoundStats(player, kills, deaths, damage)
    if not db or not isElement(player) then return end
    if (kills or 0) == 0 and (deaths or 0) == 0 and (damage or 0) == 0 then return end
    local accountName = FreeroamStats.getAccountName(player)
    if not accountName then return end
    db:exec(
        "INSERT INTO freeroam_stats (account_name, kills, deaths, damage) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE kills = kills + ?, deaths = deaths + ?, damage = damage + ?",
        accountName, kills, deaths, damage, kills, deaths, damage
    )
end

function FreeroamStats.saveGangRoundStats(gangName, kills, deaths, damage)
    if not db or not gangName then return end
    if (kills or 0) == 0 and (deaths or 0) == 0 and (damage or 0) == 0 then return end
    db:exec(
        "INSERT INTO freeroam_gang_stats (gang_name, kills, deaths, damage) VALUES (?, ?, ?, ?) ON DUPLICATE KEY UPDATE kills = kills + ?, deaths = deaths + ?, damage = damage + ?",
        gangName, kills, deaths, damage, kills, deaths, damage
    )
end

function FreeroamStats.saveGangMapStats(gangName, mapName, kills, deaths, damage)
    if not db or not gangName or not mapName then return end
    if (kills or 0) == 0 and (deaths or 0) == 0 and (damage or 0) == 0 then return end
    db:exec(
        "INSERT INTO freeroam_maps_kills (gang_name, map_name, kills, deaths, damage) VALUES (?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE kills = kills + ?, deaths = deaths + ?, damage = damage + ?",
        gangName, mapName, kills, deaths, damage, kills, deaths, damage
    )
end

function FreeroamStats.getMapOwner(mapName)
    if not db or not mapName then return nil end
    local result = db:query(
        "SELECT gang_name, kills FROM freeroam_maps_kills WHERE map_name = ? ORDER BY kills DESC LIMIT 2",
        mapName
    ):poll(-1)
    if not result or #result == 0 then return nil end
    return {
        gang = result[1].gang_name,
        kills = result[1].kills,
        secondKills = result[2] and result[2].kills or 0
    }
end

function FreeroamStats.getStats(player)
    if not db then return nil end
    local accountName = FreeroamStats.getAccountName(player)
    if not accountName then return nil end
    local result = db:query("SELECT kills, deaths, damage FROM freeroam_stats WHERE account_name = ?", accountName):poll(-1)
    if result and result[1] then return result[1] end
    return {kills = 0, deaths = 0, damage = 0}
end

function FreeroamStats.getPlayerSkin(player)
    if not db or not isElement(player) then return 0 end
    local accountName = FreeroamStats.getAccountName(player)
    if not accountName then return 0 end
    local result = db:query("SELECT currentSkin FROM freeroam_skins WHERE account_name = ?", accountName):poll(-1)
    if result and result[1] then return result[1].currentSkin end
    return 0
end

function FreeroamStats.setPlayerSkin(player, skinID)
    if not db or not isElement(player) then return false end
    local accountName = FreeroamStats.getAccountName(player)
    if not accountName then return false end
    db:exec(
        "INSERT INTO freeroam_skins (account_name, currentSkin) VALUES (?, ?) ON DUPLICATE KEY UPDATE currentSkin = ?",
        accountName, skinID, skinID
    )
    return true
end

function FreeroamWorld.isFreeroamWorld(worldID)
    return FreeroamWorld.instances[worldID] ~= nil
end

function FreeroamWorld.getRandomMap()
    return MapManager.getRandomMap(MAP_MODE)
end

function FreeroamWorld.startNextMap(worldID)
    if not worldID or not Worlds.Instances[worldID] then return end
    local map = FreeroamWorld.getRandomMap()
    if not map or not map.name then return end
    Worlds.startMap(worldID, map.name)
end

function FreeroamWorld.getCurrentMapName(worldID)
    if not worldID or not Worlds.Instances[worldID] then return nil end
    local self = Worlds.Instances[worldID]
    if self.MapManager.currentMap then
        return self.MapManager.currentMap.name
    end
    return nil
end

function FreeroamWorld.announceMapOwner(worldID, mapName)
    if not worldID then return end
    local owner = FreeroamStats.getMapOwner(mapName)
    local players = Worlds.getPlayers(worldID)
    if not players then return end

    if not owner then
        for _, pSelf in pairs(players) do
            if isElement(pSelf.Element) then
                outputChatBox('#FF6600[CONQUEST] #FFFFFFThis territory has no owner yet. Be the first clan to conquer it!', pSelf.Element, 255, 255, 255, true)
            end
        end
        return
    end

    for _, pSelf in pairs(players) do
        if isElement(pSelf.Element) then
            local playerGang = FreeroamStats.getPlayerGang(pSelf.Element)
            if playerGang and playerGang == owner.gang then
                outputChatBox(('#FF6600[CONQUEST] #FFFFFFThis territory belongs to #00FF00%s #FFFFFF(%d kills). Defend it!'):format(
                    owner.gang, owner.kills
                ), pSelf.Element, 255, 255, 255, true)
            elseif playerGang then
                local gangResult = db:query(
                    "SELECT kills FROM freeroam_maps_kills WHERE gang_name = ? AND map_name = ?",
                    playerGang, mapName
                ):poll(-1)
                local myKills = gangResult and gangResult[1] and gangResult[1].kills or 0
                local needed = owner.kills - myKills + 1
                outputChatBox(('#FF6600[CONQUEST] #FFFFFFThis territory belongs to #FF4444%s #FFFFFF(%d kills). Your clan needs #FFD700%d kills #FFFFFFto conquer it!'):format(
                    owner.gang, owner.kills, needed
                ), pSelf.Element, 255, 255, 255, true)
            else
                outputChatBox(('#FF6600[CONQUEST] #FFFFFFThis territory belongs to #FF4444%s #FFFFFF(%d kills).'):format(
                    owner.gang, owner.kills
                ), pSelf.Element, 255, 255, 255, true)
            end
        end
    end
end

function FreeroamWorld.createInstance(config)
    local world, err = Worlds.createWorld(config.name, nil, {isPermanent = true})
    if not world then
        outputDebugString('[Freeroam] Failed to create "' .. config.name .. '": ' .. tostring(err), 1)
        return nil
    end

    local worldID = world.id
    world.MapManager.RoundTime = config.roundTime or DEFAULT_ROUND_TIME
    world.Settings.automatic_team_swap = false
    world.Settings.cycle = false
    world.Settings.friendlyFire = false
    world.Settings.headshot = config.headshot or false
    world.Settings.freeForAll = true
    world.Settings.player_health = 100
    world.Settings.player_armor = 100
    world.Weapons = config.weapons or DEFAULT_WEAPONS

    FreeroamWorld.instances[worldID] = config
    FreeroamWorld.roundAccum[worldID] = {players = {}, gangs = {}}

    outputDebugString(('[Freeroam] "%s" created (ID: %d, headshot: %s)'):format(
        config.name, worldID, tostring(config.headshot)
    ), 3)

    return worldID
end

FreeroamStats.initDatabase()
for _, config in ipairs(FREEROAM_WORLDS) do
    FreeroamWorld.createInstance(config)
end

addEventHandler("onWorldRoundEnd", resourceRoot, function(worldID, roundEndData)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    local accum = FreeroamWorld.roundAccum[worldID]
    if not accum then return end
    local mapName = FreeroamWorld.getCurrentMapName(worldID)

    for accountName, data in pairs(accum.players) do
        if data.element and isElement(data.element) then
            FreeroamStats.saveRoundStats(data.element, data.kills, data.deaths, data.damage)
        end
    end

    for gangName, data in pairs(accum.gangs) do
        FreeroamStats.saveGangRoundStats(gangName, data.kills, data.deaths, data.damage)
        if mapName then
            FreeroamStats.saveGangMapStats(gangName, mapName, data.kills, data.deaths, data.damage)
        end
    end

    FreeroamWorld.roundAccum[worldID] = {players = {}, gangs = {}}
end)

addEventHandler("onWorldPlayerWasted", resourceRoot, function(worldID, wastedInfo)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    if not wastedInfo then return end
    local victim = wastedInfo.source
    local killer = wastedInfo.attacker

    if not FreeroamWorld.roundAccum[worldID] then
        FreeroamWorld.roundAccum[worldID] = {players = {}, gangs = {}}
    end
    local accum = FreeroamWorld.roundAccum[worldID]

    if victim and isElement(victim) then
        local vName = FreeroamStats.getAccountName(victim)
        if vName then
            if not accum.players[vName] then
                accum.players[vName] = {element = victim, kills = 0, deaths = 0, damage = 0}
            end
            accum.players[vName].element = victim
            accum.players[vName].deaths = accum.players[vName].deaths + 1
        end
        local vGang = FreeroamStats.getPlayerGang(victim)
        if vGang then
            if not accum.gangs[vGang] then
                accum.gangs[vGang] = {kills = 0, deaths = 0, damage = 0}
            end
            accum.gangs[vGang].deaths = accum.gangs[vGang].deaths + 1
        end
    end

    if killer and isElement(killer) and killer ~= victim then
        local kName = FreeroamStats.getAccountName(killer)
        if kName then
            if not accum.players[kName] then
                accum.players[kName] = {element = killer, kills = 0, deaths = 0, damage = 0}
            end
            accum.players[kName].element = killer
            accum.players[kName].kills = accum.players[kName].kills + 1
        end
        local kGang = FreeroamStats.getPlayerGang(killer)
        if kGang then
            if not accum.gangs[kGang] then
                accum.gangs[kGang] = {kills = 0, deaths = 0, damage = 0}
            end
            accum.gangs[kGang].kills = accum.gangs[kGang].kills + 1
        end
    end
end)

addEventHandler("onWorldPlayerDamage", resourceRoot, function(worldID, damageInfo)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    if not damageInfo then return end
    local attacker = damageInfo.attacker
    local loss = damageInfo.loss or 0
    if not attacker or not isElement(attacker) or loss <= 0 then return end
    if attacker == damageInfo.source then return end

    if not FreeroamWorld.roundAccum[worldID] then
        FreeroamWorld.roundAccum[worldID] = {players = {}, gangs = {}}
    end
    local accum = FreeroamWorld.roundAccum[worldID]

    local aName = FreeroamStats.getAccountName(attacker)
    if aName then
        if not accum.players[aName] then
            accum.players[aName] = {element = attacker, kills = 0, deaths = 0, damage = 0}
        end
        accum.players[aName].element = attacker
        accum.players[aName].damage = accum.players[aName].damage + loss
    end
    local aGang = FreeroamStats.getPlayerGang(attacker)
    if aGang then
        if not accum.gangs[aGang] then
            accum.gangs[aGang] = {kills = 0, deaths = 0, damage = 0}
        end
        accum.gangs[aGang].damage = accum.gangs[aGang].damage + loss
    end
end)

addEventHandler("onWorldMapStarting", resourceRoot, function(worldID, mapInfo)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    if not mapInfo or not mapInfo.name then return end
    setTimer(function()
        FreeroamWorld.announceMapOwner(worldID, mapInfo.name)
    end, 2000, 1)
end)

addEventHandler("onWorldMapEnd", resourceRoot, function(worldID, mapEndData)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    if mapEndData and mapEndData.willCycle then return end
    setTimer(function()
        FreeroamWorld.startNextMap(worldID)
    end, 5000, 1)
end)

addEventHandler("onWorldPlayerJoin", resourceRoot, function(worldID, playerInfo)
    if not FreeroamWorld.isFreeroamWorld(worldID) then return end
    local player = playerInfo.element
    if not player or not isElement(player) then return end
    setTimer(function()
        if not isElement(player) then return end
        local pSelf = PlayersManager.getPlayerFromElement(player)
        if not pSelf or pSelf.world.id ~= worldID then return end
        local skinID = FreeroamStats.getPlayerSkin(player)
        if skinID and skinID > 0 then
            setElementModel(player, skinID)
            pSelf.world.data.freeroamSkin = skinID
        end
        local self = Worlds.Instances[worldID]
        if not self then return end
        local rs = self.MapManager.RoundState
        if rs == 'started' or rs == 'startingMap' or rs == 'countdown' then
            Worlds.addPlayer(worldID, player, true)
            if skinID and skinID > 0 then
                setElementModel(player, skinID)
            end
        else
            Worlds.spawnPlayerInLobby(worldID, player)
            if skinID and skinID > 0 then
                setElementModel(player, skinID)
            end
        end
    end, 500, 1)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    for worldID, _ in pairs(FreeroamWorld.instances) do
        setTimer(function()
            FreeroamWorld.startNextMap(worldID)
        end, 3000, 1)
    end

    for _, p in ipairs(getElementsByType('player')) do
        local pSelf = PlayersManager.getPlayerFromElement(p)
        if pSelf and pSelf.globalState == 'selectingWorld' then
            triggerClientEvent(p, 'Worlds>UpdateWorldsList', p, Worlds.getWorldsList())
        end
    end
end)

addCommandHandler('ss', function(player, _, skinArg)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world or not pSelf.world.id then return end
    if not FreeroamWorld.isFreeroamWorld(pSelf.world.id) then
        outputChatBox('#FF4444This command is only available in Freeroam.', player, 255, 255, 255, true)
        return
    end
    local skinID = tonumber(skinArg)
    if not skinID or skinID < 0 or skinID > 311 then
        outputChatBox('#FFAA00Usage: /ss [skin id] (0-311)', player, 255, 255, 255, true)
        return
    end
    setElementModel(player, skinID)
    FreeroamStats.setPlayerSkin(player, skinID)
    pSelf.world.data.freeroamSkin = skinID
    outputChatBox(('#00FF00Skin changed to %d'):format(skinID), player, 255, 255, 255, true)
end)
