--====================================================================
--  KOYOX HUB v8.0 | Kuromi Velvet Pro Launcher Edition
--  Run in any game: loadfile("KoYoX/Hub.lua")()
--  Powered by KoYoX/KoYoX_UI.lua (Cozy Dark-Purple Pastel Engine)
--  NEW v8.0: Hero Spotlight, Category Pills, Star Favorites, Per-Card
--            Copy Loadstring / Stop, Quick ESP/Hop/AFK Strip, Server Hop!
--  Hotkeys: [RightShift] Minimize to Bubble | [End] Silent Stealth Hide
--====================================================================

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G
local START_TIME = os.clock()

-- Persistent Hub Config (Favorites, Anti-AFK, Auto-Launch)
local HUB_CFG_FILE = "KoYoX/hub_cfg.json"
local HUB_CFG = {
	Favs = {},
	AntiAFK = true,
	AutoLaunch = false,
	FPSCap = 0,
}
if isfile and readfile and isfile(HUB_CFG_FILE) then
	local okR, raw = pcall(readfile, HUB_CFG_FILE)
	if okR and type(raw) == "string" and raw ~= "" then
		local okD, dec = pcall(HttpService.JSONDecode, HttpService, raw)
		if okD and type(dec) == "table" then
			if type(dec.Favs) == "table" then HUB_CFG.Favs = dec.Favs end
			if type(dec.AntiAFK) == "boolean" then HUB_CFG.AntiAFK = dec.AntiAFK end
			if type(dec.AutoLaunch) == "boolean" then HUB_CFG.AutoLaunch = dec.AutoLaunch end
			if type(dec.FPSCap) == "number" then HUB_CFG.FPSCap = dec.FPSCap end
		end
	end
end
local function saveHubCfg()
	if not writefile then return end
	if makefolder and (not isfolder or not isfolder("KoYoX")) then pcall(makefolder, "KoYoX") end
	local okE, enc = pcall(HttpService.JSONEncode, HttpService, HUB_CFG)
	if okE and type(enc) == "string" then pcall(writefile, HUB_CFG_FILE, enc) end
end
if HUB_CFG.FPSCap and HUB_CFG.FPSCap >= 30 then
	local capFn = (env and env.setfpscap) or setfpscap
	if type(capFn) == "function" then pcall(capFn, HUB_CFG.FPSCap) end
end

-- Clean up previous Hub instance on re-execute
if env and type(env.__KOYOX_HUB_SHUTDOWN) == "function" then
	pcall(env.__KOYOX_HUB_SHUTDOWN, true)
	env.__KOYOX_HUB_SHUTDOWN = nil
	task.wait(0.05)
end

-- Auto-start local FileBridge silently if installed on dev PC
local bridgeOnline = (env and type(env.__AB_SHUTDOWN) == "function")
if not bridgeOnline then
	for _, bp in ipairs({ "KoYoX/FileBridge.lua", "FileBridge.lua" }) do
		if loadfile and isfile and isfile(bp) then
			local fn = loadfile(bp)
			if fn then
				task.spawn(function()
					pcall(fn)
				end)
				bridgeOnline = true
				break
			end
		end
	end
end

-- Load Shared KoYoX UI Engine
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
				warn("[KoYoX Hub] KoYoX_UI load error: " .. tostring(res))
			end
		else
			warn("[KoYoX Hub] KoYoX_UI compile error: " .. tostring(err))
		end
	end
end
if not KoYoXUI then
	warn("[KoYoX Hub] Missing KoYoX/KoYoX_UI.lua!")
	return
end

