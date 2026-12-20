-- KoYoX Cloud Loader v1.0 (Auto-Sync GitHub Bootstrapper)
-- Friends run ONE line:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_GITHUB_USER/YOUR_REPO/main/Load.lua"))()
-- Automatically downloads & updates KoYoX into workspace/KoYoX/ and launches Hub.lua!

local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local env = (getgenv and getgenv()) or _G

-- ==========================================
-- CONFIG: Set your GitHub "username/repo" & branch
-- ==========================================
local REPO = (env and type(env.KOYOX_REPO) == "string" and env.KOYOX_REPO ~= "") and env.KOYOX_REPO
	or "YOUR_GITHUB_USER/YOUR_REPO"
local BRANCH = (env and type(env.KOYOX_BRANCH) == "string" and env.KOYOX_BRANCH ~= "") and env.KOYOX_BRANCH or "main"
local RAW_BASE = string.format("https://raw.githubusercontent.com/%s/%s/", REPO, BRANCH)

local ROOT_DIR = "KoYoX"
local VER_FILE = ROOT_DIR .. "/.remote_ver"

-- ==========================================
-- Sleek Animated Obsidian Glass Updater UI (Pure-Vector, Zero Tofu)
-- ==========================================
local guiParent
do
	local okH, h = pcall(function()
		return gethui and gethui()
	end)
	if okH and h then
		guiParent = h
	else
		local okC, cg = pcall(function()
			return game:GetService("CoreGui")
		end)
		guiParent = (okC and cg) or Players.LocalPlayer:WaitForChild("PlayerGui")
	end
end

local oldSplash = guiParent:FindFirstChild("KoYoX_CloudLoader_UI")
if oldSplash then
	pcall(function()
		oldSplash:Destroy()
	end)
end

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_CloudLoader_UI"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.DisplayOrder = 100200
sg.Parent = guiParent

local card = Instance.new("Frame", sg)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.new(0.5, 0, 0.5, 18)
card.Size = UDim2.fromOffset(372, 134)
card.BackgroundColor3 = Color3.fromRGB(11, 13, 22)
card.BackgroundTransparency = 1
card.BorderSizePixel = 0
card.ClipsDescendants = true
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

local cScale = Instance.new("UIScale", card)
cScale.Scale = 0.86

local cStroke = Instance.new("UIStroke", card)
cStroke.Color = Color3.fromRGB(139, 92, 246)
cStroke.Transparency = 0.35
cStroke.Thickness = 1.2

local stripe = Instance.new("Frame", card)
stripe.Size = UDim2.new(1, 0, 0, 3)
stripe.BorderSizePixel = 0
stripe.BackgroundColor3 = Color3.new(1, 1, 1)
local stripeGrad = Instance.new("UIGradient", stripe)
stripeGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.0, Color3.fromRGB(56, 189, 248)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 85, 247)),
	ColorSequenceKeypoint.new(1.0, Color3.fromRGB(52, 211, 153)),
})

local dot = Instance.new("Frame", card)
dot.Position = UDim2.fromOffset(18, 22)
dot.Size = UDim2.fromOffset(9, 9)
dot.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
dot.BorderSizePixel = 0
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

local titleLbl = Instance.new("TextLabel", card)
titleLbl.Position = UDim2.fromOffset(35, 16)
titleLbl.Size = UDim2.new(1, -54, 0, 22)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 15
titleLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "KOYOX CLOUD UPDATER"

local statusLbl = Instance.new("TextLabel", card)
statusLbl.Position = UDim2.fromOffset(18, 46)
statusLbl.Size = UDim2.new(1, -36, 0, 18)
statusLbl.BackgroundTransparency = 1
statusLbl.Font = Enum.Font.GothamMedium
statusLbl.TextSize = 12
statusLbl.TextColor3 = Color3.fromRGB(168, 180, 206)
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
statusLbl.Text = "Connecting to KoYoX Cloud..."

local barBg = Instance.new("Frame", card)
barBg.Position = UDim2.fromOffset(18, 76)
barBg.Size = UDim2.new(1, -36, 0, 10)
barBg.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
barBg.BorderSizePixel = 0
barBg.ClipsDescendants = true
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame", barBg)
barFill.Size = UDim2.new(0.06, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
barFill.BorderSizePixel = 0
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
local barGrad = Instance.new("UIGradient", barFill)
barGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0.0, Color3.fromRGB(56, 189, 248)),
	ColorSequenceKeypoint.new(1.0, Color3.fromRGB(168, 85, 247)),
})

local subLbl = Instance.new("TextLabel", card)
subLbl.Position = UDim2.fromOffset(18, 96)
subLbl.Size = UDim2.new(1, -36, 0, 16)
subLbl.BackgroundTransparency = 1
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 10
subLbl.TextColor3 = Color3.fromRGB(115, 128, 152)
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.Text = "Auto-syncing latest scripts  |  by KoYoX"

-- Fluid pop-in entrance
TweenService:Create(cScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 0.04,
}):Play()

local animConn = RunService.RenderStepped:Connect(function(dt)
	if sg and sg.Parent then
		stripeGrad.Offset = Vector2.new(((stripeGrad.Offset.X + dt * 0.55 + 1) % 2) - 1, 0)
	end
end)

