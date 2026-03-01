Worlds.Instances = {}
Worlds.InstancesByName = {}
Worlds.Events = {}

function table.size( t )
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count
end
Worlds.registerEvent("onWorldCreated")
Worlds.registerEvent("onWorldDestroyed")
Worlds.registerEvent("onWorldPlayerJoin")
Worlds.registerEvent("onWorldPlayerLeave")
Worlds.registerEvent("onWorldPlayerAdded")
Worlds.registerEvent("onWorldPlayerRemoved")
Worlds.registerEvent("onWorldPlayerTeamSet")
Worlds.registerEvent("onWorldPlayerDamage")
Worlds.registerEvent("onWorldPlayerWasted")
Worlds.registerEvent("onWorldMapStarting")
Worlds.registerEvent("onWorldMapCountdownStart")
Worlds.registerEvent("onWorldMapCountdownEnd")
Worlds.registerEvent("onWorldRoundStart")
Worlds.registerEvent("onWorldRoundTimesup")
Worlds.registerEvent("onWorldRoundEnd")
Worlds.registerEvent("onWorldMatchEnd")
Worlds.registerEvent("onWorldMapEnd")
Worlds.registerEvent("onWorldTeamsSwapped")
Worlds.registerEvent("onWorldWeaponSelected")
Worlds.registerEvent("onWorldSettingsChanged")
Worlds.registerEvent("onWorldAdminChanged")
Worlds.registerEvent("onWorldPauseStateChanged")
Worlds.registerEvent("onWorldTimerUpdate")

function Worlds.triggerWorldEvent(eventName, worldID, ...)
    local world = Worlds.Instances[worldID]
    if not world then return end
    triggerEvent(eventName, resourceRoot, worldID, ...)
    local players = Worlds.getPlayers(worldID)
    for _, pSelf in ipairs(players) do
        if isElement(pSelf.Element) then
            triggerClientEvent(pSelf.Element, eventName, pSelf.Element, worldID, ...)
        end
    end
end

function Worlds.triggerWorldEventForPlayer(eventName, worldID, player, ...)
    triggerEvent(eventName, resourceRoot, worldID, ...)
    if isElement(player) then
        triggerClientEvent(player, eventName, player, worldID, ...)
    end
end

function Worlds.getWorldData(worldID, minimal)
    local world = Worlds.Instances[worldID]
    if not world then return nil end
    local data = {
        id = world.id,
        Name = world.Name,
        Admin = world.Admin and isElement(world.Admin) and world.Admin.name or nil,
        AdminElement = world.Admin,
        Dimension = world.Dimension,
        isPermanent = world.isPermanent,
        isPaused = world.isPaused,
        savedRoundTime = world.isPaused and world.savedRoundTime or nil,
        pauseStartTick = world.isPaused and world.pauseStartTick or nil,
        isUnpausing = world.isUnpausing or false,
        unpauseStartTick = world.isUnpausing and world.unpauseStartTick or nil,
    }
    if not minimal then
        data.Teams = {}
        for teamID, team in pairs(world.Teams) do
            data.Teams[teamID] = {
                id = team.id,
                Side = team.Side,
                Name = team.Name,
                Model = team.Model,
                Color = team.Color,
                Score = team.Score or 0,
                alive_players = team.alive_players or 0,
                total_health = team.total_health or 0,
                team_kills = team.team_kills or 0,
                team_damage = team.team_damage or 0,
                team_deaths = team.team_deaths or 0,
                isReferee = team.isReferee,
            }
        end
        data.Sides = world.Sides
        data.Settings = world.Settings
        data.Weapons = Worlds.getWeapons(worldID)
        data.Maps = world.Maps
        

        data.map = world.map; 
        data.classes = world.classes; 
        data.classesByName = world.classesByName;
        data.matchConfig = world.matchConfig

        data.Match = world.Match; 
        data.Members = Worlds.getPlayers(world.id)
        -- iprint( 'MATCH SYSTEM: '); 
        
        data.Mods = {}
        for mod, _ in pairs(world.Mods) do
            if isElement(mod) then
                table.insert(data.Mods, mod.name)
            end
        end
        data.MapAssets = world.MapAssets
        data.MapManager = world.MapManager
        
        data.allowedPlayers = {}
        for player, allowed in pairs(world.allowedPlayers) do
            if isElement(player) then
                data.allowedPlayers[player.name] = allowed
            end
        end
        data.joinRequests = {}
        for player, requested in pairs(world.joinRequests) do
            if isElement(player) then
                data.joinRequests[player.name] = requested
            end
        end
    end
    return data
end

function Worlds.getMapManagerData(worldID)
    local world = Worlds.Instances[worldID]
    if not world then return nil end
    local mm = world.MapManager
    local data = {
        CurrentRound = mm.CurrentRound,
        RoundTime = mm.RoundTime,
        RoundState = mm.RoundState,
        CurrentMode = mm.CurrentMode,
        isCustomMap = mm.isCustomMap,
    }
    if mm.currentMap then
        data.currentMap = {
            name = mm.currentMap.name,
            mode = mm.currentMap.mode,
        }
    end
    return data
end

function Worlds.getTimersData(worldID)
    local world = Worlds.Instances[worldID]
    if not world then return nil end
    local timersData = {}
    for timerName, timer in pairs(world.Timers) do
        if timer and isTimer(timer) then
            timersData[timerName] = getTimerDetails(timer)
        else
            timersData[timerName] = false
        end
    end
    return timersData
end

function Worlds.createWorld(worldName, worldAdmin, args)
    if not worldName then
        return false, 'World name not provided'
    end
    if Worlds.InstancesByName[worldName] then
        return false, 'World already exists'
    end
    local ID = #Worlds.Instances + 1
    Worlds.Instances[ID] = {}
    local self = Worlds.Instances[ID]
    self.id = ID
    self.Name = worldName
    self.Admin = worldAdmin
    self.Mods = {}
    self.Dimension = math.random(2000, 50000)
    self.Teams = {
        { id = 1, Side = 1, Name = 'A', Model = 176, Color = { 127, 142, 164 } },
        { id = 2, Side = 2, Name = 'B', Model = 170, Color = { 153, 84, 94 } },
        { id = 0, Side = 0, Name = 'REFEREE', Model = 71, Color = { 255, 255, 255 }, isReferee = true },
    }
    self.Sides = {
        { Color = { 127, 142, 164}, Model = 176 },
        { Color = { 153, 84, 94 }, Model = 170 },
    }
    self.Maps = {}
    self.MapManager = { CurrentRound = 1, RoundTime = (60 * 1000)*2.5, RoundState = 'waiting' }
    self.Weapons = {
        { edf = 'deagle', ammo = 3000},
        { edf = 'shotgun', ammo = 3000 },
        { edf = 'm4', ammo = 3000 },
        { edf = 'rifle', ammo = 3000 },
        { edf = 'sniper', ammo = 3000 },
    }
    self.DisconnectedPlayers = {}
    self.Settings = {
        player_health = 100,
        player_armor = 100,
        automatic_team_swap = true,
        cycle = false,
        autopause_on_disconnect = false,
        friendlyFire = false,
        headshot = false,
        freeForAll = false,
        visual_teams_format = 'side',
        maxPlayers = 999,
        private = args and args.private or false,
        password = false,
    }
    self.ModeRoundTimes = {}
    self.joinRequests = {}
    self.allowedPlayers = {}
    self.Timers = {}
    self.isPermanent = args and args.isPermanent or false
    self.adminQueue = {}
    self.adminLeftAt = nil
    self.previousAdmin = nil
    self.lastPlayerLeftAt = nil
    self.emptyWorldTimer = nil
    self.adminTimeoutTimer = nil

    self.Match = { }; 
    self.Match.started = false; 
    self.Match.type = 'spar'; --> duel/spar/cw
    self.Match.preset = 'tactics-league'; 
    self.Match.presetSource = MatchPresets[self.Match.preset]; 
    self.Match.leagueCurrent = 1;
    self.Match.roundCurrent = 1; 
    self.Match.leagueRoadTo = self.Match.presetSource.roadTo; 
    self.Match.roundRoadTo = Configs.MapsByName[self.Match.presetSource.Maps[self.Match.leagueCurrent]].roadTo or 0;


    self.classes = classesData or deepCopy(WConfig.Classes['default'])
    self.classesByName = {}

    for _, class in pairs(self.classes) do
        self.classesByName[class.name] = class
    end

    self.matchConfig = {
        CLOSE_TIME = (60 * 0.1) * 1000,
        START_TIME = (60 * 0.1) * 1000,
        MAX_LAPS = 10,
        SPAWN_OFFSET = 3
    }


    Worlds.InstancesByName[worldName] = self
    Worlds.triggerWorldEvent("onWorldCreated", ID, Worlds.getWorldData(ID))
    return self, 'World created'
end

