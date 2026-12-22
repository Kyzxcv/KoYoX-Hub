local Module = {}

function Module.Init(RVXWindow, WindUI)


if (function()
	local isC = type(iscclosure) == "function" and iscclosure or nil
	local isHooked = type(isfunctionhooked) == "function" and isfunctionhooked or nil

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

	if bad(pcall, true) or bad(rawget, true) or bad(rawset, true) or bad(type, true)
		or bad(tostring, true) or bad(loadstring, true) then
		return true
	end

	local okGet, httpGet = pcall(function() return game.HttpGet end)
	return bad(okGet and httpGet, false) or bad(request, false) or bad(http_request, false)
		or bad(type(http) == "table" and http.request, false)
		or bad(type(syn) == "table" and syn.request, false)
end)() then
	warn("[KrakenHub] ตรวจพบเครื่องมือดักจับสคริปต์ ระบบหยุดการทำงาน")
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

local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

if genv.KrakenKhonTai and type(genv.KrakenKhonTai.Unload) == "function" then
	pcall(genv.KrakenKhonTai.Unload)
end

local rvx = genv.RVX
if type(rvx) ~= "table" or type(rvx.loadRemote) ~= "function" then
	error("[RVX Hub] KrakenHub: ต้องเรียกใช้ผ่าน hub.lua เวอร์ชันล่าสุดเท่านั้น")
end

local Hub = {
	Running = true,
	Conns = {},
	Toggles = {
		SellAtPier = false,
		AutoFish = false, AutoSell = false, ReleaseIllegal = false, AntiAfk = false,
		CageMode = false, AutoFeed = false, FishAnywhere = true,
		AutoClaim = false, AutoUpgradeRaft = false, AutoRebirth = false,
		AutoTap = false, AutoDurian = false, -- ปิดถาวร (ถอดสวิตช์ออกจากเมนูแล้ว)
		EspPolice = false, EspPlayers = false, EspFruit = false, EspTraps = false,
		EspDurian = false, EspDurianOnly = false, EspDurianPlain = false, EspDurianNoLabel = false,
		AutoStruggle = false, AutoIsland = false, AutoRefuel = false,
		WalkBoost = false, WalkOnWater = false, CarryJump = false, GuardAlert = false, FastMini = false,
		BoatBoost = false, BoatSlowZone = true, BikeBoost = false, BoatInstant = false,
		BoatSnapTurn = true, BoatCamSteer = false,
		TurnBoost = false,
		DropCheap = false,
		CullTied = false,
		SwapTied = true,
		AutoSeed = false,
	},
	Settings = {
		Island = "KohTapu",
		RefuelAt = 8,
		ReactMin = 0.2, ReactMax = 0.7,
		MaxPerHour = 420,
		SellAt = 0,
		KeepPrice = 150,
		TiedKeepPrice = 500,
		BreakChance = 0,
		UpgradeReserve = 0,
		GuardDist = 70,
		EspRange = 600,
		WarpMode = "vehicle",
		TurnPercent = 160,
		BikeMaxSpeed = 80,
		BoostSpeed = 10,
		WaterWalkLift = 8, -- ความสูงเหนือผิวน้ำตอนเดินบนน้ำ (หน่วย 0.1 stud, 8 = 0.8)
		FastPier = true, -- ท่าขาย/ปั๊ม: ขับตรงเข้าท่า จอดชิด ไม่รอผูกเชือก กระโดดขึ้นท่าเลย
		PierStop = 9,    -- เรือเข้ามาใกล้หลักท่าไม่เกินระยะนี้ (หน่วย) = ถึงแล้ว
	},
	Stats = { Caught = 0, Sold = 0, Earned = 0, Lost = 0, StartAt = os.clock() },
	CatchTimes = {},
	Status = "พร้อมใช้งาน",
}
genv.KrakenKhonTai = Hub

local function AddConn(c) table.insert(Hub.Conns, c) return c end

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local ReelSim, RaftMarkers
pcall(function() ReelSim = require(Shared:WaitForChild("ReelSim", 15)) end)
pcall(function() RaftMarkers = require(Shared:WaitForChild("RaftMarkers", 15)) end)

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

local walkBind = nil
local function StopWalk()
	if walkBind then pcall(RunService.UnbindFromRenderStep, RunService, walkBind) walkBind = nil end
	local _, hum = Char()
	if hum then pcall(hum.Move, hum, Vector3.zero, false) end
end

local function WalkPoints(points, keepGoing, jumps)
	local _, hum, hrp = Char()
	if not hum then return false end
	StopWalk()
	local idx = 1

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
				if stuck >= 2 then
					side = -side
					sideUntil = os.clock() + 0.45
				end
				if stuck >= 6 then break end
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

local boostParams = RaycastParams.new()
boostParams.FilterType = Enum.RaycastFilterType.Exclude
boostParams.RespectCanCollide = true
local boostChar = nil
AddConn(RunService.Heartbeat:Connect(function(dt)
	if not Hub.Toggles.WalkBoost or walkBind or BeingArrested() then return end
	local c, h, r = Char()

	if not h or h.WalkSpeed <= 0 or h.SeatPart or h.FloorMaterial == Enum.Material.Air or h.FloorMaterial == Enum.Material.Water then return end
	local dir = flat(h.MoveDirection)
	if dir.Magnitude < 0.1 then return end
	dir = dir.Unit
	local push = (Hub.Settings.BoostSpeed or 10) * math.min(dt, 0.05)

	if c ~= boostChar then
		boostChar = c
		boostParams.FilterDescendantsInstances = { c }
	end
	if Workspace:Raycast(r.Position, dir * (push + 1.5), boostParams) then return end
	r.CFrame = r.CFrame + dir * push
end))

do
-- ===== เดินบนน้ำ: แผ่นล่องหนเล็กๆ ตามใต้เท้า ระดับผิวน้ำ (สร้างในเครื่องเราเท่านั้น) =====
local waterPad, waterPadY, waterPadBoatT = nil, nil, 0
local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Exclude
waterParams.IgnoreWater = false
local function clearWaterPad()
	if waterPad then pcall(function() waterPad:Destroy() end) waterPad = nil end
end
Hub.ClearWaterPad = clearWaterPad

local function makeWaterPad()
	local part = Instance.new("Part")
	part.Name = "NSH_WaterWalk"
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(24, 2, 24)
	part.Parent = Workspace
	waterPad = part
end

AddConn(RunService.Heartbeat:Connect(function()
	if not Hub.Toggles.WalkOnWater then
		if waterPad then clearWaterPad() end
		return
	end
	local c, h, r = Char()
	-- นั่งเรืออยู่ไม่ต้องใช้แผ่น (กันชนเรือ)
	if not h or h.SeatPart then
		if waterPad then clearWaterPad() end
		return
	end
	waterParams.FilterDescendantsInstances = waterPad and { c, waterPad } or { c }
	local hit = Workspace:Raycast(r.Position, Vector3.new(0, -10, 0), waterParams)
	if hit and hit.Material == Enum.Material.Water then
		waterPadY = hit.Position.Y
	elseif hit then
		-- ใต้เท้าเป็นพื้นแข็ง (ฝั่ง/ท่า/เรือ): ไม่ต้องใช้แผ่น
		if waterPad then clearWaterPad() end
		return
	elseif h:GetState() ~= Enum.HumanoidStateType.Swimming then
		if waterPad then clearWaterPad() end
		return
	end
	if not waterPadY then return end
	if not waterPad then makeWaterPad() end

	local top = waterPadY + (Hub.Settings.WaterWalkLift or 8) / 10
	local feet = r.Position.Y - (h.HipHeight + r.Size.Y / 2)
	waterPad.CFrame = CFrame.new(r.Position.X, top - 1, r.Position.Z)
	-- ตกลงไปใต้ผิวน้ำแล้ว: ปิดการชนชั่วคราวและดันตัวขึ้น พ้นผิวน้ำแล้วค่อยเปิดการชน (ไม่วาร์ป)
	if feet < top - 0.6 then
		waterPad.CanCollide = false
		local v = r.AssemblyLinearVelocity
		if h:GetState() == Enum.HumanoidStateType.Swimming then
			r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 28), v.Z)
		end
	else
		waterPad.CanCollide = true
	end

	-- ไม่ให้แผ่นชนกับเรือของเรา (เรือเกิดทีหลังได้ จึงสแกนซ้ำทุก 2 วิ)
	if os.clock() >= waterPadBoatT then
		waterPadBoatT = os.clock() + 2
		local veh = Workspace:FindFirstChild("Vehicles")
		local boat = veh and veh:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		if boat then
			for _, d in ipairs(boat:GetDescendants()) do
				if d:IsA("BasePart") and not waterPad:FindFirstChild("NC_" .. d.Name .. d:GetDebugId()) then
					local nc = Instance.new("NoCollisionConstraint")
					nc.Name = "NC_" .. d.Name .. d:GetDebugId()
					nc.Part0, nc.Part1, nc.Parent = waterPad, d, waterPad
				end
			end
		end
	end
end))

end

