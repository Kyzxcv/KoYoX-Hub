-- KoYoX Hub v5.0 · Fluid Visual Game Launcher + Universal Add-ons (by KoYoX)
-- Run in any game: loadfile("KoYoX/Hub.lua")()

local Players            = game:GetService("Players")
local TweenService       = game:GetService("TweenService")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local CoreGui            = game:GetService("CoreGui")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- 0. Safe Re-Execute Guard
if env and type(env.__KOYOX_HUB_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_HUB_SHUTDOWN, true)
    env.__KOYOX_HUB_SHUTDOWN = nil
end

-- 1. Ensure KoYoX File Bridge is running
local function ensureBridgeRunning()
    if env and type(env.KOYOX_BRIDGE) == "table" and env.KOYOX_BRIDGE.Alive then
        return true
    end
    for _, bridgePath in ipairs({ "KoYoX/FileBridge.lua", "FileBridge.lua" }) do
        if loadfile and isfile and isfile(bridgePath) then
            local fn, err = loadfile(bridgePath)
            if fn then
                local ok, rerr = pcall(fn)
                if ok then return true else warn("[KoYoX Hub] Bridge error:", rerr) end
            else
                warn("[KoYoX Hub] Bridge compile error:", err)
            end
            break
        end
    end
    return false
end

local bridgeOnline = ensureBridgeRunning()

-- 2. Supported KoYoX Games Registry
local GAMES = {
    {
        id = "StandupRight",
        name = "Stand Upright: Rebooted",
        subtitle = "Auto Farm · Raid 150/250 · Auto Roll · Boss",
        loaders = { "KoYoX/StandupRight/loader.lua", "StandupRight/loader.lua" },
        thumbPlaceId = 79070707491866,
        placeIds = { [79070707491866] = true, [113146341926613] = true },
        gameIds  = {},
        keywords = { "stand upright" },
        shutdownKey = "__SUR_SHUTDOWN",
        accent = Color3.fromRGB(16, 185, 129),
    },
    {
        id = "ShinobiOrigins",
        name = "Shinobi Origins",
        subtitle = "Auto Quest · Lock-On · Kuromu · Auto Roll",
        loaders = { "KoYoX/ShinobiOrigins/loader.lua", "ShinobiOrigins/loader.lua" },
        thumbPlaceId = 134359460940511,
        placeIds = { [134359460940511] = true },
        gameIds  = {},
        keywords = { "shinobi origins" },
        shutdownKey = "__SO_SHUTDOWN",
        accent = Color3.fromRGB(14, 165, 233),
    },
    {
        id = "BizarreStandForge",
        name = "+1 Bizarre Stand Forge",
        subtitle = "Auto Stage · Auto Forge · Auto Rebirth · Collect",
        loaders = { "KoYoX/BizarreStandForge/loader.lua", "BizarreStandForge/loader.lua" },
        thumbPlaceId = 82792628252709,
        placeIds = { [82792628252709] = true },
        gameIds  = { [10778555881] = true },
        keywords = { "bizarre stand forge", "stand forge" },
        shutdownKey = "__BSF_SHUTDOWN",
        accent = Color3.fromRGB(168, 85, 247),
    },
    {
        id = "SuperheroMultiverse",
        name = "Superhero Multiverse",
        subtitle = "Auto Level Farm · Auto Roll Power · Safe Travel",
        loaders = { "KoYoX/SuperheroMultiverse/loader.lua", "SuperheroMultiverse/loader.lua" },
        thumbPlaceId = 117857167497213,
        placeIds = { [117857167497213] = true },
        gameIds  = { [9877174789] = true },
        keywords = { "superhero multiverse" },
        shutdownKey = "__SM_SHUTDOWN",
        accent = Color3.fromRGB(244, 63, 94),
    },
    {
        id = "PrimalEvolved",
        name = "PRIMAL: Evolved Clover",
        subtitle = "100% Safe Read-Only Dino ESP · Torpor · Nests · Drops",
        loaders = { "KoYoX/PrimalEvolved/loader.lua", "PrimalEvolved/loader.lua" },
        thumbPlaceId = 125045292314887,
        placeIds = { [125045292314887] = true },
        gameIds  = { [10775092853] = true },
        keywords = { "primal", "evolved clover" },
        shutdownKey = "__KOYOX_PRIMAL_SHUTDOWN",
        accent = Color3.fromRGB(251, 146, 60),
    },
}

