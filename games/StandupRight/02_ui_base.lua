local S = ...
local Players = S.Players
local ReplicatedStorage = S.ReplicatedStorage
local CollectionService = S.CollectionService
local RunService = S.RunService
local TweenService = S.TweenService
local TextService = S.TextService
local UserInputService = S.UserInputService
local HttpService = S.HttpService
local TeleportService = S.TeleportService
local VirtualUser = S.VirtualUser
local LocalPlayer = S.LocalPlayer
local Living = S.Living
local VfxFolder = S.VfxFolder
local guiParent = S.guiParent
local Cfg, State, Conns, UI, Fn = S.Cfg, S.State, S.Conns, S.UI, S.Fn
local TrackedItems, AggroedAt, RespawnData = S.TrackedItems, S.AggroedAt, S.RespawnData
-- ==========================================
-- WindUI Redesign Layer & Safe Compat Proxies
-- ==========================================
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

S.isSyncingUi = true
local isShuttingDown = false

local function withUiSync(fn)
    local prev = S.isSyncingUi
    S.isSyncingUi = true
    local ok, err = pcall(fn)
    S.isSyncingUi = prev
    if not ok then
        warn("[StandUpright WindUI Sync]", err)
    end
end

local function makeTextProxy(onSet, initialText)
    local cur = tostring(initialText or "")
    return setmetatable({}, {
        __index = function(_, k)
            if k == "Text" then return cur end
            return nil
        end,
        __newindex = function(_, k, v)
            if k == "Text" then
                local s = tostring(v or "")
                if s ~= cur then
                    cur = s
                    if onSet then pcall(onSet, s) end
                end
            end
        end,
    })
end

local function wrapToggle(wt)
    return {
        _raw = wt,
        Set = function(v, _silent)
            if wt and wt.Set then
                withUiSync(function()
                    pcall(function()
                        wt:Set(v == true, true, true)
                    end)
                end)
            end
        end,
    }
end

local function setToggleSafe(wt, v)
    if wt and wt.Set then
        withUiSync(function()
            pcall(function()
                wt:Set(v == true, true, true)
            end)
        end)
    end
end

local function setSliderSafe(ws, v)
    if ws and ws.Set then
        withUiSync(function()
            ws:Set(v)
        end)
    end
end

local function setInputSafe(wi, v)
    if wi and wi.Set then
        withUiSync(function()
            wi:Set(tostring(v or ""))
        end)
    end
end

local function setDropdownSafe(dd, options, selected)
    if not dd or not dd.Refresh then return end
    withUiSync(function()
        if options ~= nil then
            dd.Values = options
            dd.Value = selected
            dd:Refresh(options)
        elseif dd.Select then
            dd:Select(selected)
        end
    end)
end

local function extractDropdownKey(item)
    if type(item) == "table" then
        return item.Key or item.Value or item.Title
    end
    return item
end

