--====================================================================
--  KOYOX PRIMAL SCOUT v3.0 · Kuromi Velvet Edition
--  100% Safe Read-Only ESP & Taming Suite for PRIMAL: EVOLVED CLOVER
--  ZERO Remotes Fired | ZERO Movement Edits | ZERO Workspace Mutations
--  Powered by KoYoX/KoYoX_UI.lua (Cozy Dark-Purple Pastel Engine)
--  Hotkeys: [RightShift] Minimize to Bubble | [End] Silent Full Hide
--====================================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Lighting          = game:GetService("Lighting")
local HttpService       = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- Clean shutdown of any previous instance
if env and type(env.__KOYOX_PRIMAL_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_PRIMAL_SHUTDOWN, true)
    env.__KOYOX_PRIMAL_SHUTDOWN = nil
    task.wait(0.05)
end

-- Load Shared KoYoX UI Engine
local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            end
        end
    end
end
if not KoYoXUI then
    warn("[Primal Scout] Missing KoYoX/KoYoX_UI.lua!")
    return
end

local CFG_FILE = "KoYoX/primal_scout_cfg.json"

-- ====================================================================
-- State & Settings (Persisted locally)
-- ====================================================================
local State = {
    Alive          = true,
    MasterOn       = true,
    StealthHidden  = false,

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
    MinLevel       = 0,
    SpeciesFilter  = "",

    ShowOres       = true,
    OreFilter      = "RareOres",
    ShowDrops      = true,
    ShowNests      = true,
    ShowEggs       = true,
    ShowDams       = true,
    ShowContainers = false,

    RadarCategory  = "All",
    RadarSort      = "Closest",

    MaxDist        = 1600,
    Fullbright     = false,
    NoFogWater     = false,
}

