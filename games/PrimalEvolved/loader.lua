-- KoYoX Primal Scout v2.0 (100% Safe Read-Only Tactical ESP & Taming Suite for PRIMAL: EVOLVED CLOVER)
-- ZERO Remotes Fired | ZERO Character/Movement Edits | ZERO Workspace Mutations (Pure CoreGui/gethui 2D Projection)
-- Features: Dino/HP/Torpor ESP, Ore ESP, Live Radar List + Pin Target Compass/Tracer, Taming Monitor,
--           Rare Dino & PvP Ambush Alert, Raid Container Scout, Zero-Flicker Fullbright & Clear Water/Fog
-- Hotkeys: [End] = Silent Full Hide (0 pixels on screen) | [RightShift] = Toggle Menu

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local Lighting           = game:GetService("Lighting")
local HttpService        = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- Clean shutdown of any previous instance
if env and type(env.__KOYOX_PRIMAL_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_PRIMAL_SHUTDOWN, true)
    env.__KOYOX_PRIMAL_SHUTDOWN = nil
    task.wait(0.05)
end

local CFG_FILE = "KoYoX/primal_scout_cfg.json"

-- ==========================================
-- State & Settings (Persisted locally)
-- ==========================================
local State = {
    Alive          = true,
    MasterOn       = true,
    MenuOpen       = true,
    StealthHidden  = false,
    ActiveTab      = "Controls",   -- "Controls" | "Radar"

    -- Creature & PvP ESP
    ShowWild       = true,
    ShowTamed      = true,
    ShowHP         = true,
    ShowTorpor     = true,
    ShowPlayers    = true,
    ShowSleepers   = true,
    ShowBosses     = true,
    PvPAlert       = true,
    RareAlert      = true,
    TamingMonitor  = true,
    MinLevel       = 0,            -- 0, 50, 100, 120, 140
    SpeciesFilter  = "",

    -- World, Ores & Raid ESP
    ShowOres       = true,
    OreFilter      = "RareOres",   -- "RareOres" | "Metal" | "Crystal" | "OilObsidian" | "WithFlint" | "RareFlora"
    ShowDrops      = true,
    ShowNests      = true,
    ShowEggs       = true,
    ShowDams       = true,
    ShowContainers = false,

    -- Radar List Filters
    RadarCategory  = "All",        -- "All" | "HighDinos" | "WildDinos" | "Ores" | "Loot" | "Players"
    RadarSort      = "Closest",    -- "Closest" | "HighLevel"

    -- Distance & Safe Visuals
    MaxDist        = 1600,
    Fullbright     = false,
    NoFogWater     = false,
}

local function saveCfg()
    if not writefile then return end
    pcall(function()
        writefile(CFG_FILE, HttpService:JSONEncode({
            ShowWild = State.ShowWild,
            ShowTamed = State.ShowTamed,
            ShowHP = State.ShowHP,
            ShowTorpor = State.ShowTorpor,
            ShowPlayers = State.ShowPlayers,
            ShowSleepers = State.ShowSleepers,
            ShowBosses = State.ShowBosses,
            PvPAlert = State.PvPAlert,
            RareAlert = State.RareAlert,
            TamingMonitor = State.TamingMonitor,
            MinLevel = State.MinLevel,
            ShowOres = State.ShowOres,
            OreFilter = State.OreFilter,
            ShowDrops = State.ShowDrops,
            ShowNests = State.ShowNests,
            ShowEggs = State.ShowEggs,
            ShowDams = State.ShowDams,
            ShowContainers = State.ShowContainers,
            RadarCategory = State.RadarCategory,
            RadarSort = State.RadarSort,
            MaxDist = State.MaxDist,
            Fullbright = State.Fullbright,
            NoFogWater = State.NoFogWater,
        }))
    end)
end

if readfile and isfile and isfile(CFG_FILE) then
    local okR, raw = pcall(readfile, CFG_FILE)
    if okR and type(raw) == "string" then
        local okD, cfg = pcall(HttpService.JSONDecode, HttpService, raw)
        if okD and type(cfg) == "table" then
            for k, v in pairs(cfg) do
                if State[k] ~= nil and type(v) == type(State[k]) then
                    State[k] = v
                end
            end
        end
    end
end

-- ==========================================
-- Zero-Flicker Safe Lighting & Clear Water Backup (100% Restored on OFF/Stealth)
-- ==========================================
local Terrain = workspace:FindFirstChildOfClass("Terrain")
local OrigLight = {
    Brightness     = Lighting.Brightness,
    Exposure       = Lighting.ExposureCompensation,
    FogEnd         = Lighting.FogEnd,
    FogStart       = Lighting.FogStart,
    Ambient        = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    GlobalShadows  = Lighting.GlobalShadows,
    WaterTrans     = Terrain and Terrain.WaterTransparency or nil,
}
local OrigAtmo = {}
local OrigBlurs = {}
local OrigGrade = nil
for _, ch in ipairs(Lighting:GetChildren()) do
    if ch:IsA("Atmosphere") then
        OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
    elseif ch:IsA("ColorCorrectionEffect") and ch.Name == "BW_Grade" then
        OrigGrade = { inst = ch, Brightness = ch.Brightness }
    elseif ch:IsA("BlurEffect") or ch:IsA("DepthOfFieldEffect") then
        OrigBlurs[ch] = ch.Enabled
    end
end

local wasFbActive = false
local wasFogActive = false
local inLightGuard = false

local function enforceSafeVisualsFrame()
    if inLightGuard then return end
    inLightGuard = true
    local active = State.Alive and State.MasterOn and (not State.StealthHidden)
    local fbNow = active and State.Fullbright
    local fogNow = active and State.NoFogWater

    if fbNow then
        wasFbActive = true
        -- Never fight ClockTime (PRIMAL rewrites ClockTime every tick -> sky flicker!)
        if Lighting.Brightness ~= 2.4 then Lighting.Brightness = 2.4 end
        if Lighting.ExposureCompensation ~= 0.55 then Lighting.ExposureCompensation = 0.55 end
        local amb = Color3.fromRGB(195, 200, 210)
        if Lighting.Ambient ~= amb then Lighting.Ambient = amb end
        if Lighting.OutdoorAmbient ~= amb then Lighting.OutdoorAmbient = amb end
        if Lighting.GlobalShadows ~= false then Lighting.GlobalShadows = false end
        if OrigGrade and OrigGrade.inst and OrigGrade.inst.Parent then
            if OrigGrade.inst.Brightness ~= 0.10 then OrigGrade.inst.Brightness = 0.10 end
        end
    elseif wasFbActive then
        wasFbActive = false
        Lighting.Brightness = OrigLight.Brightness
        Lighting.ExposureCompensation = OrigLight.Exposure
        Lighting.Ambient = OrigLight.Ambient
        Lighting.OutdoorAmbient = OrigLight.OutdoorAmbient
        Lighting.GlobalShadows = OrigLight.GlobalShadows
        if OrigGrade and OrigGrade.inst and OrigGrade.inst.Parent then
            OrigGrade.inst.Brightness = OrigGrade.Brightness
        end
    end

    if fogNow then
        wasFogActive = true
        if Lighting.FogStart ~= 1e5 then Lighting.FogStart = 1e5 end
        if Lighting.FogEnd ~= 1e6 then Lighting.FogEnd = 1e6 end
        if Terrain and Terrain.WaterTransparency ~= 1 then
            pcall(function() Terrain.WaterTransparency = 1 end)
        end
        for _, ch in ipairs(Lighting:GetChildren()) do
            if ch:IsA("Atmosphere") then
                if not OrigAtmo[ch] then
                    OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
                end
                if ch.Density ~= 0 then ch.Density = 0 end
                if ch.Haze ~= 0 then ch.Haze = 0 end
                if ch.Glare ~= 0 then ch.Glare = 0 end
            elseif ch:IsA("BlurEffect") or ch:IsA("DepthOfFieldEffect") then
                if OrigBlurs[ch] == nil then OrigBlurs[ch] = ch.Enabled end
                if ch.Enabled then ch.Enabled = false end
            end
        end
    elseif wasFogActive then
        wasFogActive = false
        Lighting.FogStart = OrigLight.FogStart
        Lighting.FogEnd = OrigLight.FogEnd
        if Terrain and OrigLight.WaterTrans ~= nil then
            pcall(function() Terrain.WaterTransparency = OrigLight.WaterTrans end)
        end
        for atmo, orig in pairs(OrigAtmo) do
            if atmo and atmo.Parent then
                pcall(function() atmo.Density = orig.Density; atmo.Haze = orig.Haze; atmo.Glare = orig.Glare end)
            end
        end
        for bl, en in pairs(OrigBlurs) do
            if bl and bl.Parent then pcall(function() bl.Enabled = en end) end
        end
    end
    inLightGuard = false
end

local function applySafeVisuals()
    enforceSafeVisualsFrame()
end

-- ==========================================
-- Read-Only CreatureHealth & World Scanner
-- ==========================================
local CreatureHealthMod = nil
do
    local bw = ReplicatedStorage:FindFirstChild("BadWave")
    local cl = bw and bw:FindFirstChild("Client")
    local chm = cl and cl:FindFirstChild("CreatureHealth")
    if chm and chm:IsA("ModuleScript") then
        local okR, mod = pcall(require, chm)
        if okR and type(mod) == "table" and type(mod.get) == "function" then
            CreatureHealthMod = mod
        end
    end
end

local function getCreatureHP(model)
    if CreatureHealthMod then
        local okH, hp, mhp = pcall(CreatureHealthMod.get, model)
        if okH and type(hp) == "number" and type(mhp) == "number" and mhp > 0 then
            return hp, mhp
        end
    end
    local hpA = tonumber(model:GetAttribute("Health"))
    local mhpA = tonumber(model:GetAttribute("MaxHealth"))
    if hpA and mhpA and mhpA > 0 then return hpA, mhpA end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.MaxHealth > 0 then return hum.Health, hum.MaxHealth end
    return nil, nil
end

local function hpColorForPct(pct)
    if pct > 0.55 then return Color3.fromRGB(74, 222, 128)
    elseif pct > 0.25 then return Color3.fromRGB(250, 204, 21)
    else return Color3.fromRGB(248, 113, 113) end
end

local function formatSpecies(raw)
    local s = tostring(raw or "Creature")
    s = s:gsub("_", " ")
    return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b:lower() end))
end

