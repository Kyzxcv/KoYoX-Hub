-- Shinobi Origins Unified UI Layer (by KoYoX)
local S = ...

local RunService = S.RunService
local TweenService = S.TweenService
local UserInputService = S.UserInputService
local StatsSvc = S.Stats
local guiParent = S.guiParent
local env = S.env
local Cfg, State, Conns, UI, Fn = S.Cfg, S.State, S.Conns, S.UI, S.Fn
local uiState = S.Modules and S.Modules.uiState
local questsCfg = S.Modules and S.Modules.quests
local bossesCfg = S.Modules and S.Modules.bosses

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
S.WindUI = WindUI

S.isSyncingUi = true
local isShuttingDown = false
local allSectionSyncers = {}
local function refreshAllSectionHeights()
    for _, fn in ipairs(allSectionSyncers) do
        pcall(fn)
    end
end
local defaultOpenTab = nil

local function withUiSync(fn)
    local prev = S.isSyncingUi
    S.isSyncingUi = true
    local ok, err = pcall(fn)
    S.isSyncingUi = prev
    if not ok then
        warn("[ShinobiOrigins KoYoX UI]", err)
    end
end

local function setToggleSafe(wt, v)
    if wt and wt.Set then
        withUiSync(function()
            pcall(function() wt:Set(v == true, true, true) end)
        end)
    end
end

-- Create WindUI Window
local Window = WindUI:CreateWindow({
    Title = "Shinobi Origins by KoYoX",
    Icon = "sparkles",
    Author = "by KoYoX · " .. tostring(Cfg.VERSION),
    Folder = "ShinobiOrigins_KoYoX",
    Size = UDim2.fromOffset(900, 560),
    MinSize = Vector2.new(650, 400),
    MaxSize = Vector2.new(1260, 780),
    Theme = "Dark",
    Transparent = true,
    Resizable = true,
    SideBarWidth = 148,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    ToggleKey = Enum.KeyCode.RightControl,
    User = {
        Enabled = true,
        Anonymous = false,
    },
})

pcall(function()
    if Window.SetToggleKey then Window:SetToggleKey(nil) end
    Window.ToggleKey = nil
end)

UI.WindWindow = Window
UI.ScreenGui = WindUI.ScreenGui

-- Global Compact WindUI Node Styler
local function compactWindNode(inst)
    if not inst or inst:GetAttribute("SO_Sized") then return end
    local mainWin = Window.UIElements and Window.UIElements.Main
    local cur = inst
    while cur and cur ~= mainWin do
        if cur:GetAttribute("SO_NoCompact") then return end
        cur = cur.Parent
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        local sz = inst.TextSize
        if sz >= 18 then
            inst.TextSize = 13
        elseif sz >= 16 then
            inst.TextSize = 12
        elseif sz >= 14 then
            inst.TextSize = 11
        end
        inst:SetAttribute("SO_Sized", true)
    elseif inst:IsA("UIPadding") then
        if inst.PaddingLeft.Offset > 8 then inst.PaddingLeft = UDim.new(0, 6) end
        if inst.PaddingRight.Offset > 8 then inst.PaddingRight = UDim.new(0, 6) end
        inst:SetAttribute("SO_Sized", true)
    end
end

do
    local mainWin = Window.UIElements and Window.UIElements.Main
    if mainWin then
        for _, d in ipairs(mainWin:GetDescendants()) do compactWindNode(d) end
        Conns.compactDesc = mainWin.DescendantAdded:Connect(function(d)
            task.defer(compactWindNode, d)
        end)
    end
end

Window:EditOpenButton({
    Title = "Shinobi Origins · KoYoX",
    Icon = "sparkles",
    CornerRadius = UDim.new(0, 14),
    StrokeThickness = 2,
    Color = ColorSequence.new(Color3.fromHex("A855F7"), Color3.fromHex("38BDF8")),
    OnlyMobile = false,
    Enabled = false,
    Draggable = true,
})
pcall(function()
    if Window.OpenButtonMain then
        if Window.OpenButtonMain.Visible then Window.OpenButtonMain:Visible(false) end
        if Window.OpenButtonMain.Button then
            if Window.OpenButtonMain.Button.Parent then
                Window.OpenButtonMain.Button.Parent.Visible = false
            end
            Window.OpenButtonMain.Button:Destroy()
        end
    end
end)

