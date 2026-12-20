-- KoYoX ESP Universal v4.0 · Tactical Suite (All-Map Smart Role + Radar + Stealth)
-- Hotkeys: [End] = Silent Stealth Toggle ALL | [RightShift / Insert] = Toggle Menu
-- Zero external libraries · Fluid Spring UI · 100% English

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local Teams             = game:GetService("Teams")
local Lighting          = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Camera = workspace.CurrentCamera
local env = (getgenv and getgenv()) or _G

-- Clean up any previous ESP instance automatically on re-execute
for _, k in ipairs({ "__KOYOX_ESP_SHUTDOWN", "__FPS_ESP_SHUTDOWN", "__SH_SHUTDOWN" }) do
    if env and type(env[k]) == "function" then
        pcall(env[k], true)
        env[k] = nil
    end
end
task.wait(0.05)

local State = {
    Alive = true,
    Enabled = true,           -- Hotkey: End (Silent Stealth Toggle)
    UiVisible = true,         -- Hotkey: RightShift / Insert
    ColorMode = "AutoRole",   -- "AutoRole" | "Team" | "EnemyAlly" | "Visibility"
    -- Visuals
    ShowOutline = true,
    OutlineOnly = false,
    ShowInfo = true,
    ShowHealth = true,
    ShowBox = false,
    ShowSkeleton = false,
    ShowHeadDot = false,
    -- Tactical & Radar
    ShowArrows = true,        -- Off-screen threat arrows
    ShowLookLaser = true,     -- Enemy/Hunter look direction laser
    ShowRadar = false,        -- 2D circular mini radar
    DangerAlert = true,       -- Proximity & Aim-at-you warning
    Fullbright = false,       -- Bright visibility / No Fog (auto-restores on OFF/End)
    HideLobby = true,
    HideTeammates = false,
    -- Extras
    ShowTracers = false,
    ShowItems = false,
    MaxDistance = 1500,
    RadarRange = 220,
}

local COLORS = {
    HUNTER   = Color3.fromRGB(255, 59, 48),
    MIMIC    = Color3.fromRGB(255, 45, 85),
    ZOMBIE   = Color3.fromRGB(192, 132, 252),
    SHERIFF  = Color3.fromRGB(56, 189, 248),
    HIDER    = Color3.fromRGB(52, 211, 153),
    LOBBY    = Color3.fromRGB(148, 163, 184),
    ENEMY    = Color3.fromRGB(255, 69, 58),
    ALLY     = Color3.fromRGB(52, 199, 89),
    VISIBLE  = Color3.fromRGB(74, 222, 128),
    HIDDEN   = Color3.fromRGB(255, 69, 58),
    MEDKIT   = Color3.fromRGB(74, 222, 128),
    GUN      = Color3.fromRGB(251, 191, 36),
    LASER    = Color3.fromRGB(251, 146, 60),
}