local function getPartOrPivotPos(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then
        local pp = inst.PrimaryPart
        if pp and pp.Parent then return pp.Position end
        local ok, cf = pcall(inst.GetPivot, inst)
        if ok and cf then return cf.Position end
    end
    return nil
end

local CombatTarget = nil      -- Locked ONLY onto the creature you actively hit (HP/Hurt/Torpor change)!
local combatLastHitAt = 0
local PrevCrStats = {}        -- [cid] = { hurt = n, torp = n, hp = n }

local function findCreatureById(cid)
    local crFolder = workspace:FindFirstChild("BadWaveCreatures")
    if not crFolder then return nil end
    for _, m in ipairs(crFolder:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("CreatureId") == cid then
            return m
        end
    end
    return nil
end

local function tryLockCombatTarget(model)
    if not model or not model.Parent then return end
    local pos = getPartOrPivotPos(model)
    if not pos then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local dist = (pos - cam.CFrame.Position).Magnitude
    if dist > 280 then return end
    -- Accept if close (melee/tame range <= 45m) OR roughly in front of camera (bow/gun/tranq range)
    local screenPt, onScreen = cam:WorldToViewportPoint(pos)
    local vp = cam.ViewportSize
    local nearAim = onScreen and screenPt.Z > 0 and ((Vector2.new(screenPt.X, screenPt.Y) - Vector2.new(vp.X * 0.5, vp.Y * 0.5)).Magnitude <= math.max(vp.X, vp.Y) * 0.42)
    if dist <= 45 or nearAim then
        CombatTarget = model
        combatLastHitAt = os.clock()
    end
end

local TrackedItems = {}
local AllRadarItems = {} -- Unfiltered rich entries for Live Radar List
local TamingTargets = {} -- Active knocked-out / taming creatures
local NearestThreat = nil -- Closest enemy player within 150m
local SeenRareIds = {}   -- CreatureId -> true so we only ping once
local PendingRarePing = nil -- { key, title, color, target }
local PinnedTarget = nil    -- { key, inst, staticPos, yOffset, title, color }

local LiveSummary = { wild = 0, highLv = 0, tamed = 0, drops = 0, nests = 0, dams = 0, ores = 0, boss = "None" }

-- Lightweight cached ore/rare node list (refreshed every 1.5s)
local CachedOreNodes = {}
local lastOreScan = 0

local function classifyResourceNode(inst)
    local nt = tostring(inst:GetAttribute("NodeType") or inst.Name or "")
    local low = nt:lower()
    if low:find("metal", 1, true) or low:find("iron", 1, true) then
        local rich = low:find("rich", 1, true) ~= nil
        return rich and "RICH METAL" or "METAL ORE", "Metal", Color3.fromRGB(251, 191, 36), 5
    elseif low:find("crystal", 1, true) or low:find("gem", 1, true) then
        return "CRYSTAL", "Crystal", Color3.fromRGB(103, 232, 249), 5
    elseif low:find("obsidian", 1, true) then
        return "OBSIDIAN", "OilObsidian", Color3.fromRGB(192, 132, 252), 5
    elseif low:find("oil", 1, true) then
        return "OIL NODE", "OilObsidian", Color3.fromRGB(251, 146, 60), 5
    elseif low:find("pearl", 1, true) or low:find("silica", 1, true) then
        return "PEARLS", "Crystal", Color3.fromRGB(244, 114, 182), 5
    elseif low:find("sulfur", 1, true) or low:find("salt", 1, true) then
        return formatSpecies(nt):upper(), "RareOres", Color3.fromRGB(250, 204, 21), 4
    elseif low:find("flint", 1, true) then
        return "FLINT ROCK", "Flint", Color3.fromRGB(203, 213, 225), 2
    elseif low:find("raremushroom", 1, true) or low:find("rare_mushroom", 1, true) then
        return "RARE MUSHROOM", "RareFlora", Color3.fromRGB(167, 139, 250), 4
    elseif low:find("rareflower", 1, true) or low:find("rare_flower", 1, true) then
        return "RARE FLOWER", "RareFlora", Color3.fromRGB(244, 114, 182), 4
    elseif low:find("sapburl", 1, true) or low:find("sap", 1, true) then
        return "SAP BURL", "RareFlora", Color3.fromRGB(251, 191, 36), 4
    end
    return nil
end

local function refreshOreCache()
    local rn = workspace:FindFirstChild("ResourceNodes")
    if not rn then CachedOreNodes = {}; return end
    local found = {}
    for _, sub in ipairs(rn:GetChildren()) do
        if sub.Name ~= "TreeSolid" then
            for _, d in ipairs(sub:GetDescendants()) do
                if d:IsA("Model") or (d:IsA("BasePart") and d.Parent == sub) then
                    local title, cat, col, prio = classifyResourceNode(d)
                    if title then
                        table.insert(found, {
                            inst = d,
                            title = title,
                            cat = cat,
                            color = col,
                            priority = prio,
                        })
                    end
                end
            end
        end
    end
    CachedOreNodes = found
end

local function orePassesFilter(cat)
    local f = State.OreFilter
    if f == "RareOres" then
        return cat == "Metal" or cat == "Crystal" or cat == "OilObsidian" or cat == "RareOres"
    elseif f == "Metal" then return cat == "Metal"
    elseif f == "Crystal" then return cat == "Crystal"
    elseif f == "OilObsidian" then return cat == "OilObsidian"
    elseif f == "WithFlint" then
        return cat == "Metal" or cat == "Crystal" or cat == "OilObsidian" or cat == "RareOres" or cat == "Flint"
    elseif f == "RareFlora" then return cat == "RareFlora"
    end
    return true
end

local function refreshWorldCache()
    local list = {}
    local radarList = {}
    local tamingList = {}
    local threatBest = nil
    local wildN, highN, tamedN, dropN, nestN, damN, oreN = 0, 0, 0, 0, 0, 0, 0
    local bossText = "None"
    local filterLower = (State.SpeciesFilter or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    local cam = workspace.CurrentCamera
    local myPos = cam and cam.CFrame.Position or Vector3.new(0, 0, 0)
    local lpCh = LocalPlayer.Character
    local lpRoot = lpCh and (lpCh:FindFirstChild("HumanoidRootPart") or lpCh.PrimaryPart)
    if lpRoot then myPos = lpRoot.Position end

    local nowT = os.clock()
    if (nowT - lastOreScan) >= 1.5 then
        lastOreScan = nowT
        pcall(refreshOreCache)
    end

    -- 1. Creatures (workspace.BadWaveCreatures)
    local crFolder = workspace:FindFirstChild("BadWaveCreatures")
    if crFolder then
        for _, m in ipairs(crFolder:GetChildren()) do
            if m:IsA("Model") then
                local stAttr = tostring(m:GetAttribute("State") or "")
                local carcass = m:GetAttribute("Carcass")
                if stAttr ~= "Dead" and carcass == nil then
                    local cid = m:GetAttribute("CreatureId")
                    local key = "cr_" .. tostring(cid or m:GetDebugId())
                    local owner = tostring(m:GetAttribute("Owner") or "w")
                    local isWild = (owner == "w" or owner == "" or owner == "wild")
                    local lv = tonumber(m:GetAttribute("Level")) or 0
                    local spRaw = tostring(m:GetAttribute("Species") or m.Name)
                    local spNice = formatSpecies(spRaw)
                    local tameName = tostring(m:GetAttribute("TameName") or "")
                    local female = m:GetAttribute("Female") == true
                    local torp = tonumber(m:GetAttribute("Torpor")) or 0
                    local maxTorp = tonumber(m:GetAttribute("MaxTorpor")) or 0
                    local tameProg = tonumber(m:GetAttribute("TameProgress")) or 0
                    local tameEff = tonumber(m:GetAttribute("TameEffectiveness")) or 0
                    local isAlpha = m:GetAttribute("Alpha") == true or spRaw:lower():find("alpha", 1, true) ~= nil
                    local hurtN = tonumber(m:GetAttribute("Hurt")) or 0
                    local hp, maxHp = getCreatureHP(m)

                    -- Detect active combat hit (Hurt increased, Torpor increased, or HP dropped)
                    if cid then
                        local prev = PrevCrStats[cid]
                        if prev then
                            local tookHit = (hurtN > prev.hurt)
                                or (torp > prev.torp + 0.5)
                                or (hp and prev.hp and hp < prev.hp - 0.1)
                            if tookHit then
                                tryLockCombatTarget(m)
                            end
                        end
                        PrevCrStats[cid] = { hurt = hurtN, torp = torp, hp = hp }
                    end

                    if isWild then
                        wildN = wildN + 1
                        if lv >= 100 then highN = highN + 1 end
                    else
                        tamedN = tamedN + 1
                    end

                    local col
                    local prio = 2
                    if isAlpha then col = Color3.fromRGB(244, 63, 94); prio = 5
                    elseif not isWild then col = Color3.fromRGB(52, 211, 153); prio = 3
                    elseif lv >= 130 then col = Color3.fromRGB(251, 191, 36); prio = 5
                    elseif lv >= 100 then col = Color3.fromRGB(192, 132, 252); prio = 4
                    else col = Color3.fromRGB(251, 146, 60); prio = 2 end

                    local sexTag = female and "F" or "M"
                    local displayName = (not isWild and tameName ~= "") and (tameName .. " (" .. spNice .. ")") or spNice
                    local tag = isWild and ("Lv." .. tostring(lv) .. " " .. sexTag) or ("TAMED Lv." .. tostring(lv))
                    local titleStr = displayName .. " [" .. tag .. "]"

                    local hpPct = (State.ShowHP and hp and maxHp and maxHp > 0) and math.clamp(hp / maxHp, 0, 1) or nil
                    local hasMaxTorp = (State.ShowTorpor and maxTorp > 0)
                    local torpPct = (hasMaxTorp and torp > 0) and math.clamp(torp / maxTorp, 0, 1) or nil
                    local isKO = (stAttr:lower():find("knock", 1, true) ~= nil)
                        or (stAttr:lower():find("uncon", 1, true) ~= nil)
                        or (maxTorp > 0 and torp >= maxTorp * 0.98)

                    -- Track actively taming / knocked-out wild dinos for Taming Monitor
                    if isWild and (tameProg > 0 or isKO or (maxTorp > 0 and torp >= maxTorp * 0.70)) then
                        local pos = getPartOrPivotPos(m)
                        local dist = pos and (pos - myPos).Magnitude or 0
                        table.insert(tamingList, {
                            key = key,
                            inst = m,
                            title = titleStr,
                            tamePct = math.clamp(tameProg > 1 and (tameProg / 100) or tameProg, 0, 1),
                            effPct = math.clamp(tameEff > 1 and tameEff or (tameEff * 100), 0, 100),
                            torp = torp,
                            maxTorp = maxTorp,
                            torpPct = (maxTorp > 0) and math.clamp(torp / maxTorp, 0, 1) or 0,
                            dist = dist,
                            isKO = isKO,
                        })
                    end

                    -- Rare Dino Alert (Lv 130+ Wild or Alpha — once per CreatureId)
                    if State.RareAlert and isWild and (lv >= 130 or isAlpha) and cid and not SeenRareIds[cid] then
                        SeenRareIds[cid] = true
                        local pos = getPartOrPivotPos(m)
                        local dist = pos and (pos - myPos).Magnitude or 0
                        if dist <= State.MaxDist then
                            PendingRarePing = {
                                key = key,
                                inst = m,
                                yOffset = 3.5,
                                title = titleStr,
                                color = col,
                                dist = dist,
                            }
                        end
                    end

                    local entryObj = {
                        key = key,
                        inst = m,
                        yOffset = 3.5,
                        title = displayName .. " [" .. tag .. "]",
                        sub = isKO and "KO!" or "",
                        color = col,
                        priority = prio,
                        level = lv,
                        hp = hp,
                        maxHp = maxHp,
                        hpPct = hpPct,
                        torp = torp,
                        maxTorp = maxTorp,
                        torporPct = torpPct,
                        isKO = isKO,
                        isCreature = true,
                        radarCat = isWild and (lv >= 100 and "HighDinos" or "WildDinos") or "WildDinos",
                        isWild = isWild,
                    }

                    -- Add to Radar List
                    table.insert(radarList, entryObj)

                    -- Add to ESP if passes user filters
                    local passType = (isWild and State.ShowWild) or ((not isWild) and State.ShowTamed)
                    local passLv = (not isWild) or (lv >= State.MinLevel)
                    local passFilter = (filterLower == "")
                        or (spRaw:lower():find(filterLower, 1, true) ~= nil)
                        or (m.Name:lower():find(filterLower, 1, true) ~= nil)
                        or (tameName ~= "" and tameName:lower():find(filterLower, 1, true) ~= nil)

                    if passType and passLv and passFilter then
                        table.insert(list, entryObj)
                    end
                end
            end
        end
    end

    -- 2. Other Players (Survivors + PvP Ambush Proximity Check)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local ch = plr.Character
            local hrp = ch:FindFirstChild("HumanoidRootPart") or ch.PrimaryPart
            if hrp then
                local pLv = tonumber(plr:GetAttribute("Level")) or 0
                local survName = tostring(plr:GetAttribute("SurvivorName") or plr.DisplayName)
                local hp = tonumber(plr:GetAttribute("Health")) or 0
                local mhp = tonumber(plr:GetAttribute("MaxHealth")) or 100
                local pHpPct = (State.ShowHP and mhp > 0) and math.clamp(hp / mhp, 0, 1) or nil
                local dist = (hrp.Position - myPos).Magnitude

                if State.PvPAlert and dist <= 150 then
                    if not threatBest or dist < threatBest.dist then
                        threatBest = { name = survName, level = pLv, dist = dist }
                    end
                end

                local pObj = {
                    key = "plr_" .. tostring(plr.UserId),
                    inst = hrp,
                    yOffset = 3.2,
                    title = survName .. " [PLR Lv." .. tostring(pLv) .. "]",
                    sub = "",
                    color = Color3.fromRGB(248, 113, 113),
                    priority = 6,
                    level = pLv,
                    hp = hp,
                    maxHp = mhp,
                    hpPct = pHpPct,
                    torp = tonumber(plr:GetAttribute("Torpor")) or 0,
                    maxTorp = tonumber(plr:GetAttribute("MaxTorpor")) or 0,
                    isCreature = true,
                    radarCat = "Players",
                }
                table.insert(radarList, pObj)
                if State.ShowPlayers then table.insert(list, pObj) end
            end
        end
    end

    -- 3. Sleepers
    if State.ShowSleepers then
        local sl = workspace:FindFirstChild("BadWaveSleepers")
        if sl then
            for _, m in ipairs(sl:GetChildren()) do
                local sObj = {
                    key = "sl_" .. m.Name,
                    inst = m,
                    yOffset = 2.0,
                    title = "SLEEPER: " .. m.Name,
                    sub = "Offline",
                    color = Color3.fromRGB(251, 113, 133),
                    priority = 4,
                    level = 0,
                    radarCat = "Players",
                }
                table.insert(list, sObj)
                table.insert(radarList, sObj)
            end
        end
    end

    -- 4. Supply Drops
    local sd = workspace:FindFirstChild("SupplyDrops")
    if sd then
        local di = 0
        for _, d in ipairs(sd:GetDescendants()) do
            if d:IsA("BasePart") and (d.Name == "BeamCore" or d.Name:lower():find("drop", 1, true)) then
                di = di + 1
                dropN = dropN + 1
                local dObj = {
                    key = "drop_" .. tostring(di),
                    inst = d,
                    yOffset = 4.0,
                    title = "SUPPLY DROP #" .. tostring(di),
                    sub = "Beacon",
                    color = Color3.fromRGB(56, 189, 248),
                    priority = 6,
                    level = 0,
                    radarCat = "Loot",
                }
                table.insert(radarList, dObj)
                if State.ShowDrops then table.insert(list, dObj) end
            end
        end
    end

    -- 5. Wyvern Nests & Eggs
    local wn = workspace:FindFirstChild("BadWaveWyvernNests")
    if wn then
        for _, m in ipairs(wn:GetChildren()) do
            nestN = nestN + 1
            local nid = m:GetAttribute("NestId")
            local nObj = {
                key = "nest_" .. tostring(nid or nestN),
                inst = m,
                yOffset = 3.0,
                title = "WYVERN NEST" .. (nid and (" #" .. tostring(nid)) or ""),
                sub = "Nest",
                color = Color3.fromRGB(232, 121, 249),
                priority = 5,
                level = 0,
                radarCat = "Loot",
            }
            table.insert(radarList, nObj)
            if State.ShowNests then table.insert(list, nObj) end
        end
    end

    local eg = workspace:FindFirstChild("BadWaveEggs")
    if eg then
        for idx, m in ipairs(eg:GetChildren()) do
            local lv = tonumber(m:GetAttribute("Level")) or 0
            local eObj = {
                key = "egg_" .. tostring(idx),
                inst = m,
                yOffset = 2.0,
                title = "EGG: " .. formatSpecies(m:GetAttribute("Species") or m.Name) .. (lv > 0 and (" Lv." .. tostring(lv)) or ""),
                sub = "Wild Egg",
                color = Color3.fromRGB(250, 204, 21),
                priority = 6,
                level = lv,
                radarCat = "Loot",
            }
            table.insert(radarList, eObj)
            if State.ShowEggs then table.insert(list, eObj) end
        end
    end

    -- 6. Beaver Dams
    local bd = workspace:FindFirstChild("BadWaveBeaverDams")
    if bd then
        for _, m in ipairs(bd:GetChildren()) do
            damN = damN + 1
            local did = m:GetAttribute("DamId")
            local dmObj = {
                key = "dam_" .. tostring(did or damN),
                inst = m,
                yOffset = 2.5,
                title = "BEAVER DAM" .. (did and (" " .. tostring(did)) or ""),
                sub = "Loot Cache",
                color = Color3.fromRGB(45, 212, 191),
                priority = 4,
                level = 0,
                radarCat = "Loot",
            }
            table.insert(radarList, dmObj)
            if State.ShowDams then table.insert(list, dmObj) end
        end
    end

    -- 7. Raid Containers (Optional)
    local ct = workspace:FindFirstChild("BadWaveContainers")
    if ct then
        for idx, m in ipairs(ct:GetChildren()) do
            local by = tostring(m:GetAttribute("PlacedBy") or "")
            local chp = tonumber(m:GetAttribute("Health"))
            local cObj = {
                key = "ct_" .. tostring(m:GetAttribute("ContainerId") or idx),
                inst = m,
                yOffset = 2.0,
                title = m.Name,
                sub = ((by ~= "") and ("By " .. by) or "Container") .. (chp and ("  |  HP " .. tostring(math.floor(chp))) or ""),
                color = Color3.fromRGB(203, 213, 225),
                priority = 2,
                level = 0,
                radarCat = "Players",
            }
            if State.ShowContainers then
                table.insert(list, cObj)
                table.insert(radarList, cObj)
            end
        end
    end

    -- 8. Ores & Rare Resources
    for idx, node in ipairs(CachedOreNodes) do
        local inst = node.inst
        if inst and inst.Parent and inst:GetAttribute("Alive") ~= false then
            if node.cat == "Metal" or node.cat == "Crystal" or node.cat == "OilObsidian" or node.cat == "RareOres" then
                oreN = oreN + 1
            end
            if orePassesFilter(node.cat) then
                local hp = tonumber(inst:GetAttribute("Health"))
                local mhp = tonumber(inst:GetAttribute("MaxHealth"))
                local subTxt = (hp and mhp and mhp > 0) and string.format("%d/%d", math.floor(hp), math.floor(mhp)) or "Resource"
                local oObj = {
                    key = "ore_" .. tostring(idx) .. "_" .. node.title,
                    inst = inst,
                    yOffset = 2.6,
                    title = node.title,
                    sub = subTxt,
                    color = node.color,
                    priority = node.priority,
                    level = 0,
                    radarCat = "Ores",
                }
                table.insert(radarList, oObj)
                if State.ShowOres then table.insert(list, oObj) end
            end
        end
    end

    -- 9. Live Bosses (SandWormState & LavaGolemState)
    local bw = ReplicatedStorage:FindFirstChild("BadWave")
    if bw then
        local lg = bw:FindFirstChild("LavaGolemState")
        if lg then
            local lgSt = tostring(lg:GetAttribute("State") or "None")
            if lgSt ~= "None" and lgSt ~= "" then
                bossText = "Lava Golem: " .. lgSt
            end
        end
        local sw = bw:FindFirstChild("SandWormState")
        if sw then
            local wormCount = 0
            for k, v in pairs(sw:GetAttributes()) do
                local sv = tostring(v)
                local x, y, z = sv:match("([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")
                if x and y and z then
                    wormCount = wormCount + 1
                    local stPart = sv:match("^[^;]+;([^;]+)") or "Active"
                    local bObj = {
                        key = "worm_" .. tostring(k),
                        staticPos = Vector3.new(tonumber(x), tonumber(y), tonumber(z)),
                        yOffset = 8.0,
                        title = "SAND WORM (" .. tostring(k) .. ")",
                        sub = stPart,
                        color = Color3.fromRGB(244, 63, 94),
                        priority = 7,
                        level = 200,
                        radarCat = "HighDinos",
                    }
                    table.insert(radarList, bObj)
                    if State.ShowBosses then table.insert(list, bObj) end
                end
            end
            if wormCount > 0 then
                bossText = (bossText == "None") and ("Sand Worms: " .. tostring(wormCount)) or (bossText .. " | Worms: " .. tostring(wormCount))
            end
        end
    end

    TrackedItems = list
    AllRadarItems = radarList
    TamingTargets = tamingList
    NearestThreat = threatBest
    LiveSummary.wild = wildN
    LiveSummary.highLv = highN
    LiveSummary.tamed = tamedN
    LiveSummary.drops = dropN
    LiveSummary.nests = nestN
    LiveSummary.dams = damN
    LiveSummary.ores = oreN
    LiveSummary.boss = bossText
end

-- ==========================================
-- GUI Parent (Strictly CoreGui / gethui — ZERO Workspace Touch!)
-- ==========================================
local guiParent
do
    local okH, h = pcall(function() return gethui and gethui() end)
    if okH and h then
        guiParent = h
    else
        local okC, cg = pcall(function() return game:GetService("CoreGui") end)
        guiParent = (okC and cg) or LocalPlayer:WaitForChild("PlayerGui")
    end
end

local oldGui = guiParent:FindFirstChild("KoYoX_PrimalScout_UI")
if oldGui then pcall(function() oldGui:Destroy() end) end

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_PrimalScout_UI"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 100040
sg.Parent = guiParent

-- ==========================================
-- 2D Screen-Space Markers Pool (Zero Workspace Mutations!)
-- ==========================================
local espLayer = Instance.new("Folder", sg)
espLayer.Name = "ESPLayer"

local MAX_MARKERS = 64
local MarkerPool = {}
for i = 1, MAX_MARKERS do
    local holder = Instance.new("Frame", espLayer)
    holder.AnchorPoint = Vector2.new(0.5, 1)
    holder.Size = UDim2.fromOffset(210, 48)
    holder.BackgroundTransparency = 1
    holder.Visible = false

    local pill = Instance.new("Frame", holder)
    pill.AnchorPoint = Vector2.new(0.5, 0)
    pill.Position = UDim2.fromScale(0.5, 0)
    pill.Size = UDim2.fromOffset(0, 20)
    pill.AutomaticSize = Enum.AutomaticSize.X
    pill.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
    pill.BackgroundTransparency = 0.22
    pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 6)
    local pStroke = Instance.new("UIStroke", pill)
    pStroke.Color = Color3.fromRGB(251, 146, 60)
    pStroke.Transparency = 0.35
    pStroke.Thickness = 1

    local pPad = Instance.new("UIPadding", pill)
    pPad.PaddingLeft = UDim.new(0, 7)
    pPad.PaddingRight = UDim.new(0, 7)

    local lbl = Instance.new("TextLabel", pill)
    lbl.Size = UDim2.fromOffset(0, 20)
    lbl.AutomaticSize = Enum.AutomaticSize.X
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
    lbl.TextStrokeTransparency = 0.65
    lbl.Text = ""

    local sub = Instance.new("TextLabel", holder)
    sub.AnchorPoint = Vector2.new(0.5, 0)
    sub.Position = UDim2.new(0.5, 0, 0, 21)
    sub.Size = UDim2.fromOffset(210, 13)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.GothamSemibold
    sub.TextSize = 10
    sub.TextColor3 = Color3.fromRGB(203, 213, 225)
    sub.TextStrokeTransparency = 0.55
    sub.Text = ""

    local hpBg = Instance.new("Frame", holder)
    hpBg.AnchorPoint = Vector2.new(0.5, 0)
    hpBg.Position = UDim2.new(0.5, 0, 0, 35)
    hpBg.Size = UDim2.fromOffset(90, 4)
    hpBg.BackgroundColor3 = Color3.fromRGB(18, 20, 34)
    hpBg.BorderSizePixel = 0
    hpBg.Visible = false
    Instance.new("UICorner", hpBg).CornerRadius = UDim.new(1, 0)

    local hpFill = Instance.new("Frame", hpBg)
    hpFill.Size = UDim2.new(1, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(74, 222, 128)
    hpFill.BorderSizePixel = 0
    Instance.new("UICorner", hpFill).CornerRadius = UDim.new(1, 0)

    local barBg = Instance.new("Frame", holder)
    barBg.AnchorPoint = Vector2.new(0.5, 0)
    barBg.Position = UDim2.new(0.5, 0, 0, 41)
    barBg.Size = UDim2.fromOffset(90, 4)
    barBg.BackgroundColor3 = Color3.fromRGB(18, 20, 34)
    barBg.BorderSizePixel = 0
    barBg.Visible = false
    Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame", barBg)
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
    barFill.BorderSizePixel = 0
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

    MarkerPool[i] = {
        holder = holder, stroke = pStroke, lbl = lbl, sub = sub,
        hpBg = hpBg, hpFill = hpFill, barBg = barBg, barFill = barFill,
    }
end

-- ==========================================
-- Pinned Target HUD: Tracer Line + Compass Arrow + Top-Center Pill
-- ==========================================
local pinTracer = Instance.new("Frame", espLayer)
pinTracer.AnchorPoint = Vector2.new(0.5, 0.5)
pinTracer.BackgroundColor3 = Color3.fromRGB(251, 191, 36)
pinTracer.BackgroundTransparency = 0.25
pinTracer.BorderSizePixel = 0
pinTracer.Visible = false
pinTracer.ZIndex = 60

local pinArrowWrap = Instance.new("Frame", espLayer)
pinArrowWrap.AnchorPoint = Vector2.new(0.5, 0.5)
pinArrowWrap.Size = UDim2.fromOffset(26, 26)
pinArrowWrap.BackgroundTransparency = 1
pinArrowWrap.Visible = false
pinArrowWrap.ZIndex = 62

local paL = Instance.new("Frame", pinArrowWrap)
paL.AnchorPoint = Vector2.new(0.5, 0.5); paL.Position = UDim2.new(0.5, -4, 0.5, 0); paL.Size = UDim2.fromOffset(12, 3); paL.Rotation = -55
paL.BackgroundColor3 = Color3.fromRGB(251, 191, 36); paL.BorderSizePixel = 0; Instance.new("UICorner", paL).CornerRadius = UDim.new(1, 0)
local paR = Instance.new("Frame", pinArrowWrap)
paR.AnchorPoint = Vector2.new(0.5, 0.5); paR.Position = UDim2.new(0.5, 4, 0.5, 0); paR.Size = UDim2.fromOffset(12, 3); paR.Rotation = 55
paR.BackgroundColor3 = Color3.fromRGB(251, 191, 36); paR.BorderSizePixel = 0; Instance.new("UICorner", paR).CornerRadius = UDim.new(1, 0)

local pinPill = Instance.new("Frame", sg)
pinPill.AnchorPoint = Vector2.new(0.5, 0)
pinPill.Position = UDim2.new(0.5, 0, 0, 14)
pinPill.Size = UDim2.fromOffset(330, 32)
pinPill.BackgroundColor3 = Color3.fromRGB(14, 16, 28)
pinPill.BackgroundTransparency = 0.08
pinPill.BorderSizePixel = 0
pinPill.Visible = false
pinPill.ZIndex = 70
Instance.new("UICorner", pinPill).CornerRadius = UDim.new(1, 0)
local ppStroke = Instance.new("UIStroke", pinPill)
ppStroke.Color = Color3.fromRGB(251, 191, 36); ppStroke.Transparency = 0.2

local pinDot = Instance.new("Frame", pinPill)
pinDot.AnchorPoint = Vector2.new(0, 0.5); pinDot.Position = UDim2.new(0, 12, 0.5, 0); pinDot.Size = UDim2.fromOffset(8, 8)
pinDot.BackgroundColor3 = Color3.fromRGB(251, 191, 36); pinDot.BorderSizePixel = 0; Instance.new("UICorner", pinDot).CornerRadius = UDim.new(1, 0)

local pinTxt = Instance.new("TextLabel", pinPill)
pinTxt.Position = UDim2.fromOffset(26, 0); pinTxt.Size = UDim2.new(1, -86, 1, 0)
pinTxt.BackgroundTransparency = 1; pinTxt.Font = Enum.Font.GothamBold; pinTxt.TextSize = 11
pinTxt.TextColor3 = Color3.fromRGB(253, 224, 71); pinTxt.TextXAlignment = Enum.TextXAlignment.Left; pinTxt.TextTruncate = Enum.TextTruncate.AtEnd

local pinClearBtn = Instance.new("TextButton", pinPill)
pinClearBtn.AnchorPoint = Vector2.new(1, 0.5); pinClearBtn.Position = UDim2.new(1, -6, 0.5, 0); pinClearBtn.Size = UDim2.fromOffset(50, 22)
pinClearBtn.BackgroundColor3 = Color3.fromRGB(48, 32, 42); pinClearBtn.Font = Enum.Font.GothamBold; pinClearBtn.TextSize = 10
pinClearBtn.TextColor3 = Color3.fromRGB(248, 180, 180); pinClearBtn.Text = "Clear"; pinClearBtn.AutoButtonColor = false; pinClearBtn.BorderSizePixel = 0
Instance.new("UICorner", pinClearBtn).CornerRadius = UDim.new(1, 0)
pinClearBtn.MouseButton1Click:Connect(function()
    PinnedTarget = nil
    pinPill.Visible = false
    pinTracer.Visible = false
    pinArrowWrap.Visible = false
end)

-- ==========================================
-- PvP Ambush Alert Pill + Rare Dino Ping Pill (Top-Center Stack)
-- ==========================================
local pvpBanner = Instance.new("Frame", sg)
pvpBanner.AnchorPoint = Vector2.new(0.5, 0)
pvpBanner.Position = UDim2.new(0.5, 0, 0, 128)
pvpBanner.Size = UDim2.fromOffset(320, 30)
pvpBanner.BackgroundColor3 = Color3.fromRGB(64, 16, 24)
pvpBanner.BackgroundTransparency = 0.08
pvpBanner.BorderSizePixel = 0
pvpBanner.Visible = false
pvpBanner.ZIndex = 70
Instance.new("UICorner", pvpBanner).CornerRadius = UDim.new(1, 0)
local pvpStroke = Instance.new("UIStroke", pvpBanner)
pvpStroke.Color = Color3.fromRGB(244, 63, 94); pvpStroke.Thickness = 1.4

local pvpLbl = Instance.new("TextLabel", pvpBanner)
pvpLbl.Size = UDim2.new(1, -16, 1, 0); pvpLbl.Position = UDim2.fromOffset(8, 0)
pvpLbl.BackgroundTransparency = 1; pvpLbl.Font = Enum.Font.GothamBlack; pvpLbl.TextSize = 11
pvpLbl.TextColor3 = Color3.fromRGB(254, 202, 202); pvpLbl.Text = ""

local rareBanner = Instance.new("Frame", sg)
rareBanner.AnchorPoint = Vector2.new(0.5, 0)
rareBanner.Position = UDim2.new(0.5, 0, 0, 164)
rareBanner.Size = UDim2.fromOffset(350, 32)
rareBanner.BackgroundColor3 = Color3.fromRGB(24, 20, 12)
rareBanner.BackgroundTransparency = 0.06
rareBanner.BorderSizePixel = 0
rareBanner.Visible = false
rareBanner.ZIndex = 70
Instance.new("UICorner", rareBanner).CornerRadius = UDim.new(1, 0)
local rbStroke = Instance.new("UIStroke", rareBanner)
rbStroke.Color = Color3.fromRGB(251, 191, 36); rbStroke.Thickness = 1.3

local rareLbl = Instance.new("TextLabel", rareBanner)
rareLbl.Position = UDim2.fromOffset(12, 0); rareLbl.Size = UDim2.new(1, -74, 1, 0)
rareLbl.BackgroundTransparency = 1; rareLbl.Font = Enum.Font.GothamBold; rareLbl.TextSize = 11
rareLbl.TextColor3 = Color3.fromRGB(253, 224, 71); rareLbl.TextXAlignment = Enum.TextXAlignment.Left; rareLbl.TextTruncate = Enum.TextTruncate.AtEnd

local rarePinBtn = Instance.new("TextButton", rareBanner)
rarePinBtn.AnchorPoint = Vector2.new(1, 0.5); rarePinBtn.Position = UDim2.new(1, -6, 0.5, 0); rarePinBtn.Size = UDim2.fromOffset(52, 22)
rarePinBtn.BackgroundColor3 = Color3.fromRGB(217, 119, 6); rarePinBtn.Font = Enum.Font.GothamBold; rarePinBtn.TextSize = 10
rarePinBtn.TextColor3 = Color3.new(1, 1, 1); rarePinBtn.Text = "PIN"; rarePinBtn.AutoButtonColor = false; rarePinBtn.BorderSizePixel = 0
Instance.new("UICorner", rarePinBtn).CornerRadius = UDim.new(1, 0)

local activeRareObj = nil
local rareExpireAt = 0
rarePinBtn.MouseButton1Click:Connect(function()
    if activeRareObj then
        PinnedTarget = activeRareObj
        rareBanner.Visible = false
        rareExpireAt = 0
    end
end)

-- ==========================================
-- Taming Monitor HUD Card (Top-Right — Auto-Shows when Taming / Knocked Out!)
-- ==========================================
local tameCard = Instance.new("Frame", sg)
tameCard.AnchorPoint = Vector2.new(1, 0)
tameCard.Position = UDim2.new(1, -20, 0, 62)
tameCard.Size = UDim2.fromOffset(252, 0)
tameCard.AutomaticSize = Enum.AutomaticSize.Y
tameCard.BackgroundColor3 = Color3.fromRGB(12, 15, 26)
tameCard.BackgroundTransparency = 0.08
tameCard.BorderSizePixel = 0
tameCard.Visible = false
tameCard.ZIndex = 65
Instance.new("UICorner", tameCard).CornerRadius = UDim.new(0, 11)
local tcStroke = Instance.new("UIStroke", tameCard)
tcStroke.Color = Color3.fromRGB(168, 85, 247); tcStroke.Transparency = 0.35
local tcPad = Instance.new("UIPadding", tameCard)
tcPad.PaddingTop = UDim.new(0, 8); tcPad.PaddingBottom = UDim.new(0, 8); tcPad.PaddingLeft = UDim.new(0, 10); tcPad.PaddingRight = UDim.new(0, 10)
local tcLay = Instance.new("UIListLayout", tameCard)
tcLay.SortOrder = Enum.SortOrder.LayoutOrder; tcLay.Padding = UDim.new(0, 6)

local tcHdr = Instance.new("TextLabel", tameCard)
tcHdr.LayoutOrder = 0; tcHdr.Size = UDim2.new(1, 0, 0, 14); tcHdr.BackgroundTransparency = 1
tcHdr.Font = Enum.Font.GothamBlack; tcHdr.TextSize = 10; tcHdr.TextColor3 = Color3.fromRGB(196, 181, 253)
tcHdr.TextXAlignment = Enum.TextXAlignment.Left; tcHdr.Text = "TAMING MONITOR"

local TameRows = {}
for i = 1, 3 do
    local tr = Instance.new("Frame", tameCard)
    tr.LayoutOrder = i; tr.Size = UDim2.new(1, 0, 0, 44); tr.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
    tr.BorderSizePixel = 0; tr.Visible = false
    Instance.new("UICorner", tr).CornerRadius = UDim.new(0, 7)

    local tName = Instance.new("TextLabel", tr)
    tName.Position = UDim2.fromOffset(8, 4); tName.Size = UDim2.new(1, -54, 0, 14); tName.BackgroundTransparency = 1
    tName.Font = Enum.Font.GothamBold; tName.TextSize = 10; tName.TextColor3 = Color3.fromRGB(248, 250, 252)
    tName.TextXAlignment = Enum.TextXAlignment.Left; tName.TextTruncate = Enum.TextTruncate.AtEnd

    local tDist = Instance.new("TextLabel", tr)
    tDist.AnchorPoint = Vector2.new(1, 0); tDist.Position = UDim2.new(1, -8, 0, 4); tDist.Size = UDim2.fromOffset(44, 14)
    tDist.BackgroundTransparency = 1; tDist.Font = Enum.Font.GothamSemibold; tDist.TextSize = 10
    tDist.TextColor3 = Color3.fromRGB(148, 163, 184); tDist.TextXAlignment = Enum.TextXAlignment.Right

    local tInfo = Instance.new("TextLabel", tr)
    tInfo.Position = UDim2.fromOffset(8, 18); tInfo.Size = UDim2.new(1, -16, 0, 12); tInfo.BackgroundTransparency = 1
    tInfo.Font = Enum.Font.Gotham; tInfo.TextSize = 9; tInfo.TextColor3 = Color3.fromRGB(168, 180, 206)
    tInfo.TextXAlignment = Enum.TextXAlignment.Left

    local tmBg = Instance.new("Frame", tr)
    tmBg.Position = UDim2.fromOffset(8, 32); tmBg.Size = UDim2.new(0.5, -10, 0, 5); tmBg.BackgroundColor3 = Color3.fromRGB(12, 14, 24); tmBg.BorderSizePixel = 0
    Instance.new("UICorner", tmBg).CornerRadius = UDim.new(1, 0)
    local tmFill = Instance.new("Frame", tmBg)
    tmFill.Size = UDim2.new(0, 0, 1, 0); tmFill.BackgroundColor3 = Color3.fromRGB(52, 211, 153); tmFill.BorderSizePixel = 0
    Instance.new("UICorner", tmFill).CornerRadius = UDim.new(1, 0)

    local tpBg = Instance.new("Frame", tr)
    tpBg.Position = UDim2.new(0.5, 2, 0, 32); tpBg.Size = UDim2.new(0.5, -10, 0, 5); tpBg.BackgroundColor3 = Color3.fromRGB(12, 14, 24); tpBg.BorderSizePixel = 0
    Instance.new("UICorner", tpBg).CornerRadius = UDim.new(1, 0)
    local tpFill = Instance.new("Frame", tpBg)
    tpFill.Size = UDim2.new(0, 0, 1, 0); tpFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247); tpFill.BorderSizePixel = 0
    Instance.new("UICorner", tpFill).CornerRadius = UDim.new(1, 0)

    TameRows[i] = { frame = tr, name = tName, dist = tDist, info = tInfo, tmFill = tmFill, tpFill = tpFill }
end

-- ==========================================
-- Top-Center Spyglass Target HUD (Shows HP + Torpor cleanly, Draggable anywhere!)
-- ==========================================
local spyHud = Instance.new("Frame", sg)
spyHud.Name = "SpyglassTargetHUD"
spyHud.AnchorPoint = Vector2.new(0.5, 0)
spyHud.Position = UDim2.new(0.5, 0, 0, 50)
spyHud.Size = UDim2.fromOffset(368, 72)
spyHud.BackgroundColor3 = Color3.fromRGB(11, 14, 24)
spyHud.BackgroundTransparency = 0.08
spyHud.BorderSizePixel = 0
spyHud.Visible = false
spyHud.Active = true
spyHud.ZIndex = 68
Instance.new("UICorner", spyHud).CornerRadius = UDim.new(0, 11)
local spyStroke = Instance.new("UIStroke", spyHud)
spyStroke.Color = Color3.fromRGB(251, 146, 60); spyStroke.Transparency = 0.30; spyStroke.Thickness = 1.2

local spyName = Instance.new("TextLabel", spyHud)
spyName.Position = UDim2.fromOffset(12, 6); spyName.Size = UDim2.new(1, -96, 0, 18); spyName.BackgroundTransparency = 1
spyName.Font = Enum.Font.GothamBlack; spyName.TextSize = 13; spyName.TextColor3 = Color3.fromRGB(248, 250, 252)
spyName.TextXAlignment = Enum.TextXAlignment.Left; spyName.TextTruncate = Enum.TextTruncate.AtEnd; spyName.ZIndex = 69

local spyMeta = Instance.new("TextLabel", spyHud)
spyMeta.AnchorPoint = Vector2.new(1, 0); spyMeta.Position = UDim2.new(1, -12, 0, 6); spyMeta.Size = UDim2.fromOffset(82, 18)
spyMeta.BackgroundTransparency = 1; spyMeta.Font = Enum.Font.GothamBold; spyMeta.TextSize = 11
spyMeta.TextColor3 = Color3.fromRGB(148, 163, 184); spyMeta.TextXAlignment = Enum.TextXAlignment.Right; spyMeta.ZIndex = 69

-- HP Bar inside Spyglass HUD
local spyHpBg = Instance.new("Frame", spyHud)
spyHpBg.Position = UDim2.fromOffset(12, 28); spyHpBg.Size = UDim2.new(1, -24, 0, 16)
spyHpBg.BackgroundColor3 = Color3.fromRGB(22, 26, 42); spyHpBg.BorderSizePixel = 0; spyHpBg.ClipsDescendants = true; spyHpBg.ZIndex = 69
Instance.new("UICorner", spyHpBg).CornerRadius = UDim.new(0, 5)

local spyHpFill = Instance.new("Frame", spyHpBg)
spyHpFill.Size = UDim2.new(1, 0, 1, 0); spyHpFill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
spyHpFill.BorderSizePixel = 0; spyHpFill.ZIndex = 70
Instance.new("UICorner", spyHpFill).CornerRadius = UDim.new(0, 5)

local spyHpTxt = Instance.new("TextLabel", spyHpBg)
spyHpTxt.Size = UDim2.new(1, 0, 1, 0); spyHpTxt.BackgroundTransparency = 1
spyHpTxt.Font = Enum.Font.GothamBold; spyHpTxt.TextSize = 10; spyHpTxt.TextColor3 = Color3.new(1, 1, 1)
spyHpTxt.TextStrokeTransparency = 0.45; spyHpTxt.Text = "HP: --"; spyHpTxt.ZIndex = 71

-- Torpor Bar inside Spyglass HUD
local spyTpBg = Instance.new("Frame", spyHud)
spyTpBg.Position = UDim2.fromOffset(12, 48); spyTpBg.Size = UDim2.new(1, -24, 0, 16)
spyTpBg.BackgroundColor3 = Color3.fromRGB(22, 26, 42); spyTpBg.BorderSizePixel = 0; spyTpBg.ClipsDescendants = true; spyTpBg.ZIndex = 69
Instance.new("UICorner", spyTpBg).CornerRadius = UDim.new(0, 5)

local spyTpFill = Instance.new("Frame", spyTpBg)
spyTpFill.Size = UDim2.new(0, 0, 1, 0); spyTpFill.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
spyTpFill.BorderSizePixel = 0; spyTpFill.ZIndex = 70
Instance.new("UICorner", spyTpFill).CornerRadius = UDim.new(0, 5)

local spyTpTxt = Instance.new("TextLabel", spyTpBg)
spyTpTxt.Size = UDim2.new(1, 0, 1, 0); spyTpTxt.BackgroundTransparency = 1
spyTpTxt.Font = Enum.Font.GothamBold; spyTpTxt.TextSize = 10; spyTpTxt.TextColor3 = Color3.new(1, 1, 1)
spyTpTxt.TextStrokeTransparency = 0.45; spyTpTxt.Text = "TORPOR: --"; spyTpTxt.ZIndex = 71

local Conns = {}
-- Draggable Spyglass HUD (User can drag to Top-Center OR Bottom-Center freely!)
do
    local sDrag, sStart, sPos
    spyHud.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            sDrag = true; sStart = inp.Position; sPos = spyHud.Position
        end
    end)
    Conns.spyDragM = UserInputService.InputChanged:Connect(function(inp)
        if sDrag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - sStart
            spyHud.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
        end
    end)
    Conns.spyDragE = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then sDrag = false end
    end)
