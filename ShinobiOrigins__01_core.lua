-- Shinobi Origins Core & Auto Roll Engine (by KoYoX)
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
    VERSION = "v3.1.0",
    PLACE_ID = 134359460940511,
    FastDelay = 0.18,
    RetryDelay = 0.50,
    AnswerTimeout = 6.0,
    Kinds = { "bloodline", "element" },
    KindLabels = {
        bloodline = "Bloodline",
        element = "Element",
    },
    RarityOrder = {
        common = 1,
        uncommon = 2,
        rare = 3,
        epic = 4,
        legendary = 5,
        mythic = 6,
    },
    RarityHex = {
        common = "#94A3B8",
        uncommon = "#4ADE80",
        rare = "#38BDF8",
        epic = "#C084FC",
        legendary = "#FBBF24",
        mythic = "#FB7185",
    },
    RarityColors = {
        common = Color3.fromRGB(100, 116, 139),
        uncommon = Color3.fromRGB(34, 197, 94),
        rare = Color3.fromRGB(14, 165, 233),
        epic = Color3.fromRGB(168, 85, 247),
        legendary = Color3.fromRGB(245, 158, 11),
        mythic = Color3.fromRGB(244, 63, 94),
    },
}

local State = {
    Alive = true,
    -- Auto Roll State
    AutoRollEnabled = false,
    IsRolling = false,
    RollMode = "Bloodline",     -- "Bloodline" | "Element" | "Both"
    StopCondition = "Or",       -- "Or" | "NameOnly" | "RarityOnly"
    FastMode = true,
    AutoOpenCustomize = true,
    AutoSelectSlotUi = true,
    SkipMatchedSlots = true,
    SelectedSlots = {
        bloodline = { [1] = true, [2] = false, [3] = false, [4] = false },
        element   = { [1] = true, [2] = false, [3] = false, [4] = false },
    },
    MinRarity = {
        bloodline = "mythic",
        element   = "legendary",
    },
    TargetNames = {
        bloodline = {
            akuma_itochi = true,
            akuma_sazuke = true,
        },
        element = {
            lightning = true,
        },
    },

    -- Auto Farm State
    Farm = {
        Enabled = false,
        IsRunning = false,
        Mode = "Quest",           -- "Quest" | "Boss" | "Kuromu" | "Training" | "NearestMob"
        FollowGamePointer = true, -- Follow game's recommended quest / mission_marker first
        QuestRank = "Best",       -- "Best" | "F" | "E" | "D" | "C" | "B" | "A" | "S"
        BossTarget = "Any",       -- "Any" | boss id
        AttackPosition = "Behind", -- "Behind" | "Above" | "Below" | "Front"
        HeightOffset = 6.5,       -- Vertical offset for Above / Below attack position
        NoClip = true,            -- Walk through walls/buildings/trees smoothly
        AutoAttack = true,
        UseWeapon = false,        -- Equip weapon if owned, else fists
        AutoLockOn = true,        -- Silent Aim (aim.point hook) + visual lock-on ring
        UseSkills = true,
        SmartSkillSpacing = true, -- Ranged skills step back, close skills dash in
        RangedDist = 16,          -- Casting distance for ranged skills
        AutoChakra = true,
        AutoSubstitute = true,    -- Auto escape stun with Substitution Jutsu
        AutoMode = false,         -- Auto activate Bloodline Mode / Awakening
        AntiStun = true,          -- Anti-Knockback / Anti-Ragdoll bypass
        ExtendedHitM1 = true,     -- Reliable melee hit registration from Above/Below/Behind
        BypassSkillCD = false,    -- Client cooldown reset (COOLDOWN.enforce = false)
        BossEsp = false,          -- Boss & Kuromu ESP overlay
        AutoRepeatQuest = true,
        SkipCollectQuests = false,
        AutoClaimRewards = true,  -- Auto claim Daily & Playtime rewards
        MoveSpeed = 72,           -- Safe under anticheat.MOVEMENT.rate (90)
        AttackRange = 3.4,        -- Horizontal distance for Behind / Front
        MinChakraPct = 0.25,
        AutoStat = false,
        StatTarget = "strength",  -- "strength" | "weapon" | "power" | "defense" | "stamina"
        TaskText = "Ready to Farm",
        Kills = 0,
        QuestsDone = 0,
    },

    -- Shared Config / Webhook
    WebhookUrl = "",
    WebhookOnTarget = true,
    WebhookOnRare = true,
    AntiAfk = true,
    AutoHotReload = true,

    -- Live session telemetry (Roll)
    SessionRolls = 0,
    CurrentTaskText = "Ready",
    History = {},
}

