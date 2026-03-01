local PREDEFINED_COLORS = {
    white   = tocolor(255,255,255,255),
    black   = tocolor(0,0,0,255),
    red     = tocolor(255,0,0,255),
    green   = tocolor(0,255,0,255),
    blue    = tocolor(0,0,255,255),
    transparent = tocolor(0,0,0,0),
    -- agrega los que uses seguido
    primary = tocolor(30,144,255,255),
    accent  = tocolor(255,165,0,255),
}

local function extractColor(value)
    -- Si es número (resultado de tocolor)
    if type(value) == "number" then
        -- MTA tocolor devuelve BGRA, no RGBA
        local b = bitExtract(value, 0, 8) or 0
        local g = bitExtract(value, 8, 8) or 0
        local r = bitExtract(value, 16, 8) or 0
        local a = bitExtract(value, 24, 8) or 255
        local hex = string.format("#%02x%02x%02x", r, g, b)
        local alpha = (a / 255)
        return hex, alpha
    end

    -- Si es tabla {r,g,b,a} o {r,g,b}
    if type(value) == "table" then
        local r = value[1] or 0
        local g = value[2] or 0
        local b = value[3] or 0
        local a = value[4] or 255
        local hex = string.format("#%02x%02x%02x", r, g, b)
        local alpha = (a / 255)
        return hex, alpha
    end

    -- Si es string (hex o nombre)
    if type(value) == "string" then
        local s = value:lower()
        -- nombre predefinido
        if PREDEFINED_COLORS[s] then
            return extractColor(PREDEFINED_COLORS[s])
        end
        -- hex #rgb or #rrggbb
        local hex = s:match("^#?([0-9a-fA-F]+)$")
        if hex then
            if #hex == 3 then
                -- expand #abc -> #aabbcc
                local r = tonumber(hex:sub(1,1) .. hex:sub(1,1), 16)
                local g = tonumber(hex:sub(2,2) .. hex:sub(2,2), 16)
                local b = tonumber(hex:sub(3,3) .. hex:sub(3,3), 16)
                return string.format("#%02x%02x%02x", r, g, b), 1.0
            elseif #hex == 6 then
                local r = tonumber(hex:sub(1,2), 16)
                local g = tonumber(hex:sub(3,4), 16)
                local b = tonumber(hex:sub(5,6), 16)
                return string.format("#%02x%02x%02x", r, g, b), 1.0
            end
        end
    end

    -- Fallback seguro: blanco opaco
    return "#ffffff", 1.0
end

-- Aseguramos que svg1.cache exista
local svg1 = {}
svg1.cache = svg1.cache or {}

