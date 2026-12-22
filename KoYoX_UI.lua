--====================================================================
--  KOYOX UI ENGINE v1.0 (Kuromi Velvet Edition)
--  Reusable Frosted-Plum Pastel UI Library for KoYoX Hub & Game Scripts
--  * 100% Pure-Vector 24x24 Icon Engine (Zero ImageId, Zero Unicode Tofu)
--  * 4 Cute Dark-Purple Themes (Live Switchable via Animated Dropdown)
--  * Splash Intro, Collapsible Sidebar, Stagger Cards, Ripple, Spring Physics
--  * Animated Dropdowns, Toggles, Sliders, Buttons, Info Cards, Ping Graph
--  * Draggable Circular Restore Bubble [RightShift] + Silent Stealth [End]
--====================================================================

local Players             = game:GetService("Players")
local TweenService        = game:GetService("TweenService")
local UserInputService    = game:GetService("UserInputService")
local RunService          = game:GetService("RunService")
local Stats               = game:GetService("Stats")
local HttpService         = game:GetService("HttpService")
local LocalizationService = game:GetService("LocalizationService")
local SoundService        = game:GetService("SoundService")

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

local Bold, Medium, Regular, Black = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham, Enum.Font.GothamBlack

-- ====================================================================
-- Cute Dark-Purple Theme Catalog (Non-Cyberpunk, Cozy Velvet Pastels)
-- ====================================================================
local Themes = {
    KuromiVelvet = {
        Name    = "Kuromi Velvet",
        Glass   = Color3.fromRGB(46, 36, 58),
        Side    = Color3.fromRGB(28, 22, 37),
        Nav1    = Color3.fromRGB(44, 34, 58),
        Nav2    = Color3.fromRGB(26, 20, 35),
        Panel1  = Color3.fromRGB(38, 30, 50),
        Panel2  = Color3.fromRGB(68, 46, 76),
        Bar     = Color3.fromRGB(30, 24, 40),
        Card    = Color3.fromRGB(19, 15, 25),
        CardHov = Color3.fromRGB(30, 23, 40),
        Dark    = Color3.fromRGB(26, 21, 34),
        Text    = Color3.fromRGB(250, 245, 255),
        Sub     = Color3.fromRGB(205, 192, 222),
        Dim     = Color3.fromRGB(150, 136, 170),
        Accent  = Color3.fromRGB(192, 155, 255), -- Soft Lavender
        Accent2 = Color3.fromRGB(255, 143, 196), -- Kuromi Sakura Pink
        Mint    = Color3.fromRGB(134, 240, 196), -- Soft Pastel Mint
        Peach   = Color3.fromRGB(255, 184, 130),
        Rose    = Color3.fromRGB(244, 114, 142),
        Yellow  = Color3.fromRGB(255, 224, 130),
        Border1 = Color3.fromRGB(192, 155, 255),
        Border2 = Color3.fromRGB(255, 143, 196),
        White   = Color3.new(1, 1, 1),
    },
    TaroMilk = {
        Name    = "Taro Milk Night",
        Glass   = Color3.fromRGB(58, 50, 74),
        Side    = Color3.fromRGB(34, 29, 46),
        Nav1    = Color3.fromRGB(54, 46, 72),
        Nav2    = Color3.fromRGB(32, 27, 44),
        Panel1  = Color3.fromRGB(48, 41, 66),
        Panel2  = Color3.fromRGB(78, 66, 98),
        Bar     = Color3.fromRGB(36, 31, 50),
        Card    = Color3.fromRGB(24, 21, 34),
        CardHov = Color3.fromRGB(36, 31, 50),
        Dark    = Color3.fromRGB(32, 28, 45),
        Text    = Color3.fromRGB(252, 249, 255),
        Sub     = Color3.fromRGB(214, 204, 232),
        Dim     = Color3.fromRGB(158, 148, 180),
        Accent  = Color3.fromRGB(214, 184, 255), -- Taro Cream
        Accent2 = Color3.fromRGB(139, 242, 196), -- Mint Milk
        Mint    = Color3.fromRGB(139, 242, 196),
        Peach   = Color3.fromRGB(255, 196, 150),
        Rose    = Color3.fromRGB(246, 128, 154),
        Yellow  = Color3.fromRGB(255, 230, 150),
        Border1 = Color3.fromRGB(214, 184, 255),
        Border2 = Color3.fromRGB(139, 242, 196),
        White   = Color3.new(1, 1, 1),
    },
    MidnightSakura = {
        Name    = "Midnight Sakura",
        Glass   = Color3.fromRGB(56, 36, 58),
        Side    = Color3.fromRGB(32, 20, 36),
        Nav1    = Color3.fromRGB(54, 34, 58),
        Nav2    = Color3.fromRGB(28, 18, 32),
        Panel1  = Color3.fromRGB(46, 28, 52),
        Panel2  = Color3.fromRGB(88, 52, 82),
        Bar     = Color3.fromRGB(34, 22, 38),
        Card    = Color3.fromRGB(22, 14, 26),
        CardHov = Color3.fromRGB(34, 22, 40),
        Dark    = Color3.fromRGB(30, 19, 35),
        Text    = Color3.fromRGB(255, 246, 252),
        Sub     = Color3.fromRGB(224, 194, 218),
        Dim     = Color3.fromRGB(168, 136, 166),
        Accent  = Color3.fromRGB(255, 166, 213), -- Sakura Petal
        Accent2 = Color3.fromRGB(181, 137, 255), -- Wisteria
        Mint    = Color3.fromRGB(142, 240, 204),
        Peach   = Color3.fromRGB(255, 188, 144),
        Rose    = Color3.fromRGB(250, 118, 148),
        Yellow  = Color3.fromRGB(255, 224, 140),
        Border1 = Color3.fromRGB(255, 166, 213),
        Border2 = Color3.fromRGB(181, 137, 255),
        White   = Color3.new(1, 1, 1),
    },
    DreamyBerry = {
        Name    = "Dreamy Berry",
        Glass   = Color3.fromRGB(40, 38, 66),
        Side    = Color3.fromRGB(24, 22, 40),
        Nav1    = Color3.fromRGB(42, 38, 66),
        Nav2    = Color3.fromRGB(22, 20, 36),
        Panel1  = Color3.fromRGB(34, 32, 56),
        Panel2  = Color3.fromRGB(60, 48, 88),
        Bar     = Color3.fromRGB(26, 24, 44),
        Card    = Color3.fromRGB(17, 16, 29),
        CardHov = Color3.fromRGB(28, 26, 46),
        Dark    = Color3.fromRGB(24, 22, 40),
        Text    = Color3.fromRGB(248, 247, 255),
        Sub     = Color3.fromRGB(198, 196, 228),
        Dim     = Color3.fromRGB(144, 142, 178),
        Accent  = Color3.fromRGB(184, 146, 255), -- Berry Lavender
        Accent2 = Color3.fromRGB(140, 224, 255), -- Baby Sky
        Mint    = Color3.fromRGB(134, 242, 206),
        Peach   = Color3.fromRGB(255, 179, 138), -- Soft Peach
        Rose    = Color3.fromRGB(246, 120, 150),
        Yellow  = Color3.fromRGB(255, 224, 134),
        Border1 = Color3.fromRGB(184, 146, 255),
        Border2 = Color3.fromRGB(255, 179, 138),
        White   = Color3.new(1, 1, 1),
    },
}

-- ====================================================================
-- Utility Helpers
-- ====================================================================
local function new(class, props, children)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, c in ipairs(children or {}) do c.Parent = o end
    if parent then o.Parent = parent end
    return o
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function stroke(color, th, tr)
    return new("UIStroke", {
        Color = color, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function gradient(c1, c2, rot)
    return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 90 })
end

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function mkLabel(parent, txt, size, color, font, props)
    local l = new("TextLabel", {
        BackgroundTransparency = 1, Text = txt, TextSize = size, TextColor3 = color or Color3.new(1, 1, 1),
        Font = font or Regular, TextXAlignment = Enum.TextXAlignment.Left,
        Size = UDim2.fromOffset(260, size + 6), Parent = parent,
    })
    for k, v in pairs(props or {}) do l[k] = v end
    return l
end

-- ====================================================================
-- Pure-Vector 24x24 Icon Engine (Zero ImageId, Zero Unicode Tofu!)
-- ====================================================================
local D = {}
local function S(c) return c:GetAttribute("S") or 1 end

function D.line(c, k, x1, y1, x2, y2, th)
    th = th or 2
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    return new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = k,
        Position = UDim2.fromScale(((x1 + x2) / 2) / 24, ((y1 + y2) / 2) / 24),
        Size = UDim2.fromScale((len + th) / 24, th / 24),
        Rotation = math.deg(math.atan2(dy, dx)), Parent = c,
    }, { corner(999) })
end

function D.poly(c, k, pts, th, closed)
    for i = 1, #pts - 1 do D.line(c, k, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], th) end
    if closed then D.line(c, k, pts[#pts][1], pts[#pts][2], pts[1][1], pts[1][2], th) end
end

function D.circle(c, k, cx, cy, r, th)
    th = th or 2
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
        Position = UDim2.fromScale(cx / 24, cy / 24),
        Size = UDim2.fromScale((2 * r - th) / 24, (2 * r - th) / 24), Parent = c,
    }, { corner(999) })
    new("UIStroke", { Color = k, Thickness = math.max(1, th * S(c)), Parent = f })
    return f
end

function D.ellipse(c, k, cx, cy, rx, ry, th)
    th = th or 2
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
        Position = UDim2.fromScale(cx / 24, cy / 24),
        Size = UDim2.fromScale((2 * rx - th) / 24, (2 * ry - th) / 24), Parent = c,
    }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
    new("UIStroke", { Color = k, Thickness = math.max(1, th * S(c)), Parent = f })
end

function D.dot(c, k, cx, cy, r)
    return new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = k,
        Position = UDim2.fromScale(cx / 24, cy / 24),
        Size = UDim2.fromScale(2 * r / 24, 2 * r / 24), Parent = c,
    }, { corner(999) })
end

function D.rect(c, k, x, y, w, h, rad, th)
    th = th or 2
    local f = new("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromScale((x + th / 2) / 24, (y + th / 2) / 24),
        Size = UDim2.fromScale((w - th) / 24, (h - th) / 24), Parent = c,
    }, { corner(math.floor((rad or 0) * S(c))) })
    new("UIStroke", { Color = k, Thickness = math.max(1, th * S(c)), Parent = f })
end

function D.box(c, k, x, y, w, h, rad)
    return new("Frame", {
        BorderSizePixel = 0, BackgroundColor3 = k,
        Position = UDim2.fromScale(x / 24, y / 24),
        Size = UDim2.fromScale(w / 24, h / 24), Parent = c,
    }, { corner(math.floor((rad or 0) * S(c))) })
end

local Icons = {}
Icons.home = function(c, k)
    D.poly(c, k, { { 2.5, 11.5 }, { 12, 3 }, { 21.5, 11.5 } })
    D.poly(c, k, { { 5.5, 9 }, { 5.5, 21 }, { 18.5, 21 }, { 18.5, 9 } })
    D.rect(c, k, 9.8, 13.5, 4.4, 7.5, 1)
end
Icons.layers = function(c, k)
    D.poly(c, k, { { 12, 3 }, { 21, 8 }, { 12, 13 }, { 3, 8 } }, 2, true)
    D.poly(c, k, { { 3, 12.5 }, { 12, 17.5 }, { 21, 12.5 } })
    D.poly(c, k, { { 3, 16.5 }, { 12, 21.5 }, { 21, 16.5 } })
end
Icons.gear = function(c, k)
    for i = 0, 7 do
        local a = math.rad(i * 45)
        D.line(c, k, 12 + math.cos(a) * 7, 12 + math.sin(a) * 7, 12 + math.cos(a) * 9.6, 12 + math.sin(a) * 9.6, 3.4)
    end
    D.circle(c, k, 12, 12, 7.2, 2)
    D.circle(c, k, 12, 12, 3, 2)
end
Icons.palette = function(c, k)
    D.circle(c, k, 12, 12, 9.5, 2)
    D.dot(c, k, 8, 9.5, 1.4); D.dot(c, k, 12, 7, 1.4)
    D.dot(c, k, 16, 9.5, 1.4); D.dot(c, k, 15.5, 14.8, 1.6)
end
Icons.info = function(c, k)
    D.circle(c, k, 12, 12, 9.5, 2); D.dot(c, k, 12, 7.6, 1.4); D.line(c, k, 12, 11, 12, 16.8, 2.2)
end
Icons.alert = function(c, k)
    D.circle(c, k, 12, 12, 9.5, 2); D.line(c, k, 12, 7, 12, 13, 2.2); D.dot(c, k, 12, 16.6, 1.4)
end
Icons.pulse = function(c, k) D.poly(c, k, { { 2, 12 }, { 6, 12 }, { 9, 5 }, { 14, 19 }, { 17, 12 }, { 22, 12 } }) end
Icons.sparkle = function(c, k)
    D.line(c, k, 12, 3, 12, 21, 2.2)
    D.line(c, k, 3, 12, 21, 12, 2.2)
    D.line(c, k, 6.5, 6.5, 17.5, 17.5, 1.8)
    D.line(c, k, 17.5, 6.5, 6.5, 17.5, 1.8)
    D.dot(c, k, 12, 12, 2.5)
end
Icons.heart = function(c, k)
    D.dot(c, k, 8.2, 9, 3.8); D.dot(c, k, 15.8, 9, 3.8)
    D.poly(c, k, { { 5.2, 11.2 }, { 12, 20 }, { 18.8, 11.2 } }, 3.2)
end
Icons.code = function(c, k)
    D.poly(c, k, { { 8, 6 }, { 2.5, 12 }, { 8, 18 } })
    D.poly(c, k, { { 16, 6 }, { 21.5, 12 }, { 16, 18 } })
    D.line(c, k, 14, 4, 10, 20)
end
Icons.cloud = function(c, k)
    D.dot(c, k, 8.5, 14, 4.8); D.dot(c, k, 14, 11, 6); D.dot(c, k, 18.5, 15, 3.8)
    D.box(c, k, 4, 14.5, 16.5, 4.3, 2)
end
Icons.folder = function(c, k) D.poly(c, k, { { 3, 5.5 }, { 9.5, 5.5 }, { 11.5, 8 }, { 21, 8 }, { 21, 19 }, { 3, 19 } }, 2, true) end
Icons.shield = function(c, k) D.poly(c, k, { { 12, 2.5 }, { 20, 5.5 }, { 19.2, 13 }, { 12, 21.5 }, { 4.8, 13 }, { 4, 5.5 } }, 2, true) end
Icons.eye = function(c, k)
    D.poly(c, k, { { 2.5, 12 }, { 7, 7 }, { 12, 5.8 }, { 17, 7 }, { 21.5, 12 } }, 2)
    D.poly(c, k, { { 2.5, 12 }, { 7, 17 }, { 12, 18.2 }, { 17, 17 }, { 21.5, 12 } }, 2)
    D.circle(c, k, 12, 12, 3.3, 2)
