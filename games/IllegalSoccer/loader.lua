--====================================================================
--  KOYOX | ILLEGAL SOCCER v1.1 (Auto Curve Shot + Auto-Dodge Edition)
--  Build #2 | PlaceId: 126987974021910 | GameId: 10155360168
--  NEW v1.1: Auto Curve Shot ([F] 1-Key Finesse Whip + LMB Curve + Auto-In-Range)
--  NEW v1.1: Auto-Dodge Slide Tackles, Violence Dash & Hostile Kicks (Remote + 60FPS Scanner)
--  Native APIs: Unlimited Stamina, Movement Multiplier, Anti-Ragdoll, ShotAimAssist,
--  HitboxSettings Expander, Auto-GK Interceptor, 3D Ball Trajectory & Tactical ESP!
--  Hotkeys: [F] Auto Curve Shot | [Q] Hold Goal Aim | [E] Hold Ball Chase | [End] Stealth
--====================================================================

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local UserInputService   = game:GetService("UserInputService")
local HttpService        = game:GetService("HttpService")
local VirtualUser        = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local WS  = workspace
local Cam = WS.CurrentCamera
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_IS_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_IS_SHUTDOWN, true)
    env.__KOYOX_IS_SHUTDOWN = nil
    task.wait(0.05)
end

-- Load Shared Kuromi Velvet UI Engine
local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            end
        end
    end
end
if not KoYoXUI then
    warn("[KoYoX IllegalSoccer] Missing KoYoX/KoYoX_UI.lua!")
    return
end

-- ====================================================================
-- Persistent Config (Saved to KoYoX/illegal_soccer_cfg.json)
-- ====================================================================
local CFG_FILE = "KoYoX/illegal_soccer_cfg.json"
local CFG = {
    -- Offense & Aim + Auto Curve Shot
    GoalAimHold      = true,          -- Hold [Q] to lock onto open enemy goal corner
    GoalAimAlways    = false,         -- Always aim-assist camera while carrying ball
    GoalCornerMode   = "SMART_OPEN",  -- SMART_OPEN | TOP_LEFT | TOP_RIGHT | CENTER
    GoalAimSmooth    = 35,            -- 15..100 (% smoothness)
    AutoCurveKey     = true,          -- Tap [F] for 1-key Auto Curve Shot into open corner!
    AutoCurveOnLMB   = true,          -- Auto-whip curve into open corner while holding LMB shoot!
    AutoCurveInRange = false,         -- Auto-fire curved banger whenever carrying ball in range!
    CurveAutoRange   = 70,            -- 40..105 studs from enemy goal
    CurveChargeMs    = 440,           -- 220..780 ms shot charge duration
    CurveWhipStuds   = 11,            -- 4..22 studs outside-in bend whip offset
    ShotAssistBoost  = true,          -- Native ShotAimAssist.Constants booster
    ShotAssistPower  = 185,           -- 100..250 (%)
    HitboxExpand     = false,         -- Native HitboxSettings size multiplier
    HitboxScale      = 135,           -- 100..220 (%)
    ChaseBallHold    = true,          -- Hold [E] to auto-chase ball
    ChaseBallAlways  = false,         -- Auto-chase ball continuously

    -- Defense, Auto-Dodge, GK & Anti-Illegal
    AutoDodge        = true,          -- Master Auto-Dodge incoming Slide Tackles & Kicks!
    AutoDodgeSlide   = true,          -- Dodge enemy Slide Tackles & Violence Dashes
    AutoDodgeKick    = true,          -- Dodge hostile Kicks & melee item swings at us
    AutoDodgeJump    = true,          -- Hop jump over ground slide tackles
    AutoDodgeRange   = 20,            -- 12..30 studs threat detection range
    AutoDodgeCdMs    = 700,           -- 400..1500 ms dodge cooldown
    UnlimitedStamina = true,          -- Native Sprint.SetUnlimitedStamina
    SpeedMultOn      = false,         -- Native Movement.SetMultiplier
    SpeedMultPct     = 115,           -- 100..145 (%)
    AntiRagdoll      = true,          -- Native Movement.SuppressServerRagdoll
    NoBarricadeCol   = true,          -- Walk right through enemy Barricades
    GKDiveAssist     = true,          -- Native GoalkeeperDiveAssist booster
    AutoGK           = false,         -- Auto-position & dive when Goalkeeper

    -- Tactical ESP & Visuals
    BallESP          = true,
    BallTrajectory   = true,
    GoalCornerMarker = true,
    PlayerESP        = true,
    ShowTeammates    = false,
    ItemESP          = true,
    CustomFOV        = 0,             -- 0 = game default, 70..115
    FPSBoost         = false,
    AntiAFK          = true,
}

local function loadConfig()
    if not (isfile and readfile and isfile(CFG_FILE)) then return end
    local okR, raw = pcall(readfile, CFG_FILE)
    if not okR or type(raw) ~= "string" or raw == "" then return end
    local okD, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
    if not (okD and type(tbl) == "table") then return end
    for k, v in pairs(CFG) do
        if tbl[k] ~= nil and type(tbl[k]) == type(v) then
            CFG[k] = tbl[k]
        end
    end
end

local function saveConfig()
    if not writefile then return end
    if makefolder and (not isfolder or not isfolder("KoYoX")) then pcall(makefolder, "KoYoX") end
    local okE, enc = pcall(HttpService.JSONEncode, HttpService, CFG)
    if okE and type(enc) == "string" then pcall(writefile, CFG_FILE, enc) end
end

loadConfig()

-- ====================================================================
-- Safe Native Module Requires (Isolated Thread so Identity Stays 8!)
-- ====================================================================
local function reqMod(path)
    local cur = ReplicatedStorage
    for seg in string.gmatch(path, "[^%.]+") do
        cur = cur and cur:FindFirstChild(seg)
    end
    if not (cur and cur:IsA("ModuleScript")) then return nil end
    local res, done = nil, false
    task.spawn(function()
        local ok, m = pcall(require, cur)
        if ok and type(m) == "table" then res = m end
        done = true
    end)
    local dl = os.clock() + 1.5
    while not done and os.clock() < dl do task.wait() end
    return res
end

local SprintClient  = reqMod("Client.Gameplay.Player.Sprint")
local MovementMod   = reqMod("Client.Gameplay.Player.Movement")
local ActorTeams    = reqMod("Client.Gameplay.ActorTeams")
local GKRole        = reqMod("Client.Gameplay.Player.GoalkeeperRole")
local DodgeClient   = reqMod("Client.Gameplay.Actions.Dodge")
local ControlsMod   = reqMod("Modules.Gameplay.Controls")
local ShotAimAssist = reqMod("Modules.Actions.ShotAimAssist")
local GKDiveAssist  = reqMod("Modules.Actions.GoalkeeperDiveAssist")
local HitboxMod     = reqMod("Modules.Gameplay.HitboxSettings")

-- Snapshot exact original constants so toggle OFF / unload restores 100% cleanly!
local ORIG_SHOT = {}
if ShotAimAssist and type(ShotAimAssist.Constants) == "table" then
    for _, k in ipairs({ "FullAssistMissStuds", "AssistFadeStuds", "MaximumBendDegrees", "MaximumRangeStuds", "KeyboardStrengthScale" }) do
        ORIG_SHOT[k] = ShotAimAssist.Constants[k]
    end
end

local ORIG_GKDIVE = {}
if GKDiveAssist and type(GKDiveAssist.Constants) == "table" then
    for _, k in ipairs({ "FullAssistMissStuds", "ZeroAssistMissStuds", "MaximumYawDegrees", "MaximumExtraReachStuds", "MaximumTravelScale" }) do
        ORIG_GKDIVE[k] = GKDiveAssist.Constants[k]
    end
end

local ORIG_HITBOX = {}
if HitboxMod then
    for _, k in ipairs({ "Receive", "AirReceive", "AssistedReceive", "SlideTackle", "Kick", "GoalkeeperAirReceive" }) do
        if type(HitboxMod[k]) == "table" and typeof(HitboxMod[k].Size) == "Vector3" then
            ORIG_HITBOX[k] = HitboxMod[k].Size
        end
    end
end

