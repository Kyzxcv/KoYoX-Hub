-- KoYoX Primal Scout v1.0 (100% Safe Read-Only ESP & Visual Assistant for PRIMAL: EVOLVED CLOVER)
-- ZERO Remotes Fired | ZERO Character/Movement Edits | ZERO Workspace Mutations (Pure CoreGui/gethui 2D Projection)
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

    -- Creature ESP
    ShowWild       = true,
    ShowTamed      = true,
    ShowHP         = true,
    ShowTorpor     = true,
    MinLevel       = 0,        -- 0, 50, 100, 120, 140
    SpeciesFilter  = "",       -- substring match (e.g. "rex", "wyvern", "sarco")

    -- World & Loot ESP
    ShowPlayers    = true,
    ShowSleepers   = true,
    ShowDrops      = true,
    ShowNests      = true,
    ShowEggs       = true,
    ShowDams       = true,
    ShowBosses     = true,
    ShowOres       = true,     -- Metal, Crystal, Obsidian, Oil, Pearls, Rare Flora
    OreFilter      = "RareOres", -- "RareOres" | "Metal" | "Crystal" | "OilObsidian" | "WithFlint" | "RareFlora"
    ShowContainers = false,    -- off by default to keep screen clean

    -- Distance & Visuals (Safe client-side)
    MaxDist        = 1600,     -- studs
    Fullbright     = false,
    NoFog          = false,
}