end

local function hideAllOverlays()
    for i = 1, MAX_MARKERS do MarkerPool[i].holder.Visible = false end
    pinTracer.Visible = false
    pinArrowWrap.Visible = false
    pinPill.Visible = false
    spyHud.Visible = false
    pvpBanner.Visible = false
    rareBanner.Visible = false
    tameCard.Visible = false
end

-- ==========================================
-- Main Control Window (2 Animated Tabs: Controls | Live Radar)
-- ==========================================
local closing = false
local root, rootScale

local function bindSpring(btn, scObj, hS, pS)
    local sc = scObj or btn:FindFirstChildOfClass("UIScale")
    if not sc then sc = Instance.new("UIScale"); sc.Scale = 1; sc.Parent = btn end
    local hov = false
    btn.MouseEnter:Connect(function()
        hov = true
        TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = hS or 1.04 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        hov = false
        TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    end)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = pS or 0.94 }):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hov and (hS or 1.04) or 1 }):Play()
    end)
    return sc
end

-- Instant zero-flicker Lighting guard (never touches ClockTime)
Conns.lightChanged = Lighting.Changed:Connect(function(prop)
    if inLightGuard or not State.Alive then return end
    if prop == "Brightness" or prop == "Ambient" or prop == "OutdoorAmbient"
        or prop == "ExposureCompensation" or prop == "GlobalShadows"
        or prop == "FogStart" or prop == "FogEnd" then
        pcall(enforceSafeVisualsFrame)
    end
end)