-- ====================================================================
-- Supported Games Registry (26 Maps Ready)
-- ====================================================================
local GAMES = {
	{
		id = "StandupRight",
		name = "Stand Upright: Rebooted",
		subtitle = "Auto Farm  |  Raid 150/250  |  Auto Roll",
		loaders = { "KoYoX/StandupRight/loader.lua", "StandupRight/loader.lua" },
		thumbPlaceId = 79070707491866,
		placeIds = { [79070707491866] = true, [113146341926613] = true },
		gameIds = {},
		keywords = { "stand upright" },
		shutdownKey = "__SUR_SHUTDOWN",
		accent = Color3.fromRGB(134, 240, 196),
	},
	{
		id = "ShinobiOrigins",
		name = "Shinobi Origins",
		subtitle = "Auto Quest  |  Lock-On  |  Kuromu  |  Roll",
		loaders = { "KoYoX/ShinobiOrigins/loader.lua", "ShinobiOrigins/loader.lua" },
		thumbPlaceId = 134359460940511,
		placeIds = { [134359460940511] = true },
		gameIds = {},
		keywords = { "shinobi origins" },
		shutdownKey = "__SO_SHUTDOWN",
		accent = Color3.fromRGB(140, 224, 255),
	},
	{
		id = "BizarreStandForge",
		name = "+1 Bizarre Stand Forge",
		subtitle = "Auto Stage  |  Auto Forge  |  Rebirth",
		loaders = { "KoYoX/BizarreStandForge/loader.lua", "BizarreStandForge/loader.lua" },
		thumbPlaceId = 82792628252709,
		placeIds = { [82792628252709] = true },
		gameIds = { [10778555881] = true },
		keywords = { "bizarre stand forge", "stand forge" },
		shutdownKey = "__BSF_SHUTDOWN",
		accent = Color3.fromRGB(192, 155, 255),
	},
	{
		id = "PrimalEvolved",
		name = "PRIMAL: Evolved Clover",
		subtitle = "Safe Read-Only Dino ESP  |  Torpor  |  Ores",
		loaders = { "KoYoX/PrimalEvolved/loader.lua", "PrimalEvolved/loader.lua" },
		thumbPlaceId = 125045292314887,
		placeIds = { [125045292314887] = true },
		gameIds = { [10775092853] = true },
		keywords = { "primal", "evolved clover" },
		shutdownKey = "__KOYOX_PRIMAL_SHUTDOWN",
		accent = Color3.fromRGB(255, 184, 130),
	},
	{
		id = "SpinAndHide",
		name = "Spin and Hide",
		subtitle = "Smart Role ESP  |  Radar  |  Medkits  |  Guns",
		loaders = { "KoYoX/SpinAndHide/loader.lua", "SpinAndHide/loader.lua" },
		thumbPlaceId = 122378709558996,
		placeIds = { [122378709558996] = true },
		gameIds = { [10775439496] = true },
		keywords = { "spin and hide", "spin & hide" },
		shutdownKey = "__KOYOX_SH_SHUTDOWN",
		accent = Color3.fromRGB(255, 143, 196),
	},
	{
		id = "BuildABoat",
		name = "Build A Boat For Treasure",
		subtitle = "Auto Gold Farm 1-10  |  Auto Claim  |  Stats HUD",
		loaders = { "KoYoX/BuildABoat/loader.lua", "BuildABoat/loader.lua" },
		thumbPlaceId = 537413528,
		placeIds = { [537413528] = true },
		gameIds = { [210851291] = true },
		keywords = { "build a boat" },
		shutdownKey = "__KOYOX_BABFT_SHUTDOWN",
		accent = Color3.fromRGB(255, 224, 130),
	},
	{
		id = "Brookhaven",
		name = "Brookhaven RP",
		subtitle = "Music Library  |  Player Tools  |  Protections",
		loaders = { "KoYoX/Brookhaven/loader.lua", "Brookhaven/loader.lua" },
		thumbPlaceId = 4924922222,
		placeIds = { [4924922222] = true },
		gameIds = {},
		keywords = { "brookhaven" },
		shutdownKey = "__KOYOX_BROOK_SHUTDOWN",
		accent = Color3.fromRGB(165, 224, 255),
	},
	{
		id = "Fisch",
		name = "Fisch",
		subtitle = "Auto Fish  |  Auto Sell  |  Island Teleport",
		loaders = { "KoYoX/Fisch/loader.lua", "Fisch/loader.lua" },
		thumbPlaceId = 16732694052,
		placeIds = { [16732694052] = true },
		gameIds = {},
		keywords = { "fisch" },
		shutdownKey = "__KOYOX_FISCH_SHUTDOWN",
		accent = Color3.fromRGB(128, 232, 220),
	},
	{
		id = "ISailueatarchiwa",
		name = "Lineage I (Sailueatarchiwa)",
		subtitle = "Movement  |  FPS Booster  |  Player Utility",
		loaders = { "KoYoX/ISailueatarchiwa/loader.lua", "ISailueatarchiwa/loader.lua" },
		thumbPlaceId = 77747658251236,
		placeIds = { [77747658251236] = true, [104761395312874] = true },
		gameIds = {},
		keywords = { "sailueat", "archiwa", "lineage" },
		shutdownKey = "__KOYOX_LINEAGE_SHUTDOWN",
		accent = Color3.fromRGB(255, 168, 178),
	},
	{
		id = "MahanakhonRacing",
		name = "Mahanakhon Racing",
		subtitle = "Auto Mechanic  |  Kaitun  |  ECU Tune  |  Shop",
		loaders = { "KoYoX/MahanakhonRacing/loader.lua", "MahanakhonRacing/loader.lua" },
		thumbPlaceId = 104549080643413,
		placeIds = { [104549080643413] = true },
		gameIds = { [10771935715] = true },
		keywords = { "mahanakhon" },
		shutdownKey = "__KOYOX_MAHANAKHON_SHUTDOWN",
		accent = Color3.fromRGB(255, 198, 128),
	},
	{
		id = "RiverHunter",
		name = "River Hunter",
		subtitle = "Auto Fish  |  Boats  |  Aquarium  |  Boss  |  ESP",
		loaders = { "KoYoX/RiverHunter/loader.lua", "RiverHunter/loader.lua" },
		thumbPlaceId = 92700843475315,
		placeIds = { [92700843475315] = true },
		gameIds = { [10774769300] = true },
		keywords = { "river hunter" },
		shutdownKey = "__KOYOX_RIVER_SHUTDOWN",
		accent = Color3.fromRGB(145, 240, 215),
	},
	{
		id = "SniperArena",
		name = "Sniper Arena",
		subtitle = "ESP  |  Combat Tools  |  Skins  |  Keybinds",
		loaders = { "KoYoX/SniperArena/loader.lua", "SniperArena/loader.lua" },
		thumbPlaceId = 9534705677,
		placeIds = { [9534705677] = true },
		gameIds = { [9534705677] = true },
		keywords = { "sniper arena" },
		shutdownKey = "__KOYOX_SNIPER_SHUTDOWN",
		accent = Color3.fromRGB(245, 148, 214),
	},
	{
		id = "UrbanReload",
		name = "Urban Reload",
		subtitle = "ESP  |  HUD  |  Cases  |  Auto Farm",
		loaders = { "KoYoX/UrbanReload/loader.lua", "UrbanReload/loader.lua" },
		thumbPlaceId = 84448037861644,
		placeIds = { [84448037861644] = true },
		gameIds = {},
		keywords = { "urban reload" },
		shutdownKey = "__KOYOX_URBAN_SHUTDOWN",
		accent = Color3.fromRGB(190, 172, 255),
	},
	{
		id = "EightBallDuels",
		name = "8 Ball Duels",
		subtitle = "3D Guide Lines  |  Auto Aim  |  Auto Shoot",
		loaders = { "KoYoX/EightBallDuels/loader.lua", "EightBallDuels/loader.lua" },
		thumbPlaceId = 116921506811323,
		placeIds = { [116921506811323] = true },
		gameIds = {},
		keywords = { "8 ball", "eight ball", "pool" },
		shutdownKey = "__KOYOX_8BALL_SHUTDOWN",
		accent = Color3.fromRGB(145, 238, 195),
	},
	{
		id = "StandingUpright",
		name = "Standing Upright",
		subtitle = "PvE Farm & Mastery  |  Item/Rift ESP  |  Auto Roll",
		loaders = { "KoYoX/StandingUpright/loader.lua", "StandingUpright/loader.lua" },
		thumbPlaceId = 134860264068285,
		placeIds = { [134860264068285] = true },
		gameIds = { [10764521038] = true },
		keywords = { "standing upright" },
		shutdownKey = "__KOYOX_SU_SHUTDOWN",
		accent = Color3.fromRGB(255, 165, 215),
	},
	{
		id = "RarestThaiWord",
		name = "Rarest Thai Word",
		subtitle = "117-Topic Rare Word Helper  |  Word Bank Viewer  |  Fast AFK  |  AI",
		loaders = { "KoYoX/RarestThaiWord/loader.lua", "RarestThaiWord/loader.lua" },
		thumbPlaceId = 119866158411639,
		placeIds = { [119866158411639] = true },
		gameIds = { [10776383589] = true },
		keywords = { "rarest thai word" },
		shutdownKey = "__KOYOX_RTW_SHUTDOWN",
		accent = Color3.fromRGB(255, 204, 72),
	},
	{
		id = "AmuletStreet",
		name = "Amulet Street (ถนนพระเครื่อง)",
		subtitle = "Auto Amulet  |  Tomb Excavation  |  Market  |  Teleport",
		loaders = { "KoYoX/AmuletStreet/loader.lua", "AmuletStreet/loader.lua" },
		thumbPlaceId = 116750055341696,
		placeIds = { [116750055341696] = true },
		gameIds = {},
		keywords = { "amulet street", "amulet road", "ถนนพระเครื่อง" },
		shutdownKey = "__KOYOX_AMULET_SHUTDOWN",
		accent = Color3.fromRGB(255, 212, 118),
	},
	{
		id = "KontaiNative",
		name = "Native Southerner (คนใต้เนทีฟ)",
		subtitle = "Auto Fish  |  Rubber Farm  |  Boats  |  Market  |  Teleport",
		loaders = { "KoYoX/KontaiNative/loader.lua", "KontaiNative/loader.lua" },
		thumbPlaceId = 129481103505596,
		placeIds = { [129481103505596] = true },
		gameIds = {},
		keywords = { "native southerner", "คนใต้เนทีฟ", "kontai" },
		shutdownKey = "__KOYOX_KONTAI_SHUTDOWN",
		accent = Color3.fromRGB(122, 232, 186),
	},
	{
		id = "MurderMystery2",
		name = "Murder Mystery 2",
		subtitle = "Role ESP  |  Coin Farm  |  Sheriff/Murderer  |  Teleport",
		loaders = { "KoYoX/MurderMystery2/loader.lua", "MurderMystery2/loader.lua" },
		thumbPlaceId = 142823291,
		placeIds = { [142823291] = true },
		gameIds = {},
		keywords = { "murder mystery 2", "mm2" },
		shutdownKey = "__KOYOX_MM2_SHUTDOWN",
		accent = Color3.fromRGB(255, 118, 142),
	},
	{
		id = "PrisonLife",
		name = "Prison Life",
		subtitle = "Gun Mods  |  Combat  |  Arrest/Kill Aura  |  Teleports",
		loaders = { "KoYoX/PrisonLife/loader.lua", "PrisonLife/loader.lua" },
		thumbPlaceId = 155615604,
		placeIds = { [155615604] = true },
		gameIds = {},
		keywords = { "prison life" },
		shutdownKey = "__KOYOX_PRISON_SHUTDOWN",
		accent = Color3.fromRGB(142, 198, 255),
	},
	{
		id = "BladeBall",
		name = "Blade Ball",
		subtitle = "Auto Parry  |  Auto Spam  |  Curve Control  |  Ability ESP",
		loaders = { "KoYoX/BladeBall/loader.lua", "BladeBall/loader.lua" },
		thumbPlaceId = 13772394625,
		placeIds = { [13772394625] = true },
		gameIds = { [4777817887] = true },
		keywords = { "blade ball" },
		shutdownKey = "__KOYOX_BLADEBALL_SHUTDOWN",
		accent = Color3.fromRGB(255, 138, 206),
	},
	{
		id = "NightsInTheForest",
		name = "99 Nights in the Forest",
		subtitle = "Auto Survival  |  Item/Mob ESP  |  Combat  |  Teleports",
		loaders = { "KoYoX/NightsInTheForest/loader.lua", "NightsInTheForest/loader.lua" },
		thumbPlaceId = 79546208627805,
		placeIds = { [79546208627805] = true, [126509999114328] = true },
		gameIds = {},
		keywords = { "99 nights", "nights in the forest" },
		shutdownKey = "__KOYOX_99NIGHTS_SHUTDOWN",
		accent = Color3.fromRGB(162, 236, 174),
	},
	{
		id = "IllegalSoccer",
		name = "Illegal Soccer",
		subtitle = "Curve Shot  |  Auto-Dodge  |  Unlimited Stamina  |  Ball Arc ESP",
		loaders = { "KoYoX/IllegalSoccer/loader.lua", "IllegalSoccer/loader.lua" },
		thumbPlaceId = 126987974021910,
		placeIds = { [126987974021910] = true },
		gameIds = { [10155360168] = true },
		keywords = { "illegal soccer" },
		shutdownKey = "__KOYOX_IS_SHUTDOWN",
		accent = Color3.fromRGB(134, 240, 196),
	},
	{
		id = "AnimePixelLegends",
		name = "Anime Pixel Legends",
		subtitle = "Tactical Counter-Team AI  |  Gear Tree  |  Boss Rush  |  50x Summon",
		loaders = { "KoYoX/AnimePixelLegends/loader.lua", "AnimePixelLegends/loader.lua" },
		thumbPlaceId = 127888232241302,
		placeIds = { [127888232241302] = true },
		gameIds = { [10774764208] = true },
		keywords = { "anime pixel" },
		shutdownKey = "__KOYOX_APL_SHUTDOWN",
		accent = Color3.fromRGB(255, 204, 112),
	},
	{
		id = "Suwana",
		name = "Suwana Hub",
		subtitle = "Auto Farm  |  Fish Zone  |  FOV  |  KoYoX Branded",
		loaders = { "KoYoX/Suwana/loader.lua", "Suwana/loader.lua" },
		thumbPlaceId = 0,
		placeIds = {},
		gameIds = {},
		keywords = { "suwana", "สุวรรณ" },
		shutdownKey = "__NOVA_SUWANA_STOP",
		accent = Color3.fromRGB(130, 224, 255),
	},
	{
		id = "RedKnifeDuel",
		name = "ดวลมีดสีแดง (Red Knife Duel)",
		subtitle = "Combat & PvP Tools  |  KoYoX Launcher",
		loaders = { "KoYoX/RedKnifeDuel/loader.lua", "RedKnifeDuel/loader.lua" },
		thumbPlaceId = 0,
		placeIds = {},
		gameIds = {},
		keywords = { "ดวลมีด", "knife duel", "red knife" },
		shutdownKey = "__KOYOX_REDKNIFE_SHUTDOWN",
		accent = Color3.fromRGB(255, 118, 142),
	},
}

