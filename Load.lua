--====================================================================
--  KOYOX CLOUD LOADER v3.0 | Instant Core + Parallel Lazy Sync
--  Friends run ONE line:
--    loadstring(game:HttpGet("https://raw.githubusercontent.com/Kyzxcv/KoYoX-Hub/main/Load.lua"))()
--  Boot downloads ONLY 5 core files in parallel (~1s!) + per-file MD5 diff!
--  Individual games & tools sync on-demand in <1s when launched from Hub!
--====================================================================

local HttpService  = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local Players      = game:GetService("Players")

local env = (getgenv and getgenv()) or _G

local REPO = (env and type(env.KOYOX_REPO) == "string" and env.KOYOX_REPO ~= "") and env.KOYOX_REPO
	or "Kyzxcv/KoYoX-Hub"
local BRANCH = (env and type(env.KOYOX_BRANCH) == "string" and env.KOYOX_BRANCH ~= "") and env.KOYOX_BRANCH or "main"
local RAW_BASE = string.format("https://raw.githubusercontent.com/%s/%s/", REPO, BRANCH)

local ROOT_DIR   = "KoYoX"
local VER_FILE   = ROOT_DIR .. "/.remote_ver"
local HASH_FILE  = ROOT_DIR .. "/.file_hashes.json"
local THEME_FILE = ROOT_DIR .. "/theme.txt"
local MAX_WORKERS = 6

-- Cozy Pastel Theme Palettes (Matches KoYoX_UI.lua!)
local Themes = {
	KuromiVelvet = {
		Side = Color3.fromRGB(24, 20, 31), Dark = Color3.fromRGB(16, 13, 22),
		Accent = Color3.fromRGB(192, 155, 255), Accent2 = Color3.fromRGB(255, 143, 196),
		Border1 = Color3.fromRGB(214, 182, 255), Border2 = Color3.fromRGB(255, 164, 212),
		Text = Color3.fromRGB(247, 242, 255), Sub = Color3.fromRGB(194, 182, 214), Dim = Color3.fromRGB(132, 120, 154),
		Mint = Color3.fromRGB(134, 240, 196), Rose = Color3.fromRGB(244, 114, 142), Yellow = Color3.fromRGB(255, 224, 130),
	},
	TaroMilk = {
		Side = Color3.fromRGB(27, 24, 38), Dark = Color3.fromRGB(18, 16, 26),
		Accent = Color3.fromRGB(212, 186, 255), Accent2 = Color3.fromRGB(142, 242, 204),
		Border1 = Color3.fromRGB(224, 200, 255), Border2 = Color3.fromRGB(154, 246, 212),
		Text = Color3.fromRGB(248, 246, 255), Sub = Color3.fromRGB(196, 190, 220), Dim = Color3.fromRGB(134, 128, 160),
		Mint = Color3.fromRGB(142, 242, 204), Rose = Color3.fromRGB(244, 122, 152), Yellow = Color3.fromRGB(255, 226, 142),
	},
	MidnightSakura = {
		Side = Color3.fromRGB(28, 19, 31), Dark = Color3.fromRGB(18, 12, 20),
		Accent = Color3.fromRGB(255, 162, 206), Accent2 = Color3.fromRGB(210, 156, 255),
		Border1 = Color3.fromRGB(255, 176, 216), Border2 = Color3.fromRGB(218, 172, 255),
		Text = Color3.fromRGB(255, 244, 250), Sub = Color3.fromRGB(214, 184, 202), Dim = Color3.fromRGB(148, 118, 138),
		Mint = Color3.fromRGB(152, 240, 208), Rose = Color3.fromRGB(255, 120, 152), Yellow = Color3.fromRGB(255, 222, 146),
	},
	DreamyBerry = {
		Side = Color3.fromRGB(23, 20, 35), Dark = Color3.fromRGB(15, 13, 24),
		Accent = Color3.fromRGB(212, 152, 255), Accent2 = Color3.fromRGB(255, 180, 158),
		Border1 = Color3.fromRGB(220, 168, 255), Border2 = Color3.fromRGB(142, 222, 255),
		Text = Color3.fromRGB(246, 244, 255), Sub = Color3.fromRGB(190, 186, 216), Dim = Color3.fromRGB(128, 124, 156),
		Mint = Color3.fromRGB(142, 242, 206), Rose = Color3.fromRGB(248, 118, 148), Yellow = Color3.fromRGB(255, 224, 144),
	},
}