-- Custom KoYoX Vertical Open/Minimize Animations + Top-Center Pill (Logo + FPS + Ping)
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    local logoUri = S.KoYoXLogoUri
    if not logoUri and type(assetFn) == "function" and isfile and isfile("ShinobiOrigins/koyox_logo.png") then
        local okU, u = pcall(assetFn, "ShinobiOrigins/koyox_logo.png")
        if okU and type(u) == "string" and u ~= "" then logoUri = u end
    end
    S.KoYoXLogoUri = logoUri

    local mainFrame = Window.UIElements and Window.UIElements.Main
    local mainScale = mainFrame and mainFrame:FindFirstChildOfClass("UIScale")
    if mainFrame and not mainScale then
        mainScale = Instance.new("UIScale")
        mainScale.Scale = 1
        mainScale.Parent = mainFrame
    end

    local savedSize = UDim2.fromOffset(900, 560)
    local uiVisible = not (S.DeferOpenWindow == true)
    local animBusy = false
    local animSerial = 0

    if mainFrame and S.DeferOpenWindow == true then
        S._splashBlockingOpen = true
        mainFrame.Visible = false
        Window.Closed = true
        local splashVisGuard
        splashVisGuard = mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            if S._splashBlockingOpen then
                mainFrame.Visible = false
            elseif splashVisGuard then
                pcall(function() splashVisGuard:Disconnect() end)
                splashVisGuard = nil
            end
        end)
    end

    for _, root in ipairs({ guiParent, S.CoreGui }) do
        local oldHud = root and root:FindFirstChild("SO_KoYoXHud")
        if oldHud then pcall(function() oldHud:Destroy() end) end
    end

    local hudGui = Instance.new("ScreenGui")
    hudGui.Name = "SO_KoYoXHud"
    hudGui.IgnoreGuiInset = true
    hudGui.ResetOnSpawn = false
    hudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    hudGui.DisplayOrder = 2147482000
    hudGui.Parent = guiParent
    UI.KoYoXHud = hudGui

    local pill = Instance.new("Frame")
    pill.Name = "KoYoXPill"
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.Position = UDim2.new(0.5, 0, 0, 12)
    pill.Size = UDim2.fromOffset(238, 40)
    pill.BackgroundColor3 = Color3.fromRGB(13, 11, 24)
    pill.BackgroundTransparency = 0.08
    pill.BorderSizePixel = 0
    pill.Visible = false
    pill.Active = true
    pill.Parent = hudGui
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local pillScale = Instance.new("UIScale")
    pillScale.Scale = 1
    pillScale.Parent = pill

    local pillStroke = Instance.new("UIStroke")
    pillStroke.Color = Color3.fromRGB(168, 85, 247)
    pillStroke.Thickness = 1.4
    pillStroke.Transparency = 0.2
    pillStroke.Parent = pill

    local pillGrad = Instance.new("UIGradient")
    pillGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(192, 132, 252)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(129, 140, 248)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
    })
    pillGrad.Parent = pillStroke

    if logoUri then
        local logoImg = Instance.new("ImageLabel")
        logoImg.Size = UDim2.fromOffset(62, 32)
        logoImg.Position = UDim2.new(0, 12, 0.5, 0)
        logoImg.AnchorPoint = Vector2.new(0, 0.5)
        logoImg.BackgroundTransparency = 1
        logoImg.Image = logoUri
        logoImg.ScaleType = Enum.ScaleType.Fit
        logoImg.Parent = pill
    else
        local logoTxt = Instance.new("TextLabel")
        logoTxt.Size = UDim2.fromOffset(62, 32)
        logoTxt.Position = UDim2.new(0, 12, 0.5, 0)
        logoTxt.AnchorPoint = Vector2.new(0, 0.5)
        logoTxt.BackgroundTransparency = 1
        logoTxt.Font = Enum.Font.GothamBlack
        logoTxt.Text = "KoYoX"
        logoTxt.TextColor3 = Color3.fromRGB(196, 181, 253)
        logoTxt.TextSize = 14
        logoTxt.Parent = pill
    end

    local sep = Instance.new("Frame")
    sep.Size = UDim2.fromOffset(1, 20)
    sep.Position = UDim2.new(0, 80, 0.5, 0)
    sep.AnchorPoint = Vector2.new(0, 0.5)
    sep.BackgroundColor3 = Color3.fromRGB(148, 163, 184)
    sep.BackgroundTransparency = 0.72
    sep.BorderSizePixel = 0
    sep.Parent = pill

    local fpsLbl = Instance.new("TextLabel")
    fpsLbl.Size = UDim2.fromOffset(66, 20)
    fpsLbl.Position = UDim2.new(0, 88, 0.5, 0)
    fpsLbl.AnchorPoint = Vector2.new(0, 0.5)
    fpsLbl.BackgroundTransparency = 1
    fpsLbl.Font = Enum.Font.GothamBold
    fpsLbl.Text = "60 FPS"
    fpsLbl.TextColor3 = Color3.fromRGB(74, 222, 128)
    fpsLbl.TextSize = 12
    fpsLbl.TextXAlignment = Enum.TextXAlignment.Left
    fpsLbl.Parent = pill

    local dotLbl = Instance.new("TextLabel")
    dotLbl.Size = UDim2.fromOffset(10, 20)
    dotLbl.Position = UDim2.new(0, 152, 0.5, 0)
    dotLbl.AnchorPoint = Vector2.new(0, 0.5)
    dotLbl.BackgroundTransparency = 1
    dotLbl.Font = Enum.Font.GothamBold
    dotLbl.Text = "·"
    dotLbl.TextColor3 = Color3.fromRGB(100, 116, 139)
    dotLbl.TextSize = 14
    dotLbl.Parent = pill

    local pingLbl = Instance.new("TextLabel")
    pingLbl.Size = UDim2.fromOffset(64, 20)
    pingLbl.Position = UDim2.new(0, 164, 0.5, 0)
    pingLbl.AnchorPoint = Vector2.new(0, 0.5)
    pingLbl.BackgroundTransparency = 1
    pingLbl.Font = Enum.Font.GothamBold
    pingLbl.Text = "0 ms"
    pingLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
    pingLbl.TextSize = 12
    pingLbl.TextXAlignment = Enum.TextXAlignment.Left
    pingLbl.Parent = pill

    local pillHit = Instance.new("TextButton")
    pillHit.Size = UDim2.fromScale(1, 1)
    pillHit.BackgroundTransparency = 1
    pillHit.Text = ""
    pillHit.Parent = pill

    local frameAccum, dtAccum, statElapsed, lastMeasuredFps = 0, 0, 0, 60
    local function refreshPillStatsText(fpsVal)
        local fps = fpsVal or lastMeasuredFps or 60
        local pingMs = 0
        pcall(function()
            local net = StatsSvc and StatsSvc:FindFirstChild("Network")
            local ssi = net and net:FindFirstChild("ServerStatsItem")
            local dp = ssi and ssi:FindFirstChild("Data Ping")
            if dp and dp.GetValue then pingMs = math.floor(dp:GetValue() + 0.5) end
        end)
        fpsLbl.Text = tostring(fps) .. " FPS"
        fpsLbl.TextColor3 = (fps >= 50 and Color3.fromRGB(74, 222, 128))
            or (fps >= 30 and Color3.fromRGB(251, 191, 36))
            or Color3.fromRGB(248, 113, 113)
        pingLbl.Text = tostring(pingMs) .. " ms"
        pingLbl.TextColor3 = (pingMs <= 90 and Color3.fromRGB(56, 189, 248))
            or (pingMs <= 180 and Color3.fromRGB(251, 191, 36))
            or Color3.fromRGB(248, 113, 113)
    end

    Conns.koyoxPillStats = RunService.RenderStepped:Connect(function(dt)
        if not State.Alive or isShuttingDown then return end
        if not pill.Visible then return end
        pillGrad.Rotation = (pillGrad.Rotation + dt * 48) % 360
        frameAccum = frameAccum + 1
        dtAccum = dtAccum + dt
        statElapsed = statElapsed + dt
        if statElapsed >= 0.4 then
            lastMeasuredFps = (dtAccum > 0) and math.floor((frameAccum / dtAccum) + 0.5) or 60
            frameAccum, dtAccum, statElapsed = 0, 0, 0
            refreshPillStatsText(lastMeasuredFps)
        end
    end)

    local pillSavedPos = UDim2.new(0.5, 0, 0, 12)
    local function showPillAnimated()
        refreshPillStatsText(lastMeasuredFps)
        frameAccum, dtAccum, statElapsed = 0, 0, 0
        pill.Position = UDim2.new(pillSavedPos.X.Scale, pillSavedPos.X.Offset, 0, -44)
        pillScale.Scale = 0.78
        pill.Visible = true
        TweenService:Create(pill, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = pillSavedPos,
        }):Play()
        TweenService:Create(pillScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Scale = 1,
        }):Play()
    end

    local function hidePillAnimated()
        if not pill.Visible then return end
        TweenService:Create(pillScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Scale = 0.76,
        }):Play()
        TweenService:Create(pill, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Position = UDim2.new(pillSavedPos.X.Scale, pillSavedPos.X.Offset, 0, -44),
        }):Play()
        task.delay(0.18, function()
            if uiVisible then
                pill.Visible = false
                pillScale.Scale = 1
                pill.Position = pillSavedPos
            end
        end)
    end

    local function revealMainWindow()
        if not mainFrame or isShuttingDown then return end
        if animBusy and uiVisible then return end
        S._splashBlockingOpen = false
        animSerial = animSerial + 1
        local mySerial = animSerial
        animBusy = true
        uiVisible = true
        Window.Closed = false
        hidePillAnimated()

        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 900
        local h = (savedSize.Y.Offset > 120) and savedSize.Y.Offset or 560
        local fullSize = UDim2.fromOffset(w, h)

        mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        mainFrame.Position = UDim2.fromScale(0.5, 0.5)
        mainFrame.ClipsDescendants = true
        mainFrame.Size = UDim2.fromOffset(w, 10)
        if mainScale then mainScale.Scale = 0.94 end
        mainFrame.Visible = true

        TweenService:Create(mainFrame, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = fullSize,
        }):Play()
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = 1,
            }):Play()
        end
        task.delay(0.06, function()
            pcall(function()
                if defaultOpenTab and defaultOpenTab.Select then defaultOpenTab:Select() end
                if Window.SelectTab then Window:SelectTab(1) end
            end)
            refreshAllSectionHeights()
        end)
        task.delay(0.42, function()
            if animSerial ~= mySerial then return end
            animBusy = false
            if mainFrame and uiVisible then
                mainFrame.ClipsDescendants = false
                mainFrame.Size = fullSize
            end
            refreshAllSectionHeights()
        end)
    end

    local function minimizeMainWindow()
        if not mainFrame or isShuttingDown then return end
        if animBusy and not uiVisible then return end
        if not uiVisible and not mainFrame.Visible then return end
        animSerial = animSerial + 1
        local mySerial = animSerial
        animBusy = true
        uiVisible = false
        Window.Closed = true

        if mainFrame.Visible and mainFrame.Size.Y.Offset > 120 then
            savedSize = mainFrame.Size
        end
        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 900
        mainFrame.ClipsDescendants = true

        TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.fromOffset(w, 8),
            Position = UDim2.new(0.5, 0, 0.14, 0),
        }):Play()
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
                Scale = 0.88,
            }):Play()
        end
        showPillAnimated()
        task.delay(0.26, function()
            if animSerial ~= mySerial then return end
            animBusy = false
            if mainFrame and not uiVisible then
                mainFrame.Visible = false
                mainFrame.ClipsDescendants = false
                mainFrame.Size = savedSize
                mainFrame.Position = UDim2.fromScale(0.5, 0.5)
                if mainScale then mainScale.Scale = 1 end
            end
        end)
    end

    local function toggleMainWindow()
        if animBusy then return end
        if uiVisible then minimizeMainWindow() else revealMainWindow() end
    end

    pillHit.MouseEnter:Connect(function()
        if pill.Visible then
            TweenService:Create(pillScale, TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.05 }):Play()
            TweenService:Create(pillStroke, TweenInfo.new(0.14), { Transparency = 0 }):Play()
        end
    end)
    pillHit.MouseLeave:Connect(function()
        if pill.Visible then
            TweenService:Create(pillScale, TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            TweenService:Create(pillStroke, TweenInfo.new(0.14), { Transparency = 0.2 }):Play()
        end
    end)

    do
        local dragging, dragStart, startPos, moved = false, nil, nil, false
        pillHit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                moved = false
                dragStart = inp.Position
                startPos = pill.Position
            end
        end)
        Conns.koyoxPillDragMove = UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local delta = inp.Position - dragStart
                if math.abs(delta.X) > 5 or math.abs(delta.Y) > 5 then moved = true end
                if moved then
                    pillSavedPos = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                    pill.Position = pillSavedPos
                end
            end
        end)
        Conns.koyoxPillDragEnd = UserInputService.InputEnded:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                if not moved and not uiVisible and pill.Visible and not animBusy then
                    revealMainWindow()
                end
            end
        end)
    end

    pcall(function()
        local innerMain = mainFrame and mainFrame:FindFirstChild("Main")
        local topbar = innerMain and innerMain:FindFirstChild("Topbar")
        if topbar then
            local minBtn, bestLo = nil, math.huge
            for _, d in ipairs(topbar:GetDescendants()) do
                if d:IsA("ImageButton") or d:IsA("TextButton") then
                    local lo = d.Parent and d.Parent:IsA("GuiObject") and d.Parent.LayoutOrder or 9999
                    if lo == 997 then minBtn = d; break
                    elseif lo >= 900 and lo < bestLo then bestLo = lo; minBtn = d end
                end
            end
            if minBtn then
                if getconnections then
                    for _, c in ipairs(getconnections(minBtn.MouseButton1Click)) do pcall(function() c:Disable() end) end
                    for _, c in ipairs(getconnections(minBtn.Activated)) do pcall(function() c:Disable() end) end
                end
                minBtn.MouseButton1Click:Connect(minimizeMainWindow)
            end
        end
    end)

    Window.Open = function() revealMainWindow() end
    Window.Close = function() minimizeMainWindow() end
    Window.Toggle = function() toggleMainWindow() end

    Conns.koyoxToggleKey = UserInputService.InputBegan:Connect(function(inp, gp)
        if gp or not State.Alive or isShuttingDown then return end
        if inp.KeyCode == Enum.KeyCode.RightControl then toggleMainWindow() end
    end)

    S.RevealMainWindow = revealMainWindow
    S.MinimizeMainWindow = minimizeMainWindow
