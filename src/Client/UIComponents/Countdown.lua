
Countdown = {} 
Countdown.timers = { }
Countdown.active = false
Countdown.count = 3

function dxDrawAnimatedImage(path, animationType, additionalText)
    if type(dataAnimatedImages) ~= "table" then
        dataAnimatedImages = {}
    end
    
    table.insert(dataAnimatedImages, {
        path,
        animationType,
        getTickCount(),
        additionalText
    })
    
    if #dataAnimatedImages == 1 then
        if not isEventHandlerAdded("onClientRender", root, onClientAnimatedImagesRender) then
            addEventHandler("onClientRender", root, onClientAnimatedImagesRender)
        end
    end
    
    return #dataAnimatedImages
end

function dxStopAnimatedImage(id)
    if dataAnimatedImages[id] then
        table.remove(dataAnimatedImages, id)
        if #dataAnimatedImages == 0 then
            removeEventHandler("onClientRender", root, onClientAnimatedImagesRender)
        end
        return true
    end
    return false
end

function Countdown.startCount(count, timeLeft)
    Countdown.count = count
    -- iprint("Countdown.startCount", count)
    
    Countdown.start(Countdown.count)
    
    if Countdown.timers.visual and isTimer(Countdown.timers.visual) then
        killTimer(Countdown.timers.visual)
    end

    if count > 0 then
        local interval = 1000
        if timeLeft then
            interval = math.max(1, timeLeft - (count - 1) * 1000)
        end
        
        Countdown.timers.visual = setTimer(function()
            -- iprint('COUNTDOWN TIMER', Countdown.count)
            Countdown.startCount(Countdown.count - 1)
            if Countdown.count <= 0 then
                Countdown.active = false
            end
        end, interval, 1)
    else
        Countdown.active = false
    end
end     

function Countdown.start(number)
    if number == 0 then
        dxDrawAnimatedImage("assets/images/count_go.png", 2)
        playSoundFrontEnd(45)
    elseif number <= 3 then
        dxDrawAnimatedImage("assets/images/count_" .. number .. ".png", 1)
        playSoundFrontEnd(44)
    end
end

