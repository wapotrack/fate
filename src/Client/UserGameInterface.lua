CInterface                        = {};

CInterface.Gameplay               = {};
CInterface.Gameplay.RenderTargets = {
    stats = {
        x = 20 * scale,
        y = screen.y - 120 * scale,
        width = 250 * scale,
        height = 125 * scale,
        needsUpdate = false,
        element = false,
    },
    teamsInfo = {
        x = screen.x - 500 * scale,
        y = 180 * scale,
        width = 525 * scale,
        height = 250 * scale,
        needsUpdate = false,
        element = false,
    },
    -- mapInfo = {
    --     x = screen.x - 400 * scale,
    --     y = 5 * scale,
    --     width = 300 * scale,
    --     height = 50 * scale,
    --     needsUpdate = false,
    --     element = false,
    -- },
    bottomCenter = {
        x = screen.x / 2 - (screen.x / 2) / 2,
        y = screen.y - 50 * scale,
        width = screen.x / 2,
        height = 50 * scale,
        needsUpdate = false,
        element = false
    },
    miscInfo = {
        x = screen.x - 350 * scale,
        y = 0,
        width = 350 * scale,
        height = 28 * scale,
        needsUpdate = false,
        element = false,
    },
};


CInterface.Gameplay.RenderTargets.stats.update = function()
    local self = CInterface.Gameplay.RenderTargets.stats;
    if (not isElement(self.element)) then
        self.element = dxCreateRenderTarget(self.width, self.height, true)
    end
    if (self.needsUpdate) then
        dxSetRenderTarget(self.element, true)
        dxSetBlendMode('modulate_add')
        local user = getClientData();
        local world = getClientWorld();
        if (user and user.id and world and world.id) then
            local order = { { name = 'kills', memory = 'roundKills' }, { name = 'deaths', memory = 'roundDeaths' }, { name = 'damage', memory = 'roundDamage' }, { name = 'totalDamage', memory = 'damage' } }
            local stats = user.world.data and user.world.data.stats or {};
            local offset = Vector2(0, 0);
            local color = "#C49EDE";

            if (user.world and user.world.data and user.world.data.team and user.world.data.team.id) then
                color = rgb2hex(unpack(world.Settings.visual_teams_format == 'side' and
                    world.Sides[world.Teams[user.world.data.team.id].Side].Color or
                    world.Teams[user.world.data.team.id].Color));
            end
            for k, v in pairs(order) do
                local value = stats[v.memory] or 0;
                dxDrawTextAligned(color .. firstUpper(v.name) .. '#FFFFFF: ' .. value, offset.x, offset.y, _, _,
                    tocolor(255, 255, 255, 255), 1, fonts.get('futura', 12 * scale), 'left', 'top', false, false, false,
                    true)
                offset.y = offset.y + 25 * scale
            end
        end
        dxSetBlendMode('blend')
        dxSetRenderTarget()
    end
    self.needsUpdate = false;
