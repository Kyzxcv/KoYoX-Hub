-- +1 Bizarre Stand Forge UI Layer (by KoYoX)
local S = ...

local RunService = S.RunService
local TweenService = S.TweenService
local UserInputService = S.UserInputService
local StatsSvc = S.Stats
local guiParent = S.guiParent
local env = S.env
local Cfg, State, Conns, UI, Fn = S.Cfg, S.State, S.Conns, S.UI, S.Fn

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
S.WindUI = WindUI

S.isSyncingUi = true
local isShuttingDown = false

local function withUiSync(fn)
    local prev = S.isSyncingUi
    S.isSyncingUi = true
    local ok, err = pcall(fn)
    S.isSyncingUi = prev
    if not ok then
        warn("[BizarreStandForge KoYoX UI]", err)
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
    Title = "Bizarre Stand Forge by KoYoX",
    Icon = "sparkles",
    Author = "by KoYoX · " .. tostring(Cfg.VERSION),
    Folder = "BizarreStandForge_KoYoX",
    Size = UDim2.fromOffset(920, 570),
    MinSize = Vector2.new(660, 410),
    MaxSize = Vector2.new(1280, 780),
    Theme = "Dark",
    Transparent = true,
    Resizable = true,
    SideBarWidth = 154,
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

-- Global Compact WindUI Styler
local function compactWindNode(inst)
    if not inst or inst:GetAttribute("BSF_Sized") then return end
    local mainWin = Window.UIElements and Window.UIElements.Main
    local cur = inst
    while cur and cur ~= mainWin do
        if cur:GetAttribute("BSF_NoCompact") then return end
        cur = cur.Parent
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        local sz = inst.TextSize
        if sz >= 18 then inst.TextSize = 13
        elseif sz >= 16 then inst.TextSize = 12
        elseif sz >= 14 then inst.TextSize = 11
        end
        inst:SetAttribute("BSF_Sized", true)
    elseif inst:IsA("UIPadding") then
        if inst.PaddingLeft.Offset > 8 then inst.PaddingLeft = UDim.new(0, 6) end
        if inst.PaddingRight.Offset > 8 then inst.PaddingRight = UDim.new(0, 6) end
        inst:SetAttribute("BSF_Sized", true)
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
    Title = "Bizarre Stand Forge · KoYoX",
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
    if not logoUri and type(assetFn) == "function" and isfile and isfile("BizarreStandForge/koyox_logo.png") then
        local okU, u = pcall(assetFn, "BizarreStandForge/koyox_logo.png")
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

    local savedSize = UDim2.fromOffset(920, 570)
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
        local oldHud = root and root:FindFirstChild("BSF_KoYoXHud")
        if oldHud then pcall(function() oldHud:Destroy() end) end
    end

    local hudGui = Instance.new("ScreenGui")
    hudGui.Name = "BSF_KoYoXHud"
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

        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 920
        local h = (savedSize.Y.Offset > 120) and savedSize.Y.Offset or 570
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
        task.delay(0.39, function()
            if animSerial ~= mySerial then return end
            animBusy = false
            if mainFrame and uiVisible then
                mainFrame.ClipsDescendants = false
                mainFrame.Size = fullSize
                if not S._tabInitSelected then
                    S._tabInitSelected = true
                    pcall(function()
                        if Window.SelectTab then Window:SelectTab(1) end
                    end)
                end
            end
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
        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 920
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
                            ef.Size = UDim2.new(1, 0, 0, lay.AbsoluteContentSize.Y + 58)
                        end
                    end
                    lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncSecH)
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
    card:SetAttribute("BSF_NoCompact", true)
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

    local cols = math.min(#options, maxCols or 3)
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

local function addChipGrid(sec, title, desc, items, cols, rowH)
    local card = createCardFrame(sec, "Chips_" .. tostring(title))
    if not card then return nil end

    if title and title ~= "" then
        local hdr = Instance.new("TextLabel")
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
        descLbl.TextColor3 = Color3.fromRGB(165, 180, 203)
        descLbl.TextSize = 10
        descLbl.TextWrapped = true
        descLbl.RichText = true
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
    grid.CellSize = UDim2.new(1 / math.max(1, cols or 3), -4, 0, rowH or 25)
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
-- TABS
-- ==========================================
local stageTab  = Window:Tab({ Title = "Stage & Mob Farm", Icon = "swords" })
local trainTab  = Window:Tab({ Title = "Train · Rebirth · Rare", Icon = "zap" })
local configTab = Window:Tab({ Title = "Config & Webhook", Icon = "settings" })

local stageCols = makeDualColumns(stageTab)
local trainCols = makeDualColumns(trainTab)

-- ==========================================
-- TAB 1: STAGE & MOB FARM
-- ==========================================
local secStageStatus = stageCols.Left("Live Stats", "activity")
local secStageWarp   = stageCols.Left("Stage Warp", "map-pin")
local secStageCtrl   = stageCols.Right("Auto Farm Control", "play")
local secCombatOpts  = stageCols.Right("Combat & Movement", "sliders")

local liveStatsPara = secStageStatus:Paragraph({
    Title = "Loading stats...",
    Desc = "Reading Gold / Power / Best Stage",
})

local STAGE_MODES = {
    {
        Key = "FarthestAffordable",
        Label = "Max Affordable",
        Color = Color3.fromRGB(16, 185, 129),
        Desc = "<b>Max Affordable:</b> Automatically warps to the highest cleared stage you can afford with Gold.",
    },
    {
        Key = "SelectedStage",
        Label = "Selected Stage",
        Color = Color3.fromRGB(139, 92, 246),
        Desc = "<b>Selected Stage:</b> Warps to the stage selected below (falls back to highest affordable if Fallback is enabled).",
    },
    {
        Key = "PushNext",
        Label = "Push Next (Free)",
        Color = Color3.fromRGB(14, 165, 233),
        Desc = "<b>Push Next (Free):</b> Enters the next unbeaten stage after Best Stage to unlock new stages.",
    },
}

local function getStageModeDesc(k)
    for _, o in ipairs(STAGE_MODES) do
        if o.Key == k then return o.Desc end
    end
    return STAGE_MODES[1].Desc
end

local stageModeSeg = addSegmentedSelector(
    secStageWarp,
    "Stage Mode",
    getStageModeDesc(State.StageMode),
    STAGE_MODES,
    State.StageMode,
    function(k)
        State.StageMode = k
        if Fn.syncStatusUi then Fn.syncStatusUi() end
    end,
    3
)

-- World filter 1..3 + 21-Stage compact grid inside secStageWarp
local pickedViewWorld = Fn.getStageWorld(State.TargetStage or 1)
local stagePickerGrid

local worldFilterSeg = addSegmentedSelector(
    secStageWarp,
    "Select World & Stage (for Selected Stage mode)",
    nil,
    {
        { Key = 1, Label = "World 1 (S1-21)", Color = Color3.fromRGB(59, 130, 246) },
        { Key = 2, Label = "World 2 (S22-42)", Color = Color3.fromRGB(168, 85, 247) },
        { Key = 3, Label = "World 3 (S43-63)", Color = Color3.fromRGB(244, 63, 94) },
    },
    pickedViewWorld,
    function(w)
        pickedViewWorld = w
        if Fn.syncStagePickerUi then Fn.syncStagePickerUi() end
    end,
    3
)

do
    local slotItems = {}
    for idx = 1, 21 do
        table.insert(slotItems, {
            Key = idx,
            Label = "S" .. idx,
            TextSize = 10,
            OnClick = function()
                local actualStage = (pickedViewWorld - 1) * 21 + idx
                local st = Fn.getStats()
                if actualStage > math.max(1, st.BestStage) then
                    Fn.notify("Stage Locked", "You must clear Stage " .. tostring(actualStage) .. " first to warp with Gold (Best: S" .. tostring(st.BestStage) .. ")", 3)
                end
                State.TargetStage = actualStage
                if Fn.syncStagePickerUi then Fn.syncStagePickerUi() end
                if Fn.syncStatusUi then Fn.syncStatusUi() end
            end,
        })
    end
    stagePickerGrid = addChipGrid(secStageWarp, "Select Stage (Gold Warp Cost)", "Loading stages...", slotItems, 3, 24)
end

secStageWarp:Button({
    Title = "Manual Warp to Selected Stage",
    Desc = "Spend Gold to warp immediately (or use fallback stage if enabled)",
    Callback = function()
        local st = Fn.getStats()
        if st.StageActive > 0 then
            Fn.notify("Stage Active", "Already in Stage " .. st.StageActive .. ". Please finish or exit first.", 3)
            return
        end
        local s, cost, reason = Fn.pickWarpTarget()
        if not s then
            Fn.notify("Insufficient Gold", reason or "Not enough Gold to warp", 3)
            return
        end
        if S.Mods and S.Mods.Events and S.Mods.Events.stage and S.Mods.Events.stage.teleport then
            local tw = Fn.getStageWorld(s)
            if State.AutoTravelWorld and tw ~= st.CurWorld and S.Mods.Events.world and S.Mods.Events.world.travel then
                S.Mods.Events.world.travel:fire(tw)
                task.wait(1.2)
            end
            S.Mods.Events.stage.teleport:fire(s)
            Fn.notify("Stage Warp", string.format("Warping to Stage %d (%s Gold)", s, Fn.formatCompact(cost)), 3)
        end
    end,
})

-- Right Column: Stage & Mob Farm Controls
local autoStageToggle = secStageCtrl:Toggle({
    Title = "Auto Stage Farm (Warp & Clear)",
    Desc = "Automatically warps into stages, defeats enemies & bosses, and repeats",
    Value = State.AutoStageFarm,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoStageFarm(false) else Fn.stopAutoStageFarm(false) end
    end,
})

local autoMobToggle = secStageCtrl:Toggle({
    Title = "Auto Mob Farm (Combat Only)",
    Desc = "Farms enemies in LiveEnemies without warping stages",
    Value = State.AutoMobFarm,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoMobFarm(false) else Fn.stopAutoMobFarm(false) end
    end,
})

local fallbackToggle = secStageCtrl:Toggle({
    Title = "Fallback to Max Affordable Stage",
    Desc = "If Gold is insufficient for target stage, warps to the highest affordable stage (or free Stage 1)",
    Value = State.FallbackAffordable,
    Callback = function(v) if not S.isSyncingUi then State.FallbackAffordable = (v == true) end end,
})

local crossWorldToggle = secStageCtrl:Toggle({
    Title = "Auto Travel World",
    Desc = "Automatically travels across World 1/2/3 when the target stage is in another world",
    Value = State.AutoTravelWorld,
    Callback = function(v) if not S.isSyncingUi then State.AutoTravelWorld = (v == true) end end,
})

local doorCampToggle = secStageCtrl:Toggle({
    Title = "Door Camp Farm (Behind Next Door)",
    Desc = "Positions behind door N+1 during Stage N so enemies walk straight to you",
    Value = State.DoorCampFarm,
    Callback = function(v) if not S.isSyncingUi then State.DoorCampFarm = (v == true) end end,
})

local autoNextToggle = secStageCtrl:Toggle({
    Title = "Auto Next Stage",
    Desc = "Collects drops after clearing Stage N and enters Stage N+1 automatically",
    Value = State.AutoAdvanceNextStage,
    Callback = function(v) if not S.isSyncingUi then State.AutoAdvanceNextStage = (v == true) end end,
})

local doorOffsetSlider = secStageCtrl:Slider({
    Title = "Door Camp Offset (Studs)",
    Step = 0.5,
    Value = { Min = 2.0, Max = 12.0, Default = State.DoorBehindOffset },
    Callback = function(v) if not S.isSyncingUi then State.DoorBehindOffset = tonumber(v) or 4.5 end end,
})

local noclipToggle = secCombatOpts:Toggle({
    Title = "Noclip",
    Value = State.NoClip,
    Callback = function(v) if not S.isSyncingUi then State.NoClip = (v == true) end end,
})

local fastAtkToggle = secCombatOpts:Toggle({
    Title = "Fast Attack (Max DPS)",
    Desc = "Maximizes punch and ability cadence to the fastest server-accepted rate",
    Value = State.FastAttack,
    Callback = function(v) if not S.isSyncingUi then State.FastAttack = (v == true) end end,
})

local instaTokenToggle = secCombatOpts:Toggle({
    Title = "Auto Use InstaKill Token (Owned Only)",
    Desc = "Only triggers when InstaKill Token balance > 0 (never opens purchase prompt)",
    Value = State.AutoUseInstaKillToken,
    Callback = function(v) if not S.isSyncingUi then State.AutoUseInstaKillToken = (v == true) end end,
})

local specToggle = secCombatOpts:Toggle({
    Title = "Auto Special (Cast on Cooldown)",
    Value = State.UseSpecial,
    Callback = function(v) if not S.isSyncingUi then State.UseSpecial = (v == true) end end,
})

local ultToggle = secCombatOpts:Toggle({
    Title = "Auto Ultimate (Cast on Cooldown)",
    Value = State.UseUltimate,
    Callback = function(v) if not S.isSyncingUi then State.UseUltimate = (v == true) end end,
})

local nonOwnedToggle = secCombatOpts:Toggle({
    Title = "Hunt Non-Owned Mobs",
    Value = State.HuntNonOwnedMobs,
    Callback = function(v) if not S.isSyncingUi then State.HuntNonOwnedMobs = (v == true) end end,
})

local moveSpeedSlider = secCombatOpts:Slider({
    Title = "Move Speed (Studs/s)",
    Step = 2,
    Value = { Min = 25, Max = 110, Default = State.MoveSpeed },
    Callback = function(v) if not S.isSyncingUi then State.MoveSpeed = tonumber(v) or 68 end end,
})

local rangeSlider = secCombatOpts:Slider({
    Title = "Attack Range (Studs)",
    Step = 0.2,
    Value = { Min = 2.0, Max = 8.0, Default = State.AttackRange },
    Callback = function(v) if not S.isSyncingUi then State.AttackRange = tonumber(v) or 4.2 end end,
})

-- ==========================================
-- TAB 2: TRAIN · REBIRTH · RARE COLLECTOR
-- ==========================================
local secTrainCtrl   = trainCols.Left("Auto Train (Power)", "dumbbell")
local secRebirthCtrl = trainCols.Left("Auto Rebirth", "refresh-cw")
local secTitleCtrl   = trainCols.Left("Auto Best Title", "award")
local secRareCtrl    = trainCols.Right("Auto Collect Rare Fragments", "gem")
local secForgeCtrl   = trainCols.Right("Auto Instant Forge (10x Same Rarity)", "flame")
local secDropLog     = trainCols.Right("Recent Drops Log", "list")

local autoTrainToggle = secTrainCtrl:Toggle({
    Title = "Auto Train",
    Desc = "Moves to the Training Yard and attacks the training bag automatically (pauses stage farm)",
    Value = State.AutoTrain,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoTrain(false) else Fn.stopAutoTrain(false) end
    end,
})

local trainModeSeg = addSegmentedSelector(
    secTrainCtrl,
    "Train Mode",
    "Best Unlocked automatically selects the highest unlocked multiplier bag in your current World.",
    {
        { Key = "BestUnlocked", Label = "Best Unlocked", Color = Color3.fromRGB(16, 185, 129) },
        { Key = "SpecificTier", Label = "Specific Tier (1-10)", Color = Color3.fromRGB(59, 130, 246) },
    },
    State.TrainMode,
    function(k) State.TrainMode = k end,
    2
)

local trainTierSeg
do
    local tOpts = {}
    for t = 1, 10 do
        table.insert(tOpts, { Key = t, Label = "T" .. t })
    end
    trainTierSeg = addSegmentedSelector(secTrainCtrl, "Select Training Tier (1-10 in Current World)", nil, tOpts, State.TargetTrainTier, function(k) State.TargetTrainTier = k end, 5)
end

local trainAbilToggle = secTrainCtrl:Toggle({
    Title = "Use Special / Ultimate on Training Bag",
    Value = State.TrainUseAbilities,
    Callback = function(v) if not S.isSyncingUi then State.TrainUseAbilities = (v == true) end end,
})

local rebirthInfoPara = secRebirthCtrl:Paragraph({
    Title = "Rebirth Progress",
    Desc = "Loading Rebirth data...",
})

local autoRebirthToggle = secRebirthCtrl:Toggle({
    Title = "Auto Rebirth (Free)",
    Desc = "Rebirths automatically as soon as required Level is reached (no Gamepass needed)",
    Value = State.AutoRebirth,
    Callback = function(v)
        if not S.isSyncingUi then State.AutoRebirth = (v == true) end
    end,
})

secRebirthCtrl:Button({
    Title = "Manual Rebirth Now",
    Callback = function()
        local st = Fn.getStats()
        if st.Level < st.RequiredRebirthLevel then
            Fn.notify("Level Too Low", string.format("Requires Lv.%d (Current: Lv.%d)", st.RequiredRebirthLevel, st.Level), 3)
            return
        end
        if S.Mods and S.Mods.Events and S.Mods.Events.rebirth and S.Mods.Events.rebirth.rebirth then
            S.Mods.Events.rebirth.rebirth:fire()
            Fn.notify("Rebirth", "Rebirth request sent!", 3)
        end
    end,
})

local titleInfoPara = secTitleCtrl:Paragraph({
    Title = "Current Title: Loading...",
    Desc = "Scanning unlocked titles...",
})

local autoTitleToggle = secTitleCtrl:Toggle({
    Title = "Auto Equip Best Title (Train = Power / Fight = Damage)",
    Desc = "Automatically equips your best unlocked title for your current activity",
    Value = State.AutoEquipBestTitle,
    Callback = function(v)
        if not S.isSyncingUi then
            State.AutoEquipBestTitle = (v == true)
            if State.AutoEquipBestTitle then
                if State.AutoTrain then
                    Fn.equipBestTitleFor("Power", true)
                elseif State.AutoStageFarm or State.AutoMobFarm then
                    Fn.equipBestTitleFor(State.CombatTitlePref == "Gold" and "Gold" or "Damage", true)
                end
            end
        end
    end,
})

local combatTitleSeg = addSegmentedSelector(
    secTitleCtrl,
    "Combat / Stage Title Preference",
    "Auto Train always equips your highest +Power title. Choose your preferred combat title below.",
    {
        { Key = "Damage", Label = "Max Damage", Color = Color3.fromRGB(244, 63, 94) },
        { Key = "Gold", Label = "Max Gold", Color = Color3.fromRGB(245, 158, 11) },
        { Key = "SmartDmgGold", Label = "Smart (Dmg->Gold)", Color = Color3.fromRGB(168, 85, 247) },
    },
    State.CombatTitlePref,
    function(k)
        State.CombatTitlePref = k
        if State.AutoEquipBestTitle and (State.AutoStageFarm or State.AutoMobFarm) then
            Fn.equipBestTitleFor(k == "Gold" and "Gold" or "Damage", true)
        end
    end,
    3
)

-- Right Column: Rare Collect + Drops Log
local autoCollectToggle = secRareCtrl:Toggle({
    Title = "Auto Collect Rare Fragments",
    Desc = "Instantly collects dropped fragments meeting Min Quality (no AutoPickup Gamepass needed)",
    Value = State.AutoCollectRare,
    Callback = function(v) if not S.isSyncingUi then State.AutoCollectRare = (v == true) end end,
})

local RARE_QUAL_OPTS = {
    { Key = 1, Label = "All (1+)",   Color = Cfg.QualityColors[1], Desc = "<b>All:</b> Collects every dropped fragment from Common and above." },
    { Key = 2, Label = "Uncom (2+)", Color = Cfg.QualityColors[2], Desc = "<b>Uncommon+:</b> Collects Uncommon, Rare, Epic, Legendary, and Mythic." },
    { Key = 3, Label = "Rare (3+)",  Color = Cfg.QualityColors[3], Desc = "<b>Rare+:</b> Collects Rare, Epic, Legendary, and Mythic (skips Common/Uncommon)." },
    { Key = 4, Label = "Epic (4+)",  Color = Cfg.QualityColors[4], Desc = "<b>Epic+:</b> Collects Epic, Legendary, and Mythic only." },
    { Key = 5, Label = "Leg (5+)",   Color = Cfg.QualityColors[5], Desc = "<b>Legendary+:</b> Collects Legendary and Mythic only." },
    { Key = 6, Label = "Mythic (6)", Color = Cfg.QualityColors[6], Desc = "<b>Mythic Only:</b> Collects only the rarest Mythic fragments." },
}

local function getQualDesc(rank)
    for _, o in ipairs(RARE_QUAL_OPTS) do
        if o.Key == rank then return o.Desc end
    end
    return RARE_QUAL_OPTS[3].Desc
end

local minQualSeg = addSegmentedSelector(
    secRareCtrl,
    "Minimum Collect Quality",
    getQualDesc(State.MinCollectRank),
    RARE_QUAL_OPTS,
    State.MinCollectRank,
    function(k)
        State.MinCollectRank = k
        if Fn.syncStatusUi then Fn.syncStatusUi() end
    end,
    3
)

local autoSellToggle = secRareCtrl:Toggle({
    Title = "Auto Sell Below Min Quality (Lobby)",
    Desc = "Automatically sells fragments below Min Quality in Lobby to free space",
    Value = State.AutoSellBelowRank,
    Callback = function(v) if not S.isSyncingUi then State.AutoSellBelowRank = (v == true) end end,
})

local autoIndexToggle = secRareCtrl:Toggle({
    Title = "Auto Claim Index Rewards",
    Value = State.AutoClaimIndex,
    Callback = function(v) if not S.isSyncingUi then State.AutoClaimIndex = (v == true) end end,
})

addChipGrid(secRareCtrl, "Quick Actions (Inventory & Free)", nil, {
    { Key = "sell",  Label = "Sell Below Min Quality", OnClick = function() Fn.sellLowRankFragments(false) end },
    { Key = "idx",   Label = "Claim Index Rewards",    OnClick = function() Fn.claimIndexRewards() end },
    { Key = "chest", Label = "Claim Free Chest",       OnClick = function() Fn.claimFreeChest() end },
}, 2, 26)

-- Instant Forge Section (Strictly 10 pieces of the SAME rarity, max 4 distinct stacks, zero cutscene)
local forgeInfoPara = secForgeCtrl:Paragraph({
    Title = "Instant Forge: 0 Forges",
    Desc = "Reading inventory fragments...",
})

local autoForgeToggle = secForgeCtrl:Toggle({
    Title = "Auto Instant Forge (10x Same Rarity)",
    Desc = "Forges instantly without cutscenes when 10 same-rarity fragments are ready (never mixes rarities)",
    Value = State.AutoForge,
    Callback = function(v)
        if not S.isSyncingUi then State.AutoForge = (v == true) end
    end,
})

local forgeQualGrid = nil
do
    local qualChipSpecs = {
        { Key = "Common",    Label = "Common", Color = Cfg.QualityColors[1] },
        { Key = "Uncommon",  Label = "Uncom",  Color = Cfg.QualityColors[2] },
        { Key = "Rare",      Label = "Rare",   Color = Cfg.QualityColors[3] },
        { Key = "Epic",      Label = "Epic",   Color = Cfg.QualityColors[4] },
        { Key = "Legendary", Label = "Leg",    Color = Cfg.QualityColors[5] },
        { Key = "Mythic",    Label = "Mythic", Color = Cfg.QualityColors[6] },
    }
    local card = createCardFrame(secForgeCtrl, "ForgeQualChips")
    if card then
        local hdr = Instance.new("TextLabel")
        hdr.Size = UDim2.new(1, 0, 0, 14)
        hdr.BackgroundTransparency = 1
        hdr.Font = Enum.Font.GothamSemibold
        hdr.Text = "Allowed Auto Forge Rarities (Strictly 10x Same Rarity)"
        hdr.TextColor3 = Color3.fromRGB(241, 245, 249)
        hdr.TextSize = 11
        hdr.TextXAlignment = Enum.TextXAlignment.Left
        hdr.LayoutOrder = 1
        hdr.Parent = card

        local btnRow = Instance.new("Frame")
        btnRow.Size = UDim2.new(1, 0, 0, 0)
        btnRow.AutomaticSize = Enum.AutomaticSize.Y
        btnRow.BackgroundTransparency = 1
        btnRow.LayoutOrder = 2
        btnRow.Parent = card

        local grid = Instance.new("UIGridLayout")
        grid.CellSize = UDim2.new(1 / 3, -4, 0, 25)
        grid.CellPadding = UDim2.new(0, 4, 0, 4)
        grid.SortOrder = Enum.SortOrder.LayoutOrder
        grid.Parent = btnRow

        local chipBtns = {}
        local function refreshForgeChips()
            State.ForgeQualities = State.ForgeQualities or {}
            for _, spec in ipairs(qualChipSpecs) do
                local b = chipBtns[spec.Key]
                if b then
                    local on = State.ForgeQualities[spec.Key] == true
                    b.BackgroundColor3 = on and spec.Color or Color3.fromRGB(36, 43, 59)
                    b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(190, 204, 224)
                    b.Text = (on and "✓ " or "") .. spec.Label
                end
            end
        end

        for i, spec in ipairs(qualChipSpecs) do
            local btn = Instance.new("TextButton")
            btn.BackgroundColor3 = Color3.fromRGB(36, 43, 59)
            btn.BorderSizePixel = 0
            btn.AutoButtonColor = false
            btn.Font = Enum.Font.GothamSemibold
            btn.Text = spec.Label
            btn.TextSize = 11
            btn.TextColor3 = Color3.fromRGB(214, 224, 238)
            btn.LayoutOrder = i
            btn.Parent = btnRow
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
            chipBtns[spec.Key] = btn
            btn.MouseButton1Click:Connect(function()
                State.ForgeQualities = State.ForgeQualities or {}
                State.ForgeQualities[spec.Key] = not (State.ForgeQualities[spec.Key] == true)
                refreshForgeChips()
                if Fn.syncStatusUi then Fn.syncStatusUi() end
            end)
        end
        refreshForgeChips()
        forgeQualGrid = { Refresh = refreshForgeChips }
    end
end

secForgeCtrl:Button({
    Title = "🔥 Instant Forge Once (10x Same Rarity)",
    Callback = function()
        Fn.runInstantForgeOnce(false)
    end,
})

local dropLogPara = secDropLog:Paragraph({
    Title = "Collected: 0",
    Desc = "No drops yet this session",
})

-- ==========================================
-- TAB 3: CONFIG & WEBHOOK
-- ==========================================
local secWebhook = configTab:Section({ Title = "Discord Webhook Notifications", Icon = "bell", Box = true, Opened = true })
local secSystem  = configTab:Section({ Title = "System", Icon = "cpu", Box = true, Opened = true })

local webhookInput = secWebhook:Input({
    Title = "Discord Webhook URL",
    Placeholder = "https://discord.com/api/webhooks/...",
    Value = State.WebhookUrl,
    Callback = function(v) if not S.isSyncingUi then State.WebhookUrl = tostring(v or "") end end,
})

local whMythicToggle = secWebhook:Toggle({
    Title = "Notify on Legendary / Mythic Fragment",
    Value = State.WebhookOnMythicLeg,
    Callback = function(v) if not S.isSyncingUi then State.WebhookOnMythicLeg = (v == true) end end,
})

local whRebToggle = secWebhook:Toggle({
    Title = "Notify on Auto Rebirth",
    Value = State.WebhookOnRebirth,
    Callback = function(v) if not S.isSyncingUi then State.WebhookOnRebirth = (v == true) end end,
})

secWebhook:Button({
    Title = "Send Test Webhook",
    Callback = function()
        local ok = Fn.sendWebhook("🔔 KoYoX Test", "Discord Webhook connection test from +1 Bizarre Stand Forge succeeded!", 0x8B5CF6)
        Fn.notify("Webhook", ok and "Test message sent!" or "Please enter a valid Webhook URL first", 3)
    end,
})

local antiAfkToggle = secSystem:Toggle({
    Title = "Anti-AFK (Prevent 20m Idle Kick)",
    Value = State.AntiAfk,
    Callback = function(v) if not S.isSyncingUi then State.AntiAfk = (v == true) end end,
})

local hotReloadToggle = secSystem:Toggle({
    Title = "Auto Hot-Reload (Auto-Update Script)",
    Value = State.AutoHotReload,
    Callback = function(v) if not S.isSyncingUi then State.AutoHotReload = (v == true) end end,
})

secSystem:Button({
    Title = "Reload Script Now",
    Callback = function()
        local path = (S.BASE or "BizarreStandForge/") .. "loader.lua"
        if loadfile and isfile and isfile(path) then
            env.__BSF_HOT_STATE = {
                AutoStageFarm = State.AutoStageFarm,
                AutoMobFarm = State.AutoMobFarm,
                StageMode = State.StageMode,
                TargetStage = State.TargetStage,
                FallbackAffordable = State.FallbackAffordable,
                AutoTravelWorld = State.AutoTravelWorld,
                NoClip = State.NoClip,
                AttackRange = State.AttackRange,
                MoveSpeed = State.MoveSpeed,
                UseSpecial = State.UseSpecial,
                UseUltimate = State.UseUltimate,
                HuntNonOwnedMobs = State.HuntNonOwnedMobs,
                AutoTrain = State.AutoTrain,
                TrainMode = State.TrainMode,
                TargetTrainTier = State.TargetTrainTier,
                TrainUseAbilities = State.TrainUseAbilities,
                AutoRebirth = State.AutoRebirth,
                AutoCollectRare = State.AutoCollectRare,
                MinCollectRank = State.MinCollectRank,
                CollectWhenFullSwap = State.CollectWhenFullSwap,
                AutoSellBelowRank = State.AutoSellBelowRank,
                AutoClaimIndex = State.AutoClaimIndex,
                WebhookUrl = State.WebhookUrl,
                WebhookOnMythicLeg = State.WebhookOnMythicLeg,
                WebhookOnRebirth = State.WebhookOnRebirth,
                AntiAfk = State.AntiAfk,
                AutoHotReload = State.AutoHotReload,
                SessionKills = State.SessionKills,
                SessionRebirths = State.SessionRebirths,
                SessionCollected = State.SessionCollected,
                DropLog = State.DropLog,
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
-- UI SYNC & LIVE REFRESH
-- ==========================================
function Fn.syncStagePickerUi()
    if not stagePickerGrid then return end
    local st = Fn.getStats()
    for idx = 1, 21 do
        local sNum = (pickedViewWorld - 1) * 21 + idx
        local cost = Fn.getTeleportCost(sNum)
        local beaten = sNum <= st.BestStage
        local isSel = (sNum == State.TargetStage)
        local isBoss = (sNum % 3 == 0)
        local crown = isBoss and "👑" or ""
        local lbl = beaten
            and string.format("S%d%s · %s", sNum, crown, Fn.formatCompact(cost))
            or string.format("S%d%s 🔒", sNum, crown)

        local activeCol = isSel and Color3.fromRGB(139, 92, 246)
            or (beaten and (st.Gold >= cost and Color3.fromRGB(22, 101, 52) or Color3.fromRGB(127, 29, 29)))
            or Color3.fromRGB(51, 65, 85)
        stagePickerGrid.SetChip(idx, isSel or beaten, lbl, activeCol)
    end

    local tgt = State.TargetStage or 1
    local tgtCost = Fn.getTeleportCost(tgt)
    local tgtBeaten = tgt <= st.BestStage
    local nextS, nextCost, nextReason = Fn.pickWarpTarget()
    stagePickerGrid.SetDesc(string.format(
        "<b>Selected:</b> Stage %d (%s) · Warp Cost: %s Gold [%s]\n<b>Next Warp Plan:</b> %s",
        tgt, Fn.getStageName(tgt), Fn.formatCompact(tgtCost),
        tgtBeaten and (st.Gold >= tgtCost and "Affordable ✓" or "Low Gold") or "Locked",
        tostring(nextReason or (nextS and ("S" .. nextS .. " (" .. Fn.formatCompact(nextCost) .. ")")) or "-")
    ))
end

function Fn.syncAllToggles()
    setToggleSafe(autoStageToggle, State.AutoStageFarm)
    setToggleSafe(autoMobToggle, State.AutoMobFarm)
    setToggleSafe(fallbackToggle, State.FallbackAffordable)
    setToggleSafe(crossWorldToggle, State.AutoTravelWorld)
    setToggleSafe(doorCampToggle, State.DoorCampFarm)
    setToggleSafe(autoNextToggle, State.AutoAdvanceNextStage)
    setToggleSafe(noclipToggle, State.NoClip)
    setToggleSafe(fastAtkToggle, State.FastAttack)
    setToggleSafe(instaTokenToggle, State.AutoUseInstaKillToken)
    setToggleSafe(specToggle, State.UseSpecial)
    setToggleSafe(ultToggle, State.UseUltimate)
    setToggleSafe(nonOwnedToggle, State.HuntNonOwnedMobs)
    setToggleSafe(autoTrainToggle, State.AutoTrain)
    setToggleSafe(trainAbilToggle, State.TrainUseAbilities)
    setToggleSafe(autoRebirthToggle, State.AutoRebirth)
    setToggleSafe(autoTitleToggle, State.AutoEquipBestTitle)
    setToggleSafe(autoCollectToggle, State.AutoCollectRare)
    setToggleSafe(autoSellToggle, State.AutoSellBelowRank)
    setToggleSafe(autoIndexToggle, State.AutoClaimIndex)
    setToggleSafe(autoForgeToggle, State.AutoForge)
    setToggleSafe(whMythicToggle, State.WebhookOnMythicLeg)
    setToggleSafe(whRebToggle, State.WebhookOnRebirth)
    setToggleSafe(antiAfkToggle, State.AntiAfk)
    setToggleSafe(hotReloadToggle, State.AutoHotReload)
end

function Fn.syncStatusUi()
    if not State.Alive then return end
    local st = Fn.getStats()

    liveStatsPara:SetTitle(string.format("Gold: %s  |  Power: %s  |  Lv.%d  |  Best: S%d",
        Fn.formatCompact(st.Gold), Fn.formatCompact(st.Power), st.Level, st.BestStage))
    liveStatsPara:SetDesc(string.format(
        "Status: %s\nWorld %d  |  Active Stage: %s  |  Stand: %s  |  Title: %s  |  Kills: %d",
        tostring(State.TaskText or "Ready"),
        st.CurWorld,
        (st.StageActive > 0) and ("Stage " .. st.StageActive .. " (" .. st.StageWave .. "/" .. st.StageWaves .. ")") or "Lobby",
        st.EquippedStand,
        st.EquippedTitle,
        State.SessionKills or 0
    ))

    local bestPwr = Fn.getBestTitleForStat and Fn.getBestTitleForStat("Power")
    local bestDmg = Fn.getBestTitleForStat and Fn.getBestTitleForStat("Damage")
    local bestGld = Fn.getBestTitleForStat and Fn.getBestTitleForStat("Gold")
    local function fmtT(tObj, key)
        if not tObj then return "None" end
        local pct = math.floor(((tObj.bonus and tObj.bonus[key]) or 0) * 100 + 0.5)
        return string.format("%s (+%d%% %s)", tostring(tObj.name), pct, key)
    end
    titleInfoPara:SetTitle("Equipped Title: " .. tostring(st.EquippedTitle))
    titleInfoPara:SetDesc(string.format(
        "Training: %s\nCombat: %s\nGold Farm: %s",
        fmtT(bestPwr, "Power"),
        fmtT(bestDmg, "Damage"),
        fmtT(bestGld, "Gold")
    ))

    rebirthInfoPara:SetTitle(string.format("Rebirths: %d  |  Level: %d / %d",
        st.Rebirths, st.Level, st.RequiredRebirthLevel))
    rebirthInfoPara:SetDesc(string.format(
        "%s  |  Session Rebirths: %d",
        (st.Level >= st.RequiredRebirthLevel) and "✅ Ready to Rebirth!" or string.format("⏳ Need %d more Levels", st.RequiredRebirthLevel - st.Level),
        State.SessionRebirths or 0
    ))

    dropLogPara:SetTitle(string.format("Collected: %d  |  Min: %s+ (and higher)",
        State.SessionCollected or 0, Cfg.QualityNames[State.MinCollectRank] or "Rare"))
    if #State.DropLog == 0 then
        dropLogPara:SetDesc("No drops yet this session")
    else
        local lines = {}
        for i = 1, math.min(8, #State.DropLog) do
            local d = State.DropLog[i]
            table.insert(lines, string.format("[%s] %s [%s] %s",
                d.timeStr, d.name, d.quality, d.picked and "✓ Collected" or "Skipped"))
        end
        dropLogPara:SetDesc(table.concat(lines, "\n"))
    end

    if Fn.getForgeReadiness and forgeInfoPara then
        local rdy = Fn.getForgeReadiness()
        local lastF = State.ForgeLog and State.ForgeLog[1]
        local lastStr = lastF and string.format("%s [%s]", tostring(lastF.standId), tostring(lastF.grade)) or "-"
        forgeInfoPara:SetTitle(string.format("Instant Forge: %d  |  Last: %s", State.SessionForges or 0, lastStr))
        local parts = {}
        for _, pair in ipairs({
            { "Mythic", "M" }, { "Legendary", "Leg" }, { "Epic", "E" },
            { "Rare", "R" }, { "Uncommon", "U" }, { "Common", "C" },
        }) do
            local qKey, short = pair[1], pair[2]
            local inf = rdy[qKey]
            local c4 = (inf and inf.top4) or 0
            local mark = (c4 >= 10) and "✓" or ""
            table.insert(parts, string.format("%s:%d/10%s", short, c4, mark))
        end
        local logStr = ""
        if State.ForgeLog and #State.ForgeLog > 0 then
            local fl = {}
            for i = 1, math.min(3, #State.ForgeLog) do
                local f = State.ForgeLog[i]
                table.insert(fl, string.format("[%s] %s (%s)", f.timeStr, f.standId, f.grade))
            end
            logStr = "\nRecent: " .. table.concat(fl, " · ")
        end
        forgeInfoPara:SetDesc("Ready (Top 4 types/rarity): " .. table.concat(parts, " | ") .. logStr)
    end

    Fn.syncStagePickerUi()

    pcall(function()
        if StatusTag and StatusTag.SetTitle then
            local badge = State.AutoStageFarm and ("Stage Farm · " .. Fn.formatCompact(st.Gold) .. "G")
                or State.AutoTrain and ("Auto Train · " .. Fn.formatCompact(st.Power))
                or State.AutoMobFarm and ("Auto Mob · " .. Fn.formatCompact(st.Power))
                or ("Ready · S" .. tostring(st.BestStage) .. " · " .. Fn.formatCompact(st.Gold) .. "G")
            StatusTag:SetTitle(badge)
        end
    end)
end

function Fn.syncAllUi()
    stageModeSeg.Set(State.StageMode)
    worldFilterSeg.Set(pickedViewWorld)
    trainModeSeg.Set(State.TrainMode)
    trainTierSeg.Set(State.TargetTrainTier)
    combatTitleSeg.Set(State.CombatTitlePref)
    minQualSeg.Set(State.MinCollectRank)
    if forgeQualGrid and forgeQualGrid.Refresh then forgeQualGrid.Refresh() end
    withUiSync(function()
        if webhookInput and webhookInput.Set then pcall(function() webhookInput:Set(State.WebhookUrl) end) end
        if moveSpeedSlider and moveSpeedSlider.Set then pcall(function() moveSpeedSlider:Set(State.MoveSpeed) end) end
        if rangeSlider and rangeSlider.Set then pcall(function() rangeSlider:Set(State.AttackRange) end) end
        if doorOffsetSlider and doorOffsetSlider.Set then pcall(function() doorOffsetSlider:Set(State.DoorBehindOffset) end) end
    end)
    Fn.syncAllToggles()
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

pcall(function()
    if Window.SelectTab then
        Window:SelectTab(1)
    elseif stageTab and stageTab.Select then
        stageTab:Select()
    end
end)
task.delay(0.15, function()
    if not State.Alive or isShuttingDown then return end
    pcall(function()
        if Window.SelectTab then
            Window:SelectTab(1)
        elseif stageTab and stageTab.Select then
            stageTab:Select()
        end
    end)
end)
