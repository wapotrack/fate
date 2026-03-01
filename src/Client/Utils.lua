screen = Vector2(guiGetScreenSize())
scale = math.max( 0.75, screen.x/1920 )
RESOURCE_NAME = getThisResource().name
CInterface = { }; 
local FONT_TYPES = {
    extrabold = 'Font-ExtraBold',
    bold      = 'Font-Bold',
    semibold  = 'Font-SemiBold',
    medium    = 'Font-Medium',
    regular   = 'Font-Regular',
    light     = 'Font-Light', 
    futura    = 'futura',
    cursive   = 'Font-Cursiva'
}

function table.size( t )
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count
end
function string.formatTime(ms, format)

    local totalSeconds = math.floor(ms / 1000)


    local seconds = totalSeconds % 60
    local minutes = math.floor(totalSeconds / 60) % 60
    local hours   = math.floor(totalSeconds / 3600) % 24
    local days    = math.floor(totalSeconds / 86400) % 30
    local months  = math.floor(totalSeconds / 2592000) % 12 -- 30 días por mes
    local years   = math.floor(totalSeconds / 31536000) -- 365 días


    local str = format
    str = str:gsub("%%s", string.format("%02d", seconds))
    str = str:gsub("%%m", string.format("%02d", minutes))
    str = str:gsub("%%h", string.format("%02d", hours))
    str = str:gsub("%%d", string.format("%02d", days))
    str = str:gsub("%%mo", string.format("%02d", months))
    str = str:gsub("%%y", string.format("%02d", years))

    return str
end

-- Ejemplos:


COLORS = {
    background = tocolor(18, 18, 20, 220),    
    secondary_background = tocolor(48, 48, 50, 220), 
    accent = tocolor(255, 153, 51, 255),      
    accent_hover = tocolor(255, 173, 71, 255), 
    text = tocolor(255, 255, 255, 255),       
    text_secondary = tocolor(200, 200, 200, 255),
    error = tocolor(255, 0, 0, 255)
}
fonts = {
    cache = {},
    get = function(fontType, size)
        fontType = fontType:gsub( 'font_', '')
        if not FONT_TYPES[fontType] then return false end
        
        local cacheKey = fontType .. size
        if fonts.cache[cacheKey] then 
            return fonts.cache[cacheKey]
        end
        
        local path = ('assets/fonts/%s.ttf'):format(FONT_TYPES[fontType])
        fonts.cache[cacheKey] = dxCreateFont(path, size)
        return fonts.cache[cacheKey]
    end
}

-- Cache y utilidades

extractColor = function (color)
    local r, g, b, a = bitExtract(color, 16, 8), bitExtract(color, 8, 8), 
                       bitExtract(color, 0, 8), bitExtract(color, 24, 8)
    return string.format("#%.2X%.2X%.2X", r, g, b), a/255
end

-- Sistema de mouse mejorado
mouse = {
    state = false,
    tick = getTickCount(),
    clicks = 0,
    clicked = false,
    
    isInPosition = function(x, y, w, h)
        if not isCursorShowing() then return false end
        local cx, cy = getCursorPosition()
        local sw, sh = guiGetScreenSize()
        cx, cy = cx * sw, cy * sh
        return cx >= x and cx <= (x + w) and cy >= y and cy <= (y + h)
    end,
    
    onClick = function(x, y, w, h, callback)
        if not isCursorShowing() then return end
        
        -- Reset click counter
        if (getTickCount() - mouse.tick) > 1000 and mouse.clicks > 0 then
            mouse.clicks = mouse.clicks - 1
        end
        
        if not mouse.state and getKeyState("mouse1") then
            mouse.state = {getCursorPosition()}
        elseif not getKeyState("mouse1") and (mouse.clicked or mouse.state) then
            mouse.clicked = false
            mouse.state = false
        end
        
        -- Handle click
        if mouse.state and mouse.clicks < 10 and not mouse.clicked then
            local cx, cy = unpack(mouse.state)
            cx, cy = cx * screen.x, cy * screen.y
            
            if mouse.isInPosition(x, y, w, h) then
                callback()
                mouse.clicks = mouse.clicks + 1
                mouse.tick = getTickCount()
                mouse.clicked = true
            end
        end
    end
}


