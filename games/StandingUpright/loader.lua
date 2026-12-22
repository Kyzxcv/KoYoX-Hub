--====================================================================
--  KOYOX | STANDING UPRIGHT v4.8 (Kuromi Velvet Endgame Edition)
--  Build #36 | PlaceId: 134860264068285 | GameId: 10764521038
--  Full QA Verified Edition: 3.5s Dungeon Boss Rush + Instant Post-Clear Stop
--  Fixed FindFirstChildWhichIsA Recursive Prompts (Mara Voss / BulkShop / NPCs)
--  Dungeon & Slayer Boss ESP + AutoCollect/AutoRoll Dungeon Isolation
--  Official Per-Stand InputController Move Args + Smart Instant-Release Barrage
--  Zero Hidden AutoFarm Mutations + CharacterAdded 2.5s Respawn Protection
--  Hotkeys: [RightShift] Minimize Bubble | [End] Silent Stealth Hide
--====================================================================

local Players               = game:GetService("Players")
local RunService            = game:GetService("RunService")
local ReplicatedStorage     = game:GetService("ReplicatedStorage")
local CollectionService     = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local HttpService           = game:GetService("HttpService")
local UserInputService    = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser         = game:GetService("VirtualUser")
local Lighting            = game:GetService("Lighting")

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local WS  = workspace
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_SU_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_SU_SHUTDOWN, true)
    env.__KOYOX_SU_SHUTDOWN = nil
    task.wait(0.05)
end

-- Load Shared Kuromi Velvet UI Engine
local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn, err = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            else
                warn("[KoYoX StandingUpright] KoYoX_UI load error: " .. tostring(res))
            end
        else
            warn("[KoYoX StandingUpright] KoYoX_UI compile error: " .. tostring(err))
        end
    end
end
if not KoYoXUI then
    warn("[KoYoX StandingUpright] Missing KoYoX/KoYoX_UI.lua!")
    return
end

-- ====================================================================
-- Persistent Config (Auto-Save / Auto-Load JSON)
-- ====================================================================
local CFG_FILE = "KoYoX/standing_upright_cfg.json"
local CFG = {
    -- Farm, Multi-Zone Rotation & Mastery (AutoFarm starts OFF for safety)
    AutoFarm        = false,
    TargetMode      = "AUTO_ROTATE", -- AUTO_ROTATE | MULTI_ZONES | TIER_* | BOSSES | ALL | NAME:*
    SelectedZones   = { central = true, main_streets = true },
    ZoneHopDelay    = 1.2,
    PrioritizeBoss  = true,
    AutoSlayer      = false,
    PositionMode    = "CLUSTER", -- CLUSTER | BEHIND | ABOVE | BELOW
    VerticalTrack   = "ANCHOR_SMART", -- ANCHOR_SMART | ANCHOR_LOCK | TIGHT_FOLLOW
    AnchorDeadzone  = 10,
    MinClusterSize  = 2, -- Skip lone straggler mob if >= 2
    StealthPlayerGuard = false, -- Pause farm if real player comes within 60 studs
    BehindDist      = 5,
    VerticalDist    = 5,
    HeightOffset    = 0,
    AutoSummon      = true,
    AutoM1          = true,
    AutoSkills      = true,
    FullMasteryKeys = true, -- E,R,T,Y,F,H,V,G vs E,R,T,Y,F

    -- Low-HP Auto Retreat & Stealth Safe Wait Spot (NO sky flying!)
    AutoRetreat     = true,
    RetreatHP       = 35,
    ResumeHP        = 80,
    SafeSpotMode    = "STORAGE", -- STORAGE | TRAINING | CUSTOM | UNDERGROUND
    CustomSafeX     = 0,
    CustomSafeY     = 0,
    CustomSafeZ     = 0,
    HasCustomSafe   = false,

    -- Radar, ESP & Auto Collect
    MasterESP       = true,
    ItemESP         = true,
    AutoCollect     = false,
    RiftESP         = true,
    MobESP          = true,
    PlayerESP       = false,
    ChamsOutline    = true,
    CameraXRay      = true,
    FloorXRay       = false,
    BossAlerts      = true,
    MaxESPDist      = 1200,

    -- Auto Roll, Shop & Quick Storage
    AutoRoll        = false,
    ArrowType       = "Stand Arrow",
    RollMatchMode   = "ANY", -- ANY (Stand OR Trait) | BOTH (Stand AND Trait) | TRAIT_ONLY | STAND_ONLY
    SelectedTraits  = { Ascended = true, Legendary = true, Hacker = true, Invincible = true, ["Glass Cannon"] = true, Daemon = true },
    SelectedStands  = { DTW = true, StarPlatinumOVA = true, TWOVA = true, JotarosStarPlatinum = true, SCOVA = true },
    TargetTier      = "OFF",
    AutoBuyRoll     = false,
    AutoStoreRoll   = false,
    QuickSwapKeys   = true, -- Alt + 1..6 instant stand swap

    -- Raids, Dungeons & Slayer Boss Hunter
    RaidCombatMode     = false, -- Targets all non-player non-dummy mobs (auto-ON when InDungeon!)
    AutoDungeonLoop    = false, -- Full loop: Enter Dungeon (Auto Talk+Done) -> Clear All Waves -> Repeat!
    DungeonBossRush    = true,  -- Rush Dungeon Boss FIRST immediately on entry for fastest clear!
    SelectedDungeons   = { npc_wansleykoru = true },
    AutoSlayerBossFarm = false, -- Full loop: Summon at Mara Voss -> Travel to District -> Kill Boss -> Repeat!
    SelectedSlayers    = { backstreets = true, jungle = true, central = true, main_streets = true },
    TowerDifficulty    = "Hard",
    SelectedDungeon    = "npc_wansleykoru",
    SlayerDistrict     = "backstreets",

    -- Instincts Auto Roll
    AutoRollInstinct        = false,
    InstinctStopRarity      = "DMG_HIGH", -- DMG_HIGH | CUSTOM_CHIPS | MYTHICAL | LEGENDARY | RARE | ANY_NEW
    SelectedInstinctTargets = { Mythical = true, Legendary = true, Feint = true, Volley = true, Pursuit = true, Reprisal = true },

    -- QoL & Performance
    AntiAFK         = true,
    NoBlurShake     = false,
    FPSBoostMode    = "OFF", -- OFF | BALANCED | ULTRA
}

local SAVE_KEYS = {
    "TargetMode", "SelectedZones", "ZoneHopDelay", "PrioritizeBoss", "AutoSlayer",
    "PositionMode", "VerticalTrack", "AnchorDeadzone", "MinClusterSize", "StealthPlayerGuard", "BehindDist", "VerticalDist", "HeightOffset",
    "AutoSummon", "AutoM1", "AutoSkills", "FullMasteryKeys", "AutoRetreat", "RetreatHP", "ResumeHP",
    "SafeSpotMode", "CustomSafeX", "CustomSafeY", "CustomSafeZ", "HasCustomSafe",
    "MasterESP", "ItemESP", "AutoCollect", "RiftESP", "MobESP", "PlayerESP",
    "ChamsOutline", "CameraXRay", "FloorXRay", "BossAlerts", "MaxESPDist",
    "ArrowType", "RollMatchMode", "SelectedTraits", "SelectedStands", "TargetTier", "AutoBuyRoll", "AutoStoreRoll", "QuickSwapKeys",
    "DungeonBossRush", "SelectedDungeons", "SelectedSlayers", "TowerDifficulty", "SelectedDungeon", "SlayerDistrict", "InstinctStopRarity", "SelectedInstinctTargets",
    "AntiAFK", "NoBlurShake", "FPSBoostMode",
}

local function loadConfig()
    if not (isfile and readfile and isfile(CFG_FILE)) then return end
    local okR, raw = pcall(readfile, CFG_FILE)
    if not okR or type(raw) ~= "string" or raw == "" then return end
    local okD, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
    if okD and type(tbl) == "table" then
        for _, k in ipairs(SAVE_KEYS) do
            if tbl[k] ~= nil and type(tbl[k]) == type(CFG[k]) then
                CFG[k] = tbl[k]
            end
        end
        if CFG.TargetMode == "AUTO_LEVEL" then
            CFG.TargetMode = "AUTO_ROTATE"
        end
    end
end

local function saveConfig()
    if not writefile then return end
    if makefolder and (not isfolder or not isfolder("KoYoX")) then
        pcall(makefolder, "KoYoX")
    end
    local out = {}
    for _, k in ipairs(SAVE_KEYS) do out[k] = CFG[k] end
    local okE, encoded = pcall(HttpService.JSONEncode, HttpService, out)
    if okE and type(encoded) == "string" then
        pcall(writefile, CFG_FILE, encoded)
    end
end

loadConfig()

local Alive = true
local Conns = {}
local function track(c)
    if c then table.insert(Conns, c) end
    return c
end

local isRetreating        = false
local isBusyTask          = false -- true while collecting ground item or buying at shop
local respawnProtectUntil = 0
local Win, T, raidCombatToggle

-- ====================================================================
-- Helpers: Character, Data, Input, Teleport, Shop, Ground Items
-- ====================================================================
local function getChar()
    local ch = LP.Character
    if not ch then return nil, nil, nil end
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    local hum = ch:FindFirstChildOfClass("Humanoid")
    return ch, hrp, hum
end

local function readDataVal(name, fallback)
    local d = LP:FindFirstChild("Data")
    local v = d and d:FindFirstChild(name)
    if v and v:IsA("ValueBase") then return v.Value end
    return fallback
end

-- Official 8 Leveling Zones (Lv. 1 -> Lv. 1000) from AreaProgressionConfig & QoLConfig
local ZONES = {
    { id = "main_streets", travelId = "area_main_streets", name = "Main Streets",  short = "Lv.1 Streets",    minLv = 1,   maxLv = 24,   fallback = Vector3.new(-640, 69, -440) },
    { id = "central",      travelId = "area_central",      name = "Central Dist",  short = "Lv.25 Central",   minLv = 25,  maxLv = 99,   fallback = Vector3.new(-410, 69, -760) },
    { id = "jungle",       travelId = "area_jungle",       name = "Jungle",        short = "Lv.100 Jungle",   minLv = 100, maxLv = 199,  fallback = Vector3.new(259, 96, -1013) },
    { id = "backstreets",  travelId = "area_backstreets",  name = "Backstreets",   short = "Lv.200 Backst",   minLv = 200, maxLv = 349,  fallback = Vector3.new(-939, 74, -1452) },
    { id = "sewers",       travelId = "area_sewers",       name = "Sewers",        short = "Lv.350 Sewers",   minLv = 350, maxLv = 499,  fallback = Vector3.new(-5494, -412, -3335) },
    { id = "caves",        travelId = "area_caves",        name = "Caverns",       short = "Lv.500 Caverns",  minLv = 500, maxLv = 649,  fallback = Vector3.new(-5111, -425, -3612) },
    { id = "dimension",    travelId = "area_dimension",    name = "D4C Dimension", short = "Lv.650 Dimen",    minLv = 650, maxLv = 799,  fallback = Vector3.new(-3461, -411, -3970) },
    { id = "ova",          travelId = "area_ova",          name = "OVA District",  short = "Lv.800 OVA",      minLv = 800, maxLv = 1000, fallback = Vector3.new(-900, 70, -1145) },
}

local ZONE_BY_ID = {}
for _, z in ipairs(ZONES) do ZONE_BY_ID[z.id] = z end

-- Official 5 Main-Map Dungeons (from QoLConfig + Workspace.Map.NPCs.<Npc>.Done RemoteEvent)
local DUNGEONS = {
    { id = "npc_trevle0ck",   npc = "trevle0ck",   name = "Lv.15 trevle0ck",   short = "Lv.15 trevle",  minLv = 15,  pos = Vector3.new(-939, 72, -1452) },
    { id = "npc_santx",       npc = "Santx",       name = "Lv.40 Santx",       short = "Lv.40 Santx",   minLv = 40,  pos = Vector3.new(-251, 68, -873) },
    { id = "npc_pzaod11",     npc = "Pzaod11",     name = "Lv.80 Pzaod11",     short = "Lv.80 Pzaod",   minLv = 80,  pos = Vector3.new(-569, 68, -330) },
    { id = "npc_wansleykoru", npc = "Wansleykoru", name = "Lv.100 Wansley",    short = "Lv.100 Wansly", minLv = 100, pos = Vector3.new(259, 94, -1013) },
    { id = "npc_visionxiy",   npc = "VisionXIY",   name = "Lv.200 VisionXIY",  short = "Lv.200 Vision", minLv = 200, pos = Vector3.new(-11076, -2, -13272) },
}
local DUNGEON_BY_ID = {}
for _, dg in ipairs(DUNGEONS) do DUNGEON_BY_ID[dg.id] = dg end

-- Load official StandMasteryConfig & InstinctCatalog if available
local MasteryMod = nil
local InstinctCatalog = nil
do
    local mf = ReplicatedStorage:FindFirstChild("Modules")
    local sm = mf and mf:FindFirstChild("StandMasteryConfig")
    if sm then
        local ok, res = pcall(require, sm)
        if ok and type(res) == "table" then MasteryMod = res end
    end
    local ic = mf and mf:FindFirstChild("InstinctCatalog")
    if ic then
        local ok, res = pcall(require, ic)
        if ok and type(res) == "table" then InstinctCatalog = res end
    end
end

local INSTINCT_RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Slayer = 4, Legendary = 5, Mythical = 6 }
local INSTINCT_RARITY_COL = {
    Mythical  = Color3.fromRGB(255, 130, 210),
    Legendary = Color3.fromRGB(255, 215, 110),
    Slayer    = Color3.fromRGB(255, 145, 145),
    Rare      = Color3.fromRGB(140, 215, 255),
    Uncommon  = Color3.fromRGB(145, 238, 195),
    Common    = Color3.fromRGB(195, 195, 215),
}

local INSTINCT_DMG_EFFECT_SCORE = {
    Feint    = 100, -- +20% extra damage from behind (Max +10)
    Volley   = 95,  -- Next 4 hits deal +6% extra damage (Max +8) - best for Barrage/Farm!
    Pursuit  = 85,  -- Next hit deals +10% extra damage (Max +6)
    Reprisal = 75,  -- Store 20% dmg taken -> next hit (Max +8)
}
local INSTINCT_TRIG_UPTIME = {
    Chain    = 40, -- Hit 3 times in 3s (procs nonstop!)
    Close    = 35, -- Hit within 9 studs (procs nonstop!)
    Flank    = 30, -- Hit from behind (great with Behind/Cluster!)
    Finish   = 20, -- Hit enemy below 35% HP
    Opener   = 18, -- First hit after 5s
    Riposte  = 10, -- Hit within 3s of taking a hit
    Trade    = 8,
    Pressure = 6,
    Cornered = 5,
    Wounded  = 4,
    Ambush   = 3,
    Distant  = 2,
}

local function getInstinctMeta(id)
    local byId = InstinctCatalog and InstinctCatalog.ById
    local entry = byId and byId[tostring(id or "")]
    if type(entry) == "table" then
        return tostring(entry.Name or entry.Title or id), tostring(entry.Rarity or "Common"), tostring(entry.Effect or ""), tostring(entry.Trigger or "")
    end
    local tr, ef = string.match(tostring(id or ""), "^([^_]+)_([^_]+)$")
    return tostring(id or "None"), "Common", tostring(ef or ""), tostring(tr or "")
end

local function scoreDamageInstinct(id, effOverride, trigOverride)
    local nm, rar, eff, trig = getInstinctMeta(id)
    eff = (effOverride and effOverride ~= "") and effOverride or eff
    trig = (trigOverride and trigOverride ~= "") and trigOverride or trig
    local dmgScore = INSTINCT_DMG_EFFECT_SCORE[eff] or 0
    if dmgScore <= 0 then
        return 0, nm, rar, eff, trig
    end
    local trigScore = INSTINCT_TRIG_UPTIME[trig] or 5
    local rarBonus  = (INSTINCT_RARITY_RANK[rar] or 1) * 4
    return (dmgScore + trigScore + rarBonus), nm, rar, eff, trig
end

local function invokeInstincts(action, rev, guid, a2, a3)
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local rf = gen and gen:FindFirstChild("Instincts")
    if not (rf and rf:IsA("RemoteFunction")) then
        return false, "Instincts remote unavailable", nil
    end
    local ok, srvOk, msg, st
    if action == "Read" then
        ok, srvOk, msg, st = pcall(function() return rf:InvokeServer("Read") end)
    else
        ok, srvOk, msg, st = pcall(function() return rf:InvokeServer(action, rev, guid, a2, a3) end)
    end
    if not ok then return false, tostring(srvOk), nil end
    if type(srvOk) == "table" then return true, "", srvOk end
    return (srvOk == true), tostring(msg or ""), (type(st) == "table" and st or nil)
end

local safeTP, triggerPrompt, travelToDest
local SLAYER_BROKER_POS   = Vector3.new(-567, 68, -406) -- Mara Voss (Slayer Broker)
local GAMEMODE_NPC_POS    = Vector3.new(-562, 68, -475) -- Gamemodes Teleporter

-- Live Raid / Dungeon / Gamemode / Slayer Server Event State (grouped in table to save Luau local slots!)
local RSTATE = {
    arriving          = false,
    arriveExpire      = 0,
    objective         = "",
    diff              = "",
    lastReward        = "",
    clears            = 0,
    clearedAt         = 0,
    launchState       = nil,
    lastNotice        = nil,
    slayerList        = nil,
    slayerEncounterId = nil,
    slayerError       = "",
    npcPromptPayload  = nil,
    npcPromptAt       = 0,
}

do
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    if gen then
        local da = gen:FindFirstChild("DungeonArrival")
        if da and da:IsA("RemoteEvent") then
            track(da.OnClientEvent:Connect(function(phase)
                if phase == "Prepare" or phase == "Arrive" then
                    RSTATE.arriving = true
                    RSTATE.arriveExpire = os.clock() + 10
                elseif phase == "Finish" then
                    RSTATE.arriving = false
                end
            end))
        end
        local ds = gen:FindFirstChild("DungeonStart")
        if ds and ds:IsA("RemoteEvent") then
            track(ds.OnClientEvent:Connect(function(obj, diff)
                -- NOTE: Do NOT clear RSTATE.arriving here! Wait for DungeonArrival("Finish")!
                RSTATE.objective = tostring(obj or "")
                RSTATE.diff = tostring(diff or "")
            end))
        end
        local dc = gen:FindFirstChild("DungeonClear")
        if dc and dc:IsA("RemoteEvent") then
            track(dc.OnClientEvent:Connect(function(rewardTxt)
                RSTATE.clears = RSTATE.clears + 1
                RSTATE.lastReward = tostring(rewardTxt or "Cleared!")
                RSTATE.clearedAt = os.clock()
                RSTATE.objective = ""
                if not CFG.AutoDungeonLoop and CFG.RaidCombatMode then
                    CFG.RaidCombatMode = false
                    if raidCombatToggle and raidCombatToggle.Set then pcall(raidCombatToggle.Set, false) end
                end
                if Alive and Win and T and not Win.IsStealthHidden() then
                    Win.Notify("DUNGEON CLEARED!", RSTATE.lastReward, T.Mint)
                end
            end))
        end
        local np = gen:FindFirstChild("NpcPrompt")
        if np and np:IsA("RemoteEvent") then
            track(np.OnClientEvent:Connect(function(payload)
                RSTATE.npcPromptPayload = payload
                RSTATE.npcPromptAt = os.clock()
            end))
        end
        local sc = gen:FindFirstChild("SlayerContracts")
        if sc and sc:IsA("RemoteEvent") then
            track(sc.OnClientEvent:Connect(function(kind, a2)
                if kind == "Open" and type(a2) == "table" then
                    RSTATE.slayerList = a2
                elseif kind == "Track" then
                    RSTATE.slayerEncounterId = a2
                    RSTATE.slayerError = ""
                elseif kind == "Clear" then
                    if RSTATE.slayerEncounterId == a2 or a2 == nil then
                        RSTATE.slayerEncounterId = nil
                    end
                elseif kind == "Error" then
                    RSTATE.slayerError = tostring(a2 or "Slayer summon failed")
                end
            end))
        end
    end

    local gm = ReplicatedStorage:FindFirstChild("GamemodeHub")
    local upd = gm and gm:FindFirstChild("Update")
    if upd and upd:IsA("RemoteEvent") then
        track(upd.OnClientEvent:Connect(function(kind, data)
            if type(data) ~= "table" then return end
            if kind == "State" then
                RSTATE.launchState = data.Launch or nil
            elseif kind == "Notice" then
                RSTATE.lastNotice = { msg = tostring(data.Message or ""), ok = (data.Success == true), at = os.clock() }
            end
        end))
    end
end

local function closeDialogCleanly()
    local pg = LP:FindFirstChild("PlayerGui")
    if pg then
        for _, g in ipairs(pg:GetChildren()) do
            if g.Name == "Dialog" and g:IsA("ScreenGui") then
                pcall(function() g:Destroy() end)
            end
        end
    end
    local meta = LP:FindFirstChild("Metadata")
    local inDlg = meta and meta:FindFirstChild("InDialogue")
    if inDlg and inDlg:IsA("BoolValue") then
        pcall(function() inDlg.Value = false end)
    end
    pcall(function() ProximityPromptService.Enabled = true end)
end

-- REAL End-to-End Dungeon Entry: Travel to NPC -> Talk Prompt -> Fire NPC.Done:FireServer() -> Cleanly Close Dialog!
local function enterDungeon(dungId, autoEnableCombat)
    local dg = DUNGEON_BY_ID[tostring(dungId or "")]
    if not dg then return false, "Unknown dungeon: " .. tostring(dungId) end

    local myLv = tonumber(readDataVal("Level", 1)) or 1
    if myLv < dg.minLv then
        return false, string.format("Need Lv.%d for %s (you are Lv.%d)", dg.minLv, dg.name, myLv)
    end

    local ch, hrp = getChar()
    if not hrp then return false, "Character missing" end
    if ch and ch:GetAttribute("InDungeon") == true then
        return true, "Already inside a Dungeon!"
    end

    isBusyTask = true
    RSTATE.npcPromptPayload = nil
    local reqStart = os.clock()

    -- Step 1: Travel right to the Dungeon NPC (official QoLRequest Travel + fallback TP)
    if (hrp.Position - dg.pos).Magnitude > 22 then
        travelToDest(dg.id, dg.pos + Vector3.new(0, 1.5, 4))
    end

    -- Wait for NPC + Talk ProximityPrompt + Done RemoteEvent to stream in
    local targetNpc, talkPrompt, doneRemote = nil, nil, nil
    local deadline = os.clock() + 3.0
    while os.clock() < deadline and Alive do
        local npcs = WS:FindFirstChild("Map") and WS.Map:FindFirstChild("NPCs")
        targetNpc = npcs and npcs:FindFirstChild(dg.npc)
        if targetNpc then
            talkPrompt = targetNpc:FindFirstChild("Talk", true) or targetNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
            doneRemote = targetNpc:FindFirstChild("Done")
            if talkPrompt and doneRemote then break end
        end
        task.wait(0.15)
    end

    if not targetNpc or not (doneRemote and doneRemote:IsA("RemoteEvent")) then
        isBusyTask = false
        return false, dg.npc .. " NPC or Done remote not streamed in"
    end

    -- Stand directly in front of the NPC so server proximity check always passes
    local nPart = targetNpc:FindFirstChild("HumanoidRootPart") or targetNpc:FindFirstChildWhichIsA("BasePart", true)
    if nPart then
        safeTP(CFrame.new(nPart.Position + Vector3.new(0, 1.5, 3.5)))
        task.wait(0.18)
    end

    -- Step 2: Trigger Talk prompt so server validates NPC conversation session
    if talkPrompt then
        triggerPrompt(talkPrompt)
    end

    -- Wait briefly for NpcPrompt (to catch server "Failed" / cooldown messages & exact remote)
    local pWait = os.clock() + 0.75
    while os.clock() < pWait and Alive do
        if RSTATE.npcPromptAt >= reqStart then break end
        task.wait(0.06)
    end

    local actionRemote = doneRemote
    if RSTATE.npcPromptAt >= reqStart and type(RSTATE.npcPromptPayload) == "table" then
        if RSTATE.npcPromptPayload[2] == "Failed" then
            closeDialogCleanly()
            isBusyTask = false
            return false, dg.npc .. ": Not ready / on cooldown or missing requirement"
        elseif typeof(RSTATE.npcPromptPayload[2]) == "Instance" and RSTATE.npcPromptPayload[2]:IsA("RemoteEvent") then
            actionRemote = RSTATE.npcPromptPayload[2]
        end
    end

    -- Step 3: Fire Choice 1 (Accept & Enter Dungeon) directly via NPC.Done:FireServer()!
    local okF, errF = pcall(function()
        actionRemote:FireServer()
    end)
    task.wait(0.15)
    closeDialogCleanly()

    if not okF then
        isBusyTask = false
        return false, "Failed firing Dungeon Done remote: " .. tostring(errF)
    end

    -- Step 4: Wait for FULL Dungeon entry + DungeonArrival Finish (up to 7s) so combat NEVER starts early!
    local entered = false
    local entWait = os.clock() + 4.5
    while os.clock() < entWait and Alive do
        local curCh = LP.Character
        if RSTATE.arriving or (curCh and curCh:GetAttribute("InDungeon") == true) or RSTATE.objective ~= "" then
            entered = true
            break
        end
        task.wait(0.10)
    end

    if entered then
        -- Wait until DungeonArrival("Finish") completes and HRP is unanchored inside the Dungeon room!
        local finWait = os.clock() + 6.0
        while os.clock() < finWait and Alive do
            closeDialogCleanly()
            local curCh, curHrp = getChar()
            local inD = curCh and (curCh:GetAttribute("InDungeon") == true or (curCh:GetAttribute("DungeonRunId") ~= nil and tostring(curCh:GetAttribute("DungeonRunId")) ~= ""))
            if inD and not RSTATE.arriving and curHrp and not curHrp.Anchored then
                break
            end
            task.wait(0.10)
        end
        closeDialogCleanly()
        task.wait(0.35) -- Let dungeon mobs & StandMoveService finish binding in the room
    end

    isBusyTask = false
    if entered then
        if autoEnableCombat ~= false then
            -- Enable RaidCombatMode ONLY & sync toggle (NEVER touch Main-Map CFG.AutoFarm!)
            CFG.RaidCombatMode = true
            if raidCombatToggle and raidCombatToggle.Set then pcall(raidCombatToggle.Set, true) end
        end
        return true, "Entered " .. dg.name .. " Dungeon! Auto-clearing dungeon mobs..."
    end
    return false, "Triggered " .. dg.npc .. " (check Dungeon cooldown / party / combat tag)"
