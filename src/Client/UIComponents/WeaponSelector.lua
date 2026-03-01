local screen = Vector2(guiGetScreenSize());
local _client; 


sortWeaponNames = {};
convertWeaponNamesToID = {
    golfclub = 2, 
    nightstick = 3, 
    knife = 4, 
    bat = 5, 
    shovel = 6, 
    poolstick = 7, 
    katana = 8, 
    saw = 9, 
    colt45 = 22, 
    silenced = 23, 
    deagle = 24, 
    shotgun = 25, 
    sawnoff = 26, 
    spas12 = 27, 
    uzi = 28, 
    mp5 = 29, 
    ak47 = 30, 
    m4 = 31, 
    tec9 = 32, 
    rifle = 33, 
    sniper = 34, 
    rpg = 35, 
    heatseek = 36, 
    flame = 37, 
    minigun = 38, 
    grenade = 16, 
    teargas = 17, 
    molotov = 18, 
    satchel = 39, 
    spraycan = 41, 
    fireextinguisher = 42, 
    camera = 43, 
    nightvision = 44, 
    infrared = 45, 
    parachute = 46
};
convertWeaponIDToNames = {
    [2] = "golfclub", 
    [3] = "nightstick", 
    [4] = "knife", 
    [5] = "bat", 
    [6] = "shovel", 
    [7] = "poolstick", 
    [8] = "katana", 
    [9] = "saw", 
    [22] = "colt45", 
    [23] = "silenced", 
    [24] = "deagle", 
    [25] = "shotgun", 
    [26] = "sawnoff", 
    [27] = "spas12", 
    [28] = "uzi", 
    [29] = "mp5", 
    [30] = "ak47", 
    [31] = "m4", 
    [32] = "tec9", 
    [33] = "rifle", 
    [34] = "sniper", 
    [35] = "rpg", 
    [36] = "heatseek", 
    [37] = "flame", 
    [38] = "minigun", 
    [16] = "grenade", 
    [17] = "teargas", 
    [18] = "molotov", 
    [39] = "satchel", 
    [41] = "spraycan", 
    [42] = "fireextinguisher", 
    [43] = "camera", 
    [44] = "nightvision", 
    [45] = "infrared", 
    [46] = "parachute"
};

local function canPlayerOpenMenu()
    local data = getClientData()
    if not data then return false, "No player data" end
    if not data.world or not data.world.id then
        return false, "No estás en un mundo"
    end

    local worldData = WorldManager.instances[data.world.id]
    if not worldData then return false, "World data not found" end

    local roundState = worldData.MapManager and worldData.MapManager.RoundState or 'waiting'
    if roundState ~= 'started' and roundState ~= 'startingMap' and roundState ~= 'countdown' then
        return false, "Solo puedes seleccionar armas durante la ronda"
    end

    local playerData = data.world.data
    if not playerData or not playerData.team or not playerData.team.id or playerData.team.sub then
        return false, "Debes tener un equipo válido"
    end
    if playerData.fired then
        return false, "No puedes seleccionar armas después de disparar"
    end

    if not playerData.state or playerData.state ~= 'alive' then
        return false, "Debes estar vivo para seleccionar armas"
    end

    return true
end

getTacticsData = function ( key )
    local data = getClientData()
    if not data or not data.world or not data.world.id then return false end
    local worldData = WorldManager.instances[data.world.id]
    if not worldData or not worldData.Weapons then return false end

    if key == 'weaponspack' then
        local pack = {}
        for _, w in ipairs(worldData.Weapons) do
            local name = convertWeaponIDToNames[w.id]
            if name then
                pack[name] = w.ammo
            end
        end
        return pack
    elseif key == 'weapon_balance' then
        local bal = {}
        for _, w in ipairs(worldData.Weapons) do
            local name = convertWeaponIDToNames[w.id]
            if name then
                bal[name] = w.limit
            end
        end
        return bal
    elseif key == 'weapon_slots' then
        return 0  -- unlimited
    elseif key == 'weapon_slot' then
        return {}  -- use default slots
    end
    return false; 