local function saveCfg()
    if not writefile then return end
    pcall(function()
        writefile(CFG_FILE, HttpService:JSONEncode({
            ShowWild = State.ShowWild, ShowTamed = State.ShowTamed, ShowHP = State.ShowHP,
            ShowTorpor = State.ShowTorpor, ShowPlayers = State.ShowPlayers, ShowSleepers = State.ShowSleepers,
            ShowBosses = State.ShowBosses, PvPAlert = State.PvPAlert, RareAlert = State.RareAlert,
            TamingMonitor = State.TamingMonitor, MinLevel = State.MinLevel, ShowOres = State.ShowOres,
            OreFilter = State.OreFilter, ShowDrops = State.ShowDrops, ShowNests = State.ShowNests,
            ShowEggs = State.ShowEggs, ShowDams = State.ShowDams, ShowContainers = State.ShowContainers,
            RadarCategory = State.RadarCategory, RadarSort = State.RadarSort, MaxDist = State.MaxDist,
            Fullbright = State.Fullbright, NoFogWater = State.NoFogWater,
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

-- ====================================================================
-- Zero-Flicker Safe Lighting & Clear Water (Never touches ClockTime!)
-- ====================================================================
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
local OrigAtmo, OrigBlurs, OrigGrade = {}, {}, nil
for _, ch in ipairs(Lighting:GetChildren()) do
    if ch:IsA("Atmosphere") then
        OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
    elseif ch:IsA("ColorCorrectionEffect") and ch.Name == "BW_Grade" then
        OrigGrade = { inst = ch, Brightness = ch.Brightness }
    elseif ch:IsA("BlurEffect") or ch:IsA("DepthOfFieldEffect") then
        OrigBlurs[ch] = ch.Enabled
    end
end

local wasFbActive, wasFogActive, inLightGuard = false, false, false

local function enforceSafeVisualsFrame()
    if inLightGuard then return end
    inLightGuard = true
    local active = State.Alive and State.MasterOn and (not State.StealthHidden)
    local fbNow = active and State.Fullbright
    local fogNow = active and State.NoFogWater

    if fbNow then
        wasFbActive = true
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
                if not OrigAtmo[ch] then OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare } end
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
            if atmo and atmo.Parent then pcall(function() atmo.Density = orig.Density; atmo.Haze = orig.Haze; atmo.Glare = orig.Glare end) end
        end
        for bl, en in pairs(OrigBlurs) do
            if bl and bl.Parent then pcall(function() bl.Enabled = en end) end
        end
    end
    inLightGuard = false
end

-- ====================================================================
-- Read-Only CreatureHealth & World Scanner
-- ====================================================================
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
        if okH and type(hp) == "number" and type(mhp) == "number" and mhp > 0 then return hp, mhp end
    end
    local hpA = tonumber(model:GetAttribute("Health"))
    local mhpA = tonumber(model:GetAttribute("MaxHealth"))
    if hpA and mhpA and mhpA > 0 then return hpA, mhpA end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.MaxHealth > 0 then return hum.Health, hum.MaxHealth end
    return nil, nil
end

local function hpColorForPct(pct)
    if pct > 0.55 then return Color3.fromRGB(134, 240, 196)
    elseif pct > 0.25 then return Color3.fromRGB(255, 224, 130)
    else return Color3.fromRGB(244, 114, 142) end
end

local function formatSpecies(raw)
    local s = tostring(raw or "Creature"):gsub("_", " ")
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

local TrackedItems, AllRadarItems, TamingTargets = {}, {}, {}
local NearestThreat, PendingRarePing, PinnedTarget = nil, nil, nil
local SeenRareIds, CachedOreNodes = {}, {}
local lastOreScan = 0
local LiveSummary = { wild = 0, highLv = 0, tamed = 0, drops = 0, nests = 0, dams = 0, ores = 0, boss = "None" }

local function classifyResourceNode(inst)
    local nt = tostring(inst:GetAttribute("NodeType") or inst.Name or "")
    local low = nt:lower()
    if low:find("metal", 1, true) or low:find("iron", 1, true) then
        return (low:find("rich", 1, true) ~= nil) and "RICH METAL" or "METAL ORE", "Metal", Color3.fromRGB(255, 214, 102), 5
    elseif low:find("crystal", 1, true) or low:find("gem", 1, true) then
        return "CRYSTAL", "Crystal", Color3.fromRGB(140, 224, 255), 5
    elseif low:find("obsidian", 1, true) then
        return "OBSIDIAN", "OilObsidian", Color3.fromRGB(192, 155, 255), 5
    elseif low:find("oil", 1, true) then
        return "OIL NODE", "OilObsidian", Color3.fromRGB(255, 184, 130), 5
    elseif low:find("pearl", 1, true) or low:find("silica", 1, true) then
        return "PEARLS", "Crystal", Color3.fromRGB(255, 143, 196), 5
    elseif low:find("sulfur", 1, true) or low:find("salt", 1, true) then
        return formatSpecies(nt):upper(), "RareOres", Color3.fromRGB(255, 224, 130), 4
    elseif low:find("flint", 1, true) then
        return "FLINT ROCK", "Flint", Color3.fromRGB(205, 192, 222), 2
    elseif low:find("raremushroom", 1, true) or low:find("rare_mushroom", 1, true) then
        return "RARE MUSHROOM", "RareFlora", Color3.fromRGB(192, 155, 255), 4
    elseif low:find("rareflower", 1, true) or low:find("rare_flower", 1, true) then
        return "RARE FLOWER", "RareFlora", Color3.fromRGB(255, 143, 196), 4
    elseif low:find("sapburl", 1, true) or low:find("sap", 1, true) then
        return "SAP BURL", "RareFlora", Color3.fromRGB(255, 214, 102), 4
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
                        table.insert(found, { inst = d, title = title, cat = cat, color = col, priority = prio })
                    end
                end
            end
        end
    end
    CachedOreNodes = found
end

local function orePassesFilter(cat)
    local f = State.OreFilter
    if f == "RareOres" then return cat == "Metal" or cat == "Crystal" or cat == "OilObsidian" or cat == "RareOres"
    elseif f == "Metal" then return cat == "Metal"
    elseif f == "Crystal" then return cat == "Crystal"
    elseif f == "OilObsidian" then return cat == "OilObsidian"
    elseif f == "WithFlint" then return cat == "Metal" or cat == "Crystal" or cat == "OilObsidian" or cat == "RareOres" or cat == "Flint"
    elseif f == "RareFlora" then return cat == "RareFlora" end
    return true
end

local function refreshWorldCache()
    local list, radarList, tamingList = {}, {}, {}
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
                if stAttr ~= "Dead" and m:GetAttribute("Carcass") == nil then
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
                    local hp, maxHp = getCreatureHP(m)

                    if isWild then
                        wildN = wildN + 1
                        if lv >= 100 then highN = highN + 1 end
                    else
                        tamedN = tamedN + 1
                    end

                    local col, prio = Color3.fromRGB(255, 184, 130), 2
                    if isAlpha then col = Color3.fromRGB(244, 114, 142); prio = 5
                    elseif not isWild then col = Color3.fromRGB(134, 240, 196); prio = 3
                    elseif lv >= 130 then col = Color3.fromRGB(255, 224, 130); prio = 5
                    elseif lv >= 100 then col = Color3.fromRGB(192, 155, 255); prio = 4 end

                    local sexTag = female and "F" or "M"
                    local displayName = (not isWild and tameName ~= "") and (tameName .. " (" .. spNice .. ")") or spNice
                    local tag = isWild and ("Lv." .. tostring(lv) .. " " .. sexTag) or ("TAMED Lv." .. tostring(lv))
                    local titleStr = displayName .. " [" .. tag .. "]"

                    local hpPct = (State.ShowHP and hp and maxHp and maxHp > 0) and math.clamp(hp / maxHp, 0, 1) or nil
                    local hasMaxTorp = (State.ShowTorpor and maxTorp > 0)
                    local torpPct = hasMaxTorp and math.clamp(torp / maxTorp, 0, 1) or nil
                    local isKO = (stAttr:lower():find("knock", 1, true) ~= nil)
                        or (stAttr:lower():find("uncon", 1, true) ~= nil)
                        or (maxTorp > 0 and torp >= maxTorp * 0.98)

                    local subParts = {}
                    if hpPct then table.insert(subParts, string.format("HP %d/%d", math.floor(hp), math.floor(maxHp))) end
                    if hasMaxTorp then
                        table.insert(subParts, (isKO and "KO! " or "Torp ") .. string.format("%d/%d", math.floor(torp), math.floor(maxTorp)))
                    end

                    if isWild and (tameProg > 0 or isKO or (maxTorp > 0 and torp >= maxTorp * 0.70)) then
                        local pos = getPartOrPivotPos(m)
                        table.insert(tamingList, {
                            key = key, inst = m, title = titleStr,
                            tamePct = math.clamp(tameProg > 1 and (tameProg / 100) or tameProg, 0, 1),
                            effPct = math.clamp(tameEff > 1 and tameEff or (tameEff * 100), 0, 100),
                            torp = torp, maxTorp = maxTorp,
                            torpPct = (maxTorp > 0) and math.clamp(torp / maxTorp, 0, 1) or 0,
                            dist = pos and (pos - myPos).Magnitude or 0,
                        })
                    end

                    if State.RareAlert and isWild and (lv >= 130 or isAlpha) and cid and not SeenRareIds[cid] then
                        SeenRareIds[cid] = true
                        local pos = getPartOrPivotPos(m)
                        local dist = pos and (pos - myPos).Magnitude or 0
                        if dist <= State.MaxDist then
                            PendingRarePing = { key = key, inst = m, yOffset = 3.5, title = titleStr, color = col, dist = dist }
                        end
                    end

                    local entryObj = {
                        key = key, inst = m, yOffset = 3.5, title = titleStr,
                        sub = table.concat(subParts, "  |  "), color = col, priority = prio, level = lv,
                        hpPct = hpPct, torporPct = torpPct, isKO = isKO,
                        radarCat = isWild and (lv >= 100 and "HighDinos" or "WildDinos") or "WildDinos",
                    }
                    table.insert(radarList, entryObj)

                    local passType = (isWild and State.ShowWild) or ((not isWild) and State.ShowTamed)
                    local passLv = (not isWild) or (lv >= State.MinLevel)
                    local passFilter = (filterLower == "")
                        or (spRaw:lower():find(filterLower, 1, true) ~= nil)
                        or (m.Name:lower():find(filterLower, 1, true) ~= nil)
                        or (tameName ~= "" and tameName:lower():find(filterLower, 1, true) ~= nil)

                    if passType and passLv and passFilter then table.insert(list, entryObj) end
                end
            end
        end
    end

    -- 2. Other Players + PvP Ambush Proximity
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character.PrimaryPart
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
                    key = "plr_" .. tostring(plr.UserId), inst = hrp, yOffset = 3.2,
                    title = survName .. " [PLR Lv." .. tostring(pLv) .. "]",
                    sub = (hp > 0 and mhp > 0) and string.format("HP %d/%d", math.floor(hp), math.floor(mhp)) or "",
                    color = Color3.fromRGB(244, 114, 142), priority = 6, level = pLv,
                    hpPct = pHpPct, radarCat = "Players",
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
                    key = "sl_" .. m.Name, inst = m, yOffset = 2.0,
                    title = "SLEEPER: " .. m.Name, sub = "Offline",
                    color = Color3.fromRGB(255, 143, 196), priority = 4, level = 0, radarCat = "Players",
                }
                table.insert(list, sObj); table.insert(radarList, sObj)
            end
        end
    end

    -- 4. Supply Drops
    local sd = workspace:FindFirstChild("SupplyDrops")
    if sd then
        local di = 0
        for _, d in ipairs(sd:GetDescendants()) do
            if d:IsA("BasePart") and (d.Name == "BeamCore" or d.Name:lower():find("drop", 1, true)) then
                di = di + 1; dropN = dropN + 1
                local dObj = {
                    key = "drop_" .. tostring(di), inst = d, yOffset = 4.0,
                    title = "SUPPLY DROP #" .. tostring(di), sub = "Beacon",
                    color = Color3.fromRGB(140, 224, 255), priority = 6, level = 0, radarCat = "Loot",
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
                key = "nest_" .. tostring(nid or nestN), inst = m, yOffset = 3.0,
                title = "WYVERN NEST" .. (nid and (" #" .. tostring(nid)) or ""), sub = "Nest",
                color = Color3.fromRGB(255, 143, 196), priority = 5, level = 0, radarCat = "Loot",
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
                key = "egg_" .. tostring(idx), inst = m, yOffset = 2.0,
                title = "EGG: " .. formatSpecies(m:GetAttribute("Species") or m.Name) .. (lv > 0 and (" Lv." .. tostring(lv)) or ""),
                sub = "Wild Egg", color = Color3.fromRGB(255, 224, 130), priority = 6, level = lv, radarCat = "Loot",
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
                key = "dam_" .. tostring(did or damN), inst = m, yOffset = 2.5,
                title = "BEAVER DAM" .. (did and (" " .. tostring(did)) or ""), sub = "Loot Cache",
                color = Color3.fromRGB(134, 240, 196), priority = 4, level = 0, radarCat = "Loot",
            }
            table.insert(radarList, dmObj)
            if State.ShowDams then table.insert(list, dmObj) end
        end
    end

    -- 7. Raid Containers
    local ct = workspace:FindFirstChild("BadWaveContainers")
    if ct and State.ShowContainers then
        for idx, m in ipairs(ct:GetChildren()) do
            local by = tostring(m:GetAttribute("PlacedBy") or "")
            local chp = tonumber(m:GetAttribute("Health"))
            local cObj = {
                key = "ct_" .. tostring(m:GetAttribute("ContainerId") or idx), inst = m, yOffset = 2.0,
                title = m.Name,
                sub = ((by ~= "") and ("By " .. by) or "Container") .. (chp and ("  |  HP " .. tostring(math.floor(chp))) or ""),
                color = Color3.fromRGB(205, 192, 222), priority = 2, level = 0, radarCat = "Players",
            }
            table.insert(list, cObj); table.insert(radarList, cObj)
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
                local oObj = {
                    key = "ore_" .. tostring(idx) .. "_" .. node.title, inst = inst, yOffset = 2.6,
                    title = node.title,
                    sub = (hp and mhp and mhp > 0) and string.format("%d/%d", math.floor(hp), math.floor(mhp)) or "Resource",
                    color = node.color, priority = node.priority, level = 0, radarCat = "Ores",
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
            if lgSt ~= "None" and lgSt ~= "" then bossText = "Lava Golem: " .. lgSt end
        end
        local sw = bw:FindFirstChild("SandWormState")
        if sw then
            local wormCount = 0
            for k, v in pairs(sw:GetAttributes()) do
                local sv = tostring(v)
                local x, y, z = sv:match("([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)")
                if x and y and z then
                    wormCount = wormCount + 1
                    local bObj = {
                        key = "worm_" .. tostring(k), staticPos = Vector3.new(tonumber(x), tonumber(y), tonumber(z)),
                        yOffset = 8.0, title = "SAND WORM (" .. tostring(k) .. ")",
                        sub = sv:match("^[^;]+;([^;]+)") or "Active",
                        color = Color3.fromRGB(244, 114, 142), priority = 7, level = 200, radarCat = "HighDinos",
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

    TrackedItems = list; AllRadarItems = radarList; TamingTargets = tamingList; NearestThreat = threatBest
    LiveSummary.wild = wildN; LiveSummary.highLv = highN; LiveSummary.tamed = tamedN
    LiveSummary.drops = dropN; LiveSummary.nests = nestN; LiveSummary.dams = damN
    LiveSummary.ores = oreN; LiveSummary.boss = bossText
end

-- ====================================================================
-- Create Kuromi Velvet Primal Scout Window via KoYoX_UI.lua
-- ====================================================================
local Win = KoYoXUI.CreateWindow({
    GuiName      = "KoYoX_PrimalScout_UI",
    Title        = "PRIMAL SCOUT",
    Subtitle     = "READ-ONLY SAFE",
    Version      = "v3.0",
    Badge        = "SAFE",
    BubbleTag    = "PRIMAL",
    Width        = 900,
    Height       = 588,
    Splash       = true,
    DisplayOrder = 100040,
})
local T = Win.Theme
local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
local Bold, Medium, Black = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.GothamBlack

-- ====================================================================
-- 2D Screen-Space ESP Overlays inside Win.Gui (Zero Workspace Touch!)
-- ====================================================================
local espLayer = new("Folder", { Name = "ESPLayer", Parent = Win.Gui })

local MAX_MARKERS = 64
local MarkerPool = {}
for i = 1, MAX_MARKERS do
    local holder = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(214, 54),
        BackgroundTransparency = 1, Visible = false, Parent = espLayer,
    })
    local pill = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Color3.fromRGB(16, 12, 22), BackgroundTransparency = 0.20,
        BorderSizePixel = 0, Parent = holder,
    }, { corner(7), new("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }) })
    local pStroke = stroke(T.Accent, 1, 0.35); pStroke.Parent = pill

    local lbl = new("TextLabel", {
        Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1, Font = Bold, TextSize = 11,
        TextColor3 = T.Text, TextStrokeTransparency = 0.65, Text = "", Parent = pill,
    })
    local sub = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 21),
        Size = UDim2.fromOffset(214, 13), BackgroundTransparency = 1, Font = Medium,
        TextSize = 10, TextColor3 = T.Sub, TextStrokeTransparency = 0.55, Text = "", Parent = holder,
    })

    local hpBg = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 36),
        Size = UDim2.fromOffset(106, 6), BackgroundColor3 = Color3.fromRGB(16, 14, 26),
        BorderSizePixel = 0, ClipsDescendants = true, Visible = false, Parent = holder,
    }, { corner(99), stroke(Color3.fromRGB(134, 240, 196), 1, 0.50) })
    local hpFill = new("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(134, 240, 196),
        BorderSizePixel = 0, Parent = hpBg,
    }, { corner(99) })

    local barBg = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44),
        Size = UDim2.fromOffset(106, 6), BackgroundColor3 = Color3.fromRGB(20, 14, 30),
        BorderSizePixel = 0, ClipsDescendants = true, Visible = false, Parent = holder,
    }, { corner(99), stroke(Color3.fromRGB(192, 155, 255), 1, 0.35) })
    local barFill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(192, 155, 255),
        BorderSizePixel = 0, Parent = barBg,
    }, { corner(99) })

    MarkerPool[i] = { holder = holder, stroke = pStroke, lbl = lbl, sub = sub, hpBg = hpBg, hpFill = hpFill, barBg = barBg, barFill = barFill }