local currentGameName = "Place " .. tostring(game.PlaceId)
do
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
	if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
		currentGameName = info.Name
	end
end

local function isGameMatched(g)
	local pid, gid = game.PlaceId, game.GameId
	if g.placeIds[pid] or g.gameIds[gid] then
		return true
	end
	local low = string.lower(currentGameName)
	for _, kw in ipairs(g.keywords) do
		if string.find(low, kw, 1, true) then
			return true
		end
	end
	return false
end

local function isScriptRunning(sdKey)
	return env ~= nil and type(env[sdKey]) == "function"
end

local CLOUD_RAW = (env and type(env.__KOYOX_RAW) == "string" and env.__KOYOX_RAW ~= "")
	and env.__KOYOX_RAW
	or "https://raw.githubusercontent.com/Kyzxcv/KoYoX-Hub/main/"

local function inferRunUrl(paths)
	local p = paths and paths[1]
	if type(p) ~= "string" then return nil end
	local clean = p:gsub("^KoYoX/", "")
	if clean == "Extras/ESP_Universal.lua" then
		return CLOUD_RAW .. "run/ESP.lua"
	end
	local gameId = clean:match("^([^/]+)/loader%.lua$")
	if gameId then
		return CLOUD_RAW .. "run/" .. gameId .. ".lua"
	end
	return nil
end

local function httpGetStream(url)
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if ok and type(body) == "string" and #body > 0 then return true, body end
	local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
		or request or http_request
	if type(reqFn) == "function" then
		local okR, resp = pcall(reqFn, { Url = url, Method = "GET" })
		if okR and type(resp) == "table" and tonumber(resp.StatusCode) == 200 and type(resp.Body) == "string" then
			return true, resp.Body
		end
	end
	return false, tostring(body)
end

local function runFileAsync(paths, label, onErr, onStatus)
	-- 1. Dev Local-First: if local file exists on disk (e.g. FileBridge dev PC), run it immediately!
	local found = nil
	for _, p in ipairs(paths) do
		if isfile and isfile(p) then
			found = p
			break
		end
	end
	if found and loadfile then
		local fn, err = loadfile(found)
		if not fn then
			if onErr then onErr("Load error: " .. tostring(err)) end
			return false
		end
		task.spawn(function()
			local ok, rErr = pcall(fn)
			if not ok then
				warn("[KoYoX Hub] " .. tostring(label) .. " error: " .. tostring(rErr))
			end
		end)
		return true
	end

	-- 2. Pure Cloud Stream: run standalone loadstring(game:HttpGet(".../run/<Game>.lua"))() in RAM!
	local runUrl = inferRunUrl(paths)
	if not runUrl then
		if onErr then onErr("File not found: " .. tostring(paths[1])) end
		return false
	end
	if type(onStatus) == "function" then pcall(onStatus, "Streaming...") end
	local okH, body = httpGetStream(runUrl .. "?t=" .. tostring(os.time()))
	if not okH then
		if onErr then onErr("Cloud stream failed: " .. tostring(body)) end
		return false
	end
	local fn, err = loadstring(body, "@" .. tostring(label))
	if not fn then
		if onErr then onErr("Compile error: " .. tostring(err)) end
		return false
	end
	task.spawn(function()
		local ok, rErr = pcall(fn)
		if not ok then
			warn("[KoYoX Hub] " .. tostring(label) .. " stream error: " .. tostring(rErr))
		end
	end)
	return true
end

local function getGameCategory(id)
	local m = {
		RarestThaiWord = "thai", AmuletStreet = "thai", KontaiNative = "thai",
		MahanakhonRacing = "thai", RiverHunter = "thai", ISailueatarchiwa = "thai",
		Suwana = "thai", RedKnifeDuel = "thai",
		StandupRight = "anime", StandingUpright = "anime", BizarreStandForge = "anime",
		ShinobiOrigins = "anime", BladeBall = "anime", AnimePixelLegends = "anime",
		NightsInTheForest = "action", MurderMystery2 = "action", PrisonLife = "action",
		SniperArena = "action", UrbanReload = "action", SpinAndHide = "action", IllegalSoccer = "action",
		PrimalEvolved = "sim", BuildABoat = "sim", Fisch = "sim",
		Brookhaven = "sim", EightBallDuels = "sim",
	}
	return m[id] or "sim"
end

local function copyToClipboard(text)
	local clip = (env and (env.setclipboard or env.toclipboard)) or setclipboard or toclipboard
	if type(clip) == "function" then
		local ok = pcall(clip, tostring(text))
		return ok
	end
	return false
end

local function makeLoadstringForId(id)
	local url = (id == "ESP") and (CLOUD_RAW .. "run/ESP.lua")
		or (id == "HUB") and (CLOUD_RAW .. "Load.lua")
		or (CLOUD_RAW .. "run/" .. tostring(id) .. ".lua")
	return string.format('loadstring(game:HttpGet("%s"))()', url)
end

-- Sort so matched game -> Favorites -> Alphabetical!
local sortedGames = {}
local anyMatched = false
local matchedGame = nil
for _, g in ipairs(GAMES) do
	g.cat = getGameCategory(g.id)
	local m = isGameMatched(g)
	if m then
		anyMatched = true
		if not matchedGame then matchedGame = g end
	end
	table.insert(sortedGames, { g = g, matched = m })
end
table.sort(sortedGames, function(a, b)
	if a.matched ~= b.matched then return a.matched end
	local fa = HUB_CFG.Favs[a.g.id] == true
	local fb = HUB_CFG.Favs[b.g.id] == true
	if fa ~= fb then return fa end
	return a.g.name < b.g.name
end)

-- ====================================================================
-- Create Kuromi Velvet Main Window
-- ====================================================================
local Win = KoYoXUI.CreateWindow({
	GuiName = "KoYoX_VisualHub_UI",
	Title = "KOYOX HUB",
	Subtitle = "PRO EDITION",
	Version = "v8.1",
	Badge = bridgeOnline and "BRIDGE" or "PRO",
	BubbleTag = "HUB",
	Width = 980,
	Height = 620,
	Splash = true,
})
if env then
	env.__KOYOX_HUB_SHUTDOWN = Win.Destroy
end

-- Built-in Lightweight Anti-AFK Shield
local afkConn = LP.Idled:Connect(function()
	if HUB_CFG.AntiAFK then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)
Win.OnDestroy(function()
	if afkConn then pcall(function() afkConn:Disconnect() end) end
end)

local T = Win.Theme
local new, corner, stroke, tween, mkLabel, drawIcon =
	KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Tween, KoYoXUI.Label, KoYoXUI.DrawIcon
local Bold, Medium, Regular, Black =
	Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham, Enum.Font.GothamBlack

-- Smart Cross-Game Warp + Auto-Run on Arrival (via queue_on_teleport!)
local warpingGame = nil
local tpFailConn = TeleportService.TeleportInitFailed:Connect(function(plr, res, errMsg)
	if plr ~= LP or not warpingGame then return end
	local g = warpingGame
	warpingGame = nil
	local gameUrl = string.format("https://www.roblox.com/games/%d", g.thumbPlaceId)
	copyToClipboard(gameUrl)
	Win.Notify(
		"Warp Blocked by Server",
		"Copied game link (" .. tostring(res.Name) .. "): paste in browser to join " .. g.name,
		T.Yellow
	)
end)
Win.OnDestroy(function()
	if tpFailConn then pcall(function() tpFailConn:Disconnect() end) end
end)

local function warpToGame(g)
	if not g or not g.thumbPlaceId then return end
	warpingGame = g
	-- Queue automatic script launch upon arrival if executor supports queue_on_teleport!
	local qFn = (env and (env.queue_on_teleport or env.queueonteleport or (env.syn and env.syn.queue_on_teleport)))
		or queue_on_teleport or queueonteleport
	local queued = false
	if type(qFn) == "function" then
		local runUrl = CLOUD_RAW .. "run/" .. tostring(g.id) .. ".lua"
		local localPath = "KoYoX/" .. tostring(g.id) .. "/loader.lua"
		local autoCode = string.format([[
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1.5)
if isfile and loadfile and isfile(%q) then
	local fn = loadfile(%q)
	if fn then task.spawn(function() pcall(fn) end) return end
end
loadstring(game:HttpGet(%q))()
]], localPath, localPath, runUrl)
		queued = pcall(qFn, autoCode)
	end
	Win.Notify(
		"Warping to " .. g.name,
		queued and "Teleporting + Script will Auto-Run when you arrive!" or "Teleporting to " .. g.name .. "...",
		T.Mint
	)
	task.spawn(function()
		local ok, err = pcall(function()
			TeleportService:Teleport(g.thumbPlaceId, LP)
		end)
		if not ok then
			warpingGame = nil
			copyToClipboard(string.format("https://www.roblox.com/games/%d", g.thumbPlaceId))
			Win.Notify("Warp Error", "Copied game link instead (" .. tostring(err):sub(1, 50) .. ")", T.Yellow)
		end
	end)
