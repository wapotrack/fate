Scoreboard = { };
Scoreboard.Size = Vector2( 1200, 650 ) * scale; 
Scoreboard.Position = screen / 2 - Scoreboard.Size / 2;
Scoreboard.Key = "tab";
Scoreboard.Activation = "toggle";
Scoreboard.Animation = { Duration = 500, StartTime = 0 }
Scoreboard.RT = { Element = false, Viewport = screen, NeedsUpdate = false }
Scoreboard.Shader = { Path = "shaders/scoreboard.fx", Element = false }
Scoreboard.State = false;

-- Nuevas variables para el Scroll
Scoreboard.Scroll = 0;
Scoreboard.MaxScroll = 0;
Scoreboard.RowHeight = 45 * scale; -- Definimos la altura aquí para usarla en cálculos

Scoreboard.Columns = {
    { priority = 0, name = 'id', friendlyName = 'ID', width = 60, align = 'center', color = tocolor(100,100,100,255)};
    { priority = 1, name = 'name', friendlyName = 'PLAYER', width = 420, color = tocolor(200,200,200,255) };
    
    { priority = 2, name = 'fps', friendlyName = 'FPS', width = 80, align = 'center', color = tocolor(150,150,150,255) };
    { priority = 3, name = 'ping', friendlyName = 'PING', width = 80, align = 'center', color = tocolor(150,150,150,255) };
    
    { priority = 4, name = '', friendlyName = '', width = 50, adaptive = true };
    
    { priority = 5, name = 'kills', friendlyName = 'K', width = 80, align = 'center', color = tocolor(220,220,220,255) };
    { priority = 6, name = 'deaths', friendlyName = 'D', width = 80, align = 'center', color = tocolor(220,220,220,255) };
    { priority = 7, name = 'damage', friendlyName = 'DMG', width = 120 , align = 'center', color = tocolor(220,220,220,255) };
    { priority = 2, name = 'score', friendlyName = 'SCORE', width = 100, align = 'center', font = 'bold', color = tocolor(255,255,255,255) };
}

Scoreboard.ExampleContent = {
    -- { id = 1, name = 'BRUNOOG', fps = 60, ping = 24, kills = 24, deaths = 5, damage = 4242, team = 1},
    -- { id = 2, name = 'SlayerX', fps = 144, ping = 12, kills = 10, deaths = 2, damage = 1200, team = 1},
    -- { id = 3, name = 'NoobMaster', fps = 30, ping = 200, kills = 0, deaths = 15, damage = 100}, 
    -- { id = 4, name = 'ProPlayer', fps = 240, ping = 5, kills = 50, deaths = 0, damage = 9000, team = 2},
    -- { id = 5, name = 'SniperWolf', fps = 120, ping = 45, kills = 12, deaths = 8, damage = 3000, team = 2},
    -- { id = 6, name = 'Loner', fps = 60, ping = 50, kills = 1, deaths = 1, damage = 150},

}