local function saveCfg()
    if not writefile then return end
    pcall(function()
        writefile(CFG_FILE, HttpService:JSONEncode({
            ShowWild = State.ShowWild,
            ShowTamed = State.ShowTamed,
            ShowHP = State.ShowHP,
            ShowTorpor = State.ShowTorpor,
            MinLevel = State.MinLevel,
            ShowPlayers = State.ShowPlayers,
            ShowSleepers = State.ShowSleepers,
            ShowDrops = State.ShowDrops,
            ShowNests = State.ShowNests,
            ShowEggs = State.ShowEggs,
            ShowDams = State.ShowDams,
            ShowBosses = State.ShowBosses,
            ShowOres = State.ShowOres,
            OreFilter = State.OreFilter,
            ShowContainers = State.ShowContainers,
            MaxDist = State.MaxDist,
            Fullbright = State.Fullbright,
            NoFog = State.NoFog,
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
-- Safe Lighting Backup (Restored 100% on OFF / Stealth / Unload)
-- ==========================================
local OrigLight = {
    Brightness = Lighting.Brightness,
    ClockTime  = Lighting.ClockTime,
    Exposure   = Lighting.ExposureCompensation,
    FogEnd     = Lighting.FogEnd,
    FogStart   = Lighting.FogStart,
    Ambient    = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    GlobalShadows  = Lighting.GlobalShadows,
}
local OrigAtmo = {}
local OrigGrade = nil
for _, ch in ipairs(Lighting:GetChildren()) do
    if ch:IsA("Atmosphere") then
        OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
    elseif ch:IsA("ColorCorrectionEffect") and ch.Name == "BW_Grade" then
        OrigGrade = { inst = ch, Brightness = ch.Brightness }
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
    local fogNow = active and State.NoFog

    if fbNow then
        wasFbActive = true
        -- Never fight ClockTime (PRIMAL rewrites ClockTime every tick -> causes sky flicker!)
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
        for _, ch in ipairs(Lighting:GetChildren()) do
            if ch:IsA("Atmosphere") then
                if not OrigAtmo[ch] then
                    OrigAtmo[ch] = { Density = ch.Density, Haze = ch.Haze, Glare = ch.Glare }
                end
                if ch.Density ~= 0 then ch.Density = 0 end
                if ch.Haze ~= 0 then ch.Haze = 0 end
                if ch.Glare ~= 0 then ch.Glare = 0 end
            end
        end
    elseif wasFogActive then
        wasFogActive = false
        Lighting.FogStart = OrigLight.FogStart
        Lighting.FogEnd = OrigLight.FogEnd
        for atmo, orig in pairs(OrigAtmo) do
            if atmo and atmo.Parent then
                pcall(function() atmo.Density = orig.Density; atmo.Haze = orig.Haze; atmo.Glare = orig.Glare end)
            end
        end
    end
    inLightGuard = false
end

local function applySafeVisuals()
    enforceSafeVisualsFrame()
end

-- ==========================================
-- Safe Read-Only World Scanner (Zero Workspace Edits!)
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
    if hpA and mhpA and mhpA > 0 then
        return hpA, mhpA
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.MaxHealth > 0 then
        return hum.Health, hum.MaxHealth
    end
    return nil, nil
end

local function hpColorForPct(pct)
    if pct > 0.55 then
        return Color3.fromRGB(74, 222, 128)
    elseif pct > 0.25 then
        return Color3.fromRGB(250, 204, 21)
    else
        return Color3.fromRGB(248, 113, 113)
    end
end

local TrackedItems = {} -- refreshed every 0.45s: { posFn, label, sub, color, priority, hpPct, torporPct }
local LiveSummary = { wild = 0, highLv = 0, tamed = 0, drops = 0, nests = 0, dams = 0, ores = 0, boss = "None" }

-- Lightweight cached ore/rare node list (refreshed every 1.5s to stay 0 FPS impact)
local CachedOreNodes = {}
local lastOreScan = 0

local function formatSpecies(raw)
    local s = tostring(raw or "Creature")
    s = s:gsub("_", " ")
    return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b:lower() end))
end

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
    elseif f == "Metal" then
        return cat == "Metal"
    elseif f == "Crystal" then
        return cat == "Crystal"
    elseif f == "OilObsidian" then
        return cat == "OilObsidian"
    elseif f == "WithFlint" then
        return cat == "Metal" or cat == "Crystal" or cat == "OilObsidian" or cat == "RareOres" or cat == "Flint"
    elseif f == "RareFlora" then
        return cat == "RareFlora"
    end
    return true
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

local function refreshWorldCache()
    local list = {}
    local wildN, highN, tamedN, dropN, nestN, damN, oreN = 0, 0, 0, 0, 0, 0, 0
    local bossText = "None"
    local filterLower = (State.SpeciesFilter or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    -- Refresh ore node cache every 1.5s
    local nowT = os.clock()
    if (nowT - lastOreScan) >= 1.5 then
        lastOreScan = nowT
        pcall(refreshOreCache)
    end

    -- 1. Creatures (workspace.BadWaveCreatures)
    local crFolder = workspace:FindFirstChild("BadWaveCreatures")
    if crFolder and (State.ShowWild or State.ShowTamed) then
        for _, m in ipairs(crFolder:GetChildren()) do
            if m:IsA("Model") then
                local stAttr = tostring(m:GetAttribute("State") or "")
                local carcass = m:GetAttribute("Carcass")
                if stAttr ~= "Dead" and carcass == nil then
                    local owner = tostring(m:GetAttribute("Owner") or "w")
                    local isWild = (owner == "w" or owner == "" or owner == "wild")
                    local lv = tonumber(m:GetAttribute("Level")) or 0
                    local spRaw = tostring(m:GetAttribute("Species") or m.Name)
                    local spNice = formatSpecies(spRaw)
                    local tameName = tostring(m:GetAttribute("TameName") or "")
                    local female = m:GetAttribute("Female") == true
                    local torp = tonumber(m:GetAttribute("Torpor")) or 0
                    local maxTorp = tonumber(m:GetAttribute("MaxTorpor")) or 0
                    local isAlpha = m:GetAttribute("Alpha") == true or spRaw:lower():find("alpha", 1, true) ~= nil
                    local hp, maxHp = getCreatureHP(m)

                    if isWild then
                        wildN = wildN + 1
                        if lv >= 100 then highN = highN + 1 end
                    else
                        tamedN = tamedN + 1
                    end

                    local passType = (isWild and State.ShowWild) or ((not isWild) and State.ShowTamed)
                    local passLv = (not isWild) or (lv >= State.MinLevel)
                    local passFilter = (filterLower == "")
                        or (spRaw:lower():find(filterLower, 1, true) ~= nil)
                        or (m.Name:lower():find(filterLower, 1, true) ~= nil)
                        or (tameName ~= "" and tameName:lower():find(filterLower, 1, true) ~= nil)

                    if passType and passLv and passFilter then
                        local col
                        local prio = 2
                        if isAlpha then
                            col = Color3.fromRGB(244, 63, 94)
                            prio = 5
                        elseif not isWild then
                            col = Color3.fromRGB(52, 211, 153)
                            prio = 3
                        elseif lv >= 130 then
                            col = Color3.fromRGB(251, 191, 36) -- Gold high level!
                            prio = 5
                        elseif lv >= 100 then
                            col = Color3.fromRGB(192, 132, 252) -- Violet strong level
                            prio = 4
                        else
                            col = Color3.fromRGB(251, 146, 60) -- Warm orange wild
                            prio = 2
                        end

                        local sexTag = female and "F" or "M"
                        local displayName = (not isWild and tameName ~= "") and (tameName .. " (" .. spNice .. ")") or spNice
                        local tag = isWild and ("Lv." .. tostring(lv) .. " " .. sexTag) or ("TAMED Lv." .. tostring(lv))

                        local hpPct = (State.ShowHP and hp and maxHp and maxHp > 0) and math.clamp(hp / maxHp, 0, 1) or nil
                        local hasMaxTorp = (State.ShowTorpor and maxTorp > 0)
                        local torpPct = (hasMaxTorp and torp > 0) and math.clamp(torp / maxTorp, 0, 1) or nil
                        local isKO = (stAttr:lower():find("knock", 1, true) ~= nil) or (stAttr:lower():find("uncon", 1, true) ~= nil) or (maxTorp > 0 and torp >= maxTorp)

                        local subParts = {}
                        if hpPct then
                            table.insert(subParts, string.format("HP %d/%d", math.floor(hp), math.floor(maxHp)))
                        end
                        if hasMaxTorp then
                            if isKO then
                                table.insert(subParts, string.format("KO! %d/%d", math.floor(torp), math.floor(maxTorp)))
                            else
                                table.insert(subParts, string.format("Torp %d/%d", math.floor(torp), math.floor(maxTorp)))
                            end
                        end

                        table.insert(list, {
                            inst = m,
                            yOffset = 3.5,
                            title = displayName .. " [" .. tag .. "]",
                            sub = table.concat(subParts, "  |  "),
                            color = col,
                            priority = prio,
                            hpPct = hpPct,
                            torporPct = torpPct,
                        })
                    end
                end
            end
        end
    end

    -- 2. Other Players (Survivors)
    if State.ShowPlayers then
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
                    table.insert(list, {
                        inst = hrp,
                        yOffset = 3.2,
                        title = survName .. " [PLR Lv." .. tostring(pLv) .. "]",
                        sub = (hp > 0 and mhp > 0) and string.format("HP %d/%d", math.floor(hp), math.floor(mhp)) or "",
                        color = Color3.fromRGB(248, 113, 113),
                        priority = 6,
                        hpPct = pHpPct,
                    })
                end
            end
        end
    end

    -- 3. Sleepers (workspace.BadWaveSleepers)
    if State.ShowSleepers then
        local sl = workspace:FindFirstChild("BadWaveSleepers")
        if sl then
            for _, m in ipairs(sl:GetChildren()) do
                table.insert(list, {
                    inst = m,
                    yOffset = 2.0,
                    title = "SLEEPER: " .. m.Name,
                    sub = "",
                    color = Color3.fromRGB(251, 113, 133),
                    priority = 4,
                })
            end
        end
    end

    -- 4. Supply Drops (workspace.SupplyDrops)
    local sd = workspace:FindFirstChild("SupplyDrops")
    if sd then
        for _, d in ipairs(sd:GetDescendants()) do
            if d:IsA("BasePart") and (d.Name == "BeamCore" or d.Name:lower():find("drop", 1, true)) then
                dropN = dropN + 1
                if State.ShowDrops then
                    table.insert(list, {
                        inst = d,
                        yOffset = 4.0,
                        title = "SUPPLY DROP",
                        sub = "",
                        color = Color3.fromRGB(56, 189, 248),
                        priority = 6,
                    })
                end
            end
        end
    end

    -- 5. Wyvern Nests & Eggs
    local wn = workspace:FindFirstChild("BadWaveWyvernNests")
    if wn then
        for _, m in ipairs(wn:GetChildren()) do
            nestN = nestN + 1
            if State.ShowNests then
                local nid = m:GetAttribute("NestId")
                table.insert(list, {
                    inst = m,
                    yOffset = 3.0,
                    title = "WYVERN NEST" .. (nid and (" #" .. tostring(nid)) or ""),
                    sub = "",
                    color = Color3.fromRGB(232, 121, 249),
                    priority = 5,
                })
            end
        end
    end

    local eg = workspace:FindFirstChild("BadWaveEggs")
    if eg and State.ShowEggs then
        for _, m in ipairs(eg:GetChildren()) do
            local lv = m:GetAttribute("Level")
            table.insert(list, {
                inst = m,
                yOffset = 2.0,
                title = "EGG: " .. formatSpecies(m:GetAttribute("Species") or m.Name) .. (lv and (" Lv." .. tostring(lv)) or ""),
                sub = "",
                color = Color3.fromRGB(250, 204, 21),
                priority = 6,
            })
        end
    end

    -- 6. Beaver Dams
    local bd = workspace:FindFirstChild("BadWaveBeaverDams")
    if bd then
        for _, m in ipairs(bd:GetChildren()) do
            damN = damN + 1
            if State.ShowDams then
                local did = m:GetAttribute("DamId")
                table.insert(list, {
                    inst = m,
                    yOffset = 2.5,
                    title = "BEAVER DAM" .. (did and (" " .. tostring(did)) or ""),
                    sub = "Loot Cache",
                    color = Color3.fromRGB(45, 212, 191),
                    priority = 4,
                })
            end
        end
    end

    -- 7. Containers (Optional)
    if State.ShowContainers then
        local ct = workspace:FindFirstChild("BadWaveContainers")
        if ct then
            for _, m in ipairs(ct:GetChildren()) do
                local by = tostring(m:GetAttribute("PlacedBy") or "")
                table.insert(list, {
                    inst = m,
                    yOffset = 2.0,
                    title = m.Name,
                    sub = (by ~= "") and ("By " .. by) or "",
                    color = Color3.fromRGB(148, 163, 184),
                    priority = 1,
                })
            end
        end
    end

    -- 7b. Ores & Rare Resources (from lightweight CachedOreNodes)
    for _, node in ipairs(CachedOreNodes) do
        local inst = node.inst
        if inst and inst.Parent then
            local aliveAttr = inst:GetAttribute("Alive")
            if aliveAttr ~= false then
                if node.cat == "Metal" or node.cat == "Crystal" or node.cat == "OilObsidian" or node.cat == "RareOres" then
                    oreN = oreN + 1
                end
                if State.ShowOres and orePassesFilter(node.cat) then
                    local hp = tonumber(inst:GetAttribute("Health"))
                    local mhp = tonumber(inst:GetAttribute("MaxHealth"))
                    local subTxt = (hp and mhp and mhp > 0) and string.format("%d/%d", math.floor(hp), math.floor(mhp)) or "Ore"
                    table.insert(list, {
                        inst = inst,
                        yOffset = 2.6,
                        title = node.title,
                        sub = subTxt,
                        color = node.color,
                        priority = node.priority,
                    })
                end
            end
        end
    end

    -- 8. Live Bosses (SandWormState & LavaGolemState)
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
                    if State.ShowBosses then
                        local stPart = sv:match("^[^;]+;([^;]+)") or "Active"
                        table.insert(list, {
                            staticPos = Vector3.new(tonumber(x), tonumber(y), tonumber(z)),
                            yOffset = 8.0,
                            title = "SAND WORM (" .. tostring(k) .. ")",
                            sub = stPart,
                            color = Color3.fromRGB(244, 63, 94),
                            priority = 7,
                        })
                    end
                end
            end
            if wormCount > 0 then
                bossText = (bossText == "None") and ("Sand Worms: " .. tostring(wormCount)) or (bossText .. " | Worms: " .. tostring(wormCount))
            end
        end
    end

    TrackedItems = list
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

-- Overlay Container (2D Screen-Space Markers Pool — Zero Workspace Mutations!)
local espLayer = Instance.new("Folder", sg)
espLayer.Name = "ESPLayer"

local MAX_MARKERS = 64
local MarkerPool = {}
for i = 1, MAX_MARKERS do
    local holder = Instance.new("Frame", espLayer)
    holder.AnchorPoint = Vector2.new(0.5, 1)
    holder.Size = UDim2.fromOffset(200, 48)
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
    sub.Size = UDim2.fromOffset(180, 13)
    sub.BackgroundTransparency = 1
    sub.Font = Enum.Font.GothamSemibold
    sub.TextSize = 10
    sub.TextColor3 = Color3.fromRGB(203, 213, 225)
    sub.TextStrokeTransparency = 0.55
    sub.Text = ""

    local hpBg = Instance.new("Frame", holder)
    hpBg.AnchorPoint = Vector2.new(0.5, 0)
    hpBg.Position = UDim2.new(0.5, 0, 0, 35)
    hpBg.Size = UDim2.fromOffset(88, 4)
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
    barBg.Size = UDim2.fromOffset(88, 4)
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
        holder = holder,
        stroke = pStroke,
        lbl = lbl,
        sub = sub,
        hpBg = hpBg,
        hpFill = hpFill,
        barBg = barBg,
        barFill = barFill,
    }
end

local function hideAllMarkers()
    for i = 1, MAX_MARKERS do
        MarkerPool[i].holder.Visible = false
    end
end

-- ==========================================
-- Sleek Animated Obsidian Glass Control Menu (Pure-Vector, Zero Tofu)
-- ==========================================
local Conns = {}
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

-- Instant zero-flicker Lighting guard (snaps back before frame draws, never touches ClockTime)
Conns.lightChanged = Lighting.Changed:Connect(function(prop)
    if inLightGuard or not State.Alive then return end
    if prop == "Brightness" or prop == "Ambient" or prop == "OutdoorAmbient"
        or prop == "ExposureCompensation" or prop == "GlobalShadows"
        or prop == "FogStart" or prop == "FogEnd" then
        pcall(enforceSafeVisualsFrame)
    end
end)

local function shutdown(instant)
    if closing then return end
    closing = true
    State.Alive = false
    pcall(function() RunService:UnbindFromRenderStep("KoYoX_PrimalSafeVisuals") end)
    applySafeVisuals()
    hideAllMarkers()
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

local WIN_W, WIN_H = 446, 540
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
rStroke.Color = Color3.fromRGB(52, 211, 153)
rStroke.Transparency = 0.35
rStroke.Thickness = 1.2
TweenService:Create(rStroke, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Color = Color3.fromRGB(148, 163, 184),
    Transparency = 0.78,
}):Play()

local topStripe = Instance.new("Frame", root)
topStripe.Size = UDim2.new(1, 0, 0, 3)
topStripe.BorderSizePixel = 0
topStripe.BackgroundColor3 = Color3.new(1, 1, 1)
local stripeGrad = Instance.new("UIGradient", topStripe)
stripeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(52, 211, 153)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(168, 85, 247)),
})

