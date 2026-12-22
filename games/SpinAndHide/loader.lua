--====================================================================
--  KOYOX SPIN & HIDE v1.0 | Kuromi Velvet Edition
--  Dedicated Map Suite for Spin and Hide (PlaceId 122378709558996)
--  Powered by KoYoX/KoYoX_UI.lua (Pure-Vector, Zero Tofu, 4 Themes)
--  Hotkeys: [RightShift] Minimize to Bubble | [End] Silent Stealth Hide
--====================================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local HttpService       = game:GetService("HttpService")
local Lighting          = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Camera = workspace.CurrentCamera
local env = (getgenv and getgenv()) or _G

-- Clean up previous Spin & Hide or ESP instance cleanly on re-execute
for _, k in ipairs({ "__KOYOX_SH_SHUTDOWN", "__SH_SHUTDOWN", "__KOYOX_ESP_SHUTDOWN" }) do
    if env and type(env[k]) == "function" then
        pcall(env[k], true)
        env[k] = nil
    end
end
task.wait(0.05)

-- Load Shared KoYoX UI Engine
local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn, err = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            else
                warn("[Spin & Hide] KoYoX_UI load error: " .. tostring(res))
            end
        else
            warn("[Spin & Hide] KoYoX_UI compile error: " .. tostring(err))
        end
    end
end
if not KoYoXUI then
    warn("[Spin & Hide] Missing KoYoX/KoYoX_UI.lua!")
    return
end

-- ====================================================================
-- Persistent Config & State (Ported from ESP_Universal v4.0)
-- ====================================================================
local CFG_PATH = "KoYoX/spinhide_cfg.json"
local State = {
    Alive = true,
    Enabled = true,
    StealthHidden = false,
    ColorMode = "AutoRole",   -- "AutoRole" | "Team" | "EnemyAlly" | "Visibility"
    -- Visuals
    ShowOutline = true,
    OutlineOnly = false,
    ShowInfo = true,
    ShowHealth = true,
    ShowBox = false,
    ShowSkeleton = false,
    ShowHeadDot = false,
    ShowTracers = false,
    -- Tactical & Radar
    ShowArrows = true,
    ShowLookLaser = true,
    ShowRadar = false,
    DangerAlert = true,
    Fullbright = false,
    -- Map & Filters
    HideLobby = true,
    HideTeammates = false,
    ShowItems = true,
    MaxDistance = 1500,
    RadarRange = 220,
    -- Auto Claim Rewards
    AutoClaim = true,
    ClaimGiftsDaily = true,
    ClaimLevels = true,
    ClaimWinterPass = true,
}

local function saveCfg()
    if not writefile then return end
    local copy = {}
    for k, v in pairs(State) do
        if k ~= "Alive" and k ~= "StealthHidden" then copy[k] = v end
    end
    pcall(function() writefile(CFG_PATH, HttpService:JSONEncode(copy)) end)
end

if readfile and isfile and isfile(CFG_PATH) then
    local ok, raw = pcall(readfile, CFG_PATH)
    if ok and type(raw) == "string" then
        local okD, dec = pcall(HttpService.JSONDecode, HttpService, raw)
        if okD and type(dec) == "table" then
            for k, v in pairs(dec) do
                if State[k] ~= nil and type(v) == type(State[k]) then
                    State[k] = v
                end
            end
        end
    end
end

local COLORS = {
    HUNTER   = Color3.fromRGB(244, 114, 142),
    MIMIC    = Color3.fromRGB(255, 86, 156),
    ZOMBIE   = Color3.fromRGB(192, 155, 255),
    SHERIFF  = Color3.fromRGB(140, 224, 255),
    HIDER    = Color3.fromRGB(134, 240, 196),
    LOBBY    = Color3.fromRGB(156, 144, 180),
    ENEMY    = Color3.fromRGB(244, 114, 142),
    ALLY     = Color3.fromRGB(134, 240, 196),
    VISIBLE  = Color3.fromRGB(134, 240, 196),
    HIDDEN   = Color3.fromRGB(244, 114, 142),
    MEDKIT   = Color3.fromRGB(134, 240, 196),
    GUN      = Color3.fromRGB(255, 224, 130),
    GEN      = Color3.fromRGB(255, 184, 130),
    EXIT     = Color3.fromRGB(140, 224, 255),
    LASER    = Color3.fromRGB(255, 184, 130),
}

local FALLBACK_PALETTE = {
    Color3.fromRGB(244, 114, 142),
    Color3.fromRGB(140, 224, 255),
    Color3.fromRGB(255, 224, 130),
    Color3.fromRGB(192, 155, 255),
    Color3.fromRGB(134, 240, 196),
    Color3.fromRGB(255, 184, 130),
    Color3.fromRGB(255, 143, 196),
    Color3.fromRGB(168, 232, 220),
}

local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local EspCache = {}
local ItemEspCache = {}
local HasDrawing = (tostring(typeof(Drawing)) == "table" or type(Drawing) == "table") and pcall(function() return Drawing.new end)

-- ====================================================================
-- Fullbright / Lighting Backup & Clean Restore
-- ====================================================================
local savedLighting = nil
local fbApplied = false

local function applyFullbright(enable)
    if enable then
        if not savedLighting then
            savedLighting = {
                Brightness = Lighting.Brightness,
                ClockTime = Lighting.ClockTime,
                FogEnd = Lighting.FogEnd,
                GlobalShadows = Lighting.GlobalShadows,
                Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
            }
        end
        pcall(function()
            Lighting.Brightness = 2.0
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(165, 165, 165)
            Lighting.OutdoorAmbient = Color3.fromRGB(155, 155, 155)
        end)
        fbApplied = true
    elseif fbApplied and savedLighting then
        pcall(function()
            Lighting.Brightness = savedLighting.Brightness
            Lighting.ClockTime = savedLighting.ClockTime
            Lighting.FogEnd = savedLighting.FogEnd
            Lighting.GlobalShadows = savedLighting.GlobalShadows
            Lighting.Ambient = savedLighting.Ambient
            Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient
        end)
        fbApplied = false
    end
end

-- ====================================================================
-- Spin and Hide Role & Faction Detection Engine
-- ====================================================================
local SpinShared = ReplicatedStorage:FindFirstChild("SpinShared")
local SpinRoundState = SpinShared and SpinShared:FindFirstChild("RoundState")

local function getSpinAttr(name)
    if not SpinRoundState or not SpinRoundState.Parent then
        SpinShared = ReplicatedStorage:FindFirstChild("SpinShared")
        SpinRoundState = SpinShared and SpinShared:FindFirstChild("RoundState")
    end
    return SpinRoundState and SpinRoundState:GetAttribute(name) or nil