-- ====================================================================
-- Native Gameplay Modifiers (Isolated task.spawn so UI Thread Stays Identity 8!)
-- ====================================================================
local function applyStaminaMod(on)
    task.spawn(function()
        if SprintClient and type(SprintClient.SetUnlimitedStamina) == "function" then
            pcall(SprintClient.SetUnlimitedStamina, "KoYoX_Stam", on == true)
            if on and type(SprintClient.RestoreStamina) == "function" then
                pcall(SprintClient.RestoreStamina, 1)
            end
        end
    end)
end

local function applySpeedMod(on, pct)
    task.spawn(function()
        if not MovementMod then return end
        if on and (tonumber(pct) or 100) > 100 then
            local mult = math.clamp((tonumber(pct) or 115) / 100, 1.0, 1.50)
            if type(MovementMod.SetMultiplier) == "function" then
                pcall(MovementMod.SetMultiplier, "KoYoX_Speed", { WalkSpeed = mult })
            end
        else
            if type(MovementMod.ClearMultiplier) == "function" then
                pcall(MovementMod.ClearMultiplier, "KoYoX_Speed")
            end
        end
    end)
end

local function applyShotAssist(on, pct)
    task.spawn(function()
        if not (ShotAimAssist and type(ShotAimAssist.Constants) == "table") then return end
        local c = ShotAimAssist.Constants
        if on then
            local s = math.clamp((tonumber(pct) or 180) / 100, 1.0, 2.6)
            if ORIG_SHOT.FullAssistMissStuds then c.FullAssistMissStuds = ORIG_SHOT.FullAssistMissStuds * s end
            if ORIG_SHOT.AssistFadeStuds then c.AssistFadeStuds = ORIG_SHOT.AssistFadeStuds * s end
            if ORIG_SHOT.MaximumBendDegrees then c.MaximumBendDegrees = math.min(28, ORIG_SHOT.MaximumBendDegrees * s) end
            if ORIG_SHOT.MaximumRangeStuds then c.MaximumRangeStuds = ORIG_SHOT.MaximumRangeStuds * math.min(1.5, s) end
            if ORIG_SHOT.KeyboardStrengthScale then c.KeyboardStrengthScale = math.min(2.2, ORIG_SHOT.KeyboardStrengthScale * s) end
        else
            for k, v in pairs(ORIG_SHOT) do c[k] = v end
        end
    end)
end

local function applyGKDiveAssist(on)
    task.spawn(function()
        if not (GKDiveAssist and type(GKDiveAssist.Constants) == "table") then return end
        local c = GKDiveAssist.Constants
        if on then
            if ORIG_GKDIVE.FullAssistMissStuds then c.FullAssistMissStuds = 5.5 end
            if ORIG_GKDIVE.ZeroAssistMissStuds then c.ZeroAssistMissStuds = 12 end
            if ORIG_GKDIVE.MaximumYawDegrees then c.MaximumYawDegrees = 24 end
            if ORIG_GKDIVE.MaximumExtraReachStuds then c.MaximumExtraReachStuds = 6.5 end
            if ORIG_GKDIVE.MaximumTravelScale then c.MaximumTravelScale = 1.6 end
        else
            for k, v in pairs(ORIG_GKDIVE) do c[k] = v end
        end
    end)
end

local function applyHitboxExpand(on, pct)
    task.spawn(function()
        if not HitboxMod then return end
        if on then
            local s = math.clamp((tonumber(pct) or 135) / 100, 1.0, 2.3)
            for k, origSz in pairs(ORIG_HITBOX) do
                if type(HitboxMod[k]) == "table" then
                    HitboxMod[k].Size = origSz * s
                end
            end
        else
            for k, origSz in pairs(ORIG_HITBOX) do
                if type(HitboxMod[k]) == "table" then
                    HitboxMod[k].Size = origSz
                end
            end
        end
    end)
end

local function applyFPSBoost(on)
    local mp = WS:FindFirstChild("Map")
    local perf = mp and mp:FindFirstChild("Performance")
    if perf then
        for _, nm in ipairs({ "Closeup scene", "Lobby Side" }) do
            local sub = perf:FindFirstChild(nm)
            if sub then
                for _, d in ipairs(sub:GetDescendants()) do
                    if d:IsA("BasePart") then
                        pcall(function() d.CastShadow = not on end)
                    elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") then
                        pcall(function() d.Enabled = not on end)
                    end
                end
            end
        end
    end
end

-- ====================================================================
-- World & Match State Helpers (Cached in Child Thread -> RenderStepped Stays Identity 8!)
-- ====================================================================
local cachedMyTeam = nil
local cachedIsGK = false
local cachedCharTeams = {}

local function getMyTeam()
    return cachedMyTeam
end

local function getCharTeam(ch)
    return ch and cachedCharTeams[ch] or nil
end

local function getGoalParts()
    local mp = WS:FindFirstChild("Map")
    local dt = mp and mp:FindFirstChild("Data")
    if not dt then return nil, nil end
    local t1 = dt:FindFirstChild("Team1")
    local t2 = dt:FindFirstChild("Team2")
    local g1 = t1 and t1:FindFirstChild("Goal")
    local g2 = t2 and t2:FindFirstChild("Goal")
    return g1, g2
end

local function getEnemyAndOwnGoals()
    local g1, g2 = getGoalParts()
    local myTeam = getMyTeam()
    -- Team1 defends Team1.Goal (+155 Z) and attacks Team2.Goal (-155 Z)!
    if myTeam == "Team1" then
        return g2, g1
    elseif myTeam == "Team2" then
        return g1, g2
    end
    -- Practice / unknown fallback: pick whichever goal is farther in front or closer to practice arena
    return g2 or g1, g1 or g2
end

local function getActiveBallPart()
    local misc = WS:FindFirstChild("Misc")
    local vis = misc and misc:FindFirstChild("Visuals")
    if not vis then return nil end

    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local myCtx = ch and tostring(ch:GetAttribute("MotionContext") or "") or ""

    local mainBall = vis:FindFirstChild("ClientBall_MainMatch")
    if mainBall and mainBall:IsA("BasePart") and mainBall.Transparency < 0.99 and myCtx == "Match" then
        return mainBall
    end

    -- Fallback: nearest visible ClientBall_* (works seamlessly in BOTH MainMatch & Practice Arenas!)
    local best, bestD = nil, math.huge
    for _, c in ipairs(vis:GetChildren()) do
        if c:IsA("BasePart") and string.find(c.Name, "ClientBall_", 1, true) == 1 and c.Transparency < 0.99 then
            if hrp then
                local d = (c.Position - hrp.Position).Magnitude
                if d < bestD then bestD = d; best = c end
            else
                return c
            end
        end
    end
    return best or mainBall
end

local function findBallCarrier(ballPart)
    -- Check characters folder for Dribbling attribute or Ball proximity
    local charsFolder = WS:FindFirstChild("Characters")
    local bestCh, bestD = nil, 6.2
    if charsFolder then
        for _, grp in ipairs(charsFolder:GetChildren()) do
            for _, ch in ipairs(grp:GetChildren()) do
                if ch:IsA("Model") then
                    local hrp = ch:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        if ch:GetAttribute("Dribbling") == true or ch:GetAttribute("GoalkeeperCarryBallHigh") == true then
                            if not ballPart or (hrp.Position - ballPart.Position).Magnitude < 10 then
                                return ch
                            end
                        end
                        if ballPart then
                            local d = (hrp.Position - ballPart.Position).Magnitude
                            if d < bestD then bestD = d; bestCh = ch end
                        end
                    end
                end
            end
        end
    end
    return bestCh
end

