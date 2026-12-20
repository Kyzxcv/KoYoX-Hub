-- Superhero Multiverse Core & Data Module (by KoYoX)
local S = ...

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")
local UserInputService  = game:GetService("UserInputService")
local HttpService       = game:GetService("HttpService")
local VirtualUser       = game:GetService("VirtualUser")
local StatsSvc          = game:GetService("Stats")
local CoreGui           = game:GetService("CoreGui")
local PathfindingService = game:GetService("PathfindingService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

S.Players            = Players
S.ReplicatedStorage  = ReplicatedStorage
S.RunService         = RunService
S.TweenService       = TweenService
S.UserInputService   = UserInputService
S.HttpService        = HttpService
S.VirtualUser        = VirtualUser
S.Stats              = StatsSvc
S.CoreGui            = CoreGui
S.PathfindingService = PathfindingService
S.LocalPlayer        = LocalPlayer

local env = (getgenv and getgenv()) or _G
local guiParent = nil
do
    local ok, gh = pcall(function() return env and env.gethui and env.gethui() end)
    if ok and gh then guiParent = gh else guiParent = LocalPlayer:WaitForChild("PlayerGui") end
end
S.guiParent = guiParent
S.env = env

local Cfg = {
    VERSION = "v1.0.0",
    PLACE_ID = 117857167497213,
    GAME_ID = 9877174789,
    RarityOrder = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Secret" },
    RarityRank = {
        Common = 1,
        Rare = 2,
        Epic = 3,
        Legendary = 4,
        Mythic = 5,
        Secret = 6,
    },
    RarityColors = {
        Common    = Color3.fromRGB(148, 163, 184),
        Rare      = Color3.fromRGB(14, 165, 233),
        Epic      = Color3.fromRGB(168, 85, 247),
        Legendary = Color3.fromRGB(245, 158, 11),
        Mythic    = Color3.fromRGB(244, 63, 94),
        Secret    = Color3.fromRGB(236, 72, 153),
    },
    ClassList = {
        { Name = "Void",      Rarity = "Secret" },
        { Name = "Spider",    Rarity = "Mythic" },
        { Name = "Ultra",     Rarity = "Mythic" },
        { Name = "Speedster", Rarity = "Legendary" },
        { Name = "Magnetic",  Rarity = "Legendary" },
        { Name = "Bulk",      Rarity = "Epic" },
        { Name = "Goblin",    Rarity = "Epic" },
        { Name = "Ant",       Rarity = "Rare" },
        { Name = "Jaguar",    Rarity = "Rare" },
    },
    PowerShopList = {
        { Name = "Sorcerer",     Rarity = "Mythic",    Price = 750000 },
        { Name = "Star",         Rarity = "Mythic",    Price = 750000 },
        { Name = "Frost",        Rarity = "Legendary", Price = 250000 },
        { Name = "SteelMan",     Rarity = "Legendary", Price = 250000 },
        { Name = "Electric",     Rarity = "Epic",      Price = 75000 },
        { Name = "Spirit",       Rarity = "Epic",      Price = 75000 },
        { Name = "Storm",        Rarity = "Rare",      Price = 30000 },
        { Name = "Stone",        Rarity = "Common",    Price = 10000 },
        { Name = "Invisibility", Rarity = "Common",    Price = 10000 },
    },
    StatNames = { "Strength", "Power", "Health", "Stamina" },
    -- Curated Eliminate Quest Ladder ordered by Level (auto-merged with live QuestsData)
    EliminateQuests = {
        { Key = "BallerQuest:2",        Npc = "BallerQuest",        Opt = 2, Level = 15,  Mob = "Baller",           Count = 1, Boss = true,  Label = "Lv.15 Baller (Boss)" },
        { Key = "RobberQuest:1",        Npc = "RobberQuest",        Opt = 1, Level = 20,  Mob = "Robber",           Count = 5, Boss = false, Label = "Lv.20 Robber (x5)" },
        { Key = "RobberQuest:2",        Npc = "RobberQuest",        Opt = 2, Level = 25,  Mob = "CrimeBoss",        Count = 1, Boss = true,  Label = "Lv.25 Crime Boss" },
        { Key = "ThugQuest:1",          Npc = "ThugQuest",          Opt = 1, Level = 30,  Mob = "Thug",             Count = 5, Boss = false, Label = "Lv.30 Thug (x5)" },
        { Key = "PrisonQuest:1",        Npc = "PrisonQuest",        Opt = 1, Level = 40,  Mob = "PrisonEscapee",    Count = 5, Boss = false, Label = "Lv.40 Prison Escapee (x5)" },
        { Key = "PrisonQuest:2",        Npc = "PrisonQuest",        Opt = 2, Level = 45,  Mob = "ProfessorOctopus", Count = 1, Boss = true,  Label = "Lv.45 Prof. Octopus (Boss)" },
        { Key = "SkaterQuest:1",        Npc = "SkaterQuest",        Opt = 1, Level = 55,  Mob = "Skater",           Count = 5, Boss = false, Label = "Lv.55 Skater (x5)" },
        { Key = "CorruptPoliceQuest:1", Npc = "CorruptPoliceQuest", Opt = 1, Level = 70,  Mob = "CorruptPolice",    Count = 5, Boss = false, Label = "Lv.70 Corrupt Police (x5)" },
        { Key = "CorruptPoliceQuest:2", Npc = "CorruptPoliceQuest", Opt = 2, Level = 75,  Mob = "RedBulk",          Count = 1, Boss = true,  Label = "Lv.75 Red Bulk (Boss)" },
        { Key = "SorcererQuest:1",      Npc = "SorcererQuest",      Opt = 1, Level = 85,  Mob = "Sorcerer",         Count = 5, Boss = false, Label = "Lv.85 Sorcerer (x5)" },
        { Key = "KrakenQuest:1",        Npc = "KrakenQuest",        Opt = 1, Level = 100, Mob = "KrakenAgent",      Count = 5, Boss = false, Label = "Lv.100 Kraken Agent (x5)" },
        { Key = "KrakenQuest:2",        Npc = "KrakenQuest",        Opt = 2, Level = 110, Mob = "CaptainKraken",    Count = 1, Boss = true,  Label = "Lv.110 Capt. Kraken (Boss)" },
        { Key = "NinjaQuest:1",         Npc = "NinjaQuest",         Opt = 1, Level = 120, Mob = "Ninja",            Count = 5, Boss = false, Label = "Lv.120 Ninja (x5)" },
        { Key = "ClownQuest:1",         Npc = "ClownQuest",         Opt = 1, Level = 140, Mob = "Clown",            Count = 5, Boss = false, Label = "Lv.140 Clown (x5)" },
        { Key = "ClownQuest:2",         Npc = "ClownQuest",         Opt = 2, Level = 150, Mob = "ClownQueen",       Count = 1, Boss = true,  Label = "Lv.150 Clown Queen (Boss)" },
        { Key = "LesserDemonQuest:1",   Npc = "LesserDemonQuest",   Opt = 1, Level = 160, Mob = "LesserDemon",      Count = 5, Boss = false, Label = "Lv.160 Lesser Demon (x5)" },
        { Key = "DemonQuest:1",         Npc = "DemonQuest",         Opt = 1, Level = 185, Mob = "Demon",            Count = 5, Boss = false, Label = "Lv.185 Demon (x5)" },
        { Key = "DemonQuest:2",         Npc = "DemonQuest",         Opt = 2, Level = 200, Mob = "DemonLord",        Count = 1, Boss = true,  Label = "Lv.200 Demon Lord (Boss)" },
    },
    WorldEventMobs = { "MischiefGod", "TheAccuser", "Ultra" },
}

local State = {
    Alive = true,

    -- Tab 1: Auto Farm by Level & Combat
    AutoLevelFarm = false,
    AutoAcceptQuest = true,
    QuestMode = "AutoByLevel", -- "AutoByLevel" | "SelectedQuest" | "NearestMob"
    IncludeBossQuests = false, -- Regular x5 mob quests are faster/safer unless user enables Boss quests
    SelectedQuestKey = "ThugQuest:1",
    AutoWorldEvent = false,
    MoveMode = "LegitWalk",    -- "LegitWalk" (Pathfinding + Native Sprint/Dash, zero rubberband) | "SlowFly"
    AutoDash = true,
    FarmPosition = "Behind",   -- "Behind" (ground, zero rubberband) | "Above" (only for SlowFly/Flying classes)
    FarmHeight = 6.5,
    FarmDist = 4.2,
    MoveSpeed = 34,
    SkyArcHeight = 52,
    NoClip = false,
    UseM1 = true,
    UseClassSkill = true,
    UsePowerSkills = true,

    -- Tab 2: Roll Class / Color & Power Shop
    AutoClassSpin = false,
    ClassSpinSlot = 1,
    ClassMinRarity = 4,        -- 1=Common, 2=Rare, 3=Epic, 4=Legendary+, 5=Mythic+, 6=Secret
    TargetClasses = { Void = true, Spider = true, Ultra = true, Speedster = true, Magnetic = true },
    AutoColorSpin = false,
    TargetColorCount = 3,      -- Stop at 2-color or 3-color
    AutoBuyPower = false,
    TargetPowers = { Sorcerer = true, Star = true, Frost = true, SteelMan = true },

    -- Tab 3: Stats & Rewards
    AutoStats = false,
    PrimaryStat = "Strength",  -- "Strength" | "Power" | "Health" | "Stamina"
    AutoCollectDrops = true,
    AutoClaimGifts = false,
    AutoClaimMilestones = false,

    -- Tab 4: System & Webhook
    WebhookUrl = "",
    WebhookOnRareSpin = true,
    AntiAfk = true,
    AutoHotReload = true,

    -- Live Telemetry
    TaskText = "Ready",
    SessionKills = 0,
    SessionSpins = 0,
    SessionDrops = 0,
    SpinLog = {},
}

local Conns = {}
local UI = {}
local Fn = {}

S.Cfg = Cfg
S.State = State
S.Conns = Conns
S.UI = UI
S.Fn = Fn

-- Safe Knit / Controller / GameInfo Resolution
local function reqSafe(inst)
    if not inst then return nil end
    local ok, mod = pcall(require, inst)
    return ok and mod or nil
end

local gi = ReplicatedStorage:FindFirstChild("GameInfo")
local LevelSettings  = reqSafe(gi and gi:FindFirstChild("LevelSettings"))
local QuestsData     = reqSafe(gi and gi:FindFirstChild("QuestsData"))
local ClassesData    = reqSafe(gi and gi:FindFirstChild("ClassesData"))
local PowersData     = reqSafe(gi and gi:FindFirstChild("PowersData"))
local RarityData     = reqSafe(gi and gi:FindFirstChild("RarityData"))
local StatsSettings  = reqSafe(gi and gi:FindFirstChild("StatsSettings"))
local BaseMoves      = reqSafe(gi and gi:FindFirstChild("BaseMoves"))
local ItemsData      = reqSafe(gi and gi:FindFirstChild("ItemsData"))
local MilestonesData = reqSafe(gi and gi:FindFirstChild("MilestonesData"))

local ps = LocalPlayer:WaitForChild("PlayerScripts", 10)
local ctrls = ps and ps:FindFirstChild("Controllers")
local DataController       = reqSafe(ctrls and ctrls:FindFirstChild("Core") and ctrls.Core:FindFirstChild("DataController"))
local CombatController     = reqSafe(ctrls and ctrls:FindFirstChild("Combat") and ctrls.Combat:FindFirstChild("CombatController"))
local MovementController   = reqSafe(ctrls and ctrls:FindFirstChild("Combat") and ctrls.Combat:FindFirstChild("MovementController"))
local PowersShopController = reqSafe(ctrls and ctrls:FindFirstChild("Items") and ctrls.Items:FindFirstChild("PowersShopController"))
local DropsController      = reqSafe(ctrls and ctrls:FindFirstChild("Items") and ctrls.Items:FindFirstChild("DropsController"))

local servicesRoot = ReplicatedStorage:FindFirstChild("Packages")
    and ReplicatedStorage.Packages:FindFirstChild("Knit")
    and ReplicatedStorage.Packages.Knit:FindFirstChild("Services")

local function getRF(svcName, rfName)
    local s = servicesRoot and servicesRoot:FindFirstChild(svcName)
    local rf = s and s:FindFirstChild("RF")
    return rf and rf:FindFirstChild(rfName) or nil
end

local RF = {
    NPC_Talk          = getRF("NPCsService", "Talk"),
    NPC_Option        = getRF("NPCsService", "Option"),
    NPC_EndTalk       = getRF("NPCsService", "EndTalk"),
    Quest_AutoChoice  = getRF("QuestsService", "AutoQuestChoice"),
    Quest_Cancel      = getRF("QuestsService", "CancelQuest"),
    Class_Spin        = getRF("ClassesService", "SpinClass"),
    Class_EquipSlot   = getRF("ClassesService", "EquipClassSlot"),
    Class_EditColor   = getRF("ClassesService", "EditClassColor"),
    Power_Buy         = getRF("PowersService", "BuyPower"),
    Power_Equip       = getRF("PowersService", "EquipOwnedPower"),
    Power_UseItem     = getRF("PowersService", "UsePowerItem"),
    Stats_Add         = getRF("StatsService", "AddStatPoints"),
    Drops_Collect     = getRF("DropsService", "CollectDrop"),
    Drops_GetActive   = getRF("DropsService", "GetActiveDrops"),
    Gift_ClaimAll     = getRF("GiftService", "ClaimAll"),
    Milestone_Claim   = getRF("MilestonesService", "Claim"),
    Code_Redeem       = getRF("CodesService", "Redeem"),
    Map_FastTravel    = getRF("MapService", "FastTravel"),
    Title_Equip       = getRF("TitleService", "EquipTitle"),
}

S.Mods = {
    LevelSettings = LevelSettings,
    QuestsData = QuestsData,
    ClassesData = ClassesData,
    PowersData = PowersData,
    RarityData = RarityData,
    StatsSettings = StatsSettings,
    BaseMoves = BaseMoves,
    ItemsData = ItemsData,
    MilestonesData = MilestonesData,
    DataController = DataController,
    CombatController = CombatController,
    MovementController = MovementController,
    PowersShopController = PowersShopController,
    DropsController = DropsController,
    RF = RF,
}

-- Anti-AFK
Conns.antiAfk = LocalPlayer.Idled:Connect(function()
    if not State.Alive or not State.AntiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
end)

function Fn.formatCompact(num)
    num = tonumber(num) or 0
    if num >= 1e9 then return string.format("%.2fB", num / 1e9)
    elseif num >= 1e6 then return string.format("%.2fM", num / 1e6)
    elseif num >= 1e3 then return string.format("%.1fK", num / 1e3)
    end
    return tostring(math.floor(num + 0.5))
end

function Fn.notify(title, content, dur)
    if S.WindUI and S.WindUI.Notify then
        pcall(function()
            S.WindUI:Notify({
                Title = tostring(title or "KoYoX"),
                Content = tostring(content or ""),
                Duration = dur or 3.5,
            })
        end)
    end
end

function Fn.sendWebhook(title, desc, colorHex)
    local url = tostring(State.WebhookUrl or ""):gsub("%s+", "")
    if url == "" or not url:match("^https?://") then return false end
    local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request))) or request or http_request or (http and http.request)
    if type(reqFn) ~= "function" then return false end

    local payload = HttpService:JSONEncode({
        username = "Superhero Multiverse · KoYoX",
        embeds = {
            {
                title = title,
                description = desc,
                color = colorHex or 0xA855F7,
                footer = { text = "Player: " .. (LocalPlayer and LocalPlayer.Name or "?") .. " · by KoYoX" },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            },
        },
    })
    task.spawn(function()
        pcall(reqFn, {
            Url = url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = payload,
        })
    end)
    return true