local Conns = {}
local UI = {}
local Fn = {}

S.Cfg = Cfg
S.State = State
S.Conns = Conns
S.UI = UI
S.Fn = Fn

local function safeRequire(inst)
    if not inst then return nil end
    local ok, mod = pcall(require, inst)
    return ok and mod or nil
end

local sharedFolder = ReplicatedStorage:WaitForChild("shared", 10)
local cfgFolder = sharedFolder and sharedFolder:WaitForChild("config", 10)
local rollsCfg = cfgFolder and safeRequire(cfgFolder:WaitForChild("rolls", 10))
local rarityCfg = cfgFolder and safeRequire(cfgFolder:WaitForChild("rarity", 10))
local questsCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("quests"))
local bossesCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("bosses"))
local kuromuCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("kuromu"))
local combatCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("combat"))
local modesCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("modes"))
local freeRewardsCfg = cfgFolder and safeRequire(cfgFolder:FindFirstChild("free_rewards"))
local knockbackMod = sharedFolder and safeRequire(sharedFolder:FindFirstChild("knockback"))
local networkMod = safeRequire(ReplicatedStorage:FindFirstChild("network"))

local playerScripts = LocalPlayer:WaitForChild("PlayerScripts", 10)
local clientFolder = playerScripts and playerScripts:WaitForChild("client", 10)
local uiFolder = clientFolder and clientFolder:WaitForChild("ui", 10)
local uiState = uiFolder and safeRequire(uiFolder:WaitForChild("state", 10))
local combatClient = clientFolder and safeRequire(clientFolder:FindFirstChild("combat"))
local questNpcsClient = clientFolder and safeRequire(clientFolder:FindFirstChild("quest_npcs"))
local chakraClient = clientFolder and safeRequire(clientFolder:FindFirstChild("chakra"))
local substitutionClient = clientFolder and safeRequire(clientFolder:FindFirstChild("substitution"))
local aimClient = clientFolder and safeRequire(clientFolder:FindFirstChild("aim"))
local lockOnClient = clientFolder and safeRequire(clientFolder:FindFirstChild("lock_on"))

S.Modules = {
    rolls = rollsCfg,
    rarity = rarityCfg,
    quests = questsCfg,
    bosses = bossesCfg,
    kuromu = kuromuCfg,
    combatCfg = combatCfg,
    modes = modesCfg,
    free_rewards = freeRewardsCfg,
    knockback = knockbackMod,
    network = networkMod,
    uiState = uiState,
    combatClient = combatClient,
    questNpcsClient = questNpcsClient,
    chakraClient = chakraClient,
    substitutionClient = substitutionClient,
    aimClient = aimClient,
    lockOnClient = lockOnClient,
}

-- Smart default slot selection: pick the player's currently selected open slot (if not hot-reloading)
if not (env and type(env.__SO_HOT_STATE) == "table") and uiState and uiState.rolls then
    local okR, rs = pcall(uiState.rolls)
    if okR and type(rs) == "table" then
        for _, kind in ipairs(Cfg.Kinds) do
            local book = rs[kind]
            if type(book) == "table" and type(book.selected) == "number" and book.open and book.open[book.selected] then
                State.SelectedSlots[kind] = {
                    [1] = (book.selected == 1),
                    [2] = (book.selected == 2),
                    [3] = (book.selected == 3),
                    [4] = (book.selected == 4),
                }
            end
        end
    end
end

-- Anti-AFK Listener
Conns.antiAfk = LocalPlayer.Idled:Connect(function()
    if not State.Alive or not State.AntiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
end)

-- Helpers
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

function Fn.getRarityOrder(rarityId)
    local r = tostring(rarityId or "common"):lower()
    if rarityCfg and rarityCfg.get then
        local ok, info = pcall(rarityCfg.get, r)
        if ok and type(info) == "table" and type(info.order) == "number" then
            return info.order
        end
    end
    return Cfg.RarityOrder[r] or 1