local FALLBACK_PALETTE = {
    Color3.fromRGB(255, 69, 58),
    Color3.fromRGB(56, 189, 248),
    Color3.fromRGB(250, 204, 21),
    Color3.fromRGB(168, 85, 247),
    Color3.fromRGB(52, 211, 153),
    Color3.fromRGB(251, 146, 60),
    Color3.fromRGB(244, 114, 182),
    Color3.fromRGB(45, 212, 191),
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

local Conns = {}
local EspCache = {}
local ItemEspCache = {}
local HasDrawing = (tostring(typeof(Drawing)) == "table" or type(Drawing) == "table") and pcall(function() return Drawing.new end)

-- ==========================================
-- Fullbright / Lighting Backup & Restore
-- ==========================================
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

-- ==========================================
-- Smart Game & Role Detection Engine
-- ==========================================
local SpinShared = ReplicatedStorage:FindFirstChild("SpinShared")
local SpinRoundState = SpinShared and SpinShared:FindFirstChild("RoundState")
local isSpinAndHide = (SpinRoundState ~= nil)

local function getSpinAttr(name)
    if not SpinRoundState or not SpinRoundState.Parent then
        SpinShared = ReplicatedStorage:FindFirstChild("SpinShared")
        SpinRoundState = SpinShared and SpinShared:FindFirstChild("RoundState")
        isSpinAndHide = (SpinRoundState ~= nil)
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
        if v ~= nil and tostring(v) ~= "" then
            return v
        end
    end
    return nil
end

local function getTeamInfo(plr)
    if plr.Team then
        return plr.Team.Name, plr.Team.TeamColor.Color, plr.Team
    end
    if plr.Neutral == false and plr.TeamColor then
        return plr.TeamColor.Name, plr.TeamColor.Color, plr.TeamColor.Name
    end
    local custom = getCustomAttr(plr, plr.Character, { "Team", "team", "TeamName", "TeamId", "Faction", "Side", "Squad" })
    if custom ~= nil then
        local key = tostring(custom)
        local idx = (hashString(key) % #FALLBACK_PALETTE) + 1
        return key, FALLBACK_PALETTE[idx], key
    end
    return nil, nil, nil
end

local function isLobbyOrSpectator(plr, char)
    if char and (char:GetAttribute("InLobby") == true or char:GetAttribute("Spectating") == true or char:GetAttribute("Eliminated") == true) then
        return true
    end
    if plr:GetAttribute("InLobby") == true or plr:GetAttribute("Spectating") == true then
        return true
    end
    if plr.Team then
        local tn = string.lower(plr.Team.Name)
        if tn == "lobby" or tn == "spectator" or tn == "spectators" or tn == "intermission" then
            return true
        end
    end
    return false
end

local HUNTER_KEYWORDS  = { "murder", "killer", "hunter", "seeker", "shooter", "beast", "impostor", "slasher", "monster", "tagger", "it", "chaser", "predator" }
local ZOMBIE_KEYWORDS  = { "zombie", "infected", "ghoul", "undead" }
local SHERIFF_KEYWORDS = { "sheriff", "detective", "hero", "police", "guard", "cop" }
local KILLER_WEAPONS   = { "knife", "machete", "chainsaw", "scythe", "axe", "hammer", "claw", "dagger", "blade" }
local GUN_WEAPONS      = { "revolver", "pistol", "gun", "rifle", "shotgun", "sniper", "smg", "ak", "glock", "deagle" }

local function matchAny(lowStr, list)
    for _, kw in ipairs(list) do
        if kw == "it" then
            if lowStr == "it" then return true end
        elseif string.find(lowStr, kw, 1, true) then
            return true
        end
    end
    return false
end

local function scanPlayerWeapons(plr, char)
    local killerTool, gunTool = nil, nil
    local function checkName(nm)
        local low = string.lower(nm)
        if not killerTool and matchAny(low, KILLER_WEAPONS) then killerTool = nm end
        if not gunTool and matchAny(low, GUN_WEAPONS) then gunTool = nm end
    end
    if char then
        if char:FindFirstChild("HeldGun") then
            local gAttr = char:GetAttribute("Gun")
            gunTool = (type(gAttr) == "string" and gAttr ~= "") and gAttr or "Gun"
        end
        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Tool") then checkName(ch.Name) end
        end
    end
    local bp = plr:FindFirstChild("Backpack")
    if bp then
        for _, ch in ipairs(bp:GetChildren()) do
            if ch:IsA("Tool") then checkName(ch.Name) end
        end
    end
    return killerTool, gunTool
end

local function resolveSpinAndHideRole(plr, char)
    if char and char:GetAttribute("InLobby") == true then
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
    return "HIDER", COLORS.HIDER, false, nil, false
end

local function resolveGenericRole(plr, char)
    if isLobbyOrSpectator(plr, char) then
        return "LOBBY", COLORS.LOBBY, false, nil, true
    end
    if getCustomAttr(plr, char, { "Zombie", "Infected" }) == true then
        return "ZOMBIE", COLORS.ZOMBIE, true, nil, false
    end
    local hk = getCustomAttr(plr, char, { "IsKiller", "Killer", "Murderer", "IsMurderer", "Seeker", "IsSeeker", "Hunter", "IsHunter", "Beast", "Impostor", "ShooterSlot" })
    if hk ~= nil and hk ~= false then
        return "HUNTER", COLORS.HUNTER, true, nil, false
    end
    local roleAttr = getCustomAttr(plr, char, { "Role", "role", "RoundRole", "PlayerRole", "Class", "Status" })
    if type(roleAttr) == "string" and roleAttr ~= "" then
        local low = string.lower(roleAttr)
        if matchAny(low, ZOMBIE_KEYWORDS) then return "ZOMBIE", COLORS.ZOMBIE, true, nil, false end
        if matchAny(low, HUNTER_KEYWORDS) then return string.upper(roleAttr), COLORS.HUNTER, true, nil, false end
        if matchAny(low, SHERIFF_KEYWORDS) then return string.upper(roleAttr), COLORS.SHERIFF, false, nil, false end
        if low:find("hider", 1, true) or low:find("survivor", 1, true) or low:find("innocent", 1, true) then
            return string.upper(roleAttr), COLORS.HIDER, false, nil, false
        end
    end
    local teamName, teamCol = getTeamInfo(plr)
    if teamName and teamCol then
        local lowT = string.lower(teamName)
        if matchAny(lowT, ZOMBIE_KEYWORDS) then return teamName, COLORS.ZOMBIE, true, nil, false end
        if matchAny(lowT, HUNTER_KEYWORDS) then return teamName, COLORS.HUNTER, true, nil, false end
        return teamName, teamCol, false, nil, false
    end
    local killerTool, gunTool = scanPlayerWeapons(plr, char)
    if killerTool then return "HUNTER", COLORS.HUNTER, true, killerTool, false end
    if gunTool then return "ARMED", COLORS.SHERIFF, true, gunTool, false end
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
    if tName and tCol and tKey ~= nil then
        return tName, tCol, tKey
    end
    if rTag == "ZOMBIE" then return "ZOMBIE TEAM", COLORS.ZOMBIE, "ROLE_ZOMBIE"
    elseif rPrio or rTag == "SHOOTER" or rTag == "MIMIC" or rTag == "HUNTER" then return "HUNTER TEAM", COLORS.HUNTER, "ROLE_HUNTER"
    elseif rTag == "LOBBY" then return "LOBBY", COLORS.LOBBY, "ROLE_LOBBY"
    else return "HIDER TEAM", COLORS.HIDER, "ROLE_HIDER" end
end

local function resolveVisualForPlayer(plr, char, headPos, camPos, myFKey)
    local roleTag, roleCol, isPriority, extraWeapon, isLobby
    if isSpinAndHide then
        roleTag, roleCol, isPriority, extraWeapon, isLobby = resolveSpinAndHideRole(plr, char)
    else
        roleTag, roleCol, isPriority, extraWeapon, isLobby = resolveGenericRole(plr, char)
    end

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
        local eTag = (roleTag and roleTag ~= "" and roleTag ~= "HIDER") and ("ENEMY · " .. roleTag) or "ENEMY"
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

-- ==========================================
-- Overlay ScreenGui (Silent Stealth · Zero Toasts)
-- ==========================================
local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
local guiParent = (okGh and gh) or LocalPlayer:WaitForChild("PlayerGui")

for _, name in ipairs({ "KoYoX_ESP_Universal_Overlay", "KoYoX_ESP_Universal_UI", "FPS_PlayerESP_Overlay", "FPS_PlayerESP_UI", "KoYoX_SpinHide_Overlay", "KoYoX_SpinHide_UI" }) do
    local old = guiParent:FindFirstChild(name)
    if old then pcall(function() old:Destroy() end) end
end

local OverlayGui = Instance.new("ScreenGui")
OverlayGui.Name = "KoYoX_ESP_Universal_Overlay"
OverlayGui.IgnoreGuiInset = true
OverlayGui.ResetOnSpawn = false
OverlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
OverlayGui.DisplayOrder = 100000
OverlayGui.Parent = guiParent

-- ==========================================
-- Danger Proximity Alert Banner (Silent Auto-Hide on End)
-- ==========================================
local dangerBanner = Instance.new("Frame", OverlayGui)
dangerBanner.Name = "DangerAlert"
dangerBanner.AnchorPoint = Vector2.new(0.5, 0)
dangerBanner.Position = UDim2.new(0.5, 0, 0, 56)
dangerBanner.Size = UDim2.fromOffset(250, 28)
dangerBanner.BackgroundColor3 = Color3.fromRGB(45, 10, 16)
dangerBanner.BackgroundTransparency = 0.14
dangerBanner.BorderSizePixel = 0
dangerBanner.Visible = false
Instance.new("UICorner", dangerBanner).CornerRadius = UDim.new(1, 0)
local dangerStroke = Instance.new("UIStroke", dangerBanner)
dangerStroke.Color = COLORS.HUNTER
dangerStroke.Thickness = 1.5

local dangerLbl = Instance.new("TextLabel", dangerBanner)
dangerLbl.Size = UDim2.fromScale(1, 1)
dangerLbl.BackgroundTransparency = 1
dangerLbl.Font = Enum.Font.GothamBlack
dangerLbl.TextSize = 11
dangerLbl.TextColor3 = Color3.fromRGB(254, 202, 202)
dangerLbl.Text = "⚠ THREAT NEARBY"

-- ==========================================
-- 2D Circular Mini Radar (Draggable, Hides on End)
-- ==========================================
local RADAR_SIZE = 148
local radarFrame = Instance.new("Frame", OverlayGui)
radarFrame.Name = "MiniRadar"
radarFrame.Position = UDim2.new(0, 22, 1, -(RADAR_SIZE + 22))
radarFrame.Size = UDim2.fromOffset(RADAR_SIZE, RADAR_SIZE)
radarFrame.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
radarFrame.BackgroundTransparency = 0.16
radarFrame.BorderSizePixel = 0
radarFrame.ClipsDescendants = true
radarFrame.Active = true
radarFrame.Visible = false
Instance.new("UICorner", radarFrame).CornerRadius = UDim.new(1, 0)
local rBorder = Instance.new("UIStroke", radarFrame)
rBorder.Color = Color3.fromRGB(139, 92, 246)
rBorder.Thickness = 1.4
rBorder.Transparency = 0.35

-- Radar concentric ring & crosshairs
local rRing = Instance.new("Frame", radarFrame)
rRing.AnchorPoint = Vector2.new(0.5, 0.5)
rRing.Position = UDim2.fromScale(0.5, 0.5)
rRing.Size = UDim2.fromScale(0.52, 0.52)
rRing.BackgroundTransparency = 1
Instance.new("UICorner", rRing).CornerRadius = UDim.new(1, 0)
local rRingSt = Instance.new("UIStroke", rRing)
rRingSt.Color = Color3.new(1, 1, 1)
rRingSt.Transparency = 0.88

local rLineH = Instance.new("Frame", radarFrame)
rLineH.AnchorPoint = Vector2.new(0, 0.5)
rLineH.Position = UDim2.fromScale(0, 0.5)
rLineH.Size = UDim2.new(1, 0, 0, 1)
rLineH.BackgroundColor3 = Color3.new(1, 1, 1)
rLineH.BackgroundTransparency = 0.90
rLineH.BorderSizePixel = 0

local rLineV = Instance.new("Frame", radarFrame)
rLineV.AnchorPoint = Vector2.new(0.5, 0)
rLineV.Position = UDim2.fromScale(0.5, 0)
rLineV.Size = UDim2.new(0, 1, 1, 0)
rLineV.BackgroundColor3 = Color3.new(1, 1, 1)
rLineV.BackgroundTransparency = 0.90
rLineV.BorderSizePixel = 0

local rSelfDot = Instance.new("TextLabel", radarFrame)
rSelfDot.AnchorPoint = Vector2.new(0.5, 0.5)
rSelfDot.Position = UDim2.fromScale(0.5, 0.5)
rSelfDot.Size = UDim2.fromOffset(14, 14)
rSelfDot.BackgroundTransparency = 1
rSelfDot.Font = Enum.Font.GothamBlack
rSelfDot.TextSize = 11
rSelfDot.TextColor3 = Color3.new(1, 1, 1)
rSelfDot.Text = "▲"
rSelfDot.ZIndex = 5

-- Draggable Radar
do
    local drag, dStart, sPos
    radarFrame.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = true; dStart = inp.Position; sPos = radarFrame.Position
        end
    end)
    Conns.radarMove = UserInputService.InputChanged:Connect(function(inp)
        if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dStart
            radarFrame.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
        end
    end)
    Conns.radarEnd = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end)
