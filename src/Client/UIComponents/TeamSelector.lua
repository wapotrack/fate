TeamSelector = {
    isActive = false,
    CurrentTeam = 1,
    CurrentSkin = 1,
    Ped = false,
    isSub = false,
    selectedOption = 1,
    Settings = {
        Views = {
            {
                camera   = {-2430.39453125, 1552.3602294922, 32.61009979248, -2431.3625488281, 1552.6066894531, 32.56275177002, 0, 70},
                position = {-2433.4765625, 1553.1448974609, 31.859375, 255.81649780273, 0, 83}
            },
            {
                camera   = {-2668.8706054688, 1663.03125, 67.959999084473, -2667.9594726562, 1662.6317138672, 67.8583984375, 0, 70},
                position = {-2665.6823730469, 1661.6331787109, 67.004425048828, 64.36279296875, 0, 83}
            },
            {
                camera   = {-2633.4252929688, 1413.4565429688, 25.377899169922, -2632.9597167969, 1414.3415527344, 25.374406814575, 0, 70},
                position = {-2631.7956542969, 1416.5538330078, 24.765625, 152.14636230469, 0, 83}
            }
        }
    }
}

local UI = {
    panel = {
        width = 500 * scale,
        height = screen.y,
        x = 0,
        y = 0,
        bgColor = tocolor(12, 12, 12, 230)
    },
    title = {
        text = 'Team selector',
        font = fonts.get('futura', 30 * scale),
        color = COLORS.text,
        y = 20 * scale
    },
    divider = {
        y = 70 * scale,
        color = tocolor(255, 255, 255, 40)
    },
    option = {
        height = 60 * scale,
        normalColor = tocolor(0, 0, 0, 0),
        hoverColor = tocolor(200, 200, 200, 40),
        selectedColor = tocolor(200, 200, 200, 40),
        font = fonts.get('futura', 24 * scale),
        textColor = COLORS.text
    }
}

local worldData = nil
local teams = {}
local skinOptions = {}

function TeamSelector.drawPanel()
    if not TeamSelector.isActive then return end
    dxDrawRectangle(UI.panel.x, UI.panel.y, UI.panel.width, UI.panel.height, UI.panel.bgColor)

    local titleX = UI.panel.x + UI.panel.width / 2
    dxDrawText(UI.title.text, titleX, UI.title.y, titleX, UI.title.y, UI.title.color, 1, UI.title.font, 'center', 'top')


    dxDrawRectangle(UI.panel.x + 15 * scale, UI.divider.y, UI.panel.width - 30 * scale, 1, UI.divider.color)

    local bottomY = screen.y - 300 * scale
    local optionY = bottomY

    TeamSelector.drawOption('Credits', 1, optionY)
    optionY = optionY + UI.option.height + 10 * scale

    local skinText = TeamSelector.isSub and 'Sub' or 'Main'
    TeamSelector.drawSkinSelector(skinText, 2, optionY)
    optionY = optionY + UI.option.height + 10 * scale



    local teamText = 'Team ' .. TeamSelector.CurrentTeam
    if teams[TeamSelector.CurrentTeam] then
        teamText = teams[TeamSelector.CurrentTeam].Name
    end
    TeamSelector.drawTeamSelector(teamText, 3, optionY)
    optionY = optionY + UI.option.height + 10 * scale

    TeamSelector.drawOption('Join Game', 4, optionY)
end

function TeamSelector.drawOption(text, optionIndex, y)
    local isSelected = TeamSelector.selectedOption == optionIndex
    local bgColor = isSelected and UI.option.selectedColor or UI.option.normalColor

    dxDrawRectangle(UI.panel.x + 15 * scale, y, UI.panel.width - 30 * scale, UI.option.height, bgColor)

    local textX = UI.panel.x + UI.panel.width / 2
    local textY = y + UI.option.height / 2
    dxDrawText(text, textX, textY, textX, textY, UI.option.textColor, 1, UI.option.font, 'center', 'center')
end

