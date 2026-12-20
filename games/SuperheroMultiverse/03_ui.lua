-- Superhero Multiverse UI Layer (by KoYoX)
local S = ...

local RunService       = S.RunService
local TweenService     = S.TweenService
local UserInputService = S.UserInputService
local StatsSvc         = S.Stats
local guiParent        = S.guiParent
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
    if not ok then warn("[SuperheroMultiverse KoYoX UI]", err) end
end

local function setToggleSafe(wt, v)
    if wt and wt.Set then
        withUiSync(function()
            pcall(function() wt:Set(v == true, true, true) end)
        end)
    end
end

local Window = WindUI:CreateWindow({
    Title = "Superhero Multiverse by KoYoX",
    Icon = "sparkles",
    Author = "by KoYoX · " .. tostring(Cfg.VERSION),
    Folder = "SuperheroMultiverse_KoYoX",
    Size = UDim2.fromOffset(920, 570),
    MinSize = Vector2.new(660, 410),
    MaxSize = Vector2.new(1280, 780),
    Theme = "Dark",
    Transparent = true,
    Resizable = true,
    SideBarWidth = 158,
    HideSearchBar = false,
    ScrollBarEnabled = true,
    ToggleKey = Enum.KeyCode.RightControl,
    User = { Enabled = true, Anonymous = false },
})

pcall(function()
    if Window.SetToggleKey then Window:SetToggleKey(nil) end
    Window.ToggleKey = nil
end)

UI.WindWindow = Window
UI.ScreenGui = WindUI.ScreenGui

local function compactWindNode(inst)
    if not inst or inst:GetAttribute("SM_Sized") then return end
    local mainWin = Window.UIElements and Window.UIElements.Main
    local cur = inst
    while cur and cur ~= mainWin do
        if cur:GetAttribute("SM_NoCompact") then return end
        cur = cur.Parent
    end
    if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
        local sz = inst.TextSize
        if sz >= 18 then inst.TextSize = 13
        elseif sz >= 16 then inst.TextSize = 12
        elseif sz >= 14 then inst.TextSize = 11
        end
        inst:SetAttribute("SM_Sized", true)
    elseif inst:IsA("UIPadding") then
        if inst.PaddingLeft.Offset > 8 then inst.PaddingLeft = UDim.new(0, 6) end
        if inst.PaddingRight.Offset > 8 then inst.PaddingRight = UDim.new(0, 6) end
        inst:SetAttribute("SM_Sized", true)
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
    Title = "Superhero Multiverse · KoYoX",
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

-- KoYoX Open/Minimize Animations + Top-Center Pill
do
    local logoUri = S.KoYoXLogoUri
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
        local oldHud = root and root:FindFirstChild("SM_KoYoXHud")
        if oldHud then pcall(function() oldHud:Destroy() end) end
    end

    local hudGui = Instance.new("ScreenGui")
    hudGui.Name = "SM_KoYoXHud"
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
        TweenService:Create(pill, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = pillSavedPos }):Play()
        TweenService:Create(pillScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end

    local function hidePillAnimated()
        if not pill.Visible then return end
        TweenService:Create(pillScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.76 }):Play()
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

        TweenService:Create(mainFrame, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = fullSize }):Play()
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        end
        task.delay(0.39, function()
            if animSerial ~= mySerial then return end
            animBusy = false
            if mainFrame and uiVisible then
                mainFrame.ClipsDescendants = false
                mainFrame.Size = fullSize
                if not S._tabInitSelected then
                    S._tabInitSelected = true
                    pcall(function() if Window.SelectTab then Window:SelectTab(1) end end)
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

        if mainFrame.Visible and mainFrame.Size.Y.Offset > 120 then savedSize = mainFrame.Size end
        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 920
        mainFrame.ClipsDescendants = true

        TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.fromOffset(w, 8),
            Position = UDim2.new(0.5, 0, 0.14, 0),
        }):Play()
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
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

    do
        local dragging, dragStart, startPos, moved = false, nil, nil, false
        pillHit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true; moved = false; dragStart = inp.Position; startPos = pill.Position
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
                if not moved and not uiVisible and pill.Visible and not animBusy then revealMainWindow() end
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

