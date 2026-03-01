local ModeName = 'deathmatch'
local Definition = ModesManager.createMode(
    ModeName, {
        Name = 'Deathmatch',
        Description = 'Team Deathmatch - Most kills wins',
        Version = '1.0.0',
        Author = 'Brunoog',
        CountdownTime = 3000,
        FriendlyName = 'Deathmatch',
        OwnCycle = true,
        MixedSpawns = true,
    }
)

Definition.onMapStarting = function(World, Map, Controller)
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'
    local self = Worlds.Instances[World.id]
    local mapInfo = self.MapAssets.ResourceInfo
    local modeName = self.MapManager.CurrentMode or 'unknown'
    local mapName = mapInfo and mapInfo.name
    local str = ("Admin \"%s\" started map %s \"%s\""):format(
        adminName, tostring(firstUpper(modeName)), tostring(mapName)
    )
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
end

Definition.onMapCountdownStart = function(World, Time)
end

Definition.onMapCountdownEnd = function(World)
end

Definition.onRoundStart = function(World, Controller)
    local adminName = Controller and isElement(Controller) and Controller.Name or 'System'
    local str = ("Admin \"%s\" started the round!"):format(adminName)
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
end

local function RGBToHex(r, g, b)
    return string.format("#%02X%02X%02X", math.floor(r), math.floor(g), math.floor(b))
end

local TopRoundMessages = {
    [1] = {"#FFD7001st %s#FFFFFF Kills: %s | Damage: %s"},
    [2] = {"#FFD7001st %s#FFFFFF Kills: %s | Damage: %s", "#C0C0C02nd %s#FFFFFF Kills: %s | Damage: %s"},
    [3] = {"#FFD7001st %s#FFFFFF Kills: %s | Damage: %s", "#C0C0C02nd %s#FFFFFF Kills: %s | Damage: %s", "#CD7F323rd %s#FFFFFF Kills: %s | Damage: %s"},
}

Definition.getRoundPlayersStats = function(World)
    local stats = {}
    local self = Worlds.Instances[World.id]
    local isFFA = self and self.Settings and self.Settings.freeForAll
    for k, v in pairs(Worlds.getPlayers(World.id)) do
        local pSelf = PlayersManager.getPlayerFromElement(v.Element)
        if pSelf then
            local entry = {
                name = pSelf.Element.name,
                kills = pSelf.world.data.stats.roundKills or 0,
                deaths = pSelf.world.data.stats.roundDeaths or 0,
                damage = pSelf.world.data.stats.roundDamage or 0,
                state = pSelf.world.data.state,
                health = (pSelf.Element.health or 0) + (pSelf.Element.armor or 0)
            }
            if not isFFA then
                entry.team = pSelf.world.data.team
            end
            table.insert(stats, entry)
        end
    end
    return stats
end

-- Helper: get team kills total (from team-level accumulator)
local function getTeamKills(worldID, teamid)
    local team = Worlds.getTeam(worldID, teamid)
    return team and (team.team_kills or 0) or 0
end

