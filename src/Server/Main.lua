MapManager     = { }; 
PlayersManager = { }; 
ModesManager   = { }; 
Worlds         = { }; 
MapArea = {}
MatchManager = {}


function Worlds.registerEvent(eventName)
    if not Worlds.Events[eventName] then
        addEvent(eventName, true)
        Worlds.Events[eventName] = true
    end
end