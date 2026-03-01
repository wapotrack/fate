MapManager.Worlds               = { }; 
MapManager.SecureZonesByWorld   = { }; 
MapManager.SecureZonesByElement = { }; 

function MapManager.secureStartMap( resourceName )
    local resource = getResourceFromName( resourceName ); 
    if( ( not resource ) )  then 
        return false, 'Resource not found'; 
    end 
    if( resource.state == 'running' ) then 
        return true, 'Map already started'; 
    end
    local success = startResource( resource ); 
    if( success ) then 
        return true, 'Map started'; 
    else 
        return false, 'Map failed to start'; 
    end

end 
function MapManager.getMapData( resourceName )
    if( not resourceName ) then 
        return { }, 'Resource name not provided'; 
    end
    local success, err = MapManager.secureStartMap( resourceName ); 
    if( not success ) then 
        return { }, err; 
    end
    local resource = getResourceFromName( resourceName ); 
    if( not resource ) then 
        return { }, 'Resource not found'; 
    end
    local mapData = exports[resourceName]:getMapData(); 
    if( mapData ) then 
        local mode = resourceName:match("^[^_]+")
        local interior = get( resourceName .. ".Interior" ); 
        return {name = resourceName, mapData = mapData, mode = mode or "", interior = interior}, 'Map data found';
    else   
        return { }, 'Map data not found'; 
    end 
end 
function MapManager.getMapElementsFromType( resourceName, type )
    local Elements = { }; 
    local success, err = MapManager.secureStartMap( resourceName ); 
    if( not success ) then 
        return { }, err; 
    end
    local mapData = MapManager.getMapData( resourceName ); 
    if( not mapData ) then 
        return { }, 'Map data not found'; 
    end
    for k, v in pairs( mapData.mapData ) do 
        if( v.NodeType == type ) then 
            table.insert( Elements, v ); 
        end
    end
    return Elements; 
end
function MapManager.getMapFromResourceName( resourceName )
    local map, err = MapManager.getMapData( resourceName ); 
    if( not map ) then 
        return false, 'Map not found'; 
    end
    return map; 
end 
function table.clean(t)if not t or type(t)~="table"then return end local q={t}while#q>0 do local c=table.remove(q,1)for _,e in pairs(c)do if type(e)=="table"then q[#q+1]=e elseif isElement(e)then destroyElement(e)end end for k in pairs(c)do c[k]=nil end end end
function MapManager.clean( worldID )
    if( not MapManager.Worlds[worldID] ) then 
        return false, 'World not found'; 
    end
    -- Explicitly destroy vehicles first
    if MapManager.Worlds[worldID].Vehicles then
        for _, veh in pairs(MapManager.Worlds[worldID].Vehicles) do
            if isElement(veh) then destroyElement(veh) end
        end
        MapManager.Worlds[worldID].Vehicles = {}
    end
    table.clean( MapManager.Worlds[worldID] ); 
end

function MapManager.getMapSpawnPoints( map )
    local spawns = { }; 
    local genericSpawns = {}
    for k, v in pairs( map.mapData ) do 
        local nt = v.NodeType:lower()
        v.interior = map.interior and tonumber(map.interior) or v.interior or 0
        if nt:find( 'team' ) then 
            if not spawns[nt] then 
                spawns[nt] = { }
            end
            table.insert( spawns[nt], v )
        elseif nt == 'spawnpoint' then
            table.insert(genericSpawns, v)
        end
    end
    if #genericSpawns > 0 then
        local hasTeamSpawns = false
        for _ in pairs(spawns) do hasTeamSpawns = true; break end
        if not hasTeamSpawns then
            spawns['team1'] = genericSpawns
            spawns['team2'] = genericSpawns
        end
    end
    return spawns
