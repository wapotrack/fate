WorldManager = {}
WorldManager.instances = {}
WorldManager.currentWorld = nil
WorldManager.timers = {}

addEvent('onWorldCreated', true)
addEvent('onWorldDestroyed', true)
addEvent('onWorldPlayerJoin', true)
addEvent('onWorldPlayerLeave', true)
addEvent('onWorldPlayerAdded', true)
addEvent('onWorldPlayerRemoved', true)
addEvent('onWorldPlayerTeamSet', true)
addEvent('onWorldPlayerDamage', true)
addEvent('onWorldPlayerWasted', true)
addEvent('onWorldMapStarting', true)
addEvent('onWorldMapCountdownStart', true)
addEvent('onWorldMapCountdownEnd', true)
addEvent('onWorldRoundStart', true)
addEvent('onWorldRoundTimesup', true)
addEvent('onWorldRoundEnd', true)
addEvent('onWorldMatchEnd', true)
addEvent('onWorldMapEnd', true)
addEvent('onWorldTeamsSwapped', true)
addEvent('onWorldWeaponSelected', true)
addEvent('onWorldSettingsChanged', true)
addEvent('onWorldAdminChanged', true)
addEvent('onWorldPauseStateChanged', true)
addEvent('onWorldTimerUpdate', true)
addEvent('World>FullSync', true)



addEventHandler('onWorldPlayerDamage', root, function(worldID, damageInfo, teams)
    if not WorldManager.instances[worldID] then return end
    WorldManager.instances[worldID].Teams = teams;
    updateHudComponent({'bottomCenter'})
end)

addEventHandler('onWorldPlayerWasted', root, function(worldID, damageInfo, teams)
    if not WorldManager.instances[worldID] then return end
    WorldManager.instances[worldID].Teams = teams
    updateHudComponent({'bottomCenter'})
end)

function WorldManager.killTimer(timerName)
    if WorldManager.timers[timerName] and isTimer(WorldManager.timers[timerName]) then
        killTimer(WorldManager.timers[timerName])
        WorldManager.timers[timerName] = nil
    end
end

function WorldManager.killAllTimers()
    for timerName, timer in pairs(WorldManager.timers) do
        if isTimer(timer) then
            killTimer(timer)
        end
    end
    WorldManager.timers = {}
end

function WorldManager.syncTimers(timersData)
    if not timersData then return end
    for timerName, timeLeft in pairs(timersData) do
        WorldManager.killTimer(timerName)
        if timeLeft and tonumber(timeLeft) and timeLeft > 0 then
            WorldManager.timers[timerName] = setTimer(function() end, timeLeft, 1)
        end
    end
end

function WorldManager.getTimerRemaining(timerName)
    if WorldManager.timers[timerName] and isTimer(WorldManager.timers[timerName]) then
        return getTimerDetails(WorldManager.timers[timerName])
    end
    return false
end

function WorldManager.getCurrentWorld()
    local clientData = getClientData()
    if clientData and clientData.world and clientData.world.id then
        return WorldManager.instances[clientData.world.id]
    end
    return nil
end

function WorldManager.getWorldByID(worldID)
    return WorldManager.instances[worldID]
end

