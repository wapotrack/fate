WEAPON_MANAGER_KEY = 'b';
TEAM_SELECTOR_KEY = 'F4';

local pendingTeamChange = false

addEvent('PlayerManager>UpdateClient', true)
addEventHandler('PlayerManager>UpdateClient', root, function(args)
    local oldState = PlayerManager.Client.world and PlayerManager.Client.world.data and PlayerManager.Client.world.data.state
    local oldData = deepCopy(PlayerManager.Client);
    
    local updateStats = false; 

    for k, v in pairs(args) do
        PlayerManager.Client[k] = v;
        -- if( k == 'world' ) then 
        --     for k2, v2 in pairs(v) do 
        --         if( k2 == 'data' ) then 
        --             if( v2 and type(v2) == 'table' ) then 
        --                 for k3, v3 in pairs( v2 ) do 
        --                     if( k3 and k3 == 'stats' ) then 
        --                         local oldStats = oldData[k][k2][k3]; 
        --                         for statIndex, stat in pairs( v3 ) do 
        --                             if( statics[statIndex] and ( oldStats[statIndex] ~= stat or ( not oldStats[statIndex] ) ) ) then 
        --                                 updateStats = true; 
        --                             end
        --                         end  
        --                     end
        
        --                 end
        --             end 
        --         end
        --     end
        -- end 
    end
    local statics = {
        ["round kills"] = true, ["roundDeaths"] = true, ["roundDamage"] = true,
        kills = true, deaths = true, damage = true
    }

    if args.world and type(args.world) == "table" then
        local data = args.world.data
        if type(data) == "table" then
            local stats = data.stats
            if type(stats) == "table" then
                local oldStats = oldData.world.data.stats or {}
                for statIndex, stat in pairs(stats) do
                    if statics[statIndex] and (oldStats[statIndex] ~= stat or not oldStats[statIndex]) then
                        updateStats = true
                    end
                end
            end
            

            local team = data.team
            local oldTeam = oldData and oldData.world and oldData.world.data and oldData.world.data.team 
            if team ~= oldTeam then
                updateStats = true
            end
        end
end
    if( updateStats ) then 
        updateHudComponent({'stats'}); 
    end
    local clientData = PlayerManager.Client;

    local newState = args.world and args.world.data and args.world.data.state

    if pendingTeamChange and oldState == 'alive' and newState ~= 'alive' then
        pendingTeamChange = false
        triggerServerEvent('Worlds>requestTeamSelector', resourceRoot)
    end

    if (clientData.isLogged and clientData.globalState == 'selectingWorld') then
        WorldSelector.Active = true;
        setCameraMatrix(unpack({ -835.88848876953, 838.78607177734, 62.776500701904, -836.81530761719, 838.41137695312, 62.801963806152, 0, 70 }));
        hud.show(false);
    else
        if ((not clientData.isLogged)) then
            hud.show(false)
        end
    end
    if (clientData.isLogged and clientData.globalState == 'selectingTeam' and (not TeamSelector.isActive)) then
        TeamSelector.Init()
    end
end)

addEvent('Worlds>UpdatePlayerList', true)
addEventHandler('Worlds>UpdatePlayerList', root, function(instances)
    if( PlayerManager.Instances ~= instances ) then 
        PlayerManager.Instances = instances;
        PlayerManager.MyWorld = { };
        local clientWorld = getClientWorld( )
        if( clientWorld and clientWorld.id ) then 
            for k, v in pairs(instances) do
                if ( v.world and v.world.id and v.world.id == clientWorld.id ) then 
                    table.insert( PlayerManager.MyWorld, v )
                end 
            end
        end 
    end
end)


function getClientData()
    return PlayerManager.Client;
end

function getClientWorld()
    local clientData = getClientData();
    -- iprint( clientData.world )
    if (clientData and clientData.world and clientData.world.id) then
        return WorldManager.instances[clientData.world.id];
    end
end

addEventHandler('onClientKey', root, function(button, press)
    local data  = getClientData();
    local world = getClientWorld();

    if (button == WEAPON_MANAGER_KEY and press and world and world.id and data.world and data.world.data and data.world.id) then
        local CWorldData = data.world.data or false;
        local team = CWorldData.team.id or false;
        local isSub = CWorldData.team and CWorldData.team.sub;
        local worldTeam = world.Teams and world.Teams[team] or false;

        if (team and worldTeam and (not isSub)) then
            if GunMenu then
                local weaponsData = world.Weapons or {}
                GunMenu.toggle(world.id, weaponsData)
            end
        end
    end

    if (button == TEAM_SELECTOR_KEY and press) then
        if not data or not data.world or not data.world.id then return end

        local w = world
        if w and w.Settings and w.Settings.freeForAll then return end

        local CWorldData = data.world.data or {}
        local state = CWorldData.state

        if pendingTeamChange then
            pendingTeamChange = false
            outputChatBox('#FF0000Team change cancelled.', 255, 255, 255, true)
            return
        end

        if state == 'alive' then
            pendingTeamChange = true
            outputChatBox('#FFAA00Wait to die to change team, press F4 to cancel.', 255, 255, 255, true)
        else
            triggerServerEvent('Worlds>requestTeamSelector', resourceRoot)
        end
    end
end)

addEventHandler('onClientResourceStart', resourceRoot, function()
    triggerServerEvent('Players>OnResourceLoaded', resourceRoot);
end)
