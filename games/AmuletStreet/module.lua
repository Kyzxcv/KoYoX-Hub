local Module = {}

function Module.Init(RVXWindow, WindUI)
local genv = (getgenv and getgenv()) or _G

if type(genv.ThanonPhraUnload) == "function" then
    pcall(genv.ThanonPhraUnload)
end

local hub = genv.RVX
if type(hub) ~= "table" or type(hub.loadRemote) ~= "function" then
    error("[RVX Hub] AmuletStreet: ต้องรันผ่าน hub.lua เวอร์ชันล่าสุด")
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local PathfindingService = game:GetService("PathfindingService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart", 20)
local Humanoid = Character:WaitForChild("Humanoid", 20)

local Conns = {}

local function Connect(signal, fn)
    local c = signal:Connect(fn)
    Conns[#Conns + 1] = c
    return c
end

Connect(LocalPlayer.CharacterAdded, function(char)
    Character = char
    HumanoidRootPart = char:WaitForChild("HumanoidRootPart", 20)
    Humanoid = char:WaitForChild("Humanoid", 20)
end)

local ShopRemotes = ReplicatedStorage:WaitForChild("ShopRemotes", 20)
local Act = ShopRemotes:WaitForChild("Act", 15)
local Push = ShopRemotes:WaitForChild("Push", 15)

local function TryRequire(name)
    local module = ReplicatedStorage:WaitForChild(name, 10)
    if not module then return nil end
    local ok, result = pcall(require, module)
    if ok then return result end
    return nil
end

local AmuletLab = TryRequire("AmuletLab")
local ShopMarket = TryRequire("ShopMarket")
local ShopConfig = TryRequire("ShopConfig")

local function IsAmulet100Genuine(spec)
    if type(spec) ~= "table" then return false end
    if type(spec.Spec) == "table" then
        spec = spec.Spec
    end

    if spec.Fake ~= nil then
        return not spec.Fake
    end
    if type(spec.Faults) == "table" and #spec.Faults > 0 then
        return false
    end

    local modelKey = spec.Model
    if not modelKey or not AmuletLab or not AmuletLab.Models then
        return false
    end

    local modelDef = AmuletLab.Models[modelKey]
    if not modelDef then
        return false
    end

    local features = spec.Features or {}

    if features.Variant and AmuletLab.FakeRevisionVariants and AmuletLab.FakeRevisionVariants[features.Variant] then
        return false
    end

    if modelDef.Mesh and features.Variant ~= modelDef.Mesh then
        return false
    end

    for _, chk in ipairs(modelDef.Checks or {}) do
        if chk.Fake and features.Variant == chk.Fake then
            return false
        end
        if chk.Proc and features.Proc == chk.Proc then
            return false
        end
        if chk.Fakes and features[chk.Key] ~= nil then
            for _, fakeVal in ipairs(chk.Fakes) do
                if features[chk.Key] == fakeVal then
                    return false
                end
            end
        end
        if chk.Genuine ~= nil and features[chk.Key] ~= nil and features[chk.Key] ~= chk.Genuine then
            return false
        end
    end

    return true
end

local State = {
    Alive = true,
    MasterKaitun = false,
    AutoRedeemCodes = false,
    AutoClaimDaily = false,
    AutoClaimGroup = false,
    AutoUpgradeShop = false,
    AutoBuyUpgrades = false,
    AutoSellFakes = false,
    AutoTutorial = false,
    AutoSitCounter = false,
    AutoAppraise = false,
    AutoHaggle = false,
    AutoShowroom = false,
    AutoGoldChain = false,
    AutoMarketSniper = false,
    AutoTrayTransfer = false,
    AutoLivestream = false,
    LivestreamDelay = 1.0,
    AntiAFK = false,
    AutoReconnect = false,
    AutoDig = false,
    IsDigging = false,
    AutoRepairShovel = false,
    AutoBuyBestShovel = false,
    DigDelay = 0.5,
    MoundEsp = false,
    WalkSpeed = 16,
    JumpPower = 50,
    InfJump = false,
    Noclip = false,
}

local function On(key)
    return State.Alive and (State.MasterKaitun or State[key] == true)
end

local ShopState = {
    Cash = 0,
    Stage = 1,
    Slots = 1,
    SafeCap = 20,
    Customer = nil,
    Carry = nil,
    Safe = {},
    Scans = {},
    Tutorial = nil,
    Know = {},
}
local ShopStateLive = false
local lastGcScan = 0

if Push then
    Connect(Push.OnClientEvent, function(action, data)
        if action == "state" and type(data) == "table" then
            ShopState = data
            ShopStateLive = true
        elseif type(data) == "table" and data.Cash ~= nil then
            ShopState = data
            ShopStateLive = true
        end
    end)
end

local function GetLiveShopState()
    if ShopStateLive then
        return ShopState
    end
    if getgc and os.clock() - lastGcScan > 4 then
        lastGcScan = os.clock()
        pcall(function()
            for _, obj in ipairs(getgc(true)) do
                if type(obj) == "table" and rawget(obj, "Customer") ~= nil and rawget(obj, "Know") ~= nil then
                    ShopState = obj
                    ShopStateLive = true
                    return
                end
            end
        end)
    end
    return ShopState
end

local function GetPlayerCash()
    local ls = LocalPlayer:FindFirstChild("leaderstats")
    local money = ls and ls:FindFirstChild("เงิน")
    if money then
        return money.Value
    end
    return ShopState.Cash or 0
end

local function GetMyPlotModel()
    local plots = Workspace:FindFirstChild("Plots")
    if plots then
        return plots:FindFirstChild("Plot" .. (LocalPlayer:GetAttribute("Plot") or 1))
    end
    return nil
end

local function GetShopScene()
    local plot = GetMyPlotModel()
    if plot then
        return plot:FindFirstChild("ShopScene")
    end
    return nil
end

local function GetCounterSeat()
    local scene = GetShopScene()
    local counter = scene and scene:FindFirstChild("Counter")
    local chair = counter and counter:FindFirstChild("Chair")
    return chair and chair:FindFirstChild("Seat") or nil
end

local function StandUp()
    if Humanoid and (Humanoid.Sit or Humanoid.SeatPart) then
        Humanoid.Sit = false
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        Humanoid.Jump = true
        task.wait(0.2)
    end
end

local function SafeTeleport(cframe)
    if not Character or not HumanoidRootPart or not cframe then return end
    StandUp()
    HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
    HumanoidRootPart.AssemblyAngularVelocity = Vector3.zero
    HumanoidRootPart.CFrame = cframe + Vector3.new(0, 3, 0)
end

local function ComputePath(targetPos)
    local path = PathfindingService:CreatePath({
        AgentRadius = 2,
        AgentHeight = 5,
        AgentCanJump = true,
        WaypointSpacing = 5,
    })
    local ok = pcall(function()
        path:ComputeAsync(HumanoidRootPart.Position, targetPos)
    end)
    if ok and path.Status == Enum.PathStatus.Success then
        return path:GetWaypoints()
    end
    return nil
end

local function HaltMove()
    if Humanoid and HumanoidRootPart then
        Humanoid:MoveTo(HumanoidRootPart.Position)
    end
end

local function WalkToPosition(targetPos, stopDistance, shouldStopFn)
    if not Character or not HumanoidRootPart or not Humanoid or not targetPos then return false end
    stopDistance = stopDistance or 6

    StandUp()

    local function near()
        return (HumanoidRootPart.Position - targetPos).Magnitude <= stopDistance
    end

    local function stopped()
        return not State.Alive or (shouldStopFn and shouldStopFn())
    end

    if near() then
        return true
    end

    local waypoints = ComputePath(targetPos)
    if not waypoints then
        for _, off in ipairs({
            Vector3.new(0, 0, 10), Vector3.new(0, 0, -10),
            Vector3.new(10, 0, 0), Vector3.new(-10, 0, 0),
        }) do
            if stopped() then return false end
            Humanoid:MoveTo(HumanoidRootPart.Position + off)
            task.wait(0.55)
            waypoints = ComputePath(targetPos)
            if waypoints then break end
        end
    end

    local startTime = os.clock()
    if waypoints then
        for _, wp in ipairs(waypoints) do
            if not HumanoidRootPart or not Humanoid then return false end
            if stopped() then
                HaltMove()
                return false
            end
            if near() then
                HaltMove()
                return true
            end

            if wp.Action == Enum.PathWaypointAction.Jump then
                Humanoid.Jump = true
            end
            Humanoid:MoveTo(wp.Position)

            local wpStart = os.clock()
            local lastPos = HumanoidRootPart.Position
            local lastCheck = os.clock()
            while HumanoidRootPart and Humanoid do
                if stopped() then
                    HaltMove()
                    return false
                end
                if near() then
                    HaltMove()
                    return true
                end
                local flatDist = ((HumanoidRootPart.Position - wp.Position) * Vector3.new(1, 0, 1)).Magnitude
                if flatDist <= 3.5 or os.clock() - wpStart > 2.5 then
                    break
                end
                if os.clock() - lastCheck > 0.7 then
                    if (HumanoidRootPart.Position - lastPos).Magnitude < 0.4 then
                        Humanoid.Jump = true
                        Humanoid:MoveTo(wp.Position)
                    end
                    lastPos = HumanoidRootPart.Position
                    lastCheck = os.clock()
                end
                if os.clock() - startTime > 30 then
                    HaltMove()
                    return false
                end
                task.wait(0.08)
            end
        end
    else
        while HumanoidRootPart and Humanoid and os.clock() - startTime < 25 do
            if stopped() then
                HaltMove()
                return false
            end
            if near() then
                HaltMove()
                return true
            end
            Humanoid:MoveTo(targetPos)
            task.wait(0.25)
        end
    end

    if HumanoidRootPart then
        HaltMove()
        return (HumanoidRootPart.Position - targetPos).Magnitude <= (stopDistance + 2)
    end
    return false
end

local Waypoints = {
    UncleShovel = CFrame.new(-28, 4, 312),
    GoldShop = CFrame.new(36.5, 4.9, 36),
    DigSite = CFrame.new(-55, 3, 335),
    MarketBoard = CFrame.new(53.9, 5.9, 76.8),
    Showroom = CFrame.new(-50, 4.8, 204.7),
}

local function TeleportToCounter()
    local seat = GetCounterSeat()
    if seat then
        SafeTeleport(seat.CFrame + Vector3.new(0, 2, 0))
        return
    end
    SafeTeleport(CFrame.new(37, 4, 230))
end

local function FirePrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then return false end
    pcall(function()
        if prompt.HoldDuration and prompt.HoldDuration > 0 then
            local key = prompt.KeyboardKeyCode or Enum.KeyCode.E
            VirtualInputManager:SendKeyEvent(true, key, false, game)
            task.wait(prompt.HoldDuration + 0.1)
            VirtualInputManager:SendKeyEvent(false, key, false, game)
        elseif fireproximityprompt then
            fireproximityprompt(prompt, 0)
        end
    end)
    return true
end

local function Invoke(...)
    return pcall(Act.InvokeServer, Act, ...)
end

local function EnableAntiAFK()
    Connect(LocalPlayer.Idled, function()
        if State.AntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(0, 0))
            end)
        end
    end)

    task.spawn(function()
        while State.Alive do
            task.wait(60)
            if State.AntiAFK then
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new(10, 10))
                end)
            end
        end
    end)

    local function reconnect()
        if not State.Alive or not State.AutoReconnect then return end
        task.delay(5, function()
            if State.Alive and State.AutoReconnect then
                TeleportService:Teleport(game.PlaceId, LocalPlayer)
            end
        end)
    end

    pcall(function()
        Connect(GuiService.ErrorMessageChanged, function(msg)
            if msg and #msg > 0 then reconnect() end
        end)
    end)

    pcall(function()
        local prompt = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 5)
        local overlay = prompt and prompt:WaitForChild("promptOverlay", 5)
        if overlay then
            Connect(overlay.ChildAdded, function(child)
                if child.Name == "ErrorPrompt" then reconnect() end
            end)
        end
    end)
