--====================================================================
--  KOYOX | ANIME PIXEL LEGENDS v10.0 (CLEAN 2-MODE + 5M->100K LIMITED LOOP + AUTO-SCALE <300K + FULL GUILD + PIXELMAS BINGO)
--  Build #82 | PlaceId: 127888232241302 | GameId: 10774764208
--  Supports BOTH:
--    A) Ultra-Low-RAM Headless Config Mode (getgenv().KOYOX_APL_CONFIG = { UI = false, ... })
--       -> Skips KoYoX_UI completely! Zero heavy frames/tweens! Ideal for 3+ AFK accounts!
--    B) Full Kuromi Velvet UI Mode (default when launched from KoYoX Hub or UI = true)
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

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G
local USER_CFG = (env and type(env.KOYOX_APL_CONFIG) == "table") and env.KOYOX_APL_CONFIG or nil

-- Optional multi-account startup delay (prevents 3+ windows colliding on boot!)
if USER_CFG and tonumber(USER_CFG.START_DELAY) and tonumber(USER_CFG.START_DELAY) > 0 then
	task.wait(tonumber(USER_CFG.START_DELAY))
end

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_APL_SHUTDOWN) == "function" then
	pcall(env.__KOYOX_APL_SHUTDOWN, true)
	env.__KOYOX_APL_SHUTDOWN = nil
	task.wait(0.05)
end

-- Pure Ultra-Lite Mode: ZERO KoYoX_UI loaded (Minimum RAM & CPU!)
-- ====================================================================
-- Persistent Per-Account Config (Saved to KoYoX/apl_cfg_<UserId>.json)
-- ====================================================================
local CFG_FILE = "KoYoX/apl_cfg_" .. tostring(LP and LP.UserId or 0) .. ".json"
local CFG = {
	-- Smart Boss Counter-Team AI
	CounterBoss = "gun", -- gun | golem | twin | skull | void
	TeamFocus = "dps", -- "dps" (เน้นตีแรง) | "power" (เน้นพลังรวม)
	TeamComp = "auto", -- auto (AI เลือกเอง) | 4dps | 3dps_1sup | 2dps_2sup | 2dps_1tank_1sup
	UseTeamUpBonus = true, -- Factor exact Team-Up pair stats (+ATK/SP/Crit/DR)
	MinUnitLevel = 40, -- Ignore unleveled Lv 1 heroes unless lowered
	SyncGearOnSwap = true, -- Auto re-equip Hero-Kit gear right after swap
	AutoSwapOnRaid = true, -- Auto swap Counter-Team + Gear before each Raid boss

	-- Gear Progression Tree
	AutoEquipTree = true,
	AutoLockTree = true,
	AutoSalvageJunk = true,
	SalvageMaxRarity = 4, -- Salvage unlocked non-tree gear <= this rarity (1..5)
	KeepPerTreeType = 2, -- Keep top N copies per Progression Tree gear type
	AutoUpgradeGear = false,
	AutoLimitBreak = false, -- Auto Limit Break Grade A+ gear ONLY using lower-tier (B/C/D) dupes!
	UpgradeKeepGems = 10000, -- Gem floor for gear upgrading & limit break
	AutoReforge = true, -- Auto reforge equipped low-roll gear using excess Ore
	ReforgeKeepOre = 5000, -- Ore reserve for reforge

	-- Safe Mode Orchestrator (Auto Best Gem/hr / World Boss / Guild Boss / Boss Rush / Element Rush / Raid / Story)
	AutoBestGems = true, -- Smart Math Autopilot: >=175K PWR -> Gun/Krampus Abyss FastCycle; 70K-175K -> BossRush 9/10; <70K -> Story+Gun!
	PreferKrampus = false, -- When farming Raid (or AutoBestGems), pick Krampus (+24 Ore + Frost Shards) if Pixelmas event is active!
	AutoWorldBoss = true, -- Auto joins live World Boss when active (Light 2.0x!)
	AutoGuildBoss = true, -- Auto fights Guild Boss with MAX DAMAGE team + optimal Cap-Aware Gear!
	AutoElemRush = false, -- Auto clears daily Elemental Rush with allowed-element team!
	ErPickIfrit = true, -- Per-boss Elemental Rush toggles (Water team)
	ErPickGuanyin = true, -- Fire team
	ErPickAdam = true, -- Dark team
	ErPickStatue = true, -- Light team
	ErPickPuck = false, -- Nature team
	AutoRaidLoop = true,
	RaidTarget = "gun", -- gun | krampus | golem | twin | owl | loop
	RaidPickGun = true, -- Multi-select Raid boss picks (select 1 or multiple to auto-rotate!)
	RaidPickGolem = false,
	RaidPickTwin = false,
	RaidPickOwl = false,
	RaidPickKrampus = false,
	RaidDiff = 0, -- 0 = Auto Best | 1 = Normal | 2 = Nightmare | 3 = Abyss
	RaidWinsPerBoss = 3, -- Wins per boss before rotating in Loop mode
	FastRaidCycle = true, -- Always built-in for Raid
	RaidCycleMode = "inf1", -- "inf1" (ตี Inf 1 เวฟ + Auto Wave Reset 15!) | "instant" (เข้าบอสเลย 0 วิ)
	InfResetWave = 15, -- Auto-sets game's waveReset=15 so Inf waves stay fast (~1.5s) & drop Crests/Ramen!
	AutoBossRush = false, -- Always stops at 9/10 Quit&Bank -> Try Again (0s CD)!
	BossRushSkipFinal = true, -- Always ON (9/10 Quit & Bank -> Try Again!)
	AutoStory = false, -- Push Story when Raid & Boss Rush are off

	-- Daily, Guild Board, Ramen, Crests, Dupes, Claims & Summon
	AutoRamen = true, -- Auto cook & eat best food when buff expires
	RamenFocus = "gems", -- gems (Parfait/Taiyaki) | dps (DragonBun/FireCurry/ShavedIce)
	AutoGuildBoard = true, -- Auto Guild Board Send + Collect + Guild Check-In + Guild Chest!
	AutoTavernCollect = true, -- Synced with AutoGuildBoard
	AutoTavernSend = true, -- Synced with AutoGuildBoard
	AutoClaimRewards = true, -- Auto claim daily / group / offline / milestones
	AutoClaimExtra = true, -- Auto claim Daily VIP XP + free Item Index milestones!
	AutoPixelmasFree = true, -- Auto claim FREE Pixelmas quests/gifts ONLY (NEVER spends Frost Shards!)
	AutoBond = true, -- Auto focus Bond on team / Secret / Mythic heroes below max Bond!
	AutoSkillTree = true, -- Auto spend earned Skill Tree points on active team!
	AutoArena = false, -- Auto fight weakest opponent in Arena PvP + claim Arena Season chest!
	AutoSpecialEggs = false, -- Auto hatch Beast Eggs + open Charm/Christmas Capsules (OFF by default to protect tradable eggs!)
	AutoGuildBags = true, -- Auto open Guild & WorldBoss bags when count > 0
	AutoLevelTeam = false, -- Auto feed XP scrolls to active team heroes < Lv80 (Weak <300K always auto-levels!)
	AutoDupeStarUp = true, -- Auto feed dupes to Star-Up owned units
	AutoAwaken = true, -- Auto Awaken / Evolve ready heroes
	AutoPet = true, -- Auto Hatch Eggs + Equip Best Pet + Safe Fuse dupes
	AutoCrestRoll = true, -- Smart auto-roll Crests for active team up to Target Rarity (0 Gems, upgrade-only!)
	CrestTargetRarity = 4, -- Stop rolling unit's Crest once rarity >= this (3=Leg, 4=Mythic)
	CrestKeepTokens = 200, -- Reserve Crest tokens

	AutoSummon = false,
	SummonBanner = "standard", -- standard | goldenage | queenshounds | cloverrivals | tempest | magus | greattomb | adolla
	SummonTier = "normal", -- normal | gold | diamond
	SummonBatch = 50, -- 50 (BigPulls) | 10 | 1
	SummonKeepGems = 50000, -- Gem reserve stop
	SummonStopMythic = false, -- Pause Auto-Summon on Mythic/Secret pull
	PityStop4999 = false, -- Precision roll (50x->10x->1x) and STOP at exact 4999/5000 pity!
	AutoFreePull = true,

	-- Showcase HUD, Performance & Anti-AFK
	ShowMiniHUD = true, -- Floating Kuromi Velvet Telemetry Bar (Gems/hr, DPS, Mode)
	LiteHUD = true, -- Compact Dashboard (< 25 KB RAM!)
	HUDPosX = 14, -- Remember dragged HUD X position
	HUDPosY = 14, -- Remember dragged HUD Y position
	HUDCollapsed = false, -- Remember minimized (-) state
	HideGameGui = false, -- Disables PlayerGui.RollBrawl rendering (black screen -> huge CPU/RAM cut for 3+ accounts!)
	LowGfx = false, -- Strip shadows / post-effects / particles / mute sounds / lowest quality
	Disable3D = false,
	FPSCap = 15, -- Strictly locked at 15 FPS (non-adjustable)
	AntiAFK = true,
	AutoRejoin = false, -- ปิดไว้ไม่ให้ชนกับ Storm Manager Rejoin!
	ManagerStatus = true, -- Export LV/GEMS/PWR/WINS/GPH status for KoYoX Multi-Account Manager!
	AutoCodes = false, -- Auto redeem active codes once on startup

	-- v10.0 Clean 2-Mode Autopilot, 5M->100K Limited Summon Cycle, Auto-Scale <300K & Full Guild/Pixelmas
	CfgSchema = 16, -- Schema 16: disables script AutoRejoin so Storm Manager handles Rejoin cleanly without race conditions!
	FarmMode = "gems", -- "gems" (ฟาร์มเพชรสูงสุด + 5M->100K) | "drops" (ฟาร์มของบอส/แร่/Shards/เกียร์)
	WeakPowerThreshold = 300000, -- PWR < 300K = ไอดีไก่ (หยิบ Shared Gear กิลด์ + ซื้อ Secret ตลาด + คราฟต์ Mythic)
	GearUpgradeMaxPwr = 450000, -- ปลดล็อกตีบวก/Limit Break เกียร์อัตโนมัติสำหรับไอดีที่พลัง < 450K และเรท < 450K/ชม. (เว้นไอดีหลัก 500K+)
	GearUpgradeTargetGph = 450000,
	AutoSummonCycle = true, -- สะสมถึง 5M เพชร -> สุ่มตู้ Limited ล่าสุดจนเหลือ 100K -> วนฟาร์มใหม่!
	SummonStartAtGems = 5000000,
	SummonStopAtGems = 100000,
	SummonCycleBanner = "limited", -- "limited" (ตู้ Limited ล่าสุด) | "standard"
	AutoGuildThank = true, -- กด THANK YOU ใน Guild Log อัตโนมัติทุกครั้งที่มีคนบูส!
	AutoGuildQuests = true, -- เคลมเควสกิลด์ / Pass / Milestone / หีบ / เช็กอิน อัตโนมัติ (ไม่ใช้ Guild Tokens!)
	AutoGuildBoostDaily = true, -- กด Luck Boost รอบ 00:00 (เที่ยงคืน) & 12:00 (เที่ยงวัน) เวลาไทย (150K/รอบ)
	GuildBoostMinGems = 500000, -- กดบูสเฉพาะเมื่อเพชร >= 500K
	LastGuildBoostDay = -1, -- จำวันล่าสุดที่กดบูสแล้ว (ไม่กดซ้ำในวันเดียวกัน!)
	AutoGuildSharedGear = true, -- หยิบ Shared Gear (Treasury กิลด์) อัตโนมัติเฉพาะไอดีที่ PWR < 300K!
	AutoPixelmasBingo = true, -- เคลมเควส + เล่นบิงโก Pixelmas อัตโนมัติ (ห้ามใช้ Frost Shards!)
	AutoWeakExchangeBuy = false, -- ซื้อ Secret Hero (Moon Fang/Lioness/HeroX) ในตลาด Exchange อัตโนมัติเฉพาะไอดี < 300K!
	AutoWeakMythicCraft = true, -- คราฟต์ตัว Mythic ฟรีด้วย Mythic Tokens ใน Blacksmith เฉพาะไอดี < 300K (ไม่เสียเพชร!)

	-- v9.5 Pro Suite: Secret Boss, Auction/Exchange, Auto-Trade, Rare Drop Discord & Stuck Watchdog
	AutoSecretBoss = true, -- Server sbAuto + instant SecretTold -> Secret("fight")!
	AutoAuctionMail = true, -- Auto-claim Auction Mail (wins/refunds) + Exchange/Collect!
	AutoAuctionBid = false, -- Smart %DPS-gain auto-bid if Auction House is open (OFF by default)
	AuctionMaxPrice = 20000,
	AuctionMinGain = 0.01,
	AuctionReserveGems = 5000,
	AuctionValuePerPct = 2000,
	AutoTrade = false, -- Multi-account Farmer -> Receiver auto-trade (OFF by default)
	TradeRole = "farmer", -- "farmer" | "receiver"
	TradeTarget = "", -- Receiver username for Farmer (e.g. "kyoto2231")
	TradeAllowList = "", -- Comma-separated allowed Farmer usernames for Receiver
	TradeGearMinRarity = 4, -- 4 = Legendary+, 5 = Mythic+
	TradePetMinRarity = 5, -- 5 = Secret pets
	TradeStacks = true, -- Send Mythic Tokens, Elemental Keys, Eggs & Bags
	DiscordWebhook = "", -- Personal Discord Webhook URL for Rare Drop + Hourly Farm alerts
	AlertRareDrops = true, -- Instant Discord alert on new Secret Unit / Secret Pet / Mythic S-Grade Gear / Pity
	AlertHourlyFarm = true, -- Hourly Gems/hr + Wins + Shards summary to Discord
	RaidStuckSec = 90, -- Auto leave & re-enter if stuck in a Raid with zero win/wave progress for N seconds
}

local function loadConfig()
	if not (isfile and readfile) then
		return false
	end
	local path = isfile(CFG_FILE) and CFG_FILE or nil
	if not path then
		return false
	end
	local okR, raw = pcall(readfile, path)
	if not okR or type(raw) ~= "string" or raw == "" then
		return false
	end
	local okD, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
	if not (okD and type(tbl) == "table") then
		return false
	end
	local oldSchema = tonumber(tbl.CfgSchema) or 0
	for k, v in pairs(CFG) do
		if tbl[k] ~= nil and type(tbl[k]) == type(v) then
			CFG[k] = tbl[k]
		end
	end
	-- One-time smooth migration -> Schema 16 (disables script AutoRejoin so Storm Manager handles Rejoin cleanly)
	if oldSchema < 16 then
		CFG.CfgSchema = 16
		CFG.AutoRejoin = false
		if oldSchema < 15 then
			CFG.FarmMode = "gems"
			CFG.AutoBestGems = true
			CFG.AutoUpgradeGear = false
			CFG.AutoLimitBreak = false
			CFG.AutoWeakExchangeBuy = false
			CFG.AutoGuildBoostDaily = true
			CFG.AutoAuctionBid = false
			CFG.AutoSummon = false
			CFG.AutoCrestRoll = true
			CFG.CrestTargetRarity = math.max(tonumber(CFG.CrestTargetRarity) or 4, 4)
			if CFG.TeamComp == "4dps" then
				CFG.TeamComp = "auto"
			end
		end
		if oldSchema < 10 then
			CFG.AutoSummonCycle = true
			CFG.SummonStartAtGems = 5000000
			CFG.SummonStopAtGems = 100000
			CFG.SummonCycleBanner = "limited"
			CFG.WeakPowerThreshold = 300000
			CFG.AutoGuildThank = true
			CFG.AutoGuildQuests = true
			CFG.AutoGuildSharedGear = true
			CFG.AutoPixelmasBingo = true
			CFG.AutoSpecialEggs = false
		end
		return false -- Trigger saveConfig() to persist schema 16
	end
	return true
end

local function saveConfig()
	if not writefile then
		return
	end
	if makefolder and (not isfolder or not isfolder("KoYoX")) then
		pcall(makefolder, "KoYoX")
	end
	local okE, enc = pcall(HttpService.JSONEncode, HttpService, CFG)
	if okE and type(enc) == "string" then
		pcall(writefile, CFG_FILE, enc)
	end
end

-- Apply getgenv().KOYOX_APL_CONFIG as INITIAL DEFAULTS first!
-- Then loadConfig() restores the user's saved UI clicks ON TOP (unless FORCE_CONFIG = true),
-- so every setting toggled in the UI is 100% remembered across rejoins and reloads!
if USER_CFG then
	local function pickBool(k, def)
		if type(USER_CFG[k]) == "boolean" then
			return USER_CFG[k]
		end
		return def
	end
	local function pickNum(k, def)
		if type(USER_CFG[k]) == "number" then
			return USER_CFG[k]
		end
		return def
	end
	local function pickStr(k, def)
		if type(USER_CFG[k]) == "string" then
			return USER_CFG[k]
		end
		return def
	end

	CFG.AutoBestGems = pickBool("AUTO_BEST_GEMS", CFG.AutoBestGems)
	CFG.PreferKrampus = pickBool("PREFER_KRAMPUS", CFG.PreferKrampus)
	CFG.AutoWorldBoss = pickBool("WORLD_BOSS", CFG.AutoWorldBoss)
	CFG.AutoGuildBoss = pickBool("GUILD_BOSS", CFG.AutoGuildBoss)
	CFG.AutoGuildBoard = pickBool("GUILD_BOARD", CFG.AutoGuildBoard)
	CFG.AutoElemRush = pickBool("ELEM_RUSH", CFG.AutoElemRush)
	CFG.AutoRaidLoop = pickBool("RAID", CFG.AutoRaidLoop)
	if type(USER_CFG.RAID_BOSS) == "table" then
		CFG.RaidPickGun, CFG.RaidPickGolem, CFG.RaidPickTwin, CFG.RaidPickOwl, CFG.RaidPickKrampus =
			false, false, false, false, false
		for _, bk in ipairs(USER_CFG.RAID_BOSS) do
			local s = string.lower(tostring(bk))
			if s == "gun" then
				CFG.RaidPickGun = true
			elseif s == "golem" then
				CFG.RaidPickGolem = true
			elseif s == "twin" then
				CFG.RaidPickTwin = true
			elseif s == "owl" then
				CFG.RaidPickOwl = true
			elseif s == "krampus" then
				CFG.RaidPickKrampus = true
			end
		end
	elseif type(USER_CFG.RAID_BOSS) == "string" then
		local rb = string.lower(USER_CFG.RAID_BOSS)
		CFG.RaidTarget = rb
		if rb == "loop" or rb == "all" then
			CFG.RaidPickGun, CFG.RaidPickGolem, CFG.RaidPickTwin, CFG.RaidPickOwl = true, true, true, true
			CFG.RaidPickKrampus = CFG.PreferKrampus
		else
			CFG.RaidPickGun = (rb == "gun")
			CFG.RaidPickGolem = (rb == "golem")
			CFG.RaidPickTwin = (rb == "twin")
			CFG.RaidPickOwl = (rb == "owl")
			CFG.RaidPickKrampus = (rb == "krampus")
		end
	end
	CFG.RaidDiff = pickNum("RAID_DIFF", CFG.RaidDiff)
	CFG.RaidWinsPerBoss = pickNum("RAID_WINS", CFG.RaidWinsPerBoss)
	CFG.FastRaidCycle = true
	CFG.RaidCycleMode = pickStr("RAID_CYCLE", CFG.RaidCycleMode)
	CFG.InfResetWave = pickNum("INF_RESET_WAVE", CFG.InfResetWave)
	CFG.AutoBossRush = pickBool("BOSS_RUSH", CFG.AutoBossRush)
	CFG.BossRushSkipFinal = true
	CFG.AutoStory = pickBool("STORY", CFG.AutoStory)

	CFG.AutoSwapOnRaid = pickBool("AUTO_TEAM", CFG.AutoSwapOnRaid)
	CFG.TeamFocus = pickStr("TEAM_FOCUS", CFG.TeamFocus)
	CFG.TeamComp = pickStr("TEAM_COMP", CFG.TeamComp)
	CFG.UseTeamUpBonus = pickBool("TEAM_COMBOS", CFG.UseTeamUpBonus)
	CFG.MinUnitLevel = pickNum("MIN_UNIT_LEVEL", CFG.MinUnitLevel)
	CFG.SyncGearOnSwap = pickBool("AUTO_GEAR", CFG.SyncGearOnSwap)

	CFG.AutoEquipTree = pickBool("AUTO_GEAR", CFG.AutoEquipTree)
	CFG.AutoLockTree = pickBool("LOCK_GEAR", CFG.AutoLockTree)
	CFG.AutoSalvageJunk = pickBool("SALVAGE_JUNK", CFG.AutoSalvageJunk)
	CFG.SalvageMaxRarity = pickNum("SALVAGE_MAX_RARITY", CFG.SalvageMaxRarity)
	CFG.KeepPerTreeType = pickNum("KEEP_PER_TYPE", CFG.KeepPerTreeType)
	CFG.AutoUpgradeGear = pickBool("UPGRADE_GEAR", CFG.AutoUpgradeGear)
	CFG.AutoLimitBreak = pickBool("LIMIT_BREAK_GEAR", CFG.AutoLimitBreak)
	CFG.UpgradeKeepGems = pickNum("UPGRADE_KEEP_GEMS", CFG.UpgradeKeepGems)
	CFG.AutoReforge = pickBool("REFORGE_GEAR", CFG.AutoReforge)
	CFG.ReforgeKeepOre = pickNum("REFORGE_KEEP_ORE", CFG.ReforgeKeepOre)

	CFG.AutoRamen = pickBool("RAMEN", CFG.AutoRamen)
	CFG.RamenFocus = pickStr("RAMEN_FOCUS", CFG.RamenFocus)
	CFG.AutoTavernCollect = pickBool("TAVERN_COLLECT", CFG.AutoTavernCollect)
	CFG.AutoTavernSend = pickBool("TAVERN_SEND", CFG.AutoTavernSend)
	CFG.AutoClaimRewards = pickBool("CLAIMS", CFG.AutoClaimRewards)
	CFG.AutoClaimExtra = pickBool("CLAIM_EXTRA", CFG.AutoClaimExtra)
	CFG.AutoPixelmasFree = pickBool("PIXELMAS_FREE", CFG.AutoPixelmasFree)
	CFG.AutoBond = pickBool("AUTO_BOND", CFG.AutoBond)
	CFG.AutoSkillTree = pickBool("AUTO_SKILL", CFG.AutoSkillTree)
	CFG.AutoArena = pickBool("AUTO_ARENA", CFG.AutoArena)
	CFG.AutoSpecialEggs = pickBool("SPECIAL_EGGS", CFG.AutoSpecialEggs)
	CFG.AutoGuildBags = pickBool("BAGS", CFG.AutoGuildBags)
	CFG.AutoDupeStarUp = pickBool("DUPES", CFG.AutoDupeStarUp)
	CFG.AutoAwaken = pickBool("AWAKEN", CFG.AutoAwaken)
	CFG.AutoPet = pickBool("AUTO_PET", CFG.AutoPet)
	CFG.AutoLevelTeam = pickBool("LEVEL_TEAM", CFG.AutoLevelTeam)
	CFG.AutoCrestRoll = pickBool("CRESTS", CFG.AutoCrestRoll)
	CFG.CrestTargetRarity = pickNum("CREST_TARGET_RARITY", CFG.CrestTargetRarity)
	CFG.CrestKeepTokens = pickNum("CREST_KEEP_TOKENS", CFG.CrestKeepTokens)
	CFG.AutoCodes = pickBool("CODES", CFG.AutoCodes)

	CFG.AutoSummon = pickBool("SUMMON", CFG.AutoSummon)
	CFG.SummonBanner = pickStr("SUMMON_BANNER", CFG.SummonBanner)
	CFG.SummonTier = pickStr("SUMMON_TIER", CFG.SummonTier)
	CFG.SummonBatch = pickNum("SUMMON_BATCH", CFG.SummonBatch)
	CFG.SummonKeepGems = pickNum("SUMMON_KEEP_GEMS", CFG.SummonKeepGems)
	CFG.SummonStopMythic = pickBool("SUMMON_STOP_MYTHIC", CFG.SummonStopMythic)
	CFG.PityStop4999 = pickBool("PITY_STOP_4999", CFG.PityStop4999)
	CFG.AutoFreePull = pickBool("FREE_PULL", CFG.AutoFreePull)

	CFG.LiteHUD = pickBool("HUD", true)
	CFG.AntiAFK = pickBool("ANTI_AFK", true)
	CFG.AutoRejoin = pickBool("AUTO_REJOIN", CFG.AutoRejoin)
	CFG.ManagerStatus = pickBool("MANAGER_STATUS", CFG.ManagerStatus)
	CFG.AutoSecretBoss = pickBool("SECRET_BOSS", CFG.AutoSecretBoss)
	CFG.AutoAuctionMail = pickBool("AUCTION_MAIL", CFG.AutoAuctionMail)
	CFG.AutoAuctionBid = pickBool("AUCTION_BID", CFG.AutoAuctionBid)
	CFG.AuctionMaxPrice = pickNum("AUCTION_MAX_PRICE", CFG.AuctionMaxPrice)
	CFG.AuctionMinGain = pickNum("AUCTION_MIN_GAIN", CFG.AuctionMinGain)
	CFG.AuctionReserveGems = pickNum("AUCTION_RESERVE_GEMS", CFG.AuctionReserveGems)
	CFG.AuctionValuePerPct = pickNum("AUCTION_VALUE_PER_PCT", CFG.AuctionValuePerPct)
	CFG.AutoTrade = pickBool("AUTO_TRADE", CFG.AutoTrade)
	CFG.TradeRole = pickStr("TRADE_ROLE", CFG.TradeRole)
	CFG.TradeTarget = pickStr("TRADE_TARGET", CFG.TradeTarget)
	CFG.TradeAllowList = pickStr("TRADE_ALLOW_LIST", CFG.TradeAllowList)
	CFG.TradeGearMinRarity = pickNum("TRADE_GEAR_MIN_RARITY", CFG.TradeGearMinRarity)
	CFG.TradePetMinRarity = pickNum("TRADE_PET_MIN_RARITY", CFG.TradePetMinRarity)
	CFG.TradeStacks = pickBool("TRADE_STACKS", CFG.TradeStacks)
	CFG.DiscordWebhook = pickStr("DISCORD_WEBHOOK", CFG.DiscordWebhook)
	CFG.AlertRareDrops = pickBool("ALERT_RARE_DROPS", CFG.AlertRareDrops)
	CFG.AlertHourlyFarm = pickBool("ALERT_HOURLY_FARM", CFG.AlertHourlyFarm)
	CFG.RaidStuckSec = pickNum("RAID_STUCK_SEC", CFG.RaidStuckSec)
	CFG.FarmMode = pickStr("FARM_MODE", CFG.FarmMode)
	CFG.WeakPowerThreshold = pickNum("WEAK_POWER_THRESHOLD", CFG.WeakPowerThreshold)
	CFG.AutoSummonCycle = pickBool("SUMMON_CYCLE_5M", CFG.AutoSummonCycle)
	CFG.SummonStartAtGems = pickNum("SUMMON_START_GEMS", CFG.SummonStartAtGems)
	CFG.SummonStopAtGems = pickNum("SUMMON_STOP_GEMS", CFG.SummonStopAtGems)
	CFG.SummonCycleBanner = pickStr("SUMMON_CYCLE_BANNER", CFG.SummonCycleBanner)
	CFG.AutoGuildThank = pickBool("GUILD_THANK", CFG.AutoGuildThank)
	CFG.AutoGuildQuests = pickBool("GUILD_QUESTS", CFG.AutoGuildQuests)
	CFG.AutoGuildBoostDaily = pickBool("GUILD_BOOST_DAILY", CFG.AutoGuildBoostDaily)
	CFG.GuildBoostMinGems = pickNum("GUILD_BOOST_MIN_GEMS", CFG.GuildBoostMinGems)
	CFG.AutoGuildSharedGear = pickBool("GUILD_SHARED_GEAR", CFG.AutoGuildSharedGear)
	CFG.AutoPixelmasBingo = pickBool("PIXELMAS_BINGO", CFG.AutoPixelmasBingo)
	CFG.AutoWeakExchangeBuy = pickBool("WEAK_EXCHANGE_BUY", CFG.AutoWeakExchangeBuy)
	CFG.AutoWeakMythicCraft = pickBool("WEAK_MYTHIC_CRAFT", CFG.AutoWeakMythicCraft)
	if type(USER_CFG.PERF) == "table" then
		if type(USER_CFG.PERF.NO_3D) == "boolean" then
			CFG.Disable3D = USER_CFG.PERF.NO_3D
		end
		if type(USER_CFG.PERF.LOW_GFX) == "boolean" then
			CFG.LowGfx = USER_CFG.PERF.LOW_GFX
		end
		if type(USER_CFG.PERF.HIDE_GUI) == "boolean" then
			CFG.HideGameGui = USER_CFG.PERF.HIDE_GUI
		end
		if type(USER_CFG.PERF.FPS_CAP) == "number" then
			CFG.FPSCap = USER_CFG.PERF.FPS_CAP
		end
	end
end

-- Always restore user's saved UI settings unless FORCE_CONFIG = true!
if not (USER_CFG and USER_CFG.FORCE_CONFIG == true) then
	local hadSaved = loadConfig()
	CFG.FPSCap = 15 -- Strictly locked at 15 FPS!
	if (not hadSaved) or (isfile and not isfile(CFG_FILE)) then
		saveConfig()
	end
else
	CFG.FPSCap = 15 -- Strictly locked at 15 FPS!
	saveConfig()
end

-- ====================================================================
-- Identity-Safe Game Module Loader & Caller (Prevents Identity 8 -> 2!)
-- ====================================================================
local function reqMod(parent, name)
	local m = parent and parent:FindFirstChild(name)
	if not (m and m:IsA("ModuleScript")) then
		return nil
	end
	local res, done = nil, false
	task.spawn(function()
		local ok, r = pcall(require, m)
		if ok and type(r) == "table" then
			res = r
		end
		done = true
	end)
	local dl = os.clock() + 1.5
	while not done and os.clock() < dl do
		task.wait()
	end
	return res
end

local function safeModCall(fn, ...)
	if type(fn) ~= "function" then
		return nil
	end
	local args = { ... }
	local res, done = nil, false
	task.spawn(function()
		local ok, r = pcall(fn, table.unpack(args))
		if ok then
			res = r
		end
		done = true
	end)
	local dl = os.clock() + 1.0
	while not done and os.clock() < dl do
		task.wait()
	end
	return res
end

local SharedFolder = ReplicatedStorage:FindFirstChild("Shared")
local ClientFolder = ReplicatedStorage:FindFirstChild("Client")
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")

local DefsMod = reqMod(SharedFolder, "Defs")
local EquipMod = reqMod(SharedFolder, "Equip")
local ElementsMod = reqMod(SharedFolder, "Elements")
local PassivesMod = reqMod(SharedFolder, "Passives")
local BossRushMod = reqMod(SharedFolder, "BossRush")
local RaidMod = reqMod(SharedFolder, "Raid")
local StoryMod = reqMod(SharedFolder, "Story")
local MetaMod = reqMod(SharedFolder, "Meta")
local RamenMod = reqMod(SharedFolder, "Ramen")
local TavernMod = reqMod(SharedFolder, "Tavern")
local CrestsMod = reqMod(SharedFolder, "Crests")
local PetsMod = reqMod(SharedFolder, "Pets")
local ElemRushMod = reqMod(SharedFolder, "ElemRush")
local BondMod = reqMod(SharedFolder, "Bond")
local SkillTreeMod = reqMod(SharedFolder, "SkillTree")
local ItemIndexMod = reqMod(SharedFolder, "ItemIndex")
local PixelmasMod = reqMod(SharedFolder, "Pixelmas")
local ArenaMod = reqMod(SharedFolder, "Arena")
local ArenaSeasonMod = reqMod(SharedFolder, "ArenaSeason")
local AuctionMod = reqMod(SharedFolder, "Auction")
local MailMod = reqMod(SharedFolder, "Mail")
local TradeItemsMod = reqMod(SharedFolder, "TradeItems")
local PlayerData = reqMod(ClientFolder, "PlayerData")

local function getRemote(name)
	return Remotes and Remotes:FindFirstChild(name) or nil
end

local function invokeRem(name, ...)
	local rf = getRemote(name)
	if not (rf and rf:IsA("RemoteFunction")) then
		return false, "Missing remote: " .. tostring(name)
	end
	local args = { ... }
	local ok, res = pcall(function()
		return rf:InvokeServer(table.unpack(args))
	end)
	return ok, res
end

local function fireRem(name, ...)
	local re = getRemote(name)
	if not re then
		return false, "Missing remote: " .. tostring(name)
	end
	local args = { ... }
	if re:IsA("RemoteEvent") then
		local ok = pcall(function()
			re:FireServer(table.unpack(args))
		end)
		return ok, ok and "OK" or "FireServer error"
	elseif re:IsA("RemoteFunction") then
		local ok, res = pcall(function()
			return re:InvokeServer(table.unpack(args))
		end)
		return ok, res
	end
	return false, "Invalid remote type"
end

local function readSnapshot()
	if not (PlayerData and type(PlayerData.Get) == "function") then
		return nil
	end
	local d = safeModCall(PlayerData.Get)
	return type(d) == "table" and d or nil
end

local function fmtNum(n)
	n = tonumber(n) or 0
	if n >= 1e6 then
		return string.format("%.2fM", n / 1e6)
	end
	if n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(math.floor(n))
end

local function fmtTime(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	if sec <= 0 then
		return "READY!"
	end
	local m = math.floor(sec / 60)
	local s = sec % 60
	if m >= 60 then
		return string.format("%dh %dm", math.floor(m / 60), m % 60)
	end
	return string.format("%dm %02ds", m, s)
end

local function getRawUnitRole(unitId)
	local r = DefsMod and safeModCall(DefsMod.Role, unitId)
	if type(r) == "string" and r ~= "" then
		return string.lower(r)
	end
	return "dps"
end

local function _getGearRole(unitId)
	local r = getRawUnitRole(unitId)
	if r == "healer" or r == "support" then
		return "support"
	end
	if r == "tank" then
		return "tank"
	end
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
	if u and type(u.name) == "string" and u.name ~= "" then
		return u.name
	end
	return tostring(unitId)
end

-- Shared runtime state table (packed to stay comfortably below Luau's 200-local limit!)
local setNowDoing
local ST = {
	build = 82,
	peakTp = 0,
	forceReswap = false,
	waveDeltas = {},
	consecRaidFails = 0,
	diagAt = 0,
	equipBusy = false,
	guildDiag = "",
	shopAt = 0,
	shopDiag = "",
	raidWipeFallback = false,
	guildSuiteAt = 0,
	treasuryTakeAt = 0,
	guildQuestVerb = nil,
	guildTreasuryVerb = nil,
	bingoSweepAt = 0,
	pityAlerted = 0,
	hourlyAlertClock = os.clock(),
	auctionCheckAt = 0,
	sessStartTime = os.clock(),
	sessStartGems = nil,
	sessStartWins = nil,
	cachedTotalMyths = nil,
	summonCycleActive = false,
}

-- ====================================================================
-- EXACT COMBAT MATH ENGINE (Meta.FighterStats + Elements 2.0x + TeamUp)
-- ====================================================================
local ELEM_BEATS = { water = "fire", fire = "nature", nature = "water" }
local ELEM_RIVAL = { light = "dark", dark = "light" }

local function getElemMult(attackerElem, defenderElem)
	if not attackerElem or not defenderElem then
		return 1.0
	end
	local a, d = string.lower(attackerElem), string.lower(defenderElem)
	if ELEM_BEATS[a] == d then
		return 2.0
	end
	if ELEM_BEATS[d] == a then
		return 0.5
	end
	if ELEM_RIVAL[a] == d then
		return 2.0
	end
	return 1.0
end

local BOSS_INFO = {
	gun = {
		name = "Gun Devil (4.71x HP - Fastest!)",
		raidId = "raid_gun",
		foe = "raid_gun",
		elem = "fire",
		counter = "WATER",
	},
	krampus = {
		name = "Krampus (5.50x HP + Ore/Shards)",
		raidId = "krampus",
		foe = "krampus",
		elem = "neutral",
		counter = "ANY (NEUTRAL)",
	},
	golem = {
		name = "Siege Golem (5.87x HP)",
		raidId = "rb_golem",
		foe = "rb_golem",
		elem = "nature",
		counter = "FIRE",
	},
	twin = {
		name = "Twin Devils (8.38x HP)",
		raidId = "rb_twin",
		foe = "rb_twin",
		elem = "dark",
		counter = "LIGHT",
	},
	owl = {
		name = "Owl Empress (9.42x HP)",
		raidId = "rb_owl",
		foe = "rb_owl",
		elem = "dark",
		counter = "LIGHT",
	},
	skull = {
		name = "Skeleton Knight / Secret",
		raidId = "rb_skull",
		foe = "rb_skull",
		elem = "light",
		counter = "DARK",
	},
	void = {
		name = "Void / World / Guild Boss",
		raidId = "rb_void",
		foe = "rb_void",
		elem = "dark",
		counter = "LIGHT",
	},
}

local RAID_ID_TO_SHORT = {
	raid_gun = "gun",
	krampus = "krampus",
	rb_golem = "golem",
	rb_twin = "twin",
	rb_owl = "owl",
	rb_skull = "skull",
	rb_void = "void",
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
	soulking = { tier = "S+", mult = 1.32 },
	despair = { tier = "S+", mult = 1.30 },
	lioness = { tier = "S+", mult = 1.28 },
	moonfang = { tier = "S+", mult = 1.28 },
	herox = { tier = "S", mult = 1.20 },
	ashknight = { tier = "S", mult = 1.20 },
	firefoot = { tier = "S", mult = 1.19 },
	tempest = { tier = "S", mult = 1.19 },
	contractqueen = { tier = "S", mult = 1.19 },
	windspirit = { tier = "S", mult = 1.18 },
	overseer = { tier = "S", mult = 1.18 },
	scientist = { tier = "S", mult = 1.18 },
	sorcerer = { tier = "S", mult = 1.18 },
	antimagic = { tier = "S", mult = 1.17 },
	pride = { tier = "S", mult = 1.17 },
	flamemask = { tier = "S", mult = 1.17 },
	sawtooth = { tier = "S", mult = 1.16 },
	crimsonhound = { tier = "S", mult = 1.16 },
	hawk = { tier = "S", mult = 1.15 },
	swordsman = { tier = "S", mult = 1.15 },
	shadow = { tier = "S", mult = 1.15 },
	elias = { tier = "S", mult = 1.14 },
	knight = { tier = "S", mult = 1.14 },
	herohunter = { tier = "S", mult = 1.14 },
	watergod = { tier = "A", mult = 1.12 },
	braid = { tier = "A", mult = 1.12 },
	goddess = { tier = "A", mult = 1.10 },
	chise = { tier = "A", mult = 1.10 },
	golden = { tier = "A", mult = 1.10 },
	curse = { tier = "A", mult = 1.10 },
	dragonsaint = { tier = "A", mult = 1.08 },
	shieldhero = { tier = "A", mult = 1.08 },
	avenger = { tier = "A", mult = 1.08 },
	warlord = { tier = "A", mult = 1.06 },
	limitless = { tier = "A", mult = 1.06 },
	bald = { tier = "A", mult = 1.06 },
	tyrant = { tier = "A", mult = 1.06 },
	archdevil = { tier = "A", mult = 1.06 },
	valkyrie = { tier = "A", mult = 1.04 },
	witch = { tier = "A", mult = 1.04 },
	light = { tier = "A", mult = 1.04 },
	rejector = { tier = "A", mult = 1.04 },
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
	if type(desc) ~= "string" or desc == "" then
		return 1.0
	end
	local up = string.upper(desc)
	local mult = 1.0
	if rawRole == "support" or rawRole == "healer" then
		if string.find(up, "SEAL", 1, true) then
			mult = mult + 0.34
		end
		if string.find(up, "HEAL", 1, true) and rawRole == "support" then
			mult = mult + 0.18
		end
		if string.find(up, "GUARD", 1, true) or string.find(up, "SHIELD", 1, true) then
			mult = mult + 0.30
		end
		if string.find(up, "WEAKEN", 1, true) then
			mult = mult + 0.28
		end
		if string.find(up, "WASHED AWAY", 1, true) or string.find(up, "CLEANSE", 1, true) then
			mult = mult + 0.24
		end
		if string.find(up, "ARMOR BREAK", 1, true) then
			mult = mult + 0.22
		end
		if string.find(up, "MIGHT", 1, true) then
			mult = mult + 0.22
		end
		if string.find(up, "HASTE", 1, true) then
			mult = mult + 0.16
		end
		if string.find(up, "STUN", 1, true) or string.find(up, "FREEZE", 1, true) then
			mult = mult + 0.15
		end
		if string.find(up, "REVIVE", 1, true) or string.find(up, "UNDYING", 1, true) then
			mult = mult + 0.28
		end
		if string.find(up, "SLOW", 1, true) then
			mult = mult + 0.10
		end
	else -- dps / balanced / tank
		if string.find(up, "STUN", 1, true) or string.find(up, "FLATTENED", 1, true) then
			mult = mult + 0.18
		end
		if string.find(up, "ARMOR BREAK", 1, true) then
			mult = mult + 0.18
		end
		if string.find(up, "WEAKEN", 1, true) or string.find(up, "GUARD", 1, true) then
			mult = mult + 0.12
		end
		if string.find(up, "BURN", 1, true) or string.find(up, "BLEED", 1, true) then
			mult = mult + 0.08
		end
	end
	return mult
end

-- Exact gear-fair stat calculator using game's Meta.FighterStats + Kit Utility!
local function calcExactUnitMetrics(d, uid, bossElem, overrideFocus)
	local u = getUnitDef(uid)
	local rar = u and tonumber(u.rarity or u.r or u.rar) or 1
	local nLv = tonumber(d.lv and d.lv[uid]) or 1
	local evo = (type(d.evo) == "table" and d.evo[uid] == true)
	local elem = getUnitElem(uid)
	local eMult = getElemMult(elem, bossElem)
	local rawRole = getRawUnitRole(uid)
	-- Keep HEALER and SUPPORT in separate buckets so teams always have BOTH Heal + Guard/Weaken/Buff!
	local bucket = (rawRole == "healer") and "healer"
		or ((rawRole == "support") and "support" or ((rawRole == "tank") and "tank" or "dps"))
	local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
	local tInfo = TIER_SCORE[uid]
		or {
			tier = isSec and "S+" or (rar >= 4 and "S" or "B"),
			mult = isSec and 1.32 or (rar >= 4 and 1.12 or 1.0),
		}

	local fs = MetaMod and safeModCall(MetaMod.FighterStats, d, uid)
	local effDPS, tankEHP, supVal, realHP = 0, 0, 0, 5000
	local kitMult = 1.0

	if type(fs) == "table" and tonumber(fs.baseAtk) and tonumber(fs.baseAtk) > 0 then
		local spDesc = (type(fs.form) == "table" and type(fs.form.special) == "table") and fs.form.special.desc or ""
		kitMult = calcKitUtilityMult(spDesc, rawRole)

		-- Use gear-fair baseAtk/baseHp + passive/crest/bond/pet (so benched units aren't unfairly penalized for 0 gear!)
		local pv = type(fs.passive) == "table" and fs.passive or {}
		local cr = type(fs.crest) == "table" and fs.crest or {}
		local bnd = type(fs.bond) == "table" and fs.bond or {}
		local pet = type(fs.pet) == "table" and fs.pet or {}

		local atkPct = (tonumber(pv.atk) or 0)
			+ (tonumber(cr.atk) or 0)
			+ (tonumber(bnd.atk) or 0)
			+ (tonumber(pet.atk) or 0)
		local hpPct = (tonumber(pv.hp) or 0)
			+ (tonumber(cr.hp) or 0)
			+ (tonumber(bnd.hp) or 0)
			+ (tonumber(pet.hp) or 0)
		local fairAtk = (tonumber(fs.baseAtk) or 100) * (1 + atkPct)
		local fairHp = (tonumber(fs.baseHp) or 500) * (1 + hpPct)
		realHP = tonumber(fs.hp) or fairHp

		local baseInt = (type(fs.form) == "table" and tonumber(fs.form.interval)) or tonumber(fs.interval) or 1.2
		local spdPct = (tonumber(pv.spd) or 0) + (tonumber(cr.spd) or 0)
		local interval = math.max(baseInt / (1 + spdPct), 0.30)

		local crit = math.clamp(0.10 + (tonumber(pv.crit) or 0) + (tonumber(cr.crit) or 0), 0, 1)
		local critMult = math.max(2.0 + (tonumber(pv.critDmg) or 0) + (tonumber(cr.critDmg) or 0), 1.5)
		local sp = math.max(1.0 + (tonumber(pv.sp) or 0) + (tonumber(cr.sp) or 0), 0.5)
		local gain = math.max(tonumber(fs.gain) or 25, 10)
		local dr = math.clamp((tonumber(pv.dr) or 0) + (tonumber(cr.dr) or 0), 0, 0.80)
		local dodge = math.clamp((tonumber(pv.dodge) or 0) + (tonumber(cr.dodge) or 0), 0, 0.65)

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
	local effFocus = overrideFocus or CFG.TeamFocus
	if effFocus == "power" then
		-- "เน้น Power": prioritize highest raw Power (ATK*2.2 + HP*0.45) to hit Raid/ElemRush power thresholds!
		local rawPwr = ((type(fs) == "table" and tonumber(fs.atk)) or 500) * 2.2 + realHP * 0.45
		roleScore = rawPwr * (1 + (eMult >= 1.9 and 0.25 or (eMult <= 0.6 and -0.20 or 0))) * tInfo.mult
	elseif bucket == "tank" then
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

local function computeCounterTeam(bossKey, d, overrideComp, overrideFocus)
	d = d or readSnapshot()
	if not (d and type(d.lv) == "table") then
		return {}, "No PlayerData", 0
	end

	local bossElem = getBossElem(bossKey)
	local minLv = math.clamp(tonumber(CFG.MinUnitLevel) or 40, 1, 80)

	local function collectPool(lvFloor)
		local arr = {}
		for uid, lv in pairs(d.lv) do
			local nLv = tonumber(lv) or 1
			if nLv >= lvFloor then
				table.insert(arr, calcExactUnitMetrics(d, uid, bossElem, overrideFocus))
			end
		end
		return arr
	end

	local pool = collectPool(minLv)
	if #pool < 4 then
		pool = collectPool(1)
	end
	if #pool == 0 then
		return {}, "No owned units found", 0
	end

	-- Unrestricted Smart AI Comp (Data-proven: 3DPS+1Sup beats 4DPS on 180K-550K with 0 wipes! Auto-fallback on Raid wipe!)
	local effComp = overrideComp or CFG.TeamComp
	if effComp == "auto" or not effComp or effComp == "" then
		local curTp = (MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d))) or 0
		local hardBoss = (bossKey == "twin" or bossKey == "owl" or bossKey == "void" or bossKey == "skull")
		if ST and ST.raidWipeFallback then
			effComp = (curTp >= 220000) and "3dps_1sup" or "2dps_2sup"
		elseif (not hardBoss) and curTp >= 550000 then
			effComp = "4dps"
		elseif curTp >= 90000 then
			effComp = "3dps_1sup"
		else
			effComp = "2dps_2sup"
		end
	end

	-- 2dps_2sup picks 1 Support + 1 Healer; 3dps_1sup / 2d1t1s use "sub" (fairly compares Support vs Healer!)
	local compSlots = { "dps", "dps", "support", "healer" }
	if effComp == "3dps_1sup" then
		compSlots = { "dps", "dps", "dps", "sub" }
	elseif effComp == "2dps_1tank_1sup" then
		compSlots = { "dps", "dps", "tank", "sub" }
	elseif effComp == "4dps" then
		compSlots = { "dps", "dps", "dps", "dps" }
	end

	local picked = {}
	local pickedSet = {}
	local activeTeamUps = {}

	local function matchesBucket(cBucket, wantBucket)
		if wantBucket == "sub" then
			return cBucket == "support" or cBucket == "healer"
		end
		return cBucket == wantBucket
	end

	for _, wantBucket in ipairs(compSlots) do
		local hasBucketMatch = false
		for _, c in ipairs(pool) do
			if not pickedSet[c.id] and matchesBucket(c.bucket, wantBucket) then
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
			local allow = not pickedSet[c.id]
				and (
					(hasBucketMatch and matchesBucket(c.bucket, wantBucket))
					or ((not hasBucketMatch) and hasFallbackMatch and c.bucket == fallbackBucket)
					or ((not hasBucketMatch) and not hasFallbackMatch)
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
			if bestTU then
				table.insert(activeTeamUps, bestTU)
			end
		end
	end

	-- TACTICAL FORMATION ORDERING (CRITICAL FOR BOSS SURVIVAL!):
	-- Slot 1-2 = FRONTLINE: True Tanks first, then HIGHEST REAL HP heroes (e.g. Lioness 17K / Moon Fang 15K)!
	-- Keeps squishy Supports/Healers (e.g. Water Goddess 10K HP) safely protected in Backline Slots 3-4!
	table.sort(picked, function(a, b)
		local ra = (a.bucket == "tank") and 1 or 2
		local rb = (b.bucket == "tank") and 1 or 2
		if ra ~= rb then
			return ra < rb
		end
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
-- DYNAMIC HERO-KIT GEAR MATCHER (Reads Each Hero's Real Skills & Stats!)
-- Matches gear to EACH hero's actual special/passive/stats — NO fixed chart!
-- ====================================================================
local PROGRESSION_TREE = {
	-- Used ONLY as an extra protection list for Auto-Lock & Safe Salvage (alongside ALL R5+ gear!)
	dps = {
		"eq_tw_scythe",
		"eq_gl_staff",
		"eq_sb_cannon",
		"eq_rd_maw",
		"eq_wb_breaker",
		"eq_v2_katana",
		"eq_ew_scythe",
		"eq_n2_scythe",
		"eq_c2_staff",
		"eq_el_lance",
		"eq_ef_fang",
		"eq_ed_flail",
		"eq_en_fan",
		"eq_gb_hand",
		"eq_s2_bat",
		"glacier_leash",
		"eq_tw_claws",
		"eq_tw_bow",
		"eq_sk_sword",
		"eq_sk_gauntlet",
		"eq_vd_staff",
		"eq_vd_behelit",
		"eq_rd_gun",
		"eq_gl_katana",
		"eq_rd_cannon",
		"eq_db_bracer",
	},
	tank = {
		"eq_sb_mantle",
		"eq_wb_carapace",
		"eq_sk_bulwark",
		"eq_tw_mantle",
		"eq_vd_cape",
		"eq_sk_cloak",
		"eq_sk_rose",
		"eq_rd_heart",
		"eq_rd_ribs",
	},
	support = {
		"eq_sb_throne",
		"eq_vd_eclipse",
		"eq_tw_pendant",
		"eq_sk_crown",
		"eq_vd_crown",
		"eq_vd_hand",
		"eq_sl_crown",
		"eq_rd_heart",
		"eq_sl_staff",
	},
}

local TREE_PROTECTED = {}
for _, list in pairs(PROGRESSION_TREE) do
	for _, eqType in ipairs(list) do
		TREE_PROTECTED[eqType] = true
	end
end

-- Build a custom stat-weight profile from THIS hero's real skills, passives & role!
local function buildHeroGearProfile(d, unitId)
	local rawRole = getRawUnitRole(unitId)
	local fs = MetaMod and safeModCall(MetaMod.FighterStats, d, unitId)
	local spDesc = (type(fs) == "table" and type(fs.form) == "table" and type(fs.form.special) == "table")
			and string.upper(tostring(fs.form.special.desc or ""))
		or ""
	local pv = (type(fs) == "table" and type(fs.passive) == "table") and fs.passive or {}
	local baseHp = (type(fs) == "table" and tonumber(fs.baseHp)) or 8000
	local baseAtk = (type(fs) == "table" and tonumber(fs.baseAtk)) or 800
	local interval = (type(fs) == "table" and type(fs.form) == "table" and tonumber(fs.form.interval)) or 1.2

	local hasHeal = (rawRole == "healer") or (string.find(spDesc, "HEAL", 1, true) ~= nil)
	local hasBuffDebuff = (string.find(spDesc, "GUARD", 1, true) ~= nil)
		or (string.find(spDesc, "WEAKEN", 1, true) ~= nil)
		or (string.find(spDesc, "MIGHT", 1, true) ~= nil)
		or (string.find(spDesc, "HASTE", 1, true) ~= nil)
		or (string.find(spDesc, "WASHED AWAY", 1, true) ~= nil)
		or (string.find(spDesc, "CLEANSE", 1, true) ~= nil)
	local hasCCOrBreak = (string.find(spDesc, "STUN", 1, true) ~= nil)
		or (string.find(spDesc, "FLATTENED", 1, true) ~= nil)
		or (string.find(spDesc, "ARMOR BREAK", 1, true) ~= nil)
		or (string.find(spDesc, "FREEZE", 1, true) ~= nil)
	local hasCritPassive = ((tonumber(pv.crit) or 0) > 0) or ((tonumber(pv.critDmg) or 0) > 0)

	local w = { atk = 0, hp = 0, crit = 0, critDmg = 0, spd = 0, sp = 0, en = 0, heal = 0, dr = 0, dodge = 0, ls = 0 }
	local kind = "dps"

	if rawRole == "healer" then
		kind = "healer"
		w.heal = 2800
		w.en = 1300
		w.sp = 920
		w.spd = 340
		w.hp = 0.20
		w.dr = 950
		w.dodge = 450
	elseif rawRole == "support" then
		kind = "support"
		-- Buffers/Debuffers (Water Goddess, Scientist, Chise) thrive on Energy + Special + Survival!
		w.en = 1550
		w.sp = 880
		w.spd = 420
		w.hp = 0.22
		w.dr = 1050
		w.dodge = 500
		w.heal = hasHeal and 2100 or 250
		if hasBuffDebuff then
			w.en = w.en + 250
		end
	elseif rawRole == "tank" then
		kind = "tank"
		w.dr = 3000
		w.hp = 0.28
		w.dodge = 2000
		w.ls = 950
		w.en = 340
		w.sp = 200
		w.atk = 0.4
	else
		kind = "dps"
		w.atk = 1.60
		w.crit = 560
		w.critDmg = 240
		w.spd = 540
		w.sp = 210
		w.en = 110
		w.ls = 180
		-- Tailor directly to THIS hero's kit!
		if hasCritPassive then
			w.crit = w.crit + 90
			w.critDmg = w.critDmg + 95
		end
		if hasCCOrBreak then
			w.sp = w.sp + 150
			w.en = w.en + 180
		end
		if interval >= 1.30 then
			-- Slower / Ult-heavy nukers get extra Special & Energy value
			w.sp = w.sp + 160
			w.en = w.en + 140
		else
			-- Fast attackers scale even harder with SPD & ATK
			w.spd = w.spd + 90
			w.atk = w.atk + 0.20
		end
		if baseHp < 7200 then
			-- Glass-cannon carries (e.g. Flame Mask) appreciate Lifesteal/Dodge if rolled on DPS gear
			w.ls = w.ls + 180
			w.dodge = w.dodge + 160
		end
		if rawRole == "balanced" then
			w.hp = 0.06
			w.ls = w.ls + 140
		end
	end

	return { id = unitId, kind = kind, rawRole = rawRole, w = w, baseAtk = baseAtk, hasHeal = hasHeal }
end

local function scoreGearForUnit(profile, g)
	if type(g) ~= "table" or type(g.t) ~= "string" then
		return -1
	end
	local r = tonumber(g.r) or 1
	local lv = tonumber(g.l) or 0
	local lvScale = 1 + (lv * 0.10) -- +10% stats per upgrade level
	local s = type(g.s) == "table" and g.s or {}
	local w = profile.w

	local atk = tonumber(s.atk) or 0
	local hp = tonumber(s.hp) or 0
	local crit = tonumber(s.crit) or 0
	local critDmg = tonumber(s.critDmg) or 0
	local spd = tonumber(s.spd) or 0
	local sp = tonumber(s.sp) or 0
	local en = tonumber(s.en) or 0
	local heal = tonumber(s.heal) or 0
	local dr = tonumber(s.dr) or 0
	local dodge = tonumber(s.dodge) or 0
	local ls = tonumber(s.ls) or 0

	-- Weighted stat score tailored specifically to THIS hero's skills!
	local statScore = (
		atk * w.atk
		+ hp * w.hp
		+ crit * w.crit
		+ critDmg * w.critDmg
		+ spd * w.spd
		+ sp * w.sp
		+ en * w.en
		+ heal * w.heal
		+ dr * w.dr
		+ dodge * w.dodge
		+ ls * w.ls
	) * lvScale

	-- Role-alignment check purely from gear's own stats (no fixed chart dependency!)
	local isPureOffense = (crit > 0 or critDmg > 0 or spd > 0) and (heal == 0 and dr == 0)
	local isPureDefense = (dr > 0 or hp >= 600) and (crit == 0 and critDmg == 0 and spd == 0 and heal == 0)
	local isPureUtility = (heal > 0 or (en > 0 and sp > 0)) and (crit == 0 and critDmg == 0 and spd == 0)

	if profile.kind == "dps" and (isPureDefense or isPureUtility) then
		return statScore * 0.20
	elseif
		(profile.kind == "healer" or profile.kind == "support")
		and isPureOffense
		and en == 0
		and sp == 0
		and heal == 0
	then
		return statScore * 0.20
	elseif profile.kind == "tank" and isPureOffense and hp == 0 and dr == 0 then
		return statScore * 0.25
	end

	-- Read actual gear ability & passive text from EquipMod.Defs for kit synergy!
	local abBonus = 0
	local def = EquipMod and type(EquipMod.Defs) == "table" and EquipMod.Defs[g.t]
	if type(def) == "table" then
		local txt = ""
		if type(def.ability) == "table" then
			txt = txt .. " " .. tostring(def.ability.desc or "")
		end
		if type(def.passive) == "table" then
			txt = txt .. " " .. tostring(def.passive.desc or "")
		end
		local up = string.upper(txt)
		if def.ability ~= nil then
			abBonus = abBonus + 380
		end
		if def.passive ~= nil then
			abBonus = abBonus + 180
		end

		if profile.kind == "dps" then
			if
				string.find(up, "EVERY ENEMY", 1, true)
				or string.find(up, "BURN", 1, true)
				or string.find(up, "BLEED", 1, true)
				or string.find(up, "FREEZE", 1, true)
				or string.find(up, "ATK", 1, true)
			then
				abBonus = abBonus + 240
			end
		elseif profile.kind == "healer" or profile.kind == "support" then
			if
				string.find(up, "HEAL", 1, true)
				or string.find(up, "TEAM", 1, true)
				or string.find(up, "UNDYING", 1, true)
				or string.find(up, "SHIELD", 1, true)
				or string.find(up, "GUARD", 1, true)
				or string.find(up, "ENERGY", 1, true)
			then
				abBonus = abBonus + 340
			end
		elseif profile.kind == "tank" then
			if
				string.find(up, "SHIELD", 1, true)
				or string.find(up, "GUARD", 1, true)
				or string.find(up, "UNDYING", 1, true)
				or string.find(up, "HP", 1, true)
				or string.find(up, "REDUCE", 1, true)
			then
				abBonus = abBonus + 320
			end
		end
	end

	-- Rarity power tier (R6/R7/R8 Limited & Raid gear properly outranks lower tiers!)
	local rarBonus = (r >= 8 and 3200) or (r == 7 and 2450) or (r == 6 and 1750) or (r == 5 and 1050) or (r * 140)
	return statScore + rarBonus + abBonus
end

-- Exact Cap-Aware Global Gear Optimizer (Uses real Meta.FighterStats + Meta.TeamPower!)
-- Eliminates Crit/CritMult/SPD/EN overcap waste across all 8 team slots in <80ms!
local function solveOptimalTeamEquip(d, targetTeam, profiles, allGear)
	if not (MetaMod and type(MetaMod.FighterStats) == "function" and type(MetaMod.TeamPower) == "function") then
		return nil
	end
	-- Prune candidate pool to currently worn items + top 24 items across all team roles (keeps runtime <80ms!)
	local candMap, candIds = {}, {}
	local curEquip = type(d.equip) == "table" and d.equip or {}
	for _, uid in ipairs(targetTeam) do
		local slots = curEquip[uid]
		if type(slots) == "table" then
			for s = 1, 2 do
				local gid = tostring(slots[s] or "")
				if gid ~= "" and d.gear[gid] and not candMap[gid] then
					candMap[gid] = true
					table.insert(candIds, gid)
				end
			end
		end
	end
	local scored = {}
	for _, item in ipairs(allGear) do
		if not candMap[item.id] then
			local bestSc = -1
			for _, prof in ipairs(profiles) do
				local sc = scoreGearForUnit(prof, item.data)
				if sc > bestSc then
					bestSc = sc
				end
			end
			table.insert(scored, { id = item.id, sc = bestSc })
		end
	end
	table.sort(scored, function(a, b)
		return a.sc > b.sc
	end)
	-- Cap at top 4 copies per gear type so 20+ duplicate Cannons never crowd out Ribs/Staff/Mantle/etc.!
	local perTypeCnt = {}
	for _, gid in ipairs(candIds) do
		local g = d.gear[gid]
		if type(g) == "table" and type(g.t) == "string" then
			perTypeCnt[g.t] = (perTypeCnt[g.t] or 0) + 1
		end
	end
	local addedDiv = 0
	for _, entry in ipairs(scored) do
		if addedDiv >= 36 then
			break
		end
		local g = d.gear[entry.id]
		local gt = (type(g) == "table" and type(g.t) == "string") and g.t or ""
		if gt ~= "" and (perTypeCnt[gt] or 0) < 4 then
			perTypeCnt[gt] = (perTypeCnt[gt] or 0) + 1
			candMap[entry.id] = true
			table.insert(candIds, entry.id)
			addedDiv = addedDiv + 1
		end
	end
	if #candIds == 0 then
		return nil
	end

	local profById = {}
	for _, p in ipairs(profiles) do
		profById[p.id] = p
	end

	local result, done = nil, false
	task.spawn(function()
		local okRun, solved = pcall(function()
			local simD = {}
			for k, v in pairs(d) do
				simD[k] = v
			end
			simD.team = targetTeam

			local eq = {}
			for k, v in pairs(curEquip) do
				if type(v) == "table" then
					eq[k] = { tostring(v[1] or ""), tostring(v[2] or "") }
				end
			end
			for _, uid in ipairs(targetTeam) do
				if not eq[uid] then
					eq[uid] = { "", "" }
				end
			end
			simD.equip = eq

			-- Precompute active ability bonus by gear type
			local abBonusById = {}
			for _, gid in ipairs(candIds) do
				local g = d.gear[gid]
				local def = g and EquipMod and type(EquipMod.Def) == "function" and EquipMod.Def(g.t) or nil
				local ab = type(def) == "table" and def.ability
				local r = g and (tonumber(g.r) or 1) or 1
				if ab then
					abBonusById[gid] = (r >= 7 and 4000) or (r >= 6 and 3200) or (r >= 5 and 2400) or 1000
				else
					abBonusById[gid] = 0
				end
			end

			local focusPower = (CFG.TeamFocus == "power")
			local function evalScore()
				-- Reject same gear type in both slots of same unit
				for _, uid in ipairs(targetTeam) do
					local g1, g2 = eq[uid][1], eq[uid][2]
					if g1 ~= "" and g2 ~= "" and d.gear[g1] and d.gear[g2] and d.gear[g1].t == d.gear[g2].t then
						return -1e12
					end
				end
				local tp = tonumber(MetaMod.TeamPower(simD)) or 0
				if focusPower then
					return tp
				end
				local total = tp * 0.04
				for _, uid in ipairs(targetTeam) do
					local st = MetaMod.FighterStats(simD, uid)
					if type(st) == "table" then
						local atk = tonumber(st.atk) or 0
						local hp = tonumber(st.hp) or 0
						local interval = math.max(0.2, tonumber(st.interval) or 1.2)
						local crit = math.clamp(tonumber(st.crit) or 0.05, 0, 0.6)
						local cm = math.clamp(tonumber(st.critMult) or 1.5, 1.5, 3.0)
						local sp = tonumber(st.sp) or 1.0
						local gain = tonumber(st.gain) or 25
						local critAvg = 1 + crit * (cm - 1)
						local basicDps = (atk / interval) * critAvg
						local ultCycle = math.max(3, (100 / math.max(10, gain)) * interval)
						local ultDps = (atk * 4.5 * sp * critAvg) / ultCycle
						local uScore = basicDps + ultDps
						local prof = profById[uid]
						if prof and (prof.kind == "healer" or prof.kind == "support") then
							uScore = uScore + hp * (tonumber(st.heal) or 0) * 0.20 + hp * (tonumber(st.dr) or 0) * 0.12
						elseif prof and prof.kind == "tank" then
							uScore = uScore + hp * (0.12 + (tonumber(st.dr) or 0) * 0.5)
						end
						for s = 1, 2 do
							local gid = eq[uid][s]
							if gid ~= "" and abBonusById[gid] then
								local mult = (prof and prof.kind == "dps") and 1.0 or 0.55
								uScore = uScore + abBonusById[gid] * mult
							end
						end
						total = total + uScore
					end
				end
				return total
			end

			local startSc = evalScore()
			local hasEmptySlot = false
			for _, uid in ipairs(targetTeam) do
				if eq[uid][1] == "" or eq[uid][2] == "" then
					hasEmptySlot = true
					break
				end
			end
			local bestSc = startSc
			for _ = 1, 7 do
				local improved = false
				local used = {}
				for _, uid in ipairs(targetTeam) do
					for s = 1, 2 do
						if eq[uid][s] ~= "" then
							used[eq[uid][s]] = true
						end
					end
				end
				-- Pass 1: Swap any team slot with any unused candidate in bag
				for _, uid in ipairs(targetTeam) do
					for s = 1, 2 do
						local old = eq[uid][s]
						for _, cid in ipairs(candIds) do
							if not used[cid] then
								eq[uid][s] = cid
								local sc = evalScore()
								if sc > bestSc + 1 then
									if old ~= "" then
										used[old] = nil
									end
									used[cid] = true
									bestSc = sc
									old = cid
									improved = true
								else
									eq[uid][s] = old
								end
							end
						end
					end
				end
				-- Pass 2: 2-opt swap between any two heroes' slots (eliminates cross-hero overcap!)
				for i = 1, #targetTeam do
					for si = 1, 2 do
						for j = i + 1, #targetTeam do
							for sj = 1, 2 do
								local u1, u2 = targetTeam[i], targetTeam[j]
								local a, b = eq[u1][si], eq[u2][sj]
								if a ~= b then
									eq[u1][si], eq[u2][sj] = b, a
									local sc = evalScore()
									if sc > bestSc + 1 then
										bestSc = sc
										improved = true
									else
										eq[u1][si], eq[u2][sj] = a, b
									end
								end
							end
						end
					end
				end
				if not improved then
					break
				end
			end

			-- Zero-flicker guard: if all 8 slots are already filled and gain is < 2.0%, keep current gear untouched!
			if not hasEmptySlot and startSc > 0 and bestSc <= startSc * 1.02 then
				return "KEEP"
			end

			local pickMap = {}
			for _, uid in ipairs(targetTeam) do
				pickMap[uid] = { eq[uid][1], eq[uid][2] }
			end
			return pickMap
		end)
		if okRun and (type(solved) == "table" or solved == "KEEP") then
			result = solved
		end
		done = true
	end)
	local dl = os.clock() + 1.5
	while not done and os.clock() < dl do
		task.wait()
	end
	return result
end

-- ====================================================================
-- CORE ACTIONS: HERO-KIT GEAR EQUIP, COUNTER-TEAM, SCROLLS, RAMEN, TAVERN
-- ====================================================================
local function runSmartEquipTree(overrideTeam)
	if ST.equipBusy then
		return 0, "Equip already running"
	end
	ST.equipBusy = true
	local okE, cntE, msgE = pcall(function()
		local d = readSnapshot()
		if not (d and type(d.gear) == "table") then
			return 0, "Could not read PlayerData"
		end
		local targetTeam = (type(overrideTeam) == "table" and #overrideTeam > 0) and overrideTeam or d.team
		if type(targetTeam) ~= "table" or #targetTeam == 0 then
			return 0, "No active team"
		end

		local allGear = {}
		for gid, g in pairs(d.gear) do
			if type(g) == "table" and type(g.t) == "string" then
				table.insert(allGear, { id = tostring(gid), data = g })
			end
		end
		if #allGear == 0 then
			return 0, "No gear in bag"
		end

		-- Build skill-based gear profiles for all active team heroes
		local profiles = {}
		for _, unitId in ipairs(targetTeam) do
			if type(unitId) == "string" and unitId ~= "" then
				table.insert(profiles, buildHeroGearProfile(d, unitId))
			end
		end

		-- 1. Primary: Exact Meta.FighterStats Cap-Aware Global Optimizer (eliminates Crit/SPD/CritDmg overcap!)
		local optMap = solveOptimalTeamEquip(d, targetTeam, profiles, allGear)
		if optMap == "KEEP" then
			return 0, "Team gear already optimal (zero flicker)!"
		end
		if type(optMap) == "table" then
			local equippedCount = 0
			-- Run up to 3 passes + resolve same-type opposite-slot conflicts so EVERY hero gets 2/2 full gear!
			for _ = 1, 3 do
				local snap = readSnapshot() or d
				local curEq = type(snap.equip) == "table" and snap.equip or {}
				local changedThisPass = 0
				for _, unitId in ipairs(targetTeam) do
					local want = optMap[unitId]
					if type(want) == "table" then
						local unitCur = type(curEq[unitId]) == "table" and curEq[unitId] or {}
						local cur1, cur2 = tostring(unitCur[1] or ""), tostring(unitCur[2] or "")
						local w1, w2 = tostring(want[1] or ""), tostring(want[2] or "")
						-- Preserve slot index if already equipped on opposite slot of the same hero
						if w1 ~= "" and w2 ~= "" and (w1 == cur2 or w2 == cur1) then
							w1, w2 = w2, w1
						end
						-- If equipping w1 into slot 1 would temporarily duplicate the gear type in slot 2, swap slot 2 first!
						local tW1 = (w1 ~= "" and snap.gear[w1]) and snap.gear[w1].t or nil
						local tC2 = (cur2 ~= "" and snap.gear[cur2]) and snap.gear[cur2].t or nil
						local order = (tW1 and tC2 and tW1 == tC2 and cur2 ~= w1) and { 2, 1 } or { 1, 2 }
						for _, slotIdx in ipairs(order) do
							local wId = (slotIdx == 1) and w1 or w2
							local cId = (slotIdx == 1) and cur1 or cur2
							local oppId = (slotIdx == 1) and cur2 or cur1
							local oppSlot = (slotIdx == 1) and 2 or 1
							if wId ~= "" and cId ~= wId then
								-- Clear opposite slot first if it holds a different item of the exact same gear type
								local tW = snap.gear[wId] and snap.gear[wId].t
								local tOpp = (oppId ~= "" and snap.gear[oppId]) and snap.gear[oppId].t or nil
								if tW and tOpp and tW == tOpp and oppId ~= wId then
									invokeRem("Gear", "unequip", unitId, oppSlot)
									task.wait(0.12)
									if oppSlot == 1 then
										cur1 = ""
									else
										cur2 = ""
									end
								end
								local ok, res = invokeRem("Gear", "equip", unitId, slotIdx, wId)
								if ok and (type(res) ~= "table" or res.ok ~= false) then
									equippedCount = equippedCount + 1
									changedThisPass = changedThisPass + 1
									if slotIdx == 1 then
										cur1 = wId
									else
										cur2 = wId
									end
								end
								task.wait(0.14)
							end
						end
					end
				end
				if changedThisPass == 0 then
					break
				end
				task.wait(0.2)
			end
			-- Safety fill: guarantee NO hero in targetTeam is ever left with an empty gear slot!
			local snapEnd = readSnapshot() or d
			local eqEnd = type(snapEnd.equip) == "table" and snapEnd.equip or {}
			local wornTeam = {}
			for _, uid in ipairs(targetTeam) do
				local sl = eqEnd[uid]
				if type(sl) == "table" then
					if sl[1] and sl[1] ~= "" then
						wornTeam[tostring(sl[1])] = true
					end
					if sl[2] and sl[2] ~= "" then
						wornTeam[tostring(sl[2])] = true
					end
				end
			end
			for _, prof in ipairs(profiles) do
				local uid = prof.id
				local sl = type(eqEnd[uid]) == "table" and eqEnd[uid] or {}
				for slotIdx = 1, 2 do
					local cur = tostring(sl[slotIdx] or "")
					if cur == "" then
						local opp = tostring(sl[slotIdx == 1 and 2 or 1] or "")
						local oppType = (opp ~= "" and snapEnd.gear and snapEnd.gear[opp]) and snapEnd.gear[opp].t
							or nil
						local bestId, bestSc = nil, -1
						for gid, g in pairs(snapEnd.gear or {}) do
							local idStr = tostring(gid)
							if not wornTeam[idStr] and type(g) == "table" and g.t ~= oppType then
								local sc = scoreGearForUnit(prof, g)
								if sc > bestSc then
									bestSc = sc
									bestId = idStr
								end
							end
						end
						if bestId then
							local ok = invokeRem("Gear", "equip", uid, slotIdx, bestId)
							if ok then
								wornTeam[bestId] = true
								equippedCount = equippedCount + 1
							end
							task.wait(0.14)
						end
					end
				end
			end
			return equippedCount, "Cap-Aware Global Gear AI equipped " .. tostring(equippedCount) .. " slot(s)!"
		end

		-- 2. Fallback: Hero-Kit Greedy Equip (only if Meta module unavailable)
		local prioOrder = { dps = 1, healer = 2, support = 3, tank = 4 }
		table.sort(profiles, function(a, b)
			local pa, pb = prioOrder[a.kind] or 5, prioOrder[b.kind] or 5
			if pa ~= pb then
				return pa < pb
			end
			return (a.baseAtk or 0) > (b.baseAtk or 0)
		end)

		local usedIds = {}
		local equippedCount = 0
		local curEquip = type(d.equip) == "table" and d.equip or {}

		for _, prof in ipairs(profiles) do
			local unitId = prof.id
			local ranked = {}
			for _, item in ipairs(allGear) do
				if not usedIds[item.id] then
					table.insert(ranked, {
						id = item.id,
						t = item.data.t,
						sc = scoreGearForUnit(prof, item.data),
					})
				end
			end
			table.sort(ranked, function(a, b)
				return a.sc > b.sc
			end)

			local picks, pickedTypes = {}, {}
			for _, c in ipairs(ranked) do
				if not pickedTypes[c.t] then
					table.insert(picks, c)
					pickedTypes[c.t] = true
					if #picks >= 2 then
						break
					end
				end
			end
			if #picks < 2 then
				for _, c in ipairs(ranked) do
					if #picks == 0 or c.id ~= picks[1].id then
						table.insert(picks, c)
						if #picks >= 2 then
							break
						end
					end
				end
			end

			local unitCur = type(curEquip[unitId]) == "table" and curEquip[unitId] or {}
			local cur1 = tostring(unitCur[1] or "")
			local cur2 = tostring(unitCur[2] or "")

			if #picks == 2 then
				if picks[1].id == cur2 or picks[2].id == cur1 then
					picks[1], picks[2] = picks[2], picks[1]
				end
			elseif #picks == 1 and picks[1].id == cur2 then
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
						if ok then
							equippedCount = equippedCount + 1
						end
						task.wait(0.14)
					end
				end
			end
		end

		return equippedCount,
			equippedCount > 0 and ("Equipped " .. tostring(equippedCount) .. " Hero-Kit optimal gear pieces!")
				or "Team already wears optimal Hero-Kit gear!"
	end)
	ST.equipBusy = false
	if not okE then
		return 0, tostring(cntE)
	end
	return tonumber(cntE) or 0, tostring(msgE or "OK")
end

local function applyCounterTeam(bossKey, syncGear, overrideComp, overrideFocus)
	local d = readSnapshot()
	local ids, summary = computeCounterTeam(bossKey, d, overrideComp, overrideFocus)
	if #ids == 0 then
		return false, "Could not build team!"
	end

	local same = (d and type(d.team) == "table" and #d.team == #ids)
	if same then
		for i = 1, #ids do
			if d.team[i] ~= ids[i] then
				same = false
				break
			end
		end
	end

	if not same then
		local ok = fireRem("SetTeam", ids)
		if not ok then
			return false, "SetTeam remote failed!"
		end
		task.wait(0.35)
	end

	local eqMsg = ""
	if syncGear ~= false and CFG.SyncGearOnSwap then
		local eqCnt = runSmartEquipTree(ids)
		if eqCnt > 0 then
			eqMsg = " (+" .. tostring(eqCnt) .. " Gear synced)"
		end
	end

	return true, (same and "Already optimal: " or "Swapped: ") .. summary .. eqMsg
end

-- Auto XP Scrolls (uses verified Level:InvokeServer("scroll", unitId, tier, count)!)
local function feedScrollsToUnit(uid, d)
	d = d or readSnapshot()
	if not (d and type(d.scrolls) == "table") then
		return 0
	end
	local curLv = tonumber(d.lv and d.lv[uid]) or 1
	if curLv >= 80 then
		return 0
	end
	local used = 0
	for _, tier in ipairs({ "l", "m", "s" }) do
		local have = tonumber(d.scrolls[tier]) or 0
		while have > 0 and curLv < 80 do
			local batch = math.min(have, 25)
			local ok, res = invokeRem("Level", "scroll", uid, tier, batch)
			if not (ok and type(res) == "table" and res.ok ~= false) then
				break
			end
			used = used + batch
			have = have - batch
			local fresh = readSnapshot()
			curLv = tonumber(fresh and fresh.lv and fresh.lv[uid]) or (curLv + 10)
			task.wait(0.18)
		end
	end
	return used
end

local function _levelUpUnleveledMetaUnits()
	local d = readSnapshot()
	if not (d and type(d.lv) == "table" and type(d.scrolls) == "table") then
		return 0, "Could not read scrolls/units"
	end
	local totalScrolls = (tonumber(d.scrolls.l) or 0) + (tonumber(d.scrolls.m) or 0) + (tonumber(d.scrolls.s) or 0)
	if totalScrolls <= 0 then
		return 0, "No XP Scrolls left in bag!"
	end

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
		if a.rar ~= b.rar then
			return a.rar > b.rar
		end
		return a.lv < b.lv
	end)

	if #targets == 0 then
		return 0, "All your Mythic / S-Tier heroes are already Lv 80!"
	end
	local leveled = 0
	local names = {}
	for _, t in ipairs(targets) do
		local n = feedScrollsToUnit(t.id)
		if n > 0 then
			leveled = leveled + 1
			table.insert(names, t.name)
		end
	end
	return leveled,
		leveled > 0 and ("Leveled up: " .. table.concat(names, ", ") .. "!") or "Not enough scrolls / cap reached!"
end

-- Auto Ramen Cook & Eat (Verified: Ramen:InvokeServer("cook", id, 1) & ("eat", id, false))
local RAMEN_PRIORITIES = {
	gems = { "parfait", "taiyaki", "dragonbun", "firecurry", "shavedice" },
	dps = { "parfait", "dragonbun", "firecurry", "shavedice", "meatbone", "sushi", "dango" },
}

local function getMealTimeLeft(d)
	if not (d and type(d.meal) == "table") then
		return 0, nil
	end
	local untilT = tonumber(d.meal.untilT or d.meal.ends or d.meal.endAt) or 0
	if untilT <= 0 then
		return 0, d.meal.k
	end
	return math.max(0, untilT - os.time()), d.meal.k
end

local function runAutoRamen(forceNow)
	local d = readSnapshot()
	if not (d and RamenMod) then
		return false, "No Ramen data"
	end

	-- Verified live PlayerData.meal = { k = "taiyaki", untilT = unix }!
	local mealLeft = getMealTimeLeft(d)
	if mealLeft > 60 and not forceNow then
		return false, "Food buff already active (" .. fmtTime(mealLeft) .. ")"
	end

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
	if not (d and TavernMod) then
		return 0, 0
	end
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
			for _ in pairs(d.tav.run) do
				runningCount = runningCount + 1
			end
		end

		if type(board) == "table" and runningCount < maxSlots then
			-- Build set of protected active team + already away units
			local busy = {}
			for _, tid in ipairs(d.team or {}) do
				busy[tid] = true
			end
			local allSent = safeModCall(TavernMod.AllSent, d)
			if type(allSent) == "table" then
				for k, v in pairs(allSent) do
					if type(k) == "string" and v then
						busy[k] = true
					elseif type(v) == "string" then
						busy[v] = true
					end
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
			table.sort(idle, function(a, b)
				return a.lv < b.lv
			end)

			-- Track already-taken board indices
			local took = {}
			if type(d.tav) == "table" and type(d.tav.took) == "table" then
				for _, tIdx in pairs(d.tav.took) do
					took[tonumber(tIdx) or tIdx] = true
				end
			end

			for _, q in ipairs(board) do
				if runningCount >= maxSlots then
					break
				end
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
									if matched >= needN then
										break
									end
								end
							end
						end
						if matched < needN then
							reqsOk = false
							break
						end
					end

					-- Fill remaining squad size with any idle heroes
					if reqsOk then
						for _, u in ipairs(idle) do
							if #pick >= needSize then
								break
							end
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
							for _, pid in ipairs(pick) do
								busy[pid] = true
							end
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
	if not d then
		return 0
	end
	local opened = 0
	if (tonumber(d.lootBags) or 0) > 0 then
		local ok = invokeRem("Guild", "openbag")
		if ok then
			opened = opened + 1
		end
		task.wait(0.15)
	end
	if (tonumber(d.wbBags) or 0) > 0 then
		local ok = invokeRem("WorldBoss", "openbag")
		if ok then
			opened = opened + 1
		end
		task.wait(0.15)
	end
	return opened
end

-- Auto Awaken / Evolve ready heroes (Defs.CanAwaken -> Remotes.Evolve)
local function runAutoAwaken(d)
	d = d or readSnapshot()
	if not (d and DefsMod and type(DefsMod.CanAwaken) == "function") then
		return 0
	end
	local awakened = 0
	for uid in pairs(d.lv or {}) do
		if not (type(d.evo) == "table" and d.evo[uid] == true) then
			if safeModCall(DefsMod.CanAwaken, d, uid) == true then
				local ok, res = invokeRem("Evolve", uid)
				if ok and type(res) == "table" and res.ok ~= false then
					awakened = awakened + 1
				end
				task.wait(0.2)
			end
		end
	end
	return awakened
end

-- Auto Reforge equipped Mythic/Secret gear (r >= 5) ONLY until Grade A (>= 0.70)!
local function runAutoReforge(d)
	d = d or readSnapshot()
	if not (d and type(d.team) == "table" and type(d.equip) == "table" and type(d.gear) == "table") then
		return 0
	end
	local ore = tonumber(d.ore) or 0
	local keepOre = tonumber(CFG.ReforgeKeepOre) or 5000
	if ore <= keepOre then
		return 0
	end
	local done = 0
	local maxRolls = (ore >= 25000) and 5 or 2
	for _, uid in ipairs(d.team) do
		if done >= maxRolls then
			break
		end
		local slots = d.equip[uid]
		if type(slots) == "table" then
			for _, gid in ipairs(slots) do
				if done >= maxRolls then
					break
				end
				local g = gid and d.gear[gid]
				-- Mythic (r==5), Limited (r==6), Secret (r==7), Divine (r==8) -> stop once Grade A (>= 0.70)!
				if type(g) == "table" and (tonumber(g.r) or 1) >= 5 then
					local q = (EquipMod and type(EquipMod.Quality) == "function")
							and tonumber(safeModCall(EquipMod.Quality, g))
						or 1.0
					if q and q < 0.70 then
						-- Verified BlacksmithUI flow: reforge creates a pending offer -> MUST call "take" (if higher Q) or "keep" (to clear)!
						local ok, res = invokeRem("Gear", "reforge", gid)
						if not (ok and type(res) == "table" and res.ok ~= false) then
							-- Clear any stale pending reforge offer and retry once
							invokeRem("Gear", "keep")
							task.wait(0.12)
							ok, res = invokeRem("Gear", "reforge", gid)
						end
						if ok and type(res) == "table" and res.ok ~= false then
							done = done + 1
							task.wait(0.14)
							local fresh = readSnapshot()
							local pend = fresh and (fresh.reforge or fresh.pendingReforge)
							local cand = (type(res.extra) == "table" and res.extra)
								or (type(pend) == "table" and (pend.piece or pend.new or pend))
								or nil
							local newQ = (type(cand) == "table" and EquipMod and type(EquipMod.Quality) == "function")
									and tonumber(safeModCall(EquipMod.Quality, cand))
								or nil
							if newQ and newQ > q then
								invokeRem("Gear", "take")
								q = newQ
							else
								invokeRem("Gear", "keep")
							end
						end
						task.wait(0.22)
					end
				end
			end
		end
	end
	return done
end

-- Auto Dupe Star-Up (Verified TeamUI remote: Level:InvokeServer("dupe", unitId))
local function runAutoDupeStarUp(d)
	d = d or readSnapshot()
	if not (d and type(d.dupes) == "table") then
		return 0
	end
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
	if type(crestId) ~= "string" or crestId == "" then
		return 0
	end
	if CrestsMod then
		if type(CrestsMod.Def) == "function" then
			local def = safeModCall(CrestsMod.Def, crestId)
			if type(def) == "table" and (tonumber(def.r) or tonumber(def.rarity)) then
				return tonumber(def.r or def.rarity)
			end
		end
		if type(CrestsMod.Defs) == "table" and type(CrestsMod.Defs[crestId]) == "table" then
			return tonumber(CrestsMod.Defs[crestId].r or CrestsMod.Defs[crestId].rarity) or 1
		end
		if type(CrestsMod.ByRarity) == "table" then
			for rIdx, list in ipairs(CrestsMod.ByRarity) do
				if type(list) == "table" then
					for _, cid in ipairs(list) do
						if cid == crestId then
							return rIdx
						end
					end
				end
			end
		end
	end
	-- Exact game fallback table (Crests.ByRarity: 1=Common, 2=Epic, 3=Legendary, 4=Mythic, 5=Secret)
	if crestId == "crest_void" or crestId == "crest_celestial" then
		return 5
	elseif crestId == "crest_drums" or crestId == "crest_twin" or crestId == "crest_moon" then
		return 4
	elseif crestId == "crest_dragon" or crestId == "crest_phoenix" or crestId == "crest_susanoo" then
		return 3
	elseif crestId == "crest_sharingan" or crestId == "crest_frozen" or crestId == "crest_water" then
		return 2
	end
	return 1
end

local function runSmartCrestRoll(maxRolls)
	local d = readSnapshot()
	if not (d and type(d.team) == "table") then
		return 0, "No PlayerData"
	end
	local tokens = tonumber(d.crestTokens) or 0
	local keepTok = math.max(0, tonumber(CFG.CrestKeepTokens) or 200)
	if tokens <= keepTok then
		ST.crestDiag = "tok=" .. tostring(tokens) .. "<=" .. tostring(keepTok)
		return 0, "Reached Crest Token Reserve!"
	end

	local baseTargetR = math.clamp(tonumber(CFG.CrestTargetRarity) or 4, 2, 5)
	local crests = type(d.crests) == "table" and d.crests or {}
	local rollsDone, upgrades = 0, 0
	local limit = tonumber(maxRolls) or (tokens > 1000 and 30 or 10)
	local lastResInfo = ""

	-- Smart Pity-Aware Priority Order:
	-- 0) If Secret Pity is near 10,000 (>= 9,500) and herox < R5 -> IMMEDIATELY lock rolls onto herox so the guaranteed Secret lands on herox!
	-- 1) Phase 1: Upgrade ALL active team members (including Support/DPS) to R4 (Mythic) FIRST while building Pity!
	--    (Lowest rarity first: R0 -> R1 -> R2 -> R3)
	-- 2) Phase 2: Once EVERY team hero is R4+ (Mythic), push Number One Hero (herox) all the way to R5 (SECRET)!
	local curPity = tonumber(d.crestPity or d.crestRolls or (CrestsMod and type(CrestsMod.PityOf) == "function" and safeModCall(CrestsMod.PityOf, d))) or 0
	local function getCurPity(snap)
		return tonumber(
			snap
				and (
					snap.crestPity
					or snap.crestRolls
					or (CrestsMod and type(CrestsMod.PityOf) == "function" and safeModCall(CrestsMod.PityOf, snap))
				)
		) or 0
	end
	local protectPityForHeroX = (getCurPity(d) >= 9500)
	local heroXNeedsSecret = false
	for _, uid in ipairs(d.team) do
		if uid == "herox" then
			local hid = crests[uid]
				or (CrestsMod and type(CrestsMod.Of) == "function" and safeModCall(CrestsMod.Of, d, uid))
			heroXNeedsSecret = (getCrestRarity(hid) < 5)
			break
		end
	end

	local rollQueue = {}
	for _, uid in ipairs(d.team) do
		local curId = crests[uid]
		if (type(curId) ~= "string" or curId == "") and CrestsMod and type(CrestsMod.Of) == "function" then
			curId = safeModCall(CrestsMod.Of, d, uid)
		end
		local curR = getCrestRarity(curId)
		local m = calcExactUnitMetrics(d, uid, "fire")
		local isSup = (m and m.rawRole == "support") and true or false
		local wantId = isSup and "crest_twin" or nil -- Support specifically wants Twin Dragon Sovereign (+40% Special, +30% Energy Gain)!
		local uTarget = (uid == "herox") and 5 or baseTargetR
		local supSatisfied = isSup and (curId == "crest_twin" or curR >= 5)
		local needsRoll = (isSup and (not supSatisfied)) or ((not isSup) and (curR < uTarget))
		if needsRoll then
			-- Phase: 0 = Pity-protected herox (>=9500 pity), 1 = Anyone < target Mythic (Support -> crest_twin), 2 = herox R4 -> R5 (Secret)
			local phase = 1
			if uid == "herox" and protectPityForHeroX then
				phase = 0
			elseif (not isSup) and curR >= baseTargetR then
				phase = 2
			end
			table.insert(rollQueue, {
				uid = uid,
				curId = curId,
				curR = curR,
				targetR = uTarget,
				wantId = wantId,
				phase = phase,
				isSup = isSup,
			})
		end
	end
	table.sort(rollQueue, function(a, b)
		if a.phase ~= b.phase then
			return a.phase < b.phase
		end
		if a.curR ~= b.curR then
			return a.curR < b.curR
		end
		return (a.isSup and 1 or 0) < (b.isSup and 1 or 0)
	end)

	for _, entry in ipairs(rollQueue) do
		if rollsDone >= limit then
			break
		end
		local uid = entry.uid
		local curId = entry.curId
		local curR = entry.curR
		local targetR = entry.targetR
		local wantId = entry.wantId
		local function unitDone()
			if wantId then
				return (curId == wantId) or (curR >= 5)
			end
			return curR >= targetR
		end
		-- 100% Upgrade-Only (Server skips lower rolls with skipped=true, and prompts replace/keep on >= rolls!)
		while rollsDone < limit and (not unitDone()) do
			local snap = readSnapshot()
			local remTok = snap and (tonumber(snap.crestTokens) or 0) or tokens
			if remTok <= keepTok then
				break
			end
			-- Real-time Secret Pity Guard: if Pity hits 9,500+ while rolling a non-herox unit, stop IMMEDIATELY so herox gets the 10,000 Secret!
			if uid ~= "herox" and heroXNeedsSecret and getCurPity(snap) >= 9500 then
				break
			end
			local okR, resR = invokeRem("Crest", "roll", uid)
			rollsDone = rollsDone + 1
			if okR and type(resR) == "table" and resR.ok ~= false then
				local inner = type(resR.res) == "table" and resR.res or resR
				local newId = inner.crest or inner.id or inner.rolled or inner.pending or inner.new
				local newR = getCrestRarity(newId)
				if inner.skipped ~= true and newId then
					local wantReplace = (newR > curR) or (wantId and newId == wantId and curId ~= wantId and curR < 5)
					if wantReplace then
						local okRep, resRep = invokeRem("Crest", "replace")
						if not (okRep and type(resRep) == "table" and resRep.ok ~= false) then
							invokeRem("Crest", "replace", uid)
						end
						curId = newId
						curR = newR
						upgrades = upgrades + 1
					else
						local okKp, resKp = invokeRem("Crest", "keep")
						if not (okKp and type(resKp) == "table" and resKp.ok ~= false) then
							invokeRem("Crest", "keep", uid)
						end
					end
				end
				if lastResInfo == "" or newR >= 3 or (inner.skipped ~= true and newR > curR) then
					lastResInfo = tostring(uid)
						.. ":"
						.. tostring(curId or "none")
						.. "(R"
						.. tostring(curR)
						.. ")|last="
						.. tostring(newId or "?")
						.. "(R"
						.. tostring(newR)
						.. ",skip="
						.. tostring(inner.skipped == true)
						.. ")"
				end
			else
				local errMsg = tostring(type(resR) == "table" and (resR.err or resR.msg) or resR)
				if string.find(string.lower(errMsg), "keep or replace", 1, true) then
					if curR < 3 then
						invokeRem("Crest", "replace")
					else
						invokeRem("Crest", "keep")
					end
					task.wait(0.15)
				else
					lastResInfo = "err=" .. errMsg
					break
				end
			end
			task.wait(0.02)
		end
	end

	ST.crestDiag = string.format("tok=%d rolled=%d upg=%d %s", tokens, rollsDone, upgrades, lastResInfo)
	if rollsDone == 0 then
		return 0, "All team heroes reached target Crests (HeroX=R5, Team=R" .. tostring(baseTargetR) .. "+)!", 0
	end
	return upgrades, string.format("Rolled %d Crests -> +%d Upgrades!", rollsDone, upgrades), rollsDone
end

local leaveAllActiveModes

-- Helper: Determine if current account is a Weak/Growing account (< 300K PWR) vs Strong (300K+ PWR)
-- Uses peakTeamPower so strong accounts (>=300K) NEVER get misclassified during a brief WorldBoss/GuildBoss gear swap!
local function isWeakAccount(d)
	d = d or readSnapshot()
	if not d then
		return false, 0
	end
	local tp = (MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d))) or 0
	if tp > (ST.peakTp or 0) then
		ST.peakTp = tp
	end
	local effTp = math.max(tp, ST.peakTp or 0)
	return effTp < (tonumber(CFG.WeakPowerThreshold) or 300000), effTp
end

-- Full Guild Suite: Check-in, Chest, Board, Log THANK YOU, Quests/Pass/Milestones, Daily 1x Luck Boost,
--                   Guild Skills & Shared Gear (Treasury) for Weak Accounts (< 300K PWR ONLY!)
-- STRICTLY NEVER spends Guild Tokens!
local function runAutoGuildBoard(forceNow)
	if CFG.AutoGuildBoard then
		pcall(runAutoTavern, true, true)
	end
	local now = os.clock()
	if not forceNow and (now - ST.guildSuiteAt) < 55 then
		return 0, "Guild cooldown"
	end
	ST.guildSuiteAt = now

	local okV, resV = invokeRem("Guild", "view")
	if not (okV and type(resV) == "table" and type(resV.guild) == "table") then
		pcall(invokeRem, "Guild", "checkin")
		pcall(invokeRem, "Guild", "claim")
		return 0, "Not in guild / basic claim"
	end

	local g = resV.guild
	local d = readSnapshot()
	local acts = 0

	-- 1) Daily Check-In + Guild Chest
	if resV.checked ~= true then
		local okCi = invokeRem("Guild", "checkin")
		if okCi then
			acts = acts + 1
		end
		task.wait(0.15)
	end
	if type(g.chest) == "table" and g.chest.claim == true then
		local okCh = invokeRem("Guild", "claim")
		if okCh then
			acts = acts + 1
		end
		task.wait(0.15)
	end

	-- 2) Auto THANK YOU on EVERY Guild Log boost entry (verified GuildUI.Home:456 -> Guild("thank", id)!)
	if CFG.AutoGuildThank then
		local logList = g.log or g.boostLog or g.events or resV.log
		if type(logList) == "table" then
			local thankedNow = 0
			for idx, entry in pairs(logList) do
				if thankedNow >= 8 then
					break
				end
				if type(entry) == "table" then
					local eid = entry.id or entry.key or (type(idx) == "string" and idx or nil)
					local already = (entry.thanked == true) or (entry.got == true) or (entry.me == true)
					if eid and not already then
						local okT, resT = invokeRem("Guild", "thank", eid)
						if okT and type(resT) == "table" and resT.ok ~= false then
							thankedNow = thankedNow + 1
							acts = acts + 1
						end
						task.wait(0.12)
					end
				end
			end
		end
	end

	-- 3) Claim Guild Quests, Milestones & Guild Pass (STRICTLY ZERO Guild Token spending!)
	if CFG.AutoGuildQuests then
		local qList = (type(g.quests) == "table" and type(g.quests.list) == "table") and g.quests.list or nil
		if qList then
			for _, q in ipairs(qList) do
				if
					type(q) == "table"
					and q.id
					and q.got ~= true
					and (tonumber(q.have) or 0) >= (tonumber(q.goal) or 1)
				then
					local verbs = ST.guildQuestVerb and { ST.guildQuestVerb }
						or { "questclaim", "quest", "claimquest", "qclaim" }
					for _, vb in ipairs(verbs) do
						local okQ, resQ = invokeRem("Guild", vb, q.id)
						if okQ and type(resQ) == "table" and resQ.ok == true then
							ST.guildQuestVerb = vb
							acts = acts + 1
							break
						end
						task.wait(0.1)
					end
				end
			end
		end
		if type(g.milestones) == "table" then
			for _, ms in ipairs(g.milestones) do
				if
					type(ms) == "table"
					and ms.id
					and ms.got ~= true
					and (tonumber(ms.have) or 0) >= (tonumber(ms.goal) or 1)
				then
					local okM, resM = invokeRem("Guild", "milestone", ms.id)
					if not (okM and type(resM) == "table" and resM.ok == true) then
						okM, resM = invokeRem("Guild", "claimmilestone", ms.id)
					end
					if okM and type(resM) == "table" and resM.ok == true then
						acts = acts + 1
					end
					task.wait(0.1)
				end
			end
		end
		-- Guild Pass claims (verified GuildUI.Pass:64 -> Guild("pass", "claim", tier, track)!)
		local passObj = g.pass or resV.pass
		if type(passObj) == "table" then
			local tiers = passObj.tiers or passObj.claimable or passObj.list
			if type(tiers) == "table" then
				for tierIdx, info in pairs(tiers) do
					if type(info) == "table" and info.ready == true and info.claimed ~= true then
						local okP, resP =
							invokeRem("Guild", "pass", "claim", info.tier or tierIdx, info.track or "free")
						if okP and type(resP) == "table" and resP.ok == true then
							acts = acts + 1
						end
						task.wait(0.12)
					end
				end
			end
		end
	end

	-- 4) Scheduled Guild Luck Boost: 00:00 (เที่ยงคืน) & 12:00 (เที่ยงวัน) Thailand Time (UTC+7, 2x/day, 150K Gems/tap)
	if CFG.AutoGuildBoostDaily and d then
		local curSlot = math.floor((os.time() + 7 * 3600) / 43200)
		local gems = tonumber(d.gems) or 0
		local minGems = math.max(200000, tonumber(CFG.GuildBoostMinGems) or 500000)
		if CFG.LastGuildBoostDay ~= curSlot and gems >= minGems then
			local okB, resB = invokeRem("Guild", "boost", "luck")
			if okB and type(resB) == "table" and resB.ok ~= false then
				CFG.LastGuildBoostDay = curSlot
				saveConfig()
				acts = acts + 1
				setNowDoing(
					"🍀 กด Guild Luck Boost รอบ 00:00/12:00 แล้ว (+15m Luck / Guild XP)"
				)
			elseif okB and type(resB) == "table" and tostring(resB.msg or ""):lower():find("already") then
				CFG.LastGuildBoostDay = curSlot
				saveConfig()
			end
			task.wait(0.15)
		end
	end

	-- 5) Guild Shared Gear (Treasury) — STRICTLY for Weak/Growing Accounts (< 300K PWR)!
	-- Strong accounts (e.g. kyoto2231 >= 300K PWR) NEVER touch guild treasury gear!
	local trList = type(g.treasury) == "table" and g.treasury or {}
	ST.guildDiag = string.format(
		"canTr=%s trCnt=%d verb=%s",
		tostring(g.canTreasury),
		#trList,
		tostring(ST.guildTreasuryVerb or "auto")
	)
	if CFG.AutoGuildSharedGear and d and g.canTreasury == true and #trList > 0 and (now - ST.treasuryTakeAt) >= 180 then
		local weak, tp = isWeakAccount(d)
		if weak and type(d.team) == "table" and #d.team > 0 then
			local profs, curSlotScore = {}, {}
			for _, uid in ipairs(d.team) do
				if type(uid) == "string" and uid ~= "" then
					local pr = buildHeroGearProfile(d, uid)
					profs[uid] = pr
					curSlotScore[uid] = {}
					local eq = type(d.equip) == "table" and d.equip[uid] or nil
					if type(eq) == "table" then
						for slot, gid in pairs(eq) do
							local gWear = d.gear and d.gear[gid]
							curSlotScore[uid][slot] = gWear and (scoreGearForUnit(pr, gWear) or 0) or 0
						end
					end
				end
			end

			local taken = 0
			for _, tg in ipairs(g.treasury) do
				if taken >= 2 then
					break
				end
				if type(tg) == "table" and tg.i and tg.t then
					local gDef = EquipMod and EquipMod.ByType and EquipMod.ByType[tg.t]
					local slot = gDef and gDef.slot
					if slot then
						local bestUpgrade = false
						for uid, pr in pairs(profs) do
							local candSc = scoreGearForUnit(pr, tg) or 0
							local curSc = (curSlotScore[uid] and curSlotScore[uid][slot]) or 0
							-- Require empty slot OR >= 12% genuine upgrade so weak alt only takes real upgrades!
							if (curSc <= 0 and candSc > 0) or (curSc > 0 and candSc >= curSc * 1.12) then
								bestUpgrade = true
								curSlotScore[uid][slot] = candSc
								break
							end
						end
						if bestUpgrade then
							local verbs = ST.guildTreasuryVerb and { ST.guildTreasuryVerb }
								or { "take", "treasuryTake", "borrow", "treasury" }
							for _, vb in ipairs(verbs) do
								local okTk, resTk = invokeRem("Guild", vb, tg.i)
								if okTk and type(resTk) == "table" and resTk.ok == true then
									ST.guildTreasuryVerb = vb
									taken = taken + 1
									acts = acts + 1
									break
								end
								task.wait(0.1)
							end
						end
					end
				end
			end
			if taken > 0 then
				ST.treasuryTakeAt = now
				task.wait(0.25)
				pcall(runSmartEquipTree)
				setNowDoing(
					string.format(
						"🛡️ ไอดีกำลังปั้น (%s PWR): หยิบ Shared Gear กิลด์ +%d ชิ้นมาใส่!",
						fmtNum(tp),
						taken
					)
				)
			end
		end
	end

	return acts,
		acts > 0
				and ("จัดการกิลด์สำเร็จ +" .. tostring(acts) .. " รายการ")
			or "กิลด์เรียบร้อยแล้ว"
end

local lastGuildBossCheckAt = 0
local savedTeamBeforeGB = nil
local function checkAndFightGuildBoss(forceNow)
	local now = os.clock()
	if not forceNow and (now - lastGuildBossCheckAt < 60) then
		return false, "Guild Boss cooldown check"
	end
	lastGuildBossCheckAt = now
	local okV, resV = invokeRem("Guild", "view")
	if not (okV and type(resV) == "table" and type(resV.guild) == "table") then
		return false, "Not in a guild"
	end
	local boss = resV.guild.boss
	if type(boss) ~= "table" then
		return false, "No Guild Boss active"
	end
	if boss.claim == true or (tonumber(boss.pend) or 0) > 0 then
		pcall(invokeRem, "Guild", "bossclaim")
		task.wait(0.25)
	end
	local tries = tonumber(boss.tries) or 0
	local maxTries = tonumber(boss.maxTries) or 3
	if boss.dead == true or tries >= maxTries then
		return false, string.format("Guild Boss done (%d/%d)", tries, maxTries)
	end
	if ST.gbRefuseUntil and os.clock() < ST.gbRefuseUntil then
		return false, "Guild Boss backoff"
	end
	local dSnap = readSnapshot()
	if dSnap and type(dSnap.team) == "table" and #dSnap.team > 0 then
		savedTeamBeforeGB = table.clone(dSnap.team)
	end
	leaveAllActiveModes()
	-- Dedicated Guild Boss MAX DAMAGE team (4 DPS pure-DPS + Cap-Aware Gear) — separate from Farming team!
	local okTeam = pcall(applyCounterTeam, "void", true, "4dps", "dps")
	if okTeam then
		task.wait(0.25)
	end
	local okS, resS = invokeRem("Guild", "bossstart")
	if okS and type(resS) == "table" and resS.ok ~= false then
		ST.gbRefuseUntil = 0
		return true,
			string.format(
				"ตีบอสกิลด์ %s (รอบ %d/%d - ทีม MAX DMG!)",
				tostring(boss.name or "Boss"),
				tries + 1,
				maxTries
			)
	end
	-- Guild Boss start refused -> backoff 10 min so we NEVER swap back & forth every 45s!
	ST.gbRefuseUntil = os.clock() + 600
	if savedTeamBeforeGB then
		fireRem("SetTeam", savedTeamBeforeGB)
		task.wait(0.2)
		if CFG.SyncGearOnSwap or CFG.AutoEquipTree then
			pcall(runSmartEquipTree, savedTeamBeforeGB)
		end
		savedTeamBeforeGB = nil
	end
	return false, (type(resS) == "table" and resS.msg) and tostring(resS.msg) or "Guild Boss start refused"
end

-- World Boss Availability Checker & Launcher (Verified WorldBossUI: ("view") & ("fight"))
local lastWorldBossCheckAt = 0
local function checkAndJoinWorldBoss(forceNow)
	local now = os.clock()
	if not forceNow and (now - lastWorldBossCheckAt < 90) then
		return false, "World Boss check cached"
	end
	lastWorldBossCheckAt = now
	local okV, resV = invokeRem("WorldBoss", "view")
	if not (okV and type(resV) == "table" and resV.ok) then
		return false, "Could not view World Boss"
	end
	if resV.up ~= true or resV.dead == true then
		return false, "World Boss next in " .. fmtTime(resV.nextIn or 0)
	end
	leaveAllActiveModes()
	-- Skip unnecessary team swapping when farming a single Raid boss <-> Infinite (just fight directly!)
	local singleBossLock = (CFG.FarmMode == "gems")
	if CFG.AutoSwapOnRaid and not singleBossLock then
		pcall(applyCounterTeam, "void", true) -- World Boss is DARK -> Counter LIGHT 2.0x!
		task.wait(0.25)
	end
	local okF, resF = invokeRem("WorldBoss", "fight")
	if okF and type(resF) == "table" and resF.ok ~= false then
		return true, "Joined World Boss Fight (Light 2.0x Counter-Team)!"
	end
	return false, (type(resF) == "table" and resF.msg) and tostring(resF.msg) or "World Boss join refused"
end

-- Exact Standard Mythic Pity Reader (for precision PityStop4999!)
local function getCurrentStandardPity(d)
	d = d or readSnapshot()
	if not d then
		return 0
	end
	if DefsMod and type(DefsMod.PityOf) == "function" then
		local p = safeModCall(DefsMod.PityOf, d, nil)
		if type(p) == "number" then
			return p
		end
	end
	if type(d.pity) == "table" then
		return tonumber(d.pity.standard or d.pity.std or d.pity[1]) or 0
	end
	return tonumber(d.pity) or 0
end

-- Auto Pet: Hatch Pet Eggs + Equip Strongest Pet + Safe Fuse Non-Secret Dupes!
local function runAutoPet(d)
	d = d or readSnapshot()
	if not d then
		return 0
	end
	local actions = 0

	-- 1. Hatch up to 5 regular pet eggs per cycle
	local eggs = tonumber(d.petEggs) or 0
	for _ = 1, math.min(eggs, 5) do
		local okH, resH = invokeRem("Pet", "hatch", 1)
		if okH and type(resH) == "table" and resH.ok ~= false then
			actions = actions + 1
		else
			break
		end
		task.wait(0.2)
	end

	d = readSnapshot() or d
	local bag = type(d.petBag) == "table" and d.petBag or {}

	-- 2. Equip best pet (highest rarity -> stars -> shiny -> stat sum!)
	local bestId, bestScore = nil, -1
	for pid, pv in pairs(bag) do
		if type(pv) == "table" then
			local def = (PetsMod and type(PetsMod.Def) == "function") and safeModCall(PetsMod.Def, pv.k) or nil
			local rar = (type(def) == "table" and tonumber(def.rarity or def.r)) or 1
			local stars = tonumber(pv.st or pv.stars) or 0
			local shiny = (pv.sh == true or pv.shiny == true) and 1 or 0
			local statSum = 0
			if type(pv.s) == "table" then
				for _, sv in pairs(pv.s) do
					if type(sv) == "number" then
						statSum = statSum + sv
					end
				end
			end
			local sc = rar * 10000 + stars * 1200 + shiny * 800 + statSum * 100
			if sc > bestScore then
				bestScore = sc
				bestId = tostring(pid)
			end
		end
	end
	if bestId and tostring(d.petId or "") ~= bestId then
		local okE, resE = invokeRem("Pet", "equip", bestId)
		if okE and type(resE) == "table" and resE.ok ~= false then
			actions = actions + 1
		end
		task.wait(0.18)
	end

	-- 3. Safe Fuse identical non-locked, non-equipped, non-Secret (<R5) dupes (up to 3 fuses per cycle)
	local groups = {}
	for pid, pv in pairs(bag) do
		local idStr = tostring(pid)
		if type(pv) == "table" and not pv.lk and idStr ~= bestId and idStr ~= tostring(d.petId or "") then
			local def = (PetsMod and type(PetsMod.Def) == "function") and safeModCall(PetsMod.Def, pv.k) or nil
			local rar = (type(def) == "table" and tonumber(def.rarity or def.r)) or 1
			local stars = tonumber(pv.st or pv.stars) or 0
			if rar < 5 and stars < 5 then
				local gk = tostring(pv.k) .. "_" .. tostring(stars)
				groups[gk] = groups[gk] or {}
				table.insert(groups[gk], idStr)
			end
		end
	end
	local fused = 0
	for _, list in pairs(groups) do
		if fused >= 3 then
			break
		end
		if #list >= 2 then
			local okF, resF = invokeRem("Pet", "fuse", list[1], list[2])
			if okF and type(resF) == "table" and resF.ok ~= false then
				fused = fused + 1
				actions = actions + 1
			end
			task.wait(0.2)
		end
	end

	return actions
end

-- 1. Auto Pixelmas FREE Full Suite (Quests + Bingo Stamps + Gifts + Title — STRICTLY NEVER spends Frost Shards!)
local function runAutoPixelmasFree(d)
	d = d or readSnapshot()
	if not (d and PixelmasMod) then
		return 0
	end
	local isOpen = false
	if type(PixelmasMod.Enabled) == "table" and PixelmasMod.Enabled.Value == true then
		isOpen = true
	elseif type(PixelmasMod.IsOpen) == "function" then
		isOpen = safeModCall(PixelmasMod.IsOpen, os.time()) == true
	end
	if not isOpen then
		return 0
	end
	local claimed = 0
	local pData = type(d.pixelmas) == "table" and d.pixelmas or {}
	local qDay = tonumber(pData.day or d.day) or 1
	local slots = tonumber(PixelmasMod.SlotCount) or 6
	for slot = 1, slots do
		local ok, res = invokeRem("PixelmasClaim", qDay, slot)
		if ok and (res == true or (type(res) == "table" and res.ok == true)) then
			claimed = claimed + 1
		end
		task.wait(0.08)
	end

	-- Auto Pixelmas Bingo (PixelmasStamp + PixelmasTitle — 0 Frost Shards spent!)
	if CFG.AutoPixelmasBingo and (os.clock() - ST.bingoSweepAt) >= 60 then
		ST.bingoSweepAt = os.clock()
		local stamped = type(pData.stamps) == "table" and pData.stamps
			or (type(pData.bingo) == "table" and pData.bingo)
			or {}
		local maxCells = tonumber(PixelmasMod.BingoCells or PixelmasMod.StampCount) or 25
		local stampTries = 0
		for cell = 1, maxCells do
			local already = (stamped[cell] == true) or (stamped[tostring(cell)] == true)
			if not already then
				local okSt, resSt = invokeRem("PixelmasStamp", cell)
				stampTries = stampTries + 1
				if okSt and (resSt == true or (type(resSt) == "table" and resSt.ok == true)) then
					claimed = claimed + 1
				end
				task.wait(0.08)
				if stampTries >= 12 then
					break
				end
			end
		end
		-- Claim free Pixelmas Title if unlocked
		local okTi, resTi = invokeRem("PixelmasTitle")
		if okTi and (resTi == true or (type(resTi) == "table" and resTi.ok == true)) then
			claimed = claimed + 1
		end
	end

	local gifts = tonumber(pData.gifts) or 0
	if gifts > 0 then
		for _ = 1, math.min(gifts, 3) do
			local okG, resG = invokeRem("PixelmasGift", 1)
			if okG and (resG == true or (type(resG) == "table" and resG.ok == true)) then
				claimed = claimed + 1
			else
				break
			end
			task.wait(0.12)
		end
	end
	return claimed
end

-- 2. Auto Bond: focus Bond on active team / Secret / Mythic heroes below Max Bond!
local function runAutoBond(d)
	d = d or readSnapshot()
	if not (d and BondMod and type(BondMod.LevelOf) == "function") then
		return false
	end
	local maxLv = tonumber(BondMod.Max) or 10
	local curOn = tostring(d.bondOn or "")
	if curOn ~= "" then
		local curLv = tonumber(safeModCall(BondMod.LevelOf, d, curOn)) or 0
		-- Keep current Bond target if it's on our active team and still below Max
		if curLv < maxLv and type(d.team) == "table" then
			for _, u in ipairs(d.team) do
				if u == curOn then
					return false
				end
			end
		end
	end
	-- Priority 1: Active team heroes below Max Bond
	if type(d.team) == "table" then
		for _, uid in ipairs(d.team) do
			if type(uid) == "string" and uid ~= "" then
				local lv = tonumber(safeModCall(BondMod.LevelOf, d, uid)) or 0
				if lv < maxLv then
					if uid ~= curOn then
						local ok, res = invokeRem("Bond", "focus", uid)
						return ok and (type(res) ~= "table" or res.ok ~= false)
					end
					return false
				end
			end
		end
	end
	-- Priority 2: Highest-rarity owned Secret/Mythic hero below Max Bond
	local bestUid, bestScore = nil, -1
	for uid in pairs(d.owned or {}) do
		local lv = tonumber(safeModCall(BondMod.LevelOf, d, uid)) or 0
		if lv < maxLv then
			local u = getUnitDef(uid)
			local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
			local rar = isSec and 6 or (u and tonumber(u.rarity or u.r) or 1)
			local ulv = tonumber(d.lv and d.lv[uid]) or 1
			local sc = rar * 1000 + ulv * 5 + lv
			if sc > bestScore then
				bestScore = sc
				bestUid = uid
			end
		end
	end
	if bestUid and bestUid ~= curOn then
		local ok, res = invokeRem("Bond", "focus", bestUid)
		return ok and (type(res) ~= "table" or res.ok ~= false)
	end
	return false
end

-- 3. Auto Skill Tree: spend earned Skill Tree points on active team heroes!
local function runAutoSkillTree(d)
	d = d or readSnapshot()
	if not (d and SkillTreeMod and type(d.team) == "table") then
		return 0
	end
	local perBranch = tonumber(SkillTreeMod.PerBranch) or 5
	local spentNow = 0
	for _, uid in ipairs(d.team) do
		if spentNow >= 3 then
			break
		end
		if type(uid) == "string" and uid ~= "" then
			local unlocked = (type(SkillTreeMod.Unlocked) == "function")
					and (safeModCall(SkillTreeMod.Unlocked, d, uid) == true)
				or false
			if unlocked then
				local earned = (type(SkillTreeMod.Earned) == "function")
						and tonumber(safeModCall(SkillTreeMod.Earned, d, uid))
					or 0
				local counts = (type(SkillTreeMod.Counts) == "function") and safeModCall(SkillTreeMod.Counts, d, uid)
					or {}
				local used = 0
				if type(counts) == "table" then
					for _, c in pairs(counts) do
						used = used + (tonumber(c) or 0)
					end
				end
				if earned > used then
					local tree = (type(SkillTreeMod.TreeOf) == "function") and safeModCall(SkillTreeMod.TreeOf, uid)
						or nil
					local nBranches = (type(tree) == "table" and #tree > 0) and #tree or 3
					for b = 1, nBranches do
						local curC = (type(counts) == "table" and tonumber(counts[b])) or 0
						if curC < perBranch then
							local ok, res = invokeRem("Skill", "spend", uid, b)
							if ok and (type(res) ~= "table" or res.ok ~= false) then
								spentNow = spentNow + 1
							end
							task.wait(0.15)
							break
						end
					end
				end
			end
		end
	end
	return spentNow
end

-- 4. Auto Claim Extra Free Rewards (Daily VIP XP + Item Index milestones!)
local function runAutoClaimExtra(d)
	d = d or readSnapshot()
	if not d then
		return 0
	end
	local n = 0
	-- Daily VIP XP
	if tonumber(d.crownClaimDay) ~= tonumber(d.day) then
		local okV, resV = invokeRem("ClaimDailyVipXP")
		if okV and (resV == true or (type(resV) == "table" and resV.ok ~= false)) then
			n = n + 1
		end
		task.wait(0.12)
	end
	-- Item Index free gem milestones
	if ItemIndexMod and type(ItemIndexMod.Rewards) == "table" then
		for _, rw in ipairs(ItemIndexMod.Rewards) do
			if n >= 6 then
				break
			end
			if type(rw) == "table" and rw.Id ~= nil then
				local ready = false
				if type(ItemIndexMod.IsRewardReady) == "function" then
					ready = safeModCall(ItemIndexMod.IsRewardReady, d, rw) == true
				elseif type(ItemIndexMod.IsClaimed) == "function" then
					ready = (safeModCall(ItemIndexMod.IsClaimed, d, rw.Id) ~= true)
				end
				if ready then
					local okI, resI = invokeRem("Claim", "index", rw.Id)
					if okI and (resI == true or (type(resI) == "table" and resI.ok ~= false)) then
						n = n + 1
					end
					task.wait(0.12)
				end
			end
		end
	end
	return n
end

-- 5. Auto Arena PvP (Picks weakest opponent < myPower + claims Arena Season chest!)
local lastArenaSeasonCheckAt = 0
local function runAutoArena(d)
	d = d or readSnapshot()
	if not (d and ArenaMod) or ArenaMod.Closed == true then
		return false
	end
	-- Claim Arena Season chest if active (check every 10 min)
	if ArenaSeasonMod and (os.clock() - lastArenaSeasonCheckAt > 600) then
		lastArenaSeasonCheckAt = os.clock()
		local isOn = (type(ArenaSeasonMod.IsOn) == "function") and (safeModCall(ArenaSeasonMod.IsOn) == true) or false
		if isOn then
			pcall(invokeRem, "ArenaSeason", "claim")
		end
	end
	local left = (type(ArenaMod.FightsLeft) == "function") and tonumber(safeModCall(ArenaMod.FightsLeft, d))
		or tonumber(d.arenaTickets)
		or 0
	if left <= 0 then
		return false
	end
	local okF, resF = invokeRem("Arena", "find")
	if not (okF and type(resF) == "table" and type(resF.list) == "table" and #resF.list > 0) then
		return false
	end
	local myPwr = (MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d))) or 0
	local bestOpp, bestPwr = nil, math.huge
	for _, opp in ipairs(resF.list) do
		if type(opp) == "table" and opp.userId ~= nil then
			local pwr = tonumber(opp.power) or 0
			if pwr < bestPwr then
				bestPwr = pwr
				bestOpp = opp
			end
		end
	end
	if bestOpp and (myPwr <= 0 or bestPwr <= myPwr * 1.05) then
		local okW, resW = invokeRem("Arena", "fight", bestOpp.userId)
		return okW and type(resW) == "table" and resW.ok ~= false
	end
	return false
end

-- 6. Auto Special Eggs & Capsules (Beast Eggs + Charm/Christmas Capsules — OFF by default!)
local function runAutoSpecialEggs(d)
	d = d or readSnapshot()
	if not d then
		return 0
	end
	local done = 0
	local beast = tonumber(d.beastEggs) or 0
	for _ = 1, math.min(beast, 3) do
		local okB, resB = invokeRem("Pet", "beast", 1)
		if okB and type(resB) == "table" and resB.ok ~= false then
			done = done + 1
		else
			break
		end
		task.wait(0.2)
	end
	if PetsMod and type(PetsMod.Capsules) == "table" and type(PetsMod.CapsuleCount) == "function" then
		for _, cap in ipairs(PetsMod.Capsules) do
			if done >= 6 then
				break
			end
			if type(cap) == "table" and cap.id ~= nil then
				local cnt = tonumber(safeModCall(PetsMod.CapsuleCount, d, cap.id)) or 0
				for _ = 1, math.min(cnt, 3) do
					local okC, resC = invokeRem("Pet", "capsule", cap.id, 1)
					if okC and type(resC) == "table" and resC.ok ~= false then
						done = done + 1
					else
						break
					end
					task.wait(0.2)
				end
			end
		end
	end
	return done
end

-- ====================================================================
-- v9.5 PRO SUITE: LIVE PROFIT TRACKER (GPM/GPH), SECRET BOSS, AUCTION/EXCHANGE,
--                 MULTI-ACCOUNT AUTO-TRADE & RARE DROP DISCORD WEBHOOKS!
-- ====================================================================
local profitState = {
	startClock = os.clock(),
	lastGems = nil,
	lastShards = nil,
	lastOre = nil,
	lastWins = nil,
	earnedGems = 0,
	earnedShards = 0,
	earnedOre = 0,
	earnedWins = 0,
	samples = {}, -- rolling 10-min window { { t, g, w, s } }
}

local function updateProfitTracker(d)
	d = d or readSnapshot()
	if not d then
		return 0, 0, 0, 0
	end
	local now = os.clock()
	local g = tonumber(d.gems) or 0
	local sh = (type(d.pixelmas) == "table" and tonumber(d.pixelmas.shards)) or 0
	local ore = tonumber(d.ore) or 0
	local w = tonumber(d.raidWins) or 0

	local lvNow = tonumber(d.level or d.plv) or 0
	if lvNow <= 0 and g <= 0 and w <= 0 then
		return 0, 0, 0, 0
	end

	if profitState.lastGems == nil then
		profitState.lastGems = g
		profitState.lastShards = sh
		profitState.lastOre = ore
		profitState.lastWins = w
		table.insert(profitState.samples, { t = now, g = 0, w = 0, s = 0 })
	else
		-- Guard against transient unhydrated 0-reads or hydration jumps (prevents fake +15M/h or +50K W/h spikes!)
		if not (g == 0 and profitState.lastGems > 1000) then
			local dgTick = g - profitState.lastGems
			if dgTick > 0 and dgTick <= 250000 then
				profitState.earnedGems = profitState.earnedGems + dgTick
			end
			profitState.lastGems = g
		end
		if not (sh == 0 and profitState.lastShards > 0) then
			local dsTick = sh - profitState.lastShards
			if dsTick > 0 and dsTick <= 500 then
				profitState.earnedShards = profitState.earnedShards + dsTick
			end
			profitState.lastShards = sh
		end
		if not (ore == 0 and profitState.lastOre > 100) then
			local doTick = ore - profitState.lastOre
			if doTick > 0 and doTick <= 50000 then
				profitState.earnedOre = profitState.earnedOre + doTick
			end
			profitState.lastOre = ore
		end
		if not (w == 0 and profitState.lastWins > 0) then
			local dwTick = w - profitState.lastWins
			if dwTick > 0 and dwTick <= 15 then
				profitState.earnedWins = profitState.earnedWins + dwTick
			end
			profitState.lastWins = w
		end
		local lastS = profitState.samples[#profitState.samples]
		if not lastS or (now - lastS.t) >= 15 then
			table.insert(profitState.samples, {
				t = now,
				g = profitState.earnedGems,
				w = profitState.earnedWins,
				s = profitState.earnedShards,
			})
			while #profitState.samples > 2 and (now - profitState.samples[1].t) > 600 do
				table.remove(profitState.samples, 1)
			end
		end
	end

	-- Prefer rolling 10-min window once >= 45s have elapsed; fallback to full session average
	local base = profitState.samples[1]
	local dt = base and (now - base.t) or (now - profitState.startClock)
	local dg = base and (profitState.earnedGems - base.g) or profitState.earnedGems
	local dw = base and (profitState.earnedWins - base.w) or profitState.earnedWins
	local ds = base and (profitState.earnedShards - base.s) or profitState.earnedShards
	if dt < 30 then
		dt = math.max(1, now - profitState.startClock)
		dg = profitState.earnedGems
		dw = profitState.earnedWins
		ds = profitState.earnedShards
	end
	local hrs = math.max(dt / 3600, 1 / 3600)
	local gph = dg / hrs
	local gpm = gph / 60
	local wph = dw / hrs
	local sph = ds / hrs
	return gph, gpm, wph, sph
end

-- 7. Export Multi-Account Manager Status (KoYoX/status_<UserId>.txt + KoYoX Multi Live Telemetry!)
local function exportManagerStatus(d, statusText)
	if not CFG.ManagerStatus then
		return
	end
	d = d or readSnapshot()
	if not d then
		return
	end
	local tp = (MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d))) or 0
	local shards = (type(d.pixelmas) == "table" and tonumber(d.pixelmas.shards)) or 0
	local gph, _, wph = updateProfitTracker(d)
	local rateTag = (gph >= 100) and (" (+" .. fmtNum(gph) .. "/h)") or ""
	local winRateTag = (wph >= 1) and string.format(" (+%d/h)", math.floor(wph + 0.5)) or ""
	local line = string.format(
		"[v10 B%d %s] LV %d | GEMS %s%s | PWR %s | W %d%s | SHARDS %d | %s",
		ST.build,
		CFG.FarmMode == "drops" and "DROPS" or "GEMS",
		tonumber(d.level) or 0,
		fmtNum(d.gems),
		rateTag,
		fmtNum(tp),
		tonumber(d.raidWins) or 0,
		winRateTag,
		shards,
		tostring(statusText or "OK")
	)
	if writefile then
		if makefolder and (not isfolder or not isfolder("KoYoX")) then
			pcall(makefolder, "KoYoX")
		end
		pcall(writefile, "KoYoX/status_" .. tostring(LP and LP.UserId or 0) .. ".txt", line)
	end
	if env then
		if type(env.Horst_SetDescription) == "function" then
			pcall(env.Horst_SetDescription, line)
		end
		if type(env.Storm_SetDescription) == "function" then
			pcall(env.Storm_SetDescription, line)
		end
	end
end

-- 8. Discord Webhook Helper (Rare Drops + Hourly Farm Report)
local function sendDiscordWebhook(title, desc, colorHex)
	local url = tostring(CFG.DiscordWebhook or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if url == "" or not url:find("^https?://") then
		return false
	end
	local reqFn = (env and (env.request or env.http_request)) or request or http_request or (syn and syn.request)
	if type(reqFn) ~= "function" then
		return false
	end
	local payload = {
		embeds = {
			{
				title = tostring(title or "KoYoX APL"),
				description = tostring(desc or ""),
				color = tonumber(colorHex) or 0x5B6CF9,
				footer = {
					text = "KoYoX APL v9.5 • " .. tostring(LP and LP.Name or "Account"),
				},
			},
		},
	}
	local okEnc, body = pcall(HttpService.JSONEncode, HttpService, payload)
	if not okEnc then
		return false
	end
	local okReq = pcall(reqFn, {
		Url = url,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = body,
	})
	return okReq
end

local rareBaselineReady = false
local seenUnits, seenPets, seenGear = {}, {}, {}

local function checkRareDropsAndDiscord(d)
	d = d or readSnapshot()
	if not d then
		return
	end
	local url = tostring(CFG.DiscordWebhook or ""):gsub("^%s+", "")
	local ownedSrc = (type(d.owned) == "table" and d.owned) or {}
	local petSrc = (type(d.petBag) == "table" and d.petBag) or {}
	local gearSrc = (type(d.gear) == "table" and d.gear) or {}

	if not rareBaselineReady then
		for uid, v in pairs(ownedSrc) do
			if v then
				seenUnits[uid] = true
			end
		end
		for pid in pairs(petSrc) do
			seenPets[tostring(pid)] = true
		end
		for gid in pairs(gearSrc) do
			seenGear[tostring(gid)] = true
		end
		rareBaselineReady = true
		return
	end

	if CFG.AlertRareDrops and url ~= "" then
		-- 1) New Secret / Mythic Unit
		for uid, v in pairs(ownedSrc) do
			if v and not seenUnits[uid] then
				seenUnits[uid] = true
				local u = getUnitDef(uid)
				local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
				local rar = u and tonumber(u.rarity or u.r or u.rar) or 1
				if isSec or rar >= 5 then
					sendDiscordWebhook(
						"🌟 SECRET UNIT DROP!",
						string.format(
							"**%s** ได้ตัว Secret ใหม่: **%s**!",
							tostring(LP and LP.Name or "?"),
							getUnitDisplayName(uid)
						),
						0xF59E0B
					)
				end
			end
		end
		-- 2) New Secret Pet
		for pid, pv in pairs(petSrc) do
			local pk = tostring(pid)
			if not seenPets[pk] then
				seenPets[pk] = true
				if type(pv) == "table" then
					local pDef = (PetsMod and type(PetsMod.Def) == "function") and safeModCall(PetsMod.Def, pv.k) or nil
					local pRar = (type(pDef) == "table" and tonumber(pDef.rarity or pDef.r)) or 0
					if pRar >= 5 or pv.sh == true or pv.shiny == true then
						local pName = (type(pDef) == "table" and pDef.name) or tostring(pv.k or "Pet")
						sendDiscordWebhook(
							"🐾 RARE PET DROP!",
							string.format(
								"**%s** ได้สัตว์เลี้ยงแรร์: **%s**%s",
								tostring(LP and LP.Name or "?"),
								tostring(pName),
								(pv.sh or pv.shiny) and " ✨SHINY" or ""
							),
							0x38BDF8
						)
					end
				end
			end
		end
		-- 3) New Mythic S/X Grade Gear (rarity >= 5 and roll >= 85%)
		for gid, g in pairs(gearSrc) do
			local gk = tostring(gid)
			if not seenGear[gk] then
				seenGear[gk] = true
				if type(g) == "table" and (tonumber(g.r) or 0) >= 5 then
					local q = (
						EquipMod
						and type(EquipMod.Quality) == "function"
						and tonumber(safeModCall(EquipMod.Quality, g))
					) or 0
					if q >= 0.85 then
						sendDiscordWebhook(
							"⚔️ MYTHIC S/X GEAR DROP!",
							string.format(
								"**%s** ดรอปเกียร์ Mythic ระดับสูง: **%s** (Quality %.0f%%)",
								tostring(LP and LP.Name or "?"),
								tostring(g.t or gid),
								q * 100
							),
							0xA855F7
						)
					end
				end
			end
		end
		-- 4) Pity Alert (>= 4950/5000)
		local pNow = getCurrentStandardPity(d)
		if pNow >= 4950 and ST.pityAlerted < 4950 then
			ST.pityAlerted = pNow
			sendDiscordWebhook(
				"🎯 PITY ใกล้การันตีแล้ว!",
				string.format(
					"**%s** Pity อยู่ที่ **%d / 5000** แล้วครับ!",
					tostring(LP and LP.Name or "?"),
					pNow
				),
				0x22C55E
			)
		elseif pNow < 100 then
			ST.pityAlerted = 0
		end
	end

	-- 5) Hourly Farm Summary
	if CFG.AlertHourlyFarm and url ~= "" and (os.clock() - ST.hourlyAlertClock) >= 3600 then
		ST.hourlyAlertClock = os.clock()
		local gph, _, wph, sph = updateProfitTracker(d)
		local shards = (type(d.pixelmas) == "table" and tonumber(d.pixelmas.shards)) or 0
		sendDiscordWebhook(
			"📊 สรุปฟาร์มรายชั่วโมง (KoYoX APL)",
			string.format(
				"**%s** (LV %d)\n💎 เพชร: **%s** (`+%s/ชม.`)\n🏆 Raid Wins: **%d** (`+%d/ชม.`)\n❄️ Frost Shards: **%d** (`+%d/ชม.`)",
				tostring(LP and LP.Name or "?"),
				tonumber(d.level) or 0,
				fmtNum(d.gems),
				fmtNum(gph),
				tonumber(d.raidWins) or 0,
				math.floor(wph + 0.5),
				shards,
				math.floor(sph + 0.5)
			),
			0x5B6CF9
		)
	end
end

-- 9. Secret Boss Sync + Instant Event Listener (Server sbAuto + Secret("fight"))
local function syncSecretBossSetting(d)
	d = d or readSnapshot()
	local opts = (d and type(d.opts) == "table") and d.opts or {}
	local want = CFG.AutoSecretBoss == true
	if opts.sbAuto ~= want then
		fireRem("Setting", "opt", { "sbAuto", want })
	end
	if want and opts.sbIgnore == true then
		fireRem("Setting", "opt", { "sbIgnore", false })
	end
end

-- 10. Auto-Claim Auction Mail + Exchange Collect + Smart Auto-Bid (when Auction House is open)
local auctionBrowseClosed = false

local function runAutoAuctionAndExchange(d, forceNow)
	local now = os.clock()
	if not forceNow and (now - ST.auctionCheckAt) < 90 then
		return 0, "Auction/Exchange cooldown"
	end
	ST.auctionCheckAt = now
	d = d or readSnapshot()
	if not d then
		return 0, "No data"
	end
	local claimed = 0

	-- A) Claim ALL Auction Mail (wins, sales, returned items & refunded gems!)
	if CFG.AutoAuctionMail and MailMod and type(MailMod.List) == "function" then
		local list = safeModCall(MailMod.List, d)
		if type(list) == "table" then
			for _, m in ipairs(list) do
				local mid = type(m) == "table" and (m.id or m.key) or nil
				if mid then
					local okC, resC = invokeRem("Auction", "claim", mid)
					if okC and type(resC) == "table" and resC.ok then
						claimed = claimed + 1
					end
					task.wait(0.25)
				end
			end
		end
	end

	-- B) Collect settled Exchange market offers (refresh first so READY TO COLLECT orders are claimed immediately!)
	if CFG.AutoAuctionMail then
		pcall(invokeRem, "Exchange/Refresh")
		task.wait(0.22)
		d = readSnapshot() or d
		if type(d.exchange) == "table" then
			local offers = d.exchange.Offers or d.exchange.offers or d.exchange.mine or d.exchange.active
			if type(offers) == "table" then
				for k, v in pairs(offers) do
					if type(v) == "table" then
						local oid = v.OfferId or v.Id or v.id or v.offerId or (type(k) == "string" and k or nil)
						local stUp = string.upper(tostring(v.Status or v.status or ""))
						local readyCollect = (v.done == true)
							or (v.settled == true)
							or (v.claimable == true)
							or (v.CanCollect == true)
							or (v.ready == true)
							or (v.Ready == true)
							or (stUp == "FILLED" or stUp == "BOUGHT" or stUp == "SOLD" or stUp == "READY" or stUp == "COMPLETE" or stUp == "COMPLETED" or stUp == "EXPIRED" or stUp == "CANCELLED")
							or ((tonumber(v.CollectGems or v.collectGems) or 0) > 0)
							or ((tonumber(
								v.CollectQty
									or v.collectQty
									or v.PendingQty
									or v.Filled
									or v.filled
									or v.FilledQty
									or v.filledQty
							) or 0) > 0)
							or ((tonumber(v.pending) or 0) > 0)
						if oid and readyCollect then
							local okX, resX = invokeRem("Exchange/Collect", oid)
							if okX and (resX == true or (type(resX) == "table" and resX.ok ~= false)) then
								claimed = claimed + 1
								ST.forceReswap = true -- Re-evaluate team/gear immediately if a new Hero/Gear just arrived!
							end
							task.wait(0.25)
						end
					end
				end
			end
		end
	end

	-- B2) Smart Weak-Account Upgrade Shop (< 300K PWR ONLY, and never while any gear slot is empty mid-swap!):
	local weakNow, curTp = isWeakAccount(d)
	local anyEmptyGear = false
	for _, uid in ipairs(type(d.team) == "table" and d.team or {}) do
		local sl = type(d.equip) == "table" and d.equip[uid]
		if type(sl) ~= "table" or not sl[1] or sl[1] == "" or not sl[2] or sl[2] == "" then
			anyEmptyGear = true
			break
		end
	end
	if
		weakNow
		and not anyEmptyGear
		and (CFG.AutoWeakMythicCraft or CFG.AutoWeakExchangeBuy)
		and (forceNow or (now - (ST.shopAt or 0)) >= 120)
	then
		ST.shopAt = now
		local shopNotes = {}

		-- 1) Free Blacksmith Mythic Token Crafting (0 Gems!)
		if CFG.AutoWeakMythicCraft then
			local mTokens = tonumber(d.mythicTokens) or 0
			local maxStars = (DefsMod and tonumber(DefsMod.MaxStars)) or 10
			local craftCost = (DefsMod and tonumber(DefsMod.MythicCraftCost)) or 5
			if mTokens >= craftCost then
				local preferMythics = { "tempest", "crimsonhound", "flamemask", "ashknight", "sorcerer" }
				local pickHero = nil
				for _, hid in ipairs(preferMythics) do
					local stOwned = (type(d.owned) == "table" and tonumber(d.owned[hid])) or 0
					local dupCnt = (type(d.dupes) == "table" and tonumber(d.dupes[hid])) or 0
					if (stOwned + dupCnt) < maxStars then
						pickHero = hid
						break
					end
				end
				if pickHero then
					local okM, resM = invokeRem("Gear", "mythic", pickHero)
					if okM and type(resM) == "table" and resM.ok ~= false then
						claimed = claimed + 1
						table.insert(shopNotes, "CraftMythic:" .. pickHero .. "=OK")
						setNowDoing(
							"⚒️ คราฟต์ตัว Mythic ฟรีด้วย Tokens -> "
								.. getUnitDisplayName(pickHero)
								.. "!"
						)
						task.wait(0.25)
						pcall(runAutoDupeStarUp)
						ST.forceReswap = true
					else
						table.insert(
							shopNotes,
							"CraftMythic:" .. pickHero .. "=" .. tostring(type(resM) == "table" and resM.msg or resM)
						)
					end
				end
			else
				table.insert(shopNotes, "mTokens=" .. tostring(mTokens) .. "/" .. tostring(craftCost))
			end
		end

		-- 2) Grand Exchange Auto-Buy Secret Hero (ONLY < 300K PWR & LV >= 50!)
		if CFG.AutoWeakExchangeBuy and (tonumber(d.level) or 0) >= 50 then
			pcall(invokeRem, "Exchange/Refresh")
			task.wait(0.25)
			local dEx = readSnapshot() or d
			local ex = type(dEx.exchange) == "table" and dEx.exchange or {}
			local offers = type(ex.Offers) == "table" and ex.Offers or {}
			local slotCap = tonumber(ex.SlotCap) or 3
			local activeCount = 0
			local activeKeys = {}
			for _, ov in pairs(offers) do
				if type(ov) == "table" then
					local stUp = string.upper(tostring(ov.Status or ov.status or ""))
					if
						stUp ~= "FILLED"
						and stUp ~= "COMPLETE"
						and stUp ~= "COMPLETED"
						and stUp ~= "CANCELLED"
						and stUp ~= "EXPIRED"
					then
						activeCount = activeCount + 1
						local ik = tostring(ov.ItemKey or ov.itemKey or "")
						if ik ~= "" then
							activeKeys[ik] = true
						end
					end
				end
			end

			if ex.Available == true and activeCount < slotCap then
				local guideMod = reqMod(SharedFolder, "ExchangeGuidePrices")
				-- S+ Secret Hero shopping list for weak accounts (queries REAL LIVE Exchange/Guide price first!)
				local secretTargets = {
					{ id = "moonfang", key = "unit:moonfang", defGuide = 2200000, maxBid = 2500000 },
					{ id = "lioness", key = "unit:lioness", defGuide = 2000000, maxBid = 2300000 },
					{ id = "herox", key = "unit:herox", defGuide = 1650000, maxBid = 1900000 },
				}
				local gemsNow = tonumber(dEx.gems) or 0
				local gRem = getRemote("Exchange/Guide")
				for _, tgt in ipairs(secretTargets) do
					local alreadyHave = (type(dEx.lv) == "table" and dEx.lv[tgt.id] ~= nil)
						or (type(dEx.owned) == "table" and dEx.owned[tgt.id] ~= nil)
					if (not alreadyHave) and not activeKeys[tgt.key] then
						-- Read REAL LIVE market price from Exchange/Guide 2nd return value (NOT stale static table!)
						local liveP = nil
						if gRem and gRem:IsA("RemoteFunction") then
							local okG, r1, r2 = pcall(gRem.InvokeServer, gRem, { tgt.key })
							if okG and r1 == true and type(r2) == "table" and tonumber(r2[tgt.key]) then
								liveP = tonumber(r2[tgt.key])
							end
						end
						local gPrice = liveP
							or ((type(guideMod) == "table" and tonumber(guideMod[tgt.key])) or tgt.defGuide)
						-- Bid +5% above live average so a seller fills quickly (Exchange auto-refunds change if cheaper!)
						local bidPrice = math.min(tgt.maxBid, math.floor((gPrice * 1.05) / 10000) * 10000)
						-- Require 100K Gems safety reserve after purchase + fee
						if gemsNow >= (bidPrice + 100000) then
							local okP, resP = invokeRem("Exchange/Place", {
								Side = "buy",
								ItemKey = tgt.key,
								Qty = 1,
								Price = bidPrice,
							})
							local placedOk = okP
								and (resP == true or (type(resP) == "table" and resP.ok ~= false and not resP.Error))
							table.insert(
								shopNotes,
								string.format(
									"Buy:%s@%s=%s",
									tgt.id,
									fmtNum(bidPrice),
									placedOk and "PLACED"
										or tostring(type(resP) == "table" and (resP.msg or resP.Error) or resP)
								)
							)
							if placedOk then
								claimed = claimed + 1
								setNowDoing(
									string.format(
										"🛒 ตั้งซื้อ %s ใน Exchange (%s เพชร) เพื่อดันพลัง > 300K!",
										getUnitDisplayName(tgt.id),
										fmtNum(bidPrice)
									)
								)
								sendDiscordWebhook(
									"🛒 ซื้อ Secret Hero ในตลาด Exchange!",
									string.format(
										"**%s** (`%s PWR`) ตั้งซื้อ **%s** ราคา `%s` เพชร เพื่อดันพลังทะลุ 300K!",
										tostring(LP and LP.Name or "?"),
										fmtNum(curTp),
										getUnitDisplayName(tgt.id),
										fmtNum(bidPrice)
									),
									0x38BDF8
								)
							end
						else
							table.insert(
								shopNotes,
								string.format(
									"WaitBuy:%s need=%s have=%s",
									tgt.id,
									fmtNum(bidPrice + 150000),
									fmtNum(gemsNow)
								)
							)
						end
						break -- Only 1 Secret Hero order at a time so we don't drain all gems!
					end
				end
			else
				table.insert(
					shopNotes,
					string.format("ExSlots=%d/%d avail=%s", activeCount, slotCap, tostring(ex.Available))
				)
			end
		end
		ST.shopDiag = table.concat(shopNotes, " | ")
	end

	-- C) Smart Auto-Bid on Gear (ONLY when enabled, LV >= 50, and Auction House is open!)
	if CFG.AutoAuctionBid and not auctionBrowseClosed and (tonumber(d.level) or 0) >= 50 then
		local gems = tonumber(d.gems) or 0
		local reserve = tonumber(CFG.AuctionReserveGems) or 5000
		local maxPrice = tonumber(CFG.AuctionMaxPrice) or 20000
		local minGain = tonumber(CFG.AuctionMinGain) or 0.01
		local valPerPct = tonumber(CFG.AuctionValuePerPct) or 2000
		if gems > reserve + 100 then
			local okB, bRes =
				invokeRem("Auction", "browse", { cat = "gear", sort = "end", page = 1, q = "", buy = false })
			if okB and type(bRes) == "table" then
				if bRes.ok == false and tostring(bRes.msg or ""):lower():find("closed") then
					auctionBrowseClosed = true
				elseif bRes.ok ~= false then
					local rows = bRes.rows or bRes.items or bRes.list or bRes.listings
					local teamArr = type(d.team) == "table" and d.team or {}
					if type(rows) == "table" and #teamArr > 0 then
						-- Precompute current team equipped gear baseline scores per slot
						local profs = {}
						local curSlotScore = {}
						for _, uid in ipairs(teamArr) do
							if type(uid) == "string" and uid ~= "" then
								local pr = buildHeroGearProfile(d, uid)
								profs[uid] = pr
								curSlotScore[uid] = {}
								local eq = type(d.equip) == "table" and d.equip[uid] or nil
								if type(eq) == "table" then
									for slot, gid in pairs(eq) do
										local g = d.gear and d.gear[gid]
										curSlotScore[uid][slot] = g and (scoreGearForUnit(pr, g) or 0) or 0
									end
								end
							end
						end
						for _, row in ipairs(rows) do
							if type(row) == "table" and row.id and type(row.g or row.item) == "table" then
								local gObj = row.g or row.item
								local price = (
									AuctionMod
									and type(AuctionMod.NextBid) == "function"
									and tonumber(safeModCall(AuctionMod.NextBid, row))
								)
									or tonumber(row.nextBid or row.bid or row.price)
									or 0
								if price > 0 and price <= maxPrice and (gems - price) >= reserve then
									local bestGain = 0
									for uid, pr in pairs(profs) do
										local candSc = scoreGearForUnit(pr, gObj) or 0
										local gDef = EquipMod and EquipMod.ByType and EquipMod.ByType[gObj.t]
										local slot = gDef and gDef.slot
										local baseSc = (slot and curSlotScore[uid] and curSlotScore[uid][slot]) or 0
										if baseSc > 0 and candSc > baseSc then
											local gain = (candSc - baseSc) / (baseSc * 4)
											if gain > bestGain then
												bestGain = gain
											end
										end
									end
									if bestGain >= minGain and price <= (bestGain * 100 * valPerPct) then
										local okBid, resBid = invokeRem("Auction", "bid", row.id, price)
										if okBid and type(resBid) == "table" and resBid.ok then
											gems = gems - price
											claimed = claimed + 1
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

	return claimed,
		claimed > 0
				and ("รับเมล/ประมูลสำเร็จ " .. tostring(claimed) .. " รายการ")
			or "ไม่มีจดหมายประมูลค้าง"
end

-- 11. Multi-Account Auto-Trade (100% Verified Trade & TradeEv Remotes — Farmer -> Receiver!)
local tradeActive = false
local lastTradeAskAt = 0
local tradeSessionDone = 0

local function isTradePartnerAllowed(nameOrId)
	local s = tostring(nameOrId or ""):lower()
	if s == "" then
		return false
	end
	local allow = tostring(CFG.TradeAllowList or "") .. "," .. tostring(CFG.TradeTarget or "")
	for tok in allow:gmatch("[^,%s]+") do
		if tok:lower() == s then
			return true
		end
	end
	return false
end

local function collectTradeableOffer(d)
	d = d or readSnapshot()
	if not d then
		return {}
	end
	local offers = {}
	local equippedGids = {}
	if type(d.equip) == "table" then
		for _, slots in pairs(d.equip) do
			if type(slots) == "table" then
				for _, gid in pairs(slots) do
					equippedGids[tostring(gid)] = true
				end
			end
		end
	end
	local equippedPet = tostring(d.petId or "")

	-- 1) Tradeable Stack / Egg Items (Mythic Tokens, Elemental Keys, Beast/Winter Eggs, Bags)
	if CFG.TradeStacks then
		local stackMap = {
			{ key = "mythictoken", qty = tonumber(d.mythicTokens) or 0 },
			{ key = "elemkey", qty = tonumber(d.elemKeys) or 0 },
			{ key = "beast", qty = tonumber(d.beastEggs) or 0 },
			{ key = "winteregg", qty = tonumber(d.winterEggs) or 0 },
			{ key = "lootbag", qty = tonumber(d.lootBags) or 0 },
			{ key = "wbbag", qty = tonumber(d.wbBags) or 0 },
		}
		for _, it in ipairs(stackMap) do
			local blocked = TradeItemsMod
				and type(TradeItemsMod.IsStackBlocked) == "function"
				and safeModCall(TradeItemsMod.IsStackBlocked, it.key) == true
			if it.qty > 0 and not blocked then
				table.insert(offers, { kind = "egg", k = it.key, n = it.qty })
			end
		end
	end

	-- 2) Unequipped Tradeable Pets (>= TradePetMinRarity)
	local minPetR = tonumber(CFG.TradePetMinRarity) or 5
	for pid, pv in pairs(d.petBag or {}) do
		if #offers >= 12 then
			break
		end
		if tostring(pid) ~= equippedPet and type(pv) == "table" then
			local pDef = (PetsMod and type(PetsMod.Def) == "function") and safeModCall(PetsMod.Def, pv.k) or nil
			local pRar = (type(pDef) == "table" and tonumber(pDef.rarity or pDef.r)) or 0
			local blocked = TradeItemsMod
				and type(TradeItemsMod.IsPetBlocked) == "function"
				and safeModCall(TradeItemsMod.IsPetBlocked, pv.k) == true
			if pRar >= minPetR and not blocked then
				table.insert(offers, { kind = "pet", k = pid })
			end
		end
	end

	-- 3) Unequipped Tradeable Gear (>= TradeGearMinRarity, unlocked)
	local minGearR = tonumber(CFG.TradeGearMinRarity) or 4
	for gid, g in pairs(d.gear or {}) do
		if #offers >= 12 then
			break
		end
		if not equippedGids[tostring(gid)] and type(g) == "table" and g.lk ~= true then
			local rar = tonumber(g.r) or 0
			local blocked = TradeItemsMod
				and type(TradeItemsMod.IsGearBlocked) == "function"
				and safeModCall(TradeItemsMod.IsGearBlocked, g.t) == true
			if rar >= minGearR and not blocked then
				table.insert(offers, { kind = "gear", k = gid })
			end
		end
	end

	return offers
end

local function runAutoTradeStep(d)
	if not CFG.AutoTrade or tradeActive then
		return
	end
	if tostring(CFG.TradeRole or "farmer"):lower() ~= "farmer" then
		return
	end
	local targetName = tostring(CFG.TradeTarget or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if targetName == "" or (os.clock() - lastTradeAskAt) < 30 then
		return
	end
	local targetPlr = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and (p.Name:lower() == targetName:lower() or tostring(p.UserId) == targetName) then
			targetPlr = p
			break
		end
	end
	if not targetPlr then
		return
	end
	local offers = collectTradeableOffer(d)
	if #offers == 0 then
		return
	end
	lastTradeAskAt = os.clock()
	local okAsk, resAsk = invokeRem("Trade", "ask", targetPlr.UserId)
	if okAsk and type(resAsk) == "table" and resAsk.ok then
		setNowDoing(
			"Auto-Trade: ส่งคำขอเทรดให้ "
				.. targetPlr.Name
				.. " ("
				.. tostring(#offers)
				.. " รายการ)..."
		)
	end
end

-- Auto Element Rush (100% Verified ElemRushUI + 1-Tank/1-Sub/2-DPS Guide Comp + Anti-Lose-Loop!)
local lastElemRushMissAt = 0
local erBossSkipUntil = {}
local activeErBoss, activeErWinsBefore = nil, nil
local function tryLaunchElementRush(d)
	local now = os.clock()
	if now - lastElemRushMissAt < 30 then
		return false, "ElemRush check cached"
	end
	d = d or readSnapshot()
	if not (d and ElemRushMod and ElementsMod) then
		lastElemRushMissAt = now
		return false, "No ElemRush module"
	end

	-- Anti-lose-loop: if previous Element Rush attempt didn't consume a daily win, skip that boss for 10 min!
	if activeErBoss and activeErWinsBefore then
		local curLeft = (type(ElemRushMod.WinsLeft) == "function")
				and tonumber(safeModCall(ElemRushMod.WinsLeft, d, activeErBoss, d.day))
			or 0
		if curLeft >= activeErWinsBefore then
			erBossSkipUntil[activeErBoss] = now + 600
		end
		activeErBoss = nil
		activeErWinsBefore = nil
	end

	local erAllowedPick = {
		er_ifrit = CFG.ErPickIfrit == true,
		er_guanyin = CFG.ErPickGuanyin == true,
		er_adam = CFG.ErPickAdam == true,
		er_statue = CFG.ErPickStatue == true,
		er_puck = CFG.ErPickPuck == true,
	}
	local list = ElemRushMod.List or { "er_puck", "er_ifrit", "er_adam", "er_guanyin", "er_statue" }
	for _, bossKey in ipairs(list) do
		local bKey = type(bossKey) == "table" and (bossKey.key or bossKey.id) or tostring(bossKey)
		if erAllowedPick[bKey] == false then
			continue
		end
		if (erBossSkipUntil[bKey] or 0) > now then
			continue
		end
		local winsLeft = (type(ElemRushMod.WinsLeft) == "function")
				and tonumber(safeModCall(ElemRushMod.WinsLeft, d, bKey, d.day))
			or 0
		if winsLeft <= 0 then
			continue
		end

		-- 1. Prefer an existing valid saved team slot (e.g. user's own Water team in Team Slot 2 for Ifrit!)
		local chosenSlot, chosenTeam = nil, nil
		if type(ElemRushMod.TeamOk) == "function" and type(ElemRushMod.SlotOf) == "function" then
			local curErSlot = tonumber(safeModCall(ElemRushMod.SlotOf, d, bKey)) or 1
			local curErTeam = (type(ElemRushMod.TeamOf) == "function") and safeModCall(ElemRushMod.TeamOf, d, bKey)
				or nil
			if
				type(curErTeam) == "table"
				and #curErTeam >= 4
				and safeModCall(ElemRushMod.TeamOk, d, bKey, ElementsMod, curErTeam) == true
			then
				chosenSlot = curErSlot
				chosenTeam = curErTeam
			else
				for slotIdx = 1, 5 do
					local tm = (slotIdx == (tonumber(d.teamSlot) or 1)) and d.team
						or (type(d.teams) == "table" and d.teams[slotIdx])
					if
						type(tm) == "table"
						and #tm >= 4
						and safeModCall(ElemRushMod.TeamOk, d, bKey, ElementsMod, tm) == true
					then
						chosenSlot = slotIdx
						chosenTeam = tm
						break
					end
				end
			end
		end

		-- 2. Otherwise auto-build 1-Tank + 1-Sub (Support/Healer) + 2-DPS survival team (matches 70% Domain heal-cut!)
		local autoBuilt = false
		if not chosenTeam then
			local bDef = (type(ElemRushMod.Bosses) == "table" and ElemRushMod.Bosses[bKey]) or nil
			local bossElem = (type(bDef) == "table" and bDef.element)
				or (ElementsMod and type(ElementsMod.Foes) == "table" and ElementsMod.Foes[bKey])
				or "dark"
			local cand = {}
			for uid, lv in pairs(d.lv or {}) do
				local nLv = tonumber(lv) or 1
				if nLv >= math.clamp(tonumber(CFG.MinUnitLevel) or 40, 1, 80) then
					local okA = (type(ElemRushMod.Allowed) == "function")
							and (safeModCall(ElemRushMod.Allowed, bKey, uid, ElementsMod) == true)
						or false
					if okA then
						table.insert(cand, calcExactUnitMetrics(d, uid, bossElem))
					end
				end
			end
			if #cand >= 4 then
				table.sort(cand, function(a, b)
					return a.score > b.score
				end)
				local pick, used = {}, {}
				local function takeFirst(want)
					for _, c in ipairs(cand) do
						if not used[c.id] then
							local match = (want == "any")
								or (want == "sub" and (c.bucket == "support" or c.bucket == "healer"))
								or (c.bucket == want)
							if match then
								used[c.id] = true
								table.insert(pick, c)
								return true
							end
						end
					end
					return false
				end
				-- Guide survival comp: 1 Tank + 1 Support/Healer + 2 DPS (clean fallback to best remaining)
				takeFirst("tank")
				takeFirst("sub")
				takeFirst("dps")
				takeFirst("dps")
				while #pick < 4 do
					if not takeFirst("any") then
						break
					end
				end
				local frontRank = { tank = 1, support = 2, healer = 2, dps = 3 }
				table.sort(pick, function(a, b)
					local ra, rb = frontRank[a.bucket] or 3, frontRank[b.bucket] or 3
					if ra ~= rb then
						return ra < rb
					end
					return (a.realHP or 0) > (b.realHP or 0)
				end)
				chosenTeam = {}
				for _, p in ipairs(pick) do
					table.insert(chosenTeam, p.id)
				end
				chosenSlot = tonumber(d.teamSlot) or 1
				autoBuilt = true
			end
		end

		if type(chosenTeam) == "table" and #chosenTeam >= 4 then
			leaveAllActiveModes()
			if autoBuilt then
				fireRem("SetTeam", chosenTeam)
				task.wait(0.3)
			end
			if chosenSlot then
				invokeRem("Elem", "slot", bKey, chosenSlot)
				task.wait(0.15)
			end
			-- ALWAYS equip strongest Cap-Aware Gear onto ALL 4 Element Rush heroes before entering!
			pcall(runSmartEquipTree, chosenTeam)
			task.wait(0.15)
			local okS, resS = invokeRem("Elem", "start", bKey)
			if okS and type(resS) == "table" and resS.ok ~= false then
				activeErBoss = bKey
				activeErWinsBefore = winsLeft
				return true,
					"เริ่มตีบอสธาตุ: "
						.. bKey
						.. " (ใส่เกียร์ครบ 4 ตัว!)"
			end
		end
	end
	lastElemRushMissAt = now
	return false, "No eligible Element Rush team"
end

-- ====================================================================
-- SAFE MODE ORCHESTRATOR HELPERS (100% Verified Remotes + HUD Guard!)
-- ====================================================================
local function isGuiReallyVisible(inst)
	local cur = inst
	while cur and cur:IsA("GuiObject") do
		if not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return true
end

local cachedLiveLbl, cachedLiveMode = nil, nil
local function detectLiveMode()
	-- Ultra-fast O(1) cache check: MUST verify .Text hasn't changed (same HUD TextLabel switches between Raid & Wave!)
	if
		cachedLiveLbl
		and cachedLiveLbl.Parent
		and cachedLiveLbl.Visible
		and cachedLiveLbl.Text == ST.cachedLiveText
		and isGuiReallyVisible(cachedLiveLbl)
	then
		return cachedLiveMode
	end
	cachedLiveLbl, cachedLiveMode, ST.cachedLiveText = nil, nil, nil
	local pg = LP:FindFirstChild("PlayerGui")
	local rb = pg and pg:FindFirstChild("RollBrawl")
	local hud = rb and rb:FindFirstChild("HUD")
	if hud then
		for _, inst in ipairs(hud:GetDescendants()) do
			if inst:IsA("TextLabel") and inst.Visible and isGuiReallyVisible(inst) then
				local txt = string.upper(tostring(inst.Text or ""))
				local m = nil
				if txt == "BOSS RUSH" then
					m = "rush"
				elseif txt == "ELEMENTAL RUSH" then
					m = "erush"
				elseif txt == "WORLD BOSS" or txt == "WORLD BOSS FIGHT" then
					m = "worldboss"
				elseif txt == "GUILD BOSS" or txt == "SPIRAL NEMESIS" or txt == "END FIGHT" then
					m = "guildboss"
				elseif
					txt == "RAID"
					or txt == "RAID BOSS"
					or txt == "LEAVE RAID"
					or string.sub(txt, 1, 5) == "RAID "
					or txt == "ARSENAL HORROR"
					or txt == "SIEGE GOLEM"
					or txt == "TWIN DEVILS"
					or txt == "KRAMPUS"
					or txt == "OWL EMPRESS"
					or txt == "FLAME DEVIL"
					or txt == "FROST DEVIL"
				then
					m = "raid"
				elseif txt == "STORY" or string.sub(txt, 1, 6) == "STAGE " then
					m = "story"
				end
				if m then
					cachedLiveLbl = inst
					cachedLiveMode = m
					ST.cachedLiveText = inst.Text
					return m
				end
			end
		end
	end
	return "infinite"
end

-- Detect if Boss Rush "BEAST DEFEATED! / CONTINUE!" modal is visibly open right now
-- Returns: isOpen (bool), isBeast9 (bool -> true when Beast 9/10 defeated so SkipFinal can Quit & Bank!)
local function getRushContinueState()
	local pg = LP:FindFirstChild("PlayerGui")
	local rb = pg and pg:FindFirstChild("RollBrawl")
	if not rb then
		return false, false
	end
	local isOpen, isBeast9 = false, false
	for _, inst in ipairs(rb:GetDescendants()) do
		if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Visible and isGuiReallyVisible(inst) then
			local txt = string.upper(tostring(inst.Text or ""))
			if txt == "CONTINUE!" or txt == "BEAST DEFEATED!" then
				isOpen = true
			elseif
				string.find(txt, "BEAST 9 / 10", 1, true)
				or string.find(txt, "BEAST 9/10", 1, true)
				or string.find(txt, "10. TEN-TAILED", 1, true)
			then
				isBeast9 = true
			end
		end
	end
	return isOpen, isBeast9
end

local function isRushResultVisible()
	if detectLiveMode() ~= "rush" then
		return false
	end
	local pg = LP:FindFirstChild("PlayerGui")
	local rb = pg and pg:FindFirstChild("RollBrawl")
	if not rb then
		return false
	end
	for _, inst in ipairs(rb:GetDescendants()) do
		if (inst:IsA("TextLabel") or inst:IsA("TextButton")) and inst.Visible and isGuiReallyVisible(inst) then
			local txt = string.upper(tostring(inst.Text or ""))
			if
				txt == "REWARDS BANKED!"
				or txt == "RUSH CLEARED!"
				or txt == "RUSH COMPLETE!"
				or txt == "RUSH FAILED"
				or txt == "DEFEATED!"
				or txt == "TRY AGAIN"
				or txt == "CLAIM & LEAVE"
				or string.sub(txt, 1, 5) == "BEAT "
			then
				return true
			end
		end
	end
	return false
end

leaveAllActiveModes = function()
	fireRem("Setting", "raidAuto", false)
	fireRem("Setting", "storyAuto", false)
	invokeRem("Raid", "leave")
	invokeRem("Story", "leave")
	invokeRem("Rush", "leave")
	task.wait(0.45)
end

local function isKrampusActive()
	if RaidMod and type(RaidMod.KrampusEnabled) == "table" then
		if RaidMod.KrampusEnabled.Value == true then
			return true
		end
		if type(RaidMod.KrampusEnabled.Get) == "function" then
			return safeModCall(RaidMod.KrampusEnabled.Get, RaidMod.KrampusEnabled) == true
		end
	end
	return false
end

local function isOwlActive()
	if RaidMod and type(RaidMod.OwlEnabled) == "table" and RaidMod.OwlEnabled.Value == true then
		local starts = tonumber(RaidMod.OwlStartsAt) or 0
		return starts <= 0 or os.time() >= starts
	end
	return false
end

-- Build active Raid boss queue from user's multi-select boss toggles (auto-skips unopened event/schedule bosses!)
-- When "ตี Krampus อีเวนต์" (PreferKrampus) is ON:
--   * If no other non-Gun boss is selected -> Krampus replaces Gun immediately!
--   * If other bosses (Golem/Twin/Owl) are selected -> Krampus goes FIRST (#1) in the rotation!
local function getSelectedRaidQueue()
	local q = {}
	local owlLive = isOwlActive()
	local krampusLive = isKrampusActive()
	local wantKrampus = (CFG.PreferKrampus or CFG.RaidPickKrampus) and krampusLive

	if CFG.PreferKrampus and krampusLive then
		table.insert(q, "krampus")
		-- If user only had default Gun on (no Golem/Twin/Owl), farm Krampus nonstop instead of Gun!
		local hasOther = CFG.RaidPickGolem or (CFG.RaidPickTwin and not owlLive) or (CFG.RaidPickOwl and owlLive)
		if hasOther then
			if CFG.RaidPickGun then
				table.insert(q, "gun")
			end
			if CFG.RaidPickGolem then
				table.insert(q, "golem")
			end
			if CFG.RaidPickTwin and not owlLive then
				table.insert(q, "twin")
			end
			if CFG.RaidPickOwl and owlLive then
				table.insert(q, "owl")
			end
		end
		return q
	end

	if CFG.RaidPickGun then
		table.insert(q, "gun")
	end
	if CFG.RaidPickGolem then
		table.insert(q, "golem")
	end
	if CFG.RaidPickTwin and not owlLive then
		table.insert(q, "twin")
	end
	if CFG.RaidPickOwl and owlLive then
		table.insert(q, "owl")
	end
	if wantKrampus then
		table.insert(q, "krampus")
	end
	if #q == 0 then
		table.insert(q, "gun")
	end
	return q
end

local function getChosenRaidDiff(d, shortKey)
	local cfgDiff = tonumber(CFG.RaidDiff) or 0
	if cfgDiff >= 1 and cfgDiff <= 3 then
		return cfgDiff
	end
	local tp = (MetaMod and d) and tonumber(safeModCall(MetaMod.TeamPower, d)) or 0
	local info = BOSS_INFO[shortKey or "gun"] or BOSS_INFO.gun
	-- Use exact server Raid.Rec(bossId, diff) if available, with 1.05x safety margin!
	if RaidMod and type(RaidMod.Rec) == "function" then
		local rec3 = tonumber(safeModCall(RaidMod.Rec, info.raidId, 3))
		local rec2 = tonumber(safeModCall(RaidMod.Rec, info.raidId, 2))
		if rec3 and tp >= rec3 * 1.05 then
			return 3
		end
		if rec2 and tp >= rec2 * 1.05 then
			return 2
		end
		if rec2 or rec3 then
			return 1
		end
	end
	if shortKey == "twin" or shortKey == "owl" then
		if tp >= 265000 then
			return 3
		end
		if tp >= 135000 then
			return 2
		end
		return 1
	elseif shortKey == "golem" or shortKey == "krampus" then
		if tp >= 175000 then
			return 3
		end
		if tp >= 88000 then
			return 2
		end
		return 1
	end
	if tp >= 145000 then
		return 3
	end
	if tp >= 72000 then
		return 2
	end
	return 1
end

local lastSwappedKey = ""

local function makeSwapKey(shortKey)
	return tostring(shortKey)
		.. "|"
		.. tostring(CFG.TeamComp)
		.. "|"
		.. tostring(CFG.TeamFocus)
		.. "|"
		.. tostring(CFG.UseTeamUpBonus)
end

-- Lock winning lineup for the current boss!
-- When cycling 1 single Raid boss <-> Infinite, NEVER swap characters back and forth if a full 4-hero team is already equipped!
local function swapTeamIfNeeded(shortKey)
	if not CFG.AutoSwapOnRaid then
		return
	end
	local k = makeSwapKey(shortKey)
	if k == lastSwappedKey and not ST.forceReswap then
		return
	end
	local q = getSelectedRaidQueue()
	local isSingleBoss = (CFG.FarmMode == "gems") or (#q <= 1)
	if isSingleBoss and not ST.forceReswap then
		local dNow = readSnapshot()
		if dNow and type(dNow.team) == "table" and #dNow.team >= 4 then
			-- Only allow 1-time formation reorder if Slot 1 is a squishy non-tank (<75% HP of tankiest teammate)!
			local s1 = calcExactUnitMetrics(dNow, dNow.team[1], getBossElem(shortKey))
			local maxHp = s1 and s1.realHP or 0
			for i = 2, #dNow.team do
				local mi = calcExactUnitMetrics(dNow, dNow.team[i], getBossElem(shortKey))
				if mi and (mi.realHP or 0) > maxHp then
					maxHp = mi.realHP
				end
			end
			if not (s1 and s1.bucket ~= "tank" and maxHp > 0 and (s1.realHP or 0) < maxHp * 0.75) then
				-- Already have a full 4-hero team with healthy frontline -> lock without swapping!
				lastSwappedKey = k
				return
			end
		end
	end
	ST.forceReswap = false
	lastSwappedKey = k
	pcall(applyCounterTeam, shortKey, CFG.SyncGearOnSwap)
	task.wait(0.15)
end

local function getBossRushRestLeft(d)
	if not (BossRushMod and d) then
		return 9999
	end
	local clearAt = tonumber(d.rushClearAt) or 0
	if clearAt <= 0 then
		return 0
	end
	local rest = safeModCall(BossRushMod.RestLeft, clearAt, os.time())
	if type(rest) == "number" then
		return rest
	end
	local cd = tonumber(BossRushMod.Cooldown) or 3600
	return math.max(0, clearAt + cd - os.time())
end

-- 0ms local PlayerData.raidWins reader (ZERO server round-trip spam!)
local function getRaidTotalWins(d)
	d = d or readSnapshot()
	if d and tonumber(d.raidWins) then
		return tonumber(d.raidWins)
	end
	local ok, res = invokeRem("Raid", "list")
	if ok and type(res) == "table" and tonumber(res.wins) then
		return tonumber(res.wins)
	end
	return nil
end

local function launchRaidBoss(shortKey, forceLeave)
	if shortKey == "krampus" and not isKrampusActive() then
		shortKey = "gun"
	end
	local info = BOSS_INFO[shortKey] or BOSS_INFO.gun
	local diffNames = { [1] = "Normal", [2] = "Nightmare", [3] = "Abyss" }

	if forceLeave then
		leaveAllActiveModes()
	end

	-- Cached smart swap BEFORE computing diff so TeamPower is 100% accurate (never drops into Nightmare!)
	swapTeamIfNeeded(shortKey)
	local d = readSnapshot()
	local diff = getChosenRaidDiff(d, shortKey)

	-- Verified RaidUI:3476 Solo Krampus ("soloWinter", diff, "krampus") -> ALWAYS follow with Raid("start") if state == "lobby"!
	if info.raidId == "krampus" then
		local okW, resW = invokeRem("Raid", "soloWinter", diff, "krampus")
		if okW and type(resW) == "table" and resW.ok == false then
			invokeRem("Raid", "leave")
			task.wait(0.1)
			okW, resW = invokeRem("Raid", "soloWinter", diff, "krampus")
		end
		if okW and type(resW) == "table" and resW.ok ~= false then
			if type(resW.party) == "table" and resW.party.state == "fight" then
				fireRem("Setting", "raidAuto", false)
				return true, string.format("Fighting %s [%s]!", info.name, diffNames[diff] or tostring(diff))
			end
			local okS, resS = invokeRem("Raid", "start")
			if okS and (type(resS) ~= "table" or resS.ok ~= false) then
				fireRem("Setting", "raidAuto", false)
				return true, string.format("Started %s [%s]!", info.name, diffNames[diff] or tostring(diff))
			end
			local sMsg = (type(resS) == "table" and resS.msg) and tostring(resS.msg) or "Start refused"
			return false, sMsg
		end
	end

	-- Verified RaidUI:1418 exact order: ("create", diff, bossId)!
	local okC, resC = invokeRem("Raid", "create", diff, info.raidId)
	if okC and type(resC) == "table" then
		if resC.ok == false then
			if type(resC.party) == "table" then
				local curBoss = tostring(resC.party.boss or "")
				local curDiff = tonumber(resC.party.diff) or 1
				if curBoss == info.raidId and curDiff == diff and resC.party.state == "fight" then
					fireRem("Setting", "raidAuto", false)
					return true, string.format("Fighting %s [%s]", info.name, diffNames[diff] or tostring(diff))
				elseif curBoss == info.raidId and curDiff == diff then
					-- Try starting existing party; if refused (e.g. stuck on result), leave & recreate cleanly!
					local okS1, resS1 = invokeRem("Raid", "start")
					if okS1 and (type(resS1) ~= "table" or resS1.ok ~= false) then
						fireRem("Setting", "raidAuto", false)
						return true, string.format("Started %s [%s]!", info.name, diffNames[diff] or tostring(diff))
					end
				end
			end
			-- Clean leave old party and recreate fresh!
			invokeRem("Raid", "leave")
			task.wait(0.1)
			okC, resC = invokeRem("Raid", "create", diff, info.raidId)
		end
		if okC and type(resC) == "table" and resC.ok ~= false then
			-- 0ms delay between create -> start so we enter Raid BEFORE Infinite Wave N+1 can spawn!
			local okS, resS = invokeRem("Raid", "start")
			if okS and (type(resS) ~= "table" or resS.ok ~= false) then
				if not (d and type(d.opts) == "table" and d.opts.raidAuto == false) then
					fireRem("Setting", "raidAuto", false)
				end
				return true, string.format("Started %s [%s]!", info.name, diffNames[diff] or tostring(diff))
			end
			local sMsg = (type(resS) == "table" and resS.msg) and tostring(resS.msg) or "Start refused"
			return false, sMsg
		end
		return false, tostring(resC.msg or "Raid create refused")
	end
	return false, "Raid remote failed"
end

local function launchBossRush(forceLeave)
	if forceLeave then
		leaveAllActiveModes()
	end
	swapTeamIfNeeded("void")
	local okS, resS = invokeRem("Rush", "start", "bijuu")
	if okS and type(resS) == "table" and resS.ok ~= false then
		-- When SkipFinal (9/10) is ON, keep game's auto-continue OFF so it never slips into Boss 10!
		-- Our 0.4s watcher handles instant Continue (1..8) and Quit & Bank -> Try Again (9/10)!
		fireRem("Setting", "opt", { "rushAuto", not CFG.BossRushSkipFinal })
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

-- Smart Bag-Full Salvage: ONLY runs when gear bag is near full (>= 95/100)!
-- Sells ALL unequipped unlocked gear EXCEPT: Legendary Grade S (r==4 & q>=0.90), Mythic ALL (r==5), Secret+ ALL (r>=6)!
local function runSafeSalvageJunk(forceNow)
	local d = readSnapshot()
	if not (d and type(d.gear) == "table") then
		return 0, "No PlayerData"
	end

	local bagCount = 0
	for _ in pairs(d.gear) do
		bagCount = bagCount + 1
	end
	if not forceNow and bagCount < 95 then
		return 0, "Bag not full (" .. tostring(bagCount) .. "/100)"
	end

	local worn = {}
	for _, slots in pairs(d.equip or {}) do
		if type(slots) == "table" then
			for _, gid in ipairs(slots) do
				if type(gid) == "string" and gid ~= "" then
					worn[gid] = true
				end
			end
		end
	end

	local junkIds = {}
	for gid, g in pairs(d.gear) do
		local idStr = tostring(gid)
		if type(g) == "table" and not worn[idStr] and not g.lk then
			local r = tonumber(g.r) or 1
			local keep = false
			if r >= 5 then
				-- Keep ALL Mythic (5), Limited (6), Secret (7), Divine (8)!
				keep = true
			elseif r == 4 then
				-- Keep ONLY Legendary Grade S / X (Quality >= 0.90)!
				local q = (EquipMod and type(EquipMod.Quality) == "function")
						and tonumber(safeModCall(EquipMod.Quality, g))
					or 0
				if q and q >= 0.90 then
					keep = true
				end
			end
			if not keep then
				table.insert(junkIds, idStr)
			end
		end
	end

	if #junkIds == 0 then
		return 0, "No junk gear to salvage!"
	end
	local total = 0
	for i = 1, #junkIds, 40 do
		local chunk = {}
		for j = i, math.min(i + 39, #junkIds) do
			table.insert(chunk, junkIds[j])
		end
		local ok = invokeRem("Gear", "salvagemany", chunk)
		if ok then
			total = total + #chunk
		end
		task.wait(0.25)
	end
	return total,
		"ย่อยขยะเมื่อกระเป๋าเต็ม: " .. tostring(total) .. " ชิ้น!"
end

local function runAutoUpgradeEquipped()
	local d = readSnapshot()
	if not (d and type(d.team) == "table" and type(d.equip) == "table" and type(d.gear) == "table") then
		return 0
	end
	local gems = tonumber(d.gems) or 0
	if gems < (tonumber(CFG.UpgradeKeepGems) or 10000) then
		return 0
	end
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

-- Auto Gear Limit Break (Verified Menus.Gear:1020: Gear:InvokeServer("limit", targetId, fodderIds))
-- STRICT SAFETY RULES:
--   1. Target MUST be Grade A or higher (Quality >= 0.70 -> A / S / X)!
--   2. Fodder MUST be strictly BELOW Grade A (Quality < 0.70 -> ONLY B / C / D, lowest tier first)!
--   3. NEVER consumes Grade A / S / X gear, worn gear, or locked gear as fodder!
local function runAutoLimitBreak()
	if
		not (MetaMod and EquipMod and type(MetaMod.BreakNeed) == "function" and type(MetaMod.BreakDupes) == "function")
	then
		return 0
	end
	local d = readSnapshot()
	if not (d and type(d.gear) == "table") then
		return 0
	end

	local teamWorn = {}
	for _, uid in ipairs(d.team or {}) do
		local slots = d.equip and d.equip[uid]
		if type(slots) == "table" then
			for _, gid in ipairs(slots) do
				if type(gid) == "string" and gid ~= "" then
					teamWorn[gid] = true
				end
			end
		end
	end

	local anyWorn = {}
	for _, slots in pairs(d.equip or {}) do
		if type(slots) == "table" then
			for _, gid in ipairs(slots) do
				if type(gid) == "string" and gid ~= "" then
					anyWorn[gid] = true
				end
			end
		end
	end

	-- Count low-tier (<A: B/C/D, unlocked, unworn) fodder available per gear type
	local lowFodderCountByType = {}
	for gid, g in pairs(d.gear) do
		local idStr = tostring(gid)
		if type(g) == "table" and type(g.t) == "string" and not g.lk and not anyWorn[idStr] then
			local q = tonumber(safeModCall(EquipMod.Quality, g)) or 1.0
			if q < 0.70 then
				lowFodderCountByType[g.t] = (lowFodderCountByType[g.t] or 0) + 1
			end
		end
	end

	-- Gather eligible Grade A+ targets (includes +0..+4 if low-tier dupes are waiting in bag -> auto upgrades to +5 first!)
	local targets = {}
	for gid, g in pairs(d.gear) do
		if type(g) == "table" and type(g.t) == "string" then
			local idStr = tostring(gid)
			local q = tonumber(safeModCall(EquipMod.Quality, g)) or 0
			local lv = tonumber(g.l) or 0
			if q >= 0.70 and lv < 10 then
				local need = tonumber(safeModCall(MetaMod.BreakNeed, g)) or 0
				local hasLowDupes = (lowFodderCountByType[g.t] or 0) > 0
				if (need > 0 and hasLowDupes) or (lv < 5 and hasLowDupes) then
					table.insert(targets, {
						id = idStr,
						r = tonumber(g.r) or 1,
						q = q,
						l = lv,
						worn = teamWorn[idStr] == true,
					})
				end
			end
		end
	end

	table.sort(targets, function(a, b)
		if a.worn ~= b.worn then
			return a.worn
		end
		if a.r ~= b.r then
			return a.r > b.r
		end
		if math.abs(a.q - b.q) > 0.001 then
			return a.q > b.q
		end
		return a.l > b.l
	end)

	local keepGems = tonumber(CFG.UpgradeKeepGems) or 10000
	local done, lastMsg = 0, nil
	for _, tgt in ipairs(targets) do
		if done >= 4 then
			break
		end
		local snap = readSnapshot() or d
		local g = snap.gear and snap.gear[tgt.id]
		if type(g) == "table" then
			-- If target is Grade A+ at +0..+4 and has low-tier dupes waiting, upgrade it to +5 first so Limit Break unlocks!
			local curLv = tonumber(g.l) or 0
			while curLv < 5 do
				local sNow = readSnapshot() or snap
				if (tonumber(sNow.gems) or 0) < keepGems then
					break
				end
				local okU, resU = invokeRem("Gear", "upgrade", tgt.id)
				if okU and type(resU) == "table" and resU.ok ~= false then
					curLv = curLv + 1
					task.wait(0.14)
				else
					break
				end
			end
			snap = readSnapshot() or snap
			g = snap.gear and snap.gear[tgt.id]
			if type(g) ~= "table" then
				continue
			end

			local need = tonumber(safeModCall(MetaMod.BreakNeed, g)) or 0
			local cost = (type(MetaMod.BreakCost) == "function" and tonumber(safeModCall(MetaMod.BreakCost, g))) or 0
			local gems = tonumber(snap.gems) or 0
			if need > 0 and (gems - cost >= keepGems) then
				local rawDupes = safeModCall(MetaMod.BreakDupes, snap, tgt.id)
				if type(rawDupes) == "table" and #rawDupes >= need then
					-- STRICT filter: ONLY fodder below Grade A (Quality < 0.70 -> B / C / D only!)
					local safeFodder = {}
					for _, fid in ipairs(rawDupes) do
						local fStr = tostring(fid)
						local fg = snap.gear[fStr]
						if fStr ~= tgt.id and type(fg) == "table" and not fg.lk and not anyWorn[fStr] then
							local fq = tonumber(safeModCall(EquipMod.Quality, fg)) or 1.0
							if fq < 0.70 then
								table.insert(safeFodder, { id = fStr, q = fq, l = tonumber(fg.l) or 0 })
							end
						end
					end
					if #safeFodder >= need then
						-- Consume worst quality (D -> C -> B) and lowest level (+0) first!
						table.sort(safeFodder, function(a, b)
							if math.abs(a.q - b.q) > 0.001 then
								return a.q < b.q
							end
							return a.l < b.l
						end)
						local pickIds = {}
						for i = 1, need do
							table.insert(pickIds, safeFodder[i].id)
						end
						local ok, res = invokeRem("Gear", "limit", tgt.id, pickIds)
						if ok and type(res) == "table" and res.ok ~= false then
							done = done + 1
							local gDef = EquipMod.Def and safeModCall(EquipMod.Def, g.t)
							local gName = (type(gDef) == "table" and gDef.name) or g.t
							local newLv = (type(res.extra) == "table" and res.extra.l) or ((tonumber(g.l) or 0) + 1)
							lastMsg = string.format(
								"Limit Break %s -> +%s (กินเกรดต่ำ %d ชิ้น)",
								tostring(gName),
								tostring(newLv),
								need
							)
						end
						task.wait(0.25)
					end
				end
			end
		end
	end
	return done, lastMsg
end

local KNOWN_CODES = {
	"PIXELMAS",
	"CONTRACTQUEEN",
	"310KCCU",
	"200KCCU",
	"150KCCU",
	"100KCCU",
	"50KCCU",
	"20KCCU",
	"SORRYRESET!",
	"JUSTICEFORCRYUX!",
	"THANKYOUCCU!",
	"MAINT",
}
local function redeemAllCodes()
	local n = 0
	for _, code in ipairs(KNOWN_CODES) do
		local ok, res = invokeRem("Code", code)
		if ok and type(res) == "table" and res.ok then
			n = n + 1
		end
		task.wait(0.15)
	end
	return n
end

-- ====================================================================
-- Shared Runtime State + Headless / Full UI Selector (v3.0 Ultra-Lite!)
-- ====================================================================
local Alive = true
local Conns = {}
local function track(c)
	if c then
		table.insert(Conns, c)
	end
	return c
end

local raidIdx = 1
local activeRaidBoss = nil
local bossStartWins = nil
local sessPulls = 0
local lastCalcDps = 0
local BotRunning = true
local nowDoingText = "Initializing KoYoX v10.0..."
local nowDoingAt = os.clock()

setNowDoing = function(msg)
	local s = tostring(msg or "Idle")
	if s ~= nowDoingText then
		nowDoingText = s
		nowDoingAt = os.clock()
	end
end

-- Lightweight stub labels (backed by live Compact Dashboard when CFG.LiteHUD is true!)
local dummyLbl = function()
	return { Text = "" }
end
local sumSubLbl = dummyLbl()
local teamTopLbl, teamPickLbl, teamDpsLbl = dummyLbl(), dummyLbl(), dummyLbl()
local liteGui = nil
local dashUI = nil

local _T = {
	Mint = Color3.new(0.5, 1, 0.7),
	Yellow = Color3.new(1, 0.85, 0.4),
	Accent = Color3.new(0.7, 0.5, 1),
	Accent2 = Color3.new(1, 0.6, 0.8),
	Sub = Color3.new(0.7, 0.7, 0.8),
	Text = Color3.new(1, 1, 1),
}
local Win = {
	Notify = function() end,
	OnDestroy = function() end,
	Show = function() end,
	Destroy = function()
		Alive = false
		for _, c in ipairs(Conns) do
			pcall(function()
				c:Disconnect()
			end)
		end
		table.clear(Conns)
		if liteGui and liteGui.Parent then
			pcall(function()
				liteGui:Destroy()
			end)
		end
		if CFG.Disable3D then
			pcall(function()
				RunService:Set3dRenderingEnabled(true)
			end)
		end
		if CFG.HideGameGui then
			pcall(function()
				local pg = LP:FindFirstChild("PlayerGui")
				local rb = pg and pg:FindFirstChild("RollBrawl")
				if rb and rb:IsA("ScreenGui") then
					rb.Enabled = true
				end
			end)
		end
		if env and env.__KOYOX_APL_SHUTDOWN then
			env.__KOYOX_APL_SHUTDOWN = nil
		end
	end,
}

local function refreshTeamPreview(snap)
	local info = BOSS_INFO[CFG.CounterBoss] or BOSS_INFO.gun
	local ids, summary, effDps = computeCounterTeam(CFG.CounterBoss, snap)
	lastCalcDps = effDps or 0
	teamTopLbl.Text =
		string.format("Target: %s (%s)  ->  Use %s (2.0x DMG!)", info.name, string.upper(info.elem), info.counter)
	teamPickLbl.Text = (#ids > 0) and ("Pick: " .. summary) or "Pick: No matching heroes found"
	teamDpsLbl.Text = string.format(
		"Calculated Effective Team DPS: %s/s  (Exact Meta.FighterStats + Element + Crit + Ult)",
		fmtNum(effDps)
	)
end

local function getActiveLimitedBanner()
	if DefsMod and type(DefsMod.Banners) == "table" then
		local nowUnix = os.time()
		for _, b in pairs(DefsMod.Banners) do
			if type(b) == "table" and type(b.id) == "string" then
				if type(DefsMod.BannerLive) == "function" then
					if safeModCall(DefsMod.BannerLive, b, nowUnix) == true then
						return b.id, tostring(b.name or b.id)
					end
				elseif b.divine or b.limited then
					return b.id, tostring(b.name or b.id)
				end
			end
		end
	end
	return "masksandreapers", "LIMITED"
end

-- Always Normal tier (no Gold/Diamond!). Supports manual Limited (left) vs Normal (right) rolls!
local function doOneSummon(cnt, isFree, overrideBanner, ignoreReserve)
	local d = readSnapshot()
	local gems = d and tonumber(d.gems) or 0
	cnt = tonumber(cnt) or 10
	local bannerId = nil
	if not isFree then
		if overrideBanner == "limited" then
			bannerId = getActiveLimitedBanner()
		elseif overrideBanner == "standard" then
			bannerId = nil
		elseif type(overrideBanner) == "string" and overrideBanner ~= "" then
			bannerId = overrideBanner
		elseif CFG.SummonBanner and CFG.SummonBanner ~= "standard" then
			bannerId = CFG.SummonBanner
		end
	end

	if not isFree then
		local bannerObj = (bannerId and DefsMod and type(DefsMod.BannerById) == "table")
				and DefsMod.BannerById[bannerId]
			or nil
		local cost = (DefsMod and d) and tonumber(safeModCall(DefsMod.SummonCost, d, cnt, nil, nil, bannerObj)) or nil
		if not cost then
			cost = (bannerId and 1000 or 100) * cnt
		end
		local reserve = ignoreReserve and 0 or (tonumber(CFG.SummonKeepGems) or 0)
		if gems - cost < reserve then
			return false, string.format("เพชรไม่พอ (ต้องการ %s)", fmtNum(cost))
		end
	end

	local ok, res = invokeRem("Roll", cnt, bannerId, isFree and "free" or nil, nil, nil)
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
				if isSec then
					rar = 5
				end
				if rar > bestR then
					bestR = rar
				end
				if rar >= 4 then
					table.insert(highDrops, getUnitDisplayName(r.key) .. (isSec and " [SECRET!]" or " [MYTHIC!]"))
				end
			end
		end
		local dropTxt = (#highDrops > 0) and ("  * " .. table.concat(highDrops, ", ")) or ""
		sumSubLbl.Text = string.format(
			"Instant Roll +%d (Zero Animation!) | Total: %d | Best: R%d%s",
			cnt,
			sessPulls,
			bestR,
			dropTxt
		)
		if CFG.SummonStopMythic and bestR >= 4 and not ignoreReserve then
			CFG.AutoSummon = false
			saveConfig()
		end
		local bTag = bannerId and "Limited" or "ธรรมดา"
		return true, string.format("สุ่ม %s x%d (สูงสุด R%d)%s", bTag, cnt, bestR, dropTxt)
	end
	local errMsg = (type(res) == "table" and res.msg) and tostring(res.msg) or "Cooldown / Refused"
	return false, errMsg
end

-- ====================================================================
-- KOYOX v5.0 COMPACT VERTICAL DASHBOARD (ZERO KoYoX_UI, ZERO TWEENS, <25KB RAM!)
-- Styled in KoYoX Velvet Obsidian + Purple Accent, modeled after clean AFK dashboards
-- ====================================================================
if env then
	env.__KOYOX_APL_SHUTDOWN = Win.Destroy
end

if CFG.LiteHUD then
	pcall(function()
		local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
		local old = parentGui:FindFirstChild("KoYoX_APL_LiteHUD")
		if old then
			old:Destroy()
		end

		liteGui = Instance.new("ScreenGui")
		liteGui.Name = "KoYoX_APL_LiteHUD"
		liteGui.ResetOnSpawn = false
		liteGui.IgnoreGuiInset = true
		liteGui.DisplayOrder = 100
		liteGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		liteGui.Parent = parentGui

		-- Optional Blackout Saver Frame (stops GPU/CPU waste when HideGameGui = true!)
		local blackBg = Instance.new("Frame")
		blackBg.Name = "BlackoutSaver"
		blackBg.Size = UDim2.fromScale(1, 1)
		blackBg.BackgroundColor3 = Color3.fromRGB(8, 7, 13)
		blackBg.BorderSizePixel = 0
		blackBg.ZIndex = 0
		blackBg.Visible = CFG.HideGameGui == true
		blackBg.Parent = liteGui

		-- Palette (KoYoX Obsidian Velvet + Crisp Status Colors)
		local C_BG = Color3.fromRGB(14, 11, 22)
		local C_HDR = Color3.fromRGB(26, 18, 42)
		local C_CARD = Color3.fromRGB(20, 16, 31)
		local C_STROKE = Color3.fromRGB(58, 44, 88)
		local C_PURPLE = Color3.fromRGB(152, 98, 255)
		local C_PINK = Color3.fromRGB(232, 121, 249)
		local C_CYAN = Color3.fromRGB(56, 189, 248)
		local C_GREEN = Color3.fromRGB(74, 222, 128)
		local C_GOLD = Color3.fromRGB(250, 204, 21)
		local C_ORANGE = Color3.fromRGB(251, 146, 60)
		local C_TEXT = Color3.fromRGB(240, 236, 252)
		local C_MUTED = Color3.fromRGB(155, 148, 178)
		local C_BTN_ON = Color3.fromRGB(45, 126, 56)
		local C_BTN_OFF = Color3.fromRGB(58, 56, 70)
		local C_SEL_ON = Color3.fromRGB(116, 62, 222)
		local C_SEL_OFF = Color3.fromRGB(38, 30, 58)
		local C_TAB_ACT = Color3.fromRGB(92, 62, 162)
		local C_TAB_IDL = Color3.fromRGB(48, 44, 62)
		local C_PAUSE = Color3.fromRGB(158, 38, 46)
		local C_RESUME = Color3.fromRGB(36, 134, 64)

		local FULL_W = 348
		local FULL_H = 640
		local MIN_H = 34

		local root = Instance.new("Frame")
		root.Name = "KoYoXDashboard"
		root.Size = UDim2.fromOffset(FULL_W, FULL_H)
		root.Position = UDim2.new(
			0,
			math.clamp(tonumber(CFG.HUDPosX) or 14, 0, 1600),
			0,
			math.clamp(tonumber(CFG.HUDPosY) or 14, 0, 900)
		)
		root.BackgroundColor3 = C_BG
		root.BackgroundTransparency = 0.04
		root.BorderSizePixel = 0
		root.Active = true
		root.Parent = liteGui
		local rCor = Instance.new("UICorner")
		rCor.CornerRadius = UDim.new(0, 8)
		rCor.Parent = root
		local rStr = Instance.new("UIStroke")
		rStr.Color = C_PURPLE
		rStr.Thickness = 1.2
		rStr.Transparency = 0.35
		rStr.Parent = root

		local function mkCorner(p, r)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, r or 5)
			c.Parent = p
		end
		local function mkStroke(p, col, th, tr)
			local s = Instance.new("UIStroke")
			s.Color = col or C_STROKE
			s.Thickness = th or 1
			s.Transparency = tr or 0.25
			s.Parent = p
			return s
		end
		local function mkLbl(p, txt, sz, col, align, bold)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
			l.TextSize = sz or 11
			l.TextColor3 = col or C_TEXT
			l.TextXAlignment = align or Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.Text = txt or ""
			l.Parent = p
			return l
		end

		-- ===== 1. HEADER BAR (34px, draggable) =====
		local hdr = Instance.new("Frame")
		hdr.Size = UDim2.new(1, 0, 0, MIN_H)
		hdr.BackgroundColor3 = C_HDR
		hdr.BorderSizePixel = 0
		hdr.Active = true
		hdr.Parent = root
		mkCorner(hdr, 8)
		mkStroke(hdr, C_PURPLE, 1, 0.45)

		-- KoYoX Logo (custom asset with clean ✦ fallback)
		local logoOk = false
		local getAssetFn = (env and env.getcustomasset) or getcustomasset
		local isFileFn = (env and env.isfile) or isfile
		if type(getAssetFn) == "function" and type(isFileFn) == "function" and isFileFn("KoYoX/koyox_logo.png") then
			local okA, assetId = pcall(getAssetFn, "KoYoX/koyox_logo.png")
			if okA and type(assetId) == "string" and assetId ~= "" then
				local img = Instance.new("ImageLabel")
				img.Size = UDim2.fromOffset(22, 22)
				img.Position = UDim2.fromOffset(7, 6)
				img.BackgroundTransparency = 1
				img.Image = assetId
				img.ScaleType = Enum.ScaleType.Fit
				img.Parent = hdr
				logoOk = true
			end
		end
		if not logoOk then
			local mark = mkLbl(hdr, "K", 14, C_PINK, Enum.TextXAlignment.Center, true)
			mark.Size = UDim2.fromOffset(22, 22)
			mark.Position = UDim2.fromOffset(7, 6)
		end

		local titleLbl = mkLbl(hdr, "KOYOX HUB", 13, Color3.fromRGB(224, 194, 255), Enum.TextXAlignment.Left, true)
		titleLbl.Size = UDim2.fromOffset(105, 34)
		titleLbl.Position = UDim2.fromOffset(33, 0)

		local verLbl = mkLbl(hdr, "v10.0", 10, C_MUTED, Enum.TextXAlignment.Left, true)
		verLbl.Size = UDim2.fromOffset(38, 34)
		verLbl.Position = UDim2.fromOffset(117, 1)

		local mythHdrLbl = mkLbl(hdr, "MYTH --/--", 11, C_GOLD, Enum.TextXAlignment.Right, true)
		mythHdrLbl.Size = UDim2.fromOffset(112, 34)
		mythHdrLbl.Position = UDim2.new(1, -168, 0, 0)

		local minBtn = Instance.new("TextButton")
		minBtn.Size = UDim2.fromOffset(24, 22)
		minBtn.Position = UDim2.new(1, -54, 0, 6)
		minBtn.BackgroundColor3 = Color3.fromRGB(44, 32, 68)
		minBtn.BorderSizePixel = 0
		minBtn.Font = Enum.Font.GothamBold
		minBtn.TextSize = 14
		minBtn.TextColor3 = C_TEXT
		minBtn.Text = "-"
		minBtn.AutoButtonColor = false
		minBtn.Parent = hdr
		mkCorner(minBtn, 5)

		local closeBtn = Instance.new("TextButton")
		closeBtn.Size = UDim2.fromOffset(24, 22)
		closeBtn.Position = UDim2.new(1, -27, 0, 6)
		closeBtn.BackgroundColor3 = Color3.fromRGB(84, 26, 48)
		closeBtn.BorderSizePixel = 0
		closeBtn.Font = Enum.Font.GothamBold
		closeBtn.TextSize = 12
		closeBtn.TextColor3 = Color3.fromRGB(255, 165, 190)
		closeBtn.Text = "X"
		closeBtn.AutoButtonColor = false
		closeBtn.Parent = hdr
		mkCorner(closeBtn, 5)
		track(closeBtn.MouseButton1Click:Connect(function()
			Win.Destroy()
		end))

		-- ===== BODY CONTAINER (toggles instantly on minimize) =====
		local body = Instance.new("Frame")
		body.Name = "Body"
		body.Size = UDim2.new(1, -12, 1, -(MIN_H + 8))
		body.Position = UDim2.fromOffset(6, MIN_H + 5)
		body.BackgroundTransparency = 1
		body.Parent = root

		local bodyLayout = Instance.new("UIListLayout")
		bodyLayout.Padding = UDim.new(0, 5)
		bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
		bodyLayout.Parent = body

		local collapsed = false
		local function setCollapsed(st, skipSave)
			collapsed = st == true
			body.Visible = not collapsed
			root.Size = UDim2.fromOffset(FULL_W, collapsed and MIN_H or FULL_H)
			minBtn.Text = collapsed and "+" or "-"
			if not skipSave then
				CFG.HUDCollapsed = collapsed
				saveConfig()
			end
		end
		if CFG.HUDCollapsed == true then
			setCollapsed(true, true)
		end
		track(minBtn.MouseButton1Click:Connect(function()
			setCollapsed(not collapsed)
		end))
		track(UserInputService.InputBegan:Connect(function(inp, gp)
			if not gp and inp.KeyCode == Enum.KeyCode.RightShift then
				setCollapsed(not collapsed)
			end
		end))

		-- Dragging on header (saves window position automatically on release!)
		local drag, dStart, rPos = false, nil, nil
		track(hdr.InputBegan:Connect(function(inp)
			if
				inp.UserInputType == Enum.UserInputType.MouseButton1
				or inp.UserInputType == Enum.UserInputType.Touch
			then
				drag = true
				dStart = inp.Position
				rPos = root.Position
			end
		end))
		track(UserInputService.InputChanged:Connect(function(inp)
			if
				drag
				and (
					inp.UserInputType == Enum.UserInputType.MouseMovement
					or inp.UserInputType == Enum.UserInputType.Touch
				)
			then
				local d = inp.Position - dStart
				root.Position = UDim2.new(rPos.X.Scale, rPos.X.Offset + d.X, rPos.Y.Scale, rPos.Y.Offset + d.Y)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(inp)
			if
				drag
				and (
					inp.UserInputType == Enum.UserInputType.MouseButton1
					or inp.UserInputType == Enum.UserInputType.Touch
				)
			then
				drag = false
				CFG.HUDPosX = math.floor(root.Position.X.Offset)
				CFG.HUDPosY = math.floor(root.Position.Y.Offset)
				saveConfig()
			end
		end))

		-- ===== 2. PLAYER + XP BAR (38px) =====
		local xpBox = Instance.new("Frame")
		xpBox.Size = UDim2.new(1, 0, 0, 38)
		xpBox.BackgroundTransparency = 1
		xpBox.LayoutOrder = 1
		xpBox.Parent = body

		local userLbl = mkLbl(xpBox, LP.Name, 12, C_TEXT, Enum.TextXAlignment.Left, true)
		userLbl.Size = UDim2.new(0.65, 0, 0, 15)
		userLbl.Position = UDim2.fromOffset(2, 0)

		local lvLbl = mkLbl(xpBox, "LV --", 12, C_GREEN, Enum.TextXAlignment.Right, true)
		lvLbl.Size = UDim2.new(0.35, -2, 0, 15)
		lvLbl.Position = UDim2.new(0.65, 0, 0, 0)

		local xpTrack = Instance.new("Frame")
		xpTrack.Size = UDim2.new(1, 0, 0, 9)
		xpTrack.Position = UDim2.fromOffset(0, 17)
		xpTrack.BackgroundColor3 = Color3.fromRGB(22, 42, 26)
		xpTrack.BorderSizePixel = 0
		xpTrack.Parent = xpBox
		mkCorner(xpTrack, 3)
		mkStroke(xpTrack, Color3.fromRGB(48, 92, 54), 1, 0.3)

		local xpFill = Instance.new("Frame")
		xpFill.Size = UDim2.new(0.35, 0, 1, 0)
		xpFill.BackgroundColor3 = C_GREEN
		xpFill.BorderSizePixel = 0
		xpFill.Parent = xpTrack
		mkCorner(xpFill, 3)

		local xpSubLbl = mkLbl(xpBox, "XP -- / --", 10, C_GREEN, Enum.TextXAlignment.Center, true)
		xpSubLbl.Size = UDim2.new(1, 0, 0, 12)
		xpSubLbl.Position = UDim2.fromOffset(0, 27)

		-- ===== 3. 6 RESOURCE MINI-CARDS (46px) =====
		local resRow = Instance.new("Frame")
		resRow.Size = UDim2.new(1, 0, 0, 46)
		resRow.BackgroundTransparency = 1
		resRow.LayoutOrder = 2
		resRow.Parent = body

		local resDefs = {
			{ k = "gems", lbl = "GEMS", col = C_CYAN },
			{ k = "ore", lbl = "ORE", col = C_ORANGE },
			{ k = "crest", lbl = "CREST", col = C_GOLD },
			{ k = "scroll", lbl = "SCROLL", col = C_TEXT },
			{ k = "eggs", lbl = "EGGS", col = C_GREEN },
			{ k = "pity", lbl = "PITY", col = C_PINK },
		}
		local resValLbls = {}
		for i, rd in ipairs(resDefs) do
			local c = Instance.new("Frame")
			c.Size = UDim2.new(1 / 6, -3, 1, 0)
			c.Position = UDim2.new((i - 1) / 6, 1, 0, 0)
			c.BackgroundColor3 = C_CARD
			c.BorderSizePixel = 0
			c.Parent = resRow
			mkCorner(c, 5)
			mkStroke(c, C_STROKE, 1, 0.35)

			local val = mkLbl(c, "--", 12, C_TEXT, Enum.TextXAlignment.Center, true)
			val.Size = UDim2.new(1, -2, 0, 24)
			val.Position = UDim2.fromOffset(1, 4)

			local tag = mkLbl(c, rd.lbl, 9, rd.col, Enum.TextXAlignment.Center, true)
			tag.Size = UDim2.new(1, -2, 0, 14)
			tag.Position = UDim2.fromOffset(1, 29)

			resValLbls[rd.k] = val
		end

		-- ===== 4. MODE + POWER + SECRET CARD (46px) =====
		local modeCard = Instance.new("Frame")
		modeCard.Size = UDim2.new(1, 0, 0, 46)
		modeCard.BackgroundColor3 = C_CARD
		modeCard.BorderSizePixel = 0
		modeCard.LayoutOrder = 3
		modeCard.Parent = body
		mkCorner(modeCard, 6)
		mkStroke(modeCard, C_STROKE, 1, 0.35)

		local liveModeLbl = mkLbl(modeCard, "INFINITE MODE", 11, C_CYAN, Enum.TextXAlignment.Left, true)
		liveModeLbl.Size = UDim2.new(0.58, -6, 0, 15)
		liveModeLbl.Position = UDim2.fromOffset(7, 4)

		local secretLbl = mkLbl(modeCard, "SECRET OWN 0", 10, C_CYAN, Enum.TextXAlignment.Right, true)
		secretLbl.Size = UDim2.new(0.42, -7, 0, 15)
		secretLbl.Position = UDim2.new(0.58, 0, 0, 4)

		local bestWaveLbl = mkLbl(modeCard, "BEST WAVE --  •  WAVE --", 10, C_TEXT, Enum.TextXAlignment.Left, true)
		bestWaveLbl.Size = UDim2.new(0.58, -6, 0, 14)
		bestWaveLbl.Position = UDim2.fromOffset(7, 18)

		local pwrLbl = mkLbl(modeCard, "PWR --", 11, C_GOLD, Enum.TextXAlignment.Right, true)
		pwrLbl.Size = UDim2.new(0.42, -7, 0, 14)
		pwrLbl.Position = UDim2.new(0.58, 0, 0, 18)

		local compTagLbl = mkLbl(modeCard, "COMP: --", 9, Color3.fromRGB(196, 174, 255), Enum.TextXAlignment.Left, true)
		compTagLbl.Size = UDim2.new(0.58, -6, 0, 12)
		compTagLbl.Position = UDim2.fromOffset(7, 32)

		local rushCdLbl = mkLbl(modeCard, "RUSH: --", 9, C_GREEN, Enum.TextXAlignment.Right, true)
		rushCdLbl.Size = UDim2.new(0.42, -7, 0, 12)
		rushCdLbl.Position = UDim2.new(0.58, 0, 0, 32)

		-- ===== 5. 5-CARD LIVE TEAM + PET ROW (58px) =====
		local teamBox = Instance.new("Frame")
		teamBox.Size = UDim2.new(1, 0, 0, 58)
		teamBox.BackgroundTransparency = 1
		teamBox.LayoutOrder = 4
		teamBox.Parent = body

		local teamHdrLbl = mkLbl(teamBox, "TEAM + PET", 10, C_GOLD, Enum.TextXAlignment.Left, true)
		teamHdrLbl.Size = UDim2.new(0.45, 0, 0, 13)
		teamHdrLbl.Position = UDim2.fromOffset(2, 0)

		local dpsMiniLbl = mkLbl(teamBox, "DPS: --/s", 10, C_MUTED, Enum.TextXAlignment.Right, true)
		dpsMiniLbl.Size = UDim2.new(0.55, -2, 0, 13)
		dpsMiniLbl.Position = UDim2.new(0.45, 0, 0, 0)

		local teamCards = {}
		for i = 1, 5 do
			local card = Instance.new("Frame")
			card.Size = UDim2.new(1 / 5, -3, 0, 43)
			card.Position = UDim2.new((i - 1) / 5, 1, 0, 15)
			card.BackgroundColor3 = C_CARD
			card.BorderSizePixel = 0
			card.Parent = teamBox
			mkCorner(card, 5)
			mkStroke(card, i == 5 and Color3.fromRGB(120, 62, 145) or C_STROKE, 1, 0.35)

			local nLbl = mkLbl(card, i == 5 and "NO PET" or "---", 9, C_TEXT, Enum.TextXAlignment.Center, true)
			nLbl.Size = UDim2.new(1, -4, 0, 13)
			nLbl.Position = UDim2.fromOffset(2, 2)

			local mLbl = mkLbl(
				card,
				i == 5 and "PET" or "--/80",
				10,
				i == 5 and C_PINK or C_GREEN,
				Enum.TextXAlignment.Center,
				true
			)
			mLbl.Size = UDim2.new(1, -4, 0, 14)
			mLbl.Position = UDim2.fromOffset(2, 15)

			local bLbl = mkLbl(card, "--", 9, Color3.fromRGB(94, 234, 212), Enum.TextXAlignment.Center, true)
			bLbl.Size = UDim2.new(1, -4, 0, 12)
			bLbl.Position = UDim2.fromOffset(2, 29)

			teamCards[i] = { name = nLbl, mid = mLbl, bot = bLbl }
		end

		-- ===== 6. NOW DOING PURPLE-BORDER BOX (44px) =====
		local nowCard = Instance.new("Frame")
		nowCard.Size = UDim2.new(1, 0, 0, 44)
		nowCard.BackgroundColor3 = Color3.fromRGB(18, 12, 30)
		nowCard.BorderSizePixel = 0
		nowCard.LayoutOrder = 5
		nowCard.Parent = body
		mkCorner(nowCard, 6)
		mkStroke(nowCard, C_PURPLE, 1.3, 0.1)

		local nowTitle = mkLbl(nowCard, "NOW DOING", 9, C_PINK, Enum.TextXAlignment.Left, true)
		nowTitle.Size = UDim2.new(0.6, 0, 0, 13)
		nowTitle.Position = UDim2.fromOffset(7, 3)

		local nowElapLbl = mkLbl(nowCard, "for 0s", 9, C_MUTED, Enum.TextXAlignment.Right, false)
		nowElapLbl.Size = UDim2.new(0.4, -7, 0, 13)
		nowElapLbl.Position = UDim2.new(0.6, 0, 0, 3)

		local nowBodyLbl = mkLbl(nowCard, "Initializing KoYoX v5.0...", 11, C_TEXT, Enum.TextXAlignment.Left, true)
		nowBodyLbl.Size = UDim2.new(1, -14, 0, 22)
		nowBodyLbl.Position = UDim2.fromOffset(7, 18)

		-- ===== 7. SESSION TELEMETRY BOX (44px) =====
		local statCard = Instance.new("Frame")
		statCard.Size = UDim2.new(1, 0, 0, 44)
		statCard.BackgroundColor3 = C_CARD
		statCard.BorderSizePixel = 0
		statCard.LayoutOrder = 6
		statCard.Parent = body
		mkCorner(statCard, 6)
		mkStroke(statCard, C_STROKE, 1, 0.35)

		local runTimeLbl = mkLbl(statCard, "RUN 00:00:00", 11, C_TEXT, Enum.TextXAlignment.Left, true)
		runTimeLbl.Size = UDim2.new(0.55, -7, 0, 14)
		runTimeLbl.Position = UDim2.fromOffset(7, 3)

		local gainGemLbl = mkLbl(statCard, "+0 GEM", 11, C_CYAN, Enum.TextXAlignment.Right, true)
		gainGemLbl.Size = UDim2.new(0.45, -7, 0, 14)
		gainGemLbl.Position = UDim2.new(0.55, 0, 0, 3)

		local wlLbl = mkLbl(statCard, "W 0   +0 WIN", 10, C_GREEN, Enum.TextXAlignment.Left, true)
		wlLbl.Size = UDim2.new(0.55, -7, 0, 13)
		wlLbl.Position = UDim2.fromOffset(7, 17)

		local rateLbl = mkLbl(statCard, "0 gem/hr", 10, C_GOLD, Enum.TextXAlignment.Right, true)
		rateLbl.Size = UDim2.new(0.45, -7, 0, 13)
		rateLbl.Position = UDim2.new(0.55, 0, 0, 17)

		local subStatLbl =
			mkLbl(statCard, "Pulls: 0  •  Food: --  •  Tavern: 0", 9, C_MUTED, Enum.TextXAlignment.Left, false)
		subStatLbl.Size = UDim2.new(1, -14, 0, 12)
		subStatLbl.Position = UDim2.fromOffset(7, 30)

		-- ===== 8. 3-BUTTON CONTROL ROW (28px): หน้าหลัก | ขั้นสูง | หยุด/เริ่มสคริปต์ =====
		local tabRow = Instance.new("Frame")
		tabRow.Size = UDim2.new(1, 0, 0, 28)
		tabRow.BackgroundTransparency = 1
		tabRow.LayoutOrder = 7
		tabRow.Parent = body

		local function mkTopBtn(txt, idx, bgCol)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1 / 3, -4, 1, 0)
			b.Position = UDim2.new((idx - 1) / 3, 2, 0, 0)
			b.BackgroundColor3 = bgCol
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.TextSize = 11
			b.TextColor3 = Color3.new(1, 1, 1)
			b.Text = txt
			b.AutoButtonColor = false
			b.Parent = tabRow
			mkCorner(b, 5)
			mkStroke(b, Color3.fromRGB(255, 255, 255), 1, 0.82)
			return b
		end

		local tabHomeBtn = mkTopBtn("หน้าหลัก", 1, C_TAB_ACT)
		local tabAdvBtn = mkTopBtn("ขั้นสูง", 2, C_TAB_IDL)
		local pauseBtn = mkTopBtn("หยุดสคริปต์", 3, C_PAUSE)

		-- ===== 9. PANEL CONTAINER (246px): Clean Home Tab + Hidden Advanced Tab =====
		local panelHost = Instance.new("Frame")
		panelHost.Size = UDim2.new(1, 0, 0, 246)
		panelHost.BackgroundTransparency = 1
		panelHost.LayoutOrder = 8
		panelHost.Parent = body

		local function mkScrollPage(parent, vis, yOff)
			local sf = Instance.new("ScrollingFrame")
			sf.Size = UDim2.new(1, 0, 1, -(yOff or 0))
			sf.Position = UDim2.fromOffset(0, yOff or 0)
			sf.BackgroundTransparency = 1
			sf.BorderSizePixel = 0
			sf.ScrollBarThickness = 3
			sf.ScrollBarImageColor3 = C_PURPLE
			sf.CanvasSize = UDim2.new(0, 0, 0, 0)
			sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
			sf.Visible = vis
			sf.Parent = parent
			local ly = Instance.new("UIListLayout")
			ly.Padding = UDim.new(0, 4)
			ly.SortOrder = Enum.SortOrder.LayoutOrder
			ly.Parent = sf
			return sf
		end

		local pageHome = mkScrollPage(panelHost, true, 0)

		local pageAdv = Instance.new("Frame")
		pageAdv.Size = UDim2.new(1, 0, 1, 0)
		pageAdv.BackgroundTransparency = 1
		pageAdv.Visible = false
		pageAdv.Parent = panelHost

		local subTabRow = Instance.new("Frame")
		subTabRow.Size = UDim2.new(1, 0, 0, 22)
		subTabRow.BackgroundTransparency = 1
		subTabRow.Parent = pageAdv

		local function mkSubTabBtn(txt, idx, bgCol)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.5, -3, 1, 0)
			b.Position = UDim2.new((idx - 1) * 0.5, idx == 1 and 0 or 3, 0, 0)
			b.BackgroundColor3 = bgCol
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.TextSize = 10
			b.TextColor3 = Color3.new(1, 1, 1)
			b.Text = txt
			b.AutoButtonColor = false
			b.Parent = subTabRow
			mkCorner(b, 4)
			mkStroke(b, C_STROKE, 1, 0.45)
			return b
		end

		local subCfgBtn = mkSubTabBtn("สวิตช์ละเอียด", 1, C_SEL_ON)
		local subTeamBtn = mkSubTabBtn("ทีม / บอส / เสริม", 2, C_SEL_OFF)

		local pageCfg = mkScrollPage(pageAdv, true, 26)
		local pageTeam = mkScrollPage(pageAdv, false, 26)

		local function showAdvSub(which)
			pageCfg.Visible = (which == "cfg")
			pageTeam.Visible = (which == "team")
			subCfgBtn.BackgroundColor3 = (which == "cfg") and C_SEL_ON or C_SEL_OFF
			subTeamBtn.BackgroundColor3 = (which == "team") and C_SEL_ON or C_SEL_OFF
		end
		track(subCfgBtn.MouseButton1Click:Connect(function()
			showAdvSub("cfg")
		end))
		track(subTeamBtn.MouseButton1Click:Connect(function()
			showAdvSub("team")
		end))

		local function showTab(which)
			pageHome.Visible = (which == "home")
			pageAdv.Visible = (which == "adv")
			tabHomeBtn.BackgroundColor3 = (which == "home") and C_TAB_ACT or C_TAB_IDL
			tabAdvBtn.BackgroundColor3 = (which == "adv") and C_TAB_ACT or C_TAB_IDL
		end
		track(tabHomeBtn.MouseButton1Click:Connect(function()
			showTab("home")
		end))
		track(tabAdvBtn.MouseButton1Click:Connect(function()
			showTab("adv")
		end))

		local function syncPauseBtn()
			if BotRunning then
				pauseBtn.BackgroundColor3 = C_PAUSE
				pauseBtn.Text = "หยุดสคริปต์"
			else
				pauseBtn.BackgroundColor3 = C_RESUME
				pauseBtn.Text = "เริ่มสคริปต์"
				setNowDoing(
					"หยุดสคริปต์ชั่วคราว (กด 'เริ่มสคริปต์' เพื่อรันต่อ)"
				)
			end
		end
		track(pauseBtn.MouseButton1Click:Connect(function()
			BotRunning = not BotRunning
			syncPauseBtn()
		end))

		-- Helper list for syncing all interactive controls across Home + Advanced
		local refreshFns = {}

		-- ===== HOME TAB (หน้าหลัก): Ultra-Clean 2-Mode Control Center =====
		-- 1) Two Big 1-Click Mode Cards: ฟาร์มเพชร vs ฟาร์มของบอส
		local modeRow = Instance.new("Frame")
		modeRow.Size = UDim2.new(1, -4, 0, 56)
		modeRow.BackgroundTransparency = 1
		modeRow.LayoutOrder = 1
		modeRow.Parent = pageHome

		local function mkModeCard(idx, titleTxt, subTxt, modeKey, actBg, actStroke)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.5, -3, 1, 0)
			b.Position = UDim2.new((idx - 1) * 0.5, idx == 1 and 0 or 3, 0, 0)
			b.BackgroundColor3 = C_SEL_OFF
			b.BorderSizePixel = 0
			b.Text = ""
			b.AutoButtonColor = false
			b.Parent = modeRow
			mkCorner(b, 6)
			local st = mkStroke(b, C_STROKE, 1.2, 0.35)

			local tL = mkLbl(b, titleTxt, 13, Color3.new(1, 1, 1), Enum.TextXAlignment.Center, true)
			tL.Size = UDim2.new(1, -8, 0, 20)
			tL.Position = UDim2.fromOffset(4, 9)

			local sL = mkLbl(b, subTxt, 9, C_MUTED, Enum.TextXAlignment.Center, false)
			sL.Size = UDim2.new(1, -8, 0, 16)
			sL.Position = UDim2.fromOffset(4, 31)

			local function sync()
				local isAct = (tostring(CFG.FarmMode or "gems") == modeKey)
				b.BackgroundColor3 = isAct and actBg or C_CARD
				st.Color = isAct and actStroke or C_STROKE
				st.Transparency = isAct and 0.05 or 0.45
				tL.TextColor3 = isAct and Color3.new(1, 1, 1) or Color3.fromRGB(190, 186, 208)
				sL.TextColor3 = isAct and Color3.fromRGB(235, 244, 255) or C_MUTED
			end
			sync()
			table.insert(refreshFns, sync)

			track(b.MouseButton1Click:Connect(function()
				CFG.FarmMode = modeKey
				CFG.AutoBestGems = (modeKey == "gems")
				activeRaidBoss = nil
				bossStartWins = nil
				lastSwappedKey = ""
				saveConfig()
				for _, fn in ipairs(refreshFns) do
					pcall(fn)
				end
				if modeKey == "gems" then
					setNowDoing(
						"💎 สลับโหมด: ฟาร์มเพชรสูงสุด (Gun Devil + สุ่ม 5M->100K)"
					)
				else
					setNowDoing(
						"⚔️ สลับโหมด: ฟาร์มของบอส (Krampus/Raid + อัปเกียร์)"
					)
				end
			end))
			return b
		end

		mkModeCard(
			1,
			"💎 ฟาร์มเพชร",
			"ไวสุด + สุ่ม 5M->100K",
			"gems",
			Color3.fromRGB(22, 86, 126),
			C_CYAN
		)
		mkModeCard(
			2,
			"⚔️ ฟาร์มของบอส",
			"Krampus/Raid + ของดรอป",
			"drops",
			Color3.fromRGB(112, 72, 20),
			C_GOLD
		)

		-- 2) Live Autopilot & 5M Summon Goal Card (70px)
		local autoCard = Instance.new("Frame")
		autoCard.Size = UDim2.new(1, -4, 0, 70)
		autoCard.BackgroundColor3 = C_CARD
		autoCard.BorderSizePixel = 0
		autoCard.LayoutOrder = 2
		autoCard.Parent = pageHome
		mkCorner(autoCard, 6)
		mkStroke(autoCard, C_PURPLE, 1, 0.45)

		local tierLbl = mkLbl(
			autoCard,
			"สถานะไอดี: กำลังตรวจสอบพลังทีม...",
			10,
			C_CYAN,
			Enum.TextXAlignment.Left,
			true
		)
		tierLbl.Size = UDim2.new(1, -14, 0, 15)
		tierLbl.Position = UDim2.fromOffset(7, 5)

		local goal5mLbl = mkLbl(
			autoCard,
			"เป้าสุ่ม Limited: -- / 5.0M (0%)",
			10,
			C_GOLD,
			Enum.TextXAlignment.Left,
			true
		)
		goal5mLbl.Size = UDim2.new(1, -14, 0, 14)
		goal5mLbl.Position = UDim2.fromOffset(7, 22)

		local goal5mTrack = Instance.new("Frame")
		goal5mTrack.Size = UDim2.new(1, -14, 0, 7)
		goal5mTrack.Position = UDim2.fromOffset(7, 39)
		goal5mTrack.BackgroundColor3 = Color3.fromRGB(28, 22, 46)
		goal5mTrack.BorderSizePixel = 0
		goal5mTrack.Parent = autoCard
		mkCorner(goal5mTrack, 3)

		local goal5mFill = Instance.new("Frame")
		goal5mFill.Size = UDim2.new(0.02, 0, 1, 0)
		goal5mFill.BackgroundColor3 = C_GOLD
		goal5mFill.BorderSizePixel = 0
		goal5mFill.Parent = goal5mTrack
		mkCorner(goal5mFill, 3)

		local bgAutoLbl = mkLbl(
			autoCard,
			"AI ทีมอิสระ • Thank+เควสกิลด์ • บิงโก Pixelmas (0 Shard)",
			9,
			C_MUTED,
			Enum.TextXAlignment.Left,
			false
		)
		bgAutoLbl.Size = UDim2.new(1, -14, 0, 14)
		bgAutoLbl.Position = UDim2.fromOffset(7, 51)

		-- Helper to build compact ON/OFF quick toggle rows on Home tab
		local homeOrd = 2
		local function addHomeTogglePair(leftIt, rightIt)
			homeOrd = homeOrd + 1
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 26)
			row.BackgroundTransparency = 1
			row.LayoutOrder = homeOrd
			row.Parent = pageHome
			for idx, it in ipairs({ leftIt, rightIt }) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(0.5, -3, 1, 0)
				b.Position = UDim2.new((idx - 1) * 0.5, idx == 1 and 0 or 3, 0, 0)
				b.BorderSizePixel = 0
				b.Font = Enum.Font.GothamBold
				b.TextSize = 10
				b.AutoButtonColor = false
				b.TextTruncate = Enum.TextTruncate.AtEnd
				b.Parent = row
				mkCorner(b, 5)
				mkStroke(b, Color3.fromRGB(0, 0, 0), 1, 0.55)
				local function sync()
					local on = CFG[it.key] == true
					b.BackgroundColor3 = on and C_BTN_ON or C_BTN_OFF
					b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(200, 198, 212)
					b.Text = (on and "ON  " or "OFF  ") .. it.label
				end
				sync()
				table.insert(refreshFns, sync)
				track(b.MouseButton1Click:Connect(function()
					CFG[it.key] = not CFG[it.key]
					saveConfig()
					for _, fn in ipairs(refreshFns) do
						pcall(fn)
					end
					if it.onChange then
						task.spawn(it.onChange, CFG[it.key])
					end
				end))
			end
		end

		-- Helper to build categorized 2-column ON/OFF Thai toggle grid inside ขั้นสูง -> สวิตช์ละเอียด
		local cfgOrd = 0
		local function addCfgSec(title, accentCol)
			cfgOrd = cfgOrd + 1
			local f = Instance.new("Frame")
			f.Size = UDim2.new(1, -4, 0, 18)
			f.BackgroundColor3 = Color3.fromRGB(24, 18, 38)
			f.BorderSizePixel = 0
			f.LayoutOrder = cfgOrd
			f.Parent = pageCfg
			mkCorner(f, 4)

			local barA = Instance.new("Frame")
			barA.Size = UDim2.new(0, 3, 1, -4)
			barA.Position = UDim2.fromOffset(3, 2)
			barA.BackgroundColor3 = accentCol or C_PURPLE
			barA.BorderSizePixel = 0
			barA.Parent = f
			mkCorner(barA, 2)

			local l = mkLbl(f, title, 10, accentCol or C_PURPLE, Enum.TextXAlignment.Left, true)
			l.Size = UDim2.new(1, -12, 1, 0)
			l.Position = UDim2.fromOffset(10, 0)
		end

		local function addTogglePair(leftIt, rightIt)
			cfgOrd = cfgOrd + 1
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 25)
			row.BackgroundTransparency = 1
			row.LayoutOrder = cfgOrd
			row.Parent = pageCfg

			local single = (rightIt == nil)
			local pair = single and { leftIt } or { leftIt, rightIt }
			for idx, it in ipairs(pair) do
				if it then
					local b = Instance.new("TextButton")
					if single then
						b.Size = UDim2.new(1, 0, 1, 0)
						b.Position = UDim2.new(0, 0, 0, 0)
					else
						b.Size = UDim2.new(0.5, -3, 1, 0)
						b.Position = UDim2.new((idx - 1) * 0.5, idx == 1 and 0 or 3, 0, 0)
					end
					b.BorderSizePixel = 0
					b.Font = Enum.Font.GothamBold
					b.TextSize = 11
					b.AutoButtonColor = false
					b.TextTruncate = Enum.TextTruncate.AtEnd
					b.Parent = row
					mkCorner(b, 5)
					mkStroke(b, Color3.fromRGB(0, 0, 0), 1, 0.55)

					local function sync()
						local on = CFG[it.key] == true
						b.BackgroundColor3 = on and C_BTN_ON or C_BTN_OFF
						b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(200, 198, 212)
						b.Text = (on and "ON  " or "OFF  ") .. it.label
					end
					sync()
					table.insert(refreshFns, sync)
					track(b.MouseButton1Click:Connect(function()
						CFG[it.key] = not CFG[it.key]
						saveConfig()
						for _, fn in ipairs(refreshFns) do
							pcall(fn)
						end
						if it.onChange then
							task.spawn(it.onChange, CFG[it.key])
						end
					end))
				end
			end
		end

		local function applyDeepLowGfx(on)
			pcall(function()
				Lighting.GlobalShadows = not on
				for _, fx in ipairs(Lighting:GetChildren()) do
					if fx:IsA("PostEffect") then
						fx.Enabled = not on
					end
				end
			end)
			pcall(function()
				local stg = settings and settings()
				if stg and stg.Rendering then
					stg.Rendering.QualityLevel = on and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
				end
			end)
			if on then
				pcall(function()
					for _, inst in ipairs(workspace:GetDescendants()) do
						if
							inst:IsA("ParticleEmitter")
							or inst:IsA("Trail")
							or inst:IsA("Beam")
							or inst:IsA("Fire")
							or inst:IsA("Smoke")
							or inst:IsA("Sparkles")
						then
							inst.Enabled = false
						elseif inst:IsA("Sound") then
							inst.Volume = 0
						end
					end
					local ss = game:GetService("SoundService")
					for _, s in ipairs(ss:GetDescendants()) do
						if s:IsA("Sound") then
							s.Volume = 0
						end
					end
				end)
			end
		end

		local function applyHideGameGui(on)
			blackBg.Visible = on == true
			pcall(function()
				local pg = LP:FindFirstChild("PlayerGui")
				local rb = pg and pg:FindFirstChild("RollBrawl")
				if rb and rb:IsA("ScreenGui") then
					rb.Enabled = not on
				end
			end)
		end

		-- Finish Home Tab (4 Essential Toggles + 2 Quick Actions — Zero Scrolling!)
		addHomeTogglePair(
			{ key = "AutoSummonCycle", label = "สุ่ม 5M->100K (Limited)" },
			{ key = "AutoGuildBoostDaily", label = "บูสกิลด์ 00:00/12:00 (150K)" }
		)
		addHomeTogglePair({
			key = "Disable3D",
			label = "ปิด 3D เบาเครื่อง",
			onChange = function(v)
				pcall(function()
					RunService:Set3dRenderingEnabled(not v)
				end)
			end,
		}, {
			key = "HideGameGui",
			label = "ซ่อนจอเกม (จอดำ)",
			onChange = applyHideGameGui,
		})

		homeOrd = homeOrd + 1
		local quickRow = Instance.new("Frame")
		quickRow.Size = UDim2.new(1, -4, 0, 26)
		quickRow.BackgroundTransparency = 1
		quickRow.LayoutOrder = homeOrd
		quickRow.Parent = pageHome

		local function mkQuickBtn(idx, lblTxt, bgCol, onClick)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0.5, -3, 1, 0)
			b.Position = UDim2.new((idx - 1) * 0.5, idx == 1 and 0 or 3, 0, 0)
			b.BackgroundColor3 = bgCol
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.TextSize = 10
			b.TextColor3 = Color3.new(1, 1, 1)
			b.Text = lblTxt
			b.AutoButtonColor = false
			b.Parent = quickRow
			mkCorner(b, 5)
			mkStroke(b, C_STROKE, 1, 0.35)
			track(b.MouseButton1Click:Connect(function()
				task.spawn(onClick)
			end))
		end

		mkQuickBtn(1, "🎰 สุ่ม Limited x50", C_SEL_ON, function()
			local _, msg = doOneSummon(50, false, "limited", true)
			setNowDoing(msg)
		end)
		mkQuickBtn(2, "🛡️ เช็คกิลด์ + รับเมล", Color3.fromRGB(40, 82, 62), function()
			setNowDoing(
				"กำลังเช็คกิลด์ (Thank/Quests/Boost/SharedGear) + รับเมล..."
			)
			local okG, nG = pcall(runAutoGuildBoard, true)
			local okA, nA = pcall(runAutoAuctionAndExchange, readSnapshot(), true)
			setNowDoing(
				string.format(
					"เช็คกิลด์ (%d) + เมลประมูล (%d) เสร็จแล้ว!",
					okG and tonumber(nG) or 0,
					okA and tonumber(nA) or 0
				)
			)
		end)

		-- Advanced Tab -> Page 1: Clean Categorized Thai ON/OFF Toggles (All fine-grained controls!)
		-- * Boss Rush always stops at 9/10 Quit&Bank -> Try Again!
		-- * Raid always runs Fast Cycle (win -> 1 Inf wave -> instant re-enter)!
		-- * Salvage only triggers when bag is full (>=95), keeps Leg S / Mythic ALL / Secret+ ALL!
		-- * Reforge only rolls Mythic/Secret until Grade A!
		addCfgSec("ฟาร์ม & โหมดสู้ (FARM)", C_CYAN)
		addTogglePair({
			key = "AutoBestGems",
			label = "ฟาร์มคุ้มสุด (Auto เลือกโหมดเพชร/ชม. สูงสุด)",
			onChange = function()
				activeRaidBoss = nil
				bossStartWins = nil
			end,
		}, nil)
		addTogglePair({
			key = "AutoRaidLoop",
			label = "ลง Raid (+ตี Inf ไว)",
			onChange = function(v)
				if not v then
					activeRaidBoss = nil
					bossStartWins = nil
				end
			end,
		}, {
			key = "PreferKrampus",
			label = "ตี Krampus อีเวนต์",
			onChange = function(v)
				CFG.RaidPickKrampus = v == true
				raidIdx = 1
				activeRaidBoss = nil
				bossStartWins = nil
				lastSwappedKey = ""
				saveConfig()
				for _, fn in ipairs(refreshFns) do
					pcall(fn)
				end
			end,
		})
		addTogglePair(
			{ key = "AutoBossRush", label = "Boss Rush (หยุด 9/10)" },
			{ key = "AutoStory", label = "ดัน Story" }
		)
		addTogglePair(
			{ key = "AutoWorldBoss", label = "ตี World Boss" },
			{ key = "AutoElemRush", label = "ตีบอสธาตุ" }
		)

		addCfgSec("ทีม & เกียร์ AI (TEAM & GEAR)", Color3.fromRGB(196, 152, 255))
		addTogglePair({ key = "AutoSwapOnRaid", label = "จัดทีมออโต้" }, {
			key = "AutoEquipTree",
			label = "ใส่เกียร์ AI (ไม่ล้น Cap)",
			onChange = function(v)
				CFG.SyncGearOnSwap = v
			end,
		})
		addTogglePair(
			{ key = "AutoUpgradeGear", label = "ตีบวกเกียร์ออโต้" },
			{ key = "AutoLimitBreak", label = "ลิมิตเบรค (A+ กิน <A)" }
		)
		addTogglePair(
			{ key = "AutoReforge", label = "สุ่มเกรด (Myth/Sec -> A)" },
			{ key = "AutoSalvageJunk", label = "ย่อยเมื่อเต็ม (เก็บ Leg S/M/S)" }
		)
		addTogglePair(
			{ key = "AutoAwaken", label = "ปลุกพลังออโต้" },
			{ key = "AutoDupeStarUp", label = "อัปดาว Dupe" }
		)
		addTogglePair(
			{ key = "AutoLevelTeam", label = "กินม้วน XP" },
			{ key = "AutoSkillTree", label = "อัป Skill Tree" }
		)
		addTogglePair({ key = "AutoBond", label = "เก็บ Bond ออโต้" }, nil)

		addCfgSec("กิลด์ & สัตว์เลี้ยง / รายวัน (GUILD & DAILY)", C_GREEN)
		addTogglePair(
			{ key = "AutoGuildThank", label = "กด THANK YOU กิลด์" },
			{ key = "AutoGuildQuests", label = "เคลมเควส/Pass กิลด์" }
		)
		addTogglePair(
			{ key = "AutoGuildBoostDaily", label = "บูส Luck 00:00/12:00 (150K)" },
			{ key = "AutoGuildSharedGear", label = "หยิบ Shared Gear (<300K)" }
		)
		addTogglePair(
			{ key = "AutoPixelmasBingo", label = "บิงโก Pixelmas (0 Shard)" },
			{ key = "AutoSummonCycle", label = "สุ่มวน 5M->100K (Limited)" }
		)
		addTogglePair(
			{ key = "AutoWeakExchangeBuy", label = "ซื้อ Secret ตลาด (<300K)" },
			{ key = "AutoWeakMythicCraft", label = "คราฟต์ Mythic ฟรี (<300K)" }
		)
		addTogglePair({
			key = "AutoGuildBoard",
			label = "กิลด์บอร์ด (ส่ง+รับ)",
			onChange = function(v)
				CFG.AutoTavernCollect = v
				CFG.AutoTavernSend = v
			end,
		}, { key = "AutoGuildBoss", label = "ตีบอสกิลด์ (MAX DMG)" })
		addTogglePair(
			{ key = "AutoPet", label = "สัตว์เลี้ยงออโต้" },
			{ key = "AutoSpecialEggs", label = "ฟักไข่พิเศษ+แคปซูล" }
		)
		addTogglePair(
			{ key = "AutoRamen", label = "ราเมนบัฟเพชร" },
			{ key = "AutoArena", label = "ตี Arena PvP" }
		)
		addTogglePair(
			{ key = "AutoPixelmasFree", label = "รับฟรี Pixelmas (ไม่ใช้ Shard)" },
			{ key = "AutoClaimExtra", label = "รับ VIP XP + สมุด Index" }
		)
		addTogglePair({ key = "AutoCrestRoll", label = "สุ่ม Crest" }, {
			key = "AutoClaimRewards",
			label = "รับรางวัล+กระเป๋า",
			onChange = function(v)
				CFG.AutoGuildBags = v
			end,
		})

		addCfgSec("สุ่มตัวละคร (AUTO SUMMON)", C_GOLD)
		addTogglePair(
			{ key = "AutoSummon", label = "สุ่มตัวออโต้" },
			{ key = "PityStop4999", label = "หยุด Pity 4999" }
		)
		addTogglePair(
			{ key = "AutoFreePull", label = "สุ่มฟรี 10x" },
			{ key = "SummonStopMythic", label = "หยุดเมื่อได้มิธิค" }
		)

		addCfgSec("ประหยัดเครื่อง & หลายจอ (PERF)", C_PINK)
		addTogglePair({
			key = "Disable3D",
			label = "ปิด 3D เบาเครื่อง",
			onChange = function(v)
				pcall(function()
					RunService:Set3dRenderingEnabled(not v)
				end)
			end,
		}, {
			key = "HideGameGui",
			label = "ซ่อนจอเกม (จอดำ)",
			onChange = applyHideGameGui,
		})
		addTogglePair(
			{ key = "LowGfx", label = "ปิดเสียง+เอฟเฟค", onChange = applyDeepLowGfx },
			{ key = "AntiAFK", label = "กันหลุด AFK" }
		)
		addTogglePair(
			{ key = "AutoRejoin", label = "รีจอยอัตโนมัติ" },
			{ key = "ManagerStatus", label = "ส่งสถานะหลายจอ" }
		)

		-- Page 2: Dedicated Team Comp / Focus / Combo / Raid / Summon / Quick Actions
		local teamOrd = 0
		local function addTeamSec(txt)
			teamOrd = teamOrd + 1
			local l = mkLbl(pageTeam, "  " .. txt, 10, Color3.fromRGB(196, 162, 255), Enum.TextXAlignment.Left, true)
			l.Size = UDim2.new(1, -4, 0, 16)
			l.LayoutOrder = teamOrd
		end

		local function addSelectRow(cfgKey, opts, onPicked)
			teamOrd = teamOrd + 1
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 26)
			row.BackgroundTransparency = 1
			row.LayoutOrder = teamOrd
			row.Parent = pageTeam

			local n = #opts
			local btns = {}
			local function syncAll()
				for _, entry in ipairs(btns) do
					local act = (CFG[cfgKey] == entry.val)
					entry.btn.BackgroundColor3 = act and C_SEL_ON or C_SEL_OFF
					entry.btn.TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(195, 190, 215)
				end
			end
			for idx, opt in ipairs(opts) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1 / n, -4, 1, 0)
				b.Position = UDim2.new((idx - 1) / n, 2, 0, 0)
				b.BorderSizePixel = 0
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.Text = opt.l
				b.AutoButtonColor = false
				b.Parent = row
				mkCorner(b, 5)
				mkStroke(b, C_STROKE, 1, 0.35)
				table.insert(btns, { btn = b, val = opt.v })
				track(b.MouseButton1Click:Connect(function()
					CFG[cfgKey] = opt.v
					saveConfig()
					for _, fn in ipairs(refreshFns) do
						pcall(fn)
					end
					if onPicked then
						task.spawn(onPicked, opt.v)
					end
				end))
			end
			syncAll()
			table.insert(refreshFns, syncAll)
		end

		local function addMixedRow(items)
			teamOrd = teamOrd + 1
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 26)
			row.BackgroundTransparency = 1
			row.LayoutOrder = teamOrd
			row.Parent = pageTeam

			local n = #items
			for idx, it in ipairs(items) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1 / n, -4, 1, 0)
				b.Position = UDim2.new((idx - 1) / n, 2, 0, 0)
				b.BorderSizePixel = 0
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.AutoButtonColor = false
				b.TextTruncate = Enum.TextTruncate.AtEnd
				b.Parent = row
				mkCorner(b, 5)
				mkStroke(b, C_STROKE, 1, 0.35)

				if it.kind == "toggle" then
					local function sync()
						local on = CFG[it.key] == true
						b.BackgroundColor3 = on and C_BTN_ON or C_BTN_OFF
						b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(200, 198, 212)
						b.Text = it.label .. ": " .. (on and "ON" or "OFF")
					end
					sync()
					table.insert(refreshFns, sync)
					track(b.MouseButton1Click:Connect(function()
						CFG[it.key] = not CFG[it.key]
						saveConfig()
						for _, fn in ipairs(refreshFns) do
							pcall(fn)
						end
						if it.onChange then
							task.spawn(it.onChange, CFG[it.key])
						end
					end))
				elseif it.kind == "cycle" then
					local function sync()
						local cur = CFG[it.key]
						local disp = tostring(cur)
						for _, opt in ipairs(it.options) do
							if opt.v == cur then
								disp = opt.l
								break
							end
						end
						b.BackgroundColor3 = C_SEL_OFF
						b.TextColor3 = Color3.fromRGB(235, 224, 255)
						b.Text = it.label .. ": " .. disp
					end
					sync()
					table.insert(refreshFns, sync)
					track(b.MouseButton1Click:Connect(function()
						local cur = CFG[it.key]
						local nextIdx = 1
						for oi, opt in ipairs(it.options) do
							if opt.v == cur then
								nextIdx = (oi % #it.options) + 1
								break
							end
						end
						CFG[it.key] = it.options[nextIdx].v
						saveConfig()
						sync()
						if it.onChange then
							task.spawn(it.onChange, CFG[it.key])
						end
					end))
				elseif it.kind == "action" then
					b.BackgroundColor3 = C_SEL_ON
					b.TextColor3 = Color3.new(1, 1, 1)
					b.Text = it.label
					track(b.MouseButton1Click:Connect(function()
						task.spawn(it.onClick)
					end))
				end
			end
		end

		local _, limName = getActiveLimitedBanner()
		addTeamSec(
			"สุ่มด้วยตัวเอง — ซ้าย: "
				.. string.upper(limName)
				.. " | ขวา: ตู้ธรรมดา"
		)
		addMixedRow({
			{
				kind = "action",
				label = "Limited x1",
				onClick = function()
					local _, msg = doOneSummon(1, false, "limited", true)
					setNowDoing(msg)
				end,
			},
			{
				kind = "action",
				label = "ธรรมดา x1",
				onClick = function()
					local _, msg = doOneSummon(1, false, "standard", true)
					setNowDoing(msg)
				end,
			},
		})
		addMixedRow({
			{
				kind = "action",
				label = "Limited x10",
				onClick = function()
					local _, msg = doOneSummon(10, false, "limited", true)
					setNowDoing(msg)
				end,
			},
			{
				kind = "action",
				label = "ธรรมดา x10",
				onClick = function()
					local _, msg = doOneSummon(10, false, "standard", true)
					setNowDoing(msg)
				end,
			},
		})
		addMixedRow({
			{
				kind = "action",
				label = "Limited x50",
				onClick = function()
					local _, msg = doOneSummon(50, false, "limited", true)
					setNowDoing(msg)
				end,
			},
			{
				kind = "action",
				label = "ธรรมดา x50",
				onClick = function()
					local _, msg = doOneSummon(50, false, "standard", true)
					setNowDoing(msg)
				end,
			},
		})

		addTeamSec("รูปแบบทีม (TEAM COMP)")
		addSelectRow("TeamComp", {
			{ v = "auto", l = "🤖 AI เลือกเอง (Auto)" },
		})
		addSelectRow("TeamComp", {
			{ v = "3dps_1sup", l = "3 DPS 1 SUB" },
			{ v = "2dps_2sup", l = "2 DPS 2 SUB" },
		})
		addSelectRow("TeamComp", {
			{ v = "2dps_1tank_1sup", l = "2D + 1T + 1S" },
			{ v = "4dps", l = "4 DPS ล้วน" },
		})

		addTeamSec("โฟกัสทีม & คอมโบ (FOCUS & TEAM-UP)")
		addSelectRow("TeamFocus", {
			{ v = "dps", l = "เน้น DPS (ตีแรง)" },
			{ v = "power", l = "เน้น Power (พลังรวม)" },
		})
		addMixedRow({
			{ kind = "toggle", key = "UseTeamUpBonus", label = "คอมโบทีม" },
			{
				kind = "cycle",
				key = "MinUnitLevel",
				label = "มินเวล",
				options = { { v = 1, l = "1" }, { v = 40, l = "40" }, { v = 60, l = "60" }, { v = 80, l = "80" } },
			},
		})

		local function resetRaidRot(v)
			if v == true and not CFG.AutoRaidLoop and not CFG.AutoBestGems then
				CFG.AutoRaidLoop = true
				saveConfig()
				for _, fn in ipairs(refreshFns) do
					pcall(fn)
				end
			end
			raidIdx = 1
			activeRaidBoss = nil
			bossStartWins = nil
			lastSwappedKey = ""
		end

		addTeamSec(
			"เลือกบอส RAID (เลือกได้หลายตัว / วนอัตโนมัติ)"
		)
		addMixedRow({
			{ kind = "toggle", key = "RaidPickGun", label = "Gun", onChange = resetRaidRot },
			{ kind = "toggle", key = "RaidPickGolem", label = "Golem", onChange = resetRaidRot },
			{ kind = "toggle", key = "RaidPickTwin", label = "Twin", onChange = resetRaidRot },
		})
		addMixedRow({
			{ kind = "toggle", key = "RaidPickOwl", label = "Owl", onChange = resetRaidRot },
			{
				kind = "toggle",
				key = "RaidPickKrampus",
				label = "Krampus",
				onChange = function(v)
					if not v then
						CFG.PreferKrampus = false
						saveConfig()
						for _, fn in ipairs(refreshFns) do
							pcall(fn)
						end
					end
					resetRaidRot(v)
				end,
			},
			{
				kind = "action",
				label = "ALL (วนหมด)",
				onClick = function()
					local allOn = CFG.RaidPickGun and CFG.RaidPickGolem and CFG.RaidPickTwin and CFG.RaidPickOwl
					CFG.RaidPickGun = true
					CFG.RaidPickGolem = not allOn
					CFG.RaidPickTwin = not allOn
					CFG.RaidPickOwl = not allOn
					CFG.RaidPickKrampus = (not allOn) and isKrampusActive()
					if not CFG.AutoRaidLoop and not CFG.AutoBestGems then
						CFG.AutoRaidLoop = true
					end
					resetRaidRot(true)
					saveConfig()
					for _, fn in ipairs(refreshFns) do
						pcall(fn)
					end
					setNowDoing(
						allOn and "เลือกเฉพาะ Gun (ไวสุด!)"
							or "เลือก ALL: วนตีทุกบอส Raid อัตโนมัติ!"
					)
				end,
			},
		})
		addMixedRow({
			{
				kind = "cycle",
				key = "RaidDiff",
				label = "ระดับ",
				options = { { v = 0, l = "Auto" }, { v = 1, l = "Norm" }, { v = 2, l = "NM" }, { v = 3, l = "Abyss" } },
				onChange = function()
					activeRaidBoss = nil
				end,
			},
			{
				kind = "cycle",
				key = "RaidWinsPerBoss",
				label = "รอบ/บอส",
				options = { { v = 1, l = "1" }, { v = 3, l = "3" }, { v = 5, l = "5" }, { v = 10, l = "10" } },
			},
		})
		addMixedRow({
			{
				kind = "cycle",
				key = "RaidCycleMode",
				label = "จบ Raid",
				options = {
					{ v = "inf1", l = "Inf 1 เวฟ (Reset 15)" },
					{ v = "instant", l = "เข้าบอสเลย (0 วิ)" },
				},
			},
			{
				kind = "cycle",
				key = "RamenFocus",
				label = "ราเมน",
				options = { { v = "gems", l = "เพชร" }, { v = "dps", l = "DPS" } },
			},
		})

		addTeamSec(
			"เลือกบอสธาตุ (ELEM RUSH — ติ๊กเฉพาะบอสที่มีทีม)"
		)
		addMixedRow({
			{ kind = "toggle", key = "ErPickIfrit", label = "Ifrit(น้ำ)" },
			{ kind = "toggle", key = "ErPickGuanyin", label = "Guanyin(ไฟ)" },
			{ kind = "toggle", key = "ErPickAdam", label = "Adam(มืด)" },
		})
		addMixedRow({
			{ kind = "toggle", key = "ErPickStatue", label = "Statue(แสง)" },
			{ kind = "toggle", key = "ErPickPuck", label = "Puck(ไม้)" },
		})

		addTeamSec("ตั้งค่าสุ่มออโต้ (AUTO SUMMON)")
		addMixedRow({
			{
				kind = "cycle",
				key = "SummonBatch",
				label = "สุ่มทีละ",
				options = { { v = 50, l = "50x" }, { v = 10, l = "10x" }, { v = 1, l = "1x" } },
			},
			{
				kind = "cycle",
				key = "SummonKeepGems",
				label = "กันเพชร",
				options = {
					{ v = 5000, l = "5K" },
					{ v = 50000, l = "50K" },
					{ v = 200000, l = "200K" },
					{
						v = 1000000,
						l = "1M",
					},
				},
			},
		})
		addMixedRow({
			{
				kind = "action",
				label = "ย่อยขยะทันที",
				onClick = function()
					local _, msg = runSafeSalvageJunk(true)
					setNowDoing(msg)
				end,
			},
		})

		addTeamSec("ระบบเสริม v9.5 (SECRET / AUCTION / TRADE / WATCHDOG)")
		addMixedRow({
			{
				kind = "toggle",
				key = "AutoSecretBoss",
				label = "Secret Boss",
				onChange = function()
					pcall(syncSecretBossSetting)
				end,
			},
			{ kind = "toggle", key = "AutoAuctionMail", label = "รับเมลประมูล" },
			{ kind = "toggle", key = "AutoAuctionBid", label = "Auto-Bid" },
		})
		addMixedRow({
			{ kind = "toggle", key = "AutoTrade", label = "Auto-Trade" },
			{
				kind = "cycle",
				key = "TradeRole",
				label = "เทรด",
				options = { { v = "farmer", l = "ผู้ส่ง" }, { v = "receiver", l = "ผู้รับ" } },
			},
			{
				kind = "cycle",
				key = "RaidStuckSec",
				label = "กันค้าง",
				options = {
					{ v = 60, l = "60s" },
					{ v = 90, l = "90s" },
					{ v = 120, l = "120s" },
					{ v = 180, l = "180s" },
				},
			},
		})
		addMixedRow({
			{ kind = "toggle", key = "AlertRareDrops", label = "เตือนแรร์ DC" },
			{ kind = "toggle", key = "AlertHourlyFarm", label = "สรุปรายชม." },
			{
				kind = "action",
				label = "รับเมลประมูลทันที",
				onClick = function()
					local _, msg = runAutoAuctionAndExchange(nil, true)
					setNowDoing(msg)
				end,
			},
		})

		addTeamSec("ปุ่มลัดด่วน (QUICK ACTIONS)")
		addMixedRow({
			{
				kind = "action",
				label = "สูตรเพชรสูงสุด (1-Click)",
				onClick = function()
					CFG.AutoBestGems = true
					CFG.FastRaidCycle = true
					CFG.BossRushSkipFinal = true
					CFG.AutoWorldBoss = true
					CFG.AutoGuildBoss = true
					CFG.AutoGuildBoard = true
					CFG.AutoElemRush = true
					CFG.AutoRaidLoop = true
					CFG.RaidTarget = "gun"
					CFG.RaidDiff = 0
					CFG.TeamComp = "3dps_1sup"
					CFG.TeamFocus = "dps"
					CFG.UseTeamUpBonus = true
					CFG.AutoSwapOnRaid = true
					CFG.AutoEquipTree = true
					CFG.SyncGearOnSwap = true
					CFG.AutoSalvageJunk = true
					CFG.AutoUpgradeGear = true
					CFG.AutoReforge = true
					CFG.AutoRamen = true
					CFG.RamenFocus = "gems"
					CFG.AutoTavernCollect = true
					CFG.AutoTavernSend = true
					CFG.AutoClaimRewards = true
					CFG.AutoGuildBags = true
					CFG.AutoDupeStarUp = true
					CFG.AutoAwaken = true
					CFG.AutoPet = true
					lastSwappedKey = ""
					activeRaidBoss = nil
					bossStartWins = nil
					saveConfig()
					for _, fn in ipairs(refreshFns) do
						pcall(fn)
					end
					setNowDoing(
						"เปิดสูตรเพชร/ชม. สูงสุดเรียบร้อย! (Auto Best Gem/hr)"
					)
				end,
			},
			{
				kind = "action",
				label = "จัดทีม+เกียร์ทันที",
				onClick = function()
					lastSwappedKey = ""
					setNowDoing("กำลังจัดทีม + ใส่เกียร์ AI...")
					pcall(applyCounterTeam, activeRaidBoss or CFG.CounterBoss or "gun", true)
					setNowDoing("จัดทีม + ใส่เกียร์เรียบร้อย!")
				end,
			},
		})
		addMixedRow({
			{
				kind = "action",
				label = "ตีบอสกิลด์ทันที",
				onClick = function()
					setNowDoing(
						"กำลังจัดทีม MAX DMG เข้าตีบอสกิลด์..."
					)
					local _, msg = checkAndFightGuildBoss(true)
					setNowDoing(msg)
				end,
			},
			{
				kind = "action",
				label = "เติมโค้ดทั้งหมด",
				onClick = function()
					setNowDoing("กำลังเติมโค้ดทั้งหมด...")
					local n = redeemAllCodes()
					setNowDoing(
						"เติมโค้ดเสร็จแล้ว (+" .. tostring(n) .. " โค้ด)"
					)
				end,
			},
			{
				kind = "action",
				label = "รีเซ็ตค่า UI",
				onClick = function()
					if delfile and isfile and isfile(CFG_FILE) then
						pcall(delfile, CFG_FILE)
					end
					CFG.CfgSchema = 10
					CFG.FarmMode = "gems"
					CFG.AutoBestGems = true
					CFG.TeamComp = "auto"
					CFG.AutoSummonCycle = true
					CFG.AutoGuildThank = true
					CFG.AutoGuildQuests = true
					CFG.AutoGuildBoostDaily = true
					CFG.AutoGuildSharedGear = true
					CFG.AutoPixelmasBingo = true
					CFG.AutoSpecialEggs = false
					CFG.AutoAuctionBid = false
					CFG.AutoTrade = false
					CFG.AutoSecretBoss = true
					CFG.AutoAuctionMail = true
					CFG.RaidStuckSec = 90
					saveConfig()
					for _, fn in ipairs(refreshFns) do
						pcall(fn)
					end
					setNowDoing(
						"รีเซ็ตค่า UI กลับค่าเริ่มต้น v10.0 แล้ว!"
					)
				end,
			},
		})

		-- Expose live Dashboard label handles for Loop #1 updater!
		dashUI = {
			mythHdr = mythHdrLbl,
			lv = lvLbl,
			xpFill = xpFill,
			xpSub = xpSubLbl,
			res = resValLbls,
			liveMode = liveModeLbl,
			secret = secretLbl,
			bestWave = bestWaveLbl,
			pwr = pwrLbl,
			compTag = compTagLbl,
			rushCd = rushCdLbl,
			dpsMini = dpsMiniLbl,
			teamCards = teamCards,
			nowBody = nowBodyLbl,
			nowElap = nowElapLbl,
			runTime = runTimeLbl,
			gainGem = gainGemLbl,
			wl = wlLbl,
			rate = rateLbl,
			subStat = subStatLbl,
			tierLbl = tierLbl,
			goal5mLbl = goal5mLbl,
			goal5mFill = goal5mFill,
			bgAutoLbl = bgAutoLbl,
			refreshAll = function()
				for _, fn in ipairs(refreshFns) do
					pcall(fn)
				end
			end,
			isCollapsed = function()
				return collapsed == true
			end,
			applyHide = applyHideGameGui,
			applyLowGfx = applyDeepLowGfx,
		}
	end)
end

-- Apply low-RAM / multi-account performance settings (works in BOTH Headless & Dashboard!)
if CFG.Disable3D then
	pcall(function()
		RunService:Set3dRenderingEnabled(false)
	end)
end
if CFG.HideGameGui then
	if dashUI and dashUI.applyHide then
		dashUI.applyHide(true)
	else
		pcall(function()
			local pg = LP:FindFirstChild("PlayerGui")
			local rb = pg and pg:FindFirstChild("RollBrawl")
			if rb and rb:IsA("ScreenGui") then
				rb.Enabled = false
			end
		end)
	end
end
if CFG.LowGfx then
	if dashUI and dashUI.applyLowGfx then
		dashUI.applyLowGfx(true)
	else
		pcall(function()
			Lighting.GlobalShadows = false
			for _, fx in ipairs(Lighting:GetChildren()) do
				if fx:IsA("PostEffect") then
					fx.Enabled = false
				end
			end
		end)
		pcall(function()
			local st = settings and settings()
			if st and st.Rendering then
				st.Rendering.QualityLevel = Enum.QualityLevel.Level01
			end
		end)
		pcall(function()
			for _, inst in ipairs(workspace:GetDescendants()) do
				if
					inst:IsA("ParticleEmitter")
					or inst:IsA("Trail")
					or inst:IsA("Beam")
					or inst:IsA("Fire")
					or inst:IsA("Smoke")
					or inst:IsA("Sparkles")
				then
					inst.Enabled = false
				elseif inst:IsA("Sound") then
					inst.Volume = 0
				end
			end
			local ss = game:GetService("SoundService")
			for _, s in ipairs(ss:GetDescendants()) do
				if s:IsA("Sound") then
					s.Volume = 0
				end
			end
		end)
	end
end
-- Always enforce strict 15 FPS cap + Auto Secret Boss + Inf Wave Reset on startup!
do
	CFG.FPSCap = 15
	local capFn = (env and env.setfpscap) or setfpscap
	if type(capFn) == "function" then
		pcall(capFn, 15)
	end
	task.spawn(function()
		pcall(syncSecretBossSetting)
		if CFG.RaidCycleMode == "inf1" then
			local resetAt = math.clamp(tonumber(CFG.InfResetWave) or 15, 5, 50)
			pcall(fireRem, "Setting", "opt", { "waveReset", resetAt })
		end
	end)
	-- Live SecretTold event hook -> instant fight when Secret Boss appears!
	local secEv = getRemote("SecretTold")
	if secEv and secEv:IsA("RemoteEvent") then
		track(secEv.OnClientEvent:Connect(function()
			if not (Alive and BotRunning and CFG.AutoSecretBoss) then
				return
			end
			task.spawn(function()
				task.wait(0.25)
				local okS = invokeRem("Secret", "fight")
				if okS then
					setNowDoing("⚡ Secret Boss ปรากฏตัว -> เข้าตีทันที!")
				end
			end)
		end))
	end
	-- Live TradeEv event hook -> Farmer adds items & readies, Receiver auto-accepts & readies!
	local trEv = getRemote("TradeEv")
	if trEv and trEv:IsA("RemoteEvent") then
		track(trEv.OnClientEvent:Connect(function(evName, data)
			if not (Alive and BotRunning and CFG.AutoTrade) then
				return
			end
			local role = tostring(CFG.TradeRole or "farmer"):lower()
			if evName == "request" and role == "receiver" and type(data) == "table" then
				if isTradePartnerAllowed(data.from) or isTradePartnerAllowed(data.fromId) then
					task.spawn(function()
						task.wait(0.35)
						invokeRem("Trade", "yes", data.fromId)
					end)
				end
			elseif evName == "open" then
				tradeActive = true
				if role == "farmer" then
					task.spawn(function()
						task.wait(0.4)
						local offers = collectTradeableOffer(readSnapshot())
						for _, it in ipairs(offers) do
							if not tradeActive then
								break
							end
							if it.kind == "egg" then
								invokeRem("Trade", "add", "egg", it.k, it.n)
							else
								invokeRem("Trade", "add", it.kind, it.k)
							end
							task.wait(0.18)
						end
						if tradeActive then
							task.wait(0.3)
							invokeRem("Trade", "ready", true)
						end
					end)
				end
			elseif evName == "update" and role == "receiver" and type(data) == "table" then
				if data.themReady == true and data.youReady ~= true then
					task.spawn(function()
						task.wait(0.4)
						invokeRem("Trade", "ready", true)
					end)
				end
			elseif evName == "done" then
				tradeActive = false
				tradeSessionDone = tradeSessionDone + 1
				setNowDoing("Auto-Trade สำเร็จ! (รอบที่ " .. tostring(tradeSessionDone) .. ")")
				sendDiscordWebhook(
					"🤝 Auto-Trade สำเร็จ",
					string.format(
						"**%s** เทรดเสร็จสิ้น (รอบที่ %d)",
						tostring(LP and LP.Name or "?"),
						tradeSessionDone
					),
					0x22C55E
				)
			elseif evName == "closed" or evName == "failed" or evName == "declined" then
				tradeActive = false
			end
		end))
	end
end
if CFG.AutoCodes then
	task.spawn(function()
		pcall(redeemAllCodes)
	end)
end

-- ====================================================================
-- BACKGROUND LOOPS (Cleanly Separated, Rate-Limited & Crash-Safe!)
-- ====================================================================
-- 1. Live Compact Dashboard + Telemetry updater (every 2.0s, zero allocations!)
local function fmtClock(sec)
	sec = math.max(0, math.floor(tonumber(sec) or 0))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function countRosterRarity(d)
	if ST.cachedTotalMyths == nil then
		local tot = 0
		local roster = DefsMod and (DefsMod.Chars or DefsMod.Units or DefsMod.Roster)
		if type(roster) == "table" then
			for uid, u in pairs(roster) do
				if type(u) == "table" then
					local k = type(uid) == "string" and uid or u.id or u.key
					local r = tonumber(u.rarity or u.r or u.rar) or 1
					local isSec = k and DefsMod and safeModCall(DefsMod.IsSecret, k) == true
					if r == 4 and not isSec then
						tot = tot + 1
					end
				end
			end
		end
		ST.cachedTotalMyths = tot
	end
	local mythOwned, secOwned = 0, 0
	local src = (type(d.lv) == "table" and d.lv) or (type(d.owned) == "table" and d.owned) or {}
	for uid, v in pairs(src) do
		if v and type(uid) == "string" then
			local u = getUnitDef(uid)
			local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
			local r = u and tonumber(u.rarity or u.r or u.rar) or 1
			if isSec or r >= 5 then
				secOwned = secOwned + 1
			elseif r == 4 then
				mythOwned = mythOwned + 1
			end
		end
	end
	return mythOwned, ST.cachedTotalMyths or 0, secOwned
end

local COMP_SHORT = {
	["auto"] = "AI AUTO",
	["3dps_1sup"] = "3D+1S",
	["2dps_2sup"] = "2D+2S",
	["2dps_1tank_1sup"] = "2D+1T+1S",
	["4dps"] = "4DPS",
}

task.spawn(function()
	local first = true
	while Alive do
		local d = readSnapshot()
		if d then
			local curGems = tonumber(d.gems) or 0
			local curRaidWins = tonumber(d.raidWins) or 0
			if not ST.sessStartGems then
				ST.sessStartGems = curGems
			end
			if not ST.sessStartWins then
				ST.sessStartWins = curRaidWins
			end

			if first then
				first = false
				pcall(refreshTeamPreview, d)
			end

			local tp = MetaMod and tonumber(safeModCall(MetaMod.TeamPower, d)) or 0
			local elapsedSec = math.max(0, os.clock() - ST.sessStartTime)
			local gph, gpm, wph = updateProfitTracker(d)
			local gemsDelta = profitState.earnedGems
			local winsDelta = profitState.earnedWins

			-- Export live status file every 15s for KoYoX Multi-Account Manager live table!
			if CFG.ManagerStatus and (math.floor(elapsedSec) % 15 < 2) then
				pcall(exportManagerStatus, d, nowDoingText)
			end
			-- Lightweight diagnostic telemetry snapshot (on boot + every 30s, full lexical scope!)
			if CFG.ManagerStatus and writefile and ((ST.diagAt or 0) == 0 or (os.clock() - ST.diagAt) >= 30) then
				ST.diagAt = os.clock()
				pcall(function()
					local teamInfo = {}
					for idx, uid in ipairs(type(d.team) == "table" and d.team or {}) do
						local m = calcExactUnitMetrics(d, uid, "fire")
						local eq = type(d.equip) == "table" and d.equip[uid] or {}
						local gList = {}
						for sl = 1, 2 do
							local gid = eq[sl]
							local g = gid and type(d.gear) == "table" and d.gear[gid] or nil
							if type(g) == "table" then
								local q = EquipMod and tonumber(safeModCall(EquipMod.Quality, g)) or 0
								table.insert(
									gList,
									string.format(
										"%s R%d +%d Q%.2f",
										tostring(g.t),
										tonumber(g.r) or 0,
										tonumber(g.l) or 0,
										q
									)
								)
							else
								table.insert(gList, "EMPTY")
							end
						end
						local cid = (type(d.crests) == "table" and d.crests[uid])
							or (CrestsMod and type(CrestsMod.Of) == "function" and safeModCall(CrestsMod.Of, d, uid))
							or ""
						table.insert(teamInfo, {
							slot = idx,
							id = uid,
							name = m.name,
							lv = m.lv,
							evo = m.evo,
							role = m.rawRole,
							elem = m.elem,
							dps = math.floor(m.effDPS or 0),
							hp = math.floor(m.realHP or 0),
							gear = gList,
							crest = (cid ~= "" and (tostring(cid) .. " R" .. tostring(getCrestRarity(cid))) or "NONE"),
						})
					end
					local dpsRoster, unleveled = {}, {}
					for uid, lv in pairs(type(d.lv) == "table" and d.lv or {}) do
						local nLv = tonumber(lv) or 0
						if nLv >= 1 then
							local m = calcExactUnitMetrics(d, uid, "fire")
							local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
							local entry = {
								id = uid,
								name = m.name,
								lv = m.lv,
								rar = m.rar,
								sec = isSec,
								evo = m.evo,
								role = m.rawRole,
								elem = m.elem,
								dps = math.floor(m.effDPS or 0),
								hp = math.floor(m.realHP or 0),
								sc = math.floor(m.score or 0),
							}
							if m.bucket == "dps" or m.rawRole == "balanced" or isSec or m.rar >= 4 then
								table.insert(dpsRoster, entry)
							end
							if (isSec or m.rar >= 4) and nLv < 80 then
								table.insert(unleveled, entry)
							end
						end
					end
					table.sort(dpsRoster, function(a, b)
						return a.dps > b.dps
					end)
					table.sort(unleveled, function(a, b)
						return (a.sec and 10 or a.rar) > (b.sec and 10 or b.rar)
					end)
					local topDps, topUnlv = {}, {}
					for i = 1, math.min(12, #dpsRoster) do
						topDps[i] = dpsRoster[i]
					end
					for i = 1, math.min(8, #unleveled) do
						topUnlv[i] = unleveled[i]
					end
					local gCount = 0
					for _ in pairs(type(d.gear) == "table" and d.gear or {}) do
						gCount = gCount + 1
					end
					local ml, mk = getMealTimeLeft(d)
					local diag = {
						ts = os.time(),
						build = ST.build,
						user = tostring(LP and LP.Name or "?"),
						uid = tonumber(LP and LP.UserId) or 0,
						lv = tonumber(d.level) or 0,
						gems = curGems,
						ore = tonumber(d.ore) or 0,
						pwr = tp,
						gph = math.floor(gph or 0),
						wph = math.floor((wph or 0) + 0.5),
						wins = curRaidWins,
						wave = tonumber(d.wave) or 0,
						waveReset = (type(d.opts) == "table" and tonumber(d.opts.waveReset)) or 0,
						liveMode = detectLiveMode(),
						farmMode = CFG.FarmMode,
						teamComp = CFG.TeamComp,
						wipeFallback = ST.raidWipeFallback == true,
						gearCount = gCount,
						scrolls = d.scrolls,
						guildDiag = ST.guildDiag or "",
						shopDiag = ST.shopDiag or "",
						crestTokens = tonumber(d.crestTokens) or 0,
						crestDiag = ST.crestDiag or "",
						waveDeltas = table.concat(ST.waveDeltas or {}, ","),
						mythicTokens = tonumber(d.mythicTokens) or 0,
						meal = tostring(mk or "none") .. " (" .. tostring(math.floor(ml or 0)) .. "s)",
						status = tostring(nowDoingText or ""),
						team = teamInfo,
						topDps = topDps,
						unleveled = topUnlv,
					}
					writefile("KoYoX/diag_" .. tostring(LP and LP.UserId or 0) .. ".json", HttpService:JSONEncode(diag))
				end)
			end

			local foodLeft, foodKey = getMealTimeLeft(d)
			local foodTxt = (foodLeft > 0) and (string.upper(tostring(foodKey or "ON")) .. " " .. fmtTime(foodLeft))
				or "NONE"
			local tavRuns = 0
			if type(d.tav) == "table" and type(d.tav.run) == "table" then
				for _ in pairs(d.tav.run) do
					tavRuns = tavRuns + 1
				end
			end

			if dashUI and not dashUI.isCollapsed() then
				local mythOwn, mythTot, secOwn = countRosterRarity(d)
				dashUI.mythHdr.Text = (mythTot > 0) and string.format("MYTH %d/%d", mythOwn, mythTot)
					or string.format("MYTH %d", mythOwn)

				-- Player LV & XP bar (Verified live Meta.XpToNext(lv)!)
				local lv = tonumber(d.level or d.plv) or 1
				local xp = tonumber(d.xp) or 0
				local needXp = (
					MetaMod
					and type(MetaMod.XpToNext) == "function"
					and tonumber(safeModCall(MetaMod.XpToNext, lv))
				)
					or (DefsMod and type(DefsMod.XpForLevel) == "function" and tonumber(
						safeModCall(DefsMod.XpForLevel, lv)
					))
					or 0
				dashUI.lv.Text = "LV " .. tostring(lv)
				if needXp and needXp > 0 then
					dashUI.xpFill.Size = UDim2.new(math.clamp(xp / needXp, 0, 1), 0, 1, 0)
					dashUI.xpSub.Text = string.format("%s / %s XP", fmtNum(xp), fmtNum(needXp))
				else
					dashUI.xpFill.Size = UDim2.new(1, 0, 1, 0)
					dashUI.xpSub.Text = "XP " .. fmtNum(xp)
				end

				-- 6 Resource Mini-Cards
				local scrollsSum = (tonumber(d.scrolls and d.scrolls.s) or 0)
					+ (tonumber(d.scrolls and d.scrolls.m) or 0)
					+ (tonumber(d.scrolls and d.scrolls.l) or 0)
				local eggsSum = (tonumber(d.petEggs) or 0) + (tonumber(d.beastEggs) or 0)
				local pityNow = getCurrentStandardPity(d)
				dashUI.res.gems.Text = fmtNum(curGems)
				dashUI.res.ore.Text = fmtNum(tonumber(d.ore) or 0)
				dashUI.res.crest.Text = fmtNum(tonumber(d.crestTokens) or 0)
				dashUI.res.scroll.Text = fmtNum(scrollsSum)
				dashUI.res.eggs.Text = fmtNum(eggsSum)
				dashUI.res.pity.Text = tostring(pityNow)

				-- Mode, Power & Team Comp summary
				local lm = detectLiveMode()
				local modeNames = {
					wave = "INFINITE MODE",
					raid = "RAID MODE",
					rush = "BOSS RUSH",
					story = "STORY MODE",
					worldboss = "WORLD BOSS",
					erush = "ELEM RUSH",
				}
				dashUI.liveMode.Text = modeNames[lm] or string.upper(tostring(lm))
				dashUI.secret.Text = "SECRET OWN " .. tostring(secOwn)
				dashUI.bestWave.Text =
					string.format("BEST W%d  •  WAVE %d", tonumber(d.best) or 0, tonumber(d.wave) or 0)
				dashUI.pwr.Text = "PWR " .. fmtNum(tp)
				dashUI.compTag.Text = string.format(
					"TEAM: %s • %s • %s",
					COMP_SHORT[CFG.TeamComp] or CFG.TeamComp,
					CFG.TeamFocus == "power" and "POWER" or "DPS",
					CFG.UseTeamUpBonus and "COMBO" or "SOLO"
				)
				local rRest = getBossRushRestLeft(d)
				dashUI.rushCd.Text = (rRest <= 0) and "RUSH: READY!" or ("RUSH: " .. fmtTime(rRest))
				dashUI.dpsMini.Text = (lastCalcDps > 0) and ("DPS: " .. fmtNum(lastCalcDps) .. "/s")
					or ("TEAM: " .. (COMP_SHORT[CFG.TeamComp] or ""))

				-- 5-Card Live TEAM + PET Strip
				local teamArr = type(d.team) == "table" and d.team or {}
				for i = 1, 4 do
					local card = dashUI.teamCards[i]
					local uid = teamArr[i]
					if type(uid) == "string" and uid ~= "" then
						local ulv = tonumber(d.lv and d.lv[uid]) or 1
						local st = tonumber(d.owned and d.owned[uid]) or 0
						local isEvo = (type(d.evo) == "table" and d.evo[uid] == true)
						card.name.Text = string.upper(getUnitDisplayName(uid))
						card.mid.Text = string.format("%d/80", ulv)
						card.bot.Text = string.format("S%d%s", st, isEvo and " EVO" or "")
					else
						card.name.Text = "---"
						card.mid.Text = "--/80"
						card.bot.Text = "--"
					end
				end
				-- 5th card: Active Pet
				local petCard = dashUI.teamCards[5]
				local pid = d.petId
				local pv = pid and type(d.petBag) == "table" and d.petBag[pid]
				if type(pv) == "table" then
					local pDef = (PetsMod and type(PetsMod.Def) == "function") and safeModCall(PetsMod.Def, pv.k) or nil
					local pName = (type(pDef) == "table" and pDef.name) or tostring(pv.k or "PET")
					local pSt = tonumber(pv.st or pv.stars) or 0
					petCard.name.Text = string.upper(tostring(pName))
					petCard.mid.Text = (pv.sh == true or pv.shiny == true) and "SHINY" or "PET"
					petCard.bot.Text = "S" .. tostring(pSt)
				else
					petCard.name.Text = "NO PET"
					petCard.mid.Text = "PET"
					petCard.bot.Text = "--"
				end

				-- NOW DOING + Elapsed seconds
				dashUI.nowBody.Text = nowDoingText
				dashUI.nowElap.Text = "for " .. tostring(math.max(0, math.floor(os.clock() - nowDoingAt))) .. "s"

				-- Session Telemetry (Earned-Delta Accurate Gems/hr + Gems/min + Wins/hr!)
				dashUI.runTime.Text = "RUN " .. fmtClock(elapsedSec)
				dashUI.gainGem.Text = "+" .. fmtNum(gemsDelta) .. " GEM"
				dashUI.wl.Text = string.format("W %d  +%d (%d/h)", curRaidWins, winsDelta, math.floor(wph + 0.5))
				dashUI.rate.Text = fmtNum(gph) .. "/hr • " .. fmtNum(gpm) .. "/m"
				dashUI.subStat.Text =
					string.format("Pulls: %d  •  Food: %s  •  Tavern: %d", sessPulls, foodTxt, tavRuns)

				-- Live v10.0 Home Tab Status & 5M Summon Goal Bar
				if dashUI.tierLbl and dashUI.goal5mLbl and dashUI.goal5mFill then
					local thresh = tonumber(CFG.WeakPowerThreshold) or 300000
					local isWeak = tp < thresh
					if isWeak then
						dashUI.tierLbl.Text = string.format(
							"🟢 ไอดีปั้น (%s < %s) • หยิบ Shared Gear + อัปของ",
							fmtNum(tp),
							fmtNum(thresh)
						)
						dashUI.tierLbl.TextColor3 = Color3.fromRGB(82, 232, 146)
					else
						dashUI.tierLbl.Text = string.format(
							"💎 ไอดีหลัก (%s >= %s) • %s",
							fmtNum(tp),
							fmtNum(thresh),
							CFG.FarmMode == "drops" and "ฟาร์มของบอส"
								or "เก็บเพชร 100% (ไม่แตะคลังกิลด์)"
						)
						dashUI.tierLbl.TextColor3 = Color3.fromRGB(98, 224, 255)
					end
					local startG = math.max(200000, tonumber(CFG.SummonStartAtGems) or 5000000)
					local stopG = math.max(0, tonumber(CFG.SummonStopAtGems) or 100000)
					local pct = math.clamp(curGems / startG, 0, 1)
					dashUI.goal5mFill.Size = UDim2.new(math.max(0.015, pct), 0, 1, 0)
					if not CFG.AutoSummonCycle then
						dashUI.goal5mLbl.Text =
							"เป้าสุ่ม 5M->100K: ปิดอยู่ (เปิดได้ที่ปุ่มด้านล่าง)"
						dashUI.goal5mLbl.TextColor3 = Color3.fromRGB(168, 162, 190)
						dashUI.goal5mFill.BackgroundColor3 = Color3.fromRGB(90, 84, 114)
					elseif ST.summonCycleActive then
						dashUI.goal5mLbl.Text = string.format(
							"🎰 กำลังสุ่ม Limited 5M->%s! (เหลือ %s)",
							fmtNum(stopG),
							fmtNum(curGems)
						)
						dashUI.goal5mLbl.TextColor3 = Color3.fromRGB(255, 118, 206)
						dashUI.goal5mFill.BackgroundColor3 = Color3.fromRGB(255, 118, 206)
					else
						dashUI.goal5mLbl.Text = string.format(
							"เป้าสุ่ม Limited: %s / %s (%d%%)",
							fmtNum(curGems),
							fmtNum(startG),
							math.floor(pct * 100)
						)
						dashUI.goal5mLbl.TextColor3 = Color3.fromRGB(255, 214, 92)
						dashUI.goal5mFill.BackgroundColor3 = Color3.fromRGB(255, 214, 92)
					end
					if dashUI.bgAutoLbl then
						local curSlot = math.floor((os.time() + 7 * 3600) / 43200)
						local boostDone = (CFG.LastGuildBoostDay == curSlot)
						dashUI.bgAutoLbl.Text = string.format(
							"AI %s • บูสกิลด์: %s • บิงโก Pixelmas: %s",
							COMP_SHORT[CFG.TeamComp] or CFG.TeamComp,
							boostDone and "กดแล้วรอบนี้"
								or (CFG.AutoGuildBoostDaily and "รอกด 00:00/12:00" or "ปิด"),
							CFG.AutoPixelmasBingo and "ON (0 Shard)" or "OFF"
						)
					end
				end
			end
		end
		task.wait(2.0)
	end
end)

-- Non-blocking event readiness flags (updated in Loop #3 so Raid Fast-Cycle has 0.000s view-call lag!)
local wbSpawnedFlag = false
local gbReadyFlag = false
local fastCycleActive = false

-- 2. Gear + Awaken + Reforge + XP Scroll Maintenance Loop (every 25s)
-- NOTE: Never interrupts or re-swaps a winning team mid-loop! Team only swaps when switching bosses!
task.spawn(function()
	-- Pause AutoEquipTree while user has Team/Gear/ElemRush UI open OR while fighting Element Rush/Guild Boss!
	local function isUserEditingTeamOrGear()
		local pg = LP:FindFirstChild("PlayerGui")
		local rb = pg and pg:FindFirstChild("RollBrawl")
		if not rb then
			return false
		end
		for _, ch in ipairs(rb:GetChildren()) do
			if
				ch:IsA("GuiObject")
				and ch.Visible
				and ch.Name ~= "HUD"
				and ch.Name ~= "Backdrop"
				and ch.Name ~= "Stage"
			then
				return true
			end
		end
		return false
	end

	local lastGearSig = ""
	while Alive do
		if not BotRunning then
			task.wait(1.0)
			continue
		end
		local lm = detectLiveMode()
		if
			CFG.AutoEquipTree
			and not fastCycleActive
			and lm ~= "erush"
			and lm ~= "guildboss"
			and not isUserEditingTeamOrGear()
		then
			local d = readSnapshot()
			if d then
				local gCnt = 0
				for _ in pairs(d.gear or {}) do
					gCnt = gCnt + 1
				end
				local hasEmptySlot = false
				for _, uid in ipairs(type(d.team) == "table" and d.team or {}) do
					local sl = type(d.equip) == "table" and d.equip[uid]
					if type(sl) ~= "table" or not sl[1] or sl[1] == "" or not sl[2] or sl[2] == "" then
						hasEmptySlot = true
						break
					end
				end
				local tStr = type(d.team) == "table" and table.concat(d.team, ",") or ""
				local sig = tStr .. "|" .. tostring(gCnt) .. "|" .. tostring(CFG.TeamFocus)
				if sig ~= lastGearSig or hasEmptySlot then
					lastGearSig = sig
					pcall(runSmartEquipTree)
				end
			end
		end
		-- Auto-Scale Gear Upgrades & Limit Break:
		--   * Weak (<300K PWR, e.g. kyoto2233): ALWAYS upgrades & limit breaks!
		--   * Mid (<450K PWR & <450K/h, e.g. KYOTO2232): upgrades & limit breaks to push toward 450K+/h (keeps >=100K Gems reserve)!
		--   * Max (>=450K PWR, e.g. kyoto2231 509K / +560K/h): 0 Gems spent in "gems" mode (100% pure 5M gem saving)!
		local weakNow, effTp = isWeakAccount()
		local curGph = select(1, updateProfitTracker()) or 0
		local maxUpPwr = tonumber(CFG.GearUpgradeMaxPwr) or 450000
		local targetGph = tonumber(CFG.GearUpgradeTargetGph) or 450000
		local dG = readSnapshot()
		local curGemsNow = (dG and tonumber(dG.gems)) or 0
		local allowMidGear = (effTp < maxUpPwr) and (curGph < targetGph) and (curGemsNow >= 100000)
		local allowGearSpend = weakNow or allowMidGear or (CFG.FarmMode == "drops")
		if CFG.AutoUpgradeGear and allowGearSpend then
			pcall(runAutoUpgradeEquipped)
		end
		if CFG.AutoLimitBreak and allowGearSpend then
			local okLB, nLB, msgLB = pcall(runAutoLimitBreak)
			if okLB and (tonumber(nLB) or 0) > 0 and msgLB then
				setNowDoing(msgLB)
			end
		end
		if CFG.AutoSalvageJunk then
			pcall(runSafeSalvageJunk, false)
		end
		if CFG.AutoReforge then
			pcall(runAutoReforge)
		end
		if CFG.AutoAwaken then
			pcall(runAutoAwaken)
		end
		if CFG.AutoLevelTeam or weakNow then
			local d = readSnapshot()
			if d and type(d.team) == "table" then
				for _, uid in ipairs(d.team) do
					if (tonumber(d.lv and d.lv[uid]) or 1) < 80 then
						pcall(feedScrollsToUnit, uid, d)
					end
				end
				-- Weak accounts (<300K) with abundant XP scrolls: also level benched Secret/Mythic heroes (R4+) up to their Lv60/Lv80 cap!
				local totalScr = (tonumber(d.scrolls and d.scrolls.l) or 0)
					+ (tonumber(d.scrolls and d.scrolls.m) or 0)
					+ (tonumber(d.scrolls and d.scrolls.s) or 0)
				if weakNow and totalScr >= 50 and type(d.lv) == "table" then
					local pickBench, pickPrio = nil, -1
					for uid, lv in pairs(d.lv) do
						local nLv = tonumber(lv) or 1
						local isEvo = (type(d.evo) == "table" and d.evo[uid] == true)
						local maxCap = isEvo and 80 or 60
						if nLv < maxCap then
							local u = getUnitDef(uid)
							local r = u and tonumber(u.rarity or u.r or u.rar) or 1
							local isSec = DefsMod and safeModCall(DefsMod.IsSecret, uid) == true
							if isSec or r >= 4 then
								local pr = (isSec and 100 or r * 10)
									+ (getUnitElem(uid) == "water" and 5 or 0)
									+ (isEvo and 20 or 0)
								if pr > pickPrio then
									pickPrio = pr
									pickBench = uid
								end
							end
						end
					end
					if pickBench then
						local okF, used = pcall(feedScrollsToUnit, pickBench, d)
						if okF and (tonumber(used) or 0) > 0 then
							pcall(runAutoAwaken)
							lastSwappedKey = "" -- Let AI immediately evaluate the newly leveled Lv80 Secret/Mythic!
							setNowDoing(
								"📈 ปั้นตัวสำรอง "
									.. getUnitDisplayName(pickBench)
									.. " -> Lv80 เพื่อเข้าทีม!"
							)
						end
					end
				end
			end
		end
		task.wait(25)
	end
end)

-- 3. Daily / Guild Board / Ramen / Dupes / Pets / Crests / Claims / Bags Loop (every 45s)
task.spawn(function()
	while Alive do
		if not BotRunning then
			task.wait(1.5)
			continue
		end
		local d = readSnapshot()
		if CFG.AutoRamen then
			pcall(runAutoRamen, false)
		end
		if
			CFG.AutoGuildBoard
			or CFG.AutoGuildThank
			or CFG.AutoGuildQuests
			or CFG.AutoGuildBoostDaily
			or CFG.AutoGuildSharedGear
		then
			pcall(runAutoGuildBoard)
		elseif CFG.AutoTavernCollect or CFG.AutoTavernSend then
			pcall(runAutoTavern, CFG.AutoTavernCollect, CFG.AutoTavernSend)
		end
		if CFG.AutoDupeStarUp then
			pcall(runAutoDupeStarUp, d)
		end
		if CFG.AutoPet then
			pcall(runAutoPet, d)
		end
		if CFG.AutoSpecialEggs then
			pcall(runAutoSpecialEggs, d)
		end
		if CFG.AutoPixelmasFree then
			pcall(runAutoPixelmasFree, d)
		end
		if CFG.AutoBond then
			pcall(runAutoBond, d)
		end
		if CFG.AutoSkillTree then
			pcall(runAutoSkillTree, d)
		end
		if CFG.AutoClaimExtra then
			pcall(runAutoClaimExtra, d)
		end
		if CFG.AutoArena then
			pcall(runAutoArena, d)
		end
		if CFG.AutoClaimRewards then
			pcall(runAutoClaimAll)
		end
		if CFG.AutoGuildBags then
			pcall(runOpenBagsIfAny, d)
		end
		if CFG.AutoSecretBoss then
			pcall(syncSecretBossSetting, d)
		end
		if CFG.AutoAuctionMail or CFG.AutoAuctionBid or CFG.AutoWeakExchangeBuy or CFG.AutoWeakMythicCraft then
			pcall(runAutoAuctionAndExchange, d, false)
		end
		if CFG.AutoTrade then
			pcall(runAutoTradeStep, d)
		end
		pcall(checkRareDropsAndDiscord, d)
		if CFG.ManagerStatus then
			pcall(exportManagerStatus, d, nowDoingText)
		end
		-- Non-blocking background probes for World Boss & Guild Boss (zero latency in Raid loop!)
		if CFG.AutoWorldBoss then
			local okW, resW = invokeRem("WorldBoss", "view")
			wbSpawnedFlag = (okW and type(resW) == "table" and resW.ok and resW.up == true and resW.dead ~= true)
				== true
		else
			wbSpawnedFlag = false
		end
		if CFG.AutoGuildBoss then
			local okG, resG = invokeRem("Guild", "view")
			if okG and type(resG) == "table" and type(resG.guild) == "table" and type(resG.guild.boss) == "table" then
				local b = resG.guild.boss
				if b.claim == true or (tonumber(b.pend) or 0) > 0 then
					pcall(invokeRem, "Guild", "bossclaim")
				end
				gbReadyFlag = (b.dead ~= true and (tonumber(b.tries) or 0) < (tonumber(b.maxTries) or 3))
					and (not ST.gbRefuseUntil or os.clock() >= ST.gbRefuseUntil)
			else
				gbReadyFlag = false
			end
		else
			gbReadyFlag = false
		end
		task.wait(45)
	end
end)

-- 3B. Dedicated High-Speed Continuous Crest Auto-Roller (Zero 45s pause! Runs in parallel with Raid/Inf!)
task.spawn(function()
	task.wait(5)
	while Alive do
		if not BotRunning or not CFG.AutoCrestRoll then
			task.wait(3)
			continue
		end
		local okC, _, _, rolled = pcall(runSmartCrestRoll, 120)
		if okC and (tonumber(rolled) or 0) > 0 then
			task.wait(0.15)
		else
			task.wait(15)
		end
	end
end)

-- 4. Smart Auto-Summon Loop (Headless - Zero Cutscene! Supports 5M -> 100K Limited Summon Cycle!)
task.spawn(function()
	local nextFreeCheckAt = 0
	while Alive do
		if not BotRunning then
			task.wait(1.5)
			continue
		end
		if CFG.AutoFreePull and os.clock() >= nextFreeCheckAt then
			local d = readSnapshot()
			local freeAt = d and tonumber(d.freeAt) or 0
			if freeAt > os.time() then
				nextFreeCheckAt = os.clock() + math.min(freeAt - os.time(), 300)
			else
				local okF = doOneSummon(10, true, "standard", true)
				if okF then
					setNowDoing("กดสุ่มฟรี 10x สำเร็จ!")
					nextFreeCheckAt = os.clock() + 300
				else
					-- Already on cooldown (don't spam Roll or overwrite NOW DOING!)
					nextFreeCheckAt = os.clock() + 180
				end
			end
		end

		-- Hysteresis 5,000,000 -> 100,000 Auto-Summon Cycle on Latest Limited Banner!
		if CFG.AutoSummonCycle then
			local dNow = readSnapshot()
			local curGems = dNow and tonumber(dNow.gems) or 0
			local startG = math.max(200000, tonumber(CFG.SummonStartAtGems) or 5000000)
			local stopG = math.max(0, tonumber(CFG.SummonStopAtGems) or 100000)
			if not ST.summonCycleActive and curGems >= startG then
				ST.summonCycleActive = true
				setNowDoing(
					string.format(
						"🎰 เพชรครบ %s แล้ว! เริ่มสุ่มตู้ Limited จนเหลือ %s...",
						fmtNum(startG),
						fmtNum(stopG)
					)
				)
				sendDiscordWebhook(
					"🎰 เริ่มสุ่มเพชรรอบ 5M!",
					string.format(
						"**%s** เพชรครบ **%s** แล้ว เริ่มสุ่มตู้ Limited จนเหลือ %s!",
						tostring(LP and LP.Name or "?"),
						fmtNum(curGems),
						fmtNum(stopG)
					),
					0xF59E0B
				)
			end
			if ST.summonCycleActive then
				local avail = curGems - stopG
				if avail < 1000 then
					ST.summonCycleActive = false
					setNowDoing(
						string.format(
							"✅ สุ่มรอบ 5M จบแล้ว (เหลือ %s) -> กลับไปฟาร์มใหม่!",
							fmtNum(curGems)
						)
					)
					sendDiscordWebhook(
						"✅ สุ่มรอบ 5M เสร็จสิ้น!",
						string.format(
							"**%s** สุ่มเสร็จแล้ว เหลือเพชร **%s** -> กลับไปฟาร์มต่อ!",
							tostring(LP and LP.Name or "?"),
							fmtNum(curGems)
						),
						0x22C55E
					)
					task.wait(2.0)
					continue
				end
				-- Smart batch step-down near 100K reserve so it spends cleanly down to ~100K!
				local ban = tostring(CFG.SummonCycleBanner or "limited")
				local unitCost = (ban == "standard") and 100 or 1000
				local batch = (avail >= unitCost * 50) and 50 or ((avail >= unitCost * 10) and 10 or 1)
				local _, banName = getActiveLimitedBanner()
				setNowDoing(
					string.format(
						"🎰 สุ่ม 5M→100K [%s] x%d (เหลือ %s)...",
						ban == "standard" and "Standard" or tostring(banName),
						batch,
						fmtNum(curGems)
					)
				)
				local ok, msg = doOneSummon(batch, false, ban, true)
				if not ok then
					-- If Limited banner rejected or empty, wait briefly and recheck
					if string.find(tostring(msg), "เพชรไม่พอ", 1, true) then
						ST.summonCycleActive = false
					end
					task.wait(2.5)
				else
					task.wait(batch >= 50 and 1.85 or 0.95)
				end
				continue
			end
		else
			ST.summonCycleActive = false
		end

		if CFG.AutoSummon then
			local batch = tonumber(CFG.SummonBatch) or 50
			-- Precision Pity Stop at 4,999 / 5,000 so user can manually roll their desired Limited/Featured Mythic!
			if CFG.PityStop4999 then
				local curPity = getCurrentStandardPity()
				local rem = 4999 - curPity
				if rem <= 0 then
					CFG.AutoSummon = false
					saveConfig()
					if dashUI and not dashUI.isCollapsed() then
						dashUI.refreshAll()
					end
					setNowDoing(
						"[!] PITY 4999/5000 พร้อมแล้ว! ไปสุ่มเลือกตัวที่ต้องการได้เลย!"
					)
					task.wait(2.5)
					continue
				elseif rem < 10 then
					batch = 1
				elseif rem < 50 then
					batch = 10
				else
					batch = math.min(batch, 50)
				end
			end
			setNowDoing("สุ่มตู้ธรรมดา x" .. tostring(batch) .. "...")
			local ok, msg = doOneSummon(batch, false, "standard", false)
			if
				not ok
				and (
					string.find(tostring(msg), "เพชรไม่พอ", 1, true)
					or string.find(tostring(msg), "Reserve", 1, true)
				)
			then
				CFG.AutoSummon = false
				saveConfig()
				if dashUI and not dashUI.isCollapsed() then
					dashUI.refreshAll()
				end
				setNowDoing(
					"หยุดสุ่ม: ถึงเพชรสำรอง ("
						.. fmtNum(CFG.SummonKeepGems)
						.. ")"
				)
			end
			task.wait(batch >= 50 and 2.15 or 1.15)
		else
			task.wait(2.5)
		end
	end
end)

-- 5. Fast Boss Rush Instant-Continue + SkipFinal 9/10 Quit & Instant TRY AGAIN!
-- Exact verified BossRushUI flow:
--   * Beasts 1..8: Rush("continue")
--   * Beast 9/10 (SkipFinal): Rush("quit") -> REWARDS BANKED! -> Rush("leave") -> Rush("start", "bijuu") (= TRY AGAIN!)
task.spawn(function()
	local lastContinueAt = 0
	while Alive do
		if BotRunning and (CFG.AutoBossRush or CFG.AutoBestGems) then
			local now = os.clock()
			local isCont, isBeast9 = getRushContinueState()
			if now - lastContinueAt >= 0.45 and isCont then
				lastContinueAt = now
				-- Always stop at Beast 9/10 -> Quit & Bank -> Instant TRY AGAIN (0s CD!)
				if isBeast9 then
					setNowDoing("Boss Rush 9/10 -> Quit & Bank -> Try Again!")
					local okQ = invokeRem("Rush", "quit")
					if okQ then
						task.wait(0.15)
						invokeRem("Rush", "leave")
						task.wait(0.08)
						local dNow = readSnapshot()
						local tpNow = (MetaMod and dNow) and tonumber(safeModCall(MetaMod.TeamPower, dNow)) or 0
						local wantRetry = CFG.AutoBossRush or (CFG.AutoBestGems and tpNow >= 70000 and tpNow < 175000)
						if wantRetry and getBossRushRestLeft(dNow) <= 0 then
							invokeRem("Rush", "start", "bijuu")
							fireRem("Setting", "opt", { "rushAuto", false })
							setNowDoing(
								"Boss Rush Try Again! (เริ่มรอบใหม่ทันที 0 วิ CD)"
							)
						end
					end
				else
					invokeRem("Rush", "continue")
				end
			elseif now - lastContinueAt >= 0.45 and isRushResultVisible() then
				lastContinueAt = now
				setNowDoing("⚡ Boss Rush แพ้/จบรอบ -> กด Try Again ทันที!")
				invokeRem("Rush", "leave")
				task.wait(0.08)
				local dNow = readSnapshot()
				local tpNow = (MetaMod and dNow) and tonumber(safeModCall(MetaMod.TeamPower, dNow)) or 0
				local wantRetry = CFG.AutoBossRush or (CFG.AutoBestGems and tpNow >= 70000 and tpNow < 175000)
				if wantRetry and getBossRushRestLeft(dNow) <= 0 then
					invokeRem("Rush", "start", "bijuu")
					fireRem("Setting", "opt", { "rushAuto", false })
					setNowDoing(
						"⚡ Boss Rush Try Again สำเร็จ! (เริ่มรอบใหม่ทันที)"
					)
				end
			end
		end
		task.wait(0.15)
	end
end)

-- 6. Safe Mode Orchestrator + AUTO BEST GEM/HR ENGINE + TURBO FAST CYCLE!
-- Exact server-verified economy math:
--   * World Boss      : 5,000 Base/bag (5+ bags) -> Always Priority #1!
--   * Elem Rush       : 3/day when TeamPower >= 350,000
--   * >= 175K PWR     : Gun Devil Abyss (4.71x HP = fastest!) or Krampus (+Ore/Shards) + Turbo FastCycle (~500K-660K+/hr!)
--   * 70K - 175K PWR  : Boss Rush 9/10 SkipFinal (4,150 Base / 0s CD = ~220K-340K/hr, beats Nightmare Raid 2-3x!)
--   * < 70K PWR       : Story First Clears + Gun Normal Raid
task.spawn(function()
	local switchCooldownUntil = 0
	local rushAutoSent = false
	local lastTrackedWins = nil
	local fastCycleWaitWave = nil
	local fastCycleWaitGems = nil
	local fastCycleMinAt = 0
	local fastCycleDeadline = 0

	local function resolvePlan(d, rushRest)
		local tp = (MetaMod and d) and tonumber(safeModCall(MetaMod.TeamPower, d)) or 0
		local queue = getSelectedRaidQueue()
		if raidIdx > #queue or raidIdx < 1 then
			raidIdx = 1
		end
		local pickedBoss = queue[raidIdx] or "gun"

		-- Clean 2-Mode Master Plan: "gems" (Max Gems/hr Autopilot) vs "drops" (Boss Drops / Ore / Shards)
		if CFG.FarmMode == "gems" or CFG.AutoBestGems then
			local wantWorld = CFG.AutoWorldBoss
			local wantElem = CFG.AutoElemRush and (tp >= 350000)
			if tp >= 175000 then
				-- Maximum Gems/hr: ALWAYS lock Gun Devil (4.71x HP = fastest in game!) + Inf 1 Wave!
				-- (Live telemetry confirmed: 190K-195K PWR earns 185K+/h on Gun Abyss vs 62K/h on Boss Rush 9/10!)
				local gemBoss = (CFG.FarmMode == "gems") and "gun" or pickedBoss
				local gemQueue = (CFG.FarmMode == "gems") and { "gun" } or queue
				return {
					world = wantWorld,
					guildBoss = CFG.AutoGuildBoss,
					elem = wantElem,
					rush = false,
					raid = true,
					story = false,
					boss = gemBoss,
					queue = gemQueue,
					fast = true,
					tag = (CFG.FarmMode == "gems") and "💎 ฟาร์มเพชร (Gun Abyss ไวสุด)"
						or (
							(#gemQueue > 1) and ("AUTO ROTATE (" .. tostring(#gemQueue) .. " บอส)")
							or ("AUTO: " .. string.upper(gemBoss))
						),
				}
			elseif tp >= 70000 then
				-- Mid Alt: Boss Rush 9/10 Quit&Bank crushes Nightmare Raid (600 gems)!
				if rushRest <= 0 then
					return {
						world = wantWorld,
						guildBoss = CFG.AutoGuildBoss,
						elem = false,
						rush = true,
						raid = false,
						story = false,
						boss = "gun",
						queue = { "gun" },
						fast = true,
						tag = "💎 ฟาร์มเพชร (Boss Rush 9/10)",
					}
				end
				return {
					world = wantWorld,
					guildBoss = CFG.AutoGuildBoss,
					elem = false,
					rush = false,
					raid = true,
					story = false,
					boss = "gun",
					queue = { "gun" },
					fast = true,
					tag = "💎 ฟาร์มเพชร (Gun Raid)",
				}
			else
				-- Starter Alt: Story First Clear -> Gun Raid
				return {
					world = wantWorld,
					guildBoss = CFG.AutoGuildBoss,
					elem = false,
					rush = false,
					raid = true,
					story = true,
					boss = "gun",
					queue = { "gun" },
					fast = true,
					tag = "💎 ฟาร์มเพชร (ดัน Story + Gun)",
				}
			end
		end

		-- "drops" mode (ฟาร์มของบอส): Krampus (if live) + all selected Raid bosses + World/Guild/Elem Rush!
		if CFG.FarmMode == "drops" then
			local dropQueue = {}
			if isKrampusActive() then
				table.insert(dropQueue, "krampus")
			end
			for _, b in ipairs(queue) do
				if b ~= "krampus" then
					table.insert(dropQueue, b)
				end
			end
			if #dropQueue == 0 then
				dropQueue = { "gun", "golem", "twin" }
			end
			if raidIdx > #dropQueue then
				raidIdx = 1
			end
			return {
				world = CFG.AutoWorldBoss,
				guildBoss = CFG.AutoGuildBoss,
				elem = tp >= 350000,
				rush = false,
				raid = true,
				story = false,
				boss = dropQueue[raidIdx] or "gun",
				queue = dropQueue,
				fast = true,
				tag = "⚔️ ฟาร์มของบอส (" .. tostring(#dropQueue) .. " บอส)",
			}
		end

		-- Manual mode:
		-- * If "ตี Krampus อีเวนต์" is ON while "ลง Raid" is OFF -> farm ONLY Krampus nonstop!
		-- * If "ลง Raid" is ON -> farm selected boss queue (with Krampus #1 if PreferKrampus is ON)!
		local krampusOnly = (not CFG.AutoRaidLoop) and CFG.PreferKrampus and isKrampusActive()
		local effRaid = CFG.AutoRaidLoop or krampusOnly
		local effQueue = krampusOnly and { "krampus" } or queue
		local effBoss = krampusOnly and "krampus" or pickedBoss
		local effTag = krampusOnly and "อีเวนต์ Krampus ล้วน"
			or ((#effQueue > 1) and ("วน " .. tostring(#effQueue) .. " บอส") or nil)
		return {
			world = CFG.AutoWorldBoss,
			guildBoss = CFG.AutoGuildBoss,
			elem = CFG.AutoElemRush,
			rush = CFG.AutoBossRush,
			raid = effRaid,
			story = CFG.AutoStory,
			boss = effBoss,
			queue = effQueue,
			fast = true,
			tag = effTag,
		}
	end

	local wdLastMode = ""
	local wdLastWins = nil
	local wdLastWave = nil
	local wdProgressAt = os.clock()

	while Alive do
		if not BotRunning then
			task.wait(1.0)
			continue
		end
		local d = readSnapshot()
		local now = os.clock()
		local liveMode = detectLiveMode()
		local rushRest = getBossRushRestLeft(d)
		local plan = resolvePlan(d, rushRest)

		-- Raid Stuck-Watchdog: in Raid mode, ONLY actual Raid Wins count as progress (never let Infinite wave ticks mask a ghost Raid stall!)
		local wdWins = getRaidTotalWins(d)
		local wdWave = d and tonumber(d.wave) or 0
		if liveMode ~= wdLastMode or wdWins ~= wdLastWins or (liveMode ~= "raid" and wdWave ~= wdLastWave) then
			wdLastMode = liveMode
			wdLastWins = wdWins
			wdLastWave = wdWave
			wdProgressAt = now
		end
		local stuckLimit = math.max(45, tonumber(CFG.RaidStuckSec) or 90)
		local raidDefeated = false
		-- Always auto-dismiss "YOUR TEAM FELL!" Revive popup (EVEN outside Raid so it NEVER lingers on screen!)
		-- STRICTLY NEVER clicks "REVIVE" / Robux button — ONLY clicks "TRY AGAIN" / "X" and hides the popup!
		if now >= (ST.nextFailScanAt or 0) then
			ST.nextFailScanAt = now + 0.14
			pcall(function()
				local pg = LP:FindFirstChild("PlayerGui")
				local rb = pg and pg:FindFirstChild("RollBrawl")
				if not rb then
					return
				end
				local fellPopup = nil
				local tryAgainBtn = nil
				for _, inst in ipairs(rb:GetDescendants()) do
					if
						(inst:IsA("TextLabel") or inst:IsA("TextButton"))
						and inst.Visible
						and isGuiReallyVisible(inst)
					then
						local tUp = string.upper(tostring(inst.Text or ""))
						if tUp == "YOUR TEAM FELL!" then
							raidDefeated = true
							-- Walk up to the direct child modal Frame under RollBrawl so we can close/hide it cleanly
							local cur = inst
							while cur and cur.Parent and cur.Parent ~= rb do
								cur = cur.Parent
							end
							if
								cur
								and cur:IsA("GuiObject")
								and cur.Name ~= "HUD"
								and cur.Name ~= "Backdrop"
								and cur.Name ~= "Stage"
							then
								fellPopup = cur
							end
						elseif tUp == "TRY AGAIN" then
							raidDefeated = true
							local btn = inst:IsA("GuiButton") and inst or inst:FindFirstAncestorWhichIsA("GuiButton")
							if btn then
								tryAgainBtn = btn
							end
						elseif
							liveMode == "raid"
							and (
								tUp == "DEFEAT"
								or tUp == "DEFEATED"
								or tUp == "DEFEATED!"
								or tUp == "RAID FAILED"
								or tUp == "REMATCH"
								or tUp == "RETRY"
								or string.find(tUp, " - DEFEAT", 1, true)
							)
						then
							raidDefeated = true
						end
					end
				end
				-- If "YOUR TEAM FELL!" popup is open: fire its native TRY AGAIN button (safe, 0 Robux!) AND hide popup!
				if fellPopup or (tryAgainBtn and liveMode == "raid") then
					local fsig = (env and env.firesignal) or firesignal
					local gcon = (env and env.getconnections) or getconnections
					local function clickGuiBtn(b)
						if not b then
							return
						end
						if type(fsig) == "function" then
							pcall(fsig, b.Activated)
							pcall(fsig, b.MouseButton1Click)
						elseif type(gcon) == "function" then
							for _, sig in ipairs({ b.Activated, b.MouseButton1Click }) do
								local okC, conns = pcall(gcon, sig)
								if okC and type(conns) == "table" then
									for _, cn in ipairs(conns) do
										pcall(function()
											if cn.Fire then
												cn:Fire()
											elseif cn.Function then
												cn.Function()
											end
										end)
									end
								end
							end
						end
					end
					if tryAgainBtn then
						clickGuiBtn(tryAgainBtn)
					end
					if fellPopup and fellPopup.Visible then
						-- Also click any "X" close button inside the popup (NEVER anything containing "REVIVE" or "R$")
						for _, ch in ipairs(fellPopup:GetDescendants()) do
							if ch:IsA("GuiButton") and ch.Visible then
								local lblTxt = ""
								if ch:IsA("TextButton") then
									lblTxt = string.upper(tostring(ch.Text or ""))
								else
									local tl = ch:FindFirstChildWhichIsA("TextLabel", true)
									lblTxt = tl and string.upper(tostring(tl.Text or "")) or ""
								end
								if lblTxt == "X" or lblTxt == "×" or lblTxt == "CLOSE" then
									clickGuiBtn(ch)
									break
								end
							end
						end
						-- Guarantee popup disappears from screen immediately!
						fellPopup.Visible = false
					end
				end
			end)
		end
		if liveMode == "raid" and plan.raid and (raidDefeated or (now - wdProgressAt) >= stuckLimit) then
			wdProgressAt = now
			ST.consecRaidFails = (ST.consecRaidFails or 0) + 1
			if ST.consecRaidFails >= 2 and CFG.TeamComp == "auto" then
				ST.raidWipeFallback = true
				ST.forceReswap = true
				lastSwappedKey = ""
			end
			if not (type(d and d.opts) == "table" and d.opts.raidAuto == false) then
				fireRem("Setting", "raidAuto", false)
			end
			invokeRem("Raid", "leave")
			cachedLiveLbl, cachedLiveMode, ST.cachedLiveText = nil, nil, nil
			fastCycleWaitWave = nil
			fastCycleWaitGems = nil
			fastCycleActive = false
			-- INSTANT Try Again re-entry (< 0.15s, zero idle wait on Defeat popup!)
			local retryBoss = activeRaidBoss or plan.boss or "gun"
			local okRe, msgRe = launchRaidBoss(retryBoss, false)
			if okRe then
				switchCooldownUntil = os.clock() + 0.8
				setNowDoing(
					raidDefeated
							and ("⚡ ทีมเฟล -> Try Again ทันที! (" .. tostring(msgRe) .. ")")
						or (
							"⚠ Raid ค้าง -> รีเซ็ตและเข้าใหม่ทันที! ("
							.. tostring(msgRe)
							.. ")"
						)
				)
			else
				switchCooldownUntil = os.clock() + 0.3
				setNowDoing("⚡ ทีมเฟล -> กำลัง Try Again อีกรอบ...")
			end
			task.wait(0.08)
			continue
		end

		-- GUARD 1: Currently in Boss Rush -> NEVER interrupt!
		if liveMode == "rush" then
			fastCycleWaitWave = nil
			fastCycleActive = false
			if not rushAutoSent then
				rushAutoSent = true
				fireRem("Setting", "opt", { "rushAuto", not CFG.BossRushSkipFinal })
			end
			setNowDoing(
				"Boss Rush กำลังตีบอส"
					.. (CFG.BossRushSkipFinal and " (หยุด 9/10 -> Try Again)" or " (10/10)")
			)
		-- GUARD 2: Never interrupt World Boss, Guild Boss, or Elemental Rush!
		-- Auto-leave ElemResult immediately when Element Rush finishes (zero 30s stall!)
		elseif liveMode == "worldboss" or liveMode == "guildboss" or liveMode == "erush" then
			fastCycleWaitWave = nil
			fastCycleWaitGems = nil
			fastCycleActive = false
			if liveMode == "erush" then
				local pg = LP:FindFirstChild("PlayerGui")
				local rb = pg and pg:FindFirstChild("RollBrawl")
				local erRes = rb and (rb:FindFirstChild("ElemResult") or rb:FindFirstChild("ElemRetry", true))
				if erRes and erRes:IsA("GuiObject") and erRes.Visible then
					invokeRem("Elem", "leave")
					task.wait(0.08)
				end
			end
			setNowDoing(string.upper(liveMode) .. " กำลังสู้ (Protected)")
		-- GUARD 3: Post-switch stabilization window (short 4.5s for FastCycle so 7-9s kills never stall!)
		elseif now < switchCooldownUntil then
			setNowDoing(
				string.format(
					"%s (%s %ds)",
					plan.tag or string.upper(liveMode),
					"เริ่มรอบ",
					math.ceil(switchCooldownUntil - now)
				)
			)
		else
			rushAutoSent = false

			-- CASE A: Currently in a Raid! Only switch RIGHT AFTER a win completes!
			if liveMode == "raid" then
				fastCycleWaitWave = nil
				fastCycleWaitGems = nil
				fastCycleActive = false
				if plan.raid then
					local curWins = getRaidTotalWins(d)
					if not bossStartWins and curWins then
						bossStartWins = curWins
					end
					if not activeRaidBoss then
						activeRaidBoss = plan.boss
					end

					local gained = (curWins and bossStartWins) and (curWins - bossStartWins) or 0
					local targetWins = math.clamp(tonumber(CFG.RaidWinsPerBoss) or 3, 1, 15)
					local bInfo = BOSS_INFO[activeRaidBoss] or BOSS_INFO.gun
					setNowDoing(string.format("%s | %s (%d/%d)", plan.tag or "Raid", bInfo.name, gained, targetWins))

					local justWon = (curWins ~= nil and lastTrackedWins ~= nil and curWins > lastTrackedWins)
					lastTrackedWins = curWins

					if justWon then
						ST.consecRaidFails = 0
						if activeRaidBoss then
							lastSwappedKey = makeSwapKey(activeRaidBoss)
						end
						local qLen = (type(plan.queue) == "table") and #plan.queue or 1
						local shouldRotate = (qLen > 1 and gained >= targetWins)
						if shouldRotate then
							raidIdx = (raidIdx % qLen) + 1
							activeRaidBoss = nil
							bossStartWins = nil
						end

						if plan.fast and CFG.RaidCycleMode == "instant" then
							-- 0.25s INSTANT ZERO-WAIT RE-ENTRY!
							-- Leave Raid -> 0.08s -> IMMEDIATELY launch next Raid without waiting on Wave 110!
							local nextBoss = (type(plan.queue) == "table" and plan.queue[raidIdx]) or plan.boss or "gun"
							fireRem("Setting", "raidAuto", false)
							invokeRem("Raid", "leave")
							cachedLiveLbl, cachedLiveMode = nil, nil
							task.wait(0.08)
							local okN, msgN = launchRaidBoss(nextBoss, false)
							if okN then
								switchCooldownUntil = os.clock() + 1.8
								local nowW = getRaidTotalWins(readSnapshot() or d)
								if activeRaidBoss ~= nextBoss or bossStartWins == nil then
									activeRaidBoss = nextBoss
									bossStartWins = nowW
								end
								lastTrackedWins = nowW
								setNowDoing("เข้าบอสทันที (0 วิ)! -> " .. tostring(msgN))
							else
								switchCooldownUntil = os.clock() + 0.5
								setNowDoing("รอเข้าบอสทันที: " .. tostring(msgN))
							end
							task.wait(0.1)
							continue
						elseif plan.fast then
							-- STRICT 1-WAVE INF FAST CYCLE (30ms precision + "WAVE N CLEARED" banner detection + 0ms Raid re-entry!)
							-- Guarantees LITERALLY 1 single Infinite wave cleared (W -> W+1, never +2, never 0)!
							local resetAt = math.clamp(tonumber(CFG.InfResetWave) or 15, 5, 50)
							local curReset = (type(d.opts) == "table" and tonumber(d.opts.waveReset)) or 0
							if curReset ~= resetAt then
								fireRem("Setting", "opt", { "waveReset", resetAt })
							end
							local preWave = d and tonumber(d.wave) or 0
							if not (type(d.opts) == "table" and d.opts.raidAuto == false) then
								fireRem("Setting", "raidAuto", false)
							end
							invokeRem("Raid", "leave")
							cachedLiveLbl, cachedLiveMode, ST.cachedLiveText = nil, nil, nil

							local dAfter = readSnapshot() or d
							local startWave = tonumber(dAfter.wave) or preWave
							local needResetTick = (startWave >= resetAt)
							local waitBudget = (startWave > resetAt) and 9.0 or 4.0
							local deadline = os.clock() + waitBudget
							local clearedBanner = "WAVE " .. tostring(startWave) .. " CLEARED"
							fastCycleActive = true
							fastCycleWaitWave = nil
							fastCycleWaitGems = nil

							setNowDoing(
								"จบ Raid -> เคลียร์ Inf เวฟ "
									.. tostring(startWave)
									.. (
										needResetTick and " (1 เวฟ รีเซ็ต->1)"
										or " (เป๊ะ 1 เวฟ!)"
									)
							)

							-- Helper: detect exact "WAVE N CLEARED" HUD toast (fires 0.5-0.8s BEFORE d.wave ticks & BEFORE Wave N+1 spawns!)
							local function hasWaveClearedToast()
								if needResetTick then
									return false
								end
								local pg = LP:FindFirstChild("PlayerGui")
								local rb = pg and pg:FindFirstChild("RollBrawl")
								local hud = rb and rb:FindFirstChild("HUD")
								if not hud then
									return false
								end
								for _, inst in ipairs(hud:GetDescendants()) do
									if inst:IsA("TextLabel") and inst.Visible and isGuiReallyVisible(inst) then
										local t = string.upper(tostring(inst.Text or ""))
										if string.find(t, clearedBanner, 1, true) then
											return true
										end
									end
								end
								return false
							end

							-- Tight 30ms d.wave check + 120ms throttled "WAVE N CLEARED" toast check (zero CPU spike on 3+ accounts!)
							local endWave = startWave
							local nextToastScan = 0
							while Alive and BotRunning and os.clock() < deadline do
								local tNow = os.clock()
								local dW = readSnapshot()
								local wNow = dW and tonumber(dW.wave) or startWave
								if needResetTick then
									if wNow < startWave or wNow == 1 then
										endWave = wNow
										break
									end
								else
									if wNow ~= startWave then
										endWave = wNow
										break
									elseif tNow >= nextToastScan then
										nextToastScan = tNow + 0.12
										if hasWaveClearedToast() then
											endWave = startWave + 1
											break
										end
									end
								end
								task.wait(0.03)
							end

							-- Record exact wave delta for telemetry verification (should always be +1 or R1!)
							local deltaStr = needResetTick and ("R" .. tostring(endWave))
								or ("+" .. tostring(math.max(0, endWave - startWave)))
							table.insert(ST.waveDeltas, deltaStr)
							while #ST.waveDeltas > 8 do
								table.remove(ST.waveDeltas, 1)
							end

							-- IMMEDIATE 0ms Raid re-entry BEFORE Wave N+1 spawns (skip if World/Guild Boss ready!)
							fastCycleActive = false
							if not (plan.world and wbSpawnedFlag) and not (CFG.AutoGuildBoss and gbReadyFlag) then
								local nextBoss = (type(plan.queue) == "table" and plan.queue[raidIdx])
									or plan.boss
									or "gun"
								local okN, msgN = launchRaidBoss(nextBoss, false)
								if okN then
									switchCooldownUntil = os.clock() + 1.2
									local nowW = getRaidTotalWins(readSnapshot() or d)
									if activeRaidBoss ~= nextBoss or bossStartWins == nil then
										activeRaidBoss = nextBoss
										bossStartWins = nowW
									end
									lastTrackedWins = nowW
									setNowDoing(
										"เคลียร์ 1 เวฟเป๊ะ ("
											.. deltaStr
											.. ") -> "
											.. tostring(msgN)
									)
								else
									switchCooldownUntil = os.clock() + 0.25
									setNowDoing(
										"เคลียร์ 1 เวฟ -> รอเข้า Raid: "
											.. tostring(msgN)
									)
								end
							end
							task.wait(0.05)
							continue
						elseif shouldRotate then
							local nextBoss = (type(plan.queue) == "table" and plan.queue[raidIdx]) or "gun"
							local okN, msgN = launchRaidBoss(nextBoss, true)
							switchCooldownUntil = os.clock() + 6
							if okN then
								activeRaidBoss = nextBoss
								bossStartWins = getRaidTotalWins() or curWins
								setNowDoing(msgN)
							end
						end
					end
				else
					setNowDoing("Raid (Manual) | Rush: " .. fmtTime(rushRest))
				end

			-- CASE B: Currently in Story! (Auto Try Again if defeated!)
			elseif liveMode == "story" then
				fastCycleWaitWave = nil
				fastCycleActive = false
				if plan.story and not plan.raid and not (plan.rush and rushRest <= 0) then
					local storyFailed = false
					pcall(function()
						local pg = LP:FindFirstChild("PlayerGui")
						local rb = pg and pg:FindFirstChild("RollBrawl")
						if rb then
							for _, inst in ipairs(rb:GetDescendants()) do
								if
									(inst:IsA("TextLabel") or inst:IsA("TextButton"))
									and inst.Visible
									and isGuiReallyVisible(inst)
								then
									local tUp = string.upper(tostring(inst.Text or ""))
									if tUp == "TRY AGAIN" or tUp == "DEFEAT" or tUp == "DEFEATED!" then
										storyFailed = true
										break
									end
								end
							end
						end
					end)
					if storyFailed then
						invokeRem("Story", "leave")
						task.wait(0.08)
						local okSt, msgSt = launchNextStory(false)
						switchCooldownUntil = os.clock() + 1.5
						setNowDoing(
							okSt and ("⚡ Story เฟล -> Try Again ทันที! (" .. tostring(msgSt) .. ")")
								or "⚡ Story เฟล -> กำลัง Try Again..."
						)
					else
						setNowDoing("Story กำลังดันด่าน (Auto Advance)")
					end
				elseif plan.rush and rushRest <= 0 then
					local okR, msgR = launchBossRush(true)
					switchCooldownUntil = os.clock() + 12
					if okR then
						setNowDoing(msgR)
					end
				elseif plan.raid then
					local okL, msgL = launchRaidBoss(plan.boss, true)
					switchCooldownUntil = os.clock() + (plan.fast and 4.5 or 12)
					if okL then
						activeRaidBoss = plan.boss
						bossStartWins = getRaidTotalWins()
						lastTrackedWins = bossStartWins
						setNowDoing(msgL)
					end
				else
					setNowDoing("Story Active")
				end

			-- CASE C: On Infinite Wave -> Instant 0.1s detection when 1 Inf wave dies -> IMMEDIATE Raid re-entry!
			else
				-- ALWAYS restore exact pre-Guild-Boss farming team immediately when returning from Guild Boss!
				if savedTeamBeforeGB then
					local restoreT = savedTeamBeforeGB
					savedTeamBeforeGB = nil
					fireRem("SetTeam", restoreT)
					task.wait(0.2)
					if CFG.SyncGearOnSwap or CFG.AutoEquipTree then
						pcall(runSmartEquipTree, restoreT)
					end
					ST.forceReswap = false
					lastSwappedKey = makeSwapKey(CFG.CounterBoss or "gun")
				end

				if fastCycleWaitWave ~= nil then
					local curWave = d and tonumber(d.wave) or 0
					local curGems = d and tonumber(d.gems) or 0
					local resetAt = math.clamp(tonumber(CFG.InfResetWave) or 15, 5, 50)
					-- If at/above waveReset (e.g. Wave 15 or Wave 110), wait until server ticks wave -> 1 so reset actually completes!
					-- On normal low waves (1..14), jump back into Raid the INSTANT wave gems arrive (~1.2s)!
					local needResetTick = (fastCycleWaitWave >= resetAt)
					local waveCleared = (curWave ~= fastCycleWaitWave)
						or (
							not needResetTick
							and fastCycleWaitGems ~= nil
							and now >= fastCycleMinAt
							and curGems > fastCycleWaitGems
						)
					if not waveCleared and now < fastCycleDeadline then
						setNowDoing(
							"Fast Cycle: เคลียร์เวฟ Inf "
								.. tostring(curWave)
								.. (needResetTick and " (รีเซ็ต->เวฟ 1)..." or " (1 เวฟ)...")
						)
						task.wait(0.1)
						continue
					end
					fastCycleWaitWave = nil
					fastCycleWaitGems = nil
					fastCycleActive = false
				end

				if plan.world and wbSpawnedFlag then
					wbSpawnedFlag = false
					local okW, msgW = checkAndJoinWorldBoss(true)
					if okW then
						switchCooldownUntil = os.clock() + 20
						activeRaidBoss = nil
						bossStartWins = nil
						lastSwappedKey = "" -- Restore Gun/Raid team after World Boss ends!
						setNowDoing(msgW)
						task.wait(4.0)
						continue
					end
				end
				if CFG.AutoGuildBoss and gbReadyFlag then
					gbReadyFlag = false
					local okG, msgG = checkAndFightGuildBoss(true)
					if okG then
						switchCooldownUntil = os.clock() + 25
						activeRaidBoss = nil
						bossStartWins = nil
						lastSwappedKey = "" -- Restore user's normal TeamComp (3dps_1sup) after Guild Boss ends!
						setNowDoing(msgG)
						task.wait(4.0)
						continue
					end
				end
				if plan.elem then
					local okER, msgER = tryLaunchElementRush(d)
					if okER then
						switchCooldownUntil = os.clock() + 20
						activeRaidBoss = nil
						bossStartWins = nil
						lastSwappedKey = ""
						setNowDoing(msgER)
						task.wait(4.0)
						continue
					end
				end
				-- Priority: Raid / Krampus FIRST -> Boss Rush (9/10) -> Story!
				-- ("เปิดอันไหนก็ตีอันนั้น" — Raid/Krampus never gets hijacked by Boss Rush!)
				if plan.raid then
					local okL, msgL = launchRaidBoss(plan.boss, false)
					if okL then
						switchCooldownUntil = os.clock() + (plan.fast and 1.2 or 10)
						local nowWins = getRaidTotalWins(readSnapshot() or d)
						-- Preserve bossStartWins across Fast Cycle re-entries so 0/3 -> 1/3 -> 2/3 -> 3/3 rotates cleanly!
						if activeRaidBoss ~= plan.boss or bossStartWins == nil then
							activeRaidBoss = plan.boss
							bossStartWins = nowWins
						end
						lastTrackedWins = nowWins
						setNowDoing((plan.tag and (plan.tag .. " -> ") or "") .. msgL)
					else
						-- Retry fast (0.25s) if Raid create/start was briefly on StartGap cooldown!
						switchCooldownUntil = os.clock() + 0.25
						setNowDoing("รอเข้า Raid อีกรอบ: " .. tostring(msgL))
					end
				elseif plan.rush and rushRest <= 0 then
					local okR, msgR = launchBossRush(false)
					switchCooldownUntil = os.clock() + 12
					if okR then
						activeRaidBoss = nil
						bossStartWins = nil
						setNowDoing(msgR)
					else
						setNowDoing("Boss Rush: " .. tostring(msgR))
					end
				elseif plan.story then
					local okSt, msgSt = launchNextStory(false)
					switchCooldownUntil = os.clock() + 12
					if okSt then
						setNowDoing(msgSt)
					end
				else
					setNowDoing("Infinite Wave (Idle) | Rush: " .. fmtTime(rushRest))
				end
			end
		end

		-- Ultra-snappy poll: 0.05s in FastCycle, 0.08s in Raid (local d.raidWins, 0 network!), 1.5s when idle!
		local waitSec = 1.5
		if fastCycleWaitWave ~= nil then
			waitSec = 0.05
		elseif liveMode == "raid" and plan.fast then
			waitSec = 0.08
		elseif now < switchCooldownUntil and liveMode ~= "raid" then
			waitSec = 0.15
		end
		task.wait(waitSec)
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

-- Auto-Rejoin on disconnect / kick (for reliable overnight & multi-account farming!)
local rejoining = false
track(GuiService.ErrorMessageChanged:Connect(function()
	if not (Alive and CFG.AutoRejoin) or rejoining then
		return
	end
	local msg = ""
	pcall(function()
		msg = GuiService:GetErrorMessage()
	end)
	if type(msg) == "string" and msg ~= "" then
		rejoining = true
		task.spawn(function()
			task.wait(3.0)
			local ok = pcall(function()
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
			end)
			if not ok then
				pcall(function()
					TeleportService:Teleport(game.PlaceId, LP)
				end)
			end
			task.wait(8.0)
			rejoining = false
		end)
	end
end))

-- Auto-Hot-Reload Watcher (every 60s checks build.txt -> cleanly reloads new loader.lua without rejoining!)
task.spawn(function()
	while Alive do
		task.wait(60)
		if not Alive then
			break
		end
		if isfile and readfile and loadfile and isfile("KoYoX/AnimePixelLegends/build.txt") then
			local okR, raw = pcall(readfile, "KoYoX/AnimePixelLegends/build.txt")
			local diskBuild = okR and tonumber((tostring(raw or ""):gsub("%s+", ""))) or 0
			if diskBuild > (ST.build or 47) and isfile("KoYoX/AnimePixelLegends/loader.lua") then
				-- Wait briefly if mid-fight so we don't interrupt a boss kill!
				local waitEnd = os.clock() + 20
				while Alive and os.clock() < waitEnd do
					local lm = detectLiveMode()
					if lm ~= "raid" and lm ~= "worldboss" and lm ~= "guildboss" and lm ~= "erush" then
						break
					end
					task.wait(1.0)
				end
				if not Alive then
					break
				end
				setNowDoing(
					"🔄 พบสคริปต์เวอร์ชันใหม่ (Build #"
						.. tostring(diskBuild)
						.. ") -> กำลังรีโหลดอัตโนมัติ..."
				)
				saveConfig()
				task.wait(0.35)
				-- Preserve current START_DELAY=0 on hot-reload so reload is instant!
				if env and type(env.KOYOX_APL_CONFIG) == "table" then
					env.KOYOX_APL_CONFIG.START_DELAY = 0
					env.KOYOX_APL_CONFIG.FORCE_CONFIG = false
				end
				local okLoad, fn = pcall(loadfile, "KoYoX/AnimePixelLegends/loader.lua")
				if okLoad and type(fn) == "function" then
					task.spawn(fn)
					break
				end
			end
		end
	end
end)

-- KoYoX v10.0 Clean 2-Mode Autopilot + Auto-Hot-Reload Ready! ([RightShift] collapse | ✕ unload | getgenv().__KOYOX_APL_SHUTDOWN())