Scoreboard.SortRows = function()
    local content = {};

    local clientWorld = getClientWorld()
    local players = PlayerManager.MyWorld;
    local teams = clientWorld and clientWorld.Teams or {};

    for k, v in pairs( players ) do 
        local data = {};
        data.id = v.id;
        local playerName = v.Element and v.Element.name or 'Unknown name'
        local gangTag = ''
        if v.Element and isElement(v.Element) then
            local ok, gang = pcall(function() return exports.gangsystem:GetClientGang(v.Element) end)
            if ok and gang and gang ~= 'None' then
                local ok2, gangCache = pcall(function() return exports.gangsystem:GetClientGangCache(gang) end)
                if ok2 and gangCache and gangCache.tag and gangCache.tag ~= '' then
                    gangTag = '[' .. gangCache.tag .. ']'
                end
            end
        end
        data.name = gangTag .. playerName:gsub('#%x%x%x%x%x%x', '')
        data.fps = v.miscInfo and v.miscInfo.fps or 'N/A';
        data.ping = v.miscInfo and v.miscInfo.ping or 'N/A';
        data.pl = v.miscInfo and v.miscInfo.pl or 'N/A';
        data.kills = v.world and v.world.data and v.world.data.stats and  v.world.data.stats.kills or 0
        data.deaths = v.world and v.world.data and v.world.data.stats and  v.world.data.stats.deaths or 0
        data.damage = v.world and v.world.data and v.world.data.stats and  v.world.data.stats.damage or 0
        data.team = v.world and v.world.data and v.world.data.team and v.world.data.team.id or false
        data.isLocalPlayer = v.Element == localPlayer;
        table.insert( content, data )
    end
    local isFFA = clientWorld and clientWorld.Settings and clientWorld.Settings.freeForAll

    if isFFA then
        table.sort(content, function(a, b) return (a.damage or 0) > (b.damage or 0) end)
        return content, {}
    end

    for k, v in pairs( teams ) do 
        local data = {};
        data.type = 'team'
        data.id = v.id;
        data.name = v.Name
        data.side = v.Side
        data.color = clientWorld.Settings.visual_teams_format == 'side' and clientWorld.Sides[v.Side] and clientWorld.Sides[v.Side].Color or v.Color
        data.score = v.Score or 0;
        if( not v.isReferee ) then 
            table.insert( content, data )
        end 
    end

    local teams = {}
    local players = {}
    local sorted = {}

    for _, item in ipairs(content) do
        if item.type == 'team' then table.insert(teams, item) else table.insert(players, item) end
    end

    table.sort(teams, function(a, b) return (a.id or 0) < (b.id or 0) end)

    for _, team in ipairs(teams) do
        table.insert(sorted, team)
        for _, player in ipairs(players) do
            if player.team == team.id then
                table.insert(sorted, player)
            end
        end
    end

    local unassigned = {}
    for _, player in ipairs(players) do
        local hasTeam = false
        if player.team then
            for _, team in ipairs(teams) do
                if team.id == player.team then hasTeam = true break end
            end
        end
        if not hasTeam then table.insert(unassigned, player) end
    end

    if #unassigned > 0 then
        table.insert(sorted, { type = 'separator', name = 'REFEREE' })
        for _, p in ipairs(unassigned) do table.insert(sorted, p) end
    end

    return sorted, teams
end

Scoreboard.SortColumns = function()
    local cols = Scoreboard.Columns
    table.sort(cols, function(a, b) return a.priority < b.priority end)
    return cols
end

addEventHandler( 'onClientResourceStart', root, function ( )    
    Scoreboard.Shader.Element = dxCreateShader(Scoreboard.Shader.Path)
    Scoreboard.RT.Element     = dxCreateRenderTarget(Scoreboard.RT.Viewport, true)
end )

