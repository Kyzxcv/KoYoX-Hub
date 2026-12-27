--====================================================================
--  KOYOX | ANIME PIXEL LEGENDS — HEADLESS SUMMON UI (STANDALONE)
--  * 100% Zero Cutscene (Direct Remotes.Roll:InvokeServer)
--  * Safe to run alongside Xenon or any other script (Zero conflicts!)
--  * Left: Live Limited Banner (x1 / x10 / x50)
--  * Right: Standard Normal Banner (x1 / x10 / x50)
--  * Ultra-low RAM (< 10 KB), Draggable, Minimizable (- / RightShift)
--====================================================================

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_SUMMON_SHUTDOWN) == "function" then
	pcall(env.__KOYOX_SUMMON_SHUTDOWN)
	env.__KOYOX_SUMMON_SHUTDOWN = nil
	task.wait(0.05)
end

-- Identity-safe module require & call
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

local function safeCall(fn, ...)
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
local PlayerData = reqMod(ClientFolder, "PlayerData")

local function readData()
	if not (PlayerData and type(PlayerData.Get) == "function") then
		return nil
	end
	local d = safeCall(PlayerData.Get)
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

local function getLiveLimitedBanner()
	if DefsMod and type(DefsMod.Banners) == "table" then
		local nowUnix = os.time()
		for _, b in pairs(DefsMod.Banners) do
			if type(b) == "table" and type(b.id) == "string" then
				if type(DefsMod.BannerLive) == "function" then
					if safeCall(DefsMod.BannerLive, b, nowUnix) == true then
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

local function getPity(d)
	if not d then
		return 0
	end
	if DefsMod and type(DefsMod.PityOf) == "function" then
		local p = safeCall(DefsMod.PityOf, d, nil)
		if type(p) == "number" then
			return p
		end
	end
	if type(d.pity) == "table" then
		return tonumber(d.pity.standard or d.pity.std or d.pity[1]) or 0
	end
	return tonumber(d.pity) or 0
end

local function getUnitInfo(key)
	local u = (DefsMod and type(DefsMod.Chars) == "table") and DefsMod.Chars[key] or nil
	local name = (type(u) == "table" and type(u.name) == "string" and u.name ~= "") and u.name or tostring(key)
	local rar = (type(u) == "table" and tonumber(u.rarity or u.r or u.rar)) or 1
	local isSec = (DefsMod and type(DefsMod.IsSecret) == "function") and (safeCall(DefsMod.IsSecret, key) == true) or false
	return name, isSec and 5 or rar, isSec
end

-- Remember window position
local POS_FILE = "KoYoX/apl_summon_pos.json"
local posX, posY = 380, 20
if isfile and readfile and isfile(POS_FILE) then
	local okR, raw = pcall(readfile, POS_FILE)
	if okR and type(raw) == "string" then
		local okD, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
		if okD and type(tbl) == "table" then
			posX = math.clamp(tonumber(tbl.x) or 380, 0, 1600)
			posY = math.clamp(tonumber(tbl.y) or 20, 0, 900)
		end
	end
end
local function savePos(x, y)
	if not writefile then
		return
	end
	if makefolder and (not isfolder or not isfolder("KoYoX")) then
		pcall(makefolder, "KoYoX")
	end
	local okE, enc = pcall(HttpService.JSONEncode, HttpService, { x = math.floor(x), y = math.floor(y) })
	if okE and type(enc) == "string" then
		pcall(writefile, POS_FILE, enc)
	end
end