-- Instant combat target lock when CreatureHealth syncs a hit!
if CreatureHealthMod and CreatureHealthMod.changed then
    Conns.chChanged = CreatureHealthMod.changed:Connect(function(cid)
        if not State.Alive or type(cid) ~= "number" then return end
        local m = findCreatureById(cid)
        if m then
            local hp, mhp = getCreatureHP(m)
            local prev = PrevCrStats[cid]
            if not prev or (hp and prev.hp and hp < prev.hp - 0.1) or (hp and mhp and hp < mhp) then
                tryLockCombatTarget(m)
            end
        end
    end)
end

local function shutdown(instant)
    if closing then return end
    closing = true
    State.Alive = false
    pcall(function() RunService:UnbindFromRenderStep("KoYoX_PrimalSafeVisuals") end)
    applySafeVisuals()
    hideAllOverlays()
    local function clean()
        for _, c in pairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns)
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
        if env and env.__KOYOX_PRIMAL_SHUTDOWN == shutdown then env.__KOYOX_PRIMAL_SHUTDOWN = nil end
    end
    if instant or not root or not rootScale then clean(); return end
    TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
    TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
    task.delay(0.19, clean)
end
if env then env.__KOYOX_PRIMAL_SHUTDOWN = shutdown end

local WIN_W, WIN_H = 468, 578
root = Instance.new("Frame", sg)
root.Name = "PrimalScoutWindow"
root.Size = UDim2.fromOffset(WIN_W, WIN_H)
root.Position = UDim2.new(0, 24, 0.5, -math.floor(WIN_H * 0.5) + 16)
root.BackgroundColor3 = Color3.fromRGB(11, 13, 22)
root.BackgroundTransparency = 1
root.BorderSizePixel = 0
root.ClipsDescendants = true
root.Active = true
Instance.new("UICorner", root).CornerRadius = UDim.new(0, 14)