-- Función principal con soporte para tocolor, nombres y hex
local gradientRectangleIMG = function(params)
    params = params or {}

    -- defaults seguros
    local width       = tonumber(params.width)  or 100
    local height      = tonumber(params.height) or 40
    local colors      = params.colors or { PREDEFINED_COLORS.primary, PREDEFINED_COLORS.accent }
    local radius      = params.radius or 0
    local radiusTopLeft = tonumber(params.radiusTopLeft) or radius
    local radiusTopRight = tonumber(params.radiusTopRight) or radius
    local radiusBottomLeft = tonumber(params.radiusBottomLeft) or radius
    local radiusBottomRight = tonumber(params.radiusBottomRight) or radius
    local borderWidth = params.borderWidth or 0
    local borderColor = params.borderColor or colors[#colors]
    local gradientType = (params.gradientType or "linear"):lower()  -- "linear" o "radial"
    local direction    = (params.direction or "top"):lower()
    local radialCX     = tonumber(params.radialCenterX) or 0.5
    local radialCY     = tonumber(params.radialCenterY) or 0.5
    local blurRadius   = tonumber(params.blur) or 0           -- si luego agregás filtro blur
    local globalOpacity= tonumber(params.opacity) or 1.0

    -- normalizar colors a tabla
    if type(colors) ~= "table" then
        colors = { colors }
    end
    if #colors == 0 then
        colors = { PREDEFINED_COLORS.primary, PREDEFINED_COLORS.accent }
    end

    -- cache key robusto (incluye si hay blur/opacidad)
    local colorKeys = {}
    for i, c in ipairs(colors) do
        local ck = tostring(c)
        table.insert(colorKeys, ck)
    end
    local cacheKey = table.concat({
        width, height,
        table.concat(colorKeys, ","),
        radiusTopLeft, radiusTopRight, radiusBottomLeft, radiusBottomRight, borderWidth,
        tostring(borderColor),
        gradientType, direction, radialCX, radialCY,
        blurRadius, globalOpacity
    }, "_")

    if svg1.cache[cacheKey] then
        return svg1.cache[cacheKey]
    end

    -- stops: convertir cada color usando extractColor (maneja tocolor)
    local stops = {}
    for i, color in ipairs(colors) do
        local colorStr, alpha = extractColor(color)
        local offset = 0
        if #colors > 1 then
            offset = (i - 1) / (#colors - 1)
        end
        -- multiplicamos alpha por globalOpacity
        local finalAlpha = (alpha or 1.0) * globalOpacity
        table.insert(stops, string.format(
            '<stop offset="%.2f" style="stop-color:%s;stop-opacity:%.2f"/>',
            offset, colorStr, finalAlpha
        ))
    end

    -- border color
    local borderStr, borderAlpha = extractColor(borderColor)
    borderAlpha = borderAlpha or 1.0

    local bWidth = borderWidth
    local rtl = radiusTopLeft
    local rtr = radiusTopRight
    local rbl = radiusBottomLeft
    local rbr = radiusBottomRight

    -- direccion linear map (x1,y1,x2,y2)
    local dirMap = {
        ["top"]          = {0,0, 0,1},
        ["bottom"]       = {0,1, 0,0},
        ["left"]         = {0,0, 1,0},
        ["right"]        = {1,0, 0,0},
        ["top-left"]     = {0,0, 1,1},
        ["top-right"]    = {1,0, 0,1},
        ["bottom-left"]  = {0,1, 1,0},
        ["bottom-right"] = {1,1, 0,0}
    }
    local gx1, gy1, gx2, gy2 = unpack(dirMap[direction] or dirMap["top"])

    -- Crear tag de gradiente según tipo
    local gradientTag = ""
    if gradientType == "radial" then
        -- radial: cx, cy en unidades relativas (0-1), r = 1 para cubrir
        gradientTag = string.format([[
        <radialGradient id="grad" cx="%.2f" cy="%.2f" r="1" gradientUnits="objectBoundingBox">
            %s
        </radialGradient>]], radialCX, radialCY, table.concat(stops, "\n            "))
    else
        gradientTag = string.format([[
        <linearGradient id="grad" x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" gradientUnits="objectBoundingBox">
            %s
        </linearGradient>]], gx1, gy1, gx2, gy2, table.concat(stops, "\n            "))
    end

    -- (Opcional) agregar filtro blur si blurRadius > 0
    local filterTag = ""
    if blurRadius and blurRadius > 0 then
        -- gaussian blur en SVG: stdDeviation controla el radio
        filterTag = string.format([[
        <filter id="gblur"><feGaussianBlur stdDeviation="%.2f" /></filter>]], blurRadius)
    end

    local x = bWidth
    local y = bWidth
    local w = width - bWidth * 2
    local h = height - bWidth * 2

    local pathData = string.format(
        "M %f,%f " ..
        "L %f,%f Q %f,%f %f,%f " ..
        "L %f,%f Q %f,%f %f,%f " ..
        "L %f,%f Q %f,%f %f,%f " ..
        "L %f,%f Q %f,%f %f,%f Z",
        x + rtl, y,
        x + w - rtr, y, x + w, y, x + w, y + rtr,
        x + w, y + h - rbr, x + w, y + h, x + w - rbr, y + h,
        x + rbl, y + h, x, y + h, x, y + h - rbl,
        x, y + rtl, x, y, x + rtl, y
    )

    local rawSvgData = string.format([[
<svg width="%d" height="%d" xmlns="http://www.w3.org/2000/svg" version="1.1">
    <defs>
        %s
        %s
    </defs>
    <path d="%s"
          fill="url(#grad)"
          %s
          stroke="%s"
          stroke-opacity="%.2f"
          stroke-width="%d" />
</svg>]],
        width, height,
        filterTag,
        gradientTag,
        pathData,
        (blurRadius and blurRadius > 0) and 'filter="url(#gblur)"' or '',
        borderStr, borderAlpha, bWidth
    )

    local temp_svg = svgCreate(width, height, rawSvgData)
    svg1.cache[cacheKey] = temp_svg
    return temp_svg
end

-- wrapper draw
local gradientRectangle = function(params)
    params = params or {}
    -- defaults para evitar nil en dxDrawImage
    local x = tonumber(params.x) or 0
    local y = tonumber(params.y) or 0
    local width = tonumber(params.width) or 100
    local height = tonumber(params.height) or 40
    local postGUI = params.postGUI

    -- asegurar que params tenga width/height para la IMG
    params.width = width
    params.height = height

    local temp_svg = gradientRectangleIMG(params)
    if temp_svg then
        dxDrawImage(x, y, width, height, temp_svg, 0, 0, 0, tocolor(255,255,255,255), postGUI)
    end
end
local roundedRectangleIMG = function (width, height, ratio, color1, borderWidth, color2)
    local cacheKey = table.concat({width, height, ratio, color1, borderWidth or 0, color2 or color1}, "_")
    if svg1.cache[cacheKey] then
        return svg1.cache[cacheKey] 
    end


    local color1Hex, alpha1 = extractColor(color1)
    local color2Hex, alpha2 = extractColor(color2 or color1)

    local rawSvgData = string.format([[
        <svg width="%s" height="%s">
            <rect x="0.5" y="0.5" rx="%s" ry="%s" width="%s" height="%s"
            fill="%s" fill-opacity="%s" stroke="%s" stroke-width="%s" stroke-opacity="%s" />
        </svg>
    ]], width+0.5, height+0.5, ratio, ratio, width-0.5, height-0.5,
        color1Hex, alpha1, color2Hex, borderWidth or 0, alpha2)

    local temp_svg = svgCreate(width, height, rawSvgData)
    svg1.cache[cacheKey] = temp_svg
    return temp_svg
end

local roundedRectangle = function (x, y, width, height, radius, color, borderWidth, borderColor, postGUI)
    local temp_svg = roundedRectangleIMG(width, height, radius, color, borderWidth, borderColor)
    if temp_svg then
        dxDrawImage(x, y, width, height, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
    end
end

local button = function (text, x, y, width, height, ratio, color1, borderWidth, color2, bghover, strokeHover, fn)
    local hover = mouse.isInPosition(x, y, width, height)
    local bgColor = hover and (bghover or color1) or color1
    local strokeColor = hover and (strokeHover or color2) or color2

    gradientRectangle{
        x = x,
        y = y,
        width = width,
        height = height,
        radius = ratio,
        colors = { bgColor, bgColor },
        borderWidth = borderWidth,
        borderColor = strokeColor, 
        postGUI = true
    }

    dxDrawText((text.text), x, y, x+width, y+height, 
        text.color or tocolor(255, 255, 255, 255), 
        text.scale or 1, 
        text.font or 'default', 
        'center', 'center', false, false, true 
    )
    
    if ( fn ) then  
        mouse.onClick(x, y, width, height, fn or function() end)
    end
end



classWindow = {
    size = Vector2( 900, 600 ) * scale;
}
classWindow.position = ( screen - classWindow.size ) / 2
classWindow.visible = false;


OutsideZoneTimer = {}

-- Shader y textura para las líneas 3D
local lineShader = nil
local lineTexture = nil

local function initializeShaders()
    if not lineShader then
        lineShader = dxCreateShader("shaders/line.fx")
        lineTexture = dxCreateTexture(32, 32)

        if lineShader and lineTexture then
            local pixels = dxGetTexturePixels(lineTexture)
            -- Llenar toda la textura de blanco
            for x = 0, 31 do
                for y = 0, 31 do
                    dxSetPixelColor(pixels, x, y, 255, 255, 255, 255)
                end
            end
            dxSetTexturePixels(lineTexture, pixels)
            dxSetShaderValue(lineShader, "gTexture", lineTexture)
            outputDebugString("[ClanWar] Shader y textura inicializados correctamente")
        else
            outputDebugString("[ClanWar] Error al crear shader o textura", 1)
        end
    end
end

local function draw3DBox(x, y, w, h, wallHeight, r, g, b, a)
    if not lineShader or not lineTexture then return end

    local z = -50
    local color = tocolor(r, g, b, a)
    local heightTop = z + wallHeight
    local heightBottom = z

    local cx1, cy1 = x + w/2, y
    dxDrawMaterialLine3D(
        cx1, cy1, heightTop,
        cx1, cy1, heightBottom,
        lineShader, w, color, false,
        cx1, cy1 - 1, (heightTop + heightBottom) / 2  
    )

    local cx2, cy2 = x + w/2, y + h
    dxDrawMaterialLine3D(
        cx2, cy2, heightTop,
        cx2, cy2, heightBottom,
        lineShader, w, color, false,
        cx2, cy2 + 1, (heightTop + heightBottom) / 2  
    )


    local cx3, cy3 = x, y + h/2
    dxDrawMaterialLine3D(
        cx3, cy3, heightTop,
        cx3, cy3, heightBottom,
        lineShader, h, color, false,
        cx3 - 1, cy3, (heightTop + heightBottom) / 2 
    )

    local cx4, cy4 = x + w, y + h/2
    dxDrawMaterialLine3D(
        cx4, cy4, heightTop,
        cx4, cy4, heightBottom,
        lineShader, h, color, false,
        cx4 + 1, cy4, (heightTop + heightBottom) / 2
    )
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    initializeShaders()
end)



function table.size( tab)
    local length = 0
    for _ in pairs(tab) do length = length + 1 end
    return length
end
-- addEvent('Clanwar>UpdateMatch', true)
-- addEventHandler('Clanwar>UpdateMatch', root, function(data)
--     Match = data
--     if( table.size( data ) <= 0 ) then 
--         if( OutsideZoneTimer and OutsideZoneTimer.timer and isTimer( OutsideZoneTimer.timer ) ) then 
--             killTimer( OutsideZoneTimer.timer); 
--         end
--     end
--     for k, v in pairs(Match.timers or { }) do
--         if tonumber(v) and v > 0 then
--             Match.timers[k] = setTimer(function() end, v, 1)
--         else
--             Match.timers[k] = nil
--         end
--     end
-- end)

addEvent('onBattlegroundUpdateClasses', true)
addEventHandler('onBattlegroundUpdateClasses', root, function(data)
    local data = getClientWorld( ); 
    data.classes = data
end)

addEvent('onBattlegroundRequestOpenPanel', true)
addEventHandler('onBattlegroundRequestOpenPanel', root, function()
    local world = getClientWorld()
    if world and world.MapManager then
        world.MapManager.RoundState = 'startingMap'
    end
    if not classWindow.visible then
        classWindow.visible = true
        showCursor(true)
    end
end)

addEvent('onBattlegroundClassSelectionResponse', true)
addEventHandler('onBattlegroundClassSelectionResponse', root, function(success, message)
    if success then
        classWindow.visible = false
        showCursor(false)
        if( message ) then 
            outputChatBox('[ClanWar] ' .. message, 0, 255, 0)
        end 
    else
        message = message or 'Error'
        outputChatBox('[ClanWar] ' .. message, 255, 0, 0)
        if message:find('no estas en') or message:find('cerrado') then
            classWindow.visible = false
            showCursor(false)
        end
    end
end)


local Classes = {
        {
            name = "Assault",
            icon = 'assault', 
            description = "Balanced class with moderate health and speed.",
            equipment = {
                {
                    name = 'M4',
                    type = 'PRIMARY'
                },
                {
                    name = 'Desert Eagle',
                    type = 'SECONDARY'
                }, 
                {
                    name = 'Granade',
                    type = 'GADGET' 
                }
            }
        },
        {
            name = "Sniper",
            icon = 'sniper',
            description = "High damage from long range but low health.",
            equipment = {
                {
                    name = 'Sniper',
                    type = 'PRIMARY'
                },
                {
                    name = 'MP5',
                    type = 'SECONDARY'
                },
                {
                    name = 'Desert Eagle',
                    type = 'SECONDARY'
                }, 
            }
        },
        {
            name = "Medic",
            icon = 'medic',
            description = "Can heal teammates but has lower damage output.",
            equipment = {
                {
                    name = 'AK-47',
                    type = 'PRIMARY'
                },
                {
                    name = 'MP5',
                    type = 'SECONDARY'
                },
                {
                    name = 'SPRAYCAN',
                    type = 'GADGET'
                }, 
                {
                    name = 'TEARGAS',
                    type = 'GADGET'
                }, 
                
            }
        }, 
        { 
            name = "Engineer",
            icon = 'engineer',
            description = "Rocket launcher.",
            equipment = {
                {
                    name = 'AK-47',
                    type = 'PRIMARY'
                },
                {
                    name = 'Shotgun',
                    type = 'SECONDARY'
                },
                {
                    name = 'RPG',
                    type = 'SECONDARY'
                }, 
    
                {      
                    name = 'MINES',
                    type = 'SECONDARY'
                }, 
            }
        }
}

selectedClass = 1;

ClassesConfig = { 
    icons = {
        engineer = svgCreate(
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-wrench-icon lucide-wrench"><path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.106-3.105c.32-.322.863-.22.983.218a6 6 0 0 1-8.259 7.057l-7.91 7.91a1 1 0 0 1-2.999-3l7.91-7.91a6 6 0 0 1 7.057-8.259c.438.12.54.662.219.984z"/></svg>
            ]]    
        ),
        assault = svgCreate( 
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-shield-icon lucide-shield"><path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/></svg>
            ]]
        ), 
        medic = svgCreate( 
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-plus-icon lucide-plus"><path d="M5 12h14"/><path d="M12 5v14"/></svg>
            ]]
        ), 
        sniper = svgCreate( 
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-crosshair-icon lucide-crosshair"><circle cx="12" cy="12" r="10"/><line x1="22" x2="18" y1="12" y2="12"/><line x1="6" x2="2" y1="12" y2="12"/><line x1="12" x2="12" y1="6" y2="2"/><line x1="12" x2="12" y1="22" y2="18"/></svg>
            ]]
        ), 
        weapon = svgCreate( 
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#983d3dff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-swords-icon lucide-swords"><polyline points="14.5 17.5 3 6 3 3 6 3 17.5 14.5"/><line x1="13" x2="19" y1="19" y2="13"/><line x1="16" x2="20" y1="16" y2="20"/><line x1="19" x2="21" y1="21" y2="19"/><polyline points="14.5 6.5 18 3 21 3 21 6 17.5 9.5"/><line x1="5" x2="9" y1="14" y2="18"/><line x1="7" x2="4" y1="17" y2="20"/><line x1="3" x2="5" y1="19" y2="21"/></svg>
            ]]
        ), 
        gadget = svgCreate( 
            512, 512, 
            [[
                <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="#983d3dff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-spray-can-icon lucide-spray-can"><path d="M3 3h.01"/><path d="M7 5h.01"/><path d="M11 7h.01"/><path d="M3 7h.01"/><path d="M7 9h.01"/><path d="M3 11h.01"/><rect width="4" height="4" x="15" y="5"/><path d="m19 9 2 2v10c0 .6-.4 1-1 1h-6c-.6 0-1-.4-1-1V11l2-2"/><path d="m13 14 8-2"/><path d="m13 19 8-2"/></svg>
            ]]
        )

    }
}