end

-- ==========================================
-- Player ESP Lifecycle (Box, Chams, Arrow, Radar Dot, Look Laser, Skeleton)
-- ==========================================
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

    local box = Instance.new("Frame", OverlayGui)
    box.Name = "Box_" .. plr.Name
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Visible = false

    local boxStroke = Instance.new("UIStroke", box)
    boxStroke.Thickness = 1.6
    boxStroke.Color = COLORS.ENEMY
    boxStroke.Transparency = 0.05

    local hpBg = Instance.new("Frame", box)
    hpBg.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    hpBg.BackgroundTransparency = 0.25
    hpBg.BorderSizePixel = 0
    hpBg.Position = UDim2.new(0, -6, 0, 0)
    hpBg.Size = UDim2.new(0, 3, 1, 0)

    local hpFill = Instance.new("Frame", hpBg)
    hpFill.BackgroundColor3 = COLORS.ALLY
    hpFill.BorderSizePixel = 0
    hpFill.AnchorPoint = Vector2.new(0, 1)
    hpFill.Position = UDim2.new(0, 0, 1, 0)
    hpFill.Size = UDim2.new(1, 0, 1, 0)

    local infoLbl = Instance.new("TextLabel", box)
    infoLbl.BackgroundTransparency = 1
    infoLbl.AnchorPoint = Vector2.new(0.5, 1)
    infoLbl.Position = UDim2.new(0.5, 0, 0, -3)
    infoLbl.Size = UDim2.fromOffset(260, 16)
    infoLbl.Font = Enum.Font.GothamBold
    infoLbl.TextSize = 12
    infoLbl.TextColor3 = Color3.new(1, 1, 1)
    infoLbl.TextStrokeColor3 = Color3.new(0, 0, 0)
    infoLbl.TextStrokeTransparency = 0.18
    infoLbl.Text = plr.DisplayName

    local headDot = Instance.new("Frame", OverlayGui)
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.Size = UDim2.fromOffset(6, 6)
    headDot.BackgroundColor3 = COLORS.ENEMY
    headDot.BorderSizePixel = 0
    headDot.Visible = false
    Instance.new("UICorner", headDot).CornerRadius = UDim.new(1, 0)

    -- Off-screen Threat Arrow
    local arrow = Instance.new("Frame", OverlayGui)
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Size = UDim2.fromOffset(30, 30)
    arrow.BackgroundTransparency = 1
    arrow.Visible = false
    local arrowTri = Instance.new("TextLabel", arrow)
    arrowTri.Name = "Tri"
    arrowTri.Size = UDim2.fromScale(1, 1)
    arrowTri.BackgroundTransparency = 1
    arrowTri.Font = Enum.Font.GothamBlack
    arrowTri.TextSize = 18
    arrowTri.TextColor3 = COLORS.HUNTER
    arrowTri.TextStrokeColor3 = Color3.new(0, 0, 0)
    arrowTri.TextStrokeTransparency = 0.25
    arrowTri.Text = "▲"

    -- 2D Radar Dot
    local rDot = Instance.new("Frame", radarFrame)
    rDot.AnchorPoint = Vector2.new(0.5, 0.5)
    rDot.Size = UDim2.fromOffset(7, 7)
    rDot.BackgroundColor3 = COLORS.ENEMY
    rDot.BorderSizePixel = 0
    rDot.Visible = false
    rDot.ZIndex = 4
    Instance.new("UICorner", rDot).CornerRadius = UDim.new(1, 0)

    local boneLines = {}
    if HasDrawing then
        for _ = 1, 14 do
            local bl = makeDrawingLine(1.4, 0.85)
            if bl then table.insert(boneLines, bl) end
        end
    end

    EspCache[plr] = {
        Highlight = nil,
        BoxFrame = box,
        BoxStroke = boxStroke,
        HpBg = hpBg,
        HpFill = hpFill,
        InfoLbl = infoLbl,
        HeadDot = headDot,
        Arrow = arrow,
        ArrowTri = arrowTri,
        RadarDot = rDot,
        Tracer = makeDrawingLine(1.3, 0.80),
        LookLine = makeDrawingLine(1.8, 0.90),
        BoneLines = boneLines,
    }
end

local function hideBones(rec)
    if rec.BoneLines then
        for _, bl in ipairs(rec.BoneLines) do
            pcall(function() bl.Visible = false end)
        end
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
        hl.Name = "KoYoX_Univ_Outline"
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = char
        hl.Parent = OverlayGui
        rec.Highlight = hl
    end
    rec.Highlight.FillColor = col
    rec.Highlight.OutlineColor = col
    rec.Highlight.FillTransparency = State.OutlineOnly and 1.0 or 0.76
    rec.Highlight.OutlineTransparency = 0.0
    rec.Highlight.Enabled = true
end

for _, p in ipairs(Players:GetPlayers()) do createPlayerEsp(p) end
Conns.pAdd = Players.PlayerAdded:Connect(createPlayerEsp)
Conns.pRem = Players.PlayerRemoving:Connect(destroyPlayerEsp)

-- ==========================================
-- Map Items ESP (Medkits / Dropped Guns)
-- ==========================================
local function clearItemEsp()
    for inst, bb in pairs(ItemEspCache) do
        pcall(function() bb:Destroy() end)
        ItemEspCache[inst] = nil
    end
end

