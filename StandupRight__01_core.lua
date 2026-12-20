local S = ...
-- StandupRight Auto Farm + Quest + Raid + Event + Stand/Trait Roll + Items by KoYoX (v2.8.0)
-- �����������������������䢵������� / ��ͤ��� UI �������ѧ���

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local Living = workspace:WaitForChild("Living", 15) or workspace
local VfxFolder = workspace:WaitForChild("Vfx", 15) or workspace

-- ź˹�ҵ�ҧ UI ��Ҷ���ա���ѹʤ�Ի����
local guiParent
do
    local env = (getgenv and getgenv()) or _G
    if env and type(env.__SR_SHUTDOWN) == "function" then
        pcall(env.__SR_SHUTDOWN)
        env.__SR_SHUTDOWN = nil
        task.wait(0.15)
    end
    local ok, gh = pcall(function() return gethui and gethui() end)
    guiParent = (ok and gh) or LocalPlayer:WaitForChild("PlayerGui")
    local cleanupNames = { "SR_AutoFarmUI", "SR_MacUI", "SR_ModernUI", "SR_KoYoXHud", "WindUI", "WindUI/Notifications", "WindUI/Dropdowns", "WindUI/Tooltips" }
    for _, name in ipairs(cleanupNames) do
        local oldGui = guiParent:FindFirstChild(name)
        if oldGui then pcall(function() oldGui:Destroy() end) end
    end
    pcall(function()
        local cg = game:GetService("CoreGui")
        for _, name in ipairs(cleanupNames) do
            local oldGui = cg:FindFirstChild(name)
            if oldGui then pcall(function() oldGui:Destroy() end) end
        end
    end)
end

