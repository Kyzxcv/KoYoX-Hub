--[[
    Fisch - game module for RVX Hub (core.lua)
    main.lua เรียก: local M = dofile/loadstring(...)();  M.Init(Window, WindUI)
    ตอนปิดสคริปต์: M.Unload()
    ไม่รวม: UI หลัก, ธีม, ปุ่มลอย, Anti-AFK (core มีอยู่แล้ว)
]]

local M = {}
local WindUI = nil

local HttpService      = game:GetService("HttpService")
local RunService       = game:GetService("RunService")
local Players          = game:GetService("Players")
local Workspace        = game:GetService("Workspace")
local Lighting         = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RS               = game:GetService("ReplicatedStorage")
local VIM              = game:GetService("VirtualInputManager")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")
local EventsFolder = RS:WaitForChild("events")

local SellEverythingFunc = EventsFolder:WaitForChild("selleverything")
local SellSingleFunc     = EventsFolder:FindFirstChild("Sell")

local fishLib = nil
pcall(function()
    fishLib = require(RS.shared.modules.library.fish)
end)

-- ── STATE ──────────────────────────────────────────────────────────────────────
local State = {
    AutoFish       = false,
    AutoCast       = false,
    AutoShake      = false,
    AutoReel       = false,
    AutoEquipRod   = false,
    CastPower      = 100,

    AutoSell       = false,
    SellInterval   = 30,
    SellAllBypass  = false,
    SelectedRarities = { Trash = true, Common = true, Uncommon = true, Unusual = true },

    WalkSpeed      = 16,
    JumpPower      = 50,
    InfJump        = false,
    Noclip         = false,
    WalkOnWater    = false,
    Fullbright     = false,

    SelectedIsland = "Moosewood (ท่าตกปลา Pier)",

    CastDebounce   = false,
    SellDebounce   = false,
}

local conns = {}
local runToken = nil
local waterPlatform = nil

-- ── TELEPORT DATA ──────────────────────────────────────────────────────────────
local IslandData = {
    ["Moosewood (ท่าตกปลา Pier)"]        = { pos = Vector3.new(357.46, 133.68, 238.47), look = Vector3.new(-0.959, 0, -0.281) },
    ["Moosewood (หมู่บ้านเริ่มต้น)"]       = { pos = Vector3.new(495, 150, 230) },
    ["Roslit Bay (อ่าวรอสลิต)"]            = { pos = Vector3.new(-1480, 133, 715) },
    ["Sunstone Island (เกาะซันสโตน)"]      = { pos = Vector3.new(-935, 132, -1125) },
    ["Terrapin Island (เกาะเต่า)"]         = { pos = Vector3.new(-170, 145, 1930) },
    ["Snowcap Island (เกาะหิมะ)"]          = { pos = Vector3.new(2620, 145, 2370) },
    ["Mushgrove Swamp (บึงเห็ด)"]          = { pos = Vector3.new(2430, 135, -680) },
    ["Forsaken Shores (ชายหาดร้าง)"]       = { pos = Vector3.new(-2485, 135, 1560) },
    ["Ancient Isle (เกาะโบราณ)"]           = { pos = Vector3.new(5880, 155, 340) },
    ["Statue of Sovereignty (รูปปั้น)"]    = { pos = Vector3.new(28, 135, -840) },
    ["The Depths (ใต้บาดาล)"]              = { pos = Vector3.new(954, -710, 1218) },
    ["Vertigo (เกาะเวอร์ติโก)"]            = { pos = Vector3.new(-118, -488, 1019) },
    ["Desolate Deep (ห้วงลึก)"]            = { pos = Vector3.new(-1655, -235, -2845) },
    ["Fish Merchant (คนรับซื้อปลา)"]       = { pos = Vector3.new(465, 151, 235) },
    ["Enchant Room (ห้องมนตรา)"]           = { pos = Vector3.new(1316, -401, -44) },
}