local function getCurrentGameName()
    local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
    if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        return info.Name
    end
    return "Place " .. tostring(game.PlaceId)
end

local currentGameName = getCurrentGameName()

local function isGameMatched(g)
    local pid, gid = game.PlaceId, game.GameId
    if g.placeIds[pid] or g.gameIds[gid] then return true end
    local low = string.lower(currentGameName)
    for _, kw in ipairs(g.keywords) do
        if string.find(low, kw, 1, true) then return true end
    end
    return false
end

local function isScriptRunning(shutdownKey)
    return env ~= nil and shutdownKey ~= nil and type(env[shutdownKey]) == "function"
end

local function runFileAsync(paths, label)
    local foundPath = nil
    for _, p in ipairs(paths) do
        if isfile and isfile(p) then foundPath = p; break end
    end
    if not foundPath or not loadfile then
        warn("[KoYoX Hub] Missing file for", label)
        return false
    end
    local fn, err = loadfile(foundPath)
    if not fn then
        warn("[KoYoX Hub] Compile error in", foundPath, ":", err)
        return false
    end
    task.spawn(function()
        if type(setthreadidentity) == "function" then pcall(setthreadidentity, 8) end
        local ok, rerr = pcall(fn)
        if not ok then warn("[KoYoX Hub] Runtime error in", label, ":", rerr) end
    end)
    return true
end

-- Fluid Tactile Spring Helper (Hover + Press Bounce on any GuiButton)
local function bindSpring(btn, targetScaleObj, hoverScale, pressScale)
    local sc = targetScaleObj or btn:FindFirstChildOfClass("UIScale")
    if not sc then
        sc = Instance.new("UIScale")
        sc.Scale = 1
        sc.Parent = btn
    end
    local hS = hoverScale or 1.03
    local pS = pressScale or 0.96
    local hovering = false

    btn.MouseEnter:Connect(function()
        hovering = true
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = hS }):Play()
    end)
    btn.MouseLeave:Connect(function()
        hovering = false
        TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
    end)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = pS }):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hovering and hS or 1.0 }):Play()
    end)
    return sc
end

-- ==========================================
-- 3. Fluid Glassmorphic KoYoX Hub v5.0 UI
-- ==========================================
local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
local parentGui = (okGh and gh) or CoreGui or LocalPlayer:WaitForChild("PlayerGui")

local oldHub = parentGui:FindFirstChild("KoYoX_HubSelector")
if oldHub then pcall(function() oldHub:Destroy() end) end

local Conns = {}
local alive = true
local closing = false

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_HubSelector"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 2147482900
sg.Parent = parentGui

-- Subtle Dimmer Backdrop (fades smoothly)
local backdrop = Instance.new("Frame", sg)
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(5, 6, 12)
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
TweenService:Create(backdrop, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.52 }):Play()

-- Main Window Frame
local win = Instance.new("Frame", sg)
win.Name = "LauncherMain"
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.new(0.5, 0, 0.53, 0)
win.Size = UDim2.fromOffset(700, 496)
win.BackgroundColor3 = Color3.fromRGB(11, 13, 22)
win.BackgroundTransparency = 0.03
win.BorderSizePixel = 0
win.ClipsDescendants = true
win.Active = true
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 16)

local winScale = Instance.new("UIScale", win)
winScale.Scale = 0.90

-- Smooth Entrance Tween
TweenService:Create(winScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
TweenService:Create(win, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()

local winStroke = Instance.new("UIStroke", win)
winStroke.Color = Color3.fromRGB(168, 85, 247)
winStroke.Thickness = 1.4
winStroke.Transparency = 0.25

local winGrad = Instance.new("UIGradient", winStroke)
winGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(192, 132, 252)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(99, 102, 241)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(56, 189, 248)),
})