-- ==========================================
-- ���ҧ�������� (Config)
-- ==========================================
local Cfg = {
    VERSION = "v2.8.0",
    BUILD = "2026-12-13",
    LAIR_LOCKED = true,
    MOB_META = {
        ["Bad Gi"]             = { Level = 1,   Tag = "Lv.1",   Order = 1 },
        ["Scary Monster"]      = { Level = 10,  Tag = "Lv.10",  Order = 2 },
        ["Giorno Giovanna"]    = { Level = 20,  Tag = "Lv.20",  Order = 3 },
        ["Rker Dummy"]         = { Level = 30,  Tag = "Lv.30",  Order = 4 },
        ["Yoshikage Kira"]     = { Level = 40,  Tag = "Lv.40",  Order = 5 },
        ["Dio Over Heaven"]    = { Level = 50,  Tag = "Lv.50",  Order = 6 },
        ["Angelo"]             = { Level = 75,  Tag = "Lv.75",  Order = 7 },
        ["Alien"]              = { Level = 100, Tag = "Lv.100", Order = 8 },
        ["Jotaro Part 4"]      = { Level = 125, Tag = "Lv.125", Order = 9 },
        ["Kakyoin"]            = { Level = 150, Tag = "Lv.150", Order = 10 },
        ["Jungle Bandit"]      = { Level = 175, Tag = "Lv.175", Order = 11 },
        ["Sewer Vampire"]      = { Level = 200, Tag = "Lv.200", Order = 12 },
        ["Pillerman"]          = { Level = 275, Tag = "Lv.275", Order = 13 },
        ["Unlucky Guest"]      = { Level = 325, Tag = "Lv.325", Order = 14 },
        ["Jotaro Over Heaven"] = { Level = 999, Tag = "Boss",   Order = 90 },
        ["JohnnyJoestar"]      = { Level = 999, Tag = "Boss",   Order = 91 },
        ["Boss"]               = { Level = 999, Tag = "Boss",   Order = 92 },
        ["Wooden Dummy"]       = { Level = 0,   Tag = "Dummy",  Order = 95 },
        ["Godly Dummy"]        = { Level = 0,   Tag = "Dummy",  Order = 96 },
        ["Imortal Dummy"]      = { Level = 0,   Tag = "Dummy",  Order = 97 },
    },
    LEVEL_GUIDE = {
        { Level = 1,   Mob = "Bad Gi",          Area = "Main",   NpcAttr = "KillBadGi",    NpcModel = "Giorno",          NpcPos = Vector3.new(-298, 67, -457),  Note = "Defeat 3 Bad Gi" },
        { Level = 10,  Mob = "Scary Monster",   Area = "Main",   NpcAttr = "KillMonster",  NpcModel = "Scared Noob",     NpcPos = Vector3.new(-407, 66, -476),  Note = "Defeat Scary Monster" },
        { Level = 15,  Mob = nil,               Area = "Main",   NpcAttr = nil,            NpcModel = "Cooki_Hieu",      NpcPos = Vector3.new(-324, 66, -644),  Note = "Lair: Bad Gi Dojo" },
        { Level = 20,  Mob = "Giorno Giovanna", Area = "Main",   NpcAttr = "KillGiorno",   NpcModel = "Koichi",          NpcPos = Vector3.new(-423, 68, -837),  Note = "Defeat Giorno Giovanna" },
        { Level = 30,  Mob = "Rker Dummy",      Area = "Main",   NpcAttr = "KillRker312",  NpcModel = "Lilyanna_VN4",    NpcPos = Vector3.new(-366, 66, -959),  Note = "Defeat 3 Rker Dummy" },
        { Level = 40,  Mob = "Yoshikage Kira",  Area = "Main",   NpcAttr = nil,            NpcModel = "Gambit676787",    NpcPos = Vector3.new(-369, 68, -121),  Note = "Defeat Yoshikage Kira" },
        { Level = 50,  Mob = "Dio Over Heaven", Area = "Main",   NpcAttr = "KillDioOH",    NpcModel = "Joseph Joestar",  NpcPos = Vector3.new(-168, 66, -1003), Note = "Defeat DIO OH (Unlock Farm Zone)" },
        { Level = 65,  Mob = nil,               Area = "Sewers", NpcAttr = nil,            NpcModel = "ratio",           NpcPos = Vector3.new(-25, 69, -352),   Note = "Unlock Sewers Zone" },
        { Level = 75,  Mob = "Angelo",          Area = "Main",   NpcAttr = nil,            NpcModel = "FIFAI_ANHLATRUM", NpcPos = Vector3.new(-140, 66, -215),  Note = "Defeat Angelo" },
        { Level = 90,  Mob = nil,               Area = "Palace", NpcAttr = nil,            NpcModel = "fan_anielicaa",   NpcPos = Vector3.new(-399, 67, -496),  Note = "Unlock Palace + Homeless Quest" },
        { Level = 100, Mob = "Alien",           Area = "Main",   NpcAttr = nil,            NpcModel = "Rohan",           NpcPos = Vector3.new(-214, 67, -780),  Note = "Defeat 2 Alien" },
        { Level = 125, Mob = "Jotaro Part 4",   Area = "Main",   NpcAttr = nil,            NpcModel = "DIO",             NpcPos = Vector3.new(-539, 67, -310),  Note = "Defeat Jotaro Part 4" },
        { Level = 150, Mob = "Kakyoin",         Area = "Main",   NpcAttr = nil,            NpcModel = "Muhammed Avdol",  NpcPos = Vector3.new(-423, 67, -110),  Note = "Defeat Kakyoin" },
        { Level = 175, Mob = "Jungle Bandit",   Area = "Main",   NpcAttr = nil,            NpcModel = "Giorno",          NpcPos = Vector3.new(-726, 67, -613),  Note = "Defeat 3 Jungle Bandit" },
        { Level = 200, Mob = "Sewer Vampire",   Area = "Sewers", NpcAttr = nil,            NpcModel = "Zeppeli",         NpcPos = Vector3.new(4193, -92, -31),  Note = "Defeat 3 Sewer Vampire" },
        { Level = 275, Mob = "Pillerman",       Area = "Main",   NpcAttr = nil,            NpcModel = "Young Joseph",    NpcPos = Vector3.new(1, 66, -860),     Note = "Defeat 3 Pillerman" },
        { Level = 325, Mob = "Unlucky Guest",   Area = "Main",   NpcAttr = nil,            NpcModel = "Business Man",    NpcPos = Vector3.new(-457, 66, -357),  Note = "Defeat Unlucky Guest" },
        { Level = 475, Mob = nil,               Area = "Main",   NpcAttr = nil,            NpcModel = "Mr. Knoon",       NpcPos = Vector3.new(-515, 66, -157),  Note = "Delivery Quest" },
        { Level = 525, Mob = nil,               Area = "Main",   NpcAttr = nil,            NpcModel = "SkanocoX",        NpcPos = Vector3.new(-572, 66, -272),  Note = "Clear Lair Lv.200+" },
    },
    KNOWN_MOBS = {
        "Bad Gi", "Scary Monster", "Giorno Giovanna", "Rker Dummy",
        "Yoshikage Kira", "Dio Over Heaven", "Angelo", "Alien",
        "Jotaro Part 4", "Kakyoin", "Jungle Bandit", "Sewer Vampire",
        "Pillerman", "Unlucky Guest", "Jotaro Over Heaven", "JohnnyJoestar", "Boss",
        "Wooden Dummy", "Godly Dummy", "Imortal Dummy",
    },
    WORLD_BOSSES = { "Jotaro Over Heaven", "JohnnyJoestar", "Johnny Joestar" },
    AREAS = {
        { Name = "Main Island",               Pos = Vector3.new(-330, 70, -560) },
        { Name = "Farmer (Farm Zone Entry)",  Pos = Vector3.new(-219, 67, -434) },
        { Name = "Sewers (Lv.65+)",           Pos = Vector3.new(4192, -85, 0) },
        { Name = "Palace (Lv.90+)",    Pos = Vector3.new(27880, 45, -100) },
        { Name = "Heaven (Lv.200+)",   Pos = Vector3.new(-207, 295, -3550) },
    },
    LAIRS = {
        { Id = "Lvl15",     Name = "Bad Gi Dojo",        Boss = "Bad Gi Boss",   Level = 15,  Drops = "Arrows / Rokakaka / Boosted Arrow" },
        { Id = "dio",       Name = "Dio's Mansion",      Boss = "Dio",           Level = 40,  Drops = "Charged Arrow / Stone Mask / Dio's Diary" },
        { Id = "lvl80",     Name = "Homeless Alley",     Boss = "Homeless Lord", Level = 80,  Drops = "Green Baby / Saint's Torso & Skull" },
        { Id = "lvl100",    Name = "Passione Hideout",   Boss = "Diavolo",       Level = 100, Drops = "Requiem Arrow / Boosted / Slot #2" },
        { Id = "halloween", Name = "Pumpkinheart Vigil", Boss = "Giant Pumpkin", Level = 150, Drops = "Event Shards / Witching Watch" },
        { Id = "lvl200",    Name = "Cairo Rooftops",     Boss = "Jotaro",        Level = 200, Drops = "Requiem / Kar's Mask / Ultimate Diary" },
        { Id = "lich",      Name = "The Lich's Well",    Boss = "The Lich",      Level = 250, Drops = "Pages / Enchiridion / Lich Gem" },
    },
    LAIR_DIFFS = { "Normal", "Hard", "Harder", "Hell" },
    COOKI_POS = Vector3.new(-324, 66, -644),
    LUCKY_POS = Vector3.new(-355, 66, -329),
    WHACKYY_POS = Vector3.new(-280, 292, -3543),
    RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Mythical", "Ultra", "Origin", "Arcane" },
    RARITY_COLORS = {
        Common   = Color3.fromRGB(215, 240, 150),
        Uncommon = Color3.fromRGB(115, 245, 75),
        Rare     = Color3.fromRGB(105, 245, 240),
        Epic     = Color3.fromRGB(205, 95, 255),
        Mythical = Color3.fromRGB(255, 95, 85),
        Ultra    = Color3.fromRGB(255, 215, 75),
        Origin   = Color3.fromRGB(175, 95, 255),
        Arcane   = Color3.fromRGB(95, 240, 255),
    },
    STAND_RARITIES = {
        StarPlatinum = "Common", StickyFingers = "Common", KillerQueen = "Common", HG = "Common",
        SilverChariot = "Common", Cream = "Common", TheHand = "Common", CrazyDiamond = "Common",
        StoneFree = "Common", TheEmperor = "Common", StarPlatinumStoneOcean = "Common", Aerosmith = "Common",
        TheWorld = "Uncommon", MR = "Uncommon", SoftAndWet = "Uncommon", DiverDown = "Uncommon",
        WhiteSnake = "Uncommon", PurpleHaze = "Uncommon", TWAU = "Uncommon", WeatherReport = "Uncommon",
        TA1 = "Uncommon", Kars = "Uncommon", TalkingBen = "Uncommon",
        D4C = "Rare", KingCrimson = "Rare", GE = "Rare", TA2 = "Rare", CMoon = "Rare",
        StarPlatinumTheWorld = "Rare", StabPlatinum = "Rare", ULF = "Rare", PutridWhine = "Rare", CauldronBlack = "Rare",
        TA3 = "Epic", TA4 = "Epic", KQR = "Epic", THR = "Epic", SCR = "Epic", HGR = "Epic",
        GER = "Epic", KCR = "Epic", D4CLT = "Epic", MIH = "Epic", StabPlatinumTheWorld = "Epic", SPTWR = "Epic",
        PM = "Mythical", PMR = "Mythical", SCOVA = "Mythical", TWOVA = "Mythical",
        StarPlatinumOVA = "Mythical", JotarosStarPlatinum = "Mythical", DTW = "Mythical", SCROVA = "Mythical",
        TWOVAOH = "Mythical", SPOVAOH = "Mythical", JSPOH = "Mythical", StarPlatinumOverHeaven = "Mythical",
        TWOH = "Mythical", DTWOH = "Mythical", CDOH = "Mythical", GERR = "Mythical", TWGH = "Mythical",
        EDTWOH = "Ultra", PTW = "Ultra", Chara = "Ultra", CSoftAndWet = "Ultra",
        FTW = "Ultra", SGMIH = "Ultra", HSP = "Ultra", STW = "Ultra",
        BDTW = "Arcane", Lich = "Arcane", TWChromatic = "Arcane", TWJade = "Arcane",
        TWEclipse = "Arcane", Herobrine = "Arcane",
    },
    TRAIT_LIST = {
        { Name = "ULTIMATE SLAYER", Color = Color3.fromRGB(255, 65, 115) },
        { Name = "Shadow Heart",    Color = Color3.fromRGB(175, 95, 255) },
        { Name = "Forceful Sleep",  Color = Color3.fromRGB(130, 185, 255) },
        { Name = "Perfect Art",     Color = Color3.fromRGB(255, 225, 115) },
        { Name = "Berserker",       Color = Color3.fromRGB(255, 85, 95) },
        { Name = "True Vampirism",  Color = Color3.fromRGB(225, 75, 120) },
        { Name = "Feather Step",    Color = Color3.fromRGB(165, 250, 225) },
        { Name = "Legendary",       Color = Color3.fromRGB(255, 195, 65) },
        { Name = "Heaven's Lore",   Color = Color3.fromRGB(255, 240, 155) },
        { Name = "Hacker",          Color = Color3.fromRGB(115, 255, 175) },
        { Name = "Invincible",      Color = Color3.fromRGB(255, 255, 255) },
        { Name = "Glass Cannon",    Color = Color3.fromRGB(160, 230, 255) },
        { Name = "Daemon",          Color = Color3.fromRGB(190, 90, 240) },
        { Name = "Godly",           Color = Color3.fromRGB(255, 240, 150) },
        { Name = "Strong",          Color = Color3.fromRGB(230, 230, 230) },
        { Name = "Tough",           Color = Color3.fromRGB(185, 145, 110) },
        { Name = "Powerful",        Color = Color3.fromRGB(255, 200, 60) },
        { Name = "Manic",           Color = Color3.fromRGB(255, 120, 200) },
        { Name = "Enrage",          Color = Color3.fromRGB(255, 90, 40) },
        { Name = "Clover Fortune",  Color = Color3.fromRGB(90, 245, 130) },
        { Name = "Steady Nerves",   Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Clover Guard",    Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Turning Point",   Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Second Wind",     Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Table Runner",    Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Trail Reader",    Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Lucky Break",     Color = Color3.fromRGB(115, 240, 155) },
        { Name = "Gold Catch",      Color = Color3.fromRGB(255, 215, 95) },
        { Name = "None",            Color = Color3.fromRGB(170, 170, 170) },
        { Name = "Sloppy",          Color = Color3.fromRGB(170, 140, 100) },
        { Name = "Lethargic",       Color = Color3.fromRGB(150, 150, 150) },
        { Name = "Tragic",          Color = Color3.fromRGB(145, 145, 180) },
    },
    HALLOWEEN_TRAIT_LIST = {
        { Name = "Headless Horseman",   Color = Color3.fromRGB(215, 95, 255) },
        { Name = "Pumpking's Hellfire", Color = Color3.fromRGB(255, 110, 45) },
        { Name = "Blood Moon",          Color = Color3.fromRGB(255, 70, 85) },
        { Name = "Lantern of Souls",    Color = Color3.fromRGB(120, 240, 255) },
        { Name = "Jack-o'-Lantern",     Color = Color3.fromRGB(255, 165, 65) },
        { Name = "Banshee's Wail",      Color = Color3.fromRGB(150, 210, 255) },
        { Name = "Grave Chill",         Color = Color3.fromRGB(126, 178, 184) },
        { Name = "Trick or Treat",      Color = Color3.fromRGB(176, 104, 255) },
        { Name = "Harvest Moon",        Color = Color3.fromRGB(255, 196, 92) },
    },
    TOP_RARE_TRAITS = {
        "ULTIMATE SLAYER", "Shadow Heart", "Forceful Sleep", "Perfect Art",
        "Berserker", "True Vampirism", "Feather Step", "Legendary", "Heaven's Lore",
        "Pumpking's Hellfire", "Headless Horseman", "Blood Moon", "Lantern of Souls", "Jack-o'-Lantern",
    },
    ARROW_CHOICES = { "Stand Arrow", "Charged Arrow", "Boosted Arrow", "Shamrock Arrow", "Anniversary Arrow" },
    RARE_ITEMS = {
        ["Stand Arrow"] = true, ["Charged Arrow"] = true, ["Boosted Arrow"] = true,
        ["Requiem Arrow"] = true, ["Shamrock Arrow"] = true, ["Anniversary Arrow"] = true,
        ["Rokakaka"] = true, ["Rotten Rokakaka"] = true, ["Dio's Diary"] = true,
        ["Ultimate Diary"] = true, ["Green Baby"] = true, ["Kar's Mask"] = true,
        ["Red Stone Of Aja Mask"] = true, ["Stone Mask"] = true, ["Cursed Orb"] = true,
        ["Saint's Skull"] = true, ["Saint's Limb"] = true, ["Saint's Body"] = true,
        ["Saint's Torso"] = true, ["Determination Soul"] = true, ["Lich Gem"] = true,
        ["Witching Hour Watch"] = true, ["Horseman's Pumpkin"] = true,
    },
    COMMS_SKILLS = { "E", "R", "T", "F", "Z", "X", "H", "J", "Y", "U", "O" },
    IGNORED_STAND_EVENTS = { Summon = true, Block = true, Pose = true, Quote = true, M1 = true, Comms = true },
    MOBILITY_SKILLS = { Jump = true, Slide = true, Timeskip = true },
    SKILL_LABELS = {
        Barrage    = "[E] Barrage",
        Heavy      = "[R] Heavy",
        PowerPunch = "[RMB] PowerPunch",
        LvUp       = "[T] LV Up (Lifesteal/DMG)",
        Gun        = "[T] Gun/Knife",
        Dough      = "[J] Doughnut",
        TS         = "[Z] Time Stop",
        Timeskip   = "[F] Timeskip",
        Jump       = "[X] Jump",
        Slide      = "[Z] Slide",
        Coin       = "[F] Coin",
        Plant      = "[Z] Plant",
        Detonate   = "[T] Detonate",
        Haze       = "[F/Z] Haze",
        Bulb       = "[T] Bulb",
        Tank       = "[H] Tank/Shear",
    },
    SKILL_ORDER = { Barrage = 1, LvUp = 2, Heavy = 3, PowerPunch = 4, Jump = 90, Slide = 91, Timeskip = 92 },
}

