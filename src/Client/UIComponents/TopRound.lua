local Map = {}
local Round = { show = false, teams = {}, p = {}, winner = nil, wintext = "" }
local heightReductionFactor = 0.75
local rectW, rectH = 600*scale, 600*scale*heightReductionFactor
local font_1 = fonts.get('futura', 15*scale)
local font_2 = fonts.get('futura', 10*scale) 
local dxDrawText_ = dxDrawText
local animationProgress = 0
local animationDuration = 750
local animationStartTime = nil
local topRoundDuration = 4000; 
local isHiding = false
local hideAnimationStartTime = nil
local hudTimer = nil
local hudState = { 
    roundLeft = {"Round Starting", "ms"}, 
    roundStartTime = nil,
    roundElapsed = nil,
    roundDuration = nil,
    isRoundFinished = false
}

TopRound = { }; 

local rtTeam1 = nil
local rtTeam2 = nil
local rtFFA = nil
local rtStats = nil
local rtNeedsUpdate = true; 

-- History system: stores round data for /showagain and /showround
TopRound.History = {}
TopRound.MatchHistory = nil
local manualShow = false

function formatTimeWithDecimals(ms)
    local minutes = math.floor(ms / 60000)
    local seconds = (ms - minutes * 60000) / 1000
    local secondsInt = math.floor(seconds)
    local decimals = math.floor((seconds - secondsInt) * 100)
    return string.format("%d:%02d.%02d", minutes, secondsInt, decimals)
end

function dxDrawTextAligned(text, x, y, b, b1, color, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded, border, ...)
    if( text ) then 
        text = tostring(text)
    end
    if not text or not x or not y or not color then return end
    font = font or "default"
    local textWidth = dxGetTextWidth(colorCoded and text:gsub('#%x%x%x%x%x%x', '') or text, scale, font)
    local textHeight = dxGetFontHeight(scale, font)
    if alignX == "center" then x = x - textWidth/2 elseif alignX == "right" then x = x - textWidth end
    if alignY == "center" then y = y - textHeight/2 elseif alignY == "bottom" then y = y - textHeight end
    dxDrawText_(text:gsub('#%x%x%x%x%x%x', ''), x+1, y+1, nil, nil, tocolor(0, 0, 0), scale, font, 'left', 'top', clip, wordBreak, false, colorCoded, false, ...) 
    dxDrawText_(text, x, y, nil, nil, color, scale, font, 'left', 'top', clip, wordBreak, postGUI, colorCoded, false, ...)
end

function interpolateProgress(startTime, duration)
    if not startTime then return 0 end
    local now = getTickCount()
    local elapsed = now - startTime
    return math.min(elapsed/duration, 1)
end

function easeOutQuad(t) return t * (2 - t) end

function removeColorCodes(text)
    return type(text) == "string" and text:gsub('#%x%x%x%x%x%x', '') or ""
end

function getTimeLeft()
    return TopRound.Data.roundLeft
end

function getMostDamage(stats)
    if not stats then return "N/A", "#FFFFFF" end
    local player, damage, team = nil, -1, nil
    for _, data in pairs(stats) do
        local playerDamage = data.damage or 0
        if playerDamage > damage then
            if data.team and data.team.id or not data.team then
                damage = playerDamage
                player = data.name or "N/A"
                team = data.team
            end
        end
    end

    return player, damage, team and getHexTeamColor(team) or "#FFFFFF"
end

function getMostKills(stats)
    if not stats then return "N/A", 0, "#FFFFFF" end
    local player, kills, team = nil, -1, nil
    for _, data in pairs(stats) do
        local playerKills = data.kills or 0
        if playerKills > kills then
            if data.team and data.team.id or not data.team then
                kills = playerKills
                player = data.name or "N/A"
                team = data.team
            end
        end
    end
    
    return player, kills, team and getHexTeamColor(team) or "#FFFFFF"
end

function getMostHP(stats)
    if not stats then return "Nx/A", 0, "#FFFFFF" end
    local player, hp, team = nil, -1, nil
    for _, data in pairs(stats) do
        if data.team and data.team.id or not data.team then
            local totalHP = (data.health or 0) 
            if totalHP > hp then
                hp = totalHP
                player = data.name or "N/A"
                team = data.team
            end
        end
    end
    return player, hp, team and getHexTeamColor(team) or "#FFFFFF"
