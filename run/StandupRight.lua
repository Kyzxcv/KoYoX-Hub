-- KoYoX Standalone Pure-Stream Runner: StandupRight
-- Run directly: loadstring(game:HttpGet("https://raw.githubusercontent.com/Kyzxcv/KoYoX-Hub/main/run/StandupRight.lua"))()
local env = (getgenv and getgenv()) or _G
local RAW = "https://raw.githubusercontent.com/Kyzxcv/KoYoX-Hub/main/"
if env then env.__KOYOX_RAW = RAW; env.__KOYOX_MEM = env.__KOYOX_MEM or {} end
local MEM = (env and env.__KOYOX_MEM) or {}

local function normKey(p) return (tostring(p or ""):gsub("\\", "/"):gsub("^KoYoX/", "")) end
local function httpGetRaw(u)
    local ok, r = pcall(function() return game:HttpGet(u) end)
    if ok and type(r) == "string" and #r > 0 then return true, r end
    local req = (env and (env.request or env.http_request or (env.syn and env.syn.request))) or request or http_request
    if type(req) == "function" then
        local okR, resp = pcall(req, { Url = u, Method = "GET" })
        if okR and type(resp) == "table" and tonumber(resp.StatusCode) == 200 and type(resp.Body) == "string" then
            return true, resp.Body
        end
    end
    return false, tostring(r)
end

local FILES = {
    { key = "KoYoX_UI.lua", remote = "KoYoX_UI.lua" },
    { key = "StandupRight/01_core.lua", remote = "games/StandupRight/01_core.lua" },
    { key = "StandupRight/02_ui_base.lua", remote = "games/StandupRight/02_ui_base.lua" },
    { key = "StandupRight/03_tabs_main.lua", remote = "games/StandupRight/03_tabs_main.lua" },
    { key = "StandupRight/04_tabs_features.lua", remote = "games/StandupRight/04_tabs_features.lua" },
    { key = "StandupRight/05_tabs_misc.lua", remote = "games/StandupRight/05_tabs_misc.lua" },
    { key = "StandupRight/06_combat.lua", remote = "games/StandupRight/06_combat.lua" },
    { key = "StandupRight/loader.lua", remote = "games/StandupRight/loader.lua" },
}

local bust = "?t=" .. tostring(os.time())
local toFetch = {}
for _, it in ipairs(FILES) do
    local k = normKey(it.key)
    local keepCache = (k == "KoYoX_UI.lua" or k == "KoYoX_RvxAdapter.lua" or k == "KoYoX_WindAdapter.lua")
    if (not keepCache) or MEM[k] == nil then
        table.insert(toFetch, { key = k, url = RAW .. it.remote })
    end
end

if #toFetch > 0 then
    local done, total = 0, #toFetch
    for _, f in ipairs(toFetch) do
        task.spawn(function()
            local ok, body = httpGetRaw(f.url .. bust)
            if ok then MEM[f.key] = body end
            done = done + 1
        end)
    end
    local dl = os.clock() + 25
    while done < total and os.clock() < dl do task.wait(0.03) end
end

local ek = normKey("StandupRight/loader.lua")
local src = MEM[ek]
assert(type(src) == "string" and src ~= "", "[KoYoX StandupRight] Stream failed: " .. ek)

local oIs, oLoad, oRead = isfile, loadfile, readfile
local baseEnv = (getfenv and getfenv(0)) or _G
local vEnv
vEnv = setmetatable({
    isfile = function(p)
        if MEM[normKey(p)] ~= nil then return true end
        return oIs and oIs(p) or false
    end,
    readfile = function(p)
        local k = normKey(p)
        if MEM[k] ~= nil then return MEM[k] end
        return oRead and oRead(p)
    end,
    loadfile = function(p)
        local k = normKey(p)
        if MEM[k] ~= nil then
            local fn, err = loadstring(MEM[k], "@" .. tostring(p))
            if fn and setfenv then pcall(setfenv, fn, vEnv) end
            return fn, err
        end
        return oLoad and oLoad(p)
    end,
}, { __index = baseEnv, __newindex = baseEnv })

local mainFn, cErr = loadstring(src, "@StandupRight/loader.lua")
assert(mainFn, "[KoYoX StandupRight] Compile error: " .. tostring(cErr))
if setfenv then pcall(setfenv, mainFn, vEnv) end
mainFn()