local nextCarryJump = 0
AddConn(UserInputService.JumpRequest:Connect(function()
	if not Hub.Toggles.CarryJump or os.clock() < nextCarryJump or BeingArrested() then return end
	if LocalPlayer:GetAttribute("Move_NoJump_Carry") ~= true then return end
	for name, v in pairs(LocalPlayer:GetAttributes()) do
		if v and name:sub(1, 10) == "Move_Lock_" then return end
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
		if #winners >= 3 then break end
	end
	if #winners == 0 then return nil end
	return winners[rng:NextInteger(1, #winners)]
end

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
		setStatus("ขายสำเร็จ +" .. tostring(amt))
		return true
	end
	setStatus("ขายไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
	return false
end

-- ขายปลาที่ค้างในมือ (ปลาใหญ่/ถังเต็ม ใส่ถังไม่ได้) ที่ตลาดโดยตรง: ใช้ใบเสนอราคาของตลาดแล้วขายทุกรายการที่ขายได้
-- (เดิม SellBucket คืนค่า true ทันทีเมื่อถังว่าง จึงออกจากตลาดโดยที่ปลายังอยู่ในมือ)
function Hub.SellHeldAtMarket()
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
	if #ids == 0 then return false end
	sleep(0.4, 0.8)
	SellGap()
	local res = Invoke("FishFlow", "SellAll", ids, {})
	if type(res) == "table" and res.key == "TOO_FAST" then
		sleep(1.2, 1.6)
		SellGap()
		res = Invoke("FishFlow", "SellAll", ids, {})
	end
	if type(res) == "table" and res.ok then
		local data = type(res.data) == "table" and res.data or {}
		local amount = tonumber(data.money) or 0
		Hub.Stats.Sold += #(data.soldIds or ids)
		Hub.Stats.Earned += amount
		setStatus("ขายปลาในมือสำเร็จ +" .. tostring(math.floor(amount)))
		return true
	end
	setStatus("ขายปลาในมือไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
	return false
end

local function GoSell()
	local keepGoing = function() return Hub.Running and Hub.Toggles.AutoSell end
	local storedHeld = TryStoreHeld()
	for attempt = 1, 4 do
		local point = NearestFishBuyer()
		if not point then setStatus("ไม่พบตลาดปลา") return false end
		local _, _, hrp = Char()
		if not hrp then return false end
		local d = flat(point - hrp.Position).Magnitude
		if d > 32 then
			setStatus("กำลังเดินไปตลาดปลา " .. math.floor(d) .. "m")
			WalkNear(point, 20, keepGoing)
		end
		_, _, hrp = Char()
		if not hrp then return false end
		if flat(point - hrp.Position).Magnitude > 36 then
			setStatus("ยังไม่ถึงตลาดปลา กำลังเดินทางต่อ")
			sleep(0.5, 0.9)
		else
			sleep(0.3, 0.7)
			if not storedHeld then storedHeld = TryStoreHeld() end
			local sold = SellBucket()
			-- ปลายังค้างในมือ: ถังเพิ่งถูกขายจนว่าง ลองใส่ถังแล้วขายอีกรอบ ถ้าใส่ไม่ได้ (ปลาใหญ่) ขายที่ตลาดโดยตรง
			local cc = Char()
			if cc and cc:FindFirstChild("HeldFish") then
				setStatus("มีปลาค้างอยู่ในมือ กำลังขายที่ตลาด")
				if TryStoreHeld() then SellBucket() end
				cc = Char()
				if cc and cc:FindFirstChild("HeldFish") then
					sold = Hub.SellHeldAtMarket() or sold
				end
			end
			cc = Char()
			if sold and not (cc and cc:FindFirstChild("HeldFish")) then return true end
			sleep(1.0, 1.6)
		end
	end
	setStatus("ขายไม่สำเร็จ: ไม่สามารถเดินทางไปตลาดปลาได้")
	return false
end

local function CageWithRoom()
	local st = Invoke("GetState")
	if not (type(st) == "table" and type(st.data) == "table") then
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
		setStatus("นำปลาใส่กระชังที่ " .. idx)
		return true
	end
	Hub.LastCageFail = type(res) == "table" and tostring(res.key) or "nil"
	setStatus("ไม่สามารถใส่ปลาลงกระชังได้: " .. Hub.LastCageFail)
	return false
end

local function Fishing() return Hub.Toggles.AutoFish or Hub.Toggles.AutoIsland end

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

local function PourToCage()
	local index = CageWithRoom()
	if not index then setStatus("กระชังเต็มหรือไม่สามารถอ่านข้อมูลกระชังได้") return false end
	local plot = PlotByOwner() or PlotFallback()
	local goal = plot and PourSpot(plot, index)
	if not goal then setStatus("ไม่พบจุดเทปลาลงกระชัง") return false end
	local c, hum = Char()
	if not c then return false end
	local bucket = c:FindFirstChild("Fish bucket") or LocalPlayer.Backpack:FindFirstChild("Fish bucket")
	if bucket and bucket.Parent ~= c then pcall(hum.EquipTool, hum, bucket) sleep(0.4, 0.7) end
	setStatus("กำลังเดินไปเทปลาลงกระชัง")
	PathTo(goal, function() return Hub.Running and Fishing() end)
	local t0 = os.clock()
	while os.clock() - t0 < 3 do
		local tg = LocalPlayer:GetAttribute("BucketPourTarget")
		if type(tg) == "string" and tg:match("^cage") then break end
		task.wait(0.1)
	end
	local tg = LocalPlayer:GetAttribute("BucketPourTarget")
	if not (type(tg) == "string" and tg:match("^cage")) then setStatus("ไม่สามารถเทปลาลงกระชังได้ (อยู่นอกระยะ)") return false end
	SellGap()
	local res = Invoke("FishBucket", "Pour")
	if type(res) == "table" and res.ok then
		local n = type(res.args) == "table" and res.args.count or "?"
		setStatus("เทปลาลงกระชังแล้ว " .. tostring(n) .. " ตัว")
		return true
	end
	setStatus("ไม่สามารถเทปลาลงกระชังได้: " .. tostring(type(res) == "table" and res.key or "?"))
	return false
end

local Cull = { judged = setmetatable({}, { __mode = "k" }), keptIds = {} }

function Cull.on() return Hub.Running and (Cull.manual or Hub.Toggles.DropCheap) end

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
	setStatus(string.format("กำลังปล่อยปลามูลค่าต่ำ %s (%d บาท)", tostring(data.species), price))
	task.wait((tonumber(data.hold) or 3) + 0.3)
	for _ = 1, 4 do
		if held.Parent ~= c or not Cull.on() then break end
		local res = Invoke("ReleaseHeldFish", "Release", data.id)
		if type(res) == "table" and res.ok then
			Hub.Stats.Dropped = (Hub.Stats.Dropped or 0) + 1
			setStatus(string.format("ปล่อยปลามูลค่าต่ำลงทะเลแล้ว %s (%d บาท) • รวม %d", tostring(data.species), price, Hub.Stats.Dropped))
			local t0 = os.clock()
			while held.Parent == c and os.clock() - t0 < 3 do task.wait(0.05) end
			return true
		end
		task.wait(0.5)
	end
	return false
end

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
				Cull.keptIds[v.id] = true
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

function Cull.now()
	Cull.request, Cull.manual = false, true
	table.clear(Cull.keptIds)
	table.clear(Cull.judged)
	local ok, n = pcall(function()
		local count = Cull.held() and 1 or 0
		return count + Cull.bucket()
	end)
	Cull.manual = false
	setStatus(ok and ("คัดปลาเสร็จสิ้น " .. n .. " ตัว") or ("คัดปลาไม่สำเร็จ: " .. tostring(n):sub(1, 60)))
end

local function StoreHeldFish()
	local t0 = os.clock()
	while Hub.Running and os.clock() - t0 < 4 do
		local c = Char()
		local held = c and c:FindFirstChild("HeldFish")
		if held then
			local w0 = os.clock()
			while held.Parent == c and os.clock() - w0 < 1.6 do task.wait(0.05) end
			c = Char()
			held = c and c:FindFirstChild("HeldFish")
			if not held then return true end
			if held:GetAttribute("BucketOk") ~= true and TryCageHeld() then return true end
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
		setStatus("กำลังเดินไปยังจุดตกปลา")
		WalkNear(hole + Vector3.new(0, 3, 0), 3.5, function() return Hub.Running and Fishing() end)
	end
	return hole
end

local function AtSea()
	local zone = LocalPlayer:GetAttribute("SeaZone")
	return type(zone) == "string" and zone ~= "" and zone ~= "RaftHole"
end

local function FishOnce()
	local c, _, hrp = Char()
	if not c then return sleep(1) end
	local atSea = AtSea()

	if Hub.Toggles.DropCheap and c:FindFirstChild("HeldFish") then Cull.held() end
	if Hub.Toggles.AutoIsland and atSea and c:FindFirstChild("HeldFish") and not StoreHeldFish() then return end
	if c:FindFirstChild("HeldFish") then
		if not StoreHeldFish() then
			if atSea then setStatus("ถังและกระชังไม่สามารถรับปลาตัวนี้ได้ กรุณาขับเรือกลับไปขาย") return sleep(3) end
			Hub.FishBack = true
			if Hub.Toggles.AutoSell then GoSell() else setStatus("ถือปลาค้างอยู่ (ถังเต็มหรือปลามีขนาดใหญ่) กรุณาเปิดระบบขายอัตโนมัติ") return sleep(3) end
		end
	end
	if BucketFull() and not (Hub.FillTied and Hub.Toggles.AutoIsland and atSea) then
		if atSea then setStatus("ถังเต็ม กรุณาขับเรือกลับไปขาย") return sleep(3) end
		Hub.FishBack = true
		local poured = Hub.Toggles.CageMode and PourToCage()
		if not poured and Hub.Toggles.AutoSell then GoSell() end
		if not Fishing() then return end
	end
	if not rateOk() then setStatus("พักตามเพดานจำนวนปลาต่อชั่วโมง") return sleep(20) end

	local hole = nil
	local anywhere = Hub.Toggles.FishAnywhere and not Hub.Toggles.AutoIsland and not atSea
	if anywhere then
		-- ตกตรงที่ยืน: ไม่เดินไปจุดตกปลา ถ้าเพิ่งไปขาย/เทปลา ให้เดินกลับมาที่เดิมเท่านั้น
		if Hub.FishBack and Hub.FishPos then
			Hub.FishBack = false
			local _, _, h0 = Char()
			if h0 and flat(Hub.FishPos - h0.Position).Magnitude > 6 then
				setStatus("กำลังเดินกลับไปจุดที่ยืนตกปลา")
				WalkNear(Hub.FishPos, 3, function() return Hub.Running and Fishing() end)
			end
		end
	elseif not atSea then
		hole = GoToHole()
	end
	if not Fishing() then return end
	local rod = EquipRod()
	if not rod then setStatus("ไม่พบคันเบ็ดในกระเป๋า") return sleep(3) end
	c, _, hrp = Char()
	if not c then return end

	setStatus("กำลังโยนเบ็ด")
	local power = 0.55 + math.random() * 0.25
	pcall(function() R("FishCharge"):FireServer(true) end)
	if not sleep(power * 1.2) then return end
	if anywhere then
		if Hub.CastPos and flat(Hub.CastPos - hrp.Position).Magnitude > 8 then Hub.CastAngle = 0 end
		Hub.CastPos = hrp.Position
		Hub.FishPos = hrp.Position
	end
	local dir
	if hole and flat(hole - hrp.Position).Magnitude > 0.3 then
		dir = flat(hole - hrp.Position).Unit
	else
		local look = Workspace.CurrentCamera.CFrame.LookVector
		dir = flat(look).Magnitude > 0.01 and flat(look).Unit or flat(hrp.CFrame.LookVector).Unit

		local fleet = Hub.Toggles.AutoIsland and Workspace:FindFirstChild("Vehicles")
		local boat = fleet and fleet:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		if boat then
			local side = flat(boat:GetPivot().RightVector)
			local turns = { 0, 180, 45, 135, -45, -135, 90, -90 }
			local a = turns[(Hub.CastAngle or 0) % #turns + 1]
			if side.Magnitude > 0.01 then dir = CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(side.Unit) end
		elseif anywhere and (Hub.CastAngle or 0) > 0 then
			-- ตกตรงที่ยืนแล้วไม่มีน้ำด้านหน้า: ลองหมุนทิศโยนไปรอบตัว
			local turnsF = { 0, 180, 45, 135, -45, -135, 90, -90 }
			dir = CFrame.Angles(0, math.rad(turnsF[Hub.CastAngle % #turnsF + 1]), 0):VectorToWorldSpace(dir)
		end
	end
	local cd = 1.05 - (os.clock() - (Hub.LastResultAt or 0))
	if cd > 0 then task.wait(cd) end
	local cast = Invoke("CastLine", power, dir)
	if not (type(cast) == "table" and cast.ok and cast.args) then
		local key = type(cast) == "table" and cast.key or "?"
		setStatus("ไม่สามารถโยนเบ็ดได้: " .. tostring(key))
		if key == "CAST_NO_WATER" then Hub.CastAngle = (Hub.CastAngle or 0) + 1 end
		return sleep(2.5, 4)
	end
	local castId = cast.args.castId

	setStatus("กำลังรอปลากินเบ็ด")
	local t0 = os.clock()
	while Fishing() and Hub.Running and not Hub.OffBoat and not biteData[castId] and os.clock() - t0 < 45 do task.wait(0.05) end
	local bite = biteData[castId]
	if not bite or bite.lost or not Fishing() or Hub.OffBoat then
		Invoke("CancelCast")
		biteData[castId] = nil
		Hub.LastResultAt = os.clock()
		return
	end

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
		setStatus("ตวัดคันไม่สำเร็จ: " .. tostring(type(hook) == "table" and hook.key or "?"))
		Hub.LastResultAt = os.clock()
		return
	end
	local hookAt = os.clock()
	local params = hook.args.params

	setStatus("กำลังดึงปลา")
	local sol = SolveReel(params)
	if not sol then
		Hub.Stats.Lost += 1
		setStatus("ไม่สามารถผ่านมินิเกมได้ ปล่อยปลาตัวนี้")
		task.wait(1.5 + math.random())
		Invoke("MinigameResult", castId, false, {}, 60)
		Hub.LastResultAt = os.clock()
		return
	end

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
		setStatus("จับปลาได้: " .. tostring(f and f.species or "?") .. (f and f.mutation and f.mutation ~= "" and (" [" .. f.mutation .. "]") or ""))
	else
		Hub.Stats.Lost += 1
		setStatus("ปลาหลุดจากเบ็ด: " .. tostring(type(res) == "table" and res.key or "?"))
	end

	local h0 = os.clock()
	local ch = Char()
	while ch and not ch:FindFirstChild("HeldFish") and os.clock() - h0 < 0.35 do task.wait(0.05) end
	if Hub.Toggles.DropCheap and ch and ch:FindFirstChild("HeldFish") then Cull.held() end
	if ch and ch:FindFirstChild("HeldFish") and not StoreHeldFish() and Hub.Toggles.AutoSell and not AtSea() then Hub.FishBack = true GoSell() end
	if math.random(1, 100) <= (Hub.Settings.BreakChance or 0) then
		setStatus("หยุดพักสั้น ๆ")
		sleep(4, 14)
	end
end

local tappedAt = {}
local TAP_REST = 490

-- ===== กดปุ่มโต้ตอบ (ProximityPrompt) ให้ใช้ได้ทั้งคอมและมือถือ =====
-- ลำดับวิธี: คำสั่งตรง > สั่งกดค้างในเกม > จำลองปุ่มคีย์บอร์ด > แตะปุ่มบนหน้าจอ
-- ถ้ามีตัวตรวจผล (verify) จะลองทีละวิธีจนกว่าผลจะเกิดจริง และจำวิธีที่ใช้ได้ไว้ใช้ครั้งต่อไป
do
	local GuiService = SafeGetService("GuiService")
	local VIM = SafeGetService("VirtualInputManager")
	local METHODS = { "fire", "hold", "key", "tap" }
	local preferred

	local function promptPos(prompt)
		local at = prompt.Parent
		if at and at:IsA("Attachment") then return at.WorldPosition end
		if at and at:IsA("BasePart") then return at.Position end
		if at and at:IsA("Model") then return at:GetPivot().Position end
		return nil
	end

	local function holdTime(prompt)
		return (prompt.HoldDuration or 0) + 0.15
	end

	local function keyCode(prompt)
		local k = prompt.KeyboardKeyCode
		if not k or k == Enum.KeyCode.Unknown then return Enum.KeyCode.E end
		return k
	end

	-- หันกล้องไปที่ปุ่ม เพื่อให้ปุ่มอยู่บนหน้าจอและไม่ถูกบัง
	local function aimCamera(pos)
		local cam = Workspace.CurrentCamera
		if not (cam and pos) then return end
		pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos) end)
	end

	-- ตำแหน่งปุ่มบนหน้าจอ (ปุ่มมาตรฐานของเกมอยู่กึ่งกลางจุดที่ติดปุ่ม)
	local function screenPoint(prompt)
		local cam = Workspace.CurrentCamera
		local pos = promptPos(prompt)
		if not (cam and pos) then return nil end
		local v, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen or v.Z <= 0 then return nil end
		local inset = GuiService and GuiService:GetGuiInset() or Vector2.new(0, 0)
		local o = prompt.UIOffset
		return Vector2.new(v.X + inset.X + (o and o.X or 0), v.Y + inset.Y + (o and o.Y or 0))
	end

	local function run(method, prompt)
		if method == "fire" then
			if typeof(fireproximityprompt) ~= "function" then return false end
			return (pcall(fireproximityprompt, prompt))
		elseif method == "hold" then
			if not pcall(function() prompt:InputHoldBegin() end) then return false end
			task.wait(holdTime(prompt))
			pcall(function() prompt:InputHoldEnd() end)
			return true
		elseif method == "key" then
			local code = keyCode(prompt)
			if VIM and pcall(VIM.SendKeyEvent, VIM, true, code, false, game) then
				task.wait(holdTime(prompt))
				pcall(VIM.SendKeyEvent, VIM, false, code, false, game)
				return true
			end
			if typeof(keypress) == "function" and #code.Name == 1 then
				local byte = string.byte(code.Name)
				pcall(keypress, byte)
				task.wait(holdTime(prompt))
				pcall(keyrelease, byte)
				return true
			end
			return false
		end
		local pt = screenPoint(prompt)
		if not (VIM and pt) then return false end
		if pcall(VIM.SendMouseButtonEvent, VIM, pt.X, pt.Y, 0, true, game, 0) then
			task.wait(holdTime(prompt))
			pcall(VIM.SendMouseButtonEvent, VIM, pt.X, pt.Y, 0, false, game, 0)
			return true
		end
		if pcall(VIM.SendTouchEvent, VIM, 1, 0, pt.X, pt.Y) then
			task.wait(holdTime(prompt))
			pcall(VIM.SendTouchEvent, VIM, 1, 2, pt.X, pt.Y)
			return true
		end
		return false
	end

	-- label: ข้อความสถานะ (ไม่ใส่ก็ไม่เปลี่ยนสถานะ), settle: เวลารอดูผลต่อวิธี (วินาที)
	function Hub.PressPrompt(prompt, verify, label, settle)
		if not (prompt and prompt.Parent) then return false end
		local order = {}
		if preferred then order[1] = preferred end
		for _, m in ipairs(METHODS) do
			if m ~= preferred then order[#order + 1] = m end
		end
		for _, m in ipairs(order) do
			if not Hub.Running then return false end
			if m == "key" or m == "tap" then
				aimCamera(promptPos(prompt))
				task.wait(0.15)
			end
			if label then setStatus(string.format("%s [%s • %s]", label, keyCode(prompt).Name, m)) end
			if run(m, prompt) then
				if not verify then return true end
				local t0, limit = os.clock(), (settle or 1.5) + (prompt.HoldDuration or 0)
				local ok = verify()
				while not ok and os.clock() - t0 < limit and Hub.Running do
					task.wait(0.1)
					ok = verify()
				end
				if ok then
					if preferred ~= m then
						preferred = m
						warn(string.format("[KrakenHub] ปุ่มโต้ตอบ: ใช้ได้ด้วยวิธี %s (ปุ่ม %s)", m, keyCode(prompt).Name))
					end
					return true
				end
			end
		end
		return false
	end

	-- กดค้างปุ่มไว้จนงานเสร็จ (ปั๊มน้ำมันเติมต่อเนื่องตราบที่ยังกดค้างปุ่ม ดูจากดัมพ์ที่บันทึกไว้)
	-- started(): เช็คว่าเริ่มทำงานแล้ว, finished(): เช็คว่าเสร็จแล้ว (เสร็จแล้วจะปล่อยปุ่ม)
	local function beginHold(method, prompt)
		if method == "hold" then
			if pcall(function() prompt:InputHoldBegin() end) then
				return function() pcall(function() prompt:InputHoldEnd() end) end
			end
		elseif method == "key" then
			local code = keyCode(prompt)
			if VIM and pcall(VIM.SendKeyEvent, VIM, true, code, false, game) then
				return function() pcall(VIM.SendKeyEvent, VIM, false, code, false, game) end
			end
		end
		return nil
	end

	function Hub.HoldPrompt(prompt, started, finished, label, maxTime)
		if not (prompt and prompt.Parent) then return false end
		local function waitStart(limit)
			local t0 = os.clock()
			while Hub.Running and os.clock() - t0 < limit do
				if started() then return true end
				task.wait(0.1)
			end
			return started()
		end
		local function holdUntilDone(release)
			local t0 = os.clock()
			while Hub.Running and not finished() and os.clock() - t0 < (maxTime or 90) do task.wait(0.2) end
			release()
		end
		for _, m in ipairs({ "hold", "key" }) do
			local release = beginHold(m, prompt)
			if release then
				if label then setStatus(string.format("%s [%s • %s]", label, keyCode(prompt).Name, m)) end
				if waitStart(4) then
					holdUntilDone(release)
					return true
				end
				release()
				task.wait(0.3)
			end
		end
		if typeof(fireproximityprompt) == "function" then
			if label then setStatus(string.format("%s [%s • %s]", label, keyCode(prompt).Name, "fire")) end
			pcall(fireproximityprompt, prompt)
			if waitStart(3) then
				holdUntilDone(function() end)
				return true
			end
		end
		return false
	end
end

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
	if not prompt then setStatus("ไม่พบจุดรับงานกรีดยาง") return false end
	local holder = prompt.Parent
	local pos = holder:IsA("Attachment") and holder.WorldPosition or (holder:IsA("BasePart") and holder.Position) or desk:GetPivot().Position
	setStatus("กำลังเดินไปรับงานกรีดยาง")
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
	setStatus("ไม่สามารถรับงานกรีดยางได้: " .. tostring(prompt:GetAttribute("Why") or "?"))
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
	if not tree then setStatus("กรีดครบทุกต้นแล้ว กำลังรอต้นยางพร้อมกรีดอีกครั้ง") return sleep(10) end

	local pivot = tree:GetPivot()
	local att = tree:FindFirstChild("RubberTapSpot", true)
	local spot = att and att.WorldPosition or pivot:PointToWorldSpace(Vector3.new(-0.33, 3.1, 0.56))
	local out = flat(spot - pivot.Position)
	out = out.Magnitude > 0.05 and out.Unit or Vector3.new(0, 0, 1)
	local stand = Vector3.new(spot.X, pivot.Position.Y, spot.Z) + out * 2.4 + Vector3.new(0, 3, 0)
	setStatus("กำลังเดินไปยังต้นยาง")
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
		setStatus("ไม่สามารถกรีดต้นนี้ได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return sleep(1.2, 2)
	end
	setStatus("กำลังกรีดยาง")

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

local Wanted, Danger
do
	local DURIAN_FENCE = { minX = 52, maxX = 392, minZ = 867, maxZ = 1090 }
	local DURIAN_EXITS = {
		Vector3.new(229.5, 10, 840), Vector3.new(229.5, 10, 1118), Vector3.new(24, 10, 978), Vector3.new(418, 10, 900),
	}
	local CALM_STATES = { Patrol = true, Return = true, Idle = true, Roam = true, Asleep = true, Sleep = true }
	local skipFruit = {}

	local function durianKeep() return Hub.Running and Hub.Toggles.AutoDurian end

	local function Threats()
		local list = {}
		local folder = Workspace:FindFirstChild("OrchardOwners")
		if not folder then return list end
		for _, m in ipairs(folder:GetChildren()) do
			local state = m:GetAttribute("State")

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
			if t.isDog then d = d * 1.6 end
			best = math.min(best, d)
		end
		return best
	end

	local lastCutAt = -math.huge
	local POLICE_STATION = Vector3.new(305, 7, 540)

	function Wanted()
		return (tonumber(LocalPlayer:GetAttribute("WantedStars")) or 0) > 0 or LocalPlayer:GetAttribute("ThiefTag") == true
	end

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

	function Danger()
		local _, _, hrp = Char()
		if not hrp then return false end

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
		setStatus("กำลังหลบหนี: " .. tostring(why))
		local best, bestScore
		for _, exit in ipairs(DURIAN_EXITS) do
			local score = math.min(ThreatNear(exit), 150) - flat(exit - hrp.Position).Magnitude * 0.6
			if not bestScore or score > bestScore then best, bestScore = exit, score end
		end
		PathTo(best, durianKeep)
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

	-- ไม่ปิดสวิตช์เอง: แจ้งสถานะ พักสั้นๆ แล้วลองใหม่
	local function stopDurian(msg)
		StopWalk()
		setStatus(msg)
		local t0 = os.clock()
		while os.clock() - t0 < 6 and Hub.Running and Hub.Toggles.AutoDurian do task.wait(0.25) end
	end

	local function StashCarried()
		local basket = MyBasket()
		local _, _, hrp = Char()
		if not hrp then return end
		if InGarden(hrp.Position) and (Danger()) then return Flee("ถือของอยู่ คนสวนใกล้") end

		local safeBasket = basket and flat(basket.WorldPosition - hrp.Position).Magnitude < 300
			and flat(basket.WorldPosition - POLICE_STATION).Magnitude > 200 and PoliceDist(basket.WorldPosition) > 100
		if safeBasket and BasketHasRoom() then
			setStatus("กำลังนำทุเรียนไปใส่ตะกร้ารถ")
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
		if LocalPlayer:GetAttribute("Jailed") == true then return stopDurian("ถูกจับเข้าเรือนจำ — หยุดการเก็บทุเรียนอัตโนมัติ") end

		local job = LocalPlayer:GetAttribute("Job")
		if job ~= nil then
			if job ~= "Rubber" then return stopDurian("ลาออกจากงาน " .. tostring(job) .. " ก่อนถึงจะสอยได้") end
			setStatus("ยกเลิกงานกรีดยางก่อนไปเก็บทุเรียน")
			Invoke("RubberJob", "Quit")
			return sleep(1.5, 2.5)
		end
		if LocalPlayer:GetAttribute("Carrying") ~= nil then return StashCarried() end
		if MyBasket() and not BasketHasRoom() then return stopDurian("ตะกร้าเต็มแล้ว — เอาไปขายที่เกาะผู้รับซื้อ") end
		local bad, why = Danger()
		if bad then return Flee(why) end

		local fruit = PickDurian(hrp)
		if not fruit then setStatus("กำลังรอให้คนเฝ้าสวนและสุนัขออกห่างจากต้นทุเรียน") return sleep(3, 5) end
		local id, tip = fruit.Name, fruit:GetAttribute("Tip")

		local dy = math.max(0, tip.Y - 10)
		local radius = math.clamp(math.sqrt(math.max(0, 14.5 * 14.5 - dy * dy)) - 1, 2, 8)
		local from = flat(hrp.Position - tip)
		from = from.Magnitude > 0.1 and from.Unit or Vector3.new(0, 0, -1)
		local stand = Vector3.new(tip.X, 10, tip.Z) + from * radius
		setStatus("กำลังเดินไปยังต้นทุเรียน")
		local startPos = hrp.Position
		local arrived = WalkNear(stand, 2.5, safeWalk)
		if not durianKeep() then return end
		_, _, hrp = Char()
		if hrp and not arrived and not (Danger()) and flat(hrp.Position - startPos).Magnitude < 5 then
			walkFails += 1
			if walkFails >= 3 then walkFails = 0 return stopDurian("ไม่พบเส้นทางเดิน กรุณาเคลื่อนตัวออกจากจุดที่ติดด้วยตนเอง แล้วเปิดใช้งานอีกครั้ง") end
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
			setStatus("ไม่สามารถสอยทุเรียนได้: " .. tostring(type(res) == "table" and res.key or "?"))
			return sleep(1.5, 2.5)
		end
		setStatus("กำลังสอยทุเรียน")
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

		sleep(1.2, 1.8)
		local drop = FindDropped(id, tip)
		if not drop then setStatus("ไม่พบผลที่ตกพื้น") return sleep(1) end
		local dropPos = drop:GetPivot().Position
		WalkNear(dropPos + Vector3.new(0, 3, 0), 4, safeWalk)
		bad, why = Danger()
		if bad then return Flee(why) end
		if not (durianKeep() and drop.Parent) then return end
		res = Invoke("PickUpFruit", drop.Name)
		if not (type(res) == "table" and res.ok) then
			setStatus("ไม่สามารถเก็บผลได้: " .. tostring(type(res) == "table" and res.key or "?"))
			return sleep(1, 2)
		end
		setStatus("เก็บทุเรียนแล้ว (สอยรวม " .. Hub.Stats.Durian .. ")")
		return sleep(0.4, 1)
	end
end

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

		if field == "MAX_SPEED" then return math.max(orig, 86) end
		if field == "SLOW_SPEED" then return Hub.Toggles.BoatSlowZone and math.max(orig, 40) or orig end
		if field == "ACCEL_SCALE" then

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

	task.spawn(function()
		while Hub.Running do
			if Hub.Toggles.BoatBoost then pcall(BoatBoost.apply) elseif BoatBoost.saved then pcall(BoatBoost.restore) end
			task.wait(2)
		end
		pcall(BoatBoost.restore)
	end)
end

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

	function BikeBoost.sync()
		if Hub.Running and Hub.Toggles.BikeBoost then pcall(BikeBoost.apply) else pcall(BikeBoost.restore) end
	end

	task.spawn(function()
		while Hub.Running do
			pcall(BikeBoost.sync)
			task.wait(2)
		end
		pcall(BikeBoost.restore)
	end)
end

local TurnBoost = {}
do

	local BOAT = { TURN_SCALE = 1, TURN_SLOW_ZONE_DEG = 1, MIN_RADIUS = -1, YAW_RESPONSE = -1, YAW_RELEASE = -1, SLIP_LOW = -1, SLIP_TOP = -1 }
	local LAND = { STEER_RATE = 1, STEER_RETURN = 1, YAW_RESPONSE = 1, RADIUS_MIN = -1, RADIUS_ADD = -1 }
	local saved = {}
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

				if type(t) == "table" and type(rawget(t, "TOP")) == "number" and type(rawget(t, "RADIUS_MIN")) == "number" then
					patch(t, LAND, mult)
				end
			end

			if boatChanged and Feel.refresh then pcall(Feel.refresh) end
		end
	end

	function TurnBoost.restore() pcall(run, 1, 1) end

	-- ตัวคูณของโหมด "เลี้ยวทันที": อัตราเลี้ยว x5 และหารความหน่วงของเกม (YAW/SLIP/รัศมีเลี้ยวต่ำสุด) ด้วย 5
	-- เกมอนุญาตแค่ผ่านค่า config นี้ เพราะ heading ถูกคำนวณในสคริปต์ของเกม
	local SNAP_MULT = 5

	function TurnBoost.sync()
		if not Hub.Running then return TurnBoost.restore() end
		local mult = Hub.Toggles.TurnBoost and (Hub.Settings.TurnPercent or 160) / 100 or 1
		local boatMult = (Hub.Toggles.TurnBoost and not Hub.Toggles.AutoIsland) and mult or 1
		if Hub.Toggles.BoatSnapTurn and (Hub.Toggles.AutoIsland or Hub.Toggles.BoatCamSteer) then
			boatMult = math.max(boatMult, SNAP_MULT)
		end
		-- ช่วงเข้าจอด: ใช้ค่าเลี้ยวปกติของเกม (ไม่คูณ x5) ไม่งั้นแตะนิดเดียวเรือหมุนแรงเกิน
		if Hub.Docking then mult, boatMult = 1, 1 end
		if mult == 1 and boatMult == 1 then return TurnBoost.restore() end
		pcall(run, mult, boatMult)
	end

	task.spawn(function()
		while Hub.Running do
			pcall(TurnBoost.sync)
			task.wait(2)
		end
		TurnBoost.restore()
	end)
end

local ISLANDS = {
	RockIsland = { name = "เกาะหิน", goal = Vector3.new(223, 0, -752), radius = 95, via = {}, fuel = 5 },
	KohTapu = { name = "เกาะตาปูน", goal = Vector3.new(1490, 0, 1050), radius = 120, via = { Vector3.new(760, 0, -90), Vector3.new(1100, 0, 700) }, fuel = 9 },
	OpenSea = { name = "ทะเลเปิด", goal = Vector3.new(260, 0, -420), radius = 45, via = {}, fuel = 4 },
	-- ทะเลลึก/ทะเลลึกไกล: พิกัดมาจากการขับจริง (KrakenDump) SeaZone = "DeepSea" / "FarDeep"
	-- เส้นทางเลี้ยวตามร่องที่ขับผ่านจริง (ตะวันออกของเกาะหิน) ขอบโซน DeepSea อยู่ราว Z -1450..-1510, FarDeep เริ่มราว Z -1670..-1745
	-- settle = ต้องเข้าไปใกล้จุดตกปลาเท่านี้ก่อนถึงจะถือว่าถึง (กันตกที่ขอบโซนแล้วลอยออกนอกโซน)
	-- ต้องน้อยกว่าระยะจากขอบโซนถึงจุดตกปลา (DeepSea ขอบเหนือห่างจุดตกปลาราว 80-140) ไม่งั้นเรือเบรกทันทีที่แตะขอบ
	DeepSea = { name = "ทะเลลึก", goal = Vector3.new(500, 0, -1590), radius = 40, settle = 55, fuel = 8, minLv = 2, beta = true,
		via = { Vector3.new(760, 0, -90), Vector3.new(756, 0, -251), Vector3.new(810, 0, -900) } },
	FarDeep = { name = "ทะเลลึกไกล", goal = Vector3.new(500, 0, -1900), radius = 40, settle = 55, fuel = 10, minLv = 3, beta = true,
		via = { Vector3.new(760, 0, -90), Vector3.new(756, 0, -251), Vector3.new(810, 0, -900) } },
}

-- "BestSea" = เลือกให้อัตโนมัติตามเรือที่มี: Lv3 → ทะเลลึกไกล, Lv2 → ทะเลลึก, Lv1 → เกาะตาปูน
-- เลเวลเรือที่ใช้อยู่ตอนนี้: ดูจากเรือที่ลงน้ำจริงก่อน ถ้ายังไม่มีเรือใช้ค่าของผู้เล่น
local function boatLevel()
	local v = workspace:FindFirstChild("Vehicles")
	local m = v and v:FindFirstChild("Boat_" .. LocalPlayer.UserId)
	return tonumber(m and m:GetAttribute("BoatLevel")) or tonumber(LocalPlayer:GetAttribute("BoatLevel")) or 1
end

-- เลือกที่ตกปลาได้เฉพาะที่เรือถึง: ทะเลลึกต้อง Lv2 ขึ้นไป ทะเลลึกไกลต้อง Lv3 (ตรงกับป้ายบนแผนที่เกม)
local function seaAllowed(id)
	local info = ISLANDS[id]
	return not (info and info.minLv and boatLevel() < info.minLv)
end

local function resolveSea(id)
	if id ~= "BestSea" then return id end
	local lv = boatLevel()
	if lv >= 3 then return "FarDeep" elseif lv >= 2 then return "DeepSea" end
	return "KohTapu"
end
local Island = {}
do
	local Sail
	Sail = { CELL = 12, held = {} }

	function Sail.boat()
		local v = workspace:FindFirstChild("Vehicles")
		local m = v and v:FindFirstChild("Boat_" .. LocalPlayer.UserId)
		return m, m and (m:FindFirstChild("DriverSeat") or m:FindFirstChildWhichIsA("VehicleSeat", true))
	end

	-- มือถือใช้วิธีเดียวกับคอม (ส่งปุ่ม W/A/S/D จำลอง) ถ้าส่งปุ่มไม่ได้หรือเรือไม่ตอบสนองซ้ำๆ ระบบสลับไปเขียนค่าเข้าที่นั่งเองอัตโนมัติ (Sail.key / Sail.sync)
	Sail.direct = false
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
			Sail.direct = true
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

	function Sail.sync()
		if Sail.direct then return end
		local _, seat = Sail.boat()
		local K = Enum.KeyCode
		local function want(plus, minus) return (Sail.held[plus] and 1 or 0) - (Sail.held[minus] and 1 or 0) end
		local function sign(v) return v > 0.1 and 1 or v < -0.1 and -1 or 0 end
		-- ระบบเล็งหัวเรือ (snapSteer) เขียน SteerFloat เองโดยไม่กดปุ่ม A/D จึงไม่นับว่าพวงมาลัยคลาด
		-- (เดิมนับเป็นคลาด -> ส่งปุ่มซ้ำ/สลับโหมดเขียนที่นั่งตรง ทำให้เรือกระตุกและวนบนมือถือ)
		local snapAim = os.clock() < (Sail.aimUntil or 0) and (Hub.Toggles.BoatSnapTurn or Sail.forceAim)
		if not seat or (sign(seat.ThrottleFloat) == want(K.W, K.S) and (snapAim or sign(seat.SteerFloat) == want(K.D, K.A))) then
			Sail.badSince = nil
			if seat then Sail.resyncs = 0 end
			return
		end
		Sail.badSince = Sail.badSince or os.clock()
		if os.clock() - Sail.badSince < 0.25 then return end
		Sail.badSince = nil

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

	-- ===== เลี้ยวทันที: สั่งผ่านพวงมาลัยของเกม =====
	-- BoatDrive ของเกมเก็บ heading/course ไว้ในสคริปต์เอง แล้วดันตัวเรือตามค่านั้นทุกเฟรม
	-- ถ้าหมุนตัวเรือเอง เกมจะดึงกลับและเรือไถล/ถอยหลัง (ยืนยันจากดัมป์) จึงต้องสั่งผ่าน SteerFloat แทน
	-- 1) TurnBoost (SNAP_MULT) เร่งอัตราเลี้ยวและตัดความหน่วงของเกม 2) ตัวนี้คำนวณค่าพวงมาลัย -1..1 จากมุมที่เหลือ
	Sail.aim, Sail.aimUntil = nil, 0
	Sail.snapTau = 0.16 -- เวลา (วินาที) ที่ใช้ปรับหัวเรือให้ตรง: น้อย = คม, มาก = นุ่ม
	local UIS = game:GetService("UserInputService")
	local SnapHandling, SnapFeel, SnapBoatCfg
	do
		local Ocean = ReplicatedStorage:FindFirstChild("Ocean")
		local bh = Ocean and Ocean:FindFirstChild("BoatHandling")
		if bh then pcall(function() SnapHandling = require(bh) end) end
		pcall(function() SnapFeel = require(Shared.Config.VehicleFeel) end)
		pcall(function() SnapBoatCfg = require(Shared.Config.Boat) end)
	end

	local cfgCache = { m = nil, cfg = nil, at = 0 }
	local function boatCfg(m)
		if cfgCache.m == m and cfgCache.cfg and os.clock() - cfgCache.at < 1 then return cfgCache.cfg end
		local cfg
		if SnapFeel and type(SnapFeel.boatConfigOf) == "function" and SnapBoatCfg then
			local ok, c = pcall(SnapFeel.boatConfigOf, SnapBoatCfg, m)
			if ok and type(c) == "table" then cfg = c end
		end
		cfgCache.m, cfgCache.cfg, cfgCache.at = m, cfg, os.clock()
		return cfg
	end

	-- อัตราเลี้ยว (rad/s) เมื่อหมุนพวงมาลัยสุด ที่ความเร็วนี้ ตามสูตรของเกมเอง
	local function fullLock(m, speed)
		local cfg = boatCfg(m)
		if SnapHandling and cfg then
			local ok, r = pcall(SnapHandling.turnRate, speed, cfg)
			if ok and type(r) == "number" and r == r and r > 0.05 and r < 1000 then return r end
		end
		return math.rad(150)
	end

	local latch = 0
	-- ระบบกันเรือแกว่ง/หมุนวน (ทำงานเสมอ ไม่มีสวิตช์): หน่วงการเลี้ยวตามอัตราหมุนจริง, จำกัดความเร็วที่พวงมาลัยสลับ,
	-- ตรงแนวแล้วคือหยุดเลี้ยว (มีช่วงกันสั่น), และถ้าหมุนเกือบรอบอยู่กับที่จะปล่อยพวงมาลัยตรงสั้นๆ เพื่อหลุดวง
	local yawPrev, yawPrevT, yawRate = nil, 0, 0
	local sPrev, sPrevT = 0, 0
	local settled = false
	local errPrev, coastUntil = nil, 0
	Sail.aligned, Sail.headErr = false, 0 -- สคริปต์รู้ว่าหัวเรือตรงแนวเป้าหมายหรือยัง (ตรง = คลาด <0.06 เรเดียนและไม่กำลังหมุน)
	local spinAcc, spinT0, spinPos, spinBreakUntil = 0, 0, nil, 0
	local function snapSteer()
		local m, seat = Sail.boat()
		local _, hum = Char()
		if not (m and seat and hum and hum.SeatPart == seat) then latch = 0 return end
		local aim
		if Hub.Toggles.AutoIsland then
			if not (Hub.Toggles.BoatSnapTurn or Sail.forceAim) or os.clock() > Sail.aimUntil then latch = 0 return end
			aim = Sail.aim
		elseif Hub.Toggles.BoatCamSteer and not IS_TOUCH and UIS:IsKeyDown(Enum.KeyCode.W) then
			local cam = workspace.CurrentCamera
			if not cam then return end
			local f = flat(cam.CFrame.LookVector)
			if f.Magnitude < 0.01 then return end
			f = f.Unit
			local r = Vector3.new(-f.Z, 0, f.X)
			local side = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
			aim = f + r * side
		end
		if not aim or aim.Magnitude < 0.01 then latch = 0 return end
		aim = flat(aim).Unit
		local look = flat(seat.CFrame.LookVector)
		if look.Magnitude < 0.01 then return end
		look = look.Unit
		local right = Vector3.new(-look.Z, 0, look.X)
		local err = math.atan2(right:Dot(aim), look:Dot(aim)) -- บวก = เป้าหมายอยู่ทางขวา (เหมือนกด D)
		local a = math.abs(err)
		local speed = math.abs(flat(seat.AssemblyLinearVelocity):Dot(look))
		local now = os.clock()
		local dt = 1 / 60
		local dth = 0
		if yawPrev and now > yawPrevT and now - yawPrevT < 0.3 then
			dt = now - yawPrevT
			dth = math.atan2(Vector3.new(-yawPrev.Z, 0, yawPrev.X):Dot(look), yawPrev:Dot(look))
			yawRate = yawRate * 0.7 + (dth / dt) * 0.3
		else
			yawRate = 0
		end
		yawPrev, yawPrevT = look, now
		if now - sPrevT > 0.3 then sPrev = 0 settled = false end

		-- หมุนอยู่กับที่ (สะสมมุมหมุนเกือบรอบแต่ตำแหน่งแทบไม่ขยับ): ปล่อยตรงสั้นๆ ให้เรือแล่นออกจากวง
		local here = flat(seat.Position)
		if not spinPos or now - spinT0 > 3 then spinPos, spinT0, spinAcc = here, now, 0 end
		spinAcc += math.abs(dth)
		if spinAcc > 5 and (here - spinPos).Magnitude < 14 then
			spinBreakUntil, spinPos = now + 1.5, nil
		end
		if now < spinBreakUntil then
			latch, sPrev, sPrevT, settled = 0, 0, now, false
			seat.SteerFloat = 0
			return
		end

		-- ตรวจว่าตรงหรือไม่ตรง + จับการเลี้ยวเกิน: ถ้าหัวเรือเพิ่งข้ามแนวเป้าหมาย (เครื่องหมายมุมคลาดสลับ)
		-- ให้ปล่อยพวงมาลัยตรงชั่วครู่ ปล่อยเรือไหลเข้าแนวเอง แทนหักสวนกลับจนแกว่ง
		Sail.headErr = err
		Sail.aligned = a < 0.06 and math.abs(yawRate) < 0.2
		if now - sPrevT > 0.3 then errPrev = nil end
		if errPrev and errPrev * err < 0 and a < 0.5 then coastUntil = now + 0.35 end
		errPrev = err
		if now < coastUntil and a < 0.35 then
			latch, sPrev, sPrevT = 0, 0, now
			seat.SteerFloat = 0
			return
		end

		-- หน่วงตามอัตราหมุนจริง (คาดการณ์ล่วงหน้า) เฉพาะตอนมุมไม่มาก เพื่อไม่ให้เลี้ยวเกินแล้วสลับไปมา
		-- ค่าหน่วงจริงของเรือ (ดัมพ์: YAW_RESPONSE 0.22 วินาที = หัวเรือตอบสนองพวงมาลัยช้ากว่าสั่ง) ใช้คำนวณเวลาล่วงหน้า
		-- ที่ทำให้ลูปคุมหน่วงพอดี (critically damped) ไม่เลี้ยวเกิน: Td = (2*sqrt(Tp/tau) - 1)*tau แล้วบวกหน่วงของเฟรม
		-- วิ่งทางไกล (ไม่ได้ตั้งค่าเข้าจอดไว้) = cruise: ยิ่งเร็วยิ่งเลี้ยวนุ่ม ดัมพบเรือส่ายซ้ายขวา +-20 องศาที่ความเร็ว 30
		-- (tau คงที่ 0.16 วินาทีทุกความเร็ว) และมือถือเฟรมช้า (dt เฉลี่ย 70ms สูงสุด 466ms) ทำให้การเดาล่วงหน้าเกินจริงแล้วหักสวน
		local cruise = Sail.aimTau == nil
		local tau = Sail.aimTau or Sail.snapTau
		if cruise then tau = math.max(tau, 0.16 + math.min(speed, 40) * 0.012) end
		local cfgB = boatCfg(m)
		local tp = cfgB and tonumber(cfgB.YAW_RESPONSE) or 0.22
		local td = math.clamp((2 * math.sqrt(tp / tau) - 1) * tau, 0.05, 0.4) + math.min(dt, 0.12)
		local errP = a < 1.2 and (err - yawRate * td) or err
		local s = errP / tau / fullLock(m, speed)
		-- เป้าหมายอยู่ด้านหลัง: ล็อกทิศเลี้ยวไว้ ไม่ให้สลับซ้ายขวาไปมา
		if a > 2.4 then
			if latch == 0 then latch = err >= 0 and 1 or -1 end
		elseif a < 1.4 then
			latch = 0
		end
		if latch ~= 0 then s = latch end
		s = math.clamp(s, -1, 1)
		if a < 0.004 then
			s = 0
		elseif a > (cruise and 0.06 or 0.03) and math.abs(s) < 0.1 then
			s = (s >= 0 and 1 or -1) * 0.1 -- กันค่าเล็กเกินจนเกมไม่ตอบสนอง
		end
		-- ตรงแนวแล้วคือหยุดเลี้ยว: เข้าช่วง <0.03 แล้วนิ่งไว้จนกว่าจะคลาดเกิน 0.06 (กันสั่นรอบแนว)
		-- cruise: ช่วงนิ่งกว้างขึ้นเล็กน้อย (0.05/0.09 เรเดียน) กันหักไปมารอบแนว / ตอนเข้าจอดยังคมเท่าเดิม (0.03/0.06)
		if settled then
			if a > (cruise and 0.09 or 0.06) then settled = false end
		elseif a < (cruise and 0.05 or 0.03) and math.abs(yawRate) < 0.3 then
			settled = true
		end
		if settled then s = 0 end
		-- จำกัดอัตราเปลี่ยนของพวงมาลัย (สุดซ้าย->สุดขวา ≥ 0.25 วินาที) กันสลับซ้ายขวาถี่
		-- ช่วงเข้าจอด: เลี้ยวทีละนิดช้าๆ จำกัดแรงหักพวงมาลัย (Sail.aimMax) และความเร็วที่พวงมาลัยเปลี่ยน (Sail.aimSlew)
		local cap = Sail.aimMax
		if cap then
			if a > 0.9 then cap = math.max(cap, 0.6) end -- เฉียงมากยังต้องหักพอให้ทัน
			s = math.clamp(s, -cap, cap)
		end
		-- วิ่งเร็วและคลาดไม่มาก: พวงมาลัยเปลี่ยนช้าลง (5/วินาที) / คลาดมากใช้เหมือนเดิม (8/วินาที) / ไม่ให้ dt เฟรมค้างทำให้กระโดดทีเดียว
		local step = (Sail.aimSlew or ((cruise and a < 0.6) and 5 or 8)) * math.min(dt, 0.12)
		s = math.clamp(s, sPrev - step, sPrev + step)
		sPrev, sPrevT = s, now
		seat.SteerFloat = s
	end
	-- ผูกหลัง writeSeat/Input ของเกม (Input+2) เพื่อให้ค่าของเราเป็นค่าสุดท้ายก่อนเกมอ่าน
	do
		local bindName = "KrakenSnap_" .. HttpService:GenerateGUID(false):sub(1, 8)
		RunService:BindToRenderStep(bindName, Enum.RenderPriority.Input.Value + 3, function()
			if Hub.Running then pcall(snapSteer) end
		end)
		AddConn({ Disconnect = function() pcall(RunService.UnbindFromRenderStep, RunService, bindName) end })
	end

	function Sail.to(goal, stopRadius, keepGoing, arrived, through)
		local extra = {}
		local lastPlan, path, idx, planning = 0, nil, 1, false
		local markPos, markT, stuckCount = nil, os.clock(), 0
		local started = os.clock()
		local prevPos, prevT, smooth, turnSide = nil, 0, Sail.speed or 0, 0
		local closest = math.huge
		local nearSince = nil
		local escape = false
		while os.clock() - started < 240 do
			local m, seat = Sail.boat()
			local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
			if not (seat and hum and hum.SeatPart == seat) then Sail.release() return false, "ไม่ได้นั่งที่คนขับ" end
			if keepGoing and not keepGoing() then Sail.release() return false, "หยุด" end
			local pos = flat(seat.Position)
			local dist = (flat(goal) - pos).Magnitude
			closest = math.min(closest, dist)

			local passed = through and closest < 110 and dist > closest + 25
			-- มือถือ: เรือเลี้ยวช้ากว่า ถ้าวนอยู่ใกล้จุดตั้งลำแต่เข้าไม่ถึงรัศมีเล็กๆ (วนเป็นวงรอบจุด)
			-- ค่อยๆ ขยายรัศมีรับว่าถึงแล้ว ให้เรือไปต่อขั้นเข้าเทียบแทนวนอยู่ตรงนั้น (คอมไม่ใช้)
			local effRadius = stopRadius
			if IS_TOUCH and not through and stopRadius < 30 then
				if dist < stopRadius * 3 + 20 then nearSince = nearSince or os.clock() else nearSince = nil end
				if nearSince then effRadius = stopRadius + math.min(12, math.max(0, os.clock() - nearSince - 3) * 3) end
			end
			if dist <= effRadius or passed or (arrived and arrived()) then
				if not through and not Sail.noReverse then Sail.brake() end
				return true, "ถึงแล้ว"
			end

			local look = flat(seat.CFrame.LookVector).Unit
			-- ไม่จำกัดแรงหักพวงมาลัยระหว่างไปจุดหมาย: การจำกัดทำให้วงเลี้ยวกว้างกว่ารัศมีเป้า เรือจึงวนรอบจุดไม่เข้าสักที
			Sail.aimMax, Sail.aimSlew = nil, nil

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

			-- กันวนรอบเป้า (มือถือ): คำนวณรัศมีเลี้ยวต่ำสุดจากสูตรของเกมเอง (ความเร็ว / อัตราเลี้ยวสุดพวงมาลัย)
			-- ถ้าเป้าอยู่ข้างหลัง/ข้างตัวและอยู่ในวงเลี้ยว เรือเลี้ยวเข้าไม่ได้ ให้ขับตรงออกไปจนพ้นวงแล้วค่อยเลี้ยวกลับ
			if IS_TOUCH and not Sail.noReverse and not through and stopRadius < 30 and dist > stopRadius then
				local sp = math.max(smooth, 10)
				local R = math.clamp(sp / fullLock(m, sp), 8, 60)
				if dist < R * 1.8 and math.abs(err) > 1.1 then
					escape = true
				elseif dist > R * 2.4 or math.abs(err) < 0.5 then
					escape = false
				end
				if escape then
					dir, err = look, 0
					setStatus("เป้าอยู่ในวงเลี้ยว ขับตรงออกไปก่อนแล้วค่อยเลี้ยวกลับ")
				end
			else
				escape = false
			end
			if Hub.Toggles.BoatSnapTurn then err = 0 end
			local ahead = 24 + math.min(smooth, 80) * 0.3
			local near = Sail.blocked(pos.X + look.X * ahead, pos.Z + look.Z * ahead, overlapParams(), 0)

			local limit = 999
			if Sail.noReverse then
				if dist < stopRadius + 70 then limit = 32 end -- โหมดท่าเร็ว: ไม่ชะลอตั้งแต่ไกล เบรกแค่ช่วงใกล้ท่า
			elseif not through then
				if dist < stopRadius + 240 then limit = 45 end
				if dist < stopRadius + 110 then limit = 22 end
				if stopRadius < 12 and dist < 30 then limit = 9 end
			end
			if math.abs(err) > 1.6 then limit = math.min(limit, 30) end
			if near then limit = math.min(limit, 16) end
			if escape then limit = math.max(limit, 16) end

			local throttle = Sail.held[Enum.KeyCode.W] or false
			if limit >= 999 or smooth < limit * 0.8 then throttle = true
			elseif smooth > limit * 1.2 then throttle = false end
			Sail.key(Enum.KeyCode.W, throttle)

			local overshot = math.abs(err) > 1.6
			Sail.key(Enum.KeyCode.S, not Sail.noReverse and not throttle and (not through or overshot) and smooth > math.max(limit * 1.6, 35))

			if Hub.Toggles.BoatSnapTurn then
				Sail.aim, Sail.aimUntil = dir, os.clock() + 0.35
				Sail.key(Enum.KeyCode.D, false)
				Sail.key(Enum.KeyCode.A, false)
			else
				if math.abs(err) > 2.2 and turnSide == 0 then turnSide = err >= 0 and 1 or -1 end
				if math.abs(err) < 1.2 then turnSide = 0 end
				if turnSide ~= 0 then err = turnSide * math.abs(err) end
				local steering = Sail.held[Enum.KeyCode.D] or Sail.held[Enum.KeyCode.A]
				local dead = steering and 0.08 or 0.17
				Sail.key(Enum.KeyCode.D, err > dead)
				Sail.key(Enum.KeyCode.A, err < -dead)
			end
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
					if not Sail.noReverse then Sail.key(Enum.KeyCode.S, true) end
					Sail.hold(Sail.noReverse and 0.3 or 2.5)
					Sail.key(err > 0 and Enum.KeyCode.A or Enum.KeyCode.D, true)
					Sail.hold(1.5)
					Sail.release()
					path, lastPlan = nil, 0
				end
				markPos, markT = pos, os.clock()
			end
			task.wait(Sail.noReverse and 0.04 or 0.1)
		end
		Sail.release()
		return false, "หมดเวลา"
	end

	local PUMPS = {

		{ hose = Vector3.new(30, 6.3, -33), post = Vector3.new(40.65, 0, -25), water = Vector3.new(45, 0, -25), pier = Vector3.new(37, 6, -25) },
		{ hose = Vector3.new(448, 6.3, -28), post = Vector3.new(458.65, 0, -20), water = Vector3.new(463, 0, -20), pier = Vector3.new(455, 6, -20) },
	}

	local returning = false

	local function active() return Hub.Running and Hub.Toggles.AutoIsland and not BeingArrested() end

	-- ไม่ปิดสวิตช์เองอีกต่อไป: แจ้งสถานะ พักสั้นๆ แล้วเริ่มรอบใหม่ (ผู้ใช้เป็นคนปิดเอง)
	local function stop(msg)
		Sail.release()
		StopWalk()
		setStatus(msg .. " (กำลังลองใหม่)")
		warn("[KrakenHub] " .. msg)
		-- ไม่หยุดรอผู้ใช้ พักสั้นๆ แล้วให้วงหลักเริ่มรอบใหม่เอง
		local t0 = os.clock()
		while os.clock() - t0 < 1.5 and active() do task.wait(0.25) end
	end

	-- เข้าเทียบท่าล้มเหลว: แจ้งสถานะ พักสั้นๆ แล้วเริ่มรอบใหม่ ไม่ปิดออโต้เอง (ผู้ใช้เป็นคนปิดเอง)
	local function dockFailed(msg)
		return stop(msg)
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
		local t0, i, lastBoost = os.clock(), 0, 0
		while os.clock() - t0 < seconds and Hub.Running and not reached(hrp) do
			i += 1
			if jump and (i == 3 or hrp.Position.Y < 3) then jumpUntil = os.clock() + 0.2 end
			-- เป้าหมายสูงกว่าตัวมาก (ขอบเรือ V2 สูง) และอยู่ใกล้แล้ว: กระโดดให้สูงพอข้ามขอบ ไม่ให้ขาเกี่ยวติดขอบเรือ
			if jump and os.clock() - lastBoost > 0.8 then
				local dy = goal.Y - hrp.Position.Y
				local hd = flat(goal - hrp.Position)
				if dy > 2.5 and hd.Magnitude < 14 and hum.FloorMaterial ~= Enum.Material.Air then
					lastBoost = os.clock()
					local up = math.sqrt(2 * Workspace.Gravity * math.min(dy + 2.5, 12))
					local fwd = hd.Magnitude > 0.5 and hd.Unit * 12 or Vector3.zero
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
					hrp.AssemblyLinearVelocity = Vector3.new(fwd.X, up, fwd.Z)
				end
			end
			task.wait(0.2)
		end
		StopWalk()
		return reached(hrp)
	end

	-- ===== สะพานล่องหน: แผ่นกันตกน้ำตอนข้ามเรือ<->ท่า =====
	-- สร้างในเครื่องเราเท่านั้น (ตัวละครเราคุมฟิสิกส์เอง) เซิร์ฟเวอร์และคนอื่นไม่เห็น ลบทิ้งทันทีเมื่อข้ามเสร็จ
	local bridgePart
	local function clearBridge()
		if bridgePart then pcall(function() bridgePart:Destroy() end) bridgePart = nil end
	end
	Hub.ClearBridge = clearBridge

	local EXIT_BRIDGE_W = 64 -- ความกว้างบล็อกล่องหนตอนลุกจากเรือ (เดิม 32)
	local BOARD_BRIDGE_W = 16 -- ความกว้างบล็อกล่องหนตอนขึ้นเรือ (เดิม 5)

	-- ===== ตรวจว่าอยู่ใต้แพ/ท่า (มีของแข็งอยู่เหนือหัว) =====
	local safetyFloor
	local function castParams()
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local ex = {}
		if LocalPlayer.Character then ex[#ex + 1] = LocalPlayer.Character end
		if bridgePart then ex[#ex + 1] = bridgePart end
		if safetyFloor then ex[#ex + 1] = safetyFloor end
		rp.FilterDescendantsInstances = ex
		rp.RespectCanCollide = true
		rp.IgnoreWater = true
		return rp
	end
	local function isCovered(pos, h, rp)
		return Workspace:Raycast(pos + Vector3.new(0, 0.5, 0), Vector3.new(0, h or 30, 0), rp or castParams()) ~= nil
	end

	local function spanBridge(goal, width)
		clearBridge()
		local _, hum, hrp = Char()
		if not (hum and hrp) then return end
		-- อยู่ใต้แพ/ท่าและไม่ได้อยู่บนเรือ: ห้ามวางบล็อก (เดิมบล็อกไปเบียดกับพื้นแพจนตัวติดตาย) ให้ rescue() จัดการแทน
		if not onBoat() and isCovered(hrp.Position, 30) then return end
		local hip = hum.HipHeight + hrp.Size.Y / 2
		local a = hrp.Position
		local dir = flat(goal - a)
		local len = dir.Magnitude
		if len < 3 or len > 40 then return end
		dir = dir.Unit
		local startY = a.Y - hip
		local endY = math.clamp(goal.Y - hip, startY - 4, startY + 12) -- เรือรุ่น V2 สูงกว่าเดิม ยกปลายแผ่นได้ถึง 12
		local wide = width ~= nil
		local p0 = Vector3.new(a.X, startY, a.Z) + dir * (wide and 0 or 2.5) -- ตอนลุก: เริ่มที่ตัวเลย คลุมช่องว่างใต้ตัว
		local p1 = Vector3.new(goal.X, endY, goal.Z) + dir * (wide and 8 or 4) -- ขึ้นเรือ: ยื่นเข้าไปบนดาดฟ้าเพิ่ม กันขาเกี่ยวขอบ
		if (p1 - p0).Magnitude < 1 then return end
		local part = Instance.new("Part")
		part.Name = "NSH_Bridge"
		part.Anchored = true
		part.CanCollide = true
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		local thick = wide and 5 or 2 -- หนาขึ้น ไม่ทะลุแผ่นแล้วตกน้ำ
		part.Size = Vector3.new(width or BOARD_BRIDGE_W, thick, (p1 - p0).Magnitude)
		part.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.new(0, -thick / 2, 0)
		part.Parent = Workspace
		bridgePart = part
		task.delay(6, function() if bridgePart == part then clearBridge() end end) -- กันค้าง
		task.spawn(function() -- เรือเริ่มวิ่งอีกครั้ง (เช่นกำลังจอดใหม่) ให้เก็บแผ่นทันที
			while bridgePart == part do
				local m = Sail.boat()
				if m and typeof(m:GetAttribute("MoorBerth")) ~= "Vector3" and (tonumber(m:GetAttribute("Speed")) or 0) > 3 then
					clearBridge()
					break
				end
				task.wait(0.1)
			end
		end)
	end

	-- เรือจอดเสร็จแล้วหรือยัง: ผูกท่าแล้ว หรือหยุดนิ่งแล้ว (ปั๊มน้ำมันไม่ต้องผูกเรือ)
	local function boatSettled()
		local m = Sail.boat()
		if not m then return true end
		if typeof(m:GetAttribute("MoorBerth")) == "Vector3" then return true end
		return (tonumber(m:GetAttribute("Speed")) or 0) < 1
	end

	-- สร้างสะพานเฉพาะตอนเรือจอดสำเร็จแล้ว (ไม่สร้างตอนเรือยังเข้าเทียบ จะได้ไม่ชนแผ่น)
	-- ถ้ารอ 2.5 วิแล้วเรือยังไม่นิ่ง ข้ามสะพานไปเดินเลย
	local function Hop(goal, reached, fast, width)
		if fast then
			-- โหมดเร็ว: ไม่รอเรือนิ่ง/ผูกเชือก วางสะพานแล้วกระโดดข้ามเลย
			pcall(spanBridge, goal, width)
		else
			local t0 = os.clock()
			while not boatSettled() and os.clock() - t0 < 2.5 and Hub.Running do task.wait(0.1) end
			if boatSettled() then
				task.wait(0.15) -- ให้เรือนิ่งสนิทก่อนวางแผ่น
				if boatSettled() then pcall(spanBridge, goal, width) end
			end
		end
		local ok, res = pcall(MoveTowards, goal, reached, true, 3.5)
		clearBridge()
		return ok and res or false
	end

	-- ===== ความปลอดภัยบริเวณท่า: ตกช่องว่างระหว่างเรือกับท่า =====
	local DECK_Y = 4.5 -- ความสูง HRP ต่ำกว่านี้ (ไม่ได้อยู่บนเรือ) ถือว่าอยู่ในน้ำ
	local function inWater()
		local _, hum, hrp = Char()
		if not hum then return false end
		if hum:GetState() == Enum.HumanoidStateType.Swimming then return true end
		if onBoat() then return false end
		for _, p in ipairs(PUMPS) do
			if flat(hrp.Position - p.post).Magnitude < 40 then return hrp.Position.Y < DECK_Y end
		end
		return false
	end

	-- ===== พื้นกันจมน้ำ: แผ่นล่องหนใหญ่ๆ ระดับผิวน้ำ ยืนได้ ไม่จม ไม่ว่ายใต้แพ =====
	local WATER_Y = 0
	local function clearFloor()
		if safetyFloor then pcall(function() safetyFloor:Destroy() end) safetyFloor = nil end
	end
	Hub.ClearFloor = clearFloor

	local function raiseFloor(center, boatModel)
		clearFloor()
		local part = Instance.new("Part")
		part.Name = "NSH_SafetyFloor"
		part.Anchored = true
		part.CanCollide = true
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(160, 4, 160)
		part.CFrame = CFrame.new(center.X, WATER_Y + 0.25 - 2, center.Z) -- ผิวบนสูงกว่าน้ำนิดเดียว
		part.Parent = Workspace
		if boatModel then -- ไม่ให้แผ่นชนกับเรือของเรา
			for _, d in ipairs(boatModel:GetDescendants()) do
				if d:IsA("BasePart") then
					local c = Instance.new("NoCollisionConstraint")
					c.Part0, c.Part1, c.Parent = part, d, part
				end
			end
		end
		safetyFloor = part
		task.delay(14, function() if safetyFloor == part then clearFloor() end end) -- กันค้าง
	end

	-- หาจุดน้ำโล่ง (ไม่มีแพ/ท่าอยู่เหนือหัว) ที่ใกล้ตัวและใกล้เรือ
	local function openSpot(from, prefer)
		local rp = castParams()
		local best, bestScore
		for k = 0, 15 do
			local ang = k * math.pi / 8
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			for _, dist in ipairs({ 6, 12, 20, 30, 45 }) do
				local pt = Vector3.new(from.X, WATER_Y + 1, from.Z) + dir * dist
				if not isCovered(pt, 40, rp) then
					local score = dist + (prefer and flat(pt - prefer).Magnitude * 0.5 or 0)
					if not bestScore or score < bestScore then best, bestScore = pt, score end
					break
				end
			end
		end
		return best
	end

	-- กู้ตัวขึ้นเรือ: วางพื้นล่องหนใต้ตัวก่อน (ไม่จม) ถ้าอยู่ใต้แพให้เดินออกมาที่โล่ง แล้วค่อยปีนขึ้นเรือ
	local function rescue()
		if not inWater() then return true end
		local m, seat = Sail.boat()
		local _, _, hrp0 = Char()
		if not hrp0 then return false end
		setStatus("ตกน้ำ กำลังกู้ตัวขึ้นเรือ")
		StopWalk()
		clearBridge() -- เก็บบล็อกเก่าที่อาจเบียดตัวอยู่
		raiseFloor(hrp0.Position, m)
		local t0 = os.clock()
		local markPos, markT, strikes = hrp0.Position, os.clock(), 0
		while os.clock() - t0 < 16 and Hub.Running do
			local _, _, hrp = Char()
			if not hrp then break end
			if onBoat() or (seat and (hrp.Position - seat.Position).Magnitude < 4) then break end
			if safetyFloor and flat(hrp.Position - safetyFloor.Position).Magnitude > 55 then
				raiseFloor(hrp.Position, m) -- ว่ายห่างจากแผ่นเดิม ย้ายแผ่นตามมา
			end
			local covered = isCovered(hrp.Position, 30)
			local goal = seat and seat.Position or nil
			if covered then
				setStatus("ติดใต้แพ/ท่า กำลังเดินออกมาที่โล่ง")
				goal = openSpot(hrp.Position, goal) or goal
			end
			if not goal then break end
			MoveTowards(goal, function(r)
				return onBoat() or (seat ~= nil and (r.Position - seat.Position).Magnitude < 4)
					or (covered and flat(r.Position - goal).Magnitude < 3)
			end, true, 1.5)
			-- ตรวจว่าติด: 2.5 วิแล้วขยับไม่ถึง 1.5 หน่วย
			local _, _, h2 = Char()
			if not h2 then break end
			if os.clock() - markT > 2.5 then
				if (h2.Position - markPos).Magnitude < 1.5 then
					strikes += 1
					if strikes >= 2 then
						-- ไม่วาร์ป: วางพื้นใหม่ใต้ตัว แล้วเดินไปจุดโล่งทิศอื่น พร้อมกระโดดช่วย
						setStatus("ติด กำลังลองเดินออกทางอื่น")
						raiseFloor(h2.Position, m)
						local alt = openSpot(h2.Position + Vector3.new(math.random(-20, 20), 0, math.random(-20, 20)), seat and seat.Position or nil)
						if alt then
							MoveTowards(alt, function(r) return flat(r.Position - alt).Magnitude < 3 end, true, 2.5)
						end
						strikes = 0
					end
				else
					strikes = 0
				end
				markPos, markT = h2.Position, os.clock()
			end
		end
		local done = onBoat() or (seat ~= nil and Char() ~= nil and (select(3, Char()).Position - seat.Position).Magnitude < 6)
		if done then clearFloor() else task.delay(3, clearFloor) end
		return done or not inWater()
	end

	-- ===== บังคับอยู่บนเรือตอนตกปลา: ตกน้ำ/หลุดออกนอกเรือ = กระโดดกลับขึ้นเรือทันที =====
	local function keepOnBoat()
		local m, seat = Sail.boat()
		if not (m and seat) then return false end
		for _ = 1, 4 do
			if not (Hub.Running and Hub.Toggles.AutoIsland) then break end
			if onBoat() then break end
			setStatus("หลุดจากเรือ กำลังกระโดดกลับขึ้นเรือ")
			if inWater() then rescue() end
			if onBoat() then break end
			local _, _, hrp = Char()
			if not hrp then break end
			raiseFloor(hrp.Position, m) -- พื้นล่องหนระดับน้ำ กันจมระหว่างเดินกลับ
			MoveTowards(seat.Position + Vector3.new(0, 2, 0), function() return onBoat() end, true, 5)
			task.wait(0.2)
		end
		clearFloor()
		return onBoat()
	end

	-- ตัวเฝ้า: ระหว่างตกปลาที่เกาะ ถ้าไม่ได้อยู่บนเรือ ให้ตั้งธงเพื่อยกเลิกการรอปลาทันที (FishOnce อ่านธงนี้)
	task.spawn(function()
		while Hub.Running do
			local off = false
			if Hub.Toggles.AutoIsland then
				local ok, r = pcall(function()
					local zone = LocalPlayer:GetAttribute("SeaZone")
					if zone ~= resolveSea(Hub.Settings.Island) then return false end
					return Sail.boat() ~= nil and not seated() and not onBoat()
				end)
				off = ok and r == true
			end
			Hub.OffBoat = off
			task.wait(0.2)
		end
		Hub.OffBoat = false
	end)

	-- กระโดดขึ้นท่าเมื่อเรืออยู่ใกล้พอเท่านั้น ถ้าพลาดให้ช่วยตัวเองแล้วลองใหม่ (สูงสุด 3 ครั้ง)
	local function hopToPier(pump)
		for _ = 1, 3 do
			if not Hub.Running then return false end
			if inWater() and not rescue() then return false end
			if not onBoat() then return true end
			local _, seat = Sail.boat()
			if seat and flat(seat.Position - pump.post).Magnitude > (Hub.Settings.FastPier ~= false and 30 or 16) then return false end
			local ok = Hop(pump.pier, function(r)
				return not onBoat() and r.Position.Y > DECK_Y and flat(r.Position - pump.pier).Magnitude < 5
			end, Hub.Settings.FastPier ~= false, EXIT_BRIDGE_W)
			if ok then return true end
		end
		return false
	end

	local function firePrompt(prompt, verify, label, settle)
		return Hub.PressPrompt(prompt, verify, label, settle)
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
			setStatus("กำลังเดินไปขึ้นเรือ")
			PathTo(land, active)
			if not active() then return false end
			_, hum, hrp = Char()
			if not hrp then return false end
			if not near(hrp) then Hop(seat.Position, near) end
		end
		local prompt = seat:FindFirstChild("VehicleMountPrompt")
		if not (prompt and near(hrp)) then setStatus("ยังไม่สามารถขึ้นเรือได้ กำลังลองใหม่") task.wait(1.5) return false end
		firePrompt(prompt)
		task.wait(1.8)
		return seated()
	end

	local function standUp()
		local _, hum = Char()
		if not hum then return end
		Sail.release()
		Sail.speed = 0
		task.wait(1.5)
		hum.Sit = false
		hum.Jump = true
		task.wait(1.8)
	end

	-- ลงจากเรือเร็ว: ไม่รอ 3 วินาทีเหมือน standUp
	function Island.exitBoat()
		if Hub.Settings.FastPier == false then return standUp() end
		local _, hum = Char()
		if not hum then return end
		Sail.release()
		Sail.speed = 0
		local t0 = os.clock()
		while seated() and os.clock() - t0 < 1.5 and Hub.Running do
			hum.Sit = false
			hum.Jump = true
			task.wait(0.05)
		end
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

	local function moored()
		local m = Sail.boat()
		return m ~= nil and typeof(m:GetAttribute("MoorBerth")) == "Vector3"
	end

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

	-- หาด้านที่ท่าติดน้ำจริงจากการสำรวจรอบหลักผูกเรือ (ไม่ใช้ทิศที่ตั้งตายตัว)
	-- แล้วใช้ทิศนั้นให้เรือเข้าจอดขนานขอบท่า ผลที่มั่นใจจะถูกจำไว้ ถ้าไม่มั่นใจใช้ทิศเดิม (+X)
	local pumpFrames = {}
	local function pumpFrame(pump)
		if pumpFrames[pump] then return pumpFrames[pump] end
		pcall(function() LocalPlayer:RequestStreamAroundAsync(pump.post, 5) end)
		local params = overlapParams()
		local sx, sz = 0, 0
		for a = 0, 15 do
			local rad = a / 16 * math.pi * 2
			local dir = Vector3.new(math.cos(rad), 0, math.sin(rad))
			local free = 0
			for r = 4, 24, 4 do
				local q = pump.post + dir * r
				if Sail.blocked(q.X, q.Z, params, 0) then break end
				free = r
			end
			sx += dir.X * free
			sz += dir.Z * free
		end
		local mag = math.sqrt(sx * sx + sz * sz)
		if mag < 40 then return Vector3.new(1, 0, 0) end
		local ax, az = math.abs(sx), math.abs(sz)
		local out
		if ax >= az * 1.4 then out = Vector3.new(math.sign(sx), 0, 0)
		elseif az >= ax * 1.4 then out = Vector3.new(0, 0, math.sign(sz))
		else out = Vector3.new(sx / mag, 0, sz / mag) end
		pumpFrames[pump] = out
		warn(string.format("[KrakenHub] ท่าปั๊ม: ทิศออกน้ำ (%.2f, %.2f)", out.X, out.Z))
		return out
	end

	-- inset: ระยะที่จุดตั้งลำยื่นเข้าหาท่า ยิ่งน้อยยิ่งเข้าแนวขนานขอบท่า
	local function staging(post, out, inset, lateral)
		local berth = post + out * 4.5
		local along = Vector3.new(-out.Z, 0, out.X)
		local _, seat = Sail.boat()
		local pos = seat and flat(seat.Position) or berth
		local params = overlapParams()
		local best, bestScore
		for _, sign in ipairs({ 1, -1 }) do
			local p = berth + along * (sign * (lateral or 34)) + out * (inset or 8)
			local score = (p - pos).Magnitude

			for _, t in ipairs({ 0, 0.25, 0.5, 0.75 }) do
				local q = p:Lerp(berth + out * 1.5, t)
				if Sail.blocked(q.X, q.Z, params, -6) then score += 10000 end
			end
			if not bestScore or score < bestScore then best, bestScore = p, score end
		end
		return best, berth
	end

	-- เกมผูกเรืออัตโนมัติเมื่อเรือ "แล่นเข้ามา" ใกล้จุดจอดประมาณ 5 studs ด้วยความเร็ว (attr Speed) ราว 18-19
	-- (ข้อมูลจากการดั้ม: จอดสำเร็จที่ 17.8-19.3 เสมอ / เร็วเกิน ~21 ไม่ผูก / ช้าหรือหยุดนิ่งใกล้ท่าไม่ผูกเลย)
	-- ดังนั้นห้ามชะลอหรือเบรกก่อนถึง: เล็งตรงแนวท่า รักษาความเร็วในช่วงนี้ แล้วปล่อยให้เกมดึงเรือเข้าเอง
	-- ตำแหน่งกลางลำเรือ (pivot) ใช้วัดว่าชิดท่าแค่ไหน ที่นั่งคนขับไม่ใช่กลางลำ ค่าเยื้องเลยคลาดตลอด
	local function hullPos(m, seat)
		local ok, p = pcall(function() return m:GetPivot().Position end)
		return flat(ok and p or seat.Position)
	end

	-- ===== เลี้ยวตอนเข้าจอด: แตะพวงมาลัยสั้นๆ ทีละนิด ไม่กดค้าง ไม่ใช้ตัวเล็งต่อเนื่อง =====
	-- เรือยาว ~44 หน่วย หมุนแค่ 3.5 องศา ปลายหัว/ท้ายก็เหวี่ยง ~1.3 หน่วย ส่วนช่องว่างข้างท่าเหลือแค่ ~1.7
	-- จึงเลี้ยวทีละนิด: แตะ 0.04-0.11 วินาที (ตามมุมที่คลาด) -> ปล่อย -> รอให้เรือตอบสนอง 0.35 วินาที -> ค่อยวัดใหม่
	-- ไม่แตะซ้ำถ้าเรือกำลังหมุนเข้าหาแนวอยู่แล้ว / ถ้าเพิ่งข้ามแนวไปให้รอนิ่งก่อน ไม่หักสวนกลับ
	local Tap = { holdUntil = 0, restUntil = 0, dir = 0, prevLook = nil, prevT = 0, rate = 0, lastErr = 0, prevErr = nil, locked = false }
	-- ล็อกตรง: หัวเรือขนานท่าแล้ว (คลาด <0.05 เรเดียน และไม่หมุน) = ล็อกพวงมาลัยที่ 0 ทุกเฟรม ไม่ให้เกม/ปุ่มค้าง/ตัวช่วยอื่นหักเรือเอง
	-- ปลดล็อกเมื่อคลาดเกิน 0.12 เรเดียนเท่านั้น (ค่อยแตะแก้ทีละนิดแล้วล็อกใหม่) / ล็อกมีอายุ 0.4 วินาที ต่ออายุทุกรอบ ถ้าลูปหยุดจะหลุดเอง
	Sail.lockUntil = 0
	do
		local bindName = "KrakenLock_" .. HttpService:GenerateGUID(false):sub(1, 8)
		local function holdZero()
			if not (Hub.Running and os.clock() < (Sail.lockUntil or 0)) then return end
			local _, seat = Sail.boat()
			local _, hum = Char()
			if seat and hum and hum.SeatPart == seat then seat.SteerFloat = Sail.steerVal or 0 end
		end
		RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value, holdZero)
		local c1 = RunService.Stepped:Connect(holdZero)
		local c2 = RunService.Heartbeat:Connect(holdZero)
		AddConn({ Disconnect = function() pcall(RunService.UnbindFromRenderStep, RunService, bindName) pcall(c1.Disconnect, c1) pcall(c2.Disconnect, c2) end })
	end
	function Tap.reset()
		Tap.locked = false
		Sail.lockUntil = 0
		Sail.steerVal = nil
		Tap.holdUntil, Tap.restUntil, Tap.dir, Tap.prevLook, Tap.rate, Tap.lastErr, Tap.prevErr = 0, 0, 0, nil, 0, 0, nil
		Sail.key(Enum.KeyCode.A, false)
		Sail.key(Enum.KeyCode.D, false)
	end
	function Tap.step(seat, want, allow)
		local now = os.clock()
		local look = flat(seat.CFrame.LookVector).Unit
		local err = math.atan2(Vector3.new(-look.Z, 0, look.X):Dot(want), look:Dot(want))
		if Tap.prevLook and now > Tap.prevT and now - Tap.prevT < 0.5 then
			local yr = math.atan2(Vector3.new(-Tap.prevLook.Z, 0, Tap.prevLook.X):Dot(look), Tap.prevLook:Dot(look)) / (now - Tap.prevT)
			Tap.rate = Tap.rate * 0.6 + yr * 0.4
		else
			Tap.rate = 0
		end
		Tap.prevLook, Tap.prevT, Tap.lastErr = look, now, err
		-- กำลังแตะอยู่: จนครบเวลาแล้วปล่อย
		if Tap.dir ~= 0 then
			if now < Tap.holdUntil then return err end
			Sail.key(Enum.KeyCode.A, false)
			Sail.key(Enum.KeyCode.D, false)
			Tap.dir = 0
			Tap.restUntil = now + 0.35
			return err
		end
		local crossed = Tap.prevErr and Tap.prevErr * err < 0
		Tap.prevErr = err
		local a = math.abs(err)
		-- ล็อกตรง
		if Tap.locked and a > 0.12 and allow then Tap.locked = false end
		if not Tap.locked and (not allow or (a < 0.05 and math.abs(Tap.rate) < 0.1)) then
			Tap.locked = true
			Sail.key(Enum.KeyCode.A, false)
			Sail.key(Enum.KeyCode.D, false)
		end
		if Tap.locked then Sail.lockUntil = now + 0.4 return err end
		if now < Tap.restUntil then return err end
		-- เพิ่งข้ามแนว (เลี้ยวเกินนิดหน่อย): รอให้นิ่ง ไม่หักสวน
		if crossed and a < 0.12 then Tap.restUntil = now + 0.5 return err end
		-- กำลังหมุนเข้าหาแนวเร็วพอแล้ว (จะถึงใน ~0.6 วินาที): ไม่ต้องแตะเพิ่ม
		if Tap.rate * err > 0 and math.abs(Tap.rate) * 0.6 >= a then return err end
		Tap.dir = err > 0 and 1 or -1
		Tap.holdUntil = now + math.clamp(a * 0.22, 0.04, 0.11)
		Sail.key(Enum.KeyCode.D, Tap.dir > 0)
		Sail.key(Enum.KeyCode.A, Tap.dir < 0)
		return err
	end

	local DOCK_SPEED_LO, DOCK_SPEED_HI = 17.2, 19.8
	-- จอดไม่ติดเกิน 10 วินาที (นับตั้งแต่เริ่มพุ่งเข้าท่าครั้งแรก) = เลิกลอง ขึ้นท่าด้วยการกระโดดเลย
	local DOCK_GIVEUP = 10
	local function dockTimeUp() return Hub.DockT0 ~= nil and os.clock() - Hub.DockT0 > DOCK_GIVEUP end
	local function finalApproachCore(stage, berth, post, nearDist)
		local arrived = false
		local dir = flat(berth - stage).Unit
		local perp = Vector3.new(-dir.Z, 0, dir.X)
		local started = os.clock()
		local prevLook, prevLookT, yawRate = nil, 0, 0
		local turnAcc = 0
		local markPos, markT = nil, os.clock()
		local lastPos = nil
		local committed, firstLoop = false, true
		local spdPrev, spdPrevT, dSpd = nil, 0, 0
		-- มือถือ: หัวเรือคุมด้วยตัวเล็งต่อเนื่อง (เหมือนตอนขับไปจุดตั้งลำ) แทนการกดปุ่มเป็นจังหวะที่ช้ากว่าบนคอม
		Hub.DockT0 = Hub.DockT0 or os.clock()
		Tap.reset()
		Hub.Docking = true
		pcall(TurnBoost.sync)
		Sail.aimUntil, Sail.forceAim = 0, false
		Sail.key(Enum.KeyCode.A, false)
		Sail.key(Enum.KeyCode.D, false)
		while os.clock() - started < 14 and active() do
			local bm, seat = Sail.boat()
			if not (seat and seated()) then break end
			if moored() then arrived = true break end
			if dockTimeUp() then setStatus("จอดไม่ติดเกิน 10 วินาที ขึ้นท่าเลย") break end
			Sail.lockUntil = os.clock() + 0.4 -- ล็อกพวงมาลัยตรงตลอดช่วงพุ่งเข้าท่า
			local pos = flat(seat.Position)
			local now = os.clock()
			local along = (pos - berth):Dot(dir)
			local cross = (hullPos(bm, seat) - berth):Dot(perp)
			local dist = flat(pos - berth).Magnitude
			local spd = Sail.speedNow()
			-- ความเร็วที่ "จะเป็น" ในอีก 0.4 วินาที: ดัมพบเรือเร่งต่อถึง 28 ทั้งที่ควรตัดคันเร่งที่ ~17-19 (เกินแล้วเกมไม่ผูกเรือ ต้องเบรกหนัก)
			if spdPrev and now > spdPrevT then dSpd = dSpd * 0.6 + ((spd - spdPrev) / (now - spdPrevT)) * 0.4 end
			spdPrev, spdPrevT = spd, now
			local proj = spd + math.clamp(dSpd, -30, 30) * 0.4
			-- แล่นเลยจุดจอดไปแล้วเกมยังไม่ผูก: หยุดแล้วให้ dockAt ตั้งลำใหม่
			if along > 4 then break end

			-- ติดจริงๆ (ไม่ขยับเลยใน 3 วินาที): ถอยสั้นๆ แล้วลองใหม่
			if not markPos then markPos, markT = pos, now end
			if now - markT > 3 then
				if (pos - markPos).Magnitude < 2 then
					Sail.release()
					Sail.key(Enum.KeyCode.S, true)
					Sail.hold(1.4)
					break
				end
				markPos, markT = pos, now
			end

			local look = flat(seat.CFrame.LookVector).Unit
			-- อัตราการหมุนของหัวเรือ ใช้คาดการณ์ล่วงหน้า (เรือเลี้ยวมีหน่วง)
			if prevLook and now > prevLookT then
				local yr = math.atan2(Vector3.new(-prevLook.Z, 0, prevLook.X):Dot(look), prevLook:Dot(look)) / (now - prevLookT)
				yawRate = yawRate * 0.6 + yr * 0.4
			end
			prevLook, prevLookT = look, now
			-- ทิศที่ต้องการ = ขนานท่า เอียงเข้าหาเส้นกลางตามระยะที่เยื้อง แล้วกลับมาขนานเต็มก่อนถึงจุดจอด
			-- เล็งขนานท่าตรงๆ เลย: เยื้องเกิน 2 หน่วยและยังไกลกว่า 14 หน่วยถึงเอียงเข้าแนวนิดเดียว (<=0.12) ใกล้ท่าห้ามหัก
			local lat = 0
			if along < -14 and math.abs(cross) > 2 then lat = math.clamp(-cross / math.max(20, -along), -0.12, 0.12) end
			local want = (dir + perp * lat).Unit
			local err = math.atan2(Vector3.new(-look.Z, 0, look.X):Dot(want), look:Dot(want))
			local errP = err - yawRate * 0.3

			-- มือถือ: ไม่พุ่งเข้าท่าถ้าหัวเรือยังไม่ขนานท่า ออกไปตั้งลำใหม่ก่อน (กันหัวชนแพ)
			if IS_TOUCH then
				local hd = math.atan2(Vector3.new(-look.Z, 0, look.X):Dot(dir), look:Dot(dir))
				if firstLoop and math.abs(hd) > 0.9 then
					setStatus("หัวเรือยังไม่ขนานท่า ถอยไปตั้งลำใหม่")
					break
				end
				if not committed and along > -8 then
					if math.abs(hd) > 0.7 or math.abs(cross) > 7 then
						setStatus("หัวเรือยังไม่ตรงแนวท่า ถอยไปตั้งลำใหม่")
						break
					end
					committed = true
				end
				firstLoop = false
			end

			-- คุมความเร็ว: หัวเรือยังไม่ตรงและยังไกล = ไปช้าๆ เพื่อเลี้ยว / ตรงแล้ว หรือใกล้แล้ว = ล็อกช่วง 17-19.8
			local lo, hi = DOCK_SPEED_LO, DOCK_SPEED_HI
			-- มือถือชะลอเฉพาะตอนหัวเรือเฉียงมาก (ชะลอบ่อยเกินทำให้ความเร็วไม่ถึง 17 เกมเลยไม่ดึงเรือเข้าท่า)
			if dist > 18 and math.abs(err) > (IS_TOUCH and 0.9 or 0.5) then lo, hi = 8, 13 end
			-- มือถือ: ยังไม่ตรงแนวแต่ยังมีที่ว่าง เร่งแค่ปานกลางก่อน พอสคริปต์รู้ว่าตรงแล้วค่อยเข้าความเร็วจอดเต็ม
			if IS_TOUCH and math.abs(err) > 0.06 and along < -12 and lo > 10 then lo, hi = 10, 15 end
			Sail.key(Enum.KeyCode.W, proj < lo)
			Sail.key(Enum.KeyCode.S, proj > hi)

			-- ไม่เลี้ยวเลยตอนพุ่งเข้าท่า (พวงมาลัยล็อกที่ 0) ถ้าหัวเรือเฉียงหรือเยื้องเกินกำหนด = เลิกแล้วถอยไปตั้งลำใหม่
			if along < -4 and (math.abs(err) > 0.25 or math.abs(cross) > 3.5) then
				setStatus("หัวเรือเฉียง/เยื้อง ถอยไปตั้งลำใหม่")
				break
			end
			Sail.sync()
			task.wait(0.05)
		end
		-- ปั๊มไม่จำเป็นต้องผูกเรือ: ถ้าหยุดอยู่ใกล้ท่าพอแล้วถือว่าถึง
		if not arrived and nearDist and post then
			local _, s2 = Sail.boat()
			if s2 and flat(s2.Position - post).Magnitude <= nearDist + 2 then arrived = true end
		end
		Sail.release()
		Tap.reset()
		Hub.Docking = false
		pcall(TurnBoost.sync)

		local m = Sail.boat()
		if m and not moored() then
			local t0 = os.clock()
			while os.clock() - t0 < (dockTimeUp() and 0.8 or 2.5) and (tonumber(m:GetAttribute("Speed")) or 0) > 2.5 and seated() do
				Sail.key(Enum.KeyCode.S, true)
				task.wait(0.1)
				Sail.sync()
			end
			Sail.release()
		end
		if arrived then Sail.speed = 0 return true end
		local t0 = os.clock()
		while not moored() and os.clock() - t0 < (dockTimeUp() and 0.6 or 5) and active() do task.wait(0.2) end
		Sail.speed = 0
		return moored()
	end

	local function finalApproach(...)
		local r = table.pack(pcall(finalApproachCore, ...))
		Sail.forceAim, Sail.aimTau, Sail.aimUntil, Sail.aimMax, Sail.aimSlew = false, nil, 0, nil, nil
		Tap.reset()
		Hub.Docking = false
		pcall(TurnBoost.sync)
		if not r[1] then error(r[2], 0) end
		return table.unpack(r, 2, r.n)
	end

	-- พลาดแล้วต้อง "ตั้งหลักใหม่จริงๆ": ถอยออกจากท่าให้พ้นก่อน (เดิมถอยสั้นๆ แล้วลองใหม่จากที่เดิม
	-- เรือยังอยู่ในรัศมีจุดตั้งลำจึงไม่ไปตั้งหลัก หัวเรือชนแพซ้ำวนไปเรื่อยๆ)
	local function retreat(berth)
		Sail.release()
		setStatus("กำลังถอยออกจากท่าเพื่อตั้งลำใหม่")
		local t0 = os.clock()
		while os.clock() - t0 < 4.5 and active() do
			local _, seat = Sail.boat()
			if not (seat and seated()) then break end
			if flat(seat.Position - berth).Magnitude >= 38 then break end
			Sail.key(Enum.KeyCode.D, false)
			Sail.key(Enum.KeyCode.A, false)
			Sail.key(Enum.KeyCode.W, false)
			Sail.key(Enum.KeyCode.S, true)
			Sail.sync()
			task.wait(0.1)
		end
		Sail.release()
		local t1 = os.clock()
		while Sail.speedNow() > 2 and os.clock() - t1 < 2.5 and active() do
			Sail.key(Enum.KeyCode.W, true)
			task.wait(0.1)
			Sail.key(Enum.KeyCode.W, false)
		end
		Sail.release()
	end

	-- ===== จอดไม่ได้ = กระโดดขึ้นท่าเลย (อัตโนมัติ ไม่มีปุ่มเปิดปิด) =====
	-- เรืออยู่ห่างหลักผูกไม่เกิน 30 หน่วยแต่เข้าเทียบไม่สำเร็จ: หยุดเรือ ลุกจากที่นั่ง สร้างพื้นล่องหนในเครื่องเรา (ใช้ตัวเดิมของสะพานข้ามเรือ->ท่า)
	-- แล้วเดินกระโดดข้ามขึ้นท่า ลบพื้นทันทีเมื่อเสร็จ ตกน้ำก็ว่ายกลับมาลองใหม่ได้สูงสุด 3 ครั้ง
	local function pierGoal(post, out)
		for _, p in ipairs(PUMPS) do
			if flat(p.post - post).Magnitude < 1 then return p.pier end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { LocalPlayer.Character }
		local m = Sail.boat()
		if m then skip[#skip + 1] = m end
		if bridgePart then skip[#skip + 1] = bridgePart end
		params.FilterDescendantsInstances = skip
		local base = post - out * 3.5
		local hit = Workspace:Raycast(Vector3.new(base.X, 80, base.Z), Vector3.new(0, -160, 0), params)
		if hit and hit.Position.Y > 1 then return hit.Position + Vector3.new(0, 3, 0) end
		local _, st = Sail.boat()
		if st then return Vector3.new(base.X, st.Position.Y + 2, base.Z) end
		return nil
	end

	local function jumpAshore(post, out)
		local _, seat = Sail.boat()
		if not (seat and seated()) or flat(seat.Position - post).Magnitude > (dockTimeUp() and 50 or 30) then return false end
		local goal = pierGoal(post, out)
		if not goal then return false end
		setStatus("จอดไม่ได้ กำลังกระโดดขึ้นท่า")
		Sail.release()
		Tap.reset()
		Hub.Docking = false
		pcall(TurnBoost.sync)
		local t0 = os.clock()
		while Sail.speedNow() > 5 and os.clock() - t0 < 1.2 and active() and seated() do
			Sail.key(Enum.KeyCode.S, true)
			task.wait(0.1)
			Sail.sync()
		end
		Sail.release()
		if seated() then standUp() end
		local function reached(r)
			return not onBoat() and r.Position.Y > DECK_Y and flat(r.Position - goal).Magnitude < 5
		end
		for _ = 1, 3 do
			if not active() then return false end
			if inWater() and not rescue() then return false end
			Hub.DockT0 = nil
			pcall(spanBridge, goal, EXIT_BRIDGE_W)
			local ok, res = pcall(MoveTowards, goal, reached, true, 4)
			clearBridge()
			if ok and res then return true end
		end
		return false
	end

	-- ===== วิ่งเข้าแนว (มือถือ): ไม่หยุดนิ่งที่จุดนำ ไม่แตะพวงมาลัย ไม่หมุนอยู่กับที่ =====
	-- เลี้ยวนุ่มๆ ขณะเรือวิ่งอยู่และยังห่างท่ามาก (>24 หน่วย) ให้ขนานท่าและอยู่บนเส้นเข้าจอด
	-- แล้วค่อยล็อกตรงพุ่งเข้าท่า ไม่เลี้ยวอีก ถ้าไม่ได้แนวถือว่าพลาด ให้ถอยไปเริ่มใหม่
	local function runIn(berth, dirL, perpL)
		-- ไม่มีการเลี้ยวของโหมดเข้าจอดเลย: ใช้ตัวขับไกลเดิมไปจุด 30 หน่วยหน้าท่า (บนเส้นเข้าจอด) ห่างท่ามาก ไม่มีแพให้ชน
		-- จุดนำและจุดนี้อยู่บนเส้นเดียวกัน หัวเรือจึงชี้ตามแนวท่าเอง จากนั้นล็อกพวงมาลัย 0 เดินหน้าอย่างเดียว
		Tap.reset()
		Sail.key(Enum.KeyCode.A, false)
		Sail.key(Enum.KeyCode.D, false)
		local p2 = berth - dirL * 30
		-- ขับไกลต้องใช้ตัวคูณเลี้ยวปกติของโหมดนี้ (ห้ามปิดตอนนี้ ไม่งั้นเรือเลี้ยวช้าแล้ววนรอบจุด) ปิดเฉพาะหลังผ่านจุดนี้แล้ว
		-- จบเมื่อเรือผ่านเส้น 30 หน่วยหน้าท่า ไม่ต้องเข้ารัศมีจุดเป๊ะ (กันวนรอบจุด)
		local function gate()
			local bm2, st2 = Sail.boat()
			return st2 ~= nil and (hullPos(bm2, st2) - berth):Dot(dirL) >= -30
		end
		local ok = Sail.to(p2, 8, active, gate, true)
		Hub.Docking = true
		pcall(TurnBoost.sync)
		local good = false
		local bm, seat = Sail.boat()
		if ok and seat and seated() then
			local look = flat(seat.CFrame.LookVector).Unit
			local hd = math.atan2(Vector3.new(-look.Z, 0, look.X):Dot(dirL), look:Dot(dirL))
			local cross = (hullPos(bm, seat) - berth):Dot(perpL)
			good = math.abs(hd) < 0.2 and math.abs(cross) < 3.5
		end
		Sail.steerVal = 0
		Sail.lockUntil = os.clock() + 0.4
		if not good then Sail.release() Tap.reset() Hub.Docking = false pcall(TurnBoost.sync) end
		return good
	end

	-- nearOk: ถ้าเรือเข้ามาใกล้จุดจอดไม่เกินระยะนี้ ถือว่าสำเร็จแม้เกมยังไม่ล็อกเรือ (ปั๊มน้ำมันไม่จำเป็นต้องผูกเรือ)
	local function dockAtCore(route, post, out, fixedStage, nearOk)
		local function closeEnough()
			local _, s2 = Sail.boat()
			return nearOk ~= nil and s2 ~= nil and flat(s2.Position - post).Magnitude <= nearOk
		end
		local budgetStart = os.clock()
		local budget = nearOk and 50 or 90
		for attempt = 1, 3 do
			-- อยู่ที่ท่าอยู่แล้ว ไม่ต้องขับออกไปตั้งลำใหม่
			if closeEnough() then return true end
			if os.clock() - budgetStart > budget then break end
			local stage, berth = staging(post, out, 0, attempt == 1 and 22 or 18) -- ตั้งลำใกล้ท่า (เดิม 36/28) เรือจะได้ไม่แล่นเลยไปไกลแล้ววนกลับ
			stage = fixedStage or stage
			local lead
			if IS_TOUCH and not fixedStage then
				local d = flat(berth - stage)
				if d.Magnitude > 1 then
					for _, bk in ipairs({ 72, 56, 38 }) do
						local back = stage - d.Unit * bk
						if not Sail.blocked(back.X, back.Z, overlapParams(), -6) then lead = back break end
					end
					-- เดิมถ้าทั้งสามจุดถูกมองว่าติดสิ่งกีดขวาง จะไม่มีจุดนำเลยและข้ามขั้นตั้งแนว ไปเข้าท่าจากจุดใกล้แพทั้งที่เรือเฉียง
					-- ตอนนี้ใช้จุด 56 หน่วยแทนเสมอ และแจ้งสถานะให้เห็น
					if not lead then
						lead = stage - d.Unit * 56
						setStatus("จุดนำถูกมองว่าติดสิ่งกีดขวาง ใช้จุดที่ 56 หน่วยแทน")
					end
				end
			end
			local ok, why
			if lead then
				ok, why = drive(attempt == 1 and route or {}, lead, 16)
				if ok then
					-- มือถือ: ตั้งแนวให้ตรงที่จุดนำก่อน (คลานช้าๆ เล็งตามแนวท่าจนสคริปต์รู้ว่าตรงและไม่เยื้อง)
					-- แล้วล็อกพวงมาลัยตรงพุ่งเข้าท่าเป็นเส้นตรงยาวจากจุดนำเลย ไม่ต้องเลี้ยวตอนใกล้แพ
					local dirL = flat(berth - lead).Unit
					local perpL = Vector3.new(-dirL.Z, 0, dirL.X)
					setStatus("กำลังวิ่งเข้าแนวท่า (ไม่หยุดนิ่ง ไม่หมุนอยู่กับที่)")
					local aligned = runIn(berth, dirL, perpL)
					if not aligned then
						setStatus("เข้าแนวท่าไม่ได้ ถอยออกไปเริ่มใหม่")
						retreat(berth)
						if not active() then return false, "หยุด" end
						continue
					end
					stage = lead -- พุ่งเข้าท่าจากจุดนำ (อยู่บนเส้นเดียวกับจุดตั้งลำ ทิศเข้าท่าเท่าเดิม)
				end
			else
				ok, why = drive(attempt == 1 and route or {}, stage, 9)
			end
			if not ok then return false, why end
			setStatus("กำลังเข้าเทียบท่า (ครั้งที่ " .. attempt .. ")" .. (IS_TOUCH and (Sail.direct and " • มือถือ: เขียนที่นั่งตรง" or " • มือถือ: ปุ่มจำลอง") or ""))
			if finalApproach(stage, berth, post, nearOk and math.min(nearOk, 10) or nil) then return true end
			if closeEnough() then return true end
			if seated() and not moored() and jumpAshore(post, out) then return true end
			Hub.DockT0 = nil -- กระโดดไม่ได้ (ไกลเกิน) ใช้วิธีเดิม ถอยไปตั้งลำใหม่ นับ 10 วิใหม่
			local _, seat = Sail.boat()

			if seat and flat(seat.Position - post).Magnitude < 13 then
				standUp()
				local t0 = os.clock()
				while not moored() and os.clock() - t0 < 6 and active() do task.wait(0.3) end
				if moored() then return true end
				if not board() then return false, "ขึ้นเรือไม่ได้" end
			end
			if seated() and not moored() then retreat(berth) end
			if not active() then return false, "หยุด" end
		end
		if closeEnough() then return true end
		-- ปั๊มไม่ต้องผูกเรือ: อยู่ใกล้ท่าพอให้ลงเดินได้ ก็ใช้งานต่อได้
		if nearOk then
			local _, s3 = Sail.boat()
			if s3 and flat(s3.Position - post).Magnitude <= nearOk + 3 then return true end
		end
		if seated() and not moored() and jumpAshore(post, out) then return true end
		return false, "เข้าเทียบไม่สำเร็จ"
	end

	local function dockAt(...)
		Hub.DockT0 = nil
		local r = table.pack(pcall(dockAtCore, ...))
		Hub.DockT0 = nil
		if not r[1] then error(r[2], 0) end
		return table.unpack(r, 2, r.n)
	end

	-- ===== ท่าขาย/ปั๊ม: ขับตรงเข้าท่า จอดชิด ไม่ตั้งลำ ไม่รอผูกเชือก =====
	-- รู้ว่า "ถึงแล้ว/ยังไม่ถึง" จากระยะที่นั่งคนขับถึงหลักท่าจริง (Hub.PierState / สถานะบนหน้าจอ)
	function Island.pierDistance(pump)
		local _, seat = Sail.boat()
		if not seat then return math.huge end
		return flat(seat.Position - pump.post).Magnitude
	end

	function Island.quickStop()
		Sail.aim, Sail.aimUntil = nil, 0 -- เลิกเล็ง/เลี้ยวทันทีที่ถึง ไม่เลี้ยวเข้าใหม่
		Sail.release()
		Sail.speed = 0
	end

	-- ถึงแล้ว = ลุกทันที ไม่วน ไม่ลองใหม่: ถือว่าถึงเมื่อเข้าใกล้หลักท่าในรัศมีรับ หรือเริ่มไกลออกหลังเข้าใกล้แล้ว
	function Island.fastDockPier(route, pump)
		local stopD = (Hub.Settings.PierStop or 9) + 3
		local out = pumpFrame(pump)
		local berth = pump.post + out * 4.5
		Hub.Docking = false
		Hub.PierState = "กำลังไป"
		local closest = math.huge
		local function arrivedNow()
			local d = Island.pierDistance(pump)
			closest = math.min(closest, d)
			local v = math.max(Sail.speedNow() or 0, 0)
			-- คาดตำแหน่งที่เรือจะไปถึงใน 0.4 วิ (ชดเชยเรือไหลต่อหลังปล่อยคันเร่ง) แล้วค่อยตัดสินว่าถึง
			return d - v * 0.4 <= stopD or (closest < stopD + 10 and d > closest + 2)
		end
		local ok, why = true, nil
		if not arrivedNow() then
			setStatus("กำลังขับตรงไปท่า")
			Sail.noReverse = true -- ไม่ถอย ไม่ตั้งหลัก ไม่อ้อมไปจุดไกล: ไปจุดชิดท่าโดยตรง
			ok, why = drive({}, berth, stopD, arrivedNow)
			Sail.noReverse = false
		end
		Island.quickStop()
		local d = Island.pierDistance(pump)
		if not ok and closest >= stopD + 10 then
			Hub.PierState = "ยังไม่ถึง"
			return false, why
		end
		Hub.PierState = "ถึงแล้ว"
		setStatus(string.format("ถึงท่าแล้ว (ห่าง %.1f หน่วย) ลุกทันที", d))
		return true
	end

	function Island.pierDock(route, pump)
		if Hub.Settings.FastPier ~= false then return Island.fastDockPier(route, pump) end
		return dockAt(route, pump.post, pumpFrame(pump), nil, 11)
	end

	local function channelX()
		local dock = dockPoint()
		if not dock then return 119 end
		return dock.X < 0 and -119 or 119
	end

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

	local function pourToCrate()
		local c, hum = Char()
		if not c then return false end
		-- คัดปลาราคาต่ำในถังทิ้งก่อนเท: ลังจะได้รับเฉพาะปลาที่ถึงเกณฑ์ (ไม่เสียที่ลังกับปลาถูก)
		if Hub.Toggles.DropCheap and not c:FindFirstChild("HeldFish") then
			Cull.bucket()
			if select(2, BucketFull()) <= 0 then return true end
		end
		local bucket = c:FindFirstChild("Fish bucket") or LocalPlayer.Backpack:FindFirstChild("Fish bucket")
		if not bucket then return false end
		if bucket.Parent ~= c then pcall(hum.EquipTool, hum, bucket) sleep(0.4, 0.7) end
		setStatus("กำลังเทปลาจากถังลงลังบนเรือ")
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
		setStatus("ไม่สามารถเทลงลังได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return false
	end

	local function carryingCrate()
		local c = Char()
		return c ~= nil and c:FindFirstChild("CarriedCrate") ~= nil
	end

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
		setStatus("กำลังยกลังปลาขึ้นจากเรือ")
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
		setStatus("ไม่สามารถยกลังได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return false
	end

	local function toLand()
		local _, _, hrp = Char()
		local land = landPoint()
		if hrp and land and onBoat() then
			Hop(land, function(r) return not onBoat() and flat(r.Position - land).Magnitude < 5 end)
		end
	end

	local function sellAllAtMarket()
		for _ = 1, 4 do
			if not active() then return false end
			local point = NearestFishBuyer()
			local _, _, hrp = Char()
			if not (point and hrp) then return false end
			if flat(point - hrp.Position).Magnitude > 32 then
				setStatus("กำลังเดินไปขายปลาที่แพปลา")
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
						setStatus("ขายสำเร็จ +" .. tostring(math.floor(amount)))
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

	local function tiedCount()
		local m = Sail.boat()
		return m and tonumber(m:GetAttribute("CrateTiedCount")) or 0
	end

	-- ความจุที่ผูกปลาใหญ่ข้างเรือ: หาจากแอตทริบิวต์ของเรือ (ชื่อมีคำว่า Tied และ Cap/Max/Limit) ถ้าไม่เจอใช้ค่าที่เรียนรู้จากครั้งที่ผูกเต็ม
	local function tiedCap()
		local m = Sail.boat()
		if m then
			for k, v in pairs(m:GetAttributes()) do
				local name = tostring(k)
				if name:find("Tied") and (name:find("Cap") or name:find("Max") or name:find("Limit")) and tonumber(v) and tonumber(v) > 0 then
					return tonumber(v)
				end
			end
		end
		-- ค่าที่เรียนรู้ได้ใช้เฉพาะเรือเลเวลเดียวกัน (กันค่าของ Lv1 ไปติดกับเรือ Lv2/Lv3)
		if Hub.TiedCapLv ~= boatLevel() then Hub.TiedCapLearned, Hub.TiedCapLv = nil, boatLevel() end
		return Hub.TiedCapLearned
	end

	local function tiedFull()
		local cap = tiedCap()
		return cap ~= nil and cap > 0 and tiedCount() >= cap
	end

	-- แก้เชือกปลาผูกข้างเรือ 1 ตัวมาถือ (ทำก่อนออกเดินไปขาย ไม่ต้องเดินไปแล้วกลับมาเอา) คืน true เมื่อถือปลาอยู่จริง
	function Island.takeTied()
		local c, hum = Char()
		if not (c and hum) then return false end
		if c:FindFirstChild("HeldFish") then return true end
		local m = Sail.boat()
		if not m or tiedCount() <= 0 or not onBoat() then return false end
		if not carryingCrate() then
			pcall(hum.UnequipTools, hum)
			walkToCrate(3.5)
		end
		local res
		for attempt = 1, 2 do
			local fishId
			local folder = m:FindFirstChild("TiedFish")
			for _, v in ipairs(folder and folder:GetChildren() or {}) do
				if v:GetAttribute("FishId") and v:GetAttribute("OwnerId") == LocalPlayer.UserId then fishId = tostring(v:GetAttribute("FishId")) break end
			end
			setStatus("กำลังแก้เชือกปลาข้างเรือเพื่อถือไปขาย")
			SellGap()
			res = Invoke("BoatCrate", "Untie", fishId)
			task.wait(1.2)
			c = Char()
			if c and c:FindFirstChild("HeldFish") then return true end
			task.wait(0.5)
		end
		setStatus("ไม่สามารถแก้เชือกปลาข้างเรือได้: " .. tostring(type(res) == "table" and res.key or "?"))
		return false
	end

	local function sellTied()
		-- เรือ V2/V3 ผูกปลาได้มากกว่า V1: จำนวนรอบขึ้นกับจำนวนปลาที่ผูกจริง (เดิมตายตัว 8 รอบ แล้วออกไปทั้งที่ยังเหลือ)
		local rounds = math.max(12, tiedCount() * 2 + 4)
		local fails = 0
		for _ = 1, rounds do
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
			-- พลาดครั้งเดียวไม่เลิก: ลองใหม่ได้ 2 ครั้งติด
			if not Island.takeTied() then
				fails += 1
				if fails >= 2 then break end
				task.wait(1.2)
			else
				toLand()
				if sellAllAtMarket() then
					fails = 0
				else
					fails += 1
					if fails >= 2 then break end
				end
				task.wait(1.5)
			end
		end
		return tiedCount() <= 0
	end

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
		-- ถือของให้ครบก่อนลงเรือ: ลัง + ปลาผูก 1 ตัว แล้วเดินไปขายรอบเดียว (ไม่เดินไปแล้วกลับมาเอา)
		local tiedBefore = tiedCount()
		local gotTied = false
		if tiedBefore > 0 and (fish <= 0 or Hub.CarryBoth ~= false) then
			gotTied = Island.takeTied()
			if fish > 0 then
				if not carryingCrate() then
					-- เกมไม่ให้ถือลังกับปลาพร้อมกัน: ผูกปลากลับ แล้วยกลังใหม่ ปลาผูกไปขายรอบถัดไป
					Hub.CarryBoth, gotTied = false, false
					do SellGap() Invoke("BoatCrate", "Put") task.wait(1) end
					if not liftCrate() then return stop("ยกลังปลาไม่ได้ — ยกเองแล้วเปิดใหม่") end
				else
					Hub.CarryBoth = gotTied
				end
			end
		end
		setStatus(string.format("ถือของไปขาย: ลัง %s • ปลาผูก %s (ยังเหลือผูก %d)", fish > 0 and "✔" or "-", gotTied and "✔" or (tiedBefore > 0 and "✘ รอบถัดไป" or "-"), tiedCount()))
		toLand()
		local c = Char()
		if fish > 0 and not carryingCrate() then return stop("ลังหลุดมือตอนลงจากเรือ — ยกเองแล้วเปิดใหม่") end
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
		-- ตรวจซ้ำว่าขายหมดจริง: ลัง/ปลาผูก/ถัง ยังเหลือให้ขายต่อรอบถัดไป (สูงสุด 3 รอบ ไม่วนไม่จบถ้าเป็นปลาที่ขายไม่ได้)
		task.wait(1.5) -- รอเกมอัปเดตจำนวนปลา
		local m = Sail.boat()
		if not m then
			-- มองไม่เห็นเรือ (ยังไม่โหลด) อ่านจำนวนปลาไม่ได้: ห้ามถือว่าขายหมด
			local dock = dockPoint()
			if dock then pcall(function() LocalPlayer:RequestStreamAroundAsync(dock, 5) end) end
			setStatus("รอโหลดเรือเพื่อตรวจปลาที่เหลือ")
			return
		end
		local tiedLeft = 0
		local folder = m:FindFirstChild("TiedFish")
		for _, v in ipairs(folder and folder:GetChildren() or {}) do
			if v:GetAttribute("FishId") and v:GetAttribute("OwnerId") == LocalPlayer.UserId then tiedLeft += 1 end
		end
		local left = (crateInfo()) + math.max(tiedCount(), tiedLeft) + select(2, BucketFull())
		if left > 0 then
			-- ขายจนหมดจริง: นับรอบเฉพาะตอนจำนวนไม่ลดลง (กันวนไม่จบกับปลาที่ขายไม่ได้)
			if left < (Hub.LastLeft or math.huge) then Hub.UnloadPass = 0 else Hub.UnloadPass = (Hub.UnloadPass or 0) + 1 end
			Hub.LastLeft = left
			if Hub.UnloadPass < 8 then
				setStatus(string.format("ยังมีปลาเหลือ %d ตัว ขายต่ออีกรอบ", left))
				return
			end
			warn("[KrakenHub] เหลือปลาที่ขายไม่ได้ " .. left .. " ตัว กลับไปตกต่อ")
		end
		Hub.UnloadPass, Hub.LastLeft = 0, nil
		returning = false
	end

	-- ปล่อยปลาที่ถืออยู่ลงทะเลทันที (ใช้เป็นทางออกสุดท้ายเมื่อที่ผูกเต็มและขึ้นเรือไม่ได้)
	local function releaseHeld(reason)
		local c = Char()
		local held = c and c:FindFirstChild("HeldFish")
		if not held then return true end
		local data
		for _ = 1, 6 do
			local res = Invoke("ReleaseHeldFish", "Info")
			if type(res) == "table" and res.ok and type(res.data) == "table" then data = res.data break end
			if not (type(res) == "table" and res.key == "TOO_FAST") or held.Parent ~= c then break end
			task.wait(0.25)
		end
		if not (data and data.id) then return false end
		setStatus(reason)
		task.wait((tonumber(data.hold) or 3) + 0.3)
		for _ = 1, 4 do
			if held.Parent ~= c then return true end
			local res = Invoke("ReleaseHeldFish", "Release", data.id)
			if type(res) == "table" and res.ok then
				Hub.Stats.Dropped = (Hub.Stats.Dropped or 0) + 1
				local t0 = os.clock()
				while held.Parent == c and os.clock() - t0 < 3 do task.wait(0.05) end
				return true
			end
			task.wait(0.5)
		end
		return held.Parent ~= c
	end

	-- ===== คัดปลาที่ผูกข้างเรือ =====
	-- เกมปฏิเสธ Untie ตอนมือถือปลา (HELD_BUSY) จึงทำได้เฉพาะตอนมือว่าง
	-- ข้อมูลปลาที่ผูกไม่มีราคา: แก้เชือกทีละตัวให้ปลามาอยู่ในมือ อ่านราคาจากเกม ถ้าต่ำกว่าที่ตั้งไว้ปล่อยลงทะเล ไม่งั้นผูกกลับ
	local function tiedInfo()
		local m = Sail.boat()
		local folder = m and m:FindFirstChild("TiedFish")
		local key = folder and folder:GetAttribute("Key")
		if type(key) ~= "string" then return {} end
		local entries, idPart = key:match("^(.-)#(.*)$")
		if not entries then return {} end
		local ids = {}
		for part in idPart:gmatch("[^,]+") do ids[#ids + 1] = part:match("^(.-)@") end
		local kgById = {}
		for _, v in ipairs(folder:GetChildren()) do
			local fid = v:GetAttribute("FishId")
			if fid and v:GetAttribute("OwnerId") == LocalPlayer.UserId then kgById[tostring(fid)] = tonumber(v:GetAttribute("Kg")) end
		end
		local out, i = {}, 0
		for entry in entries:gmatch("[^;]+") do
			i += 1
			local sp, kgText, mut = entry:match("^([^:]*):([^:]*):(.*)$")
			local id = ids[i]
			local kg = id and kgById[id]
			-- ข้อมูลสองฝั่งไม่ตรงกันให้ข้าม ไม่เดา
			if sp and id and kg and math.abs((tonumber(kgText) or -1) - kg) < 0.2 then
				out[#out + 1] = { id = id, kg = kg, sp = sp, mut = mut }
			end
		end
		table.sort(out, function(a, b) return a.kg < b.kg end)
		return out
	end

	local function heldInfo()
		for _ = 1, 4 do
			local res = Invoke("ReleaseHeldFish", "Info")
			if type(res) == "table" and res.ok and type(res.data) == "table" then return res.data end
			if not (type(res) == "table" and res.key == "TOO_FAST") then break end
			task.wait(0.25)
		end
		return nil
	end

	local function isPlain(mut) return mut == nil or mut == "" or mut == "Normal" end

	-- ป้ายของเกม "สลับกับ<ชื่อปลา>" จะขึ้นเมื่อปลาที่ถือแพงกว่าปลาที่ผูก คืนชื่อปลาที่เกมจะสลับออก
	local function swapSignName()
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local sg = gui and gui:FindFirstChild("NS_HoldFullSwap")
		if not sg or not sg.Enabled then return nil end
		for _, d in ipairs(sg:GetDescendants()) do
			if d:IsA("TextLabel") and d.Name == "Main" then
				local x, shown = d, true
				while x and x ~= sg do
					if x:IsA("GuiObject") and not x.Visible then shown = false break end
					x = x.Parent
				end
				local name = shown and d.Text:gsub("<[^>]->", ""):match("สลับกับ%s*(.+)")
				if name then return (name:gsub("%s+$", "")) end
			end
		end
		return nil
	end

	local function speciesMatches(sp, name)
		if sp == name then return true end
		-- หาตารางชนิดปลาของเกม (โมดูลใน Shared ที่มีตาราง Species) เพื่อเทียบชื่อไทยกับรหัสปลา
		if not Hub.FishSpecies and Shared then
			for _, mod in ipairs(Shared:GetDescendants()) do
				if mod:IsA("ModuleScript") and mod.Name:find("Fish") then
					local ok, data = pcall(require, mod)
					if ok and type(data) == "table" and type(data.Species) == "table" then Hub.FishSpecies = data.Species break end
				end
			end
		end
		local cfg = Hub.FishSpecies and Hub.FishSpecies[sp]
		for _, v in pairs(type(cfg) == "table" and cfg or {}) do
			if v == name then return true end
		end
		return false
	end

	-- คืนค่า: "swapped" = สลับได้, "refused" = เกมไม่เสนอให้สลับ, "failed" = ลองแล้วไม่สำเร็จ
	function Island.swapTied()
		local name
		local t0 = os.clock()
		repeat
			name = swapSignName()
			if not name then task.wait(0.2) end
		until name or os.clock() - t0 > 2.5
		if not name then return "refused" end

		local c = Char()
		local held = c and c:FindFirstChild("HeldFish")
		if not held then return "failed" end
		local function tiedKey()
			local m = Sail.boat()
			local folder = m and m:FindFirstChild("TiedFish")
			return folder and folder:GetAttribute("Key")
		end
		local oldKey = tiedKey()
		local function done() return held.Parent ~= c or tiedKey() ~= oldKey end

		setStatus("ที่ผูกเต็ม: กำลังกดค้าง F สลับกับ " .. name)
		SellGap()
		-- วิธีที่ 1: กดค้าง F เหมือนผู้เล่นกดเอง
		pcall(function()
			local vim = game:GetService("VirtualInputManager")
			vim:SendKeyEvent(true, Enum.KeyCode.F, false, game)
			local t1 = os.clock()
			while os.clock() - t1 < 4 and not done() do task.wait(0.1) end
			vim:SendKeyEvent(false, Enum.KeyCode.F, false, game)
		end)
		task.wait(1)
		if done() then return "swapped" end

		-- วิธีที่ 2: เรียกคำสั่งของเกมตรงๆ ลองรหัสปลาที่ถือ แล้วรหัสปลาที่ผูก
		local ids = {}
		if held:GetAttribute("FishId") then ids[#ids + 1] = tostring(held:GetAttribute("FishId")) end
		local data = heldInfo()
		if data and data.id then ids[#ids + 1] = data.id end
		for _, e in ipairs(tiedInfo()) do
			if speciesMatches(e.sp, name:gsub("%s*[%d%.]+%s*กก%.?$", "")) then ids[#ids + 1] = e.id break end
		end
		local res
		for _, id in ipairs(ids) do
			Invoke("HoldChoice", "SwapHold", "tie", id)
			task.wait(2)
			res = Invoke("HoldChoice", "Swap", "tie", id)
			task.wait(1)
			if (type(res) == "table" and res.ok) or done() then return "swapped" end
		end
		warn("[KrakenHub] สลับปลาไม่สำเร็จ: " .. tostring(type(res) == "table" and res.key or "?"))
		return "failed"
	end

	local function cullTied()
		if os.clock() - (Hub.SwapTry or 0) < 3 then return false end
		Hub.SwapTry = os.clock()
		local judged = Hub.TiedJudged
		if not judged then judged = {} Hub.TiedJudged = judged end
		local limit = Hub.Settings.TiedKeepPrice or 500
		local victim
		for _, e in ipairs(tiedInfo()) do
			local sig = e.sp .. "|" .. e.kg
			if not (judged[e.id] or judged[sig]) then
				if isPlain(e.mut) then victim = e break end
				judged[e.id] = true -- ปลากลายพันธุ์เก็บไว้เสมอ
			end
		end
		if not victim then return false end
		local vsig = victim.sp .. "|" .. victim.kg
		local c, hum = Char()
		if not c or c:FindFirstChild("HeldFish") then return false end
		pcall(hum.UnequipTools, hum)
		setStatus(string.format("คัดปลาผูกข้างเรือ: แก้เชือกตรวจราคา %s (%.1f กก.)", victim.sp, victim.kg))
		SellGap()
		local res = Invoke("BoatCrate", "Untie", victim.id)
		task.wait(1.2)
		c = Char()
		if not (c and c:FindFirstChild("HeldFish")) then
			judged[victim.id], judged[vsig] = true, true
			setStatus("คัดปลาผูกข้างเรือ: แก้เชือกไม่สำเร็จ " .. tostring(type(res) == "table" and res.key or "?"))
			return false
		end
		local data = heldInfo()
		local price = data and tonumber(data.price)
		if price and price < limit and isPlain(data.mutation) and not data.special and not data.card then
			-- ถ้าปล่อยไม่สำเร็จ ปลายังอยู่ในมือ ระบบเดิมจะผูกกลับเอง (Put) ไม่เสียปลา
			return releaseHeld(string.format("คัดปลาผูกข้างเรือ: ปล่อย %s (%d บาท) ลงทะเล", victim.sp, price))
		end
		judged[victim.id], judged[vsig] = true, true
		setStatus(string.format("คัดปลาผูกข้างเรือ: เก็บ %s ไว้ (%s บาท) ผูกกลับ", victim.sp, price and tostring(price) or "?"))
		SellGap()
		Invoke("BoatCrate", "Put")
		task.wait(1)
		return true
	end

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

	-- เลือกท่าที่ว่าง: มีเรือคนอื่นจอดขวางอยู่ใกล้ท่าไหน ให้ไปอีกท่าแทน (ถ้าเต็มทั้งสองท่าใช้ท่าที่ใกล้สุด)
	local function pierBusy(p)
		local vehicles = Workspace:FindFirstChild("Vehicles")
		local mine = Sail.boat()
		if not vehicles then return false end
		for _, v in ipairs(vehicles:GetChildren()) do
			if v ~= mine and v.Name:sub(1, 5) == "Boat_" then
				local ok, pos = pcall(function() return v:GetPivot().Position end)
				if ok and flat(pos - p.water).Magnitude < 16 then return true end
			end
		end
		return false
	end

	local function pickPump(seat)
		local best, bestD, anyBest, anyD
		for _, p in ipairs(PUMPS) do
			local d = flat(seat.Position - p.water).Magnitude
			if not anyD or d < anyD then anyBest, anyD = p, d end
			if not pierBusy(p) and (not bestD or d < bestD) then best, bestD = p, d end
		end
		if best then return best, bestD end
		return anyBest, anyD
	end

	-- เดินไปจุดหมายและ "รู้ว่าถึงหรือยัง": เช็คระยะจริงทุกครั้ง ไม่ถึงก็ลองใหม่ (สูงสุด 4 รอบ)
	function Island.atPoint(point, radius)
		local _, _, h = Char()
		return h ~= nil and flat(point - h.Position).Magnitude <= radius and math.abs(h.Position.Y - point.Y) < 10
	end

	function Island.walkReach(point, radius, label)
		for try = 1, 4 do
			if not active() then return false end
			if inWater() and not rescue() then return false end
			if Island.atPoint(point, radius) then
				setStatus(label .. ": ถึงแล้ว")
				return true
			end
			setStatus(string.format("%s: กำลังเดินไป (ครั้งที่ %d/4)", label, try))
			pcall(function() LocalPlayer:RequestStreamAroundAsync(point, 3) end)
			WalkNear(point, radius, active)
			if Island.atPoint(point, radius) then
				setStatus(label .. ": ถึงแล้ว")
				return true
			end
			MoveTowards(point, function(r) return flat(point - r.Position).Magnitude <= radius end, true, 3)
			if Island.atPoint(point, radius) then
				setStatus(label .. ": ถึงแล้ว")
				return true
			end
		end
		local _, _, h = Char()
		setStatus(string.format("%s: ยังไม่ถึง (ห่าง %.1f หน่วย)", label, h and flat(point - h.Position).Magnitude or -1))
		return false
	end

	local function refuelInner()
		local m, seat = Sail.boat()
		if not (m and seat) then return stop("ไม่พบเรือของคุณ") end
		local pump, bestD = pickPump(seat)
		if bestD > 12 then
			if not board() then return end
			setStatus("น้ำมันใกล้หมด กำลังขับไปเติมที่ปั๊ม")
			local route = {}
			local _, helm = Sail.boat()
			if helm and helm.Position.X < 40 then
				local x = math.min(helm.Position.X, -60)
				if atDock() then x = channelX() route[#route + 1] = Vector3.new(x, 0, helm.Position.Z) end
				route[#route + 1] = Vector3.new(x, 0, -80)
				route[#route + 1] = Vector3.new(0, 0, -80)
			end
			local ok, why = Island.pierDock(route, pump)
			if not ok then
				if active() then dockFailed("ไปปั๊มน้ำมันไม่สำเร็จ: " .. tostring(why)) end
				return
			end
		end
		if seated() then Island.exitBoat() end
		local _, hum, hrp = Char()
		if not hum then return end
		pcall(hum.UnequipTools, hum)
		if onBoat() and not hopToPier(pump) then
			if active() then dockFailed("ขึ้นท่าปั๊มน้ำมันไม่สำเร็จ") end
			return
		end
		Hub.DockFails = 0
		if not active() then return end
		local function findHose(from)
			local best, bestPos, bestD
			for _, h in ipairs(CollectionService:GetTagged("FuelPump")) do
				local hp = h:FindFirstChild("HosePrompt", true)
				local at = hp and hp.Parent
				local pos = at and (at:IsA("Attachment") and at.WorldPosition or (at:IsA("BasePart") and at.Position))
				if pos then
					local d = (pos - from).Magnitude
					if not bestD or d < bestD then best, bestPos, bestD = hp, pos, d end
				end
			end
			return best, bestPos
		end

		-- ลองหยิบสายและเติมได้สูงสุด 4 รอบ (เดิมพลาดครั้งเดียวก็หยุดยืนนิ่งที่ปั๊ม)
		local prompt, cap
		for attempt = 1, 4 do
			if not active() then return end
			_, _, hrp = Char()
			if not hrp then return end
			if inWater() then rescue() end
			prompt = m:FindFirstChild("RefuelPrompt", true)
			cap = prompt and prompt.Parent
			-- ถ้าถือสายอยู่แล้ว (ปุ่มเติมบนเรือเปิดอยู่) ข้ามขั้นหยิบสายได้เลย
			local holdingHose = prompt ~= nil and prompt.Enabled and cap ~= nil and cap:IsA("Attachment")
			if not holdingHose then
				setStatus(attempt == 1 and "กำลังหยิบสายน้ำมัน" or ("กำลังลองหยิบสายน้ำมันอีกครั้ง (" .. attempt .. "/4)"))
				if onBoat() then hopToPier(pump) end
				pcall(function() LocalPlayer:RequestStreamAroundAsync(pump.hose, 3) end)
				Island.walkReach(pump.hose, 5, "เดินไปปั๊ม")
				_, _, hrp = Char()
				if not hrp then return end
				local hosePrompt, hosePos = findHose(hrp.Position)
				local hoseReached = false
				if hosePrompt and hosePos then
					hoseReached = Island.walkReach(hosePos, 4, "เดินไปหยิบสายน้ำมัน")
				end
				if hosePrompt and hosePos and not hoseReached then
					setStatus("ยังไม่ถึงสายน้ำมัน จะลองเดินใหม่")
				elseif hosePrompt and hosePos then
					local w0 = os.clock()
					while not hosePrompt.Enabled and os.clock() - w0 < 3 and active() do task.wait(0.2) end
					if hosePrompt.Enabled then
						-- ถือสายแล้วเมื่อปุ่มเติมบนเรือเปิดขึ้น ถ้ากดไม่ติดจะลองวิธีถัดไปเอง (คอม/มือถือ)
						firePrompt(hosePrompt, function()
							local ch = LocalPlayer.Character
							if ch and ch:FindFirstChild("FuelNozzle") then return true end
							local rp = m:FindFirstChild("RefuelPrompt", true)
							return rp ~= nil and rp.Enabled
						end, "กำลังกดปุ่มหยิบสายน้ำมัน", 2.5)
						task.wait(0.5)
					end
				end
				prompt = m:FindFirstChild("RefuelPrompt", true)
				cap = prompt and prompt.Parent
			end
			if prompt and cap and cap:IsA("Attachment") then
				setStatus("กำลังไปเติมน้ำมันที่เรือ")
				Hop(cap.WorldPosition, function(r) return onBoat() and (r.Position - cap.WorldPosition).Magnitude < 6 end)
				if inWater() then rescue() end
				MoveTowards(cap.WorldPosition, function(r) return (r.Position - cap.WorldPosition).Magnitude < 5 end, false, 2)
				local w1 = os.clock()
				while not prompt.Enabled and os.clock() - w1 < 4 and active() do task.wait(0.2) end
				if prompt.Enabled then break end
			end
			prompt, cap = nil, nil
			task.wait(1)
		end
		if not active() then return end
		if not (prompt and cap) then return stop("หยิบสายน้ำมันไม่ได้ — เติมเองแล้วเปิดใหม่") end
		local start = fuelState() or 0
		local function money() return tonumber(LocalPlayer:GetAttribute("Money")) or 0 end
		local function refueling() return LocalPlayer:GetAttribute("FuelRefueling") == true end
		local function tankFull()
			local fuel, tank = fuelState()
			return fuel ~= nil and tank ~= nil and fuel >= tank - 0.05
		end

		if tankFull() then
			setStatus("ถังน้ำมันเต็มอยู่แล้ว")
			return
		end
		-- เงินไม่พอ: ไม่กดเติมเลย
		if money() <= 0 then
			return stop("เงินไม่พอเติมน้ำมัน — หาเงินก่อนแล้วเปิดใหม่")
		end

		-- ต้องยืนบนเรือก่อนกดเติม (ถ้าหลุดอยู่นอกเรือให้กลับขึ้นเรือก่อน)
		if not onBoat() then keepOnBoat() end
		if not onBoat() then return stop("ยังกลับขึ้นเรือไม่ได้ก่อนเติมน้ำมัน") end

		-- กดครั้งที่ 1: เริ่มเติม (กดครั้งเดียว ไม่กดค้าง)
		local began = firePrompt(prompt, function()
			return refueling() or (fuelState() or 0) > start + 0.05
		end, "กำลังกดปุ่มเริ่มเติมน้ำมัน", 3)
		if not began then
			if money() <= 0 then return stop("เงินไม่พอเติมน้ำมัน — หาเงินก่อนแล้วเปิดใหม่") end
			return stop("เติมน้ำมันไม่เข้า (เงินไม่พอ?) — เช็คที่ปั๊ม")
		end

		-- รอจนเต็ม / หยุดไหล / เงินหมด
		setStatus("กำลังเติมน้ำมัน")
		local last, lastChange, t0 = fuelState() or start, os.clock(), os.clock()
		local outOfMoney = false
		while Hub.Running and os.clock() - t0 < 90 do
			-- ระหว่างเติมต้องอยู่บนเรือตลอด: หลุดออกนอกเรือให้กระโดดกลับทันที
			if not onBoat() then keepOnBoat() end
			local fuel, tank = fuelState()
			if not fuel then break end
			if tank and fuel >= tank - 0.05 then break end
			if fuel > last + 0.01 then last, lastChange = fuel, os.clock() end
			if money() <= 0 then outOfMoney = true break end
			-- เกมหยุดเติมเองแล้ว
			if not refueling() and os.clock() - lastChange > 1.5 then break end
			-- น้ำมันไม่ขึ้นนานเกิน 4 วิ = เงินน่าจะไม่พอแล้ว
			if os.clock() - lastChange > 4 then outOfMoney = true break end
			task.wait(0.2)
		end

		-- กดครั้งที่ 2: หยุดเติม (กดเฉพาะเมื่อยังเติมอยู่ จะได้ไม่ไปเริ่มเติมใหม่)
		local stillPouring = refueling() or os.clock() - lastChange < 1
		if stillPouring and prompt.Parent and prompt.Enabled then
			local vLast, vT = fuelState() or 0, os.clock()
			firePrompt(prompt, function()
				if refueling() then return false end
				local f = fuelState() or 0
				if f > vLast + 0.01 then vLast, vT = f, os.clock() return false end
				return os.clock() - vT > 0.8
			end, "กำลังกดปุ่มหยุดเติมน้ำมัน", 2.5)
		end

		task.wait(0.5)
		local fuel = fuelState() or 0
		if fuel <= start + 0.1 then return stop("เติมน้ำมันไม่เข้า (เงินไม่พอ?) — เช็คที่ปั๊ม") end
		if outOfMoney then
			setStatus(string.format("เงินหมดระหว่างเติม ได้น้ำมัน %.1f ลิตร", fuel))
		else
			setStatus(string.format("เติมน้ำมันแล้ว %.1f ลิตร", fuel))
		end
		task.wait(1)
	end

	-- ตัวครอบการเติมน้ำมัน: ตลอดเวลาที่เรือจอดอยู่ที่ปั๊ม คงพื้นล่องหนระดับน้ำไว้ใต้เรือ/ท่า
	-- ตัวละครจึงไม่ลงไปโดนน้ำ (ไม่ตาย ไม่ต้องเกิดใหม่) แล้ว keepOnBoat/rescue พากลับขึ้นเรือ
	local function refuel()
		local guarding = true
		task.spawn(function()
			local lastRaise = 0
			while guarding and Hub.Running do
				local ok = pcall(function()
					local m = Sail.boat()
					local _, _, hrp = Char()
					if not (m and hrp) then return end
					local bp = m:GetPivot().Position
					local atPump = false
					for _, pm in ipairs(PUMPS) do
						if flat(bp - pm.post).Magnitude < 45 then atPump = true break end
					end
					if not atPump then return end
					local far = safetyFloor and flat(hrp.Position - safetyFloor.Position).Magnitude > 45
					if not safetyFloor or far or os.clock() - lastRaise > 9 then
						lastRaise = os.clock()
						raiseFloor((bp + hrp.Position) / 2, m)
					end
				end)
				task.wait(0.25)
			end
		end)
		local ok, err = pcall(refuelInner)
		guarding = false
		clearFloor()
		if not ok then warn("[KrakenHub] refuel: " .. tostring(err)) end
	end

	-- ปั๊มน้ำมัน/ท่าเรือที่อยู่ใกล้ร้านรับซื้อ ใช้จอดขายแทนการกลับแพ
	local function nearPump(r)
		local _, seat = Sail.boat()
		if not seat then return nil end
		for _, p in ipairs(PUMPS) do
			if flat(seat.Position - p.water).Magnitude < r then return p end
		end
		return nil
	end

	local function goToPier(info)
		if not board() then
			Hub.BoardFails = (Hub.BoardFails or 0) + 1
			return
		end
		Hub.BoardFails = 0
		local _, seat = Sail.boat()
		if not seat then return end
		local pump = pickPump(seat)
		setStatus("กำลังขับเรือไปจอดที่ท่าใกล้ร้านรับซื้อ")
		local route = {}
		for i = #info.via, 1, -1 do route[#route + 1] = info.via[i] end
		route[#route + 1] = Vector3.new(channelX(), 0, -90)
		local ok, why = Island.pierDock(route, pump)
		if not ok then
			if active() then dockFailed("จอดที่ท่าใกล้ร้านรับซื้อไม่สำเร็จ: " .. tostring(why)) end
			return
		end
		Hub.DockFails = 0
		if seated() then Island.exitBoat() end
		if onBoat() then
			if hopToPier(pump) then
				setStatus("ขึ้นท่าแล้ว เดินไปขาย")
			else
				setStatus("ขึ้นท่าไม่สำเร็จ จะลองใหม่")
			end
		end
	end

	local function goOut(id, info)
		local _, seat = Sail.boat()
		if seat and atDock() then Hub.Berth = flat(seat.Position) end
		if not board() then return end
		setStatus("กำลังขับเรือไป" .. info.name .. (info.beta and " (โหมดทดลอง)" or ""))
		local route = {}
		local _, helm = Sail.boat()
		if helm and atDock() then route[#route + 1] = Vector3.new(channelX(), 0, helm.Position.Z) end
		route[#route + 1] = Vector3.new(channelX(), 0, -90)
		for _, p in ipairs(info.via) do route[#route + 1] = p end
		local arrived = nil
		if id ~= "OpenSea" then
			arrived = function()
				if LocalPlayer:GetAttribute("SeaZone") ~= id then return false end
				if info.settle then
					local _, s = Sail.boat()
					if s and flat(s.Position - info.goal).Magnitude > info.settle then return false end
				end
				return true
			end
		end
		local ok, why = drive(route, info.goal, info.radius, arrived)
		if ok then standUp() elseif active() then stop("ไปเกาะไม่สำเร็จ: " .. tostring(why)) end
	end

	local function goHome(info)
		if not board() then
			Hub.BoardFails = (Hub.BoardFails or 0) + 1
			return
		end
		Hub.BoardFails = 0
		setStatus("กำลังขับเรือกลับแพ")
		local dock = dockPoint()
		if dock then pcall(function() LocalPlayer:RequestStreamAroundAsync(dock, 5) end) end
		local route = {}
		for i = #info.via, 1, -1 do route[#route + 1] = info.via[i] end
		local post, out = raftPost()
		if not post then return stop("ไม่พบหลักผูกเรือหน้าแพ") end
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
		local id = resolveSea(Hub.Settings.Island)
		local info = ISLANDS[id]
		if not info then return stop("ยังไม่ได้เลือกเกาะ") end
		if not seaAllowed(id) then
			return stop(string.format("เรือ Lv%d ไป%sไม่ได้ (ต้องใช้เรือ Lv%d ขึ้นไป) — เลือกที่อื่นหรือเปลี่ยนเรือ", boatLevel(), info.name, info.minLv))
		end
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
			if not (atDock() or nearPump(20)) then return stop("แบกลังอยู่กลางทะเล — วางลังลงเรือก่อนแล้วเปิดใหม่") end
			returning = true
		end

		if full and not held and not returning and zone == id and onBoat() and not seated() and Cull.bucket() > 0 then return end

		-- ถังและลังเต็มแล้ว = กลับไปขายทันที (ตกต่อไม่ได้ ไม่รอให้ที่ผูกเต็ม)
		Hub.FillTied = false
		Hub.FullSince = nil
		local crateFull = crateCap > 0 and crate >= crateCap
		if full and crateFull and not returning then
			returning = true
			Hub.BoardFails = 0
			setStatus(string.format("ถังและลังเต็ม (ลัง %d/%d) กำลังกลับไปขาย", crate, crateCap))
		end

		if returning then
			if Hub.Toggles.SellAtPier then
				if nearPump(20) then
					if seated() then standUp() end
					return unload()
				end
				if not (held and not seated() and (Hub.BoardFails or 0) >= 3) then return goToPier(info) end
			end
			if atDock() and (moored() or not seated()) then return unload() end
			-- ถือปลาใหญ่อยู่แต่ขึ้นเรือขับไม่ได้ซ้ำหลายครั้ง: ปล่อยปลาตัวนี้เพื่อไม่ให้ค้างอยู่เฉยๆ
			if held and not seated() and (Hub.BoardFails or 0) >= 3 then
				Hub.BoardFails = 0
				if not releaseHeld("ที่ผูกปลาเต็มและขึ้นเรือไม่ได้ ปล่อยปลาตัวนี้ลงทะเลเพื่อกลับไปขาย") then
					return stop("ถือปลาใหญ่ค้างและที่ผูกเต็ม — ปล่อยปลาหรือขับเรือกลับเองแล้วเปิดใหม่")
				end
				return sleep(0.5, 1)
			end
			return goHome(info)
		end

		if zone ~= id then
			local f2, cap = fuelState()
			fuel = f2
			if cap and cap < info.fuel * 1.5 then
				return stop(string.format("ถังน้ำมันเรือนี้ %d ลิตร เล็กเกินไปสำหรับ%s (ต้องการถังอย่างน้อย %d) — เปลี่ยนไปใช้เรือใหญ่กว่าหรือเลือกที่อื่น", cap, info.name, math.ceil(info.fuel * 1.5)))
			end
			-- เปิดเติมออโต้: ห้ามออกเรือทั้งที่ยังอ่านค่าน้ำมันไม่ได้ (เรือเพิ่งเรียก ค่ายังไม่มา) รอค่าก่อน
			if Hub.Toggles.AutoRefuel and (fuel == nil or cap == nil) then
				local tw = os.clock()
				while (fuel == nil or cap == nil) and os.clock() - tw < 4 and active() do
					task.wait(0.25)
					fuel, cap = fuelState()
				end
				if fuel == nil then
					setStatus("ยังอ่านค่าน้ำมันเรือไม่ได้ กำลังลองใหม่")
					return sleep(0.5, 1)
				end
			end
			if fuel and fuel < departFuel(info) then
				if Hub.Toggles.AutoRefuel then return refuel() end
				return stop(string.format("น้ำมันเหลือ %.1f ลิตร (ต้องมี %d) — เติมก่อน", fuel, info.fuel))
			end
			return goOut(id, info)
		end

		if fuel and fuel < info.fuel * 0.55 then
			setStatus("น้ำมันใกล้หมด กำลังเดินทางกลับ")
			returning = true
			return
		end
		if seated() then return standUp() end
		if not onBoat() then
			-- ไม่หยุดเอง: ไม่สำเร็จก็พักสั้นๆ แล้วลองกลับขึ้นเรือใหม่เรื่อยๆ จนกว่าจะขึ้นได้
			keepOnBoat()
			return sleep(0.3, 0.6)
		end

		if Hub.Toggles.CullTied and not held and tiedCount() > 0 and zone == id then
			if cullTied() then return sleep(0.4, 0.8) end
		end

		if held then

			if (held:GetAttribute("BucketOk") ~= true or full) and Cull.held() then return end
			if held:GetAttribute("BucketOk") == true and not full then
				StoreHeldFish()
				return sleep(0.3, 0.6)
			end

			setStatus("กำลังเก็บปลาขึ้นลังบนเรือ")
			SellGap()
			local res = Invoke("BoatCrate", "Put")
			task.wait(1)
			if not (type(res) == "table" and res.ok) then
				if type(res) == "table" and res.key == "TOO_FAST" then return sleep(0.5, 0.8) end
				if tiedCount() > 0 then Hub.TiedCapLearned, Hub.TiedCapLv = tiedCount(), boatLevel() end
				local swap = Hub.Toggles.SwapTied and Island.swapTied() or "unavailable"
				if swap == "swapped" then return sleep(0.4, 0.8) end
				-- สลับไม่สำเร็จ: ไม่หยุดทำงาน ปล่อยปลาตัวนี้ด้านล่างแล้วตกต่อ
				-- ถัง/ลังยังไม่เต็ม: ปล่อยตัวที่เก็บไม่ได้ แล้วตกต่อจนเต็มก่อนไปขาย
				local room = not full or (crateCap > 0 and crate < crateCap)
				if room then
					-- ห้ามกลับไปขายจนกว่าถังและลังจะเต็ม: ปล่อยตัวที่เก็บไม่ได้แล้วตกต่อ (ปล่อยไม่สำเร็จจะลองใหม่)
					releaseHeld("ที่ผูกเต็มแต่ถัง/ลังยังไม่เต็ม ปล่อยตัวนี้แล้วตกต่อ")
					return sleep(0.4, 0.8)
				end
				returning = true
				Hub.BoardFails = 0
				setStatus("ที่ผูกปลาบนเรือเต็ม กำลังขับกลับไปขาย")
			end
			return
		end
		if full and not crateFull then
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

	function Island.reset() returning, Hub.PourFails, Hub.FillTied, Hub.FullSince, Hub.CarryBoth = false, 0, false, nil, nil end
	function Island.release() if Sail then Sail.release() end end
	function Island.name()
		local i = ISLANDS[resolveSea(Hub.Settings.Island)]
		return i and i.name or "-"
	end
end

task.spawn(function()
	-- วงหลักไม่ตายและไม่หยุดเอง: พลาดตรงไหนก็แจ้งสถานะแล้วลองใหม่ต่อ (ครอบทั้งตัววงด้วย pcall ไม่ใช่แค่ตัวงาน)
	while Hub.Running do
		local alive, loopErr = pcall(function()
			if Cull.request then pcall(Cull.now) end
			local job = (Hub.Toggles.AutoTap and TapOnce) or (Hub.Toggles.AutoIsland and Island.once) or (Hub.Toggles.AutoFish and FishOnce)
			if job then
				local ok, err = pcall(job)
				if not ok then setStatus("Error: " .. tostring(err):sub(1, 60) .. " (ลองใหม่)") pcall(StopWalk) task.wait(0.8) end
			else
				-- ตกเอง (ไม่มีออโต้ทำงาน): คัดปลาที่ถืออยู่ให้ด้วยถ้าเปิดคัดปลา
				if Hub.Toggles.DropCheap then pcall(Cull.held) end
				task.wait(0.3)
			end
		end)
		if not alive then
			setStatus("Error: " .. tostring(loopErr):sub(1, 60) .. " (ลองใหม่)")
			task.wait(0.8)
		end
	end
end)

local lastMiscCall = 0
local function MiscInvoke(name, ...)
	local w = 1.25 - (os.clock() - lastMiscCall)
	if w > 0 then task.wait(w) end
	lastMiscCall = os.clock()
	return Invoke(name, ...)
end

local claimOff = {}
local function AutoClaimTick()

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
		if type(r) == "table" and r.ok then setStatus("จุติสำเร็จ") end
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
			if type(r) == "table" and r.ok then setStatus("ให้อาหารกระชังที่ " .. i) end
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

local espRoot = Instance.new("Folder")
espRoot.Name = HttpService:GenerateGUID(false):sub(1, 10)
pcall(function()
	espRoot.Parent = (typeof(gethui) == "function" and gethui()) or (typeof(cloneref) == "function" and cloneref(game:GetService("CoreGui"))) or game:GetService("CoreGui")
end)
local espItems = {}

local function espPart(obj)
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end

local function espMake(obj, color)
	local part = espPart(obj)
	if not part then return nil end
	local hl = nil
	if not IS_TOUCH then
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
	if e then
		espItems[obj] = nil
		if e.hl then pcall(function() e.hl.Enabled = false e.hl.Adornee = nil end) pcall(function() e.hl:Destroy() end) end
		if e.bb then pcall(function() e.bb.Enabled = false e.bb.Adornee = nil end) pcall(function() e.bb:Destroy() end) end
	end
end

-- ลบป้าย ESP ของหมวดที่ปิดสวิตช์แล้วทันที (ไม่ต้องรอรอบสแกน)
function Hub.EspSweep()
	for obj, e in pairs(espItems) do
		if not Hub.Toggles[e.cat or ""] or not obj.Parent then espClear(obj) end
	end
end

-- อ่านสถานะทุเรียนบนต้น (ยืนยันจากการดั้มจริง: ผลมีแอตทริบิวต์ Mutation = Normal/Rainbow/Gold และ SizeKey เท่านั้น ไม่มีแอตทริบิวต์ "สุก")
local DURIAN_MUT = {
	Gold = { Color3.fromRGB(255, 215, 0), "ทอง" },
	Rainbow = { Color3.fromHSV(0.8, 0.8, 1), "เรนโบว์" }, -- สีจริงวิ่งเป็นรุ้งใน Heartbeat
}
local DURIAN_SIZE = { FRUIT_SIZE_SMALL = "เล็ก", FRUIT_SIZE_MEDIUM = "กลาง", FRUIT_SIZE_LARGE = "ใหญ่" }
local function durianStatus(m)
	local mut = tostring(m:GetAttribute("Mutation") or "Normal")
	local size = DURIAN_SIZE[tostring(m:GetAttribute("SizeKey") or "")] or ""
	local info = DURIAN_MUT[mut]
	local special = mut ~= "Normal" and mut ~= "" and mut ~= "None"
	local useColor = Hub.Toggles.EspDurianPlain ~= true
	local color = Color3.fromRGB(235, 235, 235)
	if useColor then
		color = info and info[1] or (special and Color3.fromRGB(255, 160, 60)) or Color3.fromRGB(190, 190, 190)
	end
	local label = special and (" [" .. (info and info[2] or mut) .. "]") or ""
	if size ~= "" then label = label .. " (" .. size .. ")" end
	return special, color, label, useColor and mut == "Rainbow"
end

local function espTargets()
	local list = {}
	local cat
	local function add(obj, color, text, rainbow, hideLabel) list[#list + 1] = { obj = obj, color = color, text = text, cat = cat, rainbow = rainbow, hideLabel = hideLabel } end
	if Hub.Toggles.EspPolice then cat = "EspPolice" pcall(function()
		for _, fname in ipairs({ "PoliceNPCs", "MarinePoliceNPCs" }) do
			local f = Workspace:FindFirstChild(fname)
			if f then for _, m in ipairs(f:GetChildren()) do add(m, Color3.fromRGB(70, 140, 255), "👮 ตำรวจ NPC") end end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character and p:GetAttribute("PoliceOnDuty") == true then
				add(p.Character, Color3.fromRGB(40, 110, 255), "👮 " .. p.DisplayName)
			end
		end
	end) end
	if Hub.Toggles.EspPlayers then cat = "EspPlayers" pcall(function()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character and p:GetAttribute("PoliceOnDuty") ~= true then
				local stars = tonumber(p:GetAttribute("WantedStars")) or 0
				add(p.Character, stars > 0 and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(255, 255, 255), p.DisplayName .. (stars > 0 and (" ★" .. stars) or ""))
			end
		end
	end) end
	if Hub.Toggles.EspFruit then cat = "EspFruit" pcall(function()
		local f = Workspace:FindFirstChild("OrchardDropped")
		if f then
			for _, m in ipairs(f:GetChildren()) do
				local mut = m:GetAttribute("Mutation")
				add(m, (mut and mut ~= "Normal") and Color3.fromRGB(255, 215, 0) or Color3.fromRGB(120, 230, 120),
					"🍈 " .. tostring(m:GetAttribute("TreeType") or "ผลไม้") .. ((mut and mut ~= "Normal") and (" [" .. tostring(mut) .. "]") or ""))
			end
		end
	end) end
	-- ทุเรียนบนต้น: EspDurian = ทุกลูก (ปกติสีเทา) • EspDurianOnly = เฉพาะทอง/เรนโบว์ (เปิดเดี่ยว ๆ ได้ ไม่ต้องเปิดสวิตช์บน)
	local durAll, durSpecial = Hub.Toggles.EspDurian, Hub.Toggles.EspDurianOnly
	if durAll or durSpecial then
		cat = durAll and "EspDurian" or "EspDurianOnly"
		pcall(function()
			local f = Workspace:FindFirstChild("OrchardFruit")
			if f then
				for _, m in ipairs(f:GetChildren()) do
					if m:GetAttribute("TreeType") == "Durian" then
						local special, color, text, rainbow = durianStatus(m)
						if special or durAll then add(m, color, "🍈 ทุเรียน" .. text, rainbow, Hub.Toggles.EspDurianNoLabel == true) end
					end
				end
			end
		end)
	end
	if Hub.Toggles.EspTraps then cat = "EspTraps" pcall(function()
		local f = Workspace:FindFirstChild("CrabTraps")
		if f then
			for _, m in ipairs(f:GetChildren()) do
				local mine = m:GetAttribute("OwnerUserId") == LocalPlayer.UserId
				add(m, mine and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(255, 140, 60),
					"🦀 " .. (mine and "กับดักเรา" or "กับดัก") .. " (" .. tostring(m:GetAttribute("Items") or 0) .. ")")
			end
		end
	end) end
	return list
end

task.spawn(function()
	while Hub.Running do
		local want = {}
		local ok = pcall(function()
			local _, _, hrp = Char()
			local range = Hub.Settings.EspRange or 600
			for _, t in ipairs(espTargets()) do
				pcall(function()
					local part = espPart(t.obj)
					if part and part.Parent and Hub.Toggles[t.cat or ""] then
						local d = hrp and (part.Position - hrp.Position).Magnitude or 0
						if d <= range then
							want[t.obj] = true
							local e = espItems[t.obj]
							if not e then e = espMake(t.obj, t.color) espItems[t.obj] = e end
							if e then
								e.cat = t.cat
								e.rainbow = t.rainbow
								if e.bb then e.bb.Enabled = not (t.hideLabel and e.hl) end -- มือถือไม่มีไฮไลท์ จึงยังโชว์ป้ายไว้
								e.lbl.Text = string.format("%s\n%dm", tostring(t.text), math.floor(d))
								if not t.rainbow then
									e.lbl.TextColor3 = t.color
									if e.hl then e.hl.FillColor = t.color e.hl.OutlineColor = t.color end
								end
							end
						end
					end
				end)
			end
		end)
		-- ล้างป้ายที่ไม่ต้องการแล้วเสมอ แม้รอบสแกนมี error (สวิตช์ปิด = ต้องหาย)
		for obj, e in pairs(espItems) do
			if not Hub.Toggles[e.cat or ""] or not obj.Parent or (ok and not want[obj]) then espClear(obj) end
		end
		task.wait(IS_TOUCH and 1.25 or 0.75)
	end
	for obj in pairs(espItems) do espClear(obj) end
	pcall(function() espRoot:Destroy() end)
end)

-- ทุเรียนเรนโบว์: วนสีรุ้งต่อเนื่อง
AddConn(RunService.Heartbeat:Connect(function()
	local c = Color3.fromHSV((os.clock() * 0.45) % 1, 0.85, 1)
	for _, e in pairs(espItems) do
		if e.rainbow then
			pcall(function()
				e.lbl.TextColor3 = c
				if e.hl then e.hl.FillColor = c e.hl.OutlineColor = c end
			end)
		end
	end
end))

AddConn(LocalPlayer.Idled:Connect(function()
	if Hub.Toggles.AntiAfk and VirtualUser then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end))

local Struggle = { bar = nil, zoneAt = nil, readyAt = 0, aim = 0, lastPress = -10 }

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
	if button and button:IsA("TextButton") then
		local p = button.AbsolutePosition + button.AbsoluteSize / 2 + game:GetService("GuiService"):GetGuiInset()

		if not click(p.X, p.Y) and typeof(firesignal) == "function" then
			pcall(firesignal, button.InputBegan, { UserInputType = Enum.UserInputType.Touch })
		end
		return
	end

	if vim and pcall(vim.SendKeyEvent, vim, true, Enum.KeyCode.Space, false, game) then
		task.delay(0.05, function() pcall(vim.SendKeyEvent, vim, false, Enum.KeyCode.Space, false, game) end)
	elseif typeof(keypress) == "function" then
		keypress(0x20)
		task.delay(0.05, function() keyrelease(0x20) end)
	end
	local view = Workspace.CurrentCamera.ViewportSize
	click(view.X * 0.93, view.Y * 0.45)
end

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
		setStatus("กำลังดิ้นหลุดจากกุญแจมือ")
		pcall(Struggle.press, bar)
	end
end))

AddConn(LocalPlayer:GetAttributeChangedSignal("CuffTugRole"):Connect(function()
	if LocalPlayer:GetAttribute("CuffTugRole") then StopWalk() end
end))
AddConn(LocalPlayer:GetAttributeChangedSignal("CuffTugResult"):Connect(function()
	local result = LocalPlayer:GetAttribute("CuffTugResult")
	if result == "thief" then setStatus("ดิ้นหลุดสำเร็จ") elseif result == "officer" then setStatus("ดิ้นไม่หลุด ถูกจับกุม") end
end))

local Warp = { Busy = false, Cancel = false }
do
	local ALT, FLY_SPEED, HOP, HOP_REST = 60, 45, 400, 10

	Warp.POINTS = {
		{ group = "หมู่บ้านและท่าเรือ", icon = "ship", list = {
			{ name = "แพของฉัน", home = true },
			{ name = "ตลาดปลา (หมู่บ้าน)", land = Vector3.new(-24, 6, -30) },
			{ name = "ตลาดปลา (ท่าเรือ 2)", land = Vector3.new(394, 6, -25) },
			{ name = "ท่าเรือ 2", land = Vector3.new(433, 6, -8), water = Vector3.new(463, 0, -20) },
			{ name = "ปั๊มน้ำมันท่าเรือ", land = Vector3.new(443, 6, -22) },
		} },
		{ group = "ร้านค้าและบริการ", icon = "store", list = {
			{ name = "ย่านร้านค้า", land = Vector3.new(83, 10, 612) },
			{ name = "ร้านเหยื่อ", land = Vector3.new(-45, 10, 540) },
			{ name = "ปั๊มน้ำมันรถ", land = Vector3.new(-179, 10, 606) },
			{ name = "อู่มอเตอร์ไซค์", land = Vector3.new(-333, 10, 488) },
			{ name = "ร้านเรือ", land = Vector3.new(-307, 6, 412) },
			{ name = "สถานีตำรวจ", land = Vector3.new(300, 10, 532) },
		} },
		{ group = "สวนและงาน", icon = "tractor", list = {
			{ name = "สวนยาง (โต๊ะรับงาน)", land = Vector3.new(352, 10, 642) },
			{ name = "สวนทุเรียน", land = Vector3.new(280, 10, 1000) },
			{ name = "สวนปาล์ม", land = Vector3.new(-25, 10, 836) },
			{ name = "สวนมะพร้าว", land = Vector3.new(-169, 10, 691) },
		} },
		{ group = "เกาะและทะเล (ข้ามน้ำ มีความเสี่ยงสูงกว่าบนฝั่ง)", icon = "waves", list = {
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

	local function flyTo(dest)
		local _, hum, hrp = Char()
		if not hum then return false, "ไม่พบตัวละคร" end
		if hum.SeatPart then return false, "กรุณาลุกจากที่นั่งก่อน หรือเปลี่ยนเป็นโหมดยานพาหนะ" end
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
					if pulls > 4 then why = "เซิร์ฟเวอร์ดึงตำแหน่งกลับหลายครั้ง" return false end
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

	local function myRide()
		local _, hum = Char()
		local seat = hum and hum.SeatPart
		local folder = Workspace:FindFirstChild("Vehicles")
		if not (seat and folder and seat:IsDescendantOf(folder)) then return nil, "ขึ้นรถหรือเรือก่อน" end
		if not seat:IsA("VehicleSeat") then return nil, "ต้องนั่งที่คนขับ (ที่นั่งผู้โดยสารไม่รองรับการเคลื่อนย้าย)" end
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
				if flatDist(now, spot) > 25 then return false, "เซิร์ฟเวอร์ดึงตำแหน่งกลับ" end
			end
			if last then return true end
			say("เคลื่อนย้ายต่อ เหลืออีก " .. math.floor(flatDist(ride.model:GetPivot().Position, goal)) .. " studs")
			local rest = os.clock()
			while os.clock() - rest < HOP_REST - 3 do
				if not alive() then return false, "หยุดแล้ว" end
				task.wait(0.2)
			end
		end
		return false, "เกินจำนวนช่วงที่กำหนด"
	end

	function Warp.go(point)
		if Warp.Busy then say("กำลังเคลื่อนย้ายอยู่ กรุณากด \"หยุดการเคลื่อนย้าย\" ก่อน") return end
		if Hub.Toggles.AutoFish or Hub.Toggles.AutoDurian or Hub.Toggles.AutoIsland or Hub.Toggles.AutoTap then
			say("ปิดระบบอัตโนมัติก่อนเคลื่อนย้าย") return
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
			say("กำลังเดินทางไป" .. point.name)
			local ran, ok, why = pcall(byVehicle and rideTo or flyTo, goal)
			Warp.Busy = false
			if not ran then say("การเคลื่อนย้ายผิดพลาด: " .. tostring(ok))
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


local ROD_NAMES = { "คันขวด", "คันไม้ไผ่", "คันรอก", "คันรอกแดง", "คันรอกทอง" }
local BOAT_NAMES = { "เรือพีท", "เรือหัวโทง", "เรืออวนลาก" }

local function comma(n)
	local s = tostring(math.floor(math.abs(tonumber(n) or 0)))
	local k
	repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return ((tonumber(n) or 0) < 0 and "-" or "") .. s
end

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

local function ApplyFastMini()
	pcall(function()
		local job = require(Shared:WaitForChild("Config"):WaitForChild("RubberJob"))
		genv.KrakenTapAutoSeconds = genv.KrakenTapAutoSeconds or job.MINI.autoSeconds
		job.MINI.autoSeconds = (Hub.Running and Hub.Toggles.FastMini) and 1.0 or genv.KrakenTapAutoSeconds
	end)
end

local Library

function Hub.Unload()
	if not Hub.Running then return end
	Hub.Running = false
	Hub.Toggles.AutoFish = false
	Hub.Toggles.AutoTap = false
	Hub.Toggles.AutoDurian = false
	Hub.Toggles.AutoIsland = false
	task.spawn(ApplyFastMini)
	Warp.stop()
	Island.release()
	StopWalk()
	pcall(BoatBoost.restore)
	pcall(BikeBoost.restore)
	pcall(TurnBoost.restore)
	if Hub.ClearBridge then pcall(Hub.ClearBridge) end
	if Hub.ClearFloor then pcall(Hub.ClearFloor) end
	if Hub.ClearWaterPad then pcall(Hub.ClearWaterPad) end
	if Hub.SeedGui then pcall(function() Hub.SeedGui:Destroy() end) Hub.SeedGui = nil end
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	Hub.Conns = {}
	if genv.KrakenKhonTai == Hub then genv.KrakenKhonTai = nil end
end

-- ===== สองภาษา / Bilingual (ไทย • English) =====
-- เปลี่ยนภาษาได้ที่ ตั้งค่า > ภาษา ของ RVX Hub: เมนู ป้ายสถานะ และแจ้งเตือนจะอัปเดตทันที
-- Switch the language in RVX Hub settings: menus, status text and notifications update instantly.
local I18N = {}
local function L(th, en) return { th = th, en = en } end

function I18N.isEn()
	local ok, lang = pcall(function() return Library.Rvx.lang end)
	return ok and lang == "en"
end

I18N.ROD = { "Bottle rod", "Bamboo rod", "Reel rod", "Red reel rod", "Gold reel rod" }
I18N.BOAT = { "Pete boat", "Longtail boat", "Trawler" }

I18N.EXACT = {
	["พร้อมใช้งาน"] = "Ready",
	["หยุด"] = "Stopped",
	["หยุดแล้ว"] = "Stopped",
	["ถึงแล้ว"] = "Arrived",
	["เรือติด"] = "Boat stuck",
	["หมดเวลา"] = "Timed out",
	["หยุดพักสั้น ๆ"] = "Taking a short break",
}

I18N.PATTERNS = {
	{ "^เว้นช่องผูกปลา: แก้เชือก (.-) %(([%d%.]+) กก%.%)$", "Freeing a tie slot: untying %1 (%2 kg)" },
	{ "^เว้นช่องผูกปลา: ปล่อย (.-) %(([%d%.]+) กก%.%) ลงทะเล$", "Freeing a tie slot: releasing %1 (%2 kg) into the sea" },
	{ "^ไม่สามารถแก้เชือกเพื่อเว้นช่องได้: (.*)$", "Could not untie to free a slot: %1" },
	{ "^กำลังกดปุ่มหยิบสายน้ำมัน (%[.+%])$", "Pressing the fuel hose button %1" },
	{ "^กำลังกดปุ่มเติมน้ำมัน (%[.+%])$", "Pressing the refuel button %1" },
	{ "^กำลังกดปุ่มเริ่มเติมน้ำมัน (%[.+%])$", "Pressing refuel to start %1" },
	{ "^กำลังกดปุ่มหยุดเติมน้ำมัน (%[.+%])$", "Pressing refuel to stop %1" },
	{ "^เงินหมดระหว่างเติม ได้น้ำมัน ([%d%.]+) ลิตร$", "Ran out of money while refueling, got %1 L" },
	{ "^เทปลาลงกระชังแล้ว (%d+) ตัว$", "Poured %1 fish into the cage" },
	{ "^คัดปลาเสร็จสิ้น (%d+) ตัว$", "Culling finished: %1 fish" },
	{ "^กรีดแล้ว (%d+) ต้น$", "Tapped %1 trees" },
	{ "^เติมน้ำมันแล้ว ([%d%.]+) ลิตร$", "Refueled %1 L" },
	{ "^น้ำมันเหลือ ([%d%.]+) ลิตร %(ต้องมี (%d+)%) — เติมก่อน$", "Only %1 L of fuel left (need %2) — refuel first" },
	{ "^กำลังลองหยิบสายน้ำมันอีกครั้ง %((%d+)/4%)$", "Trying to grab the fuel hose again (%1/4)" },
	{ "^กำลังปล่อยปลามูลค่าต่ำ (.-) %((%d+) บาท%)$", "Releasing low-value fish %1 (%2 THB)" },
	{ "^ปล่อยปลามูลค่าต่ำลงทะเลแล้ว (.-) %((%d+) บาท%) • รวม (%d+)$", "Released low-value fish into the sea: %1 (%2 THB) • total %3" },
	{ "^ถึง (.+) แล้ว$", "Arrived at %1" },
	{ "^ไป (.-) ไม่สำเร็จ", "Failed to go to %1" },
	{ "^กำลังเดินทางไป(.+)$", "Traveling to %1" },
	{ "^กำลังขับเรือไป(.+)$", "Sailing to %1" },
	{ "^กำลังเข้าเทียบท่า %(ครั้งที่ (%d+)%)$", "Docking (attempt %1)" },
	{ "^เก็บทุเรียนแล้ว %(สอยรวม (%d+)%)$", "Durian collected (total picked %1)" },
	{ "^จับปลาได้: (.*)$", "Caught: %1" },
	{ "^ลาออกจากงาน (.-) ก่อนถึงจะสอยได้$", "Quit the job %1 before you can pick" },
}

I18N.FRAGMENTS = {
	{ "เงินไม่พอเติมน้ำมัน — หาเงินก่อนแล้วเปิดใหม่", "Not enough money to refuel — earn some first, then turn it on again" },
	{ "ถังน้ำมันเต็มอยู่แล้ว", "Fuel tank is already full" },
	{ "ปลาตัวนี้เล็กกว่าปลาที่ผูกอยู่ ปล่อยลงทะเลเพื่อตกต่อ", "This fish is smaller than the tied ones, releasing it to keep fishing" },
	{ "ไม่พบเส้นทางเดิน กรุณาเคลื่อนตัวออกจากจุดที่ติดด้วยตนเอง แล้วเปิดใช้งานอีกครั้ง", "No walking path found. Move out of the stuck spot yourself, then turn it on again" },
	{ "ถือปลาค้างอยู่ (ถังเต็มหรือปลามีขนาดใหญ่) กรุณาเปิดระบบขายอัตโนมัติ", "Holding a fish (bucket full or fish too large). Please turn on Auto Sell" },
	{ "ถังและกระชังไม่สามารถรับปลาตัวนี้ได้ กรุณาขับเรือกลับไปขาย", "The bucket and cages cannot hold this fish. Please sail back to sell" },
	{ "ต้องนั่งที่คนขับ (ที่นั่งผู้โดยสารไม่รองรับการเคลื่อนย้าย)", "You must sit in the driver seat (passenger seats cannot be used to travel)" },
	{ "กำลังเคลื่อนย้ายอยู่ กรุณากด \"หยุดการเคลื่อนย้าย\" ก่อน", "Already travelling. Press \"Stop travelling\" first" },
	{ "กรุณาลุกจากที่นั่งก่อน หรือเปลี่ยนเป็นโหมดยานพาหนะ", "Please leave the seat first, or switch to vehicle mode" },
	{ "แบกลังอยู่กลางทะเล — วางลังลงเรือก่อนแล้วเปิดใหม่", "Carrying a crate at sea — put the crate on the boat first, then turn it on again" },
	{ "กรีดครบทุกต้นแล้ว กำลังรอต้นยางพร้อมกรีดอีกครั้ง", "All trees tapped, waiting for trees to be ready again" },
	{ "กำลังรอให้คนเฝ้าสวนและสุนัขออกห่างจากต้นทุเรียน", "Waiting for the guards and dogs to move away from the durian tree" },
	{ "รับคำสั่งแล้ว กำลังรอให้รอบตกปลาปัจจุบันสิ้นสุด", "Command received, waiting for the current fishing round to finish" },
	{ "ถูกจับเข้าเรือนจำ — หยุดการเก็บทุเรียนอัตโนมัติ", "Jailed — auto durian picking stopped" },
	{ "ยังแบกลังอยู่ (มีปลาที่ขายไม่ได้) — จัดการเองก่อน", "Still carrying a crate (fish that cannot be sold) — handle it yourself first" },
	{ "เกาะและทะเล (ข้ามน้ำ มีความเสี่ยงสูงกว่าบนฝั่ง)", "Islands & Sea (crossing water, riskier than on land)" },
	{ "กระชังเต็มหรือไม่สามารถอ่านข้อมูลกระชังได้", "Cages are full or cage data cannot be read" },
	{ "ตะกร้าเต็มแล้ว — เอาไปขายที่เกาะผู้รับซื้อ", "Basket full — sell it at the buyer island" },
	{ "เติมน้ำมันไม่เข้า (เงินไม่พอ?) — เช็คที่ปั๊ม", "Refueling failed (not enough money?) — check at the station" },
	{ "จุดนี้ไปแบบตัวเปล่าไม่ได้ (เป็นจุดกลางน้ำ)", "This point cannot be reached on foot (it is in the middle of the water)" },
	{ "หยิบสายน้ำมันไม่ได้ — เติมเองแล้วเปิดใหม่", "Cannot grab the fuel hose — refuel yourself, then turn it on again" },
	{ "กดเติมน้ำมันไม่ได้ — เติมเองแล้วเปิดใหม่", "Cannot start refueling — refuel yourself, then turn it on again" },
	{ "กำลังไปเติมน้ำมันที่เรือ", "Going to the boat to refuel" },
	{ "กำลังขับเรือไปจอดที่ท่าใกล้ร้านรับซื้อ", "Sailing to the pier near the fish buyer" },
	{ "จอดที่ท่าใกล้ร้านรับซื้อไม่สำเร็จ", "Could not dock at the pier near the fish buyer" },
	{ "ที่ผูกปลาบนเรือเต็ม กำลังขับกลับไปขาย", "The boat's fish rack is full, sailing back to sell" },
	{ "ที่ผูกปลาเต็มและขึ้นเรือไม่ได้ ปล่อยปลาตัวนี้ลงทะเลเพื่อกลับไปขาย", "Fish rack full and cannot board, releasing this fish into the sea to head back and sell" },
	{ "ถือปลาใหญ่ค้างและที่ผูกเต็ม — ปล่อยปลาหรือขับเรือกลับเองแล้วเปิดใหม่", "Stuck holding a big fish with a full rack — release it or sail back yourself, then turn it on again" },
	{ "ไม่สามารถผ่านมินิเกมได้ ปล่อยปลาตัวนี้", "Could not pass the minigame, releasing this fish" },
	{ "ไม่สามารถเทปลาลงกระชังได้ (อยู่นอกระยะ)", "Cannot pour fish into the cage (out of range)" },
	{ "ไม่พบพื้นจอดรถ (มอไซค์ข้ามน้ำไกลไม่ได้)", "No ground to park on (a motorbike cannot cross far water)" },
	{ "มีปลาค้างอยู่ในมือ ต้องนำไปขายที่ตลาด", "Holding a fish that must be sold at the market" },
	{ "ยังไม่สามารถขึ้นเรือได้ กำลังลองใหม่", "Cannot board the boat yet, retrying" },
	{ "น้ำมันใกล้หมด กำลังขับไปเติมที่ปั๊ม", "Fuel is low, driving to the gas station" },
	{ "เซิร์ฟเวอร์ดึงตำแหน่งกลับหลายครั้ง", "The server pulled the position back several times" },
	{ "ไม่ได้อยู่บนเรือแล้ว — หยุดโหมดเกาะ", "No longer on the boat — island mode stopped" },
	{ "ยกเลิกงานกรีดยางก่อนไปเก็บทุเรียน", "Canceling the tapping job before collecting durians" },
	{ "ยกลังปลาไม่ได้ — ยกเองแล้วเปิดใหม่", "Cannot lift the fish crate — lift it yourself, then turn it on again" },
	{ "พื้นปลายทางยังไม่โหลด จึงย้อนกลับ", "The destination ground has not loaded, so going back" },
	{ "กำลังแก้เชือกปลาขนาดใหญ่ข้างเรือ", "Untying the large fish beside the boat" },
	{ "ยังไม่ถึงตลาดปลา กำลังเดินทางต่อ", "Not at the fish market yet, continuing" },
	{ "ปิดระบบอัตโนมัติก่อนเคลื่อนย้าย", "Turn off the automatic systems before travelling" },
	{ "จุดนี้ใช้ยานพาหนะคันนี้ไปไม่ได้", "This point cannot be reached with this vehicle" },
	{ "น้ำมันใกล้หมด กำลังเดินทางกลับ", "Fuel is low, heading back" },
	{ "พักตามเพดานจำนวนปลาต่อชั่วโมง", "Resting to stay under the hourly fish cap" },
	{ "ไม่พบเรือของคุณ (เรียกเรือก่อน)", "Your boat was not found (summon the boat first)" },
	{ "ถังเต็ม กรุณาขับเรือกลับไปขาย", "Bucket full. Please sail back to sell" },
	{ "ไม่สามารถเดินทางไปตลาดปลาได้", "cannot travel to the fish market" },
	{ "กำลังนำทุเรียนไปใส่ตะกร้ารถ", "Carrying the durian to the cart basket" },
	{ "กำลังเทปลาจากถังลงลังบนเรือ", "Pouring fish from the bucket into the boat crate" },
	{ "ไม่สามารถใส่ปลาลงกระชังได้", "Cannot put the fish in the cage" },
	{ "ไม่สามารถเทปลาลงกระชังได้", "Cannot pour fish into the cage" },
	{ "ไม่สามารถรับงานกรีดยางได้", "Cannot take the tapping job" },
	{ "กำลังเดินไปขายปลาที่แพปลา", "Walking to the fish raft to sell" },
	{ "กำลังเก็บปลาขึ้นลังบนเรือ", "Storing fish in the boat crate" },
	{ "เซิร์ฟเวอร์ดึงตำแหน่งกลับ", "The server pulled the position back" },
	{ "กำลังเดินไปเทปลาลงกระชัง", "Walking to pour fish into the cage" },
	{ "กำลังเดินไปรับงานกรีดยาง", "Walking to pick up the tapping job" },
	{ "กำลังเดินไปยังต้นทุเรียน", "Walking to the durian tree" },
	{ "กำลังยกลังปลาขึ้นจากเรือ", "Lifting the fish crate off the boat" },
	{ "กำลังดิ้นหลุดจากกุญแจมือ", "Struggling out of the handcuffs" },
	{ "ไม่พบผิวน้ำว่างสำหรับจอด", "No free water surface to park on" },
	{ "ไม่มีไม้สอยทุเรียน (Durian Pole)", "No Durian Pole" },
	{ "กำลังเดินไปยังจุดตกปลา", "Walking to the fishing spot" },
	{ "กำลังเดินกลับไปจุดที่ยืนตกปลา", "Walking back to your fishing position" },
	{ "ไม่สามารถกรีดต้นนี้ได้", "Cannot tap this tree" },
	{ "ไม่สามารถสอยทุเรียนได้", "Cannot pick the durian" },
	{ "ไม่พบฝาถังน้ำมันบนเรือ", "Fuel cap not found on the boat" },
	{ "ไม่พบหลักผูกเรือหน้าแพ", "Mooring post in front of the raft not found" },
	{ "ไม่พบจุดเทปลาลงกระชัง", "Cage pour spot not found" },
	{ "ไม่พบคันเบ็ดในกระเป๋า", "No fishing rod in the backpack" },
	{ "ไม่พบจุดรับงานกรีดยาง", "Rubber tapping job spot not found" },
	{ "ไปปั๊มน้ำมันไม่สำเร็จ", "Failed to reach the gas station" },
	{ "ขึ้นท่าปั๊มน้ำมันไม่สำเร็จ", "Could not climb onto the fuel pier" },
	{ "ตกน้ำ กำลังว่ายกลับขึ้นเรือ", "Fell in the water, swimming back to the boat" },
	{ "รับรางวัลเวลาเล่นแล้ว", "Playtime reward claimed" },
	{ "เกินจำนวนช่วงที่กำหนด", "Exceeded the allowed number of steps" },
	{ "การเคลื่อนย้ายผิดพลาด", "Travel error" },
	{ "ดิ้นไม่หลุด ถูกจับกุม", "Failed to escape, arrested" },
	{ "กำลังเดินไปยังต้นยาง", "Walking to the rubber tree" },
	{ "ไม่สามารถแก้เชือกได้", "Cannot untie the rope" },
	{ "ถือของอยู่ คนสวนใกล้", "Carrying fruit, gardener nearby" },
	{ "ไม่สามารถโยนเบ็ดได้", "Cannot cast the line" },
	{ "กำลังเดินไปขึ้นเรือ", "Walking to the boat" },
	{ "ไม่สามารถเทลงลังได้", "Cannot pour into the crate" },
	{ "รับรางวัลรายวันแล้ว", "Daily reward claimed" },
	{ "ตัวละครเปลี่ยนสถานะ", "Character state changed" },
	{ "กำลังเดินไปตลาดปลา", "Walking to the fish market" },
	{ "ไม่สามารถเก็บผลได้", "Cannot pick up the fruit" },
	{ "ไม่ได้นั่งที่คนขับ", "Not in the driver seat" },
	{ "จอดไม่ติดเกิน 10 วินาที ขึ้นท่าเลย", "Docking took over 10 seconds, jumping ashore" },
	{ "เข้าเทียบไม่สำเร็จ", "Docking failed" },
	{ "กำลังหยิบสายน้ำมัน", "Grabbing the fuel hose" },
	{ "กำลังขับเรือกลับแพ", "Sailing back to the raft" },
	{ "ยังไม่ได้เลือกเกาะ", "No island selected" },
	{ "ขึ้นรถหรือเรือก่อน", "Get in a car or boat first" },
	{ "หมู่บ้านและท่าเรือ", "Village & Harbor" },
	{ "นำปลาใส่กระชังที่", "Putting fish in cage" },
	{ "กำลังรอปลากินเบ็ด", "Waiting for a bite" },
	{ "ไม่สามารถยกลังได้", "Cannot lift the crate" },
	{ "ให้อาหารกระชังที่", "Fed cage" },
	{ "ลุกจากที่นั่งแล้ว", "Left the seat" },
	{ "ปั๊มน้ำมันท่าเรือ", "Harbor gas station" },
	{ "สวนยาง (โต๊ะรับงาน)", "Rubber plantation (job desk)" },
	{ "ตวัดคันไม่สำเร็จ", "Hook set failed" },
	{ "คนสวนหันมาทางนี้", "Gardener is facing this way" },
	{ "ไม่พบผลที่ตกพื้น", "No fallen fruit found" },
	{ "ร้านค้าและบริการ", "Shops & Services" },
	{ "ตลาดปลา (หมู่บ้าน)", "Fish market (village)" },
	{ "เกาะรับซื้อผลไม้", "Fruit buyer island" },
	{ "ตลาดปลา (ท่าเรือ 2)", "Fish market (Harbor 2)" },
	{ "คัดปลาไม่สำเร็จ", "Culling failed" },
	{ "ใส่ตะกร้าไม่ได้", "Cannot put in the basket" },
	{ "กำลังสอยทุเรียน", "Picking the durian" },
	{ "ไม่พบเรือของคุณ", "Your boat was not found" },
	{ "กำลังเติมน้ำมัน", "Refueling" },
	{ "ไปเกาะไม่สำเร็จ", "Failed to reach the island" },
	{ "กลับแพไม่สำเร็จ", "Failed to return to the raft" },
	{ "เกาะหิน (จอดเรือ)", "Rock Island (boat mooring)" },
	{ "ปลาหลุดจากเบ็ด", "The fish got away" },
	{ "ขึ้นเรือไม่ได้", "Cannot board the boat" },
	{ "ดิ้นหลุดสำเร็จ", "Escaped successfully" },
	{ "อู่มอเตอร์ไซค์", "Motorbike garage" },
	{ "กรีดไม่สำเร็จ", "Tapping failed" },
	{ "ใส่ตะกร้าแล้ว", "Put in the basket" },
	{ "รับรางวัลเควส", "Quest reward claimed" },
	{ "อัปเกรดแพแล้ว", "Raft upgraded" },
	{ "ขายไม่สำเร็จ", "Sale failed" },
	{ "ไม่พบตลาดปลา", "Fish market not found" },
	{ "กำลังโยนเบ็ด", "Casting the line" },
	{ "กำลังกรีดยาง", "Tapping rubber" },
	{ "คนสวนตื่นตัว", "Gardener is alert" },
	{ "สอยไม่สำเร็จ", "Picking failed" },
	{ "ไม่พบตัวละคร", "Character not found" },
	{ "ปั๊มน้ำมันรถ", "Car gas station" },
	{ "กำลังดึงปลา", "Reeling in the fish" },
	{ "กำลังหลบหนี", "Fleeing" },
	{ "ไปไม่สำเร็จ", "Failed to go" },
	{ "ย่านร้านค้า", "Shopping district" },
	{ "จุติสำเร็จ", "Rebirth successful" },
	{ "ร้านเหยื่อ", "Bait shop" },
	{ "สถานีตำรวจ", "Police station" },
	{ "สวนทุเรียน", "Durian orchard" },
	{ "สวนมะพร้าว", "Coconut plantation" },
	{ "ขายสำเร็จ", "Sold successfully" },
	{ "ตำรวจใกล้", "Police nearby" },
	{ "คนสวนใกล้", "Gardener nearby" },
	{ "สวนและงาน", "Orchards & Jobs" },
	{ "เกาะตาปูน", "Koh Tapun" },
	{ "หยุดแล้ว", "stopped" },
	{ "แพของฉัน", "My raft" },
	{ "ร้านเรือ", "Boat shop" },
	{ "สวนปาล์ม", "Palm plantation" },
	{ "ทะเลเปิด", "Open sea" },
	{ "ท่าเรือ 2", "Harbor 2" },
	{ "หมาใกล้", "Dog nearby" },
	{ "ถึงแล้ว", "arrived" },
	{ "เรือติด", "boat stuck" },
	{ "หมดเวลา", "timed out" },
	{ "เกาะหิน", "Rock Island" },
	{ " • รวม ", " • total " },
	{ "หยุด", "stopped" },
}
table.sort(I18N.FRAGMENTS, function(a, b) return #a[1] > #b[1] end)

-- แปลข้อความสถานะที่ระบบสร้างขึ้น (ไทย -> อังกฤษ) ส่วนที่เป็นตัวเลข/ชื่อจากเกมจะคงเดิม
function I18N.toEn(text)
	text = tostring(text)
	local exact = I18N.EXACT[text]
	if exact then return exact end
	for _, p in ipairs(I18N.PATTERNS) do text = text:gsub(p[1], p[2]) end
	for _, f in ipairs(I18N.FRAGMENTS) do
		local from, to = text:find(f[1], 1, true)
		while from do
			text = text:sub(1, from - 1) .. f[2] .. text:sub(to + 1)
			from, to = text:find(f[1], from + #f[2], true)
		end
	end
	return text
end

-- ข้อความตามภาษาปัจจุบัน (รับได้ทั้ง string และ { th, en })
function I18N.text(v)
	if type(v) == "table" then
		if I18N.isEn() then return v.en or v.th or "" end
		return v.th or v.en or ""
	end
	v = tostring(v)
	return I18N.isEn() and I18N.toEn(v) or v
end

-- สร้างข้อความสองภาษาจากข้อความไทยที่ระบบสร้างขึ้น (ใช้กับแจ้งเตือน)
function I18N.bi(v)
	if type(v) == "table" then return v end
	v = tostring(v)
	return { th = v, en = I18N.toEn(v) }
end

local mkCompat = rvx.loadRemote("rvxcompat.lua")
Library = mkCompat({
	ConfigFile = "KrakenHub_RVX.json",
	Subtitle = { en = "Kraken Hub", th = "คนใต้เนทีฟ" },
	Hub = rvx,
	Window = RVXWindow,
})
Library:OnUnload(Hub.Unload)

local Window = Library.Window

local function Notify(text)
	Library:Notify(L("คนใต้เนทีฟ", "Kraken Hub"), I18N.bi(text), 3.5)
end

Warp.notify = function(text) Library:Notify(L("การเคลื่อนย้าย", "Travel"), I18N.bi(text), 3) end

local function Idle()
	StopWalk()
	setStatus("พร้อมใช้งาน")
end

-- ===== จำสถานะสวิตช์ข้ามการเข้าเกมใหม่ =====
local Persist = { file = "KrakenHub_Toggles.json", data = {}, ready = false }

do
	local okR, raw = pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(Persist.file) then
			return readfile(Persist.file)
		end
	end)
	if okR and type(raw) == "string" and HttpService then
		local okD, tbl = pcall(function() return HttpService:JSONDecode(raw) end)
		if okD and type(tbl) == "table" then Persist.data = tbl end
	end
end

function Persist.save()
	if not Persist.ready or type(writefile) ~= "function" or not HttpService then return end
	local out = {}
	for key, v in pairs(Hub.Toggles) do
		if v == true then out[key] = true end
	end
	pcall(function() writefile(Persist.file, HttpService:JSONEncode(out)) end)
end

function Persist.restore()
	for key, want in pairs(Persist.data) do
		if want == true and Hub.Toggles[key] ~= nil then
			local opt = Library.Options and Library.Options["Tgl" .. key]
			if opt then
				pcall(function() opt:SetValue(true) end)
				-- บางระบบอาจไม่เรียก callback ตอน SetValue ให้ยืนยันค่าอีกครั้ง
				if Hub.Toggles[key] ~= true then Hub.Toggles[key] = true end
			end
		end
	end
	Persist.ready = true
	Persist.save()
end

local function Bind(key, after)
	return function(v)
		Hub.Toggles[key] = v == true
		if after then after(v == true) end
		Persist.save()
	end
end

local function Setting(key, after)
	return function(v)
		Hub.Settings[key] = v
		if after then after(v) end
	end
end

local function Toggle(box, key, text, desc, after)
	return box:AddToggle("Tgl" .. key, {
		Text = text,
		Description = desc,
		Default = Hub.Toggles[key] == true,
		Callback = Bind(key, after),
	})
end

local function Slider(box, id, key, text, min, max, step, after)
	return box:AddSlider(id, {
		Text = text,
		Default = Hub.Settings[key],
		Min = min,
		Max = max,
		Step = step,
		Rounding = 0,
		Callback = Setting(key, after),
	})
end

-- ชื่อไอคอนทั้งหมดอ้างอิงจากชุดไอคอนของ rvxui.lua (ICON_INDEX)
local ICON = {
	TabHome = "bar-chart", TabFish = "fish", TabSell = "coins", TabReward = "gift",
	TabOrchard = "trees", TabWarp = "map", TabEsp = "eye", TabSettings = "settings", TabVehicle = "car",

	BoxStats = "wallet", BoxGear = "backpack",
	BoxFish = "fish", BoxIsland = "ship",
	BoxSell = "coins", BoxCage = "package-open",
	BoxReward = "gift", BoxUpgrade = "trending-up",
	BoxTap = "droplets", BoxDurian = "citrus",
	BoxWarpMode = "navigation",
	BoxEsp = "scan-eye",
	BoxGeneral = "sliders", BoxVehicle = "car",
}

Window:AddTabSection(L("หน้าแรก", "Home"))

local TabHome = Window:AddTab(L("หลัก", "Main"), ICON.TabHome)
local BoxStats = TabHome:AddLeftGroupbox(L("สถิติ", "Stats"), ICON.BoxStats)
local LblMoney = BoxStats:AddLabel(L("เงิน: -", "Money: -"))
local LblStatus = BoxStats:AddLabel(L("สถานะ: -", "Status: -"))
local LblEarn = BoxStats:AddLabel(L("รายได้: -", "Income: -"))
local LblRounds = BoxStats:AddLabel(L("รอบ: -", "Rounds: -"))
local BoxGear = TabHome:AddRightGroupbox(L("คลัง", "Inventory"), ICON.BoxGear)
local LblBoat = BoxGear:AddLabel(L("เรือ: -", "Boat: -"))
local LblGear = BoxGear:AddLabel(L("คันเบ็ด: -", "Rod: -"))
local LblBucket = BoxGear:AddLabel(L("ถังปลา: -", "Fish bucket: -"))

BoxStats:AddButton({
	Text = L("ปิดทั้งหมด", "Turn Off All"),
	Func = function()
		for key in pairs(Hub.Toggles) do
			local opt = Library.Options["Tgl" .. key]
			if opt then opt:SetValue(false) end
		end
		Idle()
		Notify(L("ปิดการทำงานทุกระบบแล้ว", "All systems turned off"))
	end,
})

local function refreshDashboard()
	local en = I18N.isEn()
	local s = Hub.Stats
	local perMin = farm.seconds >= 30 and farm.earned / farm.seconds * 60 or 0
	LblMoney:SetText(string.format(en and "Money: ฿%s  (฿%s/min • ฿%s/hr)" or "เงิน: ฿%s  (฿%s/นาที • ฿%s/ชม.)", comma(LocalPlayer:GetAttribute("Money")), comma(perMin), comma(perMin * 60)))
	if farming() then
		LblStatus:SetText((en and "Status: ● " or "สถานะ: ● ") .. I18N.text(Hub.Status))
	else
		LblStatus:SetText(en and "Status: idle" or "สถานะ: ไม่ได้ใช้งาน")
	end

	local rounds = s.Caught + (s.Tapped or 0) + (s.Durian or 0)
	local mins = math.floor(farm.seconds / 60)
	local timeText
	if mins >= 60 then
		timeText = string.format(en and "%dh %dm" or "%d ชม. %d นาที", mins // 60, mins % 60)
	else
		timeText = mins .. (en and " min" or " นาที")
	end
	LblEarn:SetText(string.format(en and "Income: ฿%s • avg ฿%s/round" or "รายได้: ฿%s • เฉลี่ย ฿%s/รอบ", comma(farm.earned), comma(rounds > 0 and farm.earned / rounds or 0)))
	LblRounds:SetText(string.format(en and "Rounds: %s • time %s • lost %d • fish/hr %d/%d" or "รอบ: %s • เวลา %s • หลุด %d • ปลา/ชม. %d/%d", comma(rounds), timeText, s.Lost, #Hub.CatchTimes, Hub.Settings.MaxPerHour))

	local vehicles = Workspace:FindFirstChild("Vehicles")
	local m = vehicles and vehicles:FindFirstChild("Boat_" .. LocalPlayer.UserId)
	local level = tonumber((m and m:GetAttribute("BoatLevel")) or LocalPlayer:GetAttribute("BoatLevel")) or 0
	local fuel = m and tonumber(m:GetAttribute("Fuel"))
	local tank = m and tonumber(m:GetAttribute("FuelCapacity"))
	local boatNames = en and I18N.BOAT or BOAT_NAMES
	local boatText = boatNames[level] or (en and "No boat yet" or "ยังไม่มีเรือ")
	if m then
		boatText = string.format(en and "%s Lv.%d • fuel %s/%s L • crate on boat %s/%s" or "%s Lv.%d • น้ำมัน %s/%s ล. • ลังบนเรือ %s/%s", boatText, level,
			fuel and string.format("%.1f", fuel) or "?", tostring(tank or "?"),
			tostring(m:GetAttribute("CrateFish") or 0), tostring(m:GetAttribute("CrateCap") or "?"))
	elseif level > 0 then
		boatText = boatText .. " Lv." .. level .. (en and " • boat not summoned yet" or " • ยังไม่ได้เรียกเรือออกมา")
	end
	LblBoat:SetText((en and "Boat: " or "เรือ: ") .. boatText)

	local rod = BestRod()
	local rodLevel = rod and tonumber(rod:GetAttribute("RodLevel")) or 0
	local raft = tonumber(LocalPlayer:GetAttribute("RaftLevel"))
	local stars = math.clamp(math.floor(tonumber(LocalPlayer:GetAttribute("WantedStars")) or 0), 0, 5)
	local rodNames = en and I18N.ROD or ROD_NAMES
	LblGear:SetText(string.format(en and "Rod: %s • Raft: %s • Wanted: %s" or "คันเบ็ด: %s • แพ: %s • หมายจับ: %s",
		rodNames[rodLevel] or (rod and rod.Name) or "-", raft and ("Lv." .. raft) or "-",
		stars > 0 and string.rep("★", stars) or (en and "None" or "ไม่มี")))

	local _, n, cap = BucketFull()
	LblBucket:SetText(string.format(en and "Fish bucket: %d/%d" or "ถังปลา: %d/%d", n, cap))
end

task.spawn(function()
	local last = os.clock()
	while Hub.Running do
		local now = os.clock()
		pcall(function() if farming() then farm.seconds += now - last end end)
		last = now
		pcall(refreshDashboard)
		task.wait(IS_TOUCH and 1 or 0.5)
	end
end)

Window:AddTabSection(L("ฟาร์ม", "Farm"))

local TabFish = Window:AddTab(L("ตกปลา", "Fishing"), ICON.TabFish)
-- ลำดับกลุ่มในแท็บตกปลา: ไอส์แลนด์ออโต้อยู่บน ตกปลาอยู่ล่าง (กลุ่มเรียงตามลำดับที่สร้าง)
local BoxIsland = TabFish:AddLeftGroupbox(L("ไอส์แลนด์ออโต้", "Auto Island"), ICON.BoxIsland)
local BoxCull = TabFish:AddLeftGroupbox(L("คัดปลา", "Cull Fish"), ICON.BoxFish)
local BoxFish = TabFish:AddLeftGroupbox(L("ตกปลา", "Fishing"), ICON.BoxFish)

Toggle(BoxFish, "AutoFish", L("ตกปลาออโต้", "Auto Fish"), L("โยนเบ็ด ตวัดคัน และดึงปลาอย่างสมบูรณ์ทุกครั้ง (หน่วงเวลาแบบสุ่ม) • ปิดตัวเลือกด้านล่างเพื่อให้เดินไปจุดตกปลาของแพก่อน", "Casts, sets the hook and reels in the fish every time (randomized delays) • turn off the option below to walk to the raft fishing spot first"), function(v)
	if not v then Idle() end
end)
Toggle(BoxFish, "FishAnywhere", L("ตกตรงที่ยืน", "Fish Where I Stand"), L("ตกปลาตรงตำแหน่งที่ยืนอยู่ ไม่ต้องเดินไปจุดตกปลา • ถ้าไปขายปลาจะเดินกลับมาที่เดิมเอง • ต้องหันหน้าไปทางน้ำ (ถ้าไม่มีน้ำจะลองหมุนทิศให้)", "Fishes from wherever you stand, no walking to the spot • walks back after selling • face the water (rotates the cast if there is none)"))

BoxFish:AddSlider("SldReactMin", {
	Text = L("ตวัดเร็วสุด (ms)", "Hook Delay Min (ms)"), Min = 200, Max = 1000, Rounding = 0, Default = math.floor(Hub.Settings.ReactMin * 1000),
	Callback = function(v)
		Hub.Settings.ReactMin = v / 1000
		if Hub.Settings.ReactMax < Hub.Settings.ReactMin + 0.2 then Hub.Settings.ReactMax = Hub.Settings.ReactMin + 0.2 end
	end,
})
BoxFish:AddSlider("SldReactMax", {
	Text = L("ตวัดช้าสุด (ms)", "Hook Delay Max (ms)"), Min = 500, Max = 1800, Rounding = 0, Default = math.floor(Hub.Settings.ReactMax * 1000),
	Callback = function(v) Hub.Settings.ReactMax = math.max(v / 1000, Hub.Settings.ReactMin + 0.2) end,
})
Slider(BoxFish, "SldMaxPerHour", "MaxPerHour", L("จำกัดปลาต่อชม. (เกมเตือนที่ 450)", "Fish Limit / Hour (game warns at 450)"), 60, 420, 10)
Slider(BoxFish, "SldBreakChance", "BreakChance", L("โอกาสพัก (%)", "Break Chance (%)"), 0, 30, 1)


do
	local ISLAND_CHOICES = {
		{ id = "KohTapu", th = "เกาะตาปูน (รายได้สูงสุด • ระยะทางไกล ใช้น้ำมันมาก)", en = "Koh Tapun (highest income • far away, uses lots of fuel)" },
		{ id = "RockIsland", th = "เกาะหิน (ใกล้ท่าเรือ)", en = "Rock Island (near the harbor)" },
		{ id = "OpenSea", th = "ทะเลเปิด", en = "Open sea" },
		{ id = "DeepSea", th = "[ทดลอง] ทะเลลึก (ปลาฉลาม/ปลาใหญ่ • ต้องใช้เรือ Lv2 ขึ้นไป)", en = "[Beta] Deep sea (sharks / big fish • needs Lv2+ boat)" },
		{ id = "FarDeep", th = "[ทดลอง] ทะเลลึกไกล (ไกลสุด • ต้องใช้เรือ Lv3)", en = "[Beta] Far deep sea (farthest • needs Lv3 boat)" },
		{ id = "BestSea", th = "อัตโนมัติ (เลือกตามเรือ • Lv2/Lv3 เป็นโหมดทดลอง)", en = "Auto (by your boat • Lv2/Lv3 are beta)" },
	}
	local function isChoice(v)
		for _, c in ipairs(ISLAND_CHOICES) do
			if c.id == v then return true end
		end
		return false
	end
	local islandDefault = isChoice(Hub.Settings.Island) and Hub.Settings.Island or ISLAND_CHOICES[1].id
	-- ค่าที่เคยบันทึกไว้แต่เรือตอนนี้ไปไม่ถึง: กลับไปใช้เกาะตาปูน (ค่าเริ่มต้นเดิม)
	if not seaAllowed(islandDefault) then islandDefault = "KohTapu" end

	local DdIsland
	DdIsland = BoxIsland:AddDropdown("DdIsland", {
		Text = L("เลือกเกาะ (เรือต้องจอดที่ท่า)", "Island (boat must be docked)"),
		Values = ISLAND_CHOICES,
		Default = islandDefault,
		Callback = function(v)
			if not isChoice(v) then return end
			if not seaAllowed(v) then
				local info = ISLANDS[v]
				Notify(L(string.format("เรือ Lv%d เลือก%sไม่ได้ ต้องใช้เรือ Lv%d ขึ้นไป", boatLevel(), info.name, info.minLv),
					string.format("Lv%d boat can't pick this — needs Lv%d+", boatLevel(), info.minLv)))
				local back = seaAllowed(Hub.Settings.Island) and Hub.Settings.Island or "KohTapu"
				Hub.Settings.Island = back
				if DdIsland then task.defer(function() DdIsland:SetValue(back) end) end
				return
			end
			Hub.Settings.Island = v
			local picked = ISLANDS[v]
			if DdIsland and picked and picked.beta then
				Notify(L(picked.name .. " เป็นโหมดทดลอง พิกัดยังอยู่ระหว่างทดสอบ ควรเฝ้าดูรอบแรก", "Beta zone — coordinates still being tested, watch the first run"))
			end
		end,
	})
	-- ค่าที่เคยบันทึกไว้เป็นข้อความไทยของเวอร์ชันก่อน ให้แปลงเป็นรหัสเกาะ
	if DdIsland and not isChoice(DdIsland.Value) then
		local old = tostring(DdIsland.Value)
		local mapped = islandDefault
		for _, c in ipairs(ISLAND_CHOICES) do
			if c.th == old then mapped = c.id end
		end
		DdIsland:SetValue(mapped)
	end
end

Toggle(BoxIsland, "AutoIsland", L("ไอส์แลนด์ออโต้", "Auto Island"), L("ตกปลาที่เกาะ เทปลาลงลังเมื่อถังเต็ม กลับไปขายเมื่อเต็มทั้งสองส่วน เติมน้ำมัน แล้วเริ่มรอบใหม่", "Fishes at the island, pours fish into the crate when the bucket is full, returns to sell when both are full, refuels, then starts a new round"), function(v)
	TurnBoost.sync()
	Island.reset()
	if not v then
		Island.release()
		Idle()
	end
end)
Toggle(BoxIsland, "SellAtPier", L("ขายที่ท่า", "Sell at Pier"), L("จอดเรือที่ท่าน้ำมันใกล้ร้านรับซื้อแล้วเดินไปขาย ประหยัดเวลากว่ากลับแพ • ใช้ร่วมกับไอส์แลนด์ออโต้", "Docks at the fuel pier near the fish buyer and walks over to sell, faster than returning to the raft • Use with Auto Island"))

local BoxFuel = BoxIsland
Toggle(BoxFuel, "AutoRefuel", L("เติมน้ำมันออโต้", "Auto Refuel"), L("ใช้ร่วมกับไอส์แลนด์ออโต้ • มีค่าน้ำมันตามจริง", "Use with Auto Island • fuel costs real money"))
Slider(BoxFuel, "SldRefuelAt", "RefuelAt", L("เติมเมื่อต่ำกว่า (ลิตร)", "Refuel Below (L)"), 4, 18, 1)

Toggle(BoxCull, "DropCheap", L("คัดปลาราคาถูก", "Cull Cheap Fish"), L("ใช้ได้ทุกโหมด: ไอส์แลนด์ออโต้ ตกปลาออโต้ และตกเอง • ปล่อยปลาราคาต่ำกว่าที่ตั้งไว้ • ปลาหายากและปลากลายพันธุ์จะถูกเก็บไว้เสมอ", "Works in every mode: Auto Island, Auto Fish and manual fishing • releases fish below the set price • rare and mutated fish are always kept"))

BoxCull:AddInput("InpKeepPrice", {
	Text = L("ต่ำกว่า (บาท)", "Cull Below (THB)"),
	Placeholder = L("ตัวอย่าง: 150", "e.g. 150"),
	Default = tostring(Hub.Settings.KeepPrice),
	Numeric = true,
	Callback = function(text)
		local v = tonumber((tostring(text or ""):gsub("[,%s]", "")))
		if not v or v < 0 then return end
		Hub.Settings.KeepPrice = math.floor(v)
		table.clear(Cull.keptIds)
		table.clear(Cull.judged)
	end,
})

Toggle(BoxCull, "CullTied", L("คัดปลาที่ผูกข้างเรือ", "Cull Tied Fish"), L("ใช้ร่วมกับไอส์แลนด์ออโต้ • แก้เชือกปลาที่ผูกข้างเรือทีละตัวเพื่อดูราคา ถ้าต่ำกว่าที่ตั้งไว้จะปล่อยลงทะเล ไม่งั้นผูกกลับ • ปลากลายพันธุ์จะถูกเก็บไว้เสมอ", "Use with Auto Island • unties each tied fish to check its price, releases it if below the set price, otherwise ties it back • mutated fish are always kept"))

Toggle(BoxCull, "SwapTied", L("สลับปลาผูกที่ถูกกว่า", "Swap Cheaper Tied Fish"), L("เมื่อที่ผูกเต็ม จะกดปุ่มสลับของเกม", "When the rack is full, presses the game's swap button"))

BoxCull:AddInput("InpTiedPrice", {
	Text = L("ปลาผูก: ปล่อยต่ำกว่า (บาท)", "Tied: Cull Below (THB)"),
	Placeholder = L("ตัวอย่าง: 500", "e.g. 500"),
	Default = tostring(Hub.Settings.TiedKeepPrice),
	Numeric = true,
	Callback = function(text)
		local v = tonumber((tostring(text or ""):gsub("[,%s]", "")))
		if not v or v < 0 then return end
		Hub.Settings.TiedKeepPrice = math.floor(v)
		Hub.TiedJudged = nil
	end,
})

BoxCull:AddButton({
	Text = L("คัดทันที", "Cull Now"),
	Func = function()
		Cull.request = true
		setStatus("รับคำสั่งแล้ว กำลังรอให้รอบตกปลาปัจจุบันสิ้นสุด")
	end,
})

local TabSell = Window:AddTab(L("ขาย", "Sell"), ICON.TabSell)
local BoxSell = TabSell:AddLeftGroupbox(L("ขายและกระชัง", "Sell & Cages"), ICON.BoxSell)

Toggle(BoxSell, "AutoSell", L("ขายออโต้", "Auto Sell"), L("เดินไปยังพ่อค้าปลาที่ใกล้ที่สุด ขายปลาทั้งถัง แล้วกลับสู่จุดตกปลา", "Walks to the nearest fish seller, sells the whole bucket, then returns to the fishing spot"))
Slider(BoxSell, "SldSellAt", "SellAt", L("ขายเมื่อมี (ตัว • 0 = เต็ม)", "Sell At (fish • 0 = full)"), 0, 12, 1)

BoxSell:AddButton({
	Text = L("ขายทันที", "Sell Now"),
	Func = function()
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

local BoxCage = BoxSell
Toggle(BoxCage, "CageMode", L("โหมดกระชัง", "Cage Mode"), L("เมื่อถังเต็ม ระบบจะนำปลาไปใส่กระชังบนแพ และไปขายเมื่อกระชังเต็ม", "When the bucket is full, fish are put in the cages on the raft and sold when the cages are full"))
Toggle(BoxCage, "AutoFeed", L("ให้อาหารออโต้", "Auto Feed"), L("ให้อาหารแก่กระชังที่มีปลาทุก ๆ ประมาณ 90 วินาที", "Feeds cages that contain fish about every 90 seconds"))

local TabReward = Window:AddTab(L("รางวัล", "Rewards"), ICON.TabReward)
local BoxReward = TabReward:AddLeftGroupbox(L("รางวัลและอัปเกรด", "Rewards"), ICON.BoxReward)

Toggle(BoxReward, "AutoClaim", L("รับรางวัลออโต้", "Auto Claim"), L("รางวัลรายวัน รางวัลเวลาเล่น และเควส ตรวจสอบทุก 60 วินาที", "Daily, playtime and quest rewards, checked every 60 seconds"))

local BoxUpgrade = BoxReward
Toggle(BoxUpgrade, "AutoUpgradeRaft", L("อัปเกรดแพออโต้", "Auto Upgrade Raft"), L("อัปเกรดทันทีเมื่อเงื่อนไขครบและมีเงินเพียงพอ", "Upgrades as soon as the requirements are met and you have enough money"))
BoxUpgrade:AddSlider("SldUpgradeReserve", {
	Text = L("เงินสำรอง (บาท)", "Keep Money (THB)"), Default = Hub.Settings.UpgradeReserve, Min = 0, Max = 50000, Step = 500, Rounding = 0,
	Callback = Setting("UpgradeReserve"),
})
Toggle(BoxUpgrade, "AutoRebirth", L("จุติออโต้ [เสี่ยง]", "Auto Rebirth [Risky]"), L("จุติทันทีเมื่อครบเงื่อนไข สิ่งของที่ยังไม่ขายและปลาในกระชังจะสูญหาย", "Rebirths as soon as the requirements are met; unsold items and fish in the cages will be lost"))

local TabOrchard = Window:AddTab(L("งาน", "Jobs"), ICON.TabOrchard)
local BoxTap = TabOrchard:AddLeftGroupbox(L("งาน", "Jobs"), ICON.BoxTap)
Toggle(BoxTap, "AutoTap", L("กรีดยางออโต้", "Auto Tap"), L("รับงานกรีดยางและเดินกรีดทีละต้นโดยอัตโนมัติ", "Takes the tapping job and taps tree by tree automatically"), function(v)
	if not v then Idle() end
end)

local BoxDurian = BoxTap
Slider(BoxDurian, "SldGuardDist", "GuardDist", L("ระยะห่างคนเฝ้า (studs)", "Guard Distance (studs)"), 50, 130, 1)

local BoxBoost = BoxTap
Toggle(BoxBoost, "FastMini", L("มินิเกมเร็ว", "Fast Minigame"), L("ใช้กับการกรีดยางและการสอยทุเรียน", "Applies to rubber tapping and durian picking"), function()
	Hub.TapSlow = nil
	task.spawn(ApplyFastMini)
end)

-- ===== ซื้อเมล็ดผักสวนครัวออโต้ (เลือกจากไอคอน) =====
-- remote: GardenAction:InvokeServer("MenuBuy", <plantId>, 1)  (ได้จาก SeedDump)
local Seeds = { picked = {}, file = "KrakenHub_Seeds.json", bought = 0, last = "-", failed = {} }

pcall(function() Seeds.cfg = require(Shared.Config.Garden) end)

Seeds.th = {
	SpringOnion = "ต้นหอม", MorningGlory = "ผักบุ้ง", BirdChili = "พริกขี้หนู", HolyBasil = "กะเพรา",
	Galangal = "ข่า", Lemongrass = "ตะไคร้", ThaiEggplant = "มะเขือเปราะ", Pennywort = "บัวบก",
	Turmeric = "ขมิ้นชัน", PeaEggplant = "มะเขือพวง", WildBetel = "ใบชะพลู", VegFern = "ผักกูด",
	Liang = "ผักเหลียง", Pahom = "ใบพาโหม", TorchGinger = "ดาหลา",
}
Seeds.tier = {
	Common = Color3.fromRGB(235, 235, 235), Uncommon = Color3.fromRGB(90, 190, 100),
	Rare = Color3.fromRGB(80, 140, 230), Epic = Color3.fromRGB(165, 110, 235), Legendary = Color3.fromRGB(245, 190, 60),
}

function Seeds.name(id)
	if Seeds.th[id] then return Seeds.th[id] end
	return (tostring(id):gsub("(%l)(%u)", "%1 %2"))
end

function Seeds.list()
	local out = {}
	if type(Seeds.cfg) == "table" and type(Seeds.cfg.PLANTS) == "table" then
		for _, p in ipairs(Seeds.cfg.PLANTS) do
			if type(p) == "table" and p.id and (tonumber(p.seed) or 0) > 0 and not p.pack then out[#out + 1] = p end
		end
		table.sort(out, function(a, b) return (a.order or 0) < (b.order or 0) end)
	end
	return out
end

function Seeds.count()
	local n = 0
	for _ in pairs(Seeds.picked) do n += 1 end
	return n
end

function Seeds.save()
	if type(writefile) ~= "function" or not HttpService then return end
	local ids = {}
	for id in pairs(Seeds.picked) do ids[#ids + 1] = id end
	pcall(function() writefile(Seeds.file, HttpService:JSONEncode(ids)) end)
end

do
	local okR, raw = pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(Seeds.file) then return readfile(Seeds.file) end
	end)
	if okR and type(raw) == "string" and HttpService then
		local okD, ids = pcall(function() return HttpService:JSONDecode(raw) end)
		if okD and type(ids) == "table" then
			for _, id in ipairs(ids) do if type(id) == "string" then Seeds.picked[id] = true end end
		end
	end
end

function Seeds.money() return tonumber(LocalPlayer:GetAttribute("Money")) or 0 end

-- ซื้อ 1 ชิ้น: สำเร็จเมื่อเซิร์ฟเวอร์ตอบ ok หรือเงินลดลงจริง
function Seeds.buyOnce(id)
	local m0 = Seeds.money()
	local res = Invoke("GardenAction", "MenuBuy", id, 1)
	if type(res) == "table" and res.key == "TOO_FAST" then return false, "fast" end
	local ok = type(res) == "table" and res.ok == true
	local t0 = os.clock()
	while not ok and os.clock() - t0 < 0.5 do
		if Seeds.money() < m0 then ok = true break end
		task.wait(0.1)
	end
	if ok then return true end
	if res == nil then return false, "ไม่มีการตอบกลับ" end
	if type(res) == "table" then return false, tostring(res.key or res.msg or res.reason or res.error or "ถูกปฏิเสธ") end
	return false, tostring(res)
end

task.spawn(function()
	local cool = {}
	while Hub.Running do
		if Hub.Toggles.AutoSeed and Seeds.count() > 0 then
			for _, p in ipairs(Seeds.list()) do
				if not (Hub.Running and Hub.Toggles.AutoSeed) then break end
				local id = p.id
				if Seeds.picked[id] and os.clock() >= (cool[id] or 0) then
					local n = 0
					while n < 40 and Hub.Running and Hub.Toggles.AutoSeed and Seeds.picked[id] do
						local ok, why = Seeds.buyOnce(id)
						if ok then
							n += 1
							Seeds.bought += 1
							Seeds.last = Seeds.name(id)
							task.wait(0.25)
						elseif why == "fast" then
							task.wait(0.6)
						else
							-- หมดสต็อก/เงินไม่พอ/เต็มช่อง: พักชนิดนี้ไว้ก่อน แล้วลองใหม่รอบถัดไป
							cool[id] = os.clock() + 30
							Seeds.failed[id] = why
							break
						end
					end
					if n > 0 then Seeds.failed[id] = nil end
				end
			end
		end
		task.wait(2)
	end
end)

local gardenTabsBefore = type(RVXWindow) == "table" and type(RVXWindow.tabs) == "table" and #RVXWindow.tabs or nil
local TabGarden = Window:AddTab(L("สวนผัก", "Garden"), "sprout")
local BoxSeed = TabGarden:AddLeftGroupbox(L("ซื้อเมล็ดผักสวนครัว", "Garden Seeds"), "sprout")
Toggle(BoxSeed, "AutoSeed", L("ซื้อเมล็ดออโต้", "Auto Buy Seeds"), L("ซื้อเมล็ดที่เลือกไว้ทุกครั้งที่ร้านมีของ (เลือกเมล็ดก่อน)", "Buys the selected seeds whenever the shop has stock (pick seeds first)"))
-- ตัวสำรอง: ดรอปดาวน์เลือกหลายตัว (ใช้เมื่อสร้างตารางไอคอนไม่ได้)
function Seeds.buildDropdown()
	local labels, byLabel, order = {}, {}, Seeds.list()
	for _, p in ipairs(order) do
		local label = string.format("%s • %s", Seeds.name(p.id), tostring(p.seed))
		labels[#labels + 1] = label
		byLabel[label] = p.id
	end
	local DdSeeds
	local ready, saved = false, {}
	for id in pairs(Seeds.picked) do saved[id] = true end
	local function fromValue(v)
		local picked = {}
		if type(v) == "table" then
			for k, val in pairs(v) do
				local label
				if type(k) == "number" then label = val elseif val == true then label = k end
				if type(label) == "string" and byLabel[label] then picked[byLabel[label]] = true end
			end
		elseif type(v) == "string" and byLabel[v] then
			picked[byLabel[v]] = true
		end
		return picked
	end
	DdSeeds = BoxSeed:AddDropdown("DdSeeds", {
		Text = L("เมล็ดที่จะซื้อ", "Seeds to buy"),
		Values = labels,
		Multi = true,
		Callback = function(v)
			if not ready then return end -- ข้ามตอนสร้าง/คืนค่า ไม่ให้ค่าที่บันทึกไว้ถูกล้าง
			Seeds.picked = fromValue(v)
			Seeds.save()
		end,
	})
	-- คืนค่าที่เลือกไว้ครั้งก่อน
	task.defer(function()
		local want = {}
		for label, id in pairs(byLabel) do if saved[id] then want[label] = true end end
		if next(want) and DdSeeds then pcall(function() DdSeeds:SetValue(want) end) end
		task.wait(0.3)
		Seeds.picked = saved
		ready = true
	end)
end

-- เลือกเมล็ดเป็นตารางไอคอน วาดในการ์ด Section ของ RVX ด้วย Sec:Custom (อยู่ในแท็บสวนผักเลย)
-- หาแท็บ RVX ตัวจริง (ตัวที่มีเมธอด Section) จากวัตถุที่มี ไม่พึ่งชื่อฟิลด์ที่เดาไว้
function Seeds.findRawTab()
	local getUp = (type(debug) == "table" and debug.getupvalues) or getupvalues
	local seen, tabs = {}, {}
	local function isTab(v)
		local ok, res = pcall(function()
			return type(v.secs) == "table" and type(v.cols) == "table" and type(v.Section) == "function" and type(v.win) == "table"
		end)
		return ok and res
	end
	local function walk(v, d)
		local tv = type(v)
		if (tv ~= "table" and tv ~= "function") or d > 5 or seen[v] then return end
		seen[v] = true
		if tv == "table" then
			if isTab(v) then tabs[#tabs + 1] = v return end
			pcall(function() for _, x in next, v do walk(x, d + 1) end end)
			local mt = getmetatable(v)
			if type(mt) == "table" and type(mt.__index) == "table" then walk(mt.__index, d + 1) end
		elseif type(getUp) == "function" then
			local ok, ups = pcall(getUp, v)
			if ok and type(ups) == "table" then for _, x in pairs(ups) do walk(x, d + 1) end end
		end
	end
	for _, root in ipairs({ TabGarden, BoxSeed, Window, RVXWindow, Library }) do walk(root, 0) end
	for _, t in ipairs(tabs) do
		local okN, nm = pcall(function() return t.win:T(t.rec.name) end)
		if okN and (nm == "สวนผัก" or nm == "Garden") then return t, t.win end
	end
	return nil, nil, #tabs
end

-- หาไอคอนเหรียญของเกม: ดูรูปเล็ก ๆ ที่อยู่ข้างตัวเลขราคา/เงิน (เช่น 50, 1,500, 169K) แล้วเลือกรูปที่เจอบ่อยสุด
function Seeds.findCoin()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local seedSheet = type(Seeds.cfg) == "table" and type(Seeds.cfg.SEED_ICONS) == "table" and Seeds.cfg.SEED_ICONS.IMAGE or nil
	local votes, info, order = {}, {}, {}
	local function isNum(t) return type(t) == "string" and t:match("^%s*[%d,%.]+%s*[KkMmBb]?%s*$") ~= nil end
	local okAll, all = pcall(function() return pg:GetDescendants() end)
	if not okAll then return nil end
	for _, d in ipairs(all) do
		if d:IsA("ImageLabel") and d.Image ~= "" and d.Image ~= seedSheet and d.AbsoluteSize.X > 0 and d.AbsoluteSize.X <= 48 then
			local par = d.Parent
			local near = false
			for _ = 1, 2 do
				if not par then break end
				for _, sib in ipairs(par:GetChildren()) do
					if sib:IsA("TextLabel") and isNum(sib.Text) then near = true break end
				end
				if near then break end
				par = par.Parent
			end
			if near then
				local key = d.Image .. "|" .. tostring(d.ImageRectOffset) .. "|" .. tostring(d.ImageRectSize)
				if not votes[key] then
					votes[key] = 0
					order[#order + 1] = key
					local rect
					if d.ImageRectSize.X > 0 then
						rect = { d.ImageRectOffset.X, d.ImageRectOffset.Y, d.ImageRectSize.X, d.ImageRectSize.Y }
					end
					info[key] = { image = d.Image, rect = rect }
				end
				votes[key] += 1
			end
		end
	end
	local best, bn = nil, 0
	for _, key in ipairs(order) do
		if votes[key] > bn then best, bn = key, votes[key] end
	end
	return best and info[best] or nil
end

-- หา Section ตัวจริงของกล่อง (ตัวที่มี holder + rows) เพื่อวางตัวเลือกในการ์ดเดียวกับสวิตช์
function Seeds.findRawSec(root)
	local getUp = (type(debug) == "table" and debug.getupvalues) or getupvalues
	local seen, found = {}, nil
	local function isSec(v)
		local ok, res = pcall(function()
			return typeof(v.holder) == "Instance" and type(v.rows) == "table" and type(v.IconGrid) == "function"
		end)
		return ok and res
	end
	local function walk(v, d)
		if found then return end
		local tv = type(v)
		if (tv ~= "table" and tv ~= "function") or d > 5 or seen[v] then return end
		seen[v] = true
		if tv == "table" then
			if isSec(v) then found = v return end
			pcall(function() for _, x in next, v do walk(x, d + 1) if found then return end end end)
			local mt = getmetatable(v)
			if type(mt) == "table" and type(mt.__index) == "table" then walk(mt.__index, d + 1) end
		elseif type(getUp) == "function" then
			local ok, ups = pcall(getUp, v)
			if ok and type(ups) == "table" then for _, x in pairs(ups) do walk(x, d + 1) if found then return end end end
		end
	end
	walk(root, 0)
	return found
end

-- ข้อมูลไว้ตรวจเวลารูปเมล็ดมีพื้นหลัง: อ่านคุณสมบัติของรูปเมล็ดในหน้าร้านจริงของเกม (พิมพ์ผ่าน warn ครั้งเดียว)
function Seeds.dumpIcon()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local sheet = type(Seeds.cfg) == "table" and type(Seeds.cfg.SEED_ICONS) == "table" and Seeds.cfg.SEED_ICONS.IMAGE or nil
	if not (pg and sheet) then return end
	for _, d in ipairs(pg:GetDescendants()) do
		if d:IsA("ImageLabel") and d.Image == sheet then
			local kids = {}
			for _, c in ipairs(d:GetChildren()) do kids[#kids + 1] = c.ClassName end
			local par = d.Parent
			warn(string.format("[KrakenHub] รูปเมล็ดในเกม: color=%s imgT=%s bgT=%s scale=%s kids=[%s] parent=%s(bg=%s bgT=%s)",
				tostring(d.ImageColor3), tostring(d.ImageTransparency), tostring(d.BackgroundTransparency), tostring(d.ScaleType),
				table.concat(kids, ","), par and par.ClassName or "?", par and tostring(par.BackgroundColor3) or "?", par and tostring(par.BackgroundTransparency) or "?"))
			return
		end
	end
end

function Seeds.keys(v)
	local out = {}
	if type(v) == "table" then
		for k in pairs(v) do out[#out + 1] = tostring(k) end
		table.sort(out)
	end
	return type(v) .. "{" .. table.concat(out, ",") .. "}"
end

function Seeds.buildGrid()
	local rawSec = Seeds.findRawSec(BoxSeed)
	local tab, win, nfound, rec
	if not rawSec then
		tab, win, nfound = Seeds.findRawTab()
		if not tab then
			error("ไม่พบแท็บ RVX ตัวจริง (เจอแท็บอื่น " .. tostring(nfound or 0) .. " แท็บ) | RVXWindow=" .. Seeds.keys(RVXWindow)
				.. " | TabGarden=" .. Seeds.keys(TabGarden) .. " | BoxSeed=" .. Seeds.keys(BoxSeed))
		end
		rec = { tab = tab }
	else
		win = rawSec.win
	end
	local list = Seeds.list()
	if #list == 0 then error("ไม่มีรายการเมล็ด") end
	local icons = type(Seeds.cfg) == "table" and Seeds.cfg.SEED_ICONS

	local sec = rawSec or rec.tab:Section(L("เลือกเมล็ดที่จะซื้อ", "Pick seeds to buy"))
	if type(sec.IconGrid) == "function" then
		local ops, ids = {}, {}
		for _, p in ipairs(list) do
			local r = icons and icons.RECT and icons.RECT[p.id]
			ops[#ops + 1] = {
				id = p.id, title = Seeds.name(p.id), sub = tostring(p.seed), subColor = Color3.fromRGB(220, 160, 30),
				color = Seeds.tier[p.tier] or Seeds.tier.Common,
				image = (icons and icons.IMAGE and type(r) == "table") and icons.IMAGE or nil,
				rect = type(r) == "table" and { r[1], r[2], r[3], r[4] } or nil,
			}
		end
		for id in pairs(Seeds.picked) do ids[#ids + 1] = id end
		local grid = sec:IconGrid({
			Name = L("เมล็ดที่จะซื้อ", "Seeds to buy"), Options = ops, Multi = true, Default = ids,
			Placeholder = L("ยังไม่เลือกเมล็ด กดเพื่อเลือก", "No seeds selected, tap to pick"),
			Callback = function(v)
				Seeds.picked = {}
				for _, id in ipairs(v) do Seeds.picked[id] = true end
				Seeds.save()
			end,
		})
		function Seeds.repaint()
			local v = {}
			for id in pairs(Seeds.picked) do v[#v + 1] = id end
			grid:Set(v, true)
		end
		Seeds.gridOk = true
		Seeds.hasToolbar = true
		-- ไอคอนเหรียญข้างราคา: ดึงจากรูปที่เกมใช้อยู่จริง (ถ้าร้านยังไม่เปิดจะลองใหม่ทุก 3 วินาที นานสุด 2 นาที)
		task.spawn(function()
			for _ = 1, 40 do
				if not Hub.Running then return end
				local coin = Seeds.findCoin()
				if coin then pcall(function() grid:SetSubIcon(coin) end) pcall(Seeds.dumpIcon) return end
				task.wait(3)
			end
		end)
		return
	end
	local f = sec:Custom(10, true)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.new(1, 0, 0, 0)

	local bg = f.BackgroundColor3
	local light = (0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B) > 0.55
	local txt = light and Color3.fromRGB(28, 28, 32) or Color3.new(1, 1, 1)
	local cellBg = bg:Lerp(txt, 0.08)

	local hold = Instance.new("Frame")
	hold.BackgroundTransparency = 1
	hold.Size = UDim2.new(1, 0, 0, 0)
	hold.AutomaticSize = Enum.AutomaticSize.Y
	hold.Parent = f
	local lay = Instance.new("UIGridLayout")
	lay.CellSize = UDim2.fromOffset(66, 88)
	lay.CellPadding = UDim2.fromOffset(6, 6)
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = hold
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = hold

	local paints = {}
	for i, p in ipairs(list) do
		local id = p.id
		local col = Seeds.tier[p.tier] or Seeds.tier.Common
		local cell = Instance.new("TextButton")
		cell.LayoutOrder = i
		cell.Text = ""
		cell.AutoButtonColor = false
		cell.BackgroundColor3 = cellBg
		cell.Parent = hold
		Instance.new("UICorner", cell).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", cell)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromOffset(52, 52)
		img.Position = UDim2.new(0.5, -26, 0, 4)
		img.BackgroundTransparency = 1
		img.Parent = cell
		local r = icons and icons.RECT and icons.RECT[id]
		if icons and icons.IMAGE and type(r) == "table" then
			img.Image = icons.IMAGE
			img.ImageRectOffset = Vector2.new(r[1], r[2])
			img.ImageRectSize = Vector2.new(r[3], r[4])
		else
			-- ไม่มีรูปของเมล็ดนี้ในคอนฟิก: โชว์ตัวอักษรแรกแทน ไม่ให้ช่องว่างเปล่า
			local ph = Instance.new("TextLabel")
			ph.Size = UDim2.fromScale(1, 1)
			ph.BackgroundTransparency = 1
			ph.Font = Enum.Font.SourceSansBold
			ph.TextSize = 26
			ph.TextColor3 = col
			ph.Text = string.upper(string.sub(tostring(id), 1, 1))
			ph.Parent = img
		end

		local nm = Instance.new("TextLabel")
		nm.Size = UDim2.new(1, -4, 0, 16)
		nm.Position = UDim2.fromOffset(2, 56)
		nm.BackgroundTransparency = 1
		nm.Font = Enum.Font.SourceSansBold
		nm.TextSize = 14
		nm.TextColor3 = txt
		nm.TextTruncate = Enum.TextTruncate.AtEnd
		nm.Text = Seeds.name(id)
		nm.Parent = cell

		local pr = Instance.new("TextLabel")
		pr.Size = UDim2.new(1, -4, 0, 14)
		pr.Position = UDim2.fromOffset(2, 72)
		pr.BackgroundTransparency = 1
		pr.Font = Enum.Font.SourceSans
		pr.TextSize = 13
		pr.TextColor3 = Color3.fromRGB(220, 160, 30)
		pr.Text = tostring(p.seed)
		pr.Parent = cell

		local tick = Instance.new("TextLabel")
		tick.Size = UDim2.fromOffset(18, 18)
		tick.Position = UDim2.new(1, -20, 0, 2)
		tick.Text = "✓"
		tick.Font = Enum.Font.SourceSansBold
		tick.TextSize = 14
		tick.TextColor3 = Color3.new(1, 1, 1)
		tick.Parent = cell
		Instance.new("UICorner", tick).CornerRadius = UDim.new(1, 0)

		paints[#paints + 1] = function()
			local on = Seeds.picked[id] == true
			local accent = type(win.accent) == "userdata" and win.accent or Color3.fromRGB(70, 200, 110)
			stroke.Color = on and accent or col
			stroke.Thickness = on and 3 or 1.5
			tick.BackgroundColor3 = accent
			tick.Visible = on
		end
		cell.MouseButton1Click:Connect(function()
			if Seeds.picked[id] then Seeds.picked[id] = nil else Seeds.picked[id] = true end
			Seeds.save()
			Seeds.repaint()
		end)
	end
	function Seeds.repaint() for _, fn in ipairs(paints) do fn() end end
	Seeds.repaint()
	Seeds.gridOk = true
end

do
	local ok, err = pcall(Seeds.buildGrid)
	if not ok then
		warn("[KrakenHub] ตารางไอคอนเมล็ดสร้างไม่ได้ ใช้ดรอปดาวน์แทน: " .. tostring(err))
		Seeds.buildDropdown()
	elseif not Seeds.hasToolbar then
		BoxSeed:AddButton({
			Text = L("เลือกเมล็ดทั้งหมด", "Select All"),
			Func = function()
				for _, p in ipairs(Seeds.list()) do Seeds.picked[p.id] = true end
				Seeds.save() Seeds.repaint()
			end,
		})
		BoxSeed:AddButton({
			Text = L("ล้างที่เลือก", "Clear"),
			Func = function()
				Seeds.picked = {}
				Seeds.save() Seeds.repaint()
			end,
		})
	end
end
local LblSeed = BoxSeed:AddLabel(L("เมล็ด: -", "Seeds: -"))
task.spawn(function()
	while Hub.Running do
		local en = I18N.isEn()
		local fails = 0
		for _ in pairs(Seeds.failed) do fails += 1 end
		pcall(function()
			LblSeed:SetText(string.format(en and "Picked %d • bought %d • last: %s" or "เลือก %d ชนิด • ซื้อแล้ว %d • ล่าสุด: %s", Seeds.count(), Seeds.bought, Seeds.last))
		end)
		task.wait(1)
	end
end)

Window:AddTabSection(L("อื่น ๆ", "Misc"))

local TabEsp = Window:AddTab(L("มองเห็น", "Visuals"), ICON.TabEsp)
local BoxEsp = TabEsp:AddLeftGroupbox(L("มองเห็นและเตือน", "Visuals & Alerts"), ICON.BoxEsp)
Toggle(BoxEsp, "EspPolice", L("ตำรวจ", "Police"), L("ตำรวจ NPC และผู้เล่นที่เข้าเวร", "NPC police and on-duty players"), function() Hub.EspSweep() end)
Toggle(BoxEsp, "EspPlayers", L("ผู้เล่น", "Players"), L("สีแดง หมายถึง มีหมายจับ", "Red = has a warrant"), function() Hub.EspSweep() end)
Toggle(BoxEsp, "EspFruit", L("ผลไม้", "Fruit"), L("สีทอง หมายถึง ผลไม้กลายพันธุ์", "Gold = mutated fruit"), function() Hub.EspSweep() end)
Toggle(BoxEsp, "EspTraps", L("กับดักปู", "Crab Traps"), L("สีฟ้า หมายถึง กับดักของคุณ", "Blue = your traps"), function() Hub.EspSweep() end)
Slider(BoxEsp, "SldEspRange", "EspRange", L("ระยะ (studs)", "Range (studs)"), 100, 2000, 50)
local BoxDurian = TabEsp:AddRightGroupbox(L("ทุเรียน", "Durian"), ICON.BoxEsp)
Toggle(BoxDurian, "EspDurian", L("ทุเรียนทุกลูก", "All Durians"), L("แสดงทุกลูกบนต้น • ปกติเทา ทองเหลือง เรนโบว์วนสีรุ้ง", "Every durian on trees • Normal grey, Gold yellow, Rainbow cycles colours"), function() Hub.EspSweep() end)
Toggle(BoxDurian, "EspDurianOnly", L("เฉพาะทอง/เรนโบว์", "Gold/Rainbow Only"), L("เปิดอันเดียวก็ใช้ได้ ไม่ต้องเปิดทุกลูก", "Works on its own"), function() Hub.EspSweep() end)
Toggle(BoxDurian, "EspDurianPlain", L("ปิดสี (ทุกลูกสีขาว)", "Plain White (no colours)"), L("ปกติปิดอยู่ = ทองสีทอง เรนโบว์สีรุ้ง ปกติสีเทา • เปิด = ทุกลูกสีขาว", "Normally off = Gold is gold, Rainbow cycles, Normal is grey • On = every durian white"))
Toggle(BoxDurian, "EspDurianNoLabel", L("ปิดป้าย", "Hide Labels"), L("ซ่อนป้ายชื่อและระยะ เหลือแต่ไฮไลท์สี (มือถือไม่มีไฮไลท์ จึงยังแสดงป้ายอยู่)", "Hides the name/distance text, keeps the coloured highlight (mobile has no highlight, so labels stay)"), function() Hub.EspSweep() end)
local BoxSafety = BoxEsp
Toggle(BoxSafety, "GuardAlert", L("เตือนคนเฝ้า", "Guard Alert"), L("เตือนเมื่อคนเฝ้าสวน สุนัข หรือตำรวจเข้าใกล้ • ใช้ตอนเก็บทุเรียนเอง", "Alerts when a guard, dog or police gets close • for picking durians manually"))
Toggle(BoxSafety, "AutoStruggle", L("ดิ้นกุญแจออโต้", "Auto Escape"), L("เมื่อถูกจับกุม ระบบจะกดในจังหวะที่ตัวชี้อยู่ในช่องสีเขียว", "When arrested, it presses when the pointer is in the green zone"))
Toggle(BoxSafety, "ReleaseIllegal", L("ปล่อยปลาต้องห้าม", "Release Illegal"), L("ป้องกันการถูกตำรวจตรวจพบปลาที่ผิดกฎหมาย", "Prevents the police from finding illegal fish"))

local TabVeh = Window:AddTab(L("ยานพาหนะ", "Vehicle"), ICON.TabVehicle)

local BoxBoat = TabVeh:AddLeftGroupbox(L("เรือ", "Boat"), ICON.BoxIsland)
Toggle(BoxBoat, "BoatBoost", L("เร่งเรือ", "Boat Boost"))
Toggle(BoxBoat, "BoatInstant", L("ออกตัวเต็มสปีด", "Instant Launch"), L("ใช้ร่วมกับเร่งเรือ", "Use with Boat Boost"), function()
	if Hub.Toggles.BoatBoost then pcall(BoatBoost.apply) end
end)
Toggle(BoxBoat, "BoatSlowZone", L("เร่งเขตแพ", "Raft Zone Boost"), L("ปลดข้อจำกัดความเร็วเขตแพ (30 เป็น 40)", "Raises the raft-area speed limit (30 to 40)"))
Toggle(BoxBoat, "BoatSnapTurn", L("เลี้ยวทันที", "Snap Turn"), L("ใช้กับไอส์แลนด์ออโต้และขับตามกล้อง • ความเร็วยังเป็นของเกม • เลี้ยวผ่านพวงมาลัยของเกม", "Used by Auto Island and Camera Steer • speed stays at game speed • turns through the game's own steering"), function() TurnBoost.sync() end)
Toggle(BoxBoat, "BoatCamSteer", L("ขับตามกล้อง", "Camera Steer"), L("กด W แล้วเรือเลี้ยวตามกล้อง A/D เฉียงซ้ายขวา", "Hold W and the boat turns to the camera heading, A/D to strafe"), function() TurnBoost.sync() end)

local BoxGround = TabVeh:AddRightGroupbox(L("เลี้ยวและรถ", "Turning & Car"), ICON.BoxVehicle)
Toggle(BoxGround, "TurnBoost", L("เลี้ยวไว", "Turn Boost"), L("ใช้กับเรือ มอเตอร์ไซค์ และรถ", "Applies to boats, motorbikes and cars"), function() TurnBoost.sync() end)
Slider(BoxGround, "SldTurnPercent", "TurnPercent", L("ความไวเลี้ยว % (100 = ปกติ)", "Turn Rate % (100 = default)"), 100, 250, 5, function() TurnBoost.sync() end)
Toggle(BoxGround, "BikeBoost", L("เร่งรถ", "Car Boost"), nil, function() BikeBoost.sync() end)
Slider(BoxGround, "SldBikeMaxSpeed", "BikeMaxSpeed", L("ความเร็วรถสูงสุด (ปกติ 42)", "Car Max Speed (default 42)"), 42, 80, 1, function() BikeBoost.sync() end)

Window:AddTabSection(L("คอนฟิก", "Config"))

local TabSet = Window:AddTab(L("ตั้งค่า", "Settings"), ICON.TabSettings)
local BoxPlayer = TabSet:AddLeftGroupbox(L("ตั้งค่า", "Settings"), ICON.BoxGeneral)
local BoxSystem = BoxPlayer

Toggle(BoxSystem, "AntiAfk", L("กัน AFK", "Anti-AFK"), L("ป้องกันการถูกเชิญออกจากเกมเมื่อไม่มีการเคลื่อนไหว", "Prevents being kicked from the game when idle"))
Toggle(BoxPlayer, "CarryJump", L("กระโดดขณะแบก", "Carry Jump"), L("กระโดดได้ขณะถือสิ่งของหรือทุเรียน", "Jump while carrying items or durians"))
Toggle(BoxPlayer, "WalkBoost", L("เร่งการเดิน", "Walk Boost"), L("ไม่แก้ค่า WalkSpeed", "Does not modify WalkSpeed"))
Toggle(BoxPlayer, "WalkOnWater", L("เดินบนน้ำ", "Walk on Water"), L("เดินบนผิวน้ำได้ ไม่จม • ตกน้ำแล้วจะดันตัวขึ้นมายืนบนผิวน้ำ • ไม่ชนกับเรือของคุณ", "Walk on the water surface without sinking • pushes you up if you fall in • does not collide with your boat"))
Slider(BoxPlayer, "SldWaterWalkLift", "WaterWalkLift", L("ความสูงเดินบนน้ำ (หน่วย 0.1 • 8 = ลอยเหนือน้ำ 0.8)", "Water Walk Height (0.1 units • 8 = 0.8 above water)"), 0, 30, 1)
Slider(BoxPlayer, "SldBoostSpeed", "BoostSpeed", L("ความเร็วที่เพิ่ม (studs/s • ปลอดภัย ≤ 14)", "Boost Speed (studs/s • safe ≤ 14)"), 2, 16, 1)

BoxSystem:AddButton({
	Text = L("ปิดสคริปต์", "Unload"),
	Func = function() Library:Unload() end,
})

Window:Start()

Library:StartClean()

task.spawn(ApplyFastMini)

-- คืนค่าสวิตช์ที่เปิดไว้ในครั้งก่อน (รอให้ตัวละครและเกมโหลดก่อน)
task.spawn(function()
	task.wait(2)
	if Hub.Running then Persist.restore() end
end)

task.spawn(function()
	local lastWhy, lastAt = nil, 0
	while Hub.Running do
		if Hub.Toggles.GuardAlert and not Hub.Toggles.AutoDurian then
			local ok, bad, why = pcall(Danger)
			if ok and bad then
				if why ~= lastWhy or os.clock() - lastAt > 5 then
					lastWhy, lastAt = why, os.clock()
					Library:Notify(L("คำเตือน", "Warning"), I18N.bi(why), 3, "warn")
				end
			else
				lastWhy = nil
			end
		end
		task.wait(0.3)
	end
end)

Notify(L("โหลดเสร็จสมบูรณ์ ระบบที่เปิดไว้ครั้งก่อนจะถูกเปิดให้อัตโนมัติ", "Loaded successfully. Systems you had on last time will be turned back on automatically."))
end

return Module