local State = {
    Enabled = false,
    QuestMode = true,
    AutoQuestAccept = false,
    SelectedQuestName = nil,
    SelectedQuestNpcPos = nil,
    PullMobs = true,
    FarmSubTab = "Mobs", -- "Mobs" | "Quests" | "Guide" | "Storage" | "Skills"
    SelectedMob = "Bad Gi",
    SelectedMobs = { ["Bad Gi"] = true },
    SelectedMobOrder = { "Bad Gi" },
    MobRotateIdx = 0,
    OffsetMode = "Behind",
    FarmDistance = 3.2,
    FarmHeight = 0.0,
    RaidOffsetMode = "Above",
    RaidDistance = 3.5,
    RaidHeight = 11.0,
    RaidAboveHeight = 11.0,
    RaidUnderHeight = -11.0,
    RaidBehindHeight = 0.0,
    RaidFrontHeight = 0.0,
    RaidAboveDist = 3.5,
    RaidUnderDist = 3.5,
    RaidBehindDist = 3.5,
    RaidFrontDist = 3.5,
    HitboxEnabled = false,
    HitboxSize = 18,
    UseSkills = true,
    RaidUseSkills = true,
    EnabledSkills = {},
    RaidEnabledSkills = {},
    SkillCooldowns = {},
    RealSkillReadyAt = {},
    LastAttemptedSkill = nil,
    BarragingUntil = 0,
    LastSkillScanKey = "",
    CurrentTarget = nil,
    CurrentPulling = false,
    AutoLair = false,
    WantRaid150 = false,
    WantRaid250 = false,
    Raid150CooldownUntil = 0,
    Raid250CooldownUntil = 0,
    ActiveRunningLairId = nil,
    AutoLairVote = false,
    AutoLairReplay = true,
    RaidOnlyE = false,
    RaidAlternateOffset = false,
    AutoRaidQuest525 = true,
    AutoLichMechanics = true,
    AutoLichDodge = false,
    LichDodgeHeight = 16,
    HalloweenAutoShelter = true,
    HalloweenAutoPrompts = true,
    HalloweenPullMobs = false,
    LichHoverPos = nil,
    LichHoverLook = nil,
    HalloweenSafePos = nil,
    LairInitialTools = nil,
    LastLichActionAt = 0,
    SelectedLairId = "Lvl15",
    SelectedLairDiff = "Normal",
    LichDiff = "Normal",
    AutoCollectItems = false,
    ItemESP = false,
    ItemFilterMode = "All",
    CollectingItem = false,
    TalkingToNpc = false,
    AutoFarmPots = false,
    PotESP = false,
    CurrentPot = nil,
    LastPotPos = nil,
    AutoStandSwitch = false,
    StandForFarm = "None",
    StandForRaid = "None",
    StandForEvent = "None",
    AutoBuyShamrock = false,
    ShamrockBuyTargets = {
        ["Shamrock Arrow"] = true,
        ["Shamrock Weather Token"] = true,
        ["Jade Turkey"] = true,
    },
    ShamrockShopKey = nil,
    ShamrockShopOpen = false,
    ShamrockOffers = {},
    ShamrockNextRestock = 0,
    ShamrockShopSyncing = false,
    ShamrockLastBuyAt = 0,
    ShamrockSkippedRestock = 0,
    ShamrockSkippedItems = {},
    AutoBuyMarket = false,
    MarketBuyTargets = {
        ["Dio's Diary"] = true,
        ["Ultimate Diary"] = true,
        ["Requiem Arrow"] = true,
        ["Boosted Arrow"] = true,
        ["Kar's Mask"] = true,
        ["Enchanted Stand Token"] = true,
        ["2x Server Drop Token"] = true,
    },
    MarketShopKey = nil,
    MarketShopOpen = false,
    MarketOffers = {},
    MarketNextRestock = 0,
    MarketShopSyncing = false,
    MarketLastBuyAt = 0,
    MarketLastSyncAt = 0,
    MarketSkippedRestock = 0,
    MarketSkippedItems = {},
    AutoRoll = false,
    AutoRollStopOnChat = true,
    SelectedArrow = "Stand Arrow",
    RollStopMode = "Or",
    TargetStands = {},
    TargetRarities = {},
    TargetTraits = {
        ["ULTIMATE SLAYER"] = true,
        ["Shadow Heart"] = true,
        ["Forceful Sleep"] = true,
        ["Perfect Art"] = true,
        ["Berserker"] = true,
        ["True Vampirism"] = true,
        ["Feather Step"] = true,
        ["Legendary"] = true,
        ["Heaven's Lore"] = true,
        ["Pumpking's Hellfire"] = true,
        ["Headless Horseman"] = true,
        ["Blood Moon"] = true,
        ["Lantern of Souls"] = true,
        ["Jack-o'-Lantern"] = true,
    },
    RollStatusMsg = "Ready (select targets first)",
    PendingUseTool = nil,
    PendingPromptSeen = false,
    LairOpened = false,
    LastDialogueAt = 0,
    LairAnchor = nil,
    LairWaitUntil = 0,
    RaidCooldownUntil = 0,
    RespawnUntil = 0,
    LowHpEscape = true,
    LowHpPercent = 35,
    AutoLifestealC = true,
    LifestealHpPercent = 50,
    LastLifestealAt = 0,
    Escaping = false,
    EscapePos = nil,
    BossHunter = false,
    Noclip = true,
    FreeNoclip = false,
    CameraNoclip = true,
    AntiAFK = true,
    FpsBoost = false,
    AutoClaimDaily = true,
    AutoDailyQuests = false,
    AutoCollectGuideBook = true,
    AutoDelivery = false,
    DeliveryNextAt = 0,
    AutoCharaQuest = false,
    CharaAutoSacrifice = false,
    CharaStatusMsg = "Ready",
    CharaStep = 0, -- 0=Auto, 1..8=Steps
    CharaTalkCount = 0,
    CharaStep3Kills = 0,
    CharaSurviveUntil = 0,
    CharaKnifePending = false,
    CharaLastStepAt = 0,
    CharaLastTalkAt = 0,
    AutoSkillTree = false,
    PlayerESP = false,
    SpeedEnabled = false,
    WalkSpeed = 32,
    AutoOpenGifts = false,
    AutoEquipAccessories = true,
    LastAccEquipAt = 0,
    AutoVampireUmbrella = true,
    LastUmbrellaCheckAt = 0,
    PrivateServerKey = "",
    AutoJoinPrivateServer = false,
    AutoPressPlay = false,
    GuideBookState = nil,
    GuideBookLastSync = 0,
    GuideBookLastStepAt = 0,
    PriorityOrder = { "CollectRare", "ShamrockPots", "DailyQuests", "BossHunter", "AutoRaid", "CharaQuest", "AutoFarm" },
    PriorityActive = {
        CollectRare = true,
        ShamrockPots = true,
        DailyQuests = true,
        BossHunter = true,
        AutoRaid = true,
        CharaQuest = true,
        AutoFarm = true,
    },
    PriorityStatus = "Idle",
    PriorityWinner = nil,
    WebhookEnabled = false,
    WebhookUrl = "",
    WebhookStatus = "Ready",
    ConfigReady = false,
    Alive = true,
}

