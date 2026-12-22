--====================================================================
--  KOYOX HUB v6.1 | Kuromi Velvet Edition
--  Run in any game: loadfile("KoYoX/Hub.lua")()
--  Powered by KoYoX/KoYoX_UI.lua (Cozy Dark-Purple Pastel Engine)
--  Hotkeys: [RightShift] Minimize to Bubble | [End] Silent Stealth Hide
--====================================================================

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G
local START_TIME = os.clock()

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
-- Supported Games Registry (22 Maps Ready)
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

local function inferGroupFromPath(p)
	if type(p) ~= "string" then return nil end
	local clean = p:gsub("^KoYoX/", "")
	local toolName = clean:match("^Extras/([^/]+)%.lua$")
	if toolName then return "tool:" .. toolName end
	local gameId = clean:match("^([^/]+)/loader%.lua$")
	if gameId then return "game:" .. gameId end
	return nil
end

local function ensureGroupSynced(paths, onStatus)
	if not (env and type(env.__KOYOX_ENSURE_GROUP) == "function") then return end
	local grp = inferGroupFromPath(paths and paths[1])
	if not grp then return end
	pcall(env.__KOYOX_ENSURE_GROUP, grp, onStatus)
end

local function runFileAsync(paths, label, onErr, onStatus)
	ensureGroupSynced(paths, onStatus)
	local found = nil
	for _, p in ipairs(paths) do
		if isfile and isfile(p) then
			found = p
			break
		end
	end
	if not found or not loadfile then
		if onErr then
			onErr("File not found: " .. tostring(paths[1]))
		end
		return false
	end
	local fn, err = loadfile(found)
	if not fn then
		if onErr then
			onErr("Load error: " .. tostring(err))
		end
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

-- Sort so matched game appears first!
local sortedGames = {}
local anyMatched = false
for _, g in ipairs(GAMES) do
	local m = isGameMatched(g)
	if m then
		anyMatched = true
	end
	table.insert(sortedGames, { g = g, matched = m })
end
table.sort(sortedGames, function(a, b)
	if a.matched ~= b.matched then
		return a.matched
	end
	return a.g.name < b.g.name
end)

-- ====================================================================
-- Create Kuromi Velvet Main Window
-- ====================================================================
local Win = KoYoXUI.CreateWindow({
	GuiName = "KoYoX_VisualHub_UI",
	Title = "KOYOX HUB",
	Subtitle = "VELVET EDITION",
	Version = "v6.2",
	Badge = bridgeOnline and "BRIDGE" or "CLOUD",
	BubbleTag = "HUB",
	Width = 980,
	Height = 612,
	Splash = true,
})
if env then
	env.__KOYOX_HUB_SHUTDOWN = Win.Destroy
end

local T = Win.Theme
local new, corner, stroke, tween, mkLabel, drawIcon =
	KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Tween, KoYoXUI.Label, KoYoXUI.DrawIcon
local Bold, Medium, Regular, Black =
	Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham, Enum.Font.GothamBlack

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
	{ Position = UDim2.fromOffset(78, 8), Size = UDim2.new(1, -200, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd }
)
drawIcon("sun", WelcomeRow, 15, T.Yellow, UDim2.fromOffset(78, 38))
local TimeLbl = mkLabel(WelcomeRow, "--:--:--  |  Map: " .. currentGameName, 12, T.Sub, Medium, {
	Position = UDim2.fromOffset(98, 37),
	Size = UDim2.new(1, -214, 0, 18),
	TextTruncate = Enum.TextTruncate.AtEnd,
})
local PingTopLbl = mkLabel(WelcomeRow, "-- ms", 13, T.Mint, Bold, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 36),
	Size = UDim2.fromOffset(110, 18),
	TextXAlignment = Enum.TextXAlignment.Right,
})