-- Header (Draggable)
local header = Instance.new("Frame", root)
header.Position = UDim2.fromOffset(0, 3)
header.Size = UDim2.new(1, 0, 0, 44)
header.BackgroundColor3 = Color3.fromRGB(16, 19, 31)
header.BorderSizePixel = 0

local brandX = 12
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then
                    local img = Instance.new("ImageLabel", header)
                    img.Position = UDim2.fromOffset(10, 8)
                    img.Size = UDim2.fromOffset(48, 28)
                    img.BackgroundTransparency = 1
                    img.Image = u
                    img.ScaleType = Enum.ScaleType.Fit
                    brandX = 64
                    break
                end
            end
        end
    end
end

local titleLbl = Instance.new("TextLabel", header)
titleLbl.Position = UDim2.fromOffset(brandX, 6)
titleLbl.Size = UDim2.fromOffset(175, 18)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 13
titleLbl.TextColor3 = Color3.fromRGB(244, 246, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "PRIMAL SCOUT"

local safeBadge = Instance.new("TextLabel", header)
safeBadge.Position = UDim2.fromOffset(brandX, 24)
safeBadge.Size = UDim2.fromOffset(185, 14)
safeBadge.BackgroundTransparency = 1
safeBadge.Font = Enum.Font.GothamSemibold
safeBadge.TextSize = 9
safeBadge.TextColor3 = Color3.fromRGB(52, 211, 153)
safeBadge.TextXAlignment = Enum.TextXAlignment.Left
safeBadge.Text = "100% READ-ONLY  |  ZERO REMOTES"

-- Master ON/OFF Pill
local masterBtn = Instance.new("TextButton", header)
masterBtn.AnchorPoint = Vector2.new(1, 0.5)
masterBtn.Position = UDim2.new(1, -66, 0.5, 0)
masterBtn.Size = UDim2.fromOffset(66, 24)
masterBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
masterBtn.Font = Enum.Font.GothamBold
masterBtn.TextSize = 10
masterBtn.TextColor3 = Color3.new(1, 1, 1)
masterBtn.Text = "ESP: ON"
masterBtn.AutoButtonColor = false
masterBtn.BorderSizePixel = 0
Instance.new("UICorner", masterBtn).CornerRadius = UDim.new(1, 0)
bindSpring(masterBtn, nil, 1.06, 0.92)

local function syncMasterBtn()
    masterBtn.Text = State.MasterOn and "ESP: ON" or "ESP: OFF"
    TweenService:Create(masterBtn, TweenInfo.new(0.18), {
        BackgroundColor3 = State.MasterOn and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(71, 85, 105),
    }):Play()
    if not State.MasterOn then hideAllMarkers() end
    applySafeVisuals()
end
masterBtn.MouseButton1Click:Connect(function()
    State.MasterOn = not State.MasterOn
    syncMasterBtn()
end)

local minBtn = Instance.new("TextButton", header)
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -36, 0.5, 0)
minBtn.Size = UDim2.fromOffset(22, 22)
minBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 54)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
minBtn.Text = "-"
minBtn.AutoButtonColor = false
minBtn.BorderSizePixel = 0
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
bindSpring(minBtn, nil, 1.08, 0.90)
minBtn.MouseButton1Click:Connect(function()
    State.MenuOpen = false
    TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.86 }):Play()
    task.delay(0.18, function() if not State.MenuOpen and State.Alive then root.Visible = false end end)