end

Window:OnDestroy(function()
    if not isShuttingDown then
        isShuttingDown = true
        pcall(Fn.shutdown)
    end
end)

Window:Tag({
    Title = "Build #" .. tostring(S.BuildStamp or "1"),
    Icon = "tag",
    Color = Color3.fromHex("#8B5CF6"),
    Radius = 10,
})

local StatusTag = Window:Tag({
    Title = "Ready",
    Icon = "activity",
    Color = Color3.fromHex("#252B3B"),
    Radius = 10,
})

-- Layout & Reusable Card Helpers
local function makeDualColumns(tabObj)
    local origCF = tabObj.UIElements.ContainerFrame
    origCF.ScrollingEnabled = false
    origCF.AutomaticCanvasSize = Enum.AutomaticSize.None
    origCF.CanvasSize = UDim2.new(0, 0, 0, 0)
    local pad = origCF:FindFirstChildOfClass("UIPadding")
    if pad then
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.PaddingLeft = UDim.new(0, 10)
        pad.PaddingRight = UDim.new(0, 10)
    end
    local origLayout = origCF:FindFirstChildOfClass("UIListLayout")
    if origLayout then origLayout:Destroy() end

    local dualHost = Instance.new("Frame")
    dualHost.Name = "DualColumnsHost"
    dualHost.Size = UDim2.fromScale(1, 1)
    dualHost.BackgroundTransparency = 1
    dualHost.Parent = origCF
    task.defer(function()
        for _, ch in ipairs(origCF:GetChildren()) do
            if ch ~= dualHost and ch:IsA("GuiObject") then ch.Visible = false end
        end
    end)

    local function createColScroll(name, sizeUDim, posUDim, padL, padR)
        local sf = Instance.new("ScrollingFrame")
        sf.Name = name
        sf.Size = sizeUDim
        sf.Position = posUDim
        sf.BackgroundTransparency = 1
        sf.BorderSizePixel = 0
        sf.ScrollBarThickness = 2
        sf.ScrollBarImageColor3 = Color3.fromRGB(165, 175, 205)
        sf.ScrollBarImageTransparency = 0.55
        sf.ElasticBehavior = Enum.ElasticBehavior.Never
        sf.CanvasSize = UDim2.new(0, 0, 0, 0)
        sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
        sf.ScrollingDirection = Enum.ScrollingDirection.Y
        sf.Parent = dualHost
        local p = Instance.new("UIPadding")
        p.PaddingTop = UDim.new(0, 2)
        p.PaddingBottom = UDim.new(0, 8)
        p.PaddingLeft = UDim.new(0, padL)
        p.PaddingRight = UDim.new(0, padR)
        p.Parent = sf
        local l = Instance.new("UIListLayout")
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Padding = UDim.new(0, 6)
        l.Parent = sf
        return sf
    end

    local leftSF = createColScroll("LeftColumn", UDim2.new(0.5, -6, 1, 0), UDim2.new(0, 0, 0, 0), 2, 6)
    local midLine = Instance.new("Frame")
    midLine.Name = "ColumnDivider"
    midLine.Size = UDim2.new(0, 1, 1, -12)
    midLine.Position = UDim2.new(0.5, 0, 0, 6)
    midLine.AnchorPoint = Vector2.new(0.5, 0)
    midLine.BackgroundColor3 = Color3.new(1, 1, 1)
    midLine.BackgroundTransparency = 0.90
    midLine.BorderSizePixel = 0
    midLine.Parent = dualHost
    local rightSF = createColScroll("RightColumn", UDim2.new(0.5, -6, 1, 0), UDim2.new(0.5, 6, 0, 0), 6, 2)

    local function makeSecCol(sf, title, icon)
        local prevCF = tabObj.UIElements.ContainerFrame
        tabObj.UIElements.ContainerFrame = sf
        local sec = tabObj:Section({
            Title = title,
            Icon = icon,
            Box = true,
            Opened = true,
            TextSize = 13,
            DescTextSize = 11,
            HeaderSize = 26,
            IconSize = 14,
            Padding = 4,
        })
        if sec and sec.ElementFrame then
            sec.ElementFrame.Parent = sf
            task.defer(function()
                local ef = sec.ElementFrame
                local outline = ef and ef:FindFirstChild("Outline")
                local content = outline and outline:FindFirstChild("Content")
                local lay = content and content:FindFirstChildOfClass("UIListLayout")
                if ef and lay then
                    local function syncSecH()
                        if sec.Opened ~= false and lay.AbsoluteContentSize.Y > 0 then
                            local targetH = lay.AbsoluteContentSize.Y + 52
                            ef.Size = UDim2.new(1, 0, 0, targetH)
                            if outline and outline:IsA("GuiObject") then
                                outline.Size = UDim2.new(1, 0, 0, targetH - 6)
                            end
                        end
                    end
                    table.insert(allSectionSyncers, syncSecH)
                    lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncSecH)
                    ef:GetPropertyChangedSignal("Visible"):Connect(function()
                        if ef.Visible then task.defer(syncSecH) end
                    end)
                    syncSecH()
                end
            end)
        end
        local secWrapper = setmetatable({
            _raw = sec,
            _scroll = sf,
        }, {
            __index = function(_, k)
                local v = sec[k]
                if type(v) == "function" then
                    return function(_self, ...)
                        local prev = tabObj.UIElements.ContainerFrame
                        tabObj.UIElements.ContainerFrame = sf
                        local res = v(sec, ...)
                        tabObj.UIElements.ContainerFrame = prev
                        return res
                    end
                end
                return v
            end,
        })
        tabObj.UIElements.ContainerFrame = prevCF
        return secWrapper
    end

    return {
        Left = function(title, icon) return makeSecCol(leftSF, title, icon) end,
        Right = function(title, icon) return makeSecCol(rightSF, title, icon) end,
    }
end

local function createCardFrame(sec, name, padV)
    local raw = sec and sec._raw or sec
    local outline = raw and raw.ElementFrame and raw.ElementFrame:FindFirstChild("Outline")
    local content = outline and outline:FindFirstChild("Content")
    if not content then return nil end

    local card = Instance.new("Frame")
    card.Name = name
    card:SetAttribute("SO_NoCompact", true)
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = Color3.fromRGB(24, 29, 41)
    card.BackgroundTransparency = 0.25
    card.BorderSizePixel = 0
    card.Parent = content
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
    local cStroke = Instance.new("UIStroke")
    cStroke.Color = Color3.new(1, 1, 1)
    cStroke.Transparency = 0.90
    cStroke.Thickness = 1
    cStroke.Parent = card

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, padV or 7)
    pad.PaddingBottom = UDim.new(0, padV or 8)
    pad.PaddingLeft = UDim.new(0, 9)
    pad.PaddingRight = UDim.new(0, 9)
    pad.Parent = card

    local vLay = Instance.new("UIListLayout")
    vLay.FillDirection = Enum.FillDirection.Vertical
    vLay.SortOrder = Enum.SortOrder.LayoutOrder
    vLay.Padding = UDim.new(0, 5)
    vLay.Parent = card
    return card
end

-- Single-select segmented pill selector
local function addSegmentedSelector(sec, title, desc, options, initialKey, onSelect, maxCols)
    local card = createCardFrame(sec, "Seg_" .. tostring(title))
    if not card then return nil end

    local hdr = Instance.new("TextLabel")
    hdr.Size = UDim2.new(1, 0, 0, 14)
    hdr.BackgroundTransparency = 1
    hdr.Font = Enum.Font.GothamSemibold
    hdr.Text = tostring(title or "")
    hdr.TextColor3 = Color3.fromRGB(241, 245, 249)
    hdr.TextSize = 12
    hdr.TextXAlignment = Enum.TextXAlignment.Left
    hdr.LayoutOrder = 1
    hdr.Parent = card

    local descLbl
    if desc and desc ~= "" then
        descLbl = Instance.new("TextLabel")
        descLbl.Size = UDim2.new(1, 0, 0, 0)
        descLbl.AutomaticSize = Enum.AutomaticSize.Y
        descLbl.BackgroundTransparency = 1
        descLbl.Font = Enum.Font.Gotham
        descLbl.Text = tostring(desc)
        descLbl.TextColor3 = Color3.fromRGB(165, 180, 203)
        descLbl.TextSize = 10
        descLbl.TextWrapped = true
        descLbl.RichText = true
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.LayoutOrder = 2
        descLbl.Parent = card
    end

    local btnRow = Instance.new("Frame")
    btnRow.Size = UDim2.new(1, 0, 0, 0)
    btnRow.AutomaticSize = Enum.AutomaticSize.Y
    btnRow.BackgroundTransparency = 1
    btnRow.LayoutOrder = 3
    btnRow.Parent = card

    local cols = math.min(#options, maxCols or 4)
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(1 / math.max(1, cols), -4, 0, 25)
    grid.CellPadding = UDim2.new(0, 4, 0, 4)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = btnRow

    local activeKey = initialKey
    local btns = {}

    local function styleAll(cur)
        activeKey = cur
        for _, opt in ipairs(options) do
            local btn = btns[opt.Key]
            if btn then
                local isOn = (opt.Key == cur)
                local col = isOn and (opt.Color or Color3.fromRGB(139, 92, 246)) or Color3.fromRGB(36, 43, 59)
                TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundColor3 = col }):Play()
                btn.TextColor3 = isOn and Color3.new(1, 1, 1) or Color3.fromRGB(186, 198, 218)
            end
        end
    end

    for idx, opt in ipairs(options) do
        local b = Instance.new("TextButton")
        b.Name = "Opt_" .. tostring(opt.Key)
        b.LayoutOrder = idx
        b.BackgroundColor3 = Color3.fromRGB(36, 43, 59)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamSemibold
        b.Text = tostring(opt.Label or opt.Key)
        b.TextSize = 11
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.AutoButtonColor = false
        b.Parent = btnRow
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        btns[opt.Key] = b

        b.MouseButton1Click:Connect(function()
            styleAll(opt.Key)
            if descLbl and opt.Desc then descLbl.Text = tostring(opt.Desc) end
            if onSelect then onSelect(opt.Key) end
        end)
    end

    styleAll(activeKey)

    return {
        Set = function(k)
            styleAll(k)
            if descLbl then
                for _, opt in ipairs(options) do
                    if opt.Key == k and opt.Desc then descLbl.Text = tostring(opt.Desc); break end
                end
            end
        end,
    }