local function syncItemEsp()
    if not State.Enabled or not State.ShowItems then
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
            bb.Name = "KoYoX_Univ_Item"
            bb.Adornee = adornee
            bb.Size = UDim2.fromOffset(132, 22)
            bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
            bb.AlwaysOnTop = true
            bb.LightInfluence = 0
            local lbl = Instance.new("TextLabel", bb)
            lbl.Name = "Lbl"
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
            lbl.BackgroundTransparency = 0.25
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 10
            lbl.TextColor3 = col
            Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 5)
            bb.Parent = OverlayGui
            ItemEspCache[inst] = bb
        end
        local lbl = bb:FindFirstChild("Lbl")
        if lbl and lbl:IsA("TextLabel") then
            lbl.Text = string.format("%s · %s", label, distTxt)
        end
    end

    for _, m in ipairs(CollectionService:GetTagged("Medkit")) do
        if m.Parent and m:IsDescendantOf(workspace) then attachItem(m, "MEDKIT", COLORS.MEDKIT) end
    end
    for _, folderName in ipairs({ "FloorGuns", "DroppedGuns", "GunDrop", "Drops", "Weapons" }) do
        local f = workspace:FindFirstChild(folderName)
        if f then
            for _, g in ipairs(f:GetChildren()) do attachItem(g, "GUN: " .. g.Name, COLORS.GUN) end
        end
    end
    local gd = workspace:FindFirstChild("GunDrop", true)
    if gd and (gd:IsA("BasePart") or gd:IsA("Model")) then attachItem(gd, "GUN DROP", COLORS.GUN) end

    for inst, bb in pairs(ItemEspCache) do
        if not seen[inst] then
            pcall(function() bb:Destroy() end)
            ItemEspCache[inst] = nil
        end
    end
end

-- ==========================================
-- RenderStepped Tactical ESP Loop
-- ==========================================
local MAX_HIGHLIGHTS = 30
local lastItemSync = 0
local lastFbCheck = 0

Conns.render = RunService.RenderStepped:Connect(function()
    if not State.Alive then return end
    Camera = workspace.CurrentCamera
    if not Camera then return end

    local now = os.clock()
    if (now - lastFbCheck) >= 0.4 then
        lastFbCheck = now
        applyFullbright(State.Enabled and State.Fullbright)
    end
    if (now - lastItemSync) >= 0.45 then
        lastItemSync = now
        pcall(syncItemEsp)
    end

    if not State.Enabled then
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

    -- Compute LocalPlayer's faction once per frame
    local myRoleTag, myRoleCol, myPrio
    if isSpinAndHide then
        myRoleTag, myRoleCol, myPrio = resolveSpinAndHideRole(LocalPlayer, myChar)
    else
        myRoleTag, myRoleCol, myPrio = resolveGenericRole(LocalPlayer, myChar)
    end
    local _, _, myFKey = getFactionFor(LocalPlayer, myRoleTag, myRoleCol, myPrio)

    -- Camera horizontal yaw basis for 2D Radar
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
            hideRecord(rec)
            continue
        end
        local dist = (root.Position - camPos).Magnitude
        if dist > State.MaxDistance then
            hideRecord(rec)
            continue
        end

        local topWorld, botWorld, headPos, headPart = getCharacterBounds(char, root)
        local roleTag, col, isPriority, extraWeapon, isLobby, sameSide, hideByMode, isThreat =
            resolveVisualForPlayer(plr, char, headPos, camPos, myFKey)

        if (isLobby and State.HideLobby) or hideByMode or (State.HideTeammates and sameSide) then
            hideRecord(rec)
            continue
        end

        -- Danger Proximity & Aiming-At-You detection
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

    -- Danger Alert Banner update
    if State.DangerAlert and (closestThreatDist <= 38 or closestThreatAiming) then
        dangerBanner.Visible = true
        local pulse = 0.25 + math.abs(math.sin(now * 6.5)) * 0.65
        dangerStroke.Transparency = 1 - pulse
        if closestThreatAiming then
            dangerLbl.Text = string.format("⚠ %s AIMING AT YOU · %dm", closestThreatName, math.floor(closestThreatDist))
            dangerBanner.BackgroundColor3 = Color3.fromRGB(80, 12, 20)
        else
            dangerLbl.Text = string.format("⚠ THREAT CLOSE: %s · %dm", closestThreatName, math.floor(closestThreatDist))
            dangerBanner.BackgroundColor3 = Color3.fromRGB(48, 12, 18)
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

        -- 2D Mini Radar Blip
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
                rec.InfoLbl.Text = string.format("%s%s%s · %dm", prefix, e.plr.DisplayName, wep, math.floor(e.dist))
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

            -- Look Direction Laser (for Threats / Hunters)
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

            -- Skeleton / Bone ESP (R15 & R6)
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

            -- Off-Screen Threat Arrow (orbits screen center pointing toward off-screen threats!)
            if State.ShowArrows and e.isThreat then
                local objSpace = camCF:PointToObjectSpace(e.root.Position)
                local angle = math.atan2(objSpace.Y, objSpace.X)
                -- Note: in screen space, +X is right, -Y is up; objSpace +X is right, +Y is up
                local dirX = math.cos(angle)
                local dirY = -math.sin(angle)
                local radX = math.min(vp.X * 0.34, 240)
                local radY = math.min(vp.Y * 0.34, 180)
                rec.Arrow.Position = UDim2.fromOffset(cxScr + dirX * radX, cyScr + dirY * radY)
                rec.Arrow.Rotation = math.deg(math.atan2(dirY, dirX)) + 90
                rec.ArrowTri.TextColor3 = e.col
                rec.Arrow.Visible = true
            else
                rec.Arrow.Visible = false
            end
        end
    end
end)

-- ==========================================
-- Pro Tactical Obsidian Glass UI (v4.0 · Fluid Spring Physics, Zero External Lib)
-- ==========================================
local UiGui = Instance.new("ScreenGui")
UiGui.Name = "KoYoX_ESP_Universal_UI"
UiGui.IgnoreGuiInset = true
UiGui.ResetOnSpawn = false
UiGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
UiGui.DisplayOrder = 100001
UiGui.Parent = guiParent

local isClosing = false
local root, rootScale, miniPill, pillScale

local function bindSpring(btn, targetScaleObj, hoverScale, pressScale)
    local sc = targetScaleObj or btn:FindFirstChildOfClass("UIScale")
    if not sc then
        sc = Instance.new("UIScale")
        sc.Scale = 1
        sc.Parent = btn
    end
    local hS = hoverScale or 1.04
    local pS = pressScale or 0.94
    local hovering = false
    btn.MouseEnter:Connect(function()
        hovering = true
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = hS }):Play()
    end)
    btn.MouseLeave:Connect(function()
        hovering = false
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
    end)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = pS }):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hovering and hS or 1.0 }):Play()
    end)
    return sc
end

local function shutdown(instant)
    if not State.Alive or isClosing then return end
    isClosing = true
    applyFullbright(false)
    local function finishCleanup()
        State.Alive = false
        State.Enabled = false
        for _, c in pairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns)
        for plr in pairs(EspCache) do destroyPlayerEsp(plr) end
        clearItemEsp()
        if OverlayGui then pcall(function() OverlayGui:Destroy() end) end
        if UiGui then pcall(function() UiGui:Destroy() end) end
        if env then
            if env.__KOYOX_ESP_SHUTDOWN == shutdown then env.__KOYOX_ESP_SHUTDOWN = nil end
            if env.__FPS_ESP_SHUTDOWN == shutdown then env.__FPS_ESP_SHUTDOWN = nil end
        end
    end
    if instant or not root or not rootScale then
        finishCleanup()
        return
    end
    TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
    TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
    if miniPill and pillScale then
        TweenService:Create(pillScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.8 }):Play()
    end
    task.delay(0.19, finishCleanup)
end
if env then
    env.__KOYOX_ESP_SHUTDOWN = shutdown
    env.__FPS_ESP_SHUTDOWN = shutdown
end

local logoUri = nil
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/ShinobiOrigins/koyox_logo.png", "KoYoX/StandupRight/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then logoUri = u; break end
            end
        end
    end
end

local WIN_W, WIN_H = 388, 496
local isMinimized = false

