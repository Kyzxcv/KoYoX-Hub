-- +1 Bizarre Stand Forge Core Module (by KoYoX)
local S = ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local guiParent
do
    local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
    guiParent = (okGh and gh) or (LocalPlayer and LocalPlayer:FindFirstChild("PlayerGui")) or CoreGui
end

S.Players = Players
S.ReplicatedStorage = ReplicatedStorage
S.CollectionService = CollectionService
S.HttpService = HttpService
S.RunService = RunService
S.TweenService = TweenService
S.UserInputService = UserInputService
S.CoreGui = CoreGui
S.Stats = Stats
S.VirtualUser = VirtualUser
S.LocalPlayer = LocalPlayer
S.guiParent = guiParent
S.env = env

local Cfg = {
    VERSION = "v1.0.0",
    PLACE_ID = 82792628252709,
    QualityNames = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" },
    QualityColors = {
        [1] = Color3.fromRGB(148, 163, 184),
        [2] = Color3.fromRGB(34, 197, 94),
        [3] = Color3.fromRGB(14, 165, 233),
        [4] = Color3.fromRGB(168, 85, 247),
        [5] = Color3.fromRGB(245, 158, 11),
        [6] = Color3.fromRGB(244, 63, 94),
    },
}

local State = {
    Alive = true,

    -- Stage & Mob Farm
    AutoStageFarm = false,
    AutoMobFarm = false,
    StageMode = "FarthestAffordable", -- "FarthestAffordable" | "SelectedStage" | "PushNext"
    TargetStage = 1,
    FallbackAffordable = true,          -- If SelectedStage lacks Gold, warp to farthest affordable stage instead
    AutoTravelWorld = true,
    DoorCampFarm = true,                -- Warp behind front door (N+1) so mobs walk to us safely
    DoorBehindOffset = 4.5,             -- Studs behind door N+1
    AutoAdvanceNextStage = true,        -- After clearing stage N, collect drops & enter N+1 automatically
    FastAttack = true,                  -- Fastest server-accepted punch & skill cadence
    AutoUseInstaKillToken = false,      -- Only fires Events.stage.instaKill if player owns tokens (> 0)
    NoClip = true,
    AttackRange = 4.2,
    MoveSpeed = 68,
    UseSpecial = true,
    UseUltimate = true,
    HuntNonOwnedMobs = false,

    -- Auto Train
    AutoTrain = false,
    TrainMode = "BestUnlocked",         -- "BestUnlocked" | "SpecificTier"
    TargetTrainTier = 1,                -- 1..10 inside current world
    TrainUseAbilities = false,

    -- Auto Rebirth
    AutoRebirth = false,

    -- Auto Best Title (Power while Training, Damage/Gold while Fighting)
    AutoEquipBestTitle = true,
    CombatTitlePref = "Damage",         -- "Damage" | "Gold" | "SmartDmgGold"

    -- Rare Item Collector
    AutoCollectRare = true,             -- Enabled by default so drops don't get missed!
    MinCollectRank = 3,                 -- 1=All, 2=Uncommon+, 3=Rare+, 4=Epic+, 5=Legendary+ (Leg+Mythic), 6=Mythic
    CollectWhenFullSwap = true,
    AutoSellBelowRank = false,          -- Sell carried fragments strictly below MinCollectRank when back in lobby
    AutoClaimIndex = false,

    -- Auto Instant Forge (strictly 10 pieces of the SAME rarity, max 4 distinct stacks)
    AutoForge = false,
    ForgeQualities = {
        Common = false,
        Uncommon = false,
        Rare = false,
        Epic = false,
        Legendary = true,
        Mythic = true,
    },
    SessionForges = 0,
    ForgeLog = {},

    -- System & Webhook
    WebhookUrl = "",
    WebhookOnMythicLeg = true,
    WebhookOnRebirth = false,
    AntiAfk = true,
    AutoHotReload = true,

    -- Live Telemetry
    TaskText = "Ready",
    SessionKills = 0,
    SessionRebirths = 0,
    SessionCollected = 0,
    DropLog = {},
}

local Conns = {}
local UI = {}
local Fn = {}

S.Cfg = Cfg
S.State = State
S.Conns = Conns
S.UI = UI
S.Fn = Fn