end

-- Compact multi-chip or quick-action grid inside any Section
local function addChipGrid(sec, title, desc, items, cols, rowH)
    local card = createCardFrame(sec, "Chips_" .. tostring(title))
    if not card then return nil end

    local hdr
    if title and title ~= "" then
        hdr = Instance.new("TextLabel")
        hdr.Size = UDim2.new(1, 0, 0, 14)
        hdr.BackgroundTransparency = 1
        hdr.Font = Enum.Font.GothamSemibold
        hdr.Text = tostring(title)
        hdr.TextColor3 = Color3.fromRGB(241, 245, 249)
        hdr.TextSize = 12
        hdr.TextXAlignment = Enum.TextXAlignment.Left
        hdr.LayoutOrder = 1
        hdr.Parent = card
    end

    local descLbl
    if desc and desc ~= "" then
        descLbl = Instance.new("TextLabel")
        descLbl.Size = UDim2.new(1, 0, 0, 0)
        descLbl.AutomaticSize = Enum.AutomaticSize.Y
        descLbl.BackgroundTransparency = 1
        descLbl.Font = Enum.Font.Gotham
        descLbl.Text = tostring(desc)
        descLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
        descLbl.TextSize = 10
        descLbl.TextWrapped = true
        descLbl.TextXAlignment = Enum.TextXAlignment.Left
        descLbl.LayoutOrder = 2
        descLbl.Parent = card
    end

    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 0)
    holder.AutomaticSize = Enum.AutomaticSize.Y
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = 3
    holder.Parent = card

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(1 / math.max(1, cols or 2), -4, 0, rowH or 26)
    grid.CellPadding = UDim2.new(0, 4, 0, 4)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = holder

    local btns = {}
    for idx, it in ipairs(items) do
        local b = Instance.new("TextButton")
        b.Name = "Chip_" .. tostring(it.Key or idx)
        b.LayoutOrder = idx
        b.BackgroundColor3 = Color3.fromRGB(36, 43, 59)
        b.BorderSizePixel = 0
        b.Font = Enum.Font.GothamSemibold
        b.Text = tostring(it.Label or it.Key)
        b.TextSize = it.TextSize or 11
        b.TextColor3 = Color3.fromRGB(203, 213, 225)
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.AutoButtonColor = false
        b.Parent = holder
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        local st = Instance.new("UIStroke")
        st.Color = Color3.new(1, 1, 1)
        st.Transparency = 0.90
        st.Thickness = 1
        st.Parent = b
        btns[it.Key or idx] = { btn = b, stroke = st, item = it }

        b.MouseButton1Click:Connect(function()
            if it.OnClick then it.OnClick(b, st) end
        end)
    end

    return {
        Buttons = btns,
        SetDesc = function(t) if descLbl then descLbl.Text = tostring(t or "") end end,
        SetChip = function(key, active, label, activeColor)
            local rec = btns[key]
            if not rec then return end
            if label then rec.btn.Text = tostring(label) end
            local bg = active and (activeColor or Color3.fromRGB(139, 92, 246)) or Color3.fromRGB(36, 43, 59)
            TweenService:Create(rec.btn, TweenInfo.new(0.14), { BackgroundColor3 = bg }):Play()
            rec.btn.TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(178, 190, 210)
            rec.stroke.Transparency = active and 0.45 or 0.90
        end,
    }
end

-- ==========================================
-- TABS (5 Balanced Tabs: Auto Farm First!)
-- ==========================================
local farmTab   = Window:Tab({ Title = "Auto Farm", Icon = "swords" })
local combatTab = Window:Tab({ Title = "Combat & Bypass", Icon = "shield" })
local worldTab  = Window:Tab({ Title = "Boss & World", Icon = "compass" })
local rollTab   = Window:Tab({ Title = "Auto Roll", Icon = "dices" })
local configTab = Window:Tab({ Title = "Config", Icon = "settings" })

defaultOpenTab = farmTab

local farmCols   = makeDualColumns(farmTab)
local combatCols = makeDualColumns(combatTab)
local worldCols  = makeDualColumns(worldTab)
local rollCols   = makeDualColumns(rollTab)

-- ==========================================
-- TAB 1: UNIFIED AUTO ROLL (ALL-IN-ONE PAGE)
-- ==========================================
local secRollStatus  = rollCols.Left("Live Status & Pity", "activity")
local secRollTargets = rollCols.Left("Target Selection (Bloodline & Element)", "crosshair")
local secRollCtrl    = rollCols.Right("Auto Roll Controls", "play")
local secRollTools   = rollCols.Right("Quick Actions & Bag", "briefcase")
local secRollHist    = rollCols.Right("Recent Roll History", "history")

local liveStatusPara = secRollStatus:Paragraph({
    Title = "Loading Spins data...",
    Desc = "Reading game state...",
})

-- Min Rarity selectors + Compact 2-Column Target Chips
local raritySegs = {}
local targetChips = {}

local function buildCompactTargets(kind, title, rarOpts, presets)
    local seg = addSegmentedSelector(
        secRollTargets,
        title .. " · Min Rarity",
        nil,
        rarOpts,
        State.MinRarity[kind],
        function(k)
            State.MinRarity[kind] = k
            if Fn.syncStatusUi then Fn.syncStatusUi() end
        end,
        5
    )
    raritySegs[kind] = seg

    local chipItems = {}
    for _, p in ipairs(presets) do
        table.insert(chipItems, {
            Key = "__preset_" .. p.Key,
            Label = "⚡ " .. p.Label,
            TextSize = 10,
            OnClick = function()
                p.Action()
                Fn.syncTargetUi()
                Fn.syncStatusUi()
            end,
        })
    end

    local catalog = Fn.getCatalog(kind)
    for _, item in ipairs(catalog) do
        local ch = item.rollable and string.format("%.2f%%", item.currentChance) or "Off"
        local kanji = (item.kanji ~= "") and (item.kanji .. " ") or ""
        table.insert(chipItems, {
            Key = item.id,
            Label = string.format("%s%s (%s)", kanji, item.name, ch),
            TextSize = 10,
            Color = Cfg.RarityColors[item.rarity] or Color3.fromRGB(139, 92, 246),
            Rollable = item.rollable,
            Item = item,
            OnClick = function()
                if not item.rollable then
                    Fn.notify("Unrollable", item.name .. " is currently disabled from rolling.", 2)
                    return
                end
                local cur = State.TargetNames[kind][item.id] == true
                State.TargetNames[kind][item.id] = (not cur) and true or nil
                Fn.syncTargetUi()
                Fn.syncStatusUi()
            end,
        })
    end

    targetChips[kind] = addChipGrid(
        secRollTargets,
        title .. " · Target Names",
        "Button color = Rarity tier · Drop rates auto-adjust for 2x Luck",
        chipItems,
        2,
        26
    )
end

buildCompactTargets("bloodline", "Bloodline", {
    { Key = "off",       Label = "Off",    Color = Color3.fromRGB(100, 116, 139) },
    { Key = "rare",      Label = "Rare+",  Color = Color3.fromRGB(56, 189, 248) },
    { Key = "epic",      Label = "Epic+",  Color = Color3.fromRGB(168, 85, 247) },
    { Key = "legendary", Label = "Leg+",   Color = Color3.fromRGB(245, 158, 11) },
    { Key = "mythic",    Label = "Mythic", Color = Color3.fromRGB(244, 63, 94) },
}, {
    {
        Key = "mythic",
        Label = "Select Mythic",
        Action = function()
            table.clear(State.TargetNames.bloodline)
            for _, it in ipairs(Fn.getCatalog("bloodline")) do
                if it.rollable and it.rarity == "mythic" then State.TargetNames.bloodline[it.id] = true end
            end
        end,
    },
    {
        Key = "clear",
        Label = "Clear All",
        Action = function() table.clear(State.TargetNames.bloodline) end,
    },
})