end)

local closeBtn = Instance.new("TextButton", header)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.BackgroundColor3 = Color3.fromRGB(44, 32, 42)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 11
closeBtn.TextColor3 = Color3.fromRGB(248, 180, 180)
closeBtn.Text = "X"
closeBtn.AutoButtonColor = false
closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
bindSpring(closeBtn, nil, 1.08, 0.90)
closeBtn.MouseEnter:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(220, 38, 38), TextColor3 = Color3.new(1, 1, 1) }):Play() end)
closeBtn.MouseLeave:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(44, 32, 42), TextColor3 = Color3.fromRGB(248, 180, 180) }):Play() end)
closeBtn.MouseButton1Click:Connect(function() shutdown(false) end)

-- Draggable Header
do
    local drag, dStart, sPos
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = true; dStart = inp.Position; sPos = root.Position
        end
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
banner.Position = UDim2.fromOffset(12, 54)
banner.Size = UDim2.new(1, -24, 0, 42)
banner.BackgroundColor3 = Color3.fromRGB(16, 20, 34)
banner.BorderSizePixel = 0
Instance.new("UICorner", banner).CornerRadius = UDim.new(0, 9)
local bnStroke = Instance.new("UIStroke", banner)
bnStroke.Color = Color3.fromRGB(56, 189, 248)
bnStroke.Transparency = 0.65

local liveTopLbl = Instance.new("TextLabel", banner)
liveTopLbl.Position = UDim2.fromOffset(12, 5)
liveTopLbl.Size = UDim2.new(1, -24, 0, 16)
liveTopLbl.BackgroundTransparency = 1
liveTopLbl.Font = Enum.Font.GothamBold
liveTopLbl.TextSize = 11
liveTopLbl.TextColor3 = Color3.fromRGB(241, 245, 249)
liveTopLbl.TextXAlignment = Enum.TextXAlignment.Left
liveTopLbl.Text = "Scanning PRIMAL world..."

local liveSubLbl = Instance.new("TextLabel", banner)
liveSubLbl.Position = UDim2.fromOffset(12, 22)
liveSubLbl.Size = UDim2.new(1, -24, 0, 14)
liveSubLbl.BackgroundTransparency = 1
liveSubLbl.Font = Enum.Font.Gotham
liveSubLbl.TextSize = 10
liveSubLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
liveSubLbl.TextXAlignment = Enum.TextXAlignment.Left
liveSubLbl.Text = "Boss: None  |  Safe Read-Only Mode"

-- Search Filter + Min Level Dropdown Row
local filterRow = Instance.new("Frame", root)
filterRow.Position = UDim2.fromOffset(12, 104)
filterRow.Size = UDim2.new(1, -24, 0, 32)
filterRow.BackgroundTransparency = 1
filterRow.ZIndex = 30

local searchBox = Instance.new("TextBox", filterRow)
searchBox.Size = UDim2.new(0.56, -4, 1, 0)
searchBox.BackgroundColor3 = Color3.fromRGB(17, 20, 34)
searchBox.Font = Enum.Font.GothamMedium
searchBox.TextSize = 12
searchBox.TextColor3 = Color3.fromRGB(248, 250, 252)
searchBox.PlaceholderText = "Filter dino (e.g. rex, wyvern, sarco)"
searchBox.PlaceholderColor3 = Color3.fromRGB(115, 128, 152)
searchBox.Text = State.SpeciesFilter
searchBox.ClearTextOnFocus = false
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ZIndex = 31
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 8)
local sbPad = Instance.new("UIPadding", searchBox)
sbPad.PaddingLeft = UDim.new(0, 10)
sbPad.PaddingRight = UDim.new(0, 8)
local sbStroke = Instance.new("UIStroke", searchBox)
sbStroke.Color = Color3.fromRGB(99, 102, 241)
sbStroke.Transparency = 0.65
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
    State.SpeciesFilter = searchBox.Text or ""