function Worlds.destroyWorld(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local world = Worlds.Instances[worldID]
    if world.isPermanent then return false, 'Cannot destroy permanent world' end
    local players = Worlds.getPlayers(worldID)
    for _, pSelf in ipairs(players) do
        if isElement(pSelf.Element) then
            Worlds.leavePlayer(pSelf.Element)
            chatError(pSelf.Element, 'This world has been destroyed due to inactivity.')
        end
    end
    if world.Timers then
        for _, timer in pairs(world.Timers) do
            if isTimer(timer) then killTimer(timer) end
        end
    end
    if isTimer(world.emptyWorldTimer) then killTimer(world.emptyWorldTimer) end
    if isTimer(world.adminTimeoutTimer) then killTimer(world.adminTimeoutTimer) end
    triggerEvent("onWorldDestroyed", resourceRoot, worldID, world.Name)
    Worlds.InstancesByName[world.Name] = nil
    Worlds.Instances[worldID] = nil
    return true, 'World destroyed'
end

function Worlds.checkAdminTimeout(worldID)
    if not worldID or not Worlds.Instances[worldID] then return false end
    local world = Worlds.Instances[worldID]
    if not world.adminLeftAt then return false end
    local timeSinceLeft = getTickCount() - world.adminLeftAt
    if timeSinceLeft < 180000 then return false end
    local players = Worlds.getPlayers(worldID)
    if #players > 0 then
        table.sort(players, function(a, b)
            local indexA = table.indexOf(world.adminQueue, a.Element)
            local indexB = table.indexOf(world.adminQueue, b.Element)
            return (indexA or math.huge) < (indexB or math.huge)
        end)
        local newAdmin = players[1]
        if newAdmin and isElement(newAdmin.Element) then
            local oldAdmin = world.Admin
            world.Admin = newAdmin.Element
            world.previousAdmin = nil
            world.adminLeftAt = nil
            chatAction(newAdmin.Element, 'You are now the administrator of this world!')
            for _, pSelf in ipairs(players) do
                if pSelf.Element ~= newAdmin.Element and isElement(pSelf.Element) then
                    chatAction(pSelf.Element, newAdmin.Element.name .. ' is now the administrator of this world.')
                end
            end
            Worlds.triggerWorldEvent("onWorldAdminChanged", worldID, newAdmin.Element, oldAdmin)
        end
    end
    if isTimer(world.adminTimeoutTimer) then
        killTimer(world.adminTimeoutTimer)
        world.adminTimeoutTimer = nil
    end
    return true
end

function Worlds.checkEmptyWorld(worldID)
    if not worldID or not Worlds.Instances[worldID] then return false end
    local world = Worlds.Instances[worldID]
    if world.isPermanent then return false end
    local players = Worlds.getPlayers(worldID)
    if #players > 0 then
        if isTimer(world.emptyWorldTimer) then
            killTimer(world.emptyWorldTimer)
            world.emptyWorldTimer = nil
        end
        world.lastPlayerLeftAt = nil
        return false
    end
    if not world.lastPlayerLeftAt then return false end
    local timeSinceEmpty = getTickCount() - world.lastPlayerLeftAt
    if timeSinceEmpty < 600000 then return false end
    Worlds.destroyWorld(worldID)
    return true
end

function table.indexOf(t, value)
    for i, v in ipairs(t) do
        if v == value then return i end
    end
    return nil
end

function Worlds.getWorldsList()
    local worlds = {}
    for worldID, world in pairs(Worlds.Instances) do
        local members = {}
        for _, player in ipairs(Worlds.getPlayers(worldID)) do
            if player and player.Element then
                table.insert(members, {
                    name = player.Element.name,
                    id = getElementID(player.Element)
                })
            end
        end
        

        local data = Worlds.getWorldData(worldID)
        data.admin = world.Admin and isElement(world.Admin) and {name = world.Admin.name, element = world.Admin} or nil
        table.insert(worlds, data)
    end
    return worlds
end

function Worlds.getPlayersList()
    return PlayersManager.Instances
end

function Worlds.updateTeamStats(worldID)
    local world = Worlds.Instances[worldID]
    if not world then return end
    for _, team in pairs(world.Teams) do
        team.alive_players = 0
        team.total_health = 0
        for _, player in pairs(Worlds.getPlayersInTeam(worldID, team.id)) do
            if player and player.world and player.world.data and player.world.data.state == 'alive' then
                team.total_health = team.total_health + (player.Element.health or 0) + (player.Element.armor or 0)
                team.alive_players = team.alive_players + 1
            end
        end
    end
end

function Worlds.sendFullUpdate(worldID, player)
    if not worldID or not Worlds.Instances[worldID] then return end
    local element = isElement(player) and player or (type(player) == 'table' and player.Element and isElement(player.Element) and player.Element) or nil
    if not element then return end
    Worlds.updateTeamStats(worldID)
    local worldData = Worlds.getWorldData(worldID)
    local mapManager = Worlds.getMapManagerData(worldID)
    local timers = Worlds.getTimersData(worldID)
    local world = Worlds.Instances[worldID]
    worldData.MapManager = mapManager
    worldData.Timers = timers
    worldData.MapAssets = world.MapAssets
   
    worldData.roundEnding = world.roundEnding
    PlayersManager.updatePlayer(element)
    triggerClientEvent(element, 'World>FullSync', element, worldID, worldData)
    triggerClientEvent(element, 'Worlds>UpdateWorldsList', element, Worlds.getWorldsList())
    triggerClientEvent(element, 'Worlds>UpdatePlayerList', element, Worlds.getPlayersList())
end

function Worlds.updateWorldForPlayer(worldID, player, args, abs)
    Worlds.sendFullUpdate(worldID, player)
end

function Worlds.updateWorld(worldID, args)
    if not worldID or not Worlds.Instances[worldID] then return end
    Worlds.updateTeamStats(worldID)
    for _, v in pairs(Worlds.getPlayers(worldID)) do
        Worlds.sendFullUpdate(worldID, v.Element)
    end
end

function Worlds.getWorld(worldName)
    if not worldName then return false, 'World name not provided' end
    if not Worlds.InstancesByName[worldName] then return false, 'World not found' end
    return Worlds.InstancesByName[worldName], 'World found'
end

function Worlds.getMaps(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    return Worlds.Instances[worldID].Maps, 'Maps found'
end

function Worlds.getNextMap(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local Maps = Worlds.Instances[worldID].Maps
    local sMapManager = Worlds.Instances[worldID].MapManager
    sMapManager.CurrentRound = sMapManager.CurrentRound == #Maps and 1 or sMapManager.CurrentRound + 1
    return sMapManager.CurrentRound, 'Map found'
end
function Worlds.startMap(worldID, mapName, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not mapName and not self.Maps[self.MapManager.CurrentRound] then return false, 'Map not found' end
    local map = mapName and MapManager.getMapFromResourceName(mapName) or MapManager.getMapFromResourceName(self.Maps[self.MapManager.CurrentRound])
    self.MapManager.isCustomMap = mapName and MapManager.getMapFromResourceName(mapName) and true or false
    if not map then return false, 'Map not found' end
    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    if self.MapManager.RoundState ~= 'waiting' and self.MapManager.RoundState ~= 'endedMap' then return false, 'Round not waiting or ended' end
    self.MapManager.currentMap = map
    self.MapManager.RoundState = 'startingMap'
    Worlds.resetWeaponLimits(worldID)
    MapManager.loadMap(worldID, map, self.Dimension)
    self.MapManager.CurrentMode = mode.FriendlyName or mode.Name
    mode.onMapStarting(self, map, controller)
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        if v.world.data.team and v.world.data.team.id and Worlds.getTeam(worldID, v.world.data.team.id) and not v.world.data.team.sub then
            local team = Worlds.getTeam(worldID, v.world.data.team.id)
            if not team.isReferee then
                local ok, result, msg = pcall(Worlds.addPlayer, worldID, v.Element, true)
                if not ok then
                    outputDebugString(('[Worlds] Error adding player %s: %s'):format(tostring(v.Element.name), tostring(result)), 1)
                elseif not result then
                    outputDebugString(('[Worlds] Failed to add player %s: %s'):format(tostring(v.Element.name), tostring(msg)), 2)
                end
            end
        end
    end
    self.Timers['startMap'] = setTimer(function(wID) Worlds.startRoundCountdown(wID) end, 5000, 1, worldID)
    self.Timers['weaponSelect'] = setTimer(function(wID)
    end, 15000, 1, worldID)
    local mapInfo = {
        name = map.name,
        mode = map.mode,
        modeName = self.MapManager.CurrentMode,
        isCustom = self.MapManager.isCustomMap,
        roundNumber = self.MapManager.CurrentRound,
        totalMaps = #self.Maps,
    }
    Worlds.updateTeamStats(worldID)
    Worlds.triggerWorldEvent("onWorldMapStarting", worldID, mapInfo, Worlds.getTimersData(worldID), self.MapAssets, self.Teams)
    return self.MapManager.CurrentRound, 'Map Starting'
end

function Worlds.startRoundCountdown(worldID)
    if not worldID then return false, 'World ID not provided ' .. tostring(worldID) end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    if self.MapManager.RoundState ~= 'startingMap' then return false, 'Map wasnt started' end
    self.MapManager.RoundState = 'countdown'
    local countdownTime = mode.Settings.CountdownTime or 3000
    self.Timers['countdown'] = setTimer(function(wID)
        mode.onMapCountdownEnd(self, map)
        Worlds.triggerWorldEvent("onWorldMapCountdownEnd", wID)
        Worlds.startRound(wID)
    end, countdownTime, 1, worldID)
    mode.onMapCountdownStart(self, map)
    Worlds.triggerWorldEvent("onWorldMapCountdownStart", worldID, countdownTime, Worlds.getTimersData(worldID))
    return self.MapManager.CurrentRound, 'Map Countdown Started'
end

function Worlds.startRound(worldID, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    if self.MapManager.RoundState ~= 'countdown' then return false, 'Map not starting' end
    self.MapManager.RoundState = 'started'
    Worlds.resetWeaponLimits(worldID)
    -- Reset team round stats
    for _, team in pairs(self.Teams) do
        team.team_kills = 0
        team.team_damage = 0
        team.team_deaths = 0
    end
    mode.onRoundStart(self, controller)
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        toggleAllControls(v.Element, true)
        setElementFrozen(v.Element, false)
    end
    local modeName = map.mode and map.mode:lower() or nil
    local roundTime = (modeName and self.ModeRoundTimes[modeName]) or self.MapManager.RoundTime or 60*3.5
    self.Timers['round'] = setTimer(function(wID) Worlds.onRoundTimesup(wID) end, roundTime, 1, worldID)
    Worlds.triggerWorldEvent("onWorldRoundStart", worldID, roundTime, Worlds.getTimersData(worldID), self.Teams )
    Worlds.updateTeamStats(worldID)
    Worlds.updateWorld(worldID)
    return self.MapManager.CurrentRound, 'Round started'
end

function Worlds.onRoundTimesup(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    if self.MapManager.RoundState ~= 'started' then return false, 'Round not started' end
    self.MapManager.RoundState = 'timesup'
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        if v.world.data and v.world.data.state and v.world.data.state ~= 'lobby' then
            setElementFrozen(v.Element, true)
            toggleAllControls(v.Element, false, true, false)
        end
    end
    mode.onRoundTimesup(self, args)
    Worlds.triggerWorldEvent("onWorldRoundTimesup", worldID, Worlds.getTimersData(worldID))
    Worlds.updateTeamStats(worldID)
    Worlds.updateWorld(worldID)
    return self.MapManager.CurrentRound, 'Round timesup'
end

function Worlds.endRound(worldID, args, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    local roundState = self.MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'startingMap' and roundState ~= 'countdown' and roundState ~= 'timesup' then
        return false, 'Round not started ' .. tostring(roundState)
    end
    if (args and not args.force) and self.MapManager.RoundState ~= 'timesup' then return false, 'Round not timesup' end
    self.roundEnding = args
    if args and args.force then
        if self.Timers['round'] and isTimer(self.Timers['round']) then
            local time = getTimerDetails(self.Timers['round'])
            self.roundEnding.roundDuration = time
            self.roundEnding.maxDuration = self.MapManager.RoundTime
            killTimer(self.Timers['round'])
        else
            self.roundEnding.roundDuration = 0
            self.roundEnding.maxDuration = self.MapManager.RoundTime
        end
        for k, v in pairs(self.Timers) do
            if isTimer(v) then killTimer(v) end
        end
    else
        self.roundEnding.roundDuration = 0
        self.roundEnding.maxDuration = self.MapManager.RoundTime
    end
    mode.onRoundEnd(self, args, controller)
    self.MapManager.RoundState = 'ended'
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        if v.world.data and v.world.data.state and v.world.data.state ~= 'lobby' then
            setElementFrozen(v.Element, true)
            toggleAllControls(v.Element, false, true, false)
            v.world.data.state = 'waiting'
        end
    end
    -- Snapshot teams BEFORE swap so TopRound shows correct round colors
    local teamsSnapshot = self.Teams
    if not args.no_effect then
        self.Timers['endMap'] = setTimer(function(wID) Worlds.endMap(wID) end, 4000, 1, worldID)
        local winnerTeam = Worlds.getTeam(worldID, args.winner)
        if winnerTeam and args.winner ~= 'draw' then
            winnerTeam.Score = (winnerTeam.Score or 0) + 1
        end
        teamsSnapshot = {}
        for i, team in pairs(self.Teams) do
            teamsSnapshot[i] = {}
            for k, v in pairs(team) do
                teamsSnapshot[i][k] = v
            end
            -- Deep copy Color table
            if team.Color then
                teamsSnapshot[i].Color = {unpack(team.Color)}
            end
        end
        MatchManager.onRoundEnd(worldID, args)
        local isMatchDraw = MatchManager.shouldRepeatMap(worldID)
        if not isMatchDraw then
            if self.Settings.automatic_team_swap and (args and args.swap ~= false and true) then
                if winnerTeam and args.winner ~= 'draw' then Worlds.swapTeams(worldID) end
            end
        end
        if self.Settings.cycle and (args and args.cycle ~= false and true) then
            if winnerTeam and args.winner ~= 'draw' and not self.MapManager.isCustomMap then
                self.MapManager.CurrentRound = Worlds.getNextMap(worldID)
            end
        end
    else
        Worlds.endMap(worldID)
    end
    local roundEndData = {
        winner = args.winner,
        wintext = args.wintext,
        playerStats = args.playerStats,
        roundDuration = self.roundEnding and self.roundEnding.roundDuration,
        maxDuration = self.roundEnding and self.roundEnding.maxDuration,
        teams = teamsSnapshot,
        no_effect = args.no_effect,
        freeForAll = args.freeForAll or false,
    }
    Worlds.triggerWorldEvent("onWorldRoundEnd", worldID, roundEndData, Worlds.getTimersData(worldID))
    return self.MapManager.CurrentRound, 'Round ended'
end

function Worlds.endMap(worldID, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    if self.MapManager.RoundState ~= 'ended' then return false, 'Map not ended' end
    self.MapManager.RoundState = 'waiting'


    if( MapArea and MapArea.stopTransformationProgressive ) then 
        MapArea.stopTransformationProgressive( self.id );  
    end 
    if( MapArea and MapArea.destroyMapRectangle )then 
        MapArea.destroyMapRectangle( self.id ); 
    end 
    
    mode.onMapEnd(self, controller)

    -- Clear round state data from disconnected players (round is over, no more reinstate to same round)
    if self.DisconnectedPlayers then
        for serial, data in pairs(self.DisconnectedPlayers) do
            if data.roundState then
                data.roundState = nil
            end
        end
    end

    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local pSelf = PlayersManager.getPlayerFromElement(v.Element)
        setElementFrozen(v.Element, false)
        toggleAllControls(v.Element, true)
        local pDM = pSelf.world.data and pSelf.world.data.dm and pSelf.world.data.dm.id
        if pDM and tonumber(pDM) then
            Worlds.spawnPlayerInDM(worldID, v.Element, pDM)
        else
            Worlds.spawnPlayerInLobby(worldID, v.Element)
        end
    end
    local willCycle = (self.roundEnding and not self.roundEnding.no_effect) and self.Settings.cycle
    local isMatchRepeat = MatchManager.shouldRepeatMap(worldID)
    if isMatchRepeat then
        local currentMap = self.roundEnding and map and map.name
        if currentMap then
            self.Timers['cycle'] = setTimer(function(wID, mName) Worlds.startMap(wID, mName) end, 1500, 1, worldID, currentMap)
        end
    elseif willCycle then
        self.Timers['cycle'] = setTimer(function(wID) Worlds.startMap(wID) end, 1500, 1, worldID)
    end
    local mapEndData = {
        mapName = map.name,
        willCycle = willCycle or isMatchRepeat,
        nextRound = self.MapManager.CurrentRound,
    }
    self.roundEnding = nil
    Worlds.triggerWorldEvent("onWorldMapEnd", worldID, mapEndData, Worlds.getTimersData(worldID))
    
    MapManager.clean(worldID)
    self.MapAssets = nil
    self.MapManager.isCustomMap = false
    
    return self.MapManager.CurrentRound, 'Map ended'
end

function Worlds.restartMap(worldID, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local map = self.MapManager.currentMap
    if self.MapManager.RoundState == 'ended' then return false, 'Map already ended' end
    if self.MapManager.RoundState == 'waiting' then return false, 'Map is waiting' end
    
    if not map then return false, 'Map not found' end
    local mode = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end


    self.MapManager.RoundState = 'waiting'
    
    mode.onMapEnd(self, controller)
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local pSelf = PlayersManager.getPlayerFromElement(v.Element)
        setElementFrozen(v.Element, false)
        toggleAllControls(v.Element, true)
        local pDM = pSelf.world.data and pSelf.world.data.dm and pSelf.world.data.dm.id
        if pDM and tonumber(pDM) then
            Worlds.spawnPlayerInDM(worldID, v.Element, pDM)
        else
            Worlds.spawnPlayerInLobby(worldID, v.Element)
        end
    end

    self.Timers['cycle'] = setTimer(function(wID, map) Worlds.startMap(wID, map) end, 500, 1, worldID, map.name)

    local mapEndData = {
        mapName = map.name,
        willCycle = true,
        nextRound = self.MapManager.CurrentRound,
    }
    self.roundEnding = nil
    Worlds.triggerWorldEvent("onWorldMapEnd", worldID, mapEndData, Worlds.getTimersData(worldID))
    
    MapManager.clean(worldID)
    self.MapAssets = nil
    self.MapManager.isCustomMap = false
    
    return self.MapManager.CurrentRound, 'Map ended'
end 

function Worlds.isPlayerSub( worldID, player )
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if pSelf.world.id ~= worldID then return false, 'Player inst in world id assigned' end
    return pSelf.world.data and pSelf.world.data.team and pSelf.world.data.team.sub; 
end 

function Worlds.joinPlayer(worldID, player)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if pSelf.world.id then return false, 'Player already in world' end
    if not table.indexOf(self.adminQueue, player) then table.insert(self.adminQueue, player) end
    
    if self.previousAdmin == player then
        self.Admin = player
        self.previousAdmin = nil
        self.adminLeftAt = nil
        if isTimer(self.adminTimeoutTimer) then
            killTimer(self.adminTimeoutTimer)
            self.adminTimeoutTimer = nil
        end
        chatAction(player, 'You are now the administrator of this world again!')
    elseif self.adminLeftAt then
        local timeSinceLeft = getTickCount() - self.adminLeftAt
        if timeSinceLeft >= 180000 then
            self.Admin = player
            self.previousAdmin = nil
            self.adminLeftAt = nil
            if isTimer(self.adminTimeoutTimer) then
                killTimer(self.adminTimeoutTimer)
                self.adminTimeoutTimer = nil
            end
            chatAction(player, 'You are now the administrator of this world!')
        end
    elseif not self.Admin or not isElement(self.Admin) then
        self.Admin = player
        self.previousAdmin = nil
        chatAction(player, 'You are now the administrator of this world!')
    end
  
    if isTimer(self.emptyWorldTimer) then
        killTimer(self.emptyWorldTimer)
        self.emptyWorldTimer = nil
    end
    self.lastPlayerLeftAt = nil
    fadeCamera(pSelf.Element, true)
    pSelf.globalState = self.Settings.freeForAll and 'play' or 'selectingTeam'
    pSelf.world.id = worldID
    pSelf.world.data = {}
    local data = pSelf.world.data; 
    data.state = 'lobby'
    data.team = { sub = false }
    if self.Settings.freeForAll then
        data.team.id = 1
    end
    player:setDimension(self.Dimension)
    

    data.stats = {

        roundKills = 0; 
        roundDamage = 0; 
        roundDeaths = 0; 
        kills = 0; 
        damage = 0; 
        deaths = 0; 
    }

    -- Check for disconnected player data to reinstate
    local serial = getPlayerSerial(player)
    self.DisconnectedPlayers = self.DisconnectedPlayers or {}
    local savedData = serial and self.DisconnectedPlayers[serial] or nil
    
    if savedData then
        -- Restore cumulative stats
        if savedData.stats then
            data.stats.kills = savedData.stats.kills or 0
            data.stats.damage = savedData.stats.damage or 0
            data.stats.deaths = savedData.stats.deaths or 0
            data.stats.roundKills = savedData.stats.roundKills or 0
            data.stats.roundDamage = savedData.stats.roundDamage or 0
            data.stats.roundDeaths = savedData.stats.roundDeaths or 0
        end
        
        -- Restore team if they had one
        if savedData.teamID then
            local team = Worlds.getTeam(worldID, savedData.teamID)
            if team then
                data.team.id = savedData.teamID
                data.team.sub = savedData.teamSub or false
                pSelf.globalState = 'play'
                
                if self.Settings.freeForAll then
                    setPlayerNametagColor(player, 255, 255, 255, 255)
                else
                    local model = team.isReferee and team.Model or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Model or team.Model
                    local color = team.isReferee and team.Color or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Color or team.Color
                    if model then
                        player:setModel(model)
                        setPlayerNametagColor(player, unpack(color))
                    end
                end
            end
        end
        
        -- Restore round state if same round is still active
        local roundState = self.MapManager.RoundState
        local currentMap = self.MapManager.currentMap
        if savedData.roundState 
            and (roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown')
            and savedData.roundState.currentRound == self.MapManager.CurrentRound
            and savedData.roundState.mapName == (currentMap and currentMap.name or nil)
            and savedData.teamID and not savedData.teamSub then
            
            -- Schedule reinstate after full join completes
            local rs = savedData.roundState
            setTimer(function()
                if not isElement(player) then return end
                local p = PlayersManager.getPlayerFromElement(player)
                if not p or p.world.id ~= worldID then return end
                local w = Worlds.Instances[worldID]
                if not w then return end
                local curRoundState = w.MapManager.RoundState
                if curRoundState ~= 'started' and curRoundState ~= 'startingMap' and curRoundState ~= 'countdown' then return end
                
                local teamObj = Worlds.getTeam(worldID, savedData.teamID)
                if not teamObj or teamObj.isReferee then return end
                
                local mdl, clr
                if w.Settings.freeForAll then
                    mdl = p.world.data.freeroamSkin or getElementModel(player)
                    if mdl == 0 then mdl = 4 end
                    clr = {255, 255, 255}
                else
                    mdl = w.Settings.visual_teams_format == 'side' and w.Sides[teamObj.Side].Model or teamObj.Model
                    clr = w.Settings.visual_teams_format == 'side' and w.Sides[teamObj.Side].Color or teamObj.Color
                end
                
                spawnPlayer(player, rs.posX, rs.posY, rs.posZ, rs.rotZ, mdl, rs.interior)
                player:setDimension(w.Dimension)
                player:setHealth(rs.health)
                player:setArmor(rs.armor)
                player:setModel(mdl or 4)
                player:setNametagColor(clr[1], clr[2], clr[3], 255)
                takeAllWeapons(player)
                for _, wp in ipairs(rs.weapons) do
                    giveWeapon(player, wp.id, wp.ammo)
                end
                p.world.data.state = 'alive'
                p.world.data.lastAdd = getTickCount()
                p.world.data.fired = false
                setCameraTarget(player, player)
                
                if curRoundState ~= 'started' then
                    toggleAllControls(player, false, true, false)
                    player:setFrozen(true)
                else
                    toggleAllControls(player, true)
                    setElementFrozen(player, false)
                end
                
                if w.isPaused then
                    toggleAllControls(player, false, true, false)
                    player:setFrozen(true)
                end
                
                local points = MapManager.Worlds[w.id] and MapManager.Worlds[w.id].ColyPoints
                if points then
                    triggerClientEvent(player, 'ColPoly>Destroy', player, w.id)
                    triggerClientEvent(player, 'ColPoly>Create', player, w.id, Vector2Table(points), w.Dimension, 128, 0, 0, 255, 12)
                end
                
                Worlds.updateTeamStats(worldID)
                PlayersManager.updatePlayer(player)
                Worlds.sendFullUpdate(worldID, player)
                
                Worlds.broadcastMessage(worldID, ('"%s" reconnected and was reinstated in the round'):format(player.name), {70, 219, 2})
            end, 1500, 1)
        else
            -- No round reinstate, just spawn in lobby if they have a team
            if savedData.teamID then
                Worlds.spawnPlayerInLobby(worldID, player)
            end
        end
        
        -- Remove saved data after reinstate
        self.DisconnectedPlayers[serial] = nil
        
        chatAction(player, 'Your previous stats have been restored!')
    end

    local map = self.MapManager.currentMap or false
    if map then
        local mode = ModesManager.getMode(map.mode)
        if mode then mode.onPlayerJoin(self, pSelf) end
    end
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local str = (v.Element ~= pSelf.Element and '(aad)Player "%s" joined in your mode!' or '(aad)%s Welcome to this mode!'):format(pSelf and pSelf.Element.name or 'Unknown')
        chatAction(v.Element, str)
    end
    player:setDimension(self.Dimension)
    PlayersManager.updatePlayer(player)
    Worlds.sendFullUpdate(worldID, player)
    local playerInfo = { name = player.name, id = getElementID(player), element = player}
    Worlds.triggerWorldEvent("onWorldPlayerJoin", worldID, playerInfo)
    
    for _, p in ipairs(getElementsByType('player')) do
        local targetSelf = PlayersManager.getPlayerFromElement(p)
        if targetSelf and targetSelf.globalState == 'selectingWorld' then
            triggerClientEvent(p, 'Worlds>UpdateWorldsList', p, Worlds.getWorldsList())
        end
    end
    
    return true, 'Player joined'
end

function Worlds.leavePlayer(player)
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    local worldID = pSelf.world.id
    local self = Worlds.Instances[worldID]
    local playerInfo = { name = player.name, id = getElementID(player) }

    -- Save player stats for reinstate before leaving
    if self and pSelf.world.data and pSelf.world.data.stats then
        local serial = getPlayerSerial(player)
        if serial then
            self.DisconnectedPlayers = self.DisconnectedPlayers or {}
            self.DisconnectedPlayers[serial] = {
                serial = serial,
                name = player.name,
                teamID = pSelf.world.data.team and pSelf.world.data.team.id or nil,
                teamSub = pSelf.world.data.team and pSelf.world.data.team.sub or false,
                stats = {
                    kills = pSelf.world.data.stats.kills or 0,
                    damage = pSelf.world.data.stats.damage or 0,
                    deaths = pSelf.world.data.stats.deaths or 0,
                    roundKills = pSelf.world.data.stats.roundKills or 0,
                    roundDamage = pSelf.world.data.stats.roundDamage or 0,
                    roundDeaths = pSelf.world.data.stats.roundDeaths or 0,
                },
                disconnectedAt = getTickCount(),
            }
        end
    end

    -- Si el jugador está alive en ronda activa, primero sacarlo de la ronda
    if self and pSelf.world.data and pSelf.world.data.state == 'alive' then
        local roundState = self.MapManager.RoundState
        if roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown' or roundState == 'timesup' then
            Worlds.removePlayer(worldID, player)
        end
    end

    if self then
        local map = self.MapManager.currentMap
        if map then 
            local mode = ModesManager.getMode(map.mode)
            if( mode ) then 
                mode.onPlayerLeave(self, pSelf)
            end 
        end
        local queueIndex = table.indexOf(self.adminQueue, player)
        if queueIndex then table.remove(self.adminQueue, queueIndex) end
        local wasAdmin = (self.Admin == player)
        if wasAdmin then
            self.previousAdmin = player
            self.Admin = player
            self.adminLeftAt = getTickCount()
            if isTimer(self.adminTimeoutTimer) then killTimer(self.adminTimeoutTimer) end
            self.adminTimeoutTimer = setTimer(function() Worlds.checkAdminTimeout(worldID) end, 180000, 1)
        end
        pSelf.world.id = false
        pSelf.world.data = {}
        local remainingPlayers = Worlds.getPlayers(worldID)
        if #remainingPlayers <= 1 then
            self.lastPlayerLeftAt = getTickCount()
            if isTimer(self.emptyWorldTimer) then killTimer(self.emptyWorldTimer) end
            self.emptyWorldTimer = setTimer(function() Worlds.checkEmptyWorld(worldID) end, 600000, 1)
        end
        Worlds.triggerWorldEvent("onWorldPlayerLeave", worldID, playerInfo)
    else
        pSelf.world.id = false
        pSelf.world.data = {}
    end
    Mines.clearPlayerMines(player)
    pSelf.globalState = 'selectingWorld'
    PlayersManager.updatePlayer(player)
    triggerClientEvent(player, 'World>FullSync', player, nil, {})
    
    for _, p in ipairs(getElementsByType('player')) do
        local targetSelf = PlayersManager.getPlayerFromElement(p)
        if targetSelf and targetSelf.globalState == 'selectingWorld' then
            triggerClientEvent(p, 'Worlds>UpdateWorldsList', p, Worlds.getWorldsList())
        end
    end
    
    return true, 'Player left'
end

function Worlds.getPlayers(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local players = {}
    for _, player in ipairs(getElementsByType('player')) do
        local pSelf = PlayersManager.getPlayerFromElement(player)
        if pSelf.world and pSelf.world.id == worldID then table.insert(players, pSelf) end
    end
    return players
end

function Worlds.addPlayer(worldID, player, force, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    if not isElement(player) then return false, 'Player not element' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    if pSelf.world.id ~= worldID then return false, 'Player isnt in this world' end
    if not pSelf.world.data then pSelf.world.data = {} end
    local data = pSelf.world.data
    if (not data.team) or (data.team and not data.team.id) then return false, 'Player not in team' end
    local playerTeamObj = Worlds.getTeam(worldID, data.team.id)
    if not playerTeamObj then return false, 'Team not found' end
    -- CW restriction: only clan members can play
    local cwAllowed, cwErr = MatchManager.canPlayerPlayInCW(worldID, player)
    if not cwAllowed then return false, cwErr end
    local roundState = self.MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'startingMap' then return false, 'Round not started' end
    local spawns = Worlds.getTeamSpawns(worldID, data.team.id)
    if not spawns or type(spawns) ~= 'table' or #spawns == 0 then return false, 'Spawn not found' end
    local spawn = spawns[math.random(#spawns)]
    if not spawn then return false, 'Spawn not found' end
    if data.state ~= 'alive' or force then
        local model = self.Settings.visual_teams_format == 'side' and self.Sides[playerTeamObj.Side].Model or playerTeamObj.Model
        local color = self.Settings.visual_teams_format == 'side' and self.Sides[playerTeamObj.Side].Color or playerTeamObj.Color
        if self.Settings.freeForAll then
            model = pSelf.world.data.freeroamSkin or getElementModel(player)
            if model == 0 then model = 4 end
            color = {255, 255, 255}
        end
        spawnPlayer(player, spawn.posX, spawn.posY, spawn.posZ, spawn.rotZ, model, spawn.interior)
        pSelf.world.data.lastAdd = getTickCount()
        pSelf.world.data.fired = false
        player:setDimension(self.Dimension)
        player:setHealth(self.Settings.player_health or 100)
        player:setArmor(self.Settings.player_armor or 0)
        takeAllWeapons(player)
        player:setModel(model or 4)
        player:setNametagColor(color[1], color[2], color[3], 255)
        data.state = 'alive'
        setCameraTarget( player, player ); 
        
        -- Don't reset round stats if re-added mid-round (e.g. after death or remove+add)
        if self.MapManager.RoundState ~= 'started' then
            data.stats.roundDamage = 0; 
            data.stats.roundDeaths = 0; 
            data.stats.roundKills = 0; 
        end
        
        if self.MapManager.RoundState ~= 'started' then
            toggleAllControls(player, false, true, false)
            player:setFrozen(true)
        end
        local map = self.MapManager.currentMap
        if( map and map.mode and map.mode:lower() == 'battleground' ) then 
            Worlds.triggerWorldEventForPlayer('onBattlegroundRequestOpenPanel', worldID, player)
        end
    else
        return false, 'Player already added'
    end
    Worlds.updateTeamStats(worldID)
    local points = MapManager.Worlds[self.id].ColyPoints
    triggerClientEvent(player, 'ColPoly>Destroy', player, self.id)
    triggerClientEvent(player, 'ColPoly>Create', player, self.id, Vector2Table(points), self.Dimension, 128, 0, 0, 255, 12)
    PlayersManager.updatePlayer(player)
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    mode.onPlayerAdded(self, pSelf, controller)
    local playerInfo = { name = player.name, id = getElementID(player), team = data.team.id, state = data.state }
    Worlds.triggerWorldEventForPlayer("onWorldPlayerAdded", worldID, player, playerInfo)
    return true, 'Player added'
end

function Worlds.removePlayer(worldID, player, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    if not isElement(player) then return false, 'Player not element' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    if pSelf.world.id ~= worldID then return false, 'Player isnt in this world' end
    if not pSelf.world.data then pSelf.world.data = {} end
    local data = pSelf.world.data
    if (not data.team) or (data.team and not data.team.id) then return false, 'Player not in team' end
    if not Worlds.getTeam(worldID, data.team.id) then return false, 'Team not found' end
    local spawns = Worlds.getTeamSpawns(worldID, data.team.id)
    if not spawns or type(spawns) ~= 'table' or #spawns == 0 then return false, 'Spawn not found' end
    local spawn = spawns[math.random(#spawns)]
    local roundState = self.MapManager.RoundState
    if roundState == 'started' and data.state == 'alive' then
        local map = self.MapManager.currentMap
        if not map then return false, 'Map not found' end
        local mode, err = ModesManager.getMode(map.mode)
        if not mode then return false, 'Mode not found' end
        mode.onPlayerRemoved(self, pSelf, controller)
        player:setDimension(self.Dimension)
        takeAllWeapons(player)
        player:kill()
        data.state = 'die'
        local playerInfo = { name = player.name, id = getElementID(player), team = data.team.id }
        Worlds.triggerWorldEvent("onWorldPlayerRemoved", worldID, playerInfo)
    else
        return false, 'Player already dead'
    end
    Worlds.updateTeamStats(worldID)
    PlayersManager.updatePlayer(player)
    Worlds.sendFullUpdate(worldID, player)
    return true, 'Player removed'
end

function Worlds.getTeamSpawns(worldID, teamid)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if teamid == nil then return false, 'Team ID not provided' end
    local team = Worlds.getTeam(worldID, teamid)
    if not team then return false, 'Team not found' end

    if team.isReferee then
        return {}, 'Referee team has no spawns'
    end

    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local spawns = MapManager.getMapSpawnPoints(map)
    if not spawns then return false, 'Map spawns not found' end

    -- Deathmatch mode: mix all team spawns into one pool
    local mode = map.mode and ModesManager.getMode(map.mode)
    if mode and mode.Settings and mode.Settings.MixedSpawns then
        local allSpawns = {}
        for _, spawnList in pairs(spawns) do
            for _, spawn in ipairs(spawnList) do
                table.insert(allSpawns, spawn)
            end
        end
        if #allSpawns == 0 then return false, 'No spawns found' end
        return allSpawns, 'Mixed spawns found'
    end

    if not spawns['team' .. team.Side] then return false, 'Team spawns not found' end
    return spawns['team' .. team.Side], 'Team spawns found'
end

function Worlds.setPlayerTeam(worldID, player, teamid, sub, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    if not isElement(player) then return false, 'Player not element' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    if pSelf.world.id ~= worldID then return false, 'Player isnt in this world' end
    if not pSelf.world.data then pSelf.world.data = {} end
    local data = pSelf.world.data
    if teamid == nil then return false, 'Team ID not provided' end
    local team = Worlds.getTeam(worldID, teamid)
    if not team then return false, 'Team not found' end
    if not data.team then data.team = {} end
    local oldTeam = data.team.id
    data.team.id = teamid
    data.team.sub = sub
    Mines.clearPlayerMines(player)
    pSelf.globalState = 'play'
    local state = data.state
    local roundState = self.MapManager.RoundState or false
    if not isPedDead(player) then
        local model = team.isReferee and team.Model or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Model or team.Model
        local color = team.isReferee and team.Color or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Color or team.Color
        if self.Settings.freeForAll then
            color = {255, 255, 255}
        elseif model then
            player:setModel(model)
        end
        if color then
            setPlayerNametagColor(player, unpack(color))
        end
    end
    if roundState == 'startingMap' or roundState == 'countdown' then
        Worlds.spawnPlayerInLobby(worldID, player)
    else
        Worlds.spawnPlayerInLobby(worldID, player)
    end
    PlayersManager.updatePlayer(player)
    Worlds.sendFullUpdate(worldID, player)
    local map = self.MapManager.currentMap or false
    if not map then return true, 'Player team set' end
    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return true, 'Player team set' end
    mode.onPlayerTeamSet(self, pSelf, teamid, controller)
    local teamInfo = { playerName = player.name, playerId = getElementID(player), newTeam = teamid, oldTeam = oldTeam, isSub = sub }
    Worlds.triggerWorldEvent("onWorldPlayerTeamSet", worldID, teamInfo)
    return true, 'Player team set'
end
function Worlds.getRefereeTeam(worldID)
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    local team = false; 
    for k, v in pairs( self.Teams ) do 
        if( v.id == 0 ) then 
            team = k; 
            break; 
        end 
    end
    return team
end
function Worlds.onPlayerSelectTeam(teamid, sub)
    if not client then return end
    if not isElement(client) then return end
    local teamid = tonumber(teamid)

    local pSelf = PlayersManager.getPlayerFromElement(client)
    local world = Worlds.Instances[pSelf.world.id]

    if teamid == 0 and world and Worlds.getRefereeTeam(pSelf.world.id) then
        teamid = Worlds.getRefereeTeam(pSelf.world.id)
    elseif teamid == 0 then
        teamid = math.random(1, 2)
    end

    local success, error = Worlds.setPlayerTeam(pSelf.world.id, client, teamid, sub, controller)
    if success then
        PlayersManager.updatePlayer(client)
        Worlds.updateWorld(pSelf.world.id, client)
    end
    triggerClientEvent(client, 'Worlds>onPlayerTeamSelected', client, success, error)
end

addEvent('Worlds>requestSetPlayerTeam', true)
addEventHandler('Worlds>requestSetPlayerTeam', root, Worlds.onPlayerSelectTeam)

addEvent('Worlds>requestTeamSelector', true)
addEventHandler('Worlds>requestTeamSelector', root, function()
    if not client then return end
    if not isElement(client) then return end

    local pSelf = PlayersManager.getPlayerFromElement(client)
    if not pSelf or not pSelf.world or not pSelf.world.id then return end

    local worldID = pSelf.world.id
    local world = Worlds.Instances[worldID]
    if not world then return end

    if world.Settings.freeForAll then return end

    pSelf.globalState = 'selectingTeam'
    PlayersManager.updatePlayer(client)
end)

function Worlds.getPlayerTeam(worldID, player)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    if not player then return false, 'Player not provided' end
    if not isElement(player) then return false, 'Player not element' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    if pSelf.world.id ~= worldID then return false, 'Player isnt in this world' end
    if not pSelf.world.data then pSelf.world.data = {} end
    local data = pSelf.world.data
    if not data.team then return false, 'Player not in team' end
    local team = Worlds.getTeam(worldID, data.team.id)
    if not team then return false, 'Team not found' end
    return data.team.id, 'Player team found'
end

function Worlds.getPlayersInTeam(worldID, teamid)
    if not worldID then return {}, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return {}, 'World not found' end
    if teamid == nil then return {}, 'Team ID not provided' end
    local team = Worlds.getTeam(worldID, teamid)
    if not team then return {}, 'Team not found' end
    local players = {}
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local data = v.world.data
        if data and data.team and data.team.id and data.team.id == teamid then table.insert(players, v) end
    end
    return players, 'Players in team found'
end

function Worlds.getTeamColor(worldID, teamid)
    if not worldID then return {}, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return {}, 'World not found' end
    if teamid == nil then return {}, 'Team ID not provided' end
    local team = Worlds.getTeam(worldID, teamid)
    if not team then return {}, 'Team not found' end
    return team.Color
end

function Worlds.getTeam(worldID, teamid)
    if not worldID then return nil end
    if not Worlds.Instances[worldID] then return nil end
    local self = Worlds.Instances[worldID]
    if teamid == nil then return nil end
    for _, team in pairs(self.Teams) do
        if team.id == teamid then return team end
    end
    return nil
end
function Worlds.getWeapons(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Weapons then return false, 'Weapons not found' end
    local weapons = {}
    for k, v in pairs(self.Weapons) do
        local wSelf = WeaponsByName[v.edf]
        if wSelf then
            local teams = {}
            for k, v in pairs(Worlds.getPlayers(worldID)) do
                local data = v.world.data
                if data and data.weapons and data.weapons[wSelf.id] and data.team and data.team.id then
                    local teamID = data.team.id
                    teams[teamID] = (teams[teamID] or 0) + 1
                end
            end
            table.insert(weapons, { id = wSelf.id, name = wSelf.name, ammo = v.ammo, limit = v.limit or false, teams = teams, slot = wSelf.slot, image = wSelf.image })
        end
    end
    return weapons
end

function Worlds.getWeapon(worldID, id)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Weapons then return false, 'Weapons not found' end
    local weapon = false
    for k, v in pairs(self.Weapons) do
        local wSelf = WeaponsByName[v.edf]
        if wSelf and wSelf.id == id then
            weapon = { id = wSelf.id, name = wSelf.name, ammo = v.ammo, limit = v.limit or false, slot = wSelf.slot }
            break
        end
    end
    return weapon
end

function Worlds.isWeaponAvaible(worldID, weaponID, teamID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not weaponID then return false, 'Weapon ID not provided' end
    if not Worlds.getWeapon(worldID, weaponID) then return false, 'Weapon not found' end
    local weapon = Worlds.getWeapon(worldID, weaponID)
    if weapon.limit and tonumber(weapon.limit) then
        if not teamID then return false, 'Team ID not provided' end
        if not Worlds.getTeam(worldID, teamID) then return false, 'Team not found' end
        local players = Worlds.getPlayersWithWeapon(worldID, weapon.id)
        if #players == weapon.limit then return false, 'Weapon limit reached'
        elseif #players > weapon.limit then
            for k, v in pairs(players) do
                if #players > weapon.limit and v.data and v.data.team and v.data.team.id and v.data.team.id == teamID then
                    v.data.weapons[weapon.id] = nil
                end
            end
        end
    end
    return true, 'Weapon is available'
end

function Worlds.getPlayersWithWeapon(worldID, weaponID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not weaponID then return false, 'Weapon ID not provided' end
    if not Worlds.getWeapon(worldID, weaponID) then return false, 'Weapon not found' end
    local weapon = Worlds.getWeapon(worldID, weaponID)
    local players = {}
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local data = v.world.data
        if data and data.weapons and data.weapons[weapon.id] then table.insert(players, v) end
    end
    return players, 'Players with weapon found'
end

function Worlds.removePlayerWeaponSelected(worldID, player, weaponID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    local data = pSelf.world.data
    if (not data) or (not data.team) or (not tonumber(data.team.id)) then return false, 'Failed to get player team' end
    if not weaponID then return false, 'Weapon ID not provided' end
    if not Worlds.getWeapon(worldID, weaponID) then return false, 'Weapon not found' end
    local weapon = Worlds.getWeapon(worldID, weaponID)
    if not data.weapons then data.weapons = {} end
    if data.weapons[weapon.id] then data.weapons[weapon.id] = nil end
    PlayersManager.updatePlayer(player)
end

function Worlds.selectPlayerWeapon(worldID, player, weaponID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    local data = pSelf.world.data
    if (not data) or (not data.team) or (not tonumber(data.team.id)) then return false, 'Failed to get player team' end
    if not weaponID then return false, 'Weapon ID not provided' end
    if not Worlds.getWeapon(worldID, weaponID) then return false, 'Weapon not found' end
    local weapon = Worlds.getWeapon(worldID, weaponID)
    local hasWeaponInSlot, oldWeaponID = Worlds.hasPlayerWeaponInSlot(player, weapon.slot)
    if hasWeaponInSlot and tonumber(oldWeaponID) then Worlds.removePlayerWeapon(player, oldWeaponID) end
    if not data.weapons then data.weapons = {} end
    if data.weapons[weapon.id] then return false, 'Player already selected this weapon' end
    if not Worlds.isWeaponAvaible(worldID, weaponID, data.team.id) then return false, 'Weapon not available' end
    data.weapons[weapon.id] = true
    PlayersManager.updatePlayer(player)
    return true, 'Weapon selected'
end

function Worlds.hasPlayerWeaponInSlot(player, slot)
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    local data = pSelf.world.data
    if (not data) or (not data.team) or (not tonumber(data.team.id)) then return false, 'Failed to get player team' end
    local has = false
    for k, v in pairs(data.weapons or {}) do
        if v.slot == slot then has = true break end
    end
    return has
end

function Worlds.resetWeaponLimits(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    for k, v in pairs(Worlds.getPlayers(worldID)) do
        local data = v.world.data
        if data and data.weapons then data.weapons = {} end
    end
    return true, 'Weapon limits reset'
end

function Worlds.canPlayerSelectWeapons(worldID, player)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]

    if not isElement(player) or getElementHealth(player) <= 0 then
        return false, "Debes estar vivo para seleccionar armas"
    end

    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end

    local data = pSelf.world.data


    if not data or not data.team or not data.team.id or data.team.sub then
        return false, "No puedes seleccionar armas sin un equipo válido"
    end
    if data.fired then
        return false, "No puedes seleccionar armas después de haber disparado"
    end

    local roundState = self.MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'startingMap' and roundState ~= 'countdown' then
        return false, "La ronda debe estar iniciada para seleccionar armas"
    end

    local timer = self.Timers['weaponSelect']
    if timer and isTimer(timer) then
        return true
    else
        local lastTime = data.lastAdd
        if lastTime and (getTickCount() - lastTime) <= 30000 then
            return true
        else
            return false, "El tiempo de selección de armas ha expirado"
        end
    end
end

function Worlds.checkWeaponLimits(worldID, weaponIds, teamId)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    for _, weaponId in ipairs(weaponIds) do
        local weapon = Worlds.getWeapon(worldID, weaponId)
        if weapon and weapon.limit and tonumber(weapon.limit) and weapon.limit > 0 then
            local teamCount = 0
            local players = Worlds.getPlayersInTeam(worldID, teamId)

            for _, pSelf in ipairs(players) do
                local pData = pSelf.world.data
                if pData and pData.weapons and pData.weapons[weaponId] then
                    teamCount = teamCount + 1
                end
            end

            if teamCount >= weapon.limit then
                return false, string.format("El arma '%s' ha alcanzado su límite para tu equipo (%d/%d)", weapon.name or "Desconocida", teamCount, weapon.limit)
            end
        end
    end
    return true
end

function Worlds.giveWeaponsToPlayer(worldID, player, weaponIds)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    takeAllWeapons(player)
    for _, weaponId in ipairs(weaponIds) do
        local weapon = Worlds.getWeapon(worldID, weaponId)
        if weapon then giveWeapon(player, weaponId, weapon.ammo or 100) end
    end
    return true, 'Weapons given to player'
end

function Worlds.onPlayerSelectWeapons(worldID, weaponIds)
    if not client then return end
    if not isElement(client) then return end
    local pSelf = PlayersManager.getPlayerFromElement(client)
    if not pSelf then
        triggerClientEvent(client, "onWeaponSelectionError", client, "Player not found")
        return
    end
    if not pSelf.world.id then
        triggerClientEvent(client, "onWeaponSelectionError", client, "Player not in world")
        return
    end
    local canSelect, errorMsg = Worlds.canPlayerSelectWeapons(pSelf.world.id, client)
    if not canSelect then
        triggerClientEvent(client, "onWeaponSelectionError", client, errorMsg)
        return
    end
    takeAllWeapons(client)
    pSelf.world.data.weapons = {}
    local data = pSelf.world.data
    local limitsOk, limitError = Worlds.checkWeaponLimits(pSelf.world.id, weaponIds, data.team.id)
    if not limitsOk then
        triggerClientEvent(client, "onWeaponSelectionError", client, limitError)
        return
    end
    if not data.weapons then data.weapons = {} end
    data.weapons = {}
    for _, weaponId in ipairs(weaponIds) do data.weapons[weaponId] = true end
    Worlds.giveWeaponsToPlayer(pSelf.world.id, client, weaponIds)
    PlayersManager.updatePlayer(client)
    Worlds.sendFullUpdate(pSelf.world.id, client)
    Worlds.triggerWorldEventForPlayer("onWorldWeaponSelected", pSelf.world.id, client, weaponIds)
    triggerClientEvent(client, "onWeaponSelectionSuccess", client)
    local weaponNames = { }; 
    for k, v in ipairs( weaponIds ) do 
        table.insert( weaponNames, getWeaponNameFromID(v) )
    end
    for k, v in pairs( Worlds.getPlayersInTeam( pSelf.world.id, pSelf.world.data.team.id )) do
        if( v.Element ) then 
            local color = hex(unpack(Worlds.getTeamColor(pSelf.world.id, pSelf.world.data.team.id)))
            outputChatBox(('%s(aad) %s selected weapons (%s)'):format( color, pSelf.Element.name, table.concat(weaponNames, ', ') ), v.Element, 255, 255, 255, true)
        end
    end

end

addEvent("onPlayerSelectWeapons", true)
addEventHandler("onPlayerSelectWeapons", root, Worlds.onPlayerSelectWeapons)

addEventHandler('onPlayerWeaponFire', root, function()
    if not source then return end
    if not isElement(source) then return end
    local pSelf = PlayersManager.getPlayerFromElement(source)
    if not pSelf then return end
    if not pSelf.world.id then return end
    if not Worlds.Instances[pSelf.world.id] then return end
    pSelf.world.data.fired = true
end)

function Worlds.isCustomDamageActive()
    return true
end

function Worlds.onPlayerDamage(worldID, source, attacker, weapon, bodypart, loss, isFriendlyFire)
    if (not source) or (not isElement(source)) then return false, 'source isnt valid element' end
    local sourceData = PlayersManager.getPlayerFromElement(source)
    local self = Worlds.Instances[worldID]
    if not self then return false, 'mode not found' end
    if not isFriendlyFire and not self.Settings.friendlyFire and not self.Settings.freeForAll and attacker and isElement(attacker) and source ~= attacker then
        local attackerData = PlayersManager.getPlayerFromElement(attacker)
        if attackerData and sourceData and attackerData.world and sourceData.world then
            local aTeam = attackerData.world.data and attackerData.world.data.team and attackerData.world.data.team.id
            local sTeam = sourceData.world.data and sourceData.world.data.team and sourceData.world.data.team.id
            if aTeam and sTeam and aTeam == sTeam then
                return false, 'Friendly fire is disabled'
            end
        end
    end
    local damageInfo = { source = source, attacker = attacker, weapon = weapon, bodypart = bodypart, loss = loss, isFriendlyFire = isFriendlyFire }
    Worlds.updateTeamStats(worldID)
    Worlds.triggerWorldEvent("onWorldPlayerDamage", worldID, damageInfo, Worlds.Instances[worldID].Teams)
    local attackerData = false
    if attacker and isElement(attacker) then attackerData = PlayersManager.getPlayerFromElement(attacker) end
    if attackerData and ((not attackerData.world) or (not sourceData.world) or attackerData.world.id ~= sourceData.world.id) then return false, 'Attacker and player must be in the same world' end
    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end
    local mode = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end
    mode.onPlayerDamage(self, source, attacker, weapon, bodypart, loss)
end

function Worlds.onPlayerWasted(worldID, source, ammo, killer, weapon, bodypart, stealth)
    if (not source) or (not isElement(source)) then return false, 'source isnt valid element' end
    local sourceData = PlayersManager.getPlayerFromElement(source)
    local attackerData = false
    Worlds.updateTeamStats(worldID)
    Worlds.triggerWorldEvent("onWorldPlayerWasted", worldID, { source = source, attacker = killer, weapon = weapon, bodypart = bodypart }, Worlds.Instances[worldID].Teams)
    if killer and isElement(killer) then attackerData = PlayersManager.getPlayerFromElement(killer) end
    if attackerData and attackerData.world and attackerData.world.id then
        if attackerData.world.id ~= sourceData.world.id then return false, 'Attacker and player must be in the same world' end
    end

    local skin = getElementModel(source)
    local self = Worlds.Instances[sourceData.world.id]
    if not self then return false, 'mode not found' end
    local state = sourceData.world.data.state
    local map = self.MapManager.currentMap
    if map then
        local mode = ModesManager.getMode(map.mode)
        if mode and state ~= 'lobby' then
            sourceData.world.data.state = 'dead'
            mode.onPlayerWasted(self, source, killer, weapon, bodypart, stealth)
        end
    end
    local roundState = self.MapManager.RoundState
    if roundState == 'waiting' or state == 'lobby' then
        local position = source.position
        spawnPlayer(source, position.x, position.y, position.z)
        setElementModel(source, skin)
        setCameraTarget(source, source)
        setElementDimension(source, self.Dimension)
        if sourceData and sourceData.world and sourceData.world.data and sourceData.world.data.dm and type(sourceData.world.data.dm) == 'table' and sourceData.world.data.dm.id and Deathmatchs[sourceData.world.data.dm.id] then
            local dm = Deathmatchs[sourceData.world.data.dm.id]
            setPedArmor(source, 100)
            for k, v in pairs(dm.weapons) do
                local weapon = WeaponsByName[v.edf]
                if weapon.id then giveWeapon(source, weapon.id, v.ammo) end
            end
        end
    end
    local wastedInfo = { victim = source.name, killer = killer and isElement(killer) and killer.name or nil, weapon = weapon, bodypart = bodypart, stealth = stealth }
    return true, 'Player wasted'
end

addEventHandler('onPlayerDamage', root, function(...)
    if Worlds.isCustomDamageActive() then return end
    local pSelf = PlayersManager.getPlayerFromElement(source)
    if not pSelf then return end
    if not pSelf.world then return end
    if not pSelf.world.id then return end
    local self = Worlds.Instances[pSelf.world.id]
    if not self then return end
    Worlds.onPlayerDamage(self.id, source, ...)
end)

addEvent('onCustomHit', true)
addEventHandler('onCustomHit', root, function(attacker, weapon, bodypart, loss, isFriendlyFire)
    if not source or not isElement(source) then return end
    local pSelf = PlayersManager.getPlayerFromElement(source)
    if not pSelf then return end
    if not pSelf.world then return end
    if not pSelf.world.id then return end
    local self = Worlds.Instances[pSelf.world.id]
    if not self then return end
    Worlds.onPlayerDamage(self.id, source, attacker, weapon, bodypart, loss, isFriendlyFire)
end)

addEventHandler('onPlayerWasted', root, function(...)
    local pSelf = PlayersManager.getPlayerFromElement(source)
    if not pSelf then return end
    if not pSelf.world then return end
    if not pSelf.world.id then return end
    local self = Worlds.Instances[pSelf.world.id]
    if not self then return end
    iprint('onpalayerwasted', {Worlds.onPlayerWasted(self.id, source, ...)})
end)
addEvent('Worlds>requestCreateWorld', true)
addEventHandler('Worlds>requestCreateWorld', root, function()
    if not client then return end
    if not isElement(client) then return end
    local pSelf = PlayersManager.getPlayerFromElement(client)
    if not pSelf then return end
    local hasWorld = false
    for k, v in pairs(Worlds.Instances) do
        if v.Admin == client then hasWorld = true break end
    end
    if hasWorld then return end
    local args = { private = false }
    local world, error = Worlds.createWorld(client.name .. " Place", client, args)
    if not world then
        triggerClientEvent(client, 'Worlds>onRequestCreateWorld', client, false, error or 'Failed to create world')
        return
    end
    
    Worlds.joinPlayer(world.id, client)
    
    local successMessage = string.format('World "%s" created successfully!', client.name .. " World's")
    triggerClientEvent(client, 'Worlds>onRequestCreateWorld', client, true, successMessage, world.id)
    
    Worlds.updateWorld(world.id)
end)

addEvent('Worlds>requestJoinWorld', true)
addEventHandler('Worlds>requestJoinWorld', root, function(worldID)
    if not client then return end
    if not isElement(client) then return end
    local pSelf = PlayersManager.getPlayerFromElement(client)
    if not pSelf then return end
    local world = Worlds.Instances[worldID]
    if not world then return end
    local isAllowed = world.Settings.private and (world.Admin == client or world.allowedPlayers[client] or false) or (not world.Settings.private)
    if not isAllowed then
        Worlds.requestJoinWorld(worldID, client)
        return false, 'World is private'
    end
    local success, error = Worlds.joinPlayer(worldID, client)
    triggerClientEvent(client, 'Worlds>UpdateWorldsList', client, Worlds.getWorldsList())
    triggerClientEvent(client, 'Worlds>onRequestJoinWorld', client, success, error)
end)

addEvent('Worlds>RequestUpdate', true)
addEventHandler('Worlds>RequestUpdate', root, function()
    if not client then return end
    if not isElement(client) then return end
    local pSelf = PlayersManager.getPlayerFromElement(client)
    setTimer(function(client)
        local pSelf = PlayersManager.getPlayerFromElement(client)
        PlayersManager.updatePlayer(pSelf.Element, pSelf)
        triggerClientEvent(client, 'Worlds>UpdateWorldsList', client, Worlds.getWorldsList())
        triggerClientEvent(client, 'Worlds>UpdatePlayerList', client, Worlds.getPlayersList())
    end, 500, 1, client)
end)

function Worlds.joinRequest(worldID, player)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not player then return false, 'Player not provided' end
    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf then return false, 'Player not found' end
    if self.joinRequests and self.joinRequests[player] then return false, 'Player already requested to join' end
    self.joinRequests[player] = true
    Worlds.updateWorld(worldID)
    PlayersManager.updatePlayer(player)
    triggerClientEvent(player, 'Worlds>UpdateWorldsList', player, Worlds.getWorldsList())
    triggerClientEvent(player, 'Worlds>UpdatePlayerList', player, Worlds.getPlayersList())
    return true, 'Player requested to join'
end

function Worlds.addMod(worldID, player, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not Worlds.isAdmin(worldID, controller) then return false, 'Only admins can add moderators' end
    if not player or not isElement(player) then return false, 'Invalid player' end
    if self.Mods[player] then return false, 'Player is already a moderator' end
    self.Mods[player] = true
    Worlds.updateWorld(worldID)
    chatAction(player, 'You have been promoted to moderator')
    return true, 'Moderator added'
end

function Worlds.removeMod(worldID, player, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not Worlds.isAdmin(worldID, controller) then return false, 'Only admins can remove moderators' end
    if not player or not isElement(player) then return false, 'Invalid player' end
    if not self.Mods[player] then return false, 'Player is not a moderator' end
    self.Mods[player] = nil
    Worlds.updateWorld(worldID)
    chatInfo(player, 'You have been removed from moderators')
    return true, 'Moderator removed'
end

function Worlds.isAdmin(worldID, player)
    if not worldID or not Worlds.Instances[worldID] then return false end
    local self = Worlds.Instances[worldID]
    return self.Admin == player
end

function Worlds.isMod(worldID, player)
    if not worldID or not Worlds.Instances[worldID] then return false end
    local self = Worlds.Instances[worldID]
    return self.Mods[player] ~= nil
end

function Worlds.getModLevel(worldID, player)
    if not worldID or not Worlds.Instances[worldID] then return 0 end
    local self = Worlds.Instances[worldID]
    if self.Admin == player then return 4 end
    return self.Mods[player] or 0
end

function Worlds.hasPermission(worldID, player, requiredLevel)
    requiredLevel = requiredLevel or 1
    local level = Worlds.getModLevel(worldID, player)
    if level >= requiredLevel then return true end
    return hasObjectPermissionTo(player, "command.kick", false)
end

function Worlds.setModLevel(worldID, player, level)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if level and level > 0 and level <= 3 then
        self.Mods[player] = level
        return true, string.format('Mod level set to %d', level)
    elseif level == 0 or not level then
        self.Mods[player] = nil
        return true, 'Mod removed'
    else
        return false, 'Invalid level (1-3)'
    end
end

function Worlds.acceptJoinRequest(worldID, player, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not Worlds.hasPermission(worldID, controller) then return false, 'You do not have permission to accept join requests' end
    if not player or not isElement(player) then return false, 'Invalid player' end
    if not self.joinRequests[player] then return false, 'Player has not requested to join' end
    self.joinRequests[player] = nil
    self.allowedPlayers[player] = true
    local success, error = Worlds.joinPlayer(worldID, player)
    if success then
        chatAction(player, 'Your join request has been accepted')
        for k, v in pairs(Worlds.getPlayers(worldID)) do
            if v.Element ~= player then chatAction(v.Element, string.format('%s has joined the world', player.name)) end
        end
    end
    Worlds.updateWorld(worldID)
    return success, error
end

function Worlds.denyJoinRequest(worldID, player, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not Worlds.hasPermission(worldID, controller) then return false, 'You do not have permission to deny join requests' end
    if not player or not isElement(player) then return false, 'Invalid player' end
    if not self.joinRequests[player] then return false, 'Player has not requested to join' end
    self.joinRequests[player] = nil
    Worlds.updateWorld(worldID)
    chatError(player, 'Your join request has been denied')
    return true, 'Join request denied'
end

local publicWorld1 = Worlds.createWorld('Public #1', nil, { isPermanent = true })
-- local publicWorld2 = Worlds.createWorld('Public #2', nil, { isPermanent = true })
-- local publicWorld3 = Worlds.createWorld('Public #3', nil, { isPermanent = true })

function dmCommandHandler( thePlayer, dm )
   local dm = tonumber(dm)
    local pSelf = PlayersManager.getPlayerFromElement(thePlayer)
    if not pSelf then return false, 'Player not found' end
    if not dm then return false, 'Deathmatch not found' end
    if not Deathmatchs[dm] then return false, 'Deathmatch not found' end
    if not pSelf.world.id then return false, 'Player not in world' end
    local world = Worlds.Instances[pSelf.world.id]
    if not world then return false, 'World not found' end
    local pDM = pSelf.world.data and pSelf.world.data.dm and pSelf.world.data.dm.id
    if tonumber(pDM) and pDM == dm then return false, 'you are already in this dm' end
    local roundState = world.MapManager.RoundState
    local state = pSelf.world.data.state
    if state == 'lobby' or state == 'waiting' then
        pSelf.world.data.dm = { id = dm }
        return Worlds.spawnPlayerInDM(world.id, thePlayer, dm)
    end
end 
addCommandHandler('dm', function(thePlayer, _, dm)
    iprint({dmCommandHandler(thePlayer, dm)})
end)

local globalMute = { state = {} }
local worldMute = {}

function Worlds.initWorldMute(worldID)
    if not worldMute[worldID] then worldMute[worldID] = {} end
end

function Worlds.isPlayerMutedInWorld(player, worldID)
    if not worldID or not worldMute[worldID] then return false end
    local serial = getPlayerSerial(player)
    return worldMute[worldID][serial] == true
end

function Worlds.setWorldMute(player, worldID, muted)
    Worlds.initWorldMute(worldID)
    local serial = getPlayerSerial(player)
    worldMute[worldID][serial] = muted and true or nil
end

function Worlds.isPlayerGloballyMuted(player)
    local serial = getPlayerSerial(player)
    return globalMute.state[serial] == true
end

local messages = {
    ["ez"] = { "#FF69B4I love you ^^ <3" }, ["ezz"] = { "#FF69B4I love you ^^ <3" },
    ["gg"] = { "#22FF00Good Game" }, ["gl"] = { "#22FF00Good Luck" },
    ["bg"] = { "#FF0000Bad Game" }, ["bl"] = { "#FF0000Bad Luck" },
    ["ok"] = { "#4A1F00ok nerd" }, ["smd"] = { "#22FF00suck my dick >_<" },
    ["ggwp"] = { "#C4A20CWell played" }, ["lol"] = { "#FFA500Laughing out loud :D" },
    ["omg"] = { "#FFA500Oh my God!" }, ["brb"] = { "#00CED1Be right back" },
    ["idk"] = { "#00CED1I don't know" }, ["thanks"] = { "#C71585Thanks!" },
    ["gtg"] = { "#00BFFFGot to go" }, ["smile"] = { "#FFFF00:)" },
    ["grin"] = { "#FFFF00:D" }, ["sad"] = { "#FF0000:(" },
    ["love"] = { "#FF1493<3" }, ["wink"] = { "#FF69B4;)" },
    ["happy"] = { "#22FF00:happy:" }, ["shy"] = { "#FF69B4<.<" },
    ["surprised"] = { "#FF0000o_O" }, ["bored"] = { "#4A4A4A--" },
    ["angry"] = { "#FF0000:angry:" }, ["laugh"] = { "#FFFF00XD" },
    ["cute"] = { "#FF69B4:3" }, ["dance"] = { "#FF69B4:dancing:" },
    ["dancing"] = { "#FF69B4:dancing:" }, ["thx"] = { "#C71585Thanks!" },
    ['uwu'] = { '#FF69B4I love dicks! >.<' }
}

function getPlayerGangTag(player)
    local ok, gang = pcall(exports.gangsystem.GetPlayerGang, exports.gangsystem, player)
    if ok and gang and gang ~= 'None' then
        local ok2, tag = pcall(exports.gangsystem.GetGangTag, exports.gangsystem, gang)
        if ok2 and tag and tag ~= '' then
            return tag
        end
    end
    return nil
end

function formatChatMessage(player, message, nameColor)
    local prefix = nameColor or ''
    local tag = getPlayerGangTag(player)
    local tagStr = tag and ('[' .. tag .. ']') or ''
    return ('%s%s%s (%s)#FFFFFF: %s'):format(prefix, tagStr, getPlayerName(player), getElementID(player), message)
end

function formatGlobalChatMessage(player, message)
    local tag = getPlayerGangTag(player)
    local tagStr = tag and ('[' .. tag .. ']') or ''
    return ('[GLOBAL] %s%s (%s)#FFFFFF: %s'):format(tagStr, getPlayerName(player), getElementID(player), message)
end

function Worlds.getPlayersInWorld(worldID)
    local players = {}
    if not worldID or not Worlds.Instances[worldID] then return players end
    for _, player in pairs(Worlds.getPlayers(worldID)) do
        if isElement(player.Element) then table.insert(players, player.Element) end
    end
    return players
end

addEventHandler("onPlayerChat", root, function(msg, msgType)
    local playerSelf = PlayersManager.getPlayerFromElement(source)
    local worldID = playerSelf and playerSelf.world and playerSelf.world.id or nil
    if msgType ~= 2 then
        if worldID and Worlds.isPlayerMutedInWorld(source, worldID) then
            outputChatBox('#FF4646[MUTED] You are muted in this world.', source, 255, 255, 255, true)
            cancelEvent()
            return
        end
    end
    local nameColor = nil
    if worldID and playerSelf.world.data and playerSelf.world.data.team and playerSelf.world.data.team.id then
        local self = Worlds.Instances[worldID]
        if self then
            local teamID = playerSelf.world.data.team.id
            local team = Worlds.getTeam(worldID, teamID)
            if team then
                local color = (self.Settings.visual_teams_format == 'side' and not team.isReferee) and self.Sides[team.Side].Color or team.Color
                if color then
                    nameColor = string.format('#%02X%02X%02X', color[1] or 255, color[2] or 255, color[3] or 255)
                end
            end
        end
    end
    if messages[msg:lower()] and msgType == 0 then
        if worldID then
            local worldPlayers = Worlds.getPlayersInWorld(worldID)
            for _, player in ipairs(worldPlayers) do
                outputChatBox(formatChatMessage(source, messages[msg:lower()][1], nameColor), player, 255, 255, 255, true)
            end
        end
        cancelEvent()
        return
    end
    if msgType == 0 then
        if worldID then
            local worldPlayers = Worlds.getPlayersInWorld(worldID)
            for _, player in ipairs(worldPlayers) do
                outputChatBox(formatChatMessage(source, msg, nameColor), player, 255, 255, 255, true)
            end
            outputServerLog("WORLDCHAT [" .. worldID .. "]: " .. getPlayerName(source) .. ": " .. msg)
        else
            outputChatBox(formatChatMessage(source, msg), source, 255, 255, 255, true)
        end
        cancelEvent()
    end
end)

addCommandHandler('teamchat', function(thePlayer, _, ...)
    local msg = table.concat({ ... }, " ")
    local pSelf = PlayersManager.getPlayerFromElement(thePlayer)
    if not pSelf then return false, 'Player not found' end
    if not pSelf.world or not pSelf.world.id then
        outputChatBox('#FF4646You are not in a world.', thePlayer, 255, 255, 255, true)
        return false, 'Player not in world'
    end
    local worldID = pSelf.world.id
    local data = pSelf.world.data
    local playerTeam = Worlds.getPlayerTeam(worldID, thePlayer)
    if playerTeam then
        local self = Worlds.Instances[worldID]
        local tcTeam = Worlds.getTeam(worldID, data.team.id)
        local color = tcTeam and (self.Settings.visual_teams_format == 'side' and self.Sides[tcTeam.Side].Color or tcTeam.Color) or {255, 255, 255}
        local red, green, blue = unpack(color)
        local teamMembers = Worlds.getPlayersInTeam(worldID, playerTeam)
        for i = 1, #teamMembers do
            if isElement(teamMembers[i].Element) and getElementType(teamMembers[i].Element) == 'player' then
                local tag = getPlayerGangTag(thePlayer)
                local tagStr = tag and ('[' .. tag .. ']') or ''
                local chatFormat = '@ Team Chat | %s%s(%s) |%s %s'
                outputChatBox(chatFormat:format(tagStr, getPlayerName(thePlayer):gsub('#%x%x%x%x%x%x', ''), getElementID(thePlayer), '#ffffff', msg), teamMembers[i].Element, red, green, blue, true)
            end
        end
        outputServerLog("TEAMCHAT: " .. getPlayerName(thePlayer) .. ": " .. msg)
    end
end)

addCommandHandler("g", function(player, _, ...)
    local message = table.concat({ ... }, " ")
    if not message or message == "" then
        outputChatBox('#B4B4B4Usage: /g [message]', player, 255, 255, 255, true)
        return
    end
    if Worlds.isPlayerGloballyMuted(player) then
        outputChatBox('#FF4646[MUTED] You are globally muted.', player, 255, 255, 255, true)
        return
    end
    local playerSelf = PlayersManager.getPlayerFromElement(player)
    local worldID = playerSelf and playerSelf.world and playerSelf.world.id or nil
    if worldID and Worlds.isPlayerMutedInWorld(player, worldID) then
        outputChatBox('#FF4646[MUTED] You are muted in this world and cannot use global chat.', player, 255, 255, 255, true)
        return
    end
    local formattedMsg = formatGlobalChatMessage(player, message)
    outputChatBox(formattedMsg, root, 70, 219, 2, true)
    outputServerLog("GLOBALCHAT: " .. getPlayerName(player) .. ": " .. message)
end)

addCommandHandler("gmute", function(admin, _, target)
    local adminSelf = PlayersManager.getPlayerFromElement(admin)
    if not adminSelf or not adminSelf.world or not adminSelf.world.id then
        outputChatBox('#FF4646You must be in a world to use this command.', admin, 255, 255, 255, true)
        return
    end
    local worldID = adminSelf.world.id
    if not Worlds.hasPermission(worldID, admin) then
        outputChatBox('#FF4646You do not have permission to mute players.', admin, 255, 255, 255, true)
        return
    end
    if not target then
        outputChatBox('#B4B4B4Usage: /gmute [player]', admin, 255, 255, 255, true)
        return
    end
    local targetPlayer = getPlayerFromName(target)
    if not targetPlayer then
        outputChatBox('#FF4646Player not found.', admin, 255, 255, 255, true)
        return
    end
    local isMuted = Worlds.isPlayerMutedInWorld(targetPlayer, worldID)
    Worlds.setWorldMute(targetPlayer, worldID, not isMuted)
    local action = not isMuted and "muted" or "unmuted"
    local adminName = getPlayerName(admin):gsub('#%x%x%x%x%x%x', '')
    local targetName = getPlayerName(targetPlayer):gsub('#%x%x%x%x%x%x', '')
    local worldPlayers = Worlds.getPlayersInWorld(worldID)
    for _, player in ipairs(worldPlayers) do
        outputChatBox(string.format('#46DB02[WORLD MUTE] Admin "%s" %s "%s"', adminName, action, targetName), player, 255, 255, 255, true)
    end
    outputServerLog(string.format("WORLDMUTE [%s]: %s %s %s", worldID, adminName, action, targetName))
end)

addCommandHandler("globalmute", function(admin, _, id)
    if not hasObjectPermissionTo(admin, "function.kickPlayer", false) then
        outputChatBox('#FF4646You do not have permission to use this command.', admin, 255, 255, 255, true)
        return
    end
    if not id then
        outputChatBox('#B4B4B4Usage: /globalmute [playerID]', admin, 255, 255, 255, true)
        return
    end
    for _, player in ipairs(getElementsByType("player")) do
        if getElementID(player, "ID") == id then
            local serial = getPlayerSerial(player)
            local adminName = getPlayerName(admin):gsub('#%x%x%x%x%x%x', '')
            local muted = globalMute.state[serial] ~= true and { true, "globally muted" } or { false, "globally unmuted" }
            outputChatBox(string.format('#FF4646[GLOBAL MUTE] Admin "%s" %s "%s"', adminName, muted[2], getPlayerName(player):gsub('#%x%x%x%x%x%x', '')), root, 255, 255, 255, true)
            globalMute.state[serial] = muted[1]
            outputServerLog(string.format("GLOBALMUTE: %s %s %s", adminName, muted[2], getPlayerName(player)))
            return
        end
    end
    outputChatBox('#FF4646Player not found.', admin, 255, 255, 255, true)
end)

function Worlds.broadcastMessage(worldID, message, color)
    if not worldID or not Worlds.Instances[worldID] then return end
    color = color or { 255, 255, 255 }
    local players = Worlds.getPlayers(worldID)
    for _, player in ipairs(players) do
        if player.Element and isElement(player.Element) then outputChatBox(message, player.Element, color[1], color[2], color[3], true) end
    end
end

addCommandHandler('spec', function(thePlayer, _, targetID)
    local pSelf = PlayersManager.getPlayerFromElement(thePlayer)
    if not pSelf then return false, 'Player not found' end

    if not pSelf.world or not pSelf.world.id then
        outputChatBox('#FF4646You must be in a world to use this command.', thePlayer, 255, 255, 255, true)
        return false, 'Player not in world'
    end

    local worldID = pSelf.world.id
    local world = Worlds.Instances[worldID]
    if not world then return false, 'World not found' end

    local playerTeam = pSelf.world.data.team
    if not playerTeam or not playerTeam.id or not world.Teams[playerTeam.id] or not world.Teams[playerTeam.id].isReferee then
        outputChatBox('#FF4646Only referee team members can use this command.', thePlayer, 255, 255, 255, true)
        return false, 'Player is not a referee'
    end

    if not targetID then
        setCameraTarget(thePlayer, thePlayer)
        outputChatBox('#46DB02Spectate mode disabled.', thePlayer, 255, 255, 255, true)
        return
    end

    local targetPlayer = nil
    for _, player in ipairs(getElementsByType('player')) do
        if getElementID(player) == targetID then
            targetPlayer = player
            break
        end
    end

    if not targetPlayer then
        outputChatBox('#FF4646Player not found. Use player ID.', thePlayer, 255, 255, 255, true)
        return false, 'Target player not found'
    end

    local targetSelf = PlayersManager.getPlayerFromElement(targetPlayer)
    if not targetSelf or not targetSelf.world or targetSelf.world.id ~= worldID then
        outputChatBox('#FF4646Target player is not in your world.', thePlayer, 255, 255, 255, true)
        return false, 'Target not in same world'
    end

    if targetSelf.world.data.state ~= 'alive' then
        outputChatBox('#FF4646Target player is not alive.', thePlayer, 255, 255, 255, true)
        return false, 'Target not alive'
    end

    setCameraTarget(thePlayer, targetPlayer)
    outputChatBox('#46DB02Now spectating: ' .. getPlayerName(targetPlayer), thePlayer, 255, 255, 255, true)
end)

iprint('FATE Worlds.lua loaded')