-- ==========================================
-- LAYOUT & REUSABLE CUSTOM CARD HELPERS
-- ==========================================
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
        p.PaddingTop = UDim.new(0, 2); p.PaddingBottom = UDim.new(0, 8)
        p.PaddingLeft = UDim.new(0, padL); p.PaddingRight = UDim.new(0, padR)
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
            Title = title, Icon = icon, Box = true, Opened = true,
            TextSize = 13, DescTextSize = 11, HeaderSize = 26, IconSize = 14, Padding = 4,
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
        local secWrapper = setmetatable({ _raw = sec, _scroll = sf }, {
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

local function createCardFrame(sec, name)
    local raw = sec and sec._raw or sec
    local outline = raw and raw.ElementFrame and raw.ElementFrame:FindFirstChild("Outline")
    local content = outline and outline:FindFirstChild("Content")
    if not content then return nil end

    local card = Instance.new("Frame")
    card.Name = name or "CustomCard"
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
    card.BackgroundTransparency = 0.25
    card.BorderSizePixel = 0
    card.LayoutOrder = #content:GetChildren() + 10
    card:SetAttribute("SM_NoCompact", true)
    card.Parent = content
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", card)
    st.Color = Color3.fromRGB(68, 78, 102)
    st.Thickness = 1
    st.Transparency = 0.5

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7)
    pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8)
    pad.Parent = card

    local vLay = Instance.new("UIListLayout")
    vLay.SortOrder = Enum.SortOrder.LayoutOrder
    vLay.Padding = UDim.new(0, 5)
    vLay.Parent = card
    return card
end

local function addSegmentedSelector(sec, title, desc, options, initialKey, onSelect, maxCols)
    local card = createCardFrame(sec, "Seg_" .. tostring(title))
    if not card then return { Set = function() end } end

    local hdr = Instance.new("TextLabel")
    hdr.Size = UDim2.new(1, 0, 0, 14)
    hdr.BackgroundTransparency = 1
    hdr.Font = Enum.Font.GothamSemibold
    hdr.Text = tostring(title or "")
    hdr.TextColor3 = Color3.fromRGB(241, 245, 249)
    hdr.TextSize = 11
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
    grid.CellSize = UDim2.new(1 / math.max(1, cols), -4, 0, 24)
    grid.CellPadding = UDim2.new(0, 4, 0, 4)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = btnRow

    local btns = {}
    local function styleAll(cur)
        for _, opt in ipairs(options) do
            local btn = btns[opt.Key]
            if btn then
                local isOn = (opt.Key == cur)
                local col = isOn and (opt.Color or Color3.fromRGB(139, 92, 246)) or Color3.fromRGB(36, 43, 59)
                TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundColor3 = col }):Play()
                btn.TextColor3 = isOn and Color3.new(1, 1, 1) or Color3.fromRGB(190, 204, 224)
                btn.Font = isOn and Enum.Font.GothamBold or Enum.Font.GothamSemibold
            end
        end
        if descLbl then
            for _, opt in ipairs(options) do
                if opt.Key == cur and opt.Desc then descLbl.Text = opt.Desc; break end
            end
        end
    end

    for idx, opt in ipairs(options) do
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = Color3.fromRGB(36, 43, 59)
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamSemibold
        btn.Text = tostring(opt.Label or opt.Key)
        btn.TextSize = 10
        btn.TextColor3 = Color3.fromRGB(205, 215, 232)
        btn.TextTruncate = Enum.TextTruncate.AtEnd
        btn.LayoutOrder = idx
        btn.Parent = btnRow
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
        btns[opt.Key] = btn
        btn.MouseButton1Click:Connect(function()
            styleAll(opt.Key)
            if not S.isSyncingUi and onSelect then onSelect(opt.Key) end
        end)
    end
    styleAll(initialKey)
    return { Set = function(k) styleAll(k) end }
end

