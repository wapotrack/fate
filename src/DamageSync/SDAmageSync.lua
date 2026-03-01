function handleDamage(attacker, weapon, distance)
    evaluateDamage(source, attacker, weapon, loss)
    CheckDamageInformer(source, attacker, weapon, loss)
end

addEvent("A/D > SKINHIT FIRED", true)
addEventHandler("A/D > SKINHIT FIRED", root, handleDamage)

local stunAnimations = {
    "hitA_1",
    "hitA_2",
    "hitA_3",
    -- "DAM_armR_frmBK",
    -- "DAM_armR_frmFT",
    -- "DAM_armR_frmRT",
    -- "DAM_LegL_frmBK",
    -- "DAM_LegL_frmFT",
    -- "DAM_LegL_frmLT",
    -- "DAM_LegR_frmBK",
    -- "DAM_LegR_frmFT",
    -- "DAM_LegR_frmRT",
}

local lastStun = {}
local isStunned = {}

stunningWeapons = {
    [33] = true; 
    [34] = true; 
    [25] = true; 
    [27] = false; 
}

function unhandledDamage(args)
    local defaultDmg = weaponDamage[args.weapon + 1]
    local loss = weaponDamage[args.weapon + 1]

    if loss < defaultDmg then loss = defaultDmg end
    if args.loss then  loss = args.loss; end

    if stunningWeapons[args.weapon] and args.stun and not isStunned[source] then
        if  loss > 20  then
            local now = getTickCount()
            if not lastStun[source] or now - lastStun[source] >= 1500  then
                isStunned[source] = true
                lastStun[source] = now
                toggleMovementControls( source, false )
                local anim = stunAnimations[math.random(#stunAnimations)]
                setPedAnimation(source, "ped", anim, -1, false, true, false, false)
                setTimer(function(p)
                    if isElement(p) then
                        setPedAnimation(p, false)
                        toggleMovementControls( p, true )
                        isStunned[p] = false
                    end
                end, 1000, 1, source)
            end
        end
    end

    evaluateDamage(source, args.attacker, args.weapon, loss, args.noeffect, args.bodypart, args.hit, args.stun )
end

addEvent("A/D > SKINHIT UNHANDLED", true)
addEventHandler("A/D > SKINHIT UNHANDLED", root, unhandledDamage)

function noEnemy(weapon, loss)
    evaluateDamage(client, nil, weapon, loss)
end

addEvent("A/D > SKINHIT NOENEMY", true)
addEventHandler("A/D > SKINHIT NOENEMY", root, noEnemy)

function toggleMovementControls( player, toggle )
    local movements = {"fire", "action"}
    for k, v in pairs( movements ) do toggleControl( player, v, toggle ) end; 
end 

local healingWeapons = {
    [23] = true,
    [17] = true,
    [41] = true,
}

local function isHeadshot(bodypart)
    if type(bodypart) == 'string' then
        return bodypart:lower() == 'head'
    end
    return bodypart == 9
end

local function getPlayerWorldSetting(player, setting)
    local pSelf = PlayersManager and PlayersManager.getPlayerFromElement and PlayersManager.getPlayerFromElement(player)
    if pSelf and pSelf.world and pSelf.world.id then
        local world = Worlds.Instances[pSelf.world.id]
        if world and world.Settings then
            return world.Settings[setting]
        end
    end
    return nil
end

function evaluateDamage(player, attacker, weapon, loss, noeffect, bodypart, hit)
    local originalLoss = loss

    local isFriendlyFire = false
    if attacker and isElement(attacker) and player ~= attacker then
        local aSelf = PlayersManager and PlayersManager.getPlayerFromElement and PlayersManager.getPlayerFromElement(attacker)
        local pSelf = PlayersManager and PlayersManager.getPlayerFromElement and PlayersManager.getPlayerFromElement(player)
        if aSelf and pSelf and aSelf.world and pSelf.world and aSelf.world.id and pSelf.world.id and aSelf.world.id == pSelf.world.id then
            local world = Worlds.Instances[aSelf.world.id]
            if not (world and world.Settings and world.Settings.freeForAll) then
                local aTeam = aSelf.world.data and aSelf.world.data.team and aSelf.world.data.team.id
                local pTeam = pSelf.world.data and pSelf.world.data.team and pSelf.world.data.team.id
                if aTeam and pTeam and aTeam == pTeam then
                    isFriendlyFire = true
                end
            end
        end
    end

    if healingWeapons[weapon] and attacker and isElement(attacker) then
        local hp = getElementHealth(player)
        local maxHp = 100
        local pSelf = PlayersManager and PlayersManager.getPlayerFromElement and PlayersManager.getPlayerFromElement(player)
        if pSelf and pSelf.world and pSelf.world.id then
            local world = Worlds.Instances[pSelf.world.id]
            if world and world.Settings then
                maxHp = world.Settings.player_health or 100
            end
        end
        local newHp = math.min(hp + loss, maxHp)
        setElementHealth(player, newHp)
        if attacker and isElement(attacker) then
            triggerClientEvent(attacker, "createHitParticle", attacker, hit)
        end
        triggerEvent("onCustomHit", player, attacker, weapon, bodypart, 0, isFriendlyFire)
        return
    end

    if isFriendlyFire then
        local pSelf = PlayersManager.getPlayerFromElement(player)
        if pSelf and pSelf.world and pSelf.world.id then
            local world = Worlds.Instances[pSelf.world.id]
            if world and world.Settings and not world.Settings.friendlyFire then
                triggerEvent("onCustomHit", player, attacker, weapon, bodypart, 0, true)
                return
            end
        end
    end

    local hp = getElementHealth(player)
    local armor = getPedArmor(player)
    
    if( loss > hp + armor ) then 
        loss = hp + armor; 
        originalLoss = hp+armor; 
    end 
    if armor > 0 then
        if armor >= loss then
            armor = armor - loss
            loss = 0
        else
            loss = loss - armor
            armor = 0
        end
        setPedArmor(player, armor)
    end
    triggerEvent( "onCustomHit", player, attacker, weapon, bodypart, originalLoss, isFriendlyFire )

    if( attacker and isElement( attacker ) ) then 
        triggerClientEvent( attacker, "createHitParticle", attacker, hit )
    end

    if attacker and isElement(attacker) and player ~= attacker and bodypart then
        local hsEnabled = getPlayerWorldSetting(player, 'headshot')
        local isHS = isHeadshot(bodypart)
        if isHS and hsEnabled then
            setPedHeadless(player, true)
            killPed(player, attacker, weapon)
            return
        end
    end

    local die = false
    if hp - loss < 1 then
        die = true
        killPed(player, attacker and attacker or nil, weapon)
    else
        setElementHealth(player, hp - loss)
    end
end

addEventHandler('onPlayerSpawn', root, function()
    if isPedHeadless(source) then
        setPedHeadless(source, false)
    end
end)
