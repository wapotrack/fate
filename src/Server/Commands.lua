function Worlds.HandlerStartMap(worldID, mapName, controller)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to start maps'
    end
    return Worlds.startMap(worldID, mapName, controller)
end

function Worlds.HandlerEndMap(worldID, controller, force)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to end maps'
    end
    return Worlds.endRound(worldID, {force = force, no_effect = force}, controller)
end
function Worlds.HandlerRestartMap(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to rr maps'
    end
    return Worlds.restartMap(worldID, controller)
end
function Worlds.HandlerSwapTeams(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to swap teams'
    end
    return Worlds.swapTeams(worldID, controller)
end

function Worlds.HandlerSetPlayerTeam(worldID, player, teamID, controller, force)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to set player teams'
    end
    return Worlds.setPlayerTeam(worldID, player, teamID, false, controller)
end

function Worlds.HandlerLoadMapConfig(worldID, maps, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to load map configs'
    end
    return Worlds.loadMapConfig(worldID, maps)
end

function Worlds.HandlerLoadWeaponsConfig(worldID, weapons, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to load weapon configs'
    end
    return Worlds.loadWeaponsConfig(worldID, weapons)
end

function Worlds.HandlerAddWeapon(worldID, weapon, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to add weapons'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    table.insert(self.Weapons, weapon)
    Worlds.updateWorld(worldID)
    return true, 'Weapon added'
end

function Worlds.HandlerRemoveWeapon(worldID, weaponEDF, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to remove weapons'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    for i, weapon in ipairs(self.Weapons) do
        if weapon.edf == weaponEDF then
            table.remove(self.Weapons, i)
            Worlds.updateWorld(worldID)
            return true, 'Weapon removed'
        end
    end
    return false, 'Weapon not found'
end

function Worlds.HandlerSetTeamConfig(worldID, teamID, configName, value, controller)
    if not Worlds.hasPermission(worldID, controller, 3) then
        return false, 'You do not have permission to configure teams'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    local team = Worlds.getTeam(worldID, teamID)
    if not team then
        return false, 'Team not found'
    end
    team[configName] = value
    Worlds.updateWorld(worldID)
    return true, 'Team config updated'
end

function Worlds.HandlerRemovePlayer(worldID, player, controller)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to remove players'
    end
    return Worlds.removePlayer(worldID, player, controller)
end

function Worlds.HandlerAddPlayer(worldID, player, controller)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to add players'
    end
    return Worlds.addPlayer(worldID, player, false, controller)
end

function Worlds.HandlerSetPlayerSubTeam(worldID, player, controller)
    if not Worlds.hasPermission(worldID, controller, 1) then
        return false, 'You do not have permission to set sub teams'
    end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.data.team then
        return false, 'Player not in team'
    end
    pSelf.world.data.team.sub = not pSelf.world.data.team.sub
    Worlds.updateWorld(worldID)
    return true, 'Player sub status toggled'
end

function Worlds.HandlerResetPlayerScores(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to reset scores'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    -- Reset team scores
    for _, team in pairs(self.Teams) do
        team.Score = 0
    end
    -- Reset all player stats (kills, deaths, damage, round stats)
    for _, pSelf in ipairs(Worlds.getPlayers(worldID)) do
        if pSelf.world.data and pSelf.world.data.stats then
            pSelf.world.data.stats.kills = 0
            pSelf.world.data.stats.deaths = 0
            pSelf.world.data.stats.damage = 0
            pSelf.world.data.stats.roundKills = 0
            pSelf.world.data.stats.roundDamage = 0
            pSelf.world.data.stats.roundDeaths = 0
        end
    end
    -- Clear disconnected player saved data (invalidate reinstate)
    self.DisconnectedPlayers = {}
    Worlds.updateWorld(worldID)
    return true, 'All scores reset (teams and players)'
end

function Worlds.HandlerHealPlayer(worldID, player, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to heal players'
    end
    if not player or not isElement(player) then
        return false, 'Invalid player'
    end
    setElementHealth(player, 100)
    setPedArmor(player, 100)
    chatAction(player, 'You have been healed')
    return true, 'Player healed'
end

function Worlds.HandlerHealPlayers(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to heal players'
    end
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        setElementHealth(v.Element, 100)
        setPedArmor(v.Element, 100)
        chatAction(v.Element, 'You have been healed')
    end
    return true, 'All players healed'
end

function Worlds.HandlerTogglePause(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to pause'
    end
    return Worlds.togglePause(worldID, not Worlds.isPaused(worldID), controller)
end

function Worlds.HandlerKickPlayer(worldID, player, controller, reason)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to kick players'
    end
    if not player or not isElement(player) then
        return false, 'Invalid player'
    end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or pSelf.world.id ~= worldID then
        return false, 'Player not in this world'
    end
    
    Worlds.removePlayer(worldID, player, controller)
    Worlds.leavePlayer(player)
    
    chatError(player, string.format('You have been kicked. Reason: %s', reason or 'No reason'))
    return true, 'Player kicked'
end

function Worlds.HandlerSetRoundTime(worldID, time, controller)
    if not Worlds.hasPermission(worldID, controller, 3) then
        return false, 'You do not have permission to set round time'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.MapManager.RoundTime = tonumber(time) * 1000 or 60000
    Worlds.updateWorld(worldID)
    return true, 'Round time updated'
end

function Worlds.HandlerToggleCycle(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 3) then
        return false, 'You do not have permission to toggle cycle'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.Settings.cycle = not self.Settings.cycle
    Worlds.updateWorld(worldID)
    return true, string.format('Cycle %s', self.Settings.cycle and 'enabled' or 'disabled')
end

function Worlds.HandlerToggleAutoSwap(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 3) then
        return false, 'You do not have permission to toggle auto swap'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.Settings.automatic_team_swap = not self.Settings.automatic_team_swap
    Worlds.updateWorld(worldID)
    return true, string.format('Auto swap %s', self.Settings.automatic_team_swap and 'enabled' or 'disabled')
end

function Worlds.HandlerToggleAutopause(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 3) then
        return false, 'You do not have permission to toggle autopause'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.Settings.autopause_on_disconnect = not self.Settings.autopause_on_disconnect
    Worlds.updateWorld(worldID)
    return true, string.format('Autopause on disconnect %s', self.Settings.autopause_on_disconnect and 'enabled' or 'disabled')
end

-- COMANDOS

-- Funciones auxiliares para gestión de configs
function Worlds.HandlerAddMapToConfig(worldID, mapName, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify map config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    
    if not mapName or mapName == '' then
        return false, 'Map name not provided'
    end
    
    -- Verificar si el mapa ya está en la config
    for _, map in ipairs(self.Maps) do
        if map == mapName then
            return false, 'Map already in config'
        end
    end
    
    table.insert(self.Maps, mapName)
    Worlds.updateWorld(worldID)
    return true, string.format('Map "%s" added to config', mapName)
end

function Worlds.HandlerRemoveMapFromConfig(worldID, mapName, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to modify map config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    
    for i, map in ipairs(self.Maps) do
        if map == mapName then
            table.remove(self.Maps, i)
            Worlds.updateWorld(worldID)
            return true, string.format('Map "%s" removed from config', mapName)
        end
    end
    return false, 'Map not found in config'
end

function Worlds.HandlerClearMapConfig(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to clear map config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.Maps = {}
    Worlds.updateWorld(worldID)
    return true, 'Map config cleared'
end

function Worlds.HandlerSetMapAtIndex(worldID, index, mapName, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to modify map config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    local idx = tonumber(index)
    
    if not idx or idx < 1 then
        return false, 'Invalid index'
    end
    
    self.Maps[idx] = mapName
    Worlds.updateWorld(worldID)
    return true, string.format('Map at position %d set to "%s"', idx, mapName)
end

function Worlds.HandlerAddWeaponToConfig(worldID, weaponEDF, ammo, limit, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to modify weapon config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    
    if not weaponEDF or weaponEDF == '' then
        return false, 'Weapon name not provided'
    end
    
    if not WeaponsByEDF[weaponEDF] then
        return false, 'Weapon not found'
    end
    
    -- Verificar si el arma ya está en la config
    for _, weapon in ipairs(self.Weapons) do
        if weapon.edf == weaponEDF then
            return false, 'Weapon already in config'
        end
    end
    
    local weaponData = {
        edf = weaponEDF,
        ammo = tonumber(ammo) or 300
    }
    
    if limit and tonumber(limit) then
        weaponData.limit = tonumber(limit)
    end
    
    table.insert(self.Weapons, weaponData)
    Worlds.updateWorld(worldID)
    return true, string.format('Weapon "%s" added with %d ammo%s', 
        weaponEDF, weaponData.ammo, weaponData.limit and (' (limit: '..weaponData.limit..')') or '')
end

function Worlds.HandlerRemoveWeaponFromConfig(worldID, weaponEDF, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to modify weapon config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    
    for i, weapon in ipairs(self.Weapons) do
        if weapon.edf == weaponEDF then
            table.remove(self.Weapons, i)
            Worlds.updateWorld(worldID)
            return true, string.format('Weapon "%s" removed from config', weaponEDF)
        end
    end
    return false, 'Weapon not found in config'
end

function Worlds.HandlerClearWeaponConfig(worldID, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to clear weapon config'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    self.Weapons = {}
    Worlds.updateWorld(worldID)
    return true, 'Weapon config cleared'
end

function Worlds.HandlerModifyWeapon(worldID, weaponEDF, ammo, limit, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to modify weapons'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    
    for i, weapon in ipairs(self.Weapons) do
        if weapon.edf == weaponEDF then
            if ammo and tonumber(ammo) then
                weapon.ammo = tonumber(ammo)
            end
            if limit then
                if tonumber(limit) then
                    weapon.limit = tonumber(limit)
                elseif limit == 'none' then
                    weapon.limit = nil
                end
            end
            Worlds.updateWorld(worldID)
            return true, string.format('Weapon "%s" modified', weaponEDF)
        end
    end
    return false, 'Weapon not found in config'
end

function Worlds.HandlerSetCurrentRound(worldID, round, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to set round'
    end
    if not worldID or not Worlds.Instances[worldID] then 
        return false, 'World not found'
    end
    local self = Worlds.Instances[worldID]
    local roundNum = tonumber(round)
    
    if not roundNum or roundNum < 1 or roundNum > #self.Maps then
        return false, string.format('Invalid round (1-%d)', #self.Maps)
    end
    
    self.MapManager.CurrentRound = roundNum
    Worlds.updateWorld(worldID)
    return true, string.format('Current round set to %d (%s)', roundNum, self.Maps[roundNum])
end

-- COMANDOS
addCommandHandler('maps', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end
    
    chatTitle(player, '=== Map Config ===')
    chatInfo(player, string.format('Total maps: %d | Current: %d', #self.Maps, self.MapManager.CurrentRound))
    
    if #self.Maps == 0 then
        chatError(player, 'No maps configured')
    else
        for i, mapName in ipairs(self.Maps) do
            local prefix = i == self.MapManager.CurrentRound and '> ' or '  '
            if i == self.MapManager.CurrentRound then
                chatAction(player, string.format('%s%d. %s', prefix, i, mapName))
            else
                chatInfo(player, string.format('%s%d. %s', prefix, i, mapName))
            end
        end
    end
    chatTitle(player, '==================')
end)

addCommandHandler('weapons', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end
    
    chatTitle(player, '=== Weapon Config ===')
    chatInfo(player, string.format('Total weapons: %d', #self.Weapons))
    
    if #self.Weapons == 0 then
        chatError(player, 'No weapons configured')
    else
        for i, weapon in ipairs(self.Weapons) do
            local wData = WeaponsByName[weapon.edf]
            local limitStr = weapon.limit and string.format(' [Limit: %d]', weapon.limit) or ''
            chatInfo(player, string.format('%d. %s - Ammo: %d%s', i, weapon.edf, weapon.ammo, limitStr))
        end
    end
    chatTitle(player, '=====================')
end)

addCommandHandler('currentmap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end
    
    local currentMap = self.Maps[self.MapManager.CurrentRound]
    local roundState = self.MapManager.RoundState
    local modeInfo = self.MapManager.CurrentMode or 'N/A'
    
    chatTitle(player, '=== Current Map Info ===')
    chatAction(player, string.format('Map: %s', currentMap or 'None'))
    chatInfo(player, string.format('Round: %d/%d', self.MapManager.CurrentRound, #self.Maps))
    chatInfo(player, string.format('State: %s', roundState))
    chatInfo(player, string.format('Mode: %s', modeInfo))
    chatTitle(player, '========================')
end)

addCommandHandler('nextmap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end
    
    local nextRound = self.MapManager.CurrentRound == #self.Maps and 1 or self.MapManager.CurrentRound + 1
    local nextMap = self.Maps[nextRound]
    
    chatInfo(player, string.format('Next map: %s (Round %d)', nextMap or 'None', nextRound))
end)

addCommandHandler('addmap', function(player, _, mapName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    -- Check CW restriction
    local allowed, restrictMsg = MatchManager.checkCWRestriction(pSelf.world.id, 'w.addmap')
    if not allowed then
        return chatError(player, restrictMsg)
    end

    if not mapName then
        return chatInfo(player, 'Usage: w.addmap [mapname]')
    end

    local success, err = Worlds.HandlerAddMapToConfig(pSelf.world.id, mapName, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('removemap', function(player, _, mapName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local allowed, restrictMsg = MatchManager.checkCWRestriction(pSelf.world.id, 'w.removemap')
    if not allowed then
        return chatError(player, restrictMsg)
    end

    if not mapName then
        return chatInfo(player, 'Usage: w.removemap [mapname]')
    end

    local success, err = Worlds.HandlerRemoveMapFromConfig(pSelf.world.id, mapName, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('clearmaps', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local allowed, restrictMsg = MatchManager.checkCWRestriction(pSelf.world.id, 'w.clearmaps')
    if not allowed then
        return chatError(player, restrictMsg)
    end

    local success, err = Worlds.HandlerClearMapConfig(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('setmap', function(player, _, index, mapName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local allowed, restrictMsg = MatchManager.checkCWRestriction(pSelf.world.id, 'w.setmap')
    if not allowed then
        return chatError(player, restrictMsg)
    end

    if not index or not mapName then
        return chatInfo(player, 'Usage: w.setmap [index] [mapname]')
    end

    local success, err = Worlds.HandlerSetMapAtIndex(pSelf.world.id, index, mapName, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('addweapon', function(player, _, weaponEDF, ammo, limit)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not weaponEDF then
        return chatInfo(player, 'Usage: w.addweapon [weapon] [ammo] [limit]')
    end
    
    local success, err = Worlds.HandlerAddWeaponToConfig(pSelf.world.id, weaponEDF, ammo, limit, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('removeweapon', function(player, _, weaponEDF)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not weaponEDF then
        return chatInfo(player, 'Usage: w.removeweapon [weapon]')
    end
    
    local success, err = Worlds.HandlerRemoveWeaponFromConfig(pSelf.world.id, weaponEDF, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('clearweapons', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerClearWeaponConfig(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('modifyweapon', function(player, _, weaponEDF, ammo, limit)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not weaponEDF then
        return chatInfo(player, 'Usage: w.modifyweapon [weapon] [ammo] [limit/none]')
    end
    
    local success, err = Worlds.HandlerModifyWeapon(pSelf.world.id, weaponEDF, ammo, limit, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('setround', function(player, _, round)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not round then
        return chatInfo(player, 'Usage: w.setround [number]')
    end
    
    local success, err = Worlds.HandlerSetCurrentRound(pSelf.world.id, round, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('loadconfig', function(player, _, configName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not configName then
        return chatInfo(player, 'Usage: w.loadconfig [configname]')
    end

    local success, err = Worlds.HandlerLoadMapConfig(pSelf.world.id, Configs.MapsByName[configName:lower()] and Configs.MapsByName[configName:lower()].maps or nil, player)
    if success then chatAction(player, err or string.format('Config "%s" loaded', configName)) else chatError(player, err or string.format('Config "%s" loaded', configName)) end
end)

-- Comando: w.loadweaponconfig - Cargar configuración de armas
addCommandHandler('loadweaponconfig', function(player, _, configName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not configName then
        chatInfo(player, 'Usage: w.loadweaponconfig [configname]')
        chatInfo(player, 'Available configs:')
        for i, config in ipairs(Configs.Weapons) do
            chatInfo(player, string.format('  - %s', config.name))
        end
        return
    end

    local config = Configs.WeaponsByName[configName:lower()]
    if not config then
        return chatError(player, string.format('Weapon config "%s" not found', configName))
    end

    local success, err = Worlds.HandlerLoadWeaponsConfig(pSelf.world.id, config.Weapons, player)
    if success then chatAction(player, err or string.format('Weapon config "%s" loaded successfully', configName)) else chatError(player, err or string.format('Weapon config "%s" loaded successfully', configName)) end
end)

-- Comando: w.defaultmaps - Ver configuraciones default de mapas
addCommandHandler('defaultmaps', function(player, _, configName)
    if not configName then
        -- Mostrar lista de configs disponibles
        chatTitle(player, '=== Default Map Configs ===')
        chatInfo(player, string.format('Total configs: %d', #Configs.Maps))

        for i, config in ipairs(Configs.Maps) do
            chatAction(player, string.format('%d. %s (%d maps)', i, config.name, #config.maps))
        end

        chatTitle(player, '===========================')
        chatInfo(player, 'Usage: w.defaultmaps [configname] - View details')
    else
        -- Mostrar detalles de una config específica
        local config = Configs.MapsByName[configName:lower()]

        if not config then
            return chatError(player, string.format('Config "%s" not found', configName))
        end

        chatTitle(player, string.format('=== Map Config: %s ===', config.name))
        chatInfo(player, string.format('Total maps: %d', #config.maps))

        for i, mapName in ipairs(config.maps) do
            chatInfo(player, string.format('%d. %s', i, mapName))
        end

        chatTitle(player, '===========================')
        chatAction(player, string.format('Use: w.loadconfig %s - To load this config', configName:lower()))
    end
end)

-- Comando: w.defaultweapons - Ver configuraciones default de armas
addCommandHandler('defaultweapons', function(player, _, configName)
    if not configName then
        -- Mostrar lista de configs disponibles
        chatTitle(player, '=== Default Weapon Configs ===')
        chatInfo(player, string.format('Total configs: %d', #Configs.Weapons))

        for i, config in ipairs(Configs.Weapons) do
            local weaponCount = 0
            if config.Weapons then
                weaponCount = #config.Weapons
            end
            chatAction(player, string.format('%d. %s (%d weapons)', i, config.name, weaponCount))
        end

        chatTitle(player, '==============================')
        chatInfo(player, 'Usage: w.defaultweapons [configname] - View details')
    else
        -- Mostrar detalles de una config específica
        local config = Configs.WeaponsByName[configName:lower()]

        if not config then
            return chatError(player, string.format('Config "%s" not found', configName))
        end

        chatTitle(player, string.format('=== Weapon Config: %s ===', config.name))

        if not config.Weapons or #config.Weapons == 0 then
            chatError(player, 'No weapons configured')
        else
            chatInfo(player, string.format('Total weapons: %d', #config.Weapons))

            for i, weapon in ipairs(config.Weapons) do
                local weaponEDF = weapon.edf or weapon[1]
                local weaponAmmo = weapon.ammo or weapon[2]
                local limitStr = weapon.limit and string.format(' [Limit: %d]', weapon.limit) or ''

                local wData = WeaponsByEDF[weaponEDF:lower()]
                local displayName = wData and wData.name or weaponEDF

                chatInfo(player, string.format('%d. %s - Ammo: %d%s', i, displayName, weaponAmmo, limitStr))
            end
        end

        chatTitle(player, '==============================')
        chatInfo(player, string.format('Note: Use w.addweapon to add these weapons manually'))
    end
end)

-- Actualizar w.help
addCommandHandler('whelp', function(player, _, page)
    local pageNum = tonumber(page) or 1

    if pageNum == 1 then
        chatTitle(player, '=== World Commands (1/7) ===')
        chatInfo(player, 'admins - Show staff list')
        chatInfo(player, 'addmod [player] - Add moderator')
        chatInfo(player, 'removemod [player] - Remove moderator')
        chatInfo(player, 'startmap [mapname] - Start map')
        chatInfo(player, 'endmap - End current map')
        chatInfo(player, 'swap - Swap teams')
        chatInfo(player, 'add [player] - Add player to round')
        chatInfo(player, 'remove [player] - Remove player')
        chatInfo(player, 'setteam [player] [id] - Set team')
        chatInfo(player, 'pause - Toggle pause')
        chatInfo(player, 'heal [player] - Heal player/all')
        chatTitle(player, 'Type: w.help 2 for more')
    elseif pageNum == 2 then
        chatTitle(player, '=== World Commands (2/7) ===')
        chatInfo(player, 'kick [player] [reason] - Kick')
        chatInfo(player, 'roundtime [secs] - Set round time')
        chatInfo(player, 'cycle - Toggle map cycle')
        chatInfo(player, 'autoswap - Toggle auto swap')
        chatInfo(player, 'autopause - Toggle autopause on DC')
        chatInfo(player, 'resetscore - Reset team scores')
        chatInfo(player, 'resetscores - Reset ALL scores')
        chatInfo(player, 'sub [player] - Toggle sub')
        chatInfo(player, 'accept [player] - Accept join')
        chatInfo(player, 'deny [player] - Deny join')
        chatInfo(player, 'teams - Show team info')
        chatInfo(player, 'score - Show scores')
        chatTitle(player, 'Type: w.help 3 for more')
    elseif pageNum == 3 then
        chatTitle(player, '=== World Commands (3/7) ===')
        chatInfo(player, 'maps - Show map config')
        chatInfo(player, 'weapons - Show weapon config')
        chatInfo(player, 'currentmap - Current map info')
        chatInfo(player, 'nextmap - Show next map')
        chatInfo(player, 'addmap [name] - Add map')
        chatInfo(player, 'removemap [name] - Remove map')
        chatInfo(player, 'clearmaps - Clear all maps')
        chatInfo(player, 'setmap [idx] [name] - Set map')
        chatInfo(player, 'setround [num] - Set round')
        chatInfo(player, 'loadconfig [name] - Load maps')
        chatInfo(player, 'loadweaponconfig [n] - Load wpn')
        chatInfo(player, 'defaultmaps [cfg] - View def map')
        chatInfo(player, 'defaultweapons [c] - View def w')
        chatTitle(player, 'Type: w.help 4 for more')
    elseif pageNum == 4 then
        chatTitle(player, '=== World Commands (4/7) ===')
        chatInfo(player, 'addweapon [name] [ammo] [lim]')
        chatInfo(player, 'removeweapon [name] - Remove')
        chatInfo(player, 'clearweapons - Clear weapons')
        chatInfo(player, 'modifyweapon [n] [a] [l]')
        chatInfo(player, 'setweaponammo [w] [ammo]')
        chatInfo(player, 'setweaponlimit [w] [lim]')
        chatInfo(player, 'giveweapon [p] [id] [ammo]')
        chatInfo(player, 'removeweapons [player]')
        chatInfo(player, 'listweapons [page] - List IDs')
        chatTitle(player, 'Type: w.help 5 for more')
    elseif pageNum == 5 then
        chatTitle(player, '=== World Commands (5/7) ===')
        chatInfo(player, 'setteamname [id] [name]')
        chatInfo(player, 'setteamcolor [id] [r] [g] [b]')
        chatInfo(player, 'setteammodel [id] [model]')
        chatInfo(player, 'setteamside [id] [side]')
        chatInfo(player, 'tp [player] [x] [y] [z]')
        chatInfo(player, 'sethealth [player] [health]')
        chatInfo(player, 'setarmor [player] [armor]')
        chatTitle(player, 'Type: w.help 6 for more')
    elseif pageNum == 6 then
        chatTitle(player, '=== World Commands (6/7) ===')
        chatInfo(player, 'settings - View all settings')
        chatInfo(player, 'setvisualformat [side/def]')
        chatInfo(player, 'setplayerhealth [hp]')
        chatInfo(player, 'setplayerarmor [armor]')
        chatInfo(player, 'setmaxplayers [num]')
        chatInfo(player, 'setprivate [true/false]')
        chatInfo(player, 'setpassword [pass/none]')
        chatInfo(player, 'togglecycle - Toggle cycle')
        chatInfo(player, 'toggleautoswap - Toggle swap')
        chatInfo(player, 'setroundtime [mode] [secs]')
        chatTitle(player, 'Type: w.help 7 for more')
    elseif pageNum == 7 then
        chatTitle(player, '=== Chat Commands (7/7) ===')
        chatInfo(player, '/g [message] - Global chat')
        chatInfo(player, '/gmute [player] - Mute in world')
        chatInfo(player, '/globalmute [id] - Global mute')
        chatTitle(player, '============================')
        chatInfo(player, 'Normal chat: World only')
        chatInfo(player, 'Team chat (T): Team only')
        chatInfo(player, 'Global (/g): All worlds')
    end
end)

addCommandHandler('addmod', function(player, _, target, level)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not Worlds.isAdmin(pSelf.world.id, player) then
        return chatError(player, 'Only the admin can add moderators')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or nil
    if not targetPlayer then
        return chatError(player, 'Player not found')
    end
    
    local modLevel = tonumber(level) or 1
    if modLevel < 1 or modLevel > 3 then
        return chatError(player, 'Invalid level. Use 1, 2, or 3')
    end
    
    local success, err = Worlds.setModLevel(pSelf.world.id, targetPlayer, modLevel)
    if success then
        chatAction(player, string.format('%s is now a Level %d moderator', targetPlayer.name, modLevel))
        chatAction(targetPlayer, string.format('You are now a Level %d moderator', modLevel))
    else
        chatError(player, err)
    end
end)

addCommandHandler('removemod', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if not Worlds.isAdmin(pSelf.world.id, player) then
        return chatError(player, 'Only the admin can remove moderators')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or nil
    if not targetPlayer then
        return chatError(player, 'Player not found')
    end
    
    local success, err = Worlds.setModLevel(pSelf.world.id, targetPlayer, 0)
    if success then
        chatAction(player, string.format('%s is no longer a moderator', targetPlayer.name))
        chatInfo(targetPlayer, 'You are no longer a moderator')
    else
        chatError(player, err)
    end
end)

addCommandHandler('startmap', function(player, _, mapName)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerStartMap(pSelf.world.id, mapName, player)
    if success then chatAction(player, err or 'Map started') else chatError(player, err or 'Map started') end
end)

addCommandHandler('endmap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerEndMap(pSelf.world.id, player, true)
    if success then chatAction(player, err or 'Map ended') else chatError(player, err or 'Map ended') end
end)

addCommandHandler('rr', function ( player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    local success, err = Worlds.HandlerRestartMap(pSelf.world.id, player, true)
    if success then chatAction(player, err or 'Map ended') else chatError(player, err or 'Map ended') end

end )

addCommandHandler('swap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerSwapTeams(pSelf.world.id, player)
    if success then chatAction(player, err or 'Teams swapped') else chatError(player, err or 'Teams swapped') end
end)

addCommandHandler('add', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or player
    local success, err = Worlds.HandlerAddPlayer(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err or 'Player added') else chatError(player, err or 'Player added') end
end)

addCommandHandler('remove', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or player
    local success, err = Worlds.HandlerRemovePlayer(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err or 'Player removed') else chatError(player, err or 'Player removed') end
end)

addCommandHandler('setteam', function(player, _, target, teamid)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or player
    local success, err = Worlds.HandlerSetPlayerTeam(pSelf.world.id, targetPlayer, tonumber(teamid), player, false)
    if success then chatAction(player, err or 'Team set') else chatError(player, err or 'Team set') end
end)
addCommandHandler('teams', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end
    
    chatTitle(player, '=== Teams Information ===')
    
    for teamID, team in pairs(self.Teams) do
        if not team.isReferee then
            local playersInTeam = Worlds.getPlayersInTeam(pSelf.world.id, teamID)
            local alivePlayers = 0
            local subPlayers = 0
            
            for _, p in pairs(playersInTeam) do
                if p.world.data.state == 'alive' then
                    alivePlayers = alivePlayers + 1
                end
                if p.world.data.team.sub then
                    subPlayers = subPlayers + 1
                end
            end
            
            local color = self.Settings.visual_teams_format == 'side' and 
                         self.Sides[team.Side].Color or team.Color
            
            outputChatBox(string.format('Team %d: %s (Side %d)', teamID, team.Name, team.Side), 
                         player, color[1], color[2], color[3])
            chatInfo(player, string.format('  Players: %d | Alive: %d | Subs: %d | Score: %d', 
                         #playersInTeam, alivePlayers, subPlayers, team.Score or 0))
            chatInfo(player, string.format('  Model: %d | Total Health: %.0f', 
                         team.Model, team.total_health or 0))
            
            if #playersInTeam > 0 then
                chatInfo(player, '  Players list:')
                for _, p in pairs(playersInTeam) do
                    local status = p.world.data.state or 'unknown'
                    local subStatus = p.world.data.team.sub and ' (SUB)' or ''
                    chatInfo(player, string.format('    - %s [%s]%s', 
                                 p.Element.name, status, subStatus))
                end
            end
            chatInfo(player, '---')
        else
            outputChatBox(string.format('Team %d: %s (Referee)', teamID, team.Name), 
                         player, team.Color[1], team.Color[2], team.Color[3])
        end
    end
    
    chatTitle(player, '======================')
end)

local pauseRequestCooldowns = {}

addCommandHandler('pause', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local worldID = pSelf.world.id
    local world = Worlds.Instances[worldID]
    if not world then return chatError(player, 'World not found') end

    local isAdmin = Worlds.hasPermission(worldID, player)

    if world.Match and world.Match.active then
        if isAdmin then
            local success, err = MatchManager.pauseMatch(worldID, player)
            if not success and err then chatError(player, err) end
        else
            -- Non-admin: request with cooldown
            local now = getTickCount()
            local lastRequest = pauseRequestCooldowns[player]
            if lastRequest and (now - lastRequest) < 5000 then
                return chatError(player, 'Please wait before requesting again')
            end
            pauseRequestCooldowns[player] = now
            local state = world.isPaused and 'unpaused' or 'paused'
            Worlds.broadcastMessage(worldID, ('Player "%s" requested the round to be %s'):format(player.name, state), {255, 200, 0})
        end
    else
        if isAdmin then
            local success, err = Worlds.HandlerTogglePause(worldID, player)
            if success then
                local state = world.isPaused and 'paused' or 'unpaused'
                Worlds.broadcastMessage(worldID, ('Admin "%s" %s the round'):format(player.name, state), {255, 200, 0})
            elseif err then
                chatError(player, err)
            end
        else
            local now = getTickCount()
            local lastRequest = pauseRequestCooldowns[player]
            if lastRequest and (now - lastRequest) < 5000 then
                return chatError(player, 'Please wait before requesting again')
            end
            pauseRequestCooldowns[player] = now
            local state = world.isPaused and 'unpaused' or 'paused'
            Worlds.broadcastMessage(worldID, ('Player "%s" requested the round to be %s'):format(player.name, state), {255, 200, 0})
        end
    end
end)

addCommandHandler('heal', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    if target then
        local targetPlayer = getPlayerFromName(target)
        if targetPlayer then
            local success, err = Worlds.HandlerHealPlayer(pSelf.world.id, targetPlayer, player)
            if success then chatAction(player, err) else chatError(player, err) end
        end
    else
        local success, err = Worlds.HandlerHealPlayers(pSelf.world.id, player)
        if success then chatAction(player, err) else chatError(player, err) end
    end
end)

addCommandHandler('kick', function(player, _, target, ...)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or nil
    if not targetPlayer then
        return chatError(player, 'Player not found')
    end
    
    local reason = table.concat({...}, ' ')
    local success, err = Worlds.HandlerKickPlayer(pSelf.world.id, targetPlayer, player, reason)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('roundtime', function(player, _, time)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerSetRoundTime(pSelf.world.id, time, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('setroundtime', function(player, _, modeName, seconds)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not modeName then
        chatInfo(player, 'Usage: w.setroundtime [mode] [seconds]')
        chatInfo(player, 'Modes: arena, battleground, deathmatch, protection')
        chatInfo(player, 'Use "clear" as seconds to remove override')
        -- Show current values
        local self = Worlds.Instances[pSelf.world.id]
        if self then
            chatTitle(player, '=== Mode Round Times ===')
            chatInfo(player, string.format('Global: %ds', (self.MapManager.RoundTime or 60000) / 1000))
            if next(self.ModeRoundTimes) then
                for mode, ms in pairs(self.ModeRoundTimes) do
                    chatAction(player, string.format('%s: %ds', mode, ms / 1000))
                end
            else
                chatInfo(player, 'No mode overrides set')
            end
            chatTitle(player, '========================')
        end
        return
    end

    if not Worlds.hasPermission(pSelf.world.id, player, 2) then
        return chatError(player, 'You do not have permission to set round times')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then return chatError(player, 'World not found') end

    local mode = modeName:lower()
    if mode ~= 'arena' and mode ~= 'battleground' and mode ~= 'deathmatch'  then
        return chatError(player, 'Invalid mode. Use: arena, battleground, deathmatch, protection')
    end

    if seconds == 'clear' then
        self.ModeRoundTimes[mode] = nil
        Worlds.updateWorld(pSelf.world.id)
        return chatAction(player, string.format('Round time override for %s removed (using global)', mode))
    end

    local secs = tonumber(seconds)
    if not secs or secs < 1 then
        return chatError(player, 'Seconds must be a positive number')
    end

    self.ModeRoundTimes[mode] = secs * 1000
    Worlds.updateWorld(pSelf.world.id)
    chatAction(player, string.format('Round time for %s set to %ds', mode, secs))
end)

addCommandHandler('cycle', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerToggleCycle(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('autoswap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerToggleAutoSwap(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('autopause', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerToggleAutopause(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('resetscore', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local success, err = Worlds.HandlerResetPlayerScores(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('sub', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or player
    local success, err = Worlds.HandlerSetPlayerSubTeam(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err or 'Sub status toggled') else chatError(player, err or 'Sub status toggled') end
end)

addCommandHandler('accept', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end
    
    local targetPlayer = target and getPlayerFromName(target) or nil
    if not targetPlayer then
        return chatError(player, 'Player not found')
    end
    
    local success, err = Worlds.acceptJoinRequest(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('deny', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or nil
    if not targetPlayer then
        return chatError(player, 'Player not found')
    end

    local success, err = Worlds.denyJoinRequest(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

-- ========================================
-- NUEVOS COMANDOS ADMINISTRATIVOS
-- ========================================

-- Comando: w.setteamname - Cambiar nombre de equipo
addCommandHandler('setteamname', function(player, _, teamID, ...)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not teamID or not ... then
        return chatInfo(player, 'Usage: w.setteamname [teamID] [name]')
    end

    local teamName = table.concat({...}, ' ')
    local success, err = Worlds.HandlerSetTeamConfig(pSelf.world.id, tonumber(teamID), 'Name', teamName, player)
    if success then chatAction(player, err or string.format('Team %s name set to: %s', teamID, teamName)) else chatError(player, err or string.format('Team %s name set to: %s', teamID, teamName)) end
end)

-- Comando: w.setteamcolor - Cambiar color de equipo
addCommandHandler('setteamcolor', function(player, _, teamID, r, g, b)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not teamID or not r or not g or not b then
        return chatInfo(player, 'Usage: w.setteamcolor [teamID] [r] [g] [b]')
    end

    local color = {tonumber(r) or 255, tonumber(g) or 255, tonumber(b) or 255}
    local success, err = Worlds.HandlerSetTeamConfig(pSelf.world.id, tonumber(teamID), 'Color', color, player)
    local msg = err or string.format('Team %s color set to RGB(%d, %d, %d)', teamID, color[1], color[2], color[3])
    if success then chatAction(player, msg) else chatError(player, msg) end
end)

-- Comando: w.setteammodel - Cambiar modelo/skin de equipo
addCommandHandler('setteammodel', function(player, _, teamID, model)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not teamID or not model then
        return chatInfo(player, 'Usage: w.setteammodel [teamID] [modelID]')
    end

    local success, err = Worlds.HandlerSetTeamConfig(pSelf.world.id, tonumber(teamID), 'Model', tonumber(model), player)
    if success then chatAction(player, string.format('Team %s model set to: %s', teamID, model)) else chatError(player, string.format('Team %s model set to: %s', teamID, model)) end
end)

-- Comando: w.setweaponammo - Cambiar munición de un arma
addCommandHandler('setweaponammo', function(player, _, weaponEDF, ammo)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not weaponEDF or not ammo then
        return chatInfo(player, 'Usage: w.setweaponammo [weapon] [ammo]')
    end

    local success, err = Worlds.HandlerModifyWeapon(pSelf.world.id, weaponEDF, ammo, nil, player)
    if success then chatAction(player, err or string.format('Weapon %s ammo set to: %s', weaponEDF, ammo)) else chatError(player, err or string.format('Weapon %s ammo set to: %s', weaponEDF, ammo)) end
end)

-- Comando: w.setweaponlimit - Cambiar límite de un arma
addCommandHandler('setweaponlimit', function(player, _, weaponEDF, limit)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not weaponEDF or not limit then
        return chatInfo(player, 'Usage: w.setweaponlimit [weapon] [limit/none]')
    end

    local success, err = Worlds.HandlerModifyWeapon(pSelf.world.id, weaponEDF, nil, limit, player)
    if success then chatAction(player, err or string.format('Weapon %s limit set to: %s', weaponEDF, limit == 'none' and 'none' or limit)) else chatError(player, err or string.format('Weapon %s limit set to: %s', weaponEDF, limit == 'none' and 'none' or limit)) end
end)

-- Comando: w.score - Ver puntuaciones de los equipos
addCommandHandler('score', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end

    chatTitle(player, '=== Team Scores ===')

    for teamID, team in pairs(self.Teams) do
        if not team.isReferee then
            local color = self.Settings.visual_teams_format == 'side' and
                         self.Sides[team.Side].Color or team.Color
            outputChatBox(string.format('Team %d - %s: %d points', teamID, team.Name, team.Score or 0),
                         player, color[1], color[2], color[3])
        end
    end

    chatTitle(player, '===================')
end)

-- Comando: w.tp - Teletransportar a un jugador
function Worlds.HandlerTeleportPlayer(worldID, targetPlayer, x, y, z, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to teleport players'
    end

    if not targetPlayer or not isElement(targetPlayer) then
        return false, 'Invalid player'
    end

    local tx, ty, tz = tonumber(x), tonumber(y), tonumber(z)
    if not tx or not ty or not tz then
        return false, 'Invalid coordinates'
    end

    setElementPosition(targetPlayer, tx, ty, tz)
    chatAction(targetPlayer, string.format('Teleported to %.2f, %.2f, %.2f', tx, ty, tz))
    return true, string.format('Player teleported to %.2f, %.2f, %.2f', tx, ty, tz)
end

addCommandHandler('tp', function(player, _, target, x, y, z)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or player

    if not x or not y or not z then
        return chatInfo(player, 'Usage: w.tp [player] [x] [y] [z]')
    end

    local success, err = Worlds.HandlerTeleportPlayer(pSelf.world.id, targetPlayer, x, y, z, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

-- Comando: w.setarmor - Establecer armadura de un jugador
function Worlds.HandlerSetPlayerArmor(worldID, targetPlayer, armor, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to set armor'
    end

    if not targetPlayer or not isElement(targetPlayer) then
        return false, 'Invalid player'
    end

    local armorAmount = tonumber(armor) or 100
    if armorAmount < 0 or armorAmount > 100 then
        return false, 'Armor must be between 0 and 100'
    end

    setPedArmor(targetPlayer, armorAmount)
    chatAction(targetPlayer, string.format('Your armor has been set to %d', armorAmount))
    return true, string.format('Player armor set to %d', armorAmount)
end

addCommandHandler('setarmor', function(player, _, target, armor)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or player

    if not armor then
        return chatInfo(player, 'Usage: w.setarmor [player] [armor]')
    end

    local success, err = Worlds.HandlerSetPlayerArmor(pSelf.world.id, targetPlayer, armor, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

-- Comando: w.sethealth - Establecer vida de un jugador
function Worlds.HandlerSetPlayerHealth(worldID, targetPlayer, health, controller)
    if not Worlds.hasPermission(worldID, controller, 2) then
        return false, 'You do not have permission to set health'
    end

    if not targetPlayer or not isElement(targetPlayer) then
        return false, 'Invalid player'
    end

    local healthAmount = tonumber(health) or 100
    if healthAmount < 0 or healthAmount > 100 then
        return false, 'Health must be between 0 and 100'
    end

    setElementHealth(targetPlayer, healthAmount)
    chatAction(targetPlayer, string.format('Your health has been set to %d', healthAmount))
    return true, string.format('Player health set to %d', healthAmount)
end

addCommandHandler('sethealth', function(player, _, target, health)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or player

    if not health then
        return chatInfo(player, 'Usage: w.sethealth [player] [health]')
    end

    local success, err = Worlds.HandlerSetPlayerHealth(pSelf.world.id, targetPlayer, health, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

-- Comando: w.giveweapon - Dar un arma a un jugador
function Worlds.HandlerGivePlayerWeapon(worldID, targetPlayer, weaponID, ammo, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to give weapons'
    end

    if not targetPlayer or not isElement(targetPlayer) then
        return false, 'Invalid player'
    end

    local wID = tonumber(weaponID) or 0
    local wAmmo = tonumber(ammo) or 300

    if wID < 0 or wID > 46 then
        return false, 'Invalid weapon ID (0-46)'
    end

    giveWeapon(targetPlayer, wID, wAmmo, true)
    chatAction(targetPlayer, string.format('You received weapon ID %d with %d ammo', wID, wAmmo))
    return true, string.format('Weapon %d given with %d ammo', wID, wAmmo)
end

addCommandHandler('giveweapon', function(player, _, target, weaponID, ammo)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or player

    if not weaponID then
        return chatInfo(player, 'Usage: w.giveweapon [player] [weaponID] [ammo]')
    end

    local success, err = Worlds.HandlerGivePlayerWeapon(pSelf.world.id, targetPlayer, weaponID, ammo, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)


function Worlds.HandlerRemovePlayerWeapons(worldID, targetPlayer, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to remove weapons'
    end

    if not targetPlayer or not isElement(targetPlayer) then
        return false, 'Invalid player'
    end

    takeAllWeapons(targetPlayer)
    chatInfo(targetPlayer, 'All weapons removed')
    return true, 'All weapons removed from player'
end

addCommandHandler('removeweapons', function(player, _, target)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local targetPlayer = target and getPlayerFromName(target) or player
    local success, err = Worlds.HandlerRemovePlayerWeapons(pSelf.world.id, targetPlayer, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('listweapons', function(player, _, page)
    local pageNum = tonumber(page) or 1
    local weaponsPerPage = 15
    local weaponList = {}

    for id = 0, 46 do
        local name = getWeaponNameFromID(id)
        if name and name ~= '' then
            table.insert(weaponList, {id = id, name = name})
        end
    end

    local totalPages = math.ceil(#weaponList / weaponsPerPage)
    pageNum = math.max(1, math.min(pageNum, totalPages))

    local startIdx = (pageNum - 1) * weaponsPerPage + 1
    local endIdx = math.min(startIdx + weaponsPerPage - 1, #weaponList)

    chatTitle(player, string.format('=== Weapons List (Page %d/%d) ===', pageNum, totalPages))

    for i = startIdx, endIdx do
        local weapon = weaponList[i]
        chatInfo(player, string.format('ID %d: %s', weapon.id, weapon.name))
    end

    if pageNum < totalPages then
        chatInfo(player, string.format('Type: w.listweapons %d for next page', pageNum + 1))
    end
    chatTitle(player, '=================================')
end)

addCommandHandler('setteamside', function(player, _, teamID, side)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not teamID or not side then
        return chatInfo(player, 'Usage: w.setteamside [teamID] [side]')
    end

    local success, err = Worlds.HandlerSetTeamConfig(pSelf.world.id, tonumber(teamID), 'Side', tonumber(side), player)
    if success then chatAction(player, err or string.format('Team %s side set to: %s', teamID, side)) else chatError(player, err or string.format('Team %s side set to: %s', teamID, side)) end
end)

function Worlds.HandlerSetSetting(worldID, settingName, value, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to change settings'
    end

    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    if self.Settings[settingName] == nil then
        return false, string.format('Setting "%s" does not exist', settingName)
    end

    self.Settings[settingName] = value
    Worlds.updateWorld(worldID)
    return true, string.format('Setting "%s" set to: %s', settingName, tostring(value))
end

addCommandHandler('settings', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end

    chatTitle(player, '=== World Settings ===')

    local sortedSettings = {}
    for key in pairs(self.Settings) do
        table.insert(sortedSettings, key)
    end
    table.sort(sortedSettings)

    for _, key in ipairs(sortedSettings) do
        local value = self.Settings[key]
        local valueStr = tostring(value)

        if type(value) == 'boolean' then
            valueStr = value and 'enabled' or 'disabled'
        end

        chatInfo(player, string.format('  %s: %s', key, valueStr))
    end

    chatTitle(player, '======================')
end)

addCommandHandler('setvisualformat', function(player, _, format)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not format then
        return chatInfo(player, 'Usage: w.setvisualformat [side/default]')
    end

    if format ~= 'side' and format ~= 'default' then
        return chatError(player, 'Format must be "side" or "default"')
    end

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'visual_teams_format', format, player)
    if success then chatAction(player, err or string.format('Visual format set to: %s', format)) else chatError(player, err or string.format('Visual format set to: %s', format)) end
end)

addCommandHandler('setplayerhealth', function(player, _, health)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not health then
        return chatInfo(player, 'Usage: w.setplayerhealth [health]')
    end

    local healthNum = tonumber(health)
    if not healthNum or healthNum < 0 or healthNum > 100 then
        return chatError(player, 'Health must be between 0 and 100')
    end

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'player_health', healthNum, player)
    if success then chatAction(player, err or string.format('Player initial health set to: %d', healthNum)) else chatError(player, err or string.format('Player initial health set to: %d', healthNum)) end
end)

addCommandHandler('setplayerarmor', function(player, _, armor)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not armor then
        return chatInfo(player, 'Usage: w.setplayerarmor [armor]')
    end

    local armorNum = tonumber(armor)
    if not armorNum or armorNum < 0 or armorNum > 100 then
        return chatError(player, 'Armor must be between 0 and 100')
    end

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'player_armor', armorNum, player)
    if success then chatAction(player, err or string.format('Player initial armor set to: %d', armorNum)) else chatError(player, err or string.format('Player initial armor set to: %d', armorNum)) end
end)

addCommandHandler('setmaxplayers', function(player, _, maxPlayers)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not maxPlayers then
        return chatInfo(player, 'Usage: w.setmaxplayers [number]')
    end

    local maxNum = tonumber(maxPlayers)
    if not maxNum or maxNum < 1 then
        return chatError(player, 'Max players must be at least 1')
    end

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'maxPlayers', maxNum, player)
    if success then chatAction(player, err or string.format('Max players set to: %d', maxNum)) else chatError(player, err or string.format('Max players set to: %d', maxNum)) end
end)

addCommandHandler('setprivate', function(player, _, mode)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not mode then
        return chatInfo(player, 'Usage: w.setprivate [true/false]')
    end

    local privateMode = mode == 'true' or mode == '1' or mode == 'yes'

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'private', privateMode, player)
    if success then chatAction(player, err or string.format('Private mode: %s', privateMode and 'enabled' or 'disabled')) else chatError(player, err or string.format('Private mode: %s', privateMode and 'enabled' or 'disabled')) end
end)

addCommandHandler('setpassword', function(player, _, password)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not password then
        return chatInfo(player, 'Usage: w.setpassword [password/none]')
    end

    local passValue = password == 'none' and false or password

    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'password', passValue, player)
    if success then chatAction(player, err or string.format('Password %s', passValue and 'set' or 'removed')) else chatError(player, err or string.format('Password %s', passValue and 'set' or 'removed')) end
end)

addCommandHandler('togglecycle', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end

    local newValue = not self.Settings.cycle
    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'cycle', newValue, player)
    if success then chatAction(player, err or string.format('Map cycle: %s', newValue and 'enabled' or 'disabled')) else chatError(player, err or string.format('Map cycle: %s', newValue and 'enabled' or 'disabled')) end
end)

addCommandHandler('toggleautoswap', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end

    local newValue = not self.Settings.automatic_team_swap
    local success, err = Worlds.HandlerSetSetting(pSelf.world.id, 'automatic_team_swap', newValue, player)
    if success then chatAction(player, err or string.format('Automatic team swap: %s', newValue and 'enabled' or 'disabled')) else chatError(player, err or string.format('Automatic team swap: %s', newValue and 'enabled' or 'disabled')) end
end)


addCommandHandler('admins', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then
        return chatError(player, 'World not found')
    end

    chatTitle(player, '=== World Staff List ===')

    local adminName = 'None'
    local adminStatus = 'Offline'

    if self.Admin and isElement(self.Admin) then
        adminName = getPlayerName(self.Admin):gsub('#%x%x%x%x%x%x', '')
        adminStatus = 'Online'
        chatAction(player, string.format('Owner/Admin: %s [%s] (Level 4)', adminName, adminStatus))
    elseif self.Admin then
        adminName = 'Unknown'
        adminStatus = 'Offline'
        chatError(player, string.format('Owner/Admin: %s [%s]', adminName, adminStatus))
    else
        chatError(player, 'Owner/Admin: None')
    end

    local onlineMods = {}
    local offlineMods = {}

    for modPlayer, level in pairs(self.Mods) do
        if type(level) == 'number' and level > 0 then
            if isElement(modPlayer) and getElementType(modPlayer) == 'player' then
                table.insert(onlineMods, {name = getPlayerName(modPlayer):gsub('#%x%x%x%x%x%x', ''), level = level})
            else
                table.insert(offlineMods, {name = tostring(modPlayer), level = level})
            end
        end
    end

    chatInfo(player, string.format('Moderators: %d online, %d total', #onlineMods, #onlineMods + #offlineMods))

    if #onlineMods > 0 then
        chatAction(player, '--- Online Moderators ---')
        for i, mod in ipairs(onlineMods) do
            chatAction(player, string.format('  %d. %s (Level %d)', i, mod.name, mod.level))
        end
    else
        chatInfo(player, 'No moderators online')
    end

    if #offlineMods > 0 and #offlineMods <= 5 then
        chatInfo(player, '--- Offline Moderators ---')
        for i, mod in ipairs(offlineMods) do
            chatInfo(player, string.format('  %d. %s (Level %d)', i, mod.name, mod.level))
        end
    elseif #offlineMods > 5 then
        chatInfo(player, string.format('--- %d Offline Moderators (hidden) ---', #offlineMods))
    end

    chatTitle(player, '========================')
end)


addCommandHandler('war', function(player, _, action, typeOrTeamA, teamAOrTeamB, teamBOrPreset, presetArg)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not action then
        chatInfo(player, 'Usage: /war start (spar/cw/duel) [TeamA] [TeamB] [preset]')
        chatInfo(player, '       /war end')
        chatInfo(player, '       /war setduelmap [arena_mapname]')
        chatInfo(player, 'Presets: tactics-league (default), battleground')
        return
    end

    action = action:lower()

    if action == 'start' then
        if not typeOrTeamA then
            chatInfo(player, 'Usage: /war start (spar/cw/duel) [TeamA] [TeamB] [preset]')
            return
        end

        local matchType, teamNameA, teamNameB, presetName

        -- Check if first arg is a match type
        if typeOrTeamA:lower() == 'spar' or typeOrTeamA:lower() == 'cw' or typeOrTeamA:lower() == 'duel' then
            matchType = typeOrTeamA:lower()
            teamNameA = teamAOrTeamB
            teamNameB = teamBOrPreset
            presetName = presetArg
        else
            -- Backwards compatibility: /war start TeamA TeamB
            matchType = 'spar'
            teamNameA = typeOrTeamA
            teamNameB = teamAOrTeamB
            presetName = teamBOrPreset
        end

        if not teamNameA or not teamNameB then
            return chatInfo(player, 'Usage: /war start (spar/cw/duel) [TeamA] [TeamB]')
        end

        if matchType == 'duel' then
            presetName = 'duel'
        else
            presetName = presetName or 'tactics-league'
        end

        local success, err = MatchManager.createMatch(pSelf.world.id, matchType, teamNameA, teamNameB, player, presetName)
        if not success then
            return chatError(player, err)
        end
        chatAction(player, err)
        local startOk, startErr = MatchManager.startMatch(pSelf.world.id, player)
        if not startOk then
            chatError(player, startErr)
        end
    elseif action == 'end' then
        local success, err = MatchManager.endMatch(pSelf.world.id, player)
        if success then chatAction(player, err) else chatError(player, err) end
    elseif action == 'setduelmap' then
        if not Worlds.hasPermission(pSelf.world.id, player) then
            return chatError(player, 'No permission')
        end
        local mapName = typeOrTeamA
        if not mapName then
            local currentMap = MatchManager.DuelMaps[pSelf.world.id] or MatchPresets['duel'].Maps[1]
            chatInfo(player, 'Usage: /war setduelmap [arena_mapname]')
            chatInfo(player, string.format('Current duel map: %s', currentMap))
            return
        end
        -- Verify the map exists as an arena map
        local map = MapManager.getMapFromShortName('arena', mapName) or MapManager.getMapFromResourceName('arena_' .. mapName) or MapManager.getMapFromResourceName(mapName)
        if not map then
            return chatError(player, string.format('Arena map "%s" not found. Use the arena short name (e.g. "20" for arena_20)', mapName))
        end
        MatchManager.DuelMaps[pSelf.world.id] = map.name
        chatAction(player, string.format('Duel map set to: %s', map.name))
    else
        chatInfo(player, 'Usage: /war start (spar/cw/duel) [TeamA] [TeamB] [preset] | /war end | /war setduelmap [map]')
    end
end)

addCommandHandler('round', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local self = Worlds.Instances[pSelf.world.id]
    if not self then return chatError(player, 'World not found') end

    if self.Match and self.Match.active and self.Match.status == 'playing' then
        local success, err = MatchManager.startNextRound(pSelf.world.id, player)
        if not success then
            chatError(player, err)
        end
    elseif not Worlds.hasPermission(pSelf.world.id, player) then
        chatError(player, 'No permission')
    else
        local map = self.Maps[self.MapManager.CurrentRound]
        if map then
            Worlds.startMap(pSelf.world.id, nil, player)
        else
            chatError(player, 'No map configured for this round')
        end
    end
end)

addCommandHandler('endmatch', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local success, err = MatchManager.endMatch(pSelf.world.id, player)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('unpause', function(player)
    executeCommandHandler('pause', player)
end)

addCommandHandler('matchinfo', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local world = Worlds.Instances[pSelf.world.id]
    if not world or not world.Match or not world.Match.active then
        return chatError(player, 'No active match in this world')
    end

    local match = world.Match

    chatTitle(player, '=== Match Information ===')
    chatInfo(player, string.format('Type: %s | Preset: %s', match.type:upper(), match.preset))
    chatInfo(player, string.format('Status: %s', match.status))
    chatInfo(player, string.format('Teams: %s vs %s', match.teamNameA, match.teamNameB))

    local preset = MatchPresets[match.preset]
    if preset and not preset.isSingleMap then
        local currentLeague = match.leagues[match.currentLeagueIndex]
        chatInfo(player, string.format('Current League: %s (%d/%d)', currentLeague.name, match.currentLeagueIndex, #match.leagues))
        chatInfo(player, string.format('League Score: %s %d - %d %s', match.teamNameA, match.leagueScoreA, match.leagueScoreB, match.teamNameB))

        chatInfo(player, '--- League Results ---')
        for i, result in ipairs(match.leagueResults) do
            local status = result.winner and string.format('[Winner: %s]', result.winner) or '[Playing]'
            chatInfo(player, string.format('  %d. %s: %d - %d %s',
                i, result.leagueName, result.scoreA, result.scoreB, status))
        end
    else
        local result = match.leagueResults[1]
        if result then
            chatInfo(player, string.format('Score: %s %d - %d %s', match.teamNameA, result.scoreA, result.scoreB, match.teamNameB))
        end
    end

    if match.type == 'cw' and match.eloData then
        chatInfo(player, '--- ELO Information ---')
        chatInfo(player, string.format('  %s: %d ELO', match.teamNameA, match.eloData.eloA))
        chatInfo(player, string.format('  %s: %d ELO', match.teamNameB, match.eloData.eloB))
    end

    chatInfo(player, string.format('Pauses: %s: %d/%d | %s: %d/%d',
        match.teamNameA, match.teamAPauses, MatchManager.MAX_PAUSES_PER_TEAM,
        match.teamNameB, match.teamBPauses, MatchManager.MAX_PAUSES_PER_TEAM))

    chatTitle(player, '========================')
end)

addCommandHandler('cancelmatch', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    if not Worlds.hasPermission(pSelf.world.id, player) then
        return chatError(player, 'You do not have permission to cancel matches')
    end

    local world = Worlds.Instances[pSelf.world.id]
    if not world or not world.Match or not world.Match.active then
        return chatError(player, 'No active match to cancel')
    end

    world.Match.active = false
    world.Match.status = 'cancelled'

    Worlds.broadcastMessage(pSelf.world.id, 'Match cancelled by admin', {255, 100, 0})
    Worlds.updateWorld(pSelf.world.id)
end)

addCommandHandler('clancreate', function(player, _, clanName, clanTag)
    if not hasObjectPermissionTo(player, "function.kickPlayer", false) then
        return chatError(player, 'Access denied')
    end

    if not clanName or not clanTag then
        return chatInfo(player, 'Usage: w.clancreate [clanName] [clanTag]')
    end

    local success, err = MatchManager.createClan(clanName, clanTag)
    if success then chatAction(player, err) else chatError(player, err) end
end)

addCommandHandler('claninfo', function(player, _, clanName)
    if not clanName then
        return chatInfo(player, 'Usage: w.claninfo [clanName]')
    end

    local clan = MatchManager.getClanByName(clanName)
    if not clan then
        return chatError(player, 'Clan not found')
    end

    chatTitle(player, '=== Clan Information ===')
    chatInfo(player, string.format('Name: %s [%s]', clan.name, clan.tag))
    chatInfo(player, string.format('ELO: %d', clan.elo))
    chatInfo(player, string.format('Record: %dW - %dL - %dD', clan.wins, clan.losses, clan.draws))
    chatTitle(player, '=======================')
end)



addCommandHandler('world', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then
        return chatError(player, 'Error: Player not found')
    end
    
    if pSelf.globalState == 'selectingWorld' then
        triggerClientEvent(player, 'Worlds>UpdateWorldsList', player, Worlds.getWorldsList())
        return
    end

    if pSelf.world.id then
        local success, err = Worlds.leavePlayer(player)
        if not success then
            return chatError(player, 'Error leaving world: ' .. tostring(err))
        end
    else
        pSelf.globalState = 'selectingWorld'
        PlayersManager.updatePlayer(player)
        triggerClientEvent(player, 'Worlds>UpdateWorldsList', player, Worlds.getWorldsList())
    end
    
    chatAction(player, 'Opening world selector...')
end)

addCommandHandler('resetscores', function(player)
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.id then
        return chatError(player, 'You are not in a world')
    end

    local success, err = Worlds.HandlerResetPlayerScores(pSelf.world.id, player)
    if success then
        Worlds.broadcastMessage(pSelf.world.id, ('"%s" reset all scores'):format(player.name), {255, 200, 0})
        chatAction(player, err)
    else
        chatError(player, err)
    end
end)

-- Bind pause_break key to /pause for all players
addEventHandler('onPlayerJoin', root, function()
    bindKey(source, 'pause_break', 'down', 'pause')
end)

addEventHandler('onResourceStart', resourceRoot, function()
    for _, player in ipairs(getElementsByType('player')) do
        bindKey(player, 'pause_break', 'down', 'pause')
    end
end)

-- Clean up cooldowns when player quits
addEventHandler('onPlayerQuit', root, function()
    pauseRequestCooldowns[source] = nil
end)