local function addMultiChipGrid(sec, title, specs, stateTableGetter, cols)
    local card = createCardFrame(sec, "Multi_" .. tostring(title))
    if not card then return { Refresh = function() end } end

    local hdr = Instance.new("TextLabel")
    hdr.Size = UDim2.new(1, 0, 0, 14)
    hdr.BackgroundTransparency = 1
    hdr.Font = Enum.Font.GothamSemibold
    hdr.Text = tostring(title or "")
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
    grid.CellSize = UDim2.new(1 / math.max(1, cols or 3), -4, 0, 24)
    grid.CellPadding = UDim2.new(0, 4, 0, 4)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = btnRow

    local btns = {}
    local function refresh()
        local tbl = stateTableGetter()
        for _, sp in ipairs(specs) do
            local b = btns[sp.Key]
            if b then
                local on = tbl[sp.Key] == true
                b.BackgroundColor3 = on and (sp.Color or Color3.fromRGB(139, 92, 246)) or Color3.fromRGB(36, 43, 59)
                b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(190, 204, 224)
                b.Text = (on and "✓ " or "") .. tostring(sp.Label or sp.Key)
            end
        end
    end

    for i, sp in ipairs(specs) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = Color3.fromRGB(36, 43, 59)
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Font = Enum.Font.GothamSemibold
        b.TextSize = 10
        b.TextTruncate = Enum.TextTruncate.AtEnd
        b.LayoutOrder = i
        b.Parent = btnRow
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
        btns[sp.Key] = b
        b.MouseButton1Click:Connect(function()
            local tbl = stateTableGetter()
            tbl[sp.Key] = not (tbl[sp.Key] == true)
            refresh()
        end)
    end
    refresh()
    return { Refresh = refresh }
end

-- ==========================================
-- 4 CLEARLY SEPARATED TABS (PAGES)
-- ==========================================
local farmTab   = Window:Tab({ Title = "Auto Farm",       Icon = "swords" })
local rollTab   = Window:Tab({ Title = "Roll & Powers",   Icon = "dices" })
local statsTab  = Window:Tab({ Title = "Stats & Rewards", Icon = "award" })
local configTab = Window:Tab({ Title = "Config & System", Icon = "settings" })

local farmCols  = makeDualColumns(farmTab)
local rollCols  = makeDualColumns(rollTab)
local statsCols = makeDualColumns(statsTab)

-- ==========================================
-- TAB 1: AUTO FARM BY LEVEL & COMBAT
-- ==========================================
local secFarmStatus = farmCols.Left("Live Stats", "activity")
local secFarmMain   = farmCols.Left("Auto Level Farm", "play")
local secFarmQuest  = farmCols.Left("Quest Selector", "map-pin")
local secCombatCtrl = farmCols.Right("Combat & Skills", "zap")
local secMoveOpts   = farmCols.Right("Positioning & Movement", "sliders")

local liveStatsPara = secFarmStatus:Paragraph({
    Title = "Loading...",
    Desc = "Waiting for character data from DataController",
})

local autoFarmToggle = secFarmMain:Toggle({
    Title = "Auto Level Farm",
    Desc = "Automatically accepts level-appropriate quests and farms mobs",
    Value = State.AutoLevelFarm,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoLevelFarm(false) else Fn.stopAutoLevelFarm(false) end
    end,
})

local autoQuestToggle = secFarmMain:Toggle({
    Title = "Auto Accept Quest",
    Desc = "Automatically accepts the next quest from the NPC upon completion",
    Value = State.AutoAcceptQuest,
    Callback = function(v) if not S.isSyncingUi then State.AutoAcceptQuest = (v == true) end end,
})

local includeBossToggle = secFarmMain:Toggle({
    Title = "Include Boss Quests",
    Desc = "Off: farms faster/safer x5 mob quests · On: includes boss quests",
    Value = State.IncludeBossQuests,
    Callback = function(v) if not S.isSyncingUi then State.IncludeBossQuests = (v == true) end end,
})

local worldEventToggle = secFarmMain:Toggle({
    Title = "Auto World Event Boss",
    Desc = "Automatically switches to fight MischiefGod / TheAccuser / Ultra when spawned",
    Value = State.AutoWorldEvent,
    Callback = function(v) if not S.isSyncingUi then State.AutoWorldEvent = (v == true) end end,
})

local questModeSeg = addSegmentedSelector(
    secFarmQuest,
    "Quest Mode",
    "<b>Auto by Level:</b> Automatically selects the highest quest available for your level",
    {
        { Key = "AutoByLevel",   Label = "Auto by Level",  Color = Color3.fromRGB(16, 185, 129), Desc = "<b>Auto by Level:</b> Automatically scales quests with your level (Lv.15 -> 200)" },
        { Key = "SelectedQuest", Label = "Selected Quest", Color = Color3.fromRGB(139, 92, 246), Desc = "<b>Selected Quest:</b> Farms only the specific quest selected below" },
        { Key = "NearestMob",    Label = "Nearest Mob",    Color = Color3.fromRGB(14, 165, 233), Desc = "<b>Nearest Mob:</b> Skips quests and continuously fights nearby mobs" },
    },
    State.QuestMode,
    function(k) State.QuestMode = k end,
    3
)

