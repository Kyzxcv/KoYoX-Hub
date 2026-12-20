-- Shinobi Origins Auto Roll & Auto Farm Loader (by KoYoX)
-- Run in Real Executor: loadfile("ShinobiOrigins/loader.lua")()

local BASE = (isfile and isfile("KoYoX/ShinobiOrigins/01_core.lua")) and "KoYoX/ShinobiOrigins/" or "ShinobiOrigins/"
local MODULES = {
    "01_core.lua",
    "02_farm.lua",
    "03_ui.lua",
}

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local env = (getgenv and getgenv()) or _G
local isHotReload = (env and type(env.__SO_HOT_STATE) == "table")

-- Shutdown any existing instance cleanly before reloading
if env and type(env.__SO_SHUTDOWN) == "function" then
    pcall(env.__SO_SHUTDOWN)
    task.wait(0.08)
end

local shared = {
    BASE = BASE,
    MODULES = MODULES,
}

if readfile and isfile and isfile(BASE .. "build.txt") then
    local okB, b = pcall(readfile, BASE .. "build.txt")
    shared.BuildStamp = (okB and type(b) == "string") and b:gsub("%s+", "") or "1"
else
    shared.BuildStamp = "1"
end

-- Pre-resolve KoYoX logo custom asset
local assetFn = env and (env.getcustomasset or env.getsynasset)
local logoUri = nil
if type(assetFn) == "function" and isfile and isfile(BASE .. "koyox_logo.png") then
    local okA, uri = pcall(assetFn, BASE .. "koyox_logo.png")
    if okA and type(uri) == "string" and uri ~= "" then
        logoUri = uri
    end
end
shared.KoYoXLogoUri = logoUri

-- KoYoX Startup Loading Splash (skipped during silent Auto Hot-Reload)
local splashGui, splashCard, splashScale, splashFill, splashStatus, splashPct, splashBackdrop
local splashConn
local splashStart = os.clock()

local function setSplashProgress(ratio, text)
    if splashFill then
        TweenService:Create(splashFill, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(math.clamp(ratio, 0, 1), 0, 1, 0),
        }):Play()
    end
    if splashPct then
        splashPct.Text = tostring(math.floor(math.clamp(ratio, 0, 1) * 100 + 0.5)) .. "%"
    end
    if splashStatus and text then
        splashStatus.Text = tostring(text)
    end
end