animations = {
    active = {},
    isRendering = false,
    
    create = function(from, to, easing, duration, onChange, onEnd)
        if not animations.isRendering then
            addEventHandler("onClientRender", root, animations.render)
            animations.isRendering = true
        end
        
        -- Validaciones
        assert(type(from) == "number", "Expected number for 'from'")
        assert(type(to) == "number", "Expected number for 'to'")
        assert(type(easing) == "string", "Invalid easing type")
        assert(type(duration) == "number", "Expected number for duration")
        assert(type(onChange) == "function", "Expected function for onChange")
        
        local id = #animations.active + 1
        animations.active[id] = {
            from = from,
            to = to,
            easing = easing,
            duration = duration,
            start = getTickCount(),
            onChange = onChange,
            onEnd = onEnd
        }
        
        return id
    end,
    
    destroy = function(id)
        animations.active[id] = nil
    end,
    
    render = function()
        local now = getTickCount()
        for k, v in pairs(animations.active) do
            v.onChange(interpolateBetween(v.from, 0, 0, v.to, 0, 0, 
                      (now - v.start) / v.duration, v.easing))
            
            if now >= v.start + v.duration then
                animations.active[k] = nil
                if type(v.onEnd) == "function" then
                    v.onEnd()
                end
            end
        end
        
        -- Verificar si la tabla está vacía
        local isEmpty = true
        for _ in pairs(animations.active) do
            isEmpty = false
            break
        end
        
        if isEmpty then
            animations.isRendering = false
            removeEventHandler("onClientRender", root, animations.render)
        end
    end
}

function rgb2hex(r,g,b)
	
	local hex_table = {[10] = 'A',[11] = 'B',[12] = 'C',[13] = 'D',[14] = 'E',[15] = 'F'}
	
	local r1 = math.floor(r / 16)
	local r2 = r - (16 * r1)
	local g1 = math.floor(g / 16)
	local g2 = g - (16 * g1)
	local b1 = math.floor(b / 16)
	local b2 = b - (16 * b1)
	
	if r1 > 9 then r1 = hex_table[r1] end
	if r2 > 9 then r2 = hex_table[r2] end
	if g1 > 9 then g1 = hex_table[g1] end
	if g2 > 9 then g2 = hex_table[g2] end
	if b1 > 9 then b1 = hex_table[b1] end
	if b2 > 9 then b2 = hex_table[b2] end
	
	return "#" .. r1 .. r2 .. g1 .. g2 .. b1 .. b2

end

assets = { };   
assets.list = {
    texs = { 

    }; 
}; 

assets.create = function ( )
    assets.textures = { }; 
    for i, v in pairs( assets.list.texs ) do 
        assets.textures[ i ] = dxCreateTexture( v, "argb", false, "clamp" ); 
        -- iprint(i, v, assets.textures[i])
    end
end 
assets.destroy = function ( )
    for i, v in pairs( assets.textures ) do 
        if( v and isElement( v ) ) then 
            destroyElement( v ); 
        end
    end
    assets.textures = { }; 
end 

assets.create()
-- for k, v in pairs( fmodes ) do 
--     modes[k] = v; 
--     textures.modes[k] = { }; 
--     for _k, _v in pairs( v.maps ) do 
--         textures.modes[k][_k] = {}
--         textures.modes[k][_k].image = dxCreateTexture( _v.image )
--     end 
-- end 