local questDropdownValues = {}
local labelToQuestKey = {}
for _, q in ipairs(Cfg.EliminateQuests) do
    table.insert(questDropdownValues, q.Label)
    labelToQuestKey[q.Label] = q.Key
end

local questDropdown = secFarmQuest:Dropdown({
    Title = "Select Quest (Selected Quest Mode)",
    Values = questDropdownValues,
    Value = Fn.getQuestByKey(State.SelectedQuestKey).Label,
    Callback = function(v)
        if not S.isSyncingUi and labelToQuestKey[v] then
            State.SelectedQuestKey = labelToQuestKey[v]
        end
    end,
})

local m1Toggle = secCombatCtrl:Toggle({
    Title = "Auto M1 (Light Attack)",
    Value = State.UseM1,
    Callback = function(v) if not S.isSyncingUi then State.UseM1 = (v == true) end end,
})

local classSkillToggle = secCombatCtrl:Toggle({
    Title = "Auto Class Skill (Z / Ability 1)",
    Value = State.UseClassSkill,
    Callback = function(v) if not S.isSyncingUi then State.UseClassSkill = (v == true) end end,
})

local powerSkillToggle = secCombatCtrl:Toggle({
    Title = "Auto Power / Weapon Skills (X-C-V-B-N)",
    Value = State.UsePowerSkills,
    Callback = function(v) if not S.isSyncingUi then State.UsePowerSkills = (v == true) end end,
})

local moveModeSeg = addSegmentedSelector(
    secMoveOpts,
    "Movement Mode",
    "<b>100% Legit Walk (Recommended):</b> Uses ground pathfinding, native sprint & dash with zero rubberbanding",
    {
        { Key = "LegitWalk", Label = "Legit Walk (Anti-Pullback)", Color = Color3.fromRGB(16, 185, 129), Desc = "<b>100% Legit Walk:</b> Ground pathfinding + obstacle avoidance + native sprint & Auto Dash (zero rubberbanding)" },
        { Key = "SlowFly",   Label = "Slow Fly (Flying Class)",    Color = Color3.fromRGB(139, 92, 246), Desc = "<b>Slow Fly:</b> CFrame movement over buildings (best for flying classes)" },
    },
    State.MoveMode,
    function(k) State.MoveMode = k end,
    2
)

local autoDashToggle = secMoveOpts:Toggle({
    Title = "Auto Dash While Moving (Faster, No Pullback)",
    Value = State.AutoDash,
    Callback = function(v) if not S.isSyncingUi then State.AutoDash = (v == true) end end,
})

local farmPosSeg = addSegmentedSelector(
    secMoveOpts,
    "Combat Position (Slow Fly Only)",
    nil,
    {
        { Key = "Behind", Label = "Behind Mob (Recommended)", Color = Color3.fromRGB(14, 165, 233) },
        { Key = "Above",  Label = "Above Mob",                Color = Color3.fromRGB(139, 92, 246) },
    },
    State.FarmPosition,
    function(k) State.FarmPosition = k end,
    2
)

local noclipToggle = secMoveOpts:Toggle({
    Title = "Noclip (Walk Through Obstacles)",
    Value = State.NoClip,
    Callback = function(v) if not S.isSyncingUi then State.NoClip = (v == true) end end,
})

local heightSlider = secMoveOpts:Slider({
    Title = "Height Above Mob (Studs)",
    Step = 0.5,
    Value = { Min = 3.0, Max = 14.0, Default = State.FarmHeight },
    Callback = function(v) if not S.isSyncingUi then State.FarmHeight = tonumber(v) or 6.5 end end,
})

local distSlider = secMoveOpts:Slider({
    Title = "Distance Behind Mob (Studs)",
    Step = 0.5,
    Value = { Min = 2.0, Max = 10.0, Default = State.FarmDist },
    Callback = function(v) if not S.isSyncingUi then State.FarmDist = tonumber(v) or 4.5 end end,
})

local speedSlider = secMoveOpts:Slider({
    Title = "Fly / Move Speed (Studs/s · Recommended 38-55)",
    Step = 2,
    Value = { Min = 20, Max = 100, Default = State.MoveSpeed },
    Callback = function(v) if not S.isSyncingUi then State.MoveSpeed = tonumber(v) or 48 end end,
})

