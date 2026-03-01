MatchManager = {}
MatchManager.MAX_PAUSES_PER_TEAM = 3
MatchManager.Logs = {}
MatchManager.DuelMaps = {} -- per-world duel map override

local db = exports.mysql:fetchdb()

function MatchManager.initializeDatabase()
    if not db then
        outputDebugString("[MatchManager] No database connection available", 2)
        return
    end
    db:exec([[
        CREATE TABLE IF NOT EXISTS fate_matches(
            id INT AUTO_INCREMENT PRIMARY KEY,
            match_type VARCHAR(20) NOT NULL,
            gangs TEXT NOT NULL,
            teams_data TEXT NOT NULL,
            elo_data TEXT,
            winner_gang VARCHAR(100),
            preset VARCHAR(50),
            map_name VARCHAR(100),
            dimension INT,
            duration INT,
            ended_naturally TINYINT DEFAULT 0,
            start_date DATETIME DEFAULT CURRENT_TIMESTAMP,
            end_date DATETIME,
            match_data TEXT,
            INDEX idx_winner (winner_gang),
            INDEX idx_date (end_date)
        )
    ]])

    db:exec([[
        CREATE TABLE IF NOT EXISTS fate_match_logs(
            id INT AUTO_INCREMENT PRIMARY KEY,
            match_id INT NOT NULL,
            timestamp BIGINT NOT NULL,
            action VARCHAR(50) NOT NULL,
            action_text TEXT NOT NULL,
            FOREIGN KEY (match_id) REFERENCES fate_matches(id) ON DELETE CASCADE,
            INDEX idx_match (match_id),
            INDEX idx_action (action)
        )
    ]])

    db:exec([[
        CREATE TABLE IF NOT EXISTS fate_match_players(
            id INT AUTO_INCREMENT PRIMARY KEY,
            match_id INT NOT NULL,
            account_name VARCHAR(100) NOT NULL,
            gang VARCHAR(100) NOT NULL,
            kills INT DEFAULT 0,
            deaths INT DEFAULT 0,
            damage FLOAT DEFAULT 0,
            FOREIGN KEY (match_id) REFERENCES fate_matches(id) ON DELETE CASCADE,
            INDEX idx_match (match_id),
            INDEX idx_account (account_name)
        )
    ]])

    outputDebugString("[MatchManager] Database tables initialized", 3)
end

addEventHandler("onResourceStart", resourceRoot, function()
    MatchManager.initializeDatabase()
end)

function MatchManager.checkCWRestriction(worldID, command)
    if not worldID or not Worlds.Instances[worldID] then return true end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return true end
    return false, ('Command "%s" is restricted during an active match'):format(command)
end

function MatchManager.getPlayerClan(player)
    local ok, gang = pcall(exports.gangsystem.GetPlayerGang, exports.gangsystem, player)
    if ok and gang and gang ~= 'None' and gang ~= '' then
        return gang
    end
    return nil
end

function MatchManager.getClanELO(clanName)
    if not db or not clanName then return 1000 end
    local ok, result = pcall(function()
        return db:query('SELECT respect FROM Gangs WHERE name = ?', clanName):poll(-1)
    end)
    if ok and result and result[1] and result[1].respect then
        return tonumber(result[1].respect) or 1000
    end
    return 1000
end

function MatchManager.isPlayerInClan(player, clanName)
    local playerClan = MatchManager.getPlayerClan(player)
    if not playerClan or not clanName then return false end
    iprint(playerClan, clanName)
    return playerClan:lower() == clanName:lower()
end