-- Resolve TS Modules safely
local tsFolder = ReplicatedStorage:WaitForChild("TS", 10)
local cfgFolder = tsFolder and tsFolder:WaitForChild("config", 10)
local storeFolder = tsFolder and tsFolder:WaitForChild("store", 10)

local function reqSafe(inst)
    if not inst then return nil end
    local ok, mod = pcall(require, inst)
    return ok and mod or nil
end

local stagesCfg   = reqSafe(cfgFolder and cfgFolder:FindFirstChild("stages"))
local tpCfg       = reqSafe(cfgFolder and cfgFolder:FindFirstChild("stage-teleport"))
local worldsCfg   = reqSafe(cfgFolder and cfgFolder:FindFirstChild("worlds"))
local trainCfg    = reqSafe(cfgFolder and cfgFolder:FindFirstChild("training"))
local rebirthCfg  = reqSafe(cfgFolder and cfgFolder:FindFirstChild("rebirth"))
local fragsCfg    = reqSafe(cfgFolder and cfgFolder:FindFirstChild("fragments"))
local backpackCfg = reqSafe(cfgFolder and cfgFolder:FindFirstChild("backpack"))
local upgradesCfg = reqSafe(cfgFolder and cfgFolder:FindFirstChild("upgrades"))
local titlesCfg   = reqSafe(cfgFolder and cfgFolder:FindFirstChild("titles"))
local forgeCfg    = reqSafe(cfgFolder and cfgFolder:FindFirstChild("forge"))
local clientStore = reqSafe(storeFolder and storeFolder:FindFirstChild("client"))
local netMod      = reqSafe(LocalPlayer:WaitForChild("PlayerScripts", 10) and LocalPlayer.PlayerScripts:FindFirstChild("TS") and LocalPlayer.PlayerScripts.TS:FindFirstChild("network"))
local Events      = netMod and netMod.Events or nil

S.Mods = {
    stages = stagesCfg,
    tp = tpCfg,
    worlds = worldsCfg,
    training = trainCfg,
    rebirth = rebirthCfg,
    fragments = fragsCfg,
    backpack = backpackCfg,
    upgrades = upgradesCfg,
    titles = titlesCfg,
    forge = forgeCfg,
    clientStore = clientStore,
    Events = Events,
}

-- Initialize TargetStage cleanly to bestStage
do
    local okC, cData = pcall(function() return clientStore and clientStore.client() end)
    if okC and type(cData) == "table" and tonumber(cData.bestStage) and tonumber(cData.bestStage) >= 1 then
        State.TargetStage = math.clamp(tonumber(cData.bestStage), 1, (stagesCfg and stagesCfg.STAGE_COUNT) or 63)
    end
end

-- Anti-AFK
Conns.antiAfk = LocalPlayer.Idled:Connect(function()
    if not State.Alive or not State.AntiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
end)

-- Formatters & Data Getters
function Fn.formatCompact(num)
    num = tonumber(num) or 0
    if num >= 1e12 then return string.format("%.2fT", num / 1e12)
    elseif num >= 1e9 then return string.format("%.2fB", num / 1e9)
    elseif num >= 1e6 then return string.format("%.2fM", num / 1e6)
    elseif num >= 1e3 then return string.format("%.1fK", num / 1e3)
    end
    return tostring(math.floor(num + 0.5))
end

function Fn.notify(title, content, dur)
    if S.WindUI and S.WindUI.Notify then
        pcall(function()
            S.WindUI:Notify({
                Title = tostring(title or "KoYoX"),
                Content = tostring(content or ""),
                Duration = dur or 3.5,
            })
        end)
    end
end

function Fn.sendWebhook(title, desc, colorHex)
    local url = tostring(State.WebhookUrl or ""):gsub("%s+", "")
    if url == "" or not url:match("^https?://") then return false end
    local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request))) or request or http_request or (http and http.request)
    if type(reqFn) ~= "function" then return false end

    local payload = HttpService:JSONEncode({
        username = "Bizarre Stand Forge · KoYoX",
        embeds = {
            {
                title = title,
                description = desc,
                color = colorHex or 0xA855F7,
                footer = { text = "Player: " .. (LocalPlayer and LocalPlayer.Name or "?") .. " · by KoYoX" },
                timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
            },
        },
    })
    task.spawn(function()
        pcall(reqFn, {
            Url = url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = payload,
        })
    end)
    return true