-- ==========================================
-- TAB 2: ROLL CLASS / COLOR & POWER SHOP
-- ==========================================
local secClassRoll = rollCols.Left("Auto Class Spin", "dices")
local secColorRoll = rollCols.Left("Class Color Spin", "palette")
local secPowerShop = rollCols.Right("Power Shop & Auto Buy", "sparkles")
local secSpinLog   = rollCols.Right("Recent Spin Log", "list")

local spinStatsPara = secClassRoll:Paragraph({
    Title = "Current Class: Loading...",
    Desc = "Spins: 0 | Lucky: 0 | Color: 0",
})

local autoClassSpinToggle = secClassRoll:Toggle({
    Title = "Auto Class Spin",
    Desc = "Spins until a target Class or minimum rarity threshold is reached",
    Value = State.AutoClassSpin,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoClassSpin(false) else Fn.stopAutoClassSpin(false) end
    end,
})

local classMinRaritySeg = addSegmentedSelector(
    secClassRoll,
    "Stop at Min Rarity",
    nil,
    {
        { Key = 2, Label = "Rare+",  Color = Cfg.RarityColors.Rare },
        { Key = 3, Label = "Epic+",  Color = Cfg.RarityColors.Epic },
        { Key = 4, Label = "Leg+",   Color = Cfg.RarityColors.Legendary },
        { Key = 5, Label = "Myth+",  Color = Cfg.RarityColors.Mythic },
        { Key = 6, Label = "Secret", Color = Cfg.RarityColors.Secret },
    },
    State.ClassMinRarity,
    function(k) State.ClassMinRarity = k end,
    5
)

local classChipSpecs = {}
for _, c in ipairs(Cfg.ClassList) do
    table.insert(classChipSpecs, { Key = c.Name, Label = c.Name, Color = Cfg.RarityColors[c.Rarity] })
end
local classChipsGrid = addMultiChipGrid(
    secClassRoll,
    "Target Classes (Stops Immediately on Roll)",
    classChipSpecs,
    function() State.TargetClasses = State.TargetClasses or {}; return State.TargetClasses end,
    3
)

local autoColorSpinToggle = secColorRoll:Toggle({
    Title = "Auto Class Color Spin",
    Desc = "Uses Class Color Spins until the target color count is reached",
    Value = State.AutoColorSpin,
    Callback = function(v)
        if S.isSyncingUi then return end
        if v then Fn.startAutoColorSpin(false) else Fn.stopAutoColorSpin(false) end
    end,
})

local colorCountSeg = addSegmentedSelector(
    secColorRoll,
    "Stop Color Spin At",
    nil,
    {
        { Key = 2, Label = "2-Color+", Color = Color3.fromRGB(168, 85, 247) },
        { Key = 3, Label = "3-Color (Max)", Color = Color3.fromRGB(244, 63, 94) },
    },
    State.TargetColorCount,
    function(k) State.TargetColorCount = k end,
    2
)

local powerShopPara = secPowerShop:Paragraph({
    Title = "Current Power: Loading...",
    Desc = "Loading Power Shop stock...",
})

local autoBuyPowerToggle = secPowerShop:Toggle({
    Title = "Auto Buy Selected Powers When In Stock",
    Desc = "Automatically purchases checked Powers when in stock and you have enough Money",
    Value = State.AutoBuyPower,
    Callback = function(v) if not S.isSyncingUi then State.AutoBuyPower = (v == true) end end,
})

local powerChipSpecs = {}
for _, p in ipairs(Cfg.PowerShopList) do
    table.insert(powerChipSpecs, {
        Key = p.Name,
        Label = p.Name .. " (" .. Fn.formatCompact(p.Price) .. ")",
        Color = Cfg.RarityColors[p.Rarity],
    })
end
local powerChipsGrid = addMultiChipGrid(
    secPowerShop,
    "Target Powers for Auto Buy",
    powerChipSpecs,
    function() State.TargetPowers = State.TargetPowers or {}; return State.TargetPowers end,
    2
)