end
CInterface.Gameplay.RenderTargets.teamsInfo.update = function()

    local self = CInterface.Gameplay.RenderTargets.teamsInfo;
    if (not isElement(self.element)) then
        self.element = dxCreateRenderTarget(self.width, self.height, true)
    end
    if (self.needsUpdate) then
        dxSetRenderTarget(self.element, true)
        dxSetBlendMode('modulate_add')
        local user = getClientData();
        local world = getClientWorld();
        if (user and user.id and world and world.id) then
            
            local map = world.MapManager.currentMap
            local isBattleground = map and map.mode and map.mode:lower() == 'battleground'
            if( isBattleground ) then 
                

            else 
                local teams = world.Teams;
                local offset = Vector2(0, 0);

                local hasMatch = world.Match and world.Match.active and world.Match.status == 'playing'
                local isDeathmatch = map and map.mode and map.mode:lower() == 'deathmatch'

                local colors = {
                    world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or
                    world.Teams[1].Color,
                    world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or
                    world.Teams[2].Color,
                }

                local team1Value, team2Value
                if isDeathmatch then
                    team1Value = teams[1].team_kills or 0
                    team2Value = teams[2].team_kills or 0
                else
                    team1Value = teams[1].Score or 0
                    team2Value = teams[2].Score or 0
                end

                local text = ('%s %s %s #ffffff%s vs %s %s%s'):format(hasMatch and world.Match.type:upper() or '', rgb2hex(unpack(colors[1])), teams[1].Name,
                    team1Value, team2Value, rgb2hex(unpack(colors[2])), teams[2].Name)

                dxDrawTextAligned(text, offset.x + (525 * scale) / 2, offset.y + 25 * scale, _, _,
                    tocolor(255, 255, 255, 255),
                    1, fonts.get('futura', 18 * scale), 'center', 'center', false, false, false, true)
                
                if hasMatch then 
                    local color = "#C49EDE";
                    if (user.world and user.world.data and user.world.data.team and user.world.data.team.id) then
                        color = rgb2hex(unpack(world.Settings.visual_teams_format == 'side' and
                            world.Sides[world.Teams[user.world.data.team.id].Side].Color or
                            world.Teams[user.world.data.team.id].Color));
                    end

                    local currentLeague = world.Match.leagues and world.Match.leagues[world.Match.currentLeagueIndex]
                    local leagueName = currentLeague and currentLeague.name or '?'
                    local totalMaps = currentLeague and #currentLeague.maps or 0
                    local roundText = ('%s(%s) Round #FFFFFF%s/%s'):format(color, leagueName, world.Match.currentMapIndex or 0, totalMaps)
                    dxDrawTextAligned(roundText, offset.x + (525 * scale) / 2, offset.y + 60 * scale, _, _,
                        tocolor(255, 255, 255, 255),
                        1, fonts.get('futura', 18 * scale), 'center', 'center', false, false, false, true)
                end

            end
            
        end
        dxSetBlendMode('blend')
        dxSetRenderTarget()
    end
    self.needsUpdate = false;
end
-- CInterface.Gameplay.RenderTargets.mapInfo.update = function()

--     local self = CInterface.Gameplay.RenderTargets.mapInfo;
--     if (not isElement(self.element)) then
--         self.element = dxCreateRenderTarget(self.width, self.height, true)
--     end
--     if (self.needsUpdate) then
--         dxSetRenderTarget(self.element, true)
--         dxSetBlendMode('modulate_add')
--         local user = getClientData();
--         local world = getClientWorld();
--         if (user and user.id and world and world.id) then
--             local teams = world.Teams;
--             local offset = Vector2(0, 0);
--             local roundState = world.MapManager.RoundState;
--             if (world.MapManager.currentMap and roundState ~= 'waiting') then
--                 local mapInfo = world.MapAssets.ResourceInfo;
--                 local modeName = world.MapManager.CurrentMode;
--                 local mapName = mapInfo and mapInfo.name
--                 modeName = modeName:gsub("^%l", string.upper)

--                 local text = ('#C49EDE%s #FFFFFF%s'):format(tostring(modeName), tostring(mapName))