-- Compact animated 1-click segmented pill selector inside any WindUI Section
local function addSegmentedSelector(sec, title, desc, options, initialKey, onSelect)
    local raw = sec and sec._raw or sec
    local outline = raw and raw.ElementFrame and raw.ElementFrame:FindFirstChild("Outline")
    local content = outline and outline:FindFirstChild("Content")
    if not content then return nil end

    local card = Instance.new("Frame")
    card.Name = "SegSelector_" .. tostring(title)
    card:SetAttribute("SR_NoCompact", true)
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
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 9)
    pad.PaddingLeft = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = card

    local vLay = Instance.new("UIListLayout")
    vLay.FillDirection = Enum.FillDirection.Vertical
    vLay.SortOrder = Enum.SortOrder.LayoutOrder
    vLay.Padding = UDim.new(0, 5)
    vLay.Parent = card

    local hdr = Instance.new("TextLabel")
    hdr.Size = UDim2.new(1, 0, 0, 15)
    hdr.BackgroundTransparency = 1
    hdr.Font = Enum.Font.GothamSemibold
    hdr.Text = tostring(title or "")
    hdr.TextColor3 = Color3.fromRGB(241, 245, 249)
    hdr.TextSize = 13
    hdr.TextXAlignment = Enum.TextXAlignment.Left
    hdr.LayoutOrder = 1
    hdr.Parent = card

    local subLbl
    if desc and desc ~= "" then
        subLbl = Instance.new("TextLabel")
        subLbl.Size = UDim2.new(1, 0, 0, 0)
        subLbl.AutomaticSize = Enum.AutomaticSize.Y
        subLbl.BackgroundTransparency = 1
        subLbl.Font = Enum.Font.Gotham
        subLbl.Text = tostring(desc)
        subLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
        subLbl.TextSize = 11
        subLbl.TextWrapped = true
        subLbl.TextXAlignment = Enum.TextXAlignment.Left
        subLbl.LayoutOrder = 2
        subLbl.Parent = card
    end

    local pillsWrap = Instance.new("Frame")
    pillsWrap.Size = UDim2.new(1, 0, 0, 0)
    pillsWrap.AutomaticSize = Enum.AutomaticSize.Y
    pillsWrap.BackgroundTransparency = 1
    pillsWrap.LayoutOrder = 3
    pillsWrap.Parent = card

    local grid = Instance.new("UIGridLayout")
    local count = #options
    local perRow = (count <= 3) and math.max(count, 1) or ((count == 4) and 2 or 3)
    grid.CellSize = UDim2.new(1 / perRow, -5, 0, 28)
    grid.CellPadding = UDim2.fromOffset(5, 5)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = pillsWrap

    local buttons = {}
    local curKey = initialKey
    local function applyVisual(activeKey, animate)
        curKey = activeKey
        for k, entry in pairs(buttons) do
            local isSel = (k == activeKey)
            local targetBg = isSel and Color3.fromRGB(37, 99, 235) or Color3.fromRGB(30, 36, 50)
            local targetBgTr = isSel and 0.08 or 0.18
            local targetTxt = isSel and Color3.fromRGB(248, 250, 252) or Color3.fromRGB(182, 194, 214)
            local targetStrk = isSel and Color3.fromRGB(96, 165, 250) or Color3.new(1, 1, 1)
            local targetStrkTr = isSel and 0.15 or 0.90
            if animate then
                local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                TweenService:Create(entry.Btn, ti, { BackgroundColor3 = targetBg, BackgroundTransparency = targetBgTr }):Play()
                TweenService:Create(entry.Btn, ti, { TextColor3 = targetTxt }):Play()
                TweenService:Create(entry.Stroke, ti, { Color = targetStrk, Transparency = targetStrkTr }):Play()
                if isSel then
                    entry.Scale.Scale = 0.93
                    TweenService:Create(entry.Scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            else
                entry.Btn.BackgroundColor3 = targetBg
                entry.Btn.BackgroundTransparency = targetBgTr
                entry.Btn.TextColor3 = targetTxt
                entry.Stroke.Color = targetStrk
                entry.Stroke.Transparency = targetStrkTr
            end
        end
    end

    local function rebuildPills(newOpts, newSelected)
        for _, ch in ipairs(pillsWrap:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        table.clear(buttons)
        options = newOpts or options
        local c = #options
        local pr = (c <= 3) and math.max(c, 1) or ((c == 4) and 2 or 3)
        grid.CellSize = UDim2.new(1 / pr, -5, 0, 28)
        for idx, opt in ipairs(options) do
            local key = type(opt) == "table" and (opt.Key or opt.Value or opt.Title) or tostring(opt)
            local label = type(opt) == "table" and (opt.Label or opt.Title or tostring(key)) or tostring(opt)
            local btn = Instance.new("TextButton")
            btn.Name = "Pill_" .. tostring(key)
            btn.BackgroundColor3 = Color3.fromRGB(30, 36, 50)
            btn.BackgroundTransparency = 0.18
            btn.BorderSizePixel = 0
            btn.Font = Enum.Font.GothamMedium
            btn.Text = label
            btn.TextSize = 12
            btn.TextTruncate = Enum.TextTruncate.AtEnd
            btn.AutoButtonColor = false
            btn.LayoutOrder = idx
            btn.Parent = pillsWrap
            Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
            local st = Instance.new("UIStroke")
            st.Color = Color3.new(1, 1, 1)
            st.Transparency = 0.90
            st.Thickness = 1
            st.Parent = btn
            local sc = Instance.new("UIScale")
            sc.Scale = 1
            sc.Parent = btn

            btn.MouseEnter:Connect(function()
                if curKey ~= key then
                    TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.02 }):Play()
                end
            end)
            btn.MouseLeave:Connect(function()
                if curKey ~= key then
                    TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundTransparency = 0.15 }):Play()
                end
            end)
            btn.MouseButton1Click:Connect(function()
                if S.isSyncingUi then return end
                applyVisual(key, true)
                if onSelect then onSelect(key, opt) end
            end)
            buttons[key] = { Btn = btn, Stroke = st, Scale = sc }
        end
        applyVisual(newSelected or curKey, false)
    end

    rebuildPills(options, initialKey)

    return {
        Set = function(_, k, animate)
            applyVisual(k, animate == true)
        end,
        Refresh = function(_, newOpts, newSelected)
            rebuildPills(newOpts, newSelected)
        end,
        SetDesc = function(_, txt)
            if subLbl then subLbl.Text = tostring(txt or "") end
        end,
    }
end

