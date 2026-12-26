--[[
    Nexus | Lineage I (สายอาชีวะ)
    Module pattern: return table with Init(Window, WindUI)

    โมดูลนี้สร้างหน้าต่าง Nexus UI ของตัวเอง (ฝัง UI ไว้ในไฟล์นี้ ไม่ใช้ WindUI แล้ว)
    มีแท็บ: Home / ออโต้ฟาร์ม / ESP มองทะลุ / Settings
    พารามิเตอร์ Window, WindUI ของ Init ถูกเมินไว้เพื่อให้เข้ากับตัวโหลดเดิม
    เพิ่มใน maps.lua:  [PLACE_ID] = "games/lineage.lua", -- Lineage I
--]]

local Module = {}
print("[Nexus] lineage.lua โหลดแล้ว")

-- ============================================================
-- Nexus UI (ฝังไว้ในไฟล์)
-- ============================================================
local function LoadNexusUI()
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

local Nexus = {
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
    Accent = Nexus.Accents.Silver,
    Danger = C(239, 68, 68),
    Warn   = C(245, 158, 11),
    Ok     = C(34, 197, 94),
}

-- ============================================================
-- Sounds (same click + notify sound as the key system)
-- ============================================================
local CLICK_URL = "https://gitlab.com/PrismSoftworks/novoline/-/raw/main/assets/click.mp3"
local CLICK_FILE = "Nexus/flexozy_click.mp3"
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
            if isfolder and not isfolder("Nexus") and makefolder then makefolder("Nexus") end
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
        clickSound.Name = "NexusClick"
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
    snd.Name = "NexusNotify"
    snd.SoundId = "rbxassetid://255881176"
    snd.Volume = vol or 0.5
    snd.RollOffMaxDistance = 0
    pcall(function() snd.Parent = SoundService end)
    pcall(function() snd:Play() end)
    Debris:AddItem(snd, 4)
end
Nexus.PlayClick = playClick
Nexus.PlayNotify = playNotify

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
    if ic == nil or ic == "" then return Nexus.Icons.Grid end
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
    if type(c) == "string" then return Nexus.Accents[c], c end
    if typeof(c) == "Color3" then return c, nil end
    return nil