end

local function matchSlayerContractId(districtId)
    local want = string.lower(tostring(districtId or ""))
    if type(RSTATE.slayerList) == "table" then
        for _, c in ipairs(RSTATE.slayerList) do
            if type(c) == "table" then
                local cid = string.lower(tostring(c.Id or ""))
                local carea = string.lower(tostring(c.Area or ""))
                if cid == want then return tostring(c.Id) end
                local z = ZONE_BY_ID[districtId]
                if z and (string.find(carea, string.lower(z.name), 1, true) or string.find(cid, want, 1, true)) then
                    return tostring(c.Id)
                end
            end
        end
    end
    return tostring(districtId)
end

local function summonSlayerBoss(districtId, returnAfter)
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local sl = gen and gen:FindFirstChild("SlayerContracts")
    if not (sl and sl:IsA("RemoteEvent")) then
        return false, "SlayerContracts remote unavailable"
    end
    local _, hrp = getChar()
    if not hrp then return false, "Character missing" end

    local prevCF = hrp.CFrame
    isBusyTask = true
    RSTATE.slayerError = ""

    -- Step 1: Warp right next to Mara Voss (Slayer Broker) so server accepts prompt & summon!
    local npcs = WS:FindFirstChild("Map") and WS.Map:FindFirstChild("NPCs")
    local broker = npcs and npcs:FindFirstChild("Slayer Broker")
    local bPart = broker and (broker:FindFirstChild("HumanoidRootPart") or broker:FindFirstChildWhichIsA("BasePart", true))
    local destPos = (bPart and bPart.Position) or SLAYER_BROKER_POS
    if (hrp.Position - destPos).Magnitude > 10 then
        safeTP(CFrame.new(destPos + Vector3.new(0, 1.5, 4)))
    end

    local pp = nil
    local deadline = os.clock() + 2.5
    while os.clock() < deadline and Alive do
        npcs = WS:FindFirstChild("Map") and WS.Map:FindFirstChild("NPCs")
        broker = npcs and npcs:FindFirstChild("Slayer Broker")
        pp = broker and broker:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pp then break end
        task.wait(0.15)
    end

    if not pp then
        if returnAfter ~= false then safeTP(prevCF) end
        isBusyTask = false
        return false, "Mara Voss (Slayer Broker) prompt not found"
    end

    -- Step 2: Open Mara Voss's Slayer Contracts session via ProximityPrompt
    bPart = broker and (broker:FindFirstChild("HumanoidRootPart") or broker:FindFirstChildWhichIsA("BasePart", true))
    if bPart then
        safeTP(CFrame.new(bPart.Position + Vector3.new(0, 1.5, 3.5)))
        task.wait(0.15)
    end
    triggerPrompt(pp)

    -- Wait for SlayerGui / Open payload (up to 1.2s)
    local pg = LP:FindFirstChild("PlayerGui")
    local sg = pg and pg:FindFirstChild("SlayerGui")
    local oWait = os.clock() + 1.2
    while os.clock() < oWait and Alive do
        if (sg and sg.Enabled) or type(RSTATE.slayerList) == "table" then break end
        task.wait(0.08)
    end
    task.wait(0.12)

    -- Step 3: Fire Summon with exact contract ID!
    local exactId = matchSlayerContractId(districtId)
    local prevEnc = RSTATE.slayerEncounterId
    local ok, err = pcall(function()
        sl:FireServer("Summon", exactId)
    end)

    -- Wait up to 1.2s for Track or Error from server
    local rWait = os.clock() + 1.2
    while os.clock() < rWait and Alive do
        if RSTATE.slayerEncounterId ~= nil and RSTATE.slayerEncounterId ~= prevEnc then break end
        if RSTATE.slayerError ~= "" then break end
        task.wait(0.08)
    end

    -- Cleanly close SlayerGui
    if sg and sg:IsA("ScreenGui") then pcall(function() sg.Enabled = false end) end

    if returnAfter ~= false then
        safeTP(prevCF)
    end
    isBusyTask = false

    if not ok then return false, tostring(err) end
    if RSTATE.slayerError ~= "" then return false, RSTATE.slayerError end
    return true, "Summoned Slayer Boss (" .. exactId .. ")!"
end

local function abandonSlayerContract()
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local sl = gen and gen:FindFirstChild("SlayerContracts")
    if sl and sl:IsA("RemoteEvent") then
        pcall(function() sl:FireServer("Abandon") end)
        RSTATE.slayerEncounterId = nil
        return true
    end
    return false
end

local function launchGamemode(modeId, difficulty)
    local gm = ReplicatedStorage:FindFirstChild("GamemodeHub")
    local act = gm and gm:FindFirstChild("Action")
    local getSt = gm and gm:FindFirstChild("GetState")
    if not (act and act:IsA("RemoteEvent")) then
        return false, "GamemodeHub remote unavailable"
    end

    local payload = { Mode = tostring(modeId) }
    if difficulty and difficulty ~= "" then payload.Difficulty = tostring(difficulty) end

    local startAt = os.clock()
    local ok, err = pcall(function() act:FireServer("Start", payload) end)
    if not ok then return false, tostring(err) end

    -- Wait up to 1.2s for server State or Notice (NEVER hide GamemodeBrowser.Enabled so QueueBar stays visible!)
    local waitEnd = os.clock() + 1.2
    while os.clock() < waitEnd and Alive do
        if RSTATE.lastNotice and RSTATE.lastNotice.at >= startAt then break end
        if type(RSTATE.launchState) == "table" then break end
        task.wait(0.08)
    end

    -- Verify live launch state via GetState if needed
    if type(RSTATE.launchState) ~= "table" and getSt and getSt:IsA("RemoteFunction") then
        local okG, res = pcall(function() return getSt:InvokeServer() end)
        if okG and type(res) == "table" and type(res.Launch) == "table" then
            RSTATE.launchState = res.Launch
        end
    end

    if RSTATE.lastNotice and RSTATE.lastNotice.at >= startAt and not RSTATE.lastNotice.ok and RSTATE.lastNotice.msg ~= "" then
        return false, RSTATE.lastNotice.msg
    end
    if type(RSTATE.launchState) == "table" then
        return true, string.format("Starting %s%s (%s)!", tostring(modeId), difficulty and (" " .. difficulty) or "", tostring(RSTATE.launchState.Stage or "Countdown"))
    end
    return true, "Requested " .. tostring(modeId) .. (difficulty and (" (" .. tostring(difficulty) .. ")") or "") .. " launch!"
end

local function visitGamemodeLobby()
    local gm = ReplicatedStorage:FindFirstChild("GamemodeHub")
    local act = gm and gm:FindFirstChild("Action")
    if act and act:IsA("RemoteEvent") then
        pcall(function() act:FireServer("VisitLobby", nil) end)
        return true, "Teleporting to Gamemodes Lobby..."
    end
    return false, "GamemodeHub remote unavailable"
end

local function cancelGamemode()
    local gm = ReplicatedStorage:FindFirstChild("GamemodeHub")
    local act = gm and gm:FindFirstChild("Action")
    if act and act:IsA("RemoteEvent") then
        pcall(function() act:FireServer("Cancel", nil) end)
        pcall(function() act:FireServer("Leave", nil) end)
        RSTATE.launchState = nil
        return true
    end
    return false
end

local lastMasteryRaw, cachedMasteryStand, cachedMasteryXP, cachedMasteryRank = nil, nil, 0, 0
local function readMasteryInfo(standName)
    local raw = readDataVal("StandMastery", "")
    local stStr = tostring(standName or "")
    if raw == lastMasteryRaw and stStr == cachedMasteryStand then
        return cachedMasteryXP, cachedMasteryRank
    end
    lastMasteryRaw = raw
    cachedMasteryStand = stStr
    cachedMasteryXP = 0
    cachedMasteryRank = 0
    if type(raw) ~= "string" or raw == "" then return 0, 0 end
    local ok, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
    if ok and type(tbl) == "table" and type(tbl.Stands) == "table" then
        local st = tbl.Stands[stStr]
        if type(st) == "table" then
            cachedMasteryXP = tonumber(st.XP) or 0
            if MasteryMod and type(MasteryMod.LevelFromXP) == "function" then
                local okR, rk = pcall(MasteryMod.LevelFromXP, cachedMasteryXP)
                if okR and type(rk) == "number" then cachedMasteryRank = rk end
            end
        end
    end
    return cachedMasteryXP, cachedMasteryRank
end

local function readInstinctFragments()
    local raw = readDataVal("StandInstincts", "")
    if type(raw) ~= "string" or raw == "" then return 0 end
    local m = string.match(raw, '"Fragments"%s*:%s*(%d+)')
    return tonumber(m) or 0
end

-- Official Server Travel via ReplicatedStorage.Events.General.QoLRequest("Travel", { Id = ... })
travelToDest = function(destId, fallbackVec)
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local qol = gen and gen:FindFirstChild("QoLRequest")
    if qol and qol:IsA("RemoteFunction") then
        local ok, res = pcall(function()
            return qol:InvokeServer("Travel", { Id = tostring(destId) })
        end)
        if ok and type(res) == "table" and res.ok == true then
            return true, tostring(res.message or ("Traveled to " .. tostring(destId)))
        end
    end
    if fallbackVec and safeTP(CFrame.new(fallbackVec)) then
        return true, "Warped to " .. tostring(destId)
    end
    return false, "Could not travel to " .. tostring(destId)
end

local function sellAllTrash()
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    if not gen then return false, "General events missing" end
    local fired = 0
    for _, nm in ipairs({ "SellKetchup", "SellGreenies", "SellStoneMasks", "SellCameras" }) do
        local r = gen:FindFirstChild(nm)
        if r and r:IsA("RemoteEvent") then
            pcall(function() r:FireServer() end)
            fired = fired + 1
        end
    end
    return fired > 0, "Sold trash items (" .. tostring(fired) .. " sell types checked)"
end

