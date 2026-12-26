-- ==============================================================
-- 🌴 KRAKENHUB | คนใต้เนทีฟ - ชาวใต้แท้
-- PlaceId: 129481103505596 | GameId: 10775400864
-- UI Framework: VantixUI v6 (แบบเดียวกับ River Hunter)
--
-- Features:
-- • 🎣 Auto Fish: โยนเบ็ดลงหลุมแพตัวเอง → ตวัดเบ็ด (สุ่มเวลาแบบคน) → Perfect Reel (ReelSim solver)
-- • 🌳 Auto Tap: รับงานกรีดยางที่โต๊ะ → เดินไปทีละต้น → กรีด (เว้นจังหวะสุ่ม)
-- • 🍈 Auto Durian: สอยทุเรียนเฉพาะตอนคนสวน/หมาอยู่ไกล → ใกล้เข้ามาก็ยกเลิกแล้วหนีออกนอกรั้ว
-- • 💰 Auto Sell: ใส่ปลาลงถัง → ถังเต็มเดินไปขายพ่อค้าปลาที่ใกล้สุด → เดินกลับหลุม
--
-- ⚠️ ANTI-CHEAT RULES (ClientIntegrity + Shield + GrindWatch) — ห้ามฝ่าฝืน:
--    1. ห้าม hookmetamethod / hookfunction ใดๆ (เกมตรวจ __namecall/__index และฟังก์ชันที่ไม่ใช่ [C])
--    2. ห้ามใส่ GUI ใน PlayerGui (เกมสแกนชื่อ + คำว่า auto/teleport/esp ฯลฯ) → UI อยู่ใน gethui()/CoreGui เท่านั้น
--    3. ห้ามเขียน _G / shared ของเกม → ใช้ local + getgenv() เท่านั้น
--    4. ห้ามแก้ WalkSpeed/JumpPower/Gravity (เกมส่งค่าให้เซิร์ฟเวอร์)
--    5. ห้ามวาร์ป: เดินด้วย Humanoid:Move ตาม Pathfinding เท่านั้น (Shield Warp + Arrive check ร้านขาย)
--    6. เวลาตวัดเบ็ดต้องสุ่ม (GrindWatch REACT_BOT 0.12) และจำกัดจำนวนปลา/ชม. (RATE_LINE 450)
-- ==============================================================

-- ==============================================================
-- 🛡️ กันดักสคริป (Anti-Sniffer): ตรวจอย่างเดียว ห้ามใช้ hookfunction (กฎข้อ 1)
-- เจอฟังก์ชันโหลด/รันโค้ดถูก hook หรือถูกสวมด้วย Lua → ไม่รันต่อ
-- executor ที่ไม่มี iscclosure / isfunctionhooked จะข้ามการตรวจนั้นไป
-- ==============================================================
if (function()
	local isC = type(iscclosure) == "function" and iscclosure or nil
	local isHooked = type(isfunctionhooked) == "function" and isfunctionhooked or nil
	-- iscclosure ที่ตอบว่า Lua closure เป็น C = ถูกปลอม
	if isC then
		local ok, res = pcall(isC, function() end)
		if ok and res == true then return true end
	end
	local function bad(fn, mustBeC)
		if type(fn) ~= "function" then return false end
		if isHooked then
			local ok, res = pcall(isHooked, fn)
			if ok and res == true then return true end
		end
		if mustBeC and isC then
			local ok, res = pcall(isC, fn)
			if ok and res == false then return true end
		end
		return false
	end
	-- ฟังก์ชันพื้นฐาน + loadstring ต้องเป็น C เสมอ
	if bad(pcall, true) or bad(rawget, true) or bad(rawset, true) or bad(type, true)
		or bad(tostring, true) or bad(loadstring, true) then
		return true
	end
	-- ตัวยิง HTTP: บาง executor เขียนเป็น Lua → ตรวจแค่ว่าถูก hook ไหม
	local okGet, httpGet = pcall(function() return game.HttpGet end)
	return bad(okGet and httpGet, false) or bad(request, false) or bad(http_request, false)
		or bad(type(http) == "table" and http.request, false)
		or bad(type(syn) == "table" and syn.request, false)
end)() then
	warn("[KrakenHub] ตรวจพบเครื่องมือดักสคริป — หยุดการทำงาน")
	return
end

local function SafeGetService(name)
	local ok, s = pcall(function() return game:GetService(name) end)
	return ok and s or nil
end

local Players = SafeGetService("Players")
local RunService = SafeGetService("RunService")
local ReplicatedStorage = SafeGetService("ReplicatedStorage")
local PathfindingService = SafeGetService("PathfindingService")
local CollectionService = SafeGetService("CollectionService")
local HttpService = SafeGetService("HttpService")
local VirtualUser = SafeGetService("VirtualUser")
local Workspace = workspace
local LocalPlayer = Players.LocalPlayer

local genv = (typeof(getgenv) == "function" and getgenv()) or {}
local UserInputService = SafeGetService("UserInputService")
-- มือถือ/แท็บเล็ต (iOS, Android — Delta ฯลฯ): จอสัมผัสและไม่มีคีย์บอร์ด
local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ปิดอินสแตนซ์เก่าถ้ารันซ้ำ
if genv.KrakenKhonTai and type(genv.KrakenKhonTai.Unload) == "function" then
	pcall(genv.KrakenKhonTai.Unload)
end

local Hub = {
	Running = true,
	Conns = {},
	Toggles = {
		AutoFish = false, AutoSell = true, ReleaseIllegal = true, AntiAfk = true,
		CageMode = false, AutoFeed = true,
		AutoClaim = true, AutoUpgradeRaft = false, AutoRebirth = false,
		AutoTap = false, AutoDurian = false,
		EspPolice = false, EspPlayers = false, EspFruit = false, EspTraps = false,
		AutoStruggle = true, AutoIsland = false, AutoRefuel = true,
		WalkBoost = true, CarryJump = true, GuardAlert = true, FastMini = true,
		BoatBoost = false, BoatSlowZone = false, BikeBoost = false, BoatInstant = true,
		TurnBoost = true,
		DropCheap = false,
	},
	Settings = {
		Island = "KohTapu",
		RefuelAt = 8,                      -- ลิตร: เหลือน้อยกว่านี้ก่อนออกเรือ → เติมก่อน
		ReactMin = 0.2, ReactMax = 0.7,  -- วินาที หลังปลากินเบ็ดก่อนตวัด
		MaxPerHour = 420,                  -- เพดานปลา/ชม. (เกมแจ้งเตือนที่ 450)
		SellAt = 0,                        -- 0 = ขายเมื่อถังเต็ม
		KeepPrice = 150,                   -- Auto Island: ปลาถูกกว่านี้ (บาท) ปล่อยลงทะเล
		BreakChance = 0,                   -- % โอกาสพักสั้นๆ หลังแต่ละตัว
		PresetVer = 2,                     -- เปลี่ยนเลขนี้ = ทับค่าตกปลาใน config เก่า
		UpgradeReserve = 0,                -- เงินที่เก็บไว้ไม่ใช้อัปแพ
		GuardDist = 70,                    -- คนสวนต้องอยู่ห่างผลเกินนี้ถึงจะเริ่มสอย
		EspRange = 600,
		WarpMode = "foot",                 -- "foot" = ตัวเปล่า, "vehicle" = ยานพาหนะ
		TurnPercent = 160,                 -- ความไวเลี้ยวเรือ/มอไซค์ (100 = ค่าเดิมของเกม)
		BikeMaxSpeed = 80,                 -- มอไซค์ปกติ 42, รถแจกแรงสุด 80
		BoostSpeed = 10,                 -- studs/s ที่ดันเพิ่มจากเดินปกติ (16) → รวม ~26 (Shield ยอม ~2×WalkSpeed + 60 สะสม)
	},
	Stats = { Caught = 0, Sold = 0, Earned = 0, Lost = 0, StartAt = os.clock() },
	CatchTimes = {},
	Status = "พร้อม (Idle)",
}
genv.KrakenKhonTai = Hub

local CONFIG_FILE = "KrakenHub_KhonTai.json"

local function AddConn(c) table.insert(Hub.Conns, c) return c end

local function ResolveExecutorName()
	local ok, name = pcall(function()
		if typeof(identifyexecutor) == "function" then return (identifyexecutor()) end
		if typeof(getexecutorname) == "function" then return getexecutorname() end
	end)
	return (ok and name) or "Unknown"
end

local function SaveConfig()
	-- ตอน Unload, Window:Destroy() ยิง callback ปิดทุก toggle → ห้ามเซฟทับ config
	if not Hub.Running or Hub.UiReady ~= true then return end
	if typeof(writefile) ~= "function" then return end
	pcall(function()
		writefile(CONFIG_FILE, HttpService:JSONEncode({ Toggles = Hub.Toggles, Settings = Hub.Settings }))
	end)
end

local function LoadConfig()
	if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then return end
	pcall(function()
		if not isfile(CONFIG_FILE) then return end
		local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
		for k, v in pairs(data.Toggles or {}) do if Hub.Toggles[k] ~= nil then Hub.Toggles[k] = v end end
		local saved = data.Settings or {}
		if saved.PresetVer ~= Hub.Settings.PresetVer then
			saved.ReactMin, saved.ReactMax, saved.MaxPerHour, saved.BreakChance, saved.PresetVer = nil, nil, nil, nil, nil
		end
		for k, v in pairs(saved) do if Hub.Settings[k] ~= nil then Hub.Settings[k] = v end end
	end)
	-- config เก่าอาจเซฟค่าเกินเพดานไว้ → บีบลงตามเพดานใหม่
	Hub.Settings.TurnPercent = math.clamp(tonumber(Hub.Settings.TurnPercent) or 160, 100, 250)
	Hub.Settings.BikeMaxSpeed = math.clamp(tonumber(Hub.Settings.BikeMaxSpeed) or 80, 42, 80)
	Hub.Toggles.AutoFish = false -- ไม่เปิดออโต้เองตอนโหลด
	Hub.Toggles.AutoTap = false
	Hub.Toggles.AutoDurian = false
	Hub.Toggles.AutoIsland = false
end
LoadConfig()

-- ==============================================================
-- 🎮 GAME REFS
-- ==============================================================
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local ReelSim, RaftMarkers, ShopsCfg, FishCfg, CastRules
pcall(function() ReelSim = require(Shared:WaitForChild("ReelSim")) end)
pcall(function() RaftMarkers = require(Shared:WaitForChild("RaftMarkers")) end)
pcall(function() ShopsCfg = require(Shared:WaitForChild("Config"):WaitForChild("Shops")) end)
pcall(function() FishCfg = require(Shared:WaitForChild("Config"):WaitForChild("Fish")) end)
pcall(function() CastRules = require(Shared:WaitForChild("CastRules")) end)
local SHOP_TAG = (ShopsCfg and ShopsCfg.PROMPT_TAG) or "NS_ShopPrompt"
local SHOP_ATTR = (ShopsCfg and ShopsCfg.PROMPT_ATTRIBUTE) or "Shop"

local function R(name) return Remotes and Remotes:FindFirstChild(name) end

local function setStatus(s) Hub.Status = s end

local lastSellCall = 0
local function Invoke(name, ...)
	local rf = R(name)
	if not rf then return nil end
	local ok, res = pcall(rf.InvokeServer, rf, ...)
	if not ok then return nil end
	return res
end

local function Char()
	local c = LocalPlayer.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hum.Health > 0 then return c, hum, hrp end
	return nil
end

local function flat(v) return Vector3.new(v.X, 0, v.Z) end

-- กำลังโดนจับ/ดิ้นอยู่ → ห้ามสั่งเดิน (Humanoid:Move จะข้ามการล็อกปุ่มของเกม)
local function BeingArrested()
	local state = LocalPlayer:GetAttribute("ArrestState")
	return (state ~= nil and state ~= "") or LocalPlayer:GetAttribute("CuffTugRole") ~= nil
end

local function sleep(a, b)
	local t = b and (a + math.random() * (b - a)) or a
	local t0 = os.clock()
	while os.clock() - t0 < t do
		if not Hub.Running then return false end
		task.wait(0.05)
	end
	return true
end

-- ==============================================================
-- 🚶 WALKER (Humanoid:Move หลัง ControlModule เพื่อไม่ให้ DeckRide ล็อกตัว)
-- ==============================================================
local walkBind = nil
local function StopWalk()
	if walkBind then pcall(RunService.UnbindFromRenderStep, RunService, walkBind) walkBind = nil end
	local _, hum = Char()
	if hum then pcall(hum.Move, hum, Vector3.zero, false) end
end

-- jumps[i] = true คือจุดที่ Pathfinding บอกให้กระโดด
local function WalkPoints(points, keepGoing, jumps)
	local _, hum, hrp = Char()
	if not hum then return false end
	StopWalk()
	local idx = 1
	-- ต้องสั่ง Jump/Move ในรอบ render หลัง ControlModule เท่านั้น (สั่งจากลูปอื่นจะถูกเขียนทับ)
	local jumpUntil, sideUntil, side = 0, 0, 1
	walkBind = "NSW_" .. HttpService:GenerateGUID(false):sub(1, 8)
	RunService:BindToRenderStep(walkBind, Enum.RenderPriority.Character.Value + 1, function(dt)
		local _, h, r = Char()
		local goal = points[idx]
		if not (h and goal) or BeingArrested() then return end
		local d = flat(goal - r.Position)
		if d.Magnitude < 1.6 then idx += 1 return end
		local dir = d.Unit
		if jumps and jumps[idx] and d.Magnitude < 4 then h.Jump = true end
		local now = os.clock()
		if now < sideUntil then dir = (dir * 0.2 + Vector3.new(-dir.Z, 0, dir.X) * side).Unit end
		if now < jumpUntil then h.Jump = true end
		h:Move(dir, false)
		-- 🚀 เดินเร็ว: ดัน CFrame เพิ่มทีละนิดตอนยืนบนพื้น (ไม่แตะ WalkSpeed ที่ ClientIntegrity ส่งรายงาน)
		-- Shield บังคับแค่ Warp (~2×WalkSpeed + slack 60) → ทดสอบแล้ว 60/s ผ่าน 2 วิ, 120/s โดนดึงกลับ
		if Hub.Toggles.WalkBoost and not h.SeatPart and h.FloorMaterial ~= Enum.Material.Air
			and h.FloorMaterial ~= Enum.Material.Water and now >= sideUntil then
			local push = math.min((Hub.Settings.BoostSpeed or 10) * math.min(dt or 0, 0.05), math.max(d.Magnitude - 1.6, 0))
			if push > 0 then r.CFrame = r.CFrame + dir * push end
		end
	end)
	local lastP, lastT, legT, stuck = hrp.Position, os.clock(), os.clock(), 0
	while points[idx] and os.clock() - legT < 6 do
		if BeingArrested() or (keepGoing and not keepGoing()) then break end
		local cur = idx
		task.wait(0.1)
		local _, h, r = Char()
		if not h then break end
		if idx ~= cur then legT = os.clock() stuck = 0 end
		if os.clock() - lastT > 0.5 then
			if flat(r.Position - lastP).Magnitude < 0.8 then
				stuck += 1
				if h.SeatPart then h.Sit = false end
				jumpUntil = os.clock() + 0.25
				if stuck >= 2 then -- กระโดดแล้วยังไม่หลุด → เบี่ยงข้างสลับซ้าย/ขวา
					side = -side
					sideUntil = os.clock() + 0.45
				end
				if stuck >= 6 then break end -- ให้ PathTo คำนวณเส้นทางใหม่
			else
				stuck = 0
			end
			lastP, lastT = r.Position, os.clock()
		end
	end
	local done = points[idx] == nil
	StopWalk()
	return done
end

-- 🚀 เดินเร็วตอนผู้เล่นกดเดินเอง (ตอนออโต้เดิน walkBind ด้านบนดันให้อยู่แล้ว)
local boostParams = RaycastParams.new()
boostParams.FilterType = Enum.RaycastFilterType.Exclude
boostParams.RespectCanCollide = true
local boostChar = nil
AddConn(RunService.Heartbeat:Connect(function(dt)
	if not Hub.Toggles.WalkBoost or walkBind or BeingArrested() then return end
	local c, h, r = Char()
	-- WalkSpeed 0 = เกมล็อกตัวอยู่ ห้ามดัน
	if not h or h.WalkSpeed <= 0 or h.SeatPart or h.FloorMaterial == Enum.Material.Air or h.FloorMaterial == Enum.Material.Water then return end
	local dir = flat(h.MoveDirection)
	if dir.Magnitude < 0.1 then return end
	dir = dir.Unit
	local push = (Hub.Settings.BoostSpeed or 10) * math.min(dt, 0.05)
	-- กันดันทะลุกำแพง/รั้ว
	if c ~= boostChar then
		boostChar = c
		boostParams.FilterDescendantsInstances = { c }
	end
	if Workspace:Raycast(r.Position, dir * (push + 1.5), boostParams) then return end
	r.CFrame = r.CFrame + dir * push
end))

-- 🦘 กระโดดตอนถือของ: เกมตั้ง JumpHeight = 0 (Move_NoJump_Carry) และส่งค่านี้ให้เซิร์ฟเวอร์
-- จึงไม่แก้ค่า Humanoid แต่ใส่แรงกระโดดที่ HumanoidRootPart เอง
local nextCarryJump = 0
AddConn(UserInputService.JumpRequest:Connect(function()
	if not Hub.Toggles.CarryJump or os.clock() < nextCarryJump or BeingArrested() then return end
	if LocalPlayer:GetAttribute("Move_NoJump_Carry") ~= true then return end
	for name, v in pairs(LocalPlayer:GetAttributes()) do
		if v and name:sub(1, 10) == "Move_Lock_" then return end -- กำลังยก/โดนล็อก
	end
	local _, h, r = Char()
	if not h or h.SeatPart or h.FloorMaterial == Enum.Material.Air then return end
	nextCarryJump = os.clock() + 0.8
	local v = r.AssemblyLinearVelocity
	h:ChangeState(Enum.HumanoidStateType.Jumping)
	r.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * Workspace.Gravity * 6), v.Z)
end))

