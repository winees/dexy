--// Fully made by @sakupenny, comments are made by me too.
--// Adaptado para DEXY: sem Tool (nao aparece na mochila), R6 e R15.
--// R15 usa "Bug Net - R15 Swing" (698251653) no trecho 0.58-0.72,
--// que e o equivalente R15 usado por esse tipo de script.

local function configuredAnimation(keys, fallback)
    for _, key in ipairs(keys) do
        local value = getgenv()[key]
        if type(value) == "string" and value ~= "" then
            return value
        end
    end
    return fallback
end

local JerkOffSpeed = tonumber(getgenv().JERK_OFF_SPEED) or 1

-- R15: mesmo trecho/velocidade usados na versao R15 conhecida
local R15_SPEED = tonumber(getgenv().RISOS_SPEED_R15) or 0.4
local R15_START = tonumber(getgenv().RISOS_R15_START) or 0.58
local R15_END = tonumber(getgenv().RISOS_R15_END) or 0.72

local MAIN_ANIMATIONS = {
    R6_JERK = configuredAnimation({ "RISOS_ANIMATION" }, "rbxassetid://99198989"),
    R6_CLOSER = configuredAnimation({ "RISOS_CLOSER_ANIMATION" }, "rbxassetid://168086975"),
    R15_JERK = configuredAnimation(
        { "RISOS_ANIMATION_R15", "RISOS_ANIMATION" },
        "rbxassetid://698251653"
    ),
}

local Player = game.Players.LocalPlayer
local RunService = game:GetService("RunService")

local Character = nil
local Humanoid = nil
local JerkingOff = false
local jerkoffTrack = nil
local closerhandsTrack = nil
local r15Track = nil
local usingR15 = false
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
    stopTrack(r15Track)
    jerkoffTrack = nil
    closerhandsTrack = nil
    r15Track = nil
    usingR15 = false
end

local function playAnimation(animationId, looped, speed)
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
        track:AdjustSpeed(speed or JerkOffSpeed)
    end)

    return track
end

local function isR15Rig()
    if Humanoid and Humanoid.RigType ~= nil then
        return Humanoid.RigType == Enum.HumanoidRigType.R15
    end
    return Character ~= nil and Character:FindFirstChild("UpperTorso") ~= nil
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
    usingR15 = isR15Rig()

    if usingR15 then
        r15Track = playAnimation(MAIN_ANIMATIONS.R15_JERK, true, R15_SPEED)
        if r15Track then
            pcall(function()
                r15Track.TimePosition = R15_START
            end)
            print("[RISOS] R15: animacao carregada")
        else
            warn("[RISOS] R15: nao foi possivel carregar a animacao")
        end
        return
    end

    jerkoffTrack = playAnimation(MAIN_ANIMATIONS.R6_JERK, true)
    closerhandsTrack = playAnimation(MAIN_ANIMATIONS.R6_CLOSER, false)

    if not jerkoffTrack then
        warn("[RISOS] R6: nao foi possivel carregar a animacao")
    end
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

    -- No R15 a animacao e longa; ficamos repetindo o trecho util.
    if usingR15 and r15Track then
        local ok, position = pcall(function()
            return r15Track.TimePosition
        end)

        if ok and position >= R15_END then
            pcall(function()
                r15Track.TimePosition = R15_START
            end)
        end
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