Scoreboard.RT.update = function ( )
    if ( not Scoreboard.RT.Element or not Scoreboard.RT.NeedsUpdate ) then return end

    dxSetRenderTarget(Scoreboard.RT.Element, true)
    dxSetBlendMode('modulate_add')

    local size = Scoreboard.RT.Viewport
    local mainX, mainY = 0, 0
    
    local clientWorld = getClientWorld()
    dxDrawRectangle(mainX, mainY, size.x, size.y, tocolor(12, 12, 12, 255))
    

    dxDrawText("FATE WORLDS", mainX + 40*scale, mainY + 15*scale, _, _, tocolor(240, 240, 240, 255), 1, fonts.get('bold', 60*scale), "left", "top")
    dxDrawText(getClientWorld().Name or getClientWorld().name or 'Unknown mode', mainX + 45*scale, mainY + 95*scale, _, _, tocolor(100, 100, 100, 255), 1, fonts.get('bold', 25*scale), "left", "top")
    -- iprint(getClientWorld().Name, getClientWorld().name )
    local contentY = mainY + 140 * scale 
    local headerHeight = 40 * scale
    local rowStartY = contentY + headerHeight 
    local contentX = mainX
    local contentWidth = size.x - (30 * scale) 
    

    local sortedColumns = Scoreboard.SortColumns()
    local total_fixed = 0
    local adaptive_indices = {}
    local startPadding = 30 * scale
    
    for i, col in ipairs(sortedColumns) do
        if col.adaptive then 
            table.insert(adaptive_indices, i) 
        else 
            total_fixed = total_fixed + col.width * scale 
        end
    end
    
    local remaining = (contentWidth - startPadding) - total_fixed
    local adaptive_width = #adaptive_indices > 0 and (remaining / #adaptive_indices) or 0
    if adaptive_width < 0 then adaptive_width = 0 end

    -- Asignar anchos finales
    for _, col in ipairs(sortedColumns) do
        col._finalWidth = col.adaptive and adaptive_width or (col.width * scale)
    end


    local sortedRows = Scoreboard.SortRows()
    local rowHeight = Scoreboard.RowHeight
    local gap = 2 * scale 
    

    local totalContentHeight = 0
    for _, item in ipairs(sortedRows) do
        if item.type == 'separator' then
             totalContentHeight = totalContentHeight + 15 * scale + rowHeight + gap
        else
             totalContentHeight = totalContentHeight + rowHeight + gap
        end
    end


    local visibleAreaHeight = size.y - rowStartY
    Scoreboard.MaxScroll = math.max(0, totalContentHeight - visibleAreaHeight + (20*scale)) -- +20 padding bottom

    if Scoreboard.Scroll > Scoreboard.MaxScroll then Scoreboard.Scroll = Scoreboard.MaxScroll end
    if Scoreboard.Scroll < 0 then Scoreboard.Scroll = 0 end

    local currentRowY = rowStartY - Scoreboard.Scroll 
    local currentTeamColor = false

    for _, item in ipairs(sortedRows) do
        

        local isRowVisible = (currentRowY + rowHeight > rowStartY) and (currentRowY < size.y)

        if item.type == 'team' then
            currentTeamColor = item.color
            local r, g, b = 255, 255, 255;
            if( currentTeamColor ) then r, g, b = unpack(currentTeamColor) end 
            

            local bgRowColor = currentTeamColor and tocolor(r, g, b, 200) or tocolor(20, 20, 20, 255)
            dxDrawRectangle(contentX, currentRowY, size.x, rowHeight, bgRowColor)

            if isRowVisible then
                local r, g, b = item.color and unpack(item.color) or unpack({255, 255, 255})

                -- Build side label: "Defender"/"Attacker" for protection, "Side: X" otherwise
                local sideLabel = ''
                if item.side then
                    local currentMode = clientWorld.MapManager and clientWorld.MapManager.currentMap and clientWorld.MapManager.currentMap.mode
                    if currentMode and currentMode:lower() == 'protection' then
                        sideLabel = tonumber(item.side) == 1 and 'Defender' or 'Attacker'
                    else
                        sideLabel = 'Side: ' .. tostring(item.side)
                    end
                end

                local displayName = string.upper(item.name)
                if sideLabel ~= '' then
                    displayName = displayName .. '  '
                end

                dxDrawText(displayName, contentX + 30*scale, currentRowY, contentX + contentWidth, currentRowY + rowHeight, 
                    tocolor(255,255,255,255), 1, fonts.get('bold', 28 * scale), 'left', 'center')

                if sideLabel ~= '' then
                    local nameWidth = dxGetTextWidth(displayName, 1, fonts.get('bold', 28 * scale))
                    local tagText = '(' .. sideLabel .. ')'
                    dxDrawText(tagText, contentX + 30*scale + nameWidth, currentRowY, contentX + contentWidth, currentRowY + rowHeight,
                        tocolor(200, 200, 200, 150), 1, fonts.get('bold', 20 * scale), 'left', 'center')
                end
                

                local colX = contentX + startPadding
                for col_idx, col in ipairs(sortedColumns) do
                    local val = item[col.name] or ''
                    if col.name == 'score' and not item.score then val = '-' end
                    if ( col.name == 'score' ) then 
                        local fontToUse = col.font and fonts.get(col.font, 24*scale) or fonts.get('bold', 24*scale)
                        dxDrawText(tostring(val), colX, currentRowY, colX + col._finalWidth, currentRowY + rowHeight, 
                             col.color or tocolor(200, 200, 200, 255), 1, fontToUse, col.align or 'left', 'center', true)
                    end 
                    colX = colX + col._finalWidth
                end
            end
            
            currentRowY = currentRowY + gap

        elseif item.type == 'separator' then
            currentTeamColor = false
            currentRowY = currentRowY + 15 * scale
            
            if isRowVisible then
                dxDrawRectangle(contentX, currentRowY + rowHeight/2, contentWidth, 1, tocolor(40,40,40,255))
                dxDrawRectangle(contentX + contentWidth/2 - 100*scale, currentRowY + 5*scale, 200*scale, rowHeight - 10*scale, tocolor(12,12,12,255))
                dxDrawText("REFEREE", contentX, currentRowY, contentX + contentWidth, currentRowY + rowHeight, 
                    tocolor(80,80,80,255), 1, fonts.get('bold', 20*scale), 'center', 'center')
            end

        else
            local r, g, b = 255, 255, 255;
            if( currentTeamColor ) then r, g, b = unpack(currentTeamColor) end 
            
            if isRowVisible then
                local bgRowColor = item.isLocalPlayer and tocolor(60, 60, 60, 150) or tocolor(20, 20, 20, 255)
                dxDrawRectangle(contentX, currentRowY, size.x, rowHeight, bgRowColor)

                if currentTeamColor then
                    dxDrawRectangle(contentX, currentRowY, 4*scale, rowHeight, tocolor(r, g, b, 200))
                end
    

                local colX = contentX + startPadding
                for col_idx, col in ipairs(sortedColumns) do
                    local val = item[col.name] or ''
                    if col.name == 'score' and not item.score then val = '' end
                    
                    local textColor = col.color or tocolor(200, 200, 200, 255)
                    local fontToUse = col.font and fonts.get(col.font, 24*scale) or fonts.get('bold', 24*scale)

                    dxDrawText(tostring(val), colX, currentRowY, colX + col._finalWidth, currentRowY + rowHeight, 
                        textColor, 1, fontToUse, col.align or 'left', 'center', true)
                    
                    colX = colX + col._finalWidth
                end
            end
        end
        
        currentRowY = currentRowY + rowHeight + gap
    end

    dxDrawRectangle(mainX, contentY, size.x, headerHeight, tocolor(25, 25, 25, 255)) 

    local currX = contentX + startPadding
    for _, col in ipairs(sortedColumns) do
        dxDrawText(col.friendlyName, currX, contentY, currX + col._finalWidth, contentY + headerHeight, 
            tocolor(100, 100, 100, 255), 1, fonts.get('bold', 20 * scale), col.align or 'left', 'center')
        
        currX = currX + col._finalWidth
    end

    dxSetBlendMode('blend')
    dxSetRenderTarget()

    dxSetShaderValue(Scoreboard.Shader.Element, "gTexture", Scoreboard.RT.Element)
    dxSetShaderValue(Scoreboard.Shader.Element, "gRes", screen.x, screen.y)
    dxSetShaderValue(Scoreboard.Shader.Element, "gSize", Scoreboard.Size.x, Scoreboard.Size.y)
    Scoreboard.RT.NeedsUpdate = false;