end

local function hashString(s)
    local h = 5381
    for i = 1, #s do
        h = (h * 33 + string.byte(s, i)) % 2147483647
    end
    return h
end

local function getCustomAttr(plr, char, names)
    for _, attr in ipairs(names) do
        local v = char and char:GetAttribute(attr)
        if v == nil then v = plr:GetAttribute(attr) end
        if v ~= nil and tostring(v) ~= "" then return v end
    end
    return nil
end

local function getTeamInfo(plr)
    if plr.Team then return plr.Team.Name, plr.Team.TeamColor.Color, plr.Team end
    if plr.Neutral == false and plr.TeamColor then return plr.TeamColor.Name, plr.TeamColor.Color, plr.TeamColor.Name end
    local custom = getCustomAttr(plr, plr.Character, { "Team", "team", "TeamName", "TeamId", "Faction", "Side", "Squad" })
    if custom ~= nil then
        local key = tostring(custom)
        local idx = (hashString(key) % #FALLBACK_PALETTE) + 1
        return key, FALLBACK_PALETTE[idx], key
    end
    return nil, nil, nil
end

local function resolveSpinAndHideRole(plr, char)
    if char and (char:GetAttribute("InLobby") == true or char:GetAttribute("Spectating") == true) then
        return "LOBBY", COLORS.LOBBY, false, nil, true
    end
    if (char and (char:GetAttribute("Zombie") == true or char:GetAttribute("Infected") == true))
        or plr:GetAttribute("Zombie") == true or plr:GetAttribute("Infected") == true then
        return "ZOMBIE", COLORS.ZOMBIE, true, nil, false
    end
    local uid = plr.UserId
    local s1 = tonumber(getSpinAttr("ShooterId")) or 0
    local s2 = tonumber(getSpinAttr("ShooterId2")) or 0
    local n1 = tostring(getSpinAttr("ShooterName") or "")
    local n2 = tostring(getSpinAttr("ShooterName2") or "")
    local byRound = (s1 > 0 and uid == s1) or (s2 > 0 and uid == s2)
        or (n1 ~= "" and (plr.Name == n1 or plr.DisplayName == n1))
        or (n2 ~= "" and (plr.Name == n2 or plr.DisplayName == n2))
    local gunAttr = char and char:GetAttribute("Gun")
    local hasHeld = char and char:FindFirstChild("HeldGun") ~= nil
    local hasSlot = char and char:GetAttribute("ShooterSlot") ~= nil

    if byRound or hasSlot or hasHeld or (type(gunAttr) == "string" and gunAttr ~= "") then
        local mode = string.lower(tostring(getSpinAttr("Mode") or ""))
        local isMimic = (mode:find("mimic", 1, true) ~= nil) or (getSpinAttr("MimicHidden") == true)
        local gunTag = (type(gunAttr) == "string" and gunAttr ~= "") and gunAttr or nil
        if isMimic then return "MIMIC", COLORS.MIMIC, true, gunTag, false end
        return "SHOOTER", COLORS.HUNTER, true, gunTag, false
    end

    local survId = tonumber(getSpinAttr("SurvivorId")) or 0
    if survId > 0 and uid == survId then
        return "TARGET", COLORS.SHERIFF, true, nil, false
    end
    return "HIDER", COLORS.HIDER, false, nil, false
end

local visParams = RaycastParams.new()
visParams.FilterType = Enum.RaycastFilterType.Exclude
visParams.IgnoreWater = true

local function isTargetVisible(camPos, targetPos, targetChar)
    local filter = {}
    if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
    if targetChar then table.insert(filter, targetChar) end
    visParams.FilterDescendantsInstances = filter
    local dir = targetPos - camPos
    if dir.Magnitude < 1 then return true end
    return workspace:Raycast(camPos, dir, visParams) == nil
end

local function getFactionFor(p, rTag, rCol, rPrio)
    local tName, tCol, tKey = getTeamInfo(p)
    if tName and tCol and tKey ~= nil then return tName, tCol, tKey end
    if rTag == "ZOMBIE" then return "ZOMBIE TEAM", COLORS.ZOMBIE, "ROLE_ZOMBIE"
    elseif rPrio or rTag == "SHOOTER" or rTag == "MIMIC" then return "SHOOTER TEAM", COLORS.HUNTER, "ROLE_HUNTER"
    elseif rTag == "LOBBY" then return "LOBBY", COLORS.LOBBY, "ROLE_LOBBY"
    else return "HIDER TEAM", COLORS.HIDER, "ROLE_HIDER" end
end

local function resolveVisualForPlayer(plr, char, headPos, camPos, myFKey)
    local roleTag, roleCol, isPriority, extraWeapon, isLobby = resolveSpinAndHideRole(plr, char)
    local fName, fCol, fKey = getFactionFor(plr, roleTag, roleCol, isPriority)
    local sameSide = (myFKey ~= nil and fKey ~= nil and myFKey == fKey and fKey ~= "ROLE_LOBBY")
    local isThreat = (not sameSide and not isLobby) and (isPriority or (myFKey ~= nil and myFKey ~= "ROLE_LOBBY"))

    if State.ColorMode == "AutoRole" then
        return roleTag, roleCol, isPriority, extraWeapon, isLobby, sameSide, false, isThreat
    elseif State.ColorMode == "Team" then
        return fName, fCol, isPriority, extraWeapon, isLobby, sameSide, false, isThreat
    elseif State.ColorMode == "EnemyAlly" then
        if sameSide then
            return "ALLY", COLORS.ALLY, false, extraWeapon, isLobby, true, true, false
        end
        local eTag = (roleTag and roleTag ~= "" and roleTag ~= "HIDER") and ("ENEMY | " .. roleTag) or "ENEMY"
        return eTag, COLORS.ENEMY, true, extraWeapon, isLobby, false, false, true
    else -- "Visibility"
        if sameSide then
            return "ALLY", COLORS.SHERIFF, false, extraWeapon, isLobby, true, false, false
        end
        local vis = isTargetVisible(camPos, headPos, char)
        return (vis and "VISIBLE" or "BEHIND WALL"), (vis and COLORS.VISIBLE or COLORS.HIDDEN), vis, extraWeapon, isLobby, false, false, true
    end
end

local function getCharacterRoot(char)
    if not char then return nil end
    return char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("Head")
        or char.PrimaryPart
end

local function getCharacterBounds(char, root)
    local head = char:FindFirstChild("Head")
    if head and head:IsA("BasePart") then
        return head.Position + Vector3.new(0, head.Size.Y * 0.65 + 0.35, 0), root.Position - Vector3.new(0, 3.0, 0), head.Position, head
    end
    return root.Position + Vector3.new(0, 2.8, 0), root.Position - Vector3.new(0, 3.0, 0), root.Position + Vector3.new(0, 1.8, 0), root
end

-- ====================================================================
-- Create Kuromi Velvet Window via Shared KoYoX_UI.lua
-- ====================================================================
local Win = KoYoXUI.CreateWindow({
    GuiName      = "KoYoX_SpinHide_UI",
    Title        = "SPIN & HIDE",
    Subtitle     = "VELVET EDITION",
    Version      = "v1.0",
    Badge        = "TACTICAL",
    BubbleTag    = "SPIN",
    Width        = 900,
    Height       = 588,
    Splash       = true,
    DisplayOrder = 100045,
})

local T = Win.Theme
local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
local Bold, Medium, Black = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.GothamBlack

-- ====================================================================
-- Overlay Layer inside Win.Gui (Pure-Vector, Zero Unicode Tofu!)
-- ====================================================================
local OverlayLayer = new("Folder", { Name = "SpinHideOverlay", Parent = Win.Gui })

-- Danger Proximity Alert Banner
local dangerBanner = new("Frame", {
    Name = "DangerAlert", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56),
    Size = UDim2.fromOffset(296, 30), BackgroundColor3 = Color3.fromRGB(54, 18, 30),
    BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, ZIndex = 65, Parent = OverlayLayer,
}, { corner(15) })
local dangerStroke = stroke(COLORS.HUNTER, 1.5, 0.15); dangerStroke.Parent = dangerBanner
local dangerLbl = mkLabel(dangerBanner, "THREAT NEARBY", 11, Color3.fromRGB(255, 212, 224), Black, {
    Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0), TextXAlignment = Enum.TextXAlignment.Center,
})

