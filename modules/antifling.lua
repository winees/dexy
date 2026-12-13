--// Fully made by @sakupenny, comments are made by me too.
--// Adaptado para DEXY: sem Tool (nao aparece na mochila) e compativel com R6/R15.
--// Executa direto e tambem expoe Start/Stop para o modulo do hub.

--// velocidade e animacoes (podem ser trocadas por IDs R15 via getgenv)
local function configAnimation(key, fallback)
    local value = getgenv()[key]
    if type(value) == "string" and value ~= "" then
        return value
    end
    return fallback
end

local JerkOffSpeed = tonumber(getgenv().JERK_OFF_SPEED) or 1

local MAIN_ANIMATIONS = {
    JERK_OFF = configAnimation("RISOS_ANIMATION", "rbxassetid://99198989"),
    CLOSER_HANDS = configAnimation("RISOS_CLOSER_ANIMATION", "rbxassetid://168086975"),
}

local Player = game.Players.LocalPlayer
local RunService = game:GetService("RunService")

local Character = nil
local Humanoid = nil
local JerkingOff = false
local jerkoffTrack = nil
local closerhandsTrack = nil
local renderConnection = nil
local characterConnection = nil
local originalWalkSpeed = 16
local originalJumpPower = 50

local function setActive(value)
    getgenv().RISOS_ACTIVE = value and true or false
end

local function waitHumanoid(character)
    if not character then
        return nil
    end
    return character:WaitForChild("Humanoid", 5)
end

local function getAnimator()
    if not Humanoid then
        return nil
    end

    local animator = Humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = Humanoid
    end

    return animator
end

local function stopTrack(track)
    if not track then
        return
    end
    pcall(function()
        track:Stop(0.2)
    end)
end

local function clearAnimations()
    stopTrack(jerkoffTrack)
    stopTrack(closerhandsTrack)
    jerkoffTrack = nil
    closerhandsTrack = nil
end

local function playAnimation(animationId, looped)
    local animator = getAnimator()
    if not animator then
        return nil
    end

    local animation = Instance.new("Animation")
    animation.AnimationId = animationId

    local ok, track = pcall(function()
        return animator:LoadAnimation(animation)
    end)

    if not ok or not track then
        animation:Destroy()
        return nil
    end

    track.Looped = looped and true or false
    pcall(function()
        track:Play()
        track:AdjustSpeed(JerkOffSpeed)
    end)

    return track
end

local function restoreMovement()
    if not Humanoid then
        return
    end

    pcall(function()
        Humanoid.WalkSpeed = originalWalkSpeed
        Humanoid.JumpPower = originalJumpPower
    end)
end

local function lockMovement()
    if not Humanoid then
        return
    end

    pcall(function()
        Humanoid.WalkSpeed = 0
        Humanoid.JumpPower = 0
    end)
end

local function startAnimations()
    clearAnimations()
    jerkoffTrack = playAnimation(MAIN_ANIMATIONS.JERK_OFF, true)
    closerhandsTrack = playAnimation(MAIN_ANIMATIONS.CLOSER_HANDS, false)
end

local function bindCharacter(character)
    Character = character
    Humanoid = waitHumanoid(character)

    if not Humanoid then
        return false
    end

    originalWalkSpeed = Humanoid.WalkSpeed
    originalJumpPower = Humanoid.JumpPower

    lockMovement()
    startAnimations()
    return true
end

local function update()
    if not JerkingOff or not Humanoid then
        return
    end

    if Humanoid.WalkSpeed ~= 0 then
        pcall(function()
            Humanoid.WalkSpeed = 0
        end)
    end

    if Humanoid.JumpPower ~= 0 then
        pcall(function()
            Humanoid.JumpPower = 0
        end)
    end
end

local function start()
    if JerkingOff then
        return true
    end

    Character = Player.Character
    if not Character then
        return false, "personagem nao encontrado"
    end

    JerkingOff = true

    if not bindCharacter(Character) then
        JerkingOff = false
        setActive(false)
        return false, "Humanoid nao encontrado"
    end

    if not renderConnection then
        renderConnection = RunService.RenderStepped:Connect(update)
    end

    setActive(true)
    return true
end

local function stop()
    JerkingOff = false
    clearAnimations()
    restoreMovement()
    setActive(false)
    return true
end

--// troca de personagem: continua ativo se estava ativo
characterConnection = Player.CharacterAdded:Connect(function(character)
    if not JerkingOff then
        return
    end

    task.spawn(function()
        if JerkingOff then
            bindCharacter(character)
        end
    end)
end)

--// API usada pelo modulo do hub
local API = {
    Start = start,
    Stop = stop,
    IsActive = function()
        return JerkingOff
    end,
}

getgenv().RISOS_START = start
getgenv().RISOS_STOP = stop
getgenv().RISOS_ACTIVE = false

--// ao executar direto, ja inicia (e o hub pode chamar Start/Stop)
local ok = start()
setActive(ok and true or false)

return API