function TeamSelector.drawSkinSelector(skinText, optionIndex, y)
    local isSelected = TeamSelector.selectedOption == optionIndex
    local bgColor = isSelected and UI.option.selectedColor or UI.option.normalColor

    dxDrawRectangle(UI.panel.x + 15 * scale, y, UI.panel.width - 30 * scale, UI.option.height, bgColor)

    local arrowSize = 30 * scale
    local leftArrowX = UI.panel.x + 50 * scale
    local arrowY = y + UI.option.height / 2 - arrowSize / 2
    dxDrawText('<', leftArrowX, arrowY, leftArrowX + arrowSize, arrowY + arrowSize, UI.option.textColor, 1, fonts.get('bold', 28 * scale), 'center', 'center')

    local textX = UI.panel.x + UI.panel.width / 2
    local textY = y + UI.option.height / 2
    dxDrawText(skinText, textX, textY, textX, textY, UI.option.textColor, 1, UI.option.font, 'center', 'center')

    local rightArrowX = UI.panel.x + UI.panel.width - 50 * scale - arrowSize
    dxDrawText('>', rightArrowX, arrowY, rightArrowX + arrowSize, arrowY + arrowSize, UI.option.textColor, 1, fonts.get('bold', 28 * scale), 'center', 'center')
end

function TeamSelector.drawTeamSelector(teamText, optionIndex, y)
    local isSelected = TeamSelector.selectedOption == optionIndex
    local bgColor = isSelected and UI.option.selectedColor or UI.option.normalColor

    dxDrawRectangle(UI.panel.x + 15 * scale, y, UI.panel.width - 30 * scale, UI.option.height, bgColor)

    local arrowSize = 30 * scale
    local leftArrowX = UI.panel.x + 50 * scale
    local arrowY = y + UI.option.height / 2 - arrowSize / 2
    dxDrawText('<', leftArrowX, arrowY, leftArrowX + arrowSize, arrowY + arrowSize, UI.option.textColor, 1, fonts.get('bold', 28 * scale), 'center', 'center')


    local user = getClientData();
    local world = getClientWorld();
    local teamColor = {255, 255, 255}

    if teams[TeamSelector.CurrentTeam] and teams[TeamSelector.CurrentTeam].isReferee then
        teamColor = teams[TeamSelector.CurrentTeam].Color
    else
        local colors = {
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or
            world.Teams[1].Color,
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or
            world.Teams[2].Color
        };
        teamColor = colors[TeamSelector.CurrentTeam] or {255, 255, 255}
    end

    local textX = UI.panel.x + UI.panel.width / 2
    local textY = y + UI.option.height / 2
    dxDrawText(teamText, textX, textY, textX, textY, tocolor(unpack(teamColor)), 1, UI.option.font, 'center', 'center')
    local rightArrowX = UI.panel.x + UI.panel.width - 50 * scale - arrowSize
    dxDrawText('>', rightArrowX, arrowY, rightArrowX + arrowSize, arrowY + arrowSize, UI.option.textColor, 1, fonts.get('bold', 28 * scale), 'center', 'center')
end

function TeamSelector.handleKey(key, press)
    if not press then return end
    if not TeamSelector.isActive then return end

    if key == 'arrow_u' or key == 'w' then
        TeamSelector.selectedOption = TeamSelector.selectedOption - 1
        if TeamSelector.selectedOption < 1 then
            TeamSelector.selectedOption = 4
        end

    elseif key == 'arrow_d' or key == 's' then
        TeamSelector.selectedOption = TeamSelector.selectedOption + 1
        if TeamSelector.selectedOption > 4 then
            TeamSelector.selectedOption = 1
        end

    elseif key == 'arrow_l' or key == 'a' then
        if TeamSelector.selectedOption == 2 then
            TeamSelector.isSub = not TeamSelector.isSub
        elseif TeamSelector.selectedOption == 3 then
            TeamSelector.changeTeam(-1)
        end

    elseif key == 'arrow_r' or key == 'd' then
        if TeamSelector.selectedOption == 2 then
            TeamSelector.isSub = not TeamSelector.isSub
        elseif TeamSelector.selectedOption == 3 then
            TeamSelector.changeTeam(1)
        end

    elseif key == 'enter' then
        if TeamSelector.selectedOption == 1 then
            print('[TeamSelector] Credits pressed')
        elseif TeamSelector.selectedOption == 4 then
            TeamSelector.joinGame()
        end
    end