root = Instance.new("Frame", UiGui)
root.Name = "MainPanel"
root.Size = UDim2.fromOffset(WIN_W, WIN_H)
root.Position = UDim2.new(0, 24, 0.5, -math.floor(WIN_H * 0.5) + 14)
root.BackgroundColor3 = Color3.fromRGB(11, 13, 21)
root.BackgroundTransparency = 0.04
root.BorderSizePixel = 0
root.ClipsDescendants = true
root.Active = true
Instance.new("UICorner", root).CornerRadius = UDim.new(0, 12)

rootScale = Instance.new("UIScale", root)
rootScale.Scale = 0.88
TweenService:Create(rootScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
TweenService:Create(root, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Position = UDim2.new(0, 24, 0.5, -math.floor(WIN_H * 0.5)),
}):Play()

local rootStroke = Instance.new("UIStroke", root)
rootStroke.Color = Color3.fromRGB(148, 163, 184)
rootStroke.Transparency = 0.80
rootStroke.Thickness = 1.1

local topAccent = Instance.new("Frame", root)
topAccent.Size = UDim2.new(1, 0, 0, 2)
topAccent.BorderSizePixel = 0
topAccent.BackgroundColor3 = Color3.new(1, 1, 1)
local accentGrad = Instance.new("UIGradient", topAccent)
accentGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(168, 85, 247)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(99, 102, 241)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(56, 189, 248)),
})

-- Header Bar
local header = Instance.new("Frame", root)
header.Position = UDim2.fromOffset(0, 2)
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(16, 19, 30)
header.BorderSizePixel = 0

local hdrDiv = Instance.new("Frame", header)
hdrDiv.Position = UDim2.new(0, 0, 1, -1)
hdrDiv.Size = UDim2.new(1, 0, 0, 1)
hdrDiv.BackgroundColor3 = Color3.new(1, 1, 1)
hdrDiv.BackgroundTransparency = 0.92
hdrDiv.BorderSizePixel = 0

local brandX = 12
if logoUri then
    local logoImg = Instance.new("ImageLabel", header)
    logoImg.Position = UDim2.fromOffset(10, 7)
    logoImg.Size = UDim2.fromOffset(48, 28)
    logoImg.BackgroundTransparency = 1
    logoImg.Image = logoUri
    logoImg.ScaleType = Enum.ScaleType.Fit
    brandX = 64
end

local titleLbl = Instance.new("TextLabel", header)
titleLbl.BackgroundTransparency = 1
titleLbl.Position = UDim2.fromOffset(brandX, 11)
titleLbl.Size = UDim2.fromOffset(118, 20)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 13
titleLbl.TextColor3 = Color3.fromRGB(244, 246, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "ESP UNIVERSAL"

local verBadge = Instance.new("TextLabel", header)
verBadge.Position = UDim2.fromOffset(brandX + 112, 13)
verBadge.Size = UDim2.fromOffset(30, 16)
verBadge.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
verBadge.BackgroundTransparency = 0.22
verBadge.Font = Enum.Font.GothamBold
verBadge.TextSize = 9
verBadge.TextColor3 = Color3.fromRGB(237, 233, 254)
verBadge.Text = "v4.0"
Instance.new("UICorner", verBadge).CornerRadius = UDim.new(0, 5)

local powerBtn = Instance.new("TextButton", header)
powerBtn.AnchorPoint = Vector2.new(1, 0.5)
powerBtn.Position = UDim2.new(1, -64, 0.5, 0)
powerBtn.Size = UDim2.fromOffset(78, 22)
powerBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
powerBtn.Font = Enum.Font.GothamBold
powerBtn.TextSize = 10
powerBtn.TextColor3 = Color3.new(1, 1, 1)
powerBtn.Text = "● ESP ON"
powerBtn.AutoButtonColor = false
powerBtn.BorderSizePixel = 0
Instance.new("UICorner", powerBtn).CornerRadius = UDim.new(1, 0)
bindSpring(powerBtn, nil, 1.06, 0.92)

local minBtn = Instance.new("TextButton", header)
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -36, 0.5, 0)
minBtn.Size = UDim2.fromOffset(22, 22)
minBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 54)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 13
minBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
minBtn.Text = "−"
minBtn.AutoButtonColor = false
minBtn.BorderSizePixel = 0
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
bindSpring(minBtn, nil, 1.08, 0.90)

local closeBtn = Instance.new("TextButton", header)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.BackgroundColor3 = Color3.fromRGB(44, 32, 42)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.TextColor3 = Color3.fromRGB(248, 180, 180)
closeBtn.Text = "×"
closeBtn.AutoButtonColor = false
closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
bindSpring(closeBtn, nil, 1.08, 0.90)
closeBtn.MouseEnter:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(220, 38, 38), TextColor3 = Color3.new(1, 1, 1) }):Play() end)
closeBtn.MouseLeave:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(44, 32, 42), TextColor3 = Color3.fromRGB(248, 180, 180) }):Play() end)
closeBtn.MouseButton1Click:Connect(function() shutdown(false) end)

-- Floating Compact Pill
miniPill = Instance.new("TextButton", UiGui)
miniPill.Name = "KoYoX_ESP_Pill"
miniPill.AnchorPoint = Vector2.new(0.5, 0)
miniPill.Position = UDim2.new(0.5, 0, 0, 14)
miniPill.Size = UDim2.fromOffset(186, 30)
miniPill.BackgroundColor3 = Color3.fromRGB(13, 15, 25)
miniPill.BackgroundTransparency = 0.08
miniPill.Font = Enum.Font.GothamBold
miniPill.TextSize = 11
miniPill.TextColor3 = Color3.fromRGB(241, 245, 249)
miniPill.Text = "● KoYoX ESP · ON"
miniPill.AutoButtonColor = false
miniPill.BorderSizePixel = 0
miniPill.Visible = false
Instance.new("UICorner", miniPill).CornerRadius = UDim.new(1, 0)
pillScale = bindSpring(miniPill, nil, 1.05, 0.94)
local pillStroke = Instance.new("UIStroke", miniPill)
pillStroke.Color = Color3.fromRGB(52, 211, 153)
pillStroke.Thickness = 1.3
pillStroke.Transparency = 0.25

local function syncPowerVisual()
    local on = (State.Enabled == true)
    TweenService:Create(powerBtn, TweenInfo.new(0.16), {
        BackgroundColor3 = on and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(220, 38, 38),
    }):Play()
    powerBtn.Text = on and "● ESP ON" or "○ ESP OFF"
    miniPill.Text = on and "● KoYoX ESP · ON" or "○ KoYoX ESP · OFF"
    pillStroke.Color = on and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(239, 68, 68)
    if not on then applyFullbright(false) end
end

powerBtn.MouseButton1Click:Connect(function()
    State.Enabled = not State.Enabled
    syncPowerVisual()
end)