end

function Fn.getRarityLabel(rarityId)
    local r = tostring(rarityId or "common"):lower()
    if r == "off" then return "Off" end
    if rarityCfg and rarityCfg.get then
        local ok, info = pcall(rarityCfg.get, r)
        if ok and type(info) == "table" and info.label then
            return tostring(info.label)
        end
    end
    return r:sub(1, 1):upper() .. r:sub(2)
end

function Fn.getEntryInfo(kind, id)
    if not id or id == "" or not rollsCfg or not rollsCfg.get then
        return nil
    end
    local ok, info = pcall(rollsCfg.get, kind, id)
    return (ok and type(info) == "table") and info or nil
end

function Fn.getRollsState()
    if not uiState or not uiState.rolls then return nil end
    local ok, data = pcall(uiState.rolls)
    return (ok and type(data) == "table") and data or nil
end

function Fn.isLucky(kind)
    if not uiState or not uiState.lucky then return false end
    local ok, v = pcall(uiState.lucky, kind)
    return ok and v == true
end

function Fn.getLuckLeft()
    if not uiState or not uiState.luck_left then return 0 end
    local ok, v = pcall(uiState.luck_left)
    return (ok and type(v) == "number") and v or 0
end

function Fn.formatDuration(sec)
    sec = math.max(0, math.floor(sec or 0))
    if sec >= 3600 then
        return string.format("%dh %02dm", sec // 3600, (sec % 3600) // 60)
    elseif sec >= 60 then
        return string.format("%d:%02d", sec // 60, sec % 60)
    end
    return string.format("%ds", sec)
end

function Fn.getCatalog(kind)
    local list = {}
    if not rollsCfg or not rollsCfg.list then return list end
    local ok, raw = pcall(rollsCfg.list, kind)
    if not ok or type(raw) ~= "table" then return list end

    local isLucky = Fn.isLucky(kind)
    for _, item in ipairs(raw) do
        local isRollable = true
        if rollsCfg.rollable then
            local okR, r = pcall(rollsCfg.rollable, kind, item.id)
            if okR then isRollable = (r == true) end
        end
        local baseChance, luckyChance = 0, 0
        if rollsCfg.chance_of then
            local okC1, c1 = pcall(rollsCfg.chance_of, kind, item.id, false)
            if okC1 and type(c1) == "number" then baseChance = c1 end
            local okC2, c2 = pcall(rollsCfg.chance_of, kind, item.id, true)
            if okC2 and type(c2) == "number" then luckyChance = c2 end
        end
        table.insert(list, {
            id = item.id,
            kind = kind,
            name = item.name or item.id,
            kanji = item.kanji or "",
            rarity = item.rarity or "common",
            rarityOrder = Fn.getRarityOrder(item.rarity),
            rollable = isRollable,
            baseChance = baseChance,
            luckyChance = luckyChance,
            currentChance = isLucky and luckyChance or baseChance,
            description = item.description or "",
        })
    end

    table.sort(list, function(a, b)
        if a.rarityOrder ~= b.rarityOrder then
            return a.rarityOrder > b.rarityOrder
        end
        if a.baseChance ~= b.baseChance then
            return a.baseChance < b.baseChance
        end
        return a.name < b.name
    end)

    return list
end

function Fn.isIdMatched(kind, itemId)
    if not itemId or itemId == "" then
        return false, nil
    end
    local info = Fn.getEntryInfo(kind, itemId)
    local rar = (info and info.rarity) or "common"
    local rarOrder = Fn.getRarityOrder(rar)

    local nameHit = (State.TargetNames[kind] and State.TargetNames[kind][itemId] == true) or false
    local minRar = State.MinRarity[kind] or "off"
    local rarHit = (minRar ~= "off") and (rarOrder >= Fn.getRarityOrder(minRar)) or false

    local cond = State.StopCondition or "Or"
    if cond == "NameOnly" then
        return nameHit, (nameHit and "Target Name Match" or nil)
    elseif cond == "RarityOnly" then
        return rarHit, (rarHit and (Fn.getRarityLabel(rar) .. "+ Rarity") or nil)
    else
        if nameHit then
            return true, "Target Name Match"
        elseif rarHit then
            return true, Fn.getRarityLabel(rar) .. "+ Rarity"
        end
        return false, nil
    end
end

function Fn.isSlotMatched(kind, slotIdx)
    local rs = Fn.getRollsState()
    local book = rs and rs[kind]
    if not book or not book.slots then return false, nil end
    return Fn.isIdMatched(kind, book.slots[slotIdx])
end

function Fn.countSelectedTargets(kind)
    local n = 0
    local map = State.TargetNames[kind]
    if type(map) == "table" then
        for _, v in pairs(map) do
            if v == true then n = n + 1 end
        end
    end
    return n
end

function Fn.hasAnyConditionForKind(kind)
    local cond = State.StopCondition or "Or"
    local hasNames = Fn.countSelectedTargets(kind) > 0
    local hasRarity = (State.MinRarity[kind] or "off") ~= "off"
    if cond == "NameOnly" then return hasNames end
    if cond == "RarityOnly" then return hasRarity end
    return hasNames or hasRarity
end

function Fn.pushHistory(kind, slotIdx, itemId, matched)
    local info = Fn.getEntryInfo(kind, itemId)
    local entry = {
        kind = kind,
        slot = slotIdx,
        id = itemId or "?",
        name = (info and info.name) or itemId or "?",
        kanji = (info and info.kanji) or "",
        rarity = (info and info.rarity) or "common",
        matched = matched == true,
        timeStr = os.date("%H:%M:%S"),
    }
    table.insert(State.History, 1, entry)
    while #State.History > 18 do
        table.remove(State.History)
    end
    return entry
end

-- Discord Webhook
function Fn.sendWebhook(title, description, colorHex)
    local url = tostring(State.WebhookUrl or ""):gsub("%s+", "")
    if url == "" or not url:match("^https?://") then return false end

    local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
        or request or http_request or (http and http.request)
    if type(reqFn) ~= "function" then return false end

    local payload = HttpService:JSONEncode({
        username = "Shinobi Origins · KoYoX",
        embeds = {
            {
                title = title,
                description = description,
                color = colorHex or 0xA855F7,
                footer = {
                    text = "Player: " .. (LocalPlayer and LocalPlayer.Name or "Unknown") .. " · by KoYoX",
                },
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

-- Game Actions (Roll & Rewards)
function Fn.openCustomizeTab(kind)
    if not uiState then return end
    pcall(function()
        if uiState.screen() ~= "customize" then
            uiState.open_customize(kind)
        elseif uiState.customize_tab() ~= kind then
            uiState.customize_tab(kind)
        end
    end)
end

function Fn.selectSlot(kind, slotIdx)
    if not uiState or not uiState.send or not uiState.send.roll_select then return false end
    return pcall(uiState.send.roll_select, kind, slotIdx)
end

function Fn.equipFromBag(kind, id)
    if not uiState or not uiState.send or not uiState.send.bag_equip then return false end
    return pcall(uiState.send.bag_equip, kind, id)
end

function Fn.claimFreeLuck()
    if not uiState or not uiState.send or not uiState.send.claim_free_luck then return false end
    local rs = Fn.getRollsState()
    if rs and rs.free_luck == true then
        Fn.notify("2x Luck", "Claiming Free 2x Luck...", 2.5)
        return pcall(uiState.send.claim_free_luck)
    end
    Fn.notify("2x Luck", "Free 2x Luck is unavailable or already claimed.", 2.5)
    return false
end

function Fn.claimDailyReward(silent)
    if not uiState or not uiState.send or not uiState.send.daily_claim then return false end
    local d = uiState.daily and uiState.daily()
    if type(d) == "table" and d.ready == true then
        local ok = pcall(uiState.send.daily_claim)
        if ok and not silent then
            Fn.notify("Daily Reward", "Daily check-in reward claimed!", 2.5)
        end
        return ok
    end
    if not silent then
        Fn.notify("Daily Reward", "Daily reward already claimed or not ready yet.", 2.5)
    end
    return false
end

function Fn.claimReadyPlaytimeRewards(silent)
    if not uiState or not uiState.send or not uiState.send.claim_free_reward then return 0 end
    if not freeRewardsCfg or not freeRewardsCfg.PLAYTIME then return 0 end
    local rs = Fn.getRollsState()
    if not rs then return 0 end
    local claimedMask = tonumber(rs.playtime_claimed) or 0
    local startAt = tonumber(rs.session_start) or 0
    local elapsed = (startAt > 0) and math.max(0, os.time() - startAt) or 0
    local count = 0
    for idx, tier in ipairs(freeRewardsCfg.PLAYTIME) do
        local bitVal = bit32 and bit32.lshift(1, idx - 1) or (2 ^ (idx - 1))
        local already = bit32 and (bit32.band(claimedMask, bitVal) ~= 0) or (math.floor(claimedMask / bitVal) % 2 == 1)
        if not already and elapsed >= (tier.at or 0) then
            local ok = pcall(uiState.send.claim_free_reward, tostring(tier.at or idx))
            if ok then count = count + 1 end
            task.wait(0.12)
        end
    end
    if not silent then
        Fn.notify("Playtime Rewards", count > 0 and ("Claimed " .. tostring(count) .. " playtime reward(s)!") or "No playtime rewards ready to claim.", 3)
    end
    return count
end

-- Auto Roll Engine
local function buildRollQueue()
    local rs = Fn.getRollsState()
    if not rs then return {}, "Game state unavailable" end

    local kindsOrder = (State.RollMode == "Bloodline" and { "bloodline" })
        or (State.RollMode == "Element" and { "element" })
        or { "bloodline", "element" }

    local queue = {}
    local skippedMatched, lockedPicked = 0, 0
    local noTargetKinds = {}

    for _, kind in ipairs(kindsOrder) do
        local book = rs[kind]
        local slotMap = State.SelectedSlots[kind] or {}
        local pickedAny = false
        for slotIdx = 1, (rollsCfg and rollsCfg.SLOTS or 4) do
            if slotMap[slotIdx] == true then
                pickedAny = true
                if book and book.open and book.open[slotIdx] == true then
                    if not Fn.hasAnyConditionForKind(kind) then
                        table.insert(noTargetKinds, Cfg.KindLabels[kind] or kind)
                    elseif State.SkipMatchedSlots and Fn.isSlotMatched(kind, slotIdx) then
                        skippedMatched = skippedMatched + 1
                    else
                        table.insert(queue, { kind = kind, slot = slotIdx })
                    end
                else
                    lockedPicked = lockedPicked + 1
                end
            end
        end
        if not pickedAny and (#kindsOrder == 1) then
            return {}, "Please select at least 1 slot before rolling."
        end
    end

    if #noTargetKinds > 0 and #queue == 0 then
        return {}, "No target (name or rarity) set for " .. noTargetKinds[1] .. "."
    end
    if #queue == 0 then
        if skippedMatched > 0 then
            return {}, "All selected slots already match targets! (Overwrite protection active)"
        elseif lockedPicked > 0 then
            return {}, "Selected slots are locked. Please select unlocked slots (S1-S2)."
        end
        return {}, "Please select slots and targets before starting."
    end
    return queue, nil
end

local rollSessionToken = 0

local function performSingleRoll(kind, slotIdx, myToken)
    local key = string.format("%s:%d", kind, slotIdx)
    local rsBefore = Fn.getRollsState()
    if not rsBefore then return false, "no_state", "Game state unavailable" end
    if (rsBefore.spins or 0) < 1 then
        return false, "no_spins", "Out of spins"
    end

    if State.AutoOpenCustomize then
        Fn.openCustomizeTab(kind)
    end
    if State.AutoSelectSlotUi then
        local book = rsBefore[kind]
        if book and book.selected ~= slotIdx then
            Fn.selectSlot(kind, slotIdx)
            task.wait(0.06)
        end
    end

    local prevAnswers = (uiState.roll_answers and uiState.roll_answers[key]) or 0
    local prevReveal = uiState.reveal_of and uiState.reveal_of(kind, slotIdx) or nil
    local prevNotice = uiState.notice and uiState.notice() or nil
    local prevNoticeAt = (type(prevNotice) == "table" and prevNotice.at) or 0
    local prevSpins = rsBefore.spins or 0

    local okFire, fireErr = pcall(uiState.send.roll_request, kind, slotIdx)
    if not okFire then
        return false, "send_err", "Failed to send roll request: " .. tostring(fireErr)
    end

    local t0 = os.clock()
    while State.Alive and State.AutoRollEnabled and rollSessionToken == myToken do
        local curAnswers = (uiState.roll_answers and uiState.roll_answers[key]) or 0
        if curAnswers > prevAnswers then break end
        if (os.clock() - t0) >= Cfg.AnswerTimeout then
            return false, "timeout", "Server response timed out"
        end
        task.wait(0.04)
    end

    if not State.Alive or not State.AutoRollEnabled or rollSessionToken ~= myToken then
        return false, "stopped", "Roll stopped"
    end

    task.wait(0.06)
    local curReveal = uiState.reveal_of and uiState.reveal_of(kind, slotIdx) or nil
    local curNotice = uiState.notice and uiState.notice() or nil

    if curReveal ~= nil and curReveal ~= prevReveal then
        local waitRs = os.clock()
        while (os.clock() - waitRs) < 0.45 do
            local rsNow = Fn.getRollsState()
            if rsNow and ((rsNow.spins or 0) < prevSpins or (rsNow[kind] and rsNow[kind].slots[slotIdx] == curReveal.result)) then
                break
            end
            task.wait(0.04)
        end
        return true, "ok", curReveal.result
    end

    if type(curNotice) == "table" and (curNotice.at or 0) > prevNoticeAt and curNotice.error == true then
        local msg = tostring(curNotice.text or "Roll Error")
        if msg == "" then return false, "retry", "" end
        return false, "server_error", msg
    end

    return false, "retry", ""
end

function Fn.stopAutoRoll(reason, silent)
    rollSessionToken = rollSessionToken + 1
    State.AutoRollEnabled = false
    State.IsRolling = false
    State.CurrentTaskText = reason or "Stopped"
    if not silent and reason and reason ~= "" then
        Fn.notify("Auto Roll", reason, 3.5)
    end
    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
    if Fn.syncToggleUi then pcall(Fn.syncToggleUi) end
end

function Fn.startAutoRoll(silent)
    if State.IsRolling then return end
    local initialQueue, qErr = buildRollQueue()
    if #initialQueue == 0 then
        State.AutoRollEnabled = false
        State.CurrentTaskText = qErr or "Unable to start rolling"
        if not silent then Fn.notify("Auto Roll", State.CurrentTaskText, 4) end
        if Fn.syncToggleUi then pcall(Fn.syncToggleUi) end
        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
        return
    end

    rollSessionToken = rollSessionToken + 1
    local myToken = rollSessionToken
    State.AutoRollEnabled = true
    State.IsRolling = true
    if Fn.syncToggleUi then pcall(Fn.syncToggleUi) end

    task.spawn(function()
        local retryStreak = 0
        while State.Alive and State.AutoRollEnabled and rollSessionToken == myToken do
            local queue, errMsg = buildRollQueue()
            if #queue == 0 then
                Fn.stopAutoRoll(errMsg or "All targets obtained!", false)
                break
            end

            local target = queue[1]
            local kind, slotIdx = target.kind, target.slot
            local kindShort = (kind == "bloodline") and "Bloodline" or "Element"
            State.CurrentTaskText = string.format("Rolling %s Slot %d...", kindShort, slotIdx)
            if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

            local ok, code, detail = performSingleRoll(kind, slotIdx, myToken)
            if not State.Alive or not State.AutoRollEnabled or rollSessionToken ~= myToken then
                break
            end

            if ok then
                retryStreak = 0
                State.SessionRolls = State.SessionRolls + 1
                local rolledId = tostring(detail or "")
                local matched, matchReason = Fn.isIdMatched(kind, rolledId)
                local hist = Fn.pushHistory(kind, slotIdx, rolledId, matched)
                local rarOrder = Fn.getRarityOrder(hist.rarity)

                if matched then
                    local msg = string.format(
                        "Obtained %s [%s] (%s Slot %d) — %s",
                        hist.name, Fn.getRarityLabel(hist.rarity), kindShort, slotIdx, tostring(matchReason or "Target Matched")
                    )
                    Fn.notify("🎯 Target Obtained!", msg, 6)
                    if State.WebhookOnTarget then
                        Fn.sendWebhook("🎯 Shinobi Origins · Target Obtained!", msg, 0x22C55E)
                    end
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                    task.wait(0.25)
                else
                    if rarOrder >= 5 and State.WebhookOnRare then
                        local rareMsg = string.format(
                            "Rolled %s [%s] (%s Slot %d) (Does not meet stop condition)",
                            hist.name, Fn.getRarityLabel(hist.rarity), kindShort, slotIdx
                        )
                        Fn.sendWebhook("✨ Shinobi Origins · Rare Drop", rareMsg, 0xF59E0B)
                    end
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

                    if State.FastMode then
                        task.wait(Cfg.FastDelay)
                    else
                        local animStart = os.clock()
                        while State.Alive and State.AutoRollEnabled and rollSessionToken == myToken do
                            local spinning = uiState.spinning and uiState.spinning(kind, slotIdx)
                            if not spinning or (os.clock() - animStart) > 9.0 then break end
                            task.wait(0.1)
                        end
                        task.wait(0.25)
                    end
                end
            elseif code == "retry" or code == "timeout" then
                retryStreak = retryStreak + 1
                if retryStreak >= 25 then
                    Fn.stopAutoRoll("Server cooldown persisted too long; paused.", false)
                    break
                end
                task.wait(Cfg.RetryDelay)
            elseif code == "no_spins" then
                if State.WebhookOnTarget then
                    Fn.sendWebhook("⚠️ Shinobi Origins · Out of Spins", "Spins depleted. Auto Roll stopped automatically.", 0xEF4444)
                end
                Fn.stopAutoRoll("Out of spins! Auto Roll stopped.", false)
                break
            else
                Fn.stopAutoRoll(detail or "Auto Roll stopped due to an error.", false)
                break
            end
        end
    end)
end

-- Auto Hot-Reload Watcher (watches ShinobiOrigins/build.txt)
local baseBuildStamp = tostring(S.BuildStamp or "1")
task.spawn(function()
    while State.Alive do
        task.wait(2.0)
        if not State.Alive then break end
        if State.AutoHotReload and S.BASE and readfile and isfile and isfile(S.BASE .. "build.txt") then
            local okB, b = pcall(readfile, S.BASE .. "build.txt")
            local curStamp = (okB and type(b) == "string") and b:gsub("%s+", "") or baseBuildStamp
            if curStamp ~= "" and curStamp ~= baseBuildStamp then
                env.__SO_HOT_STATE = {
                    AutoRollEnabled = State.AutoRollEnabled,
                    RollMode = State.RollMode,
                    StopCondition = State.StopCondition,
                    FastMode = State.FastMode,
                    AutoOpenCustomize = State.AutoOpenCustomize,
                    AutoSelectSlotUi = State.AutoSelectSlotUi,
                    SkipMatchedSlots = State.SkipMatchedSlots,
                    SelectedSlots = State.SelectedSlots,
                    MinRarity = State.MinRarity,
                    TargetNames = State.TargetNames,
                    Farm = State.Farm,
                    WebhookUrl = State.WebhookUrl,
                    WebhookOnTarget = State.WebhookOnTarget,
                    WebhookOnRare = State.WebhookOnRare,
                    AntiAfk = State.AntiAfk,
                    AutoHotReload = State.AutoHotReload,
                    SessionRolls = State.SessionRolls,
                    History = State.History,
                }
                local loaderPath = S.BASE .. "loader.lua"
                if loadfile and isfile(loaderPath) then
                    local okLoad, fn = pcall(loadfile, loaderPath)
                    if okLoad and type(fn) == "function" then
                        pcall(fn)
                        break
                    else
                        env.__SO_HOT_STATE = nil
                    end
                end
            end
        end
    end
end)

-- Shutdown Cleanup
function Fn.shutdown()
    if not State.Alive then return end
    State.Alive = false
    rollSessionToken = rollSessionToken + 1
    State.AutoRollEnabled = false
    State.IsRolling = false
    if Fn.stopAutoFarm then pcall(Fn.stopAutoFarm, nil, true) end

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
end

if env then
    env.__SO_SHUTDOWN = Fn.shutdown
end