if not isHotReload then
    shared.DeferOpenWindow = true
    local guiParent = nil
    local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
    if okGh and gh then
        guiParent = gh
    else
        local lp = Players.LocalPlayer
        guiParent = (lp and lp:FindFirstChild("PlayerGui")) or CoreGui
    end

    for _, r in ipairs({ guiParent, CoreGui }) do
        local oldS = r and r:FindFirstChild("SO_KoYoXSplash")
        if oldS then pcall(function() oldS:Destroy() end) end
    end

    splashGui = Instance.new("ScreenGui")
    splashGui.Name = "SO_KoYoXSplash"
    splashGui.IgnoreGuiInset = true
    splashGui.ResetOnSpawn = false
    splashGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    splashGui.DisplayOrder = 2147483000
    splashGui.Parent = guiParent

    splashBackdrop = Instance.new("Frame")
    splashBackdrop.Size = UDim2.fromScale(1, 1)
    splashBackdrop.BackgroundColor3 = Color3.fromRGB(5, 4, 12)
    splashBackdrop.BackgroundTransparency = 1
    splashBackdrop.BorderSizePixel = 0
    splashBackdrop.Parent = splashGui
    TweenService:Create(splashBackdrop, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        BackgroundTransparency = 0.42,
    }):Play()

    splashCard = Instance.new("Frame")
    splashCard.AnchorPoint = Vector2.new(0.5, 0.5)
    splashCard.Position = UDim2.fromScale(0.5, 0.5)
    splashCard.Size = UDim2.fromOffset(352, 224)
    splashCard.BackgroundColor3 = Color3.fromRGB(13, 11, 24)
    splashCard.BackgroundTransparency = 0.04
    splashCard.BorderSizePixel = 0
    splashCard.Parent = splashGui
    Instance.new("UICorner", splashCard).CornerRadius = UDim.new(0, 18)

    splashScale = Instance.new("UIScale")
    splashScale.Scale = 0.84
    splashScale.Parent = splashCard
    TweenService:Create(splashScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1,
    }):Play()

    local cardStroke = Instance.new("UIStroke")
    cardStroke.Color = Color3.fromRGB(168, 85, 247)
    cardStroke.Thickness = 1.6
    cardStroke.Transparency = 0.15
    cardStroke.Parent = splashCard

    local strokeGrad = Instance.new("UIGradient")
    strokeGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(192, 132, 252)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(99, 102, 241)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
    })
    strokeGrad.Parent = cardStroke

    local glowOrb = Instance.new("Frame")
    glowOrb.AnchorPoint = Vector2.new(0.5, 0.5)
    glowOrb.Position = UDim2.new(0.5, 0, 0, 74)
    glowOrb.Size = UDim2.fromOffset(170, 90)
    glowOrb.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
    glowOrb.BackgroundTransparency = 0.86
    glowOrb.BorderSizePixel = 0
    glowOrb.Parent = splashCard
    Instance.new("UICorner", glowOrb).CornerRadius = UDim.new(1, 0)

    local logoScale
    if logoUri then
        local logoImg = Instance.new("ImageLabel")
        logoImg.AnchorPoint = Vector2.new(0.5, 0.5)
        logoImg.Position = UDim2.new(0.5, 0, 0, 74)
        logoImg.Size = UDim2.fromOffset(186, 106)
        logoImg.BackgroundTransparency = 1
        logoImg.Image = logoUri
        logoImg.ScaleType = Enum.ScaleType.Fit
        logoImg.Parent = splashCard
        logoScale = Instance.new("UIScale")
        logoScale.Scale = 1
        logoScale.Parent = logoImg
    else
        local logoTxt = Instance.new("TextLabel")
        logoTxt.AnchorPoint = Vector2.new(0.5, 0.5)
        logoTxt.Position = UDim2.new(0.5, 0, 0, 74)
        logoTxt.Size = UDim2.fromOffset(220, 64)
        logoTxt.BackgroundTransparency = 1
        logoTxt.Font = Enum.Font.GothamBlack
        logoTxt.Text = "KoYoX"
        logoTxt.TextColor3 = Color3.fromRGB(196, 181, 253)
        logoTxt.TextSize = 36
        logoTxt.Parent = splashCard
        logoScale = Instance.new("UIScale")
        logoScale.Scale = 1
        logoScale.Parent = logoTxt
    end

    local brandLbl = Instance.new("TextLabel")
    brandLbl.AnchorPoint = Vector2.new(0.5, 0)
    brandLbl.Position = UDim2.new(0.5, 0, 0, 134)
    brandLbl.Size = UDim2.new(1, -32, 0, 18)
    brandLbl.BackgroundTransparency = 1
    brandLbl.Font = Enum.Font.GothamBold
    brandLbl.Text = "SHINOBI ORIGINS · BY KOYOX"
    brandLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
    brandLbl.TextSize = 13
    brandLbl.Parent = splashCard

    splashStatus = Instance.new("TextLabel")
    splashStatus.AnchorPoint = Vector2.new(0, 0)
    splashStatus.Position = UDim2.new(0, 24, 0, 162)
    splashStatus.Size = UDim2.new(1, -96, 0, 16)
    splashStatus.BackgroundTransparency = 1
    splashStatus.Font = Enum.Font.Gotham
    splashStatus.Text = "Initializing system..."
    splashStatus.TextColor3 = Color3.fromRGB(148, 163, 184)
    splashStatus.TextSize = 11
    splashStatus.TextXAlignment = Enum.TextXAlignment.Left
    splashStatus.Parent = splashCard

    splashPct = Instance.new("TextLabel")
    splashPct.AnchorPoint = Vector2.new(1, 0)
    splashPct.Position = UDim2.new(1, -24, 0, 162)
    splashPct.Size = UDim2.fromOffset(48, 16)
    splashPct.BackgroundTransparency = 1
    splashPct.Font = Enum.Font.GothamBold
    splashPct.Text = "0%"
    splashPct.TextColor3 = Color3.fromRGB(167, 139, 250)
    splashPct.TextSize = 11
    splashPct.TextXAlignment = Enum.TextXAlignment.Right
    splashPct.Parent = splashCard

    local track = Instance.new("Frame")
    track.AnchorPoint = Vector2.new(0.5, 0)
    track.Position = UDim2.new(0.5, 0, 0, 184)
    track.Size = UDim2.new(1, -48, 0, 7)
    track.BackgroundColor3 = Color3.fromRGB(30, 27, 48)
    track.BorderSizePixel = 0
    track.Parent = splashCard
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    splashFill = Instance.new("Frame")
    splashFill.Size = UDim2.new(0.05, 0, 1, 0)
    splashFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
    splashFill.BorderSizePixel = 0
    splashFill.Parent = track
    Instance.new("UICorner", splashFill).CornerRadius = UDim.new(1, 0)

    local fillGrad = Instance.new("UIGradient")
    fillGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 85, 247)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
    })
    fillGrad.Parent = splashFill

    splashConn = RunService.RenderStepped:Connect(function(dt)
        if not splashGui or not splashGui.Parent then return end
        local elapsed = os.clock() - splashStart
        strokeGrad.Rotation = (strokeGrad.Rotation + dt * 75) % 360
        if logoScale then
            logoScale.Scale = 1 + math.sin(elapsed * 4.5) * 0.03
        end
        glowOrb.BackgroundTransparency = 0.84 + math.sin(elapsed * 4.5) * 0.05
    end)

    setSplashProgress(0.10, "Initializing KoYoX...")