local function setProgress(frac, msg, sub)
	frac = math.clamp(frac, 0.02, 1)
	statusLbl.Text = tostring(msg or "")
	if sub then
		subLbl.Text = tostring(sub)
	end
	TweenService:Create(barFill, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.new(frac, 0, 1, 0),
	}):Play()
end

local function closeSplash(delaySec)
	task.delay(delaySec or 0.25, function()
		if animConn then
			pcall(function()
				animConn:Disconnect()
			end)
		end
		TweenService
			:Create(cScale, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 })
			:Play()
		TweenService:Create(
			card,
			TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In),
			{ BackgroundTransparency = 1 }
		):Play()
		task.delay(0.24, function()
			if sg and sg.Parent then
				pcall(function()
					sg:Destroy()
				end)
			end
		end)
	end)
end

-- ==========================================
-- Helpers: Folder creation + HTTP fetch
-- ==========================================
local function ensureFolderPath(filePath)
	if not makefolder then
		return
	end
	local acc = ""
	local parts = string.split(filePath, "/")
	for i = 1, #parts - 1 do
		acc = (acc == "") and parts[i] or (acc .. "/" .. parts[i])
		if not isfolder or not isfolder(acc) then
			pcall(makefolder, acc)
		end
	end
end

local function httpGetRaw(url)
	local ok, res = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(res) == "string" and #res > 0 then
		return true, res
	end
	local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
		or request
		or http_request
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

-- ==========================================
-- Main Auto-Sync Flow
-- ==========================================
if not (writefile and readfile and isfile and loadfile) then
	setProgress(1, "Error: Executor missing file functions.", "Need writefile / readfile / loadfile")
	dot.BackgroundColor3 = Color3.fromRGB(248, 113, 113)
	closeSplash(4.0)
	return
end

if REPO == "YOUR_GITHUB_USER/YOUR_REPO" then
	setProgress(1, "Setup needed: Set your GitHub REPO in Load.lua!", "Edit REPO = 'username/repo' first")
	dot.BackgroundColor3 = Color3.fromRGB(251, 191, 36)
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
	-- Offline fallback if already installed locally
	if isfile(ROOT_DIR .. "/Hub.lua") then
		setProgress(1, "Offline mode - Launching cached KoYoX Hub...", "Could not reach GitHub manifest")
		dot.BackgroundColor3 = Color3.fromRGB(251, 191, 36)
		closeSplash(0.6)
		task.spawn(function()
			pcall(loadfile(ROOT_DIR .. "/Hub.lua"))
		end)
		return
	end
	setProgress(1, "Failed to fetch manifest.json from GitHub.", "Check Repo is Public & URL is valid")
	dot.BackgroundColor3 = Color3.fromRGB(248, 113, 113)
	closeSplash(4.5)
	return
end

local remoteVer = tostring(manifest.version or "0")
local localVer = ""
if isfile(VER_FILE) then
	local okV, v = pcall(readfile, VER_FILE)
	if okV and type(v) == "string" then
		localVer = v:gsub("%s+", "")
	end
end

-- Determine which files need download
local toDownload = {}
local needFullSync = (localVer ~= remoteVer)
for _, entry in ipairs(manifest.files) do
	local remoteRel = (type(entry) == "table") and tostring(entry.remote or entry.path or "") or tostring(entry)
	local localRel = (type(entry) == "table") and tostring(entry.localPath or entry.path or remoteRel) or tostring(entry)
	if remoteRel ~= "" and remoteRel ~= "Load.lua" and remoteRel ~= "manifest.json" then
		local localPath = ROOT_DIR .. "/" .. localRel
		if needFullSync or not isfile(localPath) then
			table.insert(toDownload, { remote = remoteRel, rel = localRel, dst = localPath })
		end
	end
end

if #toDownload == 0 then
	setProgress(1, "KoYoX is up to date! Launching Hub...", "Version " .. remoteVer)
	dot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
else
	if makefolder and (not isfolder or not isfolder(ROOT_DIR)) then
		pcall(makefolder, ROOT_DIR)
	end
	local failed = 0
	for i, item in ipairs(toDownload) do
		local frac = 0.15 + (0.80 * (i / #toDownload))
		setProgress(frac, string.format("Syncing (%d/%d): %s", i, #toDownload, item.rel), "Version " .. remoteVer)
		local okF, body = httpGetRaw(RAW_BASE .. urlEncodePath(item.remote) .. cacheBust)
		if okF then
			ensureFolderPath(item.dst)
			pcall(writefile, item.dst, body)
		else
			failed = failed + 1
		end
	end
	if failed == 0 then
		pcall(writefile, VER_FILE, remoteVer)
		setProgress(1, "Update complete! Launching KoYoX Hub...", "Version " .. remoteVer .. " Ready")
		dot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
	else
		setProgress(1, string.format("Synced with %d warnings. Launching Hub...", failed), "Version " .. remoteVer)
		dot.BackgroundColor3 = Color3.fromRGB(251, 191, 36)
	end
end

closeSplash(0.45)
task.delay(0.25, function()
	if isfile(ROOT_DIR .. "/Hub.lua") then
		local fn, err = loadfile(ROOT_DIR .. "/Hub.lua")
		if fn then
			task.spawn(function()
				pcall(fn)
			end)
		else
			warn("[KoYoX Cloud] Hub.lua load error: " .. tostring(err))
		end
	end
end)
