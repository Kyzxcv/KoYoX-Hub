--====================================================================
--  KOYOX BUILD A BOAT FOR TREASURE v1.0 | Kuromi Velvet Edition
--  PlaceId: 537413528 | GameId: 210851291
--  Powered by KoYoX_UI.lua + KoYoX_WindAdapter.lua
--  Hotkeys: [RightShift] Minimize to Bubble | [End] Silent Stealth Hide
--====================================================================

local Players         = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local RunService      = game:GetService("RunService")

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_BABFT_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_BABFT_SHUTDOWN, true)
    env.__KOYOX_BABFT_SHUTDOWN = nil
    task.wait(0.05)
end

-- Load Shared KoYoX WindUI->Velvet Adapter
local WindAdapter = nil
for _, ap in ipairs({ "KoYoX/KoYoX_WindAdapter.lua", "KoYoX_WindAdapter.lua" }) do
    if loadfile and isfile and isfile(ap) then
        local fn, err = loadfile(ap)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.Create) == "function" then
                WindAdapter = res
                break
            else
                warn("[BABFT] WindAdapter load error: " .. tostring(res))
            end
        else
            warn("[BABFT] WindAdapter compile error: " .. tostring(err))
        end
    end
end
if not WindAdapter then
    warn("[BABFT] Missing KoYoX/KoYoX_WindAdapter.lua!")
    return
end

local Win, Window, WindUI, finalizeAndShow, KoYoXUI = WindAdapter.Create({
    GuiName      = "KoYoX_BABFT_UI",
    Title        = "BUILD A BOAT",
    Subtitle     = "VELVET EDITION",
    Version      = "v1.0",
    Badge        = "FARM",
    BubbleTag    = "BOAT",
    NavTitle     = "BABFT",
    NavIcon      = "globe",
    Width        = 900,
    Height       = 560,
    Splash       = true,
    DisplayOrder = 100048,
})

local T = Win.Theme
local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
local Bold, Medium, Black = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.GothamBlack

local Config = (env and env.BABFT_Config) or {
    AutoFarm = false,
    AutoClaim = true,
}
if env then env.BABFT_Config = Config end

local alive = true
local connections = {}

local function notify(title, content)
    WindUI:Notify({ Title = tostring(title or "Build A Boat"), Content = tostring(content or "") })
end

-- Invisible support platform for smooth stage traversal
local Platform = Instance.new("Part")
Platform.Name = "KoYoX_BABFT_FarmPlatform"
Platform.Size = Vector3.new(10, 1, 10)
Platform.Anchored = true
Platform.CanCollide = true
Platform.Transparency = 1
Platform.Parent = workspace

local function GetRoot()
    local char = LP.Character or LP.CharacterAdded:Wait()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid()
    local char = LP.Character or LP.CharacterAdded:Wait()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function MovePlatformTo(targetCFrame)
    if Platform and Platform.Parent then
        Platform.CFrame = targetCFrame - Vector3.new(0, 3, 0)
    end
end

-- ====================================================================
-- Kuromi Velvet Floating Farm Statistics HUD (Matches Theme!)
-- ====================================================================
local GOLD_NAMES = { gold = true, coins = true, coin = true, money = true, cash = true, treasure = true }

local function findGoldValue()
    local preferred = {
        LP:FindFirstChild("leaderstats"),
        LP:FindFirstChild("Data"),
        LP:FindFirstChild("Stats"),
        LP:FindFirstChild("PlayerData"),
    }
    for _, container in ipairs(preferred) do
        if container then
            local direct = container:FindFirstChild("Gold")
            if direct and (direct:IsA("IntValue") or direct:IsA("NumberValue")) then return direct end
            for _, obj in ipairs(container:GetDescendants()) do
                if (obj:IsA("IntValue") or obj:IsA("NumberValue")) and GOLD_NAMES[string.lower(obj.Name)] then
                    return obj
                end
            end
        end
    end
    for _, obj in ipairs(LP:GetDescendants()) do
        if (obj:IsA("IntValue") or obj:IsA("NumberValue")) and GOLD_NAMES[string.lower(obj.Name)] then
            return obj
        end
    end
    return nil
end

local function formatNumber(n)
    n = tonumber(n) or 0
    local sign = n < 0 and "-" or ""
    n = math.abs(n)
    if n >= 1e9 then return sign .. string.format("%.2fB", n / 1e9) end
    if n >= 1e6 then return sign .. string.format("%.2fM", n / 1e6) end
    if n >= 1e3 then return sign .. string.format("%.1fK", n / 1e3) end
    return sign .. tostring(math.floor(n + 0.5))
end

local function formatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor((seconds % 3600) / 60), seconds % 60)
end

local StatsCard = new("Frame", {
    Name = "BABFT_VelvetStats", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 82),
    Size = UDim2.fromOffset(258, 128), BackgroundColor3 = T.Card, BackgroundTransparency = 0.06,
    BorderSizePixel = 0, Visible = false, ZIndex = 65, Parent = Win.Gui,
}, { corner(16), stroke(T.Accent2, 1.4, 0.25) })
local StatsStroke = StatsCard:FindFirstChildOfClass("UIStroke")