end

-- Pinned Target Tracer + Off-Screen Compass Arrow + Top Tracking Pill
local pinTracer = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = T.Accent2,
    BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, ZIndex = 60, Parent = espLayer,
})
local pinArrowWrap = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26),
    BackgroundTransparency = 1, Visible = false, ZIndex = 62, Parent = espLayer,
})
local paL = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -4, 0.5, 0),
    Size = UDim2.fromOffset(12, 3), Rotation = -55, BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = pinArrowWrap,
}, { corner(99) })
local paR = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 4, 0.5, 0),
    Size = UDim2.fromOffset(12, 3), Rotation = 55, BackgroundColor3 = T.Accent2, BorderSizePixel = 0, Parent = pinArrowWrap,
}, { corner(99) })

local pinPill = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
    Size = UDim2.fromOffset(330, 32), BackgroundColor3 = T.Card, BackgroundTransparency = 0.08,
    BorderSizePixel = 0, Visible = false, ZIndex = 70, Parent = Win.Gui,
}, { corner(16), stroke(T.Accent2, 1.3, 0.20) })
local pinPillStroke = pinPill:FindFirstChildOfClass("UIStroke")
local pinTxt = mkLabel(pinPill, "", 11, T.Accent2, Bold, {
    Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -76, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
})
local pinClearBtn = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(50, 22),
    BackgroundColor3 = T.Side, Font = Bold, TextSize = 10, TextColor3 = T.Rose, Text = "Clear",
    AutoButtonColor = false, BorderSizePixel = 0, Parent = pinPill,
}, { corner(11) })
pinClearBtn.MouseButton1Click:Connect(function()
    PinnedTarget = nil; pinPill.Visible = false; pinTracer.Visible = false; pinArrowWrap.Visible = false
end)