-- Bring character back safely above ground before clearing pot state
function Fn.surfaceFromPot()
    if Fn.isInLair and Fn.isInLair() then
        State.LastPotPos = nil
        return
    end
    local potPos = State.LastPotPos
    State.LastPotPos = nil
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    local isUnderground = (potPos ~= nil)
    if not isUnderground then
        local upHit = workspace:Raycast(hrp.Position + Vector3.new(0, 36, 0), Vector3.new(0, -34, 0), params)
        if not upHit then return end
        isUnderground = true
    end

    local otherPositions = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local oHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if oHrp then table.insert(otherPositions, oHrp.Position) end
        end
    end

    local function minPlayerDist(pos)
        local best = 99999
        for _, p in ipairs(otherPositions) do
            local d = (p - pos).Magnitude
            if d < best then best = d end
        end
        return best
    end

    local origin = potPos or hrp.Position
    local bestPos, bestScore = nil, -1

    for _, radius in ipairs({ 110, 155, 75 }) do
        for i = 0, 7 do
            local ang = math.rad(i * 45)
            local probe = Vector3.new(origin.X + math.cos(ang) * radius, origin.Y + 60, origin.Z + math.sin(ang) * radius)
            local hit = workspace:Raycast(probe, Vector3.new(0, -120, 0), params)
            if hit and hit.Normal.Y >= 0.65 then
                local cand = hit.Position + Vector3.new(0, 3.5, 0)
                local pDist = minPlayerDist(cand)
                local oDist = (cand - origin).Magnitude
                local score = math.min(pDist, 250) * 2 + math.min(oDist, 160)
                if score > bestScore then
                    bestScore = score
                    bestPos = cand
                end
            end
        end
        if bestPos and minPlayerDist(bestPos) >= 90 then break end
    end

    if not bestPos or minPlayerDist(bestPos) < 60 then
        for _, area in ipairs(Cfg.AREAS) do
            local hit = workspace:Raycast(area.Pos + Vector3.new(0, 50, 0), Vector3.new(0, -110, 0), params)
            local cand = hit and (hit.Position + Vector3.new(0, 3.5, 0)) or area.Pos
            local pDist = minPlayerDist(cand)
            local score = math.min(pDist, 400) * 2
            if score > bestScore then
                bestScore = score
                bestPos = cand
            end
        end
    end

    local finalPos = bestPos or (origin + Vector3.new(90, 6, 90))
    hrp.CFrame = CFrame.new(finalPos)
    hrp.AssemblyLinearVelocity = Vector3.zero
end

function Fn.stopAll()
    State.PriorityWinner = nil
    State.PriorityStatus = "Idle"
    if UI.PrioritySubLabel then UI.PrioritySubLabel.Text = "Status: Idle" end
    State.Enabled = false
    State.AutoLair = false
    State.AutoFarmPots = false
    State.AutoBuyShamrock = false
    State.AutoBuyMarket = false
    State.AutoDailyQuests = false
    State.DailyDriveMode = nil
    State.ActiveDailyQuestId = nil
    State.DailyLairOverrideId = nil
    State.DailyKillMobSet = nil
    State.DailySingleMob = nil
    State.BossHunter = false
    State.AutoDelivery = false
    State.AutoCharaQuest = false
    State.CharaKnifePending = false
    State.AutoSkillTree = false
    State.AutoOpenGifts = false
    State.SpeedEnabled = false
    State.AutoRoll = false
    State.AutoCollectItems = false
    State.CurrentTarget = nil
    State.CurrentPot = nil
    State.Escaping = false
    State.EscapePos = nil
    State.FreeNoclip = false
    State.RollStatusMsg = "Stopped"
    if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
    Fn.surfaceFromPot()
    if Fn.syncAllButtons then Fn.syncAllButtons() end
    if Fn.updateRollInfoBox then Fn.updateRollInfoBox() end
end