setTimer(function()
    local data = getClientData( )
    local world = getClientWorld( ); 
    if( not world ) then return end; 
    local roundState = world.MapManager.RoundState
    if roundState ~= 'started' and roundState ~= 'startingMap' and roundState ~= 'countdown' then 
        if classWindow.visible then
            classWindow.visible = false
            showCursor(false)
        end
    end 
    if world and world.id and data.world and data.world.id and data.world.data and data.world.data.state and data.world.data.state == 'alive' then
        local mapAssets = world.MapAssets; 
        local boundings = mapAssets and mapAssets.ColShapes and mapAssets.ColShapes[1]
        if boundings and isElement(boundings) then
            local colX, colY = getElementPosition(boundings)
            local colW, colH = getColShapeSize(boundings)
            draw3DBox(colX, colY, colW, colH, 200, 255, 0, 0, 150)
        end


        -- if Match.safeZone and Match.safeZone.colshape and isElement(Match.safeZone.colshape) then
        --     local szX, szY = getElementPosition(Match.safeZone.colshape)
        --     local szW, szH = getColShapeSize(Match.safeZone.colshape)
        --     draw3DBox(szX, szY, szW, szH, 180, 255, 255, 255, 100)
        -- end


        -- if world.MapManager.RoundState == 'waiting' and playerData.spawnpoint then
        --     local sx, sy, sz = playerData.spawnpoint[1], playerData.spawnpoint[2], playerData.spawnpoint[3]
        --     local spawnRadius = 20
        --     draw3DBox(sx - spawnRadius, sy - spawnRadius, spawnRadius * 2, spawnRadius * 2, 500, 0, 255, 255, 150)
        -- end
        local timers = WorldManager.timers

        if isTimer(timers['closing']) then
            local time = math.floor(getTimerDetails(timers['closing']) / 1000) + 1
            dxDrawText(
                'THE ZONE IS CLOSING',
                screen.x / 2 + 1, 100 * scale + 1,
                _, _, tocolor(0, 0, 0), 1, fonts.get('bold', 15 * scale), 'center'
            )
            dxDrawText(
                'THE ZONE IS CLOSING',
                screen.x / 2, 100 * scale,
                _, _, tocolor(255, 255, 255), 1, fonts.get('bold', 15 * scale), 'center'
            )
        end

        if isTimer(timers['startClose']) then
            local time = math.floor(getTimerDetails(timers['startClose']) / 1000) + 1
            dxDrawText(
                'The zone will close in ' .. tostring(time),
                screen.x / 2 + 1, 100 * scale + 1,
                _, _, tocolor(0, 0, 0), 1, fonts.get('bold', 15 * scale), 'center'
            )
            dxDrawText(
                'The zone will close in ' .. tostring(time),
                screen.x / 2, 100 * scale,
                _, _, tocolor(255, 255, 255), 1, fonts.get('bold', 15 * scale), 'center'
            )
        end
        local bound = world.MapAssets and world.MapAssets.ColShapes or world.MapAssets or false 
        if boundings and isElement(boundings) then
            local isInSafe = isElementWithinColShape(localPlayer, boundings)

            if not isInSafe then
                dxDrawRectangle(0, 0, screen.x, screen.y, tocolor(255, 0, 0, 50))

                if not isTimer(OutsideZoneTimer.timer) then
                    OutsideZoneTimer.timer = setTimer(
                        function()
                            local data = getClientData( )
                            local world = getClientWorld( ); 

                            if world and world.id and data.world and data.world.id and data.world.data and data.world.data.state and data.world.data.state == 'alive' then
    
                                local currentLap = world.map and world.map.currentLap or 1
                                local damagePerSecond = currentLap * 2

                                local currentHealth = getElementHealth(localPlayer)
                                local newHealth = math.max(0, currentHealth - damagePerSecond)

                                setElementHealth(localPlayer, newHealth)

                                if newHealth <= 0 then
                                    killPed(localPlayer)
                                end
                            end
                        end, 1000, 0
                    )
                end

                local currentLap = world.map.currentLap or 1
                local damagePerSecond = currentLap * 2
                local text = ('You are outside the safe zone \nTaking ' .. tostring(damagePerSecond) .. ' damage per second')
                dxDrawText(
                    text,
                    screen.x / 2 + 1, 130 * scale + 1,
                    _, _, tocolor(0, 0, 0), 1, fonts.get('bold', 15 * scale), 'center'
                )
                dxDrawText(
                    text,
                    screen.x / 2, 130 * scale,
                    _, _, tocolor(255, 0, 0), 1, fonts.get('bold', 15 * scale), 'center'
                )
            else
                if isTimer(OutsideZoneTimer.timer) then
                    killTimer(OutsideZoneTimer.timer)
                    OutsideZoneTimer.timer = nil
                end
            end
        end
    else
        if isTimer(OutsideZoneTimer.timer) then
            killTimer(OutsideZoneTimer.timer)
            OutsideZoneTimer.timer = nil
        end
    end


    if( not classWindow.visible ) then return end
    gradientRectangle({
        x = classWindow.position.x,
        y = classWindow.position.y,
        width = classWindow.size.x,
        height = classWindow.size.y,

        colors = { tocolor(15, 15, 15, 255), tocolor(5, 5, 5, 255) },
        direction = "bottom",

        radius = 12 * scale,

        borderWidth = 0 * scale,
        borderColor = tocolor(60, 60, 60, 255),

        postGUI = true
    })

    gradientRectangle({
        x = classWindow.position.x,
        y = classWindow.position.y,
        width = classWindow.size.x / 3,
        height = classWindow.size.y,

        colors = { tocolor(25, 25, 25, 255), tocolor(5, 5, 5, 255) },
        direction = "bottom",

        radiusTopLeft = 12 * scale,
        radiusTopRight = 0,
        radiusBottomLeft = 12 * scale,
        radiusBottomRight = 0,

        borderWidth = 0 * scale,
        borderColor = tocolor(60, 60, 60, 255),

        postGUI = true
    })

    dxDrawText( 
        'Class selector', 
        classWindow.position.x + 20 * scale,
        classWindow.position.y + 20 * scale,
        _, _,
        tocolor(200, 200, 200),
        1,
        fonts.get('bold', 25 * scale),
        'left',
        'top', false, false, true 
    )
    

    gradientRectangle({
        x = classWindow.position.x + 20 * scale,
        y = classWindow.position.y + 60 * scale,
        width = 120 * scale,
        height = 25 * scale,

        colors = { tocolor(64, 0, 1, 255) },
        direction = "bottom",

        radiusTopLeft = 3 * scale,
        radiusTopRight = 3 * scale,
        radiusBottomLeft = 3 * scale,
        radiusBottomRight = 3 * scale,

        borderWidth = 1 * scale,
        borderColor = tocolor(120, 42, 21, 255),

        postGUI = true
    })


    dxDrawText( 
        'MBPCLAN.xyz', 
        (classWindow.position.x + 20 * scale) + (120 * scale) / 2,
        (classWindow.position.y + 60 * scale) + (25 * scale) / 2,
        _, _, 
        tocolor(195, 59, 61),
        1,
        fonts.get('bold', 13 * scale),
        'center',
        'center', false, false, true 
    )

    dxDrawLine( 
        classWindow.position.x + 20 * scale,
        classWindow.position.y + 100 * scale,
        classWindow.position.x + classWindow.size.x / 3 - 20 * scale,
        classWindow.position.y + 100 * scale,
        tocolor(25, 25, 25, 255),
        1 * scale,
        true
    )
    local cOffset = Vector2( classWindow.position.x, classWindow.position.y + 120 * scale ) 
    local itemSize = Vector2( classWindow.size.x / 3 - 40 * scale, 40 * scale )
    for classID, class in pairs( Classes ) do 


        local hover = mouse.isInPosition(
            cOffset.x + 20 * scale,
            cOffset.y,
            itemSize.x,
            itemSize.y
        )
        gradientRectangle({
            x = cOffset.x + 20 * scale,
            y = cOffset.y,
            width = itemSize.x,
            height = itemSize.y,

            colors = { tocolor(25, 25, 25, 255), (hover and tocolor(45, 45, 45, 255 ) or tocolor(5, 5, 5, 255) ) },
            direction = "bottom",

            radiusTopLeft = 5 * scale,
            radiusTopRight = 5 * scale,
            radiusBottomLeft = 5 * scale,
            radiusBottomRight = 5 * scale,

            borderWidth = 1 * scale,
            borderColor = tocolor(33, 33, 33, 255),

            postGUI = true
        }) 

        -- dxDrawRectangle( 
        --     cOffset.x + 35 * scale,
        --     cOffset.y + itemSize.y / 2 - (25 * scale ) / 2,
        --     25 * scale,
        --     25 * scale,
        --     tocolor(150, 150, 150),
        --     true
        -- )   
        dxDrawImage( 
            cOffset.x + 35 * scale,
            cOffset.y + itemSize.y / 2 - (25 * scale ) / 2,
            25 * scale,
            25 * scale,
            ClassesConfig.icons[class.icon],
            0,0,0,
            tocolor(255, 255, 255),
            true
        )
        dxDrawText( 
            class.name:upper(), 
            cOffset.x + 70 * scale,
            cOffset.y + itemSize.y / 2,
            _, _,
            tocolor(200, 200, 200),
            1,
            fonts.get('bold', 14 * scale),
            'left',
            'center', false, false, true 
        )
        mouse.onClick( 
            cOffset.x + 20 * scale,
            cOffset.y,
            itemSize.x,
            itemSize.y,
            function()
                selectedClass = classID
            end
        )

        
        cOffset.y = cOffset.y + itemSize.y + 10 * scale
    end 

    local iOffset = Vector2( classWindow.position.x + classWindow.size.x / 3, classWindow.position.y )

    if( selectedClass and Classes[selectedClass] ) then 
        local selectedClassData = Classes[selectedClass]
        dxDrawText( 
            'CLASS - INFO', 
            iOffset.x + 50 * scale,
            iOffset.y + 50 * scale, 
            _, _,
            tocolor( 100, 100, 100, 255 ), 
            1,
            fonts.get('bold', 11 * scale ),
            'left',
            'top', false, false, true
        )

        dxDrawText( 
            selectedClassData.description, 
            iOffset.x + 50 * scale,
            iOffset.y + 80 * scale, 
            classWindow.position.x + classWindow.size.x - 40*scale, classWindow.position.y + classWindow.size.y,
            tocolor( 200, 200, 200, 255 ), 
            1,
            fonts.get('bold', 22 * scale ),
            'left',
            'top', false, true, true
        )

        dxDrawText(
            'EQUIPAMIENTO',
            iOffset.x + 50 * scale,
            iOffset.y + 170 * scale,
            _, _,
            tocolor( 100, 100, 100, 255 ),
            1,
            fonts.get('bold', 11 * scale ),
            'left',
            'top', false, false, true
        )

        local gridConfig = {
            columns = 3,
            itemSize = Vector2( 120 * scale, 120 * scale ),
            margin = 10 * scale,
            startX = iOffset.x + 50 * scale,
            startY = iOffset.y + 200 * scale
        }

        for i = 1, #Classes[selectedClass].equipment do
            local item = Classes[selectedClass].equipment[i]
            local row = math.floor((i - 1) / gridConfig.columns)
            local col = (i - 1) % gridConfig.columns

            local x = gridConfig.startX + (col * (gridConfig.itemSize.x + gridConfig.margin))
            local y = gridConfig.startY + (row * (gridConfig.itemSize.y + gridConfig.margin))

            gradientRectangle({
                x = x,
                y = y,
                width = gridConfig.itemSize.x,
                height = gridConfig.itemSize.y,

                colors = { tocolor(30, 30, 30, 255), tocolor(20, 20, 20, 255) },
                direction = "bottom",

                radius = 8 * scale,

                borderWidth = 1 * scale,
                borderColor = tocolor(45, 45, 45, 255),

                postGUI = true
            })

            dxDrawImage( 
                x + (gridConfig.itemSize.x / 2) - (50 * scale) / 2,
                y + 10 * scale,
                50 * scale,
                50 * scale,
                ClassesConfig.icons[(item.type and item.type == 'GADGET' and 'gadget') or 'weapon'],
                0,0,0,
                tocolor(255, 255, 255),
                true
            )
            dxDrawText( 
                item.name or 'N/A',
                x,
                y + 70 * scale,
                x + gridConfig.itemSize.x,
                y + gridConfig.itemSize.y,
                tocolor(200, 200, 200),
                1,
                fonts.get('bold', 13 * scale),
                'center',
                'top', false, false, true
            )
            dxDrawText( 
                item.type or 'N/A',
                x,
                y + 85 * scale,
                x + gridConfig.itemSize.x,
                y + gridConfig.itemSize.y,
                tocolor(150, 150, 150),
                1,
                fonts.get('bold', 13 * scale),
                'center',
                'top', false, false, true
            )
            
        end

        svg.button(
            {text = "ELEGIR KIT", font = fonts.get('bold', 14*scale), color = tocolor(255, 255, 255, 255)},
            classWindow.position.x + classWindow.size.x - 130 * scale - 30*scale,
            classWindow.position.y + classWindow.size.y - 100 * scale,
            130*scale,
            40*scale,
            5*scale,
            tocolor(64, 0, 1, 255),
            1*scale,
            tocolor(120, 42, 21, 255),
            tocolor(84, 20, 21, 255),
            tocolor(140, 62, 41, 255),
            function()
                if selectedClass and Classes[selectedClass] then
                    triggerServerEvent('onBattlegroundPlayerSelectClass', resourceRoot, Classes[selectedClass].name)
                end
            end
        )
    end
end,0,0)