local IslandNames = {}
for _, name in ipairs({
    "Moosewood (ท่าตกปลา Pier)", "Moosewood (หมู่บ้านเริ่มต้น)", "Roslit Bay (อ่าวรอสลิต)",
    "Sunstone Island (เกาะซันสโตน)", "Terrapin Island (เกาะเต่า)", "Snowcap Island (เกาะหิมะ)",
    "Mushgrove Swamp (บึงเห็ด)", "Forsaken Shores (ชายหาดร้าง)", "Ancient Isle (เกาะโบราณ)",
    "Statue of Sovereignty (รูปปั้น)", "The Depths (ใต้บาดาล)", "Vertigo (เกาะเวอร์ติโก)",
    "Desolate Deep (ห้วงลึก)",
}) do
    table.insert(IslandNames, name)
end

local RarityList = { "Trash", "Common", "Uncommon", "Unusual", "Rare", "Legendary", "Mythical", "Exotic", "Secret" }

local function teleportTo(entry)
    pcall(function()
        local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if not hrp or not entry then return end
        if entry.look then
            hrp.CFrame = CFrame.new(entry.pos + Vector3.new(0, 1.5, 0), entry.pos + entry.look)
        else
            hrp.CFrame = CFrame.new(entry.pos + Vector3.new(0, 1.5, 0))
        end
    end)
end

-- ── ROD / FISH HELPERS ─────────────────────────────────────────────────────────
local function isRodTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if tool:FindFirstChild("values") and tool.values:FindFirstChild("casted") then return true end
    return string.find(string.lower(tool.Name), "rod") ~= nil
end

local function getRod()
    if LP.Character then
        for _, v in ipairs(LP.Character:GetChildren()) do
            if isRodTool(v) then return v end
        end
    end
    for _, v in ipairs(LP.Backpack:GetChildren()) do
        if isRodTool(v) then return v end
    end
    return nil
end

local function getFishRarity(tool)
    if fishLib and fishLib[tool.Name] and fishLib[tool.Name].Rarity then
        return fishLib[tool.Name].Rarity
    end
    local attr = tool:GetAttribute("Rarity")
    if attr then return tostring(attr) end
    local val = tool:FindFirstChild("Rarity")
    if val and val:IsA("StringValue") then return val.Value end
    return nil
end

local function isRarityAllowed(rarity)
    if not rarity then return false end
    if State.SellAllBypass then return true end
    local sel = State.SelectedRarities
    if type(sel) ~= "table" then return false end
    if sel[rarity] == true then return true end
    for _, v in pairs(sel) do
        if v == rarity then return true end
    end
    return false
end

-- ── SELL ───────────────────────────────────────────────────────────────────────
local function executeSell()
    if State.SellDebounce then return end
    State.SellDebounce = true

    pcall(function()
        if State.SellAllBypass then
            pcall(function() SellEverythingFunc:InvokeServer() end)
            return
        end

        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end

        local held = char:FindFirstChildOfClass("Tool")
        local items = {}

        local function collect(container)
            if not container then return end
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and not isRodTool(t) and isRarityAllowed(getFishRarity(t)) then
                    table.insert(items, t)
                end
            end
        end
        collect(LP.Backpack)
        collect(char)

        if #items == 0 then return end

        for _, fish in ipairs(items) do
            if fish.Parent then
                pcall(function()
                    hum:EquipTool(fish)
                    task.wait(0.12)
                    if SellSingleFunc then SellSingleFunc:InvokeServer() end
                    task.wait(0.08)
                end)
            end
        end

        if State.AutoEquipRod then
            local target = (held and held.Parent) and held or getRod()
            if target then pcall(function() hum:EquipTool(target) end) end
        end
    end)

    State.SellDebounce = false
end

-- ── REEL CONTROLLER HOOK (ล็อกแถบอัตโนมัติ) ─────────────────────────────────────
pcall(function()
    local rc = require(RS.client.legacyControllers:FindFirstChild("ReelController"))
    if rc and not rc._HookedRVX then
        rc._HookedRVX = true

        local oldIsInBar = rc.IsInBar
        rc.IsInBar = function(self, ...)
            if State.AutoReel then return true end
            return oldIsInBar(self, ...)
        end

        local oldUpdate = rc.Update
        rc.Update = function(self, dt)
            if State.AutoReel then self.barPosition = self.fishPosition end
            local res = oldUpdate(self, dt)
            if State.AutoReel then self.barPosition = self.fishPosition end
            return res
        end
    end
end)