end

function Fn.getClientData()
    if not clientStore or not clientStore.client then return nil end
    local ok, data = pcall(clientStore.client)
    return (ok and type(data) == "table") and data or nil
end

function Fn.getStats()
    local cData = Fn.getClientData()
    local res = cData and cData.resources or {}
    local ls = LocalPlayer and LocalPlayer:FindFirstChild("leaderstats")
    local function pickRes(name, attrFallback)
        if res[name] ~= nil then return tonumber(res[name]) or 0 end
        local child = ls and ls:FindFirstChild(name)
        if child then return tonumber(child.Value) or 0 end
        return attrFallback or 0
    end
    local rebirths = pickRes("Rebirths", 0)
    local reqLvl = (rebirthCfg and rebirthCfg.getRebirthLevel and rebirthCfg.getRebirthLevel(rebirths)) or (10 + 2 * rebirths)
    return {
        Gold = pickRes("Gold", 0),
        Power = pickRes("Power", 0),
        Level = pickRes("Level", 1),
        Rebirths = rebirths,
        Cash = pickRes("Cash", 0),
        RequiredRebirthLevel = reqLvl,
        BestStage = (cData and tonumber(cData.bestStage)) or 0,
        CurWorld = tonumber(LocalPlayer:GetAttribute("World")) or (cData and tonumber(cData.world)) or 1,
        StageActive = tonumber(LocalPlayer:GetAttribute("StageActive")) or 0,
        StageWave = tonumber(LocalPlayer:GetAttribute("StageWave")) or 0,
        StageWaves = tonumber(LocalPlayer:GetAttribute("StageWaves")) or 0,
        StageCleared = tonumber(LocalPlayer:GetAttribute("StageCleared")) or 0,
        EnemiesLeft = tonumber(LocalPlayer:GetAttribute("EnemiesLeft")) or 0,
        EquippedStand = tostring(LocalPlayer:GetAttribute("EquippedStand") or "None"),
        EquippedTitle = tostring((cData and cData.equippedTitle) or "None"),
    }
end

local lastTitleEquipAt = 0
local lastTitleEquipId = nil

function Fn.getBestTitleForStat(statKey)
    if not titlesCfg or not titlesCfg.TITLES then return nil end
    local cData = Fn.getClientData()
    if not cData then return nil end

    local unlocked = nil
    if titlesCfg.getUnlockedTitles then
        local okU, u = pcall(titlesCfg.getUnlockedTitles, cData)
        if okU and type(u) == "table" then unlocked = u end
    end
    if not unlocked then return nil end

    local bestObj, bestMain, bestTotal = nil, -1, -1
    for id, isUnl in pairs(unlocked) do
        if isUnl then
            local tObj = titlesCfg.TITLES[id]
            if tObj and type(tObj.bonus) == "table" then
                local mainVal = tonumber(tObj.bonus[statKey]) or 0
                local totVal = (tonumber(tObj.bonus.Power) or 0) + (tonumber(tObj.bonus.Damage) or 0) + (tonumber(tObj.bonus.Gold) or 0)
                if mainVal > bestMain or (mainVal == bestMain and totVal > bestTotal) then
                    bestObj = tObj
                    bestMain = mainVal
                    bestTotal = totVal
                end
            end
        end
    end
    return bestObj
end

function Fn.equipBestTitleFor(statKey, force)
    if not force and not State.AutoEquipBestTitle then return nil end
    if not Events or not Events.titles or not Events.titles.equip then return nil end
    local best = Fn.getBestTitleForStat(statKey)
    if not best then return nil end

    local cData = Fn.getClientData()
    local curId = cData and cData.equippedTitle
    if curId == best.id then return best end

    local now = os.clock()
    if not force and lastTitleEquipId == best.id and (now - lastTitleEquipAt) < 1.5 then
        return best
    end
    lastTitleEquipAt = now
    lastTitleEquipId = best.id
    local targetId = best.id
    task.spawn(function()
        pcall(function() Events.titles.equip:fire(targetId) end)
    end)
    return best