local TrackedItems = {}
local AggroedAt = setmetatable({}, { __mode = "k" })
local RespawnData = { LastDied = {}, Duration = {}, PotSpawns = {}, BrokenPots = setmetatable({}, { __mode = "k" }), BrokenPos = {} }
local Conns = {}
local UI = {}
local Fn = {}

-- ==========================================
-- �к� Config Auto-Save & Load (��Ŵ��͹���ҧ UI)
-- ==========================================
S.CONFIG_FILE = "StandupRight_MacUI_Config.json"
local SAVE_KEYS = {
    "QuestMode", "AutoQuestAccept", "SelectedQuestName", "SelectedMob", "SelectedMobs", "SelectedMobOrder",
    "OffsetMode", "FarmDistance", "FarmHeight", "RaidOffsetMode", "RaidDistance", "RaidHeight",
    "RaidAboveHeight", "RaidUnderHeight", "RaidBehindHeight", "RaidFrontHeight",
    "RaidAboveDist", "RaidUnderDist", "RaidBehindDist", "RaidFrontDist", "PullMobs", "UseSkills",
    "HitboxEnabled", "HitboxSize",
    "LowHpEscape", "LowHpPercent", "AutoLifestealC", "LifestealHpPercent", "BossHunter", "Noclip", "CameraNoclip", "AntiAFK", "FpsBoost", "AutoClaimDaily", "AutoDailyQuests", "AutoCollectGuideBook",
    "SelectedLairId", "SelectedLairDiff", "LichDiff", "WantRaid150", "WantRaid250", "AutoLairVote", "AutoLairReplay", "AutoRaidQuest525",
    "AutoLichMechanics", "AutoLichDodge", "LichDodgeHeight", "HalloweenAutoShelter", "HalloweenAutoPrompts", "HalloweenPullMobs",
    "AutoFarmPots", "AutoStandSwitch", "StandForFarm", "StandForRaid", "StandForEvent",
    "AutoBuyShamrock", "ShamrockBuyTargets",
    "AutoBuyMarket", "MarketBuyTargets",
    "AutoSkillTree", "PlayerESP", "SpeedEnabled", "WalkSpeed", "AutoOpenGifts", "AutoEquipAccessories", "AutoVampireUmbrella",
    "PrivateServerKey", "AutoJoinPrivateServer", "AutoPressPlay",
    "SelectedArrow", "RollStopMode", "AutoRollStopOnChat", "ItemFilterMode",
    "TargetStands", "TargetRarities", "TargetTraits", "EnabledSkills", "RaidUseSkills", "RaidEnabledSkills",
    "PriorityOrder", "PriorityActive",
    "WebhookEnabled", "WebhookUrl",
}

do
    local lastSavedJson = nil
    function Fn.saveConfig()
        if not writefile then return false, "writefile not supported" end
        local payload = {}
        for _, k in ipairs(SAVE_KEYS) do payload[k] = State[k] end
        local okEnc, json = pcall(function() return HttpService:JSONEncode(payload) end)
        if not okEnc then return false, json end
        if json == lastSavedJson then return true end
        local ok, err = pcall(function()
            writefile(S.CONFIG_FILE, json)
        end)
        if ok then lastSavedJson = json end
        return ok, err
    end
end

function Fn.loadConfig()
    if not (isfile and readfile and isfile(S.CONFIG_FILE)) then return false end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(S.CONFIG_FILE))
    end)
    if not ok or type(data) ~= "table" then return false end
    for _, k in ipairs(SAVE_KEYS) do
        if data[k] ~= nil then State[k] = data[k] end
    end
    if Cfg.LAIR_LOCKED then
        State.AutoLair = false
        State.WantRaid150 = false
        State.WantRaid250 = false
        State.DailyLairOverrideId = nil
    end
    if type(State.TargetTraits) ~= "table" or next(State.TargetTraits) == nil then
        State.TargetTraits = {}
        for _, nm in ipairs(Cfg.TOP_RARE_TRAITS) do
            State.TargetTraits[nm] = true
        end
    end
    return true
end

do
    local savePending = false
    function Fn.scheduleAutoSave()
        if not State.ConfigReady or savePending then return end
        savePending = true
        task.delay(0.45, function()
            savePending = false
            if State.Alive then pcall(Fn.saveConfig) end
        end)
    end
end

pcall(Fn.loadConfig)
do
    local env = (getgenv and getgenv()) or _G
    if env and type(env.__SR_HOT_STATE) == "table" then
        for k, v in pairs(env.__SR_HOT_STATE) do
            State[k] = v
        end
    end
    if Cfg.LAIR_LOCKED then
        State.AutoLair = false
        State.WantRaid150 = false
        State.WantRaid250 = false
        State.DailyLairOverrideId = nil
    end
end