end
Icons.expand = function(c, k)
    D.line(c, k, 14, 10, 20, 4); D.poly(c, k, { { 15, 4 }, { 20, 4 }, { 20, 9 } })
    D.line(c, k, 10, 14, 4, 20); D.poly(c, k, { { 4, 15 }, { 4, 20 }, { 9, 20 } })
end
Icons.compress = function(c, k)
    D.line(c, k, 20, 4, 14, 10); D.poly(c, k, { { 14, 5 }, { 14, 10 }, { 19, 10 } })
    D.line(c, k, 4, 20, 10, 14); D.poly(c, k, { { 5, 14 }, { 10, 14 }, { 10, 19 } })
end
Icons.minimize = function(c, k)
    D.line(c, k, 5, 12.5, 19, 12.5, 2.5)
end
Icons.maximize = function(c, k)
    D.rect(c, k, 5, 5, 14, 14, 2.5, 2.2)
end
Icons.restore = function(c, k)
    D.poly(c, k, { { 8.5, 7.5 }, { 8.5, 4.5 }, { 19.5, 4.5 }, { 19.5, 15.5 }, { 16.5, 15.5 } }, 2)
    D.rect(c, k, 4.5, 8.5, 12, 11, 2, 2.1)
end
Icons.search = function(c, k) D.circle(c, k, 10.5, 10.5, 7, 2); D.line(c, k, 15.5, 15.5, 20.5, 20.5, 2.4) end
Icons.chevrons = function(c, k)
    D.poly(c, k, { { 5, 6 }, { 11, 12 }, { 5, 18 } }); D.poly(c, k, { { 13, 6 }, { 19, 12 }, { 13, 18 } })
end
Icons.chevLeft  = function(c, k) D.poly(c, k, { { 15, 5 }, { 8, 12 }, { 15, 19 } }, 2.2) end
Icons.chevRight = function(c, k) D.poly(c, k, { { 9, 5 }, { 16, 12 }, { 9, 19 } }, 2.2) end
Icons.chevDown  = function(c, k) D.poly(c, k, { { 5, 9 }, { 12, 16 }, { 19, 9 } }, 2.2) end
Icons.chevUp    = function(c, k) D.poly(c, k, { { 4, 16 }, { 12, 7 }, { 20, 16 } }, 3) end
Icons.sidebar   = function(c, k) D.rect(c, k, 3, 4, 18, 16, 3); D.line(c, k, 9.5, 5, 9.5, 19) end
Icons.monitor = function(c, k)
    D.rect(c, k, 3, 3.5, 18, 13.5, 2); D.line(c, k, 12, 17, 12, 20); D.line(c, k, 8, 20.5, 16, 20.5)
    D.dot(c, k, 12, 8.8, 2); D.box(c, k, 8.6, 11.6, 6.8, 2.6, 1.2)
end
Icons.pin = function(c, k)
    D.circle(c, k, 12, 9.5, 7, 2); D.line(c, k, 6.3, 13.4, 12, 21); D.line(c, k, 17.7, 13.4, 12, 21); D.circle(c, k, 12, 9.5, 2.6, 2)
end
Icons.notes = function(c, k)
    D.line(c, k, 3, 6, 20, 6); D.line(c, k, 3, 11, 20, 11); D.line(c, k, 3, 16, 11, 16); D.line(c, k, 14.5, 20.5, 21, 14, 3)
end
Icons.sun = function(c, k)
    D.dot(c, k, 12, 12, 4.6)
    for i = 0, 7 do
        local a = math.rad(i * 45)
        D.line(c, k, 12 + math.cos(a) * 7.4, 12 + math.sin(a) * 7.4, 12 + math.cos(a) * 10, 12 + math.sin(a) * 10, 2)
    end
end
Icons.close = function(c, k) D.line(c, k, 6, 6, 18, 18, 2.6); D.line(c, k, 18, 6, 6, 18, 2.6) end
Icons.star = function(c, k)
    local pts = {}
    for i = 0, 9 do
        local a = math.rad(-90 + i * 36)
        local r = (i % 2 == 0) and 9.5 or 4.2
        table.insert(pts, { 12 + math.cos(a) * r, 12.8 + math.sin(a) * r })
    end
    D.poly(c, k, pts, 1.8, true)
end
Icons.server = function(c, k)
    for _, y in ipairs({ 3, 9.5, 16 }) do D.rect(c, k, 3, y, 18, 5.5, 1.5); D.dot(c, k, 7, y + 2.75, 1) end
end
Icons.globe = function(c, k)
    D.circle(c, k, 12, 12, 9.5, 2); D.ellipse(c, k, 12, 12, 4.2, 9.5, 2); D.line(c, k, 3, 12, 21, 12)
end
Icons.gamepad = function(c, k)
    D.rect(c, k, 2, 7, 20, 11, 5)
    D.line(c, k, 6, 12.5, 10, 12.5); D.line(c, k, 8, 10.5, 8, 14.5)
    D.dot(c, k, 15.5, 11.3, 1.2); D.dot(c, k, 17.5, 13.8, 1.2)
end
Icons.user = function(c, k)
    D.circle(c, k, 12, 8, 4.2, 2); D.poly(c, k, { { 4, 21 }, { 5, 16.5 }, { 8.5, 14 }, { 15.5, 14 }, { 19, 16.5 }, { 20, 21 } })
end
Icons.send = function(c, k)
    D.poly(c, k, { { 3, 11 }, { 21, 3 }, { 14, 21 }, { 11, 13 } }, 2, true); D.line(c, k, 11, 13, 21, 3)
end
Icons.bolt = function(c, k) D.poly(c, k, { { 13, 2 }, { 5, 14 }, { 12, 14 }, { 11, 22 }, { 19, 10 }, { 12, 10 } }, 2, true) end
Icons.music = function(c, k)
    D.line(c, k, 9, 17, 9, 5.5, 2.2)
    D.line(c, k, 19, 15, 19, 3.5, 2.2)
    D.line(c, k, 9, 5.5, 19, 3.5, 2.6)
    D.dot(c, k, 6.8, 17.5, 3)
    D.dot(c, k, 16.8, 15.5, 3)
end
Icons.play = function(c, k)
    D.poly(c, k, { { 7, 4.5 }, { 19.5, 12 }, { 7, 19.5 } }, 2.4, true)
end
Icons.pause = function(c, k)
    D.box(c, k, 6, 4.5, 4.2, 15, 1.5)
    D.box(c, k, 13.8, 4.5, 4.2, 15, 1.5)
end
Icons.prevTrack = function(c, k)
    D.box(c, k, 5, 5, 2.8, 14, 1)
    D.poly(c, k, { { 18.5, 5.5 }, { 10, 12 }, { 18.5, 18.5 } }, 2.2, true)
end
Icons.nextTrack = function(c, k)
    D.poly(c, k, { { 5.5, 5.5 }, { 14, 12 }, { 5.5, 18.5 } }, 2.2, true)
    D.box(c, k, 16.2, 5, 2.8, 14, 1)
end
Icons.repeatIcon = function(c, k)
    D.poly(c, k, { { 4, 10 }, { 4, 7 }, { 19, 7 } }, 2)
    D.poly(c, k, { { 16, 4 }, { 19.5, 7 }, { 16, 10 } }, 2)
    D.poly(c, k, { { 20, 14 }, { 20, 17 }, { 5, 17 } }, 2)
    D.poly(c, k, { { 8, 14 }, { 4.5, 17 }, { 8, 20 } }, 2)
end

local function drawIcon(name, parent, size, color, pos)
    local c = new("Frame", {
        Name = "Icon_" .. tostring(name), BackgroundTransparency = 1,
        Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(), Parent = parent,
    })
    c:SetAttribute("S", size / 24)
    if Icons[name] then Icons[name](c, color or Color3.new(1, 1, 1)) end
    return c
end

local function tweenIcon(c, t, color)
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("UIStroke") then tween(d, t, { Color = color })
        elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then tween(d, t, { BackgroundColor3 = color }) end
    end
end

-- ====================================================================
-- Logo Loader Helper (Uses real local KoYoX logo PNG if available)
-- ====================================================================
local function getKoYoXLogoUri()
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) ~= "function" or not isfile then return nil end
    for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png", "KoYoX/ShinobiOrigins/koyox_logo.png" }) do
        if isfile(lp) then
            local okU, u = pcall(assetFn, lp)
            if okU and type(u) == "string" and u ~= "" then return u end
        end
    end
    return nil
end

-- ====================================================================
-- KoYoX UI Library Constructor
-- ====================================================================
local KoYoXUI = {
    Themes = Themes,
    Icons = Icons,
    DrawIcon = drawIcon,
    TweenIcon = tweenIcon,
    New = new,
    Corner = corner,
    Stroke = stroke,
    Gradient = gradient,
    Tween = tween,
    Label = mkLabel,
    GetLogoUri = getKoYoXLogoUri,
}

local THEME_CFG_FILE = "KoYoX/ui_theme.json"
local THEME_TXT_FILE = "KoYoX/theme.txt"
local function loadSavedThemeKey()
    if readfile and isfile then
        if isfile(THEME_TXT_FILE) then
            local okT, rawT = pcall(readfile, THEME_TXT_FILE)
            if okT and type(rawT) == "string" then
                local k = rawT:gsub("%s+", "")
                if Themes[k] then return k end
            end
        end
        if isfile(THEME_CFG_FILE) then
            local okR, raw = pcall(readfile, THEME_CFG_FILE)
            if okR and type(raw) == "string" then
                local okD, cfg = pcall(HttpService.JSONDecode, HttpService, raw)
                if okD and type(cfg) == "table" and type(cfg.theme) == "string" and Themes[cfg.theme] then
                    return cfg.theme
                end
            end
        end
    end
    return "KuromiVelvet"
end

local function saveThemeKey(k)
    if writefile then
        pcall(writefile, THEME_CFG_FILE, HttpService:JSONEncode({ theme = k }))
        pcall(writefile, THEME_TXT_FILE, tostring(k))
    end
end