local TRAIT_INFO = {
    ["ULTIMATE SLAYER"]     = { Mult = "x4 HP · x4 DMG",     Passive = "Player kill +0.5x DMG (max +4x), NPC kill +0.02x (max +1x). Lost on death." },
    ["Shadow Heart"]        = { Mult = "x4 HP · x4.5 DMG",   Passive = "Lethal hit revives at 25% HP with 3s invuln & knockback shockwave (180s CD)." },
    ["Forceful Sleep"]      = { Mult = "x4.5 HP · x4.5 DMG", Passive = "Enemy players within 20 studs deal -15% DMG and lose 3 WalkSpeed." },
    ["Perfect Art"]         = { Mult = "x4 HP · x4.5 DMG",   Passive = "Hits mark target; 5 marks explode for 15% MaxHP (3x triggering hit vs NPC/Boss)." },
    ["Berserker"]           = { Mult = "x3.5 HP · x3 DMG",   Passive = "DMG grows as HP drops (x3 up to x8 below 20% HP); lowers combat regen." },
    ["True Vampirism"]      = { Mult = "x4 HP · x4.5 DMG",   Passive = "Lifesteals 20% DMG dealt (max 5% HP/hit); overheal grants shield up to 50% HP." },
    ["Feather Step"]        = { Mult = "x4 HP · x4.5 DMG",   Passive = "Auto-dodges small hits (<=8% MaxHP) with afterimage while dodge meter lasts." },
    ["Heaven's Lore"]       = { Mult = "x4 HP · x4.5 DMG",   Passive = "-40% Skill Cooldowns (-15% Time Stop) and +20% Attack Speed." },
    ["Legendary"]           = { Mult = "x5 HP · x6 DMG",     Passive = "Pure top-tier multiplier (globally announced in chat when rolled)." },
    ["Hacker"]              = { Mult = "x4 HP · x3.25 DMG",  Passive = "Rare high-tier HP & DMG stat multiplier." },
    ["Invincible"]          = { Mult = "x6 HP · x1 DMG",     Passive = "Massive x6 Health tank multiplier." },
    ["Glass Cannon"]        = { Mult = "x1 HP · x5 DMG",     Passive = "High-risk x5 Damage glass cannon multiplier." },
    ["Daemon"]              = { Mult = "x1.85 HP · x1.85 DMG", Passive = "Balanced x1.85 HP & Damage upgrade." },
    ["Godly"]               = { Mult = "x1.5 HP · x1.5 DMG", Passive = "Solid x1.5 HP & Damage upgrade." },
    ["Strong"]              = { Mult = "x1.1 HP · x1.15 DMG", Passive = "+10% HP and +15% Damage." },
    ["Tough"]               = { Mult = "x1.5 HP · x0.9 DMG", Passive = "+50% HP, -10% Damage." },
    ["Powerful"]            = { Mult = "x1.3 HP · x1.2 DMG", Passive = "+30% HP and +20% Damage." },
    ["Manic"]               = { Mult = "x1 HP · x1.1 DMG",   Passive = "+10% Damage boost." },
    ["Enrage"]              = { Mult = "x0.65 HP · x1.35 DMG", Passive = "+35% Damage, -35% HP." },
    ["None"]                = { Mult = "x1 HP · x1 DMG",     Passive = "No Trait / No Passive." },
    ["Sloppy"]              = { Mult = "x0.9 HP · x1 DMG",   Passive = "-10% HP penalty." },
    ["Lethargic"]           = { Mult = "x0.85 HP · x1 DMG",  Passive = "-15% HP penalty." },
    ["Tragic"]              = { Mult = "x0.4 HP · x0.25 DMG", Passive = "Severe -60% HP & -75% Damage penalty." },
    ["Headless Horseman"]   = { Mult = "x4.5 HP · x5 DMG",   Passive = "+60% DMG vs targets below 20% HP; every kill heals 15% MaxHP." },
    ["Pumpking's Hellfire"] = { Mult = "x5 HP · x4 DMG",     Passive = "Every hit burns 3s (6% MaxHP vs PvP, 60% of hit vs NPC/Boss)." },
    ["Blood Moon"]          = { Mult = "x4.5 HP · x4.5 DMG", Passive = "Curses target 4s: target takes +15% Damage from everyone." },
    ["Lantern of Souls"]    = { Mult = "x4.5 HP · x4 DMG",   Passive = "Gathers up to 3 souls; fires homing soul every 2s for 4% MaxHP." },
    ["Jack-o'-Lantern"]     = { Mult = "x4.5 HP · x3.5 DMG", Passive = "Reflects 20% damage taken back to attacker (max 5% HP/hit)." },
    ["Banshee's Wail"]      = { Mult = "x4 HP · x3.5 DMG",   Passive = "Heavy hit (>=10% HP) or <40% HP unleashes 1s stun + knockback wail (22s CD)." },
    ["Grave Chill"]         = { Mult = "x2 HP · x2.2 DMG",   Passive = "Chills target 2.5s: slower movement and -10% Damage dealt." },
    ["Trick or Treat"]      = { Mult = "x1.7 HP · x1.8 DMG", Passive = "15% chance on hit: Trick (+50% burst DMG) or Treat (heal 3% HP)." },
    ["Harvest Moon"]        = { Mult = "x1.6 HP · x1.4 DMG", Passive = "After 6s without taking damage, regenerates 1.5% MaxHP per second." },
}

local function getTraitMeta(traitName)
    local tName = tostring(traitName or "None")
    if tName == "" then tName = "None" end
    local info = TRAIT_INFO[tName]
    local low = string.lower(tName)
    if not info then
        for k, v in pairs(TRAIT_INFO) do
            if string.lower(k) == low then
                info = v
                break
            end
        end
    end
    local col = nil
    for _, tr in ipairs(Cfg.TRAIT_LIST or {}) do
        if tr.Name == tName or string.lower(tr.Name) == low then
            col = tr.Color
            break
        end
    end
    if not col then
        for _, tr in ipairs(Cfg.HALLOWEEN_TRAIT_LIST or {}) do
            if tr.Name == tName or string.lower(tr.Name) == low then
                col = tr.Color
                break
            end
        end
    end
    if not info then
        info = {
            Mult = "Special / Live Trait",
            Passive = "Special or event trait active on this Stand.",
        }
    end
    return info.Mult, info.Passive, col or Color3.fromRGB(190, 200, 225)
end

local function findStoragePreviewTemplate(standKey)
    if not standKey or standKey == "" or standKey == "None" then return nil end
    local previews = ReplicatedStorage:FindFirstChild("StoragePreviews")
    if not previews then return nil end
    local direct = previews:FindFirstChild(standKey)
    if direct then return direct end
    local low = string.lower(standKey)
    for _, ch in ipairs(previews:GetChildren()) do
        if string.lower(ch.Name) == low then
            return ch
        end
    end
    return nil
end

