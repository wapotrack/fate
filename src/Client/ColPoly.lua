local ColPolys = { }; 
local climbStartPos = {}
local lastClimbCheck = 0
local climbCheckInterval = 200
function createRadarPolyline(worldID, points, dimension, red, green, blue, alpha, pointSpacing, dynamicRoot)
    if type(points) ~= "table" and type(points) ~= "userdata" then
        return
    end
    if ColPolys and ColPolys[worldID] and isElement(ColPolys[worldID]) then
        ColPolys[worldID]:destroy()
    end
    if not red then
        red = 128
    end
    if not green then
        green = 0
    end
    if not blue then
        blue = 0
    end
    if not alpha then
        alpha = 255
    end
    if not pointSpacing then
        pointSpacing = 100
    end
    local count = 0; 
    ColPolys = ColPolys or {}
    local newPoints = { }; 
    for k, v in pairs( points ) do 
        table.insert( newPoints, v[1] ); 
        table.insert( newPoints, v[2] ); 
    end
    if( #newPoints < 3 ) then 
        return false, 'Not enough points'; 
    end
    ColPolys[worldID] = createColPolygon( 0,0, unpack(newPoints))
    for index, currentPoint in ipairs(points) do
        local currentX, currentY = 0, 0
        local nextX, nextY = 0, 0
        if isElement(currentPoint) then
            currentX = tonumber(getElementData(currentPoint, "posX"))
            currentY = tonumber(getElementData(currentPoint, "posY"))
        else
            currentX, currentY = unpack(currentPoint)
        end
        local pointCount = #points
        local nextPoint = index < pointCount and points[index + 1] or points[1]
        if nextPoint then
            if isElement(nextPoint) then
                nextX = tonumber(getElementData(nextPoint, "posX"))
                nextY = tonumber(getElementData(nextPoint, "posY"))
            else
                nextX, nextY = unpack( nextPoint )
            end
            local dist = getDistanceBetweenPoints2D(currentX, currentY, nextX, nextY)
            local distance = math.floor(dist * 2 / pointSpacing)
            if distance < 1 then
                distance = 1
            end
            local deltaX = (nextX - currentX) / distance
            local deltaY = (nextY - currentY) / distance
            for step = 0, distance, 1 do
                if ColPolys[worldID] and isElement(ColPolys[worldID]) then
                    local radar = createRadarArea(
                            currentX - pointSpacing * 0.5 + deltaX * step,
                            currentY - pointSpacing * 0.5 + deltaY * step,
                            pointSpacing,
                            pointSpacing,
                            red,
                            green,
                            blue,
                            alpha
                        )
                    count = count+1; 
                    setElementParent(
                        radar,
                        ColPolys[worldID]
                    )
                end
            end
        end
    end
    if ColPolys[worldID] and isElement(ColPolys[worldID]) then
        setElementDimension(ColPolys[worldID], dimension)
    end
    return ColPolys[worldID]; 
end

addEvent('ColPoly>Create', true)
addEventHandler('onClientColShapeLeave', root, function(player)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    local pSelf = PlayerManager.Client; 
    if pSelf.world and pSelf.world.id and ColPolys[pSelf.world.id] and isElement(ColPolys[pSelf.world.id]) and pSelf.world.data.state == "alive" then
        local vehicle = getPedOccupiedVehicle(player)
        if not vehicle then
            if climbStartPos[player] then
                local x, y, z = unpack(climbStartPos[player])
                setElementPosition(player, x, y, z)
            else
                local x, y, z = getElementPosition(player)
                local vx, vy, vz = getElementVelocity(player)
                setElementPosition(player, x, y, z + 0.2)
                setElementVelocity(player, -vx, -vy, -vz)
            end
        elseif getVehicleOccupant(vehicle) == player then
            local rx, ry = getElementRotation(vehicle)
            local vx, vy, vz = getElementVelocity(vehicle)
            setElementRotation(vehicle, rx + 180, ry + 180)
            setElementVelocity(vehicle, -vx, -vy, -vz)
        end
    end
end)
setTimer(function()
    local p = localPlayer
    if not isElement(p) then return end
    
    if getTickCount() - lastClimbCheck >= climbCheckInterval then
        if not isPedInVehicle(p) and isPedDoingTask(p, "TASK_SIMPLE_CLIMB") then
            if not climbStartPos[p] then
                climbStartPos[p] = {getElementPosition(p)}
            end
        else
            climbStartPos[p] = nil
        end
        lastClimbCheck = getTickCount()
    end
end,0,0)

addEventHandler('ColPoly>Create', root, function(worldID, points, dimension, red, green, blue, alpha, pointSpacing, dynamicRoot)
    ColPolys[worldID] = createRadarPolyline(worldID, points, dimension, red, green, blue, alpha, pointSpacing, dynamicRoot)
end)

addEvent('ColPoly>Destroy', true)
addEventHandler('ColPoly>Destroy', root, function(worldID)
    if ColPolys[worldID] and isElement(ColPolys[worldID]) then
        ColPolys[worldID]:destroy()
        ColPolys[worldID] = nil
    end
end)