end)

-- Animated Min-Level Dropdown (Pure-Vector Chevron, Never Click-to-Cycle!)
do
    local ddOpen = false
    local lvOpts = {
        { value = 0,   label = "Min Lv: Any (All)" },
        { value = 50,  label = "Min Lv: 50+" },
        { value = 100, label = "Min Lv: 100+ (Rare)" },
        { value = 120, label = "Min Lv: 120+ (High)" },
        { value = 140, label = "Min Lv: 140+ (Max)" },
    }
    local ddHolder = Instance.new("Frame", filterRow)
    ddHolder.Position = UDim2.new(0.56, 4, 0, 0)
    ddHolder.Size = UDim2.new(0.44, -4, 1, 0)
    ddHolder.BackgroundTransparency = 1
    ddHolder.ZIndex = 35

    local ddBtn = Instance.new("TextButton", ddHolder)
    ddBtn.Size = UDim2.new(1, 0, 1, 0)
    ddBtn.BackgroundColor3 = Color3.fromRGB(24, 29, 46)
    ddBtn.AutoButtonColor = false
    ddBtn.BorderSizePixel = 0
    ddBtn.Text = ""
    ddBtn.ZIndex = 36
    Instance.new("UICorner", ddBtn).CornerRadius = UDim.new(0, 8)
    local ddStroke = Instance.new("UIStroke", ddBtn)
    ddStroke.Color = Color3.fromRGB(251, 191, 36)
    ddStroke.Transparency = 0.55
    bindSpring(ddBtn, nil, 1.03, 0.96)

    local ddLbl = Instance.new("TextLabel", ddBtn)
    ddLbl.Position = UDim2.fromOffset(9, 0)
    ddLbl.Size = UDim2.new(1, -26, 1, 0)
    ddLbl.BackgroundTransparency = 1
    ddLbl.Font = Enum.Font.GothamBold
    ddLbl.TextSize = 11
    ddLbl.TextColor3 = Color3.fromRGB(253, 224, 71)
    ddLbl.TextXAlignment = Enum.TextXAlignment.Left
    ddLbl.ZIndex = 37

    -- Pure-vector chevron
    local chev = Instance.new("Frame", ddBtn)
    chev.AnchorPoint = Vector2.new(1, 0.5)
    chev.Position = UDim2.new(1, -8, 0.5, 0)
    chev.Size = UDim2.fromOffset(14, 14)
    chev.BackgroundTransparency = 1
    chev.ZIndex = 37
    local cL = Instance.new("Frame", chev)
    cL.AnchorPoint = Vector2.new(0.5, 0.5); cL.Position = UDim2.new(0.5, -2.5, 0.5, 0); cL.Size = UDim2.fromOffset(7, 2); cL.Rotation = 45
    cL.BackgroundColor3 = Color3.fromRGB(253, 224, 71); cL.BorderSizePixel = 0; cL.ZIndex = 38; Instance.new("UICorner", cL).CornerRadius = UDim.new(1, 0)
    local cR = Instance.new("Frame", chev)
    cR.AnchorPoint = Vector2.new(0.5, 0.5); cR.Position = UDim2.new(0.5, 2.5, 0.5, 0); cR.Size = UDim2.fromOffset(7, 2); cR.Rotation = -45
    cR.BackgroundColor3 = Color3.fromRGB(253, 224, 71); cR.BorderSizePixel = 0; cR.ZIndex = 38; Instance.new("UICorner", cR).CornerRadius = UDim.new(1, 0)

    local fullH = (#lvOpts * 28) + 8
    local ddMenu = Instance.new("Frame", ddHolder)
    ddMenu.Position = UDim2.new(0, 0, 1, 5)
    ddMenu.Size = UDim2.new(1, 0, 0, 0)
    ddMenu.BackgroundColor3 = Color3.fromRGB(16, 19, 34)
    ddMenu.BorderSizePixel = 0
    ddMenu.ClipsDescendants = true
    ddMenu.Visible = false
    ddMenu.ZIndex = 50
    Instance.new("UICorner", ddMenu).CornerRadius = UDim.new(0, 8)
    local dmS = Instance.new("UIStroke", ddMenu)
    dmS.Color = Color3.fromRGB(251, 191, 36); dmS.Transparency = 0.35
    local dmP = Instance.new("UIPadding", ddMenu)
    dmP.PaddingTop = UDim.new(0, 4); dmP.PaddingBottom = UDim.new(0, 4); dmP.PaddingLeft = UDim.new(0, 4); dmP.PaddingRight = UDim.new(0, 4)
    local dmL = Instance.new("UIListLayout", ddMenu)
    dmL.SortOrder = Enum.SortOrder.LayoutOrder; dmL.Padding = UDim.new(0, 2)

    local optRefs = {}
    local function syncDd()
        ddLbl.Text = (State.MinLevel == 0) and "Min Lv: Any" or ("Min Lv: " .. tostring(State.MinLevel) .. "+")
        for _, it in ipairs(optRefs) do
            local sel = (it.v == State.MinLevel)
            it.pill.Visible = sel
            it.txt.TextColor3 = sel and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(226, 232, 240)
            it.btn.BackgroundTransparency = sel and 0.15 or 1
        end
    end

    local function closeDd()
        if not ddOpen then return end
        ddOpen = false
        TweenService:Create(chev, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
        TweenService:Create(ddMenu, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Size = UDim2.new(1, 0, 0, 0) }):Play()
        task.delay(0.19, function() if not ddOpen and State.Alive then ddMenu.Visible = false end end)
    end

    ddBtn.MouseButton1Click:Connect(function()
        if ddOpen then closeDd(); return end
        ddOpen = true
        ddMenu.Visible = true
        ddMenu.Size = UDim2.new(1, 0, 0, 0)
        TweenService:Create(chev, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 180 }):Play()
        TweenService:Create(ddMenu, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, fullH) }):Play()
    end)

    for idx, opt in ipairs(lvOpts) do
        local ob = Instance.new("TextButton", ddMenu)
        ob.LayoutOrder = idx; ob.Size = UDim2.new(1, 0, 0, 26)
        ob.BackgroundColor3 = Color3.fromRGB(36, 44, 72); ob.BackgroundTransparency = 1
        ob.AutoButtonColor = false; ob.BorderSizePixel = 0; ob.Text = ""; ob.ZIndex = 51
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 6)

        local pill = Instance.new("Frame", ob)
        pill.AnchorPoint = Vector2.new(0, 0.5); pill.Position = UDim2.new(0, 3, 0.5, 0); pill.Size = UDim2.fromOffset(3, 14)
        pill.BackgroundColor3 = Color3.fromRGB(251, 191, 36); pill.BorderSizePixel = 0; pill.Visible = false; pill.ZIndex = 52
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local ot = Instance.new("TextLabel", ob)
        ot.Position = UDim2.fromOffset(10, 0); ot.Size = UDim2.new(1, -14, 1, 0); ot.BackgroundTransparency = 1
        ot.Font = Enum.Font.GothamSemibold; ot.TextSize = 11; ot.TextXAlignment = Enum.TextXAlignment.Left; ot.Text = opt.label; ot.ZIndex = 52

        ob.MouseEnter:Connect(function() TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = 0.1 }):Play() end)
        ob.MouseLeave:Connect(function()
            local sel = (opt.value == State.MinLevel)
            TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = sel and 0.15 or 1 }):Play()
        end)
        ob.MouseButton1Click:Connect(function()
            State.MinLevel = opt.value
            syncDd()
            saveCfg()
            closeDd()
        end)
        table.insert(optRefs, { v = opt.value, btn = ob, txt = ot, pill = pill })
    end
    syncDd()
