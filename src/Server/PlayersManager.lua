PlayersManager.Instances          = { }; 
PlayersManager.InstancesByID      = { }; 
PlayersManager.InstancesByElement = { }; 

PlayersManager.getPlayerFromElement = function ( pElement )
    if( not pElement ) then 
        return false, 'Element not provided';  
    end
    if( not isElement(pElement) ) then 
        return false, 'Element is not an element'; 
    end
    if( getElementType(pElement) ~= 'player' ) then 
        return false, 'Element is not a player'; 
    end
    if( not PlayersManager.InstancesByElement[pElement] ) then 
        local Found = false; 
        for k, v in pairs( PlayersManager.Instances ) do 
            if( v.Element == pElement ) then 
                PlayersManager.InstancesByElement[pElement] = v; 
                Found = true; 
                break; 
            end
        end
        if( not Found ) then 
            local Player = { }; 
            Player.Element = pElement; 
            Player.id = #PlayersManager.Instances + 1; 
            setElementID( pElement, Player.id ); 
            Player.world = {
                onFate = true; 
                id   = false; 
                data = { };
            }
            Player.isLogged = false
            Player.globalState = 'selectingWorld'

            PlayersManager.Instances[Player.id] = Player; 
            PlayersManager.InstancesByID[Player.id] = Player; 
            PlayersManager.InstancesByElement[pElement] = Player; 
            bindKey(pElement,"y","down","chatbox", "teamchat")
        end 
    end 
    if( PlayersManager.InstancesByElement[pElement] ) then 
        return PlayersManager.InstancesByElement[pElement], 'Player found'; 
    else 
        return false, 'Player not found'; 
    end
end 
PlayersManager.getPlayerFromID = function ( id )
    if( not id ) then 
        return false, 'ID not provided'; 
    end
    if( not Players.InstancesByID[id] ) then 
        return false, 'Player not found'; 
    end
    return Players.InstancesByID[id]; 
end
PlayersManager.getPlayers = function ( )
    return PlayersManager.Instances; 
end
PlayersManager.updatePlayer = function ( player, args )
    if( player and isElement(player) and getElementType( player ) == 'player' ) then 
        triggerClientEvent(player, 'PlayerManager>UpdateClient', player, args and args or PlayersManager.getPlayerFromElement( player )  )
    end
end 