do
    local lastWebhookKey = nil
    local lastWebhookAt = 0

    local function setWhStatus(txt)
        State.WebhookStatus = txt
        if UI.WebhookSubLabel then
            UI.WebhookSubLabel.Text = tostring(txt)
        end
    end

    function Fn.sendWebhookNotification(title, description, colorInt, fields)
        local url = tostring(State.WebhookUrl or ""):match("^%s*(.-)%s*$")
        if url == "" or not string.match(url, "^https?://") then
            setWhStatus("Invalid or empty Webhook URL")
            return false
        end
        local req = request or http_request or (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request)
        if not req then
            setWhStatus("HTTP request API not supported")
            return false
        end
        local payload = {
            username = "StandUpRight · by KoYoX",
            embeds = {
                {
                    title = tostring(title or "StandUpRight by KoYoX"),
                    description = tostring(description or ""),
                    color = tonumber(colorInt) or 0x32D74B,
                    fields = fields,
                    footer = { text = string.format("by KoYoX | Player: %s | Lv.%d", LocalPlayer.Name, Fn.getMyLevel and Fn.getMyLevel() or 0) },
                    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                },
            },
        }
        local okEnc, body = pcall(HttpService.JSONEncode, HttpService, payload)
        if not okEnc or not body then
            setWhStatus("Failed to encode JSON")
            return false
        end
        setWhStatus("Sending webhook...")
        task.spawn(function()
            local okReq, res = pcall(req, {
                Url = url,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = body,
            })
            if not okReq then
                setWhStatus("Webhook error: " .. tostring(res))
                return
            end
            local code = type(res) == "table" and tonumber(res.StatusCode or res.status_code) or nil
            if (code and code >= 200 and code < 300) or (type(res) == "table" and res.Success == true) then
                setWhStatus("Webhook sent successfully!")
            else
                setWhStatus("Webhook failed (HTTP " .. tostring(code or "?") .. ")")
            end
        end)
        return true
    end

    function Fn.notifyMatchedStandRoll(standKey, standDisplay, standRarity, attri, methodLabel, matchRule)
        if not State.WebhookEnabled then return false end
        local url = tostring(State.WebhookUrl or ""):match("^%s*(.-)%s*$")
        if url == "" then return false end
        local key = table.concat({ tostring(standKey), tostring(attri), tostring(matchRule) }, "|")
        local now = os.clock()
        if key == lastWebhookKey and (now - lastWebhookAt) < 1.5 then
            return false
        end
        lastWebhookKey = key
        lastWebhookAt = now
        local traitText = (attri and attri ~= "") and tostring(attri) or "None"
        local standText = tostring(standDisplay or standKey or "None")
        if standRarity and standRarity ~= "" then
            standText = string.format("%s (%s)", standText, tostring(standRarity))
        end
        local fields = {
            { name = "Stand", value = standText, inline = true },
            { name = "Trait / Attri", value = traitText, inline = true },
            { name = "Method", value = tostring(methodLabel or "Auto Roll"), inline = true },
            { name = "Matched Filter", value = tostring(matchRule or "Selected Target"), inline = false },
        }
        return Fn.sendWebhookNotification(
            "Matched Stand / Trait Roll!",
            string.format("**%s** rolled a matching result in **StandUpRight**.", LocalPlayer.Name),
            0x32D74B,
            fields
        )
    end
end

-- ==========================================
-- �ѧ��ѹ��鹰ҹ (Helpers)
-- ==========================================
function Fn.getMobMeta(name)
    return Cfg.MOB_META[name] or { Level = 0, Tag = "Lv.?", Order = 50 }
end

local RAID_MODE_H_KEY = { Above = "RaidAboveHeight", Under = "RaidUnderHeight", Behind = "RaidBehindHeight", Front = "RaidFrontHeight" }
local RAID_MODE_D_KEY = { Above = "RaidAboveDist", Under = "RaidUnderDist", Behind = "RaidBehindDist", Front = "RaidFrontDist" }

function Fn.getOffsetCFrame(isRaid)
    local mode = isRaid and (State.RaidOffsetMode or State.OffsetMode) or State.OffsetMode
    local rawD = isRaid and (State[RAID_MODE_D_KEY[mode]] or State.RaidDistance) or State.FarmDistance
    local rawH = isRaid and (State[RAID_MODE_H_KEY[mode]] or State.RaidHeight) or State.FarmHeight
    local d = math.clamp(tonumber(rawD) or 3.5, 0.0, 15.0)
    local h = math.clamp(tonumber(rawH) or 0.0, -20.0, 20.0)
    if isRaid and State.RaidAlternateOffset then
        -- ��Ѻ �� / ��ҧ �ء� 3 �Թҷ�� Raid �������͹�Ѥ
        mode = (math.floor(os.clock() / 3) % 2 == 0) and "Above" or "Under"
        local altD = State[RAID_MODE_D_KEY[mode]] or d
        local altH = State[RAID_MODE_H_KEY[mode]]
        d = math.clamp(tonumber(altD) or 3.5, 0.0, 15.0)
        if mode == "Above" then
            h = math.max(1.0, math.clamp(tonumber(altH) or 11.0, -20.0, 20.0))
        else
            h = math.min(-1.0, math.clamp(tonumber(altH) or -11.0, -20.0, 20.0))
        end
    else
        if mode == "Above" and h < 0.5 then
            h = isRaid and math.clamp(tonumber(State.RaidAboveHeight) or 11.0, 0.5, 20.0) or math.max(3.0, d + 1.5)
        elseif mode == "Under" and h > -0.5 then
            h = isRaid and math.clamp(tonumber(State.RaidUnderHeight) or -11.0, -20.0, -0.5) or -math.max(4.0, d + 1.5)
        end
    end
    local zOff = (mode == "Front") and -d or d
    return CFrame.new(0, h, zOff), mode, d, h
end

-- �Դ Hitbox + Auto Skills ����ѵ��ѵ��������������������ŧ Raid
function Fn.activateCombatAssists()
    State.UseSkills = true
    if Fn.updateMobHitboxes then Fn.updateMobHitboxes() end
end

function Fn.getMyLevel()
    local data = LocalPlayer:FindFirstChild("Data")
    local lvl = data and data:FindFirstChild("Level")
    return lvl and math.floor(tonumber(lvl.Value) or 0) or 0
end

function Fn.getEffectiveLairId()
    if State.DailyLairOverrideId then
        return State.DailyLairOverrideId
    end
    if LocalPlayer:GetAttribute("HalloweenRun") ~= nil then
        return "halloween"
    end
    if LocalPlayer:GetAttribute("LairRun") ~= nil then
        if State.ActiveRunningLairId and State.ActiveRunningLairId ~= "halloween" then
            return State.ActiveRunningLairId
        end
        local ch = LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local lichLair = workspace:FindFirstChild("LichLair")
        if hrp and lichLair then
            local okP, lpPos = pcall(function() return lichLair:GetPivot().Position end)
            if okP and lpPos and (hrp.Position - lpPos).Magnitude <= 600 then
                return "lich"
            end
        end
        if State.WantRaid250 then return "lich" end
        if State.SelectedLairId and State.SelectedLairId ~= "halloween" then
            return State.SelectedLairId
        end
        return "lich"
    end
    if State.WantRaid150 or State.WantRaid250 then
        local now = os.clock()
        local r150Cd = State.Raid150CooldownUntil or 0
        local r250Cd = State.Raid250CooldownUntil or 0
        if State.WantRaid150 and now >= r150Cd then
            return "halloween"
        end
        if State.WantRaid250 and now >= r250Cd then
            return "lich"
        end
        if State.WantRaid150 and State.WantRaid250 then
            return (r150Cd <= r250Cd) and "halloween" or "lich"
        end
        if State.WantRaid150 then return "halloween" end
        return "lich"
    end
    return State.SelectedLairId
end

function Fn.getEffectiveLairDiff()
    if State.DailyLairOverrideId then
        return "Normal"
    end
    if Fn.getEffectiveLairId() == "lich" then
        return State.LichDiff or "Normal"
    end
    return State.SelectedLairDiff
end

function Fn.isInLair()
    if LocalPlayer:GetAttribute("LairRun") ~= nil then return true end
    if Fn.getEffectiveLairId() == "halloween" and LocalPlayer:GetAttribute("HalloweenRun") ~= nil then return true end
    local char = LocalPlayer.Character
    local inLairVal = char and char:FindFirstChild("InLair")
    if inLairVal and inLairVal.Value == true then return true end
    return false
end

