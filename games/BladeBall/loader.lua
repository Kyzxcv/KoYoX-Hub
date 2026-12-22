--====================================================================
--  KOYOX | BLADE BALL (Kuromi Velvet Edition)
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
                warn("[KoYoX BladeBall] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX BladeBall] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX BladeBall] Missing KoYoX/KoYoX_RvxAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_BladeBall_UI",
    Title       = "BLADE BALL",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.6",
    Badge       = "PARRY",
    BubbleTag   = "BLADE",
    NavIcon     = "bolt",
    NavTitle    = "BLADE BALL",
    ShutdownKey = "__KOYOX_BLADEBALL_SHUTDOWN",
    ModulePaths = { "KoYoX/BladeBall/module.lua", "BladeBall/module.lua" },
    OnDestroy   = function()
        local env = (getgenv and getgenv()) or _G
        if env then
            if type(env._CSKR_VisualVisual_Stop) == "function" then
                pcall(env._CSKR_VisualVisual_Stop)
            end
            env.AutoStop = true
        end
    end,
})