function MatchManager.createMatch(worldID, matchType, teamNameA, teamNameB, controller, presetName)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not Worlds.hasPermission(worldID, controller) then return false, 'No permission' end
    if self.Match and self.Match.active then return false, 'A match is already active' end
    if not teamNameA or not teamNameB then return false, 'Both team names are required' end

    if matchType ~= 'spar' and matchType ~= 'cw' and matchType ~= 'duel' then
        return false, 'Invalid match type. Use: spar, cw or duel'
    end

    if matchType == 'duel' then
        presetName = 'duel'
    else
        presetName = presetName or 'tactics-league'
    end
    local preset = MatchPresets[presetName]
    if not preset then return false, ('Preset "%s" not found'):format(presetName) end

    local leagues = {}
    local leagueResults = {}

    if preset.isSingleMap then
        -- Single map mode (battleground/duel)
        local mapName = preset.Maps[1]

        -- For duels, allow per-world map override
        if preset.isDuel and MatchManager.DuelMaps[worldID] then
            mapName = MatchManager.DuelMaps[worldID]
        end

        local config = Configs.MapsByName[mapName:lower()]
        if not config then
            -- Generate enough map entries for the road-to value
            local roadTo = preset.roadTo or 1
            local maxRounds = (roadTo - 1) * 2 + 1
            local mapList = {}
            for i = 1, maxRounds do
                table.insert(mapList, mapName)
            end
            table.insert(leagues, {
                name = mapName,
                maps = mapList,
                roadTo = roadTo,
            })
        else
            table.insert(leagues, {
                name = config.name,
                maps = config.maps,
                roadTo = config.roadTo or preset.roadTo or 1,
            })
        end
        table.insert(leagueResults, {
            leagueName = leagues[1].name,
            scoreA = 0,
            scoreB = 0,
            winner = nil,
            rounds = {},
        })
    else
        for i, leagueName in ipairs(preset.Maps) do
            local config = Configs.MapsByName[leagueName:lower()]
            if not config then return false, ('League config "%s" not found'):format(leagueName) end
            table.insert(leagues, {
                name = config.name,
                maps = config.maps,
                roadTo = config.roadTo or 6,
            })
            table.insert(leagueResults, {
                leagueName = config.name,
                scoreA = 0,
                scoreB = 0,
                winner = nil,
                rounds = {},
            })
        end
    end

    local eloData = nil
    local dbMatchId = nil

    if db then
        -- Prepare gangs data (same format as clanwars)
        local gangsData = {
            { gang = teamNameA, kills = 0, deaths = 0, position = 0 },
            { gang = teamNameB, kills = 0, deaths = 0, position = 0 },
        }

        -- Prepare teams data
        local teamsData = {
            { name = teamNameA, kills = 0, deaths = 0 },
            { name = teamNameB, kills = 0, deaths = 0 },
        }

        -- Prepare ELO data for CW matches
        local eloDataForDB = nil
        if matchType == 'cw' then
            local eloA = MatchManager.getClanELO(teamNameA)
            local eloB = MatchManager.getClanELO(teamNameB)
            eloData = {
                eloA = eloA,
                eloB = eloB,
            }
            eloDataForDB = toJSON({
                { gang = teamNameA, initial_rating = eloA },
                { gang = teamNameB, initial_rating = eloB },
            })
        end

        db:exec([[
            INSERT INTO fate_matches
            (match_type, gangs, teams_data, preset, map_name, dimension, elo_data)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ]],
            matchType,
            toJSON(gangsData),
            toJSON(teamsData),
            presetName,
            leagues[1] and leagues[1].name or 'N/A',
            worldID,
            eloDataForDB
        )

        local idResult = db:query('SELECT LAST_INSERT_ID() as id'):poll(-1)
        if idResult and idResult[1] then
            dbMatchId = idResult[1].id
        end
    end

    self.Match = {
        active = true,
        status = 'created',
        type = matchType,
        preset = presetName,
        teamNameA = teamNameA,
        teamNameB = teamNameB,
        leagues = leagues,
        leagueResults = leagueResults,
        currentLeagueIndex = 1,
        currentMapIndex = 1,
        leagueScoreA = 0,
        leagueScoreB = 0,
        teamAPauses = 0,
        teamBPauses = 0,
        startedAt = getRealTime(),
        lastRoundDraw = false,
        eloData = eloData,
        dbMatchId = dbMatchId,
        endedNaturally = false,
    }

    Worlds.setTeamName(worldID, 1, teamNameA, controller)
    Worlds.setTeamName(worldID, 2, teamNameB, controller)

    for _, team in pairs(self.Teams) do
        team.Score = 0
    end

    self.Settings.automatic_team_swap = true
    self.Settings.cycle = false

    MatchManager.Logs[worldID] = {
        matchType = matchType,
        teamNameA = teamNameA,
        teamNameB = teamNameB,
        preset = presetName,
        startedAt = getRealTime(),
        endedAt = nil,
        leagues = {},
        pauses = {},
        events = {},
    }

    MatchManager.addLog(worldID, 'match_created', {
        type = matchType,
        teamA = teamNameA,
        teamB = teamNameB,
        preset = presetName,
        admin = controller and isElement(controller) and controller.name or 'System',
    })

    local currentLeague = leagues[1]
    local maps = currentLeague.maps
    self.Maps = deepCopy(maps)
    self.MapManager.CurrentRound = 1

    local weaponConfig = Configs.WeaponsByName[preset.Weapons:lower()]
    if weaponConfig then
        self.Weapons = deepCopy(weaponConfig.Weapons)
    end

    Worlds.broadcastMessage(worldID, ('=== MATCH: %s vs %s ==='):format(teamNameA, teamNameB), {255, 200, 0})
    Worlds.broadcastMessage(worldID, ('Type: %s | Preset: %s'):format(matchType:upper(), presetName), {200, 200, 200})

    if matchType == 'cw' and eloData then
        Worlds.broadcastMessage(worldID, ('ELO: %s [%d] vs %s [%d]'):format(teamNameA, eloData.eloA, teamNameB, eloData.eloB), {200, 200, 200})
    end

    if preset.isSingleMap then
        Worlds.broadcastMessage(worldID, ('Map: %s | Road to %d'):format(currentLeague.name, currentLeague.roadTo), {200, 200, 200})
    else
        Worlds.broadcastMessage(worldID, ('League 1: %s | Road to %d'):format(currentLeague.name, currentLeague.roadTo), {200, 200, 200})
    end

    Worlds.broadcastMessage(worldID, 'Use /round to start the first round', {100, 255, 100})

    -- CW: auto-assign players to their clan's team, others to referee
    if matchType == 'cw' then
        for _, pSelf in ipairs(Worlds.getPlayers(worldID)) do
            if pSelf.Element and isElement(pSelf.Element) then
                local playerClan = MatchManager.getPlayerClan(pSelf.Element)
                local targetTeamID = 0 -- referee by default
                if playerClan then
                    if playerClan:lower() == teamNameA:lower() then
                        targetTeamID = 1
                    elseif playerClan:lower() == teamNameB:lower() then
                        targetTeamID = 2
                    end
                end
                local currentTeamID = pSelf.world.data and pSelf.world.data.team and pSelf.world.data.team.id
                if currentTeamID ~= targetTeamID then
                    Worlds.setPlayerTeam(worldID, pSelf.Element, targetTeamID, false)
                end
            end
        end
    end

    -- Apply roundtimes from preset to ModeRoundTimes
    if preset.roundtimes then
        for modeName, seconds in pairs(preset.roundtimes) do
            self.ModeRoundTimes[modeName:lower()] = seconds * 1000
        end
    end

    Worlds.updateWorld(worldID)
    return true, ('Match created: %s vs %s'):format(teamNameA, teamNameB)
