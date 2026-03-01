local playerMinesCount = 0
local activeMines = {}
local mineObjects = {}

addEvent("minas:syncPlayerMines", true)
addEventHandler("minas:syncPlayerMines", resourceRoot, function(amount)
    playerMinesCount = tonumber(amount) or 0
end)

addEvent("minas:onPlantStart", true)
addEventHandler("minas:onPlantStart", resourceRoot, function(x, y, z)
end)

addEvent("minas:onMineCreated", true)
addEventHandler("minas:onMineCreated", resourceRoot, function(mineID, object, x, y, z)
    activeMines[mineID] = { x = x, y = y, z = z }
    if isElement(object) then
        mineObjects[object] = mineID
    end
end)

addEvent("minas:onMineDetonated", true)
addEventHandler("minas:onMineDetonated", resourceRoot, function(mineID, object, x, y, z)
    activeMines[mineID] = nil
    if object then
        mineObjects[object] = nil
    end
end)

addEventHandler("onClientPlayerWeaponFire", localPlayer, function(weapon, ammo, ammoInClip, hitX, hitY, hitZ, hitElement)
    if not isElement(hitElement) then return end
    if getElementType(hitElement) ~= "object" then return end
    if mineObjects[hitElement] then
        triggerServerEvent("minas:onMineShot", resourceRoot, hitElement)
    end
end)

function getLocalPlayerMines()
    return playerMinesCount
end

function getActiveMinesData()
    return activeMines
end