addEventHandler('World>FullSync', root, function(worldID, worldData)
    if not worldID then
        WorldManager.currentWorld = nil
        WorldManager.killAllTimers()
        return
    end
    if not WorldManager.instances[worldID] then
        WorldManager.instances[worldID] = {}
    end

    local previousTeams = WorldManager.instances[worldID].Teams

    for k, v in pairs(worldData) do
        WorldManager.instances[worldID][k] = v
    end

    if not worldData.Teams and previousTeams then
        WorldManager.instances[worldID].Teams = previousTeams
    end

    WorldManager.currentWorld = WorldManager.instances[worldID]
    if worldData.Timers then
        WorldManager.syncTimers(worldData.Timers)
    end
    local clientData = getClientData()
    local state = clientData and clientData.world and clientData.world.data and clientData.world.data.state
    local globalState = clientData and clientData.globalState


    updateHudComponent('all'); 
        

    if clientData.isLogged and globalState == 'selectingWorld' then
        WorldSelector.Active = true
        setCameraMatrix(unpack({ -835.88848876953, 838.78607177734, 62.776500701904, -836.81530761719, 838.41137695312, 62.801963806152, 0, 70 }))
        hud.show(false)
    else
        WorldSelector.Active = false
        if globalState ~= 'selectingTeam' then
            hud.show(true)
            -- Reset camera to player when reconnecting to a world (not during team selection)
            -- Only reset camera if player is not alive in an active round (avoid disrupting gameplay)
            local roundState = WorldManager.instances[worldID] and WorldManager.instances[worldID].MapManager and WorldManager.instances[worldID].MapManager.RoundState
            local isInActiveRound = (roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown') and (state == 'alive')
            if not isInActiveRound and not CameraState.active then
                CameraState.active = false
                setCameraTarget(localPlayer)
            end
        end
    end
end)

addEventHandler('onWorldMapStarting', root, function(worldID, mapInfo, timersData, mapAssets, teams)
    if not WorldManager.instances[worldID] then
        WorldManager.instances[worldID] = {}
    end
    local world = WorldManager.instances[worldID]
    world.MapAssets = mapAssets
    if not world.MapManager then
        world.MapManager = {}
    end
    world.Teams = teams; 
    world.MapManager.RoundState = 'startingMap'
    world.MapManager.currentMap = mapInfo
    world.MapManager.CurrentMode = mapInfo.modeName
    world.MapManager.isCustomMap = mapInfo.isCustom
    world.MapManager.CurrentRound = mapInfo.roundNumber
    WorldManager.syncTimers(timersData)
    local clientData = getClientData()
    local state = clientData and clientData.world and clientData.world.data and clientData.world.data.state
    if state and state ~= 'lobby' then
        if mapAssets and mapAssets.Central_Marker then
            startMapOverview(mapAssets.Central_Marker, WorldManager.timers['startMap'])
        end
    end
    updateHudComponent('all', 'onWorldMapStarting');
end)

addEventHandler('onWorldMapCountdownStart', root, function(worldID, countdownTime, timersData)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if not world.MapManager then world.MapManager = {} end
    world.MapManager.RoundState = 'countdown'
    WorldManager.syncTimers(timersData)
    local clientData = getClientData()
    local state = clientData and clientData.world and clientData.world.data and clientData.world.data.state
    local globalState = clientData and clientData.globalState
    if state and state ~= 'lobby' and globalState == 'play' then
        local count = math.ceil(countdownTime / 1000)
        if count <= 3 and count > 0 and not Countdown.active then
            Countdown.active = true
            Countdown.startCount(count, countdownTime)
        end
    end
    updateHudComponent('all', 'onWorldMapCountdownStart');
end)

addEventHandler('onWorldMapCountdownEnd', root, function(worldID)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if Countdown.active then
        Countdown.active = false
    end
    updateHudComponent('all', 'onWorldMapCountdownEnd');
end)

addEventHandler('onWorldRoundStart', root, function(worldID, roundTime, timersData, teams)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if not world.MapManager then world.MapManager = {} end
    world.MapManager.RoundState = 'started'
    world.MapManager.RoundTime = roundTime
    world.Teams = teams
    WorldManager.syncTimers(timersData)
    if CameraState.active then
        CameraState.active = false
        setCameraTarget(localPlayer)
    end
    updateHudComponent('all', 'onWorldRoundStart'); 
end)

addEventHandler('onWorldRoundTimesup', root, function(worldID, timersData)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if not world.MapManager then world.MapManager = {} end
    world.MapManager.RoundState = 'timesup'
    WorldManager.syncTimers(timersData)
    updateHudComponent('all', 'onWorldRoundTimesup');
end)

addEventHandler('onWorldRoundEnd', root, function(worldID, roundEndData, timersData)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if not world.MapManager then world.MapManager = {} end
    world.MapManager.RoundState = 'ended'
    world.roundEnding = roundEndData
    world.Teams = roundEndData.teams
    WorldManager.syncTimers(timersData)
    -- Always save round to history
    TopRound.saveRoundToHistory(worldID, roundEndData)
    if roundEndData and not roundEndData.no_effect then
        TopRound.show(worldID, roundEndData.playerStats, roundEndData.winner, roundEndData.wintext, roundEndData.freeForAll)
        setGameSpeed(0)
    end
    updateHudComponent('all', 'onWorldRoundEnd');
end)

addEventHandler('onWorldMatchEnd', root, function(worldID, matchSummaryData)
    if not WorldManager.instances[worldID] then return end
    TopRound.showMatchSummary(worldID, matchSummaryData)
end)

addEventHandler('onWorldMapEnd', root, function(worldID, mapEndData, timersData)
    if not WorldManager.instances[worldID] then return end
    local world = WorldManager.instances[worldID]
    if not world.MapManager then world.MapManager = {} end
    world.MapManager.RoundState = 'waiting'
    world.MapManager.isCustomMap = false
    world.roundEnding = nil
    WorldManager.syncTimers(timersData)
    if getGameSpeed() ~= 1 then
        setGameSpeed(1)
    end
    if mapEndData.willCycle and world.MapAssets and world.MapAssets.Central_Marker then
        -- startMapOverview(world.MapAssets.Central_Marker, WorldManager.timers['cycle'])
    end
    updateHudComponent('all', 'onWorldMapEnd');
end)

addEventHandler('onWorldPlayerJoin', root, function(worldID, playerInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerJoin');
    if( playerInfo and playerInfo.element and playerInfo.element == localPlayer ) then 
        showCursor(false)
    end 
    
end)

addEventHandler('onWorldPlayerLeave', root, function(worldID, playerInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerLeave');
end)

addEventHandler('onWorldPlayerAdded', root, function(worldID, playerInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerAdded');
end)

addEventHandler('onWorldPlayerRemoved', root, function(worldID, playerInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerRemoved');
end)

addEventHandler('onWorldPlayerTeamSet', root, function(worldID, teamInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerTeamSet');
end)

addEventHandler('onWorldPlayerWasted', root, function(worldID, wastedInfo)
    if not WorldManager.instances[worldID] then return end
    updateHudComponent('all', 'onWorldPlayerWasted');
end)

addEventHandler('onWorldAdminChanged', root, function(worldID, newAdmin, oldAdmin)
    if not WorldManager.instances[worldID] then return end
    WorldManager.instances[worldID].Admin = newAdmin
    updateHudComponent('all', 'onWorldAdminChanged');
end)

addEventHandler('onWorldPauseStateChanged', root, function(worldID, isPaused)
    if not WorldManager.instances[worldID] then return end
    WorldManager.instances[worldID].isPaused = isPaused
    if isPaused then
        setGameSpeed(0)
        setElementFrozen(localPlayer, true)
    else
        setGameSpeed(1)
        setElementFrozen(localPlayer, false)
    end
    updateHudComponent('all', 'onWorldPauseStateChanged');
end)

addEvent('Worlds>UpdateWorldsList', true)
addEventHandler('Worlds>UpdateWorldsList', root, function(instances)
    local clientData = getClientData()
    
    WorldManager.instances = {}
    
    for k, v in pairs(instances) do
        WorldManager.instances[k] = {}
        for argID, arg in pairs(v) do
            if argID ~= 'Timers' then
                WorldManager.instances[k][argID] = arg
            end
        end
        WorldManager.instances[k].allowedJoin = (v.admin and v.admin.element == localPlayer) or (v.allowedPlayers and v.allowedPlayers[localPlayer]) or false
    end
    
    if clientData.isLogged and clientData.globalState == 'selectingWorld' then
        WorldSelector.Active = true
        setCameraMatrix(unpack({ -835.88848876953, 838.78607177734, 62.776500701904, -836.81530761719, 838.41137695312, 62.801963806152, 0, 70 }))
        hud.show(false)
    else
        if clientData.globalState ~= 'selectingTeam' then
            hud.show(true)
        end
    end
end)





local JoinMenu = { 
    lookAtOffset = Vector3( 402.92960, 2535.30811, 16.54551 ), 
    cameraDefaultOffset = { distance = 100, zOffset = 20 },
    rotationSpeed = 30
}

local MenuCamState = {
    active = false,
    angle = 0,
    updateFunction = nil
}

setTimer(function()
    local clientData = getClientData()
    if not clientData or not clientData.world or not clientData.world.id then
        fadeCamera(true)
        if not MenuCamState.active then
            MenuCamState.active = true
            MenuCamState.angle = 0
            MenuCamState.updateFunction = function(dt)
                MenuCamState.angle = MenuCamState.angle + JoinMenu.rotationSpeed * (dt / 1000)
                local rad = math.rad(MenuCamState.angle)
                local dist = JoinMenu.cameraDefaultOffset.distance
                local zOff = JoinMenu.cameraDefaultOffset.zOffset
                local look = JoinMenu.lookAtOffset
                local camX = look.x + dist * math.cos(rad)
                local camY = look.y + dist * math.sin(rad)
                local camZ = look.z + zOff
                setCameraMatrix(camX, camY, camZ, look.x, look.y, look.z)
            end
            addEventHandler("onClientPreRender", root, MenuCamState.updateFunction)
        end
        return
    else
        if MenuCamState.active then
            MenuCamState.active = false
            removeEventHandler("onClientPreRender", root, MenuCamState.updateFunction)
            -- setCameraTarget(localPlayer)
        end
    end


    local worldData = WorldManager.instances[clientData.world.id]
    local globalState = clientData.globalState
    if not worldData or not worldData.id or globalState ~= 'play' then
        return
    end
    local roundTimer = WorldManager.getTimerRemaining('round')

    local world = getClientWorld( ); 
    if( not world ) then end; 

    local map = world and world.MapManager and world.MapManager.currentMap; 
    if( (not map) or (map) and (not map.mode) ) then return end; 
    if( map.mode and map.mode:lower() ~= 'battleground' ) then 
        if roundTimer and worldData.MapManager and worldData.MapManager.RoundState == 'started' then
            local time = string.formatTime(roundTimer, roundTimer / 1000 > 3600 and '%h:%m:%s' or '%m:%s')
            dxDrawTextAligned(time, screen.x / 2, screen.y - 20, _, _, tocolor(255, 255, 255), 1, fonts.get('futura', 17 * scale), 'center', 'center')
        end
    end

    local endMapTimer = WorldManager.getTimerRemaining('endMap')
    if endMapTimer and worldData.roundEnding then
        TopRound.show(worldData.id, worldData.roundEnding.playerStats, worldData.roundEnding.winner, worldData.roundEnding.wintext, worldData.roundEnding.freeForAll)
        setGameSpeed(0)
    else
        if getGameSpeed() ~= 1 and not worldData.isPaused and not WorldManager.getTimerRemaining('unpausing') then
            setGameSpeed(1)
        end
    end
    local cycleTimer = WorldManager.getTimerRemaining('cycle')
    if cycleTimer then
        dxDrawRectangle(0, 0, screen.x, screen.y, tocolor(0, 0, 0, 255), true)
    end
    local startMapTimer = WorldManager.getTimerRemaining('startMap')
    if not startMapTimer then
        if CameraState.active then
            CameraState.active = false
            setCameraTarget(localPlayer)
        end
    end
    local state = clientData.world.data and clientData.world.data.state
    if (startMapTimer or cycleTimer) and state ~= 'lobby' then
        
        if worldData.MapAssets and worldData.MapAssets.Central_Marker and clientData.world.data.team and (not clientData.world.data.team.sub ) then
            -- startMapOverview(worldData.MapAssets.Central_Marker, WorldManager.timers['startMap'] or WorldManager.timers['cycle'])
        end

    end
    local unpausingTimer = WorldManager.getTimerRemaining('unpausing')
    if worldData.isPaused or unpausingTimer then
        setGameSpeed(0)
        setElementFrozen(localPlayer, true)
    else
        if getGameSpeed() ~= 1 and not endMapTimer then
            setGameSpeed(1)
        end
        if isElementFrozen(localPlayer) and worldData.MapManager and worldData.MapManager.RoundState == 'started' then
            setElementFrozen(localPlayer, false)
        end
    end
end,0,0)

addEvent('CEF>Worlds>requestJoinWorld', true)
addEventHandler('CEF>Worlds>requestJoinWorld', root, function(worldID)
    worldID = tonumber(worldID)
    if not worldID then return end
    if not WorldManager.instances[worldID] then return end
    triggerServerEvent('Worlds>requestJoinWorld', resourceRoot, worldID)
end)

addEvent('CEF>Worlds>requestCreateWorld', true)
addEventHandler('CEF>Worlds>requestCreateWorld', root, function(worldName, isPrivate)
    if not worldName or worldName == '' then
        outputChatBox('World name is required', 255, 0, 0)
        return
    end
    if string.len(worldName) < 3 then
        outputChatBox('World name must be at least 3 characters', 255, 0, 0)
        return
    end
    if string.len(worldName) > 32 then
        outputChatBox('World name must be less than 32 characters', 255, 0, 0)
        return
    end
    triggerServerEvent('Worlds>requestCreateWorld', resourceRoot, worldName, isPrivate)
end)

addEvent('Worlds>onRequestJoinWorld', true)
addEventHandler('Worlds>onRequestJoinWorld', root, function(success, error)
    if success then
        WorldSelector.Active = false
        guiSetInputMode("allow_binds")
        showCursor(false)
    end
end)

addEvent('Worlds>onRequestCreateWorld', true)
addEventHandler('Worlds>onRequestCreateWorld', root, function(success, message, worldID)
    if success then
        outputChatBox(message or 'World created successfully!', 0, 255, 0)
    else
        outputChatBox(message or 'Failed to create world', 255, 0, 0)
    end
end)

addEvent('Worlds>UpdatePlayerList', true)
addEventHandler('Worlds>UpdatePlayerList', root, function(playersList)
    
end)