function KoYoXUI.CreateWindow(opts)
    opts = opts or {}
    local W = opts.Width or 980
    local H = opts.Height or 612
    local guiName = opts.GuiName or "KoYoX_VelvetUI"
    local brandTitle = opts.Title or "KOYOX HUB"
    local brandSub = opts.Subtitle or "COZY VELVET EDITION"
    local versionText = opts.Version or "v6.0"
    local badgeText = opts.Badge or "VELVET"
    local bubbleTag = opts.BubbleTag or brandTitle
    local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
    local stealthKey = opts.StealthKey or Enum.KeyCode.End
    local showSplash = (opts.Splash ~= false)

    local themeKey = opts.Theme or loadSavedThemeKey()
    if not Themes[themeKey] then themeKey = "KuromiVelvet" end
    local T = {}
    for k, v in pairs(Themes[themeKey]) do T[k] = v end

    local GuiParent
    do
        local okH, h = pcall(function() return gethui and gethui() end)
        if okH and h then
            GuiParent = h
        else
            local okC, cg = pcall(function() return game:GetService("CoreGui") end)
            GuiParent = (okC and cg) or LP:WaitForChild("PlayerGui")
        end
    end
    local prev = GuiParent:FindFirstChild(guiName)
    if prev then pcall(function() prev:Destroy() end) end

    local Gui = new("ScreenGui", {
        Name = guiName, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = opts.DisplayOrder or 999,
        Parent = GuiParent,
    })

    local Conns = {}
    local Alive = true
    local function bind(sig, fn)
        local c = sig:Connect(fn)
        table.insert(Conns, c)
        return c
    end

    local ThemeListeners = {}
    local function onTheme(fn) table.insert(ThemeListeners, fn) end

    local function setZIndexDeep(inst, z)
        if inst:IsA("GuiObject") then inst.ZIndex = z end
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("GuiObject") then d.ZIndex = z end
        end
    end

    -- Ripple effect on buttons
    local function ripple(btn)
        local m = UserInputService:GetMouseLocation()
        local relX = math.clamp((m.X - btn.AbsolutePosition.X) / math.max(1, btn.AbsoluteSize.X), 0, 1)
        local relY = math.clamp((m.Y - btn.AbsolutePosition.Y) / math.max(1, btn.AbsoluteSize.Y), 0, 1)
        btn.ClipsDescendants = true
        local r = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(relX, relY),
            Size = UDim2.fromScale(0, 0), SizeConstraint = Enum.SizeConstraint.RelativeXX,
            BackgroundColor3 = T.Accent, BackgroundTransparency = 0.70, ZIndex = btn.ZIndex + 1, Parent = btn,
        }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
        tween(r, 0.55, { Size = UDim2.fromScale(2.4, 2.4), BackgroundTransparency = 1 }).Completed:Connect(function()
            if r and r.Parent then r:Destroy() end
        end)
    end

    local function iconButton(parent, name, size, pos, color, bg, iconScale)
        local b = new("TextButton", {
            Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(size, size),
            Position = pos, BackgroundColor3 = bg or T.White, BackgroundTransparency = bg and 0 or 1,
            Parent = parent,
        }, { corner(bg and 7 or 9) })
        local sc = new("UIScale", { Parent = b })
        local ic = drawIcon(name, b, math.floor(size * (iconScale or 0.56)), color or T.Text)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
        ic.Position = UDim2.fromScale(0.5, 0.5)
        b.MouseEnter:Connect(function() tween(b, 0.18, { BackgroundTransparency = bg and 0.20 or 0.88 }) end)
        b.MouseLeave:Connect(function()
            tween(b, 0.18, { BackgroundTransparency = bg and 0 or 1 })
            tween(sc, 0.20, { Scale = 1 })
        end)
        b.MouseButton1Down:Connect(function() tween(sc, 0.10, { Scale = 0.86 }) end)
        b.MouseButton1Up:Connect(function() tween(sc, 0.30, { Scale = 1 }, Enum.EasingStyle.Back) end)
        return b, ic
    end

    -- Soft Cozy Notifications (Bottom-Right)
    local ToastHolder = new("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(296, 380), BackgroundTransparency = 1, Parent = Gui,
    }, { new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

    local stealthHidden = false
    local function notify(title, msg, col)
        if stealthHidden or not Alive then return end
        col = col or T.Accent
        local holder = new("Frame", { Size = UDim2.fromOffset(296, 62), BackgroundTransparency = 1, Parent = ToastHolder })
        local f = new("Frame", {
            Position = UDim2.fromOffset(320, 0), Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = T.Card, Parent = holder,
        }, { corner(12), stroke(col, 1.3, 0.35) })
        new("Frame", {
            Position = UDim2.fromOffset(8, 12), Size = UDim2.new(0, 3, 1, -24),
            BackgroundColor3 = col, BorderSizePixel = 0, Parent = f,
        }, { corner(2) })
        mkLabel(f, title, 13, T.Text, Bold, { Position = UDim2.fromOffset(18, 9), Size = UDim2.new(1, -26, 0, 18) })
        mkLabel(f, msg, 11, T.Sub, Regular, { Position = UDim2.fromOffset(18, 30), Size = UDim2.new(1, -26, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
        local prog = new("Frame", {
            Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 2),
            BackgroundColor3 = col, BorderSizePixel = 0, Parent = f,
        })
        tween(f, 0.42, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
        tween(prog, 2.8, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
        task.delay(2.85, function()
            if f and f.Parent then
                tween(f, 0.30, { Position = UDim2.fromOffset(320, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Wait()
            end
            if holder and holder.Parent then holder:Destroy() end
        end)
    end

    -- ====================================================================
    -- Main Glass Frame
    -- ====================================================================
    local SIDE_W = 196
    local CONTENT_X = SIDE_W + 24
    local CONTENT_W = W - CONTENT_X - 12
    local CONTENT_H = H - 76

    local Main = new("Frame", {
        Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(W, H), BackgroundColor3 = T.Glass, BackgroundTransparency = 0.22,
        ClipsDescendants = true, Visible = false, Active = true, Parent = Gui,
    }, { corner(24), stroke(T.Accent, 1.6, 0.45) })
    local MainStroke = Main:FindFirstChildOfClass("UIStroke")
    local MainScale = new("UIScale", { Scale = 0, Parent = Main })

    local userScale = 1
    local maximized = false
    local function fitScale()
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        if maximized then return math.min(vp.X * 0.96 / W, vp.Y * 0.96 / H) end
        return math.min(1, vp.X * 0.92 / W, vp.Y * 0.92 / H) * userScale
    end

    -- ========== SIDEBAR ==========
    local Sidebar = new("Frame", {
        Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(SIDE_W, H - 24),
        BackgroundTransparency = 1, Parent = Main,
    })

    local LogoCard = new("Frame", {
        Size = UDim2.fromOffset(SIDE_W, 96), BackgroundColor3 = T.Side, Parent = Sidebar,
    }, { corner(16), stroke(T.Accent, 1, 0.72) })
    local LogoCardStroke = LogoCard:FindFirstChildOfClass("UIStroke")

    local logoUri = getKoYoXLogoUri()
    local LogoSubLbl, LogoFallbackIcon
    if logoUri then
        new("ImageLabel", {
            Position = UDim2.fromOffset(12, 24), Size = UDim2.fromOffset(52, 48),
            BackgroundTransparency = 1, Image = logoUri, ScaleType = Enum.ScaleType.Fit, Parent = LogoCard,
        })
        mkLabel(LogoCard, brandTitle, 15, T.Text, Black, { Position = UDim2.fromOffset(70, 28), Size = UDim2.fromOffset(120, 20) })
        LogoSubLbl = mkLabel(LogoCard, brandSub, 9, T.Accent2, Bold, { Position = UDim2.fromOffset(70, 50), Size = UDim2.fromOffset(120, 14) })
    else
        LogoFallbackIcon = drawIcon("sparkle", LogoCard, 36, T.Accent2, UDim2.fromOffset(16, 30))
        mkLabel(LogoCard, brandTitle, 15, T.Text, Black, { Position = UDim2.fromOffset(62, 28), Size = UDim2.fromOffset(128, 20) })
        LogoSubLbl = mkLabel(LogoCard, brandSub, 9, T.Accent2, Bold, { Position = UDim2.fromOffset(62, 50), Size = UDim2.fromOffset(128, 14) })
    end

    local NavH = H - 24 - 96 - 8 - 58 - 8 - 46 - 8
    local NavCard = new("Frame", {
        Position = UDim2.fromOffset(0, 104), Size = UDim2.fromOffset(SIDE_W, NavH),
        BackgroundColor3 = T.White, Parent = Sidebar,
    }, { corner(16), stroke(T.White, 1, 0.85), gradient(T.Nav1, T.Nav2, 90) })
    local NavGrad = NavCard:FindFirstChildOfClass("UIGradient")

    local NavList = new("ScrollingFrame", {
        Position = UDim2.fromOffset(6, 8), Size = UDim2.new(1, -12, 1, -16),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = NavCard,
    }, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

    local ProfileY = 104 + NavH + 8
    local Profile = new("Frame", {
        Position = UDim2.fromOffset(0, ProfileY), Size = UDim2.fromOffset(SIDE_W, 58),
        BackgroundColor3 = T.Side, Parent = Sidebar,
    }, { corner(14), stroke(T.Accent2, 1, 0.72) })
    local ProfileStroke = Profile:FindFirstChildOfClass("UIStroke")
    local ProfileAvatar = new("ImageLabel", {
        Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(40, 40),
        BackgroundColor3 = T.Dark, Parent = Profile,
    }, { corner(20) })
    local OnlineDot = new("Frame", {
        Position = UDim2.fromOffset(40, 39), Size = UDim2.fromOffset(10, 10),
        BackgroundColor3 = T.Mint, Parent = Profile,
    }, { corner(5), stroke(T.Side, 2) })
    local OnlineDotStroke = OnlineDot:FindFirstChildOfClass("UIStroke")
    mkLabel(Profile, LP.DisplayName, 13, T.Text, Bold, { Position = UDim2.fromOffset(58, 11), Size = UDim2.fromOffset(128, 18), TextTruncate = Enum.TextTruncate.AtEnd })
    mkLabel(Profile, "@" .. LP.Name, 11, T.Dim, Regular, { Position = UDim2.fromOffset(58, 30), Size = UDim2.fromOffset(128, 16), TextTruncate = Enum.TextTruncate.AtEnd })

    local BottomBar = new("Frame", {
        Position = UDim2.fromOffset(0, ProfileY + 66), Size = UDim2.fromOffset(SIDE_W, 46),
        BackgroundColor3 = T.Side, Parent = Sidebar,
    }, { corner(14), stroke(T.White, 1, 0.85) })
    local bMusic, bMusicIc = iconButton(BottomBar, "music", 34, UDim2.fromOffset(16, 6), T.Accent2)
    local bAI, bAIIc       = iconButton(BottomBar, "sparkle", 34, UDim2.fromOffset(81, 6), T.Accent)
    local bCloud, bCloudIc = iconButton(BottomBar, "cloud", 34, UDim2.fromOffset(146, 6), T.Mint)
    local bHeartDummy = new("TextButton", { Visible = false, Text = "", Parent = BottomBar })

    -- ========== CONTENT PANEL ==========
    local Content = new("Frame", {
        Position = UDim2.fromOffset(CONTENT_X, 12), Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
        BackgroundColor3 = T.White, Parent = Main,
    }, { corner(16), gradient(T.Panel1, T.Panel2, 95) })
    local ContentGrad = Content:FindFirstChildOfClass("UIGradient")
    local BorderStroke = new("UIStroke", {
        Thickness = 2.2, Color = T.White, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = Content,
    })
    local BorderGrad = new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, T.Border1),
            ColorSequenceKeypoint.new(0.5, T.Border2),
            ColorSequenceKeypoint.new(1, T.Border1),
        }),
        Parent = BorderStroke,
    })

    -- Top Header Bar inside Content (Responsive Title Row -> Zero Overlap at W=900 or W=980!)
    local TopBar = new("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundTransparency = 1, Parent = Content })
    new("Frame", {
        Position = UDim2.fromOffset(0, 68), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = T.White, BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = Content,
    })
    local tSidebar = iconButton(TopBar, "sidebar", 34, UDim2.fromOffset(14, 17), T.Text)
    local tPrev    = iconButton(TopBar, "chevLeft", 30, UDim2.fromOffset(54, 19), T.Text)
    local tNext    = iconButton(TopBar, "chevRight", 30, UDim2.fromOffset(84, 19), T.Sub)

    local TitleRow = new("Frame", {
        Position = UDim2.fromOffset(124, 10), Size = UDim2.new(1, -338, 0, 26),
        BackgroundTransparency = 1, ClipsDescendants = true, Parent = TopBar,
    }, {
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    })
    local TitleLbl = mkLabel(TitleRow, brandTitle, 18, T.Text, Black, {
        LayoutOrder = 1, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X,
    })
    local VerPill = new("TextLabel", {
        LayoutOrder = 2, Size = UDim2.fromOffset(50, 22),
        BackgroundColor3 = T.Dark, BackgroundTransparency = 0.2, Text = versionText, TextSize = 11, Font = Medium,
        TextColor3 = T.Sub, Parent = TitleRow,
    }, { corner(11), stroke(T.Accent, 1, 0.55) })
    local VerPillStroke = VerPill:FindFirstChildOfClass("UIStroke")
    local BadgePill = new("TextLabel", {
        LayoutOrder = 3, Size = UDim2.fromOffset(62, 22),
        BackgroundColor3 = T.Accent2, Text = badgeText, TextSize = 10, Font = Black, TextColor3 = T.Card,
        Parent = TitleRow,
    }, { corner(11) })

    local SubLbl = mkLabel(TopBar, "Welcome to KoYoX Velvet Hub", 12, T.Sub, Regular, {
        Position = UDim2.fromOffset(124, 39), Size = UDim2.new(1, -338, 0, 16),
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local Toolbar = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(192, 42), BackgroundTransparency = 1, Parent = TopBar,
    }, { corner(11), stroke(T.White, 1.1, 0.65) })
    local tools = {}
    local toolIcons = {}
    for i, n in ipairs({ "palette", "gear", "minimize", "maximize", "close" }) do
        local col = (n == "close") and T.Rose or T.Text
        local btn, ic = iconButton(Toolbar, n, 32, UDim2.fromOffset(6 + (i - 1) * 36, 5), col)
        tools[n] = btn
        toolIcons[n] = ic
    end
    tools.compress = tools.minimize
    tools.expand = tools.maximize

    -- Tab Bar (Horizontally Scrollable Sliding Pill — supports 12+ tabs smoothly!)
    local TabBar = new("ScrollingFrame", {
        Position = UDim2.fromOffset(10, 76), Size = UDim2.new(1, -20, 0, 38),
        BackgroundColor3 = T.Dark, BackgroundTransparency = 0.32, BorderSizePixel = 0,
        ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent,
        ScrollingDirection = Enum.ScrollingDirection.X,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.None,
        ClipsDescendants = true, Parent = Content,
    }, { corner(11) })
    local TabPill = new("Frame", {
        Position = UDim2.fromOffset(5, 4), Size = UDim2.fromOffset(104, 30),
        BackgroundColor3 = T.Card, Parent = TabBar,
    }, { corner(14), stroke(T.Accent, 1.1, 0.45) })
    local TabPillStroke = TabPill:FindFirstChildOfClass("UIStroke")

    local PagesHolder = new("Frame", {
        Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, 0, 1, -124),
        BackgroundTransparency = 1, ClipsDescendants = true, Parent = Content,
    })

    -- Bottom Status Bar (Proportional Layout -> Zero Overlap at W=900 or W=980!)
    local StatusBar = new("Frame", {
        Position = UDim2.fromOffset(CONTENT_X, H - 56), Size = UDim2.fromOffset(CONTENT_W, 44),
        BackgroundColor3 = T.Bar, Parent = Main,
    }, { corner(12), stroke(T.White, 1, 0.85) })
    local sMinBtn, sMinIc = iconButton(StatusBar, "minimize", 28, UDim2.fromOffset(10, 8), T.Accent2, nil, 0.62)
    local StatusHeart = drawIcon("heart", StatusBar, 18, T.Accent2, UDim2.fromOffset(42, 13))
    local MemLbl   = mkLabel(StatusBar, "Memory: -- MB", 12, T.Text, Medium, { Position = UDim2.new(0, 68, 0, 13), Size = UDim2.new(0.24, 0, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
    local APingLbl = mkLabel(StatusBar, "Avg Ping: -- ms", 12, T.Text, Medium, { Position = UDim2.new(0.35, 0, 0, 13), Size = UDim2.new(0.24, 0, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
    local FpsLbl   = mkLabel(StatusBar, "FPS: --", 12, T.Mint, Bold, { Position = UDim2.new(0.61, 0, 0, 13), Size = UDim2.new(0.16, 0, 0, 18) })
    local RegLbl   = mkLabel(StatusBar, "Region: --", 12, T.Sub, Medium, {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 13),
        Size = UDim2.new(0.21, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
    })

    -- Cute corner pink accents
    local CornerMark1 = new("Frame", {
        Position = UDim2.new(1, -9, 1, -26), Size = UDim2.fromOffset(3, 18),
        BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = Content,
    }, { corner(2) })
    local CornerMark2 = new("Frame", {
        Position = UDim2.new(1, -26, 1, -9), Size = UDim2.fromOffset(20, 3),
        BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = Content,
    }, { corner(2) })

    -- Sidebar Collapse Handle
    local Handle = new("TextButton", {
        Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(SIDE_W + 6, math.floor(H * 0.5) - 42),
        Size = UDim2.fromOffset(22, 84), BackgroundColor3 = T.Side, Parent = Main,
    }, { corner(11), stroke(T.Accent, 1.3, 0.45) })
    local HandleStroke = Handle:FindFirstChildOfClass("UIStroke")
    local HandleIcon = drawIcon("chevLeft", Handle, 13, T.Accent2, UDim2.fromOffset(4, 14))
    local HandleDots = {}
    for i = 0, 2 do
        HandleDots[i + 1] = new("Frame", {
            Position = UDim2.fromOffset(9, 44 + i * 7), Size = UDim2.fromOffset(4, 4),
            BackgroundColor3 = T.Accent, Parent = Handle,
        }, { corner(2) })
    end

    -- Draggable Helper
    local function makeDraggable(handleObj, targetObj)
        local dragging, startPos, startInput
        handleObj.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging, startInput, startPos = true, input.Position, targetObj.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging = false end
                end)
            end
        end)
        bind(UserInputService.InputChanged, function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - startInput
                tween(targetObj, 0.10, {
                    Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y),
                }, Enum.EasingStyle.Sine)
            end
        end)
    end
    makeDraggable(TopBar, Main)
    makeDraggable(LogoCard, Main)

    -- Draggable Circular Restore Bubble (Drag vs Click Separated + Mini Label Tag!)
    local Restore = new("TextButton", {
        Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 52, 0.5, 0), Size = UDim2.fromOffset(56, 56),
        BackgroundColor3 = T.Side, Visible = false, Parent = Gui,
    }, { corner(28), stroke(T.Accent2, 2, 0.15) })
    local RestoreStroke = Restore:FindFirstChildOfClass("UIStroke")
    local RestoreScale = new("UIScale", { Scale = 0, Parent = Restore })
    local RestoreFallbackIcon
    if logoUri then
        new("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.44, 0),
            Size = UDim2.fromOffset(38, 30), BackgroundTransparency = 1, Image = logoUri,
            ScaleType = Enum.ScaleType.Fit, Parent = Restore,
        })
    else
        RestoreFallbackIcon = drawIcon("sparkle", Restore, 24, T.Accent2)
        RestoreFallbackIcon.AnchorPoint = Vector2.new(0.5, 0.5); RestoreFallbackIcon.Position = UDim2.new(0.5, 0, 0.44, 0)
    end
    local RestoreTag = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6),
        Size = UDim2.fromOffset(60, 15), BackgroundColor3 = T.Card,
        Font = Black, TextSize = 8, TextColor3 = T.Accent2,
        Text = string.upper(tostring(bubbleTag):sub(1, 8)), TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = Restore,
    }, { corner(7), stroke(T.Accent2, 1, 0.35) })
    local RestoreTagStroke = RestoreTag:FindFirstChildOfClass("UIStroke")

    local restoreDragging, restoreMoved, restoreStartPos, restoreStartInput = false, false, nil, nil
    Restore.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            restoreDragging = true
            restoreMoved = false
            restoreStartInput = input.Position
            restoreStartPos = Restore.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then restoreDragging = false end
            end)
        end
    end)
    bind(UserInputService.InputChanged, function(input)
        if restoreDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - restoreStartInput
            if d.Magnitude > 8 then restoreMoved = true end
            tween(Restore, 0.08, {
                Position = UDim2.new(restoreStartPos.X.Scale, restoreStartPos.X.Offset + d.X, restoreStartPos.Y.Scale, restoreStartPos.Y.Offset + d.Y),
            }, Enum.EasingStyle.Sine)
        end
    end)

    -- Tabs & Navigation Management
    local Pages = {}
    local TabButtons = {}
    local TabSubs = {}
    local NavByTab = {}
    local currentTab = 0
    local activeNav = nil
    local activeDropdownClose = nil

    local function setNav(item)
        if activeNav == item then return end
        if activeNav then
            tween(activeNav.btn, 0.22, { BackgroundTransparency = 1 })
            tween(activeNav.bar, 0.22, { Size = UDim2.fromOffset(3, 0) })
            tween(activeNav.text, 0.22, { TextColor3 = T.Sub })
            tweenIcon(activeNav.icon, 0.22, T.Sub)
        end
        activeNav = item
        if item then
            tween(item.btn, 0.22, { BackgroundTransparency = 0.12, BackgroundColor3 = T.Dark })
            tween(item.bar, 0.36, { Size = UDim2.fromOffset(3, 24), BackgroundColor3 = T.Accent2 }, Enum.EasingStyle.Back)
            tween(item.text, 0.22, { TextColor3 = T.Text })
            tweenIcon(item.icon, 0.22, T.Accent2)
        end
    end

    local function switchTab(idx)
        if #Pages == 0 then return end
        idx = math.clamp(idx, 1, #Pages)
        if idx == currentTab then return end
        if activeDropdownClose then activeDropdownClose() end
        local dir = (idx > currentTab) and 1 or -1
        for j, p in ipairs(Pages) do if j ~= idx then p.Visible = false end end
        Pages[idx].Position = UDim2.fromOffset(36 * dir, 0)
        Pages[idx].Visible = true
        tween(Pages[idx], 0.40, { Position = UDim2.fromOffset(0, 0) })
        currentTab = idx
        local tb = TabButtons[idx]
        if tb then
            tween(TabPill, 0.40, {
                Position = UDim2.fromOffset(tb.Position.X.Offset, 4),
                Size = UDim2.fromOffset(tb.Size.X.Offset, 30),
            }, Enum.EasingStyle.Quint)
        end
        for j, b in ipairs(TabButtons) do
            tween(b, 0.22, { TextColor3 = (j == idx) and T.Text or T.Sub })
        end
        if NavByTab[idx] and (not activeNav or activeNav.tabIndex ~= idx) then
            setNav(NavByTab[idx])
        end
        SubLbl.Text = TabSubs[idx] or ""
        SubLbl.TextTransparency = 1
        tween(SubLbl, 0.35, { TextTransparency = 0 })
    end

    -- Sidebar Collapse
    local collapsed = false
    local FloatingAIFrame = nil
    local function toggleSidebar()
        collapsed = not collapsed
        local shift = SIDE_W + 10
        local off = collapsed and -shift or 0
        local ti = 0.48
        tween(Sidebar, ti, { Position = UDim2.fromOffset(12 + off, 12) })
        tween(Content, ti, { Position = UDim2.fromOffset(CONTENT_X + off, 12) })
        tween(StatusBar, ti, { Position = UDim2.fromOffset(CONTENT_X + off, H - 56) })
        tween(Handle, ti, { Position = UDim2.fromOffset(collapsed and 2 or (SIDE_W + 6), math.floor(H * 0.5) - 42) })
        tween(HandleIcon, ti, { Rotation = collapsed and 180 or 0 })
        if FloatingAIFrame then
            tween(FloatingAIFrame, ti, {
                Position = UDim2.fromOffset(FloatingAIFrame.Position.X.Offset + (collapsed and -shift or shift), FloatingAIFrame.Position.Y.Offset),
            })
        end
        tween(Main, ti, { Size = UDim2.fromOffset(W + off, H) })
    end
    Handle.MouseButton1Click:Connect(toggleSidebar)
    tSidebar.MouseButton1Click:Connect(toggleSidebar)
    tPrev.MouseButton1Click:Connect(function() switchTab(currentTab - 1) end)
    tNext.MouseButton1Click:Connect(function() switchTab(currentTab + 1) end)

    -- Visibility & Destroy
    local visible, visBusy = true, false
    local function setVisible(v)
        if visBusy or v == visible or stealthHidden then return end
        visBusy, visible = true, v
        if v then
            tween(RestoreScale, 0.22, { Scale = 0 }).Completed:Connect(function() Restore.Visible = false end)
            Main.Visible = true
            tween(MainScale, 0.48, { Scale = fitScale() }, Enum.EasingStyle.Back).Completed:Wait()
        else
            tween(MainScale, 0.30, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
            Main.Visible = false
            Restore.Visible = true
            tween(RestoreScale, 0.36, { Scale = 1 }, Enum.EasingStyle.Back)
        end
        visBusy = false
    end

    local StealthHooks = {}
    local DestroyHooks = {}

    local function destroyWindow(instant)
        if not Alive then return end
        Alive = false
        for _, fn in ipairs(DestroyHooks) do pcall(fn) end
        local function clean()
            for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
            table.clear(Conns)
            if Gui and Gui.Parent then pcall(function() Gui:Destroy() end) end
        end
        if instant then clean(); return end
        tween(MainScale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        tween(RestoreScale, 0.18, { Scale = 0 })
        task.delay(0.24, clean)
    end

    Restore.MouseButton1Click:Connect(function()
        if not restoreMoved then setVisible(true) end
    end)
    tools.minimize.MouseButton1Click:Connect(function() setVisible(false) end)
    sMinBtn.MouseButton1Click:Connect(function() setVisible(false) end)
    tools.close.MouseButton1Click:Connect(function() destroyWindow(false) end)
    tools.maximize.MouseButton1Click:Connect(function()
        maximized = not maximized
        if toolIcons.maximize and toolIcons.maximize.Parent then
            toolIcons.maximize:Destroy()
        end
        local newIc = drawIcon(maximized and "restore" or "maximize", tools.maximize, math.floor(32 * 0.56), T.Text)
        newIc.AnchorPoint = Vector2.new(0.5, 0.5)
        newIc.Position = UDim2.fromScale(0.5, 0.5)
        toolIcons.maximize = newIc
        tween(Main, 0.45, { Position = UDim2.fromScale(0.5, 0.5) })
        tween(MainScale, 0.45, { Scale = fitScale() }, Enum.EasingStyle.Quint)
    end)

    bind(UserInputService.InputBegan, function(inp, gp)
        if gp or not Alive then return end
        if inp.KeyCode == toggleKey then
            if stealthHidden then return end
            setVisible(not visible)
        elseif inp.KeyCode == stealthKey then
            stealthHidden = not stealthHidden
            if stealthHidden then
                Main.Visible = false
                Restore.Visible = false
                ToastHolder.Visible = false
            else
                ToastHolder.Visible = true
                if visible then
                    Main.Visible = true
                    MainScale.Scale = fitScale()
                else
                    Restore.Visible = true
                    RestoreScale.Scale = 1
                end
            end
            for _, fn in ipairs(StealthHooks) do pcall(fn, stealthHidden) end
        end
    end)

    -- Live Theme Switcher
    local rainbowBorder = false
    local borderSpeed = 80
    local defaultBorderSeq = BorderGrad.Color

    local function applyTheme(key)
        local src = Themes[key]
        if not src then return end
        themeKey = key
        for k, v in pairs(src) do T[k] = v end
        saveThemeKey(key)

        tween(Main, 0.35, { BackgroundColor3 = T.Glass })
        if MainStroke then tween(MainStroke, 0.35, { Color = T.Accent }) end
        tween(LogoCard, 0.35, { BackgroundColor3 = T.Side })
        if LogoCardStroke then tween(LogoCardStroke, 0.35, { Color = T.Accent }) end
        tween(Profile, 0.35, { BackgroundColor3 = T.Side })
        if ProfileStroke then tween(ProfileStroke, 0.35, { Color = T.Accent2 }) end
        tween(ProfileAvatar, 0.35, { BackgroundColor3 = T.Dark })
        if OnlineDotStroke then tween(OnlineDotStroke, 0.35, { Color = T.Side }) end
        if LogoSubLbl then tween(LogoSubLbl, 0.35, { TextColor3 = T.Accent2 }) end
        if LogoFallbackIcon then tweenIcon(LogoFallbackIcon, 0.35, T.Accent2) end
        if RestoreFallbackIcon then tweenIcon(RestoreFallbackIcon, 0.35, T.Accent2) end
        tween(BottomBar, 0.35, { BackgroundColor3 = T.Side })
        tweenIcon(bMusicIc, 0.35, T.Accent2)
        tweenIcon(bAIIc, 0.35, T.Accent)
        tweenIcon(bCloudIc, 0.35, T.Mint)
        tween(StatusBar, 0.35, { BackgroundColor3 = T.Bar })
        tweenIcon(sMinIc, 0.35, T.Accent2)
        tweenIcon(StatusHeart, 0.35, T.Accent2)
        tween(Handle, 0.35, { BackgroundColor3 = T.Side })
        if HandleStroke then tween(HandleStroke, 0.35, { Color = T.Accent }) end
        tweenIcon(HandleIcon, 0.35, T.Accent2)
        for _, d in ipairs(HandleDots) do tween(d, 0.35, { BackgroundColor3 = T.Accent }) end
        tween(Restore, 0.35, { BackgroundColor3 = T.Side })
        if RestoreStroke then tween(RestoreStroke, 0.35, { Color = T.Accent2 }) end
        tween(RestoreTag, 0.35, { BackgroundColor3 = T.Card, TextColor3 = T.Accent2 })
        if RestoreTagStroke then tween(RestoreTagStroke, 0.35, { Color = T.Accent2 }) end
        tween(BadgePill, 0.35, { BackgroundColor3 = T.Accent2, TextColor3 = T.Card })
        tween(VerPill, 0.35, { BackgroundColor3 = T.Dark, TextColor3 = T.Sub })
        if VerPillStroke then tween(VerPillStroke, 0.35, { Color = T.Accent }) end
        tween(TitleLbl, 0.35, { TextColor3 = T.Text })
        tween(TabBar, 0.35, { BackgroundColor3 = T.Dark })
        tween(TabPill, 0.35, { BackgroundColor3 = T.Card })
        if TabPillStroke then tween(TabPillStroke, 0.35, { Color = T.Accent }) end
        for j, b in ipairs(TabButtons) do
            tween(b, 0.25, { TextColor3 = (j == currentTab) and T.Text or T.Sub })
        end
        if activeNav then
            tween(activeNav.btn, 0.25, { BackgroundColor3 = T.Dark })
            tween(activeNav.bar, 0.25, { BackgroundColor3 = T.Accent2 })
            tweenIcon(activeNav.icon, 0.25, T.Accent2)
        end
        NavList.ScrollBarImageColor3 = T.Accent
        tween(CornerMark1, 0.35, { BackgroundColor3 = T.Accent2 })
        tween(CornerMark2, 0.35, { BackgroundColor3 = T.Accent2 })

        if NavGrad then NavGrad.Color = ColorSequence.new(T.Nav1, T.Nav2) end
        if ContentGrad then ContentGrad.Color = ColorSequence.new(T.Panel1, T.Panel2) end
        defaultBorderSeq = ColorSequence.new({
            ColorSequenceKeypoint.new(0, T.Border1),
            ColorSequenceKeypoint.new(0.5, T.Border2),
            ColorSequenceKeypoint.new(1, T.Border1),
        })
        if not rainbowBorder then BorderGrad.Color = defaultBorderSeq end

        for _, fn in ipairs(ThemeListeners) do pcall(fn, T) end
    end

    -- Live Telemetry Loop (FPS, Ping, Memory, Region, Animated Border)
    local fpsNow, pingNow = 60, 0
    local pingHist = {}
    local country = "--"
    local frames, lastT = 0, os.clock()

    bind(RunService.RenderStepped, function(dt)
        if not Alive then return end
        frames = frames + 1
        local now = os.clock()
        if now - lastT >= 1 then
            fpsNow = frames / (now - lastT)
            frames = 0
            lastT = now
        end
        if Main.Visible then
            BorderGrad.Rotation = (BorderGrad.Rotation + dt * borderSpeed) % 360
            if rainbowBorder then
                local h = (now * 0.14) % 1
                BorderGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromHSV(h, 0.45, 1)),
                    ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.33) % 1, 0.45, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.66) % 1, 0.45, 1)),
                })
            end
        end
    end)

    local function readPing()
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        if ok and type(v) == "number" and v > 0 then return v end
        local ok2, v2 = pcall(function() return LP:GetNetworkPing() * 2000 end)
        return (ok2 and type(v2) == "number") and v2 or 0
    end

    local AvatarCallbacks = {}
    task.spawn(function()
        local okC, c = pcall(function() return LocalizationService:GetCountryRegionForPlayerAsync(LP) end)
        if okC and c then country = c end
        local okI, img = pcall(function()
            return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if okI and img then
            ProfileAvatar.Image = img
            for _, cb in ipairs(AvatarCallbacks) do pcall(cb, img) end
        end
    end)

    local MetricHooks = {}
    task.spawn(function()
        while Alive and Gui.Parent do
            if not rainbowBorder then BorderGrad.Color = defaultBorderSeq end
            local ping = readPing()
            pingNow = ping
            table.insert(pingHist, ping)
            if #pingHist > 40 then table.remove(pingHist, 1) end
            local sum = 0
            for _, v in ipairs(pingHist) do sum = sum + v end
            local avg = (#pingHist > 0) and (sum / #pingHist) or 0
            local mem = 0
            pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)

            MemLbl.Text = string.format("Memory: %d MB", math.floor(mem))
            APingLbl.Text = string.format("Avg Ping: %d ms", math.floor(avg))
            FpsLbl.Text = string.format("FPS: %.0f", fpsNow)
            RegLbl.Text = "Region: " .. tostring(country)

            for _, fn in ipairs(MetricHooks) do
                pcall(fn, { ping = ping, avgPing = avg, fps = fpsNow, mem = mem, country = country, pingHist = pingHist })
            end
            task.wait(1)
        end
    end)

    -- ====================================================================
    -- Window Public API (Tabs, Sidebar Sections, Widgets, Floating AI)
    -- ====================================================================
    local Win = {
        Gui = Gui,
        Main = Main,
        Content = Content,
        Theme = T,
        Tools = tools,
        BottomButtons = { Music = bMusic, Heart = bHeartDummy, AI = bAI, Cloud = bCloud },
        Notify = notify,
        SwitchTab = switchTab,
        SetVisible = setVisible,
        Destroy = destroyWindow,
        ApplyTheme = applyTheme,
        GetThemeKey = function() return themeKey end,
        SetRainbow = function(v) rainbowBorder = (v == true); if not rainbowBorder then BorderGrad.Color = defaultBorderSeq end end,
        SetBorderSpeed = function(v) borderSpeed = tonumber(v) or 80 end,
        SetScale = function(pct)
            userScale = math.clamp((tonumber(pct) or 100) / 100, 0.7, 1.3)
            if visible and not maximized then MainScale.Scale = fitScale() end
        end,
        ResetPosition = function() tween(Main, 0.45, { Position = UDim2.fromScale(0.5, 0.5) }) end,
        OnMetricTick = function(fn) table.insert(MetricHooks, fn) end,
        OnAvatarReady = function(fn) table.insert(AvatarCallbacks, fn) end,
        OnThemeChanged = onTheme,
        OnStealthChanged = function(fn) table.insert(StealthHooks, fn) end,
        OnDestroy = function(fn) table.insert(DestroyHooks, fn) end,
        IsStealthHidden = function() return stealthHidden end,
        IsAlive = function() return Alive end,
        GetMetrics = function() return { fps = fpsNow, ping = pingNow, country = country } end,
        Bind = bind,
        Ripple = ripple,
        IconButton = iconButton,
    }

    -- Add Sidebar Accordion Section
    local navSecOrder = 0
    function Win:AddNavSection(iconName, title, items)
        navSecOrder = navSecOrder + 2
        local head = new("TextButton", {
            Text = "", AutoButtonColor = false, LayoutOrder = navSecOrder,
            Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = NavList,
        })
        drawIcon(iconName, head, 18, T.Accent, UDim2.fromOffset(12, 11))
        mkLabel(head, title, 13, T.Sub, Bold, { Position = UDim2.fromOffset(40, 10), Size = UDim2.fromOffset(104, 20) })
        local chev = drawIcon("chevDown", head, 13, T.Dim, UDim2.new(1, -26, 0, 14))

        local full = #items * 46 + 4
        local holder = new("Frame", {
            LayoutOrder = navSecOrder + 1, BackgroundTransparency = 1, ClipsDescendants = true,
            Size = UDim2.new(1, 0, 0, full), Parent = NavList,
        }, {
            new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
            new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 2) }),
        })

        local created = {}
        for i, it in ipairs(items) do
            local btn = new("TextButton", {
                Text = "", AutoButtonColor = false, LayoutOrder = i,
                Size = UDim2.new(1, -4, 0, 42), BackgroundColor3 = T.Dark, BackgroundTransparency = 1, Parent = holder,
            }, { corner(9) })
            local bar = new("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0),
                Size = UDim2.fromOffset(3, 0), BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = btn,
            }, { corner(2) })
            local ic = drawIcon(it.icon or "sparkle", btn, 18, T.Sub, UDim2.fromOffset(16, 12))
            local tx = mkLabel(btn, it.label or "Item", 13, T.Sub, Medium, {
                Position = UDim2.fromOffset(44, 11), Size = UDim2.fromOffset(80, 20), TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local star, starIc = iconButton(btn, "star", 24, UDim2.new(1, -30, 0, 9), T.Dim, nil, 0.68)
            local fav = false
            star.MouseButton1Click:Connect(function()
                fav = not fav
                tweenIcon(starIc, 0.22, fav and T.Yellow or T.Dim)
            end)
            local obj = { btn = btn, bar = bar, icon = ic, text = tx, tabIndex = it.tabIndex }
            if it.tabIndex and not NavByTab[it.tabIndex] then
                NavByTab[it.tabIndex] = obj
            end
            btn.MouseEnter:Connect(function() if activeNav ~= obj then tween(btn, 0.18, { BackgroundTransparency = 0.55 }) end end)
            btn.MouseLeave:Connect(function() if activeNav ~= obj then tween(btn, 0.18, { BackgroundTransparency = 1 }) end end)
            btn.MouseButton1Click:Connect(function()
                ripple(btn)
                setNav(obj)
                if it.onClick then it.onClick() end
            end)
            created[i] = obj
            if not activeNav then setNav(obj) end
        end

        onTheme(function()
            for _, obj in ipairs(created) do
                obj.btn.BackgroundColor3 = T.Dark
                obj.bar.BackgroundColor3 = T.Accent2
                if activeNav == obj then tweenIcon(obj.icon, 0.25, T.Accent2) end
            end
        end)

        local open = true
        head.MouseButton1Click:Connect(function()
            open = not open
            tween(holder, 0.35, { Size = UDim2.new(1, 0, 0, open and full or 0) })
            tween(chev, 0.35, { Rotation = open and 0 or -90 })
        end)
        return created
    end

    -- Add Top Tab & Page Container with Full Widget Builders
    function Win:AddTab(name, subtitle)
        local idx = #Pages + 1
        local btnX = 5
        for _, tb in ipairs(TabButtons) do btnX = btnX + tb.Size.X.Offset + 8 end
        local btnW = math.max(88, #name * 9 + 28)

        local b = new("TextButton", {
            Text = name, AutoButtonColor = false, Font = Bold, TextSize = 12,
            TextColor3 = (idx == 1) and T.Text or T.Sub, BackgroundTransparency = 1,
            Position = UDim2.fromOffset(btnX, 4), Size = UDim2.fromOffset(btnW, 30), Parent = TabBar,
        })
        TabButtons[idx] = b
        TabSubs[idx] = subtitle or ""
        TabBar.CanvasSize = UDim2.fromOffset(btnX + btnW + 10, 0)
        if idx == 1 then
            TabPill.Position = UDim2.fromOffset(btnX, 4)
            TabPill.Size = UDim2.fromOffset(btnW, 30)
            SubLbl.Text = TabSubs[1]
            currentTab = 1
        end

        local page = new("Frame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = (idx == 1), Parent = PagesHolder,
        })
        Pages[idx] = page
        b.MouseButton1Click:Connect(function() switchTab(idx) end)

        -- Scrollable List Builder helper inside this Tab
        local scroll = nil
        local order = 0
        local function ensureScroll()
            if scroll then return scroll end
            scroll = new("ScrollingFrame", {
                Size = UDim2.new(1, -6, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
                ScrollBarThickness = 4, ScrollBarImageColor3 = T.Accent,
                CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = page,
            }, {
                new("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
                new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 16) }),
            })
            onTheme(function() scroll.ScrollBarImageColor3 = T.Accent end)
            return scroll
        end

        local PageAPI = { Frame = page, Index = idx, GetScroll = ensureScroll }

        function PageAPI:Section(text)
            local sc = ensureScroll()
            order = order + 1
            local lbl = mkLabel(sc, text, 11, T.Accent, Black, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 18) })
            onTheme(function() tween(lbl, 0.25, { TextColor3 = T.Accent }) end)
            return lbl
        end

        function PageAPI:Toggle(text, default, cb)
            local sc = ensureScroll()
            order = order + 1
            local f = new("Frame", {
                LayoutOrder = order, Size = UDim2.new(1, 0, 0, 48),
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.04, Parent = sc,
            }, { corner(11), stroke(T.White, 1, 0.90) })
            mkLabel(f, text, 13, T.Text, Medium, { Position = UDim2.fromOffset(15, 14), Size = UDim2.new(1, -86, 0, 20) })
            local sw = new("TextButton", {
                Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(44, 24),
                BackgroundColor3 = T.Dark, Parent = f,
            }, { corner(12), stroke(T.White, 1, 0.80) })
            local knob = new("Frame", {
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
                Size = UDim2.fromOffset(18, 18), BackgroundColor3 = T.Sub, Parent = sw,
            }, { corner(9) })
            local state = (default == true)
            local function render(t)
                tween(sw, t, { BackgroundColor3 = state and T.Accent2 or T.Dark })
                tween(knob, t, {
                    Position = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                    BackgroundColor3 = state and T.White or T.Sub,
                }, Enum.EasingStyle.Back)
            end
            render(0.01)
            sw.MouseButton1Click:Connect(function()
                state = not state
                render(0.28)
                if cb then task.spawn(cb, state) end
            end)
            onTheme(function() f.BackgroundColor3 = T.Card; render(0.2) end)
            return { Set = function(v) state = (v == true); render(0.25) end, Get = function() return state end }
        end

        function PageAPI:Slider(text, minV, maxV, defaultV, suffix, cb)
            local sc = ensureScroll()
            order = order + 1
            local f = new("Frame", {
                LayoutOrder = order, Size = UDim2.new(1, 0, 0, 62),
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.04, Parent = sc,
            }, { corner(11), stroke(T.White, 1, 0.90) })
            mkLabel(f, text, 13, T.Text, Medium, { Position = UDim2.fromOffset(15, 10) })
            local valLbl = mkLabel(f, tostring(defaultV) .. (suffix or ""), 12, T.Accent2, Bold, {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 10),
                Size = UDim2.fromOffset(100, 18), TextXAlignment = Enum.TextXAlignment.Right,
            })
            local track = new("TextButton", {
                Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(15, 40),
                Size = UDim2.new(1, -30, 0, 6), BackgroundColor3 = T.Dark, Parent = f,
            }, { corner(3) })
            local rel0 = math.clamp((defaultV - minV) / math.max(1, maxV - minV), 0, 1)
            local fill = new("Frame", {
                Size = UDim2.fromScale(rel0, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0, Parent = track,
            }, { corner(3) })
            local knob = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
                Size = UDim2.fromOffset(15, 15), BackgroundColor3 = T.White, Parent = fill,
            }, { corner(8), stroke(T.Accent2, 2) })
            local knobStroke = knob:FindFirstChildOfClass("UIStroke")
            local dragging = false
            local function setX(px)
                local rel = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
                local v = math.floor(minV + (maxV - minV) * rel + 0.5)
                tween(fill, 0.08, { Size = UDim2.fromScale(rel, 1) })
                valLbl.Text = tostring(v) .. (suffix or "")
                if cb then cb(v) end
            end
            track.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    dragging = true; tween(knob, 0.18, { Size = UDim2.fromOffset(19, 19) }); setX(inp.Position.X)
                end
            end)
            bind(UserInputService.InputChanged, function(inp)
                if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    setX(inp.Position.X)
                end
            end)
            bind(UserInputService.InputEnded, function(inp)
                if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                    dragging = false; tween(knob, 0.18, { Size = UDim2.fromOffset(15, 15) })
                end
            end)
            onTheme(function()
                f.BackgroundColor3 = T.Card
                track.BackgroundColor3 = T.Dark
                fill.BackgroundColor3 = T.Accent
                valLbl.TextColor3 = T.Accent2
                if knobStroke then knobStroke.Color = T.Accent2 end
            end)
        end

        -- Animated Dropdown Component (Never Click-to-Cycle!)
        function PageAPI:Dropdown(text, options, defaultVal, cb)
            local sc = ensureScroll()
            order = order + 1
            local open = false
            local curVal = defaultVal
            local baseH = 48
            local rowH = 30
            local menuH = (#options * rowH) + 8

            local wrap = new("Frame", {
                LayoutOrder = order, Size = UDim2.new(1, 0, 0, baseH),
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.04, ClipsDescendants = true, Parent = sc,
            }, { corner(11), stroke(T.Accent, 1, 0.78) })
            local wStroke = wrap:FindFirstChildOfClass("UIStroke")

            local head = new("TextButton", {
                Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, baseH),
                BackgroundTransparency = 1, Parent = wrap,
            })
            mkLabel(head, text, 13, T.Text, Medium, { Position = UDim2.fromOffset(15, 14), Size = UDim2.new(0.48, 0, 0, 20) })
            local selLbl = mkLabel(head, "", 12, T.Accent2, Bold, {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -36, 0.5, 0),
                Size = UDim2.new(0.45, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local chev = drawIcon("chevDown", head, 14, T.Accent, UDim2.new(1, -26, 0.5, -7))

            local listFrame = new("Frame", {
                Position = UDim2.fromOffset(8, baseH), Size = UDim2.new(1, -16, 0, menuH - 4),
                BackgroundTransparency = 1, Parent = wrap,
            }, { new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

            local optRefs = {}
            local function findLabel(v)
                for _, o in ipairs(options) do
                    local ov = (type(o) == "table") and o.value or o
                    local ol = (type(o) == "table") and o.label or tostring(o)
                    if ov == v then return ol end
                end
                return tostring(v)
            end

            local function syncOpts()
                selLbl.Text = findLabel(curVal)
                for _, it in ipairs(optRefs) do
                    local isSel = (it.v == curVal)
                    it.pill.Visible = isSel
                    it.txt.TextColor3 = isSel and T.Accent2 or T.Sub
                    it.btn.BackgroundTransparency = isSel and 0.20 or 1
                end
            end

            local function closeDd()
                if not open then return end
                open = false
                if activeDropdownClose == closeDd then activeDropdownClose = nil end
                tween(chev, 0.24, { Rotation = 0 })
                tween(wStroke, 0.20, { Transparency = 0.78 })
                tween(wrap, 0.26, { Size = UDim2.new(1, 0, 0, baseH) })
            end

            head.MouseButton1Click:Connect(function()
                if open then closeDd(); return end
                if activeDropdownClose and activeDropdownClose ~= closeDd then activeDropdownClose() end
                open = true
                activeDropdownClose = closeDd
                tween(chev, 0.28, { Rotation = 180 }, Enum.EasingStyle.Back)
                tween(wStroke, 0.22, { Transparency = 0.25 })
                tween(wrap, 0.30, { Size = UDim2.new(1, 0, 0, baseH + menuH) })
            end)

            local function buildOptionButtons(optsList)
                options = (type(optsList) == "table") and optsList or {}
                menuH = math.min(#options * rowH, 240) + 8
                listFrame.Size = UDim2.new(1, -16, 0, menuH - 4)
                for _, ch in ipairs(listFrame:GetChildren()) do
                    if ch:IsA("GuiObject") then ch:Destroy() end
                end
                table.clear(optRefs)
                for i, o in ipairs(options) do
                    local ov = (type(o) == "table") and (o.value or o.Value or o.Title) or o
                    local ol = (type(o) == "table") and (o.label or o.Title or tostring(ov)) or tostring(o)
                    local ob = new("TextButton", {
                        LayoutOrder = i, Text = "", AutoButtonColor = false,
                        Size = UDim2.new(1, 0, 0, rowH - 2), BackgroundColor3 = T.CardHov, BackgroundTransparency = 1, Parent = listFrame,
                    }, { corner(7) })
                    local pill = new("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
                        Size = UDim2.fromOffset(3, 14), BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Visible = false, Parent = ob,
                    }, { corner(2) })
                    local ot = mkLabel(ob, ol, 12, T.Sub, Medium, { Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -20, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
                    ob.MouseEnter:Connect(function() tween(ob, 0.12, { BackgroundTransparency = 0.15 }) end)
                    ob.MouseLeave:Connect(function() tween(ob, 0.14, { BackgroundTransparency = (ov == curVal) and 0.20 or 1 }) end)
                    ob.MouseButton1Click:Connect(function()
                        curVal = ov
                        syncOpts()
                        if cb then task.spawn(cb, ov) end
                        closeDd()
                    end)
                    table.insert(optRefs, { v = ov, btn = ob, txt = ot, pill = pill })
                end
                syncOpts()
                if open then tween(wrap, 0.22, { Size = UDim2.new(1, 0, 0, baseH + menuH) }) end
            end

            buildOptionButtons(options)
            onTheme(function()
                wrap.BackgroundColor3 = T.Card
                if wStroke then wStroke.Color = T.Accent end
                selLbl.TextColor3 = T.Accent2
                tweenIcon(chev, 0.25, T.Accent)
                for _, it in ipairs(optRefs) do
                    it.btn.BackgroundColor3 = T.CardHov
                    it.pill.BackgroundColor3 = T.Accent2
                end
                syncOpts()
            end)
            return {
                Set = function(v) curVal = v; syncOpts() end,
                Get = function() return curVal end,
                Refresh = function(newOpts) buildOptionButtons(newOpts) end,
            }
        end

        function PageAPI:Custom(height, isCard)
            local sc = ensureScroll()
            order = order + 1
            local f = new("Frame", {
                LayoutOrder = order, Size = UDim2.new(1, 0, 0, tonumber(height) or 42),
                BackgroundColor3 = T.Card, BackgroundTransparency = isCard and 0.04 or 1,
                BorderSizePixel = 0, Parent = sc,
            }, isCard and { corner(11), stroke(T.White, 1, 0.90) } or {})
            if isCard then onTheme(function() f.BackgroundColor3 = T.Card end) end
            return f
        end

        function PageAPI:Button(text, iconName, cb, accentCol)
            local sc = ensureScroll()
            order = order + 1
            local b = new("TextButton", {
                LayoutOrder = order, Text = "", AutoButtonColor = false,
                Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.Card, BackgroundTransparency = 0.04, Parent = sc,
            }, { corner(11), stroke(accentCol or T.White, 1, accentCol and 0.55 or 0.90) })
            local ic = drawIcon(iconName or "bolt", b, 18, accentCol or T.Accent2, UDim2.fromOffset(15, 14))
            local lbl = mkLabel(b, text, 13, T.Text, Medium, { Position = UDim2.fromOffset(42, 13), Size = UDim2.new(1, -80, 0, 20) })
            drawIcon("chevRight", b, 14, T.Dim, UDim2.new(1, -28, 0, 16))
            b.MouseEnter:Connect(function() tween(b, 0.18, { BackgroundColor3 = T.CardHov }) end)
            b.MouseLeave:Connect(function() tween(b, 0.18, { BackgroundColor3 = T.Card }) end)
            b.MouseButton1Click:Connect(function() ripple(b); if cb then task.spawn(cb, lbl, b) end end)
            onTheme(function()
                b.BackgroundColor3 = T.Card
                if not accentCol then tweenIcon(ic, 0.25, T.Accent2) end
            end)
            return b, lbl
        end

        function PageAPI:TextInput(text, placeholder, defaultVal, cb)
            local sc = ensureScroll()
            order = order + 1
            local f = new("Frame", {
                LayoutOrder = order, Size = UDim2.new(1, 0, 0, 48),
                BackgroundColor3 = T.Card, BackgroundTransparency = 0.04, Parent = sc,
            }, { corner(11), stroke(T.Accent, 1, 0.78) })
            local fStroke = f:FindFirstChildOfClass("UIStroke")
            mkLabel(f, text, 13, T.Text, Medium, { Position = UDim2.fromOffset(15, 14), Size = UDim2.new(0.38, 0, 0, 20) })
            local tb = new("TextBox", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                Size = UDim2.new(0.56, 0, 0, 30), BackgroundColor3 = T.Dark,
                Text = tostring(defaultVal or ""), PlaceholderText = placeholder or "",
                PlaceholderColor3 = T.Dim, TextColor3 = T.Text, Font = Medium, TextSize = 12,
                ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Parent = f,
            }, { corner(8), stroke(T.Accent2, 1, 0.72), new("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 8) }) })
            local tbStroke = tb:FindFirstChildOfClass("UIStroke")
            tb:GetPropertyChangedSignal("Text"):Connect(function()
                if cb then cb(tb.Text or "") end
            end)
            onTheme(function()
                f.BackgroundColor3 = T.Card
                tb.BackgroundColor3 = T.Dark
                if fStroke then fStroke.Color = T.Accent end
                if tbStroke then tbStroke.Color = T.Accent2 end
            end)
            return tb
        end

        function PageAPI:InfoCard(parent, title, iconName, nLines, posOrX, y, sizeOrW, h)
            local posUDim = (tostring(typeof(posOrX)) == "UDim2") and posOrX or UDim2.fromOffset(posOrX or 0, y or 0)
            local sizeUDim = (tostring(typeof(sizeOrW)) == "UDim2") and sizeOrW or UDim2.fromOffset(sizeOrW or 348, h or 116)
            local f = new("Frame", {
                Position = posUDim, Size = sizeUDim,
                BackgroundColor3 = T.Card, Parent = parent or page,
            }, { corner(13) })
            local st = stroke(T.White, 1, 0.90); st.Parent = f
            local sc = new("UIScale", { Parent = f })
            mkLabel(f, title, 14, T.Text, Bold, { Position = UDim2.fromOffset(15, 12) })
            local cardIc = drawIcon(iconName or "info", f, 20, T.Accent, UDim2.new(1, -34, 0, 12))
            local lines = {}
            for i = 1, nLines do
                lines[i] = mkLabel(f, "...", 12, T.Sub, Regular, {
                    Position = UDim2.fromOffset(15, 39 + (i - 1) * 19), Size = UDim2.new(1, -28, 0, 16),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
            end
            f.MouseEnter:Connect(function()
                tween(sc, 0.28, { Scale = 1.02 }, Enum.EasingStyle.Back)
                tween(st, 0.25, { Transparency = 0.35, Color = T.Accent2 })
            end)
            f.MouseLeave:Connect(function()
                tween(sc, 0.26, { Scale = 1 })
                tween(st, 0.25, { Transparency = 0.90, Color = T.White })
            end)
            onTheme(function() f.BackgroundColor3 = T.Card; tweenIcon(cardIc, 0.25, T.Accent) end)
            return f, lines
        end

        return PageAPI
    end

    -- Attach Floating Collapsible AI Dock inside Main Window
    function Win:CreateFloatingAI(aiOpts)
        aiOpts = aiOpts or {}
        local aiW = 352
        local collapsedH = 40
        local expandedH = 330

        local AI = new("Frame", {
            Position = UDim2.fromOffset(W - aiW - 14, H - collapsedH - 64),
            Size = UDim2.fromOffset(aiW, collapsedH),
            BackgroundColor3 = T.Card, ClipsDescendants = true, ZIndex = 40, Parent = Main,
        }, { corner(12), stroke(T.Accent2, 1.3, 0.35) })
        local AIStroke = AI:FindFirstChildOfClass("UIStroke")
        FloatingAIFrame = AI
        local AIScale = new("UIScale", { Scale = 1, Parent = AI })

        local AIHead = new("Frame", { Size = UDim2.new(1, 0, 0, collapsedH), BackgroundTransparency = 1, ZIndex = 41, Parent = AI })
        local aiHeadClick = new("TextButton", {
            Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
            Size = UDim2.fromOffset(118, collapsedH), ZIndex = 42, Parent = AIHead,
        })
        local aiSparkle = drawIcon("sparkle", AIHead, 18, T.Accent2, UDim2.fromOffset(12, 11))
        setZIndexDeep(aiSparkle, 43)
        mkLabel(AIHead, aiOpts.Title or "KOYOX AI", 13, T.Text, Black, { Position = UDim2.fromOffset(36, 10), Size = UDim2.fromOffset(82, 20), ZIndex = 43 })
        local modeBtn = new("TextButton", {
            Position = UDim2.fromOffset(122, 9), Size = UDim2.fromOffset(118, 22),
            BackgroundColor3 = T.Dark, Font = Bold, TextSize = 10, TextColor3 = T.Accent,
            Text = aiOpts.Sub or "Gemini Live", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 43, Parent = AIHead,
        }, { corner(11), stroke(T.Accent, 1, 0.55) })
        modeBtn.MouseButton1Click:Connect(function()
            if aiOpts.OnModeToggle then
                local newLabel, newCol = aiOpts.OnModeToggle()
                if newLabel then modeBtn.Text = tostring(newLabel) end
                if newCol then
                    tween(modeBtn, 0.20, { TextColor3 = newCol })
                    local ms = modeBtn:FindFirstChildOfClass("UIStroke")
                    if ms then tween(ms, 0.20, { Color = newCol }) end
                end
            end
        end)

        local aiUp, aiUpIc = iconButton(AIHead, "chevUp", 28, UDim2.fromOffset(aiW - 96, 6), T.Text)
        local aiGear, aiGearIc = iconButton(AIHead, "gear", 26, UDim2.fromOffset(aiW - 64, 7), T.Accent, T.Dark)
        local aiClose = iconButton(AIHead, "close", 26, UDim2.fromOffset(aiW - 32, 7), T.White, T.Rose, 0.50)
        setZIndexDeep(aiUp, 43)
        setZIndexDeep(aiGear, 43)
        setZIndexDeep(aiClose, 43)

        -- Chat Scroll + Input anchored to TOP offsets so they NEVER cover AIHead when collapsed!
        local list = new("ScrollingFrame", {
            Position = UDim2.fromOffset(10, 46), Size = UDim2.fromOffset(aiW - 20, expandedH - 98),
            BackgroundColor3 = T.Dark, BackgroundTransparency = 0.35, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, Visible = false,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 41, Parent = AI,
        }, {
            corner(9),
            new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
            new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
        })

        local input = new("TextBox", {
            Position = UDim2.fromOffset(10, expandedH - 44), Size = UDim2.fromOffset(aiW - 60, 34),
            BackgroundColor3 = T.Dark, Text = "", PlaceholderText = aiOpts.Placeholder or "Talk to KoYoX AI...",
            PlaceholderColor3 = T.Dim, TextColor3 = T.Text, Font = Medium, TextSize = 13, Visible = false,
            ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Parent = AI,
        }, { corner(9), stroke(T.Accent, 1, 0.60), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }) })
        local inputStroke = input:FindFirstChildOfClass("UIStroke")

        local send = iconButton(AI, "send", 34, UDim2.fromOffset(aiW - 44, expandedH - 44), T.Card, T.Accent2)
        send.Visible = false
        setZIndexDeep(send, 43)

        local msgN = 0
        local function addMsg(txt, mine)
            msgN = msgN + 1
            local row = new("Frame", {
                LayoutOrder = msgN, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, ZIndex = 42, Parent = list,
            })
            local bub = new("TextLabel", {
                AnchorPoint = Vector2.new(mine and 1 or 0, 0),
                Position = UDim2.new(mine and 1 or 0, mine and -2 or 0, 0, 0),
                Size = UDim2.new(0.86, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = mine and T.Accent or T.Side, Text = tostring(txt),
                TextWrapped = true, LineHeight = 1.15, TextColor3 = mine and T.Card or T.Text, Font = Medium, TextSize = 13,
                TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1, BackgroundTransparency = 1,
                ZIndex = 43, Parent = row,
            }, {
                corner(10),
                new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }),
            })
            tween(bub, 0.30, { TextTransparency = 0, BackgroundTransparency = 0 })
            task.defer(function() list.CanvasPosition = Vector2.new(0, 1e6) end)
            return bub
        end

        local function submit()
            local q = (input.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
            if q == "" then return end
            input.Text = ""
            addMsg(q, true)
            if aiOpts.OnSend then
                local waitBub = addMsg("Thinking...", false)
                task.spawn(function()
                    local reply = aiOpts.OnSend(q)
                    if waitBub and waitBub.Parent then
                        waitBub.Text = tostring(reply or "Done.")
                        task.defer(function() list.CanvasPosition = Vector2.new(0, 1e6) end)
                    end
                end)
            end
        end
        send.MouseButton1Click:Connect(submit)
        input.FocusLost:Connect(function(enter) if enter then submit() end end)

        local aiOpen = false
        local function toggleOpen()
            aiOpen = not aiOpen
            local targetH = aiOpen and expandedH or collapsedH
            if aiOpen then
                list.Visible = true
                input.Visible = true
                send.Visible = true
            end
            local tr = tween(AI, 0.40, {
                Size = UDim2.fromOffset(aiW, targetH),
                Position = UDim2.fromOffset(AI.Position.X.Offset, H - targetH - 64),
            }, Enum.EasingStyle.Quint)
            tween(aiUpIc, 0.38, { Rotation = aiOpen and 180 or 0 })
            if not aiOpen then
                tr.Completed:Connect(function()
                    if not aiOpen and Alive then
                        list.Visible = false
                        input.Visible = false
                        send.Visible = false
                    end
                end)
            end
        end
        aiUp.MouseButton1Click:Connect(toggleOpen)
        aiHeadClick.MouseButton1Click:Connect(toggleOpen)

        local function setAI(v)
            if v then
                AI.Visible = true
                tween(AIScale, 0.38, { Scale = 1 }, Enum.EasingStyle.Back)
            else
                tween(AIScale, 0.26, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(function()
                    if AIScale.Scale < 0.05 then AI.Visible = false end
                end)
            end
        end
        aiClose.MouseButton1Click:Connect(function() setAI(false) end)
        bAI.MouseButton1Click:Connect(function()
            if not AI.Visible or AIScale.Scale < 0.5 then setAI(true) else toggleOpen() end
        end)
        aiGear.MouseButton1Click:Connect(function()
            if aiOpts.OnGear then aiOpts.OnGear() end
        end)

        onTheme(function()
            AI.BackgroundColor3 = T.Card
            if AIStroke then AIStroke.Color = T.Accent2 end
            tweenIcon(aiSparkle, 0.25, T.Accent2)
            aiGear.BackgroundColor3 = T.Dark
            tweenIcon(aiGearIc, 0.25, T.Accent)
            modeBtn.BackgroundColor3 = T.Dark
            list.BackgroundColor3 = T.Dark
            list.ScrollBarImageColor3 = T.Accent
            input.BackgroundColor3 = T.Dark
            if inputStroke then inputStroke.Color = T.Accent end
            send.BackgroundColor3 = T.Accent2
        end)
        return {
            Frame = AI, AddMessage = addMsg, SetVisible = setAI, ToggleOpen = toggleOpen,
            SetBadge = function(s) modeBtn.Text = tostring(s) end,
        }
    end

    -- ====================================================================
    -- Built-In Kuromi Velvet Music Player (Local MP3/OGG + Roblox Audio IDs)
    -- Click the bottom-left Music note icon in ANY KoYoX UI window!
    -- ====================================================================
    do
        local MUSIC_DIR  = "KoYoX/Music"
        local FAVS_FILE  = "KoYoX/music_favs.json"
        if makefolder and (not isfolder or not isfolder(MUSIC_DIR)) then
            pcall(makefolder, "KoYoX")
            pcall(makefolder, MUSIC_DIR)
        end

        local PRESETS = {
            { name = "Relaxed Lo-Fi Scene",  src = "rbxassetid://1848354536", kind = "ID" },
            { name = "Chill Night Beats",    src = "rbxassetid://1837879082", kind = "ID" },
            { name = "Soft Electronic Vibe", src = "rbxassetid://1841647093", kind = "ID" },
            { name = "Midnight Synth Drive", src = "rbxassetid://1845756489", kind = "ID" },
            { name = "Dreamy Ambient Pad",   src = "rbxassetid://9046862941", kind = "ID" },
        }

        local SavedFavs = {}
        if readfile and isfile and isfile(FAVS_FILE) then
            local okF, rawF = pcall(readfile, FAVS_FILE)
            if okF and type(rawF) == "string" then
                local okD, arr = pcall(HttpService.JSONDecode, HttpService, rawF)
                if okD and type(arr) == "table" then
                    for _, item in ipairs(arr) do
                        if type(item) == "table" and type(item.src) == "string" then
                            table.insert(SavedFavs, { name = tostring(item.name or item.src), src = item.src, kind = "FAV" })
                        end
                    end
                end
            end
        end

        local function saveFavs()
            if writefile then pcall(writefile, FAVS_FILE, HttpService:JSONEncode(SavedFavs)) end
        end

        local MusicSound = Instance.new("Sound")
        MusicSound.Name = "KoYoX_Velvet_MusicPlayer"
        MusicSound.Volume = 0.55
        MusicSound.PlaybackSpeed = 1.0
        MusicSound.Looped = false
        MusicSound.Parent = SoundService

        -- Smart Auto-Mute Map BGM (Mutes map music when KoYoX plays, restores on pause/close!)
        local muteMapBgm = true
        local bgmMuteActive = false
        local MutedMapSounds = {} -- [Sound] = { vol = number, conn = RBXScriptConnection }
        local BGM_KEYS = { "music", "bgm", "song", "soundtrack", "ost", "theme", "lobby", "radio", "ambient", "ambience", "track", "melody", "beat", "chill" }

        local function isMapBgmSound(snd)
            if not snd or not snd:IsA("Sound") or snd == MusicSound or snd.Name == "KoYoX_Velvet_MusicPlayer" then
                return false
            end
            if snd.Looped then return true end
            local okL, len = pcall(function() return snd.TimeLength end)
            if okL and type(len) == "number" and len >= 25 then return true end
            local nm = string.lower(snd.Name)
            local pn = snd.Parent and string.lower(snd.Parent.Name) or ""
            local sgN = snd.SoundGroup and string.lower(snd.SoundGroup.Name) or ""
            for _, kw in ipairs(BGM_KEYS) do
                if nm:find(kw, 1, true) or pn:find(kw, 1, true) or sgN:find(kw, 1, true) then
                    return true
                end
            end
            return false
        end

        local function muteOneMapSound(snd)
            if not bgmMuteActive or MutedMapSounds[snd] or not isMapBgmSound(snd) then return end
            local okV, origVol = pcall(function() return snd.Volume end)
            if not okV or type(origVol) ~= "number" then return end
            local rec = { vol = origVol, conn = nil }
            MutedMapSounds[snd] = rec
            pcall(function() snd.Volume = 0 end)
            rec.conn = snd:GetPropertyChangedSignal("Volume"):Connect(function()
                if not bgmMuteActive or not Alive then return end
                local okC, curV = pcall(function() return snd.Volume end)
                if okC and type(curV) == "number" and curV > 0.001 then
                    rec.vol = curV
                    pcall(function() snd.Volume = 0 end)
                end
            end)
        end

        local function sweepMapBgm()
            if not bgmMuteActive then return end
            local pg = LP:FindFirstChild("PlayerGui")
            local roots = { SoundService, workspace, game:GetService("Lighting"), game:GetService("ReplicatedStorage") }
            if pg then table.insert(roots, pg) end
            for _, root in ipairs(roots) do
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("Sound") then muteOneMapSound(d) end
                end
            end
        end

        local function restoreAllMapBgm()
            bgmMuteActive = false
            for snd, rec in pairs(MutedMapSounds) do
                if rec.conn then pcall(function() rec.conn:Disconnect() end) end
                if snd and snd.Parent then pcall(function() snd.Volume = rec.vol end) end
                MutedMapSounds[snd] = nil
            end
        end

        local function setMapBgmMuted(shouldMute)
            if shouldMute == bgmMuteActive then return end
            if shouldMute then
                bgmMuteActive = true
                pcall(sweepMapBgm)
            else
                restoreAllMapBgm()
            end
        end

        bind(SoundService.DescendantAdded, function(d)
            if bgmMuteActive and d:IsA("Sound") then task.defer(function() muteOneMapSound(d) end) end
        end)
        bind(workspace.DescendantAdded, function(d)
            if bgmMuteActive and d:IsA("Sound") then task.defer(function() muteOneMapSound(d) end) end
        end)

        table.insert(DestroyHooks, function()
            restoreAllMapBgm()
            if MusicSound and MusicSound.Parent then
                pcall(function() MusicSound:Stop(); MusicSound:Destroy() end)
            end
        end)

        local mW, mH = 336, 368
        local MusicWin = new("Frame", {
            Position = UDim2.fromOffset(12, H - mH - 64), Size = UDim2.fromOffset(mW, mH),
            BackgroundColor3 = T.Card, ClipsDescendants = true, Visible = false, Active = true, ZIndex = 48, Parent = Main,
        }, { corner(15), stroke(T.Accent2, 1.5, 0.25) })
        local MusicStroke = MusicWin:FindFirstChildOfClass("UIStroke")
        local MusicScale = new("UIScale", { Scale = 0, Parent = MusicWin })

        local MHead = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = T.Side, ZIndex = 49, Parent = MusicWin })
        local mHeadIcon = drawIcon("music", MHead, 18, T.Accent2, UDim2.fromOffset(12, 11))
        setZIndexDeep(mHeadIcon, 50)
        mkLabel(MHead, "KOYOX MUSIC", 13, T.Text, Black, { Position = UDim2.fromOffset(36, 10), Size = UDim2.fromOffset(132, 20), ZIndex = 50 })

        -- Animated 5-Bar Equalizer in Header
        local eqBars = {}
        for i = 1, 5 do
            local eb = new("Frame", {
                AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(162 + (i - 1) * 6, 28),
                Size = UDim2.fromOffset(3, 5), BackgroundColor3 = (i % 2 == 0) and T.Accent2 or T.Accent,
                BorderSizePixel = 0, ZIndex = 50, Parent = MHead,
            }, { corner(2) })
            eqBars[i] = eb
        end

        local mScanBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0),
            Size = UDim2.fromOffset(52, 22), BackgroundColor3 = T.Dark, Font = Bold, TextSize = 9,
            TextColor3 = T.Mint, Text = "SCAN", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 50, Parent = MHead,
        }, { corner(11), stroke(T.Mint, 1, 0.55) })
        local mClose = iconButton(MHead, "close", 24, UDim2.new(1, -32, 0, 8), T.White, T.Rose, 0.50)
        setZIndexDeep(mClose, 51)

        -- Now Playing Card
        local nowCard = new("Frame", {
            Position = UDim2.fromOffset(10, 48), Size = UDim2.new(1, -20, 0, 88),
            BackgroundColor3 = T.Dark, ZIndex = 49, Parent = MusicWin,
        }, { corner(11), stroke(T.Accent, 1, 0.65) })
        local nowCardStroke = nowCard:FindFirstChildOfClass("UIStroke")
        local trackTitle = mkLabel(nowCard, "Select a track or paste Audio ID", 12, T.Text, Bold, {
            Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -86, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 50,
        })
        local trackTime = mkLabel(nowCard, "00:00 / 00:00", 10, T.Sub, Medium, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(72, 16),
            TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 50,
        })

        -- Seek Progress Bar
        local seekBg = new("TextButton", {
            Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(12, 32),
            Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = T.Side, ZIndex = 50, Parent = nowCard,
        }, { corner(3) })
        local seekFill = new("Frame", {
            Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent2, BorderSizePixel = 0, ZIndex = 51, Parent = seekBg,
        }, { corner(3) })
        seekBg.MouseButton1Click:Connect(function()
            if MusicSound.TimeLength > 0 then
                local m = UserInputService:GetMouseLocation()
                local rel = math.clamp((m.X - seekBg.AbsolutePosition.X) / math.max(1, seekBg.AbsoluteSize.X), 0, 1)
                MusicSound.TimePosition = rel * MusicSound.TimeLength
            end
        end)

        -- Transport Controls: MuteBGM | Prev | Play/Pause | Next | Loop
        local btnMuteBgm = new("TextButton", {
            Position = UDim2.fromOffset(10, 52), Size = UDim2.fromOffset(68, 22),
            BackgroundColor3 = T.Card, Font = Black, TextSize = 8, TextColor3 = T.Mint,
            Text = "BGM: MUTE", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 51, Parent = nowCard,
        }, { corner(11), stroke(T.Mint, 1, 0.45) })
        local btnMuteBgmStroke = btnMuteBgm:FindFirstChildOfClass("UIStroke")
        local btnPrev = iconButton(nowCard, "prevTrack", 30, UDim2.new(0.5, -56, 0, 48), T.Text, T.Card, 0.56)
        local btnPlay, btnPlayIc = iconButton(nowCard, "play", 34, UDim2.new(0.5, -17, 0, 46), T.Card, T.Accent2, 0.52)
        local btnNext = iconButton(nowCard, "nextTrack", 30, UDim2.new(0.5, 26, 0, 48), T.Text, T.Card, 0.56)
        local btnLoop, btnLoopIc = iconButton(nowCard, "repeatIcon", 28, UDim2.new(1, -38, 0, 49), T.Dim, T.Card, 0.56)
        setZIndexDeep(btnPrev, 51); setZIndexDeep(btnPlay, 51); setZIndexDeep(btnNext, 51); setZIndexDeep(btnLoop, 51)

        btnMuteBgm.MouseButton1Click:Connect(function()
            muteMapBgm = not muteMapBgm
            btnMuteBgm.Text = muteMapBgm and "BGM: MUTE" or "BGM: KEEP"
            tween(btnMuteBgm, 0.18, { TextColor3 = muteMapBgm and T.Mint or T.Dim })
            if btnMuteBgmStroke then tween(btnMuteBgmStroke, 0.18, { Color = muteMapBgm and T.Mint or T.Dim }) end
            setMapBgmMuted(muteMapBgm and MusicSound.IsPlaying)
        end)

        -- Volume & Speed Mini Sliders Row
        local volRow = new("Frame", {
            Position = UDim2.fromOffset(10, 142), Size = UDim2.new(1, -20, 0, 38),
            BackgroundColor3 = T.Dark, ZIndex = 49, Parent = MusicWin,
        }, { corner(10) })

        local function mkMiniSlider(xScale, xOff, titleTxt, initRel, fmtFn, onChange)
            local box = new("Frame", {
                Position = UDim2.new(xScale, xOff, 0, 0), Size = UDim2.new(0.5, -6, 1, 0),
                BackgroundTransparency = 1, ZIndex = 50, Parent = volRow,
            })
            mkLabel(box, titleTxt, 9, T.Sub, Bold, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(60, 14), ZIndex = 51 })
            local vLbl = mkLabel(box, fmtFn(initRel), 9, T.Accent2, Bold, {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(52, 14),
                TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 51,
            })
            local trk = new("TextButton", {
                Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(8, 24),
                Size = UDim2.new(1, -16, 0, 5), BackgroundColor3 = T.Side, ZIndex = 51, Parent = box,
            }, { corner(3) })
            local fl = new("Frame", {
                Size = UDim2.fromScale(initRel, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 52, Parent = trk,
            }, { corner(3) })
            local drag = false
            local function upd(px)
                local r = math.clamp((px - trk.AbsolutePosition.X) / math.max(1, trk.AbsoluteSize.X), 0, 1)
                fl.Size = UDim2.fromScale(r, 1)
                vLbl.Text = fmtFn(r)
                onChange(r)
            end
            trk.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then drag = true; upd(inp.Position.X) end
            end)
            bind(UserInputService.InputChanged, function(inp)
                if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then upd(inp.Position.X) end
            end)
            bind(UserInputService.InputEnded, function(inp)
                if drag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then drag = false end
            end)
            return fl, vLbl
        end

        local volFill, volLbl = mkMiniSlider(0, 2, "VOL", 0.55, function(r) return tostring(math.floor(r * 100 + 0.5)) .. "%" end, function(r)
            MusicSound.Volume = r * 1.5
        end)
        local spdFill, spdLbl = mkMiniSlider(0.5, 4, "SPEED", 0.333, function(r) return string.format("%.2fx", 0.75 + r * 0.75) end, function(r)
            MusicSound.PlaybackSpeed = 0.75 + r * 0.75
        end)

        -- Custom Roblox Audio ID Bar
        local idBox = new("TextBox", {
            Position = UDim2.fromOffset(10, 186), Size = UDim2.new(1, -118, 0, 28),
            BackgroundColor3 = T.Dark, Text = "", PlaceholderText = "Paste Audio ID or put MP3 in KoYoX/Music",
            PlaceholderColor3 = T.Dim, TextColor3 = T.Text, Font = Medium, TextSize = 10,
            ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 50, Parent = MusicWin,
        }, { corner(8), stroke(T.Accent, 1, 0.65), new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6) }) })
        local idPlayBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 186), Size = UDim2.fromOffset(48, 28),
            BackgroundColor3 = T.Accent, Font = Black, TextSize = 10, TextColor3 = T.Card, Text = "PLAY",
            AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 50, Parent = MusicWin,
        }, { corner(8) })
        local idSaveBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 186), Size = UDim2.fromOffset(42, 28),
            BackgroundColor3 = T.Side, Font = Black, TextSize = 10, TextColor3 = T.Accent2, Text = "+FAV",
            AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 50, Parent = MusicWin,
        }, { corner(8), stroke(T.Accent2, 1, 0.55) })

        -- Playlist Scroll
        local plScroll = new("ScrollingFrame", {
            Position = UDim2.fromOffset(10, 222), Size = UDim2.new(1, -20, 1, -232),
            BackgroundColor3 = T.Dark, BackgroundTransparency = 0.30, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent,
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 49, Parent = MusicWin,
        }, {
            corner(10),
            new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
            new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
        })

        local Tracks = {}
        local currentIdx = 0
        local isPlaying = false
        local loopOne = false
        local trackRows = {}

        local function setPlayIcon(playing)
            isPlaying = playing
            if btnPlayIc and btnPlayIc.Parent then btnPlayIc:Destroy() end
            btnPlayIc = drawIcon(playing and "pause" or "play", btnPlay, math.floor(34 * 0.52), T.Card)
            btnPlayIc.AnchorPoint = Vector2.new(0.5, 0.5)
            btnPlayIc.Position = UDim2.fromScale(0.5, 0.5)
            setZIndexDeep(btnPlayIc, 52)
        end

        local function highlightActiveRow()
            for idx, r in ipairs(trackRows) do
                local active = (idx == currentIdx)
                r.btn.BackgroundColor3 = active and T.CardHov or T.Side
                r.lbl.TextColor3 = active and T.Accent2 or T.Text
                r.bar.Visible = active
            end
        end

        local function playTrack(idx)
            if #Tracks == 0 then return end
            idx = ((idx - 1) % #Tracks) + 1
            currentIdx = idx
            local tr = Tracks[idx]
            MusicSound:Stop()
            MusicSound.SoundId = tr.src
            MusicSound.TimePosition = 0
            local okP = pcall(function() MusicSound:Play() end)
            trackTitle.Text = tr.name
            setPlayIcon(okP)
            setMapBgmMuted(muteMapBgm and okP)
            highlightActiveRow()
        end

        local function rebuildPlaylist()
            table.clear(Tracks)
            table.clear(trackRows)
            for _, ch in ipairs(plScroll:GetChildren()) do
                if ch:IsA("GuiObject") then ch:Destroy() end
            end

            -- 1. Scan Local MP3 / OGG / WAV files in workspace/KoYoX/Music/
            local assetFn = env and (env.getcustomasset or env.getsynasset)
            if listfiles and type(assetFn) == "function" then
                local okL, files = pcall(listfiles, MUSIC_DIR)
                if okL and type(files) == "table" then
                    table.sort(files)
                    for _, fp in ipairs(files) do
                        local low = string.lower(tostring(fp))
                        if low:sub(-4) == ".mp3" or low:sub(-4) == ".ogg" or low:sub(-4) == ".wav" then
                            local okU, uri = pcall(assetFn, fp)
                            if okU and type(uri) == "string" and uri ~= "" then
                                local base = tostring(fp):match("([^/\\]+)$") or tostring(fp)
                                base = base:gsub("%.%w+$", "")
                                table.insert(Tracks, { name = base, src = uri, kind = "MP3" })
                            end
                        end
                    end
                end
            end

            -- 2. Saved Favorites
            for _, fv in ipairs(SavedFavs) do table.insert(Tracks, fv) end
            -- 3. Built-in Chill Presets
            for _, pr in ipairs(PRESETS) do table.insert(Tracks, pr) end

            for i, tr in ipairs(Tracks) do
                local rb = new("TextButton", {
                    LayoutOrder = i, Text = "", AutoButtonColor = false,
                    Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.Side, ZIndex = 50, Parent = plScroll,
                }, { corner(7) })
                local bar = new("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
                    Size = UDim2.fromOffset(3, 14), BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Visible = false, ZIndex = 51, Parent = rb,
                }, { corner(2) })
                local tagCol = (tr.kind == "MP3") and T.Mint or ((tr.kind == "FAV") and T.Accent2 or T.Accent)
                new("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(32, 16),
                    BackgroundColor3 = T.Dark, Font = Black, TextSize = 8, TextColor3 = tagCol, Text = tr.kind, ZIndex = 51, Parent = rb,
                }, { corner(5) })
                local rl = mkLabel(rb, tr.name, 11, T.Text, Medium, {
                    Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -52, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 51,
                })
                rb.MouseButton1Click:Connect(function() playTrack(i) end)
                trackRows[i] = { btn = rb, lbl = rl, bar = bar }
            end
            highlightActiveRow()
        end
        rebuildPlaylist()

        local function normalizeAudioId(raw)
            local s = (raw or ""):gsub("%s+", "")
            if s == "" then return nil end
            if s:find("rbxassetid://", 1, true) then return s end
            local digits = s:match("(%d+)")
            return digits and ("rbxassetid://" .. digits) or nil
        end

        idPlayBtn.MouseButton1Click:Connect(function()
            local uri = normalizeAudioId(idBox.Text)
            if not uri then notify("Music", "Enter a valid Roblox Audio ID", T.Rose); return end
            MusicSound:Stop()
            MusicSound.SoundId = uri
            MusicSound.TimePosition = 0
            pcall(function() MusicSound:Play() end)
            trackTitle.Text = "Custom " .. uri:gsub("rbxassetid://", "#")
            currentIdx = 0
            setPlayIcon(true)
            setMapBgmMuted(muteMapBgm)
            highlightActiveRow()
        end)

        idSaveBtn.MouseButton1Click:Connect(function()
            local uri = normalizeAudioId(idBox.Text)
            if not uri then notify("Music", "Paste an Audio ID first", T.Rose); return end
            local shortId = uri:gsub("rbxassetid://", "#")
            table.insert(SavedFavs, 1, { name = "Track " .. shortId, src = uri, kind = "FAV" })
            saveFavs()
            idBox.Text = ""
            rebuildPlaylist()
            notify("Music Saved", "Added " .. shortId .. " to playlist", T.Mint)
        end)

        mScanBtn.MouseButton1Click:Connect(function()
            rebuildPlaylist()
            notify("Music Folder", "Scanned workspace/KoYoX/Music/", T.Mint)
        end)

        btnPlay.MouseButton1Click:Connect(function()
            if MusicSound.SoundId == "" then
                playTrack(1)
            elseif MusicSound.IsPlaying then
                MusicSound:Pause()
                setPlayIcon(false)
                setMapBgmMuted(false)
            else
                pcall(function() MusicSound:Resume() end)
                if not MusicSound.IsPlaying then pcall(function() MusicSound:Play() end) end
                setPlayIcon(true)
                setMapBgmMuted(muteMapBgm)
            end
        end)
        btnPrev.MouseButton1Click:Connect(function() playTrack((currentIdx > 1) and (currentIdx - 1) or #Tracks) end)
        btnNext.MouseButton1Click:Connect(function() playTrack((currentIdx >= 1) and (currentIdx + 1) or 1) end)
        btnLoop.MouseButton1Click:Connect(function()
            loopOne = not loopOne
            MusicSound.Looped = loopOne
            tweenIcon(btnLoopIc, 0.20, loopOne and T.Accent2 or T.Dim)
        end)
        MusicSound.Ended:Connect(function()
            if Alive and not loopOne and currentIdx > 0 then playTrack(currentIdx + 1) end
        end)

        local function fmtSec(s)
            s = math.max(0, math.floor(s or 0))
            return string.format("%02d:%02d", math.floor(s / 60), s % 60)
        end

        local eqT, bgmSweepT = 0, 0
        bind(RunService.RenderStepped, function(dt)
            if not Alive then return end
            local playing = MusicSound.IsPlaying
            if playing ~= isPlaying then
                setPlayIcon(playing)
                setMapBgmMuted(muteMapBgm and playing)
            end
            if bgmMuteActive then
                bgmSweepT = bgmSweepT + dt
                if bgmSweepT >= 1.5 then
                    bgmSweepT = 0
                    pcall(sweepMapBgm)
                end
            end
            if not MusicWin.Visible then return end
            eqT = eqT + dt
            for i, eb in ipairs(eqBars) do
                local hgt = playing and math.floor(5 + 13 * (0.5 + 0.5 * math.sin(eqT * (5.5 + i * 1.4) + i * 1.1))) or 4
                eb.Size = UDim2.fromOffset(3, hgt)
            end
            local len = MusicSound.TimeLength
            local pos = MusicSound.TimePosition
            if len > 0 then
                seekFill.Size = UDim2.new(math.clamp(pos / len, 0, 1), 0, 1, 0)
                trackTime.Text = fmtSec(pos) .. " / " .. fmtSec(len)
            else
                seekFill.Size = UDim2.new(0, 0, 1, 0)
                trackTime.Text = playing and "LIVE" or "00:00 / 00:00"
            end
        end)

        local musicOpen = false
        local function setMusicOpen(v)
            musicOpen = (v == true)
            if musicOpen then
                MusicWin.Visible = true
                tween(MusicScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
            else
                tween(MusicScale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(function()
                    if not musicOpen and Alive then MusicWin.Visible = false end
                end)
            end
        end
        bMusic.MouseButton1Click:Connect(function() setMusicOpen(not musicOpen) end)
        mClose.MouseButton1Click:Connect(function() setMusicOpen(false) end)

        onTheme(function()
            MusicWin.BackgroundColor3 = T.Card
            if MusicStroke then MusicStroke.Color = T.Accent2 end
            MHead.BackgroundColor3 = T.Side
            tweenIcon(mHeadIcon, 0.25, T.Accent2)
            nowCard.BackgroundColor3 = T.Dark
            if nowCardStroke then nowCardStroke.Color = T.Accent end
            seekFill.BackgroundColor3 = T.Accent2
            btnMuteBgm.BackgroundColor3 = T.Card
            btnPlay.BackgroundColor3 = T.Accent2
            volRow.BackgroundColor3 = T.Dark
            volFill.BackgroundColor3 = T.Accent; volLbl.TextColor3 = T.Accent2
            spdFill.BackgroundColor3 = T.Accent; spdLbl.TextColor3 = T.Accent2
            idBox.BackgroundColor3 = T.Dark
            idPlayBtn.BackgroundColor3 = T.Accent
            idSaveBtn.BackgroundColor3 = T.Side; idSaveBtn.TextColor3 = T.Accent2
            plScroll.BackgroundColor3 = T.Dark; plScroll.ScrollBarImageColor3 = T.Accent
            highlightActiveRow()
        end)
    end

    -- Launch Intro Animation (Splash -> Main Window + Typewriter Title + Stagger Cards)
    function Win:Show(staggerFrames)
        local function playTitleReveal()
            task.spawn(function()
                TitleLbl.Text = ""
                for i = 1, #brandTitle do
                    if not Alive then return end
                    TitleLbl.Text = brandTitle:sub(1, i)
                    task.wait(0.03)
                end
            end)
        end

        if not showSplash then
            Main.Visible = true
            tween(MainScale, 0.55, { Scale = fitScale() }, Enum.EasingStyle.Back)
            playTitleReveal()
            return
        end

        local Splash = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(332, 146), BackgroundColor3 = T.Side, Parent = Gui,
        }, { corner(20), stroke(T.Accent2, 1.6, 0.25) })
        local SplashScale = new("UIScale", { Scale = 0, Parent = Splash })

        local sVisual
        if logoUri then
            sVisual = new("ImageLabel", {
                Position = UDim2.fromOffset(22, 24), Size = UDim2.fromOffset(54, 48),
                BackgroundTransparency = 1, Image = logoUri, ScaleType = Enum.ScaleType.Fit, Parent = Splash,
            })
        else
            sVisual = drawIcon("sparkle", Splash, 40, T.Accent2, UDim2.fromOffset(26, 28))
        end
        mkLabel(Splash, brandTitle, 19, T.Text, Black, { Position = UDim2.fromOffset(86, 28) })
        local SplashStatus = mkLabel(Splash, "Waking up KoYoX...", 12, T.Sub, Regular, { Position = UDim2.fromOffset(86, 54) })
        local barBg = new("Frame", {
            Position = UDim2.fromOffset(24, 104), Size = UDim2.fromOffset(284, 7),
            BackgroundColor3 = T.Dark, Parent = Splash,
        }, { corner(4) })
        local SplashBar = new("Frame", {
            Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent2, Parent = barBg,
        }, { corner(4), gradient(T.Accent, T.Accent2, 0) })

        task.spawn(function()
            tween(SplashScale, 0.48, { Scale = 1 }, Enum.EasingStyle.Back)
            local steps = { "Loading Velvet UI...", "Drawing vector icons...", "Syncing games...", "Ready!" }
            for i, st in ipairs(steps) do
                if not Alive then break end
                SplashStatus.Text = st
                tween(SplashBar, 0.26, { Size = UDim2.fromScale(i / #steps, 1) })
                tween(sVisual, 0.26, { Rotation = (i % 2 == 0) and 0 or 6 }, Enum.EasingStyle.Back)
                task.wait(0.24)
            end
            if Splash and Splash.Parent then
                tween(SplashScale, 0.28, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
                Splash:Destroy()
            end
            if not Alive then return end

            local cardScales = {}
            if staggerFrames then
                for i, f in ipairs(staggerFrames) do
                    local sc = f:FindFirstChildOfClass("UIScale")
                    if not sc then sc = new("UIScale", { Scale = 1, Parent = f }) end
                    sc.Scale = 0.78
                    cardScales[i] = sc
                end
            end
            Main.Visible = true
            tween(MainScale, 0.56, { Scale = fitScale() }, Enum.EasingStyle.Back)
            playTitleReveal()
            if staggerFrames then
                for i, sc in ipairs(cardScales) do
                    task.delay(0.12 + i * 0.06, function()
                        if sc and sc.Parent then tween(sc, 0.44, { Scale = 1 }, Enum.EasingStyle.Back) end
                    end)
                end
            end
            if opts.OnReady then task.spawn(opts.OnReady) end
        end)
    end

    return Win
end

return KoYoXUI