local function renderStandPortrait(container, standKey, standDisplay, rarityColor)
    for _, ch in ipairs(container:GetChildren()) do
        if ch.Name == "SR_PortraitVP" or ch.Name == "SR_PortraitFallback" then
            ch:Destroy()
        end
    end

    local col = rarityColor or Color3.fromRGB(148, 163, 184)
    local tpl = findStoragePreviewTemplate(standKey)
    if tpl then
        local ok = pcall(function()
            local vp = Instance.new("ViewportFrame")
            vp.Name = "SR_PortraitVP"
            vp.Size = UDim2.fromScale(1, 1)
            vp.BackgroundColor3 = Color3.fromRGB(14, 17, 25)
            vp.BackgroundTransparency = 0.12
            vp.BorderSizePixel = 0
            vp.Ambient = Color3.fromRGB(175, 185, 210)
            vp.LightColor = Color3.fromRGB(255, 246, 235)
            vp.LightDirection = Vector3.new(-0.55, -0.7, -0.6)
            vp.Parent = container
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 8)
            corner.Parent = vp

            local world = Instance.new("WorldModel")
            world.Parent = vp
            local clone = tpl:Clone()
            for _, d in ipairs(clone:GetDescendants()) do
                if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter")
                    or d:IsA("Beam") or d:IsA("Trail") or d:IsA("ForceField") then
                    d:Destroy()
                elseif d:IsA("BasePart") then
                    d.Anchored = true
                    d.CanCollide = false
                    d.CanTouch = false
                end
            end
            if clone:IsA("BasePart") then
                clone.Anchored = true
                clone.CanCollide = false
            end
            clone.Parent = world

            local bbCF, bbSize
            if clone:IsA("Model") then
                bbCF, bbSize = clone:GetBoundingBox()
            elseif clone:IsA("BasePart") then
                bbCF, bbSize = clone.CFrame, clone.Size
            end
            if bbCF and bbSize then
                local fwd = Vector3.new(bbCF.LookVector.X, 0, bbCF.LookVector.Z)
                if fwd.Magnitude < 0.05 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
                local camDir = (CFrame.Angles(0, math.rad(20), 0)):VectorToWorldSpace(fwd)
                local maxDim = math.max(bbSize.Y, bbSize.X, bbSize.Z * 0.65, 2.2)
                local dist = math.max((maxDim * 0.56) / math.tan(math.rad(16)), 3.0)
                local focus = bbCF.Position + Vector3.new(0, bbSize.Y * 0.06, 0)
                local cam = Instance.new("Camera")
                cam.FieldOfView = 32
                cam.CFrame = CFrame.lookAt(focus + camDir * dist + Vector3.new(0, bbSize.Y * 0.08, 0), focus)
                cam.Parent = vp
                vp.CurrentCamera = cam
            end
        end)
        if ok then return end
    end

    local fb = Instance.new("Frame")
    fb.Name = "SR_PortraitFallback"
    fb.Size = UDim2.fromScale(1, 1)
    fb.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
    fb.BorderSizePixel = 0
    fb.Parent = container
    local fbCorner = Instance.new("UICorner")
    fbCorner.CornerRadius = UDim.new(0, 8)
    fbCorner.Parent = fb

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -6, 1, -6)
    lbl.Position = UDim2.fromOffset(3, 3)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextColor3 = (not standKey or standKey == "None") and Color3.fromRGB(110, 120, 140) or col
    lbl.TextSize = (not standKey or standKey == "None") and 12 or 16
    lbl.TextWrapped = true
    if not standKey or standKey == "" or standKey == "None" then
        lbl.Text = "EMPTY"
    else
        local initials = ""
        for w in string.gmatch(tostring(standDisplay or standKey), "%S+") do
            initials = initials .. string.upper(string.sub(w, 1, 1))
            if #initials >= 3 then break end
        end
        lbl.Text = (#initials > 0) and initials or string.upper(string.sub(tostring(standKey), 1, 3))
    end
    lbl.Parent = fb
end

local function shutdownScript()
    if isShuttingDown then return end
    isShuttingDown = true
    State.Enabled = false
    State.AutoLair = false
    State.AutoFarmPots = false
    State.AutoBuyShamrock = false
    State.AutoBuyMarket = false
    State.AutoDailyQuests = false
    State.AutoDelivery = false
    State.AutoCharaQuest = false
    State.CharaKnifePending = false
    State.AutoSkillTree = false
    State.AutoOpenGifts = false
    State.SpeedEnabled = false
    State.PlayerESP = false
    pcall(Fn.saveConfig)
    State.Alive = false
    for _, c in pairs(Conns) do
        if c then pcall(function() c:Disconnect() end) end
    end
    if Fn.updateItemESP then pcall(Fn.updateItemESP, {}) end
    if Fn.updatePotESP then pcall(Fn.updatePotESP, {}) end
    if Fn.updatePlayerESP then pcall(Fn.updatePlayerESP) end
    if Fn.applyWalkSpeed then pcall(Fn.applyWalkSpeed, false) end
    if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
    pcall(Fn.surfaceFromPot)
    if Fn.applyCameraNoclip then pcall(Fn.applyCameraNoclip, false) end
    if Fn.updateMobHitboxes then pcall(Fn.updateMobHitboxes) end
    do
        local env = (getgenv and getgenv()) or _G
        if env and env.__SR_SHUTDOWN == shutdownScript then
            env.__SR_SHUTDOWN = nil
        end
    end
    if UI.KoYoXHud and typeof(UI.KoYoXHud) == "Instance" then
        pcall(function() UI.KoYoXHud:Destroy() end)
        UI.KoYoXHud = nil
    end
    if UI.WindWindow then
        local w = UI.WindWindow
        UI.WindWindow = nil
        pcall(function() w:Destroy() end)
    end
    if UI.ScreenGui and typeof(UI.ScreenGui) == "Instance" then
        pcall(function() UI.ScreenGui:Destroy() end)
    end
    if WindUI then
        for _, guiKey in ipairs({ "ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui" }) do
            local g = WindUI[guiKey]
            if typeof(g) == "Instance" then
                pcall(function() g:Destroy() end)
            end
        end
    end
end
do
    local env = (getgenv and getgenv()) or _G
    if env then env.__SR_SHUTDOWN = shutdownScript end
end

-- Create WindUI Window (Wide dual-column friendly sizing)
local Window = WindUI:CreateWindow({
    Title = "StandUpright by KoYoX",
    Icon = "sparkles",
    Author = "by KoYoX · " .. tostring(Cfg.VERSION or "v2.8.0"),
    Folder = "StandUpright_WindUI",
    Size = UDim2.fromOffset(880, 540),
    MinSize = Vector2.new(620, 360),
    MaxSize = Vector2.new(1240, 760),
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

-- Global Compact UI Styler: smaller crisp fonts + tighter element paddings across all WindUI tabs
pcall(function()
    if Window.ElementConfig then
        Window.ElementConfig.UIPadding = 6
        Window.ElementConfig.UICorner = 8
    end
end)
local function compactWindNode(inst)
    if not inst or inst:GetAttribute("SR_Sized") then return end
    local mainWin = Window.UIElements and Window.UIElements.Main
    local cur = inst
    while cur and cur ~= mainWin do
        if cur:GetAttribute("SR_NoCompact") then return end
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
        inst:SetAttribute("SR_Sized", true)
    elseif inst:IsA("UIPadding") then
        if inst.PaddingLeft.Offset > 8 then inst.PaddingLeft = UDim.new(0, 6) end
        if inst.PaddingRight.Offset > 8 then inst.PaddingRight = UDim.new(0, 6) end
        inst:SetAttribute("SR_Sized", true)
    end
end
do
    local mainWin = Window.UIElements and Window.UIElements.Main
    if mainWin then
        for _, d in ipairs(mainWin:GetDescendants()) do compactWindNode(d) end
        mainWin.DescendantAdded:Connect(function(d)
            task.defer(compactWindNode, d)
        end)
    end
end

Window:EditOpenButton({
    Title = "StandUpright · by KoYoX",
    Icon = "sparkles",
    CornerRadius = UDim.new(0, 14),
    StrokeThickness = 2,
    Color = ColorSequence.new(Color3.fromHex("38BDF8"), Color3.fromHex("818CF8")),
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

-- Custom KoYoX Vertical Open/Minimize Animations + Top-Center Logo Pill (FPS & Ping)
do
    local StatsSvc = game:GetService("Stats")
    local env = (getgenv and getgenv()) or _G
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    local logoUri = S.KoYoXLogoUri
    local srBase = S.BASE or "KoYoX/StandupRight/"
    if not logoUri and type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ srBase .. "koyox_logo.png", "KoYoX/koyox_logo.png", "StandupRight/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then logoUri = u; break end
            end
        end
    end
    S.KoYoXLogoUri = logoUri

    local mainFrame = Window.UIElements and Window.UIElements.Main
    local mainScale = mainFrame and mainFrame:FindFirstChildOfClass("UIScale")
    if mainFrame and not mainScale then
        mainScale = Instance.new("UIScale")
        mainScale.Scale = 1
        mainScale.Parent = mainFrame
    end

    local savedSize = UDim2.fromOffset(880, 540)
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

    -- Top-Center Minimized Pill UI
    local hudGui = Instance.new("ScreenGui")
    hudGui.Name = "SR_KoYoXHud"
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
        logoImg.Name = "LogoImage"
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

    -- Live FPS + Ping + subtle gradient spin (low overhead: updates text 2.5x/sec, rotates gradient only when visible)
    local frameAccum, dtAccum, statElapsed = 0, 0, 0
    local lastMeasuredFps = 60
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
        local tw = TweenService:Create(pillScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Scale = 0.76,
        })
        TweenService:Create(pill, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Position = UDim2.new(pillSavedPos.X.Scale, pillSavedPos.X.Offset, 0, -44),
        }):Play()
        tw:Play()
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

        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 880
        local h = (savedSize.Y.Offset > 120) and savedSize.Y.Offset or 540
        local fullSize = UDim2.fromOffset(w, h)

        mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
        mainFrame.Position = UDim2.fromScale(0.5, 0.5)
        mainFrame.ClipsDescendants = true
        mainFrame.Size = UDim2.fromOffset(w, 10)
        if mainScale then mainScale.Scale = 0.94 end
        mainFrame.Visible = true

        local tOpen = TweenService:Create(mainFrame, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = fullSize,
        })
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                Scale = 1,
            }):Play()
        end
        tOpen:Play()
        task.delay(0.39, function()
            if animSerial ~= mySerial then return end
            animBusy = false
            if mainFrame and uiVisible then
                mainFrame.ClipsDescendants = false
                mainFrame.Size = fullSize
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
        local w = (savedSize.X.Offset > 100) and savedSize.X.Offset or 880
        mainFrame.ClipsDescendants = true

        local tClose = TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.fromOffset(w, 8),
            Position = UDim2.new(0.5, 0, 0.14, 0),
        })
        if mainScale then
            TweenService:Create(mainScale, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
                Scale = 0.88,
            }):Play()
        end
        tClose:Play()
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
        if uiVisible then
            minimizeMainWindow()
        else
            revealMainWindow()
        end
    end

    -- Hover + Drag/Click on Top-Center Pill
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
                if math.abs(delta.X) > 5 or math.abs(delta.Y) > 5 then
                    moved = true
                end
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

    -- Intercept WindUI Minimize button strictly by LayoutOrder (997) so it works even while Main.Visible == false
    pcall(function()
        local innerMain = mainFrame and mainFrame:FindFirstChild("Main")
        local topbar = innerMain and innerMain:FindFirstChild("Topbar")
        if topbar then
            local minBtn, bestLo = nil, math.huge
            for _, d in ipairs(topbar:GetDescendants()) do
                if d:IsA("ImageButton") or d:IsA("TextButton") then
                    local lo = d.Parent and d.Parent:IsA("GuiObject") and d.Parent.LayoutOrder or 9999
                    if lo == 997 then
                        minBtn = d
                        break
                    elseif lo >= 900 and lo < bestLo then
                        bestLo = lo
                        minBtn = d
                    end
                end
            end
            if minBtn then
                if getconnections then
                    for _, c in ipairs(getconnections(minBtn.MouseButton1Click)) do
                        pcall(function() c:Disable() end)
                    end
                    for _, c in ipairs(getconnections(minBtn.Activated)) do
                        pcall(function() c:Disable() end)
                    end
                end
                minBtn.MouseButton1Click:Connect(minimizeMainWindow)
            end
        end
    end)

    -- Override Window Open/Close/Toggle + RightControl ToggleKey
    Window.Open = function() revealMainWindow() end
    Window.Close = function() minimizeMainWindow() end
    Window.Toggle = function() toggleMainWindow() end

    Conns.koyoxToggleKey = UserInputService.InputBegan:Connect(function(inp, gp)
        if gp or not State.Alive or isShuttingDown then return end
        if inp.KeyCode == Enum.KeyCode.RightControl then
            toggleMainWindow()
        end
    end)

    S.RevealMainWindow = revealMainWindow
    S.MinimizeMainWindow = minimizeMainWindow