-- Core headless roll (0% cutscene!)
local rolling = false
local totalPulls = 0
local function doRoll(cnt, isLimited)
	if rolling then
		return false, "กำลังสุ่มอยู่ รอสักครู่..."
	end
	local rollRf = Remotes and Remotes:FindFirstChild("Roll")
	if not (rollRf and rollRf:IsA("RemoteFunction")) then
		return false, "ไม่พบ Remote สุ่ม (Roll)"
	end

	rolling = true
	local bannerId, bannerName = nil, "ธรรมดา"
	if isLimited then
		bannerId, bannerName = getLiveLimitedBanner()
	end

	local ok, res = pcall(function()
		return rollRf:InvokeServer(cnt, bannerId, nil, nil, nil)
	end)
	rolling = false

	if ok and type(res) == "table" and res.ok ~= false and not res.msg then
		totalPulls = totalPulls + cnt
		local bestR = 0
		local highs = {}
		local items = type(res.results) == "table" and res.results or {}
		for _, r in ipairs(items) do
			if type(r) == "table" and type(r.key) == "string" then
				local uName, rar, isSec = getUnitInfo(r.key)
				if rar > bestR then
					bestR = rar
				end
				if rar >= 4 then
					table.insert(highs, uName .. (isSec and " [SECRET!]" or " [MYTHIC!]"))
				end
			end
		end
		local hiTxt = (#highs > 0) and (" | " .. table.concat(highs, ", ")) or ""
		local tag = isLimited and ("Limited") or "ธรรมดา"
		return true, string.format("%s x%d สำเร็จ (สูงสุด R%d)%s", tag, cnt, bestR, hiTxt), (#highs > 0)
	end

	local errMsg = (type(res) == "table" and res.msg) and tostring(res.msg) or "สุ่มไม่ได้ (เพชรไม่พอ/คูลดาวน์)"
	return false, bannerName .. ": " .. errMsg, false
end

-- ====================================================================
-- ULTRA-LIGHT COMPACT UI (< 10 KB RAM, ZERO TWEENS)
-- ====================================================================
local Alive = true
local Conns = {}
local function track(c)
	if c then
		table.insert(Conns, c)
	end
	return c
end

local guiParent = (gethui and gethui()) or game:GetService("CoreGui")
local oldGui = guiParent:FindFirstChild("KoYoX_APL_SummonOnly")
if oldGui then
	pcall(function()
		oldGui:Destroy()
	end)
end

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_APL_SummonOnly"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 1000
sg.Parent = guiParent

local C_BG = Color3.fromRGB(16, 13, 24)
local C_HDR = Color3.fromRGB(28, 20, 44)
local C_CARD = Color3.fromRGB(24, 19, 36)
local C_STROKE = Color3.fromRGB(122, 82, 210)
local C_LIM = Color3.fromRGB(132, 62, 214)
local C_STD = Color3.fromRGB(48, 118, 178)
local C_TEXT = Color3.fromRGB(242, 238, 255)
local C_MUTED = Color3.fromRGB(165, 158, 190)
local C_GOLD = Color3.fromRGB(250, 204, 21)
local C_CYAN = Color3.fromRGB(96, 218, 255)
local C_GREEN = Color3.fromRGB(80, 224, 136)
local C_RED = Color3.fromRGB(255, 118, 138)

local FULL_W, FULL_H, MIN_H = 310, 212, 30

local function mkCorner(p, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = p
end
local function mkStroke(p, col, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = col or C_STROKE
	s.Thickness = th or 1
	s.Transparency = tr or 0.35
	s.Parent = p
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

local root = Instance.new("Frame")
root.Name = "SummonBox"
root.Size = UDim2.fromOffset(FULL_W, FULL_H)
root.Position = UDim2.fromOffset(posX, posY)
root.BackgroundColor3 = C_BG
root.BackgroundTransparency = 0.04
root.BorderSizePixel = 0
root.Active = true
root.Parent = sg
mkCorner(root, 8)
mkStroke(root, C_STROKE, 1.2, 0.3)

-- Header
local hdr = Instance.new("Frame")
hdr.Size = UDim2.new(1, 0, 0, MIN_H)
hdr.BackgroundColor3 = C_HDR
hdr.BorderSizePixel = 0
hdr.Active = true
hdr.Parent = root
mkCorner(hdr, 8)
mkStroke(hdr, C_STROKE, 1, 0.45)

local titleLbl = mkLbl(hdr, "KOYOX SUMMON (NO CUTSCENE)", 11, Color3.fromRGB(224, 194, 255), Enum.TextXAlignment.Left, true)
titleLbl.Size = UDim2.new(1, -64, 1, 0)
titleLbl.Position = UDim2.fromOffset(10, 0)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.fromOffset(22, 20)
minBtn.Position = UDim2.new(1, -50, 0, 5)
minBtn.BackgroundColor3 = Color3.fromRGB(46, 34, 72)
minBtn.BorderSizePixel = 0
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 13
minBtn.TextColor3 = C_TEXT
minBtn.Text = "-"
minBtn.AutoButtonColor = false
minBtn.Parent = hdr
mkCorner(minBtn, 5)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(22, 20)
closeBtn.Position = UDim2.new(1, -25, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(88, 28, 50)
closeBtn.BorderSizePixel = 0
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 11
closeBtn.TextColor3 = Color3.fromRGB(255, 168, 192)
closeBtn.Text = "X"
closeBtn.AutoButtonColor = false
closeBtn.Parent = hdr
mkCorner(closeBtn, 5)

-- Body
local body = Instance.new("Frame")
body.Size = UDim2.new(1, -12, 1, -(MIN_H + 8))
body.Position = UDim2.fromOffset(6, MIN_H + 4)
body.BackgroundTransparency = 1
body.Parent = root

-- Gems & Pity top bar
local infoBar = Instance.new("Frame")
infoBar.Size = UDim2.new(1, 0, 0, 22)
infoBar.BackgroundColor3 = C_CARD
infoBar.BorderSizePixel = 0
infoBar.Parent = body
mkCorner(infoBar, 5)

local gemsLbl = mkLbl(infoBar, "GEMS: --", 11, C_CYAN, Enum.TextXAlignment.Left, true)
gemsLbl.Size = UDim2.new(0.5, -6, 1, 0)
gemsLbl.Position = UDim2.fromOffset(8, 0)

local pityLbl = mkLbl(infoBar, "PITY: --/5000", 11, C_GOLD, Enum.TextXAlignment.Right, true)
pityLbl.Size = UDim2.new(0.5, -6, 1, 0)
pityLbl.Position = UDim2.new(0.5, -2, 0, 0)

-- Column headers (Left = Limited, Right = Standard)
local _, initLimName = getLiveLimitedBanner()
local limHdr = mkLbl(body, "LIMITED: " .. string.upper(initLimName), 10, Color3.fromRGB(220, 175, 255), Enum.TextXAlignment.Center, true)
limHdr.Size = UDim2.new(0.5, -3, 0, 16)
limHdr.Position = UDim2.fromOffset(0, 26)

local stdHdr = mkLbl(body, "ตู้ธรรมดา (NORMAL)", 10, Color3.fromRGB(150, 215, 255), Enum.TextXAlignment.Center, true)
stdHdr.Size = UDim2.new(0.5, -3, 0, 16)
stdHdr.Position = UDim2.new(0.5, 3, 0, 26)

-- Status line at bottom
local statusLbl = mkLbl(body, "พร้อมสุ่ม (0% คัตซีน) | รวม: 0 ครั้ง", 10, C_MUTED, Enum.TextXAlignment.Left, false)
statusLbl.Size = UDim2.new(1, -4, 0, 26)
statusLbl.Position = UDim2.new(0, 2, 1, -26)
statusLbl.TextWrapped = true

local function makeRollBtn(txt, isLimited, cnt, col, xScale, xOff, yOff)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.5, -3, 0, 28)
	b.Position = UDim2.new(xScale, xOff, 0, yOff)
	b.BackgroundColor3 = col
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = txt
	b.AutoButtonColor = true
	b.Parent = body
	mkCorner(b, 6)
	mkStroke(b, Color3.new(1, 1, 1), 1, 0.82)
	track(b.MouseButton1Click:Connect(function()
		task.spawn(function()
			statusLbl.TextColor3 = C_GOLD
			statusLbl.Text = "กำลังสุ่ม " .. txt .. "..."
			local ok, msg, isHigh = doRoll(cnt, isLimited)
			if ok then
				statusLbl.TextColor3 = isHigh and C_GOLD or C_GREEN
			else
				statusLbl.TextColor3 = C_RED
			end
			statusLbl.Text = tostring(msg) .. " | รวม: " .. tostring(totalPulls)
		end)
	end))
end

-- Left: Limited x1, x10, x50 | Right: Normal x1, x10, x50
makeRollBtn("Limited x1", true, 1, C_LIM, 0, 0, 45)
makeRollBtn("ธรรมดา x1", false, 1, C_STD, 0.5, 3, 45)

makeRollBtn("Limited x10", true, 10, C_LIM, 0, 0, 78)
makeRollBtn("ธรรมดา x10", false, 10, C_STD, 0.5, 3, 78)

makeRollBtn("Limited x50", true, 50, C_LIM, 0, 0, 111)
makeRollBtn("ธรรมดา x50", false, 50, C_STD, 0.5, 3, 111)

-- Minimize & Dragging
local collapsed = false
local function setCollapsed(st)
	collapsed = st == true
	body.Visible = not collapsed
	root.Size = UDim2.fromOffset(FULL_W, collapsed and MIN_H or FULL_H)
	minBtn.Text = collapsed and "+" or "-"
end
track(minBtn.MouseButton1Click:Connect(function()
	setCollapsed(not collapsed)
end))
track(UserInputService.InputBegan:Connect(function(inp, gp)
	if not gp and inp.KeyCode == Enum.KeyCode.RightShift then
		setCollapsed(not collapsed)
	end
end))

local drag, dStart, rPos = false, nil, nil
track(hdr.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		drag = true
		dStart = inp.Position
		rPos = root.Position
	end
end))
track(UserInputService.InputChanged:Connect(function(inp)
	if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
		local delta = inp.Position - dStart
		root.Position = UDim2.new(rPos.X.Scale, rPos.X.Offset + delta.X, rPos.Y.Scale, rPos.Y.Offset + delta.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(inp)
	if drag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
		drag = false
		savePos(root.Position.X.Offset, root.Position.Y.Offset)
	end
end))

local function shutdown()
	Alive = false
	for _, c in ipairs(Conns) do
		pcall(function()
			c:Disconnect()
		end)
	end
	table.clear(Conns)
	if sg and sg.Parent then
		pcall(function()
			sg:Destroy()
		end)
	end
	if env and env.__KOYOX_SUMMON_SHUTDOWN == shutdown then
		env.__KOYOX_SUMMON_SHUTDOWN = nil
	end
end
if env then
	env.__KOYOX_SUMMON_SHUTDOWN = shutdown
end
track(closeBtn.MouseButton1Click:Connect(shutdown))

-- Lightweight 1.5s Gems & Pity updater (pauses when minimized!)
task.spawn(function()
	while Alive do
		if not collapsed then
			local d = readData()
			if d then
				gemsLbl.Text = "GEMS: " .. fmtNum(d.gems)
				pityLbl.Text = "PITY: " .. tostring(getPity(d)) .. "/5000"
				local _, lName = getLiveLimitedBanner()
				limHdr.Text = "LIMITED: " .. string.upper(lName)
			end
		end
		task.wait(1.5)
	end
end)
