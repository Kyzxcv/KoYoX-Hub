--====================================================================
--  KOYOX | MURDER MYSTERY 2 (Kuromi Velvet Edition)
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
                warn("[KoYoX MurderMystery2] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX MurderMystery2] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX MurderMystery2] Missing KoYoX/KoYoX_RvxAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_MM2_UI",
    Title       = "MURDER MYSTERY 2",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.6",
    Badge       = "MM2",
    BubbleTag   = "MM2",
    NavIcon     = "eye",
    NavTitle    = "MM2",
    ShutdownKey = "__KOYOX_MM2_SHUTDOWN",
    ModulePaths = { "KoYoX/MurderMystery2/module.lua", "MurderMystery2/module.lua" },
})
