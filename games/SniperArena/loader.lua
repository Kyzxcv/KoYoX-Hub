--====================================================================
--  KOYOX | SNIPER ARENA (Kuromi Velvet Edition)
--  Build #1 | Powered by KoYoX_WindAdapter v2.0 + KoYoX_UI.lua
--====================================================================

local Adapter = nil
for _, ap in ipairs({ "KoYoX/KoYoX_WindAdapter.lua", "KoYoX_WindAdapter.lua" }) do
    if loadfile and isfile and isfile(ap) then
        local fn, err = loadfile(ap)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.RunModule) == "function" then
                Adapter = res
                break
            else
                warn("[KoYoX SniperArena] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX SniperArena] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX SniperArena] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_SniperArena_UI",
    Title       = "SNIPER ARENA",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "ARENA",
    BubbleTag   = "SNIPER",
    NavIcon     = "pin",
    NavTitle    = "SNIPER ARENA",
    ShutdownKey = "__KOYOX_SNIPER_SHUTDOWN",
    ModulePaths = { "KoYoX/SniperArena/module.lua", "SniperArena/module.lua" },
    OnDestroy = function()
        local env = (getgenv and getgenv()) or _G
        if env and type(env.RVXSniperArenaUnload) == 'function' then pcall(env.RVXSniperArenaUnload) end
    end,
})