new("Frame", {
    Position = UDim2.fromOffset(14, 15), Size = UDim2.fromOffset(8, 8),
    BackgroundColor3 = T.Mint, BorderSizePixel = 0, Parent = StatsCard,
}, { corner(99) })
mkLabel(StatsCard, "FARM STATISTICS", 11, T.Text, Black, { Position = UDim2.fromOffset(28, 10), Size = UDim2.new(1, -68, 0, 18) })
local statsClose = Win.IconButton(StatsCard, "close", 22, UDim2.new(1, -30, 0, 8), T.Rose, T.Side, 0.50)
statsClose.MouseButton1Click:Connect(function() StatsCard.Visible = false end)

local StatsRate    = mkLabel(StatsCard, "Gold / Hour :  --", 12, T.Accent2, Bold, { Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 20) })
local StatsGained  = mkLabel(StatsCard, "Gained      :  0", 11, T.Mint, Medium, { Position = UDim2.fromOffset(14, 63), Size = UDim2.new(1, -28, 0, 18) })
local StatsRuntime = mkLabel(StatsCard, "Runtime     :  00:00:00", 11, T.Sub, Medium, { Position = UDim2.fromOffset(14, 83), Size = UDim2.new(1, -28, 0, 18) })
local StatsStatus  = mkLabel(StatsCard, "Status      :  Idle", 10, T.Dim, Medium, { Position = UDim2.fromOffset(14, 103), Size = UDim2.new(1, -28, 0, 16) })

Win.OnThemeChanged(function()
    StatsCard.BackgroundColor3 = T.Card
    if StatsStroke then StatsStroke.Color = T.Accent2 end
    StatsRate.TextColor3 = T.Accent2
end)

local StatsStartTime = 0
local StatsStartGold = nil

local function resetStats()
    local val = findGoldValue()
    StatsStartTime = os.clock()
    StatsStartGold = val and tonumber(val.Value) or nil
    StatsRate.Text = StatsStartGold and "Gold / Hour :  0" or "Gold / Hour :  detecting..."
    StatsGained.Text = "Gained      :  0"
    StatsRuntime.Text = "Runtime     :  00:00:00"
    StatsStatus.Text = StatsStartGold and "Status      :  Farming..." or "Status      :  Finding Gold..."
end

task.spawn(function()
    while alive do
        task.wait(1)
        if not alive or not Config.AutoFarm then continue end
        pcall(function()
            local now = os.clock()
            local elapsed = math.max(1, now - StatsStartTime)
            local val = findGoldValue()
            local curGold = val and tonumber(val.Value) or nil
            if not StatsStartGold and curGold then
                StatsStartGold = curGold
                StatsStartTime = now
                elapsed = 1
            end
            if curGold and StatsStartGold then
                local gained = math.max(0, curGold - StatsStartGold)
                local rate = gained * 3600 / elapsed
                StatsRate.Text = "Gold / Hour :  " .. formatNumber(rate)
                StatsGained.Text = "Gained      :  +" .. formatNumber(gained)
                StatsStatus.Text = "Status      :  Farming CaveStage 1-10"
            else
                StatsRate.Text = "Gold / Hour :  detecting..."
                StatsStatus.Text = "Status      :  Gold value not found"
            end
            StatsRuntime.Text = "Runtime     :  " .. formatTime(elapsed)
        end)
    end
end)

-- ====================================================================
-- Tabs Built via Shared WindUI -> KoYoX Velvet Adapter
-- ====================================================================
local BuildTab = Window:Tab({ Title = "Build A Boat", Icon = "ship", Desc = "Auto Gold Farm (Stage 1-10) & Auto Claim" })

BuildTab:Section({ Title = "GOLD FARMING" })

BuildTab:Toggle({
    Title = "Auto Farm Gold (CaveStage 1-10)",
    Value = Config.AutoFarm == true,
    Callback = function(v)
        Config.AutoFarm = (v == true)
        if Config.AutoFarm then
            resetStats()
            StatsCard.Visible = (not Win.IsStealthHidden())
            notify("Auto Farm Gold", "Enabled - Farming stages 1-10!")
        else
            StatsCard.Visible = false
            notify("Auto Farm Gold", "Disabled")
        end
    end,
})

BuildTab:Toggle({
    Title = "Auto Claim Gold Chest / Popup",
    Value = Config.AutoClaim ~= false,
    Callback = function(v)
        Config.AutoClaim = (v == true)
        notify("Auto Claim", Config.AutoClaim and "Enabled" or "Disabled")
    end,
})

BuildTab:Section({ Title = "UTILITY TOOLS" })

BuildTab:Button({
    Title = "Show / Hide Farm Statistics HUD",
    Icon = "eye",
    Callback = function()
        StatsCard.Visible = not StatsCard.Visible
    end,
})