end
function getHexTeamColor(team) 
    if (not team) or ( not team.id ) then return "#FFFFFF" end 
    local world = WorldManager.instances[TopRound.Data.World]
    local colors = {
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or world.Teams[1].Color;
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or world.Teams[2].Color;
        }
    
        
    local r, g, b = unpack( colors[team.id] );   
    return string.format("#%.2X%.2X%.2X", math.floor(r), math.floor(g), math.floor(b)) 
end

function dxDrawShadowText(text, x, y, t, r, color, scale, font, alignx, aligny, ...) 
    dxDrawText(text:gsub('#%x%x%x%x%x%x', ''), x+1, y+1, _,_, tocolor(0,0,0), scale, font, alignx, aligny, unpack({...})); 
    return dxDrawText(text, x, y, _,_, color, scale, font, alignx, aligny, unpack({...})); 
end

function createRenderTargets()
    if isElement(rtTeam1) then destroyElement(rtTeam1) end
    if isElement(rtTeam2) then destroyElement(rtTeam2) end
    if isElement(rtFFA) then destroyElement(rtFFA) end
    if isElement(rtStats) then destroyElement(rtStats) end
    
    rtTeam1 = dxCreateRenderTarget(rectW + 10*scale, rectH, true)
    rtTeam2 = dxCreateRenderTarget(rectW + 20*scale, rectH, true)
    rtFFA = dxCreateRenderTarget(rectW + 20*scale, rectH, true)
    
    local panelTotalWidth = (rectW * 2) + ((screen.x/2 + 30*scale) - (screen.x/2 - rectW - 25*scale + rectW))
    rtStats = dxCreateRenderTarget(panelTotalWidth, rectH / 2, true)
    
    rtNeedsUpdate = true
end

