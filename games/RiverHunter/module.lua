-- RVX Hub | River Hunter (ตกปลาไทย: ตกปลา / เรือ / บ้าน / ตู้ปลา / ESP / บอส / กันขโมยปลา)
-- ต่อเข้า RVX UI (rvxui.lua) ผ่านตัวแปลง UI ด้านล่าง  GameId: 10774769300
local Module = {}

function Module.Init(RVXWindow, WindUI)
if not RVXWindow or not RVXWindow.UI then warn("[RVX Hub] River Hunter: RVX UI unavailable") return false end
do
    local c, l, j, i, M = xpcall, pcall, task.spawn, task.delay, task.defer;
    local o, C = os.clock, coroutine.running;
    local u, A = 1917, 8539;
    local L = {};
    (getgenv()).RH_TC = L;
    local n, B = nil, nil;
    local function y()
        return (getgenv()).RH_TC == L;
    end;
    local function T(c)
        c = tonumber(c) or 0;
        if c <= u then
            return "h" .. c;
        end;
        if c <= u + A then
            return "m" .. (c - u);
        end;
        return "t" .. ((c - u) - A);
    end;
    local R, w, b, J = {}, {}, 0, -1000000000;
    local function Y(c)
        return ((((tostring(c)):gsub("^.-:%d+: ", "")):gsub("[%c]", " ")):sub(1, 110));
    end;
    local function I(c, j, i, M)
        if not y() then
            return;
        end;
        l(function()
            local l = c .. ("@" .. j);
            if R[l] or #w >= 8 then
                return;
            end;
            R[l] = true;
            local o = B and B.Status;
            w[#w + 1] = string.format("err:RH %s %s | %s | %s | by=%s st=%s ph=%s", l, T(j), Y(i), M or "-", tostring(n and n._busyBy), o and (tostring(o.title)):sub(1, 24) or "-", tostring(game.Players.LocalPlayer:GetAttribute("FishPhase")));
        end);
    end;
    local function x()

    end;
    local function e(c, l)
        return function(j)
            I(c, RH_l ~= 0 and RH_l or l, j, "site " .. T(l));
            return j;
        end;
    end;
    function RH_P(l, j, ...)
        return c(j, e("error", l), ...);
    end;
    local W = setmetatable({}, {
        __mode = "k",
    });
    local function U(l, j, i)
        if type(i) ~= "function" then
            return i;
        end;
        return function(...)
            local M = table.pack(c(i, e(l, j), ...));
            if not M[1] then
                error(M[2], 0);
            end;
            return table.unpack(M, 2, M.n);
        end;
    end;
    function RH_spawn(c, l, ...)
        return j(U("thread-died", c, l), ...);
    end;
    function RH_defer(c, l, ...)
        return M(U("thread-died", c, l), ...);
    end;
    function RH_delay(c, l, j, ...)
        return i(l, U("thread-died", c, j), ...);
    end;
    function RH_C(c, l)
        return U("event", c, l);
    end;
    local X, g, m = {}, 0, nil;
    local function v(c, l, j, ...)
        local i = RH_l;
        X[l] = nil;
        local M, C = ...;
        if select("#", ...) > 0 and not M then
            local l = o() - j;
            if type(C) == "string" or (l > 2 and M == false) then
                I("fail", i, type(C) == "string" and C or "returned false", string.format("func %s %.1fs", T(c), l));
            end;
        end;
        return ...;
    end;
    function RH_F(c, l)
        if type(l) ~= "function" then
            return l;
        end;
        return function(...)
            g = g + 1;
            local j = g;
            X[j] = {
                l = c,
                co = C(),
                t = o(),
            };
            return v(c, j, o(), l(...));
        end;
    end;
    local V = {
        reel = true,
        steer = true,
        poletap = true,
    };
    function RH_fire(c, l, ...)
        local j = ...;
        if not V[j] then
            m = {
                t = o(),
                l = l,
                a = tostring(j),
            };
        end;
        return c:FireServer(...);
    end;
    function RH_invoke(c, H, ...)
        return c:InvokeServer(...);
    end;
    function RH_ctx(c, i)
        n, B = c, i;
        local M = game.Players.LocalPlayer;
        local C = game.ReplicatedStorage:FindFirstChild("FishingRemotes");
        local u = C and (C:FindFirstChild("State") and C.State.OnClientEvent:Connect(function(c, l)
            local j = type(l) == "table" and l.k or nil;
            if (type(j) ~= "string" or not m) or o() - m.t > 3 then
                return;
            end;
            local i = j:lower();
            for c, l in ipairs({
                "fail",
                "need",
                "cant",
                "cannot",
                "full",
                "deny",
                "denied",
                "poor",
                "locked",
                "wrong",
                "invalid",
                "far",
            }) do
                if i:find(l, 1, true) then
                    I("refused:" .. j:sub(1, 40), m.l, "after " .. m.a);
                    break;
                end;
            end;
        end));
        j(function()
            local c, j, i, C = nil, o(), nil, o();
            while y() do
                task.wait(2);
                l(function()
                    local l = o();
                    for c, j in pairs(X) do
                        if coroutine.status(j.co) == "dead" then
                            X[c] = nil;
                        elseif l - j.t > 180 then
                            X[c] = nil;
                            local l, i = 0, nil;
                            for c = 0, 12, 1 do
                                local l = debug.info(j.co, c, "l");
                                if not l then
                                    break;
                                end;
                                i = ((i or "")) .. (l .. ",");
                            end;
                            I("hang", j.l, "still running after 180s", "frames " .. (tostring(i)):sub(1, 40));
                        end;
                    end;
                    local u = M.Character and M.Character:FindFirstChildOfClass("Humanoid");
                    local A = M.Character and M.Character:FindFirstChild("HumanoidRootPart");
                    if u and A then
                        if ((not c or ((A.Position - c)).Magnitude > 2) or u.MoveDirection.Magnitude < 0.2) or not n._busyBy then
                            c, j = A.Position, l;
                        elseif l - j > 8 then
                            j = l;
                            local i, M = 0, -1;
                            for c, l in pairs(X) do
                                if l.t > M then
                                    i, M = l.l, l.t;
                                end;
                            end;
                            I("stuck-walk", i, string.format("%.0f,%.0f,%.0f", c.X, c.Y, c.Z));
                        end;
                    end;
                    local L = B.Status and (tostring(B.Status.title) .. ("/" .. tostring(B.Status.detail))) or nil;
                    if L ~= i then
                        i, C = L, l;
                    elseif n.Auto and l - C > 300 then
                        C = l;
                        local c, j = 0, -1;
                        for l, i in pairs(X) do
                            if i.t > j then
                                c, j = i.l, i.t;
                            end;
                        end;
                        I("no-progress", c, (tostring(L)):sub(1, 80));
                    end;
                    x();
                end);
            end;
            if u then
                u:Disconnect();
            end;
        end);
    end;
end;
local l = game:GetService("Players");
local j = game:GetService("TweenService");
local i = game:GetService("UserInputService");
local M = game:GetService("RunService");
local o = game:GetService("Lighting");
local C = game:GetService("ContentProvider");
if not game:IsLoaded() then
    game.Loaded:Wait();
end;
while not l.LocalPlayer do
    task.wait(0.1);
end;
local u = l.LocalPlayer;
local A = u:WaitForChild("PlayerGui");
local L = {
    Name = "RVX Hub",
    Version = "v1.0.0",
    LogoImage = "rbxassetid://98517841860197",
    UiLogoImage = "rbxassetid://101189784547550",
    BgImage = "rbxassetid://120860685643931",
    EngineWait = 20,
    LogoAspect = 1.56,
    BgDim = 0.35,
    ToggleKey = Enum.KeyCode.RightShift,
    ReExecSource = "repeat task.wait() until game:IsLoaded() and game:GetService(\"Players\").LocalPlayer; loadstring(readfile(\"Honymoon Hub_RuengPro.lua\"))()",
    SplashTime = 1.6,
    Window = {
        Width = 580,
        Height = 380,
        MinWidth = 380,
        MinHeight = 260,
        MaxWidth = 920,
        MaxHeight = 640,
    },
};
local function n(c)
    local l, j = RH_P(58, function()
        local l = "RVXHub/RiverHunter_" .. c;
        if isfile(l) then
            return getcustomasset(l);
        end;
    end);
    return l and j or "";
end;
if L.LogoImage == "" then
    L.LogoImage = n("logo.png");
end;
if L.BgImage == "" then
    L.BgImage = n("bg.png");
end;
local B = {
    Bg = Color3.fromRGB(10, 6, 20),
    Bg2 = Color3.fromRGB(19, 11, 38),
    Panel = Color3.fromRGB(26, 16, 50),
    PanelHi = Color3.fromRGB(40, 24, 74),
    Stroke = Color3.fromRGB(72, 42, 124),
    Accent = Color3.fromRGB(150, 62, 255),
    AccentHi = Color3.fromRGB(203, 128, 255),
    AccentLo = Color3.fromRGB(86, 28, 168),
    Silver = Color3.fromRGB(216, 210, 230),
    Text = Color3.fromRGB(242, 234, 255),
    SubText = Color3.fromRGB(160, 144, 194),
    Good = Color3.fromRGB(96, 224, 150),
    Bad = Color3.fromRGB(235, 70, 100),
};
local y = i.TouchEnabled and not i.KeyboardEnabled;
local T = y and 1.15 or 1;
local function R(c)
    return math.floor(c * T + 0.5);
end;
local function w(c, H)
    for H, p in pairs(H) do
        c[H] = p;
    end;
    return c;
end;
local function b(c, l, j)
    local i = Instance.new(c);
    if i:IsA("GuiObject") then
        i.BorderSizePixel = 0;
        i.BackgroundTransparency = 1;
    end;
    if i:IsA("GuiButton") then
        i.AutoButtonColor = false;
        if i:IsA("TextButton") then
            i.Text = "";
        end;
    end;
    local M;
    if l then
        for c, l in pairs(l) do
            if c == "Parent" then
                M = l;
            else
                i[c] = l;
            end;
        end;
    end;
    if j then
        for c, l in ipairs(j) do
            l.Parent = i;
        end;
    end;
    i.Parent = M;
    return i;
end;
local function J(c)
    return b("UICorner", {
        CornerRadius = (c == "full") and UDim.new(1, 0) or UDim.new(0, c),
    });
end;
local function Y(c, l, j, i)
    return b("UIStroke", {
        Color = c,
        Thickness = l or 1,
        Transparency = j or 0,
        ApplyStrokeMode = i or Enum.ApplyStrokeMode.Border,
    });
end;
local function I(c)
    local l = {};
    for c, j in ipairs(c) do
        table.insert(l, ColorSequenceKeypoint.new(j[1], j[2]));
    end;
    return ColorSequence.new(l);
end;
local x = I({
    {
        0,
        B.AccentLo,
    },
    {
        1,
        B.Accent,
    },
});
local e = I({
    {
        0,
        B.AccentLo,
    },
    {
        0.5,
        B.AccentHi,
    },
    {
        1,
        B.AccentLo,
    },
});
local W = I({
    {
        0,
        B.Silver,
    },
    {
        1,
        B.AccentHi,
    },
});
local U = {
    Activity = "สถานะการทำงาน",
    ["No activity yet"] = "ยังไม่มีรายการ",
    Home = "หน้าหลัก",
    Main = "หลัก",
    Visual = "ภาพ",
    Settings = "ตั้งค่า",
    ["Welcome back,"] = "ยินดีต้อนรับกลับมา",
    PLATFORM = "แพลตฟอร์ม",
    PING = "ปิง",
    Core = "ระบบหลัก",
    Actions = "การทำงาน",
    Display = "การแสดงผล",
    Interface = "หน้าต่าง",
    ["Danger zone"] = "โซนอันตราย",
    ["Feature One"] = "ฟีเจอร์ที่ 1",
    Intensity = "ความแรง",
    Mode = "โหมด",
    ["Auto Mode"] = "โหมดอัตโนมัติ",
    Speed = "ความเร็ว",
    Safe = "ปลอดภัย",
    Balanced = "สมดุล",
    Turbo = "เทอร์โบ",
    ["Run Action"] = "เริ่มทำงาน",
    Action = "การทำงาน",
    ["Button pressed"] = "กดปุ่มแล้ว",
    ["Show Overlay"] = "แสดงโอเวอร์เลย์",
    Opacity = "ความโปร่งใส",
    Notifications = "การแจ้งเตือน",
    ["Floating Logo On Minimize"] = "โลโก้ลอยเมื่อย่อ",
    ["Reset Window Size & Position"] = "รีเซ็ตขนาดและตำแหน่งหน้าต่าง",
    ["Unload Honymoon Hub"] = "ปิด Honymoon Hub",
    ["Tap the logo to reopen"] = "แตะโลโก้เพื่อเปิดใหม่",
    ["Starting..."] = "กำลังเริ่ม...",
    Ready = "พร้อมใช้งาน",
    ["Please wait"] = "รอสักครู่",
    Loading = "กำลังโหลด",
    ["Initializing core"] = "เตรียมระบบหลัก",
    ["Preloading assets"] = "โหลดรูปภาพ",
    ["Detecting platform"] = "ตรวจอุปกรณ์",
    ["Loading features"] = "โหลดฟังก์ชัน",
    ["Linking remotes..."] = "เชื่อมระบบเกม...",
    ["Building features"] = "สร้างฟังก์ชัน",
    Finalizing = "เก็บรายละเอียด",
    ["All modules loaded successfully."] = "โหลดครบทุกระบบแล้ว",
    ["load failed: "] = "โหลดไม่สำเร็จ: ",
    Mobile = "มือถือ",
    Console = "คอนโซล",
    PC = "คอม",
};
U[L.ToggleKey.Name .. " = show / hide"] = L.ToggleKey.Name .. " = แสดง / ซ่อน";
local X = {};
for c, l in pairs(U) do
    X[string.upper(c)] = l;
end;
local g = {
    Current = "TH",
    _entries = {},
    _hooks = {},
    en = {},
};
RH_P(190, function()
    if isfile("RVXHub/RiverHunter_lang.txt") and readfile("RVXHub/RiverHunter_lang.txt") == "EN" then
        g.Current = "EN";
    end;
end);
function g.addEn(c)
    for c, l in pairs(c) do
        g.en[c] = l;
        g.en[string.upper(c)] = l;
    end;
end;
function g.tr(c)
    if g.Current == "TH" then
        return (U[c] or X[c]) or c;
    end;
    return g.en[c] or c;
end;
function g.auto(c)
    local l = c.Text;
    if (U[l] or X[l]) or g.en[l] then
        table.insert(g._entries, {
            c,
            l,
        });
        c.Text = g.tr(l);
    end;
    return c;
end;
function g.set(c)
    g.Current = c;
    for c, l in ipairs(g._entries) do
        if l[1].Parent then
            l[1].Text = g.tr(l[2]);
        end;
    end;
    for c, H in ipairs(g._hooks) do
        RH_P(216, H);
    end;
end;
local function m(c, l)
    return g.auto(b("TextLabel", w({
        Font = Enum.Font.BuilderSansMedium,
        TextColor3 = B.Text,
        TextSize = R(14),
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "",
    }, c), l));
end;
local function v(c, l)
    return g.auto(b("TextButton", w({
        Font = Enum.Font.BuilderSansMedium,
        TextColor3 = B.Text,
        TextSize = R(14),
        Text = "",
    }, c), l));
end;
local function V(c, l, i, M, o)
    local C = j:Create(c, TweenInfo.new(l, M or Enum.EasingStyle.Quint, o or Enum.EasingDirection.Out), i);
    C:Play();
    return C;
end;
local function P(c, ...)
    if type(c) ~= "function" then
        return;
    end;
    local l, j = RH_P(249, c, ...);
    if not l then
        warn("[RVX RiverHunter] callback error: " .. tostring(j));
    end;
end;
local S = {
    _items = {},
};
function S.Add(c, l)
    table.insert(c._items, l);
    return l;
end;
function S.Clean(c)
    for c, l in ipairs(c._items) do
        local j = typeof(l);
        if j == "RBXScriptConnection" then
            l:Disconnect();
        elseif j == "Instance" then
            l:Destroy();
        elseif j == "function" then
            RH_P(268, l);
        end;
    end;
    table.clear(c._items);
end;
local h = {
    Win = {},
    Float = {},
};
local function f(c, l, i, M, o, C)
    local u = j:Create(l, TweenInfo.new(i, o or Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, C or false), M);
    table.insert(h[c], u);
    return u;
end;
local function s(c, H)
    for c, p in ipairs(h[c]) do
        if H then
            p:Play();
        else
            p:Pause();
        end;
    end;
end;
local function Z(c, l, j, M)
    c.InputBegan:Connect(RH_C(291, function(c)
        local o = c.UserInputType;
        if o ~= Enum.UserInputType.MouseButton1 and o ~= Enum.UserInputType.Touch then
            return;
        end;
        if l and l() == false then
            return;
        end;
        local C = Vector2.new(c.Position.X, c.Position.Y);
        local u = os.clock();
        local A, L;
        A = i.InputChanged:Connect(RH_C(302, function(l)
            if l.UserInputType == Enum.UserInputType.MouseMovement or (o == Enum.UserInputType.Touch and l == c) then
                j(Vector2.new(l.Position.X, l.Position.Y) - C);
            end;
        end));
        L = c.Changed:Connect(RH_C(307, function()
            if c.UserInputState == Enum.UserInputState.End then
                A:Disconnect();
                L:Disconnect();
                if M then
                    M(Vector2.new(c.Position.X, c.Position.Y) - C, os.clock() - u);
                end;
            end;
        end));
    end));
end;
if shared.VEXORA_VX and shared.VEXORA_VX.Unload then
    RH_P(323, shared.VEXORA_VX.Unload);
end;
local K = A:FindFirstChild("VEXORA_VX");
if K then
    K:Destroy();
end;
local q = {
    Flags = {},
    Version = L.Version,
    Saved = {},
    _cb = {},
};
local d = "RVXHub/RiverHunter_cfg_" .. (tostring(game.PlaceId) .. ".json");
RH_P(333, function()
    if isfile(d) then
        q.Saved = (game:GetService("HttpService")):JSONDecode(readfile(d)) or {};
    end;
end);
function q.SaveConfig(c)
    local l = RH_P(337, function()
        RH_P(338, makefolder, "RVXHub");
        local c = {};
        for l, j in pairs(q.Flags) do
            if type(j) ~= "userdata" then
                c[l] = j;
            end;
        end;
        for l, j in pairs(q.Saved or {}) do
            if c[l] == nil and q.Flags[l] == nil then
                c[l] = j;
            end;
        end;
        writefile(d, (game:GetService("HttpService")):JSONEncode(c));
    end);
    return l;
end;
local r = false;
function q._dirty()
    if r then
        return;
    end;
    r = true;
    RH_delay(351, 1, function()
        r = false;
        q:SaveConfig();
    end);
end;
local function k(c, l, j)
    local i = q.Saved[c];
    if type(i) == l then
        return i;
    end;
    return j;
end;
local Q = {
    Notifications = true,
    ShowFloatingLogo = true,
};
local z = b("ScreenGui", {
    Name = "RVX_RiverHunter",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = A,
});
do
    local c = 0;
    while z.AbsoluteSize.X < 10 and c < 2 do
        c += task.wait();
    end;
end;
local a = {
    Ready = false,
    Progress = 0,
    Status = "Waiting",
    Failed = {},
    _tasks = {},
    _callbacks = {},
    _started = false,
    _nv = S:Add(Instance.new("NumberValue")),
    Changed = S:Add(Instance.new("BindableEvent")),
    Log = S:Add(Instance.new("BindableEvent")),
    ReadyEvent = S:Add(Instance.new("BindableEvent")),
};
q.Loader = a;
a._nv.Changed:Connect(RH_C(508, function(c)
    a.Progress = c;
    a.Changed:Fire(c, a.Status);
end));
function a.AddTask(c, l, j, i)
    assert(type(j) == "function", "Loader:AddTask expects a function");
    table.insert(c._tasks, {
        name = l,
        fn = j,
        weight = i or 1,
    });
end;
function q.ApplySaved(c)
    for c, l in pairs(q.Saved) do
        local j = q._cb[c];
        if j then
            P(j, l);
        end;
    end;
end;
function a.OnReady(c, l)
    if c.Ready then
        RH_spawn(527, l);
    else
        table.insert(c._callbacks, l);
    end;
end;
function a.Wait(c)
    if not c.Ready then
        c.ReadyEvent.Event:Wait();
    end;
end;
function a._setStatus(c, l)
    c.Status = l;
    c.Changed:Fire(c.Progress, l);
end;
function a._tweenTo(c, l, i)
    if c._tween then
        c._tween:Cancel();
    end;
    c._tween = j:Create(c._nv, TweenInfo.new(i, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Value = l,
    });
    c._tween:Play();
    return c._tween;
end;
function a.Start(c)
    if c._started then
        return;
    end;
    c._started = true;
    RH_spawn(558, function()
        local l = 0;
        for c, j in ipairs(c._tasks) do
            l += j.weight;
        end;
        l = math.max(l, 1);
        local j = 0;
        for i, M in ipairs(c._tasks) do
            c:_setStatus(M.name);
            local o = os.clock();
            local C, u = j / l, M.weight / l;
            local A, L = RH_P(569, M.fn, function(l, j)
                if j then
                    c:_setStatus(j);
                end;
                c:_tweenTo(C + u * math.clamp(l or 0, 0, 1), 0.2);
            end);
            (c:_tweenTo(C + u, 0.3)).Completed:Wait();
            j += M.weight;
            if A then
                c.Log:Fire(M.name, true, string.format("%d ms", math.floor(((os.clock() - o)) * 1000)));
            else
                table.insert(c.Failed, M.name);
                warn("[RVX RiverHunter] load task failed: " .. (M.name .. (" - " .. tostring(L))));
                c.Log:Fire(M.name, false, "failed");
            end;
        end;
        c:_setStatus("Ready");
        (c:_tweenTo(1, 0.25)).Completed:Wait();
        c.Ready = true;
        c.ReadyEvent:Fire();
        for c, H in ipairs(c._callbacks) do
            RH_spawn(590, H);
        end;
        table.clear(c._callbacks);
    end);
end;
g.addEn({
    ["แสดงตำแหน่งบ้านเรา"] = "Show my house",
    ["ออโต้ตกปลา"] = "Auto Fish",
    ["เดินไปจุดปลาโผล่"] = "Walk to fish spots",
    ["คุมเหยื่อเข้าวงขาว"] = "Steer lure to ring",
    ["ตกที่เดิม"] = "Stay in place",
    ["ล็อกตัวขณะตก"] = "Lock while fishing",
    ["ทำภารกิจออโต้"] = "Auto quests",
    ["ล็อกโซนตก"] = "Fishing zone",
    ["ซื้อตั๋วอุทยานเอง"] = "Auto park ticket",
    ["ไปโซนที่ได้เงินดีสุด"] = "Best-money zone",
    ["ให้ระบบเลือกเอง"] = "Auto",
    ["เปลี่ยนเหยื่อ"] = "Change lure",
    ["อัปเกรดอุปกรณ์ออโต้"] = "Auto gear upgrade",
    ["เงินสำรอง"] = "Reserve money",
    ["ซื้อ/อัปตอนนี้"] = "Upgrade now",
    ["ถังเต็มเดินไปขาย"] = "Walk to sell",
    ["ถังเต็มใช้เรือไปขาย"] = "Boat to sell",
    ["วาปด่วนด้วยเรือ"] = "Quick Travel",
    ["ไปขายปลาตอนนี้"] = "Sell now",
    ["ขายปลาราคาต่ำกว่า"] = "Sell below price",
    ["เก็บปลาดีเข้าตู้"] = "Keep good fish",
    ["เติมตู้ที่ว่าง"] = "Fill empty tanks",
    ["ปลา 4★ ขึ้นไปคือปลาดี"] = "4★+ is good",
    ["ปลาเป้าหมายคือปลาดี"] = "Targets are good",
    ["ล่าบอสออโต้"] = "Auto boss",
    ["ไม่ล่าบอสกลางคืน"] = "No boss at night",
    ["ตกเขตห้ามแบบหลบเจ้าของ"] = "Sneak fish",
    ["แจ้งเตือนบอส"] = "Boss alerts",
    ["ถูกงัดตู้ให้กลับบ้าน"] = "Return when raided",
    ["แจ้งเตือนบ้าน/ตู้"] = "House alerts",
    ["ไปเลย"] = "Go",
    ["กลับบ้านตอนนี้"] = "Go home now",
    ["วาปเรือไปโซนอื่น"] = "Boat warp",
    ["ขับเรือไปตกเอง"] = "Boat fishing",
    ["โซนขับเรือ"] = "Boat zone",
    ["เรือที่จะซื้อ"] = "Boat to buy",
    ["เก็บเงินซื้อเรือ"] = "Save for boat",
    ["เปิดแผนที่ทั้งหมด"] = "Unlock map",
    ["เรียกช้าง"] = "Call elephant",
    ["รับรางวัลสมุดปลา"] = "Claim book rewards",
    ["ข้ามฉากจับปลา"] = "Skip catch scene",
    ["ความเร็ววิ่ง"] = "Walk speed",
    ["กัน AFK"] = "Anti-AFK",
    ["ลดแลค"] = "Reduce lag",
    ["หว่านแหออโต้"] = "Auto net",
    ["สแกนฝูงปลา"] = "Scan schools",
    ["เก็บผลไม้ออโต้"] = "Auto harvest",
    ["เปิด ESP"] = "Enable ESP",
    ["ระยะแสดง (ม.)"] = "Max range (m)",
    ["ขนาดตัวอักษร %"] = "Text size %",
    ["ปลาบอส"] = "Boss fish",
    ["สแกนปลาบอส"] = "Scan bosses",
    ["ร้านค้า/จุดขาย"] = "Shops",
    ["เรือ/มอไซค์"] = "Vehicles",
    ["บันทึกการตั้งค่า"] = "Save settings",
    ["ดูแลตู้ปลาออโต้"] = "Auto tank care",
    ["ตกจนถังเต็มค่อยกลับ"] = "Batch trip",
    ["จ้างคนดูแลตู้"] = "Hire tank keeper",
    ["สร้างบ้านออโต้"] = "Auto build",
    ["รีเบิร์ธออโต้"] = "Auto rebirth",
    ["รีเบิร์ธตอนนี้"] = "Rebirth now",
    ["ขี่มอไซค์เมื่อไกล"] = "Use motorbike",
    ["ซื้อมอไซค์สปอร์ต"] = "Buy sport bike",
    ["โปรยเหยื่ออ่อยออโต้"] = "Auto chum",
    ["ซื้อเหยื่ออ่อยเมื่อหมด"] = "Buy chum",
    ["เจ้าของบ้านที่ขโมย"] = "Victim",
    ["ปลาแพงสุดที่ขโมยได้"] = "Best steal",
    ["ผู้ควบคุมการขโมย"] = "Steal control",
    ["งัดตู้ออโต้"] = "Auto pick",
    ["เล่นมินิเกมงัดให้"] = "Lockpick helper",
    ["ซื้อชะแลงออโต้"] = "Auto crowbar",
    ["ซื้อชะแลงตอนนี้"] = "Buy crowbar",
    ["กันจระเข้"] = "Anti-croc",
    ["รอเจ้าของห่างก่อนขโมย"] = "Wait for owner away",
    ["ใช้เรือวาปไปขโมย"] = "Boat steal",
    ["กลับบ้านก่อน 19:00"] = "Home before 19:00",
    ["ขโมยตอนนี้ 1 ครั้ง"] = "Steal once",
    ["เตือนเมื่อมีคนเข้าเขตบ้าน"] = "Intruder alert",
    ["ระยะเขตบ้าน"] = "House range",
    ["ย้ายเซิร์ฟหนีโจร"] = "Hop from thieves",
    ["ระยะจากบ่อ"] = "Pond range",
    ["ไม่นับเพื่อน"] = "Ignore friends",
    ["หาเซิร์ฟปลาแพง"] = "Find rich server",
    ["หาเซิร์ฟก่อนมืด"] = "Pre-dark scan",
    ["จำนวนเซิร์ฟที่ดู"] = "Servers to scan",
    ["หยุดเมื่อปลาราคาเกิน"] = "Stop at price",
    ["แบบเซิร์ฟที่ย้าย"] = "Server type",
    ["ย้ายเซิร์ฟตามที่เลือก"] = "Auto hop",
    ["จัดถังก่อนปลาเครียด"] = "Bucket triage",
    ["สลับตัวถูกเป็นตัวแพง"] = "Swap for better",
    ["ไล่ตีโจรออโต้"] = "Auto defend",
    ["ระยะไล่โจร"] = "Chase range",
    ["ไม้ตีรัวออโต้"] = "Auto bat",
    ["ระยะตีไกลสุด"] = "Max hit range",
    ["ไม้ตี: กดค้างตีรัว"] = "Hold to spam",
    ["ประกันตัวออกคุก"] = "Auto bail",
    ["ย้ายปลาแพงเข้าเซฟ"] = "Move to safe",
    ["ราคาขั้นต่ำเข้าเซฟ"] = "Safe min price",
    ["ระยะหนีตอนแบกปลา"] = "Flee range",
    ["ล้างที่เลือก"] = "Clear",
    ["เลือกปลาที่อยากตก"] = "Pick target fish",
    ["เลือกปลาที่เก็บ"] = "Pick keep fish",
    ["เลือกปลาเข้าตู้"] = "Pick tank fish",
    ["ปลาที่จะวาปไปจับ"] = "Fish to warp to",
    ["วาปไปจับปลา"] = "Warp & catch",
    ["ล่าปลาสวยงามให้ครบ"] = "Collect ornamentals",
    ["เก็บปลาที่เลือกตอนนี้"] = "Collect now",
    ["เลือกปลาในถังที่เก็บ"] = "Pick bucket fish",
    ["รีเฟรชถังเรือ"] = "Refresh bucket",
    ["ซื้อกุญแจตู้ออโต้"] = "Auto tank locks",
    ["ใส่กุญแจทุกตู้"] = "Lock all tanks",
    ["ทดสอบสัญญาณขโมย"] = "Test alarm",
    ["ตกปลา"] = "Fishing",
    ["ภารกิจ/โซน"] = "Quests & zone",
    ["หว่านแห"] = "Net",
    ["วาปด่วน"] = "Quick travel",
    ["เรือ"] = "Boat",
    ["ขับเรือตกปลา"] = "Boat fishing",
    ["ซื้อเรือ"] = "Buy boat",
    ["เหยื่อ"] = "Lure",
    ["เลือกปลา"] = "Target fish",
    ["สวน/ผลไม้"] = "Farm",
    ["อุปกรณ์"] = "Gear",
    ["อุปกรณ์ที่ใส่"] = "Equipped",
    ["เก็บเข้าบ้าน"] = "Keep",
    ["ถังปลา"] = "Bucket",
    ["เปิด/ปิด"] = "Toggle",
    ["ร้านค้า/ยานพาหนะ"] = "Places",
    ["ตอนขโมย"] = "While stealing",
    ["ไล่โจร/คุก"] = "Defense",
    ["เลือกเซิร์ฟ"] = "Server pick",
    ["ย้ายเซิร์ฟ"] = "Server hop",
    ["จากเกม"] = "Game log",
    ["เลือกเหยื่ออัตโนมัติ"] = "Auto lure",
    ["เลือกเหยื่อ"] = "Pick lure",
    ["สมุดบันทึก"] = "Log",
    ["ตัวละคร"] = "Character",
    ["ต้องมีแหในตัว"] = "Needs a net",
    ["ค่าคันเบ็ด"] = "Rod stats",
    ["ขโมยได้ 19:00-05:30 · ถูกตี 3 ครั้ง = คุก 60 วิ"] = "Night only 19:00-05:30; 3 hits = jail 60s",
    ["เรือวาปขโมยได้เฉพาะบ่อดิน (ไม่ใช่ตู้)"] = "Boat steal: dirt ponds only",
});
-- ===================== RVX UI adapter (แทน UI เดิมของสคริปต์ต้นฉบับทั้งหมด) =====================
local diagSeen = {}
local function RVXDiag(tag, fn)
	local ok, err = pcall(fn)
	if not ok and not diagSeen[tag] then
		diagSeen[tag] = true
		warn("[RVX RiverHunter] preview " .. tag .. ": " .. tostring(err))
	end
end
-- ใช้สีกลางตามธีม rvxui แทนสีม่วงเดิม (การ์ด/ช่องเลือกจะกลมกลืนกับพื้นหลัง)
B.Panel = Color3.fromRGB(36, 36, 40)
B.PanelHi = Color3.fromRGB(46, 46, 51)
B.Stroke = Color3.fromRGB(66, 66, 72)
local RVXui = RVXWindow.UI
local RVXTabs = RVXWindow.RVXGameSection or RVXWindow
local CT = {}
local unloaded = false
local TAB_ICON = {
	Home = "home", ["หลัก"] = "bolt", ["เก็บ/ขาย"] = "basket", ["บ้าน"] = "box", ESP = "eye",
	["บอส"] = "skull", ["ขโมยปลา"] = "ghost", ["ตั้งค่าขั้นสูง"] = "settings",
}

-- ข้อความสองภาษา: ใช้ตารางแปลของสคริปต์เดิม (g.tr) สร้างเป็น { en, th } ให้ rvxui สลับภาษาเอง
local function biname(n)
	if type(n) == "table" then
		if n.en then return { en = tostring(n.en), th = tostring(n.th or n.en) } end
		return n
	end
	n = tostring(n)
	local cur = g.Current
	g.Current = "EN"
	local en = g.tr(n)
	g.Current = "TH"
	local th = g.tr(n)
	g.Current = cur
	if en == th then return n end
	return { en = en, th = th }
end

do
	local function syncLang()
		local l = (RVXui.lang == "th") and "TH" or "EN"
		if g.Current ~= l then pcall(g.set, l) end
	end
	syncLang()
	pcall(function() table.insert(RVXui._hooks, syncLang) end)
end

function q.Notify(_, title, text, secs, color)
	local kind = "info"
	if color == B.Good then kind = "success" elseif color == B.Bad then kind = "error" end
	pcall(function()
		RVXui:Notify({ Type = kind, Title = biname(title or ""), Text = biname(text or ""), Duration = tonumber(secs) or 3 })
	end)
end
function q.TextTabs() end

local SEC_ICON = {
	["ตกปลา"]="target",["ภารกิจ/โซน"]="flag",["เหยื่ออ่อย"]="drop",["สถานะ"]="info",["หว่านแห"]="repeat",
	["วาปด่วน"]="rocket",["เรือ"]="navigation",["ขับเรือตกปลา"]="navigation",["ซื้อเรือ"]="coin",["เหยื่อ"]="drop",
	["เลือกปลา"]="star",["สวน/ผลไม้"]="leaf",["อุปกรณ์"]="hammer",["อุปกรณ์ที่ใส่"]="box",["ขาย"]="coin",
	["เก็บเข้าบ้าน"]="home",["ตู้เซฟ"]="lock",["ถังปลา"]="basket",["บันทึก"]="file-text",["เปิด/ปิด"]="power",
	["ปลา"]="eye",["ร้านค้า/ยานพาหนะ"]="car",["ผู้เล่น"]="users",["บ้าน"]="home",["ตอนขโมย"]="ghost",
	["ดูแลตู้"]="heart",["แจ้งเตือนบ้าน"]="bell",["กุญแจตู้"]="lock",["ไล่โจร/คุก"]="shield",["รีเบิร์ธ"]="refresh",
	["มอเตอร์ไซค์"]="car",["ย้ายเซิร์ฟ"]="globe",["เลือกเซิร์ฟ"]="globe",["จากเกม"]="info",["เลือกเหยื่ออัตโนมัติ"]="drop",
	["เลือกเหยื่อ"]="drop",["สมุดบันทึก"]="file-text",["ตัวละคร"]="user",["ค่าคันเบ็ด"]="settings",["โปรไฟล์"]="user",
	["หลัก"]="bolt",["เก็บ/ขาย"]="basket",ESP="eye",["บอส"]="skull",["ขโมยปลา"]="ghost",["ตั้งค่าขั้นสูง"]="settings",
	["แผน"]="info",["เลือก"]="search",
}
local function secIcon(t) return SEC_ICON[tostring(t)] or "box" end
local CTRL = {}
function q.ApplySaved()
	-- ใช้ค่าที่ UI จำไว้ (rvxui) แล้วสั่งให้ฟังก์ชันทำงานตามค่านั้นหลังโหลดเสร็จ
	for flag, c in pairs(CTRL) do
		local v = q.Flags[flag]
		if c.cb and (c.kind ~= "toggle" or v == true) then P(c.cb, v) end
	end
end
local Hz = {}
local function lastRow(sec)
	local o = sec.order
	for _, c in ipairs(sec.holder:GetChildren()) do
		if c:IsA("GuiObject") and c.LayoutOrder == o then return c end
	end
end
function Hz._S(self)
	if not self._sec then self._sec = self._tab:Section(biname(self._name or "Main"), "left", secIcon(self._name)) end
	return self._sec
end
Hz.__index = function(t, k2)
	local v = Hz[k2]
	if v ~= nil then return v end
	if k2 == "_order" then return Hz._S(t).order end
	if k2 == "Page" then
		local sec = Hz._S(t)
		return setmetatable({}, {
			__index = function(_, key)
				local h = sec.holder
				local val = h[key]
				if type(val) == "function" then return function(_, ...) return val(h, ...) end end
				return val
			end,
			__newindex = function(_, key, val) sec.holder[key] = val end,
		})
	end
	return nil
end
function Hz._setLocked() end
function Hz._applyCompact() end
function Hz._row(self, h) return Hz._S(self):Custom(h, true) end
function Hz.AddCard(self, h, transparent) return Hz._S(self):Custom(h, not transparent) end
function Hz.Split(self)
	return setmetatable({ _tab = self._tab, _name = self._name }, Hz), setmetatable({ _tab = self._tab, _name = self._name }, Hz)
end
function Hz.AddSection(self, title)
	self._sec = self._tab:Section(biname(title), "left", secIcon(title))
	return self._sec.card
end
function Hz.AddLabel(self, text)
	local o = Hz._S(self):Label(biname(text))
	return {
		Set = function(_, t) pcall(function() o.Frame.Text = RVXui:T(biname(t)) end) end,
		Instance = o.Frame,
	}
end
function Hz.AddButton(self, o)
	local sec = Hz._S(self)
	sec:Button({ Name = biname(o.Name), Desc = o.Desc and biname(o.Desc) or nil, Primary = o.Primary, Callback = function()
		if not a.Ready then return end
		P(o.Callback)
	end })
	return lastRow(sec)
end
function Hz.AddToggle(self, o)
	local sec = Hz._S(self)
	local flag = o.Flag or o.Name
	local state = k(flag, "boolean", o.Default == true)
	q._cb[flag] = o.Callback
	local tg
	tg = sec:Toggle({ Name = biname(o.Name), Desc = o.Desc and biname(o.Desc) or nil, Default = state, Callback = function(v)
		v = v and true or false
		q.Flags[flag] = v
		if a.Ready then
			P(o.Callback, v)
			if q.OnToggle then P(q.OnToggle, flag, v) end
			q._dirty()
		end
		task.defer(function()
			if tg then pcall(function() tg:Set(q.Flags[flag] == true, true) end) end
		end)
	end })
	q.Flags[flag] = state
	CTRL[flag] = { kind = "toggle", cb = o.Callback }
	local ctl = {
		Set = function(_, v) tg:Set(v and true or false) end,
		Get = function() return tg:Get() end,
	}
	q._tg = q._tg or {}
	q._tg[flag] = ctl
	return ctl
end
function Hz.AddSlider(self, o)
	local sec = Hz._S(self)
	local flag = o.Flag or o.Name
	local mn, mx = o.Min or 0, o.Max or 100
	local val = math.clamp(k(flag, "number", o.Default or mn), mn, mx)
	q._cb[flag] = o.Callback
	local sl
	sl = sec:Slider({ Name = biname(o.Name), Desc = o.Desc and biname(o.Desc) or nil, Min = mn, Max = mx, Step = o.Step or 1, Default = val, Suffix = o.Suffix, Callback = function(v)
		q.Flags[flag] = v
		if a.Ready then
			P(o.Callback, v)
			q._dirty()
		end
	end })
	q.Flags[flag] = val
	CTRL[flag] = { kind = "slider", cb = o.Callback }
	return { Set = function(_, v) sl:Set(v) end, Get = function() return sl:Get() end }
end
function Hz.AddDropdown(self, o)
	local sec = Hz._S(self)
	local flag = o.Flag or o.Name
	local vals = o.Values or o.Options or {}
	local def = o.Default or vals[1]
	if table.find(vals, q.Saved[flag]) then def = q.Saved[flag] end
	q._cb[flag] = o.Callback
	local opts = {}
	for i, v in ipairs(vals) do
		if type(v) == "string" then
			local bn = biname(v)
			opts[i] = (type(bn) == "table") and { id = v, en = bn.en, th = bn.th } or v
		else
			opts[i] = v
		end
	end
	local muted = false
	local dd
	dd = sec:Dropdown({ Name = biname(o.Name), Options = opts, Default = def, Callback = function(v)
		q.Flags[flag] = v
		if muted then return end
		if a.Ready then
			P(o.Callback, v)
			q._dirty()
		end
	end })
	q.Flags[flag] = def
	CTRL[flag] = { kind = "dropdown", cb = o.Callback }
	return {
		Get = function() return dd:Get() end,
		Set = function(_, v) muted = true pcall(function() dd:Set(v) end) muted = false q.Flags[flag] = v end,
	}
end
function Hz.AddInput(self, o)
	local sec = Hz._S(self)
	local flag = o.Flag or o.Name
	local cur = k(flag, "number", o.Default or 0)
	q._cb[flag] = o.Callback
	local inp
	local function apply(v, fire)
		v = math.clamp(math.floor(tonumber(v) or 0), o.Min or 0, o.Max or 1000000000)
		cur = v
		q.Flags[flag] = v
		pcall(function() inp:Set(tostring(v)) end)
		if fire and a.Ready then
			P(o.Callback, v)
			q._dirty()
		end
	end
	inp = sec:Input({ Name = biname(o.Name), Placeholder = o.Placeholder or "0", Default = tostring(cur), Callback = function(t)
		apply(t, true)
	end })
	q.Flags[flag] = cur
	CTRL[flag] = { kind = "input", cb = o.Callback }
	return { Get = function() return cur end, Set = function(_, v) apply(v, true) end }
end

function q.AddTab(_, name, emoji)
	local rawTab = RVXTabs:Tab({ Title = biname(name), Icon = TAB_ICON[name] or "file" })
	local raw = rawTab.raw or rawTab
	local tab = setmetatable({ _tab = raw, _name = name, _rt = rawTab, _rec = raw.rec }, Hz)
	table.insert(CT, tab)
	pcall(function()
		local grp = raw.rec.group
		grp:GetPropertyChangedSignal("Visible"):Connect(function()
			if grp.Visible then P(tab.OnShow) else P(tab.OnHide) end
		end)
	end)
	return tab
end
function q.SelectTab(_, tab)
	pcall(function() RVXui:Select(tab._rec) end)
end
local rvxWin = {
	Open = function() pcall(function() RVXui:SetVisible(true) end) end,
	Minimize = function() pcall(function() RVXui:SetVisible(false) end) end,
	Toggle = function() pcall(function() RVXui:SetVisible(not RVXui.visible) end) end,
}
function q.Unload()
	if unloaded then return end
	unloaded = true
	task.delay(0.05, function()
		S:Clean()
		pcall(function() z:Destroy() end)
		if shared.VEXORA_VX == q then shared.VEXORA_VX = nil end
	end)
end
q.Window = rvxWin
shared.VEXORA_VX = q
pcall(function() if RVXWindow.OnDestroy then RVXWindow:OnDestroy(function() q.Unload() end) end end)

-- re-exec หลังย้ายเซิร์ฟ: ใช้ตัวโหลด RVX Hub (คีย์เดิมที่ผูกไว้ตอนล็อกอิน)
pcall(function()
	local env = getgenv()
	local au = env.RVX_AUTH
	if type(env.RH_REEXEC) ~= "string" and type(au) == "table" and au.key and au.device then
		local function enc(v)
			return (tostring(v):gsub("[^%w%-_%.~]", function(c) return string.format("%%%02X", string.byte(c)) end))
		end
		local function clean(v) return (tostring(v):gsub("[^%w%-_%.~]", "")) end
		local src = "repeat task.wait(0.3) until game:IsLoaded() and game:GetService('Players').LocalPlayer\ntask.wait(3)\n"
			.. "getgenv().RVX_AUTH={key='" .. clean(au.key) .. "',device='" .. clean(au.device) .. "'}\n"
			.. "loadstring(game:HttpGet('https://www.rvxhub.site/raw/cca31b760609d8fc/hub.lua?k=" .. enc(au.key) .. "&d=" .. enc(au.device) .. "&t='..tostring(os.time())))()"
		env.RH_REEXEC = src
		env.VEXORA_REEXEC = src
	end
end)

function q.Activity() end
local function ig()
    local c = game:GetService("ReplicatedStorage");
    local j = c:WaitForChild("FishingRemotes", 5);
    if not j then
        error("FishingRemotes not found (wrong game?)");
    end;
    local i, o, C, A = j.Cast, j.Input, j.State, j.Tick;
    local L = {
        Auto = false,
        Lure = "frog",
        Aim = true,
        AlertRare = true,
        BestBait = false,
        AutoDig = true,
        AutoBuy = true,
        BuyItem = "bait:shrimp",
        BuyMin = 3,
        ErrandRange = 220,
        AutoUp = true,
        SkipShow = true,
        AutoQuest = true,
        LockWalk = true,
        RetrieveMul = 1,
        SteerAmp = 0.5,
        AutoNet = false,
        AutoFarm = false,
        AutoPick = true,
        AutoBar = true,
        AutoCare = true,
        UpMax = 8,
        Reserve = 500,
        Range = "ทั้งหมด",
        MaxPower = 0.6,
        JerkGap = 3,
        MaxTen = 0.75,
        Steer = true,
        Counter = true,
        FastTug = true,
        NoReelTug = true,
        Equip = true,
        PoleTap = true,
        WalkSpeed = 24,
        FishPerSpot = 0,
        AutoMove = true,
        MoveRange = 600,
        MoveZone = "โซนเดิม",
        NoRiseMove = 75,
        WaitRise = true,
        AutoRelease = false,
        RelPrice = 30,
        AutoSell = true,
        SellAt = 40,
        AlertBig = true,
        BigKg = 10,
        AlertBoss = true,
        AlertHome = true,
        Style = "อัตโนมัติ",
        Target = nil,
        Targets = {},
        BossNoNight = true,
        BestZone = true,
        HomeStore = true,
        FullTrip = true,
        TankFill = true,
        KeepStars = true,
        KeepTarget = false,
        BossHunt = false,
        Guard = false,
        ManualBait = nil,
    };
    RH_P(1935, function()
        local c, l = "PwkeKFgFDRRFB1xQU1RlFxwUEVIEDSsNW09ZSEsbOA0UE3ATGFtKGz8JHixSHFVWVg5eOxIdUgApCwgKQw==", "rhfx7";
        local j = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        local i = {};
        for c = 1, #j, 1 do
            i[j:byte(c)] = c - 1;
        end;
        local M, o, C = {}, 0, 0;
        for l = 1, #c, 1 do
            local j = i[c:byte(l)];
            if j then
                o = o * 64 + j;
                C = C + 6;
                if C >= 8 then
                    C = C - 8;
                    M[#M + 1] = string.char(math.floor(o / 2 ^ C) % 256);
                    o = o % (2 ^ C);
                end;
            end;
        end;
        local u = table.concat(M);
        local A = {};
        for c = 1, #u, 1 do
            A[c] = string.char(bit32.bxor(u:byte(c), l:byte(((c - 1)) % #l + 1)));
        end;
        for c, H in (table.concat(A)):gmatch("(%w+)=([%d%.]+)") do
            L[c] = tonumber(H);
        end;
    end);
    RH_P(1947, function()
        for c, l in pairs(q.Saved or {}) do
            if type(c) == "string" and (c:sub(1, 3) == "RH_" and (type(l) == "boolean" and c ~= "RH_Guard")) then
                L[c:sub(4)] = l;
            end;
        end;
    end);
    L._bootT = os.clock();
    local n = true;
    RH_ctx(L, q);
    RH_spawn(1954, function()
        if u:GetAttribute("InGame") ~= true then
            if not game:IsLoaded() then
                game.Loaded:Wait();
            end;
            local c = os.clock();
            while not u.Character and os.clock() - c < 30 do
                task.wait(0.2);
            end;
            RH_P(1959, function()
                M:UnbindFromRenderStep("TitleScene");
            end);
            local l = u:FindFirstChild("PlayerGui");
            local j = l and l:FindFirstChild("TitleScreen");
            if j then
                j:Destroy();
            end;
            RH_P(1963, function()
                ((require(u.PlayerScripts:WaitForChild("PlayerModule", 5))):GetControls()):Enable();
            end);
            local i = workspace.CurrentCamera;
            i.CameraType, i.FieldOfView = Enum.CameraType.Custom, 70;
            u:SetAttribute("InGame", true);
        end;
        local c = os.clock();
        while os.clock() - c < 15 and n do
            if u:GetAttribute("LoyIntro") == true then
                task.wait(0.3);
                for c, l in ipairs(u.PlayerGui:GetDescendants()) do
                    if l:IsA("TextButton") and (l.Text:find(">>", 1, true) and getconnections) then
                        for c, l in ipairs(getconnections(l.Activated)) do
                            RH_spawn(1974, function()
                                RH_P(1974, l.Fire, l);
                            end);
                        end;
                    end;
                end;
                task.wait(0.5);
                if u:GetAttribute("LoyIntro") ~= true then
                    break;
                end;
            end;
            task.wait(0.2);
        end;
    end);
    local T = {};
    local w = 0;
    local Y = {};
    local function I(c)
        if c == nil then
            return false;
        end;
        for H in pairs(L.Targets) do
            if (tostring(c)):find(H, 1, true) == 1 then
                return true;
            end;
        end;
        return L.Target ~= nil and (tostring(c)):find(L.Target, 1, true) == 1;
    end;
    L.isTarget = I;
    local x = {};
    local e = nil;
    local W = {
        t0 = os.clock(),
        casts = 0,
        fish = 0,
        miss = 0,
        money = 0,
        best = nil,
        rare = 0,
    };
    local X = {};
    local v = {};
    local V = {
        name = nil,
        t0 = nil,
        fights = 0,
        wins = 0,
        best = nil,
    };
    local P, h = nil, nil;
    local f = {};
    RH_P(2001, function()
        f = (require(c.Shared.FishingConfig)).Lures or {};
    end);
    local function s(c, l, j)
        q.Status = {
            title = c,
            detail = l or "",
            color = j or B.Good,
        };
    end;
    L.userMove = RH_F(2007, function()
        if L._ctl == nil then
            L._ctl = false;
            RH_P(2008, function()
                L._ctl = (require(u.PlayerScripts:WaitForChild("PlayerModule", 2))):GetControls();
            end);
        end;
        if not L._ctl then
            return false;
        end;
        local c, l = RH_P(2010, function()
            return (L._ctl:GetMoveVector()).Magnitude > 0.1;
        end);
        return c and l;
    end);
    L._told = {};
    L.tell = function(c, l, j, i, M)
        if os.clock() - ((L._told[c] or -1000000000)) < ((M or 20)) then
            return;
        end;
        L._told[c] = os.clock();
        q:Notify(l, j, 7, i and B.Bad or B.AccentHi);
    end;
    local Z = nil;
    RH_P(2022, function()
        Z = require(c.Shared.CatchShow);
    end);
    local K = Z and Z.play;
    if Z and K then
        RH_P(2025, function()
            Z.play = function(c)
                if not L.SkipShow then
                    return K(c);
                end;
                RH_delay(2028, 0.15, function()
                    RH_P(2029, function()
                        c.onEvent("done");
                    end);
                    RH_P(2030, function()
                        if c.model then
                            c.model:Destroy();
                        end;
                    end);
                end);
                return {
                    holdAt = 0.1,
                };
            end;
        end);
        S:Add(function()
            RH_P(2035, function()
                Z.play = K;
            end);
        end);
    end;
    local function d()
        return u:GetAttribute("FishPhase") or "idle";
    end;
    local function r(c)
        return u:GetAttribute(c);
    end;
    L.parkLeft = function()
        return ((tonumber(u:GetAttribute("ParkUntil")) or 0)) - workspace:GetServerTimeNow();
    end;
    local k, Q = -1, 0;
    local function z(c)
        if c ~= k then
            k = c;
            RH_fire(o, 2043, "reel", c);
        end;
    end;
    local function t(c)
        if u:GetAttribute("FishPhase") == "lure" then
            c = c * ((L.SteerAmp or 1));
        end;
        if c ~= Q then
            Q = c;
            RH_fire(o, 2046, "steer", c);
        end;
    end;
    local N = A.OnClientEvent:Connect(RH_C(2051, function(c)
        if type(c) == "table" then
            T = c;
        end;
    end));
    local E = false;
    local F, D, G = nil, nil, 0;
    local ch, Hh = nil, 0;
    local ph, Oh = nil, {};
    local lh, jh, ih, Mh = nil, 0, false, nil;
    local oh;
    local Ch = {};
    local uh, Ah, Lh = nil, 0, 0;
    local nh, Bh, yh, Th = 0, false, false, "frog";
    local Rh, wh = 0, os.clock();
    local bh, Jh = nil, nil;
    local Yh = RaycastParams.new();
    Yh.FilterType = Enum.RaycastFilterType.Exclude;
    local Ih = {};
    RH_P(2066, function()
        Ih = (require(c.Shared.TownPlan)).FIELDS or {};
    end);
    local xh = nil;
    RH_P(2070, function()
        xh = (require(c.Shared.TownPlan)).poachAt;
    end);
    local function eh(c, l, j)
        j = j or 25;
        if xh then
            local i, M = RH_P(2074, xh, c, l);
            if i and M then
                return true;
            end;
            if i and j > 0 then
                for i = 0, 7, 1 do
                    local M = ((i / 8) * math.pi) * 2;
                    if xh(c + math.cos(M) * j, l + math.sin(M) * j) then
                        return true;
                    end;
                end;
            end;
            if i then
                return false;
            end;
        end;
        for i, M in pairs(Ih) do
            if type(M) == "table" and (M.x0 and (c >= math.min(M.x0, M.x1) - j and (c <= math.max(M.x0, M.x1) + j and (l >= math.min(M.z0, M.z1) - j and l <= math.max(M.z0, M.z1) + j)))) then
                return true;
            end;
        end;
        return false;
    end;
    RH_P(2086, function()
        (getgenv()).RH_inField = eh;
    end);
    L.waterDepth = function(c, l)
        local j = RaycastParams.new();
        j.FilterType = Enum.RaycastFilterType.Include;
        j.FilterDescendantsInstances = {
            workspace.Terrain,
        };
        local i = workspace:Raycast(Vector3.new(c, 200, l), Vector3.new(0, -300, 0), j);
        if not ((i and i.Material == Enum.Material.Water)) then
            return 0;
        end;
        j.IgnoreWater = true;
        local M = workspace:Raycast(Vector3.new(c, i.Position.Y, l), Vector3.new(0, -80, 0), j);
        return M and (i.Position.Y - M.Position.Y) or 80;
    end;
    L.poachSafe = function(c, l)
        local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not j then
            return false;
        end;
        local i = (game:GetService("Lighting")).ClockTime;
        local M = ((((i >= 19 or i < 5.5)) and 62.99999999999999 or 90)) + 25;
        local o = workspace:FindFirstChild("PoachNpcs");
        for i, o in ipairs(o and o:GetChildren() or {}) do
            local C = (o:GetPivot()).Position;
            local u = (Vector3.new(C.X - j.Position.X, 0, C.Z - j.Position.Z)).Magnitude;
            if ((tonumber(o:GetAttribute("Notice")) or 0)) > 0 and u < 300 then
                return false;
            end;
            if u < M or (Vector3.new(C.X - c, 0, C.Z - l)).Magnitude < M then
                return false;
            end;
        end;
        return true;
    end;
    local function Wh(c, l)
        Yh.FilterDescendantsInstances = {
            u.Character,
        };
        local j = workspace:Raycast(Vector3.new(c, 200, l), Vector3.new(0, -400, 0), Yh);
        return j and j.Material == Enum.Material.Water;
    end;
    local Uh = C.OnClientEvent:Connect(RH_C(2118, function(c, l, ...)
        if c == "idle" then
            for c, l in ipairs({
                l,
                ...,
            }) do
                if l == "info.farFromWater" then
                    L._farWaterT = os.clock();
                    L._edgeGoT = 0;
                    if L.StayPut and L.tell then
                        RH_P(2120, L.tell, "stayFar", "ยืนตกตำแหน่งเดิม", "เกมบอกว่ายืนห่างน้ำเกินไป ขยับไปยืนริมน้ำเอง (บอทไม่เดินให้เพราะเปิดยืนตกที่เดิม)", true, 30);
                    end;
                end;
            end;
        end;
        if c == "rise" or c == "cue" then
            if type(l) == "table" and typeof(l.pos) == "Vector3" then
                table.insert(Y, {
                    p = l.pos,
                    t = os.clock(),
                    c = l.classId,
                });
                table.insert(x, {
                    p = l.pos,
                    t = os.clock(),
                    c = l.classId,
                });
                if #x > 300 then
                    table.remove(x, 1);
                end;
                local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                if c and ((Vector3.new(l.pos.X, c.Position.Y, l.pos.Z) - c.Position)).Magnitude < 66 then
                    wh = os.clock();
                end;
                if #Y > 200 then
                    table.remove(Y, 1);
                end;
            end;
        elseif c == "bucket" and type(l) == "table" then
            ch = l;
            L._bucketAt = os.clock();
            RH_defer(2133, oh);
        elseif c == "sellOpen" then
            Hh = os.clock();
        elseif (((c == "shop" or c == "info") or c == "msg")) and (type(l) == "table" and l.k) then
            (getgenv()).RH_lastMsg = tostring(l.k);
            if l.k == "stress.soon" then
                L._stressSoon = os.clock();
            end;
            if l.k == "poach.spotted" and (L.Poach and L.Auto) then
                L._poachRunT = os.clock();
                RH_P(2139, function()
                    z(0);
                    RH_fire(o, 2139, "cancel");
                end);
            end;
            if (l.k == "poach.warn" and (L.Poach and (L.poachSafe and (L._aimPt and L.poachSafe(L._aimPt.X, L._aimPt.Z))))) then

            elseif ((l.k == "poach.warn" or l.k == "poach.spotted")) and L.Auto then
                L._poachBan = L._poachBan or {};
                table.insert(L._poachBan, (L._aimPt or (u.Character and (u.Character:GetPivot()).Position)) or Vector3.zero);
                if u:GetAttribute("FishPhase") ~= "fight" then
                    z(0);
                    RH_fire(o, 2144, "cancel");
                end;
            end;
        elseif c == "tank" and type(l) == "table" then
            lh = l;
        elseif c == "alarm" then
            if Mh then
                Mh();
            end;
        elseif c == "profile" and (type(l) == "table" and type(l.tally) == "table") then
            ph = l.tally;
        elseif c == "daily" and (type(l) == "table" and type(l.list) == "table") then
            Oh = l.list;
        elseif c == "loadout" and type(l) == "table" then
            e = l;
        elseif c == "snag" then
            F = tonumber((...)) or (l == "fight.snagLeft" and -1 or 1);
        elseif c == "unsnag" then
            F = nil;
        elseif c == "move" and type(l) == "table" then
            local c, j = tonumber(l.warn) or 0.5, tonumber(l.time) or 2;
            D = {
                counter = tostring(l.counter),
                side = tonumber(l.side) or 1,
                at = (os.clock() + c) - 0.05,
                till = (os.clock() + c) + j,
            };
        elseif c == "moveflip" and (D and type(l) == "table") then
            D.side = tonumber(l.side) or D.side;
        elseif c == "moveend" then
            D = nil;
        elseif c == "rodstrain" or c == "bolt" then
            G = os.clock() + 1.2;
        elseif c == "lost" or (c == "idle" and l == "lost") then
            print("[RH] LOST " .. tostring((...)));
        elseif c == "polegame" and (type(l) == "table" and L.PoleTap) then
            RH_spawn(2163, function()
                local c, j, i = tonumber(l.seed) or 0, tonumber(l.speed) or 1, tonumber(l.half) or 0.15;
                local function M(l)
                    local j = math.sin(c * 12.9898 + l) * 43758.5453;
                    return j - math.floor(j);
                end;
                local C, A, L = (2 * math.pi) * M(78.233), (2 * math.pi) * M(156.466), (2 * math.pi) * M(234.699);
                local function B(c)
                    return math.clamp((((0.62 * math.sin((c * 1.7) * j + C) + 0.3 * math.sin((c * 3.1) * j + A)) + 0.16 * math.sin((c * 5.3) * j + L))) / 1.08, -1, 1);
                end;
                Bh = true;
                local y = 0;
                local T = 0.08;
                RH_P(2171, function()
                    T = u:GetNetworkPing();
                end);
                while Bh and n do
                    local c = workspace:GetServerTimeNow() + T / 2;
                    if math.abs(B(c)) <= i * 0.6 and os.clock() - y > 0.5 then
                        RH_fire(o, 2174, "poletap");
                        y = os.clock();
                    end;
                    task.wait();
                end;
            end);
        elseif c == "poleend" then
            Bh = false;
        elseif c == "nibble" then
            jh = 0;
            nh = os.clock() + 2.5;
        elseif c == "strike" then
            nh = 0;
            jh = 0;
            yh = false;
            if L.Auto then
                local c = ((f[Th] or {})).HookWindow or {
                    0.3,
                    1.1,
                };
                local l = c[1] + (((c[2] - c[1])) * ((L.HookAt or 40))) / 100;
                RH_delay(2187, l, function()
                    if not yh then
                        yh = true;
                        RH_fire(o, 2188, "hookset");
                    end;
                end);
            end;
        elseif ((c == "info" or c == "idle")) and ((((l == "info.lureAtBank" or l == "info.lureOnBank") or (...) == "info.lureAtBank") or (...) == "info.lureOnBank")) then
            if typeof(T.lp) == "Vector3" then
                Ch[#Ch + 1] = {
                    p = T.lp,
                    t = os.clock(),
                };
            end;
        elseif c == "info" and ((l == "info.spotTired" or (...) == "info.spotTired")) then
            Rh = os.clock();
        elseif c == "info" and ((l == "info.fig8" or (...) == "info.fig8")) then
            Ah = os.clock() + 4;
        elseif c == "overkg" and type(l) == "table" then
            L._overKg = ((L._overKg or 0)) + 1;
            if l.way and L.Auto then
                L._cutN = ((L._cutN or 0)) + 1;
                z(0);
                RH_fire(o, 2196, "cut");
            end;
        elseif c == "tug" then
            E = true;
        elseif c == "tugend" then
            E = false;
        elseif c == "miss" then
            W.miss += 1;
        elseif c == "hooked" and type(l) == "table" then
            P, h = os.clock(), l;
            if l.boss then
                V.name, V.t0 = tostring(l.name or l.boss), os.clock();
                V.fights += 1;
                L._bossHookT = os.clock();
            end;
        elseif c == "caught" and (type(l) == "table" and not l.junk) then
            w = os.clock();
            if l.boss or (L._bossHookT and os.clock() - L._bossHookT < 300) then
                L._bossHookT = nil;
                L._bossStore = true;
            end;
            W.fish += 1;
            W.money += tonumber(l.price) or 0;
            do
                local c = L.spOf and L.spOf(l.classId) or (tostring(l.classId)):match("^[^_]+");
                if c then
                    L._spGot = L._spGot or {};
                    L._spGot[c] = ((L._spGot[c] or 0)) + 1;
                end;
            end;
            local c = tonumber(l.kg) or 0;
            local j = tostring(l.name or l.classId);
            local i = X[l.classId] or {
                name = j,
                n = 0,
                bestKg = 0,
                muts = {},
            };
            X[l.classId] = i;
            i.n += 1;
            i.bestKg = math.max(i.bestKg, c);
            local M = l.mutation and (l.mutation ~= "normal" and tostring(l.mutationName or l.mutation)) or nil;
            if M then
                i.muts[M] = ((i.muts[M] or 0)) + 1;
            end;
            if not W.best or c > W.best.kg then
                W.best = {
                    name = j,
                    kg = c,
                };
            end;
            local o = {};
            if M then
                table.insert(o, "สี " .. M);
            end;
            if c >= L.BigKg then
                table.insert(o, "ไซซ์ยักษ์");
            end;
            if l.record then
                table.insert(o, "สถิติใหม่");
            end;
            if l.boss then
                table.insert(o, "บอส");
            end;
            local C = string.format("%s %.1fkg %dcm", j, c, tonumber(l.lengthCm) or 0);
            if #o > 0 then
                W.rare += 1;
                table.insert(v, 1, os.date("%H:%M ") .. (C .. (" [" .. (table.concat(o, ",") .. "]"))));
                if #v > 8 then
                    table.remove(v);
                end;
                if ((M and L.AlertRare) or (c >= L.BigKg and L.AlertBig)) or l.boss then
                    q:Notify("ปลาแรร์!", C .. ("" .. table.concat(o, " · ")), 8, B.AccentHi);
                end;
            end;
            if l.boss and V.t0 then
                local c = os.clock() - V.t0;
                V.wins += 1;
                if not V.best or c < V.best then
                    V.best = c;
                end;
                q:Notify("ปราบบอสสำเร็จ", string.format("%s ใช้เวลา %.0f วิ", j, c), 8, B.Good);
                V.t0 = nil;
            end;
        elseif c == "bossJump" and (type(l) == "table" and (typeof(l.pos) == "Vector3" and ((L.AlertBoss or L.BossHunt)))) then
            L._bossJump = {
                pos = l.pos,
                t = os.clock(),
            };
        elseif (((c == "announce" or c == "bossMark") or c == "bossJump")) and L.AlertBoss then
            if c ~= "bossJump" then
                local j = L.gtext and L.gtext(l);
                if not j and type(l) == "table" then
                    local c = ((l.boss or l.id) or l.classId) or l.name;
                    if c then
                        j = L.gtext({
                            k = "fish." .. tostring(c),
                        }) or tostring(c);
                    end;
                end;
                if j and j ~= "" then
                    q:Notify(c == "bossMark" and "บอสโผล่!" or "ประกาศจากเกม", j, 8, B.AccentHi);
                end;
            end;
        elseif (((c == "tankAte" or c == "tankWater") or c == "alarm")) and L.AlertHome then
            q:Notify("บ้าน/ตู้ปลา", c == "alarm" and "สัญญาณกันขโมยดัง!" or (c == "tankWater" and "ตู้ปลาต้องเปลี่ยนน้ำ" or "ปลาในตู้กินกัน"), 6, B.Bad);
        end;
    end));
    local function Xh()
        local l = {};
        RH_P(2260, function()
            l = require(c.Shared.FishingConfig);
        end);
        local j = e and ((l.Reels or {}))[e.reel] or {};
        return tonumber(j.MinCast) or 12, tonumber(j.MaxCast) or 68;
    end;
    Xh = RH_F(2258, Xh);
    do
        local c, l = {}, -1000000000;
        L.inPlot = function(j, i)
            if os.clock() - l > 30 then
                l = os.clock();
                c = {};
                local j = workspace:FindFirstChild("Town") and workspace.Town:FindFirstChild("Plots");
                for l, j in ipairs(j and j:GetDescendants() or {}) do
                    if j:IsA("Model") and j.Name == "PondTank" then
                        local l, i, M = RH_P(2275, function()
                            return j:GetBoundingBox();
                        end);
                        if l and i then
                            table.insert(c, {
                                cf = i,
                                sz = M,
                            });
                        end;
                    end;
                end;
            end;
            for c, l in ipairs(c) do
                local M = l.cf:PointToObjectSpace(Vector3.new(j, l.cf.Position.Y, i));
                if math.abs(M.X) <= l.sz.X / 2 + 6 and math.abs(M.Z) <= l.sz.Z / 2 + 6 then
                    return true;
                end;
            end;
            return false;
        end;
    end;
    local function gh(c, l, j)
        for i, M in ipairs({
            0.92,
            1,
            1.05,
        }) do
            if not Wh(c.X + (l.X * j) * M, c.Z + (l.Z * j) * M) then
                return false;
            end;
        end;
        if not Wh(c.X + l.X * ((j * 1.05 + 6)), c.Z + l.Z * ((j * 1.05 + 6))) then
            return false;
        end;
        for i, M in ipairs(L._poachBan or {}) do
            if ((Vector3.new((c.X + l.X * j) - M.X, 0, (c.Z + l.Z * j) - M.Z))).Magnitude < 30 then
                return false;
            end;
        end;
        local i, M = c.X + l.X * j, c.Z + l.Z * j;
        if L.inPlot(i, M) then
            return false;
        end;
        if eh(i, M, 10) then
            return L.Poach == true and (L.poachSafe ~= nil and L.poachSafe(i, M));
        end;
        return true;
    end;
    local mh = {
        ["ใกล้"] = {
            0,
            0.3,
        },
        ["กลาง"] = {
            0.3,
            0.65,
        },
        ["ไกล"] = {
            0.6,
            1,
        },
        ["ทั้งหมด"] = {
            0,
            1,
        },
    };
    local function vh()
        local c = mh[L.Range] or mh["ทั้งหมด"];
        local l, j = Xh();
        local i = l + ((j - l)) * L.MaxPower;
        return (l + 2) + (((i - l) - 2)) * c[1], l + ((i - l)) * c[2];
    end;
    local function Vh(l)
        local j;
        RH_P(2314, function()
            j = (require(c.Shared.FishingConfig)).Reels[e and e.reel or ""];
        end);
        if not ((j and j.Kind == "bait")) or l <= 0.3 then
            return l, nil;
        end;
        if l < 0.35 then
            return 0.3, nil;
        end;
        return l, "perfect";
    end;
    Vh = RH_F(2312, Vh);
    L.pondLine = function(c, l, j, i)
        local M, o = nil, 0;
        for j = 2, j, 2 do
            if i(c.X + l.X * j, c.Z + l.Z * j) then
                M = M or j;
                o = 0;
            elseif M then
                o += 1;
                if o >= 2 then
                    return false;
                end;
            end;
        end;
        return M ~= nil and M <= 26;
    end;
    L.wetLow = function(c, l)
        Yh.FilterDescendantsInstances = {
            u.Character,
        };
        local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        local i = workspace:Raycast(Vector3.new(c, ((j and j.Position.Y or 8)) + 5, l), Vector3.new(0, -60, 0), Yh);
        return i ~= nil and i.Material == Enum.Material.Water;
    end;
    L.perfFrom = function()
        local l = nil;
        RH_P(2338, function()
            l = (require(c.Shared.FishingConfig)).Reels[e and e.reel or ""];
        end);
        if not ((l and l.Kind == "bait")) then
            return 0;
        end;
        local j, i = Xh();
        return j + ((i - j)) * 0.351;
    end;
    local function Ph(c)
        local l = os.clock();
        local j, i = vh();
        if L.Aim then
            local M, o = Xh();
            local C, u = math.max(j, M), math.min(i, o);
            local A = (getgenv()).RH_aimWhy or {};
            (getgenv()).RH_aimWhy = A;
            local function n(c)
                A[c] = ((A[c] or 0)) + 1;
            end;
            local B, y, T, R = nil, nil, nil, 1000000000;
            for j, i in ipairs(Y) do
                if l - i.t < 20 then
                    local j = Vector3.new(i.p.X - c.Position.X, 0, i.p.Z - c.Position.Z);
                    local M = false;
                    for c, j in ipairs(Ch) do
                        if l - j.t < 150 and ((j.p - i.p)).Magnitude < 24 then
                            M = true;
                            break;
                        end;
                    end;
                    if M then
                        n("badSpot");
                    elseif eh(i.p.X, i.p.Z, 10) and not ((L.Poach and L.poachSafe(i.p.X, i.p.Z))) then
                        n("field");
                    elseif j.Magnitude < 1 then
                        n("onTop");
                    else
                        local M = false;
                        for o, A in ipairs({
                            0,
                            4,
                            8,
                        }) do
                            local n = j.Magnitude - A;
                            if n >= C and (n <= u and (gh(c.Position, j.Unit, n) and L.pondLine(c.Position, j.Unit, n, L.wetLow))) then
                                M = true;
                                local c = ((n - ((I(i.c) and 300 or 0))) + ((l - i.t))) + ((n < L.perfFrom() and 60 or 0));
                                if c < R then
                                    B, y, T, R = i.p, n, j.Unit, c;
                                end;
                                break;
                            end;
                        end;
                        if not M then
                            n(j.Magnitude > u + 8 and "tooFar" or (j.Magnitude < C and "tooNear" or "landsDry"));
                        end;
                    end;
                else
                    n("old");
                end;
            end;
            if B then
                n("AIMED");
                L._aimPt = c.Position + T * y;
                return T, math.clamp(((y - M)) / ((o - M)), 0.02, L.MaxPower);
            end;
        end;
        local M = ((j + i)) / 2;
        local o = c.CFrame.LookVector;
        if bh then
            local l = Vector3.new(bh.X - c.Position.X, 0, bh.Z - c.Position.Z);
            if l.Magnitude > 1 then
                o = l.Unit;
            end;
        end;
        do
            local l = select(1, Xh());
            local C = c.Position;
            local u = {};
            local function A(c, l)
                local j = math.floor(c / 2) .. (":" .. math.floor(l / 2));
                local i = u[j];
                if i == nil then
                    i = L.wetLow(c, l) == true;
                    u[j] = i;
                end;
                return i;
            end;
            local n, B, y, T = nil, -1000000000, nil, 0;
            for c, j in ipairs({
                i,
                ((i + M)) / 2,
                M,
                ((M + j)) / 2,
                j,
                l + 2,
            }) do
                if j >= l then
                    for c = 0, 31, 1 do
                        local l = ((c / 32) * math.pi) * 2;
                        local i = Vector3.new(math.cos(l), 0, math.sin(l));
                        if A(C.X + i.X * j, C.Z + i.Z * j) and gh(C, i, j) then
                            local c = 0;
                            for l = j - 3, 0, -3 do
                                if A(C.X + i.X * l, C.Z + i.Z * l) then
                                    c = j - l;
                                else
                                    break;
                                end;
                            end;
                            local l = 0;
                            for c = 1, j, 1.5 do
                                if A(C.X + i.X * c, C.Z + i.Z * c) then
                                    break;
                                end;
                                l = c;
                            end;
                            local M = ((((c + j * 0.15) + i:Dot(o) * 4) - l * 3) + ((L.pondLine(C, i, j, A) and 1000 or 0))) + ((j >= L.perfFrom() and 300 or 0));
                            if M > B then
                                n, B, y, T = i, M, j, c;
                            end;
                        end;
                    end;
                end;
            end;
            if not n then
                return nil;
            end;
            o, M = n, y;
            L._aimPt = C + o * M;
            L._aimRun = T;
        end;
        return o, math.clamp(((M - select(1, Xh()))) / ((select(2, Xh()) - select(1, Xh()))), 0.02, L.MaxPower), true;
    end;
    local Sh = {};
    RH_P(2425, function()
        Sh = require(c.Shared.FishingConfig);
    end);
    local hh = {
        top = 1,
        mid = 2,
        bottom = 3,
    };
    local function fh(l)
        local j = c:FindFirstChild("WaterZones");
        if j and l then
            for c, j in ipairs(j:GetChildren()) do
                local i, M, o, C = j:GetAttribute("X0"), j:GetAttribute("X1"), j:GetAttribute("Z0"), j:GetAttribute("Z1");
                if i and (M and (o and (C and (l.X >= math.min(i, M) and (l.X <= math.max(i, M) and (l.Z >= math.min(o, C) and l.Z <= math.max(o, C))))))) then
                    return j:GetAttribute("Zone");
                end;
            end;
        end;
        return "canal";
    end;
    local function sh(c)
        local l = ((Sh.ZoneSpecies or {}))[c] or {};
        local j, i, M = Sh.BaitLikes or {}, Sh.LayerMatch or {
            1.3,
            0.6,
            0.2,
        }, Sh.FishLayer or {};
        local o = {};
        for c, C in pairs(f) do
            if type(C) == "table" and ((not C.Event or c == "krathong")) then
                local u = j[C.Bait or c] or j[c];
                local A, L, n = 0, nil, 0;
                for c, l in ipairs(l) do
                    local j = u and (((u[l] or (u.Default and u.Default[1])) or 1)) or 1;
                    local o = math.abs(((hh[C.Layer] or 2)) - ((hh[M[l]] or 2)));
                    local B = j * ((i[o + 1] or 0.2));
                    A += B;
                    if B > n then
                        L, n = l, B;
                    end;
                end;
                local B = ((#l > 0 and A / #l or 0)) * ((C.HookChance or 0.85));
                table.insert(o, {
                    name = c,
                    label = C.Name or c,
                    score = B,
                    best = L,
                });
            end;
        end;
        table.sort(o, function(c, l)
            return c.score > l.score;
        end);
        local C = o[1] and o[1].score or 1;
        if C <= 0 then
            C = 1;
        end;
        for c, l in ipairs(o) do
            l.pct = math.floor((l.score / C) * 100 + 0.5);
        end;
        return o;
    end;
    RH_P(2466, function()
        if e or not getgc then
            return;
        end;
        local c = u.PlayerScripts:FindFirstChild("FishingClient");
        for l, j in ipairs(getgc(false)) do
            if type(j) == "function" and islclosure(j) then
                local l, i = RH_P(2472, getfenv, j);
                if l and (i and rawget(i, "script") == c) then
                    for c, l in pairs(debug.getupvalues(j)) do
                        if type(l) == "table" and (type(rawget(l, "baits")) == "table" and rawget(l, "rods")) then
                            e = l;
                            break;
                        end;
                    end;
                end;
            end;
            if e then
                break;
            end;
        end;
    end);
    RH_P(2482, function()
        RH_fire(o, 2482, "bucket");
    end);
    local function Zh(c)
        local l = f[c];
        if l and (l.Live and Sh.baitCount) then
            local l, j = RH_P(2488, Sh.baitCount, ch and ch.fish or {}, c);
            return l and tonumber(j) or 0;
        end;
        return e and tonumber(((e.baits or {}))[c]) or 0;
    end;
    L.isLiveBait = function(c)
        local l, j = RH_P(2493, function()
            return Sh.classOf(tostring(c.classId));
        end);
        return l and (type(j) == "table" and j.Bait == true);
    end;
    local function Kh(c)
        for c, l in ipairs(sh(c)) do
            if Zh(l.name) > 0 then
                return l.name;
            end;
        end;
    end;
    local qh = false;
    L.jobBtn = function(c, l)
        return function(...)
            if L._job == c then
                L._cancelReq = true;
                RH_P(2506, function()
                    local c = u.Character.Humanoid;
                    c:MoveTo(c.RootPart.Position);
                end);
                q:Notify(c, "หยุดแล้ว", 4, B.AccentHi);
                RH_spawn(2508, function()
                    local l = os.clock();
                    repeat
                        task.wait(0.2);
                    until L._job ~= c or os.clock() - l > 10;
                    L._cancelReq = false;
                    qh = false;
                    if L._job == c then
                        L._job = nil;
                    end;
                    s("หยุดแล้ว", c, B.SubText);
                end);
                return;
            end;
            if L._job then
                q:Notify(c, "กำลังทำ '" .. (L._job .. "' อยู่ · กดปุ่มนั้นอีกครั้งเพื่อหยุดก่อน"), 5, B.Bad);
                return;
            end;
            L._job, L._cancelReq = c, false;
            local j = table.pack(...);
            RH_spawn(2514, function()
                RH_P(2515, l, table.unpack(j, 1, j.n));
                task.wait(0.6);
                local i = os.clock();
                while L._job == c and os.clock() - i < 3 do
                    if (qh or L._sailing) or os.clock() - ((L._walkOwnerT or 0)) < 0.6 then
                        i = os.clock();
                    end;
                    task.wait(0.2);
                end;
                if L._job == c then
                    L._job = nil;
                end;
                L._cancelReq = false;
            end);
        end;
    end;
    local dh;
    local rh = false;
    local kh = {};
    local function Qh(c, l)
        L._errN = L._errN or {};
        L._errN[c] = (os.clock() - ((kh[c] or -1000000000)) < 900) and math.min(((L._errN[c] or 0)) + 1, 4) or 1;
        kh[c] = os.clock();
        q:Notify("ออโต้", l, 6, B.Bad);
        s("ข้าม: " .. c, l .. string.format(" (พัก %d วิ)", math.floor(120 * 2 ^ ((L._errN[c] - 1))) > 900 and 900 or math.floor(120 * 2 ^ ((L._errN[c] - 1)))), B.Bad);
    end;
    local function zh(c)
        return os.clock() - ((kh[c] or -999)) < math.min(900, 120 * 2 ^ ((((((L._errN or {}))[c] or 1)) - 1)));
    end;
    L.stream = function(c, l)
        if L._streamHung and os.clock() - L._streamHung < 60 then
            return false;
        end;
        local j = false;
        RH_spawn(2539, function()
            RH_P(2539, function()
                u:RequestStreamAroundAsync(c, l or 5);
            end);
            j = true;
            if L._streamHung then
                L._streamHung = nil;
            end;
        end);
        local i = os.clock();
        repeat
            task.wait(0.1);
        until j or os.clock() - i > 3;
        if not j then
            L._streamHung = os.clock();
            L._streamHungN = ((L._streamHungN or 0)) + 1;
        end;
        return j;
    end;
    L._spawnT = os.clock();
    u.CharacterAdded:Connect(RH_C(2541, function()
        L._spawnT = os.clock();
    end));
    L.respawnAt = function(c, l, j)
        local i = c.Position;
        local function M()
            local c = u.Character;
            return c and c:FindFirstChild("HumanoidRootPart");
        end;
        if not M() then
            return nil;
        end;
        local o, C = L._inRespawn, qh;
        L._inRespawn = true;
        local A = r("Thief") ~= true and (tostring(r("Boats") or "") ~= "" and (L.warpTrip and L.warpTrip(i, j)));
        L.tripLog(string.format("boatGo %d,%d warp=%s why=%s", i.X, i.Z, tostring(A), tostring(L._warpWhy)));
        if not L._cancelReq then
            local c, j = RH_P(2553, function()
                return l and l();
            end);
            local M = ((c and typeof(j) == "CFrame")) and j.Position or i;
            if A then
                RH_P(2555, L._walkTo, M, 90);
            else
                local c = L.BoatWarp;
                L.BoatWarp = false;
                RH_P(2556, L.travel, M);
                L.BoatWarp = c;
            end;
        end;
        L._inRespawn = o;
        qh = C;
        return M();
    end;
    local function th(c)
        if rh then
            return nil;
        end;
        qh = true;
        L._busyBy = "L524";
        return c.Position;
    end;
    th = RH_F(2561, th);
    local Nh = false;
    local function Eh(c, l, j)
        if not j then
            local j = Eh(c, l, true);
            if j or ((l - c)).Magnitude < 400 then
                return j;
            end;
            local i = Vector3.new(-18, 6, 10);
            local function M(c)
                L.stream(c, 3);
                local l = RaycastParams.new();
                l.FilterType = Enum.RaycastFilterType.Exclude;
                l.FilterDescendantsInstances = {
                    u.Character,
                };
                for j = 0, 64, 16 do
                    for i = 0, (j == 0 and 0 or 11), 1 do
                        local M = ((i / 12) * math.pi) * 2;
                        local o = workspace:Raycast(Vector3.new(c.X + math.cos(M) * j, 300, c.Z + math.sin(M) * j), Vector3.new(0, -600, 0), l);
                        if o and (o.Material ~= Enum.Material.Water and o.Normal.Y > 0.7) then
                            return o.Position + Vector3.new(0, 3, 0);
                        end;
                    end;
                end;
                return c;
            end;
            if ((c - i)).Magnitude > 60 and ((i - l)).Magnitude < ((c - l)).Magnitude * 0.7 then
                j = Eh(c, i, true);
                if j then
                    return j;
                end;
            end;
            return (((Eh(c, M(c:Lerp(l, 0.5)), true) or (((c - i)).Magnitude > 60 and (((i - l)).Magnitude < ((c - l)).Magnitude and Eh(c, i, true)))) or Eh(c, M(c:Lerp(l, 0.25)), true)) or Eh(c, M(c + ((l - c)).Unit * 120), true)) or nil;
        end;
        local i = RaycastParams.new();
        i.FilterType = Enum.RaycastFilterType.Exclude;
        i.RespectCanCollide = true;
        for j, M in ipairs(Nh and {
            {
                6,
                false,
            },
            {
                4,
                false,
            },
            {
                2,
                false,
            },
            {
                4,
                true,
            },
            {
                2,
                true,
            },
        } or {
            {
                4,
                false,
            },
            {
                2,
                false,
            },
            {
                4,
                true,
            },
            {
                2,
                true,
            },
        }) do
            local o = M[1];
            local C = (game:GetService("PathfindingService")):CreatePath({
                AgentRadius = o,
                AgentHeight = 5,
                AgentCanJump = M[2],
                WaypointSpacing = 4,
                Costs = {
                    Water = 500,
                    RHBad = 40,
                },
            });
            if RH_P(2603, C.ComputeAsync, C, c, l) and C.Status == Enum.PathStatus.Success then
                local j, M = C:GetWaypoints(), false;
                i.FilterDescendantsInstances = {
                    u.Character,
                };
                local o = false;
                RH_P(2608, function()
                    local c = u.Character.Humanoid:GetState();
                    o = c == Enum.HumanoidStateType.Swimming;
                end);
                for C = 2, #j, 1 do
                    if ((j[C].Position - c)).Magnitude < ((o and 20 or 12)) then
                        continue;
                    end;
                    local u = workspace:Raycast(j[C].Position + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), i);
                    if u and u.Material == Enum.Material.Water then
                        local l = RaycastParams.new();
                        l.FilterType = Enum.RaycastFilterType.Include;
                        l.FilterDescendantsInstances = {
                            workspace.Terrain,
                        };
                        l.IgnoreWater = true;
                        local i = workspace:Raycast(u.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -12, 0), l);
                        local o = i and u.Position.Y - i.Position.Y or 99;
                        local A = o <= 2 or (o <= 3 and ((j[C].Position - c)).Magnitude < 30);
                        if not A then
                            M = true;
                            break;
                        end;
                    end;
                    if j[C].Position.Y - j[C - 1].Position.Y > 7 then
                        M = true;
                        break;
                    end;
                    if j[C].Position.Y > math.max(c.Y, l.Y) + 9 then
                        M = true;
                        break;
                    end;
                end;
                if not M then
                    return j;
                end;
            end;
        end;
    end;
    Eh = RH_F(2564, Eh);
    L.markBad = function(c)
        L._bad = L._bad or {};
        for l, j in ipairs(L._bad) do
            if ((j.Position - c)).Magnitude < 4 then
                return;
            end;
        end;
        local l, j = Instance.new("Part"), Instance.new("PathfindingModifier");
        l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.Transparency, l.Size, l.Position = true, false, false, false, 1, Vector3.new(6, 8, 6), c;
        j.Label, j.Parent = "RHBad", l;
        l.Parent = workspace;
        table.insert(L._bad, l);
        if #L._bad > 20 then
            (table.remove(L._bad, 1)):Destroy();
        end;
        RH_delay(2639, 300, function()
            local c = table.find(L._bad, l);
            if c then
                table.remove(L._bad, c);
                l:Destroy();
            end;
        end);
    end;
    L._bumpBad = L._bumpBad or {};
    L.markBadPart = function(c)
        if L._bumpBad[c] then
            return;
        end;
        local l = c.Size + Vector3.new(5, 4, 5);
        if l.X > 60 or l.Z > 60 then
            return;
        end;
        local j, i = Instance.new("Part"), Instance.new("PathfindingModifier");
        j.Anchored, j.CanCollide, j.CanQuery, j.CanTouch, j.Transparency, j.Size, j.CFrame = true, false, false, false, 1, l, c.CFrame;
        i.Label, i.Parent = "RHBad", j;
        j.Parent = workspace;
        L._bumpBad[c] = j;
        L._bumpN = ((L._bumpN or 0)) + 1;
        RH_delay(2653, 600, function()
            if L._bumpBad[c] == j then
                L._bumpBad[c] = nil;
            end;
            j:Destroy();
        end);
    end;
    RH_P(2657, function()
        local c = workspace.Town.Dressing.Market:FindFirstChild("MarketFloor");
        if not c then
            return;
        end;
        local l, j = Instance.new("Part"), Instance.new("PathfindingModifier");
        l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.Transparency, l.Size, l.CFrame = true, false, false, false, 1, c.Size + Vector3.new(0, 10, 0), c.CFrame + Vector3.new(0, 5, 0);
        j.Label, j.Parent, l.Name = "RHBad", l, "RH_MarketAvoid";
        L._mkt = l;
        l.Parent = workspace;
        S:Add(function()
            l:Destroy();
        end);
    end);
    do
        local c = {};
        local function l(l)
            for c, H in ipairs(c) do
                H:Disconnect();
            end;
            table.clear(c);
            for j, i in ipairs(l:GetChildren()) do
                if i:IsA("BasePart") then
                    table.insert(c, i.Touched:Connect(RH_C(2671, function(c)
                        if (not n or not L._walkOwner) or os.clock() - ((L._walkOwnerT or 0)) > 1 then
                            return;
                        end;
                        if (((not c:IsA("BasePart") or c == workspace.Terrain) or not c.CanCollide) or c:IsDescendantOf(l)) or c:IsDescendantOf(workspace:FindFirstChild("Boats") or l) then
                            return;
                        end;
                        local j = l:FindFirstChild("HumanoidRootPart");
                        if not j or c.Position.Y + c.Size.Y / 2 < j.Position.Y - 2.3 then
                            return;
                        end;
                        local i, M = (tostring(L._walkOwnerGoal or "")):match("([%-%d]+),([%-%d]+)");
                        if i and (Vector3.new(c.Position.X - tonumber(i), 0, c.Position.Z - tonumber(M))).Magnitude < 10 then
                            return;
                        end;
                        L.markBadPart(c);
                    end)));
                end;
            end;
        end;
        if u.Character then
            l(u.Character);
        end;
        S:Add(u.CharacterAdded:Connect(RH_C(2683, function(c)
            task.wait(1);
            l(c);
        end)));
        S:Add(function()
            for c, H in ipairs(c) do
                H:Disconnect();
            end;
            for c, H in pairs(L._bumpBad) do
                H:Destroy();
            end;
        end);
    end;
    L.center = function(c, l)
        local j = Vector3.new(c.X - l.X, 0, c.Z - l.Z);
        if j.Magnitude < 0.5 then
            return c;
        end;
        local i = Vector3.new(-j.Unit.Z, 0, j.Unit.X);
        local M = L._rpEye;
        if not M then
            M = RaycastParams.new();
            M.FilterType = Enum.RaycastFilterType.Exclude;
            M.RespectCanCollide = true;
            L._rpEye = M;
        end;
        M.FilterDescendantsInstances = {
            u.Character,
        };
        local o = c + Vector3.new(0, 2, 0);
        local C = workspace:Raycast(o, -i * 3, M);
        local A = workspace:Raycast(o, i * 3, M);
        local n, B = C and C.Distance or 3, A and A.Distance or 3;
        if (n >= 2.4 and B >= 2.4) or (n < 2.4 and (B < 2.4 and math.abs(n - B) < 0.4)) then
            return c;
        end;
        local y = c + i * math.clamp(((B - n)) / 2, -1.5, 1.5);
        if L.wetLow(y.X, y.Z) then
            return c;
        end;
        L._centerN = ((L._centerN or 0)) + 1;
        return y;
    end;
    L.seeAhead = function(c, l, j)
        local i = L._rpEye;
        if not i then
            i = RaycastParams.new();
            i.FilterType = Enum.RaycastFilterType.Exclude;
            i.RespectCanCollide = true;
            L._rpEye = i;
        end;
        i.FilterDescendantsInstances = {
            u.Character,
        };
        local M = c.Position + Vector3.new(0, 0.6, 0);
        local o = workspace:Blockcast(CFrame.lookAt(M, M + l), Vector3.new(2, 3, 0.6), l * j, i);
        if o and (o.Normal.Y < 0.6 and o.Material ~= Enum.Material.Water) then
            return o;
        end;
    end;
    L.wetAhead = function(c, l, j)
        local i = L._rpWet;
        if not i then
            i = RaycastParams.new();
            i.FilterType = Enum.RaycastFilterType.Exclude;
            i.RespectCanCollide = true;
            L._rpWet = i;
            local c = RaycastParams.new();
            c.FilterType = Enum.RaycastFilterType.Include;
            c.FilterDescendantsInstances = {
                workspace.Terrain,
            };
            c.IgnoreWater = true;
            L._rpBed = c;
        end;
        i.FilterDescendantsInstances = {
            u.Character,
        };
        local M = workspace:Raycast((c.Position + l * j) + Vector3.new(0, 1, 0), Vector3.new(0, -14, 0), i);
        if not ((M and M.Material == Enum.Material.Water)) then
            return;
        end;
        local o = workspace:Raycast(M.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -12, 0), L._rpBed);
        if not o or M.Position.Y - o.Position.Y > 2 then
            return M;
        end;
    end;
    L.clearDir = function(c, l, j, i)
        local M = OverlapParams.new();
        M.FilterDescendantsInstances = {
            u.Character,
        };
        M.RespectCanCollide = true;
        local o = RaycastParams.new();
        o.FilterType = Enum.RaycastFilterType.Exclude;
        o.FilterDescendantsInstances = {
            u.Character,
        };
        for i, C in ipairs(i) do
            local u = (CFrame.Angles(0, math.rad(C), 0)):VectorToWorldSpace(l);
            if not L.seeAhead(c, u, j) then
                local l = c.Position + u * j;
                local i = workspace:Raycast(l + Vector3.new(0, 1, 0), Vector3.new(0, -7.5, 0), o);
                if i and i.Material ~= Enum.Material.Water then
                    local c = false;
                    for l, j in ipairs(workspace:GetPartBoundsInBox(CFrame.new(l + Vector3.new(0, 0.6, 0)), Vector3.new(2, 3, 2), M)) do
                        if not j:IsA("Terrain") then
                            c = true;
                            break;
                        end;
                    end;
                    if not c then
                        return u, C;
                    end;
                end;
            end;
        end;
    end;
    local function ah(c)
        RH_P(2745, function()
            c.Jump = true;
            c:ChangeState(Enum.HumanoidStateType.Jumping);
        end);
        (getgenv()).RH_jumps = (((getgenv()).RH_jumps or 0)) + 1;
    end;
    local Fh = RaycastParams.new();
    Fh.FilterType = Enum.RaycastFilterType.Exclude;
    local function Dh(c)
        RH_P(2752, function()
            local l = (getgenv()).RH_walkLog or {};
            (getgenv()).RH_walkLog = l;
            l[#l + 1] = string.format("%.0f %s", os.clock(), c);
            if #l > 80 then
                table.remove(l, 1);
            end;
            writefile("rh_walklog.txt", table.concat(l, ""));
        end);
    end;
    L.tpTo = function(c, l, j)
        local i = RaycastParams.new();
        i.FilterType = Enum.RaycastFilterType.Exclude;
        i.FilterDescendantsInstances = {
            u.Character,
        };
        local M = math.clamp(j or 50, 10, 60) * 0.1;
        local o = c.Position;
        local C, A = os.clock(), (((Vector3.new(l.X - c.Position.X, 0, l.Z - c.Position.Z))).Magnitude / ((M * 10))) * 2 + 2;
        while n do
            if L._cancelReq then
                return "cancel";
            end;
            local j = Vector3.new(l.X - c.Position.X, 0, l.Z - c.Position.Z);
            if j.Magnitude < 1 then
                break;
            end;
            local u = c.Position + j.Unit * math.min(M, j.Magnitude);
            for l, M in ipairs({
                -1.5,
                0,
                1.5,
            }) do
                local o = c.Position + Vector3.new(0, M, 0);
                local C = workspace:Raycast(o, ((u - c.Position)) + j.Unit * 1.5, i);
                if C and C.Instance.CanCollide then
                    return "blocked";
                end;
            end;
            local n = workspace:Raycast(u + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), i);
            if not n or n.Material == Enum.Material.Water then
                return "blocked";
            end;
            local y = n.Position.Y + 3;
            if ((c.Position - o)).Magnitude > 3 or os.clock() - C > A then
                L.MoveMode = "walk";
                RH_P(2788, function()
                    q:Notify("เทเลพอต", "เซิร์ฟดึงกลับ สลับเป็นเดินปกติแล้ว", 6, B.Bad);
                end);
                return false;
            end;
            c.CFrame = CFrame.new(u.X, y, u.Z) * ((c.CFrame - c.CFrame.Position));
            c.AssemblyLinearVelocity = Vector3.zero;
            o = c.Position;
            task.wait(0.1);
        end;
        return true;
    end;
    L.roadPath = function(l, j)
        local i = require(c.Shared.TownPlan);
        local M, o = {}, {};
        for c, l in ipairs(i.ROADS or {}) do
            local j;
            for c, l in ipairs(l.pts or {}) do
                local i, C = tonumber(l.x or l[1]), tonumber(l.z or l[2]);
                if i and C then
                    M[#M + 1] = Vector3.new(i, 0, C);
                    o[#M] = {};
                    if j then
                        table.insert(o[#M], j);
                        table.insert(o[j], #M);
                    end;
                    j = #M;
                end;
            end;
        end;
        for c = 1, #M, 1 do
            for l = c + 1, #M, 1 do
                if ((M[c] - M[l])).Magnitude < 90 then
                    table.insert(o[c], l);
                    table.insert(o[l], c);
                end;
            end;
        end;
        local function C(c)
            local l, j;
            for i, M in ipairs(M) do
                local o = ((M - Vector3.new(c.X, 0, c.Z))).Magnitude;
                if not j or o < j then
                    l, j = i, o;
                end;
            end;
            return l;
        end;
        local u, A = C(l), C(j);
        if not ((u and A)) then
            return nil;
        end;
        local L, n, B = {
            [u] = 0,
        }, {}, {};
        while true do
            local c, l;
            for H, p in pairs(L) do
                if not B[H] and ((not l or p < l)) then
                    c, l = H, p;
                end;
            end;
            if not c or c == A then
                break;
            end;
            B[c] = true;
            for j, i in ipairs(o[c]) do
                local o = l + ((M[c] - M[i])).Magnitude;
                if not L[i] or o < L[i] then
                    L[i], n[i] = o, c;
                end;
            end;
        end;
        if not L[A] then
            return nil;
        end;
        local y, T = {}, A;
        while T do
            table.insert(y, 1, M[T]);
            T = n[T];
        end;
        return y;
    end;
    local function Gh(c, l)
        local j = ((L._walkSeq or 0)) + 1;
        L._walkSeq = j;
        if not (((L._roadWalk or L._hullRe) or L._swimRe)) then
            local l = os.clock();
            while L._walkOwner and (L._walkOwner ~= j and (os.clock() - ((L._walkOwnerT or 0)) < 0.5 and (os.clock() - l < 90 and (n and not L._cancelReq)))) do
                task.wait(0.2);
            end;
            if os.clock() - l > 0.3 then
                RH_P(2838, function()
                    local j = string.format("%s waited %.1fs for walk %s before %d,%d", os.date("%H:%M:%S"), os.clock() - l, tostring(L._walkOwnerGoal), c.X, c.Z) .. string.char(10);
                    if isfile("rh_concurrent.txt") then
                        appendfile("rh_concurrent.txt", j);
                    else
                        writefile("rh_concurrent.txt", j);
                    end;
                end);
            end;
        end;
        if L._walkOwner and (L._walkOwner ~= j and (os.clock() - ((L._walkOwnerT or 0)) < 0.5 and (not L._roadWalk and (not L._hullRe and not L._swimRe)))) then
            RH_P(2841, function()
                local l = ((debug.traceback("", 2)):gsub("%s+", " ")):sub(1, 300);
                local j = string.format("%s CONCURRENT walk to %d,%d while %s active | %s", os.date("%H:%M:%S"), c.X, c.Z, tostring(L._walkOwnerGoal), l) .. string.char(10);
                if isfile("rh_concurrent.txt") then
                    appendfile("rh_concurrent.txt", j);
                else
                    writefile("rh_concurrent.txt", j);
                end;
                (getgenv()).RH_concurrent = (((getgenv()).RH_concurrent or 0)) + 1;
            end);
        end;
        local i = u.Character;
        local o, C = i and i:FindFirstChildOfClass("Humanoid"), i and i:FindFirstChild("HumanoidRootPart");
        if not ((o and C)) then
            return false;
        end;
        L._wf = L._wf or {};
        local A = string.format("%d,%d", math.floor(c.X / 8 + 0.5), math.floor(c.Z / 8 + 0.5));
        local y = L._wf[A];
        if y and (not L._job and (not L._roadWalk and (os.clock() - y.t < math.min(240, 30 * y.n) and ((y.from - C.Position)).Magnitude < 40))) then
            task.wait(0.5);
            return false, string.format("walk rest %ds (failed %dx) goal %d,%d", math.min(240, 30 * y.n) - ((os.clock() - y.t)), y.n, c.X, c.Z);
        end;
        local T = (Vector3.new(c.X - C.Position.X, 0, c.Z - C.Position.Z)).Magnitude;
        if L.ResetWarp and (L.respawnAt and (not L._inRespawn and (r("Thief") ~= true and (d() == "idle" and (r("OnMoto") ~= true and (r("OnElephant") ~= true and (T > math.max(tonumber(L.ResetWarpMin) or 150, 350) and ((60 - ((os.clock() - ((L._warpT or -1000000000)))))) * 24 < T))))))) then
            local l = L.respawnAt(CFrame.new(c + Vector3.new(0, 3, 0)));
            if l then
                i = u.Character;
                C = l;
                o = i:FindFirstChildOfClass("Humanoid");
                if ((C.Position - c)).Magnitude < 6 then
                    return true;
                end;
            end;
        end;
        if L.UseMoto and (L.motoTo and (not L._moto and (not o.SeatPart and (r("Thief") ~= true and (tostring(r("Motos") or "") ~= "" and ((c - C.Position)).Magnitude > ((tonumber(L.MotoMin) or 150))))))) then
            L._moto = true;
            RH_P(2863, L.motoTo, c);
            L._moto = false;
        end;
        do
            local l = workspace:Raycast(C.Position, Vector3.new(0, -6, 0), ((function()
                local c = RaycastParams.new();
                c.FilterType = Enum.RaycastFilterType.Exclude;
                c.FilterDescendantsInstances = {
                    i,
                };
                return c;
            end))());
            local j = ((L._forceOff or o.SeatPart ~= nil) or (l and l.Instance:IsDescendantOf(workspace:FindFirstChild("Boats") or i))) or o:GetState() == Enum.HumanoidStateType.Swimming;
            L._forceOff = nil;
            if not j and (l and (l.Instance.Parent and l.Instance:FindFirstAncestor("BoatDock"))) then
                o:MoveTo(Vector3.new(-40, C.Position.Y, 196));
                local c = os.clock();
                repeat
                    task.wait(0.1);
                until C.Position.X < -37 or os.clock() - c > 4;
            end;
            if j then
                if L.BoatFish and (not L._mustLand and (o.SeatPart and (Vector3.new(c.X - C.Position.X, 0, c.Z - C.Position.Z)).Magnitude < 40)) then
                    return true;
                end;
                if o.SeatPart and (L._sailNear and (not L._sailing and (Vector3.new(c.X - C.Position.X, 0, c.Z - C.Position.Z)).Magnitude > 150)) then
                    RH_P(2881, L._sailNear, c);
                end;
                local l = {
                    os.date("%H:%M:%S"),
                    string.format("from %d,%d,%d seat=%s", C.Position.X, C.Position.Y, C.Position.Z, tostring(o.SeatPart ~= nil)),
                };
                local function j()
                    RH_P(2886, function()
                        local c = table.concat(l, " | ") .. string.char(10);
                        if isfile("rh_exit.txt") then
                            appendfile("rh_exit.txt", c);
                        else
                            writefile("rh_exit.txt", c);
                        end;
                    end);
                end;
                if o.SeatPart then
                    local c = o.SeatPart;
                    local j = os.clock();
                    repeat
                        task.wait(0.1);
                    until c.AssemblyLinearVelocity.Magnitude < 1.5 or os.clock() - j > 4;
                    o.Sit = false;
                    o.Jump = true;
                    task.wait(0.6);
                    l[#l + 1] = string.format("stop %.1fs jump seat=%s", os.clock() - j, tostring(o.SeatPart ~= nil));
                end;
                local M = RaycastParams.new();
                M.FilterType = Enum.RaycastFilterType.Exclude;
                M.FilterDescendantsInstances = {
                    i,
                    workspace:FindFirstChild("Boats"),
                };
                local function u(c, l)
                    local j = C.Position.Y + 14;
                    for i = 1, 3, 1 do
                        local o = workspace:Raycast(Vector3.new(c, j, l), Vector3.new(0, -(((j - C.Position.Y) + 12)), 0), M);
                        if not o then
                            return;
                        end;
                        local u = (o.Position.Y + 3) - C.Position.Y;
                        if u > 11 then
                            j = o.Position.Y - 0.5;
                        elseif o.Normal.Y > 0.7 and u > -7 then
                            if u > 2 and workspace:Raycast(Vector3.new(c, C.Position.Y, l), Vector3.new(0, (o.Position.Y - C.Position.Y) - 0.3, 0), M) then
                                return;
                            end;
                            return o;
                        else
                            return;
                        end;
                    end;
                end;
                local A, n;
                for l = 4, 60, 4 do
                    for j = 0, 15, 1 do
                        local M = ((j / 16) * math.pi) * 2;
                        local o, L = C.Position.X + math.cos(M) * l, C.Position.Z + math.sin(M) * l;
                        local B = u(o, L);
                        if B and (B.Material ~= Enum.Material.Water and (B.Instance.CanCollide and not B.Instance:IsDescendantOf(workspace:FindFirstChild("Boats") or i))) then
                            local j = l + ((Vector3.new(o - c.X, 0, L - c.Z))).Magnitude * 0.3;
                            local i = Vector3.new(c.X - o, 0, c.Z - L);
                            if i.Magnitude > 5 then
                                local c = Vector3.new(o, 0, L) + i.Unit * 5;
                                local l = u(c.X, c.Z);
                                if not l or l.Material == Enum.Material.Water then
                                    j += 40;
                                end;
                            end;
                            if not n or j < n then
                                A, n = B.Position + Vector3.new(0, 3, 0), j;
                            end;
                        end;
                    end;
                end;
                if A then
                    for c = 1, 3, 1 do
                        for c = 1, 8, 1 do
                            local l = Vector3.new(A.X - C.Position.X, 0, A.Z - C.Position.Z);
                            local j = A.Y - C.Position.Y;
                            if l.Magnitude < 2 and j < 1.5 then
                                break;
                            end;
                            local i = math.clamp(j + 1, 1.5, 3);
                            C.CFrame = CFrame.new((C.Position + ((l.Magnitude > 0.1 and l.Unit * math.min(3, l.Magnitude) or Vector3.zero))) + Vector3.new(0, i, 0)) * ((C.CFrame - C.Position));
                            task.wait(0.1);
                        end;
                        o:MoveTo(A);
                        local j = os.clock();
                        repeat
                            task.wait(0.1);
                        until (Vector3.new(C.Position.X - A.X, 0, C.Position.Z - A.Z)).Magnitude < 3 or os.clock() - j > 2;
                        l[#l + 1] = string.format("hop-> %d,%d,%d best %d,%d,%d seat=%s", C.Position.X, C.Position.Y, C.Position.Z, A.X, A.Y, A.Z, tostring(o.SeatPart ~= nil));
                        local u = workspace:Raycast(C.Position, Vector3.new(0, -6, 0), M);
                        local L = o.SeatPart ~= nil or ((function()
                            local c = workspace:Raycast(C.Position, Vector3.new(0, -6, 0), ((function()
                                local c = RaycastParams.new();
                                c.FilterType = Enum.RaycastFilterType.Exclude;
                                c.FilterDescendantsInstances = {
                                    i,
                                };
                                return c;
                            end))());
                            return c and c.Instance:IsDescendantOf(workspace:FindFirstChild("Boats") or i);
                        end))();
                        if u and not L then
                            break;
                        end;
                        if o.SeatPart then
                            o.Sit = false;
                            o.Jump = true;
                            task.wait(0.5);
                        end;
                    end;
                    RH_P(2951, function()
                        (getgenv()).RH_offBoat = string.format("%.1f,%.1f -> %.1f,%.1f", C.Position.X, C.Position.Z, A.X, A.Z);
                    end);
                else
                    l[#l + 1] = "no ground found";
                end;
                l[#l + 1] = string.format("end %d,%d seat=%s", C.Position.X, C.Position.Z, tostring(o.SeatPart ~= nil));
                j();
            end;
        end;
        local R = os.clock();
        local w = o.WalkSpeed;
        local b = M.Heartbeat:Connect(RH_C(2959, function()
            o.WalkSpeed = math.max(w, L.WalkSpeed);
        end));
        local function J(c)
            return (Vector3.new(C.Position.X - c.X, 0, C.Position.Z - c.Z)).Magnitude;
        end;
        l = l or (J(c) / math.max(12, L.WalkSpeed * 0.6) + 20);
        Nh = false;
        if (not q.Status or q.Status.title == "พร้อมใช้งาน") or q.Status.title == "กำลังเดิน" then
            s("กำลังเดิน", string.format("ไปจุด %d, %d (%d studs)", math.floor(c.X), math.floor(c.Z), math.floor(J(c))));
        end;
        local Y, I = J(c), os.clock();
        local x = 0;
        local e = false;
        local W, U = 0, nil;
        local X = 1;
        local g, m = nil, 0;
        L._wpExt, L._wpExtP = 0, nil;
        local v = C.Position;
        while n and (J(c) > 3.5 and os.clock() - R < l) do
            if L._cancelReq then
                U = "cancel";
                Dh("CANCEL by user");
                o:MoveTo(C.Position);
                break;
            end;
            L._walkOwner, L._walkOwnerT, L._walkOwnerGoal = j, os.clock(), string.format("%d,%d", c.X, c.Z);
            if J(c) < Y - 2 then
                Y, I = J(c), os.clock();
            end;
            if J(c) <= 6 and os.clock() - I > 1.5 then
                break;
            end;
            if os.clock() - I > 8 and (((L._wpExt or 0)) < 2 and (C and ((C.Position - ((L._wpExtP or v)))).Magnitude > 20)) then
                L._wpExt = ((L._wpExt or 0)) + 1;
                L._wpExtP = C.Position;
                I = os.clock();
                Dh("detour still moving -> keep going");
            end;
            if os.clock() - I > 8 then
                U = "noProgress8s";
                Dh(string.format("GIVEUP noProgress8s at %d,%d goal %d,%d d=%.0f", C.Position.X, C.Position.Z, c.X, c.Z, J(c)));
                break;
            end;
            L._walkOwnerT = os.clock() + 15;
            local M = Eh(C.Position, c);
            L._walkOwnerT = os.clock();
            if not M and (not L._roadWalk and (not e and J(c) > 200)) then
                e = true;
                local l, i = RH_P(2987, L.roadPath, C.Position, c);
                local o = 0;
                if l and (i and #i > 0) then
                    o = (Vector3.new(i[1].X - C.Position.X, 0, i[1].Z - C.Position.Z)).Magnitude + (Vector3.new(c.X - i[#i].X, 0, c.Z - i[#i].Z)).Magnitude;
                    for c = 2, #i, 1 do
                        o += ((i[c] - i[c - 1])).Magnitude;
                    end;
                    if o > J(c) * 2.2 then
                        Dh(string.format("ROAD skipped: %.0f studs vs straight %.0f", o, J(c)));
                        i = nil;
                    end;
                end;
                if l and (i and #i > 0) then
                    Dh(string.format("ROAD %d nodes from %d,%d to %d,%d", #i, C.Position.X, C.Position.Z, c.X, c.Z));
                    local l = os.clock();
                    L._roadWalk = true;
                    for c, l in ipairs(i) do
                        if not n then
                            break;
                        end;
                        L.stream(l, 3);
                        local M = workspace:Raycast(Vector3.new(l.X, 300, l.Z), Vector3.new(0, -600, 0), Fh);
                        if M then
                            l = M.Position + Vector3.new(0, 3, 0);
                        end;
                        local o, u = RH_P(3003, Gh, l, J(l) / 10 + 25);
                        u = o and u;
                        L._walkOwner = j;
                        if not u and J(l) > 30 then
                            Dh(string.format("ROAD node %d/%d fail at %d,%d d=%.0f", c, #i, C.Position.X, C.Position.Z, J(l)));
                            break;
                        end;
                    end;
                    L._roadWalk = false;
                    R, I, Y = R + ((os.clock() - l)), os.clock(), J(c);
                    M = Eh(C.Position, c);
                end;
            end;
            if not M and (W < 2 and not L._cancelReq) then
                W += 1;
                L._walkOwnerT = os.clock() + 15;
                for l = 0, 5, 1 do
                    local j = ((l / 6) * math.pi) * 2;
                    M = Eh(C.Position, c + Vector3.new(math.cos(j) * 4.5, 0, math.sin(j) * 4.5), true);
                    if M then
                        break;
                    end;
                end;
                L._walkOwnerT = os.clock();
                if not M then
                    Fh.FilterDescendantsInstances = {
                        i,
                    };
                    local l, j;
                    for i = 0, 11, 1 do
                        local M = ((i / 12) * math.pi) * 2;
                        local o = Vector3.new(math.cos(M), 0, math.sin(M)) * ((6 + W * 3));
                        local u = workspace:Raycast((C.Position + o) + Vector3.new(0, 3, 0), Vector3.new(0, -9, 0), Fh);
                        if u and (u.Material ~= Enum.Material.Water and (not workspace:Raycast(C.Position - Vector3.new(0, 1, 0), o, Fh) and ((not j or ((u.Position - c)).Magnitude < j)))) then
                            l, j = u.Position, ((u.Position - c)).Magnitude;
                        end;
                    end;
                    Dh(string.format("noRoute try %d at %d,%d goal %d,%d -> %s", W, C.Position.X, C.Position.Z, c.X, c.Z, l and string.format("step %d,%d", l.X, l.Z) or "no clear spot"));
                    if l then
                        o:MoveTo(l);
                        local c = os.clock();
                        repeat
                            task.wait(0.1);
                            L._walkOwnerT = os.clock();
                        until J(l) < 2 or os.clock() - c > 1.5;
                        continue;
                    end;
                end;
            end;
            if not M then
                U = "noRoute";
                Dh(string.format("GIVEUP noRoute at %d,%d goal %d,%d d=%.0f", C.Position.X, C.Position.Z, c.X, c.Z, J(c)));
                break;
            end;
            if L.MoveMode == "tp" then
                local l, j = false, false;
                for c, i in ipairs(M) do
                    if L._cancelReq then
                        break;
                    end;
                    local M = (c % 2 == 1) and L.tpTo(C, i.Position, L.TpSpeed) or "blocked";
                    if M == "cancel" then
                        break;
                    end;
                    if M == "blocked" then
                        o:MoveTo(i.Position);
                        local c = os.clock();
                        repeat
                            task.wait(0.1);
                        until J(i.Position) < 3 or os.clock() - c > 4;
                        if J(i.Position) >= 3 then
                            j = true;
                            break;
                        end;
                    elseif M == false then
                        l = true;
                        break;
                    end;
                end;
                if l then
                    Dh("tp snapped -> repath");
                    task.wait(0.5);
                end;
                if j then
                    Dh("tp blocked -> walk mode for this leg");
                end;
                if not ((l or j)) or J(c) < Y - 2 then
                    I = os.clock();
                end;
                continue;
            end;
            local u = C.Position;
            for M, A in ipairs(M) do
                if A.Action == Enum.PathWaypointAction.Jump and x < 3 then
                    x += 1;
                    ah(o);
                end;
                o:MoveTo(A.Action == Enum.PathWaypointAction.Jump and A.Position or L.center(A.Position, u));
                u = A.Position;
                local B = os.clock();
                local y, T, Y = C.Position, B, nil;
                local e = false;
                local W, U, V = 0, nil, false;
                while n and (J(A.Position) > 3 and (J(c) > 6 and os.clock() - B < 4)) do
                    task.wait();
                    L._walkOwnerT = os.clock();
                    if L._cancelReq then
                        break;
                    end;
                    if L.userMove() then
                        local c = os.clock();
                        repeat
                            task.wait(0.05);
                        until not L.userMove() or not n;
                        I, R = os.clock(), R + ((os.clock() - c));
                        e = true;
                        break;
                    end;
                    if o:GetState() == Enum.HumanoidStateType.Swimming and not L._swimRe then
                        Dh(string.format("SWIM at %d,%d,%d goal %d,%d -> climb out + replan", C.Position.X, C.Position.Y, C.Position.Z, c.X, c.Z));
                        (getgenv()).RH_swims = (((getgenv()).RH_swims or 0)) + 1;
                        RH_P(3082, function()
                            local c, l = Instance.new("Part"), Instance.new("PathfindingModifier");
                            c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Transparency, c.Size, c.Position = true, false, false, false, 1, Vector3.new(12, 10, 12), C.Position;
                            l.Label, l.Parent = "RHBad", c;
                            c.Parent = workspace;
                            RH_delay(3086, 1800, function()
                                c:Destroy();
                            end);
                        end);
                        b:Disconnect();
                        o.WalkSpeed = w;
                        L._swimRe = true;
                        local i, M = RH_P(3090, Gh, c, math.max(10, l - ((os.clock() - R))));
                        L._swimRe = false;
                        if L._walkOwner == j then
                            L._walkOwner = nil;
                        end;
                        return i and M;
                    end;
                    if os.clock() - W > 0.1 and (A.Action ~= Enum.PathWaypointAction.Jump and (A.Position.Y - ((C.Position.Y - 3)) < 2.5 and o.FloorMaterial ~= Enum.Material.Air)) then
                        W = os.clock();
                        local c = Vector3.new(A.Position.X - C.Position.X, 0, A.Position.Z - C.Position.Z);
                        local l = c.Magnitude > 1 and (not ((L._mkt and (L._mkt.Parent and ((function()
                            local c = L._mkt.CFrame:PointToObjectSpace(C.Position);
                            return math.abs(c.X) < L._mkt.Size.X / 2 and math.abs(c.Z) < L._mkt.Size.Z / 2;
                        end))()))) and L.seeAhead(C, c.Unit, math.min(6, c.Magnitude)));
                        local j = not l and (c.Magnitude > 1 and (((C.Position - v)).Magnitude > 12 and L.wetAhead(C, c.Unit, math.min(3.5, c.Magnitude + 1))));
                        if j then
                            l = j;
                            (getgenv()).RH_edges = (((getgenv()).RH_edges or 0)) + 1;
                        end;
                        if l then
                            U = U or os.clock();
                            local i = X;
                            local M, u = L.clearDir(C, c.Unit, 4, {
                                30 * i,
                                -30 * i,
                                55 * i,
                                -55 * i,
                                80 * i,
                                -80 * i,
                                110 * i,
                                -110 * i,
                            });
                            if M then
                                if u * i < 0 then
                                    X = -i;
                                end;
                                o:MoveTo(C.Position + M * 5);
                                V = true;
                                (getgenv()).RH_steers = (((getgenv()).RH_steers or 0)) + 1;
                            end;
                            if j and not M then
                                o:MoveTo(C.Position);
                            end;
                            if os.clock() - U > 2 or (j and not M) then
                                Dh(string.format("STEER blocked by %s at %d,%d -> avoid + repath", l.Instance:GetFullName(), l.Position.X, l.Position.Z));
                                L.markBad(l.Position);
                                if l.Instance:IsA("BasePart") and l.Instance ~= workspace.Terrain then
                                    L.markBadPart(l.Instance);
                                end;
                                Nh = true;
                                break;
                            end;
                        elseif V then
                            V, U = false, nil;
                            o:MoveTo(A.Position);
                        end;
                    end;
                    if os.clock() - T > 0.4 then
                        if J(y) < 1.2 then
                            Y = Y or os.clock();
                            local M = Vector3.new(A.Position.X - C.Position.X, 0, A.Position.Z - C.Position.Z);
                            M = M.Magnitude > 0.1 and M.Unit or C.CFrame.LookVector;
                            Fh.FilterDescendantsInstances = {
                                i,
                            };
                            local u = workspace:Raycast(C.Position - Vector3.new(0, 1.8, 0), M * 3, Fh);
                            local n = workspace:Raycast(C.Position + Vector3.new(0, 1.5, 0), M * 3, Fh);
                            local B = u and (u.Instance and (u.Instance.Position.Y + u.Instance.Size.Y / 2)) or nil;
                            local y = u and (not n and (B and B - ((C.Position.Y - 3)) < 5));
                            local T;
                            local I = Vector3.new(-M.Z, 0, M.X) * 1.3;
                            local e = workspace:Raycast((C.Position - Vector3.new(0, 1, 0)) + I, M * 3, Fh);
                            local W = workspace:Raycast((C.Position - Vector3.new(0, 1, 0)) - I, M * 3, Fh);
                            local U = RaycastParams.new();
                            U.FilterType = Enum.RaycastFilterType.Include;
                            U.FilterDescendantsInstances = {
                                workspace:FindFirstChild("Boats") or i,
                            };
                            local v = workspace:Raycast(C.Position, Vector3.new(0, -((o.HipHeight + 4)), 0), U);
                            if v and (not L._hullRe and (not u and (not n and o.MoveDirection.Magnitude < 0.05))) then
                                Dh(string.format("HULL pin at %d,%d -> hop off + replan", C.Position.X, C.Position.Z));
                                (getgenv()).RH_hullPins = (((getgenv()).RH_hullPins or 0)) + 1;
                                b:Disconnect();
                                o.WalkSpeed = w;
                                L._hullRe, L._forceOff = true, true;
                                local i, M = RH_P(3142, Gh, c, math.max(10, l - ((os.clock() - R))));
                                L._hullRe = false;
                                if L._walkOwner == j then
                                    L._walkOwner = nil;
                                end;
                                return i and M;
                            end;
                            if g and ((C.Position - g)).Magnitude < 5 then
                                m += 1;
                            else
                                g, m = C.Position, 1;
                            end;
                            if o.SeatPart or o:GetState() == Enum.HumanoidStateType.Seated then
                                o.Sit = false;
                                RH_P(3151, function()
                                    o:ChangeState(Enum.HumanoidStateType.Jumping);
                                end);
                                task.wait(0.3);
                                o:MoveTo(A.Position);
                                L.markBad(C.Position);
                                T = "unseat";
                            elseif C.Anchored then
                                T = "anchored";
                            elseif m == 1 then
                                o:MoveTo(A.Position);
                                T = "reissue";
                            elseif m == 2 and not L.wetAhead(C, M, 5) then
                                ah(o);
                                o:MoveTo(A.Position);
                                T = "jump";
                            elseif m == 2 then
                                m = 3;
                                o:MoveTo(C.Position - M * 5);
                                task.wait(0.45);
                                T = "repath";
                            elseif m == 3 or m == 4 then
                                local c = L.clearDir(C, M, 5, m == 3 and {
                                    180,
                                    150,
                                    -150,
                                } or {
                                    90 * X,
                                    -90 * X,
                                    60,
                                    -60,
                                    120,
                                    -120,
                                }) or -M;
                                o:MoveTo(C.Position + c * 5);
                                task.wait(0.45);
                                T = "repath";
                            else
                                L.markBad(C.Position + M * 2);
                                Nh, X = true, -X;
                                T = "repath";
                            end;
                            Dh(string.format("  ctx state=%s floor=%s vel=%.1f moveDir=%.2f wpDist=%.1f wpDY=%.1f goalDist=%.1f ws=%.0f anch=%s seat=%s n=%d L=%s R=%s", (o:GetState()).Name, o.FloorMaterial.Name, C.AssemblyLinearVelocity.Magnitude, o.MoveDirection.Magnitude, J(A.Position), A.Position.Y - ((C.Position.Y - 3)), J(c), o.WalkSpeed, tostring(C.Anchored), tostring(o.SeatPart ~= nil), m, e and e.Instance:GetFullName() or "-", W and W.Instance:GetFullName() or "-"));
                            Dh(string.format("stuck %d,%d,%d hit=%s top=%.1f feetY=%.1f knee=%s head=%s jumps=%d -> %s", math.floor(C.Position.X), math.floor(C.Position.Y), math.floor(C.Position.Z), u and (u.Instance and u.Instance:GetFullName()) or "nil", B or -1, C.Position.Y - 3, tostring(u ~= nil), tostring(n ~= nil), x, T or "wait"));
                            if T == "repath" then
                                if m >= 5 then
                                    o:MoveTo((C.Position + (Vector3.new(-M.Z, 0, M.X) * 6) * X) - M * 2);
                                    task.wait(0.8);
                                end;
                                break;
                            end;
                        else
                            Y = nil;
                        end;
                        y, T = C.Position, os.clock();
                    end;
                end;
                if (e or J(c) <= 6) or J(A.Position) > 3 then
                    break;
                end;
            end;
            task.wait();
        end;
        b:Disconnect();
        o.WalkSpeed = w;
        if q.Status and q.Status.title == "กำลังเดิน" then
            s("พร้อมใช้งาน", "River Hunter", B.SubText);
        end;
        if J(c) > 6 then
            Dh(string.format("WALKFAIL %.1fs at %d,%d goal %d,%d d=%.0f timeout=%.0f", os.clock() - R, C.Position.X, C.Position.Z, c.X, c.Z, J(c), l));
        end;
        if L._walkOwner == j then
            L._walkOwner = nil;
        end;
        if J(c) <= 6 then
            L._wf[A] = nil;
            return true;
        end;
        if U ~= "cancel" and n then
            L._wf[A] = {
                t = os.clock(),
                n = math.min(8, ((y and y.n or 0)) + 1),
                from = C.Position,
            };
        end;
        return false, string.format("walk %s at %d,%d goal %d,%d left %d", U or (n and "timeout" or "unloaded"), C.Position.X, C.Position.Z, c.X, c.Z, J(c));
    end;
    Gh = RH_F(2830, Gh);
    RH_P(3186, function()
        (getgenv()).RH_walk = Gh;
    end);
    local function cg(c)
        local l = c.Parent;
        if not l then
            return nil;
        end;
        if l:IsA("Attachment") then
            return l.WorldPosition;
        end;
        if l:IsA("BasePart") then
            return l.Position;
        end;
        if l:IsA("Model") then
            return (l:GetPivot()).Position;
        end;
    end;
    local function Hg(c)
        RH_P(3195, function()
            c:InputHoldBegin();
        end);
        task.wait(((c.HoldDuration or 0)) + 0.2);
        RH_P(3197, function()
            c:InputHoldEnd();
        end);
    end;
    Hg = RH_F(3194, Hg);
    local pg = -999;
    local function Og()
        if qh and not rh then
            return;
        end;
        local c = workspace:FindFirstChild("Town");
        local l = c and c:FindFirstChild("WormHeap", true);
        local j = l and l:FindFirstChildWhichIsA("ProximityPrompt", true);
        local i = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not ((j and i)) then
            return;
        end;
        local M = cg(j);
        pg = os.clock();
        if not M then
            return;
        end;
        local o = th(i);
        RH_P(3211, function()
            u.Character.Humanoid:UnequipTools();
        end);
        if Gh(M) then
            Hg(j);
            task.wait(1);
        else
            Qh("dig", "เดินไปกองไส้เดือนไม่ถึง");
        end;
        if o then
            Gh(o);
            qh = false;
        end;
    end;
    Og = RH_F(3200, Og);
    local function lg(c, l)
        if qh and not rh then
            return;
        end;
        local j = "tackle";
        local i = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not i then
            return;
        end;
        if L.spendable() <= 0 then
            Qh("buy", "เงินต่ำกว่าเกณฑ์ (ต้องเหลือ >= 5,000) ไม่ซื้อเหยื่อ");
            return;
        end;
        local M = th(i);
        local C = L.shopPrompt("menu:" .. j);
        local A = C and cg(C);
        if not A then
            Qh("buy", "ไปถึงร้านเบ็ดไม่ได้");
            if M then
                L.travel(M);
                qh = false;
            end;
            return;
        end;
        if L.stallGo(j) then
            for l = 1, l or 1, 1 do
                local i, M = L.shopAsk(j, c);
                if M <= 0 then
                    Qh("buy", "ร้านไม่ขาย " .. (L.th("item." .. (tostring(c)):gsub(":", "."), c) .. (" (" .. (L.msgTh((getgenv()).RH_lastMsg) .. ")"))));
                    break;
                end;
            end;
            local i = c:match(":(.+)$");
            if i and (Zh(i) > 0 and (f[i] and not f[i].Natural)) then
                RH_fire(o, 3228, "lure", i);
            end;
        else
            Qh("buy", "เดินไปร้านเบ็ดไม่ถึง");
        end;
        if M then
            Gh(M);
            qh = false;
        end;
    end;
    lg = RH_F(3215, lg);
    local function jg()
        local c = u:FindFirstChild("leaderstats");
        local l = c and c:FindFirstChild("เงิน");
        return l and l.Value or 0;
    end;
    local ig = {
        "อัตโนมัติ",
        "ตีเหยื่อปลอม",
        "คันไม้ไผ่ (ทุ่น)",
        "ตกหน้าดิน",
        "ตกจิ๊ก",
    };
    local Mg = {
        ["อัตโนมัติ"] = "auto",
        ["ตีเหยื่อปลอม"] = "cast",
        ["คันไม้ไผ่ (ทุ่น)"] = "pole",
        ["ตกหน้าดิน"] = "bottom",
        ["ตกจิ๊ก"] = "jig",
    };
    local og = {
        cast = "ตีเหยื่อปลอม",
        pole = "คันไม้ไผ่",
        bottom = "ตกหน้าดิน",
        jig = "ตกจิ๊ก",
    };
    local Cg = nil;
    RH_P(3246, function()
        Cg = require(c.Shared.Strings);
    end);
    L.msgTh = function(c)
        c = tostring(c or "เกมไม่ตอบ");
        return L.th and L.th(c, c) or c;
    end;
    local function ug(c, l)
        local j, i = RH_P(3249, function()
            return Cg.get("th", c);
        end);
        return (((j and (type(i) == "string" and i ~= c))) and i or l) or c;
    end;
    L.th = ug;
    L._lang = g;
    L.L = function(c, l)
        return g.Current == "EN" and l or c;
    end;
    L.word = function(c, l)
        local j, i = RH_P(3257, function()
            return Cg.get(g.Current == "EN" and "en" or "th", c);
        end);
        return j and (type(i) == "string" and (i ~= c and i)) or l;
    end;
    local function Ag(c)
        return ug("fish." .. c, c);
    end;
    L.gtext = function(c)
        if type(c) ~= "table" or type(c.k) ~= "string" then
            return nil;
        end;
        local l = {};
        for c, j in pairs(type(c.p) == "table" and c.p or {}) do
            if c == "boss" or c == "fish" then
                l[c] = ug("fish." .. tostring(j), tostring(j));
            elseif c == "zone" then
                l[c] = ug("zone." .. tostring(j), tostring(j));
            elseif c == "mut" then
                l[c] = j == "normal" and "" or ug("mut." .. tostring(j), tostring(j));
            elseif c == "kg" then
                l[c] = string.format("%.1f", tonumber(j) or 0);
            else
                l[c] = tostring(j);
            end;
        end;
        local j, i = RH_P(3272, function()
            return Cg.get("th", c.k, l);
        end);
        return j and (type(i) == "string" and (i ~= c.k and i)) or nil;
    end;
    local function Lg(c)
        return ug("lure." .. c, c);
    end;
    local ng = {
        canal = "คลอง",
        reservoir = "อ่างเก็บน้ำ",
        upstream = "ต้นน้ำ",
        mangrove = "ป่าชายเลน",
        river = "แม่น้ำใหญ่",
        cave = "ถ้ำ",
        park = "อุทยานแก่งน้ำใส",
    };
    local function Bg()
        local c, l = tonumber(r("Rebirths")) or 0, {};
        for j, i in ipairs(Sh.Zones or {}) do
            if type(i) == "table" and (i.Id and (((tonumber(i.Rebirths) or 0)) <= c and (((not i.Gate or (L.parkLeft and L.parkLeft() > 90)) or (L.ParkTicket ~= false and jg() >= ((tonumber(((Sh.Park or {})).Price) or 3000)) + 500))))) then
                l[i.Id] = true;
            end;
        end;
        return l;
    end;
    Bg = RH_F(3277, Bg);
    local yg = {};
    local function Tg(c)
        if yg[c] then
            return yg[c];
        end;
        local l = 0;
        for j, i in pairs(Sh.Classes or {}) do
            if type(i) == "table" and i.SpeciesId == c then
                l = math.max(l, tonumber(i.MaxKg) or 0);
            end;
        end;
        yg[c] = l;
        return l;
    end;
    local function Rg(c, l)
        local j = f[c] or {};
        local i = Sh.BaitLikes or {};
        local M = i[j.Bait or c] or i[c];
        local o = M and ((M[l] or (M.Default and M.Default[1]))) or 0.4;
        local C = math.abs(((hh[j.Layer] or 2)) - ((hh[((Sh.FishLayer or {}))[l]] or 2)));
        return o * ((((Sh.LayerMatch or {
            1.3,
            0.6,
            0.2,
        }))[C + 1] or 0.2));
    end;
    local function wg(c, l)
        local j = f[l];
        if (type(j) ~= "table" or j.Event) or j.LiveFrog then
            return false;
        end;
        if c == "cast" then
            return not j.Natural;
        end;
        if c == "jig" then
            return not j.Natural and ((tonumber(j.Sink) or 0)) >= 2.5;
        end;
        return j.Natural == true;
    end;
    local function bg(c)
        local l = f[c] or {};
        if l.Live then
            local l = ((Sh.LiveBaitShop or {}))[c];
            return l and tonumber(l.Price), "livebait", "live:" .. c;
        end;
        if l.Natural then
            if c == "worm" then
                return 0, "dig";
            end;
            local j = ((Sh.BaitPacks or {}))[l.Bait or c];
            return j and tonumber(j.Price), "tackle", "bait:" .. ((l.Bait or c));
        end;
        return tonumber(((Sh.LurePrices or {}))[c]), "tackle", "lure:" .. c;
    end;
    local Jg = {
        rod = "Rods",
        reel = "Reels",
        line = "Lines",
        rig = "Rigs",
        leader = "Leaders",
        hook = "Hooks",
    };
    local Yg = {};
    local function Ig(c)
        if not e then
            return nil;
        end;
        if (c == "rig" or c == "leader") or c == "hook" then
            return e[c] or ((e.tack or {}))[c];
        end;
        return e[c];
    end;
    Ig = RH_F(3322, Ig);
    local function xg(c, l)
        if Ig(c) == l or Yg[c .. (":" .. l)] then
            return true;
        end;
        local j = e and e[c .. "s"];
        if type(j) == "table" and j[l] ~= nil then
            return true;
        end;
        local i = Jg[c] and ((Sh[Jg[c]] or {}))[l];
        return i ~= nil and ((tonumber(i.Price) or 0)) == 0;
    end;
    local function eg()
        if L._preRebirth then
            return (jg() - L._preRebirth) - 100;
        end;
        return math.min((jg() - math.max(L.Reserve, tonumber(L.SpendFloor) or 5000)) - ((L.BoatSave or 0)), jg() * ((tonumber(L.SpendPct) or 0.2)));
    end;
    L.spendable = eg;
    local function Wg(c, l, j, i)
        local M, o = nil, nil;
        for C, u in pairs(Sh[Jg[c]] or {}) do
            if type(u) == "table" and l(u, C) then
                local l = tonumber(u.Price) or 0;
                local A = xg(c, C);
                local L = j(u);
                local n = i == nil or L >= i;
                local B = (((n and 4 or 0)) + ((A and 2 or 0))) + ((((A or l <= eg())) and 1 or 0));
                if c == "rod" and (i and (i > 0 and (L > i * 4 and ((tonumber(u.Tear) or 0)) > 0))) then
                    B -= 3;
                end;
                local y = (((n and (i ~= nil and not A))) and -l or (A and 1000000 + L)) or L;
                if (not M or B > o[1]) or (B == o[1] and y > o[2]) then
                    M, o = C, {
                        B,
                        y,
                    };
                end;
            end;
        end;
        return M;
    end;
    local Ug, Xg, gg;
    do
        local l = {};
        RH_P(3359, function()
            l = (require(c.Shared.FishingConfig)).Starter or {};
        end);
        local j = {
            zres = "reservoir",
            zriv = "river",
        };
        Ug = function()
            if ph then
                for c, l in ipairs(l) do
                    local j = tonumber(ph[l.Stat]) or 0;
                    if j < ((tonumber(l.Need) or 1)) then
                        return {
                            kind = "starter",
                            id = l.Stat,
                            n = j,
                            need = l.Need,
                            text = ug(l.Key, l.Key),
                        };
                    end;
                end;
            end;
            for c, l in ipairs(Oh) do
                if not l.done then
                    local c = (ug("daily." .. tostring(l.id), tostring(l.id))):gsub("^[^:]*:%s*", "");
                    return {
                        kind = "daily",
                        id = tostring(l.id),
                        n = tonumber(l.n) or 0,
                        need = tonumber(l.need) or 1,
                        text = c,
                    };
                end;
            end;
        end;
        Xg = function()
            if not L.AutoQuest then
                return nil;
            end;
            local c = Ug();
            return c and (c.kind == "starter" and j[c.id]) or nil;
        end;
        gg = function(c)
            local l = L.AutoQuest and Ug();
            return l and (l.kind == "daily" and l.id:find(c, 1, true) == 1);
        end;
    end;
    RH_P(3382, function()
        (getgenv()).RH_quest = Ug;
    end);
    local mg, vg = nil, -99;
    local Vg = nil;
    local function Pg(c)
        if mg and (not c and os.clock() - vg < 2) then
            return mg;
        end;
        local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        local j = Bg();
        local i = L.Target;
        local M = i and ((Sh.SpeciesZone or {}))[i] or nil;
        local o = {};
        if M and not j[M] then
            table.insert(o, "โซน " .. (((ng[M] or M)) .. " ยังไม่ปลดล็อก (ต้องรีเบิร์ธเพิ่ม)"));
            M = nil;
        end;
        if L.ZonePick then
            if j[L.ZonePick] then
                M = L.ZonePick;
                table.insert(o, "โซนที่เลือก: " .. ((ng[M] or M)));
            else
                table.insert(o, "โซน " .. (((ng[L.ZonePick] or L.ZonePick)) .. (" ยังไม่ปลดล็อก (รีเบิร์ธ " .. (tostring(r("Rebirths") or 0) .. ") ไปโซนดีสุดแทน"))));
            end;
        end;
        local C = Xg();
        if not M and C then
            if j[C] then
                M = C;
                table.insert(o, "ภารกิจ: ไปโซน " .. ((ng[C] or C)));
            else
                table.insert(o, "ภารกิจต้องไปโซน " .. (((ng[C] or C)) .. " แต่ยังไม่ปลดล็อก"));
            end;
        end;
        if not M then
            if L.BestZone or L.ZonePick then
                local c, l = nil, -1;
                for j in pairs(j) do
                    local i = tonumber(((((Sh.Economy or {})).ZoneValue or {}))[j]) or 0;
                    if i > l and (j ~= "cave" and (((j ~= "park" or L.ZonePick == "park") or L.parkLeft() > 90))) then
                        c, l = j, i;
                    end;
                end;
                M = c;
            end;
            M = M or fh(l and l.Position);
        end;
        if Vg then
            M = Vg.zone;
        end;
        local A = i and {
            i,
        } or (((Sh.ZoneSpecies or {}))[M] or {});
        local n = 0;
        for c, l in ipairs(A) do
            n = math.max(n, Tg(l));
        end;
        if not i then
            n = n * 0.5;
        end;
        local B = Mg[L.Style] or "auto";
        if B == "auto" then
            local c = i and ((Sh.FishLayer or {}))[i];
            if c == "bottom" and n > 6 then
                B = "bottom";
            else
                B = "cast";
            end;
        end;
        local y = {
            style = B,
            zone = M,
            target = i,
            needKg = n,
            why = o,
        };
        y.rod = Wg("rod", function(c)
            return c.Type == B;
        end, function(c)
            return tonumber(c.MaxKg) or 0;
        end, n);
        if B ~= "pole" then
            y.reel = Wg("reel", function(c, l)
                return (l:match("^spin%d") ~= nil or l:match("^bait%d") ~= nil) or l == "spincast";
            end, function(c)
                return tonumber(c.MaxCast) or 0;
            end, nil);
        end;
        y.line = Wg("line", function()
            return true;
        end, function(c)
            return tonumber(c.Drag) or 0;
        end, nil);
        if B == "pole" then
            y.rig = xg("rig", "float2") and "float2" or "float1";
        elseif B == "bottom" then
            y.rig = "sinker1";
        end;
        y.hook = ((B == "cast" or B == "jig")) and "treble" or "circle";
        if Vg and Vg.kit then
            local c = Vg.kit;
            y.style, y.rod, y.reel, y.line, y.rig, y.hook = "cast", c.rod, c.reel or y.reel, c.line or y.line, nil, "treble";
        end;
        local T = false;
        for c, l in ipairs(A) do
            if ((Sh.Toothy or {}))[l] then
                T = true;
            end;
        end;
        if T and i then
            y.leader = "l20";
        end;
        local R, w = nil, -1;
        for c in pairs(f) do
            if wg(B, c) then
                local l = 0;
                for H, p in ipairs(A) do
                    l += Rg(c, p);
                end;
                local j, i = bg(c);
                local M = Zh(c) > 0;
                if M then
                    l *= 1.15;
                elseif i ~= "dig" and ((not j or j > eg())) then
                    l *= 0.3;
                end;
                if l > w then
                    R, w = c, l;
                end;
            end;
        end;
        y.bait = ((Vg and Vg.bait) or (L.ManualBait and (wg(y.style, L.ManualBait) and L.ManualBait))) or R;
        if L.ManualBait and y.bait ~= L.ManualBait then
            table.insert(o, "เหยื่อที่เลือก (" .. (Lg(L.ManualBait) .. (") " .. ((Vg and "รอล่าบอสเสร็จก่อน" or ("ใช้กับสไตล์ " .. (((og[y.style] or y.style)) .. " ไม่ได้")))))));
        end;
        y.items = {};
        local function b(c, l, j)
            if not l then
                return;
            end;
            local i, M, o, C;
            if c == "bait" then
                i = Zh(l) > 0;
                M, o, C = bg(l);
            else
                i = xg(c, l);
                local j = ((Sh[Jg[c]] or {}))[l] or {};
                M, o, C = tonumber(j.Price) or 0, "tackle", c .. (":" .. l);
            end;
            table.insert(y.items, {
                kind = c,
                id = l,
                label = j,
                own = i,
                price = M or 0,
                stall = o,
                item = C,
            });
        end;
        b("rod", y.rod, ug("item.rod." .. tostring(y.rod), y.rod));
        b("reel", y.reel, ug("item.reel." .. tostring(y.reel), y.reel));
        b("line", y.line, ug("item.line." .. tostring(y.line), y.line));
        b("rig", y.rig, ug("item.rig." .. tostring(y.rig), y.rig));
        b("hook", y.hook, ug("item.hook." .. tostring(y.hook), y.hook));
        b("leader", y.leader, ug("item.leader." .. tostring(y.leader), y.leader));
        b("bait", y.bait, Lg(tostring(y.bait)));
        local J = tonumber(((((Sh.Rods or {}))[y.rod] or {})).MaxKg) or 0;
        if J < n then
            table.insert(o, string.format("คันที่ดีที่สุดในสไตล์นี้รับ %dkg แต่ปลาหนักได้ถึง %.0fkg", J, n));
        end;
        mg, vg = y, os.clock();
        return y;
    end;
    L.baitWhy = function(c)
        local l = Pg(true);
        if Vg and Vg.bait ~= c then
            return "กำลังล่าบอส ต้องใช้ " .. (Lg(tostring(Vg.bait)) .. " ก่อน");
        end;
        if not wg(l.style, c) then
            local j = {};
            for H, p in ipairs({
                "cast",
                "jig",
                "pole",
                "bottom",
            }) do
                if wg(p, c) then
                    j[#j + 1] = og[p];
                end;
            end;
            return "ใช้กับสไตล์ " .. (((og[l.style] or l.style)) .. (" ไม่ได้" .. ((#j > 0 and (" · ต้องเปลี่ยนสไตล์เป็น " .. table.concat(j, " / ")) or ""))));
        end;
        if Zh(c) <= 0 then
            local l = bg(c);
            if c == "worm" then
                return "ไส้เดือนหมด · " .. ((L.AutoDig and "เดี๋ยวไปขุดให้ ระหว่างนี้ใช้เหยื่ออื่นแทน" or "เปิดเติมเหยื่ออัตโนมัติก่อน"));
            end;
            if not l then
                return "ไม่มีในกระเป๋า และร้านไม่ขาย";
            end;
            if not L.AutoBuy then
                return "ไม่มีในกระเป๋า · เปิดเติมเหยื่ออัตโนมัติ หรือซื้อเอง (" .. (l .. " บาท)");
            end;
            if l > eg() then
                return string.format("ไม่มีในกระเป๋า และเงินไม่พอ (ราคา %d ใช้ได้ %d บาท)", l, math.max(0, eg()));
            end;
            return "ไม่มีในกระเป๋า · จะไปซื้อให้ ระหว่างนี้ใช้เหยื่ออื่นแทน";
        end;
    end;
    L.pickBait = function(c)
        L.ManualBait = c;
        mg = nil;
        local l = L.baitWhy(c);
        if l then
            q:Notify("เหยื่อยังไม่เปลี่ยน", Lg(c) .. (": " .. l), 8, B.Bad);
        else
            q:Notify("เปลี่ยนเหยื่อแล้ว", Lg(c) .. ((d() ~= "idle" and " · มีผลตอนเหวี่ยงรอบหน้า" or "")), 4, B.Good);
        end;
    end;
    L.pickStyle = function(c)
        L.Style = c;
        mg = nil;
        if os.clock() - L._bootT < 15 then
            return;
        end;
        local l = Mg[c] or "auto";
        if l == "auto" then
            q:Notify("สไตล์การตก", "ให้ระบบเลือกเอง", 4, B.Good);
            return;
        end;
        local j, i = false, nil;
        for c, M in pairs(Sh.Rods or {}) do
            if type(M) == "table" and M.Type == l then
                if xg("rod", c) then
                    j = true;
                end;
                local l = tonumber(M.Price) or 0;
                if not i or l < i then
                    i = l;
                end;
            end;
        end;
        local M = false;
        for c in pairs(f) do
            if wg(l, c) and Zh(c) > 0 then
                M = true;
            end;
        end;
        if not j then
            q:Notify("สไตล์ยังไม่เปลี่ยน", c .. (": ไม่มีคันแบบนี้" .. (((i and string.format(" (ถูกสุด %d บาท ใช้ได้ %d)", i, math.max(0, eg())) or "")) .. ((L.AutoUp and " · เงินพอแล้วจะซื้อให้" or " · เปิดซื้ออุปกรณ์อัตโนมัติ หรือซื้อเอง")))), 8, B.Bad);
        elseif not M then
            q:Notify("สไตล์ยังไม่เปลี่ยน", c .. ": ไม่มีเหยื่อสำหรับสไตล์นี้ในกระเป๋า", 8, B.Bad);
        elseif L.ManualBait and not wg(l, L.ManualBait) then
            q:Notify("เปลี่ยนสไตล์แล้ว", c .. (" · เหยื่อ " .. (Lg(L.ManualBait) .. " ที่เลือกไว้ใช้ไม่ได้ ระบบเลือกให้แทน")), 7, B.AccentHi);
        else
            q:Notify("เปลี่ยนสไตล์แล้ว", c .. ((d() ~= "idle" and " · มีผลตอนเหวี่ยงรอบหน้า" or "")), 4, B.Good);
        end;
    end;
    RH_P(3523, function()
        (getgenv()).RH_plan = function()
            return Pg(true);
        end;
        (getgenv()).RH_lo = function()
            return e;
        end;
    end);
    local Sg = {
        rod = {
            tbl = "Rods",
            own = "rods",
            ok = function(c)
                return c.Type == "cast";
            end,
        },
        line = {
            tbl = "Lines",
            own = "lines",
            ok = function()
                return true;
            end,
        },
        reel = {
            tbl = "Reels",
            own = "reels",
            ok = function(c, l)
                return l:match("^spin%d") ~= nil or l:match("^bait%d") ~= nil;
            end,
        },
    };
    local hg = -999;
    L.carried = function(c, l)
        if not e then
            return false;
        end;
        if c ~= "rod" and (c ~= "reel" and c ~= "line") then
            return true;
        end;
        if e[c] == l then
            return true;
        end;
        local j = e.bag;
        for i = 1, (type(j) == "table" and tonumber(j.n)) or 0, 1 do
            local M = type(j.sets) == "table" and ((j.sets[i] or j.sets[tostring(i)]));
            if type(M) == "table" and M[c] == l then
                return true;
            end;
        end;
        return false;
    end;
    L.bagSlot = function(c, l)
        local j = e and e.bag;
        for i = 1, (type(j) == "table" and tonumber(j.n)) or 0, 1 do
            local M = type(j.sets) == "table" and ((j.sets[i] or j.sets[tostring(i)]));
            if type(M) == "table" and (M[c] == l and (((not M.reel or M.reel == e.reel)) and ((not M.line or M.line == e.line)))) then
                return i;
            end;
        end;
    end;
    L.rodWrong = function()
        local c = e and Pg();
        local l = Sh.Rods or {};
        return c and (c.rod and (xg("rod", c.rod) and (e.rod ~= c.rod and ((l[e.rod] or {})).Type ~= ((l[c.rod] or {})).Type))) or false;
    end;
    L.bagCall = RH_F(3559, function(l, j)
        local i = c:FindFirstChild("FishingRemotes") and c.FishingRemotes:FindFirstChild("PhoneFn");
        if not i then
            return nil;
        end;
        local M, o = RH_P(3562, function()
            return l == "save" and RH_invoke(i, 3562, "bagSave", j, nil) or RH_invoke(i, 3562, "bagUse", j);
        end);
        if M and (type(o) == "table" and (not o.err and e)) then
            e.bag = o;
        end;
        L.tripLog(string.format("bag %s %d -> %s", l, j, M and (type(o) == "table" and tostring(o.err or "ok")) or tostring(o)));
        return M and (type(o) == "table" and not o.err);
    end);
    L.bagRemember = function()
        local c = e and e.bag;
        local l = (type(c) == "table" and tonumber(c.n)) or 0;
        if (l == 0 or not e.rod) or L.bagSlot("rod", e.rod) then
            return;
        end;
        local j = l;
        for l = 1, l, 1 do
            local j = type(c.sets) == "table" and ((c.sets[l] or c.sets[tostring(l)]));
            if type(j) == "table" and j.rod == e.rod then
                L.bagCall("save", l);
                return;
            end;
        end;
        for l = l, 1, -1 do
            local i = type(c.sets) == "table" and ((c.sets[l] or c.sets[tostring(l)]));
            if type(i) ~= "table" or not i.rod then
                j = l;
            end;
        end;
        L.bagCall("save", j);
    end;
    local function fg()
        if not e then
            return nil;
        end;
        local c = eg();
        local l = Pg();
        for l, j in ipairs(l.items) do
            if j.kind ~= "bait" then
                if not j.own and j.price <= c then
                    return {
                        kind = "buy",
                        part = j.kind,
                        id = j.id,
                        cost = j.price,
                        stall = "tackle",
                    };
                end;
                if j.own and (Ig(j.kind) ~= j.id and not ((L._useFail or {}))[j.kind .. (":" .. j.id)]) then
                    if L.carried(j.kind, j.id) then
                        return {
                            kind = "equip",
                            part = j.kind,
                            id = j.id,
                        };
                    end;
                    return {
                        kind = "use",
                        part = j.kind,
                        id = j.id,
                        cost = 0,
                        stall = "tackle",
                        item = j.kind .. (":" .. j.id),
                    };
                end;
            else
                local l, i, M = bg(j.id);
                if i ~= "dig" and (l and (Zh(j.id) < 3 and l <= c)) then
                    return {
                        kind = "bait",
                        part = "bait",
                        id = j.id,
                        cost = l,
                        stall = i,
                        item = M,
                    };
                end;
            end;
        end;
        local j = ((Sh.Bucket or {})).Tiers;
        local i = ch and tonumber(ch.tier) or nil;
        if j and (i and (j[i + 1] and ((tonumber(j[i + 1].Price) or 1000000000000)) <= c)) then
            return {
                kind = "buy",
                part = "bucket",
                id = tostring(i + 1),
                cost = j[i + 1].Price,
                stall = "tackle",
            };
        end;
        if L.Guard and (not Yg["lock:1"] and ((tostring(r("LockInv") or "")):match("^1:0") and 1500 <= c)) then
            return {
                kind = "buy",
                part = "lock",
                id = "1",
                cost = 1500,
                stall = "tanks",
            };
        end;
        for l, j in ipairs({
            "rod",
            "reel",
            "line",
        }) do
            local i = e[j];
            local M = tonumber(((((e.ups or {}))[j] or {}))[i]) or 0;
            if i and (M < L.UpMax and (Sh.upCost and ((M < 5 or true)))) then
                local l, o = RH_P(3610, Sh.upCost, j, i, M + 1);
                if l and (tonumber(o) and o <= ((((M >= 5 and not L._preRebirth)) and c / 4 or c))) then
                    return {
                        kind = "up",
                        part = j,
                        id = i,
                        lvl = M + 1,
                        cost = o,
                    };
                end;
            end;
        end;
    end;
    fg = RH_F(3576, fg);
    RH_P(3615, function()
        (getgenv()).RH_up = fg;
    end);
    L.upPlan = fg;
    L.tearSwap = RH_F(3620, function()
        local c = e and ((Sh.Rods or {}))[tostring(e.rod)];
        if not ((c and ((tonumber(c.Tear) or 0)) > 0)) then
            return false;
        end;
        local l = fg();
        return l ~= nil and (((l.kind == "use" or l.kind == "equip")) and (l.part == "rod" and ((tonumber(((((Sh.Rods or {}))[l.id] or {})).Tear) or 0)) == 0));
    end);
    local function sg()
        if not e then
            return "เป้าถัดไป: รอข้อมูลอุปกรณ์";
        end;
        local c, l, j = eg(), nil, nil;
        for i, M in ipairs((Pg()).items) do
            if M.kind ~= "bait" and (not M.own and M.price > c) then
                l, j = M.label or M.id, M.price;
                break;
            end;
        end;
        if not l then
            for i, M in ipairs({
                "rod",
                "reel",
                "line",
            }) do
                local o = e[M];
                local C = tonumber(((((e.ups or {}))[M] or {}))[o]) or 0;
                if o and (C < L.UpMax and Sh.upCost) then
                    local i, u = RH_P(3637, Sh.upCost, M, o, C + 1);
                    if i and tonumber(u) then
                        u = C >= 5 and u * 4 or u;
                        if u > c and ((not j or u < j)) then
                            l, j = M .. (" +" .. (C + 1)), u;
                        end;
                    end;
                end;
            end;
        end;
        if not l then
            return "เป้าถัดไป: ครบตามแผนแล้ว";
        end;
        local i = W.money / math.max(1, ((os.clock() - W.t0)) / 60);
        return string.format("เป้าถัดไป: %s ขาดอีก %d บาท%s", tostring(l), j - c, i > 1 and string.format(" (~%d นาที)", math.ceil(((j - c)) / i)) or "");
    end;
    sg = RH_F(3626, sg);
    L.travel = RH_F(3651, function(c)
        local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        local j = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
        if not ((l and j)) then
            return false;
        end;
        local i = (Vector3.new(c.X - l.Position.X, 0, c.Z - l.Position.Z)).Magnitude;
        if i > 250 and (L.BoatWarp and (L.warpTrip and L.warpTrip(c))) then
            return Gh(c, 240);
        end;
        if i > 250 and (tostring(r("Boats") or "") ~= "" and (L.bodyOf and (L.bestCall and L.boatCall))) then
            local M = L.bodyOf(c);
            local o, C = nil, nil;
            if M and not j.SeatPart then
                o, C = L.bestCall(M, l.Position, c);
            end;
            if o and C + 15 < i / 16 then
                s("ออโต้", string.format("ไกล %d ม. เรียกเรือไปเร็วกว่า", i * 0.28));
                local l = L.boatCall({
                    id = "trip",
                    x = c.X,
                    z = c.Z,
                    r = 20,
                });
                qh = true;
                L._busyBy = "travel";
                if l then
                    RH_P(3667, L._sailNear, c);
                end;
            end;
        end;
        return Gh(c, math.max(120, (i / 16) * 2 + 30));
    end);
    local function Zg(l)
        local function j()
            local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            local j, i;
            for M, o in ipairs(workspace:GetDescendants()) do
                if o:IsA("ProximityPrompt") and o:GetAttribute("Shop") == l then
                    local l = cg(o);
                    local M = ((l and c)) and ((l - c.Position)).Magnitude or 1000000000;
                    if not j or M < i then
                        j, i = o, M;
                    end;
                end;
            end;
            return j;
        end;
        local i = j();
        if i then
            return i;
        end;
        local M = c:FindFirstChild("Landmarks") and c.Landmarks:FindFirstChild(l);
        local o = M and (M:IsA("Vector3Value") and M.Value) or Vector3.new(-18, 6, 10);
        local C = qh;
        qh = true;
        L._busyBy = "shopTrip";
        s("ออโต้", "ร้านอยู่ไกล กำลังเดินทางไป");
        L.tripLog("shop " .. (l .. " not loaded -> travel"));
        local A = L.travel(o + Vector3.new(0, 0, 8));
        if not A then
            A = L.travel(Vector3.new(-18, 6, 10));
        end;
        local n = os.clock();
        repeat
            i = j();
            if not i then
                L.stream(o, 3);
                task.wait(0.3);
            end;
        until i or os.clock() - n > 8;
        L.tripLog(string.format("shop %s travel %s prompt %s", l, tostring(A), tostring(i ~= nil)));
        qh = C;
        return i;
    end;
    Zg = RH_F(3672, Zg);
    L.shopPrompt = Zg;
    local Kg = {
        tackle = "menu:tackle",
        livebait = "menu:livebait",
        tanks = "menu:tanks",
        forge = "menu:forge",
    };
    L.tripLog = RH_F(3704, function(c)
        RH_P(3705, function()
            local l = (getgenv()).RH_tripLog or {};
            (getgenv()).RH_tripLog = l;
            table.insert(l, string.format("%s ck%.2f %s", os.date("%H:%M:%S"), game.Lighting.ClockTime, c));
            if #l > 300 then
                table.remove(l, 1);
            end;
        end);
    end);
    L.stallGo = RH_F(3713, function(c)
        local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        local j = Zg(Kg[c] or ("menu:" .. c));
        local i = j and cg(j);
        if not ((l and i)) then
            L.tripLog("go " .. (c .. " noPrompt"));
            return false;
        end;
        local M, o = os.clock(), j.MaxActivationDistance or 8;
        local C, A = i + ((l.Position - i)).Unit * math.min(4, o - 2), false;
        do
            local l = RaycastParams.new();
            l.FilterType = Enum.RaycastFilterType.Exclude;
            l.FilterDescendantsInstances = {
                u.Character,
                j:FindFirstAncestorOfClass("Model"),
            };
            local function M(c)
                local j = workspace:Raycast(Vector3.new(c.X, i.Y + 20, c.Z), Vector3.new(0, -40, 0), l);
                return j and (j.Material ~= Enum.Material.Water and (j.Instance.CanCollide and j.Position)) or nil;
            end;
            if not M(C) then
                local M = {};
                local u = j:FindFirstAncestorOfClass("Model");
                u = u and u.Parent;
                local function n(c)
                    local j = workspace:Raycast(Vector3.new(c.X, i.Y + 20, c.Z), Vector3.new(0, -40, 0), l);
                    if j and (j.Material ~= Enum.Material.Water and (j.Instance.CanCollide and not ((u and (u:IsA("Model") and j.Instance:IsDescendantOf(u)))))) then
                        return j.Position;
                    end;
                end;
                for c = 3, o - 1, 1.5 do
                    for l = 0, 23, 1 do
                        local j = ((l / 24) * math.pi) * 2;
                        local o = n(i + Vector3.new(math.cos(j) * c, 0, math.sin(j) * c));
                        if o then
                            table.insert(M, o);
                        end;
                    end;
                end;
                table.sort(M, function(c, l)
                    return ((c - i)).Magnitude < ((l - i)).Magnitude;
                end);
                local B = Vector3.new(-18, 6, 10);
                local function y(c)
                    local j = (game:GetService("PathfindingService")):CreatePath({
                        AgentRadius = 2,
                        AgentHeight = 5,
                        AgentCanJump = false,
                        WaypointSpacing = 4,
                        Costs = {
                            Water = 500,
                            RHBad = 40,
                        },
                    });
                    if not ((RH_P(3737, j.ComputeAsync, j, c, B) and j.Status == Enum.PathStatus.Success)) then
                        return false;
                    end;
                    for c, j in ipairs(j:GetWaypoints()) do
                        local i = workspace:Raycast(j.Position + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), l);
                        if i and i.Material == Enum.Material.Water then
                            return false;
                        end;
                    end;
                    return true;
                end;
                local T = {};
                for c = 1, math.min(24, #M), 1 do
                    local l = M[c] + Vector3.new(0, 3, 0);
                    local j = y(l);
                    table.insert(T, string.format("%d,%d=%s", l.X, l.Z, j and "Y" or "n"));
                    if j then
                        C, A = l, true;
                        break;
                    end;
                end;
                if not A and M[1] then
                    C, A = M[1] + Vector3.new(0, 3, 0), true;
                end;
                L.tripLog("stand tries " .. table.concat(T, " "));
                L.tripLog(string.format("go %s approach in water -> stand %s (%d dry cands)", c, A and string.format("%d,%d", C.X, C.Z) or "none", #M));
            end;
        end;
        local n = Gh(C, 120);
        if l and (u.Character and not l:IsDescendantOf(u.Character)) then
            l = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or l;
        end;
        if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
            hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
        end;
        if n and A then
            local c = u.Character:FindFirstChildOfClass("Humanoid");
            local M = os.clock();
            while (Vector3.new(l.Position.X - C.X, 0, l.Position.Z - C.Z)).Magnitude > 1.5 and os.clock() - M < 3 do
                c:MoveTo(C);
                task.wait(0.15);
            end;
            M = os.clock();
            while ((l.Position - i)).Magnitude > o - 0.8 and (os.clock() - M < 1.5 and c:GetState() ~= Enum.HumanoidStateType.Swimming) do
                c:MoveTo(i);
                task.wait(0.1);
            end;
            c:MoveTo(l.Position);
            if fireproximityprompt then
                RH_P(3763, fireproximityprompt, j);
                task.wait(0.4);
            end;
        elseif n then
            local c = u.Character:FindFirstChildOfClass("Humanoid");
            local M = os.clock();
            while ((l.Position - i)).Magnitude > math.min(5, o - 2.5) and os.clock() - M < 4 do
                c:MoveTo(i);
                task.wait(0.2);
            end;
            if fireproximityprompt then
                RH_P(3768, fireproximityprompt, j);
                task.wait(0.4);
            end;
        end;
        local B = ((l.Position - i)).Magnitude;
        L.tripLog(string.format("go %s walk=%s %.1fs d=%.1f max=%.0f", c, tostring(n), os.clock() - M, B, o));
        return n and B <= o + 1;
    end);
    L.shopAsk = RH_F(3775, function(c, l)
        (getgenv()).RH_lastMsg = nil;
        local j = jg();
        RH_fire(o, 3778, "shop", {
            stall = c,
            item = l,
        });
        local i = os.clock();
        repeat
            task.wait(0.1);
        until (getgenv()).RH_lastMsg or os.clock() - i > 2.5;
        task.wait(0.3);
        local M = (getgenv()).RH_lastMsg;
        local function C()
            return workspace:GetServerTimeNow() - ((tonumber(u:GetAttribute("CheatSeen")) or 0));
        end;
        while M == "shop.far" and (C() < 40 and not L._cancelReq) do
            s("ร้าน", string.format("เพิ่งวาป เกมให้รอ %d วิ", math.ceil(40 - C())));
            task.wait(3);
            (getgenv()).RH_lastMsg = nil;
            RH_fire(o, 3790, "shop", {
                stall = c,
                item = l,
            });
            local j = os.clock();
            repeat
                task.wait(0.1);
            until (getgenv()).RH_lastMsg or os.clock() - j > 2.5;
            M = (getgenv()).RH_lastMsg;
            L.tripLog(string.format("shop retry %s age=%.0f -> %s", l, C(), tostring(M)));
        end;
        L.tripLog(string.format("shop %s %s -> %s paid=%d", c, l, tostring(M), j - jg()));
        return M, j - jg();
    end);
    local qg = {
        rod = true,
        reel = true,
        line = true,
        rig = true,
        leader = true,
        hook = true,
    };
    local function dg()
        if qh and not rh then
            return;
        end;
        hg = os.clock();
        local c = fg();
        if not c then
            return;
        end;
        local l = not L.AutoUp;
        if l and (c.kind ~= "equip" and c.kind ~= "use") then
            return;
        end;
        if c.kind == "equip" then
            local l = c.part == "rod" and L.bagSlot("rod", c.id);
            if l then
                L.bagCall("use", l);
            else
                RH_fire(o, 3809, "gear", c.part .. (":" .. c.id));
            end;
            return;
        end;
        local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not j then
            return;
        end;
        local i = th(j);
        for c, j in ipairs({
            "tackle",
            "livebait",
            "tanks",
            "forge",
        }) do
            local i = fg();
            if not i then
                break;
            end;
            if l and (i.kind ~= "equip" and i.kind ~= "use") then
                break;
            end;
            local M = (i.kind == "up" and "forge") or i.stall;
            if M == j or (i.kind == "equip") then
                if not L.stallGo(j) then
                    Qh("up", "เดินไปร้าน " .. (j .. " ไม่ถึง"));
                else
                    for c = 1, 12, 1 do
                        i = fg();
                        if not i then
                            break;
                        end;
                        if l and (i.kind ~= "equip" and i.kind ~= "use") then
                            break;
                        end;
                        if i.kind == "equip" then
                            RH_fire(o, 3828, "gear", i.part .. (":" .. i.id));
                            task.wait(0.4);
                        elseif i.kind == "use" and j == "tackle" then
                            if (i.part == "rod" or i.part == "reel") or i.part == "line" then
                                RH_P(3830, L.bagRemember);
                            end;
                            local c = L.shopAsk("tackle", i.item);
                            local l = os.clock();
                            while e and (e[i.part] ~= i.id and os.clock() - l < 3) do
                                task.wait(0.1);
                            end;
                            local j = e and e[i.part] == i.id;
                            L.tripLog(string.format("use %s -> %s now=%s", i.item, tostring(c), tostring(e and e[i.part])));
                            if j and (((i.part == "rod" or i.part == "reel") or i.part == "line")) then
                                task.wait(0.3);
                                RH_P(3836, L.bagRemember);
                            end;
                            if j then
                                q:Notify("เปลี่ยนอุปกรณ์", "ใส่ " .. (ug("item." .. (i.part .. ("." .. i.id)), i.id) .. " ที่ร้านลุงเบ็ด"), 5, B.Good);
                            else
                                L._useFail = L._useFail or {};
                                L._useFail[i.part .. (":" .. i.id)] = true;
                                Qh("up", "ใส่ " .. (i.item .. (" ที่ร้านไม่ได้ (" .. (tostring(c) .. ")"))));
                                break;
                            end;
                        elseif i.kind == "up" and j == "forge" then
                            local c = {
                                rod = "uprod",
                                reel = "upreel",
                                line = "upline",
                            };
                            RH_fire(o, 3841, "shop", {
                                stall = "forge",
                                item = c[i.part] .. (":" .. i.id),
                            });
                            q:Notify("อัพเกรด", string.format("ตีบวก %s +%d (%d บาท)", ug("item." .. (i.part .. ("." .. i.id)), i.id), i.lvl, i.cost), 5, B.Good);
                            task.wait(2.2);
                        elseif i.kind ~= "up" and i.stall == j then
                            local c = i.item or (i.part .. (":" .. i.id));
                            local l = jg();
                            RH_fire(o, 3847, "shop", {
                                stall = j,
                                item = c,
                            });
                            task.wait(1.3);
                            if jg() >= l then
                                Qh("up", "ร้านไม่ขาย " .. (L.th("item." .. (tostring(c)):gsub(":", "."), c) .. " (เงิน/เงื่อนไขไม่ผ่าน)"));
                                Yg[i.part .. (":" .. i.id)] = true;
                                break;
                            end;
                            Yg[i.part .. (":" .. i.id)] = true;
                            if qg[i.part] then
                                RH_fire(o, 3851, "gear", i.part .. (":" .. i.id));
                            elseif i.part == "bait" then
                                RH_fire(o, 3852, "lure", i.id);
                            elseif i.part == "bucket" then
                                RH_fire(o, 3853, "bucket");
                            end;
                            q:Notify("ซื้อแล้ว", string.format("%s (%d บาท)", c, l - jg()), 5, B.Good);
                            task.wait(0.6);
                        else
                            break;
                        end;
                    end;
                end;
            end;
        end;
        if i then
            Gh(i);
            qh = false;
        end;
    end;
    dg = RH_F(3800, dg);
    L.doUp = dg;
    local function rg(c)
        return tonumber(c and c.price) or 0;
    end;
    local function kg(c)
        return c.fav == true or (c.mutation and c.mutation ~= "normal");
    end;
    oh = function()
        local c = ch;
        if not c or type(c.fish) ~= "table" then
            return;
        end;
        if L.AutoRelease then
            for c, l in ipairs(c.fish) do
                if not kg(l) and rg(l) < L.RelPrice then
                    RH_fire(o, 3877, "release", l.uid);
                    task.wait(0.25);
                end;
            end;
        end;
        local l = c.pending;
        if type(l) == "table" and L.Auto then
            local j;
            for c, H in ipairs(c.fish) do
                if not kg(H) and ((not j or rg(H) < rg(j))) then
                    j = H;
                end;
            end;
            if j and ((kg(l) or rg(l) > rg(j))) then
                RH_fire(o, 3884, "keepNew", j.uid);
            else
                RH_fire(o, 3885, "dropNew");
            end;
        end;
    end;
    local function Qg()
        if not ch or type(ch.fish) ~= "table" then
            return 0;
        end;
        local c = 0;
        for l, j in ipairs(ch.fish) do
            if not kg(j) and rg(j) < L.RelPrice then
                RH_fire(o, 3892, "release", j.uid);
                c += 1;
                task.wait(0.25);
            end;
        end;
        return c;
    end;
    local function zg(c)
        if L.KeepUid and L.KeepUid[c.uid] == false then
            return false;
        end;
        if kg(c) then
            return true;
        end;
        if L.KeepUid and L.KeepUid[c.uid] then
            return true;
        end;
        if ((tonumber(L.SellBelow) or 0)) > 0 and rg(c) >= L.SellBelow then
            return true;
        end;
        if L.KeepStars and ((tonumber(c.stars) or 0)) >= 4 then
            return true;
        end;
        if L.KeepSpecies and next(L.KeepSpecies) then
            local l = Sh.classOf and Sh.classOf(tostring(c.classId));
            if l and L.KeepSpecies[l.SpeciesId or l.Id] then
                return true;
            end;
        end;
        if L.isTarget(c.classId) then
            return L.KeepTarget;
        end;
        return false;
    end;
    local tg;
    do
        local function l(l, j)
            local i = require(c.Shared.TankKit);
            local M = Sh.tankSpace and Sh.tankSpace(l, j.classId);
            if l ~= "Round" and i.sellOnly(j.classId, j.lengthCm) then
                return false, "ใหญ่เกินทุกตู้ (ขายอย่างเดียว)";
            end;
            if not M then
                return false, "ตู้ " .. (l .. " ไม่รับชนิดนี้");
            end;
            if not i.fits(l, i.fishLength(j.classId, j.lengthCm)) then
                return false, "ยาวเกินตู้ " .. l;
            end;
            return true, nil, M;
        end;
        local j = {};
        L.homePos = function()
            local c;
            RH_P(3926, function()
                c = (workspace.Town.Plots["Plot" .. tostring(r("Plot"))]:GetPivot()).Position;
            end);
            if not c then
                RH_P(3927, function()
                    c = (getgenv()).RH_homePond();
                end);
            end;
            return c;
        end;
        tg = RH_F(3930, function(c)
            if not ((ch and type(ch.fish) == "table")) then
                return;
            end;
            local i = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            if not i then
                return;
            end;
            local M = r("Plot");
            local C = {};
            for c, l in ipairs(workspace:GetDescendants()) do
                if l:IsA("ProximityPrompt") and (l:GetAttribute("Tank") and (l:GetAttribute("Tank") ~= "pond" and tostring(l:GetAttribute("Plot")) == tostring(M))) then
                    local c = l:FindFirstAncestorWhichIsA("Model");
                    while c and c:GetAttribute("Tier") == nil do
                        c = c.Parent and c.Parent:FindFirstAncestorWhichIsA("Model");
                    end;
                    local i = c and c:GetAttribute("Tier");
                    local M = l:GetAttribute("Tank");
                    local o = j[M] and (j[M].count == ((tonumber(c and c:GetAttribute("Count")) or 0)) and j[M].used > 0.95);
                    if i and ((Sh.Tanks or {}))[i] then
                        table.insert(C, {
                            pr = l,
                            model = c,
                            tier = i,
                            slot = M,
                            max = tonumber(Sh.Tanks[i].MaxFish) or 0,
                            list = {},
                            plan = o and 1 or nil,
                        });
                    end;
                end;
            end;
            if #C == 0 then
                local l, j = L.homePos(), false;
                for c, l in ipairs(ch.fish) do
                    local i = false;
                    RH_P(3949, function()
                        i = Sh.noSell(l.classId);
                    end);
                    if (zg(l) or i) or L.TankFill then
                        j = true;
                        break;
                    end;
                end;
                if ((c or not l) or not j) or ((l - i.Position)).Magnitude < 150 then
                    return;
                end;
                local M = th(i);
                s("ออโต้", "บ้านอยู่ไกล เดินทางไปเก็บปลาเข้าตู้");
                local o = L.travel(l);
                L.stream(l, 3);
                task.wait(1);
                L.tripLog("storeHome far travel " .. tostring(o));
                if o or ((l - i.Position)).Magnitude < 150 then
                    tg(true);
                else
                    Qh("store", "เดินทางกลับบ้านไปเก็บปลาไม่ถึง");
                end;
                if M then
                    qh = true;
                    L.travel(M);
                    qh = false;
                end;
                return;
            end;
            table.sort(C, function(c, l)
                return c.max < l.max;
            end);
            RH_P(3961, function()
                (getgenv()).RH_tankSwap = 0;
            end);
            local A = {};
            for c, l in ipairs(ch.fish) do
                local j = false;
                RH_P(3965, function()
                    j = Sh.noSell(l.classId);
                end);
                if (zg(l) or j) or L.TankFill then
                    table.insert(A, l);
                end;
            end;
            if #A == 0 then
                return;
            end;
            table.sort(A, function(c, l)
                return ((tonumber(c.lengthCm) or 0)) > ((tonumber(l.lengthCm) or 0));
            end);
            local n, y, T = {}, 0, {};
            for c, j in ipairs(A) do
                local i, M, o = false, nil, false;
                for c, C in ipairs(C) do
                    local u, A, L = l(C.tier, j);
                    o = o or u;
                    if u and ((C.plan or 0)) + L <= 1.000001 then
                        C.plan = ((C.plan or 0)) + L;
                        table.insert(C.list, j);
                        i = true;
                        y += 1;
                        break;
                    else
                        M = A or ("ตู้ " .. (C.tier .. " เต็ม"));
                    end;
                end;
                if not i then
                    n[M or "?"] = ((n[M or "?"] or 0)) + 1;
                    if o then
                        table.insert(T, j);
                    end;
                end;
            end;
            table.sort(T, function(c, H)
                return rg(c) > rg(H);
            end);
            local R = {};
            for c, l in pairs(n) do
                R[#R + 1] = l .. (" ตัว: " .. c);
            end;
            RH_P(3983, function()
                (getgenv()).RH_tankWhy = table.concat(R, " | ");
            end);
            if y == 0 and (((#T == 0 or L.TankSwap == false) or os.clock() - ((L._swapNoT or -1000000000)) < 900)) then
                return;
            end;
            local w = th(i);
            local b, J = 0, 0;
            for c, M in ipairs(C) do
                if #M.list > 0 then
                    local c = cg(M.pr);
                    lh = nil;
                    if c and Gh(c + ((i.Position - c)).Unit * 3, 90) then
                        if i and (u.Character and not i:IsDescendantOf(u.Character)) then
                            i = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or i;
                        end;
                        if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                            hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
                        end;
                        Hg(M.pr);
                        RH_fire(o, 3995, "tankOpen", M.pr:GetAttribute("Tank"));
                        local c = os.clock();
                        while not lh and os.clock() - c < 3 do
                            task.wait(0.1);
                        end;
                        if lh then
                            M.plan = nil;
                        end;
                        for c, j in ipairs(M.list) do
                            if not lh then
                                break;
                            end;
                            local i = tonumber(lh.used) or 0;
                            local C, u, A = l(M.tier, j);
                            if i + ((A or 1)) > 1.000001 then
                                J += 1;
                                continue;
                            end;
                            RH_fire(o, 4004, "tankIn", {
                                slot = lh.slot,
                                uid = j.uid,
                            });
                            task.wait(0.8);
                            if ((tonumber(lh.used) or 0)) > i then
                                b += 1;
                            else
                                local c = "ตู้ " .. (M.tier .. (" ไม่รับ (" .. (L.msgTh((getgenv()).RH_lastMsg or "?") .. ")")));
                                n[c] = ((n[c] or 0)) + 1;
                            end;
                        end;
                        if lh then
                            j[M.slot] = {
                                used = tonumber(lh.used) or 0,
                                count = tonumber(M.model and M.model:GetAttribute("Count")) or 0,
                            };
                        end;
                    else
                        n["เดินไปตู้ " .. (M.tier .. " ไม่ถึง")] = 1;
                    end;
                end;
            end;
            local Y = 0;
            for c, M in ipairs(L.TankSwap ~= false and T or {}) do
                local u, A = rg(M), false;
                for c, C in ipairs(C) do
                    if A then
                        break;
                    end;
                    local B, y, T = l(C.tier, M);
                    local R = B and cg(C.pr);
                    if R and Gh(R + ((i.Position - R)).Unit * 3, 90) then
                        lh = nil;
                        Hg(C.pr);
                        RH_fire(o, 4025, "tankOpen", C.pr:GetAttribute("Tank"));
                        local c = os.clock();
                        while not lh and os.clock() - c < 3 do
                            task.wait(0.1);
                        end;
                        if lh and type(lh.fish) == "table" then
                            local c = {};
                            for l, j in ipairs(lh.fish) do
                                if not j.dead and (not kg(j) and not ((L.KeepUid and L.KeepUid[j.uid]))) then
                                    table.insert(c, j);
                                end;
                            end;
                            table.sort(c, function(c, H)
                                return rg(c) < rg(H);
                            end);
                            local l, i, B = tonumber(lh.used) or 0, {}, 0;
                            for c, j in ipairs(c) do
                                if l + T <= 1.000001 then
                                    break;
                                end;
                                l -= (Sh.tankSpace(C.tier, j.classId) or 0);
                                table.insert(i, j);
                                B += rg(j);
                            end;
                            local y = ((tonumber(ch and ch.cap) or 5)) - #((ch and ch.fish or {}));
                            if #i > 0 and (l + T <= 1.000001 and (B < u and #i <= y)) then
                                local c = false;
                                for l, j in ipairs(i) do
                                    local i = tonumber(lh.used) or 0;
                                    (getgenv()).RH_lastMsg = nil;
                                    RH_fire(o, 4043, "tankOut", {
                                        slot = lh.slot,
                                        uid = j.uid,
                                    });
                                    local M = os.clock();
                                    repeat
                                        task.wait(0.1);
                                    until ((tonumber(lh.used) or 0)) < i - 0.0001 or os.clock() - M > 2.5;
                                    if ((tonumber(lh.used) or 0)) >= i - 0.0001 then
                                        c = true;
                                        n["สลับตู้ " .. (C.tier .. (": เอาออกไม่ได้ (" .. (L.msgTh((getgenv()).RH_lastMsg) .. ")")))] = 1;
                                        break;
                                    end;
                                end;
                                if not c then
                                    local c = tonumber(lh.used) or 0;
                                    (getgenv()).RH_lastMsg = nil;
                                    RH_fire(o, 4050, "tankIn", {
                                        slot = lh.slot,
                                        uid = M.uid,
                                    });
                                    local l = os.clock();
                                    repeat
                                        task.wait(0.1);
                                    until ((tonumber(lh.used) or 0)) > c + 0.0001 or os.clock() - l > 2.5;
                                    if ((tonumber(lh.used) or 0)) > c + 0.0001 then
                                        Y += 1;
                                        b += 1;
                                        A = true;
                                    else
                                        n["สลับตู้ " .. (C.tier .. (": ใส่ไม่ได้ (" .. (L.msgTh((getgenv()).RH_lastMsg) .. ")")))] = 1;
                                    end;
                                end;
                            elseif #i > 0 then
                                n["สลับตู้ " .. (C.tier .. (": ไม่คุ้ม/ถังไม่ว่าง (ออก " .. (B .. (" vs " .. (u .. (", ที่ว่าง " .. (y .. ")")))))))] = 1;
                            end;
                            if lh then
                                j[C.slot] = {
                                    used = tonumber(lh.used) or 0,
                                    count = tonumber(C.model and C.model:GetAttribute("Count")) or 0,
                                };
                            end;
                        end;
                    end;
                end;
            end;
            RH_P(4061, function()
                (getgenv()).RH_tankSwap = Y;
            end);
            if Y == 0 and b == 0 then
                L._swapNoT = os.clock();
            else
                L._swapNoT = nil;
            end;
            R = {};
            for c, l in pairs(n) do
                R[#R + 1] = l .. (" ตัว: " .. c);
            end;
            if J > 0 then
                R[#R + 1] = J .. " ตัว: ตู้เต็ม";
            end;
            RH_P(4066, function()
                (getgenv()).RH_tankWhy = table.concat(R, " | ");
                (getgenv()).RH_tankPut = b;
            end);
            q:Notify("เก็บเข้าตู้บ้าน", "ใส่ตู้ " .. (b .. (" ตัว" .. ((#R > 0 and (" · " .. table.concat(R, " · ")) or "")))), 7, b > 0 and B.Good or B.Bad);
            if w then
                Gh(w);
                qh = false;
            end;
        end);
    end;
    RH_P(4071, function()
        (getgenv()).RH_store = tg;
    end);
    local Ng = -999;
    local function Eg()
        local c, l = gg("pond"), gg("feed");
        if not ((c or l)) or os.clock() - Ng < 240 then
            return false;
        end;
        Ng = os.clock();
        local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not j then
            return false;
        end;
        local i;
        for l, j in ipairs(workspace:GetDescendants()) do
            if j:IsA("ProximityPrompt") and (j:GetAttribute("Tank") and (tostring(j:GetAttribute("Plot")) == tostring(r("Plot")) and ((not c or j:GetAttribute("Tank") == "pond")))) then
                i = j;
                break;
            end;
        end;
        if not i then
            Qh("quest", c and "ไม่เจอบ่อดินที่บ้าน (ต้องสร้างบ่อก่อน)" or "ไม่เจอตู้ปลาที่บ้าน");
            return false;
        end;
        local M = th(j);
        local C = cg(i);
        s("ภารกิจ", c and "เอาปลาไปปล่อยบ่อดิน" or "ไปให้อาหารปลา");
        if C and Gh(C + ((j.Position - C)).Unit * 3) then
            lh = nil;
            RH_fire(o, 4089, "tankOpen", i:GetAttribute("Tank"));
            local j = os.clock();
            while not lh and os.clock() - j < 3 do
                task.wait(0.1);
            end;
            if lh then
                if c and (ch and type(ch.fish) == "table") then
                    for c, l in ipairs(ch.fish) do
                        if ((tonumber(lh.used) or 0)) >= ((tonumber(lh.cap) or 0)) then
                            break;
                        end;
                        RH_fire(o, 4096, "tankIn", {
                            slot = lh.slot,
                            uid = l.uid,
                        });
                        task.wait(0.8);
                    end;
                end;
                if l then
                    for c = 1, 3, 1 do
                        RH_fire(o, 4099, "feed", lh.slot);
                        task.wait(1.2);
                    end;
                end;
                RH_fire(o, 4100, "daily");
            else
                Qh("quest", "เปิดตู้/บ่อไม่ได้");
            end;
        else
            Qh("quest", "เดินไปบ้านไม่ถึง");
        end;
        if M then
            Gh(M);
            qh = false;
        end;
        return true;
    end;
    L.stressDue = function()
        if (L.StressSell == false or not ((ch and type(ch.fish) == "table"))) or #ch.fish == 0 then
            return false;
        end;
        local c, l, j = os.clock() - ((L._bucketAt or os.clock())), workspace:GetServerTimeNow(), tonumber(L.StressLead) or 60;
        local i = tonumber(((Sh.Stress or {})).Start) or 300;
        local M = os.clock() - ((L._stressKeepAt or -999)) > 600;
        for o, C in ipairs(ch.fish) do
            local u = zg(C);
            if L.BossHunt and L.isLiveBait(C) then
                continue;
            end;
            if not u and (#ch.fish < ((tonumber(L.StressMinN) or 8)) and ((tonumber(C.stress) or 0)) < 0.2) then
                continue;
            end;
            if not u or (M and not ((L._stressNoPlace or {}))[C.uid]) then
                local M, o = tonumber(C.fresh), nil;
                if ((tonumber(C.stress) or 0)) > 0 then
                    o = "stressed";
                elseif M and M - c <= j then
                    o = string.format("fresh %.0fs", M - c);
                elseif not M and (tonumber(C.at) and l - C.at >= i - j) then
                    o = string.format("age %.0fs", l - C.at);
                elseif os.clock() - ((L._stressSoon or -999)) < 75 then
                    o = "stress.soon";
                end;
                if o then
                    if u then
                        L._stressKeepAt = os.clock();
                    end;
                    return true, o .. ((u and " keeper" or ""));
                end;
            end;
        end;
        return false;
    end;
    local function ag()
        if not ((ch and type(ch.fish) == "table")) then
            return false;
        end;
        local c = ((gg("sell") or gg("earn"))) and 3 or L.SellAt;
        local l, j = L.stressDue();
        L._stressNow = l and ((j or true));
        if not (((#ch.fish >= math.min(c, tonumber(ch.cap) or 5) or ch.pending ~= nil) or l)) then
            return false;
        end;
        for c, l in ipairs(ch.fish) do
            if not ((L.BossHunt and L.isLiveBait(l))) and ((not zg(l) or L.HomeStore)) then
                return true;
            end;
        end;
        return false;
    end;
    local Fg = -999;
    local function Dg()
        local function c(c)
            RH_P(4148, function()
                (getgenv()).RH_sellWhy = ((c == "selling" and "" or (((getgenv()).RH_sellWhy or "")) .. " > ")) .. (os.date("%H:%M:%S ") .. c);
            end);
        end;
        if qh and not rh then
            c("busy");
            return;
        end;
        Fg = os.clock();
        local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not l or not ch then
            c("no hrp/bucket");
            return;
        end;
        local j = false;
        for c, H in ipairs(type(ch.fish) == "table" and ch.fish or {}) do
            if not zg(H) then
                j = true;
                break;
            end;
        end;
        if not j then
            c("only keepers n=" .. #((type(ch.fish) == "table" and ch.fish or {})));
            return;
        end;
        c("selling");
        local i = th(l);
        local M = L._forceReset;
        L._forceReset = nil;
        local C, A = false, l.CFrame;
        if ((L.ResetSell or M)) and (d() == "idle" and (r("OnMoto") ~= true and r("OnElephant") ~= true)) then
            local j = nil;
            for c, l in ipairs(workspace:GetDescendants()) do
                if l:IsA("ProximityPrompt") and l:GetAttribute("Shop") == "sell" then
                    j = cg(l);
                    break;
                end;
            end;
            if j then
                local i, M = os.clock(), jg();
                local o = j + ((((Vector3.new(0, j.Y, 38) - j)) * Vector3.new(1, 0, 1))).Unit * 4;
                L._mustLand = true;
                l = L.respawnAt(CFrame.new(L.SHOP_WATER), function()
                    return CFrame.new(o);
                end, 40);
                L._mustLand = nil;
                if not l then
                    Qh("sell", "ตัวละครหาย");
                    qh = false;
                    return;
                end;
                C = true;
                c(string.format("reset %.1fs money %+d d=%.0f", os.clock() - i, jg() - M, ((l.Position - j)).Magnitude));
            end;
        end;
        local n = L.shopPrompt("sell");
        if not n then
            Qh("sell", "ไปถึงเคาน์เตอร์ขายปลาไม่ได้");
            if i then
                L.travel(i);
                qh = false;
            end;
            return;
        end;
        local y = cg(n);
        RH_P(4180, function()
            u.Character.Humanoid:UnequipTools();
        end);
        local T = Gh(y + ((l.Position - y)).Unit * math.min(4, ((n.MaxActivationDistance or 8)) - 2));
        if l and (u.Character and not l:IsDescendantOf(u.Character)) then
            l = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or l;
        end;
        if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
            hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
        end;
        c(string.format("walk %s at %d,%d d=%.0f seat=%s", tostring(T), l.Position.X, l.Position.Z, ((l.Position - y)).Magnitude, tostring(u.Character.Humanoid.SeatPart ~= nil)));
        do
            local function c()
                return workspace:GetServerTimeNow() - ((tonumber(u:GetAttribute("CheatSeen")) or 0));
            end;
            while c() < 16 and not L._cancelReq do
                s("ขายปลา", string.format("เพิ่งวาป เกมให้รอ %d วิ", math.ceil(16 - c())));
                task.wait(0.5);
            end;
        end;
        if T then
            local j = math.clamp(((n.MaxActivationDistance or 8)) - 2.5, 3, 6);
            local i = u.Character:FindFirstChildOfClass("Humanoid");
            local M = os.clock();
            while ((l.Position - y)).Magnitude > j and os.clock() - M < 4 do
                i:MoveTo(y);
                task.wait(0.2);
            end;
            Hh = 0;
            local A;
            RH_P(4198, function()
                local c = u.PlayerGui:FindFirstChild("SafeUI");
                if c and C then
                    A = (c:GetPropertyChangedSignal("Enabled")):Connect(RH_C(4200, function()
                        if c.Enabled then
                            c.Enabled = false;
                        end;
                    end));
                end;
            end);
            RH_delay(4202, 12, function()
                if A then
                    A:Disconnect();
                end;
            end);
            local T = os.clock();
            if fireproximityprompt then
                RH_P(4204, fireproximityprompt, n);
                while Hh == 0 and os.clock() - T < 1.5 do
                    task.wait(0.1);
                end;
            end;
            if Hh == 0 then
                Hg(n);
            end;
            T = os.clock();
            while Hh == 0 and os.clock() - T < 3 do
                task.wait(0.1);
            end;
            if Hh == 0 then
                Qh("sell", "เปิดหน้าขายไม่ได้ " .. L.msgTh((getgenv()).RH_lastMsg or ""));
                c(string.format("no sellOpen d=%.0f msg=%s", ((l.Position - y)).Magnitude, tostring((getgenv()).RH_lastMsg)));
            else
                local c = ch and ch.fish or {};
                local l, j, i = #c, jg(), 0;
                local M, C, u = 0, 0, tostring(L._stressNow);
                (getgenv()).RH_lastMsg = nil;
                local function A(c)
                    return zg(c) or (L.BossHunt and L.isLiveBait(c));
                end;
                for c, l in ipairs(c) do
                    if A(l) then
                        i += 1;
                    else
                        M += rg(l);
                        C = math.max(C, tonumber(l.stress) or 0);
                    end;
                end;
                RH_delay(4220, 1.3, function()
                    RH_P(4220, function()
                        local c = (getgenv()).RH_sellLog or {};
                        (getgenv()).RH_sellLog = c;
                        table.insert(c, string.format("%s n=%d list=%d got=%d stressMax=%.2f why=%s", os.date("%H:%M:%S"), l - i, M, jg() - j, C, tostring(u)));
                    end);
                end);
                if i == 0 then
                    RH_fire(o, 4225, "sell", {
                        all = true,
                    });
                else
                    for c, l in ipairs(c) do
                        if not A(l) then
                            RH_fire(o, 4228, "sell", {
                                uid = l.uid,
                            });
                            task.wait(0.3);
                        end;
                    end;
                end;
                task.wait(1.2);
                local n, y = #((ch and ch.fish or {})), jg() - j;
                if y > 0 or n < l then
                    q:Notify("ขายปลา", string.format("ขาย %d ตัว ได้ %d บาท", l - n, y), 5, B.Good);
                else
                    Qh("sell", "ขายไม่ออก: " .. L.msgTh((getgenv()).RH_lastMsg or "เกมไม่ตอบ"));
                end;
            end;
        else
            Qh("sell", string.format("เดินไปเคาน์เตอร์ขายไม่ถึง (ห่าง %.0f)", ((l.Position - y)).Magnitude));
        end;
        if i then
            if C then
                L.respawnAt(A);
            end;
            if ((u.Character.HumanoidRootPart.Position - i)).Magnitude > 12 then
                Gh(i);
            end;
            qh = false;
        end;
    end;
    Dg = RH_F(4146, Dg);
    local Gg = {};
    RH_P(4252, function()
        Gg = (require(c.Shared.TownPlan)).SPOTS or {};
    end);
    local c2 = {};
    local H2 = -999;
    local p2 = RaycastParams.new();
    p2.FilterType = Enum.RaycastFilterType.Exclude;
    local function O2(c, l)
        p2.FilterDescendantsInstances = {
            u.Character,
        };
        local j = workspace:Raycast(Vector3.new(c, 200, l), Vector3.new(0, -400, 0), p2);
        return j;
    end;
    L.toEdge = function(c, l)
        l = Vector3.new(l.X, 0, l.Z);
        if l.Magnitude < 0.01 then
            return c;
        end;
        l = l.Unit;
        local j = c;
        local i = eh(c.X, c.Z, 20);
        local M = RaycastParams.new();
        M.FilterType = Enum.RaycastFilterType.Exclude;
        M.RespectCanCollide = true;
        M.FilterDescendantsInstances = {
            u.Character,
        };
        for o = 1, 30, 1 do
            local C, u = c.X + l.X * o, c.Z + l.Z * o;
            local A = workspace:Raycast((c + l * ((o - 1))) + Vector3.new(0, 1.2, 0), l * 2.5, M) or workspace:Raycast((c + l * ((o - 1))) + Vector3.new(0, 3, 0), l * 2.5, M);
            if A and A.Material ~= Enum.Material.Water then
                break;
            end;
            local n = O2(C, u);
            if ((((not n or n.Material == Enum.Material.Water) or not n.Instance) or n.Instance.CanCollide == false) or math.abs(n.Position.Y - c.Y) > 3) or eh(C, u, ((L.Poach or i)) and 0 or 20) then
                break;
            end;
            local B = false;
            for c = 0, 7, 1 do
                local l = ((c / 8) * math.pi) * 2;
                if Wh(C + math.cos(l) * 4, u + math.sin(l) * 4) and L.waterDepth(C + math.cos(l) * 4, u + math.sin(l) * 4) >= 2 then
                    B = true;
                    break;
                end;
            end;
            if B then
                break;
            end;
            j = n.Position;
        end;
        L._edgeSlide = ((j - c)).Magnitude;
        return j;
    end;
    local function l2(c)
        if not O2(c.x, c.z) then
            L.stream(Vector3.new(c.x, 10, c.z), 5);
        end;
        for l, j in ipairs({
            {
                12,
                26,
                40,
            },
            {
                8,
                16,
                16,
            },
            {
                5,
                10,
                10,
            },
        }) do
            for l, i in ipairs(l == 1 and {
                0,
                0.3,
                0.6,
                0.85,
                1.1,
                1.4,
            } or {
                0.5,
                0.6,
                0.7,
                0.8,
                0.9,
                1,
                1.2,
            }) do
                for l = 0, (i == 0 and 0 or 15), 1 do
                    local M = ((l / 16) * math.pi) * 2;
                    local o, C = c.x + (math.cos(M) * c.r) * i, c.z + (math.sin(M) * c.r) * i;
                    local u = O2(o, C);
                    local A = false;
                    if u and u.Material ~= Enum.Material.Water then
                        for c = 0, 7, 1 do
                            local l = ((c / 8) * math.pi) * 2;
                            if Wh(o + math.cos(l) * 4, C + math.sin(l) * 4) and L.waterDepth(o + math.cos(l) * 4, C + math.sin(l) * 4) >= 2 then
                                A = true;
                                break;
                            end;
                        end;
                    end;
                    if u and (not A and (u.Material ~= Enum.Material.Water and (u.Instance and (u.Instance.CanCollide ~= false and not eh(o, C, L.Poach and 0 or 20))))) then
                        for c = 0, 15, 1 do
                            local l = ((c / 16) * math.pi) * 2;
                            local i, M = math.cos(l), math.sin(l);
                            if Wh(o + i * j[1], C + M * j[1]) and (Wh(o + i * j[2], C + M * j[2]) and Wh(o + i * j[3], C + M * j[3])) then
                                local c = L.toEdge(u.Position, Vector3.new(i, 0, M));
                                return c, Vector3.new(c.X + i * math.min(30, j[3]), c.Y, c.Z + M * math.min(30, j[3]));
                            end;
                        end;
                    end;
                end;
            end;
        end;
    end;
    local j2 = 0;
    local i2;
    do
        local c = {};
        local function l(l)
            local j = os.clock();
            for c, i in ipairs(c) do
                if j - i.t < 200 and ((Vector3.new(i.p.X - l.X, 0, i.p.Z - l.Z))).Magnitude < 26 then
                    return false;
                end;
            end;
            return true;
        end;
        i2 = function()
            if qh then
                return false;
            end;
            local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            if not j then
                return false;
            end;
            do
                local i = u.Character:FindFirstChildOfClass("Humanoid");
                if L.BoatFish and (i and (i.SeatPart and i.SeatPart:IsDescendantOf(workspace:FindFirstChild("Boats") or game))) then
                    if not L._boatNudge then
                        return false;
                    end;
                    table.insert(c, {
                        p = j.Position,
                        t = os.clock(),
                    });
                    if #c > 40 then
                        table.remove(c, 1);
                    end;
                    qh = true;
                    L._busyBy = "L1700";
                    z(0);
                    if d() ~= "idle" then
                        RH_fire(o, 4343, "cancel");
                        task.wait(0.8);
                    end;
                    local i, M, C = RH_P(4344, L._boatNudge, l);
                    qh = false;
                    if i and M then
                        bh = L._boatLook();
                        Y = {};
                        H2, Rh = os.clock(), 0;
                        j2 += 1;
                        s("ขยับเรือ", string.format("ปลาแถวเดิมระวังเหยื่อ ขยับเรือ %.0f สตั๊ด แล้วตกต่อ", C or 0));
                    end;
                    return i and M;
                end;
            end;
            local i = j.Position;
            table.insert(c, {
                p = i,
                t = os.clock(),
            });
            if #c > 40 then
                table.remove(c, 1);
            end;
            for c, M in ipairs({
                30,
                38,
                48,
                60,
            }) do
                for c = 0, 11, 1 do
                    local C = ((c / 12) * math.pi) * 2;
                    local A, n = i.X + math.cos(C) * M, i.Z + math.sin(C) * M;
                    if not eh(A, n, 20) then
                        local c, C = l2({
                            x = A,
                            z = n,
                            r = 6,
                        });
                        local B = c and (l(c) and Eh(i, c));
                        local y = 0;
                        if B then
                            for c = 2, #B, 1 do
                                y += ((B[c].Position - B[c - 1].Position)).Magnitude;
                            end;
                        end;
                        if B and y <= ((c - i)).Magnitude * 1.7 + 8 then
                            qh = true;
                            L._busyBy = "L1724";
                            z(0);
                            if d() ~= "idle" then
                                RH_fire(o, 4370, "cancel");
                                task.wait(0.8);
                            end;
                            local l = Gh(c, 30);
                            if j and (u.Character and not j:IsDescendantOf(u.Character)) then
                                j = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or j;
                            end;
                            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
                            end;
                            if l then
                                j.CFrame = CFrame.lookAt(j.Position, Vector3.new(C.X, j.Position.Y, C.Z));
                                bh = C;
                                Y = {};
                                H2, Rh = os.clock(), 0;
                                j2 += 1;
                                s("ออโต้", string.format("ปลาแถวเดิมระวังเหยื่อ ขยับไป %.0fm แล้วตกต่อ", M * 0.28));
                            end;
                            qh = false;
                            if l then
                                return true;
                            end;
                        end;
                    end;
                end;
            end;
            return false;
        end;
    end;
    L.hot = x;
    L.riseChase = function(c, l)
        L._rcT = os.clock();
        if qh then
            return false;
        end;
        local j = c.Parent and c.Parent:FindFirstChildOfClass("Humanoid");
        if j and j.SeatPart then
            return false;
        end;
        local i, M = vh();
        local C, A = Xh();
        local n, B = math.max(i, C), math.min(M, A);
        local y = os.clock();
        local T, R;
        local w = L._rcSkip or {};
        L._rcSkip = w;
        for j, i in ipairs(l and {
            l,
        } or Y) do
            local M = l and 0 or y - i.t;
            if M >= 15 then
                w.old = ((w.old or 0)) + 1;
            end;
            if M < 15 then
                local j = (Vector3.new(i.p.X - c.Position.X, 0, i.p.Z - c.Position.Z)).Magnitude;
                local o = eh(i.p.X, i.p.Z, 10) and not ((L.Poach and L.poachSafe(i.p.X, i.p.Z)));
                for c, l in ipairs(Ch) do
                    if y - l.t < 150 and ((l.p - i.p)).Magnitude < 24 then
                        o = true;
                        break;
                    end;
                end;
                if o then
                    w.bad = ((w.bad or 0)) + 1;
                elseif not l and (j <= B + 4 and j >= n) then
                    w.inRange = ((w.inRange or 0)) + 1;
                elseif not l and j >= B + 160 then
                    w.far = ((w.far or 0)) + 1;
                end;
                if not o and ((l or (((j > B + 4 or j < n)) and j < B + 160))) then
                    local c = (j + M * 8) - ((I(i.c) and 200 or 0));
                    if not R or c < R then
                        T, R = i, c;
                    end;
                end;
            end;
        end;
        if not T then
            return false;
        end;
        L._rcN = ((L._rcN or 0)) + 1;
        local b = T.p;
        local J, x;
        for l, j in ipairs({
            ((n + B)) / 2,
            n + ((B - n)) * 0.3,
            n + ((B - n)) * 0.75,
        }) do
            for l = 0, 23, 1 do
                local i = ((l / 24) * math.pi) * 2;
                local M, o = b.X + math.cos(i) * j, b.Z + math.sin(i) * j;
                local C = O2(M, o);
                if C and (C.Material ~= Enum.Material.Water and (C.Instance and (C.Instance.CanCollide ~= false and not eh(M, o, L.Poach and 0 or 20)))) then
                    local l = false;
                    for c = 0, 7, 1 do
                        local j = ((c / 8) * math.pi) * 2;
                        if Wh(M + math.cos(j) * 4, o + math.sin(j) * 4) and L.waterDepth(M + math.cos(j) * 4, o + math.sin(j) * 4) >= 2 then
                            l = true;
                            break;
                        end;
                    end;
                    local j = Vector3.new(b.X - M, 0, b.Z - o);
                    if not l and gh(C.Position, j.Unit, j.Magnitude) then
                        local l = ((Vector3.new(M, 0, o) - Vector3.new(c.Position.X, 0, c.Position.Z))).Magnitude;
                        if not x or l < x then
                            J, x = C.Position, l;
                        end;
                    end;
                end;
            end;
            if J then
                break;
            end;
        end;
        if J then
            J = L.toEdge(J, Vector3.new(b.X - J.X, 0, b.Z - J.Z));
            x = ((Vector3.new(J.X, 0, J.Z) - Vector3.new(c.Position.X, 0, c.Position.Z))).Magnitude;
        end;
        if not J or (x > 170 and not l) then
            L._rcWhy = J and "far" or "noBank";
            return false;
        end;
        local e = Eh(c.Position, J);
        local W = 0;
        if e then
            for c = 2, #e, 1 do
                W += ((e[c].Position - e[c - 1].Position)).Magnitude;
            end;
        end;
        if not e or (W > x * 1.7 + 10 and not l) then
            L._rcWhy = "route";
            return false;
        end;
        qh = true;
        L._busyBy = "riseChase";
        z(0);
        if d() ~= "idle" then
            RH_fire(o, 4447, "cancel");
            task.wait(0.8);
        end;
        s("ออโต้", string.format("ปลาโผล่ห่าง %.0fm เดินไปเหวี่ยงใส่", ((b - c.Position)).Magnitude * 0.28));
        local U = Gh(J, l and 90 or 20);
        if c and (u.Character and not c:IsDescendantOf(u.Character)) then
            c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
        end;
        if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
            hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
        end;
        qh = false;
        if U then
            c.CFrame = CFrame.lookAt(c.Position, Vector3.new(b.X, c.Position.Y, b.Z));
            bh = b;
            H2 = os.clock();
            L._rcOk = ((L._rcOk or 0)) + 1;
        end;
        return U;
    end;
    RH_P(4460, function()
        (getgenv()).RH_shuffle = i2;
    end);
    RH_P(4460, function()
        (getgenv()).RH_bank = l2;
        (getgenv()).RH_dryRoute = Eh;
    end);
    L.parkApproach = function()
        local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not c then
            return false;
        end;
        local l = Vector3.new(-800, 16, -592);
        L.stream(l, 5);
        local j = workspace:Raycast(Vector3.new(l.X, 300, l.Z), Vector3.new(0, -600, 0), Yh);
        if j then
            l = j.Position + Vector3.new(0, 3, 0);
        end;
        if ((c.Position - l)).Magnitude < 20 then
            return true;
        end;
        local i = os.clock();
        if ((c.Position - l)).Magnitude > 350 and (L.BoatWarp ~= false and (L.respawnAt and (tostring(r("Boats") or "") ~= "" and r("Thief") ~= true))) then
            L.respawnAt(CFrame.new(-539, 0, -563), function()
                return CFrame.new(l);
            end, 20);
        else
            Gh(l, 120);
        end;
        c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        local M = c and ((c.Position - l)).Magnitude or 999;
        L.tripLog(string.format("parkApproach %.1fs d=%.0f warp=%s", os.clock() - i, M, tostring(L._warpWhy)));
        return M < 25;
    end;
    L.parkTicket = function()
        if L.parkLeft() > 90 then
            return true;
        end;
        if not L._parkForce and ((L.ParkTicket == false or jg() < ((tonumber(((Sh.Park or {})).Price) or 3000)))) then
            return false;
        end;
        local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not c then
            return false;
        end;
        if not L.parkApproach() then
            L.tripLog("parkTicket approach fail");
            return false;
        end;
        c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
        local l, j = nil, 1000000000;
        for i, M in ipairs((game:GetService("CollectionService")):GetTagged("ParkTicket")) do
            local o = M:IsA("ProximityPrompt") and M.Parent;
            o = o and ((o:IsA("Attachment") and o.WorldPosition or (o:IsA("BasePart") and o.Position)));
            if o and ((o - c.Position)).Magnitude < j then
                l, j = M, ((o - c.Position)).Magnitude;
            end;
        end;
        if not l then
            L.tripLog("parkTicket no prompt");
            return false;
        end;
        local i = l.Parent:IsA("Attachment") and l.Parent.WorldPosition or l.Parent.Position;
        if j > l.MaxActivationDistance - 2 then
            Gh(i, 30);
        end;
        local M = u.Character:FindFirstChildOfClass("Humanoid");
        local o = os.clock();
        while ((c.Position - i)).Magnitude > math.min(5, l.MaxActivationDistance - 2) and os.clock() - o < 4 do
            M:MoveTo(i);
            task.wait(0.2);
        end;
        if fireproximityprompt then
            RH_P(4503, fireproximityprompt, l);
        end;
        o = os.clock();
        repeat
            task.wait(0.2);
        until L.parkLeft() > 90 or os.clock() - o > 5;
        L.tripLog(string.format("parkTicket d=%.1f left=%.0f", ((c.Position - i)).Magnitude, L.parkLeft()));
        return L.parkLeft() > 90;
    end;
    local function M2(c, l, j)
        if qh then
            return false;
        end;
        if L.StayPut and c ~= "หนีการไล่จับ" then
            return false;
        end;
        local i = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not i then
            return false;
        end;
        H2 = os.clock();
        if Jh then
            c2[Jh.id] = os.clock();
        end;
        local M = ((L.ZonePick or (L.BestZone and not L.Target))) and (not Vg and ((Pg() or {})).zone) or nil;
        if M then
            l = M;
            if j and j.zone ~= M then
                j = nil;
            end;
        end;
        if ((l == "park" or (j and j.zone == "park"))) and (fh(i.Position) ~= "park" and L.parkLeft() <= 90) then
            qh = true;
            L._busyBy = "parkTicket";
            RH_P(4519, function()
                RH_fire(o, 4519, "reel", 0);
            end);
            local c, l = RH_P(4520, L.parkTicket);
            qh = false;
            i = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or i;
            if not ((c and l)) then
                L.tell("parkTicket", "อุทยานแก่งน้ำใส", "ซื้อตั๋วอุทยานไม่ได้ (เงินไม่พอ 3000 / ปิดซื้อตั๋วเอง / หาด่านไม่เจอ)", true, 60);
                return false;
            end;
        elseif ((l == "park" or (j and j.zone == "park"))) and (fh(i.Position) ~= "park" and ((i.Position - Vector3.new(-800, i.Position.Y, -592))).Magnitude > 350) then
            qh = true;
            L._busyBy = "parkGo";
            RH_P(4524, function()
                RH_fire(o, 4524, "reel", 0);
            end);
            local c, l = false, false;
            if L.BoatWarp ~= false and (L.warpTrip and (tostring(r("Boats") or "") ~= "" and r("Thief") ~= true)) then
                c, l = RH_P(4526, L.warpTrip, Vector3.new(-1160, 0, -770), 40);
            end;
            L.tripLog("parkWarp lake ok=" .. (tostring(c and l) .. (" why=" .. tostring(L._warpWhy))));
            if not ((c and l)) then
                RH_P(4528, L.parkApproach);
            end;
            qh = false;
            i = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or i;
        end;
        local C = (l == "park") and (((L.Target == "kang" or ((L.Targets or {})).kang == true) or L.ZonePick == "park"));
        L._relWhy = tostring(c) .. (" gate=" .. (tostring(L._gate) .. (" zw=" .. (tostring(l) .. (" at=" .. tostring(fh(i.Position)))))));
        if L.BoatFish and (L._boatRelocate and (not L._duskHold and (not L._stealDue and (r("Thief") ~= true and (os.clock() - ((L._boatFailT or -1000000000)) > 300 and L._boatRelocate(l)))))) then
            return true;
        end;
        local A = {};
        for c, M in ipairs(Gg) do
            if type(M) == "table" and (M.x and (M.z and (M.r and (M ~= Jh and (((L.Poach or not eh(M.x, M.z, 0))) and (((not j or M == j)) and (((j or (l and M.zone == l)) or (not l and M.zone == ((Jh and Jh.zone or fh(i.Position)))))))))))) then
                local c = ((Vector3.new(M.x, i.Position.Y, M.z) - i.Position)).Magnitude;
                if c > 30 and (((l or j) or c < L.MoveRange)) then
                    table.insert(A, {
                        sp = M,
                        d = c,
                    });
                end;
            end;
        end;
        if #A == 0 and (not l and (not j and not M)) then
            for c = 1, 2, 1 do
                for l, j in ipairs(Gg) do
                    if type(j) == "table" and (j.x and (j.z and (j.r and (j ~= Jh and ((L.Poach or not eh(j.x, j.z, 0))))))) then
                        local l = ((Vector3.new(j.x, i.Position.Y, j.z) - i.Position)).Magnitude;
                        if l > 30 and ((c == 2 or l < L.MoveRange)) then
                            table.insert(A, {
                                sp = j,
                                d = l,
                            });
                        end;
                    end;
                end;
                if #A > 0 then
                    break;
                end;
            end;
            L._relWide = ((L._relWide or 0)) + 1;
        end;
        local function n(c)
            local l = 0;
            for j, i in ipairs(x) do
                if os.clock() - i.t < 150 and ((Vector3.new(i.p.X - c.x, 0, i.p.Z - c.z))).Magnitude < c.r + 45 then
                    l += (I(i.c) and 5 or 1);
                end;
            end;
            return l;
        end;
        local y = os.clock();
        for c, l in ipairs(A) do
            l.heat = n(l.sp);
            l.rested = y - ((c2[l.sp.id] or -1000000000)) > 200;
        end;
        table.sort(A, function(c, l)
            if c.rested ~= l.rested then
                return c.rested;
            end;
            local j, i = c.d - math.min(c.heat, 6) * 25, l.d - math.min(l.heat, 6) * 25;
            if C then
                j = (j - ((c.sp.kind == "deep" and 2000 or 0))) - ((c.sp.share or 1)) * 300;
                i = (i - ((l.sp.kind == "deep" and 2000 or 0))) - ((l.sp.share or 1)) * 300;
            end;
            if j ~= i then
                return j < i;
            end;
            local M, o = c2[c.sp.id] or -1000000000, c2[l.sp.id] or -1000000000;
            if M ~= o then
                return M < o;
            end;
            return c.d < l.d;
        end);
        for l, j in ipairs(A) do
            if l > 8 then
                break;
            end;
            if j.d > 250 then
                L.stream(Vector3.new(j.sp.x, 5, j.sp.z), 5);
            end;
            local M, C = l2(j.sp);
            if M and Eh(i.Position, M) then
                qh = true;
                L._busyBy = "L1788";
                RH_P(4583, function()
                    RH_fire(o, 4583, "reel", 0);
                end);
                if d() ~= "idle" then
                    RH_fire(o, 4584, "cancel");
                    task.wait(0.8);
                end;
                local l = Gh(M, 90);
                if i and (u.Character and not i:IsDescendantOf(u.Character)) then
                    i = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or i;
                end;
                if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                    hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
                end;
                if l then
                    i.CFrame = CFrame.lookAt(i.Position, Vector3.new(C.X, i.Position.Y, C.Z));
                    Jh = j.sp;
                    bh = C;
                    H2, Rh, j2 = os.clock(), 0, 0;
                    RH_P(4592, function()
                        local c = u.Character;
                        local l = c and ((c:FindFirstChildOfClass("Tool") or u.Backpack:FindFirstChild("คันเบ็ด")));
                        if l and l.Parent ~= c then
                            c.Humanoid:EquipTool(l);
                        end;
                    end);
                    Y = {};
                    q:Notify("ย้ายจุดตก", string.format("%s -> %s (%dm)", c or "", tostring(j.sp.id), math.floor(j.d)), 5, B.Good);
                else
                    c2[j.sp.id] = os.clock() + 600;
                end;
                qh = false;
                return l;
            end;
        end;
        L._relNone = ((L._relNone or 0)) + 1;
        L.tell("relNone", "ย้ายจุดตก", "ไม่เจอจุดใหม่ที่เดินไปได้ (" .. (#A .. " จุดลองแล้ว)"), true, 60);
        return false;
    end;
    RH_P(4610, function()
        (getgenv()).RH_relocate = M2;
        (getgenv()).RH_spot = function()
            return Jh and (tostring(Jh.zone) .. (":" .. tostring(Jh.id)));
        end;
    end);
    local o2, C2, u2, A2, L2 = "", 0, 0, 0, 0;
    local n2 = {};
    local B2, y2, T2, R2 = 2, false, 0, 0;
    local w2, b2, J2 = -999, nil, 0;
    RH_P(4616, function()
        (getgenv()).RH_dbg = function()
            return string.format("busy=%s trip=%s empty=%d castAge=%.0f moveAge=%.0f userAge=%.0f errFail=%s", tostring(qh), tostring(rh), jh, os.clock() - C2, os.clock() - H2, os.clock() - w2, ((function()
                local c = {};
                for l, j in pairs(kh) do
                    c[#c + 1] = l .. ("@" .. math.floor(os.clock() - j));
                end;
                return table.concat(c, ",");
            end))());
        end;
    end);
    local function Y2(c, l)
        qh = true;
        L._busyBy = "L1823";
        z(0);
        t(0);
        if d() ~= "idle" then
            RH_fire(o, 4621, "cancel");
        end;
        local j = b2;
        if j and (((j.Y - l.Position.Y > 7.5 or (Vector3.new(j.X - l.Position.X, 0, j.Z - l.Position.Z)).Magnitude > 60) or ((L._climbFail or 0)) >= 2)) then
            j = nil;
        end;
        for c = 8, 80, 8 do
            if j then
                break;
            end;
            for i = 0, 15, 1 do
                local M = ((((((i + ((L._climbFail or 0)) * 5)) % 16)) / 16) * math.pi) * 2;
                local o = workspace:Raycast(Vector3.new(l.Position.X + math.cos(M) * c, l.Position.Y + 6, l.Position.Z + math.sin(M) * c), Vector3.new(0, -20, 0), p2);
                if o and (o.Material ~= Enum.Material.Water and (o.Instance.CanCollide and o.Position.Y - l.Position.Y < 7)) then
                    j = o.Position + Vector3.new(0, 3, 0);
                    break;
                end;
            end;
        end;
        if ((L._climbFail or 0)) >= 2 then
            s("ตกน้ำ", "หาทางขึ้นฝั่ง (เส้นทาง)", B.Bad);
            local i = Gh(Vector3.new(-18, 6, 10), 60);
            if l and (u.Character and not l:IsDescendantOf(u.Character)) then
                l = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or l;
            end;
            if c and (u.Character and not c:IsDescendantOf(u.Character)) then
                c = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or c;
            end;
            L.tripLog(string.format("climbOut via walkTo ok=%s at %d,%.0f,%d", tostring(i), l.Position.X, l.Position.Y, l.Position.Z));
            j = nil;
        end;
        if j then
            s("ตกน้ำ", "กำลังขึ้นฝั่ง", B.Bad);
            local i = os.clock();
            while n and (os.clock() - i < 8 and ((((l.Position - j)).Magnitude > 4 or c:GetState() == Enum.HumanoidStateType.Swimming))) do
                c:MoveTo(j);
                c.Jump = true;
                local M = j - l.Position;
                if os.clock() - i > 2 then
                    l.CFrame += ((M.Magnitude > 0.1 and M.Unit * math.min(8, M.Magnitude) or Vector3.zero)) + Vector3.new(0, 2, 0);
                end;
                task.wait(0.25);
            end;
        end;
        if c:GetState() == Enum.HumanoidStateType.Swimming then
            L._climbFail = ((L._climbFail or 0)) + 1;
        else
            L._climbFail = 0;
        end;
        task.wait(0.5);
        qh = false;
    end;
    local I2 = {};
    for c, l in ipairs(Sh.Bosses or {}) do
        if type(l) == "table" and l.Id then
            I2[l.Id] = l;
        end;
    end;
    local function x2()
        local c = workspace:GetAttribute("BossMap");
        if type(c) ~= "string" or c == "" then
            return nil;
        end;
        local l;
        for c, j in ipairs(string.split(c, ";")) do
            local i, M, o, C, u, A = j:match("^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)");
            o, C, u, A = tonumber(o), tonumber(C), tonumber(u), tonumber(A);
            if i and (o and (C and not ((A and A < os.time())))) then
                local c = {
                    id = i,
                    zone = M,
                    x = o,
                    z = C,
                    r = u or 30,
                    till = A,
                    cfg = I2[i],
                };
                if (Bg())[M] then
                    return c;
                end;
                l = l or c;
            end;
        end;
        return l;
    end;
    L.bossKit = function(c)
        local function l(c, H)
            for c, p in ipairs(c or {}) do
                if p == H then
                    return c;
                end;
            end;
            return 0;
        end;
        local function j(c, j, i, M, o)
            local C, u, A = l(i, M), nil, nil;
            for l, i in ipairs(i or {}) do
                local M = ((Sh[j] or {}))[i];
                if type(M) == "table" and (l >= C and o(M)) then
                    local l, j = xg(c, i), tonumber(M.Price) or 0;
                    if l or j <= eg() then
                        local c = ((l and 1000000000 or 0)) - j;
                        if not A or c > A then
                            u, A = i, c;
                        end;
                    end;
                end;
            end;
            return u;
        end;
        local i = j("rod", "Rods", Sh.RodOrder, c.MinRod, function(c)
            return c.Type == "cast";
        end);
        if not i then
            return nil, "ต้องคัน " .. (ug("item.rod." .. tostring(c.MinRod), tostring(c.MinRod)) .. " ขึ้นไป (ไม่มี/เงินไม่พอ)");
        end;
        local M, o;
        if c.MinReel then
            M = j("reel", "Reels", Sh.ReelOrder, c.MinReel, function()
                return true;
            end);
            if not M then
                return nil, "ต้องรอก " .. (tostring(c.MinReel) .. " ขึ้นไป (เงินไม่พอ)");
            end;
        end;
        if c.MinLine then
            o = j("line", "Lines", Sh.LineOrder, c.MinLine, function()
                return true;
            end);
            if not o then
                return nil, "ต้องสาย " .. (tostring(c.MinLine) .. " ขึ้นไป (เงินไม่พอ)");
            end;
        end;
        return {
            rod = i,
            reel = M,
            line = o,
        };
    end;
    local function e2(c)
        local l = c.cfg;
        if not l then
            return false, "ไม่รู้จักบอสนี้";
        end;
        if not (Bg())[c.zone] then
            return false, "โซนยังไม่ปลดล็อก";
        end;
        local j, i = L.bossKit(l);
        if not j then
            return false, i;
        end;
        local M, o = nil, 0;
        for c, l in pairs(l.Bait or {}) do
            local j = bg(c);
            local i = f[c] or {};
            if ((tonumber(l) or 0)) > o and (((wg("cast", c) or (i.Live and (not i.LiveFrog and not i.Event)))) and ((Zh(c) > 0 or (j and j <= eg())))) then
                M, o = c, tonumber(l);
            end;
        end;
        if not M then
            return false, "ไม่มีเหยื่อที่บอสกิน (และซื้อไม่ได้)";
        end;
        return true, "พร้อม", M, j;
    end;
    L.bossUp = function()
        local c = x2();
        return c ~= nil and (e2(c)) == true;
    end;
    local W2 = -999;
    local function U2()
        if (L.StayPut or not L.BossHunt) or os.clock() - W2 < 60 then
            return false;
        end;
        local c = (game:GetService("Lighting")).ClockTime;
        if L.BossNoNight and ((c >= 19 or c < 5.5)) then
            return false;
        end;
        local l = x2();
        if not l then
            L._bossReady = nil;
            if Vg then
                Vg = nil;
                mg = nil;
            end;
            return false;
        end;
        local j, i, M, C = e2(l);
        L._bossReady = j or nil;
        if not j then
            return false;
        end;
        if Vg and Vg.id == l.id then
            return false;
        end;
        W2 = os.clock();
        Vg = {
            id = l.id,
            zone = l.zone,
            bait = M,
            kit = C,
        };
        mg = nil;
        q:Notify("ล่าบอส", string.format("ไป %s ที่ %s ใช้เหยื่อ %s", l.id, ng[l.zone] or l.zone, Lg(M)), 6, B.AccentHi);
        if Zh(M) <= 0 then
            local c, j, i = bg(M);
            if j and (j ~= "dig" and i) then
                qh = true;
                L._busyBy = "L1946";
                z(0);
                if d() ~= "idle" then
                    RH_fire(o, 4744, "cancel");
                    task.wait(0.8);
                end;
                s("ล่าบอส", "ซื้อเหยื่อบอส " .. Lg(M));
                if L.stallGo(j) then
                    L.shopAsk(j, i);
                end;
                qh = false;
            end;
            L.tripLog(string.format("boss %s bait %s owned=%d", l.id, tostring(M), Zh(M)));
            if Zh(M) <= 0 then
                Qh("boss", "ซื้อเหยื่อบอส " .. (tostring(M) .. " ไม่ได้"));
                Vg = nil;
                mg = nil;
                return false;
            end;
        end;
        if C and (C.rod and (e and (e.rod ~= C.rod and not ((L.bagSlot and L.bagSlot("rod", C.rod)))))) then
            s("ล่าบอส", "เปลี่ยนคันบอส " .. (ug("item.rod." .. C.rod, C.rod) .. " ก่อนไป"));
            local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            qh = true;
            L._busyBy = "bossRod";
            z(0);
            if d() ~= "idle" then
                RH_fire(o, 4758, "cancel");
                task.wait(0.8);
            end;
            if c and L.stallGo("tackle") then
                RH_P(4759, L.bagRemember);
                L.shopAsk("tackle", "rod:" .. C.rod);
                local c = os.clock();
                while e and (e.rod ~= C.rod and os.clock() - c < 3) do
                    task.wait(0.1);
                end;
            end;
            qh = false;
            L.tripLog(string.format("boss %s rod first -> now=%s", l.id, tostring(e and e.rod)));
        end;
        local A = ((L._bossJump and (os.clock() - L._bossJump.t < 400 and ((Vector3.new(L._bossJump.pos.X - l.x, 0, L._bossJump.pos.Z - l.z))).Magnitude <= l.r))) and L._bossJump.pos or Vector3.new(l.x, 0, l.z);
        L.stream(Vector3.new(A.X, 5, A.Z), 6);
        local n, y = l2({
            id = "boss",
            x = A.X,
            z = A.Z,
            r = 60,
        });
        if not n then
            n, y = l2({
                id = "boss",
                x = A.X,
                z = A.Z,
                r = 120,
            });
        end;
        if not n then
            n, y = l2({
                id = "boss",
                x = A.X,
                z = A.Z,
                r = math.max(l.r or 240, 170),
            });
        end;
        local T = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        L._bossWhy = n and "walk" or "no bank near " .. (math.floor(A.X) .. ("," .. math.floor(A.Z)));
        if n and T then
            qh = true;
            L._busyBy = "L1968";
            z(0);
            if d() ~= "idle" then
                RH_fire(o, 4778, "cancel");
                task.wait(0.8);
            end;
            local c = Gh(n, 150);
            qh = false;
            L._bossWhy = c and "at ring" or "walk failed";
            if c then
                bh = y;
                Jh = {
                    id = "boss",
                    zone = l.zone,
                    x = A.X,
                    z = A.Z,
                    r = 60,
                };
                return true;
            end;
        end;
        if L.BoatFish and (L._sail and tostring(u:GetAttribute("Boats") or "") ~= "") then
            qh = true;
            L._busyBy = "L1977";
            z(0);
            if d() ~= "idle" then
                RH_fire(o, 4787, "cancel");
                task.wait(0.8);
            end;
            local c, j = L._sail(Vector3.new(A.X, 0, A.Z));
            qh = false;
            L._bossWhy = "boat " .. tostring(j);
            if c then
                Jh = {
                    id = "boss",
                    zone = l.zone,
                    x = A.X,
                    z = A.Z,
                    r = 60,
                };
                bh = L._boatLook();
                return true;
            end;
        end;
        Qh("boss", "เดินไปวงบอสไม่ได้ (" .. (tostring(L._bossWhy) .. ")"));
        Vg = nil;
        return false;
    end;
    RH_P(4797, function()
        (getgenv()).RH_boss = function()
            local c = {};
            for l, j in ipairs(string.split(tostring(workspace:GetAttribute("BossMap") or ""), ";")) do
                local i = j:match("^([^,]*)");
                local M = I2[i or ""];
                if M then
                    local l, j = L.bossKit(M);
                    c[#c + 1] = string.format("%s zone=%s unlocked=%s kit=%s", i, tostring(M.Zone), tostring((Bg())[M.Zone] == true), l and (l.rod .. ("/" .. (tostring(l.reel) .. ("/" .. tostring(l.line))))) or j);
                end;
            end;
            local l = x2();
            if l then
                local j, i, M = e2(l);
                c[#c + 1] = string.format("pick=%s ready=%s why=%s bait=%s hunting=%s", l.id, tostring(j), tostring(i), tostring(M), tostring(Vg and Vg.id));
            end;
            c[#c + 1] = "rods=" .. (((function()
                local c = {};
                for H in pairs(e and e.rods or {}) do
                    c[#c + 1] = H;
                end;
                return table.concat(c, ",");
            end))() .. (" rod=" .. (tostring(e and e.rod) .. (" baits=" .. ((function()
                local c = {};
                for l, j in pairs(e and e.baits or {}) do
                    c[#c + 1] = l .. (":" .. tostring(j));
                end;
                return table.concat(c, ",");
            end))()))));
            return table.concat(c, " | ");
        end;
    end);
    local X2 = -999;
    Mh = function()
        if (((not L.Guard or os.clock() - X2 < 30) or L._botSteal) or L._stealLoop) or r("Thief") == true then
            return;
        end;
        X2 = os.clock();
        q:Notify("กันขโมย", "มีคนงัดตู้ปลาที่บ้าน! กำลังกลับบ้าน", 10, B.Bad);
        RH_spawn(4816, function()
            local c = workspace:FindFirstChild("Town") and (workspace.Town:FindFirstChild("Plots") and workspace.Town.Plots:FindFirstChild("Plot" .. tostring(r("Plot"))));
            if not c or qh then
                return;
            end;
            qh = true;
            L._busyBy = "L2011";
            s("กันขโมย", "สัญญาณดัง กลับบ้าน");
            if d() ~= "idle" and d() ~= "fight" then
                RH_fire(o, 4821, "cancel");
            end;
            Gh((c:GetPivot()).Position, 90);
            if hrp and (u.Character and not hrp:IsDescendantOf(u.Character)) then
                hrp = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or hrp;
            end;
            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
            end;
            task.wait(20);
            qh = false;
        end);
    end;
    local g2 = (u:GetAttributeChangedSignal("Alarm")):Connect(RH_C(4828, function()
        if r("Alarm") == true then
            Mh();
        end;
    end));
    S:Add(function()
        g2:Disconnect();
    end);
    RH_P(4830, function()
        (getgenv()).RH_dry = function()
            return b2;
        end;
    end);
    local m2 = os.clock();
    dh = RH_F(4834, function(c)
        local l = L.BuyItem;
        RH_P(4837, function()
            local c, j, i = bg((Pg()).bait);
            if j == "tackle" and i then
                l = i;
            end;
        end);
        local j = l:match(":(.+)$");
        local i = {
            sell = ((L.AutoSell or L.ResetSell)) and (((ag() or L._bossStore)) and (os.clock() - Fg > 20 and not zh("sell"))),
            up = ((L.AutoUp or L.tearSwap())) and (os.clock() - hg > 60 and (fg() ~= nil and not zh("up"))),
            buy = L.AutoBuy and (e and (j and (Zh(j) < L.BuyMin and (jg() > 1000 and not zh("buy"))))),
            dig = L.AutoDig and (e and ((Pg()).bait == "worm" and (Zh("worm") < 25 and (os.clock() - pg > 50 and not zh("dig"))))),
        };
        i.quest = L.AutoQuest and (((gg("pond") or gg("feed"))) and os.clock() - Ng > 240);
        if L.StayPut then
            i.up, i.quest = false, false;
            i.buy = i.buy and Zh(j) <= 0;
            i.dig = i.dig and Zh("worm") <= 0;
        end;
        if not (((((i.sell or i.up) or i.buy) or i.dig) or i.quest)) then
            return false;
        end;
        if L._duskHold then
            return false;
        end;
        if i.sell then
            L._bossStore = nil;
        end;
        local M = (((i.sell or i.quest) or (i.buy and Zh(j) <= 0)) or (i.dig and Zh("worm") < 3)) or (i.up and ((L.tearSwap() or L.rodWrong())));
        if not M and os.clock() - m2 < 300 then
            return false;
        end;
        m2 = os.clock();
        local o = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
        if not o then
            return false;
        end;
        local C = false;
        RH_P(4861, function()
            local c = u.Character.Humanoid.SeatPart;
            C = c ~= nil and (c:IsDescendantOf(workspace.Boats) and c.Parent:GetAttribute("Owner") == u.UserId);
        end);
        if C and i.sell then
            RH_P(4863, function()
                local c = nil;
                for l, j in ipairs(workspace:GetDescendants()) do
                    if j:IsA("ProximityPrompt") and j:GetAttribute("Shop") == "sell" then
                        local l = cg(j);
                        if l and ((not c or ((l - o.Position)).Magnitude < c)) then
                            c = ((l - o.Position)).Magnitude;
                        end;
                    end;
                end;
                if c and c < 300 then
                    C = false;
                    L._sellWalk = os.clock();
                end;
            end);
        end;
        if C then
            if not ((i.sell and L._boatSell)) then
                return false;
            end;
            i.up, i.buy, i.dig, i.quest = false, false, false, false;
        end;
        if qh then
            L.tripLog("errand skipped: busy (care/other trip running)");
            return false;
        end;
        qh, rh = true, true;
        z(0);
        t(0);
        RH_P(4877, function()
            u.Character.Humanoid:UnequipTools();
        end);
        local A, n = RH_P(4878, function()
            local c = i.sell and (not C and L._stressNow);
            if i.sell and (L.FullTrip and (not C and L.careNow)) then
                s("ออโต้", "ถังเต็ม: กลับบ้านดูแลตู้ก่อนขาย");
                local c = RH_P(4883, L.careNow, true);
                qh, rh = true, true;
                L.tripLog("fulltrip care " .. tostring(c));
            end;
            if i.sell and (((L.HomeStore or c)) and not C) then
                s("ออโต้", "เก็บปลาดีเข้าตู้บ้าน");
                tg();
            end;
            if c and (L.AutoSafe and L.toSafe) then
                s("ออโต้", "ปลาเก็บใกล้เครียด เข้าตู้เซฟ");
                RH_P(4885, L.toSafe, zg);
            end;
            if c then
                task.wait(1);
                for c, l in ipairs(ch and ch.fish or {}) do
                    if zg(l) then
                        L._stressNoPlace = L._stressNoPlace or {};
                        L._stressNoPlace[l.uid] = true;
                    end;
                end;
            end;
            if i.sell then
                if C then
                    s("ออโต้", "ขับเรือเข้าท่าไปขายปลา");
                    L._boatSell();
                else
                    s("ออโต้", "เดินไปขายปลา");
                    L._mustLand = true;
                    RH_P(4889, Dg);
                    L._mustLand = false;
                end;
            end;
            if i.sell and (not C and (L.AutoCare and eg() >= 300)) then
                RH_P(4893, function()
                    local c, l = ((tonumber(r("Food")) or 0)) <= 0, ((tonumber(r("Meds")) or 0)) <= 0;
                    if c or l then
                        s("ออโต้", "ซื้ออาหาร/ยาปลาตุนไว้ (ป้าบัว)");
                        if L.stallGo("tanks") then
                            if c then
                                L.shopAsk("tanks", "food:pellet");
                            end;
                            if l then
                                L.shopAsk("tanks", "food:meds");
                            end;
                            L.tripLog(string.format("stock food=%s meds=%s", tostring(r("Food")), tostring(r("Meds"))));
                        end;
                    end;
                end);
            end;
            if ((L.AutoUp or L.tearSwap())) and (not zh("up") and fg()) then
                s("ออโต้", L.AutoUp and "ซื้อ/ตีบวกอุปกรณ์" or "สลับคัน (กันปลาเล็กปากฉีก)");
                dg();
            end;
            if i.buy then
                s("ออโต้", "ซื้อเหยื่อ");
                lg(l, 1);
            end;
            if i.dig then
                s("ออโต้", "ขุดไส้เดือน");
                Og();
            end;
            if i.quest then
                Eg();
            end;
        end);
        rh = false;
        if not qh then
            L.tripLog("errand: busy was cleared inside the trip -> re-claim");
            qh = true;
            L._busyBy = "L2096";
        end;
        if not A then
            Qh("errand", "งานย่อยพัง: " .. tostring(n));
        end;
        if C and L._boatBack then
            s("ออโต้", "ขับเรือกลับจุดตกปลา");
            RH_P(4914, L._boatBack);
            qh = false;
            return true;
        end;
        s("ออโต้", "เดินกลับจุดตกปลา");
        L.tripLog(string.format("errand back home=%d,%d busy=%s", c.X, c.Z, tostring(qh)));
        if not L.travel(c) then
            L.tripLog("errand back FAIL -> relocate");
            Qh("home", "เดินกลับจุดเดิมไม่ถึง จะหาจุดใหม่");
            qh = false;
            M2("กลับจุดเดิมไม่ได้");
        end;
        qh = false;
        return true;
    end);
    RH_P(4921, function()
        (getgenv()).RH_err = function(c)
            return dh(c);
        end;
        (getgenv()).RH_up = function()
            return fg();
        end;
        (getgenv()).RH_bk = function()
            return ch;
        end;
        (getgenv()).RH_sell = Dg;
    end);
    L.Trace = false;
    RH_P(4923, function()
        (getgenv()).RH_S = L;
        (getgenv()).RH_status = function()
            return q.Status;
        end;
    end);
    RH_spawn(4924, function()
        while n do
            local c, l = RH_P(4925, function()
                while n do
                    (getgenv()).RH_loopT = os.clock();
                    local c = tonumber(r("JailUntil"));
                    local l = r("Wanted");
                    if L.Auto and (c and c > workspace:GetServerTimeNow()) then
                        s("ติดคุก", string.format("ออกได้ในอีก %d วิ (ตกในนาชาวบ้าน/โดนจับ) · รอออกเอง", math.ceil(c - workspace:GetServerTimeNow())), B.Bad);
                        z(0);
                        t(0);
                        task.wait(1);
                        continue;
                    end;
                    if L.Auto and (not qh and (((l == "villager" or l == "police") or l == "wanted"))) then
                        L._gate = "wanted";
                        s("โดนไล่จับ!", "เก็บสายแล้ววิ่งหนีออกจากนา", B.Bad);
                        z(0);
                        t(0);
                        if d() ~= "idle" and d() ~= "fight" then
                            RH_fire(o, 4937, "cancel");
                        end;
                        if d() ~= "fight" then
                            q:Notify("หนีตำรวจ", "โดนไล่จับ (" .. (tostring(l) .. ") กำลังหนีไปจุดอื่น"), 6, B.Bad);
                            H2 = -999;
                            M2("หนีการไล่จับ");
                        end;
                        task.wait(0.5);
                        continue;
                    end;
                    if L._stealDue and not qh then
                        L._gate = "stealDue";
                        task.wait(0.3);
                        continue;
                    end;
                    if L._duskHold and not qh then
                        L._gate = "duskHome";
                        task.wait(0.3);
                        continue;
                    end;
                    if (((L.Auto and not L.AutoNet) or (L.AutoNet and L._netRod))) and not qh then
                        local c = d();
                        local l = u.Character;
                        local j = l and l:FindFirstChild("HumanoidRootPart");
                        local M = os.clock();
                        if c ~= o2 then
                            if c == "strike" then
                                L2 = M;
                            elseif c == "lure" then
                                u2 = M;
                                L._lpD, L._lpT, L._badCast = nil, M, nil;
                            end;
                            o2 = c;
                        end;
                        local C = l and l:FindFirstChildOfClass("Humanoid");
                        if C and j then
                            if C:GetState() == Enum.HumanoidStateType.Swimming then
                                L._gate = "swim";
                                Y2(C, j);
                                continue;
                            end;
                            if C.FloorMaterial ~= Enum.Material.Air and C.FloorMaterial ~= Enum.Material.Water then
                                b2 = j.Position;
                            end;
                            if L.userMove() then
                                w2 = M;
                            end;
                            if ((M - w2 < 0.5 or M - ((L._driveT or -999)) < 3)) and (c ~= "strike" and (c ~= "fight" and c ~= "landing")) then
                                z(0);
                                t(0);
                                L._gate = "userMove";
                                task.wait(0.1);
                                continue;
                            end;
                        end;
                        if c == "idle" then
                            if not L.Auto then
                                z(0);
                                t(0);
                                task.wait(0.2);
                                continue;
                            end;
                            z(0);
                            t(0);
                            F = nil;
                            L._gate = "castWait";
                            if j and M - C2 > 2.5 then
                                local c = l:FindFirstChildOfClass("Tool") or u.Backpack:FindFirstChild("คันเบ็ด");
                                if L.Equip and (c and c.Parent ~= l) then
                                    l.Humanoid:EquipTool(c);
                                    task.wait(0.3);
                                end;
                                L._gate = "boss";
                                if U2() then
                                    task.wait(0.3);
                                    continue;
                                end;
                                L._gate = "errand";
                                if dh(b2 or j.Position) then
                                    task.wait(0.3);
                                    continue;
                                end;
                                do
                                    local c = (getgenv()).RH_homePond and (getgenv()).RH_homePond();
                                    local l = (game:GetService("Lighting")).ClockTime;
                                    local i = l >= 19 or l < 5.5;
                                    if c and (not L._duskHold and (Vector3.new(j.Position.X - c.X, 0, j.Position.Z - c.Z)).Magnitude < 40) then
                                        if i and L.AutoDefend then
                                            L._gate = "nightGuard";
                                            task.wait(0.5);
                                            continue;
                                        end;
                                        if not i and (not ((L.HomeDusk and l >= 17)) and (L.AutoMove and (not L.StayPut and (not Vg and os.clock() - H2 > 15)))) then
                                            L._gate = "leavePond";
                                            M2("ออกจากบ่อบ้าน ไปตกจุดอื่น");
                                            task.wait(0.3);
                                            continue;
                                        end;
                                    end;
                                end;
                                L._gate = "plan";
                                local C = Pg();
                                local A = L.BoatFish and (((u.Character and u.Character:FindFirstChildOfClass("Humanoid") or {})).SeatPart ~= nil);
                                local n = not L.BoatFish and (((u.Character and u.Character:FindFirstChildOfClass("Humanoid") or {})).SeatPart ~= nil);
                                local y = (A and os.clock() - H2 < 75) or n;
                                if A and (L._boatChase and (not L.StayPut and (not Vg and os.clock() - ((L._chaseT or 0)) > 10))) then
                                    local c, l = vh();
                                    if L._boatChase(Y, math.clamp(((c + l)) / 2, 15, 40), function()
                                        L._chaseT = os.clock();
                                        L._chasing = true;
                                        qh = true;
                                        L._busyBy = "L2188";
                                        z(0);
                                        if d() ~= "idle" then
                                            RH_fire(o, 5007, "cancel");
                                            task.wait(0.8);
                                        end;
                                    end) then
                                        H2, jh, wh = os.clock(), 0, os.clock();
                                    end;
                                    if L._chasing then
                                        L._chasing = nil;
                                        qh = false;
                                    end;
                                end;
                                if L.AutoMove and (not L.StayPut and (not Vg and (not n and (C.zone and (C.zone ~= (((Jh and (Jh.zone and (((A or (Vector3.new(Jh.x - j.Position.X, 0, Jh.z - j.Position.Z)).Magnitude < ((Jh.r or 20)) + 80)) and Jh.zone))) or fh(j.Position))) and (not zh("zone") and os.clock() - H2 > ((L.Target and 20 or 600)))))))) then
                                    L._gate = "zone";
                                    if not M2("ไปโซน " .. ((ng[C.zone] or C.zone)), C.zone) then
                                        Qh("zone", "ไปโซน " .. (((ng[C.zone] or C.zone)) .. " ไม่ได้ (ไม่มีทางเดิน) ตกโซนนี้ไปก่อน"));
                                        kh.zone = os.clock() + 480;
                                    end;
                                    task.wait(0.3);
                                    continue;
                                end;
                                if L.AutoMove and (not L.StayPut and (jh >= 5 and not y)) then
                                    jh = 0;
                                    L._gate = "empty2";
                                    if L.BoatFish and not A then
                                        M2("เหวี่ยง 5 ครั้งไม่มีปลา ขับเรือไปจุดอื่น", not Vg and C.zone or nil);
                                    elseif not i2() then
                                        M2("เหวี่ยง 5 ครั้งไม่มีปลา ย้ายจุด", not Vg and C.zone or nil);
                                    end;
                                    task.wait(0.3);
                                    continue;
                                end;
                                for c, l in ipairs({
                                    "rod",
                                    "reel",
                                    "line",
                                    "rig",
                                    "hook",
                                    "leader",
                                }) do
                                    local j = C[l];
                                    if j and (xg(l, j) and (Ig(l) ~= j and os.clock() - ((n2[l] or 0)) > 6)) then
                                        n2[l] = os.clock();
                                        local c = l == "rod" and (e and (e.rod ~= j and L.bagSlot("rod", j)));
                                        if l == "rod" and (not c and L.rodWrong()) then
                                            local l = Sh.Rods or {};
                                            local i = e.bag;
                                            for M = 1, (type(i) == "table" and tonumber(i.n)) or 0, 1 do
                                                local o = type(i.sets) == "table" and ((i.sets[M] or i.sets[tostring(M)]));
                                                if type(o) == "table" and (o.rod and (((l[o.rod] or {})).Type == ((l[j] or {})).Type and (((not o.reel or o.reel == e.reel)) and ((not o.line or o.line == e.line))))) then
                                                    c = M;
                                                    break;
                                                end;
                                            end;
                                        end;
                                        if l == "reel" and (e and (C.rod and e.rod ~= C.rod)) then
                                            c = nil;
                                            continue;
                                        end;
                                        if c then
                                            L.bagCall("use", c);
                                        else
                                            RH_fire(o, 5037, "gear", l .. (":" .. j));
                                        end;
                                        task.wait(0.3);
                                    end;
                                end;
                                if not L.StayPut and (L.FishPerSpot > 0 and W.fish - J2 >= L.FishPerSpot) then
                                    L._gate = "perSpot";
                                    J2 = W.fish;
                                    M2("ได้ปลาครบ " .. (L.FishPerSpot .. " ตัว"));
                                    wh = os.clock();
                                    task.wait(0.3);
                                    continue;
                                end;
                                if L.AutoMove and (not L.StayPut and (L.Target and (os.clock() - H2 > 25 and not zh("chase")))) then
                                    local c = false;
                                    local l, i, o = 0, 0, 0;
                                    for C, u in ipairs(x) do
                                        if I(u.c) and M - u.t < 40 then
                                            if ((Vector3.new(u.p.X - j.Position.X, 0, u.p.Z - j.Position.Z))).Magnitude < 70 then
                                                c = true;
                                            end;
                                            l, i, o = l + u.p.X, i + u.p.Z, o + 1;
                                        end;
                                    end;
                                    if o >= 2 and not c then
                                        l, i = l / o, i / o;
                                        local c, M;
                                        for j, o in ipairs(Gg) do
                                            if type(o) == "table" and (o.x and (o ~= Jh and not eh(o.x, o.z, 0))) then
                                                local j = ((Vector3.new(o.x - l, 0, o.z - i))).Magnitude;
                                                if j < o.r + 45 and ((not M or j < M)) then
                                                    c, M = o, j;
                                                end;
                                            end;
                                        end;
                                        local C = c and ((Vector3.new(c.x - j.Position.X, 0, c.z - j.Position.Z))).Magnitude / math.max(12, L.WalkSpeed) or 1000000000;
                                        if c and C < 30 then
                                            s("ไล่ปลาเป้าหมาย", string.format("โผล่ %d ตัวที่โน่น ถึงใน ~%d วิ", o, C));
                                            L._gate = "chase";
                                            if not M2("ไล่ปลาเป้าหมาย", nil, c) then
                                                kh.chase = os.clock();
                                            end;
                                            task.wait(0.3);
                                            continue;
                                        end;
                                    end;
                                end;
                                if L.AutoMove and (not L.StayPut and (not ((y and Rh <= H2)) and (os.clock() - H2 > ((Rh > H2 and 8 or 30)) and ((Rh > H2 or (L.NoRiseMove > 0 and (jh >= 3 and M - math.max(wh, H2) > L.NoRiseMove))))))) then
                                    L._gate = Rh > H2 and "tired" or "noRise";
                                    if i2() then
                                        wh = os.clock();
                                        task.wait(0.3);
                                        continue;
                                    end;
                                    M2(Rh > H2 and "จุดนี้ปลาระวังเหยื่อ" or "ไม่มีปลาโผล่");
                                    wh = os.clock();
                                    task.wait(0.3);
                                    continue;
                                end;
                                local T = e and e.baits or {};
                                local R = C.bait;
                                if e and Zh(R) <= 0 then
                                    R = nil;
                                    for c, l in pairs(T) do
                                        if ((tonumber(l) or 0)) > 0 and wg(C.style, c) then
                                            R = c;
                                            break;
                                        end;
                                    end;
                                end;
                                if not R then
                                    if L.AutoUp and not zh("up") then
                                        hg = -999;
                                        pg = -999;
                                        dh(b2 or j.Position);
                                        task.wait(0.5);
                                        continue;
                                    end;
                                    L._gate = "noBait";
                                    s("รอเหยื่อ", "ไม่มีเหยื่อสำหรับ" .. (((og[C.style] or "")) .. " · เปิดซื้ออัตโนมัติหรือซื้อเอง"), B.Bad);
                                    task.wait(2);
                                    continue;
                                end;
                                if L.ManualBait and R ~= L.ManualBait then
                                    L.tell("baitSwap", "ใช้เหยื่ออื่นแทน", "ใช้ " .. (Lg(R) .. (" เพราะ " .. (Lg(L.ManualBait) .. (": " .. ((L.baitWhy(L.ManualBait) or "ยังไม่พร้อม")))))), true, 120);
                                end;
                                Th = R;
                                if L.RiseChase ~= false and (L.AutoMove and (not L.StayPut and (not Vg and (not n and os.clock() - ((L._rcT or 0)) > 5)))) then
                                    local c, l = RH_P(5089, L.riseChase, j);
                                    if c and l then
                                        task.wait(0.2);
                                        continue;
                                    end;
                                end;
                                local b, J, U = Ph(j);
                                if not b then
                                    L._gate = "noWater";
                                    if L.StayPut then
                                        L.tell("stayDry", "ยืนตกตำแหน่งเดิม", "จุดนี้ไม่มีน้ำในระยะเหวี่ยง ไปยืนริมน้ำเอง (เปิดยืนตกที่เดิมอยู่ บอทจะไม่เดินไปที่อื่น)", true, 30);
                                        task.wait(2);
                                        continue;
                                    end;
                                    if not i2() then
                                        M2("ไม่มีน้ำในระยะเหวี่ยง");
                                    end;
                                    task.wait(0.5);
                                    continue;
                                end;
                                if not ((l:FindFirstChildOfClass("Humanoid") or {})).SeatPart and (not L.StayPut and (((os.clock() - ((L._edgeGoT or 0)) > 15 or not L._edgeGoP) or ((j.Position - L._edgeGoP)).Magnitude > 6))) then
                                    local c = (Vector3.new(b.X, 0, b.Z)).Unit;
                                    local i = 99;
                                    for l = 0, 30, 1 do
                                        if L.wetLow(j.Position.X + c.X * l, j.Position.Z + c.Z * l) then
                                            i = l;
                                            break;
                                        end;
                                    end;
                                    if i > 5 and i < 30 then
                                        local M = l:FindFirstChildOfClass("Humanoid");
                                        local o = j.Position - Vector3.new(0, j.Size.Y / 2 + ((M and M.HipHeight or 2)), 0);
                                        local C = L.toEdge(o, c);
                                        if os.clock() - ((L._farWaterT or -99)) < 20 and (Vector3.new(C.X - j.Position.X, 0, C.Z - j.Position.Z)).Magnitude <= 2 then
                                            C = o + c * ((i - 3));
                                        end;
                                        L._edgeGoT = os.clock();
                                        L._edgeLast = string.format("fw=%d slide=%.1f at %d,%d", i, L._edgeSlide or -1, j.Position.X, j.Position.Z);
                                        if ((Vector3.new(C.X - j.Position.X, 0, C.Z - j.Position.Z))).Magnitude > 2 then
                                            L._edgeGoN = ((L._edgeGoN or 0)) + 1;
                                            L._gate = "toBank";
                                            local c = l:FindFirstChildOfClass("Humanoid");
                                            c:MoveTo(C + Vector3.new(0, 3, 0));
                                            local i = os.clock();
                                            repeat
                                                task.wait(0.1);
                                            until (Vector3.new(C.X - j.Position.X, 0, C.Z - j.Position.Z)).Magnitude < 2 or os.clock() - i > 4;
                                            c:MoveTo(j.Position);
                                            L._edgeGoP = j.Position;
                                            task.wait(0.2);
                                            continue;
                                        end;
                                    end;
                                end;
                                if U and (L.WaitRise and (C.style == "cast" and ((M - C2 < 6 and M - w > 1.5)))) then
                                    L._gate = "waitRise";
                                    task.wait(0.2);
                                    continue;
                                end;
                                local X, g = Vh(J);
                                if not ((l:FindFirstChildOfClass("Humanoid") or {})).SeatPart then
                                    j.CFrame = CFrame.lookAt(j.Position, j.Position + Vector3.new(b.X, 0, b.Z));
                                end;
                                L._faceErr = math.deg(math.acos(math.clamp(j.CFrame.LookVector:Dot((Vector3.new(b.X, 0, b.Z)).Unit), -1, 1)));
                                RH_fire(i, 5132, X, b, R, g, false);
                                L._gate = "cast";
                                L._castT = os.time();
                                RH_P(5133, function()
                                    (getgenv()).RH_lastCast = string.format("pw=%.2f %s blind=%s dir=%.2f,%.2f spots=%d aimD=%.0f run=%s", X, tostring(g), tostring(U), b.X, b.Z, #Y, L._aimPt and ((Vector3.new(L._aimPt.X - j.Position.X, 0, L._aimPt.Z - j.Position.Z))).Magnitude or -1, U and tostring(L._aimRun) or "cue");
                                end);
                                C2 = M;
                                jh += 1;
                                ih = false;
                                W.casts += 1;
                            end;
                        elseif c == "lure" then
                            L._gate = "lure";
                            if L.Poach and (typeof(T.lp) == "Vector3" and (eh(T.lp.X, T.lp.Z, 0) and not L.poachSafe(T.lp.X, T.lp.Z))) then
                                L._gate = "poachAbort";
                                L._poachN = ((L._poachN or 0)) + 1;
                                z(0);
                                t(0);
                                RH_fire(o, 5143, "cancel");
                                C2 = M - 2;
                                task.wait(0.5);
                                continue;
                            end;
                            local c = Pg();
                            local i = M < nh + 3 or ((tonumber(T.fo) or 0)) > 0.05;
                            if not i and (M - u2 > 10 and (L.RiseChase ~= false and (L.AutoMove and (not L.StayPut and (not Vg and os.clock() - ((L._rcT or 0)) > 5))))) then
                                local c, l = RH_P(5148, L.riseChase, j);
                                if c and l then
                                    C2 = M - 2;
                                    task.wait(0.2);
                                    continue;
                                end;
                            end;
                            if c.style == "bottom" or c.style == "pole" then
                                if c.style == "bottom" and (not ih and M - u2 > 1.5) then
                                    ih = true;
                                    RH_fire(o, 5152, "plant");
                                end;
                                z(0);
                                t(0);
                                if not i and M - u2 > ((c.style == "bottom" and ((L.BottomWait or 45)) or (L.PoleWait or 30))) then
                                    RH_fire(o, 5154, "cancel");
                                    C2 = M - 2;
                                end;
                                task.wait(0.2);
                                continue;
                            elseif c.style == "jig" then
                                local c = ((((((Sh.Rods or {}))[e and e.rod] or {})).Beat or {
                                    1.2,
                                }))[1] or 1.2;
                                local l = ((((M - u2)) % c)) / c;
                                if l < 0.12 and M - A2 > c * 0.6 then
                                    RH_fire(o, 5160, "jerk");
                                    A2 = M;
                                end;
                                z(0.15);
                                if not i and M - u2 > ((L.JigWait or 25)) then
                                    local c = ((typeof(T.lp) == "Vector3" and j)) and (Vector3.new(T.lp.X - j.Position.X, 0, T.lp.Z - j.Position.Z)).Magnitude or 99;
                                    z(0.7);
                                    if c < 14 or M - u2 > 60 then
                                        L._cancelDist = c;
                                        z(0);
                                        RH_fire(o, 5165, "cancel");
                                        C2 = M - 2;
                                    end;
                                end;
                                task.wait(0.05);
                                continue;
                            end;
                            local C = T.lp;
                            if typeof(C) == "Vector3" and (j and (not ((l:FindFirstChildOfClass("Humanoid") or {})).SeatPart and not L.userMove())) then
                                local c = Vector3.new(C.X - j.Position.X, 0, C.Z - j.Position.Z);
                                if c.Magnitude > 3 and j.CFrame.LookVector:Dot(c.Unit) < 0.85 then
                                    j.CFrame = CFrame.lookAt(j.Position, j.Position + c);
                                end;
                            end;
                            local u = ((typeof(C) == "Vector3" and j)) and ((Vector3.new(C.X, 0, C.Z) - Vector3.new(j.Position.X, 0, j.Position.Z))).Magnitude or 99;
                            local A = tonumber(T.sp);
                            if M < Ah then
                                z(0.6);
                                if M - Lh > 0.5 then
                                    Lh = M;
                                    t(Q >= 0 and -1 or 1);
                                end;
                                task.wait(0.1);
                                continue;
                            end;
                            local n = M < nh + 3 or ((tonumber(T.fo) or 0)) > 0.05;
                            if M < nh then
                                z(0);
                                t(0);
                                task.wait(0.1);
                                continue;
                            end;
                            if not n and (A and (M - u2 > 2 and (A < 0.2 and (typeof(C) == "Vector3" and not L._badCast)))) then
                                L._badCast = true;
                                Ch[#Ch + 1] = {
                                    p = C,
                                    t = M,
                                };
                            end;
                            local B = ((f[Th] or {})).Bait;
                            if u < ((L._lpD or 1000000000)) - 2 then
                                L._lpD, L._lpT = u, M;
                            end;
                            if not n and (((u < 14 and M - u2 > 5) or (M - L._lpT > 30 and M - u2 > ((B and 75 or 30))))) then
                                L._cancelDist = u;
                                z(0);
                                t(0);
                                RH_fire(o, 5195, "cancel");
                                C2 = M - 2;
                                task.wait(0.5);
                            elseif not n and (((B and M - u2 > ((L.BaitWait or 40))) or (not B and M - L._lpT > 12))) then
                                t(0);
                                z(0.7);
                            elseif L.CueSteer ~= false and (not n and (not ((f[Th] or {})).Bait and (typeof(C) == "Vector3" and (j and ((function()
                                    local c = Vector3.new(j.Position.X, 0, j.Position.Z);
                                    local l = Vector3.new(C.X, 0, C.Z);
                                    local i, o;
                                    for j, C in ipairs(Y) do
                                        if M - C.t < 18 then
                                            local j = Vector3.new(C.p.X, 0, C.p.Z);
                                            local M = ((j - l)).Magnitude;
                                            if M > 7 and (M < 60 and (((j - c)).Magnitude < ((l - c)).Magnitude + 10 and ((not o or M < o)))) then
                                                i, o = j, M;
                                            end;
                                        end;
                                    end;
                                    L._cueAim = i and {
                                        c = i,
                                        l = l,
                                        me = c,
                                    } or nil;
                                    return i ~= nil;
                                end))())))) then
                                local c = L._cueAim;
                                local l = ((c.l - c.me)).Magnitude > 0.5 and ((c.l - c.me)).Unit or Vector3.new(0, 0, 1);
                                local j = ((c.c - c.l)):Dot(Vector3.new(-l.Z, 0, l.X));
                                local i = L._cs or {
                                    sign = 1,
                                    t0 = 0,
                                };
                                L._cs = i;
                                if i.c ~= c.c then
                                    i.c, i.lat0, i.t0 = c.c, math.abs(j), M;
                                end;
                                if M - i.t0 > 0.8 then
                                    if math.abs(j) > 2.5 and math.abs(j) > i.lat0 - 0.4 then
                                        i.sign = -i.sign;
                                        i.flips = ((i.flips or 0)) + 1;
                                    end;
                                    i.lat0, i.t0 = math.abs(j), M;
                                end;
                                i.steers = ((i.steers or 0)) + 1;
                                z(0.5);
                                t(math.abs(j) < 2.5 and 0 or (j > 0 and i.sign or -i.sign));
                            else
                                local c = f[Th] or {};
                                local l = M - A2;
                                local j = c.Band;
                                local i = j and ((j[1] + j[2])) / 2 or 0.7;
                                if M < nh then
                                    z(0);
                                    t(0);
                                elseif c.Bait then
                                    t(0);
                                    z(0);
                                elseif c.Bite == "jerk" then
                                    if l > math.min(B2, math.max(0.9, L.JerkGap * 1.2)) then
                                        RH_fire(o, 5237, "jerk");
                                        A2 = M;
                                        B2 = math.max(0.9, L.JerkGap * ((0.8 + math.random() * 0.4)));
                                    end;
                                    z(l > 1.2 and 0.2 or 0);
                                elseif c.Bite == "stop" then
                                    local c = l % ((L.JerkGap + 1.4));
                                    z(c < L.JerkGap and math.min(1, i * ((L.RetrieveMul or 1))) or 0);
                                elseif c.Bite == "pause" then
                                    if l > B2 then
                                        RH_fire(o, 5243, "jerk");
                                        A2 = M;
                                        B2 = 1.2 + math.random();
                                    end;
                                    z(0);
                                elseif c.ZigzagMult and not L.ZigOff then
                                    z(i);
                                    if l > ((L.ZigGap or 0.5)) then
                                        A2 = M;
                                        t(Q > 0 and -1 or 1);
                                    end;
                                else
                                    z(i);
                                    if l > math.min(B2, L.JerkGap) then
                                        A2 = M;
                                        B2 = math.max(0.9, L.JerkGap);
                                        t(Q >= 0 and -0.5 or 0.5);
                                    end;
                                end;
                            end;
                        elseif c == "strike" then
                            L._gate = "strike";
                            local c = f[Th] or {};
                            local l = c.HookWindow or {
                                0.3,
                                1.1,
                            };
                            z(0);
                            if not yh and M - L2 > l[2] - 0.1 then
                                yh = true;
                                RH_fire(o, 5257, "hookset");
                            end;
                        elseif c == "fight" then
                            L._gate = "fight";
                            if L.Poach and (typeof(T.lp) == "Vector3" and eh(T.lp.X, T.lp.Z, 0)) then
                                local c = workspace:FindFirstChild("PoachNpcs");
                                local l = false;
                                for c, i in ipairs(c and c:GetChildren() or {}) do
                                    if ((tonumber(i:GetAttribute("Notice")) or 0)) > 0 and (((i:GetPivot()).Position - j.Position)).Magnitude < 300 then
                                        l = true;
                                    end;
                                end;
                                if l then
                                    L._gate = "poachDrop";
                                    L._poachN = ((L._poachN or 0)) + 1;
                                    z(0);
                                    t(0);
                                    RH_fire(o, 5262, "cancel");
                                    task.wait(0.5);
                                    continue;
                                end;
                            end;
                            local c, l, i = tonumber(T.te) or 0, tonumber(T.ps) or 1, tonumber(T.ld) or 0;
                            local C = L.Steer and ((i > 0 and -1 or (i < 0 and 1 or 0))) or 0;
                            if l < ((L.RestAt or 25)) / 100 or T.ex then
                                y2 = true;
                            elseif l > 0.65 then
                                y2 = false;
                            end;
                            if c > 0.12 or k > 0 then
                                T2 = M;
                            end;
                            if L.Steer and (F and T.sn ~= false) then
                                z(0);
                                t(F);
                            elseif E and L.FastTug then
                                t(0);
                                z(0);
                                for c = 1, 4, 1 do
                                    RH_fire(o, 5271, "pull", true);
                                    task.wait(0.083);
                                end;
                            elseif E then
                                t(0);
                                z(0);
                                RH_fire(o, 5273, "pull", true);
                                task.wait(0.15);
                            elseif L.Counter and (D and M < D.till) then
                                local l, j = D.counter, D.side;
                                if l == "lean" or l == "feint" then
                                    t(-j);
                                    z(0.3);
                                elseif l == "steer" then
                                    t(j);
                                    z(0.3);
                                elseif l == "dip" then
                                    z(0);
                                    if not D.done and M >= D.at then
                                        D.done = true;
                                        RH_fire(o, 5278, "jerk");
                                    end;
                                elseif l == "release" then
                                    z(0);
                                elseif l == "pump" then
                                    z((M % 1) < 0.5 and ((c < L.MaxTen and 0.7 or 0)) or 0);
                                elseif l == "steady" then
                                    z(0.3);
                                else
                                    z(c < 0.6 and 0.2 or 0);
                                end;
                            elseif ((T.bu or T.sw) or M < G) or c > L.MaxTen + 0.12 then
                                t(T.bu and C or 0);
                                z(0);
                            elseif T.gu then
                                t(0);
                                z(c < 0.85 and 1 or 0.3);
                            elseif y2 and M - T2 < 1.4 then
                                t(C);
                                z(0);
                            else
                                D = nil;
                                t(C);
                                z(c < L.MaxTen - 0.05 and 1 or (c < L.MaxTen + 0.08 and 0.5 or 0));
                            end;
                            if c > 0.9 and not (E) then
                                z(0);
                            end;
                            if L.Trace and M - R2 > 0.5 then
                                R2 = M;
                                print(string.format("[RH] te=%.2f ps=%.2f fs=%.2f ld=%s bu=%s sw=%s ex=%s gu=%s reel=%.2f st=%.2f", c, l, tonumber(T.fs) or -1, tostring(T.ld), tostring(T.bu), tostring(T.sw), tostring(T.ex), tostring(T.gu), k, Q));
                            end;
                        elseif c == "landing" then
                            z(0);
                            RH_fire(o, 5300, "land");
                            task.wait(0.3);
                        end;
                        task.wait(0.1);
                    else
                        L._gate = qh and "busy" or (L.AutoNet and "net" or "off");
                        task.wait(0.3);
                    end;
                end;
            end);
            if not c then
                (getgenv()).RH_loopErr = tostring(l);
                RH_P(5306, function()
                    local c = os.date("%H:%M:%S ") .. (tostring(l) .. string.char(10));
                    if isfile("rh_looperr.txt") then
                        appendfile("rh_looperr.txt", c);
                    else
                        writefile("rh_looperr.txt", c);
                    end;
                end);
                qh = false;
                task.wait(1);
            end;
        end;
    end);
    RH_spawn(5311, function()
        while n do
            task.wait(0.05);
            RH_P(5314, function()
                local c = u.Character;
                local l = c and c:FindFirstChildOfClass("Humanoid");
                local j = l and l.SeatPart;
                if ((not j or j.Name ~= "DriverSeat") or L._sailing) or not j:IsDescendantOf(workspace:FindFirstChild("Boats") or game) then
                    return;
                end;
                if j.Parent:GetAttribute("Owner") ~= u.UserId or not L.userMove() then
                    return;
                end;
                local i = d();
                if (i == "strike" or i == "fight") or i == "landing" then
                    return;
                end;
                L._driveT = os.clock();
                if c:FindFirstChildOfClass("Tool") then
                    if i ~= "idle" then
                        z(0);
                        RH_fire(o, 5324, "cancel");
                    end;
                    l:UnequipTools();
                end;
            end);
        end;
    end);
    ((function()
        local function c(c)
            RH_P(5331, function()
                local l = os.date("%H:%M:%S ") .. (c .. string.char(10));
                if isfile("rh_wd.txt") then
                    appendfile("rh_wd.txt", l);
                else
                    writefile("rh_wd.txt", l);
                end;
            end);
        end;
        local l = {
            "Auto",
            "AutoCare",
            "AutoSell",
            "StressSell",
            "AutoSteal",
            "AutoTankSteal",
            "AutoDefend",
            "AutoBail",
            "AutoKeeper",
            "AutoRejoin",
            "AutoUp",
            "FullTrip",
            "PondGuard",
            "BossHunt",
            "AutoSafe",
            "HomeStore",
            "HomeAlert",
            "ServerMode",
            "AutoServer",
            "HomeDusk",
            "BoatFish",
            "StealStars",
            "StealPick",
            "Blink",
            "BoatZone",
            "BossNoNight",
            "KeepSpecies",
            "Targets",
            "Target",
        };
        local j = "rh_resume_" .. (u.UserId .. ".json");
        L._saveResume = function()
            RH_P(5336, function()
                local c = {
                    at = os.time(),
                };
                for H, p in ipairs(l) do
                    c[p] = L[p];
                end;
                writefile(j, (game:GetService("HttpService")):JSONEncode(c));
            end);
        end;
        RH_delay(5338, 6, function()
            RH_P(5339, function()
                if not ((isfile and isfile(j))) then
                    return;
                end;
                local i = (game:GetService("HttpService")):JSONDecode(readfile(j));
                RH_P(5342, delfile, j);
                if type(i) ~= "table" or os.time() - ((tonumber(i.at) or 0)) > 600 then
                    return;
                end;
                local M = {};
                for c, l in ipairs(l) do
                    if i[l] ~= nil then
                        local c = q._tg and q._tg["RH_" .. l];
                        if c and type(i[l]) == "boolean" then
                            RH_P(5349, function()
                                c:Set(i[l]);
                            end);
                        end;
                        L[l] = i[l];
                        if i[l] == true then
                            M[#M + 1] = l;
                        end;
                    end;
                end;
                if #M > 0 then
                    q:Notify("กลับมาทำต่อ", "เปิดสวิตช์ตามรอบก่อนรีจอย: " .. table.concat(M, ", "), 8, B.AccentHi);
                end;
                c("resume job=" .. (game.JobId:sub(1, 8) .. (" plot=" .. (tostring(r("Plot")) .. (" auto=" .. tostring(L.Auto))))));
            end);
        end);
        local i = game:GetService("GuiService");
        local M = game:GetService("TeleportService");
        local C = 0;
        local function A(l)
            C += 1;
            c("rejoin #" .. (C .. (" " .. tostring(l))));
            L._saveResume();
            local j = (getgenv()).RH_REEXEC;
            if j == nil and (isfile and isfile("Honymoon Hub_RiverHunter.lua")) then
                j = "repeat task.wait() until game:IsLoaded() and game:GetService(\"Players\").LocalPlayer; loadstring(readfile(\"Honymoon Hub_RiverHunter.lua\"))()";
            end;
            RH_P(5367, function()
                local c = queue_on_teleport or (syn and syn.queue_on_teleport);
                if c and (not (getgenv()).RH_QUEUED and (type(j) == "string" and #j > 0)) then
                    c(j);
                    (getgenv()).RH_QUEUED = true;
                end;
            end);
            local i;
            i = M.TeleportInitFailed:Connect(RH_C(5369, function(l, j)
                if l == u then
                    i:Disconnect();
                    c("tp fail " .. (tostring(j) .. " -> any server"));
                    RH_P(5369, function()
                        M:Teleport(game.PlaceId, u);
                    end);
                end;
            end));
            if C <= 2 then
                RH_P(5370, function()
                    M:TeleportToPlaceInstance(game.PlaceId, game.JobId, u);
                end);
            else
                RH_P(5371, function()
                    M:Teleport(game.PlaceId, u);
                end);
            end;
        end;
        A = RH_F(5361, A);
        L._rejoin = A;
        RH_P(5374, function()
            (getgenv()).RH_rejoin = A;
        end);
        S:Add(i.ErrorMessageChanged:Connect(RH_C(5375, function(c)
            if not ((L.AutoRejoin ~= false and L.Auto)) or tostring(c) == "" then
                return;
            end;
            RH_spawn(5377, function()
                for l = 1, 8, 1 do
                    task.wait(C == 0 and 3 or 20);
                    if i:GetErrorMessage() == "" then
                        return;
                    end;
                    A(c);
                end;
            end);
        end)));
        RH_spawn(5380, function()
            local l, j, i = nil, -1, os.clock();
            while n do
                task.wait(5);
                if qh then
                    l = l or os.clock();
                else
                    l = nil;
                end;
                local M = (game:GetService("Lighting")).ClockTime;
                if M ~= j then
                    j, i = M, os.clock();
                elseif L.Auto and (L.AutoRejoin ~= false and os.clock() - i > 90) then
                    c("frozen: ClockTime " .. (tostring(M) .. " for 90 s"));
                    i = os.clock() + 60;
                    L._rejoin("server frozen");
                end;
                local C = os.clock() - (((getgenv()).RH_loopT or os.clock()));
                if L.Auto and (((l and os.clock() - l > ((tonumber(L.WdBusy) or 420))) or (C > 60 and (not qh and not rh)))) then
                    local j = q.Status or {};
                    c(string.format("WD busy=%s for %.0fs loop=%.0fs status=%s/%s phase=%s", tostring(qh), l and os.clock() - l or 0, C, tostring(j.title), tostring(j.detail), d()));
                    L._wdTrips = ((L._wdTrips or 0)) + 1;
                    qh, rh, l = false, false, nil;
                    z(0);
                    t(0);
                    if d() == "lure" then
                        RH_fire(o, 5398, "cancel");
                    end;
                end;
            end;
        end);
    end))();
    g.addEn({
        ["ปลาที่จะวาปไปจับ"] = "Fish to warp to",
        ["วาปไปจับปลาที่เลือก"] = "Warp & catch the chosen fish",
        ["ล่าปลาสวยงามให้ครบทุกชนิด (เก็บเข้าตู้บ้าน)"] = "Hunt every ornamental fish (keep at home)",
        ["เดินไปเหวี่ยงจุดปลาโผล่ (ที่ ESP แสดง)"] = "Walk to cast at surfacing fish (ESP)",
        ["วาปกลับบ้าน"] = "Warp home",
        ["วาปไปร้านขายปลา"] = "Warp to the fish shop",
        ["เปิด / ปิด"] = "On / off",
        ["ปลา"] = "Fish",
        ["ร้านค้า / ยานพาหนะ"] = "Shops / rides",
        ["ผู้เล่น"] = "Players",
        ["ตอนขโมยปลา"] = "While stealing",
        ["ตำแหน่งบ้านเรา (รูปโปรไฟล์ + ระยะ)"] = "Our home (profile picture + distance)",
        ["เจ้าของบ้านที่กำลังขโมย"] = "Owner of the home being robbed",
        ["ปลาแพงสุดที่ขโมยได้ (ราคา + ระยะ)"] = "Priciest fish to steal (price + distance)",
        ["เปิดการมองเห็นทั้งหมด (สวิตช์หลัก)"] = "Show everything (master switch)",
        ["ขนาดตัวหนังสือ %"] = "Text size %",
        ["ค่าคันเบ็ด (ปรับแล้วมีผลทันที)"] = "Rod values (applied at once)",
        ["กระตุกเหยื่อทุกกี่วินาที"] = "Twitch every (seconds)",
        ["ความเร็วดึงเหยื่อ % (เหยื่อแบบดึงแล้วหยุด)"] = "Retrieve speed % (stop-and-go lures)",
        ["แรงส่ายเหยื่อ %"] = "Lure sway %",
        ["จังหวะวัดเบ็ด (% ของช่วงที่เกมรับ)"] = "Hook timing (% of the game's window)",
        ["สู้ปลา: ดึงจนสายตึงถึงกี่ %"] = "Fight: reel up to tension %",
        ["สู้ปลา: พักเมื่อแรงเหลือ %"] = "Fight: rest at stamina %",
        ["เหยื่อสด: รอปลากินกี่วินาที"] = "Live bait: wait for a bite (s)",
        ["คันไม้ไผ่: รอปลากินกี่วินาที"] = "Bamboo pole: wait for a bite (s)",
        ["ตกหน้าดิน: รอปลากินกี่วินาที"] = "Bottom: wait for a bite (s)",
        ["ตกจิ๊ก: รอปลากินกี่วินาที"] = "Jig: wait for a bite (s)",
        ["วาปด่วน (ใช้เรือ)"] = "Quick warp (boat)",
        ["หลัก"] = "Main",
        ["เก็บ/ขาย"] = "Storage / Sell",
        ["บ้าน"] = "Home base",
        ["ESP บ้านเรา (รูปโปรไฟล์ + ระยะ)"] = "Home ESP (avatar + distance)",
        ["ออโต้ตกปลา"] = "Auto fish",
        ["ยืนตกตำแหน่งเดิม ไม่ย้ายที่"] = "Stay put (never change spot)",
        ["สไตล์การตก"] = "Fishing style",
        ["ทำภารกิจอัตโนมัติ (เริ่มต้น + รายวัน)"] = "Auto quests (starter + daily)",
        ["ไปโซนที่ได้เงินดีสุดเอง (เมื่อไม่ได้เลือกปลา)"] = "Go to the best-paying zone (no target fish)",
        ["ข้อความจากเกม"] = "Game messages",
        ["ระบบเลือกเหยื่อให้เอง"] = "Bait picked automatically",
        ["เลือกเหยื่อ (แตะการ์ด = บังคับใช้)"] = "Choose bait (tap a card = force it)",
        ["ปิด"] = "✕ Close",
        ["ให้ระบบเลือกเอง"] = "Pick automatically",
        ["เปลี่ยนเหยื่อ"] = "Change bait",
        ["ซื้อ/ใส่/ตีบวกอุปกรณ์ + เติมเหยื่ออัตโนมัติ"] = "Auto buy / equip / upgrade gear + bait",
        ["เงินสำรองที่ห้ามใช้"] = "Money to keep",
        ["ไปซื้อ/อัพเดี๋ยวนี้"] = "Buy / upgrade now",
        ["ถังเต็มแล้วเดินไปขายเอง"] = "Walk to sell when the bucket is full",
        ["ขายเฉพาะปลาที่ราคาต่ำกว่า (บาท, 0 = ขายทุกตัว)"] = "Sell only fish cheaper than (0 = all)",
        ["เก็บปลาดีเข้าตู้ที่บ้าน (ไม่ขาย)"] = "Keep good fish in home tanks",
        ["เติมตู้ที่ว่างด้วยปลาที่จับได้ (เล็กลงตู้เล็ก ใหญ่ลงตู้ใหญ่)"] = "Fill empty tanks with caught fish",
        ["นับปลา 4 ดาวขึ้นไปเป็นปลาดี"] = "4 stars and up count as good",
        ["นับปลาเป้าหมายเป็นปลาดี"] = "Target fish count as good",
        ["ปลอดภัย"] = "Never sell special colours / favourites",
        ["ปลาแรร์ล่าสุด"] = "Latest rare fish",
        ["สมุดบันทึก (เซสชันนี้)"] = "Log (this session)",
        ["บอส"] = "Boss",
        ["ล่าบอสอัตโนมัติ (เมื่ออุปกรณ์พร้อม) ได้บอสแล้วเอาไปเก็บทันที"] = "Auto boss hunt (when gear is ready)",
        ["ไม่ล่าบอสตอนกลางคืน (ปิด = ล่าตลอด)"] = "No boss hunt at night (off = always)",
        ["ตกในเขตห้าม แบบหลบเจ้าของ (โดนเห็นแล้วหนี)"] = "Fish in no-fishing water (hide from guards)",
        ["แจ้งเตือนบอส/ประกาศ"] = "Boss / announcement alerts",
        ["มีคนงัดตู้ (สัญญาณดัง): หยุดงานแล้วเดินกลับบ้าน + ซื้อกุญแจตู้"] = "Tank alarm: stop and walk home + buy tank locks",
        ["แจ้งเตือนเหตุการณ์บ้าน/ตู้ปลา"] = "Home / tank alerts",
        ["ตั้งค่าขั้นสูง"] = "Advanced",
        ["เสริม"] = "Extras",
        ["เรียกเรือ"] = "Call boat",
        ["เก็บเรือ"] = "Put boat away",
        ["ไปที่"] = "Go to",
        ["ไปเลย"] = "Go",
        ["กลับบ้านตอนนี้ (เดิน/เรือ เลือกทางเร็วสุด)"] = "Go home now (fastest way)",
        ["วาร์ปเรือไปจุดตก/โซนอื่นทีเดียว (ต้องนั่งเรือ, ห่างครั้งละ 1 นาที)"] = "Warp the boat to a spot / zone (seated, once a minute)",
        ["ขับเรือออกไปตกปลา/ล่าบอสเอง (คลอง+แม่น้ำ, ต้องมีเรือ)"] = "Drive the boat to fish / hunt bosses (needs a boat)",
        ["โซนที่ขับเรือไปตก"] = "Zone to boat to",
        ["เรือที่จะซื้ออัตโนมัติ"] = "Boat to buy",
        ["เก็บเงินแล้วซื้อเรืออัตโนมัติ (กันเงินไม่ให้อัปเกรดใช้)"] = "Save up and buy the boat",
        ["เปิดแผนที่ทั้งหมด (ไม่ต้องสำรวจ)"] = "Reveal the whole map",
        ["เรียกช้างมารับ"] = "Call the elephant",
        ["รับรางวัลสมุดปลาทั้งหมด"] = "Claim all fish book rewards",
        ["ข้ามฉากตอนจับปลา (เร็วขึ้น)"] = "Skip the catch scene",
        ["วิธีเดินทางของบอท (ตกปลาออโต้ + ขโมย)"] = "How the bot travels (fishing + stealing)",
        ["เทเลพอตเป็นช่วงแทนเดิน (ตามทางบกเดิม)"] = "Teleport in steps instead of walking",
        ["ความเร็ววาร์ป (สูงสุด 60)"] = "Warp speed (max 60)",
        ["ตัวละคร (เร็วเกินเซิร์ฟดึงกลับ)"] = "Character (too fast = pulled back)",
        ["ความเร็ววิ่ง (0=ปกติ)"] = "Run speed (0 = normal)",
        ["กันหลุด AFK"] = "Anti AFK",
        ["ลดแลค (ปิดเอฟเฟกต์/เงา, เข้าเกมใหม่เพื่อคืน)"] = "Reduce lag (rejoin to restore)",
        ["ล็อกตัวละครไม่ให้เดินขณะตกปลา"] = "Lock walking while fishing",
        ["หว่านแห + สาวแหอัตโนมัติ (AFK, หยุดตกเบ็ด)"] = "Auto net (AFK, stops rod fishing)",
        ["สแกนหาฝูงปลาตอนนี้"] = "Scan for schools now",
        ["เก็บผลไม้ / เขย่าต้นไม้ + เล่นมินิเกมอัตโนมัติ"] = "Auto fruit / shake trees + minigame",
        ["ฝูงปลา"] = "Schools",
        ["จุดปลาโผล่ (ชื่อปลา/ราคา/เหยื่อ)"] = "Surfacing fish (name / price / bait)",
        ["ปลาบอส (วงจิบน้ำ)"] = "Boss fish",
        ["ร้านค้า / จุดขายปลา"] = "Shops / sell points",
        ["เรือ / มอเตอร์ไซค์"] = "Boats / motorbikes",
        ["ผู้เล่นคนอื่น"] = "Other players",
        ["ระยะแสดงสูงสุด (เมตร)"] = "Max distance (m)",
        ["สแกนหาปลาบอสตอนนี้"] = "Scan for boss fish now",
        ["แรงเหวี่ยงสูงสุด %"] = "Max cast power %",
        ["โปรไฟล์"] = "Profile",
        ["บันทึกการตั้งค่าทั้งหมดลงเครื่อง"] = "Save all settings",
        ["ดูแลตู้ปลาที่บ้าน"] = "Home tank care",
        ["ล้างน้ำ / ให้อาหาร / ให้ยา ตู้ปลาอัตโนมัติ"] = "Auto clean / feed / medicate tanks",
        ["ตกจนถังเต็มค่อยกลับบ้านรอบเดียว (ดูแลตู้ + ใส่ตู้ + ขาย) · ปลาตาย/ป่วย/อดตายกลับทันที"] = "Fish until the bucket is full, then one trip home (sick / dead fish = now)",
        ["จ้างคนดูแลตู้ (ให้อาหารแทน ไม่ต้องเดินกลับบ้าน)"] = "Hire a tank keeper",
        ["บ้าน / รีเบิร์ธ / รถ"] = "House / rebirth / vehicle",
        ["สร้างบ้านชิ้นที่ขาดอัตโนมัติ (เดินไปแป้นที่บ้าน)"] = "Auto build missing house parts",
        ["รีเบิร์ธอัตโนมัติเมื่อพร้อม (เงินทั้งหมดหาย! ปิดไว้เป็นค่าเริ่มต้น เปิดเองเท่านั้น)"] = "Auto rebirth when ready (ALL money is lost! off by default)",
        ["รีเบิร์ธตอนนี้"] = "Rebirth now",
        ["ขี่มอเตอร์ไซค์แทนเดินเมื่อไกล (ต้องมีรถ)"] = "Ride the motorbike for long trips",
        ["ซื้อมอเตอร์ไซค์สปอร์ต (8,000)"] = "Buy sport motorbike (8,000)",
        ["โปรยเหยื่ออ่อยอัตโนมัติ (ปลากินถี่ขึ้น 100 วิ)"] = "Auto chum (more bites for 100 s)",
        ["ซื้อเหยื่ออ่อยเมื่อหมด (900 = 3 กำ)"] = "Buy chum when out (900 = 3)",
        ["ขโมยปลา"] = "Steal fish",
        ["ใครควบคุมการขโมย"] = "Who controls the theft",
        ["ขโมยได้เฉพาะกลางคืน 19:00-05:30 · เจ้าของตีโดน 3 ครั้ง = ติดคุก 60 วิ · ขโมยได้ทุก 60 วิ"] = "Night only 19:00-05:30 - 3 hits by the owner = jail 60 s - once per 60 s",
        ["ขโมยปลาจากบ่อดินคนอื่น อัตโนมัติ (แบกกลับบ่อเรา)"] = "Auto steal from ponds (carry home)",
        ["งัดตู้อัตโนมัติ: คุณเปิดตู้เอง บอทเล่นมินิเกมให้ (ไม่เดินไปเปิดเอง)"] = "Auto tank pick: you open it, bot plays the minigame (never walks)",
        ["เล่นมินิเกมงัดกุญแจให้อัตโนมัติ (กดเองก็ช่วย)"] = "Auto lockpick minigame",
        ["ซื้อชะแลงอัตโนมัติเมื่อหมด (ดีสุดที่เงินพอ)"] = "Auto buy crowbars",
        ["ไปซื้อชะแลงตอนนี้"] = "Buy a crowbar now",
        ["ขโมยตัวไหนก่อน"] = "Steal which first",
        ["แบกของแล้วคนเข้าใกล้: เทเลพอตหลบ 2 ครั้ง x 3 สตั๊ด (พักก่อนใช้ซ้ำ)"] = "Carrying and someone is near: 2 teleports x 3 studs",
        ["ระยะที่เริ่มเทเลพอตหลบ (สตั๊ด)"] = "Dodge distance (studs)",
        ["เทเลพอตต่อก้าว (สตั๊ด, x2 ก้าว)"] = "Teleport step (studs, x2)",
        ["พักก่อนเทเลพอตหลบรอบถัดไป (วินาที)"] = "Dodge cooldown (s)",
        ["กลับบ้านก่อน 19:00 (เริ่ม 18:00 หรือเร็วกว่าถ้าไกล คำนวณเวลาเดินให้ถึงก่อนโจรออก)"] = "Home before 19:00 (from 18:00, earlier if far)",
        ["ขโมยตอนนี้ 1 ครั้ง"] = "Steal once now",
        ["กันขโมยบ่อ/ตู้ + เลือกเซิร์ฟ"] = "Guard ponds / tanks + pick server",
        ["แจ้งเตือนทันทีเมื่อมีคนเข้าเขตบ้าน"] = "Alert when someone enters the home area",
        ["ระยะเขตบ้าน (สตั๊ด)"] = "Home area radius (studs)",
        ["กลางคืน: มีคนหยุดที่บ่อ/ตู้เราเกิน 1.5 วิ -> ย้ายเซิร์ฟ (ไม่กลับเซิร์ฟเดิม)"] = "Night: someone at our tanks over 1.5 s -> hop server",
        ["ระยะจากบ่อ (สตั๊ด)"] = "Distance from the pond (studs)",
        ["ไม่นับเพื่อน"] = "Ignore friends",
        ["หาเซิร์ฟกลางคืน (ย้ายเองจนเจอ สูงสุด 8 ครั้ง)"] = "Find a night server (up to 8 hops)",
        ["ย้ายไปเซิร์ฟแบบไหน"] = "Server type",
        ["ย้ายไปเซิร์ฟตามแบบที่เลือกเอง (ว่างงาน, ห่างกัน 15 นาที)"] = "Auto hop to the chosen type (idle, 15 min apart)",
        ["ก่อนปลาในถังเครียด: ขายตัวธรรมดา / เก็บตัวดีเข้าเซฟ-ตู้"] = "Before bucket fish stress: sell common / store good",
        ["ตู้บ้านเต็ม: สลับเอาตัวถูกออก ใส่ตัวแพงแทน"] = "Home tanks full: swap cheap out, pricey in",
        ["ป้องกันบ้าน / คุก / ตู้เซฟ"] = "Home defence / jail / safe",
        ["กลางคืน: ไล่ตีโจรอัตโนมัติ (ถือไม้ตี เดินเข้าไปตีให้ของหลุด)"] = "Night: chase thieves with the bat",
        ["ระยะไล่ตีโจรบ้านอื่น (สตั๊ด)"] = "Chase range, other homes (studs)",
        ["ไม้ตี: ตีรัวอัตโนมัติ + ขยายระยะ (ถือไม้ตีอยู่ = วาร์ปไปติดตัวแล้วตีรัว)"] = "Bat: auto swing + longer reach",
        ["ระยะตีไกลสุด (สตั๊ด)"] = "Max bat reach (studs)",
        ["ไม้ตี: กดค้าง = ตีรัวเอง (ทุก 0.75 วิ เร็วสุดที่เกมรับ)"] = "Bat: hold = auto swing (0.75 s)",
        ["ติดคุก: ประกันตัวออกทันที (เสีย 5% ของเงิน)"] = "Jail: bail out at once (costs 5%)",
        ["ย้ายปลาแพงเข้าตู้เซฟ (ตู้ไหนก็ไม่รับ / ปลาที่ขโมยมา)"] = "Move pricey fish to the safe",
        ["ราคาขั้นต่ำที่เก็บเข้าเซฟ"] = "Minimum price for the safe",
        ["ระยะหนีตอนแบกของ (สตั๊ด)"] = "Flee distance while carrying (studs)",
        ["ล้างที่เลือกทั้งหมด"] = "Clear selection",
        ["เลือกปลาที่อยากตก"] = "Choose fish to catch",
        ["เลือกปลาที่จะเก็บ"] = "Choose fish to keep",
        ["เลือกชนิดปลาที่จะเก็บเข้าตู้ (ดูรูป)"] = "Choose species for the tanks (pictures)",
        ["เดินไปเก็บปลาที่เลือกเข้าตู้บ้านตอนนี้"] = "Put the chosen fish in the home tanks now",
        ["เลือกปลาในถังที่จะเก็บ"] = "Choose bucket fish to keep",
        ["รีเฟรชถังเรือ"] = "Refresh bucket",
        ["กันขโมยปลา (ขโมยได้เฉพาะกลางคืน 19:00-05:30)"] = "Fish theft guard (thieves work 19:00-05:30)",
        ["ซื้อ+ใส่กุญแจตู้ปลาอัตโนมัติ (ระดับดีสุดที่เงินพอ)"] = "Auto buy + fit tank locks",
        ["ใส่กุญแจที่มีให้ทุกตู้ตอนนี้"] = "Fit owned locks to every tank now",
        ["ทดสอบสัญญาณขโมย (จำลอง: บอทวิ่งกลับบ้าน)"] = "Test the theft alarm (simulated)",
        ["1 ตกปลา"] = "1 Fishing",
        ["เหยื่ออ่อย"] = "Chum",
        ["สถานะ"] = "Status",
        ["5 หว่านแห"] = "5 Net",
        ["ภารกิจ / โซน"] = "Quests / zone",
        ["2 เรือ: เรียก / เดินทาง"] = "2 Boat: call / travel",
        ["เรือ: ออกไปตกปลา (ต้องมีเรือ)"] = "Boat: go fishing (needs a boat)",
        ["เรือ: ซื้อ"] = "Boat: buy",
        ["3 เหยื่อ"] = "3 Bait",
        ["4 เลือกปลา"] = "4 Choose fish",
        ["6 สวน / ผลไม้"] = "6 Garden / fruit",
        ["7 อุปกรณ์ ซื้อ / อัปเกรด"] = "7 Gear: buy / upgrade",
        ["แผนอุปกรณ์ / ที่ใส่อยู่"] = "Gear plan / equipped",
        ["ขาย"] = "Sell",
        ["เก็บเข้าบ้าน (ไม่ขาย)"] = "Keep at home (no sell)",
        ["ถังปลา (แตะการ์ด = เก็บเข้าบ้าน)"] = "Bucket (tap a card = keep)",
        ["บันทึก"] = "Log",
        ["ดูแลตู้"] = "Tank care",
        ["ตู้เซฟ"] = "Safe",
        ["แจ้งเตือนบ้าน"] = "Home alerts",
        ["กุญแจตู้"] = "Tank locks",
        ["ไล่ตีโจร / คุก"] = "Chase thieves / jail",
        ["รีเบิร์ธ"] = "Rebirth",
        ["มอเตอร์ไซค์"] = "Motorbike",
        ["ย้ายเซิร์ฟหนีโจร"] = "Hop away from thieves",
        ["เลือกเซิร์ฟ"] = "Choose server",
        ["ตั้งค่าล่าบอส"] = "Boss hunt",
        ["สถานะบอส"] = "Boss status",
        ["ขโมย"] = "Steal",
        ["ขโมยบ่อดิน"] = "Steal from ponds",
        ["งัดตู้"] = "Break tanks",
        ["ชะแลง"] = "Crowbar",
        ["ต้องมีแหในตัว"] = "Needs a net in your bag",
        ["ยังไม่มี"] = "None yet",
        ["หลบตอนแบกของ"] = "Dodge while carrying",
        ["ขโมยเฉพาะดาว (ไม่ติ๊ก = ทุกระดับ)"] = "Steal only these stars (none = all)",
        ["กลับบ้านก่อนมืด"] = "Home before dark",
        ["อัตโนมัติ"] = "Auto",
        ["ตีเหยื่อปลอม"] = "Lure casting",
        ["คันไม้ไผ่ (ทุ่น)"] = "Bamboo pole (float)",
        ["ตกหน้าดิน"] = "Bottom",
        ["ตกจิ๊ก"] = "Jig",
        ["อิสระ (โซนดีสุด)"] = "Free (best zone)",
        ["คลอง"] = "Canal",
        ["แม่น้ำ"] = "River",
        ["แพงสุด"] = "Priciest",
        ["ใหญ่สุด"] = "Biggest",
        ["คนน้อยสุด (ตกปลา)"] = "Fewest players (fishing)",
        ["คนเยอะสุด (ขโมย+ตกปลา)"] = "Most players (steal + fish)",
        ["บอทควบคุม (เดิน/ขโมย/หนีเอง)"] = "Bot (walk / steal / flee)",
        ["ควบคุมเอง (บอทช่วยมินิเกม + หลบ)"] = "You (bot helps minigame + dodge)",
        ["พร้อมใช้งาน"] = "Ready",
        ESP = "ESP",
    });
    L.ui = {};
    do
        local function c(c, l)
            local g2 = setmetatable({ _tab = c._tab, _name = c._name }, Hz);
            g2:AddSection(l);
            return g2;
        end;
        RH_P(5631, function()
            q:TextTabs();
        end);
        L.ui.main = q:AddTab("หลัก", "", {
            Order = 2,
        });
        local l, j = L.ui.main:Split();
        L.ui.fish, L.ui.zone = c(l, "ตกปลา"), c(l, "ภารกิจ/โซน");
        L.ui.chum, L.ui.status, L.ui.net = c(l, "เหยื่ออ่อย"), c(l, "สถานะ"), c(l, "หว่านแห");
        L.ui.quick = c(j, "วาปด่วน");
        L.ui.boat, L.ui.boatFish, L.ui.boatBuy = c(j, "เรือ"), c(j, "ขับเรือตกปลา"), c(j, "ซื้อเรือ");
        L.ui.bait, L.ui.pick = c(j, "เหยื่อ"), c(j, "เลือกปลา");
        L.ui.farm = c(l, "สวน/ผลไม้");
        L.ui.gear, L.ui.gearInfo = c(j, "อุปกรณ์"), c(j, "อุปกรณ์ที่ใส่");
        l, j = (q:AddTab("เก็บ/ขาย", "", {
            Order = 3,
        })):Split();
        L.ui.sell, L.ui.keep = c(l, "ขาย"), c(l, "เก็บเข้าบ้าน");
        L.ui.safe = c(l, "ตู้เซฟ");
        L.ui.bucket, L.ui.info = c(j, "ถังปลา"), c(j, "บันทึก");
        l, j = (q:AddTab("บ้าน", "", {
            Order = 7,
        })):Split();
        local i, M = (q:AddTab("ESP", "", {
            Order = 8,
        })):Split();
        L.ui.espMain, L.ui.espFish = c(i, "เปิด/ปิด"), c(i, "ปลา");
        L.ui.espPlace, L.ui.espWho = c(M, "ร้านค้า/ยานพาหนะ"), c(M, "ผู้เล่น");
        L.ui.espHome, L.ui.stEsp = c(M, "บ้าน"), c(i, "ตอนขโมย");
        L.ui.espHome:AddToggle({
            Name = "แสดงตำแหน่งบ้านเรา",
            Flag = "RH_EspHome",
            Default = true,
            Callback = RH_F(5655, function(c)
                L.EspHome = c;
            end),
        });
        L.ui.care, L.ui.alert, L.ui.lock, L.ui.defend = c(l, "ดูแลตู้"), c(l, "แจ้งเตือนบ้าน"), c(l, "กุญแจตู้"), c(l, "ไล่โจร/คุก");
        L.ui.house, L.ui.rebirth, L.ui.moto, L.ui.hopGuard, L.ui.hop = c(j, "บ้าน"), c(j, "รีเบิร์ธ"), c(j, "มอเตอร์ไซค์"), c(j, "ย้ายเซิร์ฟ"), c(j, "เลือกเซิร์ฟ");
        L.ui.box = c;
        local o;
        local sheets, refreshing = {}, 0;
        L.ui.close = function()
            o = nil;
            for _, sc in ipairs(sheets) do
                pcall(function() sc.Visible = false end);
            end;
        end;
        L.ui.open = function(c)
            o = c;
            for _, sc in ipairs(sheets) do
                if sc ~= c then pcall(function() sc.Visible = false end); end;
            end;
            pcall(function()
                c.LayoutOrder = -100;
                c.Visible = true;
                q:SelectTab(L.ui.main);
            end);
            task.spawn(function()
                for _, d in ipairs({ 0.05, 0.25 }) do
                    task.wait(d);
                    if o ~= c then return; end;
                    refreshing += 1;
                    pcall(function()
                        local other;
                        for _, t in ipairs(CT) do
                            if t ~= L.ui.main then other = t; break; end;
                        end;
                        if other then
                            RVXui:Select(other._rec);
                            task.wait();
                        end;
                        if o == c then c.Visible = true; end;
                        RVXui:Select(L.ui.main._rec);
                    end);
                    task.delay(0.3, function() refreshing -= 1; end);
                end;
            end);
        end;
        L.ui.main.OnHide = function()
            if refreshing > 0 then return; end;
            L.ui.close();
        end;
        L.ui.sheet = function()
            local tab = L.ui.main._tab;
            local sec = tab:Section("เลือก", "left", "search");
            sec.card.Visible = false;
            table.insert(sheets, sec.card);
            -- rvxui สั่งแสดงทุกการ์ดซ้ำเวลาสลับแท็บ/ค้นหา: บังคับให้การ์ดนี้เปิดเฉพาะตอนที่เราสั่งเปิดจริง
            sec.card:GetPropertyChangedSignal("Visible"):Connect(function()
                if sec.card.Visible and o ~= sec.card then
                    sec.card.Visible = false;
                end;
            end);
            local obj = setmetatable({ _tab = tab, _name = L.ui.main._name, _sec = sec }, Hz);
            return obj, sec.card;
        end;
    end;
    local v2 = L.ui.fish;
    local V2 = v2:AddLabel("แผน: -");
    local P2 = {
        Set = function()

        end,
    };
    v2:AddToggle({
        Name = "ออโต้ตกปลา",
        Flag = "RH_Auto",
        Default = false,
        Callback = RH_F(5678, function(c)
            L.Auto = c;
            if not c then
                z(0);
                t(0);
            end;
            s(c and "กำลังตกปลา" or "พร้อมใช้งาน", c and "ระบบเลือกอุปกรณ์/จุด/เหยื่อเอง" or "", c and B.Good or B.SubText);
        end),
    });
    v2:AddToggle({
        Name = "เดินไปจุดปลาโผล่",
        Desc = "เหวี่ยงที่จุดที่ ESP แสดง",
        Flag = "RH_RiseChase",
        Default = true,
        Callback = RH_F(5683, function(c)
            L.RiseChase = c;
        end),
    });
    v2:AddToggle({
        Name = "คุมเหยื่อเข้าวงขาว",
        Desc = "กด A/D ให้เอง ปลากินง่ายขึ้น",
        Flag = "RH_CueSteer",
        Default = true,
        Callback = RH_F(5684, function(c)
            L.CueSteer = c;
        end),
    });
    v2:AddToggle({
        Name = "ตกที่เดิม",
        Flag = "RH_StayPut",
        Default = false,
        Callback = RH_F(5685, function(c)
            L.StayPut = c;
        end),
    });
    v2:AddToggle({
        Name = "ล็อกตัวขณะตก",
        Flag = "RH_LockWalk",
        Default = true,
        Callback = RH_F(5686, function(c)
            L.LockWalk = c;
        end),
    });
    v2:AddDropdown({
        Name = "สไตล์การตก",
        Flag = "RH_Style",
        Options = ig,
        Default = "อัตโนมัติ",
        Callback = RH_F(5687, function(c)
            L.pickStyle(c);
        end),
    });
    L.ui.zone:AddToggle({
        Name = "ทำภารกิจออโต้",
        Desc = "ภารกิจเริ่มต้น + รายวัน",
        Flag = "RH_AutoQuest",
        Default = true,
        Callback = RH_F(5688, function(c)
            L.AutoQuest = c;
            mg = nil;
        end),
    });
    do
        local c = L.ui.zone:AddLabel("ภารกิจ: -");
        RH_spawn(5690, function()
            while n do
                RH_P(5692, function()
                    RH_fire(o, 5692, "profile");
                end);
                task.wait(1);
                RH_P(5694, function()
                    RH_fire(o, 5694, "daily");
                end);
                for l = 1, 30, 1 do
                    if not n then
                        break;
                    end;
                    local j = Ug();
                    c:Set(j and string.format("ภารกิจ: %s (%d/%d)", j.text, j.n, j.need) or "ภารกิจ: ครบทุกภารกิจแล้ว");
                    task.wait(3);
                end;
            end;
        end);
    end;
    do
        local c = {
            "ดีสุดที่ปลดล็อก (อัตโนมัติ)",
            "คลอง",
            "อ่างเก็บน้ำ",
            "ต้นน้ำ",
            "ป่าชายเลน",
            "แม่น้ำใหญ่",
            "อุทยานแก่งน้ำใส (ปลาก้าง)",
        };
        local l = {
            ["คลอง"] = "canal",
            ["อ่างเก็บน้ำ"] = "reservoir",
            ["ต้นน้ำ"] = "upstream",
            ["ป่าชายเลน"] = "mangrove",
            ["แม่น้ำใหญ่"] = "river",
            ["อุทยานแก่งน้ำใส (ปลาก้าง)"] = "park",
        };
        L.ui.zone:AddDropdown({
            Name = "ล็อกโซนตก",
            Desc = "เลือกแล้วตกแค่โซนนั้น",
            Flag = "RH_ZonePick",
            Options = c,
            Default = c[1],
            Callback = RH_F(5707, function(c)
                L.ZonePick = l[tostring(c)];
                mg = nil;
            end),
        });
    end;
    L.ui.zone:AddToggle({
        Name = "ซื้อตั๋วอุทยานเอง",
        Desc = "3000 เหรียญ/วัน ตอนจะเข้าอุทยาน",
        Flag = "RH_ParkTicket",
        Default = true,
        Callback = RH_F(5709, function(c)
            L.ParkTicket = c;
            mg = nil;
        end),
    });
    L.ui.zone:AddToggle({
        Name = "ไปโซนที่ได้เงินดีสุด",
        Desc = "ใช้เมื่อไม่ได้เลือกปลา",
        Flag = "RH_BestZone",
        Default = true,
        Callback = RH_F(5710, function(c)
            L.BestZone = c;
            mg = nil;
        end),
    });
    local S2 = L.ui.status:AddLabel("-");
    L.ui.status:AddSection("จากเกม");
    local h2 = L.ui.status:AddLabel("-");
    do
        local c = {};
        local l = C.OnClientEvent:Connect(RH_C(5716, function(...)
            for l = 1, select("#", ...), 1 do
                local j = select(l, ...);
                if type(j) == "string" and ((((j:match("^info%.") or j:match("^lose%.")) or j:match("^miss%.")) or j:match("^bottom%."))) then
                    table.insert(c, 1, os.date("%H:%M ") .. ug(j, j));
                    c[6] = nil;
                    h2:Set(table.concat(c, ""));
                    return;
                end;
            end;
        end));
        S:Add(function()
            l:Disconnect();
        end);
    end;
    local f2 = L.ui.bait;
    local s2 = f2:AddLabel("เลือกเหยื่ออัตโนมัติ");
    local Z2 = nil;
    RH_P(5734, function()
        Z2 = require(c.Shared.GearModel);
    end);
    local K2 = {};
    for c, l in pairs(f) do
        if type(l) == "table" and (not l.Event and not l.LiveFrog) then
            table.insert(K2, c);
        end;
    end;
    table.sort(K2, function(c, l)
        local j, i = f[c], f[l];
        if ((j.Natural == true)) ~= ((i.Natural == true)) then
            return not j.Natural;
        end;
        return Lg(c) < Lg(l);
    end);
    local q2 = R(y and 132 or 146);
    local function d2(c, l, j)
        local i = f[l];
        local M = b("TextButton", {
            LayoutOrder = j,
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = B.Panel,
            Parent = c,
        }, {
            J(R(10)),
        });
        local o = b("UIStroke", {
            Color = B.Stroke,
            Thickness = 1.5,
            Parent = M,
        });
        local C = b("ViewportFrame", {
            BackgroundColor3 = B.PanelHi,
            Size = UDim2.new(1, -R(10), 0, q2 - R(56)),
            Position = UDim2.fromOffset(R(5), R(5)),
            Parent = M,
        }, {
            J(R(8)),
        });
        if Z2 then
            RH_spawn(5749, function()
                RVXDiag("lure", function()
                    local t0 = os.clock();
                    while C.Parent and C.AbsoluteSize.X < 4 and os.clock() - t0 < 300 do task.wait(0.25); end;
                    if not C.Parent then return; end;
                    local c = Z2.lure(l);
                    if c then
                        Z2.preview(C, c, {
                            fit = true,
                            drag = false,
                            spin = 0,
                            margin = 1.15,
                        });
                    end;
                end);
            end);
        end;
        local u = i.Natural and ((i.Live and "เหยื่อเป็น" or "เหยื่อสด")) or (((tonumber(i.Sink) or 0)) >= 2.5 and "จิ๊ก/จม" or "เหยื่อปลอม");
        m({
            Text = Lg(l),
            TextSize = R(13),
            Font = Enum.Font.GothamBold,
            TextColor3 = B.Text,
            Size = UDim2.new(1, -R(8), 0, R(18)),
            Position = UDim2.new(0, R(4), 1, -R(50)),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = M,
        });
        local A = m({
            Text = u,
            TextSize = R(11),
            TextColor3 = B.SubText,
            Size = UDim2.new(1, -R(8), 0, R(28)),
            Position = UDim2.new(0, R(4), 1, -R(31)),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextWrapped = true,
            Parent = M,
        });
        A.TextScaled = true;
        b("UITextSizeConstraint", {
            MaxTextSize = R(11),
            Parent = A,
        });
        return {
            btn = M,
            st = o,
            info = A,
            kind = u,
        };
    end;
    local function r2(c, l, j)
        local i = bg(l);
        local M = 0;
        local o = j.target and {
            j.target,
        } or (((Sh.ZoneSpecies or {}))[j.zone] or {});
        for c, j in ipairs(o) do
            M = math.max(M, Rg(l, j));
        end;
        local C = wg(j.style, l);
        c.info.Text = string.format("%s · มี %d%s", c.kind, Zh(l), i and (i > 0 and (" · " .. (i .. "บ."))) or (l == "worm" and " · ขุดฟรี" or ""), C and string.rep("★", math.clamp(math.floor(M * 2.2 + 0.5), 0, 5)) or "ไม่ใช่สไตล์นี้");
        local u = j.bait == l;
        c.st.Color = u and B.Accent or B.Stroke;
        c.st.Thickness = u and 2.5 or 1.5;
        c.btn.BackgroundColor3 = (L.ManualBait == l) and B.PanelHi or B.Panel;
        c.btn.BackgroundTransparency = C and 0 or 0.45;
    end;
    local k2 = f2:AddCard(q2, true);
    local Q2, z2, t2;
    local N2 = {};
    local function E2()
        if not t2 then
            local c;
            c, t2 = L.ui.sheet();
            c:AddLabel("เลือกเหยื่อ");
            c:AddButton({
                Name = "ปิด",
                Callback = L.ui.close,
            });
            c:AddButton({
                Name = "ให้ระบบเลือกเอง",
                Callback = RH_F(5785, function()
                    L.ManualBait = nil;
                    mg = nil;
                    L.ui.close();
                end),
            });
            local l = y and 3 or 4;
            local j = c:AddCard(math.ceil(#K2 / l) * ((q2 + R(8))) + R(10), true);
            local i = b("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = j,
            }, {
                b("UIGridLayout", {
                    CellSize = UDim2.new(1 / l, -R(8), 0, q2),
                    CellPadding = UDim2.fromOffset(R(8), R(8)),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
                b("UIPadding", {
                    PaddingTop = UDim.new(0, R(4)),
                    PaddingLeft = UDim.new(0, R(4)),
                }),
            });
            local M = Pg();
            for c, l in ipairs(K2) do
                local j = d2(i, l, c);
                N2[l] = j;
                r2(j, l, M);
                j.btn.Activated:Connect(RH_C(5797, function()
                    L.ui.close();
                    L.pickBait(l);
                end));
            end;
        end;
        L.ui.open(t2);
    end;
    f2:AddButton({
        Name = "เปลี่ยนเหยื่อ",
        Callback = E2,
    });
    RH_spawn(5803, function()
        while n do
            local c = Pg();
            local l = L.ManualBait or c.bait;
            if l ~= z2 then
                if Q2 then
                    Q2.btn:Destroy();
                    Q2 = nil;
                end;
                z2 = l;
                if l and f[l] then
                    Q2 = d2(k2, l, 1);
                    Q2.btn.AnchorPoint = Vector2.new(0.5, 0);
                    Q2.btn.Position = UDim2.fromScale(0.5, 0);
                    Q2.btn.Size = UDim2.new(0.6, 0, 1, 0);
                    Q2.btn.Activated:Connect(RH_C(5815, E2));
                end;
            end;
            if Q2 then
                r2(Q2, z2, c);
            end;
            if t2 and t2.Visible then
                for H, p in pairs(N2) do
                    r2(p, H, c);
                end;
            end;
            s2:Set(L.ManualBait and ("บังคับใช้: " .. Lg(L.ManualBait)) or ("อัตโนมัติ: ใช้ " .. Lg(tostring(c.bait))));
            task.wait(1);
        end;
    end);
    local a2 = L.ui.gear;
    a2:AddToggle({
        Name = "อัปเกรดอุปกรณ์ออโต้",
        Desc = "ซื้อ ใส่ ตีบวก และเติมเหยื่อ",
        Flag = "RH_AutoUp",
        Default = true,
        Callback = RH_F(5827, function(c)
            L.AutoUp = c;
            L.AutoBuy = c;
            L.AutoDig = c;
        end),
    });
    a2:AddSlider({
        Name = "เงินสำรอง",
        Desc = "เงินส่วนนี้จะไม่ถูกใช้",
        Flag = "RH_Reserve",
        Min = 0,
        Max = 50000,
        Step = 500,
        Default = 500,
        Suffix = " บ.",
        Callback = RH_F(5828, function(c)
            L.Reserve = c;
            mg = nil;
        end),
    });
    a2:AddButton({
        Name = "ซื้อ/อัปตอนนี้",
        Callback = L.jobBtn("ไปซื้อ/อัพ", function()
            RH_spawn(5829, dg);
        end),
    });
    local F2 = L.ui.gearInfo:AddLabel("-");
    local D2 = L.ui.gearInfo:AddLabel("-");
    RH_spawn(5832, function()
        local c = {
            rod = "คัน",
            reel = "รอก",
            line = "สาย",
            rig = "ทุ่น/ตะกั่ว",
            hook = "ตะขอ",
            leader = "สายหน้า",
            bait = "เหยื่อ",
        };
        while n do
            local l = Pg();
            local j, i = {
                string.format("สไตล์ %s · โซน %s%s · ต้องรับปลาได้ ~%.0fkg", og[l.style] or l.style, ng[l.zone] or tostring(l.zone), l.target and (" · เป้า " .. Ag(l.target)) or "", l.needKg),
            }, 0;
            for l, M in ipairs(l.items) do
                local o = M.own and "✅ มีแล้ว" or (M.price <= jg() and string.format("🛒 %d บ.", M.price) or string.format("❌ %d บ. (ขาดอีก %d)", M.price, M.price - jg()));
                if not M.own and M.price > jg() then
                    i += M.price - jg();
                end;
                table.insert(j, string.format("%s: %s  %s", c[M.kind] or M.kind, M.label, o));
            end;
            for c, l in ipairs(l.why) do
                table.insert(j, "⚠ " .. l);
            end;
            if i > 0 then
                table.insert(j, string.format("เงินตอนนี้ %d บ. · ตกต่อเพื่อเก็บเงิน ระบบจะซื้อให้เองเมื่อพอ", jg()));
            end;
            F2:Set(table.concat(j, ""));
            if e then
                local l = e.ups or {};
                local function j(c)
                    return tonumber(((l[c] or {}))[e[c]]) or 0;
                end;
                local i = fg();
                D2:Set(string.format("ใส่อยู่: คัน %s +%d · รอก %s +%d · สาย %s +%d", ug("item.rod." .. tostring(e.rod), e.rod), j("rod"), ug("item.reel." .. tostring(e.reel), e.reel), j("reel"), ug("item.line." .. tostring(e.line), e.line), j("line"), i and string.format("%s %s %s", i.kind == "up" and "ตีบวก" or (i.kind == "equip" and "ใส่" or "ซื้อ"), c[i.part] or i.part, ug("item." .. (i.part .. ("." .. tostring(i.id))), i.id)) .. ((i.cost and (" (" .. (i.cost .. " บ.)")) or "")) or "ไม่มี (เงินไม่พอหรือครบแล้ว)"));
            end;
            task.wait(2);
        end;
    end);
    local G2 = L.ui.store;
    L.ui.sell:AddToggle({
        Name = "ถังเต็มเดินไปขาย",
        Flag = "RH_AutoSell",
        Default = true,
        Callback = RH_F(5857, function(c)
            L.AutoSell = c;
        end),
    });
    L.ui.sell:AddToggle({
        Name = "ถังเต็มใช้เรือไปขาย",
        Desc = "ขายแล้วกลับจุดเดิม ไม่มีเรือ = เดิน",
        Flag = "RH_ResetSell",
        Default = false,
        Callback = RH_F(5858, function(c)
            L.ResetSell = c;
        end),
    });
    L.ui.sell:AddToggle({
        Name = "วาปด่วนด้วยเรือ",
        Desc = "ไกลเกิน 150 เรียกเรือไปทุกงาน",
        Flag = "RH_ResetWarp",
        Default = false,
        Callback = RH_F(5859, function(c)
            L.ResetWarp = c;
        end),
    });
    L.ui.sell:AddButton({
        Name = "ไปขายปลาตอนนี้",
        Callback = RH_F(5860, function()
            if qh then
                q:Notify("ขายปลา", "กำลังทำอย่างอื่นอยู่", 4, B.Bad);
                return;
            end;
            if d() ~= "idle" then
                q:Notify("ขายปลา", "เก็บสายเบ็ดก่อน", 4, B.Bad);
                return;
            end;
            local c = false;
            for H, p in ipairs(ch and (type(ch.fish) == "table" and ch.fish) or {}) do
                if not zg(p) then
                    c = true;
                    break;
                end;
            end;
            if not c then
                q:Notify("ขายปลา", "ในถังไม่มีปลาที่ขายได้", 4, B.Bad);
                return;
            end;
            L._forceReset = true;
            RH_spawn(5866, function()
                RH_P(5866, Dg);
            end);
        end),
    });
    L.ui.sell:AddInput({
        Name = "ขายปลาราคาต่ำกว่า",
        Desc = "หน่วยบาท 0 = ขายทุกตัว",
        Flag = "RH_SellBelow",
        Default = 0,
        Callback = RH_F(5868, function(c)
            L.SellBelow = c;
        end),
    });
    L.ui.keep:AddToggle({
        Name = "เก็บปลาดีเข้าตู้",
        Flag = "RH_HomeStore",
        Default = true,
        Callback = RH_F(5869, function(c)
            L.HomeStore = c;
        end),
    });
    L.ui.keep:AddToggle({
        Name = "เติมตู้ที่ว่าง",
        Desc = "เล็กลงตู้เล็ก ใหญ่ลงตู้ใหญ่",
        Flag = "RH_TankFill",
        Default = true,
        Callback = RH_F(5870, function(c)
            L.TankFill = c;
        end),
    });
    L.ui.keep:AddToggle({
        Name = "ปลา 4★ ขึ้นไปคือปลาดี",
        Flag = "RH_KeepStars",
        Default = true,
        Callback = RH_F(5871, function(c)
            L.KeepStars = c;
        end),
    });
    L.ui.keep:AddToggle({
        Name = "ปลาเป้าหมายคือปลาดี",
        Flag = "RH_KeepTarget",
        Default = false,
        Callback = RH_F(5872, function(c)
            L.KeepTarget = c;
        end),
    });
    L.ui.keep:AddLabel("ปลอดภัย");
    local cB = {
        Set = function()

        end,
    };
    L.ui.info:AddSection("ปลาแรร์ล่าสุด");
    local HB = L.ui.info:AddLabel("ยังไม่มี");
    L.ui.info:AddSection("สมุดบันทึก");
    local pB = L.ui.info:AddLabel("-");
    RH_spawn(5880, function()
        while n do
            if ch and type(ch.fish) == "table" then
                local c = {};
                for l, j in ipairs(ch.fish) do
                    table.insert(c, string.format("%s%s %.1fkg %dบ.%s", j.fav and "★" or "", ug("fish." .. tostring(j.classId), tostring(j.classId)), tonumber(j.kg) or 0, rg(j), zg(j) and " (เก็บ)" or ""));
                end;
                cB:Set(string.format("ถัง %d/%s", #ch.fish, tostring(ch.cap), table.concat(c, "")));
            end;
            task.wait(2);
        end;
    end);
    do
        local c, l = (q:AddTab("บอส", "", {
            Order = 8,
        })):Split();
        L.ui.bossSet, L.ui.bossInfo = L.ui.box(c, "ตั้งค่าล่าบอส"), L.ui.box(l, "สถานะบอส");
    end;
    local OB = L.ui.bossSet;
    OB:AddToggle({
        Name = "ล่าบอสออโต้",
        Desc = "เมื่ออุปกรณ์พร้อม ได้แล้วเก็บทันที",
        Flag = "RH_BossHunt",
        Default = false,
        Callback = RH_F(5894, function(c)
            L.BossHunt = c;
        end),
    });
    OB:AddToggle({
        Name = "ไม่ล่าบอสกลางคืน",
        Desc = "ปิด = ล่าตลอด",
        Flag = "RH_BossNoNight",
        Default = true,
        Callback = RH_F(5895, function(c)
            L.BossNoNight = c;
        end),
    });
    L.ui.zone:AddToggle({
        Name = "ตกเขตห้ามแบบหลบเจ้าของ",
        Desc = "ถูกเห็นแล้วหนี",
        Flag = "RH_Poach",
        Default = false,
        Callback = RH_F(5896, function(c)
            L.Poach = c;
        end),
    });
    OB:AddToggle({
        Name = "แจ้งเตือนบอส",
        Flag = "RH_AlertBoss",
        Default = true,
        Callback = RH_F(5897, function(c)
            L.AlertBoss = c;
        end),
    });
    local lB = L.ui.bossInfo:AddLabel("บอสตอนนี้: -");
    local jB = L.ui.bossInfo:AddLabel("-");
    local iB = L.ui.bossInfo:AddLabel("บอส: -");
    local MB = L.ui.bossInfo:AddLabel("");
    L.ui.lock:AddToggle({
        Name = "ถูกงัดตู้ให้กลับบ้าน",
        Desc = "หยุดงาน กลับบ้าน และซื้อกุญแจตู้",
        Flag = "RH_GuardHome",
        Default = false,
        Callback = RH_F(5904, function(c)
            L.Guard = c;
        end),
    });
    L.ui.alert:AddToggle({
        Name = "แจ้งเตือนบ้าน/ตู้",
        Flag = "RH_AlertHome",
        Default = true,
        Callback = RH_F(5905, function(c)
            L.AlertHome = c;
        end),
    });
    local oB = L.ui.alert:AddLabel("บ้าน: -");
    RH_spawn(5907, function()
        while n do
            local c = x2();
            if c then
                local l, j = e2(c);
                lB:Set(string.format("บอสตอนนี้: %s · %s · เหลือ %s · %s", c.id, ng[c.zone] or c.zone, c.till and string.format("%d นาที", math.max(0, math.floor(((c.till - os.time())) / 60))) or "?", l and "✅ พร้อมล่า" or ("❌ " .. j)));
            else
                lB:Set("บอสตอนนี้: ยังไม่โผล่");
            end;
            local l = {};
            for c, j in ipairs(Sh.Bosses or {}) do
                if type(j) == "table" and (j.Id and j.Zone) then
                    local c = {};
                    for l in pairs(j.Bait or {}) do
                        table.insert(c, Lg(l));
                    end;
                    local i = j.Kg or {};
                    table.insert(l, string.format("%s · %s · คัน %s+ · %s-%skg · เหยื่อ %s", j.Id, ng[j.Zone] or j.Zone, ug("item.rod." .. tostring(j.MinRod), tostring(j.MinRod or "-")), tostring(i[1] or "?"), tostring(i[2] or "?"), #c > 0 and table.concat(c, "/") or "-"));
                end;
            end;
            jB:Set(table.concat(l, ""));
            task.wait(5);
        end;
    end);
    RH_spawn(5931, function()
        while n do
            local c = Pg();
            local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            local j = fh(l and l.Position);
            S2:Set(string.format("%s · %s · เหยื่อ %s%s", og[c.style] or c.style, c.target and ("ล่า " .. Ag(c.target)) or ("ทุกตัวใน" .. ((ng[c.zone] or tostring(c.zone)))), Lg(tostring(c.bait)), Vg and (" · ล่าบอส " .. Vg.id) or "", ng[j] or tostring(j), j ~= c.zone and (" → กำลังไป " .. ((ng[c.zone] or tostring(c.zone)))) or "", jh, qh and " · กำลังเดินทำธุระ" or ""));
            task.wait(1);
        end;
    end);
    ((function()
        local l = {
            Speed = 0,
            AntiAfk = true,
        };
        local function i()
            local c = u.Character;
            return c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart"), c;
        end;
        local C = j:FindFirstChild("Garage");
        local function A(...)
            if C then
                RH_fire(C, 5947, ...);
            end;
        end;
        local y = q:AddTab("ตั้งค่าขั้นสูง", "", {
            Order = 9,
        });
        local T, R = y:Split();
        L.ui.setL, L.ui.setR = T, R;
        local w = {};
        RH_P(5953, function()
            w = (require(c.Shared.FishingConfig)).BoatOrder;
        end);
        local b = {};
        RH_P(5955, function()
            b = (require(c.Shared.FishingConfig)).Boats or {};
        end);
        L.ui.boat:AddButton({
            Name = "เรียกเรือ",
            Callback = L.jobBtn("เรียกเรือ", function()
                local c, l = "," .. (tostring(u:GetAttribute("Boats") or "") .. ","), nil;
                for j, i in ipairs(w) do
                    if c:find("," .. (i .. ","), 1, true) then
                        l = i;
                    end;
                end;
                if not l then
                    q:Notify("เรือ", "ยังไม่มีเรือ · เปิด 'เก็บเงินแล้วซื้อเรืออัตโนมัติ' ด้านล่าง", 5, B.Bad);
                    return;
                end;
                RH_spawn(5961, function()
                    if not L.boatCall then
                        A("boat", l);
                        return;
                    end;
                    local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                    if not c then
                        return;
                    end;
                    q:Notify("เรือ", "เรียกเรือ " .. (l .. " (ไม่มีน้ำตรงนี้ = เดินไปริมน้ำที่ใกล้สุดเอง)"), 4, B.AccentHi);
                    local j = L.boatCall({
                        x = c.Position.X,
                        z = c.Position.Z,
                    });
                    q:Notify("เรือ", j and "เรือมาแล้ว" or ("เรียกเรือไม่ขึ้น (" .. (L.msgTh((getgenv()).RH_lastMsg or "?") .. ")")), 5, j and B.Good or B.Bad);
                end);
            end),
        });
        L.ui.boat:AddButton({
            Name = "เก็บเรือ",
            Callback = RH_F(5970, function()
                A("boatAway");
                q:Notify("เรือ", "เก็บเรือแล้ว", 3, B.Good);
            end),
        });
        ((function()
            local l = require(c.Shared.WaterFX);
            local j = 12;
            local function M(c, j)
                return l.boatWater(Vector3.new(c, 0, j)) == true;
            end;
            local function C(c, H)
                return ((c + 5000)) * 10000 + ((H + 5000));
            end;
            local function y(c, l, i)
                local o, u = math.floor(c.X / j + 0.5), math.floor(c.Z / j + 0.5);
                local A, L = math.floor(l.X / j + 0.5), math.floor(l.Z / j + 0.5);
                local n, B, y, T, R = {
                    {
                        o,
                        u,
                        0,
                    },
                }, {
                    [C(o, u)] = 0,
                }, {}, {}, 0;
                while #n > 0 and R < 30000 do
                    local c, l = 1, math.huge;
                    for H, p in ipairs(n) do
                        if p[3] < l then
                            c, l = H, p[3];
                        end;
                    end;
                    local o = table.remove(n, c);
                    local u, w = o[1], o[2];
                    local b = C(u, w);
                    if not T[b] then
                        T[b] = true;
                        R += 1;
                        if R % 500 == 0 then
                            task.wait();
                        end;
                        if math.abs(u - A) <= 1 and math.abs(w - L) <= 1 then
                            local c, l = {}, b;
                            while l do
                                table.insert(c, 1, Vector3.new(((math.floor(l / 10000) - 5000)) * j, 0, ((l % 10000 - 5000)) * j));
                                l = y[l];
                            end;
                            return c;
                        end;
                        for c = -1, 1, 1 do
                            for l = -1, 1, 1 do
                                if c ~= 0 or l ~= 0 then
                                    local o, R = u + c, w + l;
                                    local J = C(o, R);
                                    local Y, I, x = o * j, R * j, j * 0.5;
                                    if not T[J] and (M(Y, I) and ((i or (M(Y + x, I) and (M(Y - x, I) and (M(Y, I + x) and M(Y, I - x))))))) then
                                        local j = B[b] + ((((c ~= 0 and l ~= 0)) and 1.414 or 1));
                                        if not B[J] or j < B[J] then
                                            B[J], y[J] = j, b;
                                            table.insert(n, {
                                                o,
                                                R,
                                                j + math.sqrt(((o - A)) ^ 2 + ((R - L)) ^ 2),
                                            });
                                        end;
                                    end;
                                end;
                            end;
                        end;
                    end;
                end;
            end;
            y = RH_F(5980, y);
            local T, R, w, b, J = 8, -1904, -1504, 377, 496;
            local Y = "377a|377a|377a|377a|316a2b59a|315a3b59a|315a2b60a|314a3b60a|314a3b60a|313a3b61a|313a3b61a|313a3b61a|313a3b61a|188a1b124a3b61a|188a2b122a4b61a|188a3b119a6b61a|189a3b117a6b62a|190a2b114a7b64a|190a3b112a6b66a|191a2b112a4b68a|192a2b111a3b69a|193a1b111a1b71a|193a1b1c110a3b69a|194a1b110a3b69a|193a1b108a6b69a|193a1b108a5b70a|193a2b107a3b72a|194a2b181a|194a3b180a|195a2b180a|196a2b179a|197a2b178a|197a2b178a|198a1b95a1b82a|293a2b82a|292a3b82a|290a5b82a|289a5b83a|288a4b85a|287a4b86a|285a1b1c3b87a|284a2b2c1b88a|283a5b89a|282a4b91a|280a5b92a|377a|377a|377a|377a|377a|377a|377a|210a3b62a6b96a|211a2b61a5b98a|212a2b58a6b99a|213a1b57a5b101a|213a1b54a6b1c102a|213a1b53a5b105a|213a1b51a6b106a|213a1b51a4b108a|213a2b50a3b109a|213a1b2c51a1b109a|214a1c3b47a3b109a|215a5b44a1c3b109a|218a4b1c40a5b109a|221a4b36a6b110a|223a5b31a6b112a|225a4b28a6b114a|227a2b26a6b116a|254a5b118a|254a3b120a|228a1b25a2b121a|228a5b144a|228a9b140a|233a7b137a|237a5b135a|240a5b132a|243a4b130a|246a1b130a|246a1c130a|245a2b130a|244a3b130a|243a4b130a|243a4b130a|243a3b131a|242a3b132a|242a3b132a|242a3b132a|242a3b132a|242a3b132a|243a1b133a|377a|243a1b133a|241a5b131a|241a5b131a|234a13b130a|230a18b129a|228a21b128a|225a25b41a3b83a|223a29b37a1c9b78a|220a33b28a8b1c12b75a|219a35b25a25b73a|197a7b14a37b22a28b72a|191a17b8a40b19a32b70a|189a67b18a33b70a|185a72b15a36b69a|182a76b12a38b69a|182a78b8a40b69a|178a84b3a43b69a|177a130b70a|175a131b71a|174a130b73a|173a130b74a|171a96b6a29b75a|171a94b9a27b76a|171a93b11a24b78a|170a94b12a22b79a|170a93b13a22b79a|169a94b13a21b80a|169a94b13a21b80a|169a94b13a20b81a|170a94b11a20b82a|170a94b1c9a21b82a|170a94b1c2b5a22b83a|171a122b84a|172a120b85a|173a119b85a|174a118b85a|174a118b85a|174a118b85a|174a118b85a|173a77b2c41b84a|172a78b2c42b83a|170a48b3a29b1c46b80a|169a48b6a76b78a|90a2b76a48b7a2c73b1c3b75a|90a2b75a49b7a73b2c6b73a|89a2b75a51b6a76b2c4b72a|88a3b75a52b3a86b70a|87a3b75a138b1c5b68a|59a1b25a3b76a146b67a|59a1b25a2b76a1c147b66a|58a2b25a2b76a1b1c147b65a|54a1b2a2b26a2b76a147b2c65a|57a1b27a2b77a143b1c2b1c1b65a|44a2b8a1b1a2b27a2b77a143b2c2b66a|43a4b7a4b1a1b24a2b78a140b2c1b1c3b66a|42a3b9a7b23a2b79a134b2c3b2c1b1c2b67a|42a5b7a7b23a2b79a134b1c2b2c1b2c2b68a|182a116b1c3b2c1b1c2b69a|182a111b3c2b1c1b2c4b71a|182a110b2c6b1c1b1c1b73a|182a110b1c9b75a|182a116b79a|182a110b85a|182a104b91a|29a14b1a3b7a6b17a2b14a2b7a3b2a2b73a97b98a|28a16b1a2b7a5b17a3b14a2b7a7b77a89b102a|27a18b9a1b21a2b15a1b8a7b81a73b114a|27a18b31a1b16a2b7a4b1a2b96a54b118a|26a20b30a1b16a2b7a1b1a4b111a35b123a|26a20b30a2b15a2b9a4b116a28b125a|26a21b29a2b24a5b121a23b126a|26a21b30a1b151a20b128a|26a21b29a2b152a17b130a|27a20b7a1b21a2b153a15b131a|28a19b7a1b21a1b156a11b133a|29a14b11a2b19a2b159a2c1a2c136a|30a11b14a1b19a2b300a|31a8b15a3b3a6b9a2b158a7c135a|31a2b21a2b2a9b7a3b158a7b135a|31a2b21a15b4a3b159a6b1c135a|30a3b21a18b1a2b160a7b135a|30a3b21a7b3a10b160a8b1c134a|30a2b23a4b6a9b161a5b2c135a|30a2b37a6b160a7b1c134a|30a2b37a6b159a1c7b1c134a|14a5b10a3b37a6b159a9b134a|12a4b5a2b4a5b38a4b159a11b133a|11a5b2a1b1a4b1a5b40a4b159a11b133a|8a9b1a1b3a6b42a5b157a13b132a|7a12b3a6b42a7b155a4b5a4b132a|6a15b1a6b43a8b151a5b7a5b130a|6a4b1a17b43a9b150a5b8a4b130a|6a3b3a5b2a9b47a11b144a4b9a4b130a|6a4b2a4b2c1a8b49a11b143a4b10a3b130a|6a8b1a1b2c10b49a11b76a1c1b1c62a4b11a4b129a|6a11b1c3b3a4b51a9b76a1c1b1c62a4b11a4b129a|6a1b3a7b2c1b4a4b56a4b76a3c62a4b11a4b129a|9a9b1c2b2a5b56a4b75a1c3a1c61a4b11a4b129a|8a10b2a1b2a6b17a1b37a4b141a4b11a4b31a3c28a3c64a|9a9b2a10b55a4b141a3b11a4b31a1c1b1c28a1c2b64a|11a3b2a3b1c6b2a3b54a4b141a4b9a4b32a1c1b1c28a1c2b64a|12a2b2a3b1c3b5a3b54a5b140a3b1c9a4b32a3c28a3c64a|17a2b1c1b6a3b56a4b140a5b7a5b31a1c30a1c67a|27a3b56a4b142a4b5a5b131a|26a3b57a4b142a6b1c6b132a|233a3b3c6b132a|233a5b1c5b133a|234a3b3c4b133a|234a9b134a|108a1b126a8b134a|108a2b125a8b134a|108a2b125a7b135a|24a3b27a3b31a7b7a2b5a2b124a7b135a|24a4b27a2b29a9b7a2b5a2b124a5b1c1b135a|25a4b25a3b28a10b7a3b4a1c1b124a5b2c135a|26a5b23a3b27a11b7a3b4a2b124a7b135a|28a4b22a2b2a5b21a11b7a3b4a2b124a7b135a|29a3b22a12b7a2b8a12b7a3b4a2b124a7b135a|30a2b22a14b2a9b3a13b7a3b4a2b124a6b1c135a|30a2b22a41b7a4b3a3b123a6b1c135a|20a1b9a2b22a36b14a3b3a3b122a2c5b135a|17a8b5a3b21a36b14a3b4a2b122a2c5b135a|16a11b1a8b18a35b16a3b3a2b122a7b135a|15a23b16a34b18a3b2a2b122a7b135a|14a25b6a2b7a6b3a24b19a4b1a2b15a6b101a7b135a|6a4b3a27b4a3b7a5b5a24b19a6b14a8b29a1c1b1c28a1c1b1c37a7b37a1c3a1c93a|6a35b2a4b7a5b9a2b2a4b2a6b2a3b19a5b13a10b28a1c1b1c28a1c1b1c37a7b38a1c2b94a|6a41b7a4b14a4b11a2b20a4b13a10b28a1c1b1c28a1c1b1c37a7b38a1c2b94a|6a41b7a3b14a5b11a2b21a3b13a10b99a7b38a1c2b94a|6a14b4a23b7a2b13a7b11a1b22a4b13a9b99a7b37a1c3a1c25a1c3a1c63a|6a13b15a13b20a8b12a1b23a3b13a6b2c100a7b37a1c1b1c28a1c1b1c64a|6a13b16a12b20a1c6b13a1b24a3b14a4b102a7b37a1c1b1c28a1c1b1c64a|6a13b17a11b19a2c4b15a2b24a3b15a1b103a7b37a1c1b1c28a1c1b1c31a1c32a|8a11b18a10b19a2c2b18a2b24a3b118a7b67a1c3a1c30a4b29a|10a8b21a5b2a1b18a2c3b19a2b23a4b117a7b101a1c5b28a|13a4b29a1b17a1b2c2b21a5b20a3b117a7b101a1c5b1c27a|13a2b31a1b16a1b2c3b22a1b24a3b116a7b102a5b28a|13a2b29a3b16a1b2c2b49a5b113a7b135a|13a2b28a2b17a5b51a8b109a7b135a|13a2b26a3b18a4b52a1b1a10b1a1b103a8b134a|12a3b25a3b20a3b1c57a10b1a1b98a9b134a|12a2b25a2b22a4b59a1b1a10b1a1b94a10b133a|12a2b25a1b23a5b62a1b1a10b92a9b134a|12a3b24a1b24a5b67a10b88a9b134a|13a3b3a5b14a2b24a5b69a18b78a10b133a|14a3b2a4b1c1b12a2b26a4b33a2b38a1b1a64b5a2b4a25b133a|15a3b1a4b1c2b10a2b27a4b12a4b1a1b15a3b42a98b32a6b3a7b21a7b12a6b12a7b19a|16a2b1a3b2c2b10a1b27a5b8a6b4a3b14a2b55a8b6a2c68b31a8b1a9b1a3b6a3b1a4b1a8b1a9b1a8b1a8b1a8b19a|14a5b1a2b1c2b38a5b1c7a4b1a4b1a6b13a2b127a11b31a8b1a9b1a3b6a3b2a3b1a8b1a9b1a8b1a8b1a8b19a|13a6b2a2c2b38a5b8a12b1a4b12a2b127a12b30a8b1a9b19a8b1a9b1a8b1a8b1a8b19a|13a4b2a2b1c2b39a4b9a2c9b4a2b27a8b2a7b2a4b91a13b29a8b1a9b1a3b10a4b1a8b1a9b1a8b1a8b1a8b19a|12a9b2a1b1a3b35a4b10a3c1a6b1a2b1a3b26a8b2a7b2a4b91a14b28a8b2a8b1a3b11a3b1a8b2a7b2a8b1a8b2a7b19a|11a17b34a4b9a5b2a1b1c2b2a6b26a8b1a8b15a1b3a1b4a1b4a1b3a1b14a1b3a1b4a1b4a1b3a1b30a15b26a1b18a1b3a1b22a2b7a2b45a|120a8b2a7b2a3b2a3b1a3b2a3b2a3b1a4b1a3b11a3b2a3b2a3b1a4b1a3b31a15b27a8b2a7b16a3b1a4b20a3b1a8b1a8b19a|120a8b2a7b2a3b2a3b1a4b1a3b1a4b1a4b1a4b10a4b1a3b1a4b1a4b1a3b31a17b25a8b1a9b15a1c2b1a4b20a3b1a8b1a8b19a|120a8b2a7b2a3b2a3b2a3b1a3b2a3b2a3b1a3b12a3b1a3b2a3b2a3b1a3b31a17b1c24a8b1a9b28a7b12a8b1a8b19a|119a1b60a1b53a17b1c1b23a8b1a9b15a3b8a12b9a8b1a8b19a|112a1b7a8b2a8b1a8b1a8b1a8b1c1a4b10a4b1a3b1a4b1a8b32a19b22a8b1a9b14a4b6a16b7a8b1a8b19a|111a2b7a8b2a8b1a8b1a8b1a9b1a4b10a4b1a3b1a4b1a8b32a20b20a1b41a18b5a1b36a|109a3b8a8b2a8b1a8b1a8b1a10b13a1b14a8b32a21b21a7b2a7b23a20b6a6b3a7b19a|13a14b27a3b17a3b1a4b2a4b20a2b10a8b2a8b1a8b1a8b1a9b29a8b33a21b19a8b2a7b15a4b3a22b4a8b1a8b19a|14a13b27a3b17a3b30a2b11a8b2a8b1a8b1a8b1a9b29a8b33a22b18a8b2a7b16a3b3a22b4a8b1a8b19a|13a3b2a8b28a2b19a4b27a2b13a7b2a7b2a8b2a7b2a8b28a1b1a7b33a23b17a8b2a7b22a23b3a8b1a8b19a|13a2b3a8b28a1b21a3b27a1b12a1b8a1b27a1b26a6b48a22b17a8b2a7b15a4b2a24b3a8b1a8b19a|13a7b1a4b52a3b26a1b13a8b2a8b1a8b1a8b2a8b16a8b5a8b34a23b17a7b2a7b16a3b3a23b3a8b2a7b19a|13a2b2a7b54a2b26a1b13a8b2a8b1a8b1a8b2a8b15a10b4a8b35a23b14a1b8a1b18a1b8a1b2a23b2a1b36a|13a2b63a2b26a1b13a8b2a8b1a8b1a8b2a8b15a10b4a8b35a24b14a8b1a9b1a8b1a8b3a22b4a8b2a7b19a|13a2b63a3b1a5b18a2b13a8b2a8b1a8b1a8b2a8b15a10b4a8b36a24b13a8b1a9b1a8b1a8b3a22b4a8b1a8b19a|12a3b39a1b24a9b14a4b14a8b2a8b1a8b1a8b2a8b16a6b1c2b4a8b36a24b13a8b1a9b1a8b1a8b4a21b4a8b1a8b19a|9a6b39a1b25a4b2a3b5a1b25a8b2a8b1a8b2a7b2a8b17a1c4b1c1b5a8b37a23b1c1a1b10a8b1a9b1a8b1a8b5a19b5a8b1a8b19a|8a4b42a1b32a8b24a1b8a1b37a1b8a1b65a24b11a8b1a9b1a8b1a8b6a16b7a8b2a7b19a|8a2b44a1b33a5b27a8b2a7b2a8b1a8b2a8b1a8b2a3b15a8b38a25b9a1b27a1b8a1b6a14b16a1b27a|7a3b44a1b36a3b26a8b2a7b2a8b1a8b2a8b1a8b2a3b15a8b39a25b9a3b2a3b2a7b28a10b6a3b2a1b34a|6a3b45a1b37a2b26a8b2a7b2a8b1a8b2a8b1a8b5a1b14a8b40a24b9a4b1a3b1a8b2a8b1a8b25a3b1a8b1a8b19a|6a2b38a1b45a2b26a8b2a7b2a8b1a8b2a8b1a8b2a3b1a3b2a3b2a3b1a8b41a1c23b17a8b2a8b1a4b1c3b29a8b1a8b19a|45a2b44a2b27a8b2a7b2a8b1a8b2a8b1a8b2a3b1a4b1a3b1a4b1a8b42a24b12a3b1a8b2a8b1a4b1c3b2a2b2a3b2a3b1a3b2a3b2a3b1a8b1a8b19a|44a3b44a2b27a8b2a7b2a8b1a8b2a8b1a8b2a3b1a4b1a3b1a4b1a8b43a23b12a3b1a8b2a8b1a8b1a4b1a3b1a4b1a4b1a3b2a3b1a8b1a8b19a|40a7b43a3b26a1b8a1b18a1b18a1b8a1b70a24b11a3b20a8b2a3b1a3b2a3b2a2b2a3b2a3b2a7b2a7b19a|38a9b7a1b35a2b28a8b2a8b1a8b1a8b2a7b2a8b1a8b2a8b1a8b44a23b107a|37a10b7a2b34a3b27a8b2a8b1a8b1a8b2a8b1a8b1a9b1a8b1a8b45a23b10a3b1a8b2a7b1c1a8b1a8b1a9b1a8b1a8b1a8b19a|37a9b8a5b32a2b27a8b2a8b1a8b1a8b2a8b1a8b1a9b1a8b1a8b46a22b10a3b1a8b2a8b1a8b1a8b1a9b1a8b1a8b1a8b19a|37a4b16a2b32a3b26a8b2a8b1a8b1a8b2a8b1a8b1a9b1a8b1a8b47a13b3a6b13a8b2a8b1a8b1a8b1a9b1a8b1a8b1a8b19a|37a4b17a1b33a3b25a8b2a8b1a8b1a8b2a8b1a8b1a9b1a8b1a8b47a3c9b5a5b9a3b1a8b2a8b1a8b1a8b1a9b1a8b1a8b1a8b19a|37a4b17a2b32a3b25a8b2a8b1a8b1a8b2a8b1a8b2a7b2a8b1a8b48a2c9b6a5b8a3b2a7b2a8b1a8b1a8b2a8b1a8b1a8b1a8b19a|37a4b17a2b32a3b24a1b8a1b27a2b8a1b8a1b9a1b8a1b8a1b48a11b6a4b7a1b3a1b8a2b8a1b8a1b18a1b17a1b8a1b18a|6a2b29a4b18a2b32a2b158a10b6a5b103a|6a4b27a4b19a1b33a1b159a9b7a6b101a|7a10b19a5b19a1b193a1b1c8b6a5b102a|8a10b18a4b20a2b193a1c8b6a6b101a|10a3b3a3b16a5b22a2b193a8b5a7b100a|17a5b13a4b24a2b193a8b4a6b101a|18a5b12a4b25a2b193a9b2a8b99a|21a3b3a4b4a4b26a1b194a17b100a|22a12b1a4b221a16b2c99a|23a5b2a4b1a4b222a15b1c2b98a|24a2b4a9b34a7b182a16b99a|27a12b32a6b2a2b182a16b98a|26a12b33a2b1a8b1c3b178a15b98a|25a11b34a3b1a7b2c4b178a15b97a|22a8b38a5b2a1b1a4b4a3b177a14b98a|21a8b39a12b3a3b1a2b177a14b97a|266a14b97a|267a14b96a|267a13b97a|267a14b96a|267a14b96a|267a14b96a|267a14b96a|266a1b1a13b96a|267a14b96a|267a14b96a|267a14b96a|267a14b96a|266a15b96a|266a15b96a|266a14b97a|266a14b97a|266a15b96a|265a16b96a|265a15b97a|264a16b97a|264a15b98a|263a16b98a|262a18b97a|261a18b98a|261a17b99a|260a19b98a|259a19b99a|258a19b100a|257a19b101a|256a20b1c100a|254a21b102a|244a9b1c22b101a|243a32b102a|241a34b102a|239a34b104a|237a37b103a|235a40b102a|233a42b102a|231a45b101a|228a1b1a39b1a9b98a|228a4b1c35b2a9b98a|227a3b3c2b2c2b1c27b4a9b97a|224a6b3c1b1c1b4c26b6a10b95a|224a2b1c1b3c2b4a3c24b1a1c8a9b94a|223a3b2c2b8a1c1b1c22b13a8b93a|222a1b3c1b1c10a22b1c1b14a9b92a|221a2b4c10a23b18a9b90a|218a8b10a21b2c20a8b90a|217a4b2c1b1c11a21b24a5b1c1b89a|217a4b2c1b1c9a21b1c25a4b1c1b1c89a|216a6b1c1b9a20b29a2b1c1b1c3b87a|216a8b8a19b32a1c1b1c4b87a|215a7b2c6a20b35a5b87a|214a8b3c1a21b39a5b86a|214a7b2c1b1c20b41a6b85a|213a8b2c21b42a6b85a|212a18b1c2b2c2b1a2b48a4b85a|212a17b2c56a6b84a|211a18b59a5b84a|211a15b2c60a5b84a|210a16b1c62a4b84a|210a16b1c62a5b83a|209a17b64a4b83a|209a16b64a5b83a|209a15b66a4b83a|208a15b68a2b84a|208a15b67a3b84a|208a14b69a2b84a|208a12b1c70a1b85a|207a14b156a|207a14b156a|207a14b156a|206a15b156a|206a14b157a|206a14b157a|206a14b157a|206a14b157a|206a14b157a|206a14b157a|206a14b157a|206a14b157a|207a13b157a|207a14b156a|207a14b156a|207a14b156a|208a14b155a|208a14b155a|208a10b1c4b154a|209a9b1c5b153a|209a15b153a|209a4b1c11b152a|210a4b1c11b151a|210a17b150a|211a17b149a|211a18b148a|212a19b146a|212a21b144a|213a29b135a|213a31b133a|214a33b130a|215a34b128a|215a35b127a|216a37b124a|217a1c37b122a|218a39b120a|219a40b118a|220a40b117a|221a41b115a|222a41b114a|222a42b113a|221a45b111a|221a30b5a12b109a|221a6b1a22b8a10b109a|220a7b2a22b8a10b108a|219a7b5a20b9a10b107a|218a8b7a19b9a10b106a|218a7b9a19b9a10b105a|217a8b11a19b7a11b104a|217a7b14a19b5a12b103a|216a7b17a20b1a14b102a|216a7b19a33b102a|215a7b22a32b101a|215a7b24a31b100a|214a7b28a6b1c21b100a|214a6b37a3b2c16b99a|214a6b38a1b4c15b99a|213a6b41a4c15b98a|213a6b42a2c16b98a|213a5b44a18b97a|212a6b45a17b97a|212a6b45a17b97a|212a5b47a17b96a|212a5b48a16b96a|212a5b48a16b96a|212a5b49a16b95a|212a5b49a16b95a|212a5b50a15b95a|212a5b50a16b94a|212a5b51a15b94a|213a4b51a15b94a|212a5b51a14b95a|212a5b51a15b94a|213a4b51a15b94a|213a4b51a15b94a|214a3b51a14b95a|215a2b51a15b94a|215a2b51a15b94a|268a15b94a|268a14b95a|268a14b95a|267a15b95a|267a14b96a|267a15b95a|266a15b96a|266a14b97a|266a15b96a|265a1c14b97a|265a1c13b98a|264a16b97a|262a16b99a|262a10b1a6b98a|260a18b99a|259a1c18b99a|255a3b1c17b101a|252a24b101a|250a26b101a|249a25b103a|248a26b103a|246a28b103a|245a27b105a|243a29b105a|242a5b7a17b106a|240a7b7a16b107a|239a8b7a15b108a|237a10b7a14b109a|236a11b7a13b110a|235a12b7a12b111a|233a14b7a11b112a|232a15b7a10b113a|231a16b7a9b114a|229a18b7a8b115a|228a19b7a7b116a|227a20b7a6b117a|226a21b7a4b119a|225a22b7a3b120a|224a23b7a2b121a|223a24b7a1b122a|222a25b130a|221a26b130a|221a26b130a|220a27b130a|219a28b130a|219a28b130a|218a29b130a|218a27b132a|217a26b134a|216a24b137a|216a21b140a|215a19b1c142a|215a19b1c142a|377a|377a|377a";
            local I, x = {}, {};
            local function e(c, H)
                return c >= 0 and (c < b and (H >= 0 and H < J));
            end;
            local function W(c)
                return math.floor(((c.X - R)) / T + 0.5), math.floor(((c.Z - w)) / T + 0.5);
            end;
            local function U(c, H)
                return e(c, H) and x[H * b + c] or 0;
            end;
            local X = {};
            L.narrowAt = function(c, l)
                if L.waterDepth(c.X, c.Z) <= 0 then
                    return false;
                end;
                local j = Vector3.new(-l.Z, 0, l.X);
                if j.Magnitude < 0.001 then
                    return false;
                end;
                j = j.Unit;
                local i = 1;
                for l = -1, 1, 2 do
                    for M = 1, 14, 1 do
                        if L.waterDepth(c.X + (j.X * l) * M, c.Z + (j.Z * l) * M) >= 2.2 then
                            i += 1;
                        else
                            break;
                        end;
                    end;
                end;
                return i < 14;
            end;
            L.slotAt = function(c, l)
                local function j(c, l)
                    return e(c, l) and L.shallowAt(l * b + c);
                end;
                local function i(c, H)
                    return not e(c, H) or U(c, H) == 0;
                end;
                for H, p in ipairs({
                    {
                        1,
                        0,
                    },
                    {
                        0,
                        1,
                    },
                }) do
                    local O, M = {
                        c - p[1],
                        l - p[2],
                    }, {
                        c + p[1],
                        l + p[2],
                    };
                    if (j(O[1], O[2]) and ((j(M[1], M[2]) or i(M[1], M[2])))) or (j(M[1], M[2]) and i(O[1], O[2])) then
                        return true;
                    end;
                end;
                return false;
            end;
            L.shallowAt = function(c)
                local l = X[c];
                if l == nil then
                    local j = L.waterDepth(R + ((c % b)) * T, w + math.floor(c / b) * T);
                    l = j > 0 and j < 2.2;
                    if j > 0 then
                        X[c] = l;
                    end;
                end;
                return l;
            end;
            do
                local c = 0;
                for l in Y:gmatch("[^|]+") do
                    local j = 0;
                    for l, i in l:gmatch("(%d+)(%a)") do
                        l = tonumber(l);
                        if i ~= "a" then
                            local M = i == "b" and 1 or 2;
                            for H = 0, l - 1, 1 do
                                I[(c * b + j) + H] = M;
                            end;
                        end;
                        j += l;
                    end;
                    c += 1;
                end;
                local function l(c, l, j, i)
                    for c = c, l, 4 do
                        for l = j, i, 4 do
                            local j, i = W(Vector3.new(c, 0, l));
                            if e(j, i) then
                                I[i * b + j] = nil;
                            end;
                        end;
                    end;
                end;
                l(-37, -10, 187, 205);
                l(-33, -29, 147, 151);
                l(-33, -29, 166, 170);
                local j, i = {}, 1;
                local M = {
                    {
                        1,
                        0,
                    },
                    {
                        -1,
                        0,
                    },
                    {
                        0,
                        1,
                    },
                    {
                        0,
                        -1,
                    },
                };
                local function o(c, H)
                    return e(c, H) and I[H * b + c] == 1;
                end;
                for c, l in pairs(I) do
                    if l == 1 then
                        local l, i = c % b, math.floor(c / b);
                        for H, p in ipairs(M) do
                            if not o(l + p[1], i + p[2]) then
                                x[c] = 1;
                                j[#j + 1] = c;
                                break;
                            end;
                        end;
                    end;
                end;
                while i <= #j do
                    local c = j[i];
                    i += 1;
                    local l, C = c % b, math.floor(c / b);
                    for H, p in ipairs(M) do
                        local O, i = l + p[1], C + p[2];
                        local M = i * b + O;
                        if o(O, i) and not x[M] then
                            x[M] = x[c] + 1;
                            j[#j + 1] = M;
                        end;
                    end;
                end;
            end;
            local function m(c, l)
                for j = 0, 8, 1 do
                    local i, M, o;
                    for C = -j, j, 1 do
                        for u = -j, j, 1 do
                            if ((math.abs(C) == j or math.abs(u) == j)) and U(c + C, l + u) > ((o or 0)) then
                                i, M, o = c + C, l + u, U(c + C, l + u);
                            end;
                        end;
                    end;
                    if i then
                        return i, M;
                    end;
                end;
            end;
            local v;
            local function V()
                if v then
                    return v;
                end;
                local c, l, j, i = {}, {}, 0, 0;
                for M in pairs(I) do
                    if not c[M] then
                        j += 1;
                        local o, C = {
                            M,
                        }, 1;
                        c[M] = j;
                        while C <= #o do
                            local l = o[C];
                            C += 1;
                            local M, u = l % b, math.floor(l / b);
                            for H = -1, 1, 1 do
                                for p = -1, 1, 1 do
                                    local O, l = M + H, u + p;
                                    local i = l * b + O;
                                    if e(O, l) and (I[i] and not c[i]) then
                                        c[i] = j;
                                        o[#o + 1] = i;
                                    end;
                                end;
                            end;
                            i += 1;
                            if i % 20000 == 0 then
                                task.wait();
                            end;
                        end;
                        l[j] = o;
                    end;
                end;
                v = {
                    lab = c,
                    cells = l,
                };
                return v;
            end;
            L.bodyOf = function(c)
                local l, j = W(c);
                local i, M = m(l, j);
                if not i then
                    return nil;
                end;
                return (V()).lab[M * b + i];
            end;
            L.nearBody = function(c)
                local l, j;
                for i, M in pairs(x) do
                    if M >= 2 then
                        local M = (((R + ((i % b)) * T) - c.X)) ^ 2 + (((w + math.floor(i / b) * T) - c.Z)) ^ 2;
                        if not j or M < j then
                            l, j = i, M;
                        end;
                    end;
                end;
                return l and (V()).lab[l] or nil;
            end;
            L.bestCall = RH_F(6147, function(c, l, j, i)
                local M = (V()).cells[c] or {};
                local o = math.max(1, math.floor(#M / 4000));
                local C, u = nil, math.huge;
                for c = 1, #M, o do
                    local o = M[c];
                    if ((x[o] or 0)) >= 2 then
                        local c = Vector3.new(R + ((o % b)) * T, 0, w + math.floor(o / b) * T);
                        local M = (Vector3.new(c.X - l.X, 0, c.Z - l.Z)).Magnitude / 16 + (Vector3.new(j.X - c.X, 0, j.Z - c.Z)).Magnitude / 25;
                        for l, j in ipairs(i or {}) do
                            if ((j - c)).Magnitude < 60 then
                                M = math.huge;
                            end;
                        end;
                        if M < u then
                            C, u = c, M;
                        end;
                    end;
                end;
                return C, u;
            end);
            local function P(c, l, j)
                local i = ((l - c)).Magnitude;
                for M = 0, i, 4 do
                    local o, C = W(c + ((l - c)) * ((M / math.max(i, 0.001))));
                    if M > 16 and (M < i - 16 and ((U(o, C) < j or (e(o, C) and L.shallowAt(C * b + o))))) then
                        return false;
                    end;
                end;
                return true;
            end;
            local function S(c, l)
                local j, i = W(c);
                local M, o = W(l);
                if not ((e(j, i) and e(M, o))) then
                    return y(c, l) or y(c, l, true);
                end;
                local C, u = m(j, i);
                M, o = m(M, o);
                if not ((C and M)) then
                    return nil;
                end;
                local A = o * b + M;
                local n, B, J, Y = {}, {
                    [u * b + C] = 0,
                }, {}, {};
                local function I(c, l)
                    n[#n + 1] = {
                        c,
                        l,
                    };
                    local j = #n;
                    while j > 1 do
                        local c = math.floor(j / 2);
                        if n[c][2] <= n[j][2] then
                            break;
                        end;
                        n[c], n[j] = n[j], n[c];
                        j = c;
                    end;
                end;
                local function X()
                    local c = n[1];
                    n[1] = n[#n];
                    n[#n] = nil;
                    local H = 1;
                    while true do
                        local c, p, O = H * 2, H * 2 + 1, H;
                        if n[c] and n[c][2] < n[O][2] then
                            O = c;
                        end;
                        if n[p] and n[p][2] < n[O][2] then
                            O = p;
                        end;
                        if O == H then
                            break;
                        end;
                        n[O], n[H] = n[H], n[O];
                        H = O;
                    end;
                    return c;
                end;
                I(u * b + C, 0);
                local g, v = 0, false;
                while #n > 0 do
                    local c = (X())[1];
                    if not Y[c] then
                        Y[c] = true;
                        g += 1;
                        if g % 2000 == 0 then
                            task.wait();
                        end;
                        if c == A then
                            v = true;
                            break;
                        end;
                        local l, j = c % b, math.floor(c / b);
                        for i = -1, 1, 1 do
                            for C = -1, 1, 1 do
                                if i ~= 0 or C ~= 0 then
                                    local u, A = l + i, j + C;
                                    local n = A * b + u;
                                    if U(u, A) > 0 and (not Y[n] and (((i == 0 or C == 0) or (U(u, j) > 0 and U(l, A) > 0)))) then
                                        local l = B[c] + (((((i ~= 0 and C ~= 0)) and 1.414 or 1)) * ((1 + 10 / x[n]))) * ((L.shallowAt(n) and 8 or 1));
                                        if not B[n] or l < B[n] then
                                            B[n], J[n] = l, c;
                                            I(n, l + math.sqrt(((u - M)) ^ 2 + ((A - o)) ^ 2));
                                        end;
                                    end;
                                end;
                            end;
                        end;
                    end;
                end;
                if not v then
                    return nil;
                end;
                local V, S = {}, A;
                while S do
                    table.insert(V, 1, Vector3.new(R + ((S % b)) * T, 0, w + math.floor(S / b) * T));
                    S = J[S];
                end;
                local h, f = {
                    V[1],
                }, 1;
                while f < #V do
                    local c = f + 1;
                    local H = U(W(V[f]));
                    for H = #V, f + 2, -1 do
                        if P(V[f], V[H], 3) then
                            c = H;
                            break;
                        end;
                    end;
                    h[#h + 1] = V[c];
                    f = c;
                end;
                local s = 0;
                for c = 1, #h - 1, 1 do
                    local l = ((h[c + 1] - h[c])).Magnitude;
                    for j = 0, l, 6 do
                        local i = h[c] + ((h[c + 1] - h[c])) * ((j / math.max(l, 0.001)));
                        local M, o = W(i);
                        if ((i - h[1])).Magnitude < 16 or ((i - h[#h])).Magnitude < 16 then
                            M = -1;
                        end;
                        if e(M, o) and ((L.shallowAt(o * b + M) or L.narrowAt(i, h[c + 1] - h[c]))) then
                            s += 1;
                            if s >= 2 then
                                L._routeWhy = string.format("shallow at %d,%d", i.X, i.Z);
                                return nil;
                            end;
                        else
                            s = 0;
                        end;
                    end;
                end;
                return h;
            end;
            S = RH_F(6170, S);
            local function h()
                local c = workspace:FindFirstChild("Boats");
                for c, l in ipairs(c and c:GetChildren() or {}) do
                    if l:GetAttribute("Owner") == u.UserId then
                        return l;
                    end;
                end;
            end;
            h = RH_F(6243, h);
            local function f(c)
                local l = c:FindFirstChild("DriverSeat");
                local j = l and l:FindFirstChildWhichIsA("ProximityPrompt", true);
                local i = u.Character;
                local M, o = i and i:FindFirstChildOfClass("Humanoid"), i and i:FindFirstChild("HumanoidRootPart");
                if not ((j and (M and o))) then
                    return false;
                end;
                RH_P(6253, function()
                    M:UnequipTools();
                end);
                if M.SeatPart == l then
                    return true;
                end;
                local C = os.clock();
                if ((o.Position - l.Position)).Magnitude > 7 then
                    Gh(l.Position + ((o.Position - l.Position)).Unit * 5, 60);
                end;
                if o and (u.Character and not o:IsDescendantOf(u.Character)) then
                    o = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or o;
                end;
                if M and (u.Character and not M:IsDescendantOf(u.Character)) then
                    M = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or M;
                end;
                local A = os.clock() - C;
                local n = math.max(4, ((j.MaxActivationDistance or 8)) - 1);
                local B = os.clock();
                if ((o.Position - l.Position)).Magnitude > n then
                    M:MoveTo(l.Position);
                    repeat
                        task.wait(0.1);
                    until ((o.Position - l.Position)).Magnitude < n or os.clock() - B > 3;
                    M:MoveTo(o.Position);
                end;
                local y = os.clock() - B;
                B = os.clock();
                if fireproximityprompt then
                    RH_P(6270, fireproximityprompt, j);
                    repeat
                        task.wait(0.1);
                    until M.SeatPart == l or os.clock() - B > 1.5;
                end;
                if M.SeatPart ~= l then
                    Hg(j);
                    repeat
                        task.wait(0.1);
                    until M.SeatPart == l or os.clock() - B > 3;
                end;
                L._boardWhy = string.format("walk%.1f near%.1f sit%.1f d%.0f", A, y, os.clock() - B, ((o.Position - l.Position)).Magnitude);
                return M.SeatPart == l;
            end;
            f = RH_F(6247, f);
            RH_P(6276, function()
                (getgenv()).RH_route = S;
                (getgenv()).RH_bodyOf = L.bodyOf;
            end);
            local function Z(c)
                local l = h();
                if not l then
                    local c = ((tostring(u:GetAttribute("Boats") or ""))):match("([^,]+)$");
                    if not c or c == "" then
                        return false, "ยังไม่มีเรือ";
                    end;
                    A("boat", c);
                    local j = os.clock();
                    repeat
                        task.wait(0.3);
                        l = h();
                    until l or os.clock() - j > 8;
                    if not l then
                        return false, "เรียกเรือไม่ขึ้น";
                    end;
                end;
                local j = os.clock();
                if not f(l) then
                    L._tBoard = os.clock() - j;
                    return false, "ขึ้นเรือไม่ได้";
                end;
                L._tBoard = os.clock() - j;
                local i = RaycastParams.new();
                i.FilterType = Enum.RaycastFilterType.Include;
                i.FilterDescendantsInstances = {
                    workspace.Terrain,
                };
                i.IgnoreWater = true;
                local function M(c)
                    local l = workspace:Raycast(Vector3.new(c.X, 6, c.Z), Vector3.new(0, -24, 0), i);
                    return l == nil or l.Position.Y <= -3;
                end;
                local o = RaycastParams.new();
                o.FilterType = Enum.RaycastFilterType.Include;
                o.FilterDescendantsInstances = {
                    workspace.Terrain,
                };
                local function C(c)
                    local l = workspace:Raycast(Vector3.new(c.X, 8, c.Z), Vector3.new(0, -30, 0), o);
                    return l == nil or l.Material == Enum.Material.Water;
                end;
                local function B(c)
                    if not c then
                        return c;
                    end;
                    for l = 2, #c - 1, 1 do
                        local j, i, o = c[l - 1], c[l], c[l + 1];
                        local u = Vector3.new(o.X - j.X, 0, o.Z - j.Z);
                        if u.Magnitude > 0.1 then
                            local j = (Vector3.new(-u.Z, 0, u.X)).Unit;
                            local o = M(i) and M or C;
                            if o(i) then
                                local H, p = 0, 0;
                                for c = 2, 16, 2 do
                                    if o(i + j * c) then
                                        H = c;
                                    else
                                        break;
                                    end;
                                end;
                                for c = 2, 16, 2 do
                                    if o(i - j * c) then
                                        p = c;
                                    else
                                        break;
                                    end;
                                end;
                                c[l] = i + j * ((((H - p)) / 2));
                            end;
                        end;
                    end;
                    return c;
                end;
                local y = B(S((l:GetPivot()).Position, c));
                if not y then
                    return false, "ไม่มีทางน้ำไปจุดนั้น (คนละแหล่งน้ำ)";
                end;
                local T = (require(u.PlayerScripts.PlayerModule)):GetControls();
                local R, w = T.GetMoveVector, Vector3.zero;
                T.GetMoveVector = RH_F(6322, function()
                    return w;
                end);
                local b, J, Y = 1, os.clock(), false;
                local I, x = nil, nil;
                local e = {};
                local X = RaycastParams.new();
                X.FilterType = Enum.RaycastFilterType.Include;
                X.FilterDescendantsInstances = {
                    workspace.Terrain,
                };
                X.IgnoreWater = true;
                local function g(c)
                    local l = math.floor(c.X / 4) * 100000 + math.floor(c.Z / 4);
                    if e[l] == nil then
                        local j = workspace:Raycast(Vector3.new(c.X, 6, c.Z), Vector3.new(0, -24, 0), X);
                        e[l] = (j ~= nil and j.Position.Y > -3);
                    end;
                    return e[l];
                end;
                local m, v, V = nil, nil, nil;
                local P, s = (l:GetPivot()).Position, os.clock();
                local Z, K = 0, 0;
                local q = RaycastParams.new();
                q.FilterType = Enum.RaycastFilterType.Exclude;
                q.FilterDescendantsInstances = {
                    l,
                    u.Character,
                };
                q.IgnoreWater = true;
                local d = RaycastParams.new();
                d.FilterType = Enum.RaycastFilterType.Exclude;
                d.FilterDescendantsInstances = {
                    l,
                    u.Character,
                    workspace.Terrain,
                };
                d.IgnoreWater = true;
                q.RespectCanCollide = true;
                d.RespectCanCollide = true;
                local r = nil;
                local k = {};
                local Q, z = {}, 0;
                local function t(c)
                    local l = (Vector3.new(y[b].X - c.X, 0, y[b].Z - c.Z)).Magnitude;
                    for c = b, #y - 1, 1 do
                        l += (Vector3.new(y[c + 1].X - y[c].X, 0, y[c + 1].Z - y[c].Z)).Magnitude;
                    end;
                    return l;
                end;
                local N, E, a = math.huge, os.clock(), 0;
                local F, D, G, ch, Hh = nil, 0, false, 0, false;
                local function ph(l)
                    RH_P(6362, function()
                        local j = string.char(10);
                        local i = os.date("%H:%M:%S ") .. (string.format("to %d,%d %s", c.X, c.Z, l) .. (j .. ("  " .. (table.concat(Q, j .. "  ", math.max(1, #Q - 24)) .. j))));
                        if isfile("rh_sailtrace.txt") then
                            appendfile("rh_sailtrace.txt", i);
                        else
                            writefile("rh_sailtrace.txt", i);
                        end;
                    end);
                end;
                local Oh = 0;
                local function lh(j, i, M, o)
                    local C = os.clock();
                    K += 1;
                    if j ~= "noprog" then
                        ph(j .. ("#" .. K));
                    end;
                    k[#k + 1] = string.format("%d,%d c%d %s a%.0f", i.X, i.Z, U(W(i)), j, math.deg(M));
                    local u = (l:GetPivot()).Position;
                    w = Vector3.new(0, 0, 1);
                    local A = os.clock();
                    repeat
                        task.wait(0.05);
                    until (((l:GetPivot()).Position - u)).Magnitude > 8 or os.clock() - A > 1.8;
                    local L = (((l:GetPivot()).Position - u)).Magnitude;
                    if L < 2 then
                        w = Vector3.new(o >= 0 and -1 or 1, 0, -0.35);
                        task.wait(1.2);
                    end;
                    w = Vector3.zero;
                    task.wait(0.3);
                    k[#k] = k[#k] .. string.format(" back%.0f", L);
                    local n = B(S((l:GetPivot()).Position, c));
                    if n then
                        y, b = n, 1;
                    end;
                    P, s, m, v, r, V = (l:GetPivot()).Position, os.clock(), nil, nil, nil, nil;
                    N, E = math.huge, os.clock();
                    Oh += (os.clock() - C) + ((j == "noprog" and 12 or 7));
                end;
                local function jh()
                    local j = (l:GetPivot()).Position;
                    if not ((j.X > -40 and (j.X < -6 and (j.Z > 184 and j.Z < 208)))) then
                        return;
                    end;
                    local i = (l:GetPivot()).LookVector;
                    local function M(c)
                        local l = workspace:Raycast(j + Vector3.new(0, 1, 0), c * 16, d);
                        return l and ((l.Position - j)).Magnitude or 16;
                    end;
                    local o = M(i) >= M(-i) and -1 or 1;
                    w = Vector3.new(0, 0, o * 0.6);
                    local C = os.clock();
                    repeat
                        task.wait(0.05);
                        j = (l:GetPivot()).Position;
                    until not ((j.X > -40 and (j.X < -6 and (j.Z > 184 and j.Z < 208)))) or os.clock() - C > 3;
                    w = Vector3.zero;
                    task.wait(0.3);
                    local u = B(S((l:GetPivot()).Position, c));
                    if u then
                        y, b = u, 1;
                    end;
                end;
                L._sailing = true;
                local ih, Mh = RH_P(6409, function()
                    jh();
                    local c = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                    while n and os.clock() - J < 240 do
                        task.wait();
                        if not ((l.Parent and (c and (c.SeatPart and c.SeatPart:IsDescendantOf(l))))) then
                            error("ลงจากเรือระหว่างขับ");
                        end;
                        if L._cancelReq then
                            error("หยุดโดยผู้ใช้");
                        end;
                        local j = l:GetPivot();
                        local i = j.Position;
                        local M = math.clamp(U(W(i)) * 6, 7, 18);
                        local function o(c)
                            local l, j = y[c], y[c + 1];
                            local M = Vector3.new(j.X - l.X, 0, j.Z - l.Z);
                            local o = Vector3.new(i.X - l.X, 0, i.Z - l.Z);
                            return M.Magnitude > 0.1 and (o.Magnitude < 40 and o:Dot(M.Unit) > 0);
                        end;
                        while b < #y and ((((Vector3.new(y[b].X - i.X, 0, y[b].Z - i.Z))).Magnitude < M or o(b))) do
                            b += 1;
                        end;
                        local C = b;
                        do
                            local function c(c)
                                local l = Vector3.new(c.X - i.X, 0, c.Z - i.Z);
                                if l.Magnitude > 60 then
                                    return false;
                                end;
                                for c = 1, math.max(1, math.floor(l.Magnitude / 4)), 1 do
                                    local j = i + l * (((c * 4) / math.max(l.Magnitude, 1)));
                                    local M = (Vector3.new(-l.Z, 0, l.X)).Unit * 4;
                                    if U(W(j)) < ((c * 4 <= 8 and 1 or 2)) or (c * 4 > 8 and (((g(j) or g(j + M)) or g(j - M)))) then
                                        return false;
                                    end;
                                end;
                                return true;
                            end;
                            for H = math.min(#y, b + 14), b + 1, -1 do
                                if c(y[H]) then
                                    C = H;
                                    break;
                                end;
                            end;
                        end;
                        local u = Vector3.new(y[C].X - i.X, 0, y[C].Z - i.Z);
                        if C == #y and u.Magnitude < 10 then
                            Y = true;
                            break;
                        end;
                        if C == #y and u.Magnitude < 22 then
                            I = I or os.clock();
                            if os.clock() - I > 4 then
                                Y = true;
                                break;
                            end;
                        else
                            I = nil;
                        end;
                        do
                            local c = l.PrimaryPart and l.PrimaryPart.AssemblyLinearVelocity.Magnitude or 0;
                            if C == #y and (u.Magnitude < 35 and c < 2) then
                                x = x or os.clock();
                                if os.clock() - x > 3 then
                                    Y = true;
                                    break;
                                end;
                            else
                                x = nil;
                            end;
                        end;
                        local A = (Vector3.new(j.LookVector.X, 0, j.LookVector.Z)).Unit;
                        local n = math.atan2((A:Cross(u.Unit)).Y, A:Dot(u.Unit));
                        local B = l.PrimaryPart and l.PrimaryPart.AssemblyAngularVelocity.Y or 0;
                        local T = math.clamp(-n * 1.2 + B * 0.45, -1, 1);
                        local R = math.clamp(1 - math.abs(n) / 1, 0.15, 1);
                        if C == #y then
                            R = math.min(R, math.clamp(u.Magnitude / 40, 0.15, 1));
                        end;
                        R = math.min(R, 0.4 + 0.2 * U(W(i)));
                        if C < #y then
                            local c = Vector3.new(y[C + 1].X - y[C].X, 0, y[C + 1].Z - y[C].Z);
                            if c.Magnitude > 0.1 then
                                local l = math.acos(math.clamp(u.Unit:Dot(c.Unit), -1, 1));
                                R = math.min(R, math.clamp(0.3 + u.Magnitude / ((25 + 30 * l)), 0.3, 1) - (0.15 * l) / math.pi);
                            end;
                        end;
                        local e = i + Vector3.new(0, 2, 0);
                        local X = math.max(14, ((l.PrimaryPart and l.PrimaryPart.AssemblyLinearVelocity.Magnitude or 0)) * 0.8);
                        local function S(c, l)
                            local j = workspace:Raycast(e, c * X, l or q);
                            return j and ((j.Position - e)).Magnitude or X;
                        end;
                        local h = S(A, d);
                        if h < X then
                            local c, l = (CFrame.Angles(0, math.rad(35), 0)):VectorToWorldSpace(A), (CFrame.Angles(0, math.rad(-35), 0)):VectorToWorldSpace(A);
                            local j = S(c, d) >= S(l, d) and c or l;
                            T = math.clamp(-math.atan2((A:Cross(j)).Y, A:Dot(j)) * 1.8, -1, 1);
                            R = math.min(R, math.clamp(h / X, 0.3, 1));
                            Z += 1;
                        end;
                        do
                            local c, l = S((CFrame.Angles(0, math.rad(65), 0)):VectorToWorldSpace(A)), S((CFrame.Angles(0, math.rad(-65), 0)):VectorToWorldSpace(A));
                            local j = math.min(c, l);
                            if j < 12 then
                                T = math.clamp(T + math.clamp(((l - c)) / 12, -1, 1) * 0.35, -1, 1);
                                if j < 5 then
                                    R = math.min(R, 0.45);
                                end;
                            end;
                        end;
                        local f = math.atan2(-j.LookVector.X, -j.LookVector.Z);
                        local K = V and math.abs((((f - V) + math.pi)) % ((2 * math.pi)) - math.pi) or 0;
                        if (not m or ((i - m)).Magnitude > 3) or K > math.rad(15) then
                            m, V, v = i, f, os.clock();
                        end;
                        local k = false;
                        do
                            local c = l.PrimaryPart and l.PrimaryPart.AssemblyLinearVelocity.Magnitude or 0;
                            for l = b, math.min(#y - 1, b + 6), 1 do
                                local j = (l == b) and i or y[l - 1];
                                local M = Vector3.new(y[l].X - j.X, 0, y[l].Z - j.Z);
                                local o = Vector3.new(y[l + 1].X - y[l].X, 0, y[l + 1].Z - y[l].Z);
                                if M.Magnitude > 0.5 and o.Magnitude > 0.5 then
                                    local j = math.acos(math.clamp(M.Unit:Dot(o.Unit), -1, 1));
                                    if j > math.rad(30) then
                                        local M = (Vector3.new(y[l].X - i.X, 0, y[l].Z - i.Z)).Magnitude;
                                        local o = 6 + M * ((j > math.rad(60) and 0.3 or 0.5));
                                        if c > o then
                                            R = math.min(R, 0.1);
                                            k = k or c > o + 5;
                                        end;
                                    end;
                                end;
                            end;
                        end;
                        if math.abs(n) > math.rad(60) then
                            Hh = true;
                        elseif math.abs(n) < math.rad(35) then
                            Hh = false;
                        end;
                        if k then
                            w = Vector3.new(T, 0, 0.5);
                        elseif math.abs(n) > math.rad(100) and U(W(i)) <= 1 then
                            local c = -A;
                            local l = math.atan2((c:Cross(u.Unit)).Y, c:Dot(u.Unit));
                            T, R = math.clamp(l * 1.2, -1, 1), 0;
                            w = Vector3.new(T, 0, 0.55);
                        elseif Hh then
                            T, R = (n > 0 and 1 or -1), 0;
                            local c = math.atan2(-j.LookVector.X, -j.LookVector.Z);
                            if not F then
                                F, D = os.clock(), c;
                            end;
                            if os.clock() - F > 1 then
                                if math.abs((((c - D) + math.pi)) % ((2 * math.pi)) - math.pi) < math.rad(4) then
                                    G = not G;
                                    ch += 1;
                                end;
                                F, D = os.clock(), c;
                            end;
                            w = G and Vector3.new(-T, 0, -0.45) or Vector3.new(T, 0, 0.7);
                        else
                            w = Vector3.new(T, 0, -R);
                        end;
                        if not Hh then
                            F = nil;
                        end;
                        if os.clock() - z >= 1 then
                            z = os.clock();
                            Q[#Q + 1] = string.format("%.0f %d,%d yaw%.0f i%d/%d aim%d(%d,%d) ang%.0f st%.2f thr%.2f fwd%.0f brake%s mv%.1f,%.1f v%.1f rem%.0f c%d piv%s/%d", os.clock() - J, i.X, i.Z, math.deg(math.atan2(-j.LookVector.X, -j.LookVector.Z)), b, #y, C, y[C].X, y[C].Z, math.deg(n), T, R, h, tostring(k), w.X, w.Z, l.PrimaryPart and l.PrimaryPart.AssemblyLinearVelocity.Magnitude or -1, t(i), U(W(i)), tostring(G), ch);
                            if #Q > 60 then
                                table.remove(Q, 1);
                            end;
                        end;
                        do
                            local c = t(i);
                            if c < N - 6 then
                                N, E = c, os.clock();
                            end;
                            if os.clock() - E > 12 then
                                a += 1;
                                ph("noprog#" .. a);
                                if a >= 3 then
                                    error("เรือไม่คืบ 3 ครั้ง (วนที่ " .. (math.floor(i.X) .. ("," .. (math.floor(i.Z) .. ")"))));
                                end;
                                lh("noprog", i, n, T);
                                continue;
                            end;
                        end;
                        local Oh = l.PrimaryPart and l.PrimaryPart.AssemblyLinearVelocity.Magnitude or 99;
                        if R >= 0.3 and (Oh < 1.5 and os.clock() - J > 2) then
                            r = r or os.clock();
                        else
                            r = nil;
                        end;
                        if r and os.clock() - r > 1.2 then
                            lh("push", i, n, T);
                            continue;
                        end;
                        if os.clock() - s > 3 then
                            if ((i - P)).Magnitude < 3 and (os.clock() - J > 4 and ((R >= 0.3 or os.clock() - ((v or J)) > 6))) then
                                lh("still", i, n, T);
                                continue;
                            end;
                            P, s = i, os.clock();
                        end;
                    end;
                end);
                w = Vector3.zero;
                task.wait(0.5);
                T.GetMoveVector = R;
                if not ih or not Y then
                    ph("fail " .. tostring(Mh));
                end;
                L._sailing = false;
                if not ih then
                    RH_P(6577, function()
                        (getgenv()).RH_sailStat = {
                            stucks = K,
                            lost = Oh,
                            bumps = table.concat(k, " | "),
                        };
                    end);
                    return false, tostring(Mh);
                end;
                RH_P(6578, function()
                    (getgenv()).RH_sailStat = {
                        dodges = Z,
                        stucks = K,
                        wp = #y,
                        bumps = table.concat(k, " | "),
                        lost = Oh,
                    };
                end);
                if #k > 0 then
                    RH_P(6580, function()
                        local l = os.date("%H:%M:%S ") .. (string.format("to %d,%d bumps %s", c.X, c.Z, table.concat(k, " | ")) .. string.char(10));
                        if isfile("rh_bumps.txt") then
                            appendfile("rh_bumps.txt", l);
                        else
                            writefile("rh_bumps.txt", l);
                        end;
                    end);
                end;
                return Y, Y and string.format("ถึงแล้ว %.0f วิ", os.clock() - J) or "ขับไม่ถึงใน 4 นาที";
            end;
            Z = RH_F(6278, Z);
            local K, k = {}, {};
            local Q = Bg();
            for c, l in ipairs(Gg) do
                if type(l) == "table" and (l.id and (l.x and (l.z and l.zone ~= "cave"))) then
                    local c = ((Q[l.zone] and "" or "🔒 ")) .. (((eh(l.x, l.z, 0) and "⛔ " or "")) .. (ug("spot." .. l.id, l.id) .. (" · " .. ((ng[l.zone] or tostring(l.zone))))));
                    K[#K + 1] = c;
                    k[c] = l;
                end;
            end;
            table.sort(K, function(c, l)
                local j, i = k[c], k[l];
                if j.zone ~= i.zone then
                    return tostring(j.zone) < tostring(i.zone);
                end;
                return c < l;
            end);
            local t = K[1];
            local function N(c)
                local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                if not ((l and c)) then
                    return nil;
                end;
                local j = Vector3.new(c.x, 0, c.z);
                local i = (Vector3.new(j.X - l.Position.X, 0, j.Z - l.Position.Z)).Magnitude;
                local M = i / 16;
                local o = L.bodyOf and L.bodyOf(j);
                local C = tostring(u:GetAttribute("Boats") or "") ~= "";
                local A, n;
                if o and C then
                    A, n = L.bestCall(o, l.Position, j);
                end;
                if A then
                    n = n + 12;
                end;
                local B = u.Character:FindFirstChildOfClass("Humanoid");
                local y = h();
                if y and (B and (B.SeatPart and L.bodyOf((y:GetPivot()).Position) == o)) then
                    return {
                        mode = "sail",
                        t = i / 25,
                        txt = string.format("อยู่บนเรือแล้ว ขับไป ~%d วิ", i / 25),
                    };
                end;
                if A and n < M then
                    local c = (Vector3.new(A.X - l.Position.X, 0, A.Z - l.Position.Z)).Magnitude;
                    return {
                        mode = "boat",
                        t = n,
                        txt = string.format("เดินไปริมน้ำ %d ม. → เรียกเรือ → ขับไป · รวม ~%d วิ", c * 0.28, n),
                    };
                end;
                return {
                    mode = "walk",
                    t = M,
                    txt = string.format("เดินไปตกจากฝั่ง %d ม. · ~%d วิ%s", i * 0.28, M, C and "" or " (ไม่มีเรือ)"),
                };
            end;
            L.goTo = RH_F(6616, function(c)
                local l = N(c);
                if not l then
                    return false, "ตัวละครยังไม่พร้อม";
                end;
                if not (Bg())[c.zone] then
                    return false, "โซนนี้ยังล็อก ต้องรีเบิร์ธเพิ่ม";
                end;
                if eh(c.x, c.z, 0) and not L.Poach then
                    return false, "เขตห้ามตก (นา/บ่อวัด มีคนเฝ้า) · เปิดสวิตช์ ตกในเขตห้าม ก่อนถ้าจะไป";
                end;
                do
                    local l = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                    local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                    local i = j and (Vector3.new(c.x - j.Position.X, 0, c.z - j.Position.Z)).Magnitude >= 150;
                    if L.BoatWarp and (L.boatWarp and (L.boatCall and (l and (j and (i and os.clock() - ((L._warpT or -1000000000)) >= 60))))) then
                        if not l.SeatPart then
                            local c = h();
                            if not ((c and (((c:GetPivot()).Position - j.Position)).Magnitude < 80)) then
                                local l = ((tostring(u:GetAttribute("Boats") or ""))):match("([^,]+)$");
                                if l and l ~= "" then
                                    s("เรือ", "เรียกเรือมาวาร์ป...");
                                    if c then
                                        A("boatAway");
                                        local c = os.clock();
                                        repeat
                                            task.wait(0.2);
                                        until not h() or os.clock() - c > 4;
                                    end;
                                    (getgenv()).RH_lastMsg = nil;
                                    A("boat", l);
                                    local j = os.clock();
                                    repeat
                                        task.wait(0.3);
                                        c = h();
                                    until ((c and c:FindFirstChild("DriverSeat")) or (getgenv()).RH_lastMsg == "garage.noWater") or os.clock() - j > 6;
                                end;
                            end;
                            if c and (((c:GetPivot()).Position - j.Position)).Magnitude < 80 then
                                RH_P(6639, f, c);
                            end;
                        end;
                        if l.SeatPart then
                            local l, j = L.boatWarp(Vector3.new(c.x, 0, c.z));
                            L._warpWhy = j;
                            if l then
                                return L.boatCall(c);
                            end;
                        else
                            L._warpWhy = "board failed (" .. (tostring((getgenv()).RH_lastMsg) .. ")");
                        end;
                    end;
                end;
                local j = Vector3.new(c.x, 0, c.z);
                local M = u.Character.HumanoidRootPart;
                local function o(c)
                    return (Vector3.new(c.X - j.X, 0, c.Z - j.Z)).Magnitude;
                end;
                if l.mode ~= "walk" then
                    s("ไปจุดตกปลา", l.txt);
                    if l.mode == "sail" or (L.boatCall and L.boatCall(c)) then
                        local l, i = Z(j);
                        local M = h();
                        if M and o((M:GetPivot()).Position) <= math.max(25, ((c.r or 20)) + 5) then
                            return true, "ถึงแล้ว (" .. (tostring(i) .. ")");
                        end;
                        return false, "เรือไปไม่ถึง: " .. (tostring(i) .. string.format(" · ห่าง %d สตั๊ด", M and o((M:GetPivot()).Position) or -1));
                    end;
                    q:Notify("ไปจุดตกปลา", "เรียกเรือที่น้ำผืนนั้นไม่ขึ้น (" .. (L.msgTh((getgenv()).RH_lastMsg or "?") .. ") เดินไปแทน"), 5, B.Bad);
                end;
                s("ไปจุดตกปลา", "เดินไปตกจากฝั่ง");
                local C = l2(c);
                if not C then
                    return false, "หาฝั่งที่ยืนตกไม่ได้ใกล้จุดนี้";
                end;
                Gh(C, 240);
                if M and (u.Character and not M:IsDescendantOf(u.Character)) then
                    M = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or M;
                end;
                if i and (u.Character and not i:IsDescendantOf(u.Character)) then
                    i = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or i;
                end;
                if o(M.Position) <= ((c.r or 20)) + 20 then
                    return true, "ถึงแล้ว (ยืนตกจากฝั่ง)";
                end;
                if l.mode == "walk" and (tostring(u:GetAttribute("Boats") or "") ~= "" and L.boatCall) then
                    q:Notify("ไปจุดตกปลา", "เดินไปไม่ถึง เปลี่ยนเป็นเรียกเรือ", 4, B.AccentHi);
                    s("ไปจุดตกปลา", "เดินไม่ถึง → เรียกเรือ");
                    if L.boatCall(c) then
                        local l, i = Z(j);
                        local M = h();
                        if M and o((M:GetPivot()).Position) <= math.max(25, ((c.r or 20)) + 5) then
                            return true, "ถึงแล้ว (" .. (tostring(i) .. ")");
                        end;
                    end;
                end;
                return false, string.format("เดินไปไม่ถึง · ห่าง %d สตั๊ด", o(M.Position));
            end);
            L.ui.boat:AddDropdown({
                Name = "ไปที่",
                Flag = "RH_GoTo",
                Options = K,
                Default = t,
                Callback = RH_F(6679, function(c)
                    t = c;
                end),
            });
            local E = L.ui.boat:AddLabel("แผน: -");
            RH_spawn(6681, function()
                while n do
                    if L.ui.main.Page.Visible then
                        local c, l = RH_P(6681, N, k[t]);
                        E:Set("แผน: " .. ((c and (l and l.txt) or "-")));
                    end;
                    task.wait(2);
                end;
            end);
            L.ui.boat:AddButton({
                Name = "ไปเลย",
                Callback = L.jobBtn("ไปจุดตกปลา", function()
                    RH_spawn(6683, function()
                        local c = k[t];
                        if not c then
                            return;
                        end;
                        if qh then
                            q:Notify("ไปจุดตกปลา", "รอให้งาน '" .. (tostring(((q.Status or {})).title or "อื่น") .. "' จบก่อน..."), 4, B.AccentHi);
                            z(0);
                            RH_P(6688, function()
                                RH_fire(o, 6688, "cancel");
                            end);
                            local c = os.clock();
                            repeat
                                task.wait(0.2);
                            until not qh or os.clock() - c > 10;
                            if qh then
                                q:Notify("ไปจุดตกปลา", "ยังทำ '" .. (tostring(((q.Status or {})).title) .. "' อยู่ · ปิดสวิตช์นั้นหรือรอแล้วกดใหม่"), 6, B.Bad);
                                return;
                            end;
                        end;
                        if d() ~= "idle" then
                            RH_fire(o, 6692, "cancel");
                            task.wait(0.8);
                        end;
                        qh = true;
                        L._busyBy = "goTo";
                        local l, j, i = RH_P(6694, L.goTo, c);
                        qh = false;
                        local M, C = l and j == true, l and i or ("ผิดพลาด: " .. tostring(j));
                        s(M and "ถึงจุดตกปลา" or "ไปไม่ถึง", tostring(C), M and B.Good or B.Bad);
                        q:Notify("ไปจุดตกปลา", tostring(C), 6, M and B.Good or B.Bad);
                    end);
                end),
            });
            L.goHome = RH_F(6703, function()
                local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                local l = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                if not ((c and l)) then
                    return false, "ตัวละครยังไม่พร้อม";
                end;
                local j;
                RH_P(6709, function()
                    j = (workspace.Town.Plots["Plot" .. tostring(r("Plot"))]:GetPivot()).Position;
                end);
                if not j then
                    RH_P(6710, function()
                        for c, l in ipairs({
                            "HomeTank",
                            "FishTank",
                        }) do
                            for c, l in ipairs((game:GetService("CollectionService")):GetTagged(l)) do
                                if l:IsA("Model") and (tostring(l:GetAttribute("Plot")) == tostring(r("Plot")) and l:GetAttribute("Kind") ~= "pond") then
                                    j = j or (l:GetPivot()).Position;
                                end;
                            end;
                        end;
                    end);
                end;
                j = j or L.homePos();
                if not j then
                    return false, "หาบ้านไม่เจอ (ยังไม่มีที่ดิน?)";
                end;
                local i = (Vector3.new(j.X - c.Position.X, 0, j.Z - c.Position.Z)).Magnitude;
                if i < 25 then
                    return true, "อยู่บ้านแล้ว";
                end;
                local M = i / 16;
                local o = "เดิน";
                if l.SeatPart then
                    o = "ขับเรือไปขึ้นฝั่งใกล้บ้าน แล้วเดิน";
                elseif tostring(r("Boats") or "") ~= "" and (i > 250 and (L.bodyOf and L.bestCall)) then
                    local l = L.bodyOf(j);
                    local i, C = nil, nil;
                    if l then
                        i, C = L.bestCall(l, c.Position, j);
                    end;
                    if i and C + 15 < M then
                        o = string.format("เดินไปริมน้ำ → เรียกเรือ → ขับไปใกล้บ้าน (~%d วิ แทนเดิน %d วิ)", C + 15, M);
                        s("กลับบ้าน", o);
                        if L.boatCall({
                            id = "home",
                            x = j.X,
                            z = j.Z,
                            r = 20,
                        }) then
                            RH_P(6729, L._sailNear, j);
                        else
                            o = "เรียกเรือไม่ขึ้น เดินแทน";
                        end;
                    end;
                end;
                s("กลับบ้าน", o);
                q:Notify("กลับบ้าน", o .. string.format(" · %d studs", i), 5, B.AccentHi);
                Gh(j, math.max(120, M * 2 + 30));
                if c and (u.Character and not c:IsDescendantOf(u.Character)) then
                    c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
                end;
                if l and (u.Character and not l:IsDescendantOf(u.Character)) then
                    l = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or l;
                end;
                local C = (Vector3.new(j.X - c.Position.X, 0, j.Z - c.Position.Z)).Magnitude;
                RH_P(6737, function()
                    (getgenv()).RH_homeHow = o;
                end);
                return C < 30, C < 30 and "ถึงบ้านแล้ว" or string.format("ไปไม่ถึง ห่าง %d สตั๊ด", C);
            end);
            if not L.ui.quick then
                RH_P(6741, function()
                    L.ui.house:AddButton({
                        Name = "กลับบ้านตอนนี้",
                        Desc = "เลือกเดินหรือเรือที่เร็วสุด",
                        Callback = L.jobBtn("กลับบ้าน", function()
                            RH_spawn(6742, function()
                                if qh then
                                    q:Notify("กลับบ้าน", "รอให้งาน '" .. (tostring(((q.Status or {})).title or "อื่น") .. "' จบก่อน..."), 4, B.AccentHi);
                                    z(0);
                                    RH_P(6745, function()
                                        RH_fire(o, 6745, "cancel");
                                    end);
                                    local c = os.clock();
                                    repeat
                                        task.wait(0.2);
                                    until not qh or os.clock() - c > 10;
                                    if qh then
                                        q:Notify("กลับบ้าน", "ยังทำ '" .. (tostring(((q.Status or {})).title) .. "' อยู่ · ปิดออโต้ก่อนแล้วกดใหม่"), 6, B.Bad);
                                        return;
                                    end;
                                end;
                                if d() ~= "idle" then
                                    RH_fire(o, 6749, "cancel");
                                    task.wait(0.8);
                                end;
                                local c = L.Auto;
                                if c and (q._tg and q._tg.RH_Auto) then
                                    q._tg.RH_Auto:Set(false);
                                end;
                                qh = true;
                                L._busyBy = "goHome";
                                local l = os.clock();
                                local j, i, M = RH_P(6754, L.goHome);
                                qh = false;
                                local C, u = j and i == true, j and M or ("ผิดพลาด: " .. tostring(i));
                                u = tostring(u) .. (string.format(" (%d วิ)", os.clock() - l) .. ((c and " · ปิดออโต้ไว้ให้ เปิดใหม่เมื่อพร้อม" or "")));
                                s(C and "ถึงบ้าน" or "กลับบ้านไม่ถึง", u, C and B.Good or B.Bad);
                                q:Notify("กลับบ้าน", u, 6, C and B.Good or B.Bad);
                            end);
                        end),
                    });
                end);
            end;
            local function a(c)
                local l, j;
                for i, M in pairs(x) do
                    if M >= 2 then
                        local M, o = R + ((i % b)) * T, w + math.floor(i / b) * T;
                        local C = ((M - c.X)) ^ 2 + ((o - c.Z)) ^ 2;
                        if not j or C < j then
                            l, j = Vector3.new(M, 0, o), C;
                        end;
                    end;
                end;
                return l;
            end;
            L._dockFor = a;
            local function F()
                if not h() then
                    return {};
                end;
                RH_fire(o, 6778, "tankOpen", "boat");
                task.wait(0.6);
                RH_P(6780, function()
                    u.PlayerGui.SafeUI.Enabled = false;
                end);
                return (lh and (lh.slot == "boat" and lh.fish)) or {};
            end;
            L._busy = function()
                return qh;
            end;
            L._boatSell = RH_F(6784, function()
                local l = h();
                local j;
                for c, l in ipairs(workspace:GetDescendants()) do
                    if l:IsA("ProximityPrompt") and l:GetAttribute("Shop") == "sell" then
                        j = l;
                        break;
                    end;
                end;
                local i = j and cg(j);
                if not i then
                    RH_P(6789, function()
                        i = c.Landmarks.sell.Value;
                    end);
                end;
                if not ((l and i)) then
                    Qh("sell", "ไม่เจอเรือหรือเคาน์เตอร์ขาย");
                    return;
                end;
                L._boatSpot = (l:GetPivot()).Position;
                if L.BoatWarp and (L.warpTrip and ((L._boatSpot - i)).Magnitude > 250) then
                    L.warpTrip(i);
                    qh = true;
                end;
                local M, C = Z(a(i));
                if not M then
                    Qh("sell", "ขับเรือเข้าท่าไม่ได้: " .. tostring(C));
                    return;
                end;
                L._mustLand = true;
                RH_P(6796, Dg);
                L._mustLand = nil;
                if ((tonumber(u:GetAttribute("BoatBox")) or 0)) > 0 and f(l) then
                    local c = F();
                    for c, l in ipairs(c) do
                        RH_fire(o, 6800, "tankOut", {
                            slot = "boat",
                            uid = l.uid,
                        });
                        task.wait(0.35);
                    end;
                    task.wait(0.8);
                    L._mustLand = true;
                    RH_P(6802, Dg);
                    L._mustLand = nil;
                end;
            end);
            L._boatBack = RH_F(6805, function()
                local c = h();
                if L._boatSpot and (L.BoatWarp and L.warpTrip) then
                    L.warpTrip(L._boatSpot);
                    qh = true;
                    c = h();
                end;
                if c and (f(c) and L._boatSpot) then
                    Z(L._boatSpot);
                end;
            end);
            RH_P(6810, function()
                (getgenv()).RH_sail = Z;
                (getgenv()).RH_route = S;
            end);
            L._sail = Z;
            L._boatLook = RH_F(6812, function()
                local c = h();
                local l = c and c:GetPivot();
                return l and (l.Position + l.LookVector * 25);
            end);
            L._boatChase = RH_F(6814, function(c, l, j)
                local i = h();
                if not i then
                    return false;
                end;
                local M = (i:GetPivot()).Position;
                local o = Vector3.new(M.X, 0, M.Z);
                local C, u, A = os.clock(), nil, nil;
                for c, j in ipairs(c) do
                    local i = Vector3.new(j.p.X, 0, j.p.Z);
                    local M, L = ((i - o)).Magnitude, C - j.t;
                    if L < 15 and (M > l + 12 and (M < 300 and (L + M / 28 < 20 and (not eh(i.X, i.Z, 10) and ((not A or M < A)))))) then
                        u, A = i, M;
                    end;
                end;
                if not u then
                    return false;
                end;
                local L = ((o - u)).Unit;
                for c, l in ipairs({
                    l,
                    l - 8,
                    l + 8,
                    12,
                }) do
                    local i = u + L * l;
                    if U(W(i)) >= 1 then
                        local c = S(o, i);
                        local l = 0;
                        if c then
                            for j = 2, #c, 1 do
                                l += ((c[j] - c[j - 1])).Magnitude;
                            end;
                        end;
                        if c and l < A * 1.5 + 30 then
                            j();
                            local c = os.clock();
                            local M, o = Z(i);
                            RH_P(6836, function()
                                if not isfile("rh_boat.txt") then
                                    writefile("rh_boat.txt", "");
                                end;
                                appendfile("rh_boat.txt", string.format("%s chase d=%.0f path=%.0f ok=%s %.1fs %s", os.date("%H:%M:%S"), A, l, tostring(M), os.clock() - c, tostring(o)));
                            end);
                            return M;
                        end;
                    end;
                end;
                return false;
            end);
            L._boatNudge = RH_F(6844, function(c)
                local l = h();
                if not l then
                    return false;
                end;
                local j = l:GetPivot();
                local i = Vector3.new(j.Position.X, 0, j.Position.Z);
                local M, o = W(i);
                local C = {};
                for l = -8, 8, 1 do
                    for u = -8, 8, 1 do
                        if U(M + u, o + l) >= 2 then
                            local A = Vector3.new(R + ((M + u)) * T, 0, w + ((o + l)) * T);
                            local L = ((A - i)).Magnitude;
                            if L >= 32 and (L <= 64 and c(A)) then
                                C[#C + 1] = {
                                    p = A,
                                    d = L,
                                    s = math.abs(L - 40) - ((A - i)).Unit:Dot(j.LookVector) * 15,
                                };
                            end;
                        end;
                    end;
                end;
                table.sort(C, function(c, l)
                    return c.s < l.s;
                end);
                local u = os.clock();
                for c = 1, math.min(5, #C), 1 do
                    local l = S(i, C[c].p);
                    local j = 0;
                    if l then
                        for c = 2, #l, 1 do
                            j += ((l[c] - l[c - 1])).Magnitude;
                        end;
                    end;
                    if l and j < C[c].d * 1.8 + 16 then
                        local l, j = Z(C[c].p);
                        RH_P(6865, function()
                            if not isfile("rh_boat.txt") then
                                writefile("rh_boat.txt", "");
                            end;
                            appendfile("rh_boat.txt", string.format("%s nudge d=%.0f ok=%s %.1fs cands=%d %s why=%s", os.date("%H:%M:%S"), C[c].d, tostring(l), os.clock() - u, #C, tostring(j), tostring(L._relWhy or L._gate)));
                        end);
                        return l, C[c].d;
                    end;
                end;
                RH_P(6869, function()
                    if not isfile("rh_boat.txt") then
                        writefile("rh_boat.txt", "");
                    end;
                    appendfile("rh_boat.txt", string.format("%s nudge none cands=%d", os.date("%H:%M:%S"), #C));
                end);
                return false;
            end);
            L._sailNear = RH_F(6875, function(c)
                local l = h();
                local j = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                local i = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                if not ((l and (j and ((j.SeatPart or (i and (((l:GetPivot()).Position - i.Position)).Magnitude < 80)))))) then
                    return false;
                end;
                local M = (l:GetPivot()).Position;
                local o = L.bodyOf(M);
                if not o then
                    return false;
                end;
                local C = (V()).cells[o] or {};
                local A = math.max(1, math.floor(#C / 4000));
                local n, B = nil, math.huge;
                for l = 1, #C, A do
                    local j = C[l];
                    if ((x[j] or 0)) >= 2 then
                        local l = Vector3.new(R + ((j % b)) * T, 0, w + math.floor(j / b) * T);
                        local i = (Vector3.new(c.X - l.X, 0, c.Z - l.Z)).Magnitude / 16 + (Vector3.new(l.X - M.X, 0, l.Z - M.Z)).Magnitude / 25;
                        if i < B then
                            n, B = l, i;
                        end;
                    end;
                end;
                local y = (Vector3.new(c.X - M.X, 0, c.Z - M.Z)).Magnitude / 16;
                if not n or y - B < 15 then
                    return false;
                end;
                s("เรือ", string.format("ขับเรือไปขึ้นฝั่งใกล้จุดหมาย (ประหยัด ~%d วิ)", y - B));
                local J, Y = Z(n);
                RH_P(6898, function()
                    (getgenv()).RH_sailNear = string.format("%s %s save=%.0f", tostring(J), tostring(Y), y - B);
                end);
                return J;
            end);
            L.boatWarp = RH_F(6904, function(c, l)
                if os.clock() - ((L._warpT or -1000000000)) < 60 then
                    return false, "cooldown";
                end;
                local j = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                local i = h();
                if not ((i and (j and j.SeatPart))) then
                    return false, "not seated";
                end;
                local M;
                for c, l in ipairs(getgc(true)) do
                    if type(l) == "table" and (rawget(l, "model") == i and (type(rawget(l, "st")) == "table" and rawget(l, "hull"))) then
                        M = l;
                        break;
                    end;
                end;
                if not M then
                    return false, "no boat state";
                end;
                local o = M.st;
                if (Vector3.new(c.X - o.x, 0, c.Z - o.z)).Magnitude < 150 then
                    return false, "near";
                end;
                local C = false;
                RH_spawn(6915, function()
                    RH_P(6915, function()
                        u:RequestStreamAroundAsync(Vector3.new(c.X, 5, c.Z), 3);
                    end);
                    C = true;
                end);
                local A = os.clock();
                while not C and os.clock() - A < 2 do
                    task.wait(0.1);
                end;
                task.wait(0.4);
                local n = RaycastParams.new();
                n.FilterType = Enum.RaycastFilterType.Include;
                n.FilterDescendantsInstances = {
                    workspace.Terrain,
                };
                local function B(c, l)
                    local j = workspace:Raycast(Vector3.new(c, 60, l), Vector3.new(0, -120, 0), n);
                    return j and j.Material == Enum.Material.Water;
                end;
                local function y(c, l, j)
                    if not B(c, l) then
                        return false;
                    end;
                    for i = 0, 11, 1 do
                        local M = ((i / 12) * math.pi) * 2;
                        if not B(c + math.cos(M) * j, l + math.sin(M) * j) then
                            return false;
                        end;
                    end;
                    return true;
                end;
                local T;
                for j, i in ipairs({
                    12,
                    6,
                }) do
                    for l = 0, l or 120, (l and 3 or 6) do
                        local j = math.max(1, math.floor(l / 3));
                        for M = 0, j - 1, 1 do
                            local o = ((M / j) * math.pi) * 2;
                            local C, u = c.X + math.cos(o) * l, c.Z + math.sin(o) * l;
                            if y(C, u, i) then
                                T = Vector3.new(C, 0, u);
                                break;
                            end;
                        end;
                        if T then
                            break;
                        end;
                    end;
                    if T then
                        break;
                    end;
                end;
                if not T then
                    return false, "no open water";
                end;
                L._warpT = os.clock();
                o.x, o.z, o.vx, o.vz = T.X, T.Z, 0, 0;
                task.wait(0.6);
                return true;
            end);
            L.warpTrip = RH_F(6937, function(c, l)
                local function j()
                    return u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                end;
                local function i()
                    return u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                end;
                if not ((j() and i())) or tostring(u:GetAttribute("Boats") or "") == "" then
                    return false;
                end;
                local function M(c)
                    L._warpWhy = c;
                    L.tripLog("warpTrip " .. c);
                end;
                while os.clock() - ((L._warpT or -1000000000)) < 60 do
                    if L._cancelReq or not n then
                        return false;
                    end;
                    s("เรือ", string.format("รอวาร์ปพร้อม %d วิ", math.ceil(60 - ((os.clock() - L._warpT)))));
                    qh = true;
                    L._busyBy = "warpWait";
                    task.wait(0.5);
                end;
                if not (j()).SeatPart then
                    local c = h();
                    if not ((c and (((c:GetPivot()).Position - (i()).Position)).Magnitude < 80)) then
                        s("เรือ", "เรียกเรือมาวาร์ป");
                        local l = (i()).Position;
                        local j = L.boatCall({
                            id = "warp",
                            x = l.X,
                            z = l.Z,
                            r = 20,
                        });
                        qh = true;
                        L._busyBy = "warpTrip";
                        if L._cancelReq then
                            return false;
                        end;
                        if not j then
                            M("call failed " .. tostring((getgenv()).RH_lastMsg));
                            return false;
                        end;
                        c = h();
                    end;
                    if not ((c and f(c))) then
                        M("board failed " .. tostring(L._boardWhy));
                        return false;
                    end;
                end;
                RH_P(6961, function()
                    (j()):UnequipTools();
                end);
                s("เรือ", "วาร์ปเรือ");
                task.wait(1);
                local o = (i()).Position;
                local C, A = L.boatWarp(c, l);
                M(tostring(C) .. (" " .. tostring(A)));
                if not C and A ~= "near" then
                    return false;
                end;
                if C then
                    task.wait(1.2);
                    local c = i() and (i()).Position;
                    if not ((c and (j() and (j()).SeatPart))) or ((Vector3.new(c.X - o.X, 0, c.Z - o.Z)).Magnitude < 100) then
                        M(string.format("left behind moved=%.0f seat=%s", c and ((c - o)).Magnitude or -1, tostring(j() and (j()).SeatPart ~= nil)));
                        return false;
                    end;
                end;
                local B = h();
                local y = not l and (B and (L._dockFor and L._dockFor(c)));
                if y and (Vector3.new(y.X - (B:GetPivot()).Position.X, 0, y.Z - (B:GetPivot()).Position.Z)).Magnitude > 20 then
                    RH_P(6975, L._sail, y);
                end;
                return true;
            end);
            L._walkTo = Gh;
            L.SHOP_WATER = Vector3.new(-47, 0, 36);
            L.warpButton = RH_F(6982, function(c, l)
                local j = L.jobBtn(c, function()
                    local function j(l, j)
                        q:Notify(c, l, 6, j and B.Good or B.Bad);
                        s(c, l, j and B.Good or B.Bad);
                    end;
                    local i = 60 - ((os.clock() - ((L._warpT or -1000000000))));
                    if i > 0 then
                        j(string.format("วาปได้อีกใน %d วิ", math.ceil(i)));
                        return;
                    end;
                    if r("Thief") == true then
                        j("กำลังแบกของที่ขโมย วาปไม่ได้ (โดนยึดของ)");
                        return;
                    end;
                    if qh then
                        q:Notify(c, "รอให้งาน '" .. (tostring(((q.Status or {})).title or "อื่น") .. "' จบก่อน..."), 4, B.AccentHi);
                        local l = os.clock();
                        repeat
                            task.wait(0.2);
                        until (not qh or L._cancelReq) or os.clock() - l > 20;
                        if L._cancelReq then
                            return;
                        end;
                        if qh then
                            j("ยังทำ '" .. (tostring(((q.Status or {})).title) .. "' อยู่ ลองใหม่อีกครั้ง"));
                            return;
                        end;
                    end;
                    qh = true;
                    L._busyBy = "warpBtn";
                    z(0);
                    if d() ~= "idle" then
                        RH_fire(o, 6996, "cancel");
                        task.wait(0.8);
                    end;
                    local M = os.clock();
                    local C, u, A = RH_P(6998, l);
                    qh = false;
                    if not C then
                        u, A = false, "ผิดพลาด: " .. tostring(u);
                    end;
                    j(tostring(A) .. string.format(" (%d วิ)", os.clock() - M), u);
                    L.tripLog(string.format("warpBtn %s ok=%s %s %.0fs", c, tostring(u), tostring(A), os.clock() - M));
                end);
                local i = L.ui.quick:AddButton({
                    Name = c,
                    Callback = j,
                });
                L.warpCb = L.warpCb or {};
                L.warpCb[c] = j;
                local M = i and i:FindFirstChildWhichIsA("TextLabel", true);
                if M then
                    RH_spawn(7007, function()
                        while n do
                            local l = 60 - ((os.clock() - ((L._warpT or -1000000000))));
                            local j = l > 0 and string.format(L.L("%s (%d วิ)", "%s (%d s)"), g.tr(c), math.ceil(l)) or g.tr(c);
                            if M.Text ~= j then
                                M.Text = j;
                            end;
                            task.wait(0.25);
                        end;
                    end);
                end;
            end);
            local D = {
                ["not seated"] = "ขึ้นเรือไม่ได้",
                ["no boat state"] = "อ่านสถานะเรือไม่ได้",
                ["no open water"] = "ไม่มีน้ำโล่งพอให้เรือลง",
                cooldown = "รอครบ 60 วิก่อน",
                ["call failed"] = "เรียกเรือไม่ขึ้น",
                ["board failed"] = "ขึ้นเรือไม่ได้",
                ["left behind"] = "เรือไปแต่ตัวไม่ไป",
            };
            local function G()
                local c = tostring(L._warpWhy or "");
                for H, p in pairs(D) do
                    if c:find(H, 1, true) then
                        return p;
                    end;
                end;
                return c;
            end;
            local function ch(c)
                local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                return l and (Vector3.new(c.X - l.Position.X, 0, c.Z - l.Position.Z)).Magnitude or 1000000000;
            end;
            local function Hh()
                return tostring(r("Boats") or "") == "";
            end;
            Hh = RH_F(7012, Hh);
            L.warpButton("วาปไปร้านขายปลา", function()
                local c, l = Vector3.new(-18, 6, 16), "วาปถึงร้าน";
                if Hh() then
                    l = "ยังไม่มีเรือ เดินแทน";
                elseif ch(c) < 150 then
                    l = "อยู่ใกล้ร้านแล้ว เดินแทน";
                elseif not L.warpTrip(L.SHOP_WATER, 40) then
                    if L._cancelReq then
                        return false, "หยุดแล้ว";
                    end;
                    l = G() .. " ไปทางปกติแทน";
                end;
                qh = true;
                L._busyBy = "warpBtn";
                L._mustLand = true;
                local j, i = RH_P(7020, function()
                    if ch(c) < 250 then
                        return Gh(c, 90);
                    end;
                    return L.travel(c);
                end);
                L._mustLand = nil;
                return ch(c) < 15, ((j and (i and "") or "เดินไม่ถึงเคาน์เตอร์ · ")) .. l;
            end);
            L.warpButton("วาปกลับบ้าน", function()
                local c = L.homePond and L.homePond();
                if not c then
                    return false, "ยังไม่มีที่ดิน";
                end;
                local l = "วาปถึงบ่อที่บ้านแล้ว";
                if ch(c) < 150 then
                    l = "อยู่ใกล้บ้านแล้ว เดินแทน";
                elseif Hh() then
                    l = "ยังไม่มีเรือ เดินแทน";
                else
                    L.stream(c, 3);
                    local function j()
                        local c = workspace.Town.Plots:FindFirstChild("Plot" .. tostring(r("Plot")));
                        return c and c:FindFirstChild("Shop");
                    end;
                    j = RH_F(7033, j);
                    local i = os.clock();
                    repeat
                        task.wait(0.2);
                    until (j() and (j()):FindFirstChild("Part_pond")) or os.clock() - i > 4;
                    if j() and not (j()):FindFirstChild("Part_pond") then
                        return false, "บ่อปลาที่บ้านยังไม่ปลดล็อก วาปกลับไม่ได้";
                    end;
                    if L.warpTrip(c, 30) then
                        return ch(c) < 60, l;
                    end;
                    if L._cancelReq then
                        return false, "หยุดแล้ว";
                    end;
                    l = G() .. " ไปทางปกติแทน";
                end;
                qh = true;
                L._busyBy = "warpBtn";
                local j, i = L.goHome();
                return j, l .. (" · " .. tostring(i));
            end);
            L.boatCall = RH_F(7045, function(c)
                if L._cancelReq then
                    return false;
                end;
                local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                local j = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                if L.BoatWarp then
                    local l, j = L.boatWarp(Vector3.new(c.x, 0, c.z));
                    L._warpWhy = j;
                    if l then
                        s("เรือ", "วาร์ปเรือถึงจุดแล้ว");
                    end;
                end;
                local i = h();
                local M = c.id ~= "warp" and ((L.bodyOf(Vector3.new(c.x, 0, c.z)) or L.nearBody(Vector3.new(c.x, 0, c.z)))) or nil;
                local o = M and (i and L.bodyOf((i:GetPivot()).Position) ~= M);
                if l and ((o or (not ((j and j.SeatPart)) and not ((i and (((i:GetPivot()).Position - l.Position)).Magnitude < 60))))) then
                    local j = ((tostring(u:GetAttribute("Boats") or ""))):match("([^,]+)$");
                    local function o()
                        (getgenv()).RH_lastMsg = nil;
                        A("boatAway");
                        local c = os.clock();
                        repeat
                            task.wait(0.2);
                        until not h() or os.clock() - c > 4;
                        (getgenv()).RH_lastMsg = nil;
                        A("boat", j);
                        local function M(c)
                            local j = c and c:FindFirstChild("DriverSeat");
                            return j and (j:FindFirstChildWhichIsA("ProximityPrompt", true) and (((c:GetPivot()).Position - l.Position)).Magnitude < 80);
                        end;
                        local o = os.clock();
                        repeat
                            task.wait(0.3);
                            i = h();
                        until (M(i) or (getgenv()).RH_lastMsg == "garage.noWater") or os.clock() - o > 6;
                        return i ~= nil and (((i:GetPivot()).Position - l.Position)).Magnitude < 80, (getgenv()).RH_lastMsg;
                    end;
                    o = RH_F(7064, o);
                    local C = os.clock();
                    local n = M or L.nearBody(l.Position);
                    local B, y, T = false, "skip", "body " .. tostring(n);
                    if not n or L.bodyOf(l.Position) == n then
                        B, y = o();
                        T = T .. (" call here " .. (tostring(B) .. (" " .. tostring(y))));
                    end;
                    if B and (M and (h() and L.bodyOf(((h()):GetPivot()).Position) ~= M)) then
                        B = false;
                        T = T .. " wrongBody";
                    end;
                    if not B then
                        local j = {};
                        for i = 1, 3, 1 do
                            if (B or not n) or L._cancelReq then
                                break;
                            end;
                            local u, A = L.bestCall(n, l.Position, Vector3.new(c.x, 0, c.z), j);
                            if not u then
                                break;
                            end;
                            j[#j + 1] = u;
                            local R = (l2({
                                id = "call",
                                x = u.X,
                                z = u.Z,
                                r = 12,
                            }) or l2({
                                id = "call",
                                x = u.X,
                                z = u.Z,
                                r = 24,
                            })) or l2({
                                id = "call",
                                x = u.X,
                                z = u.Z,
                                r = 40,
                            });
                            if R then
                                s("เรือ", string.format("เดินไปริมน้ำที่ใกล้สุด (~%d วิ) เพื่อเรียกเรือ", A or 0));
                                qh = true;
                                L._busyBy = "L3544";
                                local c = Gh(R, 120);
                                qh = false;
                                if L._cancelReq then
                                    return false;
                                end;
                                B, y = o();
                                if B and (M and (h() and L.bodyOf(((h()):GetPivot()).Position) ~= M)) then
                                    B = false;
                                    y = "wrongBody";
                                end;
                                T = T .. string.format(" | bank%d %d,%d walk %s %.0fs call %s %s", i, R.X, R.Z, tostring(c), os.clock() - C, tostring(B), tostring(y));
                            else
                                T = T .. string.format(" | bank%d none at %d,%d", i, u.X, u.Z);
                            end;
                        end;
                    end;
                    if not B and (not L._cancelReq and ((not M or M == L.bodyOf(Vector3.new(-40, 0, 196))))) then
                        local c = Vector3.new(-40, 6, 196);
                        s("เรือ", "ไม่มีแม่น้ำใกล้ เดินไปท่าเรือแล้วเรียกเรือ");
                        qh = true;
                        L._busyBy = "L3554";
                        local j = Gh(c, 180);
                        qh = false;
                        B, y = o();
                        T = T .. (" | dock walk " .. (tostring(j) .. (" d=" .. (math.floor(((l.Position - c)).Magnitude) .. (" call " .. (tostring(B) .. (" " .. tostring(y))))))));
                    end;
                    L._tripCall = os.clock() - C;
                    RH_P(7117, function()
                        local c = os.date("%H:%M:%S ") .. ("recall " .. (T .. string.char(10)));
                        if isfile("rh_boat.txt") then
                            appendfile("rh_boat.txt", c);
                        else
                            writefile("rh_boat.txt", c);
                        end;
                    end);
                end;
                local C = h();
                local n = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                if C and (M and L.bodyOf((C:GetPivot()).Position) ~= M) then
                    return false;
                end;
                return (n and n.SeatPart ~= nil) or (C ~= nil and (l ~= nil and (((C:GetPivot()).Position - l.Position)).Magnitude < 80));
            end);
            L._boatRelocate = RH_F(7124, function(c)
                if tostring(u:GetAttribute("Boats") or "") == "" then
                    return false;
                end;
                local l = (L.BoatZone or c) or nil;
                local j = {};
                RH_P(7129, function()
                    j = Bg();
                end);
                local i = ((u.Character and u.Character:FindFirstChild("HumanoidRootPart") or {})).Position or Vector3.zero;
                local M, C = {}, {};
                local A = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                local n = ((A and (A.SeatPart and h()))) and ((h()):GetPivot()).Position or i;
                for c, o in ipairs(Gg) do
                    L._boatReach = L._boatReach or {};
                    local u = o.id and (math.floor(n.X / 400) .. (":" .. (math.floor(n.Z / 400) .. (":" .. o.id))));
                    if type(o) == "table" and (o.id and (o.x and L._boatReach[u] == nil)) then
                        local c, l = RH_P(7142, S, n, Vector3.new(o.x, 0, o.z));
                        L._boatReach[u] = (c and l ~= nil) or false;
                    end;
                    if type(o) == "table" and (o.id and (o.x and (L._boatReach[u] and ((((((o.zone == "canal" or o.zone == "river") or o.zone == "reservoir") or o.zone == "mangrove") or o.zone == "upstream")) and (j[o.zone] == true and (((not l or o.zone == l)) and (o ~= Jh and (not ((L._boatBad or {}))[o.id] and os.clock() - ((c2[o.id] or -1000000000)) > 300)))))))) then
                        M[#M + 1] = o;
                        if (Vector3.new(o.x - i.X, 0, o.z - i.Z)).Magnitude > 150 then
                            C[#C + 1] = o;
                        end;
                    end;
                end;
                if #C > 0 then
                    M = C;
                end;
                if #M == 0 then
                    local c;
                    for i, M in ipairs(Gg) do
                        if type(M) == "table" and (M.id and (((L._boatReach or {}))[math.floor(n.X / 400) .. (":" .. (math.floor(n.Z / 400) .. (":" .. M.id)))] and (j[M.zone] == true and (((not l or M.zone == l)) and (M ~= Jh and not ((L._boatBad or {}))[M.id]))))) then
                            if not c or ((c2[M.id] or -1000000000)) < ((c2[c.id] or -1000000000)) then
                                c = M;
                            end;
                        end;
                    end;
                    if not c then
                        return false;
                    end;
                    M = {
                        c,
                    };
                end;
                local B = M[math.random(1, #M)];
                L.boatCall(B);
                qh = true;
                L._busyBy = "L3563";
                z(0);
                if d() ~= "idle" then
                    RH_fire(o, 7167, "cancel");
                    task.wait(0.8);
                end;
                s("เรือ", "ขับเรือไปตกปลาที่ " .. tostring(B.id));
                local y = os.clock();
                local T, R = Z(Vector3.new(B.x, 0, B.z));
                qh = false;
                RH_P(7172, function()
                    local c = (getgenv()).RH_sailStat or {};
                    local l = string.format("%s %s ok=%s call=%.0fs board=%.0fs sail=%.0fs stucks=%s lost=%.0fs bumps=[%s] %s board[%s]", os.date("%H:%M:%S"), tostring(B.id), tostring(T), L._tripCall or 0, L._tBoard or 0, (os.clock() - y) - ((L._tBoard or 0)), tostring(c.stucks), c.lost or 0, tostring(c.bumps or ""), tostring(R), tostring(L._boardWhy)) .. string.char(10);
                    if isfile("rh_boat_trips.txt") then
                        appendfile("rh_boat_trips.txt", l);
                    else
                        writefile("rh_boat_trips.txt", l);
                    end;
                end);
                L._tripCall, L._tBoard = nil, nil;
                RH_P(7179, function()
                    local c = string.format("%s boat -> %s ok=%s %s why=%s", os.date("%H:%M:%S"), tostring(B.id), tostring(T), tostring(R), tostring(L._relWhy));
                    L._relWhy = nil;
                    if isfile("rh_boat.txt") then
                        appendfile("rh_boat.txt", c);
                    else
                        writefile("rh_boat.txt", c);
                    end;
                end);
                if not T and (tostring(R)):find("คนละแหล่งน้ำ", 1, true) then
                    L._boatBad = L._boatBad or {};
                    L._boatBad[B.id] = true;
                    return false;
                end;
                if not T then
                    L._boatFailT = os.clock();
                    Qh("boat", "ขับเรือไม่ถึง: " .. tostring(R));
                    return false;
                end;
                Jh = B;
                bh = L._boatLook();
                return true;
            end);
            L.ui.boatFish:AddToggle({
                Name = "วาปเรือไปโซนอื่น",
                Desc = "ต้องนั่งเรือ เว้นครั้งละ 1 นาที",
                Flag = "RH_BoatWarp",
                Default = true,
                Callback = RH_F(7187, function(c)
                    L.BoatWarp = c;
                end),
            });
            L.ui.boatFish:AddToggle({
                Name = "ขับเรือไปตกเอง",
                Desc = "คลอง+แม่น้ำ ต้องมีเรือ",
                Flag = "RH_BoatFish",
                Default = false,
                Callback = RH_F(7189, function(c)
                    L.BoatFish = c;
                end),
            });
            L.ui.boatFish:AddDropdown({
                Name = "โซนขับเรือ",
                Flag = "RH_BoatZone",
                Options = {
                    "อิสระ (โซนดีสุด)",
                    "คลอง",
                    "แม่น้ำ",
                },
                Default = "อิสระ (โซนดีสุด)",
                Callback = RH_F(7190, function(c)
                    L.BoatZone = ((c == "คลอง" and "canal") or (c == "แม่น้ำ" and "river")) or nil;
                end),
            });
        end))();
        ((function()
            local c, l = "longtail", false;
            local function j(c)
                return (("," .. (tostring(u:GetAttribute("Boats") or "") .. ","))):find("," .. (c .. ","), 1, true) ~= nil;
            end;
            j = RH_F(7195, j);
            local function i(c, H)
                return j(c) or jg() < H;
            end;
            local function M(c)
                local l = b[c] and b[c].Price or 1000000000000;
                if (j(c) or jg() < l) or qh then
                    return;
                end;
                local M = jg();
                local C = "shop.far";
                local A = L.shopPrompt("menu:boats");
                local n = A and cg(A);
                local y = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                if not ((n and y)) then
                    Qh("boat", "ไม่เจอร้านขายเรือ");
                    return;
                end;
                qh = true;
                L._busyBy = "L3604";
                if d() ~= "idle" then
                    RH_fire(o, 7207, "cancel");
                    task.wait(0.8);
                end;
                local T = y.Position;
                s("ซื้อเรือ", "ระยะไกลไม่ได้ (" .. (C .. ") เดินไปร้านลุงท่า"));
                if Gh(n + ((y.Position - n)).Unit * 3, 150) then
                    Hg(A);
                    task.wait(0.6);
                    M = jg();
                    RH_fire(o, 7213, "shop", {
                        stall = "boats",
                        item = "boat:" .. c,
                    });
                    task.wait(1.5);
                    if i(c, M) then
                        q:Notify("ซื้อเรือ", "ซื้อ " .. (c .. (" แล้ว (-" .. ((M - jg()) .. ")"))), 6, B.Good);
                        (getgenv()).RH_boatBuy = "walk ok, far=" .. C;
                    else
                        Qh("boat", "ซื้อไม่สำเร็จ: " .. L.msgTh((getgenv()).RH_lastMsg or "เงินไม่ลด"));
                        (getgenv()).RH_boatBuy = "walk fail " .. L.msgTh((getgenv()).RH_lastMsg);
                    end;
                else
                    Qh("boat", "เดินไปร้านเรือไม่ถึง");
                end;
                Gh(T, 150);
                qh = false;
            end;
            M = RH_F(7197, M);
            local C = {};
            for c, l in ipairs(w) do
                local j = string.format("%s (%d)", l, b[l] and b[l].Price or 0);
                C[#C + 1] = j;
                U[j] = string.format("%s (%d)", ug("item.boat." .. l, l), b[l] and b[l].Price or 0);
            end;
            local A;
            L.ui.boatBuy:AddDropdown({
                Name = "เรือที่จะซื้อ",
                Flag = "RH_BoatPick",
                Options = C,
                Default = C[2] or C[1],
                Callback = RH_F(7224, function(l)
                    c = (tostring(l)):match("^(%S+)") or c;
                    if A then
                        A();
                    end;
                end),
            });
            A = function()
                L.BoatSave = ((l and not j(c))) and ((b[c] and b[c].Price or 0)) or 0;
                mg = nil;
            end;
            L.ui.boatBuy:AddToggle({
                Name = "เก็บเงินซื้อเรือ",
                Desc = "กันเงินไม่ให้อัปเกรดใช้",
                Flag = "RH_AutoBoat",
                Default = false,
                Callback = RH_F(7229, function(c)
                    l = c;
                    A();
                end),
            });
            RH_P(7230, function()
                (getgenv()).RH_buyBoat = M;
                (getgenv()).RH_ownsBoat = j;
                (getgenv()).RH_boat = RH_F(7230, function(j, i)
                    l = j;
                    c = i or c;
                    A();
                    return L.BoatSave;
                end);
            end);
            RH_spawn(7231, function()
                while n do
                    task.wait(3);
                    A();
                    local i = d();
                    if l and (not zh("boat") and (not j(c) and (jg() >= ((b[c] and b[c].Price or 1000000000000)) and (i ~= "strike" and (i ~= "fight" and i ~= "landing"))))) then
                        RH_P(7236, M, c);
                    end;
                end;
            end);
        end))();
        ((function()
            local function l()
                if not getgc then
                    return false;
                end;
                local l = require(c.Shared.MapFog);
                local j = math.floor(((l.N * l.N + 7)) / 8);
                local i = u.PlayerScripts:FindFirstChild("Phone");
                for c, l in ipairs(getgc(false)) do
                    if type(l) == "function" and islclosure(l) then
                        local c, M = RH_P(7250, getfenv, l);
                        if c and (M and rawget(M, "script") == i) then
                            local c, i;
                            for l, M in pairs(debug.getupvalues(l)) do
                                if typeof(M) == "buffer" and buffer.len(M) == j then
                                    c = M;
                                elseif type(M) == "table" then
                                    local c, l = next(M);
                                    if type(l) == "function" then
                                        i = M;
                                    end;
                                end;
                            end;
                            if c and i then
                                buffer.fill(c, 0, 255);
                                for c, H in pairs(i) do
                                    RH_spawn(7259, H, nil);
                                end;
                                return true;
                            end;
                        end;
                    end;
                end;
                return false;
            end;
            T:AddButton({
                Name = "เปิดแผนที่ทั้งหมด",
                Callback = RH_F(7268, function()
                    q:Notify("แผนที่", l() and "เปิดแผนที่ทั้งหมดแล้ว" or "หาแผนที่ในโทรศัพท์ไม่เจอ", 4, B.Good);
                end),
            });
            RH_delay(7272, 8, function()
                RH_P(7272, l);
            end);
            RH_P(7273, function()
                (getgenv()).RH_reveal = l;
            end);
        end))();
        L.ui.boat:AddButton({
            Name = "เรียกช้าง",
            Callback = RH_F(7276, function()
                A("elephantCome");
            end),
        });
        L.ui.info:AddButton({
            Name = "รับรางวัลสมุดปลา",
            Callback = RH_F(7277, function()
                RH_spawn(7278, function()
                    local l, j = RH_P(7279, function()
                        return (require(c.Shared.FishBook)).rewards({}, {});
                    end);
                    if not l then
                        s("สมุดปลา", "อ่านรายการรางวัลไม่ได้", B.SubText);
                        return;
                    end;
                    for c, l in ipairs(j) do
                        RH_fire(o, 7281, "bookClaim", l.id);
                        task.wait(0.3);
                    end;
                    s("สมุดปลา", "ส่งคำขอรับรางวัลครบแล้ว");
                end);
            end),
        });
        L.ui.fish:AddToggle({
            Name = "ข้ามฉากจับปลา",
            Flag = "RH_SkipShow",
            Default = true,
            Callback = RH_F(7285, function(c)
                L.SkipShow = c;
            end),
        });
        L.MoveMode, L.TpSpeed = "walk", 50;
        R:AddSection("ตัวละคร");
        R:AddSlider({
            Name = "ความเร็ววิ่ง",
            Desc = "0 = ปกติ",
            Flag = "RH_PSpeed",
            Min = 0,
            Max = 28,
            Step = 1,
            Default = 0,
            Callback = RH_F(7291, function(c)
                l.Speed = math.min(c, 28);
                if c == 0 then
                    local c = i();
                    if c then
                        c.WalkSpeed = 16;
                    end;
                end;
            end),
        });
        L.ui.fish:AddToggle({
            Name = "กัน AFK",
            Flag = "RH_AntiAfk",
            Default = true,
            Callback = RH_F(7294, function(c)
                l.AntiAfk = c;
            end),
        });
        L.ui.hop:AddButton({
            Name = "ลดแลค",
            Desc = "ปิดเอฟเฟกต์/เงา เข้าเกมใหม่เพื่อคืน",
            Callback = RH_F(7296, function()
                local c = game:GetService("Lighting");
                c.GlobalShadows = false;
                for c, l in ipairs(c:GetChildren()) do
                    if l:IsA("PostEffect") then
                        l.Enabled = false;
                    end;
                end;
                for c, l in ipairs(workspace:GetDescendants()) do
                    if ((l:IsA("ParticleEmitter") or l:IsA("Smoke")) or l:IsA("Fire")) or l:IsA("Sparkles") then
                        l.Enabled = false;
                    end;
                end;
            end),
        });
        local J = {
            M.Stepped:Connect(RH_C(7307, function()
                local c, j, M = i();
                if not ((c and j)) then
                    return;
                end;
                if l.Speed > 0 and not c.SeatPart then
                    c.WalkSpeed = l.Speed;
                end;
            end)),
            u.Idled:Connect(RH_C(7312, function()
                if not l.AntiAfk then
                    return;
                end;
                local c = game:GetService("VirtualUser");
                c:CaptureController();
                c:ClickButton2(Vector2.new());
            end)),
        };
        local function Y(c)
            local l;
            for j, i in pairs(Sh.Classes or {}) do
                if type(i) == "table" and (((i.Id == c or (i.SpeciesId and i.SpeciesId .. ("_" .. tostring(i.Id)) == c)) or i.SpeciesId == c)) then
                    l = i;
                    break;
                end;
            end;
            if not l then
                return L.L("ปลา", "Fish"), Color3.fromRGB(70, 220, 255);
            end;
            local j = l.SpeciesId;
            local i = ((tonumber(l.PricePerKg) or 0)) * ((tonumber(l.MaxKg) or 0));
            local M, o = nil, 0;
            for c, l in pairs(f) do
                if type(l) == "table" and (not l.Event and not l.LiveFrog) then
                    local H = Rg(c, j);
                    if H > o then
                        M, o = c, H;
                    end;
                end;
            end;
            local C = L.isTarget(c);
            local u = (i >= 600 and Color3.fromRGB(255, 120, 255) or i >= 150 and Color3.fromRGB(255, 210, 70)) or Color3.fromRGB(70, 220, 255);
            return string.format("%s%s ~%dบ. [%s]", C and "★" or "", (L.word("fish." .. tostring(j)) or L.word("fish." .. tostring(l.Id))) or tostring(l.Name or j), i, M and L.word("lure." .. M, M) or "?"), u;
        end;
        L.riseLabel = Y;
        S:Add(function()
            for c, H in ipairs(J) do
                H:Disconnect();
            end;
        end);
    end))();
    ((function()
        local i = j:FindFirstChild("Net");
        local function A()
            local c = u.Character;
            return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart");
        end;
        local function T(c, l)
            return (Vector3.new(c.X - l.X, 0, c.Z - l.Z)).Magnitude;
        end;
        local R = nil;
        S:Add(M.Heartbeat:Connect(RH_C(7350, function()
            local c, l = A();
            if not l then
                return;
            end;
            local j = L.LockWalk and (not qh and d() ~= "idle");
            if j and not R then
                R = l.WalkSpeed;
                l.WalkSpeed = 0;
            elseif not j and R then
                if l.WalkSpeed == 0 then
                    l.WalkSpeed = R;
                end;
                R = nil;
            end;
        end)));
        local function w()
            local l = {};
            for c, j in ipairs({
                c,
                u:FindFirstChild("PlayerGui"),
                workspace,
            }) do
                local i = j and j:FindFirstChild("FishSchools");
                if i then
                    for c, j in ipairs(i:GetChildren()) do
                        local i = j:GetAttribute("Pos");
                        if typeof(i) ~= "Vector3" and j:IsA("BasePart") then
                            i = j.Position;
                        end;
                        if typeof(i) == "Vector3" then
                            table.insert(l, {
                                inst = j,
                                p = i,
                                scared = j:GetAttribute("Scared") == true,
                            });
                        end;
                    end;
                end;
            end;
            return l;
        end;
        local function J(c)
            local l, j, i = A();
            if not i then
                return nil;
            end;
            local M, o = nil, c or 1000000000;
            for c, l in ipairs(w()) do
                local j = T(l.p, i.Position);
                if not l.scared and (j < o and not eh(l.p.X, l.p.Z, 10)) then
                    M, o = l, j;
                end;
            end;
            return M, o;
        end;
        local I, x = 0, 0;
        if i then
            S:Add(i.OnClientEvent:Connect(RH_C(7385, function(c, l)
                if c == "result" and (type(l) == "table" and type(l.fish) == "table") then
                    I += #l.fish;
                end;
            end)));
        end;
        local function W(c, l)
            local j = Vector3.new(l.Position.X - c.X, 0, l.Position.Z - c.Z);
            j = j.Magnitude > 0.1 and j.Unit or Vector3.new(1, 0, 0);
            for l, i in ipairs({
                6,
                7.5,
                9,
            }) do
                for l, M in ipairs({
                    0,
                    0.5,
                    -0.5,
                    1,
                    -1,
                }) do
                    local o = (CFrame.Angles(0, M, 0)):VectorToWorldSpace(j);
                    local C, u = c.X + o.X * i, c.Z + o.Z * i;
                    local A = O2(C, u);
                    if A and (A.Material ~= Enum.Material.Water and not eh(C, u, 10)) then
                        return A.Position;
                    end;
                end;
            end;
        end;
        RH_spawn(7401, function()
            while n do
                task.wait(1);
                if not L.AutoNet then
                    L._netRod = false;
                end;
                if L.AutoNet and (i and (not qh and (L._netRod and (d() ~= "idle" and J(350))))) then
                    local c = d();
                    if c ~= "fight" and (c ~= "strike" and c ~= "landing") then
                        L._netRod = false;
                        z(0);
                        RH_fire(o, 7407, "cancel");
                        local c = os.clock();
                        repeat
                            task.wait(0.2);
                        until d() == "idle" or os.clock() - c > 3;
                    end;
                end;
                if L.AutoNet and (i and (not qh and d() == "idle")) then
                    local c, l, j = A();
                    local M = e and (((type(e.nets) == "table" and next(e.nets) ~= nil) or e.net));
                    if e and not M then
                        local c = tonumber(((((Sh.Nets or {})).net1 or {})).Price) or 600;
                        if eg() >= c and not zh("net") then
                            L._netBuyN = ((L._netBuyN or 0)) + 1;
                            s("แห", "ยังไม่มีแห กำลังไปซื้อที่ร้านเบ็ด (" .. (c .. ")"));
                            local l, j = RH_P(7419, lg, "net:net1");
                            L._netBuyErr = not l and tostring(j) or nil;
                            task.wait(2);
                            local i = e and (((type(e.nets) == "table" and next(e.nets) ~= nil) or e.net));
                            if not i then
                                Qh("net", "ซื้อแหไม่สำเร็จ");
                            end;
                        else
                            L.tell("netNone", "แห", "ยังไม่มีแห ต้องซื้อที่ร้านลุงเบ็ด " .. (c .. " เหรียญ (เงินที่ใช้ได้ยังไม่พอ)"), true, 120);
                            s("แห", "ยังไม่มีแห");
                            task.wait(5);
                        end;
                        continue;
                    end;
                    local o = J(350);
                    if not ((l and j)) then
                        continue;
                    end;
                    L._netRod = not o;
                    if o then
                        L._netSeen = ((L._netSeen or 0)) + 1;
                    end;
                    if not o then
                        local c = fh(j.Position);
                        local l = (((Sh.Schools or {})).Zones) or {
                            "canal",
                            "reservoir",
                            "river",
                        };
                        if not table.find(l, c) and (not L.StayPut and os.clock() - ((L._netGoT or -1000000000)) > 120) then
                            L._netGoT = os.clock();
                            L._netGoN = ((L._netGoN or 0)) + 1;
                            s("แห", "ฝูงปลาเกิดแค่ในคลอง/อ่าง/แม่น้ำ กำลังเดินไปคลอง");
                            RH_P(7442, M2, "หาฝูงปลา", "canal");
                        else
                            s("แห", "รอฝูงปลาเกิด (สุ่ม ~10 นาที/ฝูง อยู่ 3-6 นาที) · ตกเบ็ดไประหว่างรอ");
                        end;
                        task.wait(4);
                        continue;
                    end;
                    qh = true;
                    L._busyBy = "L3877";
                    RH_P(7449, function()
                        l:UnequipTools();
                    end);
                    local C = T(o.p, j.Position) > 9.5 and W(o.p, j) or nil;
                    local n = true;
                    if C then
                        s("แห", string.format("เดินไปฝูงปลา %.0fm", T(o.p, j.Position) * 0.28));
                        n = Gh(C, 60);
                    end;
                    if j and (u.Character and not j:IsDescendantOf(u.Character)) then
                        j = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or j;
                    end;
                    if l and (u.Character and not l:IsDescendantOf(u.Character)) then
                        l = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or l;
                    end;
                    if n and T(o.p, j.Position) <= 10 then
                        j.CFrame = CFrame.lookAt(j.Position, Vector3.new(o.p.X, j.Position.Y, o.p.Z));
                        RH_fire(i, 7456, "throw", o.p);
                        x += 1;
                        s("แห", string.format("หว่านแล้ว %d ครั้ง ได้ปลา %d ตัว", x, I));
                        task.wait(6);
                    else
                        task.wait(3);
                    end;
                    qh = false;
                end;
            end;
        end);
        local U = -999;
        S:Add(C.OnClientEvent:Connect(RH_C(7470, function(c, l)
            if ((c ~= "farmGame" or not L.AutoFarm) or type(l) ~= "table") or type(l.u) ~= "string" then
                return;
            end;
            U = os.clock();
            RH_delay(7473, 2.5 + math.random() * 1.5, function()
                RH_fire(o, 7474, "farmGame", {
                    u = l.u,
                    score = 0.92 + math.random() * 0.08,
                });
                RH_delay(7475, 0.8, function()
                    local c = u.PlayerGui:FindFirstChild("FarmGame");
                    if c and c:IsA("ScreenGui") then
                        c.Enabled = false;
                    end;
                end);
            end);
        end)));
        local function X()
            local c = workspace:FindFirstChild("Town") and (workspace.Town:FindFirstChild("Plots") and workspace.Town.Plots:FindFirstChild("Plot" .. tostring(r("Plot"))));
            local l = {};
            for c, j in ipairs(((c or workspace)):GetDescendants()) do
                if j:IsA("ProximityPrompt") and j.Enabled then
                    local c = tostring(j.ActionText);
                    if (((((c:find("เก็บผล") or c:find("เขย่า")) or c:find("เก็บเกี่ยว")) or c:find("รดน้ำ")) or c:find("เกี่ยวข้าว")) or (c:lower()):find("harvest")) or (c:lower()):find("shake") then
                        table.insert(l, j);
                    end;
                end;
            end;
            return l;
        end;
        L._farmKick = false;
        RH_spawn(7493, function()
            local c = -999;
            while n do
                task.wait(1);
                if L.AutoFarm and (not zh("farm") and ((L._farmKick or os.clock() - c > 20))) then
                    L._farmKick = false;
                    c = os.clock();
                    local l = X();
                    if #l == 0 then
                        L.tell("farm0", "ผลไม้", "ไม่มีต้นไม้ที่เก็บ/รดน้ำได้ในสวนบ้านคุณตอนนี้ · ยังไม่มีต้นไม้ = ซื้อต้นกล้าที่แผงยายสม (ตลาดริมคลอง) แล้วปลูกในโหมดสร้างบ้าน · มีแล้ว = ยังไม่ออกผล", true, 180);
                        s("ผลไม้", "รอต้นไม้ออกผล");
                    elseif qh then
                        L.tell("farmBusy", "ผลไม้", "มีผลไม้รอเก็บ " .. (#l .. " ต้น · บอททำงานอื่นอยู่ เสร็จแล้วไปเก็บทันที"), false, 60);
                        c = os.clock() - 17;
                    else
                        local j = d();
                        if (j == "fight" or j == "strike") or j == "landing" then
                            c = os.clock() - 17;
                        else
                            if j ~= "idle" then
                                z(0);
                                RH_fire(o, 7511, "cancel");
                                local c = os.clock();
                                repeat
                                    task.wait(0.2);
                                until d() == "idle" or os.clock() - c > 3;
                            end;
                            local c, i, M = A();
                            local C = M and M.Position;
                            qh = true;
                            L._busyBy = "L3942";
                            local u = 0;
                            for c, l in ipairs(l) do
                                local j = cg(l);
                                local i, o = false, nil;
                                if j and M then
                                    i, o = Gh(j + ((M.Position - j)).Unit * 3, 60);
                                end;
                                if i then
                                    s("ผลไม้", tostring(l.ActionText) .. (" " .. tostring(l.ObjectText)));
                                    local c = os.clock();
                                    Hg(l);
                                    while os.clock() - c < 8 and U < c do
                                        task.wait(0.2);
                                    end;
                                    task.wait(U >= c and 5 or 0.5);
                                    u += 1;
                                else
                                    L.tell("farmWalk", "ผลไม้", "เดินไปต้น " .. (tostring(l.ObjectText) .. " ไม่ถึง"), true, 30);
                                    Qh("farm", "เดินไปสวนไม่ถึง พักงานผลไม้");
                                    break;
                                end;
                            end;
                            q:Notify("ผลไม้", "เก็บ/รดน้ำแล้ว " .. (u .. ("/" .. (#l .. " ต้น"))), 5, B.Good);
                            if C then
                                Gh(C);
                            end;
                            qh = false;
                        end;
                    end;
                end;
            end;
        end);
        local m = L.ui.farm;
        L.ui.net:AddLabel("ต้องมีแหในตัว");
        L.ui.net:AddToggle({
            Name = "หว่านแหออโต้",
            Desc = "AFK และหยุดตกเบ็ด",
            Flag = "RH_AutoNet",
            Default = false,
            Callback = RH_F(7544, function(c)
                L.AutoNet = c;
            end),
        });
        L.ui.net:AddButton({
            Name = "สแกนฝูงปลา",
            Callback = RH_F(7545, function()
                local c, l = J();
                local j = #w();
                q:Notify("ฝูงปลา", c and string.format("ทั้งแมพ %d ฝูง · ใกล้สุด %.0fm", j, l * 0.28) or ("ทั้งแมพ " .. (j .. " ฝูง · ยังไม่มีฝูงที่จับได้")), 6, B.Good);
            end),
        });
        m:AddToggle({
            Name = "เก็บผลไม้ออโต้",
            Desc = "เขย่าต้นไม้และเล่นมินิเกมให้",
            Flag = "RH_AutoFarm",
            Default = false,
            Callback = RH_F(7550, function(c)
                L.AutoFarm = c;
                if c then
                    L._farmKick = true;
                end;
            end),
        });
        local v = {
            On = false,
            Schools = true,
            Rise = false,
            Boss = true,
            Shops = false,
            Rides = false,
            Players = false,
            Max = 400,
            Size = 100,
        };
        L.Esp = v;
        L.ui.espMain:AddToggle({
            Name = "เปิด ESP",
            Flag = "RH_EspAll",
            Default = false,
            Callback = RH_F(7556, function(c)
                v.On = c;
            end),
        });
        L.ui.espMain:AddSlider({
            Name = "ระยะแสดง (ม.)",
            Flag = "RH_EspMax",
            Min = 50,
            Max = 1500,
            Step = 50,
            Default = 400,
            Callback = RH_F(7557, function(c)
                v.Max = c;
            end),
        });
        L.ui.espMain:AddSlider({
            Name = "ขนาดตัวอักษร %",
            Flag = "RH_EspSize",
            Min = 70,
            Max = 150,
            Step = 10,
            Default = 100,
            Callback = RH_F(7558, function(c)
                v.Size = c;
            end),
        });
        L.ui.espFish:AddToggle({
            Name = "ฝูงปลา",
            Flag = "RH_EspSchool",
            Default = true,
            Callback = RH_F(7559, function(c)
                v.Schools = c;
            end),
        });
        L.ui.espFish:AddToggle({
            Name = "ปลาบอส",
            Flag = "RH_EspBoss",
            Default = true,
            Callback = RH_F(7561, function(c)
                v.Boss = c;
            end),
        });
        L.ui.espFish:AddButton({
            Name = "สแกนปลาบอส",
            Callback = RH_F(7562, function()
                local c = x2();
                q:Notify(L.L("บอส", "Boss"), c and string.format("%s · %s (%d,%d)", L.word("fish." .. tostring(c.id), tostring(c.id)), L.word("zone." .. tostring(c.zone), tostring(c.zone)), c.x, c.z) or L.L("ตอนนี้ไม่มีบอสโผล่", "No boss right now"), 6, B.Good);
            end),
        });
        L.ui.espPlace:AddToggle({
            Name = "ร้านค้า/จุดขาย",
            Flag = "RH_EspShop",
            Default = false,
            Callback = RH_F(7566, function(c)
                v.Shops = c;
            end),
        });
        L.ui.espPlace:AddToggle({
            Name = "เรือ/มอไซค์",
            Flag = "RH_EspRide",
            Default = false,
            Callback = RH_F(7567, function(c)
                v.Rides = c;
            end),
        });
        L.ui.espWho:AddToggle({
            Name = "ผู้เล่นคนอื่น",
            Flag = "RH_EspPlayer",
            Default = false,
            Callback = RH_F(7568, function(c)
                v.Players = c;
            end),
        });
        local V = {
            sell = {
                "ขายปลา",
                "Sell fish",
            },
            ["menu:tanks"] = {
                "ร้านตู้ปลา",
                "Tank shop",
            },
            ["menu:tackle"] = {
                "ร้านเบ็ด",
                "Tackle shop",
            },
            ["menu:boats"] = {
                "ท่าเรือ",
                "Boat dock",
            },
            ["menu:tuktuk"] = {
                "ร้านตุ๊กตุ๊ก",
                "Tuk-tuk shop",
            },
            ["menu:seeds"] = {
                "ร้านต้นไม้",
                "Seed shop",
            },
            ["menu:produce"] = {
                "รับซื้อผลผลิต",
                "Produce buyer",
            },
            ["menu:livebait"] = {
                "แพเหยื่อสด",
                "Live bait",
            },
            ["menu:forge"] = {
                "โรงตีเหล็ก",
                "Forge",
            },
            ["menu:aqua"] = {
                "ร้านปลาสวยงาม",
                "Aquarium shop",
            },
            car = {
                "อู่แต่งรถ",
                "Vehicle tuning",
            },
            boat = {
                "อู่แต่งเรือ",
                "Boat tuning",
            },
        };
        local P, h = {}, -99;
        local function f()
            h = os.clock();
            local c = game:GetService("CollectionService");
            local l = c:GetTagged("ShopPrompt");
            local j = workspace:FindFirstChild("Town");
            for c, j in ipairs(j and j:GetDescendants() or {}) do
                if j:IsA("ProximityPrompt") and j:GetAttribute("TuneShop") then
                    table.insert(l, j);
                end;
            end;
            for c, l in ipairs(l) do
                local j = l:GetAttribute("Shop") or l:GetAttribute("TuneShop");
                local i = l:IsA("ProximityPrompt") and (V[j] and cg(l));
                if i then
                    P[j] = i;
                end;
            end;
        end;
        f = RH_F(7572, f);
        local Z = (gethui and gethui()) or game:GetService("CoreGui");
        local K, k = {}, {};
        local Q = y and 12 or 14;
        local function t(c, l, j, i, M, o)
            k[c] = true;
            local C = K[c];
            if not C then
                C = {};
                C.g = b("BillboardGui", {
                    AlwaysOnTop = true,
                    LightInfluence = 0,
                    MaxDistance = 100000,
                    Size = UDim2.fromOffset(320, 60),
                    StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
                    ClipsDescendants = false,
                    Name = "RH_Esp",
                });
                C.f = b("Frame", {
                    AnchorPoint = Vector2.new(0.5, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AutomaticSize = Enum.AutomaticSize.XY,
                    BackgroundColor3 = Color3.fromRGB(14, 16, 24),
                    BackgroundTransparency = 0.25,
                    BorderSizePixel = 0,
                    Parent = C.g,
                });
                b("UICorner", {
                    CornerRadius = UDim.new(0, 8),
                    Parent = C.f,
                });
                C.s = b("UIStroke", {
                    Thickness = 1.5,
                    Transparency = 0.15,
                    Parent = C.f,
                });
                b("UIPadding", {
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8),
                    PaddingTop = UDim.new(0, 3),
                    PaddingBottom = UDim.new(0, 3),
                    Parent = C.f,
                });
                C.t = b("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.XY,
                    BackgroundTransparency = 1,
                    Font = Enum.Font.GothamBold,
                    RichText = true,
                    TextColor3 = Color3.new(1, 1, 1),
                    Parent = C.f,
                });
                C.dot = b("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0.5, 0, 0.5, 7),
                    Size = UDim2.fromOffset(6, 6),
                    BorderSizePixel = 0,
                    Parent = C.g,
                });
                b("UICorner", {
                    CornerRadius = UDim.new(1, 0),
                    Parent = C.dot,
                });
                if not o then
                    C.a = Instance.new("Attachment");
                    C.a.Parent = workspace.Terrain;
                    C.g.Adornee = C.a;
                end;
                C.g.Parent = Z;
                K[c] = C;
            end;
            if o then
                C.g.Adornee = o;
            elseif C.p ~= M then
                C.p = M;
                C.a.WorldPosition = M;
            end;
            if C.c ~= i then
                C.c = i;
                C.s.Color, C.dot.BackgroundColor3 = i, i;
            end;
            local u = math.floor((Q * v.Size) / 100 + 0.5);
            if C.ts ~= u then
                C.ts = u;
                C.t.TextSize = u;
            end;
            local A = string.format("<font color=\"#%s\">%s</font> <font size=\"%d\" color=\"#C8CEDC\">%s</font>", i:ToHex(), (l:gsub("&", "&amp;")):gsub("<", "&lt;"), u - 2, j);
            if C.txt ~= A then
                C.txt = A;
                C.t.Text = A;
            end;
        end;
        local function N(c)
            local l = K[c];
            K[c] = nil;
            l.g:Destroy();
            if l.a then
                l.a:Destroy();
            end;
        end;
        S:Add(function()
            for c in pairs(K) do
                N(c);
            end;
        end);
        local function E(c)
            return string.format("%.0f %s", c, L.L("ม.", "m"));
        end;
        local a = {};
        RH_spawn(7615, function()
            while n do
                table.clear(k);
                local c, j, i = A();
                if v.On and i then
                    local c, j = RH_P(7620, function()
                        local function c(c, l, j, M, o)
                            local C = T(l, i.Position) * 0.28;
                            if C <= v.Max then
                                t(c, j, E(C), M, l, o);
                            end;
                        end;
                        if v.Schools then
                            for l, j in ipairs(w()) do
                                local i = tonumber(j.inst:GetAttribute("Size"));
                                c(j.inst, j.p, ((j.scared and L.L("ฝูงปลา (ตื่น รอสักครู่)", "School (scared)") or L.L("ฝูงปลา", "School"))) .. ((i and string.format(" x%.1f", i) or "")), j.scared and Color3.fromRGB(255, 190, 90) or Color3.fromRGB(90, 200, 255));
                            end;
                        end;
                        if v.Rise then
                            for l, j in ipairs(Y) do
                                if os.clock() - j.t < 45 then
                                    local l = tostring(j.c) .. g.Current;
                                    if not a[l] then
                                        a[l] = {
                                            L.riseLabel(j.c),
                                        };
                                    end;
                                    c(j, j.p, a[l][1], a[l][2]);
                                end;
                            end;
                        end;
                        if v.Boss then
                            local l = x2();
                            if l then
                                c("boss", Vector3.new(l.x, i.Position.Y, l.z), L.L("บอส ", "Boss ") .. L.word("fish." .. tostring(l.id), tostring(l.id)), Color3.fromRGB(255, 80, 80));
                            end;
                        end;
                        if v.Shops then
                            if os.clock() - h > 15 then
                                f();
                            end;
                            for l, j in pairs(P) do
                                c("shop" .. l, j, L.L(V[l][1], V[l][2]), Color3.fromRGB(255, 210, 90));
                            end;
                        end;
                        if v.Rides then
                            for j, i in ipairs({
                                "Boats",
                                "Motos",
                            }) do
                                local M = workspace:FindFirstChild(i);
                                for j, M in ipairs(M and M:GetChildren() or {}) do
                                    local o = M:IsA("Model") and ((M:GetAttribute("BoatId") or M:GetAttribute("MotoId")));
                                    local C = o and ((M.PrimaryPart or M:FindFirstChildWhichIsA("BasePart", true)));
                                    if C then
                                        local j = tonumber(M:GetAttribute("Owner")) == u.UserId;
                                        local A = not j and l:GetPlayerByUserId(tonumber(M:GetAttribute("Owner")) or 0);
                                        local n = i == "Boats" and L.word("item.boat." .. o, L.L("เรือ", "Boat")) or L.word("item.moto." .. o, L.L("มอเตอร์ไซค์", "Motorbike"));
                                        c(M, C.Position, n .. (((j and L.L(" (ของเรา)", " (mine)") or A and " · " .. A.DisplayName) or "")), j and Color3.fromRGB(90, 255, 150) or Color3.fromRGB(190, 220, 170), C);
                                    end;
                                end;
                            end;
                        end;
                        if v.Players then
                            for l, j in ipairs(l:GetPlayers()) do
                                local i = j ~= u and (j.Character and j.Character:FindFirstChild("HumanoidRootPart"));
                                local M = j:GetAttribute("Thief") == true;
                                if i then
                                    c(j, i.Position, ((M and L.L("โจร ", "Thief ") or "")) .. j.DisplayName, M and Color3.fromRGB(255, 160, 40) or Color3.fromRGB(120, 200, 255), i);
                                end;
                            end;
                        end;
                    end);
                    if not c then
                        (getgenv()).RH_espErr = tostring(j);
                    end;
                end;
                for c in pairs(K) do
                    if not k[c] then
                        N(c);
                    end;
                end;
                task.wait(0.25);
            end;
        end);
        local F = L.ui.setL;
        F:AddSection("ค่าคันเบ็ด");
        local function D(c, l, j, i, M, o, C)
            F:AddSlider({
                Name = c,
                Flag = l,
                Min = j,
                Max = i,
                Step = M,
                Default = o,
                Callback = RH_F(7679, function(c)
                    C(math.clamp(c, j, i));
                end),
            });
        end;
        D("แรงเหวี่ยงสูงสุด %", "RH_Power", 30, 100, 5, 85, function(c)
            L.MaxPower = c / 100;
        end);
        D("กระตุกเหยื่อทุกกี่วินาที", "RH_JerkSec", 0.9, 5, 0.1, 2, function(c)
            L.JerkGap = c;
        end);
        D("ความเร็วดึงเหยื่อ % (เหยื่อแบบดึงแล้วหยุด)", "RH_Retrieve", 30, 160, 10, 130, function(c)
            L.RetrieveMul = c / 100;
        end);
        D("แรงส่ายเหยื่อ %", "RH_SteerAmp", 0, 100, 10, 100, function(c)
            L.SteerAmp = c / 100;
        end);
        D("จังหวะวัดเบ็ด (% ของช่วงที่เกมรับ)", "RH_HookAt", 10, 70, 5, 40, function(c)
            L.HookAt = c;
        end);
        D("สู้ปลา: ดึงจนสายตึงถึงกี่ %", "RH_Tension", 60, 90, 1, 90, function(c)
            L.MaxTen = c / 100;
        end);
        D("สู้ปลา: พักเมื่อแรงเหลือ %", "RH_RestAt", 20, 50, 5, 25, function(c)
            L.RestAt = c;
        end);
        D("เหยื่อสด: รอปลากินกี่วินาที", "RH_BaitWait", 15, 70, 5, 40, function(c)
            L.BaitWait = c;
        end);
        D("คันไม้ไผ่: รอปลากินกี่วินาที", "RH_PoleWait", 10, 90, 5, 30, function(c)
            L.PoleWait = c;
        end);
        D("ตกหน้าดิน: รอปลากินกี่วินาที", "RH_BottomWait", 15, 120, 5, 45, function(c)
            L.BottomWait = c;
        end);
        D("ตกจิ๊ก: รอปลากินกี่วินาที", "RH_JigWait", 10, 60, 5, 25, function(c)
            L.JigWait = c;
        end);
        F = L.ui.setR;
        F:AddSection("โปรไฟล์");
        F:AddButton({
            Name = "บันทึกการตั้งค่า",
            Callback = RH_F(7693, function()
                q:Notify("โปรไฟล์", q:SaveConfig() and "บันทึกแล้ว เปิดครั้งหน้าใช้ค่าเดิม" or "บันทึกไม่ได้ (ตัวรันไม่รองรับไฟล์)", 5, B.Good);
            end),
        });
        q.Loader:OnReady(function()
            q:ApplySaved();
        end);
    end))();
    ((function()
        local l = game:GetService("CollectionService");
        local j = Sh.TankCare or {};
        local i = ((tonumber(j.DirtyAt) or 0.6)) - 0.1;
        local function M()
            local c = {};
            for j, i in ipairs({
                "HomeTank",
                "FishTank",
            }) do
                for l, j in ipairs(l:GetTagged(i)) do
                    if j:IsA("Model") and (j:GetAttribute("Plot") == r("Plot") and not table.find(c, j)) then
                        table.insert(c, j);
                    end;
                end;
            end;
            return c;
        end;
        local function C(c)
            return (c:GetAttribute("Slot") or c:GetAttribute("Tank")) or (c:GetAttribute("Kind") == "pond" and "pond");
        end;
        local function A(c)
            local l, j, i = {}, string.split(tostring(c:GetAttribute("Sick") or ""), ","), string.split(tostring(c:GetAttribute("Hunger") or ""), ",");
            for c, M in ipairs(string.split(tostring(c:GetAttribute("Fish") or ""), "|")) do
                local o, C = M:match("^([^:]+):[^:]*:(%d+)");
                if o then
                    local M = j[c] or "";
                    table.insert(l, {
                        cls = o,
                        uid = tonumber(C),
                        dead = M == "d" or M == "ds",
                        sick = ((tonumber(M) or 0)) > 0 or M:sub(1, 1) == "s",
                        fill = tonumber(i[c] or "") or 1,
                    });
                end;
            end;
            return l;
        end;
        local y = Sh.Pond or {};
        local function T(c)
            local l = (game:GetService("Lighting")).ClockTime;
            if c:GetAttribute("Kind") == "pond" and ((l >= 19 or l < 5.5)) then
                return nil;
            end;
            if c:GetAttribute("Kind") == "pond" then
                local l = tonumber(r("Rebirths")) or 0;
                local j = math.min(((tonumber(y.Holds) or 6)) + l * ((tonumber(y.HoldsPerRebirth) or 1)), tonumber(y.HoldsMax) or 12);
                local i = {
                    dead = {},
                    sick = 0,
                    pond = true,
                    maxCm = ((tonumber(y.MaxCm) or 200)) + l * ((tonumber(y.CmPerRebirth) or 60)),
                };
                for c, l in ipairs(A(c)) do
                    if l.dead then
                        table.insert(i.dead, l.uid);
                    elseif l.sick then
                        i.sick += 1;
                    end;
                end;
                i.meds = i.sick > 0;
                if ((tonumber(c:GetAttribute("Cash")) or 0)) >= ((tonumber(L.PondCashMin) or 1500)) then
                    i.cash = true;
                end;
                local M = j - ((tonumber(c:GetAttribute("Count")) or 0));
                if M > 0 and (ch and type(ch.fish) == "table") then
                    for c, l in ipairs(ch.fish) do
                        if not zg(l) and ((tonumber(l.lengthCm) or 0)) <= i.maxCm then
                            i.stock = math.min(M, ((i.stock or 0)) + 1);
                        end;
                    end;
                end;
                return ((((i.cash or i.stock) or #i.dead > 0) or i.meds)) and i or nil;
            end;
            if ((tonumber(c:GetAttribute("Count")) or 0)) <= 0 then
                return nil;
            end;
            local M = {
                dead = {},
                sick = 0,
            };
            for c, l in ipairs(A(c)) do
                if l.dead then
                    table.insert(M.dead, l.uid);
                else
                    if l.sick then
                        M.sick += 1;
                    end;
                    if l.fill < ((L._keeperFeeds and ((tonumber(j.StarveAt) or 0.15)) or (tonumber(j.HungryAt) or 0.4))) then
                        M.feed = true;
                    end;
                    if l.fill < ((tonumber(j.StarveAt) or 0.15)) + 0.15 then
                        M.starve = true;
                    end;
                end;
            end;
            if ((tonumber(c:GetAttribute("Hungry")) or 0)) > 0 and not L._keeperFeeds then
                M.feed = true;
            end;
            if ((tonumber(c:GetAttribute("Dirt")) or 0)) >= i then
                M.water = true;
            end;
            M.meds = M.sick > 0;
            return ((((#M.dead > 0 or M.meds) or M.feed) or M.water)) and M or nil;
        end;
        local function R(c)
            return tonumber(r(c)) or 0;
        end;
        local w = L.ui.care:AddLabel("-");
        L.ui.care:AddToggle({
            Name = "ดูแลตู้ปลาออโต้",
            Desc = "ล้างน้ำ ให้อาหาร ให้ยา",
            Flag = "RH_AutoCare",
            Default = true,
            Callback = RH_F(7763, function(c)
                L.AutoCare = c;
            end),
        });
        L.ui.care:AddToggle({
            Name = "ตกจนถังเต็มค่อยกลับ",
            Desc = "ดูแลตู้ ใส่ตู้ ขาย รอบเดียว ปลาป่วยกลับทันที",
            Flag = "RH_FullTrip",
            Default = true,
            Callback = RH_F(7764, function(c)
                L.FullTrip = c;
            end),
        });
        local b = -999;
        local function J(c)
            local l = {};
            L._tankBad = L._tankBad or {};
            for c, j in ipairs(M()) do
                local i = T(j);
                if i and os.clock() - ((L._tankBad[tostring(C(j))] or -999)) > 600 then
                    table.insert(l, {
                        t = j,
                        n = i,
                    });
                end;
            end;
            if #l > 0 then
                for c, j in ipairs(M()) do
                    local i = false;
                    for c, l in ipairs(l) do
                        if l.t == j then
                            i = true;
                        end;
                    end;
                    local M = 1;
                    for c in (tostring(j:GetAttribute("Hunger") or "")):gmatch("[%d%.]+") do
                        M = math.min(M, tonumber(c) or 1);
                    end;
                    if not i and (M < 0.7 and (((tonumber(j:GetAttribute("Count")) or 0)) > 0 and (C(j) ~= "pond" and os.clock() - ((L._tankBad[tostring(C(j))] or -999)) > 600))) then
                        table.insert(l, {
                            t = j,
                            n = {
                                dead = {},
                                sick = 0,
                                feed = true,
                            },
                        });
                    end;
                end;
            end;
            if #l == 0 and ((not ((((tonumber(r("Food")) or 0)) < ((tonumber(L.FoodMin) or 4)) or ((tonumber(r("Meds")) or 0)) < ((tonumber(L.MedsMin) or 2)))) or jg() < 300)) then
                return false;
            end;
            local j = u.Character;
            local i = j and j:FindFirstChild("HumanoidRootPart");
            if not i then
                return false;
            end;
            qh = true;
            L._busyBy = "L4130";
            do
                local c = {};
                for l, j in ipairs(l) do
                    local i = j.n;
                    table.insert(c, tostring(C(j.t)) .. (":" .. (((i.feed and "หิว " or "")) .. (((i.meds and "ป่วย " or "")) .. (((#i.dead > 0 and "ตาย " or "")) .. (((i.water and "น้ำสกปรก " or "")) .. (((i.stock and "ปล่อยลงบ่อ " or "")) .. ((i.cash and "เก็บเงิน" or "")))))))));
                end;
                if #l == 0 then
                    table.insert(c, "ซื้ออาหาร/ยาตุน");
                end;
                q:Notify("กลับบ้านดูแลตู้", table.concat(c, " · "), 6, B.AccentHi);
            end;
            b = os.clock();
            z(0);
            if d() ~= "idle" then
                RH_fire(o, 7793, "cancel");
                task.wait(0.8);
            end;
            local A = i.Position;
            local n = false;
            for c, l in ipairs(l) do
                if l.n.feed then
                    n = true;
                end;
            end;
            local y = false;
            for c, l in ipairs(l) do
                if l.n.meds then
                    y = true;
                end;
            end;
            local w, J = R("Food") < ((tonumber(L.FoodMin) or 4)), R("Meds") < ((tonumber(L.MedsMin) or 2));
            if ((((w or J) or (n and R("Food") <= 0)) or (y and R("Meds") <= 0))) and jg() >= 300 then
                s("ดูแลตู้", "ซื้ออาหาร/ยาตุนไว้ที่ป้าบัว");
                if L.stallGo("tanks") then
                    for c = 1, 2, 1 do
                        if R("Food") < ((tonumber(L.FoodMin) or 4)) and jg() >= 300 then
                            local c = L.shopAsk("tanks", "food:pellet");
                            L.tripLog("care food now=" .. (R("Food") .. (" " .. tostring(c))));
                        else
                            break;
                        end;
                    end;
                    if R("Meds") < ((tonumber(L.MedsMin) or 2)) and jg() >= 300 then
                        local c = L.shopAsk("tanks", "food:meds");
                        L.tripLog("care meds now=" .. (R("Meds") .. (" " .. tostring(c))));
                    end;
                    if R("Food") <= 0 or R("Meds") <= 0 then
                        q:Notify("ดูแลตู้", string.format("ของหมด อาหาร %d ยา %d เงิน %d", R("Food"), R("Meds"), jg()), 6, B.Bad);
                    end;
                else
                    Qh("care", "เดินไปร้านป้าบัวไม่ถึง");
                end;
            end;
            local Y = {};
            for c, l in ipairs(l) do
                local j = l.t:FindFirstChildWhichIsA("ProximityPrompt", true);
                local M = j and cg(j) or (l.t:GetPivot()).Position;
                s("ดูแลตู้", "ไปตู้ " .. tostring(C(l.t)));
                local A;
                do
                    local c = RaycastParams.new();
                    c.FilterType = Enum.RaycastFilterType.Exclude;
                    c.FilterDescendantsInstances = {
                        u.Character,
                    };
                    local l = ((j and j.MaxActivationDistance or 8)) - 1.5;
                    for l = 2, l, 1.5 do
                        for j = 0, 15, 1 do
                            local o = ((j / 16) * math.pi) * 2;
                            local C = workspace:Raycast(Vector3.new(M.X + math.cos(o) * l, M.Y + 3, M.Z + math.sin(o) * l), Vector3.new(0, -23, 0), c);
                            if C and (C.Position.Y < M.Y + 1 and (C.Material ~= Enum.Material.Water and (C.Instance.CanCollide and ((not A or ((C.Position - i.Position)).Magnitude < ((A - i.Position)).Magnitude))))) then
                                A = C.Position + Vector3.new(0, 3, 0);
                            end;
                        end;
                        if A then
                            break;
                        end;
                    end;
                end;
                Gh(A or (M + ((i.Position - M)).Unit * 3), 120);
                if i and (u.Character and not i:IsDescendantOf(u.Character)) then
                    i = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or i;
                end;
                if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                    hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
                end;
                local n = ((j and j.MaxActivationDistance or 8)) - 2.5;
                local B = u.Character:FindFirstChildOfClass("Humanoid");
                local function y()
                    return ((i.Position - M)).Magnitude <= n;
                end;
                if not y() and B then
                    B:MoveTo(M + ((i.Position - M)).Unit * math.max(2, n - 2));
                    local c = os.clock();
                    repeat
                        task.wait(0.1);
                    until y() or os.clock() - c > 3;
                end;
                if B then
                    B:Move(Vector3.zero);
                    B:MoveTo(i.Position);
                end;
                task.wait(0.3);
                local T = false;
                for c = 1, 2, 1 do
                    lh = nil;
                    RH_fire(o, 7845, "tankOpen", C(l.t));
                    local j = os.clock();
                    while not lh and os.clock() - j < 3 do
                        task.wait(0.1);
                    end;
                    if lh then
                        T = true;
                        break;
                    end;
                    if B then
                        B:MoveTo(M);
                        local c = os.clock();
                        repeat
                            task.wait(0.1);
                        until ((i.Position - M)).Magnitude < 3.5 or os.clock() - c > 2;
                        B:MoveTo(i.Position);
                    end;
                end;
                L.tripLog(string.format("care open %s opened=%s d=%.1f reach=%.1f", tostring(C(l.t)), tostring(T), ((i.Position - M)).Magnitude, n + 2.5));
                if T or y() then
                    local c = lh and lh.slot or C(l.t);
                    local function j(...)
                        (getgenv()).RH_lastMsg = nil;
                        RH_fire(o, 7854, ...);
                        local c = os.clock();
                        repeat
                            task.wait(0.1);
                        until (getgenv()).RH_lastMsg or os.clock() - c > 2;
                        return (getgenv()).RH_lastMsg;
                    end;
                    for l, i in ipairs(lh and lh.fish or {}) do
                        if i.dead then
                            local l = j("tankOut", {
                                slot = c,
                                uid = i.uid,
                            });
                            table.insert(Y, "เอาปลาตายออก (" .. (tostring(l) .. ")"));
                            if l == "safe.bucketFull" then
                                Qh("care", "ถังเต็ม เอาปลาตายออกไม่ได้ ต้องขายก่อน");
                                break;
                            end;
                        end;
                    end;
                    if l.n.water then
                        local i = j("tankWater", c);
                        table.insert(Y, "เปลี่ยนน้ำ " .. (tostring(C(l.t)) .. (" (" .. (tostring(i) .. ")"))));
                    end;
                    if l.n.feed and R("Food") > 0 then
                        local j = 0;
                        for C = 1, 3, 1 do
                            if R("Food") <= 0 then
                                break;
                            end;
                            local u = 0;
                            for c in (tostring(l.t:GetAttribute("Hunger") or "")):gmatch("[%d%.]+") do
                                u = u + ((tonumber(c) or 0));
                            end;
                            RH_fire(o, 7870, "feed", c);
                            j += 1;
                            local A = os.clock();
                            local n = u;
                            repeat
                                task.wait(0.2);
                                n = 0;
                                for c in (tostring(l.t:GetAttribute("Hunger") or "")):gmatch("[%d%.]+") do
                                    n = n + ((tonumber(c) or 0));
                                end;
                            until n > u + 0.01 or os.clock() - A > 2;
                            if n <= u + 0.01 then
                                L.tripLog("care feed NO EFFECT " .. (tostring(c) .. (" d=" .. (string.format("%.1f", ((i.Position - M)).Magnitude) .. (" msg=" .. tostring((getgenv()).RH_lastMsg))))));
                                j -= 1;
                                if B then
                                    B:MoveTo(M);
                                    task.wait(0.8);
                                    B:MoveTo(i.Position);
                                end;
                            end;
                            local y = 1;
                            for c in (tostring(l.t:GetAttribute("Hunger") or "")):gmatch("[%d%.]+") do
                                y = math.min(y, tonumber(c) or 1);
                            end;
                            if y >= 0.9 then
                                break;
                            end;
                        end;
                        L.tripLog(string.format("care feed %s x%d hunger=%s food=%d", tostring(c), j, tostring(l.t:GetAttribute("Hunger")), R("Food")));
                        table.insert(Y, "ให้อาหาร " .. (tostring(C(l.t)) .. (" x" .. j)));
                    end;
                    if l.n.feed and R("Food") <= 0 then
                        Qh("care", "อาหารปลาหมด และเงินไม่พอซื้อ");
                    end;
                    if l.n.meds and R("Meds") > 0 then
                        local i = j("tankMeds", c);
                        L.tripLog("care tankMeds " .. (tostring(c) .. (" -> " .. (tostring(i) .. (" meds=" .. R("Meds"))))));
                        table.insert(Y, "ให้ยา " .. (tostring(C(l.t)) .. (" (" .. (tostring(i) .. ")"))));
                    end;
                    if l.n.meds and R("Meds") <= 0 then
                        Qh("care", "ปลาป่วยแต่ยาหมด (ซื้อที่ร้านป้าบัวไม่สำเร็จ)");
                    end;
                    if l.n.cash then
                        local c = j("pondCash");
                        table.insert(Y, "เก็บเงินบ่อ (" .. (tostring(c) .. ")"));
                    end;
                    if l.n.stock then
                        local c = {};
                        for j, i in ipairs(ch and ch.fish or {}) do
                            if not zg(i) and ((tonumber(i.lengthCm) or 0)) <= l.n.maxCm then
                                table.insert(c, i);
                            end;
                        end;
                        table.sort(c, function(c, H)
                            return rg(c) > rg(H);
                        end);
                        for l = 1, math.min(l.n.stock, #c), 1 do
                            local i = j("tankIn", {
                                slot = "pond",
                                uid = c[l].uid,
                            });
                            table.insert(Y, "ปล่อยลงบ่อ (" .. (tostring(i) .. ")"));
                            if i == "pond.full" or i == "pond.tooLong" then
                                break;
                            end;
                        end;
                    end;
                else
                    L._tankBad[tostring(C(l.t))] = os.clock();
                    Qh("care", "เดินไปตู้ " .. (tostring(C(l.t)) .. " ไม่ถึง (ข้ามตู้นี้ 10 นาที)"));
                end;
            end;
            if not c and ((L.Auto or L.AutoNet)) then
                Gh(A);
            end;
            qh = false;
            if #Y > 0 then
                q:Notify("ดูแลตู้", table.concat(Y, " · "), 6, B.Good);
            end;
            return true;
        end;
        J = RH_F(7766, J);
        RH_P(7905, function()
            (getgenv()).RH_care = J;
        end);
        L.careNow = J;
        RH_spawn(7907, function()
            while n do
                local c, l, j, i = {}, 0, false, false;
                for M, o in ipairs(M()) do
                    local u = T(o);
                    if u then
                        l += 1;
                        if ((#u.dead > 0 or u.meds) or u.feed) or u.water then
                            j = true;
                        end;
                        if ((#u.dead > 0 or u.meds) or u.starve) or ((tonumber(o:GetAttribute("Dirt")) or 0)) >= 0.8 then
                            i = true;
                        end;
                    end;
                    table.insert(c, string.format("%s: ปลา %d · สกปรก %d%%%s%s", tostring(C(o)), tonumber(o:GetAttribute("Count")) or 0, math.floor(((tonumber(o:GetAttribute("Dirt")) or 0)) * 100), u and (u.feed and " · หิว") or "", u and ((#u.dead > 0 and (" · ตาย " .. #u.dead) or "")) .. ((u.sick > 0 and (" · ป่วย " .. u.sick) or "")) or ""));
                end;
                w:Set(string.format("อาหาร %d · ยา %d", R("Food"), R("Meds"), #c > 0 and table.concat(c, "") or "ไม่เจอตู้ปลาที่บ้าน"));
                if l == 0 and (((R("Food") < ((tonumber(L.FoodMin) or 4)) or R("Meds") < ((tonumber(L.MedsMin) or 2)))) and (jg() >= 300 and #M() > 0)) then
                    l = 1;
                    L._careStock = true;
                else
                    L._careStock = nil;
                end;
                local o = L.FullTrip and (((L.Auto or L.AutoNet)) and (L.AutoSell and (not i and not ag())));
                L._careHeld = o and l or 0;
                if l > 0 and (not o and (L.AutoCare and (not L._nightTheft and (not ((L.BossHunt and (L.bossUp and L.bossUp()))) and (not qh and (not rh and (not L._sailing and (d() == "idle" and (os.clock() - b > ((j and 90 or (tonumber(L.CareGap) or 300))) and not zh("care")))))))))) then
                    q:Notify("ดูแลตู้", "มี " .. (l .. " ตู้ต้องดูแล กำลังไปทำ"), 4, B.Good);
                    L.tripLog(string.format("care start due=%d urgent=%s meds=%d food=%d busy=%s gate=%s", l, tostring(j), R("Meds"), R("Food"), tostring(qh), tostring(L._gate)));
                    J();
                end;
                task.wait(5);
            end;
        end);
        L.ui.care:AddToggle({
            Name = "จ้างคนดูแลตู้",
            Desc = "ให้อาหารแทน ไม่ต้องกลับบ้าน",
            Flag = "RH_AutoKeeper",
            Default = false,
            Callback = RH_F(7931, function(c)
                L.AutoKeeper = c;
            end),
        });
        local Y = c:FindFirstChild("FishingRemotes") and c.FishingRemotes:FindFirstChild("PhoneFn");
        local I = -1000000000;
        RH_spawn(7934, function()
            while n do
                if Y and ((L.AutoKeeper or L._keeperFeeds)) then
                    local c, l = RH_P(7937, function()
                        return RH_invoke(Y, 7937, "keeper");
                    end);
                    if c and type(l) == "table" then
                        L._keeper = l;
                        L._keeperFeeds = tostring(l.id or "") ~= "" and ((tonumber(l.left) or 0)) > 0;
                        local c = 0;
                        for l, j in ipairs(l.tiers or {}) do
                            if j.id == ((L.KeeperId or "met")) then
                                c = tonumber(j.n) or 0;
                            end;
                        end;
                        if L.AutoKeeper and (c > 0 and (not L._keeperFeeds and os.clock() - I > 600)) then
                            local c, j = L.KeeperId or "met", nil;
                            for l, i in ipairs(l.tiers or {}) do
                                if i.id == c and type(i.w) == "table" then
                                    j = tonumber(i.w[60] or i.w["60"]);
                                end;
                            end;
                            if j and j <= eg() then
                                I = os.clock();
                                local l, i = RH_P(7948, function()
                                    return RH_invoke(Y, 7948, "keeperHire", c, 60);
                                end);
                                RH_P(7949, function()
                                    local M = string.format("%s hire %s 60m price=%s ok=%s r=%s money=%d", os.date("%H:%M:%S"), c, tostring(j), tostring(l), type(i) == "table" and ((game:GetService("HttpService")):JSONEncode(i)):sub(1, 300) or tostring(i), jg());
                                    if isfile("rh_keeper.txt") then
                                        appendfile("rh_keeper.txt", M);
                                    else
                                        writefile("rh_keeper.txt", M);
                                    end;
                                end);
                                q:Notify("ดูแลตู้", "จ้างคนดูแลตู้ 60 นาที (" .. (tostring(j) .. ")"), 5, B.Good);
                            elseif j then
                                Qh("keeper", "เงินไม่ผ่านเกณฑ์ จ้างคนดูแลตู้ไม่ได้ (" .. (tostring(j) .. ")"));
                            end;
                        end;
                    end;
                end;
                task.wait(60);
            end;
        end);
    end))();
    ((function()
        local l = game:GetService("CollectionService");
        local j = c:FindFirstChild("FishingRemotes");
        local i = j and j:FindFirstChild("Garage");
        local M = nil;
        S:Add(C.OnClientEvent:Connect(RH_C(7964, function(c, l)
            if type(l) == "table" and type(l.k) == "string" then
                M = l.k;
            end;
        end)));
        local function A(c, l)
            M = nil;
            l();
            local j = os.clock();
            repeat
                task.wait(0.1);
            until M or os.clock() - j > ((c or 3));
            return M;
        end;
        local function y()
            local c = u.Character;
            return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid");
        end;
        local T = {
            built = 0,
            rebirths = 0,
            chum = 0,
            motoTrips = 0,
            motoStuck = 0,
        };
        RH_P(7968, function()
            (getgenv()).RH_ex = T;
        end);
        local function R()
            for c, l in ipairs(l:GetTagged("HouseButton")) do
                if l:IsA("BasePart") and (l:GetAttribute("Plot") == r("Plot") and l:IsDescendantOf(workspace)) then
                    return l;
                end;
            end;
        end;
        local function w()
            local c, l = y();
            if not ((c and l)) then
                return false, "no char";
            end;
            local j = 0;
            for i = 1, 12, 1 do
                local M = R();
                if not M then
                    break;
                end;
                local o = Sh.housePrice and Sh.housePrice(M:GetAttribute("Part"), tonumber(r("Rebirths")) or 0) or 0;
                if eg() < o then
                    return j > 0, "เงินไม่พอ " .. (tostring(M:GetAttribute("Part")) .. (" " .. o));
                end;
                qh = true;
                L._busyBy = "L4295";
                s("บ้าน", "สร้าง " .. (tostring(M:GetAttribute("Part")) .. (" (" .. (o .. ")"))));
                Gh(M.Position + Vector3.new(0, 3, 0), 90);
                if c and (u.Character and not c:IsDescendantOf(u.Character)) then
                    c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
                end;
                if l and (u.Character and not l:IsDescendantOf(u.Character)) then
                    l = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or l;
                end;
                local C = A(4, function()
                    l:MoveTo(M.Position);
                end);
                qh = false;
                if C == "house.built" or C == "house.done" then
                    j += 1;
                    T.built += 1;
                else
                    return j > 0, "ไม่สร้าง: " .. tostring(C);
                end;
                task.wait(1);
            end;
            return j > 0, "สร้าง " .. (j .. (" ชิ้น HouseDone=" .. tostring(r("HouseDone"))));
        end;
        local function b()
            local c = tonumber(r("Rebirths")) or 0;
            local l = Sh.rebirthCost and Sh.rebirthCost(c) or math.huge;
            local j = Sh.rebirthMaxed and Sh.rebirthMaxed(c);
            return r("HouseDone") ~= false and (not j and jg() >= l), c, l;
        end;
        local function J()
            local c, l, j = b();
            if not c then
                return false, string.format("ยังไม่พร้อม house=%s money=%d cost=%s", tostring(r("HouseDone")), jg(), tostring(j));
            end;
            local i, M = jg(), 0;
            L._preRebirth = j;
            mg = nil;
            local C = qh;
            qh = false;
            s("ก่อนรีเบิร์ธ", string.format("ใช้เงินส่วนเกิน %d บาท ซื้อ/ตีบวกอุปกรณ์ก่อน", i - j));
            for c = 1, 8, 1 do
                if not ((L.upPlan and L.upPlan())) then
                    break;
                end;
                local l = jg();
                RH_P(8017, L.doUp);
                qh = false;
                if jg() >= l then
                    break;
                end;
                M += l - jg();
            end;
            if L.AutoHouse ~= false and R then
                for c = 1, 6, 1 do
                    if not R() then
                        break;
                    end;
                    local H = jg();
                    RH_P(8022, w);
                    if jg() >= H then
                        break;
                    end;
                    M += H - jg();
                end;
            end;
            L._preRebirth = nil;
            mg = nil;
            qh = C;
            L.tripLog(string.format("prespend %d -> %d (used %d)", i, jg(), M));
            q:Notify("ก่อนรีเบิร์ธ", string.format("ใช้เงินซื้อของไป %d บาท", M), 6, B.Good);
            c, l, j = b();
            if not c then
                return false, string.format("ซื้อของแล้วเงินไม่พอรีเบิร์ธ money=%d cost=%s", jg(), tostring(j));
            end;
            z(0);
            if d() ~= "idle" then
                RH_fire(o, 8028, "cancel");
                task.wait(0.8);
            end;
            local u = A(4, function()
                RH_fire(o, 8029, "rebirth", {
                    n = l,
                });
            end);
            if u == "rebirth.done" or ((tonumber(r("Rebirths")) or 0)) > l then
                T.rebirths += 1;
                return true, "rebirth -> " .. tostring(r("Rebirths"));
            end;
            return false, tostring(u);
        end;
        local Y = Sh.Chum or {};
        local I = -999;
        local function x()
            local c = y();
            if not c then
                return;
            end;
            local l = RaycastParams.new();
            l.FilterType = Enum.RaycastFilterType.Exclude;
            l.FilterDescendantsInstances = {
                u.Character,
            };
            local j = bh and (bh - c.Position) or c.CFrame.LookVector;
            j = Vector3.new(j.X, 0, j.Z);
            j = j.Magnitude > 0.1 and j.Unit or Vector3.new(0, 0, -1);
            for i, M in ipairs({
                12,
                9,
                15,
                6,
            }) do
                local o = c.Position + j * M;
                local C = workspace:Raycast(o + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), l);
                if C and C.Material == Enum.Material.Water then
                    return C.Position;
                end;
            end;
        end;
        local function e()
            if Zh("chum") <= 0 then
                if L.ChumBuy and (eg() >= ((tonumber(Y.Price) or 900)) and not zh("chum")) then
                    lg("chum:bag", 1);
                end;
                if Zh("chum") <= 0 then
                    return false, "no chum";
                end;
            end;
            local c = x();
            if not c then
                return false, "ไม่เจอน้ำหน้าตัว";
            end;
            local l = A(3, function()
                RH_fire(o, 8060, "chum", c);
            end);
            if l == "chum.thrown" or l == nil then
                I = os.clock();
                T.chum += 1;
            end;
            if l == "chum.bank" then
                Qh("chum", "โปรยเหยื่ออ่อยไม่ได้ (ไม่ใช่น้ำ)");
            end;
            return l == "chum.thrown", tostring(l);
        end;
        RH_spawn(8065, function()
            while n do
                task.wait(2);
                if L.AutoChum and (L.Auto and (not qh and (((d() == "lure" or d() == "wait")) and os.clock() - I > ((tonumber(Y.Time) or 100))))) then
                    RH_P(8069, e);
                end;
            end;
        end);
        local function W()
            local c = workspace:FindFirstChild("Motos");
            for c, l in ipairs(c and c:GetChildren() or {}) do
                if l:GetAttribute("Owner") == u.UserId then
                    return l;
                end;
            end;
        end;
        local function U()
            local c;
            for l in (tostring(r("Motos") or "")):gmatch("[^,]+") do
                local j = ((Sh.Motos or {}))[l];
                if j and (not j.Car and ((not c or ((j.Speed or 0)) > ((((Sh.Motos[c] or {})).Speed or 0))))) then
                    c = l;
                end;
            end;
            return c;
        end;
        local function X(c)
            c = c or "sport";
            local l = tonumber(((((Sh.Motos or {}))[c] or {})).Price) or math.huge;
            if eg() < l then
                return false, "เงินไม่พอ " .. l;
            end;
            local j = Zg("menu:motos");
            local i = j and cg(j);
            local M = y();
            if not ((i and M)) then
                return false, "ไม่เจอร้านรถ";
            end;
            qh = true;
            L._busyBy = "L4379";
            local C = Gh(i + ((M.Position - i)).Unit * 3, 120);
            if M and (u.Character and not M:IsDescendantOf(u.Character)) then
                M = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or M;
            end;
            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
            end;
            local n;
            if C then
                Hg(j);
                task.wait(0.5);
                n = A(3, function()
                    RH_fire(o, 8093, "shop", {
                        stall = "motos",
                        item = "moto:" .. c,
                    });
                end);
            end;
            qh = false;
            return (tostring(r("Motos") or "")):find(c, 1, true) ~= nil, tostring(n);
        end;
        X = RH_F(8081, X);
        local function g(c)
            local l, j = y();
            local i = c:FindFirstChild("DriverSeat");
            if not ((i and (l and j))) then
                return false;
            end;
            if j.SeatPart == i then
                return true;
            end;
            RH_P(8102, function()
                j:UnequipTools();
            end);
            local M = i:FindFirstChildWhichIsA("ProximityPrompt", true) or c:FindFirstChildWhichIsA("ProximityPrompt", true);
            j:MoveTo(i.Position);
            local o = os.clock();
            repeat
                task.wait(0.1);
            until ((l.Position - i.Position)).Magnitude < 7 or os.clock() - o > 4;
            if M and fireproximityprompt then
                RH_P(8106, fireproximityprompt, M);
            end;
            o = os.clock();
            repeat
                task.wait(0.1);
            until j.SeatPart == i or os.clock() - o > 2;
            return j.SeatPart == i;
        end;
        g = RH_F(8097, g);
        L.motoTo = function(c)
            if r("Thief") == true then
                return false, "แบกของขโมย ขี่รถไม่ได้";
            end;
            local l = U();
            if not l then
                return false, "ยังไม่มีมอเตอร์ไซค์";
            end;
            local j, M = y();
            if not ((j and M)) then
                return false, "no char";
            end;
            local o = W();
            if not o or (((o:GetPivot()).Position - j.Position)).Magnitude > 60 then
                local c = A(4, function()
                    if i then
                        RH_fire(i, 8118, "moto", l);
                    end;
                end);
                local M = os.clock();
                repeat
                    task.wait(0.3);
                    o = W();
                until (o and (((o:GetPivot()).Position - j.Position)).Magnitude < 60) or os.clock() - M > 6;
                if not o then
                    return false, "เรียกรถไม่ขึ้น: " .. tostring(c);
                end;
            end;
            if not g(o) then
                return false, "ขึ้นรถไม่ได้";
            end;
            local C = Eh((o:GetPivot()).Position, c);
            if not C then
                M.Sit = false;
                M.Jump = true;
                return false, "ไม่มีทางบก";
            end;
            local B = (require(u.PlayerScripts.PlayerModule)):GetControls();
            local R, w = B.GetMoveVector, Vector3.zero;
            B.GetMoveVector = RH_F(8127, function()
                return w;
            end);
            local b, J, Y = 1, os.clock(), false;
            local I = ((c - j.Position)).Magnitude;
            local x, e = (o:GetPivot()).Position, os.clock();
            T.motoTrips += 1;
            local X, m = RH_P(8132, function()
                while n and (os.clock() - J < I / 12 + 20 and M.SeatPart) do
                    task.wait();
                    local l = o:GetPivot();
                    local j = l.Position;
                    while b < #C and (Vector3.new(C[b].Position.X - j.X, 0, C[b].Position.Z - j.Z)).Magnitude < 9 do
                        b += 1;
                    end;
                    local i = Vector3.new(C[b].Position.X - j.X, 0, C[b].Position.Z - j.Z);
                    if b == #C and i.Magnitude < 8 then
                        Y = true;
                        break;
                    end;
                    local M = (Vector3.new(l.LookVector.X, 0, l.LookVector.Z)).Unit;
                    local u = math.atan2((M:Cross(i.Unit)).Y, M:Dot(i.Unit));
                    local A = math.clamp(-u * 1.8, -1, 1);
                    local n = math.clamp(1 - math.abs(u) / 1.4, 0.3, 1) * ((tonumber(L.MotoThrottle) or 1));
                    if b == #C then
                        n = math.min(n, math.clamp(i.Magnitude / 25, 0.3, 1));
                    end;
                    w = Vector3.new(A, 0, -n);
                    if os.clock() - e > 2.5 then
                        if ((j - x)).Magnitude < 4 then
                            T.motoStuck += 1;
                            w = Vector3.new(A >= 0 and -1 or 1, 0, 1);
                            task.wait(1.5);
                            local l = Eh((o:GetPivot()).Position, c);
                            if l then
                                C, b = l, 1;
                            end;
                            if T.motoStuck > 30 then
                                break;
                            end;
                        end;
                        x, e = (o:GetPivot()).Position, os.clock();
                    end;
                end;
            end);
            w = Vector3.zero;
            task.wait(0.4);
            B.GetMoveVector = R;
            M.Sit = false;
            M.Jump = true;
            task.wait(0.6);
            T.lastMoto = string.format("%s %.0f studs %.1f s", Y and "ok" or "fail", I, os.clock() - J);
            if not X then
                return false, tostring(m);
            end;
            return Y, T.lastMoto;
        end;
        local m = L.ui.house:AddLabel("-");
        L.ui.house:AddToggle({
            Name = "สร้างบ้านออโต้",
            Desc = "สร้างชิ้นที่ขาดให้",
            Flag = "RH_AutoHouse",
            Default = false,
            Callback = RH_F(8169, function(c)
                L.AutoHouse = c;
            end),
        });
        L.ui.rebirth:AddToggle({
            Name = "รีเบิร์ธออโต้",
            Desc = "เงินทั้งหมดหาย! เปิดเองเท่านั้น",
            Flag = "RH_AutoRebirth",
            Default = false,
            Callback = RH_F(8170, function(c)
                L.AutoRebirth = c;
                if c then
                    q:Notify("รีเบิร์ธ", "เปิดรีเบิร์ธอัตโนมัติแล้ว: พร้อมเมื่อไหร่จะรีเบิร์ธทันที เงินทั้งหมดหาย (บ้าน/ตู้/ปลาอยู่ครบ)", 8, B.Bad);
                end;
            end),
        });
        L.ui.rebirth:AddButton({
            Name = "รีเบิร์ธตอนนี้",
            Callback = RH_F(8171, function()
                RH_spawn(8171, function()
                    local c, l = J();
                    q:Notify("รีเบิร์ธ", l, 6, c and B.Good or B.Bad);
                end);
            end),
        });
        L.ui.moto:AddToggle({
            Name = "ขี่มอไซค์เมื่อไกล",
            Desc = "ต้องมีรถ",
            Flag = "RH_UseMoto",
            Default = false,
            Callback = RH_F(8172, function(c)
                L.UseMoto = c;
            end),
        });
        L.ui.moto:AddButton({
            Name = "ซื้อมอไซค์สปอร์ต",
            Desc = "8,000",
            Callback = RH_F(8173, function()
                RH_spawn(8173, function()
                    local c, l = X("sport");
                    q:Notify("รถ", l, 6, c and B.Good or B.Bad);
                end);
            end),
        });
        L.ui.chum:AddToggle({
            Name = "โปรยเหยื่ออ่อยออโต้",
            Desc = "ปลากินถี่ขึ้น 100 วิ",
            Flag = "RH_AutoChum",
            Default = false,
            Callback = RH_F(8174, function(c)
                L.AutoChum = c;
            end),
        });
        L.ui.chum:AddToggle({
            Name = "ซื้อเหยื่ออ่อยเมื่อหมด",
            Desc = "900 = 3 กำ",
            Flag = "RH_ChumBuy",
            Default = false,
            Callback = RH_F(8175, function(c)
                L.ChumBuy = c;
            end),
        });
        RH_spawn(8176, function()
            while n do
                local c, l, j = b();
                m:Set(string.format("รีเบิร์ธ %d · ค่า %s · บ้านครบ %s · รถ %s · สร้างแล้ว %d · โปรย %d", l, tostring(j), tostring(r("HouseDone") ~= false), tostring(U() or "-"), T.built, T.chum));
                if L.Auto and (not qh and (d() == "idle" and not L._nightTheft)) then
                    if L.AutoHouse and (R() and not zh("house")) then
                        local c, l = w();
                        if not c then
                            Qh("house", l);
                        end;
                    end;
                end;
                local i = d();
                if L.AutoRebirth == true and (c and (not qh and (r("Thief") ~= true and (i ~= "fight" and (i ~= "strike" and (i ~= "landing" and not zh("rebirth"))))))) then
                    qh = true;
                    L._busyBy = "L4477";
                    local c = jg();
                    local l, j = J();
                    qh = false;
                    mg = nil;
                    RH_P(8192, function()
                        local i = string.format("%s rebirth %s %s money %d -> %d" .. string.char(10), os.date("%H:%M:%S"), tostring(l), tostring(j), c, jg());
                        if isfile("rh_rebirth.txt") then
                            appendfile("rh_rebirth.txt", i);
                        else
                            writefile("rh_rebirth.txt", i);
                        end;
                    end);
                    q:Notify("รีเบิร์ธ", l and ("สำเร็จ " .. tostring(j)) or ("ไม่สำเร็จ: " .. tostring(j)), 8, l and B.Good or B.Bad);
                    if not l then
                        Qh("rebirth", tostring(j));
                    end;
                end;
                task.wait(5);
            end;
        end);
        RH_P(8199, function()
            (getgenv()).RH_house = w;
            (getgenv()).RH_rebirth = J;
            (getgenv()).RH_rbReady = b;
            (getgenv()).RH_chum = e;
            (getgenv()).RH_buyMoto = X;
            (getgenv()).RH_moto = L.motoTo;
            (getgenv()).RH_busy = function()
                return qh;
            end;
        end);
    end))();
    ((function()
        local l = game:GetService("CollectionService");
        local j = game:GetService("Lighting");
        local i, A = nil, nil;
        RH_P(8205, function()
            i = require(c.Shared.TankLife);
        end);
        RH_P(8206, function()
            A = require(c.Shared.TimingGame);
        end);
        local y = Sh.Pond or {};
        local T = Sh.DayNight or {};
        local function R()
            local c = j.ClockTime;
            return c >= ((tonumber(T.StealFrom) or 19)) or c < ((tonumber(T.StealTo) or 5.5));
        end;
        local function w()
            local c, l, i = j.ClockTime, tonumber(T.StealFrom) or 19, tonumber(T.StealTo) or 5.5;
            if not ((c >= l or c < i)) then
                return 0;
            end;
            local M = c >= l and ((24 - c) + i) or (i - c);
            return (M * ((((tonumber(T.NightMinutes) or 5)) * 60))) / (((24 - l) + i));
        end;
        local function b(c, l)
            local j = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            local i = j and ((c - j.Position)).Magnitude / 16 or 0;
            if L.StealWarp or L._jailWarp then
                i = 12 + math.max(0, 60 - ((os.clock() - ((L._warpT or -1000000000)))));
            end;
            if w() < i + l then
                L._stealWhy = string.format("time left %d < eta %d + %d", w(), i, l);
                s("ขโมย", string.format("เวลากลางคืนเหลือ %d วิ ไม่พอ (เดิน %d + ทำ %d)", w(), i, l));
                return false;
            end;
            return true;
        end;
        local function J()
            local c = u.Character;
            return c and c:FindFirstChild("HumanoidRootPart");
        end;
        local Y = {};
        local function I(c)
            if Y[c] then
                return Y[c];
            end;
            local l = 0;
            for j, i in pairs(Sh.Classes or {}) do
                if type(i) == "table" and i.Id == c then
                    l = ((tonumber(i.PricePerKg) or 0)) * ((tonumber(i.MaxKg) or 0));
                    break;
                end;
            end;
            Y[c] = l;
            return l;
        end;
        local x = {
            tries = 0,
            got = 0,
            caught = 0,
            picks = 0,
            opened = 0,
        };
        local e = -999;
        local function W()
            for c, l in ipairs(l:GetTagged("FishTank")) do
                if l:IsA("Model") and (l:GetAttribute("Kind") == "pond" and l:GetAttribute("Plot") == r("Plot")) then
                    return l;
                end;
            end;
        end;
        local U = {
            Vector3.new(-324, 9, -9),
            Vector3.new(-574, 9, -9),
            Vector3.new(-324, 9, 241),
            Vector3.new(-574, 9, 241),
            Vector3.new(324, 9, 29),
            Vector3.new(574, 9, 29),
            Vector3.new(324, 9, 279),
            Vector3.new(574, 9, 279),
        };
        local function X()
            return U[tonumber(r("Plot")) or 0];
        end;
        L.homePond = X;
        local function g(c)
            local l = u.Character;
            local j = l and l:FindFirstChild("HumanoidRootPart");
            if not j then
                return false;
            end;
            local i = j.Position;
            local o = CFrame.new(i - Vector3.new(0, 20, 0));
            local C = M.Stepped:Connect(RH_C(8258, function()
                for c, l in ipairs(l:GetDescendants()) do
                    if l:IsA("BasePart") then
                        l.CanCollide = false;
                    end;
                end;
                j.CFrame = o;
                j.AssemblyLinearVelocity = Vector3.zero;
            end));
            local A, L = os.clock(), true;
            s("ขโมย", "มุดดินรอครบเวลา");
            while r("Thief") == true and os.clock() - A < c do
                task.wait(0.5);
                if ((j.Position - o.Position)).Magnitude > 6 then
                    L = false;
                    break;
                end;
            end;
            C:Disconnect();
            for c, l in ipairs(l:GetDescendants()) do
                if l:IsA("BasePart") and (((((l.Name == "UpperTorso" or l.Name == "LowerTorso") or l.Name == "HumanoidRootPart") or l.Name == "Head") or l.Name == "Torso")) then
                    l.CanCollide = true;
                end;
            end;
            j.CFrame = CFrame.new(i + Vector3.new(0, 3, 0));
            RH_P(8271, function()
                (getgenv()).RH_hideHeld = L;
            end);
            return L;
        end;
        local function m(c, l)
            local j;
            for l, i in ipairs((game:GetService("Players")):GetPlayers()) do
                if i ~= u and tostring(i:GetAttribute("Plot")) == tostring(c) then
                    j = i;
                end;
            end;
            local i = u.Character;
            local o, C = i and i:FindFirstChildOfClass("Humanoid"), i and i:FindFirstChild("HumanoidRootPart");
            if not ((o and C)) then
                return;
            end;
            local A = RaycastParams.new();
            A.FilterType = Enum.RaycastFilterType.Exclude;
            A.FilterDescendantsInstances = {
                i,
            };
            local function n(c)
                local l = workspace:Raycast(c + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), A);
                return l and (l.Material ~= Enum.Material.Water and l.Position.Y > c.Y - 8);
            end;
            local function y(c, l)
                local j = (l - c);
                for l = 1, math.max(1, math.floor(j.Magnitude / 3)), 1 do
                    if not n(c + j * (((l * 3) / math.max(j.Magnitude, 1)))) then
                        return false;
                    end;
                end;
                return true;
            end;
            local T, R, w = os.clock(), X(), math.huge;
            local b, J, Y = nil, 1, 0;
            local I = -1000000000;
            local function e(c, l, j)
                for i, M in ipairs({
                    -1.5,
                    0,
                    1.5,
                }) do
                    local o = workspace:Raycast(c + Vector3.new(0, M, 0), l * j, A);
                    if o and o.Instance.CanCollide then
                        return false;
                    end;
                end;
                return true;
            end;
            local W = o.WalkSpeed;
            local U = (getgenv()).RH_carryProbe == true;
            local g, m, v, V = 24, os.clock(), {}, 0;
            local P = M.Heartbeat:Connect(RH_C(8303, function()
                if o.Parent then
                    o.WalkSpeed = U and g or math.max(W, tonumber(L.WalkSpeed) or 24);
                end;
            end));
            local S, h, f = C.Position, os.clock(), false;
            while r("Thief") == true and os.clock() - T < l do
                local c, j, i = nil, math.huge, nil;
                for l, M in ipairs((game:GetService("Players")):GetPlayers()) do
                    local o = M ~= u and (M.Character and M.Character:FindFirstChild("HumanoidRootPart"));
                    if o and ((o.Position - C.Position)).Magnitude < j then
                        c, j, i = o, ((o.Position - C.Position)).Magnitude, M;
                    end;
                end;
                w = math.min(w, j);
                if U then
                    g = math.min(45, 24 + math.floor(((os.clock() - m)) / 2.5) * 3);
                    if os.clock() - V > 0.25 then
                        V = os.clock();
                        table.insert(v, string.format("%.1f spd=%d chaser=%s@%d %s", os.clock() - m, g, i and i.Name or "-", math.floor(math.min(j, 9999)), o:GetState() == Enum.HumanoidStateType.Swimming and "swim" or "run"));
                    end;
                end;
                local M;
                if j < ((tonumber(L.FleeAt) or 150)) then
                    b = nil;
                    local o = Vector3.new(C.Position.X - c.Position.X, 0, C.Position.Z - c.Position.Z);
                    o = o.Magnitude > 0.1 and o.Unit or C.CFrame.LookVector;
                    if f then
                        o = (CFrame.Angles(0, math.rad(math.random(0, 1) == 0 and 90 or -90), 0)):VectorToWorldSpace(o);
                    end;
                    for c, l in ipairs({
                        0,
                        25,
                        -25,
                        50,
                        -50,
                        75,
                        -75,
                        100,
                        -100,
                        130,
                        -130,
                        160,
                        -160,
                    }) do
                        local j = (CFrame.Angles(0, math.rad(l), 0)):VectorToWorldSpace(o);
                        local i = C.Position + j * 16;
                        if e(C.Position, j, 16) and y(C.Position, i) then
                            M = i;
                            break;
                        end;
                    end;
                    s("ขโมย", string.format("หนี %s (ห่าง %d) เหลือ %d วิ", i and i.Name or "?", j, l - ((os.clock() - T))));
                    if not U and (M and (L.Blink ~= false and (((j < ((tonumber(L.BlinkAt) or 10)) or f)) and os.clock() - I > ((tonumber(L.BlinkGap) or 3))))) then
                        I = os.clock();
                        x.blinks = ((x.blinks or 0)) + 1;
                        local c = Vector3.new(M.X - C.Position.X, 0, M.Z - C.Position.Z);
                        c = c.Magnitude > 0.1 and c.Unit or Vector3.zero;
                        local l = math.clamp(tonumber(L.BlinkStep) or 4, 2, 6);
                        for j = 1, 2, 1 do
                            local i = C.Position + c * l;
                            if c ~= Vector3.zero and (e(C.Position, c, l + 1) and y(C.Position, i)) then
                                C.CFrame += i - C.Position;
                                task.wait(0.08);
                            end;
                        end;
                        f = false;
                    end;
                elseif R and (Vector3.new(R.X - C.Position.X, 0, R.Z - C.Position.Z)).Magnitude > 10 then
                    if not b or os.clock() - Y > 3 then
                        b, J, Y = Eh(C.Position, R), 1, os.clock();
                    end;
                    while b and (b[J] and (Vector3.new(b[J].Position.X - C.Position.X, 0, b[J].Position.Z - C.Position.Z)).Magnitude < 3) do
                        J += 1;
                    end;
                    M = b and (b[J] and b[J].Position);
                    s("ขโมย", string.format("แบกกลับบ่อเรา · คนใกล้สุด %s · เหลือ %d วิ", j < 1000000 and tostring(math.floor(j)) or "-", l - ((os.clock() - T))));
                end;
                if M and not L.StealManual then
                    if L.MoveMode ~= "tp" or L.tpTo(C, M, L.TpSpeed) == "blocked" then
                        o:MoveTo(M);
                    end;
                end;
                if os.clock() - h > 0.5 then
                    f = M ~= nil and ((C.Position - S)).Magnitude < 2;
                    S, h = C.Position, os.clock();
                end;
                task.wait(L.MoveMode == "tp" and 0.05 or 0.12);
            end;
            if U then
                local c = r("Thief") ~= true and os.clock() - T < l - 1;
                local j = string.format("=== carry probe %s === dur=%.1fs minChaser=%d endSpd=%d result=%s", os.date("%H:%M:%S"), os.clock() - T, math.floor(math.min(w, 9999)), g, c and ("PULLED@spd" .. g) or (r("Thief") == true and "stillCarrying" or "homeOK"));
                RH_P(8357, function()
                    local c = j .. (table.concat(v, "") .. "");
                    if isfile("rh_carryprobe.txt") then
                        appendfile("rh_carryprobe.txt", c);
                    else
                        writefile("rh_carryprobe.txt", c);
                    end;
                end);
                RH_P(8358, function()
                    q:Notify("probe", c and ("โดนดึงที่ speed " .. (g .. " · เขียน rh_carryprobe.txt")) or "รอด/กลับบ้าน · เขียน rh_carryprobe.txt", 7, B.AccentHi);
                end);
            end;
            P:Disconnect();
            RH_P(8361, function()
                o.WalkSpeed = W;
            end);
            RH_P(8362, function()
                (getgenv()).RH_evadeMin = w;
            end);
        end;
        local function v(c)
            local l = X();
            return l ~= nil and ((Vector3.new(c.X - l.X, 0, c.Z - l.Z))).Magnitude <= (((tonumber(y.CarryTime) or 60)) * ((tonumber(y.CarrySpeed) or 15))) * 0.7;
        end;
        local function V(c)
            local j, M;
            for l, o in ipairs(l:GetTagged("FishTank")) do
                if o:IsA("Model") and (o:GetAttribute("Kind") == "pond" and (o:IsDescendantOf(workspace) and o:GetAttribute("Plot") ~= r("Plot"))) then
                    local l, C = RH_P(8372, i.fishOf, o);
                    for l, i in ipairs(l and C or {}) do
                        local C = false;
                        RH_P(8375, function()
                            C = Sh.isSecret(tostring(i.class));
                        end);
                        if i.model and (i.model.Parent and not C) then
                            local l = I(tostring(i.class)) - (((i.model:GetPivot()).Position - c.Position)).Magnitude * 0.05;
                            for c, j in ipairs((game:GetService("Players")):GetPlayers()) do
                                local M = j ~= u and (tostring(j:GetAttribute("Plot")) == tostring(o:GetAttribute("Plot")) and (j.Character and j.Character:FindFirstChild("HumanoidRootPart")));
                                if M and ((M.Position - (i.model:GetPivot()).Position)).Magnitude < 60 then
                                    l = -math.huge;
                                end;
                            end;
                            if l > -math.huge and ((not M or l > M)) then
                                j, M = {
                                    tank = o,
                                    model = i.model,
                                    i = i.index,
                                    class = i.class,
                                }, l;
                            end;
                        end;
                    end;
                end;
            end;
            return j;
        end;
        local P, h = nil, {};
        local function f()
            RH_P(8394, function()
                local c = {};
                for l, j in pairs(h) do
                    c[#c + 1] = l .. ("@" .. tostring(tonumber(j) or os.time()));
                end;
                writefile("rh_stolen_" .. (u.UserId .. ".txt"), table.concat(c, " "));
            end);
        end;
        RH_P(8395, function()
            for c, l in (readfile("rh_stolen_" .. (u.UserId .. ".txt"))):gmatch("(%d+)@(%d+)") do
                if os.time() - tonumber(l) < 1500 then
                    h[c] = tonumber(l);
                end;
            end;
        end);
        f();
        local Z = {
            ["pond.safe"] = true,
            ["pond.stashed"] = true,
            ["pond.cashHome"] = true,
        };
        local K = {
            ["pond.caught"] = true,
            ["thief.dropped"] = true,
            ["thief.jailed"] = true,
        };
        S:Add(C.OnClientEvent:Connect(RH_C(8399, function(c, l)
            local j = type(l) == "table" and (type(l.k) == "string" and l.k);
            if not j then
                return;
            end;
            if Z[j] then
                P = P == "caught" and "caught" or "got";
            elseif K[j] then
                P = "caught";
            elseif j == "pond.gotAway" then
                P = "gone";
            end;
            if j == "pond.dawn" then
                x.dawn = os.clock();
            end;
        end)));
        local function k(c, l)
            if c.WA then
                return c.WA * l ^ c.WB;
            end;
            local j = math.clamp(((l - c.LengthCm[1])) / math.max(c.LengthCm[2] - c.LengthCm[1], 0.01), 0, 1) ^ (0.8);
            return c.Kg[1] + ((c.Kg[2] - c.Kg[1])) * j ^ 1.6;
        end;
        k = RH_F(8405, k);
        local function Q(c, l)
            local j = 0;
            for c in string.gmatch(tostring(c:GetAttribute("Fish") or ""), "[^|]+") do
                local i = string.split(c, ":");
                if #i >= 4 then
                    j += 1;
                    if i[3] == l then
                        return j;
                    end;
                end;
            end;
        end;
        local function t(c)
            local l = false;
            for c, H in pairs(L.StealStars or {}) do
                if H then
                    l = true;
                end;
            end;
            return not l or ((L.StealStars or {}))[tostring(tonumber(c.Stars) or 0)] == true;
        end;
        local function N()
            local c = {};
            for l, j in ipairs(l:GetTagged("FishTank")) do
                if j:IsA("Model") and (j:GetAttribute("Kind") == "pond" and tostring(j:GetAttribute("Plot")) ~= tostring(r("Plot"))) then
                    for l in string.gmatch(tostring(j:GetAttribute("Fish") or ""), "[^|]+") do
                        local j = Sh.classOf and Sh.classOf((string.split(l, ":"))[1]);
                        if j then
                            local l = tonumber(j.Stars) or 0;
                            c[l] = ((c[l] or 0)) + 1;
                        end;
                    end;
                end;
            end;
            local j = {};
            for l = 5, 1, -1 do
                if c[l] then
                    j[#j + 1] = l .. ("★x" .. c[l]);
                end;
            end;
            return #j > 0 and table.concat(j, " ") or "ไม่เห็นบ่อที่มีปลา";
        end;
        local function E(c, j)
            local i = {};
            local M = nil;
            RH_P(8439, function()
                local c = L._richScan and L._richScan();
                if c and c.kind == "บ่อ" then
                    M = c.seed;
                end;
            end);
            for l, o in ipairs(l:GetTagged("FishTank")) do
                local C = o:GetAttribute("Plot");
                if o:IsA("Model") and (o:GetAttribute("Kind") == "pond" and (tostring(C) ~= tostring(r("Plot")) and (typeof(o:GetAttribute("Fish")) == "string" and os.clock() - ((((L._guarded or {}))[tostring(C)] or -999)) > 90))) then
                    local l = false;
                    for c, j in ipairs((game:GetService("Players")):GetPlayers()) do
                        local i = j ~= u and (tostring(j:GetAttribute("Plot")) == tostring(C) and (j.Character and j.Character:FindFirstChild("HumanoidRootPart")));
                        if i and ((i.Position - (o:GetPivot()).Position)).Magnitude < ((tonumber(L.StealOwnerMin) or 100)) then
                            l = true;
                        end;
                    end;
                    for C in string.gmatch(o:GetAttribute("Fish"), "[^|]+") do
                        local u = string.split(C, ":");
                        if #u >= 4 and (not c[u[3]] and (((((not l or j) or L.StealOwnerCheck == false) or L._reclaim)) and ((not L._forceSeed or u[3] == L._forceSeed)))) then
                            local c = Sh.classOf and Sh.classOf(u[1]);
                            local l = false;
                            RH_P(8455, function()
                                l = Sh.isSecret(u[1]);
                            end);
                            local j, C = RH_P(8456, k, c, tonumber(u[4]) or 0);
                            local A = ((c and (not l and (j and (((L._forceSeed or t(c)) or u[3] == M)))))) and Sh.catchPrice(c, C, 1) or -1;
                            if A > 0 then
                                table.insert(i, {
                                    tank = o,
                                    seed = u[3],
                                    class = u[1],
                                    v = A,
                                    cm = tonumber(u[4]) or 0,
                                });
                            end;
                        end;
                    end;
                end;
            end;
            if L.StealPick == "big" then
                table.sort(i, function(c, l)
                    if c.cm ~= l.cm then
                        return c.cm > l.cm;
                    end;
                    return c.v > l.v;
                end);
            else
                table.sort(i, function(c, l)
                    return c.v > l.v;
                end);
            end;
            if M and L.StealPick ~= "big" then
                for c, l in ipairs(i) do
                    if l.seed == M and c > 1 then
                        table.remove(i, c);
                        table.insert(i, 1, l);
                        break;
                    end;
                end;
            end;
            return i;
        end;
        E = RH_F(8435, E);
        L._stealCands, L._pondAt = E, U;
        L.evadeW = function(...)
            L._evading = true;
            local c, l = RH_P(8469, m, ...);
            L._evading = false;
            if not c then
                x.err = "evade: " .. tostring(l);
            end;
        end;
        RH_spawn(8472, function()
            while n do
                if r("Thief") == true and (L.StealWarp and (L.StealManual and (not L._evading and not L._botSteal))) then
                    local c, l, j = J(), nil, nil;
                    for i, M in ipairs(U) do
                        if c and (tostring(i) ~= tostring(r("Plot")) and ((not j or ((M - c.Position)).Magnitude < j))) then
                            l, j = i, ((M - c.Position)).Magnitude;
                        end;
                    end;
                    P = nil;
                    x.manualWarp = ((x.manualWarp or 0)) + 1;
                    local i, M = RH_P(8479, L.warpCarry, l, os.clock());
                    if i and M == "got" then
                        x.got += 1;
                    elseif i then
                        x.caught += 1;
                    else
                        x.err = "warpCarry: " .. tostring(M);
                    end;
                end;
                if r("Thief") == true and (L.Blink and not L._evading) then
                    task.wait(1.5);
                end;
                if r("Thief") == true and (L.Blink and not L._evading) then
                    L._evading = true;
                    RH_P(8485, function()
                        q:Notify("ขโมย", "แบกปลาอยู่: เปิดหนี + เทเลพอตหลบให้แล้ว", 4, B.AccentHi);
                    end);
                    local c, l = RH_P(8486, m, nil, 70);
                    if not c then
                        x.err = "evade: " .. tostring(l);
                    end;
                    L._evading = false;
                end;
                task.wait(0.2);
            end;
        end);
        RH_spawn(8493, function()
            local c, j, M, o, C, A, B = nil, nil, nil, nil, true, {}, {};
            local function y(c)
                if A[c] then
                    return;
                end;
                A[c] = true;
                table.insert(B, (c:GetAttributeChangedSignal("Fish")):Connect(RH_C(8500, function()
                    C = true;
                end)));
                table.insert(B, (c:GetAttributeChangedSignal("Lock")):Connect(RH_C(8501, function()
                    C = true;
                end)));
            end;
            for c, j in ipairs({
                "FishTank",
                "HomeTank",
            }) do
                for c, H in ipairs(l:GetTagged(j)) do
                    y(H);
                end;
                table.insert(B, (l:GetInstanceAddedSignal(j)):Connect(RH_C(8505, function(c)
                    y(c);
                    C = true;
                end)));
                table.insert(B, (l:GetInstanceRemovedSignal(j)):Connect(RH_C(8506, function(c)
                    A[c] = nil;
                    C = true;
                end)));
            end;
            local function T(c)
                if tostring(c:GetAttribute("Plot")) == tostring(r("Plot")) or typeof(c:GetAttribute("Fish")) ~= "string" then
                    return nil;
                end;
                if c:GetAttribute("Kind") == "pond" then
                    return c:IsA("Model") and ((c.PrimaryPart or c:FindFirstChildWhichIsA("BasePart", true))), "บ่อ";
                end;
                local l = c:IsA("Model") and c:FindFirstChild("TankSpot");
                if l and typeof(c:GetAttribute("Lock")) == "number" then
                    return l, "ตู้";
                end;
            end;
            local function R()
                local c;
                for l in pairs(A) do
                    local j, i = T(l);
                    if j then
                        for M in string.gmatch(l:GetAttribute("Fish"), "[^|]+") do
                            local o = string.split(M, ":");
                            local C = #o >= 4 and (Sh.classOf and Sh.classOf(o[1]));
                            local u = false;
                            RH_P(8523, function()
                                u = Sh.isSecret(o[1]);
                            end);
                            local A, L = RH_P(8524, k, C, tonumber(o[4]) or 0);
                            local n, B = RH_P(8525, function()
                                return C and (not u and (A and Sh.catchPrice(C, L, 1))) or -1;
                            end);
                            B = n and tonumber(B) or -1;
                            if B > 0 and ((not c or B > c.v)) then
                                c = {
                                    t = l,
                                    part = j,
                                    kind = i,
                                    v = B,
                                    c = o[1],
                                    seed = o[3],
                                };
                            end;
                        end;
                    end;
                end;
                return c;
            end;
            L._richScan = R;
            local function w()
                local c = i and Q(o.t, o.seed);
                local l, j = RH_P(8536, function()
                    return c and i.fishOf(o.t);
                end);
                for l, j in ipairs(l and j or {}) do
                    if j.index == c and j.class == o.c then
                        return j.model;
                    end;
                end;
            end;
            local b = 0;
            while n do
                local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                if L.EspRich and l then
                    if C or (o and not o.part.Parent) then
                        C = false;
                        o = R();
                        L._richAt = os.clock();
                        b = 0;
                        if not o then
                            L._richTxt = nil;
                        end;
                    end;
                    if o then
                        if not c then
                            c = Instance.new("BillboardGui");
                            c.Name = "RH_RichEsp";
                            c.AlwaysOnTop = true;
                            c.Size = UDim2.fromOffset(240, 38);
                            c.StudsOffset = Vector3.new(0, 4, 0);
                            c.MaxDistance = 100000;
                            j = Instance.new("TextLabel");
                            j.BackgroundTransparency = 1;
                            j.Size = UDim2.fromScale(1, 1);
                            j.Font = Enum.Font.GothamBold;
                            j.TextSize = 14;
                            j.TextWrapped = true;
                            j.TextColor3 = Color3.fromRGB(255, 215, 60);
                            j.TextStrokeTransparency = 0.3;
                            j.Parent = c;
                            c.Parent = (gethui and gethui()) or game:GetService("CoreGui");
                        end;
                        if not M or not M.Parent then
                            M = Instance.new("Highlight");
                            M.Name = "RH_RichFish";
                            M.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop;
                            M.FillColor, M.FillTransparency, M.OutlineColor = Color3.fromRGB(255, 215, 60), 0.35, Color3.fromRGB(255, 255, 255);
                            M.Parent = u:WaitForChild("PlayerGui");
                            S:Add(M);
                        end;
                        local i = w();
                        local C = i and ((i.PrimaryPart or i:FindFirstChildWhichIsA("BasePart", true))) or o.part;
                        if M.Adornee ~= i then
                            M.Adornee = i;
                        end;
                        M.Enabled = i ~= nil;
                        if c.Adornee ~= C then
                            c.Adornee = C;
                        end;
                        if os.clock() - b > 0.5 then
                            b = os.clock();
                            j.Text = string.format("%s %s ~%d · %s %s · %.0f %s", L.L("ปลาแพงสุด", "Priciest fish"), L.word("fish." .. tostring(o.c), tostring(o.c)), o.v, L.L("แปลง", "Plot"), tostring(o.t:GetAttribute("Plot")), ((C.Position - l.Position)).Magnitude * 0.28, L.L("ม.", "m"));
                            L._richTxt = j.Text;
                        end;
                        c.Enabled = true;
                    else
                        if c then
                            c.Enabled = false;
                        end;
                        if M then
                            M:Destroy();
                            M = nil;
                        end;
                    end;
                else
                    if c then
                        c.Enabled = false;
                    end;
                    if M then
                        M:Destroy();
                        M = nil;
                    end;
                    C = true;
                end;
                task.wait(0.05);
            end;
            for c, H in ipairs(B) do
                H:Disconnect();
            end;
            if c then
                c:Destroy();
            end;
            if M then
                M:Destroy();
            end;
        end);
        RH_spawn(8586, function()
            local c = (game:GetService("ReplicatedStorage")):WaitForChild("PetEv", 30);
            if not c then
                return;
            end;
            local l = c.OnClientEvent:Connect(RH_C(8589, function(c, l)
                if (L.AntiCroc == false or typeof(l) ~= "table") or not (((((l.shove or l.stun) or l.push) or l.freeze) or l.stagger)) then
                    return;
                end;
                local j = u.Character;
                local i = j and j:FindFirstChild("HumanoidRootPart");
                local o = j and j:FindFirstChildOfClass("Humanoid");
                if not ((i and o)) then
                    return;
                end;
                local C, A = i.CFrame, (o.WalkSpeed > 0 and o.WalkSpeed or 16);
                x.crocBlock = ((x.crocBlock or 0)) + 1;
                local n = os.clock();
                while os.clock() - n < 0.8 and i.Parent do
                    for c, l in ipairs(i:GetChildren()) do
                        if l:IsA("LinearVelocity") or (l:IsA("Attachment") and l.Name == "Attachment") then
                            l:Destroy();
                        end;
                    end;
                    i.AssemblyLinearVelocity, i.AssemblyAngularVelocity = Vector3.zero, Vector3.zero;
                    if ((i.Position - C.Position)).Magnitude > 0.5 then
                        i.CFrame = C;
                    end;
                    local c = o:GetState();
                    if c == Enum.HumanoidStateType.FallingDown or c == Enum.HumanoidStateType.Ragdoll then
                        o:ChangeState(Enum.HumanoidStateType.GettingUp);
                    end;
                    if o.WalkSpeed == 0 then
                        o.WalkSpeed = A;
                    end;
                    M.Heartbeat:Wait();
                end;
            end));
            S:Add(l);
        end);
        L._ownerHrp = function(c)
            for l, j in ipairs((game:GetService("Players")):GetPlayers()) do
                if j ~= u and tostring(j:GetAttribute("Plot")) == tostring(c) then
                    return j.Character and j.Character:FindFirstChild("HumanoidRootPart");
                end;
            end;
        end;
        L._warp = RH_F(8608, function(c, l, j)
            local i = J();
            if i and ((i.Position - c)).Magnitude < 20 then
                x.warp = ((x.warp or "")) .. (" " .. (tostring(l) .. ":here"));
                return true;
            end;
            local M, o = 1000000000, nil;
            for l = 1, 1, 1 do
                L._inRespawn = true;
                RH_P(8614, L.respawnAt, CFrame.new(c + Vector3.new(0, 3, 0)), j, 30);
                task.wait(0.5);
                L._inRespawn = false;
                o = J();
                M = o and ((o.Position - c)).Magnitude or 1000000000;
                if M < 40 then
                    break;
                end;
                x.warpSnap = ((x.warpSnap or 0)) + 1;
                task.wait(3);
            end;
            x.warp = ((x.warp or "")) .. string.format(" %s:%d", l, math.floor(math.min(M, 9999)));
            return M < 40;
        end);
        L.warpCarry = RH_F(8628, function(c, l)
            local j = X();
            L._evading = true;
            if r("Thief") == true then
                s("ขโมย", "ได้ของ! รีเซ็ทวาปกลับบ่อเรา");
                RH_P(8636, function()
                    local c = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                    if c then
                        c.Health = 0;
                    end;
                end);
                RH_P(8637, function()
                    u.CharacterAdded:Wait();
                end);
                task.wait(0.5);
                local c = J();
                x.homeOk = j and (c and ((c.Position - j)).Magnitude < 40);
                x.warp = ((x.warp or "")) .. string.format(" home:%d", ((j and c)) and math.floor(((c.Position - j)).Magnitude) or -1);
                local l = os.clock();
                while P == nil and os.clock() - l < 6 do
                    task.wait(0.2);
                end;
                L._evading = false;
                if r("Thief") == true and (j and not x.homeOk) then
                    L._evading = true;
                    local c = L._warp(j, "home2");
                    L._evading = false;
                    x.homeOk = c;
                    local l = os.clock();
                    while P == nil and (r("Thief") == true and os.clock() - l < 4) do
                        task.wait(0.2);
                    end;
                end;
            end;
            L._evading = false;
            if r("Thief") == true then
                L.evadeW(c, ((tonumber(y.CarryTime) or 60)) + 3);
            end;
            if P ~= "got" then
                return P;
            end;
            if j then
                s("ขโมย", "รีเซ็ทอีกครั้ง เกิดที่บ่อเรา");
                L._warp(j, "flee");
                local l = L._ownerHrp(c);
                x.fleeD = l and math.floor(((l.Position - j)).Magnitude) or -1;
            end;
            local i = tonumber(y.StealGap) or 60;
            while n and os.clock() - l < i + 1 do
                s("ขโมย", string.format("หลบอยู่ รออีก %d วิ", math.ceil((i + 1) - ((os.clock() - l)))));
                task.wait(1);
            end;
            if L.StealAfter == "home" then
                L._stealRest = true;
                if j then
                    L._warp(j, "back");
                end;
            end;
            if L.StealAfter == "one" then
                L._stealRest = true;
                L._stealLoop = nil;
                q:Notify("ขโมย", "ขโมยได้ 1 ตัวแล้ว หยุดตามที่ตั้งไว้", 5, B.Good);
            end;
            return P;
        end);
        local function a()
            local c = J();
            if not ((c and i)) then
                x.why = "no hrp/TankLife";
                return;
            end;
            local l = {};
            if L.StealWarp or L._jailWarp then
                for l, j in ipairs(U) do
                    if tostring(l) ~= tostring(r("Plot")) and ((j - c.Position)).Magnitude > 300 then
                        L.stream(j, 2);
                    end;
                end;
            end;
            local j = (E(l))[1];
            local M = L.StealOwnerCheck ~= false and not L._reclaim;
            local C, A = L._ownerHrp, L._warp;
            if not j and (M and (E(l, true))[1]) then
                local c = os.clock();
                repeat
                    s("ขโมย", "เจ้าของอยู่ใกล้บ่อ (<100) รอให้ห่างก่อน");
                    task.wait(1);
                    j = (E(l))[1];
                until ((j or not R()) or os.clock() - c > 120) or not n;
                x.ownerWait = ((x.ownerWait or 0)) + math.floor(os.clock() - c);
            end;
            if not j then
                x.why = "no candidate";
                e = (os.clock() - ((tonumber(y.StealGap) or 60))) + 15;
                s("ขโมย", "ไม่เจอปลาในบ่อคนอื่น (หรือเจ้าของยืนเฝ้า)");
                return;
            end;
            local T = j.tank:GetAttribute("Plot");
            local w = U[tonumber(T) or 0] or (j.tank:GetPivot()).Position;
            if not b(w, ((tonumber(y.StealHold) or 4)) + 5) then
                x.why = L._stealWhy;
                e = (os.clock() - ((tonumber(y.StealGap) or 60))) + 15;
                return;
            end;
            qh = true;
            L._busyBy = "L4725";
            L._botSteal = true;
            e = os.clock();
            x.tries += 1;
            x.chaseMin = nil;
            x.hop = 0;
            P = nil;
            RH_P(8681, function()
                (getgenv()).RH_stealPlot = T;
            end);
            RH_P(8682, function()
                u.Character.Humanoid:UnequipTools();
            end);
            s("ขโมย", string.format("ไปบ่อ แปลง %s: %s (~%d)", tostring(T), ug("fish." .. tostring(j.class), tostring(j.class)), j.v));
            local Y = os.clock();
            local I = L.StealWarp or L._jailWarp;
            L._jailWarp = nil;
            local W = w;
            local function m()
                local c, l = Q(j.tank, j.seed), (j.tank:GetPivot()).Position;
                local M, o = RH_P(8692, i.fishOf, j.tank);
                for j, i in ipairs(((c and (M and type(o) == "table"))) and o or {}) do
                    if type(i) == "table" and (i.index == c and (i.model and i.model.Parent)) then
                        local c = (i.model:GetPivot()).Position;
                        local j = Vector3.new(c.X - l.X, 0, c.Z - l.Z);
                        if j.Magnitude > 13 then
                            j = j.Unit * 13;
                        end;
                        x.warpOnFish = ((x.warpOnFish or 0)) + 1;
                        return CFrame.new(Vector3.new(l.X + j.X, c.Y + 4, l.Z + j.Z));
                    end;
                end;
            end;
            if I then
                W = (j.tank:GetPivot()).Position + Vector3.new(0, 4, 0);
                L.stream((j.tank:GetPivot()).Position, 2);
                local c = Q(j.tank, j.seed);
                local l, M = RH_P(8706, i.fishOf, j.tank);
                for l, j in ipairs(((c and (l and type(M) == "table"))) and M or {}) do
                    if type(j) == "table" and (j.index == c and (j.model and j.model.Parent)) then
                        W = (j.model:GetPivot()).Position + Vector3.new(0, 4, 0);
                        x.warpOnFish = ((x.warpOnFish or 0)) + 1;
                    end;
                end;
            end;
            if I then
                local c = m();
                if c then
                    W = c.Position;
                end;
            end;
            if ((W - c.Position)).Magnitude > 16 and not ((I and A(W, "go", m))) then
                Gh(w, 90);
            end;
            if I then
                local l, i = J(), u.Character and u.Character:FindFirstChildOfClass("Humanoid");
                if i and i.SeatPart then
                    i.Sit = false;
                    task.wait(0.3);
                end;
                local M = (j.tank:GetPivot()).Position;
                for c = 1, 60, 1 do
                    if not l then
                        break;
                    end;
                    local j = Vector3.new(M.X - l.Position.X, 0, M.Z - l.Position.Z);
                    if j.Magnitude < 1.5 then
                        break;
                    end;
                    l.CFrame = CFrame.new(l.Position + j.Unit * math.min(2, j.Magnitude)) * l.CFrame.Rotation;
                    l.AssemblyLinearVelocity = Vector3.zero;
                    task.wait();
                end;
                local C = Q(j.tank, j.seed);
                if C and r("Thief") ~= true then
                    (getgenv()).RH_lastMsg = nil;
                    local c = os.clock();
                    RH_fire(o, 8728, "pondSteal", {
                        plot = T,
                        i = C,
                    });
                    while r("Thief") ~= true and os.clock() - c < 1.2 do
                        task.wait(0.05);
                    end;
                    x.fastGrab = string.format("%s %.2fs %s", tostring(r("Thief") == true), os.clock() - c, tostring((getgenv()).RH_lastMsg));
                end;
                c = J() or c;
            end;
            x.goSec = math.floor(os.clock() - Y);
            if c and (u.Character and not c:IsDescendantOf(u.Character)) then
                c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
            end;
            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
            end;
            local v = u.Character and u.Character:FindFirstChildOfClass("Humanoid");
            local V = RaycastParams.new();
            V.FilterType = Enum.RaycastFilterType.Exclude;
            V.FilterDescendantsInstances = {
                u.Character,
            };
            local function S(l)
                for j = 3, 10, 1 do
                    local i, M;
                    for o = 0, 23, 1 do
                        local C = ((o / 24) * math.pi) * 2;
                        local u = workspace:Raycast(Vector3.new(l.X + math.cos(C) * j, l.Y + 15, l.Z + math.sin(C) * j), Vector3.new(0, -40, 0), V);
                        if u and (u.Material ~= Enum.Material.Water and (u.Instance.CanCollide and ((not M or ((u.Position - c.Position)).Magnitude < M)))) then
                            i, M = u.Position + Vector3.new(0, 3, 0), ((u.Position - c.Position)).Magnitude;
                        end;
                    end;
                    if i then
                        return i;
                    end;
                end;
            end;
            local Z, K, d, k, z = 0, os.clock(), os.clock(), false, nil;
            s("ขโมย", "กำลังขโมย (" .. (tostring(y.StealHold or 4) .. " วิ)"));
            while os.clock() - d < 30 do
                if r("Thief") == true then
                    break;
                end;
                z = Q(j.tank, j.seed);
                if not z then
                    l[j.seed] = true;
                    x.retarget = ((x.retarget or 0)) + 1;
                    local i;
                    for l, j in ipairs(E(l)) do
                        if ((((U[tonumber(j.tank:GetAttribute("Plot")) or 0] or (j.tank:GetPivot()).Position)) - c.Position)).Magnitude < 120 then
                            i = j;
                            break;
                        end;
                    end;
                    if not i or os.clock() - d > 22 then
                        j = nil;
                        break;
                    end;
                    j, Z = i, 0;
                    T = j.tank:GetAttribute("Plot");
                    RH_P(8764, function()
                        (getgenv()).RH_stealPlot = T;
                    end);
                    s("ขโมย", "ปลาเป้าหายไป เปลี่ยนเป็น " .. ug("fish." .. tostring(j.class), tostring(j.class)));
                else
                    local o, A = nil, math.huge;
                    for l, j in ipairs(i.fishOf(j.tank)) do
                        if j.index == z then
                            o = j.model;
                        elseif j.model and j.model.Parent then
                            A = math.min(A, (((j.model:GetPivot()).Position - c.Position)).Magnitude);
                        end;
                    end;
                    local n, B = math.huge, nil;
                    for l, j in ipairs((game:GetService("Players")):GetPlayers()) do
                        local i = j ~= u and (j.Character and j.Character:FindFirstChild("HumanoidRootPart"));
                        if i and ((i.Position - c.Position)).Magnitude < n then
                            n, B = ((i.Position - c.Position)).Magnitude, j.Name;
                        end;
                    end;
                    x.lastNear = tostring(B) .. ("@" .. math.floor(math.min(n, 9999)));
                    local R = M and C(T);
                    if R and ((R.Position - (j.tank:GetPivot()).Position)).Magnitude < ((tonumber(L.StealOwnerMin) or 100)) then
                        Z, K = 0, os.clock();
                        x.ownerHold = ((x.ownerHold or 0)) + 1;
                        s("ขโมย", "เจ้าของเข้าใกล้บ่อ รอให้ห่าง >= 100");
                        if v then
                            v:MoveTo(c.Position);
                        end;
                        task.wait(0.3);
                        continue;
                    end;
                    if n < ((tonumber(L.StealAbortNear) or 45)) and (M and not L._forceSeed) then
                        for c, i in ipairs(E(l)) do
                            if i.tank == j.tank then
                                l[i.seed] = true;
                            end;
                        end;
                        x.aborted = ((x.aborted or 0)) + 1;
                        s("ขโมย", "มีคนเข้าใกล้ (" .. (x.lastNear .. ") ยกเลิกบ่อนี้"));
                        local i, M;
                        if ((x.hop or 0)) < 2 then
                            for c, l in ipairs(E(l)) do
                                local j = U[tonumber(l.tank:GetAttribute("Plot")) or 0] or (l.tank:GetPivot()).Position;
                                local o = true;
                                for c, l in ipairs((game:GetService("Players")):GetPlayers()) do
                                    local i = l ~= u and (l.Character and l.Character:FindFirstChild("HumanoidRootPart"));
                                    if i and ((i.Position - j)).Magnitude < 100 then
                                        o = false;
                                    end;
                                end;
                                if o and b(j, ((tonumber(y.StealHold) or 4)) + 5) then
                                    i, M = l, j;
                                    break;
                                end;
                            end;
                        end;
                        if not i then
                            j = nil;
                            break;
                        end;
                        x.hop = ((x.hop or 0)) + 1;
                        j, Z, T = i, 0, i.tank:GetAttribute("Plot");
                        RH_P(8807, function()
                            (getgenv()).RH_stealPlot = T;
                        end);
                        s("ขโมย", "ย้ายไปบ่อ แปลง " .. tostring(T));
                        Gh(M, 60);
                        if c and (u.Character and not c:IsDescendantOf(u.Character)) then
                            c = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or c;
                        end;
                        if v and (u.Character and not v:IsDescendantOf(u.Character)) then
                            v = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or v;
                        end;
                        d = os.clock();
                        continue;
                    end;
                    if v and (v:GetState() == Enum.HumanoidStateType.Swimming and not ((L.StealSwim ~= false and (o and o.Parent)))) then
                        x.wade = ((x.wade or 0)) + 1;
                        local l, j;
                        for i = 3, 18, 3 do
                            for M = 0, 15, 1 do
                                local o = ((M / 16) * math.pi) * 2;
                                local C = workspace:Raycast(Vector3.new(c.Position.X + math.cos(o) * i, c.Position.Y + 12, c.Position.Z + math.sin(o) * i), Vector3.new(0, -30, 0), V);
                                if C and (C.Material ~= Enum.Material.Water and (C.Instance.CanCollide and (C.Position.Y > c.Position.Y - 1.5 and ((not j or i < j))))) then
                                    l, j = C.Position + Vector3.new(0, 3, 0), i;
                                end;
                            end;
                            if l then
                                break;
                            end;
                        end;
                        v.Jump = true;
                        if l then
                            v:MoveTo(l);
                            if x.wade % 6 == 0 then
                                c.CFrame += ((l - c.Position)).Unit * 3 + Vector3.new(0, 2, 0);
                            end;
                        end;
                        Z = 0;
                        task.wait(0.4);
                    elseif o then
                        local i = (((o:GetPivot()).Position - c.Position)).Magnitude;
                        x.chaseMin = math.min(x.chaseMin or 999, i);
                        j.near = j.near or os.clock();
                        if not I and (i > 12 and os.clock() - j.near > ((L.StealSwim ~= false and 18 or 10))) then
                            j.near = nil;
                            l[j.seed] = true;
                            local c = (E(l))[1];
                            if c and c.tank == j.tank then
                                j, Z = c, 0;
                                x.retarget = ((x.retarget or 0)) + 1;
                            end;
                        end;
                        local M = not I and (A < i and i > 4);
                        if M then
                            x.waitNearest = ((x.waitNearest or 0)) + 1;
                        end;
                        local C = (j.tank:GetPivot()).Position;
                        local u = I and (Vector3.new(c.Position.X - C.X, 0, c.Position.Z - C.Z)).Magnitude > 15;
                        if u then
                            x.farPond = ((x.farPond or 0)) + 1;
                        end;
                        if (I and u) or (not I and ((i > 12 or M))) then
                            local l = (o:GetPivot()).Position;
                            local i = (not I) and S(l) or nil;
                            if I then
                                local j = Vector3.new(l.X - C.X, 0, l.Z - C.Z);
                                if j.Magnitude > 13 then
                                    j = j.Unit * 13;
                                end;
                                local i = Vector3.new(C.X + j.X, math.max(l.Y + 3, math.min(c.Position.Y, l.Y + 6)), C.Z + j.Z);
                                local M = i - c.Position;
                                c.CFrame = CFrame.new(c.Position + ((M.Magnitude > 2 and M.Unit * 2 or M))) * c.CFrame.Rotation;
                                c.AssemblyLinearVelocity = Vector3.zero;
                                x.glide = ((x.glide or 0)) + 1;
                            end;
                            if not I and (L.StealSwim ~= false and (v and ((not i or (Vector3.new(i.X - l.X, 0, i.Z - l.Z)).Magnitude > 10)))) then
                                x.swim = ((x.swim or 0)) + 1;
                                v:MoveTo(l);
                                i = nil;
                            end;
                            if i and v then
                                local l, M = i - c.Position, false;
                                local o = math.max(1, math.floor(l.Magnitude / 2));
                                for j = 1, o, 1 do
                                    local i = c.Position + l * ((j / o));
                                    local C = workspace:Raycast(Vector3.new(i.X, i.Y + 10, i.Z), Vector3.new(0, -25, 0), V);
                                    if C and C.Material == Enum.Material.Water then
                                        M = true;
                                        break;
                                    end;
                                end;
                                if M then
                                    if not j.rt or os.clock() - j.rtT > 0.7 then
                                        j.rt, j.rtT = Eh(c.Position, i), os.clock();
                                    end;
                                    local l = j.rt and ((j.rt[3] or j.rt[#j.rt]));
                                    if l then
                                        v:MoveTo(l.Position);
                                    end;
                                else
                                    v:MoveTo(i);
                                end;
                            end;
                            Z = 0;
                        else
                            j.near = os.clock();
                            Z += os.clock() - K;
                        end;
                        if Z >= ((tonumber(y.StealHold) or 4)) + 0.2 then
                            k = true;
                            break;
                        end;
                    elseif I then
                        local l = (j.tank:GetPivot()).Position + Vector3.new(0, 4, 0);
                        local i = l - c.Position;
                        if i.Magnitude > 3 then
                            c.CFrame = CFrame.new(c.Position + ((i.Magnitude > 2 and i.Unit * 2 or i))) * c.CFrame.Rotation;
                            c.AssemblyLinearVelocity = Vector3.zero;
                        end;
                    elseif v then
                        v:MoveTo(U[tonumber(T) or 0] or (j.tank:GetPivot()).Position);
                    end;
                end;
                K = os.clock();
                task.wait(0.1);
            end;
            if k or r("Thief") == true then
                (getgenv()).RH_lastMsg = nil;
                local l = C(T);
                RH_P(8882, function()
                    local l, M = (j.tank:GetPivot()).Position, nil;
                    for c, l in ipairs(i.fishOf(j.tank)) do
                        if l.index == z then
                            M = l.model;
                        end;
                    end;
                    x.fireDbg = string.format("dPivotH=%.1f dPivot=%.1f dFish=%.1f dy=%.1f", (Vector3.new(c.Position.X - l.X, 0, c.Position.Z - l.Z)).Magnitude, ((c.Position - l)).Magnitude, M and (((M:GetPivot()).Position - c.Position)).Magnitude or -1, c.Position.Y - l.Y);
                end);
                x.ownerAtFire = l and math.floor(((l.Position - (j.tank:GetPivot()).Position)).Magnitude) or -1;
                if r("Thief") ~= true then
                    RH_fire(o, 8885, "pondSteal", {
                        plot = T,
                        i = z,
                    });
                end;
                local M = os.clock();
                while os.clock() - M < 5 and (r("Thief") ~= true and (P ~= "gone" and ((getgenv()).RH_lastMsg ~= "pond.tookBack" and (getgenv()).RH_lastMsg ~= "pond.guarded"))) do
                    task.wait(0.1);
                end;
                if r("Thief") == true then
                    local c = X();
                    h[j.seed] = os.time();
                    f();
                    s("ขโมย", "ได้ของ! แบกกลับบ่อตัวเอง (60 วิ)");
                    if c then
                        L.stream(c, 5);
                    end;
                    if L.StealWarp then
                        L.warpCarry(T, e);
                    elseif not (((getgenv()).RH_useHide and g(((tonumber(y.CarryTime) or 60)) + 3))) then
                        L.evadeW(T, ((tonumber(y.CarryTime) or 60)) + 3);
                    end;
                    local l = os.clock();
                    while r("Thief") == true and os.clock() - l < 5 do
                        task.wait(0.2);
                    end;
                    if P == "got" then
                        x.got += 1;
                        q:Notify("ขโมย", "หนีรอด ปลาเป็นของเรา", 5, B.Good);
                    else
                        x.caught += 1;
                        q:Notify("ขโมย", "โดนจับ/ของหลุด (" .. (tostring(P) .. ")"), 5, B.Bad);
                    end;
                elseif (getgenv()).RH_lastMsg == "pond.guarded" then
                    L._guarded = L._guarded or {};
                    L._guarded[tostring(T)] = os.clock();
                    x.guarded = ((x.guarded or 0)) + 1;
                elseif (getgenv()).RH_lastMsg == "pond.tookBack" then
                    x.reclaimed = ((x.reclaimed or 0)) + 1;
                    if L._lost then
                        L._lost[j.seed] = nil;
                    end;
                    q:Notify("เอาคืน", "เอาปลาของเราคืนจากบ่อโจรแล้ว", 5, B.Good);
                else
                    x.refused = ((x.refused or 0)) + 1;
                    q:Notify("ขโมย", "เกมไม่ให้ขโมยตัวนี้ (" .. (L.msgTh((getgenv()).RH_lastMsg or P) .. ")"), 5, B.Bad);
                end;
            elseif not j then
                s("ขโมย", "ปลาเป้าหายหมด ข้ามรอบนี้");
            end;
            qh = false;
            L._botSteal = nil;
            RH_P(8916, function()
                (getgenv()).RH_stealPlot = nil;
            end);
        end;
        a = RH_F(8657, a);
        local function F()
            local c = W();
            if not c and (X() and J()) then
                qh = true;
                L._busyBy = "L4891";
                s("ขโมย", "เช้าแล้ว เดินกลับบ่อเพื่อย้ายปลาที่ขโมยมา");
                RH_P(8928, function()
                    u.Character.Humanoid:UnequipTools();
                end);
                Gh(X(), 120);
                local l = os.clock();
                repeat
                    task.wait(0.3);
                    c = W();
                until c or os.clock() - l > 4;
                qh = false;
            end;
            if not c then
                L._dawnFailT = os.clock();
                return;
            end;
            local l = {};
            for c in string.gmatch(tostring(c:GetAttribute("Fish") or ""), "[^|]+") do
                local j = string.split(c, ":");
                if j[3] and h[j[3]] then
                    l[j[3]] = true;
                end;
            end;
            if not next(l) then
                h = {};
                f();
                return;
            end;
            local j = X();
            if not ((J() and j)) then
                return;
            end;
            qh = true;
            L._busyBy = "L4904";
            RH_P(8940, function()
                u.Character.Humanoid:UnequipTools();
            end);
            s("ขโมย", "เช้าแล้ว ย้ายปลาที่ขโมยจากบ่อเข้าตู้");
            Gh(j, 90);
            lh = nil;
            RH_fire(o, 8944, "tankOpen", "pond");
            local i = os.clock();
            while not lh and os.clock() - i < 3 do
                task.wait(0.1);
            end;
            local M, C = 0, nil;
            for c, j in ipairs(lh and lh.fish or {}) do
                if l[tostring(j.seed)] then
                    (getgenv()).RH_lastMsg = nil;
                    RH_fire(o, 8951, "tankOut", {
                        slot = "pond",
                        uid = j.uid,
                    });
                    local c = os.clock();
                    repeat
                        task.wait(0.1);
                    until (getgenv()).RH_lastMsg or os.clock() - c > 2;
                    C = (getgenv()).RH_lastMsg;
                    if C == "safe.bucketFull" then
                        Qh("steal", "ถังเต็ม ย้ายปลาที่ขโมยไม่ได้");
                        break;
                    end;
                    L.KeepUid = L.KeepUid or {};
                    L.KeepUid[j.uid] = true;
                    M += 1;
                end;
            end;
            x.moved = ((x.moved or 0)) + M;
            x.moveMsg = tostring(C) .. ((lh and "" or " noTankState"));
            h = {};
            f();
            task.wait(1);
            if M > 0 then
                local c = "off";
                if L.AutoSafe and L.toSafe then
                    local l, j = L.toSafe(nil, true);
                    c = tostring(j);
                    x.safe = tostring(l) .. (" " .. c);
                end;
                tg();
                if L.AutoSafe and (L.toSafe and c:find("bucketFull", 1, true)) then
                    local c, l = L.toSafe(nil, true);
                    x.safe = x.safe .. (" | 2nd " .. (tostring(c) .. (" " .. tostring(l))));
                end;
                for c in pairs(L._safeOut or {}) do
                    if L.KeepUid then
                        L.KeepUid[c] = nil;
                    end;
                end;
                L._safeOut = {};
            end;
            qh = false;
            q:Notify("ขโมย", "ย้ายปลาที่ขโมยเข้าตู้ " .. (M .. " ตัว"), 5, B.Good);
        end;
        F = RH_F(8920, F);
        RH_P(8979, function()
            (getgenv()).RH_dawnMove = F;
            (getgenv()).RH_stolenSeeds = function()
                return h;
            end;
        end);
        local D = nil;
        local G = {};
        RH_P(8984, function()
            (getgenv()).RH_pickTok = G;
        end);
        S:Add(C.OnClientEvent:Connect(RH_C(8985, function(c, l)
            if c == "lockgame" and type(l) == "table" then
                D = {
                    seed = tonumber(l.seed) or 0,
                    speed = tonumber(l.speed) or 0.5,
                    off = tonumber(l.off) or 0,
                    mid = tonumber(l.mid) or 0,
                    width = tonumber(l.width) or 0.8,
                    last = 0,
                    wait = false,
                };
                x.picks += 1;
            elseif c == "locktap" and (D and type(l) == "table") then
                D.wait = false;
                D.last = os.clock();
                if type(l.mid) == "number" and l.ok then
                    D.mid = l.mid;
                end;
                if type(l.speed) == "number" and type(l.off) == "number" then
                    D.speed, D.off = l.speed, l.off;
                end;
            elseif c == "lockend" then
                if type(l) == "table" and l.ok then
                    x.opened += 1;
                    q:Notify("งัดกุญแจ", "เปิดตู้ได้แล้ว", 5, B.Good);
                end;
                D = nil;
            end;
        end)));
        S:Add(M.Heartbeat:Connect(RH_C(8998, function()
            if not ((D and ((((L.AutoPick or L.AutoTankSteal) or L.StealManual)) and A))) then
                return;
            end;
            local c = nil;
            RH_P(9000, function()
                c = (getgenv()).RH_pickTok;
            end);
            if c ~= nil and c ~= G then
                return;
            end;
            local l = os.clock();
            if D.wait and l - D.last < 1.2 then
                return;
            end;
            if l - D.last < 0.25 then
                return;
            end;
            local j = workspace:GetServerTimeNow() + 0.06;
            local i = ((A.needle(D.seed, j, D.speed) + D.off)) % ((math.pi * 2));
            if A.angleGap(i, D.mid) <= D.width * 0.4 then
                D.last, D.wait = l, true;
                RH_fire(o, 9009, "tankPick", {
                    a = "tap",
                });
            end;
        end)));
        local function ch()
            local c = 0;
            for H in (tostring(r("Crowbars") or "")):gmatch(":(%d+)") do
                c += tonumber(H);
            end;
            return c;
        end;
        local function Hh()
            local c = Sh.Crowbars or {};
            for l, j in ipairs({
                "steel",
                "iron",
                "wood",
            }) do
                local i = tonumber(c[j] and c[j].Price) or 1000000000000;
                if eg() >= i then
                    local c = Zg("menu:forge");
                    local l = c and cg(c);
                    local M = J();
                    if not ((l and M)) then
                        Qh("crowbar", "ไม่เจอโรงตีเหล็ก");
                        return false;
                    end;
                    local C = qh;
                    qh = true;
                    L._busyBy = "L4988";
                    local u = M.Position;
                    local A = ch();
                    s("ขโมย", "ไปซื้อชะแลง " .. (j .. (" (" .. (i .. " บ.)"))));
                    if Gh(l + ((M.Position - l)).Unit * 3, 120) then
                        Hg(c);
                        task.wait(0.6);
                        RH_fire(o, 9029, "shop", {
                            stall = "forge",
                            item = "crowbar:" .. j,
                        });
                        task.wait(1.5);
                    end;
                    local n = ch() > A;
                    q:Notify("ชะแลง", n and ("ซื้อชะแลง " .. (j .. " แล้ว")) or "ซื้อชะแลงไม่สำเร็จ", 5, n and B.Good or B.Bad);
                    if not n then
                        Qh("crowbar", "ซื้อชะแลงไม่สำเร็จ");
                    end;
                    Gh(u);
                    qh = C;
                    return n;
                end;
            end;
            Qh("crowbar", "เงินไม่พอซื้อชะแลง (ไม้ 300)");
            return false;
        end;
        Hh = RH_F(9013, Hh);
        RH_P(9042, function()
            (getgenv()).RH_buyBar = Hh;
            (getgenv()).RH_bars = ch;
        end);
        L._lost = L._lost or {};
        RH_spawn(9047, function()
            local c = {};
            while n do
                local l = W();
                if l then
                    local j = {};
                    for c in string.gmatch(tostring(l:GetAttribute("Fish") or ""), "[^|]+") do
                        local l = string.split(c, ":");
                        if l[3] then
                            j[l[3]] = true;
                        end;
                    end;
                    L._pondPrev, c = c, j;
                end;
                task.wait(1);
            end;
        end);
        S:Add(C.OnClientEvent:Connect(RH_C(9059, function(c, l)
            if type(l) == "table" and l.k == "pond.robbed" then
                RH_delay(9061, 1.5, function()
                    local c, l = W(), {};
                    for c in string.gmatch(tostring(c and c:GetAttribute("Fish") or ""), "[^|]+") do
                        local j = string.split(c, ":");
                        if j[3] then
                            l[j[3]] = true;
                        end;
                    end;
                    for c in pairs(L._pondPrev or {}) do
                        if not l[c] and not h[c] then
                            L._lost[c] = os.clock();
                        end;
                    end;
                end);
            end;
        end)));
        local function ph()
            for c, j in pairs(L._lost) do
                if os.clock() - j > 400 then
                    L._lost[c] = nil;
                else
                    local j;
                    for l, i in ipairs(l:GetTagged("FishTank")) do
                        if i:GetAttribute("Kind") == "pond" and (tostring(i:GetAttribute("Plot")) ~= tostring(r("Plot")) and (tostring(i:GetAttribute("Fish") or "")):find(":" .. (c .. ":"), 1, true)) then
                            j = i;
                        end;
                    end;
                    if j then
                        x.reclaimTry = ((x.reclaimTry or 0)) + 1;
                        s("เอาคืน", "ปลาของเราอยู่บ่อ แปลง " .. (tostring(j:GetAttribute("Plot")) .. " ไปเอาคืน"));
                        L._forceSeed, L._reclaim = c, true;
                        RH_P(9080, a);
                        L._forceSeed, L._reclaim = nil, nil;
                        return true;
                    end;
                end;
            end;
        end;
        ph = RH_F(9068, ph);
        RH_P(9087, function()
            (getgenv()).RH_reclaim = ph;
        end);
        local Oh = {
            ["no candidate"] = "ไม่เจอปลาที่ขโมยได้ (บ่อว่าง / เจ้าของอยู่ใกล้ / ไม่ตรงดาวที่ติ๊ก)",
            ["no hrp/TankLife"] = "ตัวละครหรือระบบบ่อของเกมยังไม่พร้อม",
        };
        L.stealTry = RH_F(9090, function(c)
            local l = workspace:GetServerTimeNow();
            local i;
            if not R() then
                i = string.format("ขโมยได้เฉพาะ 19:00-05:30 · ตอนนี้ %02d:%02d", math.floor(j.ClockTime), math.floor((j.ClockTime % 1) * 60));
            elseif r("Thief") == true then
                i = "กำลังแบกปลาที่ขโมยอยู่ เอากลับบ่อก่อน";
            elseif ((tonumber(r("JailUntil")) or 0)) > l then
                i = string.format("ติดคุกอยู่ อีก %d วิ", math.ceil(r("JailUntil") - l));
            elseif os.clock() - e < ((tonumber(y.StealGap) or 60)) and x.tries > 0 then
                i = string.format("เกมให้ขโมยทุก %d วิ · รออีก %d วิ", tonumber(y.StealGap) or 60, math.ceil(((tonumber(y.StealGap) or 60)) - ((os.clock() - e))));
            end;
            if i then
                L.tell("steal", "ขโมย", i, true, c and 0 or 60);
                return false;
            end;
            local M = x.tries;
            x.why = nil;
            local o, C = RH_P(9100, a);
            if not o then
                qh = false;
                x.err = "steal: " .. tostring(C);
                L.tell("steal", "ขโมย", "ผิดพลาด: " .. tostring(C), true, 0);
                return false;
            end;
            if x.tries == M then
                local l = tostring(x.why or "");
                L.tell("steal", "ขโมย", Oh[l] or (l:find("^time left") and "กลางคืนเหลือไม่พอเดินไปถึงบ่อ" or (l ~= "" and l or "ยังขโมยไม่ได้")), true, c and 0 or 60);
                return false;
            end;
            return true;
        end);
        RH_spawn(9109, function()
            while n do
                task.wait(3);
                if L.AutoDefend and (R() and (next(L._lost) and (not qh and (not L._defending and (d() == "idle" and (r("Thief") ~= true and os.clock() - e > 8)))))) then
                    RH_P(9112, ph);
                end;
                L._nightTheft = L.AutoSteal and (not L.StealManual and R());
                do
                    local c = false;
                    for l, j in pairs(h) do
                        if os.time() - ((tonumber(j) or 0)) > 1500 then
                            h[l] = nil;
                            c = true;
                        end;
                    end;
                    if c then
                        f();
                    end;
                end;
                local c = not R() and (next(h) ~= nil and (not qh and (r("Thief") ~= true and os.clock() - ((L._dawnFailT or -999)) > 120)));
                if c then
                    local c = d();
                    if c ~= "idle" and (c ~= "fight" and (c ~= "strike" and c ~= "landing")) then
                        L._stealDue = true;
                        z(0);
                        RH_fire(o, 9121, "cancel");
                        local c = os.clock();
                        repeat
                            task.wait(0.2);
                        until d() == "idle" or os.clock() - c > 3;
                    end;
                end;
                if c and (d() == "idle" and not qh) then
                    L._stealDue = true;
                    local c, l = RH_P(9125, F);
                    if not c then
                        x.err = "dawn: " .. tostring(l);
                        qh = false;
                    end;
                end;
                if L.AutoSteal and R() then
                    x.gate = string.format("busy=%s phase=%s thief=%s jail=%s gap=%.0f def=%s", tostring(qh), tostring(d()), tostring(r("Thief")), tostring(r("JailUntil")), os.clock() - e, tostring(L._defending));
                end;
                if not R() then
                    L._stealRest = nil;
                end;
                if ((tonumber(r("JailUntil")) or 0)) > workspace:GetServerTimeNow() then
                    L._wasJailed = true;
                elseif L._wasJailed then
                    L._wasJailed = nil;
                    L._jailWarp = (L.AutoSteal and not L.StealManual) or nil;
                    x.jailOut = ((x.jailOut or 0)) + 1;
                end;
                local l = L.AutoSteal and (not L.StealManual and (R() and (not qh and (not L._stealRest and (not L._stealLoop and (r("Thief") ~= true and (((tonumber(r("JailUntil")) or 0)) < workspace:GetServerTimeNow() and os.clock() - e > ((tonumber(y.StealGap) or 60)) + 2)))))));
                L._stealDue = l;
                if l then
                    local c = d();
                    if c ~= "idle" and (c ~= "fight" and (c ~= "strike" and c ~= "landing")) then
                        z(0);
                        RH_fire(o, 9137, "cancel");
                        local c = os.clock();
                        repeat
                            task.wait(0.2);
                        until d() == "idle" or os.clock() - c > 3;
                    end;
                end;
                if l and (d() == "idle" and not qh) then
                    if L.AutoSteal and not L.StealManual then
                        L.stealTry(false);
                    end;
                end;
                if L.AutoTankSteal and (L.AutoBar and (not L.StealManual and (not D and (not qh and (R() and (d() == "idle" and (r("Thief") ~= true and (((tonumber(r("JailUntil")) or 0)) < workspace:GetServerTimeNow() and (ch() <= 0 and not zh("crowbar")))))))))) then
                    local c, l = RH_P(9148, Hh);
                    if not c then
                        x.err = "bar: " .. tostring(l);
                        qh = false;
                    end;
                end;
                L._stealDue = false;
            end;
        end);
        do
            local c, l = (q:AddTab("ขโมยปลา", "", {
                Order = 6,
            })):Split();
            L.ui.steal = L.ui.box(c, "ขโมยบ่อดิน");
            L.ui.tank, L.ui.bar = L.ui.box(c, "งัดตู้"), L.ui.box(c, "ชะแลง");
            L.ui.flee = L.ui.box(l, "หลบตอนแบกของ");
            L.ui.dusk = L.ui.box(l, "กลับบ้านก่อนมืด");
        end;
        local jh = L.ui.tank;
        L.ui.stEsp:AddToggle({
            Name = "เจ้าของบ้านที่ขโมย",
            Flag = "RH_EspOwner",
            Default = true,
            Callback = RH_F(9165, function(c)
                L.EspOwner = c;
            end),
        });
        L.ui.stEsp:AddToggle({
            Name = "ปลาแพงสุดที่ขโมยได้",
            Flag = "RH_EspRich",
            Default = false,
            Callback = RH_F(9166, function(c)
                L.EspRich = c;
            end),
        });
        jh:AddDropdown({
            Name = "ผู้ควบคุมการขโมย",
            Flag = "RH_StealMode2",
            Options = {
                "ปิด (ไม่ขโมย)",
                "บอทควบคุม (เดิน/ขโมย/หนีเอง)",
                "ควบคุมเอง (บอทช่วยมินิเกม + หลบ)",
            },
            Default = "ปิด (ไม่ขโมย)",
            Callback = RH_F(9168, function(c)
                c = tostring(c);
                L.StealManual = c:find("ควบคุมเอง") ~= nil;
                L.AutoSteal = c:find("ปิด") == nil;
            end),
        });
        L.StealAfter, L.StealPick = nil, "price";
        jh:AddLabel("ขโมยได้ 19:00-05:30 · ถูกตี 3 ครั้ง = คุก 60 วิ");
        local ih = {
            Set = function()

            end,
        };
        ih = L.ui.steal:AddLabel("-");
        jh:AddToggle({
            Name = "งัดตู้ออโต้",
            Desc = "คุณเปิดตู้เอง บอทเล่นมินิเกมให้",
            Flag = "RH_AutoTankSteal",
            Default = false,
            Callback = RH_F(9176, function(c)
                L.AutoTankSteal = c;
            end),
        });
        jh:AddToggle({
            Name = "เล่นมินิเกมงัดให้",
            Flag = "RH_AutoPick",
            Default = true,
            Callback = RH_F(9177, function(c)
                L.AutoPick = c;
            end),
        });
        L.ui.bar:AddToggle({
            Name = "ซื้อชะแลงออโต้",
            Desc = "เลือกอันดีสุดที่เงินพอ",
            Flag = "RH_AutoBar",
            Default = true,
            Callback = RH_F(9178, function(c)
                L.AutoBar = c;
            end),
        });
        L.ui.bar:AddButton({
            Name = "ซื้อชะแลงตอนนี้",
            Callback = L.jobBtn("ซื้อชะแลง", function()
                if qh then
                    q:Notify("ชะแลง", "กำลังทำอย่างอื่นอยู่", 4, B.Bad);
                    return;
                end;
                RH_spawn(9179, Hh);
            end),
        });
        L.ui.steal:AddToggle({
            Name = "กันจระเข้",
            Desc = "ไม่กระเด็น ไม่ล้ม ไม่ช้า",
            Flag = "RH_AntiCroc",
            Default = true,
            Callback = RH_F(9181, function(c)
                L.AntiCroc = c;
            end),
        });
        L.ui.steal:AddToggle({
            Name = "รอเจ้าของห่างก่อนขโมย",
            Desc = "รอห่างบ่อ 100+",
            Flag = "RH_StealOwnerCheck",
            Default = true,
            Callback = RH_F(9182, function(c)
                L.StealOwnerCheck = c;
            end),
        });
        L.ui.steal:AddToggle({
            Name = "ใช้เรือวาปไปขโมย",
            Desc = "ได้ของแล้วรีเซ็ตกลับบ่อเรา",
            Flag = "RH_StealWarp",
            Default = false,
            Callback = RH_F(9183, function(c)
                L.StealWarp = c;
            end),
        });
        L.ui.steal:AddLabel("เรือวาปขโมยได้เฉพาะบ่อดิน (ไม่ใช่ตู้)");
        L.Blink, L.BlinkAt, L.BlinkStep, L.BlinkGap = true, 14, 4, 3;
        L.StealStars = {};
        L.ui.dusk:AddToggle({
            Name = "กลับบ้านก่อน 19:00",
            Desc = "เริ่ม 18:00 หรือเร็วกว่าถ้าไกล",
            Flag = "RH_HomeDusk",
            Default = false,
            Callback = RH_F(9188, function(c)
                L.HomeDusk = c;
            end),
        });
        local Mh = L.ui.dusk:AddLabel("-");
        RH_spawn(9190, function()
            while n do
                RH_P(9192, function()
                    Mh:Set("กลับบ้าน: " .. (tostring(L._duskEta or "-") .. ((L._duskHold and " · รออยู่บ้าน" or ""))));
                end);
                task.wait(5);
            end;
        end);
        RH_spawn(9199, function()
            while n do
                task.wait(2);
                local c, l = j.ClockTime, tonumber(T.StealFrom) or 19;
                local i = (((tonumber(T.DayMinutes) or 12)) * 60) / ((l - ((tonumber(T.StealTo) or 5.5))));
                local M, C = X(), J();
                if (not ((L.HomeDusk and (L.Auto and (M and C)))) or R()) or c < l - 3 then
                    L._duskHold = nil;
                    L._duskEta = nil;
                elseif not L._duskHold then
                    local A = (Vector3.new(C.Position.X - M.X, 0, C.Position.Z - M.Z)).Magnitude;
                    local n, B = (A / 16) * 1.3 + 15, ((l - c)) * i;
                    L._duskEta = string.format("ห่าง %d สตั๊ด เดิน ~%d วิ · เหลือ %d วิก่อน 19:00", A, n, B);
                    if c >= l - 1 or B <= n + 20 then
                        L._duskHold = true;
                        if A > 25 then
                            local l = os.clock();
                            repeat
                                task.wait(0.3);
                                local c = d();
                            until (not qh and (c ~= "fight" and (c ~= "strike" and c ~= "landing"))) or os.clock() - l > 40;
                            if not qh then
                                qh = true;
                                L._busyBy = "L5215";
                                z(0);
                                if d() ~= "idle" then
                                    RH_fire(o, 9218, "cancel");
                                    task.wait(0.8);
                                end;
                                s("กลับบ้าน", string.format("ก่อนมืด: เดินกลับบ้าน (~%d วิ)", n));
                                RH_P(9220, function()
                                    u.Character.Humanoid:UnequipTools();
                                end);
                                local l = os.clock();
                                local i = Gh(M, 180);
                                qh = false;
                                RH_P(9224, function()
                                    local M = string.format("%s dusk clk=%.2f d=%d eta=%d left=%d walk=%s %ds arrive=%.2f", os.date("%H:%M:%S"), c, A, n, B, tostring(i), os.clock() - l, j.ClockTime);
                                    if isfile("rh_dusk.txt") then
                                        appendfile("rh_dusk.txt", M);
                                    else
                                        writefile("rh_dusk.txt", M);
                                    end;
                                end);
                            end;
                        end;
                    end;
                end;
            end;
        end);
        L.ui.steal:AddButton({
            Name = "ขโมยตอนนี้ 1 ครั้ง",
            Callback = L.jobBtn("ขโมย", function()
                if L._stealLoop then
                    L._stealLoop = nil;
                    q:Notify("ขโมย", "หยุดขโมยต่อเนื่องแล้ว", 4, B.AccentHi);
                    return;
                end;
                local c = {};
                L._stealLoop = c;
                RH_spawn(9237, function()
                    if not R() then
                        q:Notify("ขโมย", string.format("ตอนนี้ %02d:%02d · จะเริ่มเองตอน 19:00 (กดอีกครั้ง = ยกเลิก)", math.floor(j.ClockTime), math.floor((j.ClockTime % 1) * 60)), 6, B.AccentHi);
                    end;
                    while n and (L._stealLoop == c and not R()) do
                        task.wait(1);
                    end;
                    local l = 0;
                    while n and (L._stealLoop == c and R()) do
                        if qh and not L._botSteal then
                            L._stealDue = true;
                            z(0);
                            RH_P(9243, function()
                                RH_fire(o, 9243, "cancel");
                            end);
                            local c = os.clock();
                            repeat
                                task.wait(0.2);
                            until not qh or os.clock() - c > 8;
                        end;
                        local c, j = x.got, x.tries;
                        if not qh and (r("Thief") ~= true and os.clock() - e >= ((tonumber(y.StealGap) or 60))) then
                            L.stealTry(true);
                        end;
                        L._stealDue = false;
                        if x.tries > j then
                            l = 0;
                        elseif x.why == "no candidate" then
                            l += 1;
                        end;
                        if ((L.StealAfter == "home" or L.StealAfter == "one")) and x.got > c then
                            L._stealRest = true;
                            break;
                        end;
                        if l >= 8 then
                            q:Notify("ขโมย", "ไม่มีปลาให้ขโมยแล้ว หยุดขโมยต่อเนื่อง", 5, B.AccentHi);
                            break;
                        end;
                        task.wait(2);
                    end;
                    if L._stealLoop == c then
                        L._stealLoop = nil;
                    end;
                    if L.StealWarp and (r("Thief") ~= true and (X() and (J() and ((X() - (J()).Position)).Magnitude > 60))) then
                        L._warp(X(), "end");
                    end;
                end);
            end),
        });
        RH_spawn(9259, function()
            while n do
                local c = j.ClockTime;
                ih:Set(string.format("เวลาในเกม %02d:%02d · %s", math.floor(c), math.floor((c % 1) * 60), R() and "กลางคืน ขโมยได้" or "กลางวัน รอค่ำ", x.tries, x.got, x.caught, x.picks, x.opened));
                task.wait(1);
            end;
        end);
        RH_P(9267, function()
            (getgenv()).RH_steal = a;
            (getgenv()).RH_stealStat = x;
            (getgenv()).RH_homePond = X;
        end);
    end))();
    ((function()
        local c = game:GetService("Players");
        local l = game:GetService("Lighting");
        local j = game:GetService("TeleportService");
        local i = game:GetService("CollectionService");
        local M = {
            hops = 0,
            last = "-",
            near = "-",
            state = "-",
        };
        L.GuardInfo = M;
        if L.PondGuard == nil then
            L.PondGuard = false;
        end;
        L.GuardRange, L.GuardSecs = L.GuardRange or 14, L.GuardSecs or 1.5;
        local o = {};
        local function C(c)
            if o[c.UserId] == nil then
                o[c.UserId] = false;
                RH_spawn(9286, function()
                    local l, j = RH_P(9286, function()
                        return u:IsFriendsWith(c.UserId);
                    end);
                    o[c.UserId] = l and j == true;
                end);
            end;
            return o[c.UserId];
        end;
        local function A()
            for c, l in ipairs(i:GetTagged("FishTank")) do
                if l:IsA("Model") and (l:GetAttribute("Kind") == "pond" and tostring(l:GetAttribute("Plot")) == tostring(r("Plot"))) then
                    return tostring(l:GetAttribute("Fish") or "");
                end;
            end;
        end;
        local function y()
            local c, l = {}, L.ServerMode == "high";
            RH_P(9298, function()
                local j = (request or http_request) or (syn and syn.request);
                local i = j({
                    Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullGames=true&limit=100"):format(game.PlaceId, l and "Desc" or "Asc"),
                    Method = "GET",
                });
                local M = (game:GetService("HttpService")):JSONDecode(i.Body);
                for l, j in ipairs(M.data or {}) do
                    local i, M = tonumber(j.playing), tonumber(j.maxPlayers);
                    if j.id ~= game.JobId and (i and (M and (i < M and i > 0))) then
                        c[#c + 1] = {
                            id = j.id,
                            n = i,
                        };
                    end;
                end;
            end);
            table.sort(c, function(c, j)
                if l then
                    return c.n > j.n;
                end;
                return c.n < j.n;
            end);
            return c;
        end;
        local function T(l, i)
            M.hops += 1;
            M.last = l;
            local o = i and {} or y();
            local C = i or o[math.random(1, math.min(#o, 3))];
            local n = C and C.id;
            M.to = C and (C.n .. " คน") or "?";
            if L._saveResume then
                L._saveResume();
            end;
            RH_P(9318, function()
                local j = string.format("%s hop %s job=%s(%d) -> %s(%s) mode=%s pool=%d fish=%s", os.date("%H:%M:%S"), l, game.JobId:sub(1, 8), #c:GetPlayers(), tostring(n and n:sub(1, 8)), tostring(C and C.n), tostring(L.ServerMode or "low"), #o, tostring(A()));
                if isfile("rh_guard_log.txt") then
                    appendfile("rh_guard_log.txt", j);
                else
                    writefile("rh_guard_log.txt", j);
                end;
            end);
            local T = (getgenv()).RH_REEXEC;
            if T == nil and (isfile and isfile("Honymoon Hub_RiverHunter.lua")) then
                T = "repeat task.wait() until game:IsLoaded() and game:GetService(\"Players\").LocalPlayer; loadstring(readfile(\"Honymoon Hub_RiverHunter.lua\"))()";
            end;
            RH_P(9325, function()
                local c = queue_on_teleport or (syn and syn.queue_on_teleport);
                if c and (not (getgenv()).RH_QUEUED and (type(T) == "string" and #T > 0)) then
                    c(T);
                    (getgenv()).RH_QUEUED = true;
                end;
            end);
            q:Notify("กันขโมยบ่อ", l .. " -> ย้ายเซิร์ฟ", 4, B.Bad);
            local R = false;
            RH_P(9329, function()
                R = ((tostring(identifyexecutor and identifyexecutor() or "")):lower()):find("delta") ~= nil;
            end);
            if R and (shared.VEXORA_VX and shared.VEXORA_VX.Unload) then
                RH_P(9330, shared.VEXORA_VX.Unload);
                task.wait(0.5);
            end;
            local w;
            w = j.TeleportInitFailed:Connect(RH_C(9332, function(c, l)
                if c == u then
                    M.last = "tp fail " .. tostring(l);
                    w:Disconnect();
                    RH_P(9332, function()
                        j:Teleport(game.PlaceId, u);
                    end);
                end;
            end));
            if n then
                RH_P(9333, function()
                    j:TeleportToPlaceInstance(game.PlaceId, n, u);
                end);
            else
                RH_P(9334, function()
                    j:Teleport(game.PlaceId, u);
                end);
            end;
        end;
        ((function()
            local c = game:GetService("HttpService");
            local l, j = "rh_richhunt.json", "rh_richday.txt";
            local function i(l)
                local j, i = RH_P(9343, function()
                    return c:JSONDecode(readfile(l));
                end);
                return j and (type(i) == "table" and i) or {};
            end;
            local function M(H, p)
                RH_P(9344, function()
                    writefile(H, c:JSONEncode(p));
                end);
            end;
            local function o(c, l)
                q:Notify("หาเซิร์ฟปลาแพง", c, 6, l or B.AccentHi);
                L._richTxt2 = c;
            end;
            local function C()
                for c, l in ipairs(L._pondAt or {}) do
                    if tostring(c) ~= tostring(r("Plot")) then
                        L.stream(l, 2);
                    end;
                end;
                task.wait(1);
                local c, l = RH_P(9349, function()
                    return L._stealCands and (L._stealCands({}))[1];
                end);
                l = c and l or nil;
                return l and math.floor(l.v) or 0, l and l.class;
            end;
            local function u()
                local l = {};
                RH_P(9355, function()
                    local j = (request or http_request) or (syn and syn.request);
                    local i = j({
                        Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"):format(game.PlaceId),
                        Method = "GET",
                    });
                    for c, j in ipairs(((c:JSONDecode(i.Body)).data) or {}) do
                        if j.id ~= game.JobId and (tonumber(j.playing) and tonumber(j.playing) < tonumber(j.maxPlayers)) then
                            l[#l + 1] = j;
                        end;
                    end;
                end);
                return l;
            end;
            local function A(c)
                local j, i = C();
                L._richHere = j;
                if j > ((tonumber(c.bestScore) or -1)) then
                    c.bestId, c.bestScore = game.JobId, j;
                end;
                local A = tonumber(L.RichMin) or 0;
                if c.final or (A > 0 and j >= A) then
                    M(l, {});
                    o(string.format("อยู่เซิร์ฟนี้ · ปลาแพงสุดที่ขโมยได้ ~%d บ. (%s)", j, tostring(i)), B.Good);
                    return;
                end;
                if ((tonumber(c.left) or 0)) <= 0 then
                    if c.bestId and (c.bestId ~= game.JobId and ((tonumber(c.bestScore) or 0)) > j) then
                        c.final, c.at = true, os.time();
                        M(l, c);
                        o(string.format("ลองครบ · กลับเซิร์ฟที่ดีสุด ~%d บ.", c.bestScore));
                        T("rich: back to best " .. tostring(c.bestScore), {
                            id = c.bestId,
                            n = 0,
                        });
                    else
                        M(l, {});
                        o(string.format("ลองครบ · เซิร์ฟนี้ดีสุดแล้ว ~%d บ.", j), B.Good);
                    end;
                    return;
                end;
                local n = u();
                if #n == 0 then
                    M(l, {});
                    o("ดึงรายชื่อเซิร์ฟไม่ได้", B.Bad);
                    return;
                end;
                local y = c.seen or {};
                y[game.JobId] = j;
                c.seen = y;
                local R = {};
                for c, l in ipairs(n) do
                    if not y[l.id] then
                        R[#R + 1] = l;
                    end;
                end;
                if #R == 0 then
                    R = n;
                end;
                local w = R[math.random(1, #R)];
                c.left, c.at = c.left - 1, os.time();
                M(l, c);
                o(string.format("เซิร์ฟนี้ ~%d บ. · ย้ายไปดูเซิร์ฟใหม่ (เหลือ %d)", j, c.left));
                T("rich: " .. tostring(j), {
                    id = w.id,
                    n = tonumber(w.playing) or 0,
                });
            end;
            L.findRich = function()
                if r("Thief") == true or L._botSteal then
                    o("กำลังขโมย/แบกปลาอยู่ ไว้ค่อยหา", B.Bad);
                    return;
                end;
                RH_P(9389, function()
                    writefile(j, tostring(os.time()));
                end);
                o("เริ่มหา: ให้คะแนนเซิร์ฟนี้ก่อน...");
                A({
                    left = tonumber(L.RichHops) or 3,
                });
            end;
            RH_spawn(9393, function()
                task.wait(10);
                local c = i(l);
                if tonumber(c.left) and os.time() - ((tonumber(c.at) or 0)) < 180 then
                    A(c);
                end;
            end);
            RH_spawn(9398, function()
                while n do
                    task.wait(5);
                    local c = (game:GetService("Lighting")).ClockTime;
                    local l = tonumber((RH_P(9402, readfile, j) and readfile(j)) or 0) or 0;
                    if L.AutoRich and (c >= 17 and (c < 18.75 and (os.time() - l > 600 and (r("Thief") ~= true and not L._botSteal)))) then
                        RH_P(9403, L.findRich);
                    end;
                end;
            end);
        end))();
        local R = {};
        local function w()
            local c = {};
            for l, j in ipairs({
                "HomeTank",
                "FishTank",
            }) do
                for l, j in ipairs(i:GetTagged(j)) do
                    if j:IsA("Model") and (j:GetAttribute("Kind") ~= "pond" and (tostring(j:GetAttribute("Plot")) == tostring(r("Plot")) and ((tonumber(j:GetAttribute("Count")) or 0)) > 0)) then
                        c[#c + 1] = (j:GetPivot()).Position;
                    end;
                end;
            end;
            return c;
        end;
        RH_spawn(9418, function()
            while n do
                task.wait(0.2);
                local j = l.ClockTime;
                local i = (getgenv()).RH_homePond and (getgenv()).RH_homePond();
                local o = L.PondGuard and A();
                local n = d();
                local B = (((((((((not L.PondGuard and "off" or not ((j >= 19 or j < 5.5)) and "day") or not i and "no plot") or o == nil and "pond not streamed") or o == "" and (#w() == 0 and "nothing to steal")) or r("Thief") == true and "carrying") or ((tonumber(r("JailUntil")) or 0)) > workspace:GetServerTimeNow() and "jail") or (((n == "fight" or n == "landing") or n == "strike")) and "fighting") or os.clock() - ((L._guardHopAt or -999)) < 120 and "cooldown") or L._defending and "defending") or nil;
                M.state = B or "watch";
                if B then
                    table.clear(R);
                    M.near = "-";
                    continue;
                end;
                local y, b = nil, -1;
                local J = w();
                for c, l in ipairs(c:GetPlayers()) do
                    local j = l ~= u and (l.Character and l.Character:FindFirstChild("HumanoidRootPart"));
                    local M = j and (Vector3.new(j.Position.X - i.X, 0, j.Position.Z - i.Z)).Magnitude;
                    if j and o == "" then
                        M = nil;
                    end;
                    for c, l in ipairs(j and J or {}) do
                        if (Vector3.new(j.Position.X - l.X, 0, j.Position.Z - l.Z)).Magnitude <= 10 then
                            M = 0;
                        end;
                    end;
                    if M and (M <= L.GuardRange and not ((L.GuardFriends ~= false and C(l)))) then
                        R[l] = R[l] or os.clock();
                        if os.clock() - R[l] > b then
                            y, b = l, os.clock() - R[l];
                        end;
                    else
                        R[l] = nil;
                    end;
                end;
                M.near = y and string.format("%s %.1fs", y.Name, b) or "-";
                if y and b >= L.GuardSecs then
                    L._guardHopAt = os.clock();
                    RH_P(9445, T, string.format("%s หยุดที่บ่อ/ตู้เรา %.1f วิ", y.Name, b));
                end;
            end;
        end);
        local b = {};
        RH_spawn(9451, function()
            while n do
                task.wait(0.5);
                local j = (getgenv()).RH_homePond and (getgenv()).RH_homePond();
                if L.HomeAlert ~= false and j then
                    for c, i in ipairs(c:GetPlayers()) do
                        local o = i ~= u and (i.Character and i.Character:FindFirstChild("HumanoidRootPart"));
                        local A = o and (Vector3.new(o.Position.X - j.X, 0, o.Position.Z - j.Z)).Magnitude;
                        if i ~= u and (i:GetAttribute("Thief") == true and (i:GetAttribute("ThiefFrom") == u.UserId and os.clock() - ((b["t" .. i.UserId] or -1000000000)) > 30)) then
                            b["t" .. i.UserId] = os.clock();
                            M.alerts = ((M.alerts or 0)) + 1;
                            q:Notify("โดนขโมย!", i.DisplayName .. " ขโมยปลาบ่อเราไป", 8, B.Bad);
                            RH_P(9463, function()
                                local c = string.format("%s thief %s from us clk=%.2f", os.date("%H:%M:%S"), i.Name, l.ClockTime);
                                if isfile("rh_guard_log.txt") then
                                    appendfile("rh_guard_log.txt", c);
                                else
                                    writefile("rh_guard_log.txt", c);
                                end;
                            end);
                        end;
                        if A and A <= ((tonumber(L.AlertRange) or 50)) then
                            if os.clock() - ((b[i] or -1000000000)) > 60 then
                                M.alerts = ((M.alerts or 0)) + 1;
                                q:Notify("มีคนเข้าเขตบ้าน", string.format("%s%s ห่างบ่อ %d สตั๊ด", i.DisplayName, C(i) and " (เพื่อน)" or "", math.floor(A)), 6, B.Bad);
                                RH_P(9469, function()
                                    local c = string.format("%s alert %s d=%d clk=%.2f", os.date("%H:%M:%S"), i.Name, A, l.ClockTime);
                                    if isfile("rh_guard_log.txt") then
                                        appendfile("rh_guard_log.txt", c);
                                    else
                                        writefile("rh_guard_log.txt", c);
                                    end;
                                end);
                            end;
                            b[i] = os.clock();
                        end;
                    end;
                end;
            end;
        end);
        RH_spawn(9478, function()
            local l = os.clock();
            while n do
                task.wait(30);
                local j = d();
                if L.AutoServer and (L.Auto and (not qh and (not L._stealDue and (not L._duskHold and (r("Thief") ~= true and (j ~= "fight" and (j ~= "strike" and (j ~= "landing" and (((tonumber(r("JailUntil")) or 0)) < workspace:GetServerTimeNow() and (os.clock() - l > 900 and os.clock() - ((L._guardHopAt or -1000000000)) > 300)))))))))) then
                    l = os.clock();
                    local j, i = y(), #c:GetPlayers();
                    local o = j[1];
                    M.best = o and o.n or "?";
                    if o and (((L.ServerMode == "high" and o.n >= i + 2) or (L.ServerMode ~= "high" and o.n <= i - 2))) then
                        L._guardHopAt = os.clock();
                        RH_P(9491, T, string.format("เซิร์ฟ%sกว่า (%d คน -> %d)", L.ServerMode == "high" and "คนเยอะ" or "คนน้อย", i, o.n));
                    end;
                end;
            end;
        end);
        L.ui.alert:AddToggle({
            Name = "เตือนเมื่อมีคนเข้าเขตบ้าน",
            Flag = "RH_HomeAlert",
            Default = true,
            Callback = RH_F(9496, function(c)
                L.HomeAlert = c;
            end),
        });
        L.ui.alert:AddSlider({
            Name = "ระยะเขตบ้าน",
            Flag = "RH_AlertRange",
            Min = 20,
            Max = 150,
            Step = 5,
            Default = 50,
            Callback = RH_F(9497, function(c)
                L.AlertRange = c;
            end),
        });
        L.ui.hopGuard:AddToggle({
            Name = "ย้ายเซิร์ฟหนีโจร",
            Desc = "กลางคืนมีคนอยู่ที่บ่อ/ตู้เรา 1.5 วิ",
            Flag = "RH_PondGuard",
            Default = false,
            Callback = RH_F(9498, function(c)
                L.PondGuard = c;
            end),
        });
        L.ui.hopGuard:AddSlider({
            Name = "ระยะจากบ่อ",
            Flag = "RH_GuardRange",
            Min = 6,
            Max = 30,
            Step = 1,
            Default = 14,
            Callback = RH_F(9499, function(c)
                L.GuardRange = c;
            end),
        });
        L.ui.hopGuard:AddToggle({
            Name = "ไม่นับเพื่อน",
            Flag = "RH_GuardFriends",
            Default = true,
            Callback = RH_F(9500, function(c)
                L.GuardFriends = c;
            end),
        });
        L.ui.hop:AddButton({
            Name = "หาเซิร์ฟปลาแพง",
            Desc = "ย้ายดูหลายเซิร์ฟ แล้วอยู่ที่ดีสุด",
            Callback = RH_F(9502, function()
                if L.findRich then
                    RH_spawn(9502, L.findRich);
                end;
            end),
        });
        L.ui.hop:AddToggle({
            Name = "หาเซิร์ฟก่อนมืด",
            Desc = "17:00-18:45 วันละครั้ง",
            Flag = "RH_AutoRich",
            Default = false,
            Callback = RH_F(9503, function(c)
                L.AutoRich = c;
            end),
        });
        L.ui.hop:AddSlider({
            Name = "จำนวนเซิร์ฟที่ดู",
            Flag = "RH_RichHops",
            Min = 1,
            Max = 6,
            Step = 1,
            Default = 3,
            Callback = RH_F(9504, function(c)
                L.RichHops = c;
            end),
        });
        L.ui.hop:AddSlider({
            Name = "หยุดเมื่อปลาราคาเกิน",
            Desc = "หน่วยบาท 0 = ดูให้ครบ",
            Flag = "RH_RichMin",
            Min = 0,
            Max = 20000,
            Step = 500,
            Default = 0,
            Callback = RH_F(9505, function(c)
                L.RichMin = c;
            end),
        });
        do
            local c = L.ui.hop:AddLabel("-");
            RH_spawn(9506, function()
                while n do
                    RH_P(9506, function()
                        c:Set("เซิร์ฟนี้: ปลาแพงสุดที่ขโมยได้ ~" .. (tostring(L._richHere or "-") .. (" บ. · " .. tostring(L._richTxt2 or ""))));
                    end);
                    task.wait(2);
                end;
            end);
        end;
        L.ui.hop:AddDropdown({
            Name = "แบบเซิร์ฟที่ย้าย",
            Flag = "RH_ServerMode",
            Options = {
                "คนน้อยสุด (ตกปลา)",
                "คนเยอะสุด (ขโมย+ตกปลา)",
            },
            Default = "คนน้อยสุด (ตกปลา)",
            Callback = RH_F(9508, function(c)
                L.ServerMode = (tostring(c)):find("เยอะ") and "high" or "low";
            end),
        });
        L.ui.hop:AddToggle({
            Name = "ย้ายเซิร์ฟตามที่เลือก",
            Desc = "ตอนว่างงาน ห่างกัน 15 นาที",
            Flag = "RH_AutoServer",
            Default = false,
            Callback = RH_F(9509, function(c)
                L.AutoServer = c;
            end),
        });
        local J = L.ui.hopGuard:AddLabel("-");
        RH_spawn(9511, function()
            while n do
                J:Set(string.format("กันขโมย: %s · ใกล้บ่อ/ตู้ %s · เตือน %d · ย้ายแล้ว %d (%s -> %s) · เซิร์ฟนี้ %d คน", M.state, M.near, M.alerts or 0, M.hops, M.last, tostring(M.to or "-"), #c:GetPlayers()));
                task.wait(1);
            end;
        end);
        RH_P(9512, function()
            (getgenv()).RH_guard = M;
            (getgenv()).RH_guardHop = T;
        end);
        ((function()
            local c = L.L;
            local l = {
                {
                    {
                        "RH_Auto",
                        "RH_AutoNet",
                        "RH_AutoFarm",
                    },
                    "ตัวละครทำได้ทีละงาน (ตกเบ็ด / หว่านแห / เก็บผลไม้)",
                    "one character, one job (rod / net / fruit)",
                },
                {
                    {
                        "RH_MoveTp",
                        "RH_UseMoto",
                    },
                    "เลือกวิธีเดินทางได้แบบเดียว",
                    "only one way to travel",
                },
                {
                    {
                        "RH_StayPut",
                        "RH_RiseChase",
                    },
                    "ยืนที่เดิม กับ เดินไปหาปลา ขัดกัน",
                    "stay put and walk to fish fight",
                },
                {
                    {
                        "RH_StayPut",
                        "RH_AquaHunt",
                    },
                    "ล่าปลาสวยงามต้องย้ายโซนได้",
                    "ornamental hunt must change zones",
                },
                {
                    {
                        "RH_StayPut",
                        "RH_BossHunt",
                    },
                    "ล่าบอสต้องเดินไปที่บอส",
                    "boss hunt must walk to the boss",
                },
                {
                    {
                        "RH_StayPut",
                        "RH_BoatFish",
                    },
                    "ขับเรือออกไปตก ขัดกับยืนที่เดิม",
                    "boat fishing moves you",
                },
            };
            local j = {
                RH_AquaHunt = "RH_Auto",
                RH_BossHunt = "RH_Auto",
                RH_BoatFish = "RH_Auto",
            };
            local i = {
                RH_Auto = {
                    "ออโต้ตกปลา",
                    "Auto fishing",
                },
                RH_AutoNet = {
                    "หว่านแหอัตโนมัติ",
                    "Auto net",
                },
                RH_AutoFarm = {
                    "เก็บผลไม้อัตโนมัติ",
                    "Auto fruit",
                },
                RH_MoveTp = {
                    "เทเลพอตแทนเดิน",
                    "Teleport travel",
                },
                RH_UseMoto = {
                    "ขี่มอเตอร์ไซค์",
                    "Ride motorbike",
                },
                RH_StayPut = {
                    "ยืนตกที่เดิม",
                    "Stay put",
                },
                RH_RiseChase = {
                    "เดินไปเหวี่ยงจุดปลาโผล่",
                    "Walk to surfacing fish",
                },
                RH_AquaHunt = {
                    "ล่าปลาสวยงาม",
                    "Ornamental hunt",
                },
                RH_BossHunt = {
                    "ล่าบอส",
                    "Boss hunt",
                },
                RH_BoatFish = {
                    "ขับเรือออกไปตก",
                    "Boat fishing",
                },
                RH_AutoSteal = {
                    "ขโมยอัตโนมัติ",
                    "Auto steal",
                },
                RH_AutoDefend = {
                    "ไล่ตีโจร",
                    "Auto defend",
                },
                RH_HomeDusk = {
                    "กลับบ้านก่อนค่ำ",
                    "Home before dusk",
                },
                RH_BatAura = {
                    "ไม้ตีรัวอัตโนมัติ",
                    "Bat aura",
                },
                RH_BatHold = {
                    "ไม้ตีกดค้าง",
                    "Bat hold",
                },
            };
            local function M(H)
                local p = i[H];
                return p and c(p[1], p[2]) or H;
            end;
            L.conflicts = {
                groups = l,
                need = j,
            };
            local o = {
                RH_Auto = true,
                RH_AutoNet = true,
                RH_AutoFarm = true,
                RH_AutoSteal = true,
                RH_BossHunt = true,
                RH_BoatFish = true,
                RH_AquaHunt = true,
            };
            local function C(l)
                if not qh or L._job then
                    return;
                end;
                if l ~= "RH_Auto" and q.Flags.RH_Auto then
                    return;
                end;
                local j = tostring(L._busyBy);
                L._cancelReq = true;
                L._tripStopN = ((L._tripStopN or 0)) + 1;
                RH_P(9544, function()
                    local c = u.Character.Humanoid;
                    c:MoveTo(c.RootPart.Position);
                end);
                RH_P(9545, function()
                    z(0);
                end);
                RH_delay(9546, 3, function()
                    L._cancelReq = false;
                    qh = false;
                end);
                q:Notify(c("หยุดงานที่ค้าง", "Stopped"), c(M(l) .. (" ปิดแล้ว หยุดงานที่ทำค้างอยู่ (" .. (j .. ")")), M(l) .. (" off: stopped the running trip (" .. (j .. ")"))), 5, B.AccentHi);
            end;
            C = RH_F(9539, C);
            q.OnToggle = function(i, u)
                if not u then
                    if o[i] then
                        C(i);
                    end;
                    return;
                end;
                for l, j in ipairs(l) do
                    if table.find(j[1], i) then
                        for l, o in ipairs(j[1]) do
                            if o ~= i and (q.Flags[o] and (q._tg and q._tg[o])) then
                                q._tg[o]:Set(false);
                                L._autoOff = ((L._autoOff or 0)) + 1;
                                q:Notify(c("ปิดให้อัตโนมัติ", "Turned off"), c(M(o) .. (" ปิดแล้ว: " .. j[2]), M(o) .. (" off: " .. j[3])), 7, B.Bad);
                            end;
                        end;
                    end;
                end;
                local A = j[i];
                if A and (not q.Flags[A] and (q._tg and (q._tg[A] and (a.Ready and not L._applying)))) then
                    q._tg[A]:Set(true);
                    q:Notify(c("เปิดให้อัตโนมัติ", "Turned on"), c(M(A) .. (" เปิดแล้ว: " .. (M(i) .. " ต้องใช้")), M(A) .. (" on: " .. (M(i) .. " needs it"))), 7, B.Accent);
                end;
            end;
        end))();
        L.ui.sell:AddToggle({
            Name = "จัดถังก่อนปลาเครียด",
            Desc = "ขายตัวธรรมดา เก็บตัวดีเข้าเซฟ/ตู้",
            Flag = "RH_StressSell",
            Default = true,
            Callback = RH_F(9569, function(c)
                L.StressSell = c;
            end),
        });
        L.ui.keep:AddToggle({
            Name = "สลับตัวถูกเป็นตัวแพง",
            Desc = "เมื่อตู้บ้านเต็ม",
            Flag = "RH_TankSwap",
            Default = true,
            Callback = RH_F(9570, function(c)
                L.TankSwap = c;
            end),
        });
    end))();
    ((function()
        local c = game:GetService("Players");
        local function l(c)
            local l = Instance.new("Part");
            l.Name, l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.Transparency, l.Size = c, true, false, false, false, 1, Vector3.new(0.2, 0.2, 0.2);
            l.Parent = workspace;
            S:Add(l);
            return l;
        end;
        local function j(c, l, j)
            local i = Instance.new("BillboardGui");
            i.AlwaysOnTop, i.LightInfluence, i.MaxDistance, i.Size, i.StudsOffset = true, 0, 100000, UDim2.fromOffset(l, j), Vector3.new(0, 4, 0);
            i.Adornee = c;
            i.ResetOnSpawn = false;
            i.Parent = u:WaitForChild("PlayerGui");
            S:Add(i);
            local M = Instance.new("TextLabel");
            M.BackgroundTransparency, M.Size, M.Position, M.Font, M.TextSize, M.TextStrokeTransparency = 1, UDim2.new(1, 0, 0, 14), UDim2.new(0, 0, 1, -14), Enum.Font.GothamBold, 12, 0.4;
            M.TextColor3 = Color3.new(1, 1, 1);
            M.Parent = i;
            return i, M;
        end;
        j = RH_F(9581, j);
        local i = l("VX_HomeMark");
        local o, C = j(i, 44, 48);
        local A = Instance.new("ImageLabel");
        A.Size, A.Position, A.BackgroundColor3, A.BorderSizePixel = UDim2.fromOffset(30, 30), UDim2.fromOffset(7, 0), Color3.fromRGB(90, 255, 120), 0;
        (Instance.new("UICorner", A)).CornerRadius = UDim.new(1, 0);
        local n = Instance.new("UIStroke", A);
        n.Color, n.Thickness = Color3.fromRGB(90, 255, 120), 2;
        A.Parent = o;
        RH_spawn(9602, function()
            RH_P(9602, function()
                A.Image = c:GetUserThumbnailAsync(u.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48);
            end);
        end);
        local B = Instance.new("Highlight");
        B.DepthMode, B.FillColor, B.FillTransparency, B.OutlineColor = Enum.HighlightDepthMode.AlwaysOnTop, Color3.fromRGB(255, 40, 40), 0.75, Color3.fromRGB(255, 90, 90);
        B.Enabled = false;
        B.Parent = u:WaitForChild("PlayerGui");
        S:Add(B);
        local y, T = j(nil, 160, 16);
        T.Size, T.Position, T.TextColor3 = UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 120, 120);
        S:Add(M.Heartbeat:Connect(RH_C(9611, function()
            local l = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
            local j = (getgenv()).RH_homePond and (getgenv()).RH_homePond();
            o.Enabled = L.EspHome ~= false and (j ~= nil and l ~= nil);
            if o.Enabled then
                i.Position = j;
                C.Text = string.format("%.0f %s", ((j - l.Position)).Magnitude * 0.28, L.L("ม.", "m"));
            end;
            local M = L.EspOwner ~= false and (getgenv()).RH_stealPlot;
            local A;
            if M then
                for c, l in ipairs(c:GetPlayers()) do
                    if l ~= u and tostring(l:GetAttribute("Plot")) == tostring(M) then
                        A = l;
                    end;
                end;
            end;
            local n = A and A.Character;
            local R = n and n:FindFirstChild("HumanoidRootPart");
            B.Enabled = R ~= nil and l ~= nil;
            y.Enabled = B.Enabled;
            if B.Enabled then
                B.Adornee, y.Adornee = n, R;
                T.Text = string.format("%s %s · %.0f %s", L.L("เจ้าของ", "Owner"), A.DisplayName, ((R.Position - l.Position)).Magnitude * 0.28, L.L("ม.", "m"));
            end;
        end)));
    end))();
    ((function()
        local c = game:GetService("Players");
        local l = game:GetService("Lighting");
        local i = j:FindFirstChild("Net");
        local function A()
            local c = l.ClockTime;
            return c >= 19 or c < 5.5;
        end;
        local function B()
            local c = u.Character;
            return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid");
        end;
        local function y()
            local c = u:FindFirstChild("leaderstats");
            local l = c and c:FindFirstChild("เงิน");
            return l and l.Value or 0;
        end;
        local T = {
            chases = 0,
            swings = 0,
            hits = 0,
            drops = 0,
            bails = 0,
            safeIn = 0,
            uiClosed = 0,
            last = "-",
        };
        L.Def = T;
        if L.AutoDefend == nil then
            L.AutoDefend = true;
        end;
        if L.AutoBail == nil then
            L.AutoBail = true;
        end;
        if L.AutoSafe == nil then
            L.AutoSafe = true;
        end;
        L.SafeMin = L.SafeMin or 5000;
        L.DefendRange = L.DefendRange or 300;
        S:Add(C.OnClientEvent:Connect(RH_C(9646, function(c, l)
            local j = type(l) == "table" and l.k;
            if j == "thief.hitGiven" then
                T.hits += 1;
                T.last = j;
            elseif j == "thief.hitGivenDrop" then
                T.hits += 1;
                T.drops += 1;
                T.last = j;
            elseif j == "bat.fighting" then
                T.last = j;
            end;
            if c == "safe" and (type(l) == "table" and type(l.fish) == "table") then
                T.safe = l;
            end;
        end)));
        do
            local c;
            S:Add(M.Heartbeat:Connect(RH_C(9656, function()
                local l = u:FindFirstChild("PlayerGui");
                local j = l and l:FindFirstChild("SafeUI");
                local i = B();
                if not ((j and (j.Enabled and i))) then
                    c = nil;
                    return;
                end;
                c = c or i.Position;
                if ((i.Position - c)).Magnitude > 20 then
                    local l = j:FindFirstChild("Dim");
                    local i = l and (firesignal and RH_P(9664, firesignal, l.Activated));
                    if not i and (l and getconnections) then
                        for c, H in ipairs(getconnections(l.Activated)) do
                            RH_P(9665, function()
                                H:Fire();
                            end);
                        end;
                    end;
                    if j.Enabled then
                        j.Enabled = false;
                    end;
                    c = nil;
                    T.uiClosed += 1;
                end;
            end)));
        end;
        RH_spawn(9673, function()
            while n do
                task.wait(0.5);
                local c = tonumber(r("JailUntil"));
                if L.AutoBail and (i and (c and c > workspace:GetServerTimeNow() + 3)) then
                    local l, j = y(), os.clock();
                    RH_fire(i, 9679, "bail");
                    local function M()
                        local c = tonumber(r("JailUntil"));
                        return not c or c <= workspace:GetServerTimeNow();
                    end;
                    repeat
                        task.wait(0.1);
                    until M() or os.clock() - j > 3;
                    T.bails += 1;
                    T.lastBail = string.format("left=%.0fs paid=%d out=%s in %.1fs", c - workspace:GetServerTimeNow(), l - y(), tostring(M()), os.clock() - j);
                    s("คุก", "ประกันตัว " .. T.lastBail);
                    task.wait(1.5);
                end;
            end;
        end);
        local function R(l)
            local j, i;
            for c, M in ipairs(c:GetPlayers()) do
                local o = M ~= u and (M:GetAttribute("Thief") == true and (M:GetAttribute("ThiefDropped") ~= true and (M.Character and M.Character:FindFirstChild("HumanoidRootPart"))));
                if o then
                    local c = ((o.Position - l.Position)).Magnitude;
                    local C = M:GetAttribute("ThiefFrom") == u.UserId;
                    local A = C and 0 or c;
                    if ((C or c <= L.DefendRange)) and ((not i or A < i)) then
                        j, i = M, A;
                    end;
                end;
            end;
            return j;
        end;
        L.defendOnce = function()
            local c, l = B();
            if not ((c and l)) or r("Thief") == true then
                return false, "no char / we carry";
            end;
            local j = R(c);
            if not j then
                return false, "no thief";
            end;
            local i = qh;
            qh = true;
            L._busyBy = "L5577";
            T.chases += 1;
            z(0);
            if d() ~= "idle" and d() ~= "fight" then
                RH_fire(o, 9713, "cancel");
                task.wait(0.3);
            end;
            local C = u:FindFirstChildOfClass("Backpack");
            local A = C and C:FindFirstChild("Bat");
            if A then
                l:EquipTool(A);
            end;
            local y, w, b = T.hits, os.clock(), 0;
            s("ป้องกัน", "ไล่ตีโจร " .. j.DisplayName);
            local J = RaycastParams.new();
            J.FilterType = Enum.RaycastFilterType.Exclude;
            J.FilterDescendantsInstances = {
                u.Character,
                j.Character,
            };
            local Y = l.WalkSpeed;
            local I = M.Heartbeat:Connect(RH_C(9723, function()
                l.WalkSpeed = math.max(Y, tonumber(L.WalkSpeed) or 24);
            end));
            local x, e, W = nil, 1, 0;
            while n and (os.clock() - w < 70 and (j.Parent and (j:GetAttribute("Thief") == true and j:GetAttribute("ThiefDropped") ~= true))) do
                local i = j.Character and j.Character:FindFirstChild("HumanoidRootPart");
                if not i then
                    break;
                end;
                local M = i.Position + i.AssemblyLinearVelocity * 0.25;
                if ((M - c.Position)).Magnitude < 14 then
                    local j = M - c.Position;
                    local i, o = math.max(1, math.floor(j.Magnitude / 1.5)), nil;
                    for l = 1, i, 1 do
                        local M = c.Position + j * ((l / i));
                        local C = workspace:Raycast(Vector3.new(M.X, M.Y + 10, M.Z), Vector3.new(0, -25, 0), J);
                        if C and C.Material == Enum.Material.Water then
                            break;
                        end;
                        o = M;
                    end;
                    if o then
                        l:MoveTo(o);
                    end;
                    x = nil;
                else
                    if not x or os.clock() - W > 0.8 then
                        x, e, W = Eh(c.Position, i.Position), 2, os.clock();
                    end;
                    while x and (x[e + 1] and ((Vector3.new(x[e].Position.X - c.Position.X, 0, x[e].Position.Z - c.Position.Z))).Magnitude < 3) do
                        e += 1;
                    end;
                    l:MoveTo(x and (x[e] and x[e].Position) or M);
                end;
                if ((i.Position - c.Position)).Magnitude <= 6.5 and os.clock() - b > 0.75 then
                    local c = u.Character;
                    if not c:FindFirstChild("Bat") and (C and C:FindFirstChild("Bat")) then
                        l:EquipTool(C.Bat);
                    end;
                    b = os.clock();
                    T.swings += 1;
                    local j = c:FindFirstChild("Bat");
                    if j then
                        RH_P(9745, function()
                            j:Activate();
                        end);
                    else
                        RH_fire(o, 9745, "bat");
                    end;
                end;
                task.wait(0.1);
            end;
            I:Disconnect();
            l.WalkSpeed = Y;
            RH_P(9750, function()
                l:UnequipTools();
            end);
            qh = i;
            T.lastChase = string.format("%s hits=%d %.0fs", j.Name, T.hits - y, os.clock() - w);
            return T.hits > y, T.lastChase;
        end;
        RH_spawn(9755, function()
            while n do
                task.wait(0.3);
                if L.AutoDefend and (A() and not L._defending) then
                    local c = B();
                    if c and ((((not qh or d() == "lure") or d() == "wait")) and R(c)) then
                        L._defending = true;
                        RH_P(9762, L.defendOnce);
                        L._defending = false;
                    end;
                end;
            end;
        end);
        RH_spawn(9771, function()
            local l = RaycastParams.new();
            l.FilterType = Enum.RaycastFilterType.Exclude;
            while n do
                task.wait(0.3);
                local j, i = B();
                local M = (getgenv()).RH_homePond and (getgenv()).RH_homePond();
                if L.AutoDefend and (A() and (not L._defending and (not qh and (j and (i and (M and (r("Thief") ~= true and ((Vector3.new(j.Position.X - M.X, 0, j.Position.Z - M.Z))).Magnitude < 150))))))) then
                    local C, A;
                    for c, l in ipairs(c:GetPlayers()) do
                        local j = l ~= u and (l:GetAttribute("Thief") ~= true and (l.Character and l.Character:FindFirstChild("HumanoidRootPart")));
                        if j and (Vector3.new(j.Position.X - M.X, 0, j.Position.Z - M.Z)).Magnitude <= ((tonumber(L.GuardRange) or 14)) + 8 then
                            C, A = j, l;
                            break;
                        end;
                    end;
                    if C then
                        L._defending = true;
                        qh = true;
                        L._busyBy = "L5652";
                        T.intercepts = ((T.intercepts or 0)) + 1;
                        s("ป้องกัน", "มีคนที่บ่อเรา (" .. (A.DisplayName .. ") เข้าไปยืนเฝ้า ถือไม้ตี"));
                        z(0);
                        if d() ~= "idle" and d() ~= "fight" then
                            RH_fire(o, 9789, "cancel");
                        end;
                        local c = u:FindFirstChildOfClass("Backpack");
                        if c and c:FindFirstChild("Bat") then
                            i:EquipTool(c.Bat);
                        end;
                        if ((C.Position - j.Position)).Magnitude > 25 then
                            Gh(C.Position, 12);
                        end;
                        local B = i.WalkSpeed;
                        i.WalkSpeed = math.max(B, tonumber(L.WalkSpeed) or 24);
                        local y = os.clock();
                        l.FilterDescendantsInstances = {
                            u.Character,
                            A.Character,
                        };
                        while n and (os.clock() - y < 12 and (C.Parent and A:GetAttribute("Thief") ~= true)) do
                            local c = C.Position - j.Position;
                            local o = C.Position - (Vector3.new(c.X, 0, c.Z)).Unit * 3.5;
                            local u = workspace:Raycast(Vector3.new(o.X, o.Y + 10, o.Z), Vector3.new(0, -25, 0), l);
                            if c.Magnitude > 4.5 and not ((u and u.Material == Enum.Material.Water)) then
                                i:MoveTo(o);
                            end;
                            if (Vector3.new(C.Position.X - M.X, 0, C.Position.Z - M.Z)).Magnitude > ((tonumber(L.GuardRange) or 14)) + 16 then
                                break;
                            end;
                            task.wait(0.15);
                        end;
                        i.WalkSpeed = B;
                        T.lastIntercept = string.format("%s %.0fs thief=%s", A.Name, os.clock() - y, tostring(A:GetAttribute("Thief")));
                        qh = false;
                        L._defending = false;
                    end;
                end;
            end;
        end);
        local function w(c, l)
            for c, j in ipairs(c or {}) do
                if j.uid == l then
                    return true;
                end;
            end;
            return false;
        end;
        local function b(c, l, j)
            T.safe = nil;
            (getgenv()).RH_lastMsg = nil;
            RH_fire(o, 9821, c, l);
            local i = os.clock();
            repeat
                task.wait(0.1);
            until ((T.safe and w(T.safe.fish, l) == j) or (getgenv()).RH_lastMsg) or os.clock() - i > 2.5;
            if not T.safe then
                RH_fire(o, 9825, "safeOpen");
                local c = os.clock();
                repeat
                    task.wait(0.1);
                until T.safe or os.clock() - c > 2.5;
            end;
            return T.safe ~= nil and w(T.safe.fish, l) == j, (getgenv()).RH_lastMsg;
        end;
        b = RH_F(9819, b);
        L.toSafe = function(c, l)
            local j = B();
            if not ((j and (ch and type(ch.fish) == "table"))) then
                return 0, "no bucket";
            end;
            local i = {};
            for l, j in ipairs(ch.fish) do
                local M = false;
                RH_P(9835, function()
                    M = Sh.boss(j.classId) ~= nil;
                end);
                if rg(j) >= L.SafeMin and (((tonumber(j.kg) or 0)) <= ((tonumber(((Sh.Safe or {})).MaxKg) or 1000)) and (not M and ((type(c) ~= "function" or c(j))))) then
                    table.insert(i, j);
                end;
            end;
            if #i == 0 then
                return 0, "nothing >= " .. L.SafeMin;
            end;
            table.sort(i, function(c, H)
                return rg(c) > rg(H);
            end);
            local M;
            for c, l in ipairs(workspace:GetDescendants()) do
                if l:IsA("ProximityPrompt") and (l:GetAttribute("Safe") == true and l:GetAttribute("Plot") == r("Plot")) then
                    M = l;
                    break;
                end;
            end;
            local C = M and cg(M);
            if not C then
                return 0, "safe prompt not streamed";
            end;
            local A = qh;
            qh = true;
            L._busyBy = "L5711";
            s("ตู้เซฟ", "เอาปลาแพง " .. (#i .. " ตัวเข้าตู้เซฟ"));
            local n = ((C - j.Position)).Magnitude < 12 or Gh(C + ((j.Position - C)).Unit * 4, 90);
            if j and (u.Character and not j:IsDescendantOf(u.Character)) then
                j = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or j;
            end;
            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
            end;
            local y = ((tonumber(((Sh.Safe or {})).Reach) or 18)) - 1;
            if not n then
                local c, l = B();
                if l then
                    l:MoveTo(C + ((j.Position - C)).Unit * 4);
                end;
                local i = os.clock();
                repeat
                    task.wait(0.2);
                until ((C - j.Position)).Magnitude <= y - 4 or os.clock() - i > 8;
                n = ((C - j.Position)).Magnitude <= y;
            end;
            local R, w = 0, "walk fail";
            if n then
                T.safe = nil;
                RH_fire(o, 9859, "safeOpen");
                local c = os.clock();
                repeat
                    task.wait(0.1);
                until T.safe or os.clock() - c > 3;
                local j = T.safe;
                local M = (tonumber(j and j.cap) or tonumber(r("SafeCap"))) or 3;
                local C = {};
                for c, l in ipairs(j and j.fish or {}) do
                    table.insert(C, l);
                end;
                w = "safe " .. (#C .. ("/" .. (M .. ((j and "" or " (no State safe)")))));
                local u, A = 0, nil;
                L._safeOut = L._safeOut or {};
                for c, j in ipairs(i) do
                    if #C >= M then
                        local c, i;
                        for H, p in ipairs(C) do
                            if not c or rg(p) < rg(c) then
                                c, i = p, H;
                            end;
                        end;
                        if not c or rg(c) >= rg(j) then
                            break;
                        end;
                        local M, o = b("safeOut", c.uid, false);
                        if not M then
                            A = "out " .. tostring(o);
                            break;
                        end;
                        u += 1;
                        table.remove(C, i);
                        if l then
                            L._safeOut[c.uid] = true;
                            L.KeepUid = L.KeepUid or {};
                            L.KeepUid[c.uid] = true;
                        end;
                    end;
                    local i, o = b("safeIn", j.uid, true);
                    if not i then
                        A = "in " .. tostring(o);
                        if o == "safe.full" then
                            break;
                        end;
                        continue;
                    end;
                    R += 1;
                    T.safeIn += 1;
                    table.insert(C, j);
                    if L.KeepUid then
                        L.KeepUid[j.uid] = nil;
                    end;
                end;
                w = w .. (" -> put " .. (R .. (" out " .. (u .. ((A and (" stop=" .. A) or ""))))));
                T.lastSafe = w;
            end;
            qh = A;
            return R, w;
        end;
        L.ui.defend:AddToggle({
            Name = "ไล่ตีโจรออโต้",
            Desc = "กลางคืน ถือไม้ตีเดินเข้าไปตี",
            Flag = "RH_AutoDefend",
            Default = true,
            Callback = RH_F(9891, function(c)
                L.AutoDefend = c;
            end),
        });
        L.ui.defend:AddSlider({
            Name = "ระยะไล่โจร",
            Flag = "RH_DefendRange",
            Min = 0,
            Max = 800,
            Step = 50,
            Default = 300,
            Callback = RH_F(9892, function(c)
                L.DefendRange = c;
            end),
        });
        L.ui.defend:AddToggle({
            Name = "ไม้ตีรัวออโต้",
            Desc = "ขยายระยะ ถือไม้ = วาปไปติดตัวแล้วตี",
            Flag = "RH_BatAura",
            Default = false,
            Callback = RH_F(9897, function(c)
                L.BatAura = c;
            end),
        });
        L.ui.defend:AddSlider({
            Name = "ระยะตีไกลสุด",
            Flag = "RH_BatReach",
            Min = 7,
            Max = 30,
            Step = 1,
            Default = 25,
            Callback = RH_F(9898, function(c)
                L.BatReach = c;
            end),
        });
        L.ui.defend:AddToggle({
            Name = "ไม้ตี: กดค้างตีรัว",
            Desc = "ทุก 0.75 วิ เร็วสุดที่เกมรับ",
            Flag = "RH_BatHold",
            Default = true,
            Callback = RH_F(9899, function(c)
                L.BatHold = c;
            end),
        });
        RH_spawn(9900, function()
            local l, j = 0, false;
            local i = game:GetService("UserInputService");
            i.InputBegan:Connect(RH_C(9903, function(c, l)
                if not l and ((c.UserInputType == Enum.UserInputType.MouseButton1 or c.UserInputType == Enum.UserInputType.Touch)) then
                    j = true;
                end;
            end));
            i.InputEnded:Connect(RH_C(9904, function(c)
                if c.UserInputType == Enum.UserInputType.MouseButton1 or c.UserInputType == Enum.UserInputType.Touch then
                    j = false;
                end;
            end));
            while n do
                task.wait(0.1);
                local i = u.Character;
                local M = i and i:FindFirstChild("HumanoidRootPart");
                local o = i and i:FindFirstChildWhichIsA("Tool");
                local C = j and L.BatHold ~= false;
                if ((L.BatAura or C)) and (M and (o and (o:GetAttribute("Bat") and (r("Thief") ~= true and os.clock() - l >= 0.75)))) then
                    local j, A;
                    for c, l in ipairs(c:GetPlayers()) do
                        local i = l ~= u and (l.Character and l.Character:FindFirstChild("HumanoidRootPart"));
                        if i then
                            local c = ((i.Position - M.Position)).Magnitude;
                            if c <= ((tonumber(L.BatReach) or 25)) and ((not A or c < A)) then
                                j, A = i, c;
                            end;
                        end;
                    end;
                    if L._walkOwner and not L._defending then
                        j = nil;
                    end;
                    if not L.BatAura then
                        j = nil;
                    end;
                    if not j and C then
                        l = os.clock();
                        T.swings = ((T.swings or 0)) + 1;
                        RH_P(9919, function()
                            o:Activate();
                        end);
                    end;
                    if j then
                        l = os.clock();
                        T.swings = ((T.swings or 0)) + 1;
                        if A > 6 then
                            local c = Vector3.new(M.Position.X - j.Position.X, 0, M.Position.Z - j.Position.Z);
                            c = c.Magnitude > 0.1 and c.Unit or Vector3.new(1, 0, 0);
                            local l = (j.Position + j.AssemblyLinearVelocity * 0.15) + c * 3;
                            local C = RaycastParams.new();
                            C.FilterType = Enum.RaycastFilterType.Exclude;
                            C.FilterDescendantsInstances = {
                                i,
                                j.Parent,
                            };
                            local u = workspace:Raycast(l + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), C);
                            if not u or u.Material == Enum.Material.Water then
                                continue;
                            end;
                            M.CFrame = CFrame.lookAt(l, Vector3.new(j.Position.X, l.Y, j.Position.Z));
                            task.wait(0.15);
                            RH_P(9932, function()
                                o:Activate();
                            end);
                        else
                            RH_P(9933, function()
                                o:Activate();
                            end);
                        end;
                    end;
                end;
            end;
        end);
        L.ui.defend:AddToggle({
            Name = "ประกันตัวออกคุก",
            Desc = "เสีย 5% ของเงิน",
            Flag = "RH_AutoBail",
            Default = true,
            Callback = RH_F(9939, function(c)
                L.AutoBail = c;
            end),
        });
        L.ui.safe:AddToggle({
            Name = "ย้ายปลาแพงเข้าเซฟ",
            Desc = "ตู้ไม่รับ หรือปลาที่ขโมยมา",
            Flag = "RH_AutoSafe",
            Default = true,
            Callback = RH_F(9940, function(c)
                L.AutoSafe = c;
            end),
        });
        L.ui.safe:AddSlider({
            Name = "ราคาขั้นต่ำเข้าเซฟ",
            Flag = "RH_SafeMin",
            Min = 1000,
            Max = 50000,
            Step = 1000,
            Default = 5000,
            Callback = RH_F(9941, function(c)
                L.SafeMin = c;
            end),
        });
        L.ui.flee:AddSlider({
            Name = "ระยะหนีตอนแบกปลา",
            Flag = "RH_FleeAt",
            Min = 60,
            Max = 1500,
            Step = 10,
            Default = 150,
            Callback = RH_F(9942, function(c)
                L.FleeAt = c;
            end),
        });
        local J = L.ui.defend:AddLabel("-");
        RH_spawn(9944, function()
            while n do
                J:Set(string.format("ไล่โจร %d · ฟาด %d โดน %d ของหลุด %d · ประกันตัว %d · เข้าเซฟ %d · ปิดหน้าต่างเกม %d", T.chases, T.swings, T.hits, T.drops, T.bails, T.safeIn, T.uiClosed));
                task.wait(1);
            end;
        end);
        RH_P(9950, function()
            (getgenv()).RH_def = L.defendOnce;
            (getgenv()).RH_toSafe = L.toSafe;
            (getgenv()).RH_D = T;
        end);
    end))();
    ((function()
        local l, j = nil, nil;
        RH_P(9954, function()
            l = require(c.Shared.FishVisual);
        end);
        RH_P(9955, function()
            j = require(c.Shared.GearModel);
        end);
        local i = game:GetService("Lighting");
        local function M(c, i)
            if not ((l and j)) then
                warn("[RVX RiverHunter] preview: FishVisual/GearModel โหลดไม่ได้");
                return;
            end;
            RH_spawn(9959, function()
                local t0 = os.clock();
                while c.Parent and c.AbsoluteSize.X < 4 and os.clock() - t0 < 300 do task.wait(0.25); end;
                if not c.Parent then return; end;
                local function hasPart()
                    for _, d in ipairs(c:GetDescendants()) do
                        if d:IsA("BasePart") then return true; end;
                    end;
                    return false;
                end;
                local M;
                RVXDiag("fishBuild", function()
                    M = l.build(i, Vector3.new(0, -500, 0));
                end);
                if not M then return; end;
                -- ตัวแสดงของเกมเอง
                RVXDiag("fishPreview", function()
                    j.preview(c, M, {
                        fit = true,
                        drag = false,
                        spin = 0,
                        margin = 1.1,
                    });
                end);
                task.wait(0.6);
                if not c.Parent or hasPart() then return; end;
                -- สำรอง: วางโมเดลลงช่องแล้วตั้งกล้องเอง
                RVXDiag("fishFallback", function()
                    if typeof(M) ~= "Instance" then return; end;
                    M.Parent = c;
                    local cf, size;
                    if M:IsA("Model") then
                        cf, size = M:GetBoundingBox();
                    elseif M:IsA("BasePart") then
                        cf, size = M.CFrame, M.Size;
                    else
                        return;
                    end;
                    local cam = c.CurrentCamera;
                    if not cam then
                        cam = Instance.new("Camera");
                        cam.FieldOfView = 40;
                        cam.Parent = c;
                        c.CurrentCamera = cam;
                    end;
                    c.Ambient = Color3.fromRGB(200, 200, 205);
                    c.LightColor = Color3.fromRGB(255, 255, 255);
                    c.LightDirection = Vector3.new(-1, -1.5, -1);
                    local r = math.max(size.X, size.Y, size.Z, 0.5);
                    local dist = (r * 0.5) / math.tan(math.rad(cam.FieldOfView / 2)) * 1.35 + r * 0.5;
                    cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0.6, 0.35, 1).Unit * dist, cf.Position);
                end);
            end);
        end;
        local function C(c, l, j, i)
            i = i or (y and 3 or 4);
            local M = c:AddCard(math.max(1, math.ceil(l / i)) * ((j + R(8))) + R(10), true);
            return b("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = M,
            }, {
                b("UIGridLayout", {
                    CellSize = UDim2.new(1 / i, -R(8), 0, j),
                    CellPadding = UDim2.fromOffset(R(8), R(8)),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
                b("UIPadding", {
                    PaddingTop = UDim.new(0, R(4)),
                    PaddingLeft = UDim.new(0, R(4)),
                }),
            }), M;
        end;
        local function A(c, l, j, i, M)
            local o = b("TextButton", {
                LayoutOrder = l,
                Text = "",
                AutoButtonColor = false,
                BackgroundColor3 = B.Panel,
                Parent = c,
            }, {
                J(R(10)),
            });
            local C = b("UIStroke", {
                Color = B.Stroke,
                Thickness = 1.5,
                Parent = o,
            });
            local u = b("ViewportFrame", {
                BackgroundColor3 = B.PanelHi,
                Size = UDim2.new(1, -R(10), 0, j - R(56)),
                Position = UDim2.fromOffset(R(5), R(5)),
                Parent = o,
            }, {
                J(R(8)),
            });
            m({
                Text = i,
                TextSize = R(13),
                Font = Enum.Font.GothamBold,
                TextColor3 = B.Text,
                Size = UDim2.new(1, -R(8), 0, R(18)),
                Position = UDim2.new(0, R(4), 1, -R(50)),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Parent = o,
            });
            local A = m({
                Text = M,
                TextSize = R(11),
                TextColor3 = B.SubText,
                Size = UDim2.new(1, -R(8), 0, R(28)),
                Position = UDim2.new(0, R(4), 1, -R(31)),
                TextXAlignment = Enum.TextXAlignment.Center,
                TextWrapped = true,
                Parent = o,
            });
            return o, C, u, A;
        end;
        L.ui.mark = function(c, l, j)
            l.Color = j and Color3.fromRGB(60, 230, 120) or B.Stroke;
            l.Thickness = j and 3 or 1.5;
            l.Transparency = 0;
            c.BackgroundColor3 = j and Color3.fromRGB(30, 90, 55) or B.Panel;
            c.BackgroundTransparency = j and 0.15 or 0;
            local i = c:FindFirstChild("VXTick");
            if j and not i then
                i = m({
                    Name = "VXTick",
                    Text = "✓ เก็บ",
                    TextSize = R(12),
                    Font = Enum.Font.GothamBold,
                    TextColor3 = Color3.new(1, 1, 1),
                    BackgroundColor3 = Color3.fromRGB(40, 180, 90),
                    BackgroundTransparency = 0,
                    Size = UDim2.fromOffset(R(52), R(20)),
                    Position = UDim2.new(1, -R(56), 0, R(4)),
                    ZIndex = 5,
                    Parent = c,
                });
                b("UICorner", {
                    CornerRadius = UDim.new(0, R(6)),
                    Parent = i,
                });
            end;
            if i then
                i.Visible = j;
            end;
        end;
        local T, w = {}, {};
        local Y = Bg();
        for c, l in ipairs(Sh.Zones or {}) do
            if type(l) == "table" and (l.Id and l.Id ~= "cave") then
                for c, j in ipairs(((Sh.ZoneSpecies or {}))[l.Id] or {}) do
                    if not w[j] then
                        w[j] = true;
                        local c, i, M, o = nil, 0, 0, 1;
                        for l, C in pairs(Sh.Classes or {}) do
                            if type(C) == "table" and C.SpeciesId == j then
                                o = math.max(o, tonumber(C.Stars) or 0);
                                if ((tonumber(C.MaxKg) or 0)) >= i then
                                    c, i, M = C.Id, tonumber(C.MaxKg) or 0, tonumber(C.PricePerKg) or 0;
                                end;
                            end;
                        end;
                        table.insert(T, {
                            sp = j,
                            zone = l.Id,
                            rep = c,
                            open = Y[l.Id] == true,
                            val = i * M,
                            stars = o,
                        });
                    end;
                end;
            end;
        end;
        table.sort(T, function(c, l)
            if c.open ~= l.open then
                return c.open;
            end;
            return c.val > l.val;
        end);
        local function I()
            local c = Bg();
            for l, j in ipairs(T) do
                j.open = c[j.zone] == true;
            end;
        end;
        I = RH_F(10019, I);
        L.KeepSpecies = L.KeepSpecies or {};
        local x = L.ui.pick:AddLabel("-");
        local function e()
            local c;
            I();
            for l, j in ipairs(T) do
                if j.open and L.Targets[j.sp] then
                    c = j.sp;
                    break;
                end;
            end;
            L.Target = c;
            mg = nil;
            q.Flags.RH_Targets = L.Targets;
        end;
        q._cb.RH_Targets = function(c)
            L.Targets = c;
            e();
        end;
        local function W(c, l, j, i)
            local o;
            return function()
                if not o then
                    local u;
                    u, o = L.ui.sheet();
                    local w = u:AddLabel(c);
                    u:AddButton({
                        Name = "ปิด",
                        Callback = L.ui.close,
                    });
                    u:AddButton({
                        Name = "ล้างที่เลือก",
                        Callback = RH_F(10043, function()
                            table.clear(L[l]);
                            i();
                        end),
                    });
                    local b = R(y and 132 or 146);
                    local J = C(u, #T, b);
                    local Y = {};
                    RH_spawn(10047, function()
                        I();
                        for c, o in ipairs(T) do
                            local C = j and not o.open;
                            local u, n, y = A(J, c, b, ((C and "🔒 " or "")) .. Ag(o.sp), string.rep("★", math.max(o.stars, 1)) .. string.format(" %s · ~%dบ.", ng[o.zone] or o.zone, math.floor(o.val)));
                            u.BackgroundTransparency = C and 0.45 or 0;
                            if o.rep then
                                M(y, o.rep);
                            end;
                            u.Activated:Connect(RH_C(10054, function()
                                I();
                                C = j and not o.open;
                                if not C then
                                    local c = u:FindFirstChildWhichIsA("TextLabel");
                                    if c and c.Text:find("🔒", 1, true) then
                                        c.Text = Ag(o.sp);
                                    end;
                                end;
                                if C then
                                    q:Notify("เลือกปลา", "โซน " .. (((ng[o.zone] or o.zone)) .. " ยังไม่ปลดล็อก"), 4, B.Bad);
                                    return;
                                end;
                                L[l][o.sp] = (not L[l][o.sp]) or nil;
                                i();
                            end));
                            Y[o.sp] = {
                                st = n,
                                btn = u,
                            };
                            if c % 6 == 0 then
                                task.wait();
                            end;
                        end;
                    end);
                    RH_spawn(10066, function()
                        while n do
                            local j = 0;
                            for c, i in pairs(Y) do
                                local M = L[l][c] == true;
                                if M then
                                    j += 1;
                                end;
                                L.ui.mark(i.btn, i.st, M);
                            end;
                            w:Set(string.format("%s · เลือกแล้ว %d ชนิด", c, j));
                            task.wait(0.3);
                        end;
                    end);
                end;
                L.ui.open(o);
            end;
        end;
        L.ui.pick:AddButton({
            Name = "เลือกปลาที่อยากตก",
            Callback = W("ปลาที่อยากตก", "Targets", true, e),
        });
        local U = W("ปลาที่จะเก็บเข้าตู้ (ไม่ขาย)", "KeepSpecies", false, function()

        end);
        L.ui.pick:AddButton({
            Name = "เลือกปลาที่เก็บ",
            Callback = U,
        });
        RH_P(10081, function()
            L.ui.keep:AddButton({
                Name = "เลือกปลาเข้าตู้",
                Callback = U,
            });
        end);
        RH_spawn(10082, function()
            while n do
                local c, l = 0, 0;
                for H in pairs(L.Targets) do
                    c += 1;
                end;
                for c in pairs(L.KeepSpecies) do
                    l += 1;
                end;
                x:Set(string.format("อยากตก %s · เก็บ %d ชนิด", c == 0 and "ทุกตัว" or (c .. " ชนิด"), l));
                task.wait(0.5);
            end;
        end);
        do
            local c = {};
            for l, j in pairs(Sh.Classes or {}) do
                if type(j) == "table" and j.SpeciesId then
                    c[j.Id or l] = j.SpeciesId;
                    c[l] = j.SpeciesId;
                end;
            end;
            L.spOf = function(l)
                l = tostring(l or "");
                return c[l] or l:match("^[^_]+");
            end;
            local l = L.L;
            local j, i = {}, {};
            for c, M in ipairs(T) do
                if M.open then
                    local c = string.format("%s · %s", L.word("fish." .. M.sp, Ag(M.sp)), L.word("zone." .. M.zone, l(ng[M.zone] or M.zone, M.zone)));
                    table.insert(j, c);
                    i[c] = M;
                end;
            end;
            local M = L.ui.pick:AddLabel("-");
            local o;
            local function C()
                local c = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                local l = {};
                for j, i in ipairs(L.hot or {}) do
                    local M = L.spOf(i.c);
                    if M and (M ~= "" and os.clock() - i.t < 120) then
                        local j = c and ((Vector3.new(i.p.X - c.Position.X, 0, i.p.Z - c.Position.Z))).Magnitude or 0;
                        local o = l[M];
                        if not o or i.t > o.h.t then
                            l[M] = {
                                h = i,
                                d = j,
                                n = ((o and o.n or 0)) + 1,
                            };
                        else
                            o.n += 1;
                        end;
                    end;
                end;
                return l;
            end;
            L.fishNow = C;
            RH_spawn(10123, function()
                while n do
                    local c, j = C(), {};
                    for c, l in pairs(c) do
                        table.insert(j, {
                            sp = c,
                            b = l,
                        });
                    end;
                    table.sort(j, function(c, l)
                        return c.b.h.t > l.b.h.t;
                    end);
                    local i = {};
                    for c = 1, math.min(#j, 8), 1 do
                        local M = j[c];
                        table.insert(i, string.format("%s %dm (%d %s)", L.word("fish." .. M.sp, Ag(M.sp)), math.floor(M.b.d * 0.28), math.floor(os.clock() - M.b.h.t), l("วิ", "s")));
                    end;
                    M:Set(l("ปลาโผล่ตอนนี้: ", "Surfacing now: ") .. ((#i > 0 and table.concat(i, " · ") or l("ยังไม่เห็น (ปลาโผล่ใกล้ตัวเท่านั้นที่เกมส่งมา)", "none yet (the game only sends rises near you)"))));
                    task.wait(1);
                end;
            end);
            L.ui.pick:AddDropdown({
                Name = "ปลาที่จะวาปไปจับ",
                Flag = "RH_WarpFish",
                Options = j,
                Default = j[1],
                Callback = RH_F(10137, function(c)
                    o = c;
                end),
            });
            L.warpFish = RH_F(10138, function(c)
                local j;
                for l, i in ipairs(T) do
                    if i.sp == c then
                        j = i;
                    end;
                end;
                I();
                if not j or not j.open then
                    q:Notify(l("วาปไปจับ", "Warp & catch"), l("ปลานี้อยู่โซนที่ยังไม่ปลดล็อก", "that fish lives in a locked zone"), 5, B.Bad);
                    return false;
                end;
                table.clear(L.Targets);
                L.Targets[c] = true;
                e();
                if q._tg and (q._tg.RH_StayPut and q.Flags.RH_StayPut) then
                    q._tg.RH_StayPut:Set(false);
                    q:Notify(l("ปิดให้อัตโนมัติ", "Turned off"), l("ยืนตกที่เดิม ปิดแล้ว: ต้องย้ายไปหาปลา", "Stay put off: must move to the fish"), 6, B.Bad);
                end;
                if q._tg and (q._tg.RH_Auto and not q.Flags.RH_Auto) then
                    q._tg.RH_Auto:Set(true);
                end;
                local i = (C())[c];
                local M = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                local o = L.MoveMode;
                L.MoveMode = "tp";
                L._warpN = ((L._warpN or 0)) + 1;
                local A = false;
                for c = 1, 40, 1 do
                    if not qh then
                        break;
                    end;
                    task.wait(0.5);
                end;
                if i and M then
                    q:Notify(l("วาปไปจับ", "Warp & catch"), string.format(l("%s โผล่ห่าง %dm กำลังไป", "%s surfaced %dm away, going"), L.word("fish." .. c, Ag(c)), math.floor(i.d * 0.28)), 5, B.Accent);
                    A = select(2, RH_P(10155, L.riseChase, M, i.h)) == true;
                end;
                if not A then
                    q:Notify(l("วาปไปจับ", "Warp & catch"), string.format(l("ไปโซน %s แล้วตก %s", "going to %s for %s"), L.word("zone." .. j.zone, l(ng[j.zone] or j.zone, j.zone)), L.word("fish." .. c, Ag(c))), 5, B.Accent);
                    A = select(2, RH_P(10159, M2, "warpFish", j.zone)) == true;
                end;
                L.MoveMode = o;
                L._warpOk = ((L._warpOk or 0)) + ((A and 1 or 0));
                return A;
            end);
            L.ui.pick:AddButton({
                Name = "วาปไปจับปลา",
                Callback = RH_F(10165, function()
                    local c = i[(o or (q.Flags.RH_WarpFish)) or j[1]];
                    if c then
                        RH_spawn(10167, L.warpFish, c.sp);
                    end;
                end),
            });
        end;
        do
            local c, l = {}, {};
            for c, j in ipairs({
                ((Sh.AquaShop or {})).Star or {},
                ((Sh.AquaShop or {})).Second or {},
            }) do
                for c, j in pairs(j) do
                    if type(j) == "table" and (type(j[1]) == "string" and not l[j[1]]) then
                        l[j[1]] = true;
                    end;
                end;
            end;
            for j, i in ipairs(T) do
                if l[i.sp] then
                    table.insert(c, i);
                end;
            end;
            table.sort(c, function(c, l)
                return c.val < l.val;
            end);
            L.aquaList = c;
            local j = L.ui.pick:AddLabel("-");
            L.ui.pick:AddToggle({
                Name = "ล่าปลาสวยงามให้ครบ",
                Desc = "เก็บเข้าตู้บ้าน",
                Flag = "RH_AquaHunt",
                Default = false,
                Callback = RH_F(10182, function(l)
                    L.AquaHunt = l;
                    for c, j in ipairs(c) do
                        L.KeepSpecies[j.sp] = l or nil;
                    end;
                    if not l then
                        e();
                    end;
                end),
            });
            RH_spawn(10187, function()
                while n do
                    local l = L._spGot or {};
                    local i, M = nil, {};
                    for c, j in ipairs(c) do
                        if j.open and ((l[j.sp] or 0)) == 0 then
                            i = j.sp;
                            break;
                        end;
                    end;
                    if not i then
                        local j;
                        for c, M in ipairs(c) do
                            if M.open and ((not j or ((l[M.sp] or 0)) < j)) then
                                i, j = M.sp, l[M.sp] or 0;
                            end;
                        end;
                    end;
                    for c, j in ipairs(c) do
                        local o;
                        for c, l in ipairs(Sh.Zones or {}) do
                            if type(l) == "table" and l.Id == j.zone then
                                o = tonumber(l.Rebirths);
                            end;
                        end;
                        table.insert(M, string.format("%s %s%s", j.open and ((((l[j.sp] or 0)) > 0 and "✓" or (L.AquaHunt and (j.sp == i and "▶") or "·"))) or "🔒", Ag(j.sp), j.open and string.format(" %d", l[j.sp] or 0) or string.format(" (รีเบิร์ธ %d)", o or 0)));
                    end;
                    j:Set("ปลาสวยงาม: " .. table.concat(M, " · "));
                    if L.AquaHunt and (i and L.Target ~= i) then
                        L.Target = i;
                        mg = nil;
                    end;
                    task.wait(2);
                end;
            end);
        end;
        L.KeepUid = L.KeepUid or {};
        local X = L.ui.bucket:AddLabel("-");
        L.ui.bucket:AddButton({
            Name = "เก็บปลาที่เลือกตอนนี้",
            Callback = L.jobBtn("เก็บปลาเข้าตู้", function()
                if qh then
                    q:Notify("เก็บเข้าบ้าน", "กำลังทำอย่างอื่นอยู่ ลองใหม่อีกครั้ง", 4, B.Bad);
                    return;
                end;
                RH_spawn(10210, function()
                    z(0);
                    if d() ~= "idle" then
                        RH_fire(o, 10210, "cancel");
                        task.wait(0.8);
                    end;
                    tg();
                end);
            end),
        });
        local g = R(y and 120 or 132);
        local v;
        v = L.ui.bucket:AddButton({
            Name = "เลือกปลาในถังที่เก็บ",
            Callback = RH_F(10214, function()
                L._bucketOpen = not L._bucketOpen;
                for c, l in ipairs(L._bucketCards or {}) do
                    l.Visible = L._bucketOpen;
                end;
            end),
        });
        local V, P = C(L.ui.bucket, 12, g, 2);
        P.Visible = false;
        L._bucketCards = {
            P,
        };
        local S = "";
        RH_spawn(10222, function()
            while n do
                local c = ch and (type(ch.fish) == "table" and ch.fish) or {};
                local l = "";
                for c, j in ipairs(c) do
                    l ..= tostring(j.uid) .. (tostring(L.KeepUid[j.uid]) .. ",");
                end;
                if l ~= S then
                    S = l;
                    for c, l in ipairs(V:GetChildren()) do
                        if l:IsA("TextButton") then
                            l:Destroy();
                        end;
                    end;
                    local j = 2;
                    P.Size = UDim2.new(P.Size.X.Scale, P.Size.X.Offset, 0, math.max(1, math.ceil(#c / j)) * ((g + R(8))) + R(10));
                    for c, l in ipairs(c) do
                        local j = zg(l);
                        local i, o, C = A(V, c, g, ug("fish." .. tostring(l.classId), tostring(l.classId)), string.format("%.1fkg · %dบ.%s", tonumber(l.kg) or 0, rg(l), j and " · เก็บ" or ""));
                        L.ui.mark(i, o, j);
                        M(C, l.classId);
                        i.Activated:Connect(RH_C(10237, function()
                            L.KeepUid[l.uid] = not zg(l);
                            S = "";
                        end));
                    end;
                end;
                local j = 0;
                for c, H in ipairs(c) do
                    if zg(H) then
                        j += 1;
                    end;
                end;
                X:Set(#c == 0 and "ถังว่าง" or string.format("ในถัง %d ตัว · เลือกเก็บ %d ตัว (กรอบเขียว)", #c, j));
                task.wait(1);
            end;
        end);
        do
            local c = L.ui.bucket;
            local l = c:AddLabel("-");
            local j, i, C = {}, 0, 0;
            local function T()
                local c = 0;
                for l in (tostring(u:GetAttribute("Boats") or "")):gmatch("[^,]+") do
                    c = math.max(c, tonumber(((((Sh.BoatBox or {})).Cap or {}))[l]) or 0);
                end;
                return c;
            end;
            local function w()
                local c = workspace:FindFirstChild("Boats");
                local l = false;
                local M = u.Character and u.Character:FindFirstChild("HumanoidRootPart");
                for c, j in ipairs(c and c:GetChildren() or {}) do
                    if j:GetAttribute("Owner") == u.UserId and (M and (((j:GetPivot()).Position - M.Position)).Magnitude < 14) then
                        l = true;
                    end;
                end;
                if not l then
                    return;
                end;
                local A = u.PlayerGui:FindFirstChild("SafeUI");
                local L = A and (A:GetPropertyChangedSignal("Enabled")):Connect(RH_C(10264, function()
                    if A.Enabled then
                        A.Enabled = false;
                    end;
                end));
                RH_fire(o, 10265, "tankOpen", "boat");
                task.wait(0.8);
                RH_P(10267, function()
                    u.PlayerGui.SafeUI.Enabled = false;
                end);
                if L then
                    L:Disconnect();
                end;
                if lh and lh.slot == "boat" then
                    j, i, C = lh.fish or {}, tonumber(lh.cap) or 0, os.clock();
                end;
            end;
            c:AddButton({
                Name = "รีเฟรชถังเรือ",
                Callback = RH_F(10271, function()
                    RH_spawn(10271, w);
                end),
            });
            local J = R(y and 120 or 132);
            local Y = c:AddCard(J + R(20), true);
            Y.Visible = L._bucketOpen == true;
            table.insert(L._bucketCards, Y);
            local function I(c, l, j, i, o, C)
                local u = b("Frame", {
                    Size = UDim2.new(l, -R(6), 1, 0),
                    Position = UDim2.new(c, R(3), 0, 0),
                    BackgroundTransparency = 1,
                    Parent = Y,
                });
                m({
                    Text = j,
                    TextSize = R(13),
                    Font = Enum.Font.GothamBold,
                    TextColor3 = B.Text,
                    Size = UDim2.new(1, 0, 0, R(20)),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Parent = u,
                });
                local L = b("Frame", {
                    Size = UDim2.new(1, 0, 1, -R(22)),
                    Position = UDim2.fromOffset(0, R(22)),
                    BackgroundTransparency = 1,
                    Parent = u,
                }, {
                    b("UIGridLayout", {
                        CellSize = UDim2.new(1 / C, -R(6), 0, J),
                        CellPadding = UDim2.fromOffset(R(6), R(6)),
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                });
                for c, l in ipairs(i) do
                    local j, i, C = A(L, c, J, ug("fish." .. tostring(l.classId), tostring(l.classId)), string.format("%.1fkg · %dบ.", tonumber(l.kg) or 0, rg(l)));
                    M(C, l.classId);
                    j.Activated:Connect(RH_C(10284, function()
                        o(l);
                    end));
                end;
                return math.max(1, math.ceil(#i / C));
            end;
            local x = "";
            RH_spawn(10289, function()
                local c = -1;
                while n do
                    local i = T();
                    local M = tonumber(u:GetAttribute("BoatBox")) or 0;
                    if i > 0 and (Y.Visible and ((M ~= c or os.clock() - C > 60))) then
                        c = M;
                        w();
                    end;
                    local A = ch and (type(ch.fish) == "table" and ch.fish) or {};
                    local L = i .. "|";
                    for c, l in ipairs(A) do
                        L ..= tostring(l.uid) .. ",";
                    end;
                    L ..= "|";
                    if i > 0 then
                        for c, l in ipairs(j) do
                            L ..= tostring(l.uid) .. ",";
                        end;
                    end;
                    if L ~= x then
                        x = L;
                        for c, l in ipairs(Y:GetChildren()) do
                            if l:IsA("Frame") then
                                l:Destroy();
                            end;
                        end;
                        local c;
                        if i > 0 then
                            local l = 1;
                            local M = I(0, 0.5, string.format("ถัง (%d/%d) · แตะ=ใส่เรือ", #A, tonumber(ch and ch.cap) or 0), A, function(c)
                                RH_fire(o, 10306, "tankIn", {
                                    slot = "boat",
                                    uid = c.uid,
                                });
                                RH_delay(10306, 0.8, w);
                            end, l);
                            local C = I(0.5, 0.5, string.format("กล่องเรือ (%d/%d) · แตะ=ออก", #j, i), j, function(c)
                                RH_fire(o, 10307, "tankOut", {
                                    slot = "boat",
                                    uid = c.uid,
                                });
                                RH_delay(10307, 0.8, w);
                            end, l);
                            c = math.max(M, C);
                        else
                            c = I(0, 1, string.format("ถังปกติ (%d/%d)", #A, tonumber(ch and ch.cap) or 0), A, function()

                            end, 2);
                        end;
                        Y.Size = UDim2.new(Y.Size.X.Scale, Y.Size.X.Offset, 0, c * ((J + R(6))) + R(34));
                    end;
                    l:Set(i > 0 and string.format("มีเรือที่มีกล่อง (จุ %d ตัว) · ถังปกติ %d ตัว · กล่อง %d ตัว", i, #A, #j) or string.format("ถังปกติ %d ตัว (ยังไม่มีเรือที่มีกล่องท้ายเรือ)", #A));
                    task.wait(1);
                end;
            end);
        end;
        local h = {};
        RH_P(10322, function()
            h = (require(c.Shared.FishingConfig)).TankLocks or {};
        end);
        local f = (Sh.DayNight or {});
        local function Z()
            local c = i.ClockTime;
            return c >= ((tonumber(f.StealFrom) or 19)) or c < ((tonumber(f.StealTo) or 5.5));
        end;
        local function K()
            local c = {};
            for l, j in ipairs((game:GetService("CollectionService")):GetTagged("HomeTank")) do
                if j:IsA("Model") and (j:GetAttribute("Plot") == r("Plot") and typeof(j:GetAttribute("Lock")) == "number") then
                    table.insert(c, j);
                end;
            end;
            return c;
        end;
        local function k(c)
            return tonumber((tostring(r("LockInv") or "")):match("%f[%w]" .. (c .. ":(%d+)"))) or 0;
        end;
        k = RH_F(10332, k);
        local function Q(c)
            local l = math.clamp(math.floor(tonumber(c:GetAttribute("Lock")) or 0), 0, 3);
            for c = 3, 1, -1 do
                if k(c) > 0 and l < c then
                    return c;
                end;
            end;
        end;
        local t;
        local N = -999;
        local function E(c)
            if qh or d() ~= "idle" then
                return;
            end;
            if not c and os.clock() - N < 180 then
                return;
            end;
            N = os.clock();
            local l = K();
            local j = {};
            for c, l in ipairs(l) do
                if Q(l) then
                    table.insert(j, l);
                end;
            end;
            if #j == 0 then
                return;
            end;
            local i, M, C = ((function()
                local c = u.Character;
                return c, nil, c and c:FindFirstChild("HumanoidRootPart");
            end))();
            if not C then
                return;
            end;
            qh = true;
            L._busyBy = "L6018";
            local A, n = C.Position, 0;
            for c, l in ipairs(j) do
                local j = (l:GetPivot()).Position;
                s("กันขโมย", "เดินไปใส่กุญแจตู้ " .. tostring(l:GetAttribute("Slot")));
                if Gh(j + ((C.Position - j)).Unit * 4, 90) then
                    local c = tonumber(l:GetAttribute("Lock")) or 0;
                    RH_fire(o, 10356, "tankPick", {
                        a = "fit",
                        plot = r("Plot"),
                        slot = l:GetAttribute("Slot"),
                    });
                    task.wait(1.2);
                    if ((tonumber(l:GetAttribute("Lock")) or 0)) > c then
                        n += 1;
                    end;
                end;
            end;
            Gh(A);
            if C and (u.Character and not C:IsDescendantOf(u.Character)) then
                C = u.Character and u.Character:FindFirstChild("HumanoidRootPart") or C;
            end;
            if hum and (u.Character and not hum:IsDescendantOf(u.Character)) then
                hum = u.Character and u.Character:FindFirstChildOfClass("Humanoid") or hum;
            end;
            qh = false;
            q:Notify("กันขโมย", n > 0 and ("ใส่กุญแจแล้ว " .. (n .. " ตู้")) or "ใส่กุญแจไม่สำเร็จ (ดูว่ามีกุญแจในตัวไหม)", 5, n > 0 and B.Good or B.Bad);
        end;
        E = RH_F(10339, E);
        t = L.ui.lock:AddLabel("-");
        L.ui.lock:AddToggle({
            Name = "ซื้อกุญแจตู้ออโต้",
            Desc = "ระดับดีสุดที่เงินพอ",
            Flag = "RH_AutoLock",
            Default = true,
            Callback = RH_F(10367, function(c)
                L.AutoLock = c;
            end),
        });
        L.ui.lock:AddButton({
            Name = "ใส่กุญแจทุกตู้",
            Callback = L.jobBtn("ใส่กุญแจ", function()
                RH_spawn(10368, E, true);
            end),
        });
        L.ui.lock:AddButton({
            Name = "ทดสอบสัญญาณขโมย",
            Desc = "จำลอง บอทวิ่งกลับบ้าน",
            Callback = RH_F(10369, function()
                if Mh then
                    X2 = -999;
                    Mh();
                end;
            end),
        });
        RH_spawn(10370, function()
            while n do
                local c = K();
                local l, j = {}, 0;
                for c, i in ipairs(c) do
                    local M = math.floor(tonumber(i:GetAttribute("Lock")) or 0);
                    local o = tonumber(i:GetAttribute("Count")) or 0;
                    if o > 0 and M == 0 then
                        j += 1;
                    end;
                    table.insert(l, string.format("%s: ปลา %d · กุญแจ %s%s", tostring(i:GetAttribute("Slot")), o, M > 0 and ("ระดับ " .. M) or "ไม่มี", M > 0 and string.format(" (%s/%s)", tostring(i:GetAttribute("LockD") or "?"), tostring(i:GetAttribute("LockMax") or "?")) or ""));
                end;
                local M = i.ClockTime;
                t:Set(string.format("เวลาในเกม %02d:%02d · %s", math.floor(M), math.floor((M % 1) * 60), Z() and "กลางคืน: ขโมยได้!" or "กลางวัน: ปลอดภัย", k(1), k(2), k(3), #l > 0 and table.concat(l, "") or "ไม่เจอตู้ปลาที่บ้าน", j > 0 and ("" .. (j .. " ตู้มีปลาแต่ไม่มีกุญแจ")) or ""));
                if L.AutoLock and L.Auto then
                    local l = 0;
                    for c, j in ipairs(c) do
                        if ((tonumber(j:GetAttribute("Lock")) or 0)) < 1 then
                            l += 1;
                        end;
                    end;
                    local j = (k(1) + k(2)) + k(3);
                    if l > j and (not qh and (d() == "idle" and not zh("lock"))) then
                        for c = #h, 1, -1 do
                            local l = tonumber(h[c] and h[c].Price) or 1000000000000;
                            if eg() >= l then
                                local l = Zg("menu:tanks");
                                local i = l and cg(l);
                                local M = u.Character;
                                local C = M and M:FindFirstChild("HumanoidRootPart");
                                if i and C then
                                    qh = true;
                                    L._busyBy = "L6066";
                                    local M = C.Position;
                                    s("กันขโมย", "ไปซื้อกุญแจระดับ " .. c);
                                    if Gh(i + ((C.Position - i)).Unit * 3, 120) then
                                        Hg(l);
                                        task.wait(0.6);
                                        RH_fire(o, 10402, "shop", {
                                            stall = "tanks",
                                            item = "lock:" .. c,
                                        });
                                        task.wait(1.2);
                                    end;
                                    if (k(1) + k(2)) + k(3) <= j then
                                        Qh("lock", "ซื้อกุญแจไม่สำเร็จ");
                                    end;
                                    Gh(M);
                                    qh = false;
                                end;
                                break;
                            end;
                        end;
                    end;
                    if not Z() or i.ClockTime > 17 then
                        E(false);
                    end;
                end;
                task.wait(5);
            end;
        end);
    end))();
    RH_spawn(10420, function()
        while n do
            local c = math.max(1, os.clock() - W.t0);
            if e then
                V2:Set(string.format("คัน %s | รอก %s | สาย %s | เหยื่อ %s", ug("item.rod." .. tostring(e.rod), e.rod), ug("item.reel." .. tostring(e.reel), e.reel), ug("item.line." .. tostring(e.line), e.line), Lg(tostring((Th or (Pg()).bait) or L.Lure))) .. ("" .. sg()));
            end;
            P2:Set(string.format("เวลา %02d:%02d | เหวี่ยง %d | ได้ %d (%.1f/นาที) | หลุด %d | แรร์ %d | เงิน +%d%s", math.floor(c / 60), c % 60, W.casts, W.fish, (W.fish / c) * 60, W.miss, W.rare, W.money, W.best and string.format(" | ใหญ่สุด %s %.1fkg", W.best.name, W.best.kg) or ""));
            HB:Set(#v > 0 and table.concat(v, "") or "ยังไม่มี");
            local l = {};
            for c, j in pairs(X) do
                local i = {};
                for c, l in pairs(j.muts) do
                    table.insert(i, c .. ("x" .. l));
                end;
                table.insert(l, string.format("%s x%d (%.1fkg)%s", j.name, j.n, j.bestKg, #i > 0 and " " .. table.concat(i, ",") or ""));
            end;
            pB:Set(#l > 0 and table.concat(l, "") or "-");
            iB:Set(string.format("บอส: สู้ %d ชนะ %d | เร็วสุด %s%s", V.fights, V.wins, V.best and string.format("%.0f วิ", V.best) or "-", V.t0 and string.format(" | กำลังสู้ %s %.0f วิ", V.name, os.clock() - V.t0) or ""));
            MB:Set(string.format("ลอยกระทง: ลอยแล้ว %s | ใส่เงิน %s", tostring(r("KtFloated") or 0), tostring(r("KtSpent") or 0)));
            oB:Set(string.format("บ้านระดับ %s | รีเบิร์ธ %s | ถัง %s | ตู้ S%s M%s L%s XL%s | ปลาดีสุด %s", tostring(r("HouseTier")), tostring(r("Rebirths")), tostring(r("BucketN")), tostring(r("TankS")), tostring(r("TankM")), tostring(r("TankL")), tostring(r("TankXL")), tostring(r("BestFish"))));
            task.wait(1);
        end;
    end);
    S:Add(function()
        n = false;
        L.Auto = false;
        RH_P(10449, z, 0);
        N:Disconnect();
        Uh:Disconnect();
        q.Status = nil;
    end);
    if not q.Status then
        s("พร้อมใช้งาน", "River Hunter", B.SubText);
    end;
end;
a:AddTask("Initializing core", function(c)
    task.wait(0.5);
end, 1);
a:AddTask("Preloading assets", function(c)
    local l = false;
    RH_spawn(10467, function()
        RH_P(10468, function()
            C:PreloadAsync(z:GetDescendants());
        end);
        l = true;
    end);
    local j = os.clock();
    repeat
        task.wait(0.1);
    until l or os.clock() - j > 5;
    c(1);
end, 2);
a:AddTask("Detecting platform", function(c)
    task.wait(0.4);
end, 1);
a:AddTask("Loading features", function(c)
    c(0.1, "Linking remotes...");
    local l, j = RH_P(10482, ig);
    if not l then
        warn("[VEXORA] features: " .. tostring(j));
        q:Notify(g.tr("Main"), g.tr("load failed: ") .. tostring(j), 5, B.Bad);
    end;
    c(1);
end, 4);
a:AddTask("Building features", function(c)
    task.wait(0.6);
end, 2);
a:AddTask("Finalizing", function(c)
    task.wait(0.4);
end, 1);
a:OnReady(function() end);
RH_spawn(10705, function()
    a:Start();
    a:Wait();
    task.wait(0.2);
    if L.ui and L.ui.main then q:SelectTab(L.ui.main); end;
    q:Notify(L.Name .. ("  -  " .. g.tr("Ready")), g.tr("All modules loaded successfully."), 3, B.Good);
end);
end
return Module