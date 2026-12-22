--====================================================================
--  KOYOX | AMULET STREET (Kuromi Velvet Edition)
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
                warn("[KoYoX AmuletStreet] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX AmuletStreet] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX AmuletStreet] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_AmuletStreet_UI",
    Title       = "AMULET STREET",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.0",
    Badge       = "AMULET",
    BubbleTag   = "AMULET",
    NavIcon     = "star",
    NavTitle    = "AMULET STREET",
    ShutdownKey = "__KOYOX_AMULET_SHUTDOWN",
    ModulePaths = { "KoYoX/AmuletStreet/module.lua", "AmuletStreet/module.lua" },
    OnDestroy   = function()
        local env = (getgenv and getgenv()) or _G
        if env and type(env.ThanonPhraUnload) == "function" then
            pcall(env.ThanonPhraUnload)
        end
    end,
})
