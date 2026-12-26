local Flexozy = (function()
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
end)()

local LOGO_ID = "70769117780882"

local function MakeUI()
    local Library = { Options = {} }
    local unloadFn
    local W = Flexozy:CreateWindow({
        Title = "ถนนพระเครื่อง",
        SubTitle = "Amulet Street",
        Logo = "rbxthumb://type=Asset&id=" .. LOGO_ID .. "&w=150&h=150",
        Language = "TH",
        ConfigName = "AmuletStreet",
        OnUnload = function()
            if unloadFn then unloadFn() end
        end,
    })

    local icons = {
        zap = Flexozy.Icons.Zap, store = Flexozy.Icons.Grid, shovel = Flexozy.Icons.Refresh,
        ["map-pin"] = Flexozy.Icons.Teleport, user = Flexozy.Icons.Eye,
    }

    local function WrapGroup(g)
        local box = {}
        function box:AddToggle(id, o)
            local t = g:Toggle({ Title = o.Text, Desc = o.Description, Default = o.Default, Callback = o.Callback })
            Library.Options[id] = { SetValue = function(_, v) t.Set(v) end }
            return Library.Options[id]
        end
        function box:AddSlider(id, o)
            local s = g:Slider({
                Title = o.Text, Min = o.Min, Max = o.Max, Default = o.Default,
                Step = 10 ^ -(o.Rounding or 0), Callback = o.Callback,
            })
            Library.Options[id] = { SetValue = function(_, v) s.Set(v) end }
            return Library.Options[id]
        end
        function box:AddButton(o)
            return g:Button({ Title = o.Text, Callback = o.Func })
        end
        function box:AddLabel(text)
            local l = g:Label(text)
            return { SetText = function(_, t) l.Set(t) end }
        end
        return box
    end

    local Window = {}
    function Window:AddTabSection(name)
        W:Section(name)
    end
    function Window:AddTab(title, icon)
        local tab = W:Tab({ Title = title, Icon = icons[icon] })
        return {
            AddLeftGroupbox = function(_, name) return WrapGroup(tab:Group(name, "Left")) end,
            AddRightGroupbox = function(_, name) return WrapGroup(tab:Group(name, "Right")) end,
        }
    end
    function Window:Start()
        local tab = W:Tab({ Title = { EN = "UI Settings", TH = "ตั้งค่า UI" }, Icon = Flexozy.Icons.Settings })
        W:BuildSettings(tab)
    end

    Library.Window = Window
    function Library:T(en, th) return { EN = en, TH = th } end
    function Library:Notify(title, msg, duration)
        W:Notify({ Title = title, Content = msg, Duration = duration })
    end
    function Library:OnUnload(fn) unloadFn = fn end
    function Library:Unload() W:Unload() end
    function Library:StartClean() end
    return Library
end

local Module = {}

function Module.Init()
local genv = (getgenv and getgenv()) or _G

if type(genv.ThanonPhraUnload) == "function" then
    pcall(genv.ThanonPhraUnload)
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

Library = MakeUI()
Library:OnUnload(Unload)
genv.ThanonPhraUnload = function() Library:Unload() end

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

Module.Init()

return Module