buildCompactTargets("element", "Element", {
    { Key = "off",       Label = "Off",    Color = Color3.fromRGB(100, 116, 139) },
    { Key = "uncommon",  Label = "Uncom+", Color = Color3.fromRGB(74, 222, 128) },
    { Key = "rare",      Label = "Rare+",  Color = Color3.fromRGB(56, 189, 248) },
    { Key = "legendary", Label = "Leg",    Color = Color3.fromRGB(245, 158, 11) },
}, {
    {
        Key = "leg",
        Label = "Select Legendary",
        Action = function()
            table.clear(State.TargetNames.element)
            for _, it in ipairs(Fn.getCatalog("element")) do
                if it.rollable and it.rarity == "legendary" then State.TargetNames.element[it.id] = true end
            end
        end,
    },
    {
        Key = "clear",
        Label = "Clear All",
        Action = function() table.clear(State.TargetNames.element) end,
    },
})

-- Right Column of Unified Auto Roll
local autoRollToggle = secRollCtrl:Toggle({
    Title = "Enable Auto Roll",
    Desc = "Free automatic rolling without the Auto Spin Gamepass",
    Value = State.AutoRollEnabled,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoRoll(false) else Fn.stopAutoRoll("Stopped by user", false) end
    end,
})

local modeSeg = addSegmentedSelector(
    secRollCtrl,
    "Roll Mode",
    nil,
    {
        { Key = "Bloodline", Label = "Bloodline", Color = Color3.fromRGB(147, 51, 234) },
        { Key = "Element",   Label = "Element",   Color = Color3.fromRGB(14, 165, 233) },
        { Key = "Both",      Label = "Both (BL→EL)", Color = Color3.fromRGB(236, 72, 153) },
    },
    State.RollMode,
    function(k)
        State.RollMode = k
        if Fn.syncStatusUi then Fn.syncStatusUi() end
    end,
    3
)

local STOP_CONDS = {
    {
        Key = "Or",
        Label = "Name or Rarity",
        Color = Color3.fromRGB(16, 185, 129),
        Desc = "<b>Name or Rarity:</b> Stops as soon as you roll a <b>selected target</b> OR meet the <b>minimum rarity</b>.",
    },
    {
        Key = "NameOnly",
        Label = "Name Only",
        Color = Color3.fromRGB(59, 130, 246),
        Desc = "<b>Name Only:</b> Rolls until you obtain one of your <b>selected target names</b> (ignores other rarities).",
    },
    {
        Key = "RarityOnly",
        Label = "Rarity Only",
        Color = Color3.fromRGB(245, 158, 11),
        Desc = "<b>Rarity Only:</b> Stops immediately upon rolling the configured minimum rarity or higher.",
    },
}

local function getStopCondDesc(key)
    for _, opt in ipairs(STOP_CONDS) do
        if opt.Key == key then return opt.Desc end
    end
    return STOP_CONDS[1].Desc
end

local stopCondSeg = addSegmentedSelector(
    secRollCtrl,
    "Stop Condition",
    getStopCondDesc(State.StopCondition),
    STOP_CONDS,
    State.StopCondition,
    function(k)
        State.StopCondition = k
        if Fn.syncStatusUi then Fn.syncStatusUi() end
    end,
    3
)

-- Compact Multi-Select Slot Chip Bars (4 columns each)
local slotChipCards = {}
for _, kind in ipairs({ "bloodline", "element" }) do
    local label = (kind == "bloodline") and "Bloodline Slots" or "Element Slots"
    local items = {}
    for i = 1, 4 do
        table.insert(items, {
            Key = i,
            Label = "S" .. tostring(i),
            TextSize = 11,
            OnClick = function()
                State.SelectedSlots[kind][i] = not (State.SelectedSlots[kind][i] == true)
                Fn.syncSlotChipsUi()
                Fn.syncStatusUi()
            end,
        })
    end
    slotChipCards[kind] = addChipGrid(secRollCtrl, label, "Loading slots...", items, 4, 26)
end

local fastModeToggle = secRollCtrl:Toggle({
    Title = "Fast Roll (Skip Animation Delay)",
    Value = State.FastMode,
    Callback = function(v) if not S.isSyncingUi then State.FastMode = (v == true) end end,
})

local skipMatchedToggle = secRollCtrl:Toggle({
    Title = "Skip Matched Slots (Overwrite Protection)",
    Value = State.SkipMatchedSlots,
    Callback = function(v)
        if not S.isSyncingUi then
            State.SkipMatchedSlots = (v == true)
            if Fn.syncStatusUi then Fn.syncStatusUi() end
        end
    end,
})

local autoOpenCustToggle = secRollCtrl:Toggle({
    Title = "Auto-Switch In-Game Roll Tab",
    Value = State.AutoOpenCustomize,
    Callback = function(v) if not S.isSyncingUi then State.AutoOpenCustomize = (v == true) end end,
})

-- Right Bottom: Quick Tools & Bag Chips
addChipGrid(secRollTools, "Quick Roll Shortcuts & Freebies", nil, {
    { Key = "open_bl", Label = "Open Bloodline Menu", OnClick = function() Fn.openCustomizeTab("bloodline") end },
    { Key = "open_el", Label = "Open Element Menu", OnClick = function() Fn.openCustomizeTab("element") end },
    { Key = "free_luck", Label = "Claim Free 2x Luck", OnClick = function() Fn.claimFreeLuck() end },
    { Key = "playtime", Label = "Claim Playtime Rewards", OnClick = function() Fn.claimReadyPlaytimeRewards() end },
    { Key = "sel_bl1", Label = "Equip BL Slot 1", OnClick = function() Fn.selectSlot("bloodline", 1) end },
    { Key = "sel_bl2", Label = "Equip BL Slot 2", OnClick = function() Fn.selectSlot("bloodline", 2) end },
    { Key = "sel_el1", Label = "Equip EL Slot 1", OnClick = function() Fn.selectSlot("element", 1) end },
    { Key = "sel_el2", Label = "Equip EL Slot 2", OnClick = function() Fn.selectSlot("element", 2) end },
}, 2, 25)

local bagStatusPara = secRollTools:Paragraph({
    Title = "Owned Bag",
    Desc = "Loading items...",
})

do
    local rs = Fn.getRollsState()
    if rs then
        local eqItems = {}
        for _, kind in ipairs({ "bloodline", "element" }) do
            local bag = rs[kind] and rs[kind].bag or {}
            for _, id in ipairs(bag) do
                local info = Fn.getEntryInfo(kind, id)
                local dispName = (info and info.name) or id
                table.insert(eqItems, {
                    Key = kind .. ":" .. id,
                    Label = string.format("Equip %s (%s)", dispName, kind == "bloodline" and "BL" or "EL"),
                    TextSize = 10,
                    OnClick = function()
                        Fn.equipFromBag(kind, id)
                        Fn.notify("Bag Equip", "Sent equip request for " .. dispName .. ".", 2)
                    end,
                })
            end
        end
        if #eqItems > 0 then
            addChipGrid(secRollTools, "Quick Equip from Bag (1-Click)", "Requires the Bag Gamepass to swap freely", eqItems, 2, 24)
        end
    end
end

local historyPara = secRollHist:Paragraph({
    Title = "Session Rolls: 0",
    Desc = "No rolls recorded in this session yet.",
})

-- ==========================================
-- TAB 1: AUTO FARM (BALANCED 50/50)
-- ==========================================
local secFarmStat   = farmCols.Left("Live Status", "activity")
local secFarmMode   = farmCols.Left("Farm Mode & Positioning", "map-pin")
local secFarmCtrl   = farmCols.Right("Farm Controls", "play")
local secFarmStatUp = farmCols.Right("Auto Stats", "trending-up")

local farmStatusPara = secFarmStat:Paragraph({
    Title = "Loading character status...",
    Desc = "Reading Level / Quest / Chakra...",
})

local FARM_MODES = {
    {
        Key = "Quest",
        Label = "Auto Quest",
        Color = Color3.fromRGB(16, 185, 129),
        Desc = "<b>Auto Quest:</b> Scans map quest NPCs, accepts best/pointer quests, collects items, and eliminates targets automatically.",
    },
    {
        Key = "Boss",
        Label = "Boss Hunter",
        Color = Color3.fromRGB(244, 63, 94),
        Desc = "<b>Boss Hunter:</b> Automatically tracks and hunts active server bosses (Kisumo, Hidano, Orochimura, Harashi, Zaruto...).",
    },
    {
        Key = "Kuromu",
        Label = "Kuromu Boss",
        Color = Color3.fromRGB(249, 115, 22),
        Desc = "<b>Kuromu Boss:</b> Travels to the Kuromu Arena and farms the Kuromu world boss automatically.",
    },
    {
        Key = "Training",
        Label = "Training Post",
        Color = Color3.fromRGB(59, 130, 246),
        Desc = "<b>Training Post:</b> Automatically attacks training posts (100% safe AFK Mastery & Stat farming).",
    },
    {
        Key = "NearestMob",
        Label = "Nearest Mob",
        Color = Color3.fromRGB(168, 85, 247),
        Desc = "<b>Nearest Mob:</b> Continuously engages the closest monsters in range.",
    },
}