local function computeSmartGoalTarget()
    local enemyGoal = getEnemyAndOwnGoals()
    if not enemyGoal then return nil end
    local gPos = enemyGoal.Position
    local halfW = math.max(8, (enemyGoal.Size.X * 0.5) - 3.6) -- ~14.4 studs inside post!
    local topY  = gPos.Y + math.min(3.0, enemyGoal.Size.Y * 0.28) -- Upper-90 corner!

    local targetX = gPos.X
    if CFG.GoalCornerMode == "TOP_LEFT" then
        targetX = (gPos.Z < 0) and (gPos.X - halfW) or (gPos.X + halfW)
    elseif CFG.GoalCornerMode == "TOP_RIGHT" then
        targetX = (gPos.Z < 0) and (gPos.X + halfW) or (gPos.X - halfW)
    elseif CFG.GoalCornerMode == "CENTER" then
        targetX = gPos.X
    else
        -- SMART_OPEN: locate enemy goalkeeper (enemy player closest to enemyGoal) and aim OPPOSITE corner!
        local myTeam = getMyTeam()
        local gkPos, gkDist = nil, 48
        local chars = WS:FindFirstChild("Characters")
        if chars then
            for _, grp in ipairs(chars:GetChildren()) do
                for _, ch in ipairs(grp:GetChildren()) do
                    if ch:IsA("Model") and ch ~= LP.Character then
                        local ct = getCharTeam(ch)
                        if (not myTeam) or (ct and ct ~= myTeam) then
                            local hrp = ch:FindFirstChild("HumanoidRootPart")
                            if hrp then
                                local d = (hrp.Position - gPos).Magnitude
                                if d < gkDist then gkDist = d; gkPos = hrp.Position end
                            end
                        end
                    end
                end
            end
        end
        if gkPos then
            -- If GK leans right (+X), shoot left (-halfW); if GK leans left (-X), shoot right (+halfW)!
            targetX = (gkPos.X >= gPos.X) and (gPos.X - halfW) or (gPos.X + halfW)
        else
            targetX = gPos.X + halfW * 0.85
        end
    end
    return Vector3.new(targetX, topY, gPos.Z)
end

-- Predict parabolic ball landing position & sample 3D arc points
local function sampleBallFlight(pos, vel)
    local pts = { pos }
    local grav = math.max(35, WS.Gravity or 196.2) * 0.42
    local curP, curV = pos, vel
    local dt = 0.08
    local landed = pos
    for _ = 1, 22 do
        curV = Vector3.new(curV.X * 0.988, curV.Y - grav * dt, curV.Z * 0.988)
        curP = curP + curV * dt
        if curP.Y <= 1.2 then
            curP = Vector3.new(curP.X, 1.2, curP.Z)
            table.insert(pts, curP)
            landed = curP
            break
        end
        table.insert(pts, curP)
        landed = curP
    end
    return pts, landed
end

-- ====================================================================
-- Create Kuromi Velvet Main Window
-- ====================================================================
local Alive = true
local Conns = {}
local function track(c) if c then table.insert(Conns, c) end; return c end

local Win = KoYoXUI.CreateWindow({
    GuiName   = "KoYoX_IllegalSoccer_UI",
    Title     = "ILLEGAL SOCCER",
    Subtitle  = "VELVET EDITION",
    Version   = "v1.1",
    Badge     = "CURVE+DODGE",
    BubbleTag = "SOCCER",
    Width     = 900,
    Height    = 590,
    Splash    = true,
})
if env then env.__KOYOX_IS_SHUTDOWN = Win.Destroy end

local T = Win.Theme
local mkLabel = KoYoXUI.Label
local Bold, Medium = Enum.Font.GothamBold, Enum.Font.GothamMedium

local TabOffense = Win:AddTab("Offense & Aim", "Smart Goal Corner Aimbot, Shot Assist, Hitbox & Ball Chase")
local TabDefense = Win:AddTab("Defense & GK", "Unlimited Stamina, Speed, Anti-Ragdoll, No Barricades & Auto-GK")
local TabESP     = Win:AddTab("Tactical ESP", "Ball Trajectory Arc, Landing Ring, Team & Item ESP")
local TabThemes  = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")

Win:AddNavSection("bolt", "Illegal Soccer", {
    { icon = "pin",     label = "Offense & Aim", tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "shield",  label = "Defense & GK",  tabIndex = 2, onClick = function() Win.SwitchTab(2) end },
    { icon = "eye",     label = "Tactical ESP",  tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
    { icon = "palette", label = "Themes",        tabIndex = 4, onClick = function() Win.SwitchTab(4) end },
})

Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Illegal Soccer v1.0", "Native APIs Connected & Ready!", T.Mint)
end)