end

-- Smart Server Hop Helper (Low-Player Public Server via Roblox Games API)
local hoppingNow = false
local function doServerHop(preferActive)
	if hoppingNow then return end
	hoppingNow = true
	Win.Notify("Server Hop", "Searching for open server...", T.Accent)
	task.spawn(function()
		local order = preferActive and "Desc" or "Asc"
		local url = string.format(
			"https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100",
			game.PlaceId, order
		)
		local okH, body = httpGetStream(url)
		local picked = nil
		if okH then
			local okD, dec = pcall(HttpService.JSONDecode, HttpService, body)
			if okD and type(dec) == "table" and type(dec.data) == "table" then
				for _, sv in ipairs(dec.data) do
					if type(sv) == "table" and type(sv.id) == "string" and sv.id ~= game.JobId then
						local playing = tonumber(sv.playing) or 0
						local maxP = tonumber(sv.maxPlayers) or 0
						if maxP > 0 and playing < maxP and playing >= 1 then
							picked = sv.id
							break
						end
					end
				end
			end
		end
		hoppingNow = false
		if picked then
			Win.Notify("Server Hop", "Joining fresh server...", T.Mint)
			pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, picked, LP) end)
		else
			Win.Notify("Server Hop", "No alternate server found — rejoining place...", T.Yellow)
			pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
		end
	end)
end

-- Create 4 Tabs
local TabGames = Win:AddTab("Games", "Select your map or inspect live session")
local TabNet = Win:AddTab("Network", "Real-time ping graph & server tools")
local TabTools = Win:AddTab("Tools", "Universal tools & Kuromi Velvet theme settings")
local TabNotes = Win:AddTab("Notes", "Quick local notepad saved to KoYoX")

-- Sidebar Accordion Navigation (Auto-synced with Top TabBar!)
Win:AddNavSection("layers", "KoYoX", {
	{
		icon = "gamepad",
		label = "Games",
		tabIndex = 1,
		onClick = function()
			Win.SwitchTab(1)
		end,
	},
	{
		icon = "eye",
		label = "Tools",
		tabIndex = 3,
		onClick = function()
			Win.SwitchTab(3)
		end,
	},
	{
		icon = "palette",
		label = "Themes",
		tabIndex = 3,
		onClick = function()
			Win.SwitchTab(3)
		end,
	},
})
Win:AddNavSection("info", "System", {
	{
		icon = "pulse",
		label = "Network",
		tabIndex = 2,
		onClick = function()
			Win.SwitchTab(2)
		end,
	},
	{
		icon = "notes",
		label = "Notes",
		tabIndex = 4,
		onClick = function()
			Win.SwitchTab(4)
		end,
	},
})

Win.Tools.palette.MouseButton1Click:Connect(function()
	Win.SwitchTab(3)
end)
Win.Tools.gear.MouseButton1Click:Connect(function()
	Win.SwitchTab(3)
end)
Win.BottomButtons.Heart.MouseButton1Click:Connect(function()
	Win.Notify("KoYoX Velvet", "Current Theme: " .. tostring(T.Name), T.Accent2)
end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
	Win.Notify("KoYoX Cloud", bridgeOnline and "Dev FileBridge Online" or "Cloud Auto-Updater Ready", T.Mint)
end)

-- ====================================================================
-- TAB 1: GAMES LAUNCHER + SEARCH BAR + DASHBOARD
-- ====================================================================
local MainScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -6, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = T.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = TabGames.Frame,
}, {
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 18),
	}),
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

-- Welcome Banner Row
local WelcomeRow = new("Frame", {
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 68),
	BackgroundTransparency = 1,
	Parent = MainScroll,
})
local WelcomeAvatar = new("ImageLabel", {
	Position = UDim2.fromOffset(0, 2),
	Size = UDim2.fromOffset(64, 64),
	BackgroundColor3 = T.Card,
	Parent = WelcomeRow,
}, { corner(32), stroke(T.Accent2, 1.5, 0.35) })
local WelcomeAvatarStroke = WelcomeAvatar:FindFirstChildOfClass("UIStroke")
Win.OnAvatarReady(function(img)
	WelcomeAvatar.Image = img
end)

mkLabel(
	WelcomeRow,
	"Welcome back, " .. LP.DisplayName,
	19,
	T.Text,
	Black,
	{ Position = UDim2.fromOffset(78, 8), Size = UDim2.new(1, -280, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd }
)
drawIcon("sun", WelcomeRow, 15, T.Yellow, UDim2.fromOffset(78, 38))
local TimeLbl = mkLabel(WelcomeRow, "--:--:--  |  Map: " .. currentGameName, 12, T.Sub, Medium, {
	Position = UDim2.fromOffset(98, 37),
	Size = UDim2.new(1, -296, 0, 18),
	TextTruncate = Enum.TextTruncate.AtEnd,
})

-- Quick Action Pills (ESP | Hop | AFK) + Ping right on Welcome Banner!
local QuickBar = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 6),
	Size = UDim2.fromOffset(196, 26),
	BackgroundTransparency = 1,
	Parent = WelcomeRow,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function makeQuickPill(order, text, col, w)
	local p = new("TextButton", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(w or 58, 24),
		BackgroundColor3 = T.Card,
		BorderSizePixel = 0,
		Font = Bold,
		TextSize = 10,
		TextColor3 = col,
		Text = text,
		AutoButtonColor = false,
		Parent = QuickBar,
	}, { corner(8), stroke(col, 1, 0.50) })
	return p
end

local quickEspBtn = makeQuickPill(1, isScriptRunning("__KOYOX_ESP_SHUTDOWN") and "ESP ON" or "ESP", T.Mint, 62)
local quickHopBtn = makeQuickPill(2, "HOP", T.Accent2, 52)
local quickAfkBtn = makeQuickPill(3, HUB_CFG.AntiAFK and "AFK ON" or "AFK", HUB_CFG.AntiAFK and T.Yellow or T.Dim, 64)

local function syncQuickPills()
	local espOn = isScriptRunning("__KOYOX_ESP_SHUTDOWN")
	quickEspBtn.Text = espOn and "ESP ON" or "ESP"
	quickEspBtn.BackgroundColor3 = espOn and T.Mint or T.Card
	quickEspBtn.TextColor3 = espOn and T.Card or T.Mint
	quickAfkBtn.Text = HUB_CFG.AntiAFK and "AFK ON" or "AFK OFF"
	quickAfkBtn.BackgroundColor3 = HUB_CFG.AntiAFK and T.Card or T.Dark
	quickAfkBtn.TextColor3 = HUB_CFG.AntiAFK and T.Yellow or T.Dim
end
syncQuickPills()

local function toggleESPNow()
	if isScriptRunning("__KOYOX_ESP_SHUTDOWN") then
		pcall(env.__KOYOX_ESP_SHUTDOWN)
		env.__KOYOX_ESP_SHUTDOWN = nil
		syncQuickPills()
		Win.Notify("ESP Universal", "Unloaded cleanly", T.Sub)
	else
		task.spawn(function()
			local ok = runFileAsync(
				{ "KoYoX/Extras/ESP_Universal.lua", "Extras/ESP_Universal.lua" },
				"ESP Universal",
				function(e) Win.Notify("ESP Error", e, T.Rose) end,
				function(st) quickEspBtn.Text = st end
			)
			task.wait(0.25)
			syncQuickPills()
			if ok then
				Win.Notify("ESP Universal", "Started! Press [End] to hide silently", T.Mint)
			end
		end)
	end
end
quickEspBtn.MouseButton1Click:Connect(function() Win.Ripple(quickEspBtn); toggleESPNow() end)
quickHopBtn.MouseButton1Click:Connect(function() Win.Ripple(quickHopBtn); doServerHop(false) end)
quickAfkBtn.MouseButton1Click:Connect(function()
	Win.Ripple(quickAfkBtn)
	HUB_CFG.AntiAFK = not HUB_CFG.AntiAFK
	saveHubCfg()
	syncQuickPills()
	Win.Notify("Anti-AFK", HUB_CFG.AntiAFK and "Anti-AFK Shield ON" or "Anti-AFK Shield OFF", HUB_CFG.AntiAFK and T.Mint or T.Sub)
end)

local PingTopLbl = mkLabel(WelcomeRow, "-- ms", 12, T.Mint, Bold, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -2, 0, 38),
	Size = UDim2.fromOffset(120, 18),
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- HERO SPOTLIGHT CARD (Instant 1-Click Play for Detected Map, or Universal Tactical Card!)
local HeroCard = new("Frame", {
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, matchedGame and 106 or 78),
	BackgroundColor3 = T.Card,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = MainScroll,
}, { corner(15) })
local HeroStroke = stroke(matchedGame and T.Accent2 or T.Accent, 1.8, 0.18)
HeroStroke.Parent = HeroCard

