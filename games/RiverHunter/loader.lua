--====================================================================
--  KOYOX | RIVER HUNTER (Kuromi Velvet Edition)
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
                warn("[KoYoX RiverHunter] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX RiverHunter] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX RiverHunter] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_RiverHunter_UI",
    Title       = "RIVER HUNTER",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "FISH",
    BubbleTag   = "RIVER",
    NavIcon     = "globe",
    NavTitle    = "RIVER HUNTER",
    ShutdownKey = "__KOYOX_RIVER_SHUTDOWN",
    ModulePaths = { "KoYoX/RiverHunter/module.lua", "RiverHunter/module.lua" },
})