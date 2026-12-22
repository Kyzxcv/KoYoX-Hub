--====================================================================
--  KOYOX | PRISON LIFE (Kuromi Velvet Edition)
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
                warn("[KoYoX PrisonLife] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX PrisonLife] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX PrisonLife] Missing KoYoX/KoYoX_RvxAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_PrisonLife_UI",
    Title       = "PRISON LIFE",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.6",
    Badge       = "PRISON",
    BubbleTag   = "PRISON",
    NavIcon     = "shield",
    NavTitle    = "PRISON LIFE",
    ShutdownKey = "__KOYOX_PRISON_SHUTDOWN",
    ModulePaths = { "KoYoX/PrisonLife/module.lua", "PrisonLife/module.lua" },
})