Definition.onRoundEnd = function(World, args, Controller)
    local Players = {}
    local Top = 3
    local G_Players = Worlds.getPlayers(World.id)
    local self = Worlds.Instances[World.id]
    local isFFA = self and self.Settings and self.Settings.freeForAll

    for _, player in ipairs(G_Players) do
        if player.id then
            if isFFA then
                local Kills = player.world.data.stats.roundKills or 0
                local Damage = player.world.data.stats.roundDamage or 0
                local Name = getPlayerName(player.Element)
                table.insert(Players, {Name = Name, Kills = Kills, Damage = Damage})
            else
                local team = player.world.data.team and Worlds.getTeam(World.id, player.world.data.team.id)
                local side = team and tonumber(team.Side) or 0
                if side == 1 or side == 2 then
                    local Kills = player.world.data.stats.roundKills or 0
                    local Damage = player.world.data.stats.roundDamage or 0
                    local Name = getPlayerName(player.Element)
                    table.insert(Players, {Name = Name, Kills = Kills, Damage = Damage, Team = team})
                end
            end
        end
    end

    table.sort(Players, function(a, b) return a.Kills > b.Kills end)

    local modeName = firstUpper(self.MapManager.CurrentMode)
    local formattedText

    if isFFA then
        if #Players > 0 then
            local cleanName = string.gsub(Players[1].Name, "#%x%x%x%x%x%x", "")
            formattedText = ('#FFFFFF%s #FFFFFFwins %s with %d kills'):format(cleanName, modeName, Players[1].Kills)
        else
            formattedText = 'Round has finished'
        end
    else
        local r, g, b = 255, 255, 255
        local wTeam = args.winner and Worlds.getTeam(World.id, args.winner)
        if wTeam and wTeam.id then r, g, b = unpack(Worlds.getTeamColor(World.id, wTeam.id)) end
        local TeamColor = RGBToHex(r, g, b)
        formattedText = wTeam and wTeam.id
            and ('#FFFFFF%s%s #FFFFFFwins %s'):format(TeamColor, wTeam.Name, modeName)
            or ('Round has finished by a draw')
    end

    for _, player in ipairs(G_Players) do
        outputChatBox(formattedText, player.Element, 70, 219, 2, true)
        if #Players > 0 then
            outputChatBox(">> Top Players:", player.Element, 255, 255, 255, true)
            local messageSet = TopRoundMessages[math.min(#Players, Top)]
            for i = 1, math.min(#Players, Top) do
                local cleanName = string.gsub(Players[i].Name, "#%x%x%x%x%x%x", "")
                outputChatBox(messageSet[i]:format(cleanName, Players[i].Kills, Players[i].Damage), player.Element, 255, 255, 255, true)
            end
        end
    end

    -- Accumulate career stats
    for k, v in pairs(Worlds.getPlayers(World.id) or {}) do
        local pSelf = PlayersManager.getPlayerFromElement(v and isElement(v) or v.Element and isElement(v.Element) and v.Element)
        if not pSelf.world.data.stats then
            pSelf.world.data.stats = {}
        end
        local stats = pSelf.world.data.stats
        if not args.no_effect then
            stats.kills = (stats.kills or 0) + (stats.roundKills or 0)
            stats.damage = (stats.damage or 0) + (stats.roundDamage or 0)
            stats.deaths = (stats.deaths or 0) + (stats.roundDeath or 0)
        end
        stats.roundKills = 0
        stats.roundDamage = 0
        stats.roundDeath = 0
    end
end

Definition.onMapEnd = function(World)
end

Definition.onPlayerJoin = function(World, Player)
end

Definition.onPlayerLeave = function(World, Player)
end

Definition.onPlayerSelectTeam = function(World, Player, Team)
end

Definition.onPlayerWeaponPackGot = function(World, Player, WeaponPack)
end

Definition.onPlayerAdded = function(World, Player, Controller)
    local self = Worlds.Instances[World.id]
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'
    local str
    if self.Settings.freeForAll then
        str = ("Admin \"%s\" bought \"%s\" in the round."):format(adminName, Player.Element.name)
    else
        local teamObj = Worlds.getTeam(World.id, Player.world.data.team.id)
        local teamName = teamObj and teamObj.Name or 'Unknown'
        str = ("Admin \"%s\" bought \"%s\" in the round. (%s)"):format(adminName, Player.Element.name, teamName)
    end
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
end

Definition.onPlayerRemoved = function(World, Player, Controller)
    local self = Worlds.Instances[World.id]
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'
    local str
    if self.Settings.freeForAll then
        str = ("Admin \"%s\" removed \"%s\" from the round."):format(adminName, Player.Element.name)
    else
        local teamObj = Worlds.getTeam(World.id, Player.world.data.team.id)
        local teamName = teamObj and teamObj.Name or 'Unknown'
        str = ("Admin \"%s\" removed \"%s\" from the round. (%s)"):format(adminName, Player.Element.name, teamName)
    end
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' then
        Worlds.addPlayer(World.id, Player.Element, true)
        return
    end
end

-- No onCheckRound needed: round never ends by kills, only by time or endmap

Definition.onRoundTimesup = function(World)
    local self = Worlds.Instances[World.id]
    if not self then return end

    if self.Settings.freeForAll then
        local playerStats = Definition.getRoundPlayersStats(World)
        table.sort(playerStats, function(a, b) return (a.damage or 0) > (b.damage or 0) end)
        local topPlayer = playerStats[1]
        local wintext = ''
        if topPlayer then
            local cleanName = (topPlayer.name or 'Unknown'):gsub('#%x%x%x%x%x%x', '')
            wintext = ('%s wins the round with %d damage'):format(cleanName, topPlayer.damage or 0)
        end
        Worlds.endRound(World.id, {
            result     = { text = '', color = {255, 255, 255} },
            main_title = { text = 'Time over', color = {255, 255, 255} },
            sub_title  = { text = wintext, color = {255, 255, 255} },
            others = {},
            force = true,
            playerStats = playerStats,
            winner = 'draw',
            wintext = wintext,
            freeForAll = true,
        })
        Worlds.updateWorld(World.id)
        return
    end

    local teams = self.Teams
    if not teams or #teams < 2 then
        Worlds.endRound(World.id, {
            result     = { text = 'Draw', color = {255, 255, 255} },
            main_title = { text = 'Time over', color = {255, 255, 255} },
            sub_title  = { text = 'Not enough teams', color = {255, 255, 255} },
            others = {},
            force = true,
            playerStats = Definition.getRoundPlayersStats(World),
            winner = 'draw',
        })
        return
    end

    -- Determine winner by total team kills
    local teamStats = {}
    for _, team in pairs(teams) do
        if not team.isReferee then
            local kills = getTeamKills(World.id, team.id)
            table.insert(teamStats, { team = team, kills = kills })
        end
    end

    table.sort(teamStats, function(a, b) return a.kills > b.kills end)

    local reason = ""
    for _, data in ipairs(teamStats) do
        reason = string.format("%s%s - %i kills\n", reason, tostring(data.team.Name), data.kills)
    end

    if #teamStats == 0 then
        Worlds.endRound(World.id, {
            result     = { text = 'Draw', color = {255, 255, 255} },
            main_title = { text = 'Time over', color = {255, 255, 255} },
            sub_title  = { text = 'No teams', color = {255, 255, 255} },
            others = {},
            force = true,
            playerStats = Definition.getRoundPlayersStats(World),
            winner = 'draw',
        })
    elseif #teamStats >= 2 and teamStats[1].kills > teamStats[2].kills then
        local r, g, b = unpack(Worlds.getTeamColor(World.id, teamStats[1].team.id))
        Worlds.endRound(World.id, {
            result     = { text = '', color = {r, g, b} },
            main_title = { text = ('%s wins the round'):format(tostring(teamStats[1].team.Name)), color = {r, g, b} },
            sub_title  = { text = tostring(reason), color = {255, 255, 255} },
            others = {},
            force = true,
            playerStats = Definition.getRoundPlayersStats(World),
            winner = teamStats[1].team.id,
            wintext = ('%s wins the round'):format(tostring(teamStats[1].team.Name)),
        })
    else
        Worlds.endRound(World.id, {
            result     = { text = 'Draw', color = {255, 255, 255} },
            main_title = { text = 'Time over', color = {255, 255, 255} },
            sub_title  = { text = tostring(reason), color = {255, 255, 255} },
            others = {},
            force = true,
            playerStats = Definition.getRoundPlayersStats(World),
            winner = 'draw',
        })
    end

    Worlds.updateWorld(World.id)
end

Definition.onPlayerDamage = function(World, player, attacker, weapon, bodypart, loss)
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' then
        if (not Worlds.isPlayerSub(World.id, player)) and (attacker and isElement(attacker) and (not Worlds.isPlayerSub(World.id, player))) then
            local pSelf = PlayersManager.getPlayerFromElement(player)
            if pSelf.world.data and pSelf.world.data.state == 'alive' then
                local self = Worlds.Instances[World.id]
                player:setHealth(self.Settings.player_health or 100)
                player:setArmor(self.Settings.player_armor or 0)
            end
        end
        return
    end
    local vSelf = PlayersManager.getPlayerFromElement(player)
    if vSelf and vSelf.world.data and vSelf.world.data.state == 'lobby' then return end
    if attacker and isElement(attacker) and player ~= attacker then
        local pSelf = PlayersManager.getPlayerFromElement(attacker)
        if pSelf then
            if pSelf.world.data and pSelf.world.data.state == 'lobby' then return end
            pSelf.world.data.stats.roundDamage = (pSelf.world.data.stats.roundDamage or 0) + loss
            -- Accumulate on team level
            local attackerTeam = Worlds.getTeam(World.id, pSelf.world.data.team.id)
            if attackerTeam then
                attackerTeam.team_damage = (attackerTeam.team_damage or 0) + loss
            end
        end
    end
    PlayersManager.updatePlayer(player)
    if attacker and isElement(attacker) then
        PlayersManager.updatePlayer(attacker)
    end
    Worlds.updateTeamStats(World.id)
end

Definition.onPlayerWasted = function(World, player, killer, weapon, bodypart, stealth)
    local roundState = Worlds.Instances[World.id].MapManager.RoundState
    -- Outside active round: just respawn
    if roundState ~= 'started' and roundState ~= 'timesup' and roundState ~= 'ended' and roundState ~= 'endedMap' and roundState ~= 'waiting' then
        Worlds.addPlayer(World.id, player, true)
        return
    end
    -- Track kill stats
    if killer and isElement(killer) and player ~= killer then
        local pSelf = PlayersManager.getPlayerFromElement(killer)
        pSelf.world.data.stats.roundKills = (pSelf.world.data.stats.roundKills or 0) + 1
        -- Accumulate on team level so stats persist if player leaves
        local killerTeam = Worlds.getTeam(World.id, pSelf.world.data.team.id)
        if killerTeam then
            killerTeam.team_kills = (killerTeam.team_kills or 0) + 1
        end
    end
    local sSelf = PlayersManager.getPlayerFromElement(player)
    sSelf.world.data.stats.roundDeaths = (sSelf.world.data.stats.roundDeaths or 0) + 1
    local victimTeam = Worlds.getTeam(World.id, sSelf.world.data.team.id)
    if victimTeam then
        victimTeam.team_deaths = (victimTeam.team_deaths or 0) + 1
    end
    PlayersManager.updatePlayer(player)
    if killer and isElement(killer) then
        PlayersManager.updatePlayer(killer)
    end
    setElementFrozen(player, false)
    toggleAllControls(player, true)
    Worlds.updateTeamStats(World.id)
    Worlds.updateWorld(World.id)

    if roundState == 'started' then
        setTimer(function()
            if not isElement(player) then return end
            local pCheck = PlayersManager.getPlayerFromElement(player)
            if pCheck and pCheck.globalState == 'selectingTeam' then return end
            Worlds.addPlayer(World.id, player, true)
        end, 2000, 1)
    else
        local pDM = sSelf.world.data and sSelf.world.data.dm and sSelf.world.data.dm.id
        if pDM and tonumber(pDM) then
            Worlds.spawnPlayerInDM(World.id, player, pDM)
        else
            Worlds.spawnPlayerInLobby(World.id, player)
        end
    end
end

Definition.onPlayerTeamSet = function(World, player, teamid, controller)
    local self = Worlds.Instances[World.id]
    local adminName = controller and isElement(controller) and controller.name or 'System'
    local teamObj = Worlds.getTeam(World.id, teamid)
    local str = ("Admin \"%s\" changed \"%s\" team to \"%s\"."):format(
        adminName, player and isElement(player) and player.name or player.Element and player.Element.name or 'Unknown', teamObj and teamObj.Name or 'Unknown'
    )
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
end

Definition.onTeamsSwapped = function(World, Controller)
    local adminName = Controller and isElement(Controller) and Controller.name or 'System'
    local str = ("Admin \"%s\" swapped team sides."):format(adminName)
    local playersInMode = Worlds.getPlayers(World.id)
    for k, v in pairs(playersInMode) do
        chatAction(v.Element, str)
    end
end

-- Command to start a deathmatch map
addCommandHandler(ModeName, function(thePlayer, _, map)
    local pSelf = PlayersManager.getPlayerFromElement(thePlayer)
    if not pSelf or not pSelf.world.id then
        return chatError(thePlayer, 'You are not in a world')
    end
    if not Worlds.hasPermission(pSelf.world.id, thePlayer) then
        return false, 'You do not have permission to start maps'
    end
    local map = (map and MapManager.getMapFromShortName(ModeName, map) or MapManager.getRandomMap(ModeName))
    if not map or not map.name then
        chatError(thePlayer, '>> Error fetching map.')
        return
    end
    Worlds.startMap(pSelf.world.id, map.name, thePlayer)
end)