addEventHandler( 'onResourceStart', resourceRoot, function ( )
    for k, v in pairs( getElementsByType( 'player' ) ) do 
        setTimer(PlayersManager.getPlayerFromElement, 500, 1, v); 
    end
end )
addEventHandler( 'onPlayerJoin', root, function ( )
    PlayersManager.getPlayerFromElement( source ); 
end )
addEventHandler( 'onPlayerQuit', root, function ( )
    local Player = PlayersManager.getPlayerFromElement( source ); 
    if( Player ) then
        -- Save player data before cleanup if they are in a world
        if Player.world and Player.world.id and Worlds.Instances[Player.world.id] then
            local worldID = Player.world.id
            local self = Worlds.Instances[worldID]
            local serial = getPlayerSerial(source)
            
            if serial then
                local savedData = {
                    serial = serial,
                    name = source.name,
                    teamID = Player.world.data and Player.world.data.team and Player.world.data.team.id or nil,
                    teamSub = Player.world.data and Player.world.data.team and Player.world.data.team.sub or false,
                    stats = Player.world.data and Player.world.data.stats and {
                        kills = Player.world.data.stats.kills or 0,
                        damage = Player.world.data.stats.damage or 0,
                        deaths = Player.world.data.stats.deaths or 0,
                        roundKills = Player.world.data.stats.roundKills or 0,
                        roundDamage = Player.world.data.stats.roundDamage or 0,
                        roundDeaths = Player.world.data.stats.roundDeaths or 0,
                    } or nil,
                    disconnectedAt = getTickCount(),
                }
                
                -- Save round state (position, weapons, health, armor) if alive in active round
                local roundState = self.MapManager.RoundState
                local wasAlive = Player.world.data and Player.world.data.state == 'alive'
                local currentRound = self.MapManager.CurrentRound
                
                if wasAlive and (roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown') then
                    savedData.roundState = {
                        posX = source.position.x,
                        posY = source.position.y,
                        posZ = source.position.z,
                        rotZ = source.rotation.z,
                        health = getElementHealth(source),
                        armor = getPedArmor(source),
                        interior = getElementInterior(source),
                        weapons = {},
                        currentRound = currentRound,
                        mapName = self.MapManager.currentMap and self.MapManager.currentMap.name or nil,
                    }
                    for slot = 0, 12 do
                        local weaponID = getPedWeapon(source, slot)
                        local ammo = getPedTotalAmmo(source, slot)
                        if weaponID > 0 and ammo > 0 then
                            table.insert(savedData.roundState.weapons, { id = weaponID, ammo = ammo })
                        end
                    end
                end
                
                self.DisconnectedPlayers = self.DisconnectedPlayers or {}
                self.DisconnectedPlayers[serial] = savedData
                
                -- Autopause if setting enabled and player was alive in active round
                if wasAlive and self.Settings.autopause_on_disconnect and (roundState == 'started') then
                    if not self.isPaused then
                        Worlds.togglePause(worldID, true)
                        Worlds.broadcastMessage(worldID, ('Round paused: "%s" disconnected (autopause enabled)'):format(source.name), {255, 200, 0})
                    end
                end
                
                -- Remove player from round if alive
                if wasAlive and (roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown' or roundState == 'timesup') then
                    Worlds.removePlayer(worldID, source)
                end
                
                -- Leave the world
                local map = self.MapManager.currentMap
                if map then
                    local mode = ModesManager.getMode(map.mode)
                    if mode then mode.onPlayerLeave(self, Player) end
                end
                
                local queueIndex = table.indexOf(self.adminQueue, source)
                if queueIndex then table.remove(self.adminQueue, queueIndex) end
                
                if self.Admin == source then
                    self.previousAdmin = source
                    self.adminLeftAt = getTickCount()
                    if isTimer(self.adminTimeoutTimer) then killTimer(self.adminTimeoutTimer) end
                    self.adminTimeoutTimer = setTimer(function() Worlds.checkAdminTimeout(worldID) end, 180000, 1)
                end
                
                local remainingPlayers = Worlds.getPlayers(worldID)
                -- Count remaining minus the quitting player (source still exists briefly)
                local actualRemaining = 0
                for _, p in ipairs(remainingPlayers) do
                    if p.Element ~= source then actualRemaining = actualRemaining + 1 end
                end
                if actualRemaining == 0 then
                    self.lastPlayerLeftAt = getTickCount()
                    if isTimer(self.emptyWorldTimer) then killTimer(self.emptyWorldTimer) end
                    self.emptyWorldTimer = setTimer(function() Worlds.checkEmptyWorld(worldID) end, 600000, 1)
                end
                
                Worlds.triggerWorldEvent("onWorldPlayerLeave", worldID, { name = source.name, id = getElementID(source) })
            end
            
            Player.world.id = false
            Player.world.data = {}
        end
        
        PlayersManager.Instances[Player.id] = nil; 
        PlayersManager.InstancesByID[Player.id] = nil; 
        PlayersManager.InstancesByElement[source] = nil; 
    end
end )
addEvent( 'Players>OnResourceLoaded', true )
addEventHandler( 'Players>OnResourceLoaded', root, function ( )
    if( not client ) then return end
    local player = PlayersManager.getPlayerFromElement( client ); 
    -- iprint('XD', player)
    
    setTimer(function(client)
        if isElement(client) then
            triggerClientEvent(client, 'Worlds>UpdateWorldsList', client, Worlds.getWorldsList())
            PlayersManager.updatePlayer(client)
        end
    end, 1000, 1, client)
end )
addEventHandler( 'onPlayerLogin', root, function ( )
    if( source.account and not source.account.guest ) then 
        local player = PlayersManager.getPlayerFromElement( source );
        player.isLogged = true;
        player.globalState = 'selectingWorld';
        triggerClientEvent(source, 'Worlds>UpdateWorldsList', source, Worlds.getWorldsList())
        PlayersManager.updatePlayer( source ); 
    end
end )



function isPlayerOnFate( thePlayer )
    local self =  PlayersManager.getPlayerFromElement( thePlayer );
    return self and self.globalState and self.globalState ~= 'none' or false
end

function removePlayerFromFate( pElement )
    local Player =  PlayersManager.getPlayerFromElement( pElement );
            Player.Element = pElement; 
            Player.id = #PlayersManager.Instances + 1; 
            setElementID( pElement, Player.id ); 
            Player.world = {
                onFate = false; 
                id   = false; 
                data = { };
            }
            Player.isLogged = pElement.account and (not pElement.account.guest); 
            Player.globalState = 'none'

            PlayersManager.Instances[Player.id] = Player; 
            PlayersManager.InstancesByID[Player.id] = Player; 
            PlayersManager.InstancesByElement[pElement] = Player; 
            PlayersManager.updatePlayer( pElement, Player ); 
end 
addEvent('onRequestScoreboardUpdate', true)
addEventHandler( 'onRequestScoreboardUpdate', root, function ( )
    if ( not client ) then return end;
    local self = PlayersManager.getPlayerFromElement( client );
    local players = {};
    if ( self and self.world and self.world.id ) then 
        triggerClientEvent(client, 'onRequestScoreboardUpdate', client, Worlds.getPlayers( self.world.id ) );
    end 
end )       


addEvent('onUpdateMyMiscInfo', true)
addEventHandler('onUpdateMyMiscInfo', root, function ( data )
    local self = PlayersManager.getPlayerFromElement( client ); 
    self.miscInfo = data;
end )   