rootScale = Instance.new("UIScale", root)
rootScale.Scale = 0.86
TweenService:Create(rootScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
TweenService:Create(root, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Position = UDim2.new(0, 24, 0.5, -math.floor(WIN_H * 0.5)),
    BackgroundTransparency = 0.04,
}):Play()

local rStroke = Instance.new("UIStroke", root)
rStroke.Color = Color3.fromRGB(52, 211, 153); rStroke.Transparency = 0.35; rStroke.Thickness = 1.2
TweenService:Create(rStroke, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Color = Color3.fromRGB(148, 163, 184), Transparency = 0.78,
}):Play()

local topStripe = Instance.new("Frame", root)
topStripe.Size = UDim2.new(1, 0, 0, 3); topStripe.BorderSizePixel = 0; topStripe.BackgroundColor3 = Color3.new(1, 1, 1)
local stripeGrad = Instance.new("UIGradient", topStripe)
stripeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(52, 211, 153)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(168, 85, 247)),
})

-- Header Bar (Draggable)
local header = Instance.new("Frame", root)
header.Position = UDim2.fromOffset(0, 3); header.Size = UDim2.new(1, 0, 0, 44)
header.BackgroundColor3 = Color3.fromRGB(16, 19, 31); header.BorderSizePixel = 0

local brandX = 12
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then
                    local img = Instance.new("ImageLabel", header)
                    img.Position = UDim2.fromOffset(10, 8); img.Size = UDim2.fromOffset(48, 28)
                    img.BackgroundTransparency = 1; img.Image = u; img.ScaleType = Enum.ScaleType.Fit
                    brandX = 64
                    break
                end
            end
        end
    end
end

local titleLbl = Instance.new("TextLabel", header)
titleLbl.Position = UDim2.fromOffset(brandX, 6); titleLbl.Size = UDim2.fromOffset(180, 18); titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack; titleLbl.TextSize = 13; titleLbl.TextColor3 = Color3.fromRGB(244, 246, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left; titleLbl.Text = "PRIMAL SCOUT v2.0"

local safeBadge = Instance.new("TextLabel", header)
safeBadge.Position = UDim2.fromOffset(brandX, 24); safeBadge.Size = UDim2.fromOffset(195, 14); safeBadge.BackgroundTransparency = 1
safeBadge.Font = Enum.Font.GothamSemibold; safeBadge.TextSize = 9; safeBadge.TextColor3 = Color3.fromRGB(52, 211, 153)
safeBadge.TextXAlignment = Enum.TextXAlignment.Left; safeBadge.Text = "100% READ-ONLY  |  ZERO REMOTES"

local masterBtn = Instance.new("TextButton", header)
masterBtn.AnchorPoint = Vector2.new(1, 0.5); masterBtn.Position = UDim2.new(1, -66, 0.5, 0); masterBtn.Size = UDim2.fromOffset(66, 24)
masterBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74); masterBtn.Font = Enum.Font.GothamBold; masterBtn.TextSize = 10
masterBtn.TextColor3 = Color3.new(1, 1, 1); masterBtn.Text = "ESP: ON"; masterBtn.AutoButtonColor = false; masterBtn.BorderSizePixel = 0
Instance.new("UICorner", masterBtn).CornerRadius = UDim.new(1, 0)
bindSpring(masterBtn, nil, 1.06, 0.92)
masterBtn.MouseButton1Click:Connect(function()
    State.MasterOn = not State.MasterOn
    masterBtn.Text = State.MasterOn and "ESP: ON" or "ESP: OFF"
    TweenService:Create(masterBtn, TweenInfo.new(0.18), {
        BackgroundColor3 = State.MasterOn and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(71, 85, 105),
    }):Play()
    if not State.MasterOn then hideAllOverlays() end
    applySafeVisuals()
end)

local minBtn = Instance.new("TextButton", header)
minBtn.AnchorPoint = Vector2.new(1, 0.5); minBtn.Position = UDim2.new(1, -36, 0.5, 0); minBtn.Size = UDim2.fromOffset(22, 22)
minBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 54); minBtn.Font = Enum.Font.GothamBold; minBtn.TextSize = 14
minBtn.TextColor3 = Color3.fromRGB(203, 213, 225); minBtn.Text = "-"; minBtn.AutoButtonColor = false; minBtn.BorderSizePixel = 0
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
bindSpring(minBtn, nil, 1.08, 0.90)

-- Clickable Floating Reopen Pill (Shown when minimized with [-] or [RightShift]!)
local miniPill = Instance.new("TextButton", sg)
miniPill.Name = "PrimalMiniPill"
miniPill.Position = UDim2.fromOffset(20, 62)
miniPill.Size = UDim2.fromOffset(162, 32)
miniPill.BackgroundColor3 = Color3.fromRGB(13, 16, 28)
miniPill.BackgroundTransparency = 0.06
miniPill.Text = ""
miniPill.AutoButtonColor = false
miniPill.BorderSizePixel = 0
miniPill.Visible = false
miniPill.ZIndex = 80
Instance.new("UICorner", miniPill).CornerRadius = UDim.new(1, 0)
local mpScale = bindSpring(miniPill, nil, 1.06, 0.92)
local mpStroke = Instance.new("UIStroke", miniPill)
mpStroke.Color = Color3.fromRGB(52, 211, 153); mpStroke.Transparency = 0.25; mpStroke.Thickness = 1.2

local mpDot = Instance.new("Frame", miniPill)
mpDot.AnchorPoint = Vector2.new(0, 0.5); mpDot.Position = UDim2.new(0, 12, 0.5, 0); mpDot.Size = UDim2.fromOffset(8, 8)
mpDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153); mpDot.BorderSizePixel = 0; mpDot.ZIndex = 81
Instance.new("UICorner", mpDot).CornerRadius = UDim.new(1, 0)

local mpTxt = Instance.new("TextLabel", miniPill)
mpTxt.Position = UDim2.fromOffset(26, 0); mpTxt.Size = UDim2.new(1, -34, 1, 0); mpTxt.BackgroundTransparency = 1
mpTxt.Font = Enum.Font.GothamBold; mpTxt.TextSize = 11; mpTxt.TextColor3 = Color3.fromRGB(244, 246, 255)
mpTxt.TextXAlignment = Enum.TextXAlignment.Left; mpTxt.Text = "PRIMAL SCOUT  [+]" ; mpTxt.ZIndex = 81

local function setMenuOpen(openNow)
    State.MenuOpen = (openNow == true)
    if State.StealthHidden then
        root.Visible = false
        miniPill.Visible = false
        return
    end
    if State.MenuOpen then
        miniPill.Visible = false
        root.Visible = true
        rootScale.Scale = 0.86
        root.BackgroundTransparency = 0.45
        TweenService:Create(rootScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        TweenService:Create(root, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.04 }):Play()
    else
        TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.86 }):Play()
        TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 0.70 }):Play()
        task.delay(0.18, function()
            if not State.MenuOpen and not State.StealthHidden and State.Alive then
                root.Visible = false
                root.BackgroundTransparency = 0.04
                miniPill.Visible = true
                mpScale.Scale = 0.74
                TweenService:Create(mpScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            end
        end)
    end
end

minBtn.MouseButton1Click:Connect(function() setMenuOpen(false) end)
miniPill.MouseButton1Click:Connect(function() setMenuOpen(true) end)

local closeBtn = Instance.new("TextButton", header)
closeBtn.AnchorPoint = Vector2.new(1, 0.5); closeBtn.Position = UDim2.new(1, -10, 0.5, 0); closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.BackgroundColor3 = Color3.fromRGB(44, 32, 42); closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 11
closeBtn.TextColor3 = Color3.fromRGB(248, 180, 180); closeBtn.Text = "X"; closeBtn.AutoButtonColor = false; closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
bindSpring(closeBtn, nil, 1.08, 0.90)
closeBtn.MouseEnter:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(220, 38, 38), TextColor3 = Color.new(1, 1, 1) }):Play() end)
closeBtn.MouseLeave:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(44, 32, 42), TextColor3 = Color3.fromRGB(248, 180, 180) }):Play() end)
closeBtn.MouseButton1Click:Connect(function() shutdown(false) end)

-- Draggable Header
do
    local drag, dStart, sPos
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = true; dStart = inp.Position; sPos = root.Position end
    end)
    Conns.dragM = UserInputService.InputChanged:Connect(function(inp)
        if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dStart
            root.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
        end
    end)
    Conns.dragE = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end)
end

-- Live Status Banner
local banner = Instance.new("Frame", root)
banner.Position = UDim2.fromOffset(12, 54); banner.Size = UDim2.new(1, -24, 0, 40)
banner.BackgroundColor3 = Color3.fromRGB(16, 20, 34); banner.BorderSizePixel = 0
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 9)
local bnStroke = Instance.new("UIStroke", banner)
bnStroke.Color = Color3.fromRGB(56, 189, 248); bnStroke.Transparency = 0.65

local liveTopLbl = Instance.new("TextLabel", banner)
liveTopLbl.Position = UDim2.fromOffset(12, 4); liveTopLbl.Size = UDim2.new(1, -24, 0, 16); liveTopLbl.BackgroundTransparency = 1
liveTopLbl.Font = Enum.Font.GothamBold; liveTopLbl.TextSize = 11; liveTopLbl.TextColor3 = Color3.fromRGB(241, 245, 249)
liveTopLbl.TextXAlignment = Enum.TextXAlignment.Left; liveTopLbl.Text = "Scanning PRIMAL world..."

local liveSubLbl = Instance.new("TextLabel", banner)
liveSubLbl.Position = UDim2.fromOffset(12, 21); liveSubLbl.Size = UDim2.new(1, -24, 0, 14); liveSubLbl.BackgroundTransparency = 1
liveSubLbl.Font = Enum.Font.Gotham; liveSubLbl.TextSize = 10; liveSubLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
liveSubLbl.TextXAlignment = Enum.TextXAlignment.Left; liveSubLbl.Text = "Ores: 0  |  Nests: 0  |  Boss: None"

-- Animated 2-Tab Bar (Controls | Live Radar & Pin)
local tabBar = Instance.new("Frame", root)
tabBar.Position = UDim2.fromOffset(12, 100); tabBar.Size = UDim2.new(1, -24, 0, 32)
tabBar.BackgroundColor3 = Color3.fromRGB(17, 20, 32); tabBar.BorderSizePixel = 0
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)
local tbIn = Instance.new("Frame", tabBar)
tbIn.Position = UDim2.fromOffset(3, 3); tbIn.Size = UDim2.new(1, -6, 1, -6); tbIn.BackgroundTransparency = 1

local tabPill = Instance.new("Frame", tbIn)
tabPill.Size = UDim2.new(0.5, -2, 1, 0); tabPill.Position = UDim2.new(0, 1, 0, 0)
tabPill.BackgroundColor3 = Color3.fromRGB(16, 185, 129); tabPill.BackgroundTransparency = 0.08; tabPill.BorderSizePixel = 0; tabPill.ZIndex = 1
Instance.new("UICorner", tabPill).CornerRadius = UDim.new(0, 6)

local tabCtrlBtn = Instance.new("TextButton", tbIn)
tabCtrlBtn.Size = UDim2.new(0.5, 0, 1, 0); tabCtrlBtn.BackgroundTransparency = 1
tabCtrlBtn.Font = Enum.Font.GothamBold; tabCtrlBtn.TextSize = 11; tabCtrlBtn.TextColor3 = Color3.new(1, 1, 1)
tabCtrlBtn.Text = "ESP & Visual Controls"; tabCtrlBtn.ZIndex = 2
bindSpring(tabCtrlBtn, nil, 1.03, 0.95)

local tabRadarBtn = Instance.new("TextButton", tbIn)
tabRadarBtn.Position = UDim2.new(0.5, 0, 0, 0); tabRadarBtn.Size = UDim2.new(0.5, 0, 1, 0); tabRadarBtn.BackgroundTransparency = 1
tabRadarBtn.Font = Enum.Font.GothamBold; tabRadarBtn.TextSize = 11; tabRadarBtn.TextColor3 = Color3.fromRGB(156, 169, 192)
tabRadarBtn.Text = "Live Radar & Pin"; tabRadarBtn.ZIndex = 2
bindSpring(tabRadarBtn, nil, 1.03, 0.95)

