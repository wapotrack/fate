-- ============================================================
-- MAP CREATOR
-- In-game tool to create maps and export them as .txt
-- 
-- Commands:
--   /createmap <name>          - Start a new map (e.g. protection_mymap)
--   /ce <type> [model]         - Create element at your position
--                                Types: Team1, Team2, path_point, object, 
--                                Central_Marker, vehicle, Anti_Rush_Point, area
--   /removece <id>             - Remove element by its index
--   /listce [type]             - List all elements (or filter by type)
--   /savemap                   - Export map to .txt file
--   /clearmap                  - Discard current map
--   /setinterior <value>       - Set default interior for new elements
-- ============================================================

MapCreator = {}
MapCreator.Sessions = {} -- per-player sessions

local function getSession(player)
    return MapCreator.Sessions[player]
end

local function formatNumber(n)
    return tostring(n)
end

local function buildMapLine(entry)
    local parts = {}
    table.insert(parts, ('NodeType = "%s"'):format(entry.NodeType))
    table.insert(parts, ('id = "%s"'):format(entry.id))

    if entry.model then
        table.insert(parts, ('model = "%s"'):format(entry.model))
    end

    table.insert(parts, ('interior = "%s"'):format(entry.interior or "0"))

    if entry.dimension then
        table.insert(parts, ('dimension = "%s"'):format(entry.dimension))
    end

    table.insert(parts, ('posX = "%s"'):format(formatNumber(entry.posX)))
    table.insert(parts, ('posY = "%s"'):format(formatNumber(entry.posY)))
    table.insert(parts, ('posZ = "%s"'):format(formatNumber(entry.posZ)))
    table.insert(parts, ('rotX = "%s"'):format(formatNumber(entry.rotX or 0)))
    table.insert(parts, ('rotY = "%s"'):format(formatNumber(entry.rotY or 0)))
    table.insert(parts, ('rotZ = "%s"'):format(formatNumber(entry.rotZ or 0)))

    if entry.order then
        table.insert(parts, ('order = "%s"'):format(entry.order))
    end

    if entry.sizeX then
        table.insert(parts, ('sizeX = "%s"'):format(formatNumber(entry.sizeX)))
    end
    if entry.sizeY then
        table.insert(parts, ('sizeY = "%s"'):format(formatNumber(entry.sizeY)))
    end

    return "{ " .. table.concat(parts, ", ") .. " }"
end

-- ============================================================
-- /createmap <name>
-- ============================================================
addCommandHandler('createmap', function(player, _, mapName)
    if not mapName or mapName == '' then
        return chatError(player, 'Usage: /createmap <name>  (e.g. protection_mymap)')
    end

    if getSession(player) then
        return chatError(player, 'You already have a map open. Use /savemap or /clearmap first.')
    end

    MapCreator.Sessions[player] = {
        name = mapName,
        elements = {},
        counters = {},
        defaultInterior = getElementInterior(player),
    }

    chatAction(player, ('[MapCreator] Map "%s" created. Use /ce <type> to add elements.'):format(mapName))
end)

-- ============================================================
-- /ce <type> [model] [sizeX] [sizeY]
-- ============================================================
addCommandHandler('ce', function(player, _, nodeType, ...)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open. Use /createmap <name> first.')
    end

    if not nodeType or nodeType == '' then
        return chatError(player, 'Usage: /ce <type> [model]  Types: Team1, Team2, path_point, object, Central_Marker, vehicle, Anti_Rush_Point, area')
    end

    local args = {...}
    local px, py, pz = getElementPosition(player)
    local _, _, prz = getElementRotation(player)
    local interior = getElementInterior(player)
    local dimension = getElementDimension(player)

    -- Counter for this type
    if not session.counters[nodeType] then
        session.counters[nodeType] = 0
    end
    session.counters[nodeType] = session.counters[nodeType] + 1
    local count = session.counters[nodeType]

    local entry = {
        NodeType = nodeType,
        id = ('%s (%d)'):format(nodeType, count),
        posX = px,
        posY = py,
        posZ = pz,
        rotX = 0,
        rotY = 0,
        rotZ = prz,
        interior = tostring(interior),
        dimension = tostring(dimension),
    }

    -- First element of a type gets the current interior as default
    if count == 1 then
        entry.interior = tostring(interior)
    else
        entry.interior = tostring(session.defaultInterior or 0)
    end

    -- Handle specific types
    local lowerType = nodeType:lower()

    if lowerType == 'object' or lowerType == 'vehicle' then
        local model = tonumber(args[1])
        if not model then
            return chatError(player, 'Usage: /ce ' .. nodeType .. ' <model>')
        end
        entry.model = tostring(model)
        entry.interior = tostring(interior)
        entry.dimension = tostring(dimension)
    end

    if lowerType == 'area' then
        local sizeX = tonumber(args[1]) or 200
        local sizeY = tonumber(args[2]) or 200
        entry.sizeX = sizeX
        entry.sizeY = sizeY
    end

    if lowerType == 'path_point' then
        entry.order = tostring(count)
    end

    -- Team spawns: use player rotation, no model needed
    if lowerType == 'team1' or lowerType == 'team2' then
        entry.interior = tostring(interior)
    end

    local index = #session.elements + 1
    session.elements[index] = entry

    chatAction(player, ('[MapCreator] #%d %s added at %.1f, %.1f, %.1f'):format(index, nodeType, px, py, pz))
end)