-- Kuromi Velvet Live Search Bar
local SearchRow = new("Frame", {
	LayoutOrder = 2,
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

local GamesSecLbl = mkLabel(
	MainScroll,
	anyMatched and ("SUPPORTED MAP DETECTED  |  " .. tostring(#GAMES) .. " MAPS READY")
		or ("SUPPORTED GAMES  |  " .. tostring(#GAMES) .. " MAPS READY"),
	10,
	T.Accent,
	Black,
	{
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 14),
	}
)
Win.OnThemeChanged(function()
	MainScroll.ScrollBarImageColor3 = T.Accent
	WelcomeAvatar.BackgroundColor3 = T.Card
	if WelcomeAvatarStroke then
		WelcomeAvatarStroke.Color = T.Accent2
	end
	SearchRow.BackgroundColor3 = T.Card
	SearchStroke.Color = T.Accent
	ClearSearchBtn.BackgroundColor3 = T.Dark
	SearchCountPill.BackgroundColor3 = T.Dark
	SearchCountPill.TextColor3 = T.Accent2
	GamesSecLbl.TextColor3 = T.Accent
end)

-- 2-Column Visual Game Cards Grid
local cardsHolder = new("Frame", {
	LayoutOrder = 4,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Parent = MainScroll,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -7, 0, 134),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local EmptySearchLbl = mkLabel(
	MainScroll,
	"No matching maps found. Clear search to view all " .. tostring(#GAMES) .. " games.",
	12,
	T.Dim,
	Medium,
	{
		LayoutOrder = 5,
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

	local kwParts = { string.lower(g.name), string.lower(g.subtitle), string.lower(g.id) }
	for _, kw in ipairs(g.keywords) do
		table.insert(kwParts, string.lower(kw))
	end
	table.insert(cardEntries, { card = card, hay = table.concat(kwParts, " ") })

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

	local btn = new("TextButton", {
		Position = UDim2.new(0, 12, 1, -36),
		Size = UDim2.new(1, -24, 0, 26),
		BackgroundColor3 = matched and T.Accent or T.Side,
		BackgroundTransparency = matched and 0.08 or 0.15,
		Font = Bold,
		TextSize = 11,
		TextColor3 = matched and T.Card or T.Text,
		Text = running and ("Reload " .. g.name) or ("Launch " .. g.name),
		AutoButtonColor = false,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(8) })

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

local function applySearchFilter()
	local trimmed = (string.gsub(SearchBox.Text or "", "^%s*(.-)%s*$", "%1"))
	local q = string.lower(trimmed)
	ClearSearchBtn.Visible = (#q > 0)
	local shown = 0
	for _, ce in ipairs(cardEntries) do
		local vis = (#q == 0) or (string.find(ce.hay, q, 1, true) ~= nil)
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
	LayoutOrder = 6,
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
	CanvasSize = UDim2.fromOffset(0, 496),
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
	local clip = (env and (env.setclipboard or env.toclipboard)) or setclipboard or toclipboard
	if type(clip) == "function" then
		pcall(
			clip,
			string.format(
				"Game: %s | PlaceId: %d | GameId: %d | JobId: %s",
				currentGameName,
				game.PlaceId,
				game.GameId,
				tostring(game.JobId)
			)
		)
		Win.Notify("Copied!", "PlaceId & JobId copied to clipboard", T.Mint)
	else
		Win.Notify("Clipboard", "Executor missing setclipboard", T.Rose)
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
	if copyIdStroke then
		copyIdStroke.Color = T.Accent2
	end
end)

-- ====================================================================
-- TAB 3: UNIVERSAL TOOLS + KUROMI VELVET THEME SETTINGS
-- ====================================================================
TabTools:Section("UNIVERSAL TOOLS (WORKS ON ALL MAPS)")

TabTools:Button("Launch / Unload KoYoX ESP Universal v4.0  [End]", "eye", function()
	if isScriptRunning("__KOYOX_ESP_SHUTDOWN") then
		pcall(env.__KOYOX_ESP_SHUTDOWN)
		env.__KOYOX_ESP_SHUTDOWN = nil
		Win.Notify("ESP Universal", "Unloaded cleanly", T.Sub)
	else
		task.spawn(function()
			local ok = runFileAsync(
				{ "KoYoX/Extras/ESP_Universal.lua", "Extras/ESP_Universal.lua" },
				"ESP Universal",
				function(e)
					Win.Notify("ESP Error", e, T.Rose)
				end,
				function(st)
					Win.Notify("ESP Universal", st, T.Accent2)
				end
			)
			if ok then
				Win.Notify("ESP Universal", "Started! Press [End] to hide silently", T.Mint)
				task.delay(0.3, function()
					Win.SetVisible(false)
				end)
			end
		end)
	end
end, T.Accent)

TabTools:Button("Open Full KoYoX AI Companion Window  [F6]", "sparkle", function()
	if isScriptRunning("__KOYOX_AI_SHUTDOWN") then
		pcall(env.__KOYOX_AI_SHUTDOWN)
		env.__KOYOX_AI_SHUTDOWN = nil
		Win.Notify("KoYoX AI", "Closed standalone AI window", T.Sub)
	else
		task.spawn(function()
			local ok = runFileAsync({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua" }, "KoYoX AI", function(e)
				Win.Notify("AI Error", e, T.Rose)
			end, function(st)
				Win.Notify("KoYoX AI", st, T.Accent2)
			end)
			if ok then
				Win.Notify("KoYoX AI", "Standalone AI Companion opened!", T.Accent2)
			end
		end)
	end
end, T.Accent2)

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
local floatingAI = nil
TabTools:Toggle("Show Floating AI Dock", true, function(v)
	if floatingAI then
		floatingAI.SetVisible(v)
	end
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
-- REAL FLOATING KOYOX AI DOCK (Gemini Fast Chat + Antigravity Dev Agent)
-- ====================================================================
local aiPrevInteractionId = nil
local aiMode = "Fast" -- "Fast" (Gemini) | "Dev" (Antigravity Watcher)

local function readLocalApiKey()
	if readfile and isfile and isfile("KoYoX/ai_key.txt") then
		local ok, k = pcall(readfile, "KoYoX/ai_key.txt")
		if ok and type(k) == "string" then
			return k:gsub("%s+", "")
		end
	end
	return ""
end

local function extractInteractionText(data)
	if type(data) ~= "table" then
		return nil
	end
	local out = {}
	local function walk(n)
		if type(n) ~= "table" then
			return
		end
		if type(n.text) == "string" and n.text ~= "" then
			table.insert(out, n.text)
		end
		if type(n.content) == "table" then
			for _, it in ipairs(n.content) do
				walk(it)
			end
		end
		if type(n.parts) == "table" then
			for _, it in ipairs(n.parts) do
				walk(it)
			end
		end
	end
	if type(data.steps) == "table" then
		for i = #data.steps, 1, -1 do
			local st = data.steps[i]
			if type(st) == "table" and (st.type == "model_output" or st.role == "model") then
				walk(st)
				if #out > 0 then
					break
				end
			end
		end
	end
	return (#out > 0) and table.concat(out, "\n") or nil
end

local function askAntigravityDev(prompt)
	if not (writefile and readfile) then
		return "Executor missing writefile/readfile."
	end
	local reqId = "hub_ai_" .. tostring(math.floor(os.clock() * 1000)) .. "_" .. tostring(math.random(100, 999))
	local payload = {
		id = reqId,
		prompt = prompt,
		game = currentGameName,
		placeId = game.PlaceId,
		gameId = game.GameId,
		context = "Game: " .. currentGameName .. " (PlaceId=" .. tostring(game.PlaceId) .. ")",
		timestamp = os.date("%Y-%m-%d %H:%M:%S"),
	}
	pcall(writefile, "AntigravityBridge/ai_inbox.json", HttpService:JSONEncode(payload))
	local t0 = os.clock()
	local sawAck = false
	while Win.IsAlive() and (os.clock() - t0) < 160 do
		task.wait(0.5)
		if isfile and isfile("AntigravityBridge/ai_outbox.json") then
			local okR, raw = pcall(readfile, "AntigravityBridge/ai_outbox.json")
			if okR and type(raw) == "string" and raw ~= "" then
				local okD, data = pcall(HttpService.JSONDecode, HttpService, raw)
				if okD and type(data) == "table" and tostring(data.id) == reqId then
					if data.status == "working" then
						sawAck = true
					elseif data.status == "done" or data.status == "error" then
						return tostring(data.text or data.error or "Done.")
					end
				end
			end
		end
		if not sawAck and (os.clock() - t0) > 8.0 then
			return "Dev Watcher is offline on PC. Switch back to Gemini Fast mode or start KoYoX_AI_Watcher.ps1."
		end
	end
	return "Timed out waiting for Antigravity."
end

local function askKoYoXAI(prompt)
	local low = prompt:lower()
	local m = Win.GetMetrics()
	if low == "fps" then
		return string.format("Current FPS: %d", math.floor(m.fps))
	end
	if low == "ping" then
		return string.format("Current Ping: %d ms", math.floor(m.ping))
	end
	if low == "time" then
		return "Local Time: " .. os.date("%H:%M:%S")
	end
	if low == "esp" then
		runFileAsync({ "KoYoX/Extras/ESP_Universal.lua", "Extras/ESP_Universal.lua" }, "ESP Universal")
		return "Launched KoYoX ESP Universal!"
	end

	if aiMode == "Dev" then
		return askAntigravityDev(prompt)
	end

	local key = readLocalApiKey()
	if key == "" then
		return "No Gemini API key yet. Click the Gear button here to open full KoYoX AI and save your key!"
	end
	local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
		or request
		or http_request
	if type(reqFn) ~= "function" then
		return "Executor missing HTTP request()."
	end

	for _, modelName in ipairs({ "gemini-3.5-flash-lite", "gemini-3.1-flash-lite" }) do
		local payload = {
			model = modelName,
			input = "[Game: " .. currentGameName .. "] User: " .. prompt,
			system_instruction = "You are KoYoX AI, a cute, witty Roblox gaming buddy. Reply concisely (1-3 short sentences) in the SAME language the user writes (Thai or English).",
			store = true,
		}
		if aiPrevInteractionId then
			payload.previous_interaction_id = aiPrevInteractionId
		end
		local okR, resp = pcall(reqFn, {
			Url = "https://generativelanguage.googleapis.com/v1/interactions",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["x-goog-api-key"] = key },
			Body = HttpService:JSONEncode(payload),
		})
		if okR and type(resp) == "table" then
			local code = tonumber(resp.StatusCode or resp.status_code) or 0
			local okD, parsed = pcall(HttpService.JSONDecode, HttpService, tostring(resp.Body or resp.body or ""))
			if code >= 200 and code < 300 and okD and type(parsed) == "table" then
				if type(parsed.id) == "string" then
					aiPrevInteractionId = parsed.id
				end
				local txt = extractInteractionText(parsed)
				if txt then
					return txt
				end
			else
				aiPrevInteractionId = nil
			end
		end
	end
	return "Gemini is busy right now, try again in a second!"
end

floatingAI = Win:CreateFloatingAI({
	Title = "KOYOX AI",
	Sub = "Gemini Fast",
	Placeholder = "Chat with KoYoX AI (or fps / ping / esp)...",
	OnSend = askKoYoXAI,
	OnModeToggle = function()
		if aiMode == "Fast" then
			aiMode = "Dev"
			return "Dev Agent", T.Mint
		else
			aiMode = "Fast"
			return "Gemini Fast", T.Accent
		end
	end,
	OnGear = function()
		runFileAsync({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua" }, "KoYoX AI")
	end,
})
floatingAI.AddMessage(
	"Hi! Click 'Gemini Fast' at the top of this box to switch between Gemini Chat and Antigravity Dev Agent.",
	false
)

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