-- Draggable 2D Circular Mini Radar
local RADAR_SIZE = 152
local radarFrame = new("Frame", {
    Name = "MiniRadar", Position = UDim2.new(0, 22, 1, -(RADAR_SIZE + 22)),
    Size = UDim2.fromOffset(RADAR_SIZE, RADAR_SIZE), BackgroundColor3 = T.Card,
    BackgroundTransparency = 0.14, BorderSizePixel = 0, ClipsDescendants = true,
    Active = true, Visible = false, ZIndex = 60, Parent = OverlayLayer,
}, { corner(RADAR_SIZE) })
local rBorder = stroke(T.Accent, 1.5, 0.30); rBorder.Parent = radarFrame

new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromScale(0.52, 0.52), BackgroundTransparency = 1, Parent = radarFrame,
}, { corner(RADAR_SIZE), stroke(Color3.new(1, 1, 1), 1, 0.88) })
new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
    Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.90, BorderSizePixel = 0, Parent = radarFrame,
})
new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
    Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.90, BorderSizePixel = 0, Parent = radarFrame,
})
-- Pure-vector player chevron at radar center (no Unicode triangle)
local rSelfWrap = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, ZIndex = 64, Parent = radarFrame,
})
new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -2, 0.5, 0),
    Size = UDim2.fromOffset(8, 2), Rotation = -58, BackgroundColor3 = T.Text, BorderSizePixel = 0, Parent = rSelfWrap,
}, { corner(99) })
new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, 0),
    Size = UDim2.fromOffset(8, 2), Rotation = 58, BackgroundColor3 = T.Text, BorderSizePixel = 0, Parent = rSelfWrap,
}, { corner(99) })

do
    local drag, dStart, sPos = false, nil, nil
    radarFrame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = true; dStart = inp.Position; sPos = radarFrame.Position
        end
    end)
    Win.Bind(UserInputService.InputChanged, function(inp)
        if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dStart
            radarFrame.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
        end
    end)
    Win.Bind(UserInputService.InputEnded, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end)
end

-- ====================================================================
-- Player ESP Lifecycle (Box, Chams, Pure-Vector Arrow, Radar, Laser, Bones)
-- ====================================================================
local function makeDrawingLine(thick, transp)
    if not HasDrawing then return nil end
    local ok, ln = pcall(function()
        local l = Drawing.new("Line")
        l.Thickness = thick or 1.3
        l.Transparency = transp or 0.85
        l.Visible = false
        return l
    end)
    return ok and ln or nil
end

local function destroyPlayerEsp(plr)
    local rec = EspCache[plr]
    if not rec then return end
    if rec.Highlight then pcall(function() rec.Highlight:Destroy() end) end
    if rec.BoxFrame then pcall(function() rec.BoxFrame:Destroy() end) end
    if rec.HeadDot then pcall(function() rec.HeadDot:Destroy() end) end
    if rec.Arrow then pcall(function() rec.Arrow:Destroy() end) end
    if rec.RadarDot then pcall(function() rec.RadarDot:Destroy() end) end
    if rec.Tracer then pcall(function() rec.Tracer:Remove() end) end
    if rec.LookLine then pcall(function() rec.LookLine:Remove() end) end
    if rec.BoneLines then
        for _, bl in ipairs(rec.BoneLines) do pcall(function() bl:Remove() end) end
    end
    EspCache[plr] = nil
end

local function createPlayerEsp(plr)
    if plr == LocalPlayer or EspCache[plr] then return end

    local box = new("Frame", {
        Name = "Box_" .. plr.Name, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = OverlayLayer,
    })
    local boxStroke = stroke(COLORS.ENEMY, 1.6, 0.05); boxStroke.Parent = box

    local hpBg = new("Frame", {
        BackgroundColor3 = Color3.fromRGB(16, 14, 24), BackgroundTransparency = 0.25, BorderSizePixel = 0,
        Position = UDim2.new(0, -6, 0, 0), Size = UDim2.new(0, 3, 1, 0), Parent = box,
    })
    local hpFill = new("Frame", {
        BackgroundColor3 = COLORS.ALLY, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 1, 0), Parent = hpBg,
    })

    local infoLbl = new("TextLabel", {
        BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -3),
        Size = UDim2.fromOffset(260, 16), Font = Bold, TextSize = 12,
        TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 0.20,
        Text = plr.DisplayName, Parent = box,
    })

    local headDot = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
        BackgroundColor3 = COLORS.ENEMY, BorderSizePixel = 0, Visible = false, Parent = OverlayLayer,
    }, { corner(99) })

    -- Pure-Vector Off-Screen Threat Arrow (zero Unicode glyph)
    local arrow = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1, Visible = false, ZIndex = 62, Parent = OverlayLayer,
    })
    local aL = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -4, 0.5, 0),
        Size = UDim2.fromOffset(12, 3), Rotation = -55, BackgroundColor3 = COLORS.HUNTER, BorderSizePixel = 0, Parent = arrow,
    }, { corner(99) })
    local aR = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 4, 0.5, 0),
        Size = UDim2.fromOffset(12, 3), Rotation = 55, BackgroundColor3 = COLORS.HUNTER, BorderSizePixel = 0, Parent = arrow,
    }, { corner(99) })

    local rDot = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = COLORS.ENEMY, BorderSizePixel = 0, Visible = false, ZIndex = 63, Parent = radarFrame,
    }, { corner(99) })

    local boneLines = {}
    if HasDrawing then
        for _ = 1, 14 do
            local bl = makeDrawingLine(1.4, 0.85)
            if bl then table.insert(boneLines, bl) end
        end
    end

    EspCache[plr] = {
        Highlight = nil, BoxFrame = box, BoxStroke = boxStroke, HpBg = hpBg, HpFill = hpFill,
        InfoLbl = infoLbl, HeadDot = headDot, Arrow = arrow, ArrowL = aL, ArrowR = aR,
        RadarDot = rDot, Tracer = makeDrawingLine(1.3, 0.80), LookLine = makeDrawingLine(1.8, 0.90),
        BoneLines = boneLines,
    }