local function PathTo(goal, keepGoing)
	local _, hum, hrp = Char()
	if not hum then return false end
	if flat(goal - hrp.Position).Magnitude < 2 then return true end
	for attempt = 1, 3 do
		local path = PathfindingService:CreatePath({ AgentRadius = attempt == 1 and 2 or 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 3, Costs = { Water = 100 } })
		local ok = pcall(function() path:ComputeAsync(hrp.Position, goal) end)
		local pts, jumps = {}, {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, w in ipairs(path:GetWaypoints()) do
				pts[#pts + 1] = w.Position
				jumps[#pts] = w.Action == Enum.PathWaypointAction.Jump
			end
		else
			pts = { goal }
		end
		WalkPoints(pts, keepGoing, jumps)
		_, hum, hrp = Char()
		if not hum then return false end
		if flat(goal - hrp.Position).Magnitude < 3 then return true end
		if BeingArrested() or (keepGoing and not keepGoing()) then return false end
	end
	return false
end

-- ==============================================================
-- 📍 LOCATIONS
-- ==============================================================
-- เกมไม่ได้ตั้งชื่อพล็อตตาม PlotIndex (PlotIndex 5 = Plot_03) → ต้องหาจาก OwnerUserId
local function PlotByOwner()
	local plots = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Plots")
	if not plots then return nil end
	for _, p in ipairs(plots:GetChildren()) do
		local d = p:FindFirstChild("Decor")
		if d and d:GetAttribute("OwnerUserId") == LocalPlayer.UserId then return p end
	end
	return nil
end

local function PlotFallback()
	local plots = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Plots")
	local idx = tonumber(LocalPlayer:GetAttribute("PlotIndex"))
	if not (plots and idx) then return nil end
	for _, name in ipairs({ string.format("Plot_%02d", idx), "Plot_" .. tostring(idx) }) do
		local p = plots:FindFirstChild(name)
		if p then
			local d = p:FindFirstChild("Decor")
			local owner = d and d:GetAttribute("OwnerUserId")
			if owner == nil or owner == LocalPlayer.UserId then return p end
		end
	end
	return nil
end

local function HoleOfPlot(plot)
	if not (plot and RaftMarkers) then return nil end
	local anchor = plot:FindFirstChild("Anchor")
	if not anchor then return nil end
	local raft = plot:FindFirstChild("Raft")
	for _, target in ipairs({ raft, plot }) do
		if target then
			local ok, list = pcall(RaftMarkers.list, target, RaftMarkers.HOLE)
			if ok and list and #list > 0 then
				local w = anchor.CFrame * list[1]
				return typeof(w) == "CFrame" and w.Position or w
			end
		end
	end
	return nil
end

local cachedHole
local function MyHole()
	local hole = HoleOfPlot(PlotByOwner() or PlotFallback())
	if hole then
		cachedHole = hole
		return hole
	end
	return cachedHole
end

-- ตลาดปลา: ใช้ NS_FishMarket tag / Map.Village.FishMarket / พิกัดจาก Config.ShopLabels
local MARKET_PATHS = { { "Map", "Village", "FishMarket" }, { "Map", "Pier2Head", "FishMarket" } }
local MARKET_FALLBACK = { Vector3.new(-25, 3, -28), Vector3.new(393, 3, -23) }

local function MarketModels()
	local out = {}
	for _, inst in ipairs(CollectionService:GetTagged("NS_FishMarket")) do
		if inst:IsDescendantOf(Workspace) then out[#out + 1] = inst end
	end
	for _, path in ipairs(MARKET_PATHS) do
		local inst = Workspace
		for _, seg in ipairs(path) do inst = inst and inst:FindFirstChild(seg) end
		if inst and inst:IsA("Model") then out[#out + 1] = inst end
	end
	return out
end

local function MarketPoint(m)
	local a = m:FindFirstChild("Anchor")
	if a and a:IsA("BasePart") then return a.Position end
	local ok, piv = pcall(function() return m:GetPivot().Position end)
	return ok and piv or nil
end

local function NearestFishBuyer()
	local _, _, hrp = Char()
	if not hrp then return nil end
	local best, bestD
	for _, m in ipairs(MarketModels()) do
		local p = MarketPoint(m)
		if p then
			local d = flat(p - hrp.Position).Magnitude
			if not bestD or d < bestD then best, bestD = p, d end
		end
	end
	for _, p in ipairs(MARKET_FALLBACK) do
		local d = flat(p - hrp.Position).Magnitude
		if not bestD or d < bestD then best, bestD = p, d end
	end
	return best, bestD
end

-- เดินให้เข้าใกล้จุดหมายในรัศมีที่กำหนด (path ล้ม → เดินตรงเข้าหา)
local function WalkNear(point, radius, keepGoing)
	if not point then return false end
	local _, _, hrp = Char()
	if not hrp then return false end
	if flat(point - hrp.Position).Magnitude <= radius then return true end
	if PathTo(point, keepGoing) then return true end
	_, _, hrp = Char()
	if hrp and flat(point - hrp.Position).Magnitude <= radius then return true end
	WalkPoints({ point }, keepGoing)
	_, _, hrp = Char()
	return hrp ~= nil and flat(point - hrp.Position).Magnitude <= radius + 3
end

-- ==============================================================
-- 🎣 REEL SOLVER (ReelSim deterministic จาก seed — server replay ตรวจ trace)
-- ==============================================================
local function simulate(params, look, band, dwellMin, dwellMax, rng)
	local s = ReelSim.new(params)
	local maxS = ReelSim.maxSteps(params)
	local toggles, hold, lastToggle = {}, false, -100
	local dwell = dwellMin
	while s.steps < maxS do
		local zs = s.zs or params.zoneSize
		local centre = s.zonePos + zs / 2 + s.zoneVel * look
		local fish = s.shown or s.fishPos
		local want = hold
		if fish > centre + band then want = true elseif fish < centre - band then want = false end
		if want ~= hold and s.steps - lastToggle >= dwell and #toggles < ReelSim.MAX_TOGGLES then
			hold = want
			lastToggle = s.steps
			table.insert(toggles, s.steps)
			dwell = rng:NextInteger(dwellMin, dwellMax)
		end
		ReelSim.step(s, hold)
		if s.broken then return false end
		if s.progress >= 1 then return true, toggles, s.steps end
		if s.progress <= 0 then return false end
	end
	return false
end

local function SolveReel(params)
	if not ReelSim then return nil end
	local rng = Random.new()
	local winners = {}
	-- แบ่งคำนวณข้ามเฟรม ไม่ให้มือถือกระตุก (เวลาที่เสียไปถูกหักจากเวลารอมินิเกมอยู่แล้ว)
	local budget, slice = IS_TOUCH and 0.006 or 0.012, os.clock()
	for _, dw in ipairs({ { 5, 11 }, { 4, 8 }, { 3, 6 }, { 2, 4 }, { 1, 1 } }) do
		for _, look in ipairs({ 0.35, 0.25, 0.45, 0.15, 0.6 }) do
			for _, band in ipairs({ 0.03, 0.015, 0.05, 0 }) do
				local won, tg, st = simulate(params, look, band, dw[1], dw[2], rng)
				if won and ReelSim.replay(params, tg, st) then
					winners[#winners + 1] = { toggles = tg, steps = st }
				end
				if os.clock() - slice > budget then
					task.wait()
					slice = os.clock()
				end
			end
		end
		if #winners >= 3 then break end -- ใช้ dwell ที่ดูเป็นคนที่สุดที่ชนะได้
	end
	if #winners == 0 then return nil end
	return winners[rng:NextInteger(1, #winners)]
end

-- ==============================================================
-- 🪣 FISH HANDLING
-- ==============================================================
local function BestRod()
	local c = Char()
	if not c then return nil end
	local best
	local function consider(t)
		if t:IsA("Tool") and t:GetAttribute("RodLevel") then
			if not best or (tonumber(t:GetAttribute("RodLevel")) or 0) > (tonumber(best:GetAttribute("RodLevel")) or 0) then best = t end
		end
	end
	for _, t in ipairs(c:GetChildren()) do consider(t) end
	for _, t in ipairs(LocalPlayer.Backpack:GetChildren()) do consider(t) end
	return best
end

local function EquipRod()
	local c, hum = Char()
	if not c then return nil end
	local rod = BestRod()
	if rod and rod.Parent ~= c then
		pcall(hum.EquipTool, hum, rod)
		sleep(0.5, 0.8)
	end
	return rod
end

local function BucketFull()
	local n = tonumber(LocalPlayer:GetAttribute("BucketCount")) or 0
	local cap = tonumber(LocalPlayer:GetAttribute("BucketCap")) or 6
	local at = (Hub.Settings.SellAt and Hub.Settings.SellAt > 0) and math.min(Hub.Settings.SellAt, cap) or cap
	return n >= at, n, cap
end

local function SellGap()
	local wait = 1.1 - (os.clock() - lastSellCall)
	if wait > 0 then task.wait(wait) end
	lastSellCall = os.clock()
end

-- ปลาในมือที่ใส่ถังได้ → FishBucket "Put"
local function TryStoreHeld()
	local c = Char()
	local held = c and c:FindFirstChild("HeldFish")
	if not held then return true end
	if held:GetAttribute("BucketOk") ~= true then return false end
	if BucketFull() then return false end
	SellGap()
	local res = Invoke("FishBucket", "Put")
	if type(res) == "table" and res.ok then return true end
	if type(res) == "table" and res.key == "TOO_FAST" then
		sleep(1.0, 1.4)
		res = Invoke("FishBucket", "Put")
		if type(res) == "table" and res.ok then return true end
	end
	return false
end

-- ขายปลาทั้งถัง (เซิร์ฟเวอร์เช็คระยะ SELL_RANGE = 40 จากตลาดปลา)
local function SellBucket()
	local _, n = BucketFull()
	if n <= 0 then return true end
	SellGap()
	local res = Invoke("FishBucket", "Sell")
	if type(res) == "table" and res.key == "TOO_FAST" then
		sleep(1.2, 1.6)
		lastSellCall = os.clock()
		res = Invoke("FishBucket", "Sell")
	end
	if type(res) == "table" and res.ok then
		local args = type(res.args) == "table" and res.args or {}
		local amt = tonumber(args.amount) or 0
		local cnt = tonumber(args.count) or n
		Hub.Stats.Sold += cnt
		Hub.Stats.Earned += amt
		setStatus("ขายแล้ว +" .. tostring(amt))
		return true
	end
	setStatus("ขายไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
	return false
end

local function GoSell()
	local keepGoing = function() return Hub.Running and Hub.Toggles.AutoSell end
	local storedHeld = TryStoreHeld()
	for attempt = 1, 4 do
		local point = NearestFishBuyer()
		if not point then setStatus("หาตลาดปลาไม่เจอ") return false end
		local _, _, hrp = Char()
		if not hrp then return false end
		local d = flat(point - hrp.Position).Magnitude
		if d > 32 then
			setStatus("เดินไปตลาดปลา " .. math.floor(d) .. "m")
			WalkNear(point, 20, keepGoing)
		end
		_, _, hrp = Char()
		if not hrp then return false end
		if flat(point - hrp.Position).Magnitude > 36 then
			setStatus("ยังไม่ถึงตลาดปลา (เดินต่อ)")
			sleep(0.5, 0.9)
		else
			sleep(0.3, 0.7)
			if not storedHeld then storedHeld = TryStoreHeld() end
			if SellBucket() then
				if not storedHeld then setStatus("ปลาค้างในมือ (ต้องขายที่ตลาด)") end
				return true
			end
			sleep(1.0, 1.6)
		end
	end
	setStatus("ขายไม่สำเร็จ: ไปตลาดปลาไม่ได้")
	return false
end

-- 🐟 กระชังบนแพ: PlaceHeldFish(cageIndex) → ปลาโตขึ้นก่อนขาย
local function CageWithRoom()
	local st = Invoke("GetState")
	if not (type(st) == "table" and type(st.data) == "table") then -- โดนจำกัดความถี่ → ลองใหม่ครั้งเดียว
		sleep(1.2, 1.6)
		st = Invoke("GetState")
	end
	local cages = type(st) == "table" and type(st.data) == "table" and st.data.cages
	if type(cages) ~= "table" then return nil end
	for i, cg in ipairs(cages) do
		if type(cg) == "table" and (tonumber(cg.used) or 0) < (tonumber(cg.slots) or 0) then return i end
	end
	return nil
end

local function TryCageHeld()
	if not Hub.Toggles.CageMode then return false end
	local idx = CageWithRoom()
	if not idx then return false end
	SellGap()
	local res = Invoke("PlaceHeldFish", idx)
	if type(res) == "table" and res.key == "TOO_FAST" then
		sleep(1.0, 1.4)
		res = Invoke("PlaceHeldFish", idx)
	end
	if type(res) == "table" and res.ok then
		setStatus("ใส่ปลาลงกระชัง #" .. idx)
		return true
	end
	Hub.LastCageFail = type(res) == "table" and tostring(res.key) or "nil"
	setStatus("ใส่กระชังไม่ได้: " .. Hub.LastCageFail)
	return false
end

local function Fishing() return Hub.Toggles.AutoFish or Hub.Toggles.AutoIsland end

-- จุดยืนเท: ขอบกระชังด้านในที่ใกล้กระชังช่องนั้น (แพแต่ละเลเวลชื่อทางเดินต่างกัน)
local function PourSpot(plot, index)
	local floor = plot:FindFirstChild("CageWall_" .. index .. "_Floor", true)
	local best, bestD
	if floor then
		for _, p in ipairs(plot:GetDescendants()) do
			if p:IsA("BasePart") and p.Name:find("^Walk_CageRimIn") then
				local d = flat(p.Position - floor.Position).Magnitude
				if not bestD or d < bestD then best, bestD = p, d end
			end
		end
	end
	best = best or plot:FindFirstChild("Walk_CageNear", true)
	if not best then return nil end
	return best.Position + Vector3.new(0, best.Size.Y / 2 + 3, 0)
end

-- ถังเต็ม → เดินไปข้างกระชังแล้วเท "Pour" (ต้องมี BucketPourTarget = cageN ซึ่งเกมตั้งตอนถือถังใกล้กระชัง)
local function PourToCage()
	local index = CageWithRoom()
	if not index then setStatus("กระชังเต็ม/อ่านกระชังไม่ได้") return false end
	local plot = PlotByOwner() or PlotFallback()
	local goal = plot and PourSpot(plot, index)
	if not goal then setStatus("หาจุดเทกระชังไม่เจอ") return false end
	local c, hum = Char()
	if not c then return false end
	local bucket = c:FindFirstChild("Fish bucket") or LocalPlayer.Backpack:FindFirstChild("Fish bucket")
	if bucket and bucket.Parent ~= c then pcall(hum.EquipTool, hum, bucket) sleep(0.4, 0.7) end
	setStatus("เดินไปเทปลาลงกระชัง...")
	PathTo(goal, function() return Hub.Running and Fishing() end)
	local t0 = os.clock()
	while os.clock() - t0 < 3 do
		local tg = LocalPlayer:GetAttribute("BucketPourTarget")
		if type(tg) == "string" and tg:match("^cage") then break end
		task.wait(0.1)
	end
	local tg = LocalPlayer:GetAttribute("BucketPourTarget")
	if not (type(tg) == "string" and tg:match("^cage")) then setStatus("เทกระชังไม่ได้ (ไม่อยู่ในระยะ)") return false end
	SellGap()
	local res = Invoke("FishBucket", "Pour")
	if type(res) == "table" and res.ok then
		local n = type(res.args) == "table" and res.args.count or "?"
		setStatus("เทปลาลงกระชัง " .. tostring(n) .. " ตัว")
		return true
	end
	setStatus("เทกระชังไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
	return false
end

-- 🌊 คัดปลา (Auto Island): ถูกกว่าเกณฑ์ → ปล่อยลงทะเล
-- ปลาที่เพิ่งจับเซิร์ฟเวอร์เก็บเข้าถังก่อนปล่อยทัน → คัดตอนถังเต็มด้วย TakeOut แล้วค่อยปล่อย
-- ปลาหายาก/กลายพันธุ์ (special) และปลาที่รอให้เลือก (card) เก็บไว้เสมอ
local Cull = { judged = setmetatable({}, { __mode = "k" }), keptIds = {} }

function Cull.on() return Hub.Running and (Cull.manual or (Hub.Toggles.AutoIsland and Hub.Toggles.DropCheap)) end

-- ปล่อยปลาที่ถืออยู่ถ้าราคาต่ำกว่าเกณฑ์
function Cull.held()
	if not Cull.on() then return false end
	local c = Char()
	local held = c and c:FindFirstChild("HeldFish")
	if not held or Cull.judged[held] then return false end
	local data
	for _ = 1, 6 do
		local res = Invoke("ReleaseHeldFish", "Info")
		if type(res) == "table" and res.ok and type(res.data) == "table" then data = res.data break end
		if not (type(res) == "table" and res.key == "TOO_FAST") or held.Parent ~= c then break end
		task.wait(0.25)
	end
	if not data then return false end
	local price = tonumber(data.price)
	if data.special or data.card or not data.id or not price or price >= (Hub.Settings.KeepPrice or 150) then
		Cull.judged[held] = true
		return false
	end
	setStatus(string.format("กำลังปล่อยปลาถูก %s (%d บาท)...", tostring(data.species), price))
	task.wait((tonumber(data.hold) or 3) + 0.3) -- เท่ากับกดปุ่มปล่อยค้างไว้
	for _ = 1, 4 do
		if held.Parent ~= c or not Cull.on() then break end
		local res = Invoke("ReleaseHeldFish", "Release", data.id)
		if type(res) == "table" and res.ok then
			Hub.Stats.Dropped = (Hub.Stats.Dropped or 0) + 1
			setStatus(string.format("ปล่อยปลาถูกลงทะเล %s (%d บาท) • รวม %d", tostring(data.species), price, Hub.Stats.Dropped))
			local t0 = os.clock()
			while held.Parent == c and os.clock() - t0 < 3 do task.wait(0.05) end
			return true
		end
		task.wait(0.5)
	end
	return false
end

-- ถังเต็ม → หยิบตัวถูกออกมาปล่อยทีละตัว คืนจำนวนที่ปล่อย
function Cull.bucket()
	if not Cull.on() then return 0 end
	SellGap()
	local res = Invoke("FishBucket", "List")
	local items = type(res) == "table" and type(res.data) == "table" and res.data.items
	if type(items) ~= "table" then return 0 end
	local dropped = 0
	for _, v in ipairs(items) do
		if not Cull.on() or BeingArrested() then break end
		local price = tonumber(v.price)
		local plain = v.mutation == nil or v.mutation == "" or v.mutation == "Normal"
		if v.id and price and price < (Hub.Settings.KeepPrice or 150) and plain and not v.illegal and not Cull.keptIds[v.id] then
			local c, hum = Char()
			if not c or c:FindFirstChild("HeldFish") then break end
			pcall(hum.UnequipTools, hum)
			SellGap()
			local out = Invoke("FishBucket", "TakeOut", v.id)
			if not (type(out) == "table" and out.ok) then break end
			local t0 = os.clock()
			while not c:FindFirstChild("HeldFish") and os.clock() - t0 < 2 do task.wait(0.05) end
			task.wait(1.1)
			if Cull.held() then
				dropped += 1
			else
				Cull.keptIds[v.id] = true -- ปล่อยไม่ได้/ตัวหายาก → เก็บคืนถัง ไม่ลองซ้ำ
				if c:FindFirstChild("HeldFish") then
					SellGap()
					Invoke("FishBucket", "Put")
					task.wait(1)
				end
			end
		end
	end
	return dropped
end

-- ปุ่ม "คัดทิ้งตอนนี้": ปล่อยตัวถูกในมือ + ในถัง (ต้องอยู่ใกล้น้ำและไม่ได้นั่ง)
function Cull.now()
	Cull.request, Cull.manual = false, true
	table.clear(Cull.keptIds)
	table.clear(Cull.judged)
	local ok, n = pcall(function()
		local count = Cull.held() and 1 or 0
		return count + Cull.bucket()
	end)
	Cull.manual = false
	setStatus(ok and ("คัดทิ้งเสร็จ " .. n .. " ตัว") or ("คัดทิ้งไม่สำเร็จ: " .. tostring(n):sub(1, 60)))
end

-- ปลาที่จับได้จะมาถือในมือ → ใส่กระชัง (ถ้าเปิด) หรือใส่ถัง
local function StoreHeldFish()
	local t0 = os.clock()
	while Hub.Running and os.clock() - t0 < 4 do
		local c = Char()
		local held = c and c:FindFirstChild("HeldFish")
		if held then
			local w0 = os.clock() -- รอเซิร์ฟเวอร์ใส่ถังเอง แต่ไปต่อทันทีที่ปลาหายจากมือ
			while held.Parent == c and os.clock() - w0 < 1.6 do task.wait(0.05) end
			c = Char()
			held = c and c:FindFirstChild("HeldFish")
			if not held then return true end -- เซิร์ฟเวอร์ใส่ถังให้เอง (FishBucket.AUTO)
			if held:GetAttribute("BucketOk") ~= true and TryCageHeld() then return true end -- ปลาใหญ่ใส่ถังไม่ได้ → ลองกระชัง
			if held:GetAttribute("BucketOk") == true and not BucketFull() then
				sleep(0.4, 0.9)
				SellGap()
				local res = Invoke("FishBucket", "Put")
				if type(res) == "table" and res.ok then return true end
				if type(res) == "table" and res.key == "TOO_FAST" then
					sleep(1.0, 1.4)
					res = Invoke("FishBucket", "Put")
					if type(res) == "table" and res.ok then return true end
				end
			end
			return false
		end
		task.wait(0.1)
	end
	return true
end

-- ==============================================================
-- 🎣 AUTO FISH LOOP
-- ==============================================================
local function FishIsIllegal(fish)
	if type(fish) ~= "table" then return false end
	if fish.illegal == true or fish.isIllegal == true then return true end
	local sp = fish.species and FishCfg and FishCfg.Species and FishCfg.Species[fish.species]
	if sp and sp.illegal == true then return true end
	return false
end

local biteData = {}
AddConn(R("FishingEvent").OnClientEvent:Connect(function(kind, data)
	data = data or {}
	if kind == "Bite" and data.castId then
		biteData[data.castId] = biteData[data.castId] or { at = os.clock(), window = data.window }
	elseif kind == "Lost" and data.castId then
		biteData[data.castId] = { lost = true }
	elseif kind == "Caught" and data.fish and Fishing() then
		local fish = data.fish
		Hub.LastFish = fish
		if FishIsIllegal(fish) then
			local choice = Hub.Toggles.ReleaseIllegal and "Release" or "Keep"
			task.delay(0.5 + math.random() * 0.8, function()
				Invoke("IllegalChoice", fish.id, choice)
			end)
		end
	end
end))

local function rateOk()
	local now = os.clock()
	local keep = {}
	for _, t in ipairs(Hub.CatchTimes) do if now - t < 3600 then keep[#keep + 1] = t end end
	Hub.CatchTimes = keep
	return #keep < (Hub.Settings.MaxPerHour or 300)
end

local function GoToHole()
	local hole = MyHole()
	local _, _, hrp = Char()
	if not (hole and hrp) then return nil end
	if flat(hole - hrp.Position).Magnitude > 3 then
		setStatus("เดินไปหลุมตกปลา...")
		WalkNear(hole + Vector3.new(0, 3, 0), 3.5, function() return Hub.Running and Fishing() end)
	end
	return hole
end

-- อยู่นอกโซนใกล้ฝั่ง (นั่งเรือออกไปเอง) → ตกตรงจุดนั้น ห้ามเดิน ไม่งั้นตกน้ำ
local function AtSea()
	local zone = LocalPlayer:GetAttribute("SeaZone")
	return type(zone) == "string" and zone ~= "" and zone ~= "RaftHole"
end

local function FishOnce()
	local c, hum, hrp = Char()
	if not c then return sleep(1) end
	local atSea = AtSea()
	-- โหมดเกาะ: ถังเต็ม/ปลาใหญ่ ให้ Island.once จัดการ (เทลงลัง / ผูกข้างเรือ / กลับ)
	if Hub.Toggles.AutoIsland and atSea and c:FindFirstChild("HeldFish") and not StoreHeldFish() then return end
	if c:FindFirstChild("HeldFish") then
		if not StoreHeldFish() then
			if atSea then setStatus("ถัง/กระชังรับปลาตัวนี้ไม่ได้ — ขับเรือกลับไปขาย") return sleep(3) end
			if Hub.Toggles.AutoSell then GoSell() else setStatus("มือถือปลาอยู่ (ถังเต็ม/ปลาใหญ่) — เปิด Auto Sell") return sleep(3) end
		end
	end
	if BucketFull() then
		if atSea then setStatus("ถังเต็ม — ขับเรือกลับไปขาย") return sleep(3) end
		local poured = Hub.Toggles.CageMode and PourToCage()
		if not poured and Hub.Toggles.AutoSell then GoSell() end
		if not Fishing() then return end
	end
	if not rateOk() then setStatus("พักตามเพดานปลา/ชม.") return sleep(20) end

	local hole = nil
	if not atSea then hole = GoToHole() end
	if not Fishing() then return end
	local rod = EquipRod()
	if not rod then setStatus("ไม่มีเบ็ดในกระเป๋า") return sleep(3) end
	c, hum, hrp = Char()
	if not c then return end

	-- โยนเบ็ด (ชาร์จแรงเหมือนกดค้าง)
	setStatus("โยนเบ็ด...")
	local power = 0.55 + math.random() * 0.25
	pcall(function() R("FishCharge"):FireServer(true) end)
	if not sleep(power * 1.2) then return end
	local dir
	if hole and flat(hole - hrp.Position).Magnitude > 0.3 then
		dir = flat(hole - hrp.Position).Unit
	else
		local look = Workspace.CurrentCamera.CFrame.LookVector
		dir = flat(look).Magnitude > 0.01 and flat(look).Unit or flat(hrp.CFrame.LookVector).Unit
		-- โหมดเกาะ: ไม่พึ่งกล้อง → โยนออกข้างเรือ ถ้าไม่ลงน้ำค่อยหมุนทิศ
		local fleet = Hub.Toggles.AutoIsland and Workspace:FindFirstChild("Vehicles")
		local boat = fleet and fleet:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		if boat then
			local side = flat(boat:GetPivot().RightVector)
			local turns = { 0, 180, 45, 135, -45, -135, 90, -90 }
			local a = turns[(Hub.CastAngle or 0) % #turns + 1]
			if side.Magnitude > 0.01 then dir = CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(side.Unit) end
		end
	end
	local cd = 1.05 - (os.clock() - (Hub.LastResultAt or 0)) -- CAST_COOLDOWN 1s ของเซิร์ฟเวอร์
	if cd > 0 then task.wait(cd) end
	local cast = Invoke("CastLine", power, dir)
	if not (type(cast) == "table" and cast.ok and cast.args) then
		local key = type(cast) == "table" and cast.key or "?"
		setStatus("โยนไม่ได้: " .. tostring(key))
		if key == "CAST_NO_WATER" then Hub.CastAngle = (Hub.CastAngle or 0) + 1 end
		return sleep(2.5, 4)
	end
	local castId = cast.args.castId

	-- รอปลากิน
	setStatus("รอปลากินเบ็ด...")
	local t0 = os.clock()
	while Fishing() and Hub.Running and not biteData[castId] and os.clock() - t0 < 45 do task.wait(0.05) end
	local bite = biteData[castId]
	if not bite or bite.lost or not Fishing() then
		Invoke("CancelCast")
		biteData[castId] = nil
		Hub.LastResultAt = os.clock()
		return
	end

	-- ตวัดเบ็ด: เวลาตอบสนองสุ่มแบบคน (ไม่ให้ GrindWatch จับว่านิ่งเกิน)
	local win = tonumber(bite.window) or 1.3
	local react = Hub.Settings.ReactMin + math.random() * (Hub.Settings.ReactMax - Hub.Settings.ReactMin)
	if math.random() < 0.12 then react += math.random() * 0.5 end
	react = math.min(react, math.max(0.25, win - 0.25))
	local elapsed = os.clock() - bite.at
	if react > elapsed then task.wait(react - elapsed) end
	local hook = Invoke("HookFish", castId)
	biteData[castId] = nil
	if not (type(hook) == "table" and hook.ok and hook.args and hook.args.params) then
		Hub.Stats.Lost += 1
		setStatus("ตวัดพลาด: " .. tostring(type(hook) == "table" and hook.key or "?"))
		Hub.LastResultAt = os.clock()
		return
	end
	local hookAt = os.clock()
	local params = hook.args.params

	setStatus("ดึงปลา (Perfect Reel)...")
	local sol = SolveReel(params)
	if not sol then
		Hub.Stats.Lost += 1
		setStatus("แก้มินิเกมไม่ได้ — ยอมปล่อยตัวนี้")
		task.wait(1.5 + math.random())
		Invoke("MinigameResult", castId, false, {}, 60)
		Hub.LastResultAt = os.clock()
		return
	end
	-- รอเวลาจริงให้เท่ากับมินิเกม (server เช็ค minTimeFactor)
	local firstPress = params.waitFirst and (0.15 + math.random() * 0.35) or 0
	local need = sol.steps * ReelSim.STEP * (1.03 + math.random() * 0.07) + firstPress
	local remain = need - (os.clock() - hookAt)
	if remain > 0 and not sleep(remain) then return end
	local res = Invoke("MinigameResult", castId, true, sol.toggles, sol.steps)
	Hub.LastResultAt = os.clock()
	if type(res) == "table" and res.ok then
		Hub.Stats.Caught += 1
		table.insert(Hub.CatchTimes, os.clock())
		local f = type(res.args) == "table" and res.args.fish
		setStatus("ได้ปลา: " .. tostring(f and f.species or "?") .. (f and f.mutation and f.mutation ~= "" and (" [" .. f.mutation .. "]") or ""))
	else
		Hub.Stats.Lost += 1
		setStatus("ปลาหลุด: " .. tostring(type(res) == "table" and res.key or "?"))
	end

	local h0 = os.clock()
	local ch = Char()
	while ch and not ch:FindFirstChild("HeldFish") and os.clock() - h0 < 0.35 do task.wait(0.05) end
	if ch and ch:FindFirstChild("HeldFish") and not StoreHeldFish() and Hub.Toggles.AutoSell and not AtSea() then GoSell() end
	if math.random(1, 100) <= (Hub.Settings.BreakChance or 0) then
		setStatus("พักสั้นๆ (แบบคน)")
		sleep(4, 14)
	end
end

-- ==============================================================
-- 🌳 AUTO TAP (งานกรีดยาง: RubberJob "TapStart" → "TapFinish")
-- ==============================================================
local tappedAt = {}
local TAP_REST = 490 -- ต้นเดิมกรีดซ้ำได้หลัง 480 วิ

local function UsePrompt(prompt)
	if typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
	else
		pcall(function()
			prompt:InputHoldBegin()
			task.wait(prompt.HoldDuration + 0.15)
			prompt:InputHoldEnd()
		end)
	end
end

local function EquipWhere(match)
	local c, hum = Char()
	if not c then return nil end
	for _, box in ipairs({ c, LocalPlayer.Backpack }) do
		for _, t in ipairs(box:GetChildren()) do
			if t:IsA("Tool") and match(t) then
				if t.Parent ~= c then pcall(hum.EquipTool, hum, t) sleep(0.4, 0.7) end
				return t
			end
		end
	end
	return nil
end

local function tapKeep() return Hub.Running and Hub.Toggles.AutoTap and not Hub.Toggles.AutoDurian end

local function StartRubberJob()
	local desk = Workspace:FindFirstChild("RubberJob") and Workspace.RubberJob:FindFirstChild("RubberJobDesk")
	local prompt = desk and desk:FindFirstChild("RubberJobPrompt", true)
	if not prompt then setStatus("หาโต๊ะรับงานกรีดยางไม่เจอ") return false end
	local holder = prompt.Parent
	local pos = holder:IsA("Attachment") and holder.WorldPosition or (holder:IsA("BasePart") and holder.Position) or desk:GetPivot().Position
	setStatus("เดินไปรับงานกรีดยาง...")
	WalkNear(pos, 5.5, tapKeep)
	local _, _, hrp = Char()
	if not (hrp and tapKeep()) or flat(pos - hrp.Position).Magnitude > 9 then return false end
	sleep(0.4, 0.9)
	UsePrompt(prompt)
	local t0 = os.clock()
	while os.clock() - t0 < 4 do
		if LocalPlayer:GetAttribute("Job") == "Rubber" then return true end
		task.wait(0.1)
	end
	setStatus("รับงานกรีดยางไม่ได้: " .. tostring(prompt:GetAttribute("Why") or "?"))
	return false
end

local function NextRubberTree()
	local _, _, hrp = Char()
	if not hrp then return nil end
	local best, bestD
	for _, tree in ipairs(CollectionService:GetTagged("HarvestTree")) do
		if tree:IsA("Model") and tree:IsDescendantOf(Workspace) and tree:GetAttribute("TreeType") == "Rubber"
			and (tonumber(tree:GetAttribute("FruitCount")) or 0) == 0
			and tree:GetAttribute("JobTapBy") == nil
			and os.clock() - (tappedAt[tree] or -math.huge) >= TAP_REST then
			local d = flat(tree:GetPivot().Position - hrp.Position).Magnitude
			if not bestD or d < bestD then best, bestD = tree, d end
		end
	end
	return best
end

local function TapOnce()
	if not Char() then return sleep(1) end
	if LocalPlayer:GetAttribute("Job") ~= "Rubber" then
		if not StartRubberJob() then return sleep(4, 6) end
		return sleep(0.8, 1.4)
	end
	local tree = NextRubberTree()
	if not tree then setStatus("กรีดครบทุกต้นแล้ว รอต้นพร้อมใหม่") return sleep(10) end

	-- จุดยืน: ด้านหน้ารอยกรีด (RubberTapSpot ที่เกมสร้างตอนมีงาน)
	local pivot = tree:GetPivot()
	local att = tree:FindFirstChild("RubberTapSpot", true)
	local spot = att and att.WorldPosition or pivot:PointToWorldSpace(Vector3.new(-0.33, 3.1, 0.56))
	local out = flat(spot - pivot.Position)
	out = out.Magnitude > 0.05 and out.Unit or Vector3.new(0, 0, 1)
	local stand = Vector3.new(spot.X, pivot.Position.Y, spot.Z) + out * 2.4 + Vector3.new(0, 3, 0)
	setStatus("เดินไปต้นยาง...")
	WalkNear(stand, 2, tapKeep)
	local _, _, hrp = Char()
	if not (hrp and tapKeep()) then return end
	if flat(spot - hrp.Position).Magnitude > 5.5 then
		tappedAt[tree] = os.clock() - TAP_REST + 90
		return sleep(0.3)
	end

	EquipWhere(function(t) return t:GetAttribute("JobTool") ~= nil end)
	sleep(0.2, 0.6)
	local res = Invoke("RubberJob", "TapStart", tree)
	if not (type(res) == "table" and res.ok) then
		tappedAt[tree] = os.clock() - TAP_REST + 60
		setStatus("กรีดต้นนี้ไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return sleep(1.2, 2)
	end
	setStatus("กำลังกรีดยาง...")
	-- มินิเกมกรีดแบบใหม่ เกมกำหนดขั้นต่ำ 0.8 วิ (ถ้าเซิร์ฟเวอร์ไม่รับจะกลับไปรอแบบเดิมเอง)
	local fast = Hub.Toggles.FastMini and not Hub.TapSlow
	local lo, hi = 2.6, 4.8
	if fast then lo, hi = 1.0, 1.4 end
	if not sleep(lo, hi) then return end
	if not tapKeep() then
		local ev = R("RubberJobEvent")
		if ev then ev:FireServer("TapCancel") end
		return
	end
	local grade = math.random() < 0.85 and "A" or "B"
	res = Invoke("RubberJob", "TapFinish", grade)
	if type(res) == "table" and res.ok then
		tappedAt[tree] = os.clock()
		Hub.Stats.Tapped = (Hub.Stats.Tapped or 0) + 1
		setStatus("กรีดแล้ว " .. Hub.Stats.Tapped .. " ต้น")
	else
		if fast then Hub.TapSlow = true end
		tappedAt[tree] = os.clock() - TAP_REST + 60
		setStatus("กรีดไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
	end
	return sleep(0.8, 1.8)
end

-- ==============================================================
-- 🍈 AUTO DURIAN (เฝ้าคนสวน/หมา: อยู่ไกลค่อยสอย ใกล้เข้ามาให้หนี)
-- ==============================================================
local DURIAN_FENCE = { minX = 52, maxX = 392, minZ = 867, maxZ = 1090 }
local DURIAN_EXITS = { -- ประตูรั้ว G2/G3/G5/G6 ขยับออกด้านนอก
	Vector3.new(229.5, 10, 840), Vector3.new(229.5, 10, 1118), Vector3.new(24, 10, 978), Vector3.new(418, 10, 900),
}
local CALM_STATES = { Patrol = true, Return = true, Idle = true, Roam = true, Asleep = true, Sleep = true }
local skipFruit = {}
local fleeing = false

local function durianKeep() return Hub.Running and Hub.Toggles.AutoDurian end

-- คืนรายการภัยที่ตื่นอยู่รอบสวน: {pos, look, isDog, calm}
local function Threats()
	local list = {}
	local folder = Workspace:FindFirstChild("OrchardOwners")
	if not folder then return list end
	for _, m in ipairs(folder:GetChildren()) do
		local state = m:GetAttribute("State")
		-- เฉพาะคนสวน/หมาของสวนทุเรียน (เจ้าของสวนอื่นไม่ยุ่งกับเรา)
		if m:GetAttribute("Site") == "Garden_Durian" and state ~= "Asleep" and state ~= "Sleep" and m:IsA("Model") then
			local cf = m:GetPivot()
			list[#list + 1] = { pos = cf.Position, look = cf.LookVector, isDog = m.Name:sub(1, 3) == "Dog", calm = CALM_STATES[state] == true }
		end
	end
	return list
end

local function ThreatNear(point)
	local best = math.huge
	for _, t in ipairs(Threats()) do
		local d = flat(t.pos - point).Magnitude
		if t.isDog then d = d * 1.6 end -- หมาได้กลิ่น 26 studs: ต้องห่างจริงราว GuardDist/1.6
		best = math.min(best, d)
	end
	return best
end

-- อันตรายตอนนี้: เข้าใกล้เกิน / อยู่ในกรวยสายตา (60 studs, 110°) / กำลังตื่นตัว
local lastCutAt = -math.huge
local POLICE_STATION = Vector3.new(305, 7, 540)

local function Wanted()
	return (tonumber(LocalPlayer:GetAttribute("WantedStars")) or 0) > 0 or LocalPlayer:GetAttribute("ThiefTag") == true
end

-- ระยะถึงตำรวจที่ใกล้จุดนี้สุด (NPC + ผู้เล่นเข้าเวร)
local function PoliceDist(point)
	local best = math.huge
	local function consider(m)
		if m and m:IsA("Model") then best = math.min(best, flat(m:GetPivot().Position - point).Magnitude) end
	end
	for _, name in ipairs({ "PoliceNPCs", "MarinePoliceNPCs" }) do
		local folder = Workspace:FindFirstChild(name)
		if folder then for _, m in ipairs(folder:GetChildren()) do consider(m) end end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p:GetAttribute("PoliceOnDuty") == true then consider(p.Character) end
	end
	return best
end
local function InGarden(p)
	local f = DURIAN_FENCE
	return p.X > f.minX and p.X < f.maxX and p.Z > f.minZ and p.Z < f.maxZ
end

local function Danger()
	local _, _, hrp = Char()
	if not hrp then return false end
	-- นอกรั้วและมือเปล่า (ไม่ได้เพิ่งสอย) = ยังไม่มีความผิด คนสวนไม่ไล่
	local dirty = Wanted() or LocalPlayer:GetAttribute("Carrying") ~= nil
	if dirty and PoliceDist(hrp.Position) < 90 then return true, "ตำรวจใกล้" end
	if not InGarden(hrp.Position) and LocalPlayer:GetAttribute("Carrying") == nil and os.clock() - lastCutAt > 30 then return false end
	for _, t in ipairs(Threats()) do
		local to = flat(hrp.Position - t.pos)
		local d = to.Magnitude
		if t.isDog then
			if d < 40 then return true, "หมาใกล้" end
		else
			if d < 45 then return true, "คนสวนใกล้" end
			local look = flat(t.look)
			if d < 68 and look.Magnitude > 0.01 and look.Unit:Dot(to.Unit) > 0.5 then return true, "คนสวนหันมาทางนี้" end
			if not t.calm and d < 90 then return true, "คนสวนตื่นตัว" end
		end
	end
	return false
end

local function Flee(why)
	local _, _, hrp = Char()
	if not hrp then return end
	fleeing = true
	setStatus("หนี! " .. tostring(why))
	local best, bestScore
	for _, exit in ipairs(DURIAN_EXITS) do
		local score = math.min(ThreatNear(exit), 150) - flat(exit - hrp.Position).Magnitude * 0.6
		if not bestScore or score > bestScore then best, bestScore = exit, score end
	end
	PathTo(best, durianKeep)
	fleeing = false
	local t0 = os.clock()
	while durianKeep() and os.clock() - t0 < 25 and (Danger()) do task.wait(0.25) end
	sleep(2, 5)
end

local function safeWalk()
	return durianKeep() and not (Danger())
end

local function MyBasket()
	local vehicles = Workspace:FindFirstChild("Vehicles")
	if not vehicles then return nil end
	for _, v in ipairs(vehicles:GetChildren()) do
		if v:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
			local b = v:FindFirstChild("CargoBasket", true)
			if b and b:IsA("Attachment") then return b end
		end
	end
	return nil
end

local function BasketHasRoom()
	return (tonumber(LocalPlayer:GetAttribute("BasketCount")) or 0) < (tonumber(LocalPlayer:GetAttribute("BasketCapacity")) or 6)
end

local function stopDurian(msg)
	Hub.Toggles.AutoDurian = false
	StopWalk()
	setStatus(msg)
end

-- ถือผลอยู่ → ใส่ตะกร้ารถ ถ้าไม่มีก็พาออกนอกสวนแล้วหยุด
local function StashCarried()
	local basket = MyBasket()
	local _, _, hrp = Char()
	if not hrp then return end
	if InGarden(hrp.Position) and (Danger()) then return Flee("ถือของอยู่ คนสวนใกล้") end
	-- เดินไปรถเฉพาะเมื่อรถจอดใกล้สวนและไม่อยู่แถวโรงพัก/ตำรวจ (เดินถือของผ่านโรงพัก = โดนจับ)
	local safeBasket = basket and flat(basket.WorldPosition - hrp.Position).Magnitude < 300
		and flat(basket.WorldPosition - POLICE_STATION).Magnitude > 200 and PoliceDist(basket.WorldPosition) > 100
	if safeBasket and BasketHasRoom() then
		setStatus("เอาทุเรียนไปใส่ตะกร้ารถ...")
		WalkNear(basket.WorldPosition, 6, function() return durianKeep() and PoliceDist((select(3, Char()) or hrp).Position) > 70 end)
		_, _, hrp = Char()
		if hrp and flat(basket.WorldPosition - hrp.Position).Magnitude <= 9.5 then
			sleep(0.3, 0.8)
			local res = Invoke("PutInBasket")
			if type(res) == "table" and res.ok then setStatus("ใส่ตะกร้าแล้ว") return sleep(0.6, 1.2) end
			return stopDurian("ใส่ตะกร้าไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		end
		return sleep(1, 2)
	end
	if InGarden(hrp.Position) then Flee("เอาของออกนอกสวน") end
	stopDurian(basket and (BasketHasRoom() and "รถตะกร้าอยู่ไกล/ใกล้ตำรวจ — จอดใกล้สวนทุเรียนก่อน" or "ตะกร้าเต็มแล้ว — เอาไปขายที่เกาะผู้รับซื้อ") or "ได้ทุเรียน 1 ลูก — จอดรถมีตะกร้าใกล้สวนเพื่อเก็บหลายลูก")
end

-- คนสวนกำลังตื่นตัว (ไล่/ยิงคนอื่น) แถวผลนี้ไหม — ถ้าใช่ อย่าเพิ่งเดินเข้าไป ไม่งั้นเข้าแล้วหนีวนที่ประตู
local function Alerted(point)
	for _, t in ipairs(Threats()) do
		if not t.isDog and not t.calm and flat(t.pos - point).Magnitude < 130 then return true end
	end
	return false
end

local function PickDurian(hrp)
	local folder = Workspace:FindFirstChild("OrchardFruit")
	if not folder then return nil end
	local best, bestScore
	for _, m in ipairs(folder:GetChildren()) do
		local tip = m:GetAttribute("Tip")
		if m:GetAttribute("TreeType") == "Durian" and typeof(tip) == "Vector3" and InGarden(tip)
			and tip.Y - 10 <= 13 and os.clock() > (skipFruit[m.Name] or 0) then
			local clear = ThreatNear(tip)
			if clear >= Hub.Settings.GuardDist and not Alerted(tip) then
				local score = math.min(clear, 160) - flat(tip - hrp.Position).Magnitude * 0.4
				if not bestScore or score > bestScore then best, bestScore = m, score end
			end
		end
	end
	return best
end

local function FindDropped(id, near)
	local folder = Workspace:FindFirstChild("OrchardDropped")
	if not folder then return nil end
	local best, bestD
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("TreeType") == "Durian" then
			if m.Name == id or m:GetAttribute("FruitId") == id then return m end
			local d = flat(m:GetPivot().Position - near).Magnitude
			if d < 8 and (not bestD or d < bestD) then best, bestD = m, d end
		end
	end
	return best
end

local walkFails = 0

local function DurianOnce()
	local _, _, hrp = Char()
	if not hrp then return sleep(1) end
	if LocalPlayer:GetAttribute("Jailed") == true then return stopDurian("โดนจับเข้าคุก — หยุดออโต้ทุเรียน") end
	-- ยังเป็นลูกจ้างอยู่ เกมไม่ให้สอย (JOB_NO_SIDE) → ลาออกก่อน
	local job = LocalPlayer:GetAttribute("Job")
	if job ~= nil then
		if job ~= "Rubber" then return stopDurian("ลาออกจากงาน " .. tostring(job) .. " ก่อนถึงจะสอยได้") end
		setStatus("ลาออกจากงานกรีดยางก่อนไปสอยทุเรียน")
		Invoke("RubberJob", "Quit")
		return sleep(1.5, 2.5)
	end
	if LocalPlayer:GetAttribute("Carrying") ~= nil then return StashCarried() end
	if MyBasket() and not BasketHasRoom() then return stopDurian("ตะกร้าเต็มแล้ว — เอาไปขายที่เกาะผู้รับซื้อ") end
	local bad, why = Danger()
	if bad then return Flee(why) end

	local fruit = PickDurian(hrp)
	if not fruit then setStatus("รอคนสวน/หมาเดินห่างจากต้นทุเรียน...") return sleep(3, 5) end
	local id, tip = fruit.Name, fruit:GetAttribute("Tip")

	-- ยืนให้ปลายก้านอยู่ในระยะสอย 16 studs
	local dy = math.max(0, tip.Y - 10)
	local radius = math.clamp(math.sqrt(math.max(0, 14.5 * 14.5 - dy * dy)) - 1, 2, 8)
	local from = flat(hrp.Position - tip)
	from = from.Magnitude > 0.1 and from.Unit or Vector3.new(0, 0, -1)
	local stand = Vector3.new(tip.X, 10, tip.Z) + from * radius
	setStatus("เดินไปต้นทุเรียน...")
	local startPos = hrp.Position
	local arrived = WalkNear(stand, 2.5, safeWalk)
	if not durianKeep() then return end
	_, _, hrp = Char()
	if hrp and not arrived and not (Danger()) and flat(hrp.Position - startPos).Magnitude < 5 then
		walkFails += 1
		if walkFails >= 3 then walkFails = 0 return stopDurian("เดินติด หาเส้นทางไม่เจอ — เดินออกจากอาคาร/จุดที่ติดเอง แล้วเปิดใหม่") end
		return sleep(1)
	end
	walkFails = 0
	bad, why = Danger()
	if bad then return Flee(why) end
	_, _, hrp = Char()
	if not (hrp and fruit.Parent) then return end
	if (tip - hrp.Position).Magnitude > 16 then skipFruit[id] = os.clock() + 120 return end
	if ThreatNear(tip) < Hub.Settings.GuardDist - 10 then return sleep(1, 2) end

	if not EquipWhere(function(t) return t:GetAttribute("HarvestTool") == "Pole" end) then
		return stopDurian("ไม่มีไม้สอยทุเรียน (Durian Pole)")
	end
	local res = Invoke("StartCut", id)
	if not (type(res) == "table" and res.ok and res.args) then
		skipFruit[id] = os.clock() + 60
		setStatus("สอยไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return sleep(1.5, 2.5)
	end
	setStatus("กำลังสอยทุเรียน...")
	lastCutAt = os.clock()
	local need = (tonumber(res.args.cutTime) or 4) * (Hub.Toggles.FastMini and (0.98 + math.random() * 0.02) or (1.02 + math.random() * 0.1)) + 0.05
	local t0 = os.clock()
	while os.clock() - t0 < need do
		bad, why = Danger()
		if bad or not durianKeep() then
			Invoke("CancelCut")
			if bad then return Flee(why) end
			return
		end
		task.wait(0.1)
	end
	res = Invoke("FinishCut", id)
	if not (type(res) == "table" and res.ok) then
		skipFruit[id] = os.clock() + 60
		setStatus("สอยไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
		return sleep(1, 2)
	end
	Hub.Stats.Durian = (Hub.Stats.Durian or 0) + 1

	-- รอผลตกถึงพื้นแล้วเก็บ
	sleep(1.2, 1.8)
	local drop = FindDropped(id, tip)
	if not drop then setStatus("หาผลที่ตกไม่เจอ") return sleep(1) end
	local dropPos = drop:GetPivot().Position
	WalkNear(dropPos + Vector3.new(0, 3, 0), 4, safeWalk)
	bad, why = Danger()
	if bad then return Flee(why) end
	if not (durianKeep() and drop.Parent) then return end
	res = Invoke("PickUpFruit", drop.Name)
	if not (type(res) == "table" and res.ok) then
		setStatus("เก็บผลไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return sleep(1, 2)
	end
	setStatus("เก็บทุเรียนแล้ว (สอยรวม " .. Hub.Stats.Durian .. ")")
	return sleep(0.4, 1)
end


-- ==============================================================
-- 🚀 เรือเร็ว: แก้ Config.Boat ฝั่ง client (BoatController ใช้ cfg ตัวนี้คำนวณความเร็วเอง)
--    ช่วงค่าอิงตาม BoatTuneLive ของเกม (MAX 20–160, SLOW ≤ 40) → ไม่เกินที่เซิร์ฟเวอร์ยอมให้แอดมินจูน
--    Lv1 ใช้ตาราง Boat ตรงๆ, Lv2+ ใช้ overlay ที่ cache ไว้ → แก้ LEVELS แล้ว refresh (ขึ้นเรือใหม่ถึงมีผล)
-- ==============================================================
local BoatBoost = { saved = nil }
do
	local BoatCfg, VehicleFeel
	pcall(function() BoatCfg = require(Shared.Config.Boat) end)
	pcall(function() VehicleFeel = require(Shared.Config.VehicleFeel) end)
	local FIELDS = { "MAX_SPEED", "SLOW_SPEED", "ACCEL_SCALE" }

	local function targets()
		local list = { BoatCfg }
		if type(BoatCfg.LEVELS) == "table" then
			for _, lv in pairs(BoatCfg.LEVELS) do if type(lv) == "table" then list[#list + 1] = lv end end
		end
		return list
	end

	local function want(t, field, orig)
		-- ตรึง 86: วิ่งจริงแล้ว 95 หยุดกลางทาง, 120+ โดนดึงกลับ (Lv2=90 คงค่าเดิมของเกม)
		if field == "MAX_SPEED" then return math.max(orig, 86) end
		if field == "SLOW_SPEED" then return Hub.Toggles.BoatSlowZone and math.max(orig, 40) or orig end
		if field == "ACCEL_SCALE" then
			-- เกมคิด speed += curve * top * ACCEL_SCALE * dt แล้ว clamp ที่ top → ค่าสูงมาก = เต็มสปีดในเฟรมแรก
			-- ยกเว้นตอนออโต้ขับไปเกาะ (ตัวขับคุมความเร็วด้วยคันเร่ง จะพุ่งชน)
			-- curve ที่ความเร็ว 0 = 0.24 → ต้อง ~1000 ถึงจะเต็มในเฟรมเดียวแม้เล่น 240 FPS
			if Hub.Toggles.BoatInstant and not Hub.Toggles.AutoIsland then return 1000 end
			return orig * 1.3
		end
		return orig
	end

	function BoatBoost.restore()
		if not (BoatCfg and BoatBoost.saved) then return end
		for t, fields in pairs(BoatBoost.saved) do
			for k, v in pairs(fields) do t[k] = v end
		end
		BoatBoost.saved = nil
		if VehicleFeel and VehicleFeel.refresh then pcall(VehicleFeel.refresh) end
	end

	function BoatBoost.apply()
		if not BoatCfg then return end
		BoatBoost.saved = BoatBoost.saved or {}
		local changed = false
		for _, t in ipairs(targets()) do
			local orig = BoatBoost.saved[t]
			if not orig then
				orig = {}
				for _, k in ipairs(FIELDS) do if type(rawget(t, k)) == "number" then orig[k] = t[k] end end
				BoatBoost.saved[t] = orig
			end
			for k, v in pairs(orig) do
				local w = want(t, k, v)
				if t[k] ~= w then t[k] = w changed = true end
			end
		end
		if changed and VehicleFeel and VehicleFeel.refresh then pcall(VehicleFeel.refresh) end
	end

	-- BoatTune (แอดมินจูนสด) อาจเขียนทับค่า → ใส่ซ้ำทุก 2 วิ ขณะเปิด
	task.spawn(function()
		while Hub.Running do
			if Hub.Toggles.BoatBoost then pcall(BoatBoost.apply) elseif BoatBoost.saved then pcall(BoatBoost.restore) end
			task.wait(2)
		end
		pcall(BoatBoost.restore)
	end)
end

-- ==============================================================
-- 🏍️ รถเร็ว: แก้ Config.VehicleFeel ฝั่ง client (LandDrive อ่าน TOP/LAUNCH จากตารางของรถสดทุกเฟรม → มีผลทันที)
--    ครอบคลุมทุกโปรไฟล์รถบก (Motorbike, GiftBike, Bike2T, FamilyTrike ฯลฯ) · เบรก/เลี้ยวใช้ค่าเดิมของเกม
-- ==============================================================
local BikeBoost = { saved = nil }
do
	local Feel
	pcall(function() Feel = require(Shared.Config.VehicleFeel) end)

	function BikeBoost.restore()
		if not BikeBoost.saved then return end
		for t, orig in pairs(BikeBoost.saved) do
			t.TOP, t.LAUNCH = orig.TOP, orig.LAUNCH
		end
		BikeBoost.saved = nil
	end

	function BikeBoost.apply()
		if type(Feel) ~= "table" then return end
		BikeBoost.saved = BikeBoost.saved or {}
		for _, t in pairs(Feel) do
			-- โปรไฟล์รถบก = ตารางที่มีทั้ง TOP และ LAUNCH
			if type(t) == "table" and type(rawget(t, "TOP")) == "number" and type(rawget(t, "LAUNCH")) == "number" then
				local orig = BikeBoost.saved[t]
				if not orig then
					orig = { TOP = t.TOP, LAUNCH = t.LAUNCH }
					BikeBoost.saved[t] = orig
				end
				t.TOP = math.max(orig.TOP, Hub.Settings.BikeMaxSpeed or 90)
				t.LAUNCH = orig.LAUNCH * 1.3
			end
		end
	end

	-- เรียกทันทีเมื่อกดสวิตช์/เลื่อนสไลเดอร์
	function BikeBoost.sync()
		if Hub.Running and Hub.Toggles.BikeBoost then pcall(BikeBoost.apply) else pcall(BikeBoost.restore) end
	end

	task.spawn(function()
		while Hub.Running do
			BikeBoost.sync()
			task.wait(2)
		end
		pcall(BikeBoost.restore)
	end)
end

-- ==============================================================
-- ↪️ เลี้ยวไว (เรือ + รถ/มอไซค์): คูณค่าเลี้ยวฝั่ง client — คนละฟิลด์กับ BoatBoost/BikeBoost จึงไม่ทับกัน
--    รถ: LandDrive อ่านตารางสดทุกเฟรม → มีผลทันที · เรือ Lv1 ทันที, Lv2+ ต้องลุกแล้วขึ้นใหม่
-- ==============================================================
local TurnBoost = {}
do
	-- ค่า 1 = คูณ (ยิ่งมากยิ่งเลี้ยวไว), -1 = หาร (รัศมี/เวลาหน่วง/อาการไถล ยิ่งน้อยยิ่งไว)
	local BOAT = { TURN_SCALE = 1, TURN_SLOW_ZONE_DEG = 1, MIN_RADIUS = -1, YAW_RESPONSE = -1, YAW_RELEASE = -1, SLIP_LOW = -1, SLIP_TOP = -1 }
	local LAND = { STEER_RATE = 1, STEER_RETURN = 1, YAW_RESPONSE = 1, RADIUS_MIN = -1, RADIUS_ADD = -1 }
	local saved = {} -- [ตาราง] = ค่าเดิม
	local BoatCfg, Feel
	pcall(function() BoatCfg = require(Shared.Config.Boat) end)
	pcall(function() Feel = require(Shared.Config.VehicleFeel) end)

	local function patch(t, fields, mult)
		local orig = saved[t]
		if not orig then
			orig = {}
			for k in pairs(fields) do
				if type(rawget(t, k)) == "number" then orig[k] = t[k] end
			end
			saved[t] = orig
		end
		local changed = false
		for k, v in pairs(orig) do
			local w = v
			if mult ~= 1 then w = fields[k] > 0 and v * mult or v / mult end
			if t[k] ~= w then t[k] = w changed = true end
		end
		return changed
	end

	local function run(mult, boatMult)
		local boatChanged = false
		if type(BoatCfg) == "table" then
			boatChanged = patch(BoatCfg, BOAT, boatMult)
			for _, lv in pairs(type(BoatCfg.LEVELS) == "table" and BoatCfg.LEVELS or {}) do
				if type(lv) == "table" then boatChanged = patch(lv, BOAT, boatMult) or boatChanged end
			end
		end
		if type(Feel) == "table" then
			for _, t in pairs(Feel) do
				-- โปรไฟล์รถบก = ตารางที่มี TOP และ RADIUS_MIN
				if type(t) == "table" and type(rawget(t, "TOP")) == "number" and type(rawget(t, "RADIUS_MIN")) == "number" then
					patch(t, LAND, mult)
				end
			end
			-- เรือเลเวล 2+ ใช้ overlay ที่ cache ไว้
			if boatChanged and Feel.refresh then pcall(Feel.refresh) end
		end
	end

	function TurnBoost.restore() pcall(run, 1, 1) end

	function TurnBoost.sync()
		if not (Hub.Running and Hub.Toggles.TurnBoost) then return TurnBoost.restore() end
		local mult = (Hub.Settings.TurnPercent or 160) / 100
		-- ตอนออโต้ขับไปเกาะใช้ค่าเลี้ยวเดิม (ตัวขับกด A/D แบบเปิด/ปิด เลี้ยวไวจะส่าย)
		pcall(run, mult, Hub.Toggles.AutoIsland and 1 or mult)
	end

	task.spawn(function()
		while Hub.Running do
			TurnBoost.sync()
			task.wait(2)
		end
		TurnBoost.restore()
	end)
end

-- ==============================================================
-- 🚤 ไปตกปลาตามเกาะ: ขับเรือจริง (A* หลบสิ่งกีดขวาง + กด W/A/S/D) ไม่วาร์ป
-- ==============================================================
local ISLANDS = {
	RockIsland = { name = "เกาะหิน", goal = Vector3.new(223, 0, -752), radius = 95, via = {}, fuel = 5 },
	KohTapu = { name = "เกาะตาปูน", goal = Vector3.new(1490, 0, 1050), radius = 120, via = { Vector3.new(760, 0, -90), Vector3.new(1100, 0, 700) }, fuel = 9 },
	OpenSea = { name = "ทะเลเปิด", goal = Vector3.new(260, 0, -420), radius = 45, via = {}, fuel = 4 },
}
local Island = {}
do
	local Sail
	Sail = { CELL = 12, held = {} }

	function Sail.boat()
		local v = workspace:FindFirstChild("Vehicles")
		local m = v and v:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		return m, m and m:FindFirstChild("DriverSeat")
	end

	-- มือถือไม่มีคีย์ W/A/S/D: เขียนค่าที่ DriverSeat แบบเดียวกับแป้นขับบนจอของเกม (DrivePad)
	Sail.direct = IS_TOUCH
	Sail.resyncs = 0

	local function axis(plus, minus) return (Sail.held[plus] and 1 or 0) - (Sail.held[minus] and 1 or 0) end

	local function writeSeat()
		local _, seat = Sail.boat()
		local _, hum = Char()
		if not (seat and hum and hum.SeatPart == seat) then return end
		seat.ThrottleFloat = axis(Enum.KeyCode.W, Enum.KeyCode.S)
		seat.SteerFloat = axis(Enum.KeyCode.D, Enum.KeyCode.A)
	end

	local function driveSeat()
		local held = Sail.held
		local any = held[Enum.KeyCode.W] or held[Enum.KeyCode.A] or held[Enum.KeyCode.S] or held[Enum.KeyCode.D]
		if any and not Sail.bind then
			Sail.bind = "NSD_" .. HttpService:GenerateGUID(false):sub(1, 8)
			-- ต้องเขียนหลัง ControlModule (Input) และ DrivePad ของเกม (Input + 1)
			RunService:BindToRenderStep(Sail.bind, Enum.RenderPriority.Input.Value + 2, writeSeat)
		elseif not any and Sail.bind then
			pcall(RunService.UnbindFromRenderStep, RunService, Sail.bind)
			Sail.bind = nil
		end
		writeSeat()
	end

	local function sendKey(code, down)
		local vim = SafeGetService("VirtualInputManager")
		if vim and pcall(vim.SendKeyEvent, vim, down, code, false, game) then return true end
		local press = down and keypress or keyrelease
		return typeof(press) == "function" and (pcall(press, string.byte(code.Name)))
	end

	function Sail.key(code, down)
		if (Sail.held[code] or false) == down then return end
		Sail.held[code] = down
		if not Sail.direct then
			if sendKey(code, down) then return end
			Sail.direct = true -- ตัวรันกดคีย์จำลองไม่ได้
		end
		driveSeat()
	end

	function Sail.release()
		for _, k in ipairs({ Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D }) do Sail.key(k, false) end
	end

	local function overlapParams()
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { LocalPlayer.Character }
		local m = Sail.boat()
		if m then skip[#skip + 1] = m end
		for _, other in ipairs(Players:GetPlayers()) do
			if other.Character then skip[#skip + 1] = other.Character end
		end
		params.FilterDescendantsInstances = skip
		return params
	end

	-- ช่องว่ายผ่านได้ไหม (เผื่อความกว้างเรือ)
	function Sail.blocked(x, z, params, pad)
		local size = Vector3.new(Sail.CELL + pad, 5, Sail.CELL + pad)
		for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, 2.5, z), size, params)) do
			if part.CanCollide then return true, part end
		end
		return false
	end

	function Sail.plan(from, goal, stopRadius, extra)
		local C = Sail.CELL
		local params = overlapParams()
		local cache = {}
		local function key(i, k) return i * 100000 + k end
		local function free(i, k)
			local id = key(i, k)
			local v = cache[id]
			if v == nil then
				v = not (extra[id] or Sail.blocked(i * C, k * C, params, 6))
				cache[id] = v
			end
			return v
		end
		local si, sk = math.floor(from.X / C + 0.5), math.floor(from.Z / C + 0.5)
		local gx, gz = goal.X / C, goal.Z / C
		local function h(i, k) return math.sqrt((i - gx) ^ 2 + (k - gz) ^ 2) end

		local heap = {}
		local function push(f, i, k)
			heap[#heap + 1] = { f, i, k }
			local n = #heap
			while n > 1 and heap[math.floor(n / 2)][1] > heap[n][1] do
				local p = math.floor(n / 2)
				heap[p], heap[n] = heap[n], heap[p]
				n = p
			end
		end
		local function pop()
			local top = heap[1]
			local last = table.remove(heap)
			if heap[1] then
				heap[1] = last
				local n = 1
				while true do
					local l, r, m = n * 2, n * 2 + 1, n
					if heap[l] and heap[l][1] < heap[m][1] then m = l end
					if heap[r] and heap[r][1] < heap[m][1] then m = r end
					if m == n then break end
					heap[m], heap[n] = heap[n], heap[m]
					n = m
				end
			end
			return top
		end

		local cost, came, closed = { [key(si, sk)] = 0 }, {}, {}
		push(h(si, sk), si, sk)
		local best, bestH, count = { si, sk }, h(si, sk), 0
		local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
		while heap[1] and count < 9000 do
			local node = pop()
			local i, k = node[2], node[3]
			local id = key(i, k)
			if not closed[id] then
				closed[id] = true
				count += 1
				if count % (IS_TOUCH and 150 or 400) == 0 then task.wait() end
				local d = h(i, k)
				if d < bestH then best, bestH = { i, k }, d end
				if d * C <= stopRadius then best = { i, k } break end
				for _, dir in ipairs(dirs) do
					local ni, nk = i + dir[1], k + dir[2]
					local nid = key(ni, nk)
					if not closed[nid] and free(ni, nk) then
						local g = cost[id] + ((dir[1] ~= 0 and dir[2] ~= 0) and 1.414 or 1)
						if not cost[nid] or g < cost[nid] then
							cost[nid] = g
							came[nid] = { i, k }
							push(g + h(ni, nk) * 1.1, ni, nk)
						end
					end
				end
			end
		end
		local out = {}
		local cur = best
		while cur do
			table.insert(out, 1, Vector3.new(cur[1] * C, 2.5, cur[2] * C))
			cur = came[key(cur[1], cur[2])]
		end
		return out
	end

	-- ปุ่มจำลองหลุดได้ (สลับหน้าต่าง ฯลฯ) แล้วเรือจะไม่เลี้ยว/หยุดเอง
	-- → เทียบกับค่าที่ที่นั่งคนขับได้รับจริง ไม่ตรงเกิน 0.25 วิ = ปล่อยทุกปุ่มแล้วกดใหม่
	function Sail.sync()
		if Sail.direct then return end
		local _, seat = Sail.boat()
		local K = Enum.KeyCode
		local function want(plus, minus) return (Sail.held[plus] and 1 or 0) - (Sail.held[minus] and 1 or 0) end
		local function sign(v) return v > 0.1 and 1 or v < -0.1 and -1 or 0 end
		if not seat or (sign(seat.ThrottleFloat) == want(K.W, K.S) and sign(seat.SteerFloat) == want(K.D, K.A)) then
			Sail.badSince = nil
			if seat then Sail.resyncs = 0 end
			return
		end
		Sail.badSince = Sail.badSince or os.clock()
		if os.clock() - Sail.badSince < 0.25 then return end
		Sail.badSince = nil
		-- กดใหม่หลายรอบติดแล้วที่นั่งยังไม่รับ → ตัวรันนี้กดคีย์ไม่ติด เปลี่ยนไปเขียนค่าที่นั่งแทน
		Sail.resyncs += 1
		if Sail.resyncs >= 6 then
			for _, k in ipairs({ K.W, K.A, K.S, K.D }) do
				if Sail.held[k] then sendKey(k, false) end
			end
			Sail.direct = true
			driveSeat()
			return
		end
		local keep = {}
		for _, k in ipairs({ K.W, K.A, K.S, K.D }) do
			keep[k] = Sail.held[k]
			Sail.held[k] = true
			Sail.key(k, false)
		end
		task.wait(0.05)
		for k, v in pairs(keep) do
			if v then Sail.key(k, true) end
		end
	end

	-- ค้างปุ่มปัจจุบันไว้ seconds วิ โดยคอยกดซ้ำถ้าหลุด
	function Sail.hold(seconds)
		local t0 = os.clock()
		while os.clock() - t0 < seconds do
			task.wait(0.1)
			Sail.sync()
		end
	end

	function Sail.speedNow()
		local m, seat = Sail.boat()
		if not seat then return 0 end
		local v = m:GetAttribute("Speed")
		return type(v) == "number" and math.abs(v) or seat.AssemblyLinearVelocity.Magnitude
	end

	-- แตะ S จนเรือเกือบหยุด (ปล่อยคันเร่งเฉยๆ เรือยังไหลต่อไกล) แล้วปล่อยก่อนกลายเป็นถอยหลัง
	function Sail.brake()
		Sail.release()
		local t0 = os.clock()
		while Sail.speedNow() > 12 and os.clock() - t0 < 5 do
			Sail.key(Enum.KeyCode.S, true)
			task.wait(0.1)
			Sail.sync()
		end
		Sail.release()
	end

	-- ขับไปจนห่าง goal ไม่เกิน stopRadius (หรือ arrived() เป็นจริง)
	-- through = จุดผ่านกลางทาง: ถึงแล้วไม่ปล่อยคันเร่ง วิ่งต่อไปจุดถัดไปเลย (ไม่หยุดชะงัก)
	function Sail.to(goal, stopRadius, keepGoing, arrived, through)
		local extra = {}
		local lastPlan, path, idx, planning = 0, nil, 1, false
		local markPos, markT, stuckCount = nil, os.clock(), 0
		local started = os.clock()
		local prevPos, prevT, smooth, turnSide = nil, 0, Sail.speed or 0, 0
		local closest = math.huge
		while os.clock() - started < 240 do
			local _, seat = Sail.boat()
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if not (seat and hum and hum.SeatPart == seat) then Sail.release() return false, "ไม่ได้นั่งที่คนขับ" end
			if keepGoing and not keepGoing() then Sail.release() return false, "หยุด" end
			local pos = flat(seat.Position)
			local dist = (flat(goal) - pos).Magnitude
			closest = math.min(closest, dist)
			-- จุดผ่านกลางทาง: เฉียดไปแล้วกำลังห่างออก = ผ่านแล้ว ไม่ต้องวนกลับ
			local passed = through and closest < 110 and dist > closest + 25
			if dist <= stopRadius or passed or (arrived and arrived()) then
				if not through then Sail.brake() end
				return true, "ถึงแล้ว"
			end

			local look = flat(seat.CFrame.LookVector).Unit
			-- วางเส้นทางใน thread แยก: A* ใช้หลายเฟรม ถ้ารอตรงนี้พวงมาลัยจะค้าง
			if not planning and os.clock() - lastPlan > 2.5 then
				planning, lastPlan = true, os.clock()
				task.spawn(function()
					local ok, new = pcall(Sail.plan, pos, goal, stopRadius, extra)
					if ok then
						local _, helm = Sail.boat()
						local here = helm and flat(helm.Position) or pos
						local near, nearD = 1, math.huge
						for i, p in ipairs(new) do
							local d = (flat(p) - here).Magnitude
							if d < nearD then near, nearD = i, d end
						end
						path, idx = new, near
					end
					planning = false
				end)
			end
			local now = os.clock()
			if prevPos and now > prevT then smooth = smooth * 0.6 + (pos - prevPos).Magnitude / (now - prevT) * 0.4 end
			prevPos, prevT = pos, now
			Sail.speed = smooth
			if path then
				while path[idx + 1] and (flat(path[idx]) - pos).Magnitude < 22 + smooth * 0.5 do idx += 1 end
			end
			local target = flat((path and path[idx]) or goal)
			local dir = (target - pos)
			dir = dir.Magnitude > 0.1 and dir.Unit or look
			local right = Vector3.new(-look.Z, 0, look.X)
			local err = math.atan2(right:Dot(dir), look:Dot(dir))

			local ahead = 24 + math.min(smooth, 80) * 0.3
			local near = Sail.blocked(pos.X + look.X * ahead, pos.Z + look.Z * ahead, overlapParams(), 0)
			-- กด W ค้างตลอด ถอนเฉพาะตอนจำเป็น: ใกล้จอด / มีของขวาง / เป้าอยู่ด้านหลัง
			local limit = 999
			if not through then
				if dist < stopRadius + 240 then limit = 45 end
				if dist < stopRadius + 110 then limit = 22 end
				if stopRadius < 12 and dist < 30 then limit = 9 end
			end
			if math.abs(err) > 1.6 then limit = math.min(limit, 30) end
			if near then limit = math.min(limit, 16) end
			-- เผื่อช่วง (hysteresis) กันกด/ปล่อยรัวจนเรือกระตุก
			local throttle = Sail.held[Enum.KeyCode.W] or false
			if limit >= 999 or smooth < limit * 0.8 then throttle = true
			elseif smooth > limit * 1.2 then throttle = false end
			Sail.key(Enum.KeyCode.W, throttle)
			-- เข้าใกล้ที่หมาย/เลยเป้าแล้ว แต่ยังเร็วเกิน → เบรกจริง ไม่ใช่แค่ปล่อยคันเร่ง
			local overshot = math.abs(err) > 1.6
			Sail.key(Enum.KeyCode.S, not throttle and (not through or overshot) and smooth > math.max(limit * 1.6, 35))
			-- เป้าอยู่ด้านหลัง: ค้างทิศเลี้ยวเดิม ไม่สลับตามเครื่องหมายที่แกว่งตอน ±180 องศา
			if math.abs(err) > 2.2 and turnSide == 0 then turnSide = err >= 0 and 1 or -1 end
			if math.abs(err) < 1.2 then turnSide = 0 end
			if turnSide ~= 0 then err = turnSide * math.abs(err) end
			local steering = Sail.held[Enum.KeyCode.D] or Sail.held[Enum.KeyCode.A]
			local dead = steering and 0.08 or 0.17
			Sail.key(Enum.KeyCode.D, err > dead)
			Sail.key(Enum.KeyCode.A, err < -dead)
			Sail.sync()

			if not markPos then markPos, markT = pos, os.clock() end
			if os.clock() - markT > 3.5 then
				if (pos - markPos).Magnitude < 4 then
					stuckCount += 1
					if stuckCount > 4 then Sail.release() return false, "เรือติด" end
					local C = Sail.CELL
					local front = pos + look * 18
					extra[math.floor(front.X / C + 0.5) * 100000 + math.floor(front.Z / C + 0.5)] = true
					Sail.release()
					Sail.key(Enum.KeyCode.S, true)
					Sail.hold(2.5) -- ถอยตรงให้พ้นก่อน (หักตั้งแต่แรกจะดันกลับเข้ามุม)
					Sail.key(err > 0 and Enum.KeyCode.A or Enum.KeyCode.D, true)
					Sail.hold(1.5)
					Sail.release()
					path, lastPlan = nil, 0
				end
				markPos, markT = pos, os.clock()
			end
			task.wait(0.1)
		end
		Sail.release()
		return false, "หมดเวลา"
	end

	-- จุดน้ำว่าง (จอดเรือได้) ที่ใกล้ point ที่สุด
	local function waterSpot(point)
		local params = overlapParams()
		for r = 12, 60, 6 do
			for a = 0, 15 do
				local rad = a / 16 * math.pi * 2
				local x, z = point.X + math.cos(rad) * r, point.Z + math.sin(rad) * r
				if not Sail.blocked(x, z, params, 2) then return Vector3.new(x, 0, z) end
			end
		end
		return flat(point)
	end

	-- ปั๊มน้ำมันเรือ: hose = หัวจ่าย, water = จุดจอดเรือ, pier = จุดยืนบนท่าฝั่งเรือ (ตรวจจากแมพจริง)
	local PUMPS = {
		-- post = หลักผูกเรือสาธารณะหน้าปั๊ม (Config.BoatBoard Pier1_Pump / Pier2_Pump)
		{ hose = Vector3.new(30, 6.3, -33), post = Vector3.new(40.65, 0, -25), stage = Vector3.new(52, 0, -62), water = Vector3.new(45, 0, -25), pier = Vector3.new(37, 6, -25) },
		{ hose = Vector3.new(448, 6.3, -28), post = Vector3.new(458.65, 0, -20), stage = Vector3.new(470, 0, -57), water = Vector3.new(463, 0, -20), pier = Vector3.new(455, 6, -20) },
	}

	local returning = false

	local function active() return Hub.Running and Hub.Toggles.AutoIsland and not BeingArrested() end

	local function stop(msg)
		Hub.Toggles.AutoIsland = false
		Sail.release()
		StopWalk()
		setStatus(msg)
		warn("[KrakenHub] " .. msg)
	end

	local function dockPoint()
		local d = LocalPlayer:GetAttribute("BoatDock")
		return typeof(d) == "Vector3" and d or nil
	end

	local function atDock()
		local _, seat = Sail.boat()
		local dock = dockPoint()
		return seat ~= nil and dock ~= nil and flat(seat.Position - dock).Magnitude < 40
	end

	local function berthPoint()
		local m, seat = Sail.boat()
		local p = m and seat and (m:GetAttribute("MoorBerth") or seat:GetAttribute("MoorBerth"))
		if typeof(p) == "Vector3" then return flat(p) end
		if Hub.Berth then return Hub.Berth end
		local dock = dockPoint()
		return dock and waterSpot(dock) or Vector3.new(323, 0, 40)
	end

	-- จุดขึ้นฝั่งที่ใกล้เรือที่สุด (ท่าของแพเรา หรือท่าปั๊มน้ำมัน)
	local function landPoint()
		local _, seat = Sail.boat()
		if not seat then return nil end
		local best, bestD = nil, 40
		local list = { dockPoint() }
		for _, p in ipairs(PUMPS) do list[#list + 1] = p.pier end
		for _, p in pairs(list) do
			local d = flat(seat.Position - p).Magnitude
			if d < bestD then best, bestD = p, d end
		end
		return best
	end

	local function seated()
		local _, hum = Char()
		local _, seat = Sail.boat()
		return hum ~= nil and seat ~= nil and hum.SeatPart == seat
	end

	local function onBoat()
		local _, _, hrp = Char()
		local m = Sail.boat()
		if not (hrp and m) then return false end
		local p = m:GetPivot():PointToObjectSpace(hrp.Position)
		return math.abs(p.X) < 6 and math.abs(p.Z) < 12 and p.Y > -2 and p.Y < 12
	end

	-- เดินตรงเข้าหาจุด (jump = กระโดดข้ามช่องน้ำระหว่างท่ากับเรือ)
	local function MoveTowards(goal, reached, jump, seconds)
		local _, hum, hrp = Char()
		if not hum then return false end
		if reached(hrp) then return true end
		StopWalk()
		local jumpUntil = 0
		walkBind = "NSH_" .. HttpService:GenerateGUID(false):sub(1, 8)
		RunService:BindToRenderStep(walkBind, Enum.RenderPriority.Character.Value + 1, function()
			local d = flat(goal - hrp.Position)
			hum:Move(d.Magnitude > 1.2 and d.Unit or Vector3.zero, false)
			if os.clock() < jumpUntil then hum.Jump = true end
		end)
		local t0, i = os.clock(), 0
		while os.clock() - t0 < seconds and Hub.Running and not reached(hrp) do
			i += 1
			if jump and (i == 3 or hrp.Position.Y < 3) then jumpUntil = os.clock() + 0.2 end
			task.wait(0.2)
		end
		StopWalk()
		return reached(hrp)
	end

	local function Hop(goal, reached) return MoveTowards(goal, reached, true, 3.5) end

	local function firePrompt(prompt)
		if typeof(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		else
			prompt:InputHoldBegin()
			task.wait((prompt.HoldDuration or 0) + 0.1)
			prompt:InputHoldEnd()
		end
	end

	local function board()
		if seated() then return true end
		local _, hum, hrp = Char()
		local _, seat = Sail.boat()
		if not (hum and seat) then stop("ไม่พบเรือของคุณ (เรียกเรือก่อน)") return false end
		pcall(hum.UnequipTools, hum)
		task.wait(0.4)
		local function near(r) return (r.Position - seat.Position).Magnitude < 10.5 end
		if not near(hrp) then
			local land = landPoint()
			if not land then stop("เรือไม่อยู่ที่ท่า — เรียกเรือกลับท่าก่อน") return false end
			setStatus("เดินไปขึ้นเรือ...")
			PathTo(land, active)
			if not active() then return false end
			_, hum, hrp = Char()
			if not hrp then return false end
			if not near(hrp) then Hop(seat.Position, near) end
		end
		local prompt = seat:FindFirstChild("VehicleMountPrompt")
		if not (prompt and near(hrp)) then setStatus("ยังขึ้นเรือไม่ได้ ลองใหม่") task.wait(1.5) return false end
		firePrompt(prompt)
		task.wait(1.8)
		return seated()
	end

	local function standUp()
		local _, hum = Char()
		if not hum then return end
		Sail.release()
		Sail.speed = 0
		task.wait(1.5) -- รอเรือชะลอก่อนลุก
		hum.Sit = false
		hum.Jump = true
		task.wait(1.8)
	end

	local function drive(route, goal, radius, arrived)
		local first = 1
		local _, seat = Sail.boat()
		if seat then
			local pos = flat(seat.Position)
			for i, p in ipairs(route) do
				local after = route[i + 1] or goal
				if flat(after - pos).Magnitude + 40 < flat(after - p).Magnitude then first = i + 1 end
			end
		end
		Sail.speed = 0
		for i = first, #route do
			local ok, why = Sail.to(route[i], 60, active, nil, true)
			if not ok then return false, why end
		end
		return Sail.to(goal, radius, active, arrived)
	end

	-- ---------- เทียบท่า: เข้าขนานหลักผูกเรือช้าๆ จนเกมคล้องเชือกให้ (MoorBerth) ----------
	local function moored()
		local m = Sail.boat()
		return m ~= nil and typeof(m:GetAttribute("MoorBerth")) == "Vector3"
	end

	-- หลักผูกเรือหน้าแพตัวเอง + ทิศออกจากแพไปฝั่งน้ำ
	local function raftPost()
		local dock = dockPoint()
		if not dock then return nil end
		pcall(function() LocalPlayer:RequestStreamAroundAsync(dock, 5) end)
		local plot = PlotByOwner() or PlotFallback()
		if not plot then return nil end
		local a = plot:FindFirstChild("Post_MooringA", true)
		local b = plot:FindFirstChild("Post_MooringB", true)
		local post
		if a and b then post = flat((a.Position + b.Position) / 2)
		elseif a or b then post = flat((a or b).Position)
		else post = flat(dock) end
		local d = post - flat(plot:GetPivot().Position)
		local out = math.abs(d.X) >= math.abs(d.Z) and Vector3.new(math.sign(d.X), 0, 0) or Vector3.new(0, 0, math.sign(d.Z))
		return post, out
	end

	-- จุดตั้งลำก่อนเข้าเทียบ (เยื้องออกจากหลัก แล้วถอยไปตามแนวท่า)
	local function staging(post, out)
		local berth = post + out * 4.5
		local along = Vector3.new(-out.Z, 0, out.X)
		local _, seat = Sail.boat()
		local pos = seat and flat(seat.Position) or berth
		local params = overlapParams()
		local best, bestScore
		for _, sign in ipairs({ 1, -1 }) do
			local p = berth + along * (sign * 34) + out * 8
			local score = (p - pos).Magnitude
			-- แนวเข้าเทียบต้องเป็นน้ำโล่งตลอด (ฝั่งที่ติดตัวท่าจะดันค้าง)
			for _, t in ipairs({ 0, 0.25, 0.5, 0.75 }) do
				local q = p:Lerp(berth + out * 1.5, t)
				if Sail.blocked(q.X, q.Z, params, -6) then score += 10000 end
			end
			if not bestScore or score < bestScore then best, bestScore = p, score end
		end
		return best, berth
	end

	local function finalApproach(stage, berth)
		local dir = flat(berth - stage).Unit
		local prev, prevT, speed = nil, 0, 0
		local started = os.clock()
		local markPos, markT = nil, os.clock()
		while os.clock() - started < 20 and active() do
			local _, seat = Sail.boat()
			if not (seat and seated()) then break end
			if moored() then break end
			local pos = flat(seat.Position)
			local now = os.clock()
			if prev and now > prevT then speed = speed * 0.5 + (pos - prev).Magnitude / (now - prevT) * 0.5 end
			prev, prevT = pos, now
			local along = (pos - berth):Dot(dir) -- ติดลบ = ยังไม่ถึง
			if along > -2.5 then break end
			-- ดันติดอะไรอยู่ → ถอยออกแล้วให้ dockAt ตั้งลำใหม่
			if not markPos then markPos, markT = pos, os.clock() end
			if os.clock() - markT > 3 then
				if (pos - markPos).Magnitude < 2 then
					Sail.release()
					Sail.key(Enum.KeyCode.S, true)
					Sail.hold(3.5)
					break
				end
				markPos, markT = pos, os.clock()
			end
			local target = berth + dir * math.min(along + 12, 4)
			local look = flat(seat.CFrame.LookVector).Unit
			local to = target - pos
			to = to.Magnitude > 0.1 and to.Unit or look
			local err = math.atan2(Vector3.new(-look.Z, 0, look.X):Dot(to), look:Dot(to))
			local limit = math.clamp(-along * 0.5, 4, 14)
			Sail.key(Enum.KeyCode.W, speed < limit)
			Sail.key(Enum.KeyCode.S, speed > limit * 1.6)
			Sail.key(Enum.KeyCode.D, err > 0.1)
			Sail.key(Enum.KeyCode.A, err < -0.1)
			Sail.sync()
			task.wait(0.08)
		end
		Sail.release()
		-- เบรกให้นิ่ง แล้วรอเกมคล้องเชือก (ต้องแทบหยุดนิ่งข้างหลัก ~3 วิ)
		local m = Sail.boat()
		if m and not moored() then
			local t0 = os.clock()
			while os.clock() - t0 < 2.5 and (tonumber(m:GetAttribute("Speed")) or 0) > 2.5 and seated() do
				Sail.key(Enum.KeyCode.S, true)
				task.wait(0.1)
				Sail.sync()
			end
			Sail.release()
		end
		local t0 = os.clock()
		while not moored() and os.clock() - t0 < 5 and active() do task.wait(0.2) end
		Sail.speed = 0
		return moored()
	end

	-- ขับตาม route → ตั้งลำ → เข้าเทียบ (พลาดลองใหม่ได้ 3 รอบ)
	local function dockAt(route, post, out, fixedStage)
		for attempt = 1, 3 do
			local stage, berth = staging(post, out)
			stage = fixedStage or stage
			local ok, why = drive(attempt == 1 and route or {}, stage, 9)
			if not ok then return false, why end
			setStatus("กำลังเข้าเทียบท่า... (รอบ " .. attempt .. ")")
			if finalApproach(stage, berth) then return true end
			local _, seat = Sail.boat()
			-- จอดชิดหลักแล้วแต่ยังไม่ผูก → ลุกจากคนขับแล้วรออีกนิด
			if seat and flat(seat.Position - post).Magnitude < 13 then
				standUp()
				local t0 = os.clock()
				while not moored() and os.clock() - t0 < 6 and active() do task.wait(0.3) end
				if moored() then return true end
				if not board() then return false, "ขึ้นเรือไม่ได้" end
			end
			if not active() then return false, "หยุด" end
		end
		return false, "เข้าเทียบไม่สำเร็จ"
	end

	-- ร่องน้ำนอกแนวแพ: แพฝั่งตะวันตกหันออก -X ฝั่งตะวันออกหันออก +X (ห้ามคิดว่าเป็นฝั่งเดียว)
	local function channelX()
		local dock = dockPoint()
		if not dock then return 119 end
		return dock.X < 0 and -119 or 119
	end

	-- ---------- ลังปลาบนเรือ ----------
	local function crateInfo()
		local m = Sail.boat()
		if not m then return 0, 0 end
		return tonumber(m:GetAttribute("CrateFish")) or 0, tonumber(m:GetAttribute("CrateCap")) or 0
	end

	local function cratePos()
		local m = Sail.boat()
		local crate = m and m:FindFirstChild("BoatCrate", true)
		if not crate then return nil end
		return crate:IsA("Model") and crate:GetPivot().Position or crate.Position
	end

	local function walkToCrate(range, extraCheck)
		local goal = cratePos()
		if not goal then return false end
		return MoveTowards(goal, function(r)
			return flat(r.Position - goal).Magnitude < range or (extraCheck ~= nil and extraCheck())
		end, false, 3)
	end

	-- เทถังลงลังบนเรือ: ถือถังเข้าใกล้ลังจนเกมตั้ง BucketPourTarget = "crate" แล้ว FishBucket "Pour"
	local function pourToCrate()
		local c, hum = Char()
		if not c then return false end
		local bucket = c:FindFirstChild("Fish bucket") or LocalPlayer.Backpack:FindFirstChild("Fish bucket")
		if not bucket then return false end
		if bucket.Parent ~= c then pcall(hum.EquipTool, hum, bucket) sleep(0.4, 0.7) end
		setStatus("เทปลาจากถังลงลังบนเรือ...")
		local function ready() return LocalPlayer:GetAttribute("BucketPourTarget") == "crate" end
		for _, range in ipairs({ 3.5, 2 }) do
			walkToCrate(range, ready)
			local t0 = os.clock()
			while not ready() and os.clock() - t0 < 1.5 do task.wait(0.1) end
			if ready() then break end
		end
		if not ready() then return false end
		local before = crateInfo()
		SellGap()
		local res = Invoke("FishBucket", "Pour")
		task.wait(1.8)
		if (type(res) == "table" and res.ok) or crateInfo() > before then return true end
		setStatus("เทลงลังไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return false
	end

	local function carryingCrate()
		local c = Char()
		return c ~= nil and c:FindFirstChild("CarriedCrate") ~= nil
	end

	-- ยกลังออกจากเรือ (เรือต้องจอดอยู่ และตัวอยู่บนดาดฟ้า)
	local function liftCrate()
		local _, hum = Char()
		if not hum then return false end
		if seated() then standUp() end
		pcall(hum.UnequipTools, hum)
		if not onBoat() then
			local _, seat = Sail.boat()
			local land = landPoint()
			if not (seat and land) then return false end
			PathTo(land, active)
			Hop(seat.Position, function() return onBoat() end)
		end
		setStatus("ยกลังปลาจากเรือ...")
		walkToCrate(3.5)
		task.wait(0.4)
		SellGap()
		local res = Invoke("BoatCrate", "Lift", 1)
		task.wait(1)
		if not carryingCrate() then
			SellGap()
			res = Invoke("BoatCrate", "Lift")
			task.wait(1)
		end
		if carryingCrate() then return true end
		setStatus("ยกลังไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return false
	end

	local function toLand()
		local _, _, hrp = Char()
		local land = landPoint()
		if hrp and land and onBoat() then
			Hop(land, function(r) return not onBoat() and flat(r.Position - land).Magnitude < 5 end)
		end
	end

	-- ขายทีเดียวทุกอย่างที่ถือ/แบกอยู่ (ถัง + ในมือ + ลังที่แบก) ผ่าน FishFlow "SellAll" · ไม่ขายถุงปู
	local function sellAllAtMarket()
		for _ = 1, 4 do
			if not active() then return false end
			local point = NearestFishBuyer()
			local _, _, hrp = Char()
			if not (point and hrp) then return false end
			if flat(point - hrp.Position).Magnitude > 32 then
				setStatus("เดินไปขายปลาที่แพปลา...")
				WalkNear(point, 20, active)
			end
			_, _, hrp = Char()
			if hrp and flat(point - hrp.Position).Magnitude <= 36 then
				sleep(0.4, 0.8)
				SellGap()
				local quote = Invoke("FishFlow", "SellQuote")
				local ids = {}
				if type(quote) == "table" and quote.ok and type(quote.data) == "table" then
					for _, src in ipairs(quote.data.sources or {}) do
						if src.kind ~= "crab" then
							for _, item in ipairs(src.items or {}) do
								if item.refuse == nil and item.id ~= nil then ids[#ids + 1] = item.id end
							end
						end
					end
				end
				if #ids > 0 then
					sleep(0.8, 1.3)
					SellGap()
					local res = Invoke("FishFlow", "SellAll", ids, {})
					if type(res) == "table" and res.ok then
						local data = type(res.data) == "table" and res.data or {}
						local amount = tonumber(data.money) or 0
						Hub.Stats.Sold += #(data.soldIds or ids)
						Hub.Stats.Earned += amount
						setStatus("ขายแล้ว +" .. tostring(math.floor(amount)))
						return true
					end
					setStatus("ขายไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
				elseif select(2, BucketFull()) > 0 then
					return SellBucket()
				else
					return false
				end
				sleep(1.2, 1.8)
			end
		end
		return false
	end

	-- ปลาใหญ่ที่ผูกข้างเรือ: แก้เชือกทีละตัว → ถือไปขาย
	local function tiedCount()
		local m = Sail.boat()
		return m and tonumber(m:GetAttribute("CrateTiedCount")) or 0
	end

	local function sellTied()
		for _ = 1, 8 do
			if tiedCount() <= 0 or not active() then break end
			local m, seat = Sail.boat()
			local _, hum = Char()
			if not (m and seat and hum) then break end
			pcall(hum.UnequipTools, hum)
			if not onBoat() then
				local land = landPoint()
				if not land then break end
				PathTo(land, active)
				Hop(seat.Position, function() return onBoat() end)
			end
			walkToCrate(3.5)
			local fishId
			local folder = m:FindFirstChild("TiedFish")
			for _, v in ipairs(folder and folder:GetChildren() or {}) do
				if v:GetAttribute("FishId") and v:GetAttribute("OwnerId") == LocalPlayer.UserId then fishId = tostring(v:GetAttribute("FishId")) break end
			end
			setStatus("แก้เชือกปลาใหญ่ข้างเรือ...")
			SellGap()
			local res = Invoke("BoatCrate", "Untie", fishId)
			task.wait(1.2)
			local c = Char()
			if not (c and c:FindFirstChild("HeldFish")) then
				setStatus("แก้เชือกไม่ได้: " .. tostring(type(res) == "table" and res.key or "?"))
				break
			end
			toLand()
			if not sellAllAtMarket() then break end
			task.wait(1.5)
		end
		return tiedCount() <= 0
	end

	-- กลับถึงท่าแล้ว: เทกระชัง (ถ้าเปิด) → ยกลัง → ขายที่แพปลา
	local function unload()
		if seated() then standUp() end
		if Hub.Toggles.CageMode and select(2, BucketFull()) > 0 and not carryingCrate() then
			toLand()
			PourToCage()
		end
		local fish = crateInfo()
		if fish > 0 and not carryingCrate() then
			if not liftCrate() then return stop("ยกลังปลาไม่ได้ — ยกเองแล้วเปิดใหม่") end
		end
		toLand()
		local c = Char()
		local hasLoad = carryingCrate() or select(2, BucketFull()) > 0 or (c ~= nil and c:FindFirstChild("HeldFish") ~= nil)
		if hasLoad then
			if not sellAllAtMarket() then
				if active() then stop("ขายปลาไม่สำเร็จ — เช็คที่แพปลา") end
				return
			end
			task.wait(2)
			if carryingCrate() then return stop("ยังแบกลังอยู่ (มีปลาที่ขายไม่ได้) — จัดการเองก่อน") end
		end
		if not sellTied() then
			if active() then stop("ปลาผูกข้างเรือยังขายไม่ได้ — จัดการเองแล้วเปิดใหม่") end
			return
		end
		returning = false
	end

	-- ---------- น้ำมัน ----------
	local function fuelState()
		local m = Sail.boat()
		return m and tonumber(m:GetAttribute("Fuel")), m and tonumber(m:GetAttribute("FuelCapacity"))
	end

	local function departFuel(info)
		local _, cap = fuelState()
		local need = info.fuel
		if Hub.Toggles.AutoRefuel then need = math.max(need, Hub.Settings.RefuelAt or 8) end
		return cap and math.min(need, cap - 0.5) or need
	end

	-- ขับไปจอดหน้าปั๊ม → หยิบสายที่ปั๊ม → กลับขึ้นดาดฟ้า → กด Refuel ที่ฝาถัง → รอจนเต็ม
	local function refuel()
		local m, seat = Sail.boat()
		if not (m and seat) then return stop("ไม่พบเรือของคุณ") end
		local pump, bestD
		for _, p in ipairs(PUMPS) do
			local d = flat(seat.Position - p.water).Magnitude
			if not bestD or d < bestD then pump, bestD = p, d end
		end
		if bestD > 12 then
			if not board() then return end
			setStatus("น้ำมันใกล้หมด — ขับไปเติมที่ปั๊ม...")
			local route = {}
			local _, helm = Sail.boat()
			if helm and helm.Position.X < 40 then
				local x = math.min(helm.Position.X, -60)
				if atDock() then x = channelX() route[#route + 1] = Vector3.new(x, 0, helm.Position.Z) end
				route[#route + 1] = Vector3.new(x, 0, -80)
				route[#route + 1] = Vector3.new(0, 0, -80)
			end
			local ok, why = dockAt(route, pump.post, Vector3.new(1, 0, 0), pump.stage)
			if not ok then
				if active() then stop("ไปปั๊มน้ำมันไม่สำเร็จ: " .. tostring(why)) end
				return
			end
		end
		if seated() then standUp() end
		local _, hum, hrp = Char()
		if not hum then return end
		pcall(hum.UnequipTools, hum)
		if onBoat() then Hop(pump.pier, function(r) return not onBoat() and flat(r.Position - pump.pier).Magnitude < 5 end) end
		if not active() then return end
		setStatus("หยิบสายน้ำมัน...")
		pcall(function() LocalPlayer:RequestStreamAroundAsync(pump.hose, 3) end)
		WalkNear(pump.hose, 4.5, active)
		_, _, hrp = Char()
		if not hrp then return end
		local hosePrompt, hoseD
		for _, h in ipairs(CollectionService:GetTagged("FuelPump")) do
			local p = h:FindFirstChild("HosePrompt", true)
			local at = p and p.Parent
			local pos = at and (at:IsA("Attachment") and at.WorldPosition or (at:IsA("BasePart") and at.Position))
			if pos and p.Enabled then
				local d = (pos - hrp.Position).Magnitude
				if d <= 8.5 and (not hoseD or d < hoseD) then hosePrompt, hoseD = p, d end
			end
		end
		if not hosePrompt then return stop("หยิบสายน้ำมันไม่ได้ — เติมเองแล้วเปิดใหม่") end
		firePrompt(hosePrompt)
		task.wait(1.2)
		local prompt = m:FindFirstChild("RefuelPrompt", true)
		local cap = prompt and prompt.Parent
		if not (cap and cap:IsA("Attachment")) then return stop("ไม่พบฝาถังน้ำมันบนเรือ") end
		Hop(cap.WorldPosition, function(r) return onBoat() and (r.Position - cap.WorldPosition).Magnitude < 6 end)
		MoveTowards(cap.WorldPosition, function(r) return (r.Position - cap.WorldPosition).Magnitude < 5 end, false, 2)
		local t0 = os.clock()
		while not prompt.Enabled and os.clock() - t0 < 4 do task.wait(0.2) end
		if not prompt.Enabled then return stop("กดเติมน้ำมันไม่ได้ — เติมเองแล้วเปิดใหม่") end
		local start = fuelState() or 0
		setStatus("กำลังเติมน้ำมัน...")
		firePrompt(prompt)
		local last, lastChange = start, os.clock()
		t0 = os.clock()
		while active() and os.clock() - t0 < 90 do
			task.wait(0.5)
			local fuel, tank = fuelState()
			if not fuel then break end
			if tank and fuel >= tank - 0.05 then break end
			if fuel > last + 0.01 then last, lastChange = fuel, os.clock() end
			if os.clock() - lastChange > 7 then break end
		end
		local fuel = fuelState() or 0
		if fuel <= start + 0.1 then return stop("เติมน้ำมันไม่เข้า (เงินไม่พอ?) — เช็คที่ปั๊ม") end
		setStatus(string.format("เติมน้ำมันแล้ว %.1f ลิตร", fuel))
		task.wait(1)
	end

	-- ---------- ลูปหลัก ----------
	local function goOut(id, info)
		local _, seat = Sail.boat()
		if seat and atDock() then Hub.Berth = flat(seat.Position) end
		if not board() then return end
		setStatus("ขับเรือไป" .. info.name .. "...")
		local route = {}
		local _, helm = Sail.boat()
		if helm and atDock() then route[#route + 1] = Vector3.new(channelX(), 0, helm.Position.Z) end
		route[#route + 1] = Vector3.new(channelX(), 0, -90)
		for _, p in ipairs(info.via) do route[#route + 1] = p end
		local arrived = nil
		if id ~= "OpenSea" then
			arrived = function() return LocalPlayer:GetAttribute("SeaZone") == id end
		end
		local ok, why = drive(route, info.goal, info.radius, arrived)
		if ok then standUp() elseif active() then stop("ไปเกาะไม่สำเร็จ: " .. tostring(why)) end
	end

	local function goHome(info)
		if not board() then return end
		setStatus("ขับเรือกลับแพ...")
		local dock = dockPoint()
		if dock then pcall(function() LocalPlayer:RequestStreamAroundAsync(dock, 5) end) end
		local route = {}
		for i = #info.via, 1, -1 do route[#route + 1] = info.via[i] end
		local post, out = raftPost()
		if not post then return stop("หาหลักผูกเรือหน้าแพไม่เจอ") end
		route[#route + 1] = Vector3.new(channelX(), 0, -90)
		route[#route + 1] = Vector3.new(channelX(), 0, post.Z)
		local ok, why = dockAt(route, post, out)
		if not ok then
			if active() then stop("กลับแพไม่สำเร็จ: " .. tostring(why)) end
			return
		end
		local _, seat = Sail.boat()
		if seat then Hub.Berth = flat(seat.Position) end
		if seated() then standUp() end
	end

	function Island.once()
		local id = Hub.Settings.Island
		local info = ISLANDS[id]
		if not info then return stop("ยังไม่ได้เลือกเกาะ") end
		if BeingArrested() then Sail.release() return sleep(1) end
		local c = Char()
		if not c then return sleep(1) end
		local m, seat = Sail.boat()
		if not (m and seat) then return stop("ไม่พบเรือของคุณ (เรียกเรือก่อน)") end
		local zone = LocalPlayer:GetAttribute("SeaZone")
		local held = c:FindFirstChild("HeldFish")
		local fuel = fuelState()
		local full = BucketFull()
		local crate, crateCap = crateInfo()

		if Hub.ForceReturn then returning, Hub.ForceReturn = true, false end
		if carryingCrate() then
			if not atDock() then return stop("แบกลังอยู่กลางทะเล — วางลังลงเรือก่อนแล้วเปิดใหม่") end
			returning = true
		end
		-- ถังเต็ม → คัดตัวถูกทิ้งก่อน ค่อยเทลงลัง/กลับ
		if full and not held and not returning and zone == id and onBoat() and not seated() and Cull.bucket() > 0 then return end
		-- ถังเต็มและลังเต็มครบทั้งสอง → กลับ
		if full and crate >= crateCap then returning = true end

		if returning then
			if atDock() and (moored() or not seated()) then return unload() end
			return goHome(info)
		end

		if zone ~= id then
			local _, cap = fuelState()
			if fuel and fuel < departFuel(info) then
				if Hub.Toggles.AutoRefuel and cap then return refuel() end
				return stop(string.format("น้ำมันเหลือ %.1f ลิตร (ต้องมี %d) — เติมก่อน", fuel, info.fuel))
			end
			return goOut(id, info)
		end

		-- อยู่ที่เกาะแล้ว: เหลือน้ำมันแค่พอกลับ → กลับก่อน
		if fuel and fuel < info.fuel * 0.55 then
			setStatus("น้ำมันใกล้หมด — กลับก่อน")
			returning = true
			return
		end
		if seated() then return standUp() end
		if not onBoat() then return stop("ไม่ได้อยู่บนเรือแล้ว — หยุดโหมดเกาะ") end

		if held then
			-- ตัวใหญ่/ถังเต็มจะค้างในมือ → ปล่อยได้เลยถ้าราคาถูก
			if (held:GetAttribute("BucketOk") ~= true or full) and Cull.held() then return end
			if held:GetAttribute("BucketOk") == true and not full then
				StoreHeldFish()
				return sleep(0.3, 0.6)
			end
			-- ปลาใหญ่ลงถังไม่ได้ / ถังเต็ม → ใส่ลังบนเรือ (ตัวใหญ่ผูกข้างเรือ)
			setStatus("เก็บปลาขึ้นลังบนเรือ...")
			SellGap()
			local res = Invoke("BoatCrate", "Put")
			task.wait(1)
			if not (type(res) == "table" and res.ok) then returning = true end
			return
		end
		if full then
			if not pourToCrate() then
				Hub.PourFails = (Hub.PourFails or 0) + 1
				if Hub.PourFails >= 3 then Hub.PourFails, returning = 0, true end
				return sleep(1, 1.5)
			end
			Hub.PourFails = 0
			return
		end
		return FishOnce()
	end

	function Island.reset() returning, Hub.PourFails = false, 0 end
	function Island.release() if Sail then Sail.release() end end
	function Island.name()
		local i = ISLANDS[Hub.Settings.Island]
		return i and i.name or "-"
	end
end

task.spawn(function()
	while Hub.Running do
		if Cull.request then Cull.now() end -- ทำคั่นระหว่างรอบ ไม่ชนกับออโต้ตกปลา
		local job = (Hub.Toggles.AutoDurian and DurianOnce) or (Hub.Toggles.AutoTap and TapOnce) or (Hub.Toggles.AutoIsland and Island.once) or (Hub.Toggles.AutoFish and FishOnce)
		if job then
			local ok, err = pcall(job)
			if not ok then setStatus("Error: " .. tostring(err):sub(1, 60)) StopWalk() task.wait(2) end
		else
			task.wait(0.3)
		end
	end
end)

-- ==============================================================
-- 🎁 AUTO CLAIM / RAFT UPGRADE / REBIRTH / CAGE FEED
-- ==============================================================
local lastMiscCall = 0
local function MiscInvoke(name, ...)
	local w = 1.25 - (os.clock() - lastMiscCall)
	if w > 0 then task.wait(w) end
	lastMiscCall = os.clock()
	return Invoke(name, ...)
end

local claimOff = {}
local function AutoClaimTick()
	-- รางวัลรายวัน: login + เวลาเล่น
	if not claimOff.daily then
		local d = MiscInvoke("DailyAction", "Get")
		local data = type(d) == "table" and d.data
		if type(d) == "table" and d.key == "LIVE_OFF" then claimOff.daily = true end
		if type(data) == "table" then
			if type(data.login) == "table" and data.login.claimedToday == false and (tonumber(data.login.price) or 0) == 0 then
				local r = MiscInvoke("DailyAction", "Claim")
				if type(r) == "table" and r.ok then setStatus("รับรางวัลรายวันแล้ว") end
			end
			if type(data.play) == "table" and data.play.ready == true then
				local r = MiscInvoke("DailyAction", "ClaimPlay")
				if type(r) == "table" and r.ok then setStatus("รับรางวัลเวลาเล่นแล้ว") end
			end
		end
	end
	-- เควส
	if not claimOff.quest then
		local q = MiscInvoke("QuestAction", "Get")
		local data = type(q) == "table" and q.data
		if type(data) == "table" then
			local function claim(id)
				local r = MiscInvoke("QuestAction", "Claim", id)
				if type(r) == "table" and r.key == "LIVE_OFF" then claimOff.quest = true end
				if type(r) == "table" and r.ok then setStatus("รับรางวัลเควส: " .. tostring(id)) end
				return claimOff.quest
			end
			for _, it in ipairs(type(data.list) == "table" and data.list or {}) do
				if type(it) == "table" and it.done and not it.claimed then
					if claim(it.id) then break end
				end
			end
			if not claimOff.quest and type(data.bonus) == "table" and data.bonus.ready and not data.bonus.claimed then claim("bonus") end
			if not claimOff.quest and type(data.week) == "table" and data.week.done and not data.week.claimed then claim("week") end
		end
	end
end

local function AutoUpgradeTick()
	if LocalPlayer:GetAttribute("RaftUpgradeReady") ~= true then return end
	local st = Invoke("GetState")
	local data = type(st) == "table" and st.data
	if type(data) ~= "table" then return end
	local cost, money = tonumber(data.nextCost), tonumber(data.money) or 0
	if cost and money - cost >= (Hub.Settings.UpgradeReserve or 0) then
		local r = MiscInvoke("UpgradeRaft")
		if type(r) == "table" and r.ok then setStatus("อัปเกรดแพแล้ว (Lv." .. tostring(LocalPlayer:GetAttribute("RaftLevel")) .. ")") end
	end
end

local function AutoRebirthTick()
	local s = MiscInvoke("Rebirth", "State")
	local data = type(s) == "table" and s.data
	if type(data) == "table" and data.ready == true and data.enabled ~= false then
		local r = MiscInvoke("Rebirth", "Do", data.n)
		if type(r) == "table" and r.ok then setStatus("จุติ (Rebirth) สำเร็จ") end
	end
end

local function AutoFeedTick()
	if (tonumber(LocalPlayer:GetAttribute("FeedScoops")) or 0) <= 0 then return end
	local st = Invoke("GetState")
	local cages = type(st) == "table" and type(st.data) == "table" and st.data.cages
	if type(cages) ~= "table" then return end
	for i, cg in ipairs(cages) do
		if type(cg) == "table" and (tonumber(cg.used) or 0) > 0 then
			local r = MiscInvoke("FeedCage", LocalPlayer:GetAttribute("PlotIndex"), i)
			if type(r) == "table" and r.ok then setStatus("ให้อาหารกระชัง #" .. i) end
		end
	end
end

task.spawn(function()
	local nextClaim, nextUp, nextReb, nextFeed = 0, 0, 0, 0
	while Hub.Running do
		local now = os.clock()
		if Hub.Toggles.AutoClaim and now >= nextClaim then nextClaim = now + 60 pcall(AutoClaimTick) end
		if Hub.Toggles.AutoUpgradeRaft and now >= nextUp then nextUp = now + 20 pcall(AutoUpgradeTick) end
		if Hub.Toggles.AutoRebirth and now >= nextReb then nextReb = now + 120 pcall(AutoRebirthTick) end
		if Hub.Toggles.AutoFeed and now >= nextFeed then nextFeed = now + 90 pcall(AutoFeedTick) end
		task.wait(1)
	end
end)

-- ==============================================================
-- 👁️ ESP (Highlight + Billboard ใน gethui() — ไม่แตะ PlayerGui)
-- ==============================================================
local espRoot = Instance.new("Folder")
espRoot.Name = HttpService:GenerateGUID(false):sub(1, 10)
pcall(function()
	espRoot.Parent = (typeof(gethui) == "function" and gethui()) or (typeof(cloneref) == "function" and cloneref(game:GetService("CoreGui"))) or game:GetService("CoreGui")
end)
local espItems = {} -- [Instance] = {hl, bb, lbl}

local function espPart(obj)
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end

local function espMake(obj, color)
	local part = espPart(obj)
	if not part then return nil end
	local hl = nil
	if not IS_TOUCH then -- Highlight กินเครื่องมาก มือถือใช้แค่ป้ายชื่อ
		hl = Instance.new("Highlight")
		hl.Adornee = obj
		hl.FillColor = color
		hl.FillTransparency = 0.7
		hl.OutlineColor = color
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = espRoot
	end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = part
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(180, 34)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.MaxDistance = 2000
	bb.Parent = espRoot
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextStrokeTransparency = 0.4
	lbl.TextColor3 = color
	lbl.Parent = bb
	return { hl = hl, bb = bb, lbl = lbl, part = part }
end

local function espClear(obj)
	local e = espItems[obj]
	if e then pcall(function() if e.hl then e.hl:Destroy() end e.bb:Destroy() end) espItems[obj] = nil end
end

local function espTargets()
	local list = {}
	local function add(obj, color, text) list[#list + 1] = { obj = obj, color = color, text = text } end
	if Hub.Toggles.EspPolice then
		for _, fname in ipairs({ "PoliceNPCs", "MarinePoliceNPCs" }) do
			local f = Workspace:FindFirstChild(fname)
			if f then for _, m in ipairs(f:GetChildren()) do add(m, Color3.fromRGB(70, 140, 255), "👮 ตำรวจ NPC") end end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character and p:GetAttribute("PoliceOnDuty") == true then
				add(p.Character, Color3.fromRGB(40, 110, 255), "👮 " .. p.DisplayName)
			end
		end
	end
	if Hub.Toggles.EspPlayers then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character and p:GetAttribute("PoliceOnDuty") ~= true then
				local stars = tonumber(p:GetAttribute("WantedStars")) or 0
				add(p.Character, stars > 0 and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(255, 255, 255), p.DisplayName .. (stars > 0 and (" ★" .. stars) or ""))
			end
		end
	end
	if Hub.Toggles.EspFruit then
		local f = Workspace:FindFirstChild("OrchardDropped")
		if f then
			for _, m in ipairs(f:GetChildren()) do
				local mut = m:GetAttribute("Mutation")
				add(m, (mut and mut ~= "Normal") and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(120, 230, 120),
					"🍈 " .. tostring(m:GetAttribute("TreeType") or "ผลไม้") .. ((mut and mut ~= "Normal") and (" [" .. mut .. "]") or ""))
			end
		end
	end
	if Hub.Toggles.EspTraps then
		local f = Workspace:FindFirstChild("CrabTraps")
		if f then
			for _, m in ipairs(f:GetChildren()) do
				local mine = m:GetAttribute("OwnerUserId") == LocalPlayer.UserId
				add(m, mine and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(255, 140, 60),
					"🦀 " .. (mine and "กับดักเรา" or "กับดัก") .. " (" .. tostring(m:GetAttribute("Items") or 0) .. ")")
			end
		end
	end
	return list
end

task.spawn(function()
	while Hub.Running do
		pcall(function()
			local _, _, hrp = Char()
			local want = {}
			local range = Hub.Settings.EspRange or 600
			for _, t in ipairs(espTargets()) do
				local part = espPart(t.obj)
				if part and part.Parent then
					local d = hrp and (part.Position - hrp.Position).Magnitude or 0
					if d <= range then
						want[t.obj] = true
						local e = espItems[t.obj]
						if not e then e = espMake(t.obj, t.color) espItems[t.obj] = e end
						if e then
							e.lbl.Text = string.format("%s\n%dm", t.text, math.floor(d))
							e.lbl.TextColor3 = t.color
							if e.hl then e.hl.FillColor = t.color end
						end
					end
				end
			end
			for obj in pairs(espItems) do
				if not want[obj] or not obj.Parent then espClear(obj) end
			end
		end)
		task.wait(IS_TOUCH and 1.25 or 0.75)
	end
	for obj in pairs(espItems) do espClear(obj) end
	pcall(function() espRoot:Destroy() end)
end)

-- Anti-AFK (Idled → VirtualUser) — ไม่แตะ _G/hook
AddConn(LocalPlayer.Idled:Connect(function()
	if Hub.Toggles.AntiAfk and VirtualUser then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end))

-- ==============================================================
-- 🤼 มินิเกมดิ้นกุญแจมือ (CuffTug "pull"): กดตอนขีดอยู่ในช่องเขียว โดน 2 ครั้งหลุด
--     อ่านตำแหน่งขีด/ช่องเขียวจาก UI ของเกม แล้วส่งอินพุตเหมือนคนกด (ไม่ยิง remote เอง)
-- ==============================================================
local Struggle = { bar = nil, zoneAt = nil, readyAt = 0, aim = 0, lastPress = -10 }

-- ตัดสินใจกดจากค่า 0..1 บนแถบ: เจอช่องใหม่ต้องหน่วงแบบคนก่อน แล้วกดเมื่อขีดผ่านจุดเล็งในช่อง
function Struggle.decide(now, needle, centre, half)
	if not Struggle.zoneAt or math.abs(centre - Struggle.zoneAt) > 0.01 then
		Struggle.zoneAt = centre
		Struggle.readyAt = now + 0.2 + math.random() * 0.25
		Struggle.aim = (math.random() * 2 - 1) * 0.35
	end
	if now < Struggle.readyAt or now - Struggle.lastPress < 0.55 then return false end
	if math.abs(needle - (centre + Struggle.aim * half)) > half * 0.4 then return false end
	Struggle.lastPress = now
	return true
end

function Struggle.find()
	local b = Struggle.bar
	if b and b.sweep.Parent and b.zone.Parent then return b end
	Struggle.bar = nil
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	local ui = pg and pg:FindFirstChild("NS_UI")
	if not ui then return nil end
	for _, d in ipairs(ui:GetDescendants()) do
		if d.Name == "Sweep" and d.Parent and d.Parent:FindFirstChild("Zone") then
			Struggle.bar = { sweep = d, zone = d.Parent.Zone, track = d.Parent, ui = ui }
			return Struggle.bar
		end
	end
	return nil
end

function Struggle.press(bar)
	local vim = SafeGetService("VirtualInputManager")
	local function click(x, y)
		if not (vim and pcall(vim.SendMouseButtonEvent, vim, x, y, 0, true, game, 0)) then return false end
		task.delay(0.05, function() pcall(vim.SendMouseButtonEvent, vim, x, y, 0, false, game, 0) end)
		return true
	end
	local button = bar.ui:FindFirstChild("Pull", true)
	if button and button:IsA("TextButton") then -- มือถือ: ปุ่ม "ดิ้น!"
		local p = button.AbsolutePosition + button.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()
		-- สำรอง: ปุ่มของเกมฟัง InputBegan และอ่านแค่ UserInputType
		if not click(p.X, p.Y) and typeof(firesignal) == "function" then
			pcall(firesignal, button.InputBegan, { UserInputType = Enum.UserInputType.Touch })
		end
		return
	end
	-- PC: Space + คลิกพื้นที่ว่างขวาจอ (เกมกันกดซ้ำเอง 0.45 วิ จึงนับครั้งเดียว)
	if vim and pcall(vim.SendKeyEvent, vim, true, Enum.KeyCode.Space, false, game) then
		task.delay(0.05, function() pcall(vim.SendKeyEvent, vim, false, Enum.KeyCode.Space, false, game) end)
	elseif typeof(keypress) == "function" then
		keypress(0x20)
		task.delay(0.05, function() keyrelease(0x20) end)
	end
	local view = Workspace.CurrentCamera.ViewportSize
	click(view.X * 0.93, view.Y * 0.45)
end

-- Heartbeat: ค่าที่เห็นตอนนี้คือค่าที่เกมใช้ตัดสินเมื่ออินพุตเข้าเฟรมถัดไป
AddConn(RunService.Heartbeat:Connect(function()
	if not (Hub.Toggles.AutoStruggle and LocalPlayer:GetAttribute("CuffTugRole") == "thief"
		and LocalPlayer:GetAttribute("CuffTugGame") == "pull" and LocalPlayer:GetAttribute("CuffTugResult") == nil) then
		Struggle.zoneAt = nil
		return
	end
	local bar = Struggle.find()
	if not bar then return end
	local width = bar.track.AbsoluteSize.X
	if width <= 0 then return end
	local left = bar.track.AbsolutePosition.X
	local needle = (bar.sweep.AbsolutePosition.X + bar.sweep.AbsoluteSize.X / 2 - left) / width
	local centre = (bar.zone.AbsolutePosition.X + bar.zone.AbsoluteSize.X / 2 - left) / width
	if Struggle.decide(os.clock(), needle, centre, bar.zone.AbsoluteSize.X / width / 2) then
		setStatus("ดิ้นกุญแจมือ...")
		pcall(Struggle.press, bar)
	end
end))

AddConn(LocalPlayer:GetAttributeChangedSignal("CuffTugRole"):Connect(function()
	if LocalPlayer:GetAttribute("CuffTugRole") then StopWalk() end
end))
AddConn(LocalPlayer:GetAttributeChangedSignal("CuffTugResult"):Connect(function()
	local result = LocalPlayer:GetAttribute("CuffTugResult")
	if result == "thief" then setStatus("ดิ้นหลุดแล้ว!") elseif result == "officer" then setStatus("ดิ้นไม่หลุด โดนจับ") end
end))

-- ==============================================================
-- 🎨 LOAD VANTIXUI6 (gethui → CoreGui, ไม่แตะ PlayerGui)
-- ==============================================================
local function UniversalHttpGet(u)
	local ok, res = pcall(function() return game:HttpGet(u) end)
	if ok and type(res) == "string" and #res > 5000 then return res end
	local req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or (syn and syn.request)
	if req then
		local okR, resp = pcall(req, { Url = u, Method = "GET" })
		if okR and type(resp) == "table" and type(resp.Body) == "string" then return resp.Body end
	end
	return nil
end

-- ==============================================================
-- 🧭 วาร์ป: ตัวเปล่า (บินลอยฟ้า) / ยานพาหนะ (ย้ายทั้งคัน)
--    ค่าอิงผลเทสจริง 2026-12-01: ตัวเปล่าบินสูง 60 ที่ 45 studs/วิ ผ่าน 700 studs
--    มอไซค์วาร์ปครั้งเดียวผ่านถึง 495, โดนดึงที่ 526 → แบ่งช่วงละ ≤ 400
--    ยังไม่ได้เทส: วาร์ปมอไซค์ต่อหลายช่วง, วาร์ปเรือ
-- ==============================================================
local Warp = { Busy = false, Cancel = false }
do
	local ALT, FLY_SPEED, HOP, HOP_REST = 60, 45, 400, 10

	-- land = จุดยืนบนบก, water = จุดจอดเรือ
	Warp.POINTS = {
		{ group = "หมู่บ้าน & ท่าเรือ", list = {
			{ name = "แพของฉัน", home = true },
			{ name = "ตลาดปลา (หมู่บ้าน)", land = Vector3.new(-24, 6, -30) },
			{ name = "ตลาดปลา (ท่าเรือ 2)", land = Vector3.new(394, 6, -25) },
			{ name = "ท่าเรือ 2", land = Vector3.new(433, 6, -8), water = Vector3.new(463, 0, -20) },
			{ name = "ปั๊มน้ำมันท่าเรือ", land = Vector3.new(443, 6, -22) },
		} },
		{ group = "ร้านค้า & บริการ", list = {
			{ name = "ย่านร้านค้า", land = Vector3.new(83, 10, 612) },
			{ name = "ร้านเหยื่อ", land = Vector3.new(-45, 10, 540) },
			{ name = "ปั๊มน้ำมันรถ", land = Vector3.new(-179, 10, 606) },
			{ name = "อู่มอเตอร์ไซค์", land = Vector3.new(-333, 10, 488) },
			{ name = "ร้านเรือ", land = Vector3.new(-307, 6, 412) },
			{ name = "สถานีตำรวจ", land = Vector3.new(300, 10, 532) },
		} },
		{ group = "สวน & งาน", list = {
			{ name = "สวนยาง (โต๊ะรับงาน)", land = Vector3.new(352, 10, 642) },
			{ name = "สวนทุเรียน", land = Vector3.new(280, 10, 1000) },
			{ name = "สวนปาล์ม", land = Vector3.new(-25, 10, 836) },
			{ name = "สวนมะพร้าว", land = Vector3.new(-169, 10, 691) },
		} },
		{ group = "เกาะ & ทะเล (ข้ามน้ำ เสี่ยงกว่าบนฝั่ง)", list = {
			{ name = "เกาะตาปูน", land = Vector3.new(1475, 19, 1055), water = Vector3.new(1455, 0, 1062), sea = true },
			{ name = "เกาะรับซื้อผลไม้", land = Vector3.new(-670, 12, 1272), sea = true },
			{ name = "เกาะหิน (จอดเรือ)", water = Vector3.new(223, 0, -650), sea = true },
			{ name = "ทะเลเปิด", water = Vector3.new(260, 0, -420), sea = true },
		} },
	}

	local function say(text)
		setStatus(text)
		if Warp.notify then pcall(Warp.notify, text) end
	end

	local function flatDist(a, b) return (flat(a) - flat(b)).Magnitude end

	local function rayParams()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character, Workspace:FindFirstChild("Vehicles") }
		params.RespectCanCollide = true
		return params
	end

	local function stream(pos)
		pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 5) end)
	end

	-- พื้นแข็งใต้จุด (ยิงจากเหนือหัวนิดเดียว จะได้ไม่ไปยืนบนหลังคา)
	local function floorAt(x, y, z, params)
		local hit = Workspace:Raycast(Vector3.new(x, y + 6, z), Vector3.new(0, -30, 0), params)
		if hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > 0.8 then return hit.Position.Y end
		return nil
	end

	local function landing(p, maxRadius)
		local params = rayParams()
		for radius = 0, maxRadius, 5 do
			for deg = 0, 330, radius == 0 and 360 or 30 do
				local x = p.X + math.cos(math.rad(deg)) * radius
				local z = p.Z + math.sin(math.rad(deg)) * radius
				local y = floorAt(x, p.Y, z, params)
				if y then
					local level = true
					for _, o in ipairs({ { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } }) do
						local side = floorAt(x + o[1], p.Y, z + o[2], params)
						if not side or math.abs(side - y) > 0.8 then level = false break end
					end
					if level then return Vector3.new(x, y, z) end
				end
			end
		end
		return nil
	end

	local function alive()
		return Hub.Running and not Warp.Cancel and not BeingArrested()
	end

	-- ---------- ตัวเปล่า ----------
	local function flyTo(dest)
		local _, hum, hrp = Char()
		if not hum then return false, "ไม่พบตัวละคร" end
		if hum.SeatPart then return false, "ลุกจากที่นั่งก่อน (หรือเปลี่ยนเป็นวาร์ปยานพาหนะ)" end
		local start, cur, pulls, why = hrp.Position, hrp.Position, 0, nil

		local function hold(pos)
			hrp.CFrame = CFrame.new(pos) * hrp.CFrame.Rotation
			hrp.AssemblyLinearVelocity = Vector3.zero
		end

		local function glide(target, speed)
			while (target - cur).Magnitude > 0.5 do
				local dt = RunService.Heartbeat:Wait()
				if not alive() then why = "หยุดแล้ว" return false end
				if not hrp.Parent or hum.Health <= 0 or hum.SeatPart then why = "ตัวละครเปลี่ยนสถานะ" return false end
				if (hrp.Position - cur).Magnitude > 8 then
					pulls += 1
					if pulls > 4 then why = "โดนเซิร์ฟเวอร์ดึงกลับหลายครั้ง" return false end
					cur = hrp.Position
					local t = os.clock()
					while os.clock() - t < 3.5 and hrp.Parent do hold(cur) RunService.Heartbeat:Wait() end
					speed *= 0.75
				end
				local d = target - cur
				cur += d.Unit * math.min(d.Magnitude, speed * math.min(dt, 0.05))
				hold(cur)
			end
			return true
		end

		local ok = glide(Vector3.new(start.X, ALT, start.Z), 30) and glide(Vector3.new(dest.X, ALT, dest.Z), FLY_SPEED)
		-- ลงพื้นเสมอ: ปลายทาง → จุดที่อยู่ตอนนี้ → กลับจุดเริ่ม (ไม่ปล่อยตกน้ำ)
		local reason = why
		why, pulls = nil, 0
		local cancel = Warp.Cancel
		Warp.Cancel = false
		stream(ok and dest or cur)
		local spot = ok and landing(dest, 60) or landing(Vector3.new(cur.X, 12, cur.Z), 40)
		if not spot then
			glide(Vector3.new(start.X, ALT, start.Z), FLY_SPEED)
			spot = landing(start, 20) or start - Vector3.new(0, 3, 0)
			ok, reason = false, "ไม่พบพื้นยืน จึงบินกลับจุดเดิม"
		end
		if glide(Vector3.new(spot.X, ALT, spot.Z), 30) then glide(spot + Vector3.new(0, 3.2, 0), 30) end
		Warp.Cancel = cancel
		if ok then return true end
		return false, reason or why or "ไปไม่สำเร็จ"
	end

	-- ---------- ยานพาหนะ ----------
	local function myRide()
		local _, hum = Char()
		local seat = hum and hum.SeatPart
		local folder = Workspace:FindFirstChild("Vehicles")
		if not (seat and folder and seat:IsDescendantOf(folder)) then return nil, "ขึ้นรถหรือเรือก่อน" end
		if not seat:IsA("VehicleSeat") then return nil, "ต้องนั่งที่คนขับ (ที่นั่งผู้โดยสารวาร์ปไม่ได้)" end
		local model = seat
		while model.Parent ~= folder do model = model.Parent end
		return { model = model, seat = seat, hum = hum, boat = model.Name:sub(1, 5) == "Boat_" }
	end

	local function openWater(pos, ride)
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = { ride.model, LocalPlayer.Character }
		for _, part in ipairs(Workspace:GetPartBoundsInBox(CFrame.new(pos.X, 2.5, pos.Z), Vector3.new(22, 5, 22), overlap)) do
			if part.CanCollide then return false end
		end
		return true
	end

	local function spotFor(ride, p, radius)
		stream(p)
		local from = ride.model:GetPivot().Position
		if ride.boat then
			for r = 0, radius, 12 do
				for deg = 0, 330, r == 0 and 360 or 30 do
					local q = Vector3.new(p.X + math.cos(math.rad(deg)) * r, from.Y, p.Z + math.sin(math.rad(deg)) * r)
					if openWater(q, ride) then return q end
				end
			end
			return nil
		end
		local ground = landing(Vector3.new(p.X, 10, p.Z), radius)
		return ground and ground + Vector3.new(0, 0.35, 0) or nil
	end

	-- จุดพักช่วงถัดไป: ใกล้ปลายทางขึ้นอย่างน้อย 100 studs และมีที่จอด
	local function nextHop(ride, goal)
		local from = ride.model:GetPivot().Position
		local left = flatDist(from, goal)
		if left <= HOP then return spotFor(ride, goal, 40), true end
		local dir = (flat(goal) - flat(from)).Unit
		for _, len in ipairs({ 380, 320, 260, 200 }) do
			for _, deg in ipairs({ 0, 20, -20, 40, -40, 65, -65 }) do
				if not alive() then return nil end
				local q = from + CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(dir) * len
				if left - flatDist(q, goal) >= 100 then
					local spot = spotFor(ride, q, 10)
					if spot then return spot, false end
				end
			end
		end
		return nil
	end

	local function rideTo(goal)
		local ride, problem = myRide()
		if not ride then return false, problem end
		for _ = 1, 8 do
			local spot, last = nextHop(ride, goal)
			if not alive() then return false, "หยุดแล้ว" end
			if not spot then return false, ride.boat and "ไม่พบผิวน้ำว่างสำหรับจอด" or "ไม่พบพื้นจอดรถ (มอไซค์ข้ามน้ำไกลไม่ได้)" end
			if ride.hum.SeatPart ~= ride.seat then return false, "ลุกจากที่นั่งแล้ว" end
			local before = ride.model:GetPivot()
			ride.model:PivotTo(CFrame.new(spot) * before.Rotation)
			for _, part in ipairs(ride.model:GetDescendants()) do
				if part:IsA("BasePart") then
					part.AssemblyLinearVelocity = Vector3.zero
					part.AssemblyAngularVelocity = Vector3.zero
				end
			end
			local t = os.clock()
			while os.clock() - t < 3 do
				task.wait(0.1)
				local now = ride.model:GetPivot().Position
				if not ride.boat and now.Y < 1 then ride.model:PivotTo(before) return false, "พื้นปลายทางยังไม่โหลด จึงย้อนกลับ" end
				if flatDist(now, spot) > 25 then return false, "โดนเซิร์ฟเวอร์ดึงกลับ" end
			end
			if last then return true end
			say("วาร์ปต่อช่วง... เหลือ " .. math.floor(flatDist(ride.model:GetPivot().Position, goal)) .. " studs")
			local rest = os.clock()
			while os.clock() - rest < HOP_REST - 3 do
				if not alive() then return false, "หยุดแล้ว" end
				task.wait(0.2)
			end
		end
		return false, "เกินจำนวนช่วงที่กำหนด"
	end

	function Warp.go(point)
		if Warp.Busy then say("กำลังวาร์ปอยู่ กด \"หยุดวาร์ป\" ก่อน") return end
		if Hub.Toggles.AutoFish or Hub.Toggles.AutoDurian or Hub.Toggles.AutoIsland or Hub.Toggles.AutoTap then
			say("ปิดระบบออโต้ก่อนวาร์ป") return
		end
		local byVehicle = Hub.Settings.WarpMode == "vehicle"
		local goal
		if point.home then
			local hole = MyHole()
			goal = hole and Vector3.new(hole.X, 6, hole.Z)
		elseif byVehicle then
			local ride, problem = myRide()
			if not ride then say(problem) return end
			if ride.boat then goal = point.water elseif not point.sea then goal = point.land end
		else
			goal = point.land
		end
		if not goal then
			say(byVehicle and "จุดนี้ใช้ยานพาหนะคันนี้ไปไม่ได้" or "จุดนี้ไปแบบตัวเปล่าไม่ได้ (เป็นจุดกลางน้ำ)")
			return
		end
		Warp.Busy, Warp.Cancel = true, false
		task.spawn(function()
			say("กำลังไป " .. point.name .. "...")
			local ran, ok, why = pcall(byVehicle and rideTo or flyTo, goal)
			Warp.Busy = false
			if not ran then say("วาร์ปผิดพลาด: " .. tostring(ok))
			elseif ok then say("ถึง " .. point.name .. " แล้ว")
			else say("ไป " .. point.name .. " ไม่สำเร็จ: " .. tostring(why)) end
		end)
	end

	function Warp.stop()
		if Warp.Busy then Warp.Cancel = true end
	end

	function Warp.modeName()
		return Hub.Settings.WarpMode == "vehicle" and "ยานพาหนะ (นั่งที่คนขับ)" or "ตัวเปล่า (บินลอยฟ้า)"
	end
end


-- ==============================================================
-- 🎨 FLEXOZY UI V2 (แทนที่ VantixUI เดิม)
-- ใช้ UI framework จากไฟล์ FlexozyUI-V2.lua.txt
-- ==============================================================
local Flexozy = (function()
local TweenService = game:GetService("TweenService")
local UIS          = game:GetService("UserInputService")
local RunService   = game:GetService("RunService")
local Players      = game:GetService("Players")
local CoreGui      = game:GetService("CoreGui")
local Stats        = game:GetService("Stats")
local Market       = game:GetService("MarketplaceService")
local HttpService  = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local Debris       = game:GetService("Debris")
local LP           = Players.LocalPlayer
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function C(r, g, b) return Color3.fromRGB(r, g, b) end

local Flexozy = {
    Version = "3.5.0",
    Icons = {
        Grid     = "rbxassetid://10709752035",
        Sword    = "rbxassetid://10709818534",
        Skull    = "rbxassetid://10734962068",
        Zap      = "rbxassetid://10709791882",
        Server   = "rbxassetid://10734963400",
        Eye      = "rbxassetid://10747375132",
        Settings = "rbxassetid://10734950309",
        Refresh  = "rbxassetid://10734933222",
        Teleport = "rbxassetid://10723404337",
    },
    Accents = {
        Silver = C(236, 236, 240),
        Violet = C(139, 92, 246),
        Blue   = C(59, 130, 246),
        Cyan   = C(6, 182, 212),
        Green  = C(34, 197, 94),
        Yellow = C(234, 179, 8),
        Orange = C(249, 115, 22),
        Red    = C(239, 68, 68),
        Pink   = C(236, 72, 153),
    },
    AccentNames = { "Silver", "Violet", "Blue", "Cyan", "Green", "Yellow", "Orange", "Red", "Pink" },
}
local T = {
    Window = C(16, 16, 19),
    Panel  = C(20, 20, 24),
    Card   = C(25, 25, 29),
    Card2  = C(37, 37, 42),
    Stroke = C(68, 68, 76),
    Text   = C(250, 250, 252),
    Dim    = C(192, 192, 200),
    Muted  = C(152, 152, 160),
    Accent = Flexozy.Accents.Silver,
    Danger = C(239, 68, 68),
    Warn   = C(245, 158, 11),
    Ok     = C(34, 197, 94),
}

-- ============================================================
-- Sounds (same click + notify sound as the key system)
-- ============================================================
local CLICK_URL = "https://gitlab.com/PrismSoftworks/novoline/-/raw/main/assets/click.mp3"
local CLICK_FILE = "Flexozy/flexozy_click.mp3"
local CLICK_FALLBACK = "rbxassetid://6895079853"
local clickId, clickSound, clickLoading

local function loadClick()
    if clickId then return end
    if clickLoading then
        local n = 0
        while clickLoading and n < 80 do
            n += 1
            task.wait(0.05)
        end
        return
    end
    clickLoading = true
    pcall(function()
        if type(getcustomasset) == "function" then
            local ok, out = pcall(getcustomasset, CLICK_URL)
            if ok and type(out) == "string" and out ~= "" then clickId = out end
        end
    end)
    if not clickId then
        pcall(function()
            if isfolder and not isfolder("Flexozy") and makefolder then makefolder("Flexozy") end
            if not (isfile and isfile(CLICK_FILE)) then
                local body = game:HttpGet(CLICK_URL)
                if body and #body > 64 then writefile(CLICK_FILE, body) end
            end
            if isfile and isfile(CLICK_FILE) and getcustomasset then
                local ok, out = pcall(getcustomasset, CLICK_FILE)
                if ok and type(out) == "string" and out ~= "" then clickId = out end
            end
        end)
    end
    clickLoading = false
end
task.spawn(loadClick)

local function playClick()
    if not (clickSound and clickSound.Parent) then
        clickSound = Instance.new("Sound")
        clickSound.Name = "FlexozyClick"
        clickSound.Volume = 0.65
        pcall(function() clickSound.Parent = SoundService end)
    end
    clickSound.SoundId = clickId or CLICK_FALLBACK
    clickSound.TimePosition = 0
    pcall(function() clickSound:Play() end)
    if not clickId and not clickLoading then task.spawn(loadClick) end
end

local function playNotify(vol)
    local snd = Instance.new("Sound")
    snd.Name = "FlexozyNotify"
    snd.SoundId = "rbxassetid://255881176"
    snd.Volume = vol or 0.5
    snd.RollOffMaxDistance = 0
    pcall(function() snd.Parent = SoundService end)
    pcall(function() snd:Play() end)
    Debris:AddItem(snd, 4)
end
Flexozy.PlayClick = playClick
Flexozy.PlayNotify = playNotify

-- ============================================================
-- Helpers
-- ============================================================
local function IsLight(c) return (c.R * 0.299 + c.G * 0.587 + c.B * 0.114) > 0.62 end
local function Ink(c) return IsLight(c) and C(14, 14, 16) or WHITE end

local function New(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function Round(o, r)
    return New("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
-- soft glass rim: normal strokes get a top-lit fade
local function Stroke(o, col, th, tr)
    col = col or T.Stroke
    local s = New("UIStroke", {
        Color = col, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
    if col == T.Stroke then
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0.55),
                NumberSequenceKeypoint.new(1, 0.15),
            }),
        }, s)
    end
    return s
end
-- white glass rim (same look as the key system)
local function Rim(obj, keys)
    local s = New("UIStroke", { Color = WHITE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
    pcall(function() s.BorderStrokePosition = Enum.BorderStrokePosition.Inner end)
    local seq = {}
    for _, k in ipairs(keys or { { 0, 0.8 }, { 0.5, 0.92 }, { 1, 0.76 } }) do
        seq[#seq + 1] = NumberSequenceKeypoint.new(k[1], k[2])
    end
    New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(seq) }, s)
    return s
end
local function Label(parent, props)
    local d = {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 12.5, TextColor3 = T.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }
    for k, v in pairs(props) do d[k] = v end
    return New("TextLabel", d, parent)
end
local function Tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end
local function Hex(c)
    return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end
local function Opts(names, ...)
    local first = ...
    if type(first) == "table" then return first end
    local pack = table.pack(...)
    local o = {}
    for i, n in ipairs(names) do o[n] = pack[i] end
    return o
end
local function Press(obj, depth)
    local s = obj:FindFirstChildOfClass("UIScale") or New("UIScale", {}, obj)
    Tween(s, 0.07, { Scale = depth or 0.96 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    task.delay(0.07, function()
        if s.Parent then Tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end
    end)
end
local function Interact(btn, noRipple)
    btn.InputBegan:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        playClick()
        Press(btn)
        if noRipple then return end
        btn.ClipsDescendants = true
        local ab, sz = btn.AbsolutePosition, btn.AbsoluteSize
        local rx = math.clamp((i.Position.X - ab.X) / math.max(sz.X, 1), 0, 1)
        local ry = math.clamp((i.Position.Y - ab.Y) / math.max(sz.Y, 1), 0, 1)
        local r = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(rx, ry), Size = UDim2.fromScale(0, 0),
            BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = btn.ZIndex + 5,
        }, btn)
        Round(r, 999)
        New("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Width }, r)
        local tw = Tween(r, 0.55, { Size = UDim2.fromScale(2.2, 2.2), BackgroundTransparency = 1 })
        tw.Completed:Connect(function() r:Destroy() end)
    end)
end
local function GuiParent()
    local ok, p = pcall(function() return (gethui and gethui()) or CoreGui end)
    return (ok and p) or LP:WaitForChild("PlayerGui")
end
local function MakeDraggable(handle, target, conn, can)
    local dragging, startIn, startPos, moved = false, nil, nil, false
    conn(handle.InputBegan, function(i)
        if can and not can() then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startIn, startPos = i.Position, target.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    conn(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startIn
            if d.Magnitude > 4 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    return function() return moved end
end
local function NormLang(l)
    l = tostring(l or "EN"):upper()
    if l == "TH" or l == "THAI" or l == "ไทย" then return "TH" end
    return "EN"
end

local function NormScope(sc)
    if sc == "Tabs" or sc == "Functions" then return sc end
    return "All"
end

local function NormIcon(ic)
    if ic == nil or ic == "" then return Flexozy.Icons.Grid end
    if type(ic) == "number" then return "rbxassetid://" .. tostring(math.floor(ic)) end
    ic = tostring(ic)
    if ic:match("^%d+$") then return "rbxassetid://" .. ic end
    return ic
end

-- tiny drawn icons for toasts (same style as the key system)
local function IBar(parent, cx, cy, w, h, color, rot)
    local f = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0,
        Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h), Rotation = rot or 0,
    }, parent)
    Round(f, math.min(w, h) / 2)
    return f
end
local function IRing(parent, x, y, w, h, r, color, th)
    local f = New("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
    }, parent)
    Round(f, r)
    New("UIStroke", { Color = color, Thickness = th }, f)
    return f
end
local function ToastIcon(parent, name, s, x, y, color)
    local root = New("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s),
    }, parent)
    local th = math.max(1.4, s / 11)
    if name == "check" then
        IBar(root, s * 0.34, s * 0.62, s * 0.34, th * 1.3, color, 45)
        IBar(root, s * 0.60, s * 0.5, s * 0.64, th * 1.3, color, -50)
    elseif name == "warn" then
        IRing(root, 0, 0, s, s, s / 2, color, th)
        IBar(root, s / 2, s * 0.38, th * 1.3, s * 0.3, color)
        IBar(root, s / 2, s * 0.7, th * 1.6, th * 1.6, color)
    else
        IRing(root, 0, 0, s, s, s / 2, color, th)
        IBar(root, s / 2, s * 0.32, th * 1.6, th * 1.6, color)
        IBar(root, s / 2, s * 0.62, th * 1.3, s * 0.3, color)
    end
    return root
end

local DefaultDict = {
    ["Home"] = "หน้าหลัก", ["Main"] = "หลัก", ["Settings"] = "ตั้งค่า",
    ["Good morning"] = "สวัสดีตอนเช้า", ["Good afternoon"] = "สวัสดีตอนบ่าย", ["Good evening"] = "สวัสดีตอนเย็น",
    ["Players"] = "ผู้เล่น", ["Session time"] = "เวลาที่เล่น", ["Performance (FPS)"] = "ประสิทธิภาพ (FPS)", ["Avg"] = "เฉลี่ย",
    ["None"] = "ไม่มี",
    ["Appearance"] = "หน้าตา", ["Language"] = "ภาษา", ["About"] = "เกี่ยวกับ", ["Interface"] = "อินเทอร์เฟซ",
    ["Protection"] = "การป้องกัน", ["Config"] = "คอนฟิก",
    ["UI Size"] = "ขนาด UI", ["Quick size"] = "ขนาดด่วน",
    ["Auto-fit to screen"] = "ปรับให้พอดีหน้าจอ", ["Shrink UI automatically on small screens"] = "ย่อ UI อัตโนมัติเมื่อจอเล็ก",
    ["Accent color"] = "สีธีม", ["Window opacity"] = "ความทึบของหน้าต่าง",
    ["Silver"] = "เงิน", ["Violet"] = "ม่วง", ["Blue"] = "น้ำเงิน", ["Cyan"] = "ฟ้า", ["Green"] = "เขียว",
    ["Yellow"] = "เหลือง", ["Orange"] = "ส้ม", ["Red"] = "แดง", ["Pink"] = "ชมพู",
    ["Language scope"] = "ขอบเขตการแปล", ["All"] = "ทั้งหมด", ["Tabs"] = "แท็บ", ["Functions"] = "ฟังก์ชัน",
    ["All = everything, Tabs = tab names only, Functions = features only"] = "ทั้งหมด = ทุกอย่าง, แท็บ = เฉพาะชื่อแท็บ, ฟังก์ชัน = เฉพาะตัวเลือกฟีเจอร์",
    ["Toggle key"] = "ปุ่มซ่อน/แสดง",
    ["Show FPS / MS pill"] = "แสดงแถบ FPS / MS", ["FPS and ping bar at the top of the screen (click it to open/close the menu)"] = "แถบ FPS และ Ping ด้านบนจอ (กดเพื่อเปิด/ปิดเมนู)",
    ["Open"] = "เปิด", ["Update available"] = "มีเวอร์ชันใหม่",
    ["Notifications"] = "การแจ้งเตือน", ["Toggle UI key"] = "ปุ่มซ่อน/แสดง UI",
    ["Unload UI"] = "ปิด UI", ["Close and disconnect everything"] = "ปิดและตัดการเชื่อมต่อทั้งหมด",
    ["Anti-AFK"] = "กันหลุด (Anti-AFK)", ["Prevents the 20-minute idle kick"] = "กันโดนเตะเมื่อไม่ขยับ 20 นาที",
    ["Simulates input so Roblox does not kick you for idling"] = "จำลองการกดเพื่อไม่ให้ Roblox เตะเมื่อไม่ขยับ",
    ["Auto rejoin"] = "เข้าเกมใหม่อัตโนมัติ", ["Rejoin automatically if disconnected or kicked"] = "เข้าเกมใหม่เองเมื่อหลุดหรือโดนเตะ",
    ["Auto-save"] = "เซฟอัตโนมัติ", ["Save settings automatically"] = "เซฟค่าที่ตั้งให้อัตโนมัติ",
    ["Config name"] = "ชื่อคอนฟิก",
    ["Saved configs"] = "คอนฟิกที่บันทึกไว้", ["Refresh list"] = "รีเฟรชรายการ", ["Reload saved configs"] = "โหลดรายชื่อคอนฟิกใหม่",
    ["Hide"] = "ซ่อน",
    ["Save config"] = "บันทึกคอนฟิก", ["Save all values to a file"] = "บันทึกค่าทั้งหมดลงไฟล์",
    ["Load config"] = "โหลดคอนฟิก", ["Load values from the file"] = "โหลดค่าจากไฟล์",
    ["Reset UI settings"] = "รีเซ็ตการตั้งค่า UI", ["Restore UI options to default"] = "คืนค่าหมวด UI เป็นค่าเริ่มต้น",
    ["Saved"] = "บันทึกแล้ว", ["Loaded"] = "โหลดแล้ว", ["UI settings reset"] = "รีเซ็ตการตั้งค่าแล้ว",
    ["Profile"] = "โปรไฟล์", ["User ID"] = "ไอดีผู้ใช้", ["Account age"] = "อายุบัญชี", ["Created"] = "สร้างเมื่อ",
    ["Membership"] = "สมาชิก", ["Executor"] = "Executor", ["Place ID"] = "ไอดีแมพ", ["days"] = "วัน",
    ["Copy User ID"] = "คัดลอก User ID", ["Copied"] = "คัดลอกแล้ว", ["Unknown"] = "ไม่ทราบ",
    ["Search..."] = "ค้นหา...", ["No results"] = "ไม่พบผลลัพธ์", ["results"] = "รายการ", ["Copy"] = "คัดลอก",
}

local function Greeting()
    local h = tonumber(os.date("%H")) or 12
    if h < 12 then return "Good morning" elseif h < 18 then return "Good afternoon" end
    return "Good evening"
end
local function ToColor(c)
    if type(c) == "string" then return Flexozy.Accents[c], c end
    if typeof(c) == "Color3" then return c, nil end
    return nil
end
function Flexozy:CreateWindow(cfg)
    cfg = cfg or {}
    local title  = cfg.Title or "Flexozy"
    local sub    = cfg.SubTitle or "Script Hub"
    local mono   = cfg.Monogram or "FX"
    local size   = cfg.Size or Vector2.new(720, 520)
    local HEADER = 66
    local startAccent, startName = ToColor(cfg.Accent or "Silver")
    T.Accent = startAccent or Flexozy.Accents.Silver
    local W = {
        Tabs = {}, Conns = {}, Updaters = {}, ThemeFns = {},
        Flags = {}, Setters = {}, Defaults = {},
        Key = cfg.ToggleKey or Enum.KeyCode.RightControl,
        UserScale = 1, AutoFit = true, AutoSave = cfg.AutoSave ~= false,
        ConfigName = cfg.ConfigName or "default", Folder = cfg.Folder or "Flexozy",
        NotifyEnabled = true, AccentName = startName or "Silver",
        Lang = NormLang(cfg.Language), LangScope = NormScope(cfg.LanguageScope), LangFns = {}, Dict = { EN = {}, TH = {} },
        Shown = true, Listening = false, Version = Flexozy.Version, Maximized = false,
        Index = {}, Tips = {},
    }
    local function Conn(sig, fn)
        local c = sig:Connect(fn)
        table.insert(W.Conns, c)
        return c
    end
    local function Themed(fn)
        fn()
        table.insert(W.ThemeFns, fn)
        return fn
    end
    W.Themed = Themed
    local function AccentGrad(obj, rot)
        obj.BackgroundColor3 = WHITE
        local g = New("UIGradient", { Rotation = rot or 90 }, obj)
        Themed(function()
            g.Color = ColorSequence.new(T.Accent:Lerp(WHITE, 0.18), T.Accent:Lerp(BLACK, 0.22))
        end)
        return g
    end
    -- running light border (same as the original)
    local function GlowBorder(obj, thick, speed, base)
        local st = New("UIStroke", {
            Color = WHITE, Thickness = thick or 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        }, obj)
        local g = New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, base or 0.9), NumberSequenceKeypoint.new(0.3, base or 0.9),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(0.7, base or 0.9), NumberSequenceKeypoint.new(1, base or 0.9),
            }),
        }, st)
        Themed(function() g.Color = ColorSequence.new(T.Accent:Lerp(WHITE, 0.3)) end)
        local rot = 0
        Conn(RunService.Heartbeat, function(dt)
            if not W.Shown or W.Unloaded then return end
            rot = (rot + dt * (speed or 70)) % 360
            g.Rotation = rot
        end)
        return st
    end
    local function Tr(raw, kind)
        local sc = W.LangScope
        local on = sc == "All" or (sc == "Tabs" and kind == "tab") or (sc == "Functions" and kind == "func")
        if type(raw) == "table" then
            if on then return raw[W.Lang] or raw.EN or raw.TH or "" end
            return raw.EN or raw.TH or ""
        end
        raw = tostring(raw == nil and "" or raw)
        if on then
            local d = W.Dict[W.Lang]
            return (d and d[raw]) or raw
        end
        return raw
    end

    local function Loc(raw, kind, apply)
        local function run() apply(Tr(raw, kind)) end
        run()
        table.insert(W.LangFns, run)
        return function(newRaw)
            if newRaw ~= nil then raw = newRaw end
            run()
        end
    end

    local function Relang()
        for _, fn in ipairs(W.LangFns) do pcall(fn) end
    end

    function W:AddTranslations(map)
        for en, th in pairs(map or {}) do
            W.Dict.TH[en] = th
            W.Dict.EN[th] = en
        end
        Relang()
    end
    W:AddTranslations(DefaultDict)

    function W:SetLanguage(l)
        W.Lang = NormLang(l)
        local st = W.Setters["UI.Lang"]
        if st then pcall(st, W.Lang == "TH" and "ไทย" or "English", true) end
        Relang()
    end

    function W:SetLanguageScope(sc)
        W.LangScope = NormScope(sc)
        local st = W.Setters["UI.LangScope"]
        if st then pcall(st, W.LangScope, true) end
        Relang()
    end

    local afkConn, rejoinConn
    function W:SetAntiAfk(on)
        W.AntiAfk = on == true
        if afkConn then afkConn:Disconnect() afkConn = nil end
        if W.AntiAfk then
            afkConn = LP.Idled:Connect(function()
                pcall(function()
                    local vu = game:GetService("VirtualUser")
                    vu:CaptureController()
                    vu:ClickButton2(Vector2.new(0, 0))
                end)
            end)
        end
        local st = W.Setters["UI.AntiAfk"]
        if st then pcall(st, W.AntiAfk, true) end
    end

    function W:SetAutoRejoin(on)
        W.AutoRejoin = on == true
        if rejoinConn then rejoinConn:Disconnect() rejoinConn = nil end
        if W.AutoRejoin then
            task.spawn(function()
                local ok, overlay = pcall(function()
                    return CoreGui:WaitForChild("RobloxPromptGui", 10):WaitForChild("promptOverlay", 10)
                end)
                if not ok or not overlay or not W.AutoRejoin or W.Unloaded then return end
                if rejoinConn then rejoinConn:Disconnect() end
                rejoinConn = overlay.ChildAdded:Connect(function(c)
                    if c.Name == "ErrorPrompt" then
                        task.wait(1.5)
                        pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
                    end
                end)
            end)
        end
        local st = W.Setters["UI.AutoRejoin"]
        if st then pcall(st, W.AutoRejoin, true) end
    end

    local function FlagSet(flag, v)
        if flag then
            W.Flags[flag] = v
            W:_queueSave()
        end
    end
    local function FlagReg(flag, v, setter)
        if flag then
            W.Flags[flag] = v
            W.Setters[flag] = setter
            W.Defaults[flag] = v
        end
    end
    local function fsOk()
        return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
    end
    local function cfgPath(name) return W.Folder .. "/" .. (name or W.ConfigName) .. ".json" end
    local saveTok = 0
    function W:_queueSave()
        if not (W.AutoSave and W._canSave) or W._loading then return end
        saveTok += 1
        local t = saveTok
        task.delay(1.2, function()
            if t == saveTok and not W.Unloaded then W:SaveConfig() end
        end)
    end
    function W:SaveConfig(name)
        if not fsOk() then return false, "executor ไม่รองรับ writefile" end
        local ok, err = pcall(function()
            if makefolder and isfolder and not isfolder(W.Folder) then makefolder(W.Folder) end
            writefile(cfgPath(name), HttpService:JSONEncode({ Version = Flexozy.Version, Flags = W.Flags }))
        end)
        return ok, err
    end
    function W:LoadConfig(name)
        W._canSave = true
        if not fsOk() then return false, "executor ไม่รองรับ readfile" end
        local p = cfgPath(name)
        local okE, exists = pcall(isfile, p)
        if not (okE and exists) then return false, "ไม่พบไฟล์คอนฟิก" end
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(p)) end)
        if not ok or type(data) ~= "table" or type(data.Flags) ~= "table" then return false, "ไฟล์คอนฟิกเสีย" end
        W._loading = true
        for k, v in pairs(data.Flags) do
            local s = W.Setters[k]
            if s then pcall(s, v, false) end
        end
        W._loading = false
        return true
    end
    function W:ResetSettings()
        W._loading = true
        for k, v in pairs(W.Defaults) do
            if k:sub(1, 3) == "UI." and W.Setters[k] then pcall(W.Setters[k], v, false) end
        end
        W._loading = false
        W:_queueSave()
    end
    function W:ListConfigs()
        local out, seen = {}, {}
        if type(listfiles) ~= "function" then return out end
        pcall(function()
            for _, p in ipairs(listfiles(W.Folder)) do
                local s = tostring(p):gsub("\\", "/")
                local n = s:match("([^/]+)%.json$")
                if n and not seen[n] and n:sub(1, 5) ~= "logo_" then
                    seen[n] = true
                    out[#out + 1] = n
                end
            end
        end)
        table.sort(out)
        return out
    end
    local parent = GuiParent()
    pcall(function() local o = parent:FindFirstChild("Flexozy_UI") if o then o:Destroy() end end)
    local Gui = New("ScreenGui", {
        Name = "Flexozy_UI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true
    }, parent)
    W.Gui = Gui
    local Main = New("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = T.Window,
        BackgroundTransparency = 0.03, BorderSizePixel = 0,
    }, Gui)
    local mainCorner = Round(Main, 28)
    GlowBorder(Main, 1.6, 55, 0.6)
    New("UIGradient", { Color = ColorSequence.new(WHITE, C(208, 208, 220)), Rotation = 90 }, Main)
    W.Main = Main
    local sheen = New("Frame", {
        Size = UDim2.new(1, 0, 0, 140), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = false,
    }, Main)
    Round(sheen, 28)
    New("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.93), NumberSequenceKeypoint.new(1, 1) }),
    }, sheen)
    local Scale = New("UIScale", {}, Main)
    local function TargetScale()
        if W.Maximized then return 1 end
        local s = W.UserScale
        if W.AutoFit then
            local cam = workspace.CurrentCamera
            if cam then
                local vp = cam.ViewportSize
                s = math.min(s, vp.X * 0.94 / size.X, vp.Y * 0.92 / size.Y)
            end
        end
        return math.clamp(s, 0.2, 3)
    end
    function W:Rescale()
        if W.Shown then
            Scale.Scale = TargetScale()
            if W.Maximized then
                local cam = workspace.CurrentCamera
                if cam then Main.Size = UDim2.fromOffset(cam.ViewportSize.X, cam.ViewportSize.Y) end
            end
        end
    end
    Scale.Scale = TargetScale()
    if workspace.CurrentCamera then
        Conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() W:Rescale() end)
    end
    local function ResolveLogo(src, cb)
        local _kEnv = (getgenv and getgenv()) or _G
        local _kAsset = (_kEnv and (_kEnv.getcustomasset or _kEnv.getsynasset)) or getcustomasset or getsynasset
        if type(_kAsset) == "function" and isfile then
            for _, _lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png", "koyox_logo.png" }) do
                if isfile(_lp) then
                    local _okA, _uri = pcall(_kAsset, _lp)
                    if _okA and type(_uri) == "string" and _uri ~= "" then cb(_uri) return end
                end
            end
        end
        if src == nil or src == "" then return end
        if type(src) == "number" then cb("rbxassetid://" .. tostring(src)) return end
        src = tostring(src)
        if src:match("^%d+$") then cb("rbxassetid://" .. src) return end
        if src:match("^rbxassetid://") or src:match("^rbxthumb://") or src:match("^rbxasset://") then cb(src) return end
        task.spawn(function()
            local ok, asset = pcall(function()
                if not getcustomasset then error("no getcustomasset") end
                if src:match("^https?://") then
                    if not (writefile and isfile) then error("no fs") end
                    local key = (src:gsub("[^%w]", "")):sub(-24)
                    local path = W.Folder .. "/logo_" .. key .. ".png"
                    if makefolder and isfolder and not isfolder(W.Folder) then makefolder(W.Folder) end
                    if not isfile(path) then writefile(path, game:HttpGet(src)) end
                    return getcustomasset(path)
                end
                return getcustomasset(src)
            end)
            if ok and asset then cb(asset) end
        end)
    end

    local function ApplyLogo(host, onLoaded, src, inset)
        ResolveLogo(src, function(img)
            if not host.Parent then return end
            local il = New("ImageLabel", {
                Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
                BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit,
            }, host)
            Round(il, 999)
            onLoaded()
        end)
    end

    local Header = New("Frame", { Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1 }, Main)
    MakeDraggable(Header, Main, Conn, function() return not W.Maximized end)
    local Logo = New("Frame", {
        Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(18, 13), BorderSizePixel = 0
    }, Header)
    Round(Logo, 20)
    AccentGrad(Logo, 45)
    local logoText = Label(Logo, {
        Size = UDim2.fromScale(1, 1), Text = mono, Font = Enum.Font.GothamBold, TextSize = 14,
        TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Center
    })
    Themed(function() logoText.TextColor3 = Ink(T.Accent) end)
    ApplyLogo(Logo, function()
        logoText.Visible = false
        Logo.BackgroundTransparency = 1
    end, cfg.Logo, 0)
    Label(Header, {
        Position = UDim2.fromOffset(68, 14), Size = UDim2.new(1, -250, 0, 18), Text = title,
        Font = Enum.Font.GothamBold, TextSize = 15
    })
    Label(Header, {
        Position = UDim2.fromOffset(68, 34), Size = UDim2.new(1, -250, 0, 14), Text = sub, TextSize = 12,
        TextColor3 = T.Muted
    })
    local function HeaderButton(xFromRight)
        local b = New("TextButton", {
            Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, xFromRight, 0, 17),
            BackgroundColor3 = T.Card, Text = "", AutoButtonColor = false,
        }, Header)
        Round(b, 16)
        Stroke(b, T.Stroke, 1)
        Interact(b)
        b.MouseEnter:Connect(function() Tween(b, 0.15, { BackgroundColor3 = T.Card2 }) end)
        b.MouseLeave:Connect(function() Tween(b, 0.15, { BackgroundColor3 = T.Card }) end)
        return b
    end
    local BtnMin = HeaderButton(-124)
    local dash = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(14, 3), BackgroundColor3 = T.Text, BorderSizePixel = 0
    }, BtnMin)
    Round(dash, 1)
    local BtnMax = HeaderButton(-86)
    local sq = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1
    }, BtnMax)
    Round(sq, 3)
    Stroke(sq, T.Text, 1.5)
    local BtnClose = HeaderButton(-48)
    Label(BtnClose, {
        Size = UDim2.fromScale(1, 1), Text = "X", Font = Enum.Font.GothamBold, TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Center
    })
    local hl = New("Frame", {
        Size = UDim2.new(1, -24, 0, 1), Position = UDim2.new(0, 12, 0, HEADER - 1), BackgroundColor3 = WHITE,
        BorderSizePixel = 0
    }, Main)
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.75),
            NumberSequenceKeypoint.new(1, 1)
        })
    }, hl)
    local Body = New("Frame", {
        Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER), BackgroundTransparency = 1
    }, Main)
    local Sidebar = New("Frame", {
        Position = UDim2.fromOffset(10, 8), Size = UDim2.new(0, 190, 1, -18), BackgroundColor3 = T.Panel,
        BackgroundTransparency = 0.1, BorderSizePixel = 0
    }, Body)
    Round(Sidebar, 22)
    Stroke(Sidebar, T.Stroke, 1, 0.3)
    local SEARCH_H = 38
    local Nav = New("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 6 + SEARCH_H), Size = UDim2.new(1, -12, 1, -78 - SEARCH_H),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
        ScrollBarImageColor3 = T.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, Sidebar)
    New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, Nav)
    local navOrder = 0
    local function NextNav() navOrder += 1 return navOrder end
    local UserCard = New("TextButton", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56),
        BackgroundColor3 = T.Card, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
    }, Sidebar)
    Round(UserCard, 20)
    GlowBorder(UserCard, 1.6, 70)
    Interact(UserCard)
    local Avatar = New("ImageLabel", {
        Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = T.Card2,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LP.UserId) .. "&w=150&h=150",
    }, UserCard)
    Round(Avatar, 18)
    local Dot = New("Frame", {
        Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(38, 37), BackgroundColor3 = T.Ok,
        BorderSizePixel = 0
    }, UserCard)
    Round(Dot, 5)
    Stroke(Dot, T.Card, 2)
    Label(UserCard, {
        Position = UDim2.fromOffset(54, 12), Size = UDim2.new(1, -60, 0, 16), Text = LP.DisplayName,
        Font = Enum.Font.GothamBold, TextSize = 13
    })
    Label(UserCard, {
        Position = UDim2.fromOffset(54, 29), Size = UDim2.new(1, -60, 0, 14), Text = "@" .. LP.Name,
        TextSize = 11.5, TextColor3 = T.Muted
    })

    local Pop = New("Frame", {
        Name = "ProfilePopup", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -82),
        Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = C(20, 20, 23), BorderSizePixel = 0, Visible = false, ZIndex = 30,
    }, Main)
    Round(Pop, 22)
    Rim(Pop)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16),
        PaddingRight = UDim.new(0, 16)
    }, Pop)
    New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, Pop)
    local PopScale = New("UIScale", {}, Pop)

    local ph = New("Frame", {
        Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, LayoutOrder = 1
    }, Pop)
    local pav = New("ImageLabel", {
        Size = UDim2.fromOffset(48, 48), BackgroundColor3 = T.Card2,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LP.UserId) .. "&w=150&h=150"
    }, ph)
    Round(pav, 24)
    Label(ph, {
        Position = UDim2.fromOffset(58, 6), Size = UDim2.new(1, -58, 0, 18), Text = LP.DisplayName,
        Font = Enum.Font.GothamBold, TextSize = 13
    })
    Label(ph, {
        Position = UDim2.fromOffset(58, 26), Size = UDim2.new(1, -58, 0, 14), Text = "@" .. LP.Name,
        TextSize = 11.5, TextColor3 = T.Muted
    })
    New("Frame", {
        Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9,
        BorderSizePixel = 0, LayoutOrder = 2
    }, Pop)

    local function InfoRow(order, key, getVal)
        local r = New("Frame", {
            Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = order
        }, Pop)
        local k = Label(r, { Size = UDim2.new(0.42, 0, 1, 0), Text = "", TextSize = 11.5, TextColor3 = T.Dim })
        Loc(key, "ui", function(t) k.Text = t end)
        local v = Label(r, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
            Size = UDim2.new(0.58, 0, 1, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Right,
            Font = Enum.Font.GothamSemibold, TextSize = 11.5
        })
        local function upd() v.Text = getVal() end
        upd()
        table.insert(W.LangFns, upd)
    end
    local function createdText()
        local ok, s = pcall(os.date, "%d/%m/%Y", os.time() - LP.AccountAge * 86400)
        return ok and s or "-"
    end
    local function execText()
        local ok, n = pcall(function() return identifyexecutor and (identifyexecutor()) end)
        return (ok and n) and tostring(n) or Tr("Unknown", "ui")
    end
    InfoRow(3, "User ID", function() return tostring(LP.UserId) end)
    InfoRow(4, "Account age", function() return tostring(LP.AccountAge) .. " " .. Tr("days", "ui") end)
    InfoRow(5, "Created", createdText)
    InfoRow(6, "Membership", function() return Tr(LP.MembershipType.Name, "ui") end)
    InfoRow(7, "Place ID", function() return tostring(game.PlaceId) end)
    InfoRow(8, "Executor", execText)

    local popOpen, popTok = false, 0
    local function SetProfile(on)
        if on == popOpen then return end
        popOpen = on
        popTok += 1
        local tok = popTok
        if on then
            Pop.Visible = true
            PopScale.Scale = 0.9
            Tween(PopScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
        else
            Tween(PopScale, 0.15, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.15, function() if popTok == tok then Pop.Visible = false end end)
        end
    end
    UserCard.MouseButton1Click:Connect(function() SetProfile(not popOpen) end)
    Conn(UIS.InputBegan, function(i)
        if not popOpen then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local p = i.Position
        local function inside(o)
            local a, s = o.AbsolutePosition, o.AbsoluteSize
            return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
        end
        if inside(Pop) or inside(UserCard) then return end
        SetProfile(false)
    end)

    local Footer
    local function GetFooter()
        if not Footer then
            Footer = New("Frame", {
                AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -70),
                Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1
            }, Sidebar)
            New("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Bottom
            }, Footer)
            Nav.Size = UDim2.new(1, -12, 1, -124 - SEARCH_H)
        end
        return Footer
    end
    local Content = New("Frame", {
        Position = UDim2.fromOffset(210, 8), Size = UDim2.new(1, -220, 1, -18), BackgroundTransparency = 1
    }, Body)

    local SearchBox = New("TextBox", {
        Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 30), BackgroundColor3 = T.Card2,
        Text = "", PlaceholderText = "", PlaceholderColor3 = T.Muted, Font = Enum.Font.GothamMedium, TextSize = 12.5,
        TextColor3 = T.Text, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
    }, Sidebar)
    Round(SearchBox, 15)
    local sbStroke = Stroke(SearchBox, T.Stroke, 1, 0.3)
    New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12) }, SearchBox)
    Loc("Search...", "ui", function(t) SearchBox.PlaceholderText = t end)
    SearchBox.Focused:Connect(function() Tween(sbStroke, 0.15, { Color = T.Accent, Transparency = 0 }) end)
    SearchBox.FocusLost:Connect(function() Tween(sbStroke, 0.15, {
        Color = T.Stroke, Transparency = 0.3
    }) end)

    local SearchPage = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 2, ScrollBarImageColor3 = T.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, Content)
    New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, SearchPage)
    New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, SearchPage)
    local sHead = Label(SearchPage, {
        Size = UDim2.new(1, 0, 0, 28), Text = "", Font = Enum.Font.GothamBold, TextSize = 16, LayoutOrder = 0
    })

    local function Texts(raw)
        local out = {}
        if type(raw) == "table" then
            if raw.EN then out[#out + 1] = tostring(raw.EN) end
            if raw.TH then out[#out + 1] = tostring(raw.TH) end
        else
            raw = tostring(raw == nil and "" or raw)
            out[1] = raw
            local th, en = W.Dict.TH[raw], W.Dict.EN[raw]
            if th then out[#out + 1] = th end
            if en then out[#out + 1] = en end
        end
        return out
    end

    local function Flash(inst)
        if not inst or not inst.Parent then return end
        local st = New("UIStroke", {
            Color = T.Accent, Thickness = 2, Transparency = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        }, inst)
        local tw = Tween(st, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad)
        tw.Completed:Connect(function() st:Destroy() end)
    end

    local function GoTo(e)
        e.tab:Activate()
        if e.group and e.group.SetCollapsed then e.group:SetCollapsed(false) end
        task.delay(0.35, function()
            local page, inst = e.tab.Content, e.inst
            if W.Unloaded or not inst or not inst.Parent then return end
            local y = (inst.AbsolutePosition.Y - page.AbsolutePosition.Y) / math.max(Scale.Scale, 0.01) + page.CanvasPosition.Y - 8
            Tween(page, 0.25, { CanvasPosition = Vector2.new(0, math.max(y, 0)) })
            Flash(inst)
        end)
    end

    local function Render(q)
        for _, c in ipairs(SearchPage:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local total, shown = 0, 0
        for _, e in ipairs(W.Index) do
            if e.inst and e.inst.Parent then
                local hit = false
                for _, s in ipairs(Texts(e.raw)) do
                    if s ~= "" and s:lower():find(q, 1, true) then hit = true break end
                end
                if hit then
                    total += 1
                    if shown < 40 then
                        shown += 1
                        local b = New("TextButton", {
                            Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.Card, Text = "",
                            AutoButtonColor = false, LayoutOrder = shown
                        }, SearchPage)
                        Round(b, 18)
                        Stroke(b, T.Stroke, 1, 0.3)
                        Interact(b)
                        Label(b, {
                            Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 0, 16),
                            Text = Tr(e.raw, "func"), Font = Enum.Font.GothamBold, TextSize = 12.5
                        })
                        local path = Tr(e.tab.Title, "tab")
                        if e.groupTitle then path = path .. "  >  " .. Tr(e.groupTitle, "func") end
                        Label(b, {
                            Position = UDim2.fromOffset(16, 25), Size = UDim2.new(1, -32, 0, 14), Text = path,
                            TextSize = 11, TextColor3 = T.Muted
                        })
                        b.MouseButton1Click:Connect(function() GoTo(e) end)
                    end
                end
            end
        end
        sHead.Text = total > 0 and (tostring(total) .. " " .. Tr("results", "ui")) or Tr("No results", "ui")
    end

    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = (SearchBox.Text or ""):lower():match("^%s*(.-)%s*$")
        if q == "" then
            SearchPage.Visible = false
            if W.ActiveTab then W.ActiveTab.Content.Visible = true end
        else
            if W.ActiveTab then W.ActiveTab.Content.Visible = false end
            SearchPage.Visible = true
            SearchPage.CanvasPosition = Vector2.new(0, 0)
            Render(q)
        end
    end)
    function W.ClearSearch()
        if SearchBox.Text ~= "" then SearchBox.Text = "" end
    end

    local Tip = New("Frame", {
        Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = C(14, 14, 17),
        BorderSizePixel = 0, Visible = false, ZIndex = 80,
    }, Gui)
    Round(Tip, 14)
    Rim(Tip)
    New("UIPadding", {
        PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 11),
        PaddingRight = UDim.new(0, 11)
    }, Tip)
    local tipLbl = Label(Tip, {
        Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, Text = "", TextSize = 11.5,
        TextWrapped = true, TextTruncate = Enum.TextTruncate.None, ZIndex = 81,
    })
    New("UISizeConstraint", { MaxSize = Vector2.new(224, math.huge) }, tipLbl)

    function W:Tooltip(inst, raw)
        if inst and raw and raw ~= "" then table.insert(W.Tips, { inst = inst, raw = raw }) end
    end

    local mousePos, hoverTip, hoverT = Vector2.new(-1, -1), nil, 0
    local function Within(o, p)
        local a, s = o.AbsolutePosition, o.AbsoluteSize
        return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
    end
    local function Reachable(o, p)
        local x = o
        while x and x ~= Gui do
            if x:IsA("GuiObject") and not x.Visible then return false end
            if x:IsA("ScrollingFrame") and not Within(x, p) then return false end
            x = x.Parent
        end
        return x == Gui
    end
    local function FindTip(p)
        for i = #W.Tips, 1, -1 do
            local t = W.Tips[i]
            if t.inst.Parent and Within(t.inst, p) and Reachable(t.inst, p) then return t end
        end
    end
    local function PlaceTip()
        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
        local s = Tip.AbsoluteSize
        local x = math.clamp(mousePos.X + 14, 4, math.max(vp.X - s.X - 4, 4))
        local y = mousePos.Y + 20
        if y + s.Y > vp.Y - 4 then y = mousePos.Y - s.Y - 10 end
        Tip.Position = UDim2.fromOffset(x, math.max(y, 4))
    end
    Conn(UIS.InputChanged, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        mousePos = Vector2.new(i.Position.X, i.Position.Y)
        local t = FindTip(mousePos)
        if t ~= hoverTip then
            hoverTip, hoverT = t, tick()
            Tip.Visible = false
        end
        if Tip.Visible then PlaceTip() end
    end)
    Conn(RunService.Heartbeat, function()
        if hoverTip then
            if not Tip.Visible and tick() - hoverT > 0.45 then
                tipLbl.Text = Tr(hoverTip.raw, "func")
                Tip.Visible = true
                PlaceTip()
            elseif Tip.Visible and not Reachable(hoverTip.inst, mousePos) then
                hoverTip = nil
                Tip.Visible = false
            end
        elseif Tip.Visible then
            Tip.Visible = false
        end
    end)

    function W:Section(name)
        local f = New("Frame", {
            Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = NextNav()
        }, Nav)
        local sl = Label(f, {
            Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -12, 1, -4), Text = "",
            Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = T.Muted
        })
        Loc(name, "tab", function(t) sl.Text = string.upper(t) end)
    end
    -- Custom vector tab icons: drawn from Roblox UI primitives (no old icon assets).
    local function DrawNavIcon(parent, kind)
        local root = New("Frame", { Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1,
            Position = UDim2.new(0, 17, 0.5, -11), BorderSizePixel = 0 }, parent)
        local parts = {}
        local function bar(x, y, w, h, rot, round)
            local f = New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                Rotation = rot or 0, BackgroundColor3 = T.Dim, BorderSizePixel = 0 }, root)
            if round ~= false then Round(f, math.min(w, h) / 2) end
            table.insert(parts, f)
            return f
        end
        local function ring(x, y, w, h, thick)
            local f = New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
                BackgroundTransparency = 1, BorderSizePixel = 0 }, root)
            Round(f, math.min(w, h) / 2)
            local st = New("UIStroke", { Color = T.Dim, Thickness = thick or 2 }, f)
            table.insert(parts, st)
            return f
        end
        if kind == "fish" then
            -- fishing rod + line + fish
            bar(2, 2, 3, 15, -28); bar(7, 1, 1, 12, -28)
            bar(9, 10, 1, 7, 0); bar(9, 16, 4, 1, -35)
            ring(13, 10, 7, 5, 1.8); bar(19, 11, 3, 3, 45)
        elseif kind == "sell" then
            ring(3, 3, 16, 16, 2); bar(10, 5, 2, 12, 0); bar(7, 8, 8, 2, 0)
            bar(8, 6, 6, 2, -25); bar(8, 14, 6, 2, -25)
        elseif kind == "reward" then
            bar(3, 7, 16, 12, 0); bar(2, 5, 18, 4, 0)
            bar(9, 5, 3, 14, 0); ring(6, 1, 5, 6, 1.6); ring(12, 1, 5, 6, 1.6)
        elseif kind == "orchard" then
            bar(10, 12, 3, 8, 0); ring(3, 3, 12, 12, 2); ring(11, 5, 8, 8, 1.6)
            bar(14, 1, 2, 5, -25)
        elseif kind == "warp" then
            ring(2, 1, 16, 20, 2); ring(6, 4, 8, 14, 1.5)
            bar(8, 10, 8, 2, 0); bar(13, 7, 4, 2, 45); bar(13, 13, 4, 2, -45)
        elseif kind == "eye" then
            ring(1, 5, 20, 12, 2); ring(8, 7, 6, 8, 2); bar(10, 9, 2, 4, 0)
        elseif kind == "settings" then
            ring(5, 5, 12, 12, 2); ring(9, 9, 4, 4, 2)
            bar(10, 0, 2, 5, 0); bar(10, 17, 2, 5, 0)
            bar(0, 10, 5, 2, 0); bar(17, 10, 5, 2, 0)
            bar(3, 3, 4, 2, 45); bar(15, 17, 4, 2, 45)
            bar(3, 17, 4, 2, -45); bar(15, 3, 4, 2, -45)
        else
            ring(3, 3, 16, 16, 2)
        end
        local function tint(color)
            for _, obj in ipairs(parts) do
                if obj:IsA("UIStroke") then obj.Color = color else obj.BackgroundColor3 = color end
            end
        end
        return root, tint
    end

    function W:Tab(tcfg)
        if type(tcfg) == "string" then tcfg = { Title = tcfg } end
        tcfg = tcfg or {}
        local Tab = {
            Title = type(tcfg.Title) == "table" and (tcfg.Title.EN or tcfg.Title.TH) or tcfg.Title or "Tab",
            _o = 0
        }
        function Tab:_ord() self._o += 1 return self._o end
        local active = false
        local btn = New("TextButton", {
            Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.Card2, BackgroundTransparency = 1,
            Text = "", AutoButtonColor = false, LayoutOrder = NextNav(),
        }, tcfg.Bottom and GetFooter() or Nav)
        Round(btn, 20)
        local bStroke = Stroke(btn, T.Stroke, 1, 1)
        Interact(btn)
        local bar = New("Frame", {
            Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 8, 0.5, -8), BackgroundColor3 = T.Accent,
            BorderSizePixel = 0, Visible = false
        }, btn)
        Round(bar, 2)
        local icon, tintIcon = DrawNavIcon(btn, tcfg.CustomIcon)
        local name = Label(btn, {
            Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -54, 1, 0), Text = "", TextColor3 = T.Dim,
            TextSize = 13, Font = Enum.Font.GothamSemibold
        })
        Loc(tcfg.Title or "Tab", "tab", function(t) name.Text = t end)
        local Page = New("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
            ScrollBarThickness = 2, ScrollBarImageColor3 = T.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        }, Content)
        New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, Page)
        New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, Page)
        local head = New("Frame", {
            Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, LayoutOrder = 0
        }, Page)
        local hT = Label(head, {
            Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, 0, 0, 24), Text = "",
            Font = Enum.Font.GothamBold, TextSize = 20
        })
        Loc(tcfg.Title or "Tab", "tab", function(t) hT.Text = t end)
        local hS = Label(head, {
            Position = UDim2.fromOffset(2, 27), Size = UDim2.new(1, 0, 0, 14), Text = "", TextSize = 12,
            TextColor3 = T.Dim
        })
        Loc(tcfg.Subtitle or "", "tab", function(t) hS.Text = t end)
        local ul = New("Frame", {
            Position = UDim2.fromOffset(2, 46), Size = UDim2.fromOffset(34, 3), BorderSizePixel = 0
        }, head)
        Round(ul, 2)
        AccentGrad(ul, 0)
        Tab.Content = Page
        Tab.Button = btn
        Themed(function()
            bar.BackgroundColor3 = T.Accent
            if active then
                bStroke.Color = T.Accent
                tintIcon(T.Accent)
            end
        end)
        local function SetActive(on)
            active = on
            Page.Visible = on
            bar.Visible = on
            Tween(btn, 0.18, { BackgroundTransparency = on and 0 or 1 })
            Tween(bStroke, 0.18, { Transparency = on and 0.35 or 1, Color = on and T.Accent or T.Stroke })
            Tween(name, 0.18, { TextColor3 = on and T.Text or T.Dim })
            tintIcon(on and T.Accent or T.Dim)
        end
        Tab.SetActive = SetActive
        function Tab:Activate()
            if W.ClearSearch then W.ClearSearch() end
            for _, t in ipairs(W.Tabs) do if t ~= self then t.SetActive(false) end end
            W.ActiveTab = self
            SetActive(true)
            Page.CanvasPosition = Vector2.new(0, 0)
            Page.Position = UDim2.fromOffset(0, 12)
            Tween(Page, 0.3, { Position = UDim2.fromOffset(0, 0) })
        end
        btn.MouseEnter:Connect(function()
            if W.ActiveTab ~= Tab then Tween(btn, 0.15, { BackgroundTransparency = 0.6 }) end
        end)
        btn.MouseLeave:Connect(function()
            if W.ActiveTab ~= Tab then Tween(btn, 0.15, { BackgroundTransparency = 1 }) end
        end)
        btn.MouseButton1Click:Connect(function() Tab:Activate() end)
        function Tab:Group(gtitle, side, gopts)
            if type(side) == "table" then gopts, side = side, side.Side end
            gopts = gopts or {}
            local host = Page
            if side == "Left" or side == "Right" then
                if not self._cols then
                    local cols = New("Frame", {
                        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1, LayoutOrder = self:_ord()
                    }, Page)
                    local l = New("Frame", {
                        Size = UDim2.new(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1
                    }, cols)
                    local r = New("Frame", {
                        Position = UDim2.new(0.5, 5, 0, 0), Size = UDim2.new(0.5, -5, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1
                    }, cols)
                    for _, f in ipairs({ l, r }) do
                        New("UIListLayout", {
                            SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10)
                        }, f)
                    end
                    self._cols = { Left = l, Right = r }
                end
                host = self._cols[side]
            end
            local card = New("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0, LayoutOrder = self:_ord(),
            }, host)
            Round(card, 22)
            Stroke(card, T.Stroke, 1, 0.3)
            New("UIPadding", {
                PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            }, card)
            New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, card)
            local n = 0
            local function ord() n += 1 return n end
            local gh
            local collapsible = gtitle ~= nil and gopts.Collapsible == true
            if gtitle then
                gh = New(collapsible and "TextButton" or "Frame",
                    collapsible
                        and {
                            Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = 0,
                            Text = "", AutoButtonColor = false
                        }
                        or { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = 0 },
                    card)
                local gb = New("Frame", {
                    Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(3, 12), BorderSizePixel = 0
                }, gh)
                Round(gb, 2)
                AccentGrad(gb, 90)
                local gl = Label(gh, {
                    Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0), Text = "",
                    Font = Enum.Font.GothamBold, TextSize = 13
                })
                Loc(gtitle, "func", function(t) gl.Text = t end)
            end
            local G = { Card = card }
            local collapsed = false
            if collapsible then
                local arrow = Label(gh, {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(16, 16),
                    Text = "v", TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Dim, Font = Enum.Font.GothamBold, TextSize = 12.5,
                })
                function G:SetCollapsed(v)
                    collapsed = v == true
                    for _, c in ipairs(card:GetChildren()) do
                        if c:IsA("GuiObject") and c ~= gh then c.Visible = not collapsed end
                    end
                    arrow.Text = collapsed and ">" or "v"
                end
                card.ChildAdded:Connect(function(c)
                    if collapsed and c:IsA("GuiObject") and c ~= gh then c.Visible = false end
                end)
                gh.MouseButton1Click:Connect(function() playClick() G:SetCollapsed(not collapsed) end)
                if gopts.Collapsed then G:SetCollapsed(true) end
            end
            function G:IsCollapsed() return collapsed end
            function G:Label(text)
                local l = Label(card, {
                    Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, Text = "",
                    TextColor3 = T.Dim, TextSize = 12, TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.None, LayoutOrder = ord(),
                })
                local setL = Loc(text or "", "func", function(t) l.Text = t end)
                return { Instance = l, Set = function(t) setL(t) end }
            end
            function G:Divider()
                New("Frame", {
                    Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92,
                    BorderSizePixel = 0, LayoutOrder = ord()
                }, card)
            end
            function G:Toggle(...)
                local o = Opts({ "Title", "Desc", "Default", "Callback", "Flag" }, ...)
                local cb = o.Callback or function() end
                local state = o.Default == true
                local desc = o.Desc
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, desc and 38 or 24), BackgroundTransparency = 1,
                    LayoutOrder = ord()
                }, card)
                local hit = New("TextButton", {
                    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""
                }, row)
                local tl = Label(row, {
                    Size = UDim2.new(1, -52, 0, 16), Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13
                })
                Loc(o.Title or "Toggle", "func", function(t) tl.Text = t end)
                if desc then
                    local dl = Label(row, {
                        Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, -52, 0, 14), Text = "",
                        TextSize = 11, TextColor3 = T.Dim
                    })
                    Loc(desc, "func", function(t) dl.Text = t end)
                end
                local pill = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(40, 20), BackgroundColor3 = C(58, 58, 62), Text = "",
                    AutoButtonColor = false
                }, row)
                Round(pill, 10)
                Stroke(pill, T.Stroke, 1, 0.5)
                Interact(pill, true)
                local knob = New("Frame", {
                    Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 3, 0.5, -7),
                    BackgroundColor3 = C(200, 200, 205), BorderSizePixel = 0
                }, pill)
                Round(knob, 7)
                local function paint(animate)
                    local pos = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
                    local col = state and T.Accent or C(58, 58, 62)
                    local kcol = state and Ink(T.Accent) or C(200, 200, 205)
                    if animate then
                        Tween(pill, 0.2, { BackgroundColor3 = col })
                        Tween(knob, 0.2, { Position = pos, BackgroundColor3 = kcol }, Enum.EasingStyle.Quint)
                    else
                        pill.BackgroundColor3 = col
                        knob.Position = pos
                        knob.BackgroundColor3 = kcol
                    end
                end
                Themed(function() paint(false) end)
                local function set(v, silent)
                    state = v == true
                    paint(true)
                    FlagSet(o.Flag, state)
                    if not silent then task.spawn(cb, state) end
                end
                pill.MouseButton1Click:Connect(function() set(not state) end)
                hit.MouseButton1Click:Connect(function() playClick() set(not state) end)
                FlagReg(o.Flag, state, set)
                return { Set = set, Get = function() return state end, Instance = row }
            end
            function G:Slider(...)
                local o = Opts({
                    "Title", "Min", "Max", "Default", "Suffix", "Callback", "Step", "Flag", "OnRelease"
                }, ...)
                local cb = o.Callback or function() end
                local min, max = o.Min or 0, o.Max or 100
                local step = (o.Step and o.Step > 0) and o.Step or 1
                local dec = 0
                if step % 1 ~= 0 then dec = #((tostring(step)):match("%.(%d+)") or "") end
                local fmt = "%." .. dec .. "f"
                local suffix = o.Suffix or ""
                local function snap(v)
                    v = math.clamp(v, min, max)
                    v = min + math.floor((v - min) / step + 0.5) * step
                    return tonumber(string.format(fmt, math.clamp(v, min, max)))
                end
                local val = snap(o.Default or min)
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = ord()
                }, card)
                local tl = Label(row, {
                    Size = UDim2.new(1, -80, 0, 16), Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13
                })
                Loc(o.Title or "Slider", "func", function(t) tl.Text = t end)
                local vl = Label(row, {
                    Position = UDim2.new(1, -80, 0, 0), Size = UDim2.fromOffset(80, 16),
                    TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBold, TextSize = 12,
                    TextColor3 = T.Accent
                })
                local track = New("Frame", {
                    Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 6),
                    BackgroundColor3 = T.Card2, BorderSizePixel = 0
                }, row)
                Round(track, 3)
                local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
                Round(fill, 3)
                AccentGrad(fill, 0)
                local knob = New("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WHITE, BorderSizePixel = 0
                }, track)
                Round(knob, 6)
                New("UIStroke", { Color = BLACK, Thickness = 2, Transparency = 0.75 }, knob)
                Themed(function() vl.TextColor3 = T.Accent end)
                local dragging, pending = false, false
                local function visual()
                    local r = (val - min) / math.max(max - min, 1e-9)
                    fill.Size = UDim2.fromScale(r, 1)
                    knob.Position = UDim2.fromScale(r, 0.5)
                    vl.Text = string.format(fmt, val) .. (suffix ~= "" and (" " .. suffix) or "")
                end
                visual()
                local function set(v, silent)
                    val = snap(tonumber(v) or val)
                    visual()
                    FlagSet(o.Flag, val)
                    if not silent then
                        if o.OnRelease and dragging then pending = true else task.spawn(cb, val) end
                    end
                end
                FlagReg(o.Flag, val, set)
                local hit = New("TextButton", {
                    Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 22),
                    BackgroundTransparency = 1, Text = ""
                }, row)
                local function fromX(x)
                    local r = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
                    set(min + (max - min) * r)
                end
                hit.InputBegan:Connect(function(i)
                    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        Page.ScrollingEnabled = false
                        Tween(knob, 0.15, { Size = UDim2.fromOffset(17, 17) }, Enum.EasingStyle.Back)
                        fromX(i.Position.X)
                    end
                end)
                Conn(UIS.InputChanged, function(i)
                    if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                        fromX(i.Position.X)
                    end
                end)
                Conn(UIS.InputEnded, function(i)
                    if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) and dragging then
                        dragging = false
                        Page.ScrollingEnabled = true
                        Tween(knob, 0.2, { Size = UDim2.fromOffset(12, 12) }, Enum.EasingStyle.Back)
                        if pending then
                            pending = false
                            task.spawn(cb, val)
                        end
                    end
                end)
                return { Set = set, Get = function() return val end, Instance = row }
            end
            function G:Dropdown(...)
                local o = Opts({ "Title", "Options", "Default", "Callback", "Flag", "Multi" }, ...)
                local cb = o.Callback or function() end
                local options = o.Options or {}
                local multi = o.Multi == true
                local sel, chosen = nil, {}
                if multi then
                    for _, v in ipairs(type(o.Default) == "table" and o.Default or {}) do chosen[v] = true end
                else
                    sel = o.Default
                    if sel == nil then sel = options[1] end
                end
                local open = false
                local CLOSED, ITEM, MAXV = 54, 30, 6
                local function listH() return math.min(#options, MAXV) * ITEM end
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, CLOSED), BackgroundTransparency = 1, ClipsDescendants = true,
                    LayoutOrder = ord()
                }, card)
                local tl = Label(row, {
                    Size = UDim2.new(1, 0, 0, 14), Text = "", TextSize = 12, TextColor3 = T.Dim
                })
                Loc(o.Title or "Dropdown", "func", function(t) tl.Text = t end)
                local box = New("TextButton", {
                    Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 32),
                    BackgroundColor3 = T.Card2, Text = "", AutoButtonColor = false
                }, row)
                Round(box, 16)
                Stroke(box, T.Stroke, 1, 0.3)
                Interact(box)
                local vl = Label(box, {
                    Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -38, 1, 0), Text = "",
                    Font = Enum.Font.GothamSemibold, TextSize = 12.5
                })
                local arrow = Label(box, {
                    Position = UDim2.new(1, -28, 0, 0), Size = UDim2.fromOffset(20, 32), Text = "v",
                    TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Dim,
                    Font = Enum.Font.GothamBold
                })
                local list = New("ScrollingFrame", {
                    Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, listH()), BackgroundTransparency = 1, BorderSizePixel = 0,
                    ScrollBarThickness = 2, ScrollBarImageColor3 = T.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
                }, row)
                New("UIListLayout", { Padding = UDim.new(0, 2) }, list)
                local entries = {}
                local function arr()
                    local t = {}
                    for _, v in ipairs(options) do if chosen[v] then t[#t + 1] = v end end
                    return t
                end
                local function display()
                    if multi then
                        local t = arr()
                        for i, v in ipairs(t) do t[i] = Tr(v, "func") end
                        return #t > 0 and table.concat(t, ", ") or Tr("None", "func")
                    end
                    return sel ~= nil and Tr(sel, "func") or Tr("None", "func")
                end
                local function paint()
                    for _, e in ipairs(entries) do
                        local on = (multi and chosen[e.opt]) or (not multi and sel == e.opt)
                        e.lbl.TextColor3 = on and T.Text or T.Dim
                        e.mark.Visible = on and true or false
                        e.mark.BackgroundColor3 = T.Accent
                    end
                    vl.Text = display()
                end
                Themed(paint)
                local function setOpen(v)
                    open = v
                    if v then
                        if W._ddOpen and W._ddOpen ~= setOpen then pcall(W._ddOpen, false) end
                        W._ddOpen = setOpen
                    elseif W._ddOpen == setOpen then
                        W._ddOpen = nil
                    end
                    Tween(row, 0.2, { Size = UDim2.new(1, 0, 0, v and (CLOSED + 4 + listH()) or CLOSED) })
                    arrow.Text = v and "^" or "v"
                end
                box.MouseButton1Click:Connect(function() setOpen(not open) end)
                local function emit()
                    local v = multi and arr() or sel
                    FlagSet(o.Flag, v)
                    return v
                end
                local function build()
                    for _, c in ipairs(list:GetChildren()) do
                        if c:IsA("TextButton") then c:Destroy() end
                    end
                    table.clear(entries)
                    for _, opt in ipairs(options) do
                        local ob = New("TextButton", {
                            Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.Card2,
                            BackgroundTransparency = 0.4, Text = "", AutoButtonColor = false
                        }, list)
                        Round(ob, 14)
                        Interact(ob)
                        local lbl = Label(ob, {
                            Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -34, 1, 0),
                            Text = Tr(opt, "func"), TextSize = 12, TextColor3 = T.Dim
                        })
                        local mark = New("Frame", {
                            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                            Size = UDim2.fromOffset(6, 6), BackgroundColor3 = T.Accent, BorderSizePixel = 0,
                            Visible = false
                        }, ob)
                        Round(mark, 3)
                        table.insert(entries, { opt = opt, lbl = lbl, mark = mark })
                        ob.MouseEnter:Connect(function() Tween(ob, 0.12, { BackgroundTransparency = 0 }) end)
                        ob.MouseLeave:Connect(function() Tween(ob, 0.12, {
                            BackgroundTransparency = 0.4
                        }) end)
                        ob.MouseButton1Click:Connect(function()
                            if multi then
                                chosen[opt] = (not chosen[opt]) or nil
                                paint()
                                task.spawn(cb, emit())
                            else
                                sel = opt
                                paint()
                                setOpen(false)
                                task.spawn(cb, emit())
                            end
                        end)
                    end
                    list.Size = UDim2.new(1, 0, 0, listH())
                    if open then row.Size = UDim2.new(1, 0, 0, CLOSED + 4 + listH()) end
                    paint()
                end
                build()
                table.insert(W.LangFns, function()
                    for _, e in ipairs(entries) do e.lbl.Text = Tr(e.opt, "func") end
                    paint()
                end)
                local function set(v, silent)
                    if multi then
                        chosen = {}
                        for _, x in ipairs(type(v) == "table" and v or {}) do chosen[x] = true end
                    else
                        sel = v
                    end
                    paint()
                    local out = emit()
                    if not silent then task.spawn(cb, out) end
                end
                FlagReg(o.Flag, multi and arr() or sel, set)
                local D = { Instance = row, Set = set }
                function D.Get() return multi and arr() or sel end
                function D.Refresh(newOptions, keep)
                    options = newOptions or {}
                    if keep == false then
                        chosen = {}
                        sel = (not multi) and options[1] or nil
                    elseif multi then
                        local nc = {}
                        for _, v in ipairs(options) do if chosen[v] then nc[v] = true end end
                        chosen = nc
                    else
                        local found = false
                        for _, v in ipairs(options) do if v == sel then found = true break end end
                        if not found then sel = options[1] end
                    end
                    build()
                end
                return D
            end
            function G:Button(...)
                local o = Opts({ "Title", "Desc", "Callback" }, ...)
                local cb = o.Callback or function() end
                local desc = o.Desc
                local h = desc and 46 or 36
                local b = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Card2, Text = "",
                    AutoButtonColor = false, LayoutOrder = ord()
                }, card)
                Round(b, desc and 18 or 18)
                local bs = Stroke(b, T.Stroke, 1, 0.3)
                Interact(b)
                local tl = Label(b, {
                    Position = UDim2.fromOffset(16, desc and 6 or 0),
                    Size = UDim2.new(1, -46, 0, desc and 16 or h), Text = "", Font = Enum.Font.GothamBold,
                    TextSize = 12.5
                })
                local setTl = Loc(o.Title or "Button", "func", function(t) tl.Text = t end)
                local dl, setDl
                if desc then
                    dl = Label(b, {
                        Position = UDim2.fromOffset(16, 24), Size = UDim2.new(1, -46, 0, 14), Text = "",
                        TextSize = 10.5, TextColor3 = T.Dim
                    })
                    setDl = Loc(desc, "func", function(t) dl.Text = t end)
                end
                local chev = Label(b, {
                    Position = UDim2.new(1, -30, 0, 0), Size = UDim2.fromOffset(16, h), Text = ">",
                    TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Dim,
                    Font = Enum.Font.GothamBold
                })
                b.MouseEnter:Connect(function()
                    Tween(b, 0.18, { BackgroundColor3 = T.Card2:Lerp(WHITE, 0.07) })
                    Tween(bs, 0.18, { Color = WHITE, Transparency = 0.6 })
                    Tween(chev, 0.18, { TextColor3 = T.Text })
                end)
                b.MouseLeave:Connect(function()
                    Tween(b, 0.18, { BackgroundColor3 = T.Card2 })
                    Tween(bs, 0.18, { Color = T.Stroke, Transparency = 0.3 })
                    Tween(chev, 0.18, { TextColor3 = T.Dim })
                end)
                b.MouseButton1Click:Connect(function() task.spawn(cb) end)
                return {
                    Instance = b,
                    SetTitle = function(t) setTl(t) end,
                    SetDesc = function(t) if setDl then setDl(t) end end,
                }
            end
            function G:Input(...)
                local o = Opts({ "Title", "Placeholder", "Default", "Callback", "Flag" }, ...)
                local cb = o.Callback
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, LayoutOrder = ord()
                }, card)
                local tl = Label(row, {
                    Size = UDim2.new(1, 0, 0, 14), Text = "", TextSize = 12, TextColor3 = T.Dim
                })
                Loc(o.Title or "Input", "func", function(t) tl.Text = t end)
                local tb = New("TextBox", {
                    Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.Card2,
                    Text = o.Default or "", PlaceholderText = "", PlaceholderColor3 = T.Muted,
                    Font = Enum.Font.GothamMedium, TextSize = 12.5, TextColor3 = T.Text, ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, row)
                Round(tb, 16)
                local ts = Stroke(tb, T.Stroke, 1, 0.3)
                New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, tb)
                Loc(o.Placeholder or "", "func", function(t) tb.PlaceholderText = t end)
                tb.Focused:Connect(function() Tween(ts, 0.15, { Color = T.Accent, Transparency = 0 }) end)
                tb.FocusLost:Connect(function()
                    Tween(ts, 0.15, { Color = T.Stroke, Transparency = 0.3 })
                    FlagSet(o.Flag, tb.Text)
                    if cb then task.spawn(cb, tb.Text) end
                end)
                local function set(v, silent)
                    tb.Text = tostring(v or "")
                    FlagSet(o.Flag, tb.Text)
                    if not silent and cb then task.spawn(cb, tb.Text) end
                end
                FlagReg(o.Flag, tb.Text, set)
                return { Instance = row, Set = set, Get = function() return tb.Text end }
            end
            function G:Keybind(...)
                local o = Opts({ "Title", "Default", "Callback", "Changed", "Flag" }, ...)
                local key = o.Default or Enum.KeyCode.Unknown
                local listening = false
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = ord()
                }, card)
                local tl = Label(row, {
                    Size = UDim2.new(1, -100, 1, 0), Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13
                })
                Loc(o.Title or "Keybind", "func", function(t) tl.Text = t end)
                local kb = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(92, 26), BackgroundColor3 = T.Card2, Text = "",
                    AutoButtonColor = false
                }, row)
                Round(kb, 13)
                local ks = Stroke(kb, T.Stroke, 1, 0.3)
                Interact(kb)
                local kl = Label(kb, {
                    Size = UDim2.fromScale(1, 1), Text = "", TextXAlignment = Enum.TextXAlignment.Center,
                    Font = Enum.Font.GothamBold, TextSize = 11.5
                })
                local function show()
                    kl.Text = key == Enum.KeyCode.Unknown and Tr("None", "func") or key.Name
                    kl.TextColor3 = T.Text
                    ks.Color = T.Stroke
                end
                show()
                table.insert(W.LangFns, function() if not listening then show() end end)
                local function set(k, silent)
                    if type(k) == "string" then
                        local ok, kc = pcall(function() return Enum.KeyCode[k] end)
                        k = ok and kc or Enum.KeyCode.Unknown
                    end
                    if typeof(k) ~= "EnumItem" then k = Enum.KeyCode.Unknown end
                    key = k
                    show()
                    FlagSet(o.Flag, key.Name)
                    if not silent and o.Changed then task.spawn(o.Changed, key) end
                end
                FlagReg(o.Flag, key.Name, set)
                kb.MouseButton1Click:Connect(function()
                    listening = true
                    W.Listening = true
                    kl.Text = "..."
                    kl.TextColor3 = T.Accent
                    ks.Color = T.Accent
                end)
                Conn(UIS.InputBegan, function(i, gpe)
                    if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    if listening then
                        listening = false
                        task.defer(function() W.Listening = false end)
                        if i.KeyCode == Enum.KeyCode.Escape then show()
                        elseif i.KeyCode == Enum.KeyCode.Backspace then set(Enum.KeyCode.Unknown)
                        else set(i.KeyCode) end
                        return
                    end
                    if not gpe and not W.Listening and key ~= Enum.KeyCode.Unknown and i.KeyCode == key and o.Callback then
                        task.spawn(o.Callback, key)
                    end
                end)
                return { Instance = row, Set = set, Get = function() return key end }
            end

            function G:Paragraph(...)
                local o = Opts({ "Title", "Content" }, ...)
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1, LayoutOrder = ord()
                }, card)
                New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, row)
                if o.Title then
                    local tl = Label(row, {
                        Size = UDim2.new(1, 0, 0, 16), Text = "", Font = Enum.Font.GothamBold,
                        TextSize = 13, LayoutOrder = 1
                    })
                    Loc(o.Title, "func", function(t) tl.Text = t end)
                end
                local bl = Label(row, {
                    Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, Text = "", TextColor3 = T.Dim,
                    TextSize = 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2,
                })
                local setC = Loc(o.Content or "", "func", function(t) bl.Text = t end)
                return { Instance = row, Set = function(t) setC(t) end }
            end

            function G:Code(...)
                local o = Opts({ "Title", "Content" }, ...)
                local box = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = C(14, 14, 17), BorderSizePixel = 0, LayoutOrder = ord()
                }, card)
                Round(box, 16)
                Stroke(box, T.Stroke, 1, 0.3)
                New("UIPadding", {
                    PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)
                }, box)
                New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, box)
                local bar = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 1
                }, box)
                local tl = Label(bar, {
                    Size = UDim2.new(1, -64, 1, 0), Text = "", Font = Enum.Font.GothamBold, TextSize = 12,
                    TextColor3 = T.Dim
                })
                Loc(o.Title or "", "func", function(t) tl.Text = t end)
                local cbtn = New("TextButton", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
                    Size = UDim2.fromOffset(62, 22), BackgroundColor3 = T.Card2, Text = "",
                    AutoButtonColor = false
                }, bar)
                Round(cbtn, 11)
                Stroke(cbtn, T.Stroke, 1, 0.3)
                Interact(cbtn)
                local cl = Label(cbtn, {
                    Size = UDim2.fromScale(1, 1), Text = "", TextXAlignment = Enum.TextXAlignment.Center,
                    Font = Enum.Font.GothamBold, TextSize = 11
                })
                local copied = false
                local function copyText() cl.Text = Tr(copied and "Copied" or "Copy", "func") end
                copyText()
                table.insert(W.LangFns, copyText)
                local body = Label(box, {
                    Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, Text = "", TextColor3 = T.Text,
                    Font = o.Font or Enum.Font.Code, TextSize = 12, TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.None, LayoutOrder = 2,
                })
                local current = ""
                local setC = Loc(o.Content or "", "func", function(t) current = t body.Text = t end)
                cbtn.MouseButton1Click:Connect(function()
                    local fn = setclipboard or toclipboard
                    if fn and pcall(fn, current) then
                        copied = true
                        copyText()
                        task.delay(1.2, function() copied = false if cbtn.Parent then copyText() end end)
                    else
                        W:Notify({
                            Title = "Copy", Content = "executor ไม่รองรับ setclipboard", Type = "Error",
                            Force = true
                        })
                    end
                end)
                return { Instance = box, Set = function(t) setC(t) end, Get = function() return current end }
            end

            function G:Progress(...)
                local o = Opts({ "Title", "Min", "Max", "Default", "Suffix", "Percent" }, ...)
                local min, max = o.Min or 0, o.Max or 100
                local val = math.clamp(o.Default or min, min, max)
                local row = New("Frame", {
                    Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = ord()
                }, card)
                local tl = Label(row, {
                    Size = UDim2.new(1, -90, 0, 16), Text = "", Font = Enum.Font.GothamSemibold, TextSize = 13
                })
                local setTl = Loc(o.Title or "Progress", "func", function(t) tl.Text = t end)
                local vl = Label(row, {
                    Position = UDim2.new(1, -90, 0, 0), Size = UDim2.fromOffset(90, 16),
                    TextXAlignment = Enum.TextXAlignment.Right, Font = Enum.Font.GothamBold, TextSize = 12,
                    TextColor3 = T.Accent
                })
                Themed(function() vl.TextColor3 = T.Accent end)
                local track = New("Frame", {
                    Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 8),
                    BackgroundColor3 = T.Card2, BorderSizePixel = 0
                }, row)
                Round(track, 4)
                local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, track)
                Round(fill, 4)
                AccentGrad(fill, 0)
                local function ratio() return (val - min) / math.max(max - min, 1e-9) end
                local function text()
                    if o.Percent == false then
                        return string.format("%g", val) .. ((o.Suffix and o.Suffix ~= "") and (" " .. o.Suffix) or "")
                    end
                    return string.format("%d%%", math.floor(ratio() * 100 + 0.5))
                end
                fill.Size = UDim2.fromScale(ratio(), 1)
                vl.Text = text()
                local function set(v)
                    val = math.clamp(tonumber(v) or val, min, max)
                    Tween(fill, 0.25, { Size = UDim2.fromScale(ratio(), 1) })
                    vl.Text = text()
                end
                return {
                    Instance = row, Set = set, Get = function() return val end,
                    SetTitle = function(t) setTl(t) end
                }
            end

            for _, nm in ipairs({
                "Toggle", "Slider", "Dropdown", "Button", "Input", "Keybind", "Paragraph", "Code", "Progress"
            }) do
                local orig = G[nm]
                G[nm] = function(self, ...)
                    local r = orig(self, ...)
                    local first = ...
                    local opt = type(first) == "table" and first or {}
                    local raw = type(first) == "table" and first.Title or first
                    if type(r) == "table" and r.Instance then
                        if raw ~= nil and raw ~= "" then
                            table.insert(W.Index, {
                                raw = raw, inst = r.Instance, tab = Tab, group = G, groupTitle = gtitle
                            })
                        end
                        if opt.Tooltip then W:Tooltip(r.Instance, opt.Tooltip) end
                    end
                    return r
                end
            end
            return G
        end
        table.insert(W.Tabs, Tab)
        if #W.Tabs == 1 then Tab:Activate() end
        return Tab
    end
    function W:Select(titleOrTab)
        for _, t in ipairs(W.Tabs) do
            if t == titleOrTab or t.Title == titleOrTab then t:Activate() return end
        end
    end
    function W:BuildHome(tab)
        local page = tab.Content
        local startTime = tick()
        local gc = New("Frame", {
            Size = UDim2.new(1, 0, 0, 80), BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0,
            LayoutOrder = tab:_ord()
        }, page)
        Round(gc, 22)
        Stroke(gc, T.Stroke, 1, 0.3)
        local gbar = New("Frame", {
            Position = UDim2.fromOffset(0, 16), Size = UDim2.fromOffset(4, 48), BorderSizePixel = 0
        }, gc)
        Round(gbar, 2)
        AccentGrad(gbar, 90)
        local greet = Label(gc, {
            Position = UDim2.fromOffset(20, 16), Size = UDim2.new(0.5, 0, 0, 14), Text = Greeting(),
            TextSize = 12, TextColor3 = T.Muted
        })
        Label(gc, {
            Position = UDim2.fromOffset(20, 34), Size = UDim2.new(0.5, 0, 0, 28), Text = LP.DisplayName,
            Font = Enum.Font.GothamBold, TextSize = 18
        })
        local clock = Label(gc, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 14),
            Size = UDim2.fromOffset(160, 26), TextXAlignment = Enum.TextXAlignment.Right,
            Font = Enum.Font.GothamBold, TextSize = 21
        })
        local date = Label(gc, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 46),
            Size = UDim2.fromOffset(160, 14), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 11.5,
            TextColor3 = T.Muted
        })
        local game_ = New("Frame", {
            Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0,
            ClipsDescendants = true, LayoutOrder = tab:_ord()
        }, page)
        Round(game_, 24)
        Stroke(game_, T.Stroke, 1, 0.3)
        local iconUrl = "rbxthumb://type=GameIcon&id=" .. tostring(game.GameId) .. "&w=150&h=150"
        local banner = New("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0.7, 1),
            BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = iconUrl,
            ImageTransparency = 0.78
        }, game_)
        New("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)
            })
        }, banner)
        local thumb = New("ImageLabel", {
            Position = UDim2.fromOffset(18, 22), Size = UDim2.fromOffset(86, 86), BackgroundColor3 = T.Card2,
            ScaleType = Enum.ScaleType.Crop, Image = iconUrl
        }, game_)
        Round(thumb, 22)
        local gName = Label(game_, {
            Position = UDim2.fromOffset(120, 28), Size = UDim2.new(1, -136, 0, 22), Text = "Loading...",
            Font = Enum.Font.GothamBold, TextSize = 15
        })
        local gBy = Label(game_, {
            Position = UDim2.fromOffset(120, 52), Size = UDim2.new(1, -136, 0, 14), Text = "", TextSize = 11.5,
            TextColor3 = T.Muted
        })
        local function Pill(x, w, text)
            local p = New("Frame", {
                Position = UDim2.fromOffset(x, 80), Size = UDim2.fromOffset(w, 24),
                BackgroundColor3 = T.Card2, BackgroundTransparency = 0.2, BorderSizePixel = 0
            }, game_)
            Round(p, 12)
            Stroke(p, T.Stroke, 1, 0.3)
            return Label(p, {
                Size = UDim2.fromScale(1, 1), Text = text, TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Dim
            })
        end
        Pill(120, 124, "ID " .. tostring(game.PlaceId))
        local pillPl = Pill(252, 96, "Players 0/0")
        task.spawn(function()
            local ok, info = pcall(function() return Market:GetProductInfo(game.PlaceId) end)
            if ok and info and gName.Parent then
                gName.Text = info.Name or gName.Text
                gBy.Text = "by " .. ((info.Creator and info.Creator.Name) or "Roblox")
            end
        end)
        local grid = New("Frame", {
            Size = UDim2.new(1, 0, 0, 144), BackgroundTransparency = 1, LayoutOrder = tab:_ord()
        }, page)
        New("UIGridLayout", {
            CellSize = UDim2.new(0.5, -5, 0, 67), CellPadding = UDim2.fromOffset(10, 10),
            SortOrder = Enum.SortOrder.LayoutOrder
        }, grid)
        local function Stat(label, idx)
            local c = New("Frame", {
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0, LayoutOrder = idx
            }, grid)
            Round(c, 20)
            Stroke(c, T.Stroke, 1, 0.3)
            local b = New("Frame", {
                Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(3, 42), BorderSizePixel = 0
            }, c)
            Round(b, 2)
            AccentGrad(b, 90)
            local sn = Label(c, {
                Position = UDim2.fromOffset(24, 12), Size = UDim2.new(1, -32, 0, 14), Text = "",
                TextSize = 11.5, TextColor3 = T.Muted
            })
            Loc(label, "ui", function(t) sn.Text = t end)
            return Label(c, {
                Position = UDim2.fromOffset(24, 32), Size = UDim2.new(1, -32, 0, 22), Text = "-",
                Font = Enum.Font.GothamBold, TextSize = 14
            })
        end
        local sPlayers = Stat("Players", 1)
        local sTime    = Stat("Session time", 2)
        local sFps     = Stat("FPS", 3)
        local sPing    = Stat("Ping", 4)
        local perf = New("Frame", {
            Size = UDim2.new(1, 0, 0, 124), BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0,
            LayoutOrder = tab:_ord()
        }, page)
        Round(perf, 22)
        Stroke(perf, T.Stroke, 1, 0.3)
        local pt = Label(perf, {
            Position = UDim2.fromOffset(18, 12), Size = UDim2.new(0.6, 0, 0, 14), Text = "",
            Font = Enum.Font.GothamBold, TextSize = 12
        })
        Loc("Performance (FPS)", "ui", function(t) pt.Text = t end)
        local avgLbl = Label(perf, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12),
            Size = UDim2.fromOffset(140, 14), TextXAlignment = Enum.TextXAlignment.Right, Text = "Avg - FPS",
            TextSize = 11.5, TextColor3 = T.Dim
        })
        local chart = New("Frame", {
            Position = UDim2.fromOffset(18, 38), Size = UDim2.new(1, -36, 0, 72), BackgroundTransparency = 1,
            ClipsDescendants = true
        }, perf)
        local N = 36
        local bars, hist = {}, {}
        for i = 1, N do
            hist[i] = 0
            local b = New("Frame", {
                AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / N, 1, 1, 0),
                Size = UDim2.new(1 / N, -2, 0.05, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0
            }, chart)
            Round(b, 2)
            bars[i] = b
        end
        Themed(function()
            for _, b in ipairs(bars) do b.BackgroundColor3 = T.Accent end
        end)
        table.insert(W.Updaters, function(fps, ping)
            greet.Text = Tr(Greeting(), "ui")
            clock.Text = os.date("%H:%M")
            date.Text = os.date("%d / %m / %Y")
            local cnt, mx = #Players:GetPlayers(), Players.MaxPlayers
            sPlayers.Text = tostring(cnt)
            pillPl.Text = (Tr("Players", "ui") .. " %d/%d"):format(cnt, mx)
            local e = math.floor(tick() - startTime)
            sTime.Text = ("%02d:%02d:%02d"):format(math.floor(e / 3600), math.floor(e / 60) % 60, e % 60)
            sFps.Text = tostring(fps)
            sFps.TextColor3 = fps < 25 and T.Danger or T.Accent
            sPing.Text = ping and (tostring(ping) .. " ms") or "-"
            sPing.TextColor3 = (ping and ping > 150) and T.Danger or T.Accent
            sTime.TextColor3 = T.Text
            sPlayers.TextColor3 = T.Text
            table.remove(hist, 1)
            table.insert(hist, fps)
            local sum, mxv = 0, 60
            for _, v in ipairs(hist) do sum += v if v > mxv then mxv = v end end
            avgLbl.Text = (Tr("Avg", "ui") .. " %d FPS"):format(math.floor(sum / N + 0.5))
            for i, b in ipairs(bars) do
                b.Size = UDim2.new(1 / N, -2, math.clamp(hist[i] / mxv, 0.04, 1), 0)
            end
        end)
    end
    function W:BuildDiscord(tab, dcfg)
        if type(dcfg) == "string" then dcfg = { Invite = dcfg } end
        dcfg = dcfg or {}
        local code = tostring(dcfg.Invite or ""):match("([%w%-_]+)/*$")
        if not code then return end
        local interval = math.max(tonumber(dcfg.Refresh) or 60, 30)
        local link = "https://discord.gg/" .. code
        W:AddTranslations({
            ["Online"] = "ออนไลน์", ["Offline"] = "ออฟไลน์", ["Members"] = "สมาชิก", ["Join"] = "เข้าร่วม",
            ["Updated"] = "อัปเดต", ["Discord unavailable"] = "ดึงข้อมูล Discord ไม่ได้",
            ["Invite link copied"] = "คัดลอกลิงก์เชิญแล้ว", ["Opening in Discord"] = "กำลังเปิดใน Discord",
        })

        local card = New("Frame", {
            Size = UDim2.new(1, 0, 0, 134), BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0,
            ClipsDescendants = true, LayoutOrder = tab:_ord(),
        }, tab.Content)
        Round(card, 24)
        Stroke(card, T.Stroke, 1, 0.3)

        local iconHost = New("Frame", {
            Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = T.Card2,
            BorderSizePixel = 0
        }, card)
        Round(iconHost, 30)
        local initial = Label(iconHost, {
            Size = UDim2.fromScale(1, 1), Text = "D", Font = Enum.Font.GothamBold, TextSize = 22,
            TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = T.Dim
        })
        local nameL = Label(card, {
            Position = UDim2.fromOffset(92, 22), Size = UDim2.new(1, -204, 0, 20), Text = "Discord",
            Font = Enum.Font.GothamBold, TextSize = 14
        })
        Label(card, {
            Position = UDim2.fromOffset(92, 44), Size = UDim2.new(1, -204, 0, 14),
            Text = "discord.gg/" .. code, TextSize = 11.5, TextColor3 = T.Muted
        })

        local joinB = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 18), Size = UDim2.fromOffset(88, 30),
            BorderSizePixel = 0, Text = "", AutoButtonColor = false,
        }, card)
        Round(joinB, 15)
        AccentGrad(joinB, 90)
        Interact(joinB)
        local jl = Label(joinB, {
            Size = UDim2.fromScale(1, 1), Text = "", TextXAlignment = Enum.TextXAlignment.Center,
            Font = Enum.Font.GothamBold, TextSize = 12.5, TextColor3 = WHITE
        })
        Themed(function() jl.TextColor3 = Ink(T.Accent) end)
        Loc("Join", "func", function(t) jl.Text = t end)

        local row = New("Frame", {
            Position = UDim2.fromOffset(18, 88), Size = UDim2.new(1, -36, 0, 16), BackgroundTransparency = 1
        }, card)
        New("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 16),
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder
        }, row)
        local function stat(order)
            return Label(row, {
                Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, Text = "", RichText = true,
                TextSize = 12, TextColor3 = T.Dim, TextTruncate = Enum.TextTruncate.None, LayoutOrder = order,
            })
        end
        local lOn, lOff, lAll = stat(1), stat(2), stat(3)
        local lUp = Label(card, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 88),
            Size = UDim2.fromOffset(90, 16), TextXAlignment = Enum.TextXAlignment.Right, Text = "",
            TextSize = 10.5, TextColor3 = T.Muted
        })

        local track = New("Frame", {
            Position = UDim2.fromOffset(18, 114), Size = UDim2.new(1, -36, 0, 6), BackgroundColor3 = T.Card2,
            BorderSizePixel = 0
        }, card)
        Round(track, 3)
        local fill = New("Frame", {
            Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Ok, BorderSizePixel = 0
        }, track)
        Round(fill, 3)

        local info, failed, iconShown = nil, false, nil
        local function fmt(n)
            local s = tostring(math.floor(tonumber(n) or 0))
            local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
            return (r:gsub("^,", ""))
        end
        local function render()
            if info then
                local ok, off, dim = Hex(T.Ok), Hex(T.Muted), Hex(T.Dim)
                lOn.Text  = ('<font color="%s">●</font> %s <b>%s</b>'):format(ok, Tr("Online", "func"), fmt(info.online))
                lOff.Text = ('<font color="%s">●</font> %s <b>%s</b>'):format(off, Tr("Offline", "func"), fmt(math.max(info.total - info.online, 0)))
                lAll.Text = ('<font color="%s">●</font> %s <b>%s</b>'):format(dim, Tr("Members", "func"), fmt(info.total))
                lUp.Text = Tr("Updated", "func") .. " " .. info.at
                nameL.Text = info.name
                local r = info.total > 0 and math.clamp(info.online / info.total, 0, 1) or 0
                Tween(fill, 0.5, { Size = UDim2.fromScale(r, 1) })
            elseif failed then
                lOn.Text, lOff.Text, lAll.Text, lUp.Text = Tr("Discord unavailable", "func"), "", "", ""
            else
                lOn.Text, lOff.Text, lAll.Text, lUp.Text = "Loading...", "", "", ""
            end
        end
        render()
        table.insert(W.LangFns, render)
        Themed(function() Tween(fill, 0.01, { BackgroundColor3 = T.Ok }) end)

        local function httpGet(url)
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if ok and type(body) == "string" and body ~= "" then return body end
            local req = (syn and syn.request) or http_request or request or (fluxus and fluxus.request)
            if req then
                local ok2, res = pcall(req, { Url = url, Method = "GET" })
                if ok2 and type(res) == "table" and res.Body and (res.StatusCode or 200) < 400 then return res.Body end
            end
        end
        local function refresh()
            local body = httpGet("https://discord.com/api/v10/invites/" .. code .. "?with_counts=true")
            local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
            if ok and type(data) == "table" and type(data.guild) == "table" then
                local g, p = data.guild, (type(data.profile) == "table" and data.profile or {})
                info = {
                    name = g.name or "Discord",
                    online = tonumber(data.approximate_presence_count) or tonumber(p.online_count) or 0,
                    total = tonumber(data.approximate_member_count) or tonumber(p.member_count) or 0,
                    at = os.date("%H:%M"),
                }
                failed = false
                if g.id and g.icon and iconShown ~= g.icon then
                    iconShown = g.icon
                    ApplyLogo(iconHost, function() initial.Visible = false end,
                        ("https://cdn.discordapp.com/icons/%s/%s.png?size=128"):format(g.id, g.icon), 0)
                end
            else
                failed = info == nil
            end
        end
        task.spawn(function()
            while card.Parent and not W.Unloaded do
                refresh()
                render()
                task.wait(failed and 15 or interval)
            end
        end)

        joinB.MouseButton1Click:Connect(function()
            task.spawn(function()
                local req = (syn and syn.request) or http_request or request or (fluxus and fluxus.request)
                local opened = false
                if req then
                    opened = pcall(function()
                        local r = req({
                            Url = "http://127.0.0.1:6463/rpc?v=1", Method = "POST",
                            Headers = {
                                ["Content-Type"] = "application/json", Origin = "https://discord.com"
                            },
                            Body = HttpService:JSONEncode({
                                cmd = "INVITE_BROWSER", args = { code = code },
                                nonce = HttpService:GenerateGUID(false)
                            }),
                        })
                        if type(r) == "table" and r.StatusCode and r.StatusCode >= 400 then error("rpc failed") end
                    end)
                end
                if opened then
                    W:Notify({
                        Title = "Discord", Content = "Opening in Discord", Type = "Success", Force = true
                    })
                    return
                end
                local fn = setclipboard or toclipboard
                if fn and pcall(fn, link) then
                    W:Notify({
                        Title = "Discord", Content = "Invite link copied", Type = "Success", Force = true
                    })
                else
                    W:Notify({ Title = "Discord", Content = link, Force = true, Duration = 6 })
                end
            end)
        end)
    end
    function W:BuildSettings(tab)
        local ap = tab:Group("Appearance", "Left")
        ap:Slider({
            Title = "UI Size", Min = 25, Max = 200, Step = 5, Default = 100, Suffix = "%",
            Flag = "UI.Scale", OnRelease = true,
            Callback = function(v) W:SetUIScale(v / 100) end,
        })
        ap:Dropdown({
            Title = "Quick size", Options = {
                "25%", "50%", "75%", "100%", "125%", "150%", "200%"
            }, Default = "100%",
            Callback = function(v) W:SetUIScale(tonumber((v:gsub("%%", ""))) / 100) end,
        })
        ap:Toggle({
            Title = "Auto-fit to screen", Desc = "Shrink UI automatically on small screens", Default = true, Flag = "UI.AutoFit",
            Callback = function(v) W.AutoFit = v W:Rescale() end,
        })
        ap:Dropdown({
            Title = "Accent color", Options = Flexozy.AccentNames, Default = W.AccentName, Flag = "UI.Accent",
            Callback = function(v) W:SetAccent(v) end,
        })
        ap:Slider({
            Title = "Window opacity", Min = 40, Max = 100, Step = 1, Default = 97, Suffix = "%", Flag = "UI.Opacity",
            Callback = function(v) W:SetOpacity(v / 100) end,
        })

        local lg = tab:Group("Language", "Left")
        lg:Dropdown({
            Title = "Language", Options = { "English", "ไทย" }, Default = W.Lang == "TH" and "ไทย" or "English", Flag = "UI.Lang",
            Callback = function(v) W:SetLanguage(v) end,
        })
        lg:Dropdown({
            Title = "Language scope", Options = { "All", "Tabs", "Functions" }, Default = W.LangScope, Flag = "UI.LangScope",
            Callback = function(v) W:SetLanguageScope(v) end,
        })
        lg:Label("All = everything, Tabs = tab names only, Functions = features only")

        local ab = tab:Group("About", "Left")
        ab:Label("Flexozy UI v" .. Flexozy.Version)
        local function keyText()
            return Tr("Toggle key", "func") .. ": " .. (W.Key == Enum.KeyCode.Unknown and Tr("None", "func") or W.Key.Name)
        end
        local keyLbl = ab:Label(keyText())
        table.insert(W.LangFns, function() keyLbl.Set(keyText()) end)

        local it = tab:Group("Interface", "Right")
        it:Toggle({
            Title = "Show FPS / MS pill", Desc = "FPS and ping bar at the top of the screen (click it to open/close the menu)", Default = W._pillPref, Flag = "UI.StatsPill",
            Callback = function(v) W:SetPillVisible(v) end,
        })
        it:Toggle({
            Title = "Notifications", Default = true, Flag = "UI.Notify",
            Callback = function(v) W.NotifyEnabled = v end,
        })
        it:Keybind({
            Title = "Toggle UI key", Default = W.Key, Flag = "UI.ToggleKey",
            Changed = function(k)
                W.Key = k
                keyLbl.Set(keyText())
            end,
        })
        it:Button({
            Title = "Unload UI", Desc = "Close and disconnect everything",
            Callback = function() W:Unload() end
        })

        local pr = tab:Group("Protection", "Right")
        pr:Toggle({
            Title = "Anti-AFK", Desc = "Prevents the 20-minute idle kick", Default = true, Flag = "UI.AntiAfk",
            Tooltip = "Simulates input so Roblox does not kick you for idling",
            Callback = function(v) W:SetAntiAfk(v) end,
        })
        pr:Toggle({
            Title = "Auto rejoin", Desc = "Rejoin automatically if disconnected or kicked", Default = false, Flag = "UI.AutoRejoin",
            Callback = function(v) W:SetAutoRejoin(v) end,
        })
        W:SetAntiAfk(true)

        local cf = tab:Group("Config", "Right", { Collapsible = true })
        cf:Toggle({
            Title = "Auto-save", Desc = "Save settings automatically", Default = W.AutoSave, Flag = "UI.AutoSave",
            Callback = function(v) W.AutoSave = v end,
        })
        local cfgDD, cfgInput
        local function refreshCfgs()
            local list = W:ListConfigs()
            cfgDD.Refresh(list, true)
            if table.find(list, W.ConfigName) then cfgDD.Set(W.ConfigName, true) end
            return list
        end
        local initialCfgs = W:ListConfigs()
        cfgDD = cf:Dropdown({
            Title = "Saved configs", Options = initialCfgs,
            Default = table.find(initialCfgs, W.ConfigName) and W.ConfigName or nil,
            Callback = function(v)
                if v and v ~= "" then
                    W.ConfigName = v
                    if cfgInput then cfgInput.Set(v, true) end
                end
            end,
        })
        cf:Button({
            Title = "Refresh list", Desc = "Reload saved configs",
            Callback = function()
                local list = refreshCfgs()
                W:Notify({
                    Title = "Config", Content = Tr("Saved configs", "ui") .. ": " .. tostring(#list), Force = true
                })
            end,
        })
        cfgInput = cf:Input({
            Title = "Config name", Placeholder = "default", Default = W.ConfigName,
            Callback = function(t)
                t = tostring(t):gsub("[^%w_%-]", "")
                if t == "" then t = "default" end
                W.ConfigName = t
                refreshCfgs()
            end,
        })
        cf:Button({
            Title = "Save config", Desc = "Save all values to a file",
            Callback = function()
                local ok, err = W:SaveConfig()
                if ok then refreshCfgs() end
                W:Notify({
                    Title = "Config",
                    Content = ok and (Tr("Saved", "ui") .. ": " .. W.ConfigName) or tostring(err),
                    Type = ok and "Success" or "Error", Force = true
                })
            end,
        })
        cf:Button({
            Title = "Load config", Desc = "Load values from the file",
            Callback = function()
                local ok, err = W:LoadConfig()
                W:Notify({
                    Title = "Config",
                    Content = ok and (Tr("Loaded", "ui") .. ": " .. W.ConfigName) or tostring(err),
                    Type = ok and "Success" or "Error", Force = true
                })
            end,
        })
        cf:Button({
            Title = "Reset UI settings", Desc = "Restore UI options to default",
            Callback = function()
                W:ResetSettings()
                W:Notify({ Title = "Config", Content = "UI settings reset", Force = true })
            end,
        })
    end

    -- toasts: bottom-center glass cards, same as the key system
    local toastHost = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28),
        Size = UDim2.fromOffset(320, 400), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50,
    }, Gui)
    New("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
    }, toastHost)
    local toastN, toasts = 0, {}
    function W:Notify(n)
        n = n or {}
        if not W.NotifyEnabled and not n.Force then return end
        local kind = n.Type
        local ink = kind == "Warning" and C(255, 214, 150) or (kind == "Error" and C(255, 140, 140) or T.Text)
        local ic = (kind == "Warning" or kind == "Error") and "warn" or (kind == "Success" and "check" or "info")
        local dur = n.Duration or 3
        playNotify(0.4)
        toastN += 1
        while #toasts >= 4 do
            local old = table.remove(toasts, 1)
            pcall(function() old:Destroy() end)
        end
        local slot = New("Frame", {
            Size = UDim2.fromOffset(300, 56), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = toastN
        }, toastHost)
        table.insert(toasts, slot)
        local cg = New("CanvasGroup", {
            Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 26),
            BackgroundColor3 = C(18, 18, 21), BackgroundTransparency = 0.06, BorderSizePixel = 0,
            GroupTransparency = 1,
        }, slot)
        Round(cg, 28)
        Rim(cg, { { 0, 0.78 }, { 0.5, 0.9 }, { 1, 0.74 } })
        local badge = New("Frame", {
            Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(32, 32),
            BackgroundColor3 = ink, BackgroundTransparency = 0.86, BorderSizePixel = 0,
        }, cg)
        Round(badge, 16)
        ToastIcon(badge, ic, 16, 8, 8, ink)
        Label(cg, {
            Position = UDim2.fromOffset(54, 10), Size = UDim2.fromOffset(232, 18),
            Text = Tr(n.Title or "Notice", "ui"), Font = Enum.Font.GothamBold, TextSize = 13
        })
        Label(cg, {
            Position = UDim2.fromOffset(54, 29), Size = UDim2.fromOffset(232, 16),
            Text = Tr(n.Content or "", "ui"), TextSize = 12, TextColor3 = T.Dim
        })
        Tween(cg, 0.42, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 }, Enum.EasingStyle.Quint)
        task.delay(dur, function()
            if not (slot and slot.Parent) then return end
            local tw = Tween(cg, 0.35, {
                Position = UDim2.fromOffset(0, 14), GroupTransparency = 1
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            tw.Completed:Connect(function()
                local idx = table.find(toasts, slot)
                if idx then table.remove(toasts, idx) end
                slot:Destroy()
            end)
        end)
    end
    function W:SetUIScale(p)
        p = math.clamp(tonumber(p) or 1, 0.25, 3)
        W.UserScale = p
        local s = W.Setters["UI.Scale"]
        if s then pcall(s, p * 100, true) end
        if W.Shown then
            Tween(Scale, 0.18, { Scale = TargetScale() }, Enum.EasingStyle.Quad)
        else
            Scale.Scale = TargetScale()
        end
    end
    function W:SetAccent(c)
        local col, nm = ToColor(c)
        if not col then return end
        T.Accent = col
        W.AccentName = nm or "Custom"
        for _, fn in ipairs(W.ThemeFns) do pcall(fn) end
        if nm and W.Setters["UI.Accent"] then pcall(W.Setters["UI.Accent"], nm, true) end
    end
    function W:SetOpacity(o)
        o = math.clamp(tonumber(o) or 1, 0.2, 1)
        Main.BackgroundTransparency = 1 - o
    end
    function W:Toggle(show)
        if show == nil then show = not W.Shown end
        if show == W.Shown then return end
        W.Shown = show
        if W._syncPill then W._syncPill() end
        local target = TargetScale()
        W._tok = (W._tok or 0) + 1
        local tok = W._tok
        if show then
            Scale.Scale = target * 0.88
            Main.Visible = true
            Tween(Scale, 0.32, { Scale = target }, Enum.EasingStyle.Back)
        else
            SetProfile(false)
            W._ddOpen = nil
            Tip.Visible = false
            Tween(Scale, 0.18, { Scale = target * 0.88 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.18, function()
                if W._tok == tok and Gui.Parent then
                    Main.Visible = false
                    Scale.Scale = target
                end
            end)
        end
    end
    do
        local t = Scale.Scale
        Scale.Scale = t * 0.88
        Tween(Scale, 0.4, { Scale = t }, Enum.EasingStyle.Back)
    end

    local collapsed, savedPos = false, nil
    local function VP()
        local cam = workspace.CurrentCamera
        return cam and cam.ViewportSize or Vector2.new(size.X, size.Y)
    end
    local function Apply()
        local full = W.Maximized == true
        local w, h
        if full then local v = VP() w, h = v.X, v.Y else w, h = size.X, size.Y end
        if collapsed then h = HEADER end
        local goal = { Size = UDim2.fromOffset(w, h) }
        if full then
            goal.Position = UDim2.fromScale(0.5, 0.5)
        elseif savedPos then
            goal.Position = savedPos
            savedPos = nil
        end
        Tween(Main, 0.28, goal)
        Tween(Scale, 0.28, { Scale = TargetScale() }, Enum.EasingStyle.Quad)
        Tween(mainCorner, 0.28, { CornerRadius = UDim.new(0, full and 0 or 28) })
    end
    BtnMax.MouseButton1Click:Connect(function()
        local on = not W.Maximized
        if on then
            savedPos = Main.Position
            if collapsed then collapsed = false Body.Visible = true end
        end
        W.Maximized = on
        Apply()
    end)
    BtnMin.MouseButton1Click:Connect(function() W:Toggle(false) end)
    BtnClose.MouseButton1Click:Connect(function() W:Toggle(false) end)
    function W:Unload()
        if W.Unloaded then return end
        W.Unloaded = true
        if afkConn then pcall(function() afkConn:Disconnect() end) end
        if rejoinConn then pcall(function() rejoinConn:Disconnect() end) end
        for _, c in ipairs(W.Conns) do pcall(function() c:Disconnect() end) end
        table.clear(W.Conns)
        table.clear(W.Updaters)
        table.clear(W.ThemeFns)
        table.clear(W.Index)
        table.clear(W.Tips)
        if cfg.OnUnload then pcall(cfg.OnUnload) end
        if Gui then Gui:Destroy() end
    end
    W.Destroy = W.Unload
    -- top stats pill: status dot | FPS | MS | Hide/Open chip
    local PILL_W, PILL_H = 240, 40
    local MID = PILL_H / 2
    local pill = New("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
        Size = UDim2.fromOffset(PILL_W, PILL_H), BackgroundColor3 = C(16, 16, 19), BackgroundTransparency = 0.05,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 50,
    }, Gui)
    Round(pill, 20)
    local pillStroke = Rim(pill, { { 0, 0.6 }, { 0.5, 0.85 }, { 1, 0.58 } })
    Interact(pill, true)
    local pSheen = New("Frame", {
        Size = UDim2.new(1, 0, 0.6, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = false, ZIndex = 50,
    }, pill)
    Round(pSheen, 20)
    New("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 1) }),
    }, pSheen)
    pill.MouseEnter:Connect(function() Tween(pill, 0.2, { BackgroundColor3 = C(26, 26, 31) }) end)
    pill.MouseLeave:Connect(function() Tween(pill, 0.2, { BackgroundColor3 = C(16, 16, 19) }) end)

    local dotHalo = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(21, MID), Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = T.Ok, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 51,
    }, pill)
    Round(dotHalo, 999)
    local dot = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(21, MID), Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = T.Ok, BorderSizePixel = 0, ZIndex = 52,
    }, pill)
    Round(dot, 999)
    local function PillText(x, w)
        return Label(pill, {
            Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, PILL_H), RichText = true,
            TextSize = 14, Font = Enum.Font.GothamSemibold, TextTruncate = Enum.TextTruncate.None,
            Text = "", ZIndex = 52,
        })
    end
    local fpsTxt = PillText(38, 62)
    New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(106, MID), Size = UDim2.fromOffset(1, 16),
        BackgroundColor3 = WHITE, BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 52,
    }, pill)
    local msTxt = PillText(118, 56)

    local chip = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(60, PILL_H - 12),
        BorderSizePixel = 0, ZIndex = 52,
    }, pill)
    Round(chip, 14)
    AccentGrad(chip, 90)
    local chipTxt = Label(chip, {
        Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold,
        TextSize = 12.5, TextColor3 = WHITE, TextTruncate = Enum.TextTruncate.None, Text = "", ZIndex = 53,
    })
    local function chipText() chipTxt.Text = Tr(W.Shown and "Hide" or "Open", "func") end
    chipText()
    table.insert(W.LangFns, chipText)
    local function chipStyle(animate)
        local hidden = not W.Shown
        local bg = hidden and 0 or 0.86
        local col = hidden and Ink(T.Accent) or T.Text
        if animate then
            Tween(chip, 0.25, { BackgroundTransparency = bg })
            Tween(chipTxt, 0.25, { TextColor3 = col })
        else
            chip.BackgroundTransparency = bg
            chipTxt.TextColor3 = col
        end
    end
    Themed(function()
        chipStyle(false)
        pillStroke.Color = W.Shown and WHITE or T.Accent
    end)
    Conn(RunService.Heartbeat, function()
        if not pill.Visible then return end
        local ph = (tick() % 1.8) / 1.8
        local s = 8 + 10 * ph
        dotHalo.Size = UDim2.fromOffset(s, s)
        dotHalo.BackgroundTransparency = 0.55 + 0.45 * ph
    end)
    W.StatsPill = pill
    W._pillPref = cfg.StatsPill ~= false
    function W:SetPillVisible(v) W._pillPref = v and true or false W._syncPill() end
    function W._syncPill()
        local hidden = not W.Shown
        pill.Visible = W._pillPref or hidden
        pillStroke.Color = hidden and T.Accent or WHITE
        chipText()
        chipStyle(true)
    end
    local pillMoved = MakeDraggable(pill, pill, Conn)
    pill.MouseButton1Click:Connect(function()
        if pillMoved() then return end
        W:Toggle()
    end)
    W._syncPill()
    local frames, acc = 0, 0
    Conn(RunService.Heartbeat, function(dt)
        frames += 1
        acc += dt
        if acc >= 0.25 then
            local fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            local ok, ping = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
            ping = ok and ping or nil
            local base = T.Accent:Lerp(WHITE, 0.3)
            local fpsCol = fps < 25 and T.Danger or (fps < 45 and T.Warn or base)
            local pingCol = (not ping) and base or (ping > 150 and T.Danger or (ping > 90 and T.Warn or base))
            local hx, hp = Hex(fpsCol), Hex(pingCol)
            fpsTxt.Text = ('<font color="%s"><b>%d</b></font> <font color="#9a9eab" size="11">FPS</font>'):format(hx, fps)
            msTxt.Text = ('<font color="%s"><b>%s</b></font> <font color="#9a9eab" size="11">MS</font>'):format(hp, ping and tostring(ping) or "-")
            local health = (fps < 25 or (ping and ping > 150)) and T.Danger
                or ((fps < 45 or (ping and ping > 90)) and T.Warn or T.Ok)
            dot.BackgroundColor3 = health
            dotHalo.BackgroundColor3 = health
            for _, fn in ipairs(W.Updaters) do pcall(fn, fps, ping) end
        end
    end)
    function W:CheckUpdate(url, current)
        url = url or cfg.UpdateUrl
        if not url or url == "" then return end
        task.spawn(function()
            local ok, body = pcall(function() return game:HttpGet(url) end)
            if not ok or type(body) ~= "string" then return end
            local latest = body:match("%d+%.%d+%.%d+")
            current = current or cfg.ScriptVersion or Flexozy.Version
            if not latest or W.Unloaded then return end
            local function num(v)
                local a, b, c = v:match("(%d+)%.(%d+)%.(%d+)")
                return (tonumber(a) or 0) * 1e6 + (tonumber(b) or 0) * 1e3 + (tonumber(c) or 0)
            end
            if num(latest) > num(current) then
                W:Notify({
                    Title = "Update available", Content = "v" .. current .. " -> v" .. latest,
                    Force = true, Duration = 8,
                })
            end
        end)
    end
    if cfg.UpdateUrl then W:CheckUpdate(cfg.UpdateUrl) end
    Conn(UIS.InputBegan, function(i, gpe)
        if gpe or W.Listening then return end
        if i.UserInputType == Enum.UserInputType.Keyboard and W.Key ~= Enum.KeyCode.Unknown and i.KeyCode == W.Key then
            W:Toggle()
        end
    end)
    return W