-- Top Animated Aurora Stripe (2px)
local auroraBar = Instance.new("Frame", win)
auroraBar.Size = UDim2.new(1, 0, 0, 2)
auroraBar.BorderSizePixel = 0
auroraBar.BackgroundColor3 = Color3.new(1, 1, 1)
local auroraGrad = Instance.new("UIGradient", auroraBar)
auroraGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(168, 85, 247)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(99, 102, 241)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(56, 189, 248)),
})

Conns.gradAnim = RunService.RenderStepped:Connect(function(dt)
    if not alive then return end
    winGrad.Rotation = (winGrad.Rotation + dt * 32) % 360
    auroraGrad.Offset = Vector2.new(((auroraGrad.Offset.X + dt * 0.35 + 1) % 2) - 1, 0)
end)

local function shutdownHub(instant)
    if not alive or closing then return end
    closing = true
    if instant then
        alive = false
        for _, c in pairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns)
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
        return
    end
    TweenService:Create(winScale, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.90 }):Play()
    TweenService:Create(win, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
        Position = UDim2.new(win.Position.X.Scale, win.Position.X.Offset, win.Position.Y.Scale + 0.025, win.Position.Y.Offset),
        BackgroundTransparency = 1,
    }):Play()
    TweenService:Create(backdrop, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
    task.delay(0.22, function()
        alive = false
        for _, c in pairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns)
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
    end)
end
if env then env.__KOYOX_HUB_SHUTDOWN = shutdownHub end

-- Header Bar (60px, Draggable)
local header = Instance.new("Frame", win)
header.Position = UDim2.fromOffset(0, 2)
header.Size = UDim2.new(1, 0, 0, 58)
header.BackgroundColor3 = Color3.fromRGB(16, 19, 32)
header.BorderSizePixel = 0

local hdrLine = Instance.new("Frame", header)
hdrLine.Position = UDim2.new(0, 0, 1, -1)
hdrLine.Size = UDim2.new(1, 0, 0, 1)
hdrLine.BackgroundColor3 = Color3.new(1, 1, 1)
hdrLine.BackgroundTransparency = 0.92
hdrLine.BorderSizePixel = 0

local logoOffset = 20
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    local logoUri = nil
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/ShinobiOrigins/koyox_logo.png", "KoYoX/StandupRight/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then logoUri = u; break end
            end
        end
    end
    if logoUri then
        local img = Instance.new("ImageLabel", header)
        img.Position = UDim2.fromOffset(16, 11)
        img.Size = UDim2.fromOffset(66, 36)
        img.BackgroundTransparency = 1
        img.Image = logoUri
        img.ScaleType = Enum.ScaleType.Fit
        logoOffset = 90
    end
end

local titleLbl = Instance.new("TextLabel", header)
titleLbl.Position = UDim2.fromOffset(logoOffset, 10)
titleLbl.Size = UDim2.fromOffset(132, 20)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.Text = "KOYOX HUB"
titleLbl.TextColor3 = Color3.fromRGB(244, 246, 255)
titleLbl.TextSize = 16
titleLbl.TextXAlignment = Enum.TextXAlignment.Left

local verPill = Instance.new("TextLabel", header)
verPill.Position = UDim2.fromOffset(logoOffset + 106, 12)
verPill.Size = UDim2.fromOffset(36, 16)
verPill.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
verPill.BackgroundTransparency = 0.2
verPill.Font = Enum.Font.GothamBold
verPill.TextSize = 9
verPill.TextColor3 = Color3.fromRGB(237, 233, 254)
verPill.Text = "v5.0"
Instance.new("UICorner", verPill).CornerRadius = UDim.new(0, 5)

local subLbl = Instance.new("TextLabel", header)
subLbl.Position = UDim2.fromOffset(logoOffset, 32)
subLbl.Size = UDim2.new(1, -logoOffset - 175, 0, 16)
subLbl.BackgroundTransparency = 1
subLbl.Font = Enum.Font.Gotham
subLbl.Text = string.format("Current Map: %s  ·  PlaceId: %d", currentGameName, game.PlaceId)
subLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
subLbl.TextSize = 11
subLbl.TextTruncate = Enum.TextTruncate.AtEnd
subLbl.TextXAlignment = Enum.TextXAlignment.Left