local function setMinimized(m)
    isMinimized = (m == true)
    if isMinimized then
        TweenService:Create(rootScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
        task.delay(0.16, function()
            if isMinimized and State.Alive then
                root.Visible = false
                miniPill.Visible = State.UiVisible and State.Enabled
            end
        end)
    else
        miniPill.Visible = false
        root.Visible = State.UiVisible
        rootScale.Scale = 0.88
        TweenService:Create(rootScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end
end

minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
miniPill.MouseButton1Click:Connect(function() setMinimized(false) end)

-- Draggable Header
do
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = inp.Position; startPos = root.Position
        end
    end)
    Conns.dragMove = UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dragStart
            root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    Conns.dragEnd = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
end

-- Live Tactical Telemetry Strip
local teleStrip = Instance.new("Frame", root)
teleStrip.Position = UDim2.fromOffset(12, 52)
teleStrip.Size = UDim2.new(1, -24, 0, 34)
teleStrip.BackgroundColor3 = Color3.fromRGB(18, 21, 34)
teleStrip.BorderSizePixel = 0
Instance.new("UICorner", teleStrip).CornerRadius = UDim.new(0, 8)
local teleStroke = Instance.new("UIStroke", teleStrip)
teleStroke.Color = Color3.new(1, 1, 1)
teleStroke.Transparency = 0.92

local teleDot = Instance.new("Frame", teleStrip)
teleDot.AnchorPoint = Vector2.new(0, 0.5)
teleDot.Position = UDim2.new(0, 10, 0.5, 0)
teleDot.Size = UDim2.fromOffset(8, 8)
teleDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
teleDot.BorderSizePixel = 0
Instance.new("UICorner", teleDot).CornerRadius = UDim.new(1, 0)

local teleMain = Instance.new("TextLabel", teleStrip)
teleMain.BackgroundTransparency = 1
teleMain.Position = UDim2.fromOffset(24, 3)
teleMain.Size = UDim2.new(1, -86, 0, 15)
teleMain.Font = Enum.Font.GothamBold
teleMain.TextSize = 11
teleMain.TextColor3 = Color3.fromRGB(241, 245, 249)
teleMain.TextXAlignment = Enum.TextXAlignment.Left
teleMain.TextTruncate = Enum.TextTruncate.AtEnd
teleMain.Text = "Smart Role Detector Active"

local teleSub = Instance.new("TextLabel", teleStrip)
teleSub.BackgroundTransparency = 1
teleSub.Position = UDim2.fromOffset(24, 17)
teleSub.Size = UDim2.new(1, -86, 0, 13)
teleSub.Font = Enum.Font.Gotham
teleSub.TextSize = 9
teleSub.TextColor3 = Color3.fromRGB(148, 163, 184)
teleSub.TextXAlignment = Enum.TextXAlignment.Left
teleSub.TextTruncate = Enum.TextTruncate.AtEnd
teleSub.Text = "Scanning..."

local teleCount = Instance.new("TextLabel", teleStrip)
teleCount.AnchorPoint = Vector2.new(1, 0.5)
teleCount.Position = UDim2.new(1, -8, 0.5, 0)
teleCount.Size = UDim2.fromOffset(52, 20)
teleCount.BackgroundColor3 = Color3.fromRGB(28, 33, 50)
teleCount.Font = Enum.Font.GothamBold
teleCount.TextSize = 10
teleCount.TextColor3 = Color3.fromRGB(196, 181, 253)
teleCount.Text = "0 PLR"
Instance.new("UICorner", teleCount).CornerRadius = UDim.new(0, 6)

-- Segmented 4-Mode Bar with Fluid Sliding Indicator
local modeBar = Instance.new("Frame", root)
modeBar.Position = UDim2.fromOffset(12, 92)
modeBar.Size = UDim2.new(1, -24, 0, 32)
modeBar.BackgroundColor3 = Color3.fromRGB(17, 20, 32)
modeBar.BorderSizePixel = 0
Instance.new("UICorner", modeBar).CornerRadius = UDim.new(0, 8)
local mbStroke = Instance.new("UIStroke", modeBar)
mbStroke.Color = Color3.new(1, 1, 1)
mbStroke.Transparency = 0.93

local modeInner = Instance.new("Frame", modeBar)
modeInner.Position = UDim2.fromOffset(3, 3)
modeInner.Size = UDim2.new(1, -6, 1, -6)
modeInner.BackgroundTransparency = 1

local modeSliderPill = Instance.new("Frame", modeInner)
modeSliderPill.Size = UDim2.new(0.25, -2, 1, 0)
modeSliderPill.Position = UDim2.new(0, 1, 0, 0)
modeSliderPill.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
modeSliderPill.BackgroundTransparency = 0.08
modeSliderPill.BorderSizePixel = 0
modeSliderPill.ZIndex = 1
Instance.new("UICorner", modeSliderPill).CornerRadius = UDim.new(0, 6)

local modeBtns = {}
local MODE_OPTS = {
    { Key = "AutoRole",   Label = "Auto Role",  Col = Color3.fromRGB(239, 68, 68) },
    { Key = "Team",       Label = "Teams",      Col = Color3.fromRGB(139, 92, 246) },
    { Key = "EnemyAlly",  Label = "Enemy",      Col = Color3.fromRGB(245, 158, 11) },
    { Key = "Visibility", Label = "Vis Check",  Col = Color3.fromRGB(16, 185, 129) },
}

local function styleModes(instant)
    for idx, o in ipairs(MODE_OPTS) do
        local b = modeBtns[o.Key]
        if b then
            local active = (State.ColorMode == o.Key)
            b.TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(156, 169, 192)
            if active then
                local targetPos = UDim2.new((idx - 1) * 0.25, 1, 0, 0)
                if instant then
                    modeSliderPill.Position = targetPos
                    modeSliderPill.BackgroundColor3 = o.Col
                else
                    TweenService:Create(modeSliderPill, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                        Position = targetPos,
                        BackgroundColor3 = o.Col,
                    }):Play()
                end
            end
        end
    end
end