function Fn.teleportTo(pos, yOffset)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, yOffset or 2.5, 0))
    hrp.AssemblyLinearVelocity = Vector3.zero
    if workspace.StreamingEnabled then
        task.spawn(function()
            pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, pos, 2)
        end)
    end
end

function Fn.clickGuiButton(btn)
    if not btn or not btn:IsA("GuiButton") then return false end
    local clicked = false
    if firesignal then
        pcall(firesignal, btn.Activated)
        pcall(firesignal, btn.MouseButton1Click)
        clicked = true
    elseif getconnections then
        for _, sigName in ipairs({ "Activated", "MouseButton1Click" }) do
            pcall(function()
                for _, conn in ipairs(getconnections(btn[sigName])) do
                    conn:Fire()
                    clicked = true
                end
            end)
        end
    end
    return clicked
end

function Fn.triggerPrompt(prompt, anchorPos, singleShot)
    if not prompt or not prompt.Parent then return false end
    local realHold = 0
    pcall(function()
        realHold = math.clamp(tonumber(prompt.HoldDuration) or 0, 0, 8)
        prompt.Enabled = true
        prompt.RequiresLineOfSight = false
        prompt.MaxActivationDistance = math.max(prompt.MaxActivationDistance, 30)
    end)

    if anchorPos then
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = CFrame.new(anchorPos + Vector3.new(0, 1.5, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end

    -- If instant prompt (HoldDuration == 0), try fireproximityprompt first
    if realHold <= 0.05 and fireproximityprompt then
        local okFire = pcall(fireproximityprompt, prompt)
        task.wait(0.1)
        if not prompt.Parent or (singleShot and okFire) then return true end
    end

    -- For hold prompts (e.g. Hold E to pick up items), hold for full server HoldDuration + buffer
    local holdTime = math.max(0.25, realHold + 0.28)
    pcall(function() prompt:InputHoldBegin() end)
    local holdEnd = os.clock() + holdTime
    while State.Alive and prompt.Parent and os.clock() < holdEnd do
        if anchorPos then
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.CFrame = CFrame.new(anchorPos + Vector3.new(0, 1.5, 0))
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
        end
        task.wait(0.05)
    end
    pcall(function() prompt:InputHoldEnd() end)
    task.wait(0.08)
    if not prompt.Parent then return true end

    -- Fallback: try fireproximityprompt with duration argument if still present
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt, realHold)
        task.wait(0.12)
    end
    return not prompt.Parent
end

function Fn.closeDialogueGuiIfOpen()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    local dg = pg and pg:FindFirstChild("DialogueGui")
    if dg and dg.Enabled then
        local closeBtn = dg:FindFirstChild("Close", true)
        if not Fn.clickGuiButton(closeBtn) then
            local events = ReplicatedStorage:FindFirstChild("Events")
            local dlgEv = events and events:FindFirstChild("Dialogue")
            if dlgEv and dlgEv:IsA("RemoteEvent") then
                pcall(function() dlgEv:FireServer("Close") end)
            end
            local stage = dg:FindFirstChild("Stage")
            if stage and stage:IsA("GuiObject") then
                stage.Visible = false
            else
                dg.Enabled = false
            end
        end
    end
end

function Fn.hideGameShopUi()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if pg then
        for _, sg in ipairs(pg:GetChildren()) do
            if sg:IsA("ScreenGui") and sg:FindFirstChild("ShopWindow", true) then
                sg.Enabled = false
            end
        end
    end
    local okL, lighting = pcall(game.GetService, game, "Lighting")
    if okL and lighting then
        local blur = lighting:FindFirstChild("ShamrockShopBlur")
        if blur then pcall(function() blur.Enabled = false end) end
    end
end

-- ==========================================
-- �к� Stand Storage & Rarity
-- ==========================================
do
    local rarityMod, storageSlotsMod
    pcall(function()
        local mods = ReplicatedStorage:FindFirstChild("Modules")
        local rm = mods and mods:FindFirstChild("Rarity")
        if rm then rarityMod = require(rm) end
        local sm = mods and mods:FindFirstChild("StorageSlots")
        if sm then storageSlotsMod = require(sm) end
    end)
    local standConvertFolder = ReplicatedStorage:FindFirstChild("StandNameConvert")

    function Fn.getStandDisplay(key)
        if not key or key == "" or key == "None" then return "None" end
        local conv = standConvertFolder and standConvertFolder:FindFirstChild(key)
        if conv and conv:IsA("StringValue") and conv.Value ~= "" then return conv.Value end
        return key
    end

    function Fn.getStandRarity(key)
        if not key or key == "" or key == "None" then return "Common" end
        if rarityMod and rarityMod.OfStand then
            local ok, r = pcall(rarityMod.OfStand, key)
            if ok and r then return r end
        end
        return Cfg.STAND_RARITIES[key] or "Common"
    end

    function Fn.getStandStorageSlots()
        local data = LocalPlayer:FindFirstChild("Data")
        if not data then return {} end
        local myLvl = Fn.getMyLevel()
        local extra = data:FindFirstChild("ExtraStandSlots") and math.floor(tonumber(data.ExtraStandSlots.Value) or 0) or 0
        local gpFolder = LocalPlayer:FindFirstChild("Gamepasses")
        local function hasPass(passName)
            local p = gpFolder and gpFolder:FindFirstChild(passName)
            if p then
                if p:IsA("BoolValue") then return p.Value == true end
                return true
            end
            local dp = data:FindFirstChild(passName)
            return dp ~= nil and (not dp:IsA("BoolValue") or dp.Value == true)
        end

        local list, seenIdx = {}, {}
        local function addSlotEntry(idx, slotDef)
            if seenIdx[idx] then return end
            seenIdx[idx] = true
            local key = "Slot" .. idx
            local sVal = data:FindFirstChild(key .. "Stand")
            local aVal = data:FindFirstChild(key .. "Attri")
            local stKey = sVal and tostring(sVal.Value) or "None"
            if stKey == "" then stKey = "None" end
            local atKey = aVal and tostring(aVal.Value) or "None"
            if atKey == "" then atKey = "None" end

            local lockReason = nil
            if slotDef and storageSlotsMod and storageSlotsMod.Lock then
                local ok, r = pcall(storageSlotsMod.Lock, slotDef, myLvl, hasPass, extra)
                if ok and r then lockReason = tostring(r) end
            else
                if idx == 4 and myLvl < 120 then lockReason = "Lv.120+"
                elseif idx == 6 and myLvl < 325 then lockReason = "Lv.325+"
                elseif idx == 3 and not hasPass("StandSlot1") then lockReason = "Pass"
                elseif idx == 5 and not hasPass("StandSlot2") then lockReason = "Pass"
                elseif idx >= 7 and (idx - 6) > extra then lockReason = "Buy" end
            end
            if lockReason == "Level" and slotDef and slotDef.Level then
                lockReason = "Lv." .. tostring(slotDef.Level) .. "+"
            end

            table.insert(list, {
                Index = idx, Key = key, Stand = stKey,
                Display = Fn.getStandDisplay(stKey),
                Rarity = Fn.getStandRarity(stKey),
                Attri = atKey, LockReason = lockReason,
                HasValueObj = (sVal ~= nil),
            })
        end

        if storageSlotsMod and storageSlotsMod.ByIndex then
            local ok, defs = pcall(storageSlotsMod.ByIndex, "Stand")
            if ok and type(defs) == "table" then
                for _, def in ipairs(defs) do
                    if not def.Bought or def.Bought <= extra then
                        addSlotEntry(def.Index, def)
                    end
                end
            end
        end
        for idx = 1, 6 + extra do addSlotEntry(idx, nil) end
        for _, ch in ipairs(data:GetChildren()) do
            local idxStr = string.match(ch.Name, "^Slot(%d+)Stand$")
            if idxStr then addSlotEntry(tonumber(idxStr), nil) end
        end
        table.sort(list, function(a, b) return a.Index < b.Index end)
        return list
    end

    local function closeStorageUi()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local stGui = pg and pg:FindFirstChild("StorageGui")
        if stGui and stGui:IsA("ScreenGui") then
            local tog = stGui:FindFirstChild("Toggle")
            if tog and tog:IsA("BindableEvent") then
                pcall(function() tog:Fire(false) end)
            end
            stGui.Enabled = false
        end
        local okL, lighting = pcall(game.GetService, game, "Lighting")
        if okL and lighting then
            local blur = lighting:FindFirstChild("StorageGuiBlur")
            if blur and blur:IsA("BlurEffect") then
                pcall(function()
                    blur.Enabled = false
                    blur.Size = 0
                end)
            end
        end
    end

    function Fn.switchStandSlot(slotKey)
        local events = ReplicatedStorage:FindFirstChild("Events")
        local rem = events and events:FindFirstChild("SwitchStand")
        if not (rem and rem:IsA("RemoteEvent")) then return false end
        local data = LocalPlayer:FindFirstChild("Data")
        local stVal = data and data:FindFirstChild("Stand")
        local before = stVal and stVal.Value

        local hasRemotePass = (LocalPlayer:GetAttribute("Gamepass_RemoteStorage") == true)
        if hasRemotePass then
            pcall(function() rem:FireServer(slotKey) end)
        else
            local prevTalking = State.TalkingToNpc
            State.TalkingToNpc = true
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local prevCF = hrp and hrp.CFrame or nil
            local guardConns = {}
            local function addGuard(conn)
                if conn then table.insert(guardConns, conn) end
            end
            local openTradingRem = events:FindFirstChild("OpenTradingGui")
            if openTradingRem and openTradingRem:IsA("RemoteEvent") then
                addGuard(openTradingRem.OnClientEvent:Connect(function()
                    task.defer(closeStorageUi)
                end))
            end
            local okL, lighting = pcall(game.GetService, game, "Lighting")
            if okL and lighting then
                local blur = lighting:FindFirstChild("StorageGuiBlur")
                if blur and blur:IsA("BlurEffect") then
                    addGuard(blur:GetPropertyChangedSignal("Enabled"):Connect(function()
                        if blur.Enabled then
                            blur.Enabled = false
                            blur.Size = 0
                        end
                    end))
                end
            end

            pcall(function()
                local map = workspace:FindFirstChild("Map")
                local npcs = map and map:FindFirstChild("NPCs")
                local kay = npcs and npcs:FindFirstChild("kaykepop")
                local kayDone = kay and kay:FindFirstChild("Done")
                local guiNpc = npcs and npcs:FindFirstChild("GuiBlue549")
                local guiDone = guiNpc and guiNpc:FindFirstChild("Done")
                local vergil = npcs and npcs:FindFirstChild("vergil7532")
                local vergilDone = vergil and vergil:FindFirstChild("Done")

                if kayDone and kayDone:IsA("RemoteEvent") then
                    if hrp and kay then
                        local kPos = kay:GetPivot().Position
                        if (hrp.Position - kPos).Magnitude > 18 then
                            hrp.CFrame = CFrame.new(kPos + Vector3.new(0, 2, 3))
                            hrp.AssemblyLinearVelocity = Vector3.zero
                            task.wait(0.12)
                        end
                    end
                    kayDone:FireServer()
                    task.wait(0.28)
                end

                if guiDone and guiDone:IsA("RemoteEvent") then
                    local gPos = guiNpc and guiNpc:GetPivot().Position or Vector3.new(-2932, 273, -863)
                    if hrp and hrp.Parent then
                        hrp.CFrame = CFrame.new(gPos + Vector3.new(0, 2, 3))
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        task.wait(0.12)
                    end
                    guiDone:FireServer()
                    task.wait(0.25)
                end

                closeStorageUi()

                rem:FireServer(slotKey)

                local waitEnd = os.clock() + 1.5
                while stVal and stVal.Value == before and os.clock() < waitEnd do
                    task.wait(0.06)
                end
                task.wait(0.12)

                if vergilDone and vergilDone:IsA("RemoteEvent") then
                    vergilDone:FireServer()
                    task.wait(0.22)
                end
                closeStorageUi()
                local cNow = LocalPlayer.Character
                local hNow = cNow and cNow:FindFirstChild("HumanoidRootPart")
                if hNow and prevCF then
                    hNow.CFrame = prevCF
                    hNow.AssemblyLinearVelocity = Vector3.zero
                end
            end)
            task.delay(0.75, function()
                closeStorageUi()
                for _, c in ipairs(guardConns) do
                    pcall(function() c:Disconnect() end)
                end
            end)
            State.TalkingToNpc = prevTalking
        end

        local deadline = os.clock() + 1.5
        while stVal and stVal.Value == before and os.clock() < deadline do
            task.wait(0.06)
        end
        task.wait(0.15)
        if Fn.refreshMobList and (State.FarmSubTab == "Skills" or State.FarmSubTab == "Storage") then pcall(Fn.refreshMobList) end
        if Fn.refreshRollStorage then pcall(Fn.refreshRollStorage) end
        if Fn.updateRollInfoBox then pcall(Fn.updateRollInfoBox) end
        return (stVal and stVal.Value ~= before) or false
    end

    local LUCK_ATTRIS = {
        ["Clover Fortune"] = true,
        ["Lucky"] = true,
        ["Harvest Moon"] = true,
        ["Trick or Treat"] = true,
    }
    local LUCK_STANDS = {
        GE = true,
        GER = true,
    }
    local function formatStandSigTitle(stKey, atKey, prefix)
        local disp = Fn.getStandDisplay(stKey)
        local luckTag = (LUCK_ATTRIS[atKey] or LUCK_STANDS[stKey]) and "[Luck ★] " or ""
        local attrPart = (atKey and atKey ~= "" and atKey ~= "None") and (" [" .. atKey .. "]") or ""
        return luckTag .. prefix .. disp .. attrPart
    end

    function Fn.getStandSwitcherOptions(includeSameAsFarm)
        local opts = { { Title = "Off (No Auto Switch)", Key = "None" } }
        if includeSameAsFarm then
            table.insert(opts, { Title = "Same as Farm Stand", Key = "Same" })
        end
        local seen = {}
        local data = LocalPlayer:FindFirstChild("Data")
        local curSt = data and data:FindFirstChild("Stand") and tostring(data.Stand.Value) or "None"
        local curAt = data and data:FindFirstChild("Attri") and tostring(data.Attri.Value) or "None"
        if curSt == "" then curSt = "None" end
        if curAt == "" then curAt = "None" end
        if curSt ~= "None" then
            local sig = curSt .. "|" .. curAt
            seen[sig] = true
            table.insert(opts, {
                Title = formatStandSigTitle(curSt, curAt, "(Active) "),
                Key = sig,
            })
        end
        for _, sl in ipairs(Fn.getStandStorageSlots()) do
            if not sl.LockReason and sl.Stand ~= "None" then
                local sig = sl.Stand .. "|" .. sl.Attri
                if not seen[sig] then
                    seen[sig] = true
                    table.insert(opts, {
                        Title = formatStandSigTitle(sl.Stand, sl.Attri, "Slot " .. tostring(sl.Index) .. ": "),
                        Key = sig,
                    })
                end
            end
        end
        return opts
    end

    local lastAutoSwitchAt = 0
    function Fn.ensureStandSignature(targetSig)
        if not targetSig or targetSig == "None" or targetSig == "" then return false end
        local data = LocalPlayer:FindFirstChild("Data")
        if not data then return false end
        local curSt = data:FindFirstChild("Stand") and tostring(data.Stand.Value) or "None"
        local curAt = data:FindFirstChild("Attri") and tostring(data.Attri.Value) or "None"
        if curSt == "" then curSt = "None" end
        if curAt == "" then curAt = "None" end
        if (curSt .. "|" .. curAt) == targetSig then return true end

        local now = os.clock()
        if (now - lastAutoSwitchAt) < 2.5 then return false end
        local hasRemotePass = (LocalPlayer:GetAttribute("Gamepass_RemoteStorage") == true)
        if Fn.isInLair and Fn.isInLair() and not hasRemotePass then
            return false
        end
        for _, sl in ipairs(Fn.getStandStorageSlots()) do
            if not sl.LockReason and sl.Stand ~= "None" then
                if (sl.Stand .. "|" .. sl.Attri) == targetSig then
                    lastAutoSwitchAt = now
                    return Fn.switchStandSlot(sl.Key)
                end
            end
        end
        return false
    end
end

-- ==========================================
-- �к���ҹ��ʨҡ Data.Quests & NPCs
-- ==========================================
function S.parseQuestInfo(q)
    local qType = q:FindFirstChild("Type")
    local completed = q:FindFirstChild("Completed")
    local kills = q:FindFirstChild("Kills")
    local maxKills = q:FindFirstChild("MaxKills")
    local kVal = kills and kills.Value or 0
    local mVal = maxKills and maxKills.Value or 1
    local isDone = (completed and completed.Value == true) or (kVal >= mVal)
    local enemy = q:FindFirstChild("Enemy")
    local primary = enemy and enemy.Value or ""
    local targets = {}
    if primary ~= "" then targets[primary] = true end
    local extra1 = q:FindFirstChild("ExtraData1")
    local exVal = extra1 and extra1.Value or ""
    if string.sub(exVal, 1, 8) == "Targets:" then
        for _, name in ipairs(string.split(string.sub(exVal, 9), "|")) do
            if name ~= "" then
                targets[name] = true
                if primary == "" then primary = name end
            end
        end
    end
    local title = q:FindFirstChild("Title")
    local des = q:FindFirstChild("Des")
    return {
        Folder = q, Name = q.Name,
        Type = qType and qType.Value or "",
        Title = title and title.Value or q.Name,
        Des = des and des.Value or ("Defeat " .. primary),
        Primary = primary, Targets = targets,
        Kills = kVal, MaxKills = mVal, Done = isDone,
    }
end

function Fn.findQuestGiverFor(questFolderName)
    local map = workspace:FindFirstChild("Map")
    local npcs = map and map:FindFirstChild("NPCs")
    if not npcs or not questFolderName then return nil end
    for _, npc in ipairs(npcs:GetChildren()) do
        if npc:GetAttribute("QuestName") == questFolderName then return npc end
    end
    return nil
end

function Fn.findBestQuestGiver()
    local myLvl = Fn.getMyLevel()
    local map = workspace:FindFirstChild("Map")
    local npcs = map and map:FindFirstChild("NPCs")
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local myPos = hrp and hrp.Position or Vector3.new(-330, 66, -560)

    local bestNpc, bestReq, bestDist = nil, -1, math.huge
    if npcs then
        for _, npc in ipairs(npcs:GetChildren()) do
            local qName = npc:GetAttribute("QuestName")
            local qReq = npc:GetAttribute("QuestLevelReq")
            local qSide = npc:GetAttribute("QuestSide")
            if qName and qReq and qReq <= myLvl and not qSide then
                local pos = npc:GetPivot().Position
                local zoneOk = true
                if pos.X > 3500 and pos.X < 5000 and myLvl < 65 then zoneOk = false end
                if pos.X > 25000 and myLvl < 90 then zoneOk = false end
                if zoneOk then
                    local dist = (pos - myPos).Magnitude
                    if qReq > bestReq or (qReq == bestReq and dist < bestDist) then
                        bestNpc, bestReq, bestDist = npc, qReq, dist
                    end
                end
            end
        end
    end
    local fallback = Cfg.LEVEL_GUIDE[1]
    for _, g in ipairs(Cfg.LEVEL_GUIDE) do
        if myLvl >= g.Level and g.Mob then fallback = g end
    end
    return bestNpc, fallback
end

function Fn.getActiveKillQuest()
    local data = LocalPlayer:FindFirstChild("Data")
    local quests = data and data:FindFirstChild("Quests")
    if not quests then return nil end
    if State.SelectedQuestName then
        local q = quests:FindFirstChild(State.SelectedQuestName)
        if not q then return nil end
        local info = S.parseQuestInfo(q)
        if info.Type == "Kill" and not info.Done and next(info.Targets) then return info end
        return nil
    end
    for _, q in ipairs(quests:GetChildren()) do
        local info = S.parseQuestInfo(q)
        if info.Type == "Kill" and not info.Done and next(info.Targets) then return info end
    end
    return nil
end

function Fn.hasCompletedQuest()
    local data = LocalPlayer:FindFirstChild("Data")
    local quests = data and data:FindFirstChild("Quests")
    if not quests then return false, nil end
    if State.SelectedQuestName then
        local q = quests:FindFirstChild(State.SelectedQuestName)
        if not q then return false, nil end
        local info = S.parseQuestInfo(q)
        if info.Done then return true, q end
        return false, nil
    end
    for _, q in ipairs(quests:GetChildren()) do
        local info = S.parseQuestInfo(q)
        if info.Done then return true, q end
    end
    return false, nil
end

function Fn.getQuestSummary()
    local data = LocalPlayer:FindFirstChild("Data")
    local quests = data and data:FindFirstChild("Quests")
    if not quests then return "No Quest" end
    local list = quests:GetChildren()
    if #list == 0 then
        if State.SelectedQuestName then
            return string.format("Locked: %s", tostring(State.SelectedQuestName))
        end
        return "No Active Quest"
    end
    local q = (State.SelectedQuestName and quests:FindFirstChild(State.SelectedQuestName)) or list[1]
    local info = S.parseQuestInfo(q)
    return string.format("%s (%d/%d)%s", tostring(info.Primary ~= "" and info.Primary or info.Title),
        info.Kills, info.MaxKills, info.Done and " [Done]" or "")
end

function Fn.setSelectedQuest(qName, npcPosFallback)
    State.SelectedQuestName = qName
    State.CurrentTarget = nil
    if qName then
        local npc = Fn.findQuestGiverFor(qName)
        if npc then
            State.SelectedQuestNpcPos = npc:GetPivot().Position
        elseif npcPosFallback then
            State.SelectedQuestNpcPos = npcPosFallback
        else
            local data = LocalPlayer:FindFirstChild("Data")
            local quests = data and data:FindFirstChild("Quests")
            local q = quests and quests:FindFirstChild(qName)
            local enemy = q and q:FindFirstChild("Enemy") and q.Enemy.Value or ""
            State.SelectedQuestNpcPos = nil
            for _, g in ipairs(Cfg.LEVEL_GUIDE) do
                if g.NpcAttr == qName or (enemy ~= "" and g.Mob == enemy) then
                    State.SelectedQuestNpcPos = g.NpcPos
                    break
                end
            end
        end
    else
        State.SelectedQuestNpcPos = nil
    end
    if Fn.syncAllButtons then Fn.syncAllButtons() end
end

function Fn.setSelectedMob(mobName)
    State.SelectedMob = mobName
    State.SelectedMobs = {}
    State.SelectedMobOrder = {}
    if mobName and mobName ~= "" then
        State.SelectedMobs[mobName] = true
        table.insert(State.SelectedMobOrder, mobName)
    end
    State.CurrentTarget = nil
    if Fn.syncAllButtons then Fn.syncAllButtons() end
end

function Fn.getOrderedSelectedMobs()
    local res = {}
    local seen = {}
    if type(State.SelectedMobOrder) == "table" and type(State.SelectedMobs) == "table" then
        for _, nm in ipairs(State.SelectedMobOrder) do
            if State.SelectedMobs[nm] and not seen[nm] then
                seen[nm] = true
                table.insert(res, nm)
            end
        end
    end
    if type(State.SelectedMobs) == "table" then
        for nm, v in pairs(State.SelectedMobs) do
            if v and not seen[nm] then
                seen[nm] = true
                table.insert(res, nm)
            end
        end
    end
    if #res == 0 and State.SelectedMob and State.SelectedMob ~= "" then
        table.insert(res, State.SelectedMob)
    end
    return res
end

S.Players = Players
S.ReplicatedStorage = ReplicatedStorage
S.CollectionService = CollectionService
S.RunService = RunService
S.TweenService = TweenService
S.TextService = TextService
S.UserInputService = UserInputService
S.HttpService = HttpService
S.TeleportService = TeleportService
S.VirtualUser = VirtualUser
S.LocalPlayer = LocalPlayer
S.Living = Living
S.VfxFolder = VfxFolder
S.guiParent = guiParent
S.Cfg = Cfg
S.State = State
S.TrackedItems = TrackedItems
S.AggroedAt = AggroedAt
S.RespawnData = RespawnData
S.Conns = Conns
S.UI = UI
S.Fn = Fn
return S