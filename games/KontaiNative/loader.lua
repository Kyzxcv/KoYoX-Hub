--====================================================================
--  KOYOX | KONTAI NATIVE (Kuromi Velvet Edition)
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
                warn("[KoYoX KontaiNative] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX KontaiNative] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX KontaiNative] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_KontaiNative_UI",
    Title       = "KONTAI NATIVE",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "KONTAI",
    BubbleTag   = "KONTAI",
    NavIcon     = "globe",
    NavTitle    = "KONTAI NATIVE",
    ShutdownKey = "__KOYOX_KONTAI_SHUTDOWN",
    ModulePaths = { "KoYoX/KontaiNative/module.lua", "KontaiNative/module.lua" },
})