end 
function MapManager.loadMap( worldID, map, dimension )
    if( MapManager.Worlds[worldID] ) then 
        MapManager.clean( worldID );  
    end
    MapManager.Worlds[worldID] = {
        Anti_Rush_Points = { }; 
        Objects          = { }; 
        Vehicles         = { };
        ColPoly          = false; 
        SpawnPoints      = { }; 
    };  


    local rushPoints = MapManager.getMapElementsFromType( map.name, 'Anti_Rush_Point' ); 
    local colPolyPoints = { }; 
    for k, v in pairs( rushPoints or { } ) do 
        local pos = Vector3(v.posX, v.posY, v.posZ);  
        table.insert( colPolyPoints, pos )
    end     


    if( #colPolyPoints >= 3) then 
        local pos1, pos2, pos3 = colPolyPoints[1], colPolyPoints[2], colPolyPoints[3]
        MapManager.Worlds[worldID].ColPoly = createColPolygon( 0, 0, pos1.x, pos1.y, pos2.x, pos2.y, pos3.x, pos3.y ); 
        MapManager.SecureZonesByElement[MapManager.Worlds[worldID].ColPoly] = worldID; 
        MapManager.SecureZonesByWorld[worldID] = MapManager.Worlds[worldID].ColPoly; 
        
        for i=4, #colPolyPoints do 
            local pos = colPolyPoints[i]
            addColPolygonPoint( MapManager.Worlds[worldID].ColPoly, pos.x, pos.y )
        end
    end
    
    MapManager.Worlds[worldID].ColyPoints = colPolyPoints; 


    local dangerArea = MapManager.getMapElementsFromType(map.name, 'area'); 
    local world      = Worlds.Instances[worldID];
    if( dangerArea and dangerArea[1] and dangerArea[1].posX ) then 
        world.map = { } 
        world.map.boundings = dangerArea[1];
    
        local zoneId = world.id; 
        
        if MapRectangles[zoneId] then
            outputDebugString("[ClanWar] Detectada zona existente cerrándose. Eliminándola antes de crear la nueva...", 2)
            MapArea.stopTransformationProgressive(zoneId)
            MapArea.destroyMapRectangle(zoneId)
        end

        world.map.currentLap = 1
        world.map.laps = MapArea.calculateCloseZoneLaps(10, world.map.boundings.posX,world.map.boundings.posY, world.map.boundings.sizeX, world.map.boundings.sizeY); 

        world.map.colshape = MapArea.createMapRectangle(
            zoneId, 
            world.map.boundings.posX,world.map.boundings.posY, world.map.boundings.sizeX, world.map.boundings.sizeY,
            255, 0, 0,
            world.Dimension
        )
        MapManager.Worlds[worldID].ColShapes = { }; 
        MapManager.Worlds[worldID].ColShapes[1] = world.map.colshape; 

        local safeZoneLap = world.map.laps[world.map.currentLap + 1]
        local radarElement = createRadarArea(safeZoneLap.x, safeZoneLap.y, safeZoneLap.w, safeZoneLap.h, 255, 255, 255, 0)

        MapManager.Worlds[worldID].RadarAreas = { }; 
        MapManager.Worlds[worldID].RadarAreas[1] = radarElement; 
        setElementDimension(radarElement, world.Dimension)


        world.map.safeZone = {
            radar = radarElement,
            x = safeZoneLap.x,
            y = safeZoneLap.y,
            w = safeZoneLap.w,
            h = safeZoneLap.h
        }

    end 

    local mapData = map.mapData
    local totalObjects = 0; 
    for k, v in pairs( mapData ) do 
        if( v.NodeType:lower() == 'object' ) then 
            local pos = Vector3(v.posX, v.posY, v.posZ);  
            local rot = Vector3( v.rotX, v.rotY, v.rotZ)
            local obj = createBuilding( v.model, pos.x, pos.y, pos.z, v.rotX, v.rotY, v.rotZ )
            obj:setDimension( dimension )
            MapManager.Worlds[worldID].Objects[k] = obj
            totalObjects = totalObjects + 1; 
        elseif( v.NodeType:lower( ) == 'pickup' ) then 
            local pos = Vector3(v.posX, v.posY, v.posZ); 
            local isWeapon = getWeaponNameFromID(v.type)
            local obj = createPickup( pos.x, pos.y, pos.z, isWeapon and 2 or v.type, isWeapon and v.type or v.amount )

            obj:setDimension( dimension )
            MapManager.Worlds[worldID].Objects[k] = obj
        elseif ( v.NodeType:lower() == 'central_marker' ) then 
            local pos = Vector3(v.posX, v.posY, v.posZ); 
            MapManager.Worlds[worldID].Central_Marker = { x = pos.x, y = pos.y, z = pos.z }; 
        elseif ( v.NodeType:lower() == 'vehicle' ) then
            local pos = Vector3(v.posX, v.posY, v.posZ)
            local model = tonumber(v.model) or 411
            local veh = createVehicle(model, pos.x, pos.y, pos.z, v.rotX or 0, v.rotY or 0, v.rotZ or 0)
            if veh then
                veh:setDimension(dimension)
                if v.color1 then setVehicleColor(veh, v.color1 or 0, v.color2 or 0, v.color3 or 0) end
                table.insert(MapManager.Worlds[worldID].Vehicles, veh)
            end
        end
    end
    
    MapManager.Worlds[worldID].ResourceInfo = {
        name = getResourceInfo(getResourceFromName( map.name ), 'name') or firstUpper(tostring(map.name:gsub( map.mode..'_', '' ))), 
        author = getResourceInfo(getResourceFromName( map.name ), 'author') or 'Unknown', 
    } 
    Worlds.Instances[worldID].MapAssets = MapManager.Worlds[worldID]
    return MapManager.Worlds[worldID], 'Map loaded'; 
end


function Vector2Table( tbl )
    local newTbl = { };
    for k, v in pairs( tbl ) do
        newTbl[k] = { v.x, v.y }
    end
    return newTbl;
end

-- ========================================
-- OBTENER TODOS LOS MAPAS DISPONIBLES
-- ========================================

function MapManager.getAllAvailableMaps()
    local maps = {}
    local allResources = getResources()

    for _, resource in ipairs(allResources) do
        local resName = getResourceName(resource)
        if resName and (resName:match("^arena_") or resName:match("^battleground_") or resName:match("^deathmatch_")) then
            local mapInfo = {
                name = resName,
                mode = resName:match("^[^_]+") or "unknown",
                state = getResourceState(resource)
            }
            table.insert(maps, mapInfo)
        end
    end

    table.sort(maps, function(a, b) return a.name < b.name end)

    return maps
end 
function MapManager.getAllMapsFromMode( mode )
    local allMaps = MapManager.getAllAvailableMaps()
    local filteredMaps = {}
    for _, map in ipairs(allMaps) do
        if map.mode == mode then
            table.insert(filteredMaps, map)
        end
    end
    return filteredMaps
end 
function MapManager.getRandomMap( mode )
    local maps
    if mode then
        maps = MapManager.getAllMapsFromMode(mode)
    else
        maps = MapManager.getAllAvailableMaps()
    end
    if #maps > 0 then
        local randomIndex = math.random(1, #maps)
        return maps[randomIndex]
    end
    return nil
end 
function MapManager.getMapFromShortName( mode, name )
    local map = false; 
    for k, v in pairs( MapManager.getAllMapsFromMode( mode ) or { } ) do 
        if( v.name and tostring(v.name):gsub(mode..'_', '') == name ) then 
            map = v; 
            break 
        end

    end
    return map; 
end 