-- ====================================================================
-- TAB 1: OFFENSE & AIM
-- ====================================================================
local statusHero = TabOffense:Custom(60, true)
local statusTopLbl = mkLabel(statusHero, "Team: --  |  Role: Outfield  |  Ball: -- m", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local _statusSubLbl = mkLabel(statusHero, "[F] Auto Curve Shot  •  [Q] Goal Aim  •  [E] Chase  •  Auto-Dodge Active", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

TabOffense:Section("AUTO CURVE SHOT (FINESSE BEND AROUND GOALKEEPER)")
TabOffense:Toggle("Press [F] for 1-Key Auto Curve Shot (Open Top Corner!)", CFG.AutoCurveKey, function(v)
    CFG.AutoCurveKey = v; saveConfig()
end)
TabOffense:Toggle("Auto-Curve Whip When Holding Left-Click Shoot", CFG.AutoCurveOnLMB, function(v)
    CFG.AutoCurveOnLMB = v; saveConfig()
end)
TabOffense:Toggle("Auto-Fire Curve Shot Whenever In Goal Range", CFG.AutoCurveInRange, function(v)
    CFG.AutoCurveInRange = v; saveConfig()
end)
TabOffense:Slider("Curve Shot Charge Time", 220, 780, CFG.CurveChargeMs, " ms", function(v)
    CFG.CurveChargeMs = v; saveConfig()
end)
TabOffense:Slider("Curve Whip Bend Offset", 4, 22, CFG.CurveWhipStuds, " studs", function(v)
    CFG.CurveWhipStuds = v; saveConfig()
end)
TabOffense:Slider("Auto-Fire Goal Distance", 40, 105, CFG.CurveAutoRange, "m", function(v)
    CFG.CurveAutoRange = v; saveConfig()
end)

TabOffense:Section("SMART GOAL CORNER AIMBOT (AUTO-AVOIDS GOALKEEPER)")
TabOffense:Toggle("Hold [Q] to Lock Onto Open Enemy Goal Corner", CFG.GoalAimHold, function(v)
    CFG.GoalAimHold = v; saveConfig()
end)
TabOffense:Toggle("Auto-Aim Open Goal Corner Whenever Carrying Ball", CFG.GoalAimAlways, function(v)
    CFG.GoalAimAlways = v; saveConfig()
end)
TabOffense:Dropdown("Target Goal Spot", {
    { value = "SMART_OPEN", label = "Smart Open Corner  (Auto-Opposite of Enemy GK!)" },
    { value = "TOP_LEFT",   label = "Top Left Corner    (Upper 90 Left)" },
    { value = "TOP_RIGHT",  label = "Top Right Corner   (Upper 90 Right)" },
    { value = "CENTER",     label = "Center High        (Power Shot Center)" },
}, CFG.GoalCornerMode, function(v)
    CFG.GoalCornerMode = tostring(v); saveConfig()
end)
TabOffense:Slider("Goal Aim Smoothness", 15, 100, CFG.GoalAimSmooth, "%", function(v)
    CFG.GoalAimSmooth = v; saveConfig()
end)

TabOffense:Section("NATIVE SHOT ASSIST & HITBOX EXPANDER")
TabOffense:Toggle("Boost Native Shot Aim Assist & Curve Bend", CFG.ShotAssistBoost, function(v)
    CFG.ShotAssistBoost = v; saveConfig()
    applyShotAssist(v, CFG.ShotAssistPower)
end)
TabOffense:Slider("Shot Assist Power", 100, 250, CFG.ShotAssistPower, "%", function(v)
    CFG.ShotAssistPower = v; saveConfig()
    if CFG.ShotAssistBoost then applyShotAssist(true, v) end
end)
TabOffense:Toggle("Expand Ball Receive / Kick / Slide Tackle Hitboxes", CFG.HitboxExpand, function(v)
    CFG.HitboxExpand = v; saveConfig()
    applyHitboxExpand(v, CFG.HitboxScale)
end)
TabOffense:Slider("Hitbox Size Multiplier", 100, 220, CFG.HitboxScale, "%", function(v)
    CFG.HitboxScale = v; saveConfig()
    if CFG.HitboxExpand then applyHitboxExpand(true, v) end
end)

TabOffense:Section("BALL CHASE ASSIST (SAFE MOVEMENT - ZERO TELEPORT)")
TabOffense:Toggle("Hold [E] to Auto-Chase Ball / Landing Spot", CFG.ChaseBallHold, function(v)
    CFG.ChaseBallHold = v; saveConfig()
end)
TabOffense:Toggle("Always Auto-Chase Ball (Toggle Mode)", CFG.ChaseBallAlways, function(v)
    CFG.ChaseBallAlways = v; saveConfig()
end)

-- ====================================================================
-- TAB 2: DEFENSE, AUTO-DODGE, GOALKEEPER & ANTI-ILLEGAL SHIELD
-- ====================================================================
TabDefense:Section("AUTO-DODGE INCOMING SLIDE TACKLES & KICKS")
TabDefense:Toggle("Enable Auto-Dodge Master (Evade Slides, Dashes & Kicks!)", CFG.AutoDodge, function(v)
    CFG.AutoDodge = v; saveConfig()
end)
TabDefense:Toggle("Dodge Slide Tackles & Violence Dash Lunges", CFG.AutoDodgeSlide, function(v)
    CFG.AutoDodgeSlide = v; saveConfig()
end)
TabDefense:Toggle("Dodge Hostile Kicks & Illegal Melee Attacks", CFG.AutoDodgeKick, function(v)
    CFG.AutoDodgeKick = v; saveConfig()
end)
TabDefense:Toggle("Auto-Jump Hop Over Ground Slide Tackles", CFG.AutoDodgeJump, function(v)
    CFG.AutoDodgeJump = v; saveConfig()
end)
TabDefense:Slider("Auto-Dodge Trigger Range", 12, 30, CFG.AutoDodgeRange, " studs", function(v)
    CFG.AutoDodgeRange = v; saveConfig()
end)
TabDefense:Slider("Auto-Dodge Cooldown", 400, 1500, CFG.AutoDodgeCdMs, " ms", function(v)
    CFG.AutoDodgeCdMs = v; saveConfig()
end)

TabDefense:Section("NATIVE MOVEMENT & ANTI-ILLEGAL PROTECTIONS")
TabDefense:Toggle("Unlimited Sprint & Jump Stamina (Native API)", CFG.UnlimitedStamina, function(v)
    CFG.UnlimitedStamina = v; saveConfig()
    applyStaminaMod(v)
end)
TabDefense:Toggle("Native Speed Multiplier (Safe Controller Boost)", CFG.SpeedMultOn, function(v)
    CFG.SpeedMultOn = v; saveConfig()
    applySpeedMod(v, CFG.SpeedMultPct)
end)
TabDefense:Slider("Speed Multiplier", 100, 145, CFG.SpeedMultPct, "%", function(v)
    CFG.SpeedMultPct = v; saveConfig()
    if CFG.SpeedMultOn then applySpeedMod(true, v) end
end)
TabDefense:Toggle("Anti-Ragdoll Shield (Suppress Tackle/Item Knockdowns)", CFG.AntiRagdoll, function(v)
    CFG.AntiRagdoll = v; saveConfig()
end)
TabDefense:Toggle("Ghost Barricades (Walk Right Through Enemy Barricades!)", CFG.NoBarricadeCol, function(v)
    CFG.NoBarricadeCol = v; saveConfig()
end)

TabDefense:Section("PRO GOALKEEPER ASSIST")
TabDefense:Toggle("Super Goalkeeper Dive Magnet (Native DiveAssist Boost)", CFG.GKDiveAssist, function(v)
    CFG.GKDiveAssist = v; saveConfig()
    applyGKDiveAssist(v)
end)
TabDefense:Toggle("Auto-Goalkeeper Shot Interceptor (Auto-Track + Dive)", CFG.AutoGK, function(v)
    CFG.AutoGK = v; saveConfig()
end)

-- ====================================================================
-- TAB 3: TACTICAL ESP & VISUALS
-- ====================================================================
TabESP:Section("BALL & GOAL VISUAL GUIDES")
TabESP:Toggle("Ball ESP Circle + Tracer + Speed & Owner", CFG.BallESP, function(v)
    CFG.BallESP = v; saveConfig()
end)
TabESP:Toggle("3D Ball Trajectory Arc & Exact Landing Ring", CFG.BallTrajectory, function(v)
    CFG.BallTrajectory = v; saveConfig()
end)
TabESP:Toggle("Open Enemy Goal Corner Target Reticle", CFG.GoalCornerMarker, function(v)
    CFG.GoalCornerMarker = v; saveConfig()
end)

TabESP:Section("PLAYER & ITEM ESP")
TabESP:Toggle("Enemy Player ESP (Box + Name + GK/Ball/Stun Tag)", CFG.PlayerESP, function(v)
    CFG.PlayerESP = v; saveConfig()
end)
TabESP:Toggle("Also Show Teammates in Player ESP", CFG.ShowTeammates, function(v)
    CFG.ShowTeammates = v; saveConfig()
end)
TabESP:Toggle("Item Box & Barricade ESP", CFG.ItemESP, function(v)
    CFG.ItemESP = v; saveConfig()
end)

TabESP:Section("CAMERA & PERFORMANCE")
TabESP:Slider("Custom Camera FOV (0 = Default)", 0, 115, CFG.CustomFOV, " deg", function(v)
    CFG.CustomFOV = v; saveConfig()
    if v == 0 and WS.CurrentCamera then pcall(function() WS.CurrentCamera.FieldOfView = 70 end) end
end)
TabESP:Toggle("FPS Booster (Reduce Stadium Crowd/VFX Shadows)", CFG.FPSBoost, function(v)
    CFG.FPSBoost = v; saveConfig()
    applyFPSBoost(v)
end)
TabESP:Toggle("Anti-AFK Shield (Prevent 20m Kick)", CFG.AntiAFK, function(v)
    CFG.AntiAFK = v; saveConfig()
end)

-- ====================================================================
-- TAB 4: THEMES
-- ====================================================================
TabThemes:Section("COZY PASTEL THEMES")
TabThemes:Dropdown("Color Theme", {
    { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
    { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
    { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
    { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
}, Win.GetThemeKey(), function(v)
    Win.ApplyTheme(v)
    Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
end)
TabThemes:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
TabThemes:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
TabThemes:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
TabThemes:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

-- Apply saved native mods on startup
applyStaminaMod(CFG.UnlimitedStamina)
applySpeedMod(CFG.SpeedMultOn, CFG.SpeedMultPct)
applyShotAssist(CFG.ShotAssistBoost, CFG.ShotAssistPower)
applyGKDiveAssist(CFG.GKDiveAssist)
applyHitboxExpand(CFG.HitboxExpand, CFG.HitboxScale)
if CFG.FPSBoost then applyFPSBoost(true) end

-- ====================================================================
-- DRAWING ESP POOL (Ultra-Light, Zero-GC RenderStepped Rendering!)
-- ====================================================================
local hasDrawing = (typeof(Drawing) == "table" or type(Drawing) == "table") and type(Drawing.new) == "function"
local allDrawings = {}
local function mkDraw(kind, props)
    if not hasDrawing then return nil end
    local ok, d = pcall(Drawing.new, kind)
    if not ok or not d then return nil end
    for k, v in pairs(props or {}) do pcall(function() d[k] = v end) end
    table.insert(allDrawings, d)
    return d
end

local ballCircle  = mkDraw("Circle", { Visible = false, Radius = 14, Thickness = 2, NumSides = 24, Filled = false, Color = Color3.fromRGB(255, 220, 80) })
local ballTracer  = mkDraw("Line",   { Visible = false, Thickness = 1.6, Color = Color3.fromRGB(255, 220, 80) })
local ballLabel   = mkDraw("Text",   { Visible = false, Size = 13, Center = true, Outline = true, Color = Color3.fromRGB(255, 232, 120) })

local goalOuter   = mkDraw("Circle", { Visible = false, Radius = 12, Thickness = 2, NumSides = 20, Filled = false, Color = Color3.fromRGB(134, 240, 196) })
local goalInner   = mkDraw("Circle", { Visible = false, Radius = 3,  Thickness = 1, NumSides = 12, Filled = true,  Color = Color3.fromRGB(255, 143, 196) })
local goalLbl     = mkDraw("Text",   { Visible = false, Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(134, 240, 196) })

local trajLines = {}
for i = 1, 20 do
    trajLines[i] = mkDraw("Line", { Visible = false, Thickness = 2, Color = Color3.fromRGB(192, 155, 255) })
end
local landRingSegs = {}
for i = 1, 12 do
    landRingSegs[i] = mkDraw("Line", { Visible = false, Thickness = 2, Color = Color3.fromRGB(134, 240, 196) })
end

local plrPool = {}
for i = 1, 24 do
    plrPool[i] = {
        box  = mkDraw("Square", { Visible = false, Thickness = 1.5, Filled = false }),
        name = mkDraw("Text",   { Visible = false, Size = 12, Center = true, Outline = true }),
    }
end

local itemPool = {}
for i = 1, 16 do
    itemPool[i] = mkDraw("Text", { Visible = false, Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(255, 184, 130) })
end

local function hideAllDrawings()
    for _, d in ipairs(allDrawings) do pcall(function() d.Visible = false end) end
end

-- ====================================================================
-- AUTO CURVE SHOT ENGINE & AUTO-DODGE EVASION ENGINE
-- ====================================================================
local curveShootingNow = false
local lastCurveAt      = 0
local lastDodgeAt      = 0
local dodgeCountSess   = 0
local cachedDodgeKey   = Enum.KeyCode.C

-- Read native Dodge keybind from ControlsMod in an isolated thread
task.spawn(function()
    if ControlsMod then
        for _, field in ipairs({ "Dodge", "Dribble", "Dash" }) do
            local v = ControlsMod[field]
            if typeof(v) == "EnumItem" then
                cachedDodgeKey = v
                break
            elseif type(v) == "table" then
                for _, kv in pairs(v) do
                    if typeof(kv) == "EnumItem" and kv.EnumType == Enum.KeyCode then
                        cachedDodgeKey = kv
                        break
                    end
                end
            end
        end
    end
end)

-- Compute Curve Shot entry target (starts outside open post, whips inward around GK!)
local function computeCurveVectors()
    local target = computeSmartGoalTarget()
    local enemyGoal = getEnemyAndOwnGoals()
    if not (target and enemyGoal) then return nil, nil end
    local gPos = enemyGoal.Position
    local whip = math.clamp(tonumber(CFG.CurveWhipStuds) or 11, 4, 22)
    -- If aiming left of goal center (target.X < gPos.X), whip further left then bend back in (+X); vice versa!
    local sideSign = (target.X >= gPos.X) and 1 or -1
    local entryPos = Vector3.new(target.X + sideSign * whip, target.Y + 1.4, target.Z)
    return entryPos, target
end

local function pressLeftMouse(down)
    local m1p = (env and env.mouse1press) or mouse1press
    local m1r = (env and env.mouse1release) or mouse1release
    if down and type(m1p) == "function" then
        pcall(m1p)
        return
    elseif (not down) and type(m1r) == "function" then
        pcall(m1r)
        return
    end
    local vp = Cam and Cam.ViewportSize or Vector2.new(960, 540)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, down == true, game, 0)
    end)
end

local function executeAutoCurveShot()
    if not Alive or curveShootingNow or (os.clock() - lastCurveAt) < 0.85 then return end
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local entryPos, finishPos = computeCurveVectors()
    if not (hrp and entryPos and finishPos and Cam) then return end

    curveShootingNow = true
    lastCurveAt = os.clock()

    -- Enable native curve zone in isolated child thread so Identity stays 8!
    task.spawn(function()
        if SprintClient and type(SprintClient.SetCurveZone) == "function" then
            pcall(SprintClient.SetCurveZone, true)
        end
    end)

    task.spawn(function()
        local chargeSec = math.clamp((tonumber(CFG.CurveChargeMs) or 440) / 1000, 0.20, 0.80)
        -- 1. Snap/aim to curve entry angle before pressing shoot
        local t0 = os.clock()
        if Cam then
            Cam.CFrame = CFrame.lookAt(Cam.CFrame.Position, entryPos)
        end
        pressLeftMouse(true)

        -- 2. Smoothly whip camera inward from outside curve angle -> open top corner during charge!
        while Alive and (os.clock() - t0) < chargeSec do
            local alpha = math.clamp((os.clock() - t0) / chargeSec, 0, 1)
            local eased = alpha * alpha * (3 - 2 * alpha)
            local curTarget = entryPos:Lerp(finishPos, eased)
            if Cam then
                Cam.CFrame = Cam.CFrame:Lerp(CFrame.lookAt(Cam.CFrame.Position, curTarget), 0.55)
            end
            RunService.RenderStepped:Wait()
        end

        -- 3. Release shot cleanly at peak bend!
        if Cam then
            Cam.CFrame = CFrame.lookAt(Cam.CFrame.Position, finishPos)
        end
        pressLeftMouse(false)

        task.delay(0.18, function()
            if SprintClient and type(SprintClient.SetCurveZone) == "function" then
                pcall(SprintClient.SetCurveZone, false)
            end
            curveShootingNow = false
        end)
    end)
end

-- Smart 3-Stage Auto-Dodge (Native Dodge i-Frames + Perpendicular Juke + Hop + Ragdoll Guard!)
local function executeSmartDodge(attackerPos, reason)
    if not Alive or not CFG.AutoDodge then return end
    local now = os.clock()
    local cdSec = math.clamp((tonumber(CFG.AutoDodgeCdMs) or 700) / 1000, 0.35, 1.8)
    if (now - lastDodgeAt) < cdSec then return end

    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) then return end

    lastDodgeAt = now
    dodgeCountSess = dodgeCountSess + 1

    -- Compute perpendicular sidestep direction away from attacker (staying inside pitch X in [-86, 86]!)
    local fromAtk = Vector3.new(hrp.Position.X - attackerPos.X, 0, hrp.Position.Z - attackerPos.Z)
    if fromAtk.Magnitude < 0.1 then fromAtk = hrp.CFrame.LookVector end
    local awayDir = fromAtk.Unit
    local perpR = Vector3.new(-awayDir.Z, 0, awayDir.X)
    local perpL = -perpR
    local candR = hrp.Position + perpR * 13 + awayDir * 5
    local candL = hrp.Position + perpL * 13 + awayDir * 5
    local pickPos = (math.abs(candR.X) <= math.abs(candL.X)) and candR or candL
    pickPos = Vector3.new(math.clamp(pickPos.X, -88, 88), hrp.Position.Y, math.clamp(pickPos.Z, -144, 144))

    -- Stage 1: Trigger native Dodge / Dribble i-Frames in isolated child thread!
    task.spawn(function()
        if DodgeClient and type(DodgeClient.HandleInputBegan) == "function" then
            pcall(DodgeClient.HandleInputBegan, { UserInputType = Enum.UserInputType.Keyboard, KeyCode = cachedDodgeKey }, false)
            task.delay(0.12, function()
                if DodgeClient and type(DodgeClient.HandleInputEnded) == "function" then
                    pcall(DodgeClient.HandleInputEnded, { UserInputType = Enum.UserInputType.Keyboard, KeyCode = cachedDodgeKey }, false)
                end
            end)
        end
        pcall(function()
            VirtualInputManager:SendKeyEvent(true, cachedDodgeKey, false, game)
            task.delay(0.08, function()
                pcall(function() VirtualInputManager:SendKeyEvent(false, cachedDodgeKey, false, game) end)
            end)
        end)
        -- Brief server ragdoll suppression safety buffer
        if MovementMod and type(MovementMod.SuppressServerRagdoll) == "function" then
            pcall(MovementMod.SuppressServerRagdoll, "KoYoX_Dodge", 1.15, nil)
        end
    end)

    -- Stage 2: Crisp perpendicular sidestep + hop over slide tackles!
    pcall(function() hum:MoveTo(pickPos) end)
    if CFG.AutoDodgeJump and (reason == "SLIDE" or reason == "DASH") then
        pcall(function() hum.Jump = true end)
    end

    if not Win.IsStealthHidden() then
        Win.Notify("Auto-Dodge", "Evaded " .. tostring(reason or "ATTACK") .. "! (#" .. tostring(dodgeCountSess) .. ")", T.Mint)
    end
end

-- Check if a specific enemy character is actively lunging/attacking toward us
local function checkHostileThreat(enemyChar, threatKind)
    if not (enemyChar and enemyChar:IsA("Model") and enemyChar ~= LP.Character) then return end
    local myTeam = getMyTeam()
    local eTeam = getCharTeam(enemyChar)
    if myTeam and eTeam and myTeam == eTeam then return end

    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local eHrp = enemyChar:FindFirstChild("HumanoidRootPart")
    if not (hrp and eHrp) then return end

    local diff = Vector3.new(hrp.Position.X - eHrp.Position.X, 0, hrp.Position.Z - eHrp.Position.Z)
    local dist = diff.Magnitude
    local maxR = math.clamp(tonumber(CFG.AutoDodgeRange) or 20, 10, 35)
    if dist > maxR or dist < 0.5 then return end

    local eLook = Vector3.new(eHrp.CFrame.LookVector.X, 0, eHrp.CFrame.LookVector.Z)
    local eVel  = Vector3.new(eHrp.AssemblyLinearVelocity.X, 0, eHrp.AssemblyLinearVelocity.Z)
    local dirToMe = diff.Unit
    local facingMe = (eLook.Magnitude > 0.1 and eLook.Unit:Dot(dirToMe) > 0.42)
    local movingToMe = (eVel.Magnitude > 8 and eVel.Unit:Dot(dirToMe) > 0.45)

    if facingMe or movingToMe or dist <= 9 then
        executeSmartDodge(eHrp.Position, threatKind)
    end
end

-- Layer 1: Instant Remote Event Threat Hooks (Zero-Frame Latency!)
do
    local remRoot = ReplicatedStorage:FindFirstChild("Remotes")
    local ballRem = remRoot and remRoot:FindFirstChild("Ball")
    local charRem = remRoot and remRoot:FindFirstChild("Characters")

    local function resolveModelFromArgs(...)
        for i = 1, select("#", ...) do
            local a = select(i, ...)
            if typeof(a) == "Instance" then
                if a:IsA("Player") and a ~= LP and a.Character then return a.Character end
                if a:IsA("Model") and a:FindFirstChild("HumanoidRootPart") and a ~= LP.Character then return a end
            elseif type(a) == "number" and a ~= LP.UserId then
                local p = Players:GetPlayerByUserId(a)
                if p and p.Character then return p.Character end
            elseif type(a) == "table" then
                local uid = a.UserId or a.userId or a.ActorUserId or a.PlayerId
                if type(uid) == "number" and uid ~= LP.UserId then
                    local p = Players:GetPlayerByUserId(uid)
                    if p and p.Character then return p.Character end
                end
            end
        end
        -- Fallback: check nearest enemy closing fast
        local ch = LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local best, bestD = nil, (tonumber(CFG.AutoDodgeRange) or 20)
        local myTeam = getMyTeam()
        local chars = WS:FindFirstChild("Characters")
        if hrp and chars then
            for _, grp in ipairs(chars:GetChildren()) do
                for _, m in ipairs(grp:GetChildren()) do
                    if m:IsA("Model") and m ~= ch then
                        local mt = getCharTeam(m)
                        if (not myTeam) or (mt and mt ~= myTeam) then
                            local mh = m:FindFirstChild("HumanoidRootPart")
                            if mh then
                                local d = (mh.Position - hrp.Position).Magnitude
                                if d < bestD then bestD = d; best = m end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    local function hookThreatRemote(rem, kind, cfgField)
        if rem and (rem:IsA("RemoteEvent") or rem:IsA("UnreliableRemoteEvent")) then
            track(rem.OnClientEvent:Connect(function(...)
                if not Alive or not CFG.AutoDodge or not CFG[cfgField] then return end
                local attacker = resolveModelFromArgs(...)
                if attacker then
                    checkHostileThreat(attacker, kind)
                end
            end))
        end
    end

    if ballRem then
        hookThreatRemote(ballRem:FindFirstChild("Tackle"),       "SLIDE", "AutoDodgeSlide")
        hookThreatRemote(ballRem:FindFirstChild("TackleEffect"), "SLIDE", "AutoDodgeSlide")
        hookThreatRemote(ballRem:FindFirstChild("ViolenceDash"), "DASH",  "AutoDodgeSlide")
        hookThreatRemote(ballRem:FindFirstChild("Kick"),         "KICK",  "AutoDodgeKick")
    end
    if charRem then
        hookThreatRemote(charRem:FindFirstChild("ActionState"),  "ATTACK", "AutoDodgeKick")
    end
end

-- [F] Hotkey listener for 1-Key Auto Curve Shot!
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe or not Alive then return end
    if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.F then
        if CFG.AutoCurveKey then
            executeAutoCurveShot()
        end
    end
end))

-- ====================================================================
-- LIVE GAMEPLAY & RENDER LOOP (60 FPS Smooth Aimbot + Curve + Auto-Dodge + GK + ESP)
-- ====================================================================
local lastBallPos = nil
local estBallVel  = Vector3.zero
local lastDiveAt  = 0
local lastHudTick = 0
local lastScanAt  = 0

track(RunService.RenderStepped:Connect(function(dt)
    if not Alive then return end
    Cam = WS.CurrentCamera
    if not Cam then return end

    if CFG.CustomFOV and CFG.CustomFOV >= 65 then
        if math.abs(Cam.FieldOfView - CFG.CustomFOV) > 0.5 then
            Cam.FieldOfView = CFG.CustomFOV
        end
    end

    local stealth = Win.IsStealthHidden()
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local ball = getActiveBallPart()

    -- Estimate accurate ball velocity even if client ball moves via CFrame interpolation!
    if ball then
        local bPos = ball.Position
        local rawV = ball.AssemblyLinearVelocity
        if rawV.Magnitude > 1 then
            estBallVel = rawV
        elseif lastBallPos and dt > 0.001 then
            local dv = (bPos - lastBallPos) / dt
            if dv.Magnitude < 450 then
                estBallVel = estBallVel:Lerp(dv, 0.45)
            end
        end
        lastBallPos = bPos
    else
        lastBallPos = nil
        estBallVel = Vector3.zero
    end

    local carrier = findBallCarrier(ball)
    local iHaveBall = (carrier ~= nil and carrier == ch)
    local isGK = cachedIsGK
    local goalTarget = computeSmartGoalTarget()

    -- 1. SMART OPEN-CORNER GOAL AIMBOT & AUTO-CURVE WHIP
    local lmbDown = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and not UserInputService:GetFocusedTextBox()
    local wantCurveAssist = CFG.AutoCurveOnLMB and lmbDown and iHaveBall and not curveShootingNow
    local wantAim = (CFG.GoalAimHold and UserInputService:IsKeyDown(Enum.KeyCode.Q) and not UserInputService:GetFocusedTextBox())
        or (CFG.GoalAimAlways and iHaveBall)

    if wantCurveAssist and hrp then
        local entryPos, finishPos = computeCurveVectors()
        if entryPos and finishPos then
            local curveAim = entryPos:Lerp(finishPos, 0.55)
            local alpha = math.clamp((tonumber(CFG.GoalAimSmooth) or 35) / 100, 0.18, 0.85)
            Cam.CFrame = Cam.CFrame:Lerp(CFrame.lookAt(Cam.CFrame.Position, curveAim), alpha)
        end
    elseif wantAim and goalTarget and hrp and not curveShootingNow then
        local camPos = Cam.CFrame.Position
        local aimCF = CFrame.lookAt(camPos, goalTarget)
        local alpha = math.clamp((tonumber(CFG.GoalAimSmooth) or 35) / 100, 0.12, 1.0)
        Cam.CFrame = Cam.CFrame:Lerp(aimCF, alpha)
    end

    -- 1B. AUTO-FIRE CURVE SHOT WHEN CARRYING BALL INSIDE RANGE
    if CFG.AutoCurveInRange and iHaveBall and not isGK and not curveShootingNow and hrp then
        local enemyGoal = getEnemyAndOwnGoals()
        if enemyGoal then
            local gDist = (enemyGoal.Position - hrp.Position).Magnitude
            if gDist <= (tonumber(CFG.CurveAutoRange) or 70) then
                executeAutoCurveShot()
            end
        end
    end

    -- 1C. LAYER 2 AUTO-DODGE SCANNER (Velocity Surge & Slide/Kick Animation Detection!)
    local nowTick = os.clock()
    if CFG.AutoDodge and hrp and (nowTick - lastScanAt) >= 0.06 then
        lastScanAt = nowTick
        local myTeam = getMyTeam()
        local maxR = math.clamp(tonumber(CFG.AutoDodgeRange) or 20, 10, 35)
        local chars = WS:FindFirstChild("Characters")
        if chars then
            for _, grp in ipairs(chars:GetChildren()) do
                for _, tch in ipairs(grp:GetChildren()) do
                    if tch:IsA("Model") and tch ~= ch then
                        local tTeam = getCharTeam(tch)
                        if (not myTeam) or (tTeam and tTeam ~= myTeam) then
                            local tHrp = tch:FindFirstChild("HumanoidRootPart")
                            if tHrp then
                                local diff = Vector3.new(hrp.Position.X - tHrp.Position.X, 0, hrp.Position.Z - tHrp.Position.Z)
                                local dist = diff.Magnitude
                                if dist > 0.5 and dist <= maxR then
                                    local dirToMe = diff.Unit
                                    local tVel = Vector3.new(tHrp.AssemblyLinearVelocity.X, 0, tHrp.AssemblyLinearVelocity.Z)
                                    local closing = tVel:Dot(dirToMe)
                                    if CFG.AutoDodgeSlide and closing >= 24 then
                                        executeSmartDodge(tHrp.Position, "SLIDE")
                                        break
                                    end
                                    -- Check active Animator tracks for slide / tackle / kick / melee swings
                                    local tHum = tch:FindFirstChildOfClass("Humanoid")
                                    local anim = tHum and tHum:FindFirstChildOfClass("Animator")
                                    if anim then
                                        local tracks = anim:GetPlayingAnimationTracks()
                                        for _, tr in ipairs(tracks) do
                                            local an = string.lower(tostring(tr.Name or (tr.Animation and tr.Animation.Name) or ""))
                                            if CFG.AutoDodgeSlide and (an:find("slide", 1, true) or an:find("tackle", 1, true) or an:find("dash", 1, true)) then
                                                checkHostileThreat(tch, "SLIDE")
                                                break
                                            elseif CFG.AutoDodgeKick and (an:find("kick", 1, true) or an:find("hit", 1, true) or an:find("punch", 1, true) or an:find("headbutt", 1, true) or an:find("swing", 1, true) or an:find("bat", 1, true) or an:find("attack", 1, true)) then
                                                if dist <= math.min(maxR, 14) then
                                                    checkHostileThreat(tch, "KICK")
                                                    break
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. SAFE AUTO-CHASE BALL (Hold [E] or Toggle)
    local wantChase = (CFG.ChaseBallHold and UserInputService:IsKeyDown(Enum.KeyCode.E) and not UserInputService:GetFocusedTextBox())
        or CFG.ChaseBallAlways
    if wantChase and ball and hum and hrp and not iHaveBall then
        local chasePos = ball.Position
        if ball.Position.Y > 4.5 and estBallVel.Magnitude > 8 then
            local _, landPt = sampleBallFlight(ball.Position, estBallVel)
            chasePos = landPt
        end
        hum:MoveTo(Vector3.new(chasePos.X, hrp.Position.Y, chasePos.Z))
    end

    -- 3. AUTO-GOALKEEPER INTERCEPTOR (Only when Goalkeeper!)
    if CFG.AutoGK and isGK and ball and hrp and hum then
        local _, ownGoal = getEnemyAndOwnGoals()
        if ownGoal then
            local gZ = ownGoal.Position.Z
            local towardGoal = ((gZ > 0 and estBallVel.Z > 12) or (gZ < 0 and estBallVel.Z < -12))
            if towardGoal then
                local vz = estBallVel.Z
                local tCross = (gZ - ball.Position.Z) / vz
                if tCross > 0.05 and tCross < 1.8 then
                    local predX = math.clamp(ball.Position.X + estBallVel.X * tCross, ownGoal.Position.X - 15.5, ownGoal.Position.X + 15.5)
                    local predY = math.clamp(ball.Position.Y + estBallVel.Y * tCross, 2, 11)
                    local standZ = (gZ > 0) and (gZ - 8.5) or (gZ + 8.5)
                    hum:MoveTo(Vector3.new(predX, hrp.Position.Y, standZ))
                    if tCross <= 0.48 and (os.clock() - lastDiveAt) > 1.1 and GKRole and type(GKRole.Dive) == "function" then
                        lastDiveAt = os.clock()
                        Cam.CFrame = CFrame.lookAt(Cam.CFrame.Position, Vector3.new(predX, predY, gZ))
                        task.spawn(pcall, GKRole.Dive)
                    end
                end
            end
        end
    end

    -- 4. Update Live Status Card (every 0.35s)
    local now = os.clock()
    if (now - lastHudTick) >= 0.35 then
        lastHudTick = now
        local myTeam = getMyTeam() or "Practice"
        local bDist = (ball and hrp) and math.floor((ball.Position - hrp.Position).Magnitude) or -1
        local carrierName = carrier and carrier.Name or "Free"
        statusTopLbl.Text = string.format(
            "Team: %s  |  Role: %s  |  Ball: %s  |  Owner: %s",
            myTeam,
            isGK and "GK" or "Outfield",
            bDist >= 0 and (tostring(bDist) .. "m") or "--",
            carrierName
        )
    end

    -- 5. TACTICAL ESP RENDERING (Hidden automatically on [End] Stealth!)
    if stealth or not hasDrawing then
        hideAllDrawings()
        return
    end

    local vp = Cam.ViewportSize
    local myTeam = getMyTeam()

    -- Ball ESP
    if CFG.BallESP and ball then
        local sp, onScr = Cam:WorldToViewportPoint(ball.Position)
        if onScr and sp.Z > 0 then
            local spd = math.floor(estBallVel.Magnitude)
            local dist = hrp and math.floor((ball.Position - hrp.Position).Magnitude) or 0
            ballCircle.Position = Vector2.new(sp.X, sp.Y)
            ballCircle.Radius = math.clamp(380 / math.max(12, sp.Z), 8, 22)
            ballCircle.Visible = true
            ballTracer.From = Vector2.new(vp.X * 0.5, vp.Y - 36)
            ballTracer.To   = Vector2.new(sp.X, sp.Y)
            ballTracer.Visible = true
            ballLabel.Position = Vector2.new(sp.X, sp.Y - ballCircle.Radius - 16)
            ballLabel.Text = string.format("BALL [%dm | %d spd]%s", dist, spd, carrier and (" • " .. carrier.Name) or "")
            ballLabel.Visible = true
        else
            ballCircle.Visible = false; ballTracer.Visible = false; ballLabel.Visible = false
        end
    else
        ballCircle.Visible = false; ballTracer.Visible = false; ballLabel.Visible = false
    end

    -- 3D Ball Trajectory Arc & Landing Ring
    local showArc = CFG.BallTrajectory and ball and (ball.Position.Y > 3.2 or estBallVel.Magnitude > 14) and not carrier
    if showArc then
        local pts, landPt = sampleBallFlight(ball.Position, estBallVel)
        for i = 1, #trajLines do
            local ln = trajLines[i]
            if i < #pts then
                local p1, on1 = Cam:WorldToViewportPoint(pts[i])
                local p2, on2 = Cam:WorldToViewportPoint(pts[i + 1])
                if on1 and on2 and p1.Z > 0 and p2.Z > 0 then
                    ln.From = Vector2.new(p1.X, p1.Y)
                    ln.To   = Vector2.new(p2.X, p2.Y)
                    ln.Visible = true
                else
                    ln.Visible = false
                end
            else
                ln.Visible = false
            end
        end
        -- Landing Ring on the grass!
        local r = 3.2
        for i = 1, #landRingSegs do
            local a1 = ((i - 1) / #landRingSegs) * math.pi * 2
            local a2 = (i / #landRingSegs) * math.pi * 2
            local w1 = landPt + Vector3.new(math.cos(a1) * r, 0.1, math.sin(a1) * r)
            local w2 = landPt + Vector3.new(math.cos(a2) * r, 0.1, math.sin(a2) * r)
            local s1, o1 = Cam:WorldToViewportPoint(w1)
            local s2, o2 = Cam:WorldToViewportPoint(w2)
            local seg = landRingSegs[i]
            if o1 and o2 and s1.Z > 0 and s2.Z > 0 then
                seg.From = Vector2.new(s1.X, s1.Y); seg.To = Vector2.new(s2.X, s2.Y); seg.Visible = true
            else
                seg.Visible = false
            end
        end
    else
        for i = 1, #trajLines do trajLines[i].Visible = false end
        for i = 1, #landRingSegs do landRingSegs[i].Visible = false end
    end

    -- Open Enemy Goal Corner Target Reticle
    if CFG.GoalCornerMarker and goalTarget then
        local gp, onG = Cam:WorldToViewportPoint(goalTarget)
        if onG and gp.Z > 0 then
            goalOuter.Position = Vector2.new(gp.X, gp.Y); goalOuter.Visible = true
            goalInner.Position = Vector2.new(gp.X, gp.Y); goalInner.Visible = true
            goalLbl.Position = Vector2.new(gp.X, gp.Y - 26)
            goalLbl.Text = wantAim and "LOCKED [OPEN CORNER]" or "OPEN CORNER [Q]"
            goalLbl.Visible = true
        else
            goalOuter.Visible = false; goalInner.Visible = false; goalLbl.Visible = false
        end
    else
        goalOuter.Visible = false; goalInner.Visible = false; goalLbl.Visible = false
    end

    -- Player ESP (Enemy / Teammate / Ball Carrier / Stun)
    local pIdx = 0
    if CFG.PlayerESP then
        local chars = WS:FindFirstChild("Characters")
        local plrsFolder = chars and chars:FindFirstChild("Players")
        if plrsFolder then
            for _, tch in ipairs(plrsFolder:GetChildren()) do
                if tch:IsA("Model") and tch ~= ch then
                    local tHrp = tch:FindFirstChild("HumanoidRootPart")
                    local tTeam = getCharTeam(tch)
                    local isAlly = (myTeam ~= nil and tTeam == myTeam)
                    if tHrp and ((not isAlly) or CFG.ShowTeammates) then
                        local topW, on1 = Cam:WorldToViewportPoint(tHrp.Position + Vector3.new(0, 3.2, 0))
                        local botW, on2 = Cam:WorldToViewportPoint(tHrp.Position - Vector3.new(0, 3.2, 0))
                        if on1 and on2 and topW.Z > 0 and pIdx < #plrPool then
                            pIdx = pIdx + 1
                            local slot = plrPool[pIdx]
                            local h = math.max(18, math.abs(botW.Y - topW.Y))
                            local w = h * 0.56
                            local isCarr = (carrier == tch)
                            local isStun = (tch:GetAttribute("Stunned") == true or tch:GetAttribute("Ragdolled") == true)
                            local col = isCarr and Color3.fromRGB(255, 220, 80)
                                or (isAlly and Color3.fromRGB(134, 240, 196) or Color3.fromRGB(255, 118, 152))
                            local dist = hrp and math.floor((tHrp.Position - hrp.Position).Magnitude) or 0
                            slot.box.Position = Vector2.new(topW.X - w * 0.5, topW.Y)
                            slot.box.Size = Vector2.new(w, h)
                            slot.box.Color = col
                            slot.box.Thickness = isCarr and 2.2 or 1.4
                            slot.box.Visible = true
                            local tag = isCarr and " [BALL]" or (isStun and " [STUN]" or "")
                            slot.name.Position = Vector2.new(topW.X, topW.Y - 15)
                            slot.name.Text = string.format("%s (%dm)%s", tch.Name, dist, tag)
                            slot.name.Color = col
                            slot.name.Visible = true
                        end
                    end
                end
            end
        end
    end
    for i = pIdx + 1, #plrPool do
        plrPool[i].box.Visible = false
        plrPool[i].name.Visible = false
    end

    -- Item Box & Barricade ESP
    local iIdx = 0
    if CFG.ItemESP then
        local misc = WS:FindFirstChild("Misc")
        local itemsF = misc and misc:FindFirstChild("Items")
        if itemsF then
            for _, it in ipairs(itemsF:GetChildren()) do
                if iIdx >= #itemPool then break end
                local pPos = nil
                if it:IsA("Model") then
                    local pp = it.PrimaryPart or it:FindFirstChildWhichIsA("BasePart", true)
                    if pp then pPos = pp.Position end
                elseif it:IsA("BasePart") then
                    pPos = it.Position
                end
                if pPos then
                    local sp, onS = Cam:WorldToViewportPoint(pPos + Vector3.new(0, 2.5, 0))
                    if onS and sp.Z > 0 and sp.Z < 240 then
                        iIdx = iIdx + 1
                        local lbl = itemPool[iIdx]
                        local nice = string.find(it.Name, "ItemBox", 1, true) and "ITEM BOX"
                            or (string.find(it.Name, "Barricade", 1, true) and "BARRICADE" or it.Name)
                        local dist = hrp and math.floor((pPos - hrp.Position).Magnitude) or 0
                        lbl.Position = Vector2.new(sp.X, sp.Y)
                        lbl.Text = string.format("[%s %dm]", nice, dist)
                        lbl.Color = (nice == "ITEM BOX") and Color3.fromRGB(255, 210, 95) or Color3.fromRGB(255, 130, 160)
                        lbl.Visible = true
                    end
                end
            end
        end
    end
    for i = iIdx + 1, #itemPool do itemPool[i].Visible = false end
end))

-- ====================================================================
-- BACKGROUND TEAM/GK CACHE + PROTECTION LOOPS (Child Thread!)
-- ====================================================================
task.spawn(function()
    while Alive do
        -- Refresh team & GK cache in isolated child thread so RenderStepped never drops Identity 8!
        local ch = LP.Character
        if ch and ActorTeams and type(ActorTeams.GetCharacterTeamName) == "function" then
            local okT, t = pcall(ActorTeams.GetCharacterTeamName, ch)
            cachedMyTeam = (okT and (t == "Team1" or t == "Team2")) and t or nil
        else
            cachedMyTeam = nil
        end
        if GKRole and type(GKRole.IsGoalkeeper) == "function" then
            local okG, g = pcall(GKRole.IsGoalkeeper)
            cachedIsGK = (okG and g == true)
        end
        local newTeams = {}
        local chars = WS:FindFirstChild("Characters")
        if chars and ActorTeams and type(ActorTeams.GetCharacterTeamName) == "function" then
            for _, grp in ipairs(chars:GetChildren()) do
                for _, tch in ipairs(grp:GetChildren()) do
                    if tch:IsA("Model") then
                        local okC, ct = pcall(ActorTeams.GetCharacterTeamName, tch)
                        if okC and (ct == "Team1" or ct == "Team2") then
                            newTeams[tch] = ct
                        end
                    end
                end
            end
        end
        cachedCharTeams = newTeams
        task.wait(0.35)
    end
end)

task.spawn(function()
    while Alive do
        if CFG.UnlimitedStamina then
            applyStaminaMod(true)
        end
        if CFG.AntiRagdoll and MovementMod and type(MovementMod.SuppressServerRagdoll) == "function" then
            pcall(MovementMod.SuppressServerRagdoll, "KoYoX_AntiRag", 3.0, nil)
        end
        if CFG.NoBarricadeCol then
            local misc = WS:FindFirstChild("Misc")
            local itemsF = misc and misc:FindFirstChild("Items")
            if itemsF then
                for _, it in ipairs(itemsF:GetChildren()) do
                    if string.find(string.lower(it.Name), "barricade", 1, true) then
                        for _, d in ipairs(it:GetDescendants()) do
                            if d:IsA("BasePart") then
                                if d.CanCollide then d.CanCollide = false end
                                if d.Transparency < 0.6 then d.Transparency = 0.65 end
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.85)
    end
end)

track(LP.Idled:Connect(function()
    if Alive and CFG.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- ====================================================================
-- CLEAN SHUTDOWN (Restores EVERY Native Constant & Destroys Drawings!)
-- ====================================================================
Win.OnDestroy(function()
    Alive = false
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    applyStaminaMod(false)
    applySpeedMod(false, 100)
    applyShotAssist(false, 100)
    applyGKDiveAssist(false)
    applyHitboxExpand(false, 100)
    if CFG.CustomFOV and CFG.CustomFOV >= 65 and WS.CurrentCamera then
        pcall(function() WS.CurrentCamera.FieldOfView = 70 end)
    end
    for _, d in ipairs(allDrawings) do pcall(function() d:Remove() end) end
    table.clear(allDrawings)
    if env and env.__KOYOX_IS_SHUTDOWN == Win.Destroy then
        env.__KOYOX_IS_SHUTDOWN = nil
    end
end)

Win:Show()
Win.Notify("Illegal Soccer v1.1", "[F] Auto Curve Shot • Auto-Dodge Slides/Kicks ON • [Q] Aim • [End] Stealth", T.Mint)