for idx, o in ipairs(MODE_OPTS) do
    local b = Instance.new("TextButton", modeInner)
    b.Position = UDim2.new((idx - 1) * 0.25, 0, 0, 0)
    b.Size = UDim2.new(0.25, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.Text = o.Label
    b.ZIndex = 2
    modeBtns[o.Key] = b
    bindSpring(b, nil, 1.05, 0.93)
    b.MouseButton1Click:Connect(function()
        State.ColorMode = o.Key
        styleModes(false)
    end)
end
styleModes(true)

-- 2-Column Tactile Toggle Grid (VISUALS 7 | TACTICAL & RADAR 7)
local colsHost = Instance.new("Frame", root)
colsHost.Position = UDim2.fromOffset(12, 130)
colsHost.Size = UDim2.new(1, -24, 0, 250)
colsHost.BackgroundTransparency = 1

local function createCol(xPos, headerTitle)
    local col = Instance.new("Frame", colsHost)
    col.Position = xPos
    col.Size = UDim2.new(0.5, -4, 1, 0)
    col.BackgroundColor3 = Color3.fromRGB(17, 20, 32)
    col.BorderSizePixel = 0
    Instance.new("UICorner", col).CornerRadius = UDim.new(0, 9)
    local cs = Instance.new("UIStroke", col)
    cs.Color = Color3.new(1, 1, 1)
    cs.Transparency = 0.93

    local hdr = Instance.new("TextLabel", col)
    hdr.Position = UDim2.fromOffset(10, 6)
    hdr.Size = UDim2.new(1, -20, 0, 13)
    hdr.BackgroundTransparency = 1
    hdr.Font = Enum.Font.GothamBlack
    hdr.TextSize = 9
    hdr.TextColor3 = Color3.fromRGB(139, 152, 178)
    hdr.TextXAlignment = Enum.TextXAlignment.Left
    hdr.Text = headerTitle

    local list = Instance.new("Frame", col)
    list.Position = UDim2.fromOffset(6, 22)
    list.Size = UDim2.new(1, -12, 1, -26)
    list.BackgroundTransparency = 1
    local lay = Instance.new("UIListLayout", list)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Padding = UDim.new(0, 4)
    return list
end

local leftList  = createCol(UDim2.new(0, 0, 0, 0), "VISUALS")
local rightList = createCol(UDim2.new(0.5, 4, 0, 0), "TACTICAL & RADAR")

local function addTileToggle(parentList, order, labelText, defaultVal, accentCol, cb, customSize)
    local on = (defaultVal == true)
    local colAccent = accentCol or Color3.fromRGB(139, 92, 246)

    local tile = Instance.new("TextButton", parentList)
    tile.LayoutOrder = order
    tile.Size = customSize or UDim2.new(1, 0, 0, 28)
    tile.BackgroundColor3 = on and Color3.fromRGB(26, 31, 48) or Color3.fromRGB(21, 24, 37)
    tile.BorderSizePixel = 0
    tile.Text = ""
    tile.AutoButtonColor = false
    Instance.new("UICorner", tile).CornerRadius = UDim.new(0, 6)

    local bar = Instance.new("Frame", tile)
    bar.Position = UDim2.fromOffset(0, 5)
    bar.Size = UDim2.new(0, 3, 1, -10)
    bar.BackgroundColor3 = on and colAccent or Color3.fromRGB(55, 65, 85)
    bar.BorderSizePixel = 0
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local lbl = Instance.new("TextLabel", tile)
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(1, -44, 1, 0)
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 11
    lbl.TextColor3 = on and Color3.fromRGB(241, 245, 249) or Color3.fromRGB(156, 169, 192)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Text = labelText

    local track = Instance.new("Frame", tile)
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, -8, 0.5, 0)
    track.Size = UDim2.fromOffset(28, 15)
    track.BackgroundColor3 = on and colAccent or Color3.fromRGB(46, 53, 74)
    track.BorderSizePixel = 0
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", track)
    knob.Size = UDim2.fromOffset(11, 11)
    knob.Position = UDim2.fromOffset(on and 15 or 2, 2)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local tileStroke = Instance.new("UIStroke", tile)
    tileStroke.Color = on and colAccent or Color3.new(1, 1, 1)
    tileStroke.Transparency = on and 0.72 or 0.94
    tileStroke.Thickness = 1

    bindSpring(tile, nil, 1.02, 0.96)

    local function setState(v)
        on = (v == true)
        TweenService:Create(tile, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundColor3 = on and Color3.fromRGB(26, 31, 48) or Color3.fromRGB(21, 24, 37) }):Play()
        TweenService:Create(tileStroke, TweenInfo.new(0.18), { Color = on and colAccent or Color3.new(1, 1, 1), Transparency = on and 0.72 or 0.94 }):Play()
        TweenService:Create(bar, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundColor3 = on and colAccent or Color3.fromRGB(55, 65, 85) }):Play()
        TweenService:Create(track, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundColor3 = on and colAccent or Color3.fromRGB(46, 53, 74) }):Play()
        TweenService:Create(knob, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(on and 15 or 2, 2) }):Play()
        lbl.TextColor3 = on and Color3.fromRGB(241, 245, 249) or Color3.fromRGB(156, 169, 192)
    end

    tile.MouseEnter:Connect(function()
        TweenService:Create(tile, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(32, 38, 58) }):Play()
        TweenService:Create(tileStroke, TweenInfo.new(0.12), { Transparency = on and 0.45 or 0.84 }):Play()
    end)
    tile.MouseLeave:Connect(function()
        TweenService:Create(tile, TweenInfo.new(0.14), { BackgroundColor3 = on and Color3.fromRGB(26, 31, 48) or Color3.fromRGB(21, 24, 37) }):Play()
        TweenService:Create(tileStroke, TweenInfo.new(0.14), { Transparency = on and 0.72 or 0.94 }):Play()
    end)
    tile.MouseButton1Click:Connect(function()
        setState(not on)
        cb(on)
    end)
    return setState
end

-- Left Column: VISUALS (7)
addTileToggle(leftList, 1, "Body Outline",  State.ShowOutline,  Color3.fromRGB(168, 85, 247), function(v) State.ShowOutline = v end)
addTileToggle(leftList, 2, "Outline Only",  State.OutlineOnly,  Color3.fromRGB(129, 140, 248),function(v) State.OutlineOnly = v end)
addTileToggle(leftList, 3, "Name & Role",   State.ShowInfo,     Color3.fromRGB(56, 189, 248), function(v) State.ShowInfo = v end)
addTileToggle(leftList, 4, "Health Bar",    State.ShowHealth,   Color3.fromRGB(52, 211, 153), function(v) State.ShowHealth = v end)
addTileToggle(leftList, 5, "2D Box",        State.ShowBox,      Color3.fromRGB(245, 158, 11), function(v) State.ShowBox = v end)
addTileToggle(leftList, 6, "Skeleton",      State.ShowSkeleton, Color3.fromRGB(236, 72, 153), function(v) State.ShowSkeleton = v end)
addTileToggle(leftList, 7, "Head Dot",      State.ShowHeadDot,  Color3.fromRGB(244, 63, 94),  function(v) State.ShowHeadDot = v end)

-- Right Column: TACTICAL & RADAR (7)
addTileToggle(rightList, 1, "Off-Screen Arrows", State.ShowArrows,    Color3.fromRGB(239, 68, 68),  function(v) State.ShowArrows = v end)
addTileToggle(rightList, 2, "Look Laser",        State.ShowLookLaser, Color3.fromRGB(251, 146, 60), function(v) State.ShowLookLaser = v end)
addTileToggle(rightList, 3, "2D Mini Radar",     State.ShowRadar,     Color3.fromRGB(168, 85, 247), function(v) State.ShowRadar = v end)
addTileToggle(rightList, 4, "Danger Alert",      State.DangerAlert,   Color3.fromRGB(244, 63, 94),  function(v) State.DangerAlert = v end)
addTileToggle(rightList, 5, "Fullbright",        State.Fullbright,    Color3.fromRGB(250, 204, 21), function(v) State.Fullbright = v; applyFullbright(State.Enabled and v) end)
addTileToggle(rightList, 6, "Hide Lobby",        State.HideLobby,     Color3.fromRGB(52, 211, 153), function(v) State.HideLobby = v end)
addTileToggle(rightList, 7, "Hide Team",         State.HideTeammates, Color3.fromRGB(56, 189, 248), function(v) State.HideTeammates = v end)

-- Bottom Extras Row (Tracers | Map Items side-by-side)
local extrasRow = Instance.new("Frame", root)
extrasRow.Position = UDim2.fromOffset(12, 386)
extrasRow.Size = UDim2.new(1, -24, 0, 30)
extrasRow.BackgroundTransparency = 1
local exGrid = Instance.new("UIGridLayout", extrasRow)
exGrid.CellSize = UDim2.new(0.5, -4, 1, 0)
exGrid.CellPadding = UDim2.fromOffset(8, 0)
addTileToggle(extrasRow, 1, "Tracers",   State.ShowTracers, Color3.fromRGB(251, 146, 60), function(v) State.ShowTracers = v end, UDim2.fromScale(1, 1))
addTileToggle(extrasRow, 2, "Map Items", State.ShowItems,   Color3.fromRGB(250, 204, 21), function(v) State.ShowItems = v end, UDim2.fromScale(1, 1))

-- Interactive Max Distance Slider Card
local distCard = Instance.new("Frame", root)
distCard.Position = UDim2.fromOffset(12, 424)
distCard.Size = UDim2.new(1, -24, 0, 38)
distCard.BackgroundColor3 = Color3.fromRGB(17, 20, 32)
distCard.BorderSizePixel = 0
Instance.new("UICorner", distCard).CornerRadius = UDim.new(0, 8)
local dcStroke = Instance.new("UIStroke", distCard)
dcStroke.Color = Color3.new(1, 1, 1)
dcStroke.Transparency = 0.93