if matchedGame then
	new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Image = string.format("rbxthumb://type=GameThumbnail&id=%d&w=768&h=432", matchedGame.thumbPlaceId),
		ImageTransparency = 0.42,
		Parent = HeroCard,
	})
	local hShade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.Card,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = HeroCard,
	}, {
		new("UIGradient", {
			Rotation = 0,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.04),
				NumberSequenceKeypoint.new(0.58, 0.25),
				NumberSequenceKeypoint.new(1, 0.65),
			}),
		}),
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(146, 20),
		BackgroundColor3 = T.Accent2,
		BackgroundTransparency = 0.08,
		Font = Black,
		TextSize = 9,
		TextColor3 = T.Card,
		Text = "DETECTED IN YOUR SERVER",
		Parent = HeroCard,
	}, { corner(10) })
	mkLabel(HeroCard, matchedGame.name, 19, T.Text, Black, {
		Position = UDim2.fromOffset(14, 38),
		Size = UDim2.new(1, -240, 0, 24),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	mkLabel(HeroCard, matchedGame.subtitle, 11, T.Sub, Medium, {
		Position = UDim2.fromOffset(14, 65),
		Size = UDim2.new(1, -240, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local heroPlay = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, -14),
		Size = UDim2.fromOffset(142, 34),
		BackgroundColor3 = T.Accent,
		Font = Black,
		TextSize = 12,
		TextColor3 = T.Card,
		Text = isScriptRunning(matchedGame.shutdownKey) and "RELOAD SCRIPT" or "PLAY NOW",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = HeroCard,
	}, { corner(10) })
	local heroCopy = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 24),
		Size = UDim2.fromOffset(142, 24),
		BackgroundColor3 = T.Dark,
		BackgroundTransparency = 0.12,
		Font = Bold,
		TextSize = 10,
		TextColor3 = T.Accent2,
		Text = "Copy 1-Line Script",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = HeroCard,
	}, { corner(8), stroke(T.Accent2, 1, 0.55) })
	local heroBusy = false
	heroPlay.MouseButton1Click:Connect(function()
		if heroBusy then return end
		heroBusy = true
		Win.Ripple(heroPlay)
		heroPlay.Text = "LAUNCHING..."
		task.spawn(function()
			local ok = runFileAsync(matchedGame.loaders, matchedGame.name, function(e)
				heroBusy = false
				heroPlay.Text = "PLAY NOW"
				Win.Notify("Launch Error", e, T.Rose)
			end, function(st) heroPlay.Text = st end)
			if ok then
				Win.Notify("Launching", matchedGame.name .. " started!", T.Mint)
				task.delay(0.35, function() Win.Destroy(false) end)
			else
				heroBusy = false
			end
		end)
	end)
	heroCopy.MouseButton1Click:Connect(function()
		Win.Ripple(heroCopy)
		if copyToClipboard(makeLoadstringForId(matchedGame.id)) then
			Win.Notify("Copied!", matchedGame.name .. " loadstring copied to clipboard!", T.Mint)
		end
	end)
	Win.OnThemeChanged(function()
		hShade.BackgroundColor3 = T.Card
		heroPlay.BackgroundColor3 = T.Accent
		heroPlay.TextColor3 = T.Card
		heroCopy.BackgroundColor3 = T.Dark
		heroCopy.TextColor3 = T.Accent2
	end)
else
	mkLabel(HeroCard, "UNIVERSAL TACTICAL READY  |  " .. currentGameName, 14, T.Text, Black, {
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.new(1, -210, 0, 22),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	mkLabel(HeroCard, "No dedicated script for this map yet — use ESP Universal or browse 22 maps below!", 11, T.Sub, Medium, {
		Position = UDim2.fromOffset(14, 40),
		Size = UDim2.new(1, -210, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local heroEsp = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(168, 34),
		BackgroundColor3 = T.Accent,
		Font = Black,
		TextSize = 11,
		TextColor3 = T.Card,
		Text = "LAUNCH ESP UNIVERSAL",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = HeroCard,
	}, { corner(10) })
	heroEsp.MouseButton1Click:Connect(function() Win.Ripple(heroEsp); toggleESPNow() end)
end

-- Kuromi Velvet Live Search Bar
local SearchRow = new("Frame", {
	LayoutOrder = 3,
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = T.Card,
	BorderSizePixel = 0,
	Parent = MainScroll,
}, { corner(11) })
local SearchStroke = stroke(T.Accent, 1.1, 0.65)
SearchStroke.Parent = SearchRow
drawIcon("search", SearchRow, 16, T.Accent2, UDim2.fromOffset(12, 11))

local SearchBox = new("TextBox", {
	Position = UDim2.fromOffset(36, 0),
	Size = UDim2.new(1, -124, 1, 0),
	BackgroundTransparency = 1,
	Font = Medium,
	TextSize = 12,
	TextColor3 = T.Text,
	PlaceholderColor3 = T.Dim,
	PlaceholderText = "Search " .. tostring(#GAMES) .. " supported games (e.g. Fisch, Brookhaven, Boat, Race)...",
	Text = "",
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = SearchRow,
})

local ClearSearchBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -64, 0.5, 0),
	Size = UDim2.fromOffset(22, 22),
	Visible = false,
	BackgroundColor3 = T.Dark,
	BorderSizePixel = 0,
	Font = Bold,
	TextSize = 11,
	TextColor3 = T.Sub,
	Text = "X",
	AutoButtonColor = false,
	Parent = SearchRow,
}, { corner(11) })

local SearchCountPill = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(48, 22),
	BackgroundColor3 = T.Dark,
	Font = Bold,
	TextSize = 10,
	TextColor3 = T.Accent2,
	Text = tostring(#GAMES) .. "/" .. tostring(#GAMES),
	Parent = SearchRow,
}, { corner(11) })

SearchBox.Focused:Connect(function()
	tween(SearchStroke, 0.18, { Color = T.Accent2, Transparency = 0.12 })
end)
SearchBox.FocusLost:Connect(function()
	tween(SearchStroke, 0.18, { Color = T.Accent, Transparency = 0.65 })
end)