end

local STEP_LABELS = {
    "Loading Core & Auto Roll...",
    "Loading Auto Farm & Combat...",
    "Building KoYoX UI...",
}

for idx, file in ipairs(MODULES) do
    local path = BASE .. file
    local src = readfile and readfile(path)
    assert(src and src ~= "", "[ShinobiOrigins Loader] Missing file: " .. path)
    local fn, err = loadstring(src, "@" .. path)
    assert(fn, "[ShinobiOrigins Loader] Compile error in " .. path .. ": " .. tostring(err))
    if splashGui then
        setSplashProgress((idx - 0.45) / #MODULES, STEP_LABELS[idx] or ("Loading " .. file))
    end
    fn(shared)
    if splashGui then
        setSplashProgress(idx / #MODULES, STEP_LABELS[idx] or ("Loaded " .. file))
        task.wait(0.08)
    end
end

if splashGui then
    local remain = 1.15 - (os.clock() - splashStart)
    if remain > 0 then
        task.wait(remain)
    end
    setSplashProgress(1, "Loaded! Opening UI...")
    task.wait(0.22)
    if splashConn then
        pcall(function() splashConn:Disconnect() end)
        splashConn = nil
    end
    if splashScale and splashCard then
        TweenService:Create(splashScale, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Scale = 0.86,
        }):Play()
        TweenService:Create(splashCard, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Position = UDim2.new(0.5, 0, 0.44, 0),
            BackgroundTransparency = 1,
        }):Play()
    end
    if splashBackdrop then
        TweenService:Create(splashBackdrop, TweenInfo.new(0.24), { BackgroundTransparency = 1 }):Play()
    end
    task.wait(0.24)
    pcall(function() splashGui:Destroy() end)
    splashGui = nil
    if shared.RevealMainWindow then
        pcall(shared.RevealMainWindow)
    end
end

-- Restore active runtime toggles & targets after Hot-Reload
if isHotReload and shared.State then
    local hot = env.__SO_HOT_STATE
    env.__SO_HOT_STATE = nil
    for k, v in pairs(hot) do
        if k == "Farm" and type(v) == "table" and type(shared.State.Farm) == "table" then
            for fk, fv in pairs(v) do
                shared.State.Farm[fk] = fv
            end
        else
            shared.State[k] = v
        end
    end
    if shared.Fn and shared.Fn.syncAllUi then
        pcall(shared.Fn.syncAllUi)
    end
    if shared.State.AutoRollEnabled and shared.Fn and shared.Fn.startAutoRoll then
        pcall(shared.Fn.startAutoRoll, true)
    end
    if shared.State.Farm and shared.State.Farm.Enabled and shared.Fn and shared.Fn.startAutoFarm then
        pcall(shared.Fn.startAutoFarm, true)
    end
    if shared.WindUI and shared.WindUI.Notify then
        pcall(function()
            shared.WindUI:Notify({
                Title = "Shinobi Origins by KoYoX · Updated",
                Content = "Reloaded build #" .. tostring(shared.BuildStamp) .. " & restored settings.",
                Duration = 3,
            })
        end)
    end
end
