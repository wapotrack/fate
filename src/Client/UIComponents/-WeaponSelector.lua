
WeaponSelector = {}
WeaponSelector.isOpen = false
WeaponSelector.SelectedWeapons = {}
WeaponSelector.scrollOffset = 0
WeaponSelector.maxScroll = 0
WeaponSelector.weaponTextures = {}

local gridConfig = {
    horizontalItems = 7,
    itemWidth = 90 * scale,
    itemHeight = 90 * scale,
    marginX = 15 * scale,
    marginY = 15 * scale,
    scrollItemsLimit = 8
}

local window = {}
window.size = Vector2(790, 350) * scale
window.position = screen / 2 - window.size / 2


local function calculateMaxScroll(totalItems)
    local itemsPerRow = gridConfig.horizontalItems
    local totalRows = math.ceil(totalItems / itemsPerRow)
    local visibleRows = math.ceil(gridConfig.scrollItemsLimit / itemsPerRow)
    WeaponSelector.maxScroll = math.max(0, totalRows - visibleRows)
end

function WeaponSelector.canPlayerOpenMenu()
    local data = getClientData()
    if not data then return false, "No player data" end
    if not data.world or not data.world.id then
        return false, "No estás en un mundo"
    end

    local worldData = WorldManager.instances[data.world.id]
    if not worldData then return false, "World data not found" end

    local roundState = worldData.MapManager and worldData.MapManager.RoundState or 'waiting'
    if roundState ~= 'started' and roundState ~= 'startingMap' and roundState ~= 'countdown' then
        return false, "Solo puedes seleccionar armas durante la ronda"
    end

    local playerData = data.world.data
    if not playerData or not playerData.team or not playerData.team.id or playerData.team.sub then
        return false, "Debes tener un equipo válido"
    end
    if playerData.fired then
        return false, "No puedes seleccionar armas después de disparar"
    end

    if not playerData.state or playerData.state ~= 'alive' then
        return false, "Debes estar vivo para seleccionar armas"
    end

    return true
end