end

function TeamSelector.changeTeam(direction)
    local validTeams = {1, 2, 0}
    local currentIndex = 1

    for i, teamID in ipairs(validTeams) do
        if teamID == TeamSelector.CurrentTeam then
            currentIndex = i
            break
        end
    end

    currentIndex = currentIndex + direction

    if currentIndex > #validTeams then
        currentIndex = 1
    elseif currentIndex < 1 then
        currentIndex = #validTeams
    end

    TeamSelector.CurrentTeam = validTeams[currentIndex]

    local viewIndex = TeamSelector.CurrentTeam == 0 and 1 or TeamSelector.CurrentTeam

    if viewIndex <= #TeamSelector.Settings.Views then
        local clientData = getClientData()
        local world = WorldManager.instances[clientData.world.id]

        if world then
            local models = {}
            for k, v in pairs(world.Teams) do
                models[k] = world.Settings.visual_teams_format == 'side' and v.Side and world.Sides[v.Side] and world.Sides[v.Side].Model or v.Model
            end

            if teams[TeamSelector.CurrentTeam] and teams[TeamSelector.CurrentTeam].isReferee then
                models[TeamSelector.CurrentTeam] = teams[TeamSelector.CurrentTeam].Model
            end

            if TeamSelector.Ped and models[viewIndex] then
                TeamSelector.Ped:setModel(models[viewIndex])
                local x, y, z, r = unpack(TeamSelector.Settings.Views[viewIndex].position)
                TeamSelector.Ped:setPosition(x, y, z)
                TeamSelector.Ped:setRotation(0, 0, r)
                setCameraMatrix(unpack(TeamSelector.Settings.Views[viewIndex].camera))
            end
        end
    end
end

function TeamSelector.joinGame()
    local skinIndex = TeamSelector.isSub and 'sub' or 'main'
    triggerServerEvent('Worlds>requestSetPlayerTeam', resourceRoot, TeamSelector.CurrentTeam, TeamSelector.isSub)
end


function TeamSelector.Init()
    local clientData = getClientData()
    local world = WorldManager.instances[clientData.world.id]

    if not world then return end

    TeamSelector.isActive = true

    teams = {}
    for k, v in pairs(world.Teams) do
        if( v.id == 0 ) then 
            teams[0] = v
        else 
            teams[k] = v
        end
    end

    local models = {
        world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Model or world.Teams[1].Model,
        world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Model or world.Teams[2].Model
    }

    TeamSelector.Ped = createPed(models[TeamSelector.CurrentTeam], unpack(TeamSelector.Settings.Views[TeamSelector.CurrentTeam].position))
    TeamSelector.Ped:setDimension(world.dimension or world.Dimension)
    setCameraMatrix(unpack(TeamSelector.Settings.Views[TeamSelector.CurrentTeam].camera))
    addEventHandler('onClientRender', root, TeamSelector.drawPanel)
    addEventHandler('onClientKey', root, TeamSelector.handleKey)

    hud.show(false)

    showCursor(false)
    toggleAllControls(false)
end

function TeamSelector.close()
    if not TeamSelector.isActive then return end

    TeamSelector.isActive = false

    if isElement(TeamSelector.Ped) then
        destroyElement(TeamSelector.Ped)
    end
    TeamSelector.Ped = false

    removeEventHandler('onClientRender', root, TeamSelector.drawPanel)
    removeEventHandler('onClientKey', root, TeamSelector.handleKey)

    toggleAllControls(true)

    TeamSelector.CurrentTeam = 1
    TeamSelector.selectedOption = 1
    TeamSelector.isSub = false
end

addEvent('Worlds>onPlayerTeamSelected', true)
addEventHandler('Worlds>onPlayerTeamSelected', root, function(success, error)
    if success then
        TeamSelector.close()
    else
        print('[TeamSelector] Error: ' .. tostring(error))
    end
end)

_G.TeamSelector = TeamSelector
