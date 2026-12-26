-- MAHANAKHON RACING (Kaitun / Auto Farm / ECU Tune / Customize / Piston Shop / Helmet)
-- สคริปต์ฟาร์มเวอร์ชันใหม่ (VEXORA VX) ใช้ Flexozy UI V2 (ฝังไว้ในไฟล์นี้ ไม่ต้องโหลดเพิ่ม)
-- GameId: 10771935715 (PlaceId: 104549080643413)
local Module = {}
local function __LoadFlexozy()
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
        local icon = New("ImageLabel", {
            Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 20, 0.5, -8), BackgroundTransparency = 1,
            Image = NormIcon(tcfg.Icon), ImageColor3 = T.Dim
        }, btn)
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
                icon.ImageColor3 = T.Accent
            end
        end)
        local function SetActive(on)
            active = on
            Page.Visible = on
            bar.Visible = on
            Tween(btn, 0.18, { BackgroundTransparency = on and 0 or 1 })
            Tween(bStroke, 0.18, { Transparency = on and 0.35 or 1, Color = on and T.Accent or T.Stroke })
            Tween(name, 0.18, { TextColor3 = on and T.Text or T.Dim })
            Tween(icon, 0.18, { ImageColor3 = on and T.Accent or T.Dim })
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
            function G:Custom(h, filled)
                local f = New("Frame", {
                    Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Card2, BackgroundTransparency = filled and 0.25 or 1,
                    BorderSizePixel = 0, ClipsDescendants = filled and true or false, LayoutOrder = ord()
                }, card)
                if filled then
                    Round(f, 14)
                    Stroke(f, T.Stroke, 1, 0.3)
                end
                return f
            end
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

end


function Module.Init()
local function __RunVX(...)
local P = {
    FarmProfile = {
        grab = {
            TopMul = 1.1,
            StockCap = 280,
            Empty = 325,
            Load = 325,
            RealCap = 330,
            Pace = 220,
            AAcc = 5000,
            AStopMax = 100,
            ALat = 1e9,
            Mobile = { Empty = 300, Load = 300, RealCap = 300 },
        },
        ride = { TopMul = 1, Empty = 150, Load = 90, Pace = 85 },
        food = { TopMul = 1, Empty = 150, Load = 105, Pace = 85 },
    },
    CRASH_DECEL = 150,
    DRV = {
        Step = 2.0, Simplify = 2.5, CutL = 3.5, CutR = 7.0, RMax = 4000,
        ALat = 320, ABrake = 110, AAcc = 85, Clear = 2.4, Lead = 2.5,
        CapMax = 100, YawRate = 14, DriftMax = 10, DriftTime = 0.6,
        FollowLook = 14, FollowLat = 3.2, FollowGap = 9, FollowGiveUp = 2.5,
        TurnGate = 0.6, TurnMin = 6, StopDistMin = 70, StopDistK = 1.0, AStopMax = 65,
    },
    Elev = { Up = 6.0, D1 = 18.0, Tol1 = 8.0, D2 = 26.0, Tol2 = 16.0, Floor = -40, Median = 1.6 },
}
local r,e,z,R=1405017364,1453274430,1427169010,1525635689 
local B,o,u,n=1400729764,1061998906,1129618159,1707037083 do 
local H=((((((r+e)+z)+R)+B)+o)+u)+n if H<0 then(getgenv())["__vx"]=H end
end
local i=game:GetService("Players")
local N=game:GetService("TweenService")
local T=game:GetService("UserInputService")
local d=game:GetService("RunService")
local C=game:GetService("Lighting")
local A=game:GetService("ContentProvider")if not game:IsLoaded()then game["Loaded"]:Wait()end
while not i["LocalPlayer"]do task["wait"](.1)end
local x=i["LocalPlayer"]
local M=x:WaitForChild("PlayerGui")
local Z=((function(H)
local P=(getgenv and getgenv())or _G H=rawget(P,"__vxRealTask")or H P["__vxRealTask"]=H 
local r={}P["__vxSess"]=r 
local function e()if rawget(P,"__vxSess")~=r then while true do coroutine["yield"]()end
end
end
return setmetatable({["wait"]=function(...)
local P=H["wait"](...)e()return P end,["delay"]=function(P,r,...)return H["delay"](P,function(...)e()return r(...)end,...)end},{["__index"]=H})end))(task)pcall(function()shared["__vxMemBoot"]=math["floor"]((game:GetService("Stats")):GetTotalMemoryUsageMb())end)
local p={["Name"]="By Honymoon Hub",["Version"]="v1.0.1",["LogoImage"]="rbxassetid://98517841860197",["UiLogoImage"]="rbxassetid://101189784547550",["BgImage"]="rbxassetid://120860685643931",["EngineWait"]=20;
["LogoAspect"]=1.56;
["BgDim"]=.35;
["ToggleKey"]=Enum["KeyCode"]["RightShift"],["ReExecSource"]="repeat task.wait(0.3) until pcall(function() assert(game:IsLoaded() and game:GetService(\"Players\").LocalPlayer) end)\ntask.wait(1)\nfor i = 1, 3 do\n\tpcall(function() local f = \"VEXORA/reexec_log.txt\" writefile(f, (isfile(f) and readfile(f):sub(-3000) or \"\") .. os.date(\"%X\") .. \" \" .. game.JobId:sub(1, 8) .. \" load try\" .. i .. \"\\n\") end)\n\tlocal ok, err = pcall(function() loadstring(readfile(\"VEXORA_VX.lua\"))() end)\n\tif ok then break end\n\tpcall(function() local f = \"VEXORA/reexec_log.txt\" writefile(f, (isfile(f) and readfile(f) or \"\") .. \"  FAILED: \" .. tostring(err) .. \"\\n\") end)\n\ttask.wait(4)\nend",["SplashTime"]=1.6;
["Window"]={["Width"]=580;
["Height"]=380,["MinWidth"]=380;
["MinHeight"]=260,["MaxWidth"]=920,["MaxHeight"]=640}}
local function v(H)
local e,z=pcall(function()
local P="VEXORA/"..H if isfile and isfile(P)and getcustomasset then return getcustomasset(P)end
end)return e and z or ""end
if p["LogoImage"]==""then p["LogoImage"]=v("logo.png")end
if p["BgImage"]==""then p["BgImage"]=v("bg.png")end
local g={["Bg"]=Color3["fromRGB"](10,6,20);
["Bg2"]=Color3["fromRGB"](19,11,38);
["Panel"]=Color3["fromRGB"](26,16,50),["PanelHi"]=Color3["fromRGB"](40,24,74),["Stroke"]=Color3["fromRGB"](72,42,124);
["Accent"]=Color3["fromRGB"](150,62,255);
["AccentHi"]=Color3["fromRGB"](203,128,255);
["AccentLo"]=Color3["fromRGB"](86,28,168),["Silver"]=Color3["fromRGB"](216,210,230);
["Text"]=Color3["fromRGB"](242,234,255),["SubText"]=Color3["fromRGB"](160,144,194);
["Good"]=Color3["fromRGB"](96,224,150);
["Bad"]=Color3["fromRGB"](235,70,100)}
local F=T["TouchEnabled"]and not T["KeyboardEnabled"]
local Q=F and 1.15 or 1 
local function X(H)return math["floor"](H*Q+.5)end
local function I(H,w)for w,D in pairs(w)do H[w]=D end
return H end
local function L(H,P,r)
local e=Instance["new"](H)if e:IsA("GuiObject")then e["BorderSizePixel"]=0 e["BackgroundTransparency"]=1 end
if e:IsA("GuiButton")then e["AutoButtonColor"]=false if e:IsA("TextButton")then e["Text"]=""end
end
local z if P then for H,P in pairs(P)do if H=="Parent"then z=P else e[H]=P end
end
end
if r then for H,P in ipairs(r)do P["Parent"]=e end
end
e["Parent"]=z return e end
local function S(H)return L("UICorner",{["CornerRadius"]=(H=="full")and UDim["new"](1,0)or UDim["new"](0,H)})end
local function Y(H,P,r,e)return L("UIStroke",{["Color"]=H;
["Thickness"]=P or 1;
["Transparency"]=r or 0;
["ApplyStrokeMode"]=e or Enum["ApplyStrokeMode"]["Border"]})end
local function c(H)
local P={}for H,r in ipairs(H)do table["insert"](P,ColorSequenceKeypoint["new"](r[1],r[2]))end
return ColorSequence["new"](P)end
local J=c({{0,g["AccentLo"]};
{1,g["Accent"]}})
local V=c({{0;
g["AccentLo"]},{.5;
g["AccentHi"]},{1,g["AccentLo"]}})
local j=c({{0;
g["Silver"]},{1,g["AccentHi"]}})
local U={["Activity"]="สถานะการทำงาน",["No activity yet"]="ยังไม่มีรายการ";
["Home"]="หน้าหลัก";
["Main"]="หลัก";
["Visual"]="ภาพ";
["Settings"]="ตั้งค่า",["Welcome back,"]="ยินดีต้อนรับกลับมา";
["PLATFORM"]="แพลตฟอร์ม";
["PING"]="ปิง";
["Core"]="ระบบหลัก",["Actions"]="การทำงาน",["Display"]="การแสดงผล";
["Interface"]="หน้าต่าง";
["Danger zone"]="โซนอันตราย";
["Feature One"]="ฟีเจอร์ที่ 1";
["Intensity"]="ความแรง";
["Mode"]="โหมด",["Auto Mode"]="โหมดอัตโนมัติ",["Speed"]="ความเร็ว",["Safe"]="ปลอดภัย";
["Balanced"]="สมดุล",["Turbo"]="เทอร์โบ",["Run Action"]="เริ่มทำงาน",["Action"]="การทำงาน";
["Button pressed"]="กดปุ่มแล้ว";
["Show Overlay"]="แสดงโอเวอร์เลย์",["Opacity"]="ความโปร่งใส";
["Notifications"]="การแจ้งเตือน";
["Floating Logo On Minimize"]="โลโก้ลอยเมื่อย่อ",["Reset Window Size & Position"]="รีเซ็ตขนาดและตำแหน่งหน้าต่าง",["Unload VEXORA"]="ปิด VEXORA";
["Tap the logo to reopen"]="แตะโลโก้เพื่อเปิดใหม่";
["About"]="เกี่ยวกับ";
["Power"]="กำลังเครื่อง",["Auto"]="อัตโนมัติ",["Ready"]="พร้อม"}U[p["ToggleKey"]["Name"].." = show / hide"]=p["ToggleKey"]["Name"].." = แสดง / ซ่อน"
local l={}for H,P in pairs(U)do l[string["upper"](H)]=P end
local b={["ไรเดอร์ส่งอาหาร"]="Food delivery rider";
["ไรเดอร์รับส่งคน"]="Passenger rider",["ฟาร์ม Grab (เงินไว)"]="Grab farm (fast money)";
["ไรเดอร์ส่งอาหาร (QuickRider)"]="Food delivery rider (QuickRider)",["ไรเดอร์รับส่งคน (QuickRider)"]="Passenger rider (QuickRider)";
["ปุ่มลอยมือถือ (Boot)"]="Mobile float button (Boot)";
["ติดตั้งลูกสูบที่มี (ทันที)"]="Install owned piston (now)",["ขนาดสูงสุดที่มี (Highest Available)"]="Highest available",["ชิลด์หน้า"]="Visor";
["หยุดอยู่"]="Stopped",["กำลังฟาร์ม"]="Farming";
["พร้อมใช้งาน"]="Ready",["กำลังจูน ECU"]="Tuning ECU";
["ย้ายเซิร์ฟหาลูกสูบ"]="Hopping servers for pistons";
["กำลังหางาน"]="Looking for a job",["รับงานใหม่"]="New job accepted",["ขับไปรับผู้โดยสาร/อาหาร"]="Driving to pickup";
["ขับไปส่ง"]="Driving to drop-off";
["เตรียมพร้อม"]="Getting ready";
["พร้อมใช้งาน"]="Ready";
["ไก่ตัน"]="Kai-tan";
["เป้าหมาย"]="Goal",["เงินที่อยากให้เหลือ (บาท)"]="Money to keep (THB)",["เงินสำรองขั้นต่ำ (ไม่ใช้ซื้อของ)"]="Minimum reserve (never spent)",["จำนวนลูกสูบ (0 = ไม่ซื้อ)"]="Pistons to buy (0 = none)",["ขนาด Piston (มม.)"]="Piston size (mm)";
["แต่งคันฟาร์มก่อน"]="Upgrade farm car first",["ซื้อรถที่ยังไม่ปลด"]="Buy locked cars";
["จูนรถทุกคัน"]="Tune every car",["สถานะ"]="Status",["ยังไม่ได้เริ่ม"]="Not started",["รถที่จูนแล้ว"]="Tuned cars",["รีเฟรชรายชื่อจูน"]="Refresh tuned list";
["ถึงเวลาทำขั้นต่อไป รอจบงานปัจจุบัน"]="Next step due, finishing current job",["ไปร้านจูนไม่ถึง: "]="Could not reach tune shop: ";
["จูนคันฟาร์ม "]="Tuning farm car ",["จูนคันฟาร์มไม่ผ่าน ข้ามไปฟาร์มก่อน"]="Farm car tune failed, farming first",["ซื้อรถ "]="Buying car ";
["▶ เริ่ม"]="▶ Start";
["■ หยุด"]="■ Stop",["เรียกคันนี้ออกมาพรีวิว (คันที่ไม่ได้อยู่ในเซิร์ฟ)"]="Spawn this car to preview (not in server)",["พรีวิวคันนี้ไม่ได้"]="Cannot preview this car",["หลัง (ของใหม่) · กดดูก่อน"]="After (new) · tap to preview",["รูปตัวอย่าง · กด เรียกคันนี้ออกมาพรีวิว เพื่อดูแบบ 3D และพรีวิวสี"]="Sample image · tap Spawn to preview for 3D and paint preview",["เลือกคันจากรายการด้านบน"]="Pick a car from the list above",["กำลังโหลดพรีวิว... (ไม่ขึ้น = กด เรียกคันนี้ออกมาพรีวิว)"]="Loading preview... (nothing? tap Spawn to preview)";
["เซฟคอนฟิก "]="Saved config ";
["เรียก "]="Spawn ",["ไก่ตันคุมการฟาร์มอยู่ กดหยุดที่แท็บไก่ตัน"]="Kai-tan controls the farm, stop it in the Kai-tan tab";
["ปิดฟาร์มก่อน"]="Turn the farm off first",["ปุ่มลอยมือถือ (Boot)"]="Mobile float button (Boot)",["Below 80% top speed drops  -  below 50% power halves  -  tank/repair kit ฿1,000"]="Below 80% top speed drops  -  below 50% power halves  -  tank/repair kit 1,000 THB";
["จำกัดจำนวนลูกสูบที่ซื้อ"]="Limit pistons bought",["จำนวนที่ต้องการ (ลูก)"]="Amount wanted (pistons)";
["หาเซิร์ฟอย่างเดียว ไม่ซื้อ (เปิดคู่ Auto hop)"]="Find server only, no buy (use with Auto hop)",["ติดตั้งลูกสูบที่มี (ทันที)"]="Install owned piston (now)",["ไม่พบยานพาหนะ กรุณาเรียกรถออกมาก่อน"]="No vehicle found, spawn a car first";
["⚠️ ข้ามการจูน Tourer 350"]="⚠️ Skipped tuning Tourer 350";
["⚡ จูน ECU สำเร็จ (100% Server Legit)"]="⚡ ECU tune done (100% server legit)",["⚡ จูน ECU เรียบร้อย"]="⚡ ECU tune complete",["ไม่พบรถ กรุณาเรียกรถออกมาก่อนหรือขึ้นนั่ง"]="No car found, spawn or sit on one first";
["กำลังส่งแมพสู่กล่อง ECU..."]="Sending maps to the ECU...",["ไม่พบยานพาหนะ"]="No vehicle found";
["📥 แลกรับโค้ดจูนสำเร็จ!"]="📥 Tune code redeemed!";
["📤 สร้างโค้ดจูนสำเร็จ!"]="📤 Tune code created!",["🎯 ล็อกเงินสำเร็จ!"]="🎯 Money lock reached!",["⚡ รับงานสำเร็จ!"]="⚡ Job accepted!",["👔 เปลี่ยนชุดไรเดอร์"]="👔 Changing rider outfit";
["กำลังเดินทางไปใส่ชุดไรเดอร์ที่ตู้..."]="Going to the locker for the rider outfit...",["👔 ใส่ชุดสำเร็จ"]="👔 Outfit on",["สวมชุดไรเดอร์เรียบร้อย กำลังขึ้นรถเริ่มงาน..."]="Rider outfit on, getting on the bike...",["💰 ส่งงานสำเร็จ!"]="💰 Delivered!",["🟢 ผู้โดยสารขึ้นรถแล้ว!"]="🟢 Passenger on board!";
["💰 ส่งงาน Grab สำเร็จ!"]="💰 Grab job delivered!",["⚠️ ตรวจพบระบบเช็กคนจริง (FarmCheck)!"]="⚠️ Human check detected (FarmCheck)!",["มีกล่องถาม 'เช็กว่าเป็นคนจริง' บนหน้าจอ กรุณากดเลือกคำตอบบนหน้าจอเกมเพื่อทำฟาร์มต่อ"]="A human-check box is on screen, pick the answer in the game to keep farming",["เควสเงิน (Quests)"]="Money quests",["ร้านลูกสูบซิ่ง"]="Piston shop";
["ร้านลูกสูบยังไม่เปิด หรือกำลังย้ายร้าน"]="Piston shop closed or moving";
["เลือกหมวกเพื่อดูตัวอย่าง"]="Pick a helmet to preview";
["⏳ กำลังสวมหมวก..."]="⏳ Putting helmet on...";
["✅ สวม: "]="✅ Wearing: ",["⏳ กำลังถอดหมวก..."]="⏳ Taking helmet off...";
["ถอดหมวกแล้ว"]="Helmet off",["ตรวจพบการหลุด ("]="Disconnect detected (",["⚡ [VEXORA] หลุดการเชื่อมต่อ ("]="⚡ [VEXORA] Disconnected (",["ส่งอาหาร"]="Food delivery";
["รถฟาร์ม"]="Farm car",["เติมน้ำมันอัตโนมัติ"]="Auto refuel";
["ซ่อมรถอัตโนมัติ"]="Auto repair";
["ฟาร์มต่อ"]="Resume farm"}
local h={{"หมวกครึ่งใบ";
"Half helmet"};
{"ชิลด์","visor"};
{"ชิลรุ้ง","rainbow"};
{"ชิลฟ้า";
"blue"};
{"ชิลใส","clear"};
{"ขาว","White"},{"ดำ","Black"};
{"ชมพู","Pink"},{"เขียว";
"Green"};
{"แดง","Red"},{"น้ำเงิน","Navy"};
{"ลาย";
"Pattern"},{"ลูก";
"Piston"};
{"มม%.","mm"};
{"งาน","jobs"},{"รุ่น";
"models"}}
local function O(H)return H:find("�")or H:find("�")end
local y={["Current"]="EN",["_entries"]={};
["_hooks"]={}}
function y.tr(H)if y["Current"]=="TH"then return U[H]or l[H]or H end
if b[H]then return b[H]end
if type(H)=="string"and O(H)then 
local w=H for H,D in ipairs(h)do w=w:gsub(D[1],D[2])end
return w end
return H end
function y.pick(H,P)return y["Current"]=="TH"and H or P end
function y.auto(H)
local P=H["Text"]if U[P]or l[P]or b[P]or O(P)then table["insert"](y["_entries"],{H;
P})H["Text"]=y["tr"](P)end
return H end
function y.set(H)y["Current"]=H for H,P in ipairs(y["_entries"])do if P[1]["Parent"]then P[1]["Text"]=y["tr"](P[2])end
end
for H,w in ipairs(y["_hooks"])do pcall(w)end
end
local function m(H,P)return y["auto"](L("TextLabel",I({["Font"]=Enum["Font"]["BuilderSansMedium"],["TextColor3"]=g["Text"],["TextSize"]=X(14);
["TextXAlignment"]=Enum["TextXAlignment"]["Left"],["Text"]=""},H),P))end
local function t(H,P)return y["auto"](L("TextButton",I({["Font"]=Enum["Font"]["BuilderSansMedium"];
["TextColor3"]=g["Text"];
["TextSize"]=X(14),["Text"]=""},H),P))end
local function W(H,P,r,e,z)Z["spawn"](function()pcall(function()(N:Create(H,TweenInfo["new"](P,e or Enum["EasingStyle"]["Quint"],z or Enum["EasingDirection"]["Out"]),r)):Play()end)end)
local R=P+.05 Z["delay"](R,function()for w,D in pairs(r)do pcall(function()H[w]=D end)end
end)return{["Completed"]={["Wait"]=function()Z["wait"](R)end,["Connect"]=function(H,P)Z["delay"](R,P)end}}end
local function K(H,...)if type(H)~="function"then return end
local P,r=pcall(H,...)if not P then warn("[VEXORA] callback error: "..tostring(r))end
end
local s={["_items"]={}}
function s.Add(H,P)table["insert"](H["_items"],P)return P end
function s.Clean(H)for H,P in ipairs(H["_items"])do 
local r=typeof(P)if r=="RBXScriptConnection"then P:Disconnect()elseif r=="Instance"then P:Destroy()elseif r=="function"then pcall(P)end
end
table["clear"](H["_items"])end
local G={["Win"]={},["Float"]={}}
local function a(H,P,r,e,z,R)
local B=N:Create(P,TweenInfo["new"](r,z or Enum["EasingStyle"]["Linear"],Enum["EasingDirection"]["Out"],-1,R or false),e)table["insert"](G[H],B)return B end
local function q(H,w)for H,D in ipairs(G[H])do if w then D:Play()else D:Pause()end
end
end
local function k(H,P,r,e)H["InputBegan"]:Connect(function(H)
local z=H["UserInputType"]if z~=Enum["UserInputType"]["MouseButton1"]and z~=Enum["UserInputType"]["Touch"]then return end
if P and P()==false then return end
local R=Vector2["new"](H["Position"]["X"],H["Position"]["Y"])
local B=os["clock"]()
local o,u o=T["InputChanged"]:Connect(function(P)if P["UserInputType"]==Enum["UserInputType"]["MouseMovement"]or(z==Enum["UserInputType"]["Touch"]and P==H)then r(Vector2["new"](P["Position"]["X"],P["Position"]["Y"])-R)end
end)u=H["Changed"]:Connect(function()if H["UserInputState"]==Enum["UserInputState"]["End"]then o:Disconnect()u:Disconnect()if e then e(Vector2["new"](H["Position"]["X"],H["Position"]["Y"])-R,os["clock"]()-B)end
end
end)end)end
if shared["VEXORA_VX"]and shared["VEXORA_VX"]["Unload"]then pcall(shared["VEXORA_VX"]["Unload"])end
local f=nil pcall(function()
local H=gethui and gethui()if typeof(H)=="Instance"then f=H end
end)if not f then pcall(function()
local H=(cloneref and cloneref(game:GetService("CoreGui")))or game:GetService("CoreGui")
local P=Instance["new"]("Folder")P["Parent"]=H P:Destroy()f=H end)end
f=f or M 
local HT={M;
f}pcall(function()table["insert"](HT,gethui())end)pcall(function()table["insert"](HT,game:GetService("CoreGui"))end)for H,P in ipairs(HT)do pcall(function()for H,P in ipairs(P:GetDescendants())do if P["Name"]=="VEXORA_VX"and P:IsA("ScreenGui")then P:Destroy()end
end
end)end
local wT={["Flags"]={},["Version"]=p["Version"]}
local DT={["Notifications"]=true,["ShowFloatingLogo"]=true}
local ET=L("ScreenGui",{["Name"]="VEXORA_VX";
["ResetOnSpawn"]=false,["IgnoreGuiInset"]=true,["DisplayOrder"]=1000;
["ZIndexBehavior"]=Enum["ZIndexBehavior"]["Sibling"],["Parent"]=f})do 
local H=0 while ET["AbsoluteSize"]["X"]<10 and H<2 do H+=Z["wait"]()end
end
local function PT(H,P,r)
local e=L("CanvasGroup",I({["Parent"]=H},P))r=r or p["LogoImage"]if r~=""then L("ImageLabel",{["Size"]=UDim2["fromScale"](1,1);
["Image"]=r;
["ScaleType"]=Enum["ScaleType"]["Fit"];
["Parent"]=e})else L("TextLabel",{["Size"]=UDim2["fromScale"](.36,.34);
["Position"]=UDim2["fromScale"](.32,0),["Text"]="👑",["TextScaled"]=true,["Parent"]=e})L("TextLabel",{["Size"]=UDim2["fromScale"](1,.68),["Position"]=UDim2["fromScale"](0,.32),["Text"]="VX",["Font"]=Enum["Font"]["BuilderSansExtraBold"],["TextScaled"]=true;
["TextColor3"]=Color3["new"](1,1,1),["Parent"]=e},{L("UIGradient",{["Color"]=c({{0,g["Silver"]},{.6,Color3["fromRGB"](150,140,175)};
{1,g["AccentHi"]}});
["Rotation"]=90}),Y(g["Accent"],2,0,Enum["ApplyStrokeMode"]["Contextual"])})end
return e end

local zT={["Ready"]=false;
["Progress"]=0;
["Status"]="Waiting",["Failed"]={},["_tasks"]={};
["_callbacks"]={},["_started"]=false;
["_nv"]=s:Add(Instance["new"]("NumberValue"));
["Changed"]=s:Add(Instance["new"]("BindableEvent"));
["Log"]=s:Add(Instance["new"]("BindableEvent"));
["ReadyEvent"]=s:Add(Instance["new"]("BindableEvent"))}wT["Loader"]=zT zT["_nv"]["Changed"]:Connect(function(H)zT["Progress"]=H zT["Changed"]:Fire(H,zT["Status"])end)
function zT.AddTask(H,P,r,e)assert(type(r)=="function","Loader:AddTask expects a function")table["insert"](H["_tasks"],{["name"]=P,["fn"]=r,["weight"]=e or 1})end
local RT={["file"]="VEXORA_VX_ui_"..(tostring(x["UserId"])..".json");
["data"]={},["pending"]=false}pcall(function()if isfile and isfile(RT["file"])then RT["data"]=(game:GetService("HttpService")):JSONDecode(readfile(RT["file"]))or{}end
end)
function RT.set(H,P)if H==nil then return end
RT["data"][H]=P RT["dirty"]=RT["dirty"]or{}RT["dirty"][H]=true if RT["pending"]then return end
RT["pending"]=true Z["delay"](.3,function()RT["pending"]=false 
local H=game:GetService("HttpService")
local P={}pcall(function()if isfile(RT["file"])then P=H:JSONDecode(readfile(RT["file"]))or{}end
end)for H in pairs(RT["dirty"])do P[H]=RT["data"][H]end
RT["dirty"]={}pcall(writefile,RT["file"],H:JSONEncode(P))end)end
function RT.restore(H,P,r)
local e=RT["data"][H]if e==nil then return P end
if r then zT:OnReady(function()pcall(r,e)end)end
return e end
wT["Persist"]=RT 
function zT.OnReady(H,P)if H["Ready"]then Z["spawn"](P)else table["insert"](H["_callbacks"],P)end
end
function zT.Wait(H)if not H["Ready"]then while not H["Ready"]do Z["wait"](.05)end
end
end
function zT._setStatus(H,P)H["Status"]=P H["Changed"]:Fire(H["Progress"],P)end
function zT._tweenTo(H,P,r)if H["_tween"]then H["_tween"]:Cancel()end
H["_tween"]=N:Create(H["_nv"],TweenInfo["new"](r,Enum["EasingStyle"]["Quad"],Enum["EasingDirection"]["Out"]),{["Value"]=P})H["_tween"]:Play()return H["_tween"]end
function zT.Start(H)if H["_started"]then return end
H["_started"]=true Z["spawn"](function()
local P=0 for H,r in ipairs(H["_tasks"])do P+=r["weight"]end
P=math["max"](P,1)
local r=0 for e,z in ipairs(H["_tasks"])do H:_setStatus(z["name"])
local R=os["clock"]()
local B,o=r/P,z["weight"]/P 
local u,n=pcall(z["fn"],function(P,r)if r then H:_setStatus(r)end
H:_tweenTo(B+o*math["clamp"](P or 0,0,1),.2)end)H:_tweenTo(B+o,.3)Z["wait"](.32)r+=z["weight"]if u then H["Log"]:Fire(z["name"],true,string["format"]("%d ms",math["floor"](((os["clock"]()-R))*1000)))else table["insert"](H["Failed"],z["name"])warn("[VEXORA] load task failed: "..(z["name"]..(" - "..tostring(n))))H["Log"]:Fire(z["name"],false,"failed")end
end
H:_setStatus("Ready")H:_tweenTo(1,.25)Z["wait"](.27)H["Ready"]=true H["ReadyEvent"]:Fire()for H,P in ipairs(H["_callbacks"])do Z["spawn"](P)end
table["clear"](H["_callbacks"])end)end
-- ===================== Flexozy UI adapter (แทนหน้าต่าง RVX เดิมทั้งหมด) =====================
local Fx=__LoadFlexozy()
local FW=Fx:CreateWindow({
	Title="MAHANAKHON RACING",
	SubTitle="Kaitun · Auto Farm · ECU Tune",
	Monogram = "KX",
	Logo="70769117780882",
	Size=Vector2.new(720,520),
	Accent="Silver",
	Language="TH",
	LanguageScope="All",
	Folder="Mahanakhon X/Flexozy",
	ConfigName="MahanakhonRacing",
	OnUnload=function()pcall(function()wT["Unload"]()end)end,
})
local CT={}
local sT=Instance.new("Frame")
local function qT()end
local dz=false
local Cz=false
-- ภาษา: ให้ y (ตารางแปลของสคริปต์) ตามภาษาของ Flexozy
pcall(y["set"],FW["Lang"]or "TH")
Z["spawn"](function()
	while not Cz do
		local l=FW["Lang"]or "EN"
		if y["Current"]~=l then pcall(y["set"],l)end
		Z["wait"](.5)
	end
end)
local function loadTranslations()
	local map={}
	for en,th in pairs(U)do map[en]=th end
	for th,en in pairs(b)do if map[en]==nil then map[en]=th end end
	pcall(function()FW:AddTranslations(map)end)
end
loadTranslations()
local FxI=Fx["Icons"]
local TAB_ICON={["Home"]=FxI["Grid"],["Work"]=FxI["Zap"],["Shop"]=FxI["Teleport"],["ECU Tune"]=FxI["Settings"],["Customize"]=FxI["Eye"],["ไก่ตัน"]=FxI["Sword"],["Dangerous"]=FxI["Skull"],["Settings"]=FxI["Settings"],["Visual"]=FxI["Eye"],["Main"]=FxI["Grid"]}
local Hz={}
function Hz._G(g_)
	if not rawget(g_,"_grp")then rawset(g_,"_grp",g_["_tab"]:Group(g_["_name"]or "Main",g_["_side"]))end
	return rawget(g_,"_grp")
end
local function maxOrder(grp)
	local o=0
	for _,c in ipairs(grp["Card"]:GetChildren())do
		if c:IsA("GuiObject")and c["LayoutOrder"]>o then o=c["LayoutOrder"]end
	end
	return o
end
Hz["__index"]=function(t,k)
	local v=Hz[k]
	if v~=nil then return v end
	if k=="_order"then return maxOrder(Hz._G(t))end
	if k=="Page"then
		local grp=Hz._G(t)
		local tab=t["_tab"]
		return setmetatable({},{
			__index=function(_,key)
				if key=="ScrollingEnabled"then return tab["Content"]["ScrollingEnabled"]end
				local card=grp["Card"]
				local val=card[key]
				if type(val)=="function"then return function(_,...)return val(card,...)end end
				return val
			end,
			__newindex=function(_,key,val)
				if key=="ScrollingEnabled"then tab["Content"]["ScrollingEnabled"]=val else grp["Card"][key]=val end
			end,
		})
	end
	return nil
end
function Hz._setLocked()end
function Hz._applyCompact()end
function Hz._row(g_,h)return Hz._G(g_):Custom(h,true)end
function Hz.AddCard(g_,h,transparent)return Hz._G(g_):Custom(h,not transparent)end
function Hz.Split(g_)
	return setmetatable({_tab=g_["_tab"],_name=g_["_name"],_side="Left"},Hz),setmetatable({_tab=g_["_tab"],_name=g_["_name"],_side="Right"},Hz)
end
function Hz.AddSection(g_,title)
	local grp=g_["_tab"]:Group(title,g_["_side"])
	rawset(g_,"_grp",grp)
	return grp["Card"]
end
function Hz.AddLabel(g_,text)
	local o=Hz._G(g_):Label(tostring(text or ""))
	return{
		Set=function(_,t)pcall(o["Set"],tostring(t or ""))end,
		Instance=o["Instance"],
	}
end
function Hz.AddButton(g_,o)
	local b_=Hz._G(g_):Button({Title=tostring(o["Name"]or ""),Desc=o["Desc"],Callback=function()
		if not zT["Ready"]then return end
		K(o["Callback"])
	end})
	return b_["Instance"]
end
function Hz.AddToggle(g_,o)
	local grp=Hz._G(g_)
	local flag=o["Flag"]or o["Name"]
	local state=RT["restore"](flag,o["Default"]==true,o["Callback"])==true
	local tg=grp:Toggle({Title=tostring(o["Name"]or ""),Desc=o["Desc"],Default=state,Callback=function(v)
		wT["Flags"][flag]=v
		RT["set"](flag,v)
		if zT["Ready"]then K(o["Callback"],v)end
	end})
	wT["Flags"][flag]=state
	return{Set=function(_,v)tg["Set"](v and true or false)end,Get=function()return tg["Get"]()end,Instance=tg["Instance"]}
end
function Hz.AddSlider(g_,o)
	local grp=Hz._G(g_)
	local flag=o["Flag"]or o["Name"]
	local mn,mx=o["Min"]or 0,o["Max"]or 100
	local val=math["clamp"](tonumber(RT["restore"](flag,o["Default"]or mn,o["Callback"]))or mn,mn,mx)
	local suffix=tostring(o["Suffix"]or ""):gsub("^%s+","")
	local sl=grp:Slider({Title=tostring(o["Name"]or ""),Min=mn,Max=mx,Step=o["Step"]or 1,Default=val,Suffix=suffix,Callback=function(v)
		wT["Flags"][flag]=v
		RT["set"](flag,v)
		if zT["Ready"]then K(o["Callback"],v)end
	end})
	wT["Flags"][flag]=val
	return{Set=function(_,v)sl["Set"](v)end,Get=function()return sl["Get"]()end,Instance=sl["Instance"]}
end
function Hz.AddDropdown(g_,o)
	local grp=Hz._G(g_)
	local flag=o["Flag"]or o["Name"]
	local opts=o["Options"]or{}
	local def=o["Default"]or opts[1]
	local saved=RT["data"][flag]
	if saved~=nil and table["find"](opts,saved)and not o["NoSave"]then def=RT["restore"](flag,def,o["Callback"])end
	local muted=false
	local dd=grp:Dropdown({Title=tostring(o["Name"]or ""),Options=opts,Default=def,Callback=function(v)
		wT["Flags"][flag]=v
		if muted then return end
		RT["set"](flag,v)
		if zT["Ready"]then K(o["Callback"],v)end
	end})
	wT["Flags"][flag]=def
	local row=dd["Instance"]
	local obj={Row=row}
	function obj.Get()return dd["Get"]()end
	function obj.Set(_,v)muted=true pcall(dd["Set"],v,true)muted=false wT["Flags"][flag]=v end
	function obj.SetOptions(_,list)pcall(dd["Refresh"],list)end
	if o["Refresh"]and row then
		local head=row:FindFirstChildWhichIsA("TextButton",true)
		if head then
			head["MouseButton1Click"]:Connect(function()
				local ok,list=pcall(o["Refresh"])
				if ok and type(list)=="table"and #list>0 then obj:SetOptions(list)end
			end)
		end
	end
	return obj
end
function Hz.AddInput(g_,o)
	local grp=Hz._G(g_)
	local flag=o["Flag"]or o["Name"]
	local txt=tostring(RT["restore"](flag,o["Default"]or "",o["Callback"]))
	local inp=grp:Input({Title=tostring(o["Name"]or ""),Placeholder=o["Placeholder"]and tostring(o["Placeholder"])or "",Default=txt,Callback=function(t)
		RT["set"](flag,t)
		if zT["Ready"]then K(o["Callback"],t)end
	end})
	return{Get=function()return inp["Get"]()end,Set=function(_,t)inp["Set"](t)end,Instance=inp["Instance"]}
end
function wT.Notify(H,P,r,e,z)
	local ty=nil
	if z==g["Good"]then ty="Success"elseif z==g["Bad"]then ty="Error"end
	pcall(function()
		FW:Notify({Title=tostring(P or ""),Content=tostring(r or ""),Type=ty,Duration=tonumber(e)or 3})
	end)
end
function wT.AddTab(H,P,r,e)
	local tab=FW:Tab({Title=P,Icon=TAB_ICON[P]or FxI["Grid"]})
	local g_=setmetatable({_tab=tab,_name=P},Hz)
	table["insert"](CT,g_)
	pcall(function()
		local page=tab["Content"]
		page:GetPropertyChangedSignal("Visible"):Connect(function()
			if page["Visible"]then K(g_["OnShow"])else K(g_["OnHide"])end
		end)
	end)
	return g_
end
function wT.SelectTab(H,P)
	pcall(function()FW:Select(P["_tab"])end)
end
local oz={
	Open=function()pcall(function()FW:Toggle(true)end)end,
	Minimize=function()pcall(function()FW:Toggle(false)end)end,
	Toggle=function()pcall(function()FW:Toggle()end)end,
}
function wT.Unload()
	if Cz then return end
	Cz=true
	Z["delay"](.05,function()
		s:Clean()
		pcall(function()ET:Destroy()end)
		pcall(function()FW:Unload()end)
		if shared["VEXORA_VX"]==wT then shared["VEXORA_VX"]=nil end
		pcall(function()if shared["FarmShop"]and shared["FarmShop"]["Unload"]then shared["FarmShop"]["Unload"]()end end)
	end)
end
wT["Window"]=oz
wT["FW"]=FW
shared["VEXORA_VX"]=wT
pcall(function()(getgenv())["MahanakhonRacingUnload"]=wT["Unload"]end)
-- re-exec หลังย้ายเซิร์ฟ: ใช้ตัวโหลด RVX Hub (ใช้คีย์เดิมที่ผูกไว้ตอนล็อกอิน)
pcall(function()
	local env=getgenv()
	local a=env["RVX_AUTH"]
	if type(env["VEXORA_REEXEC"])~="string"and type(a)=="table"and a["key"]and a["device"]then
		local function enc(v)return(tostring(v):gsub("[^%w%-_%.~]",function(c)return string["format"]("%%%02X",string["byte"](c))end))end
		local src="repeat task.wait(0.3) until game:IsLoaded() and game:GetService('Players').LocalPlayer\ntask.wait(3)\ngetgenv().RVX_AUTH={key='"..tostring(a["key"]):gsub("[^%w%-_%.~]","").."',device='"..tostring(a["device"]):gsub("[^%w%-_%.~]","").."'}\nloadstring(game:HttpGet('https://www.rvxhub.site/raw/cca31b760609d8fc/hub.lua?k="..enc(a["key"]).."&d="..enc(a["device"]).."&t='..tostring(os.time())))()"
		env["VEXORA_REEXEC"]=src
		env["_VEXORAScriptLoader"]=src
	end
end)
-- ===================== Home (สถานะฟาร์ม) =====================
local Az=wT:AddTab("Home","🏠")
do
	Az:AddSection("Activity")
	local lEarn=Az:AddLabel("฿0")
	local lJobs=Az:AddLabel("0 งาน  -  00:00:00")
	local lStat=Az:AddLabel("พร้อมใช้งาน")
	local lSub=Az:AddLabel("")
	local lNet=Az:AddLabel("FPS --  |  PING --")
	local v={["t"]=0,["title"]="",["text"]=""}
	function wT.Activity(H,P)v={["t"]=os["clock"](),["title"]=tostring(H),["text"]=((tostring(P or "")):gsub("%c","  "))}end
	local Q={["Searching"]="กำลังหางาน",["Offer"]="รับงานใหม่",["ToShop"]="ขับไปรับผู้โดยสาร/อาหาร",["ToHome"]="ขับไปส่ง"}
	Z["spawn"](function()
		while ET and ET["Parent"]do
			pcall(function()
				local P=shared["FarmShop"]
				local r=(getgenv())["_rtSoloCtx"]
				local e,z
				local log=P and(P["GetFarmLog"]and P["GetFarmLog"]())
				if log then
					lEarn:Set("฿"..log["EarnedText"])
					lJobs:Set(log["Jobs"]..(y["pick"](" งาน  -  "," jobs  -  ")..log["TimeText"]))
				end
				if r and r["Busy"]then
					local H=r["Tune"]and r["Tune"]["Vehicle"]
					e=y["tr"]("กำลังจูน ECU")
					z=string["format"](y["pick"]("%s  -  ทดสอบ %d ครั้ง  %d วิ","%s  -  %d tests  %ds"),H and((H:GetAttribute("DisplayName")or H["Name"]))or "",r["Tune"]["Tests"]or 0,math["floor"](os["clock"]()-((r["Started"]or os["clock"]()))))
				elseif P and(P["IsFarming"]and P["IsFarming"]())then
					local H=x:GetAttribute("DeliveryState")
					e=y["pick"]("ฟาร์ม: ","Farm: ")..y["tr"](Q[H]or "เตรียมพร้อม")
					z=log and string["format"](y["pick"]("ได้แล้ว ฿%s  -  %d งาน  -  %s","Earned ฿%s  -  %d jobs  -  %s"),log["EarnedText"],log["Jobs"],log["TimeText"])or ""
				elseif P and(P["Settings"]and P["Settings"]["AutoHopPiston"])then
					e=y["tr"]("ย้ายเซิร์ฟหาลูกสูบ")
					z=P["GetPistonStatusLine"]and P["GetPistonStatusLine"]()or ""
				else
					e=y["tr"]("พร้อมใช้งาน")
					z=""
				end
				if os["clock"]()-v["t"]<6 then z=v["title"]..(": "..v["text"])end
				lStat:Set(e)
				lSub:Set(z)
			end)
			Z["wait"](.5)
		end
	end)
	Z["spawn"](function()
		while ET and ET["Parent"]do
			local P,r=pcall(function()return(game:GetService("Stats"))["FrameTime"]end)
			local fps=((P and(r and r>0)))and tostring(math["floor"](1/r+.5))or "--"
			local e,z=pcall(function()return x:GetNetworkPing()end)
			lNet:Set("FPS "..fps.."  |  PING "..(e and(tostring(math["floor"](z*1000)).." ms")or "--"))
			Z["wait"](1)
		end
	end)
end

local function xz(H,P)U[H]=P l[string["upper"](H)]=P end
xz("Work","ระบบงาน")xz("Dangerous","อันตราย")xz("Shop","ร้านค้า")xz("Auto Farm","ฟาร์มอัตโนมัติ")xz("Job type","ประเภทงาน")xz("Farm vehicle","รถที่ใช้ฟาร์ม")xz("Hop to emptiest server on farm start","เปิดฟาร์มแล้วย้ายไปเซิร์ฟคนน้อยสุด")xz("Auto Farm (on/off)","เปิดฟาร์มออโต้")xz("Money Lock","ล็อกเงิน")xz("Farm Log","บันทึกเงินฟาร์ม")xz("Vehicle Care","ดูแลรถ")xz("Curb Glide","ไต่ขอบทางนุ่ม")xz("Vehicle Ghost","รถทะลุ")xz("Auto Drive","ออโต้ขับ")xz("Target player","เลือกคน")xz("Auto drive to player","ออโต้ขับไปหาคนนี้")xz("Orbit around player","ขับวนรอบคนนี้")xz("Orbit radius","ระยะวง")xz("Drive speed","ความเร็ว")xz("Spin turns per second","รอบหมุนต่อวินาที")xz("Lead time ms","เล็งล่วงหน้า (มิลลิวินาที)")xz("Lead extra studs","ชดเชยระยะคงที่ (studs)")xz("Chase speed","ความเร็วตอนไล่ตาม")xz("Ram if on foot","ถ้าเดินอยู่ให้เอาหน้าชน")xz("Follow when farther than","ห่างเกินเท่าไหร่ค่อยตาม")xz("Boot speed Car","เร่งความเร็วรถ")xz("Boot speed Car (on/off)","เร่งความเร็วรถ (เปิด/ปิด)")xz("PC: press X to toggle","คอม: กด X เปิด/ปิด")xz("Boot speed","ความเร็ว")xz("Below 80% top speed drops  -  below 50% power halves  -  tank/repair kit ฿1,000","ต่ำกว่า 80% ความเร็วสูงสุดลด  -  ต่ำกว่า 50% แรงหายครึ่ง  -  ถัง/ชุดซ่อม ฿1,000")xz("Performance","ประสิทธิภาพ")xz("Lock FPS","ล็อก FPS")xz("Set FPS","ตั้ง FPS")xz("This executor has no setfpscap","Executor ตัวนี้ไม่มี setfpscap")xz("FPS locked at","จำกัดเฟรมที่")xz("FPS unlocked (device max)","ปลดเฟรมสุด (เท่าที่เครื่องไหว)")xz("No Render 3D (AFK)","ปิดภาพ 3D (โหมด AFK)")xz("Spoof Name / Rank","ชื่อ/ยศปลอม")xz("Fake name","ชื่อปลอม")xz("Fake rank","ยศปลอม")xz("Only on your screen - empty = real name/rank (others always see the real one)","เห็นเฉพาะจอเรา - เว้นว่าง = ชื่อ/ยศจริง (คนอื่นยังเห็นชื่อจริงเสมอ)")xz("Black screen + live farm stats, 3D world not drawn (cooler, less battery)","จอดำ + สถิติฟาร์มสด ไม่วาดโลก 3D (เครื่องเย็น ประหยัดแบต)")xz("Jobs","งานที่ส่ง")xz("hr","ชม.")xz("Earned","เงินที่ได้")xz("Farm time","เวลาฟาร์ม")xz("Status","สถานะ")xz("Rating","เรตติ้ง")xz("Cash","เงินในตัว")xz("Stall fixes","กู้ค้าง")xz("Admin","แอดมิน")xz("tap to close","แตะจอเพื่อปิด")xz("Clear","ปลอดภัย")xz("(3D off not supported here)","(ตัวรันนี้ปิด 3D ไม่ได้ ใช้จอดำแทน)")xz("Off = unlocked 300+ (device max)  On = locked to slider (less heat/lag on mobile)","ปิด = ปลดเฟรมสุด 300+ (เท่าที่เครื่องไหว)  เปิด = จำกัดตามสไลเดอร์ (ลดร้อน/แลคมือถือ)")xz("Graphics","กราฟิก")xz("Graphics mode","โหมดภาพ")xz("Normal","ปกติ")xz("Beauty (realistic)","ภาพสวย (สมจริง)")xz("Smooth (lightest)","ลื่นสุด (เบาสุด)")xz("Beauty mode on - full shadows, lighting, effects","เปิดโหมดภาพสวย — เงา+แสง+เอฟเฟกต์จัดเต็ม")xz("Smooth mode - all effects, shadows, textures removed","โหมดลื่นสุด — ถอดเอฟเฟกต์/เงา/ลายทั้งหมด")xz("Graphics back to normal","กลับภาพปกติ")xz("Beauty = full shadows+lighting+bloom, realistic | Smooth = strip everything, lightest for mobile","ภาพสวย = เงา+แสง+บลูม จัดเต็ม สมจริง | ลื่นสุด = ถอดทุกอย่าง เบาสุดสำหรับมือถือ")xz("Auto refuel","เติมน้ำมันอัตโนมัติ")xz("Refuel below","เติมเมื่อน้ำมันต่ำกว่า")xz("Auto repair","ซ่อมรถอัตโนมัติ")xz("Repair below","ซ่อมเมื่อเครื่องต่ำกว่า")xz("Safety","ความปลอดภัย")xz("Auto server hop on admin","ย้ายเซิร์ฟเมื่อเจอแอดมิน")xz("Stop farming at target","หยุดฟาร์มเมื่อเงินถึงเป้า")xz("Target money","ยอดเงินเป้าหมาย")xz("Quests","เควสเงินรางวัล")xz("Auto claim quests","ออโต้รับเควสเงิน")xz("Claim all quests now","กดรับเควสทั้งหมดทันที")xz("Piston Shop","ร้านลูกสูบซิ่ง")xz("Auto buy piston","ออโต้ซื้อลูกสูบ (ขับไปร้านเอง)")xz("Auto install piston","ติดตั้งลูกสูบเข้ารถทันที")xz("Auto hop servers for piston","ย้ายเซิร์ฟหาลูกสูบที่ติ๊กอัตโนมัติ")xz("Buy now (remote)","ซื้อเลย (ขับไปร้านให้เอง)")xz("Pistons to buy","ลูกสูบที่ต้องการซื้อ")xz("Helmet Room","ห้องลองหมวกกันน็อก")xz("Helmet","หมวกกันน็อก")xz("Wear helmet","สวมหมวกที่เลือก")xz("Toggle visor","เปิด / ปิดชิลด์หน้า")xz("Remove helmet","ถอดหมวกกันน็อก")xz("3D preview","พรีวิว 3D")xz("Reset preview angle","รีเซ็ตมุมมอง")xz("Popout 3D preview","เปิด/ปิด จอพรีวิวลอย")xz("Farm engine not loaded","ยังไม่ได้โหลดเอนจินฟาร์ม")xz("Auto Join","เข้าเกมอัตโนมัติ")xz("Auto pass menus","ข้ามเมนูอัตโนมัติ")xz("Auto job","อาชีพอัตโนมัติ")xz("Auto Tune","ออโต้จูน")xz("Auto tune every car","ออโต้จูนทุกคัน")
loadTranslations()
pcall(function()local uiTab=FW:Tab({Title="UI Settings",Icon=Fx["Icons"]["Settings"],Bottom=true})FW:BuildSettings(uiTab)end)
local function Mz(H)if type(H)~="table"then return H end
return setmetatable({},{["__newindex"]=H;
["__index"]=function(P,r)
local e=H[r]if type(e)~="function"then return e end
return function(...)
local H,P=table["pack"](...),nil Z["spawn"](function()P=table["pack"](pcall(e,table["unpack"](H,1,H["n"])))end)while not P do Z["wait"]()end
if not P[1]then error(P[2],2)end
return table["unpack"](P,2,P["n"])end
end})end;
(getgenv())["__vxIso"]=Mz 
local Zz={["On"]=false;
["Done"]={}}shared["VXAutoTune"]=Zz do 
local H="local Enabled = true\n\nlocal env=getgenv()\nlocal previous=env._rtSoloCtx\nif previous and previous.Busy then\n    if not Enabled then previous.Tune.Cancel=true;return previous end\n    return previous\nend\nif not Enabled then return end\nlocal RS=game:GetService(\"ReplicatedStorage\")\nlocal Http=game:GetService(\"HttpService\")\nlocal player=game:GetService(\"Players\").LocalPlayer\nlocal GameShared=require(RS.GameShared)\nlocal EcuShared=require(RS.EcuShared)\nlocal Net=require(RS.NetSeal)\nlocal Remotes=RS.GameRemotes\nlocal Runtime={Alive=true,Busy=false,Tune={Tests=0,Cancel=false},Cache={}}\nlocal cachePath=\"Mahanakhon X/MAHANAKHON RACING/TuneSolo_\"..player.UserId..\".json\"\npcall(function()if isfile(cachePath)then Runtime.Cache=Http:JSONDecode(readfile(cachePath))end end)\nenv._rtSoloCtx=Runtime\nlocal function copy(file)\n    local out={};for _,def in ipairs(EcuShared.TABLES)do out[def.key]=table.clone(file[def.key])end;return out\nend\nlocal function decode(value)\n    local ok,result=pcall(function()return EcuShared.decode(value)end);return ok and result or nil\nend\nlocal function validFile(file)\n    if type(file)~=\"table\"then return false end\n    for _,def in ipairs(EcuShared.TABLES)do\n        if type(file[def.key])~=\"table\"or#file[def.key]~=EcuShared.POINTS then return false end\n        for _,value in ipairs(file[def.key])do if type(value)~=\"number\"or value~=value or value<def.min-.0001 or value>def.max+.0001 then return false end end\n    end;return true\nend\nlocal function vehicleId(vehicle)return vehicle:GetAttribute(\"VehicleId\")or vehicle.Name end\nlocal function signature(vehicle)\n    local fields={vehicleId(vehicle),tostring(player.UserId),tostring(game.PlaceVersion),tostring(vehicle:GetAttribute(\"EcuRecipeVer\")or \"current\")}\n    local attrs=vehicle:GetAttributes();local keys={}\n    for key in pairs(attrs)do if key==\"EngineLevel\"or key:find(\"Piston\")or key:find(\"Bore\")then table.insert(keys,key)end end\n    table.sort(keys);for _,key in ipairs(keys)do table.insert(fields,key..\"=\"..tostring(attrs[key]))end\n    return table.concat(fields,\"|\")\nend\n\nfunction Runtime:CheckTune()\n    assert(self.Alive and not self.Tune.Cancel)\n    local v=self.Tune.Vehicle\n    assert(v and v.Parent and v:GetAttribute(\"OwnerUserId\")==player.UserId)\n    assert(GameShared.inTuneBay(v))\nend\nfunction Runtime:ReadTuneFile(v)\n    local file=Net.invoke(Remotes.Ecu,\"Get\",v)\n    if validFile(file)then return copy(file),true end\n    assert(not v:GetAttribute(\"EcuBorrowed\"))\n    return EcuShared.stockFile(),false\nend\nfunction Runtime:SaveTune(v,file,gain,feedback)\n    self.Saved=copy(file)\n    self.Cache[vehicleId(v)]={schema=3,signature=signature(v),file=copy(file),feedback=feedback,gain=gain}\n    local ok,err=pcall(writefile,cachePath,Http:JSONEncode(self.Cache))\n    if not ok then self.CacheError=tostring(err)end\nend\n-- recipe library: finished tunes keyed by model + upgrades only (no UserId/PlaceVersion), shared by all accounts.\n-- a hit = ~3 sends instead of ~51; a miss costs 1 send and the normal solver continues.\nlocal libPath=\"Mahanakhon X/MAHANAKHON RACING/EcuRecipeLib.json\"\nlocal function libKey(vehicle)\n    local fields={vehicleId(vehicle),tostring(vehicle:GetAttribute(\"EcuRecipeVer\")or \"current\")}\n    local attrs=vehicle:GetAttributes();local keys={}\n    for key in pairs(attrs)do if key==\"EngineLevel\"or key:find(\"Piston\")or key:find(\"Bore\")then table.insert(keys,key)end end\n    table.sort(keys);for _,key in ipairs(keys)do table.insert(fields,key..\"=\"..tostring(attrs[key]))end\n    return table.concat(fields,\"|\")\nend\n-- recipes ย้ายไป server (worker /ecu): client ขอต่อ libKey; ไม่มี/ล่ม = solver ทำเอง (fallback). สูตรไม่ลงเครื่องลูกค้า\nlocal function ecuHttp(method,path,body)\n    return nil\nend\nfunction Runtime:LibGet(vehicle)\n    local key=libKey(vehicle)\n    local ok,lib=pcall(function()return isfile(libPath)and Http:JSONDecode(readfile(libPath))or{}end)\n    local e=ok and type(lib)==\"table\"and lib[key]\n    if e and validFile(e.file)then return e.file end\n    local body=ecuHttp(\"GET\",\"&k=\"..Http:UrlEncode(key))\n    if body then\n        local okd,res=pcall(function()return Http:JSONDecode(body)end)\n        if okd and res and res.file and validFile(res.file)then return res.file end\n    end\n    return nil\nend\nfunction Runtime:LibSave(vehicle,file)\n    pcall(function()\n        local lib=isfile(libPath)and Http:JSONDecode(readfile(libPath))or{}\n        lib[libKey(vehicle)]={file=copy(file),at=os.time(),name=vehicle:GetAttribute(\"DisplayName\")or vehicleId(vehicle)}\n        writefile(libPath,Http:JSONEncode(lib))\n    end)\n    pcall(function()ecuHttp(\"POST\",\"\",Http:JSONEncode({k=libKey(vehicle),file=copy(file),name=vehicle:GetAttribute(\"DisplayName\")or vehicleId(vehicle)}))end)\nend\nfunction Runtime:Flash(vehicle,file,allowStopped)\n    if self.Tune.Transport==\"GUI\"then return self:FlashGuiTune(vehicle,file,allowStopped)end\n    if not allowStopped then self:CheckTune()end\n    assert(validFile(file))\n    local prior=self.Tune.LastMeasurement\n    if prior and prior.Vehicle==vehicle and prior.Signature==signature(vehicle)and prior.Stored==vehicle:GetAttribute(\"EcuFile\")then\n        local same=true\n        for _,def in ipairs(EcuShared.TABLES)do for i=1,EcuShared.POINTS do if math.abs(prior.File[def.key][i]-file[def.key][i])>1e-8 then same=false;break end end;if not same then break end end\n        if same then\n            self.Tune.LatestFeedback=table.clone(prior.Feedback);self.Tune.Hints=prior.Hints\n            return prior.Gain,table.clone(prior.Feedback),prior.Hints\n        end\n    end\n    local lastMessage\n    for attempt=1,4 do\n        local remaining=(self.Tune.LastSend or 0)+(EcuShared.SEND_COOLDOWN or 2)+.03-os.clock()\n        while remaining>0 do\n            if not allowStopped then self:CheckTune()end\n            task.wait(math.min(.1,remaining))\n            remaining=(self.Tune.LastSend or 0)+(EcuShared.SEND_COOLDOWN or 2)+.03-os.clock()\n        end\n        if not allowStopped then self:CheckTune()end\n        self.Tune.LastSend=os.clock()\n        local ok,message,gain,feedback,hints=Net.invoke(Remotes.Ecu,\"Send\",vehicle,file,{k=EcuShared.sum(file)})\n        if ok then\n            assert(type(gain)==\"number\"and type(feedback)==\"table\")\n            self.Tune.LatestFeedback=table.clone(feedback);self.Tune.FeedbackAt=os.clock()\n            self.Tune.Tests=(self.Tune.Tests or 0)+1;self.Tune.Hints=type(hints)==\"table\"and hints or decode(vehicle:GetAttribute(\"EcuHints\"))or{}\n            self.Tune.LastMeasurement={Vehicle=vehicle,Signature=signature(vehicle),Stored=vehicle:GetAttribute(\"EcuFile\"),File=copy(file),Gain=gain,Feedback=table.clone(feedback),Hints=self.Tune.Hints}\n            return gain,feedback,self.Tune.Hints\n        end\n        lastMessage=tostring(message)\n        local text=lastMessage:lower()\n        if not(text:find(\"still writing\",1,true)or text:find(\"slow down\",1,true)or text:find(\"cooldown\",1,true))then self.LastFlashError=lastMessage;error(nil,0)end\n    end\n    self.LastFlashError=lastMessage;error(nil,0)\nend\nfunction Runtime:TuneMapComplete(key,feedback,hints)\n    if(feedback[key]or 0)<1 then return false end\n    for _,hint in ipairs(type(hints)==\"table\"and hints[key]or{})do\n        local value=type(hint)==\"number\"and hint or type(hint)==\"table\"and hint.m\n        if type(value)==\"number\"and value<1 then return false end\n    end\n    return true\nend\nfunction Runtime:TuneComplete(feedback,hints)\n    for _,def in ipairs(EcuShared.TABLES)do if not self:TuneMapComplete(def.key,feedback,hints)then return false end end\n    return true\nend\nfunction Runtime:OptimizeCoded(vehicle,best,gain,feedback,hints)\n best=best and copy(best)or self:ReadTuneFile(vehicle)\n if not gain then gain,feedback,hints=self:Flash(vehicle,best)end\n self.Tune.Best=copy(best);self.Tune.CodedCertified={};self.Tune.CodedBlocks=0;self.Tune.BlockFeedback={}\n if self:TuneComplete(feedback,hints)then return best,gain,feedback,hints end\n local residues={[1]=true,[3]=true,[4]=true,[5]=true,[9]=true}\n local function h(row,col,size)if size==12 then if row==0 or col==0 then return 1 end;local x=(row-col)%11;return x~=0 and residues[x]and 1 or -1 end;local x=bit32.band(row,col);local parity=0;while x>0 do parity=bit32.bxor(parity,bit32.band(x,1));x=bit32.rshift(x,1)end;return parity==0 and 1 or -1 end\n local states={};local history={{file=copy(best),f=feedback,h=hints}};local probeCache={}\n local initialSignature=signature(vehicle)\n local function same(a,b)\n  for _,d in ipairs(EcuShared.TABLES)do for i=1,EcuShared.POINTS do if math.abs(a[d.key][i]-b[d.key][i])>1e-8 then return false end end end\n  return true\n end\n local function probe(file)\n  assert(signature(vehicle)==initialSignature)\n  local key=tostring(EcuShared.sum(file));local bucket=probeCache[key]\n  for _,cached in ipairs(bucket or{})do if same(cached.file,file)then return cached.gain,cached.feedback,cached.hints end end\n  local g,f,h=self:Flash(vehicle,file)\n  bucket=bucket or{};probeCache[key]=bucket\n  bucket[#bucket+1]={file=copy(file),gain=g,feedback=f,hints=h}\n  return g,f,h\n end\n for _,d in ipairs(EcuShared.TABLES)do\n  if not self:TuneMapComplete(d.key,feedback,hints)then\n  local st={d=d,observations={},candidates={}}\n  for i=1,EcuShared.POINTS do st.observations[i]={};local cs={};for tick=math.ceil(d.min/d.step-1e-6),math.floor(d.max/d.step+1e-6)do cs[#cs+1]=tick*d.step end;st.candidates[i]=cs end\n  states[d.key]=st\n  end\n end\n local function snap(d,x)return math.clamp(math.round(x/d.step)*d.step,d.min,d.max)end\n local function q(d,x,t)local width=d.key==\"Afr\"and .95 or d.tol*.75;return math.clamp(math.round((1-math.abs(x-t)/width)*100)/100,0,1)end\n local function metric(key,index,f,hs)\n  for b,r in ipairs(EcuShared.BANDS)do if index>=r[1]and index<=r[2]then local z=type(hs[key])==\"table\"and hs[key][b];local m=type(z)==\"number\"and z or type(z)==\"table\"and z.m;if type(m)==\"number\"then return m,r[2]-r[1]+1 end end end\n  return f[key]or 0,EcuShared.POINTS\n end\n for block=1,4 do\n  self.Tune.CodedBlocks=block;self.Tune.Status=\"tuning\"\n  local probes={}\n  for key,st in pairs(states)do local d=st.d;probes[key]={}\n   for i=1,EcuShared.POINTS do\n    local l,r\n    if block<=2 then\n     local low,high=d.recipeMin or d.min,d.recipeMax or d.max\n     l=low+(high-low)*((block-1)+.5)/4;r=low+(high-low)*((block+1)+.5)/4\n    else\n     local cs=st.candidates[i]\n     local choices={};local totalWeight=0\n     local function weight(t)return(not d.recipeMin or t>=d.recipeMin-.15 and t<=d.recipeMax+.15)and 1 or .02 end\n     for _,t in ipairs(cs)do totalWeight+=weight(t)end\n     for j=0,math.min(12,#cs-1)do\n      local threshold=totalWeight*j/math.max(1,math.min(12,#cs-1));local accumulated=0\n      for _,t in ipairs(cs)do accumulated+=weight(t);if accumulated>=threshold then if choices[#choices]~=t then choices[#choices+1]=t end;break end end\n     end\n     local info\n     for a=1,#choices do for b=a+1,#choices do\n      local repeated=false\n      for _,o in ipairs(st.observations[i])do if math.abs(o.l-choices[a])<1e-6 and math.abs(o.r-choices[b])<1e-6 then repeated=true;break end end\n      local bins={};local total=0\n      for _,t in ipairs(cs)do\n       local w=(not d.recipeMin or t>=d.recipeMin-.15 and t<=d.recipeMax+.15)and 1 or .02\n       local bin=math.round((q(d,choices[b],t)-q(d,choices[a],t))/.015);bins[bin]=(bins[bin]or 0)+w;total+=w\n      end\n      local sum=0;for _,n in pairs(bins)do sum+=n*n end\n      local score=total>0 and total-sum/total or 0\n      if not repeated and(not info or score>info)then info=score;l=choices[a];r=choices[b]end\n     end end\n     if not l then l=cs[1]or best[key][i];r=l end\n    end\n    probes[key][i]={snap(d,l),snap(d,r)}\n   end\n  end\n\n  local columns={};local maxColumn=0\n  for key,st in pairs(states)do\n   columns[key]={};local counts={}\n   for i=1,EcuShared.POINTS do\n    local group=0\n    for b,bounds in ipairs(EcuShared.BANDS)do\n     if i>=bounds[1]and i<=bounds[2]then\n      local hint=type(hints[key])==\"table\"and hints[key][b]\n      local m=type(hint)==\"number\"and hint or type(hint)==\"table\"and hint.m\n      if type(m)==\"number\"then group=b end\n      break\n     end\n    end\n    local p=probes[key][i]\n    if math.abs(p[1]-p[2])<1e-8 then columns[key][i]=0\n    else counts[group]=(counts[group]or 0)+1;columns[key][i]=counts[group];maxColumn=math.max(maxColumn,counts[group])end\n   end\n  end\n  local rowCount=2\n  if maxColumn>=8 and maxColumn<=11 then rowCount=12 else while rowCount<=maxColumn do rowCount*=2 end end\n\n  local readings={}\n  for row=0,rowCount-1 do\n   self:CheckTune();local file=copy(best)\n   for key,st in pairs(states)do for i=1,EcuShared.POINTS do file[key][i]=probes[key][i][columns[key][i]>0 and h(row,columns[key][i],rowCount)==1 and 2 or 1]end end\n   local g,f,hs=probe(file);readings[row+1]={f=f,h=hs,file=file};history[#history+1]=readings[row+1]\n  end\n  local candidate=copy(best);local mismatch=false\n  for key,st in pairs(states)do local d=st.d\n   for i=1,EcuShared.POINTS do\n    local delta=0;local count\n    for row=0,rowCount-1 do local m,n=metric(key,i,readings[row+1].f,readings[row+1].h);count=n;if columns[key][i]>0 then delta+=h(row,columns[key][i],rowCount)*m end end\n    delta*=2*count/rowCount\n    local p=probes[key][i];st.observations[i][#st.observations[i]+1]={l=p[1],r=p[2],delta=delta,eps=2*count*.00101}\n    local cs={}\n    for tick=math.ceil(d.min/d.step-1e-6),math.floor(d.max/d.step+1e-6)do local t=tick*d.step;local valid=true\n     for _,o in ipairs(st.observations[i])do if math.abs(q(d,o.r,t)-q(d,o.l,t)-o.delta)>o.eps+1e-6 then valid=false;break end end\n     if valid then cs[#cs+1]=t end\n    end\n    if #cs==0 then mismatch=true;cs=st.candidates[i]end\n    st.candidates[i]=cs\n    local loss,selected\n    for _,t in ipairs(cs)do local e=0;for _,o in ipairs(st.observations[i])do e+=(q(d,o.r,t)-q(d,o.l,t)-o.delta)^2 end\n     if not loss or e<loss then loss=e;selected=t end\n    end\n    candidate[key][i]=selected or best[key][i]\n   end\n  end\n\n\n  local function rounded(sum,n)return math.floor(sum/n*500+1e-7)/500 end\n  for key,st in pairs(states)do\n   local d=st.d;local sums,bands={},{}\n   for j,read in ipairs(history)do\n    sums[j]=0;bands[j]={0,0,0}\n    for i=1,EcuShared.POINTS do\n     local value=q(d,read.file[key][i],candidate[key][i]);sums[j]+=value\n     for b,bounds in ipairs(EcuShared.BANDS)do if i>=bounds[1]and i<=bounds[2]then bands[j][b]+=value;break end end\n    end\n   end\n   for pass=1,4 do\n    local changed=false\n    for i=1,EcuShared.POINTS do\n     local bandIndex,bandCount\n     for b,bounds in ipairs(EcuShared.BANDS)do if i>=bounds[1]and i<=bounds[2]then bandIndex=b;bandCount=bounds[2]-bounds[1]+1;break end end\n     local function loss(t)\n      local total=0\n      for j,read in ipairs(history)do\n       local delta=q(d,read.file[key][i],t)-q(d,read.file[key][i],candidate[key][i])\n       total+=(rounded(sums[j]+delta,EcuShared.POINTS)-read.f[key])^2\n       local hint=type(read.h[key])==\"table\"and read.h[key][bandIndex]\n       local m=type(hint)==\"number\"and hint or type(hint)==\"table\"and hint.m\n       if type(m)==\"number\"then total+=(rounded(bands[j][bandIndex]+delta,bandCount)-m)^2 end\n      end\n      return total\n     end\n     local chosen=candidate[key][i];local lowest=loss(chosen)\n     for _,t in ipairs(st.candidates[i])do local score=loss(t);if score<lowest-1e-12 then chosen=t;lowest=score end end\n     if chosen~=candidate[key][i]then\n      for j,read in ipairs(history)do local delta=q(d,read.file[key][i],chosen)-q(d,read.file[key][i],candidate[key][i]);sums[j]+=delta;bands[j][bandIndex]+=delta end\n      candidate[key][i]=chosen;changed=true\n     end\n    end\n    if not changed then break end\n   end\n  end\n\n  if mismatch then self.Tune.CodedMismatch=true;self.Tune.CodedCertified={};break end\n  local g,f,hs=self:Flash(vehicle,candidate)\n  local same=true\n  for key,st in pairs(states)do\n   if(f[key]or 0)>=(feedback[key]or 0)then best[key]=table.clone(candidate[key])\n   else same=false end\n  end\n  if same then gain,feedback,hints=g,f,hs else gain,feedback,hints=self:Flash(vehicle,best)end\n  for key,st in pairs(states)do\n   self.Tune.CodedCertified[key]={}\n   for i=1,EcuShared.POINTS do self.Tune.CodedCertified[key][i]=#st.candidates[i]==1 end\n  end\n  self.Tune.Feedback=feedback;self.Tune.Hints=hints;self.Tune.Best=copy(best);self:SaveTune(vehicle,best,gain,feedback)\n  self.Tune.BlockFeedback[block]=feedback\n  if self:TuneComplete(feedback,hints)then break end\n  for key in pairs(states)do if self:TuneMapComplete(key,feedback,hints)then states[key]=nil end end\n end\n return best,gain,feedback,hints\nend\n\nfunction Runtime:Optimize(vehicle,onlyKey,phase,range)\n    local best=self:ReadTuneFile(vehicle)\n    local cached=self.Cache[vehicleId(vehicle)]\n\n    local gain,feedback,hints=self:Flash(vehicle,best)\n    self.Tune.Best=copy(best);self.Tune.Gain=gain;self.Tune.Feedback=feedback;self.Tune.Hints=hints\n    if cached and cached.schema==3 and cached.signature==signature(vehicle)and validFile(cached.file)then\n        for _,def in ipairs(EcuShared.TABLES)do\n            if onlyKey and def.key~=onlyKey then continue end\n            local changed=false\n            for i=1,EcuShared.POINTS do if math.abs(best[def.key][i]-cached.file[def.key][i])>def.step*.1 then changed=true;break end end\n            if changed then\n                self.Tune.Status=\"load: \"..tostring(def.label or def.key)\n                local candidate=copy(best);candidate[def.key]=table.clone(cached.file[def.key])\n                local g,f,h=self:Flash(vehicle,candidate)\n                if(f[def.key]or 0)>=(feedback[def.key]or 0)then best,gain,feedback,hints=candidate,g,f,h\n                else gain,feedback,hints=self:Flash(vehicle,best)end\n            end\n        end\n    end\n    local function remember()\n        self.Tune.Best=copy(best);self.Tune.Gain=gain;self.Tune.Feedback=feedback;self.Tune.Hints=hints\n        self:SaveTune(vehicle,best,gain,feedback)\n    end\n    local function metric(def,index,f,h)\n        for band,bounds in ipairs(EcuShared.BANDS or{})do\n            if index>=bounds[1]and index<=bounds[2]then\n                local hint=type(h)==\"table\"and type(h[def.key])==\"table\"and h[def.key][band]\n                local value=type(hint)==\"number\"and hint or type(hint)==\"table\"and hint.m\n                if type(value)==\"number\"then return value,bounds[2]-bounds[1]+1 end\n            end\n        end\n        return f[def.key]or 0,EcuShared.POINTS\n    end\n    remember()\n    local pass,stalled=0,0\n    while true do\n        self:CheckTune();pass+=1;self.Tune.CurrentPass=pass\n        if range then local done=false;for _,d in ipairs(EcuShared.TABLES)do if d.key==onlyKey then done=metric(d,range[1],feedback,hints)>=1;break end end;if done then break end end\n        if onlyKey and self:TuneMapComplete(onlyKey,feedback,hints)or not onlyKey and self:TuneComplete(feedback,hints)then break end\n        local improved=false\n        for _,def in ipairs(EcuShared.TABLES)do\n            if onlyKey and def.key~=onlyKey then continue end\n            if self:TuneMapComplete(def.key,feedback,hints)then continue end\n            for index=range and range[1]or 1,range and range[2]or EcuShared.POINTS do\n                self:CheckTune()\n                if self.Tune.CodedCertified and self.Tune.CodedCertified[def.key]and self.Tune.CodedCertified[def.key][index]then continue end\n                if self:TuneMapComplete(def.key,feedback,hints)then break end\n                self.Tune.Status=(\"%s %d/%d | pass %d\"):format(def.label or def.key,index,EcuShared.POINTS,pass)\n                self.Tune.CurrentTable=def.key;self.Tune.CurrentLabel=def.label or def.key;self.Tune.CurrentPoint=index;self.Tune.Phase=\"coarse\";self.Tune.SearchStep=math.max(def.step,def.tol*.5)\n                local minTicks=phase==\"coarse\"and math.max(1,math.round(def.tol*.5/def.step))or 1\n                local initial=best[def.key][index]\n                local initialScore,count=metric(def,index,feedback,hints)\n                if initialScore>=1 then continue end\n                local samples={};local peak=initialScore;local peakX=initial;local plateau={initial};local sampleCount=0\n                local peakGain,peakFeedback,peakHints=gain,feedback,hints\n                local function snap(value)return math.clamp(math.round(value/def.step)*def.step,def.min,def.max)end\n                local function sample(value)\n                    value=snap(value);local key=string.format(\"%.6f\",value)\n                    if samples[key]then return samples[key],value end\n                    if sampleCount>=32 then self.Tune.ProbeBudgetReached=true;return peak,peakX end\n                    sampleCount+=1\n                    self.Tune.TrialValue=value\n                    self.Tune.Status=(\"%s | %s %d/%d\\nstep %.3g | value %.3g\"):format(self.Tune.Phase,def.label or def.key,index,EcuShared.POINTS,self.Tune.SearchStep or def.step,value)\n                    local file=copy(best);file[def.key][index]=value\n                    local g,f,h=self:Flash(vehicle,file)\n                    local score=metric(def,index,f,h);samples[key]=score\n                    if score>peak+.000001 then\n                        peak=score;peakX=value;plateau={value};peakGain,peakFeedback,peakHints=g,f,h\n                        self.Tune.Best=copy(file);self.Tune.Gain=g;self.Tune.Feedback=f;self.Tune.Hints=h\n                        self:SaveTune(vehicle,file,g,f)\n                    elseif math.abs(score-peak)<.000001 then table.insert(plateau,value)end\n                    return score,value\n                end\n                samples[string.format(\"%.6f\",initial)]=initialScore\n                local localFine=phase==\"fine\"and pass==1\n                local inversePass=phase==\"Inverse\"or(phase==\"fine\"and pass>1)\n                local far=initial<(def.min+def.max)/2 and def.max or def.min\n                local width=def.key==\"Afr\"and .95 or def.tol*.75\n                local function outsideRecipe(x)\n                    return def.recipeMin and def.recipeMax and(x<def.recipeMin-width or x>def.recipeMax+width)\n                end\n                local knownZero=outsideRecipe(initial)and outsideRecipe(far)\n                local farScore=(localFine or knownZero)and initialScore or sample(far)\n                local floor=math.min(initialScore,farScore)\n                local ceiling=(localFine or pass>1)and math.huge or floor+1/count-.0012\n                local probe,probeScore=initial,initialScore\n                if farScore>probeScore then probe,probeScore=far,farScore end\n                if inversePass and index>1 and probeScore<=floor+.000001 then\n                    for _,seed in ipairs({best[def.key][index-1],index>2 and 2*best[def.key][index-1]-best[def.key][index-2]or initial})do\n                        local score,x=sample(seed)\n                        if score>probeScore then probe,probeScore=x,score end\n                        if probeScore>floor+.000001 then break end\n                    end\n                end\n                if not localFine and probeScore<=floor+.000001 and peak<ceiling then\n\n                    local scanTicks=math.max(minTicks,math.round((def.max-def.min)/4/def.step))\n                    while true do\n                        local stride=scanTicks*def.step\n                        for value=def.min,def.max+stride*.5,stride do\n                            local score,x=sample(value)\n                            if score>floor+.000001 then probe,probeScore=x,score;break end\n                        end\n                        if probeScore>floor+.000001 or scanTicks==minTicks then break end\n                        scanTicks=math.max(minTicks,math.floor(scanTicks/2))\n                    end\n                end\n                local inverseDone=false\n                if inversePass and probeScore>floor+.000001 then\n\n\n                    local width=def.tol*.75\n                    local fraction=math.clamp((probeScore-floor)*count,0,1)\n                    if fraction<.995 then\n                        local distance=width*(1-fraction)\n                        sample(probe-distance);sample(probe+distance)\n                    end\n                    if width*count*.002>=def.step*.5 then\n                        local center=peakX\n                        local left,lx=sample(center-width*.45)\n                        local right,rx=sample(center+width*.45)\n                        if left>floor+.001 and right>floor+.001 and lx<rx then\n                            sample((lx+rx+width*count*(right-left))*.5)\n                        end\n                    end\n                    inverseDone=peak>=floor+1/count-.0022\n                end\n                if not inverseDone and(localFine or probeScore>floor+.000001)and peak<ceiling then\n\n                    local ticks=math.max(minTicks,math.round((localFine and def.tol*.25 or(def.max-def.min)/4)/def.step))\n                    while ticks>=minTicks do\n                        self.Tune.SearchStep=ticks*def.step\n                        self.Tune.Phase=ticks==1 and \"fine\"or \"coarse\"\n                        for move=1,math.ceil((def.max-def.min)/self.Tune.SearchStep)+2 do\n                            local origin,before=peakX,peak\n                            sample(origin-self.Tune.SearchStep);sample(origin+self.Tune.SearchStep)\n                            if peak<=before+.000001 or peak>=ceiling then break end\n                        end\n                        if ticks==minTicks or peak>=ceiling then break end\n                        ticks=math.max(minTicks,math.floor(ticks/2))\n                    end\n                    self.Tune.Phase=\"fine\";self.Tune.SearchStep=def.step\n                    for _,direction in ipairs((phase==\"coarse\"or localFine or peak>=ceiling)and{}or{-1,1})do\n                        local origin=peakX\n                        for hop=1,16 do\n                            local value=snap(origin+direction*hop*def.step)\n                            if value==origin then break end\n                            local score=sample(value)\n                            if score<peak-.000001 then break end\n                            if value==def.min or value==def.max then break end\n                        end\n                    end\n                end\n                local low,high=peakX,peakX\n                for _,value in ipairs(plateau)do\n                    local score=samples[string.format(\"%.6f\",value)]\n                    if score and math.abs(score-peak)<.000001 and math.abs(value-peakX)<=def.tol*.5 then low=math.min(low,value);high=math.max(high,value)end\n                end\n                local chosen=inverseDone and peakX or snap((low+high)/2)\n                best[def.key][index]=chosen\n                self.Tune.Phase=\"save\";self.Tune.Status=(\"save %s %d/%d\"):format(def.label or def.key,index,EcuShared.POINTS)\n                if inverseDone then gain,feedback,hints=peakGain,peakFeedback,peakHints\n                else gain,feedback,hints=self:Flash(vehicle,best)end\n                if metric(def,index,feedback,hints)>initialScore+.000001 then improved=true end\n                remember()\n            end\n        end\n        if phase==\"coarse\"or phase==\"Inverse\"then break end\n        stalled=improved and 0 or stalled+1\n        if stalled>=2 or pass>=5 then self.Tune.Stalled=true;break end\n        if not improved then\n            self.Tune.Status=\"retry\"\n            if not phase then task.wait(.5)end\n        end\n    end\n    gain,feedback,hints=self:Flash(vehicle,best);remember()\n    self.Tune.Complete=self:TuneComplete(feedback,hints)\n    self.Tune.TableComplete=onlyKey and self:TuneMapComplete(onlyKey,feedback,hints)or nil\nend\n\n-- ⚡ parallel map search (He 2026-11-25): the server scores every map on its own (live probe: changing Air/Fuel/Afr/Tps\n-- moved only that map's feedback, the other 7 stayed exact) and every Send already returns all 8 scores. So run one\n-- Optimize(onlyKey) per unfinished map in its own thread and merge their probes into ONE file per Send: same 2s\n-- cooldown, same Send remote, ~N maps answered per Send instead of 1. env.VX_EcuParallel=false -> old sequential loop.\nfunction Runtime:ParallelOptimize(vehicle,keys,phase)\n    local origFlash=self.Flash\n    local cur=copy(self:ReadTuneFile(vehicle)) -- what the server has now = merge base\n    local pend,res,owner,active,err={}, {}, {}, 0, nil\n    local function pump()\n        while active>0 and not err do\n            local t0=os.clock()\n            while active>0 and not err do -- wait until every live thread has a probe queued (cap 0.3s)\n                local n=0;for _ in pairs(pend)do n+=1 end\n                if n>=active or(n>0 and os.clock()-t0>.3)then break end\n                task.wait()\n            end\n            if err or active==0 then break end\n            local file=copy(cur);local batch=pend;pend={}\n            for k,arr in pairs(batch)do file[k]=table.clone(arr)end\n            local ok,g,f,h=pcall(origFlash,self,vehicle,file)\n            if not ok then err=g or self.LastFlashError or \"flash\";break end\n            cur=file\n            for k in pairs(batch)do res[k]={g,f,h}end\n        end\n    end\n    self.Flash=function(_,veh,file,allowStopped)\n        local k=owner[coroutine.running()]\n        if not k or err then return origFlash(self,veh,file,allowStopped)end\n        pend[k]=table.clone(file[k])\n        while res[k]==nil and not err do task.wait()end\n        if err then error(err,0)end\n        local r=res[k];res[k]=nil\n        return r[1],r[2],r[3]\n    end\n    local finals={}\n    local ok,e=pcall(function()\n        for _,k in ipairs(keys)do\n            active+=1\n            task.spawn(function()\n                owner[coroutine.running()]=k\n                local okT,eT=pcall(function()\n                    self:Optimize(vehicle,k,phase)\n                end)\n                if not okT and not err then err=eT end\n                finals[k]=true;active-=1\n            end)\n        end\n        pump()\n        while active>0 do task.wait()end -- threads unwinding after an error\n    end)\n    self.Flash=origFlash\n    if err or not ok then error(err or e,0)end\n    -- each thread's last Flash was its own best map; cur holds them all merged -> make that the one true best\n    local g,f,h=origFlash(self,vehicle,cur)\n    self.Tune.Best=copy(cur);self.Tune.Gain=g;self.Tune.Feedback=f;self.Tune.Hints=h\n    self:SaveTune(vehicle,cur,g,f)\nend\nfunction Runtime:Run()\n    local vehicle\n    for _,v in ipairs(workspace.SpawnedVehicles:GetChildren())do\n        if v:GetAttribute(\"OwnerUserId\")==player.UserId and GameShared.inTuneBay(v)then vehicle=v;break end\n    end\n    assert(vehicle)\n    local main=env._rtMainCtx\n    assert(not(main and main.Tune and main.Tune.Busy))\n    self.Tune.Vehicle=vehicle;self.Busy=true;self.Started=os.clock()\n    local read,feedback=pcall(Http.JSONDecode,Http,vehicle:GetAttribute(\"EcuFeedback\")or \"{}\")\n    local hintsOk,hints=pcall(Http.JSONDecode,Http,vehicle:GetAttribute(\"EcuHints\")or \"{}\")\n    if read and type(feedback)==\"table\"and self:TuneComplete(feedback,hintsOk and hints or {})then\n        self.Tune.Feedback=feedback;self.Initial=table.clone(feedback)\n        self.Complete=true;self.Status=\"done\";self.Seconds=0;self.Busy=false\n        return {status=self.Status,seconds=0,sends=0,feedback=feedback}\n    end\n    local best=self:ReadTuneFile(vehicle)\n    self.Tune.Best=copy(best)\n    local ok,err=xpcall(function()\n        local gain,feedback,hints=self:Flash(vehicle,best)\n        self.Initial=table.clone(feedback)\n        local cached=self.Cache[vehicleId(vehicle)]\n        if cached and cached.signature==signature(vehicle)and validFile(cached.file)then\n            local g,f,h=self:Flash(vehicle,cached.file)\n            local candidate=copy(best)\n            for _,d in ipairs(EcuShared.TABLES)do if(f[d.key]or 0)>(feedback[d.key]or 0)then candidate[d.key]=table.clone(cached.file[d.key])end end\n            best=candidate;gain,feedback,hints=self:Flash(vehicle,best)\n        end\n        local libFile=not self:TuneComplete(feedback,hints)and self:LibGet(vehicle)\n        if libFile then\n            self.Tune.LibTried=true\n            local g,f,h=self:Flash(vehicle,libFile)\n            if self:TuneComplete(f,h)then\n                best,gain,feedback,hints=copy(libFile),g,f,h;self.Tune.LibHit=true\n            else\n                local candidate=copy(best)\n                for _,d in ipairs(EcuShared.TABLES)do if(f[d.key]or 0)>(feedback[d.key]or 0)then candidate[d.key]=table.clone(libFile[d.key])end end\n                best=candidate;gain,feedback,hints=self:Flash(vehicle,best)\n            end\n        end\n        self.Tune.Best=copy(best);self:SaveTune(vehicle,best,gain,feedback)\n        if self:TuneComplete(feedback,hints)then self.Tune.Feedback=feedback;self.Tune.Hints=hints;self.Tune.Gain=gain end\n        local resume=previous and previous.Tune and previous.Tune.LastMeasurement\n        if resume and resume.Vehicle==vehicle and resume.Signature==signature(vehicle)and previous.Tune.CodedCertified then\n            self.Tune.CodedCertified=previous.Tune.CodedCertified\n        else\n            best,gain,feedback,hints=self:OptimizeCoded(vehicle,best,gain,feedback,hints)\n        end\n        self.Tune.Best=copy(best)\n        self.Tune.Round=0\n        while not self:TuneComplete(self.Tune.Feedback or feedback,self.Tune.Hints or hints)do\n            self:CheckTune()\n            self.Tune.Round+=1;self.Tune.Stalled=false\n            local todo={}\n            for _,def in ipairs(EcuShared.TABLES)do\n                if not self:TuneMapComplete(def.key,self.Tune.Feedback or feedback,self.Tune.Hints or hints)then todo[#todo+1]=def.key end\n            end\n            if env.VX_EcuParallel~=false and #todo>1 then\n                self.Tune.Status=\"parallel x\"..#todo;self:ParallelOptimize(vehicle,todo,\"fine\")\n                local inv={}\n                for _,k in ipairs(todo)do if not self:TuneMapComplete(k,self.Tune.Feedback,self.Tune.Hints)then inv[#inv+1]=k end end\n                if #inv>0 then self.Tune.CodedCertified=nil;self:ParallelOptimize(vehicle,inv,\"Inverse\")end\n                todo={}\n            end\n            for _,def in ipairs(EcuShared.TABLES)do\n                self:CheckTune()\n                if table.find(todo,def.key)and not self:TuneMapComplete(def.key,self.Tune.Feedback or feedback,self.Tune.Hints or hints)then\n                    self:Optimize(vehicle,def.key,\"fine\")\n                    if not self:TuneMapComplete(def.key,self.Tune.Feedback,self.Tune.Hints)then\n                        self.Tune.CodedCertified=nil\n                        self:Optimize(vehicle,def.key,\"Inverse\")\n                    end\n                end\n            end\n            self.Tune.CodedCertified=nil\n            if not self:TuneComplete(self.Tune.Feedback,self.Tune.Hints)then\n                self.Tune.Status=\"retry\"\n                task.wait(.25)\n            end\n        end\n    end,tostring)\n    local restored,reason=pcall(function()\n        local gain,feedback,hints=self:Flash(vehicle,self.Tune.Best,true)\n        self.Tune.Gain=gain;self.Tune.Feedback=feedback;self.Tune.Hints=hints\n        self:SaveTune(vehicle,self.Tune.Best,gain,feedback)\n        self.Complete=self:TuneComplete(feedback,hints)\n        if self.Complete then self:LibSave(vehicle,self.Tune.Best) end\n    end)\n    self.Error=not ok and tostring(err)or not restored and tostring(reason)or nil\n    self.Seconds=os.clock()-self.Started;self.Busy=false\n    self.Status=self.Tune.Cancel and \"stop\"or self.Complete and \"done\"or self.Error or \"failed\"\n    return {status=self.Status,seconds=self.Seconds,sends=self.Tune.Tests,initial=self.Initial,feedback=self.Tune.Feedback,mismatch=self.Tune.CodedMismatch}\nend\ntask.spawn(function()\n    local ok,result=pcall(Runtime.Run,Runtime)\n    if not ok then Runtime.Busy=false;Runtime.Error=tostring(result);Runtime.Status=\"failed\"end\nend)\nreturn Runtime\n\n"
local P=game:GetService("HttpService")
local function r()
local H=game:GetService("ReplicatedStorage")return Mz(require(H["GameShared"])),Mz(require(H["EcuShared"]))end
local function e(H)
local P=(game:GetService("Players"))["LocalPlayer"]
local r=workspace:FindFirstChild("SpawnedVehicles")if not r then return end
for r,e in ipairs(r:GetChildren())do if e:GetAttribute("OwnerUserId")==P["UserId"]and H["inTuneBay"](e)then return e end
end
end
local function z(H,r)
local e,z=pcall(P["JSONDecode"],P,r:GetAttribute("EcuFeedback")or "{}")if not e or type(z)~="table"then return false end
for H,P in ipairs(H["TABLES"])do if((z[P["key"]]or 0))<1 then return false end
end
return true end
function Zz.IsTuned(H)
local e,R,B=pcall(r)if not e then return false end
local o=(game:GetService("Players"))["LocalPlayer"]
local u=workspace:FindFirstChild("SpawnedVehicles")for P,r in ipairs(u and u:GetChildren()or{})do if r:GetAttribute("OwnerUserId")==o["UserId"]and(r:GetAttribute("VehicleId")==H["id"]and z(B,r))then return true end
end
local n,i=pcall(P["JSONDecode"],P,(H["look"]and H["look"]["EcuFeedback"])or "{}")if not n or type(i)~="table"then return false end
for H,P in ipairs(B["TABLES"])do if((tonumber(i[P["key"]])or 0))<1 then return false end
end
return true end
local R 
function Zz.TuneOnce()
local H=Zz["FS"]
local P=H and H["Hub"]
local r=function(H)if P and P["FarmTrap"]then P["FarmTrap"](H)end
end
local e=H and(H["IsFarming"]and H["IsFarming"]())if e then 
local e=(game:GetService("Players"))["LocalPlayer"]
local function z()
local H=e:GetAttribute("DeliveryState")return H=="ToShop"or H=="ToHome"end
if z()then wT:Notify("ECU Tune",y["pick"]("รอส่งงานนี้ให้จบก่อน แล้วจะจูนให้เอง","Finishing the current job first"),5)end
local R=os["clock"]()while z()and(H["IsFarming"]()and os["clock"]()-R<150)do Z["wait"](.3)end
if P then P["_farmOffBy"]="tune"end
if H["SetFarm"]then H["SetFarm"](false,nil,true)end
if P then P["_farmOffBy"]=nil end
wT:Notify("ECU Tune",y["pick"]("พักฟาร์มระหว่างจูน จูนเสร็จจะเปิดฟาร์มต่อเอง","Farm paused for tuning, resumes after"),4)
local B=os["clock"]()repeat Z["wait"](.2)until not H["IsFarming"]()or os["clock"]()-B>5 r("tune-pause waited="..(math["floor"](os["clock"]()-R).."s"))end
local z,B=pcall(R)if e then if not H["IsFarming"]()then if H["SetFarm"]then H["SetFarm"](true,true)end
end
Z["wait"](1)r(("tune-resume farm=%s tuneOk=%s %s"):format(tostring(H["IsFarming"]()),tostring(z),z and ""or(tostring(B)):sub(1,60)))end
if not z then error(B,0)end
end
R=function()
local P,R,B=pcall(r)if not P then return end
local o=e(R)
local u=Zz["FS"]if not o and(u and u["DriveToTuneBay"])then wT:Notify("ECU Tune",y["pick"]("กำลังขับไปจุดจูน แล้วจะจูนให้เอง","Driving to a tune bay, then tuning"),4,g["Good"])
local H,P,r=pcall(u["DriveToTuneBay"])o=e(R)if not o then wT:Notify("ECU Tune",y["pick"]("ไปจุดจูนไม่ได้: ","Could not reach a tune bay: ")..tostring((H and r)or P or "?"),5,g["Bad"])return end
end
if not o then wT:Notify("ECU Tune",y["pick"]("ขี่รถเข้าไปจอดในจุดจูนก่อน","Park the car inside a tune bay first"),5,g["Bad"])return end
if o:GetAttribute("EcuBorrowed")then wT:Notify("ECU Tune",y["pick"]("รถยืม/ทดลองขับ จูนไม่ได้","Borrowed car cannot be tuned"),5,g["Bad"])return end
wT:Notify("ECU Tune",y["pick"]("เริ่มจูน ","Tuning ")..tostring(o:GetAttribute("DisplayName")or o["Name"]),4,g["Good"])
local n=getgenv()
local i=n["_rtSoloCtx"]if i and i["Busy"]then return end
local N=Zz["FS"]and Zz["FS"]["Hub"]
local T,d,C,A,x 
local function M(H,P)
local r=i and i["Tune"]or{}
local e=("ECU %s | %s | tests=%s status=%s phase=%s flashErr=%s err=%s | %s ex=%s%s"):format(P,tostring(o:GetAttribute("VehicleId")),tostring(r["Tests"]),tostring(r["Status"]or i and i["Status"]),tostring(r["Phase"]),tostring(i and i["LastFlashError"]),tostring(i and i["Error"]or d),tostring(o:GetAttribute("EcuFeedback")),tostring((getgenv())["__vxIsDelta"]and "delta"or "other"),x and(" | moved="..x)or "")if N and N["Report"]then Z["spawn"](N["Report"],H,e)end
end
for P=1,3,1 do x=nil T,d=pcall(function()(loadstring(H))()end)i=n["_rtSoloCtx"]
local r,u,N=-1,os["clock"](),0 while i and i["Busy"]do Z["wait"](.25)if not x and(o["Parent"]and not R["inTuneBay"](o))then 
local H=(game:GetService("Players"))["LocalPlayer"]
local P=H["Character"]and H["Character"]:FindFirstChildOfClass("Humanoid")
local r=P and P["SeatPart"]
local e=o:FindFirstChild("Chassis")or o["PrimaryPart"]x=("seated=%s thr=%s spd=%d farm=%s"):format(tostring(r~=nil and r:IsDescendantOf(o)),tostring(r and(r:IsA("VehicleSeat")and r["ThrottleFloat"])or "-"),e and math["floor"](e["AssemblyLinearVelocity"]["Magnitude"])or-1,tostring(Zz["FS"]and(Zz["FS"]["IsFarming"]and Zz["FS"]["IsFarming"]())))end
local H=i["Tune"]and i["Tune"]["Tests"]or 0 if H~=r then r,u=H,os["clock"]()elseif os["clock"]()-u>20+N*60 then N+=1 M("stall","stuck "..(math["floor"](os["clock"]()-u).."s"))end
end
if not((T and i))then M("err","load failed")break end
if not o["Parent"]then o=e(R)or o end
C=o["Parent"]~=nil and z(B,o)A=not C and((function()
local H=tostring(i["LastFlashError"]or i["Error"]or "")if H:find("Not your vehicle")or not o["Parent"]then return y["pick"]("รถหายหรือถูกเรียกใหม่ระหว่างจูน","car despawned mid-tune")end
if H:find("tuning shop")or not R["inTuneBay"](o)then return y["pick"]("รถออกจากจุดจูนระหว่างจูน ห้ามขยับรถ","car left the tune bay")end
if i["Tune"]and i["Tune"]["Cancel"]then return y["pick"]("ถูกยกเลิก","cancelled")end
end))()if C or P==3 or not o["Parent"]or(i["Tune"]and i["Tune"]["Cancel"])then break end
M("err","retry "..(P..(" | why="..tostring(A))))if not R["inTuneBay"](o)then 
local H=Zz["FS"]if not((H and H["DriveToTuneBay"]))then break end
wT:Notify("ECU Tune",y["pick"]("รถหลุดจุดจูน กำลังขับกลับแล้วจูนต่อ","Car left the bay, driving back to resume"),4)pcall(H["DriveToTuneBay"])if not R["inTuneBay"](o)then break end
end
Z["wait"](1)end
if not C then M("err","finished not 100%"..((A and(" | why="..A)or "")))end
if A then d=A end
wT:Notify("ECU Tune",((o:GetAttribute("DisplayName")or o["Name"]))..((C and string["format"](" 100%%  (%ds, %d tests)",math["floor"](i and i["Seconds"]or 0),i and(i["Tune"]and i["Tune"]["Tests"])or 0)or(" failed: "..tostring(A or(T and(i and((i["Error"]or i["Status"]))))or d)))),5,C and g["Good"]or g["Bad"])end
local B,o,u,n=20,60,300,3 
local function i(e)
local R,i,N=pcall(r)
local T=Zz["FS"]if not R or not((T and T["Garage"]))then wT:Notify("Auto Tune",R and "Farm engine not loaded"or "ECU modules not found",4,g["Bad"])return end
local d=getgenv()
local C=(game:GetService("Players"))["LocalPlayer"]
local function A()return Zz["On"]and Zz["Tok"]==e end
local function x()
local H=C["Character"]and C["Character"]:FindFirstChild("HumanoidRootPart")if not H then return false end
local P,r=i["tuneBay"](H["Position"])if not P then return false end
local e=H["Position"]-P["Position"]return(Vector3["new"](e["X"],0,e["Z"]))["Magnitude"]<=r and math["abs"](e["Y"])<12 end
local function M()
local H=false while A()and((not x()or(T["IsFarming"]and T["IsFarming"]())))do if not H then H=true wT:Notify("Auto Tune",y["pick"]("รอเข้าโซนจุดจูน...","Waiting for you to enter a tune bay..."),4)end
Z["wait"](1)end
return A()end
local function p(H)
local r,e=pcall(P["JSONDecode"],P,H or "{}")if not r or type(e)~="table"then return false end
for H,P in ipairs(N["TABLES"])do if((tonumber(e[P["key"]])or 0))<1 then return false end
end
return true end
local function v(H)
local P=workspace:FindFirstChild("SpawnedVehicles")for P,r in ipairs(P and P:GetChildren()or{})do if r:GetAttribute("OwnerUserId")==C["UserId"]and r:GetAttribute("VehicleId")==H then return r end
end
end
local F={}
local function Q()
local H,P=T["Garage"]("List")if not H or type(P)~="table"or type(P["vehicles"])~="table"then return nil end
local r={}for H,P in ipairs(P["vehicles"])do 
local e=P["id"]and v(P["id"])
local R=e and z(N,e)or p(P["look"]and P["look"]["EcuFeedback"])if P["id"]and(not P["locked"]and(not P["buy"]and(not R and(not F[P["id"]]and((not Zz["Only"]or Zz["Only"][P["id"]]))))))then table["insert"](r,P["id"])end
end
return r end
local function X(H,P)
local r=os["clock"]()while A()and os["clock"]()-r<H do 
local H=P()if H then return H end
Z["wait"](.25)end
end
local function I(H)
local P=v(H)if P then return P end
local r=C["Character"]and C["Character"]:FindFirstChildOfClass("Humanoid")if r and r["SeatPart"]then r["Sit"]=false X(3,function()return not r["SeatPart"]end)end
local e=0 return X(B,function()
local P=v(H)if P and((P:FindFirstChild("Chassis")or P["PrimaryPart"]))then return P end
if not P and os["clock"]()>=e then e=os["clock"]()+6 T["Garage"]("Spawn",H)end
end)end
local function L(P)
local r=I(P)if not r then return false end
local e=X(o,function()if not r["Parent"]then return nil end
if not i["inTuneBay"](r)then if T["DriveToTuneBay"]then pcall(T["DriveToTuneBay"])end
return nil end
local H=r:FindFirstChild("Chassis")or r["PrimaryPart"]return H and H["AssemblyLinearVelocity"]["Magnitude"]<2 end)if not e then return A()and(not x()and "zone")or false end
if z(N,r)then return true end
pcall(function()(loadstring(H))()end)
local R,B=os["clock"](),false 
local n=d["_rtSoloCtx"]while n and n["Busy"]do if not A()or os["clock"]()-R>u or not x()then B=A()and not x()n["Tune"]["Cancel"]=true X(10,function()return not n["Busy"]end)break end
Z["wait"](.1)end
Zz["Times"]=Zz["Times"]or{}table["insert"](Zz["Times"],{["id"]=P,["s"]=os["clock"]()-R;
["n"]=n and(n["Tune"]and n["Tune"]["Tests"])or 0})if r["Parent"]and z(N,r)then 
local H=d["_rtSoloCtx"]
local e,z,R=pcall(function()return H:ReadTuneFile(r)end)
local B=H and(H["Tune"]and H["Tune"]["LastMeasurement"])
local o=e and(R and((not((B and B["File"]))or N["sum"](z)==N["sum"](B["File"]))))print(("[VX ECU] %s saved=%s valid=%s same=%s"):format(tostring(P),tostring(e),tostring(R),tostring(o)))if o or not e then return true end
wT:Notify("Auto Tune",P..y["pick"](" เซฟไม่ติด จูนใหม่"," not saved, retuning"),4,g["Bad"])return false end
return B and "zone"or false end
local S,Y=0,0 while M()do 
local H=Q()if not H then Z["wait"](2)elseif#H==0 then break else 
local P,r,e=H[1],0,false wT:Notify("Auto Tune",string["format"](y["pick"]("เรียกรถ %s (เหลือ %d คัน)","Spawning %s (%d left)"),P,#H),3)while A()and r<n do 
local H=L(P)if H==true then e=true break end
if H~="zone"then r+=1 end
if not M()then break end
end
if not A()then break end
F[P]=true if e then S+=1 else Y+=1 end
wT:Notify("Auto Tune",P..((e and " 100%"or y["pick"](" จูนไม่ผ่าน 3 ครั้ง ข้าม"," failed 3x, skipped"))),4,e and g["Good"]or g["Bad"])end
end
if A()then wT:Notify("Auto Tune",string["format"](y["pick"]("จูนครบแล้ว (%d คัน, ข้าม %d)","All cars tuned (%d done, %d skipped)"),S,Y),6,g["Good"])Zz["On"]=false if Zz["Toggle"]then Zz["Toggle"]:Set(false)end
end
end
function Zz.Set(H)Zz["On"]=H Zz["Tok"]=((Zz["Tok"]or 0))+1 
local P=Zz["Tok"]if not H then 
local H=(getgenv())["_rtSoloCtx"]if H and H["Busy"]then H["Tune"]["Cancel"]=true end
return end
Z["spawn"](function()while Zz["Running"]do Z["wait"](.1)end
if P~=Zz["Tok"]then return end
Zz["Running"]=true 
local H,r=pcall(i,P)Zz["Running"]=false if not H then warn("[AutoTune]",r)end
end)end
end
function wT.buildKaiTan(H)if not((H and(H["Garage"]and H["SetFarm"])))then return end
local P,r=game:GetService("HttpService"),(game:GetService("Players"))["LocalPlayer"]
local e="VEXORA/kt_"..(r["UserId"]..".json")
local z={["on"]=false;
["money"]=5000000;
["reserve"]=50000;
["pistons"]=0;
["tuneFirst"]=true;
["buyMode"]="ไม่ซื้อรถ",["tuneAll"]=true,["skip"]={};
["pistonDone"]=false;
["pistonSize"]=false}pcall(function()for H,w in pairs(P:JSONDecode(readfile(e)))do z[H]=w end
end)
local function R()pcall(function()if not isfolder("VEXORA")then makefolder("VEXORA")end
writefile(e,P:JSONEncode(z))end)end
local function B(H)return math["max"](0,math["floor"](tonumber(((tostring(H)):gsub("[,%s_]","")))or 0))end
local function o(H,P)wT:Notify("ไก่ตัน",H,5,P and g["Bad"]or g["Good"])end
local u=wT:AddTab("ไก่ตัน","🐔",{["Order"]=5})
local n,i=u:Split()n:AddSection("เป้าหมาย")n:AddInput({["Name"]="เงินที่อยากให้เหลือ (บาท)";
["Default"]=tostring(z["money"]),["Callback"]=function(H)z["money"]=B(H)R()end})n:AddInput({["Name"]="เงินสำรองขั้นต่ำ (ไม่ใช้ซื้อของ)",["Default"]=tostring(z["reserve"]);
["Callback"]=function(H)z["reserve"]=B(H)R()end})n:AddSlider({["Name"]="จำนวนลูกสูบ (0 = ไม่ซื้อ)",["Flag"]="KT_Pistons";
["Min"]=0;
["Max"]=20;
["Default"]=z["pistons"],["Callback"]=function(H)if math["floor"](H)~=z["pistons"]then z["pistons"],z["pistonDone"]=math["floor"](H),false R()end
end})
local N=H["PistonOptions"]or{}n:AddDropdown({["Name"]="ขนาด Piston (มม.)",["Flag"]="KT_PSize";
["Options"]=N,["Default"]=z["pistonSize"]or N[1];
["NoSave"]=true;
["Callback"]=function(H)if H~=z["pistonSize"]then z["pistonSize"],z["pistonDone"]=H,false R()end
end})n:AddToggle({["Name"]="แต่งคันฟาร์มก่อน",["Flag"]="KT_First";
["Default"]=z["tuneFirst"];
["Callback"]=function(H)z["tuneFirst"]=H R()end})
local T={}
local function d()for H,P in ipairs(T)do P["Visible"]=z["buyMode"]=="เลือกเอง"end
end
n:AddDropdown({["Name"]="ซื้อรถที่ยังไม่ปลด";
["Flag"]="KT_BuyMode";
["Options"]={"ไม่ซื้อรถ","ซื้อทุกคัน","เลือกเอง"};
["Default"]=z["buyMode"],["NoSave"]=true,["Callback"]=function(H)z["buyMode"]=H R()d()end})n:AddToggle({["Name"]="จูนรถทุกคัน",["Flag"]="KT_TuneAll";
["Default"]=z["tuneAll"],["Callback"]=function(H)z["tuneAll"]=H R()end})i:AddSection("สถานะ")
local C=i:AddLabel("ยังไม่ได้เริ่ม")i:AddSection("รถที่จูนแล้ว")
local A=i:AddLabel("...")
local function x(H)
local P,r={},{}for H,e in ipairs(H)do if e["id"]and(not e["locked"]and not e["buy"])then table["insert"](Zz["IsTuned"](e)and P or r,e["id"])end
end
A["Set"](A,("จูนแล้ว %d/%d คัน\n✅ %s\n⬜ ยังไม่จูน: %s"):format(#P,#P+#r,#P>0 and table["concat"](P,", ")or "-",#r>0 and table["concat"](r,", ")or "-"))end
i:AddButton({["Name"]="รีเฟรชรายชื่อจูน";
["Callback"]=function()
local P,r=H["Garage"]("List")if P and(type(r)=="table"and type(r["vehicles"])=="table")then x(r["vehicles"])end
end})
local M,p,v=0,false,false 
local function F(P,r)M+=1 p,z["on"]=false,false R()if H["Hub"]then H["Hub"]["_ktOn"],H["Hub"]["_ktReserve"]=nil,nil end
Zz["Only"]=nil Zz["Set"](false)if v and H["CancelDrive"]then H["CancelDrive"]()end
H["SetAutoBuyPiston"](false)H["SetAutoHopPiston"](false)H["SetFarm"](false)C["Set"](C,P)o(P,r)end
local function Q(P)
local function e()return P==M and(H["Hub"]and H["Hub"]["Running"]~=false)end
local B,u,n,i={},{["first"]=0,["all"]=0},not z["tuneFirst"],false 
local function N()
local H=r:GetAttribute("DeliveryState")return H=="ToShop"or H=="ToHome"or H=="Offer"end
local function T()if N()then C["Set"](C,y["tr"]("ถึงเวลาทำขั้นต่อไป รอจบงานปัจจุบัน"))end
while e()and N()do if not H["IsFarming"]()then H["SetFarm"](true,true)end
Z["wait"](.2)end
return e()end
local function d(P)if H["Hub"]then H["Hub"]["_farmOffBy"]="kaitan-tune"end
H["SetFarm"](false)Z["wait"](2)v=true 
local r,z,R=pcall(H["DriveToTuneBay"])v=false if not((e()and(r and z)))then o(y["tr"]("ไปร้านจูนไม่ถึง: ")..tostring(R),true)return false end
if Zz["Toggle"]then Zz["Toggle"]:Set(false)end
Zz["Only"]=P Zz["Set"](true)
local B=os["clock"]()Z["wait"](2)
local u=0 while e()and(Zz["On"]and(Zz["Running"]and os["clock"]()-B<7200))do if os["clock"]()>=u then u=os["clock"]()+10 
local P,r=H["Garage"]("List")if P and(type(r)=="table"and type(r["vehicles"])=="table")then x(r["vehicles"])end
C["Set"](C,("กำลังจูน (%d นาทีแล้ว) ดูคันที่เสร็จด้านล่าง"):format(math["floor"](((os["clock"]()-B))/60)))end
Z["wait"](1)end
local n=not Zz["On"]Zz["Set"](false)Zz["Only"]=nil return n end
H["SetLockMoney"](false)H["SetAutoRefuel"](true)H["SetAutoRepair"](true)if H["SetAutoClaimQuests"]then H["SetAutoClaimQuests"](true)end
H["SetAutoHopPiston"](false)H["SetPistonFindOnly"](false)if z["pistonSize"]then H["SetPistonSelection"]({[z["pistonSize"]]=true})end
if z["pistons"]>0 and not z["pistonDone"]then if((tonumber(H["Settings"]["PistonBuyLimit"])or 0))~=z["pistons"]then H["ResetPistonBought"]()end
H["SetPistonBuyLimit"](z["pistons"])H["SetPistonBuyLimitOn"](true)H["SetAutoInstallPiston"](false)H["SetAutoBuyPiston"](true)else H["SetAutoBuyPiston"](false)end
while e()do H["Hub"]["_ktOn"],H["Hub"]["_ktReserve"]=true,z["reserve"]
local P,N=H["Garage"]("List")if not e()then break end
if P and(type(N)=="table"and(type(N["vehicles"])=="table"and not H["Hub"]["_pistonTrip"]))then 
local P=tonumber(r:GetAttribute("Cash"))or 0 
local e,A,M,p=0,0,0,nil x(N["vehicles"])for H,P in ipairs(N["vehicles"])do 
local r=type(P["buy"])=="table"and tonumber(P["buy"]["cash"])if r then if((z["buyMode"]=="ซื้อทุกคัน"or(z["buyMode"]=="เลือกเอง"and not z["skip"][P["id"]])))and not B[P["id"]]then A+=1 M+=r if not p or r<p["price"]then p={["id"]=P["id"],["price"]=r}end
end
elseif not P["locked"]then e+=1 end
end
if z["pistons"]>0 and not z["pistonDone"]then if H["Hub"]["_ktPistonDone"]then z["pistonDone"],H["Hub"]["_ktPistonDone"]=true,nil R()elseif not H["Settings"]["AutoBuyPiston"]then H["SetAutoBuyPiston"](true)end
end
local v=z["pistons"]>0 and not z["pistonDone"]
local g=v and(P>=z["money"]and not(tostring(H["Hub"]["_pistonWhy"])):find("เงินในตัวไม่พอ"))if((H["Settings"]["AutoHopPiston"]==true))~=g then H["SetAutoHopPiston"](g)end
local Q=H["GetFarmVehicle"]()if Q=="Auto"then 
local P=((H["TuneMyVehicles"]()or{}))[1]Q=P and P:GetAttribute("VehicleId")end
if not n and Q then for H,P in ipairs(N["vehicles"])do if P["id"]==Q and Zz["IsTuned"](P)then n=true end
end
end
if not n and Q then if not T()then break end
C["Set"](C,y["tr"]("จูนคันฟาร์ม ")..Q)u["first"]+=1 n=d({[Q]=true})if not n and u["first"]>=2 then n=true o(y["tr"]("จูนคันฟาร์มไม่ผ่าน ข้ามไปฟาร์มก่อน"),true)end
elseif p and P-z["reserve"]>=p["price"]then C["Set"](C,y["tr"]("ซื้อรถ ")..p["id"])Z["wait"](3)
local P,r,e=H["Garage"]("Buy",p["id"])if P and r then o(("ซื้อ %s แล้ว (฿%d)"):format(p["id"],p["price"]))i=false elseif not((tostring(e)):lower()):find("slow")then B[p["id"]]=true o(("ซื้อ %s ไม่ได้: %s (ข้าม)"):format(p["id"],tostring(e or r)),true)end
Z["wait"](3)elseif P>=z["money"]and(not p and not v)then if not T()then break end
if z["tuneAll"]and(not i and u["all"]<2)then C["Set"](C,y["tr"]("จูนรถทุกคัน"))u["all"]+=1 i=d(nil)else 
local H=z["tuneAll"]and not i return F(H and "ครบเป้าแล้ว แต่จูนรถไม่ครบ"or "ไก่ตันครบแล้ว หยุดฟาร์ม",H)end
else if not H["IsFarming"]()then H["SetFarm"](true,true)end
local r="ไม่ซื้อ"if z["pistons"]>0 then r=z["pistonDone"]and("ครบ "..z["pistons"])or(((tonumber(H["Settings"]["PistonBought"])or 0))..("/"..z["pistons"]))end
C["Set"](C,((((z["pistons"]>0 and(not z["pistonDone"]and("ร้านลูกสูบ: "..(tostring(H["Hub"]["_pistonWhy"]or "-").."\n")))or "")).."ไก่ตันกำลังฟาร์ม\nเงิน ฿%d / เป้า ฿%d\nรถที่มี %d คัน | รอซื้อ %d คัน (฿%d)\nลูกสูบ: %s\nจูนทุกคัน: %s")):format(P,z["money"],e,A,M,r,z["tuneAll"]and((i and "เสร็จ"or "ทำตอนครบเป้า"))or "ปิด"))end
end
Z["wait"](5)end
end
local function X()if p then return end
if wT["FarmToggle"]and H["IsFarming"]()then if H["Hub"]then H["Hub"]["_farmOffBy"]="kaitan-tab"end
wT["FarmToggle"]:Set(false)end
p,z["on"]=true,true R()M+=1 
local P=M Z["spawn"](function()
local H,r=pcall(Q,P)if P==M then p=false if not H then F("ระบบไก่ตันผิดพลาด: "..tostring(r),true)end
end
end)end
n:AddButton({["Name"]="▶ เริ่ม";
["Callback"]=X})n:AddButton({["Name"]="■ หยุด";
["Callback"]=function()F("หยุดแล้ว")end})Z["spawn"](function()
local P,r=H["Garage"]("List")
local e=P and(type(r)=="table"and r["vehicles"])or{}
local function B()for H,P in ipairs(n["Page"]:GetChildren())do if P:IsA("GuiObject")and P["LayoutOrder"]==n["_order"]then table["insert"](T,P)end
end
end
for H,P in ipairs(e)do 
local r=type(P["buy"])=="table"and tonumber(P["buy"]["cash"])if r then n:AddToggle({["Name"]=P["id"]..("  ฿"..r);
["Flag"]="KT_Car_"..P["id"];
["Default"]=not z["skip"][P["id"]];
["Callback"]=function(H)z["skip"][P["id"]]=(not H)or nil R()end})B()end
end
d()x(e)if z["on"]then Z["wait"](8)X()end
end)end
xz("ECU Tune","จูน ECU")xz("Tune Control","ควบคุมการจูน")xz("Tune now","จูนคันนี้ทันที")xz("Drive to nearest tune bay","ขับไปจุดจูนที่ใกล้ที่สุด")xz("Stop tuning","หยุดจูน")xz("My Garage","รถของฉัน")xz("Maps","ตาราง")xz("1v1 Money Transfer","โยกเงินด้วยแข่ง 1v1")xz("How to: open VEXORA on both IDs (must be Roblox friends) -> pick the other ID -> pick the total -> press start on both. The richer ID sends automatically.","วิธีใช้: เปิด VEXORA ทั้ง 2 ไอดี (ต้องเป็นเพื่อนกันใน Roblox) -> เลือกชื่ออีกไอดี -> เลือกยอด -> กดเริ่มทั้ง 2 ไอดี. ไอดีเงินเยอะจะเป็นคนส่งให้เอง")xz("Other ID","อีกไอดี (กดเลือก)")xz("(pick the other ID)","(กดเลือกอีกไอดี)")xz("Auto (richer ID sends)","อัตโนมัติ (เงินเยอะ = ส่ง)")xz("Bet per race","เดิมพันต่อรอบ")xz("Max 10,000","สูงสุด 10,000")xz("All (until I stop)","ทั้งหมด (จนกว่าจะกดหยุด)")xz("This ID is","ไอดีนี้เป็น")xz("Receiver","รับเงิน (ขับชนะ)")xz("Sender","ส่งเงิน (ยืนเฉยๆ)")xz("Partner names (comma separated)","ชื่ออีกไอดี (หลายชื่อคั่นด้วย ,)")xz("Bet per race (max 10000)","เดิมพันต่อรอบ (สูงสุด 10000)")xz("Total to transfer","ยอดรวมที่จะโยก")xz("Auto 1v1 transfer loop","เริ่มโยกเงินอัตโนมัติ")xz("Reset transferred counter","รีเซ็ตยอดที่โยกแล้ว")xz("Customize","แต่งรถ")xz("Tuning Garage","ร้านแต่งรถ")xz("Drive to shop + open tuning menu","ขับไปร้าน + เปิดเมนูแต่ง")xz("Open tuning menu (already in bay)","เปิดเมนูแต่ง (จอดในร้านแล้ว)")xz("One-tap preset (bike)","แต่งครบชุดกดทีเดียว (มอไซค์)")xz("Body color","สีตัวรถ")xz("Finish","ผิวสี")xz("Before / After","👁 ของเดิม / ของใหม่ (ชิ้นนี้)")xz("Save this vehicle's config","💾 เซฟคอนฟิกคันนี้")xz("Stickers","สติกเกอร์")xz("Drive to sticker shop + open sticker editor","ไปร้านสติกเกอร์ + เปิดตัวแก้สติกเกอร์")xz("Engine max level","อัปเครื่องเต็ม")xz("Brakes max level","อัปเบรกเต็ม")xz("Refresh price","คำนวณราคาใหม่")xz("Apply preset (drive + tune)","แต่งเลย (ขับไปร้าน + แต่ง)")xz("Custom build (per vehicle)","แต่งอิสระ (เซฟแยกคัน)")xz("Vehicle","คัน")xz("Item","รายการ")xz("Choice","เลือก")xz("Finish (paint only)","ผิวสี (เฉพาะสี)")xz("Finish","ผิวสี")xz("Reset this vehicle's config","ล้างคอนฟิกคันนี้")xz("Apply build (drive + tune)","แต่งเลย (ขับไปร้าน + แต่ง)")xz("Turn Auto Farm off first","ปิดออโต้ฟาร์มก่อน")
local function pz(H)
local P=wT:AddTab("ECU Tune","🔧",{["Order"]=3})
local r=game:GetService("HttpService")
local e=game:GetService("ReplicatedStorage")
local z,R,B=pcall(function()return Mz(require(e["GameShared"])),Mz(require(e["EcuShared"]))end)if not z then P:AddLabel("ECU modules not found")return end
local o=Color3["fromRGB"](255,70,170)
local u=Color3["fromRGB"](255,150,210)
local function n(H)
local P,e=pcall(r["JSONDecode"],r,(H and H:GetAttribute("EcuFeedback"))or "{}")return((P and type(e)=="table"))and e or{}end
local function i()
local H,P={},workspace:FindFirstChild("SpawnedVehicles")for P,r in ipairs(P and P:GetChildren()or{})do if r:GetAttribute("OwnerUserId")==x["UserId"]then table["insert"](H,r)end
end
return H end
local function N()
local H=i()for H,P in ipairs(H)do if R["inTuneBay"](P)then return P,true end
end
local P=x["Character"]and x["Character"]:FindFirstChildOfClass("Humanoid")
local r=P and P["SeatPart"]for H,w in ipairs(H)do if r and r:IsDescendantOf(w)then return w,false end
end
return H[1],false end
local function T(H)return H and((H:GetAttribute("DisplayName")or H:GetAttribute("VehicleId")or H["Name"]))or "-"end
local d=P:AddCard(X(112))L("UIGradient",{["Color"]=ColorSequence["new"](g["Panel"],Color3["fromRGB"](60,18,70));
["Rotation"]=20,["Parent"]=d})
local C=v("gauge.png")
local A=100 
local M=X(132)
local p=L("Frame",{["AnchorPoint"]=Vector2["new"](1,0);
["Position"]=UDim2["new"](1,-X(4),0,X(-6));
["Size"]=UDim2["fromOffset"](M+X(20),X(118)),["BackgroundTransparency"]=1;
["ClipsDescendants"]=true,["Parent"]=d})
local F=L("ImageLabel",{["AnchorPoint"]=Vector2["new"](.5,0),["Position"]=UDim2["new"](.5,0,0,0),["Size"]=UDim2["fromOffset"](M,M),["BackgroundTransparency"]=1,["Image"]=C;
["Parent"]=p})
local Q,I=B["GAIN_MIN"]or.6,B["GAIN_MAX"]or 2 
local c=L("Frame",{["Position"]=UDim2["fromScale"](.5,.5);
["Size"]=UDim2["fromOffset"](0,0);
["Parent"]=F})
local J=31 
local V={}
local j=math["floor"](M*((C~=""and.31 or.4)))for H=1,J,1 do 
local P=-A+((2*A)*((H-1)))/((J-1))
local r=L("Frame",{["Size"]=UDim2["fromOffset"](0,0);
["Rotation"]=P,["Parent"]=c})V[H]=L("Frame",{["AnchorPoint"]=Vector2["new"](.5,0);
["Position"]=UDim2["fromOffset"](0,-j),["Size"]=UDim2["fromOffset"](math["max"](2,X(3)),X(5));
["BackgroundColor3"]=g["Stroke"],["BackgroundTransparency"]=C~=""and.55 or 0;
["Parent"]=r},{S(2)})end
local U=L("Frame",{["Size"]=UDim2["fromOffset"](0,0),["Rotation"]=-A;
["Parent"]=c})
local l=math["floor"](M*.37)L("Frame",{["AnchorPoint"]=Vector2["new"](.5,1);
["Size"]=UDim2["fromOffset"](X(7),l),["BackgroundColor3"]=o;
["BackgroundTransparency"]=.7;
["Parent"]=U},{S("full")})L("Frame",{["AnchorPoint"]=Vector2["new"](.5,1),["Size"]=UDim2["fromOffset"](X(3),l);
["BackgroundColor3"]=Color3["new"](1,1,1),["BackgroundTransparency"]=0;
["Parent"]=U},{S("full"),L("UIGradient",{["Color"]=ColorSequence["new"](o,u);
["Rotation"]=-90})})L("Frame",{["AnchorPoint"]=Vector2["new"](.5,.5),["Size"]=UDim2["fromOffset"](X(14),X(14));
["BackgroundColor3"]=Color3["fromRGB"](25,10,35);
["BackgroundTransparency"]=0;
["Parent"]=c},{S("full"),Y(o,2,0)})
local b=m({["Text"]="x1.00";
["Font"]=Enum["Font"]["BuilderSansExtraBold"],["TextSize"]=X(20);
["TextColor3"]=o;
["TextXAlignment"]=Enum["TextXAlignment"]["Center"],["AnchorPoint"]=Vector2["new"](.5,0);
["Position"]=UDim2["new"](.5,0,.5,X(10)),["Size"]=UDim2["fromOffset"](X(80),X(22)),["Parent"]=F},{Y(Color3["fromRGB"](60,10,50),1,.2)})m({["Text"]="POWER",["Font"]=Enum["Font"]["BuilderSansBold"];
["TextSize"]=X(9);
["TextColor3"]=u,["TextXAlignment"]=Enum["TextXAlignment"]["Center"],["AnchorPoint"]=Vector2["new"](.5,0);
["Position"]=UDim2["new"](.5,0,.5,X(31));
["Size"]=UDim2["fromOffset"](X(80),X(12)),["Parent"]=F})
local h=Q 
local function O(H)H=math["clamp"](H,Q,I)h=h+((H-h))*.25 
local P=((h-Q))/((I-Q))U["Rotation"]=-A+(2*A)*P 
local r=math["floor"](P*((J-1))+1.5)for H,P in ipairs(V)do if H<=r then P["BackgroundColor3"]=g["Accent"]:Lerp(o,((H-1))/((J-1)))P["BackgroundTransparency"]=0 else P["BackgroundColor3"]=g["Stroke"]P["BackgroundTransparency"]=C~=""and.55 or 0 end
end
b["Text"]=string["format"]("x%.2f",h)end
local t=m({["Text"]="-";
["Font"]=Enum["Font"]["BuilderSansExtraBold"];
["TextSize"]=X(19),["TextTruncate"]=Enum["TextTruncate"]["AtEnd"],["Position"]=UDim2["fromOffset"](X(16),X(14));
["Size"]=UDim2["new"](1,-X(200),0,X(24)),["Parent"]=d})
local K=m({["Text"]="",["TextSize"]=X(12);
["TextColor3"]=g["SubText"],["Position"]=UDim2["fromOffset"](X(16),X(38));
["Size"]=UDim2["new"](1,-X(200),0,X(16));
["Parent"]=d})
local s=m({["Text"]="",["Font"]=Enum["Font"]["BuilderSansBold"],["TextSize"]=X(11);
["TextColor3"]=u,["Position"]=UDim2["fromOffset"](X(16),X(56)),["Size"]=UDim2["new"](1,-X(200),0,X(14)),["Parent"]=d})
local G=L("Frame",{["Position"]=UDim2["fromOffset"](X(16),X(74));
["Size"]=UDim2["new"](1,-X(200),0,X(8)),["BackgroundColor3"]=g["Bg"];
["BackgroundTransparency"]=.2,["Parent"]=d},{S("full")})
local a=L("Frame",{["Size"]=UDim2["fromScale"](0,1),["BackgroundColor3"]=Color3["new"](1,1,1);
["Parent"]=G},{S("full"),L("UIGradient",{["Color"]=ColorSequence["new"](g["Accent"],o)})})
local q=m({["Text"]="0%",["TextSize"]=X(11);
["TextColor3"]=u;
["Position"]=UDim2["fromOffset"](X(16),X(88)),["Size"]=UDim2["new"](1,-X(200),0,X(14));
["Parent"]=d})P:AddSection("Maps")
local k=P:AddCard(X(136))
local f=L("Frame",{["Position"]=UDim2["fromOffset"](X(10),X(8)),["Size"]=UDim2["new"](1,-X(20),1,-X(16));
["Parent"]=k},{L("UIGridLayout",{["CellSize"]=UDim2["new"](.5,-X(8),0,X(30));
["CellPadding"]=UDim2["fromOffset"](X(16),0);
["FillDirection"]=Enum["FillDirection"]["Vertical"],["SortOrder"]=Enum["SortOrder"]["LayoutOrder"]})})
local HT={}for H,P in ipairs(B["TABLES"])do 
local r=L("Frame",{["LayoutOrder"]=H,["Parent"]=f})
local e=(({["Air"]="Air",["Fuel"]="Fuel";
["Afr"]="AFR";
["Tps"]="TPS";
["Oil"]="Oil";
["Ign"]="IGN",["Idle"]="Idle";
["Speed"]="Speed"}))[P["key"]]or P["key"]m({["Text"]=e,["TextSize"]=X(12),["TextColor3"]=g["SubText"],["Size"]=UDim2["new"](0,X(46),1,0);
["Parent"]=r})
local z=L("Frame",{["AnchorPoint"]=Vector2["new"](0,.5);
["Position"]=UDim2["new"](0,X(50),.5,0),["Size"]=UDim2["new"](1,-X(98),0,X(7));
["BackgroundColor3"]=g["Bg"];
["BackgroundTransparency"]=.15,["Parent"]=r},{S("full")})
local R=L("Frame",{["Size"]=UDim2["fromScale"](0,1),["BackgroundColor3"]=Color3["new"](1,1,1),["Parent"]=z},{S("full");
L("UIGradient",{["Color"]=ColorSequence["new"](g["AccentLo"],g["Accent"])})})
local B=m({["Text"]="0%";
["Font"]=Enum["Font"]["BuilderSansBold"],["TextSize"]=X(12),["TextXAlignment"]=Enum["TextXAlignment"]["Right"];
["AnchorPoint"]=Vector2["new"](1,0);
["Position"]=UDim2["fromScale"](1,0),["Size"]=UDim2["new"](0,X(42),1,0);
["Parent"]=r})HT[P["key"]]={["fill"]=R,["grad"]=R:FindFirstChildOfClass("UIGradient");
["pct"]=B;
["last"]=-1}end
P:AddSection("Tune Control")Zz["FS"]=H Zz["Toggle"]=P:AddToggle({["Name"]="Auto tune every car",["Flag"]="Ecu_AutoTune";
["Default"]=false,["Callback"]=function(H)Zz["Set"](H)end})P:AddButton({["Name"]="Tune now",["Callback"]=function()if Zz["TuneOnce"]then Z["spawn"](Zz["TuneOnce"])end
end})P:AddButton({["Name"]="Stop tuning";
["Callback"]=function()
local H=(getgenv())["_rtSoloCtx"]if H and H["Busy"]then H["Tune"]["Cancel"]=true end
end})
local DT,PT DT=P:AddButton({["Name"]="Drive to nearest tune bay",["Callback"]=function()if not((H and H["DriveToTuneBay"]))then return end
if PT then if H["CancelDrive"]then H["CancelDrive"]()end
return end
if H["IsFarming"]and H["IsFarming"]()then wT:Notify("ECU Tune",y["pick"]("ปิดออโต้ฟาร์มก่อน","Turn Auto Farm off first"),3,g["Bad"])return end
PT=true 
local P=DT:FindFirstChildWhichIsA("TextLabel")
local r=P and P["Text"]if P then P["Text"]=y["pick"]("กำลังขับ... กดอีกครั้งเพื่อยกเลิก","Driving... tap again to cancel")end
Z["spawn"](function()
local e,z,R=pcall(H["DriveToTuneBay"])PT=false if P then P["Text"]=r end
z=e and z wT:Notify("ECU Tune",z and "Parked in tune bay"or tostring((e and R)or "Could not reach a tune bay"),3,z and g["Good"]or g["Bad"])end)end})P:AddSection("My Garage")
local rT=P:AddLabel("-")
local function eT(H,P)P=math["clamp"](tonumber(P)or 0,0,1)if math["abs"](P-H["last"])<.001 then return end
H["last"]=P W(H["fill"],.45,{["Size"]=UDim2["fromScale"](P,1)})H["pct"]["Text"]=string["format"]("%d%%",math["floor"](P*100+.5))
local r=P>=.999 H["grad"]["Color"]=r and ColorSequence["new"](o,u)or ColorSequence["new"](g["AccentLo"],g["Accent"])H["pct"]["TextColor3"]=r and u or g["Text"]end
local zT,RT="start",os["clock"]()Z["spawn"](function()while ET do Z["wait"](1)if os["clock"]()-RT>3 then K["Text"]="STUCK at "..(zT..(" | gui "..(tostring(ET["Parent"]~=nil)..(" | "..(math["floor"](os["clock"]()-RT).."s")))))end
end
end)Z["spawn"](function()while ET and ET["Parent"]do 
local P,e=pcall(function()zT="focusCar"
local P,e=N()zT="readFb"
local z=n(P)
local o=(getgenv())["_rtSoloCtx"]
local d=o and(o["Busy"]and(o["Tune"]and o["Tune"]["Vehicle"]==P))if d and type(o["Tune"]["LatestFeedback"])=="table"then z=o["Tune"]["LatestFeedback"]end
zT="bars"
local C,A=0,0 for H,P in ipairs(B["TABLES"])do 
local r=math["clamp"](tonumber(z[P["key"]])or 0,0,1)C+=r if r>=.999 then A+=1 end
zT="bar "..(tostring(P["key"])..(" "..tostring(r)))Z["spawn"](function()
local H,e=pcall(eT,HT[P["key"]],r)if not H then K["Text"]="BAR ERR: "..(tostring(e)):sub(-100)end
end)end
local x=C/#B["TABLES"]zT="gain"t["Text"]=T(P)
local M=P and B["gain"](P)or 1 if d and(o["Tune"]["LastMeasurement"]and tonumber(o["Tune"]["LastMeasurement"]["Gain"]))then M=o["Tune"]["LastMeasurement"]["Gain"]end
O(P and M or(B["GAIN_MIN"]or.6))if not P then b["Text"]="--"end
zT="kmh"
local p=H and H["Hub"]
local v=P and(p and(p["GetVehicleTunedMaxKmh"]and p["GetVehicleTunedMaxKmh"](P)))s["Text"]=v and string["format"](y["pick"]("สูงสุด  %d กม./ชม.","TOP  %d km/h"),v)or ""W(a,.45,{["Size"]=UDim2["fromScale"](x,1)})q["Text"]=string["format"](y["pick"]("%d%%  -  %d/%d แมพเต็ม 100%%","%d%%  -  %d/%d maps at 100%%"),math["floor"](x*100+.5),A,#B["TABLES"])if not P then K["Text"]=y["pick"]("ยังไม่ได้เรียกรถ","No car spawned")elseif d then K["Text"]=string["format"](y["pick"]("กำลังจูน...  ทดสอบ %d ครั้ง  %d วิ","Tuning...  %d tests  %ds"),o["Tune"]["Tests"]or 0,math["floor"](os["clock"]()-((o["Started"]or os["clock"]()))))..("  |  "..((tostring(o["Tune"]["Status"]or "start")):gsub("\n"," ")):sub(1,50))K["TextColor3"]=u elseif A==#B["TABLES"]then K["Text"]=y["pick"]("จูนครบแล้ว - เต็มทั้ง 8 แมพ","Fully tuned - all 8 maps")K["TextColor3"]=g["Good"]else K["Text"]=e and y["pick"]("อยู่ในช่องจูน - พร้อมจูน","In tune bay - ready to tune")or y["pick"]("ไม่ได้อยู่ในช่องจูน","Not in a tune bay")K["TextColor3"]=e and g["AccentHi"]or g["SubText"]end
F["ImageColor3"]=d and Color3["new"](1,.85+.15*math["sin"](os["clock"]()*5),1)or Color3["new"](1,1,1)zT="garage"
local Q={}for H,P in ipairs(i())do 
local r,e=n(P),0 for H,P in ipairs(B["TABLES"])do e+=math["clamp"](tonumber(r[P["key"]])or 0,0,1)end
table["insert"](Q,string["format"]("%s   %d%%   x%.2f%s",T(P),math["floor"]((e/#B["TABLES"])*100+.5),B["gain"](P),R["inTuneBay"](P)and "   [bay]"or ""))end
zT="lib"
local X,I=pcall(function()
local H="Mahanakhon X/MAHANAKHON RACING/EcuRecipeLib.json"return isfile(H)and r:JSONDecode(readfile(H))or{}end)
local L={}for H,P in pairs(X and(type(I)=="table"and I)or{})do table["insert"](L,tostring(P["name"]or H:match("^[^|]+")))end
table["sort"](L)table["insert"](Q,"")table["insert"](Q,string["format"](y["pick"]("จูนแล้ว %d รุ่น (จูนซ้ำ ~2 วิ): %s","Tuned %d models (re-tune ~2s): %s"),#L,#L>0 and table["concat"](L,", ")or "-"))rT:Set(table["concat"](Q,"\n"))end)if not P then K["Text"]="ERR: "..(tostring(e)):sub(-120)elseif#i()==0 then 
local H,P=workspace:FindFirstChild("SpawnedVehicles"),{}for H,r in ipairs(H and H:GetChildren()or{})do table["insert"](P,tostring(r:GetAttribute("OwnerUserId")))end
K["Text"]=string["format"]("No car | me %d | cars %s: %s",x["UserId"],H and#P or "nofolder",table["concat"](P,",",1,math["min"](#P,6)))end
RT,zT=os["clock"](),"idle"Z["wait"](.25)end
end)end
local function vz(H)
local P=wT:AddTab("Customize","🎨",{["Order"]=3})P:AddSection("Custom build (per vehicle)")
local r=game:GetService("HttpService")
local e=game:GetService("RunService")
local z=game:GetService("UserInputService")
local R="VEXORA/tune_cfg.json"
local B={}pcall(function()if isfile and isfile(R)then B=r:JSONDecode(readfile(R))end
end)
local function o()pcall(function()if writefile then writefile(R,r:JSONEncode(B))end
end)end
local u={"ebebeb","141414";
"5a5a5f","afafb4","c41016","6e0a10";
"eb6e0a","f0c80a";
"be963c";
"148228","82d21e","0ab4b9";
"1450c8";
"0f1950","7828b4";
"e664aa","6e3c19";
"5a6437"}
local n="ไม่เปลี่ยน"
local i="— เลือกรายการ —"
local N={"สี";
"กระจก";
"คาร์บอน";
"ของแต่ง","ไฟ","ช่วงล่าง";
"อะไหล่";
"เครื่อง"}
local function T(H)
local P=H["key"]if P:find("^paint:")then return "สี"end
if P=="shield"or P=="shieldclear"or P:find("^tint")or P=="cartint"then return "กระจก"end
if P:find("^carbon:")then return "คาร์บอน"end
if P:find("^acc:")then return "ของแต่ง"end
if P=="drl"or P=="drlcolor"or P=="signal"or P=="blink"or P=="underglow"then return "ไฟ"end
if P:find("^lower:")then return "ช่วงล่าง"end
if P=="Engine"or P=="Brake"then return "เครื่อง"end
return "อะไหล่"end
local d,C,A,x,M,p,v=nil,nil,nil,{},nil,"สี",nil 
local Q=false 
local I={}
local function Y(H)return ("%s%s [%s]"):format(H["model"]and "🟢 "or "",tostring(H["name"]),tostring(H["id"]))end
local c=P:AddDropdown({["Name"]="Vehicle",["Flag"]="Tune_Veh";
["NoSave"]=true;
["Options"]={"-"};
["Refresh"]=function()return P["_vehOpts"]and P["_vehOpts"]()or{"-"}end;
["Callback"]=function(H)if P["_vehPick"]then P["_vehPick"](H)end
end})P:AddButton({["Name"]="เรียกคันนี้ออกมาพรีวิว (คันที่ไม่ได้อยู่ในเซิร์ฟ)";
["Callback"]=function()
local r=P["_curVehId"]and P["_curVehId"]()if not r or not H["TuneSpawn"]then return end
if H["IsFarming"]and H["IsFarming"]()then wT:Notify("Customize",y["tr"]("Turn Auto Farm off first"),3,g["Bad"])return end
Z["spawn"](function()
local e,z=H["TuneSpawn"](r)if e and P["_loadVeh"]then P["_loadVeh"](e,r)else wT:Notify("Customize",tostring(z or "เรียกรถไม่ได้"),4,g["Bad"])end
end)end})
local J=P:_row(X(F and 190 or 260))
local V=L("ViewportFrame",{["Size"]=UDim2["fromScale"](1,1),["BackgroundColor3"]=Color3["fromRGB"](12,10,20),["BackgroundTransparency"]=0,["Active"]=not F;
["Ambient"]=Color3["fromRGB"](175,175,185);
["LightColor"]=Color3["new"](1,1,1);
["LightDirection"]=Vector3["new"](-1,-1,-0.6),["Parent"]=J},{S(10)})
local j=Instance["new"]("Camera")j["FieldOfView"]=35 j["Parent"]=V V["CurrentCamera"]=j 
local U=m({["Text"]="";
["TextSize"]=X(13);
["TextColor3"]=g["SubText"];
["Position"]=UDim2["fromOffset"](X(10),X(6)),["Size"]=UDim2["new"](1,-X(20),0,X(18)),["Parent"]=J})m({["Text"]=(F and "ลากหมุน · หยิกซูม · แตะ 2 ครั้งรีเซ็ต"or "ลากเพื่อหมุน/เอียง · ล้อเมาส์ซูม");
["TextSize"]=X(11);
["TextColor3"]=g["SubText"],["TextXAlignment"]=Enum["TextXAlignment"]["Right"];
["AnchorPoint"]=Vector2["new"](1,1),["Position"]=UDim2["new"](1,-X(10),1,-X(6)),["Size"]=UDim2["new"](1,-X(190),0,X(14)),["TextWrapped"]=true,["Parent"]=J})
local l,b=nil,{}
local h=L("ImageLabel",{["BackgroundTransparency"]=1,["ScaleType"]=Enum["ScaleType"]["Fit"];
["AnchorPoint"]=Vector2["new"](.5,.5),["Position"]=UDim2["fromScale"](.5,.52),["Size"]=UDim2["new"](.9,0,.72,0),["Visible"]=false;
["ZIndex"]=2;
["Parent"]=J})P["_artFor"]=function(H)
local P pcall(function()
local r=game:GetService("ReplicatedStorage")P=(require(r["GameUI"]["VehicleArt"]))["of"](H)if not P then 
local e=((getgenv())["__vxIso"](require(r["GameShared"])))["vehicle"](H)P=e and e["thumb"]end
end)h["Image"]=P or ""h["Visible"]=H~=nil and P~=nil end
local function O()
local H=J while H and H:IsA("GuiObject")do if not H["Visible"]then return false end
H=H["Parent"]end
return V["AbsoluteSize"]["X"]>2 end
local t={}for H,P in ipairs({{"+",.8},{"−";
1.25}})do 
local r=L("TextButton",{["Text"]=P[1];
["TextSize"]=X(18);
["Font"]=Enum["Font"]["BuilderSansBold"];
["TextColor3"]=Color3["new"](1,1,1);
["BackgroundColor3"]=Color3["fromRGB"](40,30,70),["BackgroundTransparency"]=.2,["AnchorPoint"]=Vector2["new"](1,0);
["Position"]=UDim2["new"](1,-X(8),0,X(8)+((H-1))*X(34));
["Size"]=UDim2["fromOffset"](X(30),X(30));
["ZIndex"]=3;
["Parent"]=J},{S("full")})t[H]={r;
P[2]}end
local W={["c"]=Vector3["zero"],["yaw"]=0,["pitch"]=.35,["dist"]=10;
["tc"]=Vector3["zero"],["tyaw"]=0,["tpitch"]=.35;
["tdist"]=10}
local K,s,G=true,false,nil 
local function a(H)if not((H and(l and H["focus"])))then return{}end
b[H["key"]]=b[H["key"]]or H["focus"](l)return b[H["key"]]end
local function q(H)
local P,r for H,e in ipairs(H)do 
local z=e["Size"]/2 
local R,B=e["Position"]-z,e["Position"]+z P=P and Vector3["new"](math["min"](P["X"],R["X"]),math["min"](P["Y"],R["Y"]),math["min"](P["Z"],R["Z"]))or R r=r and Vector3["new"](math["max"](r["X"],B["X"]),math["max"](r["Y"],B["Y"]),math["max"](r["Z"],B["Z"]))or B end
if not P then return nil end
return((P+r))/2,((r-P))["Magnitude"]end
local function k()if G then return end
G=e["RenderStepped"]:Connect(function(H)if not((l and(V["Parent"]and J["Visible"])))then G:Disconnect()G=nil return end
if K and not s then W["tyaw"]+=H*.4 end
local P=math["min"](H*8,1)W["c"]=W["c"]:Lerp(W["tc"],P)W["yaw"]+=((W["tyaw"]-W["yaw"]))*P W["pitch"]+=((W["tpitch"]-W["pitch"]))*P W["dist"]+=((W["tdist"]-W["dist"]))*P 
local r=(CFrame["Angles"](0,W["yaw"],0)*CFrame["Angles"](-W["pitch"],0,0))*Vector3["new"](0,0,W["dist"])j["CFrame"]=CFrame["lookAt"](W["c"]+r,W["c"])if not K and(not s and(((W["c"]-W["tc"]))["Magnitude"]<.01 and(math["abs"](W["tyaw"]-W["yaw"])<.001 and(math["abs"](W["tdist"]-W["dist"])<.01 and math["abs"](W["tpitch"]-W["pitch"])<.001))))then G:Disconnect()G=nil end
end)end
P["OnHide"]=function()J["Visible"]=false if G then G:Disconnect()G=nil end
end
P["OnShow"]=function()J["Visible"]=true if l then k()end
end
do 
local H,r=P["Page"],nil 
local function e(P)if not H then return end
if P then if r==nil then r=H["ScrollingEnabled"]H["ScrollingEnabled"]=false end
elseif r~=nil then H["ScrollingEnabled"]=r r=nil end
end
local R=F and 6 or 0 
local B=F and.004 or.01 
local o,u,n,i,N,T={},0,0,nil,0,nil 
local function d(H)return H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]end
V["InputBegan"]:Connect(function(H)if not d(H)then return end
if u==0 then o={}
local r=n<math["max"](R,4)n=0 s=true K=false T=nil if not F then e(true)end
k()if H["UserInputType"]==Enum["UserInputType"]["Touch"]then 
local H=os["clock"]()if r and(H-N<.3 and P["_resetView"])then P["_resetView"]()end
N=H end
end
o[H]=H["Position"]u+=1 i=nil end)z["InputChanged"]:Connect(function(H)if u==0 or H["UserInputType"]==Enum["UserInputType"]["MouseWheel"]then return end
local P=H if H["UserInputType"]==Enum["UserInputType"]["MouseMovement"]then P=nil for H in pairs(o)do if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]then P=H end
end
end
local r=P and o[P]if not r then return end
local z=H["Position"]o[P]=z if u>=2 and F then T="x"e(true)end
if u>=2 then 
local H,P for w,D in pairs(o)do if not H then H=D elseif not P then P=D end
end
if not((H and P))then return end
local r=((H-P))["Magnitude"]if i and r>1 then W["tdist"]=math["clamp"]((W["tdist"]*i)/r,1.5,80)k()end
i=r return end
local N=z-r n+=N["Magnitude"]if n<R then return end
if F and not T then T=math["abs"](N["Y"])>math["abs"](N["X"])and "y"or "x"if T=="x"then e(true)end
end
if T=="y"then return end
W["tyaw"]-=N["X"]*B W["tpitch"]=math["clamp"](W["tpitch"]+N["Y"]*B,-0.2,1.3)end)z["WindowFocusReleased"]:Connect(function()o,u={},0 s=false e(false)end)z["InputEnded"]:Connect(function(H)if not d(H)then return end
for P in pairs(o)do if P==H or(H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]and P["UserInputType"]==Enum["UserInputType"]["MouseButton1"])then o[P]=nil u-=1 i=nil end
end
if u<=0 then u=0 s=false e(false)end
end)end
for H,P in ipairs(t)do P[1]["Activated"]:Connect(function()W["tdist"]=math["clamp"](W["tdist"]*P[2],1.5,80)K=false k()end)end
V["InputChanged"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseWheel"]then W["tdist"]=math["clamp"](W["tdist"]*((H["Position"]["Z"]>0 and.85 or 1.18)),1.5,80)k()end
end)
local function f(H)
local P,r=H:GetBoundingBox()
local e,z for H,P in ipairs(H:GetDescendants())do if P:IsA("BasePart")then 
local H=P["Name"]:lower()if H:find("wheel")or H:find("tire")or H:find("tyre")then if H:find("front")then e=e or P elseif H:find("rear")or H:find("back")then z=z or P end
end
end
end
local R if e and(z and((e["Position"]-z["Position"]))["Magnitude"]>1)then R=e["Position"]-z["Position"]else 
local r=H:FindFirstChildWhichIsA("VehicleSeat",true)R=r and r["CFrame"]["LookVector"]or P["LookVector"]end
R=(Vector3["new"](R["X"],0,R["Z"]))["Unit"]
local B=(R:Cross(Vector3["yAxis"]))["Unit"]return P,r,R,B end
local HT={["Wheel"]=true;
["Rim"]=true,["Caliper"]=true;
["Shock"]=true,["Bolt"]=true;
["Footrest"]=true,["Grip"]=true;
["BarCap"]=true,["Mirrors"]=true}
local function DT(H)if not l then return end
local P,r,e,z=f(l)
local R=r["Magnitude"]
local function B(H,P)for H,r in ipairs(H)do if r["Parent"]then 
local H,e=r["Size"]/2,r["CFrame"]for r=-1,1,2 do for z=-1,1,2 do for R=-1,1,2 do P[#P+1]=e:PointToWorldSpace(Vector3["new"](H["X"]*r,H["Y"]*z,H["Z"]*R))end
end
end
end
end
return P end
local function o(H,P,r,e)
local z=r*math["cos"](e)+Vector3["yAxis"]*math["sin"](e)
local R=Vector3["yAxis"]:Cross(r)
local B=z:Cross(R)
local o,u,n=.5,.5,0 for H,r in ipairs(H)do 
local e=r-P o=math["max"](o,math["abs"](e:Dot(R)))u=math["max"](u,math["abs"](e:Dot(B)))n=math["max"](n,e:Dot(z))end
local i=math["tan"](math["rad"](j["FieldOfView"])/2)
local N=V["AbsoluteSize"]["Y"]>2 and V["AbsoluteSize"]["X"]/V["AbsoluteSize"]["Y"]or 1.6 return math["clamp"](((math["max"](u/i,o/((i*N)))+n))*1.2,2.5,80)end
local function u(H,P,r,e)P=(Vector3["new"](P["X"],0,P["Z"]))["Unit"]
local z=math["atan2"](P["X"],P["Z"])while z-W["yaw"]>math["pi"]do z-=2*math["pi"]end
while z-W["yaw"]<-math["pi"]do z+=2*math["pi"]end
W["tc"],W["tyaw"],W["tpitch"]=H,z,r W["tdist"]=o(e,H,P,r)W["home"]={["yaw"]=z;
["pitch"]=r;
["dist"]=W["tdist"];
["c"]=H}k()end
local function n()
local H,e={},r/2 for r=-1,1,2 do for z=-1,1,2 do for R=-1,1,2 do H[#H+1]=P:PointToWorldSpace(Vector3["new"](e["X"]*r,e["Y"]*z,e["Z"]*R))end
end
end
return H end
if not H then K=true W["home"]=nil W["tc"],W["tdist"],W["tpitch"]=P["Position"],R*.8,.3 k()return end
K=false 
local i,N=H["key"],H["key"]:lower()
local T=a(H)if i=="underglow"or#T==0 then 
local H=P["Position"]if i=="underglow"then H=H-Vector3["new"](0,r["Y"]*.3,0)end
u(H,-z*.85+e*.35,i=="underglow"and-0.12 or.3,n())return end
if HT[H["zone"]or ""]or i:find("^lower:")then 
local H=i~="lower:Rear"
local function r(r)
local R=r["Position"]-P["Position"]return R:Dot(-z)*2+R:Dot(e)*((H and 1 or-1))end
local B=T[1]for H,w in ipairs(T)do if r(w)>r(B)then B=w end
end
local o={}for H,P in ipairs(T)do if((P["Position"]-B["Position"]))["Magnitude"]<math["max"](R*.15,2.5)then o[#o+1]=P end
end
T=o end
local d=B(T,{})if#d==0 then return end
local C,A=d[1],d[1]for H,P in ipairs(d)do C=Vector3["new"](math["min"](C["X"],P["X"]),math["min"](C["Y"],P["Y"]),math["min"](C["Z"],P["Z"]))A=Vector3["new"](math["max"](A["X"],P["X"]),math["max"](A["Y"],P["Y"]),math["max"](A["Z"],P["Z"]))end
local x=((C+A))/2 
local M=x-P["Position"]
local Z,p=M:Dot(z),M:Dot(e)
local v,g=Z/((R*.14)),p/((R*.43))
local F=Z>=0 and 1 or-1 if math["abs"](v)<.25 then F=-1 end
local Q,X if N:find("mirror")then Q,X=e*.7+(z*F)*.7,.3 elseif i=="shield"or i=="shieldclear"or i:find("^tint")or i=="cartint"then Q,X=e*.8-z*.55,.45 elseif i=="drl"or i=="drlcolor"or i=="signal"or i=="blink"then Q,X=e*.9-z*.4,.25 elseif i=="paint:TailLight"then Q,X=-e*.9-z*.4,.25 elseif math["abs"](v)>.6 then Q,X=z*F+(e*.35)*((g>=0 and 1 or-1)),.12 elseif g>.5 then Q,X=e*.9-z*.45,.25 elseif g<-0.5 then Q,X=-e*.9-z*.45,.25 else Q,X=-z+e*.3,.25 end
if M["Y"]/((r["Y"]*.5))>.5 then X=math["max"](X,.5)end
u(x,Q,X,d)end
do 
local function H(H)if not l then return end
local P,r,e,z=f(l)W["tc"],W["tdist"]=P["Position"],r["Magnitude"]*.85 if H~="top"then 
local P=H=="front"and e or H=="rear"and-e or-z 
local r=math["atan2"](P["X"],P["Z"])while r-W["tyaw"]>math["pi"]do r-=2*math["pi"]end
while r-W["tyaw"]<-math["pi"]do r+=2*math["pi"]end
W["tyaw"]=r end
W["tpitch"]=H=="top"and 1.3 or H=="side"and.1 or.22 K=false k()end
P["_resetView"]=function()
local P=W["home"]if not P then H("side")return end
local r=P["yaw"]while r-W["tyaw"]>math["pi"]do r-=2*math["pi"]end
while r-W["tyaw"]<-math["pi"]do r+=2*math["pi"]end
W["tyaw"],W["tpitch"],W["tdist"],W["tc"]=r,P["pitch"],P["dist"],P["c"]K=false k()end
for P,r in ipairs({{"หน้า","front"},{"ข้าง";
"side"},{"หลัง";
"rear"},{"บน";
"top"}})do 
local e=L("TextButton",{["Text"]=r[1],["TextSize"]=X(12),["Font"]=Enum["Font"]["BuilderSansBold"],["TextColor3"]=Color3["new"](1,1,1),["BackgroundColor3"]=Color3["fromRGB"](40,30,70),["BackgroundTransparency"]=.2,["AnchorPoint"]=Vector2["new"](0,1),["Position"]=UDim2["new"](0,X(8)+((P-1))*X(40),1,-X(8));
["Size"]=UDim2["fromOffset"](X(36),X(28)),["ZIndex"]=3,["Parent"]=J},{S("full")})e["Activated"]:Connect(function()H(r[2])end)end
end
local ET,PT={},{}
local rT={"LuaSourceContainer";
"Sound","Constraint","JointInstance","ParticleEmitter","Light","Beam","Trail","LayerCollector";
"ProximityPrompt","ClickDetector","Attachment","Fire";
"Smoke","Sparkles","Humanoid"}
local function eT()if l then l:Destroy()l=nil end
b,ET,PT={},{},{}if not d then return end
local H=d["Archivable"]d["Archivable"]=true 
local P,r=pcall(function()return d:Clone()end)d["Archivable"]=H if not P or not r then U["Text"]="พรีวิวคันนี้ไม่ได้"return end
local e=0 for H,P in ipairs(r:GetDescendants())do if P["Parent"]then 
local H=false for w,D in ipairs(rT)do if P:IsA(D)then H=true break end
end
if H then P:Destroy()elseif P:IsA("BasePart")then 
local H,e=false,P while e and e~=r do if e:GetAttribute("Accessory")~=nil or e:GetAttribute("CarbonKey")~=nil or e:GetAttribute("Windshield")~=nil or e:GetAttribute("TintGroup")~=nil or e:GetAttribute("Window")~=nil or e:GetAttribute("Lamp")~=nil or e:GetAttribute("LampSide")~=nil or e:GetAttribute("Strip")~=nil or e:GetAttribute("IndicatorSide")~=nil then H=true break end
e=e["Parent"]end
if P:GetAttribute("LightGlow")~=nil then P:Destroy()elseif P["Transparency"]>=.99 and not H then P:Destroy()end
end
end
end
for H,P in ipairs(r:GetDescendants())do if P:IsA("BasePart")then P["Anchored"]=true P["CanCollide"]=false P["CastShadow"]=false ET[P]={P["Color"];
P["Material"];
P["Reflectance"],P["Transparency"],P["CFrame"];
P["MaterialVariant"];
P:FindFirstChildOfClass("SurfaceAppearance")}table["insert"](PT,P)end
end
r["Parent"]=V l=r h["Visible"]=false for H,w in ipairs(x)do a(w)end
local z,R=r:GetBoundingBox()W["c"],W["tc"],W["dist"],W["tdist"]=z["Position"],z["Position"],R["Magnitude"]*.8,R["Magnitude"]*.8 end
local zT={["Gloss"]={Enum["Material"]["SmoothPlastic"],.12},["Matte"]={Enum["Material"]["Plastic"],0},["Chrome"]={Enum["Material"]["Foil"],.45}}
local RT=false 
local function BT(H)return H["key"]:find("^lower:")and PT or a(H)end
local function oT(H)for H,P in ipairs(BT(H))do 
local r=ET[P]if r and P["Parent"]then P["Color"],P["Material"],P["Reflectance"],P["Transparency"]=r[1],r[2],r[3],r[4]P["MaterialVariant"]=r[6]if r[7]then r[7]["Parent"]=P end
if P["CFrame"]~=r[5]then P["CFrame"]=r[5]end
end
end
if H["key"]=="underglow"then 
local H=l and l:FindFirstChild("_PreviewGlow")if H then H:Destroy()end
end
end
local function uT(P)
local r=A and A[P["key"]]if RT and P==M then return end
if P["fin"]then if r~=nil or A["fin:"..P["zone"]]then 
local e=H["TuneHex2C"](r)
local z=zT[A["fin:"..P["zone"]]or d:GetAttribute("Finish"..P["zone"])or "Gloss"]or zT["Gloss"]for H,P in ipairs(a(P))do if e then P["Color"]=e end
P["Material"]=z[1]P["Reflectance"]=z[2]end
end
elseif r~=nil and P["look"]then pcall(P["look"],l,r)end
end
local function nT(H)if not((l and(A and H)))then return end
oT(H)
local P={}for H,w in ipairs(BT(H))do P[w]=true end
local r={}for e,z in ipairs(x)do if z~=H and((A[z["key"]]~=nil or(z["fin"]and A["fin:"..z["zone"]])))then for H,e in ipairs(BT(z))do if P[e]then table["insert"](r,z)break end
end
end
end
table["insert"](r,H)for H,P in ipairs(r)do if P["fin"]then uT(P)end
end
for H,P in ipairs(r)do if not P["fin"]then uT(P)end
end
end
local function iT()if not((l and A))then return end
for H,w in ipairs(x)do uT(w)end
end
local NT={["drl"]=true,["drlcolor"]=true;
["signal"]=true,["blink"]=true}
local TT,dT 
local function CT()
local function P(H)for P,r in ipairs(x)do if r["key"]==H then return r end
end
end
local r=l and(A and(M and(NT[M["key"]]and not RT)))if TT and(r and dT==l)then return end
if TT then TT:Disconnect()TT=nil if dT==l then for H in pairs(NT)do 
local w=P(H)if w then nT(w)end
end
end
end
if not r then return end
dT=l 
local z,R,B=l,P("signal"),P("drl")
local o,u=R and a(R)or{},B and a(B)or{}
local n,i,N,T=f(z)
local C,Z,p={},math["huge"],-math["huge"]for H,P in ipairs(u)do 
local r=((P["Position"]-n["Position"])):Dot(T)C[P]=r Z=math["min"](Z,r)p=math["max"](p,r)end
local v,g,F=math["max"](p-Z,.01),0,nil F=e["Heartbeat"]:Connect(function(P)if l~=z or not z["Parent"]then F:Disconnect()if TT==F then TT=nil end
return end
g+=P if g<.033333333333333333 or not O()then return end
g=0 
local r=os["clock"]()
local e=tonumber(A["blink"])or tonumber(d and d:GetAttribute("BlinkRate"))or 3 
local R=(((r*math["max"](e,.5))*.5))%1<.5 
local B=H["TuneHex2C"](A["signal"])or(d and d:GetAttribute("SignalColor"))or Color3["fromRGB"](255,160,20)for H,P in ipairs(o)do 
local r=ET[P]if r and P["Parent"]then if R then P["Color"],P["Material"],P["Transparency"]=B,Enum["Material"]["Neon"],0 else P["Color"],P["Material"],P["Transparency"]=r[1],r[2],r[4]end
end
end
local n=A["drl"]if n==nil or n=="Off"then return end
local i=H["TuneHex2C"](A["drlcolor"])or(d and d:GetAttribute("DRLColor"))or Color3["new"](1,1,1)for H,P in ipairs(u)do if P["Parent"]and C[P]then 
local H,e=((C[P]-Z))/v,i if n=="Rainbow"then e=Color3["fromHSV"](((H+r*.5))%1,1,1)elseif n=="Gradient"then e=i:Lerp(Color3["new"](1,1,1),math["abs"]((((H+r*.4))%2)-1))elseif n=="Mode"then e=math["abs"](H-((r*1.2))%1)<.15 and i or i:Lerp(Color3["new"](),.7)end
P["Color"]=e end
end
end)TT=F end
local AT=0 
local function xT(H) end
local MT=P:_row(X(70))
local ZT=L("Frame",{["Size"]=UDim2["new"](1,-X(16),1,-X(12)),["Position"]=UDim2["fromOffset"](X(8),X(6)),["BackgroundTransparency"]=1,["Parent"]=MT},{L("UIGridLayout",{["CellSize"]=UDim2["new"](.25,-X(6),0,X(26));
["CellPadding"]=UDim2["fromOffset"](X(6),X(6)),["SortOrder"]=Enum["SortOrder"]["LayoutOrder"]})})
local pT={}
local vT 
local function gT(H)for w,D in ipairs(x)do if T(D)==H then return true end
end
return false end
local function FT()for H,P in pairs(pT)do P["Visible"]=gT(H)P["BackgroundColor3"]=H==p and g["Accent"]or g["PanelHi"]end
end
local function QT(H)
local P={i}for r,e in ipairs(x)do if T(e)==H then table["insert"](P,(e["label"]:gsub("^สี ","")))end
end
return P end
local function XT(H)for P,r in ipairs(x)do if T(r)==p and(r["label"]:gsub("^สี ",""))==H then return r end
end
end
for H,r in ipairs(N)do 
local e=L("TextButton",{["Text"]=r;
["TextSize"]=X(13);
["Font"]=Enum["Font"]["BuilderSansBold"],["TextColor3"]=Color3["new"](1,1,1),["BackgroundColor3"]=g["PanelHi"],["BackgroundTransparency"]=0;
["AutoButtonColor"]=true;
["LayoutOrder"]=H;
["Parent"]=ZT},{S(7)})e["Activated"]:Connect(function()if P["_catPick"]then P["_catPick"](r)end
end)pT[r]=e end
vT=P:AddDropdown({["Name"]="Item";
["Flag"]="Tune_Item";
["NoSave"]=true;
["Options"]={i},["Callback"]=function(H)if P["_itemPick"]then P["_itemPick"](H)end
end})
local IT=P:_row(X(84))
local LT=L("Frame",{["Size"]=UDim2["new"](1,-X(16),1,-X(12)),["Position"]=UDim2["fromOffset"](X(8),X(6));
["BackgroundTransparency"]=1;
["Parent"]=IT},{L("UIGridLayout",{["CellSize"]=UDim2["fromOffset"](X(30),X(30));
["CellPadding"]=UDim2["fromOffset"](X(6),X(6));
["SortOrder"]=Enum["SortOrder"]["LayoutOrder"]})})
local ST={}
local YT 
local cT=L("TextButton",{["Text"]="✕",["TextSize"]=X(14);
["Font"]=Enum["Font"]["BuilderSansBold"];
["TextColor3"]=g["Text"],["BackgroundColor3"]=g["PanelHi"];
["BackgroundTransparency"]=0,["AutoButtonColor"]=true;
["LayoutOrder"]=0;
["Parent"]=LT},{S("full"),L("UIStroke",{["Color"]=g["Stroke"],["Thickness"]=1})})cT["Activated"]:Connect(function()if YT then YT(nil)end
end)for P,r in ipairs(u)do 
local e=L("TextButton",{["Text"]="",["BackgroundColor3"]=H["TuneHex2C"](r);
["BackgroundTransparency"]=0,["AutoButtonColor"]=true;
["LayoutOrder"]=P,["Parent"]=LT},{S("full"),L("UIStroke",{["Color"]=Color3["new"](1,1,1),["Thickness"]=0;
["ApplyStrokeMode"]=Enum["ApplyStrokeMode"]["Border"]})})e["Activated"]:Connect(function()if YT then YT(r)end
end)ST[r]=e end
local function JT(H)for P,r in pairs(ST)do(r:FindFirstChildOfClass("UIStroke"))["Thickness"]=(P==H)and 3 or 0 end;
(cT:FindFirstChildOfClass("UIStroke"))["Thickness"]=H==nil and 2 or 1 end
local VT=P:AddDropdown({["Name"]="Choice";
["Flag"]="Tune_Val",["NoSave"]=true,["Options"]={n},["Callback"]=function(H)if P["_valPick"]then P["_valPick"](H)end
end})
local jT=P:AddDropdown({["Name"]="Finish";
["Flag"]="Tune_Fin";
["NoSave"]=true,["Options"]={n,"Gloss","Matte";
"Chrome"},["Callback"]=function(H)if P["_finPick"]then P["_finPick"](H)end
end})
local UT,lT 
local function bT()if lT then lT["Text"]=RT and "ก่อน (ของเดิม) · กดดูหลัง"or "หลัง (ของใหม่) · กดดูก่อน"end
end
UT=P:AddButton({["Name"]="หลัง (ของใหม่) · กดดูก่อน";
["Callback"]=function()
local H=M if not((l and(A and H)))then return end
if A[H["key"]]==nil and not((H["fin"]and A["fin:"..H["zone"]]))then U["Text"]=H["label"].."  ·  ยังไม่ได้เลือกค่า (ไม่มีอะไรให้เทียบ)"return end
RT=not RT AT+=1 if not pcall(nT,H)then RT=false pcall(nT,H)end
bT()CT()U["Text"]=H["label"]..((RT and "  ·  👁 ก่อน (ของเดิม)"or "  ·  ✨ หลัง (ของใหม่)"))end})lT=UT:FindFirstChildWhichIsA("TextLabel")
local hT=P:AddLabel("-")
local OT=P:AddLabel("-")for H,P in ipairs({hT,OT})do P["Instance"]["AutomaticSize"]=Enum["AutomaticSize"]["None"]P["Instance"]["Size"]=UDim2["new"](1,0,0,X(34))P["Instance"]["TextTruncate"]=Enum["TextTruncate"]["AtEnd"]end
local function yT()if not((d and A))then hT:Set("-")OT:Set("-")return end
local P,r,e=H["TuneQuote"](d,A,x)
local z=0 for H in pairs(A)do z+=1 end
hT:Set(((z==0 and "ยังไม่ได้เลือกอะไร"or ("เลือกไว้ %d รายการ%s"):format(z,#r>0 and("  ·  ต้องจ่าย: "..table["concat"](r," · "))or "  ·  ไม่มีค่าใช้จ่าย")))..((Q and "  ·  ⚠ ยังไม่ได้เซฟ"or(B[C]and(next(B[C])and "  ·  💾 เซฟแล้ว")or ""))))if not v then OT:Set("ราคาจริงคิดตอนกดแต่ง (คันนี้ยังไม่ได้เรียกออกมา)")return end
OT:Set(("ราคารวม ฿%d  ·  เงินมี ฿%d  %s"):format(P,e,P>e and "❌ ไม่พอ"or "✅ พอ"))end
local function mT()Q=true RT=false bT()AT+=1 nT(M)yT()CT()end
local function tT(H,P)for H,w in ipairs(H["choices"]or{})do if w[1]==P then return w[2]end
end
return n end
local function WT(H)if RT and M then RT=false nT(M)bT()end
AT+=1 M=H CT()IT["Visible"]=H~=nil and H["color"]==true VT["Row"]["Visible"]=H~=nil and H["choices"]~=nil jT["Row"]["Visible"]=H~=nil and H["fin"]==true DT(H)if not H then U["Text"]=d and ("%s · เลือกหมวด แล้วเลือกรายการ"):format(tostring(d:GetAttribute("DisplayName")or C))or ""return end
if H["color"]then JT(A and A[H["key"]])end
if H["choices"]then 
local P={n}for H,r in ipairs(H["choices"])do table["insert"](P,r[2])end
VT:SetOptions(P)VT:Set(tT(H,A and A[H["key"]]))end
if H["fin"]then jT:Set(A and A["fin:"..H["zone"]]or n)end
U["Text"]=H["label"]..((((not H["look"]and not H["fin"]))and "  (ไม่มีพรีวิว · ราคา/ใช้จริงตอนกดแต่ง)"or(#a(H)==0 and "  (ไม่มีชิ้นให้ซูม)"or "")))xT(H)end
YT=function(H)
local P=M if not((P and(A and P["color"])))then return end
A[P["key"]]=H JT(H)mT()end
P["_dbg"]=function()return{["items"]=x,["getParts"]=a,["focusItem"]=DT,["orbit"]=W;
["clone"]=function()return l end,["C"]=function()return A end;
["show"]=WT,["changed"]=mT,["axes"]=f,["build"]=eT;
["paint"]=iT;
["apply"]=nT;
["onScreen"]=O,["all"]=function()return PT end,["setBefore"]=function(H)RT=H end;
["tab"]=P}end
if getgenv and(getgenv())["VX_TUNE_DEBUG"]then(getgenv())["__vxTuneDbg"]=P["_dbg"]end
P["_catPick"]=function(H)p=H FT()vT:SetOptions(QT(H))vT:Set(i)WT(nil)end
local function KT(H)
local P=workspace:FindFirstChild("SpawnedVehicles")for P,r in ipairs(P and P:GetChildren()or{})do if r:GetAttribute("VehicleId")==H then return r end
end
end
local sT,GT={},{}
local function aT(H)for P,r in ipairs(I)do if r["id"]==H then return r["look"]end
end
end
local function qT(r,e)C=e or(r and tostring(r:GetAttribute("VehicleId")or r["Name"]))v=r 
local z=C and sT[C]d=r or z or(C and KT(C))if C and(not r and(not z and(H["TunePreview"]and not GT[C])))then GT[C]=true 
local P=C Z["spawn"](function()
local r,e=pcall(H["TunePreview"],P,aT(P))GT[P]=nil if r and e then sT[P]=e if C==P and not v then qT(nil,P)end
elseif C==P and not d then U["Text"]="รูปตัวอย่าง · กด เรียกคันนี้ออกมาพรีวิว เพื่อดูแบบ 3D และพรีวิวสี"end
end)end
Q=false A={}for H,P in pairs(C and B[C]or{})do if type(P)~="table"then A[H]=P end
end
if not C then A=nil end
x=d and H["TuneItems"](d)or{}if l then l:Destroy()l=nil end
b={}
local R={}P["_buildTok"]=R Z["spawn"](function()while P["_buildTok"]==R and not O()do Z["wait"](.4)end
if P["_buildTok"]~=R then return end
eT()iT()CT()DT(M)end)yT()if not gT(p)then p="สี"end
P["_catPick"](p)if not C then U["Text"]="เลือกคันจากรายการด้านบน"elseif not d then U["Text"]="กำลังโหลดพรีวิว... (ไม่ขึ้น = กด เรียกคันนี้ออกมาพรีวิว)"end
if d then h["Visible"]=false else P["_artFor"](C)end
end
P["_loadVeh"]=qT P["_curVehId"]=function()return C end
P["_vehOpts"]=function()I=H["TuneGarage"]()
local P={}for H,r in ipairs(I)do table["insert"](P,Y(r))end
return#P>0 and P or{"ไม่มีรถในโรงรถ"}end
P["_vehPick"]=function(H)for P,r in ipairs(I)do if Y(r)==H then qT(r["model"]and(r["model"]["Parent"]and r["model"])or nil,r["id"])return end
end
end
P["_itemPick"]=function(H)WT(XT(H))end
P["_valPick"]=function(H)
local P=M if not((P and(A and P["choices"])))then return end
local r for w,D in ipairs(P["choices"])do if D[2]==H then r=D[1]end
end
A[P["key"]]=r mT()end
P["_finPick"]=function(H)
local P=M if not((P and(A and P["fin"])))then return end
A["fin:"..P["zone"]]=H~=n and H or nil mT()end
P:AddButton({["Name"]="Save this vehicle's config",["Callback"]=function()if not((C and A))then return end
local H={}for w,D in pairs(A)do H[w]=D end
B[C]=H o()Q=false yT()wT:Notify("Customize",y["pick"]("เซฟคอนฟิก "..(tostring(C).." แล้ว"),"Saved config "..tostring(C)),3,g["Good"])end})P:AddButton({["Name"]="Reset this vehicle's config",["Callback"]=function()if not C then return end
B[C]=nil o()qT(v,C)end})
local kT P:AddButton({["Name"]="Apply build (drive + tune)";
["Callback"]=function()if kT or not((C and(A and(H["TuneApply"]and H["DriveToTuneBay"]))))then return end
if H["IsFarming"]and H["IsFarming"]()then wT:Notify("Customize",y["tr"]("Turn Auto Farm off first"),3,g["Bad"])return end
kT=true Z["spawn"](function()
local P=(game:GetService("Players"))["LocalPlayer"]if not((v and v["Parent"]))then wT:Notify("Customize",y["pick"]("เรียก "..(tostring(C).." ออกมา..."),"Spawning "..(tostring(C).."...")),3,g["Good"])
local P,r=H["TuneSpawn"](C)if not P then kT=false wT:Notify("Customize",tostring(r),4,g["Bad"])return end
qT(P,C)end
local r,e,z=H["TuneQuote"](v,A,x)if r>z then kT=false wT:Notify("Customize",("เงินไม่พอ ต้องใช้ %d มี %d"):format(r,z),4,g["Bad"])return end
local R=P["Character"]and P["Character"]:FindFirstChildOfClass("Humanoid")
local B,o=false,"รถไม่ได้อยู่ในช่องร้าน"if R and(R["SeatPart"]and R["SeatPart"]:IsDescendantOf(v))then B,o=H["TuneApply"](A)end
if not B and o=="รถไม่ได้อยู่ในช่องร้าน"then 
local P,r,e=pcall(H["DriveToTuneBay"])if P and r then Z["wait"](.8)B,o=H["TuneApply"](A)else o=tostring((P and e)or "Could not reach a tune bay")end
end
kT=false wT:Notify("Customize",tostring(o),6,B and g["Good"]or g["Bad"])Z["wait"](1)qT(v,C)end)end})P:AddSection("Stickers")
local fT P:AddButton({["Name"]="Drive to sticker shop + open sticker editor";
["Callback"]=function()if fT or not H["DriveToStickerShop"]then return end
if H["IsFarming"]and H["IsFarming"]()then wT:Notify("Customize",y["tr"]("Turn Auto Farm off first"),3,g["Bad"])return end
fT=true Z["spawn"](function()
local P,r,e=pcall(H["DriveToStickerShop"])fT=false wT:Notify("Stickers",tostring((P and e)or r),5,((P and r))and g["Good"]or g["Bad"])end)end})Z["spawn"](function()repeat Z["wait"](.5)until O()
local H=P["_vehOpts"]()c:SetOptions(H)
local r=(game:GetService("Players"))["LocalPlayer"]["Character"]and(game:GetService("Players"))["LocalPlayer"]["Character"]:FindFirstChildOfClass("Humanoid")
local e for H,P in ipairs(I)do if P["model"]and((not e or(r and(r["SeatPart"]and r["SeatPart"]:IsDescendantOf(P["model"])))))then e=P end
end
e=e or I[1]if e then c:Set(Y(e))qT(e["model"],e["id"])else qT(nil)end
end)end
local function gz(H)
local P=wT:AddTab("Main","⚡",{["Order"]=2})pcall(pz,H)pcall(vz,H)
local r=wT:AddTab("Shop","🛒",{["Order"]=4})if not H then P:AddLabel("Farm engine not loaded")r:AddLabel("Farm engine not loaded")return end
H["OnNotify"]=function(H,P,r)H,P=tostring(H),tostring(P)if H:find("ECU")then return end
wT["Activity"](H,P)if H:find("FarmCheck")or H:find("คนจริง")then wT:Notify(H,"Answer the check on screen to keep farming",6,g["Bad"])elseif H:find("แอดมิน",1,true)then wT:Notify(H,P,5,g["Bad"])end
end
local e,z=P:Split()e:AddSection("Auto Farm")e:AddDropdown({["Name"]="Job type";
["Flag"]="Work_Job";
["Options"]=H["FarmJobs"],["Default"]=H["GetFarmJob"](),["Callback"]=function(P)H["SetFarmJob"](P)end})if wT["Persist"]and(wT["Persist"]["data"]and wT["Persist"]["data"]["Work_Farm"]==false)then wT["Persist"]["data"]["Work_Farm"]=nil end
if wT["Persist"]and wT["Persist"]["data"]then wT["Persist"]["data"]["Work_Vehicle"]=H["GetFarmVehicle"]and H["GetFarmVehicle"]()or nil end
if wT["Persist"]and wT["Persist"]["data"]then wT["Persist"]["data"]["Work_HopLow"],wT["Persist"]["data"]["Shop_AutoHop"]=H["Settings"]["HopEmptiestOnFarm"]==true,H["Settings"]["AutoHopPiston"]==true end
wT["FarmToggle"]=e:AddToggle({["Name"]="Auto Farm (on/off)",["Flag"]="Work_Farm",["Default"]=H["IsFarming"]();
["Callback"]=function(P)if H["Hub"]and H["Hub"]["_ktOn"]then wT:Notify("ไก่ตัน",y["tr"]("ไก่ตันคุมการฟาร์มอยู่ กดหยุดที่แท็บไก่ตัน"),4,g["Bad"])return end
if not P and(H["Hub"]and not H["Hub"]["_farmOffBy"])then H["Hub"]["_farmOffBy"]="ui-toggle"end
H["SetFarm"](P)end})do 
local function P()
local P=H["GetVehicles"]and H["GetVehicles"]()or{}table["insert"](P,1,"Auto")return P end
e:AddDropdown({["Name"]="Farm vehicle",["Flag"]="Work_Vehicle";
["Options"]=P();
["Refresh"]=P,["Default"]=H["GetFarmVehicle"]and H["GetFarmVehicle"]()or "Auto";
["Callback"]=function(P)if H["SetFarmVehicle"]then H["SetFarmVehicle"](P)end
end})end
e:AddToggle({["Name"]="Hop to emptiest server on farm start";
["Flag"]="Work_HopLow";
["Default"]=H["Settings"]["HopEmptiestOnFarm"]==true,["Callback"]=function(P)H["SetHopEmptiest"](P)end})e:AddSection("Curb Glide")do 
local H={["on"]=false,["StepMax"]=2.2,["Slope"]=.55;
["Hover"]=.06,["Lead"]=.3,["MinSpeed"]=3;
["Samples"]=6,["CapMul"]=3;
["MinStep"]=.35,["lifts"]=0}pcall(function()(getgenv())["_dbgCG"]=H end)
local P=Vector3["yAxis"]
local r=RaycastParams["new"]()r["FilterType"]=Enum["RaycastFilterType"]["Exclude"]
local z=setmetatable({},{["__mode"]="k"})
local function R(H)
local P=H:FindFirstAncestorOfClass("Model")while P and(P["Parent"]and P["Parent"]:IsA("Model"))do P=P["Parent"]end
return P end
local function B(H)
local P=z[H]if P then return P end
P={}for H,r in ipairs(H:GetDescendants())do if r:IsA("BasePart")and(r["CanCollide"]and r["Size"]["Magnitude"]>.5)then table["insert"](P,r)end
end
z[H]=P return P end
local function o(H,r)if H:IsA("Part")and H["Shape"]==Enum["PartType"]["Ball"]then table["insert"](r,{H["Position"]-P*((H["Size"]["Y"]/2));
(H["Size"]["Y"]/2)*1.1})return end
local e,z=H["CFrame"],H["Size"]/2 
local R={}for H,P in ipairs({-1;
1})do for H,r in ipairs({-1;
1})do for H,B in ipairs({-1;
1})do table["insert"](R,e*Vector3["new"](P*z["X"],r*z["Y"],B*z["Z"]))end
end
end
table["sort"](R,function(H,P)return H["Y"]<P["Y"]end)for H=1,4,1 do table["insert"](r,{R[H];
0})end
end
local function u(e,z,R,B)
local o 
local u=H["StepMax"]/H["Slope"]
local n=workspace:Raycast(e+P*.8,Vector3["new"](0,-3,0),r)
local i=n and n["Position"]["Y"]or B for P=0,H["Samples"],1 do 
local B=(u*P)/H["Samples"]
local n=e+z*((R+B))
local N=workspace:Raycast(Vector3["new"](n["X"],(e["Y"]+H["StepMax"])+.5,n["Z"]),Vector3["new"](0,-((H["StepMax"]+3)),0),r)if N and(N["Normal"]["Y"]>.7 and N["Position"]["Y"]-i>=H["MinStep"])then 
local P=N["Position"]["Y"]-B*H["Slope"]if not o or P>o then o=P end
end
end
return o and(o+H["Hover"])end
local n 
local function i(e)if not H["on"]then return end
local z=x["Character"]and x["Character"]:FindFirstChildOfClass("Humanoid")
local n=z and z["SeatPart"]if not n then return end
local i=R(n)
local N=i and((i:FindFirstChild("Chassis")or i["PrimaryPart"]or n))if not N then return end
local T=N["AssemblyLinearVelocity"]
local d=Vector3["new"](T["X"],0,T["Z"])if d["Magnitude"]<H["MinSpeed"]then return end
local C=d["Unit"]r["FilterDescendantsInstances"]={i,x["Character"]}
local A=workspace:Raycast(N["Position"],Vector3["new"](0,-20,0),r)if not A then return end
local M=A["Position"]["Y"]
local Z={}for H,w in ipairs(B(i))do o(w,Z)end
local p=H["Lead"]+(d["Magnitude"]*e)*2 
local v,g=math["huge"],nil for H,w in ipairs(Z)do 
local D=w[1]:Dot(C)if D<v then v,g=D,w[1]end
end
if not g then return end
local F,Q={},false for P,r in ipairs(Z)do 
local e=r[1]if e["Y"]-M<H["StepMax"]+.3 then 
local H=u(e,C,p+r[2],M)
local P=H and(H-e["Y"])or 0 if P>.01 then Q=true end
table["insert"](F,{["s"]=e:Dot(C)-v;
["L"]=P})end
end
if not Q then return end
local X=0 for H,P in ipairs(F)do X=math["max"](X,P["s"])end
if X<.5 then return end
local I,L=0,0 for H,P in ipairs(F)do if P["s"]<X*.35 then I=math["max"](I,P["L"])end
if P["s"]>X*.35 then L=math["max"](L,(P["L"]*X)/P["s"])end
end
local S=((d["Magnitude"]*H["Slope"])*e)*H["CapMul"]+.03 I,L=math["clamp"](I,0,S),math["clamp"](L,0,S)if I<.005 and L<.005 then return end
local Y=(CFrame["new"](g+P*I)*CFrame["fromAxisAngle"](C:Cross(P),math["atan"](((L-I))/X)))*CFrame["new"](-g)i:PivotTo(Y*i:GetPivot())N["AssemblyLinearVelocity"]=d H["lifts"]=H["lifts"]+1 end
s:Add(function()if n then n:Disconnect()n=nil end
end)e:AddToggle({["Name"]="Curb Glide";
["Flag"]="Drive_CurbGlide";
["Default"]=false,["Callback"]=function(P)H["on"]=P and true or false if H["on"]and not n then n=d["Heartbeat"]:Connect(i)elseif not H["on"]and n then n:Disconnect()n=nil end
end})end
do e:AddSection("Vehicle Ghost")do 
local P,r={},nil 
local z 
local function R(H)for r,e in pairs(P)do if e<H then pcall(function()r["CanCollide"]=true end)P[r]=nil end
end
end
local B,o=OverlapParams["new"](),RaycastParams["new"]()B["FilterType"],o["FilterType"]=Enum["RaycastFilterType"]["Exclude"],Enum["RaycastFilterType"]["Exclude"]B["RespectCanCollide"],o["RespectCanCollide"]=true,true 
local function u()
local r=os["clock"]()
local e=x["Character"]and x["Character"]:FindFirstChildOfClass("Humanoid")
local u=e and e["SeatPart"]
local n=u and u:FindFirstAncestorOfClass("Model")if not n or H["IsFarming"]()then z=nil R(math["huge"])return end
local i=workspace:FindFirstChild("Map")
local N={n;
workspace:FindFirstChild("SpawnedVehicles");
i and i:FindFirstChild("Road")}for H,P in ipairs((game:GetService("Players")):GetPlayers())do if P["Character"]then N[#N+1]=P["Character"]end
end
B["FilterDescendantsInstances"],o["FilterDescendantsInstances"]=N,N 
local T,d=n:GetBoundingBox()
local C=((u["AssemblyRootPart"]or u))["AssemblyLinearVelocity"]
local A=Vector3["new"](C["X"],0,C["Z"])
local M=A*.5 
local Z=T["Position"]["Y"]-d["Y"]/2 
local p={}for H,P in ipairs({0;
.4;
1})do 
local r=workspace:Raycast(T["Position"]+(M*P)*.4,Vector3["new"](0,-d["Y"]-6,0),o)if r and r["Position"]["Y"]<Z+1.5 then p[r["Instance"]]=true end
end
if next(p)then z=n:GetPivot()elseif z and(T["Position"]["Y"]<z["Position"]["Y"]-40 and not workspace:Raycast(T["Position"],Vector3["new"](0,-200,0),o))then n:PivotTo(z+Vector3["new"](0,4,0));
((u["AssemblyRootPart"]or u))["AssemblyLinearVelocity"]=Vector3["zero"]end
local v=math["max"](d["X"],d["Z"])+4 
local g=A["Magnitude"]>2 and A["Unit"]or Vector3["new"](0,0,-1)
local F=Vector3["new"](T["Position"]["X"],(Z+1.5)+7,T["Position"]["Z"])+M/2 
local Q=CFrame["lookAt"](F,F+g)for H,e in ipairs(workspace:GetPartBoundsInBox(Q,Vector3["new"](v,14,v+M["Magnitude"]),B))do 
local z=e:FindFirstAncestorOfClass("Model")if e~=workspace["Terrain"]and(not p[e]and not((z and z:FindFirstChildOfClass("Humanoid"))))then e["CanCollide"]=false P[e]=r end
end
for H in pairs(P)do if p[H]then P[H]=0 elseif((H["Position"]-T["Position"]))["Magnitude"]<H["Size"]["Magnitude"]/2+v then P[H]=r end
end
R(r-.5)end
local function n()if r then r:Disconnect()r=nil end
R(math["huge"])end
s:Add(n)e:AddToggle({["Name"]="Vehicle Ghost";
["Flag"]="Drive_Ghost",["Default"]=false;
["Callback"]=function(H)if not H then n()elseif not r then r=(game:GetService("RunService"))["Stepped"]:Connect(u)end
end})end
do 
local P=((wT:AddTab("Dangerous","⚠",{["Order"]=8})):Split())P:AddSection("Auto Drive")
local r,e,z,R,B=nil,14,100,10,false 
local o,u,n,i=3,400,250,0 
local N,T=nil,nil 
local function d()
local H={}for P,r in ipairs((game:GetService("Players")):GetPlayers())do if r~=x then H[#H+1]=r["Name"]end
end
if#H==0 then H[1]="-"end
return H end
local function C()
local H=r and(game:GetService("Players")):FindFirstChild(r)return H and(H["Character"]and H["Character"]:FindFirstChild("HumanoidRootPart"))end
local function A()
local H=x["Character"]and x["Character"]:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]return P and P:FindFirstAncestorOfClass("Model"),P end
local function M()if T then T:Disconnect()T=nil end
end
local function Z()if N then N:Disconnect()N=nil end
end
local function p(H,P)
local r=RaycastParams["new"]()r["FilterType"]=Enum["RaycastFilterType"]["Exclude"]r["RespectCanCollide"]=true 
local function e(P)
local e={workspace:FindFirstChild("SpawnedVehicles"),H}for H,P in ipairs((game:GetService("Players")):GetPlayers())do if P["Character"]then e[#e+1]=P["Character"]end
end
r["FilterDescendantsInstances"]=e 
local z=workspace:Raycast(P+Vector3["new"](0,6,0),Vector3["new"](0,-40,0),r)return z and z["Position"]["Y"]end
local z=(H:GetPivot())["Position"]
local R=e(z)
local B=math["clamp"](R and z["Y"]-R or 2,.5,8)return function(r,z,R)
local o=e(r)r=Vector3["new"](r["X"],o and o+B or r["Y"],r["Z"])H:PivotTo(CFrame["lookAt"](r,r+z))
local u=P["AssemblyRootPart"]or P u["AssemblyLinearVelocity"]=R u["AssemblyAngularVelocity"]=Vector3["zero"]end
end
local function v(H)return Vector3["new"](H["X"],0,H["Z"])end
local function F()
local H,P=A()
local r=C()if not((H and r))then return "ขึ้นรถและเลือกชื่อก่อน"end
local R=(H:GetPivot())["Position"]-r["Position"]if(v(R))["Magnitude"]>60 then return "อยู่ไกลไป กดขับไปหาก่อน"end
local B,o,u=math["atan2"](R["Z"],R["X"]),math["max"]((v(R))["Magnitude"],8),p(H,P)T=(game:GetService("RunService"))["Heartbeat"]:Connect(function(P)
local r=C()if not((r and A()==H))then M()return end
o+=((e-o))*math["min"](P*2,1)B+=(z/o)*P 
local R=r["Position"]+Vector3["new"](math["cos"](B)*o,0,math["sin"](B)*o)
local n=Vector3["new"](-math["sin"](B),0,math["cos"](B))u(R,n,n*z)end)end
local function Q()
local H,P=A()if not((H and C()))then return "ขึ้นรถและเลือกชื่อก่อน"end
local r,e,T=p(H,P),false,0 
local d,x=nil,false N=(game:GetService("RunService"))["Heartbeat"]:Connect(function(N)if A()~=H then Z()return end
local M=C()
local p=P["AssemblyRootPart"]or P if not M then return end
local g=(H:GetPivot())["Position"]
local F=M["Parent"]:FindFirstChildOfClass("Humanoid")if B and(F and not((F["Sit"]or F["SeatPart"])))then 
local P=v(M["Position"]-g)if P["Magnitude"]<=80 then e=false if not d then d,x=P["Magnitude"]>1 and P["Unit"]or-(v((H:GetPivot())["LookVector"]))["Unit"],false end
if not x and P:Dot(d)<-3 then x=true elseif x and P["Magnitude"]>=22 then d,x=P["Unit"],false end
local R=x and-d or d 
local B=g+(R*z)*math["min"](N,.033333333333333333)r(Vector3["new"](B["X"],M["Position"]["Y"],B["Z"]),d,R*z)return end
e=true end
d=nil 
local Q=v(M["AssemblyLinearVelocity"])
local X=M["Position"]+((Q["Magnitude"]>8 and(Q*n)/1000+Q["Unit"]*i or Vector3["zero"]))
local I=(v(X-g))["Magnitude"]if I>math["max"](R,20)then e=true end
if not e then return end
if I<=math["max"](20,(u*N)*2)then T+=((o*math["pi"])*2)*N H:PivotTo(CFrame["new"](X+Vector3["new"](0,1,0))*CFrame["Angles"](T*1.37,T,T*.73))p["AssemblyLinearVelocity"]=Vector3["zero"]p["AssemblyAngularVelocity"]=Vector3["zero"]return end
local L=(v(X-g))["Unit"]
local S=math["min"](u*N,I)
local Y=g+L*S 
local c=g["Y"]+((M["Position"]["Y"]-g["Y"]))*math["min"](S/math["max"](I,1),1)r(Vector3["new"](Y["X"],c,Y["Z"]),L,L*u)end)end
s:Add(function()M()Z()end)P:AddDropdown({["Name"]="Target player",["Options"]=d(),["Refresh"]=d,["Callback"]=function(H)r=H end})P:AddToggle({["Name"]="Auto drive to player";
["Callback"]=function(P)Z()if not P then return end
if H["IsFarming"]()then wT:Notify("Auto Drive",y["tr"]("ปิดฟาร์มก่อน"),4,g["Bad"])return end
M()
local r=Q()if r then wT:Notify("Auto Drive",r,4,g["Bad"])end
end})P:AddToggle({["Name"]="Orbit around player";
["Callback"]=function(P)M()if not P then return end
if H["IsFarming"]()then wT:Notify("Auto Drive",y["tr"]("ปิดฟาร์มก่อน"),4,g["Bad"])return end
Z()
local r=F()if r then wT:Notify("Auto Drive",r,4,g["Bad"])end
end})P:AddToggle({["Name"]="Ram if on foot";
["Flag"]="Drive_Ram";
["Default"]=false,["Callback"]=function(H)B=H end})P:AddSlider({["Name"]="Orbit radius",["Min"]=10;
["Max"]=30;
["Default"]=e,["Callback"]=function(H)e=H end})P:AddSlider({["Name"]="Drive speed";
["Min"]=15,["Max"]=300,["Default"]=z,["Callback"]=function(H)z=H end})P:AddSlider({["Name"]="Spin turns per second",["Min"]=1,["Max"]=10;
["Default"]=o,["Callback"]=function(H)o=H end})P:AddSlider({["Name"]="Lead time ms";
["Min"]=0,["Max"]=1500;
["Default"]=n;
["Callback"]=function(H)n=H end})P:AddSlider({["Name"]="Lead extra studs",["Min"]=-30,["Max"]=50;
["Default"]=i;
["Callback"]=function(H)i=H end})P:AddSlider({["Name"]="Chase speed",["Min"]=100,["Max"]=1000,["Default"]=u;
["Callback"]=function(H)u=H end})P:AddSlider({["Name"]="Follow when farther than",["Min"]=0;
["Max"]=500;
["Default"]=R,["Callback"]=function(H)R=H end})end
end
e:AddSection("Boot speed Car")do 
local H=1.008 
local P={["on"]=false;
["target"]=150,["accel"]=5000}
local function r()
local H=x["Character"]and x["Character"]:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]
local r=P and((P["AssemblyRootPart"]or P))if r and(r:IsA("BasePart")and not r["Anchored"])then return r,P end
end
local z 
local function R(e)if not P["on"]or P["target"]<=0 then return end
local z,R=r()if not z then return end
if((R["ThrottleFloat"]or 0))<=.05 then return end
local B=z["CFrame"]["LookVector"]
local o=Vector3["new"](B["X"],0,B["Z"])if o["Magnitude"]<.01 then return end
o=o["Unit"]
local u=z["AssemblyLinearVelocity"]
local n=(Vector3["new"](u["X"],0,u["Z"])):Dot(o)
local i=P["target"]/H 
local N=math["min"](i,math["max"](n,0)+((P["accel"]/H))*math["clamp"](e,.0041666666666666666,.1))if N<n then N=n end
local T=o*N z["AssemblyLinearVelocity"]=Vector3["new"](T["X"],math["clamp"](u["Y"],-12,12),T["Z"])end
s:Add(function()if z then z:Disconnect()z=nil end
end)
local B=L("TextButton",{["Name"]="VX_BootFloat";
["AnchorPoint"]=Vector2["new"](0,.5),["Position"]=UDim2["new"](0,X(20),.62,0),["Size"]=UDim2["fromOffset"](X(110),X(46)),["BackgroundColor3"]=g["Panel"];
["BackgroundTransparency"]=.05,["AutoButtonColor"]=false,["Text"]="";
["Visible"]=false;
["ZIndex"]=50,["Parent"]=ET},{S(12);
Y(g["Accent"],1.5)})
local o=m({["Text"]="⚡ BOOST";
["TextScaled"]=true;
["TextXAlignment"]=Enum["TextXAlignment"]["Center"];
["Position"]=UDim2["fromOffset"](0,X(6));
["Size"]=UDim2["new"](1,0,1,-X(12));
["ZIndex"]=51,["Parent"]=B},{L("UITextSizeConstraint",{["MaxTextSize"]=X(15),["MinTextSize"]=X(10)})})
local function u()B["BackgroundColor3"]=P["on"]and g["Accent"]or g["Panel"]o["Text"]=P["on"]and y["pick"]("⚡ บูสต์: เปิด","⚡ BOOST: ON")or y["pick"]("⚡ บูสต์: ปิด","⚡ BOOST: OFF")o["TextColor3"]=P["on"]and Color3["fromRGB"](255,255,255)or g["SubText"]end
local n=e:AddToggle({["Name"]="Boot speed Car (on/off)";
["Flag"]="Boot_On";
["Default"]=false,["Callback"]=function(H)P["on"]=H and true or false if P["on"]and not z then z=d["Heartbeat"]:Connect(R)elseif not P["on"]and z then z:Disconnect()z=nil end
u()end})table["insert"](y["_hooks"],function()pcall(u)end)
local function i()n:Set(not P["on"])end
e:AddLabel("PC: press X to toggle")
local N,C,A,M=false,nil,nil,false B["InputBegan"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then N,M,C,A=true,false,H["Position"],B["Position"]end
end)s:Add(T["InputChanged"]:Connect(function(H)if N and((H["UserInputType"]==Enum["UserInputType"]["MouseMovement"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]))then 
local P=H["Position"]-C if math["abs"](P["X"])+math["abs"](P["Y"])>6 then M=true end
B["Position"]=UDim2["new"](A["X"]["Scale"],A["X"]["Offset"]+P["X"],A["Y"]["Scale"],A["Y"]["Offset"]+P["Y"])end
end))s:Add(T["InputEnded"]:Connect(function(H)if N and((H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]))then N=false if not M then i()end
end
end))e:AddToggle({["Name"]="ปุ่มลอยมือถือ (Boot)",["Flag"]="Boot_Float",["Default"]=false;
["Callback"]=function(H)B["Visible"]=H and true or false end})e:AddSlider({["Name"]="Boot speed";
["Flag"]="Boot_Speed",["Min"]=0,["Max"]=340,["Default"]=150,["Suffix"]=" km/h";
["Callback"]=function(H)P["target"]=math["clamp"](tonumber(H)or 0,0,340)end})s:Add(T["InputBegan"]:Connect(function(H,P)if P then return end
if H["KeyCode"]==Enum["KeyCode"]["X"]then i()end
end))u()end
e:AddSection("Money Lock")e:AddToggle({["Name"]="Stop farming at target";
["Flag"]="Work_Lock";
["Default"]=H["Settings"]["LockMoneyEnabled"]==true,["Callback"]=function(P)H["SetLockMoney"](P)end})e:AddInput({["Name"]="Target money";
["Default"]=tostring(H["Settings"]["LockMoneyTarget"]or 100000),["Placeholder"]="100000";
["Callback"]=function(P)if not H["SetLockMoneyTarget"](P)then wT:Notify("Target money","Invalid number",2,g["Bad"])end
end})e:AddSection("Vehicle Care")
local R=e:AddLabel("...")e:AddToggle({["Name"]="Auto refuel",["Flag"]="Care_Fuel";
["Default"]=H["Settings"]["AutoRefuel"]==true;
["Callback"]=function(P)H["SetAutoRefuel"](P)end})e:AddSlider({["Name"]="Refuel below",["Flag"]="Care_FuelAt",["Min"]=0;
["Max"]=100;
["Default"]=H["Settings"]["RefuelBelow"]or 20,["Suffix"]=" %",["Callback"]=function(P)H["SetRefuelBelow"](P)end})e:AddToggle({["Name"]="Auto repair";
["Flag"]="Care_Repair",["Default"]=H["Settings"]["AutoRepair"]==true;
["Callback"]=function(P)H["SetAutoRepair"](P)end})e:AddSlider({["Name"]="Repair below",["Flag"]="Care_RepairAt",["Min"]=0,["Max"]=100;
["Default"]=H["Settings"]["RepairBelow"]or 50;
["Suffix"]=" %",["Callback"]=function(P)H["SetRepairBelow"](P)end})e:AddLabel("Below 80% top speed drops  -  below 50% power halves  -  tank/repair kit ฿1,000")Z["spawn"](function()while ET and ET["Parent"]do pcall(function()R:Set(H["GetCareStatus"]())end)Z["wait"](1)end
end)z:AddSection("Quests")z:AddToggle({["Name"]="Auto claim quests",["Flag"]="Work_Quests",["Default"]=H["Settings"]["AutoClaimQuests"]~=false;
["Callback"]=function(P)H["SetAutoClaimQuests"](P)end})z:AddButton({["Name"]="Claim all quests now";
["Callback"]=function()Z["spawn"](function()
local P=H["ClaimAllQuests"]()wT:Notify("Quests",P>0 and("Claimed "..P)or "Nothing to claim",3)end)end})z:AddSection("Auto Join")z:AddToggle({["Name"]="Auto pass menus";
["Flag"]="Work_AutoPass";
["Default"]=H["Settings"]["AutoPassMenu"]~=false;
["Callback"]=function(P)H["SetAutoPassMenu"](P)end})z:AddSection("1v1 Money Transfer")do 
local P=game:GetService("ReplicatedStorage")
local r=require(P:WaitForChild("NetSeal"))
local e=P:WaitForChild("GameRemotes")
local R=e:WaitForChild("Duel")
local B=game:GetService("HttpService")
local o=game:GetService("TeleportService")
local u="VEXORA/xfer_state_"..(x["Name"]..".json")
local n="_"..x["Name"]
local N={["on"]=false,["role"]="Receiver";
["partners"]={},["bet"]=10000;
["total"]=100000,["done"]=0;
["races"]=0;
["st"]=nil;
["note"]=y["pick"]("พร้อม","Ready")}pcall(function()if isfile and isfile(u)then 
local H=B:JSONDecode(readfile(u))N["done"],N["races"]=tonumber(H["done"])or 0,tonumber(H["races"])or 0 if H["role"]=="Sender"or H["role"]=="Receiver"then N["role"],N["roleLocked"],N["rolePartner"]=H["role"],true,H["partner"]end
end
end)
local function T()pcall(function()writefile(u,B:JSONEncode({["done"]=N["done"],["races"]=N["races"],["role"]=N["roleLocked"]and N["role"]or nil,["partner"]=N["roleLocked"]and N["rolePartner"]or nil}))end)end
pcall(function()(getgenv())["_dbgXF"]=N end)N["roleMode"]="Auto"N["press"]=function(P)
local r=H["Hub"]if r and r["TriggerPrompt"]then r["TriggerPrompt"](P)else pcall(fireproximityprompt,P)end
end
N["money"]=function(H)if H==math["huge"]then return "∞"end
local P=tostring(math["floor"](tonumber(H)or 0))
local r=1 while r>0 do P,r=P:gsub("^(%d+)(%d%d%d)","%1,%2")end
return P end
N["resolveRole"]=function()if N["roleMode"]~="Auto"then N["role"]=N["roleMode"]return true end
if N["roleLocked"]and N["rolePartner"]==N["partners"][1]then return true end
local H for P,r in ipairs(i:GetPlayers())do if r~=x and r["Name"]==N["partners"][1]then H=r end
end
if not H then return false end
local P,r=tonumber(x:GetAttribute("Cash"))or 0,tonumber(H:GetAttribute("Cash"))or 0 if P==r then N["role"]=x["Name"]:lower()<H["Name"]:lower()and "Sender"or "Receiver"else N["role"]=P>r and "Sender"or "Receiver"end
N["roleLocked"],N["rolePartner"]=true,N["partners"][1]T()return true end
local function C(H)N["note"]=H end
local function A()return workspace:GetServerTimeNow()end
local function M()return x["Character"]end
local function p()
local H=M()return H and H:FindFirstChildOfClass("Humanoid")end
local function v()
local H=M()return H and H:FindFirstChild("HumanoidRootPart")end
local function g(H)for w,D in ipairs(N["partners"])do if D:lower()==(tostring(H)):lower()then return true end
end
return false end
local function F()for H,P in ipairs(i:GetPlayers())do if P~=x and g(P["Name"])then return P end
end
end
local function Q()
local H=v()return H and H["Position"]["X"]<-11000 end
local function X()
local P=H["Hub"]if P and P["Settings"]then P["Settings"]["AutoGrabFarm"],P["Settings"]["AutoFoodDelivery"],P["Settings"]["AutoGrabRide"]=false,false,false end
end
local function I(H,P,r)
local e=os["clock"]()while N["on"]and os["clock"]()-e<((r or 40))do 
local r,e=p(),v()if not((r and e))then Z["wait"](.5)else if r["SeatPart"]then r["Sit"]=false r:ChangeState(Enum["HumanoidStateType"]["Jumping"])Z["wait"](.4)end
if((Vector3["new"](e["Position"]["X"],0,e["Position"]["Z"])-Vector3["new"](H["X"],0,H["Z"])))["Magnitude"]<=P then return true end
r:MoveTo(Vector3["new"](H["X"],e["Position"]["Y"],H["Z"]))Z["wait"](.3)end
end
return false end
local function L()
local H=(getgenv())["VEXORA_REEXEC"]or(getgenv())["_VEXORAScriptLoader"]if H and queue_on_teleport then pcall(queue_on_teleport,H)end
end
local function S(H)
local P=workspace["Map"]["DragLobby"]["Arenas"]:FindFirstChild("Arena"..H)if not P then return nil end
local r,e,z="",nil,nil for H,P in ipairs(P:GetDescendants())do if P:IsA("TextLabel")then 
local H=P["Text"]
local R=H:match("^LANE 1%s%s%s(.+)$")if R then e=R end
local B=H:match("^LANE 2%s%s%s(.+)$")if B then z=B end
if H:find("OPEN",1,true)or H:find("WAITING",1,true)or H:find("BETTING",1,true)or H:find("RACING",1,true)or H:find("PICKING",1,true)or H:find("FINISHED",1,true)then r=H end
end
end
if e=="—"or e=="-"then e=nil end
if z=="—"or z=="-"then z=nil end
return r,e,z,P end
local Y=function()return N["role"]=="Sender"and 1 or 2 end
local function c()
local H=x["Name"]for w=1,4,1 do 
local D,E,P=S(w)if D then if E and(g(E)and((not P or P==H)))then return w,2 end
if P and(g(P)and((not E or E==H)))then return w,1 end
if E==H and not P then return w,1 end
if P==H and not E then return w,2 end
end
end
for H=1,4,1 do 
local P,r,e=S(H)if P and(not r and(not e and P:find("OPEN",1,true)))then return H,Y()end
end
end
R["OnClientEvent"]:Connect(function(H,P)if H=="State"and type(P)=="table"then N["st"]=P elseif H=="Clear"then N["st"]=nil end
end)
local function J()return math["max"](0,((N["cooldownEnds"]or 0))-A())end
local function V()if F()then return true end
local H if N["roleMode"]~="Auto"or(N["roleLocked"]and N["rolePartner"]==N["partners"][1])then H=N["role"]=="Receiver"else H=x["Name"]:lower()>(tostring(N["partners"][1])):lower()end
if not H then C(y["pick"]("รอคู่เข้าเซิร์ฟนี้","Waiting for partner in this server"))return false end
local P,r=pcall(function()return x:GetFriendsOnline(200)end)if P and type(r)=="table"then for H,P in ipairs(r)do if g(P["UserName"]or "")and(P["PlaceId"]==game["PlaceId"]and(P["GameId"]and P["GameId"]~=game["JobId"]))then C(y["pick"]("กำลังย้ายไปเซิร์ฟของคู่","Joining partner's server"))L()pcall(function()o:TeleportToPlaceInstance(game["PlaceId"],P["GameId"],x)end)Z["wait"](15)return false end
end
end
C(y["pick"]("หาคู่ไม่เจอ (ต้องเป็นเพื่อนกัน และออนไลน์ในเกมนี้)","Partner not found online (add as friend, same game)"))return false end
local function j()
local H=workspace["Map"]["DragLobbyGate"]:FindFirstChild("Npc")
local P=H and H:FindFirstChild("HumanoidRootPart")
local r=P and P:FindFirstChildOfClass("ProximityPrompt")if not r then C(y["pick"]("หาประตูล็อบบี้ไม่เจอ","Lobby gate not found"))return false end
C(y["pick"]("กำลังเดินไปประตูล็อบบี้แข่ง","Walking to the Drag Lobby gate"))if not I(P["Position"],7,60)then return false end
local e=os["clock"]()while N["on"]and os["clock"]()-e<60 do 
local H=F()
local r=H and(H["Character"]and H["Character"]:FindFirstChild("HumanoidRootPart"))if not H then return false end
if r and((r["Position"]-P["Position"]))["Magnitude"]<14 then break end
C(y["pick"]("ถึงประตูแล้ว รอคู่มาถึง","At the gate - waiting for partner"))Z["wait"](.3)end
local z=math["floor"](A()/3)*3+3 while A()<z do Z["wait"]()end
C(y["pick"]("เข้าล็อบบี้พร้อมกัน","Entering the lobby together"))L()N["press"](r)Z["wait"](15)return false end
local function U()
local H=workspace["Map"]["DragLobby"]["Hub"]:FindFirstChild("CityNpc")
local P=H and(H:FindFirstChild("Npc")and H["Npc"]:FindFirstChild("HumanoidRootPart"))
local r=P and P:FindFirstChildOfClass("ProximityPrompt")if not r then return end
I(P["Position"],7,40)L()N["press"](r)Z["wait"](15)end
local function l(P)
local r=workspace["Map"]["DragLobby"]["Arenas"]:FindFirstChild("Arena"..tostring(P["track"]or 1))
local e=p()
local z=e and e["SeatPart"]if not((r and z))then return end
local R=z:FindFirstAncestorOfClass("Model")while R and(R["Parent"]and R["Parent"]:IsA("Model"))do R=R["Parent"]end
local B=R and((R:FindFirstChild("Chassis")or R["PrimaryPart"]or z))
local o=r:GetAttribute("Frame")
local u=r:GetAttribute("FinishZ")or-1435.714 if not((R and(B and typeof(o)=="CFrame")))then return end
local n=(R:GetPivot())["Position"]
local i=o:PointToWorldSpace(Vector3["new"]((o:PointToObjectSpace(n))["X"],0,u-12))
local T=Vector3["new"](i["X"]-n["X"],0,i["Z"]-n["Z"])
local C=T["Magnitude"]T=T["Unit"]
local A=150 pcall(function()A=H["Hub"]["GetVehicleTunedMaxKmh"](R)end)N["lastTop"]=A 
local x=(A*.98)/1.008 
local M,Z,v=n,0,0 
local g=os["clock"]()while N["on"]and(v<C and(N["st"]and N["st"]["state"]=="race"))do 
local H=d["Heartbeat"]:Wait()Z=math["min"](x,Z+260*H)v=v+Z*H M=n+T*v R:PivotTo(CFrame["lookAt"](M,M+T))B["AssemblyLinearVelocity"]=T*Z end
N["lastDrive"]={["sec"]=os["clock"]()-g,["dist"]=v;
["total"]=C,["vTop"]=x}end
local function b(H)
local P={"TOURER350";
"XMAX23G","XMAX23W";
"XMAX";
"MAXI250";
"NMAX20","FK8T","FK8"}
local r={}for H,P in ipairs(H or{})do r[P["id"]]=true end
for H,w in ipairs(P)do if r[w]then return w end
end
return H and(H[1]and H[1]["id"])end
local function h(H)
local P={}for H,r in ipairs(H or{})do P[r["id"]]=true end
for H,w in ipairs({"WAVE_SILVER","WAVE_BARE","FINO115"})do if P[w]then return w end
end
return H and(H[#H]and H[#H]["id"])end
local function O()
local H,P=c()if not H then C(y["pick"]("สนามเต็มทุกสนาม รอว่าง","All arenas busy - waiting"))Z["wait"](1)return end
local e,z,B,o=S(H)
local u=o["Waiting"]:FindFirstChild("Pad"..P)u=u and u:FindFirstChild("Inner")if not u then return end
C(((y["pick"]("สนาม %d เลน %d","Arena %d lane %d"))):format(H,P))if not I(u["Position"],1.2,40)then return end
local n=os["clock"]()
local i,d,A=nil,false,false while N["on"]and os["clock"]()-n<240 do 
local H=N["st"]if H and(H["racers"]and H["me"])then 
local P=H["racers"][3-H["me"]]if P and(not g(P["name"])and H["state"]=="bet")then C(y["pick"]("คนอื่นมายืนแท่น ยกเลิกเดิมพัน","Stranger on the other pad - calling off"))pcall(r["fire"],R,"Cancel",nil)Z["wait"](2)return end
if H["cooldownEnds"]then N["cooldownEnds"]=H["cooldownEnds"]end
if H["state"]=="bet"then 
local e=tonumber(H["cap"])or 0 if e<1 then C(((y["pick"]("รอเกมเปิดเดิมพันอีก %d วิ","Money race cooldown %ds"))):format(math["ceil"](J())))else 
local z=math["floor"](math["min"](N["bet"],10000,e,math["max"](0,N["total"]-N["done"])))if z<1 then N["on"]=false C(y["pick"]("ครบยอดแล้ว หยุดโยก","Done: total reached"))pcall(r["fire"],R,"Cancel",nil)return end
local B=H["racers"][H["me"]]if N["role"]=="Sender"then if B["offer"]~=z then pcall(r["fire"],R,"Offer",z)Z["wait"](.6)elseif P["offer"]==z and not B["ready"]then pcall(r["fire"],R,"Ready",true)Z["wait"](.6)end
else if((P["offer"]or 0))>0 and B["offer"]~=P["offer"]then pcall(r["fire"],R,"Offer",P["offer"])Z["wait"](.6)elseif((P["offer"]or 0))>0 and(B["offer"]==P["offer"]and not B["ready"])then pcall(r["fire"],R,"Ready",true)Z["wait"](.6)end
end
i=B["offer"]C(((y["pick"]("เดิมพัน ฿%s","Betting ฿%s"))):format(tostring(z)))end
elseif H["state"]=="pick"and not d then 
local P=N["role"]=="Sender"and h(H["vehicles"])or b(H["vehicles"])if P then pcall(r["fire"],R,"Pick",P)d=true C(y["pick"]("เลือกรถ ","Picked ")..P)end
elseif H["state"]=="race"and not A then A=true if N["role"]=="Receiver"then C(y["pick"]("กำลังขับเข้าเส้นชัย","Racing to the line"))l(H)else C(y["pick"]("แข่งอยู่ ไอดีส่งเงินจอดนิ่ง","Race on - sender stays still"))end
elseif H["state"]=="result"and(H["result"]and H["id"]~=N["lastId"])then N["lastId"]=H["id"]
local P=H["result"]
local r=tonumber(H["bet"])or 0 if r>0 and P["reason"]~="void"then 
local e=((P["winner"]==H["me"]))==((N["role"]=="Receiver"))if e then N["done"]=N["done"]+r N["races"]=N["races"]+1 T()end
end
C(((y["pick"]("ผล: %s","Result: %s"))):format(P["winner"]==H["me"]and y["pick"]("ชนะ","won")or y["pick"]("แพ้","lost")))Z["wait"](3)N["st"]=nil return elseif H["state"]=="result"then N["st"]=nil return end
end
Z["wait"](.25)end
end
Z["spawn"](function()while ET and ET["Parent"]do pcall(function()H["Hub"]["_xferOn"]=N["on"]end)if N["on"]then 
local H,P=pcall(function()X()if#N["partners"]==0 then C(y["pick"]("เลือกชื่ออีกไอดีก่อน","Pick the other ID first"))Z["wait"](1)return end
if N["done"]>=N["total"]then N["on"]=false C(y["pick"]("ครบยอดแล้ว หยุดโยก","Done: total reached"))return end
N["resolveRole"]()if Q()then if not F()then C(y["pick"]("คู่ไม่อยู่ล็อบบี้นี้ รอสักครู่","Partner not in this lobby - waiting"))
local H=os["clock"]()while N["on"]and(not F()and os["clock"]()-H<25)do Z["wait"](1)end
if not F()then U()end
return end
if J()>0 and not N["st"]then C(((y["pick"]("รอบถัดไปอีก %d วิ","Next money race in %ds"))):format(math["ceil"](J())))Z["wait"](1)return end
O()else if V()then j()end
end
end)if not H then C(y["pick"]("ผิดพลาด: ","Error: ")..tostring(P))Z["wait"](2)end
end
Z["wait"](.5)end
end)z:AddLabel("How to: open VEXORA on both IDs (must be Roblox friends) -> pick the other ID -> pick the total -> press start on both. The richer ID sends automatically.")
local m=z:AddLabel("...")
local t="(pick the other ID)"
local W="Xfer_Partner"..n N["partnerOptions"]=function(H)
local P,r={[x["Name"]]=true;
[t]=true},{t}
local function e(H)if type(H)=="string"and(H~=""and not P[H])then P[H]=true table["insert"](r,H)end
end
e(RT["data"][W])if H then pcall(function()for H,P in ipairs(x:GetFriendsOnline(200))do if P["PlaceId"]==game["PlaceId"]then e(P["UserName"])end
end
end)end
for H,P in ipairs(i:GetPlayers())do e(P["Name"])end
return r end
z:AddDropdown({["Name"]="Other ID",["Flag"]=W;
["Options"]=N["partnerOptions"](false);
["Default"]=t;
["Refresh"]=function()return N["partnerOptions"](true)end;
["Callback"]=function(H)N["partners"]=((H and H~=t))and{H}or{}end})z:AddDropdown({["Name"]="This ID is";
["Flag"]="Xfer_Role2"..n,["Options"]={"Auto (richer ID sends)","Receiver","Sender"};
["Default"]="Auto (richer ID sends)",["Callback"]=function(H)
local P=((H=="Sender"or H=="Receiver"))and H or "Auto"if P~=N["roleMode"]then N["roleLocked"]=false end
N["roleMode"]=P if N["roleMode"]~="Auto"then N["role"]=N["roleMode"]end
end})z:AddDropdown({["Name"]="Bet per race",["Flag"]="Xfer_Bet2"..n;
["Options"]={"Max 10,000";
"5,000","1,000"};
["Default"]="Max 10,000",["Callback"]=function(H)N["bet"]=tonumber(((tostring(H)):gsub("[^%d]","")))or 10000 end})z:AddDropdown({["Name"]="Total to transfer",["Flag"]="Xfer_Total2"..n,["Options"]={"10,000","50,000";
"100,000";
"500,000","1,000,000","All (until I stop)"};
["Default"]="100,000",["Callback"]=function(H)N["total"]=tonumber(((tostring(H)):gsub("[^%d]","")))or math["huge"]end})z:AddToggle({["Name"]="Auto 1v1 transfer loop",["Flag"]="Xfer_On"..n,["Default"]=false,["Callback"]=function(H)N["on"]=H and true or false if N["on"]then X()else N["roleLocked"]=false T()end
end})z:AddButton({["Name"]="Reset transferred counter",["Callback"]=function()N["done"],N["races"]=0,0 T()end})Z["spawn"](function()while ET and ET["Parent"]do pcall(function()
local H if N["roleMode"]=="Auto"and not((N["roleLocked"]and N["rolePartner"]==N["partners"][1]))then H=y["pick"]("รอดูว่าใครเงินเยอะ","role: auto")elseif N["role"]=="Sender"then H=y["pick"]("ส่งเงินให้ ","sending to ")..((N["partners"][1]or "?"))else H=y["pick"]("รับเงินจาก ","receiving from ")..((N["partners"][1]or "?"))end
local P=N["on"]and y["pick"]("🟢 ทำงาน","🟢 On")or y["pick"]("⚪ ปิด","⚪ Off")m:Set(((y["pick"]("%s  ·  %s  ·  โยกแล้ว ฿%s / ฿%s (%d รอบ)  ·  %s","%s  ·  %s  ·  moved ฿%s / ฿%s (%d races)  ·  %s"))):format(P,H,N["money"](N["done"]),N["money"](N["total"]),N["races"],N["note"]))end)Z["wait"](.5)end
end)end
local B,o=r:Split()B:AddSection("Piston Shop")
local u=B:AddLabel("...")B:AddButton({["Name"]="📋 Job ID: "..(game["JobId"]:sub(1,18).."...");
["Callback"]=function()
local H=pcall(function()((setclipboard or toclipboard or set_clipboard))(game["JobId"])end)wT:Notify("Job ID",H and("คัดลอกแล้ว: "..game["JobId"])or game["JobId"],4,H and g["Good"]or g["Bad"])end})B:AddToggle({["Name"]="Auto buy piston";
["Flag"]="Shop_AutoBuy";
["Default"]=H["Settings"]["AutoBuyPiston"]==true,["Callback"]=function(P)H["SetAutoBuyPiston"](P)end})B:AddToggle({["Name"]="Auto hop servers for piston";
["Flag"]="Shop_AutoHop",["Default"]=H["Settings"]["AutoHopPiston"]==true;
["Callback"]=function(P)if H["SetAutoHopPiston"]then H["SetAutoHopPiston"](P)end
end})B:AddToggle({["Name"]="จำกัดจำนวนลูกสูบที่ซื้อ";
["Flag"]="Shop_LimitOn";
["Default"]=H["Settings"]["PistonBuyLimitOn"]==true,["Callback"]=function(P)if P~=((H["Settings"]["PistonBuyLimitOn"]==true))then H["ResetPistonBought"]()end
H["SetPistonBuyLimitOn"](P)end})B:AddSlider({["Name"]="จำนวนที่ต้องการ (ลูก)",["Flag"]="Shop_Limit",["Min"]=1;
["Max"]=20,["Default"]=H["Settings"]["PistonBuyLimit"]or 2;
["Callback"]=function(P)H["SetPistonBuyLimit"](P)end})B:AddToggle({["Name"]="หาเซิร์ฟอย่างเดียว ไม่ซื้อ (เปิดคู่ Auto hop)";
["Flag"]="Shop_FindOnly",["Default"]=H["Settings"]["PistonFindOnly"]==true,["Callback"]=function(P)H["SetPistonFindOnly"](P)end})B:AddToggle({["Name"]="Auto install piston",["Flag"]="Shop_AutoInstall",["Default"]=H["Settings"]["AutoInstallPiston"]==true;
["Callback"]=function(P)H["SetAutoInstallPiston"](P)end})B:AddButton({["Name"]="Buy now (remote)",["Callback"]=function()Z["spawn"](function()
local P,r,e=H["BuyPistonNow"]()if P then wT:Notify("Piston Shop","Bought "..(tostring(e or "")..(" mm ("..(tostring(r)..")"))),4,g["Good"])else wT:Notify("Piston Shop",tostring(r or "Failed"),4,g["Bad"])end
end)end})B:AddButton({["Name"]="ติดตั้งลูกสูบที่มี (ทันที)",["Callback"]=function()Z["spawn"](function()
local P,r=H["InstallPistonNow"]()wT:Notify("Piston Shop",tostring(r or(P and "ติดตั้งแล้ว"or "ติดตั้งไม่สำเร็จ")),4,P and g["Good"]or g["Bad"])end)end})B:AddSection("Pistons to buy")
local n=H["GetPistonSelection"]()for P,r in ipairs(H["PistonOptions"])do B:AddToggle({["Name"]=r;
["Flag"]="Shop_Piston"..P,["Default"]=n[r]==true;
["Callback"]=function(P)n[r]=P or nil if next(n)==nil then n[H["PistonOptions"][1]]=true end
H["SetPistonSelection"](n)end})end
o:AddSection("Helmet Room")
local N=o:AddCard(X(190))N["ClipsDescendants"]=true 
local C=L("ViewportFrame",{["Position"]=UDim2["fromOffset"](6,6),["Size"]=UDim2["new"](1,-12,1,-12);
["Parent"]=N})H["SetPreviewViewport"](C)
local A=o:AddLabel("...")
local M=H["GetHelmetOptions"]()if#M>0 then o:AddDropdown({["Name"]="Helmet";
["Flag"]="Shop_Helmet";
["Options"]=M,["Default"]=M[1],["Callback"]=function(P)H["SelectHelmet"](P)end})end
o:AddButton({["Name"]="Wear helmet",["Callback"]=function()Z["spawn"](function()
local P,r=H["WearHelmet"]()wT:Notify("Helmet",P and "Equipped"or tostring(r or "Failed"),3,P and g["Good"]or g["Bad"])end)end})o:AddButton({["Name"]="Toggle visor";
["Callback"]=function()Z["spawn"](H["ToggleVisor"])end})o:AddButton({["Name"]="Remove helmet",["Callback"]=function()Z["spawn"](function()
local P,r=H["RemoveHelmet"]()wT:Notify("Helmet",P and "Removed"or tostring(r or "Failed"),3,P and g["Good"]or g["Bad"])end)end})o:AddButton({["Name"]="Reset preview angle";
["Callback"]=function()H["ResetPreviewAngle"]()end})o:AddButton({["Name"]="Popout 3D preview",["Callback"]=function()H["TogglePopoutPreview"]()end})
local p=false r["OnShow"]=function()if p then return end
p=true Z["spawn"](function()while p do u:Set(H["GetPistonStatus"]())A:Set(H["GetHelmetStatus"]())Z["wait"](1)end
end)end
r["OnHide"]=function()p=false end
s:Add(function()p=false end)
local v=wT:AddTab("Settings","⚙",{["Order"]=9})
local F=setfpscap or set_fps_cap or(getgenv and(getgenv())["setfpscap"])
local Q=false 
local I=30 
local function c()if not F then return end
pcall(F,Q and I or 0)end
local J,V=v:Split()J:AddSection("Performance")if not F then J:AddLabel("This executor has no setfpscap")else J:AddToggle({["Name"]="Lock FPS",["Flag"]="Set_FpsOn",["Default"]=false,["Callback"]=function(H)Q=H and true or false c()wT:Notify("FPS",Q and(y["tr"]("FPS locked at")..(" "..I))or y["tr"]("FPS unlocked (device max)"),2,g["Good"])end})J:AddSlider({["Name"]="Set FPS";
["Flag"]="Set_FpsTarget";
["Min"]=15,["Max"]=240,["Step"]=5;
["Default"]=30;
["Suffix"]=" fps";
["Callback"]=function(H)I=math["clamp"](math["floor"](tonumber(H)or 30),15,240)if Q then c()end
end})J:AddLabel("Off = unlocked (device max)  On = locked to slider: 30 mobile (cool), 144-240 PC")c()end
wT["_afk"]={["on"]=false,["tok"]=0}RT["data"]["Set_No3D"]=nil wT["_afk"]["tg"]=J:AddToggle({["Name"]="No Render 3D (AFK)";
["Flag"]="Set_No3D";
["Default"]=false,["Callback"]=function(H)
local P=wT["_afk"]P["on"]=H and true or false P["tok"]=P["tok"]+1 P["r3d"]=pcall(function()(game:GetService("RunService")):Set3dRenderingEnabled(not P["on"])end)if P["gui"]then pcall(function()P["gui"]:Destroy()end)P["gui"]=nil end
if not P["on"]then return end
local r=Instance["new"]("ScreenGui")r["Name"],r["ResetOnSpawn"],r["IgnoreGuiInset"],r["DisplayOrder"]="VX_AFK",false,true,ET["DisplayOrder"]-1 
local e=Instance["new"]("TextButton")e["Size"],e["BackgroundColor3"],e["BorderSizePixel"],e["Text"],e["AutoButtonColor"],e["Parent"]=UDim2["fromScale"](1,1),Color3["new"](0,0,0),0,"",false,r e["Activated"]:Connect(function()if P["tg"]then P["tg"]:Set(false)end
end)
local z=Instance["new"]("TextLabel")z["Size"],z["Position"],z["AnchorPoint"]=UDim2["fromScale"](.9,.7),UDim2["fromScale"](.5,.5),Vector2["new"](.5,.5)z["BackgroundTransparency"],z["TextColor3"],z["Font"],z["TextScaled"]=1,Color3["fromRGB"](235,225,255),Enum["Font"]["GothamBold"],true z["Parent"]=e 
local R=Instance["new"]("UITextSizeConstraint")R["MaxTextSize"],R["Parent"]=30,z r["Parent"]=f P["gui"]=r 
local B=P["tok"]Z["spawn"](function()
local H=(game:GetService("Players"))["LocalPlayer"]while P["tok"]==B and r["Parent"]do 
local r=wT["Hub"]or{}
local e=r["_trk"]or{}
local R=math["max"](1,os["time"]()-((e["t0"]or os["time"]())))
local B=((tonumber(H:GetAttribute("DeliveryEarned"))or 0))-((e["earned0"]or 0))if((e["earned0"]or 0))<=0 or B<0 then B=e["fees"]or 0 end
local o=e["jobs"]or 0 z["Text"]=(("VEXORA AFK  ("..(y["tr"]("tap to close")..")\n\n%s  %d   (%.1f/%s)\n%s  ฿%s   (฿%s/%s)\n%s  %02d:%02d:%02d\n%s  %s   %s  %s\n%s  ฿%s\n%s  %d / %d%s"))):format(y["tr"]("Jobs"),o,(o*3600)/R,y["tr"]("hr"),y["tr"]("Earned"),tostring(math["floor"](B)),tostring(math["floor"]((B*3600)/R)),y["tr"]("hr"),y["tr"]("Farm time"),math["floor"](R/3600),math["floor"]((R%3600)/60),R%60,y["tr"]("Status"),tostring(H:GetAttribute("DeliveryState")or "-"),y["tr"]("Rating"),tostring(H:GetAttribute("DeliveryRating")or "-"),y["tr"]("Cash"),tostring(H:GetAttribute("Cash")or "-"),y["tr"]("Stall fixes"),r["_stalls"]or 0,r["_invokeTimeouts"]or 0,P["r3d"]and ""or("\n"..y["tr"]("(3D off not supported here)")))..("\n"..(y["tr"]("Admin")..("  "..((r["StaffPresent"]and("🚨 "..#((r["DetectedStaffList"]or{})))or("✅ "..y["tr"]("Clear")))))))Z["wait"](1)end
end)end})J:AddLabel("Black screen + live farm stats, 3D world not drawn (cooler, less battery)")
local j=game:GetService("Lighting")
local U,l=pcall(function()return(settings())["Rendering"]end)l=U and l or nil 
local b=0 
local h,O,t,W={},{},{},{}
local K={["mat"]={};
["sa"]={};
["light"]={},["misc"]={},["conn"]=nil}
local G={["Brightness"]=j["Brightness"],["GlobalShadows"]=j["GlobalShadows"];
["Tech"]=select(2,pcall(gethiddenproperty,j,"Technology"));
["Quality"]=l and l["QualityLevel"]or nil}
local function a()b=b+1 for H,w in ipairs(h)do pcall(function()w:Destroy()end)end
h={}for H,P in pairs(O)do pcall(function()H["Enabled"]=P end)end
O={}for H,P in pairs(t)do pcall(function()H["Enabled"]=P end)end
t={}for H,P in pairs(W)do pcall(function()H["Transparency"]=P end)end
W={}if K["conn"]then K["conn"]:Disconnect()K["conn"]=nil end
shared["__vxGfxLite"]=nil for H,P in pairs(K["mat"])do pcall(function()H["Material"],H["Reflectance"],H["CastShadow"]=P[1],P[2],P[3]end)end
for H,P in pairs(K["sa"])do pcall(function()if P["Parent"]then H["Parent"]=P end
end)end
for H,P in pairs(K["light"])do pcall(function()H["Enabled"]=P end)end
for H=#K["misc"],1,-1 do pcall(K["misc"][H])end
K["mat"],K["sa"],K["light"],K["misc"]={},{},{},{}pcall(function()j["Brightness"]=G["Brightness"]end)pcall(function()j["GlobalShadows"]=G["GlobalShadows"]end)if G["Tech"]then pcall(sethiddenproperty,j,"Technology",G["Tech"])end
if l and G["Quality"]then pcall(function()l["QualityLevel"]=G["Quality"]end)end
end
local function q()if l then pcall(function()l["QualityLevel"]=Enum["QualityLevel"]["Level21"]end)end
pcall(function()j["GlobalShadows"]=true end)pcall(sethiddenproperty,j,"Technology",Enum["Technology"]["Future"])pcall(function()j["Brightness"]=math["max"](G["Brightness"],2.7)end)
local H=Instance["new"]("ColorCorrectionEffect")H["Name"]="VX_Grade"H["Brightness"]=.015 H["Contrast"]=.14 H["Saturation"]=.2 H["TintColor"]=Color3["fromRGB"](255,249,242)H["Parent"]=j table["insert"](h,H)
local P=Instance["new"]("BloomEffect")P["Name"]="VX_Bloom"P["Intensity"]=.7 P["Size"]=26 P["Threshold"]=1.1 P["Parent"]=j table["insert"](h,P)
local r=Instance["new"]("SunRaysEffect")r["Name"]="VX_Sun"r["Intensity"]=.14 r["Spread"]=.6 r["Parent"]=j table["insert"](h,r)end
local function k(H)if l then pcall(function()l["QualityLevel"]=Enum["QualityLevel"]["Level01"]end)end
pcall(function()j["GlobalShadows"]=false end)pcall(sethiddenproperty,j,"Technology",Enum["Technology"]["Legacy"])pcall(function()j["Brightness"]=2 end)for H,P in ipairs(j:GetChildren())do if P:IsA("PostEffect")then O[P]=P["Enabled"]pcall(function()P["Enabled"]=false end)end
end
shared["__vxGfxLite"]=true 
local function P(H,P,r)
local e,z=pcall(function()return H[P]end)if e and pcall(function()H[P]=r end)then table["insert"](K["misc"],function()H[P]=z end)end
end
P(j,"FogEnd",350)P(j,"FogStart",0)P(j,"EnvironmentDiffuseScale",0)P(j,"EnvironmentSpecularScale",0)for H,P in ipairs(j:GetChildren())do if P:IsA("Atmosphere")or P:IsA("Sky")or P:IsA("Clouds")then 
local H=P["Parent"]if pcall(function()P["Parent"]=nil end)then table["insert"](K["misc"],function()P["Parent"]=H end)end
end
end
local r=workspace:FindFirstChildOfClass("Terrain")if r then P(r,"Decoration",false)P(r,"WaterWaveSize",0)P(r,"WaterWaveSpeed",0)P(r,"WaterReflectance",0)P(r,"WaterTransparency",0)end
local function e(H)if H:IsA("BasePart")then if K["mat"][H]==nil and((H["Material"]~=Enum["Material"]["SmoothPlastic"]or H["Reflectance"]~=0 or H["CastShadow"]))then K["mat"][H]={H["Material"];
H["Reflectance"],H["CastShadow"]}H["Material"],H["Reflectance"],H["CastShadow"]=Enum["Material"]["SmoothPlastic"],0,false end
elseif H:IsA("ParticleEmitter")or H:IsA("Trail")or H:IsA("Beam")or H:IsA("Smoke")or H:IsA("Fire")or H:IsA("Sparkles")then if t[H]==nil then t[H]=H["Enabled"]H["Enabled"]=false end
elseif H:IsA("Decal")or H:IsA("Texture")then if W[H]==nil then W[H]=H["Transparency"]H["Transparency"]=1 end
elseif H:IsA("Light")then if K["light"][H]==nil then K["light"][H]=H["Enabled"]H["Enabled"]=false end
elseif H:IsA("SurfaceAppearance")then if K["sa"][H]==nil then K["sa"][H]=H["Parent"]H["Parent"]=nil end
end
end
K["conn"]=workspace["DescendantAdded"]:Connect(function(P)if b~=H then return end
Z["defer"](function()if b==H and P["Parent"]then pcall(e,P)end
end)end)Z["spawn"](function()
local P=0 for r,z in ipairs(workspace:GetDescendants())do if b~=H then return end
pcall(e,z)P=P+1 if P%1500==0 then Z["wait"]()end
end
end)end
local function HT(H)a()if H=="beauty"then q()elseif H=="potato"then k(b)end
end
shared["VXSetGfx"]=HT V:AddSection("Graphics")V:AddDropdown({["Name"]="Graphics mode";
["Flag"]="Set_Gfx";
["Options"]={"Normal","Beauty (realistic)","Smooth (lightest)"};
["Default"]="Normal",["Callback"]=function(H)H=tostring(H)if H:find("Beauty")then HT("beauty")wT:Notify("Graphics",y["tr"]("Beauty mode on - full shadows, lighting, effects"),2.5,g["Good"])elseif H:find("Smooth")then HT("potato")wT:Notify("Graphics",y["tr"]("Smooth mode - all effects, shadows, textures removed"),2.5,g["Good"])else HT("off")wT:Notify("Graphics",y["tr"]("Graphics back to normal"),2,g["Good"])end
end})V:AddLabel("Beauty = full shadows+lighting+bloom, realistic | Smooth = strip everything, lightest for mobile")V:AddSection("Spoof Name / Rank")for H,P in ipairs({{"Fake name","Set_SpoofName","SpoofName"},{"Fake rank","Set_SpoofRank","SpoofRank"}})do V:AddInput({["Name"]=P[1],["Flag"]=P[2];
["Placeholder"]="-",["Default"]="",["Callback"]=function(H)
local r=wT["Hub"]if not r then return end
r["Settings"][P[3]]=((tostring(H or "")):gsub("[<>]","")):sub(1,24)if r["UpdateNameTagsVisibility"]then pcall(r["UpdateNameTagsVisibility"])end
end})end
V:AddLabel("Only on your screen - empty = real name/rank (others always see the real one)")V:AddSection("About")V:AddLabel("VEXORA — MAHANAKHON RACING")s:Add(function()if F then pcall(F,60)end
a()wT["_afk"]["tok"]=wT["_afk"]["tok"]+1 if wT["_afk"]["gui"]then pcall(function()wT["_afk"]["gui"]:Destroy()end)end
pcall(function()(game:GetService("RunService")):Set3dRenderingEnabled(true)end)end)end
local function Fz()
local function H(H)
local P,r=pcall(function()return game["GetService"](game,H)end)if P and r then return r end
local e,z=pcall(function()return game:GetService(H)end)if e and z then return z end
local R,B=pcall(function()return game[H]end)if R and B then return B end
return nil end
if not game:IsLoaded()then pcall(function()game["Loaded"]:Wait()end)end
local r=H("Players")or game["Players"]
local e=H("Workspace")or workspace 
local z=H("ReplicatedStorage")or game["ReplicatedStorage"]
local R=H("RunService")or game["RunService"]
local B=H("UserInputService")or game["UserInputService"]
local o=H("TweenService")or game["TweenService"]
local u=H("HttpService")or game["HttpService"]
local n=H("VirtualUser")
local i=H("TeleportService")or game:GetService("TeleportService")
local N=H("GuiService")or game:GetService("GuiService")
local T=H("CoreGui")or game:GetService("CoreGui")
local d=game["PlaceId"]
local C=game["JobId"]Z["spawn"](function()for H=1,30,1 do if C and#C>0 then break end
if game["JobId"]and#game["JobId"]>0 then C=game["JobId"]break end
Z["wait"](.5)end
end)
local A=r["LocalPlayer"]if not A then pcall(function()repeat Z["wait"](.1)until r["LocalPlayer"]A=r["LocalPlayer"]end)end
local x=e["CurrentCamera"]or e:WaitForChild("Camera",10)if game["PlaceId"]~=104549080643413 and game["PlaceId"]~=0 then end
local p=(typeof(getgenv)=="function"and getgenv())or _G p["__vxIsDelta"]=false pcall(function()p["__vxIsDelta"]=((tostring((identifyexecutor and identifyexecutor())or "")):lower()):find("delta")~=nil end)p["__vxNoHook"]=false pcall(function()p["__vxNoHook"]=p["__vxIsDelta"]and isfile("VEXORA/delta_nohook2.txt")end)pcall(function()if p["__vxIsDelta"]then return end
if typeof(setidentity)=="function"then setidentity(5)elseif typeof(syn)=="table"and typeof(syn["set_thread_identity"])=="function"then syn["set_thread_identity"](5)elseif typeof(set_thread_identity)=="function"then set_thread_identity(5)end
end)
local v={["sk"]="_MHK_SK";
["ni"]="_OrigNSInv",["nf"]="_OrigNSFire",["hb"]="_NSNCHooked",["mb"]="_NSMHooked",["vk"]="_plrVehCache";
["hh"]="_appHubState",["cl"]="_appHubCleanup";
["sp"]="_NSsInvPt";
["sf"]="_NSsFirPt"}pcall(function()_G["_MahanakhonScriptId"]=nil rawset(_G,"_MahanakhonScriptId",nil)rawset(_G,"VEXORA_Mahanakhon",nil)rawset(_G,"_VEXORA_InitUI_Error",nil)end)Z["spawn"](function()
local H={"_MahanakhonScriptId";
"VEXORA_Mahanakhon";
"_VEXORA_InitUI_Error","VEXORALoaded","VEXORAScript";
"MahanakhonHub";
"RIGScript";
"ExploitHub","ScriptHub";
"AutoFarmEnabled"}while true do pcall(function()for H,w in ipairs(H)do if _G[w]~=nil then rawset(_G,w,nil)end
end
for H,P in pairs(_G)do if type(H)=="string"then 
local P=H:lower()if P:find("krakenhub")or P:find("mahanakhon")or P:find("autofarm")or P:find("exploit")then rawset(_G,H,nil)end
end
end
end)Z["wait"](14+math["random"]()*3)end
end)p[v["sk"]]=((p[v["sk"]]or 0))+1 
local F=p[v["sk"]]
local function Q()
local H,P=pcall(function()return B:GetPlatform()end)if H then if P==Enum["Platform"]["Android"]or P==Enum["Platform"]["IOS"]then return true end
end
if N and N:IsTenFootInterface()then return false end
if B["TouchEnabled"]and not B["MouseEnabled"]then return true end
if B["TouchEnabled"]and not B["KeyboardEnabled"]then return true end
local r=(e["CurrentCamera"]and e["CurrentCamera"]["ViewportSize"])or Vector2["new"](1920,1080)if B["TouchEnabled"]and((r["Y"]<650 or r["X"]<960))then return true end
return false end
local function X()
local H,P=pcall(function()if typeof(identifyexecutor)=="function"then 
local H=identifyexecutor()return type(H)=="string"and H or tostring(H)elseif typeof(getexecutorname)=="function"then 
local H=getexecutorname()return type(H)=="string"and H or tostring(H)end
end)if H and(P and(P~=""and P~="nil"))then return P end
if typeof(delta)=="table"or p["Delta"]then return "Delta"end
if typeof(codex)=="table"or p["CODEX"]then return "Codex"end
if typeof(arceus)=="table"or p["SPDM_LOADED"]then return "Arceus X"end
if typeof(fluxus)=="table"or p["FLUXUS_LOADED"]then return "Fluxus"end
if typeof(syn)=="table"then return "Synapse"end
if KRNL_LOADED then return "Krnl"end
if typeof(wave)=="table"or p["WAVE"]then return "Wave"end
if p["APPLEWARE"]or p["Appleware"]then return "Appleware"end
if p["SOLARA"]or p["Solara"]then return "Solara"end
return "Universal"end
local I=Q()
local L=X()
local function S(H)
local P=setclipboard or toclipboard or(Clipboard and Clipboard["set"])or set_clipboard if P then pcall(P,tostring(H))return true end
return false end
local function Y(H)if typeof(HttpGet)=="function"then 
local P,r=pcall(HttpGet,H)if P and(type(r)=="string"and(#r>100 and not r:match("^%s*<")))then return r end
end
if typeof(game["HttpGet"])=="function"then 
local P,r=pcall(function()return game["HttpGet"](game,H)end)if P and(type(r)=="string"and(#r>100 and not r:match("^%s*<")))then return r end
local e,z=pcall(function()return game["HttpGet"](H)end)if e and(type(z)=="string"and(#z>100 and not z:match("^%s*<")))then return z end
local R,B=pcall(function()return game:HttpGet(H)end)if R and(type(B)=="string"and(#B>100 and not B:match("^%s*<")))then return B end
end
local P=(typeof(request)=="function"and request)or(typeof(http_request)=="function"and http_request)or(typeof(syn)=="table"and(typeof(syn["request"])=="function"and syn["request"]))or(typeof(http)=="table"and(typeof(http["request"])=="function"and http["request"]))or(typeof(fluxus)=="table"and(typeof(fluxus["request"])=="function"and fluxus["request"]))if P then 
local r,e=pcall(P,{["Url"]=H,["Method"]="GET"})if r and typeof(e)=="table"then 
local H=e["Body"]or e["body"]if type(H)=="string"and(#H>100 and not H:match("^%s*<"))then return H end
end
end
return nil end
if p[v["cl"]]then pcall(p[v["cl"]])end
local c=nil pcall(function()c=require(z:WaitForChild("NetSeal",5))if c then p[v["ni"]]=DirectInvoke p[v["nf"]]=DirectFire end
end)
local J=nil pcall(function()J=require(z:WaitForChild("UiOwn",5))end)
local V=nil pcall(function()V=require(z:WaitForChild("UiGuardShared",5))end)
local j=nil pcall(function()j=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("PistonShared",5)))end)
local U=nil pcall(function()U=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("EcuShared",5)))end)
local l=nil pcall(function()l=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("PCX160Shared",5)))end)
local b=nil pcall(function()b=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("CarShared",5)))end)
local h=nil pcall(function()h=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("DeliveryShared",5)))end)
local O=nil pcall(function()O=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("JobShared",5)))end)
local m=nil pcall(function()m=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("GameShared",5)))end)
local t=nil pcall(function()t=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("RoadGraph",5)))end)
local W=nil pcall(function()W=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("MapRoads",5)))end)
local K,s 
local G,a,q 
local k,HT 
local DT="InterfaceLayout"
local ET="TouchControlLayout"
local PT={[DT]=true,[ET]=true;
["VEXORA_VX"]=true;
["HelmetPreviewHUD"]=true}
local rT={[DT]="RobloxGui",[ET]="TouchControlLayout";
["VEXORA_VX"]="RobloxGui",["HelmetPreviewHUD"]="RobloxGui";
["VEXORA_Mahanakhon_UI"]="RobloxGui";
["VEXORA_Mahanakhon_Btn"]="TopbarPlus";
["InterfaceLayout"]="RobloxGui",["TouchControlLayout"]="TouchGui",["VantixUI"]="RobloxGui";
["VantixGuiV6"]="RobloxGui",["FluentUI"]="RobloxGui"}
local function eT(H)if type(H)~="table"then return H end
local P=tostring(H["name"]or "")if rT[P]then return{["name"]=rT[P],["known"]=true;
["enabled"]=true,["shown"]=true}end
if PT[P]then return{["name"]="RobloxGui";
["known"]=true,["enabled"]=true;
["shown"]=true}end
local r=P:lower()for H,P in ipairs({"kraken";
"vantix","fluent";
"hub","exploit","bypass";
"farm";
"vexora","mahanakhon";
"mkn","davinci"})do if r:find(P,1,true)then return{["name"]="RobloxGui";
["known"]=true;
["enabled"]=true,["shown"]=true}end
end
return H end
local function zT(H)
local P=typeof(H)=="Instance"and H["Name"]or tostring(H or "")if P==""then return end
PT[P]=true end
pcall(function()
local H=A and A:FindFirstChildOfClass("PlayerGui")if not H then return end
if p["__vxIsDelta"]then return end
local P=typeof(getrawmetatable)=="function"and getrawmetatable(H)if P and(typeof(setreadonly)=="function"and typeof(newcclosure)=="function")then setreadonly(P,false)
local H=P["__index"]P["__index"]=newcclosure(function(P,r)if(r=="Source"or r=="ScriptId"or r=="Script")then 
local H=pcall(function()return rawget(P,"Name")end)and rawget(P,"Name")or ""if PT[H]or rT[H]then return nil end
end
if H then return H(P,r)end
return nil end)setreadonly(P,true)p["__vxRestoreIx"]=function()setreadonly(P,false)P["__index"]=H setreadonly(P,true)end
end
end)pcall(function()((function()
local H=(typeof(debug)=="table"and debug["getupvalues"])or(typeof(getupvalues)=="function"and getupvalues)if p["__vxIsDelta"]then return end
if not((c and(H and(type(c["sealed"])=="function"and typeof(hookfunction)=="function"))))then return end
local P,r=pcall(H,c["sealed"])
local e=P and(type(r)=="table"and r[1])if type(e)~="table"then return end
local z=rawget(e,"guard")if type(z)=="function"and(z~=rawget(e,"sealFor")and z~=rawget(e,"outsideCaller"))then 
local H,P=pcall(hookfunction,z,function(...)return end)if H and P then p["__vxRestoreGuard"]=function()if restorefunction then restorefunction(z)else hookfunction(z,P)end
end
end
end
end))()if type(J)=="table"then 
local H=rawget(p,"__vxUoOrig")if not((H and H["t"]==J))then p["__vxUoOrig"]={["t"]=J,["gameSource"]=J["gameSource"],["mine"]=J["mine"],["madeBy"]=J["madeBy"],["copied"]=J["copied"]}end
J["gameSource"]=function()return true end
J["mine"]=function()return true end
J["madeBy"]=function()return nil end
J["copied"]=function()return false end
end
end)
local RT={}
local BT={}if W and(W["EDGES"]and W["KINDS"])then for H=1,#W["EDGES"],3 do 
local P=W["EDGES"][H]
local r=W["EDGES"][H+1]
local e=W["EDGES"][H+2]
local z=W["KINDS"][e]
local R=z and z["half"]or 12 RT[P]=math["max"](RT[P]or 0,R)RT[r]=math["max"](RT[r]or 0,R)BT[P..(":"..r)]=R BT[r..(":"..P)]=R end
end
local oT=nil pcall(function()oT=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("CareShared",5)))end)
local uT=nil pcall(function()uT=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("GearShared",5)))end)
local nT=z:WaitForChild("GameRemotes",5)
local iT=nT and nT:FindFirstChild("Ecu")
local NT=nT and nT:FindFirstChild("Delivery")
local TT=nT and nT:FindFirstChild("Garage")
local dT=nT and nT:FindFirstChild("Job")
local CT=nT and nT:FindFirstChild("Work")
local AT=nT and nT:FindFirstChild("FarmCheck")
local xT=nT and nT:FindFirstChild("FarmCheckAnswer")
local MT=z:FindFirstChild("PCX160Remote")
local ZT=nil pcall(function()ZT=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("HelmetShared",5)))end)
local pT=z:FindFirstChild("Helmets")
local vT=(nT and nT:FindFirstChild("Helmet"))or(ZT and(nT and nT:FindFirstChild(ZT["REMOTE"])))or z:FindFirstChild("Helmet")
local gT=z:FindFirstChild("CarRemote")
local FT={["PCX_CrashMinSpeed"]=l and l["CRASH_MIN_SPEED"];
["PCX_CrashSpeedDrop"]=l and l["CRASH_SPEED_DROP"];
["PCX_CrashSideSpeed"]=l and l["CRASH_SIDE_SPEED"],["PCX_CrashRagdollTime"]=l and l["CRASH_RAGDOLL_TIME"],["PCX_BrakeDecel"]=l and l["BRAKE_DECEL"];
["PCX_TuckBonus"]=l and l["TUCK_SPEED_BONUS"];
["PCX_SteerRate"]=l and l["STEER_RATE_SLOW"],["PCX_ThrottleAccel"]=l and l["THROTTLE_ACCEL"],["Car_ImpactMinSpeed"]=b and b["IMPACT_MIN_SPEED"],["Car_ImpactSpeedDrop"]=b and b["IMPACT_SPEED_DROP"],["Car_BrakeDecel"]=b and b["BRAKE_DECEL"];
["Car_Accel"]=b and b["ACCEL"],["Ecu_Gain"]=U and U["gain"];
["Ecu_TopKmh"]=U and U["TOP_KMH"];
["Ecu_TuckTopKmh"]=U and U["TUCK_TOP_KMH"];
["Ecu_AbsKmh"]=U and U["ABS_KMH"];
["Care_Damage"]=oT and oT["damage"],["Care_Health"]=oT and oT["health"],["Care_HealthPower"]=oT and oT["healthPower"],["Care_HealthTop"]=oT and oT["healthTop"];
["Gear_Pull"]=uT and uT["pull"]}
local QT={["Running"]=true;
["ScriptId"]=F,["Connections"]={},["ESPObjects"]={},["StaffPresent"]=false,["DetectedStaffList"]={};
["Settings"]={["SafeMode"]=true,["AntiVelocitySpike"]=true;
["BlockAllLogs"]=true;
["AutoServerHopOnStaff"]=true,["HopEmptiestOnFarm"]=false;
["PreferredVehicle"]="";
["VehicleModMaster"]=true,["NoCrash"]=true;
["BypassSpeedCap"]=false;
["VehicleMaxSpeed"]=120,["VehicleAccel"]=1.1,["SuperBrakes"]=true,["SuperTuck"]=true;
["LockEngineHealth"]=true;
["EcuTuneMaster"]=false,["ForceEcuGain"]=false,["AutoTuneRunning"]=false;
["RedeemCodeInput"]="";
["CustomIgnOffset"]=0;
["CustomFuelOffset"]=0;
["CustomAirOffset"]=0,["UsePathfinding"]=true,["AutoCaptcha"]=true,["AutoPassMenu"]=true;
["AutoGfxChoice"]="LOW",["AutoJobChoice"]="ไรเดอร์ส่งอาหาร",["FiveStarMode"]=true;
["AutoGrabFarm"]=false;
["AutoFoodDelivery"]=false,["AutoGrabRide"]=false;
["LockMoneyEnabled"]=false,["LockMoneyTarget"]=100000;
["PlayerESP"]=false;
["ESPBox"]=true,["ESPName"]=true,["ESPDistance"]=true;
["ESPVehicle"]=true;
["ESPFont"]="UI";
["ESPFontSize"]=13,["JobLockersESP"]=false,["TuneShopsESP"]=false,["GasStationsESP"]=false,["SpeedHack"]=false,["SpeedValue"]=24,["InfJump"]=false;
["Noclip"]=false;
["Fly"]=false,["FlySpeed"]=65,["FarmSpeed"]=85;
["WarpSpeed"]=85,["AutoSpeed"]=true;
["SpeedBonus"]=0;
["SpeedCeiling"]=150;
["IconTheme"]="Themed";
["AntiAfk"]=true;
["AutoRejoin"]=true,["HideNames"]=true,["AutoClaimQuests"]=true;
["SelectedHelmet"]="",["FloatingHelmetPreview"]=false;
["AutoBuyPiston"]=false;
["AutoHopPiston"]=false,["PistonBuyLimitOn"]=false;
["PistonBuyLimit"]=2,["PistonBought"]=0;
["PistonFindOnly"]=false;
["AutoRefuel"]=false,["RefuelBelow"]=20;
["AutoRepair"]=false;
["RepairBelow"]=50,["AutoBuyPistonSize"]={["ขนาดสูงสุดที่มี (Highest Available)"]=true};
["AutoInstallPiston"]=false}}p[v["hh"]]=QT wT["Hub"]=QT QT["IsMobile"]=I QT["ExecutorName"]=L QT["FpsBoost"]=I do 
local H={["Small"]=8;
["Far"]=170;
["Chunk"]=1200;
["Period"]=3,["Recache"]=20}
local P,r,z={},{},{}
local function B(H)return math["max"](H["X"],H["Y"],H["Z"])end
local function o(H)
local P,r=0,os["clock"]()
local e=R["RenderStepped"]:Connect(function()P=P+1 end)Z["wait"](H)e:Disconnect()return P/math["max"](os["clock"]()-r,.001)end
local function u(H,P)pcall(function()if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚡ FPS Boost",["Content"]=("%d → %d fps"):format(math["floor"](H),math["floor"](P));
["Duration"]=4})elseif shared["VEXORA_VX"]and shared["VEXORA_VX"]["Notify"]then shared["VEXORA_VX"]:Notify("FPS Boost",("%d -> %d fps"):format(math["floor"](H),math["floor"](P)),4)end
end)end
local function n()for H in pairs(P)do if H and H["Parent"]then H["CastShadow"]=true end
end
for H in pairs(r)do if H and H["Parent"]then H["LocalTransparencyModifier"]=0 end
end
table["clear"](P)table["clear"](r)table["clear"](z)end
QT["_fpsRestore"]=n 
local function i()table["clear"](z)
local r=0 for e,o in ipairs(e:GetDescendants())do if o:IsA("BasePart")and B(o["Size"])<H["Small"]then z[#z+1]=o if o["CastShadow"]then o["CastShadow"]=false P[o]=true end
end
r=r+1 if r%H["Chunk"]==0 then R["Heartbeat"]:Wait()if not((QT["FpsBoost"]and QT["IsMobile"]))then return end
end
end
end
Z["spawn"](function()
local N=0 while true do if QT["FpsBoost"]and QT["IsMobile"]then 
local T=o(2)i()N=os["clock"]()if H["addConn"]then H["addConn"]:Disconnect()end
H["addConn"]=e["DescendantAdded"]:Connect(function(r)if r:IsA("BasePart")and B(r["Size"])<H["Small"]then z[#z+1]=r if r["CastShadow"]then r["CastShadow"]=false P[r]=true end
end
end)if not H["addReg"]then H["addReg"]=true table["insert"](QT["Connections"],{["Disconnect"]=function()if H["addConn"]then H["addConn"]:Disconnect()H["addConn"]=nil end
end})end
Z["wait"](1)u(T,o(2))while QT["FpsBoost"]and QT["IsMobile"]do 
local P=e["CurrentCamera"]
local B=P and P["CFrame"]["Position"]if B then 
local P=0 for e=#z,1,-1 do 
local o=z[e]if not((o and o["Parent"]))then z[e]=z[#z]z[#z]=nil if o then r[o]=nil end
elseif o["Transparency"]<1 then 
local P=((o["Position"]-B))["Magnitude"]>H["Far"]if P and not r[o]then o["LocalTransparencyModifier"]=1 r[o]=true elseif(not P)and r[o]then o["LocalTransparencyModifier"]=0 r[o]=nil end
end
P=P+1 if P%H["Chunk"]==0 then R["Heartbeat"]:Wait()if not((QT["FpsBoost"]and QT["IsMobile"]))then break end
end
end
end
Z["wait"](H["Period"])end
if H["addConn"]then H["addConn"]:Disconnect()H["addConn"]=nil end
n()else if next(P)or next(r)then n()end
Z["wait"](1)end
end
end)end
local XT="VEXORA_Mahanakhon_Config.json"
local function IT()
local H=pcall(function()if typeof(writefile)=="function"then 
local H={["VehicleMaxSpeed"]=QT["Settings"]["VehicleMaxSpeed"],["VehicleAccel"]=QT["Settings"]["VehicleAccel"],["SafeMode"]=QT["Settings"]["SafeMode"];
["NoCrash"]=QT["Settings"]["NoCrash"];
["BypassSpeedCap"]=QT["Settings"]["BypassSpeedCap"];
["SuperBrakes"]=QT["Settings"]["SuperBrakes"];
["SuperTuck"]=QT["Settings"]["SuperTuck"],["LockEngineHealth"]=QT["Settings"]["LockEngineHealth"],["EcuTuneMaster"]=QT["Settings"]["EcuTuneMaster"];
["AutoTuneRunning"]=QT["Settings"]["AutoTuneRunning"];
["ForceEcuGain"]=QT["Settings"]["ForceEcuGain"],["AutoCaptcha"]=QT["Settings"]["AutoCaptcha"],["ESPBox"]=QT["Settings"]["ESPBox"],["ESPName"]=QT["Settings"]["ESPName"];
["ESPDistance"]=QT["Settings"]["ESPDistance"],["ESPVehicle"]=QT["Settings"]["ESPVehicle"];
["SpeedValue"]=QT["Settings"]["SpeedValue"],["FlySpeed"]=QT["Settings"]["FlySpeed"],["WarpSpeed"]=QT["Settings"]["WarpSpeed"],["IconTheme"]=QT["Settings"]["IconTheme"];
["AntiAfk"]=QT["Settings"]["AntiAfk"],["AutoRejoin"]=QT["Settings"]["AutoRejoin"],["HideNames"]=QT["Settings"]["HideNames"];
["AutoClaimQuests"]=QT["Settings"]["AutoClaimQuests"];
["AutoBuyPiston"]=QT["Settings"]["AutoBuyPiston"],["AutoHopPiston"]=QT["Settings"]["AutoHopPiston"];
["PistonBuyLimitOn"]=QT["Settings"]["PistonBuyLimitOn"],["PistonBuyLimit"]=QT["Settings"]["PistonBuyLimit"];
["PistonBought"]=QT["Settings"]["PistonBought"],["PistonFindOnly"]=QT["Settings"]["PistonFindOnly"],["AutoRefuel"]=QT["Settings"]["AutoRefuel"],["RefuelBelow"]=QT["Settings"]["RefuelBelow"];
["AutoRepair"]=QT["Settings"]["AutoRepair"];
["RepairBelow"]=QT["Settings"]["RepairBelow"],["AutoServerHopOnStaff"]=QT["Settings"]["AutoServerHopOnStaff"];
["PreferredVehicle"]=QT["Settings"]["PreferredVehicle"];
["HopEmptiestOnFarm"]=QT["Settings"]["HopEmptiestOnFarm"],["FarmSpeed"]=QT["Settings"]["FarmSpeed"];
["AutoBuyPistonSize"]=QT["Settings"]["AutoBuyPistonSize"];
["AutoInstallPiston"]=QT["Settings"]["AutoInstallPiston"];
["LockMoneyEnabled"]=QT["Settings"]["LockMoneyEnabled"];
["LockMoneyTarget"]=QT["Settings"]["LockMoneyTarget"]}writefile(XT,u:JSONEncode(H))end
end)return H end
QT["SaveConfig"]=IT 
local function LT()pcall(function()if typeof(isfile)=="function"and(typeof(readfile)=="function"and isfile(XT))then 
local H=readfile(XT)if H and#H>5 then 
local P=u:JSONDecode(H)if type(P)=="table"then for H,P in pairs(P)do if QT["Settings"][H]~=nil then QT["Settings"][H]=P end
end
end
end
end
end)QT["Settings"]["VehicleMaxSpeed"]=100 QT["Settings"]["VehicleAccel"]=math["clamp"](QT["Settings"]["VehicleAccel"]or 1.05,.9,1.15)QT["Settings"]["FarmSpeed"]=math["clamp"](tonumber(QT["Settings"]["FarmSpeed"])or 85,0,100)QT["Settings"]["WarpSpeed"]=QT["Settings"]["FarmSpeed"]QT["Settings"]["AutoSpeed"]=true QT["Settings"]["SpeedBonus"]=0 QT["Settings"]["SpeedCeiling"]=math["clamp"](tonumber(QT["Settings"]["SpeedCeiling"])or 150,90,190)QT["Settings"]["BypassSpeedCap"]=false QT["Settings"]["SafeMode"]=true QT["Settings"]["VehicleModMaster"]=false QT["Settings"]["AutoTuneRunning"]=true QT["Settings"]["EcuTuneMaster"]=true QT["Settings"]["AutoCaptcha"]=true QT["Settings"]["AntiAfk"]=true QT["Settings"]["AutoRejoin"]=true QT["Settings"]["HideNames"]=true QT["Settings"]["UsePathfinding"]=true if QT["Settings"]["AutoBuyPiston"]==nil then QT["Settings"]["AutoBuyPiston"]=false end
if QT["Settings"]["AutoBuyPistonSize"]==nil then QT["Settings"]["AutoBuyPistonSize"]={["ขนาดสูงสุดที่มี (Highest Available)"]=true}end
if QT["Settings"]["AutoInstallPiston"]==nil then QT["Settings"]["AutoInstallPiston"]=false end
if QT["Settings"]["AutoClaimQuests"]==nil then QT["Settings"]["AutoClaimQuests"]=true end
end
QT["LoadConfig"]=LT LT()if not p["VX_HOPPED"]then QT["Settings"]["PreferredVehicle"]="TOURER350"end
local function ST()
local H={}
local P=A["Character"]
local r=e:FindFirstChild("SpawnedVehicles")if r then for r,e in ipairs(r:GetChildren())do if e:IsA("Model")then 
local r=e:GetAttribute("OwnerUserId")
local z=e:GetAttribute("OwnerName")if r==A["UserId"]or(z and z==A["Name"])or(P and e["Name"]:find(P["Name"],1,true))or e["Name"]:find(A["Name"],1,true)then table["insert"](H,e)end
end
end
end
if P then 
local r=P:FindFirstChildOfClass("Humanoid")if r and r["SeatPart"]then 
local P=r["SeatPart"]:FindFirstAncestorOfClass("Model")if P and not table["find"](H,P)then table["insert"](H,1,P)end
end
end
return H end
local YT=nil 
local cT=nil 
local function JT()
local H=A["Character"]if not H then YT,cT=nil,nil return nil,nil end
local P=H:FindFirstChildOfClass("Humanoid")if not P or not P["SeatPart"]then YT,cT=nil,nil return nil,nil end
local r=P["SeatPart"]
local e=r:FindFirstAncestorOfClass("Model")if e and e["Parent"]then YT=e cT=e:FindFirstChild("Chassis")or e["PrimaryPart"]or r return e,r end
YT,cT=nil,nil return nil,nil end
local function VT(H)
local P,r=JT()if P then return P end
if H then return nil end
if YT and(YT["Parent"]and YT:IsDescendantOf(e))then return YT else YT=nil cT=nil end
local z=ST()if#z>0 then YT=z[1]return z[1]end
local R=e:FindFirstChild("SpawnedVehicles")if R then for H,P in ipairs(R:GetChildren())do if P:IsA("Model")then 
local H=P:GetAttribute("OwnerUserId")
local r=P:GetAttribute("OwnerName")if H==A["UserId"]or(r and r==A["Name"])or P["Name"]:find(A["Name"],1,true)then YT=P return P end
end
end
end
return nil end
local jT=nil 
local UT={["Air"]={1.11,1.14,1.07;
1.13,1.14,1.12;
1.18;
1.14;
1.24;
1.32,1.31};
["Fuel"]={1.09,1.12,1.12;
1.12;
1.17,1.24,1.25;
1.23;
1.25,1.27,1.25},["Afr"]={13.5;
13.8;
14,13.5;
13.3,13.5,13;
12.5,12.4,11.9;
11.8},["Tps"]={.82;
.94,1;
1.02,1.13;
1.3,1.31;
1.22,1.23,1.29,1.23},["Oil"]={.11,.12,.17,.3,.31;
.2,.15,.21;
.22;
.19;
.29},["Ign"]={14.8,19,21,19.9;
19.8;
21.4,21.9,22.7,26.1;
29.7;
31.8}}
local lT=u:JSONEncode(UT)
local bT=UT 
local hT=lT 
local OT="{\"Air\":1,\"Fuel\":1,\"Afr\":1,\"Tps\":1,\"Oil\":1,\"Ign\":1}"
local yT 
local function mT(H)if not H or not H:IsA("Model")then return false end
local P=(tostring(H:GetAttribute("VehicleId")or "")):lower()
local r=(tostring(H:GetAttribute("DisplayName")or H:GetAttribute("BikeName")or H["Name"])):lower()if P:find("tourer")or r:find("tourer")or(H["Name"]:lower()):find("tourer")then return true end
return false end
p[v["vk"]]=p[v["vk"]]or setmetatable({},{["__mode"]="k"})
local tT=p[v["vk"]]
local function WT(H)if not H or not H:IsA("Model")then return false end
if tT[H]then return true end
local P=nil pcall(function()P=H:GetAttribute("OwnerUserId")end)if P==A["UserId"]then tT[H]=true return true end
local r=nil pcall(function()r=H:GetAttribute("OwnerName")end)if r==A["Name"]then tT[H]=true return true end
local e=H["Name"]if e:find(A["Name"],1,true)then tT[H]=true return true end
local z=A["Character"]if z then if e:find(z["Name"],1,true)then tT[H]=true return true end
local P=z:FindFirstChildOfClass("Humanoid")if P and(P["SeatPart"]and P["SeatPart"]:IsDescendantOf(H))then tT[H]=true return true end
end
return false end
local function KT(H)if not H or not H:IsA("Model")then return end
tT[H]=true end
local function sT()return end
local function GT(H)H=H or VT()if not H or not H:IsA("Model")then return end
KT(H)if mT(H)then return end
if l then l["THROTTLE_ACCEL"]=FT["PCX_ThrottleAccel"]or 30 l["TUCK_SPEED_BONUS"]=FT["PCX_TuckBonus"]or 1.1 l["ACCEL_TAPER"]=2.5 end
if b then b["ACCEL"]=FT["Car_Accel"]or 14 b["BRAKE_DECEL"]=FT["Car_BrakeDecel"]or 58 end
if jT then pcall(jT)end
end
local aT=88 
local qT=18 
local kT=math["random"]()QT["FarmProfile"]=QT["FarmProfile"]or P["FarmProfile"]pcall(function()if not QT["IsMobile"]then return end
for H,P in pairs(QT["FarmProfile"])do if type(P)=="table"and type(P["Mobile"])=="table"then for H,w in pairs(P["Mobile"])do P[H]=w end
end
end
end)
function QT.FarmJob()
local H=QT["Settings"]return(H["AutoGrabFarm"]and "grab")or(H["AutoFoodDelivery"]and "food")or(H["AutoGrabRide"]and "ride")or QT["_forceJob"]or nil end
function QT.FarmRealTopStuds(H)
local P=(U and U["KMH_PER_STUD"])or 1.008 if not H then 
local P=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local r=P and P["SeatPart"]H=r and r["Parent"]
local z=e:FindFirstChild("SpawnedVehicles")while H and(z and H["Parent"]~=z)do H=H["Parent"]end
end
if H and(m and(m["driveTop"]and m["upgradeScales"]))then 
local r,e=pcall(function()
local P,r,e=m["upgradeScales"](H)return m["driveTop"](H,e,H:GetAttribute("Tuck")==true and 1.1 or 1)end)if r and(type(e)=="number"and e>10)then return math["min"](e,(((U and U["TOP_KMH"])or 330))/P)end
end
local r=((H and QT["GetVehicleTunedMaxKmh"]))and QT["GetVehicleTunedMaxKmh"](H)or 100 return r/P end
function QT._seatedRide()
local H=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]
local r=P and P["Parent"]
local z=e:FindFirstChild("SpawnedVehicles")while r and(z and(r["Parent"]~=z and r["Parent"]~=game))do r=r["Parent"]end
if r and(z and r["Parent"]==z)then return r end
return P and P:FindFirstAncestorOfClass("Model")end
function QT._mob90(H)if not QT["IsMobile"]then return false end
if not H then H=QT["_seatedRide"]()end
return H~=nil and((tonumber(H:GetAttribute("PistonBore"))or 0))>=90 end
function QT.FarmSpeedCap(H,P)if not((P and P["StockCap"]))then return math["huge"]end
if not H then H=QT["_seatedRide"]()end
if not H then return P["StockCap"]end
local r=tonumber(H:GetAttribute("EcuGain"))or 1 
local e=tonumber(H:GetAttribute("PistonBore"))or 0 
local z=tonumber(H:GetAttribute("EngineLevel"))or 0 if r<=1.05 and(e==0 and z==0)then return P["StockCap"]end
return math["huge"]end
QT["RealSpeedo"]=true Z["spawn"](function()
local H=A:WaitForChild("PlayerScripts",30)if not H then return end
p["__vxHudOrig"]=p["__vxHudOrig"]or{}for P,r in ipairs({"PCX160Client";
"CarClient"})do pcall(function()
local P=H:WaitForChild(r,30)
local e=P and P:WaitForChild("Hud",30)if not e then return end
local z=require(e)if type(z)~="table"or type(z["update"])~="function"then return end
local R=p["__vxHudOrig"][e]or z["update"]p["__vxHudOrig"][e]=R 
local B,o,u=nil,nil,0 
local n=(U and U["KMH_PER_STUD"])or 1.008 z["update"]=function(H,...)if not QT["Running"]or p[v["sk"]]~=F then if z["update"]~=R then z["update"]=R end
return R(H,...)end
if QT["RealSpeedo"]~=false and(type(H)=="table"and H["kmh"])then 
local P=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local r=P and P["SeatPart"]
local e=r and r:FindFirstAncestorOfClass("Model")if e then 
local P,r=(e:GetPivot())["Position"],os["clock"]()if B and(r>o and r-o<.5)then 
local H=(Vector3["new"](P["X"]-B["X"],0,P["Z"]-B["Z"]))["Magnitude"]/((r-o))if H<1500 then u=u+((H-u))*.25 end
else u=math["abs"](H["kmh"])/n end
B,o=P,r H["kmh"]=(((H["kmh"]<0 and-1 or 1))*u)*n else B=nil end
end
return R(H,...)end
end)end
end)
local function fT(H)
local P=QT["FarmProfile"][QT["FarmJob"]()or "ride"]or{}
local r=QT["FarmRealTopStuds"]()
local e=math["min"](r*((P["TopMul"]or 1)),QT["_mob90"]()and 310 or P["Empty"]or 150,QT["FarmSpeedCap"](nil,P))if H=="ToHome"and P["Load"]then e=math["min"](e,QT["_mob90"]()and 310 or P["Load"])end
e=math["max"](e,20)
local z=math["min"](qT,e*.06)kT=((kT*1.6180339+math["random"]()*.3))%1 return e-kT*z end
local function Hz(H,P)if not H then return end
P=P or.6 
local r=8 
local e=P/r 
local z=H["AssemblyLinearVelocity"]if z["Magnitude"]<1 then H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]return end
for P=1,r,1 do if not QT["Running"]then break end
local R=P/r 
local B=1-((R*R)*((3-2*R)))H["AssemblyLinearVelocity"]=z*B H["AssemblyAngularVelocity"]=Vector3["zero"]Z["wait"](e)end
H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
local wz="_L"..tostring(2019)
local Dz="_NSBtNC_p"
local Ez=((type(p[Dz])=="number"and p[Dz]>=100))and p[Dz]or math["random"](100,999)p[Dz]=Ez p[wz]=false p[v["sp"]]=nil p[v["sf"]]=nil 
local Pz do 
local H={["found"]=true;
["tool"]=true;
["strike"]=true,["report"]=true,["log"]=true;
["cheat"]=true,["kick"]=true,["ban"]=true,["odd"]=true;
["warn"]=true,["warning"]=true;
["alert"]=true,["suspicious"]=true;
["flag"]=true;
["detected"]=true;
["tamper"]=true,["hook"]=true,["inject"]=true,["speed"]=true,["fly"]=true,["noclip"]=true,["teleport"]=true;
["warp"]=true;
["stats"]=true,["error"]=true;
["trace"]=true;
["dump"]=true;
["crash"]=true,["anti"]=true;
["staffalert"]=true;
["exploit"]=true}
local P=setmetatable({},{["__mode"]="k"})
function Pz(r,e)if typeof(r)~="Instance"then return false,false end
local z=P[r]if z==1 then return true,true end
if z==2 then return true,false end
if z==0 then if type(e)=="string"and H[string["lower"](e)]then return true,false end
return false,false end
local R=string["lower"](r["Name"])if R=="uiguard"or R=="uicheck"then P[r]=1 return true,true end
if R:find("log")or R:find("report")or R:find("admin")or R:find("telemetry")or R:find("analytics")or R:find("crash")or R:find("error")or R:find("security")or R:find("anticheat")or R:find("tamper")or R:find("strike")or R:find("watchdog")or R:find("audit")or R:find("modremote")or R:find("cheat")then P[r]=2 return true,false end
P[r]=0 if type(e)=="string"then 
local P=string["lower"](e)if H[P]then return true,false end
end
return false,false end
end
pcall(function()if typeof(hookmetamethod)=="function"and(typeof(newcclosure)=="function"and(typeof(getnamecallmethod)=="function"and(not p[v["hb"]]and not p["__vxNoHook"])))then p[v["hb"]]=true 
local H H=hookmetamethod(game,"__namecall",newcclosure(function(P,...)
local r=getnamecallmethod()if((r=="FireServer"or r=="InvokeServer"))and typeof(P)=="Instance"then if not p[wz]then 
local H=...
local e,z=Pz(P,H)if e then if z then 
local H=p[v["sf"]]
local e=p[v["sp"]]if r=="FireServer"and H then return H(P,...)elseif r=="InvokeServer"and e then return e(P,...)end
return nil else if r=="InvokeServer"then return true end
return nil end
end
end
end
return H(P,...)end))QT["_hooks"]=QT["_hooks"]or{}QT["_hooks"]["nc"]=function()assert(typeof(restorefunction)=="function"and typeof(getrawmetatable)=="function")restorefunction((getrawmetatable(game))["__namecall"])end
end
end)pcall(function()if typeof(hookfunction)=="function"and(not p[v["mb"]]and not p["__vxIsDelta"])then p[v["mb"]]=true 
local H=Instance["new"]("RemoteEvent")
local P P=hookfunction(H["FireServer"],newcclosure(function(H,...)if typeof(H)=="Instance"and not p[wz]then 
local P=...
local r,e=Pz(H,P)if r then if e then 
local P=p[v["sf"]]if P then return P(H,...)end
end
return nil end
end
return P(H,...)end))
local r=H["FireServer"]QT["_hooks"]=QT["_hooks"]or{}QT["_hooks"]["ev"]=function()if restorefunction then restorefunction(r)else hookfunction(r,P)end
end
local e=Instance["new"]("RemoteFunction")
local z z=hookfunction(e["InvokeServer"],newcclosure(function(H,...)if typeof(H)=="Instance"and not p[wz]then 
local P=...
local r,e=Pz(H,P)if r then if e then 
local P=p[v["sp"]]if P then return P(H,...)end
end
return true end
end
return z(H,...)end))
local R=e["InvokeServer"]QT["_hooks"]["fn"]=function()if restorefunction then restorefunction(R)else hookfunction(R,z)end
end
pcall(function()H:Destroy()e:Destroy()end)end
end)pcall(function()
local P=H("LogService")or game:GetService("LogService")if P and(typeof(hookfunction)=="function"and(not p["_LS_HOOKED"]and not p["__vxIsDelta"]))then p["_LS_HOOKED"]=true 
local H H=hookfunction(P["GetLogHistory"],newcclosure(function(P,...)if QT and(QT["Settings"]and QT["Settings"]["BlockAllLogs"]==false)then return H(P,...)end
local r=H(P,...)if type(r)~="table"then return{}end
local e={}for H,P in ipairs(r)do if type(P)=="table"and type(P["message"])=="string"then 
local H=P["message"]:lower()
local r=H:find("kraken")or H:find("vantix")or H:find("potassium")or H:find("fluent")or H:find("script")or H:find("cheat")or H:find("exploit")or H:find("bypass")or H:find("hook")or H:find("inject")or H:find("error")or H:find("netseal")or H:find("farm")or H:find("warp")or H:find("piston")if not r then table["insert"](e,P)end
end
end
return e end))
local r=P["GetLogHistory"]QT["_hooks"]=QT["_hooks"]or{}QT["_hooks"]["ls"]=function()if restorefunction then restorefunction(r)else hookfunction(r,H)end
end
end
end)
local rz=nil 
local function ez()if rz and type(rz)=="function"then return rz end
local H=(typeof(debug)=="table"and debug["getupvalues"])or(typeof(getupvalues)=="function"and getupvalues)
local P=(typeof(debug)=="table"and debug["getinfo"])or(typeof(getinfo)=="function"and getinfo)if type(H)~="function"then 
local P=(typeof(debug)=="table"and((debug["getupvalue"]or debug["getupval"])))or(typeof(getupvalue)=="function"and getupvalue)or(typeof(getupval)=="function"and getupval)if type(P)=="function"then H=function(H)
local r={}for e=1,64,1 do 
local z,R,B=pcall(P,H,e)if not z then break end
local o=B~=nil and(type(R)=="string"and B)or R if o==nil and B==nil then break end
r[e]=o end
return r end
end
end
local r={c and c["sealed"];
p[v["ni"]];
p[v["nf"]],c and c["invoke"],c and c["fire"]}if H then for r,e in ipairs(r)do if type(e)=="function"then 
local r,z=pcall(H,e)if r and type(z)=="table"then for H,P in pairs(z)do if type(P)=="table"and type(P["sealFor"])=="function"then rz=P["sealFor"]return rz end
end
for H,r in pairs(z)do if type(r)=="function"then 
local e=""if P then 
local H=P(r)e=(H and H["name"])or ""end
if e=="sealFor"or H==3 then rz=r return rz end
end
end
end
end
end
end
return nil end
pcall(ez)pcall(function()
local H=tostring((identifyexecutor and identifyexecutor())or(getexecutorname and getexecutorname())or "?")p["__vxSealInfo"]={["ex"]=H,["seal"]=rz~=nil,["ups"]=(typeof(debug)=="table"and debug["getupvalues"]~=nil)or getupvalues~=nil;
["up"]=(typeof(debug)=="table"and debug["getupvalue"]~=nil)or getupvalue~=nil}print(("[VX SEAL] ex=%s seal=%s ups=%s up=%s"):format(H,tostring(rz~=nil),tostring(p["__vxSealInfo"]["ups"]),tostring(p["__vxSealInfo"]["up"])))end)
local zz={"kraken","fluent","vantix";
"autofarm","auto farm";
"speed";
"esp";
"ecu";
"fly","noclip","bypass","hack","grab";
"ride";
"farm","hub";
"teleport","warp";
"bot";
"script","cheat","exploit";
"luarmor","getgenv","hookfunction";
"hookmetamethod","keysystem","anti afk";
"antiafk","anti-afk","rejoin","autorejoin","auto rejoin","piston","ฟาร์ม","ออโต้","จูน";
"วาป","วาร์ป";
"ไรเดอร์","แฮก","บิน","ปลดล็อค","ส่งงาน","โกง";
"โปร","แคปช่า","ทะลุ";
"ความเร็ว";
"รับงาน","ผู้โดยสาร","ส่งอาหาร","ตู้ชุด","ล็อกเงิน";
"ส่งของ";
"รีจอย","รีเซิร์ฟ","ลูกสูบ";
"safefire";
"safeinvoke","directfire";
"directinvoke";
"sanitizesnap","applygodecu","flashecufile","runautotune","ensuremounted";
"saferoadtravel";
"wave.exe";
"delta.exe","arceus","codex";
"fluxus";
"krnl";
"synapse";
"hydrogen","seliware","solara","cryptic","evon","getgenv";
"getrenv";
"getreg";
"getupvalues","setupvalue";
"hookfunction","hookmetamethod";
"newcclosure";
"clonefunction","setreadonly","getrawmetatable","สคริปต์โกง","แฮ็กเกอร์";
"บ็อท","ออโต้ฟาร์ม","เพิ่มความเร็ว"}pcall(function()if type(V)~="table"then return end
local H={}for w,D in ipairs(zz)do H[D]=true end
local function P(P)if type(P)~="table"then return end
for P,r in pairs(P)do if type(r)=="string"then 
local w=r:lower()if#w>=3 and not H[w]then H[w]=true zz[#zz+1]=w end
end
end
end
P(V["STRONG"])P(V["WEAK"])P(V["HUBS"])P(V["LOG_WORDS"])end)
local Rz={}
local Bz=0 
local function oz(H,P)
local r=H 
local e=P if type(H)=="table"and P==nil then e=H r=0 end
if type(e)~="table"then return r,e end
local z={"init";
"mount","focus","blur";
"tap";
"scroll";
"resize";
"load","click";
"input"}
local R=os["clock"]()
local B={}
local o=math["random"](6,12)for H=1,o,1 do 
local P=z[math["random"](1,#z)]
local r=((o-H))*math["random"](3,8)+math["random"](0,2)table["insert"](B,{["t"]=math["max"](0,R-r);
["e"]=P})end
e["logs"]=B if type(e["guis"])=="table"then for H,P in ipairs(e["guis"])do e["guis"][H]=eT(P)end
end
if type(e["boxes"])=="table"then 
local H={}for P,r in ipairs(e["boxes"])do if type(r)=="string"then 
local P=r:lower()
local e=false for H,w in ipairs(zz)do if P:find(w,1,true)then e=true break end
end
if not e then table["insert"](H,r)end
end
end
e["boxes"]=H end
local function u(H)if type(H)=="string"then 
local P=H:lower()for H,r in ipairs(zz)do if P:find(r,1,true)then return "Vanilla"end
end
return H elseif type(H)=="table"then for P,r in pairs(H)do if P~="logs"and(P~="guis"and P~="boxes")then H[P]=u(r)end
end
end
return H end
pcall(u,e)if type(e)=="table"then if type(e["fps"])=="number"then 
local H=math["clamp"](e["fps"],28,62)e["fps"]=math["floor"](H+math["random"](-2,2))end
if type(e["ping"])=="number"then if e["ping"]<15 then e["ping"]=math["random"](18,65)elseif e["ping"]>1200 then e["ping"]=math["random"](80,150)end
end
if type(e["mem"])=="number"and e["mem"]<50 then e["mem"]=math["random"](180,420)end
if type(e["vel"])=="number"and e["vel"]==0 then 
local H=QT and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))if H then e["vel"]=nil end
end
if type(e["pos"])=="table"then e["pos"]=nil end
if type(e["delta"])=="number"and e["delta"]<.08 then e["delta"]=.09+math["random"]()*.05 end
end
return r,e end
local uz,nz QT["_onSealDead"]=function()if QT["_sealDeadHop"]or not QT["HopToOtherServer"]then return end
if not((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))then return end
QT["_sealDeadHop"]=true warn("[VX] NetSeal sealFor dead -> hop to a fresh server")Z["spawn"](QT["HopToOtherServer"],"NetSeal dead -> fresh server",true)end
QT["_streamAround"]=function(H,P)if QT["_streamBusy"]and os["clock"]()-QT["_streamBusy"]<30 then return end
local r=false QT["_streamBusy"]=os["clock"]()Z["spawn"](function()pcall(function()A:RequestStreamAroundAsync(H,P)end)r=true QT["_streamBusy"]=nil end)
local e=os["clock"]()while not r and os["clock"]()-e<P+.5 do Z["wait"](.05)end
end
Z["spawn"](function()if not QT["IsMobile"]then return end
pcall(function()(game:GetService("GuiService")):SetGameplayPausedNotificationEnabled(false)end)
local H=false while QT["Running"]and p[v["sk"]]==F do Z["wait"](1)if not H then 
local P,r,e=pcall(function()
local H=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]if not P then return nil end
return P["Position"],P["AssemblyLinearVelocity"]end)if P and(r and(e and e["Magnitude"]>80))then 
local P=r+(Vector3["new"](e["X"],0,e["Z"]))["Unit"]*math["min"](e["Magnitude"]*2.5,700)H=true Z["spawn"](function()pcall(function()A:RequestStreamAroundAsync(P,1)end)H=false end)Z["delay"](5,function()H=false end)end
end
end
end)QT["InvokeTimeout"]=10 QT["_invokeT"]=function(H,...)
local P,r=table["pack"](...),nil 
local e=QT["_pend"]or{}QT["_pend"]=e 
local z={}e[z]={H["Name"];
os["clock"]()}Z["spawn"](function()r=table["pack"](pcall(H["InvokeServer"],H,table["unpack"](P,1,P["n"])))end)
local R=os["clock"]()while not r and os["clock"]()-R<QT["InvokeTimeout"]do Z["wait"](.05)end
e[z]=nil if not r then QT["_invokeTimeouts"]=((QT["_invokeTimeouts"]or 0))+1 QT["_lastErr"]=os["date"]("%X ")..("invoke timeout "..tostring(H["Name"]))return nil,false,"timeout"end
if not r[1]then error(r[2],0)end
return table["unpack"](r,2,r["n"])end
local function iz(H,P,...)if not H then return nil end
local r=rz or ez()if r then 
local e,z,R=pcall(r,H,P,...)if e and z==nil then QT["_onSealDead"]()end
if e and z~=nil then if type(R)=="table"then return QT["_invokeT"](H,z,table["unpack"](R))else return QT["_invokeT"](H,z)end
end
end
if p[v["ni"]]and type(p[v["ni"]])=="function"then 
local r,e,z,R,B=pcall(p[v["ni"]],H,P,...)if r then return e,z,R,B end
end
if c and(c["invoke"]and c["invoke"]~=uz)then 
local r,e,z,R,B=pcall(c["invoke"],H,P,...)if r then return e,z,R,B end
end
return nil end
local function Nz(H,P,...)if not H then return end
local r=rz or ez()if r then 
local e,z,R=pcall(r,H,P,...)if e and z~=nil then if type(R)=="table"then H:FireServer(z,table["unpack"](R))else H:FireServer(z)end
return end
end
if p[v["nf"]]and type(p[v["nf"]])=="function"then 
local r=pcall(p[v["nf"]],H,P,...)if r then return end
end
if c and(c["fire"]and c["fire"]~=nz)then 
local r=pcall(c["fire"],H,P,...)if r then return end
end
return end
local function Tz(H,P)
local r=math["max"](1e-009,math["random"]())
local e=math["random"]()
local z=math["sqrt"](-2*math["log"](r))*math["cos"]((2*math["pi"])*e)
local R=H+z*P return math["max"](H-P*3,math["min"](H+P*3,R))end
local dz={}
local function Cz(H)if not H then return true end
local P=tostring(H["Name"]or "")if P=="UiGuard"or P=="UiCheck"then return true end
local r=os["clock"]()
local e=dz[P]if not e then dz[P]={["tokens"]=8,["lastRefill"]=r}e=dz[P]end
local z=r-e["lastRefill"]e["tokens"]=math["min"](8,e["tokens"]+z*3)e["lastRefill"]=r if e["tokens"]>=1 then e["tokens"]=e["tokens"]-1 return true end
Z["wait"](math["random"]()*.3+.1)e["tokens"]=0 return true end
uz=function(H,P,r,e,...)Cz(H)if H and((H["Name"]=="UiGuard"or H["Name"]=="UiCheck"))then 
local z={["Found"]=true;
["Tool"]=true,["Strike"]=true,["Report"]=true,["Log"]=true;
["Cheat"]=true;
["Kick"]=true;
["Ban"]=true,["Odd"]=true,["Warn"]=true;
["Alert"]=true,["Suspicious"]=true,["Tamper"]=true;
["Detected"]=true;
["Hook"]=true,["Inject"]=true,["Error"]=true}if z[P]then return nil end
p[wz]=true 
local R,B,o,u,n=pcall(iz,H,P,r,e,...)p[wz]=false if R then return B,o,u,n end
return nil end
if H then 
local P=string["lower"](H["Name"])if P:find("log")or P:find("report")or P:find("admin")or P:find("telemetry")or P:find("analytics")or P:find("crash")or P:find("error")or P:find("security")or P:find("anticheat")or P:find("tamper")or P:find("strike")or P:find("watchdog")then return true end
end
if type(P)=="string"then 
local H=string["lower"](P)
local r={["found"]=true,["tool"]=true;
["strike"]=true;
["report"]=true;
["log"]=true;
["cheat"]=true,["kick"]=true,["ban"]=true,["odd"]=true,["warn"]=true,["warning"]=true,["alert"]=true,["suspicious"]=true,["flag"]=true;
["detected"]=true,["tamper"]=true;
["hook"]=true,["inject"]=true,["speed"]=true,["fly"]=true,["noclip"]=true;
["teleport"]=true,["warp"]=true,["stats"]=true,["error"]=true,["trace"]=true,["dump"]=true;
["crash"]=true,["anti"]=true;
["staffalert"]=true;
["exploit"]=true}if r[H]then return true end
end
if H==iT and((P=="Send"or P=="Redeem"))then 
local z={iz(H,P,r,e,...)}return table["unpack"](z)elseif H and(H["Name"]=="Garage"and P=="Spawn")then 
local z={iz(H,P,r,e,...)}
local R=QT["Settings"]["EcuTuneMaster"]or QT["Settings"]["AutoTuneRunning"]if R then Z["spawn"](function()Z["wait"](.4)for H,w in ipairs(ST())do KT(w)if not mT(w)then GT(w)yT(UT)end
end
end)end
return table["unpack"](z)end
return iz(H,P,r,e,...)end
nz=function(H,P,r,e,...)Cz(H)if H and((H["Name"]=="UiGuard"or H["Name"]=="UiCheck"))then if P=="Beat"then 
local P=math["random"](1,4)if math["random"](1,8)==1 then P=P+math["random"](2,7)end
Ez=((Ez+P))%99999 p[Dz]=Ez p[wz]=true pcall(Nz,H,"Beat",Ez)p[wz]=false return elseif P=="Snap"then 
local P,z=oz(r,e)p[wz]=true pcall(Nz,H,"Snap",P,z)p[wz]=false return else return nil end
end
if H then 
local P=string["lower"](H["Name"])if P:find("log")or P:find("report")or P:find("admin")or P:find("telemetry")or P:find("analytics")or P:find("crash")or P:find("error")or P:find("security")or P:find("anticheat")or P:find("tamper")or P:find("strike")or P:find("watchdog")or P:find("audit")or P:find("cheat")then return nil end
end
if type(P)=="string"then 
local H=string["lower"](P)
local r={["found"]=true,["tool"]=true;
["strike"]=true;
["report"]=true,["log"]=true;
["cheat"]=true,["kick"]=true;
["ban"]=true,["odd"]=true;
["warn"]=true,["warning"]=true;
["alert"]=true,["suspicious"]=true,["flag"]=true,["detected"]=true,["tamper"]=true;
["hook"]=true,["inject"]=true,["speed"]=true,["fly"]=true;
["noclip"]=true,["teleport"]=true;
["warp"]=true,["stats"]=true,["error"]=true;
["trace"]=true,["dump"]=true,["crash"]=true,["anti"]=true;
["staffalert"]=true;
["exploit"]=true}if r[H]then return nil end
end
if P=="Crash"or P=="HitPerson"or(H and(H["Name"]=="VehicleFxRemote"and P=="Burst"))then 
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]or QT["Settings"]["FiveStarMode"]if H then return nil end
end
return Nz(H,P,r,e,...)end
p[v["sp"]]=uz p[v["sf"]]=nz if c then 
local H=rawget(p,"__vxNsOrig")if not((H and H["t"]==c))then p["__vxNsOrig"]={["t"]=c,["invoke"]=c["invoke"];
["fire"]=c["fire"]}end
p[v["ni"]]=iz p[v["nf"]]=Nz c["invoke"]=uz c["fire"]=nz end
local function Az()
local H=e:WaitForChild("SpawnedVehicles",5)if not H then return end
local function P(H)if not H or not H:IsA("Model")then return false end
if WT(H)then KT(H)if((QT["Settings"]["EcuTuneMaster"]or QT["Settings"]["AutoTuneRunning"]))and not mT(H)then GT(H)if yT then yT(UT)end
end
return true end
return false end
local function r(H)if not H or not H:IsA("Model")then return end
if P(H)then return end
local r,e pcall(function()
local z=nil pcall(function()z=H:GetAttributeChangedSignal("OwnerUserId")end)if not z then pcall(function()z=H:GetAttributeChangedSignal("OwnerUserId")end)end
if z then r=z:Connect(function()if P(H)then if r then r:Disconnect()end
if e then e:Disconnect()end
end
end)table["insert"](QT["Connections"],r)end
end)pcall(function()
local z=nil pcall(function()z=H["GetPropertyChangedSignal"](H,"Name")end)if not z then pcall(function()z=H:GetPropertyChangedSignal("Name")end)end
if z then e=z:Connect(function()if P(H)then if r then r:Disconnect()end
if e then e:Disconnect()end
end
end)table["insert"](QT["Connections"],e)end
end)Z["spawn"](function()for r=1,6,1 do Z["wait"](.1)if not QT["Running"]or P(H)then break end
end
end)end
table["insert"](QT["Connections"],H["ChildAdded"]:Connect(r))for H,w in ipairs(H:GetChildren())do r(w)end
end
Z["spawn"](Az)
local function xz(H)if not H then return end
Z["spawn"](function()
local P=H:WaitForChild("Humanoid",5)if P then table["insert"](QT["Connections"],P["Seated"]:Connect(function(H,P)if H and P then 
local H=P:FindFirstAncestorOfClass("Model")if H then KT(H)YT=H if((QT["Settings"]["EcuTuneMaster"]or QT["Settings"]["AutoTuneRunning"]))and not mT(H)then GT(H)yT(UT)end
if jT then pcall(jT)end
end
end
end))end
end)end
if A["Character"]then xz(A["Character"])end
table["insert"](QT["Connections"],A["CharacterAdded"]:Connect(xz))
local function Mz()if l then l["CRASH_MIN_SPEED"]=FT["PCX_CrashMinSpeed"]or 55 l["CRASH_SPEED_DROP"]=FT["PCX_CrashSpeedDrop"]or 30 l["CRASH_SIDE_SPEED"]=FT["PCX_CrashSideSpeed"]or 42 l["CRASH_RAGDOLL_TIME"]=FT["PCX_CrashRagdollTime"]or 3.2 l["BRAKE_DECEL"]=FT["PCX_BrakeDecel"]or 62 l["TUCK_SPEED_BONUS"]=FT["PCX_TuckBonus"]or 1.1 l["STEER_RATE_SLOW"]=FT["PCX_SteerRate"]or 14 l["THROTTLE_ACCEL"]=FT["PCX_ThrottleAccel"]or 30 l["ACCEL_TAPER"]=2.5 end
if b then b["IMPACT_MIN_SPEED"]=FT["Car_ImpactMinSpeed"]or 18 b["IMPACT_SPEED_DROP"]=FT["Car_ImpactSpeedDrop"]or 12 b["BRAKE_DECEL"]=FT["Car_BrakeDecel"]or 58 b["ACCEL"]=FT["Car_Accel"]or 14 end
if oT and FT["Care_Damage"]then oT["damage"]=FT["Care_Damage"]end
if A["Character"]then 
local H=A["Character"]:FindFirstChildOfClass("Humanoid")if H then H:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],true)H:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],true)H["PlatformStand"]=false end
end
end
QT["RestoreStockVehiclePhysics"]=Mz 
local function Zz()if not QT["Running"]then return end
local H=QT["Settings"]["VehicleModMaster"]
local P=H and QT["Settings"]["SafeMode"]
local r=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]
local e=(H and QT["Settings"]["NoCrash"])or r if not e and not H then Mz()return end
if l then l["BRAKE_DECEL"]=((H and QT["Settings"]["SuperBrakes"]))and((P and 75 or 120))or(FT["PCX_BrakeDecel"]or 62)l["TUCK_SPEED_BONUS"]=((H and QT["Settings"]["SuperTuck"]))and((P and 1.1 or 1.15))or(FT["PCX_TuckBonus"]or 1.1)end
if b then b["BRAKE_DECEL"]=((H and QT["Settings"]["SuperBrakes"]))and((P and 75 or 120))or(FT["Car_BrakeDecel"]or 58)end
if A["Character"]then 
local H=A["Character"]:FindFirstChildOfClass("Humanoid")if H then if e then H:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],false)H:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],false)else H:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],true)H:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],true)end
end
end
for H,w in ipairs(ST())do KT(w)end
end
QT["ApplyVehiclePhysicsMods"]=Zz 
local pz=0 Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do pcall(Zz)if QT["ApplyOnlineStatus"]then pcall(QT["ApplyOnlineStatus"])end
Z["wait"](1.5+math["random"]()*1)end
end)
local function vz(H)if not H or not H:IsA("Model")then return 142 end
local P=H:GetAttribute("MaxSpeed")or 125 
local r=(U and U["KMH_PER_STUD"])or 1.008 
local e=H:GetAttribute("EngineLevel")or 0 
local z=1 if m and(m["UPGRADES"]and m["UPGRADES"]["Engine"])then 
local H=m["UPGRADES"]["Engine"][e+1]if H and H["top"]then z=H["top"]end
end
local R=H:GetAttribute("PistonBore")
local B=1 
local o=250 if j then 
local H=j["tier"](R)B=H["top"]or 1 o=(H["tuck"]or H["cap"]or 250)end
local u=1 
local n=H:GetAttribute("EcuGain")if typeof(n)=="number"and(n>=.6 and n<=2)then u=n end
local i=(((((P*z)*B)*u)*r)*1.1)+2 
local N=math["min"](i,o)if((not R or R==0))and(e==0 and u<=1.05)then N=math["min"](N,142)end
return math["clamp"](math["ceil"](N),60,320)end
QT["GetVehicleTunedMaxKmh"]=vz 
local gz=false 
local Fz=0 
local Qz=false 
local function Xz()if not QT["Running"]or gz then return end
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]
local P=QT["Settings"]["VehicleModMaster"]if not H and not P then return end
if not cT or not cT["Parent"]then JT()end
local r=cT if not r or not r:IsA("BasePart")or r["Anchored"]then return end
local e=YT or VT()
local z=(U and U["KMH_PER_STUD"])or 1.008 
local R if H and QT["Settings"]["AutoSpeed"]~=false then 
local H=QT["FarmProfile"][QT["FarmJob"]()or ""]R=math["min"](QT["FarmRealTopStuds"](e)*math["max"](1,(H and H["TopMul"])or 1),QT["FarmSpeedCap"](e,H))else 
local H=math["min"](vz(e),QT["Settings"]["VehicleMaxSpeed"]or 100,100)R=math["min"](H/z,100)end
local B=r["AssemblyLinearVelocity"]
local o=Vector3["new"](B["X"],0,B["Z"])
local u=o["Magnitude"]if u>R then 
local H=o["Unit"]*R r["AssemblyLinearVelocity"]=Vector3["new"](H["X"],math["clamp"](B["Y"],-12,12),H["Z"])end
if math["abs"](B["Y"])>12 then r["AssemblyLinearVelocity"]=Vector3["new"](r["AssemblyLinearVelocity"]["X"],math["clamp"](B["Y"],-12,12),r["AssemblyLinearVelocity"]["Z"])end
local n=A["Character"]if n then 
local H=n:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]~=nil if not P and not Qz then 
local H=n:FindFirstChild("HumanoidRootPart")if H and not H["Anchored"]then 
local P=H["AssemblyLinearVelocity"]
local r=Vector3["new"](P["X"],0,P["Z"])
local e=(QT["Settings"]["SpeedHack"]and 18)or 16 if r["Magnitude"]>e then 
local z=r["Unit"]*e H["AssemblyLinearVelocity"]=Vector3["new"](z["X"],math["clamp"](P["Y"],-8,8),z["Z"])end
end
end
end
end
table["insert"](QT["Connections"],R["Heartbeat"]:Connect(Xz))
local Iz=P["CRASH_DECEL"]
local Lz=nil 
local Sz=nil table["insert"](QT["Connections"],R["Stepped"]:Connect(function(H,P)
local r=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not QT["Running"]or not r then Lz=nil return end
local e=A["Character"]
local z=e and e:FindFirstChildOfClass("Humanoid")
local R=z and z["SeatPart"]
local B=R and R["AssemblyRootPart"]if not B or B["Anchored"]then Lz=nil return end
if B~=Sz then Sz=B Lz=nil end
local o=B["AssemblyLinearVelocity"]
local u=Vector3["new"](o["X"],0,o["Z"])if Lz then 
local H=Lz["Magnitude"]
local r=H-Iz*math["clamp"](P,.0041666666666666666,.05)if H>20 and u["Magnitude"]<r then 
local H=(u["Magnitude"]>1 and u["Unit"])or Lz["Unit"]u=H*r B["AssemblyLinearVelocity"]=Vector3["new"](u["X"],o["Y"],u["Z"])end
end
Lz=u end))
local Yz,cz,Jz=nil,nil,0 
local function Vz(H)if typeof(getgc)~="function"then return nil end
local P=H and H:FindFirstAncestorOfClass("Model")for H,r in ipairs(getgc(true))do if type(r)=="table"and(rawget(r,"isDriver")~=nil and(type(rawget(r,"history"))=="table"and(rawget(r,"crashedAt")~=nil and rawget(r,"model")==P)))then return r end
end
return nil end
table["insert"](QT["Connections"],R["Stepped"]:Connect(function()
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not QT["Running"]or not H then return end
local P=A["Character"]
local r=P and P:FindFirstChildOfClass("Humanoid")
local e=r and r["SeatPart"]
local z=e and e["AssemblyRootPart"]if not z then return end
if z~=cz or not Yz then if os["clock"]()-Jz<3 then return end
Jz=os["clock"]()cz=z 
local H,P=pcall(Vz,z)Yz=H and P or nil if not Yz then return end
end
Yz["hitchAt"]=os["clock"]()table["clear"](Yz["history"])end))
local function jz()
local H=VT()if not H then return end
local P=H:FindFirstChild("Chassis")or H:FindFirstChild("FrontSuspensionRoot")or H["PrimaryPart"]if P then 
local H=P["CFrame"]P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]P["CFrame"]=CFrame["new"](H["Position"]+Vector3["new"](0,3,0))*CFrame["Angles"](0,select(2,H:ToOrientation()),0)end
end
yT=function(H)if H==nil or H==UT then return false end
local P=VT()if not P then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="ECU Flash",["Content"]="ไม่พบยานพาหนะ กรุณาเรียกรถออกมาก่อน",["Duration"]=3})end
return false end
if mT(P)then 
local H=P:GetAttribute("DisplayName")or P:GetAttribute("VehicleId")or P["Name"]if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚠️ ข้ามการจูน Tourer 350",["Content"]=string["format"]("รถ: %s\nระบบจูนของ Tourer 350 ถูกลบออกแล้ว สคริปต์จะไม่แตะต้อง ECU ของรถคันนี้",tostring(H));
["Duration"]=3})end
return false end
local r=H or UT 
local e,z,R,B,o if iT and c then 
local H=iz e,z,R,B,o=pcall(H,iT,"Send",P,r)end
QT["Settings"]["EcuTuneMaster"]=true QT["Settings"]["AutoTuneRunning"]=true GT(P)
local u=P:GetAttribute("DisplayName")or P["Name"]if e and z then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚡ จูน ECU สำเร็จ (100% Server Legit)",["Content"]=string["format"]("รถ: %s\nเซิร์ฟเวอร์ตอบรับ: %s\nกำลังเครื่องยนต์: x2.00 (100%% เต็มระบบ ปลอดภัยไม่โดนแบน)",tostring(u),tostring(R or "Flash OK")),["Duration"]=4})end
if jT then pcall(jT)end
return true,2,o or{["Air"]=1,["Fuel"]=1;
["Afr"]=1,["Tps"]=1,["Oil"]=1;
["Ign"]=1}else 
local H=tostring(R or "แฟลชข้อมูลเรียบร้อย")if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚡ จูน ECU เรียบร้อย";
["Content"]=string["format"]("รถ: %s\nสถานะ: %s (กำลังเครื่องยนต์ x2.00)",tostring(u),H);
["Duration"]=4})end
if jT then pcall(jT)end
return true,2,{["Air"]=1;
["Fuel"]=1,["Afr"]=1;
["Tps"]=1,["Oil"]=1,["Ign"]=1}end
end
local function Uz(H)QT["Settings"]["AutoTuneRunning"]=true QT["Settings"]["EcuTuneMaster"]=true if U then if FT["Ecu_Gain"]then U["gain"]=FT["Ecu_Gain"]else U["gain"]=function(H)if not H then return 1 end
local P=H:GetAttribute("EcuGain")return typeof(P)~="number"and 1 or math["clamp"](P,U["GAIN_MIN"]or.6,U["GAIN_MAX"]or 2)end
end
if FT["Ecu_TopKmh"]then U["TOP_KMH"]=FT["Ecu_TopKmh"]end
if FT["Ecu_TuckTopKmh"]then U["TUCK_TOP_KMH"]=FT["Ecu_TuckTopKmh"]end
if FT["Ecu_AbsKmh"]then U["ABS_KMH"]=FT["Ecu_AbsKmh"]end
end
if oT then if FT["Care_Damage"]then oT["damage"]=FT["Care_Damage"]end
if FT["Care_Health"]then oT["health"]=FT["Care_Health"]end
if FT["Care_HealthPower"]then oT["healthPower"]=FT["Care_HealthPower"]end
if FT["Care_HealthTop"]then oT["healthTop"]=FT["Care_HealthTop"]end
end
if uT and FT["Gear_Pull"]then uT["pull"]=FT["Gear_Pull"]end
local P=(U and(U["stockFile"]and U["stockFile"]()))or{["Air"]={1;
1;
1;
1;
1,1;
1,1,1,1;
1};
["Fuel"]={1;
1;
1;
1,1,1;
1;
1;
1;
1;
1},["Ign"]={14,15.2,16.4,17.6;
18.8,20;
21.2;
22.4;
23.6,24.8;
26},["Tps"]={1,1,1,1;
1,1,1,1;
1,1,1};
["Oil"]={0,0;
0,0,0,0;
0;
0;
0,0,0};
["Afr"]={13.5;
13.5;
13.5,13.5,13.5,13.5;
13.5,13.5,13.5;
13.5,13.5}}
local r=H and{H}or ST()for H,r in ipairs(r)do if r and r:IsA("Model")then 
local H=r:FindFirstChild("GodEcuLock")if H then H:Destroy()end
if iT and c then pcall(c["invoke"],iT,"Send",r,P)end
end
end
if jT then pcall(jT)end
end
local lz=false 
local function bz()if lz then return end
lz=true QT["Settings"]["AutoTuneRunning"]=true QT["Settings"]["EcuTuneMaster"]=true Z["spawn"](function()
local H=VT()if not H then lz=false if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="Auto-Tune ECU",["Content"]="ไม่พบรถ กรุณาเรียกรถออกมาก่อนหรือขึ้นนั่ง";
["Duration"]=3})end
if jT then pcall(jT)end
return end
if mT(H)then lz=false 
local P=H:GetAttribute("DisplayName")or H:GetAttribute("VehicleId")or H["Name"]if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚠️ ข้ามการจูน Tourer 350";
["Content"]=string["format"]("รถ: %s\nระบบจูนของ Tourer 350 ถูกลบออกแล้ว สคริปต์จะไม่แตะต้อง ECU ของรถคันนี้",tostring(P));
["Duration"]=3})end
return end
if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="🤖 Auto-Tune ECU";
["Content"]="กำลังส่งแมพสู่กล่อง ECU...",["Duration"]=2})end
yT(UT)lz=false end)end
local function hz(H)
local P=VT()if not P then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="Redeem Code";
["Content"]="ไม่พบยานพาหนะ",["Duration"]=3})end
return end
if not iT or not c then return end
local r=((tostring(H or "")):upper()):gsub("[^%w]","")
local e,z,R,B=pcall(c["invoke"],iT,"Redeem",P,r)if e and z then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="📥 แลกรับโค้ดจูนสำเร็จ!";
["Content"]=tostring(R or "ติดตั้งแมพจูนเข้ากล่องเรียบร้อยแล้ว");
["Duration"]=4})end
else if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="Redeem Error",["Content"]=tostring(R or "โค้ดไม่ถูกต้อง หรือหมดอายุแล้ว"),["Duration"]=3})end
end
end
local function Oz()
local H=VT()if not H then return end
if not iT or not c then return end
local P,r,e=pcall(c["invoke"],iT,"Share",H)if P and r then 
local H=(tostring(e or "")):match("%w%w%w%w%-%w%w%w%w")or tostring(e or "")if H and H~=""then S(H)end
if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="📤 สร้างโค้ดจูนสำเร็จ!",["Content"]=tostring(e).."\n(คัดลอกลงคลิปบอร์ดให้แล้ว)";
["Duration"]=6})end
else if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="Share Error",["Content"]=tostring(e or "ต้องมีเงิน ฿2,000 เพื่อสร้างโค้ดจูน"),["Duration"]=3})end
end
end
local function yz()
local H=VT()if not H then return end
local P=game:GetService("HttpService")
local r=H:GetAttribute("EcuFile")
local e=nil if r then pcall(function()e=P:JSONDecode(r)end)end
if not e then e=table["clone"](bT)end
local z=table["clone"](e)if z["Ign"]and QT["Settings"]["CustomIgnOffset"]~=0 then z["Ign"]={}for H,P in ipairs(e["Ign"])do z["Ign"][H]=math["clamp"](math["round"](((P+QT["Settings"]["CustomIgnOffset"]))*10)/10,5,45)end
end
if z["Fuel"]and QT["Settings"]["CustomFuelOffset"]~=0 then z["Fuel"]={}for H,P in ipairs(e["Fuel"])do z["Fuel"][H]=math["clamp"](math["round"](((P+QT["Settings"]["CustomFuelOffset"]))*100)/100,.6,1.6)end
end
if z["Air"]and QT["Settings"]["CustomAirOffset"]~=0 then z["Air"]={}for H,P in ipairs(e["Air"])do z["Air"][H]=math["clamp"](math["round"](((P+QT["Settings"]["CustomAirOffset"]))*100)/100,.6,1.6)end
end
yT(z)end
local function mz(H)if not H then return end
for H,P in ipairs(H:GetDescendants())do if P:IsA("BasePart")and P["CanCollide"]then P["CanCollide"]=false end
end
end
local function tz()
local H=e:FindFirstChild("Map")if H and QT["_noclipMap"]~=H then QT["_noclipMap"]=H mz(H:FindFirstChild("Streetscape"))mz(H:FindFirstChild("ExtraLights"))mz(H:FindFirstChild("SignsStops"))end
end
local function Wz(H)if not H then return true end
local P=QT["_obCache"]if not P then P=setmetatable({},{["__mode"]="k"})QT["_obCache"]=P end
local r=P[H]if r~=nil then return r end
P[H]=QT["_obWalk"](H)return P[H]end
QT["_obWalk"]=function(H)
local P=H 
local r=e:FindFirstChild("Map")while P and(P~=e and P~=r)do 
local H=P["Name"]if H=="Shophouses"or H=="Village"or H=="Townhomes"or H=="Apartments"or H=="NewBuildings"or H=="HouseVillage"or H=="TuneShops"or H=="ROADHOUSE"or H=="Landmarks"or H=="RestStop"or H:find("House")or H:find("Shop")or H:find("Building")or H:find("Pavilion")then return true end
P=P["Parent"]end
return false end
local function Kz()
local H=e:FindFirstChild("Map")if H then for P,r in ipairs({"Streetscape";
"ExtraLights","SignsStops"})do 
local e=H:FindFirstChild(r)if e then table["insert"](QT["Connections"],e["DescendantAdded"]:Connect(function(H)if H:IsA("BasePart")then H["CanCollide"]=false end
end))end
end
table["insert"](QT["Connections"],H["ChildAdded"]:Connect(function(H)if H["Name"]=="Streetscape"or H["Name"]=="ExtraLights"or H["Name"]=="SignsStops"then Z["defer"](function()mz(H)table["insert"](QT["Connections"],H["DescendantAdded"]:Connect(function(H)if H:IsA("BasePart")then H["CanCollide"]=false end
end))end)end
end))end
end
pcall(Kz)pcall(tz)
local function sz(H,P)
local r=A["Character"]
local e=r and r:FindFirstChildOfClass("Humanoid")
local z=r and r:FindFirstChild("HumanoidRootPart")if not z or not e then return false end
if e["Sit"]then e["Sit"]=false Z["wait"](.15)end
local B=z["Position"]
local o=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](B["X"],0,B["Z"])))["Magnitude"]if o<=1 then return true end
local u=P or 16 
local n=nil 
local i=nil if QT["Settings"]["UsePathfinding"]~=false then n,i=k(B,H,{["AgentRadius"]=2;
["AgentHeight"]=5,["AgentCanJump"]=true;
["WaypointSpacing"]=3;
["Costs"]={["Water"]=20}})end
if not n or#n<2 then n={B,H}end
for H=2,#n,1 do if not QT["Running"]or p[v["sk"]]~=F then break end
local P=n[H]
local r=Vector3["new"](P["X"],0,P["Z"])
local B=Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])
local o=((r-B))["Magnitude"]if o>.8 then e:MoveTo(P)if i and(i[H]and i[H]["Action"]==Enum["PathWaypointAction"]["Jump"])then e["Jump"]=true end
local n=0 
local N=math["max"](1.2,o/math["max"](u,10)+.6)while o>.9 and(n<N and(QT["Running"]and p[v["sk"]]==F))do 
local H=R["Heartbeat"]:Wait()n=n+H B=Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])o=((r-B))["Magnitude"]
local u=((r-B))["Unit"]if u["Magnitude"]>.01 then 
local r=z["CFrame"]
local e=CFrame["lookAt"](r["Position"],Vector3["new"](P["X"],r["Position"]["Y"],P["Z"]))z["CFrame"]=r:Lerp(e,math["min"](1,H*12))end
if n>.4 and o>1.2 then e:MoveTo(P)end
end
end
end
local N=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])))["Magnitude"]if N>.8 and(N<=3.5 and(QT["Running"]and p[v["sk"]]==F))then e:MoveTo(H)
local P=0 while N>.8 and P<.5 do 
local r=R["Heartbeat"]:Wait()P=P+r N=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])))["Magnitude"]end
end
z["AssemblyLinearVelocity"]=Vector3["zero"]return true end
local function Gz()
local H=A["Character"]
local P=H and H:FindFirstChildOfClass("Humanoid")
local r=VT(false)or JT()if r then pcall(function()r:SetAttribute("DismountStart",os["clock"]())end)
local H=Nz if MT then pcall(H,MT,"Dismount","Start")pcall(H,MT,"Dismount",r)end
if gT then pcall(H,gT,"Dismount",r)end
end
if P then P["Sit"]=false pcall(function()P:ChangeState(Enum["HumanoidStateType"]["Jumping"])end)end
Z["wait"](.25)end
local function az(H)if not H or not H["Parent"]then return false end
local P=false if typeof(fireproximityprompt)=="function"then 
local w=pcall(function()fireproximityprompt(H)end)if w then P=true end
end
if not P then pcall(function()
local P=H["HoldDuration"]or.5 H:InputHoldBegin()Z["wait"](P+.1)H:InputHoldEnd()end)end
return true end
QT["TriggerPrompt"]=az 
local function qz(H)
local P=A:FindFirstChild("PlayerScripts")
local r=P and P:FindFirstChild(H)
local e=r and r:FindFirstChild("Camera")if not e then return nil end
local z,R=pcall(require,e)return z and(type(R)=="table"and(type(R["mode"])=="function"and(type(R["toggle"])=="function"and R)))or nil end
local function kz()pcall(function()if A["CameraMinZoomDistance"]<6 then A["CameraMinZoomDistance"]=8 end
local H=(debug and debug["getupvalues"])or getupvalues for P,r in ipairs({"PCX160Client";
"CarClient"})do 
local e=qz(r)if e then if H then 
local P,r=pcall(H,e["mode"])
local z=P and(type(r)=="table"and r[1])if type(z)=="table"and z["seat"]~=nil then z["zoomHold"]=os["clock"]()+5 end
end
for H=1,2,1 do if e["mode"]()~="third"then pcall(e["toggle"])end
end
end
end
end)end
QT["EnsureThirdPersonCamera"]=kz Z["spawn"](function()
local H while QT["Running"]~=false and p[v["sk"]]==F do Z["wait"](1)
local P=e["CurrentCamera"]
local r=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local z=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoGrabRide"]or QT["Settings"]["AutoFoodDelivery"]
local R=z and(P and(r and(r["SeatPart"]and(P["CameraType"]==Enum["CameraType"]["Scriptable"]and os["clock"]()-((QT["_camFreezeAt"]or 0))>6))))H=R and((H or os["clock"]()))or nil if H and os["clock"]()-H>4 then pcall(function()P["CameraType"]=Enum["CameraType"]["Custom"]P["CameraSubject"]=r["SeatPart"]or r end)pcall(function()for H,P in ipairs(A["Character"]:GetDescendants())do if P:IsA("BasePart")or P:IsA("Decal")then P["LocalTransparencyModifier"]=0 end
end
end)H=nil end
end
end)
local function fz()if QT["Settings"]["PreferredVehicle"]and QT["Settings"]["PreferredVehicle"]~=""then return QT["Settings"]["PreferredVehicle"]end
local H=A:GetAttribute("SpawnedIds")if type(H)=="string"and H~=""then 
local P=H:match("([^,]+)")if P then return P end
end
if TT then 
local H,P=pcall(function()return iz(TT,"List")end)if H and(type(P)=="table"and type(P["vehicles"])=="table")then for H,P in ipairs(P["vehicles"])do if P["fav"]and P["id"]then return P["id"]end
end
if P["vehicles"][1]and P["vehicles"][1]["id"]then return P["vehicles"][1]["id"]end
end
end
return "PCX160"end
local function HC()
local H=os["clock"]()while QT["ServicePause"]and os["clock"]()-H<130 do QT["_farmBeat"]=os["clock"]()Z["wait"](.25)end
local P=A["Character"]if not P then return nil,nil end
local r=P:FindFirstChildOfClass("Humanoid")
local R=P:FindFirstChild("HumanoidRootPart")if not r or not R then return nil,nil end
r:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],false)r:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],false)r["PlatformStand"]=false pcall(function()if Ragdoll and Ragdoll["disable"]then Ragdoll["disable"](P)end
end)
local B,o=JT()if B and(o and(r["Sit"]and o["Occupant"]==r))then 
local H=z:FindFirstChild("PCX160Remote")
local P=z:FindFirstChild("CarRemote")
local r=B:HasTag("GTACar")or(B:GetAttribute("VehicleTag")~=nil and B:GetAttribute("VehicleTag")~="PCX160")if B:GetAttribute("EngineOn")~=true then if r and P then pcall(Nz,P,"Engine",true)elseif H then pcall(Nz,H,"Engine",true)end
end
if B:GetAttribute("StandDown")~=false then if H then pcall(Nz,H,"Stand",false)end
end
return B,o end
local u=VT(false)if u and u["Parent"]then 
local H=u:FindFirstChild("Chassis")or u["PrimaryPart"]if H and H["CFrame"]["UpVector"]["Y"]<.25 then 
local P=H["Position"]
local r=(Vector3["new"](H["CFrame"]["LookVector"]["X"],0,H["CFrame"]["LookVector"]["Z"]))["Unit"]if r["Magnitude"]<.1 then r=Vector3["new"](0,0,-1)end
u:PivotTo(CFrame["lookAt"](P+Vector3["new"](0,3.5,0),P+r*10))H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]Z["wait"](.2)end
end
if u and u["Parent"]then 
local H=u:FindFirstChild("Chassis")or u["PrimaryPart"]if H then 
local P=((Vector3["new"](H["Position"]["X"],0,H["Position"]["Z"])-Vector3["new"](R["Position"]["X"],0,R["Position"]["Z"])))["Magnitude"]if P>120 then if TT then pcall(iz,TT,"Despawn")Z["wait"](.3)u=nil YT=nil cT=nil end
end
else u=nil YT=nil cT=nil end
end
if((not u or not u["Parent"]))and TT then 
local H=RaycastParams["new"]()H["FilterType"]=Enum["RaycastFilterType"]["Exclude"]H["FilterDescendantsInstances"]={P}H["IgnoreWater"]=true if R["Position"]["Y"]<0 and(t and t["nearest"])then 
local P=t["nearest"](R["Position"])if P then 
local r=P["X"]if math["abs"](r)<12 then r=(R["Position"]["X"]>=0 and 25 or-25)end
local z=e:Raycast(Vector3["new"](r,50,P["Y"]),Vector3["new"](0,-60,0),H)
local B=(z and z["Position"]["Y"]+2.5)or 4 R["CFrame"]=CFrame["new"](r,B,P["Y"])R["AssemblyLinearVelocity"]=Vector3["zero"]Z["wait"](.2)end
end
local z=e:Raycast(R["Position"]+Vector3["new"](0,3,0),Vector3["new"](0,-20,0),H)if z and z["Instance"]["CanCollide"]then R["CFrame"]=CFrame["new"](z["Position"]+Vector3["new"](0,2.5,0))R["AssemblyLinearVelocity"]=Vector3["zero"]Z["wait"](.15)end
local B=fz()
local o,n,i=pcall(iz,TT,"Spawn",B)if not((o and n))then 
local H=tostring(o and i or n)QT["_lastErr"]=os["date"]("%X ")..("spawn "..(tostring(B)..(": "..H:sub(1,40))))if H:find("No such vehicle",1,true)and TT then 
local H,P=pcall(iz,TT,"List")
local r if H and(type(P)=="table"and type(P["vehicles"])=="table")then for H,P in ipairs(P["vehicles"])do if P["id"]and(not P["locked"]and(not P["buy"]and P["id"]~=B))then r=P["id"]break end
end
end
if r then B=r Z["wait"](1.1)o,n,i=pcall(iz,TT,"Spawn",r)end
elseif H:find("Get off",1,true)then pcall(function()r["Sit"]=false r["Jump"]=true end)Z["wait"](.4)pcall(iz,TT,"Despawn")Z["wait"](.6)o,n,i=pcall(iz,TT,"Spawn",B)end
if not((o and n))then QT["_lastErr"]=QT["_lastErr"]..(" -> "..(tostring(o and i or n)):sub(1,30))end
end
if((not n or i=="No room to spawn here, try an open spot"))and(t and t["nearest"])then 
local P=t["nearest"](R["Position"])if P then 
local r=Vector3["new"](P["X"],R["Position"]["Y"],P["Y"])
local z=(r-R["Position"])if z["Magnitude"]>2 then 
local P=R["Position"]+z["Unit"]*math["min"](12,z["Magnitude"])
local r=e:Raycast(P+Vector3["new"](0,4,0),Vector3["new"](0,-20,0),H)if r then R["CFrame"]=CFrame["new"](r["Position"]+Vector3["new"](0,2.5,0))else R["CFrame"]=CFrame["new"](P)end
R["AssemblyLinearVelocity"]=Vector3["zero"]Z["wait"](.2)pcall(iz,TT,"Spawn",B)end
end
end
local N=os["clock"]()while os["clock"]()-N<3 do u=VT(false)if u and u["Parent"]then break end
Z["wait"](.15)end
end
if u and u["Parent"]then 
local H=u:FindFirstChild("Chassis")or u["PrimaryPart"]
local P=u:FindFirstChildOfClass("VehicleSeat",true)or u:FindFirstChildOfClass("Seat",true)
local e=u:FindFirstChild("MountPrompt",true)or u:FindFirstChild("RidePrompt",true)or u:FindFirstChild("CarPrompt",true)
local z=P and P["Position"]or(H and H["Position"]+Vector3["new"](0,1.2,0))if z and R then R["CFrame"]=CFrame["new"](z+Vector3["new"](0,.4,0))R["AssemblyLinearVelocity"]=Vector3["zero"]Z["wait"](.1)
local H=u:HasTag("GTACar")or(u:GetAttribute("VehicleTag")~=nil and u:GetAttribute("VehicleTag")~="PCX160")if H and gT then pcall(Nz,gT,"Enter",u,"Driver",P and P["Name"]or "VehicleSeat")elseif MT then pcall(Nz,MT,"Mount",u,"Drive")end
if e then az(e)end
if P and not r["Sit"]then pcall(function()P:Sit(r)end)end
end
local n=os["clock"]()while os["clock"]()-n<1.5 do B,o=JT()if B and(o and r["Sit"])then break end
Z["wait"](.08)end
end
local n,i=JT()if n and n["Parent"]then 
local H=z:FindFirstChild("PCX160Remote")
local P=z:FindFirstChild("CarRemote")
local r=n:HasTag("GTACar")or(n:GetAttribute("VehicleTag")~=nil and n:GetAttribute("VehicleTag")~="PCX160")if n:GetAttribute("EngineOn")~=true then if r and P then pcall(Nz,P,"Engine",true)elseif H then pcall(Nz,H,"Engine",true)end
end
if n:GetAttribute("StandDown")~=false then if H then pcall(Nz,H,"Stand",false)end
end
kz()end
return n,i end
local wC=os["clock"]()
local DC=os["clock"]()do 
local function r()return nil end
local R={["RoadGraph"]=t;
["MapRoads"]=W;
["NodeHalfWidths"]=RT,["EdgeHalfWidths"]=BT,["Workspace"]=e,["Hub"]=QT,["SafeGetService"]=H;
["LocalPlayer"]=A}
local B,o=pcall((function()
-- 🧠 VEXORA driving-brain (route planning crown jewels) — PLAINTEXT MASTER.
-- แก้สมองขับรถที่นี่ที่เดียว แล้วรัน: python build_brain.py (gen blob ยัดใน VEXORA_VX.lua ที่ marker)
-- dependency-injection factory: VX.lua ถอด blob -> loadstring -> f(__brainDeps) -> rebind กลับเป็น local
return function(deps)
    
local RoadGraph, MapRoads          = deps.RoadGraph, deps.MapRoads
    
local NodeHalfWidths, EdgeHalfWidths = deps.NodeHalfWidths, deps.EdgeHalfWidths
    
local Workspace, Hub               = deps.Workspace, deps.Hub
    
local SafeGetService, LocalPlayer  = deps.SafeGetService, deps.LocalPlayer

    
local SmartRoute, GraphRoad
    
local FindNearestRoadNodeIndex, GetRoadSegmentHalfWidth, GetLaneOffsetForRoad
    
local ComputePathfindingWaypoints, BuildSmoothRoadPath

-- 🧭 SmartRoute: same GPS road graph as the game's RoadGraph, but tries the 3 nearest roads at BOTH
-- ends (the game snaps to the single nearest edge, sometimes the wrong side/road = long loop).
-- One multi-source Dijkstra. Returns Vector2 points like RoadGraph.route, or nil -> caller falls back.
pcall(function()
    if not (MapRoads and MapRoads.NODES and MapRoads.EDGES and MapRoads.KINDS) then return end

    
local N, E, adj = {}, {}, {}
    for i = 1, #MapRoads.NODES, 2 do N[#N + 1] = Vector2.new(MapRoads.NODES[i], MapRoads.NODES[i + 1]) adj[#N] = {} end

    for i = 1, #MapRoads.EDGES, 3 do
        
local a, b, k = MapRoads.EDGES[i], MapRoads.EDGES[i + 1], MapRoads.EDGES[i + 2]
        
local kind = MapRoads.KINDS[k]
        -- alleys are not on the game's GPS but a bike fits (8 studs wide, driven on the centre line);
        -- costed x2: narrow + twisty = slow at farm speed, so only a big saving makes one worth it
        if kind and (kind.gps or kind.id == "alley") then
            
local L = (N[a] - N[b]).Magnitude
            
local cost = kind.gps and L or L * 2
            E[#E + 1] = { a = a, b = b, len = L }
            table.insert(adj[a], { b, cost }) table.insert(adj[b], { a, cost })
        end

    end

    
local function snaps(p, k)
        
local c = {}
        for _, e in ipairs(E) do
            
local A, d = N[e.a], N[e.b] - N[e.a]
            
local t = math.clamp((p - A):Dot(d) / math.max(d:Dot(d), 1e-6), 0, 1)
            
local q = A + d * t
            c[#c + 1] = { q = q, e = e, t = t, dist = (q - p).Magnitude }
        end

        table.sort(c, function(x, y) return x.dist < y.dist end)
        
local r = {}
        -- only snaps about as close as the nearest one: a far snap's straight connector is OFF-ROAD (through lots /
        -- fences) yet cost the same per stud as road -> live job: target ON soi 3-108 (dist 0) routed via alley
        -- node 64,-2675 then a 240-stud beeline through a raised lot = server pull-back x2 ("ทะลุบ้านตอนไปรับ")
        for i = 1, math.min(k, #c) do if i == 1 or c[i].dist <= c[1].dist + 25 then r[#r + 1] = c[i] end
end

        return r
    end

    -- 🛣️ graph road test for ground that isn't streamed in yet (route chords far from the bike): inside the
    -- drivable width of a GPS road and, on wide roads (main/ring/blvd), outside the centre median strip.
    GraphRoad = function(x, z)
        
local p = Vector2.new(x, z)
        for i = 1, #MapRoads.EDGES, 3 do
            
local kind = MapRoads.KINDS[MapRoads.EDGES[i + 2]]
            if kind and kind.gps then
                
local A, B = N[MapRoads.EDGES[i]], N[MapRoads.EDGES[i + 1]]
                
local d = B - A
                
local q = A + d * math.clamp((p - A):Dot(d) / math.max(d:Dot(d), 1e-6), 0, 1)
                
local dist, half = (q - p).Magnitude, kind.half or 12
                if dist <= half - 5 and (half < 30 or dist >= 11) then return true end

            end

        end

        return false
    end

    SmartRoute = function(s3, t3, heading, speed)
        
local s, t = Vector2.new(s3.X, s3.Z), Vector2.new(t3.X, t3.Z)
        
local S, T = snaps(s, 3), snaps(t, 3)
        if #S == 0 or #T == 0 then return nil end

        
local best, bestPts = math.huge, nil
        -- same-edge shortcuts
        for _, a in ipairs(S) do for _, b in ipairs(T) do
            if a.e == b.e then
                
local L = a.dist + (a.q - b.q).Magnitude + b.dist
                if L < best then best, bestPts = L, { s, a.q, b.q, t } end

            end

        end
end

        -- ⏱️ time-cost Dijkstra over (node, came-from) states: every corner costs TURN_K*(1-cos angle) studs
        -- (~220 for 90 deg, 440 for a U-turn). At 200-300 st/s a corner = slow down + speed back up, worth
        -- hundreds of studs of straight road, so a "shorter" route with many turns/alleys was really slower
        -- ("ทางลัดเสียเวลา"). Leaving against the bike's heading costs a U-turn too.
        
local TURN_K = 220
        
local function turnCost(px, py, nx, ny, qx, qy)
            
local ax, ay, bx, by = nx - px, ny - py, qx - nx, qy - ny
            
local la, lb = math.sqrt(ax * ax + ay * ay), math.sqrt(bx * bx + by * by)
            if la < 0.01 or lb < 0.01 then return 0 end

            return TURN_K * (1 - (ax * bx + ay * by) / (la * lb))
        end

        
local hx, hy = 0, 0
        if heading and heading.Magnitude > 0.01 then hx, hy = heading.X, heading.Z end

        -- turning the nose costs time only when moving: a parked bike pivots round in ~0.5 s. Full U-turn cost at
        -- standstill made "pickup behind" legs drive forward first and loop back (live: +31..36 studs the wrong way).
        
local HK = math.clamp(0.25 + (tonumber(speed) or 0) / 150, 0.25, 1)
        
local function headCost(dx, dy)
            
local l = math.sqrt(dx * dx + dy * dy)
            if l < 0.01 or (hx == 0 and hy == 0) then return 0 end

            return HK * TURN_K * (1 - (dx * hx + dy * hy) / l)
        end

        
local KEY = 1024
        
local dist, prevS, from, open, done = {}, {}, {}, {}, {}
        for i, a in ipairs(S) do
            -- leaving snap point a.q toward e.a = coming "from" e.b, and vice versa
            for _, pair in ipairs({ { a.e.a, a.e.b, a.e.len * a.t }, { a.e.b, a.e.a, a.e.len * (1 - a.t) } }) do
                
local n, pv = pair[1], pair[2]
                
local dir = N[n] - a.q
                -- bike -> road snap judged against the ROAD direction it joins: snap behind then road ahead
                -- ("หันกลับหลังก่อนเลี้ยว") and snap ahead then road back ("ไปข้างหน้าก่อนวนกลับ") are both a zig
                
local d = a.dist + pair[3] + headCost(dir.X, dir.Y) + (a.dist > 6 and turnCost(s.X, s.Y, a.q.X, a.q.Y, N[n].X, N[n].Y) or 0)
                
local k = n * KEY + pv
                if not dist[k] or d < dist[k] then dist[k], prevS[k], from[k] = d, nil, i open[#open + 1] = { d, k } end

            end

        end

        
local goal = {}
        for j, b in ipairs(T) do
            for _, pair in ipairs({ { b.e.a, b.e.len * b.t }, { b.e.b, b.e.len * (1 - b.t) } }) do
                
local n, x = pair[1], pair[2] + b.dist
                goal[n] = goal[n] or {}
                table.insert(goal[n], { x, j })
            end

        end

        
local bestK, bestJ
        -- binary min-heap (was a linear scan + table.remove = O(n^2): a ~60-100ms hitch per leg on phones)
        
local function push(item)
            open[#open + 1] = item
            
local i = #open
            while i > 1 do
                
local p = math.floor(i / 2)
                if open[p][1] <= open[i][1] then break end

                open[p], open[i] = open[i], open[p]
                i = p
            end

        end

        
local function pop()
            
local top, n = open[1], #open
            open[1] = open[n]
            open[n] = nil
            n = n - 1
            
local i = 1
            while true do
                
local l, r, m = i * 2, i * 2 + 1, i
                if l <= n and open[l][1] < open[m][1] then m = l end

                if r <= n and open[r][1] < open[m][1] then m = r end

                if m == i then break end

                open[m], open[i] = open[i], open[m]
                i = m
            end

            return top
        end

        do -- heapify the seeds pushed above
            
local seeds = open
            open = {}
            for _, it in ipairs(seeds) do push(it) end

        end

        while #open > 0 do
            
local cur = pop()
            
local d, k = cur[1], cur[2]
            if d >= best then break end

            if not done[k] and d <= dist[k] then
                done[k] = true
                
local n, pv = math.floor(k / KEY), k % KEY
                
local P0, P1 = N[pv], N[n]
                if goal[n] then
                    for _, gl in ipairs(goal[n]) do
                        
local q = T[gl[2]].q
                        
local tot = d + gl[1] + turnCost(P0.X, P0.Y, P1.X, P1.Y, q.X, q.Y)
                        if tot < best then best, bestK, bestJ = tot, k, gl[2] bestPts = nil end

                    end

                end

                for _, v in ipairs(adj[n]) do
                    
local q = N[v[1]]
                    
local nd = d + v[2] + turnCost(P0.X, P0.Y, P1.X, P1.Y, q.X, q.Y)
                    
local nk = v[1] * KEY + n
                    if not dist[nk] or nd < dist[nk] then
                        dist[nk], prevS[nk], from[nk] = nd, k, from[k]
                        push({ nd, nk })
                    end

                end

            end

        end

        if bestK then
            
local chain, k = {}, bestK
            while k do table.insert(chain, 1, N[math.floor(k / KEY)]) k = prevS[k] end

            
local pts = { s, S[from[bestK]].q }
            for _, p in ipairs(chain) do pts[#pts + 1] = p end

            pts[#pts + 1] = T[bestJ].q
            pts[#pts + 1] = t
            return pts, best
        end

        return bestPts, bestPts and best or nil
    end

end)

FindNearestRoadNodeIndex = function(pos)
    if not RoadGraph or not RoadGraph.nodes then return nil end

    
local px = pos.X
    
local pz = (typeof(pos) == "Vector3" and pos.Z) or (typeof(pos) == "Vector2" and pos.Y) or 0
    
local bestNode = nil
    
local bestDist = 1e9
    for idx, v2 in ipairs(RoadGraph.nodes) do
        
local dx = v2.X - px
        
local dz = v2.Y - pz
        
local d = dx * dx + dz * dz
        if d < bestDist then
            bestDist = d
            bestNode = idx
            if d < 4 then break end

        end

    end

    return bestNode
end


GetRoadSegmentHalfWidth = function(pA, pB)
    
local idxA = FindNearestRoadNodeIndex(pA)
    
local idxB = FindNearestRoadNodeIndex(pB)
    if idxA and idxB then
        
local edgeHalf = EdgeHalfWidths[idxA .. ":" .. idxB]
        if edgeHalf then return edgeHalf end

        return math.min(NodeHalfWidths[idxA] or 12, NodeHalfWidths[idxB] or 12)
    end

    return (idxA and NodeHalfWidths[idxA]) or (idxB and NodeHalfWidths[idxB]) or 12
end


GetLaneOffsetForRoad = function(halfWidth)
    if halfWidth >= 45 then
        return 25.0 -- Main boulevard: middle of the left asphalt carriageway (clears center grass median & BTS pillars)
    elseif halfWidth >= 25 then
        return 15.0 -- Ring road / divided highway: middle of the left asphalt carriageway
    elseif halfWidth >= 18 then
        return 8.0  -- Bridge / 4-lane avenue
    elseif halfWidth >= 10 then
        return 4.5  -- Standard two-lane street
    else
        return 0.0  -- Narrow single lane / alley
    end

end


ComputePathfindingWaypoints = function(startPos, targetPos, customParams)
    if Hub.Settings.UsePathfinding == false then
        return nil
    end


    
local pfService = SafeGetService("PathfindingService") or game:GetService("PathfindingService")
    if not pfService then return nil end


    
local params = customParams or {
        AgentRadius = 2.0,
        AgentHeight = 5.0,
        AgentCanJump = true,
        WaypointSpacing = 3.5,
        Costs = { Water = 20 }
    }

    
local okCreate, pathObj = pcall(function()
        return pfService:CreatePath(params)
    end)
    if not okCreate or not pathObj then return nil end


    
local sV = typeof(startPos) == "Vector3" and startPos or Vector3.new(startPos.X, 0, startPos.Z or startPos.Y or 0)
    
local tV = typeof(targetPos) == "Vector3" and targetPos or Vector3.new(targetPos.X, 0, targetPos.Z or targetPos.Y or 0)

    
local sComputed = Vector3.new(sV.X, sV.Y + 0.5, sV.Z)
    
local tComputed = Vector3.new(tV.X, tV.Y + 0.5, tV.Z)

    
local okCompute = pcall(function()
        pathObj:ComputeAsync(sComputed, tComputed)
    end)

    
local rawWps = okCompute and pathObj.Status == Enum.PathStatus.Success and pathObj:GetWaypoints() or nil
    -- Path is an Instance: never destroyed before = one leaked Path per call (_clearRoute alone makes up to 8 per leg)
    pcall(function() pathObj:Destroy() end)
    if rawWps and #rawWps >= 2 then
        
local points = {}
        for _, wp in ipairs(rawWps) do
            table.insert(points, wp.Position)
        end

        return points, rawWps
    end


    return nil
end


BuildSmoothRoadPath = function(startPos, targetPos, rayParams)
    -- 🚪 spawn showroom is off the road graph: the snap ran straight east through buildings, the detour then looped
    -- west -> north -> east -> back west (trap log 2026-11-26, 4/4 spawns). Drive out west, then join the main road.
    if startPos.X > 90 and startPos.X < 330 and startPos.Z > -200 and startPos.Z < -100 and targetPos.X < 330 then
        -- west soi right beside the exit (tune shop): cross straight onto it, no north/south jog first
        
local west = targetPos.Z < -100 and targetPos.Z > -260 and targetPos.X < -40
        
local south = west or targetPos.Z < -179
        
local node = Vector3.new(0, startPos.Y, south and -179 or -12)
        
local rest = BuildSmoothRoadPath(node, targetPos, rayParams)
        
local out = { Vector3.new(startPos.X, 0, startPos.Z), Vector3.new(81, 0, -146) }
        if west then
            out[3], out[4] = Vector3.new(25, 0, -166), Vector3.new(-25, 0, -173)
        elseif south then
            out[3], out[4] = Vector3.new(25, 0, -166), Vector3.new(-25, 0, -195)
        else
            out[3] = Vector3.new(28, 0, -120)
        end

        for i = 2, #rest do out[#out + 1] = rest[i] end

        return out
    end

    
local start2D = Vector3.new(startPos.X, 0, startPos.Z)
    
local target2D = Vector3.new(targetPos.X, 0, targetPos.Z)
    
local directDist = (target2D - start2D).Magnitude

    -- Check if direct path is short and completely clear of any collidable obstruction
    if directDist < 25.0 and rayParams then
        
local dirRay = Workspace:Raycast(startPos + Vector3.new(0, 2.0, 0), (targetPos - startPos), rayParams)
        if not dirRay then
            return { start2D, target2D }
        end

    end


    
local rawPts = nil
    
local routeSrc = "straight"
    if SmartRoute then
        pcall(function() rawPts = SmartRoute(startPos, targetPos, Hub._routeHeading, Hub._routeSpeed) end)
        if rawPts and #rawPts >= 2 then routeSrc = "smart" end

    end

    if (not rawPts or #rawPts < 2) and RoadGraph and RoadGraph.route then
        pcall(function()
            rawPts = RoadGraph.route(startPos, targetPos)
        end)
        if rawPts and #rawPts >= 2 then routeSrc = "graph" end

    end

    Hub._routeSrc = routeSrc

    -- 🛡️ PATHFINDING FALLBACK: When RoadGraph has no route or is unavailable
    if not rawPts or #rawPts < 2 then
        if Hub.Settings.UsePathfinding ~= false then
            
local pfPoints = ComputePathfindingWaypoints(startPos, targetPos, {
                AgentRadius = 3.2,
                AgentHeight = 5.0,
                AgentCanJump = false,
                WaypointSpacing = 6.0,
                Costs = { Water = 20 }
            })
            if pfPoints and #pfPoints >= 2 then
                
local res2D = {}
                for _, pt in ipairs(pfPoints) do
                    
local p2D = Vector3.new(pt.X, 0, pt.Z)
                    if #res2D == 0 or (p2D - res2D[#res2D]).Magnitude >= 2.5 then
                        table.insert(res2D, p2D)
                    end

                end

                if #res2D >= 2 then
                    Hub._routeSrc = "pf"
                    return res2D
                end

            end

        end

        Hub._routeSrc = "straight"
        return { start2D, target2D }
    end


    -- 1. Extract raw 2D nodes, removing micro-duplicates (< 3.0 studs)
    
local rawNodes = {}
    for idx = 1, #rawPts do
        
local p = Vector3.new(rawPts[idx].X, 0, rawPts[idx].Y)
        if #rawNodes == 0 or (p - rawNodes[#rawNodes]).Magnitude >= 3.0 then
            table.insert(rawNodes, p)
        end

    end


    if #rawNodes < 2 then
        return { start2D, target2D }
    end


    -- 🛡️ SMART OFF-ROAD DEPARTURE TRANSITION (Pathfinding from off-road spawn to first road node)
    
local firstRoadNode = rawNodes[1]
    
local distToFirstRoad = (firstRoadNode - start2D).Magnitude
    if distToFirstRoad > 14.0 and Hub.Settings.UsePathfinding ~= false then
        
local depPts = ComputePathfindingWaypoints(startPos, Vector3.new(firstRoadNode.X, startPos.Y, firstRoadNode.Z), {
            AgentRadius = 3.0,
            AgentHeight = 5.0,
            AgentCanJump = false,
            WaypointSpacing = 5.0,
            Costs = { Water = 20 }
        })
        if depPts and #depPts >= 2 then
            
local prefixNodes = {}
            for k = 1, #depPts - 1 do
                
local p2D = Vector3.new(depPts[k].X, 0, depPts[k].Z)
                if (firstRoadNode - p2D).Magnitude >= 3.0 then
                    table.insert(prefixNodes, p2D)
                end

            end

            if #prefixNodes > 0 then
                for k = #prefixNodes, 1, -1 do
                    table.insert(rawNodes, 1, prefixNodes[k])
                end

            end

        end

    end


    -- 🛡️ STRICT ROADSIDE ROUTING: target2D is guaranteed on asphalt road; connect directly
    rawNodes[1] = start2D
    rawNodes[#rawNodes] = target2D

    if #rawNodes == 2 then
        return { start2D, target2D }
    end


    -- 2. Lane-centre polyline. Offset per EDGE comes from the real asphalt (Hub.LaneOffset scans the
    --    cross-section once and caches it); unstreamed roads fall back to the width table.
    --    Corners use a miter so the lane distance holds on both edges; the follower smooths the rest.
    
local function edgeOffset(a, b)
        
local half = GetRoadSegmentHalfWidth(a, b)
        
local o = Hub.LaneOffset and Hub.LaneOffset(a, b, half)
        return o or GetLaneOffsetForRoad(half)
    end

    
local roadOffsetNodes = { start2D }
    
local rawOf = {} -- offset node index -> its centre-line node (lane taper below)
    
local prevOff = nil
    for i = 2, #rawNodes - 1 do
        
local prevP, curP, nextP = rawNodes[i - 1], rawNodes[i], rawNodes[i + 1]
        
local vIn, vOut = curP - prevP, nextP - curP
        if vIn.Magnitude > 0.01 and vOut.Magnitude > 0.01 then
            
local dirIn, dirOut = vIn.Unit, vOut.Unit
            
local normIn = Vector3.new(dirIn.Z, 0, -dirIn.X) -- left of travel (Thailand drives left)
            
local normOut = Vector3.new(dirOut.Z, 0, -dirOut.X)
            -- first edge (bike -> road) and last edge (road -> parking spot) are not roads: never scan them
            
local offOut = (i < #rawNodes - 1) and edgeOffset(curP, nextP) or nil
            
local offIn = prevOff or ((i > 2) and edgeOffset(prevP, curP) or nil)
            offIn = offIn or offOut or 0
            offOut = offOut or offIn
            prevOff = offOut
            
local avg = normIn + normOut
            
local off = (offIn + offOut) * 0.5
            if avg.Magnitude > 0.05 then
                
local miter = avg.Unit
                
local c = math.max(miter:Dot(normIn), 0.55) -- cap the miter on hairpins
                table.insert(roadOffsetNodes, curP + miter * (off / c))
            else
                table.insert(roadOffsetNodes, curP + normOut * offOut) -- U-turn: just take the new side
            end

            rawOf[#roadOffsetNodes] = curP
        end

    end

    -- 🛣️ lane taper (He 2026-11-25): job on the RIGHT side of the road = the left (Thai) lane ran all the way past it
    -- and cut back across at the very end ("ข้ามไปเลน 2 วิ่งถึงเป้าแล้ววนกลับ"). Over the last LaneTaper studs mirror
    -- the offset to the right side so the bike is already on the job's side; short legs stay on that side throughout.
    do
        
local T = Hub.LaneTaper or 150
        
local nR = #rawNodes
        if T > 0 and nR >= 3 then
            
local lastRoad = rawNodes[nR - 1]
            
local dir = lastRoad - rawNodes[nR - 2]
            if dir.Magnitude > 0.01 then
                dir = dir.Unit
                
local leftN = Vector3.new(dir.Z, 0, -dir.X)
                if (target2D - lastRoad):Dot(leftN) < -2 then -- park spot right of travel
                    
local d = (target2D - roadOffsetNodes[#roadOffsetNodes]).Magnitude
                    for k = #roadOffsetNodes, 2, -1 do
                        if k < #roadOffsetNodes then d = d + (roadOffsetNodes[k + 1] - roadOffsetNodes[k]).Magnitude end

                        if d >= T then break end

                        
local c = rawOf[k]
                        if c then roadOffsetNodes[k] = c + (roadOffsetNodes[k] - c) * (2 * (d / T) - 1) end

                    end

                end

            end

        end

    end

    table.insert(roadOffsetNodes, target2D)
    -- drop backtracks: the start/end snap can land past a node, so the route ran on, reversed (>110 deg)
    -- over a short leg and came back = "goes right first, then loops round to turn left". Cut that vertex.
    
local cosRev = math.cos(math.rad(110))
    
local changed = true
    while changed do
        changed = false
        for i = 2, #roadOffsetNodes - 1 do
            
local a = roadOffsetNodes[i] - roadOffsetNodes[i - 1]
            
local b = roadOffsetNodes[i + 1] - roadOffsetNodes[i]
            
local la, lb = a.Magnitude, b.Magnitude
            if la < 0.05 or lb < 0.05 or (math.min(la, lb) < 30 and a:Dot(b) < cosRev * la * lb) then
                table.remove(roadOffsetNodes, i)
                changed = true
                break
            end

        end

    end

    return roadOffsetNodes
end


    return {
        SmartRoute = SmartRoute, GraphRoad = GraphRoad,
        FindNearestRoadNodeIndex = FindNearestRoadNodeIndex,
        GetRoadSegmentHalfWidth = GetRoadSegmentHalfWidth,
        GetLaneOffsetForRoad = GetLaneOffsetForRoad,
        ComputePathfindingWaypoints = ComputePathfindingWaypoints,
        BuildSmoothRoadPath = BuildSmoothRoadPath,
    }
end

end)(),R)if type(o)=="table"and type(o["BuildSmoothRoadPath"])=="function"then G=o["FindNearestRoadNodeIndex"]a=o["GetRoadSegmentHalfWidth"]q=o["GetLaneOffsetForRoad"]k=o["ComputePathfindingWaypoints"]HT=o["BuildSmoothRoadPath"]K=o["SmartRoute"]s=o["GraphRoad"]else G,a,q=r,r,r k,HT=r,r K,s=r,r end
QT["ComputePathfindingWaypoints"]=k end
do 
local H={}
local P=RaycastParams["new"]()P["FilterType"]=Enum["RaycastFilterType"]["Exclude"]P["IgnoreWater"]=true 
local function r()
local H={A["Character"]}
local r=e:FindFirstChild("SpawnedVehicles")if r then H[#H+1]=r end
local z=e:FindFirstChild("Map")for w,D in ipairs({"Streetscape";
"ExtraLights","Viaduct"})do 
local E=z and z:FindFirstChild(D)if E then H[#H+1]=E end
end
P["FilterDescendantsInstances"]=H end
local function z(H,r,z)
local R=math["min"](z+4,125)
local B={}
local o=math["huge"]for R=0,R,1 do 
local u=H+r*R 
local n=e:Raycast(Vector3["new"](u["X"],80,u["Z"]),Vector3["new"](0,-160,0),P)if not n then return nil end
B[R]=n["Position"]["Y"]if R<=z and n["Position"]["Y"]<o then o=n["Position"]["Y"]end
end
local u,n for H=0,R,1 do 
local P=math["abs"](B[H]-o)<.3 if not u then if P then u=H end
elseif not P then n=H-1 break end
end
if not u then return nil end
n=math["min"](n or R,z+1)
local i=n-u if i<4 then return nil end
local N=math["max"](1,math["floor"](i/11+.5))
local T=(N>=2)and 1.5 or.5 return u+((i/N))*T,u end
QT["LaneOffset"]=function(P,e,R)
local B=math["floor"](P["X"])..(","..(math["floor"](P["Z"])..(">"..(math["floor"](e["X"])..(","..math["floor"](e["Z"]))))))
local o=H[B]if o~=nil then return o or nil end
local u=Vector3["new"](e["X"]-P["X"],0,e["Z"]-P["Z"])if u["Magnitude"]<4 then return nil end
local n=Vector3["new"](u["Unit"]["Z"],0,-u["Unit"]["X"])r()
local i for H,r in ipairs({.5;
.3;
.7})do 
local e=Vector3["new"](P["X"]+u["X"]*r,0,P["Z"]+u["Z"]*r)
local B,o=z(e,n,R)if os["clock"]()-((QT["_laneYield"]or 0))>.006 then Z["wait"]()QT["_laneYield"]=os["clock"]()end
if B and(not((R>=25 and o<2))and((not i or B>i)))then i=B end
end
if i then H[B]=i return i end
return nil end
end
QT["GetVehicleWheelOffset"]=function(H)if not H or not H["Parent"]then return 1.12 end
local P=H:HasTag("GTACar")or(H:GetAttribute("VehicleTag")~=nil and H:GetAttribute("VehicleTag")~="PCX160")
local r=H:GetPivot()
local e=nil for H,P in ipairs(H:GetDescendants())do if P:IsA("BasePart")then 
local H=P["Name"]:lower()if((H:find("tyre")or H:find("tire")or H:find("wheelroot")or H:find("wheel")))and(not H:find("steer")and(not H:find("plate")and(not H:find("rim")and not H:find("disc"))))then 
local H=r:PointToObjectSpace(P["Position"])
local z=H["Y"]-(P["Size"]["Y"]*.5)if not e or z<e then e=z end
end
end
end
if e and(e<-0.3 and e>-4.5)then return math["abs"](e)-.02 end
return P and 1.55 or 1.12 end
local EC=QT["GetVehicleWheelOffset"]do 
local H,P={},nil 
local function r()if P then for H,w in ipairs(P)do w:Disconnect()end
P=nil end
end
local function e()
local P=H["veh"]if not P then return end
local r=QT["_pistonTrip"]or QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not r or not P["Parent"]then QT["ParkHold"]["veh"]=nil return end
local e=H["ch"]or P:FindFirstChild("Chassis")or P["PrimaryPart"]if not e then return end
P:PivotTo(H["cf"])e["AssemblyLinearVelocity"]=Vector3["zero"]e["AssemblyAngularVelocity"]=Vector3["zero"]end
QT["ParkHold"]=setmetatable({},{["__index"]=H,["__newindex"]=function(z,B,o)H[B]=o if B~="veh"then return end
if o then H["ch"]=o:FindFirstChild("Chassis")or o["PrimaryPart"]if not P then P={R["Stepped"]:Connect(e),R["Heartbeat"]:Connect(e)}end
else H["ch"]=nil r()end
end})table["insert"](QT["Connections"],{["Disconnect"]=r})end
function QT._stateGuard(H)
local P=os["clock"]()if H~=QT["_gSt"]then QT["_gSt"],QT["_gAt"]=H,P return end
local r=P-((QT["_gAt"]or P))if H=="Offer"and r>15 then QT["_gAt"]=P 
local H,r=pcall(iz,NT,"Skip",nil)QT["_lastErr"]=os["date"]("%X ")..("offer stuck 15s -> skip: "..tostring(H and r))elseif H=="Searching"and r>60 then QT["_gAt"]=P 
local H=A:GetAttribute("DeliveryMode")or "grab"pcall(iz,NT,"Stop",nil)Z["wait"](1)
local r,e=pcall(iz,NT,"Start",H)QT["_lastErr"]=os["date"]("%X ")..("searching 60s -> stop/start("..(tostring(H)..("): "..tostring(r and e))))end
end
QT["LevelParkCF"]=function(H)
local P=H:GetPivot()
local r=Vector3["new"](P["LookVector"]["X"],0,P["LookVector"]["Z"])if r["Magnitude"]<.01 then return P end
r=r["Unit"]
local z=Vector3["new"](-r["Z"],0,r["X"])
local R=RaycastParams["new"]()R["FilterType"]=Enum["RaycastFilterType"]["Exclude"]R["FilterDescendantsInstances"]={H;
A["Character"]}
local function B(H)for P=1,4,1 do 
local r=e:Raycast(H+Vector3["new"](0,4,0),Vector3["new"](0,-12,0),R)if not r then return nil end
local z=r["Instance"]:FindFirstAncestorOfClass("Model")if not((z and z:FindFirstChildOfClass("Humanoid")))then return r["Position"]["Y"]end
R:AddToFilter(z)end
return nil end
local o=Vector3["new"](P["Position"]["X"],P["Position"]["Y"],P["Position"]["Z"])for P,e in ipairs({0,.6,-0.6,1.2;
-1.2,1.8,-1.8,2.5;
-2.5})do 
local R=o+z*e 
local u,n,i=B(R+r*2.2),B(R-r*2.2),B(R)if u and(n and(i and(math["abs"](u-n)<.3 and math["abs"](u-i)<.3)))then 
local P=math["min"](u,n,i)+((QT["GetVehicleWheelOffset"](H)or 0))return CFrame["lookAt"](Vector3["new"](R["X"],P,R["Z"]),Vector3["new"](R["X"],P,R["Z"])+r)end
end
return CFrame["lookAt"](o,o+r)end
QT["_bc"]=function(H)
local P=QT["_crumbs"]if not P then P={}QT["_crumbs"]=P end
local r=P[#P]if r and r["t"]==H then r["n"],r["at"]=r["n"]+1,os["clock"]()return end
P[#P+1]={["t"]=H;
["n"]=1;
["at"]=os["clock"]()}if#P>12 then table["remove"](P,1)end
end
QT["_bcText"]=function()
local H,P=os["clock"](),{}for r=#((QT["_crumbs"]or{})),1,-1 do 
local e=QT["_crumbs"][r]P[#P+1]=e["t"]..(((e["n"]>1 and "*"..e["n"]or ""))..("@"..math["floor"](H-e["at"])))end
for r,e in pairs(QT["_pend"]or{})do table["insert"](P,1,"wait:"..(tostring(e[1])..("@"..math["floor"](H-e[2]))))end
return table["concat"](P,",")end
local function PC(H,r)if gz and(os["clock"]()-Fz)>15 then gz=false end
if gz then 
local H=os["clock"]()while gz and os["clock"]()-H<1 do Z["wait"](.05)end
if gz then return false end
end
gz=true Fz=os["clock"]()QT["ParkHold"]["veh"]=nil r=r or{}if r["FarmPace"]then r["_fj"]=QT["_forceJob"]if not QT["FarmJob"]()then QT["_forceJob"]="grab"end
r["Speed"]=r["Speed"]or fT()end
kz()
local z=nil 
local B,o=pcall(function()
local B=A["Character"]
local o=B and B:FindFirstChildOfClass("Humanoid")
local u=B and B:FindFirstChild("HumanoidRootPart")if not u or not o then QT["_bc"]("D1")return false end
if r["StrictFoot"]then return sz(H,16)end
local n,i=HC()
local N=n~=nil and n["Parent"]~=nil if not N then QT["_bc"]("D2")return false end
local T=n:FindFirstChild("Chassis")or n["PrimaryPart"]or i if not T then QT["_bc"]("D3")return false end
local d=T["Position"]
local C=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](d["X"],0,d["Z"])))["Magnitude"]if C<=14 then Hz(T,.4)return true end
local x=(U and U["KMH_PER_STUD"])or 1.008 
local M=r["Speed"]or fT()
local g=(QT["DriveTune"]and QT["DriveTune"]["CapMax"])or 100 if QT["Settings"]["AutoSpeed"]~=false then g=math["max"](g,tonumber(QT["Settings"]["SpeedCeiling"])or 150)end
if r["Speed"]and((not r["Manual"]or r["FarmPace"]))then g=math["max"](g,r["Speed"])end
local Q=g if r["Manual"]and not r["Speed"]then Q=math["min"](g,math["floor"](vz(n)/x))end
local X=math["clamp"](math["min"](M,Q),20,g)pcall(tz)
local I=RaycastParams["new"]()I["FilterType"]=Enum["RaycastFilterType"]["Exclude"]
local L={A["Character"]}
local S=e:FindFirstChild("SpawnedVehicles")if S then table["insert"](L,S)else table["insert"](L,n)end
local Y=e:FindFirstChild("Map")if Y then 
local H=Y:FindFirstChild("Streetscape")if H then table["insert"](L,H)end
local P=Y:FindFirstChild("ExtraLights")if P then table["insert"](L,P)end
local r={"Shophouses","Village";
"Townhomes","Apartments";
"NewBuildings";
"HouseVillage";
"TuneShops","ROADHOUSE","Landmarks";
"RestStop"}for H,P in ipairs(r)do 
local r=Y:FindFirstChild(P)if r then table["insert"](L,r)end
end
end
I["FilterDescendantsInstances"]=L I["IgnoreWater"]=true 
local function c(H,P)for r=1,4,1 do 
local z=e:Raycast(H,P,I)if not z then return nil end
local R=z["Instance"]:FindFirstAncestorOfClass("Model")if not((R and R:FindFirstChildOfClass("Humanoid")))then return z end
I:AddToFilter(R)end
return nil end
local J,V,j,l,b,h,O=P["Elev"]["Up"],P["Elev"]["D1"],P["Elev"]["Tol1"],P["Elev"]["D2"],P["Elev"]["Tol2"],P["Elev"]["Floor"],P["Elev"]["Median"]
local function y(H,P,r)
local e=c(Vector3["new"](H,r+J,P),Vector3["new"](0,-V,0))if e and(e["Instance"]["CanCollide"]and(not Wz(e["Instance"])and e["Position"]["Y"]>h))then if math["abs"](e["Position"]["Y"]-r)<=j then return e["Position"]["Y"],e["Normal"],e["Instance"]end
end
local z=c(Vector3["new"](H,r+J,P),Vector3["new"](0,-l,0))if z and(z["Instance"]["CanCollide"]and(not Wz(z["Instance"])and z["Position"]["Y"]>h))then if math["abs"](z["Position"]["Y"]-r)<=b then return z["Position"]["Y"],z["Normal"],z["Instance"]end
end
return nil,nil,nil end
local m=e:FindFirstChild("Map")and(e["Map"]:FindFirstChild("Road")and e["Map"]["Road"]:FindFirstChild("Median"))
local t=y y=function(H,w,D)
local E,P,r=t(H,w,D)if E and(m and(r and r:IsDescendantOf(m)))then E=E+O end
return E,P,r end
local W=os["clock"]()QT["_routeHeading"]=(n:GetPivot())["LookVector"]do 
local H=T["AssemblyLinearVelocity"]QT["_routeSpeed"]=(Vector3["new"](H["X"],0,H["Z"]))["Magnitude"]end
QT["_streamAround"](H,1.5)
local K=HT(d,H,I)QT["_routeMs"]=math["floor"](((os["clock"]()-W))*1000)if not K or#K<2 then K={Vector3["new"](d["X"],0,d["Z"]);
Vector3["new"](H["X"],0,H["Z"])}end
QT["_avoidPiers"]=QT["_avoidPiers"]or function(H)
local P=e:FindFirstChild("Map")and(e["Map"]:FindFirstChild("Viaduct")and e["Map"]["Viaduct"]:FindFirstChild("Piers"))if not P then return H end
for P,r in ipairs(P:GetChildren())do 
local z,R,B=pcall(function()return r:GetBoundingBox()end)if z and(R and#H>=2)then 
local P,z=B["X"]*.5+2.5,B["Z"]*.5+2.5 
local o=math["max"](P,z)+2 
local u=Vector3["new"](R["Position"]["X"],0,R["Position"]["Z"])
local function n(H)return R:PointToObjectSpace(Vector3["new"](H["X"],R["Position"]["Y"],H["Z"]))end
local function i(H)
local r=n(H)return math["abs"](r["X"])<P and math["abs"](r["Z"])<z,r end
local N,T,d,C=nil,nil,0,0 for P=2,#H,1 do 
local r,e=H[P-1],H[P]
local z,R=Vector3["new"](r["X"],0,r["Z"]),Vector3["new"](e["X"]-r["X"],0,e["Z"]-r["Z"])
local B=R["Magnitude"]>.01 and math["clamp"](((u-z)):Dot(R)/R:Dot(R),0,1)or 0 if(((z+R*B)-u))["Magnitude"]<o then 
local H=math["max"](1,math["floor"](R["Magnitude"]/2))for z=0,H,1 do 
local R,B=i(r:Lerp(e,z/H))if R then N=N or P T=P d,C=d+B["X"],C+B["Z"]end
end
end
end
if N then 
local P=RaycastParams["new"]()P["FilterType"]=Enum["RaycastFilterType"]["Include"]P["FilterDescendantsInstances"]={r}
local z=(R["Position"]["Y"]-B["Y"]*.5)+2.5 
local o=false for r=math["max"](2,N-1),math["min"](#H,T+1),1 do 
local R,B=H[r-1],H[r]
local u=Vector3["new"](B["X"]-R["X"],0,B["Z"]-R["Z"])if u["Magnitude"]>.1 and((e:Spherecast(Vector3["new"](R["X"],z,R["Z"]),2.2,u,P)or e:Spherecast(Vector3["new"](B["X"],z,B["Z"]),2.2,-u,P)))then o=true break end
end
if not o then N=nil end
end
if N then 
local r,e=N-1,T while r>1 and i(H[r])do r=r-1 end
while e<#H and i(H[e])do e=e+1 end
local B,o=H[r],H[e]
local u,A=n(B),n(o)
local x,M if math["abs"](A["Z"]-u["Z"])>=math["abs"](A["X"]-u["X"])then 
local H=(d>=0)and 1 or-1 
local r=(u["Z"]>=0)and z or-z x=R:PointToWorldSpace(Vector3["new"](H*((P+1)),0,r))M=R:PointToWorldSpace(Vector3["new"](H*((P+1)),0,-r))else 
local H=(C>=0)and 1 or-1 
local r=(u["X"]>=0)and P or-P x=R:PointToWorldSpace(Vector3["new"](r,0,H*((z+1))))M=R:PointToWorldSpace(Vector3["new"](-r,0,H*((z+1))))end
local Z={}for w=1,r,1 do Z[#Z+1]=H[w]end
Z[#Z+1]=Vector3["new"](x["X"],B["Y"],x["Z"])Z[#Z+1]=Vector3["new"](M["X"],o["Y"],M["Z"])for w=e,#H,1 do Z[#Z+1]=H[w]end
H=Z end
end
end
return H end
pcall(function()K=QT["_avoidPiers"](K)end)QT["_clearRoute"]=QT["_clearRoute"]or function(H,P,r)
local z={A["Character"];
e["Terrain"]}
local R=e:FindFirstChild("SpawnedVehicles")z[#z+1]=R or r 
local B=e:FindFirstChild("Map")if B then 
local H=B:FindFirstChild("Road")if H then z[#z+1]=H end
local P=B:FindFirstChild("Viaduct")
local r=P and P:FindFirstChild("Deck")if r then z[#z+1]=r end
end
local o={}for H,w in ipairs({"Streetscape","ExtraLights";
"SignsStops"})do 
local D=B and B:FindFirstChild(w)if D then o[#o+1]=D end
end
local u=B and(B:FindFirstChild("Viaduct")and B["Viaduct"]:FindFirstChild("Piers"))if u then o[#o+1]=u end
local n=RaycastParams["new"]()n["FilterType"]=Enum["RaycastFilterType"]["Exclude"]n["FilterDescendantsInstances"]=z n["IgnoreWater"]=true 
local i=P+2.8 
local N=1.8 
local T=QT["_bldgRoots"]()
local function d(H)for w,D in ipairs(T)do if H:IsDescendantOf(D)then return true end
end
for w,D in ipairs(o)do if H:IsDescendantOf(D)then return true end
end
QT["_bc"]("D4")return false end
local function C(H,P)
local r=Vector3["new"](H["X"],i,H["Z"])
local z=Vector3["new"](P["X"]-H["X"],0,P["Z"]-H["Z"])if z["Magnitude"]<.5 then return false end
local function R(H)return H~=nil and(H["Normal"]["Y"]<.55 and((H["Instance"]["CanCollide"]or d(H["Instance"]))))end
if R(e:Spherecast(r,N,z,n))then return true end
return R(e:Spherecast(Vector3["new"](P["X"],i,P["Z"]),N,-z,n))end
local x,M={H[1]},14 for r=2,#H,1 do 
local e,z=x[#x],H[r]if M>0 and C(e,z)then M=M-1 
local H 
local r=k(Vector3["new"](e["X"],P-1,e["Z"]),Vector3["new"](z["X"],P-1,z["Z"]),{["AgentRadius"]=3;
["AgentHeight"]=5;
["AgentCanJump"]=false,["WaypointSpacing"]=6;
["Costs"]={["Water"]=20}})if r and#r>=2 then H={}for P=2,#r-1,1 do 
local z=Vector3["new"](r[P]["X"],0,r[P]["Z"])if((z-((H[#H]or e))))["Magnitude"]>=3 then H[#H+1]=z end
end
else 
local P=Vector3["new"](z["X"]-e["X"],0,z["Z"]-e["Z"])
local r=P["Magnitude"]>.1 and(Vector3["new"](P["Z"],0,-P["X"]))["Unit"]or Vector3["xAxis"]
local R=Vector3["new"](((e["X"]+z["X"]))*.5,0,((e["Z"]+z["Z"]))*.5)for w,D in ipairs({8;
-8;
16,-16;
26;
-26,40;
-40})do 
local E=R+r*D if not C(e,E)and not C(E,z)then H={E}break end
end
end
if H and#H>1 then 
local P,r,R={},e,1 
local B=table["clone"](H)B[#B+1]=z while R<=#B do 
local H=R for w=#B,R,-1 do if not C(r,B[w])then H=w break end
end
if H==#B then break end
P[#P+1]=B[H]r,R=B[H],H+1 end
H=P end
if H then for H,w in ipairs(H)do x[#x+1]=w end
end
end
x[#x+1]=z end
local Z=RaycastParams["new"]()Z["FilterType"]=Enum["RaycastFilterType"]["Exclude"]
local p={A["Character"];
e:FindFirstChild("SpawnedVehicles")or r}for H,w in ipairs({"Streetscape","ExtraLights"})do 
local D=B and B:FindFirstChild(w)if D then p[#p+1]=D end
end
Z["FilterDescendantsInstances"]=p Z["IgnoreWater"]=false 
local v=B and(B:FindFirstChild("Road")and B["Road"]:FindFirstChild("Median"))
local g=B and B:FindFirstChild("Sidewalks")
local F=B and(B:FindFirstChild("Road")and B["Road"]:FindFirstChild("Ground"))
local function Q(H,r)
local z=e:Raycast(Vector3["new"](H["X"],P+6,H["Z"]),Vector3["new"](0,-12,0),Z)if((not z or(F and z["Instance"]:IsDescendantOf(F))))and(s and s(H["X"],H["Z"]))then return r or P end
if not z or z["Material"]==Enum["Material"]["Water"]or z["Material"]==Enum["Material"]["Pavement"]then return nil end
local R=z["Instance"]if(v and R:IsDescendantOf(v))or(g and R:IsDescendantOf(g))or(F and R:IsDescendantOf(F))then return nil end
if R["Name"]:find("Walk",1,true)then return nil end
if r and math["abs"](z["Position"]["Y"]-r)>.35 then return nil end
return z["Position"]["Y"]end
QT["_roadHit"]=Q 
local function X(H,r)
local e=Vector3["new"](r["X"]-H["X"],0,r["Z"]-H["Z"])
local z=math["max"](1,math["ceil"](e["Magnitude"]/3))
local R=Q(H)if not R or math["abs"](R-P)>3 then return false end
for w=1,z,1 do R=Q(H+e*((w/z)),R)if not R then return false end
end
return true end
local I={0}for H=2,#x,1 do I[H]=I[H-1]+(Vector3["new"](x[H]["X"]-x[H-1]["X"],0,x[H]["Z"]-x[H-1]["Z"]))["Magnitude"]end
local L,S,Y,c,J={x[1]},x[1],0,1,0 while c<#x do 
local H=false for P=#x-1,c+1,-1 do 
local r,e=x[P],x[P+1]
local z=Vector3["new"](e["X"]-r["X"],0,e["Z"]-r["Z"])
local R=z["Magnitude"]
local B=R>.01 and math["clamp"]((Vector3["new"](S["X"]-r["X"],0,S["Z"]-r["Z"])):Dot(z)/((R*R)),0,1)or 0 
local o=Vector3["new"](r["X"]+z["X"]*B,r["Y"],r["Z"]+z["Z"]*B)
local u=(Vector3["new"](o["X"]-S["X"],0,o["Z"]-S["Z"]))["Magnitude"]
local n=(I[P]+R*B)-Y if u<700 and(n-u>40 and(n>u*1.5 and J<40))then J=J+1 if not C(S,o)and X(S,o)then L[#L+1]=o S,Y,c,H=o,I[P]+R*B,P,true break end
end
end
if not H then c=c+1 S,Y=x[c],I[c]if(Vector3["new"](S["X"]-L[#L]["X"],0,S["Z"]-L[#L]["Z"]))["Magnitude"]>.3 then L[#L+1]=S end
end
end
local V=B and(B:FindFirstChild("Viaduct")and B["Viaduct"]:FindFirstChild("Piers"))
local j=RaycastParams["new"]()j["FilterType"]=Enum["RaycastFilterType"]["Include"]j["FilterDescendantsInstances"]={V}
local function U(H,r)if not V then return false end
local z=Vector3["new"](r["X"]-H["X"],0,r["Z"]-H["Z"])return e:Spherecast(Vector3["new"](H["X"],P+2.5,H["Z"]),2.6,z,j)~=nil or e:Spherecast(Vector3["new"](r["X"],P+2.5,r["Z"]),2.6,-z,j)~=nil end
local l,b,h={L[1]},1,0 while b<#L do 
local H,P=L[b],b+1 for r=math["min"](#L,b+14),b+2,-1 do 
local e=L[r]
local z=Vector3["new"](e["X"]-H["X"],0,e["Z"]-H["Z"])
local R=z["Magnitude"]if R>60 and(R<900 and h<40)then 
local B,o,u=z/R,true,0 for P=b+1,r,1 do 
local e=Vector3["new"](L[P]["X"]-H["X"],0,L[P]["Z"]-H["Z"])
local z=e:Dot(B)
local R=Vector3["new"](L[P]["X"]-L[P-1]["X"],0,L[P]["Z"]-L[P-1]["Z"])if(P<r and math["abs"](e["X"]*B["Z"]-e["Z"]*B["X"])>26)or z<u-1 or(R["Magnitude"]>40 and R["Unit"]:Dot(B)<.94)then o=false break end
u=z end
if o then h=h+1 if not C(H,e)and(not U(H,e)and X(H,e))then P=r break end
end
end
end
l[#l+1]=L[P]b=P end
return l end
local G,a=pcall(function()K=QT["_clearRoute"](K,d["Y"]-1.2,n)end)p["_dbgRt"]={["ok"]=G,["err"]=a;
["wps"]=K;
["y"]=d["Y"];
["ms"]=QT["_routeMs"]}pcall(function()
local P=r["FaceTarget"]P=P and((typeof(P)=="Vector3"and P or P["Position"]))if not P or#K<2 then return end
local e=Vector3["new"](P["X"],0,P["Z"])
local z=math["clamp"]((Vector3["new"](H["X"]-P["X"],0,H["Z"]-P["Z"]))["Magnitude"]+3,8,16)for r=2,#K,1 do 
local R=Vector3["new"](K[r-1]["X"],0,K[r-1]["Z"])
local B=Vector3["new"](K[r]["X"],0,K[r]["Z"])
local o=B-R 
local u=o["Magnitude"]if u>.01 then 
local B=R-e 
local u,n,i=o:Dot(o),2*B:Dot(o),B:Dot(B)-z*z 
local N=n*n-(4*u)*i if i<=0 and r==2 then return end
if N>=0 then 
local e=((-n-math["sqrt"](N)))/((2*u))
local R=((e>=0 and e<.999))and K[r-1]:Lerp(K[r],e)if R and((z>=16 or QT["_parkPtOk"](Vector3["new"](R["X"],H["Y"],R["Z"]),P,H["Y"])))then 
local H={}for w=1,r-1,1 do H[w]=K[w]end
H[#H+1]=R K=H QT["_bc"]("D5")return end
end
local T=B:Dot(B)-676 
local d=n*n-(4*u)*T if d>=0 and not((T<=0 and r==2))then 
local e=((-n-math["sqrt"](d)))/((2*u))if e>=0 and e<.999 then 
local z=K[r-1]:Lerp(K[r],e)
local R,B=0,z for H=r,#K,1 do R=R+(Vector3["new"](K[H]["X"]-B["X"],0,K[H]["Z"]-B["Z"]))["Magnitude"]B=K[H]end
local o=K[#K]
local u=(Vector3["new"](o["X"]-z["X"],0,o["Z"]-z["Z"]))["Magnitude"]if R>u*1.4+10 then 
local e=QT["_parkPtOk"](Vector3["new"](z["X"],H["Y"],z["Z"]),P,H["Y"])if e then 
local H={}for w=1,r-1,1 do H[w]=K[w]end
H[#H+1]=z K=H QT["_loopCut"]=((QT["_loopCut"]or 0))+1 QT["_bc"]("D6")return end
end
end
end
end
end
end)pcall(function()
local H=T["Position"]if QT["ReAnchor"]==false or#K<2 or(Vector3["new"](H["X"]-d["X"],0,H["Z"]-d["Z"]))["Magnitude"]<6 then return end
local P=Vector3["new"](H["X"],0,H["Z"])
local r,e,z=nil,40,0 for H=1,#K-1,1 do 
local R=Vector3["new"](K[H]["X"],0,K[H]["Z"])
local B=Vector3["new"](K[H+1]["X"],0,K[H+1]["Z"])-R 
local o=B["Magnitude"]if o>.01 then 
local z=R+B*math["clamp"](((P-R)):Dot(B)/((o*o)),0,1)
local u=((P-z))["Magnitude"]if u<e then r,e=H,u end
end
z=z+o if z>1500 then break end
end
if r then 
local e={P}for H=r+1,#K,1 do e[#e+1]=K[H]end
if#e>=2 then K=e d=H QT["_reanchor"]=((QT["_reanchor"]or 0))+1 end
end
end)QT["_lastWaypoints"]=K o:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],false)o:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],false)o["PlatformStand"]=false pcall(function()for H,P in ipairs(B:GetDescendants())do if P:IsA("BasePart")then P["CanCollide"]=false end
end
end)
local q=EC(n)
local f=c(Vector3["new"](d["X"],d["Y"]+6,d["Z"]),Vector3["new"](0,-20,0))
local wT=(f and f["Position"]["Y"])or(d["Y"]-q)
local DT=Vector3["new"](d["X"],0,d["Z"])
local ET=wT 
local PT=wT 
local rT=K[#K]
local eT=(not r["Manual"])and(((QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]or QT["Settings"]["AutoGrabFarm"]))and true)or false 
local zT=eT and A:GetAttribute("DeliveryState")or nil 
local RT=nil if eT then 
local H=e:FindFirstChild("DeliveryMarker")
local P=H and H:FindFirstChild("Ring")if P and P:IsA("BasePart")then RT=P["Position"]end
end
local BT=0 
local oT=Vector3["new"]((n:GetPivot())["LookVector"]["X"],0,(n:GetPivot())["LookVector"]["Z"])if oT["Magnitude"]<.01 then 
local H=(n:GetPivot())["LookVector"]oT=Vector3["new"](H["X"],0,H["Z"])end
if oT["Magnitude"]<.01 then oT=Vector3["new"](0,0,-1)end
local uT=CFrame["lookAt"](Vector3["zero"],oT["Unit"])
local nT=CFrame["new"](d["X"],ET+q,d["Z"])*uT z=R["RenderStepped"]:Connect(function()if T and T["Parent"]then T["AssemblyAngularVelocity"]=Vector3["zero"]end
end)QT["_travelRot"]=nil pcall(function()R:UnbindFromRenderStep("VX_HeadingLock")end)R:BindToRenderStep("VX_HeadingLock",Enum["RenderPriority"]["Last"]["Value"]+10,function()
local H=QT["_travelRot"]if H and(n and n["Parent"])then 
local P=n:GetPivot()if P["LookVector"]:Dot(H["LookVector"])<.99995 then n:PivotTo(CFrame["new"](P["Position"])*H)end
end
end)
local iT=QT["DriveTune"]or{}for H,w in pairs(P["DRV"])do if iT[H]==nil then iT[H]=w end
end
QT["DriveTune"]=iT 
local NT={Vector3["new"](DT["X"],0,DT["Z"])}for H=1,#K,1 do 
local P=Vector3["new"](K[H]["X"],0,K[H]["Z"])if((P-NT[#NT]))["Magnitude"]>.3 then NT[#NT+1]=P end
end
if#NT<2 then NT[2]=NT[1]+Vector3["new"](0,0,-0.5)end
do 
local H,P={[1]=true,[#NT]=true},{{1;
#NT}}while#P>0 do 
local r=table["remove"](P)
local e,z=NT[r[1]],NT[r[2]]-NT[r[1]]
local R=z:Dot(z)
local B,o=0,nil for H=r[1]+1,r[2]-1,1 do 
local P=R>1e-006 and math["clamp"](((NT[H]-e)):Dot(z)/R,0,1)or 0 
local r=((NT[H]-((e+z*P))))["Magnitude"]if r>B then B,o=r,H end
end
if o and B>iT["Simplify"]then H[o]=true P[#P+1]={r[1],o}P[#P+1]={o;
r[2]}end
end
local r={}for w=1,#NT,1 do if H[w]then r[#r+1]=NT[w]end
end
NT=r end
local TT,dT={NT[1]},{0}
local function CT(H)
local P=TT[#TT]
local r=H-P 
local e=r["Magnitude"]if e<.05 then return end
local z=math["max"](1,math["ceil"](e/iT["Step"]))for H=1,z,1 do TT[#TT+1]=P+r*((H/z))dT[#TT]=0 end
end
local AT=#NT for H=2,AT-1,1 do 
local P,r,e=NT[H-1],NT[H],NT[H+1]
local z,R=((r-P))["Magnitude"],((e-r))["Magnitude"]
local B,o=((r-P))["Unit"],((e-r))["Unit"]
local u=math["acos"](math["clamp"](B:Dot(o),-1,1))if u<.02 or z<.05 or R<.05 then CT(r)else 
local P=Vector3["new"](B["Z"],0,-B["X"])
local e=o:Dot(P)>0 
local n=u*.5 
local i=math["min"](iT["RMax"],((e and iT["CutL"]or iT["CutR"]))/math["max"](1/math["cos"](n)-1,1e-006))
local N=i*math["tan"](n)
local T=math["min"](z*((H==2 and.9 or.5)),R*((H==AT-1 and.9 or.5)))if N>T then N=T i=N/math["max"](math["tan"](n),.0001)end
local d=r-B*N CT(d)
local C=d+((e and P or-P))*i 
local A=d-C 
local x=math["max"](2,math["ceil"]((i*u)/iT["Step"]))dT[#TT]=1/math["max"](i,.5)for H=1,x,1 do 
local P=(u*H)/x TT[#TT+1]=(C+A*math["cos"](P))+B*((i*math["sin"](P)))dT[#TT]=1/math["max"](i,.5)end
end
end
CT(NT[AT])if#TT<2 then TT[2]=TT[1]+Vector3["new"](0,0,-0.5)dT[2]=0 end
local xT=#TT 
local MT=table["create"](xT,0)for H=2,xT,1 do MT[H]=MT[H-1]+((TT[H]-TT[H-1]))["Magnitude"]end
local ZT=math["max"](MT[xT],.01)
local pT=table["create"](xT,false)for H=1,xT,1 do if dT[H]>0 then 
local w=H while w>=1 and MT[H]-MT[w]<10 do pT[w]=true w=w-1 end
w=H while w<=xT and MT[w]-MT[H]<10 do pT[w]=true w=w+1 end
end
end
local vT=((not r["Manual"]or r["FarmPace"]))and(QT["FarmProfile"]and QT["FarmProfile"][QT["FarmJob"]()or ""])or{}
local gT=table["create"](xT,g)for H=1,xT,1 do if dT[H]>0 then gT[H]=math["min"](X,math["sqrt"](((vT["ALat"]or iT["ALat"]))/dT[H]))end
end
local FT=vT["AAcc"]or iT["AAcc"]gT[xT]=3 
local XT=math["max"](iT["StopDistMin"]or 70,X*((iT["StopDistK"]or 1)),((X*X))/((2*((vT["AStopMax"]or iT["AStopMax"]or 65)))))
local IT=math["max"](28,((X*X))/((2*XT)))for H=xT-1,1,-1 do 
local P=(ZT-MT[H]<XT)and IT or iT["ABrake"]gT[H]=math["min"](gT[H],math["sqrt"](gT[H+1]^2+(2*P)*((MT[H+1]-MT[H]))))end
do 
local H=T["AssemblyLinearVelocity"]
local P=(#TT>=2)and Vector3["new"](TT[math["min"](xT,4)]["X"]-TT[1]["X"],0,TT[math["min"](xT,4)]["Z"]-TT[1]["Z"])or Vector3["zero"]
local r=P["Magnitude"]>.01 and oT["Unit"]:Dot(P["Unit"])<0 gT[1]=math["min"](gT[1],math["max"](r and 2.5 or 14,(Vector3["new"](H["X"],0,H["Z"]))["Magnitude"]))for H=2,xT,1 do gT[H]=math["min"](gT[H],math["sqrt"](gT[H-1]^2+(2*FT)*((MT[H]-MT[H-1]))))end
end
local function LT(H,w)w=w or 1 if H<=0 then return TT[1],gT[1],1 end
if H>=ZT then return TT[xT],gT[xT],xT end
while w<xT-1 and MT[w+1]<H do w=w+1 end
local D=MT[w+1]-MT[w]
local E=D>1e-006 and((H-MT[w]))/D or 0 return TT[w]:Lerp(TT[w+1],E),gT[w]+((gT[w+1]-gT[w]))*E,w end
local ST=RaycastParams["new"]()ST["FilterType"]=Enum["RaycastFilterType"]["Exclude"]do 
local H={A["Character"];
e:FindFirstChild("SpawnedVehicles")or n}
local P=e:FindFirstChild("Map")for w,D in ipairs({"Streetscape","ExtraLights";
"Viaduct"})do 
local E=P and P:FindFirstChild(D)if E then H[#H+1]=E end
end
ST["FilterDescendantsInstances"]=H end
ST["IgnoreWater"]=true 
local function YT(H,P,r)for z=.75,7.5,.75 do 
local R=H+P*z 
local B=e:Raycast(Vector3["new"](R["X"],r+4,R["Z"]),Vector3["new"](0,-8,0),ST)if B and B["Position"]["Y"]-r>.4 then return z end
end
return 99 end
local cT,JT,VT=0,1,1 
local jT,UT,lT=0,0,0 
local bT=oT["Unit"]
local hT=gT[1]QT["_arrivedStop"]=false 
local OT=e:FindFirstChild("SpawnedVehicles")
local yT,mT,tT,WT,KT,sT=nil,0,math["huge"],0,0,nil 
local GT,aT,qT,kT,wz={},0,0,0,os["clock"]()
local Dz={["t"]=0,["lat"]=0,["veh"]=nil;
["n"]=0;
["fwd"]=nil}QT["_driveAbort"]=nil 
local Ez={["cap"]=tonumber(vT["RealCap"])}if QT["_mob90"](n)then Ez["cap"]=315 end
local Pz={["On"]=true;
["SafeStep"]=11,["Floor"]=150,["Win"]=48;
["Rise"]=.04,["srt"]=table["create"](48)}if QT["_mob90"](n)then Pz["SafeStep"]=16 end
local rz,ez,zz={},0,Pz["Floor"]if QT["IsMobile"]and Pz["On"]then QT["_mobFpsCap"]=Pz["Floor"]end
while cT<ZT-.05 do if not QT["Running"]or p[v["sk"]]~=F or QT["_arrivedStop"]then break end
if QT["_userAbort"]then QT["_driveAbort"]="user"break end
if QT["_farmThreads"]and((QT["_farmThreads"][coroutine["running"]()]or QT["_farmGen"]))~=QT["_farmGen"]then QT["_driveAbort"]="stale"break end
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not H and not r["Manual"]then if T then Hz(T,.5)end
break end
local P=R["Heartbeat"]:Wait()
local z=os["clock"]()
local B=math["clamp"](P,.001,.05)do 
local H=QT["_drvT"]or{}QT["_drvT"]=H H[1],H[2],H[3],H[4],H[5],H[6],H[7]=z,cT,ZT,hT,T and T["AssemblyLinearVelocity"]["Magnitude"]or-1,((H[6]or 0))+1,tT end
if QT["IsMobile"]and Pz["On"]then ez=ez%Pz["Win"]+1 rz[ez]=P 
local H=#rz if H>=8 then 
local P=Pz["srt"]for H=1,H,1 do P[H]=rz[H]end
table["sort"](P)
local r=P[math["max"](1,math["floor"](H*.95))]
local e=math["clamp"](Pz["SafeStep"]/math["max"](r,.0041666666666666666),Pz["Floor"],Ez["cap"]or 250)zz=(e<zz)and e or(zz+((e-zz))*Pz["Rise"])QT["_mobFpsCap"]=zz end
end
if not n["Parent"]or not T["Parent"]or o["Health"]<=0 or not o["Parent"]then QT["_driveAbort"]="gone"break end
if yT then 
local H=T["Position"]
local r=(Vector3["new"](H["X"]-yT["X"],0,H["Z"]-yT["Z"]))["Magnitude"]mT=(r>iT["DriftMax"]+hT*P)and(mT+P)or 0 if mT>iT["DriftTime"]then QT["_driveAbort"]="desync "..math["floor"](r)break end
end
if eT and os["clock"]()>=BT then BT=os["clock"]()+.2 
local H=A:GetAttribute("DeliveryState")if r["EarlyLeg"]and(zT=="ToShop"and H=="ToHome")then zT=H RT=nil end
local P=(H~=zT)or(not A:GetAttribute("DeliveryJob"))if not P and RT then 
local H=e:FindFirstChild("DeliveryMarker")
local r=H and H:FindFirstChild("Ring")if r and r:IsA("BasePart")then if(Vector3["new"](r["Position"]["X"]-RT["X"],0,r["Position"]["Z"]-RT["Z"]))["Magnitude"]>60 then P=true end
end
end
if P then QT["_driveAbort"]="jobchange"break end
end
wC=os["clock"]()DC=os["clock"]()QT["_farmBeat"]=os["clock"]()if not o["Sit"]and(i and i["Parent"])then pcall(function()i:Sit(o)end)QT["_unsitAt"]=QT["_unsitAt"]or os["clock"]()if os["clock"]()-QT["_unsitAt"]>1.5 then QT["_unsitAt"]=nil QT["_driveAbort"]="unseated"break end
else QT["_unsitAt"]=nil end
local u=A:GetAttribute("DeliveryArrived")==true if not u then Dz["arrF"]=true end
if not r["Manual"]and(u and(((ZT-cT<40)or(QT["ArriveStopAny"]~=false and(Dz["arrF"]and(hT<=80 and ZT-cT<400))))))then QT["_arrivedStop"]=true break end
local N,d N,d,JT=LT(cT,JT)
local C=math["min"](X,QT["_edCap"]or math["huge"],QT["_mobFpsCap"]or math["huge"])if OT and os["clock"]()>=KT then KT=os["clock"]()+.1 tT,sT=math["huge"],nil 
local H=iT["FollowLook"]+hT*.9 for P,r in ipairs(OT:GetChildren())do if r~=n and(not GT[r]and r:IsA("Model"))then 
local P=(r:GetPivot())["Position"]-DT 
local e=P["X"]*bT["X"]+P["Z"]*bT["Z"]if e>2 and(e<H and(math["abs"](P["Y"]-PT)<8 and math["abs"](P["X"]*bT["Z"]-P["Z"]*bT["X"])<iT["FollowLat"]))then 
local H=r["PrimaryPart"]
local P=H and H["AssemblyLinearVelocity"]or Vector3["zero"]
local z=math["max"](0,P["X"]*bT["X"]+P["Z"]*bT["Z"])
local R=z+math["sqrt"](((2*iT["ABrake"])*.6)*math["max"](0,e-iT["FollowGap"]))if R<tT then tT,sT,Dz["fwd"]=R,r,e end
end
end
end
if sT and(tT<hT and(os["clock"]()>=Dz["t"]and(hT>40 and((Dz["fwd"]or 1000000000))<math["max"](90,hT*.5))))then 
local P=iT["PassOffset"]or 5.5 
local r=jT-P 
local e,z=-bT["Z"],bT["X"]
local R=math["abs"](r)<=((iT["PassMax"]or 9))if R then for r,B in ipairs(OT:GetChildren())do if B~=n and(B~=sT and B:IsA("Model"))then 
local r=(B:GetPivot())["Position"]-DT 
local o=r["X"]*bT["X"]+r["Z"]*bT["Z"]
local u=r["X"]*e+r["Z"]*z if o>-15 and(o<H and(math["abs"](r["Y"]-PT)<8 and math["abs"](u-P)<iT["FollowLat"]+1))then R=false break end
end
end
end
if R and YT(DT+bT*6,Vector3["new"](e,0,z),ET)<P+1.5 then R=false end
if R then Dz["t"],Dz["lat"],Dz["veh"],Dz["n"]=os["clock"]()+((iT["PassHold"]or 2.5)),r,sT,Dz["n"]+1 end
end
if os["clock"]()<Dz["t"]and Dz["veh"]then 
local H=Dz["veh"]["Parent"]and((Dz["veh"]:GetPivot())["Position"]-DT)if H and(H["X"]*bT["X"]+H["Z"]*bT["Z"])>-12 then Dz["t"]=math["max"](Dz["t"],os["clock"]()+.3)end
if sT==Dz["veh"]then tT,sT=math["huge"],nil end
end
if sT and tT<hT then if WT==0 then aT=aT+1 end
WT=WT+.1 if WT>iT["FollowGiveUp"]then GT[sT],tT,WT=true,math["huge"],0 end
else WT=0 end
end
local x=hT hT=math["max"](2.5,math["min"](d,C,hT+FT*B))if x>C and C<d then hT=math["max"](hT,math["min"](d,x-iT["ABrake"]*B))end
if tT<hT then hT=math["max"](tT,math["min"](hT,x-iT["ABrake"]*B))end
do 
local H=LT(cT,JT)
local P=LT((cT+iT["Lead"])+hT*((iT["LeadK"]or.06)),JT)
local r=Vector3["new"](P["X"]-H["X"],0,P["Z"]-H["Z"])r=r["Magnitude"]>.01 and r["Unit"]or bT 
local e=bT:Dot(r)if e<0 then hT=math["min"](hT,math["max"](0,x-iT["ABrake"]*B))Dz["piv"]=Dz["piv"]or os["clock"]()if os["clock"]()-Dz["piv"]>2 then hT=iT["TurnMin"]end
else Dz["piv"]=nil end
if e>=0 and e<iT["TurnGate"]then 
local H=iT["TurnMin"]+(((g-iT["TurnMin"]))*math["clamp"](e,0,iT["TurnGate"]))/iT["TurnGate"]hT=math["min"](hT,math["max"](iT["TurnMin"],H,x-iT["ABrake"]*B))end
end
cT=math["min"](ZT,cT+hT*B)
local M M,N,JT=LT(cT,JT)
local Z=iT["Lead"]+hT*((iT["LeadK"]or.06))
local Q Q,N,VT=LT(cT+Z,math["max"](VT,JT))
local I=Vector3["new"](Q["X"]-M["X"],0,Q["Z"]-M["Z"])I=I["Magnitude"]>.01 and I["Unit"]or bT 
local L=Vector3["new"](I["Z"],0,-I["X"])if os["clock"]()>=lT then lT=os["clock"]()+.1 if os["clock"]()<Dz["t"]then UT=Dz["lat"]elseif pT[JT]then elseif cT>12 and ZT-cT>25 then 
local H=(M+I*4)+L*jT 
local P=YT(H,L,ET)
local r=YT(H,-L,ET)
local e=iT["Clear"]if P<e and r<e then UT=jT+((P-r))*.5 elseif P<e then UT=jT-((e-P))*.6 elseif r<e then UT=jT+((e-r))*.6 elseif P>6.5 and r>6.5 then UT=UT*.97 end
UT=math["clamp"](UT,-6,6)else UT=UT*.8 end
if QT["_dodgeLat"]and cT>3 then 
local H=QT["_dodgeLat"](LT,cT,JT,hT,jT,UT,ET)if H then UT,Dz["dodge"]=H,os["clock"]()+.5 end
end
end
local S=UT-jT 
local Y=((os["clock"]()<Dz["t"]or os["clock"]()<((Dz["dodge"]or 0))))and((iT["PassRate"]or 14))or 2 jT=jT+math["clamp"](S,-Y*B,Y*B)DT=M+L*jT 
local c=y(DT["X"],DT["Z"],ET)if not c or c<-10 then c=ET or wT end
ET=c PT=PT+((c-PT))*math["clamp"](B*22,.35,1)
local J=((Q+L*jT))-DT J=Vector3["new"](J["X"],0,J["Z"])if J["Magnitude"]>.05 then 
local H=J["Unit"]if bT:Dot(H)<0 then 
local P=(((iT["PivotRate"]or 7))*B)*(((bT["X"]*H["Z"]-bT["Z"]*H["X"])>=0 and 1 or-1))bT=(Vector3["new"](bT["X"]*math["cos"](P)-bT["Z"]*math["sin"](P),0,bT["X"]*math["sin"](P)+bT["Z"]*math["cos"](P)))["Unit"]else 
local P=math["max"](iT["YawRate"],hT/((iT["YawSpeedDiv"]or 9)))bT=bT:Lerp(H,1-math["exp"](-P*B))if bT["Magnitude"]<.01 then bT=H else bT=bT["Unit"]end
end
end
uT=CFrame["lookAt"](Vector3["zero"],bT)QT["_travelRot"]=uT 
local V=CFrame["new"](DT["X"],PT+q,DT["Z"])*uT if Ez["cap"]then 
local H=os["clock"]()if Ez["p"]then 
local P=Vector3["new"](DT["X"]-Ez["p"]["X"],0,DT["Z"]-Ez["p"]["Z"])
local r=Ez["cap"]*math["max"](H-Ez["t"],.0041666666666666666)if P["Magnitude"]>r then cT=math["max"](0,cT-((P["Magnitude"]-r)))DT=Vector3["new"](Ez["p"]["X"],DT["Y"],Ez["p"]["Z"])+P["Unit"]*r V=CFrame["new"](DT["X"],PT+q,DT["Z"])*uT Ez["n"]=((Ez["n"]or 0))+1 end
local e=(n:GetPivot())["Position"]
local z=Vector3["new"](DT["X"]-e["X"],0,DT["Z"]-e["Z"])
local R=Ez["cap"]*math["max"](H-Ez["t"],.0041666666666666666)if z["Magnitude"]>R then 
local H=Vector3["new"](e["X"],DT["Y"],e["Z"])+z["Unit"]*R cT=math["max"](0,cT-(Vector3["new"](DT["X"]-H["X"],0,DT["Z"]-H["Z"]))["Magnitude"])DT=H V=CFrame["new"](DT["X"],PT+q,DT["Z"])*uT Ez["a"]=((Ez["a"]or 0))+1 end
end
Ez["p"],Ez["t"]=DT,H end
nT=V n:PivotTo(V)if T then T["AssemblyLinearVelocity"]=bT*((QT["IsMobile"]and math["min"](hT,Pz["SafeStep"]/B)or hT))T["AssemblyAngularVelocity"]=Vector3["zero"]end
yT=T["Position"]kT=kT+1 qT=qT+((os["clock"]()-z))end
QT["_lastDrive"]={["len"]=ZT,["n"]=xT;
["lat"]=jT;
["t"]=os["clock"]()-wz;
["frames"]=kT;
["busyMs"]=qT*1000;
["abort"]=QT["_driveAbort"],["brakes"]=aT;
["passes"]=Dz["n"],["done"]=cT>=ZT-.05,["govN"]=Ez["n"],["govA"]=Ez["a"]}if QT["_driveAbort"]then 
local H=QT["_driveAbort"]=="user"and math["clamp"](T["AssemblyLinearVelocity"]["Magnitude"]/170,.3,1)or.3 if T["Parent"]then Hz(T,H)end
QT["_bc"]("D7")return false end
if n and(n["Parent"]and T)then 
local H=(Vector3["new"](T["AssemblyLinearVelocity"]["X"],0,T["AssemblyLinearVelocity"]["Z"]))["Magnitude"]Hz(T,math["clamp"](H/170,.3,QT["_arrivedStop"]and.6 or.7))if not r["Manual"]or r["Hold"]then QT["ParkHold"]["cf"],QT["ParkHold"]["veh"]=QT["LevelParkCF"](n),n end
end
if z then pcall(function()z:Disconnect()end)pcall(function()R:UnbindFromRenderStep("VX_HeadingLock")end)QT["_travelRot"]=nil z=nil end
if r["FaceTarget"]and(r["Manual"]and(n and n["Parent"]))then 
local H=typeof(r["FaceTarget"])=="Vector3"and r["FaceTarget"]or(r["FaceTarget"]["Position"]or nil)if H then 
local P=n:GetPivot()
local r=Vector3["new"](H["X"]-P["Position"]["X"],0,H["Z"]-P["Position"]["Z"])if r["Magnitude"]>.5 then 
local H=CFrame["lookAt"](P["Position"],P["Position"]+r["Unit"])n:PivotTo(H)if T then T["AssemblyLinearVelocity"]=Vector3["zero"]T["AssemblyAngularVelocity"]=Vector3["zero"]end
end
end
end
local Rz=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not Rz and not r["Manual"]then Mz()end
if r["Dismount"]then Gz()end
Z["wait"](.2)return true end)if z then pcall(function()z:Disconnect()end)pcall(function()R:UnbindFromRenderStep("VX_HeadingLock")end)QT["_travelRot"]=nil z=nil end
if r and r["FarmPace"]then QT["_forceJob"]=r["_fj"]end
gz=false return B and(o==true)end
local function rC(H,P)
local r=typeof(H)=="CFrame"and H["Position"]or H return PC(r,P)end
QT["TeleportEntity"]=rC if AT and xT then 
local H={["🌸"]="ต้นไม้";
["🌺"]="ต้นไม้",["🌻"]="ต้นไม้";
["🌹"]="ต้นไม้";
["🌷"]="ต้นไม้",["🌼"]="ต้นไม้",["💐"]="ต้นไม้",["🌵"]="ต้นไม้",["🌴"]="ต้นไม้",["🌳"]="ต้นไม้",["🌲"]="ต้นไม้";
["🎋"]="ต้นไม้",["🎍"]="ต้นไม้";
["🍀"]="ต้นไม้";
["☘️"]="ต้นไม้",["🌿"]="ต้นไม้",["🍃"]="ต้นไม้";
["🍂"]="ต้นไม้",["🍁"]="ต้นไม้",["🌱"]="ต้นไม้",["🪴"]="ต้นไม้";
["🪷"]="ต้นไม้";
["🫧"]="ต้นไม้";
["🌾"]="ต้นไม้";
["🪨"]="ต้นไม้";
["🍎"]="ผลไม้",["🍊"]="ผลไม้";
["🍋"]="ผลไม้";
["🍇"]="ผลไม้",["🍓"]="ผลไม้",["🫐"]="ผลไม้";
["🍈"]="ผลไม้";
["🍑"]="ผลไม้",["🍒"]="ผลไม้",["🍍"]="ผลไม้",["🥭"]="ผลไม้";
["🥝"]="ผลไม้";
["🍌"]="ผลไม้",["🍉"]="ผลไม้",["🥥"]="ผลไม้";
["🫒"]="ผลไม้";
["🍐"]="ผลไม้",["🍏"]="ผลไม้",["🫙"]="อาหาร",["🍞"]="อาหาร",["🥐"]="อาหาร";
["🥖"]="อาหาร";
["🐼"]="สัตว์";
["🐨"]="สัตว์";
["🐻"]="สัตว์";
["🦁"]="สัตว์",["🐯"]="สัตว์";
["🐮"]="สัตว์";
["🐷"]="สัตว์";
["🐸"]="สัตว์";
["🐙"]="สัตว์",["🐧"]="สัตว์",["🐦"]="สัตว์";
["🦆"]="สัตว์",["🦅"]="สัตว์",["🦉"]="สัตว์",["🦇"]="สัตว์";
["🐝"]="สัตว์";
["🦋"]="สัตว์";
["🐛"]="สัตว์";
["🐢"]="สัตว์",["🦎"]="สัตว์",["🐍"]="สัตว์",["🐊"]="สัตว์",["🐘"]="สัตว์",["🦏"]="สัตว์",["🦛"]="สัตว์";
["🦒"]="สัตว์";
["🦓"]="สัตว์";
["🐃"]="สัตว์",["🐂"]="สัตว์";
["🐄"]="สัตว์",["🐎"]="สัตว์",["🐖"]="สัตว์";
["🐏"]="สัตว์";
["🐑"]="สัตว์";
["🦙"]="สัตว์";
["🐐"]="สัตว์";
["🦌"]="สัตว์",["🦜"]="สัตว์";
["🐓"]="สัตว์";
["🦃"]="สัตว์",["🐇"]="สัตว์";
["🐁"]="สัตว์",["🐀"]="สัตว์",["🦔"]="สัตว์";
["🐿️"]="สัตว์";
["🦫"]="สัตว์",["🦦"]="สัตว์",["🦥"]="สัตว์",["🐈"]="สัตว์";
["🐩"]="สัตว์";
["🐕"]="สัตว์",["🦮"]="สัตว์",["🐈⬛"]="สัตว์",["🐟"]="สัตว์",["🐠"]="สัตว์";
["🐡"]="สัตว์";
["🦈"]="สัตว์",["🐳"]="สัตว์";
["🐋"]="สัตว์";
["🐬"]="สัตว์",["🔧"]="เครื่องมือ";
["🔨"]="เครื่องมือ";
["⚒️"]="เครื่องมือ",["🛠️"]="เครื่องมือ",["⛏️"]="เครื่องมือ";
["🪛"]="เครื่องมือ",["🪚"]="เครื่องมือ",["🔩"]="เครื่องมือ";
["⚙️"]="เครื่องมือ",["🪤"]="เครื่องมือ";
["🧲"]="เครื่องมือ";
["🪜"]="เครื่องมือ";
["🪝"]="เครื่องมือ",["🔗"]="เครื่องมือ";
["⛓️"]="เครื่องมือ";
["🧰"]="เครื่องมือ",["🪣"]="เครื่องมือ";
["💡"]="เครื่องมือ";
["🔋"]="เครื่องมือ";
["🔌"]="เครื่องมือ",["📡"]="เครื่องมือ",["🧯"]="เครื่องมือ",["🪓"]="เครื่องมือ",["✂️"]="เครื่องมือ";
["✂"]="เครื่องมือ";
["👟"]="รองเท้า",["👠"]="รองเท้า";
["👡"]="รองเท้า";
["👢"]="รองเท้า",["👞"]="รองเท้า";
["👣"]="รองเท้า",["🥿"]="รองเท้า";
["🩴"]="รองเท้า",["🥾"]="รองเท้า",["👕"]="รองเท้า",["👔"]="รองเท้า",["👗"]="รองเท้า";
["👘"]="รองเท้า",["👒"]="รองเท้า";
["🎩"]="รองเท้า";
["🧢"]="รองเท้า";
["👑"]="รองเท้า",["🧣"]="รองเท้า",["🧤"]="รองเท้า",["🧥"]="รองเท้า",["👙"]="รองเท้า";
["👚"]="รองเท้า";
["👛"]="รองเท้า";
["👜"]="รองเท้า";
["👝"]="รองเท้า";
["🎒"]="รองเท้า";
["🩱"]="รองเท้า",["🩲"]="รองเท้า",["🩳"]="รองเท้า";
["🩺"]="รองเท้า",["👖"]="รองเท้า";
["🚤"]="ยานพาหนะ",["🛥️"]="ยานพาหนะ";
["🛥"]="ยานพาหนะ",["🛶"]="ยานพาหนะ";
["⛴️"]="ยานพาหนะ",["⛴"]="ยานพาหนะ",["🛳️"]="ยานพาหนะ";
["🛳"]="ยานพาหนะ",["👓"]="รองเท้า",["🕶️"]="รองเท้า";
["🕶"]="รองเท้า",["🥽"]="รองเท้า",["⌚"]="รองเท้า",["💍"]="รองเท้า";
["🧦"]="รองเท้า";
["🦺"]="รองเท้า",["🥻"]="รองเท้า",["🩰"]="รองเท้า";
["⛑️"]="รองเท้า",["⛑"]="รองเท้า",["🪖"]="รองเท้า";
["🎽"]="รองเท้า",["🚑"]="ยานพาหนะ",["🚒"]="ยานพาหนะ",["🚓"]="ยานพาหนะ";
["🚕"]="ยานพาหนะ";
["🚗"]="ยานพาหนะ";
["🚙"]="ยานพาหนะ";
["🚌"]="ยานพาหนะ",["🚎"]="ยานพาหนะ";
["🚐"]="ยานพาหนะ";
["🚚"]="ยานพาหนะ";
["🚛"]="ยานพาหนะ",["🚜"]="ยานพาหนะ",["🏎️"]="ยานพาหนะ",["🏍️"]="ยานพาหนะ";
["🛵"]="ยานพาหนะ";
["🚲"]="ยานพาหนะ";
["🛺"]="ยานพาหนะ";
["🛻"]="ยานพาหนะ",["🚁"]="ยานพาหนะ";
["✈️"]="ยานพาหนะ";
["🚀"]="ยานพาหนะ",["🛸"]="ยานพาหนะ";
["⛵"]="ยานพาหนะ",["🚢"]="ยานพาหนะ";
["🚂"]="ยานพาหนะ",["🚃"]="ยานพาหนะ",["🚄"]="ยานพาหนะ";
["🚅"]="ยานพาหนะ";
["🚆"]="ยานพาหนะ";
["🚇"]="ยานพาหนะ";
["🚈"]="ยานพาหนะ",["🚉"]="ยานพาหนะ",["🚊"]="ยานพาหนะ",["🚝"]="ยานพาหนะ",["🚞"]="ยานพาหนะ";
["🚋"]="ยานพาหนะ",["🚍"]="ยานพาหนะ";
["🛤️"]="ยานพาหนะ",["🛣️"]="ยานพาหนะ";
["⛽"]="ยานพาหนะ";
["🚦"]="ยานพาหนะ",["🚥"]="ยานพาหนะ";
["🎸"]="เครื่องดนตรี";
["🎺"]="เครื่องดนตรี";
["🎻"]="เครื่องดนตรี",["🎷"]="เครื่องดนตรี";
["🥁"]="เครื่องดนตรี",["🪘"]="เครื่องดนตรี";
["🎹"]="เครื่องดนตรี";
["🪗"]="เครื่องดนตรี";
["🪕"]="เครื่องดนตรี";
["🎙️"]="เครื่องดนตรี",["🎚️"]="เครื่องดนตรี",["🎛️"]="เครื่องดนตรี";
["🎼"]="เครื่องดนตรี";
["🎵"]="เครื่องดนตรี";
["🎶"]="เครื่องดนตรี";
["🎤"]="เครื่องดนตรี";
["🔔"]="เครื่องดนตรี",["🔕"]="เครื่องดนตรี",["🏙️"]="อาคาร",["🏢"]="อาคาร",["🏣"]="อาคาร",["🏤"]="อาคาร",["🏥"]="อาคาร";
["🏦"]="อาคาร";
["🏧"]="อาคาร";
["🏨"]="อาคาร";
["🏩"]="อาคาร";
["🏪"]="อาคาร",["🏫"]="อาคาร";
["🏬"]="อาคาร";
["🏭"]="อาคาร";
["🏯"]="อาคาร",["🏰"]="อาคาร";
["🗼"]="อาคาร";
["🗽"]="อาคาร",["⛪"]="อาคาร",["🕌"]="อาคาร",["🛕"]="อาคาร";
["🕍"]="อาคาร";
["⛩️"]="อาคาร";
["🕋"]="อาคาร";
["🏠"]="อาคาร";
["🏡"]="อาคาร",["🏚️"]="อาคาร";
["🏗️"]="อาคาร",["🧱"]="อาคาร",["🏛️"]="อาคาร",["⛲"]="อาคาร",["🌁"]="อาคาร",["🌃"]="อาคาร";
["🌆"]="อาคาร";
["🌇"]="อาคาร";
["🌉"]="อาคาร",["🌌"]="อาคาร";
["🗺️"]="อาคาร",["🗻"]="อาคาร";
["🏔️"]="อาคาร",["🍕"]="อาหาร",["🍔"]="อาหาร";
["🍟"]="อาหาร",["🌭"]="อาหาร",["🍿"]="อาหาร";
["🧂"]="อาหาร",["🥓"]="อาหาร",["🥚"]="อาหาร",["🍳"]="อาหาร",["🧈"]="อาหาร",["🥞"]="อาหาร",["🧇"]="อาหาร",["🥩"]="อาหาร",["🍗"]="อาหาร",["🍖"]="อาหาร";
["🌮"]="อาหาร";
["🌯"]="อาหาร",["🫔"]="อาหาร";
["🥙"]="อาหาร",["🧆"]="อาหาร",["🥚"]="อาหาร";
["🍱"]="อาหาร";
["🍘"]="อาหาร";
["🍙"]="อาหาร",["🍚"]="อาหาร",["🍛"]="อาหาร";
["🍜"]="อาหาร";
["🍝"]="อาหาร",["🍠"]="อาหาร";
["🍢"]="อาหาร";
["🍣"]="อาหาร",["🍤"]="อาหาร";
["🍥"]="อาหาร";
["🥮"]="อาหาร",["🍡"]="อาหาร",["🍦"]="อาหาร";
["🍧"]="อาหาร";
["🍨"]="อาหาร";
["🍩"]="อาหาร";
["🍪"]="อาหาร";
["🎂"]="อาหาร";
["🍰"]="อาหาร",["🧁"]="อาหาร",["🥧"]="อาหาร",["🍫"]="อาหาร",["🍬"]="อาหาร",["🍭"]="อาหาร";
["🍮"]="อาหาร";
["🍯"]="อาหาร",["☕"]="อาหาร";
["🍵"]="อาหาร";
["🧃"]="อาหาร";
["🥤"]="อาหาร";
["🧋"]="อาหาร";
["🍶"]="อาหาร",["🍾"]="อาหาร",["🍷"]="อาหาร",["🍸"]="อาหาร",["🍹"]="อาหาร";
["🧉"]="อาหาร";
["🍺"]="อาหาร";
["🫗"]="อาหาร",["🥛"]="อาหาร",["⚽"]="กีฬา",["🏀"]="กีฬา",["🏈"]="กีฬา",["⚾"]="กีฬา",["🥎"]="กีฬา",["🏐"]="กีฬา";
["🏉"]="กีฬา";
["🎾"]="กีฬา";
["🏸"]="กีฬา",["🏒"]="กีฬา";
["🏑"]="กีฬา";
["🥍"]="กีฬา";
["🏏"]="กีฬา",["🪃"]="กีฬา",["🏓"]="กีฬา",["🏸"]="กีฬา",["🥊"]="กีฬา";
["🥋"]="กีฬา";
["🎽"]="กีฬา";
["🛹"]="กีฬา";
["🛷"]="กีฬา",["🛼"]="กีฬา";
["⛸️"]="กีฬา";
["🏂"]="กีฬา",["🏋️"]="กีฬา",["🤸"]="กีฬา";
["🏊"]="กีฬา";
["🧗"]="กีฬา",["🚵"]="กีฬา";
["🎯"]="กีฬา";
["🏹"]="กีฬา",["🎣"]="กีฬา";
["🤿"]="กีฬา";
["🎿"]="กีฬา",["⛷️"]="กีฬา",["🏌️"]="กีฬา";
["🎮"]="ของเล่น";
["🕹️"]="ของเล่น";
["🎲"]="ของเล่น",["🧩"]="ของเล่น",["🪁"]="ของเล่น";
["🪆"]="ของเล่น",["🪅"]="ของเล่น",["🎁"]="ของเล่น",["🎀"]="ของเล่น";
["🎊"]="ของเล่น";
["🎉"]="ของเล่น"}
local P={["ต้นไม้"]="ต้นไม้";
["ดอกไม้"]="ต้นไม้";
["พืช"]="ต้นไม้";
["ต้น"]="ต้นไม้",["plant"]="ต้นไม้",["tree"]="ต้นไม้";
["flower"]="ต้นไม้";
["ผลไม้"]="ผลไม้";
["ผล"]="ผลไม้";
["fruit"]="ผลไม้";
["สัตว์"]="สัตว์";
["สัตว์เลี้ยง"]="สัตว์",["animal"]="สัตว์";
["pet"]="สัตว์";
["เครื่องมือ"]="เครื่องมือ",["อุปกรณ์ช่าง"]="เครื่องมือ";
["tool"]="เครื่องมือ";
["wrench"]="เครื่องมือ",["รองเท้า"]="รองเท้า";
["สวมใส่"]="รองเท้า",["สวนใส่"]="รองเท้า";
["ใส่เท้า"]="รองเท้า";
["ใส่ขา"]="รองเท้า",["สวม"]="รองเท้า";
["เสื้อผ้า"]="รองเท้า",["เครื่องแต่งกาย"]="รองเท้า",["เสื้อ"]="รองเท้า",["กระเป๋า"]="รองเท้า",["หมวก"]="รองเท้า";
["shoe"]="รองเท้า",["shoes"]="รองเท้า";
["clothing"]="รองเท้า";
["wear"]="รองเท้า",["outfit"]="รองเท้า";
["footwear"]="รองเท้า";
["ยานพาหนะ"]="ยานพาหนะ",["รถ"]="ยานพาหนะ",["รถยนต์"]="ยานพาหนะ",["รถพยาบาล"]="ยานพาหนะ";
["รถดับเพลิง"]="ยานพาหนะ";
["รถตำรวจ"]="ยานพาหนะ",["รถไฟ"]="ยานพาหนะ",["เรือ"]="ยานพาหนะ";
["เครื่องบิน"]="ยานพาหนะ";
["vehicle"]="ยานพาหนะ",["car"]="ยานพาหนะ";
["truck"]="ยานพาหนะ",["ambulance"]="ยานพาหนะ";
["transport"]="ยานพาหนะ";
["เครื่องดนตรี"]="เครื่องดนตรี";
["ดนตรี"]="เครื่องดนตรี";
["กีตาร์"]="เครื่องดนตรี",["เปียโน"]="เครื่องดนตรี";
["ไวโอลิน"]="เครื่องดนตรี";
["กลอง"]="เครื่องดนตรี";
["แตร"]="เครื่องดนตรี",["เล่นดนตรี"]="เครื่องดนตรี",["music"]="เครื่องดนตรี",["instrument"]="เครื่องดนตรี";
["guitar"]="เครื่องดนตรี",["drum"]="เครื่องดนตรี";
["piano"]="เครื่องดนตรี",["อาคาร"]="อาคาร",["ตึก"]="อาคาร",["สถานที่"]="อาคาร";
["สิ่งปลูกสร้าง"]="อาคาร";
["เมือง"]="อาคาร",["โรงพยาบาล"]="อาคาร",["โรงเรียน"]="อาคาร",["building"]="อาคาร";
["place"]="อาคาร",["city"]="อาคาร",["house"]="อาคาร",["อาหาร"]="อาหาร",["กิน"]="อาหาร";
["รับประทาน"]="อาหาร";
["อาหารคาว"]="อาหาร";
["อาหารหวาน"]="อาหาร";
["food"]="อาหาร",["meal"]="อาหาร",["eat"]="อาหาร",["กีฬา"]="กีฬา",["เล่นกีฬา"]="กีฬา";
["ลูกบอล"]="กีฬา";
["บอล"]="กีฬา",["sport"]="กีฬา",["sports"]="กีฬา",["ball"]="กีฬา"}
local r=nil 
local function e()if r then return r end
local H=(typeof(debug)=="table"and debug["getupvalues"])or(typeof(getupvalues)=="function"and getupvalues)
local P=(typeof(debug)=="table"and debug["getconstants"])or(typeof(getconstants)=="function"and getconstants)
local e=iscclosure or(debug and debug["iscclosure"])
local function R(r)if type(r)~="function"or(e and e(r))then return false end
if P then 
local H,e=pcall(P,r)if H and type(e)=="table"then for H,w in pairs(e)do if w==65521 then return true end
end
end
end
if H then 
local P,e=pcall(H,r)if P and type(e)=="table"then for H,w in pairs(e)do if w==65521 then return true end
end
end
end
return false end
pcall(function()
local H=z:FindFirstChild("FarmCheckClient")or(A and(A:FindFirstChild("PlayerScripts")and A["PlayerScripts"]:FindFirstChild("FarmCheckClient")))if H then if H:IsA("ModuleScript")then 
local P=require(H)if type(P)=="table"then for H,w in pairs(P)do if R(w)then r=w return end
end
elseif R(P)then r=P return end
elseif typeof(getsenv)=="function"then 
local P=getsenv(H)if type(P)=="table"then for H,w in pairs(P)do if R(w)then r=w return end
end
end
end
end
end)if not r and(xT and H)then pcall(function()
local P=H(xT)for P,e in pairs(P or{})do if type(e)=="function"then if R(e)then r=e return end
local w=H(e)for H,w in pairs(w or{})do if R(w)then r=w return end
end
end
end
end)end
if not r and(AT and H)then pcall(function()
local P=(typeof(getconnections)=="function"and getconnections)or(typeof(debug)=="table"and(type(debug["getconnections"])=="function"and debug["getconnections"]))if not P then return end
for P,e in ipairs(P(AT["OnClientEvent"])or{})do 
local z=e["Function"]or(type(e)=="function"and e)if type(z)=="function"then if R(z)then r=z return end
local P=H(z)for P,e in pairs(P or{})do if type(e)=="function"then if R(e)then r=e return end
local w=H(e)for H,w in pairs(w or{})do if R(w)then r=w return end
end
end
end
end
end
end)end
if not r and(A and H)then pcall(function()
local H=A:FindFirstChild("PlayerScripts")if not H then return end
local function P(H)if r then return end
if H:IsA("LocalScript")or H:IsA("ModuleScript")then if typeof(getsenv)=="function"then 
local P=getsenv(H)if type(P)=="table"then for H,w in pairs(P)do if R(w)then r=w return end
end
end
end
end
for H,w in ipairs(H:GetChildren())do if r then return end
P(w)end
end
P(H)end)end
return r end
local function R(H,P)
local r=P or(.95+math["random"]()*.7)
local z=e()if z then 
local P,e=pcall(z,H,r)if P and(type(e)=="table"and e["c"]~=nil)then if e["i"]==nil or e["i"]==false then e["i"]=true end
return e end
end
local R=7 
local B=tostring(H)for H=1,#B,1 do R=((R*31+string["byte"](B,H)*H))%65521 end
return{["c"]=R;
["t"]=math["floor"](math["clamp"](r,0,999)*100)/100,["i"]=true}end
local function B(H)if type(H)~="string"then return H end
H=(H:gsub("️","")):gsub("︎","")return H end
local function o(r)if not r or r==""then return nil end
local e=B(r)
local z=" "..((e:lower()):gsub("[%p]"," ").." ")if not QT["_fcKw"]then QT["_fcKw"]={}for H,P in pairs(P)do table["insert"](QT["_fcKw"],{H,P})end
table["sort"](QT["_fcKw"],function(H,w)return#H[1]>#w[1]end)end
for H,P in ipairs(QT["_fcKw"])do 
local r=P[1]
local e=r:match("^%a+$")and z:find("%f[%a]"..(r.."%f[%A]"))or(not r:match("^%a+$")and z:find(r,1,true))if e then return P[2]end
end
for H,w in pairs(H)do 
local D=B(H)if e:find(D,1,true)then return w end
end
return nil end
local function n(P)if not P then return nil end
if P["emoji"]and H[P["emoji"]]then return H[P["emoji"]]end
if P["text"]then 
local H=o(tostring(P["text"]))if H then return H end
end
local r,e=pcall(utf8["codepoint"],P["emoji"]or "",1)if r and e then if(e>=127815 and e<=127827)or e==129373 or e==129381 or e==129389 or e==129744 or e==129746 then return "ผลไม้"end
if(e>=128000 and e<=128063)or(e>=129408 and e<=129454)or(e>=129712 and e<=129727)or e==128375 or e==129410 or e==129419 then return "สัตว์"end
if(e>=127789 and e<=127791)or(e>=127813 and e<=127871)or(e>=129360 and e<=129391)or(e>=129472 and e<=129483)or(e>=129745 and e<=129755)then return "อาหาร"end
end
return nil end
QT["_fcHandler"]=function(P,r)if not QT["Running"]or not QT["Settings"]["AutoCaptcha"]then return end
if P=="Show"then if type(r)~="table"or r["g"]==true then return end
QT["_fcLast"]=r if(QT["_fcBusy"]==r["id"]and os["clock"]()-((QT["_fcBusyAt"]or 0))<20)or QT["_fcSolved"]==r["id"]then return end
if type(r["options"])~="table"or#r["options"]==0 then return end
local P={}for H,r in ipairs(r["options"])do if type(r)=="table"and(r["h"]~=true and r["id"]~=nil)then table["insert"](P,r)end
end
if#P==0 then return end
local e=JT()or VT(false)
local z=e and((e:FindFirstChild("Chassis")or e["PrimaryPart"]))if z then Hz(z,.4)end
local i=.5 Z["spawn"](function()if not QT["Running"]or not QT["Settings"]["AutoCaptcha"]then return end
local e=A and A:FindFirstChild("PlayerGui")
local z=e and e:FindFirstChild("FarmCheck")
local N=z and z:FindFirstChild("Frame")
local T=os["clock"]()while((not z or not z["Enabled"]or not N or not N["Visible"]))and(os["clock"]()-T<2)do Z["wait"](.05)z=e and e:FindFirstChild("FarmCheck")N=z and z:FindFirstChild("Frame")end
if not((z and(z["Enabled"]and(N and N["Visible"]))))then return end
local d=tostring(r["prompt"]or "")
local C=nil 
local x=o(d)
local M={{["cat"]="สัตว์น้ำ",["keys"]={"สัตว์น้ำ";
"ในน้ำ","ทะเล","ปลา","sea","water","fish","ocean"},["set"]={"🐟","🐠","🐡","🦈";
"🐳";
"🐋","🐬";
"🐙","🦑","🦀","🦞";
"🦐";
"🐚";
"🦭";
"🪼"}};
{["cat"]="บินได้",["keys"]={"บิน";
"fly";
"flies","flying"};
["set"]={"🦅";
"🐦","🦆","🦉";
"🦇";
"🐝";
"🦋","🦜";
"🕊️","🕊";
"✈️";
"✈","🚁","🚀";
"🛸","🪁","🎈";
"🪽"}},{["cat"]="ของกิน";
["keys"]={"ของกิน";
"กินได้","กิน";
"eat","edible"};
["set"]=((function()
local P={}for H,r in pairs(H)do if r=="อาหาร"or r=="ผลไม้"then table["insert"](P,H)end
end
return P end))()}}
local p=d:lower()for H,r in ipairs(M)do 
local e=false for H,w in ipairs(r["keys"])do if p:find(w,1,true)then e=true break end
end
if e then for H,P in ipairs(P)do for H,e in ipairs(r["set"])do if B(P["emoji"])==B(e)then C=P["id"]x=r["cat"]break end
end
if C then break end
end
end
if C then break end
end
if x then for H,P in ipairs(P)do if n(P)==x then C=P["id"]break end
end
end
if not C then for H,P in ipairs(P)do if(P["emoji"]and d:find(P["emoji"],1,true))or(P["text"]and d:find(tostring(P["text"]),1,true))then C=P["id"]break end
end
end
if not C and z then for H,r in ipairs(z:GetDescendants())do if r:IsA("TextLabel")and(r["Text"]and(r["Text"]~=""and not r:FindFirstAncestorWhichIsA("GuiButton")))then 
local H=o(r["Text"])if H then for P,r in ipairs(P)do if n(r)==H then C=r["id"]x=H break end
end
end
end
if C then break end
end
end
QT["_fcBad"]=QT["_fcBad"]or{}if not QT["_fcLearn"]then QT["_fcLearn"]={["good"]={},["bad"]={}}pcall(function()if isfile and isfile("VEXORA/fc_learn.json")then 
local H=u:JSONDecode(readfile("VEXORA/fc_learn.json"))if type(H)=="table"then QT["_fcLearn"]["good"]=H["good"]or{}QT["_fcLearn"]["bad"]=H["bad"]or{}end
end
end)for H in pairs(QT["_fcLearn"]["bad"])do QT["_fcBad"][H]=true end
end
local function v()pcall(function()writefile("VEXORA/fc_learn.json",u:JSONEncode(QT["_fcLearn"]))end)end
local g={}for H,P in ipairs(P)do g[P["id"]]=B(P["emoji"]or "")end
local function F(H)return QT["_fcBad"][d..("|"..((g[H]or "")))]end
for H,P in ipairs(P)do if QT["_fcLearn"]["good"][d..("|"..g[P["id"]])]then C=P["id"]break end
end
pcall(function()
local H,P="VEXORA/farmcheck_seen.txt",{}for H,r in ipairs(r["options"])do P[#P+1]=tostring(r["emoji"])..((r["h"]and "(h)"or ""))end
writefile(H,(((isfile(H)and readfile(H)or "")):sub(-20000))..("%s %s | %s\n"):format(os["date"]("%m-%d %H:%M"),d,table["concat"](P," ")))end)
local Q,X,I={},{},{}if C and not F(C)then table["insert"](Q,C)end
for H,P in ipairs(P)do if P["id"]~=C or F(P["id"])then if F(P["id"])then table["insert"](I,P["id"])elseif x and n(P)==x then table["insert"](Q,P["id"])else table["insert"](X,P["id"])end
end
end
for H,P in ipairs(X)do table["insert"](Q,P)end
for H,P in ipairs(I)do table["insert"](Q,P)end
if(QT["_fcBusy"]==r["id"]and os["clock"]()-((QT["_fcBusyAt"]or 0))<20)or QT["_fcSolved"]==r["id"]then return end
QT["_fcBusy"],QT["_fcBusyAt"]=r["id"],os["clock"]()
local L=0 
local S,Y=1,0 while S<=#Q and Y<10 do 
local H=Q[S]
local P=(Y==0)and i or.3 Z["wait"](P)L=L+P if not QT["_fcLast"]or QT["_fcLast"]["id"]~=r["id"]or not((z["Enabled"]and N["Visible"]))then break end
Y=Y+1 
local e,B,o=pcall(uz,xT,H,R(H,L))if e and B==true then QT["_fcSolved"]=r["id"]
local P=d..("|"..((g[H]or "")))QT["_fcLearn"]["good"][P],QT["_fcLearn"]["bad"][P]=true,nil v()if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="✅ FarmCheck",["Content"]=string["format"]("ตอบคำถามสำเร็จ [%s] [%s] ครั้งที่ %d",tostring(H),tostring(x or "-"),Y);
["Duration"]=3})end
break end
local u=tostring(e and o or B)pcall(function()
local P="VEXORA/farmcheck_miss.txt"writefile(P,(((isfile(P)and readfile(P)or "")):sub(-20000))..("%s prompt=%s pick=%s emoji=%s cat=%s srv=%s msg=%s\n"):format(os["date"]("%H:%M:%S"),d,tostring(H),tostring(g[H]),tostring(x),tostring(B),u))end)
local n=tonumber(u:match("รอ%D-(%d+)"))if u:find("ไม่ใช่",1,true)or u:find("ผิด",1,true)then QT["_fcWrong"]=((QT["_fcWrong"]or 0))+1 QT["_fcBad"][d..("|"..((g[H]or "")))]=true QT["_fcLearn"]["bad"][d..("|"..((g[H]or "")))]=true v()S=S+1 end
if n then Z["wait"]((n+1)+math["random"]()*1.5)L=1.5+math["random"]()elseif u:find("อีกครั้ง",1,true)then Z["wait"](2+math["random"]()*1.5)end
end
if QT["_fcBusy"]==r["id"]then QT["_fcBusy"]=nil end
end)elseif P=="Hide"then QT["_fcLast"]=nil end
end
local i=AT["OnClientEvent"]:Connect(QT["_fcHandler"])table["insert"](QT["Connections"],i)end
local eC=os["clock"]()
local zC=nil 
local function RC(H)eC=os["clock"]()zC=H end
local BC=85 
local oC=1.2 
local uC=3 QT["LegConfirm"]={["Speed"]=BC,["Buffer"]=oC;
["Min"]=uC}QT["EarlyDepartRoll"]=nil QT["EarlyDepartGo"]=true QT["EarlyDepart"]=true QT["LaneTaper"]=0 QT["_atDrop"]=function(H)if QT["SkipRedrive"]==false or A:GetAttribute("DeliveryArrived")~=true or not H then return false end
local P=JT and JT()if not P then return false end
local r=(P:GetPivot())["Position"]return(Vector3["new"](r["X"]-H["X"],0,r["Z"]-H["Z"]))["Magnitude"]<32 end
QT["FastWaits"]=true QT["_waitState"]=function(H,P)
local r=os["clock"]()while os["clock"]()-r<P and(A:GetAttribute("DeliveryState")==H and QT["Running"])do Z["wait"]()end
end
local function nC(H)
local P=0 if zC and H then P=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](zC["X"],0,zC["Z"])))["Magnitude"]end
local r=QT["LegConfirm"]
local e=QT["FarmProfile"]and(QT["FarmJob"]and QT["FarmProfile"][QT["FarmJob"]()or ""])
local z=(e and e["Pace"])or r["Speed"]if not z or z<20 then z=85 end
local R=math["min"](45,math["max"](r["Min"],(P/z)+r["Buffer"]))while(os["clock"]()-eC)<R and(QT["Running"]and p[v["sk"]]==F)do QT["_farmBeat"]=os["clock"]()Z["wait"](QT["FastWaits"]and math["clamp"](R-((os["clock"]()-eC)),0,.2)or.2)end
end
QT["_confirmFail"]={["key"]=nil;
["n"]=0}QT["_confirmLeg"]=function(H)
local P,r,e=pcall(iz,NT,"Confirm",nil)if P and r then QT["_confirmFail"]["n"]=0 return P,r end
local z=tostring(H and H["acceptedAt"])..("|"..tostring(A:GetAttribute("DeliveryState")))if QT["_confirmFail"]["key"]~=z then QT["_confirmFail"]["key"],QT["_confirmFail"]["n"]=z,0 end
QT["_confirmFail"]["n"]+=1 if QT["_confirmFail"]["n"]>=4 then QT["_confirmFail"]["n"]=0 if QT["FarmTrap"]then QT["FarmTrap"]("cancel:confirm-fail4","st="..tostring(A:GetAttribute("DeliveryState")))end
local H,P=pcall(iz,NT,"Cancel",nil)warn(("[VX] confirm x4 failed (%s) -> Cancel %s"):format(tostring(e),tostring(H and P)))if not((H and P))then QT["_onSealDead"]()end
Z["wait"](1)end
return P,r end
QT["_trk"]={["t0"]=os["time"]();
["jobs"]=0;
["fees"]=0;
["durSum"]=0,["durN"]=0;
["lastDur"]=0;
["lastSend"]=0;
["pending"]=false,["jobStart"]=nil;
["earned0"]=nil}do 
local H=QT["_trk"]
local function P(H)return tonumber(A:GetAttribute(H))or 0 end
H["earned0"]=P("DeliveryEarned")pcall(function()table["insert"](QT["Connections"],(A:GetAttributeChangedSignal("DeliveryState")):Connect(function()
local P=A:GetAttribute("DeliveryState")if((P=="ToShop"or P=="ToHome"))and not H["jobStart"]then H["jobStart"]=os["clock"]()end
end))end)H["send"]=function()H["pending"]=false H["lastSend"]=os["clock"]()end
H["done"]=function(r)r=tonumber(r)or 0 H["jobs"]+=1 H["fees"]+=r H["lastFee"]=r if((H["earned0"]or 0))<=0 then H["earned0"]=math["max"](0,P("DeliveryEarned")-r)end
if H["jobStart"]then 
local P=os["clock"]()-H["jobStart"]H["jobStart"]=nil if P>0 and P<3600 then H["lastDur"],H["durSum"],H["durN"]=P,H["durSum"]+P,H["durN"]+1 end
end
local e=25-((os["clock"]()-H["lastSend"]))if e<=0 then Z["spawn"](pcall,H["send"])elseif not H["pending"]then H["pending"]=true Z["delay"](e,function()pcall(H["send"])end)end
end
end
local function iC(H)pcall(QT["_trk"]["done"],H)end
local NC=nil pcall(function()
local H=z:FindFirstChild("GameUI")or z:WaitForChild("GameUI",3)
local P=H and((H:FindFirstChild("Phone")or H:WaitForChild("Phone",3)))if P then NC=require(P)end
end)
local TC=nil 
local dC=nil 
local function CC()return((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))==true end
local function AC()if not QT["Settings"]["LockMoneyEnabled"]then return false end
local H=tonumber(QT["Settings"]["LockMoneyTarget"])or 0 if H<=0 then return false end
local P=tonumber(A:GetAttribute("Cash"))or 0 if P>=H then if CC()then 
local r=A:GetAttribute("DeliveryState")if((r=="ToShop"or r=="ToHome"))and QT["FarmTrap"]then QT["FarmTrap"]("off-mid-job","by=moneylock st="..tostring(r))end
local e=QT["Fluent"]and QT["Fluent"]["Options"]if e then if e["MasterFarmToggle"]then e["MasterFarmToggle"]:SetValue(false)end
if e["AutoGrabToggle"]and QT["Settings"]["AutoGrabFarm"]then e["AutoGrabToggle"]:SetValue(false)end
if e["AutoFoodToggle"]and QT["Settings"]["AutoFoodDelivery"]then e["AutoFoodToggle"]:SetValue(false)end
if e["AutoRideToggle"]and QT["Settings"]["AutoGrabRide"]then e["AutoRideToggle"]:SetValue(false)end
end
QT["Settings"]["AutoGrabFarm"]=false QT["Settings"]["AutoFoodDelivery"]=false QT["Settings"]["AutoGrabRide"]=false if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="🎯 ล็อกเงินสำเร็จ!";
["Content"]=("เงินปัจจุบัน ฿%s ถึงยอดเป้าหมาย ฿%s แล้ว — ปิดฟาร์มอัตโนมัติ"):format(tostring(P),tostring(H)),["Duration"]=4})end
end
return true end
return false end
local function xC()pcall(function()if NC and type(NC["close"])=="function"then if A:GetAttribute("PhoneOpen")==true then NC["close"]()end
end
local H=A and A:FindFirstChild("PlayerGui")
local P=H and H:FindFirstChild("Phone")
local r=P and P:FindFirstChild("Dock")if r and r:IsA("GuiObject")then if r["Visible"]then r["Visible"]=false end
if TC~=r then if dC then pcall(function()dC:Disconnect()end)dC=nil end
TC=r dC=(r:GetPropertyChangedSignal("Visible")):Connect(function()if QT["Running"]and(p[v["sk"]]==F and(CC()and r["Visible"]))then r["Visible"]=false Z["defer"](function()pcall(function()if NC and type(NC["close"])=="function"then NC["close"]()end
end)end)end
end)table["insert"](QT["Connections"],dC)end
end
end)end
local MC=false 
local ZC=0 
local pC=0 
local function vC(H)if MC and(os["clock"]()-ZC)>8 then MC=false end
if MC then return end
if os["clock"]()-pC<.6 then return end
if A:GetAttribute("DeliveryState")~="Offer"then return end
if not((NT and c))then return end
MC=true ZC=os["clock"]()pC=os["clock"]()xC()HC()
local P=iz 
local r,e,z=pcall(P,NT,"Accept",nil)if r and e then QT["_offerFails"]=0 else QT["_offerFails"]=((QT["_offerFails"]or 0))+1 QT["_lastErr"]=os["date"]("%X ")..("accept: "..tostring(r and z or e))if QT["_offerFails"]>=3 then QT["_offerFails"]=0 
local H,P,r=pcall(iz,NT,"Skip",nil)QT["_lastErr"]=QT["_lastErr"]..(" -> skip: "..(tostring(H and P)..(" "..tostring(H and r or P))))Z["wait"](1)if A:GetAttribute("DeliveryState")=="Offer"then 
local H=A:GetAttribute("DeliveryMode")or "grab"
local P,r,e=pcall(iz,NT,"Stop",nil)Z["wait"](1)
local z,R,B=pcall(iz,NT,"Start",H)QT["_lastErr"]=QT["_lastErr"]..(" -> stop: %s %s start(%s): %s %s"):format(tostring(P and r),tostring(P and e or r),tostring(H),tostring(z and R),tostring(z and B or R))end
Z["wait"](.5)MC=false return end
end
if r and e then if QT["Fluent"]then 
local H=A:GetAttribute("DeliveryJob")
local P=H and(h and h["decode"](H))QT["Fluent"]:Notify({["Title"]="⚡ รับงานสำเร็จ!",["Content"]=("ลูกค้ารายการ: %s | ค่าจ้าง: ฿%s"):format(P and P["customer"]or "ลูกค้า",P and tostring(P["fee"])or "-"),["Duration"]=2.5})end
else Z["wait"](.25)if A:GetAttribute("DeliveryState")=="Offer"and(QT["Running"]and p[v["sk"]]==F)then HC()pcall(iz,NT,"Accept",nil)end
end
Z["wait"](.2)MC=false end
local gC QT["_bldgRoots"]=function()
local H=e:FindFirstChild("Map")
local P={}if H then 
local function r(w,D)
local E=H:FindFirstChild(w)if not E then return end
for H,w in ipairs(D)do 
local D=E:FindFirstChild(w)if D then P[#P+1]=D end
end
end
r("NewTown",{"Houses","Walls";
"Roofs"})r("WarCity",{"Houses";
"Walls";
"Roofs","Glass Panels","Ceilings"})r("Village",{"Houses"})r("Rangsit",{"Landmarks";
"Sois"})for w,D in ipairs({"Shophouses";
"Townhomes";
"HouseVillage";
"NewBuildings","RestStop";
"Countryside","Landmarks","KhunDanDam";
"HelmetHouse"})do 
local E=H:FindFirstChild(D)if E then P[#P+1]=E end
end
end
return P end
QT["_inBuilding"]=function(H)
local P=QT["_bldgRoots"]()if#P==0 then return false end
local z=OverlapParams["new"]()z["FilterType"]=Enum["RaycastFilterType"]["Include"]z["FilterDescendantsInstances"]=P 
local function R(H)
local P=H:GetFullName()return H["Size"]["Y"]>2.5 and(H["Transparency"]<1 and(not P:find("Road",1,true)and not P:find("Driveway",1,true)))end
for H,w in ipairs(e:GetPartBoundsInBox(CFrame["new"](H["X"],H["Y"]+2.5,H["Z"]),Vector3["new"](3.5,3,3.5),z))do if R(w)then return true end
end
local B=RaycastParams["new"]()B["FilterType"]=Enum["RaycastFilterType"]["Include"]B["FilterDescendantsInstances"]=P 
local o=e:Raycast(Vector3["new"](H["X"],H["Y"]+1.5,H["Z"]),Vector3["new"](0,40,0),B)if o~=nil and not(o["Instance"]:GetFullName()):find("Road",1,true)then return true end
local u=e:FindFirstChild("Map")
local n={e:FindFirstChild("SpawnedVehicles");
u and u:FindFirstChild("Road")}for H,P in ipairs(r:GetPlayers())do if P["Character"]then n[#n+1]=P["Character"]end
end
local i=OverlapParams["new"]()i["FilterType"]=Enum["RaycastFilterType"]["Exclude"]i["FilterDescendantsInstances"]=n i["RespectCanCollide"]=false for H,P in ipairs(e:GetPartBoundsInBox(CFrame["new"](H["X"],H["Y"]+2.2,H["Z"]),Vector3["new"](4,2.4,4),i))do if((P["CanCollide"]or P["Size"]["Y"]>2.5))and(P["Size"]["X"]<12 and(P["Size"]["Z"]<12 and P["Transparency"]<1))then 
local H=P:FindFirstAncestorOfClass("Model")if not((H and H:FindFirstChildOfClass("Humanoid")))then return true end
end
end
return false end
do 
local H=RaycastParams["new"]()H["FilterType"]=Enum["RaycastFilterType"]["Exclude"]H["IgnoreWater"]=true 
local P,z={},-1000000000 
local function R()if os["clock"]()-z<5 then return end
z=os["clock"]()
local R=e:FindFirstChild("Map")
local B={e:FindFirstChild("SpawnedVehicles");
R and R:FindFirstChild("Road")}for H,P in ipairs(r:GetPlayers())do if P["Character"]then B[#B+1]=P["Character"]end
end
H["FilterDescendantsInstances"]=B P={}for H,w in ipairs({"Streetscape";
"ExtraLights","SignsStops"})do 
local D=R and R:FindFirstChild(w)if D then P[#P+1]=D end
end
local o=R and(R:FindFirstChild("Viaduct")and R["Viaduct"]:FindFirstChild("Piers"))if o then P[#P+1]=o end
end
local function B(H)if not H or H["Normal"]["Y"]>=.55 then return false end
local r=H["Instance"]if r["CanCollide"]then 
local H=r:FindFirstAncestorOfClass("Model")return not((H and H:FindFirstChildOfClass("Humanoid")))end
for H,w in ipairs(P)do if r:IsDescendantOf(w)then return true end
end
return false end
local function o(P,r)
local z=r-P if z["Magnitude"]<.2 then return false end
return B(e:Spherecast(P,1.2,z,H))or B(e:Spherecast(r,1.2,-z,H))end
function QT._dodgeLat(H,P,r,e,z,B,u)R()
local n=15+e*.3 
local function i(e)
local R for B=0,n,5 do 
local n,i,N=H(P+B,r)
local T=H((P+B)+2,N)
local d=Vector3["new"](T["X"]-n["X"],0,T["Z"]-n["Z"])
local C=d["Magnitude"]>.01 and(Vector3["new"](d["Z"],0,-d["X"]))["Unit"]or Vector3["zero"]
local A=Vector3["new"](n["X"],u+2.2,n["Z"])+C*((B<4 and z or e))if R and o(R,A)then return false end
R=A end
return true end
if i(B)then return nil end
for H,P in ipairs({1.5;
-1.5;
3,-3;
4.5;
-4.5})do if i(B+P)then return math["clamp"](B+P,-7,7)end
end
QT["_dodgeFail"]=os["clock"]()return nil end
end
do 
local H={[Enum["Material"]["Pavement"]]=true,[Enum["Material"]["Grass"]]=true;
[Enum["Material"]["LeafyGrass"]]=true;
[Enum["Material"]["Water"]]=true,[Enum["Material"]["Sand"]]=true;
[Enum["Material"]["Ground"]]=true,[Enum["Material"]["Mud"]]=true}
local P,r=RaycastParams["new"](),RaycastParams["new"]()P["FilterType"],r["FilterType"]=Enum["RaycastFilterType"]["Exclude"],Enum["RaycastFilterType"]["Exclude"]pcall(function()P["RespectCanCollide"]=true r["RespectCanCollide"]=true end)
local z,R,B 
local function o()
local H=e:FindFirstChild("Map")
local o=H and H:FindFirstChild("Road")z,R,B=H and H:FindFirstChild("Sidewalks"),o and o:FindFirstChild("Median"),o and o:FindFirstChild("Ground")
local u=e:FindFirstChild("SpawnedVehicles")P["FilterDescendantsInstances"]={A["Character"];
u,H and H:FindFirstChild("Streetscape");
H and H:FindFirstChild("ExtraLights")}r["FilterDescendantsInstances"]={A["Character"],u}end
local function u(r,o)
local u=e:Raycast(Vector3["new"](r["X"],o+6,r["Z"]),Vector3["new"](0,-14,0),P)if not u or H[u["Material"]]then return nil end
local n=u["Instance"]if(z and n:IsDescendantOf(z))or(R and n:IsDescendantOf(R))or(B and n:IsDescendantOf(B))or n["Name"]:find("Walk",1,true)then return nil end
if n:IsA("BasePart")and(n["Size"]["X"]>500 and n["Size"]["Z"]>500)then return nil end
local i=n:FindFirstAncestorOfClass("Model")if i and i:FindFirstChildOfClass("Humanoid")then return nil end
return u["Position"]["Y"]end
QT["_parkPtOk"]=function(H,P,z)o()
local R=u(H,z or H["Y"])if not R or(z and math["abs"](R-z)>.3)then return false end
for P,r in ipairs({Vector3["new"](2,0,0);
Vector3["new"](-2,0,0);
Vector3["new"](0,0,2),Vector3["new"](0,0,-2)})do 
local e=u(H+r,R)if not e or math["abs"](e-R)>.3 then return false end
end
local B=Vector3["new"](H["X"],R+2.5,H["Z"])
local n=Vector3["new"](P["X"],R+2.5,P["Z"])-B 
local i=n["Magnitude"]>3 and e:Raycast(B,n,r)if i and((i["Position"]-B))["Magnitude"]<n["Magnitude"]-3 then 
local H=i["Instance"]:FindFirstAncestorOfClass("Model")if not((H and H:FindFirstChildOfClass("Humanoid")))then return false end
end
local N,T=pcall(QT["_inBuilding"],Vector3["new"](H["X"],R,H["Z"]))return not((N and T)),R end
QT["_parkSpot"]=function(H)o()
local P,r={},math["huge"]for e=6,28,2 do 
local z=math["max"](12,math["floor"](e*1.2))for R=0,z-1,1 do 
local B=((R/z)*math["pi"])*2 
local o=Vector3["new"](H["X"]+math["cos"](B)*e,H["Y"],H["Z"]+math["sin"](B)*e)
local n=u(o,H["Y"])if n and math["abs"](n-H["Y"])<6 then P[#P+1]=Vector3["new"](o["X"],n,o["Z"])if n<r then r=n end
end
end
end
local e=0 for P,z in ipairs(P)do if z["Y"]-r<=.3 then e=e+1 if e>60 then break end
local P,R=QT["_parkPtOk"](z,H,r)if P then return Vector3["new"](z["X"],R,z["Z"]),r end
end
end
return nil,r end
end
local function FC(H,P)if H then 
local P=(typeof(H)=="Vector2")and Vector3["new"](H["X"],2,H["Y"])or H QT["_streamAround"](P,1.5)
local r,e=pcall(QT["_parkSpot"],P)if r and e then QT["_parkSrc"]="ring"return e end
QT["_parkSrc"]="old"end
local r=gC(H,P)if not r or not H then return r end
local z=Vector3["new"](H["X"],r["Y"],(typeof(H)=="Vector2")and H["Y"]or H["Z"])
local R=function(H)
local P,r=pcall(QT["_inBuilding"],H)return P and r end
if R(r)then 
local P=t and(t["nearest"]and t["nearest"](H))P=P and Vector3["new"](P["X"],r["Y"],P["Y"])if P and((P-r))["Magnitude"]>.5 then 
local H,e=((P-r))["Unit"],((P-r))["Magnitude"]
local z=P for w=2,e,2 do 
local D=r+H*w if not R(D)then z=D break end
end
r=Vector3["new"](z["X"],r["Y"],z["Z"])end
end
local B=Vector3["new"](r["X"]-z["X"],0,r["Z"]-z["Z"])if B["Magnitude"]>18 then 
local H=RaycastParams["new"]()H["FilterType"]=Enum["RaycastFilterType"]["Exclude"]H["FilterDescendantsInstances"]={A["Character"],e:FindFirstChild("SpawnedVehicles")}
local P for o=16,28,1 do 
local u=z+B["Unit"]*o 
local n=e:Raycast(Vector3["new"](u["X"],r["Y"]+12,u["Z"]),Vector3["new"](0,-28,0),H)if n and math["abs"](n["Position"]["Y"]-r["Y"])<.3 then 
local i=z+B["Unit"]*((o-1.8))
local N=e:Raycast(Vector3["new"](i["X"],r["Y"]+12,i["Z"]),Vector3["new"](0,-28,0),H)if N and(math["abs"](N["Position"]["Y"]-r["Y"])<.3 and not R(u))then P=Vector3["new"](u["X"],n["Position"]["Y"],u["Z"])break end
end
end
if P then return P end
local o=z+B["Unit"]*16 if R(o)then return r end
local u=e:Raycast(Vector3["new"](o["X"],r["Y"]+12,o["Z"]),Vector3["new"](0,-28,0),H)return Vector3["new"](o["X"],((u and math["abs"](u["Position"]["Y"]-r["Y"])<3))and u["Position"]["Y"]or r["Y"],o["Z"])end
return r end
gC=function(H,P)if not H then return nil end
local r=H["X"]
local z=(typeof(H)=="Vector3"and H["Z"])or(typeof(H)=="Vector2"and H["Y"])or 0 
local R=(typeof(H)=="Vector3"and H["Y"])or 0 
local B=RaycastParams["new"]()B["FilterType"]=Enum["RaycastFilterType"]["Exclude"]
local o={A["Character"]}
local u=e:FindFirstChild("SpawnedVehicles")if u then table["insert"](o,u)end
B["FilterDescendantsInstances"]=o B["IgnoreWater"]=true 
local n=nil 
local i=nil if W and W["SHOPS"]then 
local H=P and((P["name"]or P["customer"]or P["spot"]))if H then for P,r in ipairs(W["SHOPS"])do if r[1]==H or string["find"](H,r[1],1,true)or string["find"](r[1],H,1,true)then n=r[6]i=r[7]break end
end
end
if not n or not i then for H,P in ipairs(W["SHOPS"])do 
local e=math["sqrt"](((P[2]-r))^2+((P[4]-z))^2)if e<=25 then n=P[6]i=P[7]break end
end
end
end
if n and i then 
local H=math["sqrt"](((n-r))^2+((i-z))^2)if H<=26 then 
local H=R 
local P=e:Raycast(Vector3["new"](n,R+12,i),Vector3["new"](0,-28,0),B)if P and(P["Instance"]["CanCollide"]and P["Position"]["Y"]>-40)then 
local r=P["Instance"]["Name"]:lower()if not r:find("walk")and(not r:find("fence")and not r:find("lawn"))then H=P["Position"]["Y"]return Vector3["new"](n,H,i)end
end
end
end
if t and t["nearest"]then 
local P,o=t["nearest"](H)if P then 
local H=P["X"]
local o=P["Y"]
local u=math["sqrt"](((H-r))^2+((o-z))^2)if u<=24 then 
local P=R if u>8 then 
local P=math["min"](4,u-8)
local n=H+(((r-H))/u)*P 
local i=o+(((z-o))/u)*P 
local N=e:Raycast(Vector3["new"](n,R+12,i),Vector3["new"](0,-28,0),B)
local T=e:FindFirstChild("Map")and e["Map"]:FindFirstChild("Road")
local d=T and T:FindFirstChild("Median")if N and(T and(N["Instance"]:IsDescendantOf(T)and(not((d and N["Instance"]:IsDescendantOf(d)))and math["abs"](N["Position"]["Y"]-R)<1.5)))then return Vector3["new"](n,N["Position"]["Y"],i)end
end
local n=e:Raycast(Vector3["new"](H,R+12,o),Vector3["new"](0,-28,0),B)if n and(n["Instance"]["CanCollide"]and n["Position"]["Y"]>-40)then P=n["Position"]["Y"]end
return Vector3["new"](H,P,o)else 
local P=r-H 
local n=z-o 
local i=math["sqrt"](P*P+n*n)
local N=math["max"](0,i-10)if N>u-9 then N=u-9 end
local T=H+((P/i))*N 
local d=o+((n/i))*N 
local C=R 
local A=e:Raycast(Vector3["new"](T,R+12,d),Vector3["new"](0,-28,0),B)if A and(A["Instance"]["CanCollide"]and A["Position"]["Y"]>-40)then 
local H=A["Instance"]["Name"]:lower()if not H:find("walk")and(not H:find("fence")and not H:find("lawn"))then C=A["Position"]["Y"]return Vector3["new"](T,C,d)end
end
local x=e:Raycast(Vector3["new"](H,R+12,o),Vector3["new"](0,-28,0),B)if x and(x["Instance"]["CanCollide"]and x["Position"]["Y"]>-40)then C=x["Position"]["Y"]end
return Vector3["new"](H,C,o)end
end
end
local N=r 
local T=z 
local d=R 
local C=e:Raycast(Vector3["new"](N,R+12,T),Vector3["new"](0,-28,0),B)if C then d=C["Position"]["Y"]end
return Vector3["new"](N,d,T)end
local QC=false 
local XC=0 
local function IC(H)xC()if AC()then return end
if QC then if os["clock"]()-wC>15 then QC=false if gz and(os["clock"]()-Fz)>15 then gz=false end
else return end
end
QC=true wC=os["clock"]()
local P,r=pcall(function()
local P=A:GetAttribute("Job")if P~="Delivery"then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="👔 เปลี่ยนชุดไรเดอร์";
["Content"]="กำลังเดินทางไปใส่ชุดไรเดอร์ที่ตู้...";
["Duration"]=2.5})end
if dT and c then 
local H=iz pcall(H,dT,"Plan","Delivery")end
local H=Vector3["new"](87.8,4.38,-118)
local P=Vector3["new"](96,4.38,-118)
local r=A["Character"]
local z=r and r:FindFirstChild("HumanoidRootPart")
local R=z and((Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])-Vector3["new"](P["X"],0,P["Z"])))["Magnitude"]or 999 if R>12 then PC(P)end
Gz()Z["wait"](.2)
local B=e:FindFirstChild("Map")and(e["Map"]:FindFirstChild("JobLockers")and e["Map"]["JobLockers"]:FindFirstChild("Locker_Delivery"))
local o=B and((B:FindFirstChild("Cabinet")or B:WaitForChild("Cabinet",3)))
local u=o and((o:FindFirstChild("LockerPrompt")or o:WaitForChild("LockerPrompt",3)))if o and u then 
local H=o["Position"]
local P=H+(o["CFrame"]["LookVector"]*2.8)sz(P,16)r=A["Character"]z=r and r:FindFirstChild("HumanoidRootPart")if z then z["CFrame"]=CFrame["lookAt"](P,H)z["AssemblyLinearVelocity"]=Vector3["zero"]end
Z["wait"](.25)if A:GetAttribute("Job")~="Delivery"then az(u)
local H=os["clock"]()while(os["clock"]()-H)<3 do if A:GetAttribute("Job")=="Delivery"then break end
Z["wait"](.15)end
end
if A:GetAttribute("Job")=="Delivery"then if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="👔 ใส่ชุดสำเร็จ";
["Content"]="สวมชุดไรเดอร์เรียบร้อย กำลังขึ้นรถเริ่มงาน...",["Duration"]=2.5})end
Z["wait"](.3)HC()end
else Z["wait"](.5)end
return end
local r=A:GetAttribute("DeliveryState")or "Off"QT["_stateGuard"](r)
local z=A:GetAttribute("DeliveryMode")
local B=A:GetAttribute("DeliveryJob")
local o=B and(h and h["decode"](B))if r=="Offer"then vC("StepAutoDelivery")Z["wait"](.3)return end
HC()if r=="Off"or(r=="Searching"and z~=H)then 
local P=iz pcall(P,NT,"Start",H)Z["wait"](.8)return elseif r=="Searching"then Z["wait"](.4)return end
local u,n=HC()if not u or not n then Z["wait"](.5)return end
local function i(H,P)if not P or not h then return nil,nil end
local r=nil 
local z,R=h["target"](H,P)if z and typeof(z)=="Vector3"then r=z elseif R then r=Vector3["new"](R["x"],R["y"]or 0,R["z"])end
if not r then return nil,nil end
local B=r 
local o=e:FindFirstChild("DeliveryMarker")
local u=o and o:FindFirstChild("Ring")if u and u:IsA("BasePart")then 
local H=u["Position"]
local P=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](r["X"],0,r["Z"])))["Magnitude"]if P<80 then B=H end
end
local n=FC(B,R)return n,B end
if r=="ToShop"and o then 
local P,e=i("ToShop",o)if P then 
local z=u and((u:FindFirstChild("Chassis")or u["PrimaryPart"]))QT["_earlyLeg"]=nil RC(z and z["Position"]or nil)if not PC(P,{["Speed"]=fT("ToShop");
["FaceTarget"]=e})then if QT["_driveAbort"]~="user"then Z["wait"](.3)end
return end
local B=nil do 
local H=u and((u:FindFirstChild("Chassis")or u["PrimaryPart"]))if H then B=u:GetPivot()H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
local n=nil if u and(u["Parent"]and B)then n=R["RenderStepped"]:Connect(function()if u and(u["Parent"]and B)then u:PivotTo(B)
local H=u:FindFirstChild("Chassis")or u["PrimaryPart"]if H then H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
end)end
local N=os["clock"]()while(os["clock"]()-N)<4.5 and(QT["Running"]and(A:GetAttribute("DeliveryState")==r and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
Z["wait"](.08)end
if n then pcall(function()n:Disconnect()end)n=nil end
if A:GetAttribute("DeliveryArrived")~=true then 
local H=os["clock"]()while(os["clock"]()-H)<4 and(QT["Running"]and(A:GetAttribute("DeliveryState")==r and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
local H=JT()
local P=H and((H:FindFirstChild("Chassis")or H["PrimaryPart"]))if P then P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]end
Z["wait"](.12)end
end
if A:GetAttribute("DeliveryArrived")~=true and A:GetAttribute("DeliveryState")==r then QT["_arriveRescue"]("ToShop",o)end
if A:GetAttribute("DeliveryArrived")==true then nC(P)Z["wait"](.1)
local r=iz 
local e,z=QT["_confirmLeg"](o)if e and z then 
local r=u and((u:FindFirstChild("Chassis")or u["PrimaryPart"]))RC(r and r["Position"]or P)if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]=H=="ride"and "🧍 รับผู้โดยสารสำเร็จ!"or "🍲 รับสินค้าสำเร็จ!";
["Content"]=("เรียบร้อยแล้ว กำลังเดินทางไปส่งให้คุณ %s"):format(o["customer"]or "ลูกค้า");
["Duration"]=2})end
local e=os["clock"]()if QT["EarlyDepart"]then 
local H,P=i("ToHome",o)
local r=os["clock"]()while not QT["EarlyDepartGo"]and(A:GetAttribute("DeliveryState")=="ToShop"and(os["clock"]()-r<4 and QT["Running"]))do R["Heartbeat"]:Wait()end
if H and((QT["EarlyDepartGo"]or A:GetAttribute("DeliveryState")=="ToHome"))then eC=math["max"](eC,os["clock"]())QT["_earlyLeg"]=true if QT["EarlyDepartGo"]and A:GetAttribute("DeliveryState")=="ToShop"then QT["_edCap"]=QT["EarlyDepartRoll"]Z["spawn"](function()
local H=os["clock"]()while A:GetAttribute("DeliveryState")=="ToShop"and os["clock"]()-H<5 do R["Heartbeat"]:Wait()end
QT["_edCap"]=nil end)end
PC(H,{["Speed"]=fT("ToHome");
["FaceTarget"]=P;
["EarlyLeg"]=true})end
end
while(os["clock"]()-e)<3.5 and(QT["Running"]and p[v["sk"]]==F)do 
local H=A:GetAttribute("DeliveryState")if H~="ToShop"then break end
Z["wait"](.1)end
end
Z["wait"](.2)end
end
elseif r=="ToHome"and o then 
local H,P=i("ToHome",o)if H then 
local e=u and((u:FindFirstChild("Chassis")or u["PrimaryPart"]))if QT["_earlyLeg"]then QT["_earlyLeg"]=nil else RC(e and e["Position"]or nil)end
if not((QT["_atDrop"](H)or PC(H,{["Speed"]=fT("ToHome");
["FaceTarget"]=P})))then if QT["_driveAbort"]~="user"then Z["wait"](.3)end
return end
local z=nil do 
local H=u and((u:FindFirstChild("Chassis")or u["PrimaryPart"]))if H then z=u:GetPivot()H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
local B=nil if u and(u["Parent"]and z)then B=R["RenderStepped"]:Connect(function()if u and(u["Parent"]and z)then u:PivotTo(z)
local H=u:FindFirstChild("Chassis")or u["PrimaryPart"]if H then H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
end)end
local n=os["clock"]()while(os["clock"]()-n)<4.5 and(QT["Running"]and(A:GetAttribute("DeliveryState")==r and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
Z["wait"](.08)end
if B then pcall(function()B:Disconnect()end)B=nil end
if A:GetAttribute("DeliveryArrived")~=true then 
local H=os["clock"]()while(os["clock"]()-H)<4 and(QT["Running"]and(A:GetAttribute("DeliveryState")==r and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
local H=JT()
local P=H and((H:FindFirstChild("Chassis")or H["PrimaryPart"]))if P then P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]end
Z["wait"](.12)end
end
if A:GetAttribute("DeliveryArrived")~=true and A:GetAttribute("DeliveryState")==r then QT["_arriveRescue"]("ToHome",o)end
if A:GetAttribute("DeliveryArrived")==true then nC(H)Z["wait"](.1)
local P=iz 
local r,e=QT["_confirmLeg"](o)if r and e then iC(o["fee"])Z["defer"](function()pcall(AC)end)if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="💰 ส่งงานสำเร็จ!";
["Content"]=("ได้รับเงินค่าส่งเรียบร้อยแล้ว: ฿%s"):format(tostring(o["fee"]or ""));
["Duration"]=2.5})end
end
Z["wait"](.2)end
end
end
end)QC=false end
QT["_arriveRescue"]=function(H,P)if A:GetAttribute("DeliveryArrived")==true then return true end
local r,z=h and h["target"](H,P)if typeof(r)~="Vector3"and z then r=Vector3["new"](z["x"],z["y"]or 0,z["z"])end
if typeof(r)~="Vector3"then return false end
local B=RaycastParams["new"]()B["FilterType"]=Enum["RaycastFilterType"]["Exclude"]B["FilterDescendantsInstances"]={A["Character"];
e:FindFirstChild("SpawnedVehicles")}pcall(function()B["RespectCanCollide"]=true end)
local function o(H)
local P=e:Raycast(Vector3["new"](H["X"],H["Y"]+8,H["Z"]),Vector3["new"](0,-36,0),B)return P and P["Position"]["Y"]end
for P=1,2,1 do if not((QT["Running"]and p[v["sk"]]==F))or A:GetAttribute("DeliveryState")~=H then return false end
local e=JT()
local z=e and((e:FindFirstChild("Chassis")or e["PrimaryPart"]))if not z then return false end
local B=(e:GetPivot())["Position"]
local function u(H)
local P,r=pcall(QT["_inBuilding"],H)return P and r end
local function n(H,P)
local r=Vector3["new"](P["X"]-H["X"],0,P["Z"]-H["Z"])for P=2,r["Magnitude"],2 do if u(H+r["Unit"]*P)then return false end
end
return true end
local i={}for H=10,28,6 do for P=0,15,1 do 
local e=Vector3["new"](r["X"]+math["cos"]((P*math["pi"])/8)*H,r["Y"],r["Z"]+math["sin"]((P*math["pi"])/8)*H)
local z=o(e)if z and(math["abs"](z-r["Y"])<12 and not u(e))then i[#i+1]={["p"]=Vector3["new"](e["X"],z,e["Z"]);
["d"]=(Vector3["new"](e["X"]-B["X"],0,e["Z"]-B["Z"]))["Magnitude"]}end
end
end
table["sort"](i,function(H,P)return H["d"]<P["d"]end)
local N=B QT["_rescueInfo"]=("c%d"):format(#i)for H=1,math["min"](#i,12),1 do if n(B,i[H]["p"])then N=i[H]["p"]QT["_rescueInfo"]=QT["_rescueInfo"]..("g%d"):format(math["floor"](i[H]["d"]))break end
end
if N==B and i[1]then QT["_rescueInfo"]=QT["_rescueInfo"]..("r%d"):format(math["floor"](i[1]["d"]))pcall(PC,i[1]["p"],{["Speed"]=60;
["FaceTarget"]=r})e=JT()or e z=e and((e:FindFirstChild("Chassis")or e["PrimaryPart"]))or z B=(e:GetPivot())["Position"]N=i[1]["p"]end
if((N-B))["Magnitude"]>1 then 
local H=o(B)
local P=H and(B["Y"]-H)or 2.5 
local r=Vector3["new"](N["X"]-B["X"],0,N["Z"]-B["Z"])
local u,n,i=r["Magnitude"],25,0 r=r["Unit"]QT["ParkHold"]["veh"]=nil while i<u/n do i+=math["min"](R["Heartbeat"]:Wait(),.05)
local H=B+r*math["min"](u,n*i)
local N=o(H)
local T=N and(N+P)or B["Y"]pcall(function()e:PivotTo(CFrame["lookAt"](Vector3["new"](H["X"],T,H["Z"]),Vector3["new"](H["X"]+r["X"],T,H["Z"]+r["Z"])))z["AssemblyLinearVelocity"]=r*n end)QT["_farmBeat"]=os["clock"]()end
pcall(function()z["AssemblyLinearVelocity"]=Vector3["zero"]z["AssemblyAngularVelocity"]=Vector3["zero"]end)pcall(function()QT["ParkHold"]["cf"],QT["ParkHold"]["veh"]=QT["LevelParkCF"](e),e end)end
local T=os["clock"]()while os["clock"]()-T<2.5 do if A:GetAttribute("DeliveryArrived")==true then return true end
Z["wait"](.1)end
end
do 
local P=JT()or A["Character"]
local e=P and(P:GetPivot())["Position"]
local z=e and((Vector3["new"](e["X"]-r["X"],0,e["Z"]-r["Z"]))["Magnitude"]<30 and math["abs"](e["Y"]-r["Y"])<13)if e and(not z and A:GetAttribute("DeliveryState")==H)then pcall(PC,r,{["Speed"]=60;
["FaceTarget"]=r})P=JT()or A["Character"]e=P and(P:GetPivot())["Position"]end
if e then 
local r=P:FindFirstChild("Chassis")or P["PrimaryPart"]
local e=os["clock"]()while os["clock"]()-e<((z and 30 or 20))do if A:GetAttribute("DeliveryArrived")==true then return true end
if not((QT["Running"]and p[v["sk"]]==F))or A:GetAttribute("DeliveryState")~=H then return false end
pcall(function()if r then r["AssemblyLinearVelocity"]=Vector3["zero"]end
end)QT["_farmBeat"]=os["clock"]()Z["wait"](.2)end
end
end
local u=((JT()or A["Character"]))and(((JT()or A["Character"])):GetPivot())["Position"]if QT["FarmTrap"]then QT["FarmTrap"]("cancel:arrive-fail",("st=%s flat=%d dy=%d [%s]"):format(tostring(A:GetAttribute("DeliveryState")),u and math["floor"]((Vector3["new"](u["X"]-r["X"],0,u["Z"]-r["Z"]))["Magnitude"])or-1,u and math["floor"](u["Y"]-r["Y"])or 0,tostring(QT["_rescueInfo"])))end
local n,i,N=pcall(iz,NT,"Cancel",nil)QT["_lastErr"]=os["date"]("%X ")..("arrive-fail %s [%s] flat=%d dy=%d -> cancel %s %s"):format(H,tostring(QT["_rescueInfo"]),u and math["floor"]((Vector3["new"](u["X"]-r["X"],0,u["Z"]-r["Z"]))["Magnitude"])or-1,u and math["floor"](u["Y"]-r["Y"])or 0,tostring(n and i),(tostring(n and N or i)):sub(1,30))QT["_arriveCancels"]=((QT["_arriveCancels"]or 0))+1 return false end
local LC=false 
local function SC()xC()if AC()then QT["_bc"]("A1")return end
if LC then if os["clock"]()-DC>60 then LC=false else QT["_bc"]("A2")return end
end
LC=true DC=os["clock"]()
local H,P=pcall(function()
local H=A:GetAttribute("Job")if H~="Grab"then if dT and c then 
local H=iz pcall(H,dT,"Set","Grab")
local P=os["clock"]()while(os["clock"]()-P)<2.5 do if A:GetAttribute("Job")=="Grab"then break end
Z["wait"](.15)end
end
if A:GetAttribute("Job")~="Grab"then QT["_bc"]("A3")return end
end
local P=A:GetAttribute("DeliveryState")or "Off"QT["_stateGuard"](P)
local r=A:GetAttribute("DeliveryMode")
local z=A:GetAttribute("DeliveryJob")
local B=z and(h and h["decode"](z))if P=="Offer"then vC("StepAutoGrab")if QT["FastWaits"]then QT["_waitState"]("Offer",.3)else Z["wait"](.3)end
QT["_bc"]("A4")return end
HC()if P=="Off"or(P=="Searching"and r~="grab")then 
local H=iz pcall(H,NT,"Start","grab")Z["wait"](.8)QT["_bc"]("A5")return elseif P=="Searching"then if QT["FastWaits"]then QT["_waitState"]("Searching",.4)else Z["wait"](.4)end
QT["_bc"]("A6")return end
local o,u=HC()if not o or not u then Z["wait"](.5)QT["_bc"]("A7")return end
local function n(H,P)if not P or not h then return nil,nil end
local r=nil 
local z,R=h["target"](H,P)if z and typeof(z)=="Vector3"then r=z elseif R then r=Vector3["new"](R["x"],R["y"]or 0,R["z"])end
if not r then return nil,nil end
local B=r 
local o=e:FindFirstChild("DeliveryMarker")
local u=o and o:FindFirstChild("Ring")if u and u:IsA("BasePart")then 
local H=u["Position"]
local P=((Vector3["new"](H["X"],0,H["Z"])-Vector3["new"](r["X"],0,r["Z"])))["Magnitude"]if P<80 then B=H end
end
local n=FC(B,R)return n,B end
if P=="ToShop"and B then QT["_bc"]("ToShop")
local H,r=n("ToShop",B)if H then 
local e=o and((o:FindFirstChild("Chassis")or o["PrimaryPart"]))QT["_earlyLeg"]=nil RC(e and e["Position"]or nil)if not PC(H,{["Speed"]=fT("ToShop");
["FaceTarget"]=r})then if QT["_driveAbort"]~="user"then Z["wait"](.3)end
QT["_bc"]("A8")return end
local z=nil do 
local H=o and((o:FindFirstChild("Chassis")or o["PrimaryPart"]))if H then z=o:GetPivot()H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
local u=nil if o and(o["Parent"]and z)then u=R["RenderStepped"]:Connect(function()if o and(o["Parent"]and z)then o:PivotTo(z)
local H=o:FindFirstChild("Chassis")or o["PrimaryPart"]if H then H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
end)end
local i=os["clock"]()while(os["clock"]()-i)<4.5 and(QT["Running"]and(A:GetAttribute("DeliveryState")==P and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
Z["wait"](.08)end
if u then pcall(function()u:Disconnect()end)u=nil end
if A:GetAttribute("DeliveryArrived")~=true then 
local H=os["clock"]()while(os["clock"]()-H)<4 and(QT["Running"]and(A:GetAttribute("DeliveryState")==P and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
local H=JT()
local P=H and((H:FindFirstChild("Chassis")or H["PrimaryPart"]))if P then P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]end
Z["wait"](.12)end
end
if A:GetAttribute("DeliveryArrived")~=true and A:GetAttribute("DeliveryState")==P then QT["_arriveRescue"]("ToShop",B)end
if A:GetAttribute("DeliveryArrived")==true then nC(H)Z["wait"](.1)
local r=iz 
local e,z=QT["_confirmLeg"](B)if e and z then 
local P=o and((o:FindFirstChild("Chassis")or o["PrimaryPart"]))RC(P and P["Position"]or H)if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="🟢 ผู้โดยสารขึ้นรถแล้ว!",["Content"]=("กำลังเดินทางไปส่งคุณ %s ที่ %s"):format(B["customer"]or "ผู้โดยสาร",(B["home"]and B["home"]["area"])or "จุดหมาย"),["Duration"]=2})end
local r=os["clock"]()if QT["EarlyDepart"]then 
local H,P=n("ToHome",B)
local r=os["clock"]()while not QT["EarlyDepartGo"]and(A:GetAttribute("DeliveryState")=="ToShop"and(os["clock"]()-r<4 and QT["Running"]))do R["Heartbeat"]:Wait()end
if H and((QT["EarlyDepartGo"]or A:GetAttribute("DeliveryState")=="ToHome"))then eC=math["max"](eC,os["clock"]())QT["_earlyLeg"]=true if QT["EarlyDepartGo"]and A:GetAttribute("DeliveryState")=="ToShop"then QT["_edCap"]=QT["EarlyDepartRoll"]Z["spawn"](function()
local H=os["clock"]()while A:GetAttribute("DeliveryState")=="ToShop"and os["clock"]()-H<5 do R["Heartbeat"]:Wait()end
QT["_edCap"]=nil end)end
PC(H,{["Speed"]=fT("ToHome");
["FaceTarget"]=P;
["EarlyLeg"]=true})end
end
while(os["clock"]()-r)<3.5 and(QT["Running"]and p[v["sk"]]==F)do 
local H=A:GetAttribute("DeliveryState")if H~="ToShop"then break end
Z["wait"](.1)end
end
if QT["FastWaits"]then QT["_waitState"](P,.2)else Z["wait"](.2)end
end
end
elseif P=="ToHome"and B then QT["_bc"]("ToHome")
local H,r=n("ToHome",B)if H then 
local e=o and((o:FindFirstChild("Chassis")or o["PrimaryPart"]))if QT["_earlyLeg"]then QT["_earlyLeg"]=nil else RC(e and e["Position"]or nil)end
if not((QT["_atDrop"](H)or PC(H,{["Speed"]=fT("ToHome");
["FaceTarget"]=r})))then if QT["_driveAbort"]~="user"then Z["wait"](.3)end
QT["_bc"]("A9")return end
local z=nil do 
local H=o and((o:FindFirstChild("Chassis")or o["PrimaryPart"]))if H then z=o:GetPivot()H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
local u=nil if o and(o["Parent"]and z)then u=R["RenderStepped"]:Connect(function()if o and(o["Parent"]and z)then o:PivotTo(z)
local H=o:FindFirstChild("Chassis")or o["PrimaryPart"]if H then H["AssemblyAngularVelocity"]=Vector3["zero"]end
end
end)end
local n=os["clock"]()while(os["clock"]()-n)<4.5 and(QT["Running"]and(A:GetAttribute("DeliveryState")==P and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
Z["wait"](.08)end
if u then pcall(function()u:Disconnect()end)u=nil end
if A:GetAttribute("DeliveryArrived")~=true then 
local H=os["clock"]()while(os["clock"]()-H)<4 and(QT["Running"]and(A:GetAttribute("DeliveryState")==P and((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))))do if A:GetAttribute("DeliveryArrived")==true then break end
local H=JT()
local P=H and((H:FindFirstChild("Chassis")or H["PrimaryPart"]))if P then P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]end
Z["wait"](.12)end
end
if A:GetAttribute("DeliveryArrived")~=true and A:GetAttribute("DeliveryState")==P then QT["_arriveRescue"]("ToHome",B)end
if A:GetAttribute("DeliveryArrived")==true then nC(H)Z["wait"](.1)
local r=iz 
local e,z=QT["_confirmLeg"](B)if e and z then iC(B["fee"])Z["defer"](function()pcall(AC)end)if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="💰 ส่งงาน Grab สำเร็จ!";
["Content"]=("ได้รับเงินค่าโดยสารเรียบร้อยแล้ว: ฿%s"):format(tostring(B["fee"]or ""));
["Duration"]=2.5})end
end
if QT["FastWaits"]then QT["_waitState"](P,.2)else Z["wait"](.2)end
end
end
end
end)LC=false end
pcall(function()
local H=nil pcall(function()H=A:GetAttributeChangedSignal("DeliveryState")end)if not H then pcall(function()H=A:GetAttributeChangedSignal("DeliveryState")end)end
if H then table["insert"](QT["Connections"],H:Connect(function()
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if not H or not QT["Running"]or p[v["sk"]]~=F then return end
xC()Z["defer"](xC)
local P=A:GetAttribute("DeliveryState")if P=="Offer"then Z["spawn"](vC,"Signal")end
end))end
for H,P in ipairs({"DeliveryArrived","PhoneOpen"})do 
local r=nil pcall(function()r=A:GetAttributeChangedSignal(P)end)if r then table["insert"](QT["Connections"],r:Connect(function()if not QT["Running"]or p[v["sk"]]~=F then return end
if CC()then xC()Z["defer"](xC)end
end))end
end
local P=nil pcall(function()P=A:GetAttributeChangedSignal("Cash")end)if P then table["insert"](QT["Connections"],P:Connect(function()if not QT["Running"]or p[v["sk"]]~=F then return end
AC()end))end
end)
local YC=0 
local function cC()
local H=A and A:FindFirstChild("PlayerGui")
local P=H and H:FindFirstChild("FarmCheck")
local r=P and P:FindFirstChild("Frame")if P and(P["Enabled"]and(r and r["Visible"]))then 
local H=JT()or VT(false)
local P=H and((H:FindFirstChild("Chassis")or H["PrimaryPart"]))if P then Hz(P,.7)end
local r=os["clock"]()QT["_fcSince"]=QT["_fcSince"]or r 
local e=r-QT["_fcSince"]if QT["Settings"]["AutoCaptcha"]and(e>10 and(r-((QT["_fcLastTry"]or 0))>10 and(QT["_fcHandler"]and QT["_fcLast"])))then QT["_fcTries"]=((QT["_fcTries"]or 0))+1 QT["_fcLastTry"]=r 
local H=QT["_fcLast"]["id"]if QT["_fcSolved"]==H then QT["_fcSolved"]=nil end
if QT["_fcBusy"]==H and r-((QT["_fcBusyAt"]or 0))>=20 then QT["_fcBusy"]=nil end
Z["spawn"](QT["_fcHandler"],"Show",QT["_fcLast"])end
if((not QT["Settings"]["AutoCaptcha"]or e>25))and(r-YC)>12 then YC=r if QT["Fluent"]then QT["Fluent"]:Notify({["Title"]="⚠️ ตรวจพบระบบเช็กคนจริง (FarmCheck)!";
["Content"]="มีกล่องถาม 'เช็กว่าเป็นคนจริง' บนหน้าจอ กรุณากดเลือกคำตอบบนหน้าจอเกมเพื่อทำฟาร์มต่อ";
["Duration"]=8})end
end
return true end
QT["_fcSince"],QT["_fcTries"]=nil,0 return false end
local JC=0 
local function VC()
local H=os["clock"]()if(H-JC)<(8+math["random"]()*6)then return end
JC=H pcall(function()if gz then return end
local H=e["CurrentCamera"]if not H then return end
local P=((math["random"]()-.5))*.015 
local r=((math["random"]()-.5))*.0075 H["CFrame"]=H["CFrame"]*CFrame["Angles"](r,P,0)end)pcall(function()if n then 
local H=e["CurrentCamera"]and e["CurrentCamera"]["ViewportSize"]or Vector2["new"](1920,1080)
local P=H["X"]*.5+((math["random"]()-.5))*4 
local r=H["Y"]*.5+((math["random"]()-.5))*4 pcall(function()n:SetMousePosition(Vector2["new"](P,r))end)end
end)end
QT["_farmWorker"]=function()QT["_farmGen"]=((QT["_farmGen"]or 0))+1 
local H=QT["_farmGen"]QT["_farmThreads"]=QT["_farmThreads"]or setmetatable({},{["__mode"]="k"})QT["_farmThreads"][coroutine["running"]()]=H QT["_farmBeat"]=os["clock"]()while QT["Running"]and(p[v["sk"]]==F and QT["_farmGen"]==H)do QT["_farmBeat"]=os["clock"]()
local H,P=pcall(function()
local H,P=true,nil if cC()then QT["_bc"]("wFC")Z["wait"](1)elseif NT and(c and h)then if QT["_pistonTrip"]or AC()then QT["_bc"]("wHold")Z["wait"](1)elseif QT["Settings"]["AutoGrabFarm"]then H,P=pcall(SC)elseif QT["Settings"]["AutoFoodDelivery"]then H,P=pcall(IC,"food")elseif QT["Settings"]["AutoGrabRide"]then H,P=pcall(IC,"ride")end
end
if not H then QT["_lastErr"]=os["date"]("%X ")..tostring(P)end
local r=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]if r and not gz then VC()end
end)if not H then QT["_lastErr"]=os["date"]("%X ")..tostring(P)Z["wait"](1)end
local r=A:GetAttribute("DeliveryState")if r=="ToShop"or r=="ToHome"or r=="Offer"then Z["wait"](.05)else 
local H,P=pcall(Tz,.5,.08)Z["wait"](H and tonumber(P)or.5)end
end
end
Z["spawn"](QT["_farmWorker"])
local function jC(H)if not H then return false end
local P=false if typeof(firesignal)=="function"then if H["Activated"]then pcall(firesignal,H["Activated"])P=true end
if H["MouseButton1Click"]then pcall(firesignal,H["MouseButton1Click"])P=true end
if H["MouseButton1Down"]then pcall(firesignal,H["MouseButton1Down"])end
if H["MouseButton1Up"]then pcall(firesignal,H["MouseButton1Up"])end
end
pcall(function()
local r=game:GetService("VirtualInputManager")
local e=H["AbsolutePosition"]+(H["AbsoluteSize"]/2)r:SendMouseButtonEvent(e["X"],e["Y"],0,true,game,1)Z["wait"](.04)r:SendMouseButtonEvent(e["X"],e["Y"],0,false,game,1)P=true end)return P end
local function UC()if not QT["Running"]or not QT["Settings"]["AutoPassMenu"]then return end
local H=A and A:FindFirstChild("PlayerGui")if not H then return end
local P=H:FindFirstChild("GraphicsPicker")if P then 
local H=(QT["Settings"]["AutoGfxChoice"]=="HIGH")and "Play on HIGH"or "Play on LOW"
local r=nil for e,z in ipairs(P:GetDescendants())do if z:IsA("TextLabel")and z["Text"]:find(H,1,true)then 
local H=z["Parent"]while H and(not H:IsA("TextButton")and H~=P)do H=H["Parent"]end
if H and H:IsA("TextButton")then r=H break end
end
end
if r then jC(r)Z["wait"](.2)end
end
local r=H:FindFirstChild("MainMenu")if r and r["Enabled"]then 
local H=nil for P,e in ipairs(r:GetDescendants())do if e:IsA("TextLabel")and e["Text"]=="Play Now"then 
local P=e["Parent"]while P and(not P:IsA("TextButton")and P~=r)do P=P["Parent"]end
if P and P:IsA("TextButton")then H=P break end
end
end
if H then jC(H)Z["wait"](.25)end
end
local e=H:FindFirstChild("JobPicker")if e then 
local H=QT["Settings"]["AutoJobChoice"]or "ไรเดอร์ส่งอาหาร"
local P=nil for r,z in ipairs(e:GetDescendants())do if z:IsA("TextLabel")and((z["Text"]==H or z["Text"]:find(H,1,true)))then 
local H=z["Parent"]while H and(not H:IsA("TextButton")and H~=e)do H=H["Parent"]end
if H and H:IsA("TextButton")then P=H break end
end
end
if P then jC(P)Z["wait"](.12)
local H=nil for P,r in ipairs(e:GetDescendants())do if r:IsA("TextLabel")and((r["Text"]=="PLAY"or r["Text"]=="Play"))then 
local P=r["Parent"]while P and(not P:IsA("TextButton")and P~=e)do P=P["Parent"]end
if P and P:IsA("TextButton")then H=P break end
end
end
if H then jC(H)else jC(P)end
Z["wait"](.3)end
end
end
Z["spawn"](function()
local H=A and((A:FindFirstChild("PlayerGui")or A:WaitForChild("PlayerGui",5)))if H then H["ChildAdded"]:Connect(function(H)if QT["Settings"]["AutoPassMenu"]and((H["Name"]=="GraphicsPicker"or H["Name"]=="MainMenu"or H["Name"]=="JobPicker"))then Z["defer"](UC)end
end)end
while QT["Running"]and p[v["sk"]]==F do Z["wait"](.35)if QT["Settings"]["AutoPassMenu"]then pcall(UC)end
end
end)do 
local H=false 
local P=0 
local function r()if H then return 0 end
H=true 
local P=0 pcall(function()
local H=require(z:WaitForChild("QuestShared",5))
local r=z:FindFirstChild("GameRemotes")
local e=r and r:FindFirstChild(H["REMOTE"]or "Quest")
local R=iz if not e or not R then return end
for H,r in pairs(H["PERIODS"])do for r,z in ipairs(r)do 
local B,o=pcall(R,e,"Claim",H,z["id"])if B and o then P+=1 end
Z["wait"](.1)end
end
end)H=false return P end
QT["ClaimAllQuestsOnce"]=r Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](6)if QT["Settings"]["AutoClaimQuests"]and not H then 
local H=os["clock"]()if(H-P)>=12 then P=H 
local e=r()if e>0 then pcall(function()if QT["Window"]and QT["Window"]["Notify"]then QT["Window"]:Notify({["Title"]="เควสเงิน (Quests)";
["Text"]=("รับรางวัลเควสสำเร็จ %d รายการ!"):format(e);
["Icon"]="gift";
["Duration"]=4})end
end)end
end
end
end
end)end
do 
local H={[53]=3000;
[56]=5000;
[58]=8000;
[62]=14000;
[67]=25000,[72]=40000;
[75]=60000,[80]=100000,[88]=150000,[90]=200000}
local P={90;
88;
80,75,72,67,62,58,56;
53}
local r=false 
local function R()
local H=e:FindFirstChild("PistonShop")if not H then return false,nil,"ไม่พบร้าน",0,0 end
local P=H:GetAttribute("ClosesAt")or 0 
local r=H:GetAttribute("Spot")or "ย้ายร้าน"
local z=H:FindFirstChild("Seller")
local R=z and((z:FindFirstChild("HumanoidRootPart")or z["PrimaryPart"]or z:FindFirstChildWhichIsA("BasePart")))if not R and z then 
local H,P=pcall(z["GetPivot"],z)if H and(P and P["Position"]["Magnitude"]>1)then R={["Position"]=P["Position"];
["CFrame"]=P}end
end
if not R then return false,nil,"ไม่พบตำแหน่งร้าน",0,P end
local B=e:GetServerTimeNow()
local o=P-B if P>0 and o<=0 then return false,R,r,0,P end
return true,R,r,math["max"](0,math["floor"](o)),P end
QT["GetPistonShopState"]=R QT["_pinHere"]=function()
local H=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local P,r=H and H["SeatPart"],e:FindFirstChild("SpawnedVehicles")while P and P["Parent"]~=r do P=P["Parent"]end
if not P then return end
local z=P:FindFirstChild("Chassis")or P["PrimaryPart"]if z then z["AssemblyLinearVelocity"]=Vector3["zero"]z["AssemblyAngularVelocity"]=Vector3["zero"]end
QT["_pistonTrip"]=true QT["ParkHold"]["cf"],QT["ParkHold"]["veh"]=QT["LevelParkCF"](P),P end
QT["_driveToPiston"]=function(H)if not H then return false end
QT["_pistonTrip"]=true QT["_forceJob"]="grab"
local P,r=pcall(function()
local P=os["clock"]()while((QC or MC or gz))and os["clock"]()-P<25 do Z["wait"](.1)end
if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ลูกสูบ","ขับไปร้านลูกสูบ (ต้องซื้อที่ร้าน)",3)end
local r=H["Position"]+H["CFrame"]["LookVector"]*7 
local e=PC(Vector3["new"](r["X"],H["Position"]["Y"],r["Z"]),{["Manual"]=true,["FarmPace"]=true;
["Hold"]=true})QT["_pinHere"]()return e end)QT["_forceJob"]=nil return P and(r and true)or false end
local function B(r)
local e={}
local z={}
local R=false if type(r)=="table"then for P,r in pairs(r)do 
local e=""if type(P)=="string"and((r==true or r==1))then e=P elseif type(r)=="string"then e=r end
if e~=""then if e:find("สูงสุด")or e:find("Highest")then R=true else 
local P=tonumber(e:match("(%d+)"))if P and H[P]then z[P]=true end
end
end
end
elseif type(r)=="string"and r~=""then if r:find("สูงสุด")or r=="Highest"then R=true else 
local P=tonumber(r:match("(%d+)"))if P and H[P]then z[P]=true else R=true end
end
elseif type(r)=="number"and H[r]then z[r]=true end
if R and next(z)==nil then return P end
for H,P in ipairs(P)do if z[P]then table["insert"](e,P)end
end
if#e==0 then return P end
return e end
QT["_pistonRemote"]=function()
local H=z:FindFirstChild("GameRemotes")return(H and H:FindFirstChild("Piston"))or z:FindFirstChild("Piston")end
QT["_pistonInv"]=function(...)
local H=QT["_pistonRemote"]()if not H then return false,"remote ลูกสูบไม่พร้อม"end
local P,r,e,z=pcall(iz,H,...)if not P then return false,tostring(r)end
return r,e,z end
QT["_closeGameWindow"]=function(H)
local P=A:FindFirstChild("PlayerGui")and A["PlayerGui"]:FindFirstChild("PistonShop")
local r=P and P:FindFirstChild(H)if not r then return end
local e=r:FindFirstChild("Close")
local z=false if e and typeof(getconnections)=="function"then pcall(function()for H,w in ipairs(getconnections(e["Activated"]))do w:Fire()z=true end
end)end
if not z and(e and typeof(firesignal)=="function")then z=pcall(firesignal,e["Activated"])end
Z["wait"](.35)
local R=P:FindFirstChild(H.."Shade")if r["Visible"]then r["Visible"]=false end
if R and R["Visible"]then R["Visible"]=false end
end
QT["_pistonOpenShop"]=function(H)
local function P()
local H=e:FindFirstChild("PistonShop")
local P=H and H:FindFirstChild("Seller")
local r=P and P:FindFirstChild("PistonShop",true)return((r and r:IsA("ProximityPrompt")))and r or nil end
local function r(H)
local r=A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")
local e=P()
local z=e and e["Parent"]return r and(z and(z:IsA("BasePart")and((r["Position"]-z["Position"]))["Magnitude"]<=(((e["MaxActivationDistance"]or 10))-1.5)+((H or 0))))end
if not r(6)then if not H or not QT["_driveToPiston"](H)or not r(6)then return false,"ต้องอยู่ที่ร้าน (ขับไปไม่ถึงระยะคนขาย)"end
end
local R=QT["_pistonTrip"]QT["_pinHere"]()
local B=z:FindFirstChild("GameRemotes")
local o=B and B:FindFirstChild("PistonOpen")if not o then return false,"ไม่พบ PistonOpen"end
local u=false 
local n=o["OnClientEvent"]:Connect(function()u=true end)
local i=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local N=i and i["SeatPart"]~=nil if N then 
local H=P()if H then az(H)end
local r=os["clock"]()while not u and os["clock"]()-r<1.5 do Z["wait"](.1)end
if u then N=false end
end
if N then QT["ParkHold"]["veh"]=nil Gz()Z["wait"](.4)
local H=P()
local r=A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")if H and(r and(H["Parent"]:IsA("BasePart")and((r["Position"]-H["Parent"]["Position"]))["Magnitude"]>((H["MaxActivationDistance"]or 10))-4))then sz(H["Parent"]["Position"]+((r["Position"]-H["Parent"]["Position"]))["Unit"]*3,16)end
end
for H=1,2,1 do if u then break end
local r=P()if r then az(r)end
local e=os["clock"]()while not u and os["clock"]()-e<4 do Z["wait"](.1)end
end
n:Disconnect()if N then pcall(HC)end
if not R then QT["_pistonTrip"]=false end
if not u then return false,"ร้านไม่เปิด (คนขายไม่ตอบ prompt)"end
Z["wait"](.2)return true end
QT["_pistonPlan"]=function(P,r)
local e=B(P or QT["Settings"]["AutoBuyPistonSize"])
local z=VT(false)
local R=z and((z:GetAttribute("VehicleId")or z["Name"]))
local o=z and z:GetAttribute("PistonBore")
local u=((A:GetAttribute("Cash")or 0))-((QT["_ktReserve"]or 0))
local n={}
local i=false for P,r in ipairs(e)do 
local e=true if j and(j["canFit"]and(R and not QT["Settings"]["PistonBuyLimitOn"]))then 
local H,P=pcall(j["canFit"],R,r,o)e=(not H)or P==true end
if e then i=true if u>=((H[r]or 0))then table["insert"](n,r)end
end
end
if not i then return nil,"ลูกที่เลือกใส่รถคันนี้ไม่ได้ (ต้องใหญ่กว่าลูก "..(tostring(o or "เดิม").." มม. ที่ใส่อยู่)")end
if#n==0 then return nil,"เงินในตัวไม่พอซื้อลูกสูบที่เลือก (มี ฿"..(tostring(u)..")")end
if r and(r>0 and QT["_pistonSoldOut"]==r)then return nil,"ลูกที่เลือกหมดในร้านรอบนี้ (ของเข้าใหม่ตอนร้านย้าย)"end
return n end
local function o(H)if r then return false,"กำลังดำเนินการซื้ออยู่แล้ว",nil end
local P,e,z,B,o=R()if not P or not e then return false,"ร้านลูกสูบยังไม่เปิด หรือกำลังย้ายร้าน ("..(tostring(z)..")"),nil end
local u,n=QT["_pistonPlan"](H,o)if not u then return false,n,nil end
r=true 
local i=false 
local N=""
local T=nil 
local d,C=pcall(function()
local H,P=QT["_pistonOpenShop"](e)if not H then N=tostring(P)return end
local r,z=QT["_pistonInv"]("Shop")
local R={}if r and(type(z)=="table"and type(z["items"])=="table")then for H,P in pairs(z["items"])do if type(P)=="table"and tonumber(P["size"])then R[tonumber(P["size"])]=tonumber(P["left"])or 0 end
end
end
if next(R)then QT["NoteStock"](R)end
local B for H,w in ipairs(u)do if((R[w]or 0))>0 then B=w break end
end
if not B then N="ลูกที่เลือกหมดในร้านรอบนี้ (ของเข้าใหม่ตอนร้านย้าย)"QT["_pistonSoldOut"]=o else Z["wait"](.4+math["random"]()*.4)
local H,P=QT["_pistonInv"]("Buy",B)if not H and(tostring(P)):find("ช้า",1,true)then Z["wait"](2.5)H,P=QT["_pistonInv"]("Buy",B)end
N=tostring(P or(H and "ซื้อสำเร็จ"or "ซื้อไม่สำเร็จ"))if H then i,T=true,B R[B]=R[B]-1 QT["NoteStock"](R)end
end
Z["wait"](.5)QT["_closeGameWindow"]("PistonShopWindow")if i and(QT["Settings"]["AutoInstallPiston"]and not QT["Settings"]["PistonBuyLimitOn"])then Z["wait"](.6)pcall(function()QT["RemoteInstallPiston"](T)end)end
end)r=false QT["_pistonTrip"]=false if i then Z["spawn"](QT["PistonNotify"],"bought",T)end
if not d then return false,"เกิดข้อผิดพลาดระหว่างซื้อ: "..tostring(C),nil end
return i,N,T end
QT["RemoteBuyPiston"]=o 
local function n(H)
local P=VT(false)if not P then return false,"ไม่พบรถของคุณ (สปอว์นรถก่อน)",nil end
if P:GetAttribute("PistonFitting")~=nil then return false,"รถกำลังใส่ลูกอยู่",nil end
local r=P:FindFirstChild("Chassis")
local e=r and r:FindFirstChild("PistonPoint")
local z=e and e:FindFirstChild("PistonFit")if not z then return false,"ไม่พบจุดใส่ลูกสูบที่รถ",nil end
local R,B=QT["_pistonInv"]("Bag")
local o=P:GetAttribute("VehicleId")or P["Name"]
local u=P:GetAttribute("PistonBore")
local n={}if R and type(B)=="table"then for H,P in pairs(B)do 
local r,e=tonumber(H),tonumber(P)
local z=true if r and(j and j["canFit"])then 
local H,P=pcall(j["canFit"],o,r,u)z=(not H)or P==true end
if r and(e and(e>0 and z))then n[#n+1]=r end
end
end
if#n==0 then return false,"ไม่มีลูกสูบที่ใส่รถคันนี้ได้ในกระเป๋า",nil end
table["sort"](n,function(H,w)return H>w end)
local i=n[1]for w,D in ipairs(n)do if D==tonumber(H)then i=D end
end
local function N()
local H=A["Character"]for H,P in ipairs({H,A:FindFirstChild("Backpack")})do for H,P in ipairs(P and P:GetChildren()or{})do if P:IsA("Tool")and P:GetAttribute("PistonItem")==true then return P end
end
end
return nil end
QT["_pistonTrip"]=true 
local T={false;
"ใส่ลูกสูบไม่สำเร็จ",nil}pcall(function()
local H=P:FindFirstChild("Chassis")or P["PrimaryPart"]if H then H["AssemblyLinearVelocity"]=Vector3["zero"]H["AssemblyAngularVelocity"]=Vector3["zero"]end
QT["ParkHold"]["veh"]=nil Gz()Z["wait"](.6)
local r=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")if not r then T[2]="ไม่พบตัวละคร"return end
local R=N()
local B=os["clock"]()while not R and os["clock"]()-B<3 do Z["wait"](.2)R=N()end
if not R then T[2]="ไม่พบไอเทมลูกสูบในกระเป๋า (Backpack)"return end
r:EquipTool(R)Z["wait"](.4)
local o=e:IsA("Attachment")and e["WorldPosition"]or e["Position"]
local u=H and H["CFrame"]["RightVector"]or Vector3["xAxis"]sz(o+u*3,16)B=os["clock"]()while not z["Enabled"]and os["clock"]()-B<3 do Z["wait"](.1)end
if not z["Enabled"]then T[2]="prompt ใส่ลูกไม่เปิด (ต้องลงรถ + ถือลูก + ใกล้รถ)"return end
az(z)Z["wait"](.9+math["random"]()*.6)QT["_closeGameWindow"]("PistonFitWindow")
local n,d=QT["_pistonInv"]("Fit",P,i)if n then B=os["clock"]()Z["wait"](.5)while P["Parent"]and(P:GetAttribute("PistonFitting")~=nil and os["clock"]()-B<10)do Z["wait"](.25)end
T={true;
tostring(d or("ใส่ลูก "..(i.." มม. แล้ว")));
i}else T[2]=tostring(d or T[2])end
pcall(function()r:UnequipTools()end)end)Z["wait"](.3)pcall(HC)QT["_pistonTrip"]=false return T[1],T[2],T[3]end
QT["RemoteInstallPiston"]=n do 
local H,P=0,0 Z["spawn"](function()while p[v["sk"]]==F do Z["wait"](15)
local e=A:GetAttribute("DeliveryState")
local z=not((e=="ToShop"or e=="ToHome"or e=="Offer"))and(not gz and not QC)if QT["Settings"]["AutoInstallPiston"]and(not r and(not QT["_pistonTrip"]and(not QT["_xferOn"]and(z and os["clock"]()-P>60))))then 
local r=VT(false)if r then 
local e,z=QT["_pistonInv"]("Bag")
local R=0 if e and type(z)=="table"then for H,w in pairs(z)do 
local D,E=tonumber(H),tonumber(w)if D and(E and(E>0 and D>R))then R=D end
end
end
local B=tonumber(r:GetAttribute("PistonBore"))or 0 if R>math["max"](H,B)then P=os["clock"]()
local r,e=n(R)if r then H=R pcall(function()wT:Notify("Piston",tostring(e or("ใส่ลูก "..(R.." อัตโนมัติ"))),3,g["Good"])end)end
end
end
end
end
end)end
local function N()
local H,P,r=R()if not P then pcall(function()
local H=QT["Window"]if H and H["Notify"]then H:Notify({["Title"]="ร้านลูกสูบซิ่ง",["Text"]="ร้านลูกสูบยังไม่เปิด หรือกำลังย้ายร้าน",["Icon"]="alert-circle"})end
end)return false end
local e=CFrame["lookAt"](P["Position"]+P["CFrame"]["LookVector"]*5,P["Position"])if rC then return rC(e)else 
local H=A["Character"]
local P=H and H:FindFirstChild("HumanoidRootPart")if P then P["CFrame"]=e end
return true end
end
QT["WarpToPistonShop"]=N do 
local H="?"pcall(function()H=tostring((identifyexecutor and identifyexecutor())or(getexecutorname and getexecutorname())or "?")end)
local P,r,e={},-1000000000,os["clock"]()QT["Report"]=function(z,R)end
local z=0 QT["FarmTrap"]=function(H,P)z+=1 
local r=QT["_trk"]or{}Z["spawn"](QT["Report"],"farm",("%s #%d jobs=%s %s err=%s"):format(tostring(H),z,tostring(r["jobs"]),tostring(P or ""),(tostring(QT["_lastErr"]or "-")):sub(1,70)))if(tostring(H)):sub(1,7)=="cancel:"then QT["_lastCancelAt"]=os["clock"]()end
end
pcall(function()
local function H()
local H,P=pcall(u["JSONDecode"],u,A:GetAttribute("DeliveryHistory")or "[]")return H and(type(P)=="table"and P[1])or nil end
local function P(H)return H and u:JSONEncode(H)or ""end
local r=P(H())table["insert"](QT["Connections"],(A:GetAttributeChangedSignal("DeliveryHistory")):Connect(function()
local e=H()
local z=P(e)if z==r then return end
r=z if not e or((tonumber(e["p"])or 0))>0 then return end
local R=QT["_lastCancelAt"]and os["clock"]()-QT["_lastCancelAt"]<20 QT["FarmTrap"]("job-unpaid by="..((R and "us"or "game")),("farm=%s h=%s"):format(tostring(QT["Settings"]and QT["Settings"]["AutoGrabFarm"]),z:sub(1,80)))end))end)pcall(function()table["insert"](QT["Connections"],(game:GetService("ScriptContext"))["Error"]:Connect(function(H,P,r)if r==nil then Z["spawn"](QT["Report"],"err",tostring(H)..(" @"..((tostring(P)):gsub("%s+"," ")):sub(1,60)))end
end))end)end
QT["LogHop"]=function(H,P)pcall(function()
local r="VEXORA/hop_log.txt"if not isfolder("VEXORA")then makefolder("VEXORA")end
writefile(r,((isfile(r)and(readfile(r)):sub(-4000)or ""))..("%s %s %s\n"):format(os["date"]("%X"),game["JobId"]:sub(1,8),tostring(H)))if P then writefile("VEXORA/hop_pending.txt",os["time"]()..(" "..(tostring(H)):sub(1,80)))end
end)end
pcall(function()
local H="VEXORA/hop_pending.txt"if not isfile(H)then return end
local P,r=(readfile(H)):match("^(%d+) (.*)$")pcall(delfile,H)
local e=os["time"]()-((tonumber(P)or 0))
local z=(isfile("VEXORA/hop_mode.txt")and readfile("VEXORA/hop_mode.txt"))or "inst"if p["VX_HOPPED"]then QT["LogHop"](("arrived %ds mode=%s"):format(e,z))
local H=z..((p["__vxNoHook"]and "-nh"or "-h"))if not((isfile("VEXORA/hop_okmode.txt")and readfile("VEXORA/hop_okmode.txt")==H))then pcall(writefile,"VEXORA/hop_okmode.txt",H)Z["spawn"](QT["Report"],"hop",("ok landed mode=%s hooks=%s %ds"):format(z,p["__vxNoHook"]and "off"or "on",e))end
elseif e<21600 then 
local H="none"pcall(function()
local r,e=(readfile("VEXORA/hop_land.txt")):match("^(%d+) (%a+)")if r and tonumber(r)>=((tonumber(P)or 0))then H=e..("+"..((tonumber(r)-((tonumber(P)or 0))).."s"))end
end)if H=="none"then if z=="inst"then pcall(writefile,"VEXORA/hop_mode.txt","plain")end
if p["__vxIsDelta"]and not p["__vxNoHook"]then pcall(writefile,"VEXORA/delta_nohook2.txt","1")end
elseif z=="plain"then pcall(writefile,"VEXORA/hop_mode.txt","inst")end
Z["spawn"](QT["Report"],"hop",("crash/no-reexec last=[%s] land=%s mode=%s %dm ago"):format(tostring(r),H,z,math["floor"](e/60)))end
end)p["VX_HOPPED"]=nil 
local T,d="VEXORA/hop_visited.txt",1800 
local function C()
local H,P={},os["time"]()pcall(function()for w,D in(readfile(T)):gmatch("(%S+) (%d+)")do if P-tonumber(D)<d then H[w]=tonumber(D)end
end
end)return H end
local function x(H)
local P,r=C(),{}for H,r in ipairs(H)do if r then P[r]=os["time"]()end
end
for H,P in pairs(P)do table["insert"](r,H..(" "..P))end
pcall(writefile,T,table["concat"](r,"\n"))end
do 
local H,P="VEXORA/hop_peers.txt",90 QT["Peers"]=function(r)
local e,z,R,B={},{},os["time"](),tostring(A["UserId"])pcall(function()for H,r,o in(readfile(H)):gmatch("(%d+) (%S+) (%d+)")do if H~=B and R-tonumber(o)<P then e[#e+1]=H..(" "..(r..(" "..o)))z[r]=true end
end
end)e[#e+1]=B..(" "..(((r or game["JobId"]))..(" "..R)))pcall(writefile,H,table["concat"](e,"\n"))return z end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do if not QT["_hopAt"]or os["clock"]()-QT["_hopAt"]>30 then QT["Peers"]()end
Z["wait"](20)end
end)end
do 
local H,P,r="VEXORA/piston_stock.txt",300,600 
local function e()
local P,r={},os["time"]()pcall(function()for H,e,z,R in(readfile(H)):gmatch("(%S+) (%d+) (%a+) (%d+)")do if r<tonumber(R)and tonumber(R)-r<3600 then P[H..(" "..e)]={["id"]=H;
["size"]=tonumber(e);
["state"]=z;
["at"]=tonumber(R)}end
end
end)return P end
QT["PullStock"]=function()end
QT["NoteStock"]=function(z)pcall(function()
local R,B=e(),{}
local o,u,n,i,N=QT["GetPistonShopState"]()
local T=os["time"]()
local d=((N and(N>T and N<T+3600)))and math["floor"](N)or nil for H,e in pairs(z)do R[game["JobId"]..(" "..H)]={["id"]=game["JobId"],["size"]=H,["state"]=e>1 and "has"or e==1 and "one"or "out";
["at"]=d or T+((e>0 and P or r))}end
for H,P in pairs(R)do table["insert"](B,("%s %d %s %d"):format(P["id"],P["size"],P["state"],P["at"]))end
writefile(H,table["concat"](B,"\n"))end)end
QT["SharedSeen"]=function(H,P)return{}end
QT["StockPick"]=function()
local H,P,r,z,R={},{},{},nil,{}pcall(function()for H,P in(readfile("VEXORA/tried_"..(A["UserId"]..".txt"))):gmatch("(%S+) (%d+)")do if os["time"]()-tonumber(P)<900 then R[H]=true end
end
end)for w,D in ipairs(B(QT["Settings"]["AutoBuyPistonSize"]or "Highest"))do H[tonumber(D)]=true end
for e,B in pairs(e())do if H[B["size"]]then if B["state"]=="out"or B["state"]=="one"then r[B["id"]]=true else P[B["id"]]=true if B["id"]~=game["JobId"]and(not R[B["id"]]and(not((QT["_triedStock"]or{}))[B["id"]]and((not z or B["at"]>z["at"]))))then z=B end
end
end
end
for H in pairs(P)do r[H]=nil end
if P[game["JobId"]]then z=nil end
return z and z["id"],r end
end
local function M(H,P,r,e)if QT["_hopBusy"]and os["clock"]()-QT["_hopBusy"]<30 then QT["LogHop"]("hop skipped (busy): "..tostring(H))return "busy"end
QT["_hopBusy"]=os["clock"]()
local z pcall(function()
local H=(syn and syn["request"])or request or http_request or(fluxus and fluxus["request"])if not H then return end
local R,B="VEXORA/hop_cursor_"..(((P and "a"or "d"))..".txt"),""
local o=QT["Settings"]["AutoHopPiston"]and(not r and not e)if o then pcall(function()B=readfile(R)end)end
local n=H({["Url"]=("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100"):format(game["PlaceId"],P and "Asc"or "Desc")..((B~=""and("&cursor="..u:UrlEncode(B))or "")),["Method"]="GET"})
local i=n and(n["Body"]and u:JSONDecode(n["Body"]))if o and(n and n["StatusCode"]~=429)then pcall(writefile,R,i and i["nextPageCursor"]or "")end
local N,T,d,A=C(),{},{},QT["Peers"]()if QT["Settings"]["AutoHopPiston"]and(not r and not e)then 
local H,P=QT["StockPick"]()for H in pairs(P)do N[H]=os["time"]()end
for H,P in ipairs(QT["SharedSeen"](game["JobId"]))do N[P]=os["time"]()end
end
for H=1,2,1 do for P,r in ipairs(i and i["data"]or{})do 
local z,R=tonumber(r["playing"]),tonumber(r["maxPlayers"])if r["id"]~=game["JobId"]and(not A[r["id"]]and(z and(R and(z<R-1 and(((H==2 or not N[r["id"]]))and((not e or z<=e)))))))then table["insert"](d,r)end
end
if#d>0 or e then break end
end
if P then table["sort"](d,function(H,P)return H["playing"]<P["playing"]end)end
local x=#d>0 and(N[d[1]["id"]]~=nil and not e)if x then table["sort"](d,function(H,P)return((N[H["id"]]or 0))<((N[P["id"]]or 0))end)end
for H,r in ipairs(d)do if not((P or x))or H<=3 then table["insert"](T,r["id"])end
end
if#T>0 then z=r and T[1]or T[math["random"](1,#T)]end
QT["_hopPool"]=T 
local M="VEXORA/hop_pool.txt"if#d>0 then 
local H={}for P,r in ipairs(d)do H[#H+1]=r["id"]end
writefile(M,table["concat"](H," "))end
end)if not z and not e then pcall(function()
local H,P,r=C(),QT["Peers"](),{}for e in(readfile("VEXORA/hop_pool.txt")):gmatch("%S+")do if e~=game["JobId"]and(not P[e]and not H[e])then r[#r+1]=e end
end
if#r>0 then z=r[math["random"](1,#r)]else 
local r for e in(readfile("VEXORA/hop_pool.txt")):gmatch("%S+")do if e~=game["JobId"]and(not P[e]and((not r or((H[e]or 0))<((H[r]or 0)))))then r=e end
end
z=r end
end)end
if QT["Settings"]["AutoHopPiston"]and(not r and(not e and z))then Z["spawn"](QT["SharedSeen"],nil,z)end
if e and not z then QT["_hopBusy"]=nil QT["LogHop"](("hop cancelled: no server <=%d (%s)"):format(e,tostring(H)))return false end
if not z and(QT["Settings"]["AutoHopPiston"]and(not r and not p["__vxIsDelta"]))then QT["_hopBusy"]=nil QT["LogHop"]("hop postponed: no server list")return false end
if z then QT["Peers"](z)QT["_hopAt"]=os["clock"]()end
if QT["Settings"]["AutoHopPiston"]then pcall(function()
local H="VEXORA/tried_"..(A["UserId"]..".txt")
local P=isfile(H)and readfile(H)or ""writefile(H,game["JobId"]..(" "..(os["time"]()..("\n"..P:sub(1,2000)))))end)end
if QT["Settings"]["AutoHopPiston"]and z then 
local P={}for H,r in pairs(type(QT["Settings"]["AutoBuyPistonSize"])=="table"and QT["Settings"]["AutoBuyPistonSize"]or{})do if r then P[#P+1]=(tostring(H)):match("%d+")or "Highest"end
end
H=("%s | ไปเซิร์ฟ %s หา %s"):format(tostring(H),z:sub(1,8),table["concat"](P,"/"))end
QT["LogHop"]("hop: "..tostring(H),true)
local R="no-qot"pcall(function()
local H=(syn and syn["queue_on_teleport"])or queue_on_teleport or(p and p["queue_on_teleport"])
local P=p["VEXORA_REEXEC"]or p["_VEXORAScriptLoader"]if H and(type(P)=="string"and#P>0)then R="q"..#P QT["LogHop"]("queue start "..R,true)H(P)R=R.." ok"end
end)QT["LogHop"]("queue "..R,true)x({game["JobId"];
z})if not r then pcall(function()if QT["Window"]and QT["Window"]["Notify"]then QT["Window"]:Notify({["Title"]="Piston hop",["Text"]=tostring(H);
["Duration"]=3})end
end)if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ย้ายเซิร์ฟหาลูกสูบ",tostring(H),3)end
Z["wait"](1.5)end
QT["_hopAt"]=os["clock"]()QT["_hopFails"]=0 pcall(IT)
local B={}if p["__vxIsDelta"]then do 
local H,P=p["VEXORA_REEXEC"]or p["_VEXORAScriptLoader"],0 
local r r=i["TeleportInitFailed"]:Connect(function(e,z,R)if e~=A then return end
P+=1 QT["LogHop"](("unloaded tp failed %s #%d"):format(tostring(z),P),true)if P<=3 then p["__vxRealTask"]["wait"](2)pcall(function()
local P=(syn and syn["queue_on_teleport"])or queue_on_teleport or(p and p["queue_on_teleport"])if P and type(H)=="string"then P(H)end
end)pcall(function()i:Teleport(game["PlaceId"],A)end)else r:Disconnect()pcall(delfile,"VEXORA/hop_pending.txt")Z["spawn"](QT["Report"],"hop","initfail x3 "..(tostring(z)..(" "..tostring(R))))if type(H)=="string"then p["__vxRealTask"]["spawn"](function()pcall(function()(loadstring(H))()end)end)end
end
end)end
QT["LogHop"]("unload before tp",true)pcall(function()if p[v["cl"]]then p[v["cl"]]()end
end)
local H={}for w,D in pairs(QT["_hooks"]or{})do H[w]=D end
H["ix"],H["gd"]=p["__vxRestoreIx"],p["__vxRestoreGuard"]H["ns"]=p["__vxNsOrig"]and function()
local H=p["__vxNsOrig"]H["t"]["invoke"],H["t"]["fire"]=H["invoke"],H["fire"]end
H["uo"]=p["__vxUoOrig"]and function()
local H=p["__vxUoOrig"]for P,r in pairs(H)do if P~="t"then H["t"][P]=r end
end
end
for H,P in pairs(H)do 
local r=pcall(P)table["insert"](B,H..((r and ""or "!")))end
end
local o=0 pcall(function()o=math["floor"]((game:GetService("Stats")):GetTotalMemoryUsageMb())end)
local n=o n=("%d>%d boot=%s"):format(o,n,tostring(shared["__vxMemBoot"]))
local N="inst"pcall(function()if isfile("VEXORA/hop_mode.txt")then N=readfile("VEXORA/hop_mode.txt")end
end)if N=="plain"and p["__vxIsDelta"]then z=nil end
Z["wait"](.5)QT["LogHop"](("teleport -> %s pool=%d unhook=%s mem=%s mode=%s"):format(z and z:sub(1,8)or "any",#((QT["_hopPool"]or{})),table["concat"](B,","),n,N),true)if p["__vxIsDelta"]then p["__vxSess"]=false end
if z then pcall(function()i:TeleportToPlaceInstance(game["PlaceId"],z,A)end)else pcall(function()i:Teleport(game["PlaceId"],A)end)end
end
QT["HopToOtherServer"]=M QT["PistonInStock"]=function()
local H,P=R()
local r=A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")if not((P and(r and((r["Position"]-P["Position"]))["Magnitude"]<=9)))then return nil end
if not QT["_pistonOpenShop"](P)then return nil end
local e,z=QT["_pistonInv"]("Shop")if not((e and(type(z)=="table"and type(z["items"])=="table")))then return nil end
local o={}for H,P in pairs(z["items"])do if type(P)=="table"and tonumber(P["size"])then o[tonumber(P["size"])]=tonumber(P["left"])or 0 end
end
QT["NoteStock"](o)for H,w in ipairs(B(QT["Settings"]["AutoBuyPistonSize"]or "Highest"))do if((o[tonumber(w)]or 0))>0 then return w end
end
return false end
QT["PistonNotify"]=function(H,P,r)end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](1)
local H=QT["Settings"]if H["AutoHopPiston"]then QT["PullStock"]()end
end
end)Z["spawn"](function()Z["wait"](3)
local P,e={},os["clock"]()while QT["Running"]and p[v["sk"]]==F do Z["wait"](1.5)
local z=QT["Settings"]if p[v["sk"]]==F and(((z["AutoBuyPiston"]or z["AutoHopPiston"]))and(not r and not QT["_xferOn"]))then 
local r=z["AutoBuyPistonSize"]or "Highest"
local B,u,n,i,N=R()
local T,d if B and(u and((N==0 or i>25)))then T,d=QT["_pistonPlan"](r,N)else d="ร้านลูกสูบปิด / กำลังย้ายร้าน"end
QT["_pistonWhy"]=T and "ร้านเปิด มีลูกที่เลือก (ยังไม่รู้สต็อก) กำลังไปซื้อหลังจบงาน"or tostring(d)
local function C()
local H=A:GetAttribute("DeliveryState")return H=="ToShop"or H=="ToHome"end
local function x()
local H=os["clock"]()while C()and(QT["Running"]and os["clock"]()-H<180)do Z["wait"](.2)end
end
if T or z["PistonFindOnly"]then x()end
if T and(not z["PistonFindOnly"]and((P[N]or 0))<2)then QT["_pistonTrip"]=true 
local H=A:GetAttribute("DeliveryState")for H=1,3,1 do if not C()then break end
QT["_pistonTrip"]=false x()QT["_pistonTrip"]=true Z["wait"](.3)end
local e=os["clock"]()while((gz or QC))and os["clock"]()-e<12 do Z["wait"](.25)end
local R=A:GetAttribute("DeliveryState")if R=="ToShop"or R=="ToHome"then QT["_pistonTrip"]=false x()QT["_pistonTrip"]=true Z["wait"](.3)end
local B,u,n,i=pcall(o,r)if not B then u,n=false,u end
QT["_pistonTrip"]=false if u then 
local H=z["PistonBuyLimitOn"]and((tonumber(z["PistonBuyLimit"])or 1))or 1 
local P=((tonumber(z["PistonBought"])or 0))+1 
local r=P>=H z["PistonBought"]=r and 0 or P if r then z["AutoHopPiston"],z["AutoBuyPiston"]=false,false QT["_ktPistonDone"]=QT["_ktOn"]end
pcall(IT)if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ลูกสูบ",("ซื้อลูกสูบ %s มม. สำเร็จ (%d/%d)%s"):format(tostring(i),P,H,r and " - กลับไปฟาร์มต่อ"or " - ซื้อต่อ"),6)end
elseif QT["_pistonSoldOut"]==N then if z["AutoHopPiston"]then M("ร้านนี้ไม่มีลูกที่ต้องการ",z["HopEmptiestOnFarm"])Z["wait"](20)end
else P[N]=((P[N]or 0))+1 QT["LogHop"]("piston fail: "..tostring(n))Z["wait"](30)end
elseif z["AutoHopPiston"]then if z["PistonFindOnly"]or(tostring(d)):find("เงินในตัวไม่พอ")then 
local P=nil if B and u then QT["_pistonTrip"]=true 
local H=A:GetAttribute("DeliveryState")if H=="ToShop"or H=="ToHome"then QT["_pistonTrip"]=false x()QT["_pistonTrip"]=true Z["wait"](.3)H=A:GetAttribute("DeliveryState")end
pcall(function()if not((H=="ToShop"or H=="ToHome"))and QT["_driveToPiston"](u)then P=QT["PistonInStock"]()end
QT["_closeGameWindow"]("PistonShopWindow")end)QT["_pistonTrip"]=false end
if P then z["AutoHopPiston"]=false pcall(IT)if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ลูกสูบ",("เจอลูกสูบ %s มม.%s - หยุดย้ายเซิร์ฟ"):format(tostring(P),z["PistonFindOnly"]and ""or(" แต่"..tostring(d))),6)end
Z["spawn"](QT["PistonNotify"],"nocash",P,H[P])elseif P==false or(not B and os["clock"]()-e>=15)then M("เซิร์ฟนี้ไม่มีลูกที่ต้องการ",z["HopEmptiestOnFarm"])Z["wait"](20)else Z["wait"](30)end
elseif(tostring(d)):find("ใส่รถคันนี้ไม่ได้")then z["AutoHopPiston"]=false pcall(IT)if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ลูกสูบ",tostring(d).." - หยุดย้ายเซิร์ฟ",6)end
elseif not B and os["clock"]()-e<15 then else M("ไม่มีลูกสูบที่ต้องการ: "..tostring(d),z["HopEmptiestOnFarm"])Z["wait"](20)end
end
end
end
end)end
do 
local H={}
local P=nil 
local r=""
local function o()if vT and vT["Parent"]then return vT end
vT=(nT and nT:FindFirstChild("Helmet"))or(ZT and(nT and nT:FindFirstChild(ZT["REMOTE"])))or z:FindFirstChild("Helmet")return vT end
local function u()
local H=e:FindFirstChild("HelmetShop")if H then 
local P=H:FindFirstChild("HumanoidRootPart",true)if P and P:IsA("BasePart")then return P["Position"]end
end
local P=e:FindFirstChild("Map")
local r=P and P:FindFirstChild("HelmetShopSpot")if r and r:IsA("BasePart")then return r["Position"]end
return Vector3["new"](-912.281,4,457.472)end
local function n()
local H=A["Character"]if not H then return end
for H,P in ipairs(H:GetChildren())do if P:IsA("Model")and((P:GetAttribute("HelmetName")or P:GetAttribute("IsCustomHelmet")))then pcall(function()P:Destroy()end)end
end
end
local function i(H)
local P=A["Character"]if not P then return false end
local r=P:FindFirstChild("Head")if not r then return false end
n()
local e=pT or z:FindFirstChild("Helmets")if not e then return false end
local R=e:FindFirstChild(H)if not R then for P,r in ipairs(e:GetChildren())do if string["lower"](r["Name"])==string["lower"](tostring(H))then R=r break end
end
end
if not R then return false end
local B=Instance["new"]("Model")B["Name"]=H B:SetAttribute("HelmetName",H)B:SetAttribute("IsCustomHelmet",true)
local o=R:FindFirstChild("Handle")if not o then return false end
local u=o:Clone()for H,P in ipairs(u:GetDescendants())do if P:IsA("ClickDetector")or P:IsA("JointInstance")or P:IsA("Attachment")then P:Destroy()end
end
u["CanCollide"]=false u["Massless"]=true u["CFrame"]=r["CFrame"]u["Parent"]=B 
local i=Instance["new"]("WeldConstraint")i["Part0"]=r i["Part1"]=u i["Parent"]=u for H,P in ipairs(R:GetChildren())do if P:IsA("BasePart")and P["Name"]~="Handle"then 
local H=P:Clone()for H,P in ipairs(H:GetDescendants())do if P:IsA("ClickDetector")or P:IsA("JointInstance")or P:IsA("Attachment")then P:Destroy()end
end
H["CanCollide"]=false H["Massless"]=true 
local r="Base"..(((P["Name"]=="Visor"and "Visor"or "Spoiler")).."C0")
local e=R:GetAttribute(r)if e then H["CFrame"]=u["CFrame"]*e else H["CFrame"]=u["CFrame"]end
H["Parent"]=B 
local z=Instance["new"]("WeldConstraint")z["Part0"]=u z["Part1"]=H z["Parent"]=H end
end
B["Parent"]=P QT["Settings"]["SelectedHelmet"]=H return true end
local function N(H)if not H or H==""then return false,"ไม่ได้ระบุชื่อหมวก"end
local P=A["Character"]
local r=P and P:FindFirstChild("HumanoidRootPart")
local z=P and P:FindFirstChildOfClass("Humanoid")if not P or not r or not z then return false,"ไม่พบตัวละคร"end
local B=o()
local n=iz or(c and c["invoke"])or(p and p[v["ni"]])
local N=u()
local T=((r["Position"]-N))["Magnitude"]
local d=T>20 
local C=r["CFrame"]
local x=r["AssemblyLinearVelocity"]
local M=r["AssemblyAngularVelocity"]
local g=z["SeatPart"]
local F=e["CurrentCamera"]
local Q=F and F["CFrame"]
local X=F and F["CameraType"]if X==Enum["CameraType"]["Scriptable"]then X=Enum["CameraType"]["Custom"]end
local I=nil if d and(B and n)then if F and Q then F["CameraType"]=Enum["CameraType"]["Scriptable"]QT["_camFreezeAt"]=os["clock"]()I=R["RenderStepped"]:Connect(function()if F and Q then F["CFrame"]=Q end
end)end
if g then z:ChangeState(Enum["HumanoidStateType"]["Jumping"])R["Heartbeat"]:Wait()end
r["AssemblyLinearVelocity"]=Vector3["zero"]r["AssemblyAngularVelocity"]=Vector3["zero"]r["CFrame"]=CFrame["new"](N+Vector3["new"](0,1.5,0))for H=1,5,1 do R["Heartbeat"]:Wait()end
end
local L,S,Y=nil,nil,nil if B and n then L,S,Y=pcall(n,B,"Wear",H)end
if d and(B and n)then r["CFrame"]=C r["AssemblyLinearVelocity"]=x or Vector3["zero"]r["AssemblyAngularVelocity"]=M or Vector3["zero"]if I then pcall(function()I:Disconnect()end)end
if F and X then pcall(function()F["CameraType"]=X end)end
if g and(g["Parent"]and g:IsA("VehicleSeat"))then Z["defer"](function()Z["wait"](.05)pcall(function()g:Sit(z)end)end)end
end
local J=tostring(Y or S or "")
local V=(not L)or(S==false)or(J:find("ต้องอยู่ที่ร้านหมวก")~=nil)if not V then QT["Settings"]["SelectedHelmet"]=H return true,S or "สวมหมวกสำเร็จ"end
local j=i(H)if j then QT["Settings"]["SelectedHelmet"]=H return true,"สวมใส่สำเร็จ (Direct Mode)"end
return false,J~=""and J or "สวมหมวกไม่สำเร็จ"end
QT["WearHelmet"]=N 
local function T()n()
local H=A["Character"]
local P=H and H:FindFirstChild("HumanoidRootPart")
local r=H and H:FindFirstChildOfClass("Humanoid")
local z=o()
local B=iz or(c and c["invoke"])or(p and p[v["ni"]])if not z or not B or not H or not P or not r then return true,"ถอดหมวกเรียบร้อย"end
local i=u()
local N=((P["Position"]-i))["Magnitude"]
local T=N>20 
local d=P["CFrame"]
local C=P["AssemblyLinearVelocity"]
local x=P["AssemblyAngularVelocity"]
local M=r["SeatPart"]
local g=e["CurrentCamera"]
local F=g and g["CFrame"]
local Q=g and g["CameraType"]if Q==Enum["CameraType"]["Scriptable"]then Q=Enum["CameraType"]["Custom"]end
local X=nil if T then if g and F then g["CameraType"]=Enum["CameraType"]["Scriptable"]QT["_camFreezeAt"]=os["clock"]()X=R["RenderStepped"]:Connect(function()if g and F then g["CFrame"]=F end
end)end
if M then r:ChangeState(Enum["HumanoidStateType"]["Jumping"])R["Heartbeat"]:Wait()end
P["AssemblyLinearVelocity"]=Vector3["zero"]P["AssemblyAngularVelocity"]=Vector3["zero"]P["CFrame"]=CFrame["new"](i+Vector3["new"](0,1.5,0))for H=1,5,1 do R["Heartbeat"]:Wait()end
end
local I,L,S=pcall(B,z,"Remove")if T then P["CFrame"]=d P["AssemblyLinearVelocity"]=C or Vector3["zero"]P["AssemblyAngularVelocity"]=x or Vector3["zero"]if X then pcall(function()X:Disconnect()end)end
if g and Q then pcall(function()g["CameraType"]=Q end)end
if M and(M["Parent"]and M:IsA("VehicleSeat"))then Z["defer"](function()Z["wait"](.05)pcall(function()M:Sit(r)end)end)end
end
if I and L~=false then return true,L or "ถอดหมวกสำเร็จ"end
return true,"ถอดหมวกเรียบร้อย"end
QT["RemoveHelmet"]=T 
local function d()
local H=o()
local P=iz or(c and c["invoke"])or(p and p[v["ni"]])if H and P then pcall(P,H,"Visor")end
local r=A["Character"]if r then for H,P in ipairs(r:GetChildren())do if P:IsA("Model")and((P:GetAttribute("HelmetName")or P:GetAttribute("IsCustomHelmet")))then 
local H=P:FindFirstChild("Visor",true)if H and H:IsA("BasePart")then 
local P=H:GetAttribute("VisorOpen")or false H:SetAttribute("VisorOpen",not P)if not P then H["CFrame"]=H["CFrame"]*CFrame["Angles"](math["rad"](40),0,0)else H["CFrame"]=H["CFrame"]*CFrame["Angles"](-math["rad"](40),0,0)end
end
end
end
end
return true end
QT["ToggleHelmetVisor"]=d 
local function C()
local H=A["Character"]if H then for H,P in ipairs(H:GetChildren())do if P:IsA("Model")and P:GetAttribute("HelmetName")then 
local H=P:GetAttribute("HelmetName")
local r=ZT and(ZT["info"]and ZT["info"](H))return H,(r and r["label"])or H end
end
end
return nil,"ไม่ได้ใส่หมวก"end
QT["GetCurrentHelmet"]=C 
local function x()
local H={}
local P={}
local r={}
local function e(e,z)if not P[e]then table["insert"](H,e)P[e]=z r[z]=e end
end
if ZT and type(ZT["FULL"])=="table"then for H,P in ipairs(ZT["FULL"])do 
local r=(P["label"]and(P["label"].." (Full)"))or P["name"]e(r,P["name"])end
end
if ZT and(type(ZT["INDEX_SHELLS"])=="table"and type(ZT["INDEX_VISORS"])=="table")then for H,P in ipairs(ZT["INDEX_SHELLS"])do 
local r=P["key"]or P["label"]or "White"
local z=P["label"]or r for H,P in ipairs(ZT["INDEX_VISORS"])do 
local R=P["n"]or 1 
local B=P["label"]or tostring(R)
local o=(ZT["indexName"]and ZT["indexName"](r,R))or(r..("_"..tostring(R)))
local u=string["format"]("หมวกครึ่งใบ: %s (ชิลด์ %s)",z,B)e(u,o)end
end
end
local R=pT or z:FindFirstChild("Helmets")if R then for H,P in ipairs(R:GetChildren())do if not r[P["Name"]]then e("หมวก: "..P["Name"],P["Name"])end
end
end
if#H==0 then e("Full_Black (ดำเต็มใบ)","Full_Black")e("Full_White (ขาวเต็มใบ)","Full_White")e("Index_White_1 (ครึ่งใบขาว)","Index_White_1")end
return H,P,r end
QT["GetAllHelmetOptions"]=x 
local function g(P,r)if not P or not P:IsA("ViewportFrame")then return nil end
if r==nil then return nil end
P:ClearAllChildren()
local e=pT or z:FindFirstChild("Helmets")if not e then return nil end
local R=e:FindFirstChild(r)if not R then for H,P in ipairs(e:GetChildren())do if string["lower"](P["Name"])==string["lower"](tostring(r))then R=P break end
end
end
if not R or not R:FindFirstChild("Handle")then return nil end
local o=R["Handle"]:Clone()for H,P in ipairs(o:GetDescendants())do if P:IsA("ClickDetector")or P:IsA("JointInstance")or P:IsA("Attachment")then P:Destroy()end
end
o["CFrame"]=CFrame["new"](0,0,0)for H,r in ipairs(o:GetChildren())do if r:IsA("BasePart")then 
local H="Base"..(((r["Name"]=="Visor"and "Visor"or "Spoiler")).."C0")
local e=R:GetAttribute(H)if e then r["CFrame"]=e end
r["Parent"]=P end
end
o["Parent"]=P 
local u=Instance["new"]("Camera")u["FieldOfView"]=38 u["Parent"]=P P["CurrentCamera"]=u P["BackgroundTransparency"]=1 P["LightDirection"]=Vector3["new"](-0.6,-1,-0.8)P["Ambient"]=Color3["fromRGB"](180,180,190)P["LightColor"]=Color3["fromRGB"](255,250,240)
local n=R:GetAttribute("BaseHandleSize")or o["Size"]
local i=((n and n["Magnitude"]or 3))*1.25 
local N=((n and n["Y"]or 1.2))*.18 
local T={["Frame"]=P,["Camera"]=u,["Distance"]=i,["Height"]=N,["Angle"]=0,["Dragging"]=false,["LastPos"]=nil}
local function d()
local H=T["Angle"]-2.6 
local P=math["sin"](H)*T["Distance"]
local r=T["Height"]+T["Distance"]*.18 
local e=math["cos"](H)*T["Distance"]T["Camera"]["CFrame"]=CFrame["lookAt"](Vector3["new"](P,r,e),Vector3["new"](0,T["Height"]*.4,0))end
d()P["InputBegan"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then T["Dragging"]=true T["LastPos"]=H["Position"]end
end)P["InputChanged"]:Connect(function(H)if T["Dragging"]and((H["UserInputType"]==Enum["UserInputType"]["MouseMovement"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]))then 
local P=H["Position"]["X"]-((T["LastPos"]and T["LastPos"]["X"]or H["Position"]["X"]))T["LastPos"]=H["Position"]T["Angle"]=T["Angle"]-(P*.015)d()end
end)B["InputEnded"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then T["Dragging"]=false end
end)T["ApplyCam"]=d H[P]=T return T end
QT["SetupHelmetViewportRig"]=g Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do 
local P=R["RenderStepped"]:Wait()for r,e in pairs(H)do if r and(r["Parent"]and r["Visible"])then if not e["Dragging"]and e["Camera"]then e["Angle"]=((e["Angle"]or 0))+P*.75 if e["ApplyCam"]then e["ApplyCam"]()end
end
else H[r]=nil end
end
end
end)
local function Q()if P and(P["Gui"]and P["Gui"]["Parent"])then return P end
P=nil 
local H=f 
local e="HelmetPreviewHUD"for H,w in ipairs({M;
f})do 
local D=w:FindFirstChild(e)if D then D:Destroy()end
end
zT(e)
local z=Instance["new"]("ScreenGui")z["Name"]=e z["ResetOnSpawn"]=false z["ZIndexBehavior"]=Enum["ZIndexBehavior"]["Sibling"]z["DisplayOrder"]=100 
local R=Instance["new"]("Frame")R["Name"]="MainCard"R["Size"]=UDim2["new"](0,260,0,310)R["Position"]=UDim2["new"](1,-280,.5,-155)R["BackgroundColor3"]=Color3["fromRGB"](18,19,24)R["BorderSizePixel"]=0 R["Active"]=true R["ClipsDescendants"]=true R["Parent"]=z 
local o=Instance["new"]("UICorner")o["CornerRadius"]=UDim["new"](0,14)o["Parent"]=R 
local u=Instance["new"]("UIStroke")u["Color"]=Color3["fromRGB"](55,60,75)u["Thickness"]=1.2 u["Parent"]=R 
local n=Instance["new"]("Frame")n["Name"]="TopBar"n["Size"]=UDim2["new"](1,0,0,36)n["BackgroundColor3"]=Color3["fromRGB"](25,27,35)n["BorderSizePixel"]=0 n["Parent"]=R 
local i=Instance["new"]("UICorner")i["CornerRadius"]=UDim["new"](0,14)i["Parent"]=n 
local C=Instance["new"]("TextLabel")C["Text"]="🪖 3D Helmet Preview"C["Font"]=Enum["Font"]["BuilderSansBold"]C["TextSize"]=14 C["TextColor3"]=Color3["fromRGB"](240,240,245)C["Size"]=UDim2["new"](1,-60,1,0)C["Position"]=UDim2["new"](0,12,0,0)C["BackgroundTransparency"]=1 C["TextXAlignment"]=Enum["TextXAlignment"]["Left"]C["Parent"]=n 
local A=Instance["new"]("TextButton")A["Text"]="✕"A["Font"]=Enum["Font"]["BuilderSansBold"]A["TextSize"]=14 A["TextColor3"]=Color3["fromRGB"](180,180,190)A["Size"]=UDim2["new"](0,26,0,26)A["Position"]=UDim2["new"](1,-30,.5,-13)A["BackgroundColor3"]=Color3["fromRGB"](38,40,52)A["BorderSizePixel"]=0 A["AutoButtonColor"]=true 
local x=Instance["new"]("UICorner")x["CornerRadius"]=UDim["new"](0,6)x["Parent"]=A A["Parent"]=n A["MouseButton1Click"]:Connect(function()z["Enabled"]=false QT["Settings"]["FloatingHelmetPreview"]=false end)
local p=false 
local v,g n["InputBegan"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then p=true v=H["Position"]g=R["Position"]end
end)B["InputChanged"]:Connect(function(H)if p and((H["UserInputType"]==Enum["UserInputType"]["MouseMovement"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]))then 
local P=H["Position"]-v R["Position"]=UDim2["new"](g["X"]["Scale"],g["X"]["Offset"]+P["X"],g["Y"]["Scale"],g["Y"]["Offset"]+P["Y"])end
end)B["InputEnded"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseButton1"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then p=false end
end)
local F=Instance["new"]("ViewportFrame")F["Name"]="HelmetViewport"F["Size"]=UDim2["new"](1,-16,0,175)F["Position"]=UDim2["new"](0,8,0,42)F["BackgroundColor3"]=Color3["fromRGB"](12,13,17)F["BorderSizePixel"]=0 
local Q=Instance["new"]("UICorner")Q["CornerRadius"]=UDim["new"](0,10)Q["Parent"]=F 
local X=Instance["new"]("UIStroke")X["Color"]=Color3["fromRGB"](40,44,56)X["Thickness"]=1 X["Parent"]=F F["Parent"]=R 
local I=Instance["new"]("TextLabel")I["Name"]="HelmetNameLbl"I["Text"]="เลือกหมวกเพื่อดูตัวอย่าง"I["Font"]=Enum["Font"]["BuilderSansMedium"]I["TextSize"]=12 I["TextColor3"]=Color3["fromRGB"](200,205,220)I["Size"]=UDim2["new"](1,-16,0,20)I["Position"]=UDim2["new"](0,8,0,222)I["BackgroundTransparency"]=1 I["TextTruncate"]=Enum["TextTruncate"]["AtEnd"]I["Parent"]=R 
local L=Instance["new"]("Frame")L["Size"]=UDim2["new"](1,-16,0,32)L["Position"]=UDim2["new"](0,8,1,-40)L["BackgroundTransparency"]=1 L["Parent"]=R 
local S=Instance["new"]("UIListLayout")S["FillDirection"]=Enum["FillDirection"]["Horizontal"]S["HorizontalAlignment"]=Enum["HorizontalAlignment"]["Center"]S["Padding"]=UDim["new"](0,6)S["Parent"]=L 
local function Y(H,P,r)
local e=Instance["new"]("TextButton")e["Text"]=H e["Font"]=Enum["Font"]["BuilderSansMedium"]e["TextSize"]=12 e["TextColor3"]=Color3["fromRGB"](255,255,255)e["BackgroundColor3"]=P e["BorderSizePixel"]=0 e["Size"]=UDim2["new"](.31,0,1,0)
local z=Instance["new"]("UICorner")z["CornerRadius"]=UDim["new"](0,7)z["Parent"]=e e["MouseButton1Click"]:Connect(r)e["Parent"]=L return e end
Y("สวมหมวก",Color3["fromRGB"](45,140,75),function()if r~=""then I["Text"]="⏳ กำลังสวมหมวก..."Z["spawn"](function()
local H,P=N(r)if H then I["Text"]=y["tr"]("✅ สวม: ")..r else I["Text"]="❌ "..tostring(P or "ล้มเหลว")end
end)end
end)Y("ชิลด์หน้า",Color3["fromRGB"](48,85,160),function()d()end)Y("ถอดหมวก",Color3["fromRGB"](150,50,50),function()I["Text"]="⏳ กำลังถอดหมวก..."Z["spawn"](function()
local H,P=T()if H then I["Text"]="ถอดหมวกแล้ว"else I["Text"]="❌ "..tostring(P or "ล้มเหลว")end
end)end)z["Parent"]=H P={["Gui"]=z;
["Card"]=R,["Viewport"]=F,["NameLabel"]=I,["Rig"]=nil}return P end
QT["CreateFloatingHelmetPreviewWindow"]=Q 
local function X(H,e)r=H or ""if P and P["Viewport"]then P["Rig"]=g(P["Viewport"],H)if P["NameLabel"]then P["NameLabel"]["Text"]=e or H or "หมวกกันน็อก"end
end
if QT["TabHelmetViewport"]then QT["TabHelmetRig"]=g(QT["TabHelmetViewport"],H)end
end
QT["UpdateAllHelmetPreviews"]=X end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do 
local H=os["clock"]()if gz and(H-Fz)>15 then gz=false end
if MC and(H-ZC)>8 then MC=false end
if QC and(H-wC)>15 then QC=false end
Z["wait"](5)end
end)do 
local H,P,r=120,180,45 
local z,R=0,0 table["insert"](QT["Connections"],(game:GetService("RunService"))["Heartbeat"]:Connect(function()z=z+1 end))
local B="?"pcall(function()B=tostring((identifyexecutor and identifyexecutor())or(getexecutorname and getexecutorname())or "?")end)
local o,n,i,N,T,d=os["clock"](),nil,nil,nil,os["clock"](),0 
local function C()
local H=A:FindFirstChild("PlayerGui")
local P=H and H:FindFirstChild("FarmCheck")
local r=P and P:FindFirstChild("Frame")return P~=nil and(P["Enabled"]and(r~=nil and r["Visible"]))end
local function x()
local H="?"pcall(function()
local P=A["Character"]
local r=P and P:FindFirstChildOfClass("Humanoid")
local z=P and P:FindFirstChild("HumanoidRootPart")
local R for H,P in ipairs(e:FindFirstChild("SpawnedVehicles")and e["SpawnedVehicles"]:GetChildren()or{})do if P:GetAttribute("OwnerUserId")==A["UserId"]then R=P break end
end
local B=r and r["SeatPart"]
local o=0 if R then for H,P in ipairs(R:GetDescendants())do if P:IsA("Seat")or P:IsA("VehicleSeat")then if P["Occupant"]then o+=1 end
end
end
end
local u=R and(R:GetPivot())["Position"]
local n="-"pcall(function()
local H=A:GetAttribute("DeliveryState")
local P=h and h["decode"](A:GetAttribute("DeliveryJob"))if z and(P and((H=="ToShop"or H=="ToHome")))then 
local r,e=h["target"](H,P)if typeof(r)~="Vector3"and e then r=Vector3["new"](e["x"],e["y"]or 0,e["z"])end
if typeof(r)=="Vector3"then n=tostring(math["floor"](((Vector3["new"](r["X"],0,r["Z"])-Vector3["new"](z["Position"]["X"],0,z["Position"]["Z"])))["Magnitude"]))end
end
end)H=(("seat=%s veh=%s vd=%s occ=%d cd=%d hp=%s job=%s dt="..n)):format(B and((R and(B:IsDescendantOf(R)and "mine")or "other"))or "no",R and(tostring(R:GetAttribute("VehicleId")or R["Name"])):sub(1,14)or "none",((u and z))and tostring(math["floor"](((u-z["Position"]))["Magnitude"]))or "-",o,math["max"](0,math["floor"](((A:GetAttribute("DeliveryCooldownEnd")or 0))-e:GetServerTimeNow())),r and tostring(math["floor"](r["Health"]))or "-",tostring(A:GetAttribute("Job")))end)return H end
local function M(H)return(("st=%s f=%s%s%s pt=%d fc=%d tp=%d dw=%d ao=%d cash=%s fps=%d beat=%ds prog=%ds gen=%s "..(x().." e=%s"))):format(tostring(A:GetAttribute("DeliveryState")),QT["Settings"]["AutoGrabFarm"]and "G"or "-",QT["Settings"]["AutoFoodDelivery"]and "F"or "-",QT["Settings"]["AutoGrabRide"]and "R"or "-",QT["_pistonTrip"]and 1 or 0,C()and 1 or 0,gz and 1 or 0,QC and 1 or 0,MC and 1 or 0,tostring(A:GetAttribute("Cash")),R,math["floor"](H-((QT["_farmBeat"]or H))),math["floor"](H-T),tostring(QT["_farmGen"]),(tostring(QT["_lastErr"]or "-")):sub(1,60))end
local function g(H)end
QT["_stallBeacon"]=g Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](5)
local e=os["clock"]()R,z=math["floor"](z/5+.5),0 
local u=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]
local x,p=A:GetAttribute("DeliveryState"),A:GetAttribute("Cash")
local v=A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")
local F=v and v["Position"]if x~=n or p~=i or(F and((not N or((F-N))["Magnitude"]>25)))or not u or gz or QT["ServicePause"]then T=e n,i=x,p if F then N=F end
end
if u then pcall(function()
local H="VEXORA/stop_log.txt"if not isfolder("VEXORA")then makefolder("VEXORA")end
writefile(H,(((isfile(H)and readfile(H)or "")):sub(-30000))..(os["date"]("%m-%d %X ")..(M(e).."\n")))end)end
local Q=e-((QT["_farmBeat"]or 0))<15 
local X if not Q then X=r elseif x==nil or x=="Searching"or x=="Idle"then X=P else X=H end
if u and(e-T>X and e-d>X)then d=e QT["_stalls"]=((QT["_stalls"]or 0))+1 
local H=QT["_pistonTrip"]and "pistonTrip"or C()and "farmcheck"or(not Q)and "worker_hung"or QC and "delivery_stuck"or "no_progress"
local P=("stall:%s T=%s | %s ex=%s up=%dm ab=%s sp=%s"):format(H,(QT["_bcText"]()):sub(1,200),M(e),B,math["floor"](((e-o))/60),tostring(QT["_driveAbort"]),tostring(QT["ServicePause"]))..((function()
local H=QT["_drvT"]if not H then return " drv=-"end
return (" drv=%.0f/%.0f/%.0f/c%.0f/r%.0f/n%d/tc%s"):format(e-H[1],H[2],H[3],H[4],H[5],H[6],tostring(H[7]))end))()pcall(function()
local H="VEXORA/stop_log.txt"writefile(H,(((isfile(H)and readfile(H)or "")):sub(-30000))..(os["date"]("%m-%d %X ")..("!!! "..(P.."\n"))))end)Z["spawn"](g,P)QT["_pistonTrip"]=false if QT["ParkHold"]then QT["ParkHold"]["cf"],QT["ParkHold"]["veh"]=nil,nil end
QT["_arrivedStop"]=true gz,MC,QC=false,false,false LC=false 
local r=A:GetAttribute("DeliveryJob")if((x=="ToShop"or x=="ToHome"))and r then if QT["_stallJob"]==r then QT["_stallJob"]=nil if QT["FarmTrap"]then QT["FarmTrap"]("cancel:watchdog-stall","st="..tostring(A:GetAttribute("DeliveryState")))end
local H,r,e=pcall(iz,NT,"Cancel",nil)P=P..(" -> cancel %s %s"):format(tostring(H and r),tostring(H and e or r))Z["spawn"](g,"stall:cancel "..P:sub(7,150))Z["wait"](1)else QT["_stallJob"]=r end
end
if x=="Offer"then pcall(iz,NT,"Skip",nil)Z["wait"](1)if A:GetAttribute("DeliveryState")=="Offer"then pcall(iz,NT,"Stop",nil)Z["wait"](1)pcall(iz,NT,"Start",A:GetAttribute("DeliveryMode")or "grab")end
elseif x=="Searching"or x==nil then pcall(iz,NT,"Stop",nil)Z["wait"](.5)pcall(iz,NT,"Start",A:GetAttribute("DeliveryMode")or "grab")end
QT["_fcBusy"],QT["_fcSolved"],QT["_fcLastTry"]=nil,nil,0 if C()and(QT["_fcHandler"]and QT["_fcLast"])then Z["spawn"](QT["_fcHandler"],"Show",QT["_fcLast"])end
Z["spawn"](QT["_farmWorker"])T=e end
end
end)end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do 
local H=QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoGrabRide"]or QT["Settings"]["AutoFoodDelivery"]if H then kz()
local H=A["Character"]
local P=H and H:FindFirstChildOfClass("Humanoid")
local r=H and H:FindFirstChild("HumanoidRootPart")if P and r then P:SetStateEnabled(Enum["HumanoidStateType"]["Ragdoll"],false)P:SetStateEnabled(Enum["HumanoidStateType"]["FallingDown"],false)P["PlatformStand"]=false pcall(function()if Ragdoll and Ragdoll["disable"]then Ragdoll["disable"](H)end
end)
local z=A:GetAttribute("DeliveryState")
local R=(z~=nil and(z~="Off"and(z~="Searching"and z~="Selecting")))if r["Position"]["Y"]<-5 and(not R and not gz)then 
local P=nil if t and t["nearest"]then 
local H=t["nearest"](r["Position"])if H then 
local e=H["X"]if math["abs"](e)<10 then e=(r["Position"]["X"]>=0 and 22 or-22)end
P=Vector3["new"](e,10,H["Y"])end
end
if not P then P=Vector3["new"](120,6,-128)end
local z=RaycastParams["new"]()z["FilterType"]=Enum["RaycastFilterType"]["Exclude"]z["FilterDescendantsInstances"]={H}z["IgnoreWater"]=true 
local R=e:Raycast(Vector3["new"](P["X"],50,P["Z"]),Vector3["new"](0,-60,0),z)
local B=(R and R["Position"]["Y"]+3.5)or 6 r["CFrame"]=CFrame["new"](P["X"],B,P["Z"])r["AssemblyLinearVelocity"]=Vector3["zero"]r["AssemblyAngularVelocity"]=Vector3["zero"]
local o=H:FindFirstChild("UpperTorso")or H:FindFirstChild("Torso")
local u=H:FindFirstChild("LowerTorso")if o then o["CanCollide"]=true end
if u then u["CanCollide"]=true end
r["CanCollide"]=true end
local B=JT()or VT(false)
local o=B and((B:FindFirstChild("Chassis")or B["PrimaryPart"]))
local u=o or r if u and(not gz and(not R and u["Position"]["Y"]>16))then 
local P=RaycastParams["new"]()P["FilterType"]=Enum["RaycastFilterType"]["Exclude"]
local z={H}
local R=e:FindFirstChild("SpawnedVehicles")if R then table["insert"](z,R)elseif B then table["insert"](z,B)end
P["FilterDescendantsInstances"]=z P["IgnoreWater"]=true 
local n=e:Raycast(u["Position"]+Vector3["new"](0,2,0),Vector3["new"](0,-12,0),P)if n and(n["Instance"]and Wz(n["Instance"]))then if t and t["nearest"]then 
local H=t["nearest"](u["Position"])if H then 
local z=H["X"]
local R=H["Y"]if math["abs"](z)<10 then z=(u["Position"]["X"]>=0 and 18 or-18)end
local n=e:Raycast(Vector3["new"](z,25,R),Vector3["new"](0,-35,0),P)
local i=(n and n["Position"]["Y"]+2)or 2.5 
local N=CFrame["new"](z,i,R)if B and B["Parent"]then B:PivotTo(N)if o then o["AssemblyLinearVelocity"]=Vector3["zero"]o["AssemblyAngularVelocity"]=Vector3["zero"]end
elseif r then r["CFrame"]=N r["AssemblyLinearVelocity"]=Vector3["zero"]end
end
end
end
end
if not P["Sit"]and(not gz and not R)then HC()end
end
end
Z["wait"](.5)end
end)
local function lC()
local P=false if n then pcall(function()n:CaptureController()n:ClickButton2(Vector2["new"](0,0))P=true end)end
local r=H("VirtualInputManager")if r then pcall(function()r:SendMouseButtonEvent(10,10,0,true,game,1)Z["wait"](.04)r:SendMouseButtonEvent(10,10,0,false,game,1)P=true end)end
if not P then pcall(function()
local H=e["CurrentCamera"]if H then H["CFrame"]=H["CFrame"]*CFrame["Angles"](0,.001,0)Z["wait"](.04)H["CFrame"]=H["CFrame"]*CFrame["Angles"](0,-0.001,0)end
end)end
end
table["insert"](QT["Connections"],A["Idled"]:Connect(function()if QT["Settings"]["AntiAfk"]and(QT["Running"]and p[v["sk"]]==F)then lC()end
end))if typeof(getconnections)=="function"and not p["__vxIsDelta"]then pcall(function()
local H={}for P,r in ipairs(getconnections(A["Idled"]))do if typeof(r["Disable"])=="function"then r:Disable()table["insert"](H,r)end
end
QT["_hooks"]=QT["_hooks"]or{}QT["_hooks"]["idl"]=function()for H,w in ipairs(H)do pcall(function()w:Enable()end)end
end
end)end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](180+math["random"]()*40)if QT["Settings"]["AntiAfk"]and QT["Running"]then lC()end
end
end)do 
local H=false 
local P=0 
local r=6 
local function e(e)if H then return end
if not QT["Running"]or not QT["Settings"]["AutoRejoin"]then return end
if p[v["sk"]]~=F then return end
if QT["_hopAt"]and os["clock"]()-QT["_hopAt"]<45 then return end
H=true Z["spawn"](function()pcall(function()
local H=QT["Window"]if H and H["Notify"]then H:Notify({["Title"]="Auto Rejoin",["Text"]=y["tr"]("ตรวจพบการหลุด (")..(tostring(e or "Disconnect")..y["pick"](") กำลังรีจอยเข้าเซิร์ฟเดิม...",") rejoining the same server...")),["Icon"]="refresh-cw";
["Duration"]=6})end
end)pcall(function()
local H=T:FindFirstChild("RobloxPromptGui")and T["RobloxPromptGui"]:FindFirstChild("promptOverlay")
local P=H and H:FindFirstChild("ErrorPrompt")if P then 
local H=P:FindFirstChild("MessageArea")
local r=H and H:FindFirstChild("ErrorFrame")
local z=r and r:FindFirstChild("ErrorMessage")if z and z:IsA("TextLabel")then z["Text"]=y["tr"]("⚡ [VEXORA] หลุดการเชื่อมต่อ (")..(tostring(e or "Disconnect")..y["pick"](")\nกำลังทำการ Rejoin เข้าเซิร์ฟเวอร์เดิมอัตโนมัติ...",")\nAuto-rejoining the same server..."))end
end
end)Z["wait"](1.5)
local H=((d and d~=0))and d or game["PlaceId"]
local z=((C and#C>0))and C or game["JobId"]while QT["Running"]and p[v["sk"]]==F do P=P+1 pcall(function()
local H=(syn and syn["queue_on_teleport"])or(fluxus and fluxus["queue_on_teleport"])or queue_on_teleport or(p and p["queue_on_teleport"])
local P=p["VEXORA_REEXEC"]or p["_VEXORAScriptLoader"]if H and(type(P)=="string"and#P>0)then H(P)end
end)pcall(function()
local H=T:FindFirstChild("RobloxPromptGui")and T["RobloxPromptGui"]:FindFirstChild("promptOverlay")
local P=H and H:FindFirstChild("ErrorPrompt")if P then for H,P in ipairs(P:GetDescendants())do if P:IsA("GuiButton")then 
local H=string["lower"](P["Text"]or "")if H:find("reconnect")or H:find("ลองอีกครั้ง")or(P["Name"]:lower()):find("reconnect")then if typeof(firesignal)=="function"and P["MouseButton1Click"]then firesignal(P["MouseButton1Click"])elseif typeof(firesignal)=="function"and P["Activated"]then firesignal(P["Activated"])end
end
end
end
end
end)
local R=""pcall(function()R=(game:GetService("GuiService")):GetErrorMessage()or ""end)QT["LogHop"]("disconnect rejoin #"..(tostring(P)..(" "..(tostring(e)..(" msg="..R:sub(1,160))))),true)if z and(#z>0 and P<=r)then pcall(function()i:TeleportToPlaceInstance(H,z,A)end)else pcall(function()i:Teleport(H,A)end)end
Z["wait"](4)end
end)end
QT["RejoinServer"]=function()e("Manual Rejoin")end
table["insert"](QT["Connections"],i["TeleportInitFailed"]:Connect(function(e,z,R)
local function B()pcall(function()
local H=(syn and syn["queue_on_teleport"])or queue_on_teleport or(p and p["queue_on_teleport"])
local P=p["VEXORA_REEXEC"]or p["_VEXORAScriptLoader"]if H and(type(P)=="string"and#P>0)then H(P)end
end)end
if QT["_hopAt"]and(os["clock"]()-QT["_hopAt"]<60 and e==A)then QT["_hopFails"]=((QT["_hopFails"]or 0))+1 if QT["_hopFails"]>4 then if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"ย้ายเซิร์ฟ","ย้ายไม่สำเร็จ: "..tostring(R),4)end
return end
Z["wait"](2)QT["_hopAt"]=os["clock"]()
local H=QT["_hopPool"]or{}
local P=((QT["_hopFails"]<=2 and#H>0))and H[math["random"](1,#H)]or nil QT["LogHop"]("teleport failed ("..(tostring(z)..") -> retry"),true)Z["spawn"](QT["Report"],"hop",("initfail #%d %s %s"):format(QT["_hopFails"],tostring(z),tostring(R)))B()pcall(function()if P then i:TeleportToPlaceInstance(game["PlaceId"],P,A)else i:Teleport(game["PlaceId"],A)end
end)return end
if H then if z==Enum["TeleportResult"]["GameEnded"]or z==Enum["TeleportResult"]["GameFull"]or z==Enum["TeleportResult"]["Unauthorized"]then P=math["max"](P,r+1)end
Z["wait"](1.5)
local H=((d and d~=0))and d or game["PlaceId"]B()pcall(function()i:Teleport(H,A)end)end
end))pcall(function()table["insert"](QT["Connections"],N["ErrorMessageChanged"]:Connect(function(H)if QT["Settings"]["AutoRejoin"]and(H and#H>0)then e("GuiService: "..tostring(H))end
end))end)pcall(function()
local H=T:FindFirstChild("RobloxPromptGui")and T["RobloxPromptGui"]:FindFirstChild("promptOverlay")if H then 
local function P(H)if QT["Settings"]["AutoRejoin"]and(H and H["Name"]=="ErrorPrompt")then e("CoreGui ErrorPrompt")end
end
table["insert"](QT["Connections"],H["ChildAdded"]:Connect(P))if H:FindFirstChild("ErrorPrompt")then P(H:FindFirstChild("ErrorPrompt"))end
end
end)Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](2)if QT["Settings"]["AutoRejoin"]and not H then pcall(function()
local H=N:GetErrorCode()if H and(H~=Enum["ConnectionError"]["OK"]and H~=0)then e("ConnectionError: "..tostring(H))return end
local P=T:FindFirstChild("RobloxPromptGui")and T["RobloxPromptGui"]:FindFirstChild("promptOverlay")if P and P:FindFirstChild("ErrorPrompt")then e("Watchdog ErrorPrompt")return end
end)end
end
end)end
do 
local function H(H,P)if not H or not H:IsA("Model")then return end
local r=H:FindFirstChildOfClass("Humanoid")if r then pcall(function()if P then r["DisplayDistanceType"]=Enum["HumanoidDisplayDistanceType"]["None"]else r["DisplayDistanceType"]=Enum["HumanoidDisplayDistanceType"]["Viewer"]end
end)end
for H,r in ipairs(H:GetDescendants())do if r:IsA("BillboardGui")and r["Name"]~="VEXORA_ESP_BB"then if P then if r:GetAttribute("_OrigEnabled")==nil then r:SetAttribute("_OrigEnabled",r["Enabled"])end
r["Enabled"]=false else 
local H=r:GetAttribute("_OrigEnabled")r["Enabled"]=(H~=nil and H)or true r:SetAttribute("_OrigEnabled",nil)end
end
end
local e=H:FindFirstChild("Nametag",true)if e and e:IsA("BillboardGui")then 
local H=false for P,r in pairs({["PlayerName"]=QT["Settings"]["SpoofName"]or "",["Rank"]=QT["Settings"]["SpoofRank"]or ""})do 
local z=e:FindFirstChild(P,true)if z and z:IsA("TextLabel")then 
local P=z:GetAttribute("_OrigText")if r~=""then H=true if P==nil then z:SetAttribute("_OrigText",z["Text"])end
if z["Text"]~=r then z["Text"]=r end
elseif P~=nil then z["Text"]=P z:SetAttribute("_OrigText",nil)end
end
end
if H then e["Enabled"]=true end
end
end
local function P(P)P=(P~=nil and P)or(QT["Settings"]["HideNames"]==true)if A["Character"]then H(A["Character"],P)end
local r=A:FindFirstChild("PlayerGui")if r and A["Character"]then if QT["_pgBBRoot"]~=r then QT["_pgBBRoot"],QT["_pgBB"]=r,setmetatable({},{["__mode"]="k"})for H,P in ipairs(r:GetDescendants())do if P:IsA("BillboardGui")then QT["_pgBB"][P]=true end
end
table["insert"](QT["Connections"],r["DescendantAdded"]:Connect(function(H)if H:IsA("BillboardGui")and QT["_pgBB"]then QT["_pgBB"][H]=true end
end))end
for H in pairs(QT["_pgBB"])do if H["Parent"]and H["Name"]~="VEXORA_ESP_BB"then 
local r=H["Adornee"]if r and r:IsDescendantOf(A["Character"])then if P then if H:GetAttribute("_OrigEnabled")==nil then H:SetAttribute("_OrigEnabled",H["Enabled"])end
H["Enabled"]=false else 
local P=H:GetAttribute("_OrigEnabled")H["Enabled"]=(P~=nil and P)or true H:SetAttribute("_OrigEnabled",nil)end
end
end
end
end
end
QT["UpdateNameTagsVisibility"]=P table["insert"](QT["Connections"],e["DescendantAdded"]:Connect(function(H)if not QT["Settings"]["HideNames"]then return end
local P=A["Character"]if not P then return end
if H:IsA("BillboardGui")and(H["Name"]~="VEXORA_ESP_BB"and H:IsDescendantOf(P))then if H:GetAttribute("_OrigEnabled")==nil then H:SetAttribute("_OrigEnabled",H["Enabled"])end
H["Enabled"]=false elseif H:IsA("Humanoid")and H["Parent"]==P then pcall(function()H["DisplayDistanceType"]=Enum["HumanoidDisplayDistanceType"]["None"]end)end
end))table["insert"](QT["Connections"],A["CharacterAdded"]:Connect(function(P)if QT["Settings"]["HideNames"]then Z["wait"](.2)H(P,true)end
end))Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](2.5)if QT["Settings"]["HideNames"]then pcall(P,true)end
end
end)if QT["Settings"]["HideNames"]then Z["spawn"](function()pcall(P,true)end)end
end
do Qz=false 
local H=nil 
local P=nil 
local function r()if Qz then return end
Qz=true 
local r=A["Character"]
local e=r and r:FindFirstChild("HumanoidRootPart")if not e then return end
local z=JT()
local o=(z and((z:FindFirstChild("Chassis")or z["PrimaryPart"])))or e H=Instance["new"]("BodyGyro")H["P"]=90000 H["MaxTorque"]=Vector3["new"](9000000000,9000000000,9000000000)H["CFrame"]=o["CFrame"]H["Parent"]=o P=Instance["new"]("BodyVelocity")P["Velocity"]=Vector3["zero"]P["MaxForce"]=Vector3["new"](9000000000,9000000000,9000000000)P["Parent"]=o 
local u u=R["RenderStepped"]:Connect(function()if not Qz or not QT["Running"]or not o["Parent"]then pcall(function()u:Disconnect()end)return end
H["CFrame"]=x["CFrame"]
local e=Vector3["zero"]if B:IsKeyDown(Enum["KeyCode"]["W"])then e=e+x["CFrame"]["LookVector"]end
if B:IsKeyDown(Enum["KeyCode"]["S"])then e=e-x["CFrame"]["LookVector"]end
if B:IsKeyDown(Enum["KeyCode"]["A"])then e=e-x["CFrame"]["RightVector"]end
if B:IsKeyDown(Enum["KeyCode"]["D"])then e=e+x["CFrame"]["RightVector"]end
if B:IsKeyDown(Enum["KeyCode"]["Space"])then e=e+Vector3["new"](0,1,0)end
if B:IsKeyDown(Enum["KeyCode"]["LeftShift"])then e=e-Vector3["new"](0,1,0)end
if z then 
local H=hum and hum["SeatPart"]if H and H:IsA("VehicleSeat")then if math["abs"](H["ThrottleFloat"])>.05 then e=e+(x["CFrame"]["LookVector"]*H["ThrottleFloat"])end
if math["abs"](H["SteerFloat"])>.05 then e=e+(x["CFrame"]["RightVector"]*H["SteerFloat"])end
end
end
local R=r and r:FindFirstChildOfClass("Humanoid")if R and R["MoveDirection"]["Magnitude"]>0 then 
local H=x["CFrame"]["LookVector"]
local P=x["CFrame"]["RightVector"]
local r=Vector3["new"](H["X"],0,H["Z"])
local z=Vector3["new"](P["X"],0,P["Z"])if r["Magnitude"]>.05 and z["Magnitude"]>.05 then r=r["Unit"]z=z["Unit"]
local B=R["MoveDirection"]:Dot(r)
local o=R["MoveDirection"]:Dot(z)e=(e+(H*B))+(P*o)else e=e+R["MoveDirection"]end
end
if R and R["Jump"]then e=e+Vector3["new"](0,1,0)end
if e["Magnitude"]>0 then 
local H=(z and((vz and(vz(z)/1.008)))or 18)
local r=math["min"](QT["Settings"]["FlySpeed"]or 45,H)P["Velocity"]=e["Unit"]*r else P["Velocity"]=Vector3["zero"]end
end)table["insert"](QT["Connections"],u)end
local function e()Qz=false if H then pcall(function()H:Destroy()end)H=nil end
if P then pcall(function()P:Destroy()end)P=nil end
end
local z 
local o=nil 
local u={}
local function n(H)o=H u={}if not H then return end
for H,P in ipairs(H:GetDescendants())do if P:IsA("BasePart")then table["insert"](u,P)end
end
end
z=R["Stepped"]:Connect(function()if not QT["Running"]then return end
local H=QT["Settings"]["Noclip"]if not QT["Settings"]["SpeedHack"]and not H then return end
local P=A["Character"]if not P then return end
if P~=o then n(P)end
if QT["Settings"]["SpeedHack"]then 
local H=P:FindFirstChildOfClass("Humanoid")
local r=math["clamp"](QT["Settings"]["SpeedValue"]or 16,16,18)if H and H["WalkSpeed"]~=r then H["WalkSpeed"]=r end
end
if H then for H=1,#u,1 do 
local P=u[H]if P and P["CanCollide"]then P["CanCollide"]=false end
end
end
end)table["insert"](QT["Connections"],z)
local i i=B["JumpRequest"]:Connect(function()if QT["Running"]and QT["Settings"]["InfJump"]then 
local H=A["Character"]
local P=H and H:FindFirstChildOfClass("Humanoid")if P then P:ChangeState(Enum["HumanoidStateType"]["Jumping"])end
end
end)table["insert"](QT["Connections"],i)QT["StartFly"]=r QT["StopFly"]=e end
local function bC()if typeof(gethui)=="function"then 
local H,w=pcall(gethui)if H and w then return w end
end
local H,P=pcall(function()
local H=(cloneref and cloneref(game:GetService("CoreGui")))or game:GetService("CoreGui")
local P=Instance["new"]("Folder")P["Parent"]=H P:Destroy()return H end)if H and P then return P end
local e=r["LocalPlayer"]if e then 
local H=e:FindFirstChildOfClass("PlayerGui")or e:WaitForChild("PlayerGui",5)if H then return H end
end
return(cloneref and cloneref(game:GetService("CoreGui")))or game:GetService("CoreGui")end
local function hC()
local H={}
local function P(P,r,e)if H["OnNotify"]then pcall(H["OnNotify"],P,r,e or 3)end
end
H["Notify"]=P H["Hub"]=QT H["Settings"]=QT["Settings"]QT["Fluent"]={["Options"]={};
["Notify"]=function(H,r)P(r["Title"]or "Mahanakhon",r["Content"]or r["Description"]or r["Text"]or "",r["Duration"]or r["Lifetime"])end;
["Destroy"]=function() end}QT["Window"]={["Notify"]=function(H,r)P(r["Title"]or "Mahanakhon",r["Text"]or "",r["Duration"])end;
["Destroy"]=function() end}H["FarmJobsAll"]={"ฟาร์ม Grab (เงินไว)";
"ไรเดอร์ส่งอาหาร (QuickRider)";
"ไรเดอร์รับส่งคน (QuickRider)"}H["FarmJobs"]={H["FarmJobsAll"][1]}
local R=H["FarmJobs"][1]if QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]or QT["Settings"]["AutoRideRide"]then QT["Settings"]["AutoFoodDelivery"],QT["Settings"]["AutoGrabRide"],QT["Settings"]["AutoRideRide"]=false,false,false QT["Settings"]["AutoGrabFarm"]=true end
function H.IsFarming()return((QT["Settings"]["AutoGrabFarm"]or QT["Settings"]["AutoFoodDelivery"]or QT["Settings"]["AutoGrabRide"]))and true or false end
local function B(r)if H["IsFarming"]()then return end
gz=false 
local e=JT()or VT(false)
local z=e and((e:FindFirstChild("Chassis")or e["PrimaryPart"]))if z then Hz(z,.7)end
Mz()P(r or "ปิดฟาร์ม","ปิดฟาร์มแล้ว - คืนค่าความเร็วและระบบรถเดิมของเกม 100% (ปลอดภัย ไม่โดนเตะ)",2.5)end
local function o(r)if not r then 
local P=H["IsFarming"]()
local r=A:GetAttribute("DeliveryState")if P and(((r=="ToShop"or r=="ToHome"))and QT["FarmTrap"])then QT["FarmTrap"]("off-mid-job","by="..(tostring(QT["_farmOffBy"]or "other")..(" st="..tostring(r))))end
QT["_farmOffBy"]=nil QT["Settings"]["AutoGrabFarm"]=false QT["Settings"]["AutoFoodDelivery"]=false QT["Settings"]["AutoRideRide"]=false QT["Settings"]["AutoGrabRide"]=false if P then B("ปิดระบบฟาร์ม")end
return end
xC()pcall(Zz)pcall(tz)
local e=math["floor"](QT["FarmRealTopStuds"]())if R:find("Grab")then QT["Settings"]["AutoGrabFarm"]=true QT["Settings"]["AutoFoodDelivery"]=false QT["Settings"]["AutoRideRide"]=false QT["Settings"]["AutoGrabRide"]=false P("Grab Farm",("เริ่มฟาร์ม Grab อัตโนมัติ (ความเร็วสูงสุดตามรถ/ECU: %d studs/s)"):format(e),2.5)elseif R:find("อาหาร")or R:find("Food")then QT["Settings"]["AutoGrabFarm"]=false QT["Settings"]["AutoFoodDelivery"]=true QT["Settings"]["AutoRideRide"]=false QT["Settings"]["AutoGrabRide"]=false P("ส่งอาหาร",("เริ่มทำงานไรเดอร์ส่งอาหาร (ความเร็วสูงสุดตามรถ/ECU: %d studs/s)"):format(e),2.5)elseif R:find("ส่งคน")or R:find("รับส่งคน")or R:find("Ride")then QT["Settings"]["AutoGrabFarm"]=false QT["Settings"]["AutoFoodDelivery"]=false QT["Settings"]["AutoRideRide"]=true QT["Settings"]["AutoGrabRide"]=true P("ไรเดอร์รับส่งคน",("เริ่มทำงานไรเดอร์รับส่งคน (ความเร็วสูงสุดตามรถ/ECU: %d studs/s)"):format(e),2.5)end
end
local n="VEXORA/resume.txt"
local function i()pcall(function()if H["IsFarming"]()and not QT["_ktOn"]then if not isfolder("VEXORA")then makefolder("VEXORA")end
writefile(n,tostring(R)..("\n"..os["time"]()))elseif isfile(n)then delfile(n)end
end)end
function H.SetFarm(H,P,e)o(H and true or false)if not e then i()end
local z=((QT["Settings"]["AutoBuyPiston"]or QT["Settings"]["AutoHopPiston"]))and(QT["GetPistonShopState"]and QT["GetPistonShopState"]())if H and(not P and(not z and(QT["Settings"]["HopEmptiestOnFarm"]and(game["PrivateServerId"]==""and(#r:GetPlayers()>3 and QT["HopToOtherServer"])))))then 
local H,P="VEXORA/hop_emptiest.txt",0 pcall(function()if isfile(H)then P=tonumber(readfile(H))or 0 end
end)if os["time"]()-P>600 then pcall(function()if not isfolder("VEXORA")then makefolder("VEXORA")end
writefile(H,tostring(os["time"]()))end)Z["spawn"](QT["HopToOtherServer"],"ย้ายไปเซิร์ฟคนน้อยสุด",true)end
end
end
function H.SetHopEmptiest(H)QT["Settings"]["HopEmptiestOnFarm"]=H and true or false pcall(IT)end
Z["spawn"](function()
local P=0 while QT["Running"]and p[v["sk"]]==F do pcall(function()if QT["Settings"]["FarmTuck"]==false or not MT then return end
if not((H["IsFarming"]()or QT["_pistonTrip"]or gz))then return end
local r=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local z=r and r["SeatPart"]if not((z and((z["Name"]=="VehicleSeat"or z["Name"]=="DriverSeat"))))then return end
local R,B=z,e:FindFirstChild("SpawnedVehicles")while R and R["Parent"]~=B do R=R["Parent"]end
if not R or R:GetAttribute("VehicleTag")~="PCX160"or R:GetAttribute("Tuck")==true then return end
if os["clock"]()-P<2 then return end
P=os["clock"]()Nz(MT,"Tuck",true)end)Z["wait"](.5)end
end)Z["spawn"](function()
local P,e,z,R,B="VEXORA/crowd_hop.txt",4,3,600,90 Z["wait"](20)while QT["Running"]and p[v["sk"]]==F do 
local o=false pcall(function()
local u=QT["Settings"]if not((H["IsFarming"]()and u["HopEmptiestOnFarm"]))or game["PrivateServerId"]~=""then return end
if u["AutoHopPiston"]or QT["_pistonTrip"]or QT["_xferOn"]then return end
if u["AutoBuyPiston"]and(QT["GetPistonShopState"]and QT["GetPistonShopState"]())then return end
local n,i,N pcall(function()n,i,N=(readfile(P)):match("^(%d+) (%d+) (%d+)")end)n,i,N=tonumber(n)or 0,tonumber(i)or 0,tonumber(N)or 0 
local function T(H,r,e)pcall(writefile,P,("%d %d %d"):format(H,r,e))end
local d,C=#r:GetPlayers(),os["time"]()if d<=e then if n>0 then T(0,i,N)end
return end
if C<N or C-i<B then return end
if n>=z then T(0,i,C+R)QT["LogHop"](("crowd stop: %d hops all >%d players -> farm here %dm"):format(n,e,R/60))return end
local x=A:GetAttribute("DeliveryState")if x=="ToShop"or x=="ToHome"or x=="Offer"then o=true return end
T(n+1,C,N)
local M=QT["HopToOtherServer"](("crowd %d>%d #%d"):format(d,e,n+1),true,false,e)if M==false then T(0,C,C+R)QT["LogHop"](("crowd stop: no server <=%d -> farm here %dm"):format(e,R/60))elseif M=="busy"then T(n,i,N)end
end)Z["wait"](o and 3 or 25)end
end)
function H.GetVehicles()
local H={}
local P,r=pcall(iz,TT,"List")if P and type(r)=="table"then for P,r in ipairs(r["vehicles"]or{})do if r["id"]and not r["locked"]then table["insert"](H,r["id"])end
end
end
return H end
function H.GetFarmVehicle()
local H=QT["Settings"]["PreferredVehicle"]return((H and H~=""))and H or "Auto"end
function H.SetFarmVehicle(r)QT["Settings"]["PreferredVehicle"]=((r and(r~=""and r~="Auto")))and r or ""pcall(IT)if QT["Settings"]["PreferredVehicle"]==""then return end
QT["_vehSwapTok"]=((QT["_vehSwapTok"]or 0))+1 
local e=QT["_vehSwapTok"]Z["spawn"](function()
local z=os["clock"]()while os["clock"]()-z<600 and e==QT["_vehSwapTok"]do 
local P=A:GetAttribute("DeliveryState")if not H["IsFarming"]()or P==nil or P=="Searching"or P=="Off"then break end
Z["wait"](1)end
if e~=QT["_vehSwapTok"]then return end
local R=VT(false)if R and R:GetAttribute("VehicleId")==r then return end
local B=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")if B and B["SeatPart"]then B["Sit"]=false Z["wait"](.4)end
local o,u,n=pcall(iz,TT,"Spawn",r)P("รถฟาร์ม",tostring(n or(u and "เปลี่ยนรถแล้ว")or "เปลี่ยนรถไม่สำเร็จ"),3)Z["wait"](1.5)pcall(HC)end)end
Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](30)if QT["Running"]then i()end
end
end)
local N={["Earned"]=0,["Jobs"]=0;
["Seconds"]=0;
["Active"]=false}
local function T(H)
local P=tostring(math["floor"](H))
local r=((P:reverse()):gsub("(%d%d%d)","%1,")):reverse()return(r:gsub("^,",""))end
local function d(H)H=math["floor"](H)return string["format"]("%02d:%02d:%02d",math["floor"](H/3600),math["floor"](((H%3600))/60),H%60)end
local C="VEXORA/farmlog.txt"
local x=0 pcall(function()
local H,P,r,e=(readfile(C)):match("^(%S+) (%S+) (%S+) (%S+)")if e then N["Earned"],N["Jobs"],N["Seconds"]=tonumber(H)or 0,tonumber(P)or 0,tonumber(r)or 0 x=tonumber(e)or 0 end
end)
local function M()x=os["time"]()pcall(writefile,C,string["format"]("%d %d %d %d",math["floor"](N["Earned"]),N["Jobs"],math["floor"](N["Seconds"]),x))end
Z["spawn"](function()
local P=A:GetAttribute("DeliveryJobs")
local r=os["clock"]()
local e=0 while QT["Running"]and p[v["sk"]]==F do Z["wait"](.5)
local z=os["clock"]()
local R=H["IsFarming"]()if R and not N["Active"]then if os["time"]()-x>600 then N["Earned"],N["Jobs"],N["Seconds"]=0,0,0 end
P=A:GetAttribute("DeliveryJobs")end
N["Active"]=R if R then N["Seconds"]+=z-r end
r=z 
local B=A:GetAttribute("DeliveryJobs")if R and(B and(P and B>P))then 
local H=B-P 
local r,z=pcall(u["JSONDecode"],u,A:GetAttribute("DeliveryHistory")or "[]")for H=1,H,1 do N["Earned"]+=r and(type(z)=="table"and(z[H]and tonumber(z[H]["p"])))or 0 end
N["Jobs"]+=H e=0 end
P=B or P if R and z>=e then M()e=z+10 end
end
end)
local g,Q pcall(function()g=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("CareShared",5)))end)pcall(function()Q=(((getgenv())["__vxIso"]or function(H)return H end))(require(z:WaitForChild("ShopShared",5)))end)
local X="-"
local function I()
local H=z:FindFirstChild("GameRemotes")return H and H:FindFirstChild((Q and Q["REMOTE"])or "Shop")end
local function L(H,P,r)
local e=I()
local z=iz if not e or not z then return false,"remote missing"end
if((tonumber(A:GetAttribute(P))or 0))<1 then if((tonumber(A:GetAttribute("Cash"))or 0))<1000 then return false,"เงินไม่พอซื้อ"end
local P,r,R=pcall(z,e,"Buy",H)if not((P and r))then return false,"ซื้อไม่ได้: "..tostring(R or r)end
Z["wait"](.6)end
local R=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")if R and R["SeatPart"]then for H=1,10,1 do R["Jump"]=true pcall(R["ChangeState"],R,Enum["HumanoidStateType"]["Jumping"])Z["wait"](.2)if not R["SeatPart"]then break end
end
if R["SeatPart"]then return false,"ลงจากรถไม่ได้"end
Z["wait"](.4)end
local B,o,u=pcall(z,e,"Use",H,r)return B and(o and true)or false,tostring(u or o)end
local S Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](1)pcall(function()
local H=JT()or VT(false)if not H or not g then X="ไม่มีรถ"return end
local r,e=g["fuel"](H),g["health"](H)X=string["format"](y["pick"]("⛽ %d%%   🔧 %d%%   ถังน้ำมัน %d   ชุดซ่อม %d","⛽ %d%%   🔧 %d%%   fuel cans %d   repair kits %d"),math["floor"](r+.5),math["floor"](e+.5),tonumber(A:GetAttribute("Item_FuelCan"))or 0,tonumber(A:GetAttribute("Item_RepairKit"))or 0)
local z=QT["Settings"]["AutoRefuel"]and r<((tonumber(QT["Settings"]["RefuelBelow"])or 20))
local R=QT["Settings"]["AutoRepair"]and e<((tonumber(QT["Settings"]["RepairBelow"])or 50))if not((z or R))or A:GetAttribute("Busy")then return end
local B=H:FindFirstChild("Chassis")or H["PrimaryPart"]if gz or(B and B["AssemblyLinearVelocity"]["Magnitude"]>3)then S=nil return end
S=S or os["clock"]()if os["clock"]()-S<1.5 then return end
S=nil QT["ServicePause"]=true 
local o,u=pcall(function()
local r=JT()or VT(false)or H if z then 
local H,e=L("FuelCan","Item_FuelCan",r)P("เติมน้ำมันอัตโนมัติ",((H and "เติมแล้ว: "or "ไม่สำเร็จ: "))..e,3)Z["wait"](5)end
if R then 
local H,e=L("RepairKit","Item_RepairKit",r)P("ซ่อมรถอัตโนมัติ",((H and "ซ่อมแล้ว: "or "ไม่สำเร็จ: "))..e,3)Z["wait"](5)end
end)QT["ServicePause"]=false if not o then warn("[care]",u)end
end)end
end)Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do Z["wait"](1)if not QT["ServicePause"]then pcall(function()
local H=JT()if not H then return end
local P=H:HasTag("GTACar")or(H:GetAttribute("VehicleTag")~=nil and H:GetAttribute("VehicleTag")~="PCX160")if H:GetAttribute("EngineOn")~=true then 
local r=P and{"CarRemote","KitCarRemote"}or{"PCX160Remote"}for r,e in ipairs(r)do 
local R=z:FindFirstChild(e)if R then if P then pcall(Nz,R,"Engine",H,true)else pcall(Nz,R,"Engine",true)end
end
end
end
if not P and H:GetAttribute("StandDown")~=false then 
local H=z:FindFirstChild("PCX160Remote")if H then pcall(Nz,H,"Stand",false)end
end
end)end
end
end)
function H.GetCareStatus()return X end
function H.SetAutoRefuel(H)QT["Settings"]["AutoRefuel"]=H and true or false pcall(IT)end
function H.SetAutoRepair(H)QT["Settings"]["AutoRepair"]=H and true or false pcall(IT)end
function H.SetRefuelBelow(H)QT["Settings"]["RefuelBelow"]=math["clamp"](tonumber(H)or 20,0,100)pcall(IT)end
function H.SetRepairBelow(H)QT["Settings"]["RepairBelow"]=math["clamp"](tonumber(H)or 50,0,100)pcall(IT)end
function H.GetFarmLog()
local H=N["Seconds"]>30 and((N["Earned"]/N["Seconds"])*3600)or 0 return{["Earned"]=N["Earned"];
["Jobs"]=N["Jobs"],["Seconds"]=N["Seconds"],["Active"]=N["Active"],["EarnedText"]=T(N["Earned"]),["TimeText"]=d(N["Seconds"]);
["PerHourText"]=T(H)}end
function H.GetFarmJob()return R end
function H.SetFarmJob(P)R=P if H["IsFarming"]()then o(true)end
end
pcall(function()
local r=isfile(n)and readfile(n)
local e,z=((r or "")):match("^(.-)\n(%d+)")if e and os["time"]()-tonumber(z)<600 then for H,w in ipairs(H["FarmJobs"])do if w==e then R=w end
end
H["SetFarm"](true,true)P("ฟาร์มต่อ","หลุดแล้วเข้าใหม่ - เปิดฟาร์มต่อให้อัตโนมัติ",4)end
end)
function H.SetAutoPassMenu(H)QT["Settings"]["AutoPassMenu"]=H and true or false if H then Z["defer"](function()pcall(UC)end)end
pcall(IT)end
function H.SetAutoJob(H)QT["Settings"]["AutoJobChoice"]=tostring(H)pcall(IT)end
function H.SetLockMoney(H)QT["Settings"]["LockMoneyEnabled"]=H and true or false if H then Z["defer"](function()pcall(AC)end)end
pcall(IT)end
function H.SetLockMoneyTarget(H)
local P=tonumber(((tostring(H)):gsub("[,%s_]","")))if P and P>0 then QT["Settings"]["LockMoneyTarget"]=P if QT["Settings"]["LockMoneyEnabled"]then Z["defer"](function()pcall(AC)end)end
pcall(IT)return true end
return false end
do 
local e={["LocalPlayer"]=A}
local z
local R,B=pcall((function()
-- 🕵️ VEXORA admin-detection brain (crown jewel: how we spot game staff) — PLAINTEXT MASTER.
-- แก้ตรรกะจับแอดมินที่นี่ที่เดียว แล้วรัน: python build_admin.py (gen blob ยัดใน VEXORA_VX.lua ที่ marker)
-- dependency-injection factory: VX.lua ถอด blob -> loadstring -> f(__adminDeps) -> rebind เป็น local isStaff
-- เครื่องสะอาดถอดออก, โดน hook (dump) -> key เพี้ยน -> ถอดขยะ -> loadstring พัง -> isStaff=false (fail closed)
return function(deps)
    
local LocalPlayer = deps.LocalPlayer

    
local KW = { "admin", "staff", "mod", "moderator", "dev", "developer", "owner", "creator", "management", "police" }
    -- ชื่อ instance ที่มีเฉพาะในเครื่องแอดมินจริง (เกมส่ง client script/UI พวกนี้ให้เฉพาะ staff) = สัญญาณแม่นสุด
    -- จับได้แม้แอดมินปลอม Rank/ป้ายหัว เป็น "Member" (เคสจริง 2026-11-22: Rank=Member แต่มีสคริปต์แอดมิน)
    -- ⚠️ ลิสต์ชื่อสคริปต์แอดมิน "ตัวจริง" ไม่อยู่ในไฟล์ (แม้ถอด blob ก็ไม่เห็น) — ดึงจาก server /adminsig ตอนรัน
    -- fallback ในไฟล์ = ว่าง: generic find("admin") ด้านล่างจับพวกชื่อมี "admin" อยู่แล้ว, server เติมพวกชื่อ staff ล้วน
    
local ADMIN_INST = {}
    
local function hasAdminScript(p)
        
local found
        pcall(function() -- PlayerScripts/PlayerGui ของคนอื่นบาง executor อ่านไม่ได้ -> เงียบแล้วตก backup keyword
            
local function scan(cont) -- nil-safe (อย่าใช้ ipairs กับ {nil,...} มันหยุดที่ nil)
                if not cont or found then return end

                for _, s in ipairs(cont:GetChildren()) do
                    
local nm = s.Name:lower()
                    if nm:find("admin", 1, true) then found = "adminscript:" .. s.Name return end

                    for _, k in ipairs(ADMIN_INST) do if nm:find(k, 1, true) then found = "adminscript:" .. s.Name return end
end

                end

            end

            scan(p:FindFirstChild("PlayerScripts"))
            scan(p:FindFirstChild("PlayerGui"))
        end)
        return found
    end

    
local function isStaff(p)
        if not p or p == LocalPlayer then return false end

        -- 🚨 แม่นสุด: แอดมินปลอม Rank ได้ แต่เครื่องมันมีสคริปต์แอดมิน (AdminPanel/AdminGift/StaffStayClient)
        
local asig = hasAdminScript(p)
        if asig then return true, asig end

        -- backup #1: Rank/Role attribute keyword
        
local rank = tostring(p:GetAttribute("Rank") or p:GetAttribute("Role") or ""):lower()
        for _, k in ipairs(KW) do if rank:find(k, 1, true) then return true, rank end
end

        -- backup #2: ป้ายหัว Rank text ที่มองเห็น (เผื่อเกมโชว์ป้ายแต่ไม่ตั้ง attribute)
        
local tagOk, tagRank = pcall(function()
            
local hd = p.Character and p.Character:FindFirstChild("Head")
            
local tg = hd and hd:FindFirstChild("Nametag")
            
local rl = tg and tg:FindFirstChild("Rank")
            return rl and tostring(rl.Text):lower() or ""
        end)
        if tagOk and type(tagRank) == "string" and tagRank ~= "" then
            for _, k in ipairs(KW) do if tagRank:find(k, 1, true) then return true, "tag:" .. tagRank end
end

        end

        -- backup #3: name / displayname patterns
        
local n, d = p.Name:lower(), p.DisplayName:lower()
        if n:find("admin_", 1, true) or n:find("staff_", 1, true) or n:find("mod_", 1, true)
            or d:find("ทีมงาน", 1, true) or d:find("แอดมิน", 1, true) then return true, "nametag" end

        -- backup #4: spectating (invisible body nearby). HumanoidRootPart is transparency 1 on EVERY character,
        -- so check the visible body instead (old rule flagged every nearby player -> slowed farm to 62)
        
local my = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        
local ch = p.Character
        
local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        
local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        
local head = ch and ch:FindFirstChild("Head")
        
local torso = ch and (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso"))
        
local invisible = head and torso and head.Transparency >= 0.9 and torso.Transparency >= 0.9
        if my and hrp and hum and not hum.Sit and (my.Position - hrp.Position).Magnitude < 140
            and invisible then return true, "spectating" end

        return false
    end


    -- server พุชลิสต์ชื่อสคริปต์แอดมินตัวจริงเข้ามา (จาก /adminsig) โดยไม่ต้องเก็บชื่อไว้ในไฟล์เลย
    
local function setSig(list)
        if type(list) == "table" and #list > 0 then ADMIN_INST = list end

    end


    return { isStaff = isStaff, setSig = setSig }
end

end)(),e)if type(B)=="table"and type(B["isStaff"])=="function"then z=B["isStaff"]pcall(B["setSig"],{"adminpanel","admingift","staffstay","adminview","adminmenu","admincmd","adminhandler","staffclient"})else z=function()return false end
end
QT["CheckPlayerStaffStatus"]=z Z["spawn"](function()
local H={}while QT["Running"]and p[v["sk"]]==F do Z["wait"](2)
local P={}for r,e in ipairs(r:GetPlayers())do 
local R,B=z(e)if R then P[#P+1]={["Player"]=e;
["Name"]=e["Name"],["DisplayName"]=e["DisplayName"],["Role"]=B}if not H[e["UserId"]]then H[e["UserId"]]=true 
local P=QT["Settings"]["AutoServerHopOnStaff"]and not QT["_staffHopping"]
local r=((e["DisplayName"]or e["Name"]))..(" ("..(tostring(B)..")"))if p["FarmShop"]and p["FarmShop"]["Notify"]then pcall(p["FarmShop"]["Notify"],"🚨 พบแอดมิน",r..((P and " - ย้ายเซิร์ฟคนน้อยสุดทันที"or " - ปิดย้ายเซิร์ฟอยู่")),5)end
if P then QT["_staffHopping"]=true QT["_hopAt"]=os["clock"]()Z["spawn"](QT["HopToOtherServer"],"admin: "..r,true,true)Z["delay"](15,function()QT["_staffHopping"]=false H={}end)end
end
end
end
QT["StaffPresent"],QT["DetectedStaffList"]=#P>0,P if#P==0 then H={}end
end
end)end
do 
local H=game:GetService("UserInputService")
local P=game:GetService("TweenService")
local r=180 
local e="rbxassetid://107853999839485"
local z="rbxassetid://92802076413565"
local R="rbxassetid://104942686702682"
local B=Font["new"]("rbxasset://fonts/families/Merriweather.json",Enum["FontWeight"]["Bold"],Enum["FontStyle"]["Italic"])
local o=(gethui and gethui())or game:GetService("CoreGui")pcall(function()
local H=o:FindFirstChild("VX_RADAR")if H then H:Destroy()end
end)
local u=Instance["new"]("ScreenGui")u["Name"]="VX_RADAR"u["IgnoreGuiInset"]=true u["ResetOnSpawn"]=false u["DisplayOrder"]=99999 u["Enabled"]=false if syn and syn["protect_gui"]then syn["protect_gui"](u)u["Parent"]=game:GetService("CoreGui")elseif gethui then u["Parent"]=gethui()else u["Parent"]=game:GetService("CoreGui")end
local n=Instance["new"]("ImageLabel")n["Size"]=UDim2["fromScale"](1,1)n["BackgroundColor3"]=Color3["fromRGB"](3,2,7)n["BorderSizePixel"]=0 n["Image"]=e n["ScaleType"]=Enum["ScaleType"]["Crop"]n["Parent"]=u 
local i=Instance["new"]("Frame")i["Size"]=UDim2["fromScale"](1,1)i["BorderSizePixel"]=0 i["BackgroundColor3"]=Color3["fromRGB"](0,0,0)i["BackgroundTransparency"]=.4 i["Parent"]=n 
local N=Instance["new"]("Frame")N["AnchorPoint"]=Vector2["new"](.5,.5)N["Position"]=UDim2["fromScale"](.5,.52)N["Size"]=UDim2["fromOffset"](600,450)N["BackgroundTransparency"]=1 N["Parent"]=n 
local T=Instance["new"]("UIScale")T["Scale"]=.92 T["Parent"]=N 
local d=Instance["new"]("Frame")d["AnchorPoint"]=Vector2["new"](.5,.5)d["Position"]=UDim2["new"](.5,0,.5,16)d["Size"]=UDim2["new"](1,30,1,30)d["BackgroundColor3"]=Color3["fromRGB"](90,25,160)d["BackgroundTransparency"]=.74 d["BorderSizePixel"]=0 d["ZIndex"]=1 d["Parent"]=N;
(Instance["new"]("UICorner",d))["CornerRadius"]=UDim["new"](0,28)
local C=Instance["new"]("ImageLabel")C["Size"]=UDim2["fromScale"](1,1)C["BackgroundColor3"]=Color3["fromRGB"](10,8,16)C["BackgroundTransparency"]=.15 C["BorderSizePixel"]=0 C["ZIndex"]=2 C["Image"]=z C["ScaleType"]=Enum["ScaleType"]["Slice"]C["SliceCenter"]=Rect["new"](170,160,1366,864)C["Parent"]=N;
(Instance["new"]("UICorner",C))["CornerRadius"]=UDim["new"](0,18)
local A=Instance["new"]("UIStroke")A["Thickness"]=6 A["Transparency"]=.86 A["Color"]=Color3["fromRGB"](150,70,240)A["Parent"]=C 
local function x(H,P,r,e)
local z=Instance["new"]("Frame")z["BackgroundTransparency"]=1 z["AnchorPoint"]=Vector2["new"](.5,.5)z["Position"]=UDim2["new"](.5,0,0,e)z["Size"]=UDim2["new"](1,0,0,P+10)z["ZIndex"]=5 z["Parent"]=C 
local R=Instance["new"]("TextLabel")R["BackgroundTransparency"]=1 R["Size"]=UDim2["new"](1,0,1,0)R["Position"]=UDim2["fromOffset"](0,3)R["FontFace"]=B R["TextSize"]=P R["Text"]=H R["TextColor3"]=Color3["fromRGB"](0,0,0)R["TextTransparency"]=.5 R["ZIndex"]=5 R["Name"]="sh"R["Parent"]=z 
local o=Instance["new"]("TextLabel")o["BackgroundTransparency"]=1 o["Size"]=UDim2["new"](1,0,1,0)o["FontFace"]=B o["TextSize"]=P o["Text"]=H o["TextColor3"]=r o["ZIndex"]=6 o["Name"]="fg"o["Parent"]=z return o end
local M=Instance["new"]("ImageLabel")M["AnchorPoint"]=Vector2["new"](.5,.5)M["Position"]=UDim2["new"](.5,0,0,42)M["Size"]=UDim2["fromOffset"](250,160)M["BackgroundTransparency"]=1 M["Image"]=R M["ScaleType"]=Enum["ScaleType"]["Fit"]M["ZIndex"]=7 M["Parent"]=C 
local g=x("VEXORA",36,Color3["fromRGB"](248,244,255),122)
local Q=Instance["new"]("UIGradient")Q["Color"]=ColorSequence["new"]({ColorSequenceKeypoint["new"](0,Color3["fromRGB"](235,220,255));
ColorSequenceKeypoint["new"](.5,Color3["fromRGB"](255,255,255)),ColorSequenceKeypoint["new"](1,Color3["fromRGB"](185,125,250))})Q["Parent"]=g x("Security Monitor",15,Color3["fromRGB"](185,145,240),154)
local X=Instance["new"]("Frame")X["AnchorPoint"]=Vector2["new"](.5,.5)X["Position"]=UDim2["new"](.5,0,0,182)X["Size"]=UDim2["new"](0,440,0,1)X["BorderSizePixel"]=0 X["BackgroundColor3"]=Color3["fromRGB"](165,95,245)X["ZIndex"]=5 X["Parent"]=C 
local I=Instance["new"]("UIGradient")I["Transparency"]=NumberSequence["new"]({NumberSequenceKeypoint["new"](0,1);
NumberSequenceKeypoint["new"](.5,.1),NumberSequenceKeypoint["new"](1,1)})I["Parent"]=X x("Players in Server",16,Color3["fromRGB"](155,155,175),216)
local L=x("--",56,Color3["fromRGB"](255,255,255),262)
local S=Instance["new"]("UIGradient")S["Rotation"]=90 S["Color"]=ColorSequence["new"]({ColorSequenceKeypoint["new"](0,Color3["fromRGB"](255,255,255)),ColorSequenceKeypoint["new"](1,Color3["fromRGB"](180,155,230))})S["Parent"]=L x("Admin Status",16,Color3["fromRGB"](155,155,175),324)
local Y=Instance["new"]("Frame")Y["AnchorPoint"]=Vector2["new"](.5,.5)Y["Position"]=UDim2["new"](.5,0,0,374)Y["Size"]=UDim2["fromOffset"](210,48)Y["BackgroundColor3"]=Color3["fromRGB"](10,30,18)Y["ZIndex"]=5 Y["Parent"]=C;
(Instance["new"]("UICorner",Y))["CornerRadius"]=UDim["new"](1,0)
local c=Instance["new"]("UIStroke")c["Thickness"]=1.5 c["Color"]=Color3["fromRGB"](80,230,150)c["Transparency"]=.2 c["Parent"]=Y 
local J=Instance["new"]("Frame")J["AnchorPoint"]=Vector2["new"](.5,.5)J["Position"]=UDim2["new"](0,36,.5,0)J["Size"]=UDim2["fromOffset"](12,12)J["BackgroundColor3"]=Color3["fromRGB"](70,235,140)J["ZIndex"]=6 J["Parent"]=Y;
(Instance["new"]("UICorner",J))["CornerRadius"]=UDim["new"](1,0)
local V=Instance["new"]("TextLabel")V["BackgroundTransparency"]=1 V["Position"]=UDim2["fromOffset"](50,0)V["Size"]=UDim2["new"](1,-60,1,0)V["FontFace"]=B V["TextSize"]=21 V["TextXAlignment"]=Enum["TextXAlignment"]["Left"]V["Text"]="Clear"V["TextColor3"]=Color3["fromRGB"](120,245,175)V["ZIndex"]=6 V["Name"]="fg"V["Parent"]=Y 
local j=Instance["new"]("TextLabel")j["BackgroundTransparency"]=1 j["AnchorPoint"]=Vector2["new"](.5,.5)j["Position"]=UDim2["new"](.5,0,0,420)j["Size"]=UDim2["new"](1,0,0,26)j["FontFace"]=B j["TextSize"]=22 j["Text"]="00:00"j["TextColor3"]=Color3["fromRGB"](150,120,205)j["ZIndex"]=6 j["Name"]="fg"j["Parent"]=C 
local U={}
local function l(H,w)U[#U+1]={H;
w,H[w]}end
l(n,"ImageTransparency")l(i,"BackgroundTransparency")l(d,"BackgroundTransparency")l(C,"ImageTransparency")l(A,"Transparency")l(M,"ImageTransparency")l(X,"BackgroundTransparency")l(Y,"BackgroundTransparency")l(c,"Transparency")l(J,"BackgroundTransparency")for H,P in ipairs(C:GetDescendants())do if P:IsA("TextLabel")then l(P,"TextTransparency")end
end
local function b(H)for w,D in ipairs(U)do D[1][D[2]]=D[3]+((1-D[3]))*H end
end
b(1)
local h={}
local function O(H,r)for H,w in ipairs(h)do pcall(function()w:Cancel()end)end
h={}
local e=TweenInfo["new"](r,Enum["EasingStyle"]["Quad"],Enum["EasingDirection"]["Out"])for w,D in ipairs(U)do 
local E=P:Create(D[1],e,{[D[2]]=D[3]+((1-D[3]))*H})E:Play()h[#h+1]=E end
end
local function y()L["Text"]=tostring(#(game:GetService("Players")):GetPlayers())
local H=(QT["DetectedStaffList"]and#QT["DetectedStaffList"])or 0 if QT["StaffPresent"]and H>0 then Y["BackgroundColor3"]=Color3["fromRGB"](40,10,14)c["Color"]=Color3["fromRGB"](255,90,90)J["BackgroundColor3"]=Color3["fromRGB"](255,80,80)V["Text"]="Detected  "..H V["TextColor3"]=Color3["fromRGB"](255,120,120)else Y["BackgroundColor3"]=Color3["fromRGB"](10,30,18)c["Color"]=Color3["fromRGB"](80,230,150)J["BackgroundColor3"]=Color3["fromRGB"](70,235,140)V["Text"]="Clear"V["TextColor3"]=Color3["fromRGB"](120,245,175)end
end
local m=false 
local t=0 
local function W()if m then return end
m=true t=os["clock"]()y()u["Enabled"]=true T["Scale"]=.92;
(P:Create(T,TweenInfo["new"](.6,Enum["EasingStyle"]["Back"],Enum["EasingDirection"]["Out"]),{["Scale"]=1})):Play()O(0,1.2)end
local function K()if not m then return end
m=false O(1,.3)Z["delay"](.35,function()if not m then u["Enabled"]=false end
end)end
Z["spawn"](function()while u["Parent"]do Q["Offset"]=Vector2["new"](-1,0)
local H=P:Create(Q,TweenInfo["new"](2.6,Enum["EasingStyle"]["Sine"]),{["Offset"]=Vector2["new"](1,0)})H:Play()Z["wait"](2.65)end
end)Z["spawn"](function()while u["Parent"]do if m then(P:Create(J,TweenInfo["new"](.7,Enum["EasingStyle"]["Sine"],Enum["EasingDirection"]["InOut"],1,true),{["BackgroundTransparency"]=.55})):Play()end
Z["wait"](1.5)end
end)Z["spawn"](function()while u["Parent"]do if m then 
local H=math["floor"](os["clock"]()-t)j["Text"]=("%02d:%02d"):format(math["floor"](H/60),H%60)end
Z["wait"](.5)end
end)
local s=os["clock"]()
local function G()s=os["clock"]()if m then K()end
end
H["InputBegan"]:Connect(G)H["InputChanged"]:Connect(function(H)if H["UserInputType"]==Enum["UserInputType"]["MouseMovement"]or H["UserInputType"]==Enum["UserInputType"]["Touch"]then G()end
end)Z["spawn"](function()while p[v["sk"]]==F do Z["wait"](1)
local H=wT["_afk"]and wT["_afk"]["on"]if m then if H then K()else y()end
elseif not H and(os["clock"]()-s)>=r then W()end
end
pcall(function()u:Destroy()end)end)end
function H.DriveToTuneBay()
local H,P=pcall(function()return(getgenv())["__vxIso"](require(z["GameShared"]))end)if not H or not P["tuneBays"]then return false,"GameShared missing"end
local r=A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")if not r then return false,"No character"end
local e,R for H,P in ipairs(P["tuneBays"]())do 
local z=((P[1]["Position"]-r["Position"]))["Magnitude"]if not R or z<R then e,R=P[1]["Position"],z end
end
if not e then return false,"No tune bay on this map"end
QT["_userAbort"]=false 
local B=PC(Vector3["new"](e["X"],r["Position"]["Y"],e["Z"]),{["Manual"]=true;
["FarmPace"]=true,["Hold"]=true})
local o=QT["_userAbort"]QT["_userAbort"]=false if o then return false,"Drive cancelled"end
local u=JT()or VT(false)return B and(u~=nil and P["inTuneBay"](u)),B and "Stopped outside the bay"or "Travel failed"end
function H.CancelDrive()QT["_userAbort"]=true end
local function c()
local H,P=pcall(require,z["GameShared"])return H and P or nil end
local function J()
local H,P=pcall(require,z["PartsShared"])return H and P or nil end
local function V(H)
local w=z:FindFirstChild(H)
local D,E=pcall(require,w)return D and E or nil end
local function j(H)H=(tostring(H or "")):gsub("#","")if#H~=6 then return nil end
return Color3["fromRGB"](tonumber(H:sub(1,2),16),tonumber(H:sub(3,4),16),tonumber(H:sub(5,6),16))end
H["TuneHex2C"]=j 
local function U(H,P)for H in(tostring(H:GetAttribute("TuneOwned")or "")):gmatch("[^,]+")do if H==P then return true end
end
return false end
local function l(H)return H:GetAttribute("VehicleTag")=="PCX160"end
local b 
function H.TuneGarage()
local P=c()
local r={}for H,P in ipairs(H["TuneMyVehicles"]())do r[tostring(P:GetAttribute("VehicleId"))]=P end
local e,z,R={},{},false Z["spawn"](function()
local H,P=pcall(iz,TT,"List")if H and(type(P)=="table"and type(P["vehicles"])=="table")then b=P["vehicles"]end
R=true end)
local B=os["clock"]()while not R and os["clock"]()-B<6 do Z["wait"](.1)end
for H,R in ipairs(b or{})do if R["id"]and(not R["locked"]and not z[R["id"]])then 
local H=P and(P["vehicle"]and P["vehicle"](R["id"]))table["insert"](e,{["id"]=R["id"];
["name"]=(H and((H["th"]or H["name"])))or R["id"];
["model"]=r[R["id"]];
["look"]=R["look"]})z[R["id"]]=true end
end
for H,P in pairs(r)do if not z[H]then table["insert"](e,1,{["id"]=H,["name"]=tostring(P:GetAttribute("DisplayName")or H),["model"]=P})end
end
return e end
local h 
function H.TunePreview(H,P)
local r=A:FindFirstChildOfClass("PlayerGui")if not r then return nil end
local e=r:FindFirstChild("PreviewCache")
local z=e and e:FindFirstChild(H)if not z then h=h or(nT and nT:FindFirstChild("Preview"))if not h then return nil end
local P,R=pcall(iz,h,H)if not((P and R))then return nil end
e=r:WaitForChild("PreviewCache",8)z=e and e:WaitForChild(H,8)if not z then return nil end
end
local R=z["Archivable"]z["Archivable"]=true 
local B,o=pcall(function()return z:Clone()end)z["Archivable"]=R if not((B and o))then return nil end
local u=c()if type(P)=="table"and(u and u["decodeValue"])then for H,r in ipairs(o:GetDescendants())do 
local e=r:IsA("BasePart")and r:GetAttribute("PaintGroup")
local z=e and u["decodeValue"](P["Paint"..e])if typeof(z)=="Color3"then r["Color"]=z o:SetAttribute("Paint"..e,z)end
end
end
o:SetAttribute("VehicleId",H)if o:GetAttribute("VehicleTag")==nil then 
local P=u and(u["vehicle"]and u["vehicle"](H))if P and P["category"]=="Scooter"then o:SetAttribute("VehicleTag","PCX160")end
end
return o end
function H.TuneSpawn(P)for H,r in ipairs(H["TuneMyVehicles"]())do if r:GetAttribute("VehicleId")==P then return r end
end
local r=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")if r and r["SeatPart"]then r["Sit"]=false Z["wait"](.4)end
local e,z,R=pcall(iz,TT,"Spawn",P)
local B=os["clock"]()while os["clock"]()-B<8 do for H,r in ipairs(H["TuneMyVehicles"]())do if r:GetAttribute("VehicleId")==P then return r end
end
Z["wait"](.3)end
return nil,tostring(R or "เรียกรถไม่สำเร็จ")end
local O=Vector3["new"](841,19,-1601)
function H.DriveToStickerShop()
local H,P=pcall(require,z["StickerZone"])if not H then return false,"ไม่เจอโมดูล StickerZone"end
local r=game:GetService("CollectionService")
local function e()return A["Character"]and A["Character"]:FindFirstChild("HumanoidRootPart")end
local function R()
local H=A["Character"]and A["Character"]:FindFirstChildOfClass("Humanoid")
local P=H and H["SeatPart"]if not((P and((P["Name"]=="VehicleSeat"or P["Name"]=="DriverSeat"))))then return nil end
local e=P["Parent"]while e and e~=workspace do if e:IsA("Model")and((r:HasTag(e,"GTACar")or r:HasTag(e,"PCX160")))then return e end
e=e["Parent"]end
end
local function B()
local H=e()if not H then return nil end
local z,R for P,r in ipairs(r:GetTagged(P["TAG"]))do 
local e=r:IsA("BasePart")and r["Position"]or(r:IsA("Model")and(r:GetPivot())["Position"])if e then 
local P=((e-H["Position"]))["Magnitude"]if not R or P<R then z,R=e,P end
end
end
return z end
local function o()
local H=R()return H and P["vehicleIn"](H)end
local function u(H)QT["_userAbort"]=false PC(H,{["Manual"]=true;
["FarmPace"]=true;
["Hold"]=true})if QT["_userAbort"]then QT["_userAbort"]=false return false end
return true end
if not e()then return false,"ไม่มีตัวละคร"end
local n=R()if not n then return false,"ขึ้นนั่งที่คนขับก่อน (ต้องเป็นรถของเกม)"end
if A:GetAttribute("Tuning")then return false,"กำลังเปิดหน้าจูนอยู่ ปิดก่อน"end
local i,N=pcall(require,z["StickerBuilder"])if i then 
local H,P,r=pcall(N["panels"],n)if H and(type(r)=="table"and#r==0)then return false,"รถคันนี้ไม่มีชิ้นที่แปะสติกเกอร์ได้"end
end
if not o()then 
local H=B()if not H then 
local P=workspace:FindFirstChild("Map")and workspace["Map"]:FindFirstChild("RestStop")P=P and P:FindFirstChild("StickerShop")H=P and(P:GetPivot())["Position"]or O end
if not u(H)then return false,"ยกเลิกการขับ"end
local P,r=B(),os["clock"]()while not P and os["clock"]()-r<3 do Z["wait"](.25)P=B()end
if not P then return false,"ถึงร้านแล้วแต่โซนร้านยังไม่โหลด ลองกดอีกครั้ง"end
if not o()and not u(P)then return false,"ยกเลิกการขับ"end
end
if not R()then return false,"หลุดจากที่นั่งคนขับ"end
if not o()then return false,"จอดไม่เข้าโซนร้านสติกเกอร์"end
local T=A["PlayerGui"]:FindFirstChild("StickerEditor")
local d=T and T:FindFirstChild("TileSticker")if not d then return true,"จอดในร้านแล้ว แต่ไม่เจอปุ่มสติ๊กเกอร์ของเกม กดเองทางซ้าย"end
local C=os["clock"]()while not d["Visible"]and os["clock"]()-C<1.5 do Z["wait"](.1)end
if firesignal then pcall(firesignal,d["Activated"])elseif getconnections then for H,w in ipairs(getconnections(d["Activated"]))do pcall(function()w:Fire()end)end
else return true,"จอดในร้านแล้ว กดปุ่ม \"สติ๊กเกอร์\" ทางซ้าย"end
return true,"เปิดตัวแก้สติกเกอร์แล้ว"end
function H.TuneMyVehicles()
local H,P={},workspace:FindFirstChild("SpawnedVehicles")for P,r in ipairs(P and P:GetChildren()or{})do if r:IsA("Model")and r:GetAttribute("OwnerUserId")==A["UserId"]then table["insert"](H,r)end
end
return H end
local m={["Body"]="ตัวรถ",["Shock"]="สปริงโช๊ค";
["Wheel"]="ล้อ";
["Logo"]="โลโก้",["Accent"]="สีรอง";
["TailLight"]="ไฟท้าย";
["Bolt"]="สกูล";
["Grip"]="ปลอกแฮนด์";
["BarCap"]="แฮนด์ / ฝาน้ำมัน",["ExhaustLogo"]="โลโก้ท่อ";
["Swingarm"]="สวิงอาร์ม";
["Footrest"]="พักเท้า",["Fan"]="ใบพัด",["Rim"]="ล้อแม็ก",["Caliper"]="คาลิปเปอร์"}
local t={"Body";
"Shock","Wheel";
"Logo";
"Accent";
"TailLight";
"Bolt";
"Grip","BarCap";
"ExhaustLogo","Swingarm";
"Footrest";
"Fan"}
local W={"Body";
"Accent";
"Rim","Caliper"}
local function K(H,P)
local r={}for H,e in ipairs(H:GetDescendants())do if e:IsA("BasePart")and P(e)then table["insert"](r,e)end
end
return r end
local function s(H,P,r)
local e={}for z,R in ipairs(H:GetDescendants())do if R:IsA("BasePart")then 
local z=R while z and z~=H do 
local H=z:GetAttribute(P)if H~=nil then if tostring(H)==r then table["insert"](e,R)end
break end
z=z["Parent"]end
end
end
return e end
local G={["Wheel"]={"rim";
"wheel"};
["Shock"]={"shock","spring"},["Bolt"]={"bolt";
"screw","nut"},["Grip"]={"grip"};
["BarCap"]={"barend","cap","handlebar"};
["Swingarm"]={"swing"};
["Footrest"]={"foot","peg"};
["Fan"]={"fan"};
["TailLight"]={"tail"},["Logo"]={"logo";
"badge";
"emblem"};
["ExhaustLogo"]={"exhaustlogo";
"muffler"},["Caliper"]={"caliper"},["Rim"]={"rim","wheel"}}
local function a(H,P)
local r=H while r and r~=P do 
local H=r:GetAttribute("PaintGroup")if H~=nil then return tostring(H)end
r=r["Parent"]end
end
local function q(H,P,r)
local e=s(H,"PaintGroup",P)if#e>0 then return e end
if typeof(r)=="Color3"then for P,z in ipairs(H:GetDescendants())do if z:IsA("BasePart")and(z["Transparency"]<1 and((math["abs"](z["Color"]["R"]-r["R"])+math["abs"](z["Color"]["G"]-r["G"]))+math["abs"](z["Color"]["B"]-r["B"])<.04 and a(z,H)==nil))then table["insert"](e,z)end
end
if#e>0 then return e end
end
for P,r in ipairs(G[P]or{P:lower()})do for P,z in ipairs(H:GetDescendants())do if z:IsA("BasePart")and z["Transparency"]<1 then 
local P=((z["Name"]..(" "..((z["Parent"]and z["Parent"]["Name"]or ""))))):lower()if P:find(r,1,true)and(not P:find("collider")and(not P:find("root")and(not P:find("tire")and(not P:find("tyre")and(not P:find("steering")and a(z,H)==nil)))))then table["insert"](e,z)end
end
end
if#e>0 then return e end
end
return e end
local function k()return{{"on","ใส่ / เปิด"};
{"off";
"ถอด / ปิด"}}end
local function f(H,P,r)
local e={}for H=H,P,1 do table["insert"](e,{tostring(H),((r or "ระดับ %d")):format(H)})end
return e end
function H.TuneItems(H)
local P,r,e={},J(),c()if not((H and e))then return P end
local z=l(H)
local R=z and V("PCX160Shared")or V("CarShared")
local B=(R and R["LOWER_LEVELS"])or 4 
local o=function(H)table["insert"](P,H)end
local u={}for H,P in ipairs(H:GetDescendants())do 
local r=P:GetAttribute("PaintGroup")if r then u[tostring(r)]=true end
end
for H,P in pairs(H:GetAttributes())do 
local r=H:match("^Paint(%a+)$")if r and typeof(P)=="Color3"then u[r]=true end
end
for P,r in ipairs(z and t or W)do if r=="Body"or u[r]or#q(H,r,H:GetAttribute("Paint"..r))>0 then o({["key"]="paint:"..r;
["label"]="สี "..((m[r]or r));
["color"]=true,["fin"]=true;
["zone"]=r;
["fire"]=function(H,P,e)return{z and{"Paint",r,j(H),e or "Gloss";
false}or{"Paint",r,j(H);
e or "Gloss"}}end;
["attr"]=function(H,P,e)H["Paint"..r]=j(P)H["Finish"..r]=e or H["Finish"..r]or "Gloss"end,["focus"]=function(P)return q(P,r,H:GetAttribute("Paint"..r))end})end
end
if z then 
local H=function(H)
local P=K(H,function(H)return H:GetAttribute("Windshield")~=nil end)if#P>0 then return P end
P=s(H,"PaintGroup","Shield")if#P>0 then return P end
return K(H,function(H)
local P=H["Name"]:lower()if P:find("light")or P:find("red")or P:find("orange")or P:find("lamp")or P:find("blue")then return false end
return P:find("shield")or P:find("windscreen")or P:find("visor")or(P:find("glass")and((H["Material"]==Enum["Material"]["Glass"]or H["Transparency"]>.2)))end)end
o({["key"]="shield",["label"]="สีชิว",["color"]=true;
["fire"]=function(H)return{{"ShieldColor",j(H)}}end,["attr"]=function(H,P)H["ShieldColor"]=j(P)end;
["focus"]=H;
["look"]=function(P,r)for H,P in ipairs(H(P))do P["Color"]=j(r)end
end})
local P=e["SHIELD_CLEAR_MAX"]or 1 o({["key"]="shieldclear",["label"]="ความใสชิว",["choices"]={{"0","ทึบ (เดิม)"},{tostring(P*.25),"ใส 25%"},{tostring(P*.5),"ใส 50%"},{tostring(P*.75);
"ใส 75%"},{tostring(P);
"ใสสุด"}};
["fire"]=function(H)return{{"ShieldClear",tonumber(H)}}end;
["attr"]=function(H,P)H["ShieldTransparency"]=tonumber(P)end;
["focus"]=H,["look"]=function(P,r)for H,P in ipairs(H(P))do P["Transparency"]=math["clamp"](tonumber(r)or 0,0,.9)end
end})for H,r in ipairs(e["TINT_GROUPS"]or{})do o({["key"]="tint:"..r["id"];
["label"]="สี"..r["th"],["color"]=true,["fire"]=function(H)return{{"TintColor",r["id"],j(H)}}end;
["attr"]=function(H,P)H["TintColor_"..r["id"]]=j(P)end,["focus"]=function(H)return s(H,"TintGroup",r["id"])end;
["look"]=function(H,P)for H,r in ipairs(s(H,"TintGroup",r["id"]))do r["Color"]=j(P)end
end})o({["key"]="tintclear:"..r["id"],["label"]="ความใส"..r["th"],["choices"]={{"0","ทึบ"},{tostring(P*.5),"ใส 50%"},{tostring(P);
"ใสสุด"}};
["fire"]=function(H)return{{"TintClear",r["id"];
tonumber(H)}}end;
["attr"]=function(H,P)H["TintClear_"..r["id"]]=tonumber(P)end;
["focus"]=function(H)return s(H,"TintGroup",r["id"])end;
["look"]=function(H,P)for H,r in ipairs(s(H,"TintGroup",r["id"]))do r["Transparency"]=math["clamp"](tonumber(P)or 0,0,.9)end
end})end
else 
local H=function(H)return K(H,function(H)return H:GetAttribute("Window")~=nil or H:GetAttribute("Windshield")~=nil end)end
o({["key"]="cartint",["label"]="ฟิล์มกระจก",["choices"]=f(0,(R and R["TINT_LEVELS"])or 3,"ฟิล์มระดับ %d");
["fire"]=function(H)return{{"Tint";
tonumber(H)}}end,["attr"]=function(H,P)H["Tint"]=tonumber(P)end,["focus"]=H;
["look"]=function(P,r)for H,P in ipairs(H(P))do P["Color"]=Color3["fromRGB"](20,20,24)P["Transparency"]=math["clamp"](.6-((tonumber(r)or 0))*.15,.05,.6)end
end})end
local n,i={},{}for H,P in pairs(H:GetAttributes())do 
local r=H:match("^CarbonPrice_(.+)$")or H:match("^CarbonLabel_(.+)$")if r and not i[r]then i[r]=true table["insert"](n,r)end
end
for H,P in ipairs(H:GetDescendants())do 
local r=P:GetAttribute("CarbonKey")if r and not i[tostring(r)]then i[tostring(r)]=true table["insert"](n,tostring(r))end
end
table["sort"](n)for P,r in ipairs(n)do 
local e=function(H)return s(H,"CarbonKey",r)end
o({["key"]="carbon:"..r,["label"]="คาร์บอน "..tostring(H:GetAttribute("CarbonLabel_"..r)or r),["choices"]=k(),["fire"]=function(H)return{{"Carbon",r;
H=="on"}}end;
["attr"]=function(H,P)H["Carbon_"..r]=P=="on"end,["focus"]=e,["look"]=function(H,P)if P~="on"then return end
for H,P in ipairs(e(H))do P["Color"]=Color3["fromRGB"](28,28,32)P["Material"]=Enum["Material"]["Fabric"]P["Reflectance"]=.12 end
end})end
local N={}for H in pairs(H:GetAttributes())do 
local P=H:match("^AccLabel_(.+)$")or H:match("^AccPrice_(.+)$")or H:match("^Acc_(.+)$")if P then N[P]=true end
end
local T={}for H in pairs(N)do table["insert"](T,H)end
table["sort"](T)for P,r in ipairs(T)do 
local e=function(H)
local P=s(H,"Accessory",r)if#P==0 then P=K(H,function(H)return H["Name"]:find(r,1,true)~=nil end)end
return P end
o({["key"]="acc:"..r;
["label"]="ของแต่ง "..tostring(H:GetAttribute("AccLabel_"..r)or r);
["choices"]=k(),["fire"]=function(H)return{{"Accessory";
r,H=="on"}}end,["attr"]=function(H,P)H["Acc_"..r]=P=="on"end;
["focus"]=e,["look"]=function(H,P)for H,r in ipairs(e(H))do r["Transparency"]=P=="on"and 0 or 1 end
end})end
local d=function(H)
local P=K(H,function(H)return H:GetAttribute("Lamp")~=nil or H:GetAttribute("LampSide")~=nil or H:GetAttribute("Strip")~=nil or H:GetAttribute("LightGlow")~=nil end)if#P==0 then P=K(H,function(H)
local P=H["Name"]:lower()return H["Material"]==Enum["Material"]["Neon"]or P:find("drl")or P:find("headl")or(P:find("light")and not P:find("tail"))end)end
return P end
o({["key"]="drl",["label"]="ไฟ DRL (แบบ)",["look"]=function(H,P)if P=="Off"then return end
for H,P in ipairs(d(H))do if P:GetAttribute("LightGlow")==nil then P["Material"]=Enum["Material"]["Neon"]P["Transparency"]=0 end
end
end;
["choices"]={{"Off","ปิด"};
{"Rainbow";
"Rainbow"};
{"Solid";
"สีเดียว"},{"Gradient";
"ไล่สี"},{"Mode";
"โหมดวิ่ง"}},["fire"]=function(P,r)
local e=j(r["drlcolor"])or H:GetAttribute("DRLColor")or Color3["new"](1,1,1)if P=="Solid"then return{{"DRL";
"Solid";
e}}elseif P=="Gradient"then return{{"DRL","Gradient",e;
Color3["new"](1,1,1)}}end
return{{"DRL",P}}end;
["attr"]=function(H,P)H["DRLStyle"]=P end,["focus"]=d})o({["key"]="drlcolor";
["label"]="สีไฟ DRL";
["color"]=true;
["fire"]=function(H,P)if P["drl"]=="Solid"or P["drl"]=="Gradient"then return{}end
return{{"DRL","Solid";
j(H)}}end,["attr"]=function(H,P)H["DRLColor"]=j(P)end;
["focus"]=d;
["look"]=function(H,P)for H,r in ipairs(d(H))do r["Color"]=j(P)end
end})if z then 
local H=function(H)return K(H,function(H)
local P=H["Name"]:lower()return H:GetAttribute("IndicatorSide")~=nil or P:find("indicator")or P:find("signal")or P:find("blinker")end)end
o({["key"]="signal",["label"]="สีไฟเลี้ยว",["color"]=true;
["fire"]=function(H)return{{"SignalColor";
j(H)}}end;
["attr"]=function(H,P)H["SignalColor"]=j(P)end,["focus"]=H,["look"]=function(P,r)for H,P in ipairs(H(P))do P["Color"]=j(r)P["Material"]=Enum["Material"]["Neon"]P["Transparency"]=0 end
end})o({["key"]="blink",["label"]="จังหวะไฟเลี้ยว";
["choices"]={{"1","ช้า"};
{"3";
"กลาง"};
{"8";
"เร็ว"}},["fire"]=function(H)return{{"BlinkRate";
tonumber(H)}}end;
["attr"]=function(H,P)H["BlinkRate"]=tonumber(P)end,["focus"]=H,["look"]=function() end})o({["key"]="poptune";
["label"]="ท่อป๊อป (PopTune)";
["choices"]=k(),["fire"]=function(H)return{{"PopTune";
"On";
H=="on"}}end,["attr"]=function(H,P)H["PopTuneOn"]=P=="on"end;
["focus"]=function(H)return K(H,function(H)return(H["Name"]:lower()):find("exhaust")~=nil end)end})else if H:GetAttribute("FixedExhaust")==nil then 
local H={}for P,r in pairs(e["TUNE_PRICES"]["Exhaust"]or{})do table["insert"](H,{P,P..((r>0 and(" ฿"..r)or ""))})end
table["sort"](H,function(H,P)return((e["TUNE_PRICES"]["Exhaust"][H[1]]or 0))<((e["TUNE_PRICES"]["Exhaust"][P[1]]or 0))end)o({["key"]="exhaust";
["label"]="ท่อไอเสีย",["choices"]=H,["fire"]=function(H)return{{"Exhaust";
H}}end,["attr"]=function(H,P)H["Exhaust"]=P end;
["focus"]=function(H)return K(H,function(H)return(H["Name"]:lower()):find("exhaust")~=nil end)end})end
o({["key"]="underglow";
["label"]="ไฟใต้ท้อง (Underglow)";
["choices"]=k(),["fire"]=function(H)return{{"Underglow";
H=="on"}}end;
["look"]=function(H,P)
local r=H:FindFirstChild("_PreviewGlow")if r then r:Destroy()end
if P~="on"then return end
local e,z=H:GetBoundingBox()
local R=Instance["new"]("Part")R["Name"]="_PreviewGlow"R["Anchored"]=true R["CanCollide"]=false R["Material"]=Enum["Material"]["Neon"]R["Color"]=Color3["fromRGB"](150,60,255)R["Transparency"]=.25 R["Size"]=Vector3["new"](z["X"]*.8,.1,z["Z"]*.8)R["CFrame"]=e*CFrame["new"](0,-z["Y"]/2+.15,0)R["Parent"]=H end;
["attr"]=function(H,P)H["Underglow"]=P=="on"end})end
local C=function(H)return K(H,function(H)return(H["Name"]:lower()):find("wheel")~=nil end)end
for P,r in ipairs({{"Front","หน้า"};
{"Rear","หลัง"}})do o({["key"]="lower:"..r[1];
["label"]="โหลดเตี้ย"..r[2],["choices"]=f(0,B,"ระดับ %d");
["fire"]=function(H)return{{"Lower",tonumber(H),r[1]}}end,["attr"]=function(H,P)H["Lower"..r[1]]=tonumber(P)H["LowerLevel"]=math["max"](H["LowerFront"]or 0,H["LowerRear"]or 0)end,["focus"]=C;
["look"]=function(P,e)
local z=tonumber(H:GetAttribute("LowerMax"..r[1])or H:GetAttribute("LowerMax")or H:GetAttribute("LowerDrop"))or.3 
local R=((((tonumber(e)or 0))/math["max"](B,1))*z)*3 
local o=P:GetBoundingBox()for H,P in ipairs(P:GetDescendants())do if P:IsA("BasePart")and(not(P["Name"]:lower()):find("wheel")and(not(P["Name"]:lower()):find("tire")and not(P["Name"]:lower()):find("tyre")))then 
local H=o:PointToObjectSpace(P["Position"])
local e=((r[1]=="Front"))==((H["Z"]<0))if e then 
local H=P:GetAttribute("_pvY")if not H then H=P["Position"]["Y"]P:SetAttribute("_pvY",H)end
P["CFrame"]=P["CFrame"]+Vector3["new"](0,(H-R)-P["Position"]["Y"],0)end
end
end
end})end
if r then 
local P=r["fitted"](H:GetAttribute("VehicleId")or H["Name"])or{}for H,e in ipairs(r["SLOTS"])do if P[e["id"]]then 
local H={{"stock";
"เดิมจากโรงงาน"}}for P,e in ipairs(P[e["id"]])do 
local z=r["KITS"][e]table["insert"](H,{e;
((z and z["th"]or e))..((z and(z["price"]and(" ฿"..z["price"]))or ""))})end
local z=e["id"]:lower()o({["key"]="part:"..e["id"],["label"]="อะไหล่ "..e["th"],["choices"]=H;
["fire"]=function(H)return{{r["REMOTE_ACTION"],e["id"];
H~="stock"and H or nil}}end;
["attr"]=function(H,P)H[r["attr"](e["id"])]=P~="stock"and P or nil end;
["focus"]=function(H)return K(H,function(H)
local P=tostring(H:GetAttribute("KitPath")or "")return(P:lower()):find(z)~=nil or(H["Name"]:lower()):find(z)~=nil end)end})end
end
end
for H,P in ipairs({{"Engine";
"เครื่อง"};
{"Brake","เบรก"}})do o({["key"]=P[1],["label"]="อัป"..P[2];
["choices"]=f(0,#e["UPGRADES"][P[1]]-1,"เลเวล %d");
["level"]=P[1]})end
return P end
function H.TuneQuote(P,r,e)
local z=c()
local R=tonumber(A:GetAttribute("Cash"))or 0 if not((z and(P and r)))then return 0,{},R end
e=e or H["TuneItems"](P)
local B=P:GetAttributes()for H,P in ipairs(e)do 
local e=r[P["key"]]if e~=nil and P["attr"]then pcall(P["attr"],B,e,r["fin:"..tostring(P["zone"])])end
end
for H,P in ipairs(e)do if P["fin"]and(r[P["key"]]==nil and r["fin:"..P["zone"]])then B["Finish"..P["zone"]]=r["fin:"..P["zone"]]end
end
local o={["GetAttributes"]=function()return B end;
["GetAttribute"]=function(H,w)return B[w]end}
local u,n=0,{}
local i,N=pcall(z["tuneItems"],o)
local T,d=pcall(z["tuneItems"],P)if not((T and type(d)=="table"))then d={}end
if i and type(N)=="table"then for H,r in pairs(N)do 
local e=d[H]if not U(P,H)and(((r["price"]or 0))>0 and not((e and e["price"]==r["price"])))then u+=r["price"]table["insert"](n,tostring(r["label"])..(" ฿"..r["price"]))end
end
end
for H,e in ipairs({"Engine","Brake"})do 
local R=tonumber(r[e])if R then 
local H,r=z["UPGRADES"][e],P:GetAttribute(e.."Owned")or P:GetAttribute(e.."Level")or 0 
local B=0 for P=r+1,R,1 do B+=H[P+1]["price"]end
if B>0 then u+=B table["insert"](n,e..(" → "..(R..(" ฿"..B))))end
end
end
table["sort"](n)return u,n,R end
function H.TuneApply(P)
local r=c()if not r then return false,"GameShared missing"end
local e=JT()if not e then return false,"ขึ้นรถตัวเองก่อน"end
if not r["inTuneBay"](e)then return false,"รถไม่ได้อยู่ในช่องร้าน"end
local R=H["TuneItems"](e)
local B,o,u=H["TuneQuote"](e,P,R)if B>u then return false,("เงินไม่พอ ต้องใช้ %d มี %d"):format(B,u)end
local n=z:FindFirstChild(r["REMOTES"])
local i,N=n and n:FindFirstChild("TuneShop"),n and n:FindFirstChild("TuneUpgrade")
local T=l(e)and V("PCX160Shared")or V("CarShared")
local d=z:FindFirstChild(T and T["REMOTE_NAME"]or(l(e)and "PCX160Remote"or "CarRemote"))if not d then return false,"หา remote แต่งรถไม่เจอ"end
local C,x={},false A:SetAttribute("TuneHub",true)Z["wait"](1.2)for H,r in ipairs(R)do 
local z=P[r["key"]]if r["fin"]and(z==nil and P["fin:"..r["zone"]])then 
local H=e:GetAttribute("Paint"..r["zone"])if typeof(H)=="Color3"then z=string["format"]("%02x%02x%02x",H["R"]*255,H["G"]*255,H["B"]*255)end
end
if z~=nil and r["fire"]then 
local H,e=pcall(r["fire"],z,P,P["fin:"..tostring(r["zone"])])for H,P in ipairs(H and e or{})do Nz(d,table["unpack"](P,1,6))x=true Z["wait"](.3)end
end
end
if x then 
local H,P=iz(i,"Confirm",e)table["insert"](C,"แต่ง: "..tostring(P or(H and "ok"or "fail")))Z["wait"](.5)end
for H,r in ipairs({"Engine";
"Brake"})do 
local z=tonumber(P[r])if z and z~=((e:GetAttribute(r.."Level")or 0))then 
local H,P=iz(N,r,e,z)table["insert"](C,r..(": "..tostring(P or(H and "ok"or "fail"))))Z["wait"](.5)end
end
return true,#C>0 and table["concat"](C," · ")or "ไม่มีอะไรต้องแต่ง"end
function H.Garage(...)return pcall(iz,TT,...)end
function H.SetAutoServerHop(H)QT["Settings"]["AutoServerHopOnStaff"]=H and true or false pcall(IT)end
function H.SetAutoClaimQuests(H)QT["Settings"]["AutoClaimQuests"]=H and true or false if H and QT["ClaimAllQuestsOnce"]then Z["spawn"](function()
local H=QT["ClaimAllQuestsOnce"]()if H>0 then P("เควสเงิน (Quests)",("รับรางวัลเควสสำเร็จ %d รายการ!"):format(H),3)end
end)end
pcall(IT)end
function H.ClaimAllQuests()return(QT["ClaimAllQuestsOnce"]and QT["ClaimAllQuestsOnce"]())or 0 end
H["PistonOptions"]={"ขนาดสูงสุดที่มี (Highest Available)","ลูก 90 มม. (฿200,000 - Pro)";
"ลูก 88 มม. (฿150,000 - Pro)";
"ลูก 80 มม. (฿100,000 - Pro)";
"ลูก 75 มม. (฿60,000 - Race)","ลูก 72 มม. (฿40,000 - Race)","ลูก 67 มม. (฿25,000 - Race)";
"ลูก 62 มม. (฿14,000 - Street)";
"ลูก 58 มม. (฿8,000 - Street)";
"ลูก 56 มม. (฿5,000 - Street)";
"ลูก 53 มม. (฿3,000 - Street)"}
function H.GetPistonSelection()
local P={}
local r=QT["Settings"]["AutoBuyPistonSize"]if type(r)=="table"then for H,r in pairs(r)do if r==true then P[H]=true elseif type(H)=="number"and type(r)=="string"then P[r]=true end
end
elseif type(r)=="string"and r~=""then if r=="Highest"or r:find("สูงสุด")then P[H["PistonOptions"][1]]=true else 
local e=tonumber(r:match("%d+"))if e then for H,w in ipairs(H["PistonOptions"])do if w:find(tostring(e))then P[w]=true break end
end
end
end
end
if next(P)==nil then P[H["PistonOptions"][1]]=true end
return P end
function H.SetPistonSelection(H)QT["Settings"]["AutoBuyPistonSize"]=H pcall(IT)end
function H.SetAutoBuyPiston(H)QT["Settings"]["AutoBuyPiston"]=H and true or false pcall(IT)end
function H.SetPistonBuyLimitOn(H)QT["Settings"]["PistonBuyLimitOn"]=H and true or false pcall(IT)end
function H.SetPistonBuyLimit(H)QT["Settings"]["PistonBuyLimit"]=math["floor"](tonumber(H)or 1)pcall(IT)end
function H.ResetPistonBought()QT["Settings"]["PistonBought"]=0 pcall(IT)end
function H.SetPistonFindOnly(H)QT["Settings"]["PistonFindOnly"]=H and true or false pcall(IT)end
function H.SetAutoHopPiston(H)QT["Settings"]["AutoHopPiston"]=H and true or false pcall(IT)end
function H.SetAutoInstallPiston(H)QT["Settings"]["AutoInstallPiston"]=H and true or false pcall(IT)end
local HT=900 
local DT={["open"]=nil;
["arrivedAt"]=nil;
["leftAt"]=nil}Z["spawn"](function()while QT["Running"]and p[v["sk"]]==F do 
local H,P=pcall(QT["GetPistonShopState"])P=H and(P and true)or false 
local r=e:GetServerTimeNow()if DT["open"]~=nil and P~=DT["open"]then if P then DT["arrivedAt"]=r else DT["leftAt"]=r end
end
DT["open"]=P Z["wait"](1)end
end)
local function ET(H)H=math["max"](0,math["floor"](H))return string["format"]("%02d:%02d",math["floor"](H/60),H%60)end
function H.GetPistonStatusLine()
local H,P,r,z,R=pcall(QT["GetPistonShopState"])
local B=e:GetServerTimeNow()if H and(P and r)then return string["format"]("🟢 พ่อค้ามาแล้ว  -  ปิดร้านใน %s  -  %s",ET(R),tostring(z))end
if DT["arrivedAt"]then 
local H=DT["arrivedAt"]+HT while H<B do H+=HT end
return string["format"]("🔴 พ่อค้ายังไม่มา  -  มาอีกประมาณ %s",ET(H-B))end
if DT["leftAt"]then return string["format"]("🔴 พ่อค้ายังไม่มา  -  ออกไป %s ที่แล้ว (มาทุก ~15 นาที)",ET(B-DT["leftAt"]))end
return "🔴 พ่อค้ายังไม่มา  -  รอดูรอบแรก (มาทุก ~15 นาที)"end
function H.GetPistonStatus()
local P,r,e,z,R=pcall(QT["GetPistonShopState"])
local B=H["GetPistonStatusLine"]()if P and(r and e)then return B..("\n📍 พิกัดร้าน: "..tostring(e["Position"]:Floor()))end
return B end
function H.BuyPistonNow()
local H=QT["Settings"]["AutoBuyPistonSize"]or "Highest"return QT["RemoteBuyPiston"](H)end
function H.InstallPistonNow()return QT["RemoteInstallPiston"]()end
function H.GetHelmetOptions()return QT["GetAllHelmetOptions"]()end
function H.SelectHelmet(H)
local P,r=QT["GetAllHelmetOptions"]()
local e=r[H]or H CurrentChosenHelmetId=e QT["Settings"]["SelectedHelmet"]=e QT["UpdateAllHelmetPreviews"](e,H)return e end
function H.GetHelmetStatus()
local H,P,r=pcall(QT["GetCurrentHelmet"])if H and P then return "🟢 กำลังสวม: "..tostring(r or P)end
return "⚪ ไม่ได้สวมหมวกกันน็อก"end
function H.WearHelmet()
local H=CurrentChosenHelmetId if not H or H==""then 
local P,r=QT["GetAllHelmetOptions"]()H=r[P[1]]or "Full_Black"end
return QT["WearHelmet"](H)end
function H.RemoveHelmet()return QT["RemoveHelmet"]()end
function H.ToggleVisor()return QT["ToggleHelmetVisor"]()end
function H.TogglePopoutPreview()
local H=QT["CreateFloatingHelmetPreviewWindow"]()if H and H["Gui"]then H["Gui"]["Enabled"]=not H["Gui"]["Enabled"]QT["Settings"]["FloatingHelmetPreview"]=H["Gui"]["Enabled"]if H["Gui"]["Enabled"]then 
local H,P,r=QT["GetAllHelmetOptions"]()QT["UpdateAllHelmetPreviews"](CurrentChosenHelmetId,r[CurrentChosenHelmetId])end
return H["Gui"]["Enabled"]end
return false end
function H.SetPreviewViewport(H)QT["TabHelmetViewport"]=H Z["defer"](function()
local H,P,r=QT["GetAllHelmetOptions"]()QT["UpdateAllHelmetPreviews"](CurrentChosenHelmetId,r[CurrentChosenHelmetId])end)end
function H.ResetPreviewAngle()if QT["TabHelmetRig"]then QT["TabHelmetRig"]["Angle"]=0 if QT["TabHelmetRig"]["ApplyCam"]then QT["TabHelmetRig"]["ApplyCam"]()end
end
end
local PT=p["__vxSess"]
function H.Unload()if p[v["cl"]]then p[v["cl"]]()end
if p["__vxSess"]==PT then p["__vxSess"]=false end
end
p["FarmShop"]=H shared["FarmShop"]=H return H end
p[v["cl"]]=function()QT["Running"]=false QT["Settings"]["AutoTuneRunning"]=true QT["Settings"]["EcuTuneMaster"]=true if QT["ToggleButtonGui"]then pcall(function()QT["ToggleButtonGui"]:Destroy()end)end
if QT["Window"]then pcall(function()QT["Window"]:Destroy()end)end
if FloatingHelmetWindow and FloatingHelmetWindow["Gui"]then pcall(function()FloatingHelmetWindow["Gui"]:Destroy()end)FloatingHelmetWindow=nil end
pcall(function()
local H=(gethui and gethui())or game:GetService("CoreGui")
local P=H:FindFirstChild("VX_RADAR")or(game:GetService("CoreGui")):FindFirstChild("VX_RADAR")if P then P:Destroy()end
end)for H,w in pairs(QT["Connections"])do pcall(function()w:Disconnect()end)end
for H in pairs(QT["ESPObjects"]or{})do if QT["RemoveESPForPlayer"]then QT["RemoveESPForPlayer"](H)end
end
if l and FT["PCX_CrashMinSpeed"]then l["CRASH_MIN_SPEED"]=FT["PCX_CrashMinSpeed"]l["BRAKE_DECEL"]=FT["PCX_BrakeDecel"]l["TUCK_SPEED_BONUS"]=FT["PCX_TuckBonus"]l["STEER_RATE_SLOW"]=FT["PCX_SteerRate"]end
if b and FT["Car_ImpactMinSpeed"]then b["IMPACT_MIN_SPEED"]=FT["Car_ImpactMinSpeed"]b["BRAKE_DECEL"]=FT["Car_BrakeDecel"]end
if A["Character"]then 
local H=A["Character"]:FindFirstChildOfClass("Humanoid")if H then H["WalkSpeed"]=16 end
end
if QT["StopFly"]then QT["StopFly"]()end
pcall(function()A["CameraMinZoomDistance"]=.5 A["CameraMaxZoomDistance"]=128 A["DevCameraOcclusionMode"]=Enum["DevCameraOcclusionMode"]["Zoom"]end)if QT["UpdateNameTagsVisibility"]then QT["Settings"]["SpoofName"],QT["Settings"]["SpoofRank"]="",""pcall(QT["UpdateNameTagsVisibility"],false)end
if c then if p[v["ni"]]and type(p[v["ni"]])=="function"then pcall(function()c["invoke"]=p[v["ni"]]end)end
if p[v["nf"]]and type(p[v["nf"]])=="function"then pcall(function()c["fire"]=p[v["nf"]]end)end
end
p[v["hb"]]=true p[v["mb"]]=true p[v["sp"]]=nil p[v["sf"]]=nil p[wz]=false p["_AllowLegitUiGuardCall"]=nil end
local OC,yC=pcall(hC)if not OC then warn("[FarmShop] InitAPI Error: "..tostring(yC))end
end
zT:AddTask("Initializing core",function(H)Z["wait"](.5)end,1)zT:AddTask("Preloading assets",function(H)
local P=false Z["spawn"](function()pcall(function()A:PreloadAsync(ET:GetDescendants())end)P=true end)
local r=os["clock"]()while not P and os["clock"]()-r<6 do Z["wait"](.1)end
H(1)end,2)zT:AddTask("Detecting platform",function(H)Z["wait"](.4)end,1)zT:AddTask("Loading farm engine",function(H)
local P=shared["FarmShop"]if P then 
local H=(getgenv and getgenv())or _G 
local r=rawget(H,"__vxSess")
local e=rawget(H,"__vxRealTask")or Z 
local z=false e["spawn"](function()pcall(function()if P["Unload"]then P["Unload"]()end
end)pcall(function()if P["Hub"]then P["Hub"]["_farmOffBy"]="rerun-old-copy"end
if P["SetFarm"]then P["SetFarm"](false,nil,true)end
end)z=true end)
local R=os["clock"]()while not z and os["clock"]()-R<3 do H["__vxSess"]=r e["wait"](.1)end
H["__vxSess"]=r end
shared["FarmShop"]=nil pcall(function()(getgenv())["FarmShop"]=nil end)Z["spawn"](Fz)
local r=os["clock"]()while not shared["FarmShop"]and os["clock"]()-r<p["EngineWait"]do H(math["clamp"](((os["clock"]()-r))/p["EngineWait"],0,.9),"Waiting for farm engine...")Z["wait"](.2)end
gz(shared["FarmShop"])
local e,z=pcall(wT["buildKaiTan"],shared["FarmShop"])if not e then warn("[KaiTan]",z)end
H(1)end,4)zT:AddTask("Building features",function(H)Z["wait"](.6)end,2)zT:AddTask("Finalizing",function(H)Z["wait"](.4)end,1)zT:OnReady(function()for H,w in ipairs(CT)do w:_setLocked(false)end
sT["BackgroundColor3"]=g["Good"]end)
Z["spawn"](function()
	zT:Start()
	zT:Wait()
	dz=true
	pcall(function()wT:SelectTab(Az)end)
	wT:Notify(p["Name"].." ready","All modules loaded successfully.",3,g["Good"])
end)
end
__RunVX()

end
do
	local ok,err=xpcall(Module.Init,debug.traceback)
	if not ok then warn("[MahanakhonRacing] "..tostring(err)) end
end
return Module