end

function MatchManager.startMatch(worldID, controller)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false, 'No active match' end
    if self.Match.status ~= 'created' then return false, 'Match already started' end
    if not Worlds.hasPermission(worldID, controller) then return false, 'No permission' end

    self.Match.status = 'playing'

    MatchManager.addLog(worldID, 'match_started', {
        admin = controller and isElement(controller) and controller.name or 'System',
    })

    return true, 'Match started. Use /round to begin the first round'
end

function MatchManager.startNextRound(worldID, controller)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false, 'No active match' end

    local match = self.Match
    local leagueIndex = match.currentLeagueIndex
    local league = match.leagues[leagueIndex]
    if not league then return false, 'League not found' end

    local mapIndex = match.currentMapIndex
    local mapName = league.maps[mapIndex]
    if not mapName then return false, 'No more maps in this league' end

    local map = MapManager.getMapFromShortName('arena', mapName) or MapManager.getMapFromResourceName(mapName)
    if not map then return false, ('Map "%s" not found'):format(mapName) end

    local result = self.Match.leagueResults[leagueIndex]
    Worlds.broadcastMessage(worldID, ('--- %s | Round %d | %s %d - %d %s ---'):format(
        league.name, mapIndex, match.teamNameA, result.scoreA, result.scoreB, match.teamNameB
    ), {255, 200, 0})

    return Worlds.startMap(worldID, map.name, controller)
end

function MatchManager.canPlayerPlayInCW(worldID, player)
    if not worldID or not Worlds.Instances[worldID] then return true end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return true end
    if self.Match.type ~= 'cw' then return true end

    local pSelf = PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world.data or not pSelf.world.data.team then return false, 'Not in a team' end

    local teamID = pSelf.world.data.team.id
    local team = Worlds.getTeam(worldID, teamID)
    if not team then return false, 'Team not found' end

    -- Referees can always play
    if team.isReferee then return true end

    local match = self.Match
    local playerClan = MatchManager.getPlayerClan(player)

    if not playerClan then
        return false, 'You must be in a clan to play in a CW'
    end

    -- Check if player's clan matches their assigned team (use team.Name, not Side, because sides swap between rounds)
    local requiredClan = team.Name
    if playerClan:lower() ~= requiredClan:lower() then
        return false, ('You must be in clan "%s" to play on this team'):format(requiredClan)
    end

    return true
end