-- Category Filter Pills Row (ALL | Favs | Thai | Anime | Action | Sim)
local activeCat = "all"
local CatRow = new("Frame", {
	LayoutOrder = 4,
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundTransparency = 1,
	Parent = MainScroll,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local catBtns = {}
local CAT_SPECS = {
	{ id = "all",    lbl = "All (" .. tostring(#GAMES) .. ")", w = 72 },
	{ id = "fav",    lbl = "★ Favorites",                      w = 92 },
	{ id = "thai",   lbl = "Thai Maps",                        w = 82 },
	{ id = "anime",  lbl = "Anime / Stand",                    w = 104 },
	{ id = "action", lbl = "FPS / Action",                     w = 96 },
	{ id = "sim",    lbl = "Sim / Party",                      w = 88 },
}
local applySearchFilter -- forward decl
local function syncCatPills()
	for _, cp in ipairs(catBtns) do
		local on = (activeCat == cp.id)
		cp.btn.BackgroundColor3 = on and T.Accent or T.Card
		cp.btn.TextColor3 = on and T.Card or T.Sub
		cp.stroke.Color = on and T.Accent2 or T.Accent
		cp.stroke.Transparency = on and 0.15 or 0.72
	end
end
for idx, sp in ipairs(CAT_SPECS) do
	local cb = new("TextButton", {
		LayoutOrder = idx,
		Size = UDim2.fromOffset(sp.w, 26),
		BackgroundColor3 = T.Card,
		BorderSizePixel = 0,
		Font = Bold,
		TextSize = 10,
		TextColor3 = T.Sub,
		Text = sp.lbl,
		AutoButtonColor = false,
		Parent = CatRow,
	}, { corner(8) })
	local cs = stroke(T.Accent, 1, 0.72)
	cs.Parent = cb
	cb.MouseButton1Click:Connect(function()
		activeCat = sp.id
		syncCatPills()
		if applySearchFilter then applySearchFilter() end
	end)
	table.insert(catBtns, { id = sp.id, btn = cb, stroke = cs })
end
syncCatPills()

local GamesSecLbl = mkLabel(
	MainScroll,
	anyMatched and ("SUPPORTED MAP DETECTED  |  " .. tostring(#GAMES) .. " MAPS READY")
		or ("SUPPORTED GAMES  |  " .. tostring(#GAMES) .. " MAPS READY"),
	10,
	T.Accent,
	Black,
	{
		LayoutOrder = 5,
		Size = UDim2.new(1, 0, 0, 14),
	}
)
Win.OnThemeChanged(function()
	MainScroll.ScrollBarImageColor3 = T.Accent
	WelcomeAvatar.BackgroundColor3 = T.Card
	if WelcomeAvatarStroke then WelcomeAvatarStroke.Color = T.Accent2 end
	HeroCard.BackgroundColor3 = T.Card
	HeroStroke.Color = matchedGame and T.Accent2 or T.Accent
	SearchRow.BackgroundColor3 = T.Card
	SearchStroke.Color = T.Accent
	ClearSearchBtn.BackgroundColor3 = T.Dark
	SearchCountPill.BackgroundColor3 = T.Dark
	SearchCountPill.TextColor3 = T.Accent2
	GamesSecLbl.TextColor3 = T.Accent
	syncCatPills()
	syncQuickPills()
end)

-- 2-Column Visual Game Cards Grid
local cardsHolder = new("Frame", {
	LayoutOrder = 6,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = MainScroll,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -7, 0, 138),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local EmptySearchLbl = mkLabel(
	MainScroll,
	"No matching maps found. Clear search or switch category to view all " .. tostring(#GAMES) .. " games.",
	12,
	T.Dim,
	Medium,
	{
		LayoutOrder = 7,
		Size = UDim2.new(1, 0, 0, 32),
		Visible = false,
		TextXAlignment = Enum.TextXAlignment.Center,
	}
)

local staggerCards = {}
local cardEntries = {}
for idx, entry in ipairs(sortedGames) do
	local g = entry.g
	local matched = entry.matched
	local running = isScriptRunning(g.shutdownKey)

	local card = new("Frame", {
		LayoutOrder = idx,
		BackgroundColor3 = T.Card,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = cardsHolder,
	}, { corner(14) })
	local cScale = new("UIScale", { Scale = 1, Parent = card })
	local cStroke = stroke(matched and T.Accent2 or T.White, matched and 1.8 or 1, matched and 0.15 or 0.88)
	cStroke.Parent = card
	table.insert(staggerCards, card)

	local kwParts = { string.lower(g.name), string.lower(g.subtitle), string.lower(g.id), tostring(g.cat or "") }
	for _, kw in ipairs(g.keywords) do
		table.insert(kwParts, string.lower(kw))
	end
	table.insert(cardEntries, { card = card, g = g, hay = table.concat(kwParts, " ") })

	-- Real Roblox Place Thumbnail
	local thumb = new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Image = string.format("rbxthumb://type=GameThumbnail&id=%d&w=480&h=270", g.thumbPlaceId),
		ImageTransparency = matched and 0.30 or 0.72,
		Parent = card,
	})

	local shade = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.Card,
		BackgroundTransparency = matched and 0.30 or 0.22,
		BorderSizePixel = 0,
		Parent = card,
	}, {
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.50),
				NumberSequenceKeypoint.new(0.55, 0.18),
				NumberSequenceKeypoint.new(1, 0.02),
			}),
		}),
	})

	-- Top Status Badge
	local badgeTxt = running and "RUNNING" or (matched and "CURRENT MAP" or "OTHER MAP")
	local badgeBg = running and T.Mint or (matched and T.Accent2 or T.Dark)
	local badgeFg = (running or matched) and T.Card or T.Dim
	local badgeLbl = new("TextLabel", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(92, 20),
		BackgroundColor3 = badgeBg,
		BackgroundTransparency = (running or matched) and 0.05 or 0.25,
		Font = Black,
		TextSize = 9,
		TextColor3 = badgeFg,
		Text = badgeTxt,
		Parent = card,
	}, { corner(10) })

	-- Top-Right Star Favorite Button (Persisted in KoYoX/hub_cfg.json!)
	local favBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = T.Dark,
		BackgroundTransparency = 0.22,
		Font = Black,
		TextSize = 13,
		TextColor3 = HUB_CFG.Favs[g.id] and T.Yellow or T.Dim,
		Text = HUB_CFG.Favs[g.id] and "★" or "☆",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(8) })
	favBtn.MouseButton1Click:Connect(function()
		local nextV = not (HUB_CFG.Favs[g.id] == true)
		HUB_CFG.Favs[g.id] = nextV and true or nil
		saveHubCfg()
		favBtn.Text = nextV and "★" or "☆"
		favBtn.TextColor3 = nextV and T.Yellow or T.Dim
		Win.Notify("Favorites", nextV and ("Pinned " .. g.name .. " to Favorites!") or ("Removed " .. g.name .. " from Favorites"), nextV and T.Yellow or T.Sub)
		if activeCat == "fav" and applySearchFilter then applySearchFilter() end
	end)

	mkLabel(card, g.name, 14, matched and T.Text or T.Sub, Black, {
		Position = UDim2.fromOffset(12, 54),
		Size = UDim2.new(1, -24, 0, 20),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	mkLabel(card, g.subtitle, 10, T.Sub, Regular, {
		Position = UDim2.fromOffset(12, 74),
		Size = UDim2.new(1, -24, 0, 16),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local hasJoin = (not matched) and (not running)
	local rightPad = running and 106 or (hasJoin and 110 or 58)
	local btn = new("TextButton", {
		Position = UDim2.new(0, 12, 1, -36),
		Size = UDim2.new(1, -(12 + rightPad), 0, 26),
		BackgroundColor3 = matched and T.Accent or T.Side,
		BackgroundTransparency = matched and 0.08 or 0.15,
		Font = Bold,
		TextSize = 11,
		TextColor3 = matched and T.Card or T.Text,
		Text = running and "Reload" or (hasJoin and "Launch" or ("Launch " .. g.name)),
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(8) })

	if hasJoin then
		local joinBtn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -58, 1, -10),
			Size = UDim2.fromOffset(48, 26),
			BackgroundColor3 = T.Mint,
			BackgroundTransparency = 0.14,
			Font = Black,
			TextSize = 10,
			TextColor3 = T.Card,
			Text = "Join",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Parent = card,
		}, { corner(8) })
		joinBtn.MouseButton1Click:Connect(function()
			Win.Ripple(joinBtn)
			joinBtn.Text = "..."
			warpToGame(g)
			task.delay(3, function()
				if joinBtn and joinBtn.Parent then joinBtn.Text = "Join" end
			end)
		end)
	end

	local copyCardBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -10),
		Size = UDim2.fromOffset(42, 26),
		BackgroundColor3 = T.Dark,
		BackgroundTransparency = 0.12,
		Font = Bold,
		TextSize = 10,
		TextColor3 = T.Accent2,
		Text = "Copy",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(8), stroke(T.Accent, 1, 0.65) })
	copyCardBtn.MouseButton1Click:Connect(function()
		Win.Ripple(copyCardBtn)
		if copyToClipboard(makeLoadstringForId(g.id)) then
			Win.Notify("Copied Script", g.name .. " 1-line loadstring copied!", T.Mint)
		else
			Win.Notify("Clipboard", "Executor does not support setclipboard", T.Yellow)
		end
	end)

	if running then
		local stopBtn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -58, 1, -10),
			Size = UDim2.fromOffset(42, 26),
			BackgroundColor3 = T.Rose,
			BackgroundTransparency = 0.15,
			Font = Bold,
			TextSize = 10,
			TextColor3 = T.Card,
			Text = "Stop",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Parent = card,
		}, { corner(8) })
		stopBtn.MouseButton1Click:Connect(function()
			if env and type(env[g.shutdownKey]) == "function" then
				pcall(env[g.shutdownKey])
				env[g.shutdownKey] = nil
			end
			stopBtn.Visible = false
			badgeLbl.Text = matched and "CURRENT MAP" or "OTHER MAP"
			badgeLbl.BackgroundColor3 = matched and T.Accent2 or T.Dark
			btn.Text = "Launch " .. g.name
			btn.Size = UDim2.new(1, -70, 0, 26)
			Win.Notify("Unloaded", g.name .. " stopped cleanly", T.Sub)
		end)
	end

	card.MouseEnter:Connect(function()
		tween(cScale, 0.24, { Scale = 1.02 }, Enum.EasingStyle.Back)
		tween(thumb, 0.22, { ImageTransparency = matched and 0.15 or 0.50 })
		tween(cStroke, 0.20, { Color = T.Accent2, Transparency = 0.08 })
	end)
	card.MouseLeave:Connect(function()
		tween(cScale, 0.22, { Scale = 1 })
		tween(thumb, 0.22, { ImageTransparency = matched and 0.30 or 0.72 })
		tween(cStroke, 0.20, { Color = matched and T.Accent2 or T.White, Transparency = matched and 0.15 or 0.88 })
	end)

	local isLaunching = false
	btn.MouseButton1Click:Connect(function()
		if isLaunching then return end
		isLaunching = true
		Win.Ripple(btn)
		btn.Text = "Launching..."
		task.spawn(function()
			local ok = runFileAsync(g.loaders, g.name, function(err)
				isLaunching = false
				Win.Notify("Launch Error", err, T.Rose)
				btn.Text = "Launch " .. g.name
			end, function(st)
				btn.Text = st
			end)
			if ok then
				Win.Notify("Launching", g.name .. " started!", T.Mint)
				task.delay(0.35, function()
					Win.Destroy(false)
				end)
			else
				isLaunching = false
			end
		end)
	end)

	Win.OnThemeChanged(function()
		card.BackgroundColor3 = T.Card
		shade.BackgroundColor3 = T.Card
		if matched then
			cStroke.Color = T.Accent2
			btn.BackgroundColor3 = T.Accent
			btn.TextColor3 = T.Card
			if not running then
				badgeLbl.BackgroundColor3 = T.Accent2
				badgeLbl.TextColor3 = T.Card
			end
		else
			btn.BackgroundColor3 = T.Side
			if not running then
				badgeLbl.BackgroundColor3 = T.Dark
			end
		end
	end)
end

