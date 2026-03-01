ModesManager.Modes = { }; 
ModesManager.ModesByName = { }; 
function ModesManager.createMode( modeName, settings )
    if( not modeName ) then 
        return false, 'Mode name not provided'; 
    end
    modeName = modeName:lower(); 
    if( ModesManager.ModesByName[modeName] ) then 
        return false, 'Mode already exists'; 
    end
    local ID = #ModesManager.Modes + 1;
    ModesManager.Modes[ID] = { }; 
    ModesManager.Modes[ID].ID = ID;
    ModesManager.Modes[ID].Name = modeName; 
    ModesManager.Modes[ID].FriendlyName = settings.friendlyName or false; 
    ModesManager.Modes[ID].Settings = settings;  
    ModesManager.ModesByName[modeName] = ModesManager.Modes[ID]; 
    return ModesManager.Modes[ID], 'Mode created with id: ' .. ID, ID; 

end
function ModesManager.getMode( modeName )
    if( not modeName ) then 
        return false, 'Mode name not provided'; 
    end
    if( not ModesManager.ModesByName[modeName] ) then 
        return false, 'Mode does not exist'; 
    end
    return ModesManager.ModesByName[modeName]; 
end
function ModesManager.getModes()
    return ModesManager.Modes; 
end
function ModesManager.getMaps( modeName )
    if( not modeName ) then 
        return false, 'Mode name not provided'; 
    end
    if( not ModesManager.ModesByName[modeName] ) then 
        return false, 'Mode does not exist'; 
    end
    local self = ModesManager.ModesByName[modeName]; 
    local Maps = { }; 
    for k, v in pairs( getResources( ) ) do 
        local resourceName = getResourceName( v );  
        if( resourceName and string.sub( resourceName:lower(), 1, #self.Name:lower()+1 ) == self.Name:lower()..'_' ) then
            table.insert( Maps, { resourceName = resourceName, mapName = resourceName:sub( #self.Name+2 ) } ) 
        end
    end 
    return Maps; 

end 