end

-- Second Filter Row: Animated Ore Filter Dropdown (Pure-Vector Chevron)
local oreFilterRow = Instance.new("Frame", root)
oreFilterRow.Position = UDim2.fromOffset(12, 142)
oreFilterRow.Size = UDim2.new(1, -24, 0, 30)
oreFilterRow.BackgroundTransparency = 1
oreFilterRow.ZIndex = 28

do
    local odOpen = false
    local oreOpts = {
        { value = "RareOres",    label = "Ores: All Rare (Metal / Crystal / Oil / Obsidian)" },
        { value = "Metal",       label = "Ores: Metal / Rich Metal Only" },
        { value = "Crystal",     label = "Ores: Crystal / Pearls / Gems Only" },
        { value = "OilObsidian", label = "Ores: Oil & Obsidian Only" },
        { value = "WithFlint",   label = "Ores: All Ores + Flint Rocks" },
        { value = "RareFlora",   label = "Rare Flora: Mushrooms / Flowers / Sap" },
    }

    local odBtn = Instance.new("TextButton", oreFilterRow)
    odBtn.Size = UDim2.new(1, 0, 1, 0)
    odBtn.BackgroundColor3 = Color3.fromRGB(24, 29, 46)
    odBtn.AutoButtonColor = false
    odBtn.BorderSizePixel = 0
    odBtn.Text = ""
    odBtn.ZIndex = 29
    Instance.new("UICorner", odBtn).CornerRadius = UDim.new(0, 8)
    local odStroke = Instance.new("UIStroke", odBtn)
    odStroke.Color = Color3.fromRGB(103, 232, 249)
    odStroke.Transparency = 0.55
    bindSpring(odBtn, nil, 1.02, 0.97)

    local odLbl = Instance.new("TextLabel", odBtn)
    odLbl.Position = UDim2.fromOffset(10, 0)
    odLbl.Size = UDim2.new(1, -30, 1, 0)
    odLbl.BackgroundTransparency = 1
    odLbl.Font = Enum.Font.GothamBold
    odLbl.TextSize = 11
    odLbl.TextColor3 = Color3.fromRGB(103, 232, 249)
    odLbl.TextXAlignment = Enum.TextXAlignment.Left
    odLbl.TextTruncate = Enum.TextTruncate.AtEnd
    odLbl.ZIndex = 30

    local oChev = Instance.new("Frame", odBtn)
    oChev.AnchorPoint = Vector2.new(1, 0.5); oChev.Position = UDim2.new(1, -9, 0.5, 0); oChev.Size = UDim2.fromOffset(14, 14)
    oChev.BackgroundTransparency = 1; oChev.ZIndex = 30
    local ocL = Instance.new("Frame", oChev)
    ocL.AnchorPoint = Vector2.new(0.5, 0.5); ocL.Position = UDim2.new(0.5, -2.5, 0.5, 0); ocL.Size = UDim2.fromOffset(7, 2); ocL.Rotation = 45
    ocL.BackgroundColor3 = Color3.fromRGB(103, 232, 249); ocL.BorderSizePixel = 0; ocL.ZIndex = 31; Instance.new("UICorner", ocL).CornerRadius = UDim.new(1, 0)
    local ocR = Instance.new("Frame", oChev)
    ocR.AnchorPoint = Vector2.new(0.5, 0.5); ocR.Position = UDim2.new(0.5, 2.5, 0.5, 0); ocR.Size = UDim2.fromOffset(7, 2); ocR.Rotation = -45
    ocR.BackgroundColor3 = Color3.fromRGB(103, 232, 249); ocR.BorderSizePixel = 0; ocR.ZIndex = 31; Instance.new("UICorner", ocR).CornerRadius = UDim.new(1, 0)

    local oFullH = (#oreOpts * 28) + 8
    local odMenu = Instance.new("Frame", oreFilterRow)
    odMenu.Position = UDim2.new(0, 0, 1, 5); odMenu.Size = UDim2.new(1, 0, 0, 0)
    odMenu.BackgroundColor3 = Color3.fromRGB(16, 19, 34); odMenu.BorderSizePixel = 0
    odMenu.ClipsDescendants = true; odMenu.Visible = false; odMenu.ZIndex = 48
    Instance.new("UICorner", odMenu).CornerRadius = UDim.new(0, 8)
    local omS = Instance.new("UIStroke", odMenu); omS.Color = Color3.fromRGB(103, 232, 249); omS.Transparency = 0.35
    local omP = Instance.new("UIPadding", odMenu)
    omP.PaddingTop = UDim.new(0, 4); omP.PaddingBottom = UDim.new(0, 4); omP.PaddingLeft = UDim.new(0, 4); omP.PaddingRight = UDim.new(0, 4)
    local omL = Instance.new("UIListLayout", odMenu); omL.SortOrder = Enum.SortOrder.LayoutOrder; omL.Padding = UDim.new(0, 2)

    local oRefs = {}
    local function syncOd()
        for _, opt in ipairs(oreOpts) do
            if opt.value == State.OreFilter then odLbl.Text = opt.label; break end
        end
        for _, it in ipairs(oRefs) do
            local sel = (it.v == State.OreFilter)
            it.pill.Visible = sel
            it.txt.TextColor3 = sel and Color3.fromRGB(103, 232, 249) or Color3.fromRGB(226, 232, 240)
            it.btn.BackgroundTransparency = sel and 0.15 or 1
        end
    end

    local function closeOd()
        if not odOpen then return end
        odOpen = false
        TweenService:Create(oChev, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
        TweenService:Create(odMenu, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Size = UDim2.new(1, 0, 0, 0) }):Play()
        task.delay(0.19, function() if not odOpen and State.Alive then odMenu.Visible = false end end)
    end

    odBtn.MouseButton1Click:Connect(function()
        if odOpen then closeOd(); return end
        odOpen = true
        odMenu.Visible = true
        odMenu.Size = UDim2.new(1, 0, 0, 0)
        TweenService:Create(oChev, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 180 }):Play()
        TweenService:Create(odMenu, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0, oFullH) }):Play()
    end)

    for idx, opt in ipairs(oreOpts) do
        local ob = Instance.new("TextButton", odMenu)
        ob.LayoutOrder = idx; ob.Size = UDim2.new(1, 0, 0, 26)
        ob.BackgroundColor3 = Color3.fromRGB(36, 44, 72); ob.BackgroundTransparency = 1
        ob.AutoButtonColor = false; ob.BorderSizePixel = 0; ob.Text = ""; ob.ZIndex = 49
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 6)

        local pill = Instance.new("Frame", ob)
        pill.AnchorPoint = Vector2.new(0, 0.5); pill.Position = UDim2.new(0, 3, 0.5, 0); pill.Size = UDim2.fromOffset(3, 14)
        pill.BackgroundColor3 = Color3.fromRGB(103, 232, 249); pill.BorderSizePixel = 0; pill.Visible = false; pill.ZIndex = 50
        Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

        local ot = Instance.new("TextLabel", ob)
        ot.Position = UDim2.fromOffset(10, 0); ot.Size = UDim2.new(1, -14, 1, 0); ot.BackgroundTransparency = 1
        ot.Font = Enum.Font.GothamSemibold; ot.TextSize = 11; ot.TextXAlignment = Enum.TextXAlignment.Left; ot.Text = opt.label; ot.ZIndex = 50

        ob.MouseEnter:Connect(function() TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = 0.1 }):Play() end)
        ob.MouseLeave:Connect(function()
            local sel = (opt.value == State.OreFilter)
            TweenService:Create(ob, TweenInfo.new(0.12), { BackgroundTransparency = sel and 0.15 or 1 }):Play()
        end)
        ob.MouseButton1Click:Connect(function()
            State.OreFilter = opt.value
            syncOd()
            saveCfg()
            closeOd()
        end)
        table.insert(oRefs, { v = opt.value, btn = ob, txt = ot, pill = pill })
    end
    syncOd()
