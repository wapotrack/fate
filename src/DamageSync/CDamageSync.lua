local boneSections = {
    pelvis = {
        bones = {1, 2},
        color = tocolor(128, 0, 128, 255),
        name = "Pelvis"},
    torso = {
        bones = {3, 4, 21, 31},
        color = tocolor(0, 0, 255, 255),
        name = "Torso"},
    head = {
        bones = {5, 6, 7, 8},
        color = tocolor(255, 255, 0, 255),
        name = "Head"},
    leftArm = {
        bones = {31, 32, 33, 34, 35, 36}, 
        color = tocolor(0, 255, 0, 255),
        name = "Left Arm"},
    rightArm = {
        bones = {21, 22, 23, 24, 25, 26}, 
        color = tocolor(255, 165, 0, 255), 
        name = "Right Arm"},
    leftLeg = {
        bones = {41, 42, 43, 44},
        color = tocolor(255, 0, 0, 255), 
        name = "Left Leg"},
    rightLeg = {
        bones = {51, 52, 53, 54},
        color = tocolor(255, 255, 0, 255),
        name = "Right Leg"}
}

local firstBone, lastBone = 1, 54

function getBoneInfo(boneID)
    for _, section in pairs(boneSections) do
        for _, bone in ipairs(section.bones) do
            if bone == boneID then
                return section.color, section.name
            end
        end
    end
    return tocolor(255, 255, 255, 255), "Unknown"
end

function getBoneClose(ped, hitX, hitY, hitZ)
    local closestBone, closestDist = nil, 9999
    for i = firstBone, lastBone do
        local bx, by, bz = getPedBonePosition(ped, i)
        if bx then
            local dist = getDistanceBetweenPoints3D(bx, by, bz, hitX, hitY, hitZ)
            if dist < closestDist then
                closestDist = dist
                closestBone = i
            end
        end
    end
    return closestBone, closestDist
end

function isPlayerInCrosshair(targetPlayer)
    if not isElement(targetPlayer) then return false end
    
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local tx, ty, tz = getElementPosition(targetPlayer)
    tz = tz + 0.5
    local maxDistance = 250
    
    local dx, dy, dz = lx - cx, ly - cy, lz - cz
    local distance = math.sqrt(dx*dx + dy*dy + dz*dz)
    
    if distance > 0 then
        dx, dy, dz = dx/distance, dy/distance, dz/distance
        lx, ly, lz = cx + dx*maxDistance, cy + dy*maxDistance, cz + dz*maxDistance
    end
    
    local hit, hitX, hitY, hitZ, hitElement = processLineOfSight(
        cx, cy, cz,
        lx, ly, lz,
        true, true, true, true, false, false, false, false, localPlayer)
    
    return hit and hitElement == targetPlayer
end

local tick = 0; 
util = { }; 

local svg = svgCreate( 50, 50,[[
    <svg 
        width="200" height="200" viewBox="0 0 200 200" xmlns="http://www.w3.org/2000/svg" style="background:white">
        <line x1="40" y1="40" x2="80" y2="80" stroke="white" stroke-width="5" stroke-linecap="round"/>
        <line x1="160" y1="40" x2="120" y2="80" stroke="white" stroke-width="5" stroke-linecap="round"/>
        <line x1="40" y1="160" x2="80" y2="120" stroke="white" stroke-width="5" stroke-linecap="round"/>
        <line x1="160" y1="160" x2="120" y2="120" stroke="white" stroke-width="5" stroke-linecap="round"/>
    </svg>
]] )

local hitParticles = {}
local maxParticles = 5

function createHitParticle(victimElement)
    if #hitParticles >= maxParticles then
        table.remove(hitParticles, 1)
    end
    
    local x, y, z = 0,0,0; 
    if(victimElement and isElement(victimElement)) then 
        x, y, z = getElementPosition(victimElement) 
    else 
        if(victimElement and type(victimElement) == 'table') then  x, y, z = victimElement.x, victimElement.y, victimElement.z end
    end
    
    local particle = {worldX = x,worldY = y,worldZ = z,startTime = getTickCount(),duration = 600, size = 32} 
    table.insert(hitParticles, particle)
end