assets.load = function ( defType, modes )
    for modeid, mode in pairs( modes ) do 
        if( not assets.list[ defType ] ) then 
            assets.list[ defType ] = { }; 
        end
        if( mode.maps ) then 
            if( not assets.list[ defType ][ modeid ] ) then 
                assets.list[ defType ][ modeid ] = { }; 
            end
            for mapid, map in pairs( mode.maps ) do 
                if( not assets.list[ defType ][ modeid ][ mapid ] ) then 
                    if( map.image ) then 
                        assets.list[ defType ][ modeid ][ mapid ] = dxCreateTexture( map.image, 'argb', false, 'clamp' ); 
                        iprint( defType, modeid, mapid, 'MAP IMAGE LOADED', map.image, assets.list[ defType ][ modeid ][ mapid ] )
                    else 
                        iprint( defType, modeid, mapid, 'MAP IMAGE CANTBE LOAEDE')
                    end
                end
            end
        else 
            if( not assets.list[ defType ][ modeid ] ) then  
                if( mode.image ) then 
                    assets.list[ defType ][ modeid ] = dxCreateTexture( mode.image, 'argb', false, 'clamp' ); 
                    iprint( defType, modeid, 'MAP IMAGE LOADED', mode.image, assets.list[ defType ][ modeid ]  )
                else 
                    iprint( defType, modeid, 'MAP IMAGE CANTBE LOAEDE')
                end
            end

        end
    end
end 


svg = { };
svg.cache = { }; 
svg.roundedRectangleIMG = function (width, height, ratio, color1, borderWidth, color2)
    local cacheKey = table.concat({width, height, ratio, color1, borderWidth or 0, color2 or color1}, "_")
    if svg.cache[cacheKey] then
        return svg.cache[cacheKey] 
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
    svg.cache[cacheKey] = temp_svg
    return temp_svg
end

