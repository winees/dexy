-- DEXY - loader
-- 1. Hospede o hub.lua em um link RAW (GitHub, Pastebin, etc.)
-- 2. Cole o link na variável URL abaixo
-- 3. Mantenha a pasta modules/ ao lado do hub (ex.: modules/antifling.lua)
-- 4. No executor, rode este arquivo (ou só a linha do loadstring)

local URL = "https://raw.githubusercontent.com/winees/dexy/main/hub.lua?v=" .. tostring(os.time())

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

-- Informa ao hub a pasta onde ele está hospedado. Os módulos sob demanda
-- (modules/antifling.lua, etc.) são buscados nessa mesma pasta.
pcall(function()
    local base = URL:match("^(.*/)")
    if base and base ~= "" and type(getgenv) == "function" then
        local env = getgenv()
        if type(env) == "table" then
            env.DEXY_BASE_URL = base
        end
    end
end)

chunk()