local function getFarmModeDesc(key)
    for _, o in ipairs(FARM_MODES) do
        if o.Key == key then return o.Desc end
    end
    return FARM_MODES[1].Desc
end

local farmModeSeg = addSegmentedSelector(
    secFarmMode,
    "Farm Mode",
    getFarmModeDesc(State.Farm.Mode),
    FARM_MODES,
    State.Farm.Mode,
    function(k)
        State.Farm.Mode = k
        if Fn.syncFarmUi then Fn.syncFarmUi() end
    end,
    2
)

local attackPosSeg = addSegmentedSelector(
    secFarmMode,
    "Attack Position",
    "Attack from Behind, Above, Below (avoids counter-attacks), or Front.",
    {
        { Key = "Behind", Label = "Behind",  Color = Color3.fromRGB(16, 185, 129) },
        { Key = "Above",  Label = "Above ↑", Color = Color3.fromRGB(56, 189, 248) },
        { Key = "Below",  Label = "Below ↓", Color = Color3.fromRGB(168, 85, 247) },
        { Key = "Front",  Label = "Front",   Color = Color3.fromRGB(245, 158, 11) },
    },
    State.Farm.AttackPosition,
    function(k) State.Farm.AttackPosition = k end,
    4
)

local questRankSeg = addSegmentedSelector(
    secFarmMode,
    "Quest Rank Filter (Auto Quest)",
    "Choose Best to auto-select the highest rank for your level, or pick a specific rank.",
    {
        { Key = "Best", Label = "Best (Lv)", Color = Color3.fromRGB(139, 92, 246) },
        { Key = "F", Label = "F" },
        { Key = "E", Label = "E" },
        { Key = "D", Label = "D" },
        { Key = "C", Label = "C" },
        { Key = "B", Label = "B" },
        { Key = "A", Label = "A" },
        { Key = "S", Label = "S" },
    },
    State.Farm.QuestRank,
    function(k) State.Farm.QuestRank = k end,
    4
)

local autoFarmToggle = secFarmCtrl:Toggle({
    Title = "Enable Auto Farm",
    Desc = "Start or stop automated farming using the selected mode",
    Value = State.Farm.Enabled,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then
            if Fn.startAutoFarm then Fn.startAutoFarm(false) end
        else
            if Fn.stopAutoFarm then Fn.stopAutoFarm("Stopped by user", false) end
        end
    end,
})

local followPtrToggle = secFarmCtrl:Toggle({
    Title = "Follow Quest Pointer",
    Value = State.Farm.FollowGamePointer,
    Callback = function(v) if not S.isSyncingUi then State.Farm.FollowGamePointer = (v == true) end end,
})

local farmRepeatToggle = secFarmCtrl:Toggle({
    Title = "Auto Repeat Quest",
    Value = State.Farm.AutoRepeatQuest,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoRepeatQuest = (v == true) end end,
})

local farmSkipCollectToggle = secFarmCtrl:Toggle({
    Title = "Skip Collection Quests (Combat Only)",
    Value = State.Farm.SkipCollectQuests,
    Callback = function(v) if not S.isSyncingUi then State.Farm.SkipCollectQuests = (v == true) end end,
})

local noclipToggle = secFarmCtrl:Toggle({
    Title = "Noclip (Phase Through Obstacles)",
    Value = State.Farm.NoClip,
    Callback = function(v) if not S.isSyncingUi then State.Farm.NoClip = (v == true) end end,
})

local moveSpeedSlider = secFarmCtrl:Slider({
    Title = "Travel Speed (Studs/s · Recommended 68-78)",
    Step = 1,
    Value = { Min = 25, Max = 84, Default = State.Farm.MoveSpeed },
    Callback = function(v) if not S.isSyncingUi then State.Farm.MoveSpeed = tonumber(v) or 72 end end,
})

local heightOffsetSlider = secFarmCtrl:Slider({
    Title = "Vertical Offset · Above / Below (Studs)",
    Step = 0.5,
    Value = { Min = 3.5, Max = 13.0, Default = State.Farm.HeightOffset },
    Callback = function(v) if not S.isSyncingUi then State.Farm.HeightOffset = tonumber(v) or 6.5 end end,
})

local attackRangeSlider = secFarmCtrl:Slider({
    Title = "Attack Distance · Front / Behind (Studs)",
    Step = 0.2,
    Value = { Min = 1.8, Max = 6.0, Default = State.Farm.AttackRange },
    Callback = function(v) if not S.isSyncingUi then State.Farm.AttackRange = tonumber(v) or 3.4 end end,
})

local autoStatToggle = secFarmStatUp:Toggle({
    Title = "Auto Allocate Stat Points",
    Value = State.Farm.AutoStat,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoStat = (v == true) end end,
})

local statTargetSeg = addSegmentedSelector(
    secFarmStatUp,
    "Target Stat Attribute",
    nil,
    {
        { Key = "strength", Label = "Strength", Color = Color3.fromRGB(239, 68, 68) },
        { Key = "weapon",   Label = "Weapon",   Color = Color3.fromRGB(245, 158, 11) },
        { Key = "power",    Label = "Power",    Color = Color3.fromRGB(168, 85, 247) },
        { Key = "defense",  Label = "Defense",  Color = Color3.fromRGB(59, 130, 246) },
        { Key = "stamina",  Label = "Stamina",  Color = Color3.fromRGB(34, 197, 94) },
    },
    State.Farm.StatTarget,
    function(k) State.Farm.StatTarget = k end,
    3
)

-- ==========================================
-- TAB 2: COMBAT & BYPASS (BALANCED 50/50)
-- ==========================================
local secCombatMain = combatCols.Left("Smart Combat", "swords")
local secBypassMain = combatCols.Right("Bypass & Pro Utilities", "zap")
local secBypassInfo = combatCols.Right("Bypass Safety Info", "info")

local farmAttackToggle = secCombatMain:Toggle({
    Title = "Auto M1 Combo",
    Value = State.Farm.AutoAttack,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoAttack = (v == true) end end,
})

local farmWeaponToggle = secCombatMain:Toggle({
    Title = "Use Weapon Instead of Fists",
    Value = State.Farm.UseWeapon,
    Callback = function(v) if not S.isSyncingUi then State.Farm.UseWeapon = (v == true) end end,
})

local autoLockOnToggle = secCombatMain:Toggle({
    Title = "Auto Lock-On + Silent Aim",
    Desc = "Locks reticle and redirects skill aim onto targets automatically without moving your cursor",
    Value = State.Farm.AutoLockOn,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoLockOn = (v == true) end end,
})

local farmSkillToggle = secCombatMain:Toggle({
    Title = "Auto Jutsu Skills",
    Value = State.Farm.UseSkills,
    Callback = function(v) if not S.isSyncingUi then State.Farm.UseSkills = (v == true) end end,
})

local smartSpacingToggle = secCombatMain:Toggle({
    Title = "Smart Skill Spacing",
    Desc = "Automatically steps back for ranged skills and dashes in for close-range skills",
    Value = State.Farm.SmartSkillSpacing,
    Callback = function(v) if not S.isSyncingUi then State.Farm.SmartSkillSpacing = (v == true) end end,
})

local rangedDistSlider = secCombatMain:Slider({
    Title = "Ranged Skill Casting Distance (Studs)",
    Step = 1,
    Value = { Min = 10, Max = 26, Default = State.Farm.RangedDist },
    Callback = function(v) if not S.isSyncingUi then State.Farm.RangedDist = tonumber(v) or 16 end end,
})

local farmChakraToggle = secCombatMain:Toggle({
    Title = "Auto Charge Chakra (Below 25%)",
    Value = State.Farm.AutoChakra,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoChakra = (v == true) end end,
})

local farmSubToggle = secCombatMain:Toggle({
    Title = "Auto Substitution (Escape Stun)",
    Value = State.Farm.AutoSubstitute,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoSubstitute = (v == true) end end,
})

local farmModeAwakenToggle = secCombatMain:Toggle({
    Title = "Auto Mode / Bloodline Awakening",
    Value = State.Farm.AutoMode,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoMode = (v == true) end end,
})

local antiStunToggle = secBypassMain:Toggle({
    Title = "Anti-Stun & Anti-Knockback Bypass",
    Desc = "Prevents knockback, ragdoll, and enemy/boss combo locks automatically",
    Value = State.Farm.AntiStun,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AntiStun = (v == true) end end,
})

local extHitToggle = secBypassMain:Toggle({
    Title = "Extended M1 Hit (Above / Below Reach)",
    Desc = "Ensures reliable melee hit registration from Above/Below within safe server reach (< 20 studs)",
    Value = State.Farm.ExtendedHitM1,
    Callback = function(v) if not S.isSyncingUi then State.Farm.ExtendedHitM1 = (v == true) end end,
})

local bypassCdToggle = secBypassMain:Toggle({
    Title = "Bypass Skill Cooldown",
    Desc = "Resets client-side cooldowns (COOLDOWN.enforce=false) with safe pacing",
    Value = State.Farm.BypassSkillCD,
    Callback = function(v) if not S.isSyncingUi then State.Farm.BypassSkillCD = (v == true) end end,
})