end

function Fn.getStageCount()
    return (stagesCfg and stagesCfg.STAGE_COUNT) or 63
end

function Fn.getStageName(stageNum)
    if stagesCfg and stagesCfg.STAGES and stagesCfg.STAGES[stageNum] then
        local info = stagesCfg.STAGES[stageNum]
        local bossStr = (info.boss and info.boss.name) and (" [Boss: " .. info.boss.name .. "]") or ""
        return tostring(info.name or ("Stage " .. stageNum)) .. bossStr
    end
    return "Stage " .. tostring(stageNum)
end

function Fn.getStageWorld(stageNum)
    if worldsCfg and worldsCfg.getStageWorld then
        local ok, w = pcall(worldsCfg.getStageWorld, stageNum)
        if ok and type(w) == "number" then return w end
    end
    if stageNum <= 21 then return 1
    elseif stageNum <= 42 then return 2
    end
    return 3
end

function Fn.getTeleportCost(stageNum)
    if tpCfg and tpCfg.getTeleportGold then
        local ok, cost = pcall(tpCfg.getTeleportGold, stageNum)
        if ok and type(cost) == "number" then return cost end
    end
    return math.huge
end

function Fn.isStageBeaten(stageNum)
    local st = Fn.getStats()
    return stageNum >= 1 and stageNum <= st.BestStage
end

function Fn.getRequiredRebirths(stageNum)
    if stagesCfg and stagesCfg.STAGE_REBIRTHS and stagesCfg.STAGE_REBIRTHS[stageNum] ~= nil then
        return tonumber(stagesCfg.STAGE_REBIRTHS[stageNum]) or 0
    end
    return 0
end

function Fn.pickFarthestAffordableStage(maxLimit)
    local st = Fn.getStats()
    local limit = math.min(maxLimit or st.BestStage, st.BestStage)
    for s = limit, 1, -1 do
        local cost = Fn.getTeleportCost(s)
        local reqReb = Fn.getRequiredRebirths(s)
        if st.Gold >= cost and st.Rebirths >= reqReb then
            return s, cost
        end
    end
    return nil, 0
end

function Fn.pickWarpTarget()
    local st = Fn.getStats()
    local best = st.BestStage
    if best < 1 then
        return 1, 0, "Free (Stage 1)"
    end

    if State.StageMode == "PushNext" then
        local nextS = math.min(best + 1, Fn.getStageCount())
        return nextS, 0, "Push Next Stage (S" .. nextS .. ")"
    elseif State.StageMode == "SelectedStage" then
        local tgt = math.clamp(tonumber(State.TargetStage) or 1, 1, best)
        local cost = Fn.getTeleportCost(tgt)
        if st.Gold >= cost then
            return tgt, cost, "Selected Stage (S" .. tgt .. ")"
        elseif State.FallbackAffordable then
            local alt, altCost = Fn.pickFarthestAffordableStage(tgt)
            if alt then
                return alt, altCost, "Low Gold for S" .. tgt .. " -> Fallback S" .. alt
            end
        end
        return nil, cost, "Waiting for Gold (" .. Fn.formatCompact(st.Gold) .. "/" .. Fn.formatCompact(cost) .. ")"
    else
        -- FarthestAffordable
        local bestAff, cost = Fn.pickFarthestAffordableStage(best)
        if bestAff then
            return bestAff, cost, "Farthest Affordable (S" .. bestAff .. ")"
        end
        return nil, Fn.getTeleportCost(1), "Need at least " .. Fn.formatCompact(Fn.getTeleportCost(1)) .. " Gold"
    end
end