-- PvP Ambush Alert + Rare Dino 130+ Ping + Taming Monitor HUD
local pvpBanner = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52),
    Size = UDim2.fromOffset(324, 30), BackgroundColor3 = Color3.fromRGB(54, 18, 30), BackgroundTransparency = 0.08,
    BorderSizePixel = 0, Visible = false, ZIndex = 70, Parent = Win.Gui,
}, { corner(15) })
local pvpStroke = stroke(T.Rose, 1.4, 0.15); pvpStroke.Parent = pvpBanner
local pvpLbl = mkLabel(pvpBanner, "", 11, Color3.fromRGB(255, 210, 222), Black, {
    Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), TextXAlignment = Enum.TextXAlignment.Center,
})

local rareBanner = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88),
    Size = UDim2.fromOffset(354, 32), BackgroundColor3 = T.Card, BackgroundTransparency = 0.06,
    BorderSizePixel = 0, Visible = false, ZIndex = 70, Parent = Win.Gui,
}, { corner(16), stroke(T.Yellow, 1.3, 0.20) })
local rareLbl = mkLabel(rareBanner, "", 11, T.Yellow, Bold, {
    Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -74, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
})
local rarePinBtn = new("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(52, 22),
    BackgroundColor3 = T.Accent2, Font = Black, TextSize = 10, TextColor3 = T.Card, Text = "PIN",
    AutoButtonColor = false, BorderSizePixel = 0, Parent = rareBanner,
}, { corner(11) })
local activeRareObj, rareExpireAt = nil, 0
rarePinBtn.MouseButton1Click:Connect(function()
    if activeRareObj then PinnedTarget = activeRareObj; rareBanner.Visible = false; rareExpireAt = 0 end
end)