-- Status Pill (BRIDGE ONLINE for dev machine, CLOUD READY for friends)
local brPill = Instance.new("Frame", header)
brPill.AnchorPoint = Vector2.new(1, 0.5)
brPill.Position = UDim2.new(1, -54, 0.5, 0)
brPill.Size = UDim2.fromOffset(108, 22)
brPill.BackgroundColor3 = bridgeOnline and Color3.fromRGB(20, 48, 38) or Color3.fromRGB(24, 34, 58)
brPill.BorderSizePixel = 0
Instance.new("UICorner", brPill).CornerRadius = UDim.new(1, 0)
local brStroke = Instance.new("UIStroke", brPill)
brStroke.Color = bridgeOnline and Color3.fromRGB(34, 197, 94) or Color3.fromRGB(56, 189, 248)
brStroke.Transparency = 0.50

local brDot = Instance.new("Frame", brPill)
brDot.AnchorPoint = Vector2.new(0, 0.5)
brDot.Position = UDim2.new(0, 9, 0.5, 0)
brDot.Size = UDim2.fromOffset(6, 6)
brDot.BackgroundColor3 = bridgeOnline and Color3.fromRGB(74, 222, 128) or Color3.fromRGB(56, 189, 248)
brDot.BorderSizePixel = 0
Instance.new("UICorner", brDot).CornerRadius = UDim.new(1, 0)

local brTxt = Instance.new("TextLabel", brPill)
brTxt.Position = UDim2.fromOffset(20, 0)
brTxt.Size = UDim2.new(1, -24, 1, 0)
brTxt.BackgroundTransparency = 1
brTxt.Font = Enum.Font.GothamBold
brTxt.TextSize = 9
brTxt.TextColor3 = bridgeOnline and Color3.fromRGB(74, 222, 128) or Color3.fromRGB(125, 211, 252)
brTxt.TextXAlignment = Enum.TextXAlignment.Left
brTxt.Text = bridgeOnline and "BRIDGE ONLINE" or "CLOUD READY"

local closeBtn = Instance.new("TextButton", header)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -16, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.BackgroundColor3 = Color3.fromRGB(34, 38, 56)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 17
closeBtn.AutoButtonColor = false
closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
bindSpring(closeBtn, nil, 1.08, 0.92)
closeBtn.MouseEnter:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(220, 38, 38) }):Play()
end)
closeBtn.MouseLeave:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.15), { BackgroundColor3 = Color3.fromRGB(34, 38, 56) }):Play()
end)
closeBtn.MouseButton1Click:Connect(function() shutdownHub(false) end)

-- Draggable Header
do
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = inp.Position; startPos = win.Position
        end
    end)
    Conns.dragMove = UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dragStart
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    Conns.dragEnd = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
end

-- ==========================================
-- Scrollable 2-Column Visual Game Cards Grid
-- ==========================================
local gridHolder = Instance.new("ScrollingFrame", win)
gridHolder.Name = "GameGrid"
gridHolder.Position = UDim2.fromOffset(18, 72)
gridHolder.Size = UDim2.new(1, -36, 0, 306)
gridHolder.BackgroundTransparency = 1
gridHolder.BorderSizePixel = 0
gridHolder.ScrollBarThickness = 3
gridHolder.ScrollBarImageColor3 = Color3.fromRGB(168, 85, 247)
gridHolder.CanvasSize = UDim2.new(0, 0, 0, 0)
gridHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y

local gridPad = Instance.new("UIPadding", gridHolder)
gridPad.PaddingTop = UDim.new(0, 4)
gridPad.PaddingBottom = UDim.new(0, 6)
gridPad.PaddingLeft = UDim.new(0, 4)
gridPad.PaddingRight = UDim.new(0, 6)

local gridLay = Instance.new("UIGridLayout", gridHolder)
gridLay.CellSize = UDim2.new(0.5, -8, 0, 144)
gridLay.CellPadding = UDim2.fromOffset(12, 12)
gridLay.SortOrder = Enum.SortOrder.LayoutOrder

