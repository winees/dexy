-- DEXY - loader
-- 1. Hospede o hub.lua em um link RAW (GitHub, Pastebin, etc.)
-- 2. Cole o link na variável URL abaixo
-- 3. No executor, rode este arquivo (ou só a linha do loadstring)

local URL = "https://raw.githubusercontent.com/winees/dexy/main/hub.lua"

local ok, source = pcall(function()
    return game:HttpGet(URL)
end)

if not ok or type(source) ~= "string" or source == "" then
    return warn("[DEXY] Falha ao baixar o script: " .. tostring(source))
end

local chunk, err = loadstring(source)
if not chunk then
    return warn("[DEXY] Erro de sintaxe: " .. tostring(err))
end

chunk()