local tameCard = new("Frame", {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 62),
    Size = UDim2.fromOffset(256, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = T.Card, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, ZIndex = 65, Parent = Win.Gui,
}, {
    corner(12), stroke(T.Accent, 1.2, 0.30),
    new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }),
})
local tameCardStroke = tameCard:FindFirstChildOfClass("UIStroke")
local tameTitleLbl = mkLabel(tameCard, "TAMING MONITOR", 10, T.Accent2, Black, { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 14) })
local TameRows = {}
for i = 1, 3 do
    local tr = new("Frame", {
        LayoutOrder = i, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Side, BorderSizePixel = 0, Visible = false, Parent = tameCard,
    }, { corner(8) })
    local tName = mkLabel(tr, "", 10, T.Text, Bold, { Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -54, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
    local tDist = mkLabel(tr, "", 10, T.Sub, Medium, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(44, 14), TextXAlignment = Enum.TextXAlignment.Right })
    local tInfo = mkLabel(tr, "", 9, T.Sub, Medium, { Position = UDim2.fromOffset(8, 18), Size = UDim2.new(1, -16, 0, 12) })
    local tmBg = new("Frame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(0.5, -10, 0, 5), BackgroundColor3 = T.Dark, BorderSizePixel = 0, Parent = tr }, { corner(99) })
    local tmFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Mint, BorderSizePixel = 0, Parent = tmBg }, { corner(99) })
    local tpBg = new("Frame", { Position = UDim2.new(0.5, 2, 0, 32), Size = UDim2.new(0.5, -10, 0, 5), BackgroundColor3 = T.Dark, BorderSizePixel = 0, Parent = tr }, { corner(99) })
    local tpFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = T.Accent, BorderSizePixel = 0, Parent = tpBg }, { corner(99) })
    TameRows[i] = { frame = tr, name = tName, dist = tDist, info = tInfo, tmFill = tmFill, tpFill = tpFill }
end

local function hideAllOverlays()
    for i = 1, MAX_MARKERS do MarkerPool[i].holder.Visible = false end
    pinTracer.Visible = false; pinArrowWrap.Visible = false; pinPill.Visible = false
    pvpBanner.Visible = false; rareBanner.Visible = false; tameCard.Visible = false
end

-- ====================================================================
-- Tabs & Controls (Using KoYoX_UI Kuromi Velvet Widgets!)
-- ====================================================================
local TabESP   = Win:AddTab("Scout ESP", "100% Read-Only Dino, Torpor, Ore & Loot ESP")
local TabRadar = Win:AddTab("Live Radar", "Find nearby high-level dinos, ores & pin compass")
local TabTheme = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")

local rebuildRadarList

Win:AddNavSection("eye", "Primal", {
    { icon = "eye",     label = "Scout ESP",  tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "pin",     label = "Live Radar", tabIndex = 2, onClick = function() Win.SwitchTab(2); if rebuildRadarList then pcall(rebuildRadarList) end end },
    { icon = "palette", label = "Themes",     tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
})
Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(3) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(3) end)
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
    Win.Notify("KoYoX AI", "Launch KoYoX Hub to chat with AI", T.Accent)
end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Read-Only Safe", "0 Remotes | 0 Workspace Edits | Pure 2D Overlay", T.Mint)
end)

-- TAB 1: SCOUT ESP CONTROLS
local statusCard = new("Frame", {
    LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = T.Card, Parent = TabESP.GetScroll(),
}, { corner(11), stroke(T.Accent2, 1.1, 0.55) })
local statusCardStroke = statusCard:FindFirstChildOfClass("UIStroke")
local liveTopLbl = mkLabel(statusCard, "Scanning PRIMAL world...", 12, T.Text, Bold, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 18) })
local liveSubLbl = mkLabel(statusCard, "Ores: 0  |  Nests: 0  |  Boss: None", 10, T.Sub, Medium, { Position = UDim2.fromOffset(14, 25), Size = UDim2.new(1, -28, 0, 15) })

TabESP:Section("MASTER & FILTERS")
TabESP:Toggle("Master ESP Enabled", State.MasterOn, function(v)
    State.MasterOn = v
    if not v then hideAllOverlays() end
    enforceSafeVisualsFrame()
end)
TabESP:TextInput("Filter Dino Name", "e.g. rex, wyvern, sarco, ptera...", State.SpeciesFilter, function(txt)
    State.SpeciesFilter = txt
end)
TabESP:Dropdown("Minimum Wild Dino Level", {
    { value = 0,   label = "Any Level (Show All)" },
    { value = 50,  label = "Level 50+" },
    { value = 100, label = "Level 100+ (Rare)" },
    { value = 120, label = "Level 120+ (High)" },
    { value = 140, label = "Level 140+ (Max)" },
}, State.MinLevel, function(v) State.MinLevel = v; saveCfg() end)