function WeaponSelector.open()
    local canOpen, errorMsg = WeaponSelector.canPlayerOpenMenu()

    if not canOpen then
        return false
    end

    WeaponSelector.isOpen = true
    WeaponSelector.scrollOffset = 0
    showCursor(true)


    local data = getClientData()
    local worldData = WorldManager.instances[data.world.id]
    if worldData and worldData.Weapons then

        for _, weapon in ipairs(worldData.Weapons) do
            if weapon.image and not WeaponSelector.weaponTextures[weapon.id] then
                local texturePath = 'assets/images/hud/' .. weapon.image .. '.png'
                if fileExists(texturePath) then
                    WeaponSelector.weaponTextures[weapon.id] = dxCreateTexture(texturePath)
                end
            end
        end

        calculateMaxScroll(#worldData.Weapons)
    end

    return true
end


function WeaponSelector.close()
    WeaponSelector.isOpen = false
    showCursor(false)
end

function WeaponSelector.toggle()
    if WeaponSelector.isOpen then
        WeaponSelector.close()
    else
        WeaponSelector.open()
    end
end


local function drawWeaponCard(cardX, cardY, weapon, weaponIndex, isSelected, isAvailable, teamCount)
    local isHovered = mouse.isInPosition(cardX, cardY, gridConfig.itemWidth, gridConfig.itemHeight)

    local cardColors = {
        tocolor(25, 25, 27, 255),
        tocolor(35, 35, 38, 255)
    }

    if not isAvailable then
        cardColors = {
            tocolor(45, 20, 20, 200),
            tocolor(55, 25, 25, 200)
        }
    elseif isHovered then
        cardColors = {
            tocolor(48, 48, 50, 255),
            tocolor(58, 58, 60, 255)
        }
    end

    if isSelected then
        svg.gradientRectangle(cardX, cardY, gridConfig.itemWidth, gridConfig.itemHeight, cardColors, 10 * scale, 1, tocolor(100, 255, 100, 255))
    else
        svg.gradientRectangle(cardX, cardY, gridConfig.itemWidth, gridConfig.itemHeight, cardColors, 10 * scale, 1, tocolor(80, 80, 82, 150))
    end

    if WeaponSelector.weaponTextures[weapon.id] then
        local imgSize = 80 * scale
        local imgX = cardX + (gridConfig.itemWidth - imgSize) / 2
        local imgY = cardY + 5 * scale

        local alpha = isAvailable and 255 or 100
        dxDrawImage(imgX, imgY, imgSize, imgSize, WeaponSelector.weaponTextures[weapon.id], 0, 0, 0, tocolor(255, 255, 255, alpha))
    end

    if weapon.limit and tonumber(weapon.limit) and weapon.limit > 0 then
        local limitBadgeSize = Vector2(35 * scale, 20 * scale)
        local badgeX = cardX + gridConfig.itemWidth - limitBadgeSize.x - 8 * scale
        local badgeY = cardY + 5 * scale

        svg.roundedRectangle(badgeX, badgeY, limitBadgeSize.x, limitBadgeSize.y, 4 * scale, tocolor(220, 50, 50, 255), 1, tocolor(180, 30, 30, 255))

        local limitText = 'x' .. weapon.limit
        dxDrawText(limitText, badgeX, badgeY, badgeX + limitBadgeSize.x, badgeY + limitBadgeSize.y, tocolor(255, 255, 255, 255), 1, fonts.get('bold', 12 * scale), 'center', 'center')
    end

    local footerY = cardY + gridConfig.itemHeight - 55 * scale
    local ammoY = footerY + 45 * scale
    local ammoBgWidth = 60 * scale
    local ammoBgX = cardX + (gridConfig.itemWidth - ammoBgWidth) / 2

    local ammoText = weapon.ammo
    dxDrawText(ammoText, ammoBgX, ammoY, ammoBgX + ammoBgWidth, ammoY + 18 * scale, tocolor(255, 255, 255, 255), 1, fonts.get('bold', 12 * scale), 'center', 'center')

    if isHovered and isAvailable then
        mouse.onClick(cardX, cardY, gridConfig.itemWidth, gridConfig.itemHeight, function()
            for selectedIdx, selectedWeapon in pairs(WeaponSelector.SelectedWeapons) do
                if selectedWeapon and WeaponsByID[selectedWeapon.id] then
                    local selectedWeaponData = WeaponsByID[selectedWeapon.id]
                    if selectedWeaponData.slot == weapon.slot and selectedIdx ~= weaponIndex then
                        WeaponSelector.SelectedWeapons[selectedIdx] = nil
                    end
                end
            end

            if WeaponSelector.SelectedWeapons[weaponIndex] then
                WeaponSelector.SelectedWeapons[weaponIndex] = nil
            else
                WeaponSelector.SelectedWeapons[weaponIndex] = weapon
            end
        end)
    end
end

function WeaponSelector.render()
    if not WeaponSelector.isOpen then return end

    local data = getClientData()
    local worldData = WorldManager.instances[data.world.id]
    if not worldData or not worldData.Weapons then
        WeaponSelector.close()
        return
    end

    local offset = window.position

    svg.gradientRectangle(offset.x, offset.y, window.size.x, window.size.y, {
        tocolor(18, 18, 20, 240),
        tocolor(25, 25, 27, 240)
    }, 15 * scale, 1, tocolor(20, 20, 20, 255))


    local headerHeight = 60 * scale
    text.drawShadow('WEAPON SELECTOR', offset.x + window.size.x / 2, offset.y + headerHeight / 2, nil, nil, tocolor(255, 255, 255, 255), 1, fonts.get('futura', 25 * scale), 'center', 'center')


    local gridStartX = offset.x + 25 * scale
    local gridStartY = offset.y + 80 * scale
    local gridWidth = window.size.x - 50 * scale
    local gridHeight = window.size.y - 160 * scale

    local totalItems = #worldData.Weapons
    local itemsPerRow = gridConfig.horizontalItems


    if totalItems > gridConfig.scrollItemsLimit then
        local visibleRows = math.ceil(gridConfig.scrollItemsLimit / itemsPerRow)
        local startIndex = math.floor(WeaponSelector.scrollOffset) * itemsPerRow + 1
        local endIndex = math.min(startIndex + (visibleRows * itemsPerRow) - 1, totalItems)

        local row = 0
        local col = 0

        for weaponIndex = startIndex, endIndex do
            local weapon = worldData.Weapons[weaponIndex]
            local cardX = gridStartX + col * (gridConfig.itemWidth + gridConfig.marginX)
            local cardY = gridStartY + row * (gridConfig.itemHeight + gridConfig.marginY)

            local isSelected = WeaponSelector.SelectedWeapons[weaponIndex] ~= nil
            local isAvailable = true
            local teamCount = 0

            if weapon.limit and tonumber(weapon.limit) and weapon.limit > 0 then
                teamCount = weapon.teams and weapon.teams[data.world.data.team.id] or 0
                if teamCount >= weapon.limit and not isSelected then
                    isAvailable = false
                end
            end

            drawWeaponCard(cardX, cardY, weapon, weaponIndex, isSelected, isAvailable, teamCount)

            col = col + 1
            if col >= itemsPerRow then
                col = 0
                row = row + 1
            end
        end

        local scrollBarWidth = 10 * scale
        local scrollBarX = offset.x + window.size.x - scrollBarWidth - 20 * scale
        local scrollBarY = gridStartY
        local scrollBarHeight = gridHeight

        svg.roundedRectangle(scrollBarX, scrollBarY, scrollBarWidth, scrollBarHeight, 5 * scale, tocolor(30, 30, 32, 180), 1, tocolor(50, 50, 52, 100))

        local thumbHeight = math.max(40 * scale, scrollBarHeight * (visibleRows / math.ceil(totalItems / itemsPerRow)))
        local thumbY = scrollBarY + (WeaponSelector.scrollOffset / WeaponSelector.maxScroll) * (scrollBarHeight - thumbHeight)

        svg.gradientRectangle(scrollBarX, thumbY, scrollBarWidth, thumbHeight, {
            COLORS.accent,
            COLORS.accent_hover
        }, 5 * scale, 0, tocolor(0, 0, 0, 0))
    else
        local row = 0
        local col = 0

        for weaponIndex, weapon in ipairs(worldData.Weapons) do
            local cardX = gridStartX + col * (gridConfig.itemWidth + gridConfig.marginX)
            local cardY = gridStartY + row * (gridConfig.itemHeight + gridConfig.marginY)

            local isSelected = WeaponSelector.SelectedWeapons[weaponIndex] ~= nil
            local isAvailable = true
            local teamCount = 0

            if weapon.limit and tonumber(weapon.limit) and weapon.limit > 0 then
                teamCount = weapon.teams and weapon.teams[data.world.data.team.id] or 0
                if teamCount >= weapon.limit and not isSelected then
                    isAvailable = false
                end
            end

            drawWeaponCard(cardX, cardY, weapon, weaponIndex, isSelected, isAvailable, teamCount)

            col = col + 1
            if col >= itemsPerRow then
                col = 0
                row = row + 1
            end
        end
    end


    local button = {size = Vector2(180, 50) * scale}
    local buttonSpacing = 15 * scale
    local totalButtonWidth = (button.size.x * 2) + buttonSpacing
    local buttonsStartX = offset.x + (window.size.x - totalButtonWidth) / 2
    local buttonsY = offset.y + window.size.y - button.size.y - 15 * scale


    svg.button({text = 'Select', font = fonts.get('bold', 20 * scale)}, buttonsStartX, buttonsY, button.size.x, button.size.y, 8 * scale, COLORS.accent, 0, COLORS.text, COLORS.accent_hover, COLORS.text, function()
        WeaponSelector.confirmSelection()
    end)


    svg.button({text = 'Close', font = fonts.get('bold', 20 * scale)}, buttonsStartX + button.size.x + buttonSpacing, buttonsY, button.size.x, button.size.y, 8 * scale, tocolor(60, 60, 62, 255), 0, COLORS.text, tocolor(80, 80, 82, 255), COLORS.text, function()
        WeaponSelector.close()
    end)
end


function WeaponSelector.confirmSelection()
    local selectedIDs = {}
    for weaponIndex, weapon in pairs(WeaponSelector.SelectedWeapons) do
        if weapon and weapon.id then
            table.insert(selectedIDs, weapon.id)
        end
    end

    if #selectedIDs == 0 then
        return
    end

    local worldID = getClientData().world.id
    triggerServerEvent('onPlayerSelectWeapons', localPlayer, worldID, selectedIDs)
    WeaponSelector.close()
end


addEventHandler('onClientKey', root, function(key, press)
    if not press then return end

    if key == 'b' then
        WeaponSelector.toggle()
        cancelEvent()
    end

    if not WeaponSelector.isOpen then return end

    if key == 'mouse_wheel_down' then
        local data = getClientData()
        local worldData = WorldManager.instances[data.world.id]
        if worldData and #worldData.Weapons > gridConfig.scrollItemsLimit then
            WeaponSelector.scrollOffset = math.min(WeaponSelector.scrollOffset + 1, WeaponSelector.maxScroll)
        end
    elseif key == 'mouse_wheel_up' then
        local data = getClientData()
        local worldData = WorldManager.instances[data.world.id]
        if worldData and #worldData.Weapons > gridConfig.scrollItemsLimit then
            WeaponSelector.scrollOffset = math.max(WeaponSelector.scrollOffset - 1, 0)
        end
    end
end)


setTimer( WeaponSelector.render, 0,0 );  

addEvent('onWeaponSelectionSuccess', true)
addEventHandler('onWeaponSelectionSuccess', root, function()
    WeaponSelector.SelectedWeapons = {}
end)

addEvent('onWeaponSelectionError', true)
addEventHandler('onWeaponSelectionError', root, function(errorMsg)
end)


addEvent('World>FullSync', true)
addEventHandler('World>FullSync', root, function(worldID, worldData)
    if not worldID then
        WeaponSelector.SelectedWeapons = {}
        WeaponSelector.close()
    end
end)

iprint('WeaponSelector.lua loaded')