-- Reusable Pure-Vector Animated Dropdown Factory (Never click-to-cycle!)
local activeDropdownClose = nil
local function createDropdown(parent, cfg)
    local open = false
    local curVal = cfg.initial

    local holder = Instance.new("Frame", parent)
    holder.Position = cfg.position; holder.Size = cfg.size; holder.BackgroundTransparency = 1; holder.ZIndex = cfg.zBase or 35

    local btn = Instance.new("TextButton", holder)
    btn.Size = UDim2.new(1, 0, 1, 0); btn.BackgroundColor3 = Color3.fromRGB(24, 29, 46)
    btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Text = ""; btn.ZIndex = (cfg.zBase or 35) + 1
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    local bStr = Instance.new("UIStroke", btn); bStr.Color = cfg.accent; bStr.Transparency = 0.55
    bindSpring(btn, nil, 1.02, 0.96)

    local lbl = Instance.new("TextLabel", btn)
    lbl.Position = UDim2.fromOffset(9, 0); lbl.Size = UDim2.new(1, -28, 1, 0); lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11; lbl.TextColor3 = cfg.accent
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextTruncate = Enum.TextTruncate.AtEnd; lbl.ZIndex = (cfg.zBase or 35) + 2

    local chev = Instance.new("Frame", btn)
    chev.AnchorPoint = Vector2.new(1, 0.5); chev.Position = UDim2.new(1, -8, 0.5, 0); chev.Size = UDim2.fromOffset(14, 14)
    chev.BackgroundTransparency = 1; chev.ZIndex = (cfg.zBase or 35) + 2
    local cL = Instance.new("Frame", chev)
    cL.AnchorPoint = Vector2.new(0.5, 0.5); cL.Position = UDim2.new(0.5, -2.5, 0.5, 0); cL.Size = UDim2.fromOffset(7, 2); cL.Rotation = 45
    cL.BackgroundColor3 = cfg.accent; cL.BorderSizePixel = 0; cL.ZIndex = (cfg.zBase or 35) + 3; Instance.new("UICorner", cL).CornerRadius = UDim.new(1, 0)
    local cR = Instance.new("Frame", chev)
    cR.AnchorPoint = Vector2.new(0.5, 0.5); cR.Position = UDim2.new(0.5, 2.5, 0.5, 0); cR.Size = UDim2.fromOffset(7, 2); cR.Rotation = -45
    cR.BackgroundColor3 = cfg.accent; cR.BorderSizePixel = 0; cR.ZIndex = (cfg.zBase or 35) + 3; Instance.new("UICorner", cR).CornerRadius = UDim.new(1, 0)

    local fullH = (#cfg.options * 28) + 8
    local menu = Instance.new("Frame", holder)
    menu.Position = UDim2.new(0, 0, 1, 5); menu.Size = UDim2.new(1, 0, 0, 0)
    menu.BackgroundColor3 = Color3.fromRGB(16, 19, 34); menu.BorderSizePixel = 0
    menu.ClipsDescendants = true; menu.Visible = false; menu.ZIndex = 55
    Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 8)
    local mStr = Instance.new("UIStroke", menu); mStr.Color = cfg.accent; mStr.Transparency = 0.35
    local mPad = Instance.new("UIPadding", menu)
    mPad.PaddingTop = UDim.new(0, 4); mPad.PaddingBottom = UDim.new(0, 4); mPad.PaddingLeft = UDim.new(0, 4); mPad.PaddingRight = UDim.new(0, 4)
    local mLay = Instance.new("UIListLayout", menu); mLay.SortOrder = Enum.SortOrder.LayoutOrder; mLay.Padding = UDim.new(0, 2)

    local refs = {}
    local function sync()
        for _, o in ipairs(cfg.options) do
            if o.value == curVal then lbl.Text = o.short or o.label; break end
        end
        for _, it in ipairs(refs) do
            local sel = (it.v == curVal)
            it.pill.Visible = sel
            it.txt.TextColor3 = sel and cfg.accent or Color3.fromRGB(226, 232, 240)
            it.btn.BackgroundTransparency = sel and 0.15 or 1
        end
    end

    local function close()
        if not open then return end
        open = false
        if activeDropdownClose == close then activeDropdownClose = nil end
        TweenService:Create(chev, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
        TweenService:Create(menu, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Size = UDim2.new(1, 0, 0, 0) }):Play()
        task.delay(0.19, function() if not open and State.Alive then menu.Visible = false end end)
    end

    btn.MouseButton1Click:Connect(function()
        if open then close(); return end
        if activeDropdownClose and activeDropdownClose ~= close then activeDropdownClose() end
        open = true; activeDropdownClose = close
        menu.Visible = true; menu.Size = UDim2.new(1, 0, 0, 0)
        TweenService:Create(chev, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 180 }):Play()
        TweenService:Create(menu, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, fullH) }):Play()
    end)

    for idx, opt in ipairs(cfg.options) do
        local ob = Instance.new("TextButton", menu)
        ob.LayoutOrder = idx; ob.Size = UDim2.new(1, 0, 0, 26)
        ob.BackgroundColor3 = Color3.fromRGB(36, 44, 72); ob.BackgroundTransparency = 1
        ob.AutoButtonColor = false; ob.BorderSizePixel = 0; ob.Text = ""; ob.ZIndex = 56
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 6)

        local pill = Instance.new("Frame", ob)
        pill.AnchorPoint = Vector2.new(0, 0.5); pill.Position = UDim2.new(0, 3, 0.5, 0); pill.Size = UDim2.fromOffset(3, 14)
        pill.BackgroundColor3 = cfg.accent; pill.BorderSizePixel = 0; pill.Visible = false; pill.ZIndex = 57
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local ot = Instance.new("TextLabel", ob)
        ot.Position = UDim2.fromOffset(10, 0); ot.Size = UDim2.new(1, -14, 1, 0); ot.BackgroundTransparency = 1
        ot.Font = Enum.Font.GothamSemibold; ot.TextSize = 11; ot.TextXAlignment = Enum.TextXAlignment.Left; ot.Text = opt.label; ot.ZIndex = 57

        ob.MouseEnter:Connect(function() TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = 0.1 }):Play() end)
        ob.MouseLeave:Connect(function()
            local sel = (opt.value == curVal)
            TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = sel and 0.15 or 1 }):Play()
        end)
        ob.MouseButton1Click:Connect(function()
            curVal = opt.value; sync(); cfg.onSelect(opt.value); saveCfg(); close()
        end)
        table.insert(refs, { v = opt.value, btn = ob, txt = ot, pill = pill })
    end
    sync()
    return close
end

-- ==========================================
-- TAB 1: ESP & Visual Controls Page
-- ==========================================
local ctrlPage = Instance.new("Frame", root)
ctrlPage.Position = UDim2.fromOffset(12, 140)
ctrlPage.Size = UDim2.new(1, -24, 1, -168)
ctrlPage.BackgroundTransparency = 1
ctrlPage.Visible = true

-- Row 1: Dino Search + Min Level Dropdown
local searchBox = Instance.new("TextBox", ctrlPage)
searchBox.Size = UDim2.new(0.56, -4, 0, 30)
searchBox.BackgroundColor3 = Color3.fromRGB(17, 20, 34); searchBox.Font = Enum.Font.GothamMedium; searchBox.TextSize = 12
searchBox.TextColor3 = Color3.fromRGB(248, 250, 252); searchBox.PlaceholderText = "Filter dino (e.g. rex, wyvern, sarco)"
searchBox.PlaceholderColor3 = Color3.fromRGB(115, 128, 152); searchBox.Text = State.SpeciesFilter
searchBox.ClearTextOnFocus = false; searchBox.TextXAlignment = Enum.TextXAlignment.Left; searchBox.ZIndex = 31
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)
local sbPad = Instance.new("UIPadding", searchBox); sbPad.PaddingLeft = UDim.new(0, 10); sbPad.PaddingRight = UDim.new(0, 8)
local sbStroke = Instance.new("UIStroke", searchBox); sbStroke.Color = Color3.fromRGB(99, 102, 241); sbStroke.Transparency = 0.65
searchBox:GetPropertyChangedSignal("Text"):Connect(function() State.SpeciesFilter = searchBox.Text or "" end)

createDropdown(ctrlPage, {
    position = UDim2.new(0.56, 4, 0, 0),
    size = UDim2.new(0.44, -4, 0, 30),
    accent = Color3.fromRGB(253, 224, 71),
    initial = State.MinLevel,
    zBase = 40,
    options = {
        { value = 0,   short = "Min Lv: Any",  label = "Min Lv: Any (All)" },
        { value = 50,  short = "Min Lv: 50+",  label = "Min Lv: 50+" },
        { value = 100, short = "Min Lv: 100+", label = "Min Lv: 100+ (Rare)" },
        { value = 120, short = "Min Lv: 120+", label = "Min Lv: 120+ (High)" },
        { value = 140, short = "Min Lv: 140+", label = "Min Lv: 140+ (Max)" },
    },
    onSelect = function(v) State.MinLevel = v end,
})

-- Row 2: Ore Filter Dropdown
createDropdown(ctrlPage, {
    position = UDim2.fromOffset(0, 36),
    size = UDim2.new(1, 0, 0, 30),
    accent = Color3.fromRGB(103, 232, 249),
    initial = State.OreFilter,
    zBase = 34,
    options = {
        { value = "RareOres",    label = "Ores: All Rare (Metal / Crystal / Oil / Obsidian)" },
        { value = "Metal",       label = "Ores: Metal / Rich Metal Only" },
        { value = "Crystal",     label = "Ores: Crystal / Pearls / Gems Only" },
        { value = "OilObsidian", label = "Ores: Oil & Obsidian Only" },
        { value = "WithFlint",   label = "Ores: All Ores + Flint Rocks" },
        { value = "RareFlora",   label = "Rare Flora: Mushrooms / Flowers / Sap" },
    },
    onSelect = function(v) State.OreFilter = v end,
})

-- Two-Column Toggles (Balanced 7 + 7)
local leftCol = Instance.new("Frame", ctrlPage)
leftCol.Position = UDim2.fromOffset(0, 74); leftCol.Size = UDim2.new(0.5, -4, 0, 276)
leftCol.BackgroundColor3 = Color3.fromRGB(15, 18, 30); leftCol.BorderSizePixel = 0
Instance.new("UICorner", leftCol).CornerRadius = UDim.new(0, 10)
local lcPad = Instance.new("UIPadding", leftCol); lcPad.PaddingTop = UDim.new(0, 7); lcPad.PaddingLeft = UDim.new(0, 7); lcPad.PaddingRight = UDim.new(0, 7)
local lcLay = Instance.new("UIListLayout", leftCol); lcLay.SortOrder = Enum.SortOrder.LayoutOrder; lcLay.Padding = UDim.new(0, 5)

local rightCol = Instance.new("Frame", ctrlPage)
rightCol.Position = UDim2.new(0.5, 4, 0, 74); rightCol.Size = UDim2.new(0.5, -4, 0, 276)
rightCol.BackgroundColor3 = Color3.fromRGB(15, 18, 30); rightCol.BorderSizePixel = 0
Instance.new("UICorner", rightCol).CornerRadius = UDim.new(0, 10)
local rcPad = Instance.new("UIPadding", rightCol); rcPad.PaddingTop = UDim.new(0, 7); rcPad.PaddingLeft = UDim.new(0, 7); rcPad.PaddingRight = UDim.new(0, 7)
local rcLay = Instance.new("UIListLayout", rightCol); rcLay.SortOrder = Enum.SortOrder.LayoutOrder; rcLay.Padding = UDim.new(0, 5)

local function addSectionHeader(parent, text)
    local h = Instance.new("TextLabel", parent)
    h.Size = UDim2.new(1, 0, 0, 14); h.BackgroundTransparency = 1; h.Font = Enum.Font.GothamBold; h.TextSize = 9
    h.TextColor3 = Color3.fromRGB(130, 148, 178); h.TextXAlignment = Enum.TextXAlignment.Left; h.Text = text
end

local function addToggle(parent, label, key, accent, onChange)
    local row = Instance.new("TextButton", parent)
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
    row.AutoButtonColor = false; row.BorderSizePixel = 0; row.Text = ""
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

    local bar = Instance.new("Frame", row)
    bar.AnchorPoint = Vector2.new(0, 0.5); bar.Position = UDim2.new(0, 4, 0.5, 0); bar.Size = UDim2.fromOffset(3, 14); bar.BorderSizePixel = 0
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local txt = Instance.new("TextLabel", row)
    txt.Position = UDim2.fromOffset(12, 0); txt.Size = UDim2.new(1, -52, 1, 0); txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium; txt.TextSize = 11; txt.TextXAlignment = Enum.TextXAlignment.Left; txt.Text = label; txt.TextTruncate = Enum.TextTruncate.AtEnd

    local pill = Instance.new("Frame", row)
    pill.AnchorPoint = Vector2.new(1, 0.5); pill.Position = UDim2.new(1, -7, 0.5, 0); pill.Size = UDim2.fromOffset(32, 17); pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", pill)
    knob.AnchorPoint = Vector2.new(0, 0.5); knob.Size = UDim2.fromOffset(13, 13); knob.BackgroundColor3 = Color3.new(1, 1, 1); knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function sync(anim)
        local on = State[key] == true
        local d = anim and 0.20 or 0.01
        TweenService:Create(pill, TweenInfo.new(d, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            BackgroundColor3 = on and accent or Color3.fromRGB(48, 56, 78),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(d, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = on and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
        TweenService:Create(bar, TweenInfo.new(d), { BackgroundColor3 = on and accent or Color3.fromRGB(58, 66, 88) }):Play()
        txt.TextColor3 = on and Color3.fromRGB(248, 250, 252) or Color3.fromRGB(148, 163, 184)
    end
    sync(false)

    row.MouseEnter:Connect(function() TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(28, 34, 54) }):Play() end)
    row.MouseLeave:Connect(function() TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(22, 26, 42) }):Play() end)
    row.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        sync(true); saveCfg()
        if onChange then onChange(State[key]) end
    end)
end