svg.roundedRectangle = function (x, y, width, height, radius, color, borderWidth, borderColor, postGUI)
    local temp_svg = svg.roundedRectangleIMG(width, height, radius, color, borderWidth, borderColor)
    if temp_svg then
        dxDrawImage(x, y, width, height, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
    end
end

svg.button = function (text, x, y, width, height, ratio, color1, borderWidth, color2, bghover, strokeHover, fn)
    local hover = mouse.isInPosition(x, y, width, height)
    local bgColor = hover and (bghover or color1) or color1
    local strokeColor = hover and (strokeHover or color2) or color2
    
    svg.roundedRectangle(x, y, width, height, ratio, bgColor, borderWidth, strokeColor, true)
    dxDrawText(text.text, x, y, x+width, y+height, 
        text.color or tocolor(255, 255, 255, 255), 
        text.scale or 1, 
        text.font or 'default', 
        'center', 'center', false, false, true 
    )
    
    if ( fn ) then  
        mouse.onClick(x, y, width, height, fn or function() end)
    end
end
svg.progressBar = function(x, y, w, h, progress, color, bgColor, radius)
    svg.roundedRectangle(x, y, w, h, radius, bgColor, 0, color)
    if( progress > 0 ) then 
        svg.roundedRectangle(x, y, w*progress, h, radius, color, 0, bgColor, true)
    end
end

svg.circleIMG = function(radius, color, borderColor, borderWidth)
    local diameter = radius * 2
    local cacheKey = table.concat({diameter, color, borderColor or color, borderWidth or 0}, "_")
    if svg.cache[cacheKey] then
        return svg.cache[cacheKey]
    end

    local color1Hex, alpha1 = extractColor(color)
    local color2Hex, alpha2 = extractColor(borderColor or color)

    local rawSvgData = string.format([[
        <svg width="%s" height="%s">
            <circle cx="%s" cy="%s" r="%s"
            fill="%s" fill-opacity="%s" stroke="%s" stroke-width="%s" stroke-opacity="%s" />
        </svg>
    ]], diameter, diameter, radius, radius, radius-0.5,
        color1Hex, alpha1, color2Hex, borderWidth or 0, alpha2)

    local temp_svg = svgCreate(diameter, diameter, rawSvgData)
    svg.cache[cacheKey] = temp_svg
    return temp_svg
end

svg.circle = function(x, y, radius, color, borderColor, borderWidth, postGUI)
    local temp_svg = svg.circleIMG(radius, color, borderColor, borderWidth)
    if temp_svg then
        local diameter = radius * 2
        dxDrawImage(x, y, diameter, diameter, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
    end
end

svg.arcIMG = function(radius, angle, color, strokeWidth, useGlow)
    local sw = strokeWidth or 1
    local diameter = (radius * 2) + (sw * 2)
    local cacheKey = table.concat({diameter, angle, color, sw, useGlow and "glow" or "noglow"}, "_")
    if svg.cache[cacheKey] then
        return svg.cache[cacheKey]
    end

    local center = radius + sw
    local angleRad = math.rad(angle)
    local endX = center + radius * math.cos(angleRad)
    local endY = center - radius * math.sin(angleRad)
    
    local path
    if angle >= 360 then
        path = string.format(
            "M %s %s A %s %s 0 1 0 %s %s A %s %s 0 1 0 %s %s",
            center + radius,
            center,
            radius,
            radius,
            center - radius,
            center,
            radius,
            radius,
            center + radius,
            center
        )
    else
        local largeArcFlag = angle > 180 and "1" or "0"
        path = string.format("M %s %s A %s %s 0 %s 0 %s %s",
            center + radius,
            center,
            radius,
            radius,
            largeArcFlag,
            endX,
            endY
        )
    end

    local colorHex, alpha = extractColor(color)
    local rawSvgData

    if useGlow then
        -- Convertimos el color a RGB para crear un color más claro para el glow
        local r, g, b = tonumber(colorHex:sub(2,3),16), tonumber(colorHex:sub(4,5),16), tonumber(colorHex:sub(6,7),16)
        -- Hacemos el color más claro
        local glowColor = rgb2hex(
            math.min(r + 50, 255),
            math.min(g + 50, 255),
            math.min(b + 50, 255)
        )

        rawSvgData = string.format([[
            <svg width="%s" height="%s">
                <defs>
                    <filter id="glow">
                        <feGaussianBlur stdDeviation="2" result="coloredBlur"/>
                        <feMerge>
                            <feMergeNode in="coloredBlur"/>
                            <feMergeNode in="SourceGraphic"/>
                        </feMerge>
                    </filter>
                </defs>
                <g filter="url(#glow)">
                    <path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-opacity="0.5"/>
                    <path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-opacity="%s"/>
                </g>
            </svg>
        ]], diameter, diameter, 
            path, glowColor, sw * 2,
            path, colorHex, sw, alpha)
    else
        rawSvgData = string.format([[
            <svg width="%s" height="%s">
                <path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-opacity="%s"/>
            </svg>
        ]], diameter, diameter, path, colorHex, sw, alpha)
    end

    local temp_svg = svgCreate(diameter, diameter, rawSvgData)
    svg.cache[cacheKey] = temp_svg
    return temp_svg
end

svg.arc = function(x, y, radius, angle, color, strokeWidth, postGUI, useGlow)
    local sw = strokeWidth or 1
    local temp_svg = svg.arcIMG(radius, angle, color, strokeWidth, useGlow)
    if temp_svg then
        local diameter = (radius * 2) + (sw * 2)
        dxSetBlendMode( 'add' )
        dxDrawImage(x - sw, y - sw, diameter, diameter, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
        dxSetBlendMode( 'blend' )
    end
end
svg.roundedRectangleSpecific = function(width, height, radiusTopLeft, radiusTopRight, radiusBottomLeft, radiusBottomRight, color1, borderWidth, color2)
    local cacheKey = table.concat({width, height, radiusTopLeft, radiusTopRight, radiusBottomLeft, radiusBottomRight, color1, borderWidth or 0, color2 or color1}, "_")
    if svg.cache[cacheKey] then
        return svg.cache[cacheKey] 
    end

    local color1Hex, alpha1 = extractColor(color1)
    local color2Hex, alpha2 = extractColor(color2 or color1)

    local rawSvgData = string.format([[
        <svg width="%s" height="%s">
            <path d="M %s %s 
                     L %s %s 
                     Q %s %s %s %s 
                     L %s %s 
                     Q %s %s %s %s 
                     L %s %s 
                     Q %s %s %s %s 
                     L %s %s 
                     Q %s %s %s %s 
                     Z"
                  fill="%s" fill-opacity="%s" stroke="%s" stroke-width="%s" stroke-opacity="%s" />
        </svg>
    ]], width, height,
        radiusTopLeft, 0,
        width - radiusTopRight, 0,
        width, 0, width, radiusTopRight,
        width, height - radiusBottomRight,
        width, height, width - radiusBottomRight, height,
        radiusBottomLeft, height,
        0, height, 0, height - radiusBottomLeft,
        0, radiusTopLeft,
        0, 0, radiusTopLeft, 0,
        color1Hex, alpha1, color2Hex, borderWidth or 0, alpha2)

    local temp_svg = svgCreate(width, height, rawSvgData)
    svg.cache[cacheKey] = temp_svg
    return temp_svg
end




svg.gradientRectangleIMG = function(width, height, colors, radius, borderWidth, borderColor)
    -- Verificamos que colors sea una tabla
    if type(colors) ~= "table" then
        colors = {colors, colors} -- Si solo hay un color, usamos el mismo para inicio y fin
    end
    
    -- Creamos una clave de caché que incluya todos los colores

    local colorKeys = {}
    for i, color in ipairs(colors) do
        table.insert(colorKeys, tostring(color))
    end
    -- iprint(borderColor or colors[#colors])
    local cacheKey = table.concat({
        width, height, 
        table.concat(colorKeys, ","),
        radius or 0, 
        borderWidth or 0,
        tostring(borderColor or colors[#colors])
    }, "_")
    
    if svg.cache[cacheKey] then
        return svg.cache[cacheKey] 
    end

    -- Preparamos los stops del gradiente
    local stops = {}
    for i, color in ipairs(colors) do
        local colorStr, alpha = extractColor(color)
        -- Calculamos la posición relativa en el gradiente (de 0 a 1)
        local offset = (i - 1) / (#colors - 1)
        if #colors == 1 then offset = 0 end
        
        table.insert(stops, string.format(
            '<stop offset="%.2f" style="stop-color:%s;stop-opacity:%.2f"/>',
            offset, colorStr, alpha
        ))
    end
    
    local borderStr, borderAlpha = borderColor and extractColor(borderColor) or extractColor(colors[#colors])
    
    local bWidth = borderWidth or 0
    local rad = radius or 0

    local rawSvgData = string.format([[
<svg width="%d" height="%d" xmlns="http://www.w3.org/2000/svg">
    <defs>
        <linearGradient id="grad" x1="0" y1="0" x2="0" y2="1">
            %s
        </linearGradient>
    </defs>
    <rect x="%d" y="%d" rx="%d" ry="%d" width="%d" height="%d" 
          fill="url(#grad)" 
          stroke="%s" 
          stroke-opacity="%.2f" 
          stroke-width="%d"/>
</svg>]], 
        width, height,
        table.concat(stops, "\n            "),
        bWidth, bWidth,
        rad, rad,
        width-bWidth*2, height-bWidth*2,
        borderStr, borderAlpha or 255,
        bWidth)

    local temp_svg = svgCreate(width, height, rawSvgData)
    svg.cache[cacheKey] = temp_svg
    return temp_svg
end

svg.gradientRectangle = function(x, y, width, height, colors, radius, borderWidth, borderColor, postGUI)
    local temp_svg = svg.gradientRectangleIMG(width, height, colors, radius, borderWidth, borderColor)
    if temp_svg then
        dxDrawImage(x, y, width, height, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
    end
end

svg.calculateGridSize = function(config)
    local defaults = {
        horizontalItems = 3,
        verticalItems = 3,
        itemWidth = 100 * scale,
        itemHeight = 100 * scale,
        marginX = 10 * scale,
        marginY = 10 * scale,
        paddingX = 5 * scale,
        paddingY = 5 * scale,
    }
    
    for key, value in pairs(defaults) do
        if not config[key] then
            config[key] = value
        end
    end
    
    local totalWidth = (config.horizontalItems * config.itemWidth) + ((config.horizontalItems - 1) * config.marginX) + (config.paddingX * 2)
    local totalHeight = (config.verticalItems * config.itemHeight) + ((config.verticalItems - 1) * config.marginY) + (config.paddingY * 2)
    
    return {width=totalWidth, height=totalHeight}
end


function isPointInCircle(pointX, pointY, circleX, circleY, radius)
    local dx = pointX - circleX
    local dy = pointY - circleY
    return (dx * dx + dy * dy) <= (radius * radius)
end


local sx, sy = guiGetScreenSize( )
function isMouseInCircle(x, y, r)
    if isCursorShowing( ) then
        local cx, cy = getCursorPosition( )
        local cx, cy = cx*sx, cy*sy
        return (x-cx)^2+(y-cy)^2 <= r^2
    end
    return false
end
svg.roundedRectangleSpecificDraw = function(x, y, width, height, radiusTopLeft, radiusTopRight, radiusBottomLeft, radiusBottomRight, color, borderWidth, borderColor, postGUI)
    local temp_svg = svg.roundedRectangleSpecific(width, height, radiusTopLeft, radiusTopRight, radiusBottomLeft, radiusBottomRight, color, borderWidth, borderColor)
    if temp_svg then
        dxDrawImage(x, y, width, height, temp_svg, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI)
    end
end
SPAM = { }; 
SPAM.getSpam = function ( )
    local block = false; 
    if( SPAM.blockSpamTimer ) then 
        killTimer( SPAM.blockSpamTimer ); 
        
        -- exports.noti:noti( 'Espera un momento para intentarlo nuevamente.', 'error' ); 
        block = true; 
    end
    SPAM.blockSpamTimer = setTimer( function ( ) SPAM.blockSpamTimer = nil; end, 50, 1 ); 
    return block; 
end 
-- noti = exports.noti; 

hud = { }; 
hud.components = { 'crosshair', "weapon", "ammo", "health", "clock", "money", "breath", "armour", "wanted", "radar", 'area_name' }
hud.show = function ( bool ) 
	for _, component in ipairs( hud.components ) do
		if( component == 'clock' or component == 'money') then 
            setPlayerHudComponentVisible( component, false )
        else 
            setPlayerHudComponentVisible( component, bool )
        end
	end
    showChat( bool )
end 



invert = function(tbl)
    local newTbl = {}
    for i = #tbl, 1, -1 do
        newTbl[#newTbl + 1] = tbl[i]
    end
    return newTbl
end 

text = { }; 

text.drawShadow = function ( text, x, y, width, height, color, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded )
    dxDrawText( text:gsub('#%x%x%x%x%x%x', ''), x+1, y+1, width and x+width+1 or nil, height and y+height+1 or nil, tocolor(0, 0, 0, 255), scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded )
    dxDrawText( text, x, y, width and x+width or nil, height and y+height or nil, color, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded )
end

function isEventHandlerAdded( sEventName, pElementAttachedTo, func )
    if type( sEventName ) == 'string' and isElement( pElementAttachedTo ) and type( func ) == 'function' then
        local aAttachedFunctions = getEventHandlers( sEventName, pElementAttachedTo )
        if type( aAttachedFunctions ) == 'table' and #aAttachedFunctions > 0 then
            for i, v in ipairs( aAttachedFunctions ) do
                if v == func then
                    return true
                end
            end
        end
    end
    return false
end
function jsonSecure(tbl)
    -- iprint(tbl)

    local function copyAndStringify(value, visited)
        if type(value) == "table" then
            if visited[value] then
                return visited[value]
            end
            local newTable = {}
            visited[value] = newTable
            for k, v in pairs(value) do
                local newKey = copyAndStringify(k, visited)
                local newValue = copyAndStringify(v, visited)
                newTable[newKey] = newValue
            end
            return newTable
        elseif isElement(value) then
            return false; 
        elseif isTimer( value )then 
            return tostring(getTimerDetails( value ))
        else
            return value
        end
    end
    local safeCopy = copyAndStringify(tbl, {})
    -- iprint(safeCopy)
    return toJSON(safeCopy, true) 
end

EditBox = {
    active = {},
    selected = nil,
    cursorPosition = 0,
    selectionStart = nil,
    lastClick = 0,
    lastClickPosition = 0,
    backspaceTimer = nil,
    backspaceDelay = 500, -- Delay inicial antes de empezar el borrado continuo
    backspaceInterval = 50, -- Intervalo entre borrados continuos
}

function EditBox:new(config)
    local instance = {
        text = "",
        placeholder = config.placeholder or "",
        x = config.x,
        y = config.y,
        width = config.width,
        height = config.height,
        masked = config.masked or false,
        maxLength = config.maxLength,
        numeric = config.numeric,
        font = fonts.get('font_medium', 15*scale),
        label = config.label,
        labelFont = fonts.get('font_bold', 12*scale),
        onChange = config.onChange,
        onSubmit = config.onSubmit,
        postGUI = config.postGUI or true,
        moneyFormat = config.moneyFormat or false, 
        colors = {
            background = {25, 25, 28, 255}, 
            border = {40, 40, 45, 255},
            borderActive = {255, 165, 0, 255},
            text = {255, 255, 255, 255}, 
            placeholder = {150, 150, 150, 150}, 
            label = {200, 200, 200, 255}, 
            selection = {255, 165, 0, 100}, 
            cursor = {255, 255, 255, 255} 
        },

        active = false,
        hover = false,
        selecting = false,
        selectionStart = nil,
        selectionEnd = nil,
        cursorPosition = 0,
        
        borderSize = 1 * scale, 
        cornerRadius = 5 * scale 
    }
    
    setmetatable(instance, {__index = self})
    table.insert(self.active, instance)
    return instance
end

function EditBox:destroy()
    if isTimer(EditBox.backspaceTimer) then
        killTimer(EditBox.backspaceTimer)
    end
    
    for i, edit in ipairs(EditBox.active) do
        if edit == self then
            table.remove(EditBox.active, i)
            break
        end
    end
end
function formatNumber(n, sep)
    assert(type(n) == "number", "Bad argument @'formatNumber' [Expected number at argument 1, got "..type(n).."]")
    assert(not sep or type(sep) == "string", "Bad argument @'formatNumber' [Expected string or nil at argument 2, got "..type(sep).."]")
    sep = sep or '.'
    local s = string.format("%.0f", n)
    repeat s, c = s:gsub("^(-?%d+)(%d%d%d)", "%1"..sep.."%2") until c == 0
    return s
end
function EditBox:draw()

    if self.label then
        dxDrawText(self.label,
            self.x, self.y - 25*scale,
            _, _,
            tocolor(unpack(self.colors.label)),
            1, self.labelFont,
            "left", "center", false, false, self.postGUI
        )
    end

    svg.roundedRectangle(
        self.x, 
        self.y, 
        self.width, 
        self.height,
        self.cornerRadius,
        tocolor(unpack(self.colors.background)),
        self.borderSize,
        self.active and tocolor(255, 165, 0, 255) or tocolor(40, 40, 45, 255), true
    )
    

    local textX = self.x + 10*scale
    local displayText = self.masked and string.gsub(self.text, ".", "•") or self.text
    
    if #self.text > 0 then
        
        dxDrawText( self.numeric and self.moneyFormat and formatNumber(tonumber(displayText), ',') or displayText, 
            textX, self.y,
            self.x + self.width - 10*scale, self.y + self.height,
            tocolor(unpack(self.colors.text)),
            1, self.font,
            "left", "center", false, false, true, true
        )
    else
        dxDrawText(self.placeholder,
            textX, self.y,
            self.x + self.width - 10*scale, self.y + self.height,
            tocolor(unpack(self.colors.placeholder)),
            1, self.font,
            "left", "center", false, false, true, true
        )
    end
    

    if self.active and math.floor((getTickCount() % 1000) / 500) == 0 then
        local textWidth
        if self.masked then

            local dotWidth = dxGetTextWidth("•", 1, self.font)
            textWidth = dotWidth * #self.text
        else
            textWidth = dxGetTextWidth(self.text, 1, self.font)
        end
        
        dxDrawRectangle(
            textX + textWidth, 
            self.y + self.height*0.3,
            2*scale,
            self.height*0.4,
            tocolor(unpack(self.colors.cursor))
        )
    end
end


addEventHandler("onClientRender", root, function()
    for _, edit in ipairs(EditBox.active) do
        edit:draw()
    end
end)

addEventHandler("onClientClick", root, function(button, state, x, y)
    if button ~= "left" then return end
    
    for _, edit in ipairs(EditBox.active) do
        if state == "down" then
            if x >= edit.x and x <= edit.x + edit.width and
               y >= edit.y and y <= edit.y + edit.height then
                edit.active = true
                edit.selecting = true
                EditBox.selected = edit
                
                local clickX = x - (edit.x + 15*scale)
                edit.cursorPosition = edit:getCharacterIndexAtPosition(clickX)
                edit.selectionStart = edit.cursorPosition
                edit.selectionEnd = edit.cursorPosition
            else
                edit.active = false
                edit.selecting = false
                if EditBox.selected == edit then
                    EditBox.selected = nil
                end
            end
        elseif state == "up" then
            edit.selecting = false
        end
    end
end)

addEventHandler("onClientCursorMove", root, function(_, _, x, y)
    if not EditBox.selected or not EditBox.selected.selecting then return end
    
    local edit = EditBox.selected
    if edit.selecting then
        local clickX = x - (edit.x + 15*scale)
        edit.selectionEnd = edit:getCharacterIndexAtPosition(clickX)
        edit.cursorPosition = edit.selectionEnd
    end
end)


function EditBox:getCharacterIndexAtPosition(x)
    local charWidth
    if self.masked then
        charWidth = dxGetTextWidth("•", 1, self.font)
        local approximateIndex = math.floor(x / charWidth)
        return math.min(math.max(0, approximateIndex), #self.text)
    end
    
    -- Para texto normal, mantener la lógica existente
    local totalWidth = 0
    for i = 1, #self.text do
        local currentCharWidth = dxGetTextWidth(self.text:sub(i,i), 1, self.font)
        if totalWidth + (currentCharWidth/2) > x then
            return i-1
        end
        totalWidth = totalWidth + currentCharWidth
    end
    
    return #self.text
end

addEventHandler("onClientCharacter", root, function(char)
    if not EditBox.selected then return end
    local edit = EditBox.selected
    
    if edit.numeric and not tonumber(char) then return end
    if edit.maxLength and #edit.text >= edit.maxLength then return end
    

    local before = edit.text:sub(1, edit.cursorPosition)
    local after = edit.text:sub(edit.cursorPosition + 1)
    edit.text = before .. char .. after
    edit.cursorPosition = edit.cursorPosition + 1
    
    if edit.onChange then
        edit.onChange(edit.text)
    end
end)


function EditBox:handleBackspace()
    if not self.text or self.cursorPosition <= 0 then return end
    
    local before = self.text:sub(1, self.cursorPosition - 1)
    local after = self.text:sub(self.cursorPosition + 1)
    self.text = before .. after
    self.cursorPosition = self.cursorPosition - 1
    
    if self.onChange then
        self.onChange(self.text)
    end
end


addEventHandler("onClientKey", root, function(button, press)
    if not EditBox.selected then return end
    local edit = EditBox.selected
    
    if button == "backspace" then
        if press then

            edit:handleBackspace()
            
            if isTimer(EditBox.backspaceTimer) then
                killTimer(EditBox.backspaceTimer)
            end
            
            EditBox.backspaceTimer = setTimer(function()

                EditBox.backspaceTimer = setTimer(function()
                    if not EditBox.selected then
                        killTimer(EditBox.backspaceTimer)
                        return
                    end
                    EditBox.selected:handleBackspace()
                end, EditBox.backspaceInterval, 0)
            end, EditBox.backspaceDelay, 1)
        else

            if isTimer(EditBox.backspaceTimer) then
                killTimer(EditBox.backspaceTimer)
            end
        end
    elseif button == "arrow_left" then
        if press then
            edit.cursorPosition = math.max(0, edit.cursorPosition - 1)
        end
    elseif button == "arrow_right" then
        if press then
            edit.cursorPosition = math.min(#edit.text, edit.cursorPosition + 1)
        end
    elseif button == "enter" and press and edit.onSubmit then
        edit.onSubmit(edit.text)
    end
end)