end
task.spawn(EnableAntiAFK)

local PromoCodes = { "1000CCU", "500CCU", "100CCU", "OPENING", "SOULSNIPER", "NAAJAEK" }

local function StepRedeemCodes()
    for _, code in ipairs(PromoCodes) do
        if not State.Alive then return end
        Invoke("redeemCode", code)
        task.wait(0.6)
    end
end

local function StepClaimDaily()
    Invoke("claimDaily")
end

local function StepClaimGroup()
    Invoke("claimGroup")
end

local function StepShopStageUpgrade()
    local currentStage = LocalPlayer:GetAttribute("ขั้นร้าน") or ShopState.Stage or 1
    if currentStage < 5 then
        Invoke("upgrade")
    end
end

local UpgradeKeys = { "scanSpeed", "scanSlots", "tray", "sign", "ringLight", "liveSpeed" }
local StaffKeys = { "host", "runner", "seller", "front", "clerk" }

local function StepBuyShopUpgrades()
    local liveState = GetLiveShopState()
    local owed = (liveState and liveState.Staff and liveState.Staff.Owed) or 0
    if owed > 0 and GetPlayerCash() < (owed + 1500) then
        return
    end

    for _, key in ipairs(UpgradeKeys) do
        if not State.Alive then return end
        Invoke("buyUp", key)
        task.wait(0.2)
    end
    for _, staffId in ipairs(StaffKeys) do
        if not State.Alive then return end
        Invoke("hire", staffId)
        task.wait(0.1)
    end
end

local function StepSellFakes()
    Invoke("sellFakes")
end