end 

addEventHandler( 'onClientKey', root, function ( key, pressing ) 
    if( (not getClientWorld( )) or (not getClientWorld().id) ) then Scoreboard.State = false; return  end;
    
 
    if( key == Scoreboard.Key and pressing ) then 
        Scoreboard.State = not Scoreboard.State
        Scoreboard.Animation.StartTime = getTickCount()
        Scoreboard.RT.NeedsUpdate = true;
        
        if Scoreboard.State then
            dxSetShaderValue(Scoreboard.Shader.Element, "gStartTime", Scoreboard.Animation.StartTime);
            dxSetShaderValue(Scoreboard.Shader.Element, "gDuration", Scoreboard.Animation.Duration);
        else
            
            showCursor(false)
        end
    end


    if Scoreboard.State then
    
        if key == "mouse2" then
            showCursor(pressing)
        end

        if pressing then
            local scrollStep = Scoreboard.RowHeight * 2 
            
            if key == "mouse_wheel_down" then
                if Scoreboard.Scroll < Scoreboard.MaxScroll then
                    Scoreboard.Scroll = Scoreboard.Scroll + scrollStep
                    Scoreboard.RT.NeedsUpdate = true
                end
            elseif key == "mouse_wheel_up" then
                if Scoreboard.Scroll > 0 then
                    Scoreboard.Scroll = Scoreboard.Scroll - scrollStep
                    Scoreboard.RT.NeedsUpdate = true
                end
            end
        end
    end
end )

setTimer( function ( ) 
    if( not Scoreboard.State ) then return end; 
    if( Scoreboard.RT.NeedsUpdate ) then 
        Scoreboard.RT.update( ) 
    end 
    dxSetShaderValue(Scoreboard.Shader.Element, "gTime", getTickCount());
    if( Scoreboard.Shader.Element and isElement( Scoreboard.Shader.Element ) ) then 
        -- Agregado el argumento true al final para postGUI
        dxDrawImage( Scoreboard.Position, Scoreboard.Size, Scoreboard.Shader.Element, 0, 0, 0, tocolor(255,255,255,255), true ); 
    end
end, 0,0 )


setTimer( 
    function ( )
        triggerServerEvent( 'onRequestScoreboardUpdate', resourceRoot)
    end, 1000, 0
)

addEvent('onRequestScoreboardUpdate', true)
addEventHandler( 'onRequestScoreboardUpdate', root, function ( players )
    PlayerManager.MyWorld = players;
    if( not Scoreboard.State ) then return end; 
    Scoreboard.RT.NeedsUpdate = true
end )