local anyMatched = false
for _, g in ipairs(GAMES) do
    if isGameMatched(g) then anyMatched = true; break end
end

for idx, g in ipairs(GAMES) do
    local matched = isGameMatched(g)
    local running = isScriptRunning(g.shutdownKey)
    local dimCard = not matched

    local card = Instance.new("Frame", gridHolder)
    card.Name = "Card_" .. g.id
    card.LayoutOrder = matched and 0 or idx
    card.BackgroundColor3 = dimCard and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(22, 24, 40)
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

    local cardScale = Instance.new("UIScale", card)
    cardScale.Scale = 0.90
    task.delay(0.05 * idx, function()
        if alive and cardScale and cardScale.Parent then
            TweenService:Create(cardScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        end
    end)

    local cStroke = Instance.new("UIStroke", card)
    cStroke.Color = matched and g.accent or Color3.fromRGB(71, 85, 105)
    cStroke.Thickness = matched and 2.2 or 1.0
    cStroke.Transparency = matched and 0.08 or 0.68

    -- Thumbnail Banner (zooms smoothly on hover!)
    local thumb = Instance.new("ImageLabel", card)
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    thumb.Position = UDim2.fromScale(0.5, 0.5)
    thumb.Size = UDim2.fromScale(1.0, 1.0)
    thumb.BackgroundTransparency = 1
    thumb.Image = string.format("rbxthumb://type=Asset&id=%d&w=420&h=420", g.thumbPlaceId)
    thumb.ScaleType = Enum.ScaleType.Crop
    thumb.ImageColor3 = dimCard and Color3.fromRGB(95, 102, 118) or Color3.new(1, 1, 1)
    thumb.ImageTransparency = dimCard and 0.56 or 0.10

    local veil = Instance.new("Frame", card)
    veil.Size = UDim2.fromScale(1, 1)
    veil.BackgroundColor3 = dimCard and Color3.fromRGB(11, 13, 20) or Color3.fromRGB(10, 12, 22)
    veil.BackgroundTransparency = dimCard and 0.32 or 0.16
    veil.BorderSizePixel = 0

    local veilGrad = Instance.new("UIGradient", veil)
    veilGrad.Rotation = 90
    veilGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.0, dimCard and 0.30 or 0.55),
        NumberSequenceKeypoint.new(0.55, dimCard and 0.14 or 0.25),
        NumberSequenceKeypoint.new(1.0, 0.04),
    })

    local badge = Instance.new("TextLabel", card)
    badge.Position = UDim2.fromOffset(10, 10)
    badge.Size = UDim2.fromOffset(matched and 106 or 76, 20)
    badge.BackgroundColor3 = matched and g.accent or Color3.fromRGB(45, 53, 72)
    badge.BackgroundTransparency = matched and 0.08 or 0.30
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    badge.TextColor3 = matched and Color3.new(1, 1, 1) or Color3.fromRGB(170, 180, 198)
    badge.Text = matched and "● CURRENT MAP" or "OTHER MAP"
    Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

    if running then
        local runBadge = Instance.new("TextLabel", card)
        runBadge.AnchorPoint = Vector2.new(1, 0)
        runBadge.Position = UDim2.new(1, -10, 0, 10)
        runBadge.Size = UDim2.fromOffset(76, 20)
        runBadge.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
        runBadge.BackgroundTransparency = 0.08
        runBadge.Font = Enum.Font.GothamBold
        runBadge.TextSize = 9
        runBadge.TextColor3 = Color3.new(1, 1, 1)
        runBadge.Text = "● RUNNING"
        Instance.new("UICorner", runBadge).CornerRadius = UDim.new(1, 0)
    end

    local gName = Instance.new("TextLabel", card)
    gName.Position = UDim2.new(0, 12, 1, -68)
    gName.Size = UDim2.new(1, -24, 0, 20)
    gName.BackgroundTransparency = 1
    gName.Font = Enum.Font.GothamBlack
    gName.TextSize = 14
    gName.TextColor3 = matched and Color3.new(1, 1, 1) or Color3.fromRGB(175, 185, 202)
    gName.TextXAlignment = Enum.TextXAlignment.Left
    gName.TextTruncate = Enum.TextTruncate.AtEnd
    gName.Text = g.name

    local gSub = Instance.new("TextLabel", card)
    gSub.Position = UDim2.new(0, 12, 1, -48)
    gSub.Size = UDim2.new(1, -24, 0, 14)
    gSub.BackgroundTransparency = 1
    gSub.Font = Enum.Font.Gotham
    gSub.TextSize = 10
    gSub.TextColor3 = matched and Color3.fromRGB(203, 213, 225) or Color3.fromRGB(120, 132, 152)
    gSub.TextXAlignment = Enum.TextXAlignment.Left
    gSub.TextTruncate = Enum.TextTruncate.AtEnd
    gSub.Text = g.subtitle

    local launchBtn = Instance.new("TextButton", card)
    launchBtn.Position = UDim2.new(0, 12, 1, -32)
    launchBtn.Size = UDim2.new(1, -24, 0, 24)
    launchBtn.BackgroundColor3 = matched and g.accent or Color3.fromRGB(42, 48, 66)
    launchBtn.BackgroundTransparency = matched and 0.06 or 0.22
    launchBtn.Font = Enum.Font.GothamBold
    launchBtn.TextSize = 11
    launchBtn.TextColor3 = matched and Color3.new(1, 1, 1) or Color3.fromRGB(176, 188, 206)
    launchBtn.Text = running and "↻ Restart Script" or (matched and "▶ Launch Script" or "Force Launch (Other Map)")
    launchBtn.AutoButtonColor = false
    launchBtn.BorderSizePixel = 0
    Instance.new("UICorner", launchBtn).CornerRadius = UDim.new(0, 7)

    -- Card + Button Fluid Hover & Press Interactions
    local btnScale = bindSpring(launchBtn, nil, 1.02, 0.95)
    local function onCardHover(entering)
        TweenService:Create(cardScale, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Scale = entering and 1.024 or 1.0,
        }):Play()
        TweenService:Create(thumb, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = entering and UDim2.fromScale(1.08, 1.08) or UDim2.fromScale(1.0, 1.0),
            ImageColor3 = entering and (dimCard and Color3.fromRGB(145, 154, 175) or Color3.new(1, 1, 1))
                or (dimCard and Color3.fromRGB(95, 102, 118) or Color3.new(1, 1, 1)),
            ImageTransparency = entering and (dimCard and 0.40 or 0.04) or (dimCard and 0.56 or 0.10),
        }):Play()
        TweenService:Create(cStroke, TweenInfo.new(0.18), {
            Color = entering and g.accent or (matched and g.accent or Color3.fromRGB(71, 85, 105)),
            Transparency = entering and 0.0 or (matched and 0.08 or 0.68),
        }):Play()
    end

    card.MouseEnter:Connect(function() onCardHover(true) end)
    card.MouseLeave:Connect(function() onCardHover(false) end)

    launchBtn.MouseButton1Click:Connect(function()
        if closing then return end
        launchBtn.Text = "Launching " .. g.name .. "..."
        TweenService:Create(launchBtn, TweenInfo.new(0.14), { BackgroundColor3 = g.accent, BackgroundTransparency = 0 }):Play()
        TweenService:Create(btnScale, TweenInfo.new(0.12), { Scale = 0.96 }):Play()
        task.delay(0.16, function()
            shutdownHub(false)
            runFileAsync(g.loaders, g.name)
        end)
    end)
