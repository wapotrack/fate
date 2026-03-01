
function Worlds.createWarzoneWorld(worldName, worldAdmin, args)
    if not worldName then
        return false, 'World name not provided'
    end
    if Worlds.InstancesByName[worldName] then
        return false, 'World already exists'
    end
    local ID = #Worlds.Instances + 1
    Worlds.Instances[ID] = {}
    local self = Worlds.Instances[ID]; 
    self.id = ID
    self.Name = worldName
    self.Admin = worldAdmin
    self.Mods = {}
    self.Dimension = math.random(2000, 50000)
    self.Teams = {
        { id = 1, Side = 1, Name = 'A', Model = 170, Color = { 153, 84, 94 } },
        { id = 2, Side = 2, Name = 'B', Model = 176, Color = { 127, 142, 164 } },
        { id = 0, Side = 0, Name = 'REFEREE', Model = 71, Color = { 255, 255, 255 }, isReferee = true },
    }


    self.Maps  = { }
    self.MapManager = { CurrentRound = 1, RoundTime = (60 * 5555) * 1000, RoundState = 'waiting' }


    Worlds.Instances[ID].Weapons = {
        { edf = 'deagle', ammo = 3000, limit = 1},
        { edf = 'shotgun', ammo = 3000 },
        { edf = 'm4', ammo = 3000 },
        { edf = 'rifle', ammo = 3000 },
        { edf = 'sniper', ammo = 3000 },
    }

    self.Settings = {
        player_health = 100,
        player_armor = 100,
        automatic_team_swap = true,
        cycle = false,
        visual_teams_format = 'default',
        maxPlayers = 999,
        private = args and args.private or false,
        password = false,
    }




    self.joinRequests = {}
    self.allowedPlayers = {}
    self.Timers = {}
    self.isPermanent = args and args.isPermanent or false
    self.adminQueue = {}
    self.adminLeftAt = nil
    self.lastPlayerLeftAt = nil
    self.emptyWorldTimer = nil
    self.adminTimeoutTimer = nil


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


function Worlds.startCloseZone(worldID)
    local self = Worlds.Instances[worldID]
    if not self then return false end
    if self.isClosing then return false end

    self.map.currentLap = math.min(self.map.currentLap + 1, self.matchConfig.MAX_LAPS)
    local lap = self.map.laps[self.map.currentLap]

    MapArea.transformMapRectangleProgressive(
        self.id,
        self.matchConfig.CLOSE_TIME,
        lap.x, lap.y, lap.w, lap.h,
        255, 0, 0
    )

    self.isClosing = true
    -- broadcastMessage("#691F11[ClanWar] #ffffffThe safe zone is closing", 255, 255, 255)

    self.Timers['closing'] = setTimer(function(worldID)
        local world = Worlds.Instances[worldID]
        if not world then return end

        world.isClosing = false
        local nextLap = world.map.laps[world.map.currentLap + 1]

        if nextLap then
            -- broadcastMessage(("#691F11[ClanWar] #ffffffThe safe zone has closed! Next close in %d seconds!"):format(math.floor(match.timeToStart / 1000)), 255, 255, 255)

            -- setElementPosition(match.safeZone.colshape, nextLap.x, nextLap.y, 0)
            setElementPosition(world.map.safeZone.radar, nextLap.x, nextLap.y)
            -- setColShapeSize(match.safeZone.colshape, nextLap.w, nextLap.h)
            setRadarAreaSize(world.map.safeZone.radar, nextLap.w, nextLap.h)

            world.map.safeZone.x = nextLap.x
            world.map.safeZone.y = nextLap.y
            world.map.safeZone.w = nextLap.w
            world.map.safeZone.h = nextLap.h

            world.Timers['closing'] = nil
            world.Timers['startClose'] = setTimer(function(worldID)
                local world = Worlds.Instances[worldID]
                if world then
                    world.Timers['startClose'] = nil
                    Worlds.startCloseZone(worldID)
                end
                Worlds.updateWorld(world.id)
            end, world.matchConfig.START_TIME, 1, worldID)

            Worlds.updateWorld(world.id)
        end
    end, self.matchConfig.CLOSE_TIME + 1000, 1, worldID)

    Worlds.updateWorld(self.id)
    return true
end

function Worlds.startInitialDangerZoneClose(worldID)
    local self = Worlds.Instances[worldID]
    if not self then return false end

    self.isClosing = false
    setRadarAreaColor(self.map.safeZone.radar, 255, 255, 255, 150)
    -- broadcastMessage(("#691F11[ClanWar] #ffffffThe safe zone will close in %d seconds!"):format(math.floor(self.timeToStart / 1000)), 255, 255, 255)

    self.Timers['startClose'] = setTimer(function(worldID)
        local world = Worlds.Instances[worldID]
        if world then
            world.Timers['startClose'] = nil
            Worlds.startCloseZone(worldID)
        end
        Worlds.updateWorld(world.id)
    end, self.matchConfig.START_TIME, 1, worldID)

    -- self.MapManager.Round = 'started'
    -- Worlds.updateClients(self.id)
    Worlds.updateWorld(self.id)
    return true
end




function Worlds.getPlayersWithClass(worldID, className)
    local self = Worlds.Instances[worldID]
    if not self then return {} end

    local players = {}
    for player, pSelf in pairs(Worlds.getPlayers(worldID)) do
        if pSelf and pSelf.world and pSelf.world.data and pSelf.world.data.class and pSelf.world.data.class == className then
            table.insert(players, pSelf.Element); 
        end
    end
    return players
end