local distTitle = Instance.new("TextLabel", distCard)
distTitle.BackgroundTransparency = 1
distTitle.Position = UDim2.fromOffset(10, 4)
distTitle.Size = UDim2.fromOffset(160, 14)
distTitle.Font = Enum.Font.GothamSemibold
distTitle.TextSize = 10
distTitle.TextColor3 = Color3.fromRGB(186, 198, 218)
distTitle.TextXAlignment = Enum.TextXAlignment.Left
distTitle.Text = "MAX RENDER DISTANCE"

local distValLbl = Instance.new("TextLabel", distCard)
distValLbl.BackgroundTransparency = 1
distValLbl.AnchorPoint = Vector2.new(1, 0)
distValLbl.Position = UDim2.new(1, -10, 0, 4)
distValLbl.Size = UDim2.fromOffset(70, 14)
distValLbl.Font = Enum.Font.GothamBold
distValLbl.TextSize = 10
distValLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
distValLbl.TextXAlignment = Enum.TextXAlignment.Right
distValLbl.Text = tostring(State.MaxDistance) .. "m"

local sliderBg = Instance.new("TextButton", distCard)
sliderBg.Position = UDim2.fromOffset(10, 23)
sliderBg.Size = UDim2.new(1, -20, 0, 6)
sliderBg.BackgroundColor3 = Color3.fromRGB(36, 42, 62)
sliderBg.BorderSizePixel = 0
sliderBg.Text = ""
sliderBg.AutoButtonColor = false
Instance.new("UICorner", sliderBg).CornerRadius = UDim.new(1, 0)

local sliderFill = Instance.new("Frame", sliderBg)
sliderFill.Size = UDim2.fromScale((State.MaxDistance - 200) / 2800, 1)
sliderFill.BackgroundColor3 = Color3.new(1, 1, 1)
sliderFill.BorderSizePixel = 0
Instance.new("UICorner", sliderFill).CornerRadius = UDim.new(1, 0)
local sfGrad = Instance.new("UIGradient", sliderFill)
sfGrad.Color = ColorSequence.new(Color3.fromRGB(139, 92, 246), Color3.fromRGB(56, 189, 248))

local sliderKnob = Instance.new("Frame", sliderFill)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.fromScale(1, 0.5)
sliderKnob.Size = UDim2.fromOffset(12, 12)
sliderKnob.BackgroundColor3 = Color3.new(1, 1, 1)
sliderKnob.BorderSizePixel = 0
Instance.new("UICorner", sliderKnob).CornerRadius = UDim.new(1, 0)
local knobScale = Instance.new("UIScale", sliderKnob)

do
    local draggingSlider = false
    local function updateDistFromX(x)
        local rel = math.clamp((x - sliderBg.AbsolutePosition.X) / math.max(1, sliderBg.AbsoluteSize.X), 0, 1)
        local val = math.floor((200 + rel * 2800) / 50 + 0.5) * 50
        State.MaxDistance = math.clamp(val, 200, 3000)
        TweenService:Create(sliderFill, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.fromScale((State.MaxDistance - 200) / 2800, 1),
        }):Play()
        distValLbl.Text = tostring(State.MaxDistance) .. "m"
    end
    sliderBg.MouseEnter:Connect(function() TweenService:Create(knobScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.25 }):Play() end)
    sliderBg.MouseLeave:Connect(function() if not draggingSlider then TweenService:Create(knobScale, TweenInfo.new(0.15), { Scale = 1.0 }):Play() end end)
    sliderBg.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            TweenService:Create(knobScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.38 }):Play()
            updateDistFromX(inp.Position.X)
        end
    end)
    Conns.sliderMove = UserInputService.InputChanged:Connect(function(inp)
        if draggingSlider and inp.UserInputType == Enum.UserInputType.MouseMovement then updateDistFromX(inp.Position.X) end
    end)
    Conns.sliderEnd = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = false
            TweenService:Create(knobScale, TweenInfo.new(0.16), { Scale = 1.0 }):Play()
        end
    end)
end

-- Footer Bar
local footer = Instance.new("TextLabel", root)
footer.Position = UDim2.new(0, 12, 1, -24)
footer.Size = UDim2.new(1, -24, 0, 18)
footer.BackgroundTransparency = 1
footer.Font = Enum.Font.Gotham
footer.TextSize = 9
footer.TextColor3 = Color3.fromRGB(115, 128, 152)
footer.TextXAlignment = Enum.TextXAlignment.Center
footer.Text = "[End] Silent Toggle ESP   ·   [RShift] Hide UI   ·   by KoYoX"

-- Live Telemetry & Accent Animation
Conns.uiAnim = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive or not root.Visible then return end
    accentGrad.Offset = Vector2.new(((accentGrad.Offset.X + dt * 0.35 + 1) % 2) - 1, 0)
end)

task.spawn(function()
    while State.Alive do
        local pCnt = math.max(0, #Players:GetPlayers() - 1)
        teleCount.Text = tostring(pCnt) .. " PLR"
        if isSpinAndHide then
            local s1 = tostring(getSpinAttr("ShooterName") or "")
            local s2 = tostring(getSpinAttr("ShooterName2") or "")
            local sh = {}
            if s1 ~= "" then table.insert(sh, s1) end
            if s2 ~= "" then table.insert(sh, s2) end
            if #sh > 0 then
                teleDot.BackgroundColor3 = COLORS.HUNTER
                teleMain.TextColor3 = Color3.fromRGB(252, 165, 165)
                teleMain.Text = "SHOOTER: " .. table.concat(sh, ", ")
            else
                teleDot.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
                teleMain.TextColor3 = Color3.fromRGB(241, 245, 249)
                teleMain.Text = "SPIN & HIDE · WAITING"
            end
            teleSub.Text = string.format("Mode: %s · Phase: %s · Alive: %d",
                tostring(getSpinAttr("Mode") or "-"), tostring(getSpinAttr("Phase") or "-"), tonumber(getSpinAttr("Alive")) or 0)
        else
            local tCnt = #Teams:GetTeams()
            teleDot.BackgroundColor3 = (tCnt > 0) and Color3.fromRGB(139, 92, 246) or Color3.fromRGB(52, 211, 153)
            teleMain.TextColor3 = Color3.fromRGB(241, 245, 249)
            teleMain.Text = (tCnt > 0) and string.format("MULTI-TEAM (%d TEAMS)", tCnt) or "SMART ROLE SCANNER"
            teleSub.Text = string.format("Color: %s · Range: %dm", tostring(State.ColorMode), State.MaxDistance)
        end
        task.wait(0.6)
    end
end)

-- Hotkeys: [End] = Silent Stealth Toggle | [RightShift / Insert] = Smooth Hide/Show Menu
Conns.hotkeys = UserInputService.InputBegan:Connect(function(inp, gp)
    if gp or not State.Alive then return end
    if inp.KeyCode == Enum.KeyCode.End then
        State.Enabled = not State.Enabled
        syncPowerVisual()
        if isMinimized then miniPill.Visible = State.Enabled and State.UiVisible end
    elseif inp.KeyCode == Enum.KeyCode.RightShift or inp.KeyCode == Enum.KeyCode.Insert then
        State.UiVisible = not State.UiVisible
        if isMinimized then
            miniPill.Visible = State.UiVisible and State.Enabled
        elseif State.UiVisible then
            root.Visible = true
            rootScale.Scale = 0.88
            TweenService:Create(rootScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        else
            TweenService:Create(rootScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
            task.delay(0.16, function()
                if not State.UiVisible and State.Alive then root.Visible = false end
            end)
        end
    end
end)

syncPowerVisual()