-- ── SHAKE / REEL / CAST ────────────────────────────────────────────────────────
local function handleShake()
    local shakeUI = PlayerGui:FindFirstChild("shakeui")
    local safezone = shakeUI and shakeUI:FindFirstChild("safezone")
    if not safezone then return end

    for _, btn in ipairs(safezone:GetChildren()) do
        if (btn:IsA("ImageButton") or btn:IsA("TextButton")) and btn.Visible then
            pcall(function()
                if firesignal then
                    firesignal(btn.Activated)
                    firesignal(btn.MouseButton1Click)
                end
            end)
        end
    end
end

local function handleReel()
    local reelUI = PlayerGui:FindFirstChild("reel")
    if not reelUI then return end

    pcall(function()
        local rc = require(RS.client.legacyControllers:FindFirstChild("ReelController"))
        if rc and rc.ActiveReel and rc.ActiveReel.fishPosition then
            rc.ActiveReel.barPosition = rc.ActiveReel.fishPosition
        end
    end)

    local bar = reelUI:FindFirstChild("bar")
    local fish = bar and bar:FindFirstChild("fish")
    local playerbar = bar and bar:FindFirstChild("playerbar")
    if fish and playerbar then
        playerbar.Position = UDim2.fromScale(fish.Position.X.Scale, playerbar.Position.Y.Scale)
    end
end

local function handleCast()
    if State.CastDebounce then return end
    if PlayerGui:FindFirstChild("shakeui") or PlayerGui:FindFirstChild("reel") then return end

    local rod = getRod()
    if not rod then return end

    if rod.Parent == LP.Backpack and State.AutoEquipRod and LP.Character then
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:EquipTool(rod) end
        task.wait(0.5)
    end

    if rod.Parent ~= LP.Character then return end
    if rod:FindFirstChild("bobber") then return end
    if rod:FindFirstChild("values") and rod.values:FindFirstChild("casted") and rod.values.casted.Value == true then return end

    State.CastDebounce = true
    task.spawn(function()
        local done = false
        pcall(function()
            local gui = PlayerGui:FindFirstChild("FishButtonMobile")
            local btn = gui and gui:FindFirstChild("Frame") and gui.Frame:FindFirstChild("button")
            if btn and getconnections then
                local began = getconnections(btn.InputBegan)
                local ended = getconnections(btn.InputEnded)
                local mock = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown }
                if began[1] and began[1].Function then
                    task.spawn(began[1].Function, mock)
                    task.wait(math.clamp((State.CastPower / 100) * 0.55, 0.25, 0.6))
                    if ended[1] and ended[1].Function then
                        task.spawn(ended[1].Function, mock)
                    end
                    done = true
                end
            end
        end)

        if not done then
            pcall(function()
                if mouse1press and mouse1release then
                    mouse1press()
                    task.wait(0.4)
                    mouse1release()
                elseif VIM then
                    VIM:SendMouseButtonEvent(150, 500, 0, true, game, 0)
                    task.wait(0.4)
                    VIM:SendMouseButtonEvent(150, 500, 0, false, game, 0)
                end
            end)
        end

        task.wait(2.2)
        State.CastDebounce = false
    end)
end

-- ── MOVEMENT / WATER / VISUALS ─────────────────────────────────────────────────
local function applyBoostFPS()
    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 9e9
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") then
                v.Enabled = false
            end
        end
    end)
end

local function destroyWaterPlatform()
    if waterPlatform then
        pcall(function() waterPlatform:Destroy() end)
        waterPlatform = nil
    end
end