end

Window:OnDestroy(function()
    if not isShuttingDown then
        pcall(shutdownScript)
    end
end)

Window:Tag({
    Title = tostring(Cfg.VERSION or "v2.6.0"),
    Icon = "tag",
    Color = Color3.fromHex("#3B82F6"),
    Radius = 10,
})

local StatusTag = Window:Tag({
    Title = "Ready",
    Icon = "activity",
    Color = Color3.fromHex("#252B3B"),
    Radius = 10,
})

UI.WindWindow = Window
UI.ScreenGui = WindUI.ScreenGui

-- Create All 8 Main Tabs
local farmTab     = Window:Tab({ Title = "Farm & Quest", Icon = "swords" })
local dailyTab    = Window:Tab({ Title = "Daily", Icon = "calendar-check" })
local raidTab     = Window:Tab({ Title = "Raid / Lair", Icon = "skull" })
local eventTab    = Window:Tab({ Title = "Event", Icon = "sparkles" })
local storageTab  = Window:Tab({ Title = "Stand Storage", Icon = "archive" })
local rollTab     = Window:Tab({ Title = "Stand Roll", Icon = "dices" })
local itemsTab    = Window:Tab({ Title = "Items & Tools", Icon = "backpack" })
local priorityTab = Window:Tab({ Title = "Priority", Icon = "list-ordered" })
local configTab   = Window:Tab({ Title = "Config", Icon = "settings" })