addSectionHeader(leftCol, "CREATURES, TAMING & PVP")
addToggle(leftCol, "Wild Dinos",       "ShowWild",      Color3.fromRGB(251, 146, 60))
addToggle(leftCol, "Tamed Dinos",      "ShowTamed",     Color3.fromRGB(52, 211, 153))
addToggle(leftCol, "HP & Torpor",      "ShowHP",        Color3.fromRGB(74, 222, 128), function(v) State.ShowTorpor = v end)
addToggle(leftCol, "Taming Monitor",   "TamingMonitor", Color3.fromRGB(168, 85, 247))
addToggle(leftCol, "Players & Sleep",  "ShowPlayers",   Color3.fromRGB(248, 113, 113), function(v) State.ShowSleepers = v end)
addToggle(leftCol, "PvP Ambush Alert", "PvPAlert",      Color3.fromRGB(244, 63, 94))
addToggle(leftCol, "Rare 130+ Ping",   "RareAlert",     Color3.fromRGB(251, 191, 36))

addSectionHeader(rightCol, "ORES, LOOT, RAID & VISUALS")
addToggle(rightCol, "Ores & Rare",      "ShowOres",       Color3.fromRGB(103, 232, 249))
addToggle(rightCol, "Supply Drops",     "ShowDrops",      Color3.fromRGB(56, 189, 248))
addToggle(rightCol, "Nests & Eggs",     "ShowNests",      Color3.fromRGB(232, 121, 249), function(v) State.ShowEggs = v end)
addToggle(rightCol, "Beaver Dams",      "ShowDams",       Color3.fromRGB(45, 212, 191))
addToggle(rightCol, "Raid Containers",  "ShowContainers", Color3.fromRGB(203, 213, 225))
addToggle(rightCol, "Fullbright",       "Fullbright",     Color3.fromRGB(250, 204, 21), applySafeVisuals)
addToggle(rightCol, "Clear Fog & Water","NoFogWater",     Color3.fromRGB(125, 211, 252), applySafeVisuals)

-- Max Render Distance Slider
local distCard = Instance.new("Frame", ctrlPage)
distCard.Position = UDim2.new(0, 0, 1, -48); distCard.Size = UDim2.new(1, 0, 0, 44)
distCard.BackgroundColor3 = Color3.fromRGB(15, 18, 30); distCard.BorderSizePixel = 0
Instance.new("UICorner", distCard).CornerRadius = UDim.new(0, 10)

local distTitle = Instance.new("TextLabel", distCard)
distTitle.Position = UDim2.fromOffset(12, 5); distTitle.Size = UDim2.new(0.65, 0, 0, 14); distTitle.BackgroundTransparency = 1
distTitle.Font = Enum.Font.GothamBold; distTitle.TextSize = 10; distTitle.TextColor3 = Color3.fromRGB(148, 163, 184)
distTitle.TextXAlignment = Enum.TextXAlignment.Left; distTitle.Text = "MAX SCOUT DISTANCE"

local distVal = Instance.new("TextLabel", distCard)
distVal.AnchorPoint = Vector2.new(1, 0); distVal.Position = UDim2.new(1, -12, 0, 5); distVal.Size = UDim2.fromOffset(80, 14)
distVal.BackgroundTransparency = 1; distVal.Font = Enum.Font.GothamBold; distVal.TextSize = 11
distVal.TextColor3 = Color3.fromRGB(56, 189, 248); distVal.TextXAlignment = Enum.TextXAlignment.Right; distVal.Text = tostring(State.MaxDist) .. "m"

local track = Instance.new("TextButton", distCard)
track.Position = UDim2.fromOffset(12, 26); track.Size = UDim2.new(1, -24, 0, 8)
track.BackgroundColor3 = Color3.fromRGB(30, 36, 56); track.AutoButtonColor = false; track.BorderSizePixel = 0; track.Text = ""
Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame", track)
fill.Size = UDim2.new(math.clamp((State.MaxDist - 200) / 3800, 0, 1), 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(56, 189, 248); fill.BorderSizePixel = 0
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
local fg = Instance.new("UIGradient", fill)
fg.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(52, 211, 153)), ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)) })

do
    local dragging = false
    local function setFromX(absX)
        local rel = math.clamp((absX - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
        State.MaxDist = math.floor((200 + rel * 3800) / 50) * 50
        fill.Size = UDim2.new(rel, 0, 1, 0)
        distVal.Text = tostring(State.MaxDist) .. "m"
    end
    track.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; setFromX(inp.Position.X) end
    end)
    Conns.slMove = UserInputService.InputChanged:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then setFromX(inp.Position.X) end
    end)
    Conns.slEnd = UserInputService.InputEnded:Connect(function(inp)
        if dragging and inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false; saveCfg() end
    end)
end

-- ==========================================
-- TAB 2: Live Radar List & Pin Target Page
-- ==========================================
local radarPage = Instance.new("Frame", root)
radarPage.Position = UDim2.fromOffset(12, 140)
radarPage.Size = UDim2.new(1, -24, 1, -168)
radarPage.BackgroundTransparency = 1
radarPage.Visible = false

local rebuildRadarList

createDropdown(radarPage, {
    position = UDim2.fromOffset(0, 0),
    size = UDim2.new(0.56, -4, 0, 30),
    accent = Color3.fromRGB(56, 189, 248),
    initial = State.RadarCategory,
    zBase = 40,
    options = {
        { value = "All",       short = "Show: All Targets",     label = "Show: All Nearby Targets" },
        { value = "HighDinos", short = "Show: Lv 100+ & Boss",  label = "Show: Lv 100+ Dinos & Bosses" },
        { value = "WildDinos", short = "Show: All Dinos",       label = "Show: All Wild & Tamed Dinos" },
        { value = "Ores",      short = "Show: Ores & Rare",     label = "Show: Ores & Rare Resources" },
        { value = "Loot",      short = "Show: Drops/Nests/Dams",label = "Show: Drops, Nests, Eggs & Dams" },
        { value = "Players",   short = "Show: Players & Raid",  label = "Show: Players, Sleepers & Raid" },
    },
    onSelect = function(v) State.RadarCategory = v; if rebuildRadarList then rebuildRadarList() end end,
})

createDropdown(radarPage, {
    position = UDim2.new(0.56, 4, 0, 0),
    size = UDim2.new(0.44, -4, 0, 30),
    accent = Color3.fromRGB(196, 181, 253),
    initial = State.RadarSort,
    zBase = 40,
    options = {
        { value = "Closest",   short = "Sort: Closest",    label = "Sort: Closest Distance" },
        { value = "HighLevel", short = "Sort: High Level", label = "Sort: Highest Level First" },
    },
    onSelect = function(v) State.RadarSort = v; if rebuildRadarList then rebuildRadarList() end end,
})

local radarScroll = Instance.new("ScrollingFrame", radarPage)
radarScroll.Position = UDim2.fromOffset(0, 38)
radarScroll.Size = UDim2.new(1, 0, 1, -42)
radarScroll.BackgroundColor3 = Color3.fromRGB(15, 18, 30)
radarScroll.BorderSizePixel = 0
radarScroll.ScrollBarThickness = 5
radarScroll.ScrollBarImageColor3 = Color3.fromRGB(139, 92, 246)
radarScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
radarScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", radarScroll).CornerRadius = UDim.new(0, 10)
local rsPad = Instance.new("UIPadding", radarScroll)
rsPad.PaddingTop = UDim.new(0, 6); rsPad.PaddingBottom = UDim.new(0, 6); rsPad.PaddingLeft = UDim.new(0, 6); rsPad.PaddingRight = UDim.new(0, 10)
local rsLay = Instance.new("UIListLayout", radarScroll)
rsLay.SortOrder = Enum.SortOrder.LayoutOrder; rsLay.Padding = UDim.new(0, 5)

local RADAR_POOL_SIZE = 32
local RadarRows = {}
for i = 1, RADAR_POOL_SIZE do
    local r = Instance.new("Frame", radarScroll)
    r.LayoutOrder = i; r.Size = UDim2.new(1, 0, 0, 40); r.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
    r.BorderSizePixel = 0; r.Visible = false
    Instance.new("UICorner", r).CornerRadius = UDim.new(0, 8)

    local bar = Instance.new("Frame", r)
    bar.AnchorPoint = Vector2.new(0, 0.5); bar.Position = UDim2.new(0, 4, 0.5, 0); bar.Size = UDim2.fromOffset(3, 22); bar.BorderSizePixel = 0
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local nm = Instance.new("TextLabel", r)
    nm.Position = UDim2.fromOffset(13, 4); nm.Size = UDim2.new(1, -124, 0, 16); nm.BackgroundTransparency = 1
    nm.Font = Enum.Font.GothamBold; nm.TextSize = 11; nm.TextXAlignment = Enum.TextXAlignment.Left; nm.TextTruncate = Enum.TextTruncate.AtEnd

    local sb = Instance.new("TextLabel", r)
    sb.Position = UDim2.fromOffset(13, 21); sb.Size = UDim2.new(1, -124, 0, 14); sb.BackgroundTransparency = 1
    sb.Font = Enum.Font.Gotham; sb.TextSize = 10; sb.TextColor3 = Color3.fromRGB(148, 163, 184)
    sb.TextXAlignment = Enum.TextXAlignment.Left; sb.TextTruncate = Enum.TextTruncate.AtEnd

    local dst = Instance.new("TextLabel", r)
    dst.AnchorPoint = Vector2.new(1, 0.5); dst.Position = UDim2.new(1, -66, 0.5, 0); dst.Size = UDim2.fromOffset(48, 16)
    dst.BackgroundTransparency = 1; dst.Font = Enum.Font.GothamBold; dst.TextSize = 10
    dst.TextColor3 = Color3.fromRGB(168, 180, 206); dst.TextXAlignment = Enum.TextXAlignment.Right

    local pBtn = Instance.new("TextButton", r)
    pBtn.AnchorPoint = Vector2.new(1, 0.5); pBtn.Position = UDim2.new(1, -6, 0.5, 0); pBtn.Size = UDim2.fromOffset(54, 24)
    pBtn.BackgroundColor3 = Color3.fromRGB(38, 46, 74); pBtn.Font = Enum.Font.GothamBold; pBtn.TextSize = 10
    pBtn.TextColor3 = Color3.fromRGB(226, 232, 240); pBtn.Text = "PIN"; pBtn.AutoButtonColor = false; pBtn.BorderSizePixel = 0
    Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 6)
    bindSpring(pBtn, nil, 1.06, 0.92)

    local rowRef = { frame = r, bar = bar, name = nm, sub = sb, dist = dst, btn = pBtn, item = nil }
    pBtn.MouseButton1Click:Connect(function()
        if not rowRef.item then return end
        if PinnedTarget and PinnedTarget.key == rowRef.item.key then
            PinnedTarget = nil
            pinPill.Visible = false
            pinTracer.Visible = false
            pinArrowWrap.Visible = false
        else
            PinnedTarget = rowRef.item
        end
        if rebuildRadarList then rebuildRadarList() end
    end)
    RadarRows[i] = rowRef
end

rebuildRadarList = function()
    if State.ActiveTab ~= "Radar" or not root.Visible then return end
    local cam = workspace.CurrentCamera
    local myPos = cam and cam.CFrame.Position or Vector3.new(0, 0, 0)
    local lpCh = LocalPlayer.Character
    local lpRoot = lpCh and (lpCh:FindFirstChild("HumanoidRootPart") or lpCh.PrimaryPart)
    if lpRoot then myPos = lpRoot.Position end

    local cat = State.RadarCategory
    local filtered = {}
    for _, it in ipairs(AllRadarItems) do
        local okCat = (cat == "All")
            or (cat == "HighDinos" and it.radarCat == "HighDinos")
            or (cat == "WildDinos" and (it.radarCat == "WildDinos" or it.radarCat == "HighDinos"))
            or (cat == it.radarCat)
        if okCat then
            local pos = it.staticPos or getPartOrPivotPos(it.inst)
            if pos then
                local dist = (pos - myPos).Magnitude
                if dist <= State.MaxDist then
                    table.insert(filtered, { it = it, dist = dist })
                end
            end
        end
    end

    if State.RadarSort == "HighLevel" then
        table.sort(filtered, function(a, b)
            local la, lb = a.it.level or 0, b.it.level or 0
            if la ~= lb then return la > lb end
            return a.dist < b.dist
        end)
    else
        table.sort(filtered, function(a, b) return a.dist < b.dist end)
    end

    local shown = math.min(#filtered, RADAR_POOL_SIZE)
    for i = 1, shown do
        local entry = filtered[i]
        local it = entry.it
        local row = RadarRows[i]
        row.item = it
        row.frame.Visible = true
        row.bar.BackgroundColor3 = it.color
        row.name.Text = it.title
        row.name.TextColor3 = it.color
        row.sub.Text = (it.sub ~= "") and it.sub or (it.radarCat or "Target")
        row.dist.Text = tostring(math.floor(entry.dist)) .. "m"

        local isPinned = (PinnedTarget ~= nil and PinnedTarget.key == it.key)
        row.btn.Text = isPinned and "TRACK" or "PIN"
        row.btn.BackgroundColor3 = isPinned and Color3.fromRGB(217, 119, 6) or Color3.fromRGB(38, 46, 74)
        row.btn.TextColor3 = isPinned and Color3.new(1, 1, 1) or Color3.fromRGB(226, 232, 240)
    end
    for i = shown + 1, RADAR_POOL_SIZE do
        RadarRows[i].frame.Visible = false
        RadarRows[i].item = nil
    end
end

local function setTab(tabName)
    if activeDropdownClose then activeDropdownClose() end
    State.ActiveTab = tabName
    local isCtrl = (tabName == "Controls")
    ctrlPage.Visible = isCtrl
    radarPage.Visible = not isCtrl
    tabCtrlBtn.TextColor3 = isCtrl and Color3.new(1, 1, 1) or Color3.fromRGB(156, 169, 192)
    tabRadarBtn.TextColor3 = (not isCtrl) and Color3.new(1, 1, 1) or Color3.fromRGB(156, 169, 192)
    TweenService:Create(tabPill, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = isCtrl and UDim2.new(0, 1, 0, 0) or UDim2.new(0.5, 1, 0, 0),
        BackgroundColor3 = isCtrl and Color3.fromRGB(16, 185, 129) or Color3.fromRGB(14, 165, 233),
    }):Play()
    if not isCtrl then rebuildRadarList() end
end

tabCtrlBtn.MouseButton1Click:Connect(function() setTab("Controls") end)
tabRadarBtn.MouseButton1Click:Connect(function() setTab("Radar") end)