end

local function hideBones(rec)
    if rec.BoneLines then
        for _, bl in ipairs(rec.BoneLines) do pcall(function() bl.Visible = false end) end
    end
end

local function hideRecord(rec)
    if rec.BoxFrame then rec.BoxFrame.Visible = false end
    if rec.HeadDot then rec.HeadDot.Visible = false end
    if rec.Arrow then rec.Arrow.Visible = false end
    if rec.RadarDot then rec.RadarDot.Visible = false end
    if rec.Highlight then rec.Highlight.Enabled = false end
    if rec.Tracer then pcall(function() rec.Tracer.Visible = false end) end
    if rec.LookLine then pcall(function() rec.LookLine.Visible = false end) end
    hideBones(rec)
end

local function ensureHighlight(rec, char, col, allow)
    if not State.ShowOutline or not allow then
        if rec.Highlight then rec.Highlight.Enabled = false end
        return
    end
    if not rec.Highlight or not rec.Highlight.Parent or rec.Highlight.Adornee ~= char then
        if rec.Highlight then pcall(function() rec.Highlight:Destroy() end) end
        local hl = Instance.new("Highlight")
        hl.Name = "KoYoX_SH_Outline"
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = char
        hl.Parent = OverlayLayer
        rec.Highlight = hl
    end
    rec.Highlight.FillColor = col
    rec.Highlight.OutlineColor = col
    rec.Highlight.FillTransparency = State.OutlineOnly and 1.0 or 0.76
    rec.Highlight.OutlineTransparency = 0.0
    rec.Highlight.Enabled = true
end

for _, p in ipairs(Players:GetPlayers()) do createPlayerEsp(p) end
Win.Bind(Players.PlayerAdded, createPlayerEsp)
Win.Bind(Players.PlayerRemoving, destroyPlayerEsp)

-- ====================================================================
-- Spin & Hide Map Items ESP (Medkits, FloorGuns, LightsOut Gens & Exits)
-- ====================================================================
local function clearItemEsp()
    for inst, bb in pairs(ItemEspCache) do
        pcall(function() bb:Destroy() end)
        ItemEspCache[inst] = nil
    end
end

local function syncItemEsp()
    if not State.Enabled or State.StealthHidden or not State.ShowItems then
        clearItemEsp()
        return
    end
    local seen = {}
    local camPos = Camera and Camera.CFrame.Position

    local function attachItem(inst, label, col)
        local adornee = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
        if not adornee then return end
        seen[inst] = true
        local distTxt = camPos and string.format("%dm", math.floor((adornee.Position - camPos).Magnitude)) or "?"
        local bb = ItemEspCache[inst]
        if not bb or not bb.Parent then
            bb = Instance.new("BillboardGui")
            bb.Name = "KoYoX_SH_Item"
            bb.Adornee = adornee
            bb.Size = UDim2.fromOffset(142, 22)
            bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
            bb.AlwaysOnTop = true
            bb.LightInfluence = 0
            local lbl = new("TextLabel", {
                Name = "Lbl", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 16, 28),
                BackgroundTransparency = 0.22, Font = Bold, TextSize = 10, TextColor3 = col, Parent = bb,
            }, { corner(6), stroke(col, 1, 0.55) })
            lbl.Text = label
            bb.Parent = OverlayLayer
            ItemEspCache[inst] = bb
        end
        local lbl = bb:FindFirstChild("Lbl")
        if lbl and lbl:IsA("TextLabel") then
            lbl.Text = string.format("%s | %s", label, distTxt)
        end
    end

    -- Medkits (tagged or inside workspace.Map.Medkits with UsesLeft > 0)
    for _, m in ipairs(CollectionService:GetTagged("Medkit")) do
        if m.Parent and m:IsDescendantOf(workspace) then
            local uses = tonumber(m:GetAttribute("UsesLeft"))
            if uses == nil or uses > 0 then attachItem(m, "MEDKIT", COLORS.MEDKIT) end
        end
    end
    local mapF = workspace:FindFirstChild("Map")
    local mkF = mapF and mapF:FindFirstChild("Medkits")
    if mkF then
        for _, m in ipairs(mkF:GetChildren()) do
            local uses = tonumber(m:GetAttribute("UsesLeft"))
            if uses == nil or uses > 0 then attachItem(m, "MEDKIT", COLORS.MEDKIT) end
        end
    end

    -- Dropped Floor Guns (shows real GunId!)
    local fgF = workspace:FindFirstChild("FloorGuns")
    if fgF then
        for _, g in ipairs(fgF:GetChildren()) do
            local gid = tostring(g:GetAttribute("GunId") or g.Name)
            attachItem(g, "GUN: " .. gid, COLORS.GUN)
        end
    end

    -- Lights Out Generators & Exits (only during LightsOut mode)
    local modeLow = string.lower(tostring(getSpinAttr("Mode") or ""))
    if modeLow:find("light", 1, true) then
        local loF = mapF and mapF:FindFirstChild("LightsOutSpots")
        if loF then
            for _, sp in ipairs(loF:GetChildren()) do
                local nm = sp.Name
                if nm:find("Exit", 1, true) then
                    attachItem(sp, "EXIT", COLORS.EXIT)
                elseif nm:find("Gen", 1, true) then
                    attachItem(sp, "GENERATOR", COLORS.GEN)
                end
            end
        end
    end

    for inst, bb in pairs(ItemEspCache) do
        if not seen[inst] then
            pcall(function() bb:Destroy() end)
            ItemEspCache[inst] = nil
        end
    end