-- ── LOOPS ──────────────────────────────────────────────────────────────────────
local function startLoops(token)
    local function alive() return runToken == token end

    table.insert(conns, RunService.Stepped:Connect(function()
        if not alive() then return end
        local char = LP.Character
        if not char then return end

        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            if State.WalkSpeed ~= 16 then hum.WalkSpeed = State.WalkSpeed end
            if State.JumpPower ~= 50 then hum.JumpPower = State.JumpPower end
        end

        if State.Noclip then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end

        if State.WalkOnWater then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                if not waterPlatform then
                    waterPlatform = Instance.new("Part")
                    waterPlatform.Name = "RVX_WaterWalk"
                    waterPlatform.Size = Vector3.new(24, 1.2, 24)
                    waterPlatform.Anchored = true
                    waterPlatform.CanCollide = true
                    waterPlatform.Transparency = 1
                    waterPlatform.Parent = Workspace
                end
                local p = hrp.Position
                if p.Y > 120 then
                    waterPlatform.CFrame = CFrame.new(p.X, 127.2 - 0.6, p.Z)
                else
                    waterPlatform.CFrame = CFrame.new(p.X, -9999, p.Z)
                end
            end
        else
            destroyWaterPlatform()
        end
    end))

    table.insert(conns, UserInputService.JumpRequest:Connect(function()
        if not alive() or not State.InfJump or not LP.Character then return end
        local hum = LP.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end))

    table.insert(conns, RunService.RenderStepped:Connect(function()
        if not alive() or not State.Fullbright then return end
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    end))

    task.spawn(function()
        while alive() do
            if State.AutoFish or State.AutoShake then handleShake() end
            if State.AutoFish or State.AutoReel then handleReel() end
            if State.AutoFish or State.AutoCast then handleCast() end
            task.wait(0.06)
        end
    end)

    task.spawn(function()
        while alive() do
            if State.AutoSell then executeSell() end
            task.wait(State.SellInterval)
        end
    end)
end

-- ── SAVED SPOTS (บันทึกตำแหน่งที่ยืน) ─────────────────────────────────────────
local SPOT_FILE = "RVXHUB_FISCH_SPOTS.json"
local spots = {}
local selectedSpot = nil
local spotDropdown = nil
local spotNameValue = ""

local function notify(text)
    pcall(function()
        if WindUI then
            WindUI:Notify({ Title = "Fisch", Content = tostring(text), Duration = 3 })
        end
    end)
end

local function loadSpots()
    pcall(function()
        if isfile and readfile and isfile(SPOT_FILE) then
            local data = HttpService:JSONDecode(readfile(SPOT_FILE))
            if type(data) == "table" then spots = data end
        end
    end)
end

local function saveSpots()
    pcall(function()
        if writefile then
            writefile(SPOT_FILE, HttpService:JSONEncode(spots))
        end
    end)
end

local function spotNames()
    local names = {}
    for _, s in ipairs(spots) do table.insert(names, s.name) end
    return names
end

local function findSpot(name)
    for i, s in ipairs(spots) do
        if s.name == name then return s, i end
    end
    return nil, nil
end

local function refreshSpotDropdown(selectName)
    if not spotDropdown then return end
    pcall(function() spotDropdown:Refresh(spotNames()) end)
    if selectName then
        pcall(function() spotDropdown:Select(selectName) end)
    end
end