end 

weaponSave = { }

addEventHandler( 'onClientResourceStart', root, function ( )
    _client = xmlLoadFile("config.xml");
    if not _client then
        _client = xmlCreateFile("config.xml", "config");
    end;
end )


onClientGUIClick = function(serverMouseButton, __, __, __) --[[ Line: 888 ]]
    if serverMouseButton ~= "left" then
        return;
    else
        if source == weapon_accept then
            guiSetVisible(weapon_window, false);
            showCursor( false )
            local serverSelectedIDs = {};
            for serverWeaponKey in pairs(weaponSave) do
                local serverWeaponId = convertWeaponNamesToID[serverWeaponKey];
                table.insert(serverSelectedIDs, serverWeaponId);
            end;
            local data = getClientData()
            local worldID = data.world.id
            triggerServerEvent('onPlayerSelectWeapons', localPlayer, worldID, serverSelectedIDs)
        end;
        if source == weapon_close then
            guiSetVisible(weapon_window, false);
            showCursor( false )
        end;
        if source == weapon_memory then
            if guiCheckBoxGetSelected(weapon_memory) then
                weaponMemory = true;
                local serverSortedWeapons = {};
                for __, serverSelectedWeaponItem in ipairs(weapon_items) do
                    if guiGetProperty(serverSelectedWeaponItem.gui, "ImageColours") == "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF" then
                        table.insert(serverSortedWeapons, guiGetText(serverSelectedWeaponItem.name));
                    end;
                end;
                if #serverSortedWeapons > 1 then
                    table.sort(serverSortedWeapons, function(serverWeaponA, serverWeaponB) --[[ Line: 977 ]]
                        return serverWeaponA < serverWeaponB;
                    end);
                end;
                local serverWeaponXmlNode = xmlFindChild(_client, "weaponpack", 0) or xmlCreateChild(_client, "weaponpack");
                xmlNodeSetAttribute(serverWeaponXmlNode, "selected", toJSON(serverSortedWeapons));
            else
                weaponMemory = false;
                local serverOldWeaponNode = xmlFindChild(_client, "weaponpack", 0);
                if serverOldWeaponNode then
                    xmlDestroyNode(serverOldWeaponNode);
                end;
            end;
            xmlSaveFile(_client);
        end;
        if isElement(weapon_window) and guiGetVisible(weapon_window) then
            local serverWeaponClicked = false;
            for __, serverClickedWeaponItem in ipairs(weapon_items) do
                if source == serverClickedWeaponItem.gui then
                    local serverWeaponSlotInfo = getTacticsData("weapon_slot") or {};
                    serverWeaponClicked = true;
                    local serverClickedWeaponName = guiGetText(serverClickedWeaponItem.name);
                    if guiGetProperty(serverClickedWeaponItem.gui, "ImageColours") ~= "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF" then
                        iprint('clicked', serverClickedWeaponName, getTickCount())
                        local serverClickedWeaponId = convertWeaponNamesToID[serverClickedWeaponName];
                        local serverWeaponSlotNumber = tonumber(serverWeaponSlotInfo[serverClickedWeaponName]) or serverClickedWeaponId and getSlotFromWeapon(serverClickedWeaponId) or 13;
                        
                        -- Check team limit
                        local data = getClientData()
                        if not data then break end
                        local worldData = WorldManager.instances[data.world.id]
                        if not worldData then break end
                        local serverWeaponBalanceData = getTacticsData("weapon_balance") or {};
                        local limit = tonumber(serverWeaponBalanceData[serverClickedWeaponName]) or 0
                        local isAvailable = true
                        if limit > 0 then
                            local teamID = data.world.data.team.id
                            local weaponData
                            for _, w in ipairs(worldData.Weapons) do
                                if w.id == serverClickedWeaponId then
                                    weaponData = w
                                    break
                                end
                            end
                            if weaponData then
                                local teamCount = weaponData.teams and weaponData.teams[teamID] or 0
                                if teamCount >= limit then
                                    isAvailable = false
                                    outputChatBox("Weapon limit reached for your team", 255, 0, 0)
                                    break
                                end
                            end
                        end
                        if not isAvailable then break end
                        
                        for __, serverConflictWeaponItem in ipairs(weapon_items) do
                            if guiGetProperty(serverConflictWeaponItem.gui, "ImageColours") == "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF" then
                                local serverOtherWeaponName = guiGetText(serverConflictWeaponItem.name);
                                local serverOtherWeaponId = convertWeaponNamesToID[serverOtherWeaponName];
                                if serverWeaponSlotNumber == (tonumber(serverWeaponSlotInfo[serverOtherWeaponName]) or serverOtherWeaponId and getSlotFromWeapon(serverOtherWeaponId) or 13) then
                                    guiSetProperty(serverConflictWeaponItem.gui, "ImageColours", "tl:00000000 tr:00000000 bl:00000000 br:00000000");
                                    weaponSave[serverOtherWeaponName] = nil;
                                end;
                            end;
                        end;
                        local serverCurrentSlotLimit = getTacticsData("weapon_slots") or 0;
                        local serverCurrentSelectedCount = 0;
                        for __ in pairs(weaponSave) do
                            serverCurrentSelectedCount = serverCurrentSelectedCount + 1;
                        end;
                        if serverCurrentSlotLimit == 0 or serverCurrentSelectedCount < serverCurrentSlotLimit then
                            guiSetProperty(serverClickedWeaponItem.gui, "ImageColours", "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF");
                            weaponSave[serverClickedWeaponName] = true;
                            break;
                        else
                            break;
                        end;
                    elseif guiGetProperty(serverClickedWeaponItem.gui, "ImageColours") == "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF" then
                        guiSetProperty(serverClickedWeaponItem.gui, "ImageColours", "tl:00000000 tr:00000000 bl:00000000 br:00000000");
                        weaponSave[serverClickedWeaponName] = nil;
                        break;
                    else
                        break;
                    end;
                end;
            end;
            if serverWeaponClicked then
                updateSaveWeapons();
            end;
        end;
        return;
    end;
