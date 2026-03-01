
local STYLE = {
    bg_main = tocolor(15, 15, 15, 250),
    bg_header = tocolor(20, 20, 20, 255),
    bg_item = tocolor(25, 25, 25, 255),
    bg_item_hover = tocolor(35, 35, 35, 255),
    accent_red = tocolor(220, 40, 40, 255),
    accent_red_dim = tocolor(150, 20, 20, 200),
    text_white = tocolor(240, 240, 240, 255),
    text_grey = tocolor(120, 120, 120, 255),
    line_separator = tocolor(50, 50, 50, 100)
}

WorldSelector = {
    size = Vector2(1100, 700) * scale,
    scrollOffset = 0,
    maxVisibleItems = 6,
    Active = false
}

local Panel = WorldSelector
Panel.position = Vector2((screen.x - Panel.size.x)/2, (screen.y - Panel.size.y)/2)


local function isMouseInPosition(x, y, width, height)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    local sx, sy = guiGetScreenSize()
    cx, cy = cx * sx, cy * sy
    return (cx >= x and cx <= x + width) and (cy >= y and cy <= y + height)
end

Panel.Render = function()
    local list = WorldManager.instances
    if not list or type(list) ~= 'table' then return end

    local x, y = Panel.position.x, Panel.position.y
    local w, h = Panel.size.x, Panel.size.y
    local margin = 8 * scale
    
    dxDrawRectangle(x, y, w, h, STYLE.bg_main)

    local headerH = 80 * scale
    dxDrawText("DEPLOYMENT WORLDS", x + 40*scale, y, x + w, y + headerH, STYLE.text_white, 1, fonts.get('futura', 22*scale), "left", "center")
    dxDrawText("// SELECT WORLD", x + 40*scale, y + 55*scale, _, _, STYLE.accent_red, 1, fonts.get('futura', 9*scale), "left", "top")


    local listStartY = y + headerH + margin
    local itemHeight = 85 * scale
    local totalItems = #list
    
    dxDrawRectangle(x + 4*scale, listStartY, w - 4*scale, h - headerH - 70*scale - margin*2, tocolor(10,10,10,100))

    for i = 1, Panel.maxVisibleItems do
        local index = i + Panel.scrollOffset
        if index <= totalItems then
            local world = list[index]
            local itemY = listStartY + ((i - 1) * itemHeight) + margin
            local itemW = w - 4*scale - margin*4
            local itemX = x + 4*scale + margin*2

            local isHover = isMouseInPosition(itemX, itemY, itemW, itemHeight - margin)
            local bgColor = isHover and STYLE.bg_item_hover or STYLE.bg_item
            
            if not isHover and (index % 2 == 0) then bgColor = tocolor(20, 20, 20, 255) end
            
            dxDrawRectangle(itemX, itemY, itemW, itemHeight - margin, bgColor)
            
            if isHover then
                dxDrawRectangle(itemX, itemY, 5*scale, itemHeight - margin, STYLE.accent_red)
            end

            local membersCount = (world.Members and type(world.Members) == 'table') and #world.Members or 0
            
            local countBoxSize = 70 * scale
            local countX = itemX + itemW - countBoxSize - 130*scale
            
            dxDrawText("PLAYERS", countX, itemY + 18*scale, countX + countBoxSize, _, STYLE.text_grey, 1, fonts.get('futura', 8*scale), "center", "top")
            dxDrawText(membersCount, countX, itemY + 32*scale, countX + countBoxSize, _, STYLE.text_white, 1, fonts.get('futura', 18*scale), "center", "top")

            local nameColor = isHover and STYLE.text_white or tocolor(200, 200, 200, 255)
            dxDrawText(string.upper(world.name or world.Name) , itemX + 30*scale, itemY + 18*scale, _, _, nameColor, 1, fonts.get('futura', 14*scale), "left", "top")

            local adminName = world.admin and world.admin.name or 'SYSTEM'
            dxDrawText("HOST: " .. string.upper(adminName), itemX + 30*scale, itemY + 50*scale, _, _, STYLE.text_grey, 1, fonts.get('futura', 9*scale), "left", "top")

            local btnW, btnH = 100*scale, 35*scale
            local btnX, btnY = itemX + itemW - btnW - 20*scale, itemY + (itemHeight - btnH - margin)/2
            
            local btnHover = isMouseInPosition(btnX, btnY, btnW, btnH)
            local btnColor = btnHover and STYLE.accent_red or tocolor(40, 40, 40, 255)
            
            dxDrawRectangle(btnX, btnY, btnW, btnH, btnColor)
            dxDrawText("JOIN", btnX, btnY, btnX + btnW, btnY + btnH, STYLE.text_white, 1, fonts.get('futura', 10*scale), "center", "center")

            if btnHover and getKeyState("mouse1") then
               dxDrawRectangle(btnX, btnY, btnW, btnH, tocolor(255,255,255,50))
            end
            
            mouse.onClick(btnX, btnY, btnW, btnH, function()
                if WorldSelector.Active then
                    triggerServerEvent('Worlds>requestJoinWorld', resourceRoot, index)
                    playSoundFrontEnd(1)
                end
            end)
        end
    end

    if totalItems > Panel.maxVisibleItems then
        local scrollAreaH = (itemHeight * Panel.maxVisibleItems)
        local barHeight = (Panel.maxVisibleItems / totalItems) * scrollAreaH
        local barY = listStartY + (Panel.scrollOffset / totalItems) * scrollAreaH
        
        dxDrawRectangle(x + w - 8*scale, listStartY, 8*scale, scrollAreaH, tocolor(0,0,0,100))
        dxDrawRectangle(x + w - 8*scale, barY, 8*scale, barHeight, STYLE.accent_red)
    end

    local footerY = y + h - 70*scale
    local footerH = 70*scale
    local createBtnHover = isMouseInPosition(x, footerY, w, footerH)
    
    dxDrawRectangle(x, footerY, w, footerH, createBtnHover and tocolor(30,30,30,255) or tocolor(20,20,20,255))

    dxDrawText("+  CREATE NEW WORLD", x, footerY, x + w, footerY + footerH, 
        createBtnHover and STYLE.accent_red or STYLE.text_white, 1, fonts.get('futura', 12*scale), "center", "center")
    
    mouse.onClick(x, footerY, w, footerH, function()
        if WorldSelector.Active then
            triggerServerEvent('Worlds>requestCreateWorld', resourceRoot)
            playSoundFrontEnd(1)
        end
    end)
end

addEventHandler('onClientKey', root, function(button, press)
    if press and WorldSelector.Active then
        local totalItems = #WorldManager.instances
        local maxScroll = math.max(0, totalItems - Panel.maxVisibleItems)

        if button == 'mouse_wheel_down' then
            Panel.scrollOffset = math.min(Panel.scrollOffset + 1, maxScroll)
        elseif button == 'mouse_wheel_up' then
            Panel.scrollOffset = math.max(Panel.scrollOffset - 1, 0)
        end
    end
end)

addEventHandler('onClientRender', root, function()
    if WorldSelector.Active then
        Panel.Render()
        showCursor(true)
    end
end)