local function makePageProxy(tabObj)
    return setmetatable({}, {
        __index = function(_, k)
            if k == "Visible" then
                return Window and (not Window.Closed) and (not Window.Destroyed) and (tabObj.Selected == true)
            end
            return nil
        end,
    })
end

UI.FarmPage     = makePageProxy(farmTab)
UI.DailyPage    = makePageProxy(dailyTab)
UI.RaidPage     = makePageProxy(raidTab)
UI.EventPage    = makePageProxy(eventTab)
UI.StoragePage  = makePageProxy(storageTab)
UI.RollPage     = makePageProxy(rollTab)
UI.ItemsPage    = makePageProxy(itemsTab)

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
            if ch ~= dualHost and ch:IsA("GuiObject") then
                ch.Visible = false
            end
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
        p.PaddingBottom = UDim.new(0, 6)
        p.PaddingLeft = UDim.new(0, padL)
        p.PaddingRight = UDim.new(0, padR)
        p.Parent = sf
        local ll = Instance.new("UIListLayout")
        ll.SortOrder = Enum.SortOrder.LayoutOrder
        ll.FillDirection = Enum.FillDirection.Vertical
        ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
        ll.Padding = UDim.new(0, 5)
        ll.Parent = sf
        return sf
    end

    local leftScroll = createColScroll("LeftColumn", UDim2.new(0.5, -6, 1, 0), UDim2.new(0, 0, 0, 0), 2, 6)
    local midLine = Instance.new("Frame")
    midLine.Name = "ColumnDivider"
    midLine.Size = UDim2.new(0, 1, 1, -12)
    midLine.Position = UDim2.new(0.5, 0, 0, 6)
    midLine.AnchorPoint = Vector2.new(0.5, 0)
    midLine.BackgroundColor3 = Color3.new(1, 1, 1)
    midLine.BackgroundTransparency = 0.90
    midLine.BorderSizePixel = 0
    midLine.Parent = dualHost
    local rightScroll = createColScroll("RightColumn", UDim2.new(0.5, -6, 1, 0), UDim2.new(0.5, 6, 0, 0), 6, 2)

    local function wrapCol(sf)
        return {
            ScrollFrame = sf,
            Section = function(_, cfg)
                cfg = cfg or {}
                if cfg.TextSize == nil then cfg.TextSize = 13 end
                if cfg.DescTextSize == nil then cfg.DescTextSize = 11 end
                if cfg.HeaderSize == nil then cfg.HeaderSize = 28 end
                if cfg.IconSize == nil then cfg.IconSize = 14 end
                if cfg.Padding == nil then cfg.Padding = 4 end
                local prevCF = tabObj.UIElements.ContainerFrame
                tabObj.UIElements.ContainerFrame = sf
                local sec = tabObj:Section(cfg)
                if sec and sec.ElementFrame then
                    sec.ElementFrame.Parent = sf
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
            end,
        }
    end
    return wrapCol(leftScroll), wrapCol(rightScroll)
