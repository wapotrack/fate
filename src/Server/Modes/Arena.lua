local ModeName = 'arena'; 
local Definition = ModesManager.createMode( 
    ModeName, { 
        Name = 'Arena',
        Description = 'TeamKill / TimeUp Mode',
        Version = '1.0.0',
        Author = 'Brunoog',
        CountdownTime = 3000; 
        FriendlyName = 'Arena',
        OwnCycle = true; 
    }
)

Definition.onMapStarting = function( World, Map, Controller )
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'; 
    local self = Worlds.Instances[World.id]
    local mapInfo = self.MapAssets.ResourceInfo; 
    local modeName = self.MapManager.CurrentMode or 'unknown'; 
    local mapName = mapInfo and mapInfo.name
    local str = ("Admin \"%s\" started map %s \"%s\""):format(
        adminName, tostring(firstUpper(modeName)), tostring(mapName) 
    )
    local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end
end
Definition.onMapCountdownStart = function ( World, Time )
end 
Definition.onMapCountdownEnd = function ( World )
end
Definition.onRoundStart = function ( World, Controller )
    local adminName = Controller and isElement(Controller) and Controller.Name or 'System'; 
    local str = ("Admin \"%s\" started the round!"):format(
        adminName
    )
    local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end


    
end

TopRound = { };
TopRound.Messages = {
    [1] = {"#FFD7001st %s#FFFFFF Damage: %s | Kills: %s"},
    [2] = {"#FFD7001st %s#FFFFFF Damage: %s | Kills: %s", "#C0C0C02nd %s#FFFFFF Damage: %s | Kills: %s"},
    [3] = {"#FFD7001st %s#FFFFFF Damage: %s | Kills: %s", "#C0C0C02nd %s#FFFFFF Damage: %s | Kills: %s", "#CD7F323rd %s#FFFFFF Damage: %s | Kills: %s"},
}
function RGBToHex(r, g, b) return string.format("#%02X%02X%02X", math.floor(r), math.floor(g), math.floor(b)) end