TabESP:Dropdown("Ore & Resource Filter", {
    { value = "RareOres",    label = "All Rare (Metal / Crystal / Oil / Obsidian)" },
    { value = "Metal",       label = "Metal & Rich Metal Only" },
    { value = "Crystal",     label = "Crystal / Pearls / Gems Only" },
    { value = "OilObsidian", label = "Oil & Obsidian Only" },
    { value = "WithFlint",   label = "All Ores + Flint Rocks" },
    { value = "RareFlora",   label = "Rare Mushrooms / Flowers / Sap Burl" },
}, State.OreFilter, function(v) State.OreFilter = v; saveCfg() end)

TabESP:Slider("Max Scout Distance", 200, 4000, State.MaxDist, "m", function(v) State.MaxDist = v; saveCfg() end)

TabESP:Section("CREATURES, TORPOR & PVP")
TabESP:Toggle("Wild Dinos", State.ShowWild, function(v) State.ShowWild = v; saveCfg() end)
TabESP:Toggle("Tamed Dinos", State.ShowTamed, function(v) State.ShowTamed = v; saveCfg() end)
TabESP:Toggle("HP & Torpor Bars (Always Visible)", State.ShowHP, function(v) State.ShowHP = v; State.ShowTorpor = v; saveCfg() end)
TabESP:Toggle("Taming Monitor HUD (Top-Right)", State.TamingMonitor, function(v) State.TamingMonitor = v; saveCfg() end)
TabESP:Toggle("Players & Sleepers (PvP)", State.ShowPlayers, function(v) State.ShowPlayers = v; State.ShowSleepers = v; saveCfg() end)
TabESP:Toggle("PvP Ambush Warning (<150m)", State.PvPAlert, function(v) State.PvPAlert = v; saveCfg() end)
TabESP:Toggle("Rare Lv.130+ / Alpha Ping", State.RareAlert, function(v) State.RareAlert = v; saveCfg() end)
TabESP:Toggle("Bosses & Sand Worms", State.ShowBosses, function(v) State.ShowBosses = v; saveCfg() end)

TabESP:Section("ORES, LOOT, RAID & SAFE VISUALS")
TabESP:Toggle("Ores & Rare Resources", State.ShowOres, function(v) State.ShowOres = v; saveCfg() end)
TabESP:Toggle("Supply Drops", State.ShowDrops, function(v) State.ShowDrops = v; saveCfg() end)
TabESP:Toggle("Wyvern Nests & Wild Eggs", State.ShowNests, function(v) State.ShowNests = v; State.ShowEggs = v; saveCfg() end)
TabESP:Toggle("Beaver Dams (Loot Cache)", State.ShowDams, function(v) State.ShowDams = v; saveCfg() end)
TabESP:Toggle("Raid Containers (Owner & HP)", State.ShowContainers, function(v) State.ShowContainers = v; saveCfg() end)
TabESP:Toggle("Zero-Flicker Fullbright", State.Fullbright, function(v) State.Fullbright = v; saveCfg(); enforceSafeVisualsFrame() end)
TabESP:Toggle("Clear Fog & Underwater Vision", State.NoFogWater, function(v) State.NoFogWater = v; saveCfg(); enforceSafeVisualsFrame() end)

-- TAB 2: LIVE RADAR & PIN TRACKER
TabRadar:Dropdown("Radar Category", {
    { value = "All",       label = "All Nearby Targets" },
    { value = "HighDinos", label = "Lv.100+ Dinos & Bosses" },
    { value = "WildDinos", label = "All Wild & Tamed Dinos" },
    { value = "Ores",      label = "Ores & Rare Resources" },
    { value = "Loot",      label = "Drops, Nests, Eggs & Dams" },
    { value = "Players",   label = "Players, Sleepers & Raid" },
}, State.RadarCategory, function(v) State.RadarCategory = v; saveCfg(); if rebuildRadarList then rebuildRadarList() end end)

TabRadar:Dropdown("Sort Order", {
    { value = "Closest",   label = "Closest Distance First" },
    { value = "HighLevel", label = "Highest Level First" },
}, State.RadarSort, function(v) State.RadarSort = v; saveCfg(); if rebuildRadarList then rebuildRadarList() end end)

TabRadar:Section("NEARBY TARGETS (CLICK PIN FOR COMPASS & TRACER)")
local RADAR_POOL_SIZE = 28
local RadarRows = {}
for i = 1, RADAR_POOL_SIZE do
    local r = new("Frame", {
        LayoutOrder = 100 + i, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Card,
        BorderSizePixel = 0, Visible = false, Parent = TabRadar.GetScroll(),
    }, { corner(10), stroke(T.White, 1, 0.90) })
    local bar = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0),
        Size = UDim2.fromOffset(3, 24), BorderSizePixel = 0, Parent = r,
    }, { corner(2) })
    local nm = mkLabel(r, "", 12, T.Text, Bold, { Position = UDim2.fromOffset(15, 5), Size = UDim2.new(1, -134, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd })
    local sb = mkLabel(r, "", 10, T.Sub, Medium, { Position = UDim2.fromOffset(15, 23), Size = UDim2.new(1, -134, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
    local dst = mkLabel(r, "", 11, T.Accent, Bold, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -70, 0.5, 0), Size = UDim2.fromOffset(52, 16), TextXAlignment = Enum.TextXAlignment.Right })
    local pBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(56, 26),
        BackgroundColor3 = T.Side, Font = Black, TextSize = 10, TextColor3 = T.Text, Text = "PIN",
        AutoButtonColor = false, BorderSizePixel = 0, Parent = r,
    }, { corner(8) })
    local ref = { frame = r, bar = bar, name = nm, sub = sb, dist = dst, btn = pBtn, item = nil }
    pBtn.MouseButton1Click:Connect(function()
        if not ref.item then return end
        Win.Ripple(pBtn)
        if PinnedTarget and PinnedTarget.key == ref.item.key then
            PinnedTarget = nil; pinPill.Visible = false; pinTracer.Visible = false; pinArrowWrap.Visible = false
        else
            PinnedTarget = ref.item
        end
        if rebuildRadarList then rebuildRadarList() end
    end)
    RadarRows[i] = ref