-- Footer Hint
local foot = Instance.new("TextLabel", root)
foot.Position = UDim2.new(0, 12, 1, -22); foot.Size = UDim2.new(1, -24, 0, 16); foot.BackgroundTransparency = 1
foot.Font = Enum.Font.Gotham; foot.TextSize = 10; foot.TextColor3 = Color3.fromRGB(115, 128, 152)
foot.Text = "[End] Silent Hide All  |  [RShift] Toggle Menu  |  by KoYoX"

-- ==========================================
-- Hotkeys: [End] Silent 100% Stealth | [RightShift] Toggle Menu
-- ==========================================
Conns.keys = UserInputService.InputBegan:Connect(function(inp, gp)
    if gp or not State.Alive then return end
    if inp.KeyCode == Enum.KeyCode.End then
        State.StealthHidden = not State.StealthHidden
        if State.StealthHidden then
            root.Visible = false
            miniPill.Visible = false
            hideAllOverlays()
        else
            if State.MenuOpen then
                miniPill.Visible = false
                root.Visible = true
                rootScale.Scale = 0.88
                TweenService:Create(rootScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            else
                root.Visible = false
                miniPill.Visible = true
                mpScale.Scale = 0.78
                TweenService:Create(mpScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            end
        end
        applySafeVisuals()
    elseif inp.KeyCode == Enum.KeyCode.RightShift then
        if State.StealthHidden then return end
        setMenuOpen(not State.MenuOpen)
        if State.MenuOpen and State.ActiveTab == "Radar" then rebuildRadarList() end
    end
end)

-- ==========================================
-- Main Render Loop (0.45s Scan + Smooth 2D Projection + Compass + Alerts)
-- ==========================================
local scanAcc = 0.5
local pulseClock = 0
Conns.render = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive then return end
    pulseClock = pulseClock + dt

    if State.Fullbright or State.NoFogWater then
        pcall(enforceSafeVisualsFrame)
    end

    if root.Visible then
        stripeGrad.Offset = Vector2.new(((stripeGrad.Offset.X + dt * 0.42 + 1) % 2) - 1, 0)
    end

    scanAcc = scanAcc + dt
    if scanAcc >= 0.45 then
        scanAcc = 0
        pcall(refreshWorldCache)
        if root.Visible then
            liveTopLbl.Text = string.format(
                "Wild: %d (Lv100+: %d)  |  Tamed: %d  |  Drops: %d  |  Dams: %d",
                LiveSummary.wild, LiveSummary.highLv, LiveSummary.tamed, LiveSummary.drops, LiveSummary.dams
            )
            liveSubLbl.Text = string.format("Ores: %d  |  Nests: %d  |  Boss: %s", LiveSummary.ores, LiveSummary.nests, LiveSummary.boss)
            if State.ActiveTab == "Radar" then
                pcall(rebuildRadarList)
            end
        end

        -- Update Taming Monitor HUD
        local showHud = State.MasterOn and (not State.StealthHidden)
        if showHud and State.TamingMonitor and #TamingTargets > 0 then
            tameCard.Visible = true
            for i = 1, 3 do
                local t = TamingTargets[i]
                local row = TameRows[i]
                if t then
                    row.frame.Visible = true
                    row.name.Text = t.title
                    row.dist.Text = tostring(math.floor(t.dist)) .. "m"
                    local lowTorp = (t.maxTorp > 0 and t.torpPct < 0.25)
                    row.info.Text = string.format(
                        "Tame: %d%% (Eff %d%%)  |  Torp: %d/%d%s",
                        math.floor(t.tamePct * 100), math.floor(t.effPct),
                        math.floor(t.torp), math.floor(t.maxTorp),
                        lowTorp and " [LOW!]" or ""
                    )
                    row.info.TextColor3 = lowTorp and Color3.fromRGB(251, 191, 36) or Color3.fromRGB(168, 180, 206)
                    row.tmFill.Size = UDim2.new(t.tamePct, 0, 1, 0)
                    row.tpFill.Size = UDim2.new(t.torpPct, 0, 1, 0)
                    row.tpFill.BackgroundColor3 = lowTorp and Color3.fromRGB(248, 113, 113) or Color3.fromRGB(168, 85, 247)
                else
                    row.frame.Visible = false
                end
            end
        else
            tameCard.Visible = false
        end

        -- Update PvP Ambush Alert Banner
        if showHud and State.PvPAlert and NearestThreat then
            pvpBanner.Visible = true
            pvpLbl.Text = string.format("PVP WARNING: %s (Lv.%d)  -  %dm AWAY", NearestThreat.name, NearestThreat.level, math.floor(NearestThreat.dist))
        else
            pvpBanner.Visible = false
        end

        -- Trigger Rare Dino Ping
        if showHud and State.RareAlert and PendingRarePing then
            activeRareObj = PendingRarePing
            PendingRarePing = nil
            rareExpireAt = os.clock() + 7.0
            rareBanner.Visible = true
            rareLbl.Text = string.format("RARE FOUND: %s  (%dm)", activeRareObj.title, math.floor(activeRareObj.dist))
        elseif rareBanner.Visible and (not showHud or os.clock() > rareExpireAt) then
            rareBanner.Visible = false
        end
    end

    if not State.MasterOn or State.StealthHidden then
        return
    end

    if pvpBanner.Visible then
        pvpStroke.Transparency = 0.15 + 0.55 * (0.5 + 0.5 * math.sin(pulseClock * 8))
    end

    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize
    local maxD = State.MaxDist

    -- Update Pinned Target Compass Arrow & 2D Tracer
    if PinnedTarget then
        local pPos = PinnedTarget.staticPos or getPartOrPivotPos(PinnedTarget.inst)
        if not pPos then
            PinnedTarget = nil
            pinPill.Visible = false
            pinTracer.Visible = false
            pinArrowWrap.Visible = false
        else
            local pDist = (pPos - camPos).Magnitude
            pinPill.Visible = true
            pinTxt.Text = string.format("TRACKING: %s  |  %dm", PinnedTarget.title, math.floor(pDist))
            local pt, onScreen = cam:WorldToViewportPoint(pPos + Vector3.new(0, PinnedTarget.yOffset or 3, 0))
            local origin = Vector2.new(vp.X * 0.5, vp.Y - 40)

            if onScreen and pt.Z > 0 then
                pinArrowWrap.Visible = false
                local target2D = Vector2.new(pt.X, pt.Y)
                local diff = target2D - origin
                local len = diff.Magnitude
                if len > 12 then
                    pinTracer.Visible = true
                    pinTracer.Size = UDim2.fromOffset(len, 2)
                    pinTracer.Position = UDim2.fromOffset((origin.X + target2D.X) * 0.5, (origin.Y + target2D.Y) * 0.5)
                    pinTracer.Rotation = math.deg(math.atan2(diff.Y, diff.X))
                    pinTracer.BackgroundColor3 = PinnedTarget.color or Color3.fromRGB(251, 191, 36)
                else
                    pinTracer.Visible = false
                end
            else
                pinTracer.Visible = false
                pinArrowWrap.Visible = true
                local rel = cam.CFrame:PointToObjectSpace(pPos)
                local angle = math.atan2(-rel.Y, rel.X)
                local radius = math.min(vp.X, vp.Y) * 0.36
                local ax = vp.X * 0.5 + math.cos(angle) * radius
                local ay = vp.Y * 0.5 + math.sin(angle) * radius
                pinArrowWrap.Position = UDim2.fromOffset(ax, ay)
                pinArrowWrap.Rotation = math.deg(angle) + 90
                local col = PinnedTarget.color or Color3.fromRGB(251, 191, 36)
                paL.BackgroundColor3 = col
                paR.BackgroundColor3 = col
            end
        end
    end

    -- Project 2D ESP Markers (Clean Name + Distance only — Top-Center HUD shows ONLY the creature you hit!)
    local visibleBatch = {}

    for _, item in ipairs(TrackedItems) do
        local pos = item.staticPos or getPartOrPivotPos(item.inst)
        if pos then
            local dist = (pos - camPos).Magnitude
            if dist <= maxD then
                local screenPt, onScreen = cam:WorldToViewportPoint(pos + Vector3.new(0, item.yOffset or 3, 0))
                if onScreen and screenPt.Z > 0 then
                    local isPin = (PinnedTarget ~= nil and PinnedTarget.key == item.key)
                    table.insert(visibleBatch, {
                        item = item,
                        x = screenPt.X,
                        y = screenPt.Y,
                        dist = dist,
                        score = (isPin and 100000 or ((item.priority or 1) * 10000)) - dist,
                    })
                end
            end
        end
    end

    -- Update Top-Center Combat Target HUD (ONLY shows the creature you are hitting, auto-hides 8s after last hit!)
    local showCombatHud = false
    if (State.ShowHP or State.ShowTorpor) and CombatTarget and CombatTarget.Parent then
        local elapsedHit = os.clock() - combatLastHitAt
        local stAttr = tostring(CombatTarget:GetAttribute("State") or "")
        local isDead = (stAttr == "Dead" or CombatTarget:GetAttribute("Carcass") ~= nil)
        local cPos = getPartOrPivotPos(CombatTarget)
        local cDist = cPos and (cPos - camPos).Magnitude or 9999

        if cPos and cDist <= 350 and ((not isDead and elapsedHit <= 8.0) or (isDead and elapsedHit <= 2.0)) then
            showCombatHud = true
            local spRaw = tostring(CombatTarget:GetAttribute("Species") or CombatTarget.Name)
            local spNice = formatSpecies(spRaw)
            local tameName = tostring(CombatTarget:GetAttribute("TameName") or "")
            local owner = tostring(CombatTarget:GetAttribute("Owner") or "w")
            local isWild = (owner == "w" or owner == "" or owner == "wild")
            local lv = tonumber(CombatTarget:GetAttribute("Level")) or 0
            local sexTag = (CombatTarget:GetAttribute("Female") == true) and "F" or "M"
            local displayName = (not isWild and tameName ~= "") and (tameName .. " (" .. spNice .. ")") or spNice
            local tag = isWild and ("Lv." .. tostring(lv) .. " " .. sexTag) or ("TAMED Lv." .. tostring(lv))

            local col = Color3.fromRGB(251, 146, 60)
            if not isWild then col = Color3.fromRGB(52, 211, 153)
            elseif lv >= 130 then col = Color3.fromRGB(251, 191, 36)
            elseif lv >= 100 then col = Color3.fromRGB(192, 132, 252) end

            local liveHp, liveMaxHp = getCreatureHP(CombatTarget)
            local liveTorp = tonumber(CombatTarget:GetAttribute("Torpor")) or 0
            local liveMaxTorp = tonumber(CombatTarget:GetAttribute("MaxTorpor")) or 0

            spyHud.Visible = true
            spyStroke.Color = isDead and Color3.fromRGB(248, 113, 113) or col
            spyName.Text = displayName .. " [" .. tag .. "]" .. (isDead and "  DEAD" or "")
            spyName.TextColor3 = isDead and Color3.fromRGB(248, 113, 113) or col
            spyMeta.Text = tostring(math.floor(cDist)) .. "m"

            if isDead then
                spyHpFill.Size = UDim2.new(0, 0, 1, 0)
                spyHpFill.BackgroundColor3 = Color3.fromRGB(248, 113, 113)
                spyHpTxt.Text = "HP: 0  (DEAD)"
            elseif liveHp and liveMaxHp and liveMaxHp > 0 then
                local pct = math.clamp(liveHp / liveMaxHp, 0, 1)
                spyHpFill.Size = UDim2.new(pct, 0, 1, 0)
                spyHpFill.BackgroundColor3 = hpColorForPct(pct)
                spyHpTxt.Text = string.format("HP: %d / %d  (%d%%)", math.floor(liveHp), math.floor(liveMaxHp), math.floor(pct * 100))
            else
                spyHpFill.Size = UDim2.new(1, 0, 1, 0)
                spyHpFill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
                spyHpTxt.Text = "HP: Syncing..."
            end

            if liveMaxTorp > 0 then
                local tPct = math.clamp(liveTorp / liveMaxTorp, 0, 1)
                spyTpBg.Visible = true
                spyHud.Size = UDim2.fromOffset(368, 72)
                spyTpFill.Size = UDim2.new(tPct, 0, 1, 0)
                local ko = (tPct >= 0.98) or (stAttr:lower():find("knock", 1, true) ~= nil) or (stAttr:lower():find("uncon", 1, true) ~= nil)
                spyTpFill.BackgroundColor3 = ko and Color3.fromRGB(232, 121, 249) or Color3.fromRGB(147, 51, 234)
                spyTpTxt.Text = ko
                    and string.format("TORPOR: KO!  %d / %d", math.floor(liveTorp), math.floor(liveMaxTorp))
                    or string.format("TORPOR: %d / %d  (%d%%)", math.floor(liveTorp), math.floor(liveMaxTorp), math.floor(tPct * 100))
            else
                spyTpBg.Visible = false
                spyHud.Size = UDim2.fromOffset(368, 52)
            end
        else
            CombatTarget = nil
        end
    end
    if not showCombatHud then
        spyHud.Visible = false
    end

    if #visibleBatch > MAX_MARKERS then
        table.sort(visibleBatch, function(a, b) return a.score > b.score end)
    end

    local used = math.min(#visibleBatch, MAX_MARKERS)
    for i = 1, used do
        local entry = visibleBatch[i]
        local it = entry.item
        local mk = MarkerPool[i]
        mk.holder.Visible = true
        mk.holder.Position = UDim2.fromOffset(math.floor(entry.x), math.floor(entry.y))
        mk.lbl.Text = it.title
        mk.lbl.TextColor3 = it.color
        mk.stroke.Color = it.color

        local dStr = tostring(math.floor(entry.dist)) .. "m"
        mk.sub.Text = (it.sub ~= "") and (it.sub .. "  |  " .. dStr) or dStr

        -- Keep world markers clean & uncluttered (HP & Torpor are shown in Spyglass Target HUD!)
        mk.hpBg.Visible = false
        mk.barBg.Visible = false
    end
    for i = used + 1, MAX_MARKERS do
        MarkerPool[i].holder.Visible = false
    end
end)

applySafeVisuals()
pcall(refreshWorldCache)