local bossEspToggle = secBypassMain:Toggle({
    Title = "Boss & Kuromu ESP (Map-Wide HP Overlay)",
    Value = State.Farm.BossEsp,
    Callback = function(v) if not S.isSyncingUi then State.Farm.BossEsp = (v == true) end end,
})

local farmAutoClaimToggle = secBypassMain:Toggle({
    Title = "Auto Claim Daily & Playtime Rewards",
    Value = State.Farm.AutoClaimRewards,
    Callback = function(v) if not S.isSyncingUi then State.Farm.AutoClaimRewards = (v == true) end end,
})

secBypassInfo:Paragraph({
    Title = "Safety Summary (Verified Anticheat)",
    Desc = "• Movement Rate Limit: 90 studs/s (Recommended: 68–78)\n• Reach Flag: 20 studs (Extended Hit capped ≤ 15.5)\n• Noclip/Fly Correction: OFF · Cooldown/Chakra Enforce: OFF",
})

-- ==========================================
-- TAB 3: BOSS & WORLD (BALANCED 50/50)
-- ==========================================
local secWorldBoss = worldCols.Left("Boss Hunter & Rewards", "skull")
local secWorldTp   = worldCols.Right("Safe Travel (Teleport)", "navigation")

local bossOpts = { { Key = "Any", Label = "Any Boss", Color = Color3.fromRGB(244, 63, 94) } }
if bossesCfg and type(bossesCfg.LIST) == "table" then
    for _, b in ipairs(bossesCfg.LIST) do
        table.insert(bossOpts, { Key = b.id, Label = b.name or b.id })
    end
end
local bossTargetSeg = addSegmentedSelector(
    secWorldBoss,
    "Target Boss (Boss Hunter)",
    "Select a specific boss to hunt, or Any Boss to cycle all active bosses.",
    bossOpts,
    State.Farm.BossTarget,
    function(k) State.Farm.BossTarget = k end,
    3
)

addChipGrid(secWorldBoss, "Quick Claim Rewards (1-Click)", nil, {
    { Key = "daily",    Label = "🎁 Claim Daily Reward",     OnClick = function() Fn.claimDailyReward(false) end },
    { Key = "playtime", Label = "⏱ Claim Playtime Rewards",  OnClick = function() Fn.claimReadyPlaytimeRewards(false) end },
    { Key = "luck",     Label = "🍀 Claim Free 2x Luck",     OnClick = function() Fn.claimFreeLuck() end },
    { Key = "kuromu",   Label = "🔥 Go to Kuromu Arena",     OnClick = function()
        State.Farm.Mode = "Kuromu"
        if Fn.syncAllUi then Fn.syncAllUi() end
        Fn.notify("Mode", "Switched Farm Mode to Kuromu Boss.", 2)
    end },
}, 2, 26)

do
    local tpLocs = (Fn.getTeleportLocations and Fn.getTeleportLocations()) or {}
    local tpChips = {}
    for _, loc in ipairs(tpLocs) do
        table.insert(tpChips, {
            Key = loc.Key,
            Label = "📍 " .. tostring(loc.Label),
            TextSize = 11,
            OnClick = function()
                if Fn.travelToPoint then Fn.travelToPoint(loc.Pos, loc.Label) end
            end,
        })
    end
    if #tpChips > 0 then
        addChipGrid(secWorldTp, "Key Locations (Safe Glide)", "Glides smoothly through obstacles at a safe speed without rubberbanding", tpChips, 2, 28)
    end
end

-- ==========================================
-- TAB 3: CONFIG & WEBHOOK
-- ==========================================
local secWebhook = configTab:Section({ Title = "Discord Webhook Notifications", Icon = "bell", Box = true, Opened = true })
local secSystem  = configTab:Section({ Title = "Script System & Safety", Icon = "cpu", Box = true, Opened = true })

local webhookInput = secWebhook:Input({
    Title = "Discord Webhook URL",
    Placeholder = "https://discord.com/api/webhooks/...",
    Value = State.WebhookUrl,
    Callback = function(v) if not S.isSyncingUi then State.WebhookUrl = tostring(v or "") end end,
})

local whTargetToggle = secWebhook:Toggle({
    Title = "Notify on Target Hit / Out of Spins",
    Value = State.WebhookOnTarget,
    Callback = function(v) if not S.isSyncingUi then State.WebhookOnTarget = (v == true) end end,
})

local whRareToggle = secWebhook:Toggle({
    Title = "Notify on Legendary / Mythic Drops",
    Value = State.WebhookOnRare,
    Callback = function(v) if not S.isSyncingUi then State.WebhookOnRare = (v == true) end end,
})

secWebhook:Button({
    Title = "Test Webhook",
    Callback = function()
        local ok = Fn.sendWebhook("🔔 KoYoX Test", "Discord Webhook connection test from Shinobi Origins succeeded!", 0x8B5CF6)
        Fn.notify("Webhook", ok and "Test message sent!" or "Please enter a valid Webhook URL first.", 3)
    end,
})

local antiAfkToggle = secSystem:Toggle({
    Title = "Anti-AFK (Prevent 20-Min Idle Kick)",
    Value = State.AntiAfk,
    Callback = function(v) if not S.isSyncingUi then State.AntiAfk = (v == true) end end,
})

local hotReloadToggle = secSystem:Toggle({
    Title = "Auto Hot-Reload",
    Desc = "Automatically reloads when ShinobiOrigins/build.txt changes",
    Value = State.AutoHotReload,
    Callback = function(v) if not S.isSyncingUi then State.AutoHotReload = (v == true) end end,
})

secSystem:Button({
    Title = "Reload Script Now",
    Callback = function()
        local path = (S.BASE or "ShinobiOrigins/") .. "loader.lua"
        if loadfile and isfile and isfile(path) then
            env.__SO_HOT_STATE = {
                AutoRollEnabled = State.AutoRollEnabled,
                RollMode = State.RollMode,
                StopCondition = State.StopCondition,
                FastMode = State.FastMode,
                AutoOpenCustomize = State.AutoOpenCustomize,
                AutoSelectSlotUi = State.AutoSelectSlotUi,
                SkipMatchedSlots = State.SkipMatchedSlots,
                SelectedSlots = State.SelectedSlots,
                MinRarity = State.MinRarity,
                TargetNames = State.TargetNames,
                Farm = State.Farm,
                WebhookUrl = State.WebhookUrl,
                WebhookOnTarget = State.WebhookOnTarget,
                WebhookOnRare = State.WebhookOnRare,
                AntiAfk = State.AntiAfk,
                AutoHotReload = State.AutoHotReload,
                SessionRolls = State.SessionRolls,
                History = State.History,
            }
            pcall(loadfile(path))
        end
    end,
})

secSystem:Button({
    Title = "Unload Script",
    Callback = function()
        isShuttingDown = true
        pcall(Fn.shutdown)
    end,
})

-- ==========================================
-- LIVE UI SYNC & BACKGROUND UPDATER
-- ==========================================
function Fn.syncSlotChipsUi()
    local rs = Fn.getRollsState()
    for _, kind in ipairs({ "bloodline", "element" }) do
        local card = slotChipCards[kind]
        if card then
            local book = rs and rs[kind]
            local slots = book and book.slots or {}
            local open = book and book.open or {}
            local descParts = {}
            for i = 1, 4 do
                local isPicked = State.SelectedSlots[kind][i] == true
                local isOpen = open[i] == true
                local id = slots[i] or ""
                local info = (id ~= "") and Fn.getEntryInfo(kind, id) or nil
                local curName = (info and info.name) or (id ~= "" and id) or "Empty"
                local star = (book and book.selected == i) and "★" or ""
                local chipTxt
                if not isOpen then
                    chipTxt = string.format("S%d 🔒", i)
                    card.SetChip(i, false, chipTxt, Color3.fromRGB(71, 85, 105))
                    table.insert(descParts, string.format("S%d: Locked", i))
                else
                    local hit = Fn.isIdMatched(kind, id)
                    chipTxt = string.format("%sS%d%s", star, i, hit and " ✓" or "")
                    card.SetChip(i, isPicked, chipTxt, isPicked and Color3.fromRGB(16, 185, 129) or nil)
                    table.insert(descParts, string.format("%sS%d: %s", star, i, curName))
                end
            end
            card.SetDesc(table.concat(descParts, "  |  "))
        end
    end
end