end

local farmL, farmR       = makeDualColumns(farmTab)
local dailyL, dailyR     = makeDualColumns(dailyTab)
local raidL, raidR       = makeDualColumns(raidTab)
local eventL, eventR     = makeDualColumns(eventTab)
local storageL, storageR = makeDualColumns(storageTab)
local rollL, rollR       = makeDualColumns(rollTab)
local itemsL, itemsR     = makeDualColumns(itemsTab)
local cfgL, cfgR         = makeDualColumns(configTab)

-- Hook Tab switch refresh handlers
if Window.TabModule and Window.TabModule.OnChange then
    Window.TabModule:OnChange(function(tabIndex)
        Window.CurrentTab = tabIndex
        if tabIndex == farmTab.Index then
            if Fn.refreshMobList then task.defer(Fn.refreshMobList) end
            if Fn.refreshStandSwitcherDropdowns then task.defer(Fn.refreshStandSwitcherDropdowns) end
        elseif tabIndex == dailyTab.Index then
            if Fn.refreshDailyList then task.defer(Fn.refreshDailyList) end
        elseif tabIndex == raidTab.Index then
            if Fn.buildLairList then task.defer(Fn.buildLairList) end
            if Fn.refreshRaidSkills then task.defer(Fn.refreshRaidSkills) end
        elseif tabIndex == eventTab.Index then
            if Fn.updateEventBanner then task.defer(Fn.updateEventBanner) end
            if Fn.refreshPotList then task.defer(Fn.refreshPotList, true) end
            if Fn.refreshShamrockShop then task.defer(Fn.refreshShamrockShop) end
        elseif tabIndex == storageTab.Index then
            if Fn.refreshStorageTab then task.defer(Fn.refreshStorageTab, true) end
        elseif tabIndex == rollTab.Index then
            if Fn.syncLiveTraits then task.defer(Fn.syncLiveTraits, false) end
            if Fn.refreshTraitPicker then task.defer(Fn.refreshTraitPicker) end
            if Fn.updateRollInfoBox then task.defer(Fn.updateRollInfoBox) end
            if Fn.refreshRollStorage then task.defer(Fn.refreshRollStorage) end
        elseif tabIndex == itemsTab.Index then
            if Fn.refreshItemList then task.defer(Fn.refreshItemList, true) end
            if Fn.refreshMarketShop then task.defer(Fn.refreshMarketShop) end
        elseif tabIndex == priorityTab.Index then
            if Fn.refreshPriorityList then task.defer(Fn.refreshPriorityList) end
        end
    end)
end

-- Placeholder for StatusBar proxy binding (populated once farm status paragraph exists)
S.homeStatusPara = nil
UI.StatusBar = makeTextProxy(function(s)
    if StatusTag and StatusTag.SetTitle then
        local shortTxt = (#s > 46) and (string.sub(s, 1, 43) .. "...") or s
        pcall(function() StatusTag:SetTitle(shortTxt) end)
    end
    if S.homeStatusPara and S.homeStatusPara.SetDesc then
        pcall(function() S.homeStatusPara:SetDesc(s) end)
    end
end, "Ready")

S.WindUI = WindUI
S.withUiSync = withUiSync
S.makeTextProxy = makeTextProxy
S.wrapToggle = wrapToggle
S.setToggleSafe = setToggleSafe
S.setSliderSafe = setSliderSafe
S.setInputSafe = setInputSafe
S.setDropdownSafe = setDropdownSafe
S.extractDropdownKey = extractDropdownKey
S.addSegmentedSelector = addSegmentedSelector
S.TRAIT_INFO = TRAIT_INFO
S.getTraitMeta = getTraitMeta
S.findStoragePreviewTemplate = findStoragePreviewTemplate
S.renderStandPortrait = renderStandPortrait
S.shutdownScript = shutdownScript
S.Window = Window
S.Tabs = {
    farm = farmTab, daily = dailyTab, raid = raidTab, event = eventTab,
    storage = storageTab, roll = rollTab, items = itemsTab, priority = priorityTab, config = configTab,
}
S.Cols = {
    farmL = farmL, farmR = farmR, dailyL = dailyL, dailyR = dailyR,
    raidL = raidL, raidR = raidR, eventL = eventL, eventR = eventR,
    storageL = storageL, storageR = storageR, rollL = rollL, rollR = rollR,
    itemsL = itemsL, itemsR = itemsR, cfgL = cfgL, cfgR = cfgR,
}