local buyPowerValues = {}
for _, p in ipairs(Cfg.PowerShopList) do table.insert(buyPowerValues, p.Name) end
local chosenManualPower = "Electric"
secPowerShop:Dropdown({
    Title = "Select Power to Buy / Equip",
    Values = buyPowerValues,
    Value = chosenManualPower,
    Callback = function(v) chosenManualPower = v end,
})
secPowerShop:Button({
    Title = "Buy Selected Power Now",
    Callback = function() Fn.buyPowerNow(chosenManualPower, false) end,
})
secPowerShop:Button({
    Title = "Equip Selected Power (If Owned)",
    Callback = function() Fn.equipOwnedPower(chosenManualPower) end,
})

local spinLogPara = secSpinLog:Paragraph({
    Title = "Session Spins: 0",
    Desc = "No spins recorded this session yet",
})

-- ==========================================
-- TAB 3: STATS, REWARDS, CODES & TELEPORT
-- ==========================================
local secStatsCtrl  = statsCols.Left("Auto Stat Points", "trending-up")
local secTeleport   = statsCols.Left("Quest NPC Teleport", "navigation")
local secRewards    = statsCols.Right("Auto Drops & Rewards", "gift")
local secCodes      = statsCols.Right("Redeem Codes", "ticket")

local statsInfoPara = secStatsCtrl:Paragraph({
    Title = "Available Points: 0",
    Desc = "Strength: 0 | Power: 0 | Health: 0 | Stamina: 0",
})

local autoStatsToggle = secStatsCtrl:Toggle({
    Title = "Auto Allocate Stat Points",
    Desc = "Automatically invests all available points into your selected stat on level up",
    Value = State.AutoStats,
    Callback = function(v) if not S.isSyncingUi then State.AutoStats = (v == true) end end,
})

local primaryStatSeg = addSegmentedSelector(
    secStatsCtrl,
    "Primary Stat to Upgrade",
    nil,
    {
        { Key = "Strength", Label = "Strength", Color = Color3.fromRGB(244, 63, 94) },
        { Key = "Power",    Label = "Power",    Color = Color3.fromRGB(168, 85, 247) },
        { Key = "Health",   Label = "Health",   Color = Color3.fromRGB(16, 185, 129) },
        { Key = "Stamina",  Label = "Stamina",  Color = Color3.fromRGB(14, 165, 233) },
    },
    State.PrimaryStat,
    function(k) State.PrimaryStat = k end,
    4
)

local npcNames = {
    "RobberQuest", "ThugQuest", "PrisonQuest", "SkaterQuest",
    "CorruptPoliceQuest", "SorcererQuest", "KrakenQuest", "NinjaQuest",
    "ClownQuest", "LesserDemonQuest", "DemonQuest", "BallerQuest", "ThiefQuest",
}
local selectedTpNpc = "ThugQuest"
secTeleport:Dropdown({
    Title = "Select Quest NPC",
    Values = npcNames,
    Value = selectedTpNpc,
    Callback = function(v) selectedTpNpc = v end,
})
secTeleport:Button({
    Title = "Travel to Selected NPC",
    Callback = function() Fn.teleportToNpc(selectedTpNpc) end,
})

local autoDropsToggle = secRewards:Toggle({
    Title = "Auto Collect Drops",
    Value = State.AutoCollectDrops,
    Callback = function(v) if not S.isSyncingUi then State.AutoCollectDrops = (v == true) end end,
})

local autoGiftsToggle = secRewards:Toggle({
    Title = "Auto Claim Gifts",
    Value = State.AutoClaimGifts,
    Callback = function(v) if not S.isSyncingUi then State.AutoClaimGifts = (v == true) end end,
})

local autoMilestonesToggle = secRewards:Toggle({
    Title = "Auto Claim Milestones",
    Value = State.AutoClaimMilestones,
    Callback = function(v) if not S.isSyncingUi then State.AutoClaimMilestones = (v == true) end end,
})

secRewards:Button({
    Title = "Claim Gifts + Milestones + Collect Drops Now",
    Callback = function()
        Fn.claimAllGifts(false)
        Fn.claimAllMilestones(false)
        local n = Fn.collectAllDropsOnce()
        if n > 0 then Fn.notify("Drops", "Collected " .. n .. " drop(s)", 2.5) end
    end,
})

local codeInputVal = ""
secCodes:Input({
    Title = "Enter Code",
    Placeholder = "Type code here...",
    Value = "",
    Callback = function(v) codeInputVal = tostring(v or "") end,
})
secCodes:Button({
    Title = "Redeem Code",
    Callback = function() Fn.redeemCode(codeInputVal) end,
})