local function HasCarryItems()
    return ShopState.Carry and type(ShopState.Carry.Items) == "table" and #ShopState.Carry.Items > 0
end

local function GetRawSafeIds()
    local ids = {}
    if type(ShopState.Safe) == "table" then
        for _, item in ipairs(ShopState.Safe) do
            if item.Id and (item.Raw == true or item.Genuine == nil) then
                ids[#ids + 1] = item.Id
            end
        end
    end
    return ids
end

local function HasUrgentAppointmentOrCustomer()
    if ShopState.Customer ~= nil then
        return true
    end
    local cases = ShopState.Cases
    if type(cases) == "table" then
        if type(cases.Lounge) == "table" and #cases.Lounge > 0 then
            return true
        end
        if type(cases.Appts) == "table" then
            for _, appt in ipairs(cases.Appts) do
                if appt.State == "upcoming" and tonumber(appt.Left) and appt.Left <= 20 then
                    return true
                end
            end
        end
    end
    return false
end

local function GetMarketPrice(modelKey, condition)
    local liveState = GetLiveShopState()
    local liveMarket = liveState and liveState.Market or {}

    local basePrice = 1000
    if ShopMarket and ShopMarket.price then
        local ok, res = pcall(ShopMarket.price, liveMarket, modelKey)
        if ok and res then
            basePrice = res
        end
    end
    if basePrice == 1000 and AmuletLab and AmuletLab.Models and AmuletLab.Models[modelKey] and AmuletLab.Models[modelKey].Price then
        basePrice = AmuletLab.Models[modelKey].Price
    end

    local cond = math.clamp(math.floor(tonumber(condition) or 100), 1, 100)
    local condMult = 1
    if ShopConfig and ShopConfig.CondMult then
        pcall(function()
            condMult = ShopConfig.CondMult(cond)
        end)
    end

    return math.floor(basePrice * condMult / 10 + 0.5) * 10
end

local function StepShowroomAutomation()
    local liveState = GetLiveShopState()
    local sr = liveState and liveState.Showroom
    if not sr or not sr.Unlocked then return end

    for _, offer in ipairs(sr.Offers or {}) do
        if offer.Key then
            local market = tonumber(offer.Market) or 0
            local price = tonumber(offer.Price) or 0
            if market > 0 and price >= market * 1.15 then
                Invoke("showOffer", { Yes = true, Key = offer.Key })
                task.wait(0.25)
            elseif market > 0 and price < market then
                Invoke("showOffer", { Yes = false, Key = offer.Key })
                task.wait(0.2)
            end
        end
    end

    local safe = type(liveState.Safe) == "table" and liveState.Safe or {}
    local freeSlots = (tonumber(sr.Max) or 0) - #(sr.Items or {})

    if freeSlots > 0 and #safe > 0 then
        local candidates = {}
        for _, item in ipairs(safe) do
            if item.Id and not item.Raw and item.Genuine == true and not item.Lock then
                candidates[#candidates + 1] = item
            end
        end
        table.sort(candidates, function(a, b)
            local valA = GetMarketPrice(a.Model, a.Condition or 100)
            local valB = GetMarketPrice(b.Model, b.Condition or 100)
            if valA ~= valB then return valA > valB end
            return (tonumber(a.Condition) or 0) > (tonumber(b.Condition) or 0)
        end)
        local batch = {}
        for i = 1, math.min(freeSlots, #candidates, 6) do
            batch[#batch + 1] = candidates[i].Id
        end
        if #batch > 0 then
            Invoke("showPut", { Ids = batch, Group = "main" })
        end
    elseif freeSlots <= 0 and #safe > 0 and #(sr.Items or {}) > 0 then
        local bestSafe, bestSafeVal = nil, 0
        for _, item in ipairs(safe) do
            if item.Id and not item.Raw and item.Genuine == true and not item.Lock then
                local v = GetMarketPrice(item.Model, item.Condition or 100)
                if v > bestSafeVal then
                    bestSafeVal = v
                    bestSafe = item
                end
            end
        end
        local worstShow, worstShowVal = nil, math.huge
        for _, sItem in ipairs(sr.Items or {}) do
            if sItem.Slot then
                local v = tonumber(sItem.Value) or GetMarketPrice(sItem.Model, sItem.Condition or 100)
                if v < worstShowVal then
                    worstShowVal = v
                    worstShow = sItem
                end
            end
        end
        if bestSafe and worstShow and bestSafeVal >= math.max(worstShowVal * 1.5, worstShowVal + 5000) then
            Invoke("showTake", worstShow.Slot)
            task.wait(0.25)
            Invoke("showPut", { Ids = { bestSafe.Id }, Group = "main" })
        end
    end
end

local GoldChainsOrder = {
    { key = "b10", price = 600000, stage = 5 },
    { key = "b5", price = 160000, stage = 4 },
    { key = "b2", price = 45000, stage = 3 },
    { key = "b1", price = 12000, stage = 2 },
    { key = "s1", price = 2500, stage = 1 },
}

local function StepGoldChainAutomation()
    local liveState = GetLiveShopState()
    if not liveState or not liveState.Gold then return end
    local gold = liveState.Gold
    local chains = gold.Chains or {}
    local stage = tonumber(liveState.Stage) or 1
    local cash = GetPlayerCash()

    for _, ch in ipairs(GoldChainsOrder) do
        if not chains[ch.key] and stage >= ch.stage and cash >= ch.price then
            Invoke("buyChain", ch.key)
            task.wait(0.3)
            break
        end
    end

    for _, ch in ipairs(GoldChainsOrder) do
        if chains[ch.key] then
            if gold.On ~= ch.key then
                Invoke("wearChain", ch.key)
            end
            break
        end
    end
end

local function StepMarketSniper()
    if State.IsDigging or HasCarryItems() then return end
    local liveState = GetLiveShopState()
    if not liveState or type(liveState.Safe) ~= "table" or type(liveState.Market) ~= "table" then return end

    local boomIds = {}
    for _, item in ipairs(liveState.Safe) do
        if item.Id and not item.Raw and item.Genuine == true and not item.Lock then
            local mInfo = liveState.Market[item.Model]
            local mult = mInfo and tonumber(mInfo.M) or 1.0
            if mult >= 1.10 then
                boomIds[#boomIds + 1] = item.Id
                if #boomIds >= (liveState.CarryMax or 6) then break end
            end
        end
    end

    if #boomIds > 0 then
        Invoke("fromSafe", boomIds)
        task.wait(0.25)
        Invoke("listLive")
    end
end

local function StepTutorial()
    local tut = ShopState.Tutorial
    if not tut or not tut.Active then return end
    local step = tut.Step or 1

    if step == 1 or tut.Target == "Seat" then
        local seat = GetCounterSeat()
        if seat and Humanoid and Humanoid.SeatPart ~= seat then
            SafeTeleport(seat.CFrame + Vector3.new(0, 1, 0))
            task.wait(0.2)
            pcall(function() seat:Sit(Humanoid) end)
        end
    elseif step == 2 or tut.Target == "Tray" then
        Invoke("tutorialInspect")
    elseif step == 3 or tut.Target == "Book" then
        Invoke("tutorialBook")
    end
end

local function StepSmartAppraisal()
    local liveState = GetLiveShopState()
    if not liveState or not liveState.Customer then return end
    local cust = liveState.Customer
    local intent = cust.Intent or "both"

    for idx, item in ipairs(cust.Items or {}) do
        if not On("AutoAppraise") then return end
        local isGenuine = IsAmulet100Genuine(item.Spec or item)
        local modelKey = item.Model or (item.Spec and item.Spec.Model) or "unknown"

        if item.Stage == "offer" then
            local knowVal = (liveState.Know and liveState.Know[modelKey]) or 0
            local canSelfAppraise = math.floor(knowVal + 1e-6) >= 1

            local function tryBuy()
                if On("AutoHaggle") and liveState.Cases and liveState.Cases.Unlocked and not item.Haggled then
                    Invoke("haggle", { i = idx, pct = 10 })
                    task.wait(0.2)
                end
                if GetPlayerCash() >= (item.Ask or 0) then
                    Invoke("buy", { i = idx, dt = 1.0 })
                    return true
                end
                return false
            end

            local function appraise(verdict)
                if canSelfAppraise then
                    Invoke("self", { i = idx, dt = 1.0, v = verdict })
                else
                    Invoke("machine", { i = idx, dt = 1.0 })
                end
            end

            if intent == "sell" then
                if not (isGenuine and tryBuy()) then
                    Invoke("pass", { i = idx, dt = 1.0 })
                end
            elseif intent == "cert" then
                appraise(isGenuine)
            elseif not isGenuine then
                appraise(false)
            elseif not tryBuy() then
                appraise(true)
            end
            task.wait(0.3)
        elseif item.Stage == "return" then
            Invoke("handBack", { i = idx, dt = 1.0 })
            task.wait(0.3)
        elseif item.Stage == "post" then
            local postAsk = item.PostAsk or item.Ask or 0
            local condition = (item.Spec and item.Spec.Condition) or 100
            local marketPrice = GetMarketPrice(modelKey, condition)

            if isGenuine and postAsk <= marketPrice and GetPlayerCash() >= postAsk then
                Invoke("buyPost", { i = idx, dt = 1.0 })
            else
                Invoke("pass", { i = idx, dt = 1.0 })
            end
            task.wait(0.3)
        end
    end
end

local function UsePrompt(prompt, position)
    WalkToPosition(position, 6)
    task.wait(0.2)
    FirePrompt(prompt)
    task.wait(0.3)
end

local function StepTrayAutomation()
    local scene = GetShopScene()
    if not scene then return end

    local counter = scene:FindFirstChild("Counter")
    local props = scene:FindFirstChild("Props")

    local pending = counter and counter:FindFirstChild("PendingTray")
    local pendingBase = pending and pending:FindFirstChild("Base")
    local takePrompt = pendingBase and pendingBase:FindFirstChild("TakePrompt")
    if takePrompt and takePrompt.Enabled then
        UsePrompt(takePrompt, pendingBase.Position)
    end

    if not HasCarryItems() then
        local rawIds = GetRawSafeIds()
        if #rawIds > 0 then
            local batch = {}
            local maxTake = math.min(ShopState.CarryMax or 6, ShopState.Slots or 1, #rawIds)
            for i = 1, math.max(1, maxTake) do
                batch[#batch + 1] = rawIds[i]
            end
            Invoke("fromSafe", batch)
            task.wait(0.3)
        end
    end

    local scanner = props and props:FindFirstChild("Scanner")
    local body = scanner and scanner:FindFirstChild("Body")
    if body then
        local loadPrompt = body:FindFirstChild("LoadPrompt")
        if loadPrompt and loadPrompt.Enabled then
            UsePrompt(loadPrompt, body.Position)
        elseif HasCarryItems() then
            Invoke("loadScanner")
            task.wait(0.2)
        end

        local collectPrompt = body:FindFirstChild("CollectPrompt")
        if collectPrompt and collectPrompt.Enabled then
            UsePrompt(collectPrompt, body.Position)
        end
    end

    Invoke("toShelf")
    task.wait(0.2)
    Invoke("listLive")
    task.wait(0.2)
    Invoke("toSafe")
end

local ShovelTiers = {
    { key = "diamond", price = 6000000 },
    { key = "gold", price = 2000000 },
    { key = "silver", price = 500000 },
    { key = "brass", price = 250000 },
    { key = "iron", price = 15000 },
    { key = "stone", price = 5000 },
}

local function StepShovelMaintenance()
    if State.IsDigging then return end
    local cash = GetPlayerCash()
    local oldPos = HumanoidRootPart and HumanoidRootPart.Position
    local myDig = ShopState.Dig or {}

    if State.AutoBuyBestShovel then
        local owned = myDig.Own or {}
        for _, sh in ipairs(ShovelTiers) do
            if not owned[sh.key] and cash >= sh.price then
                if WalkToPosition(Waypoints.UncleShovel.Position, 8) then
                    task.wait(0.2)
                    Invoke("digBuy", sh.key)
                    task.wait(0.3)
                    Invoke("digEquip", sh.key)
                end
                if oldPos then WalkToPosition(oldPos, 6) end
                break
            end
        end
    end

    if State.AutoRepairShovel and State.Alive then
        local equipped = myDig.Equip or "wood"
        if equipped ~= "wood" then
            local durTable = type(myDig.Dur) == "table" and myDig.Dur or nil
            local curDur = durTable and durTable[equipped]
            local broken = myDig.Broken == true or (type(curDur) == "number" and curDur >= 0 and curDur <= 5)
            if broken then
                if WalkToPosition(Waypoints.UncleShovel.Position, 8) then
                    task.wait(0.2)
                    Invoke("digRepair", equipped)
                    task.wait(0.2)
                end
                if oldPos then WalkToPosition(oldPos, 6) end
            end
        end
    end
end

local HeldKey = nil

local function ReleaseKey()
    if HeldKey then
        pcall(function()
            VirtualInputManager:SendKeyEvent(false, HeldKey, false, game)
        end)
        HeldKey = nil
    end
end

local DigClientTables = {}
local lastDigScan = 0

local function ScanDigClient()
    if os.clock() - lastDigScan < 2 then return end
    lastDigScan = os.clock()
    table.clear(DigClientTables)
    pcall(function()
        local script = LocalPlayer.PlayerScripts:FindFirstChild("ShopDigClient")
        if not script then return end
        for _, fn in pairs(getgc()) do
            if type(fn) == "function" and islclosure(fn) and getfenv(fn).script == script then
                for _, v in pairs(debug.getupvalues(fn)) do
                    if type(v) == "table" and (type(v.press) == "function" or type(v.closeReveal) == "function") then
                        DigClientTables[#DigClientTables + 1] = v
                    end
                end
            end
        end
    end)
end

local function ClickGuiButton(button)
    if button and button:IsA("GuiButton") and button.Visible and getconnections then
        for _, c in ipairs(getconnections(button.MouseButton1Click) or {}) do
            c:Fire()
        end
        return true
    end
    return false
end

local function DigTapOnce()
    local acted = false

    if #DigClientTables == 0 then
        ScanDigClient()
    end
    for _, v in ipairs(DigClientTables) do
        pcall(function()
            if v.busy and type(v.press) == "function" then
                v.press()
                acted = true
            end
            if type(v.closeReveal) == "function" then
                v.closeReveal()
                acted = true
            end
        end)
    end

    pcall(function()
        local digGui = LocalPlayer.PlayerGui:FindFirstChild("DigGui")
        if digGui then
            if ClickGuiButton(digGui:FindFirstChild("DigReveal", true)) then acted = true end
            if ClickGuiButton(digGui:FindFirstChild("DigChest", true)) then acted = true end
        end
    end)

    return acted
end

local function StepAutoDig()
    local function mustPause()
        return HasCarryItems() or #GetRawSafeIds() > 0 or HasUrgentAppointmentOrCustomer()
    end

    if mustPause() then
        State.IsDigging = false
        return
    end

    local moundsFolder = Workspace:FindFirstChild("DigMounds")
    if not moundsFolder then
        State.IsDigging = false
        return
    end

    local function getNearestMound()
        if not HumanoidRootPart then return nil end
        local bestMound, bestDome, bestPrompt
        local bestDist = math.huge
        for _, mound in ipairs(moundsFolder:GetChildren()) do
            local dome = mound:FindFirstChild("Dome")
            local prompt = mound:FindFirstChildWhichIsA("ProximityPrompt", true)
            if dome and prompt and prompt.Enabled then
                local d = (HumanoidRootPart.Position - dome.Position).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestMound, bestDome, bestPrompt = mound, dome, prompt
                end
            end
        end
        return bestMound, bestDome, bestPrompt
    end

    if not getNearestMound() then
        State.IsDigging = false
        return
    end

    State.IsDigging = true

    while On("AutoDig") and not mustPause() do
        local mound, dome, prompt = getNearestMound()
        if not mound then break end

        local arrived = WalkToPosition(dome.Position, 6.5, function()
            return not On("AutoDig")
                or mound.Parent ~= moundsFolder
                or not prompt.Enabled
                or HasCarryItems()
                or HasUrgentAppointmentOrCustomer()
        end)

        if arrived and mound.Parent == moundsFolder and prompt.Enabled and On("AutoDig") and not mustPause() then
            HaltMove()

            local cam = Workspace.CurrentCamera
            if cam and HumanoidRootPart then
                cam.CFrame = CFrame.lookAt(HumanoidRootPart.Position + Vector3.new(0, 2, 4), dome.Position)
            end
            task.wait(0.25)

            local holdTime = (prompt.HoldDuration and prompt.HoldDuration > 0) and prompt.HoldDuration or 3.5
            HeldKey = prompt.KeyboardKeyCode or Enum.KeyCode.E
            VirtualInputManager:SendKeyEvent(true, HeldKey, false, game)

            local holdStart = os.clock()
            while os.clock() - holdStart < holdTime + 0.6 and mound.Parent == moundsFolder and On("AutoDig") do
                task.wait(0.1)
                if not prompt.Enabled or not prompt.Parent or HasUrgentAppointmentOrCustomer() then
                    break
                end
            end

            ReleaseKey()
            task.wait(0.2)

            local tapStart = os.clock()
            while os.clock() - tapStart < 3.5 and On("AutoDig") do
                if DigTapOnce() then
                    task.wait(0.2)
                else
                    break
                end
            end

            task.wait(State.DigDelay)
        else
            task.wait(0.2)
        end
    end

    ReleaseKey()
    State.IsDigging = false
end

local EspBillboards = {}

local function ClearMoundEsp()
    for _, b in pairs(EspBillboards) do
        if b and b.Parent then b:Destroy() end
    end
    table.clear(EspBillboards)
end

local function UpdateMoundEsp()
    if not State.MoundEsp or not State.Alive then
        if next(EspBillboards) then ClearMoundEsp() end
        return
    end

    local moundsFolder = Workspace:FindFirstChild("DigMounds")
    if not moundsFolder then return end

    for mound, bb in pairs(EspBillboards) do
        if not mound.Parent or not bb.Parent then
            if bb.Parent then bb:Destroy() end
            EspBillboards[mound] = nil
        end
    end

    for _, mound in ipairs(moundsFolder:GetChildren()) do
        local dome = mound:FindFirstChild("Dome")
        if dome and not EspBillboards[mound] then
            local bb = Instance.new("BillboardGui")
            bb.Name = "MoundESP"
            bb.Adornee = dome
            bb.Size = UDim2.fromOffset(130, 40)
            bb.StudsOffset = Vector3.new(0, 3, 0)
            bb.AlwaysOnTop = true

            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 1)
            label.BackgroundTransparency = 0.5
            label.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
            label.TextColor3 = Color3.fromRGB(255, 215, 0)
            label.Font = Enum.Font.GothamBold
            label.TextSize = 13
            label.TextScaled = true
            label.Text = "จุดขุดพระ"
            label.Parent = bb

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 6)
            corner.Parent = label

            bb.Parent = dome
            EspBillboards[mound] = bb
        end
    end
end

local function Loop(interval, fn)
    task.spawn(function()
        while State.Alive do
            pcall(fn)
            task.wait(type(interval) == "function" and interval() or interval)
        end
    end)
end

local lastRedeem, lastDaily, lastGroup, lastUpgrade, lastMaint = -math.huge, -math.huge, -math.huge, -math.huge, -math.huge

Loop(2, function()
    local now = os.clock()

    if On("AutoRedeemCodes") and now - lastRedeem > 300 then
        lastRedeem = now
        StepRedeemCodes()
    end

    if On("AutoClaimDaily") and now - lastDaily > 60 then
        lastDaily = now
        StepClaimDaily()
    end

    if On("AutoClaimGroup") and now - lastGroup > 60 then
        lastGroup = now
        StepClaimGroup()
    end

    if now - lastUpgrade > 5 then
        lastUpgrade = now
        if On("AutoUpgradeShop") then StepShopStageUpgrade() end
        if On("AutoBuyUpgrades") then StepBuyShopUpgrades() end
        if On("AutoSellFakes") then StepSellFakes() end
        if On("AutoShowroom") then StepShowroomAutomation() end
        if On("AutoGoldChain") then StepGoldChainAutomation() end
        if On("AutoMarketSniper") then StepMarketSniper() end
    end

    if On("AutoTutorial") then
        StepTutorial()
    end

    if (State.AutoBuyBestShovel or State.AutoRepairShovel) and now - lastMaint > 15 then
        lastMaint = now
        StepShovelMaintenance()
    end
end)

Loop(function() return State.LivestreamDelay end, function()
    if On("AutoAppraise") then
        StepSmartAppraisal()
    end
    if On("AutoTrayTransfer") and not State.IsDigging then
        StepTrayAutomation()
    end
    if On("AutoLivestream") then
        Invoke("listLive")
    end
    if On("AutoSitCounter") and not State.IsDigging then
        local seat = GetCounterSeat()
        if seat and Humanoid and HumanoidRootPart and Humanoid.SeatPart ~= seat then
            if (HumanoidRootPart.Position - seat.Position).Magnitude > 10 then
                WalkToPosition(seat.Position, 6, function()
                    return State.IsDigging or not On("AutoSitCounter")
                end)
            end
            if not State.IsDigging and On("AutoSitCounter") and HumanoidRootPart and (HumanoidRootPart.Position - seat.Position).Magnitude <= 12 then
                pcall(function() seat:Sit(Humanoid) end)
            end
        end
    end
end)

Loop(1, function()
    if On("AutoDig") then
        StepAutoDig()
    end
end)

Loop(0.5, function()
    UpdateMoundEsp()
    if Humanoid then
        if State.WalkSpeed ~= 16 and Humanoid.WalkSpeed ~= State.WalkSpeed then
            Humanoid.WalkSpeed = State.WalkSpeed
        end
        if State.JumpPower ~= 50 and Humanoid.JumpPower ~= State.JumpPower then
            Humanoid.UseJumpPower = true
            Humanoid.JumpPower = State.JumpPower
        end
    end
end)

Connect(RunService.Stepped, function()
    if State.Alive and State.Noclip and Character then
        for _, part in ipairs(Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                part.CanCollide = false
            end
        end
    end
end)

Connect(UserInputService.JumpRequest, function()
    if State.Alive and State.InfJump and Humanoid then
        Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

local ToggleKeys = {
    "MasterKaitun", "AutoRedeemCodes", "AutoClaimDaily", "AutoClaimGroup", "AutoUpgradeShop",
    "AutoBuyUpgrades", "AutoSellFakes", "AutoTutorial", "AutoSitCounter", "AutoAppraise",
    "AutoHaggle", "AutoShowroom", "AutoGoldChain", "AutoMarketSniper", "AutoTrayTransfer",
    "AutoLivestream", "AntiAFK", "AutoReconnect", "AutoDig", "AutoRepairShovel",
    "AutoBuyBestShovel", "MoundEsp", "InfJump", "Noclip",
}

local function StopAll()
    for _, key in ipairs(ToggleKeys) do
        State[key] = false
    end
    State.IsDigging = false
    ReleaseKey()
    HaltMove()
    ClearMoundEsp()
end

local Library

local function Unload()
    State.Alive = false
    StopAll()
    for _, c in ipairs(Conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Conns)
    if Humanoid then
        Humanoid.WalkSpeed = 16
        Humanoid.JumpPower = 50
    end
    genv.ThanonPhraUnload = nil
end
genv.ThanonPhraUnload = Unload

local mkCompat = hub.loadRemote("rvxcompat.lua")
Library = mkCompat({
    ConfigFile = "AmuletStreet_RVX.json",
    Subtitle = { en = "Amulet Street", th = "ถนนพระเครื่อง" },
    Hub = hub,
    Window = RVXWindow,
})
Library:OnUnload(Unload)

local Window = Library.Window
local T = function(en, th) return Library:T(en, th) end

local function Notify(msg)
    Library:Notify("ถนนพระเครื่อง", msg, 3.5)
end

local function Flag(key)
    return function(v) State[key] = v == true end
end

local function Toggle(box, key, text, desc)
    return box:AddToggle("Tgl" .. key, {
        Text = text,
        Description = desc,
        Default = false,
        Callback = Flag(key),
    })
end

Window:AddTabSection(T("Main Automation", "ระบบอัตโนมัติหลัก"))

local TabKaitun = Window:AddTab(T("Kaitun", "ไก่ตัน (ครบวงจร)"), "zap")

local BoxMaster = TabKaitun:AddLeftGroupbox(T("Master", "ควบคุมหลัก"))

BoxMaster:AddToggle("TglMasterKaitun", {
    Text = T("Master Kaitun (All Autos)", "โหมดไก่ตัน (เปิดทุกระบบ)"),
    Description = T("Runs every automation below at once", "เปิดระบบอัตโนมัติทุกอย่างพร้อมกัน"),
    Default = false,
    Callback = function(v)
        State.MasterKaitun = v == true
        if v then Notify("เปิดโหมดไก่ตันแล้ว") end
    end,
})

Toggle(BoxMaster, "AntiAFK", T("Anti-AFK", "กันหลุด AFK"), T("Prevents the 20 minute idle kick", "ป้องกันโดนเตะเมื่ออยู่เฉยเกิน 20 นาที"))
Toggle(BoxMaster, "AutoReconnect", T("Auto Reconnect", "ต่อเซิร์ฟเวอร์ใหม่อัตโนมัติ"), T("Rejoins after a disconnect", "เข้าเกมใหม่เมื่อหลุดการเชื่อมต่อ"))
Toggle(BoxMaster, "AutoUpgradeShop", T("Auto Upgrade Shop Stage", "ขยายขั้นร้านอัตโนมัติ (1-5)"), T("Upgrades shop tier when cash is enough", "อัปเกรดขั้นร้านเมื่อเงินถึง"))
Toggle(BoxMaster, "AutoBuyUpgrades", T("Auto Buy Shop Upgrades", "ซื้ออัปเกรดร้าน & จ้างพนักงาน"), T("Scan speed, slots, sign, tray, ring light, live speed and staff", "ความเร็วตรวจ ช่องตรวจ ป้าย ถาด ไฟวง ความเร็วไลฟ์ และพนักงาน"))
Toggle(BoxMaster, "AutoSellFakes", T("Auto Sell Fake Amulets", "ขายพระเก๊อัตโนมัติ"), T("Sells fake amulets in inventory", "ขายพระเก๊ที่ติดตัวแลกเงิน"))
Toggle(BoxMaster, "AutoTutorial", T("Auto Progress Tutorial", "ผ่านบทเรียนอัตโนมัติ"))

BoxMaster:AddButton({
    Text = T("Stop Everything", "ปิดทุกฟังก์ชันทันที"),
    Func = function()
        StopAll()
        for _, key in ipairs(ToggleKeys) do
            local opt = Library.Options["Tgl" .. key]
            if opt then opt:SetValue(false) end
        end
        Notify("ปิดทุกฟังก์ชันแล้ว")
    end,
})

local LblDashboard = BoxMaster:AddLabel(T("Stats: loading", "สถานะ: กำลังโหลด"))

Loop(2, function()
    local ls = GetLiveShopState()
    if not ls then return end
    local showroomValue = 0
    if ls.Showroom and type(ls.Showroom.Items) == "table" then
        for _, it in ipairs(ls.Showroom.Items) do
            showroomValue = showroomValue + (tonumber(it.Value) or 0)
        end
    end
    local safeCount = type(ls.Safe) == "table" and #ls.Safe or 0
    local digs = (ls.Dig and ls.Dig.Stats and ls.Dig.Stats.Digs) or 0
    LblDashboard:SetText(string.format(
        "฿%d | ตู้โชว์ ฿%d | เซฟ %d/%d | ขุด %d",
        math.floor(tonumber(ls.Cash) or 0), showroomValue, safeCount, tonumber(ls.SafeCap) or 12, digs
    ))
end)

local BoxRewards = TabKaitun:AddRightGroupbox(T("Codes & Rewards", "โค้ด & รางวัลฟรี"))

Toggle(BoxRewards, "AutoRedeemCodes", T("Auto Redeem Codes", "แลกโค้ดอัตโนมัติ"))
Toggle(BoxRewards, "AutoClaimDaily", T("Auto Claim Daily", "รับรางวัลรายวันอัตโนมัติ"))
Toggle(BoxRewards, "AutoClaimGroup", T("Auto Claim Group Reward", "รับรางวัลกลุ่มอัตโนมัติ"))

BoxRewards:AddButton({
    Text = T("Redeem All Codes Now", "แลกโค้ดทั้งหมดทันที"),
    Func = function()
        task.spawn(function()
            StepRedeemCodes()
            Notify("แลกโค้ดเรียบร้อย")
        end)
    end,
})

BoxRewards:AddButton({
    Text = T("Claim Daily & Group Now", "รับรางวัลรายวัน & กลุ่มทันที"),
    Func = function()
        StepClaimDaily()
        StepClaimGroup()
        Notify("รับรางวัลแล้ว")
    end,
})

BoxRewards:AddButton({
    Text = T("Buy Upgrades Now", "ซื้ออัปเกรดร้านทันที"),
    Func = function()
        task.spawn(StepBuyShopUpgrades)
        Notify("สั่งซื้ออัปเกรดแล้ว")
    end,
})

BoxRewards:AddButton({
    Text = T("Upgrade Shop Stage Now", "ขยายขั้นร้านทันที"),
    Func = function()
        StepShopStageUpgrade()
        Notify("สั่งขยายขั้นร้านแล้ว")
    end,
})

BoxRewards:AddButton({
    Text = T("Sell Fakes Now", "ขายพระเก๊ทันที"),
    Func = function()
        StepSellFakes()
        Notify("สั่งขายพระเก๊แล้ว")
    end,
})

local TabShop = Window:AddTab(T("Shop & Appraisal", "ส่องพระ & จัดการร้าน"), "store")

local BoxAppraise = TabShop:AddLeftGroupbox(T("Smart Appraisal", "ส่องพระตาถึง (แท้ 100%)"))

Toggle(BoxAppraise, "AutoSitCounter", T("Auto Sit At Counter", "นั่งประจำเคาน์เตอร์"), T("Keeps you seated at the counter chair", "นั่งเก้าอี้หลังเคาน์เตอร์ตลอดเวลา"))
Toggle(BoxAppraise, "AutoAppraise", T("Auto Customer Appraisal", "ส่องพระลูกค้าอัตโนมัติ"), T("Buys genuine, rejects fakes, self-certifies or uses the scanner", "รับเช่าเฉพาะของแท้ ปฏิเสธของเก๊ ตรวจเอง หรือส่งเข้าเครื่องตรวจ"))
Toggle(BoxAppraise, "AutoHaggle", T("Auto Haggle (10%)", "ต่อราคาก่อนเช่า (10%)"), T("Haggles 10% off genuine amulets before buying", "ต่อราคาลด 10% ก่อนรับเช่าพระแท้"))
Toggle(BoxAppraise, "AutoTrayTransfer", T("Auto Tray & Scanner", "จัดการถาด & เครื่องตรวจ"), T("Takes trays, loads the scanner, collects results and stores items", "ถือถาด เข้าเครื่องตรวจ เก็บผล วางชั้น และเก็บเข้าเซฟ"))

BoxAppraise:AddButton({
    Text = T("Appraise Current Customer", "ส่องพระลูกค้าตอนนี้"),
    Func = function()
        task.spawn(function()
            local previous = State.AutoAppraise
            State.AutoAppraise = true
            StepSmartAppraisal()
            State.AutoAppraise = previous
        end)
    end,
})

local BoxLive = TabShop:AddRightGroupbox(T("Livestream & Sales", "ไลฟ์สด & ขายพระ"))

Toggle(BoxLive, "AutoLivestream", T("Auto Livestream", "ปล่อยเช่าในไลฟ์อัตโนมัติ"), T("Puts genuine amulets into the livestream", "ปล่อยเช่าพระแท้ในไลฟ์สด"))
Toggle(BoxLive, "AutoShowroom", T("Auto Showroom & Offers", "จัดตู้โชว์ & รับข้อเสนอ"), T("Fills showroom slots and accepts offers 15% over market", "เติมพระแท้เข้าตู้โชว์ และรับข้อเสนอที่เกินตลาด 15%"))
Toggle(BoxLive, "AutoGoldChain", T("Auto Gold Chains", "ซื้อ & ใส่สร้อยทองอัตโนมัติ"), T("Buys and wears the best affordable chain", "ซื้อและสวมสร้อยที่ดีที่สุดที่ซื้อได้"))
Toggle(BoxLive, "AutoMarketSniper", T("Auto Market Sniper (1.10x)", "สไนป์ตลาดพุ่ง (1.10x ขึ้นไป)"), T("Lists genuine amulets from the safe when the market is 1.10x or higher", "ดึงพระแท้จากเซฟมาขายเมื่อราคาตลาดตั้งแต่ 1.10x"))

BoxLive:AddSlider("SldLiveDelay", {
    Text = T("Shop Loop Delay (s)", "หน่วงเวลารอบร้าน (วินาที)"),
    Default = 1.0,
    Min = 0.3,
    Max = 3.0,
    Rounding = 1,
    Callback = function(v) State.LivestreamDelay = v end,
})

BoxLive:AddButton({
    Text = T("Livestream All Now", "ปล่อยเช่าในไลฟ์ทันที"),
    Func = function()
        Invoke("listLive")
        Notify("สั่งปล่อยเช่าในไลฟ์แล้ว")
    end,
})

BoxLive:AddButton({
    Text = T("Store All In Safe Now", "เก็บเข้าเซฟทันที"),
    Func = function()
        Invoke("toSafe")
        Notify("สั่งเก็บเข้าเซฟแล้ว")
    end,
})

BoxLive:AddButton({
    Text = T("Run Showroom Now", "จัดตู้โชว์ทันที"),
    Func = function()
        task.spawn(StepShowroomAutomation)
    end,
})

local TabDig = Window:AddTab(T("Digging & Shovels", "ขุดพระ & พลั่ว"), "shovel")

local BoxDig = TabDig:AddLeftGroupbox(T("Auto Dig", "ขุดพระอัตโนมัติ"))

Toggle(BoxDig, "AutoDig", T("Auto Dig Mounds", "ขุดกองดินอัตโนมัติ"), T("Walks to mounds, holds E and finishes the minigame", "เดินไปขุดทุกจุด กด E ค้าง และเล่นมินิเกมอัตโนมัติ"))
Toggle(BoxDig, "MoundEsp", T("Mounds ESP", "ESP จุดขุดดิน"), T("Marks every digging mound", "แสดงตำแหน่งกองดินทุกจุด"))

BoxDig:AddSlider("SldDigDelay", {
    Text = T("Dig Delay (s)", "หน่วงเวลาระหว่างจุดขุด (วินาที)"),
    Default = 0.5,
    Min = 0.2,
    Max = 2.0,
    Rounding = 1,
    Callback = function(v) State.DigDelay = v end,
})

local BoxShovel = TabDig:AddRightGroupbox(T("Shovels", "อัปเกรด & ซ่อมพลั่ว"))

Toggle(BoxShovel, "AutoRepairShovel", T("Auto Repair Shovel", "ซ่อมพลั่วอัตโนมัติ"), T("Visits the shovel seller when durability is low", "ไปหาลุงซ่อมพลั่วเมื่อความทนทานใกล้หมด"))
Toggle(BoxShovel, "AutoBuyBestShovel", T("Auto Buy Next Shovel", "ซื้อพลั่วขั้นถัดไปอัตโนมัติ"), T("Buys the best shovel your cash allows", "ซื้อพลั่วที่ดีที่สุดตามเงินที่มี"))

BoxShovel:AddButton({
    Text = T("Repair Shovel Now", "ซ่อมพลั่วทันที"),
    Func = function()
        task.spawn(function()
            local oldPos = HumanoidRootPart and HumanoidRootPart.CFrame
            SafeTeleport(Waypoints.UncleShovel)
            task.wait(0.3)
            Invoke("digRepair", (ShopState.Dig or {}).Equip or "wood")
            task.wait(0.3)
            if oldPos then SafeTeleport(oldPos) end
            Notify("ซ่อมพลั่วแล้ว")
        end)
    end,
})

Window:AddTabSection(T("World", "โลก & การเคลื่อนที่"))

local TabTp = Window:AddTab(T("Teleports", "วาร์ปสถานที่"), "map-pin")

local BoxMainTp = TabTp:AddLeftGroupbox(T("Locations", "สถานที่สำคัญ"))

local TeleportList = {
    { "My Shop Counter", "ร้านของฉัน (เคาน์เตอร์)", TeleportToCounter },
    { "Dig Site", "จุดขุดพระ (ข้างวัด)", function() SafeTeleport(Waypoints.DigSite) end },
    { "Shovel Seller", "ร้านพลั่ว (ลุงขายพลั่ว)", function() SafeTeleport(Waypoints.UncleShovel) end },
    { "Gold Shop", "ร้านทอง & เลี่ยมพระ", function() SafeTeleport(Waypoints.GoldShop) end },
    { "Market Board", "กระดานตลาดพระ", function() SafeTeleport(Waypoints.MarketBoard) end },
    { "Showroom", "โชว์รูมพระเครื่อง", function() SafeTeleport(Waypoints.Showroom) end },
}

for _, entry in ipairs(TeleportList) do
    BoxMainTp:AddButton({
        Text = T("Teleport: " .. entry[1], "วาร์ป: " .. entry[2]),
        Func = entry[3],
    })
end

local BoxPlotTp = TabTp:AddRightGroupbox(T("Plots", "วาร์ปไปแปลงร้านค้า"))

for plotIdx = 1, 6 do
    BoxPlotTp:AddButton({
        Text = T("Teleport: Plot " .. plotIdx, "วาร์ป: แปลงร้านที่ " .. plotIdx),
        Func = function()
            local plots = Workspace:FindFirstChild("Plots")
            local plot = plots and plots:FindFirstChild("Plot" .. plotIdx)
            local part = plot and plot:FindFirstChildWhichIsA("BasePart", true)
            if part then
                SafeTeleport(part.CFrame + Vector3.new(0, 5, 0))
            end
        end,
    })
end

Window:AddTabSection(T("Settings", "ตั้งค่า & ตัวละคร"))

local TabMisc = Window:AddTab(T("Player & Misc", "ตัวละคร & ทั่วไป"), "user")

local BoxPlayer = TabMisc:AddLeftGroupbox(T("Character", "ปรับแต่งตัวละคร"))

BoxPlayer:AddSlider("SldWalkSpeed", {
    Text = T("WalkSpeed", "ความเร็วเดิน"),
    Default = 16,
    Min = 16,
    Max = 150,
    Rounding = 0,
    Callback = function(v)
        State.WalkSpeed = v
        if Humanoid and v == 16 then Humanoid.WalkSpeed = 16 end
    end,
})

BoxPlayer:AddSlider("SldJumpPower", {
    Text = T("JumpPower", "แรงกระโดด"),
    Default = 50,
    Min = 50,
    Max = 250,
    Rounding = 0,
    Callback = function(v)
        State.JumpPower = v
        if Humanoid and v == 50 then Humanoid.JumpPower = 50 end
    end,
})

Toggle(BoxPlayer, "InfJump", T("Infinite Jump", "กระโดดไม่จำกัด"))
Toggle(BoxPlayer, "Noclip", T("Noclip", "เดินทะลุกำแพง"))

local BoxServer = TabMisc:AddRightGroupbox(T("Server", "เซิร์ฟเวอร์ & ทั่วไป"))

BoxServer:AddButton({
    Text = T("Rejoin Server", "เข้าเซิร์ฟเวอร์เดิมใหม่"),
    Func = function()
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end)
    end,
})

BoxServer:AddButton({
    Text = T("Server Hop", "ย้ายเซิร์ฟเวอร์"),
    Func = function()
        pcall(function()
            local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
            local json = HttpService:JSONDecode(game:HttpGet(url))
            for _, s in ipairs(json.data or {}) do
                if s.playing < s.maxPlayers and s.id ~= game.JobId then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LocalPlayer)
                    break
                end
            end
        end)
    end,
})

BoxServer:AddButton({
    Text = T("Unload Script", "ปิดสคริปต์"),
    Func = function()
        Library:Unload()
    end,
})

Window:Start()

Library:StartClean()

Notify("โหลดสคริปต์ถนนพระเครื่องเรียบร้อย ทุกฟังก์ชันปิดอยู่ เปิดเองได้จากเมนู")
end

return Module