end;



addEventHandler( 'onClientGUIClick', root, onClientGUIClick)

updateSaveWeapons = function() --[[ Line: 1026 ]]
    local serverSavedWeaponsNode = xmlFindChild(_client, "weaponpack", 0) or xmlCreateChild(_client, "weaponpack");
    local serverOldSavedWeapons = fromJSON(xmlNodeGetAttribute(serverSavedWeaponsNode, "selected") or "[ [ ] ]");
    local serverNewSavedWeapons = {};
    for serverSavedWeaponKey2, __ in pairs(weaponSave or {}) do
        table.insert(serverNewSavedWeapons, serverSavedWeaponKey2);
    end;
    if #serverNewSavedWeapons > 1 then
        table.sort(serverNewSavedWeapons, function(serverWeaponNameA, serverWeaponNameB) --[[ Line: 1034 ]]
            return serverWeaponNameA < serverWeaponNameB;
        end);
    end;
    local serverIsSameSelection = true;
    for serverOldIndex, serverOldWeaponName in ipairs(serverOldSavedWeapons) do
        if serverOldWeaponName ~= serverNewSavedWeapons[serverOldIndex] then
            serverIsSameSelection = false;
            break;
        end;
    end;
    if #serverOldSavedWeapons ~= #serverNewSavedWeapons or #serverOldSavedWeapons == 0 then
        serverIsSameSelection = false;
    end;
    weaponMemory = serverIsSameSelection;
    if isElement(weapon_window) then
        guiCheckBoxSetSelected(weapon_memory, serverIsSameSelection);
    
    end;
