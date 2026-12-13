--[[
    DEXY — módulo RISOS
    ------------------------------------------------------------
    Módulo com Enable/Disable. O Enable baixa o SCRIPT INTEIRO
    (modules/antifling.lua) e executa com loadstring:

        loadstring(game:HttpGet(SCRIPT_URL))()

    O script liga a animação direto, sem criar Tool, então nada
    aparece na mochila/hotbar do Roblox. O hub só chama Start/Stop.

    Funciona em R6 e R15 (não depende de Torso/UpperTorso).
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
local scriptApi = nil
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

local SCRIPT_URL = getBaseUrl() .. "modules/antifling.lua?v=" .. tostring(os.time())

local function getHumanoid()
    local character = player.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

-- Remove Tools antigos de versões anteriores do script (agora o RISOS
-- não usa Tool, mas isso limpa o ícone que já tenha ficado na mochila).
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
        return nil, "falha ao baixar o script"
    end

    local head = source:sub(1, 64):lower()
    if head:find("404", 1, true)
        or head:find("<!doctype", 1, true)
        or head:find("<html", 1, true) then
        return nil, "script não encontrado no servidor"
    end

    scriptSource = source
    return scriptSource
end

local function loadScript()
    if scriptApi then
        return scriptApi
    end

    local source, err = getScriptSource()
    if not source then
        return nil, err
    end

    if type(loadstring) ~= "function" then
        return nil, "loadstring indisponível"
    end

    local chunk, compileErr = loadstring(source)
    if not chunk then
        return nil, "erro de sintaxe: " .. tostring(compileErr)
    end

    local env = scriptEnv()

    -- Se o hub foi reexecutado, encerra a instância antiga antes de
    -- criar outra para não duplicar animação/conexões.
    if type(env.RISOS_STOP) == "function" then
        pcall(env.RISOS_STOP)
    end

    if env.JERK_OFF_SPEED == nil then
        env.JERK_OFF_SPEED = 1
    end

    local ok, result = pcall(chunk)
    if not ok then
        return nil, "erro ao executar: " .. tostring(result)
    end

    if type(result) == "table" and type(result.Start) == "function" then
        scriptApi = result
    elseif type(env.RISOS_START) == "function" then
        scriptApi = {
            Start = env.RISOS_START,
            Stop = env.RISOS_STOP,
            IsActive = function()
                return env.RISOS_ACTIVE == true
            end,
        }
    else
        return nil, "script não expôs Start/Stop"
    end

    return scriptApi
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

    -- Limpa o Tool de versões antigas antes de iniciar sem Tool.
    removeTools()

    local api, err = loadScript()
    if not api then
        return false, err
    end

    local ok, startResult, startErr = pcall(api.Start)
    if not ok then
        return false, "erro ao iniciar: " .. tostring(startResult)
    end

    if startResult == false then
        return false, startErr or "não foi possível iniciar"
    end

    if type(api.IsActive) == "function" and not api.IsActive() then
        return false, "não foi possível iniciar"
    end

    enabled = true
    return true
end

function Module.Disable()
    enabled = false

    if scriptApi and type(scriptApi.Stop) == "function" then
        pcall(scriptApi.Stop)
    else
        local stopFn = scriptEnv().RISOS_STOP
        if type(stopFn) == "function" then
            pcall(stopFn)
        end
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

Module.Name = "RISOS"
Module.Version = "1.2.0"

return Module