end

-- ==========================================
-- Universal Add-ons Dock (ESP Universal v4.0 + KoYoX AI Companion)
-- ==========================================
local addonBar = Instance.new("Frame", win)
addonBar.Name = "UniversalAddons"
addonBar.Position = UDim2.new(0, 22, 1, -96)
addonBar.Size = UDim2.new(1, -44, 0, 48)
addonBar.BackgroundColor3 = Color3.fromRGB(18, 21, 35)
addonBar.BorderSizePixel = 0
Instance.new("UICorner", addonBar).CornerRadius = UDim.new(0, 11)
local addonStroke = Instance.new("UIStroke", addonBar)
addonStroke.Color = Color3.fromRGB(99, 102, 241)
addonStroke.Transparency = 0.50

local espDot = Instance.new("Frame", addonBar)
espDot.AnchorPoint = Vector2.new(0, 0.5)
espDot.Position = UDim2.new(0, 14, 0.5, 0)
espDot.Size = UDim2.fromOffset(9, 9)
espDot.BackgroundColor3 = Color3.fromRGB(100, 116, 139)
espDot.BorderSizePixel = 0
Instance.new("UICorner", espDot).CornerRadius = UDim.new(1, 0)

local espTitle = Instance.new("TextLabel", addonBar)
espTitle.Position = UDim2.fromOffset(30, 7)
espTitle.Size = UDim2.new(1, -330, 0, 18)
espTitle.BackgroundTransparency = 1
espTitle.Font = Enum.Font.GothamBold
espTitle.TextSize = 12
espTitle.TextColor3 = Color3.fromRGB(241, 245, 249)
espTitle.TextXAlignment = Enum.TextXAlignment.Left
espTitle.Text = "Universal Tools · All Maps"