--                 dxDrawTextAligned(text, offset.x, offset.y + 25 * scale, _, _, tocolor(255, 255, 255, 255), 1,
--                     fonts.get('futura', 18 * scale), 'left', 'center', false, false, false, true)
--             end
--         end
--         dxSetBlendMode('blend')
--         dxSetRenderTarget()
--     end
--     self.needsUpdate = false;
-- end
CInterface.Gameplay.RenderTargets.bottomCenter.update = function()
    local self = CInterface.Gameplay.RenderTargets.bottomCenter;
    if (not isElement(self.element)) then
        self.element = dxCreateRenderTarget(self.width, self.height, true)
    end
    if (self.needsUpdate) then
        dxSetRenderTarget(self.element, true)
        dxSetBlendMode('modulate_add')
        local user = getClientData();
        local world = getClientWorld();
        local offset = Vector2(0, 0);
        local center = Vector2(offset.x + self.width / 2, offset.y + self.height / 2)
        -- dxDrawRectangle(offset.x, offset.y, self.width, self.height);

        --> Timer
        local globalState = user.globalState;
        local timeText = '--:--';
        local timeWidth = dxGetTextWidth(timeText, 1, fonts.get('futura', 17 * scale));
        if (world and world.id and globalState == 'play') then
            if (WorldManager.timers and type(WorldManager.timers) == 'table') then
                local map = world.MapManager.currentMap
                local isBattleground = map and map.mode and map.mode:lower() == 'battleground'
                if( isBattleground ) then 
                    

                else 
                    local timers = WorldManager.timers;
                    if (timers.round and isTimer(timers.round)) then
                        local colors = {
                            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[1].Side].Color or
                            world.Teams[1].Color,
                            world.Settings.visual_teams_format == 'side' and world.Sides[world.Teams[2].Side].Color or
                            world.Teams[2].Color
                        };
                        dxDrawTextAligned(
                            ('%s (%s)'):format(world.Teams[1].total_health or ('N/A'), world.Teams[1].alive_players or ('N/A')),
                            center.x - timeWidth / 2 - 50 * scale, center.y, _, _,
                            tocolor(colors[1][1] or 255, colors[1][2] or 255, colors[1][3] or 255), 1,
                            fonts.get('futura', 17 * scale), 'right', 'center');
                        --> Team 2
                        dxDrawTextAligned(
                            ('(%s) %s'):format(world.Teams[2].alive_players or ('N/A'), world.Teams[2].total_health or ('N/A')),
                            center.x + timeWidth / 2 + 50 * scale, center.y, _, _,
                            tocolor(colors[2][1] or 255, colors[2][2] or 255, colors[2][3] or 255), 1,
                            fonts.get('futura', 17 * scale), 'left', 'center');
                    end
                end
            end
        end



        dxSetBlendMode('blend')
        dxSetRenderTarget()
    end
    self.needsUpdate = false;
end


local fps = 0
local nextTick = 0
function getCurrentFPS() 
    return math.floor(math.min(fps, 999))
end

local function updateFPS(msSinceLastFrame)
    local now = getTickCount()
    if (now >= nextTick) then
        fps = (1 / msSinceLastFrame) * 1000
        nextTick = now + 1000
    end
end
addEventHandler("onClientPreRender", root, updateFPS)


CInterface.Gameplay.RenderTargets.miscInfo.getMiscInfo = function ( info )
    return info == 'fps' and getCurrentFPS( ) or info == 'ping' and getPlayerPing( localPlayer ) or info == 'pl' and getNetworkStats().packetlossLastSecond; 
