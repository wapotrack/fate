PauseOverlay = {}
PauseOverlay.active = false
PauseOverlay.alpha = 0
PauseOverlay.pauseStartTick = 0
PauseOverlay.savedRoundTime = 0
PauseOverlay.teamAPauses = 0
PauseOverlay.teamBPauses = 0
PauseOverlay.maxPauses = 3
PauseOverlay.isUnpausing = false
PauseOverlay.unpauseStartTick = 0

local FADE_SPEED = 4
local UNPAUSE_DURATION = 3000

local function renderPauseOverlay()
    local world = getClientWorld()
    local clientData = getClientData()
    if not world or not world.id then return end
    if not clientData or not clientData.world or not clientData.world.id then return end

    local isPaused = world.isPaused
    local isUnpausing = PauseOverlay.isUnpausing
    local shouldShow = isPaused or isUnpausing

    -- Check if unpausing countdown finished
    if isUnpausing and PauseOverlay.unpauseStartTick > 0 then
        local elapsed = getTickCount() - PauseOverlay.unpauseStartTick
        if elapsed >= UNPAUSE_DURATION then
            PauseOverlay.isUnpausing = false
            isUnpausing = false
            shouldShow = isPaused
        end
    end

    -- Fade in/out
    if shouldShow then
        PauseOverlay.alpha = math.min(PauseOverlay.alpha + FADE_SPEED, 150)
    else
        PauseOverlay.alpha = math.max(PauseOverlay.alpha - FADE_SPEED, 0)
    end

    if PauseOverlay.alpha <= 0 then return end

    local sw, sh = screen.x, screen.y
    local a = PauseOverlay.alpha
    local textAlpha = math.min(a * 255 / 150, 255)

    -- Dark overlay
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, a))

    -- Fonts
    local pauseFont = fonts.get('futura', 26 * scale)
    local timeFont = fonts.get('futura', 15 * scale)
    local countFont = fonts.get('futura', 15 * scale)

    local baseY = sh - 220 * scale
    local titleText, timeStr

    if isUnpausing then
        -- Unpausing: countdown "in X:XX"
        titleText = 'UNPAUSING'
        local remaining = UNPAUSE_DURATION - (getTickCount() - PauseOverlay.unpauseStartTick)
        remaining = math.max(0, remaining)
        local sec = math.ceil(remaining / 1000)
        local m = math.floor(sec / 60)
        local s = sec % 60
        timeStr = string.format('in %d:%02d', m, s)
    else
        -- Paused: elapsed "X:XX ago"
        titleText = 'PAUSE'
        local elapsedMs = 0
        if PauseOverlay.pauseStartTick and PauseOverlay.pauseStartTick > 0 then
            elapsedMs = getTickCount() - PauseOverlay.pauseStartTick
        end
        local elapsedSec = math.floor(elapsedMs / 1000)
        local m = math.floor(elapsedSec / 60)
        local s = elapsedSec % 60
        timeStr = string.format('%d:%02d ago', m, s)
    end

    -- Title
    dxDrawText(titleText, 0, baseY, sw, baseY + 36 * scale,
        tocolor(255, 255, 255, textAlpha), 1, pauseFont, 'center', 'center', false, false, true)

    -- Time
    dxDrawText(timeStr, 0, baseY + 40 * scale, sw, baseY + 62 * scale,
        tocolor(180, 180, 180, textAlpha * 0.8), 1, timeFont, 'center', 'center', false, false, true)

    -- Pause counts with team colors
    local teamA = PauseOverlay.teamAPauses or 0
    local teamB = PauseOverlay.teamBPauses or 0

    local colorA = '#FFFFFF'
    local colorB = '#FFFFFF'
    if world.Teams and world.Settings then
        local t1Color = world.Settings.visual_teams_format == 'side' and
            world.Sides[world.Teams[1].Side].Color or world.Teams[1].Color
        local t2Color = world.Settings.visual_teams_format == 'side' and
            world.Sides[world.Teams[2].Side].Color or world.Teams[2].Color
        colorA = rgb2hex(t1Color[1], t1Color[2], t1Color[3])
        colorB = rgb2hex(t2Color[1], t2Color[2], t2Color[3])
    end

    local pauseCountText = string.format('%s%d #FFFFFF- %s%d', colorA, teamA, colorB, teamB)

    dxDrawText(pauseCountText, 0, baseY + 68 * scale, sw, baseY + 90 * scale,
        tocolor(255, 255, 255, textAlpha * 0.9), 1, countFont, 'center', 'center', false, false, true, true)
end

addEventHandler('onClientRender', root, renderPauseOverlay)

addEventHandler('World>FullSync', root, function(worldID, worldData)
    if not worldID or not worldData then return end

    if worldData.isPaused then
        if worldData.pauseStartTick then
            if not PauseOverlay.active or PauseOverlay.serverPauseTick ~= worldData.pauseStartTick then
                PauseOverlay.pauseStartTick = getTickCount()
                PauseOverlay.serverPauseTick = worldData.pauseStartTick
            end
        end
        PauseOverlay.savedRoundTime = worldData.savedRoundTime or 0
        PauseOverlay.active = true
        PauseOverlay.isUnpausing = false
    else
        if PauseOverlay.active and not PauseOverlay.isUnpausing then
            -- Just transitioned from paused to unpaused: start unpausing countdown
            PauseOverlay.isUnpausing = true
            PauseOverlay.unpauseStartTick = getTickCount()
        end
        if worldData.isUnpausing and worldData.unpauseStartTick then
            if not PauseOverlay.isUnpausing then
                PauseOverlay.isUnpausing = true
                PauseOverlay.unpauseStartTick = getTickCount()
            end
        elseif not worldData.isUnpausing and not PauseOverlay.active then
            PauseOverlay.isUnpausing = false
        end
        PauseOverlay.active = false
        PauseOverlay.serverPauseTick = nil
    end

    if worldData.Match and worldData.Match.active then
        PauseOverlay.teamAPauses = worldData.Match.teamAPauses or 0
        PauseOverlay.teamBPauses = worldData.Match.teamBPauses or 0
        PauseOverlay.maxPauses = 3
    else
        PauseOverlay.teamAPauses = 0
        PauseOverlay.teamBPauses = 0
    end
end)