Definition.onRoundEnd = function ( World, args, Controller )
    
    local Players = {}
    local Top = 3
    local G_Players = Worlds.getPlayers( World.id )
    
    for _, player in ipairs(G_Players) do
        if player.id then
            local team = player.world.data.team and Worlds.getTeam(World.id, player.world.data.team.id);
            local side = team and tonumber(team.Side) or 0
            if side == 1 or side == 2 then
                local Kills = player.world.data.stats.roundKills or 0 
                local Damage = player.world.data.stats.roundDamage or 0
                local Health = getElementHealth(player.Element)
                local Armor = getPedArmor(player.Element)
                local Name = getPlayerName(player.Element)
                local hex = RGBToHex( unpack( Worlds.getTeamColor(World.id, team.id) ))
                table.insert(Players, {Name = Name, Kills = Kills, Damage = Damage, Health = Health, Armor = Armor, Team = team})
            end
        end
    end
    
    table.sort(Players, function(a, b) return a.Damage > b.Damage end)
    
    local self = Worlds.Instances[World.id]
    local mapInfo = self.MapAssets.ResourceInfo; 
    local modeName = firstUpper(self.MapManager.CurrentMode); 
    local mapName = mapInfo and mapInfo.name
    local r, g, b = 255, 255, 255
    local wTeam = args.winner and Worlds.getTeam(World.id, args.winner)
    
    if wTeam and wTeam.id then r, g, b = unpack(Worlds.getTeamColor(World.id, wTeam.id)) end
    
    local TeamColor = RGBToHex(r, g, b)
    local TeamHealth = 0
    
    if wTeam and wTeam.id then
        local TeamPlayers = Worlds.getPlayersInTeam(World.id, wTeam.id)
        for _, player in ipairs(TeamPlayers) do
            if not isPedDead(player.Element) and player.world.data.state == 'alive' then
                TeamHealth = TeamHealth + getElementHealth(player.Element) + getPedArmor(player.Element)
            end
        end
    end
    
    local formattedText = wTeam and wTeam.id and ('#FFFFFF%s%s #FFFFFFwins %s with %s%s #FFFFFFhealth remaining'):format(TeamColor, wTeam.Name, modeName, TeamColor, math.floor(TeamHealth)) or ('Round has finished by a draw'):format(mName)
    
    for _, player in ipairs(G_Players) do
        outputChatBox(formattedText, player.Element, 70, 219, 2, true)
        if #Players > 0 then
            outputChatBox(">> Top Players:", player.Element, 255, 255, 255, true)
            local messageSet = TopRound.Messages[math.min(#Players, Top)]
            for i = 1, math.min(#Players, Top) do
                local cleanName = string.gsub(Players[i].Name, "#%x%x%x%x%x%x", "")
                local teamColor = Players[i].hexColor or "#FFFFFF"
                local coloredName = teamColor .. cleanName
                outputChatBox(messageSet[i]:format(coloredName, Players[i].Damage, Players[i].Kills), player.Element, 255, 255, 255, true)
            end
        end
    end 
    
    
    for k, v in pairs( Worlds.getPlayers( World.id ) or { } ) do 
        local pSelf = PlayersManager.getPlayerFromElement( v and isElement(v) or v.Element and isElement(v.Element) and v.Element ); 
        if( not pSelf.world.data.stats ) then 
            pSelf.world.data.stats = { };
        end
        local stats = pSelf.world.data.stats 
        if( not args.no_effect ) then         
            stats.kills = ( stats.kills or 0 ) + ( stats.roundKills or 0 );  
            stats.damage = ( stats.damage or 0 ) + ( stats.roundDamage or 0 );  
            stats.deaths = ( stats.deaths or 0 ) + ( stats.roundDeath or 0 );  
        end 
        stats.roundKills = 0; 
        stats.roundDamage = 0; 
        stats.roundDeath = 0; 
    end 
end


addCommandHandler( 'updatedamage', function ( thePlayer ) 
    local self = PlayersManager.getPlayerFromElement(thePlayer); 
    self.world.data.stats.roundDamage = math.random(0,555)
    self.world.data.stats.damage = math.random(0,555)
    PlayersManager.updatePlayer(thePlayer)
    outputChatBox( 'Your stats have randomly updated', thePlayer, 180, 180, 180 )
end)
Definition.onMapEnd = function ( World )
end

Definition.onPlayerJoin = function ( World, Player )
    iprint(Player, 'Joined')
end
Definition.onPlayerLeave = function ( World, Player )
    
end
Definition.onPlayerSelectTeam = function ( World, Player, Team )
end
Definition.onPlayerWeaponPackGot = function ( World, Player, WeaponPack )
    iprint('Arena onPlayerWeaponPackGot: ', Player, WeaponPack)
end 
Definition.onPlayerAdded = function ( World, Player, Controller )
    local self = Worlds.Instances[World.id];
    local teamObj = Worlds.getTeam(World.id, Player.world.data.team.id)
    local teamName = teamObj and teamObj.Name or 'Unknown'
    local adminName = Controller and isElement(Controller) and Controller.name or 'System' 
    local str = ("Admin \"%s\" bought \"%s\" in the round. (%s)"):format(
        adminName, Player.Element.name, teamName
    )
    local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end

    Definition.onCheckRound( World )
end
Definition.onPlayerRemoved = function ( World, Player, Controller )
    iprint('Arena onPlayerRemoved: ', tostring(Player))
    local self = Worlds.Instances[World.id];
    local teamObj = Worlds.getTeam(World.id, Player.world.data.team.id)
    local teamName = teamObj and teamObj.Name or 'Unknown'

    local adminName = Controller and isElement(Controller) and Controller.name or 'System' 
    local str = ("Admin \"%s\" removed \"%s\" from the round. (%s)"):format(
        adminName, Player.Element.name, teamName
    )
    local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    if( roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' ) then 
        local self = Worlds.Instances[World.id]; 
        Worlds.addPlayer( World.id, Player.Element, true ); 
        return 
    end

    Definition.onCheckRound( World ) 
end
Definition.onCheckRound = function (World)
    local teams = Worlds.Instances[World.id].Teams
    if( Worlds.Instances[World.id].MapManager.RoundState ~= 'started' ) then 
        return 
    end
    if not teams then
        return false, nil
    end

    local players = {}
    for _, v in pairs(teams) do
        local playersInTeam, error = Worlds.getPlayersInTeam(World.id, v.id)
        players[v.id] = {}
        for playerid, player in pairs(playersInTeam) do
            iprint('ELEMENTS', player.Element, player.world.data and player.world.data.state or false)
            if player and player.world and player.world.data and player.world.data.state and player.world.data.state == 'alive' then
                table.insert(players[v.id], player)
                iprint(player.Element, 'added to the list', k)
            end
        end
    end

    local aliveTeamCount = 0
    local winningTeam = nil
    for k, v in pairs(players) do
        if table.size(v) > 0 then
            aliveTeamCount = aliveTeamCount + 1
            winningTeam = k
        end
    end

    -- If autopause is active, don't end the round yet — wait until unpause to re-check
    local self = Worlds.Instances[World.id]
    if self.isPaused and self.Settings.autopause_on_disconnect then
        if aliveTeamCount <= 1 then
            self.pendingRoundCheck = true
        end
        return false, nil
    end

    if aliveTeamCount == 1 then 
        local teamStats = {}
        for teamId, team in pairs(teams) do
            local playersInTeam, error = Worlds.getPlayersInTeam(World.id, team.id)
            local count = {alive = 0, totalHealth = 0, team = team}
            for _, player in pairs(playersInTeam) do
                local pSelf = PlayersManager.getPlayerFromElement(player.Element)
                if pSelf and pSelf.world and pSelf.world.data and pSelf.world.data.state == 'alive' then
                    count.alive = count.alive + 1
                    count.totalHealth = count.totalHealth + math.floor(pSelf.Element.health or 0) + math.floor(pSelf.Element.armor or 0)
                end
            end
            table.insert(teamStats, count)
        end

        table.sort(teamStats, function(a, b)
            return a.alive > b.alive or (a.alive == b.alive and a.totalHealth >= b.totalHealth)
        end)
        local reason = ""
        for _, data in ipairs(teamStats) do
            reason = string.format("%s%s - %i vivos / %i hp\n", reason, tostring(data.team.Name), tostring(data.alive), tostring(data.totalHealth) )
        end

        Worlds.endRound( World.id, 
            {
            result     = { '', color = { 255, 255, 255 }}, 
            main_title = {('%s wins the round'):format( tostring(teamStats[1].team.Name) ), color = { r, g, b }}, 
            sub_title  = {tostring(reason), color = { 255, 255, 255 }}; 
            others = { }; 
            force = true; 
            playerStats = Definition.getRoundPlayersStats( World );
            winner = teamStats[1].team.id; 
        }); 

        return true, teamStats[1].team
    elseif( aliveTeamCount == 0 ) then
        iprint('DRAAAAAAAAAAW\nDRAAAAAAAW\n===========', aliveTeamCount)
        Worlds.endRound( World.id, 
            {
                result     = { text = 'Draw', color = { 255, 255, 255 }}, 
                main_title = { text = 'Time over', color = { 255, 255, 255 }}, 
                sub_title  = { text = 'No team has players alive', color = { 255, 255, 255 }}; 
                others = { }; 
                force = true; 
                playerStats = Definition.getRoundPlayersStats( World ); 
                winner = 'draw';
            }
        ); 
    else    
        return false, nil
    end
end
Definition.getRoundPlayersStats = function ( World )
    local stats = { }; 
    for k, v in pairs( Worlds.getPlayers(World.id) ) do 
        local pSelf = PlayersManager.getPlayerFromElement( v.Element ); 
        if( pSelf ) then 
            -- iprint( pSelf.world.data.state, 'ESTAOD DE ', pSelf.Element)            
            table.insert( stats, { 
                name = pSelf.Element.name, 
                kills = pSelf.world.data.stats.roundKills or 0, 
                deaths = pSelf.world.data.stats.roundDeaths or 0, 
                damage = pSelf.world.data.stats.roundDamage or 0,
                state = pSelf.world.data.state,
                team = pSelf.world.data.team; 
                health = (pSelf.Element.health or 0 ) + (pSelf.Element.armor or 0)
            } ) 
        end
    end
    return stats; 
end
function Definition.onRoundTimesup(World)
    local self = Worlds.Instances[World.id]; 
    if( not self ) then return end; 
    local teams = self.Teams
    -- iprint('TEAMS', teams)
    if not teams or #teams < 2 then 
        Worlds.endRound( World.id, 
            {
                result     = { text = 'Draw', color = { 255, 255, 255 }}, 
                main_title = { text = 'Time over', color = { 255, 255, 255 }}, 
                sub_title  = { text = 'Not enough sufficient teams', color = { 255, 255, 255 }}; 
                others = { }; 
                force = true; 
                playerStats = Definition.getRoundPlayersStats( World ); 
                winner = 'draw'; 
                 
            }
        ); 
        return 
    end
    -- iprint('TEAMS', teams )
    local teamStats = {}
    for teamId, team in pairs(teams) do
        local playersInTeam, error = Worlds.getPlayersInTeam(World.id, team.id)
        local count = {alive = 0, totalHealth = 0, team = team}
        for _, player in pairs(playersInTeam) do
            local pSelf = PlayersManager.getPlayerFromElement(player.Element)
            -- iprint('ELEMENT', pSelf.Element, pSelf.world.data.state)
            if pSelf and pSelf.world.data.state == 'alive' then
                count.alive = count.alive + 1
                count.totalHealth = count.totalHealth + math.floor(pSelf.Element.health or 0) + math.floor(pSelf.Element.armor or 0)
            end
        end
        -- iprint('PLAYERS IN TEAM', teamId, count.alive)
        table.insert(teamStats, count)
    end

    table.sort(teamStats, function(a, b)
        return a.alive > b.alive or (a.alive == b.alive and a.totalHealth >= b.totalHealth)
    end)

    local reason = ""
    for _, data in ipairs(teamStats) do
        reason = string.format("%s%s - %i vivos / %i hp\n", tostring(reason), tostring(data.team.Name), tostring(data.alive), tostring(data.totalHealth) )
    end

    if #teamStats == 0 or teamStats[1].alive == 0 then

            Worlds.endRound( World.id, 
            {
                result     = { text = 'Draw', color = { 255, 255, 255 }}, 
                main_title = { text = 'Time over', color = { 255, 255, 255 }}, 
                sub_title  = { text = tostring(reason), color = { 255, 255, 255 }}; 
                others = { }; 
                force = true; 
                playerStats = Definition.getRoundPlayersStats( World );
                winner = 'draw';  
                 
            }); 

    elseif teamStats[1].alive > teamStats[2].alive or (teamStats[1].alive == teamStats[2].alive and teamStats[1].totalHealth > teamStats[2].totalHealth) then

        local r, g, b = unpack(Worlds.getTeamColor( World.id, teamStats[1].team.id ))

            Worlds.endRound( World.id, 
            {
                result     = { text = '', color = { r, g, b }}, 
                main_title = { text = ('%s wins the round'):format( tostring(teamStats[1].team.Name) ), color = { r, g, b }}, 
                sub_title  = { text = tostring(reason), color = { 255, 255, 255 }}; 
                others = { }; 
                force = true; 
                playerStats = Definition.getRoundPlayersStats( World ); 
                winner = teamStats[1].team.id; 
                wintext = ('%s wins the round'):format( tostring(teamStats[1].team.Name) );
                 
            }); 


    else
        
        Worlds.endRound( World.id, 
            {
                result     = { text = 'Draw', color = { 255, 255, 255 }}, 
                main_title = { text = 'Time over', color = { 255, 255, 255 }}, 
                sub_title  = { text = tostring(reason), color = { 255, 255, 255 }}; 
                others = { }; 
                force = true; 
                playerStats = Definition.getRoundPlayersStats( World ); 
                winner = 'draw'; 
                 
            }
        ); 
    
    end

    Worlds.updateWorld( World.id )
end

Definition.onPlayerDamage = function ( World, player, attacker, weapon, bodypart, loss )
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    if( roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' ) then 
        if( (not Worlds.isPlayerSub(World.id, player) ) and ( attacker and isElement(attacker) and ( not Worlds.isPlayerSub(World.id.player) ) ) ) then 
            local pSelf = PlayersManager.getPlayerFromElement( player ); 
            if( pSelf.world.data and pSelf.world.data.state == 'alive' ) then 
                local self = Worlds.Instances[World.id];
                player:setHealth( self.Settings.player_health or 100 );
                player:setArmor( self.Settings.player_armor or 0 );
            end 
        end
        return
    end
    local vSelf = PlayersManager.getPlayerFromElement( player );
    if( vSelf and vSelf.world.data and vSelf.world.data.state == 'lobby' ) then return end
    if( attacker and isElement(attacker) and player ~= attacker ) then
        local pSelf = PlayersManager.getPlayerFromElement( attacker );
        if( pSelf ) then
            if( pSelf.world.data and pSelf.world.data.state == 'lobby' ) then return end
            pSelf.world.data.stats.roundDamage = ( pSelf.world.data.stats.roundDamage or 0 ) + loss;
            iprint( ( pSelf.world.data.stats.roundDamage or 0 ) + loss, loss )
        end
    end
    PlayersManager.updatePlayer(player); 
    if( attacker and isElement(attacker) ) then 
        PlayersManager.updatePlayer(attacker); 
        
    end
    Worlds.updateTeamStats(World.id)
end 
Definition.onPlayerWasted = function ( World, player, killer, weapon, bodypart, stealth )
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    if( roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' ) then
        local self = Worlds.Instances[World.id];
        Worlds.addPlayer( World.id, player, true )
        return
    end
    if( killer and isElement(killer) and player ~= killer ) then
        local pSelf = PlayersManager.getPlayerFromElement( killer );
        pSelf.world.data.stats.roundKills = ( pSelf.world.data.stats.roundKills or 0 ) + 1;
    end

    local sSelf = PlayersManager.getPlayerFromElement( player );
    sSelf.world.data.stats.roundDeaths = ( sSelf.world.data.stats.roundDeaths or 0 ) + 1;
    PlayersManager.updatePlayer(player); 
    if( killer and isElement(killer) ) then 
        PlayersManager.updatePlayer(killer); 
    end
    setElementFrozen(player, false)
    toggleAllControls(player, true)
    local pDM = sSelf.world.data and sSelf.world.data.dm and sSelf.world.data.dm.id
    if pDM and tonumber(pDM) then
        Worlds.spawnPlayerInDM(World.id, player, pDM)
    else
        Worlds.spawnPlayerInLobby(World.id, player)
    end
    Worlds.updateTeamStats(World.id)
    Definition.onCheckRound( World )
end 

Definition.onPlayerTeamSet = function ( World, player, teamid, controller )
    local self = Worlds.Instances[World.id]
    local adminName = Controller and isElement(Controller) and Controller.name or 'System' 
    local teamObj = Worlds.getTeam(World.id, teamid)
    local str = ("Admin \"%s\" changed \"%s\" team to \"%s\"."):format(
        adminName, player and isElement(player) and player.name or player.Element and player.Element.name or 'Unknown', teamObj and teamObj.Name or 'Unknown'
    )
        local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end

end 
Definition.onTeamsSwapped = function ( World, Controller )
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'; 
    local self = Worlds.Instances[World.id]
    local str = ("Admin \"%s\" swapped team sides."):format(
        adminName
    )
    local playersInMode = Worlds.getPlayers(World.id); 
    for k, v in pairs( playersInMode ) do 
        chatAction(v.Element, str)
    end
end 
-->Worlds.startMap(worldID, mapName, controller)
addCommandHandler( ModeName, function ( thePlayer, _, map )

    local pSelf = PlayersManager.getPlayerFromElement(thePlayer)
    if not pSelf or not pSelf.world.id then
        return chatError(thePlayer, 'You are not in a world')
    end
    if not Worlds.hasPermission(pSelf.world.id, thePlayer) then
        return false, 'You do not have permission to start maps'
    end
    local map = (map and MapManager.getMapFromShortName(ModeName, map) or MapManager.getRandomMap( ModeName ))  
    if( not map.name ) then 
        chatError(thePlayer, '>> Error fetching map.')
        return 
    end
    Worlds.startMap(pSelf.world.id, map.name, thePlayer)
end )