function Worlds.getPlayersInTeamWithClass(worldID, team, className)
    local players = Worlds.getPlayersWithClass(worldID, className)
    local filtered = {}

    for _, player in pairs(players) do
        local pSelf = PlayersManager.getPlayerFromElement( player ); 
        if  pSelf and pSelf.world and pSelf.world.data and pSelf.world.data.team and pSelf.world.data.team.id == team then
            table.insert(filtered, player)
        end
    end

    return filtered
end


function Worlds.updateClasses(worldID)
    local self = Worlds.Instances[worldID]
    if not self then return false end

    for _, class in pairs(self.classesByName) do
        class.teams = {}
        for _, team in pairs(self.Teams) do
            if( not team.isReferee ) then 
                class.teams[team.id] = {}
            end 
        end
    end

    for _, pSelf in pairs(Worlds.getPlayers(worldID)) do
        local data = pSelf and pSelf.world and pSelf.world.data; 
        if data and data.class then
            local classData = self.classesByName[data.class]
            if classData and classData.teams and data.team and data.team.id and classData.teams[data.team.id] then
                table.insert(classData.teams[data.team.id], pSelf.Element)
            end
        end
    end

    
    Worlds.triggerWorldEvent("onBattlegroundUpdateClasses", worldID, self.classes)
    Worlds.updateWorld(self.id)
    return true
end

--  local playersWithClass = Match.getPlayersInTeamWithClass(playerData.matchId, playerData.gang, className)
--     local playersInGang = Match.getPlayersInTeam(playerData.matchId, playerData.gang)
--     local currentAmount = #playersWithClass

--     local maxAllowed
--     if classData.limit > 0 then
--         maxAllowed = math.floor(#playersInGang / classData.limit)
--         if maxAllowed < 1 then maxAllowed = 1 end
--     else
--         maxAllowed = 99999
--     end

--     if currentAmount >= maxAllowed then
--         triggerClientEvent(player, 'Clanwar>ClassSelectionResponse', player, false, ('La clase "%s" esta llena para tu gang. (%d/%d)'):format(classData.name, currentAmount, maxAllowed))
--         return
--     end


function Worlds.playerSelectClass(worldID, player, className)
    local self = Worlds.Instances[worldID]
    if not self then return false end

    local pSelf = PlayersManager.getPlayerFromElement(player); 
    local data = pSelf and pSelf.world and pSelf.world.data; 
    if ( not pSelf ) or ( not pSelf.world ) or ( pSelf.world.id ~= worldID ) then
        return false, ("You are not in this clan war.")
        
    end

    if ( not data.state ) or ( data.state ~= 'alive' ) then
        return false, ("You must be alive to select a class.")
        
    end

    local classData = self.classesByName[className]
    if not classData then
        return false, ("Invalid class selected.")
    end

    local playersWithClass = Worlds.getPlayersInTeamWithClass(worldID, data.team.id, className)
    local playersInGang = Worlds.getPlayersInTeam(worldID, data.team.id); 
    local currentAmount = table.size(playersWithClass)

    local maxAllowed
    if classData.limit > 0 then
        maxAllowed = math.floor(#playersInGang / classData.limit)
        if maxAllowed < 1 then maxAllowed = 1 end
    else
        maxAllowed = 99999
    end

    if currentAmount >= maxAllowed then
        return false, ("The class \"%s\" is full for your gang. (%d/%d)"):format(classData.name, currentAmount, maxAllowed)

    end

    data.class = className

    takeAllWeapons(player)
    local itemsReceived = {}
    for _, weapon in pairs(classData.weapons) do
        giveWeapon(player, weapon[1], weapon[2], true)
        table.insert(itemsReceived, ("%s(%d)"):format(getWeaponNameFromID(weapon[1]), weapon[2]))
    end
    setElementModel(player, classData.skin)
    -- iprint(classData.mines, classData) 
    if( classData.mines and classData.mines.enabled and tonumber(classData.mines.amount) > 0 ) then 
        Mines.setPlayerMines( player, tonumber(classData.mines.amount) )
        table.insert(itemsReceived, ("Mines(%d)"):format(tonumber(classData.mines.amount)))
    end
    -- Worlds.updateClasses(id)
    -- Worlds.syncPlayer(player)
    Worlds.updateWorld(self.id)
    outputChatBox(("#46DB02[ClanWar] #ffffffYou have been given: %s"):format(table.concat(itemsReceived, ", ")), player, 255, 255, 255, true)
    return true
end

addEvent( 'onBattlegroundPlayerSelectClass', true )
addEventHandler( 'onBattlegroundPlayerSelectClass', root, function ( className )
    if( not client ) then return end; 
    local pSelf = PlayersManager.getPlayerFromElement( client ); 
    if( not pSelf ) then return end; 
    if( not pSelf.world ) then return end; 
    if( not pSelf.world.id ) then return end; 
    local success, err = Worlds.playerSelectClass( pSelf.world.id, client, className)
    triggerClientEvent( client, 'onBattlegroundClassSelectionResponse', client, success, err) 
end )




-- WarzoneWorld1 = Worlds.createWarzoneWorld( 'Public #6', nil, { isPermanent = true } )




local glitchesData = {
	["quickreload"] = true,
	["fastmove"] = true,
	["fastfire"] = true,
	["crouchbug"] = true,
	["highcloserangedamage"] = false,
	["hitanim"] = false,
	["fastsprint"] = true,
	["baddrivebyhitbox"] = false,
	["quickstand"] = true,
	["kickoutofvehicle_onmodelreplace"] = false,
	["vehicle_rapid_stop"] = false,
}

local function toggleGlitches()
	for glitchName, glitchState in pairs(glitchesData) do
		setGlitchEnabled(glitchName, glitchState)
	end
end
addEventHandler("onResourceStart", resourceRoot, toggleGlitches)