-- addEventHandler("onClientPlayerChoke", localPlayer, function(weapon)
--     if weapon == 17 then
--         local playerData = Players[localPlayer]
--         if playerData and playerData.matchId then
--             cancelEvent()
--         end
--     end
-- end)

-- addEventHandler("onClientPlayerDamage", localPlayer, function(attacker, weapon, bodypart, loss)
--     if weapon == 17 then
--         local playerData = Players[localPlayer]
--         if playerData and playerData.matchId then
--             cancelEvent()
--         end
--     end
-- end)

-- addEvent('Clanwar>MedicTeargasEffect', true)
-- addEventHandler('Clanwar>MedicTeargasEffect', root, function(x, y, z)
--     local distance = getDistanceBetweenPoints3D(x, y, z, getElementPosition(localPlayer))

--     if distance <= 8 then
--         local sx, sy = getScreenFromWorldPosition(x, y, z + 1)
--         if sx and sy then
--             local alpha = math.floor(255 * (1 - (distance / 8)))

--             dxDrawText("+", sx - 1, sy - 1, sx - 1, sy - 1, tocolor(0, 0, 0, alpha), 3, "default-bold", "center", "center")
--             dxDrawText("+", sx, sy, sx, sy, tocolor(0, 255, 0, alpha), 3, "default-bold", "center", "center")
--         end
--     end
-- end)

-- local radar = nil;
-- function createRadar ( x, y, w, h )
--     if( isElement( radar ) ) then
--         destroyElement( radar )
--     end
--     radar = createRadarArea( x, y, w, h )
--     outputChatBox( ('{%s, %s, %s, %s}'):format( x, y, w, h ) )
-- end
-- addCommandHandler( 'rx', function ( cmd, w, h )
--     local x, y = getElementPosition( localPlayer )
--     createRadar( x, y, tonumber(w), tonumber(h) )
-- end)