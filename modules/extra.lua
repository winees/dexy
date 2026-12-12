--[[
    DEXY — módulo EXTRA (tool)
    ------------------------------------------------------------
    Este módulo empacota o script do tool em Enable/Disable para o
    hub poder ligar e desligar pelo botão/tecla J.

    Contrato:
      Enable()  -> cria o tool e ativa o loop
      Disable() -> remove o tool, para as animações e restaura o humanoid
      Toggle()  -> alterna e retorna o novo estado
      IsEnabled() -> boolean

    O script original fica preservado em modules/antifling.lua.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local TOOL_NAME = "Jerk Off"
local ANIMATION_MAIN = "rbxassetid://99198989"
local ANIMATION_CLOSER_HANDS = "rbxassetid://168086975"

local enabled = false
local jerking = false
local gotInitialCharacter = false
local speed = 1
local keepOnDeath = false

local template = nil
local currentTool = nil
local currentCharacter = nil
local currentHumanoid = nil
local originalWalkSpeed = nil
local originalJumpPower = nil
local mainTrack = nil
local closerHandsTrack = nil

local playerConnections = {}
local characterConnections = {}
local toolConnections = {}
local renderConnection = nil

local function disconnectList(list)
    for _, connection in ipairs(list) do
        pcall(function()
            connection:Disconnect()
        end)
    end
end

local function clearList(list)
    disconnectList(list)
    for index = #list, 1, -1 do
        list[index] = nil
    end
end

local function getHumanoid(character)
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
        or character:FindFirstChild("Humanoid")
end

local function getAnimator(humanoid)
    if not humanoid then
        return nil
    end

    local animator = humanoid:FindFirstChildOfClass("Animator")
    if animator then
        return animator
    end

    animator = Instance.new("Animator")
    animator.Parent = humanoid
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

local function stopAnimations()
    stopTrack(mainTrack)
    stopTrack(closerHandsTrack)
    mainTrack = nil
    closerHandsTrack = nil
end

local function restoreHumanoid()
    if not currentHumanoid then
        return
    end
    pcall(function()
        currentHumanoid.WalkSpeed = originalWalkSpeed or 16
        currentHumanoid.JumpPower = originalJumpPower or 50
    end)
end

local function playAnimation(animationId, looped)
    if not currentHumanoid then
        return nil
    end

    local animator = getAnimator(currentHumanoid)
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
        if track.AdjustSpeed then
            track:AdjustSpeed(speed)
        end
    end)

    return track
end

local function startAnimations()
    if jerking then
        return
    end
    jerking = true

    if currentHumanoid then
        originalWalkSpeed = currentHumanoid.WalkSpeed
        originalJumpPower = currentHumanoid.JumpPower
        pcall(function()
            currentHumanoid.WalkSpeed = 0
            currentHumanoid.JumpPower = 0
        end)
    end

    if mainTrack then
        stopTrack(mainTrack)
        mainTrack = nil
    end
    if closerHandsTrack then
        stopTrack(closerHandsTrack)
        closerHandsTrack = nil
    end

    mainTrack = playAnimation(ANIMATION_MAIN, true)
    closerHandsTrack = playAnimation(ANIMATION_CLOSER_HANDS, false)
end

local function stopAnimationsAndRestore()
    jerking = false
    stopAnimations()
    restoreHumanoid()
end

local function removeTool()
    clearList(toolConnections)

    if currentTool then
        pcall(function()
            currentTool:Destroy()
        end)
        currentTool = nil
    end
end

local function giveTool()
    if not enabled or not currentCharacter then
        return
    end

    -- O script original exige R6.
    if not currentCharacter:FindFirstChild("Torso") then
        warn("[DEXY] TOOL EXTRA: o personagem precisa ser R6")
        return
    end

    if not template then
        return
    end

    removeTool()

    local tool = template:Clone()
    tool.Parent = player:FindFirstChild("Backpack") or player
    currentTool = tool

    table.insert(toolConnections, tool.Equipped:Connect(function()
        if enabled then
            startAnimations()
        end
    end))

    table.insert(toolConnections, tool.Unequipped:Connect(function()
        if enabled then
            stopAnimationsAndRestore()
        end
    end))
end

local function handleDied()
    jerking = false
    stopAnimations()
    restoreHumanoid()

    if not keepOnDeath then
        removeTool()
    end
end

local function handleCharacter(character)
    if not enabled or not character then
        return
    end

    clearList(characterConnections)
    currentCharacter = character
    currentHumanoid = getHumanoid(character)

    if not currentHumanoid then
        return
    end

    originalWalkSpeed = currentHumanoid.WalkSpeed
    originalJumpPower = currentHumanoid.JumpPower

    table.insert(characterConnections, currentHumanoid.Died:Connect(handleDied))

    if not gotInitialCharacter or keepOnDeath then
        gotInitialCharacter = true
        giveTool()
    end
end

local function update()
    if not enabled then
        return
    end

    if jerking and currentHumanoid then
        if currentHumanoid.WalkSpeed ~= 0 then
            pcall(function()
                currentHumanoid.WalkSpeed = 0
            end)
        end
        if currentHumanoid.JumpPower ~= 0 then
            pcall(function()
                currentHumanoid.JumpPower = 0
            end)
        end
    end
end

local Module = {}

function Module.Enable()
    if enabled then
        return
    end

    enabled = true
    gotInitialCharacter = false
    jerking = false
    speed = tonumber(getgenv().JERK_OFF_SPEED) or 1
    keepOnDeath = getgenv().KEEP_ON_DEATH and true or false

    template = Instance.new("Tool")
    template.Name = TOOL_NAME
    template.RequiresHandle = false

    getgenv().JerkOffExecuted = true

    table.insert(playerConnections, player.CharacterAdded:Connect(function(character)
        if enabled then
            handleCharacter(character)
        end
    end))

    renderConnection = RunService.RenderStepped:Connect(update)

    local character = player.Character
    if character then
        handleCharacter(character)
    end
end

function Module.Disable()
    if not enabled then
        return
    end

    enabled = false
    jerking = false

    stopAnimations()
    restoreHumanoid()
    removeTool()

    clearList(toolConnections)
    clearList(characterConnections)
    clearList(playerConnections)

    if renderConnection then
        pcall(function()
            renderConnection:Disconnect()
        end)
        renderConnection = nil
    end

    if template then
        pcall(function()
            template:Destroy()
        end)
        template = nil
    end

    currentCharacter = nil
    currentHumanoid = nil
    originalWalkSpeed = nil
    originalJumpPower = nil
    gotInitialCharacter = false
    getgenv().JerkOffExecuted = false
end

function Module.Toggle()
    if enabled then
        Module.Disable()
    else
        Module.Enable()
    end
    return enabled
end

function Module.IsEnabled()
    return enabled
end

Module.Name = "TOOL EXTRA"
Module.Version = "1.0.0"

return Module