applySearchFilter = function()
	local trimmed = (string.gsub(SearchBox.Text or "", "^%s*(.-)%s*$", "%1"))
	local q = string.lower(trimmed)
	ClearSearchBtn.Visible = (#q > 0)
	local shown = 0
	for _, ce in ipairs(cardEntries) do
		local catOk = (activeCat == "all")
			or (activeCat == "fav" and HUB_CFG.Favs[ce.g.id] == true)
			or (ce.g.cat == activeCat)
		local qOk = (#q == 0) or (string.find(ce.hay, q, 1, true) ~= nil)
		local vis = catOk and qOk
		ce.card.Visible = vis
		if vis then
			shown = shown + 1
		end
	end
	SearchCountPill.Text = tostring(shown) .. "/" .. tostring(#cardEntries)
	EmptySearchLbl.Visible = (shown == 0)
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(applySearchFilter)
ClearSearchBtn.MouseButton1Click:Connect(function()
	SearchBox.Text = ""
	applySearchFilter()
end)

-- Quick Session Info Cards under the Games Grid (Auto-flows cleanly below Search!)
local InfoRow = new("Frame", {
	LayoutOrder = 8,
	Size = UDim2.new(1, 0, 0, 112),
	BackgroundTransparency = 1,
	Parent = MainScroll,
})
local _, sessLines =
	TabGames:InfoCard(InfoRow, "Session", "monitor", 3, UDim2.new(0, 0, 0, 2), 0, UDim2.new(0.5, -6, 0, 108), 0)
local _, detLines =
	TabGames:InfoCard(InfoRow, "Current Map", "pin", 3, UDim2.new(0.5, 6, 0, 2), 0, UDim2.new(0.5, -6, 0, 108), 0)

-- ====================================================================
-- TAB 2: NETWORK & SERVER TOOLS
-- ====================================================================
local NetScroll = new("ScrollingFrame", {
	Size = UDim2.new(1, -6, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = T.Accent,
	CanvasSize = UDim2.fromOffset(0, 548),
	Parent = TabNet.Frame,
}, {
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 16),
	}),
})

local Graph = new("Frame", {
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 162),
	BackgroundColor3 = T.Card,
	Parent = NetScroll,
}, { corner(13), stroke(T.Accent, 1, 0.72) })
local GraphStroke = Graph:FindFirstChildOfClass("UIStroke")
mkLabel(Graph, "Live Ping History", 14, T.Text, Bold, { Position = UDim2.fromOffset(15, 12) })
local GraphPing = mkLabel(Graph, "-- ms", 13, T.Mint, Bold, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -15, 0, 12),
	Size = UDim2.fromOffset(120, 18),
	TextXAlignment = Enum.TextXAlignment.Right,
})
local BarsHolder = new("Frame", {
	Position = UDim2.fromOffset(14, 42),
	Size = UDim2.new(1, -28, 0, 106),
	BackgroundTransparency = 1,
	Parent = Graph,
})
local BARS, bars = 40, {}
for i = 1, BARS do
	bars[i] = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new((i - 1) / BARS, 2, 1, 0),
		Size = UDim2.new(1 / BARS, -4, 0.05, 0),
		BackgroundColor3 = T.Mint,
		BorderSizePixel = 0,
		Parent = BarsHolder,
	}, { corner(3) })
end

local _, nlConn =
	TabNet:InfoCard(NetScroll, "Connection", "globe", 3, UDim2.new(0, 0, 0, 174), 0, UDim2.new(0.5, -6, 0, 108), 0)
local _, nlTraf =
	TabNet:InfoCard(NetScroll, "Traffic", "pulse", 3, UDim2.new(0.5, 6, 0, 174), 0, UDim2.new(0.5, -6, 0, 108), 0)
local _, nlServer =
	TabNet:InfoCard(NetScroll, "Server", "server", 3, UDim2.new(0, 0, 0, 294), 0, UDim2.new(0.5, -6, 0, 108), 0)
local _, nlClient =
	TabNet:InfoCard(NetScroll, "Client", "monitor", 3, UDim2.new(0.5, 6, 0, 294), 0, UDim2.new(0.5, -6, 0, 108), 0)

-- Quick Rejoin & Copy IDs Buttons at bottom of Network tab (Responsive!)
local rejoinBtn = new("TextButton", {
	Position = UDim2.new(0, 0, 0, 414),
	Size = UDim2.new(0.5, -6, 0, 40),
	BackgroundColor3 = T.Card,
	Font = Bold,
	TextSize = 12,
	TextColor3 = T.Text,
	Text = "Rejoin Current Server",
	AutoButtonColor = false,
	Parent = NetScroll,
}, { corner(10), stroke(T.Accent, 1, 0.60) })
local rejoinStroke = rejoinBtn:FindFirstChildOfClass("UIStroke")
rejoinBtn.MouseButton1Click:Connect(function()
	Win.Ripple(rejoinBtn)
	Win.Notify("Teleporting", "Rejoining server...", T.Accent)
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
	end)
end)

local copyIdBtn = new("TextButton", {
	Position = UDim2.new(0.5, 6, 0, 414),
	Size = UDim2.new(0.5, -6, 0, 40),
	BackgroundColor3 = T.Card,
	Font = Bold,
	TextSize = 12,
	TextColor3 = T.Text,
	Text = "Copy PlaceId / GameId / JobId",
	AutoButtonColor = false,
	Parent = NetScroll,
}, { corner(10), stroke(T.Accent2, 1, 0.60) })
local copyIdStroke = copyIdBtn:FindFirstChildOfClass("UIStroke")
copyIdBtn.MouseButton1Click:Connect(function()
	Win.Ripple(copyIdBtn)
	if copyToClipboard(string.format("Game: %s | PlaceId: %d | GameId: %d | JobId: %s", currentGameName, game.PlaceId, game.GameId, tostring(game.JobId))) then
		Win.Notify("Copied!", "PlaceId & JobId copied to clipboard", T.Mint)
	else
		Win.Notify("Clipboard", "Executor missing setclipboard", T.Rose)
	end
end)

local hopLowBtn = new("TextButton", {
	Position = UDim2.new(0, 0, 0, 464),
	Size = UDim2.new(0.5, -6, 0, 40),
	BackgroundColor3 = T.Card,
	Font = Bold,
	TextSize = 12,
	TextColor3 = T.Mint,
	Text = "Server Hop (Low Players)",
	AutoButtonColor = false,
	Parent = NetScroll,
}, { corner(10), stroke(T.Mint, 1, 0.55) })
hopLowBtn.MouseButton1Click:Connect(function()
	Win.Ripple(hopLowBtn)
	doServerHop(false)
end)

local copyJoinBtn = new("TextButton", {
	Position = UDim2.new(0.5, 6, 0, 464),
	Size = UDim2.new(0.5, -6, 0, 40),
	BackgroundColor3 = T.Card,
	Font = Bold,
	TextSize = 12,
	TextColor3 = T.Accent2,
	Text = "Copy Direct Server Join Code",
	AutoButtonColor = false,
	Parent = NetScroll,
}, { corner(10), stroke(T.Accent2, 1, 0.55) })
copyJoinBtn.MouseButton1Click:Connect(function()
	Win.Ripple(copyJoinBtn)
	local joinLua = string.format(
		'game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s")',
		game.PlaceId, tostring(game.JobId)
	)
	if copyToClipboard(joinLua) then
		Win.Notify("Copied Join Code", "Share with friends to join this exact server!", T.Mint)
	end
end)

Win.OnThemeChanged(function()
	NetScroll.ScrollBarImageColor3 = T.Accent
	Graph.BackgroundColor3 = T.Card
	if GraphStroke then
		GraphStroke.Color = T.Accent
	end
	rejoinBtn.BackgroundColor3 = T.Card
	if rejoinStroke then
		rejoinStroke.Color = T.Accent
	end
	copyIdBtn.BackgroundColor3 = T.Card
	hopLowBtn.BackgroundColor3 = T.Card
	copyJoinBtn.BackgroundColor3 = T.Card
	if copyIdStroke then
		copyIdStroke.Color = T.Accent2
	end
end)

-- ====================================================================
-- TAB 3: UNIVERSAL TOOLS + KUROMI VELVET THEME SETTINGS
-- ====================================================================
TabTools:Section("UNIVERSAL TOOLS (WORKS ON ALL MAPS)")

TabTools:Button("Launch / Unload KoYoX ESP Universal v4.0  [End]", "eye", function()
	toggleESPNow()
end, T.Accent)

TabTools:Button("Copy KoYoX Hub Loadstring (Share With Friends)", "code", function()
	if copyToClipboard(makeLoadstringForId("HUB")) then
		Win.Notify("Copied Hub Link", "loadstring(game:HttpGet(...Load.lua))() copied!", T.Mint)
	end
end, T.Accent2)

