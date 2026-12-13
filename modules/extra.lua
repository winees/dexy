--[[
    DEXY — módulo EXTRA (tool)
    ------------------------------------------------------------
    Módulo com Enable/Disable. O Enable baixa o SCRIPT INTEIRO
    original (modules/antifling.lua) e executa com loadstring:

        loadstring(game:HttpGet(SCRIPT_URL))()

    A lógica do tool não é reescrita aqui; o módulo só liga,
    desliga e limpa o que o script deixou no personagem.

    Funciona em R6 e R15 (o próprio script original detecta o rig).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local FALLBACK_BASE_URL = "https://raw.githubusercontent.com/winees/dexy/main/"
local TOOL_NAME = "Jerk Off"
local ANIMATION_MAIN = "rbxassetid://99198989"
local ANIMATION_CLOSER_HANDS = "rbxassetid://168086975"

local enabled = false
local scriptSource = nil
local originalHumanoid = nil
local originalWalkSpeed = nil
local originalJumpPower = nil

local function scriptEnv()
    if type(getgenv) == "function" then
        local env = getgenv()
        if type(env) == "table" then
            return env
        end
    end
    return _G
end

local function getBaseUrl()
    local ok, base = pcall(function()
        return scriptEnv().DEXY_BASE_URL
    end)

    if ok and type(base) == "string" and base ~= "" then
        if not base:match("/$") then
            base = base .. "/"
        end
        return base
    end

    return FALLBACK_BASE_URL
end

local SCRIPT_URL = getBaseUrl() .. "modules/antifling.lua"

local function getHumanoid()
    local character = player.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

local function eachTool(callback)
    local function scan(container)
        if not container then
            return
        end

        local ok, children = pcall(function()
            return container:GetChildren()
        end)

        if not ok or type(children) ~= "table" then
            return
        end

        for _, item in ipairs(children) do
            if item:IsA("Tool") and item.Name == TOOL_NAME then
                callback(item)
            end
        end
    end

    scan(player:FindFirstChild("Backpack"))
    scan(player.Character)
    scan(ReplicatedStorage)
end

local function removeTools()
    eachTool(function(tool)
        pcall(function()
            tool:Destroy()
        end)
    end)
end

local function stopAnimations()
    local humanoid = getHumanoid() or originalHumanoid
    if not humanoid then
        return
    end

    local ok, tracks = pcall(function()
        return humanoid:GetPlayingAnimationTracks()
    end)

    if not ok or type(tracks) ~= "table" then
        return
    end

    for _, track in ipairs(tracks) do
        local animation = track.Animation
        local id = animation and animation.AnimationId or ""

        if id == ANIMATION_MAIN or id == ANIMATION_CLOSER_HANDS then
            pcall(function()
                track:Stop(0.2)
            end)
        end
    end
end

local function restoreHumanoid()
    local humanoid = getHumanoid() or originalHumanoid
    if not humanoid then
        return
    end

    pcall(function()
        humanoid.WalkSpeed = originalWalkSpeed or 16
        humanoid.JumpPower = originalJumpPower or 50
    end)
end

local function getScriptSource()
    if scriptSource then
        return scriptSource
    end

    local ok, source = pcall(function()
        return game:HttpGet(SCRIPT_URL)
    end)

    if not ok or type(source) ~= "string" or source == "" then
        return nil, "falha ao baixar o script original"
    end

    local head = source:sub(1, 64):lower()
    if head:find("404", 1, true)
        or head:find("<!doctype", 1, true)
        or head:find("<html", 1, true) then
        return nil, "script original não encontrado no servidor"
    end

    scriptSource = source
    return scriptSource
end

local function runWholeScript()
    local source, err = getScriptSource()
    if not source then
        return false, err
    end

    if type(loadstring) ~= "function" then
        return false, "loadstring indisponível"
    end

    local chunk, compileErr = loadstring(source)
    if not chunk then
        return false, "erro de sintaxe: " .. tostring(compileErr)
    end

    local env = scriptEnv()

    -- O script original usa essas flags para não rodar duas vezes e
    -- para não recriar o tool sozinho depois de um respawn.
    env.JerkOffExecuted = false
    env.KEEP_ON_DEATH = false

    if env.JERK_OFF_SPEED == nil then
        env.JERK_OFF_SPEED = 1
    end

    local ok, runErr = pcall(chunk)
    if not ok then
        return false, "erro ao executar: " .. tostring(runErr)
    end

    return true
end

local function hasTool()
    local found = false
    eachTool(function()
        found = true
    end)
    return found
end

local Module = {}

function Module.Enable()
    if enabled then
        return true
    end

    local humanoid = getHumanoid()
    if humanoid then
        originalHumanoid = humanoid
        originalWalkSpeed = humanoid.WalkSpeed
        originalJumpPower = humanoid.JumpPower
    end

    local ok, err = runWholeScript()
    if not ok then
        return false, err
    end

    enabled = true

    -- Se o script original retornou antes de criar o tool (rig
    -- incompatível ou personagem ausente), avisa o hub.
    if not hasTool() then
        enabled = false
        return false, "o script não criou o tool (rig não suportado?)"
    end

    return true
end

function Module.Disable()
    if not enabled then
        return true
    end

    enabled = false

    local humanoid = getHumanoid()
    if humanoid then
        pcall(function()
            humanoid:UnequipTools()
        end)
    end

    removeTools()
    stopAnimations()
    restoreHumanoid()

    scriptEnv().JerkOffExecuted = false
    return true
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
Module.Version = "1.1.0"

return Module