end;
remakeWeaponsPack = function() --[[ Line: 1294 ]]
    if not isElement(weapon_window) then
        return;
    else
        local data = getClientData()
        if not data then return end
        if( not data.world ) then return end; 
        
        local worldData = WorldManager.instances[data.world.id]
        if not worldData then return end
        local serverWeaponAmmoData = getTacticsData("weaponspack") or {};
        local serverWeaponBalanceData = getTacticsData("weapon_balance") or {};
        iprint(serverWeaponAmmoData)
        if not getTacticsData("weapon_cost") then
            local __ = {};
        end;
        local serverSortedWeaponList = {};
        for serverWeaponEntry in pairs(serverWeaponAmmoData) do
            if serverWeaponEntry ~= nil then
                table.insert(serverSortedWeaponList, serverWeaponEntry);
            end;
        end;
        local serverSlotPriority = {
            [2] = 1, 
            [3] = 2, 
            [4] = 2, 
            [5] = 3, 
            [6] = 3
        };
        table.sort(serverSortedWeaponList, function(serverSortWeaponA, serverSortWeaponB) --[[ Line: 1302 ]]
            -- upvalues: v574 (ref)
            local serverWeaponIdA = convertWeaponNamesToID[serverSortWeaponA] or 46;
            local serverWeaponIdB = convertWeaponNamesToID[serverSortWeaponB] or 46;
            local serverSlotA = getSlotFromWeapon(serverWeaponIdA);
            local serverSlotB = getSlotFromWeapon(serverWeaponIdB);
            local serverPriorityA = serverSlotPriority[serverSlotA] or 4;
            local serverPriorityB = serverSlotPriority[serverSlotB] or 4;
            return serverPriorityA == serverPriorityB and not (serverWeaponIdA >= serverWeaponIdB) or serverPriorityA < serverPriorityB;
        end);
        iprint(serverSortedWeaponList)
        local serverItemX = 0;
        local serverItemY = 0;
        for serverItemIndex = 1, math.max(#weapon_items, #serverSortedWeaponList) do
            if serverItemIndex <= #serverSortedWeaponList then
                local serverCurrentWeapon = serverSortedWeaponList[serverItemIndex];
                local serverClipSize = 0;
                local serverCurrentWeaponId = convertWeaponNamesToID[serverCurrentWeapon] or 16;
                if serverCurrentWeaponId >= 16 and serverCurrentWeaponId <= 18 or serverCurrentWeaponId >= 22 and serverCurrentWeaponId <= 39 or serverCurrentWeaponId >= 41 and serverCurrentWeaponId <= 43 then
                    serverClipSize = tonumber(getWeaponProperty(serverCurrentWeaponId, "pro", "maximum_clip_ammo")) or 1;
                end;
                local serverAmmoText = math.max(0, math.floor(tonumber(serverWeaponAmmoData[serverCurrentWeapon]) - serverClipSize)) .. "-" .. math.min(tonumber(serverWeaponAmmoData[serverCurrentWeapon]), serverClipSize);
                if #weapon_items < serverItemIndex then
                    local serverWeaponGui = guiCreateStaticImage(serverItemX, serverItemY, 64, 84, "assets/images/color_pixel.png", false, weapon_scroller);
                    local serverWeaponIcon = guiCreateStaticImage(2, 5, 60, 64, "assets/images/hud/fist.png", false, serverWeaponGui);
                    guiSetEnabled(serverWeaponIcon, false);
                    local serverAmmoLabel = guiCreateLabel(1, 60, 62, 20, serverClipSize > 1 and serverAmmoText or serverClipSize == 1 and serverWeaponAmmoData[serverCurrentWeapon] or "", false, serverWeaponGui);
                    guiLabelSetHorizontalAlign(serverAmmoLabel, "center", false);
                    guiLabelSetVerticalAlign(serverAmmoLabel, "center");
                    guiSetEnabled(serverAmmoLabel, false);
                    local serverNameLabel = guiCreateLabel(1, 5, 62, 20, serverCurrentWeapon, false, serverWeaponGui);
                    guiSetFont(serverNameLabel, "default-small");
                    guiSetEnabled(serverNameLabel, false);
                    local serverLimitLabel = guiCreateLabel(1, 5, 62, 20, serverWeaponBalanceData[serverCurrentWeapon] and "x" .. serverWeaponBalanceData[serverCurrentWeapon] or "", false, serverWeaponGui);
                    guiLabelSetHorizontalAlign(serverLimitLabel, "right", false);
                    guiLabelSetColor(serverLimitLabel, 255, 0, 0);
                    guiSetEnabled(serverLimitLabel, false);
                    table.insert(weapon_items, {gui = serverWeaponGui, icon = serverWeaponIcon, name = serverNameLabel, ammo = serverAmmoLabel, limit = serverLimitLabel});
                else
                    guiSetPosition(weapon_items[serverItemIndex].gui, serverItemX, serverItemY, false);
                    guiSetText(weapon_items[serverItemIndex].ammo, serverClipSize > 1 and serverAmmoText or serverClipSize == 1 and serverWeaponAmmoData[serverCurrentWeapon] or "");
                    guiSetText(weapon_items[serverItemIndex].name, serverCurrentWeapon);
                    guiSetText(weapon_items[serverItemIndex].limit, serverWeaponBalanceData[serverCurrentWeapon] and "x" .. serverWeaponBalanceData[serverCurrentWeapon] or "");
                end;
                if fileExists("assets/images/hud/" .. serverCurrentWeapon .. ".png") then
                    guiStaticImageLoadImage(weapon_items[serverItemIndex].icon, "assets/images/hud/" .. serverCurrentWeapon .. ".png");
                else
                    guiStaticImageLoadImage(weapon_items[serverItemIndex].icon, "assets/images/hud/fist.png");
                end;
                if weaponSave[serverCurrentWeapon] then
                    guiSetProperty(weapon_items[serverItemIndex].gui, "ImageColours", "tl:80FFFFFF tr:80FFFFFF bl:80FFFFFF br:80FFFFFF");
                else
                    guiSetProperty(weapon_items[serverItemIndex].gui, "ImageColours", "tl:00000000 tr:00000000 bl:00000000 br:00000000");
                end;

                -- Check availability for visual
                local limit = tonumber(serverWeaponBalanceData[serverCurrentWeapon]) or 0
                local isAvailable = true
                if limit > 0 then
                    local teamID = data.world.data.team.id
                    local weaponData
                    for _, w in ipairs(worldData.Weapons) do
                        if w.id == serverCurrentWeaponId then
                            weaponData = w
                            break
                        end
                    end
                    if weaponData then
                        local teamCount = weaponData.teams and weaponData.teams[teamID] or 0
                        if teamCount >= limit and not weaponSave[serverCurrentWeapon] then
                            isAvailable = false
                        end
                    end
                end
                if not isAvailable then
                    guiSetAlpha(weapon_items[serverItemIndex].gui, 0.5)
                    guiSetAlpha(weapon_items[serverItemIndex].icon, 0.5)
                    guiSetAlpha(weapon_items[serverItemIndex].ammo, 0.5)
                    guiSetAlpha(weapon_items[serverItemIndex].name, 0.5)
                    guiSetAlpha(weapon_items[serverItemIndex].limit, 0.5)
                else
                    guiSetAlpha(weapon_items[serverItemIndex].gui, 1)
                    guiSetAlpha(weapon_items[serverItemIndex].icon, 1)
                    guiSetAlpha(weapon_items[serverItemIndex].ammo, 1)
                    guiSetAlpha(weapon_items[serverItemIndex].name, 1)
                    guiSetAlpha(weapon_items[serverItemIndex].limit, 1)
                end

                serverItemX = serverItemX + 66;
                if serverItemX > 330 then
                    serverItemX = 0;
                    serverItemY = serverItemY + 86;
                end;
            else
                weaponSave[guiGetText(weapon_items[serverItemIndex].name)] = nil;
                destroyElement(weapon_items[serverItemIndex].gui);
                weapon_items[serverItemIndex] = nil;
            end;
        end;
        -- updateSaveWeapons();
        return;
    end;
end;


createWeaponManager = function() --[[ Line: 171 ]]
    weapon_window = guiCreateWindow(screen.x * 0.5 - 310, screen.y * 0.5 - 160, 620, 320, "Weapon Manager", false);
    guiWindowSetSizable(weapon_window, false);
    guiSetVisible(weapon_window, false);
    weapon_properties = guiCreateLabel(435, 28, 185, 230, "", false, weapon_window);
    local serverWeaponSlotsLimit = getTacticsData("weapon_slots") or 0;
    weapon_slots = guiCreateLabel(435, 244, 185, 22, "You can choice " .. (serverWeaponSlotsLimit > 0 and serverWeaponSlotsLimit or "any") .. " weapons", false, weapon_window);
    guiLabelSetHorizontalAlign(weapon_slots, "center", false);
    guiSetFont(weapon_slots, "default-bold-small");
    weapon_scrollerbg = guiCreateGridList(5, 25, 420, 290, false, weapon_window);
    weapon_scroller = guiCreateScrollPane(3, 3, 416, 285, false, weapon_scrollerbg);
    weapon_items = {};
    weapon_memory = guiCreateCheckBox(433, 266, 100, 22, "Save Selected", false, false, weapon_window);
    weapon_accept = guiCreateButton(433, 288, 86, 22, "Get weapons", false, weapon_window);
    guiSetFont(weapon_accept, "default-bold-small");
    guiSetProperty(weapon_accept, "NormalTextColour", "C000FF00");
    weapon_close = guiCreateButton(524, 288, 86, 22, "Close", false, weapon_window);
    guiSetFont(weapon_close, "default-bold-small");
    remakeWeaponsPack();
    return weapon_window;
end;

createWeaponManager()



toggleGunMenu = function() --[[ Line: 363 ]]
    local world = getClientWorld( ); 
    if( not world ) then end; 

    local map = world and world.MapManager and world.MapManager.currentMap; 
    if( (not map) or (map) and (not map.mode) ) then return end; 
    if( map.mode and map.mode:lower() == 'battleground' ) then return end
    if( guiGetVisible(weapon_window) ) then
        guiSetVisible(weapon_window, false);
        showCursor(false);
    else
        local canOpen, errorMsg = canPlayerOpenMenu()
        if not canOpen then
            outputChatBox(errorMsg or "Cannot open weapon menu", 255, 0, 0)
            return
        end
        -- Load saved if any
        local serverWeaponXmlNode = xmlFindChild(_client, "weaponpack", 0)
        if serverWeaponXmlNode then
            local saved = fromJSON(xmlNodeGetAttribute(serverWeaponXmlNode, "selected") or "[ [ ] ]")
            weaponSave = {}
            local serverWeaponPack = getTacticsData("weaponspack") or {};
            for _, name in ipairs(saved) do
                if serverWeaponPack[name] then
                    weaponSave[name] = true
                end
            end
            weaponMemory = true
            guiCheckBoxSetSelected(weapon_memory, true)
        end
        remakeWeaponsPack()
        guiSetVisible(weapon_window, true);
        showCursor(true);
    end;
end;
addCommandHandler('guns', toggleGunMenu)
bindKey( 'b', 'down', 'guns' )

addEvent('onWeaponSelectionSuccess', true)
addEventHandler('onWeaponSelectionSuccess', root, function()
    weaponSave = {}
    if isElement(weapon_window) then
        remakeWeaponsPack()
    end
end)

addEvent('onWeaponSelectionError', true)
addEventHandler('onWeaponSelectionError', root, function(errorMsg)
    outputChatBox(errorMsg, 255, 0, 0)
end)


addEvent('World>FullSync', true)
addEventHandler('World>FullSync', root, function(worldID, worldData)
    if not worldID then
        weaponSave = {}
        if isElement(weapon_window) then
            remakeWeaponsPack()
        end
    end
end)