TabTools:Section("LAUNCHER AUTOMATION & PERFORMANCE")
TabTools:Toggle("Auto-Launch Detected Map on Hub Open", HUB_CFG.AutoLaunch, function(v)
	HUB_CFG.AutoLaunch = v
	saveHubCfg()
	Win.Notify("Auto-Launch", v and "Will auto-launch matched maps when Hub opens!" or "Manual launch mode restored", v and T.Mint or T.Sub)
end)
TabTools:Toggle("Built-in Anti-AFK Shield (Prevent 20m Kick)", HUB_CFG.AntiAFK, function(v)
	HUB_CFG.AntiAFK = v
	saveHubCfg()
	syncQuickPills()
end)
TabTools:Slider("FPS Cap (0 = Default)", 0, 240, HUB_CFG.FPSCap or 0, " FPS", function(v)
	HUB_CFG.FPSCap = v
	saveHubCfg()
	local capFn = (env and env.setfpscap) or setfpscap
	if type(capFn) == "function" and v >= 30 then pcall(capFn, v) end
end)

TabTools:Section("APPEARANCE & CUTE VELVET THEMES")

TabTools:Dropdown(
	"Color Theme",
	{
		{ value = "KuromiVelvet", label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
		{ value = "TaroMilk", label = "Taro Milk Night  (Taro Cream + Mint)" },
		{ value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
		{ value = "DreamyBerry", label = "Dreamy Berry  (Berry + Peach + Sky)" },
	},
	Win.GetThemeKey(),
	function(v)
		Win.ApplyTheme(v)
		Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
	end
)

TabTools:Toggle("Pastel Rainbow Border", false, function(v)
	Win.SetRainbow(v)
end)
TabTools:Slider("UI Scale", 75, 125, 100, "%", function(v)
	Win.SetScale(v)
end)
TabTools:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v)
	Win.SetBorderSpeed(v)
end)

TabTools:Section("WINDOW ACTIONS")
TabTools:Button("Reset Window Position", "expand", function()
	Win.ResetPosition()
	Win.Notify("Window", "Centered on screen", T.Accent)
end)

-- ====================================================================
-- TAB 4: LOCAL NOTES (Saved to KoYoX/hub_notes.txt)
-- ====================================================================
local NOTES_FILE = "KoYoX/hub_notes.txt"
local notesBox = new("Frame", {
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -32, 1, -20),
	BackgroundColor3 = T.Card,
	Parent = TabNotes.Frame,
}, { corner(13), stroke(T.Accent, 1, 0.72) })
local notesBoxStroke = notesBox:FindFirstChildOfClass("UIStroke")
local notesList = new("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.new(1, -20, 1, -60),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = T.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = notesBox,
}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local noteInput = new("TextBox", {
	Position = UDim2.new(0, 10, 1, -44),
	Size = UDim2.new(1, -62, 0, 34),
	BackgroundColor3 = T.Dark,
	Text = "",
	PlaceholderText = "Write a quick note (auto-saved)...",
	PlaceholderColor3 = T.Dim,
	TextColor3 = T.Text,
	Font = Medium,
	TextSize = 12,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = notesBox,
}, { corner(9), stroke(T.Accent, 1, 0.65), new("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })
local noteInputStroke = noteInput:FindFirstChildOfClass("UIStroke")
local noteSend = Win.IconButton(notesBox, "send", 34, UDim2.new(1, -44, 1, -44), T.Card, T.Accent2)

local noteBubbles = {}
Win.OnThemeChanged(function()
	notesBox.BackgroundColor3 = T.Card
	if notesBoxStroke then
		notesBoxStroke.Color = T.Accent
	end
	notesList.ScrollBarImageColor3 = T.Accent
	noteInput.BackgroundColor3 = T.Dark
	if noteInputStroke then
		noteInputStroke.Color = T.Accent
	end
	noteSend.BackgroundColor3 = T.Accent2
	for _, nb in ipairs(noteBubbles) do
		if nb and nb.Parent then
			nb.BackgroundColor3 = T.Side
		end
	end
end)

local savedNotes = {}
local noteCount = 0
local function pushNoteBubble(txt)
	noteCount = noteCount + 1
	local f = new("Frame", {
		LayoutOrder = noteCount,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = T.Side,
		Parent = notesList,
	}, {
		corner(9),
		new("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 7),
			PaddingBottom = UDim.new(0, 7),
		}),
	})
	table.insert(noteBubbles, f)
	mkLabel(
		f,
		txt,
		12,
		T.Text,
		Regular,
		{ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true }
	)
	task.defer(function()
		notesList.CanvasPosition = Vector2.new(0, 1e6)
	end)
end

if readfile and isfile and isfile(NOTES_FILE) then
	local okN, rawN = pcall(readfile, NOTES_FILE)
	if okN and type(rawN) == "string" then
		local okD, arr = pcall(HttpService.JSONDecode, HttpService, rawN)
		if okD and type(arr) == "table" then
			for _, line in ipairs(arr) do
				table.insert(savedNotes, tostring(line))
				pushNoteBubble(tostring(line))
			end
		end
	end
end
if #savedNotes == 0 then
	pushNoteBubble("Welcome to KoYoX Notes! Write coords, dino levels, or reminders here.")
end

local function submitNote()
	local s = (noteInput.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then
		return
	end
	noteInput.Text = ""
	local stamped = os.date("[%H:%M] ") .. s
	table.insert(savedNotes, stamped)
	if #savedNotes > 40 then
		table.remove(savedNotes, 1)
	end
	pushNoteBubble(stamped)
	if writefile then
		pcall(writefile, NOTES_FILE, HttpService:JSONEncode(savedNotes))
	end
end
noteSend.MouseButton1Click:Connect(submitNote)
noteInput.FocusLost:Connect(function(enter)
	if enter then
		submitNote()
	end
end)

-- ====================================================================
-- Live Telemetry Binding (Updates Dashboard + Ping Graph every 1s)
-- ====================================================================
local device = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) and "Mobile"
	or (UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled) and "Console"
	or "PC"
local executor = "Unknown"
pcall(function()
	if identifyexecutor then
		executor = tostring((identifyexecutor()))
	end
end)

local function fmtUptime(s)
	s = math.floor(s)
	return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end

Win.OnMetricTick(function(m)
	local plrs = #Players:GetPlayers()
	TimeLbl.Text = os.date("%H:%M:%S") .. "  |  " .. currentGameName
	PingTopLbl.Text = string.format("%d ms PING", math.floor(m.ping))
	GraphPing.Text = string.format("%d ms", math.floor(m.ping))

	sessLines[1].Text = "Players: " .. tostring(plrs) .. " / " .. tostring(Players.MaxPlayers)
	sessLines[2].Text = "Device: " .. device .. "  |  Exec: " .. executor
	sessLines[3].Text = "FPS: " .. tostring(math.floor(m.fps)) .. "  |  Mem: " .. tostring(math.floor(m.mem)) .. " MB"

	detLines[1].Text = "Map: " .. currentGameName
	detLines[2].Text = "PlaceId: " .. tostring(game.PlaceId)
	detLines[3].Text = "Session: "
		.. fmtUptime(os.clock() - START_TIME)
		.. "  |  "
		.. (bridgeOnline and "Bridge ON" or "Cloud Ready")

	nlConn[1].Text = string.format("Ping: %d ms", math.floor(m.ping))
	nlConn[2].Text = string.format("Average: %d ms", math.floor(m.avgPing))
	nlConn[3].Text = "Quality: " .. (m.ping < 80 and "Excellent" or m.ping < 150 and "Good" or "High")

	nlTraf[1].Text = string.format("Send: %.1f KB/s", Stats.DataSendKbps)
	nlTraf[2].Text = string.format("Receive: %.1f KB/s", Stats.DataReceiveKbps)
	nlTraf[3].Text = string.format("Physics: %.1f KB/s", Stats.PhysicsReceiveKbps)

	nlServer[1].Text = "Players: " .. tostring(plrs) .. " / " .. tostring(Players.MaxPlayers)
	nlServer[2].Text = "Uptime: " .. fmtUptime(workspace.DistributedGameTime)
	nlServer[3].Text = "JobId: " .. (game.JobId ~= "" and (game.JobId:sub(1, 16) .. "...") or "Local")

	nlClient[1].Text = "Device: " .. device
	nlClient[2].Text = "Executor: " .. executor
	nlClient[3].Text = "Region: " .. tostring(m.country)

	-- Update 40-Bar Ping Graph
	local hist = m.pingHist
	local offset = BARS - #hist
	for i = 1, BARS do
		local v = hist[i - offset]
		local hgt = v and math.clamp(v / 240, 0.05, 1) or 0.05
		local col = (not v) and T.Dark or (v < 85 and T.Mint or (v < 155 and T.Peach or T.Rose))
		tween(bars[i], 0.35, { Size = UDim2.new(1 / BARS, -4, hgt, 0), BackgroundColor3 = col })
	end
end)

-- Launch with Smooth Splash & Staggered Game Cards!
Win:Show(staggerCards)

-- Optional Power-User Auto-Launch when matched map detected!
if HUB_CFG.AutoLaunch and matchedGame and not isScriptRunning(matchedGame.shutdownKey) then
	task.delay(1.1, function()
		if not Win.IsAlive() then return end
		Win.Notify("Auto-Launch", "Starting " .. matchedGame.name .. "...", T.Mint)
		task.spawn(function()
			local ok = runFileAsync(matchedGame.loaders, matchedGame.name, function(e)
				Win.Notify("Auto-Launch Error", e, T.Rose)
			end)
			if ok then
				task.delay(0.4, function() Win.Destroy(false) end)
			end
		end)
	end)
end
