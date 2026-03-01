CameraState = {
    active = false,
    startTime = 0,
    duration = 5000, 
    angle = 0,
    marker = nil,
    transitionStarted = false,
    transitionStart = nil,
    transitionDuration = 1500, 
    playerPosition = nil
}
local updateTick = getTickCount( ); 

function startMapOverview(centralMarker, timer)
    if not centralMarker then 
        return 
    end
    
    if ( not centralMarker.x ) or ( not centralMarker.y ) or ( not centralMarker.z ) then
        return
    end

    if( CameraState.active ) then 
        return 
    end
    iprint('CAMERA OVERVIEW REQUESTED', timer , getTickCount( ))
    if( (not timer) or (not isTimer(timer) )) then return end; 
    local duration = timer:getDetails( ); 

    CameraState.active = true
    CameraState.startTime = getTickCount()
    CameraState.marker = centralMarker
    CameraState.angle = 0
    CameraState.transitionStarted = false
    CameraState.duration = duration
    

    if not isEventHandlerAdded("onClientRender", root, renderMapCamera) then
        addEventHandler("onClientRender", root, renderMapCamera)
    end
    
    local transitionStartTime = math.max(100, duration - CameraState.transitionDuration)
    
    setTimer(function()
        if not CameraState.active then return end
        CameraState.transitionStarted = true
        CameraState.transitionStart = getTickCount()
        CameraState.playerPosition = {getElementPosition(localPlayer)}
    end, transitionStartTime, 1)
end
function renderMapCamera()
    
    if (not CameraState.active) then
        removeEventHandler("onClientRender", root, renderMapCamera)
        return
    end
    local currentTime = getTickCount()
    
    if not CameraState.transitionStarted then
        local elapsedTime = currentTime - CameraState.startTime
        local progress = elapsedTime / CameraState.duration
        
        CameraState.angle = progress * 360
        
        local radius = 70 
        local height = 25
        local markerX, markerY, markerZ = CameraState.marker.x, CameraState.marker.y, CameraState.marker.z
        
        local cameraX = markerX + radius * math.cos(math.rad(CameraState.angle))
        local cameraY = markerY + radius * math.sin(math.rad(CameraState.angle))
        local cameraZ = markerZ + height
        
        setCameraMatrix(cameraX, cameraY, cameraZ, markerX, markerY, markerZ)
    else
        local elapsedTime = currentTime - CameraState.transitionStart
        local progress = math.min(1, elapsedTime / CameraState.transitionDuration)
        
        if progress >= 1 then
            CameraState.active = false
            setCameraTarget(localPlayer)
            removeEventHandler("onClientRender", root, renderMapCamera)
            return
        end
        local radius = 15 * (1 - progress) 
        local height = 10 * (1 - progress)
        local markerX, markerY, markerZ =CameraState.marker.x, CameraState.marker.y, CameraState.marker.z
        
        local cameraX = markerX + radius * math.cos(math.rad(CameraState.angle))
        local cameraY = markerY + radius * math.sin(math.rad(CameraState.angle))
        local cameraZ = markerZ + height
        
        local playerX, playerY, playerZ = unpack(CameraState.playerPosition)
        
        local interpX = cameraX * (1 - progress) + playerX * progress
        local interpY = cameraY * (1 - progress) + playerY * progress
        local interpZ = cameraZ * (1 - progress) + playerZ * progress
        setCameraMatrix(interpX, interpY, interpZ, markerX * (1 - progress) + playerX * progress, markerY * (1 - progress) + playerY * progress, markerZ * (1 - progress) + playerZ * progress)
    end
end
