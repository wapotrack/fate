local CONFIG = {
    BOMB_MODEL_ID = 1252,
    EXPLOSION_TYPE = 10,
    PLANT_TIME = 2000,
    DETONATION_RADIUS = 2.0,
    PLANT_DISTANCE = 0.6,
    BOMB_HEIGHT_OFFSET = -0.85
}

Mines = {}
Mines.playerMines = {}
Mines.activeMines = {}
Mines.nextMineID = 1
Mines.plantingPlayers = {}

function Mines.getPlayerMines(player)
    return Mines.playerMines[player] or 0
end

function Mines.setPlayerMines(player, amount)
    if not isElement(player) then return false end
    Mines.playerMines[player] = math.max(0, amount)
    Mines.syncPlayerMines(player)
    return true
end

function Mines.addPlayerMines(player, amount)
    if not isElement(player) then return false end
    local current = Mines.getPlayerMines(player)
    return Mines.setPlayerMines(player, current + amount)
end

function Mines.removePlayerMine(player)
    if not isElement(player) then return false end
    local current = Mines.getPlayerMines(player)
    if current <= 0 then return false end
    return Mines.setPlayerMines(player, current - 1)
end

function Mines.syncPlayerMines(player)
    local amount = Mines.getPlayerMines(player)
    triggerClientEvent(player, "minas:syncPlayerMines", resourceRoot, amount)
end

function Mines.canPlaceMine(player)
    if not isElement(player) then return false end
    if isPedInVehicle(player) then return false end
    if isPedDead(player) then return false end
    if Mines.plantingPlayers[player] then return false end
    if Mines.getPlayerMines(player) <= 0 then return false end
    local pSelf = PlayersManager and PlayersManager.getPlayerFromElement and PlayersManager.getPlayerFromElement(player)
    if not pSelf or not pSelf.world or not pSelf.world.id then return false end
    local world = Worlds.Instances[pSelf.world.id]
    if not world then return false end
    local roundState = world.MapManager.RoundState
    if roundState ~= 'started' then return false end
    return true
end

function Mines.calculatePosition(player)
    local x, y, z = getElementPosition(player)
    local groundZ = z + CONFIG.BOMB_HEIGHT_OFFSET
    local rotZ = getPedRotation(player)
    x = x + (math.sin(math.rad(-rotZ)) * CONFIG.PLANT_DISTANCE)
    y = y + (math.cos(math.rad(-rotZ)) * CONFIG.PLANT_DISTANCE)
    return x, y, groundZ
end

function Mines.createMineObject(x, y, z, dimension, interior)
    local object = createObject(CONFIG.BOMB_MODEL_ID, x, y, z, -90, 0, 0)
    if not object then return nil, nil end
    setElementDimension(object, dimension)
    setElementInterior(object, interior)
    local colShape = createColSphere(x, y, z, CONFIG.DETONATION_RADIUS)
    if not colShape then
        if isElement(object) then destroyElement(object) end
        return nil, nil
    end
    setElementDimension(colShape, dimension)
    setElementInterior(colShape, interior)
    return object, colShape
end

function Mines.setupCollision(colShape, mineID)
    addEventHandler("onColShapeHit", colShape, function(hitElement, matchingDimension)
        if not matchingDimension then return end
        if getElementType(hitElement) ~= "vehicle" then return end
        Mines.detonateByID(mineID)
    end)
end

function Mines.placeMine(player)
    if not isElement(player) then return end
    local x, y, z = Mines.calculatePosition(player)
    local dimension = getElementDimension(player)
    local interior = getElementInterior(player)
    local object, colShape = Mines.createMineObject(x, y, z, dimension, interior)
    if not object or not colShape then
        Mines.plantingPlayers[player] = nil
        return
    end
    local mineID = Mines.nextMineID
    Mines.activeMines[mineID] = {
        object = object,
        colshape = colShape,
        x = x, y = y, z = z,
        creator = player
    }
    Mines.nextMineID = Mines.nextMineID + 1
    Mines.setupCollision(colShape, mineID)
    Mines.removePlayerMine(player)
    Mines.plantingPlayers[player] = nil
    triggerClientEvent(root, "minas:onMineCreated", resourceRoot, mineID, object, x, y, z)
end

function Mines.detonateByID(mineID)
    local data = Mines.activeMines[mineID]
    if not data then return end
    local x, y, z = data.x, data.y, data.z
    if isElement(data.object) then
        x, y, z = getElementPosition(data.object)
        destroyElement(data.object)
    end
    if isElement(data.colshape) then
        destroyElement(data.colshape)
    end
    createExplosion(x, y, z, CONFIG.EXPLOSION_TYPE, data.creator)
    Mines.activeMines[mineID] = nil
    triggerClientEvent(root, "minas:onMineDetonated", resourceRoot, mineID, nil, x, y, z)
end

function Mines.clearPlayerMines(player)
    Mines.playerMines[player] = 0
    Mines.plantingPlayers[player] = nil
    Mines.syncPlayerMines(player)
    for mineID, data in pairs(Mines.activeMines) do
        if data.creator == player then
            if isElement(data.object) then destroyElement(data.object) end
            if isElement(data.colshape) then destroyElement(data.colshape) end
            Mines.activeMines[mineID] = nil
            triggerClientEvent(root, "minas:onMineDetonated", resourceRoot, mineID, nil, data.x, data.y, data.z)
        end
    end
end

function Mines.clearWorldMines(worldID)
    local world = Worlds.Instances[worldID]
    if not world then return end
    local dimension = world.Dimension
    for mineID, data in pairs(Mines.activeMines) do
        if isElement(data.object) and getElementDimension(data.object) == dimension then
            if isElement(data.object) then destroyElement(data.object) end
            if isElement(data.colshape) then destroyElement(data.colshape) end
            Mines.activeMines[mineID] = nil
        end
    end
    local players = Worlds.getPlayers(worldID)
    for _, pSelf in ipairs(players) do
        if isElement(pSelf.Element) then
            Mines.playerMines[pSelf.Element] = 0
            Mines.syncPlayerMines(pSelf.Element)
        end
    end
end

addCommandHandler("colocarmina", function(player)
    if not Mines.canPlaceMine(player) then return end
    Mines.plantingPlayers[player] = true
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant", 4000, false, false, false, false)
    local x, y, z = getElementPosition(player)
    triggerClientEvent(root, "minas:onPlantStart", resourceRoot, x, y, z)
    setTimer(function(p)
        if isElement(p) then
            Mines.placeMine(p)
            setElementFrozen(p, false)
            setPedAnimation(p)
        else
            Mines.plantingPlayers[p] = nil
        end
    end, CONFIG.PLANT_TIME, 1, player)
end)

addEvent("minas:onMineShot", true)
addEventHandler("minas:onMineShot", resourceRoot, function(shotObject)
    if not isElement(client) then return end
    if not isElement(shotObject) then return end
    for mineID, data in pairs(Mines.activeMines) do
        if data.object == shotObject then
            Mines.detonateByID(mineID)
            return
        end
    end
end)

addEvent("minas:requestSync", true)
addEventHandler("minas:requestSync", resourceRoot, function()
    if not isElement(client) then return end
    Mines.syncPlayerMines(client)
end)

addEventHandler("onPlayerQuit", root, function()
    Mines.clearPlayerMines(source)
end)