end

function Fn.getPlayerData()
    if not DataController or not DataController.GetReplica then return nil end
    local ok, rep = pcall(DataController.GetReplica, DataController)
    if ok and type(rep) == "table" and type(rep.Data) == "table" then
        return rep.Data
    end
    return nil
end

function Fn.getStats()
    local pd = Fn.getPlayerData() or {}
    local xp = tonumber(pd.XP) or 0
    local level = 1
    if LevelSettings and LevelSettings.GetLevelFromXP then
        local okL, l = pcall(function() return LevelSettings:GetLevelFromXP(xp) end)
        if okL and type(l) == "number" then level = math.floor(l) end
    end

    local eq = pd.Equipped or {}
    local classSlotIdx = tonumber(eq.Class) or 1
    local powerSlotIdx = tonumber(eq.Power) or 1
    local classSlots = pd.ClassSlots or {}
    local powerSlots = pd.PowerSlots or {}

    local classVal = LocalPlayer:FindFirstChild("Class")
    local powerVal = LocalPlayer:FindFirstChild("Power")
    local curClass = (classVal and tostring(classVal.Value)) or tostring(classSlots[classSlotIdx] or "Human")
    local curPower = (powerVal and tostring(powerVal.Value)) or tostring(powerSlots[powerSlotIdx] or "None")

    local availPts = 0
    if StatsSettings and StatsSettings.GetAvailablePoints then
        local okP, pts = pcall(function() return StatsSettings:GetAvailablePoints(pd) end)
        if not okP or type(pts) ~= "number" then
            okP, pts = pcall(StatsSettings.GetAvailablePoints, pd)
        end
        if okP and type(pts) == "number" then availPts = math.max(0, math.floor(pts)) end
    else
        local sp = pd.StatPoints or {}
        local spent = (tonumber(sp.Strength) or 0) + (tonumber(sp.Power) or 0) + (tonumber(sp.Health) or 0) + (tonumber(sp.Stamina) or 0)
        availPts = math.max(0, (level * 3) - spent)
    end

    local cust = pd.Customization or {}
    return {
        Level = level,
        XP = xp,
        Money = tonumber(pd.Money) or 0,
        Reputation = tonumber(pd.Reputation) or 0,
        ClassSpins = tonumber(pd.ClassSpins) or 0,
        LuckyClassSpins = tonumber(pd.LuckyClassSpins) or 0,
        ClassColorSpins = tonumber(pd.ClassColorSpins) or 0,
        ColorCount = tonumber(cust.ClassColorCount) or 1,
        CurrentClass = curClass,
        CurrentPower = curPower,
        ClassSlotIdx = classSlotIdx,
        ClassSlotCount = math.max(1, #classSlots),
        OwnedPowers = pd.OwnedPowers or {},
        StatPoints = pd.StatPoints or {},
        AvailableStatPoints = availPts,
        Quests = pd.Quests or {},
        GiftsCount = type(pd.Gifts) == "table" and #pd.Gifts or 0,
    }
end

function Fn.getQuestByKey(qKey)
    for _, q in ipairs(Cfg.EliminateQuests) do
        if q.Key == qKey then return q end
    end
    return Cfg.EliminateQuests[2] -- Lv.20 Robber fallback
end

function Fn.pickBestQuestForLevel(level)
    level = tonumber(level) or 1
    if State.QuestMode == "SelectedQuest" then
        return Fn.getQuestByKey(State.SelectedQuestKey)
    end
    local best = nil
    for _, q in ipairs(Cfg.EliminateQuests) do
        if q.Level <= level and (State.IncludeBossQuests or not q.Boss) then
            if not best or q.Level > best.Level then
                best = q
            end
        end
    end
    -- If player is below Lv.15, farm Robber/Thief nearest mob cleanly
    return best
end

-- Initialize SelectedQuestKey to best quest for current level
do
    local st = Fn.getStats()
    local q = Fn.pickBestQuestForLevel(st.Level)
    if q then State.SelectedQuestKey = q.Key end
end

-- Auto Hot-Reload Watcher (watches SuperheroMultiverse/build.txt)
local baseBuildStamp = tostring(S.BuildStamp or "1")
task.spawn(function()
    while State.Alive do
        task.wait(2.0)
        if not State.Alive then break end
        if State.AutoHotReload and S.BASE and readfile and isfile and isfile(S.BASE .. "build.txt") then
            local okB, b = pcall(readfile, S.BASE .. "build.txt")
            local curStamp = (okB and type(b) == "string") and b:gsub("%s+", "") or baseBuildStamp
            if curStamp ~= "" and curStamp ~= baseBuildStamp then
                env.__SM_HOT_STATE = {
                    AutoLevelFarm = State.AutoLevelFarm,
                    AutoAcceptQuest = State.AutoAcceptQuest,
                    QuestMode = State.QuestMode,
                    IncludeBossQuests = State.IncludeBossQuests,
                    SelectedQuestKey = State.SelectedQuestKey,
                    AutoWorldEvent = State.AutoWorldEvent,
                    MoveMode = State.MoveMode,
                    AutoDash = State.AutoDash,
                    FarmPosition = State.FarmPosition,
                    FarmHeight = State.FarmHeight,
                    FarmDist = State.FarmDist,
                    MoveSpeed = State.MoveSpeed,
                    NoClip = State.NoClip,
                    UseM1 = State.UseM1,
                    UseClassSkill = State.UseClassSkill,
                    UsePowerSkills = State.UsePowerSkills,
                    AutoClassSpin = State.AutoClassSpin,
                    ClassSpinSlot = State.ClassSpinSlot,
                    ClassMinRarity = State.ClassMinRarity,
                    TargetClasses = State.TargetClasses,
                    AutoColorSpin = State.AutoColorSpin,
                    TargetColorCount = State.TargetColorCount,
                    AutoBuyPower = State.AutoBuyPower,
                    TargetPowers = State.TargetPowers,
                    AutoStats = State.AutoStats,
                    PrimaryStat = State.PrimaryStat,
                    AutoCollectDrops = State.AutoCollectDrops,
                    AutoClaimGifts = State.AutoClaimGifts,
                    AutoClaimMilestones = State.AutoClaimMilestones,
                    WebhookUrl = State.WebhookUrl,
                    WebhookOnRareSpin = State.WebhookOnRareSpin,
                    AntiAfk = State.AntiAfk,
                    AutoHotReload = State.AutoHotReload,
                    SessionKills = State.SessionKills,
                    SessionSpins = State.SessionSpins,
                    SessionDrops = State.SessionDrops,
                    SpinLog = State.SpinLog,
                }
                local loaderPath = S.BASE .. "loader.lua"
                if loadfile and isfile(loaderPath) then
                    local okLoad, fn = pcall(loadfile, loaderPath)
                    if okLoad and type(fn) == "function" then
                        pcall(fn)
                        break
                    else
                        env.__SM_HOT_STATE = nil
                    end
                end
            end
        end
    end
end)

function Fn.shutdown()
    if not State.Alive then return end
    State.Alive = false
    State.AutoLevelFarm = false
    State.AutoClassSpin = false
    State.AutoColorSpin = false
    State.AutoBuyPower = false
    State.AutoStats = false
    State.AutoCollectDrops = false
    State.AutoClaimGifts = false
    State.AutoClaimMilestones = false

    for _, c in pairs(Conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Conns)

    if UI.KoYoXHud then
        pcall(function() UI.KoYoXHud:Destroy() end)
        UI.KoYoXHud = nil
    end
    if UI.WindWindow and UI.WindWindow.Destroy then
        pcall(function() UI.WindWindow:Destroy() end)
    end
    if S.WindUI and S.WindUI.ScreenGui then
        pcall(function() S.WindUI.ScreenGui:Destroy() end)
    end
    for _, root in ipairs({ guiParent, CoreGui }) do
        if root then
            for _, ch in ipairs(root:GetChildren()) do
                if ch:IsA("ScreenGui") and (
                    ch.Name == "WindUI"
                    or ch.Name == "WindUI/Notifications"
                    or ch.Name == "WindUI/Dropdowns"
                    or ch.Name == "WindUI/Tooltips"
                    or ch.Name == "SM_KoYoXHud"
                    or ch.Name == "SM_KoYoXSplash"
                ) then
                    pcall(function() ch:Destroy() end)
                end
            end
        end
    end
end

if env then
    env.__SM_SHUTDOWN = Fn.shutdown
end