-- ชื่อซ้ำ = อัปเดตตำแหน่งของจุดเดิม
local function saveCurrentSpot()
    local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return false, "ยังไม่มีตัวละคร"
    end

    local name = spotNameValue
    if name == "" then
        name = "จุดที่ " .. (#spots + 1)
    end

    local p = hrp.Position
    local entry = { name = name, x = p.X, y = p.Y, z = p.Z }
    local _, idx = findSpot(name)
    if idx then
        spots[idx] = entry
    else
        table.insert(spots, entry)
    end

    selectedSpot = name
    saveSpots()
    refreshSpotDropdown(name)
    return true, name
end

local function teleportToSpot(name)
    local s = findSpot(name)
    if not s then return false, "ไม่พบจุดนี้" end
    teleportTo({ pos = Vector3.new(s.x, s.y, s.z) })
    return true, name
end

local function deleteSpot(name)
    local _, idx = findSpot(name)
    if not idx then return false, "ไม่พบจุดนี้" end
    table.remove(spots, idx)
    if selectedSpot == name then selectedSpot = nil end
    saveSpots()
    refreshSpotDropdown(nil)
    return true, name
end

-- ── UI ─────────────────────────────────────────────────────────────────────────
local function buildUI(Window)
    local parent = Window.RVXGameSection or Window
    loadSpots()

    -- ฟาร์มหลัก
    local FarmTab = parent:Tab({ Title = "ฟาร์มหลัก", Icon = "zap" })
    FarmTab:Section({ Title = "ตกปลาอัตโนมัติ", TextSize = 18 })

    FarmTab:Toggle({
        Title = "ตกปลาอัตโนมัติ (Auto Fish)",
        Desc = "หยิบคันเบ็ด เหวี่ยง เขย่า และดึงปลาอัตโนมัติ",
        Value = false,
        Flag = "FISCH_AUTO_FISH",
        Callback = function(v)
            State.AutoFish = v
            State.AutoEquipRod = v
            State.AutoCast = v
            State.AutoShake = v
            State.AutoReel = v
        end,
    })

    FarmTab:Slider({
        Title = "พลังการเหวี่ยงเบ็ด (%)",
        Desc = "ค่ามาตรฐาน 100%",
        Step = 1,
        Value = { Min = 20, Max = 100, Default = 100 },
        Flag = "FISCH_CAST_POWER",
        Callback = function(v)
            State.CastPower = tonumber(v) or 100
        end,
    })

    FarmTab:Section({ Title = "ขายปลาอัตโนมัติ", TextSize = 18 })

    FarmTab:Toggle({
        Title = "ขายปลาอัตโนมัติตามเวลา (Auto Sell)",
        Desc = "ขายปลาตามระดับที่เลือกทุกช่วงเวลาที่ตั้งไว้",
        Value = false,
        Flag = "FISCH_AUTO_SELL",
        Callback = function(v) State.AutoSell = v end,
    })

    FarmTab:Toggle({
        Title = "ขายปลาทั้งหมดไม่สนระดับ",
        Value = false,
        Flag = "FISCH_SELL_ALL",
        Callback = function(v) State.SellAllBypass = v end,
    })

    FarmTab:Dropdown({
        Title = "ระดับปลาที่ต้องการขาย",
        Values = RarityList,
        Multi = true,
        Value = { "Trash", "Common", "Uncommon", "Unusual" },
        Flag = "FISCH_RARITIES",
        Callback = function(v)
            local set = {}
            if type(v) == "table" then
                for _, name in ipairs(v) do set[name] = true end
            end
            State.SelectedRarities = set
        end,
    })

    FarmTab:Slider({
        Title = "ความถี่ในการขาย (วินาที)",
        Step = 1,
        Value = { Min = 10, Max = 300, Default = 30 },
        Flag = "FISCH_SELL_INTERVAL",
        Callback = function(v)
            State.SellInterval = tonumber(v) or 30
        end,
    })

    FarmTab:Button({
        Title = "ขายปลาตามเงื่อนไขทันที",
        Callback = function() executeSell() end,
    })

    -- เทเลพอร์ต
    local TpTab = parent:Tab({ Title = "เทเลพอร์ตเกาะ", Icon = "map-pin" })
    TpTab:Section({ Title = "เกาะต่างๆ", TextSize = 18 })

    TpTab:Dropdown({
        Title = "เลือกเกาะปลายทาง",
        Values = IslandNames,
        Value = State.SelectedIsland,
        Flag = "FISCH_ISLAND",
        Callback = function(v)
            if type(v) == "string" then State.SelectedIsland = v end
        end,
    })

    TpTab:Button({
        Title = "วาร์ปไปยังเกาะที่เลือก",
        Callback = function()
            teleportTo(IslandData[State.SelectedIsland])
        end,
    })

    TpTab:Section({ Title = "จุดสำคัญ", TextSize = 18 })

    TpTab:Button({
        Title = "วาร์ปไปหาคนรับซื้อปลา",
        Callback = function() teleportTo(IslandData["Fish Merchant (คนรับซื้อปลา)"]) end,
    })

    TpTab:Button({
        Title = "วาร์ปไปห้องมนตรา",
        Callback = function() teleportTo(IslandData["Enchant Room (ห้องมนตรา)"]) end,
    })

    TpTab:Section({ Title = "จุดที่บันทึกไว้ (Saved Spots)", TextSize = 18 })

    TpTab:Input({
        Title = "ชื่อจุดที่จะบันทึก",
        Desc = "เว้นว่างได้ ระบบจะตั้งชื่อให้เอง",
        Placeholder = "เช่น ท่าตกประจำ",
        Value = "",
        Callback = function(v) spotNameValue = tostring(v or "") end,
    })

    TpTab:Button({
        Title = "บันทึกตำแหน่งปัจจุบัน",
        Callback = function()
            local ok, result = saveCurrentSpot()
            notify(ok and ("บันทึกแล้ว: " .. result) or result)
        end,
    })

    spotDropdown = TpTab:Dropdown({
        Title = "เลือกจุดที่บันทึก",
        Values = spotNames(),
        Callback = function(v)
            if type(v) == "string" then selectedSpot = v end
        end,
    })

    TpTab:Button({
        Title = "วาร์ปไปจุดที่เลือก",
        Callback = function()
            if not selectedSpot then return notify("ยังไม่ได้เลือกจุด") end
            local ok, result = teleportToSpot(selectedSpot)
            if not ok then notify(result) end
        end,
    })

    TpTab:Button({
        Title = "ลบจุดที่เลือก",
        Callback = function()
            if not selectedSpot then return notify("ยังไม่ได้เลือกจุด") end
            local ok, result = deleteSpot(selectedSpot)
            notify(ok and ("ลบแล้ว: " .. result) or result)
        end,
    })

    -- ผู้เล่น
    local PlayerTab = parent:Tab({ Title = "ผู้เล่น & ความเร็ว", Icon = "user" })
    PlayerTab:Section({ Title = "การเคลื่อนที่", TextSize = 18 })

    PlayerTab:Slider({
        Title = "ความเร็วเดิน (WalkSpeed)",
        Step = 1,
        Value = { Min = 16, Max = 120, Default = 16 },
        Flag = "FISCH_WALKSPEED",
        Callback = function(v) State.WalkSpeed = tonumber(v) or 16 end,
    })

    PlayerTab:Slider({
        Title = "พลังการกระโดด (JumpPower)",
        Step = 1,
        Value = { Min = 50, Max = 200, Default = 50 },
        Flag = "FISCH_JUMPPOWER",
        Callback = function(v) State.JumpPower = tonumber(v) or 50 end,
    })

    PlayerTab:Toggle({
        Title = "กระโดดไม่จำกัด (Infinite Jump)",
        Value = false,
        Flag = "FISCH_INFJUMP",
        Callback = function(v) State.InfJump = v end,
    })

    PlayerTab:Toggle({
        Title = "เดินทะลุกำแพง (Noclip)",
        Value = false,
        Flag = "FISCH_NOCLIP",
        Callback = function(v) State.Noclip = v end,
    })

    PlayerTab:Toggle({
        Title = "เดินบนผิวน้ำ (Walk on Water)",
        Desc = "สร้างแท่นล่องหนบนผิวน้ำ",
        Value = false,
        Flag = "FISCH_WATERWALK",
        Callback = function(v) State.WalkOnWater = v end,
    })

    PlayerTab:Section({ Title = "การแสดงผล", TextSize = 18 })

    PlayerTab:Toggle({
        Title = "สว่างชัดทั้งแมพ (Fullbright)",
        Value = false,
        Flag = "FISCH_FULLBRIGHT",
        Callback = function(v) State.Fullbright = v end,
    })

    PlayerTab:Button({
        Title = "ลดเงาและเอฟเฟกต์ (Boost FPS)",
        Desc = "ปิดเงา อนุภาค และหมอก เพื่อเพิ่มเฟรมเรต",
        Callback = function() applyBoostFPS() end,
    })
end

-- ── PUBLIC API ─────────────────────────────────────────────────────────────────
function M.Init(Window, UI)
    M.Unload()
    WindUI = UI
    runToken = HttpService:GenerateGUID(false)
    buildUI(Window)
    startLoops(runToken)
end

function M.Unload()
    runToken = nil
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    destroyWaterPlatform()
    State.AutoFish, State.AutoCast, State.AutoShake = false, false, false
    State.AutoReel, State.AutoEquipRod, State.AutoSell = false, false, false
    State.InfJump, State.Noclip, State.WalkOnWater, State.Fullbright = false, false, false, false
end

return M