-- Auto Hot-Reload Watcher (watches BizarreStandForge/build.txt)
local baseBuildStamp = tostring(S.BuildStamp or "1")
task.spawn(function()
    while State.Alive do
        task.wait(2.0)
        if not State.Alive then break end
        if State.AutoHotReload and S.BASE and readfile and isfile and isfile(S.BASE .. "build.txt") then
            local okB, b = pcall(readfile, S.BASE .. "build.txt")
            local curStamp = (okB and type(b) == "string") and b:gsub("%s+", "") or baseBuildStamp
            if curStamp ~= "" and curStamp ~= baseBuildStamp then
                env.__BSF_HOT_STATE = {
                    AutoStageFarm = State.AutoStageFarm,
                    AutoMobFarm = State.AutoMobFarm,
                    StageMode = State.StageMode,
                    TargetStage = State.TargetStage,
                    FallbackAffordable = State.FallbackAffordable,
                    AutoTravelWorld = State.AutoTravelWorld,
                    DoorCampFarm = State.DoorCampFarm,
                    DoorBehindOffset = State.DoorBehindOffset,
                    AutoAdvanceNextStage = State.AutoAdvanceNextStage,
                    FastAttack = State.FastAttack,
                    AutoUseInstaKillToken = State.AutoUseInstaKillToken,
                    NoClip = State.NoClip,
                    AttackRange = State.AttackRange,
                    MoveSpeed = State.MoveSpeed,
                    UseSpecial = State.UseSpecial,
                    UseUltimate = State.UseUltimate,
                    HuntNonOwnedMobs = State.HuntNonOwnedMobs,
                    AutoTrain = State.AutoTrain,
                    TrainMode = State.TrainMode,
                    TargetTrainTier = State.TargetTrainTier,
                    TrainUseAbilities = State.TrainUseAbilities,
                    AutoRebirth = State.AutoRebirth,
                    AutoEquipBestTitle = State.AutoEquipBestTitle,
                    CombatTitlePref = State.CombatTitlePref,
                    AutoCollectRare = State.AutoCollectRare,
                    MinCollectRank = State.MinCollectRank,
                    CollectWhenFullSwap = State.CollectWhenFullSwap,
                    AutoSellBelowRank = State.AutoSellBelowRank,
                    AutoClaimIndex = State.AutoClaimIndex,
                    AutoForge = State.AutoForge,
                    ForgeQualities = State.ForgeQualities,
                    SessionForges = State.SessionForges,
                    ForgeLog = State.ForgeLog,
                    WebhookUrl = State.WebhookUrl,
                    WebhookOnMythicLeg = State.WebhookOnMythicLeg,
                    WebhookOnRebirth = State.WebhookOnRebirth,
                    AntiAfk = State.AntiAfk,
                    AutoHotReload = State.AutoHotReload,
                    SessionKills = State.SessionKills,
                    SessionRebirths = State.SessionRebirths,
                    SessionCollected = State.SessionCollected,
                    DropLog = State.DropLog,
                }
                local loaderPath = S.BASE .. "loader.lua"
                if loadfile and isfile(loaderPath) then
                    local okLoad, fn = pcall(loadfile, loaderPath)
                    if okLoad and type(fn) == "function" then
                        pcall(fn)
                        break
                    else
                        env.__BSF_HOT_STATE = nil
                    end
                end
            end
        end
    end
end)

function Fn.shutdown()
    if not State.Alive then return end
    State.Alive = false
    State.AutoStageFarm = false
    State.AutoMobFarm = false
    State.AutoTrain = false
    State.AutoRebirth = false
    State.AutoCollectRare = false

    for _, c in pairs(Conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Conns)

    if UI.KoYoXHud then
        pcall(function() UI.KoYoXHud:Destroy() end)
        UI.KoYoXHud = nil
    end
    if UI.WindWindow and UI.WindWindow.Destroy then
        pcall(function() UI.WindWindow:Destroy() end)
    end
    if S.WindUI and S.WindUI.ScreenGui then
        pcall(function() S.WindUI.ScreenGui:Destroy() end)
    end
    for _, root in ipairs({ guiParent, CoreGui }) do
        if root then
            for _, ch in ipairs(root:GetChildren()) do
                if ch:IsA("ScreenGui") and (
                    ch.Name == "WindUI"
                    or ch.Name == "WindUI/Notifications"
                    or ch.Name == "WindUI/Dropdowns"
                    or ch.Name == "WindUI/Tooltips"
                    or ch.Name == "BSF_KoYoXHud"
                    or ch.Name == "BSF_KoYoXSplash"
                ) then
                    pcall(function() ch:Destroy() end)
                end
            end
        end
    end
end

if env then
    env.__BSF_SHUTDOWN = Fn.shutdown
end