function updateAndDrawHitParticles()
    local currentTime = getTickCount()
    
    for i = #hitParticles, 1, -1 do
        local particle = hitParticles[i]
        local elapsed = currentTime - particle.startTime
        
        if elapsed >= particle.duration then
            table.remove(hitParticles, i)
        else

            local screenX, screenY = getScreenFromWorldPosition(particle.worldX, particle.worldY, particle.worldZ)
            
            if screenX and screenY then

                local progress = elapsed / particle.duration
                local alpha    = 255
                dxDrawImage(screenX - particle.size/2, screenY - particle.size/2, particle.size, particle.size, svg, 0, 0, 0, tocolor(255, 255, 255, alpha))
            end
        end
    end
end

function friendlyFire(player, target)
    local data = getClientData()
    if not data or not data.world or not data.world.id then return false end
    local world = getClientWorld()
    if not world or not world.Settings then return false end
    if world.Settings.friendlyFire then return false end
    if world.Settings.freeForAll then return false end
    local myTeam = data.world.data and data.world.data.team and data.world.data.team.id
    if not myTeam then return false end
    local members = world.Members
    if not members then return false end
    for _, member in pairs(members) do
        if member.Element == target then
            local tTeam = member.world and member.world.data and member.world.data.team and member.world.data.team.id
            if tTeam and tTeam == myTeam then return true end
            return false
        end
    end
    return false
end

local clientHealingWeapons = {
    [23] = true,
    [17] = true,
    [41] = true,
}

function onClientDamage( attacker, weapon, bodypart, loss )
    cancelEvent( ); 
    if not attacker and weapon == 54 and getPedMoveState(localPlayer) == "climb" then return end
    if ( (attacker and isElement( attacker ) and getElementType( attacker ) == 'player') and ( source ~= attacker )) then 
		if(  invalidWeapons[weapon]  ) then 
            if( attacker == localPlayer and source and isElement(source) and ( clientHealingWeapons[weapon] or not friendlyFire( attacker, source ) )) then 
                local stun = not isPedAiming(source) 
                local move = {"forwards", "backwards", "left", "right"} 
                local moveState = getPedMoveState( source )
                if (  stun ) then 
                    if( getPedControlState( source, 'jump' ) or moveState == 'fall' or moveState == 'jump' or moveState == 'swim' ) then 
                        stun = false; 
                    end
                end 
                local sposition = source.position; 
                local args = {attacker = attacker, bodypart = bodypart, weapon = weapon,  noeffect = true, stun = false,loss = loss;stun = stun;  hit = { x = sposition.x, y = sposition.y, z = sposition.z }}
        		triggerServerEvent( 'A/D > SKINHIT UNHANDLED', source, args ); 
            	return 
            end 
            return 
        end 
        if ( source and isElement( source ) and ( not invalidWeapons[weapon] ) ) then 

            if (weapon == 25 or weapon == 26 or weapon == 27) and attacker == localPlayer and (not friendlyFire(attacker, source)) then
                local stun = not isPedAiming(source)
                local moveState = getPedMoveState(source)
            if stun then 
                if getPedControlState(source, 'jump') or moveState == 'fall' or moveState == 'jump' or moveState == 'swim' then 
                    stun = false
                end
            end
            
            local sposition = source.position
            local args = {attacker = attacker, bodypart = bodypart, weapon = weapon, noeffect = true, stun = stun, loss = loss, hit = {x = sposition.x, y = sposition.y, z = sposition.z}}
                triggerServerEvent('A/D > SKINHIT UNHANDLED', source, args)
                return
            end

            if ( (not friendlyFire( attacker, source ) ) ) then
                if ( localPlayer == attacker ) then 
                    if ( (isPedInVehicle( source ) and weapon == 34) or ( meleeweaps[weapon] ) ) then 
                        local args = {attacker = attacker, bodypart = bodypart, weapon = weapon,  noeffect = true, } 
                        triggerServerEvent( 'A/D > SKINHIT UNHANDLED', source, args ); 
                    end 
                end 
            end
        end
    else 
        if ( localPlayer == source ) then
            triggerServerEvent( 'A/D > SKINHIT NOENEMY', source, weapon, loss );    
        end 
    end
end 
addEventHandler( 'onClientPlayerDamage', root, onClientDamage)

addEventHandler('onClientPlayerChoke', localPlayer, function()
    cancelEvent()
end)