end

-- ====================================================================
-- Auto Claim Rewards Engine (Gifts, Daily, Level Rewards, Winter Pass)
-- ====================================================================
local claimBusy = false
local totalClaimedCount = 0

local function claimAllRewards(manual)
    if claimBusy or not State.Alive then return 0 end
    claimBusy = true
    local claimedList = {}
    local remFolder = SpinShared and SpinShared:FindFirstChild("Remotes")
    if remFolder then
        -- 1. Playtime Gifts + Daily + VIP Gift
        if State.ClaimGiftsDaily then
            local retAct = remFolder:FindFirstChild("RetentionAction")
            if retAct and retAct:IsA("RemoteFunction") then
                local okG, resG = pcall(retAct.InvokeServer, retAct, "ClaimGift")
                if okG and (resG == true or (type(resG) == "table" and resG.ok == true)) then
                    table.insert(claimedList, "Playtime Gift")
                end
                local okD, resD = pcall(retAct.InvokeServer, retAct, "ClaimDaily")
                if okD and (resD == true or (type(resD) == "table" and resD.ok == true)) then
                    table.insert(claimedList, "Daily Reward")
                end
                if LocalPlayer:GetAttribute("Pass_VIP") == true then
                    local okV, resV = pcall(retAct.InvokeServer, retAct, "ClaimVipGift")
                    if okV and (resV == true or (type(resV) == "table" and resV.ok == true)) then
                        table.insert(claimedList, "VIP Gift")
                    end
                end
            end
        end

        -- 2. Level Rewards (only invoke when ready or manual click)
        if State.ClaimLevels then
            local lvReady = tonumber(LocalPlayer:GetAttribute("LevelRewardReady")) or 0
            if manual or lvReady > 0 then
                local lvAct = remFolder:FindFirstChild("LevelRewardAction")
                if lvAct and lvAct:IsA("RemoteFunction") then
                    local okL, resL = pcall(lvAct.InvokeServer, lvAct, "ClaimAll")
                    if okL and (resL == true or (type(resL) == "table" and resL.ok == true)) then
                        table.insert(claimedList, "Level Rewards")
                    end
                end
            end
        end

        -- 3. Winter Event Pass Rewards (only invoke when ready or manual click)
        if State.ClaimWinterPass then
            local evReady = tonumber(LocalPlayer:GetAttribute("EventReady")) or 0
            if manual or evReady > 0 then
                local wAct = remFolder:FindFirstChild("WinterAction")
                if wAct and wAct:IsA("RemoteFunction") then
                    local okW, resW = pcall(wAct.InvokeServer, wAct, "ClaimAll")
                    if okW and (resW == true or (type(resW) == "table" and resW.ok == true)) then
                        table.insert(claimedList, "Winter Pass")
                    end
                end
            end
        end
    end

    claimBusy = false
    if #claimedList > 0 then
        totalClaimedCount = totalClaimedCount + #claimedList
        Win.Notify("Rewards Claimed!", table.concat(claimedList, ", "), T.Mint)
    elseif manual then
        Win.Notify("Rewards", "No ready rewards right now", T.Sub)
    end
    return #claimedList
end

-- Background Auto-Claim Loop (gentle 15s check + instant trigger on attribute updates)
task.spawn(function()
    task.wait(1.5)
    while State.Alive do
        if State.AutoClaim then
            pcall(claimAllRewards, false)
        end
        for _ = 1, 15 do
            if not State.Alive then return end
            task.wait(1)
        end
    end
end)

Win.Bind(LocalPlayer:GetAttributeChangedSignal("LevelRewardReady"), function()
    if State.Alive and State.AutoClaim and State.ClaimLevels then
        local n = tonumber(LocalPlayer:GetAttribute("LevelRewardReady")) or 0
        if n > 0 then task.delay(0.8, function() pcall(claimAllRewards, false) end) end
    end
end)
Win.Bind(LocalPlayer:GetAttributeChangedSignal("EventReady"), function()
    if State.Alive and State.AutoClaim and State.ClaimWinterPass then
        local n = tonumber(LocalPlayer:GetAttribute("EventReady")) or 0
        if n > 0 then task.delay(0.8, function() pcall(claimAllRewards, false) end) end
    end
end)

-- ====================================================================
-- Kuromi Velvet Tabs & Controls (All ESP_Universal Features!)
-- ====================================================================
local TabVisuals  = Win:AddTab("Visuals", "Player outlines, role tags, health bars, boxes & bones")
local TabTactical = Win:AddTab("Tactical", "Off-screen threat arrows, look laser, mini radar & alerts")
local TabMap      = Win:AddTab("Auto & Map", "Auto claim rewards, medkits, dropped guns & filters")
local TabThemes   = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")