local T = Themes.KuromiVelvet
if readfile and isfile and isfile(THEME_FILE) then
	local okT, rawT = pcall(readfile, THEME_FILE)
	if okT and type(rawT) == "string" then
		local k = rawT:gsub("%s+", "")
		if Themes[k] then T = Themes[k] end
	end
end

-- ====================================================================
-- Kuromi Velvet Frosted Updater Splash (Pure-Vector, Zero Tofu)
-- ====================================================================
local guiParent
do
	local okH, h = pcall(function() return gethui and gethui() end)
	if okH and h then
		guiParent = h
	else
		local okC, cg = pcall(function() return game:GetService("CoreGui") end)
		guiParent = (okC and cg) or Players.LocalPlayer:WaitForChild("PlayerGui")
	end
end

local oldSplash = guiParent:FindFirstChild("KoYoX_CloudLoader_UI")
if oldSplash then pcall(function() oldSplash:Destroy() end) end

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_CloudLoader_UI"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.DisplayOrder = 100200
sg.Parent = guiParent

local card = Instance.new("Frame", sg)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 18)
card.Size = UDim2.fromOffset(386, 154)
card.BackgroundColor3 = T.Side
card.BackgroundTransparency = 1
card.BorderSizePixel = 0
card.ClipsDescendants = true
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 20)

local cScale = Instance.new("UIScale", card)
cScale.Scale = 0.84

local cStroke = Instance.new("UIStroke", card)
cStroke.Color = Color3.new(1, 1, 1)
cStroke.Transparency = 0.15
cStroke.Thickness = 1.8
cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

local borderGrad = Instance.new("UIGradient", cStroke)
borderGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.0, T.Border1),
	ColorSequenceKeypoint.new(0.5, T.Border2),
	ColorSequenceKeypoint.new(1.0, T.Border1),
})

-- Local KoYoX Logo (if cached) or Pure-Vector Sparkle
local logoUri = nil
do
	local assetFn = env and (env.getcustomasset or env.getsynasset)
	if type(assetFn) == "function" and isfile then
		for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png" }) do
			if isfile(lp) then
				local okU, u = pcall(assetFn, lp)
				if okU and type(u) == "string" and u ~= "" then logoUri = u; break end
			end
		end
	end
end

local iconWrap = Instance.new("Frame", card)
iconWrap.Position = UDim2.fromOffset(20, 22)
iconWrap.Size = UDim2.fromOffset(52, 52)
iconWrap.BackgroundColor3 = T.Dark
iconWrap.BorderSizePixel = 0
Instance.new("UICorner", iconWrap).CornerRadius = UDim.new(0, 14)
local iwStroke = Instance.new("UIStroke", iconWrap)
iwStroke.Color = T.Accent2; iwStroke.Transparency = 0.45; iwStroke.Thickness = 1.2

if logoUri then
	local img = Instance.new("ImageLabel", iconWrap)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromOffset(42, 36)
	img.BackgroundTransparency = 1
	img.Image = logoUri
	img.ScaleType = Enum.ScaleType.Fit
else
	local spV = Instance.new("Frame", iconWrap)
	spV.AnchorPoint = Vector2.new(0.5, 0.5); spV.Position = UDim2.fromScale(0.5, 0.5)
	spV.Size = UDim2.fromOffset(4, 24); spV.BackgroundColor3 = T.Accent2; spV.BorderSizePixel = 0
	Instance.new("UICorner", spV).CornerRadius = UDim.new(1, 0)
	local spH = Instance.new("Frame", iconWrap)
	spH.AnchorPoint = Vector2.new(0.5, 0.5); spH.Position = UDim2.fromScale(0.5, 0.5)
	spH.Size = UDim2.fromOffset(24, 4); spH.BackgroundColor3 = T.Accent; spH.BorderSizePixel = 0
	Instance.new("UICorner", spH).CornerRadius = UDim.new(1, 0)
end

