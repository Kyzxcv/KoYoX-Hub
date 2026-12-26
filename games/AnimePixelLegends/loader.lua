--====================================================================
--  KOYOX | ANIME PIXEL LEGENDS v2.6 (TACTICAL FORMATION + KIT AI)
--  Build #7 | PlaceId: 127888232241302 | GameId: 10774764208
--  100% Server-Verified Remotes + Exact Meta.FighterStats DPS Engine:
--    1. Team AI: Exact Effective DPS/EHP Math (Meta.FighterStats) + 2.0x
--       Element Counter + S+/S Tier List + Real Team-Up Stat Synergy
--    2. Gear Tree: Official DPS/Tank/Support Upgrade Tree Auto-Equip,
--       Auto-Lock R6+/Tree, Safe Salvage & Auto-Upgrade (+10)
--    3. Safe Mode Orchestrator: Zero-Interrupt Boss Rush <-> Raid Loop
--       (Gun/Golem/Twin with real win counter) <-> Story Push
--    4. Daily & Buffs: Auto Ramen Cook/Eat (Gems/DPS), Smart Tavern
--       Collect + Idle Send, Auto Claim All, Smart Bag Open, Auto XP
--       Scrolls, Smart Summon & Promo Codes
--    5. Multi-Account Perf: Disable 3D, FPS Cap, Anti-AFK & Velvet UI
--  Hotkeys: [RightShift] Minimize Bubble | [End] Silent Stealth Hide
--====================================================================

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService       = game:GetService("HttpService")
local UserInputService  = game:GetService("UserInputService")
local VirtualUser       = game:GetService("VirtualUser")

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_APL_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_APL_SHUTDOWN, true)
    env.__KOYOX_APL_SHUTDOWN = nil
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
    warn("[KoYoX AnimePixelLegends] Missing KoYoX/KoYoX_UI.lua!")
    return
end