function isPedAiming(thePedToCheck)
    if not isElement(thePedToCheck) then return false end
    if getElementType(thePedToCheck) ~= "player" and getElementType(thePedToCheck) ~= "ped" then return false end
    
    local currentTask = getPedTask(thePedToCheck, "secondary", 0)
    return currentTask == "TASK_SIMPLE_USE_GUN" or isPedDoingGangDriveby(thePedToCheck)
end

function isPedJumping(thePedToCheck)
    if not isElement(thePedToCheck) then return false end
    
    local primaryTask = getPedTask(thePedToCheck, "primary", 2) or ""
    local secondaryTask = getPedTask(thePedToCheck, "secondary", 2) or ""
    
    return (primaryTask == "TASK_COMPLEX_JUMP" or primaryTask == "TASK_COMPLEX_IN_AIR_AND_LAND" or secondaryTask == "TASK_SIMPLE_IN_AIR")
end

function isPedOnFoot(thePedToCheck)
    if not isElement(thePedToCheck) then return false end
    
    local primaryTask = getPedTask(thePedToCheck, "primary", 2) or ""
    return primaryTask == "TASK_SIMPLE_PLAYER_ON_FOOT"
end

local lastStates = {} 

addEventHandler("onClientRender", root, function()
    for _, p in ipairs(getElementsByType("player")) do 
        if not lastStates[p] then  lastStates[p] = { aim = 0, run = 0 } end 

        if isPedAiming(p) then 
            lastStates[p].aim = 0
        else
            if lastStates[p].aim == 0 then  lastStates[p].aim = getTickCount() end
        end 

        if getPedControlState(p, "forwards") or getPedControlState(p, "sprint") then 
            lastStates[p].run = 0
        else
            if lastStates[p].run == 0 then lastStates[p].run = getTickCount() end
        end 
    end
end)

function handleWeaponFire(weapon, ammo, ammoInClip, hitX, hitY, hitZ, hitElement)
    if source ~= localPlayer then return end
    if not isElement(hitElement) then return end 
    local pType = getElementType(hitElement)
    if not hitElement or pType ~= 'ped' and pType ~= 'player' then return end
    
    if weapon == 34 then
        if not isPlayerInCrosshair(hitElement) then return end
    end
    
    local bone, dist = getBoneClose(hitElement, hitX, hitY, hitZ)
    if not invalidWeapons[weapon] and weapon ~= 27 and weapon ~= 25 and weapon ~= 26 then
        local _, bodyPart = getBoneInfo(bone)
        local distance = getDistanceBetweenPoints3D(source.position, hitElement.position) 
        if pType == 'player' then 
            local stun = not isPedAiming(hitElement) 
            local move = {"forwards", "backwards", "left", "right"} 
            local moveState = getPedMoveState( hitElement )
            if ( stun ) then 
                if( getPedControlState( hitElement, 'jump' ) or moveState == 'fall' or moveState == 'jump' or moveState == 'swim' ) then 
                    stun = false; 
                end
            end
            if (clientHealingWeapons[weapon] or not friendlyFire( source, hitElement )) then
                triggerServerEvent('A/D > SKINHIT UNHANDLED', hitElement, {attacker = source, bodypart = bodyPart, hit = { x=hitX, y=hitY, z=hitZ }, weapon = weapon,  distance = distance, noeffect = false, stun = stun})  
            end
        end
    end
end

addEventHandler('onClientPlayerWeaponFire', localPlayer, handleWeaponFire)
addEvent('createHitParticle', true)
addEventHandler( 'createHitParticle', root, function(pos)
    createHitParticle(pos)
end)

addEventHandler( 'onClientRender', root, function ( )
    updateAndDrawHitParticles( )
end )

--[[Original headshot detection code (unmodified)
addEventHandler('onClientPlayerWeaponFire', root, function(weapon, ammo, ammoInClip, hitX, hitY, hitZ, hitElement)
    if source == localPlayer then
        if hitElement then 
            local bonePosition = Vector3(getPedBonePosition(hitElement, 7))
            local distance = getDistanceBetweenPoints3D(bonePosition, Vector3(hitX, hitY, hitZ))
            if distance < 0.19 then 
                setPedHeadless(hitElement, true)
                if getElementType(hitElement) == 'player' then  
                    triggerServerEvent('onHeadshot', resourceRoot, hitElement)
                else 
                    killPed(hitElement)
                end 
            end
        end
    end
end)]]