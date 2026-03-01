function Worlds.loadMapConfig(worldID, maps)
    if not worldID then return false, 'World id not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    if not maps then return false, 'Maps not provided' end

    local self = Worlds.Instances[worldID]
    if self.MapManager.RoundState == 'startingMap' then
        return false, 'You cant do this in this round state'
    end

    self.Maps = maps
    Worlds.updateWorld(worldID)
    return true, 'Maps loaded'
end

function Worlds.loadWeaponsConfig(worldID, weapons)
    if not worldID then return false, 'World id not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end
    if not weapons then return false, 'Weapons not provided' end

    Worlds.Instances[worldID].Weapons = weapons
    Worlds.updateWorld(worldID)
    return true, 'Weapons loaded'
end


function Worlds.spawnPlayerInDM(worldID, player, dmID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    local self = Worlds.Instances[worldID]
    local pSelf = PlayersManager.getPlayerFromElement(isElement(player) and player or type(player) == 'table' and player.Element)

    setElementFrozen(pSelf.Element, false)
    toggleAllControls(pSelf.Element, true)

    local data = pSelf.world.data
    setPedArmor(pSelf.Element, 100)

    if tonumber(dmID) then
        local room = Deathmatchs[dmID]
        if room then
            local position = room.positions[math.random(#room.positions)]
            spawnPlayer(pSelf.Element, position[1], position[2], position[3])

            if data and data.team and data.team.id then
                local dmTeam = Worlds.getTeam(worldID, data.team.id)
                local model = dmTeam and (self.Settings.visual_teams_format == 'side' and
                             self.Sides[dmTeam.Side].Model or
                             dmTeam.Model) or 4
                local color = dmTeam and (self.Settings.visual_teams_format == 'side' and
                             self.Sides[dmTeam.Side].Color or
                             dmTeam.Color) or {255, 255, 255}

                player:setModel(model or 4)
                player:setNametagColor(color[1], color[2], color[3], 255)
            end

            pSelf.Element:setDimension(self.Dimension)
            setCameraTarget(pSelf.Element, pSelf.Element)
            takeAllWeapons(pSelf.Element)

            local wTable = {}
            for k, w in pairs(room.weapons) do
                local weapon = WeaponsByName[w.edf]
                if weapon.id then
                    local name = weapon.name:gsub('^%l', string.upper)
                    table.insert(wTable, name)
                    giveWeapon(pSelf.Element, weapon.id, w.ammo)
                end
            end

            local str = ('You joined dm %s. (%s)'):format(dmID, table.concat(wTable, ' - '))
            chatAction(pSelf.Element, str)
        end
    end
end

function Worlds.spawnPlayerInLobby(worldID, player)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    local self = Worlds.Instances[worldID]
    local pSelf = PlayersManager.getPlayerFromElement(isElement(player) and player or type(player) == 'table' and player.Element)
    local position = Lobby.Positions[math.random(#Lobby.Positions)]

    if position and position[1] and tonumber(position[1]) then
        spawnPlayer(pSelf.Element, position[1], position[2], position[3])

        if self.Settings.freeForAll then
            local skinModel = pSelf.world.data and pSelf.world.data.freeroamSkin or 0
            if skinModel > 0 then
                pSelf.Element:setModel(skinModel)
            end
            setPlayerNametagColor(pSelf.Element, 255, 255, 255, 255)
        else
            local data = pSelf.world.data
            if data and data.team and data.team.id then
                local team = Worlds.getTeam(worldID, data.team.id)
                local model = team and (team.isReferee and team.Model or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Model or
                             team.Model) or 4
                local color = team and (team.isReferee and team.Color or self.Settings.visual_teams_format == 'side' and self.Sides[team.Side].Color or
                             team.Color) or {255, 255, 255}

                player:setModel(model or 4)
                player:setNametagColor(color[1], color[2], color[3], 255)
            end
        end

        pSelf.Element:setDimension(self.Dimension)
        takeAllWeapons(pSelf.Element)
        setCameraTarget(pSelf.Element, pSelf.Element)
    end
end


function Worlds.togglePause(worldID, pause, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    local self = Worlds.Instances[worldID]

    if self.MapManager.RoundState ~= 'started' then
        return false, 'Round not started'
    end

    self.isPaused = pause

    if self.isPaused then
        self.savedRoundTime = self.Timers['round']:getDetails()
        self.pauseStartTick = getTickCount()
        self.isUnpausing = false
        self.unpauseStartTick = nil
        killTimer(self.Timers['round'])

        Worlds.triggerWorldEvent("onWorldPauseStateChanged", worldID, true)
    else
        self.pauseStartTick = nil
        self.isUnpausing = true
        self.unpauseStartTick = getTickCount()
        if self.savedRoundTime and tonumber(self.savedRoundTime) then
            self.Timers['unpausing'] = setTimer(function(worldID)
                local self = Worlds.Instances[worldID]
                self.isUnpausing = false
                self.unpauseStartTick = nil

                -- Unfreeze all alive players after unpause countdown
                for _, v in pairs(Worlds.getPlayers(worldID)) do
                    if v.world.data and v.world.data.state == 'alive' then
                        setElementFrozen(v.Element, false)
                        toggleAllControls(v.Element, true)
                    end
                end

                Worlds.triggerWorldEvent("onWorldPauseStateChanged", worldID, false)

                self.Timers['round'] = setTimer(
                    function(worldID)
                        Worlds.onRoundTimesup(worldID)
                    end,
                    self.savedRoundTime,
                    1,
                    worldID
                )
                Worlds.updateWorld(worldID)

                -- Re-check round end conditions if a check was deferred during autopause
                if self.pendingRoundCheck then
                    self.pendingRoundCheck = nil
                    local map = self.MapManager.currentMap
                    if map then
                        local mode = ModesManager.getMode(map.mode)
                        if mode and mode.onCheckRound then
                            mode.onCheckRound(self)
                        end
                    end
                end
            end, 3000, 1, worldID)
        end
    end

    Worlds.updateWorld(worldID)
end

function Worlds.isPaused(worldID)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    return Worlds.Instances[worldID].isPaused
end

function Worlds.swapTeams(worldID, controller)
    if not worldID then return false, 'World ID not provided' end
    if not Worlds.Instances[worldID] then return false, 'World not found' end

    local self = Worlds.Instances[worldID]
    local teams = self.Teams

    for k, v in pairs(teams) do
        if not teams[k].isReferee then
            teams[k].Side = teams[k].Side == 1 and 2 or 1
        end
    end

    local map = self.MapManager.currentMap
    if not map then return false, 'Map not found' end

    local mode, err = ModesManager.getMode(map.mode)
    if not mode then return false, 'Mode not found' end

    mode.onTeamsSwapped(self, controller)
    Worlds.updateWorld(worldID)
    return true, 'Teams swapped'
end


function Worlds.setTeamName(worldID, teamID, name, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify teams'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    local team = Worlds.getTeam(worldID, teamID)
    if not team then
        return false, 'Team not found'
    end

    team.Name = name
    Worlds.updateWorld(worldID)
    return true, string.format('Team %d name set to "%s"', teamID, name)
end

function Worlds.setTeamColor(worldID, teamID, r, g, b, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify teams'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    local team = Worlds.getTeam(worldID, teamID)
    if not team then
        return false, 'Team not found'
    end

    team.Color = {tonumber(r) or 255, tonumber(g) or 255, tonumber(b) or 255}
    Worlds.updateWorld(worldID)
    return true, string.format('Team %d color updated', teamID)
end

function Worlds.setTeamModel(worldID, teamID, model, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify teams'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    local team = Worlds.getTeam(worldID, teamID)
    if not team then
        return false, 'Team not found'
    end

    team.Model = tonumber(model) or 0
    Worlds.updateWorld(worldID)
    return true, string.format('Team %d model set to %d', teamID, model)
end

function Worlds.setSideColor(worldID, sideID, r, g, b, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify sides'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    if not self.Sides[sideID] then
        return false, 'Side not found'
    end

    self.Sides[sideID].Color = {tonumber(r) or 255, tonumber(g) or 255, tonumber(b) or 255}
    Worlds.updateWorld(worldID)
    return true, string.format('Side %d color updated', sideID)
end

function Worlds.setSideModel(worldID, sideID, model, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify sides'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    if not self.Sides[sideID] then
        return false, 'Side not found'
    end

    self.Sides[sideID].Model = tonumber(model) or 0
    Worlds.updateWorld(worldID)
    return true, string.format('Side %d model set to %d', sideID, model)
end


function Worlds.setSetting(worldID, setting, value, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify settings'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    if self.Settings[setting] == nil then
        return false, 'Setting not found'
    end

    -- Convertir valores booleanos
    if value == 'true' then value = true
    elseif value == 'false' then value = false
    elseif tonumber(value) then value = tonumber(value)
    end

    self.Settings[setting] = value
    Worlds.updateWorld(worldID)
    return true, string.format('Setting "%s" set to %s', setting, tostring(value))
end

function Worlds.setPlayerHealth(worldID, health, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify health'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]
    self.Settings.player_health = tonumber(health) or 100
    Worlds.updateWorld(worldID)
    return true, string.format('Player health set to %d', health)
end

function Worlds.setPlayerArmor(worldID, armor, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify armor'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]
    self.Settings.player_armor = tonumber(armor) or 0
    Worlds.updateWorld(worldID)
    return true, string.format('Player armor set to %d', armor)
end

function Worlds.setVisualFormat(worldID, format, controller)
    if not Worlds.hasPermission(worldID, controller) then
        return false, 'You do not have permission to modify visual format'
    end
    if not worldID or not Worlds.Instances[worldID] then
        return false, 'World not found'
    end

    local self = Worlds.Instances[worldID]

    if format ~= 'default' and format ~= 'side' then
        return false, 'Invalid format (use: default or side)'
    end

    self.Settings.visual_teams_format = format
    Worlds.updateWorld(worldID)
    return true, string.format('Visual format set to "%s"', format)
end