function onClientAnimatedImagesRender()
    for i, data in ipairs(dataAnimatedImages) do
        local path, animType, startTime = unpack(data)
        local elapsedTime = getTickCount() - startTime
        local winnerText = data[4]
        
        if animType == 1 then
            if elapsedTime < 100 then
                local progress = 1 - elapsedTime / 100
                dxDrawImage(
                    screen.x * 0.5 - 64 - screen.y * progress,
                    screen.y * 0.3 - 32 - screen.y * 0.5 * progress,
                    screen.y * progress + 128,
                    screen.y * progress + 64,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255 * (1 - progress)),
                    true
                )
            elseif elapsedTime < 600 then
                dxDrawImage(
                    screen.x * 0.5 - 64 + screen.x * (elapsedTime - 100) / 500 * 0.1,
                    screen.y * 0.3 - 32,
                    128, 64,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255),
                    true
                )
            elseif elapsedTime < 700 then
                local progress = (elapsedTime - 600) / 100
                dxDrawImage(
                    screen.x * 0.6 - 64 + screen.x * progress * 0.4,
                    screen.y * 0.3 - 32,
                    128, 64,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255 * (1 - progress)),
                    true
                )
            else
                table.remove(dataAnimatedImages, i)
                if #dataAnimatedImages == 0 then
                    return removeEventHandler("onClientRender", root, onClientAnimatedImagesRender)
                end
            end
        elseif animType == 2 then
            if elapsedTime < 100 then
                local progress = 1 - elapsedTime / 100
                dxDrawImage(
                    screen.x * 0.5 - 64 + 32 * progress,
                    screen.y * 0.3 - 32 - screen.y * 0.25 * progress,
                    screen.y * progress + 128,
                    screen.y * progress + 64,
                    path,
                    30 * progress,
                    0, 0,
                    tocolor(255, 255, 255, 255 * (1 - progress)),
                    true
                )
            elseif elapsedTime < 150 then
                local progress = (elapsedTime - 100) / 50
                dxDrawImage(
                    screen.x * 0.5 - 64 - 128 * progress,
                    screen.y * 0.3 - 32 - 64 * progress,
                    256 * progress + 128,
                    128 * progress + 64,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255),
                    true
                )
            elseif elapsedTime < 200 then
                local progress = 1 - (elapsedTime - 150) / 50
                dxDrawImage(
                    screen.x * 0.5 - 64 - 128 * progress,
                    screen.y * 0.3 - 32 - 64 * progress,
                    256 * progress + 128,
                    128 * progress + 64,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255),
                    true
                )
            elseif elapsedTime < 2200 then
                local progress = (elapsedTime - 200) / 2000
                dxDrawImage(
                    screen.x * 0.5 - 64 + 16 * progress,
                    screen.y * 0.3 - 32 + 8 * progress,
                    128 - 32 * progress,
                    64 - 16 * progress,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255),
                    true
                )
            elseif elapsedTime < 2300 then
                local progress = (elapsedTime - 2200) / 100
                dxDrawImage(
                    screen.x * 0.5 - 48,
                    screen.y * 0.3 - 24 + screen.y * 0.5 * progress,
                    96, 48,
                    path,
                    0, 0, 0,
                    tocolor(255, 255, 255, 255 * (1 - progress)),
                    true
                )
            else
                table.remove(dataAnimatedImages, i)
                if #dataAnimatedImages == 0 then
                    return removeEventHandler("onClientRender", root, onClientAnimatedImagesRender)
                end
            end
        elseif animType == 3 then 
            if elapsedTime < 300 then

                local progress = elapsedTime / 300
                local size = 0.5 + progress * 1.5
                local rotation = (1 - progress) * 20
                

                dxDrawRectangle(
                    screen.x * 0.5 - 200 * size,
                    screen.y * 0.4 - 50 * size,
                    400 * size,
                    100 * size,
                    tocolor(0, 0, 0, 150 * progress),
                    true
                )
                
                dxDrawLine(
                    screen.x * 0.5 - 200 * size,
                    screen.y * 0.4 - 50 * size,
                    screen.x * 0.5 + 200 * size,
                    screen.y * 0.4 - 50 * size,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200 * size,
                    screen.y * 0.4 + 50 * size,
                    screen.x * 0.5 + 200 * size,
                    screen.y * 0.4 + 50 * size,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200 * size,
                    screen.y * 0.4 - 50 * size,
                    screen.x * 0.5 - 200 * size,
                    screen.y * 0.4 + 50 * size,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 + 200 * size,
                    screen.y * 0.4 - 50 * size,
                    screen.x * 0.5 + 200 * size,
                    screen.y * 0.4 + 50 * size,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 * size + 2,
                    screen.y * 0.4 - 40 * size + 2,
                    screen.x * 0.5 + 190 * size + 2,
                    screen.y * 0.4 + 40 * size + 2,
                    tocolor(0, 0, 0, 200 * progress),
                    1.5 * size,
                    "bankgothic",
                    "center", "center",
                    true, false, true,
                    false, false, rotation
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 * size,
                    screen.y * 0.4 - 40 * size,
                    screen.x * 0.5 + 190 * size,
                    screen.y * 0.4 + 40 * size,
                    tocolor(255, 255, 255, 255 * progress),
                    1.5 * size,
                    "bankgothic",
                    "center", "center",
                    true, false, true,
                    false, false, rotation
                )
            elseif elapsedTime < 1000 then
                local pulse = math.sin((elapsedTime - 300) / 100) * 0.05 + 1
                
                dxDrawRectangle(
                    screen.x * 0.5 - 200 * pulse,
                    screen.y * 0.4 - 50 * pulse,
                    400 * pulse,
                    100 * pulse,
                    tocolor(0, 0, 0, 150),
                    true
                )
                
                local r = 121 + math.sin((elapsedTime - 300) / 200) * 50
                local g = 56 + math.sin((elapsedTime - 300) / 150) * 30
                local b = 252
                
                dxDrawLine(
                    screen.x * 0.5 - 200 * pulse,
                    screen.y * 0.4 - 50 * pulse,
                    screen.x * 0.5 + 200 * pulse,
                    screen.y * 0.4 - 50 * pulse,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200 * pulse,
                    screen.y * 0.4 + 50 * pulse,
                    screen.x * 0.5 + 200 * pulse,
                    screen.y * 0.4 + 50 * pulse,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200 * pulse,
                    screen.y * 0.4 - 50 * pulse,
                    screen.x * 0.5 - 200 * pulse,
                    screen.y * 0.4 + 50 * pulse,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 + 200 * pulse,
                    screen.y * 0.4 - 50 * pulse,
                    screen.x * 0.5 + 200 * pulse,
                    screen.y * 0.4 + 50 * pulse,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                
                -- Dibujar el texto del ganador con sombra
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 * pulse + 2,
                    screen.y * 0.4 - 40 * pulse + 2,
                    screen.x * 0.5 + 190 * pulse + 2,
                    screen.y * 0.4 + 40 * pulse + 2,
                    tocolor(0, 0, 0, 200),
                    1.5 * pulse,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 * pulse,
                    screen.y * 0.4 - 40 * pulse,
                    screen.x * 0.5 + 190 * pulse,
                    screen.y * 0.4 + 40 * pulse,
                    tocolor(255, 255, 255, 255),
                    1.5 * pulse,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
            elseif elapsedTime < 4000 then
                local glow = math.sin((elapsedTime - 1000) / 500) * 0.2 + 0.8
                
                dxDrawRectangle(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    400,
                    100,
                    tocolor(0, 0, 0, 150),
                    true
                )
                
                local r = 121 + math.sin((elapsedTime - 1000) / 200) * 50
                local g = 56 + math.sin((elapsedTime - 1000) / 150) * 30
                local b = 252
                
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 - 50,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 + 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 + 50,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 + 50,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 + 50,
                    tocolor(r, g, b, 255),
                    3,
                    true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 + 2,
                    screen.y * 0.4 - 40 + 2,
                    screen.x * 0.5 + 190 + 2,
                    screen.y * 0.4 + 40 + 2,
                    tocolor(0, 0, 0, 200),
                    1.5,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190,
                    screen.y * 0.4 - 40,
                    screen.x * 0.5 + 190,
                    screen.y * 0.4 + 40,
                    tocolor(255, 255, 255, 255 * glow),
                    1.5,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
            elseif elapsedTime < 4500 then
                local progress = 1 - (elapsedTime - 4000) / 500
                
                dxDrawRectangle(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    400,
                    100,
                    tocolor(0, 0, 0, 150 * progress),
                    true
                )
                
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 - 50,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 + 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 + 50,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 - 200,
                    screen.y * 0.4 + 50,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                dxDrawLine(
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 - 50,
                    screen.x * 0.5 + 200,
                    screen.y * 0.4 + 50,
                    tocolor(121, 56, 252, 255 * progress),
                    3,
                    true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190 + 2,
                    screen.y * 0.4 - 40 + 2,
                    screen.x * 0.5 + 190 + 2,
                    screen.y * 0.4 + 40 + 2,
                    tocolor(0, 0, 0, 200 * progress),
                    1.5,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
                
                dxDrawText(winnerText,
                    screen.x * 0.5 - 190,
                    screen.y * 0.4 - 40,
                    screen.x * 0.5 + 190,
                    screen.y * 0.4 + 40,
                    tocolor(255, 255, 255, 255 * progress),
                    1.5,
                    "bankgothic",
                    "center", "center",
                    true, false, true
                )
            else
                table.remove(dataAnimatedImages, i)
                if #dataAnimatedImages == 0 then
                    return removeEventHandler("onClientRender", root, onClientAnimatedImagesRender)
                end
            end
        end
    end
end