end 
getMiscInfo = CInterface.Gameplay.RenderTargets.miscInfo.getMiscInfo;
CInterface.Gameplay.RenderTargets.miscInfo.update = function()
    local self = CInterface.Gameplay.RenderTargets.miscInfo;
    if (not isElement(self.element)) then
        self.element = dxCreateRenderTarget(self.width, self.height, true)
    end
    if (self.needsUpdate) then
        dxSetRenderTarget(self.element, true)
        dxSetBlendMode('modulate_add')
        local user = getClientData();
        local world = getClientWorld();
        local offset = Vector2(0, 0);
        local center = Vector2(offset.x + self.width / 2, offset.y + self.height / 2)
        
        dxDrawRectangle( offset.x, offset.y, self.width, self.height, tocolor(0,0,0,100))
    
        local timeBox = Vector2( self.width / 4, self.height ); 
        dxDrawRectangle( offset, timeBox, tocolor(157, 199, 224, 200))
        
        dxDrawText( string.format("%02d:%02d", getRealTime().hour, getRealTime().minute), offset, timeBox, tocolor(255, 255, 255), (0.75) * scale, 'bankgothic', 'center', 'center')

        offset.x = offset.x + timeBox.x; 

        local texts = { { id = 'fps' }, { id = 'ping'}, { id = 'pl'} }; 
        local textBox = Vector2( (self.width * 0.75) / #texts, self.height ); 
        for textID, text in pairs( texts ) do 
            local value = CInterface.Gameplay.RenderTargets.miscInfo.getMiscInfo(text.id) or ''; 
            dxDrawText( value..' '..hex(157, 199, 224)..text.id:upper(), offset + Vector2(textBox.x*(textID-1), 0), offset + Vector2(textBox.x*(textID-1), 0) + textBox, tocolor(255, 255, 255 ), 1, fonts.get('futura', 9*scale), 'center', 'center', false, false, false, true )
        end
         
        dxSetBlendMode('blend')
        dxSetRenderTarget()
    end
    self.needsUpdate = false;
end
setTimer( 
    function ( )
        updateHudComponent({'miscInfo'})
        
        triggerServerEvent('onUpdateMyMiscInfo', resourceRoot, {fps=getMiscInfo('fps'), ping=getMiscInfo('ping'), pl=getMiscInfo('pl')} )
    end, 2500, 0
)


CInterface.Gameplay.RenderTargets.init = function()
    for k, v in pairs(CInterface.Gameplay.RenderTargets) do
        if (not isElement(v.element)) then
            v.element = dxCreateRenderTarget(v.width, v.height, true)
        end
    end
end

function updateHudComponent(component,...)
    if (type(component) == 'table') then
        for k, v in pairs(component) do
            local renderTarget = CInterface.Gameplay.RenderTargets[v]
            if (renderTarget and renderTarget.update and type(renderTarget.update) == 'function') then
                renderTarget.needsUpdate = true;
                renderTarget.update();
            end
        end
    elseif (component and component == 'all') then
        for k, v in pairs(CInterface.Gameplay.RenderTargets) do
            if (v and type(v) == 'table' and v.update and type(v.update) == 'function') then
                v.needsUpdate = true;
                v.update();
            end
        end
    end
end

setTimer(function()
    local clientData = getClientData();
    -- iprint( 'onClientRender', clientData )
    
    if (clientData and clientData.world and clientData.world.id) then
        local miscInfo = CInterface.Gameplay.RenderTargets.miscInfo
        if( miscInfo.element ) then                    
            dxDrawImage(
                miscInfo.x,
                miscInfo.y,
                miscInfo.width,
                miscInfo.height,
                miscInfo.element)
        end
        local worldData = WorldManager.instances[clientData.world.id];
        if (worldData and worldData.id) then
            if (WorldManager.timers and type(WorldManager.timers) == 'table') then
                local timers = WorldManager.timers;
                local roundState = worldData.MapManager.RoundState or false;
                
                local state = clientData.world.data and clientData.world.data.state;
                if (roundState == 'started' or ((state == 'lobby' or state == 'waiting') and roundState ~= 'ended')) then


                    local stats = CInterface.Gameplay.RenderTargets.stats
                    local teamsInfo = CInterface.Gameplay.RenderTargets.teamsInfo
                    -- local mapInfo = CInterface.Gameplay.RenderTargets.mapInfo
                    local bottomCenter = CInterface.Gameplay.RenderTargets.bottomCenter;

                    local isFFA = worldData.Settings and worldData.Settings.freeForAll

                    if (teamsInfo.element and not isFFA) then
                        -- dxDrawRectangle( 
                        --     teamsInfo.x,
                        --     teamsInfo.y,
                        --     teamsInfo.width,
                        --     teamsInfo.height,
                        --     tocolor(0,0,0,200)
                        -- )
                        dxDrawImage(
                            teamsInfo.x,
                            teamsInfo.y,
                            teamsInfo.width,
                            teamsInfo.height,
                            teamsInfo.element)
                    end
                    if (stats.element) then
                        dxDrawImage(
                            stats.x,
                            stats.y,
                            stats.width,
                            stats.height,
                            stats.element)
                    end
                    -- if (mapInfo.element) then
                       
                    --     dxDrawRectangle(
                    --         mapInfo.x,
                    --         mapInfo.y,
                    --         mapInfo.width,
                    --         mapInfo.height,
                    --         tocolor(255,0,0,100))                       
                    --     dxDrawImage(
                    --         mapInfo.x,
                    --         mapInfo.y,
                    --         mapInfo.width,
                    --         mapInfo.height,
                    --         mapInfo.element)
                    -- end
                    if (bottomCenter.element and not isFFA) then
                        dxDrawImage(
                            bottomCenter.x,
                            bottomCenter.y,
                            bottomCenter.width,
                            bottomCenter.height,
                            bottomCenter.element)

                    end
                end
            end
        end
    end
end, 0,0)
addEventHandler('onClientRestore', root, function()
    updateHudComponent('all')
end)


addCommandHandler( 'asdx', function() updateHudComponent('all') end )