local espDesc = Instance.new("TextLabel", addonBar)
espDesc.Position = UDim2.fromOffset(30, 25)
espDesc.Size = UDim2.new(1, -330, 0, 14)
espDesc.BackgroundTransparency = 1
espDesc.Font = Enum.Font.Gotham
espDesc.TextSize = 10
espDesc.TextColor3 = Color3.fromRGB(148, 163, 184)
espDesc.TextXAlignment = Enum.TextXAlignment.Left
espDesc.Text = "ESP Tactical [End] · KoYoX AI Companion [F6]"

local aiBtn = Instance.new("TextButton", addonBar)
aiBtn.AnchorPoint = Vector2.new(1, 0.5)
aiBtn.Position = UDim2.new(1, -158, 0.5, 0)
aiBtn.Size = UDim2.fromOffset(132, 30)
aiBtn.Font = Enum.Font.GothamBold
aiBtn.TextSize = 11
aiBtn.TextColor3 = Color3.new(1, 1, 1)
aiBtn.AutoButtonColor = false
aiBtn.BorderSizePixel = 0
Instance.new("UICorner", aiBtn).CornerRadius = UDim.new(0, 8)
bindSpring(aiBtn, nil, 1.04, 0.94)

local espBtn = Instance.new("TextButton", addonBar)
espBtn.AnchorPoint = Vector2.new(1, 0.5)
espBtn.Position = UDim2.new(1, -10, 0.5, 0)
espBtn.Size = UDim2.fromOffset(140, 30)
espBtn.Font = Enum.Font.GothamBold
espBtn.TextSize = 11
espBtn.TextColor3 = Color3.new(1, 1, 1)
espBtn.AutoButtonColor = false
espBtn.BorderSizePixel = 0
Instance.new("UICorner", espBtn).CornerRadius = UDim.new(0, 8)
bindSpring(espBtn, nil, 1.04, 0.94)

local function refreshAddonBtns()
    local espOn = isScriptRunning("__KOYOX_ESP_SHUTDOWN") or isScriptRunning("__FPS_ESP_SHUTDOWN")
    local aiOn = isScriptRunning("__KOYOX_AI_SHUTDOWN")
    local anyOn = espOn or aiOn

    TweenService:Create(espBtn, TweenInfo.new(0.18), {
        BackgroundColor3 = espOn and Color3.fromRGB(220, 38, 38) or Color3.fromRGB(99, 102, 241),
    }):Play()
    TweenService:Create(aiBtn, TweenInfo.new(0.18), {
        BackgroundColor3 = aiOn and Color3.fromRGB(220, 38, 38) or Color3.fromRGB(168, 85, 247),
    }):Play()
    TweenService:Create(espDot, TweenInfo.new(0.18), {
        BackgroundColor3 = anyOn and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(100, 116, 139),
    }):Play()
    TweenService:Create(addonStroke, TweenInfo.new(0.18), {
        Color = anyOn and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(99, 102, 241),
        Transparency = anyOn and 0.25 or 0.50,
    }):Play()
    espBtn.Text = espOn and "■ Unload ESP" or "▶ ESP Universal"
    aiBtn.Text = aiOn and "■ Unload AI" or "✦ KoYoX AI"