function updateTeam1RenderTarget()
    if not isElement(rtTeam1) or not TopRound.Data.Teams[1] then iprint('cant found team 1'); return end
    
    dxSetRenderTarget(rtTeam1, true)
    dxSetBlendMode("modulate_add")

    local team = TopRound.Data.Teams[1]
    local score = TopRound.Data.Teams[1].Score or 0 
    local attackname = TopRound.Data.Teams[1].Name or "Equipo 1"

    local world = WorldManager.instances[TopRound.Data.World]


    local colors = {
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or world.Teams[1].Color;
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or world.Teams[2].Color;
        }

    local attackcolor = colors[1] or {255, 255, 255}
    

    dxDrawRectangle(0, rectH/7, rectW, rectH-rectH/7, tocolor(0, 0, 0, 100))
    dxDrawRectangle(0, 0, rectW, rectH/7, tocolor(attackcolor[1], attackcolor[2], attackcolor[3], 255))
    dxDrawTextAligned(attackname:upper(), 0, 0, _, _, tocolor(attackcolor[1], attackcolor[2], attackcolor[3], 255), 1, 'bankgothic', 'left', 'bottom', false, false, false, true, true)
    dxDrawTextAligned(tostring(score), rectW + 5*scale, 0, _, _, tocolor(attackcolor[1], attackcolor[2], attackcolor[3], 255), 1, 'bankgothic', 'right', 'bottom', false, false, false, true, true)
    
    if TopRound.Data.winner ~= 'draw' then  
        local label = TopRound.Data.isMatchSummary 
            and (TopRound.Data.winner == 1 and 'WON THE MATCH' or 'LOST THE MATCH')
            or (TopRound.Data.winner == 1 and 'WINNER' or 'LOSER')
        dxDrawText(label, rectW/2, (rectH/7)/2, _, _, tocolor(255, 255, 252, 255), label:find('MATCH') and 1 or math.max(1, math.floor(3*scale)), 'bankgothic', 'center', 'center', false, false, false, true, false)
    else
        dxDrawText('TIE', rectW/2, (rectH/7)/2, _, _, tocolor(255, 255, 255, 255), math.max(1, math.floor(3*scale)), 'bankgothic', 'center', 'center', false, false, false, true, false)
    end
    
    local offsetx, offsety = 0, rectH/7
    dxDrawTextAligned('Name:', offsetx+10*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, true, false, true, false)
    dxDrawTextAligned('Damage:', offsetx+350*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Kills:', offsetx+450*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Health:', offsetx+560*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    
    local dmgx = offsetx+350*scale - dxGetTextWidth('Damage:', 1, font_2)/2
    local killsx = offsetx+450*scale - dxGetTextWidth('Kills:', 1, font_2)/2
    local hpx = offsetx+560*scale - dxGetTextWidth('Health:', 1, font_2)/2 
    offsety = offsety + 25*scale
    
    for k, v in pairs(TopRound.Data.stats or {}) do
        if v.team.id == 1 then
            dxDrawTextAligned(removeColorCodes(v.name or ""), offsetx+10*scale, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, false, false, true, false)
            dxDrawTextAligned(tostring(v.damage or 0), dmgx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            dxDrawTextAligned(tostring(v.kills or 0), killsx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            dxDrawTextAligned((v.health or 0) <= 0 and "Dead" or v.health , hpx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            offsety = offsety + 25*scale
        end
    end
    
    dxSetBlendMode("blend")
    dxSetRenderTarget()
end

function updateTeam2RenderTarget()
    if not isElement(rtTeam2) or not TopRound.Data.Teams[2] then iprint('cant found team 2'); return end
    
    dxSetRenderTarget(rtTeam2, true)
    dxSetBlendMode("modulate_add")

    local team2 = TopRound.Data.Teams[2]
    local score2 = TopRound.Data.Teams[2].Score or 0
    local defenseName = TopRound.Data.Teams[2].Name or "Equipo 2"
    local world = WorldManager.instances[TopRound.Data.World]
    local colors = {
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or world.Teams[1].Color;
            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or world.Teams[2].Color;
        }

    local defenseColor = colors[2] or { 255, 255, 255 }; 
    
    dxDrawRectangle(0, rectH/7, rectW, rectH-rectH/7, tocolor(0, 0, 0, 150))
    dxDrawRectangle(0, 0, rectW, rectH/7, tocolor(defenseColor[1], defenseColor[2], defenseColor[3], 255))
    dxDrawTextAligned(defenseName:upper(), rectW + 10*scale, 0, _, _, tocolor(defenseColor[1], defenseColor[2], defenseColor[3], 255), 1, 'bankgothic', 'right', 'bottom', false, false, false, true, true)
    dxDrawTextAligned(tostring(score2), 0, 0, _, _, tocolor(defenseColor[1], defenseColor[2], defenseColor[3], 255), 1, 'bankgothic', 'left', 'bottom', false, false, false, true, true)
    
    if TopRound.Data.winner ~= 'draw' then  
        local label2 = TopRound.Data.isMatchSummary 
            and (TopRound.Data.winner == 2 and 'WON THE MATCH' or 'LOST THE MATCH')
            or (TopRound.Data.winner == 2 and 'WINNER' or 'LOSER')
        dxDrawText(label2, rectW/2, (rectH/7)/2, _, _, tocolor(255, 255, 255, 255), label2:find('MATCH') and 1 or math.max(1, math.floor(3*scale)), 'bankgothic', 'center', 'center', false, false, false, true, false)
    else
        dxDrawText('TIE', rectW/2, (rectH/7)/2, _, _, tocolor(255, 255, 255, 255), math.max(1, math.floor(3*scale)), 'bankgothic', 'center', 'center', false, false, false, true, false)
    end
    
    local offsetx2, offsety2 = 0, rectH/7
    dxDrawTextAligned('Name:', offsetx2+10*scale, offsety2+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, false, false, true, false)
    dxDrawTextAligned('Damage:', offsetx2+350*scale, offsety2+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Kills:', offsetx2+450*scale, offsety2+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Health:', offsetx2+560*scale, offsety2+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    
    local dmgx2 = offsetx2+350*scale - dxGetTextWidth('Damage:', 1, font_2)/2
    local killsx2 = offsetx2+450*scale - dxGetTextWidth('Kills:', 1, font_2)/2
    local hpx2 = offsetx2+560*scale - dxGetTextWidth('Health:', 1, font_2)/2
    offsety2 = offsety2 + 25*scale
    
    for k, v in pairs(TopRound.Data.stats or {}) do
        if v.team.id == 2 then
            dxDrawTextAligned(removeColorCodes(v.name or ""), offsetx2+10*scale, offsety2+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, false, false, true, false)
            dxDrawTextAligned(tostring(v.damage or 0), dmgx2, offsety2+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            dxDrawTextAligned(tostring(v.kills or 0), killsx2, offsety2+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            dxDrawTextAligned((v.health or 0) <= 0 and "Dead", hpx2, offsety2+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
            offsety2 = offsety2 + 25*scale
        end
    end
    
    dxSetBlendMode("blend")
    dxSetRenderTarget()
end

function updateFFARenderTarget()
    if not isElement(rtFFA) or not TopRound.Data.stats then return end

    dxSetRenderTarget(rtFFA, true)
    dxSetBlendMode("modulate_add")

    local headerColor = {255, 170, 0}

    dxDrawRectangle(0, rectH/7, rectW, rectH-rectH/7, tocolor(0, 0, 0, 150))
    dxDrawRectangle(0, 0, rectW, rectH/7, tocolor(headerColor[1], headerColor[2], headerColor[3], 255))
    dxDrawTextAligned('FREE FOR ALL', rectW/2, 0, _, _, tocolor(headerColor[1], headerColor[2], headerColor[3], 255), 1, 'bankgothic', 'center', 'bottom', false, false, false, true, true)

    if TopRound.Data.wintext and TopRound.Data.wintext ~= '' then
        dxDrawText(TopRound.Data.wintext, rectW/2, (rectH/7)/2, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'center', false, false, false, true, false)
    end

    local offsetx, offsety = 0, rectH/7
    dxDrawTextAligned('Name:', offsetx+10*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, false, false, true, false)
    dxDrawTextAligned('Damage:', offsetx+350*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Kills:', offsetx+450*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)
    dxDrawTextAligned('Health:', offsetx+560*scale, offsety+15*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'right', 'top', false, false, false, true, false)

    local dmgx = offsetx+350*scale - dxGetTextWidth('Damage:', 1, font_2)/2
    local killsx = offsetx+450*scale - dxGetTextWidth('Kills:', 1, font_2)/2
    local hpx = offsetx+560*scale - dxGetTextWidth('Health:', 1, font_2)/2
    offsety = offsety + 25*scale

    local sorted = {}
    for _, v in pairs(TopRound.Data.stats or {}) do
        table.insert(sorted, v)
    end
    table.sort(sorted, function(a, b) return (a.damage or 0) > (b.damage or 0) end)

    for _, v in ipairs(sorted) do
        dxDrawTextAligned(removeColorCodes(v.name or ""), offsetx+10*scale, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'left', 'top', false, false, false, true, false)
        dxDrawTextAligned(tostring(v.damage or 0), dmgx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
        dxDrawTextAligned(tostring(v.kills or 0), killsx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
        dxDrawTextAligned((v.health or 0) <= 0 and "Dead" or v.health, hpx, offsety+25*scale, _, _, tocolor(255, 255, 255, 255), 1, font_2, 'center', 'top', false, false, false, true, false)
        offsety = offsety + 25*scale
    end

    dxSetBlendMode("blend")
    dxSetRenderTarget()
end

function updateStatsRenderTarget()
    if not isElement(rtStats) then return end
    
    dxSetRenderTarget(rtStats, true)
    dxSetBlendMode("modulate_add")
    
    local panelTotalWidth = (rectW * 2) + ((screen.x/2 + 30*scale) - (screen.x/2 - rectW - 25*scale + rectW))
    local newRectHeight = rectH / 2

    dxDrawRectangle(0, 0, panelTotalWidth, newRectHeight, tocolor(0, 0, 0, 100))

    if TopRound.Data.wintext and TopRound.Data.wintext ~= "" then
        dxDrawTextAligned(tostring(TopRound.Data.wintext), panelTotalWidth/2, 50*scale, _, _, tocolor(255, 255, 255, 255), 1, font_1, 'center', 'top', false, false, false, true, true)
    end
    
    local mostDamagePlayer, damageValue, damageColor = getMostDamage(TopRound.Data.stats)
    local mostHPPlayer, hpValue, hpColor = getMostHP(TopRound.Data.stats)
    local mostKillsPlayer, killsValue, killsColor = getMostKills(TopRound.Data.stats)
    local totalTextHeight = 3 * 30 * scale
    local startTextY = (newRectHeight - totalTextHeight)/2 + 50*scale
    local textVerticalSpacing = 30 * scale
    local leftMargin = 20 * scale
    local function drawFormattedStat(text, playerName, value, color, y)
        if not playerName or not value then return end
        color = color or "#FFFFFF"
        local formattedText = text..": "..color..playerName.." #FFFFFF("..tostring(value)..")"
        dxDrawText(formattedText:gsub('#%x%x%x%x%x%x', ''), leftMargin + 1, (y - 1) + 1, nil, nil, tocolor(0, 0, 0, 255), 1, fonts.get( 'futura', 13*scale ), "left", "top", false, false, false, true)
        dxDrawShadowText(formattedText, leftMargin, y - 1, nil, nil, tocolor(255, 255, 255, 255), 1, fonts.get( 'futura', 13*scale ), "left", "top", false, false, false, true)
    end
    
    if mostDamagePlayer then
        drawFormattedStat("Most Damage", mostDamagePlayer, damageValue, damageColor, startTextY)
        startTextY = startTextY + textVerticalSpacing
    end
    
    if mostHPPlayer then
        drawFormattedStat("Most Health", mostHPPlayer, hpValue, hpColor, startTextY)
        startTextY = startTextY + textVerticalSpacing
    end
    
    if mostKillsPlayer then
        drawFormattedStat("Most Kills", mostKillsPlayer, killsValue, killsColor, startTextY)
    end
    
    local elapsedTime = "0:00.00"
    elapsedTime = formatTimeWithDecimals(TopRound.Data.roundDuration - TopRound.Data.roundLeft)

    if TopRound.Data.isMatchSummary then
        -- Match summary: no time info, show match label
        local matchLabel = "MATCH SUMMARY"
        dxDrawTextAligned(matchLabel, panelTotalWidth/2, newRectHeight - 25 * scale, _, _, tocolor(255, 215, 0, 255), 1, fonts.get( 'futura', 13*scale ), "center", "bottom", false, false, false, false, true)
    else
        local timeText = "Time left: "..(formatTimeWithDecimals(TopRound.Data.roundLeft) or "0:00.00")  
        local timeX = panelTotalWidth - 20 * scale
        local timeY = newRectHeight - 20 * scale

        dxDrawTextAligned(timeText, timeX, timeY, _, _, tocolor(255, 255, 255, 255), 1, fonts.get( 'futura', 13*scale ), "right", "bottom", false, false, false, false, true)

        local self = WorldManager.instances[TopRound.Data.World]
        local mapInfo = self.MapAssets and self.MapAssets.ResourceInfo or false; 
        local modeName = self.MapManager.CurrentMode; 
        local mapName = mapInfo and mapInfo.name or 'Unknown Map'; 
        modeName = modeName:gsub("^%l", string.upper)
        local mapText = modeName .. " map: " .. mapName
        local elapsedText = "Time elapsed: "..elapsedTime
        local elapsedY = timeY - 20 * scale
        local mapTextY = elapsedY - 20 * scale
        
        dxDrawTextAligned(mapText, timeX, mapTextY -20, _, _, tocolor(255, 255, 255, 255), 1, fonts.get( 'futura', 13*scale ), "right", "bottom", false, false, false, false, true)
        dxDrawTextAligned(elapsedText, timeX, elapsedY -10, _, _, tocolor(255, 255, 255, 255), 1, fonts.get( 'futura', 13*scale ), "right", "bottom", false, false, false, false, true)
    end
    dxSetBlendMode("blend")
    dxSetRenderTarget()
    
end

function Map.Render()
    if( ( not TopRound.isActive ) and ( not TopRound.isHiding ) ) then return end; 
    
    if not isElement(rtTeam1) or not isElement(rtTeam2) or not isElement(rtStats) or not isElement(rtFFA) then
        createRenderTargets()
    end

    local isFFA = TopRound.Data and TopRound.Data.freeForAll
    
    if rtNeedsUpdate then
        if isFFA then
            updateFFARenderTarget()
        else
            updateTeam1RenderTarget()
            updateTeam2RenderTarget()
        end
        updateStatsRenderTarget()
        setTimer( function ( ) rtNeedsUpdate = false end, 250,1  ) 
    end
    
    local progress
    if TopRound.isHiding and hideAnimationStartTime then
        progress = 1 - easeOutQuad(interpolateProgress(hideAnimationStartTime, animationDuration))
        if progress <= 0 then
            TopRound.isActive = false
            TopRound.isHiding = false
            return
        end
    else 
        progress = easeOutQuad(interpolateProgress(animationStartTime, animationDuration)) 
    end

    if isFFA then
        local ffaW = rectW + 20*scale
        local ffaFinalX = screen.x/2 - ffaW/2
        local ffaInitialY = -rectH - 50*scale
        local ffaFinalY = screen.y/2 - rectH/heightReductionFactor/2
        local ffaCurrentY = TopRound.isHiding and (ffaFinalY + (ffaInitialY - ffaFinalY) * (1-progress)) or (ffaInitialY + (ffaFinalY - ffaInitialY) * progress)

        if isElement(rtFFA) then
            dxDrawImage(ffaFinalX, ffaCurrentY, ffaW, rectH, rtFFA, 0, 0, 0, tocolor(255, 255, 255, 255 * progress), false)
        end

        if progress > 0.3 or not TopRound.isHiding then
            local panelTotalWidth = (rectW * 2) + ((screen.x/2 + 30*scale) - (screen.x/2 - rectW - 25*scale + rectW))
            local offsetx3 = (screen.x - panelTotalWidth) / 2
            local statsFinalY = ffaFinalY + rectH + 5
            local statsInitialY = screen.y + 100*scale + 5
            local statsCurrentY = TopRound.isHiding and (statsFinalY + (statsInitialY - statsFinalY) * (1-progress)) or (statsInitialY + (statsFinalY - statsInitialY) * progress)
            if isElement(rtStats) then
                dxDrawImage(offsetx3, statsCurrentY, panelTotalWidth, rectH / 2, rtStats, 0, 0, 0, tocolor(255, 255, 255, 255 * progress))
            end
        end
    else
        local team1FinalX = screen.x/2 - rectW - 25*scale
        local team1InitialX = -rectW - 50*scale
        local team1CurrentX = TopRound.isHiding and (team1FinalX - (team1FinalX - team1InitialX) * (1-progress)) or (team1InitialX + (team1FinalX - team1InitialX) * progress)
        
        local team2FinalX = screen.x/2 + 30*scale
        local team2InitialX = screen.x + 50*scale
        local team2CurrentX = TopRound.isHiding and (team2FinalX - (team2FinalX - team2InitialX) * (1-progress)) or (team2InitialX + (team2FinalX - team2InitialX) * progress)
        
        if TopRound.Data.Teams[1] and TopRound.Data.Teams[1].Name and isElement(rtTeam1) then
            dxDrawImage(team1CurrentX, screen.y/2-rectH/heightReductionFactor/2, rectW + 10*scale, rectH, rtTeam1, 0, 0, 0, tocolor(255, 255, 255, 255 * progress),false)
        end
        
        if TopRound.Data.Teams[2] and TopRound.Data.Teams[2].Name and isElement(rtTeam2) then
            dxDrawImage(team2CurrentX - 10*scale, screen.y/2-rectH/heightReductionFactor/2, rectW + 20*scale, rectH, rtTeam2, 0, 0, 0, tocolor(255, 255, 255, 255 * progress),false)
        end
        
        if progress > 0.3 or not TopRound.isHiding then
            local panelTotalWidth = (rectW * 2) + (team2FinalX - (team1FinalX + rectW))
            local offsetx3 = (screen.x - panelTotalWidth) / 2 
            local statsFinalY = screen.y/2 - rectH/heightReductionFactor/2 + (rectH - rectH/7) + 100*scale + 5
            local statsInitialY = screen.y + 100*scale + 5
            local statsCurrentY = isHiding and (statsFinalY + (statsInitialY - statsFinalY) * (1-progress)) or (statsInitialY + (statsFinalY - statsInitialY) * progress)
            
            if isElement(rtStats) then
                dxDrawImage(offsetx3, statsCurrentY, panelTotalWidth, rectH / 2, rtStats, 0, 0, 0, tocolor(255, 255, 255, 255 * progress))
            end
        end
    end
end


addEventHandler("onClientResourceStart", resourceRoot, function()
    createRenderTargets()
end)

addEventHandler("onClientRestore", root, function()
    createRenderTargets()
end)
setTimer(Map.Render, 0,0)


function TopRound.show ( worldID,  stats, winner, wintext, freeForAll )
    if( TopRound.isActive ) then 
        return false; 
    end

    TopRound.Data   = { }; 
    TopRound.Data.stats = stats; 
    TopRound.Data.winner = winner and type(winner) == 'table' and winner.id or winner;  
    TopRound.Data.Teams       = {};
    TopRound.Data.wintext = wintext; 
    TopRound.Data.TeamsBySide = {}; 
    TopRound.Data.isMatchSummary = false;
    TopRound.Data.freeForAll = freeForAll or false;
    for k, v in pairs( WorldManager.instances[worldID].Teams ) do 
        if( tonumber( v.Side ) ) then 
            TopRound.Data.Teams[k] = v;
            TopRound.Data.TeamsBySide[tonumber( v.Side )] = v;
        end
    end
    TopRound.Data.World = worldID; 
    TopRound.Data.roundLeft = WorldManager.instances[worldID].roundEnding and WorldManager.instances[worldID].roundEnding.roundDuration or 0; 
    TopRound.Data.roundDuration = WorldManager.instances[worldID].roundEnding and WorldManager.instances[worldID].roundEnding.maxDuration or 0; 
    animationStartTime = getTickCount( ); 
    
    TopRound.isHiding = false; 
    TopRound.isActive = true; 

    manualShow = false
    setTimer( function ( ) TopRound.hide( ) end, topRoundDuration, 1 )
    rtNeedsUpdate = true; 
    
end

function TopRound.showFromHistory( roundIndex )
    if( TopRound.isActive ) then 
        return false; 
    end
    local entry = TopRound.History[roundIndex]
    if not entry then return false end

    local worldID = entry.worldID
    if not WorldManager.instances[worldID] then return false end

    TopRound.Data = {}
    TopRound.Data.stats = entry.stats
    TopRound.Data.winner = entry.winner
    TopRound.Data.wintext = entry.wintext
    TopRound.Data.Teams = entry.teams
    TopRound.Data.TeamsBySide = entry.teamsBySide
    TopRound.Data.World = worldID
    TopRound.Data.roundLeft = entry.roundLeft
    TopRound.Data.roundDuration = entry.roundDuration
    TopRound.Data.isMatchSummary = false
    TopRound.Data.freeForAll = entry.freeForAll or false

    animationStartTime = getTickCount()
    TopRound.isHiding = false
    TopRound.isActive = true
    manualShow = true
    rtNeedsUpdate = true
end

function TopRound.showMatchSummary( worldID, matchData )
    if( TopRound.isActive ) then 
        return false; 
    end
    if not WorldManager.instances[worldID] then return false end

    TopRound.Data = {}
    TopRound.Data.stats = matchData.playerStats
    TopRound.Data.winner = matchData.winner
    TopRound.Data.wintext = matchData.wintext or (matchData.winnerName .. " WON THE MATCH!")
    TopRound.Data.Teams = {}
    TopRound.Data.TeamsBySide = {}
    TopRound.Data.isMatchSummary = true

    for k, v in pairs( WorldManager.instances[worldID].Teams ) do 
        if( tonumber( v.Side ) ) then 
            TopRound.Data.Teams[k] = v
            TopRound.Data.TeamsBySide[tonumber( v.Side )] = v
        end
    end
    TopRound.Data.World = worldID
    TopRound.Data.roundLeft = 0
    TopRound.Data.roundDuration = 0

    -- Save match summary for /showagain
    TopRound.MatchHistory = {
        stats = deepCopy(matchData.playerStats),
        winner = matchData.winner,
        wintext = TopRound.Data.wintext,
        teams = deepCopy(TopRound.Data.Teams),
        teamsBySide = deepCopy(TopRound.Data.TeamsBySide),
        worldID = worldID,
    }

    animationStartTime = getTickCount()
    TopRound.isHiding = false
    TopRound.isActive = true
    manualShow = false
    setTimer( function ( ) TopRound.hide( ) end, topRoundDuration + 2000, 1 )
    rtNeedsUpdate = true
end

function TopRound.showMatchFromHistory()
    if( TopRound.isActive ) then return false end
    if not TopRound.MatchHistory then return false end

    local entry = TopRound.MatchHistory
    if not WorldManager.instances[entry.worldID] then return false end

    TopRound.Data = {}
    TopRound.Data.stats = entry.stats
    TopRound.Data.winner = entry.winner
    TopRound.Data.wintext = entry.wintext
    TopRound.Data.Teams = entry.teams
    TopRound.Data.TeamsBySide = entry.teamsBySide
    TopRound.Data.World = entry.worldID
    TopRound.Data.roundLeft = 0
    TopRound.Data.roundDuration = 0
    TopRound.Data.isMatchSummary = true

    animationStartTime = getTickCount()
    TopRound.isHiding = false
    TopRound.isActive = true
    manualShow = true
    rtNeedsUpdate = true
end

function TopRound.hide( )
    if( TopRound.isActive and ( not TopRound.isHiding ) ) then 
        TopRound.isHiding = true; 
        hideAnimationStartTime = getTickCount( ); 
    end
end

-- Backspace to dismiss when manually shown
bindKey('backspace', 'down', function()
    if TopRound.isActive and manualShow then
        TopRound.hide()
    end
end)

-- /showagain: show last round (or last match summary if match just ended)
addCommandHandler('showagain', function()
    if TopRound.isActive then return end
    -- If there's a match summary, show that
    if TopRound.MatchHistory then
        TopRound.showMatchFromHistory()
        return
    end
    -- Otherwise show last round
    local lastIndex = #TopRound.History
    if lastIndex > 0 then
        TopRound.showFromHistory(lastIndex)
    else
        outputChatBox('No round history available.', 255, 100, 100)
    end
end)

-- /showround [number]: show a specific round from history (match only)
addCommandHandler('showround', function(_, roundStr)
    if TopRound.isActive then return end
    local roundNum = tonumber(roundStr)
    if not roundNum then
        outputChatBox('Usage: /showround [round number]', 255, 200, 100)
        return
    end
    if roundNum < 1 or roundNum > #TopRound.History then
        outputChatBox('Round ' .. tostring(roundNum) .. ' not found. Available: 1-' .. tostring(#TopRound.History), 255, 100, 100)
        return
    end
    TopRound.showFromHistory(roundNum)
end)

-- Save round data to history (called from WorldManager on every round end)
function TopRound.saveRoundToHistory( worldID, roundEndData )
    if not worldID or not WorldManager.instances[worldID] then return end
    if roundEndData.no_effect then return end

    local teams = {}
    local teamsBySide = {}
    for k, v in pairs( WorldManager.instances[worldID].Teams ) do 
        if( tonumber( v.Side ) ) then 
            teams[k] = v
            teamsBySide[tonumber( v.Side )] = v
        end
    end

    local winner = roundEndData.winner and type(roundEndData.winner) == 'table' and roundEndData.winner.id or roundEndData.winner

    local roundNumber = #TopRound.History + 1
    TopRound.History[roundNumber] = {
        stats = deepCopy(roundEndData.playerStats),
        winner = winner,
        wintext = roundEndData.wintext,
        teams = deepCopy(teams),
        teamsBySide = deepCopy(teamsBySide),
        worldID = worldID,
        roundLeft = roundEndData.roundDuration or 0,
        roundDuration = roundEndData.maxDuration or 0,
        freeForAll = roundEndData.freeForAll or false,
    }
end