end

rebuildRadarList = function()
    if not Win.Main.Visible then return end
    local cam = workspace.CurrentCamera
    local myPos = cam and cam.CFrame.Position or Vector3.new()
    local lpRoot = LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or LocalPlayer.Character.PrimaryPart)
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
                if dist <= State.MaxDist then table.insert(filtered, { it = it, dist = dist }) end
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
        local e = filtered[i]; local it = e.it; local row = RadarRows[i]
        row.item = it; row.frame.Visible = true; row.bar.BackgroundColor3 = it.color
        row.name.Text = it.title; row.name.TextColor3 = it.color
        row.sub.Text = (it.sub ~= "") and it.sub or (it.radarCat or "Target")
        row.dist.Text = tostring(math.floor(e.dist)) .. "m"
        local isPin = (PinnedTarget ~= nil and PinnedTarget.key == it.key)
        row.btn.Text = isPin and "TRACK" or "PIN"
        row.btn.BackgroundColor3 = isPin and T.Accent2 or T.Side
        row.btn.TextColor3 = isPin and T.Card or T.Text
    end
    for i = shown + 1, RADAR_POOL_SIZE do
        RadarRows[i].frame.Visible = false; RadarRows[i].item = nil
    end
end

-- TAB 3: KUROMI VELVET THEME & UI CUSTOMIZATION
TabTheme:Section("COZY PASTEL THEMES")
TabTheme:Dropdown("Color Theme", {
    { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
    { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
    { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
    { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
}, Win.GetThemeKey(), function(v)
    Win.ApplyTheme(v)
    Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
end)
TabTheme:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
TabTheme:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
TabTheme:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
TabTheme:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

Win.OnThemeChanged(function()
    statusCard.BackgroundColor3 = T.Card
    if statusCardStroke then statusCardStroke.Color = T.Accent2 end
    pinPill.BackgroundColor3 = T.Card
    if pinPillStroke then pinPillStroke.Color = T.Accent2 end
    pinTxt.TextColor3 = T.Accent2
    pinClearBtn.BackgroundColor3 = T.Side
    rareBanner.BackgroundColor3 = T.Card
    rarePinBtn.BackgroundColor3 = T.Accent2
    rarePinBtn.TextColor3 = T.Card
    tameCard.BackgroundColor3 = T.Card
    if tameCardStroke then tameCardStroke.Color = T.Accent end
    tameTitleLbl.TextColor3 = T.Accent2
    for _, tr in ipairs(TameRows) do tr.frame.BackgroundColor3 = T.Side end
    for _, r in ipairs(RadarRows) do
        r.frame.BackgroundColor3 = T.Card
        r.dist.TextColor3 = T.Accent
    end
    if rebuildRadarList then pcall(rebuildRadarList) end
end)

-- ====================================================================
-- Hooks: Stealth [End], Cleanup, Lighting Guard & Render Loop
-- ====================================================================
Win.OnStealthChanged(function(hidden)
    State.StealthHidden = hidden
    if hidden then hideAllOverlays() end
    enforceSafeVisualsFrame()
end)

Win.OnDestroy(function()
    State.Alive = false
    enforceSafeVisualsFrame()
    hideAllOverlays()
    if env and env.__KOYOX_PRIMAL_SHUTDOWN == Win.Destroy then env.__KOYOX_PRIMAL_SHUTDOWN = nil end
end)
if env then env.__KOYOX_PRIMAL_SHUTDOWN = Win.Destroy end

Win.Bind(Lighting.Changed, function(prop)
    if inLightGuard or not State.Alive then return end
    if prop == "Brightness" or prop == "Ambient" or prop == "OutdoorAmbient"
        or prop == "ExposureCompensation" or prop == "GlobalShadows"
        or prop == "FogStart" or prop == "FogEnd" then
        pcall(enforceSafeVisualsFrame)
    end
end)

local scanAcc, pulseClock = 0.5, 0
Win.Bind(RunService.RenderStepped, function(dt)
    if not State.Alive then return end
    pulseClock = pulseClock + dt

    if State.Fullbright or State.NoFogWater then pcall(enforceSafeVisualsFrame) end

    scanAcc = scanAcc + dt
    if scanAcc >= 0.45 then
        scanAcc = 0
        pcall(refreshWorldCache)
        if Win.Main.Visible then
            liveTopLbl.Text = string.format(
                "Wild: %d (Lv100+: %d)  |  Tamed: %d  |  Drops: %d  |  Dams: %d",
                LiveSummary.wild, LiveSummary.highLv, LiveSummary.tamed, LiveSummary.drops, LiveSummary.dams
            )
            liveSubLbl.Text = string.format("Ores: %d  |  Nests: %d  |  Boss: %s", LiveSummary.ores, LiveSummary.nests, LiveSummary.boss)
            pcall(rebuildRadarList)
        end

        local showHud = State.MasterOn and (not State.StealthHidden)
        if showHud and State.TamingMonitor and #TamingTargets > 0 then
            tameCard.Visible = true
            for i = 1, 3 do
                local t = TamingTargets[i]; local row = TameRows[i]
                if t then
                    row.frame.Visible = true; row.name.Text = t.title; row.dist.Text = tostring(math.floor(t.dist)) .. "m"
                    local lowTorp = (t.maxTorp > 0 and t.torpPct < 0.25)
                    row.info.Text = string.format("Tame: %d%% (Eff %d%%)  |  Torp: %d/%d%s",
                        math.floor(t.tamePct * 100), math.floor(t.effPct), math.floor(t.torp), math.floor(t.maxTorp), lowTorp and " [LOW!]" or "")
                    row.info.TextColor3 = lowTorp and T.Yellow or T.Sub
                    row.tmFill.Size = UDim2.new(t.tamePct, 0, 1, 0)
                    row.tpFill.Size = UDim2.new(t.torpPct, 0, 1, 0)
                    row.tpFill.BackgroundColor3 = lowTorp and T.Rose or T.Accent
                else
                    row.frame.Visible = false
                end
            end
        else
            tameCard.Visible = false
        end

        if showHud and State.PvPAlert and NearestThreat then
            pvpBanner.Visible = true
            pvpLbl.Text = string.format("PVP WARNING: %s (Lv.%d)  -  %dm AWAY", NearestThreat.name, NearestThreat.level, math.floor(NearestThreat.dist))
        else
            pvpBanner.Visible = false
        end

        if showHud and State.RareAlert and PendingRarePing then
            activeRareObj = PendingRarePing; PendingRarePing = nil; rareExpireAt = os.clock() + 7.0
            rareBanner.Visible = true
            rareLbl.Text = string.format("RARE FOUND: %s  (%dm)", activeRareObj.title, math.floor(activeRareObj.dist))
        elseif rareBanner.Visible and (not showHud or os.clock() > rareExpireAt) then
            rareBanner.Visible = false
        end
    end

    if not State.MasterOn or State.StealthHidden then return end
    if pvpBanner.Visible then pvpStroke.Transparency = 0.15 + 0.55 * (0.5 + 0.5 * math.sin(pulseClock * 8)) end

    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos, vp, maxD = cam.CFrame.Position, cam.ViewportSize, State.MaxDist

    -- Update Pinned Target Compass & Tracer
    if PinnedTarget then
        local pPos = PinnedTarget.staticPos or getPartOrPivotPos(PinnedTarget.inst)
        if not pPos then
            PinnedTarget = nil; pinPill.Visible = false; pinTracer.Visible = false; pinArrowWrap.Visible = false
        else
            local pDist = (pPos - camPos).Magnitude
            pinPill.Visible = true
            pinTxt.Text = string.format("TRACKING: %s  |  %dm", PinnedTarget.title, math.floor(pDist))
            local pt, onScreen = cam:WorldToViewportPoint(pPos + Vector3.new(0, PinnedTarget.yOffset or 3, 0))
            local origin = Vector2.new(vp.X * 0.5, vp.Y - 40)
            if onScreen and pt.Z > 0 then
                pinArrowWrap.Visible = false
                local diff = Vector2.new(pt.X, pt.Y) - origin
                local len = diff.Magnitude
                if len > 12 then
                    pinTracer.Visible = true; pinTracer.Size = UDim2.fromOffset(len, 2)
                    pinTracer.Position = UDim2.fromOffset((origin.X + pt.X) * 0.5, (origin.Y + pt.Y) * 0.5)
                    pinTracer.Rotation = math.deg(math.atan2(diff.Y, diff.X))
                    pinTracer.BackgroundColor3 = PinnedTarget.color or T.Accent2
                else
                    pinTracer.Visible = false
                end
            else
                pinTracer.Visible = false; pinArrowWrap.Visible = true
                local rel = cam.CFrame:PointToObjectSpace(pPos)
                local angle = math.atan2(-rel.Y, rel.X)
                local radius = math.min(vp.X, vp.Y) * 0.36
                pinArrowWrap.Position = UDim2.fromOffset(vp.X * 0.5 + math.cos(angle) * radius, vp.Y * 0.5 + math.sin(angle) * radius)
                pinArrowWrap.Rotation = math.deg(angle) + 90
                local col = PinnedTarget.color or T.Accent2
                paL.BackgroundColor3 = col; paR.BackgroundColor3 = col
            end
        end
    end

    -- Project 2D ESP Markers (Always-Visible Torpor + HP Bars directly on creatures!)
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
                        item = item, x = screenPt.X, y = screenPt.Y, dist = dist,
                        score = (isPin and 100000 or ((item.priority or 1) * 10000)) - dist,
                    })
                end
            end
        end
    end
    if #visibleBatch > MAX_MARKERS then
        table.sort(visibleBatch, function(a, b) return a.score > b.score end)
    end

    local used = math.min(#visibleBatch, MAX_MARKERS)
    for i = 1, used do
        local e = visibleBatch[i]; local it = e.item; local mk = MarkerPool[i]
        mk.holder.Visible = true
        mk.holder.Position = UDim2.fromOffset(math.floor(e.x), math.floor(e.y))
        mk.lbl.Text = it.title; mk.lbl.TextColor3 = it.color; mk.stroke.Color = it.color
        local dStr = tostring(math.floor(e.dist)) .. "m"
        mk.sub.Text = (it.sub ~= "") and (it.sub .. "  |  " .. dStr) or dStr

        local hasHp = (it.hpPct ~= nil)
        if hasHp then
            mk.hpBg.Visible = true
            mk.hpFill.Size = UDim2.new(it.hpPct, 0, 1, 0)
            mk.hpFill.BackgroundColor3 = hpColorForPct(it.hpPct)
        else
            mk.hpBg.Visible = false
        end

        if it.torporPct ~= nil then
            mk.barBg.Visible = true
            mk.barBg.Position = UDim2.new(0.5, 0, 0, hasHp and 44 or 36)
            local drawPct = (it.torporPct > 0) and math.max(0.05, it.torporPct) or 0
            mk.barFill.Size = UDim2.new(drawPct, 0, 1, 0)
            mk.barFill.BackgroundColor3 = it.isKO and Color3.fromRGB(255, 143, 196) or Color3.fromRGB(192, 155, 255)
        else
            mk.barBg.Visible = false
        end
    end
    for i = used + 1, MAX_MARKERS do MarkerPool[i].holder.Visible = false end
end)

enforceSafeVisualsFrame()
pcall(refreshWorldCache)
Win:Show()