function MatchManager.onRoundEnd(worldID, args)
    if not worldID or not Worlds.Instances[worldID] then return end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return end
    if self.Match.status ~= 'playing' then return end

    local match = self.Match
    local leagueIndex = match.currentLeagueIndex
    local result = match.leagueResults[leagueIndex]
    local league = match.leagues[leagueIndex]

    local roundLog = {
        mapIndex = match.currentMapIndex,
        mapName = league.maps[match.currentMapIndex],
        winner = args.winner,
        playerStats = args.playerStats,
        duration = args.roundDuration,
    }
    table.insert(result.rounds, roundLog)

    MatchManager.addLog(worldID, 'round_end', {
        league = league.name,
        leagueIndex = leagueIndex,
        mapIndex = match.currentMapIndex,
        mapName = league.maps[match.currentMapIndex],
        winner = args.winner,
        scoreA = result.scoreA,
        scoreB = result.scoreB,
        playerStats = args.playerStats,
    })

    if args.winner == 'draw' or not args.winner then
        match.lastRoundDraw = true
        self.Settings.automatic_team_swap = false
        Worlds.broadcastMessage(worldID, 'DRAW! Same map will be replayed with same conditions.', {255, 255, 0})
        return
    end

    match.lastRoundDraw = false
    self.Settings.automatic_team_swap = true

    local winnerTeam = Worlds.getTeam(worldID, args.winner)
    if winnerTeam then
        local winnerTeamName = winnerTeam.Name
        if winnerTeamName == match.teamNameA then
            result.scoreA = result.scoreA + 1
        elseif winnerTeamName == match.teamNameB then
            result.scoreB = result.scoreB + 1
        end
    end

    Worlds.broadcastMessage(worldID, ('Score: %s %d - %d %s'):format(
        match.teamNameA, result.scoreA, result.scoreB, match.teamNameB
    ), {255, 255, 255})

    if result.scoreA >= league.roadTo then
        result.winner = match.teamNameA
        match.leagueScoreA = match.leagueScoreA + 1
        MatchManager.onLeagueEnd(worldID, match.teamNameA, league.name)
        return
    elseif result.scoreB >= league.roadTo then
        result.winner = match.teamNameB
        match.leagueScoreB = match.leagueScoreB + 1
        MatchManager.onLeagueEnd(worldID, match.teamNameB, league.name)
        return
    end

    match.currentMapIndex = match.currentMapIndex + 1
end

