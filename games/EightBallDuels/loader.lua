--====================================================================
--  KOYOX | 8 BALL DUELS (Kuromi Velvet Edition)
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
                warn("[KoYoX EightBallDuels] Adapter error: " .. tostring(res))
            end
        else
            warn("[KoYoX EightBallDuels] Adapter compile error: " .. tostring(err))
        end
    end
end
if not Adapter then
    warn("[KoYoX EightBallDuels] Missing KoYoX/KoYoX_RvxAdapter.lua!")
    return
end

Adapter.RunModule({
    GuiName     = "KoYoX_EightBall_UI",
    Title       = "8 BALL DUELS",
    Subtitle    = "VELVET EDITION",
    Version     = "v1.6",
    Badge       = "POOL",
    BubbleTag   = "8BALL",
    NavIcon     = "pin",
    NavTitle    = "8 BALL DUELS",
    ShutdownKey = "__KOYOX_8BALL_SHUTDOWN",
    ModulePaths = { "KoYoX/EightBallDuels/module.lua", "EightBallDuels/module.lua" },
    OnDestroy   = function()
        local env = (getgenv and getgenv()) or _G
        if env and type(env.RVX_POOL) == "table" and type(env.RVX_POOL.stop) == "function" then
            pcall(env.RVX_POOL.stop)
        end
    end,
})
