MapRectangles = {}
local MAP_MIN = -3000
local MAP_MAX = 3000



function MapArea.createMapRectangle(id, x, y, w, h, r, g, b, dimension)
    if MapRectangles[id] then
        outputDebugString("[ClanWar Zone] Zona existente detectada con ID '"..tostring(id).."'. Eliminandola antes de crear la nueva...", 2)
        MapArea.destroyMapRectangle(id)
    end

    dimension = dimension or 0

    local parent = createElement("mapRectangle", tostring(id))


    local col = createColCuboid(x, y, -50, w, h, 4000)
    setElementParent(col, parent)
    setElementDimension(col, dimension)


    local ra_top = createRadarArea(
        MAP_MIN, y + h,
        MAP_MAX - MAP_MIN, 
        MAP_MAX - (y + h),
        r, g, b, 150
    )
    setElementParent(ra_top, parent)
    setElementDimension(ra_top, dimension)


    local ra_bottom = createRadarArea(
        MAP_MIN, MAP_MIN,
        MAP_MAX - MAP_MIN,
        y - MAP_MIN,
        r, g, b, 150
    )
    setElementParent(ra_bottom, parent)
    setElementDimension(ra_bottom, dimension)

    local ra_left = createRadarArea(
        MAP_MIN, y,
        x - MAP_MIN,
        h,
        r, g, b, 150
    )
    setElementParent(ra_left, parent)
    setElementDimension(ra_left, dimension)

    local ra_right = createRadarArea(
        x + w, y,
        MAP_MAX - (x + w),
        h,
        r, g, b, 150
    )
    setElementParent(ra_right, parent)
    setElementDimension(ra_right, dimension)
    MapRectangles[id] = {
        parent = parent,
        colshape = col,
        radarareas = {ra_top, ra_bottom, ra_left, ra_right}
    }


    return col
end



function MapArea.destroyMapRectangle(id)
    local data = MapRectangles[id]
    if not data then return false end

    if isElement(data.parent) then
        destroyElement(data.parent)
    end

    MapRectangles[id] = nil
    return true
end
function MapArea.transformMapRectangle(id, x, y, w, h)
    local data = MapRectangles[id]
    if not data then
        outputDebugString("transformMapRectangle: ID '"..tostring(id).."' no existe.", 2)
        return false
    end

    local MAP_MIN = -3000
    local MAP_MAX = 3000

    local ra_top, ra_bottom, ra_left, ra_right =
        data.radarareas[1], data.radarareas[2], data.radarareas[3], data.radarareas[4]


    if isElement(data.colshape) then
        setElementPosition(data.colshape, x, y, -50)
        setColShapeSize(data.colshape, w, h, 200)
    end


    if isElement(ra_top) then
        setElementPosition(ra_top, MAP_MIN, y + h)
        setRadarAreaSize(ra_top,
            MAP_MAX - MAP_MIN,
            MAP_MAX - (y + h)
        )
    end


    if isElement(ra_bottom) then
        setElementPosition(ra_bottom, MAP_MIN, MAP_MIN)
        setRadarAreaSize(ra_bottom,
            MAP_MAX - MAP_MIN,
            y - MAP_MIN
        )
    end

  
    if isElement(ra_left) then
        setElementPosition(ra_left, MAP_MIN, y)
        setRadarAreaSize(ra_left,
            x - MAP_MIN,
            h
        )
    end


    if isElement(ra_right) then
        setElementPosition(ra_right, x + w, y)
        setRadarAreaSize(ra_right,
            MAP_MAX - (x + w),
            h
        )
    end

    return true
end
function MapArea.stopTransformationProgressive(id)
    local data = MapRectangles[id]
    if not data or not data.timers then return false end

    -- matar todos los timers
    for _, t in ipairs(data.timers) do
        if isTimer(t) then
            killTimer(t)
        end
    end

    data.timers = {}
    return true
end
function MapArea.transformMapRectangleProgressive(id, time, x2, y2, w2, h2)
    local data = MapRectangles[id]
    if not data then
        outputDebugString("transformMapRectangleProgressive: No existe ID "..tostring(id), 2)
        return false
    end

    MapArea.stopTransformationProgressive(id)

    data.timers = data.timers or {}

    local x1, y1, _, _, _ = getElementPosition(data.colshape)
    local _, _, z1 = getElementPosition(data.colshape)
    local w1, h1, _ = getColShapeSize(data.colshape)


    local step = 250
    local steps = math.max(1, math.floor(time / step))
    local currentStep = 0

    local function lerp(a, b, t)
        return a + (b - a) * t
    end

    local function tick()
        currentStep = currentStep + 1
        local t = currentStep / steps

        local nx = lerp(x1, x2, t)
        local ny = lerp(y1, y2, t)
        local nw = lerp(w1, w2, t)
        local nh = lerp(h1, h2, t)

        MapArea.transformMapRectangle(id, nx, ny, nw, nh)

        if currentStep >= steps then
            MapArea.stopTransformationProgressive(id)
        end
    end


    local timer = setTimer(tick, step, steps)
    table.insert(data.timers, timer)

    return true
end


function MapArea.calculateCloseZoneLaps(laps, x, y, w, h)
    local zones = {}


    table.insert(zones, {x = x, y = y, w = w, h = h})


    if laps == 1 then return zones end

    local currentX, currentY, currentW, currentH = x, y, w, h

    for i = 2, laps do
        
        if i == laps then

            local px = currentX + math.random() * currentW
            local py = currentY + math.random() * currentH

            table.insert(zones, {
                x = px,
                y = py,
                w = 0,
                h = 0
            })

        else

            local shrinkFactor = math.random(50, 75) / 100

            local newW = currentW * shrinkFactor
            local newH = currentH * shrinkFactor


            local maxOffsetX = currentW - newW
            local maxOffsetY = currentH - newH

   
            local newX = currentX + math.random() * maxOffsetX
            local newY = currentY + math.random() * maxOffsetY


            table.insert(zones, {
                x = newX,
                y = newY,
                w = newW,
                h = newH
            })


            currentX, currentY, currentW, currentH = newX, newY, newW, newH
        end
    end

    return zones
end


-- addCommandHandler("testclose", function(player)
--     local laps = calculateCloseZoneLaps(10, -3000, -3000, 6000, 6000)
--     if isElement(TEST_CLOSE_RECT) and MapRectangles["testzone"] then
--         destroyMapRectangle("testzone")
--         TEST_CLOSE_RECT = nil
--     end
--     local first = laps[1]
--     createMapRectangle("testzone", first.x, first.y, first.w, first.h, 255, 0, 0)
--     TEST_CLOSE_RECT = "testzone"
--     for i = 2, #laps do
--         local target = laps[i]
--         setTimer(function()
--             transformMapRectangleProgressive("testzone", 10000, target.x, target.y, target.w, target.h)
--         end, (i-2) * 10000, 1)
--     end
-- end)