-- ============================================================
-- /removece <index>
-- ============================================================
addCommandHandler('removece', function(player, _, indexStr)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open.')
    end

    local index = tonumber(indexStr)
    if not index or not session.elements[index] then
        return chatError(player, 'Usage: /removece <index>  (use /listce to see indices)')
    end

    local removed = session.elements[index]
    table.remove(session.elements, index)
    chatAction(player, ('[MapCreator] Removed #%d (%s)'):format(index, removed.NodeType))
end)

-- ============================================================
-- /listce [type]
-- ============================================================
addCommandHandler('listce', function(player, _, filterType)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open.')
    end

    if #session.elements == 0 then
        return chatInfo(player, '[MapCreator] Map is empty.')
    end

    chatTitle(player, ('[MapCreator] Elements in "%s" (%d total):'):format(session.name, #session.elements))
    for i, entry in ipairs(session.elements) do
        if not filterType or filterType == '' or entry.NodeType:lower() == filterType:lower() then
            local extra = ''
            if entry.model then extra = ' model=' .. entry.model end
            if entry.order then extra = extra .. ' order=' .. entry.order end
            chatInfo(player, ('  #%d %s "%s" (%.1f, %.1f, %.1f)%s'):format(
                i, entry.NodeType, entry.id, entry.posX, entry.posY, entry.posZ, extra
            ))
        end
    end
end)

-- ============================================================
-- /setinterior <value>
-- ============================================================
addCommandHandler('setinterior', function(player, _, value)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open.')
    end

    local int = tonumber(value)
    if not int then
        return chatError(player, 'Usage: /setinterior <number>')
    end

    session.defaultInterior = int
    chatAction(player, ('[MapCreator] Default interior set to %d'):format(int))
end)

-- ============================================================
-- /savemap
-- ============================================================
addCommandHandler('savemap', function(player, _)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open.')
    end

    if #session.elements == 0 then
        return chatError(player, '[MapCreator] Map is empty, nothing to save.')
    end

    -- Build the output
    local lines = {}
    table.insert(lines, '-- Map: ' .. session.name)
    table.insert(lines, '-- Generated by MapCreator')
    table.insert(lines, '-- Elements: ' .. #session.elements)
    table.insert(lines, '')
    table.insert(lines, 'Map = {')

    for i, entry in ipairs(session.elements) do
        local comma = i < #session.elements and ',' or ''
        table.insert(lines, '  ' .. buildMapLine(entry) .. comma)
    end

    table.insert(lines, '}')
    table.insert(lines, '')
    table.insert(lines, 'function getMapData()')
    table.insert(lines, '  return Map')
    table.insert(lines, 'end')

    local content = table.concat(lines, '\n')

    -- Save to file
    local fileName = session.name .. '.txt'
    local file = fileCreate(fileName)
    if not file then
        return chatError(player, '[MapCreator] Failed to create file: ' .. fileName)
    end

    fileWrite(file, content)
    fileClose(file)

    chatAction(player, ('[MapCreator] Map saved to "%s" (%d elements)'):format(fileName, #session.elements))
    chatInfo(player, '[MapCreator] File is in the resource folder. Rename .txt to .lua for use.')

    -- Keep session open so they can keep editing
end)

-- ============================================================
-- /clearmap
-- ============================================================
addCommandHandler('clearmap', function(player, _)
    local session = getSession(player)
    if not session then
        return chatError(player, 'No map open.')
    end

    local name = session.name
    MapCreator.Sessions[player] = nil
    chatAction(player, ('[MapCreator] Map "%s" discarded.'):format(name))
end)

-- ============================================================
-- Cleanup on disconnect
-- ============================================================
addEventHandler('onPlayerQuit', root, function()
    MapCreator.Sessions[source] = nil
end)