-- ==========================================
-- TAB 4: CONFIG & SYSTEM
-- ==========================================
local secWebhook = configTab:Section({ Title = "Discord Webhook Alerts", Icon = "bell", Box = true, Opened = true })
local secSystem  = configTab:Section({ Title = "Script & Safety", Icon = "cpu", Box = true, Opened = true })

local webhookInput = secWebhook:Input({
    Title = "Discord Webhook URL",
    Placeholder = "https://discord.com/api/webhooks/...",
    Value = State.WebhookUrl,
    Callback = function(v) if not S.isSyncingUi then State.WebhookUrl = tostring(v or "") end end,
})
local whRareToggle = secWebhook:Toggle({
    Title = "Notify on Target Class Roll or Power Purchase",
    Value = State.WebhookOnRareSpin,
    Callback = function(v) if not S.isSyncingUi then State.WebhookOnRareSpin = (v == true) end end,
})
secWebhook:Button({
    Title = "Send Test Webhook",
    Callback = function()
        local ok = Fn.sendWebhook("🔔 Webhook Test (Superhero Multiverse)", "Discord Webhook connected successfully! (by KoYoX)", 0xA855F7)
        Fn.notify("Webhook", ok and "Test message sent!" or "Please enter a valid Webhook URL", 3)
    end,
})

