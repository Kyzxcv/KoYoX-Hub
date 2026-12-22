--====================================================================
--  KOYOX | 99 NIGHTS IN THE FOREST (Kuromi Velvet Edition)
--  Build #1 | Powered by KoYoX_RvxAdapter v1.0 + KoYoX_UI.lua
--====================================================================

local Adapter = nil
for _, ap in ipairs({ "KoYoX/KoYoX_RvxAdapter.lua", "KoYoX_RvxAdapter.lua" }) do
    if loadfile and isfile and isfile(ap) then
        local fn, err = loadfile(ap)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.RunModule) == "function" then
                Adapter = res
                break
            else
                warn("[KoYoX NightsInTheForest] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX NightsInTheForest] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX NightsInTheForest] Missing KoYoX/KoYoX_RvxAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_99Nights_UI",
    Title       = "99 NIGHTS FOREST",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.6",
    Badge       = "99 NIGHTS",
    BubbleTag   = "99N",
    NavIcon     = "moon",
    NavTitle    = "99 NIGHTS",
    ShutdownKey = "__KOYOX_99NIGHTS_SHUTDOWN",
    ModulePaths = { "KoYoX/NightsInTheForest/module.lua", "NightsInTheForest/module.lua" },
    OnDestroy   = function()
        if shared and type(shared.Voidware_NightsInTheForest_Library) == "table"
            and type(shared.Voidware_NightsInTheForest_Library.Unload) == "function" then
            pcall(function() shared.Voidware_NightsInTheForest_Library:Unload() end)
        end
    end,
})