-- ====================================================================
-- Persistent Config (Saved to KoYoX/apl_cfg.json)
-- ====================================================================
local CFG_FILE = "KoYoX/apl_cfg.json"
local CFG = {
    -- Smart Boss Counter-Team AI
    CounterBoss      = "gun",       -- gun | golem | twin | skull | void
    TeamComp         = "2dps_2sup", -- 2dps_2sup | 3dps_1sup | 2dps_1tank_1sup | 4dps
    UseTeamUpBonus   = true,        -- Factor exact Team-Up pair stats (+ATK/SP/Crit/DR)
    MinUnitLevel     = 40,          -- Ignore unleveled Lv 1 heroes unless lowered
    SyncGearOnSwap   = true,        -- Auto re-equip Progression Tree gear right after swap
    AutoSwapOnRaid   = true,        -- Auto swap Counter-Team + Gear before each Raid boss

    -- Gear Progression Tree
    AutoEquipTree    = false,
    AutoLockTree     = true,
    AutoSalvageJunk  = false,
    SalvageMaxRarity = 4,           -- Salvage unlocked non-tree gear <= this rarity (1..5)
    KeepPerTreeType  = 2,           -- Keep top N copies per Progression Tree gear type
    AutoUpgradeGear  = false,
    UpgradeKeepGems  = 10000,       -- Gem floor for gear upgrading

    -- Safe Mode Orchestrator (World Boss / Boss Rush / Raid Loop / Story)
    AutoWorldBoss    = false,       -- Auto joins live World Boss when active (Light 2.0x!)
    AutoRaidLoop     = false,
    RaidTarget       = "loop",      -- loop | gun | golem | twin
    RaidDiff         = 0,           -- 0 = Auto Best | 1 = Normal | 2 = Nightmare | 3 = Abyss
    RaidWinsPerBoss  = 3,           -- Wins per boss before rotating in Loop mode
    AutoBossRush     = false,       -- Enters Boss Rush cleanly when cooldown == 0
    AutoStory        = false,       -- Push Story when Raid & Boss Rush are off

    -- Daily, Ramen, Tavern, Crests, Dupes, Claims & Summon
    AutoRamen        = false,       -- Auto cook & eat best food when buff expires
    RamenFocus       = "gems",      -- gems (Parfait/Taiyaki) | dps (DragonBun/FireCurry/ShavedIce)
    AutoTavernCollect= true,        -- Auto collect finished Tavern missions
    AutoTavernSend   = false,       -- Auto dispatch idle (non-team) heroes on Tavern quests
    AutoClaimRewards = true,        -- Auto claim daily / group / offline / milestones
    AutoGuildBags    = true,        -- Auto open Guild & WorldBoss bags when count > 0
    AutoLevelTeam    = false,       -- Auto feed XP scrolls to active team heroes < Lv80
    AutoDupeStarUp   = true,        -- Auto feed dupes to Star-Up owned units
    AutoCrestRoll    = false,       -- Smart auto-roll Crests for active team up to Target Rarity
    CrestTargetRarity= 4,           -- Stop rolling unit's Crest once rarity >= this (3=Leg, 4=Mythic)
    CrestKeepTokens  = 200,         -- Reserve Crest tokens

    AutoSummon       = false,
    SummonBanner     = "standard",  -- standard | goldenage | queenshounds | cloverrivals | tempest | magus | greattomb | adolla
    SummonTier       = "normal",    -- normal | gold | diamond
    SummonBatch      = 50,          -- 50 (BigPulls) | 10 | 1
    SummonKeepGems   = 50000,       -- Gem reserve stop
    SummonStopMythic = false,       -- Pause Auto-Summon on Mythic/Secret pull
    AutoFreePull     = true,

    -- Showcase HUD, Performance & Anti-AFK
    ShowMiniHUD      = true,        -- Floating Kuromi Velvet Telemetry Bar (Gems/hr, DPS, Mode)
    Disable3D        = false,
    FPSCap           = 0,           -- 0 = default, 15..120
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
-- Identity-Safe Game Module Loader & Caller (Prevents Identity 8 -> 2!)
-- ====================================================================
local function reqMod(parent, name)
    local m = parent and parent:FindFirstChild(name)
    if not (m and m:IsA("ModuleScript")) then return nil end
    local res, done = nil, false
    task.spawn(function()
        local ok, r = pcall(require, m)
        if ok and type(r) == "table" then res = r end
        done = true
    end)
    local dl = os.clock() + 1.5
    while not done and os.clock() < dl do task.wait() end
    return res
end

local function safeModCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local args = { ... }
    local res, done = nil, false
    task.spawn(function()
        local ok, r = pcall(fn, table.unpack(args))
        if ok then res = r end
        done = true
    end)
    local dl = os.clock() + 1.0
    while not done and os.clock() < dl do task.wait() end
    return res
end

local SharedFolder = ReplicatedStorage:FindFirstChild("Shared")
local ClientFolder = ReplicatedStorage:FindFirstChild("Client")
local Remotes      = ReplicatedStorage:FindFirstChild("Remotes")

local DefsMod      = reqMod(SharedFolder, "Defs")
local EquipMod     = reqMod(SharedFolder, "Equip")
local ElementsMod  = reqMod(SharedFolder, "Elements")
local PassivesMod  = reqMod(SharedFolder, "Passives")
local BossRushMod  = reqMod(SharedFolder, "BossRush")
local StoryMod     = reqMod(SharedFolder, "Story")
local MetaMod      = reqMod(SharedFolder, "Meta")
local RamenMod     = reqMod(SharedFolder, "Ramen")
local TavernMod    = reqMod(SharedFolder, "Tavern")
local CrestsMod    = reqMod(SharedFolder, "Crests")
local PlayerData   = reqMod(ClientFolder, "PlayerData")

local function getRemote(name)
    return Remotes and Remotes:FindFirstChild(name) or nil
end

local function invokeRem(name, ...)
    local rf = getRemote(name)
    if not (rf and rf:IsA("RemoteFunction")) then return false, "Missing remote: " .. tostring(name) end
    local args = { ... }
    local ok, res = pcall(function()
        return rf:InvokeServer(table.unpack(args))
    end)
    return ok, res
end

local function fireRem(name, ...)
    local re = getRemote(name)
    if not re then return false, "Missing remote: " .. tostring(name) end
    local args = { ... }
    if re:IsA("RemoteEvent") then
        local ok = pcall(function() re:FireServer(table.unpack(args)) end)
        return ok, ok and "OK" or "FireServer error"
    elseif re:IsA("RemoteFunction") then
        local ok, res = pcall(function() return re:InvokeServer(table.unpack(args)) end)
        return ok, res
    end
    return false, "Invalid remote type"
end

local function readSnapshot()
    if not (PlayerData and type(PlayerData.Get) == "function") then return nil end
    local d = safeModCall(PlayerData.Get)
    return type(d) == "table" and d or nil
end

local function fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
    if n >= 1e3 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end

local function fmtTime(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    if sec <= 0 then return "READY!" end
    local m = math.floor(sec / 60)
    local s = sec % 60
    if m >= 60 then
        return string.format("%dh %dm", math.floor(m / 60), m % 60)
    end
    return string.format("%dm %02ds", m, s)
end

local function getRawUnitRole(unitId)
    local r = DefsMod and safeModCall(DefsMod.Role, unitId)
    if type(r) == "string" and r ~= "" then return string.lower(r) end
    return "dps"
end

local function getGearRole(unitId)
    local r = getRawUnitRole(unitId)
    if r == "healer" or r == "support" then return "support" end
    if r == "tank" then return "tank" end
    return "dps"
end

local function getUnitElem(unitId)
    if ElementsMod and type(ElementsMod.Chars) == "table" and type(ElementsMod.Chars[unitId]) == "string" then
        return string.lower(ElementsMod.Chars[unitId])
    end
    return "neutral"
end

local function getUnitDef(unitId)
    if DefsMod and type(DefsMod.Chars) == "table" and type(DefsMod.Chars[unitId]) == "table" then
        return DefsMod.Chars[unitId]
    end
    return nil
end

local function getUnitDisplayName(unitId)
    local u = getUnitDef(unitId)
    if u and type(u.name) == "string" and u.name ~= "" then return u.name end
    return tostring(unitId)
end

-- ====================================================================
-- EXACT COMBAT MATH ENGINE (Meta.FighterStats + Elements 2.0x + TeamUp)
-- ====================================================================
local ELEM_BEATS = { water = "fire", fire = "nature", nature = "water" }
local ELEM_RIVAL = { light = "dark", dark = "light" }

local function getElemMult(attackerElem, defenderElem)
    if not attackerElem or not defenderElem then return 1.0 end
    local a, d = string.lower(attackerElem), string.lower(defenderElem)
    if ELEM_BEATS[a] == d then return 2.0 end
    if ELEM_BEATS[d] == a then return 0.5 end
    if ELEM_RIVAL[a] == d then return 2.0 end
    return 1.0
end

local BOSS_INFO = {
    gun   = { name = "Gun Devil (Arsenal Horror)", raidId = "raid_gun", foe = "raid_gun", elem = "fire",   counter = "WATER" },
    golem = { name = "Siege Golem",                raidId = "rb_golem", foe = "rb_golem", elem = "nature", counter = "FIRE"  },
    twin  = { name = "Twin Devils (Fused)",        raidId = "rb_twin",  foe = "rb_twin",  elem = "dark",   counter = "LIGHT" },
    skull = { name = "Skeleton Knight / Secret",   raidId = "rb_skull", foe = "rb_skull", elem = "light",  counter = "DARK"  },
    void  = { name = "Void / World / Guild Boss",  raidId = "rb_void",  foe = "rb_void",  elem = "dark",   counter = "LIGHT" },
}

local RAID_ID_TO_SHORT = {
    raid_gun = "gun",
    rb_golem = "golem",
    rb_twin  = "twin",
    rb_skull = "skull",
    rb_void  = "void",
}

local function getBossElem(bossKey)
    local shortKey = RAID_ID_TO_SHORT[bossKey] or bossKey
    local info = BOSS_INFO[shortKey] or BOSS_INFO.gun
    if ElementsMod and type(ElementsMod.Foes) == "table" and type(ElementsMod.Foes[info.foe]) == "string" then
        return string.lower(ElementsMod.Foes[info.foe])
    end
    return info.elem
end

-- ProGameGuides Tier List Meta Weights (mapped directly to RS.Shared.Defs.Chars IDs)
local TIER_SCORE = {
    soulking      = { tier = "S+", mult = 1.32 },
    despair       = { tier = "S+", mult = 1.30 },
    lioness       = { tier = "S+", mult = 1.28 },
    moonfang      = { tier = "S+", mult = 1.28 },
    herox         = { tier = "S",  mult = 1.20 },
    ashknight     = { tier = "S",  mult = 1.20 },
    firefoot      = { tier = "S",  mult = 1.19 },
    tempest       = { tier = "S",  mult = 1.19 },
    contractqueen = { tier = "S",  mult = 1.19 },
    windspirit    = { tier = "S",  mult = 1.18 },
    overseer      = { tier = "S",  mult = 1.18 },
    scientist     = { tier = "S",  mult = 1.18 },
    sorcerer      = { tier = "S",  mult = 1.18 },
    antimagic     = { tier = "S",  mult = 1.17 },
    pride         = { tier = "S",  mult = 1.17 },
    flamemask     = { tier = "S",  mult = 1.17 },
    sawtooth      = { tier = "S",  mult = 1.16 },
    crimsonhound  = { tier = "S",  mult = 1.16 },
    hawk          = { tier = "S",  mult = 1.15 },
    swordsman     = { tier = "S",  mult = 1.15 },
    shadow        = { tier = "S",  mult = 1.15 },
    elias         = { tier = "S",  mult = 1.14 },
    knight        = { tier = "S",  mult = 1.14 },
    herohunter    = { tier = "S",  mult = 1.14 },
    watergod      = { tier = "A",  mult = 1.12 },
    braid         = { tier = "A",  mult = 1.12 },
    goddess       = { tier = "A",  mult = 1.10 },
    chise         = { tier = "A",  mult = 1.10 },
    golden        = { tier = "A",  mult = 1.10 },
    curse         = { tier = "A",  mult = 1.10 },
    dragonsaint   = { tier = "A",  mult = 1.08 },
    shieldhero    = { tier = "A",  mult = 1.08 },
    avenger       = { tier = "A",  mult = 1.08 },
    warlord       = { tier = "A",  mult = 1.06 },
    limitless     = { tier = "A",  mult = 1.06 },
    bald          = { tier = "A",  mult = 1.06 },
    tyrant        = { tier = "A",  mult = 1.06 },
    archdevil     = { tier = "A",  mult = 1.06 },
    valkyrie      = { tier = "A",  mult = 1.04 },
    witch         = { tier = "A",  mult = 1.04 },
    light         = { tier = "A",  mult = 1.04 },
    rejector      = { tier = "A",  mult = 1.04 },
}

-- Dynamic Team-Up Synergy lookup with EXACT pair stat bonuses from RS.Shared.Passives.TeamUps!
local TEAMUP_PARTNERS = {}
if PassivesMod and type(PassivesMod.TeamUps) == "table" then
    for _, tu in ipairs(PassivesMod.TeamUps) do
        if type(tu) == "table" and type(tu.keys) == "table" then
            local p = type(tu.pair) == "table" and tu.pair or {}
            local multBoost = 1.0
                + (tonumber(p.atk) or 0) * 0.70
                + (tonumber(p.sp) or 0) * 0.35
                + (tonumber(p.crit) or 0) * 0.45
                + (tonumber(p.critDmg) or 0) * 0.30
                + (tonumber(p.spd) or 0) * 0.50
                + (tonumber(p.dr) or 0) * 0.35
                + (tonumber(p.hp) or 0) * 0.20
            for _, k1 in ipairs(tu.keys) do
                TEAMUP_PARTNERS[k1] = TEAMUP_PARTNERS[k1] or {}
                for _, k2 in ipairs(tu.keys) do
                    if k2 ~= k1 then
                        TEAMUP_PARTNERS[k1][k2] = {
                            name = tostring(tu.name or "TeamUp"),
                            mult = math.clamp(multBoost, 1.15, 1.75),
                        }
                    end
                end
            end
        end
    end
end

-- Parse real boss-fighting utility directly from unit's Special description (Guard, Weaken, Cleanse, Stun, Armor Break!)
local function calcKitUtilityMult(desc, rawRole)
    if type(desc) ~= "string" or desc == "" then return 1.0 end
    local up = string.upper(desc)
    local mult = 1.0
    if rawRole == "support" or rawRole == "healer" then
        if string.find(up, "GUARD", 1, true) or string.find(up, "SHIELD", 1, true) then mult = mult + 0.30 end
        if string.find(up, "WEAKEN", 1, true) then mult = mult + 0.28 end
        if string.find(up, "WASHED AWAY", 1, true) or string.find(up, "CLEANSE", 1, true) then mult = mult + 0.24 end
        if string.find(up, "ARMOR BREAK", 1, true) then mult = mult + 0.22 end
        if string.find(up, "MIGHT", 1, true) then mult = mult + 0.22 end
        if string.find(up, "HASTE", 1, true) then mult = mult + 0.16 end
        if string.find(up, "STUN", 1, true) or string.find(up, "FREEZE", 1, true) then mult = mult + 0.15 end
        if string.find(up, "REVIVE", 1, true) or string.find(up, "UNDYING", 1, true) then mult = mult + 0.28 end
        if string.find(up, "SLOW", 1, true) then mult = mult + 0.10 end
    else -- dps / balanced / tank
        if string.find(up, "STUN", 1, true) or string.find(up, "FLATTENED", 1, true) then mult = mult + 0.18 end
        if string.find(up, "ARMOR BREAK", 1, true) then mult = mult + 0.18 end
        if string.find(up, "WEAKEN", 1, true) or string.find(up, "GUARD", 1, true) then mult = mult + 0.12 end
        if string.find(up, "BURN", 1, true) or string.find(up, "BLEED", 1, true) then mult = mult + 0.08 end
    end
    return mult
end

-- Exact gear-fair stat calculator using game's Meta.FighterStats + Kit Utility!
local function calcExactUnitMetrics(d, uid, bossElem)
    local u = getUnitDef(uid)
    local rar = u and tonumber(u.rarity or u.r or u.rar) or 1
    local nLv = tonumber(d.lv and d.lv[uid]) or 1
    local evo = (type(d.evo) == "table" and d.evo[uid] == true)
    local elem = getUnitElem(uid)
    local eMult = getElemMult(elem, bossElem)
    local rawRole = getRawUnitRole(uid)
    -- Keep HEALER and SUPPORT in separate buckets so teams always have BOTH Heal + Guard/Weaken/Buff!
    local bucket = (rawRole == "healer") and "healer"
        or ((rawRole == "support") and "support"
        or ((rawRole == "tank") and "tank" or "dps"))
    local tInfo = TIER_SCORE[uid] or { tier = (rar >= 4 and "S" or "B"), mult = (rar >= 4 and 1.12 or 1.0) }

    local fs = MetaMod and safeModCall(MetaMod.FighterStats, d, uid)
    local effDPS, tankEHP, supVal, realHP = 0, 0, 0, 5000
    local kitMult = 1.0

    if type(fs) == "table" and tonumber(fs.baseAtk) and tonumber(fs.baseAtk) > 0 then
        local spDesc = (type(fs.form) == "table" and type(fs.form.special) == "table") and fs.form.special.desc or ""
        kitMult = calcKitUtilityMult(spDesc, rawRole)

        -- Use gear-fair baseAtk/baseHp + passive/crest/bond/pet (so benched units aren't unfairly penalized for 0 gear!)
        local pv   = type(fs.passive) == "table" and fs.passive or {}
        local cr   = type(fs.crest) == "table" and fs.crest or {}
        local bnd  = type(fs.bond) == "table" and fs.bond or {}
        local pet  = type(fs.pet) == "table" and fs.pet or {}

        local atkPct = (tonumber(pv.atk) or 0) + (tonumber(cr.atk) or 0) + (tonumber(bnd.atk) or 0) + (tonumber(pet.atk) or 0)
        local hpPct  = (tonumber(pv.hp) or 0) + (tonumber(cr.hp) or 0) + (tonumber(bnd.hp) or 0) + (tonumber(pet.hp) or 0)
        local fairAtk = (tonumber(fs.baseAtk) or 100) * (1 + atkPct)
        local fairHp  = (tonumber(fs.baseHp) or 500) * (1 + hpPct)
        realHP = tonumber(fs.hp) or fairHp

        local baseInt  = (type(fs.form) == "table" and tonumber(fs.form.interval)) or tonumber(fs.interval) or 1.2
        local spdPct   = (tonumber(pv.spd) or 0) + (tonumber(cr.spd) or 0)
        local interval = math.max(baseInt / (1 + spdPct), 0.30)

        local crit     = math.clamp(0.10 + (tonumber(pv.crit) or 0) + (tonumber(cr.crit) or 0), 0, 1)
        local critMult = math.max(2.0 + (tonumber(pv.critDmg) or 0) + (tonumber(cr.critDmg) or 0), 1.5)
        local sp       = math.max(1.0 + (tonumber(pv.sp) or 0) + (tonumber(cr.sp) or 0), 0.5)
        local gain     = math.max(tonumber(fs.gain) or 25, 10)
        local dr       = math.clamp((tonumber(pv.dr) or 0) + (tonumber(cr.dr) or 0), 0, 0.80)
        local dodge    = math.clamp((tonumber(pv.dodge) or 0) + (tonumber(cr.dodge) or 0), 0, 0.65)

        local expectedCrit = 1 + crit * (critMult - 1)
        local autoDPS = (fairAtk * expectedCrit) / interval
        local ultFactor = 1 + 0.35 * sp * (gain / 25)
        effDPS = autoDPS * ultFactor * eMult
        tankEHP = fairHp / ((1 - dr) * (1 - dodge))
        -- Survival + Utility score for Supports & Healers (HP matters HUGE because they stand in Frontline Slots 1-2!)
        local elemSup = (eMult >= 1.9 and 1.15) or (eMult <= 0.6 and 0.88) or 1.0
        supVal = (fairHp ^ 0.55) * (120 + sp * 80) * kitMult * elemSup
    else
        local base = (40 + nLv * 8) * (evo and 1.5 or 1.0) * (1 + (rar - 1) * 0.35)
        effDPS = base * eMult
        tankEHP = base * 6
        supVal = base * 2
        realHP = base * 5
    end

    local roleScore = effDPS * kitMult * tInfo.mult
    if bucket == "tank" then
        local elemTank = (eMult >= 1.9 and 1.25) or (eMult <= 0.6 and 0.72) or 1.0
        roleScore = (tankEHP * 0.35 + effDPS * 0.30) * elemTank * kitMult * tInfo.mult
    elseif bucket == "healer" or bucket == "support" then
        roleScore = supVal * tInfo.mult
    end

    return {
        id = tostring(uid),
        name = getUnitDisplayName(uid),
        rar = rar,
        lv = nLv,
        evo = evo,
        bucket = bucket,
        rawRole = rawRole,
        elem = elem,
        eMult = eMult,
        tier = tInfo.tier,
        effDPS = effDPS,
        tankEHP = tankEHP,
        realHP = realHP,
        score = roleScore,
    }
end

local function computeCounterTeam(bossKey, d)
    d = d or readSnapshot()
    if not (d and type(d.lv) == "table") then return {}, "No PlayerData", 0 end

    local bossElem = getBossElem(bossKey)
    local minLv = math.clamp(tonumber(CFG.MinUnitLevel) or 40, 1, 80)

    local function collectPool(lvFloor)
        local arr = {}
        for uid, lv in pairs(d.lv) do
            local nLv = tonumber(lv) or 1
            if nLv >= lvFloor then
                table.insert(arr, calcExactUnitMetrics(d, uid, bossElem))
            end
        end
        return arr
    end

    local pool = collectPool(minLv)
    if #pool < 4 then pool = collectPool(1) end
    if #pool == 0 then return {}, "No owned units found", 0 end

    -- Separate Healer + Buffer Support so every Raid Safe team has BOTH Heal AND Guard/Weaken/Buff!
    local compSlots = { "dps", "dps", "support", "healer" }
    if CFG.TeamComp == "3dps_1sup" then
        compSlots = { "dps", "dps", "dps", "healer" }
    elseif CFG.TeamComp == "2dps_1tank_1sup" then
        compSlots = { "dps", "dps", "tank", "healer" }
    elseif CFG.TeamComp == "4dps" then
        compSlots = { "dps", "dps", "dps", "dps" }
    end

    local picked = {}
    local pickedSet = {}
    local activeTeamUps = {}

    for _, wantBucket in ipairs(compSlots) do
        local hasBucketMatch = false
        for _, c in ipairs(pool) do
            if not pickedSet[c.id] and c.bucket == wantBucket then
                hasBucketMatch = true
                break
            end
        end
        -- Fallback for support <-> healer before falling back to other roles
        local fallbackBucket = (wantBucket == "healer" and "support") or (wantBucket == "support" and "healer") or nil
        local hasFallbackMatch = false
        if not hasBucketMatch and fallbackBucket then
            for _, c in ipairs(pool) do
                if not pickedSet[c.id] and c.bucket == fallbackBucket then
                    hasFallbackMatch = true
                    break
                end
            end
        end

        local bestC, bestSc, bestTU = nil, -1, nil
        for _, c in ipairs(pool) do
            local allow = (not pickedSet[c.id]) and (
                (hasBucketMatch and c.bucket == wantBucket)
                or ((not hasBucketMatch) and hasFallbackMatch and c.bucket == fallbackBucket)
                or ((not hasBucketMatch) and (not hasFallbackMatch))
            )
            if allow then
                local tuMult, tuName = 1.0, nil
                if CFG.UseTeamUpBonus and c.eMult >= 1.0 then
                    local partners = TEAMUP_PARTNERS[c.id]
                    if partners then
                        for _, prev in ipairs(picked) do
                            local info = partners[prev.id]
                            if info then
                                tuMult = info.mult
                                tuName = info.name
                                break
                            end
                        end
                    end
                end

                local finalSc = c.score * tuMult
                if finalSc > bestSc then
                    bestSc = finalSc
                    bestC = c
                    bestTU = tuName
                end
            end
        end

        if bestC then
            pickedSet[bestC.id] = true
            table.insert(picked, bestC)
            if bestTU then table.insert(activeTeamUps, bestTU) end
        end
    end

    -- TACTICAL FORMATION ORDERING (CRITICAL FOR BOSS SURVIVAL!):
    -- Slots 1-2 = FRONTLINE (Tank > Support/Healer by HP desc)
    -- Slots 3-4 = BACKLINE  (DPS by HP desc -> squishiest Glass Cannon sits safest in Slot 4!)
    local frontRank = { tank = 1, support = 2, healer = 2, dps = 3 }
    table.sort(picked, function(a, b)
        local ra, rb = frontRank[a.bucket] or 3, frontRank[b.bucket] or 3
        if ra ~= rb then return ra < rb end
        return (a.realHP or 0) > (b.realHP or 0)
    end)

    local ids, parts = {}, {}
    local totalEffDPS = 0
    for _, p in ipairs(picked) do
        table.insert(ids, p.id)
        totalEffDPS = totalEffDPS + (tonumber(p.effDPS) or 0)
        local tag = (p.eMult >= 1.9) and "2x!" or ((p.eMult <= 0.6) and "0.5x" or "1x")
        table.insert(parts, string.format("%s [%s/%s/%s]", p.name, p.tier, string.upper(string.sub(p.elem, 1, 1)), tag))
    end
    local summary = table.concat(parts, " + ")
    if #activeTeamUps > 0 then
        summary = summary .. "  ★ " .. activeTeamUps[1]
    end
    return ids, summary, totalEffDPS
end

-- ====================================================================
-- OFFICIAL EQUIPMENT UPGRADE TREE + REAL ROLE-STAT SCORING ENGINE
-- Protects ALL R5+ Limited/Raid/Secret gear & scores by REAL stats + rarity!
-- ====================================================================
local PROGRESSION_TREE = {
    dps = {
        -- Stage 5 / R7-R8 End-Game BiS
        "eq_tw_scythe", "eq_gl_staff", "eq_sb_cannon", "eq_rd_maw",
        "eq_wb_breaker", "eq_v2_katana", "eq_ew_scythe", "eq_n2_scythe",
        "eq_c2_staff", "eq_el_lance", "eq_ef_fang", "eq_ed_flail",
        "eq_en_fan", "eq_gb_hand", "eq_s2_bat", "glacier_leash",
        -- R6 Limited / Raid Weapons (Twin Claws / Bow / Skull / Void!)
        "eq_tw_claws", "eq_tw_bow", "eq_sk_sword", "eq_sk_gauntlet",
        "eq_vd_staff", "eq_vd_behelit",
        -- R5 Raid / Boss Weapons
        "eq_rd_gun", "eq_gl_katana", "eq_wb_revolver", "eq_bl_lanza",
        "eq_c2_blade", "eq_v2_knuckle", "eq_sb_gauntlet", "eq_en_gauntlet",
        -- Stage 1-2 R4 Early/Mid
        "eq_rd_cannon", "eq_db_bracer", "eq_ff_katana",
    },
    tank = {
        "eq_sb_mantle", "eq_wb_carapace", "eq_sk_bulwark",
        "eq_tw_mantle", "eq_vd_cape", "eq_sk_cloak", "eq_sk_rose",
        "eq_rd_heart", "eq_cm_mantle", "eq_ds_mantle", "eq_el_plate",
        "eq_nr_mantle", "eq_sb_robe", "eq_ef_helm",
        "eq_rd_ribs", "eq_bl_helm", "eq_db_helmet",
    },
    support = {
        "eq_sb_throne", "eq_vd_eclipse",
        "eq_tw_pendant", "eq_sk_crown", "eq_vd_crown", "eq_vd_hand",
        "eq_sl_crown", "eq_rd_heart", "eq_ed_crown", "eq_sb_halo",
        "eq_gb_cloak", "eq_gb_cube", "eq_c2_cube", "eq_n2_book",
        "eq_sl_staff", "eq_se_brooch", "eq_gb_book",
    },
}

local TREE_PROTECTED = {}
local ROLE_RANK = { dps = {}, tank = {}, support = {} }
for role, list in pairs(PROGRESSION_TREE) do
    for idx, eqType in ipairs(list) do
        TREE_PROTECTED[eqType] = true
        ROLE_RANK[role][eqType] = idx
    end
end

local function scoreGearForRole(role, g)
    if type(g) ~= "table" or type(g.t) ~= "string" then return -1 end
    local r = tonumber(g.r) or 1
    local lv = tonumber(g.l) or 0
    local lvScale = 1 + (lv * 0.10) -- Game gives +10% stats per upgrade level!
    local s = type(g.s) == "table" and g.s or {}

    local atk     = tonumber(s.atk) or 0
    local hp      = tonumber(s.hp) or 0
    local crit    = tonumber(s.crit) or 0
    local critDmg = tonumber(s.critDmg) or 0
    local spd     = tonumber(s.spd) or 0
    local sp      = tonumber(s.sp) or 0
    local en      = tonumber(s.en) or 0
    local heal    = tonumber(s.heal) or 0
    local dr      = tonumber(s.dr) or 0
    local dodge   = tonumber(s.dodge) or 0
    local ls      = tonumber(s.ls) or 0

    -- Compute TRUE role-weighted stat power (including +10%/lv scaling!)
    local dpsStat  = (atk * 1.5 + crit * 520 + critDmg * 220 + spd * 560 + sp * 170 + ls * 260 + en * 90) * lvScale
    local tankStat = (hp * 0.24 + dr * 2800 + dodge * 1900 + ls * 850 + en * 180 + sp * 120 + atk * 0.4) * lvScale
    local supStat  = (heal * 2600 + en * 1050 + sp * 820 + spd * 320 + hp * 0.10 + dr * 450) * lvScale

    local def = EquipMod and type(EquipMod.Defs) == "table" and EquipMod.Defs[g.t]
    local hasAbility = (type(def) == "table" and def.ability ~= nil)
    local hasPassive = (type(def) == "table" and def.passive ~= nil)

    local baseStat = (role == "tank") and tankStat or ((role == "support") and supStat or dpsStat)

    -- Check whether this gear genuinely fits this role (so a Tank plate never steals a DPS slot!)
    local treeIdx = ROLE_RANK[role] and ROLE_RANK[role][g.t]
    local isOtherRoleOnly = (not treeIdx) and (
        (role == "dps" and (ROLE_RANK.tank[g.t] or ROLE_RANK.support[g.t]) and crit == 0 and critDmg == 0 and spd == 0)
        or (role == "support" and ROLE_RANK.dps[g.t] and heal == 0 and en == 0 and sp == 0)
        or (role == "tank" and ROLE_RANK.dps[g.t] and hp == 0 and dr == 0)
    )
    if isOtherRoleOnly then
        return baseStat * 0.25
    end

    -- Rarity + Active Ability + Passive power multiplier (R6/R7/R8 Limited/Raid gear properly outranks R4!)
    local rarBonus = (r >= 8 and 3400) or (r == 7 and 2600) or (r == 6 and 1850) or (r == 5 and 1150) or (r * 160)
    local abBonus = (hasAbility and 420 or 0) + (hasPassive and 220 or 0)

    -- Smart Progression Tree bonus (boosts priority within same rarity tier without letting R4 beat R6!)
    local treeBonus = 0
    if treeIdx then
        treeBonus = math.max(80, 420 - (treeIdx * 12))
    end

    return baseStat + rarBonus + abBonus + treeBonus
end

-- ====================================================================
-- CORE ACTIONS: GEAR TREE, COUNTER-TEAM, LEVEL SCROLLS, RAMEN, TAVERN
-- ====================================================================
local function runSmartEquipTree(overrideTeam)
    local d = readSnapshot()
    if not (d and type(d.gear) == "table") then return 0, "Could not read PlayerData" end
    local targetTeam = (type(overrideTeam) == "table" and #overrideTeam > 0) and overrideTeam or d.team
    if type(targetTeam) ~= "table" or #targetTeam == 0 then return 0, "No active team" end

    local allGear = {}
    for gid, g in pairs(d.gear) do
        if type(g) == "table" and type(g.t) == "string" then
            table.insert(allGear, { id = tostring(gid), data = g })
        end
    end
    if #allGear == 0 then return 0, "No gear in bag" end

    local usedIds = {}
    local equippedCount = 0
    local curEquip = type(d.equip) == "table" and d.equip or {}

    for _, unitId in ipairs(targetTeam) do
        if type(unitId) == "string" and unitId ~= "" then
            local role = getGearRole(unitId)
            local ranked = {}
            for _, item in ipairs(allGear) do
                if not usedIds[item.id] then
                    table.insert(ranked, {
                        id = item.id,
                        t = item.data.t,
                        sc = scoreGearForRole(role, item.data),
                    })
                end
            end
            table.sort(ranked, function(a, b) return a.sc > b.sc end)

            local picks, pickedTypes = {}, {}
            for _, c in ipairs(ranked) do
                if not pickedTypes[c.t] then
                    table.insert(picks, c)
                    pickedTypes[c.t] = true
                    if #picks >= 2 then break end
                end
            end
            if #picks < 2 then
                for _, c in ipairs(ranked) do
                    if #picks == 0 or c.id ~= picks[1].id then
                        table.insert(picks, c)
                        if #picks >= 2 then break end
                    end
                end
            end

            local unitCur = type(curEquip[unitId]) == "table" and curEquip[unitId] or {}
            local cur1 = tostring(unitCur[1] or "")
            local cur2 = tostring(unitCur[2] or "")

            -- Avoid same-unit slot swap conflict! If picks[1] is already in slot 2 (or picks[2] in slot 1), preserve its slot!
            if #picks == 2 then
                if picks[1].id == cur2 or picks[2].id == cur1 then
                    picks[1], picks[2] = picks[2], picks[1]
                end
            elseif #picks == 1 and picks[1].id == cur2 then
                -- Already equipped in slot 2, no need to touch
                usedIds[picks[1].id] = true
                picks = {}
            end

            for slot = 1, 2 do
                local pk = picks[slot]
                if pk then
                    usedIds[pk.id] = true
                    local curSlot = (slot == 1) and cur1 or cur2
                    if curSlot ~= pk.id then
                        local ok = invokeRem("Gear", "equip", unitId, slot, pk.id)
                        if ok then equippedCount = equippedCount + 1 end
                        task.wait(0.14)
                    end
                end
            end
        end
    end

    return equippedCount, equippedCount > 0
        and ("Equipped " .. tostring(equippedCount) .. " Progression-Tree upgrades!")
        or "Team already wears optimal Progression-Tree gear!"
end

local function applyCounterTeam(bossKey, syncGear)
    local d = readSnapshot()
    local ids, summary = computeCounterTeam(bossKey, d)
    if #ids == 0 then return false, "Could not build team!" end

    local same = (d and type(d.team) == "table" and #d.team == #ids)
    if same then
        for i = 1, #ids do
            if d.team[i] ~= ids[i] then same = false; break end
        end
    end

    if not same then
        local ok = fireRem("SetTeam", ids)
        if not ok then return false, "SetTeam remote failed!" end
        task.wait(0.35)
    end

    local eqMsg = ""
    if syncGear ~= false and CFG.SyncGearOnSwap then
        local eqCnt = runSmartEquipTree(ids)
        if eqCnt > 0 then eqMsg = " (+" .. tostring(eqCnt) .. " Gear synced)" end
    end

    return true, (same and "Already optimal: " or "Swapped: ") .. summary .. eqMsg
end

-- Auto XP Scrolls (uses verified Level:InvokeServer("scroll", unitId, tier, count)!)
local function feedScrollsToUnit(uid, d)
    d = d or readSnapshot()
    if not (d and type(d.scrolls) == "table") then return 0 end
    local curLv = tonumber(d.lv and d.lv[uid]) or 1
    if curLv >= 80 then return 0 end
    local used = 0
    for _, tier in ipairs({ "l", "m", "s" }) do
        local have = tonumber(d.scrolls[tier]) or 0
        while have > 0 and curLv < 80 do
            local batch = math.min(have, 25)
            local ok, res = invokeRem("Level", "scroll", uid, tier, batch)
            if not (ok and type(res) == "table" and res.ok ~= false) then break end
            used = used + batch
            have = have - batch
            local fresh = readSnapshot()
            curLv = tonumber(fresh and fresh.lv and fresh.lv[uid]) or (curLv + 10)
            task.wait(0.18)
        end
    end
    return used
end

local function levelUpUnleveledMetaUnits()
    local d = readSnapshot()
    if not (d and type(d.lv) == "table" and type(d.scrolls) == "table") then
        return 0, "Could not read scrolls/units"
    end
    local totalScrolls = (tonumber(d.scrolls.l) or 0) + (tonumber(d.scrolls.m) or 0) + (tonumber(d.scrolls.s) or 0)
    if totalScrolls <= 0 then return 0, "No XP Scrolls left in bag!" end

    -- Prioritize R4+ (Mythic/Secret) & S+/S Tier heroes that are still < Lv 80!
    local targets = {}
    for uid, lv in pairs(d.lv) do
        local nLv = tonumber(lv) or 1
        local u = getUnitDef(uid)
        local rar = u and tonumber(u.rarity or u.r or u.rar) or 1
        local ti = TIER_SCORE[uid]
        if nLv < 80 and (rar >= 4 or (ti and (ti.tier == "S+" or ti.tier == "S"))) then
            table.insert(targets, { id = uid, name = getUnitDisplayName(uid), rar = rar, lv = nLv })
        end
    end
    table.sort(targets, function(a, b)
        if a.rar ~= b.rar then return a.rar > b.rar end
        return a.lv < b.lv
    end)

    if #targets == 0 then return 0, "All your Mythic / S-Tier heroes are already Lv 80!" end
    local leveled = 0
    local names = {}
    for _, t in ipairs(targets) do
        local n = feedScrollsToUnit(t.id)
        if n > 0 then
            leveled = leveled + 1
            table.insert(names, t.name)
        end
    end
    return leveled, leveled > 0
        and ("Leveled up: " .. table.concat(names, ", ") .. "!")
        or "Not enough scrolls / cap reached!"
end

-- Auto Ramen Cook & Eat (Verified: Ramen:InvokeServer("cook", id, 1) & ("eat", id, false))
local RAMEN_PRIORITIES = {
    gems = { "parfait", "taiyaki", "dragonbun", "firecurry", "shavedice" },
    dps  = { "parfait", "dragonbun", "firecurry", "shavedice", "meatbone", "sushi", "dango" },
}

local function runAutoRamen(forceNow)
    local d = readSnapshot()
    if not (d and RamenMod) then return false, "No Ramen data" end

    -- Check if a food buff is ALREADY active via Ramen.Food(d) (returns remaining secs or active table)
    local activeFood = safeModCall(RamenMod.Food, d)
    local hasBuff = false
    if type(activeFood) == "number" and activeFood > 30 then
        hasBuff = true
    elseif type(activeFood) == "table" and (tonumber(activeFood.left or activeFood.ends or activeFood.time) or 0) > 30 then
        hasBuff = true
    end
    if hasBuff and not forceNow then return false, "Food buff already active" end

    local list = RAMEN_PRIORITIES[CFG.RamenFocus] or RAMEN_PRIORITIES.gems
    local foods = type(d.foods) == "table" and d.foods or {}

    -- 1. Try eating best already-cooked meal first!
    for _, mealId in ipairs(list) do
        if (tonumber(foods[mealId]) or 0) > 0 then
            local ok, res = invokeRem("Ramen", "eat", mealId, false)
            if ok and type(res) == "table" and res.ok ~= false then
                return true, "Ate " .. string.upper(mealId) .. " buff!"
            end
        end
    end

    -- 2. Otherwise cook 1 of the best available meal and eat it!
    for _, mealId in ipairs(list) do
        local canCook = safeModCall(RamenMod.CanCook, d, mealId)
        if canCook == true then
            local okC, resC = invokeRem("Ramen", "cook", mealId, 1)
            if okC and type(resC) == "table" and resC.ok ~= false then
                task.wait(0.25)
                local okE, resE = invokeRem("Ramen", "eat", mealId, false)
                if okE and type(resE) == "table" and resE.ok ~= false then
                    return true, "Cooked & Ate " .. string.upper(mealId) .. "!"
                end
            end
        end
    end
    return false, "No cookable meals / ingredients available"
end

-- Auto Tavern Collect + Smart Idle Hero Dispatch (NEVER steals active team!)
local function runAutoTavern(doCollect, doSend)
    local d = readSnapshot()
    if not (d and TavernMod) then return 0, 0 end
    local collected, sent = 0, 0

    -- 1. Collect finished runs
    if doCollect and type(d.tav) == "table" and type(d.tav.run) == "table" then
        local nowUnix = os.time()
        for slotIdx, runInfo in pairs(d.tav.run) do
            if type(runInfo) == "table" then
                local doneAt = tonumber(runInfo.doneAt or runInfo.ends or runInfo.endAt or runInfo.at) or 0
                if doneAt > 0 and nowUnix >= doneAt then
                    local ok, res = invokeRem("Tavern", "collect", slotIdx)
                    if ok and type(res) == "table" and res.ok ~= false then
                        collected = collected + 1
                    end
                    task.wait(0.15)
                end
            end
        end
    end

    -- 2. Auto-Send idle heroes onto available Tavern Board quests!
    if doSend then
        d = readSnapshot() or d
        local board = safeModCall(TavernMod.Board, d)
        local maxSlots = tonumber(safeModCall(TavernMod.SlotCount, d)) or tonumber(TavernMod.Slots) or 3
        local runningCount = 0
        if type(d.tav) == "table" and type(d.tav.run) == "table" then
            for _ in pairs(d.tav.run) do runningCount = runningCount + 1 end
        end

        if type(board) == "table" and runningCount < maxSlots then
            -- Build set of protected active team + already away units
            local busy = {}
            for _, tid in ipairs(d.team or {}) do busy[tid] = true end
            local allSent = safeModCall(TavernMod.AllSent, d)
            if type(allSent) == "table" then
                for k, v in pairs(allSent) do
                    if type(k) == "string" and v then busy[k] = true
                    elseif type(v) == "string" then busy[v] = true end
                end
            end

            -- Build list of idle owned units (prefer lower-level / spare units first so main counters stay free!)
            local idle = {}
            for uid, lv in pairs(d.lv or {}) do
                if not busy[uid] then
                    local u = getUnitDef(uid)
                    table.insert(idle, {
                        id = uid,
                        lv = tonumber(lv) or 1,
                        rar = u and tonumber(u.rarity or u.r or u.rar) or 1,
                        elem = getUnitElem(uid),
                        role = getRawUnitRole(uid),
                    })
                end
            end
            table.sort(idle, function(a, b) return a.lv < b.lv end)

            -- Track already-taken board indices
            local took = {}
            if type(d.tav) == "table" and type(d.tav.took) == "table" then
                for _, tIdx in pairs(d.tav.took) do took[tonumber(tIdx) or tIdx] = true end
            end

            for _, q in ipairs(board) do
                if runningCount >= maxSlots then break end
                local qIdx = q.idx
                local needSize = tonumber(q.size) or 2
                if qIdx and not took[qIdx] and #idle >= needSize then
                    -- Satisfy quest requirements first (element / class / rare)
                    local pick, pickSet = {}, {}
                    local reqs = type(q.reqs) == "table" and q.reqs or {}
                    local reqsOk = true

                    for _, req in ipairs(reqs) do
                        local needN = tonumber(req.n) or 1
                        local matched = 0
                        for _, u in ipairs(idle) do
                            if not busy[u.id] and not pickSet[u.id] then
                                local okM = false
                                if req.kind == "element" and u.elem == string.lower(tostring(req.v or "")) then
                                    okM = true
                                elseif req.kind == "class" and u.role == string.lower(tostring(req.v or "")) then
                                    okM = true
                                elseif req.kind == "rare" and u.rar >= 3 then
                                    okM = true
                                end
                                if okM then
                                    pickSet[u.id] = true
                                    table.insert(pick, u.id)
                                    matched = matched + 1
                                    if matched >= needN then break end
                                end
                            end
                        end
                        if matched < needN then reqsOk = false; break end
                    end

                    -- Fill remaining squad size with any idle heroes
                    if reqsOk then
                        for _, u in ipairs(idle) do
                            if #pick >= needSize then break end
                            if not busy[u.id] and not pickSet[u.id] then
                                pickSet[u.id] = true
                                table.insert(pick, u.id)
                            end
                        end
                    end

                    if reqsOk and #pick == needSize then
                        local okS, resS = invokeRem("Tavern", "send", qIdx, pick)
                        if okS and type(resS) == "table" and resS.ok ~= false then
                            sent = sent + 1
                            runningCount = runningCount + 1
                            took[qIdx] = true
                            for _, pid in ipairs(pick) do busy[pid] = true end
                            task.wait(0.22)
                        end
                    end
                end
            end
        end
    end

    return collected, sent
end

-- Auto Claim Daily / Group / Offline / All Milestones (100% verified from Rewards/Notes!)
local function runAutoClaimAll()
    local claimed = 0
    for _, key in ipairs({ "all", "daily", "group", "offline" }) do
        local ok, res = invokeRem("Claim", key)
        if ok and type(res) == "table" and res.ok == true then
            claimed = claimed + 1
        end
        task.wait(0.12)
    end
    return claimed
end

-- Smart Bag Opener (ONLY invokes when bag count > 0 — zero remote spam!)
local function runOpenBagsIfAny(d)
    d = d or readSnapshot()
    if not d then return 0 end
    local opened = 0
    if (tonumber(d.lootBags) or 0) > 0 then
        local ok = invokeRem("Guild", "openbag")
        if ok then opened = opened + 1 end
        task.wait(0.15)
    end
    if (tonumber(d.wbBags) or 0) > 0 then
        local ok = invokeRem("WorldBoss", "openbag")
        if ok then opened = opened + 1 end
        task.wait(0.15)
    end
    return opened
end

-- Auto Dupe Star-Up (Verified TeamUI remote: Level:InvokeServer("dupe", unitId))
local function runAutoDupeStarUp(d)
    d = d or readSnapshot()
    if not (d and type(d.dupes) == "table") then return 0 end
    local upgraded = 0
    for uid, cnt in pairs(d.dupes) do
        if (tonumber(cnt) or 0) > 0 then
            local ok, res = invokeRem("Level", "dupe", uid)
            if ok and type(res) == "table" and res.ok ~= false then
                upgraded = upgraded + 1
            end
            task.wait(0.14)
        end
    end
    return upgraded
end

-- Smart Auto Crest Roller (Verified CrestsUI: Crest("set", uid) -> ("roll", 1) -> ("replace") if better!)
local function getCrestRarity(crestId)
    if type(crestId) ~= "string" or crestId == "" then return 0 end
    if CrestsMod and type(CrestsMod.Defs) == "table" and type(CrestsMod.Defs[crestId]) == "table" then
        return tonumber(CrestsMod.Defs[crestId].r or CrestsMod.Defs[crestId].rarity) or 1
    end
    return 1
end

local function runSmartCrestRoll(maxRolls)
    local d = readSnapshot()
    if not (d and type(d.team) == "table") then return 0, "No PlayerData" end
    local tokens = tonumber(d.crestTokens) or 0
    local keepTok = math.max(0, tonumber(CFG.CrestKeepTokens) or 200)
    if tokens <= keepTok then return 0, "Reached Crest Token Reserve!" end

    local targetR = math.clamp(tonumber(CFG.CrestTargetRarity) or 4, 2, 5)
    local crests = type(d.crests) == "table" and d.crests or {}
    local rollsDone, upgrades = 0, 0
    local limit = tonumber(maxRolls) or 5

    for _, uid in ipairs(d.team) do
        if rollsDone >= limit then break end
        local curR = getCrestRarity(crests[uid])
        if curR < targetR then
            invokeRem("Crest", "set", uid)
            task.wait(0.15)
            while rollsDone < limit and curR < targetR do
                local snap = readSnapshot()
                if snap and (tonumber(snap.crestTokens) or 0) <= keepTok then break end
                local okR, resR = invokeRem("Crest", "roll", 1)
                rollsDone = rollsDone + 1
                if okR and type(resR) == "table" and resR.ok ~= false then
                    local newId = resR.crest or resR.id or (type(resR.roll) == "table" and resR.roll.id)
                    local newR = getCrestRarity(newId)
                    if newR > curR then
                        invokeRem("Crest", "replace")
                        curR = newR
                        upgrades = upgrades + 1
                    end
                else
                    break
                end
                task.wait(0.35)
            end
        end
    end

    if rollsDone == 0 then
        return 0, "All team heroes already have R" .. tostring(targetR) .. "+ Crests!"
    end
    return upgrades, string.format("Rolled %d Crests -> +%d Upgrades!", rollsDone, upgrades)
end

-- World Boss Availability Checker & Launcher (Verified WorldBossUI: ("view") & ("fight"))
local function checkAndJoinWorldBoss(forceNow)
    local okV, resV = invokeRem("WorldBoss", "view")
    if not (okV and type(resV) == "table" and resV.ok) then return false, "Could not view World Boss" end
    if resV.up ~= true or resV.dead == true then
        return false, "World Boss next in " .. fmtTime(resV.nextIn or 0)
    end
    leaveAllActiveModes()
    if CFG.AutoSwapOnRaid then
        pcall(applyCounterTeam, "void", true) -- World Boss is DARK -> Counter LIGHT 2.0x!
        task.wait(0.25)
    end
    local okF, resF = invokeRem("WorldBoss", "fight")
    if okF and type(resF) == "table" and resF.ok ~= false then
        return true, "Joined World Boss Fight (Light 2.0x Counter-Team)!"
    end
    return false, (type(resF) == "table" and resF.msg) and tostring(resF.msg) or "World Boss join refused"
end

-- ====================================================================
-- SAFE MODE ORCHESTRATOR HELPERS (100% Verified Remotes + HUD Guard!)
-- ====================================================================
local function isGuiReallyVisible(inst)
    local cur = inst
    while cur and cur:IsA("GuiObject") do
        if not cur.Visible then return false end
        cur = cur.Parent
    end
    return true
end

local function detectLiveMode()
    local pg = LP:FindFirstChild("PlayerGui")
    local rb = pg and pg:FindFirstChild("RollBrawl")
    local hud = rb and rb:FindFirstChild("HUD")
    if hud then
        for _, inst in ipairs(hud:GetDescendants()) do
            if inst:IsA("TextLabel") and inst.Visible and isGuiReallyVisible(inst) then
                local txt = string.upper(tostring(inst.Text or ""))
                if txt == "BOSS RUSH" then
                    return "rush"
                elseif txt == "ELEMENTAL RUSH" then
                    return "erush"
                elseif txt == "WORLD BOSS" or txt == "WORLD BOSS FIGHT" then
                    return "worldboss"
                elseif txt == "RAID" or txt == "ARSENAL HORROR" or txt == "SIEGE GOLEM" or txt == "TWIN DEVILS" or txt == "FLAME DEVIL" or txt == "FROST DEVIL" then
                    return "raid"
                elseif txt == "STORY" or string.sub(txt, 1, 6) == "STAGE " then
                    return "story"
                end
            end
        end
    end
    return "infinite"
end

-- Detect if Boss Rush "BEAST DEFEATED! / CONTINUE!" modal is visibly open right now
local function isRushContinueVisible()
    local pg = LP:FindFirstChild("PlayerGui")
    local rb = pg and pg:FindFirstChild("RollBrawl")
    if not rb then return false end
    for _, inst in ipairs(rb:GetDescendants()) do
        if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Visible and isGuiReallyVisible(inst) then
            local txt = string.upper(tostring(inst.Text or ""))
            if txt == "CONTINUE!" or txt == "BEAST DEFEATED!" then
                return true
            end
        end
    end
    return false
end

local function isRushResultVisible()
    local pg = LP:FindFirstChild("PlayerGui")
    local rb = pg and pg:FindFirstChild("RollBrawl")
    if not rb then return false end
    for _, inst in ipairs(rb:GetDescendants()) do
        if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Visible and isGuiReallyVisible(inst) then
            local txt = string.upper(tostring(inst.Text or ""))
            if txt == "RUSH COMPLETE!" or txt == "RUSH FAILED" or txt == "DEFEATED!" or txt == "CLAIM & LEAVE" then
                return true
            end
        end
    end
    return false
end

local function leaveAllActiveModes()
    fireRem("Setting", "raidAuto", false)
    fireRem("Setting", "storyAuto", false)
    invokeRem("Raid", "leave")
    invokeRem("Story", "leave")
    invokeRem("Rush", "leave")
    task.wait(0.45)
end

local function getChosenRaidDiff(d)
    local cfgDiff = tonumber(CFG.RaidDiff) or 0
    if cfgDiff >= 1 and cfgDiff <= 3 then return cfgDiff end
    local tp = (MetaMod and d) and tonumber(safeModCall(MetaMod.TeamPower, d)) or 0
    if tp >= 145000 then return 3 end
    if tp >= 75000 then return 2 end
    return 1
end

local function getBossRushRestLeft(d)
    if not (BossRushMod and d) then return 9999 end
    local clearAt = tonumber(d.rushClearAt) or 0
    if clearAt <= 0 then return 0 end
    local rest = safeModCall(BossRushMod.RestLeft, clearAt, os.time())
    if type(rest) == "number" then return rest end
    local cd = tonumber(BossRushMod.Cooldown) or 3600
    return math.max(0, clearAt + cd - os.time())
end

local function getRaidTotalWins()
    local ok, res = invokeRem("Raid", "list")
    if ok and type(res) == "table" and tonumber(res.wins) then
        return tonumber(res.wins)
    end
    return nil
end

local function launchRaidBoss(shortKey, forceLeave)
    local info = BOSS_INFO[shortKey] or BOSS_INFO.gun
    local d = readSnapshot()
    local diff = getChosenRaidDiff(d)
    local diffNames = { [1] = "Normal", [2] = "Nightmare", [3] = "Abyss" }

    if forceLeave then
        leaveAllActiveModes()
    end

    if CFG.AutoSwapOnRaid then
        pcall(applyCounterTeam, shortKey, true)
        task.wait(0.25)
    end

    -- Verified RaidUI:1418 exact order: ("create", diff, bossId)!
    local okC, resC = invokeRem("Raid", "create", diff, info.raidId)
    if okC and type(resC) == "table" then
        if resC.ok == false then
            if type(resC.party) == "table" then
                local curBoss = tostring(resC.party.boss or "")
                local curDiff = tonumber(resC.party.diff) or 1
                if curBoss ~= info.raidId or curDiff ~= diff then
                    leaveAllActiveModes()
                    okC, resC = invokeRem("Raid", "create", diff, info.raidId)
                else
                    fireRem("Setting", "raidAuto", true)
                    if resC.party.state ~= "fight" then
                        invokeRem("Raid", "start")
                    end
                    return true, string.format("Fighting %s [%s]", info.name, diffNames[diff] or tostring(diff))
                end
            else
                leaveAllActiveModes()
                okC, resC = invokeRem("Raid", "create", diff, info.raidId)
            end
        end
        if okC and type(resC) == "table" and resC.ok ~= false then
            task.wait(0.3)
            invokeRem("Raid", "start")
            task.wait(0.25)
            fireRem("Setting", "raidAuto", true)
            return true, string.format("Started %s [%s]!", info.name, diffNames[diff] or tostring(diff))
        end
        return false, tostring(resC.msg or "Raid create refused")
    end
    return false, "Raid remote failed"
end

local function launchBossRush(forceLeave)
    if forceLeave then
        leaveAllActiveModes()
    end
    if CFG.AutoSwapOnRaid then
        pcall(applyCounterTeam, "void", true)
        task.wait(0.25)
    end
    local okS, resS = invokeRem("Rush", "start", "bijuu")
    if okS and type(resS) == "table" and resS.ok ~= false then
        fireRem("Setting", "opt", { "rushAuto", true })
        return true, "Started Boss Rush (Tailed Beast Rush)!"
    end
    local msg = (type(resS) == "table" and resS.msg) and tostring(resS.msg) or "Boss Rush on cooldown"
    return false, msg
end

local function launchNextStory(forceLeave)
    local d = readSnapshot()
    local nextStage = 1
    if StoryMod and d and type(StoryMod.Prog) == "function" then
        local prog = safeModCall(StoryMod.Prog, d)
        if type(prog) == "table" then
            for i = 1, #prog do
                if (tonumber(prog[i]) or 0) == 0 then
                    nextStage = i
                    break
                end
            end
        end
    end
    if forceLeave then
        leaveAllActiveModes()
    end
    local okS, resS = invokeRem("Story", "start", nextStage, 1)
    if okS and type(resS) == "table" and resS.ok ~= false then
        fireRem("Setting", "storyAuto", true)
        return true, "Started Story Stage " .. tostring(nextStage) .. " (Auto Advance ON)!"
    end
    local msg = (type(resS) == "table" and resS.msg) and tostring(resS.msg) or "Story start refused"
    return false, msg
end

local function runAutoLockTreeGear()
    local d = readSnapshot()
    if not (d and type(d.gear) == "table") then return 0 end
    local locked = 0
    for gid, g in pairs(d.gear) do
        if type(g) == "table" and not g.lk then
            local r = tonumber(g.r) or 1
            if TREE_PROTECTED[g.t] or r >= 5 then
                local ok = invokeRem("Gear", "lock", tostring(gid), true)
                if ok then locked = locked + 1 end
                task.wait(0.08)
            end
        end
    end
    return locked
end

local function runSafeSalvageJunk()
    local d = readSnapshot()
    if not (d and type(d.gear) == "table") then return 0, "No PlayerData" end

    local worn = {}
    for _, slots in pairs(d.equip or {}) do
        if type(slots) == "table" then
            for _, gid in ipairs(slots) do
                if type(gid) == "string" and gid ~= "" then worn[gid] = true end
            end
        end
    end

    local byType = {}
    for gid, g in pairs(d.gear) do
        if type(g) == "table" and type(g.t) == "string" then
            byType[g.t] = byType[g.t] or {}
            table.insert(byType[g.t], { id = tostring(gid), g = g })
        end
    end

    local keepIds = {}
    local keepN = math.clamp(tonumber(CFG.KeepPerTreeType) or 2, 1, 6)
    for tKey, arr in pairs(byType) do
        if TREE_PROTECTED[tKey] then
            table.sort(arr, function(a, b)
                local ra, rb = tonumber(a.g.r) or 0, tonumber(b.g.r) or 0
                if ra ~= rb then return ra > rb end
                return (tonumber(a.g.l) or 0) > (tonumber(b.g.l) or 0)
            end)
            for i = 1, math.min(keepN, #arr) do
                keepIds[arr[i].id] = true
            end
        end
    end

    local junkIds = {}
    local maxR = math.clamp(tonumber(CFG.SalvageMaxRarity) or 4, 1, 5)
    for gid, g in pairs(d.gear) do
        local idStr = tostring(gid)
        if type(g) == "table" and not worn[idStr] and not g.lk and not keepIds[idStr] then
            local r = tonumber(g.r) or 1
            if r <= maxR then
                table.insert(junkIds, idStr)
            end
        end
    end

    if #junkIds == 0 then return 0, "No junk gear to salvage!" end
    local total = 0
    for i = 1, #junkIds, 40 do
        local chunk = {}
        for j = i, math.min(i + 39, #junkIds) do table.insert(chunk, junkIds[j]) end
        local ok = invokeRem("Gear", "salvagemany", chunk)
        if ok then total = total + #chunk end
        task.wait(0.25)
    end
    return total, "Salvaged " .. tostring(total) .. " junk gear pieces!"
end

local function runAutoUpgradeEquipped()
    local d = readSnapshot()
    if not (d and type(d.team) == "table" and type(d.equip) == "table" and type(d.gear) == "table") then return 0 end
    local gems = tonumber(d.gems) or 0
    if gems < (tonumber(CFG.UpgradeKeepGems) or 10000) then return 0 end
    local ups = 0
    for _, uid in ipairs(d.team) do
        local slots = d.equip[uid]
        if type(slots) == "table" then
            for _, gid in ipairs(slots) do
                if type(gid) == "string" and gid ~= "" and d.gear[gid] then
                    local lv = tonumber(d.gear[gid].l) or 0
                    if lv < 10 then
                        local ok, res = invokeRem("Gear", "upgrade", gid)
                        if ok and type(res) == "table" and res.ok ~= false then
                            ups = ups + 1
                        end
                        task.wait(0.18)
                    end
                end
            end
        end
    end
    return ups
end

local KNOWN_CODES = { "20KCCU", "SORRYRESET!", "JUSTICEFORCRYUX!", "THANKYOUCCU!", "MAINT" }
local function redeemAllCodes()
    local n = 0
    for _, code in ipairs(KNOWN_CODES) do
        local ok, res = invokeRem("Code", code)
        if ok and type(res) == "table" and res.ok then n = n + 1 end
        task.wait(0.15)
    end
    return n
end

-- ====================================================================
-- Create Kuromi Velvet Main Window (v2.0 Complete Endgame)
-- ====================================================================
local Alive = true
local Conns = {}
local function track(c) if c then table.insert(Conns, c) end; return c end

local Win = KoYoXUI.CreateWindow({
    GuiName   = "KoYoX_APL_UI",
    Title     = "ANIME PIXEL",
    Subtitle  = "VELVET EDITION",
    Version   = "v2.6",
    Badge     = "TACTICAL",
    BubbleTag = "APL",
    Width     = 905,
    Height    = 605,
    Splash    = true,
})
if env then env.__KOYOX_APL_SHUTDOWN = Win.Destroy end

local T = Win.Theme
local mkLabel = KoYoXUI.Label
local Bold, Medium = Enum.Font.GothamBold, Enum.Font.GothamMedium

-- ====================================================================
-- FLOATING KUROMI VELVET TELEMETRY MINI-HUD (Promo / Showcase Pill!)
-- ====================================================================
local miniHud = Instance.new("Frame")
miniHud.Name = "KoYoX_APL_MiniHUD"
miniHud.Size = UDim2.fromOffset(660, 42)
miniHud.Position = UDim2.new(0.5, -330, 0, 12)
miniHud.BackgroundColor3 = T.Dark or T.Card or Color3.fromRGB(20, 14, 30)
miniHud.BackgroundTransparency = 0.08
miniHud.BorderSizePixel = 0
miniHud.Visible = CFG.ShowMiniHUD
miniHud.Active = true
miniHud.ZIndex = 20
miniHud.Parent = Win.Gui

local mhCorner = Instance.new("UICorner")
mhCorner.CornerRadius = UDim.new(0, 12)
mhCorner.Parent = miniHud

local mhStroke = Instance.new("UIStroke")
mhStroke.Color = T.Accent
mhStroke.Thickness = 1.5
mhStroke.Transparency = 0.25
mhStroke.Parent = miniHud

local mhBadge = mkLabel(miniHud, "✦ KOYOX v2.6", 11, T.Accent2, Bold, {
    Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(105, 16), ZIndex = 21,
})
local mhModeLbl = mkLabel(miniHud, "Mode: Scanning...", 11, T.Mint, Bold, {
    Position = UDim2.fromOffset(12, 21), Size = UDim2.fromOffset(275, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21,
})
local mhGemsLbl = mkLabel(miniHud, "Gems: --  (+0/hr)", 11, T.Yellow, Bold, {
    Position = UDim2.fromOffset(296, 4), Size = UDim2.fromOffset(195, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21,
})
local mhPowerLbl = mkLabel(miniHud, "Power: --  •  DPS: --", 11, T.Text, Medium, {
    Position = UDim2.fromOffset(296, 21), Size = UDim2.fromOffset(195, 16), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 21,
})
local mhStatLbl = mkLabel(miniHud, "Wins: +0  •  Pulls: 0", 11, T.Sub, Bold, {
    Position = UDim2.fromOffset(500, 13), Size = UDim2.fromOffset(150, 16), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 21,
})

-- Make Mini-HUD cleanly draggable!
do
    local dragging, dragStart, startPos = false, nil, nil
    track(miniHud.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = miniHud.Position
        end
    end))
    track(UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            miniHud.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

local TabTeam  = Win:AddTab("Team AI",      "Exact FighterStats DPS Math + 2.0x Element Counter + Team-Up")
local TabGear  = Win:AddTab("Gear Tree",    "Equipment Upgrade Tree Auto-Equip, Lock, Salvage & Upgrade")
local TabFarm  = Win:AddTab("Auto Farm",    "Zero-Interrupt Mode Switcher: Boss Rush, Raid Loop & Story")
local TabDaily = Win:AddTab("Daily & Buff", "Auto Ramen, Tavern Dispatch, Claims, XP Scrolls & Summon")
local TabPerf  = Win:AddTab("Perf & UI",    "Multi-Account Low-CPU, Anti-AFK & Kuromi Velvet Themes")

Win:AddNavSection("sparkle", "Anime Pixel", {
    { icon = "sparkle", label = "Team AI",      tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "star",    label = "Gear Tree",    tabIndex = 2, onClick = function() Win.SwitchTab(2) end },
    { icon = "shield",  label = "Auto Farm",    tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
    { icon = "bolt",    label = "Daily & Buff", tabIndex = 4, onClick = function() Win.SwitchTab(4) end },
    { icon = "palette", label = "Perf & UI",    tabIndex = 5, onClick = function() Win.SwitchTab(5) end },
})

Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(5) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(5) end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Anime Pixel v2.5", "Showcase Endgame Engine Active (Mini-HUD + Exact DPS Math!)", T.Mint)
end)

-- ====================================================================
-- TAB 1: EXACT FIGHTERSTATS COUNTER-TEAM AI + XP SCROLL LEVELER
-- ====================================================================
local teamCard = TabTeam:Custom(78, true)
local teamTopLbl = mkLabel(teamCard, "Counter Preview: Calculating Exact FighterStats...", 12, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local teamPickLbl = mkLabel(teamCard, "Best 4 Heroes: --", 11, T.Accent2, Medium, {
    Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local teamDpsLbl = mkLabel(teamCard, "Est. Effective Boss DPS: --  |  Wheel: Water>Fire>Nature (2x) | Light<->Dark (2x)", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 52), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

local lastCalcDps = 0
local function refreshTeamPreview(snap)
    local info = BOSS_INFO[CFG.CounterBoss] or BOSS_INFO.gun
    local ids, summary, effDps = computeCounterTeam(CFG.CounterBoss, snap)
    lastCalcDps = effDps or 0
    teamTopLbl.Text = string.format("Target: %s (%s)  ->  Use %s (2.0x DMG!)", info.name, string.upper(info.elem), info.counter)
    teamPickLbl.Text = (#ids > 0) and ("Pick: " .. summary) or "Pick: No matching heroes found"
    teamDpsLbl.Text = string.format("Calculated Effective Team DPS: %s/s  (Exact Meta.FighterStats + Element + Crit + Ult)", fmtNum(effDps))
end

TabTeam:Section("BOSS COUNTER-TEAM BUILDER (EXACT DPS MATH + 2.0x ELEMENT)")
TabTeam:Dropdown("Target Boss To Counter", {
    { value = "gun",   label = "Gun Devil Raid    [FIRE Boss -> Counter: WATER 2.0x]" },
    { value = "golem", label = "Siege Golem Raid  [NATURE Boss -> Counter: FIRE 2.0x]" },
    { value = "twin",  label = "Twin Devils Raid  [DARK Fused -> Counter: LIGHT 2.0x]" },
    { value = "skull", label = "Skeleton / Secret [LIGHT Boss -> Counter: DARK 2.0x]" },
    { value = "void",  label = "Void / World Boss [DARK Boss -> Counter: LIGHT 2.0x]" },
}, CFG.CounterBoss, function(v)
    CFG.CounterBoss = tostring(v); saveConfig()
    task.spawn(refreshTeamPreview)
end)

TabTeam:Dropdown("Team Role Composition", {
    { value = "2dps_2sup",       label = "2 Counter DPS + 2 Support/Healer  (Meta Raid Safe)" },
    { value = "3dps_1sup",       label = "3 Counter DPS + 1 Support/Healer  (Speed Nuke)" },
    { value = "2dps_1tank_1sup", label = "2 Counter DPS + 1 Tank + 1 Support (High Survival)" },
    { value = "4dps",            label = "4 Pure Counter DPS  (Max Burst / Fast Bosses)" },
}, CFG.TeamComp, function(v)
    CFG.TeamComp = tostring(v); saveConfig()
    task.spawn(refreshTeamPreview)
end)

TabTeam:Button("Build & Swap To Best Counter-Team + Sync Gear Now!", "sparkle", function()
    task.spawn(function()
        local ok, msg = applyCounterTeam(CFG.CounterBoss, true)
        Win.Notify("Counter-Team AI", msg, ok and T.Mint or T.Yellow)
        refreshTeamPreview()
    end)
end, T.Accent)

TabTeam:Button("Auto Level-Up Unleveled Mythic / S-Tier Heroes Now (Uses XP Scrolls)", "bolt", function()
    task.spawn(function()
        local n, msg = levelUpUnleveledMetaUnits()
        Win.Notify("XP Scroll Booster", msg, n > 0 and T.Mint or T.Sub)
        refreshTeamPreview()
    end)
end, T.Accent2)

TabTeam:Section("COUNTER-TEAM RULES & SYNERGY")
TabTeam:Toggle("Auto-Swap Counter-Team + Gear Before Every Raid Boss", CFG.AutoSwapOnRaid, function(v)
    CFG.AutoSwapOnRaid = v; saveConfig()
end)
TabTeam:Toggle("Prefer Canonical Team-Up Pairs (Exact ATK/SP/Crit Stat Synergy)", CFG.UseTeamUpBonus, function(v)
    CFG.UseTeamUpBonus = v; saveConfig()
    task.spawn(refreshTeamPreview)
end)
TabTeam:Toggle("Auto Re-Equip Gear Progression Tree Right After Team Swap", CFG.SyncGearOnSwap, function(v)
    CFG.SyncGearOnSwap = v; saveConfig()
end)
TabTeam:Slider("Minimum Hero Level To Pick (Set 1 To Include Unleveled)", 1, 80, CFG.MinUnitLevel, " Lv", function(v)
    CFG.MinUnitLevel = v; saveConfig()
    task.spawn(refreshTeamPreview)
end)

-- ====================================================================
-- TAB 2: EQUIPMENT UPGRADE TREE (DPS / TANK / SUPPORT)
-- ====================================================================
local heroCard = TabGear:Custom(64, true)
local heroTopLbl = mkLabel(heroCard, "Gems: --  |  Bag Gear: --  |  Power: --", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local heroSubLbl = mkLabel(heroCard, "Team: --", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

TabGear:Section("EQUIPMENT PROGRESSION TREE ACTIONS")
TabGear:Button("Smart Auto-Equip Best Tree Gear Now (DPS / Tank / Support)", "star", function()
    task.spawn(function()
        local n, msg = runSmartEquipTree()
        Win.Notify("Gear Tree Equip", msg, n > 0 and T.Mint or T.Accent2)
    end)
end, T.Accent)

TabGear:Button("Lock All Progression-Tree & R6+ Gear Now (Anti-Accident Sell)", "shield", function()
    task.spawn(function()
        local n = runAutoLockTreeGear()
        Win.Notify("Gear Lock", n > 0 and ("Locked " .. tostring(n) .. " meta gear pieces!") or "All meta gear already locked!", T.Mint)
    end)
end, T.Accent2)

TabGear:Button("Safe Salvage Junk Gear Now (Protects Tree + Equipped + Locked)", "alert", function()
    task.spawn(function()
        local n, msg = runSafeSalvageJunk()
        Win.Notify("Safe Salvage", msg, n > 0 and T.Mint or T.Sub)
    end)
end)

TabGear:Section("AUTOMATED GEAR MANAGEMENT")
TabGear:Toggle("Auto-Equip Progression Tree Gear Loop (Every 25s)", CFG.AutoEquipTree, function(v)
    CFG.AutoEquipTree = v; saveConfig()
end)
TabGear:Toggle("Auto-Lock Progression Tree & R6+ Gear", CFG.AutoLockTree, function(v)
    CFG.AutoLockTree = v; saveConfig()
end)
TabGear:Toggle("Auto-Salvage Junk Gear Loop (Never Hit Bag Cap!)", CFG.AutoSalvageJunk, function(v)
    CFG.AutoSalvageJunk = v; saveConfig()
end)
TabGear:Slider("Max Rarity to Salvage (Non-Tree Unlocked)", 1, 5, CFG.SalvageMaxRarity, " R", function(v)
    CFG.SalvageMaxRarity = v; saveConfig()
end)
TabGear:Slider("Keep Copies Per Tree Gear Type", 1, 6, CFG.KeepPerTreeType, " pcs", function(v)
    CFG.KeepPerTreeType = v; saveConfig()
end)
TabGear:Toggle("Auto-Upgrade Team's Equipped Gear (Up to +10)", CFG.AutoUpgradeGear, function(v)
    CFG.AutoUpgradeGear = v; saveConfig()
end)
TabGear:Slider("Keep Gems Reserve Before Upgrading", 0, 200000, CFG.UpgradeKeepGems, " Gems", function(v)
    CFG.UpgradeKeepGems = v; saveConfig()
end)

-- ====================================================================
-- TAB 3: ZERO-INTERRUPT MODE ORCHESTRATOR (BOSS RUSH / RAID / STORY)
-- ====================================================================
local modeCard = TabFarm:Custom(60, true)
local modeTopLbl = mkLabel(modeCard, "Mode Status: Detecting Live Battle...", 12, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local modeSubLbl = mkLabel(modeCard, "Safe Guard: Never interrupts active Boss Rush, World Boss, or Mid-Fight Raid!", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

local raidOrder = { "gun", "golem", "twin" }
local raidIdx = 1
local activeRaidBoss = nil
local bossStartWins = nil

TabFarm:Section("1-CLICK FULL AUTO SHOWCASE PRESET")
TabFarm:Button("ACTIVATE FULL ENDGAME AUTO-FARM (1-Click All Meta Systems ON!)", "sparkle", function()
    CFG.AutoRaidLoop = true
    CFG.RaidTarget = "loop"
    CFG.RaidDiff = 0
    CFG.AutoBossRush = true
    CFG.AutoWorldBoss = true
    CFG.AutoSwapOnRaid = true
    CFG.SyncGearOnSwap = true
    CFG.AutoEquipTree = true
    CFG.AutoLockTree = true
    CFG.AutoSalvageJunk = true
    CFG.AutoUpgradeGear = true
    CFG.AutoRamen = true
    CFG.AutoTavernCollect = true
    CFG.AutoTavernSend = true
    CFG.AutoClaimRewards = true
    CFG.AutoGuildBags = true
    CFG.AutoDupeStarUp = true
    CFG.ShowMiniHUD = true
    CFG.AntiAFK = true
    miniHud.Visible = true
    saveConfig()
    task.spawn(function()
        pcall(runAutoLockTreeGear)
        pcall(runSmartEquipTree)
        pcall(runAutoRamen, false)
        pcall(runAutoTavern, true, true)
        pcall(runAutoClaimAll)
        pcall(runAutoDupeStarUp)
    end)
    Win.Notify("FULL ENDGAME PRESET ON!", "All Farm, Counter-Team, Gear Tree, Ramen, Tavern & Mini-HUD Active!", T.Yellow)
end, T.Accent)

TabFarm:Section("SAFE AUTO MODE SWITCHER (WORLD BOSS -> RUSH -> RAID -> STORY)")
TabFarm:Toggle("Auto World Boss (Joins With Light 2.0x Counter-Team When Live!)", CFG.AutoWorldBoss, function(v)
    CFG.AutoWorldBoss = v; saveConfig()
end)
TabFarm:Dropdown("Target Raid Boss", {
    { value = "loop",  label = "Loop All 3 Raids  (Gun -> Golem -> Twin)" },
    { value = "gun",   label = "Gun Devil Raid    (Fire Boss -> Water Counter)" },
    { value = "golem", label = "Siege Golem Raid  (Nature Boss -> Fire Counter)" },
    { value = "twin",  label = "Twin Devils Raid  (Dark Fused -> Light Counter)" },
}, CFG.RaidTarget, function(v)
    CFG.RaidTarget = tostring(v); saveConfig()
    activeRaidBoss = nil
    bossStartWins = nil
end)
TabFarm:Dropdown("Raid Difficulty", {
    { value = 0, label = "Auto Best Difficulty (Uses Team Power)" },
    { value = 1, label = "Normal     (Rec 20k  | 200 Gems)" },
    { value = 2, label = "Nightmare  (Rec 69k  | 600 Gems)" },
    { value = 3, label = "Abyss      (Rec 135k | 1,500 Gems)" },
}, CFG.RaidDiff, function(v)
    CFG.RaidDiff = tonumber(v) or 0; saveConfig()
    activeRaidBoss = nil
end)
TabFarm:Slider("Raid Loop: Wins Per Boss Before Switching", 1, 15, CFG.RaidWinsPerBoss, " wins", function(v)
    CFG.RaidWinsPerBoss = v; saveConfig()
end)
TabFarm:Toggle("Auto Raid Loop (Rotates After N Wins + Counter-Team + Gear!)", CFG.AutoRaidLoop, function(v)
    CFG.AutoRaidLoop = v; saveConfig()
    if not v then activeRaidBoss = nil; bossStartWins = nil end
end)
TabFarm:Toggle("Auto Boss Rush (Switches Cleanly After Win When CD == 0!)", CFG.AutoBossRush, function(v)
    CFG.AutoBossRush = v; saveConfig()
end)
TabFarm:Toggle("Auto Story Push (Runs When Raid & Boss Rush Are Off)", CFG.AutoStory, function(v)
    CFG.AutoStory = v; saveConfig()
end)

TabFarm:Section("INSTANT 1-CLICK MODE SWITCHING")
TabFarm:Button("Switch To Next Raid Boss Now (Leave -> Counter-Team -> Start)", "sparkle", function()
    task.spawn(function()
        if CFG.RaidTarget == "loop" then
            raidIdx = (raidIdx % #raidOrder) + 1
        end
        local boss = (CFG.RaidTarget == "loop") and raidOrder[raidIdx] or CFG.RaidTarget
        local ok, msg = launchRaidBoss(boss, true)
        if ok then
            activeRaidBoss = boss
            bossStartWins = getRaidTotalWins()
            modeTopLbl.Text = "Mode: " .. msg
        end
        Win.Notify("Raid Switch", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

TabFarm:Button("Start Boss Rush Now (Tailed Beast Rush)", "bolt", function()
    task.spawn(function()
        local ok, msg = launchBossRush(true)
        if ok then
            activeRaidBoss = nil
            modeTopLbl.Text = "Mode: " .. msg
        end
        Win.Notify("Boss Rush", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent2)

TabFarm:Button("Start Next Story Stage Now (Auto Advance)", "star", function()
    task.spawn(function()
        local ok, msg = launchNextStory(true)
        if ok then
            activeRaidBoss = nil
            modeTopLbl.Text = "Mode: " .. msg
        end
        Win.Notify("Story Mode", msg, ok and T.Mint or T.Yellow)
    end)
end)

-- ====================================================================
-- TAB 4: DAILY, RAMEN BUFF, TAVERN DISPATCH, CLAIMS & SMART SUMMON
-- ====================================================================
local sumCard = TabDaily:Custom(58, true)
local sumStatLbl = mkLabel(sumCard, "Summon: Idle (0)  |  Ramen: Checking  |  Tavern: Checking", 12, T.Yellow, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local sumSubLbl = mkLabel(sumCard, "Auto-manages Ramen buffs, Tavern idle dispatch, Milestones, Bags & Safe Summons!", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

local sessPulls = 0
local function doOneSummon(cnt, isFree)
    local d = readSnapshot()
    local gems = d and tonumber(d.gems) or 0
    cnt = tonumber(cnt) or 10
    local bannerId = (not isFree and CFG.SummonBanner and CFG.SummonBanner ~= "standard") and CFG.SummonBanner or nil
    local tierId = (not isFree and CFG.SummonTier and CFG.SummonTier ~= "normal") and CFG.SummonTier or nil

    if not isFree then
        local bannerObj = (bannerId and DefsMod and type(DefsMod.BannerById) == "table") and DefsMod.BannerById[bannerId] or nil
        local cost = (DefsMod and d) and tonumber(safeModCall(DefsMod.SummonCost, d, cnt, nil, tierId, bannerObj)) or nil
        if not cost then
            local per = (tierId == "diamond" and 7500) or (tierId == "gold" and 1500) or 100
            cost = per * cnt
        end
        if gems - cost < (tonumber(CFG.SummonKeepGems) or 0) then
            return false, string.format("Need %s Gems (or hit Reserve!)", fmtNum(cost))
        end
    end

    -- Exact verified UI:6680 signature: Roll:InvokeServer(count, bannerId, freeFlag, featuredNow, tierId)
    local ok, res = invokeRem("Roll", cnt, bannerId, isFree and "free" or nil, nil, tierId)
    if ok and type(res) == "table" and res.ok ~= false and not res.msg then
        sessPulls = sessPulls + cnt
        local bestR = 0
        local highDrops = {}
        local items = type(res.results) == "table" and res.results or {}
        for _, r in ipairs(items) do
            if type(r) == "table" and type(r.key) == "string" then
                local u = getUnitDef(r.key)
                local rar = u and tonumber(u.rarity or u.r or u.rar) or 1
                local isSec = DefsMod and safeModCall(DefsMod.IsSecret, r.key) == true
                if isSec then rar = 5 end
                if rar > bestR then bestR = rar end
                if rar >= 4 then
                    table.insert(highDrops, getUnitDisplayName(r.key) .. (isSec and " [SECRET!]" or " [MYTHIC!]"))
                end
            end
        end
        local dropTxt = (#highDrops > 0) and ("  ★ " .. table.concat(highDrops, ", ")) or ""
        sumSubLbl.Text = string.format("Instant Roll +%d (Zero Animation!) | Total: %d | Best: R%d%s", cnt, sessPulls, bestR, dropTxt)
        if #highDrops > 0 then
            Win.Notify("High Rarity Pull!", table.concat(highDrops, ", "), T.Yellow)
        end
        if CFG.SummonStopMythic and bestR >= 4 then
            CFG.AutoSummon = false
            saveConfig()
            Win.Notify("Mythic/Secret Found!", "Auto-Summon paused cleanly!", T.Yellow)
        end
        return true, string.format("Pulled x%d (Best R%d)%s", cnt, bestR, dropTxt)
    end
    local errMsg = (type(res) == "table" and res.msg) and tostring(res.msg) or "Cooldown / Refused"
    return false, errMsg
end

TabDaily:Section("RAMEN BUFFS & TAVERN AUTOMATION")
TabDaily:Dropdown("Ramen Food Priority", {
    { value = "gems", label = "Gem Farm Priority  (Parfait +25% / Taiyaki +10% Gems)" },
    { value = "dps",  label = "Max DPS Priority   (Parfait / Dragon Bun / Fire Curry)" },
}, CFG.RamenFocus, function(v)
    CFG.RamenFocus = tostring(v); saveConfig()
end)
TabDaily:Toggle("Auto Cook & Eat Ramen When Food Buff Expires", CFG.AutoRamen, function(v)
    CFG.AutoRamen = v; saveConfig()
end)
TabDaily:Toggle("Auto Collect Finished Tavern Missions", CFG.AutoTavernCollect, function(v)
    CFG.AutoTavernCollect = v; saveConfig()
end)
TabDaily:Toggle("Auto Send Idle Heroes On Tavern Quests (Protects Active Team)", CFG.AutoTavernSend, function(v)
    CFG.AutoTavernSend = v; saveConfig()
end)
TabDaily:Button("Eat Best Ramen + Dispatch Tavern + Claim All Now!", "sparkle", function()
    task.spawn(function()
        local okF, msgF = runAutoRamen(false)
        local cT, sT = runAutoTavern(true, true)
        local cl = runAutoClaimAll()
        local bg = runOpenBagsIfAny()
        Win.Notify("Daily Boost", string.format("%s | Tav +%d/%d | Claims %d | Bags %d",
            okF and msgF or "Food OK", cT, sT, cl, bg), T.Mint)
    end)
end, T.Accent)

TabDaily:Section("CRESTS, DUPES, CLAIMS, BAGS, XP SCROLLS & CODES")
TabDaily:Toggle("Auto Feed Dupes / Star-Up Heroes", CFG.AutoDupeStarUp, function(v)
    CFG.AutoDupeStarUp = v; saveConfig()
end)
TabDaily:Toggle("Auto Smart-Roll Crests For Active Team (Replaces Only If Higher Rarity!)", CFG.AutoCrestRoll, function(v)
    CFG.AutoCrestRoll = v; saveConfig()
end)
TabDaily:Dropdown("Crest Target Rarity (Stop Rolling At)", {
    { value = 3, label = "R3 Legendary+ Crests" },
    { value = 4, label = "R4 Mythic+ Crests (Recommended)" },
    { value = 5, label = "R5 Secret/Divine Crests" },
}, CFG.CrestTargetRarity, function(v)
    CFG.CrestTargetRarity = tonumber(v) or 4; saveConfig()
end)
TabDaily:Slider("Keep Crest Tokens Reserve", 0, 2000, CFG.CrestKeepTokens, " Tok", function(v)
    CFG.CrestKeepTokens = v; saveConfig()
end)
TabDaily:Button("Smart Roll Crests For Active Team Now (Up to 10 Rolls)", "sparkle", function()
    task.spawn(function()
        local n, msg = runSmartCrestRoll(10)
        Win.Notify("Crest Roller", msg, n > 0 and T.Mint or T.Sub)
    end)
end, T.Accent2)
TabDaily:Toggle("Auto Claim Daily / Group / Offline / Milestones", CFG.AutoClaimRewards, function(v)
    CFG.AutoClaimRewards = v; saveConfig()
end)
TabDaily:Toggle("Auto Open Guild & WorldBoss Bags (When Count > 0)", CFG.AutoGuildBags, function(v)
    CFG.AutoGuildBags = v; saveConfig()
end)
TabDaily:Toggle("Auto Feed XP Scrolls To Active Team (< Lv 80)", CFG.AutoLevelTeam, function(v)
    CFG.AutoLevelTeam = v; saveConfig()
end)
TabDaily:Button("Redeem All Active Promo Codes Now", "star", function()
    task.spawn(function()
        local n = redeemAllCodes()
        Win.Notify("Promo Codes", n > 0 and ("Redeemed " .. tostring(n) .. " codes!") or "All known codes already redeemed!", n > 0 and T.Mint or T.Sub)
    end)
end, T.Accent2)

TabDaily:Section("INSTANT AUTO-SUMMON (NO CUTSCENE ANIMATION!)")
TabDaily:Toggle("Enable Instant Auto-Summon Loop (Headless - Zero Animation!)", CFG.AutoSummon, function(v)
    CFG.AutoSummon = v; saveConfig()
end)
TabDaily:Dropdown("Target Summon Banner", {
    { value = "standard",     label = "Standard Banner (All Units + Pity)" },
    { value = "goldenage",    label = "Featured: The Golden Age" },
    { value = "queenshounds", label = "Featured: The Queen's Hounds" },
    { value = "cloverrivals", label = "Featured: Clover Rivals" },
    { value = "tempest",      label = "Featured: Tempest Flames" },
    { value = "magus",        label = "Featured: Thorns and Magic" },
    { value = "greattomb",    label = "Featured: The Great Tomb" },
    { value = "adolla",       label = "Featured: Origin Flame" },
}, CFG.SummonBanner, function(v)
    CFG.SummonBanner = tostring(v); saveConfig()
end)
TabDaily:Dropdown("Summon Tier (Normal / Gold / Diamond)", {
    { value = "normal",  label = "NORMAL  (100 Gems / pull)" },
    { value = "gold",    label = "GOLD    (1,500 Gems | 9.85% Mythic / 0.15% Secret)" },
    { value = "diamond", label = "DIAMOND (7,500 Gems | 19.5% Mythic / 0.5% Secret)" },
}, CFG.SummonTier, function(v)
    CFG.SummonTier = tostring(v); saveConfig()
end)
TabDaily:Dropdown("Pull Batch Size", {
    { value = 50, label = "50x Mega Summon (Fastest - 0% Cutscene!)" },
    { value = 10, label = "10x Summon      (Fast - 0% Cutscene!)" },
    { value = 1,  label = "1x Summon       (Single Pull)" },
}, CFG.SummonBatch, function(v)
    CFG.SummonBatch = tonumber(v) or 50; saveConfig()
end)
TabDaily:Slider("Keep Gems Reserve (Stop Summoning At)", 0, 500000, CFG.SummonKeepGems, " Gems", function(v)
    CFG.SummonKeepGems = v; saveConfig()
end)
TabDaily:Toggle("Auto-Stop Summon on Mythic / Secret Pull", CFG.SummonStopMythic, function(v)
    CFG.SummonStopMythic = v; saveConfig()
end)
TabDaily:Toggle("Auto Claim 10x Free Pull When Ready", CFG.AutoFreePull, function(v)
    CFG.AutoFreePull = v; saveConfig()
end)
TabDaily:Button("Instant Roll Now (Uses Selected Batch - Zero Cutscene!)", "bolt", function()
    task.spawn(function()
        local ok, msg = doOneSummon(tonumber(CFG.SummonBatch) or 50, false)
        Win.Notify("Instant Roll", msg, ok and T.Mint or T.Yellow)
    end)
end, T.Accent)

-- ====================================================================
-- TAB 5: MULTI-ACCOUNT PERFORMANCE & KUROMI VELVET THEMES
-- ====================================================================
TabPerf:Section("SHOWCASE MINI-HUD, MULTI-ACCOUNT LOW-CPU & ANTI-AFK")
TabPerf:Toggle("Show Floating Telemetry Mini-HUD (Gems/hr, Power, DPS, Mode)", CFG.ShowMiniHUD, function(v)
    CFG.ShowMiniHUD = v; saveConfig()
    miniHud.Visible = v
end)
TabPerf:Toggle("Disable 3D Rendering (Ultra-Low CPU Black Screen)", CFG.Disable3D, function(v)
    CFG.Disable3D = v; saveConfig()
    pcall(function() RunService:Set3dRenderingEnabled(not v) end)
end)
TabPerf:Slider("FPS Cap (0 = Default, 15-30 for Multi-Account)", 0, 120, CFG.FPSCap, " FPS", function(v)
    CFG.FPSCap = v; saveConfig()
    local capFn = (env and env.setfpscap) or setfpscap
    if type(capFn) == "function" and v >= 10 then pcall(capFn, v) end
end)
TabPerf:Toggle("Anti-AFK Shield (Prevent 20m Kick)", CFG.AntiAFK, function(v)
    CFG.AntiAFK = v; saveConfig()
end)

TabPerf:Section("COZY PASTEL THEMES")
TabPerf:Dropdown("Color Theme", {
    { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
    { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
    { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
    { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
}, Win.GetThemeKey(), function(v)
    Win.ApplyTheme(v)
    Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
end)
TabPerf:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
TabPerf:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
TabPerf:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
TabPerf:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

-- Apply saved performance settings
if CFG.Disable3D then pcall(function() RunService:Set3dRenderingEnabled(false) end) end
if CFG.FPSCap and CFG.FPSCap >= 10 then
    local capFn = (env and env.setfpscap) or setfpscap
    if type(capFn) == "function" then pcall(capFn, CFG.FPSCap) end
end

-- ====================================================================
-- BACKGROUND LOOPS (Cleanly Separated, Rate-Limited & Crash-Safe!)
-- ====================================================================
-- 1. Live HUD + Telemetry Mini-HUD + Counter-Team Preview updater (every 4s)
local sessStartTime = os.clock()
local sessStartGems = nil
local sessStartWins = nil
task.spawn(function()
    local first = true
    while Alive do
        local d = readSnapshot()
        if d then
            local curGems = tonumber(d.gems) or 0
            local curRaidWins = tonumber(d.raidWins) or 0
            if not sessStartGems then sessStartGems = curGems end
            if not sessStartWins then sessStartWins = curRaidWins end

            local gCnt = 0
            for _ in pairs(d.gear or {}) do gCnt = gCnt + 1 end
            local tp = MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d)) or 0
            local tStr = type(d.team) == "table" and table.concat(d.team, ", ") or "--"
            heroTopLbl.Text = string.format("Gems: %s  |  Gear Bag: %d  |  Team Power: %s", fmtNum(curGems), gCnt, fmtNum(tp))
            heroSubLbl.Text = string.format("Team: %s  •  Scrolls: S:%d M:%d L:%d",
                tStr,
                tonumber(d.scrolls and d.scrolls.s) or 0,
                tonumber(d.scrolls and d.scrolls.m) or 0,
                tonumber(d.scrolls and d.scrolls.l) or 0)

            if first then
                first = false
                pcall(refreshTeamPreview, d)
            end

            -- Update Floating Showcase Mini-HUD!
            local elapsedHrs = math.max((os.clock() - sessStartTime) / 3600, 1 / 3600)
            local gemsDelta = math.max(0, curGems - sessStartGems)
            local gemsPerHr = gemsDelta / elapsedHrs
            local winsDelta = math.max(0, curRaidWins - sessStartWins)
            mhBadge.Text = "✦ KOYOX v2.6"
            mhGemsLbl.Text = string.format("Gems: %s (+%s/hr)", fmtNum(curGems), fmtNum(gemsPerHr))
            mhPowerLbl.Text = string.format("Power: %s  •  DPS: %s/s", fmtNum(tp), fmtNum(lastCalcDps))
            mhModeLbl.Text = string.gsub(tostring(modeTopLbl.Text or "Mode: Idle"), "^Mode:%s*", "")
            mhStatLbl.Text = string.format("Wins: +%d  •  Pulls: %d", winsDelta, sessPulls)

            -- Update Daily status summary
            local foodLeft = RamenMod and safeModCall(RamenMod.Food, d)
            local foodTxt = (type(foodLeft) == "number" and foodLeft > 0) and fmtTime(foodLeft) or "NONE"
            local tavRuns = 0
            if type(d.tav) == "table" and type(d.tav.run) == "table" then
                for _ in pairs(d.tav.run) do tavRuns = tavRuns + 1 end
            end
            sumStatLbl.Text = string.format("Summon: %s (%d)  |  Ramen: %s  |  Tavern: %d  |  Crests: %d",
                CFG.AutoSummon and "ON" or "Idle", sessPulls, foodTxt, tavRuns, tonumber(d.crestTokens) or 0)
        end
        task.wait(4.0)
    end
end)

-- 2. Gear Tree + XP Scroll Maintenance Loop (every 25s)
task.spawn(function()
    while Alive do
        if CFG.AutoLockTree then pcall(runAutoLockTreeGear) end
        if CFG.AutoEquipTree then pcall(runSmartEquipTree) end
        if CFG.AutoSalvageJunk then pcall(runSafeSalvageJunk) end
        if CFG.AutoUpgradeGear then pcall(runAutoUpgradeEquipped) end
        if CFG.AutoLevelTeam then
            local d = readSnapshot()
            if d and type(d.team) == "table" then
                for _, uid in ipairs(d.team) do
                    if (tonumber(d.lv and d.lv[uid]) or 1) < 80 then
                        pcall(feedScrollsToUnit, uid, d)
                    end
                end
            end
        end
        task.wait(25)
    end
end)

-- 3. Daily / Ramen / Tavern / Dupes / Crests / Claims / Bags Loop (every 45s)
task.spawn(function()
    while Alive do
        local d = readSnapshot()
        if CFG.AutoRamen then pcall(runAutoRamen, false) end
        if CFG.AutoTavernCollect or CFG.AutoTavernSend then
            pcall(runAutoTavern, CFG.AutoTavernCollect, CFG.AutoTavernSend)
        end
        if CFG.AutoDupeStarUp then pcall(runAutoDupeStarUp, d) end
        if CFG.AutoCrestRoll then pcall(runSmartCrestRoll, 5) end
        if CFG.AutoClaimRewards then pcall(runAutoClaimAll) end
        if CFG.AutoGuildBags then pcall(runOpenBagsIfAny, d) end
        task.wait(45)
    end
end)

-- 4. Smart Auto-Summon Loop (Headless - Zero Cutscene!)
task.spawn(function()
    while Alive do
        if CFG.AutoFreePull then
            local d = readSnapshot()
            local freeAt = d and tonumber(d.freeAt) or 0
            if freeAt <= 0 or os.time() >= freeAt then
                pcall(doOneSummon, 10, true)
            end
        end
        if CFG.AutoSummon then
            local batch = tonumber(CFG.SummonBatch) or 50
            local ok, msg = doOneSummon(batch, false)
            if not ok and string.find(tostring(msg), "Reserve", 1, true) then
                CFG.AutoSummon = false
                saveConfig()
                sumSubLbl.Text = "Stopped: " .. tostring(msg)
                Win.Notify("Auto Summon", msg, T.Yellow)
            end
            task.wait(batch >= 50 and 2.15 or 1.15)
        else
            task.wait(2.5)
        end
    end
end)

-- 5. Fast Boss Rush Instant-Continue Watcher (skips the 15s wait between every Beast!)
task.spawn(function()
    local lastContinueAt = 0
    while Alive do
        if CFG.AutoBossRush then
            local now = os.clock()
            if now - lastContinueAt >= 1.5 and isRushContinueVisible() then
                lastContinueAt = now
                invokeRem("Rush", "continue")
            elseif now - lastContinueAt >= 2.5 and isRushResultVisible() then
                lastContinueAt = now
                invokeRem("Rush", "leave")
            end
        end
        task.wait(0.6)
    end
end)

-- 6. Safe Mode Orchestrator Loop (NEVER interrupts active Boss Rush / World Boss / Mid-Fight Raid!)
task.spawn(function()
    local switchCooldownUntil = 0
    local rushAutoSent = false
    local lastTrackedWins = nil

    while Alive do
        local d = readSnapshot()
        local now = os.clock()
        local liveMode = detectLiveMode()
        local rushRest = getBossRushRestLeft(d)

        -- GUARD 1: Currently in Boss Rush -> NEVER interrupt!
        if liveMode == "rush" then
            if not rushAutoSent then
                rushAutoSent = true
                fireRem("Setting", "opt", { "rushAuto", true })
            end
            modeTopLbl.Text = "Mode: BOSS RUSH In Progress (Safe Guard ON)"
            modeSubLbl.Text = "Waiting for Boss Rush to finish completely before switching..."
        -- GUARD 2: Never interrupt World Boss or Elemental Rush!
        elseif liveMode == "worldboss" or liveMode == "erush" then
            modeTopLbl.Text = "Mode: " .. string.upper(liveMode) .. " Active (Protected)"
        -- GUARD 3: Post-switch stabilization window (18s) prevents any thrashing!
        elseif now < switchCooldownUntil then
            modeTopLbl.Text = string.format("Mode: %s (Stabilizing %ds...)", string.upper(liveMode), math.ceil(switchCooldownUntil - now))
        else
            rushAutoSent = false

            -- CASE A: Currently in a Raid! Only switch RIGHT AFTER a win completes!
            if liveMode == "raid" then
                if CFG.AutoRaidLoop then
                    local curWins = getRaidTotalWins()
                    if not bossStartWins and curWins then bossStartWins = curWins end
                    local wantBoss = (CFG.RaidTarget == "loop") and raidOrder[raidIdx] or CFG.RaidTarget
                    if not activeRaidBoss then activeRaidBoss = wantBoss end

                    local gained = (curWins and bossStartWins) and (curWins - bossStartWins) or 0
                    local targetWins = math.clamp(tonumber(CFG.RaidWinsPerBoss) or 3, 1, 15)
                    local bInfo = BOSS_INFO[activeRaidBoss] or BOSS_INFO.gun
                    modeTopLbl.Text = string.format("Mode: Raid %s | Wins: %d/%d | Rush: %s",
                        bInfo.name, gained, targetWins, fmtTime(rushRest))
                    modeSubLbl.Text = "Will rotate cleanly right after target win completes!"

                    local justWon = (curWins ~= nil and lastTrackedWins ~= nil and curWins > lastTrackedWins)
                    lastTrackedWins = curWins

                    if justWon and CFG.AutoBossRush and rushRest <= 0 then
                        local okR, msgR = launchBossRush(true)
                        switchCooldownUntil = os.clock() + 18
                        if okR then
                            activeRaidBoss = nil
                            bossStartWins = nil
                            modeTopLbl.Text = "Mode: " .. msgR
                            Win.Notify("Mode Switch -> Boss Rush", msgR, T.Mint)
                        end
                    elseif justWon and CFG.RaidTarget == "loop" and gained >= targetWins then
                        raidIdx = (raidIdx % #raidOrder) + 1
                        local nextBoss = raidOrder[raidIdx]
                        local okN, msgN = launchRaidBoss(nextBoss, true)
                        switchCooldownUntil = os.clock() + 18
                        if okN then
                            activeRaidBoss = nextBoss
                            bossStartWins = getRaidTotalWins() or curWins
                            modeTopLbl.Text = "Mode: " .. msgN
                            Win.Notify("Raid Rotation", msgN, T.Mint)
                        end
                    end
                else
                    modeTopLbl.Text = "Mode: RAID Active (Manual) | Rush: " .. fmtTime(rushRest)
                end

            -- CASE B: Currently in Story!
            elseif liveMode == "story" then
                if CFG.AutoStory and not CFG.AutoRaidLoop and not (CFG.AutoBossRush and rushRest <= 0) then
                    modeTopLbl.Text = "Mode: STORY Pushing (Auto Advance ON)"
                elseif CFG.AutoBossRush and rushRest <= 0 then
                    local okR, msgR = launchBossRush(true)
                    switchCooldownUntil = os.clock() + 18
                    if okR then modeTopLbl.Text = "Mode: " .. msgR end
                elseif CFG.AutoRaidLoop then
                    local wantBoss = (CFG.RaidTarget == "loop") and raidOrder[raidIdx] or CFG.RaidTarget
                    local okL, msgL = launchRaidBoss(wantBoss, true)
                    switchCooldownUntil = os.clock() + 18
                    if okL then
                        activeRaidBoss = wantBoss
                        bossStartWins = getRaidTotalWins()
                        lastTrackedWins = bossStartWins
                        modeTopLbl.Text = "Mode: " .. msgL
                    end
                else
                    modeTopLbl.Text = "Mode: STORY Active"
                end

            -- CASE C: Idle in Infinite Wave -> Launch highest priority enabled mode!
            else
                if CFG.AutoWorldBoss then
                    local okW, msgW = checkAndJoinWorldBoss(false)
                    if okW then
                        switchCooldownUntil = os.clock() + 25
                        activeRaidBoss = nil
                        bossStartWins = nil
                        modeTopLbl.Text = "Mode: " .. msgW
                        Win.Notify("World Boss Joined!", msgW, T.Yellow)
                        task.wait(5.0)
                        continue
                    end
                end
                if CFG.AutoBossRush and rushRest <= 0 then
                    local okR, msgR = launchBossRush(false)
                    switchCooldownUntil = os.clock() + 18
                    if okR then
                        activeRaidBoss = nil
                        bossStartWins = nil
                        modeTopLbl.Text = "Mode: " .. msgR
                        Win.Notify("Boss Rush Started", msgR, T.Mint)
                    else
                        modeSubLbl.Text = "Boss Rush: " .. tostring(msgR)
                    end
                elseif CFG.AutoRaidLoop then
                    local wantBoss = (CFG.RaidTarget == "loop") and raidOrder[raidIdx] or CFG.RaidTarget
                    local okL, msgL = launchRaidBoss(wantBoss, false)
                    switchCooldownUntil = os.clock() + 18
                    if okL then
                        activeRaidBoss = wantBoss
                        bossStartWins = getRaidTotalWins()
                        lastTrackedWins = bossStartWins
                        modeTopLbl.Text = "Mode: " .. msgL
                    else
                        modeSubLbl.Text = "Raid: " .. tostring(msgL)
                    end
                elseif CFG.AutoStory then
                    local okSt, msgSt = launchNextStory(false)
                    switchCooldownUntil = os.clock() + 18
                    if okSt then modeTopLbl.Text = "Mode: " .. msgSt end
                else
                    modeTopLbl.Text = "Mode: Idle (Wave) | Boss Rush: " .. fmtTime(rushRest)
                end
            end
        end

        task.wait(5.0)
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

-- Clean Shutdown
Win.OnDestroy(function()
    Alive = false
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if CFG.Disable3D then pcall(function() RunService:Set3dRenderingEnabled(true) end) end
    if env and env.__KOYOX_APL_SHUTDOWN == Win.Destroy then
        env.__KOYOX_APL_SHUTDOWN = nil
    end
end)

Win:Show()
Win.Notify("Anime Pixel v2.6", "Tactical Formation AI Active (Frontline Tank/Sup + Backline DPS!)", T.Mint)