end
refreshAddonBtns()

aiBtn.MouseButton1Click:Connect(function()
    if isScriptRunning("__KOYOX_AI_SHUTDOWN") then
        pcall(env.__KOYOX_AI_SHUTDOWN)
        env.__KOYOX_AI_SHUTDOWN = nil
        refreshAddonBtns()
    else
        aiBtn.Text = "Starting AI..."
        runFileAsync({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua", "KoYoX_AI.lua" }, "KoYoX AI Companion")
        task.delay(0.18, function()
            shutdownHub(false)
        end)
    end
end)

espBtn.MouseButton1Click:Connect(function()
    if isScriptRunning("__KOYOX_ESP_SHUTDOWN") then
        pcall(env.__KOYOX_ESP_SHUTDOWN)
        env.__KOYOX_ESP_SHUTDOWN = nil
        env.__FPS_ESP_SHUTDOWN = nil
        refreshAddonBtns()
    elseif isScriptRunning("__FPS_ESP_SHUTDOWN") then
        pcall(env.__FPS_ESP_SHUTDOWN)
        env.__FPS_ESP_SHUTDOWN = nil
        refreshAddonBtns()
    else
        espBtn.Text = "Starting ESP..."
        runFileAsync({ "KoYoX/Extras/ESP_Universal.lua", "Extras/ESP_Universal.lua", "ESP_Universal.lua" }, "KoYoX ESP Universal")
        task.delay(0.18, function()
            shutdownHub(false)
        end)
    end
end)

-- Footer Row (Status + Copy PlaceId + Esc hint)
local footerLbl = Instance.new("TextLabel", win)
footerLbl.Position = UDim2.new(0, 24, 1, -38)
footerLbl.Size = UDim2.new(1, -220, 0, 26)
footerLbl.BackgroundTransparency = 1
footerLbl.Font = Enum.Font.Gotham
footerLbl.TextSize = 10
footerLbl.TextColor3 = Color3.fromRGB(120, 134, 158)
footerLbl.TextXAlignment = Enum.TextXAlignment.Left
footerLbl.Text = anyMatched
    and "Supported map detected · Click the highlighted card · [Esc] Close"
    or "Unsupported map · Launch ESP Universal or copy PlaceId · [Esc] Close"

local copyBtn = Instance.new("TextButton", win)
copyBtn.AnchorPoint = Vector2.new(1, 1)
copyBtn.Position = UDim2.new(1, -22, 1, -13)
copyBtn.Size = UDim2.fromOffset(172, 26)
copyBtn.BackgroundColor3 = Color3.fromRGB(30, 36, 54)
copyBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
copyBtn.Font = Enum.Font.GothamSemibold
copyBtn.TextSize = 10
copyBtn.Text = "Copy PlaceId / GameId"
copyBtn.AutoButtonColor = false
copyBtn.BorderSizePixel = 0
Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 7)
bindSpring(copyBtn, nil, 1.04, 0.94)

copyBtn.MouseButton1Click:Connect(function()
    local clip = (env and (env.setclipboard or env.toclipboard)) or setclipboard or toclipboard
    if type(clip) == "function" then
        pcall(clip, string.format("Game: %s | PlaceId: %d | GameId: %d", currentGameName, game.PlaceId, game.GameId))
        copyBtn.Text = "✓ Copied!"
        TweenService:Create(copyBtn, TweenInfo.new(0.16), { BackgroundColor3 = Color3.fromRGB(22, 163, 74) }):Play()
        task.delay(1.8, function()
            if alive then
                copyBtn.Text = "Copy PlaceId / GameId"
                TweenService:Create(copyBtn, TweenInfo.new(0.18), { BackgroundColor3 = Color3.fromRGB(30, 36, 54) }):Play()
            end
        end)
    end
end)

-- Esc key smoothly closes launcher
Conns.escClose = UserInputService.InputBegan:Connect(function(inp, gp)
    if gp or not alive then return end
    if inp.KeyCode == Enum.KeyCode.Escape then
        shutdownHub(false)
    end
end)