local antiAfkToggle = secSystem:Toggle({
    Title = "Anti-AFK (Prevent Idle Kick)",
    Value = State.AntiAfk,
    Callback = function(v) if not S.isSyncingUi then State.AntiAfk = (v == true) end end,
})
local hotReloadToggle = secSystem:Toggle({
    Title = "Auto Hot-Reload (Auto-Update Script)",
    Value = State.AutoHotReload,
    Callback = function(v) if not S.isSyncingUi then State.AutoHotReload = (v == true) end end,
})
secSystem:Button({
    Title = "Stop All Automation Immediately (Panic Stop)",
    Callback = function()
        Fn.stopAutoLevelFarm(true)
        Fn.stopAutoClassSpin(true)
        Fn.stopAutoColorSpin(true)
        State.AutoBuyPower = false
        State.AutoStats = false
        Fn.syncAllToggles()
        Fn.notify("KoYoX", "All automation stopped!", 3)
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
-- LIVE UI SYNC LOOP
-- ==========================================
function Fn.syncAllToggles()
    setToggleSafe(autoFarmToggle, State.AutoLevelFarm)
    setToggleSafe(autoQuestToggle, State.AutoAcceptQuest)
    setToggleSafe(includeBossToggle, State.IncludeBossQuests)
    setToggleSafe(worldEventToggle, State.AutoWorldEvent)
    setToggleSafe(m1Toggle, State.UseM1)
    setToggleSafe(classSkillToggle, State.UseClassSkill)
    setToggleSafe(powerSkillToggle, State.UsePowerSkills)
    setToggleSafe(autoDashToggle, State.AutoDash)
    setToggleSafe(noclipToggle, State.NoClip)
    setToggleSafe(autoClassSpinToggle, State.AutoClassSpin)
    setToggleSafe(autoColorSpinToggle, State.AutoColorSpin)
    setToggleSafe(autoBuyPowerToggle, State.AutoBuyPower)
    setToggleSafe(autoStatsToggle, State.AutoStats)
    setToggleSafe(autoDropsToggle, State.AutoCollectDrops)
    setToggleSafe(autoGiftsToggle, State.AutoClaimGifts)
    setToggleSafe(autoMilestonesToggle, State.AutoClaimMilestones)
    setToggleSafe(whRareToggle, State.WebhookOnRareSpin)
    setToggleSafe(antiAfkToggle, State.AntiAfk)
    setToggleSafe(hotReloadToggle, State.AutoHotReload)
end

function Fn.syncStatusUi()
    if not State.Alive then return end
    local st = Fn.getStats()
    local bestQ = Fn.pickBestQuestForLevel(st.Level)

    liveStatsPara:SetTitle(string.format("Lv.%d  |  Money: $%s  |  Class: %s  |  Power: %s",
        st.Level, Fn.formatCompact(st.Money), st.CurrentClass, st.CurrentPower))
    liveStatsPara:SetDesc(string.format(
        "Status: %s\nRecommended Quest: %s  |  Kills: %d  |  Drops: %d",
        tostring(State.TaskText or "Ready"),
        bestQ and bestQ.Label or "Nearest Mob (< Lv.15)",
        State.SessionKills or 0,
        State.SessionDrops or 0
    ))

    spinStatsPara:SetTitle(string.format("Class: %s (Slot %d/%d)  |  Color: %d-Color",
        st.CurrentClass, st.ClassSlotIdx, st.ClassSlotCount, st.ColorCount))
    spinStatsPara:SetDesc(string.format(
        "Class Spins: %d  |  Lucky Spins: %d  |  Color Spins: %d",
        st.ClassSpins, st.LuckyClassSpins, st.ClassColorSpins
    ))

    local inStock, restockSec = Fn.getPowerShopStock()
    local mins = math.floor(restockSec / 60)
    local secs = restockSec % 60
    powerShopPara:SetTitle(string.format("Current Power: %s  |  Money: $%s", st.CurrentPower, Fn.formatCompact(st.Money)))
    powerShopPara:SetDesc(string.format(
        "In Stock (%02d:%02d): %s",
        mins, secs, #inStock > 0 and table.concat(inStock, ", ") or "Loading..."
    ))

    local sp = st.StatPoints or {}
    statsInfoPara:SetTitle(string.format("Available Points: %d  |  Primary: %s", st.AvailableStatPoints, tostring(State.PrimaryStat)))
    statsInfoPara:SetDesc(string.format(
        "Strength: %d  |  Power: %d  |  Health: %d  |  Stamina: %d",
        tonumber(sp.Strength) or 0, tonumber(sp.Power) or 0, tonumber(sp.Health) or 0, tonumber(sp.Stamina) or 0
    ))

    spinLogPara:SetTitle(string.format("Session Spins: %d", State.SessionSpins or 0))
    if not State.SpinLog or #State.SpinLog == 0 then
        spinLogPara:SetDesc("No spins recorded this session yet")
    else
        local lines = {}
        for i = 1, math.min(8, #State.SpinLog) do
            local lg = State.SpinLog[i]
            table.insert(lines, string.format("[%s] %s: %s [%s]", lg.timeStr, lg.kind, lg.name, lg.rarity))
        end
        spinLogPara:SetDesc(table.concat(lines, "\n"))
    end

    pcall(function()
        if StatusTag and StatusTag.SetTitle then
            local badge = State.AutoLevelFarm and ("Farming · Lv." .. st.Level)
                or State.AutoClassSpin and ("Rolling · " .. (st.ClassSpins + st.LuckyClassSpins) .. " Spins")
                or ("Lv." .. st.Level .. " · $" .. Fn.formatCompact(st.Money))
            StatusTag:SetTitle(badge)
        end
    end)
end

function Fn.syncAllUi()
    questModeSeg.Set(State.QuestMode)
    moveModeSeg.Set(State.MoveMode)
    farmPosSeg.Set(State.FarmPosition)
    classMinRaritySeg.Set(State.ClassMinRarity)
    colorCountSeg.Set(State.TargetColorCount)
    primaryStatSeg.Set(State.PrimaryStat)
    classChipsGrid.Refresh()
    powerChipsGrid.Refresh()
    withUiSync(function()
        if questDropdown and questDropdown.Select then pcall(function() questDropdown:Select(Fn.getQuestByKey(State.SelectedQuestKey).Label) end) end
        if heightSlider and heightSlider.Set then pcall(function() heightSlider:Set(State.FarmHeight) end) end
        if distSlider and distSlider.Set then pcall(function() distSlider:Set(State.FarmDist) end) end
        if speedSlider and speedSlider.Set then pcall(function() speedSlider:Set(State.MoveSpeed) end) end
        if webhookInput and webhookInput.Set then pcall(function() webhookInput:Set(State.WebhookUrl) end) end
    end)
    Fn.syncAllToggles()
    Fn.syncStatusUi()
end

task.spawn(function()
    while State.Alive and not isShuttingDown do
        pcall(Fn.syncStatusUi)
        task.wait(0.8)
    end
end)

S.isSyncingUi = false
Fn.syncAllUi()

pcall(function()
    if Window.SelectTab then Window:SelectTab(1) end
end)
task.delay(0.15, function()
    if not State.Alive or isShuttingDown then return end
    pcall(function() if Window.SelectTab then Window:SelectTab(1) end end)
end)