end

-- Two-Column Toggles Panel
local leftCol = Instance.new("Frame", root)
leftCol.Position = UDim2.fromOffset(12, 180)
leftCol.Size = UDim2.new(0.5, -16, 0, 274)
leftCol.BackgroundColor3 = Color3.fromRGB(15, 18, 30)
leftCol.BorderSizePixel = 0
Instance.new("UICorner", leftCol).CornerRadius = UDim.new(0, 10)
local lcPad = Instance.new("UIPadding", leftCol)
lcPad.PaddingTop = UDim.new(0, 8); lcPad.PaddingLeft = UDim.new(0, 8); lcPad.PaddingRight = UDim.new(0, 8)
local lcLay = Instance.new("UIListLayout", leftCol)
lcLay.SortOrder = Enum.SortOrder.LayoutOrder; lcLay.Padding = UDim.new(0, 6)

local rightCol = Instance.new("Frame", root)
rightCol.Position = UDim2.new(0.5, 4, 0, 180)
rightCol.Size = UDim2.new(0.5, -16, 0, 274)
rightCol.BackgroundColor3 = Color3.fromRGB(15, 18, 30)
rightCol.BorderSizePixel = 0
Instance.new("UICorner", rightCol).CornerRadius = UDim.new(0, 10)
local rcPad = Instance.new("UIPadding", rightCol)
rcPad.PaddingTop = UDim.new(0, 8); rcPad.PaddingLeft = UDim.new(0, 8); rcPad.PaddingRight = UDim.new(0, 8)
local rcLay = Instance.new("UIListLayout", rightCol)
rcLay.SortOrder = Enum.SortOrder.LayoutOrder; rcLay.Padding = UDim.new(0, 6)

local function addSectionHeader(parent, text)
    local h = Instance.new("TextLabel", parent)
    h.Size = UDim2.new(1, 0, 0, 16)
    h.BackgroundTransparency = 1
    h.Font = Enum.Font.GothamBold
    h.TextSize = 10
    h.TextColor3 = Color3.fromRGB(130, 148, 178)
    h.TextXAlignment = Enum.TextXAlignment.Left
    h.Text = text
end

local function addToggle(parent, label, key, accent, onChange)
    local row = Instance.new("TextButton", parent)
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = Color3.fromRGB(22, 26, 42)
    row.AutoButtonColor = false
    row.BorderSizePixel = 0
    row.Text = ""
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local bar = Instance.new("Frame", row)
    bar.AnchorPoint = Vector2.new(0, 0.5)
    bar.Position = UDim2.new(0, 4, 0.5, 0)
    bar.Size = UDim2.fromOffset(3, 16)
    bar.BorderSizePixel = 0
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local txt = Instance.new("TextLabel", row)
    txt.Position = UDim2.fromOffset(13, 0)
    txt.Size = UDim2.new(1, -56, 1, 0)
    txt.BackgroundTransparency = 1
    txt.Font = Enum.Font.GothamMedium
    txt.TextSize = 11
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Text = label

    local pill = Instance.new("Frame", row)
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -8, 0.5, 0)
    pill.Size = UDim2.fromOffset(34, 18)
    pill.BorderSizePixel = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame", pill)
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Size = UDim2.fromOffset(14, 14)
    knob.BackgroundColor3 = Color3.new(1, 1, 1)
    knob.BorderSizePixel = 0
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function sync(anim)
        local on = State[key] == true
        local d = anim and 0.20 or 0.01
        TweenService:Create(pill, TweenInfo.new(d, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            BackgroundColor3 = on and accent or Color3.fromRGB(48, 56, 78),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(d, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
        }):Play()
        TweenService:Create(bar, TweenInfo.new(d), {
            BackgroundColor3 = on and accent or Color3.fromRGB(58, 66, 88),
        }):Play()
        txt.TextColor3 = on and Color3.fromRGB(248, 250, 252) or Color3.fromRGB(148, 163, 184)
    end
    sync(false)

    row.MouseEnter:Connect(function() TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(28, 34, 54) }):Play() end)
    row.MouseLeave:Connect(function() TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = Color3.fromRGB(22, 26, 42) }):Play() end)
    row.MouseButton1Click:Connect(function()
        State[key] = not State[key]
        sync(true)
        saveCfg()
        if onChange then onChange(State[key]) end
    end)