local dot = Instance.new("Frame", card)
dot.Position = UDim2.fromOffset(86, 27)
dot.Size = UDim2.fromOffset(9, 9)
dot.BackgroundColor3 = T.Accent2
dot.BorderSizePixel = 0
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local titleLbl = Instance.new("TextLabel", card)
titleLbl.Position = UDim2.fromOffset(102, 20)
titleLbl.Size = UDim2.new(1, -166, 0, 22)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 16
titleLbl.TextColor3 = T.Text
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "KOYOX CLOUD"

local pctPill = Instance.new("TextLabel", card)
pctPill.AnchorPoint = Vector2.new(1, 0)
pctPill.Position = UDim2.new(1, -20, 0, 21)
pctPill.Size = UDim2.fromOffset(48, 22)
pctPill.BackgroundColor3 = T.Dark
pctPill.Font = Enum.Font.GothamBold
pctPill.TextSize = 10
pctPill.TextColor3 = T.Accent2
pctPill.Text = "0%"
Instance.new("UICorner", pctPill).CornerRadius = UDim.new(1, 0)
local ppStroke = Instance.new("UIStroke", pctPill)
ppStroke.Color = T.Accent; ppStroke.Transparency = 0.55; ppStroke.Thickness = 1

local statusLbl = Instance.new("TextLabel", card)
statusLbl.Position = UDim2.fromOffset(86, 48)
statusLbl.Size = UDim2.new(1, -106, 0, 18)
statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.GothamMedium
statusLbl.TextSize = 12
statusLbl.TextColor3 = T.Sub
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
statusLbl.Text = "Connecting to KoYoX Cloud..."

local barBg = Instance.new("Frame", card)
barBg.Position = UDim2.fromOffset(20, 94)
barBg.Size = UDim2.new(1, -40, 0, 9)
barBg.BackgroundColor3 = T.Dark
barBg.BorderSizePixel = 0
barBg.ClipsDescendants = true
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame", barBg)
barFill.Size = UDim2.new(0.05, 0, 1, 0)
barFill.BackgroundColor3 = Color3.new(1, 1, 1)
barFill.BorderSizePixel = 0
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
local barGrad = Instance.new("UIGradient", barFill)
barGrad.Color = ColorSequence.new(T.Accent, T.Accent2)

local detailLbl = Instance.new("TextLabel", card)
detailLbl.Position = UDim2.fromOffset(20, 114)
detailLbl.Size = UDim2.new(1, -40, 0, 16)
detailLbl.BackgroundTransparency = 1
detailLbl.Font = Enum.Font.Gotham
detailLbl.TextSize = 10
detailLbl.TextColor3 = T.Dim
detailLbl.TextXAlignment = Enum.TextXAlignment.Left
detailLbl.TextTruncate = Enum.TextTruncate.AtEnd
detailLbl.Text = REPO .. " (" .. BRANCH .. ")"

-- Smooth Entrance & Rotating Glow Animation
TweenService:Create(card, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
	BackgroundTransparency = 0.04,
	Position = UDim2.fromScale(0.5, 0.5),
}):Play()
TweenService:Create(cScale, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
	Scale = 1,
}):Play()

local animConn = RunService.RenderStepped:Connect(function(dt)
	if not sg or not sg.Parent then return end
	borderGrad.Rotation = (borderGrad.Rotation + dt * 110) % 360
end)

local function setProgress(frac, msg, detail)
	local p = math.clamp(frac or 0, 0.04, 1)
	TweenService:Create(barFill, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.new(p, 0, 1, 0),
	}):Play()
	pctPill.Text = tostring(math.floor(p * 100 + 0.5)) .. "%"
	if msg then statusLbl.Text = tostring(msg) end
	if detail then detailLbl.Text = tostring(detail) end
end

local function closeSplash(delaySec)
	task.delay(delaySec or 0.4, function()
		if animConn then pcall(function() animConn:Disconnect() end) end
		if not sg or not sg.Parent then return end
		TweenService:Create(cScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.84 }):Play()
		TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		task.delay(0.25, function()
			if sg and sg.Parent then pcall(function() sg:Destroy() end) end
		end)
	end)
end

