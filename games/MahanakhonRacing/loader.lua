--====================================================================
--  KOYOX | MAHANAKHON RACING (Kuromi Velvet Edition)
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
                warn("[KoYoX MahanakhonRacing] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX MahanakhonRacing] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX MahanakhonRacing] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_Mahanakhon_UI",
    Title       = "MAHANAKHON RACING",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "AUTO",
    BubbleTag   = "RACE",
    NavIcon     = "bolt",
    NavTitle    = "MAHANAKHON RACING",
    ShutdownKey = "__KOYOX_MAHANAKHON_SHUTDOWN",
    ModulePaths = { "KoYoX/MahanakhonRacing/module.lua", "MahanakhonRacing/module.lua" },
})