end

addSectionHeader(leftCol, "CREATURES & PLAYERS")
addToggle(leftCol, "Wild Dinos",      "ShowWild",     Color3.fromRGB(251, 146, 60))
addToggle(leftCol, "Tamed Dinos",     "ShowTamed",    Color3.fromRGB(52, 211, 153))
addToggle(leftCol, "HP & Torpor Bar", "ShowHP",       Color3.fromRGB(74, 222, 128), function(v) State.ShowTorpor = v end)
addToggle(leftCol, "Players (PvP)",   "ShowPlayers",  Color3.fromRGB(248, 113, 113))
addToggle(leftCol, "Sleepers",        "ShowSleepers", Color3.fromRGB(251, 113, 133))
addToggle(leftCol, "Bosses / Worms",  "ShowBosses",   Color3.fromRGB(244, 63, 94))

addSectionHeader(rightCol, "ORES, LOOT & VISUALS")
addToggle(rightCol, "Ores & Rare Nodes", "ShowOres",       Color3.fromRGB(103, 232, 249))
addToggle(rightCol, "Supply Drops",      "ShowDrops",      Color3.fromRGB(56, 189, 248))
addToggle(rightCol, "Wyvern Nests/Eggs", "ShowNests",      Color3.fromRGB(232, 121, 249), function(v) State.ShowEggs = v end)
addToggle(rightCol, "Beaver Dams",       "ShowDams",       Color3.fromRGB(45, 212, 191))
addToggle(rightCol, "Fullbright",        "Fullbright",     Color3.fromRGB(250, 204, 21), applySafeVisuals)
addToggle(rightCol, "Clear Fog",         "NoFog",          Color3.fromRGB(125, 211, 252), applySafeVisuals)

-- Max Render Distance Slider
local distCard = Instance.new("Frame", root)
distCard.Position = UDim2.new(0, 12, 1, -76)
distCard.Size = UDim2.new(1, -24, 0, 46)
distCard.BackgroundColor3 = Color3.fromRGB(15, 18, 30)
distCard.BorderSizePixel = 0
Instance.new("UICorner", distCard).CornerRadius = UDim.new(0, 10)

local distTitle = Instance.new("TextLabel", distCard)
distTitle.Position = UDim2.fromOffset(12, 6)
distTitle.Size = UDim2.new(0.65, 0, 0, 15)
distTitle.BackgroundTransparency = 1
distTitle.Font = Enum.Font.GothamBold
distTitle.TextSize = 10
distTitle.TextColor3 = Color3.fromRGB(148, 163, 184)
distTitle.TextXAlignment = Enum.TextXAlignment.Left
distTitle.Text = "MAX SCOUT DISTANCE"

local distVal = Instance.new("TextLabel", distCard)
distVal.AnchorPoint = Vector2.new(1, 0)
distVal.Position = UDim2.new(1, -12, 0, 6)
distVal.Size = UDim2.fromOffset(80, 15)
distVal.BackgroundTransparency = 1
distVal.Font = Enum.Font.GothamBold
distVal.TextSize = 11
distVal.TextColor3 = Color3.fromRGB(56, 189, 248)
distVal.TextXAlignment = Enum.TextXAlignment.Right
distVal.Text = tostring(State.MaxDist) .. "m"

local track = Instance.new("TextButton", distCard)
track.Position = UDim2.fromOffset(12, 28)
track.Size = UDim2.new(1, -24, 0, 8)
track.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
track.AutoButtonColor = false
track.BorderSizePixel = 0
track.Text = ""
Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

local fill = Instance.new("Frame", track)
fill.Size = UDim2.new(math.clamp((State.MaxDist - 200) / 3800, 0, 1), 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
fill.BorderSizePixel = 0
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

-- Footer Hint
local foot = Instance.new("TextLabel", root)
foot.Position = UDim2.new(0, 12, 1, -24)
foot.Size = UDim2.new(1, -24, 0, 16)
foot.BackgroundTransparency = 1
foot.Font = Enum.Font.Gotham
foot.TextSize = 10
foot.TextColor3 = Color3.fromRGB(115, 128, 152)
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
            hideAllMarkers()
        else
            root.Visible = State.MenuOpen
            if State.MenuOpen then
                rootScale.Scale = 0.88
                TweenService:Create(rootScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            end
        end
        applySafeVisuals()
    elseif inp.KeyCode == Enum.KeyCode.RightShift then
        if State.StealthHidden then return end
        State.MenuOpen = not State.MenuOpen
        if State.MenuOpen then
            root.Visible = true
            rootScale.Scale = 0.88
            TweenService:Create(rootScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        else
            TweenService:Create(rootScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
            task.delay(0.17, function() if not State.MenuOpen and State.Alive then root.Visible = false end end)
        end
    end
end)

-- ==========================================
-- Lightweight Periodic World Scan (0.45s) + Smooth 2D Projection
-- ==========================================
local scanAcc = 0.5
Conns.render = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive then return end
    if State.Fullbright or State.NoFog then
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
        end
    end

    if not State.MasterOn or State.StealthHidden then
        return
    end

    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    local maxD = State.MaxDist

    local visibleBatch = {}
    for _, item in ipairs(TrackedItems) do
        local pos = item.staticPos or getPartOrPivotPos(item.inst)
        if pos then
            local dist = (pos - camPos).Magnitude
            if dist <= maxD then
                local screenPt, onScreen = cam:WorldToViewportPoint(pos + Vector3.new(0, item.yOffset or 3, 0))
                if onScreen and screenPt.Z > 0 then
                    table.insert(visibleBatch, {
                        item = item,
                        x = screenPt.X,
                        y = screenPt.Y,
                        dist = dist,
                        score = (item.priority or 1) * 10000 - dist,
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

        local hasHp = (it.hpPct ~= nil)
        if hasHp then
            mk.hpBg.Visible = true
            mk.hpFill.Size = UDim2.new(it.hpPct, 0, 1, 0)
            mk.hpFill.BackgroundColor3 = hpColorForPct(it.hpPct)
        else
            mk.hpBg.Visible = false
        end

        if it.torporPct then
            mk.barBg.Visible = true
            mk.barBg.Position = UDim2.new(0.5, 0, 0, hasHp and 41 or 35)
            mk.barFill.Size = UDim2.new(it.torporPct, 0, 1, 0)
        else
            mk.barBg.Visible = false
        end
    end
    for i = used + 1, MAX_MARKERS do
        MarkerPool[i].holder.Visible = false
    end
end)

applySafeVisuals()
pcall(refreshWorldCache)