function Fn.syncToggleUi()
    setToggleSafe(autoRollToggle, State.AutoRollEnabled)
    setToggleSafe(fastModeToggle, State.FastMode)
    setToggleSafe(skipMatchedToggle, State.SkipMatchedSlots)
    setToggleSafe(autoOpenCustToggle, State.AutoOpenCustomize)
    setToggleSafe(autoFarmToggle, State.Farm.Enabled)
    setToggleSafe(noclipToggle, State.Farm.NoClip)
    setToggleSafe(followPtrToggle, State.Farm.FollowGamePointer)
    setToggleSafe(farmAttackToggle, State.Farm.AutoAttack)
    setToggleSafe(farmWeaponToggle, State.Farm.UseWeapon)
    setToggleSafe(autoLockOnToggle, State.Farm.AutoLockOn)
    setToggleSafe(farmSkillToggle, State.Farm.UseSkills)
    setToggleSafe(smartSpacingToggle, State.Farm.SmartSkillSpacing)
    setToggleSafe(farmChakraToggle, State.Farm.AutoChakra)
    setToggleSafe(farmSubToggle, State.Farm.AutoSubstitute)
    setToggleSafe(farmModeAwakenToggle, State.Farm.AutoMode)
    setToggleSafe(antiStunToggle, State.Farm.AntiStun)
    setToggleSafe(extHitToggle, State.Farm.ExtendedHitM1)
    setToggleSafe(bypassCdToggle, State.Farm.BypassSkillCD)
    setToggleSafe(bossEspToggle, State.Farm.BossEsp)
    setToggleSafe(farmRepeatToggle, State.Farm.AutoRepeatQuest)
    setToggleSafe(farmSkipCollectToggle, State.Farm.SkipCollectQuests)
    setToggleSafe(farmAutoClaimToggle, State.Farm.AutoClaimRewards)
    setToggleSafe(autoStatToggle, State.Farm.AutoStat)
    setToggleSafe(whTargetToggle, State.WebhookOnTarget)
    setToggleSafe(whRareToggle, State.WebhookOnRare)
    setToggleSafe(antiAfkToggle, State.AntiAfk)
    setToggleSafe(hotReloadToggle, State.AutoHotReload)
    Fn.syncSlotChipsUi()
end

function Fn.syncTargetUi()
    if raritySegs.bloodline then raritySegs.bloodline.Set(State.MinRarity.bloodline) end
    if raritySegs.element then raritySegs.element.Set(State.MinRarity.element) end
    for _, kind in ipairs({ "bloodline", "element" }) do
        local grid = targetChips[kind]
        if grid then
            local isLucky = Fn.isLucky(kind)
            for id, rec in pairs(grid.Buttons) do
                if not tostring(id):find("^__preset_") and rec.item and rec.item.Item then
                    local it = rec.item.Item
                    local chNum = isLucky and it.luckyChance or it.baseChance
                    local chStr = it.rollable and string.format("%.2f%%", chNum) or "Off"
                    local kanji = (it.kanji ~= "") and (it.kanji .. " ") or ""
                    local lbl = string.format("%s%s (%s)", kanji, it.name, chStr)
                    local isSel = State.TargetNames[kind][id] == true
                    grid.SetChip(id, isSel, lbl, rec.item.Color)
                end
            end
        end
    end
end

local function syncBagText()
    local rs = Fn.getRollsState()
    if not rs then return end
    local blBag = (rs.bloodline and rs.bloodline.bag) or {}
    local elBag = (rs.element and rs.element.bag) or {}
    local function fmt(kind, arr)
        if #arr == 0 then return "Empty" end
        local t = {}
        for _, id in ipairs(arr) do
            local info = Fn.getEntryInfo(kind, id)
            table.insert(t, info and info.name or id)
        end
        return table.concat(t, ", ")
    end
    bagStatusPara:SetDesc(string.format("BL (%d): %s\nEL (%d): %s", #blBag, fmt("bloodline", blBag), #elBag, fmt("element", elBag)))
end

function Fn.syncFarmUi()
    if not State.Alive then return end
    setToggleSafe(autoFarmToggle, State.Farm.Enabled)
    local prof = uiState and uiState.profile and uiState.profile()
    local q = uiState and uiState.quest and uiState.quest()
    local lvl = prof and prof.level or "?"
    local ryo = prof and prof.ryo or 0
    local pts = prof and prof.stat_points or 0
    local ch = (uiState and uiState.player and uiState.player.chakra and math.floor(uiState.player.chakra())) or 0
    local chMax = (uiState and uiState.player and uiState.player.chakra_max and math.floor(uiState.player.chakra_max())) or 100

    local qText = "No Active Quest"
    if q and q.id and q.id ~= "" then
        local qi = questsCfg and questsCfg.get and questsCfg.get(q.id)
        local title = (qi and qi.title) or q.id
        local maxC = (qi and qi.count) or "?"
        qText = string.format("%s [%s] (%s/%s)", title, (qi and qi.rank or "?"), tostring(q.progress or 0), tostring(maxC))
    end

    local bossLine = (Fn.getAliveBossSummary and Fn.getAliveBossSummary()) or "-"
    farmStatusPara:SetTitle(string.format("Lv.%s  |  Ryo: %s  |  Stat Pts: %s", tostring(lvl), tostring(ryo), tostring(pts)))
    farmStatusPara:SetDesc(string.format(
        "Status: %s\nQuest: %s\nChakra: %d/%d  |  Kills: %d  |  Quests: %d\nActive Bosses: %s",
        tostring(State.Farm.TaskText or "Ready to Farm"),
        qText, ch, chMax, State.Farm.Kills or 0, State.Farm.QuestsDone or 0, bossLine
    ))
end

function Fn.syncStatusUi()
    if not State.Alive then return end
    local rs = Fn.getRollsState()
    if rs then
        local spins = rs.spins or 0
        local bl = rs.bloodline or {}
        local el = rs.element or {}
        local blPity = bl.pity or {}
        local elPity = el.pity or {}
        local luckText = "OFF"
        if rs.lucky == true then
            luckText = "2x LUCK (Permanent)"
        elseif Fn.getLuckLeft() > 0 then
            luckText = "2x LUCK (" .. Fn.formatDuration(Fn.getLuckLeft()) .. ")"
        elseif (bl.trial or 0) > 0 or (el.trial or 0) > 0 then
            luckText = string.format("Free Trial (BL:%d | EL:%d)", bl.trial or 0, el.trial or 0)
        end

        liveStatusPara:SetTitle(string.format("Spins: %d  |  %s", spins, luckText))
        liveStatusPara:SetDesc(string.format(
            "Status: %s\nBL Pity: Epic %d/100 · Leg %d/200 · Mythic %d/800\nEL Pity: Leg %d/200  |  Targets: BL(%d / %s) · EL(%d / %s)",
            tostring(State.CurrentTaskText or "Ready"),
            blPity.epic or 0, blPity.legendary or 0, blPity.mythic or 0,
            elPity.legendary or 0,
            Fn.countSelectedTargets("bloodline"), Fn.getRarityLabel(State.MinRarity.bloodline),
            Fn.countSelectedTargets("element"), Fn.getRarityLabel(State.MinRarity.element)
        ))

        Fn.syncSlotChipsUi()

        historyPara:SetTitle("Session Rolls: " .. tostring(State.SessionRolls))
        if #State.History == 0 then
            historyPara:SetDesc("No rolls recorded in this session yet.")
        else
            local lines = {}
            for i = 1, math.min(6, #State.History) do
                local h = State.History[i]
                local kTag = (h.kind == "bloodline") and "BL" or "EL"
                table.insert(lines, string.format("[%s] %s#%d: %s (%s)%s",
                    h.timeStr, kTag, h.slot, h.name, Fn.getRarityLabel(h.rarity), h.matched and " 🎯" or ""))
            end
            historyPara:SetDesc(table.concat(lines, "\n"))
        end

        pcall(function()
            if StatusTag and StatusTag.SetTitle then
                if State.AutoRollEnabled then
                    StatusTag:SetTitle("Rolling · " .. tostring(spins) .. " Spins")
                elseif State.Farm.Enabled then
                    StatusTag:SetTitle("Farming · " .. tostring(State.Farm.Mode))
                else
                    StatusTag:SetTitle("Ready · " .. tostring(spins) .. " Spins")
                end
            end
        end)
    end
    syncBagText()
    Fn.syncFarmUi()
end

function Fn.syncAllUi()
    modeSeg.Set(State.RollMode)
    stopCondSeg.Set(State.StopCondition)
    farmModeSeg.Set(State.Farm.Mode)
    attackPosSeg.Set(State.Farm.AttackPosition)
    questRankSeg.Set(State.Farm.QuestRank)
    bossTargetSeg.Set(State.Farm.BossTarget)
    statTargetSeg.Set(State.Farm.StatTarget)
    withUiSync(function()
        if webhookInput and webhookInput.Set then pcall(function() webhookInput:Set(State.WebhookUrl) end) end
        if moveSpeedSlider and moveSpeedSlider.Set then pcall(function() moveSpeedSlider:Set(State.Farm.MoveSpeed) end) end
        if heightOffsetSlider and heightOffsetSlider.Set then pcall(function() heightOffsetSlider:Set(State.Farm.HeightOffset) end) end
        if attackRangeSlider and attackRangeSlider.Set then pcall(function() attackRangeSlider:Set(State.Farm.AttackRange) end) end
        if rangedDistSlider and rangedDistSlider.Set then pcall(function() rangedDistSlider:Set(State.Farm.RangedDist) end) end
    end)
    Fn.syncToggleUi()
    Fn.syncTargetUi()
    Fn.syncStatusUi()
end

task.spawn(function()
    while State.Alive and not isShuttingDown do
        pcall(Fn.syncStatusUi)
        task.wait(0.75)
    end
end)

S.isSyncingUi = false
Fn.syncAllUi()
task.delay(0.08, function()
    pcall(function()
        if farmTab and farmTab.Select then farmTab:Select() end
        if Window.SelectTab then Window:SelectTab(1) end
    end)
    refreshAllSectionHeights()
end)