end
pcall(function() if getgenv then getgenv().Flexozy = Flexozy end end)
return Flexozy
end)()
if not Flexozy then warn("[KrakenHub] Flexozy UI failed to load") return end

local Window = Flexozy:CreateWindow({
    Title = "KOYOX HUB",
    SubTitle = "คนใต้เนทีฟ",
    Monogram = "KX",
    Logo = "70769117780882",
    Accent = "Silver",
    Language = "TH",
    LanguageScope = "All",
    ToggleKey = Enum.KeyCode.RightControl,
    Size = Vector2.new(760, 520),
    Folder = "KrakenHub",
    ConfigName = "settings",
})
Hub.Window = Window

-- Compatibility adapter: คง callback/logic เดิมทั้งหมด แต่ส่ง control ไปยัง Flexozy
local function FlexozyTab(title, icon)
    local customIcons = {
        ["การตกปลา"] = "fish", ["ขายปลา"] = "sell", ["กระชัง & รางวัล"] = "reward",
        ["สวนยาง & ทุเรียน"] = "orchard", ["วาร์ป"] = "warp",
        ["การมองเห็น"] = "eye", ["การตั้งค่า"] = "settings",
    }
    local tab = Window:Tab({ Title = title, CustomIcon = customIcons[title] or "home" })
    tab.Scroll = tab.Content
    tab._group = nil
    function tab:_getGroup()
        if not self._group then self._group = self:Group(nil) end
        return self._group
    end
    function tab:AddLabel(value)
        return self:_getGroup():Label(value)
    end
    function tab:AddSeparator()
        return self:_getGroup():Divider()
    end
    function tab:AddToggle(opts)
        opts = opts or {}
        return self:_getGroup():Toggle({
            Title = opts.Title or "Toggle",
            Desc = opts.Subtitle or opts.Desc,
            Default = opts.Default,
            Callback = opts.Callback,
            Flag = opts.Flag,
        })
    end
    function tab:AddSlider(opts)
        opts = opts or {}
        return self:_getGroup():Slider({
            Title = opts.Title or "Slider",
            Min = opts.Min,
            Max = opts.Max,
            Default = opts.Default,
            Suffix = opts.Suffix,
            Step = opts.Step,
            Callback = opts.Callback,
            Flag = opts.Flag,
        })
    end
    function tab:AddButton(opts)
        opts = opts or {}
        return self:_getGroup():Button({
            Title = opts.Title or opts.ButtonText or "Button",
            Desc = opts.Subtitle or opts.Desc,
            Callback = opts.Callback,
        })
    end
    function tab:AddTextBox(opts)
        opts = opts or {}
        return self:_getGroup():Input({
            Title = opts.Title or "Input",
            Placeholder = opts.Placeholder,
            Default = opts.Default,
            Callback = opts.Callback,
        })
    end
    return tab