local lastStoriesRaw, cachedStoriesTbl = nil, nil
local function readContractSummary()
    local raw = readDataVal("CharacterStories", "")
    if raw ~= lastStoriesRaw then
        lastStoriesRaw = raw
        cachedStoriesTbl = nil
        if type(raw) == "string" and raw ~= "" then
            local ok, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
            if ok and type(tbl) == "table" then cachedStoriesTbl = tbl end
        end
    end
    local tbl = cachedStoriesTbl
    if type(tbl) ~= "table" then return "No active contract" end

    local parts = {}
    local mah = tbl.MainAreaHunts
    if type(mah) == "table" then
        local cid = tostring(mah.ContractId or "none")
        local pts = tonumber(mah.Points) or 0
        local req = tonumber(mah.Required) or 0
        if mah.Active == true and req > 0 then
            table.insert(parts, string.format("Hunt [%s]: %d/%d", cid, pts, req))
        else
            table.insert(parts, "Hunt: Idle (" .. cid .. ")")
        end
        if type(mah.PendingItems) == "table" then
            local pa = tonumber(mah.PendingItems["Stand Arrow"]) or 0
            local pr = tonumber(mah.PendingItems["Rokakaka"]) or 0
            if pa > 0 or pr > 0 then
                table.insert(parts, string.format("Pending: Arrow x%d, Roka x%d", pa, pr))
            end
        end
    end

    local sc = tbl.SlayerContracts
    if type(sc) == "table" and type(sc.Cooldowns) == "table" then
        local nowUnix = os.time()
        local cdTxt = nil
        for area, expT in pairs(sc.Cooldowns) do
            local rem = math.floor((tonumber(expT) or 0) - nowUnix)
            if rem > 0 then
                cdTxt = string.format("Slayer(%s): %ds", tostring(area), rem)
                break
            end
        end
        table.insert(parts, cdTxt or "Slayer Broker: READY")
    end

    return (#parts > 0) and table.concat(parts, "  |  ") or "Slayer Broker: READY"
end

local function tapKey(keyCode, holdSec)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(holdSec or 0.04)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function clickMouse()
    pcall(function()
        local cam = WS.CurrentCamera
        local cx = cam and math.floor(cam.ViewportSize.X * 0.5) or 500
        local cy = cam and math.floor(cam.ViewportSize.Y * 0.5) or 300
        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
        task.wait(0.03)
        VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
    end)
end

safeTP = function(cf)
    local _, hrp = getChar()
    if hrp and cf then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = cf
        return true
    end
    return false
end

triggerPrompt = function(pp)
    if not pp or not pp:IsA("ProximityPrompt") then return false end
    local fp = (env and env.fireproximityprompt) or fireproximityprompt
    if type(fp) == "function" then
        local ok = pcall(fp, pp)
        if ok then return true end
    end
    tapKey(pp.KeyboardKeyCode or Enum.KeyCode.E, math.max(0.08, (pp.HoldDuration or 0) + 0.06))
    return true
end

local function countBackpackItem(itemName)
    local n = 0
    local lo = string.lower(tostring(itemName or ""))
    local bp = LP:FindFirstChild("Backpack")
    local ch = LP.Character
    for _, container in ipairs({ bp, ch }) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and string.lower(t.Name) == lo then
                    local amt = t:FindFirstChild("Amount")
                    local val = (amt and amt:IsA("ValueBase")) and (tonumber(amt.Value) or 1) or 1
                    n = n + math.max(1, val)
                end
            end
        end
    end
    return n
end

local function findBackpackItem(keyword)
    local lo = string.lower(tostring(keyword or ""))
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and string.lower(t.Name) == lo then return t end
        end
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and string.find(string.lower(t.Name), lo, 1, true) then return t end
        end
    end
    local ch = LP.Character
    if ch then
        for _, t in ipairs(ch:GetChildren()) do
            if t:IsA("Tool") and (string.lower(t.Name) == lo or string.find(string.lower(t.Name), lo, 1, true)) then
                return t
            end
        end
    end
    return nil
end

local function clickGuiButton(guiName, btnName)
    local pg = LP:FindFirstChild("PlayerGui")
    local g = pg and pg:FindFirstChild(guiName)
    if not g or (g:IsA("ScreenGui") and not g.Enabled) then return false end
    for _, d in ipairs(g:GetDescendants()) do
        if d:IsA("TextButton") and d.Name == btnName and d.Visible then
            local fs = (env and env.firesignal) or firesignal
            if type(fs) == "function" then
                pcall(fs, d.MouseButton1Click)
                return true
            end
        end
    end
    return false
end

-- Event-driven Ground Item & Shop Prompt Cache (ZERO Workspace:GetDescendants() in loops!)
local trackedGroundPrompts = {}
local trackedShopPrompts   = {}

local function classifyPrompt(d)
    if not d or not d:IsA("ProximityPrompt") then return end
    local actLo = string.lower(tostring(d.ActionText or ""))
    if string.find(actLo, "buy", 1, true) then
        trackedShopPrompts[d] = true
    elseif string.find(actLo, "pick up", 1, true) then
        trackedGroundPrompts[d] = true
    end
end

-- Initial one-time lightweight scan (runs once in background so startup is instant)
task.spawn(function()
    for _, d in ipairs(WS:GetDescendants()) do
        if d:IsA("ProximityPrompt") then classifyPrompt(d) end
    end
end)
track(WS.DescendantAdded:Connect(function(d)
    if d:IsA("ProximityPrompt") then classifyPrompt(d) end
end))
track(WS.DescendantRemoving:Connect(function(d)
    trackedGroundPrompts[d] = nil
    trackedShopPrompts[d] = nil
end))

local function findGroundItems()
    local out = {}
    local seenObj = {}
    for pp in pairs(trackedGroundPrompts) do
        if pp and pp.Parent and pp.Enabled then
            local p = pp.Parent
            if p:IsA("BasePart") then
                local mdl = p.Parent
                local rootObj = (mdl and mdl ~= WS and not mdl:IsA("Folder")) and mdl or p
                if not seenObj[rootObj] then
                    seenObj[rootObj] = true
                    local nm = (mdl and mdl ~= WS and not mdl:IsA("Folder")) and mdl.Name or (pp.ObjectText ~= "" and pp.ObjectText or "Item")
                    table.insert(out, { obj = rootObj, part = p, name = nm, prompt = pp })
                end
            end
        else
            trackedGroundPrompts[pp] = nil
        end
    end
    for _, c in ipairs(WS:GetChildren()) do
        if c:IsA("Tool") and not seenObj[c] then
            local p = c:FindFirstChild("Handle") or c:FindFirstChildWhichIsA("BasePart")
            if p then
                seenObj[c] = true
                table.insert(out, { obj = c, part = p, name = c.Name, prompt = p:FindFirstChildOfClass("ProximityPrompt") })
            end
        end
    end
    return out
end

-- Uses cached Shop Prompts (O(20) instead of O(15,000)!)
local function findShopPrompt(actionMatch)
    local wantLo = string.lower(tostring(actionMatch or ""))
    for pp in pairs(trackedShopPrompts) do
        if pp and pp.Parent and pp.Enabled then
            local actLo = string.lower(tostring(pp.ActionText or ""))
            if string.find(actLo, wantLo, 1, true) then
                local p = pp.Parent
                if p:IsA("BasePart") then return pp, p end
            end
        else
            trackedShopPrompts[pp] = nil
        end
    end
    return nil, nil
end

local BULK_SHOP_POS = Vector3.new(-447, 68, -396)
local BULK_ITEMS = {
    ["Stand Arrow"]    = 1000,
    ["Rokakaka"]       = 1000,
    ["Ketchup"]        = 3500,
    ["Stone Mask"]     = 12000,
    ["Enhanced Arrow"] = 30000,
    ["Dio's Diary"]    = 150000,
    ["Requiem Arrow"]  = 5000000,
}

local function buyBulkItem(itemName, qty, unitPrice)
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    unitPrice = tonumber(unitPrice) or BULK_ITEMS[itemName] or 1000
    local totalCost = unitPrice * qty
    local cashBefore = tonumber(readDataVal("Cash", 0)) or 0
    if cashBefore < totalCost then
        return false, string.format("Need $%d Cash (have $%d)", totalCost, cashBefore)
    end

    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local bulk = gen and gen:FindFirstChild("BulkShop")
    if not (bulk and bulk:IsA("RemoteEvent")) then
        return false, "BulkShop remote not found"
    end

    local _, hrp = getChar()
    if not hrp then return false, "Character missing" end
    local prevCF = hrp.CFrame
    local pg = LP:FindFirstChild("PlayerGui")
    local bsg = pg and pg:FindFirstChild("BulkShopGui")

    isBusyTask = true

    -- Step 1: Ensure Bulkshop NPC is streamed in and stand right next to it
    local bsNpc = WS:FindFirstChild("Bulkshop")
    local bsPart = bsNpc and (bsNpc:FindFirstChild("HumanoidRootPart") or bsNpc:FindFirstChildWhichIsA("BasePart", true))
    local targetPos = (bsPart and bsPart.Position) or BULK_SHOP_POS
    if (hrp.Position - targetPos).Magnitude > 10 then
        safeTP(CFrame.new(targetPos + Vector3.new(0, 1.5, 4)))
    end

    -- Wait for BulkShopPrompt to stream in
    local pp = nil
    local deadline = os.clock() + 2.5
    while os.clock() < deadline and Alive do
        bsNpc = WS:FindFirstChild("Bulkshop")
        pp = bsNpc and bsNpc:FindFirstChild("BulkShopPrompt", true)
        if not pp and bsNpc then pp = bsNpc:FindFirstChildWhichIsA("ProximityPrompt", true) end
        if pp then break end
        task.wait(0.15)
    end

    if not pp then
        safeTP(prevCF)
        isBusyTask = false
        return false, "BulkShopPrompt not found"
    end

    -- Step 2: Open server-side BulkShop session via BulkShopPrompt
    bsPart = bsNpc and (bsNpc:FindFirstChild("HumanoidRootPart") or bsNpc:FindFirstChildWhichIsA("BasePart", true))
    if bsPart then
        safeTP(CFrame.new(bsPart.Position + Vector3.new(0, 1.5, 3.5)))
        task.wait(0.15)
    end
    triggerPrompt(pp)

    -- Wait for BulkShopGui to receive server "Open" (up to 1.5s)
    local openWait = os.clock() + 1.5
    while os.clock() < openWait and Alive do
        if bsg and bsg.Enabled then break end
        task.wait(0.08)
    end
    task.wait(0.12)

    -- Step 3: Execute exact BulkShop Trade while session is open!
    pcall(function()
        bulk:FireServer("Trade", "buy", itemName, qty, unitPrice)
    end)

    -- Wait up to 1.2s for server to deduct Cash
    local buyWait = os.clock() + 1.2
    local cashAfter = cashBefore
    while os.clock() < buyWait and Alive do
        cashAfter = tonumber(readDataVal("Cash", 0)) or cashBefore
        if cashAfter < cashBefore then break end
        task.wait(0.10)
    end

    -- Step 4: Cleanly close BulkShopGui and return to exact previous spot
    if bsg then pcall(function() bsg.Enabled = false end) end
    safeTP(prevCF)
    isBusyTask = false

    if cashAfter < cashBefore then
        return true, string.format("Bought %dx %s ($%d)", qty, itemName, cashBefore - cashAfter)
    end
    return false, "BulkShop trade failed (check Level/Stock)"
end

-- Quick Stand Storage Switcher (uses exact server StorageIdentity attribute!)
local function getUnlockedSlots()
    local u = tonumber(readDataVal("StandStorageUnlockedSlots", 6)) or 6
    return math.clamp(math.floor(u), 6, 36)
end

local function readSlotInfo(slotNum)
    local d = LP:FindFirstChild("Data")
    if not d then return "None", "None", nil end
    local stObj = d:FindFirstChild("Slot" .. tostring(slotNum) .. "Stand")
    local atObj = d:FindFirstChild("Slot" .. tostring(slotNum) .. "Attri")
    local st = (stObj and stObj:IsA("ValueBase")) and tostring(stObj.Value) or "None"
    local at = (atObj and atObj:IsA("ValueBase")) and tostring(atObj.Value) or "None"
    local idn = stObj and stObj:GetAttribute("StorageIdentity") or nil
    return st, at, idn
end

local function swapStandSlot(slotNum)
    local d = LP:FindFirstChild("Data")
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local gen = ev and ev:FindFirstChild("General")
    local sw = gen and gen:FindFirstChild("SwitchStand")
    if not (d and sw and sw:IsA("RemoteEvent")) then
        return false, "SwitchStand remote unavailable"
    end
    local curObj = d:FindFirstChild("Stand")
    local slotObj = d:FindFirstChild("Slot" .. tostring(slotNum) .. "Stand")
    if not curObj or not slotObj then
        return false, "Slot " .. tostring(slotNum) .. " not found"
    end
    local curId  = curObj:GetAttribute("StorageIdentity")
    local slotId = slotObj:GetAttribute("StorageIdentity")
    if not curId or not slotId then
        return false, "Missing StorageIdentity (open Stand Storage once if blank)"
    end
    local stName = tostring(slotObj.Value)
    local atName = readSlotInfo(slotNum)
    local ok, err = pcall(function()
        sw:FireServer("Slot" .. tostring(slotNum), { stored = slotId, equipped = curId })
    end)
    if not ok then return false, tostring(err) end
    return true, string.format("Swapped with Slot %d (%s)", slotNum, stName ~= "None" and stName or "Empty"), atName
end

local function findEmptySlot()
    local maxS = getUnlockedSlots()
    for i = 1, maxS do
        local st = readSlotInfo(i)
        if st == "None" or st == "" then return i end
    end
    return nil
end
-- ====================================================================
-- ====================================================================
-- Session Profit Metrics
local sessionStartTime  = os.clock()
local sessionStartLevel = tonumber(readDataVal("Level", 0)) or 0
local sessionStartCash  = tonumber(readDataVal("Cash", 0)) or 0
local sessionItemsGot   = 0
local sessionKills      = 0

local function resetSessionStats()
    sessionStartTime  = os.clock()
    sessionStartLevel = tonumber(readDataVal("Level", 0)) or 0
    sessionStartCash  = tonumber(readDataVal("Cash", 0)) or 0
    sessionItemsGot   = 0
    sessionKills      = 0
end

local function fmtElapsed(sec)
    local s = math.max(0, math.floor(sec))
    local m = math.floor(s / 60)
    local h = math.floor(m / 60)
    if h > 0 then return string.format("%dh %02dm", h, m % 60) end
    return string.format("%02dm %02ds", m, s % 60)
end

-- ====================================================================
-- Create Kuromi Velvet Main Window
-- ====================================================================
Win = KoYoXUI.CreateWindow({
    GuiName   = "KoYoX_StandingUpright_UI",
    Title     = "STAND UP",
    Subtitle  = "VELVET EDITION",
    Version   = "v4.8",
    Badge     = "ENDGAME",
    BubbleTag = "STAND",
    Width     = 956,
    Height    = 616,
    Splash    = true,
})
if env then env.__KOYOX_SU_SHUTDOWN = Win.Destroy end

T = Win.Theme
local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
local Bold, Medium = Enum.Font.GothamBold, Enum.Font.GothamMedium

local TabFarm     = Win:AddTab("Farm", "Multi-Zone PvE farming, Retreat Shield & Stealth Cluster")
local TabRaids    = Win:AddTab("Raids", "Tower Raid, 5-Tier Dungeons & Slayer Boss Fragment Farm")
local TabInstinct = Win:AddTab("Instincts", "Stand Passive Buffs: Smart Auto-Roll & 1-Click Equip")
local TabESP      = Win:AddTab("Radar & ESP", "Chams, X-Ray, Item/Rift/Boss ESP & Auto Collect [End]")
local TabRoll     = Win:AddTab("Auto Roll", "Visual Trait & Stand Multi-Selector + Bulk Shop")
local TabStore    = Win:AddTab("Storage", "1-Click Stand Switcher & Alt+1..6 Instant Swap Hotkeys")
local TabTP       = Win:AddTab("Teleports", "Official 8-Zone Fast Travel, FPS Booster & QoL")
local TabThemes   = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")

Win:AddNavSection("bolt", "Stand Up", {
    { icon = "bolt",    label = "Farm",        tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "shield",  label = "Raids",       tabIndex = 2, onClick = function() Win.SwitchTab(2) end },
    { icon = "star",    label = "Instincts",   tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
    { icon = "eye",     label = "Radar & ESP", tabIndex = 4, onClick = function() Win.SwitchTab(4) end },
    { icon = "sparkle", label = "Auto Roll",   tabIndex = 5, onClick = function() Win.SwitchTab(5) end },
    { icon = "layers",  label = "Storage",     tabIndex = 6, onClick = function() Win.SwitchTab(6) end },
    { icon = "pin",     label = "Teleports",   tabIndex = 7, onClick = function() Win.SwitchTab(7) end },
    { icon = "palette", label = "Themes",      tabIndex = 8, onClick = function() Win.SwitchTab(8) end },
})

Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(8) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(8) end)
Win.BottomButtons.AI.MouseButton1Click:Connect(function()
    for _, p in ipairs({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua" }) do
        if isfile and isfile(p) and loadfile then
            local fn = loadfile(p)
            if fn then task.spawn(function() pcall(fn) end); return end
        end
    end
end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Standing Upright v4.8", "QA Verified: 3.5s Dungeon Boss Rush + All 8 Tabs Ready!", T.Mint)
end)

-- ====================================================================
-- TAB 1: FARM, MASTERY, RETREAT SHIELD & SESSION PROFIT HUD
-- ====================================================================
local statsCard = TabFarm:Custom(84, true)
local statsTitleLbl = mkLabel(statsCard, "Loading Character Stats...", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local statsSubLbl = mkLabel(statsCard, "Stand: -- | Attri: -- | Mastery XP: 0 | SP: 0", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local profitLbl = mkLabel(statsCard, "Session: 00m 00s  |  +0 Lv  |  +$0  |  Kills: 0  |  Items: 0", 11, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

local contractCard = TabFarm:Custom(48, true)
local contractLbl = mkLabel(contractCard, "Contracts: Loading...", 11, T.Yellow, Bold, {
    Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local stateBadgeLbl = mkLabel(contractCard, "Status: Idle | Config Auto-Save: ON", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 24), Size = UDim2.new(1, -28, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function()
    statsTitleLbl.TextColor3 = T.Accent2
    profitLbl.TextColor3 = T.Mint
end)

local function buildMobOptions()
    local opts = {
        { value = "AUTO_ROTATE", label = "Auto Multi-Zone (Best 2 Zones For My Level - Zero Wait!)" },
        { value = "MULTI_ZONES", label = "Custom Multi-Zone Rotation (Use Selected Zone Chips)" },
        { value = "TIER_1",      label = "Lv. 1  | Main Streets Only" },
        { value = "TIER_25",     label = "Lv. 25 | Central District Only" },
        { value = "TIER_100",    label = "Lv. 100 | Jungle Outskirts Only" },
        { value = "TIER_200",    label = "Lv. 200 | Backstreets Only" },
        { value = "TIER_350",    label = "Lv. 350 | Sewers Only" },
        { value = "TIER_500",    label = "Lv. 500 | Caverns Only" },
        { value = "TIER_650",    label = "Lv. 650 | D4C Dimension Only" },
        { value = "TIER_800",    label = "Lv. 800 | OVA District (DIO / Jotaro OVA)" },
        { value = "BOSSES",      label = "Bosses Only" },
        { value = "ALL",         label = "Any Living Mob (Nearest)" },
    }
    local seen = {}
    local liv = WS:FindFirstChild("Living")
    if liv then
        for _, m in ipairs(liv:GetChildren()) do
            if not Players:GetPlayerFromCharacter(m) and m:GetAttribute("AreaHuntEnemy") then
                local dn = tostring(m:GetAttribute("AreaHuntDisplayName") or m.Name)
                local lv = tonumber(m:GetAttribute("EnemyLevel") or m:GetAttribute("AreaHuntLevel")) or 0
                if not seen[dn] then
                    seen[dn] = true
                    table.insert(opts, { value = "NAME:" .. dn, label = string.format("Lv.%d  %s", lv, dn) })
                end
            end
        end
    end
    return opts
end

TabFarm:Section("MULTI-ZONE ZERO-WAIT FARM  (LV.1 -> LV.1000)")
TabFarm:Toggle("Enable Auto PvE Mob Farm", false, function(v)
    CFG.AutoFarm = v
    isRetreating = false
    Win.Notify("Auto Farm", v and "Started Multi-Zone PvE Farm!" or "Stopped PvE Farm", v and T.Mint or T.Sub)
end)
local mobDrop = TabFarm:Dropdown("Farm Mode / Target", buildMobOptions(), CFG.TargetMode, function(v)
    CFG.TargetMode = tostring(v)
    saveConfig()
end)
TabFarm:Toggle("Prioritize Bosses & OVA Bosses First", CFG.PrioritizeBoss, function(v) CFG.PrioritizeBoss = v; saveConfig() end)
TabFarm:Toggle("Auto Summon Slayer Miniboss (Bonus Arrows + EXP)", CFG.AutoSlayer, function(v) CFG.AutoSlayer = v; saveConfig() end)
TabFarm:Slider("Empty-Zone Hop Delay", 1, 6, math.clamp(math.floor(CFG.ZoneHopDelay + 0.5), 1, 6), " sec", function(v)
    CFG.ZoneHopDelay = v; saveConfig()
end)

-- Multi-Zone Chip Selector (Pick 2+ Zones to rotate with ZERO respawn wait!)
TabFarm:Section("CUSTOM ROTATION ZONES  (MULTI-SELECT + ALL)")
local zonePresetRow = TabFarm:Custom(32, false)
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -4, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = zonePresetRow,
})

local zoneChips = {}
local function syncZoneChips()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    for _, rec in ipairs(zoneChips) do
        local on = (CFG.SelectedZones[rec.z.id] == true)
        local unlocked = (myLv >= rec.z.minLv)
        local col = unlocked and T.Mint or T.Dim
        rec.btn.BackgroundColor3 = on and T.Accent2 or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or col
        rec.st.Color = on and T.Accent2 or T.White
        rec.st.Transparency = on and 0.05 or 0.84
    end
end

local function makeQuickChipBtn(parent, order, text, col, onClick)
    local b = new("TextButton", {
        LayoutOrder = order, Text = text, Font = Bold, TextSize = 10,
        TextColor3 = T.Text, BackgroundColor3 = T.Card, AutoButtonColor = false,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(8), stroke(col, 1, 0.45) })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        onClick()
        saveConfig()
    end)
    Win.OnThemeChanged(function() b.BackgroundColor3 = T.Card end)
end

makeQuickChipBtn(zonePresetRow, 1, "Select All Zones", T.Mint, function()
    for _, z in ipairs(ZONES) do CFG.SelectedZones[z.id] = true end
    syncZoneChips()
end)
makeQuickChipBtn(zonePresetRow, 2, "All Unlocked", T.Accent2, function()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    CFG.SelectedZones = {}
    for _, z in ipairs(ZONES) do
        if myLv >= z.minLv then CFG.SelectedZones[z.id] = true end
    end
    syncZoneChips()
end)
makeQuickChipBtn(zonePresetRow, 3, "Clear Zones", T.Rose, function()
    CFG.SelectedZones = {}
    syncZoneChips()
end)

local zoneGrid = TabFarm:Custom(76, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = zoneGrid })
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = zoneGrid,
})
for i, z in ipairs(ZONES) do
    local st = stroke(T.White, 1, 0.84)
    local b = new("TextButton", {
        LayoutOrder = i, Text = z.short, Font = Bold, TextSize = 10,
        TextColor3 = T.Text, BackgroundColor3 = T.Dark, AutoButtonColor = false,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, Parent = zoneGrid,
    }, { corner(8), st })
    table.insert(zoneChips, { z = z, btn = b, st = st })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedZones[z.id] = not (CFG.SelectedZones[z.id] == true)
        if not CFG.SelectedZones[z.id] then CFG.SelectedZones[z.id] = nil end
        syncZoneChips()
        saveConfig()
    end)
end
syncZoneChips()
Win.OnThemeChanged(syncZoneChips)

TabFarm:Button("Refresh Live Mob List", "sparkle", function()
    mobDrop.Refresh(buildMobOptions())
    syncZoneChips()
    Win.Notify("Mob List", "Refreshed live mobs & zone unlock status", T.Mint)
end)

TabFarm:Dropdown("Attack Position Mode", {
    { value = "CLUSTER", label = "Stealth Cluster  (Stay Still in Mob Pack - Legit Look)" },
    { value = "BEHIND",  label = "Behind Mob       (Standard Backstab)" },
    { value = "ABOVE",   label = "Above Mob        (Hover Top-Down Aimed)" },
    { value = "BELOW",   label = "Below Mob        (Underground Upward Aimed + Noclip)" },
}, CFG.PositionMode, function(v)
    CFG.PositionMode = tostring(v)
    saveConfig()
    Win.Notify("Position Mode", "Switched mode to " .. tostring(v), T.Accent2)
end)

TabFarm:Dropdown("Hover / Cluster Movement", {
    { value = "ANCHOR_SMART", label = "Steady Anchor  (Stay Still, Re-Snap Only If Escaped)" },
    { value = "ANCHOR_LOCK",  label = "Hard Stay Still  (Freeze Spot Until Pack/Mob Dies)" },
    { value = "TIGHT_FOLLOW", label = "Tight Follow  (Move With Mob Every Frame)" },
}, CFG.VerticalTrack, function(v)
    CFG.VerticalTrack = tostring(v)
    saveConfig()
    Win.Notify("Hover Style", "Set to " .. tostring(v), T.Mint)
end)

TabFarm:Slider("Min Mobs in Pack (2+ = Skip Lone Mob)", 1, 5, CFG.MinClusterSize, " mobs", function(v) CFG.MinClusterSize = v; saveConfig() end)
TabFarm:Toggle("Stealth Guard (Pause If Real Player Nearby)", CFG.StealthPlayerGuard, function(v) CFG.StealthPlayerGuard = v; saveConfig() end)
TabFarm:Slider("Anchor Re-Snap Range", 4, 28, CFG.AnchorDeadzone, " studs", function(v) CFG.AnchorDeadzone = v; saveConfig() end)
TabFarm:Slider("Behind Distance", 3, 14, CFG.BehindDist, " studs", function(v) CFG.BehindDist = v; saveConfig() end)
TabFarm:Slider("Above / Below Distance", 3, 14, CFG.VerticalDist, " studs", function(v) CFG.VerticalDist = v; saveConfig() end)
TabFarm:Slider("Fine Height Offset", -4, 8, CFG.HeightOffset, " studs", function(v) CFG.HeightOffset = v; saveConfig() end)

TabFarm:Section("COMBAT, FULL MASTERY 50 & RETREAT SHIELD")
TabFarm:Toggle("Auto Summon Stand [Q]", CFG.AutoSummon, function(v) CFG.AutoSummon = v; saveConfig() end)
TabFarm:Toggle("Auto M1 Attack (Left Click)", CFG.AutoM1, function(v) CFG.AutoM1 = v; saveConfig() end)
TabFarm:Toggle("Auto Mastery Skills", CFG.AutoSkills, function(v) CFG.AutoSkills = v; saveConfig() end)
TabFarm:Toggle("Full Move Kit [E/R/T/Y/F/H/V/G] (Fast Mastery 50)", CFG.FullMasteryKeys, function(v) CFG.FullMasteryKeys = v; saveConfig() end)
TabFarm:Toggle("Low-HP Auto Retreat Shield (AFK Safe)", CFG.AutoRetreat, function(v) CFG.AutoRetreat = v; isRetreating = false; saveConfig() end)
TabFarm:Slider("Retreat When HP Below", 15, 70, CFG.RetreatHP, "%", function(v) CFG.RetreatHP = v; saveConfig() end)
TabFarm:Slider("Resume Farm When HP Reaches", 50, 98, CFG.ResumeHP, "%", function(v) CFG.ResumeHP = v; saveConfig() end)

TabFarm:Dropdown("Safe Wait / Retreat Spot (No Sky Flying!)", {
    { value = "STORAGE",     label = "Stand Storage Room  (Indoors Hidden, Solid Ground)" },
    { value = "TRAINING",    label = "Training Safezone   (Legit Ground Near Dummies)" },
    { value = "CUSTOM",      label = "My Custom Safe Spot (Stand Where You Saved)" },
    { value = "UNDERGROUND", label = "Hidden Underground  (-12 Studs Below Ground)" },
}, CFG.SafeSpotMode, function(v)
    CFG.SafeSpotMode = tostring(v)
    saveConfig()
    Win.Notify("Safe Spot", "Wait & Retreat spot set to " .. tostring(v), T.Mint)
end)

TabFarm:Button("Save My Current Position as Custom Safe Spot", "pin", function()
    local _, hrp = getChar()
    if hrp then
        CFG.CustomSafeX = math.floor(hrp.Position.X + 0.5)
        CFG.CustomSafeY = math.floor(hrp.Position.Y + 0.5)
        CFG.CustomSafeZ = math.floor(hrp.Position.Z + 0.5)
        CFG.HasCustomSafe = true
        CFG.SafeSpotMode = "CUSTOM"
        saveConfig()
        Win.Notify("Custom Safe Spot Saved", string.format("Saved (%d, %d, %d)!", CFG.CustomSafeX, CFG.CustomSafeY, CFG.CustomSafeZ), T.Mint)
    end
end, T.Accent)

TabFarm:Section("SLAYER CONTRACTS & SESSION")
TabFarm:Button("Warp to Slayer Broker & Open Contracts", "pin", function()
    local npcs = WS:FindFirstChild("Map") and WS.Map:FindFirstChild("NPCs")
    local broker = npcs and npcs:FindFirstChild("Slayer Broker")
    local hrp = broker and (broker:FindFirstChild("HumanoidRootPart") or broker:FindFirstChildWhichIsA("BasePart", true))
    if hrp then
        safeTP(hrp.CFrame * CFrame.new(0, 1, -4))
        task.delay(0.25, function()
            local pp = broker:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pp then triggerPrompt(pp) end
        end)
        Win.Notify("Slayer Broker", "Warped & interacted with Slayer Broker!", T.Mint)
    else
        Win.Notify("Slayer Broker", "Slayer Broker not streamed in yet", T.Yellow)
    end
end, T.Accent2)
TabFarm:Button("Reset Session Profit Counter", "pulse", function()
    resetSessionStats()
    Win.Notify("Session Reset", "Profit & Kill tracker reset to 0", T.Mint)
end)

-- ====================================================================
-- TAB 2: RAIDS, TOWER, 5-TIER DUNGEONS & SLAYER FRAGMENT FARM
-- ====================================================================
local raidHero = TabRaids:Custom(62, true)
local raidHeroTitle = mkLabel(raidHero, "Raid Status: Main Map  |  InDungeon: NO  |  Clears: 0", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local raidHeroSub = mkLabel(raidHero, "Pick dungeons below & click Enter or toggle Auto Dungeon Loop!", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function() raidHeroTitle.TextColor3 = T.Accent2 end)

TabRaids:Section("MAIN-MAP DUNGEON AUTO-RUNNER  (AUTO ENTER + CLEAR)")
local dungeonLoopToggle
dungeonLoopToggle = TabRaids:Toggle("Auto Dungeon Loop (Auto Enter -> Auto Clear Waves -> Repeat!)", false, function(v)
    CFG.AutoDungeonLoop = v
    if v then
        CFG.RaidCombatMode = true
        if raidCombatToggle and raidCombatToggle.Set then pcall(raidCombatToggle.Set, true) end
        Win.Notify("Auto Dungeon Loop", "Auto-entering selected dungeons & clearing ONLY dungeon mobs!", T.Mint)
    else
        Win.Notify("Auto Dungeon Loop", "Stopped Auto Dungeon Loop", T.Sub)
    end
end)

local dungPresetRow = TabRaids:Custom(32, false)
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -4, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = dungPresetRow,
})

local dungChips = {}
local function syncDungChips()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    for _, rec in ipairs(dungChips) do
        local on = (CFG.SelectedDungeons[rec.dg.id] == true)
        local unlocked = (myLv >= rec.dg.minLv)
        rec.btn.BackgroundColor3 = on and T.Accent or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or (unlocked and T.Mint or T.Dim)
        rec.st.Color = on and T.Accent or T.White
        rec.st.Transparency = on and 0.05 or 0.84
    end
end

makeQuickChipBtn(dungPresetRow, 1, "Select All Dungeons", T.Accent, function()
    for _, dg in ipairs(DUNGEONS) do CFG.SelectedDungeons[dg.id] = true end
    syncDungChips()
end)
makeQuickChipBtn(dungPresetRow, 2, "All Unlocked", T.Mint, function()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    CFG.SelectedDungeons = {}
    for _, dg in ipairs(DUNGEONS) do
        if myLv >= dg.minLv then CFG.SelectedDungeons[dg.id] = true end
    end
    syncDungChips()
end)
makeQuickChipBtn(dungPresetRow, 3, "Clear Dungeons", T.Rose, function()
    CFG.SelectedDungeons = {}
    syncDungChips()
end)

local dungGrid = TabRaids:Custom(44, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = dungGrid })
new("UIGridLayout", {
    CellSize = UDim2.new(0.2, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = dungGrid,
})
for i, dg in ipairs(DUNGEONS) do
    local st = stroke(T.White, 1, 0.84)
    local b = new("TextButton", {
        LayoutOrder = i, Text = dg.short, Font = Bold, TextSize = 10,
        TextColor3 = T.Text, BackgroundColor3 = T.Dark, AutoButtonColor = false,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, Parent = dungGrid,
    }, { corner(8), st })
    table.insert(dungChips, { dg = dg, btn = b, st = st })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedDungeons[dg.id] = not (CFG.SelectedDungeons[dg.id] == true)
        if not CFG.SelectedDungeons[dg.id] then CFG.SelectedDungeons[dg.id] = nil end
        CFG.SelectedDungeon = dg.id
        syncDungChips()
        saveConfig()
    end)
end
syncDungChips()
Win.OnThemeChanged(syncDungChips)