Win:AddNavSection("eye", "Spin & Hide", {
    { icon = "eye",     label = "Visuals",    tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "pulse",   label = "Tactical",   tabIndex = 2, onClick = function() Win.SwitchTab(2) end },
    { icon = "pin",     label = "Auto & Map", tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
    { icon = "palette", label = "Themes",     tabIndex = 4, onClick = function() Win.SwitchTab(4) end },
})
Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.BottomButtons.Heart.MouseButton1Click:Connect(function()
    Win.Notify("KoYoX Velvet", "Current Theme: " .. tostring(T.Name), T.Accent2)
end)
Win.BottomButtons.AI.MouseButton1Click:Connect(function()
    for _, p in ipairs({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua" }) do
        if isfile and isfile(p) and loadfile then
            local fn = loadfile(p)
            if fn then task.spawn(function() pcall(fn) end); Win.Notify("KoYoX AI", "Opened AI Companion", T.Accent); return end
        end
    end
    Win.Notify("KoYoX AI", "Open KoYoX Hub to chat with AI", T.Accent)
end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Spin & Hide", "Visual Overlay Suite | [End] Silent Stealth", T.Mint)
end)

-- TAB 1: VISUALS + LIVE ROUND TELEMETRY CARD
local statusCard = new("Frame", {
    LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = T.Card, Parent = TabVisuals.GetScroll(),
}, { corner(11), stroke(T.Accent2, 1.1, 0.55) })
local statusCardStroke = statusCard:FindFirstChildOfClass("UIStroke")
local liveMainLbl = mkLabel(statusCard, "Scanning Spin and Hide round...", 12, T.Text, Bold, {
    Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local liveSubLbl = mkLabel(statusCard, "Mode: --  |  Phase: --  |  Alive: --", 10, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -28, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd,
})

TabVisuals:Section("MASTER & COLOR MODE")
TabVisuals:Toggle("Master ESP Enabled  [End Silent Hide]", State.Enabled, function(v)
    State.Enabled = v
    if not v then applyFullbright(false); clearItemEsp() end
    saveCfg()
end)
TabVisuals:Dropdown("ESP Color Mode", {
    { value = "AutoRole",   label = "Auto Role  (Shooter / Mimic / Zombie / Hider)" },
    { value = "Team",       label = "Teams  (Group by Faction Color)" },
    { value = "EnemyAlly",  label = "Enemy Only  (Hide Allies, Highlight Threats)" },
    { value = "Visibility", label = "Visibility Check  (Green Visible / Red Behind Wall)" },
}, State.ColorMode, function(v) State.ColorMode = v; saveCfg() end)

TabVisuals:Section("PLAYER VISUALS")
TabVisuals:Toggle("Body Outline (Highlight Chams)", State.ShowOutline, function(v) State.ShowOutline = v; saveCfg() end)
TabVisuals:Toggle("Outline Only (No Inner Fill)", State.OutlineOnly, function(v) State.OutlineOnly = v; saveCfg() end)
TabVisuals:Toggle("Name, Role & Weapon Tag", State.ShowInfo, function(v) State.ShowInfo = v; saveCfg() end)
TabVisuals:Toggle("Health Bar", State.ShowHealth, function(v) State.ShowHealth = v; saveCfg() end)
TabVisuals:Toggle("2D Bounding Box", State.ShowBox, function(v) State.ShowBox = v; saveCfg() end)
TabVisuals:Toggle("Skeleton / Bone ESP", State.ShowSkeleton, function(v) State.ShowSkeleton = v; saveCfg() end)
TabVisuals:Toggle("Head Dot", State.ShowHeadDot, function(v) State.ShowHeadDot = v; saveCfg() end)
TabVisuals:Toggle("Screen Tracers", State.ShowTracers, function(v) State.ShowTracers = v; saveCfg() end)

-- TAB 2: TACTICAL & RADAR
TabTactical:Section("THREAT AWARENESS")
TabTactical:Toggle("Off-Screen Threat Arrows", State.ShowArrows, function(v) State.ShowArrows = v; saveCfg() end)
TabTactical:Toggle("Shooter Look Direction Laser", State.ShowLookLaser, function(v) State.ShowLookLaser = v; saveCfg() end)
TabTactical:Toggle("Danger Proximity & Aim-At-You Alert", State.DangerAlert, function(v) State.DangerAlert = v; saveCfg() end)
TabTactical:Toggle("Fullbright & Clear Vision", State.Fullbright, function(v)
    State.Fullbright = v
    applyFullbright(State.Enabled and (not State.StealthHidden) and v)
    saveCfg()
end)

TabTactical:Section("2D CIRCULAR MINI RADAR (DRAGGABLE)")
TabTactical:Toggle("Show 2D Mini Radar", State.ShowRadar, function(v) State.ShowRadar = v; saveCfg() end)
TabTactical:Slider("Radar Detection Range", 80, 500, State.RadarRange, "m", function(v) State.RadarRange = v; saveCfg() end)

-- TAB 3: AUTO CLAIM REWARDS, MAP ITEMS & FILTERS
TabMap:Section("AUTO CLAIM REWARDS")
TabMap:Toggle("Auto Claim All Rewards (Loop + Instant)", State.AutoClaim, function(v)
    State.AutoClaim = v; saveCfg()
    if v then task.spawn(claimAllRewards, false) end
end)
TabMap:Toggle("Claim Playtime Gifts & Daily Rewards", State.ClaimGiftsDaily, function(v) State.ClaimGiftsDaily = v; saveCfg() end)
TabMap:Toggle("Claim Level-Up Rewards", State.ClaimLevels, function(v) State.ClaimLevels = v; saveCfg() end)
TabMap:Toggle("Claim Winter Event Pass Rewards", State.ClaimWinterPass, function(v) State.ClaimWinterPass = v; saveCfg() end)
TabMap:Button("Claim All Ready Rewards Now", "sparkle", function()
    claimAllRewards(true)
end, T.Mint)

TabMap:Section("SPIN & HIDE MAP ITEMS")
TabMap:Toggle("Map Items (Medkits, Floor Guns, LightsOut Gens/Exits)", State.ShowItems, function(v)
    State.ShowItems = v
    if not v then clearItemEsp() end
    saveCfg()
end)

TabMap:Section("FILTERS & DISTANCE")
TabMap:Toggle("Hide Lobby / Spectating Players", State.HideLobby, function(v) State.HideLobby = v; saveCfg() end)
TabMap:Toggle("Hide Teammates / Same Side", State.HideTeammates, function(v) State.HideTeammates = v; saveCfg() end)
TabMap:Slider("Max Render Distance", 200, 3000, State.MaxDistance, "m", function(v) State.MaxDistance = v; saveCfg() end)

-- TAB 4: THEMES
TabThemes:Section("COZY PASTEL THEMES")
TabThemes:Dropdown("Color Theme", {
    { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
    { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
    { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
    { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
}, Win.GetThemeKey(), function(v)
    Win.ApplyTheme(v)
    Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
end)
TabThemes:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
TabThemes:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
TabThemes:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
TabThemes:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

Win.OnThemeChanged(function()
    statusCard.BackgroundColor3 = T.Card
    if statusCardStroke then statusCardStroke.Color = T.Accent2 end
    radarFrame.BackgroundColor3 = T.Card
    rBorder.Color = T.Accent
end)

-- ====================================================================
-- Hooks: Stealth [End], Cleanup & Render Loop
-- ====================================================================
local function hideAllOverlays()
    radarFrame.Visible = false
    dangerBanner.Visible = false
    for _, rec in pairs(EspCache) do hideRecord(rec) end
    clearItemEsp()
end

Win.OnStealthChanged(function(hidden)
    State.StealthHidden = hidden
    if hidden then
        hideAllOverlays()
        applyFullbright(false)
    else
        applyFullbright(State.Enabled and State.Fullbright)
    end
end)

Win.OnDestroy(function()
    State.Alive = false
    State.Enabled = false
    applyFullbright(false)
    for plr in pairs(EspCache) do destroyPlayerEsp(plr) end
    clearItemEsp()
    if env and env.__KOYOX_SH_SHUTDOWN == Win.Destroy then env.__KOYOX_SH_SHUTDOWN = nil end
end)
if env then env.__KOYOX_SH_SHUTDOWN = Win.Destroy end

local MAX_HIGHLIGHTS = 30
local lastItemSync = 0
local lastFbCheck = 0
local lastTeleCheck = 0

Win.Bind(RunService.RenderStepped, function()
    if not State.Alive then return end
    Camera = workspace.CurrentCamera
    if not Camera then return end

    local now = os.clock()
    if (now - lastFbCheck) >= 0.4 then
        lastFbCheck = now
        applyFullbright(State.Enabled and (not State.StealthHidden) and State.Fullbright)
    end
    if (now - lastItemSync) >= 0.45 then
        lastItemSync = now
        pcall(syncItemEsp)
    end

    if (now - lastTeleCheck) >= 0.45 and Win.Main.Visible then
        lastTeleCheck = now
        local mode = tostring(getSpinAttr("Mode") or "Waiting")
        local phase = tostring(getSpinAttr("Phase") or "Lobby")
        local alive = tostring(getSpinAttr("Alive") or #Players:GetPlayers())
        local s1 = tostring(getSpinAttr("ShooterName") or "")
        local s2 = tostring(getSpinAttr("ShooterName2") or "")
        local mapN = tostring(getSpinAttr("MapName") or "Lobby")
        local shooters = {}
        if s1 ~= "" then table.insert(shooters, s1) end
        if s2 ~= "" and s2 ~= s1 then table.insert(shooters, s2) end
        if #shooters > 0 then
            liveMainLbl.Text = "SHOOTER: " .. table.concat(shooters, ", ")
            liveMainLbl.TextColor3 = COLORS.HUNTER
        else
            liveMainLbl.Text = "Map: " .. mapN .. "  |  Waiting for Shooter..."
            liveMainLbl.TextColor3 = T.Text
        end
        liveSubLbl.Text = string.format("Mode: %s  |  Phase: %s  |  Alive: %s  |  Players: %d", mode, phase, alive, #Players:GetPlayers())
    end

    if not State.Enabled or State.StealthHidden then
        radarFrame.Visible = false
        dangerBanner.Visible = false
        for _, rec in pairs(EspCache) do hideRecord(rec) end
        return
    end

    radarFrame.Visible = State.ShowRadar

    local camCF = Camera.CFrame
    local camPos = camCF.Position
    local vp = Camera.ViewportSize
    local cxScr, cyScr = vp.X * 0.5, vp.Y * 0.5
    local myChar = LocalPlayer.Character
    local myRoot = getCharacterRoot(myChar)
    local myPos = myRoot and myRoot.Position or camPos

    local myRoleTag, myRoleCol, myPrio = resolveSpinAndHideRole(LocalPlayer, myChar)
    local _, _, myFKey = getFactionFor(LocalPlayer, myRoleTag, myRoleCol, myPrio)

    local camLookFlat = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
    if camLookFlat.Magnitude < 0.01 then camLookFlat = Vector3.new(0, 0, -1) else camLookFlat = camLookFlat.Unit end
    local camRightFlat = Vector3.new(-camLookFlat.Z, 0, camLookFlat.X)

    local active = {}
    local closestThreatDist = math.huge
    local closestThreatAiming = false
    local closestThreatName = ""

    for plr, rec in pairs(EspCache) do
        if not plr.Parent then hideRecord(rec); continue end
        local char = plr.Character
        local root = getCharacterRoot(char)
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not root or (hum and hum.Health <= 0) then
            hideRecord(rec); continue
        end
        local dist = (root.Position - camPos).Magnitude
        if dist > State.MaxDistance then
            hideRecord(rec); continue
        end

        local topWorld, botWorld, headPos, headPart = getCharacterBounds(char, root)
        local roleTag, col, isPriority, extraWeapon, isLobby, sameSide, hideByMode, isThreat =
            resolveVisualForPlayer(plr, char, headPos, camPos, myFKey)

        if (isLobby and State.HideLobby) or hideByMode or (State.HideTeammates and sameSide) then
            hideRecord(rec); continue
        end

        local aimingAtMe = false
        if isThreat and headPart and myPos then
            local toMe = myPos - headPos
            local dMe = toMe.Magnitude
            if dMe > 0.5 and dMe < 75 then
                local dot = headPart.CFrame.LookVector:Dot(toMe.Unit)
                if dot > 0.90 then aimingAtMe = true end
            end
            if dMe < closestThreatDist then
                closestThreatDist = dMe
                closestThreatAiming = aimingAtMe
                closestThreatName = plr.DisplayName
            end
        end

        table.insert(active, {
            plr = plr, rec = rec, char = char, root = root, hum = hum,
            topWorld = topWorld, botWorld = botWorld, headPos = headPos, headPart = headPart,
            roleTag = roleTag, col = col, isPriority = isPriority, isThreat = isThreat,
            aimingAtMe = aimingAtMe, extraWeapon = extraWeapon, dist = dist,
        })
    end

    if State.DangerAlert and (closestThreatDist <= 38 or closestThreatAiming) then
        dangerBanner.Visible = true
        local pulse = 0.25 + math.abs(math.sin(now * 6.5)) * 0.65
        dangerStroke.Transparency = 1 - pulse
        if closestThreatAiming then
            dangerLbl.Text = string.format("ALERT: %s AIMING AT YOU | %dm", closestThreatName, math.floor(closestThreatDist))
            dangerBanner.BackgroundColor3 = Color3.fromRGB(80, 14, 24)
        else
            dangerLbl.Text = string.format("THREAT CLOSE: %s | %dm", closestThreatName, math.floor(closestThreatDist))
            dangerBanner.BackgroundColor3 = Color3.fromRGB(54, 18, 30)
        end
    else
        dangerBanner.Visible = false
    end

    table.sort(active, function(a, b)
        if a.isPriority ~= b.isPriority then return a.isPriority end
        return a.dist < b.dist
    end)

    for idx, e in ipairs(active) do
        local rec = e.rec
        ensureHighlight(rec, e.char, e.col, idx <= MAX_HIGHLIGHTS)

        if State.ShowRadar and rec.RadarDot then
            local delta = e.root.Position - myPos
            local rx = delta:Dot(camRightFlat) / State.RadarRange
            local ry = -delta:Dot(camLookFlat) / State.RadarRange
            local mag = math.sqrt(rx * rx + ry * ry)
            if mag > 0.92 then rx = rx / mag * 0.92; ry = ry / mag * 0.92 end
            rec.RadarDot.Position = UDim2.fromScale(0.5 + rx * 0.46, 0.5 + ry * 0.46)
            rec.RadarDot.BackgroundColor3 = e.col
            rec.RadarDot.Size = e.isPriority and UDim2.fromOffset(9, 9) or UDim2.fromOffset(6, 6)
            rec.RadarDot.Visible = true
        elseif rec.RadarDot then
            rec.RadarDot.Visible = false
        end

        local topScr, onTop = Camera:WorldToViewportPoint(e.topWorld)
        local botScr, onBot = Camera:WorldToViewportPoint(e.botWorld)
        local onScreen = (onTop or onBot) and topScr.Z > 0 and botScr.Z > 0

        if onScreen then
            rec.Arrow.Visible = false

            local boxH = math.clamp(math.abs(botScr.Y - topScr.Y), 14, vp.Y * 0.92)
            local boxW = math.clamp(boxH * 0.56, 10, vp.X * 0.6)
            local cx = (topScr.X + botScr.X) * 0.5
            local topY = math.min(topScr.Y, botScr.Y)

            rec.BoxFrame.Position = UDim2.fromOffset(cx - boxW * 0.5, topY)
            rec.BoxFrame.Size = UDim2.fromOffset(boxW, boxH)
            rec.BoxFrame.Visible = (State.ShowBox or State.ShowInfo or State.ShowHealth)
            rec.BoxStroke.Enabled = State.ShowBox
            rec.BoxStroke.Color = e.col

            rec.InfoLbl.Visible = State.ShowInfo
            if State.ShowInfo then
                local prefix = (e.roleTag and e.roleTag ~= "") and ("[" .. e.roleTag .. "] ") or ""
                local wep = (e.extraWeapon and e.extraWeapon ~= "") and (" (" .. e.extraWeapon .. ")") or ""
                rec.InfoLbl.Text = string.format("%s%s%s | %dm", prefix, e.plr.DisplayName, wep, math.floor(e.dist))
                rec.InfoLbl.TextColor3 = e.isPriority and e.col:Lerp(Color3.new(1, 1, 1), 0.15) or e.col:Lerp(Color3.new(1, 1, 1), 0.35)
            end

            rec.HpBg.Visible = (State.ShowHealth and e.hum ~= nil)
            if State.ShowHealth and e.hum and e.hum.MaxHealth > 0 then
                local pct = math.clamp(e.hum.Health / e.hum.MaxHealth, 0, 1)
                rec.HpFill.Size = UDim2.new(1, 0, pct, 0)
                rec.HpFill.BackgroundColor3 = COLORS.ENEMY:Lerp(COLORS.ALLY, pct)
            end

            if State.ShowHeadDot then
                local hScr, onH = Camera:WorldToViewportPoint(e.headPos)
                rec.HeadDot.Visible = (onH and hScr.Z > 0)
                if rec.HeadDot.Visible then
                    rec.HeadDot.Position = UDim2.fromOffset(hScr.X, hScr.Y)
                    rec.HeadDot.BackgroundColor3 = e.col
                end
            else
                rec.HeadDot.Visible = false
            end

            if rec.Tracer then
                pcall(function()
                    rec.Tracer.Visible = State.ShowTracers
                    if State.ShowTracers then
                        rec.Tracer.From = Vector2.new(cxScr, vp.Y)
                        rec.Tracer.To = Vector2.new(cx, topY + boxH)
                        rec.Tracer.Color = e.col
                    end
                end)
            end

            if rec.LookLine then
                pcall(function()
                    if State.ShowLookLaser and e.isThreat and e.headPart then
                        local startPt = e.headPos
                        local endPt = startPt + e.headPart.CFrame.LookVector * 18
                        local s1, ok1 = Camera:WorldToViewportPoint(startPt)
                        local s2, ok2 = Camera:WorldToViewportPoint(endPt)
                        if s1.Z > 0 and s2.Z > 0 and (ok1 or ok2) then
                            rec.LookLine.From = Vector2.new(s1.X, s1.Y)
                            rec.LookLine.To = Vector2.new(s2.X, s2.Y)
                            rec.LookLine.Color = e.aimingAtMe and COLORS.HUNTER or COLORS.LASER
                            rec.LookLine.Visible = true
                        else
                            rec.LookLine.Visible = false
                        end
                    else
                        rec.LookLine.Visible = false
                    end
                end)
            end

            if State.ShowSkeleton and rec.BoneLines and #rec.BoneLines > 0 then
                local bones = e.char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
                local used = 0
                for bIdx, pair in ipairs(bones) do
                    local bl = rec.BoneLines[bIdx]
                    if bl then
                        local p1 = e.char:FindFirstChild(pair[1])
                        local p2 = e.char:FindFirstChild(pair[2])
                        if p1 and p2 and p1:IsA("BasePart") and p2:IsA("BasePart") then
                            local v1 = Camera:WorldToViewportPoint(p1.Position)
                            local v2 = Camera:WorldToViewportPoint(p2.Position)
                            if v1.Z > 0 and v2.Z > 0 then
                                pcall(function()
                                    bl.From = Vector2.new(v1.X, v1.Y)
                                    bl.To = Vector2.new(v2.X, v2.Y)
                                    bl.Color = e.col
                                    bl.Visible = true
                                end)
                                used = bIdx
                            else
                                pcall(function() bl.Visible = false end)
                            end
                        else
                            pcall(function() bl.Visible = false end)
                        end
                    end
                end
                for bIdx = used + 1, #rec.BoneLines do
                    pcall(function() rec.BoneLines[bIdx].Visible = false end)
                end
            else
                hideBones(rec)
            end
        else
            rec.BoxFrame.Visible = false
            rec.HeadDot.Visible = false
            if rec.Tracer then pcall(function() rec.Tracer.Visible = false end) end
            if rec.LookLine then pcall(function() rec.LookLine.Visible = false end) end
            hideBones(rec)

            if State.ShowArrows and e.isThreat then
                local objSpace = camCF:PointToObjectSpace(e.root.Position)
                local angle = math.atan2(objSpace.Y, objSpace.X)
                local dirX = math.cos(angle)
                local dirY = -math.sin(angle)
                local radX = math.min(vp.X * 0.34, 240)
                local radY = math.min(vp.Y * 0.34, 180)
                rec.Arrow.Position = UDim2.fromOffset(cxScr + dirX * radX, cyScr + dirY * radY)
                rec.Arrow.Rotation = math.deg(math.atan2(dirY, dirX)) + 90
                rec.ArrowL.BackgroundColor3 = e.col
                rec.ArrowR.BackgroundColor3 = e.col
                rec.Arrow.Visible = true
            else
                rec.Arrow.Visible = false
            end
        end
    end
end)

Win:Show()