end
function Nexus:CreateWindow(cfg)
    cfg = cfg or {}
    local title  = cfg.Title or "Nexus"
    local sub    = cfg.SubTitle or "Script Hub"
    local mono   = cfg.Monogram or "FX"
    local size   = cfg.Size or Vector2.new(720, 520)
    local HEADER = 66
    local startAccent, startName = ToColor(cfg.Accent or "Silver")
    T.Accent = startAccent or Nexus.Accents.Silver
    local W = {
        Tabs = {}, Conns = {}, Updaters = {}, ThemeFns = {},
        Flags = {}, Setters = {}, Defaults = {},
        Key = cfg.ToggleKey or Enum.KeyCode.RightControl,
        UserScale = 1, AutoFit = true, AutoSave = cfg.AutoSave ~= false,
        ConfigName = cfg.ConfigName or "default", Folder = cfg.Folder or "Nexus",
        NotifyEnabled = true, AccentName = startName or "Silver",
        Lang = NormLang(cfg.Language), LangScope = NormScope(cfg.LanguageScope), LangFns = {}, Dict = { EN = {}, TH = {} },
        Shown = true, Listening = false, Version = Nexus.Version, Maximized = false,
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
            writefile(cfgPath(name), HttpService:JSONEncode({ Version = Nexus.Version, Flags = W.Flags }))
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
    pcall(function() local o = parent:FindFirstChild("Nexus_UI") if o then o:Destroy() end end)
    local Gui = New("ScreenGui", {
        Name = "Nexus_UI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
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
            Title = "Accent color", Options = Nexus.AccentNames, Default = W.AccentName, Flag = "UI.Accent",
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
        ab:Label("Nexus UI v" .. Nexus.Version)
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
            current = current or cfg.ScriptVersion or Nexus.Version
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
pcall(function() if getgenv then getgenv().Nexus = Nexus end end)
return Nexus
end


-- ============================================================
-- ออโต้ช่าง (Mechanic) : engine ทำงานเบื้องหลัง ควบคุมจากสวิตช์ใน UI
-- deps.on(key)   -> true เมื่อสวิตช์ใน UI เปิดอยู่ (รวม MasterOn)
-- deps.turnOff() -> ปิดสวิตช์ MechFarm ใน UI (ใช้ตอนหยุดเอง เช่น ครบจำนวน / พลาดติดกัน)
-- ============================================================
local function CreateMechanicEngine(deps)
    local Players = game:GetService("Players")
    local RS = game:GetService("ReplicatedStorage")
    local PPS = game:GetService("ProximityPromptService")
    local PathfindingService = game:GetService("PathfindingService")
    local RunService = game:GetService("RunService")
    local GuiService = game:GetService("GuiService")
    local VIM
    do
        local ok, svc = pcall(function() return game:GetService("VirtualInputManager") end)
        if ok then VIM = svc end
    end
    local lp = Players.LocalPlayer
    local on, turnOff = deps.on, deps.turnOff

    local CFG = {
        LogFile = "mechanic_auto_log.txt",
        AutoHire = true,
        WalkToNpc = true,
        CollectEveryJobs = 3,
        MaxJobs = 0,
        MaxFails = 6,
        NpcFallbackPos = Vector3.new(1920.69, 3.91, -1039.82),
        NoclipToNpc = false,
        Sprint = true,
        SprintKey = Enum.KeyCode.LeftShift,
        SprintMinDist = 12,
        StaminaMin = 0.55,
        StaminaResume = 0.8,
        StaminaFullPx = 256,
        SprintBudget = 25,
        RecoverRate = 1.5,
    }
    local SITE_KEY = { EngineSite = "MechEngine", OilSite = "MechOil", WheelSite = "MechWheel", Sweep1Site = "MechSweep" }

    local statusText = "พร้อม"
    local running = true
    local manual = false   -- กดสมัครงานจากปุ่มใน UI (ทำได้แม้สวิตช์ฟาร์มปิด)
    local ready = false    -- instance ของเกมโหลดครบแล้ว
    local mech, MiniGame, MiniGameDone, gui, mgui, carRoot
    local state = {
        employed = false,
        earnings = 0, jobs = 0,
        miniCount = 0, miniSite = nil, miniDone = 0, triggered = 0,
        openGui = nil,
        zoneWarn = false,
        lastNotif = "",
    }
    local function alive() return running and (manual or on("MechFarm")) end

    pcall(writefile, CFG.LogFile, "")
    local function log(...)
        local a = table.pack(...)
        local p = {}
        for i = 1, a.n do p[i] = tostring(a[i]) end
        local line = string.format("[%0.1f] %s", os.clock(), table.concat(p, " | "))
        print(line)
        if appendfile then pcall(appendfile, CFG.LogFile, line .. "\n") end
    end

    -- ===== ตัวช่วย =====
    local function waitFor(cond, timeout)
        local t0 = os.clock()
        while os.clock() - t0 < timeout do
            if not alive() then return false end
            if cond() then return true end
            task.wait(0.05)
        end
        return false
    end

    local function fire(signal)
        if not getconnections then return false end
        local n = 0
        for _, c in ipairs(getconnections(signal)) do
            pcall(function() c:Fire() end)
            n += 1
        end
        return n > 0
    end

    local function posOf(inst)
        if not inst then return nil end
        if inst:IsA("BasePart") then return inst.Position end
        if inst:IsA("Attachment") then return inst.WorldPosition end
        if inst:IsA("Model") then return inst:GetPivot().Position end
    end

    local function promptPos(p)
        return posOf(p.Parent) or posOf(p:FindFirstAncestorOfClass("Model"))
    end

    local function getChar()
        local c = lp.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 then return hum, root end
    end

    local function flatDist(a, b)
        return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
    end

    -- ===== ทะลุแมพ =====
    -- ปิด CanCollide + CanTouch ทุกชิ้นของตัวละครทุกเฟรม (Stepped + Heartbeat กัน Humanoid เปิดคืน)
    local noclipConns = {}
    local function applyNoclip()
        local c = lp.Character
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = false
                p.CanTouch = false
            end
        end
    end
    local function setNoclip(on)
        if on and #noclipConns == 0 then
            applyNoclip()
            noclipConns[1] = RunService.Stepped:Connect(applyNoclip)
            noclipConns[2] = RunService.Heartbeat:Connect(applyNoclip)
        elseif not on and #noclipConns > 0 then
            for _, c in ipairs(noclipConns) do c:Disconnect() end
            noclipConns = {}
            local c = lp.Character
            if c then
                for _, p in ipairs(c:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanTouch = true end
                end
            end
        end
    end
    local function isNoclip() return #noclipConns > 0 end

    -- ===== วิ่ง + หลอดกำลัง =====
    local staminaBar, staminaBox
    local lastScan = -100
    local function findStaminaBar()
        if staminaBar and staminaBar.Parent then return staminaBar end
        if os.clock() - lastScan < 5 then return nil end
        lastScan = os.clock()
        for _, d in ipairs(gui:GetDescendants()) do
            if d.Name == "StaminaBar" and d:IsA("GuiObject") then
                staminaBar = d
                staminaBox = gui:FindFirstChild("StaminaContainer", true)
                log("stamina", "พบหลอด", d:GetFullName())
                return d
            end
        end
        log("stamina", "ไม่พบ StaminaBar ใช้โมเดลสำรองตามเวลา")
    end

    local sprintUsed, sprintKeyDown, sprintLogs, triedKeypress = 0, false, 0, false

    local function stamina()
        local bar = findStaminaBar()
        if bar then
            local full = CFG.StaminaFullPx
            if staminaBox and staminaBox.AbsoluteSize.X > 10 then full = staminaBox.AbsoluteSize.X - 4 end
            return math.clamp(bar.AbsoluteSize.X / full, 0, 1)
        end
        return 1 - math.clamp(sprintUsed / CFG.SprintBudget, 0, 1)
    end

    RunService.Heartbeat:Connect(function(dt)
        if sprintKeyDown then
            sprintUsed += dt
        else
            sprintUsed = math.max(0, sprintUsed - dt * CFG.RecoverRate)
        end
    end)

    local function sprintSet(on)
        if on == sprintKeyDown then return end
        sprintKeyDown = on
        local sent = false
        if VIM then
            sent = pcall(function() VIM:SendKeyEvent(on, CFG.SprintKey, false, game) end)
        end
        if (not sent or triedKeypress) and keypress and CFG.SprintKey == Enum.KeyCode.LeftShift then
            pcall(on and keypress or keyrelease, 0xA0)
        end
        if on and sprintLogs < 4 then
            sprintLogs += 1
            task.delay(0.8, function()
                local h = getChar()
                if h and sprintKeyDown then
                    log("sprint", "WalkSpeed", h.WalkSpeed, "stamina", string.format("%.2f", stamina()))
                    if h.WalkSpeed < 12 and keypress and not triedKeypress and CFG.SprintKey == Enum.KeyCode.LeftShift then
                        triedKeypress = true
                        log("sprint", "VIM ไม่ได้ผล ลอง keypress")
                        pcall(keypress, 0xA0)
                    end
                end
            end)
        end
    end

    local sprintOK = true
    local function sprintGuard(dist)
        if not CFG.Sprint or dist < CFG.SprintMinDist then sprintSet(false) return end
        local s = stamina()
        if sprintOK and s <= CFG.StaminaMin then
            sprintOK = false
            log("sprint", "หลอดต่ำ -> เดินแทน", string.format("%.2f", s))
        elseif not sprintOK and s >= CFG.StaminaResume then
            sprintOK = true
            log("sprint", "หลอดฟื้น -> วิ่งต่อ", string.format("%.2f", s))
        end
        sprintSet(sprintOK)
    end

    -- ทะลุด้วยฟิสิกส์ปกติ: ปิดการชนที่ตัวละคร แล้วสั่ง Humanoid เดินตรงไป (เซิร์ฟเวอร์เห็นเป็นการเคลื่อนที่ธรรมดา ไม่ใช่การวาป)
    -- ถ้าโดนเซิร์ฟเวอร์ดึงกลับ (ตำแหน่งกระโดดถอยหลัง) -> log พิกัด แล้วเลิกทะลุ ใช้ Pathfinding แทนตั้งแต่ครั้งต่อไป
    local banded = 0
    local function walkStraight(goal, tol, timeout)
        tol = tol or 2
        local h0, r0 = getChar()
        if not h0 then return false end
        log("walk", "ทะลุตรงไป", string.format("(%.0f,%.0f)->(%.0f,%.0f)", r0.Position.X, r0.Position.Z, goal.X, goal.Z),
            "ระยะ", string.format("%.1f", flatDist(r0.Position, goal)))
        local t0, lastTrace = os.clock(), os.clock()
        local prev = r0.Position
        local chkPos, chkT = r0.Position, os.clock()
        local bounced = false
        while alive() and os.clock() - t0 < (timeout or 25) do
            local h, root = getChar()
            if not h then break end
            local pos = root.Position
            -- ตรวจโดนดึงกลับ: ตำแหน่งกระโดดไกลในเฟรมเดียว และห่างเป้าหมายมากขึ้น
            if (pos - prev).Magnitude > 7 and flatDist(pos, goal) > flatDist(prev, goal) + 5 then
                banded += 1
                bounced = true
                log("rubberband", "โดนดึงกลับ จาก", string.format("(%.1f,%.1f,%.1f)", prev.X, prev.Y, prev.Z),
                    "เป็น", string.format("(%.1f,%.1f,%.1f)", pos.X, pos.Y, pos.Z), "ครั้งที่", banded)
                break
            end
            prev = pos
            local d = flatDist(pos, goal)
            if d <= tol then break end
            sprintGuard(d)
            h:MoveTo(Vector3.new(goal.X, pos.Y, goal.Z))
            if os.clock() - lastTrace > 1 then
                lastTrace = os.clock()
                log("trace", string.format("(%.1f,%.1f,%.1f)", pos.X, pos.Y, pos.Z), "เหลือ", string.format("%.1f", d))
            end
            if os.clock() - chkT > 1.5 then
                if flatDist(pos, chkPos) < 1 then
                    log("walk", "ไม่ขยับ", string.format("(%.0f,%.0f)", pos.X, pos.Z))
                    h.Jump = true
                end
                chkPos, chkT = pos, os.clock()
            end
            task.wait()
        end
        sprintSet(false)
        if bounced and banded >= 2 then
            log("walk", "โดนดึงกลับซ้ำ -> เลิกทะลุ ใช้ Pathfinding แทน")
            setNoclip(false)
        end
        local _, root = getChar()
        local ok = root ~= nil and flatDist(root.Position, goal) <= tol
        log("walk", "ถึงจุด", ok, root and string.format("เหลือ %.1f", flatDist(root.Position, goal)) or "")
        return ok
    end

    local function useNoclip() return isNoclip() and banded < 2 end

    -- ===== นำทาง: วิ่งตามเส้นทางสั้นที่สุด (Pathfinding) + หลบสิ่งกีดขวางเอง =====
    -- ถูกขวาง/ติด -> กระโดด + ก้าวหลบข้าง + คำนวณเส้นทางใหม่ (เปลี่ยนขนาดตัวทุกครั้งที่ลองใหม่)
    local AGENT_RADII = { 2, 1.2, 3 }

    local function rayParams()
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character }
        return rp
    end

    -- ไม่มีเส้นทาง: เดินเข้าหาเป้าหมายโดยยิงเรย์ดูข้างหน้า ถ้ามีของขวางเบนไปทางที่โล่ง
    local function steerTo(goal, tol, secs)
        local t0 = os.clock()
        local rp = rayParams()
        while alive() and os.clock() - t0 < secs do
            local hum, root = getChar()
            if not hum then return end
            local d = flatDist(root.Position, goal)
            if d <= tol then return end
            sprintGuard(d)
            local dir = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z).Unit
            local origin = root.Position - Vector3.new(0, 1, 0)
            local chosen = dir
            for _, ang in ipairs({ 0, 40, -40, 80, -80, 130, -130 }) do
                local rot = CFrame.Angles(0, math.rad(ang), 0)
                local try = rot:VectorToWorldSpace(dir)
                if not workspace:Raycast(origin, try * 5, rp) then chosen = try break end
            end
            hum:MoveTo(root.Position + chosen * 6)
            task.wait(0.1)
        end
    end

    -- กระโดดข้ามของเตี้ย ๆ (แม่แรง ยาง โต๊ะ): เรย์ระดับเท้าชนแต่ระดับหัวโล่ง -> กระโดด (เช็ค 3 ทิศข้างหน้า)
    local lastJump = 0
    local function autoJump(hum, r, toward)
        if os.clock() - lastJump < 0.5 then return end
        local md = hum.MoveDirection
        local dir
        if md.Magnitude > 0.1 then
            dir = Vector3.new(md.X, 0, md.Z).Unit
        elseif toward then
            local v = Vector3.new(toward.X - r.Position.X, 0, toward.Z - r.Position.Z)
            if v.Magnitude > 0.1 then dir = v.Unit end
        end
        if not dir then return end
        local rp = rayParams()
        local lowO = r.Position - Vector3.new(0, 2.2, 0)
        local highO = r.Position + Vector3.new(0, 2.5, 0)
        for _, ang in ipairs({ 0, 25, -25 }) do
            local dv = CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(dir)
            if workspace:Raycast(lowO, dv * 3.5, rp) and not workspace:Raycast(highO, dv * 3.5, rp) then
                hum.Jump = true
                lastJump = os.clock()
                return
            end
        end
    end

    -- แกะตัวละครออกจากของที่ติด: เลือกทิศที่โล่ง (ซ้าย/ขวา/ถอยหลัง) แล้วถอยออกไป ยิ่งติดซ้ำยิ่งถอยไกล
    local function unstick(hum, r, toward, level)
        local rp = rayParams()
        local d = Vector3.new(toward.X - r.Position.X, 0, toward.Z - r.Position.Z)
        d = d.Magnitude > 0.1 and d.Unit or r.CFrame.LookVector
        local right = Vector3.new(-d.Z, 0, d.X)
        local dist = level >= 4 and 7 or (level >= 3 and 5.5 or 4)
        local cands = { right, -right, -d, (right - d).Unit, (-right - d).Unit }
        if math.random() < 0.5 then cands[1], cands[2] = cands[2], cands[1] end
        local pick
        for _, c in ipairs(cands) do
            if not workspace:Raycast(r.Position - Vector3.new(0, 2, 0), c * (dist + 1), rp)
                and not workspace:Raycast(r.Position, c * (dist + 1), rp) then
                pick = c
                break
            end
        end
        pick = pick or -d
        log("nav", "หลบสิ่งกีดขวาง ระดับ", level)
        hum.Jump = true
        hum:MoveTo(r.Position + pick * dist)
        local t0, p0 = os.clock(), r.Position
        while alive() and os.clock() - t0 < 0.9 and flatDist(r.Position, p0) < dist * 0.7 do task.wait(0.05) end
    end

    local function navigate(goal, tol, timeout, assist, isDone)
        tol = tol or 2
        local function reached(pos)
            if isDone then return isDone(pos) end
            return flatDist(pos, goal) <= tol
        end
        timeout = timeout or 40
        local t0 = os.clock()
        local attempt = 0
        -- assist: ถ้าเข้าใกล้เป้าหมายไม่ได้เลยเกิน 3.5 วิ (เดินวน) -> ยอมแพ้จุดนี้ ไปจุดถัดไป
        -- เดินวน = ใน 4 วิ ตัวละครไม่ได้ออกห่างจากจุดเดิมเกิน 3 หน่วย (ไม่วัดระยะถึงเป้าหมาย เพราะต้องเดินอ้อมกำแพงได้)
        local anchorP, anchorT = nil, os.clock()
        local stuckN, stuckAnchor, circleN = 0, nil, 0
        local function circling(pos)
            if not anchorP or flatDist(pos, anchorP) > 3 then anchorP, anchorT = pos, os.clock() return false end
            return assist and os.clock() - anchorT > 4
        end
        while alive() and os.clock() - t0 < timeout do
            local hum, root = getChar()
            if not hum then return false end
            if reached(root.Position) then return true end
            pcall(function() hum.AutoJumpEnabled = true end)
            attempt += 1

            local path = PathfindingService:CreatePath({
                AgentRadius = AGENT_RADII[(attempt - 1) % #AGENT_RADII + 1],
                AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
            })
            local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
            if assist then
                log("nav", "path", ok and tostring(path.Status) or "error", "ครั้งที่", attempt,
                    "เหลือ", string.format("%.1f", flatDist(root.Position, goal)))
            end
            local replan = false
            local giveUp = false

            if ok and path.Status == Enum.PathStatus.Success then
                local blocked = false
                local conn = path.Blocked:Connect(function() blocked = true end)
                local wps = path:GetWaypoints()
                for i = 2, #wps do
                    if not alive() or blocked then break end
                    local wp = wps[i]
                    if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
                    hum:MoveTo(wp.Position)
                    local tw, lastP, lastT = os.clock(), root.Position, os.clock()
                    while alive() and not blocked and os.clock() - tw < 3 do
                        local _, r = getChar()
                        if not r then break end
                        sprintGuard(flatDist(r.Position, goal))
                        autoJump(hum, r, wp.Position)
                        if circling(r.Position) then
                            circleN += 1
                            if circleN >= 2 then
                                log("nav", "เดินวนไม่เข้าใกล้เป้าหมาย -> ยอมแพ้จุดนี้", string.format("(%.0f,%.0f)", r.Position.X, r.Position.Z))
                                hum.Jump = true
                                giveUp = true
                                break
                            end
                            log("nav", "เดินวน -> ลองหลบแรง ๆ ก่อน")
                            unstick(hum, r, wp.Position, 4)
                            anchorP = nil
                            replan = true
                            break
                        end
                        if flatDist(r.Position, wp.Position) <= 2.5 then break end
                        if reached(r.Position) then break end
                        -- ติด: แทบไม่ขยับใน 0.45 วิ -> ครั้งแรกกระโดด / ครั้งต่อไปถอยหลบทีละขั้น แล้วคำนวณเส้นทางใหม่
                        if os.clock() - lastT > 0.45 then
                            if flatDist(r.Position, lastP) < 0.25 and flatDist(r.Position, wp.Position) > 2.5 then
                                if not stuckAnchor or flatDist(r.Position, stuckAnchor) > 4 then stuckN = 0 end
                                stuckAnchor = r.Position
                                stuckN += 1
                                log("nav", "ติด ครั้งที่", stuckN, string.format("(%.0f,%.0f)", r.Position.X, r.Position.Z))
                                if stuckN == 1 then
                                    hum.Jump = true
                                    hum:MoveTo(wp.Position)
                                else
                                    unstick(hum, r, wp.Position, stuckN)
                                    replan = true
                                    break
                                end
                            end
                            lastP, lastT = r.Position, os.clock()
                        end
                        task.wait(0.05)
                    end
                    if replan or giveUp then break end
                    local _, r = getChar()
                    if r and reached(r.Position) then break end
                end
                conn:Disconnect()
                if giveUp then return false end
                if blocked then log("nav", "เส้นทางถูกขวาง -> คำนวณใหม่") end
            else
                log("nav", "หาเส้นทางไม่ได้ ครั้งที่", attempt, "-> เดินหลบสิ่งกีดขวางเอง")
                steerTo(goal, isDone and 1.5 or tol, 3)
            end
        end
        local _, root = getChar()
        return root ~= nil and reached(root.Position)
    end

    local function walkToInner(goal, tol, timeout, assist)
        return navigate(goal, tol, timeout, assist)
    end

    local function walkTo(goal, tol, timeout, assist)
        local r = walkToInner(goal, tol, timeout, assist)
        sprintSet(false)
        return r
    end

    local function faceTo(pos)
        local _, root = getChar()
        if root then
            pcall(function()
                root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
            end)
        end
    end

    local function holdPrompt(p)
        local before = state.triggered
        p:InputHoldBegin()
        task.wait(p.HoldDuration + 0.15 + math.random() * 0.1)
        p:InputHoldEnd()
        if waitFor(function() return state.triggered > before end, 1.5) then return true end
        if fireproximityprompt then
            pcall(fireproximityprompt, p)
            return waitFor(function() return state.triggered > before end, 1.5)
        end
        return false
    end

    -- ===== UI ของเกม (mechanicUI) =====
    local function ui(...)
        local o = gui:FindFirstChild("mechanicUI")
        for _, n in ipairs({ ... }) do o = o and o:FindFirstChild(n) end
        return o
    end
    local function closeJobGui()
        local c = ui("MainFrame", "Header", "CloseBtn")
        if c then fire(c.MouseButton1Click) end
    end

    -- ===== จุดซ่อมเครื่องยนต์ =====
    local SITE_NAMES = { "EngineSite", "OilSite", "WheelSite", "Sweep1Site" }
    local function siteNameOf(prompt)
        local full = prompt:GetFullName()
        for _, n in ipairs(SITE_NAMES) do
            if on(SITE_KEY[n]) and full:find("." .. n .. ".", 1, true) then return n end
        end
    end

    local function engineSites(includeDisabled)
        local list = {}
        local _, root = getChar()
        for _, d in ipairs(carRoot:GetDescendants()) do
            if d:IsA("ProximityPrompt") and (includeDisabled or d.Enabled) then
                local name = siteNameOf(d)
                local p = name and promptPos(d)
                if p and root then
                    list[#list + 1] = { prompt = d, pos = p, name = name, dist = (root.Position - p).Magnitude }
                end
            end
        end
        table.sort(list, function(a, b) return a.dist < b.dist end)
        return list
    end

    -- จุดยืน: เครื่องยนต์ใช้จุดฝั่งตะวันตก (ตามล็อกจริง) / จุดอื่นใช้วงรอบจุดซ่อม เรียงจากจุดที่ใกล้ตัวที่สุด
    local OFFSETS = {
        Vector3.new(-3, 0, 0), Vector3.new(-2.6, 0, 2.6), Vector3.new(-2.6, 0, -2.6),
        Vector3.new(-3.5, 0, 0), Vector3.new(0, 0, 3.5), Vector3.new(0, 0, -3.5),
    }
    local function standSpots(sitePos, name)
        local t = {}
        if name == "EngineSite" or not name then
            for i, o in ipairs(OFFSETS) do t[i] = sitePos + o end
            return t
        end
        for _, r in ipairs({ 3.2, 2.2 }) do
            for k = 0, 7 do
                local ang = math.rad(k * 45)
                t[#t + 1] = Vector3.new(sitePos.X + math.cos(ang) * r, sitePos.Y, sitePos.Z + math.sin(ang) * r)
            end
        end
        local _, root = getChar()
        if root then
            table.sort(t, function(x, y) return flatDist(x, root.Position) < flatDist(y, root.Position) end)
        end
        return t
    end

    local function goWorkArea()
        local sites = engineSites(true)
        if sites[1] then
            statusText = "กลับเข้าเขตงาน"
            local site = sites[1]
            local spot = standSpots(site.pos, site.name)[1]
            if useNoclip() then
                walkStraight(spot, 2, 25)
            else
                -- เข้าใกล้จุดซ่อมในระยะ 5 หน่วยก็พอ (กลับเข้าเขตงานเร็ว ไม่ต้องเป๊ะ) ไม่เดินวนเกิน 15 วิ
                navigate(spot, 2, 15, true, function(p) return (p - site.pos).Magnitude <= 5 end)
                sprintSet(false)
            end
        end
    end

    -- ===== สมัครงาน =====
    local function findNpcPrompt()
        local npc = carRoot:FindFirstChild("NPC")
        local jn = npc and npc:FindFirstChild("JobNPC")
        local hrp = jn and jn:FindFirstChild("HumanoidRootPart")
        return hrp and hrp:FindFirstChildWhichIsA("ProximityPrompt")
    end

    local function collect()
        local ok, r1, r2 = pcall(function() return mech.Collect:InvokeServer() end)
        log("Collect", ok, r1, r2)
    end

    local function hireFlowInner()
        local p = findNpcPrompt()
        local npcPos = (p and promptPos(p)) or CFG.NpcFallbackPos
        local range = p and p.MaxActivationDistance or 5
        state.openGui = nil
        if p then pcall(function() p.RequiresLineOfSight = false end) end

        local opened = false
        for attempt = 1, 2 do
            if not alive() or opened then break end
            if CFG.WalkToNpc then
                statusText = "เดินไปสมัครงาน"
                local reached = walkTo(npcPos, math.max(2, range - 2.5), 45, true)
                local _, rr = getChar()
                log("hire", "เดินไปหา NPC", reached, "ครั้งที่", attempt,
                    rr and string.format("ที่ (%.0f,%.0f) ห่าง NPC %.1f", rr.Position.X, rr.Position.Z, flatDist(rr.Position, npcPos)) or "")
            end
            if not alive() then break end
            if p then
                statusText = "คุยกับ NPC"
                faceTo(npcPos)
                local trig = holdPrompt(p)
                opened = trig and waitFor(function() return state.openGui ~= nil end, 2.5)
                log("hire", "prompt NPC", trig, "openGui", opened)
            end
        end
        if not alive() then return false end

        if state.openGui and state.openGui.emp then
            state.employed = true
            log("hire", "เป็นพนักงานอยู่แล้ว เงินค้าง", state.openGui.earn)
        else
            statusText = "กดสมัครงาน"
            local hb = ui("MainFrame", "HirePage", "HireBtn")
            if hb then fire(hb.MouseButton1Click) end
            task.wait(0.3)
            local ok, r1, r2 = pcall(function() return mech.Hire:InvokeServer() end)
            log("Hire", ok, r1, r2)
            if ok then state.employed = true end
        end
        closeJobGui()

        if not state.employed then return false end

        if CFG.NoclipToNpc and banded < 2 then setNoclip(true) end
        goWorkArea()
        if state.earnings > 0 then collect() end
        return state.employed
    end

    local function hireFlow()
        if CFG.NoclipToNpc and banded < 2 then setNoclip(true) end
        local ok, r = pcall(hireFlowInner)
        setNoclip(false)
        sprintSet(false)
        if not ok then log("hire", "error", r) return false end
        return r
    end

    -- ===== มินิเกมเครื่องยนต์ =====
    local function highlighted(bolt)
        for i = 1, 3 do
            local b = bolt:FindFirstChild("BoltBtn" .. i)
            if b then
                local c = b.BackgroundColor3
                if math.abs(c.R * 255 - 200) < 3 and math.abs(c.G * 255 - 160) < 3 and math.abs(c.B * 255 - 40) < 3 then
                    return b
                end
            end
        end
    end

    local function playEngine(doneBefore)
        local frame = mgui:WaitForChild("EngineFrame")
        task.wait(0.8)
        local oil = frame:FindFirstChild("OilFrame")
        local oilBtn = oil and oil:FindFirstChild("OilBtn")
        local bolt = frame:FindFirstChild("BoltFrame2")
        if not (oilBtn and bolt) then return false, "ไม่พบปุ่มมินิเกม" end

        statusText = "เติมน้ำมัน"
        if not fire(oilBtn.MouseButton1Down) then return false, "กดปุ่มน้ำมันไม่ได้ (getconnections?)" end
        if not waitFor(function() return bolt.Visible end, 12) then return false, "ขั้นน้ำมันไม่จบ" end

        statusText = "กดน็อต"
        local t0 = os.clock()
        local sl = frame:FindFirstChild("StatusLabel")
        while alive() and os.clock() - t0 < 20 and state.miniDone <= doneBefore do
            if sl and sl.Text:find("เสร็จ") then break end
            local btn = highlighted(bolt)
            if btn then
                task.wait(0.15 + math.random() * 0.2)
                fire(btn.MouseButton1Click)
                task.wait(0.25)
            else
                task.wait(0.1)
            end
        end
        return true
    end

    -- ===== มินิเกมจุดอื่น (ใช้ UI/สัญญาณของเกมเอง ไม่ส่ง MiniGameInput/MiniGameDone เอง) =====
    -- เติมน้ำมัน: เกมนับเมื่อ "กลางกระป๋อง" อยู่ห่างท่อไม่เกิน 60px แล้วส่งอินพุตเองทุกเฟรม -> เราแค่ย้ายกระป๋องไปทับท่อ
    local function playOil(doneBefore)
        local frame = mgui:WaitForChild("OilFrame")
        task.wait(0.8)
        local can, spout = frame:FindFirstChild("CanLabel"), frame:FindFirstChild("SpoutLabel")
        if not (can and spout) then return false, "ไม่พบกระป๋อง/ท่อน้ำมัน" end
        statusText = "เทน้ำมัน"
        local t0 = os.clock()
        while alive() and os.clock() - t0 < 25 and state.miniDone <= doneBefore do
            local sl = frame:FindFirstChild("StatusLabel")
            if sl and sl.Text:find("เต็ม") then break end
            local cc = can.AbsolutePosition + can.AbsoluteSize * 0.5
            local sc = spout.AbsolutePosition + spout.AbsoluteSize * 0.5
            local diff = sc - cc
            if diff.Magnitude > 12 then
                can.Position = can.Position + UDim2.fromOffset(diff.X, diff.Y)
            end
            task.wait(0.1)
        end
        return true
    end

    -- ล้อ: น็อต 4 ตัว กดค้างตัวละ ~3 วิ กดพร้อมกันได้ -> ยิงสัญญาณกดค้างทุกตัวซ้ำ ๆ จนครบ
    local function playWheel(doneBefore)
        local frame = mgui:WaitForChild("WheelFrame")
        task.wait(0.8)
        local bolts = {}
        for i = 1, 4 do
            local b = frame:FindFirstChild("BoltBtn" .. i)
            if b then bolts[#bolts + 1] = b end
        end
        if #bolts == 0 then return false, "ไม่พบน็อตล้อ" end
        statusText = "ขันน็อตล้อ"
        local t0 = os.clock()
        while alive() and os.clock() - t0 < 25 and state.miniDone <= doneBefore do
            local sl = frame:FindFirstChild("StatusLabel")
            if sl and (sl.Text:find("4 / 4") or sl.Text:find("ครบ")) then break end
            for _, b in ipairs(bolts) do fire(b.MouseButton1Down) end
            task.wait(0.4)
        end
        return true
    end

    -- เช็ดกระจก: เกมต้อง "กดค้าง + ขยับเมาส์" -> ยิงสัญญาณกดค้างที่ _InputCatcher แล้วจำลองเมาส์ส่ายไปมาบนพื้นที่เช็ด
    local function moveMouse(x, y)
        if VIM then
            local ok = pcall(function() VIM:SendMouseMoveEvent(x, y, game) end)
            if ok then return true end
        end
        if mousemoveabs then
            return pcall(mousemoveabs, x, y)
        end
        return false
    end

    local function playSweep1(doneBefore)
        local frame = mgui:WaitForChild("Sweep")
        task.wait(0.8)
        local floor = frame:FindFirstChild("FloorBg")
        local catcher = floor and floor:WaitForChild("_InputCatcher", 3)
        if not catcher then return false, "ไม่พบพื้นที่เช็ดกระจก" end
        statusText = "เช็ดกระจก"
        local fill = mgui:FindFirstChild("ProgressBg") and mgui.ProgressBg:FindFirstChild("ProgressFill")
        local inset = GuiService:GetGuiInset()
        local t0, lastProg, lastProgT = os.clock(), 0, os.clock()
        fire(catcher.MouseButton1Down)
        while alive() and os.clock() - t0 < 25 and state.miniDone <= doneBefore do
            local pos, size = floor.AbsolutePosition, floor.AbsoluteSize
            local t = os.clock() - t0
            local x = pos.X + size.X * (0.5 + math.sin(t * 7) * 0.38)
            local y = pos.Y + size.Y * (0.5 + math.cos(t * 5) * 0.3) + inset.Y
            if not moveMouse(x, y) then return false, "จำลองเมาส์ไม่ได้ (VIM/mousemoveabs ไม่รองรับ)" end
            if fill then
                local prog = fill.Size.X.Scale
                if prog > lastProg + 0.01 then lastProg, lastProgT = prog, os.clock() end
                if prog >= 0.99 then break end
                if os.clock() - lastProgT > 5 then
                    return false, "เช็ดกระจกไม่ขยับ (เมาส์จำลองไม่ถูกเกมนับ)"
                end
            end
            if (t % 1) < 0.05 then fire(catcher.MouseButton1Down) end
            task.wait(0.03)
        end
        fire(catcher.MouseButton1Up)
        return true
    end

    local function playGame(name, doneBefore)
        if name == "EngineSite" then return playEngine(doneBefore)
        elseif name == "OilSite" then return playOil(doneBefore)
        elseif name == "WheelSite" then return playWheel(doneBefore)
        elseif name == "Sweep1Site" then return playSweep1(doneBefore) end
        return false, "ไม่รู้จักมินิเกม " .. tostring(name)
    end

    local siteBlock = {} -- จุดที่ไปไม่ถึง/ถูกใช้อยู่ พักไว้ชั่วคราว (prompt -> เวลาที่หมดโทษ)
    local function stopMoving()
        local h, r = getChar()
        if h and r then pcall(function() h:MoveTo(r.Position) end) end
    end

    -- ทำ 1 งาน: เลือกจุดว่างที่ใกล้สุด -> เดินเข้าหาตรง ๆ -> เข้าระยะกด E ได้ก็หยุดแล้วกดทันที
    -- ไปไม่ถึงภายใน 14 วิ = ข้ามจุดนั้น (พัก 25 วิ) ไปจุดถัดไป ไม่เดินวนลองจุดยืนหลายจุด
    -- ความว่างของจุดซ่อมดูจาก prompt.Enabled ของเกมอย่างเดียว (ไม่เช็คผู้เล่นคนอื่นที่อยู่ใกล้)
    local function doEngineJob()
        local list = {}
        for _, s in ipairs(engineSites(false)) do
            if (siteBlock[s.prompt] or 0) < os.clock() then list[#list + 1] = s end
        end
        if #list == 0 then return false, "NOSITE" end
        local skipped = false

        for _, s in ipairs(list) do
            if not alive() then return false, "หยุด" end
            if not state.employed then return false, "UNEMPLOYED" end


            pcall(function() s.prompt.RequiresLineOfSight = false end)
            local range = s.prompt.MaxActivationDistance
            local function inRange(pos) return (pos - s.pos).Magnitude <= range - 0.8 end

            statusText = "ไปจุดซ่อม " .. s.name
            local _, root0 = getChar()
            if not root0 then return false, "ตัวละครไม่พร้อม" end
            -- จุดเป้าหมาย = ห่างจุดซ่อม 2.5 หน่วยในฝั่งที่เราอยู่ (ไม่เล็งเข้าไปในตัวรถ)
            local toMe = Vector3.new(root0.Position.X - s.pos.X, 0, root0.Position.Z - s.pos.Z)
            local dir = toMe.Magnitude > 0.1 and toMe.Unit or Vector3.new(-1, 0, 0)
            local aim = Vector3.new(s.pos.X + dir.X * 2.5, root0.Position.Y, s.pos.Z + dir.Z * 2.5)

            local arrived = inRange(root0.Position) or navigate(aim, 1.5, 14, true, inRange)
            stopMoving()
            sprintSet(false)
            if not arrived then
                local _, r = getChar()
                log("diag", "ไปไม่ถึงจุด", s.name, r and string.format("เหลือ %.1f", (r.Position - s.pos).Magnitude) or "")
                siteBlock[s.prompt] = os.clock() + 25
                continue
            end

            for attempt = 1, 3 do
                if not alive() then return false, "หยุด" end
                if not state.employed then return false, "UNEMPLOYED" end
                if not s.prompt.Enabled then
                    siteBlock[s.prompt] = os.clock() + 8
                    log("skip", "จุดนี้ถูกใช้อยู่ (prompt ปิด) ข้ามไปจุดอื่น", s.name)
                    break
                end

                faceTo(s.pos)
                local miniBefore, doneBefore = state.miniCount, state.miniDone
                statusText = "กด E ค้าง"
                if holdPrompt(s.prompt) then
                    statusText = "รอแถบโหลด"
                    waitFor(function()
                        return state.miniCount > miniBefore or not state.employed
                    end, 30)
                    if not state.employed then return false, "UNEMPLOYED" end
                    if state.miniCount <= miniBefore then
                        -- กดแล้วไม่มีมินิเกม = จุดนี้น่าจะมีคนใช้อยู่ -> ข้ามไปจุดอื่น (ไม่นับเป็นความล้มเหลว)
                        skipped = true
                        siteBlock[s.prompt] = os.clock() + 8
                        log("skip", "กดแล้วไม่มีมินิเกม (น่าจะมีคนทำอยู่) ข้ามไปจุดอื่น", s.name)
                        break
                    end
                    if state.miniSite ~= s.name then
                        return false, "มินิเกมที่ขึ้นไม่ตรงจุด " .. s.name .. ": " .. tostring(state.miniSite)
                    end
                    log("game", s.name, "เริ่มมินิเกม")
                    local ok, why = playGame(s.name, doneBefore)
                    if not ok then return false, why end
                    statusText = "รอเกมยืนยัน"
                    if waitFor(function() return state.miniDone > doneBefore end, 25) then return true end
                    return false, "รอ MiniGameDone ไม่ทัน"
                elseif not state.employed then
                    return false, "UNEMPLOYED"
                end

                -- กดไม่ติด: ขยับเข้าใกล้อีกนิด (ไม่เกิน 2.8 หน่วย) แล้วกดใหม่ทันที
                local _, r = getChar()
                log("diag", "กดไม่ติด ครั้งที่", attempt, s.name, r and string.format("ระยะ %.1f", (r.Position - s.pos).Magnitude) or "",
                    "enabled", s.prompt.Enabled, "notif", state.lastNotif)
                navigate(s.pos, 1, 4, true, function(pos) return (pos - s.pos).Magnitude <= 2.8 end)
                stopMoving()
            end
            siteBlock[s.prompt] = math.max(siteBlock[s.prompt] or 0, os.clock() + 15)
        end
        return false, skipped and "NOSITE" or "เข้าถึงจุดซ่อมไม่ได้"
    end


    local function haltMovement()
        sprintSet(false)
        setNoclip(false)
        local h, r = getChar()
        if h and r then pcall(function() h:MoveTo(r.Position) end) end
        statusText = "หยุดอยู่"
    end

    local api = {}
    function api.status() return statusText end
    function api.jobs() return state.jobs end
    function api.hire()
        if not ready or manual then return end
        manual = true
        local ok, err = pcall(hireFlow)
        manual = false
        if not ok then log("hire", "manual error", err) end
    end
    function api.stop()
        running = false
        setNoclip(false)
        sprintSet(false)
    end

    task.spawn(function()
        local Job = RS:WaitForChild("Job")
        mech = Job:WaitForChild("mechanic")
        local cons = Job:WaitForChild("Construction")
        MiniGame = cons:WaitForChild("MiniGame")
        MiniGameDone = cons:WaitForChild("MiniGameDone")
        gui = lp:WaitForChild("PlayerGui")
        mgui = gui:WaitForChild("MiniGameUI")
        carRoot = workspace:WaitForChild("Job"):WaitForChild("ซ่อมรถ")

        mech.UpdateEarnings.OnClientEvent:Connect(function(n) state.earnings = tonumber(n) or state.earnings end)
        mech.ShowNotif.OnClientEvent:Connect(function(text)
            if type(text) ~= "string" then return end
            state.lastNotif = text
            if text:find("ลาออก", 1, true) then
                state.employed = false
                log("employ", "หลุดงาน(ลาออก)", text)
            elseif text:find("ต้องสมัครงาน", 1, true) then
                state.employed = false
                log("employ", "เซิร์ฟเวอร์บอกว่าต้องสมัครงานก่อน")
            end
        end)
        mech.OpenJobGUI.OnClientEvent:Connect(function(emp, earn)
            state.openGui = { emp = emp, earn = earn }
        end)
        mech.ZoneWarning.OnClientEvent:Connect(function(a1, a2)
            state.zoneWarn = (a1 == "start")
            log("zone", a1, a2)
        end)
        MiniGame.OnClientEvent:Connect(function(site)
            state.miniCount += 1
            state.miniSite = site
        end)
        MiniGameDone.OnClientEvent:Connect(function() state.miniDone += 1 end)
        PPS.PromptTriggered:Connect(function(_, who)
            if who == lp then state.triggered += 1 end
        end)
        ready = true
        log("Mechanic engine พร้อม")

        local fails, hireFails = 0, 0
        local wasOn = false
        while running do
            task.wait(0.5)
            if not on("MechFarm") then
                if wasOn then haltMovement() end
                wasOn = false
                fails, hireFails = 0, 0
                if not manual then statusText = "หยุดอยู่" end
            else
                wasOn = true
                if not state.employed then
                    if CFG.AutoHire then
                        if hireFlow() then
                            hireFails = 0
                        elseif on("MechFarm") then
                            hireFails += 1
                            log("hire", "สมัครไม่สำเร็จ ครั้งที่", hireFails)
                            if hireFails >= 3 then
                                turnOff()
                                log("auto", "สมัครงานพลาดติดกัน 3 ครั้ง หยุดอัตโนมัติ")
                            end
                        end
                    else
                        statusText = "ยังไม่ได้สมัครงาน (AutoHire ปิด)"
                    end
                end

                if on("MechFarm") and state.employed then
                    if state.zoneWarn then
                        setNoclip(CFG.NoclipToNpc and banded < 2)
                        goWorkArea()
                        setNoclip(false)
                    end
                    local ok, why = doEngineJob()
                    if ok then
                        fails = 0
                        state.jobs += 1
                        log("job", "สำเร็จ", state.jobs)
                        if state.jobs % CFG.CollectEveryJobs == 0 then collect() end
                        if CFG.MaxJobs > 0 and state.jobs >= CFG.MaxJobs then
                            collect()
                            turnOff()
                            statusText = "ครบจำนวนงานที่ตั้งไว้"
                        end
                    elseif why == "หยุด" then
                        statusText = "หยุดอยู่"
                    elseif why == "UNEMPLOYED" then
                        log("job", "หลุดงาน -> จะสมัครใหม่")
                        statusText = "หลุดงาน กำลังสมัครใหม่"
                    elseif why == "NOSITE" then
                        statusText = "รอจุดซ่อมว่าง"
                        task.wait(2)
                    else
                        fails += 1
                        log("job", "ล้มเหลว", why, "ครั้งที่", fails)
                        statusText = "พลาด: " .. tostring(why)
                        if fails == 3 then
                            log("auto", "พลาด 3 ครั้ง -> กู้สถานะ (กลับเขตงาน + สมัครใหม่)")
                            state.employed = false
                            setNoclip(CFG.NoclipToNpc and banded < 2)
                            goWorkArea()
                            setNoclip(false)
                        elseif fails >= CFG.MaxFails then
                            turnOff()
                            log("auto", "พลาดติดกัน " .. fails .. " ครั้ง หยุดอัตโนมัติ")
                        end
                    end
                end
                task.wait(0.3 + math.random() * 0.4)
            end
        end
    end)

    return api
    end


-- ============================================================
-- ESP engine (Drawing API สำหรับกรอบ/เส้น/ข้อความ + Highlight สำหรับ Chams)
-- ============================================================
local function CreateESP()
    local Players = game:GetService("Players")
    local Teams = game:GetService("Teams")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Lighting = game:GetService("Lighting")
    local lp = Players.LocalPlayer
    local hasDrawing = type(Drawing) == "table" or type(Drawing) == "userdata"

    local S = {
        Enabled = false,
        ShowAllies = true,        -- แสดงคนในทีมเดียวกัน
        Box = true,
        Name = true,
        Distance = true,
        Health = true,
        HealthBar = true,
        Tracer = false,
        TracerOrigin = "ล่าง",    -- ล่าง / กลาง / บน
        Chams = false,
        FillTransparency = 0.6,
        OutlineTransparency = 0,
        MaxDistance = 1500,
        TextSize = 14,
        Thickness = 1,
        ColorMode = "สีทีมของเกม", -- สีทีมของเกม / ศัตรู-พวกเดียวกัน / สีเดียว
        EnemyColor = Color3.fromRGB(255, 70, 70),
        AllyColor = Color3.fromRGB(80, 255, 120),
        NeutralColor = Color3.fromRGB(255, 255, 255), -- คนไม่มีทีม
        SingleColor = Color3.fromRGB(255, 255, 0),
        -- ฟังก์ชันเสริม
        Fullbright = false,
        FOVOn = false, FOV = 90,
        InfJump = false,
        SpeedOn = false, Speed = 32,
        Noclip = false,
        -- ล็อคเป้า
        AimOn = false,
        AimMode = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "ปุ่มบนจอ" or "กดเมาส์ขวาค้าง", -- กดเมาส์ขวาค้าง / ปุ่มบนจอ / ล็อคตลอด
        AimPart = "หัว",           -- หัว / ลำตัว
        AimFOV = 150,              -- รัศมีวงจับเป้า (พิกเซล)
        AimSmooth = 0.3,           -- 1 = ล็อคทันที, ยิ่งน้อยยิ่งนุ่ม
        AimMaxDist = 800,
        AimWallCheck = false,      -- ไม่ล็อคคนที่อยู่หลังกำแพง (แมพมีของล่องหนเยอะ เปิดแล้วอาจไม่ล็อค)
        AimTeamCheck = true,       -- ไม่ล็อคคนทีมเดียวกัน
        AimSticky = true,          -- ล็อคคนเดิมจนกว่าจะปล่อย
        ShowFOV = true,
        FOVColor = Color3.fromRGB(255, 255, 255),
    }

    local objects = {}
    local conns = {}
    local alive = true

    -- โฟลเดอร์เก็บ Highlight
    local holder = Instance.new("Folder")
    holder.Name = "RVX_ESP"
    do
        local ok = pcall(function()
            holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not holder.Parent then
            holder.Parent = lp:WaitForChild("PlayerGui")
        end
    end

    local function newDrawing(kind, props)
        local d = Drawing.new(kind)
        for k, v in pairs(props) do d[k] = v end
        return d
    end

    local function create(p)
        if objects[p] then return end
        local o = { d = {} }
        if hasDrawing then
            o.d.boxOut = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.box = newDrawing("Square", { Thickness = 1, Filled = false, ZIndex = 2, Visible = false })
            o.d.hpBg = newDrawing("Square", { Filled = true, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.hpBar = newDrawing("Square", { Filled = true, ZIndex = 2, Visible = false })
            o.d.name = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.info = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.tracer = newDrawing("Line", { ZIndex = 1, Visible = false })
        end
        local hl = Instance.new("Highlight")
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = holder
        o.hl = hl
        objects[p] = o
    end

    local function hide(o)
        for _, d in pairs(o.d) do d.Visible = false end
        o.hl.Enabled = false
    end

    local function remove(p)
        local o = objects[p]
        if not o then return end
        for _, d in pairs(o.d) do pcall(function() d:Remove() end) end
        pcall(function() o.hl:Destroy() end)
        objects[p] = nil
    end

    local function isAlly(p)
        return lp.Team ~= nil and p.Team == lp.Team
    end

    local function colorOf(p)
        if S.ColorMode == "สีเดียว" then
            return S.SingleColor
        elseif S.ColorMode == "ศัตรู-พวกเดียวกัน" then
            return isAlly(p) and S.AllyColor or S.EnemyColor
        end
        if p.Team then return p.Team.TeamColor.Color end
        return S.NeutralColor
    end

    -- สรุปทีม: "ชื่อทีม: N คน" (+ ชื่อผู้เล่น)
    local function S_TeamSummary()
        local groups, order = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            local key = p.Team and p.Team.Name or "ไม่มีทีม"
            if not groups[key] then groups[key] = {} order[#order + 1] = key end
            local g = groups[key]
            g[#g + 1] = p.DisplayName
        end
        table.sort(order)
        local lines = {}
        for _, k in ipairs(order) do
            local g = groups[k]
            local names = table.concat(g, ", ", 1, math.min(#g, 8))
            if #g > 8 then names ..= " ..." end
            lines[#lines + 1] = string.format("%s (%d): %s", k, #g, names)
        end
        return table.concat(lines, "\n")
    end

    -- ===== ฟังก์ชันเสริม =====
    local lightBackup
    local function setFullbright(on)
        if on and not lightBackup then
            lightBackup = {}
            for _, k in ipairs({ "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient" }) do
                local ok, v = pcall(function() return Lighting[k] end)
                if ok then lightBackup[k] = v end
            end
        elseif not on and lightBackup then
            for k, v in pairs(lightBackup) do pcall(function() Lighting[k] = v end) end
            lightBackup = nil
        end
    end

    local function applyFullbright()
        local function set(k, v) pcall(function() Lighting[k] = v end) end
        set("Brightness", 2)
        set("ClockTime", 14)
        set("FogEnd", 1e6)
        set("GlobalShadows", false)
        set("Ambient", Color3.new(1, 1, 1))
        set("OutdoorAmbient", Color3.new(1, 1, 1))
    end

    conns[#conns + 1] = UIS.JumpRequest:Connect(function()
        if not (alive and S.InfJump) then return end
        local c = lp.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)

    conns[#conns + 1] = RunService.Stepped:Connect(function()
        if not (alive and S.Noclip) then return end
        local c = lp.Character
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)

    -- ===== วาด ESP ทุกเฟรม =====
    local function update(p, o, cam)
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (S.Enabled and hum and root and hum.Health > 0) or (not S.ShowAllies and isAlly(p)) then
            return hide(o)
        end
        local dist = (cam.CFrame.Position - root.Position).Magnitude
        if dist > S.MaxDistance then return hide(o) end

        local col = colorOf(p)

        -- Chams
        if S.Chams then
            if o.hl.Adornee ~= char then o.hl.Adornee = char end
            o.hl.FillColor = col
            o.hl.OutlineColor = col
            o.hl.FillTransparency = S.FillTransparency
            o.hl.OutlineTransparency = S.OutlineTransparency
            o.hl.Enabled = true
        else
            o.hl.Enabled = false
        end

        if not hasDrawing then return end

        local top, topOn = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 2.8, 0))
        local bot = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
        if not topOn or top.Z <= 0 then
            for _, d in pairs(o.d) do d.Visible = false end
            return
        end

        local h = math.abs(bot.Y - top.Y)
        local w = h * 0.55
        local x, y = top.X - w / 2, top.Y
        local d = o.d

        d.boxOut.Visible = S.Box
        d.box.Visible = S.Box
        if S.Box then
            d.boxOut.Position, d.boxOut.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Position, d.box.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Color, d.box.Thickness = col, S.Thickness
        end

        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.hpBg.Visible = S.HealthBar
        d.hpBar.Visible = S.HealthBar
        if S.HealthBar then
            d.hpBg.Position, d.hpBg.Size = Vector2.new(x - 6, y - 1), Vector2.new(4, h + 2)
            d.hpBar.Position = Vector2.new(x - 5, y + h * (1 - ratio))
            d.hpBar.Size = Vector2.new(2, h * ratio)
            d.hpBar.Color = Color3.fromHSV(ratio * 0.33, 1, 1)
        end

        d.name.Visible = S.Name
        if S.Name then
            d.name.Text = p.DisplayName
            d.name.Size, d.name.Color = S.TextSize, col
            d.name.Position = Vector2.new(top.X, y - S.TextSize - 3)
        end

        local parts = {}
        if S.Distance then parts[#parts + 1] = string.format("%dm", math.floor(dist)) end
        if S.Health then parts[#parts + 1] = string.format("HP %d", math.floor(hum.Health)) end
        d.info.Visible = #parts > 0
        if #parts > 0 then
            d.info.Text = table.concat(parts, " | ")
            d.info.Size, d.info.Color = S.TextSize - 1, col
            d.info.Position = Vector2.new(top.X, y + h + 2)
        end

        d.tracer.Visible = S.Tracer
        if S.Tracer then
            local vs = cam.ViewportSize
            local oy = S.TracerOrigin == "บน" and 0 or (S.TracerOrigin == "กลาง" and vs.Y / 2 or vs.Y)
            d.tracer.From = Vector2.new(vs.X / 2, oy)
            d.tracer.To = Vector2.new(top.X, y + h)
            d.tracer.Color, d.tracer.Thickness = col, S.Thickness
        end
    end

    -- ===== ล็อคเป้า (Aim Lock) =====
    local aimCircle
    if hasDrawing then
        aimCircle = Drawing.new("Circle")
        aimCircle.Thickness = 1
        aimCircle.NumSides = 64
        aimCircle.Filled = false
        aimCircle.Visible = false
    end
    local lockedTarget
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled
    local aimBtnOn, aimStatus = false, "ปิดอยู่"

    local aimGui = Instance.new("ScreenGui")
    aimGui.Name = "RVX_AimBtn"
    aimGui.ResetOnSpawn = false
    aimGui.DisplayOrder = 100
    aimGui.Enabled = false
    local aimBtn = Instance.new("TextButton")
    aimBtn.Size = UDim2.fromOffset(84, 84)
    aimBtn.Position = UDim2.new(1, -110, 0.5, -42)
    aimBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    aimBtn.BackgroundTransparency = 0.25
    aimBtn.TextColor3 = Color3.new(1, 1, 1)
    aimBtn.TextSize = 18
    aimBtn.Font = Enum.Font.GothamBold
    aimBtn.Text = "ล็อค\nปิด"
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = aimBtn
    aimBtn.Parent = aimGui
    aimBtn.Activated:Connect(function()
        aimBtnOn = not aimBtnOn
        aimBtn.Text = aimBtnOn and "ล็อค\nเปิด" or "ล็อค\nปิด"
        aimBtn.BackgroundColor3 = aimBtnOn and Color3.fromRGB(200, 40, 40) or Color3.fromRGB(60, 60, 60)
    end)
    pcall(function() aimGui.Parent = holder.Parent end)
    if not aimGui.Parent then aimGui.Parent = lp:WaitForChild("PlayerGui") end

    local function aimPartOf(char)
        return char:FindFirstChild(S.AimPart == "ลำตัว" and "HumanoidRootPart" or "Head")
            or char:FindFirstChild("HumanoidRootPart")
    end

    local function lineClear(cam, part, char)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character, char }
        local origin = cam.CFrame.Position
        return workspace:Raycast(origin, part.Position - origin, rp) == nil
    end

    -- คืน part ของเป้าหมาย ถ้าใช้ได้ / nil ถ้าไม่ผ่านเงื่อนไข
    local function aimCandidate(p, cam, mp, radius)
        if p == lp then return nil end
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (hum and hum.Health > 0) then return nil end
        if S.AimTeamCheck and isAlly(p) then return nil end
        local part = aimPartOf(char)
        if not part then return nil end
        if (cam.CFrame.Position - part.Position).Magnitude > S.AimMaxDist then return nil end
        local sp, on = cam:WorldToViewportPoint(part.Position)
        if not on or sp.Z <= 0 then return nil end
        local d = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
        if d > radius then return nil end
        if S.AimWallCheck and not lineClear(cam, part, char) then return nil end
        return part, d
    end

    local function aimUpdate(cam)
        local mp = isMobile and (cam.ViewportSize / 2) or UIS:GetMouseLocation()
        if aimCircle then
            aimCircle.Visible = S.AimOn and S.ShowFOV
            aimCircle.Position = mp
            aimCircle.Radius = S.AimFOV
            aimCircle.Color = S.FOVColor
        end
        aimGui.Enabled = S.AimOn and S.AimMode == "ปุ่มบนจอ"
        if not S.AimOn then lockedTarget = nil aimStatus = "ปิดอยู่" return end
        local active = true
        if S.AimMode == "กดเมาส์ขวาค้าง" then
            active = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        elseif S.AimMode == "ปุ่มบนจอ" then
            active = aimBtnOn
        end
        if not active then
            lockedTarget = nil
            aimStatus = "เปิดอยู่ รอสั่งล็อค (" .. S.AimMode .. ")"
            return
        end

        local part
        if S.AimSticky and lockedTarget then
            part = aimCandidate(lockedTarget, cam, mp, S.AimFOV * 2)
            if not part then lockedTarget = nil end
        end
        if not part then
            local best = math.huge
            for _, p in ipairs(Players:GetPlayers()) do
                local pt, d = aimCandidate(p, cam, mp, S.AimFOV)
                if pt and d < best then best, part, lockedTarget = d, pt, p end
            end
        end
        if part then
            aimStatus = "กำลังล็อค: " .. (lockedTarget and lockedTarget.DisplayName or "?")
            local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
            cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(S.AimSmooth, 0.02, 1))
        else
            aimStatus = "ไม่มีเป้าในวง"
        end
    end

    pcall(function() RunService:UnbindFromRenderStep("RVX_Aim") end)
    RunService:BindToRenderStep("RVX_Aim", Enum.RenderPriority.Camera.Value + 1, function()
        if not alive then return end
        local cam = workspace.CurrentCamera
        if cam then pcall(aimUpdate, cam) end
    end)

    conns[#conns + 1] = RunService.RenderStepped:Connect(function()
        if not alive then return end
        local cam = workspace.CurrentCamera
        if not cam then return end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then create(p) end
        end
        for p, o in pairs(objects) do
            if p.Parent == nil then
                remove(p)
            else
                local ok, err = pcall(update, p, o, cam)
                if not ok then hide(o) end
            end
        end

        pcall(function()
            if S.Fullbright then
                setFullbright(true)
                applyFullbright()
            elseif lightBackup then
                setFullbright(false)
            end
        end)
        if S.FOVOn then cam.FieldOfView = S.FOV end
        if S.SpeedOn then
            local c = lp.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = S.Speed end
        end
    end)

    conns[#conns + 1] = Players.PlayerRemoving:Connect(remove)

    local api = { S = S, hasDrawing = hasDrawing, TeamSummary = S_TeamSummary, AimStatus = function() return aimStatus end }
    function api.Destroy()
        alive = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        for p in pairs(objects) do remove(p) end
        setFullbright(false)
        pcall(function() RunService:UnbindFromRenderStep("RVX_Aim") end)
        pcall(function() aimGui:Destroy() end)
        if aimCircle then pcall(function() aimCircle:Remove() end) end
        pcall(function() holder:Destroy() end)
    end
    return api
end

-- ============================================================
-- สร้างแท็บ ESP ใน Nexus UI (คืนฟังก์ชัน cleanup)
-- ============================================================
local COLOR_ORDER = { "แดง", "เขียว", "ขาว", "เหลือง", "น้ำเงิน", "ฟ้า", "ม่วง", "ชมพู", "ส้ม" }
local COLOR_PRESETS = {
    ["แดง"] = Color3.fromRGB(255, 70, 70),
    ["เขียว"] = Color3.fromRGB(80, 255, 120),
    ["ขาว"] = Color3.fromRGB(255, 255, 255),
    ["เหลือง"] = Color3.fromRGB(255, 255, 0),
    ["น้ำเงิน"] = Color3.fromRGB(59, 130, 246),
    ["ฟ้า"] = Color3.fromRGB(6, 182, 212),
    ["ม่วง"] = Color3.fromRGB(139, 92, 246),
    ["ชมพู"] = Color3.fromRGB(236, 72, 153),
    ["ส้ม"] = Color3.fromRGB(249, 115, 22),
}
local function ColorNameOf(c)
    for _, n in ipairs(COLOR_ORDER) do
        if COLOR_PRESETS[n] == c then return n end
    end
    return COLOR_ORDER[1]
end

local function BuildESPTab(Nexus, W, Notify)
    local Tab = W:Tab({ Title = "ESP / มองทะลุ", Icon = Nexus.Icons.Eye })
    local okEsp, esp = pcall(CreateESP)
    if not okEsp then
        warn("[Nexus] ESP error:", esp)
        local g = Tab:Group("ESP เริ่มไม่ได้")
        g:Paragraph({ Title = "เกิดข้อผิดพลาด", Content = tostring(esp) })
        return function() end
    end
    local S = esp.S

    if not esp.hasDrawing then
        Notify("ESP", "executor ไม่รองรับ Drawing API จะใช้ได้แค่ Chams (ไฮไลท์ตัวละคร)")
    end

    local function toggle(g, title, desc, key, after)
        g:Toggle({
            Title = title, Desc = desc, Default = S[key],
            Callback = function(v) S[key] = v if after then after(v) end end,
        })
    end
    local function slider(g, title, key, min, max, step, tip)
        g:Slider({
            Title = title, Min = min, Max = max, Step = step or 1, Default = S[key], Tooltip = tip,
            Callback = function(v) S[key] = v end,
        })
    end
    local function color(g, title, key)
        g:Dropdown({
            Title = title, Options = COLOR_ORDER, Default = ColorNameOf(S[key]),
            Callback = function(name)
                local c = COLOR_PRESETS[name]
                if c then S[key] = c end
            end,
        })
    end

    local running = true

    local g1 = Tab:Group("ESP ผู้เล่น")
    toggle(g1, "เปิด ESP", "มองเห็นผู้เล่นทะลุกำแพง", "Enabled", function(v)
        Notify("ESP", v and "เปิดแล้ว" or "ปิดแล้ว")
    end)
    toggle(g1, "แสดงคนทีมเดียวกัน", "ปิด = โชว์เฉพาะคนต่างทีม", "ShowAllies")
    slider(g1, "ระยะสูงสุด", "MaxDistance", 100, 5000, 50, "เกินระยะนี้ไม่แสดง")

    local g2 = Tab:Group("สิ่งที่แสดง")
    toggle(g2, "กรอบ (Box)", nil, "Box")
    toggle(g2, "ชื่อ", nil, "Name")
    toggle(g2, "ระยะทาง", nil, "Distance")
    toggle(g2, "ตัวเลขเลือด", nil, "Health")
    toggle(g2, "หลอดเลือด", nil, "HealthBar")
    toggle(g2, "เส้นโยง (Tracer)", "ลากเส้นจากหน้าจอไปหาผู้เล่น", "Tracer")
    g2:Dropdown({
        Title = "จุดเริ่มเส้นโยง", Options = { "ล่าง", "กลาง", "บน" }, Default = S.TracerOrigin,
        Callback = function(v) S.TracerOrigin = v end,
    })
    toggle(g2, "Chams (ไฮไลท์ตัวละคร)", "เรืองแสงทั้งตัว (เกมจำกัดสูงสุด ~31 คน)", "Chams")
    slider(g2, "ความโปร่งใสสีเติม", "FillTransparency", 0, 1, 0.05)
    slider(g2, "ความโปร่งใสขอบ", "OutlineTransparency", 0, 1, 0.05)

    local g3 = Tab:Group("สีและทีม")
    g3:Dropdown({
        Title = "โหมดสี",
        Options = { "สีทีมของเกม", "ศัตรู-พวกเดียวกัน", "สีเดียว" }, Default = S.ColorMode,
        Tooltip = "สีทีมของเกม = แต่ละทีมใช้สีของทีมนั้น / ศัตรู-พวกเดียวกัน = 2 สี / สีเดียว",
        Callback = function(v) S.ColorMode = v end,
    })
    color(g3, "สีศัตรู", "EnemyColor")
    color(g3, "สีพวกเดียวกัน", "AllyColor")
    color(g3, "สีคนไม่มีทีม", "NeutralColor")
    color(g3, "สีเดียว", "SingleColor")
    slider(g3, "ขนาดตัวอักษร", "TextSize", 10, 24, 1)
    slider(g3, "ความหนาเส้น", "Thickness", 1, 4, 1)

    local g4 = Tab:Group("รายชื่อทีมในเซิร์ฟ")
    local teamPara = g4:Paragraph({ Title = "ทีมผู้เล่น", Content = esp.TeamSummary() })
    task.spawn(function()
        while running and not W.Unloaded do
            pcall(function() teamPara.Set(esp.TeamSummary()) end)
            task.wait(1.5)
        end
    end)

    local g5 = Tab:Group("ล็อคเป้า (Aim Lock)")
    toggle(g5, "เปิดล็อคเป้า", "ล็อคกล้องไปที่ผู้เล่นใกล้เมาส์ที่สุดในวง", "AimOn", function(v)
        Notify("ล็อคเป้า", v and "เปิดแล้ว" or "ปิดแล้ว")
    end)
    g5:Dropdown({
        Title = "วิธีสั่งล็อค", Options = { "กดเมาส์ขวาค้าง", "ปุ่มบนจอ", "ล็อคตลอด" }, Default = S.AimMode,
        Tooltip = "คอม: กดเมาส์ขวาค้าง / มือถือ: ปุ่มบนจอ (กดเปิด-ปิด) / ล็อคตลอด",
        Callback = function(v) S.AimMode = v end,
    })
    local aimPara = g5:Paragraph({ Title = "สถานะล็อคเป้า", Content = "ปิดอยู่" })
    task.spawn(function()
        while running and not W.Unloaded do
            pcall(function() aimPara.Set(esp.AimStatus()) end)
            task.wait(0.3)
        end
    end)
    g5:Dropdown({
        Title = "จุดที่ล็อค", Options = { "หัว", "ลำตัว" }, Default = S.AimPart,
        Callback = function(v) S.AimPart = v end,
    })
    slider(g5, "รัศมีวงจับเป้า", "AimFOV", 30, 500, 5, "พิกเซลรอบเมาส์")
    slider(g5, "ความนุ่ม", "AimSmooth", 0.05, 1, 0.05, "1 = ล็อคทันที / น้อย = หมุนตามช้า ดูเนียนกว่า")
    slider(g5, "ระยะล็อคสูงสุด", "AimMaxDist", 50, 3000, 50)
    toggle(g5, "ไม่ล็อคทีมเดียวกัน", nil, "AimTeamCheck")
    toggle(g5, "ไม่ล็อคคนหลังกำแพง", "เช็คด้วยเรย์ว่ามองเห็นจริง", "AimWallCheck")
    toggle(g5, "ล็อคคนเดิมต่อเนื่อง", "ไม่สลับเป้าจนกว่าจะปล่อย", "AimSticky")
    toggle(g5, "แสดงวงจับเป้า", nil, "ShowFOV")
    color(g5, "สีวงจับเป้า", "FOVColor")

    local g6 = Tab:Group("ฟังก์ชันเสริม")
    toggle(g6, "Fullbright", "สว่างทั้งแมพ ไม่มีหมอก", "Fullbright")
    toggle(g6, "ปรับ FOV", nil, "FOVOn")
    slider(g6, "ค่า FOV", "FOV", 40, 120, 1)
    toggle(g6, "กระโดดไม่จำกัด", "กดกระโดดกลางอากาศได้", "InfJump")
    toggle(g6, "เดินเร็ว", "ระวังระบบกันโกงของเกม", "SpeedOn", function(v)
        if not v then
            local c = game.Players.LocalPlayer.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = 16 end
        end
    end)
    slider(g6, "ความเร็วเดิน", "Speed", 16, 120, 1)
    toggle(g6, "ทะลุสิ่งของ (Noclip)", "เดินทะลุกำแพง/วัตถุ", "Noclip")

    return function()
        running = false
        pcall(esp.Destroy)
    end
end


function Module.Init(_Window, _WindUI)
    local Nexus = LoadNexusUI()
    local engine, espCleanup
    local MechToggle

    local W = Nexus:CreateWindow({
        Title = "KOYOX HUB",
        SubTitle = "Lineage I (สายอาชีวะ)",
        Monogram = "KX",
        Logo = 70769117780882,
        Accent = "Silver",
        Folder = "KoYoX_Lineage",
        ConfigName = "lineage",
        Size = Vector2.new(720, 520),
        OnUnload = function()
            pcall(function() if engine then engine.stop() end end)
            pcall(function() if espCleanup then espCleanup() end end)
        end,
    })

    local function Notify(title, content)
        pcall(function()
            W:Notify({ Title = title, Content = content, Duration = 4 })
        end)
    end

    -- หน้าหลัก
    local Home = W:Tab({ Title = "Home", Icon = Nexus.Icons.Grid })
    W:BuildHome(Home)

    -- สถานะสวิตช์ (อ่านโดย engine ผ่าน deps.on)
    local switches = {
        MechFarm = false,
        MechEngine = true,
        MechOil = true,
        MechWheel = true,
        MechSweep = true,
    }

    engine = CreateMechanicEngine({
        on = function(key)
            return switches[key] == true
        end,
        turnOff = function()
            switches.MechFarm = false
            if MechToggle then
                pcall(function() MechToggle.Set(false) end)
            end
        end,
    })

    -- แท็บออโต้ฟาร์ม
    local Farm = W:Tab({ Title = "ออโต้ฟาร์ม", Icon = Nexus.Icons.Zap })

    local g1 = Farm:Group("ออโต้ช่าง (ซ่อมรถ)")
    MechToggle = g1:Toggle({
        Title = "ออโต้ช่าง",
        Desc = "สมัครงานให้เองถ้ายังไม่มีงาน แล้วซ่อมจุดที่ว่างไปเรื่อยๆ",
        Default = switches.MechFarm,
        Callback = function(v)
            switches.MechFarm = v
            if v then
                Notify("ออโต้ช่าง", "เริ่มทำงานแล้ว")
            end
        end,
    })
    g1:Button({
        Title = "สมัครงานช่างตอนนี้",
        Desc = "เดินไปหา NPC แล้วสมัครทันที (ใช้เมื่อยังไม่มีงาน)",
        Callback = function()
            task.spawn(engine.hire)
        end,
    })

    local g2 = Farm:Group("จุดซ่อมที่ทำ")
    g2:Toggle({
        Title = "จุดเครื่องยนต์",
        Desc = "ทำจุดซ่อมเครื่องยนต์ (น้ำมัน + ขันน็อต)",
        Default = switches.MechEngine,
        Callback = function(v) switches.MechEngine = v end,
    })
    g2:Toggle({
        Title = "จุดเติมน้ำมัน",
        Desc = "ทำจุดเทน้ำมันใส่กระป๋อง",
        Default = switches.MechOil,
        Callback = function(v) switches.MechOil = v end,
    })
    g2:Toggle({
        Title = "จุดล้อ",
        Desc = "ขันน็อตล้อ 4 ตัวพร้อมกัน",
        Default = switches.MechWheel,
        Callback = function(v) switches.MechWheel = v end,
    })
    g2:Toggle({
        Title = "จุดเช็ดกระจก",
        Desc = "เช็ดกระจกด้วยการลากเมาส์",
        Default = switches.MechSweep,
        Callback = function(v) switches.MechSweep = v end,
    })

    local g3 = Farm:Group("การทำงาน")
    local statusPara = g3:Paragraph({ Title = "สถานะ", Content = "พร้อม" })
    task.spawn(function()
        while not W.Unloaded do
            local text = string.format("%s | งานที่ทำ: %d", engine.status(), engine.jobs())
            pcall(function() statusPara.Set(text) end)
            task.wait(0.5)
        end
    end)

    -- แท็บ ESP / มองทะลุ
    local okTab, cleanup = pcall(BuildESPTab, Nexus, W, Notify)
    if okTab then
        espCleanup = cleanup
    else
        warn("[Nexus] BuildESPTab error:", cleanup)
        Notify("ESP error", tostring(cleanup))
    end

    -- แท็บตั้งค่า (ไว้ล่างสุดของแถบข้าง)
    local Settings = W:Tab({ Title = "Settings", Icon = Nexus.Icons.Settings, Bottom = true })
    W:BuildSettings(Settings)

    pcall(function() W:LoadConfig() end)

    Module.Cleanup = function()
        pcall(function() W:Unload() end)
    end

    return true
end

return Module