end
Window.AddTab = function(self, title, icon)
    return FlexozyTab(title, icon)
end

-- 🏠 หน้าหลัก (แดชบอร์ด) โทนดำแบบเดียวกับฮับอื่น
local TabHome = Window:AddTab("หน้าหลัก", "layout-grid")
do
	local C = {
		card = Color3.fromRGB(20, 20, 22), inner = Color3.fromRGB(16, 16, 18), line = Color3.fromRGB(34, 34, 38),
		text = Color3.fromRGB(255, 255, 255), mute = Color3.fromRGB(130, 130, 140),
		amber = Color3.fromRGB(245, 158, 11), coral = Color3.fromRGB(224, 83, 83),
		sea = Color3.fromRGB(59, 130, 246), green = Color3.fromRGB(46, 204, 113),
	}
	local ROD_NAMES = { "คันขวด", "คันไม้ไผ่", "คันรอก", "คันรอกแดง", "คันรอกทอง" }
	local ROD_ICONS = { 118624947304704, 120552415865949, 134261733879605, 83407960324326, 118948652150652 }
	local BOAT_NAMES = { "เรือพีท", "เรือหัวโทง", "เรืออวนลาก" }
	local BOAT_ICONS = { 125513393505286, 109733329128542, 109593636748375 }

	local function comma(n)
		local s = tostring(math.floor(math.abs(tonumber(n) or 0)))
		local k
		repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
		return ((tonumber(n) or 0) < 0 and "-" or "") .. s
	end

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function box(parent, props)
		props.BorderSizePixel = 0
		props.BackgroundColor3 = props.BackgroundColor3 or C.inner
		local f = new("Frame", props, parent)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
		new("UIStroke", { Color = C.line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		return f
	end
	local function text(parent, str, size, color, pos, dim, font, align)
		return new("TextLabel", {
			Text = str, TextSize = size, TextColor3 = color, Position = pos, Size = dim,
			Font = font or Enum.Font.BuilderSans, TextXAlignment = align or Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1,
		}, parent)
	end
	local BOLD, MEDIUM, RIGHT = Enum.Font.BuilderSansBold, Enum.Font.BuilderSansMedium, Enum.TextXAlignment.Right

	-- รายได้ = เงินที่เพิ่มขึ้นระหว่างที่ระบบออโต้ทำงานอยู่ (ไม่หักรายจ่าย)
	local farm = { earned = 0, seconds = 0, last = tonumber(LocalPlayer:GetAttribute("Money")) }
	local function farming()
		local t = Hub.Toggles
		return t.AutoFish or t.AutoIsland or t.AutoTap or t.AutoDurian
	end
	AddConn(LocalPlayer:GetAttributeChangedSignal("Money"):Connect(function()
		local now = tonumber(LocalPlayer:GetAttribute("Money"))
		if now and farm.last and now > farm.last and farming() then farm.earned += now - farm.last end
		farm.last = now or farm.last
	end))

	local scroll = TabHome.Scroll
	if not scroll then
		local tab = Window.Gui and Window.Gui:FindFirstChild("Tab_หน้าหลัก", true)
		scroll = tab and tab:FindFirstChild("Scroll")
	end

	local view
	if scroll then
		local layout = scroll:FindFirstChildOfClass("UIListLayout")
		if layout then layout.Padding = UDim.new(0, 10) end
		local hdiv = scroll.Parent and scroll.Parent:FindFirstChild("HDiv")
		if hdiv then hdiv.BackgroundTransparency = 1 end

		text(scroll, "ภาพรวมรายได้ • คนใต้เนทีฟ", 13, C.mute, UDim2.new(), UDim2.new(1, 0, 0, 20), MEDIUM).LayoutOrder = 1
		local card = box(scroll, { Size = UDim2.new(1, 0, 0, 318), BackgroundColor3 = C.card, LayoutOrder = 2 })
		new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, card)

		view = {}
		text(card, "เงินของเรา", 12, C.mute, UDim2.new(), UDim2.new(0.55, 0, 0, 16))
		view.money = text(card, "฿0", 28, C.text, UDim2.fromOffset(0, 17), UDim2.new(0.55, 0, 0, 30), BOLD)
		view.rate = text(card, "฿0 ต่อนาที", 11, C.mute, UDim2.fromOffset(0, 47), UDim2.new(0.55, 0, 0, 15))
		text(card, "สถานะฟาร์ม", 12, C.mute, UDim2.new(0.55, 0, 0, 0), UDim2.new(0.45, 0, 0, 16), nil, RIGHT)
		view.status = text(card, "— ไม่ได้ใช้งาน", 13, C.mute, UDim2.new(0.55, 0, 0, 20), UDim2.new(0.45, 0, 0, 20), MEDIUM, RIGHT)
		view.fish = text(card, "", 11, C.mute, UDim2.new(0.55, 0, 0, 43), UDim2.new(0.45, 0, 0, 15), nil, RIGHT)

		local function column(i, title)
			local x = UDim2.new((i - 1) * 0.25, 0, 0, 70)
			text(card, title, 12, C.mute, x, UDim2.new(0.25, 0, 0, 16))
			return text(card, "-", 15, C.text, x + UDim2.fromOffset(0, 18), UDim2.new(0.25, 0, 0, 20), BOLD)
		end
		view.earned, view.rounds = column(1, "รายได้"), column(2, "จำนวนรอบ")
		view.time, view.per = column(3, "เวลาฟาร์ม"), column(4, "เฉลี่ยต่อรอบ")

		local boat = box(card, { Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 118) })
		local thumb = box(boat, { Size = UDim2.fromOffset(68, 44), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.card })
		view.boatIcon = new("ImageLabel", { Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, thumb)
		view.boatName = text(boat, "-", 15, C.text, UDim2.fromOffset(86, 10), UDim2.new(1, -96, 0, 18), BOLD)
		view.boatInfo = text(boat, "-", 12, C.mute, UDim2.fromOffset(86, 30), UDim2.new(1, -96, 0, 16))

		local function spec(i, title, color, withIcon)
			local f = box(card, { Size = UDim2.new(1 / 3, -6, 0, 52), Position = UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 182) })
			text(f, title, 11, C.mute, UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 14))
			local value = text(f, "-", 14, color, UDim2.fromOffset(12, 25), UDim2.new(1, withIcon and -56 or -24, 0, 20), BOLD)
			local icon = withIcon and new("ImageLabel", { Size = UDim2.fromOffset(38, 38), Position = UDim2.new(1, -46, 0, 7), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, f)
			return value, icon
		end
		view.rod, view.rodIcon = spec(1, "คันเบ็ด", C.text, true)
		view.raft, view.raftIcon = spec(2, "แพ", C.text, true)
		view.wanted = spec(3, "ดาวหมายจับ", C.amber)

		local function bar(y, title, color)
			text(card, title, 12, C.mute, UDim2.fromOffset(0, y), UDim2.fromOffset(70, 18))
			local track = new("Frame", { Size = UDim2.new(1, -150, 0, 5), Position = UDim2.fromOffset(74, y + 7), BackgroundColor3 = C.line, BorderSizePixel = 0 }, card)
			new("UICorner", { CornerRadius = UDim.new(0, 3) }, track)
			local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, track)
			new("UICorner", { CornerRadius = UDim.new(0, 3) }, fill)
			local value = text(card, "-", 12, C.mute, UDim2.new(1, -70, 0, y), UDim2.fromOffset(70, 18), nil, RIGHT)
			return function(have, cap, label)
				fill.Size = UDim2.fromScale((cap and cap > 0) and math.clamp(have / cap, 0, 1) or 0, 1)
				value.Text = label
			end
		end
		view.bucket = bar(244, "ถังปลา", C.sea)
		view.fuel = bar(268, "น้ำมันเรือ", C.coral)
	else
		TabHome:AddLabel("แสดงแดชบอร์ดไม่ได้บน UI เวอร์ชันนี้", "info")
	end

	local gameIcons
	pcall(function() gameIcons = require(Shared.Config.Ui).ICONS end)

	local function asset(id) return id and ("rbxassetid://" .. tostring(id)) or "" end

	local function refresh()
		local s = Hub.Stats
		view.money.Text = "฿" .. comma(LocalPlayer:GetAttribute("Money"))
		local perMin = farm.seconds >= 30 and farm.earned / farm.seconds * 60 or 0
		view.rate.Text = string.format("฿%s ต่อนาที (฿%s/ชม.)", comma(perMin), comma(perMin * 60))
		if farming() then
			view.status.Text = "● " .. tostring(Hub.Status)
			view.status.TextColor3 = C.green
		else
			view.status.Text = "— ไม่ได้ใช้งาน"
			view.status.TextColor3 = C.mute
		end
		view.fish.Text = string.format("หลุด %d • ปลา/ชม. %d/%d", s.Lost, #Hub.CatchTimes, Hub.Settings.MaxPerHour)

		local rounds = s.Caught + (s.Tapped or 0) + (s.Durian or 0)
		view.earned.Text = "฿" .. comma(farm.earned)
		view.rounds.Text = comma(rounds)
		local mins = math.floor(farm.seconds / 60)
		view.time.Text = mins >= 60 and string.format("%d ชม. %d นาที", mins // 60, mins % 60) or (mins .. " นาที")
		view.per.Text = "฿" .. comma(rounds > 0 and farm.earned / rounds or 0)

		local vehicles = Workspace:FindFirstChild("Vehicles")
		local m = vehicles and vehicles:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		local level = tonumber((m and m:GetAttribute("BoatLevel")) or LocalPlayer:GetAttribute("BoatLevel")) or 0
		view.boatName.Text = BOAT_NAMES[level] or "ยังไม่มีเรือ"
		view.boatIcon.Image = asset(BOAT_ICONS[level])
		local fuel = m and tonumber(m:GetAttribute("Fuel"))
		local tank = m and tonumber(m:GetAttribute("FuelCapacity"))
		if m then
			view.boatInfo.Text = string.format("Lv.%d • ถังน้ำมัน %s ลิตร • ลังบนเรือ %s/%s ตัว", level, tostring(tank or "?"),
				tostring(m:GetAttribute("CrateFish") or 0), tostring(m:GetAttribute("CrateCap") or "?"))
		else
			view.boatInfo.Text = level > 0 and ("Lv." .. level .. " • ยังไม่ได้เรียกเรือออกมา") or "ซื้อได้ที่ร้านเรือ"
		end

		local rod = BestRod()
		local rodLevel = rod and tonumber(rod:GetAttribute("RodLevel")) or 0
		view.rod.Text = ROD_NAMES[rodLevel] or (rod and rod.Name) or "-"
		view.rodIcon.Image = asset(ROD_ICONS[rodLevel])
		local raft = tonumber(LocalPlayer:GetAttribute("RaftLevel"))
		view.raft.Text = raft and ("Lv." .. raft) or "-"
		view.raftIcon.Image = asset(raft and gameIcons and gameIcons["raft" .. raft])
		local stars = math.clamp(math.floor(tonumber(LocalPlayer:GetAttribute("WantedStars")) or 0), 0, 5)
		view.wanted.Text = stars > 0 and string.rep("★", stars) or "ไม่มี"
		view.wanted.TextColor3 = stars > 0 and C.coral or C.green

		local _, n, cap = BucketFull()
		view.bucket(n, cap, string.format("%d/%d", n, cap))
		view.fuel(fuel or 0, tank, (fuel and tank) and string.format("%.1f/%d ล.", fuel, tank) or "-")
	end

	task.spawn(function()
		local last, warned = os.clock(), false
		while Hub.Running do
			local now = os.clock()
			if farming() then farm.seconds += now - last end
			last = now
			local node = view and view.money
			while node and node:IsA("GuiObject") and node.Visible do node = node.Parent end
			if view and not (node and node:IsA("GuiObject")) then
				local ok, err = pcall(refresh)
				if not ok and not warned then
					warned = true
					warn("[KrakenHub] dashboard: " .. tostring(err))
				end
			end
			task.wait(IS_TOUCH and 1 or 0.5)
		end
	end)
end

-- 🎣 ตกปลา
local TabFish = Window:AddTab("การตกปลา", "fish")
TabFish:AddLabel("ใกล้ฝั่ง: ตกที่หลุมแพ • กลางทะเล: ตกตรงที่อยู่ (หันกล้องไปทางน้ำ)", "fish")
TabFish:AddToggle({
	Title = "เปิด/ปิด ออโต้ตกปลา (Auto Fish)",
	Subtitle = "เดินไปหลุม → โยน → ตวัด (สุ่มเวลา) → Perfect Reel ทุกตัว",
	Icon = "play",
	Default = Hub.Toggles.AutoFish,
	Callback = function(state)
		Hub.Toggles.AutoFish = state
		if not state then StopWalk() setStatus("พร้อม (Idle)") end
	end,
})
TabFish:AddToggle({
	Title = "ปล่อยปลาผิดกฎหมายอัตโนมัติ (Release Illegal)",
	Subtitle = "กันโดนตำรวจค้นเจอปลาต้องห้าม",
	Icon = "shield",
	Default = Hub.Toggles.ReleaseIllegal,
	Callback = function(state) Hub.Toggles.ReleaseIllegal = state SaveConfig() end,
})
TabFish:AddSeparator()
TabFish:AddLabel("ความเป็นคน (Humanize / กัน GrindWatch)", "user")
TabFish:AddSlider({
	Title = "ตวัดเร็วสุด (ms)", Icon = "zap", Min = 200, Max = 1000, Default = math.floor(Hub.Settings.ReactMin * 1000),
	Callback = function(v) Hub.Settings.ReactMin = v / 1000 if Hub.Settings.ReactMax < Hub.Settings.ReactMin + 0.2 then Hub.Settings.ReactMax = Hub.Settings.ReactMin + 0.2 end SaveConfig() end,
})
TabFish:AddSlider({
	Title = "ตวัดช้าสุด (ms)", Icon = "clock", Min = 500, Max = 1800, Default = math.floor(Hub.Settings.ReactMax * 1000),
	Callback = function(v) Hub.Settings.ReactMax = math.max(v / 1000, Hub.Settings.ReactMin + 0.2) SaveConfig() end,
})
TabFish:AddSlider({
	Title = "เพดานปลาต่อชั่วโมง (เกมเตือนที่ 450)", Icon = "gauge", Min = 60, Max = 420, Default = Hub.Settings.MaxPerHour,
	Callback = function(v) Hub.Settings.MaxPerHour = v SaveConfig() end,
})
TabFish:AddSlider({
	Title = "โอกาสพักสั้นๆ หลังแต่ละตัว (%)", Icon = "coffee", Min = 0, Max = 30, Default = Hub.Settings.BreakChance,
	Callback = function(v) Hub.Settings.BreakChance = v SaveConfig() end,
})

TabFish:AddSeparator()
TabFish:AddLabel("ไปตกตามเกาะ (ต้องมีเรือจอดที่ท่า)", "anchor")
local islandLabel = TabFish:AddLabel("เกาะที่เลือก: " .. Island.name(), "map-pin")
for _, pick in ipairs({ { "KohTapu", "เกาะตาปูน (เงินดีสุด • ไกล ใช้น้ำมันมาก)" }, { "RockIsland", "เกาะหิน (ใกล้ท่า)" }, { "OpenSea", "ทะเลเปิด" } }) do
	TabFish:AddButton({
		Title = pick[2], Icon = "navigation", ButtonText = "เลือก",
		Callback = function()
			Hub.Settings.Island = pick[1]
			pcall(function() islandLabel:Set("เกาะที่เลือก: " .. Island.name()) end)
			SaveConfig()
		end,
	})
end
TabFish:AddToggle({
	Title = "ออโต้ไปตกที่เกาะ (Auto Island)",
	Subtitle = "ตกที่เกาะ → ถังเต็มเทลงลัง → เต็มทั้งคู่กลับไปขาย → เติมน้ำมัน → ไปต่อ",
	Icon = "anchor", Default = Hub.Toggles.AutoIsland,
	Callback = function(state)
		Hub.Toggles.AutoIsland = state
		Island.reset()
		if not state then Island.release() StopWalk() setStatus("พร้อม (Idle)") end
	end,
})

TabFish:AddToggle({
	Title = "คัดปลา: ปลาถูกปล่อยลงทะเล (Drop Cheap)",
	Subtitle = "ใช้ตอนเปิด Auto Island • คัดตอนถังเต็ม • ปลาหายาก/กลายพันธุ์เก็บเสมอ",
	Icon = "filter", Default = Hub.Toggles.DropCheap,
	Callback = function(state) Hub.Toggles.DropCheap = state SaveConfig() end,
})
local keepLabel = TabFish:AddLabel("ทิ้งปลาราคาต่ำกว่า " .. Hub.Settings.KeepPrice .. " บาท", "dollar-sign")
TabFish:AddTextBox({
	Title = "ตั้งราคาคัดทิ้ง (บาท)",
	Subtitle = "พิมพ์ตัวเลขแล้วกด Enter • ถูกกว่านี้ = ทิ้งลงทะเล",
	Icon = "dollar-sign", Placeholder = "เช่น 150", Default = tostring(Hub.Settings.KeepPrice),
	Callback = function(text)
		local v = tonumber((tostring(text or ""):gsub("[,%s]", "")))
		if not v or v < 0 then return end
		Hub.Settings.KeepPrice = math.floor(v)
		table.clear(Cull.keptIds)
		table.clear(Cull.judged)
		pcall(function() keepLabel:Set("ทิ้งปลาราคาต่ำกว่า " .. Hub.Settings.KeepPrice .. " บาท") end)
		SaveConfig()
	end,
})
TabFish:AddButton({
	Title = "คัดทิ้งปลาถูกตอนนี้", Icon = "trash-2", ButtonText = "ทิ้ง",
	Subtitle = "ปล่อยปลาในมือและในถังที่ถูกกว่าราคาที่ตั้ง (ต้องอยู่ใกล้น้ำ)",
	Callback = function()
		Cull.request = true
		setStatus("รับคำสั่งคัดทิ้ง — รอจบรอบตกปลาปัจจุบัน")
	end,
})
TabFish:AddToggle({
	Title = "เติมน้ำมันเรืออัตโนมัติ (Auto Refuel)",
	Subtitle = "ใช้ตอนเปิด Auto Island • เสียเงินค่าน้ำมันตามจริง",
	Icon = "zap", Default = Hub.Toggles.AutoRefuel,
	Callback = function(state) Hub.Toggles.AutoRefuel = state SaveConfig() end,
})
TabFish:AddSlider({
	Title = "เติมเมื่อน้ำมันต่ำกว่า (ลิตร)", Icon = "gauge", Min = 4, Max = 18, Default = Hub.Settings.RefuelAt,
	Callback = function(v) Hub.Settings.RefuelAt = v SaveConfig() end,
})

-- 💰 ขายปลา
local TabSell = Window:AddTab("ขายปลา", "dollar-sign")
TabSell:AddToggle({
	Title = "ขายอัตโนมัติเมื่อถังเต็ม (Auto Sell)",
	Subtitle = "เดินไปพ่อค้าปลาที่ใกล้สุด ขายทั้งถัง แล้วเดินกลับหลุม",
	Icon = "shopping-cart",
	Default = Hub.Toggles.AutoSell,
	Callback = function(state) Hub.Toggles.AutoSell = state SaveConfig() end,
})
TabSell:AddSlider({
	Title = "ขายเมื่อมีปลาในถัง (0 = เต็มถัง)", Icon = "package", Min = 0, Max = 12, Default = Hub.Settings.SellAt,
	Callback = function(v) Hub.Settings.SellAt = v SaveConfig() end,
})
TabSell:AddButton({
	Title = "เดินไปขายตอนนี้ (Sell Now)",
	Subtitle = "เดินไปพ่อค้าปลา ขายปลาในถัง/ในมือ",
	Icon = "dollar-sign",
	ButtonText = "ขาย",
	Callback = function()
		task.spawn(function()
			local wasFishing = Hub.Toggles.AutoFish
			Hub.Toggles.AutoFish = false
			task.wait(0.3)
			local prev = Hub.Toggles.AutoSell
			Hub.Toggles.AutoSell = true
			pcall(GoSell)
			Hub.Toggles.AutoSell = prev
			Hub.Toggles.AutoFish = wasFishing
		end)
	end,
})

-- 🐟 กระชัง & ฟาร์ม
local TabFarm = Window:AddTab("กระชัง & รางวัล", "gift")
TabFarm:AddLabel("กระชังบนแพ (เลี้ยงปลาให้โตก่อนขาย)", "fish")
TabFarm:AddToggle({
	Title = "เทปลาลงกระชังก่อนขาย (Cage Mode)",
	Subtitle = "ถังเต็ม → เดินไปเทลงกระชังบนแพ (กระชังเต็มค่อยไปขาย)",
	Icon = "box", Default = Hub.Toggles.CageMode,
	Callback = function(s) Hub.Toggles.CageMode = s SaveConfig() end,
})
TabFarm:AddToggle({
	Title = "ให้อาหารกระชังอัตโนมัติ (Auto Feed)",
	Subtitle = "ใช้ถังอาหาร (FeedScoops) กับกระชังที่มีปลา ทุก ~90 วิ",
	Icon = "droplet", Default = Hub.Toggles.AutoFeed,
	Callback = function(s) Hub.Toggles.AutoFeed = s SaveConfig() end,
})
TabFarm:AddSeparator()
TabFarm:AddLabel("รางวัล & อัปเกรด", "gift")
TabFarm:AddToggle({
	Title = "รับรางวัลอัตโนมัติ (Daily / เวลาเล่น / เควส)",
	Subtitle = "เช็คทุก 60 วิ • เควสข้ามถ้าเซิร์ฟปิดระบบ (LIVE_OFF)",
	Icon = "gift", Default = Hub.Toggles.AutoClaim,
	Callback = function(s) Hub.Toggles.AutoClaim = s SaveConfig() end,
})
TabFarm:AddToggle({
	Title = "อัปเกรดแพอัตโนมัติ (Auto Upgrade Raft)",
	Subtitle = "อัปทันทีเมื่อพร้อมและเงินพอ (เหลือเงินสำรองตามสไลเดอร์)",
	Icon = "trending-up", Default = Hub.Toggles.AutoUpgradeRaft,
	Callback = function(s) Hub.Toggles.AutoUpgradeRaft = s SaveConfig() end,
})
TabFarm:AddSlider({
	Title = "เงินสำรองที่ไม่ใช้อัปแพ", Icon = "lock", Min = 0, Max = 50000, Default = Hub.Settings.UpgradeReserve,
	Callback = function(v) Hub.Settings.UpgradeReserve = v SaveConfig() end,
})
TabFarm:AddToggle({
	Title = "จุติอัตโนมัติ (Auto Rebirth) ⚠️",
	Subtitle = "จุติทันทีเมื่อครบเงื่อนไข • ของที่ยังไม่ขาย/ปลาในกระชังจะหาย",
	Icon = "refresh-cw", Default = Hub.Toggles.AutoRebirth,
	Callback = function(s) Hub.Toggles.AutoRebirth = s SaveConfig() end,
})

-- 🌳 สวนยาง & ทุเรียน (เดินร่วมกัน: ทุเรียน > กรีดยาง > ตกปลา)
local TabOrchard = Window:AddTab("สวนยาง & ทุเรียน", "trees")
TabOrchard:AddToggle({
	Title = "ออโต้กรีดยาง (Auto Tap)",
	Subtitle = "รับงานกรีดยางเอง → เดินกรีดทีละต้น (ได้ค่าจ้างตามกะ)",
	Icon = "droplet", Default = Hub.Toggles.AutoTap,
	Callback = function(s) Hub.Toggles.AutoTap = s if not s then StopWalk() setStatus("พร้อม (Idle)") end end,
})
TabOrchard:AddToggle({
	Title = "ออโต้ขโมยทุเรียน (Auto Durian) ⚠️",
	Subtitle = "หลบคนสวน/หมา • มีรถตะกร้าจอดใกล้สวน = เก็บหลายลูก • กันโดนยิงไม่ได้ 100%",
	Icon = "alert-triangle", Default = Hub.Toggles.AutoDurian,
	Callback = function(s) Hub.Toggles.AutoDurian = s if not s then StopWalk() setStatus("พร้อม (Idle)") end end,
})
TabOrchard:AddSlider({
	Title = "ระยะปลอดภัยจากคนสวน (studs)", Icon = "shield", Min = 50, Max = 130, Default = Hub.Settings.GuardDist,
	Callback = function(v) Hub.Settings.GuardDist = v SaveConfig() end,
})

TabOrchard:AddToggle({
	Title = "เล่นมินิเกมดิ้นกุญแจมืออัตโนมัติ", Subtitle = "ตอนโดนจับ: กดตอนขีดอยู่ในช่องเขียว", Icon = "zap",
	Default = Hub.Toggles.AutoStruggle,
	Callback = function(s) Hub.Toggles.AutoStruggle = s SaveConfig() end,
})

-- 👁️ มองเห็น
-- 🧭 วาร์ป
do
	local TabWarp = Window:AddTab("วาร์ป", "map-pin")
	Warp.notify = function(text) Window:Notify({ Title = "วาร์ป", Text = text, Duration = 3 }) end
	TabWarp:AddLabel("1) เลือกวิธีเดินทาง  2) กดจุดหมาย", "navigation")
	local modeLabel = TabWarp:AddLabel("วิธีปัจจุบัน: " .. Warp.modeName(), "settings-2")
	local function pickMode(mode)
		Hub.Settings.WarpMode = mode
		pcall(function() modeLabel:Set("วิธีปัจจุบัน: " .. Warp.modeName()) end)
		SaveConfig()
	end
	TabWarp:AddButton({
		Title = "วาร์ปตัวเปล่า", Subtitle = "บินสูงข้ามสิ่งกีดขวาง • ต้องไม่นั่งอยู่บนอะไร", Icon = "user", ButtonText = "ใช้วิธีนี้",
		Callback = function() pickMode("foot") end,
	})
	TabWarp:AddButton({
		Title = "วาร์ปพร้อมยานพาหนะ", Subtitle = "นั่งคนขับ • มอไซค์/รถไปบนบก • เรือไปในน้ำ (ยังทดลอง)", Icon = "bike", ButtonText = "ใช้วิธีนี้",
		Callback = function() pickMode("vehicle") end,
	})
	TabWarp:AddButton({
		Title = "หยุดวาร์ป", Subtitle = "ตัวเปล่าจะหาพื้นลงให้ก่อนหยุด", Icon = "square", ButtonText = "หยุด",
		Callback = function() Warp.stop() end,
	})
	for _, section in ipairs(Warp.POINTS) do
		TabWarp:AddSeparator()
		TabWarp:AddLabel(section.group, "map")
		for _, point in ipairs(section.list) do
			TabWarp:AddButton({
				Title = point.name, Icon = point.sea and "anchor" or "map-pin", ButtonText = "ไป",
				Callback = function() Warp.go(point) end,
			})
		end
	end
end

local TabEsp =Window:AddTab("การมองเห็น", "eye")
TabEsp:AddToggle({ Title = "ESP ตำรวจ (NPC + ผู้เล่นเข้าเวร)", Icon = "shield", Default = Hub.Toggles.EspPolice,
	Callback = function(s) Hub.Toggles.EspPolice = s SaveConfig() end })
TabEsp:AddToggle({ Title = "ESP ผู้เล่น (แดง = มีดาวหมายจับ)", Icon = "users", Default = Hub.Toggles.EspPlayers,
	Callback = function(s) Hub.Toggles.EspPlayers = s SaveConfig() end })
TabEsp:AddToggle({ Title = "ESP ผลไม้หล่น (ทอง = กลายพันธุ์)", Icon = "apple", Default = Hub.Toggles.EspFruit,
	Callback = function(s) Hub.Toggles.EspFruit = s SaveConfig() end })
TabEsp:AddToggle({ Title = "ESP กับดักปู (ฟ้า = ของเรา)", Icon = "anchor", Default = Hub.Toggles.EspTraps,
	Callback = function(s) Hub.Toggles.EspTraps = s SaveConfig() end })
TabEsp:AddSlider({ Title = "ระยะ ESP (studs)", Icon = "maximize", Min = 100, Max = 2000, Default = Hub.Settings.EspRange,
	Callback = function(v) Hub.Settings.EspRange = v SaveConfig() end })

-- ⏩ มินิเกมกรีดยาง: ปุ่ม "กรีดให้เอง" ของเกมใช้ MINI.autoSeconds (เดิม 2.2 วิ)
local function ApplyFastMini()
	pcall(function()
		local job = require(Shared:WaitForChild("Config"):WaitForChild("RubberJob"))
		genv.KrakenTapAutoSeconds = genv.KrakenTapAutoSeconds or job.MINI.autoSeconds
		job.MINI.autoSeconds = (Hub.Running and Hub.Toggles.FastMini) and 1.0 or genv.KrakenTapAutoSeconds
	end)
end
task.spawn(ApplyFastMini)

-- ⚙️ ตั้งค่า
local TabSet = Window:AddTab("การตั้งค่า", "settings")
TabSet:AddToggle({
	Title = "กัน AFK (Anti-AFK)", Icon = "coffee", Default = Hub.Toggles.AntiAfk,
	Callback = function(state) Hub.Toggles.AntiAfk = state SaveConfig() end,
})
TabSet:AddToggle({
	Title = "มินิเกมเร็วขึ้น (กรีดยาง/ออโต้สอย)", Icon = "fast-forward", Default = Hub.Toggles.FastMini,
	Callback = function(state) Hub.Toggles.FastMini = state Hub.TapSlow = nil task.spawn(ApplyFastMini) SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เตือนคนสวน/หมาเข้าใกล้ (สวนทุเรียน)", Icon = "bell", Default = Hub.Toggles.GuardAlert,
	Callback = function(state) Hub.Toggles.GuardAlert = state SaveConfig() end,
})
TabSet:AddToggle({
	Title = "กระโดดได้ตอนถือของ/ทุเรียน", Icon = "chevrons-up", Default = Hub.Toggles.CarryJump,
	Callback = function(state) Hub.Toggles.CarryJump = state SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เดินเร็ว (ไม่แตะ WalkSpeed)", Icon = "zap", Default = Hub.Toggles.WalkBoost,
	Callback = function(state) Hub.Toggles.WalkBoost = state SaveConfig() end,
})
TabSet:AddSlider({
	Title = "ความเร็วเพิ่ม (studs/s, ปลอดภัย ≤ 14)", Icon = "gauge", Min = 2, Max = 16, Default = Hub.Settings.BoostSpeed,
	Callback = function(v) Hub.Settings.BoostSpeed = v SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เลี้ยวไว (เรือ + มอไซค์/รถ)", Icon = "corner-up-right", Default = Hub.Toggles.TurnBoost,
	Callback = function(state) Hub.Toggles.TurnBoost = state TurnBoost.sync() SaveConfig() end,
})
TabSet:AddSlider({
	Title = "ความไวเลี้ยว % (100 = เดิม)", Icon = "gauge", Min = 100, Max = 250, Default = Hub.Settings.TurnPercent,
	Callback = function(v) Hub.Settings.TurnPercent = v TurnBoost.sync() SaveConfig() end,
})
TabSet:AddToggle({
	Title = "รถเร็ว (Bike Speed)", Icon = "bike", Default = Hub.Toggles.BikeBoost,
	Callback = function(state) Hub.Toggles.BikeBoost = state BikeBoost.sync() SaveConfig() end,
})
TabSet:AddSlider({
	Title = "ความเร็วรถสูงสุด (มอไซค์ปกติ 42 · รถแรงสุดในเกม 80)", Icon = "gauge", Min = 42, Max = 80, Default = Hub.Settings.BikeMaxSpeed,
	Callback = function(v) Hub.Settings.BikeMaxSpeed = v BikeBoost.sync() SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เรือเร็ว (Boat Speed)", Icon = "anchor", Default = Hub.Toggles.BoatBoost,
	Callback = function(state) Hub.Toggles.BoatBoost = state SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เรือออกตัวเต็มสปีดทันที (ใช้คู่กับเรือเร็ว)", Icon = "rocket", Default = Hub.Toggles.BoatInstant,
	Callback = function(state) Hub.Toggles.BoatInstant = state if Hub.Toggles.BoatBoost then pcall(BoatBoost.apply) end SaveConfig() end,
})
TabSet:AddToggle({
	Title = "เร็วขึ้นในเขตช้าแถวแพ (30 → 40)", Icon = "zap", Default = Hub.Toggles.BoatSlowZone,
	Callback = function(state) Hub.Toggles.BoatSlowZone = state SaveConfig() end,
})
TabSet:AddButton({
	Title = "ปิดสคริปต์ (Unload)", Icon = "power", ButtonText = "Unload",
	Callback = function() Hub.Unload() end,
})

function Hub.Unload()
	Hub.UiReady = false
	Hub.Running = false
	Hub.Toggles.AutoFish = false
	Hub.Toggles.AutoTap = false
	Hub.Toggles.AutoDurian = false
	Hub.Toggles.AutoIsland = false
	task.spawn(ApplyFastMini) -- Running=false → คืนค่าเดิม
	Warp.stop()
	Island.release()
	StopWalk()
	pcall(BoatBoost.restore)
	pcall(BikeBoost.restore)
	TurnBoost.restore()
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	Hub.Conns = {}
	pcall(function() Window:Destroy() end)
	if genv.KrakenKhonTai == Hub then genv.KrakenKhonTai = nil end
end

Hub.UiReady = true
-- 🔔 เตือนคนสวน/หมา/ตำรวจ ตอนเก็บทุเรียนเอง (ออโต้ทุเรียนหนีเองอยู่แล้ว)
task.spawn(function()
	local lastWhy, lastAt = nil, 0
	while Hub.Running do
		if Hub.Toggles.GuardAlert and not Hub.Toggles.AutoDurian then
			local ok, bad, why = pcall(Danger)
			if ok and bad then
				if why ~= lastWhy or os.clock() - lastAt > 5 then
					lastWhy, lastAt = why, os.clock()
					pcall(function() Window:Notify({ Title = "⚠️ ระวัง!", Text = why, Duration = 3 }) end)
				end
			else
				lastWhy = nil
			end
		end
		task.wait(0.3)
	end
end)

pcall(function() Window:Notify({ Title = "KOYOX HUB", Text = "โหลดสำเร็จ • คนใต้เนทีฟ", Duration = 4 }) end)