-- ====================================================================
-- Helpers: Folder creation + HTTP fetch
-- ====================================================================
local function ensureFolderPath(filePath)
	if not makefolder then return end
	local acc = ""
	local parts = string.split(filePath, "/")
	for i = 1, #parts - 1 do
		acc = (acc == "") and parts[i] or (acc .. "/" .. parts[i])
		if not isfolder or not isfolder(acc) then pcall(makefolder, acc) end
	end
end

local function httpGetRaw(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and #res > 0 then return true, res end
	local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
		or request or http_request
	if type(reqFn) == "function" then
		local okR, resp = pcall(reqFn, { Url = url, Method = "GET" })
		if okR and type(resp) == "table" and tonumber(resp.StatusCode) == 200 and type(resp.Body) == "string" then
			return true, resp.Body
		end
	end
	return false, tostring(res)
end

local function urlEncodePath(rel)
	return (rel:gsub(" ", "%%20"))
end

-- ====================================================================
-- Main Auto-Sync Flow
-- ====================================================================
if not (writefile and readfile and isfile and loadfile) then
	setProgress(1, "Error: Executor missing file functions.", "Need writefile / readfile / loadfile")
	dot.BackgroundColor3 = T.Rose
	closeSplash(4.0)
	return
end

if REPO == "YOUR_GITHUB_USER/YOUR_REPO" then
	setProgress(1, "Setup needed: Set your GitHub REPO in Load.lua!", "Edit REPO = 'username/repo' first")
	dot.BackgroundColor3 = T.Yellow
	closeSplash(5.0)
	return
end

local cacheBust = "?t=" .. tostring(os.time())
setProgress(0.12, "Checking latest KoYoX version...", REPO .. " (" .. BRANCH .. ")")

local okMan, rawMan = httpGetRaw(RAW_BASE .. "manifest.json" .. cacheBust)
local manifest = nil
if okMan then
	local okD, dec = pcall(HttpService.JSONDecode, HttpService, rawMan)
	if okD and type(dec) == "table" and type(dec.files) == "table" then
		manifest = dec
	end
end

if not manifest then
	if isfile(ROOT_DIR .. "/Hub.lua") then
		setProgress(1, "Offline mode - Launching cached KoYoX Hub...", "Could not reach GitHub manifest")
		dot.BackgroundColor3 = T.Yellow
		closeSplash(0.6)
		task.spawn(function() pcall(loadfile(ROOT_DIR .. "/Hub.lua")) end)
		return
	end
	setProgress(1, "Failed to fetch manifest.json from GitHub.", "Check Repo is Public & URL is valid")
	dot.BackgroundColor3 = T.Rose
	closeSplash(4.5)
	return
end

local remoteVer = tostring(manifest.version or "0")

-- Per-file hash cache so ONLY genuinely changed/missing files are ever downloaded!
local localHashes = {}
if isfile(HASH_FILE) then
	local okH, rawH = pcall(readfile, HASH_FILE)
	if okH and type(rawH) == "string" and rawH ~= "" then
		local okD, decH = pcall(HttpService.JSONDecode, HttpService, rawH)
		if okD and type(decH) == "table" then localHashes = decH end
	end
end

local function saveLocalHashes()
	if makefolder and (not isfolder or not isfolder(ROOT_DIR)) then pcall(makefolder, ROOT_DIR) end
	local okE, enc = pcall(HttpService.JSONEncode, HttpService, localHashes)
	if okE and type(enc) == "string" then pcall(writefile, HASH_FILE, enc) end
end

local function inferGroup(remoteRel, explicitGroup)
	if type(explicitGroup) == "string" and explicitGroup ~= "" then return explicitGroup end
	local g = remoteRel:match("^games/([^/]+)/")
	if g then return "game:" .. g end
	local t = remoteRel:match("^tools/([^/]+)%.lua$")
	if t then return "tool:" .. t end
	return "core"
end

-- Parallel worker-pool downloader (up to 6 concurrent HTTP requests!)
local function downloadBatchParallel(items, onStep)
	local total = #items
	if total == 0 then return 0 end
	if makefolder and (not isfolder or not isfolder(ROOT_DIR)) then pcall(makefolder, ROOT_DIR) end
	local nextIdx, doneCount, failed = 1, 0, 0
	local workers = math.min(MAX_WORKERS, total)
	for _ = 1, workers do
		task.spawn(function()
			while true do
				local i = nextIdx
				if i > total then break end
				nextIdx = i + 1
				local item = items[i]
				local okF, body = httpGetRaw(RAW_BASE .. urlEncodePath(item.remote) .. cacheBust)
				if okF then
					ensureFolderPath(item.dst)
					pcall(writefile, item.dst, body)
					if item.hash ~= "" then
						localHashes[item.rel] = item.hash
					else
						localHashes[item.rel] = remoteVer
					end
				else
					failed = failed + 1
				end
				doneCount = doneCount + 1
				if type(onStep) == "function" then
					pcall(onStep, doneCount, total, item.rel)
				end
			end
		end)
	end
	while doneCount < total do
		task.wait(0.04)
	end
	saveLocalHashes()
	return failed
end

local function collectGroupDiff(wantGroup)
	local list = {}
	for _, entry in ipairs(manifest.files) do
		local remoteRel = (type(entry) == "table") and tostring(entry.remote or entry.path or "") or tostring(entry)
		local localRel  = (type(entry) == "table") and tostring(entry.localPath or entry.path or remoteRel) or tostring(entry)
		local hashVal   = (type(entry) == "table" and type(entry.hash) == "string") and entry.hash or ""
		local grp       = inferGroup(remoteRel, type(entry) == "table" and entry.group or nil)
		if remoteRel ~= "" and remoteRel ~= "Load.lua" and remoteRel ~= "manifest.json" and grp == wantGroup then
			local dst = ROOT_DIR .. "/" .. localRel
			local wantSig = (hashVal ~= "") and hashVal or remoteVer
			local haveFile = isfile(dst)
			if (not haveFile) or (localHashes[localRel] ~= wantSig) then
				table.insert(list, { remote = remoteRel, rel = localRel, dst = dst, hash = hashVal })
			end
		end
	end
	return list
end

-- Expose fast on-demand group sync to KoYoX Hub (downloads ONLY the game/tool you click!)
if env then
	env.__KOYOX_ENSURE_GROUP = function(groupKey, onStatus)
		local diff = collectGroupDiff(tostring(groupKey or ""))
		if #diff == 0 then return true, 0 end
		if type(onStatus) == "function" then
			pcall(onStatus, string.format("Syncing 0/%d...", #diff))
		end
		local failed = downloadBatchParallel(diff, function(done, tot)
			if type(onStatus) == "function" then
				pcall(onStatus, string.format("Syncing %d/%d...", done, tot))
			end
		end)
		return (failed == 0), #diff
	end
end

-- Startup ONLY syncs CORE (5 files) in parallel -> ~1 second boot!
local toDownload = collectGroupDiff("core")
if #toDownload == 0 then
	pcall(writefile, VER_FILE, remoteVer)
	setProgress(1, "KoYoX Core ready! Instant launch...", "Version " .. remoteVer .. " (On-Demand Games)")
	dot.BackgroundColor3 = T.Mint
else
	setProgress(0.22, string.format("Fast-syncing %d core files...", #toDownload), "Version " .. remoteVer)
	local failed = downloadBatchParallel(toDownload, function(done, tot, rel)
		local frac = 0.22 + (0.74 * (done / tot))
		setProgress(frac, string.format("Core (%d/%d): %s", done, tot, rel), "Version " .. remoteVer)
	end)
	if failed == 0 then
		pcall(writefile, VER_FILE, remoteVer)
		setProgress(1, "Core ready! Launching KoYoX Hub...", "Version " .. remoteVer .. " (On-Demand Games)")
		dot.BackgroundColor3 = T.Mint
	else
		setProgress(1, string.format("Synced with %d warnings. Launching Hub...", failed), "Version " .. remoteVer)
		dot.BackgroundColor3 = T.Yellow
	end
end

closeSplash(0.28)
task.delay(0.12, function()
	if isfile(ROOT_DIR .. "/Hub.lua") then
		local fn, err = loadfile(ROOT_DIR .. "/Hub.lua")
		if fn then
			task.spawn(function() pcall(fn) end)
		else
			warn("[KoYoX Cloud] Hub.lua load error: " .. tostring(err))
		end
	end
end)
