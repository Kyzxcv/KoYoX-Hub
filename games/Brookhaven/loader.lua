--====================================================================
--  KOYOX | BROOKHAVEN RP (Kuromi Velvet Edition)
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
                warn("[KoYoX Brookhaven] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX Brookhaven] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX Brookhaven] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_Brookhaven_UI",
    Title       = "BROOKHAVEN RP",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "RP",
    BubbleTag   = "BROOK",
    NavIcon     = "home",
    NavTitle    = "BROOKHAVEN RP",
    ShutdownKey = "__KOYOX_BROOK_SHUTDOWN",
    ModulePaths = { "KoYoX/Brookhaven/module.lua", "Brookhaven/module.lua" },
})