function MatchManager.onLeagueEnd(worldID, winnerName, leagueName)
    if not worldID or not Worlds.Instances[worldID] then return end
    local self = Worlds.Instances[worldID]
    local match = self.Match

    Worlds.broadcastMessage(worldID, ('=== %s won league %s! ==='):format(winnerName, leagueName), {0, 255, 100})
    Worlds.broadcastMessage(worldID, ('League Score: %s %d - %d %s'):format(
        match.teamNameA, match.leagueScoreA, match.leagueScoreB, match.teamNameB
    ), {255, 200, 0})

    MatchManager.addLog(worldID, 'league_end', {
        league = leagueName,
        winner = winnerName,
        leagueScoreA = match.leagueScoreA,
        leagueScoreB = match.leagueScoreB,
    })

    local neededToWin = math.ceil(#match.leagues / 2)

    if match.leagueScoreA >= neededToWin then
        MatchManager.onMatchEnd(worldID, match.teamNameA, true)
        return
    elseif match.leagueScoreB >= neededToWin then
        MatchManager.onMatchEnd(worldID, match.teamNameB, true)
        return
    end

    match.currentLeagueIndex = match.currentLeagueIndex + 1
    match.currentMapIndex = 1

    local nextLeague = match.leagues[match.currentLeagueIndex]
    if not nextLeague then
        MatchManager.onMatchEnd(worldID, match.leagueScoreA > match.leagueScoreB and match.teamNameA or match.teamNameB, true)
        return
    end

    self.Maps = deepCopy(nextLeague.maps)
    self.MapManager.CurrentRound = 1

    for _, team in pairs(self.Teams) do
        team.Score = 0
    end

    match.leagueResults[match.currentLeagueIndex].scoreA = 0
    match.leagueResults[match.currentLeagueIndex].scoreB = 0

    Worlds.broadcastMessage(worldID, ('Next League: %s | Road to %d'):format(nextLeague.name, nextLeague.roadTo), {200, 200, 200})
    Worlds.broadcastMessage(worldID, 'Use /round to start the next league', {100, 255, 100})

    Worlds.updateWorld(worldID)
end

function MatchManager.onMatchEnd(worldID, winnerName, natural)
    if not worldID or not Worlds.Instances[worldID] then return end
    local self = Worlds.Instances[worldID]
    local match = self.Match

    match.status = 'finished'
    match.active = false
    match.winner = winnerName
    match.endedAt = getRealTime()
    match.endedNaturally = natural == true

    Worlds.broadcastMessage(worldID, '========================================', {255, 200, 0})
    Worlds.broadcastMessage(worldID, ('  %s WINS THE MATCH!'):format(winnerName), {0, 255, 0})
    Worlds.broadcastMessage(worldID, ('  Final: %s %d - %d %s'):format(
        match.teamNameA, match.leagueScoreA, match.leagueScoreB, match.teamNameB
    ), {255, 255, 255})
    Worlds.broadcastMessage(worldID, '========================================', {255, 200, 0})

    MatchManager.addLog(worldID, 'match_end', {
        winner = winnerName,
        leagueScoreA = match.leagueScoreA,
        leagueScoreB = match.leagueScoreB,
        natural = natural,
    })

    -- Calculate and apply ELO only if CW and ended naturally
    if match.type == 'cw' and match.endedNaturally then
        MatchManager.calculateELO(worldID)
    elseif match.type == 'cw' and not match.endedNaturally then
        Worlds.broadcastMessage(worldID, 'ELO was NOT awarded (match was ended manually)', {255, 100, 0})
    end

    -- Save match data to DB
    MatchManager.saveMatchToDB(worldID)

    -- Build aggregated player stats for match summary
    local matchPlayerStats = {}
    for _, pSelf in ipairs(Worlds.getPlayers(worldID)) do
        if pSelf.world.data and pSelf.world.data.team and pSelf.world.data.stats then
            local team = Worlds.getTeam(worldID, pSelf.world.data.team.id)
            if team and not team.isReferee then
                table.insert(matchPlayerStats, {
                    name = pSelf.Element and isElement(pSelf.Element) and pSelf.Element.name or 'Unknown',
                    kills = pSelf.world.data.stats.kills or 0,
                    deaths = pSelf.world.data.stats.deaths or 0,
                    damage = pSelf.world.data.stats.damage or 0,
                    health = 0,
                    team = { id = pSelf.world.data.team.id },
                })
            end
        end
    end

    -- Determine winner team ID
    local winnerTeamID = nil
    for _, team in pairs(self.Teams) do
        if team.Name == winnerName then
            winnerTeamID = _ 
            break
        end
    end

    -- Send match summary to clients
    local wintext
    local preset = MatchPresets[match.preset]
    if preset and preset.isDuel then
        -- Duel: show round wins (from the single league result)
        local result = match.leagueResults[1]
        wintext = ('%s WON THE MATCH! (%d - %d)'):format(winnerName, result.scoreA, result.scoreB)
    elseif preset and preset.isSingleMap and not preset.isDuel then
        -- Battleground: just the winner
        wintext = ('%s WON THE MATCH!'):format(winnerName)
    else
        -- Spar/CW: league scores
        wintext = ('%s WON THE MATCH! (%d - %d)'):format(winnerName, match.leagueScoreA, match.leagueScoreB)
    end

    local matchSummaryData = {
        winnerName = winnerName,
        winner = winnerTeamID or 'draw',
        wintext = wintext,
        playerStats = matchPlayerStats,
        teamNameA = match.teamNameA,
        teamNameB = match.teamNameB,
        leagueScoreA = match.leagueScoreA,
        leagueScoreB = match.leagueScoreB,
    }
    Worlds.triggerWorldEvent("onWorldMatchEnd", worldID, matchSummaryData)

    if MatchManager.Logs[worldID] then
        MatchManager.Logs[worldID].endedAt = getRealTime()
        MatchManager.Logs[worldID].winner = winnerName
        MatchManager.Logs[worldID].leagueScoreA = match.leagueScoreA
        MatchManager.Logs[worldID].leagueScoreB = match.leagueScoreB
        MatchManager.Logs[worldID].leagues = deepCopy(match.leagueResults)
        MatchManager.saveLogs(worldID)
    end

    self.Settings.automatic_team_swap = true

    -- Reset all player stats after match ends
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
    -- Reset team scores
    for _, team in pairs(self.Teams) do
        team.Score = 0
    end
    -- Clear disconnected player data
    self.DisconnectedPlayers = {}

    Worlds.updateWorld(worldID)
end

function MatchManager.calculateELO(worldID)
    if not worldID or not Worlds.Instances[worldID] then return end
    local self = Worlds.Instances[worldID]
    local match = self.Match
    if not match or match.type ~= 'cw' then return end
    if not match.eloData then return end
    if not db then return end

    local winnerName = match.winner
    local loserName = winnerName == match.teamNameA and match.teamNameB or match.teamNameA

    -- Gather kill/death stats per team
    local gangStats = {}
    gangStats[match.teamNameA] = { kills = 0, deaths = 0 }
    gangStats[match.teamNameB] = { kills = 0, deaths = 0 }

    for _, pSelf in ipairs(Worlds.getPlayers(worldID)) do
        if pSelf.world.data and pSelf.world.data.team and pSelf.world.data.stats then
            local teamID = pSelf.world.data.team.id
            local team = Worlds.getTeam(worldID, teamID)
            if team and not team.isReferee then
                local kills = pSelf.world.data.stats.kills or 0
                local deaths = pSelf.world.data.stats.deaths or 0
                -- Use team.Name to attribute stats (not team.Side, which changes on swap)
                if team.Name == match.teamNameA then
                    gangStats[match.teamNameA].kills = gangStats[match.teamNameA].kills + kills
                    gangStats[match.teamNameA].deaths = gangStats[match.teamNameA].deaths + deaths
                elseif team.Name == match.teamNameB then
                    gangStats[match.teamNameB].kills = gangStats[match.teamNameB].kills + kills
                    gangStats[match.teamNameB].deaths = gangStats[match.teamNameB].deaths + deaths
                end
            end
        end
    end

    -- Assign positions (1 = winner, 2 = loser)
    gangStats[winnerName].position = 1
    gangStats[loserName].position = 2

    local eloA = match.eloData.eloA
    local eloB = match.eloData.eloB

    -- ELO formula: Winner: +10 base + 1 per kill, Loser: -20 base + 1 per kill
    local eloChanges = {}

    for _, gangName in ipairs({ match.teamNameA, match.teamNameB }) do
        local currentRating = gangName == match.teamNameA and eloA or eloB
        local kills = gangStats[gangName].kills
        local eloChange = 0

        if gangName == winnerName then
            eloChange = 10 + kills
        else
            eloChange = -20 + kills
        end

        local newRating = currentRating + eloChange

        eloChanges[gangName] = {
            oldRating = currentRating,
            change = eloChange,
            newRating = newRating,
            position = gangStats[gangName].position,
            kills = kills,
        }

        -- Update ELO in gangsystem DB
        pcall(function()
            exports.gangsystem:SetGangRespect(gangName, newRating)
        end)
    end

    -- Store in match data for saveMatchToDB
    match.eloChanges = eloChanges
    match.gangStats = gangStats

    -- Broadcast ELO changes
    Worlds.broadcastMessage(worldID, '=== ELO UPDATE ===', {255, 215, 0})

    local sorted = {}
    for gangName, change in pairs(eloChanges) do
        table.insert(sorted, { gang = gangName, data = change })
    end
    table.sort(sorted, function(a, b) return a.data.position < b.data.position end)

    for _, entry in ipairs(sorted) do
        local gangName = entry.gang
        local change = entry.data
        local sign = change.change >= 0 and '+' or ''
        local color = change.change >= 0 and {70, 219, 2} or {255, 100, 100}
        Worlds.broadcastMessage(worldID, ('[#%d] %s: %d %s%d -> %d (Kills: %d)'):format(
            change.position, gangName, change.oldRating, sign, change.change, change.newRating, change.kills
        ), color)
    end

    Worlds.broadcastMessage(worldID, '==================', {255, 215, 0})

    MatchManager.addLog(worldID, 'elo_update', {
        changes = eloChanges,
    })
end

function MatchManager.saveMatchToDB(worldID)
    if not db then return end
    if not worldID or not Worlds.Instances[worldID] then return end
    local self = Worlds.Instances[worldID]
    local match = self.Match
    if not match then return end
    if not match.dbMatchId then return end

    -- Build gangs data (same format as clanwars: gang, kills, deaths, position)
    local gangsData = {}
    local gangStats = match.gangStats or {}

    local statsA = gangStats[match.teamNameA] or { kills = 0, deaths = 0, position = 0 }
    local statsB = gangStats[match.teamNameB] or { kills = 0, deaths = 0, position = 0 }

    -- If no gangStats yet (e.g. force-ended), compute positions from league score
    if not match.gangStats then
        if match.winner == match.teamNameA then
            statsA.position = 1
            statsB.position = 2
        elseif match.winner == match.teamNameB then
            statsA.position = 2
            statsB.position = 1
        end
    end

    table.insert(gangsData, {
        gang = match.teamNameA,
        kills = statsA.kills or 0,
        deaths = statsA.deaths or 0,
        position = statsA.position or 0,
    })
    table.insert(gangsData, {
        gang = match.teamNameB,
        kills = statsB.kills or 0,
        deaths = statsB.deaths or 0,
        position = statsB.position or 0,
    })

    -- Build teams data
    local teamsData = {
        { name = match.teamNameA, kills = statsA.kills or 0, deaths = statsA.deaths or 0 },
        { name = match.teamNameB, kills = statsB.kills or 0, deaths = statsB.deaths or 0 },
    }

    -- Build final ELO data (same format as clanwars)
    local finalEloData = nil
    if match.type == 'cw' and match.eloData and match.eloChanges then
        local eloArray = {}
        for _, gangName in ipairs({ match.teamNameA, match.teamNameB }) do
            local change = match.eloChanges[gangName]
            local initialRating = gangName == match.teamNameA and match.eloData.eloA or match.eloData.eloB
            table.insert(eloArray, {
                gang = gangName,
                initial_rating = initialRating,
                final_rating = change and change.newRating or initialRating,
                change = change and change.change or 0,
                kills = change and change.kills or 0,
                position = change and change.position or 0,
            })
        end
        finalEloData = toJSON(eloArray)
    end

    local duration = 0
    if match.startedAt then
        local now = os.time()
        local startTime = os.time({
            year = match.startedAt.year + 1900,
            month = match.startedAt.month + 1,
            day = match.startedAt.monthday,
            hour = match.startedAt.hour,
            min = match.startedAt.minute,
            sec = match.startedAt.second,
        })
        duration = now - startTime
    end

    local matchData = toJSON({
        leagues = match.leagueResults,
        preset = match.preset,
        leagueScoreA = match.leagueScoreA,
        leagueScoreB = match.leagueScoreB,
    })

    if finalEloData then
        db:exec([[
            UPDATE fate_matches
            SET gangs = ?, teams_data = ?, winner_gang = ?, end_date = NOW(),
                duration = ?, elo_data = ?, ended_naturally = ?, match_data = ?
            WHERE id = ?
        ]],
            toJSON(gangsData),
            toJSON(teamsData),
            match.winner or 'N/A',
            duration,
            finalEloData,
            match.endedNaturally and 1 or 0,
            matchData,
            match.dbMatchId
        )
    else
        db:exec([[
            UPDATE fate_matches
            SET gangs = ?, teams_data = ?, winner_gang = ?, end_date = NOW(),
                duration = ?, ended_naturally = ?, match_data = ?
            WHERE id = ?
        ]],
            toJSON(gangsData),
            toJSON(teamsData),
            match.winner or 'N/A',
            duration,
            match.endedNaturally and 1 or 0,
            matchData,
            match.dbMatchId
        )
    end

    -- Save player stats (using gang instead of team, matching clanwars format)
    for _, pSelf in ipairs(Worlds.getPlayers(worldID)) do
        if pSelf.world.data and pSelf.world.data.team and pSelf.world.data.stats then
            local team = Worlds.getTeam(worldID, pSelf.world.data.team.id)
            if team and not team.isReferee then
                local accountName = 'unknown'
                pcall(function()
                    local acc = exports.accounts:getPlayerAccountInfo(pSelf.Element)
                    if acc and acc.username then accountName = acc.username end
                end)

                local playerGang = MatchManager.getPlayerClan(pSelf.Element) or team.Name

                db:exec([[
                    INSERT INTO fate_match_players (match_id, account_name, gang, kills, deaths, damage)
                    VALUES (?, ?, ?, ?, ?, ?)
                ]],
                    match.dbMatchId,
                    accountName,
                    playerGang,
                    pSelf.world.data.stats.kills or 0,
                    pSelf.world.data.stats.deaths or 0,
                    pSelf.world.data.stats.damage or 0
                )
            end
        end
    end

    -- Save logs to DB
    if MatchManager.Logs[worldID] then
        for _, event in ipairs(MatchManager.Logs[worldID].events) do
            db:exec([[
                INSERT INTO fate_match_logs (match_id, timestamp, action, action_text)
                VALUES (?, ?, ?, ?)
            ]],
                match.dbMatchId,
                event.time and event.time.timestamp or 0,
                event.type or 'unknown',
                toJSON(event.data or {})
            )
        end
    end
end

function MatchManager.endMatch(worldID, controller)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false, 'No active match' end
    if not Worlds.hasPermission(worldID, controller) then return false, 'No permission' end

    local match = self.Match

    MatchManager.addLog(worldID, 'match_force_end', {
        admin = controller and isElement(controller) and controller.name or 'System',
        leagueScoreA = match.leagueScoreA,
        leagueScoreB = match.leagueScoreB,
    })

    match.active = false
    match.status = 'cancelled'
    match.endedAt = getRealTime()
    match.endedNaturally = false

    -- Save to DB without ELO
    MatchManager.saveMatchToDB(worldID)

    if MatchManager.Logs[worldID] then
        MatchManager.Logs[worldID].endedAt = getRealTime()
        MatchManager.Logs[worldID].cancelled = true
        MatchManager.Logs[worldID].leagues = deepCopy(match.leagueResults)
        MatchManager.saveLogs(worldID)
    end

    self.Settings.automatic_team_swap = true

    local roundState = self.MapManager.RoundState
    if roundState == 'started' or roundState == 'startingMap' or roundState == 'countdown' or roundState == 'timesup' then
        Worlds.endRound(worldID, { force = true, no_effect = true }, controller)
    end

    Worlds.broadcastMessage(worldID, 'Match has been ended by admin. No ELO awarded.', {255, 100, 0})
    Worlds.updateWorld(worldID)
    return true, 'Match ended'
end

function MatchManager.pauseMatch(worldID, controller, teamData)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false, 'No active match' end

    local match = self.Match

    -- Toggle: if already paused, unpause
    if self.isPaused then
        return MatchManager.unpauseMatch(worldID, controller)
    end

    local pSelf = PlayersManager.getPlayerFromElement(controller)
    if not pSelf or not pSelf.world.data or not pSelf.world.data.team then return false, 'Player not in team' end

    local teamID = pSelf.world.data.team.id
    local team = Worlds.getTeam(worldID, teamID)
    if not team then return false, 'Team not found' end

    if team.isReferee then return false, 'Referees cannot pause' end

    -- Count pause for the team using team.Name
    if team.Name == match.teamNameA then
        if match.teamAPauses >= MatchManager.MAX_PAUSES_PER_TEAM then
            return false, ('No pauses remaining for %s'):format(match.teamNameA)
        end
        match.teamAPauses = match.teamAPauses + 1
    elseif team.Name == match.teamNameB then
        if match.teamBPauses >= MatchManager.MAX_PAUSES_PER_TEAM then
            return false, ('No pauses remaining for %s'):format(match.teamNameB)
        end
        match.teamBPauses = match.teamBPauses + 1
    else
        return false, 'Team not part of this match'
    end

    MatchManager.addLog(worldID, 'pause', {
        player = controller and isElement(controller) and controller.name or 'Unknown',
        team = team.Name,
    })

    Worlds.togglePause(worldID, true, controller)
    local adminName = controller and isElement(controller) and controller.name or 'System'
    Worlds.broadcastMessage(worldID, ('Admin "%s" paused the round'):format(adminName), {255, 200, 0})

    return true
end

function MatchManager.unpauseMatch(worldID, controller)
    if not worldID or not Worlds.Instances[worldID] then return false, 'World not found' end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false, 'No active match' end
    if not self.isPaused then return false, 'Not paused' end
    if not Worlds.hasPermission(worldID, controller) then return false, 'No permission' end

    MatchManager.addLog(worldID, 'unpause', {
        player = controller and isElement(controller) and controller.name or 'Unknown',
    })

    Worlds.togglePause(worldID, false, controller)
    local adminName = controller and isElement(controller) and controller.name or 'System'
    Worlds.broadcastMessage(worldID, ('Admin "%s" unpaused the round'):format(adminName), {100, 255, 100})

    return true
end

function MatchManager.addLog(worldID, eventType, data)
    if not MatchManager.Logs[worldID] then return end
    local entry = {
        type = eventType,
        time = getRealTime(),
        tick = getTickCount(),
        data = data,
    }
    table.insert(MatchManager.Logs[worldID].events, entry)
end

function MatchManager.saveLogs(worldID)
    if not MatchManager.Logs[worldID] then return end
    local log = MatchManager.Logs[worldID]
    local time = log.startedAt
    local filename = ('logs/match_%s_vs_%s_%04d%02d%02d_%02d%02d.json'):format(
        log.teamNameA, log.teamNameB,
        time.year + 1900, time.month + 1, time.monthday,
        time.hour, time.minute
    )

    local jsonStr = toJSON(log)
    local file = fileCreate(filename)
    if file then
        fileWrite(file, jsonStr)
        fileClose(file)
    end
end

function MatchManager.getClanByName(name)
    if not name or not db then return nil end
    local ok, result = pcall(function()
        return db:query('SELECT * FROM Gangs WHERE name = ?', name):poll(-1)
    end)
    if ok and result and result[1] then
        return {
            name = result[1].name,
            tag = result[1].tag or '',
            elo = tonumber(result[1].respect) or 1000,
            wins = 0,
            losses = 0,
            draws = 0,
        }
    end
    return nil
end

function MatchManager.createClan(name, tag)
    return false, 'Use /gang create to create clans'
end

function MatchManager.shouldRepeatMap(worldID)
    if not worldID or not Worlds.Instances[worldID] then return false end
    local self = Worlds.Instances[worldID]
    if not self.Match or not self.Match.active then return false end
    return self.Match.lastRoundDraw == true
end