TabRaids:Button("Enter Highest Selected Dungeon Now  (Auto Accept + Clear)", "bolt", function()
    task.spawn(function()
        local myLv = tonumber(readDataVal("Level", 1)) or 1
        local pick = nil
        for i = #DUNGEONS, 1, -1 do
            local dg = DUNGEONS[i]
            if CFG.SelectedDungeons[dg.id] == true and myLv >= dg.minLv then
                pick = dg.id
                break
            end
        end
        pick = pick or CFG.SelectedDungeon
        Win.Notify("Entering Dungeon", "Auto-accepting & starting " .. tostring(pick) .. "...", T.Accent2)
        local ok, msg = enterDungeon(pick, true)
        Win.Notify("Dungeon Entry", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

raidCombatToggle = TabRaids:Toggle("Auto Raid / Dungeon Combat Mode (Inside Dungeon/Tower Only)", false, function(v)
    CFG.RaidCombatMode = v
    Win.Notify("Raid Combat", v and "Will auto-clear mobs ONLY inside Dungeons & Tower Raids!" or "Disabled Raid/Dungeon auto-clear", v and T.Mint or T.Sub)
end)

TabRaids:Toggle("Rush Dungeon Boss First (Fastest Clear - Ignore Minions)", CFG.DungeonBossRush, function(v)
    CFG.DungeonBossRush = v
    saveConfig()
    Win.Notify("Dungeon Boss Rush", v and "Targeting Dungeon Boss FIRST for instant clear!" or "Clearing nearest dungeon mobs first", v and T.Mint or T.Sub)
end)

TabRaids:Section("TOWER RAID & GAMEMODES  (DIRECT 1-CLICK START)")
TabRaids:Dropdown("Tower Raid Difficulty", {
    { value = "Easy",       label = "Easy        (Lv.25+  | 0.5x Rewards)" },
    { value = "Hard",       label = "Hard        (Lv.150+ | 1x Rewards, High-Tier @31)" },
    { value = "Impossible", label = "Impossible  (Lv.400+ | 2x Rewards, High-Tier @11)" },
}, CFG.TowerDifficulty, function(v) CFG.TowerDifficulty = tostring(v); saveConfig() end)

TabRaids:Button("Start Tower Raid Now  (Direct Queue + Auto Clear)", "shield", function()
    task.spawn(function()
        CFG.RaidCombatMode = true
        if raidCombatToggle and raidCombatToggle.Set then pcall(raidCombatToggle.Set, true) end
        local ok, msg = launchGamemode("Tower", CFG.TowerDifficulty)
        Win.Notify("Tower Raid", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

TabRaids:Button("Start Steel Ball Run (SBR - Corpse Parts)", "bolt", function()
    task.spawn(function()
        local ok, msg = launchGamemode("SBR", nil)
        Win.Notify("Steel Ball Run", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabRaids:Button("Teleport to Gamemodes Lobby  (Tower / SBR / 1v1 / 2v2)", "pin", function()
    local ok, msg = visitGamemodeLobby()
    Win.Notify("Gamemodes Lobby", msg, ok and T.Mint or T.Yellow)
end)

TabRaids:Button("Cancel / Leave Current Gamemode Queue", "alert", function()
    cancelGamemode()
    Win.Notify("Gamemode", "Cancelled / left queue", T.Sub)
end)

TabRaids:Section("SLAYER BOSS AUTO-FARMER  (MULTI-SELECT + ALL)")
local slayerFarmToggle
slayerFarmToggle = TabRaids:Toggle("Auto Slayer Boss Farm (Summon -> Warp -> Kill -> Rotate)", false, function(v)
    CFG.AutoSlayerBossFarm = v
    if v then
        Win.Notify("Slayer Boss Farm", "Started Multi-District Slayer Boss Loop (Bosses Only)!", T.Mint)
    else
        Win.Notify("Slayer Boss Farm", "Stopped Auto Slayer Boss Loop", T.Sub)
    end
end)

local slayerPresetRow = TabRaids:Custom(32, false)
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -4, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = slayerPresetRow,
})

local slayerChips = {}
local function syncSlayerChips()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    for _, rec in ipairs(slayerChips) do
        local on = (CFG.SelectedSlayers[rec.z.id] == true)
        local unlocked = (myLv >= rec.z.minLv)
        rec.btn.BackgroundColor3 = on and T.Yellow or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or (unlocked and T.Mint or T.Dim)
        rec.st.Color = on and T.Yellow or T.White
        rec.st.Transparency = on and 0.05 or 0.84
    end
end

makeQuickChipBtn(slayerPresetRow, 1, "Select All Bosses", T.Yellow, function()
    for _, z in ipairs(ZONES) do CFG.SelectedSlayers[z.id] = true end
    syncSlayerChips()
end)
makeQuickChipBtn(slayerPresetRow, 2, "All Unlocked", T.Mint, function()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    CFG.SelectedSlayers = {}
    for _, z in ipairs(ZONES) do
        if myLv >= z.minLv then CFG.SelectedSlayers[z.id] = true end
    end
    syncSlayerChips()
end)
makeQuickChipBtn(slayerPresetRow, 3, "Clear Bosses", T.Rose, function()
    CFG.SelectedSlayers = {}
    syncSlayerChips()
end)

local slayerGrid = TabRaids:Custom(76, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = slayerGrid })
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = slayerGrid,
})
for i, z in ipairs(ZONES) do
    local st = stroke(T.White, 1, 0.84)
    local b = new("TextButton", {
        LayoutOrder = i, Text = z.short, Font = Bold, TextSize = 10,
        TextColor3 = T.Text, BackgroundColor3 = T.Dark, AutoButtonColor = false,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, Parent = slayerGrid,
    }, { corner(8), st })
    table.insert(slayerChips, { z = z, btn = b, st = st })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedSlayers[z.id] = not (CFG.SelectedSlayers[z.id] == true)
        if not CFG.SelectedSlayers[z.id] then CFG.SelectedSlayers[z.id] = nil end
        CFG.SlayerDistrict = z.id
        syncSlayerChips()
        saveConfig()
    end)
end
syncSlayerChips()
Win.OnThemeChanged(syncSlayerChips)

TabRaids:Button("Summon & Warp to Highest Ready Selected Boss Now", "sparkle", function()
    task.spawn(function()
        local pick = nil
        local myLv = tonumber(readDataVal("Level", 1)) or 1
        for i = #ZONES, 1, -1 do
            local z = ZONES[i]
            if CFG.SelectedSlayers[z.id] == true and myLv >= z.minLv then pick = z.id; break end
        end
        pick = pick or CFG.SlayerDistrict
        local ok, msg = summonSlayerBoss(pick, false)
        if ok then
            local z = ZONE_BY_ID[pick]
            if z then travelToDest(z.travelId, z.fallback) end
        end
        Win.Notify("Slayer Summon", ok and (msg .. " Warped to boss zone!") or msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabRaids:Button("Abandon Active Slayer Contract", "alert", function()
    abandonSlayerContract()
    Win.Notify("Slayer Contract", "Abandoned active Slayer Contract", T.Sub)
end)

-- ====================================================================
-- TAB 3: INSTINCTS (STAND PASSIVE BUFFS - AUTO ROLL & QUICK EQUIP)
-- ====================================================================
local instHero = TabInstinct:Custom(76, true)
local instHeroTitle = mkLabel(instHero, "Fragments: 0  |  Owned: 0  |  Rolls: 0", 13, T.Yellow, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local instHeroSub = mkLabel(instHero, "Equipped Instinct: --", 11, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local instHeroDesc = mkLabel(instHero, "Roll = 10 Frags (Mythical 1% | Legendary 7%)  |  Splice = 15 Frags", 10, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 50), Size = UDim2.new(1, -28, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function() instHeroSub.TextColor3 = T.Mint end)

TabInstinct:Section("AUTO DAMAGE BUFF PICKER & SPLICE  (MAX DPS)")
TabInstinct:Button("Auto-Equip Best Damage Instinct I Own", "bolt", function()
    task.spawn(function()
        local okR, errR, st = invokeInstincts("Read")
        if not okR or type(st) ~= "table" then
            Win.Notify("Instincts", errR ~= "" and errR or "Could not read Instincts state", T.Rose)
            return
        end
        local bestId, bestScore, bestLabel = nil, 0, ""
        if type(st.Owned) == "table" then
            for id, on in pairs(st.Owned) do
                if on == true then
                    local sc, nm, _, eff, trig = scoreDamageInstinct(id)
                    if sc > bestScore then
                        bestScore = sc
                        bestId = id
                        bestLabel = string.format("%s (%s + %s)", nm, trig, eff)
                    end
                end
            end
        end
        if type(st.Splices) == "table" then
            for _, sp in ipairs(st.Splices) do
                if type(sp) == "table" then
                    local sid = tostring(sp.Id or sp.id or "")
                    if sid ~= "" then
                        local sc, _, _, eff, trig = scoreDamageInstinct(sid, tostring(sp.Effect or ""), tostring(sp.Trigger or ""))
                        if sc > bestScore then
                            bestScore = sc + 10
                            bestId = sid
                            bestLabel = string.format("Spliced (%s + %s)", trig, eff)
                        end
                    end
                end
            end
        end
        if not bestId then
            Win.Notify("No Damage Instinct", "No Damage Instinct owned yet - roll or hunt first!", T.Yellow)
            return
        end
        local guid = st.Guid or tostring(readDataVal("GUID", ""))
        local okE, msgE = invokeInstincts("Equip", st.Revision, guid, bestId)
        Win.Notify("Best Damage Equipped!", okE and bestLabel or (msgE ~= "" and msgE or "Equip failed"), okE and T.Mint or T.Yellow)
    end)
end, T.Accent)

TabInstinct:Button("Splice Best Damage Combo (Chain/Close + Feint/Volley - 15 Frags)", "sparkle", function()
    task.spawn(function()
        local okR, errR, st = invokeInstincts("Read")
        if not okR or type(st) ~= "table" then
            Win.Notify("Splice", errR ~= "" and errR or "Could not read Instincts state", T.Rose)
            return
        end
        local frags = tonumber(st.Fragments) or 0
        local cost = (InstinctCatalog and tonumber(InstinctCatalog.SpliceCost)) or 15
        if frags < cost then
            Win.Notify("Splice", string.format("Need %d Fragments (have %d)", cost, frags), T.Yellow)
            return
        end
        local bestTrigId, bestTrigSc, bestTrigName = nil, -1, ""
        local bestEffId, bestEffSc, bestEffName    = nil, -1, ""
        if type(st.Owned) == "table" then
            for id, on in pairs(st.Owned) do
                if on == true then
                    local _, _, eff, trig = getInstinctMeta(id)
                    local ts = INSTINCT_TRIG_UPTIME[trig] or 0
                    if ts > bestTrigSc then
                        bestTrigSc = ts; bestTrigId = id; bestTrigName = trig
                    end
                    local es = INSTINCT_DMG_EFFECT_SCORE[eff] or 0
                    if es > bestEffSc then
                        bestEffSc = es; bestEffId = id; bestEffName = eff
                    end
                end
            end
        end
        if not bestTrigId or not bestEffId or bestEffSc <= 0 then
            Win.Notify("Splice", "Need at least 1 Damage Effect & 1 Trigger owned!", T.Yellow)
            return
        end
        if bestTrigId == bestEffId then
            bestTrigId = nil; bestTrigSc = -1
            for id, on in pairs(st.Owned) do
                if on == true and id ~= bestEffId then
                    local _, _, _, trig = getInstinctMeta(id)
                    local ts = INSTINCT_TRIG_UPTIME[trig] or 0
                    if ts > bestTrigSc then bestTrigSc = ts; bestTrigId = id; bestTrigName = trig end
                end
            end
        end
        if not bestTrigId then
            Win.Notify("Splice", "Need 2 different Instincts to Splice!", T.Yellow)
            return
        end
        local guid = st.Guid or tostring(readDataVal("GUID", ""))
        local okS, msgS, stAfter = invokeInstincts("Splice", st.Revision, guid, bestTrigId, bestEffId)
        if okS and type(stAfter) == "table" and type(stAfter.Splices) == "table" and #stAfter.Splices > 0 then
            local newest = stAfter.Splices[#stAfter.Splices]
            local sid = type(newest) == "table" and tostring(newest.Id or newest.id or "") or ""
            if sid ~= "" then
                invokeInstincts("Equip", stAfter.Revision, stAfter.Guid or guid, sid)
            end
        end
        Win.Notify("God-DPS Splice!", okS and string.format("Spliced & Equipped [%s + %s]!", bestTrigName, bestEffName) or (msgS ~= "" and msgS or "Splice failed"), okS and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabInstinct:Section("SMART INSTINCT AUTO ROLL  (10 FRAGMENTS / ROLL)")
local instRollToggle
instRollToggle = TabInstinct:Toggle("Enable Smart Auto Roll Instincts", false, function(v)
    CFG.AutoRollInstinct = v
    Win.Notify("Instinct Roller", v and "Started Smart Instinct Auto-Roll!" or "Stopped Instinct Auto-Roll", v and T.Mint or T.Sub)
end)

TabInstinct:Dropdown("Auto-Stop Target Mode", {
    { value = "CUSTOM_CHIPS", label = "Selected Chips Below  (Multi-Select Effects / Rarities)" },
    { value = "DMG_HIGH",     label = "Best Damage Buffs     (Feint / Volley / Pursuit / Reprisal)" },
    { value = "MYTHICAL",     label = "Mythical Only         (1%)" },
    { value = "LEGENDARY",    label = "Legendary or Mythical (8% Combined)" },
    { value = "RARE",         label = "Rare or Higher        (25% Combined)" },
    { value = "ANY_NEW",      label = "Any New Unowned Instinct" },
}, CFG.InstinctStopRarity, function(v) CFG.InstinctStopRarity = tostring(v); saveConfig() end)

-- Multi-Select Instinct Target Chips (Rarities + All Effects + Select All!)
local INSTINCT_CHIP_LIST = {
    { id = "Mythical",  col = Color3.fromRGB(255, 130, 210) },
    { id = "Legendary", col = Color3.fromRGB(255, 215, 110) },
    { id = "Feint",     col = Color3.fromRGB(255, 145, 165) },
    { id = "Volley",    col = Color3.fromRGB(255, 185, 130) },
    { id = "Pursuit",   col = Color3.fromRGB(255, 224, 130) },
    { id = "Reprisal",  col = Color3.fromRGB(245, 155, 235) },
    { id = "Ward",      col = Color3.fromRGB(140, 224, 255) },
    { id = "Screen",    col = Color3.fromRGB(165, 210, 255) },
    { id = "Siphon",    col = Color3.fromRGB(145, 240, 195) },
    { id = "Bloom",     col = Color3.fromRGB(145, 240, 195) },
    { id = "Mend",      col = Color3.fromRGB(165, 235, 205) },
    { id = "Renewal",   col = Color3.fromRGB(165, 235, 205) },
    { id = "Shelter",   col = Color3.fromRGB(185, 200, 235) },
    { id = "Brace",     col = Color3.fromRGB(185, 200, 235) },
    { id = "Decoy",     col = Color3.fromRGB(215, 175, 255) },
    { id = "Burst",     col = Color3.fromRGB(215, 175, 255) },
}

local instPresetRow = TabInstinct:Custom(32, false)
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -4, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = instPresetRow,
})

local instChipBtns = {}
local function syncInstChips()
    for _, rec in ipairs(instChipBtns) do
        local on = (CFG.SelectedInstinctTargets[rec.id] == true)
        rec.btn.BackgroundColor3 = on and rec.col or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or rec.col
        rec.st.Color = on and rec.col or T.White
        rec.st.Transparency = on and 0.05 or 0.84
    end
end

makeQuickChipBtn(instPresetRow, 1, "Select All Buffs", T.Mint, function()
    for _, c in ipairs(INSTINCT_CHIP_LIST) do CFG.SelectedInstinctTargets[c.id] = true end
    CFG.InstinctStopRarity = "CUSTOM_CHIPS"
    syncInstChips()
end)
makeQuickChipBtn(instPresetRow, 2, "All Damage Only", T.Yellow, function()
    CFG.SelectedInstinctTargets = { Mythical = true, Legendary = true, Feint = true, Volley = true, Pursuit = true, Reprisal = true }
    CFG.InstinctStopRarity = "CUSTOM_CHIPS"
    syncInstChips()
end)
makeQuickChipBtn(instPresetRow, 3, "Clear Buffs", T.Rose, function()
    CFG.SelectedInstinctTargets = {}
    syncInstChips()
end)

local instGridRows = math.ceil(#INSTINCT_CHIP_LIST / 4)
local instGridFrame = TabInstinct:Custom(instGridRows * 34 + 8, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = instGridFrame })
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = instGridFrame,
})
for i, ci in ipairs(INSTINCT_CHIP_LIST) do
    local st = stroke(ci.col, 1, 0.80)
    local b = new("TextButton", {
        LayoutOrder = i, Text = ci.id, Font = Bold, TextSize = 10,
        TextColor3 = ci.col, BackgroundColor3 = T.Dark, AutoButtonColor = false,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, Parent = instGridFrame,
    }, { corner(8), st })
    table.insert(instChipBtns, { id = ci.id, btn = b, st = st, col = ci.col })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedInstinctTargets[ci.id] = not (CFG.SelectedInstinctTargets[ci.id] == true)
        if not CFG.SelectedInstinctTargets[ci.id] then CFG.SelectedInstinctTargets[ci.id] = nil end
        syncInstChips()
        saveConfig()
    end)
end
syncInstChips()
Win.OnThemeChanged(syncInstChips)

local function doOneInstinctRoll()
    local okR, errR, st = invokeInstincts("Read")
    if not okR or type(st) ~= "table" then
        return false, (errR ~= "" and errR or "Could not read Instincts state"), nil
    end
    local rev  = st.Revision
    local guid = st.Guid or tostring(readDataVal("GUID", ""))
    local ownedBefore = (type(st.Owned) == "table") and st.Owned or {}

    -- If there are pending Choices (3-pick screen), pick the highest-rarity/damage one!
    local choices = (type(st.Choices) == "table") and st.Choices or {}
    if #choices == 0 then
        local frags = tonumber(st.Fragments) or 0
        local cost = (InstinctCatalog and tonumber(InstinctCatalog.RollCost)) or 10
        if frags < cost then
            return false, string.format("Need %d Fragments (have %d)", cost, frags), nil
        end
        local okRoll, errRoll, rRes = invokeInstincts("Roll", rev, guid)
        if not okRoll or type(rRes) ~= "table" then
            return false, (errRoll ~= "" and errRoll or "Roll request failed"), nil
        end
        st = rRes
        rev = st.Revision or rev
        choices = (type(st.Choices) == "table") and st.Choices or {}
    end

    -- Check if server returned 3 choices to pick from (prioritize Custom Chips / Damage Buffs!)
    if #choices > 0 then
        local bestId, bestScore = nil, -1
        for _, cid in ipairs(choices) do
            local idStr = (type(cid) == "table") and tostring(cid.Id or cid.id or "") or tostring(cid)
            local dmgSc, _, rar, eff = scoreDamageInstinct(idStr)
            local sc = (INSTINCT_RARITY_RANK[rar] or 1) * 100 + (ownedBefore[idStr] and 0 or 50)
            if CFG.InstinctStopRarity == "CUSTOM_CHIPS" then
                if CFG.SelectedInstinctTargets[rar] == true or CFG.SelectedInstinctTargets[eff] == true then
                    sc = sc + 5000
                end
            elseif CFG.InstinctStopRarity == "DMG_HIGH" then
                sc = (dmgSc * 10) + sc
            elseif dmgSc > 0 then
                sc = sc + 35
            end
            if sc > bestScore then
                bestScore = sc
                bestId = idStr
            end
        end
        if bestId then
            local okK, msgK, kRes = invokeInstincts("Keep", rev, guid, bestId)
            local dmgSc, nm, rar, eff, trig = scoreDamageInstinct(bestId)
            return okK, (okK and string.format("Picked [%s] %s (%s+%s)", rar, nm, trig, eff) or msgK), { id = bestId, name = nm, rarity = rar, eff = eff, dmgScore = dmgSc, isNew = (ownedBefore[bestId] ~= true), state = kRes }
        end
    end

    -- Otherwise instant-learn single roll: detect newly added or returned Instinct
    local newId = st.RolledId or st.LastId or st.InstinctId
    if not newId and type(st.Owned) == "table" then
        for k, v in pairs(st.Owned) do
            if v == true and not ownedBefore[k] then newId = k; break end
        end
    end
    if newId then
        local dmgSc, nm, rar, eff, trig = scoreDamageInstinct(newId)
        return true, string.format("Rolled [%s] %s (%s+%s)", rar, nm, trig, eff), { id = tostring(newId), name = nm, rarity = rar, eff = eff, dmgScore = dmgSc, isNew = (ownedBefore[newId] ~= true), state = st }
    end
    return true, "Rolled 1x Instinct (Duplicate / Fragments synced)", { id = nil, name = "Duplicate", rarity = "Common", eff = "", dmgScore = 0, isNew = false, state = st }
end

TabInstinct:Button("Roll 1x Instinct Now (10 Fragments)", "star", function()
    task.spawn(function()
        local ok, msg = doOneInstinctRoll()
        Win.Notify("Instinct Roll", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

TabInstinct:Section("QUICK EQUIP OWNED INSTINCTS")
local selectedOwnedInstinct = ""
local ownedInstDrop = TabInstinct:Dropdown("Select Owned Instinct", {
    { value = "", label = "Click 'Refresh Owned Instincts' to load..." },
}, "", function(v) selectedOwnedInstinct = tostring(v) end)

local function refreshOwnedInstincts()
    local raw = readDataVal("StandInstincts", "")
    local opts = {}
    if type(raw) == "string" and raw ~= "" then
        local ok, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
        if ok and type(tbl) == "table" and type(tbl.Owned) == "table" then
            local list = {}
            for id, on in pairs(tbl.Owned) do
                if on == true then
                    local dmgSc, nm, rar, eff, trig = scoreDamageInstinct(id)
                    table.insert(list, { id = id, name = nm, rarity = rar, eff = eff, trig = trig, dmgSc = dmgSc, rank = INSTINCT_RARITY_RANK[rar] or 1 })
                end
            end
            table.sort(list, function(a, b)
                if a.dmgSc ~= b.dmgSc then return a.dmgSc > b.dmgSc end
                if a.rank ~= b.rank then return a.rank > b.rank end
                return a.name < b.name
            end)
            for _, it in ipairs(list) do
                local dmgTag = (it.dmgSc > 0) and "[DMG] " or ""
                local tag = string.format("%s[%s] %s  (%s + %s)", dmgTag, it.rarity, it.name, it.trig, it.eff)
                table.insert(opts, { value = it.id, label = tag })
            end
        end
    end
    if #opts == 0 then
        table.insert(opts, { value = "", label = "No owned Instincts found yet" })
    elseif selectedOwnedInstinct == "" then
        selectedOwnedInstinct = opts[1].value
    end
    ownedInstDrop.Refresh(opts)
    return #opts
end

TabInstinct:Button("Equip Selected Instinct to Current Stand", "sparkle", function()
    if selectedOwnedInstinct == "" then
        Win.Notify("Instincts", "Refresh & pick an Instinct first!", T.Yellow)
        return
    end
    task.spawn(function()
        local okR, errR, st = invokeInstincts("Read")
        if not okR or type(st) ~= "table" then
            Win.Notify("Instincts", errR ~= "" and errR or "Could not read Instincts state", T.Rose)
            return
        end
        local guid = st.Guid or tostring(readDataVal("GUID", ""))
        local okE, msgE = invokeInstincts("Equip", st.Revision, guid, selectedOwnedInstinct)
        local nm, rar = getInstinctMeta(selectedOwnedInstinct)
        Win.Notify("Instinct Equipped", okE and string.format("[%s] %s active!", rar, nm) or (msgE ~= "" and msgE or "Equip failed"), okE and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabInstinct:Button("Refresh Owned Instincts List", "pulse", function()
    local cnt = refreshOwnedInstincts()
    Win.Notify("Instincts", "Loaded " .. tostring(cnt) .. " owned Instincts!", T.Mint)
end)

task.defer(refreshOwnedInstincts)

-- Smart Instinct Auto-Roll Background Loop
task.spawn(function()
    while Alive do
        if CFG.AutoRollInstinct then
            local ok, msg, info = doOneInstinctRoll()
            if not ok then
                CFG.AutoRollInstinct = false
                instRollToggle.Set(false)
                Win.Notify("Instinct Auto-Roll Stopped", tostring(msg), T.Yellow)
            elseif info then
                local rar = tostring(info.rarity or "Common")
                local rank = INSTINCT_RARITY_RANK[rar] or 1
                local hit = false
                if CFG.InstinctStopRarity == "CUSTOM_CHIPS" then
                    if CFG.SelectedInstinctTargets[rar] == true or CFG.SelectedInstinctTargets[tostring(info.eff or "")] == true then
                        hit = true
                    end
                elseif CFG.InstinctStopRarity == "DMG_HIGH" and (tonumber(info.dmgScore) or 0) >= 110 then hit = true
                elseif CFG.InstinctStopRarity == "MYTHICAL" and rank >= 6 then hit = true
                elseif CFG.InstinctStopRarity == "LEGENDARY" and rank >= 5 then hit = true
                elseif CFG.InstinctStopRarity == "RARE" and rank >= 3 then hit = true
                elseif CFG.InstinctStopRarity == "ANY_NEW" and info.isNew then hit = true end

                if hit then
                    CFG.AutoRollInstinct = false
                    instRollToggle.Set(false)
                    refreshOwnedInstincts()
                    Win.Notify("INSTINCT HIT!", tostring(msg), INSTINCT_RARITY_COL[rar] or T.Mint)
                end
            end
            task.wait(0.65)
        else
            task.wait(0.4)
        end
    end
end)

-- ====================================================================
-- TAB 4: RADAR, CHAMS, X-RAY & AUTO COLLECT
-- ====================================================================
local radarCard = TabESP:Custom(56, true)
local radarTitleLbl = mkLabel(radarCard, "Radar Active | Items: 0 | Rifts: 0 | Bosses: 0", 12, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local radarSubLbl = mkLabel(radarCard, "Press [End] anytime to silently hide UI + all ESP & X-Ray", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd,
})

TabESP:Section("AUTO ITEM COLLECTOR")
TabESP:Toggle("Auto Collect Ground Items (Pause Farm & Grab)", CFG.AutoCollect, function(v)
    CFG.AutoCollect = v
    saveConfig()
    Win.Notify("Auto Collect", v and "Will auto-grab spawned Arrows & Rokas!" or "Auto Collect disabled", v and T.Mint or T.Sub)
end)
TabESP:Button("Teleport & Pick Up Nearest Ground Item Now", "sparkle", function()
    local _, hrp = getChar()
    if not hrp then return end
    local items = findGroundItems()
    local best, bestD = nil, math.huge
    for _, it in ipairs(items) do
        local d = (it.part.Position - hrp.Position).Magnitude
        if d < bestD then bestD = d; best = it end
    end
    if best then
        safeTP(CFrame.new(best.part.Position + Vector3.new(0, 2.5, 0)))
        if best.prompt then task.delay(0.18, function() triggerPrompt(best.prompt) end) end
        sessionItemsGot = sessionItemsGot + 1
        Win.Notify("Item Grabbed", "Warped to " .. best.name .. " (" .. math.floor(bestD) .. "m)", T.Mint)
    else
        Win.Notify("Item Warp", "No spawned ground items found right now", T.Yellow)
    end
end, T.Accent)

TabESP:Section("READ-ONLY VISUAL OVERLAYS & X-RAY")
TabESP:Toggle("Master ESP Enabled  [End Stealth]", CFG.MasterESP, function(v) CFG.MasterESP = v; saveConfig() end)
TabESP:Toggle("See-Through Highlight Chams (Through Walls)", CFG.ChamsOutline, function(v) CFG.ChamsOutline = v; saveConfig() end)
TabESP:Toggle("Camera X-Ray (See Through Walls & Floor)", CFG.CameraXRay, function(v) CFG.CameraXRay = v; saveConfig() end)
TabESP:Toggle("Map Surface X-Ray (Semi-Transparent Ground)", CFG.FloorXRay, function(v) CFG.FloorXRay = v; saveConfig() end)
TabESP:Toggle("Item Drops ESP (Arrows / Rokas / Drops)", CFG.ItemESP, function(v) CFG.ItemESP = v; saveConfig() end)
TabESP:Toggle("Time Fracture Rift ESP (6 Rift Spots)", CFG.RiftESP, function(v) CFG.RiftESP = v; saveConfig() end)
TabESP:Toggle("Mob & Boss ESP (Name + Level + HP)", CFG.MobESP, function(v) CFG.MobESP = v; saveConfig() end)
TabESP:Toggle("Player ESP (Name + Stand + HP + Dist)", CFG.PlayerESP, function(v) CFG.PlayerESP = v; saveConfig() end)
TabESP:Toggle("Boss & Krampus Spawn Alerts", CFG.BossAlerts, function(v) CFG.BossAlerts = v; saveConfig() end)
TabESP:Slider("Max ESP Distance", 150, 3000, CFG.MaxESPDist, " studs", function(v) CFG.MaxESPDist = v; saveConfig() end)

-- ====================================================================
-- TAB 3: VISUAL TRAIT & STAND MULTI-SELECT AUTO ROLL + SHOP
-- ====================================================================
local sessionRolls = 0

local TRAIT_CATALOG = {
    { name = "Ascended",     tier = "MYTHIC", col = Color3.fromRGB(255, 224, 120) },
    { name = "Legendary",    tier = "MYTHIC", col = Color3.fromRGB(255, 196, 110) },
    { name = "Buns",         tier = "MYTHIC", col = Color3.fromRGB(255, 165, 215) },
    { name = "Hacker",       tier = "RARE",   col = Color3.fromRGB(130, 245, 195) },
    { name = "Invincible",   tier = "RARE",   col = Color3.fromRGB(140, 224, 255) },
    { name = "Tragic",       tier = "RARE",   col = Color3.fromRGB(205, 165, 255) },
    { name = "Glass Cannon", tier = "RARE",   col = Color3.fromRGB(255, 145, 175) },
    { name = "Daemon",       tier = "RARE",   col = Color3.fromRGB(255, 125, 165) },
    { name = "Godly",        tier = "HIGH",   col = Color3.fromRGB(255, 218, 140) },
    { name = "Enrage",       tier = "NORM",   col = Color3.fromRGB(235, 165, 165) },
    { name = "Manic",        tier = "NORM",   col = Color3.fromRGB(220, 175, 245) },
    { name = "Powerful",     tier = "NORM",   col = Color3.fromRGB(190, 215, 255) },
    { name = "Tough",        tier = "NORM",   col = Color3.fromRGB(175, 235, 210) },
    { name = "Strong",       tier = "NORM",   col = Color3.fromRGB(210, 210, 230) },
    { name = "Lethargic",    tier = "NORM",   col = Color3.fromRGB(185, 185, 205) },
    { name = "Sloppy",       tier = "NORM",   col = Color3.fromRGB(185, 185, 205) },
}

local STAND_CATALOG = {
    { name = "DTW",                 rare = true },
    { name = "StarPlatinumOVA",     rare = true },
    { name = "TWOVA",               rare = true },
    { name = "JotarosStarPlatinum", rare = true },
    { name = "SCOVA",               rare = true },
    { name = "TheWorld",            rare = false },
    { name = "StarPlatinum",        rare = false },
    { name = "KingCrimson",         rare = false },
    { name = "GE",                  rare = false },
    { name = "WhiteSnake",          rare = false },
    { name = "TheHand",             rare = false },
    { name = "CrazyDiamond",        rare = false },
    { name = "KillerQueen",         rare = false },
    { name = "SilverChariot",       rare = false },
    { name = "TheEmperor",          rare = false },
    { name = "WeatherReport",       rare = false },
    { name = "Cream",               rare = false },
    { name = "MR",                  rare = false },
    { name = "HG",                  rare = false },
    { name = "PM",                  rare = false },
    { name = "D4C",                 rare = false },
    { name = "I Am A Rock",         rare = false },
}

local function countMapTrue(tbl)
    local n = 0
    if type(tbl) == "table" then
        for _, v in pairs(tbl) do if v == true then n = n + 1 end end
    end
    return n
end

local rollCard = TabRoll:Custom(76, true)
local rollTitleLbl = mkLabel(rollCard, "Current: -- (Tier --) | Trait: --", 12, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local rollSubLbl = mkLabel(rollCard, "Backpack: Stand Arrow x0 | Enhanced x0 | Roka x0", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local rollSummaryLbl = mkLabel(rollCard, "Targets: 0 Traits | 0 Stands | Session Rolls: 0", 11, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function()
    rollTitleLbl.TextColor3 = T.Accent2
    rollSummaryLbl.TextColor3 = T.Mint
end)

local function refreshRollSummary()
    rollSummaryLbl.Text = string.format(
        "Targets: %d Traits  |  %d Stands  |  Mode: %s  |  Rolls: %d",
        countMapTrue(CFG.SelectedTraits),
        countMapTrue(CFG.SelectedStands),
        tostring(CFG.RollMatchMode),
        sessionRolls
    )
end

TabRoll:Section("SMART AUTO ROLL CONTROLS")
local rollToggle
rollToggle = TabRoll:Toggle("Enable Smart Auto Roll (Auto-Stop on Target)", false, function(v)
    if v then
        local tCnt = countMapTrue(CFG.SelectedTraits)
        local sCnt = countMapTrue(CFG.SelectedStands)
        if tCnt == 0 and sCnt == 0 and CFG.TargetTier == "OFF" then
            CFG.AutoRoll = false
            rollToggle.Set(false)
            Win.Notify("Select Targets First", "Pick at least 1 Trait or Stand below before rolling!", T.Yellow)
            return
        end
    end
    CFG.AutoRoll = v
    Win.Notify("Auto Roll", v and "Smart Auto Roll started!" or "Auto Roll stopped", v and T.Mint or T.Sub)
end)
TabRoll:Toggle("Auto-Buy Arrows & Roka When Empty", CFG.AutoBuyRoll, function(v) CFG.AutoBuyRoll = v; saveConfig() end)
TabRoll:Toggle("Auto-Store Target to Empty Slot & Keep Rolling", CFG.AutoStoreRoll, function(v) CFG.AutoStoreRoll = v; saveConfig() end)

TabRoll:Dropdown("Stop Rule (Match Mode)", {
    { value = "ANY",        label = "Stand OR Trait   (Stop if either matches)" },
    { value = "BOTH",       label = "Stand AND Trait  (God-Roll: both must match)" },
    { value = "TRAIT_ONLY", label = "Trait Only       (Stop on selected Trait, any Stand)" },
    { value = "STAND_ONLY", label = "Stand Only       (Stop on selected Stand, any Trait)" },
}, CFG.RollMatchMode, function(v)
    CFG.RollMatchMode = tostring(v)
    saveConfig()
    refreshRollSummary()
end)

TabRoll:Dropdown("Arrow To Use", {
    { value = "Stand Arrow",            label = "Stand Arrow  ($1,000)" },
    { value = "Enhanced Arrow",         label = "Enhanced Arrow  ($30,000)" },
    { value = "Starter Ascended Arrow", label = "Starter Ascended Arrow" },
}, CFG.ArrowType, function(v) CFG.ArrowType = tostring(v); saveConfig() end)

TabRoll:Dropdown("Auto-Stop Minimum Tier", {
    { value = "OFF", label = "Off (Use Selected Trait / Stand Chips Below)" },
    { value = "A",   label = "Stop on Tier A or Higher (A / S / SS)" },
    { value = "S",   label = "Stop on Tier S or Higher (S / SS)" },
}, CFG.TargetTier, function(v) CFG.TargetTier = tostring(v); saveConfig() end)

-- Visual Trait Multi-Select Grid
TabRoll:Section("TARGET TRAITS / ATTRIBUTES  (MULTI-SELECT + ALL)")
local traitPresetRow = TabRoll:Custom(34, false)
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = traitPresetRow,
})

local traitBtns = {}
local function syncTraitChips()
    for _, rec in ipairs(traitBtns) do
        local on = (CFG.SelectedTraits[rec.name] == true)
        rec.btn.BackgroundColor3 = on and rec.col or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or rec.col
        rec.st.Color = on and rec.col or T.White
        rec.st.Transparency = on and 0.05 or 0.82
    end
    refreshRollSummary()
end

local function makePresetBtn(parent, order, text, col, onClick)
    local b = new("TextButton", {
        LayoutOrder = order, Text = text, Font = Bold, TextSize = 10,
        TextColor3 = T.Text, BackgroundColor3 = T.Card, AutoButtonColor = false,
        BorderSizePixel = 0, Parent = parent,
    }, { corner(8), stroke(col, 1, 0.45) })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        onClick()
        saveConfig()
    end)
    Win.OnThemeChanged(function() b.BackgroundColor3 = T.Card end)
end

makePresetBtn(traitPresetRow, 1, "Select All", T.Mint, function()
    for _, tr in ipairs(TRAIT_CATALOG) do CFG.SelectedTraits[tr.name] = true end
    syncTraitChips()
end)
makePresetBtn(traitPresetRow, 2, "All Rare", T.Yellow, function()
    CFG.SelectedTraits = { Ascended = true, Legendary = true, Hacker = true, Invincible = true, ["Glass Cannon"] = true, Daemon = true }
    syncTraitChips()
end)
makePresetBtn(traitPresetRow, 3, "Rare + Godly", T.Accent2, function()
    CFG.SelectedTraits = { Ascended = true, Legendary = true, Buns = true, Hacker = true, Invincible = true, Tragic = true, ["Glass Cannon"] = true, Daemon = true, Godly = true }
    syncTraitChips()
end)
makePresetBtn(traitPresetRow, 4, "Clear", T.Rose, function()
    CFG.SelectedTraits = {}
    syncTraitChips()
end)

local traitRows = math.ceil(#TRAIT_CATALOG / 4)
local traitGridFrame = TabRoll:Custom(traitRows * 34 + 8, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = traitGridFrame })
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = traitGridFrame,
})
for i, tr in ipairs(TRAIT_CATALOG) do
    local st = stroke(tr.col, 1, 0.75)
    local b = new("TextButton", {
        LayoutOrder = i, Text = tr.name, Font = Bold, TextSize = 10,
        TextColor3 = tr.col, BackgroundColor3 = T.Dark, AutoButtonColor = false,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, Parent = traitGridFrame,
    }, { corner(8), st })
    table.insert(traitBtns, { name = tr.name, btn = b, st = st, col = tr.col })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedTraits[tr.name] = not (CFG.SelectedTraits[tr.name] == true)
        if not CFG.SelectedTraits[tr.name] then CFG.SelectedTraits[tr.name] = nil end
        syncTraitChips()
        saveConfig()
    end)
end

-- Visual Stand Multi-Select Grid
TabRoll:Section("TARGET STANDS  (MULTI-SELECT + ALL)")
local standPresetRow = TabRoll:Custom(34, false)
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 1, 0),
    CellPadding = UDim2.fromOffset(6, 0),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = standPresetRow,
})

local standBtns = {}
local function syncStandChips()
    for _, rec in ipairs(standBtns) do
        local on = (CFG.SelectedStands[rec.name] == true)
        local col = rec.rare and T.Yellow or T.Accent2
        rec.btn.BackgroundColor3 = on and col or T.Dark
        rec.btn.BackgroundTransparency = on and 0.12 or 0.15
        rec.btn.TextColor3 = on and Color3.fromRGB(18, 12, 24) or (rec.rare and T.Yellow or T.Sub)
        rec.st.Color = on and col or T.White
        rec.st.Transparency = on and 0.05 or 0.84
    end
    refreshRollSummary()
end

makePresetBtn(standPresetRow, 1, "Select All", T.Mint, function()
    for _, stInfo in ipairs(STAND_CATALOG) do CFG.SelectedStands[stInfo.name] = true end
    syncStandChips()
end)
makePresetBtn(standPresetRow, 2, "All Rare", T.Yellow, function()
    CFG.SelectedStands = { DTW = true, StarPlatinumOVA = true, TWOVA = true, JotarosStarPlatinum = true, SCOVA = true }
    syncStandChips()
end)
makePresetBtn(standPresetRow, 3, "Top Meta", T.Accent2, function()
    CFG.SelectedStands = { DTW = true, StarPlatinumOVA = true, TWOVA = true, JotarosStarPlatinum = true, SCOVA = true, TheWorld = true, StarPlatinum = true, KingCrimson = true, GE = true, WhiteSnake = true }
    syncStandChips()
end)
makePresetBtn(standPresetRow, 4, "Clear", T.Rose, function()
    CFG.SelectedStands = {}
    syncStandChips()
end)

local standRows = math.ceil(#STAND_CATALOG / 3)
local standGridFrame = TabRoll:Custom(standRows * 34 + 8, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = standGridFrame })
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -5, 0, 28),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = standGridFrame,
})
for i, stInfo in ipairs(STAND_CATALOG) do
    local col = stInfo.rare and T.Yellow or T.Accent2
    local st = stroke(col, 1, 0.80)
    local b = new("TextButton", {
        LayoutOrder = i, Text = stInfo.rare and ("* " .. stInfo.name) or stInfo.name,
        Font = Bold, TextSize = 10, TextColor3 = col, BackgroundColor3 = T.Dark,
        AutoButtonColor = false, BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = standGridFrame,
    }, { corner(8), st })
    table.insert(standBtns, { name = stInfo.name, btn = b, st = st, rare = stInfo.rare })
    b.MouseButton1Click:Connect(function()
        Win.Ripple(b)
        CFG.SelectedStands[stInfo.name] = not (CFG.SelectedStands[stInfo.name] == true)
        if not CFG.SelectedStands[stInfo.name] then CFG.SelectedStands[stInfo.name] = nil end
        syncStandChips()
        saveConfig()
    end)
end

syncTraitChips()
syncStandChips()
Win.OnThemeChanged(function()
    syncTraitChips()
    syncStandChips()
end)

TabRoll:Section("BULK SHOP (BUY ANY QUANTITY ANYWHERE)")
local selectedBulkItem = "Stand Arrow"
local selectedBulkQty  = 10

TabRoll:Dropdown("Bulk Shop Item", {
    { value = "Stand Arrow",    label = "Stand Arrow     ($1,000 each)" },
    { value = "Rokakaka",       label = "Rokakaka        ($1,000 each)" },
    { value = "Enhanced Arrow", label = "Enhanced Arrow  ($30,000 each)" },
    { value = "Stone Mask",     label = "Stone Mask      ($12,000 each)" },
    { value = "Dio's Diary",    label = "Dio's Diary     ($150,000 each)" },
    { value = "Requiem Arrow",  label = "Requiem Arrow   ($5,000,000 each)" },
    { value = "Ketchup",        label = "Ketchup         ($3,500 each)" },
}, "Stand Arrow", function(v) selectedBulkItem = tostring(v) end)

TabRoll:Slider("Buy Quantity", 1, 50, 10, "x", function(v) selectedBulkQty = v end)

TabRoll:Button("Buy Selected Item from Bulk Shop", "sparkle", function()
    task.spawn(function()
        local ok, msg = buyBulkItem(selectedBulkItem, selectedBulkQty)
        Win.Notify("Bulk Shop", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

TabRoll:Button("Quick Buy: 10x Stand Arrow ($10,000)", "sparkle", function()
    task.spawn(function()
        local ok, msg = buyBulkItem("Stand Arrow", 10, 1000)
        Win.Notify("Bulk Shop", msg, ok and T.Mint or T.Yellow)
    end)
end)

TabRoll:Button("Quick Buy: 10x Rokakaka ($10,000)", "sparkle", function()
    task.spawn(function()
        local ok, msg = buyBulkItem("Rokakaka", 10, 1000)
        Win.Notify("Bulk Shop", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabRoll:Button("Quick Buy: 1x Enhanced Arrow ($30,000)", "sparkle", function()
    task.spawn(function()
        local ok, msg = buyBulkItem("Enhanced Arrow", 1, 30000)
        Win.Notify("Bulk Shop", msg, ok and T.Mint or T.Yellow)
    end)
end)

-- ====================================================================
-- TAB 4: QUICK STAND STORAGE SWITCHER (1-CLICK + ALT+1..6 HOTKEYS)
-- ====================================================================
local storeHero = TabStore:Custom(60, true)
local storeHeroTitle = mkLabel(storeHero, "Equipped: --  |  Trait: --", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local storeHeroSub = mkLabel(storeHero, "Instant Swap from anywhere! Hotkeys: [Alt + 1..6]", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function() storeHeroTitle.TextColor3 = T.Accent2 end)

TabStore:Section("INSTANT STAND SWITCHER")
TabStore:Toggle("Enable Quick Swap Hotkeys  [Alt + 1..6]", CFG.QuickSwapKeys, function(v)
    CFG.QuickSwapKeys = v
    saveConfig()
end)
TabStore:Button("Store Current Stand into First Empty Slot", "layers", function()
    local emptyIdx = findEmptySlot()
    if not emptyIdx then
        Win.Notify("Storage Full", "No empty Stand Storage slots available!", T.Rose)
        return
    end
    local ok, msg = swapStandSlot(emptyIdx)
    Win.Notify("Quick Store", msg, ok and T.Mint or T.Yellow)
end, T.Accent2)

TabStore:Section("UNLOCKED STORAGE SLOTS  (CLICK TO SWAP INSTANTLY)")
local unlockedCount = getUnlockedSlots()
local slotGridRows = math.ceil(unlockedCount / 2)
local slotGrid = TabStore:Custom(slotGridRows * 68 + 8, false)
new("UIGridLayout", {
    CellSize = UDim2.new(0.5, -5, 0, 62),
    CellPadding = UDim2.fromOffset(10, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = slotGrid,
})

local RARE_TRAIT_SET = {
    ascended = true, legendary = true, buns = true, hacker = true,
    invincible = true, tragic = true, ["glass cannon"] = true, daemon = true, godly = true,
}

local slotCardRefs = {}
for i = 1, unlockedCount do
    local card = new("Frame", {
        LayoutOrder = i, BackgroundColor3 = T.Card, BorderSizePixel = 0, Parent = slotGrid,
    }, { corner(11) })
    local cStroke = stroke(T.White, 1, 0.85)
    cStroke.Parent = card

    local badge = new("TextLabel", {
        Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(54, 18),
        BackgroundColor3 = T.Dark, Font = Bold, TextSize = 9, TextColor3 = T.Accent2,
        Text = (i <= 6) and ("ALT+" .. tostring(i)) or ("SLOT " .. tostring(i)),
        BorderSizePixel = 0, Parent = card,
    }, { corner(6) })

    local stLbl = mkLabel(card, "Empty Slot", 12, T.Text, Bold, {
        Position = UDim2.fromOffset(70, 7), Size = UDim2.new(1, -142, 0, 20),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local atLbl = mkLabel(card, "Trait: None", 10, T.Sub, Medium, {
        Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -82, 0, 18),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local swapBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(60, 30), BackgroundColor3 = T.Accent,
        Font = Bold, TextSize = 11, TextColor3 = Color3.fromRGB(18, 12, 24),
        Text = "Swap", AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
    }, { corner(8) })

    swapBtn.MouseButton1Click:Connect(function()
        Win.Ripple(swapBtn)
        local ok, msg = swapStandSlot(i)
        Win.Notify("Stand Switcher", msg, ok and T.Mint or T.Yellow)
    end)

    Win.OnThemeChanged(function()
        card.BackgroundColor3 = T.Card
        badge.BackgroundColor3 = T.Dark
        badge.TextColor3 = T.Accent2
        swapBtn.BackgroundColor3 = T.Accent
    end)

    table.insert(slotCardRefs, { idx = i, card = card, stLbl = stLbl, atLbl = atLbl, swapBtn = swapBtn, cStroke = cStroke })
end

-- Alt + 1..6 Instant Hotkey Listener
local DIGIT_KEYS = {
    [Enum.KeyCode.One]   = 1,
    [Enum.KeyCode.Two]   = 2,
    [Enum.KeyCode.Three] = 3,
    [Enum.KeyCode.Four]  = 4,
    [Enum.KeyCode.Five]  = 5,
    [Enum.KeyCode.Six]   = 6,
}
track(UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe or not Alive or not CFG.QuickSwapKeys then return end
    local slotIdx = DIGIT_KEYS[inp.KeyCode]
    if slotIdx and (UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)) then
        if slotIdx <= getUnlockedSlots() then
            local ok, msg = swapStandSlot(slotIdx)
            if not Win.IsStealthHidden() then
                Win.Notify("Quick Swap [Alt+" .. tostring(slotIdx) .. "]", msg, ok and T.Mint or T.Yellow)
            end
        end
    end
end))

-- ====================================================================
-- TAB 5: TELEPORTS (OFFICIAL SERVER TRAVEL + NPCS) & QOL
-- ====================================================================
local selectedTP = "QOL:area_central"
local function buildTPOptions()
    local opts = {}
    local function addOpt(val, lbl)
        table.insert(opts, { value = val, label = lbl })
    end
    -- Official Server Fast Travel (All 8 Leveling Zones + Dungeon NPCs!)
    for _, z in ipairs(ZONES) do
        addOpt("QOL:" .. z.travelId, string.format("Zone | %s (Lv.%d-%d)", z.name, z.minLv, z.maxLv))
    end
    addOpt("QOL:training_dummies",         "Zone | Training Dummies (Safezone)")
    addOpt("QOL:npc_trevle0ck",            "Dungeon | Lv.15 Quest (trevle0ck)")
    addOpt("QOL:npc_santx",                "Dungeon | Lv.40 Quest (Santx)")
    addOpt("QOL:npc_pzaod11",              "Dungeon | Lv.80 Quest (Pzaod11)")
    addOpt("QOL:npc_wansleykoru",          "Dungeon | Lv.100 Quest (Wansleykoru)")
    addOpt("QOL:npc_visionxiy",            "Dungeon | Lv.200 Quest (VisionXIY)")
    addOpt("NPC:Slayer Broker",            "NPC | Slayer Broker (Slayer Contracts)")
    addOpt("WS:Stand Storage",             "Zone | Stand Storage")
    addOpt("WS:Bulkshop",                  "Shop | Bulk Shop NPC (Buy 1x-50x Items)")
    addOpt("WS:lvl1shopitems",             "Shop | Level 1 Shop (Arrows & Rokas)")
    addOpt("WS:lvl200shopitems",           "Shop | Level 200 Shop (Enhanced & Req)")
    addOpt("NPC:Gamemodes Teleporter",     "NPC | Gamemodes Teleporter")
    addOpt("WS:DimensionExchangeStall",    "Zone | Dimension Exchange Stall")
    addOpt("WS:GangHideoutContact",        "Zone | Gang Hideout Contact")
    addOpt("WS:TimeFractureTrialTerminal", "Event | Time Fracture Trial Terminal")
    addOpt("NPC:Funny Valentine",          "NPC | Funny Valentine")
    addOpt("MAP:Sanctum Portal",           "Zone | Sanctum Portal")
    return opts
end

local function resolveTPCFrame(key)
    local kind, name = string.match(tostring(key or ""), "^([^:]+):(.+)$")
    local target = nil
    if kind == "NPC" then
        local npcs = WS:FindFirstChild("Map") and WS.Map:FindFirstChild("NPCs")
        target = npcs and npcs:FindFirstChild(name)
    elseif kind == "MAP" then
        local mp = WS:FindFirstChild("Map")
        target = mp and mp:FindFirstChild(name)
    elseif kind == "WS" then
        target = WS:FindFirstChild(name)
    end
    if not target then return nil end
    if target:IsA("BasePart") then return target.CFrame * CFrame.new(0, 3, -4) end
    local p = target:FindFirstChild("HumanoidRootPart") or target:FindFirstChild("Head") or target:FindFirstChildWhichIsA("BasePart", true)
    if p then return p.CFrame * CFrame.new(0, 3, -4) end
    return nil
end

TabTP:Section("FAST TRAVEL (ALL 8 ZONES & NPCS)")
TabTP:Dropdown("Destination", buildTPOptions(), "QOL:area_central", function(v)
    selectedTP = tostring(v)
end)
TabTP:Button("Teleport to Selected Location", "pin", function()
    local qolDest = string.match(selectedTP, "^QOL:(.+)$")
    if qolDest then
        task.spawn(function()
            local fb = nil
            for _, z in ipairs(ZONES) do
                if z.travelId == qolDest then fb = z.fallback; break end
            end
            if not fb and DUNGEON_BY_ID[qolDest] then
                fb = DUNGEON_BY_ID[qolDest].pos + Vector3.new(0, 1.5, 4)
            end
            local ok, msg = travelToDest(qolDest, fb)
            Win.Notify("Fast Travel", msg, ok and T.Mint or T.Yellow)
        end)
        return
    end
    local cf = resolveTPCFrame(selectedTP)
    if cf and safeTP(cf) then
        Win.Notify("Teleported", "Arrived at " .. tostring(selectedTP), T.Mint)
    else
        Win.Notify("Teleport", "Location not streamed yet (move closer or wait)", T.Yellow)
    end
end, T.Accent)

TabTP:Section("CASH, EVENTS, FPS BOOSTER & QOL")
TabTP:Button("Sell All Trash Items (Ketchup / Masks / Cameras)", "sparkle", function()
    local ok, msg = sellAllTrash()
    Win.Notify("Sell Trash", msg, ok and T.Mint or T.Yellow)
end, T.Accent)
TabTP:Button("Claim Advent Calendar Rewards", "sparkle", function()
    local adv = ReplicatedStorage:FindFirstChild("AdventCalendar")
    local req = adv and adv:FindFirstChild("Request")
    if req and req:IsA("RemoteFunction") then
        task.spawn(function()
            local claimed = 0
            for day = 1, 25 do
                local ok, res = pcall(function() return req:InvokeServer("Claim", day) end)
                if ok and res == true then claimed = claimed + 1 end
                task.wait(0.05)
            end
            Win.Notify("Advent Calendar", claimed > 0 and ("Claimed " .. tostring(claimed) .. " rewards!") or "Checked Advent Calendar (none pending)", T.Mint)
        end)
    else
        Win.Notify("Advent Calendar", "AdventCalendar remote not found", T.Yellow)
    end
end, T.Accent2)

local origShadows = Lighting.GlobalShadows
local function applyFPSBoost(mode)
    local m = tostring(mode or "OFF")
    local d = LP:FindFirstChild("Data")
    local lowFx = d and d:FindFirstChild("LowFXMode")
    if m == "OFF" then
        pcall(function() Lighting.GlobalShadows = origShadows end)
        if lowFx and lowFx:IsA("BoolValue") then pcall(function() lowFx.Value = false end) end
        local mapF = WS:FindFirstChild("Map")
        local snow = mapF and mapF:FindFirstChild("Snowfall")
        if snow then
            for _, x in ipairs(snow:GetDescendants()) do
                if x:IsA("ParticleEmitter") then x.Enabled = true end
            end
        end
        return
    end

    -- BALANCED + ULTRA: Game LowFXMode + No Shadows + No Snowfall + No Heavy PostFX
    if lowFx and lowFx:IsA("BoolValue") then pcall(function() lowFx.Value = true end) end
    pcall(function() Lighting.GlobalShadows = false end)
    for _, eff in ipairs(Lighting:GetChildren()) do
        if eff:IsA("BloomEffect") or eff:IsA("SunRaysEffect") or eff:IsA("DepthOfFieldEffect") or eff:IsA("BlurEffect") then
            eff.Enabled = false
        end
    end
    local mapF = WS:FindFirstChild("Map")
    local snow = mapF and mapF:FindFirstChild("Snowfall")
    if snow then
        for _, x in ipairs(snow:GetDescendants()) do
            if x:IsA("ParticleEmitter") or x:IsA("Beam") or x:IsA("Trail") then
                x.Enabled = false
            elseif x:IsA("BasePart") then
                x.Transparency = 1
            end
        end
    end

    if m == "ULTRA" then
        pcall(function()
            local rs = settings():FindFirstChild("Rendering")
            if rs then rs.QualityLevel = Enum.QualityLevel.Level01 end
        end)
        task.spawn(function()
            if mapF then
                for _, x in ipairs(mapF:GetDescendants()) do
                    if x:IsA("ParticleEmitter") or x:IsA("Trail") or x:IsA("Beam") or x:IsA("Fire") or x:IsA("Smoke") or x:IsA("Sparkles") then
                        x.Enabled = false
                    elseif x:IsA("BasePart") then
                        x.CastShadow = false
                        x.Material = Enum.Material.SmoothPlastic
                        x.Reflectance = 0
                    elseif x:IsA("Decal") or x:IsA("Texture") then
                        x.Transparency = 1
                    end
                end
            end
            for _, c in ipairs(WS:GetChildren()) do
                if c.Name == "BIG SNO PILE" or c.Name == "sno bush" or c.Name == "sno mem" then
                    for _, p in ipairs(c:GetDescendants()) do
                        if p:IsA("BasePart") then p.CastShadow = false; p.Material = Enum.Material.SmoothPlastic end
                    end
                end
            end
        end)
    end
end

TabTP:Dropdown("FPS Booster (Kill Snow / Shadows / VFX)", {
    { value = "OFF",      label = "Off  (Default Game Graphics)" },
    { value = "BALANCED", label = "Balanced  (LowFX + No Snow + No Shadows)" },
    { value = "ULTRA",    label = "Ultra Potato  (Max FPS + SmoothPlastic)" },
}, CFG.FPSBoostMode, function(v)
    CFG.FPSBoostMode = tostring(v)
    applyFPSBoost(CFG.FPSBoostMode)
    saveConfig()
    Win.Notify("FPS Booster", "Mode set to " .. CFG.FPSBoostMode, T.Mint)
end)
if CFG.FPSBoostMode ~= "OFF" then task.defer(function() applyFPSBoost(CFG.FPSBoostMode) end) end

TabTP:Toggle("Anti-AFK Shield (Prevent 20m Kick)", CFG.AntiAFK, function(v) CFG.AntiAFK = v; saveConfig() end)
local function applyBlurShake(v)
    local d = LP:FindFirstChild("Data")
    local cs = d and d:FindFirstChild("CameraShakeEnabled")
    if cs and cs:IsA("BoolValue") then pcall(function() cs.Value = not v end) end
    local bl = d and d:FindFirstChild("BlurEnabled")
    if bl and bl:IsA("BoolValue") then pcall(function() bl.Value = not v end) end
    for _, eff in ipairs(Lighting:GetChildren()) do
        if eff:IsA("BlurEffect") then eff.Enabled = not v end
    end
end
TabTP:Toggle("Disable Blur & Camera Shake", CFG.NoBlurShake, function(v)
    CFG.NoBlurShake = v
    applyBlurShake(v)
    saveConfig()
end)
if CFG.NoBlurShake then applyBlurShake(true) end

TabTP:Button("Reset Saved Config to Defaults", "gear", function()
    if delfile and isfile and isfile(CFG_FILE) then pcall(delfile, CFG_FILE) end
    Win.Notify("Config Cleared", "Deleted saved config. Reload script to apply defaults.", T.Yellow)
end)

-- ====================================================================
-- TAB 5: KUROMI VELVET THEMES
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

-- ====================================================================
-- ENGINE 1: READ-ONLY ESP OVERLAY + CHAMS + CAMERA/FLOOR X-RAY
-- ====================================================================
local espParent = (gethui and gethui()) or game:GetService("CoreGui")
local espFolder = Instance.new("Folder")
espFolder.Name = "KoYoX_SU_ESP"
espFolder.Parent = espParent

local espCache = {}
local origOcclusionMode = LP.DevCameraOcclusionMode
local xraySavedParts = {}
local floorXRayApplied = false

local function setFloorXRay(enabled)
    if enabled then
        if floorXRayApplied then return end
        floorXRayApplied = true
        local mapF = WS:FindFirstChild("Map")
        if mapF then
            for _, d in ipairs(mapF:GetDescendants()) do
                if d:IsA("BasePart") and d.Transparency < 0.55 and d.Size.Magnitude >= 8 then
                    xraySavedParts[d] = d.LocalTransparencyModifier
                    d.LocalTransparencyModifier = 0.65
                end
            end
        end
    else
        if not floorXRayApplied then return end
        floorXRayApplied = false
        for part, origMod in pairs(xraySavedParts) do
            if part and part.Parent then
                pcall(function() part.LocalTransparencyModifier = origMod end)
            end
        end
        table.clear(xraySavedParts)
    end
end

local function clearAllESP()
    for inst, data in pairs(espCache) do
        if data.bb then pcall(function() data.bb:Destroy() end) end
        if data.hl then pcall(function() data.hl:Destroy() end) end
        espCache[inst] = nil
    end
end

local activeHLCount = 0
local MAX_HIGHLIGHTS = 8

local function ensureESP(inst, adornee, text, col, wantHighlight, hlTarget, hpRatio)
    local rec = espCache[inst]
    if not rec or not rec.bb or not rec.bb.Parent then
        local bb = Instance.new("BillboardGui")
        bb.Name = "Tag"
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(150, 26)
        bb.StudsOffset = Vector3.new(0, 3.0, 0)
        bb.Adornee = adornee
        bb.Parent = espFolder

        -- Clean floating name text (NO background box, NO border!)
        local lbl = new("TextLabel", {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            Font = Bold, TextSize = 11,
            TextColor3 = col,
            TextStrokeColor3 = Color3.fromRGB(10, 8, 16),
            TextStrokeTransparency = 0.25,
            Text = text,
            BorderSizePixel = 0,
            Parent = bb,
        })

        -- Slim floating HP bar (shown only for mobs/players with hpRatio)
        local hpBg = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 18),
            Size = UDim2.fromOffset(58, 4),
            BackgroundColor3 = Color3.fromRGB(14, 10, 20),
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            Visible = false,
            Parent = bb,
        }, { corner(2) })

        local hpFill = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = T.Mint,
            BorderSizePixel = 0,
            Parent = hpBg,
        }, { corner(2) })

        rec = { bb = bb, lbl = lbl, hpBg = hpBg, hpFill = hpFill, hl = nil }
        espCache[inst] = rec
    else
        rec.bb.Adornee = adornee
        rec.lbl.Text = text
        rec.lbl.TextColor3 = col
    end

    if type(hpRatio) == "number" then
        local pct = math.clamp(hpRatio, 0, 1)
        rec.hpBg.Visible = true
        rec.hpFill.Size = UDim2.fromScale(pct, 1)
        if pct > 0.6 then
            rec.hpFill.BackgroundColor3 = Color3.fromRGB(134, 240, 196)
        elseif pct > 0.3 then
            rec.hpFill.BackgroundColor3 = Color3.fromRGB(255, 224, 130)
        else
            rec.hpFill.BackgroundColor3 = Color3.fromRGB(255, 122, 156)
        end
    else
        rec.hpBg.Visible = false
    end

    local allowHL = wantHighlight and CFG.ChamsOutline and hlTarget and (activeHLCount < MAX_HIGHLIGHTS)
    if allowHL then
        activeHLCount = activeHLCount + 1
        if not rec.hl or not rec.hl.Parent then
            local hl = Instance.new("Highlight")
            hl.Name = "Chams"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = col
            hl.FillTransparency = 0.72
            hl.OutlineColor = col
            hl.OutlineTransparency = 0.08
            hl.Adornee = hlTarget
            hl.Parent = espFolder
            rec.hl = hl
        else
            rec.hl.Adornee = hlTarget
            rec.hl.FillColor = col
            rec.hl.OutlineColor = col
        end
    elseif rec.hl then
        pcall(function() rec.hl:Destroy() end)
        rec.hl = nil
    end

    rec.seen = true
end

-- Boss & Krampus Live Event Listeners (Anti-Spam Filtered + 60s Cooldown)
do
    local lastBossAlert = 0
    local lastKrampusAlert = 0
    local ev = ReplicatedStorage:FindFirstChild("Events")
    local ba = ev and ev:FindFirstChild("BossAnnouncement")
    if ba and ba:IsA("RemoteEvent") then
        track(ba.OnClientEvent:Connect(function(a, b)
            local now = os.clock()
            if CFG.BossAlerts and not Win.IsStealthHidden() and (now - lastBossAlert) >= 60 then
                lastBossAlert = now
                Win.Notify("BOSS SPAWNED!", tostring(a or b or "A Boss has appeared!"), T.Rose)
            end
        end))
    end
    local kr = ReplicatedStorage:FindFirstChild("KrampusEvent")
    local sig = kr and kr:FindFirstChild("Signal")
    if sig and sig:IsA("RemoteEvent") then
        track(sig.OnClientEvent:Connect(function(a)
            local msgLo = string.lower(tostring(a or ""))
            -- Ignore per-attack combat VFX signals (Warn / Cast / Hit / FX / Swing)
            if not (string.find(msgLo, "spawn", 1, true) or string.find(msgLo, "start", 1, true) or string.find(msgLo, "appear", 1, true)) then
                return
            end
            local now = os.clock()
            if CFG.BossAlerts and not Win.IsStealthHidden() and (now - lastKrampusAlert) >= 60 then
                lastKrampusAlert = now
                Win.Notify("KRAMPUS SPAWNED!", tostring(a or "Krampus Encounter active!"), T.Yellow)
            end
        end))
    end
end

-- ====================================================================
-- ENGINE 2: MULTI-ZONE ZERO-WAIT PVE FARM + AUTO SLAYER + RETREAT
-- ====================================================================
local function getActiveRotationZones()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    local list = {}
    if CFG.TargetMode == "AUTO_ROTATE" then
        -- Pick highest unlocked zone + second-highest unlocked zone for zero-wait rotation!
        local bestIdx = 1
        for i, z in ipairs(ZONES) do
            if myLv >= z.minLv then bestIdx = i end
        end
        table.insert(list, ZONES[bestIdx])
        if bestIdx > 1 then
            table.insert(list, ZONES[bestIdx - 1])
        end
        return list
    elseif CFG.TargetMode == "MULTI_ZONES" then
        for i = #ZONES, 1, -1 do
            local z = ZONES[i]
            if CFG.SelectedZones[z.id] == true then
                table.insert(list, z)
            end
        end
        if #list == 0 then table.insert(list, ZONES[1]) end
        return list
    end
    local tierMap = {
        TIER_1 = "main_streets", TIER_25 = "central", TIER_100 = "jungle",
        TIER_200 = "backstreets", TIER_350 = "sewers", TIER_500 = "caves",
        TIER_650 = "dimension", TIER_800 = "ova",
    }
    local tid = tierMap[CFG.TargetMode]
    if tid and ZONE_BY_ID[tid] then return { ZONE_BY_ID[tid] } end
    return {}
end

local currentZoneIdx = 1
local currentZoneName = "Auto"
local lastFoundMobAt = os.clock()
local lastZoneHopAt  = 0
local skippedMobs    = {} -- [mobInstance] = expireOsClock

local function isRealPlayerNearby(radius)
    local _, myHrp = getChar()
    if not myHrp then return false end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local pHrp = p.Character:FindFirstChild("HumanoidRootPart")
            if pHrp and (pHrp.Position - myHrp.Position).Magnitude <= radius then
                return true, p.DisplayName
            end
        end
    end
    return false
end

local function isInDungeonOrRaid()
    local ch, _, hum = getChar()
    if not ch or not hum or hum.Health <= 0 then return false end
    if ch:GetAttribute("InDungeon") == true then return true end
    local rid = ch:GetAttribute("DungeonRunId")
    if rid ~= nil and tostring(rid) ~= "" then return true end
    local idv = ch:FindFirstChild("InDungeon")
    if idv and idv:IsA("BoolValue") and idv.Value == true then return true end
    if game.PlaceId ~= 134860264068285 then return true end -- Tower / SBR sub-place!
    return false
end

local function isCombatEngineActive()
    if os.clock() < respawnProtectUntil then return false end
    local inDung = isInDungeonOrRaid()
    -- Pause dungeon combat for 4s right after DungeonClear fires so server returns us cleanly with zero stray hits!
    if inDung and RSTATE.clearedAt > 0 and (os.clock() - RSTATE.clearedAt) < 4.0 then
        return false
    end
    if CFG.AutoFarm then return true end
    if CFG.AutoSlayerBossFarm and not inDung then return true end
    if (CFG.AutoDungeonLoop or CFG.RaidCombatMode) and inDung then
        return true
    end
    return false
end

local function isDummyModel(m)
    local lo = string.lower(tostring(m.Name or ""))
    return string.find(lo, "dummy", 1, true) ~= nil
end

local function isBossOrSlayerMob(m)
    if not m then return false end
    if m:GetAttribute("AreaHuntBoss") == true then return true end
    if m:GetAttribute("SlayerBoss") == true or m:GetAttribute("SlayerContract") ~= nil or m:GetAttribute("ContractId") ~= nil or m:GetAttribute("SlayerOwner") ~= nil then
        return true
    end
    local lo = string.lower(tostring(m:GetAttribute("AreaHuntDisplayName") or m.Name or ""))
    if string.find(lo, "boss", 1, true) or string.find(lo, "captain", 1, true) or string.find(lo, "krampus", 1, true)
        or string.find(lo, "dio ova", 1, true) or string.find(lo, "jotaro ova", 1, true)
        or string.find(lo, "sentinel", 1, true) or string.find(lo, "slayer", 1, true) then
        return true
    end
    -- Any non-AreaHuntEnemy living hostile NPC (e.g., summoned Slayer Miniboss)
    if m:GetAttribute("AreaHuntEnemy") ~= true and m:FindFirstChildOfClass("Humanoid") then
        return true
    end
    return false
end

local function findAliveBossMob()
    local _, myHrp = getChar()
    if not myHrp then return nil end
    local now = os.clock()
    local best, bestScore = nil, math.huge

    -- 1. Official SlayerClient CollectionService tag ("SlayerBoss") - prioritized FIRST!
    local okTag, tagged = pcall(function() return CollectionService:GetTagged("SlayerBoss") end)
    if okTag and type(tagged) == "table" then
        for _, m in ipairs(tagged) do
            local skipUntil = skippedMobs[m]
            if (not skipUntil or now >= skipUntil) and m and m.Parent and not Players:GetPlayerFromCharacter(m) then
                local hum = m:FindFirstChildOfClass("Humanoid")
                local hrp = m:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local d = (hrp.Position - myHrp.Position).Magnitude
                    local isMine = (RSTATE.slayerEncounterId ~= nil and m:GetAttribute("SlayerEncounterId") == RSTATE.slayerEncounterId)
                    local sc = d - (isMine and 100000 or 20000)
                    if sc < bestScore then bestScore = sc; best = m end
                end
            end
        end
    end
    if best then return best end

    -- 2. Fallback scan in Workspace.Living for District / OVA / Slayer bosses
    local liv = WS:FindFirstChild("Living")
    if not liv then return nil end
    for _, m in ipairs(liv:GetChildren()) do
        local skipUntil = skippedMobs[m]
        if (not skipUntil or now >= skipUntil) and not Players:GetPlayerFromCharacter(m) and not isDummyModel(m) then
            if isBossOrSlayerMob(m) then
                local hum = m:FindFirstChildOfClass("Humanoid")
                local hrp = m:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local d = (hrp.Position - myHrp.Position).Magnitude
                    if d < bestScore then bestScore = d; best = m end
                end
            end
        end
    end
    return best
end

local function getSlayerCooldowns()
    local raw = readDataVal("CharacterStories", "")
    if type(raw) ~= "string" or raw == "" then return {} end
    local ok, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
    if ok and type(tbl) == "table" and type(tbl.SlayerContracts) == "table" and type(tbl.SlayerContracts.Cooldowns) == "table" then
        return tbl.SlayerContracts.Cooldowns
    end
    return {}
end

local function pickReadySlayerDistrict()
    local myLv = tonumber(readDataVal("Level", 1)) or 1
    local cds = getSlayerCooldowns()
    local nowUnix = os.time()

    -- Check highest unlocked SELECTED Slayer Boss districts first!
    local anySelected = false
    for i = #ZONES, 1, -1 do
        local z = ZONES[i]
        if CFG.SelectedSlayers[z.id] == true then
            anySelected = true
            if myLv >= z.minLv then
                local expT = tonumber(cds[z.id]) or 0
                if nowUnix >= expT then
                    return z.id
                end
            end
        end
    end
    if not anySelected then
        local expT = tonumber(cds[CFG.SlayerDistrict]) or 0
        if nowUnix >= expT then return CFG.SlayerDistrict end
    end
    return nil
end

local function isMyMainMapDungeon()
    local ch = LP.Character
    if not ch then return false end
    if ch:GetAttribute("InDungeon") == true then return true end
    local rid = ch:GetAttribute("DungeonRunId")
    if rid ~= nil and tostring(rid) ~= "" then return true end
    local idv = ch:FindFirstChild("InDungeon")
    if idv and idv:IsA("BoolValue") and idv.Value == true then return true end
    return false
end

local function getMyDungeonRunId()
    local ch = LP.Character
    if not ch then return nil end
    local rid = ch:GetAttribute("DungeonRunId")
    if rid ~= nil and tostring(rid) ~= "" then return tostring(rid) end
    return nil
end

local function isValidTargetForCurrentMode(mob)
    if not mob or not mob.Parent then return false end
    if isMyMainMapDungeon() then
        -- STRICT DUNGEON ISOLATION: NEVER attack normal Main-Map mobs or another player's dungeon!
        if mob:GetAttribute("AreaHuntEnemy") == true then return false end
        local myRunId = getMyDungeonRunId()
        if myRunId then
            return tostring(mob:GetAttribute("DungeonRunId") or "") == myRunId
        end
        -- Fallback if a dungeon lacks DungeonRunId: never target training dummies or normal map mobs
        return not isDummyModel(mob) and mob:GetAttribute("TuskTrainingTarget") ~= true
    end
    return true
end

local function isDungeonBossModel(m)
    if not m then return false end
    if m:GetAttribute("TuskProtectedBoss") == true or m:GetAttribute("AreaHuntBoss") == true then return true end
    local profLo = string.lower(tostring(m:GetAttribute("EnemyAIProfile") or ""))
    if string.find(profLo, "boss", 1, true) then return true end
    local dnLo = string.lower(tostring(m:GetAttribute("AreaHuntDisplayName") or m.Name or ""))
    if string.find(dnLo, "boss", 1, true) then return true end
    -- Also match DungeonStart objective target name (e.g. "Defeat Dio" / "Defeat Jotaro")
    local objTarget = string.match(string.lower(tostring(RSTATE.objective or "")), "defeat%s+([%w%s]+)")
    if objTarget and #objTarget >= 3 then
        objTarget = string.gsub(objTarget, "%s+$", "")
        if string.find(dnLo, objTarget, 1, true) or string.find(profLo, objTarget, 1, true) then
            return true
        end
    end
    return false
end

local function pickBestMob()
    local ch, myHrp = getChar()
    if not ch or not myHrp then return nil end

    local inMainDung = isMyMainMapDungeon()
    local myRunId    = getMyDungeonRunId()
    local inSubPlace = (game.PlaceId ~= 134860264068285)
    local inRaid     = inMainDung or inSubPlace or CFG.RaidCombatMode

    -- If Auto Slayer Boss Farm is ON (and NOT inside a Dungeon/Raid), hunt Slayer Bosses!
    if CFG.AutoSlayerBossFarm and not inMainDung and not inSubPlace then
        return findAliveBossMob()
    end

    local now = os.clock()
    local mode = CFG.TargetMode
    local exactName = string.match(mode, "^NAME:(.+)$")
    local rotZones = getActiveRotationZones()
    local allowedAreas = {}
    for _, z in ipairs(rotZones) do allowedAreas[z.id] = true end

    local containers = {}
    for _, fn in ipairs({ "Living", "Enemies", "Mobs", "DungeonEnemies", "RaidEnemies", "TowerEnemies" }) do
        local f = WS:FindFirstChild(fn)
        if f then table.insert(containers, f) end
    end
    if #containers == 0 then return nil end

    local candidates = {}
    for _, liv in ipairs(containers) do
        for _, m in ipairs(liv:GetChildren()) do
            local skipUntil = skippedMobs[m]
            if skipUntil and now < skipUntil then
                -- Temporarily skip stuck mob
            elseif not Players:GetPlayerFromCharacter(m) and not isDummyModel(m) and m:GetAttribute("TuskTrainingTarget") ~= true then
                local isAreaEnemy = (m:GetAttribute("AreaHuntEnemy") == true)
                local mobRunId = m:GetAttribute("DungeonRunId")

                -- STRICT DUNGEON FILTER: inside a Main-Map Dungeon, ONLY match mobs from OUR exact DungeonRunId!
                local allowedByContext = false
                if inMainDung then
                    if not isAreaEnemy then
                        if myRunId then
                            allowedByContext = (tostring(mobRunId or "") == myRunId)
                        else
                            allowedByContext = true
                        end
                    end
                elseif inSubPlace then
                    allowedByContext = true
                else
                    -- Outside a Dungeon/Tower: ONLY target Main-Map AreaHuntEnemy mobs (and NEVER other players' DungeonRunId rooms!)
                    allowedByContext = isAreaEnemy and (mobRunId == nil)
                end

                if allowedByContext then
                    if skipUntil then skippedMobs[m] = nil end
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    local hrp = m:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        local mlv = tonumber(m:GetAttribute("EnemyLevel") or m:GetAttribute("AreaHuntLevel")) or 0
                        local dn  = tostring(m:GetAttribute("AreaHuntDisplayName") or m.Name)
                        local aid = tostring(m:GetAttribute("AreaHuntAreaId") or "")
                        local isBoss = isDungeonBossModel(m)

                        local match = false
                        if inMainDung or inSubPlace or CFG.RaidCombatMode then
                            match = true
                        elseif exactName then
                            match = (dn == exactName)
                        elseif mode == "AUTO_ROTATE" or mode == "MULTI_ZONES" then
                            if allowedAreas[aid] then
                                match = true
                            elseif isBoss and CFG.PrioritizeBoss then
                                match = true
                            else
                                for _, z in ipairs(rotZones) do
                                    if mlv >= z.minLv and mlv <= z.maxLv then match = true; break end
                                end
                            end
                        elseif mode == "TIER_1" then match = (aid == "main_streets" or mlv <= 24)
                        elseif mode == "TIER_25" then match = (aid == "central" or (mlv >= 25 and mlv <= 99))
                        elseif mode == "TIER_100" then match = (aid == "jungle" or (mlv >= 100 and mlv <= 199))
                        elseif mode == "TIER_200" then match = (aid == "backstreets" or (mlv >= 200 and mlv <= 349))
                        elseif mode == "TIER_350" then match = (aid == "sewers" or (mlv >= 350 and mlv <= 499))
                        elseif mode == "TIER_500" then match = (aid == "caves" or (mlv >= 500 and mlv <= 649))
                        elseif mode == "TIER_650" then match = (aid == "dimension" or (mlv >= 650 and mlv <= 799))
                        elseif mode == "TIER_800" then match = (aid == "ova" or mlv >= 800)
                        elseif mode == "BOSSES" then match = isBoss
                        else match = true end

                        if match then
                            table.insert(candidates, { mob = m, pos = hrp.Position, isBoss = isBoss })
                        end
                    end
                end
            end
        end
    end

    if #candidates == 0 then return nil end

    -- In Raid/Dungeon: NEVER skip the last enemy in a wave (must clear all to advance wave!)
    local minPack = inRaid and 1 or math.max(1, math.floor(tonumber(CFG.MinClusterSize) or 1))
    local best, bestScore = nil, math.huge
    for _, c in ipairs(candidates) do
        local packCount = 0
        for _, other in ipairs(candidates) do
            if (other.pos - c.pos).Magnitude <= 30 then
                packCount = packCount + 1
            end
        end

        if c.isBoss or packCount >= minPack then
            local dist = (c.pos - myHrp.Position).Magnitude
            local score = dist - (packCount * 22)
            if c.isBoss and ((inMainDung and CFG.DungeonBossRush) or (inSubPlace and CFG.DungeonBossRush) or CFG.PrioritizeBoss) then
                score = score - 500000
            end
            if score < bestScore then
                bestScore = score
                best = c.mob
            end
        end
    end
    return best
end

local activeTarget = nil
local targetWatchHP = nil
local targetWatchTime = 0

-- CharacterAdded Respawn Protection (identical to Better_StandupRight: clean reset + 2.5s cooldown!)
track(LP.CharacterAdded:Connect(function()
    respawnProtectUntil = os.clock() + 2.5
    activeTarget = nil
    targetWatchHP = nil
    isRetreating = false
    RSTATE.arriving = false
    RSTATE.objective = ""
    -- If user died during a 1-shot dungeon (AutoDungeonLoop OFF), cleanly disable RaidCombatMode too!
    if not CFG.AutoDungeonLoop and CFG.RaidCombatMode then
        CFG.RaidCombatMode = false
        if raidCombatToggle and raidCombatToggle.Set then pcall(raidCombatToggle.Set, false) end
    end
end))

-- Auto Dungeon Loop (Auto Enter -> Auto Clear All Waves -> Auto Re-Enter Selected Dungeons!)
task.spawn(function()
    local dungRotIdx = 0
    local lastEnterTryAt = 0
    while Alive do
        if CFG.AutoDungeonLoop and not isRetreating and not isBusyTask and os.clock() >= respawnProtectUntil then
            if RSTATE.arriving and os.clock() > RSTATE.arriveExpire then
                RSTATE.arriving = false
            end
            if not isInDungeonOrRaid() and not RSTATE.arriving then
                local now = os.clock()
                -- Brief cooldown after DungeonClear & between attempts so server finishes returning us
                if (now - RSTATE.clearedAt) >= 2.5 and (now - lastEnterTryAt) >= 4.5 then
                    local myLv = tonumber(readDataVal("Level", 1)) or 1
                    local pool = {}
                    for i = #DUNGEONS, 1, -1 do
                        local dg = DUNGEONS[i]
                        if CFG.SelectedDungeons[dg.id] == true and myLv >= dg.minLv then
                            table.insert(pool, dg)
                        end
                    end
                    if #pool == 0 and DUNGEON_BY_ID[CFG.SelectedDungeon] and myLv >= DUNGEON_BY_ID[CFG.SelectedDungeon].minLv then
                        table.insert(pool, DUNGEON_BY_ID[CFG.SelectedDungeon])
                    end
                    if #pool > 0 then
                        dungRotIdx = (dungRotIdx % #pool) + 1
                        local nextDg = pool[dungRotIdx]
                        lastEnterTryAt = now
                        currentZoneName = "Dungeon: " .. nextDg.npc
                        local okE, msgE = enterDungeon(nextDg.id, true)
                        if not okE and not Win.IsStealthHidden() then
                            Win.Notify("Dungeon Loop", msgE, T.Yellow)
                        end
                    end
                end
            else
                CFG.RaidCombatMode = true
                if RSTATE.objective ~= "" then
                    currentZoneName = "Dungeon: " .. RSTATE.objective
                end
            end
        end
        task.wait(0.6)
    end
end)

-- Auto Slayer Boss Farm Loop (Summon at Mara Voss -> Travel to Boss Zone -> Kill -> Rotate Next District!)
task.spawn(function()
    local lastBossSummonAt = 0
    while Alive do
        if CFG.AutoSlayerBossFarm and not CFG.AutoDungeonLoop and not isRetreating and not isBusyTask and not isInDungeonOrRaid() then
            local aliveBoss = findAliveBossMob()
            if aliveBoss then
                activeTarget = aliveBoss
                local dn = tostring(aliveBoss:GetAttribute("AreaHuntDisplayName") or aliveBoss.Name)
                currentZoneName = "BOSS: " .. dn
            else
                local now = os.clock()
                if (now - lastBossSummonAt) >= 8.0 then
                    local readyDist = pickReadySlayerDistrict()
                    if readyDist then
                        lastBossSummonAt = now
                        currentZoneName = "Summoning " .. readyDist
                        local ok = summonSlayerBoss(readyDist, false)
                        if ok then
                            local z = ZONE_BY_ID[readyDist]
                            if z then
                                currentZoneName = "Boss: " .. z.name
                                isBusyTask = true
                                pcall(travelToDest, z.travelId, z.fallback)
                                task.wait(1.0)
                                isBusyTask = false
                            end
                        end
                    end
                end
            end
        end
        task.wait(0.6)
    end
end)

-- Zero-Wait Multi-Zone Hopper & Auto Slayer Miniboss Loop (paused inside Raids/Dungeons & Slayer Boss Farm!)
task.spawn(function()
    local lastSlayerTry = 0
    while Alive do
        if CFG.AutoFarm and not CFG.AutoSlayerBossFarm and not isRetreating and not isBusyTask and not isInDungeonOrRaid() and not CFG.RaidCombatMode then
            local rotZones = getActiveRotationZones()
            if #rotZones > 0 then
                if activeTarget and activeTarget.Parent then
                    lastFoundMobAt = os.clock()
                    local aid = tostring(activeTarget:GetAttribute("AreaHuntAreaId") or "")
                    if ZONE_BY_ID[aid] then currentZoneName = ZONE_BY_ID[aid].name end
                else
                    local now = os.clock()
                    local waitSec = math.max(0.8, tonumber(CFG.ZoneHopDelay) or 1.2)
                    if (now - lastFoundMobAt) >= waitSec and (now - lastZoneHopAt) >= 2.2 then
                        lastZoneHopAt = now
                        currentZoneIdx = (currentZoneIdx % #rotZones) + 1
                        local nextZ = rotZones[currentZoneIdx]
                        if nextZ then
                            currentZoneName = nextZ.name
                            isBusyTask = true
                            pcall(travelToDest, nextZ.travelId, nextZ.fallback)
                            task.wait(0.65)
                            isBusyTask = false
                            lastFoundMobAt = os.clock()
                        end
                    end
                end

                -- Optional Auto Summon Slayer Miniboss (warps to Mara Voss -> opens prompt -> summons -> returns!)
                if CFG.AutoSlayer and (os.clock() - lastSlayerTry) >= 65 then
                    lastSlayerTry = os.clock()
                    local z = rotZones[math.clamp(currentZoneIdx, 1, #rotZones)]
                    if z then
                        pcall(summonSlayerBoss, z.id, true)
                    end
                end
            end
        end
        task.wait(0.4)
    end
end)

local noclipApplied = false
local lockedHoverCF = nil
local lockedTargetRef = nil
local lastMobSurfaceY = nil
local parkedAtSafeSpot = false

local SAFE_STORAGE_POS  = Vector3.new(332, 77, 2472)   -- Inside Stand Storage room (hidden, solid ground!)
local SAFE_TRAINING_POS = Vector3.new(-585, 72, -568)  -- Training Dummies Safezone (solid ground!)

local function setCharNoclip(enabled)
    local ch = LP.Character
    if not ch then return end
    for _, p in ipairs(ch:GetDescendants()) do
        if p:IsA("BasePart") then
            if enabled then
                p.CanCollide = false
            elseif p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" then
                p.CanCollide = true
            end
        end
    end
end

local function parkAtSafeSpot(myHrp)
    -- Inside a Dungeon or Tower Raid: NEVER warp outside the arena! Just stand safely on ground in place.
    if isInDungeonOrRaid() then
        if noclipApplied then
            noclipApplied = false
            setCharNoclip(false)
            if lastMobSurfaceY and myHrp.Position.Y < (lastMobSurfaceY - 1) then
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHrp.CFrame = CFrame.new(myHrp.Position.X, lastMobSurfaceY + 3, myHrp.Position.Z)
            end
        end
        parkedAtSafeSpot = true
        return
    end

    if CFG.SafeSpotMode == "UNDERGROUND" then
        -- Stay hidden 12 studs underground (zero sky-flying, zero void drop!)
        noclipApplied = true
        setCharNoclip(true)
        local baseY = lastMobSurfaceY or myHrp.Position.Y
        local hidePos = Vector3.new(myHrp.Position.X, baseY - 12, myHrp.Position.Z)
        myHrp.AssemblyLinearVelocity = Vector3.zero
        myHrp.AssemblyAngularVelocity = Vector3.zero
        myHrp.CFrame = CFrame.new(hidePos)
        parkedAtSafeSpot = true
        return
    end

    -- Real Ground Safe Spot (Storage / Training / Custom): stand naturally with feet on floor!
    local destPos = SAFE_STORAGE_POS
    if CFG.SafeSpotMode == "TRAINING" then
        destPos = SAFE_TRAINING_POS
    elseif CFG.SafeSpotMode == "CUSTOM" and CFG.HasCustomSafe then
        destPos = Vector3.new(CFG.CustomSafeX, CFG.CustomSafeY + 1, CFG.CustomSafeZ)
    end

    if not parkedAtSafeSpot or (myHrp.Position - destPos).Magnitude > 14 then
        if noclipApplied then
            noclipApplied = false
            setCharNoclip(false)
        end
        myHrp.AssemblyLinearVelocity = Vector3.zero
        myHrp.AssemblyAngularVelocity = Vector3.zero
        myHrp.CFrame = CFrame.new(destPos)
        parkedAtSafeSpot = true
    end
end

track(RunService.Heartbeat:Connect(function()
    if not Alive or isBusyTask then return end
    if not isCombatEngineActive() then
        activeTarget = nil
        lockedHoverCF = nil
        lockedTargetRef = nil
        parkedAtSafeSpot = false
        if noclipApplied then
            -- Lift player safely back above ground before re-enabling collisions so they never fall into void!
            local _, stopHrp = getChar()
            if stopHrp and lastMobSurfaceY and stopHrp.Position.Y < (lastMobSurfaceY - 1) then
                stopHrp.AssemblyLinearVelocity = Vector3.zero
                stopHrp.AssemblyAngularVelocity = Vector3.zero
                stopHrp.CFrame = CFrame.new(stopHrp.Position.X, lastMobSurfaceY + 4, stopHrp.Position.Z)
            end
            noclipApplied = false
            setCharNoclip(false)
        end
        return
    end

    local _, myHrp, myHum = getChar()
    if not myHrp or not myHum or myHum.Health <= 0 then
        isRetreating = false
        return
    end

    -- CRITICAL: Never move HumanoidRootPart while DungeonArrivalClient is anchoring/verifying floor!
    if RSTATE.arriving and os.clock() > RSTATE.arriveExpire then
        RSTATE.arriving = false
    end
    if RSTATE.arriving or myHrp.Anchored then
        lockedHoverCF = nil
        lockedTargetRef = nil
        return
    end

    -- Low-HP Auto Retreat Shield (goes to real ground Safe Spot instead of sky!)
    if CFG.AutoRetreat and myHum.MaxHealth > 0 then
        local hpPct = (myHum.Health / myHum.MaxHealth) * 100
        if not isRetreating and hpPct <= CFG.RetreatHP then
            isRetreating = true
            parkedAtSafeSpot = false
            Win.Notify("Retreat Shield", string.format("HP %.0f%%! Resting at Safe Spot until %d%%", hpPct, CFG.ResumeHP), T.Yellow)
        elseif isRetreating and hpPct >= CFG.ResumeHP then
            isRetreating = false
            parkedAtSafeSpot = false
            Win.Notify("Retreat Shield", "HP recovered! Resuming farm", T.Mint)
        end
    else
        isRetreating = false
    end

    if isRetreating then
        parkAtSafeSpot(myHrp)
        return
    end

    -- Stealth Guard: pause movement if another real player is nearby
    if CFG.StealthPlayerGuard and isRealPlayerNearby(60) then
        if noclipApplied then noclipApplied = false; setCharNoclip(false) end
        return
    end

    if activeTarget then
        -- Immediately drop stale Main-Map target the instant we enter a Dungeon!
        if not isValidTargetForCurrentMode(activeTarget) then
            activeTarget = nil
            lockedHoverCF = nil
            lockedTargetRef = nil
            targetWatchHP = nil
        elseif isMyMainMapDungeon() and CFG.DungeonBossRush and not isDungeonBossModel(activeTarget) then
            -- If hitting a minion while the Dungeon Boss is alive, immediately rush the Boss!
            local bossNow = pickBestMob()
            if bossNow and bossNow ~= activeTarget and isDungeonBossModel(bossNow) then
                activeTarget = bossNow
                lockedHoverCF = nil
                lockedTargetRef = nil
                targetWatchHP = nil
                targetWatchTime = os.clock()
            end
        end
    end

    if activeTarget then
        local tHum = activeTarget.Parent and activeTarget:FindFirstChildOfClass("Humanoid")
        local tHrp = activeTarget.Parent and activeTarget:FindFirstChild("HumanoidRootPart")
        if not tHum or not tHrp or tHum.Health <= 0 then
            sessionKills = sessionKills + 1
            activeTarget = nil
            targetWatchHP = nil
        else
            -- 8s Anti-Stuck Watchdog: if mob HP hasn't dropped, skip & switch target!
            if targetWatchHP == nil or tHum.Health < (targetWatchHP - 0.5) then
                targetWatchHP = tHum.Health
                targetWatchTime = os.clock()
            elseif (os.clock() - targetWatchTime) >= 8.0 then
                skippedMobs[activeTarget] = os.clock() + 15
                activeTarget = nil
                targetWatchHP = nil
            end
        end
    end
    if not activeTarget then
        activeTarget = pickBestMob()
        targetWatchHP = nil
        targetWatchTime = os.clock()
    end

    local wantNoclip = (CFG.PositionMode == "BELOW" or CFG.PositionMode == "ABOVE")
    if wantNoclip then
        noclipApplied = true
        setCharNoclip(true)
    elseif noclipApplied then
        noclipApplied = false
        setCharNoclip(false)
    end

    if activeTarget then
        parkedAtSafeSpot = false
        local tHrp = activeTarget:FindFirstChild("HumanoidRootPart")
        if tHrp then
            local targetPos = tHrp.Position
            lastMobSurfaceY = targetPos.Y
            myHrp.AssemblyLinearVelocity = Vector3.zero
            myHrp.AssemblyAngularVelocity = Vector3.zero

            -- Always keep character 100% UPRIGHT (never tilt 89 deg, which breaks StandMoveService!)
            local function uprightLook(fromPos, lookAtPos)
                local flatLook = Vector3.new(lookAtPos.X, fromPos.Y, lookAtPos.Z)
                if (flatLook - fromPos).Magnitude < 0.05 then
                    return CFrame.new(fromPos)
                end
                return CFrame.lookAt(fromPos, flatLook)
            end

            if CFG.PositionMode == "CLUSTER" then
                -- Stealth Pack Farm: stay completely upright & stationary in the mob pack;
                -- only reposition if target escapes beyond AnchorDeadzone or pack dies!
                local desiredPos = (tHrp.CFrame * CFrame.new(0, CFG.HeightOffset, CFG.BehindDist)).Position
                local needSnap = (lockedTargetRef ~= activeTarget) or (lockedHoverCF == nil)
                if not needSnap and CFG.VerticalTrack ~= "ANCHOR_LOCK" then
                    local lp = lockedHoverCF.Position
                    local hDist = Vector3.new(targetPos.X - lp.X, 0, targetPos.Z - lp.Z).Magnitude
                    if hDist > CFG.AnchorDeadzone then
                        needSnap = true
                    end
                end
                if needSnap then
                    lockedHoverCF = uprightLook(desiredPos, targetPos)
                    lockedTargetRef = activeTarget
                else
                    -- Rotate smoothly in place to face mob without moving a single stud!
                    lockedHoverCF = uprightLook(lockedHoverCF.Position, targetPos)
                end
                myHrp.CFrame = lockedHoverCF
            elseif CFG.PositionMode == "ABOVE" or CFG.PositionMode == "BELOW" then
                local ySign = (CFG.PositionMode == "ABOVE") and 1 or -1
                -- Slight 0.25 X offset prevents CFrame.lookAt vertical singularity while aiming straight down/up!
                local desiredPos = Vector3.new(targetPos.X + 0.25, targetPos.Y + (ySign * CFG.VerticalDist) + CFG.HeightOffset, targetPos.Z)

                if CFG.VerticalTrack == "TIGHT_FOLLOW" then
                    lockedHoverCF = CFrame.lookAt(desiredPos, targetPos)
                    lockedTargetRef = activeTarget
                else
                    local needNewAnchor = (lockedTargetRef ~= activeTarget) or (lockedHoverCF == nil)
                    if not needNewAnchor and CFG.VerticalTrack == "ANCHOR_SMART" then
                        local lp = lockedHoverCF.Position
                        local hDist = Vector3.new(targetPos.X - lp.X, 0, targetPos.Z - lp.Z).Magnitude
                        local vDist = math.abs(desiredPos.Y - lp.Y)
                        if hDist > CFG.AnchorDeadzone or vDist > 12 then
                            needNewAnchor = true
                        end
                    end
                    if needNewAnchor then
                        lockedHoverCF = CFrame.lookAt(desiredPos, targetPos)
                        lockedTargetRef = activeTarget
                    else
                        -- Stay completely still at anchor position, only aim downward/upward at mob so hits connect 100%!
                        local lp = lockedHoverCF.Position
                        if (targetPos - lp).Magnitude > 0.2 then
                            lockedHoverCF = CFrame.lookAt(lp, targetPos)
                        end
                    end
                end
                myHrp.CFrame = lockedHoverCF
            else
                lockedHoverCF = nil
                lockedTargetRef = nil
                -- Inside a Dungeon, clamp BehindDist <= 6 studs so M1 & Barrage always connect on moving Vampires/Bosses!
                local effBehind = isMyMainMapDungeon() and math.min(CFG.BehindDist, 6) or CFG.BehindDist
                local goalPos = (tHrp.CFrame * CFrame.new(0, CFG.HeightOffset, effBehind)).Position
                myHrp.CFrame = uprightLook(goalPos, targetPos)
            end
        end
    else
        -- No active mob right now (pack cleared / waiting for respawn):
        -- Stand naturally at chosen Safe Spot (Storage / Training Safezone / Custom / Underground) - NO sky flying!
        lockedHoverCF = nil
        lockedTargetRef = nil
        parkAtSafeSpot(myHrp)
    end
end))

-- Safe Direct Character.StandEvents Combat & Full Mastery Engine
-- Uses official ReplicatedStorage.Modules.Input[Stand] config so EVERY move fires exact server args!
local UTILITY_STAND_EVENTS = {
    Summon = true, M1 = true, Block = true, Quote = true, Pose = true,
    Jump = true, Sprint = true, Dash = true, TogglePilot = true,
    TargetMode = true, PlayerTridentMode = true, Hide = true,
    RevolverMode = true,
}

local standInputCache = {}
local function getStandInputCfg(standName)
    local key = tostring(standName or "None")
    if standInputCache[key] ~= nil then
        return standInputCache[key] or nil
    end
    local mods = ReplicatedStorage:FindFirstChild("Modules")
    local inp = mods and (mods:FindFirstChild("Input") or mods:FindFirstChild("StandInputs"))
    local mod = inp and inp:FindFirstChild(key)
    if mod and mod:IsA("ModuleScript") then
        local ok, tbl = pcall(require, mod)
        if ok and type(tbl) == "table" then
            standInputCache[key] = tbl
            return tbl
        end
    end
    standInputCache[key] = false
    return nil
end

local CSTATE = {
    isBarraging   = false,
    lastBarrageAt = 0,
    lastSkillAt   = 0,
    lastRecoverAt = 0,
    nativeFalseAt = 0,
    skillNextReady = {},
    directSkillIdx = 1,
}

task.spawn(function()
    while Alive do
        if isCombatEngineActive() and activeTarget and not isRetreating and not isBusyTask and not RSTATE.arriving then
            if CFG.StealthPlayerGuard and isRealPlayerNearby(60) then
                task.wait(0.4)
            else
                local ch, myHrp, hum = getChar()
                local tHrp = activeTarget.Parent and activeTarget:FindFirstChild("HumanoidRootPart")
                if ch and myHrp and hum and hum.Health > 0 and tHrp and not myHrp.Anchored then
                    -- Only attack when target is within combat reach
                    local distToMob = (tHrp.Position - myHrp.Position).Magnitude
                    if distToMob <= 28 then
                        if ch:FindFirstChildOfClass("Tool") then
                            pcall(function() hum:UnequipTools() end)
                        end

                        local se = ch:FindFirstChild("StandEvents")
                        local standName = tostring(readDataVal("Stand", "None"))
                        local now = os.clock()

                        -- Track StandMoveServiceNativeReady: wait 2.5s before recovering so dungeon arrival never double-toggles Summon!
                        if standName ~= "None" and ch:GetAttribute("StandMoveServiceNativeReady") == false then
                            if CSTATE.nativeFalseAt == 0 then CSTATE.nativeFalseAt = now end
                            if (now - CSTATE.nativeFalseAt) >= 2.5 and (now - CSTATE.lastRecoverAt) >= 6.0 then
                                CSTATE.lastRecoverAt = now
                                CSTATE.nativeFalseAt = now
                                local sumEv = se and se:FindFirstChild("Summon")
                                if sumEv and sumEv:IsA("RemoteEvent") then
                                    pcall(function() sumEv:FireServer() end)
                                    task.wait(0.65)
                                    if ch:GetAttribute("Summoned") ~= true then
                                        pcall(function() sumEv:FireServer() end)
                                    end
                                    task.wait(0.45)
                                end
                            end
                        else
                            CSTATE.nativeFalseAt = 0
                        end

                        -- 1. Auto Summon Stand (only if Summoned ~= true AND not mid-binding!)
                        if CFG.AutoSummon and standName ~= "None" and ch:GetAttribute("Summoned") ~= true and ch:GetAttribute("StandMoveServiceBinding") ~= true then
                            local sumEv = se and se:FindFirstChild("Summon")
                            if sumEv and sumEv:IsA("RemoteEvent") then
                                pcall(function() sumEv:FireServer() end)
                            else
                                tapKey(Enum.KeyCode.Q, 0.05)
                            end
                            task.wait(0.55)
                        end

                        -- Skip firing attacks while MoveCD is actively busy (prevents StandMoveService desync!)
                        local moveBusy = (ch:GetAttribute("MoveCD") == true)
                        local sCfg = getStandInputCfg(standName)

                        -- 2. PRIORITY 1: Auto Mastery Skills FIRST (exact official InputController argument format!)
                        local firedSkill = false
                        if CFG.AutoSkills and not CSTATE.isBarraging and not moveBusy and (now - CSTATE.lastSkillAt) >= 0.35 then
                            local offensive = {}
                            if se then
                                for _, ev in ipairs(se:GetChildren()) do
                                    if ev:IsA("RemoteEvent") and not UTILITY_STAND_EVENTS[ev.Name] then
                                        local readyAt = CSTATE.skillNextReady[ev.Name] or 0
                                        if now >= readyAt then
                                            if ev.Name ~= "Barrage" or (now - CSTATE.lastBarrageAt) >= 5.0 then
                                                table.insert(offensive, ev)
                                            end
                                        end
                                    end
                                end
                            end

                            if #offensive > 0 then
                                CSTATE.directSkillIdx = ((CSTATE.directSkillIdx - 1) % #offensive) + 1
                                local chosen = offensive[CSTATE.directSkillIdx]
                                CSTATE.directSkillIdx = (CSTATE.directSkillIdx % #offensive) + 1
                                CSTATE.lastSkillAt = now
                                firedSkill = true

                                local cName = chosen.Name
                                local isHold = (cName == "Barrage") or (sCfg and type(sCfg.holdRemotes) == "table" and sCfg.holdRemotes[cName] == true)
                                local isAim  = (sCfg and type(sCfg.aimRemotes) == "table" and sCfg.aimRemotes[cName] ~= nil)
                                local isSteer = (sCfg and type(sCfg.steeringRemotes) == "table" and sCfg.steeringRemotes[cName] ~= nil)

                                if isHold then
                                    CSTATE.isBarraging = true
                                    if cName == "Barrage" then CSTATE.lastBarrageAt = now end
                                    CSTATE.skillNextReady[cName] = now + 5.5
                                    local barTarget = activeTarget
                                    pcall(function() chosen:FireServer(true) end)
                                    task.spawn(function()
                                        local startedAt = os.clock()
                                        local sawCd = (ch:GetAttribute("MoveCD") == true)
                                        while (os.clock() - startedAt) < 1.35 do
                                            if not Alive or not isCombatEngineActive() or not barTarget or not barTarget.Parent then break end
                                            local bHum = barTarget:FindFirstChildOfClass("Humanoid")
                                            if not bHum or bHum.Health <= 0 then break end
                                            local curCh = LP.Character
                                            if not curCh or curCh ~= ch then break end
                                            if curCh:GetAttribute("MoveCD") == true then
                                                sawCd = true
                                            elseif (sawCd and (os.clock() - startedAt) >= 0.35) or (not sawCd and (os.clock() - startedAt) >= 0.45) then
                                                break
                                            end
                                            task.wait(0.06)
                                        end
                                        if chosen and chosen.Parent then
                                            pcall(function() chosen:FireServer(false) end)
                                        end
                                        CSTATE.isBarraging = false
                                    end)
                                elseif isAim then
                                    CSTATE.skillNextReady[cName] = now + 2.6
                                    pcall(function() chosen:FireServer(tHrp.Position) end)
                                elseif isSteer then
                                    CSTATE.skillNextReady[cName] = now + 2.6
                                    local flat = Vector3.new(tHrp.Position.X - myHrp.Position.X, 0, tHrp.Position.Z - myHrp.Position.Z)
                                    local dir = (flat.Magnitude > 0.05) and flat.Unit or myHrp.CFrame.LookVector
                                    pcall(function() chosen:FireServer(dir) end)
                                else
                                    -- Official InputController default: FireServer() with NO arguments!
                                    CSTATE.skillNextReady[cName] = now + 2.6
                                    pcall(function() chosen:FireServer() end)
                                end
                            end
                        end

                        -- 3. PRIORITY 2: Auto M1 Attack (runs whenever no skill fired & MoveCD is ready)
                        if CFG.AutoM1 and not CSTATE.isBarraging and not firedSkill and not moveBusy then
                            local m1Ev = se and se:FindFirstChild("M1")
                            if m1Ev and m1Ev:IsA("RemoteEvent") then
                                local m1Aim = (sCfg and type(sCfg.aimRemotes) == "table" and sCfg.aimRemotes["M1"] ~= nil)
                                if m1Aim then
                                    pcall(function() m1Ev:FireServer(tHrp.Position) end)
                                else
                                    pcall(function() m1Ev:FireServer() end)
                                end
                            end
                        end
                    end
                end
                task.wait(0.20)
            end
        else
            task.wait(0.30)
        end
    end
end)

-- Auto Collect Ground Items Loop (NEVER runs while inside a Dungeon/Raid!)
task.spawn(function()
    while Alive do
        if CFG.AutoCollect and not isBusyTask and not isRetreating and not isInDungeonOrRaid() and not RSTATE.arriving then
            local _, myHrp, myHum = getChar()
            if myHrp and myHum and myHum.Health > 0 then
                local items = findGroundItems()
                local best, bestD = nil, CFG.MaxESPDist
                for _, it in ipairs(items) do
                    local d = (it.part.Position - myHrp.Position).Magnitude
                    if d < bestD then bestD = d; best = it end
                end
                if best then
                    local prevCF = myHrp.CFrame
                    isBusyTask = true
                    safeTP(CFrame.new(best.part.Position + Vector3.new(0, 2.2, 0)))
                    task.wait(0.20)
                    if best.prompt and best.prompt.Parent then
                        triggerPrompt(best.prompt)
                    end
                    task.wait(0.25)
                    sessionItemsGot = sessionItemsGot + 1
                    if not CFG.AutoFarm then safeTP(prevCF) end
                    isBusyTask = false
                    if not Win.IsStealthHidden() then
                        Win.Notify("Auto Collect", "Picked up " .. best.name, T.Mint)
                    end
                end
            end
        end
        task.wait(1.2)
    end
end)

-- ====================================================================
-- ENGINE 3: SMART AUTO ROLL + VISUAL TRAIT/STAND MATCHER + AUTO-BUY
-- ====================================================================
local function mapHasCI(tbl, val)
    if type(tbl) ~= "table" then return false end
    local lo = string.lower(tostring(val or ""))
    if lo == "" or lo == "none" then return false end
    for k, on in pairs(tbl) do
        if on == true and string.lower(tostring(k)) == lo then
            return true
        end
    end
    return false
end

local function isRollTargetMet(standName, attriName, tierName)
    local stStr = tostring(standName or "")
    local atStr = tostring(attriName or "")
    local trUp  = string.upper(tostring(tierName or ""))
    if stStr == "" or string.lower(stStr) == "none" then return false end

    local standHit = mapHasCI(CFG.SelectedStands, stStr)
    local traitHit = mapHasCI(CFG.SelectedTraits, atStr)
    local tierHit  = false
    if CFG.TargetTier == "A" and (trUp == "A" or trUp == "S" or trUp == "SS" or trUp == "S+") then
        tierHit = true
    elseif CFG.TargetTier == "S" and (trUp == "S" or trUp == "SS" or trUp == "S+") then
        tierHit = true
    end

    local mode = CFG.RollMatchMode
    if mode == "BOTH" then
        local hasS = countMapTrue(CFG.SelectedStands) > 0
        local hasT = countMapTrue(CFG.SelectedTraits) > 0
        if hasS and hasT then
            if standHit and traitHit then
                return true, "GOD ROLL! " .. stStr .. " + " .. atStr
            end
        elseif hasT and traitHit then
            return true, "Matched Trait: " .. atStr .. " (" .. stStr .. ")"
        elseif hasS and standHit then
            return true, "Matched Stand: " .. stStr
        end
    elseif mode == "TRAIT_ONLY" then
        if traitHit then return true, "Matched Trait: " .. atStr .. " (" .. stStr .. ")" end
    elseif mode == "STAND_ONLY" then
        if standHit then return true, "Matched Stand: " .. stStr .. " (" .. atStr .. ")" end
    else
        if standHit and traitHit then return true, "GOD ROLL! " .. stStr .. " + " .. atStr end
        if traitHit then return true, "Matched Trait: " .. atStr .. " (" .. stStr .. ")" end
        if standHit then return true, "Matched Stand: " .. stStr .. " (" .. atStr .. ")" end
    end

    if tierHit then return true, "Matched Tier " .. trUp .. ": " .. stStr end
    return false
end

local function clickSafeEdge()
    pcall(function()
        local cam = WS.CurrentCamera
        local cy = cam and math.floor(cam.ViewportSize.Y * 0.5) or 300
        -- Click near left edge (x=24) so centered KoYoX UI never blocks it!
        VirtualInputManager:SendMouseButtonEvent(24, cy, 0, true, game, 0)
        task.wait(0.03)
        VirtualInputManager:SendMouseButtonEvent(24, cy, 0, false, game, 0)
    end)
end

local function useRollToolClassic(tool, hum, waitAfter)
    if not tool or not hum then return false end
    pcall(function() hum:EquipTool(tool) end)
    task.wait(0.20)
    pcall(function() tool:Activate() end)
    clickSafeEdge()
    task.wait(0.35)
    clickGuiButton("ItemConfirmGui", "Yes")
    task.wait(waitAfter or 1.35)
    return true
end

task.spawn(function()
    while Alive do
        if CFG.AutoRoll and not isBusyTask and not isInDungeonOrRaid() and not RSTATE.arriving then
            local ch, _, hum = getChar()
            local standNow = tostring(readDataVal("Stand", "None"))
            local attriNow = tostring(readDataVal("Attri", "None"))
            local tierNow  = tostring((ch and ch:GetAttribute("StandTier")) or "--")

            local met, reason = isRollTargetMet(standNow, attriNow, tierNow)
            if met then
                if CFG.AutoStoreRoll then
                    local emptySlot = findEmptySlot()
                    if emptySlot then
                        local okS = swapStandSlot(emptySlot)
                        if okS then
                            Win.Notify("AUTO-STORED!", tostring(reason) .. " -> Slot " .. tostring(emptySlot), T.Mint)
                            task.wait(0.85)
                        else
                            CFG.AutoRoll = false
                            rollToggle.Set(false)
                            Win.Notify("TARGET ROLLED!", tostring(reason), T.Mint)
                        end
                    else
                        CFG.AutoRoll = false
                        rollToggle.Set(false)
                        Win.Notify("TARGET ROLLED! (Storage Full)", tostring(reason), T.Mint)
                    end
                else
                    CFG.AutoRoll = false
                    rollToggle.Set(false)
                    Win.Notify("TARGET ROLLED!", tostring(reason), T.Mint)
                end
            elseif ch and hum and hum.Health > 0 then
                if standNow ~= "None" then
                    local roka = findBackpackItem("Rokakaka") or findBackpackItem("Roka")
                    if not roka and CFG.AutoBuyRoll then
                        local okB, bMsg = buyBulkItem("Rokakaka", 5, 1000)
                        if not okB then okB, bMsg = buyBulkItem("Rokakaka", 1, 1000) end
                        if okB then task.wait(0.35); roka = findBackpackItem("Rokakaka") or findBackpackItem("Roka")
                        else Win.Notify("Auto-Buy Roka", bMsg, T.Yellow) end
                    end
                    if roka then
                        useRollToolClassic(roka, hum, 1.25)
                    else
                        CFG.AutoRoll = false
                        rollToggle.Set(false)
                        Win.Notify("Auto Roll Stopped", "Out of Rokakaka in Backpack!", T.Yellow)
                    end
                else
                    local arrow = findBackpackItem(CFG.ArrowType)
                    if not arrow and CFG.AutoBuyRoll then
                        local buyName = (CFG.ArrowType == "Enhanced Arrow") and "Enhanced Arrow" or "Stand Arrow"
                        local buyQty  = (buyName == "Enhanced Arrow") and 1 or 5
                        local okB, bMsg = buyBulkItem(buyName, buyQty)
                        if not okB and buyQty > 1 then okB, bMsg = buyBulkItem(buyName, 1) end
                        if okB then task.wait(0.35); arrow = findBackpackItem(CFG.ArrowType)
                        else Win.Notify("Auto-Buy Arrow", bMsg, T.Yellow) end
                    end
                    if arrow then
                        useRollToolClassic(arrow, hum, 1.50)
                        sessionRolls = sessionRolls + 1
                        refreshRollSummary()
                    else
                        CFG.AutoRoll = false
                        rollToggle.Set(false)
                        Win.Notify("Auto Roll Stopped", "Out of " .. CFG.ArrowType .. "!", T.Yellow)
                    end
                end
            end
        end
        task.wait(0.25)
    end
end)

-- ====================================================================
-- ENGINE 4: LIVE HUD, PROFIT TRACKER & ESP REFRESH LOOP (0.35s tick)
-- ====================================================================
task.spawn(function()
    while Alive do
        local ch, myHrp, myHum = getChar()
        local lv    = tonumber(readDataVal("Level", 0)) or 0
        local exp   = tonumber(readDataVal("Exp", 0)) or 0
        local cash  = tonumber(readDataVal("Cash", 0)) or 0
        local sp    = tonumber(readDataVal("SkillPoints", 0)) or 0
        local stand = tostring(readDataVal("Stand", "None"))
        local attri = tostring(readDataVal("Attri", "None"))
        local tier  = tostring((ch and ch:GetAttribute("StandTier")) or "--")
        local mxp, mRank = readMasteryInfo(stand)
        local frags = readInstinctFragments()
        local sum   = (ch and ch:GetAttribute("Summoned") == true) and "ON" or "OFF"

        local spNote = (sp > 0) and string.format("  |  %d SP!", sp) or ""
        statsTitleLbl.Text = string.format("Lv. %d  |  Cash: $%d  |  Stand: %s  |  Frags: %d%s", lv, cash, sum, frags, spNote)
        statsSubLbl.Text   = string.format("Stand: %s (Tier %s)  |  Trait: %s  |  Mastery: Rank %d/50 (%d XP)", stand, tier, attri, mRank, mxp)

        local elapsed = math.max(1, os.clock() - sessionStartTime)
        local dLv = math.max(0, lv - sessionStartLevel)
        local dCash = math.max(0, cash - sessionStartCash)
        local cph = math.floor((dCash / elapsed) * 3600)
        profitLbl.Text = string.format(
            "Session: %s  |  +%d Lv  |  +$%d ($%d/hr)  |  Kills: %d  |  Items: %d",
            fmtElapsed(elapsed), dLv, dCash, cph, sessionKills, sessionItemsGot
        )

        contractLbl.Text = readContractSummary()
        if isRetreating and myHum and myHum.MaxHealth > 0 then
            local hpPct = math.floor((myHum.Health / myHum.MaxHealth) * 100)
            stateBadgeLbl.Text = string.format("Status: RETREATING (HP %d%% -> %d%%)  |  Zone: %s", hpPct, CFG.ResumeHP, currentZoneName)
        elseif isCombatEngineActive() and activeTarget then
            local dn = tostring(activeTarget:GetAttribute("AreaHuntDisplayName") or activeTarget.Name)
            stateBadgeLbl.Text = string.format("Status: Fighting %s [%s]  |  Zone: %s", dn, CFG.PositionMode, currentZoneName)
        elseif CFG.AutoDungeonLoop then
            stateBadgeLbl.Text = string.format("Status: Auto Dungeon Loop  |  InDungeon: %s", isInDungeonOrRaid() and "YES" or "Entering...")
        elseif CFG.AutoFarm then
            stateBadgeLbl.Text = string.format("Status: Safe Wait Spot (Waiting Respawn)  |  Zone: %s", currentZoneName)
        else
            stateBadgeLbl.Text = string.format("Status: Ready  |  Mode: %s  |  Auto-Save: ON", CFG.TargetMode)
        end

        rollTitleLbl.Text = string.format("Current: %s (Tier %s)  |  Attribute: %s  |  Cash: $%d", stand, tier, attri, cash)
        rollSubLbl.Text   = string.format(
            "Backpack: Stand Arrow x%d  |  Enhanced x%d  |  Roka x%d",
            countBackpackItem("Stand Arrow"),
            countBackpackItem("Enhanced Arrow"),
            countBackpackItem("Rokakaka")
        )

        -- Update Raids & Instincts Hero Cards Live
        local inDung = isInDungeonOrRaid()
        raidHeroTitle.Text = string.format(
            "Raid: %s  |  InDungeon: %s  |  Clears: %d",
            (CFG.AutoDungeonLoop and "AUTO LOOP") or ((CFG.RaidCombatMode or inDung) and "ACTIVE" or "Main Map"),
            inDung and "YES (Arena Lock)" or (RSTATE.arriving and "ARRIVING..." or "NO"),
            RSTATE.clears
        )
        if type(RSTATE.launchState) == "table" then
            local rem = math.max(0, math.ceil((tonumber(RSTATE.launchState.EndsAt) or 0) - WS:GetServerTimeNow()))
            raidHeroSub.Text = string.format(
                "Queue: %s%s  |  %s (%ds)",
                tostring(RSTATE.launchState.Mode or "Mode"),
                RSTATE.launchState.Difficulty and (" " .. tostring(RSTATE.launchState.Difficulty)) or "",
                tostring(RSTATE.launchState.Stage or "Starting"),
                rem
            )
        elseif RSTATE.objective ~= "" then
            raidHeroSub.Text = string.format("Objective: %s  |  %s", RSTATE.objective, RSTATE.diff ~= "" and RSTATE.diff or "In Progress")
        elseif RSTATE.lastReward ~= "" then
            raidHeroSub.Text = "Last Clear Reward: " .. RSTATE.lastReward
        else
            raidHeroSub.Text = "Select dungeons & click Enter Now or toggle Auto Dungeon Loop!"
        end

        local rawInst = readDataVal("StandInstincts", "")
        local curGuid = tostring(readDataVal("GUID", ""))
        local ownedCnt, instRolls, eqName = 0, 0, "None"
        if type(rawInst) == "string" and rawInst ~= "" then
            local okI, itbl = pcall(HttpService.JSONDecode, HttpService, rawInst)
            if okI and type(itbl) == "table" then
                instRolls = tonumber(itbl.Rolls) or 0
                if type(itbl.Owned) == "table" then
                    for _, v in pairs(itbl.Owned) do if v == true then ownedCnt = ownedCnt + 1 end end
                end
                if type(itbl.Assignments) == "table" and curGuid ~= "" and itbl.Assignments[curGuid] then
                    local nm, rar = getInstinctMeta(itbl.Assignments[curGuid])
                    eqName = string.format("[%s] %s", rar, nm)
                end
            end
        end
        instHeroTitle.Text = string.format("Fragments: %d  |  Owned: %d  |  Rolls: %d", frags, ownedCnt, instRolls)
        instHeroSub.Text   = string.format("Equipped on %s: %s", stand, eqName)

        -- Update Quick Stand Storage Switcher Cards Live
        storeHeroTitle.Text = string.format("Equipped: %s (Tier %s)  |  Trait: %s", stand, tier, attri)
        for _, sc in ipairs(slotCardRefs) do
            local st, at = readSlotInfo(sc.idx)
            local isEmpty = (st == "None" or st == "")
            sc.stLbl.Text = isEmpty and "Empty Slot" or st
            sc.stLbl.TextColor3 = isEmpty and T.Dim or T.Text
            sc.atLbl.Text = isEmpty and "Click Swap to store current Stand" or ("Trait: " .. at)
            local isRareAt = RARE_TRAIT_SET[string.lower(at)] == true
            sc.atLbl.TextColor3 = isRareAt and T.Yellow or T.Sub
            sc.cStroke.Color = isRareAt and T.Yellow or (isEmpty and T.White or T.Accent2)
            sc.cStroke.Transparency = isEmpty and 0.88 or (isRareAt and 0.25 or 0.55)
            sc.swapBtn.Text = isEmpty and "Store" or "Swap"
        end

        -- Camera X-Ray & Floor X-Ray Sync
        local stealth = Win.IsStealthHidden()
        local wantCamXRay = (not stealth) and (CFG.CameraXRay or (isCombatEngineActive() and CFG.PositionMode == "BELOW"))
        pcall(function()
            LP.DevCameraOcclusionMode = wantCamXRay and Enum.DevCameraOcclusionMode.Invisicam or origOcclusionMode
        end)
        setFloorXRay((not stealth) and (CFG.FloorXRay or (isCombatEngineActive() and CFG.PositionMode == "BELOW")))

        -- ESP Refresh
        if not CFG.MasterESP or stealth then
            clearAllESP()
        else
            for _, rec in pairs(espCache) do rec.seen = false end
            activeHLCount = 0
            local itemCnt, riftCnt, bossCnt, plrCnt = 0, 0, 0, 0

            if CFG.ItemESP then
                for _, it in ipairs(findGroundItems()) do
                    itemCnt = itemCnt + 1
                    local d = myHrp and math.floor((it.part.Position - myHrp.Position).Magnitude) or 0
                    if d <= CFG.MaxESPDist then
                        ensureESP(it.obj, it.part, it.name, T.Mint, true, it.obj, nil)
                    end
                end
            end

            if CFG.RiftESP then
                local rf = WS:FindFirstChild("TimeFractureRiftSpawns")
                if rf then
                    for _, spot in ipairs(rf:GetChildren()) do
                        if #spot:GetChildren() > 0 then
                            riftCnt = riftCnt + 1
                            local p = spot:IsA("BasePart") and spot or spot:FindFirstChildWhichIsA("BasePart", true)
                            if p then
                                local d = myHrp and math.floor((p.Position - myHrp.Position).Magnitude) or 0
                                if d <= CFG.MaxESPDist then
                                    ensureESP(spot, p, "Time Rift", T.Accent, true, spot, nil)
                                end
                            end
                        end
                    end
                end
            end

            if CFG.PlayerESP then
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= LP and p.Character then
                        local pHrp = p.Character:FindFirstChild("HumanoidRootPart")
                        local pHum = p.Character:FindFirstChildOfClass("Humanoid")
                        if pHrp and pHum and pHum.Health > 0 then
                            local d = myHrp and math.floor((pHrp.Position - myHrp.Position).Magnitude) or 0
                            if d <= CFG.MaxESPDist then
                                plrCnt = plrCnt + 1
                                local pd = p:FindFirstChild("Data")
                                local pst = pd and pd:FindFirstChild("Stand")
                                local stTxt = (pst and pst:IsA("ValueBase") and tostring(pst.Value) ~= "None") and (" [" .. tostring(pst.Value) .. "]") or ""
                                local hpR = (pHum.MaxHealth > 0) and (pHum.Health / pHum.MaxHealth) or 1
                                ensureESP(
                                    p.Character,
                                    pHrp,
                                    p.DisplayName .. stTxt,
                                    Color3.fromRGB(140, 224, 255),
                                    true,
                                    p.Character,
                                    hpR
                                )
                            end
                        end
                    end
                end
            end

            local liv = WS:FindFirstChild("Living")
            local myRunId = getMyDungeonRunId()
            if liv then
                for _, m in ipairs(liv:GetChildren()) do
                    if not Players:GetPlayerFromCharacter(m) and not isDummyModel(m) then
                        local isArea = (m:GetAttribute("AreaHuntEnemy") == true)
                        local isMyDungMob = (myRunId ~= nil and tostring(m:GetAttribute("DungeonRunId") or "") == myRunId)
                        local isSlayer = false
                        pcall(function() isSlayer = CollectionService:HasTag(m, "SlayerBoss") end)
                        if isArea or isMyDungMob or isSlayer then
                            local isBoss = isSlayer or isDungeonBossModel(m)
                            if isBoss then bossCnt = bossCnt + 1 end
                            if CFG.MobESP or isBoss or isMyDungMob then
                                local hum = m:FindFirstChildOfClass("Humanoid")
                                local hrp = m:FindFirstChild("HumanoidRootPart")
                                if hum and hrp and hum.Health > 0 then
                                    local d = myHrp and math.floor((hrp.Position - myHrp.Position).Magnitude) or 0
                                    if d <= CFG.MaxESPDist then
                                        local dn = tostring(m:GetAttribute("AreaHuntDisplayName") or m.Name)
                                        local isActiveT = (m == activeTarget)
                                        local tag = isBoss and ("[BOSS] " .. dn) or dn
                                        local col = isBoss and T.Yellow or (isActiveT and T.Mint or T.Accent2)
                                        local hpR = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth) or 1
                                        ensureESP(m, hrp, tag, col, isBoss or isActiveT, m, hpR)
                                    end
                                end
                            end
                        end
                    end
                end
            end

            for inst, rec in pairs(espCache) do
                if not rec.seen or not inst.Parent then
                    if rec.bb then pcall(function() rec.bb:Destroy() end) end
                    if rec.hl then pcall(function() rec.hl:Destroy() end) end
                    espCache[inst] = nil
                end
            end

            radarTitleLbl.Text = string.format("Radar Active  |  Items: %d  |  Rifts: %d  |  Bosses: %d  |  Players: %d", itemCnt, riftCnt, bossCnt, plrCnt)
        end

        task.wait(0.55)
    end
end)

-- Anti-AFK Shield
track(LP.Idled:Connect(function()
    if Alive and CFG.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- Stealth Hook: instant hide ESP & X-Ray on [End]
Win.OnStealthChanged(function(hidden)
    if hidden then
        clearAllESP()
        setFloorXRay(false)
        pcall(function() LP.DevCameraOcclusionMode = origOcclusionMode end)
    end
end)

-- Clean Shutdown
Win.OnDestroy(function()
    Alive = false
    CFG.AutoFarm = false
    CFG.AutoDungeonLoop = false
    CFG.AutoSlayerBossFarm = false
    CFG.AutoRoll = false
    CFG.AutoRollInstinct = false
    CFG.AutoCollect = false
    isRetreating = false
    if noclipApplied then
        noclipApplied = false
        setCharNoclip(false)
    end
    setFloorXRay(false)
    pcall(function() LP.DevCameraOcclusionMode = origOcclusionMode end)
    clearAllESP()
    pcall(function() espFolder:Destroy() end)
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if env and env.__KOYOX_SU_SHUTDOWN == Win.Destroy then
        env.__KOYOX_SU_SHUTDOWN = nil
    end
end)

Win:Show()