BuildTab:Button({
    Title = "Reset Farm Platform Position",
    Icon = "pin",
    Callback = function()
        if Platform and Platform.Parent then
            Platform.Position = Vector3.new(0, 0, 0)
            notify("Farm Platform", "Reset to origin")
        end
    end,
})

BuildTab:Button({
    Title = "Rejoin Server",
    Icon = "bolt",
    Callback = function()
        notify("Teleporting", "Rejoining server...")
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end,
})

-- ====================================================================
-- Core Farm Loops & Clean Shutdown Hook
-- ====================================================================
Win.OnStealthChanged(function(hidden)
    if hidden then
        StatsCard.Visible = false
    elseif Config.AutoFarm then
        StatsCard.Visible = true
    end
end)

Win.OnDestroy(function()
    if not alive then return end
    alive = false
    Config.AutoFarm = false
    Config.AutoClaim = false
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    table.clear(connections)
    if Platform and Platform.Parent then pcall(function() Platform:Destroy() end) end
    if env and env.__KOYOX_BABFT_SHUTDOWN == Win.Destroy then env.__KOYOX_BABFT_SHUTDOWN = nil end
end)
if env then env.__KOYOX_BABFT_SHUTDOWN = Win.Destroy end

-- Auto Claim loop
task.spawn(function()
    while alive do
        task.wait(0.35)
        if Config.AutoClaim or Config.AutoFarm then
            pcall(function()
                local pg = LP:FindFirstChild("PlayerGui")
                if not pg then return end
                for _, v in ipairs(pg:GetDescendants()) do
                    if not (v:IsA("TextButton") or v:IsA("ImageButton")) then continue end
                    local txt = ""
                    pcall(function() txt = tostring(v.Text or "") end)
                    if string.find(string.lower(txt), "claim", 1, true) then
                        local gcFn = (env and env.getconnections) or getconnections
                        if type(gcFn) == "function" then
                            pcall(function() for _, c in ipairs(gcFn(v.MouseButton1Click)) do pcall(function() c:Fire() end) end end)
                            pcall(function() for _, c in ipairs(gcFn(v.Activated)) do pcall(function() c:Fire() end) end end)
                        else
                            pcall(function() v:Activate() end)
                        end
                    end
                end
            end)
        end
    end
end)

-- Character Noclip during farm traversal
table.insert(connections, RunService.Stepped:Connect(function()
    if not alive or not Config.AutoFarm then return end
    pcall(function()
        local char = LP.Character
        if not char then return end
        for _, part in ipairs(char:GetChildren()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                part.CanCollide = false
            end
        end
    end)
end))

-- Main Stage 1-10 -> Treasure Gold Farm Loop
task.spawn(function()
    while alive do
        task.wait(0.5)
        if not Config.AutoFarm then continue end
        pcall(function()
            local hrp = GetRoot()
            local hum = GetHumanoid()
            if not hrp or not hum or hum.Health <= 0 then return end
            local boatStages = workspace:FindFirstChild("BoatStages")
            local stages = boatStages and boatStages:FindFirstChild("NormalStages")
            if not stages then return end

            for i = 1, 10 do
                if not alive or not Config.AutoFarm then break end
                local stageFolder = stages:FindFirstChild("CaveStage" .. tostring(i))
                local darkPart = stageFolder and stageFolder:FindFirstChild("DarknessPart")
                if darkPart then
                    local targetCF = darkPart.CFrame + Vector3.new(0, 3, 0)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    MovePlatformTo(targetCF)
                    hrp.CFrame = targetCF
                    task.wait(2.3)
                end
            end

            if alive and Config.AutoFarm then
                local theEnd = stages:FindFirstChild("TheEnd")
                local chest = theEnd and theEnd:FindFirstChild("GoldenChest")
                local trigger = chest and chest:FindFirstChild("Trigger")
                local treasureCF = (trigger and trigger:IsA("BasePart") and (trigger.CFrame + Vector3.new(0, 2, 0)))
                    or CFrame.new(-55.7, -356.7, 9492.4)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                MovePlatformTo(treasureCF)
                hrp.CFrame = treasureCF
                task.wait(2.5)

                if Platform and Platform.Parent then Platform.Position = Vector3.new(0, -1000, 0) end
                hrp.CFrame = CFrame.new(hrp.Position.X, -500, hrp.Position.Z)

                local respawned = false
                local conn
                conn = LP.CharacterAdded:Connect(function()
                    respawned = true
                    pcall(function() conn:Disconnect() end)
                end)
                table.insert(connections, conn)

                local timeout = 0
                while alive and Config.AutoFarm and not respawned and timeout < 15 do
                    task.wait(0.25)
                    timeout = timeout + 0.25
                end
                task.wait(1.5)
            end
        end)
    end
end)

finalizeAndShow()
notify("Build A Boat", "Ready on KoYoX Velvet UI!")
