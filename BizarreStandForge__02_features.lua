-- +1 Bizarre Stand Forge Features Engine (by KoYoX)
local S = ...

local RunService = S.RunService
local Workspace = workspace
local LocalPlayer = S.LocalPlayer
local State, Conns, Fn = S.State, S.Conns, S.Fn

local Events      = S.Mods and S.Mods.Events
local trainCfg    = S.Mods and S.Mods.training
local fragsCfg    = S.Mods and S.Mods.fragments
local backpackCfg = S.Mods and S.Mods.backpack
local upgradesCfg = S.Mods and S.Mods.upgrades
local forgeCfg    = S.Mods and S.Mods.forge
local tsUtils     = nil
do
    local ts = S.ReplicatedStorage and S.ReplicatedStorage:FindFirstChild("TS")
    local utils = ts and ts:FindFirstChild("utils")
    local lobbies = utils and utils:FindFirstChild("lobbies")
    if lobbies then
        pcall(function() tsUtils = require(lobbies) end)
    end
end

local stageToken = 0
local mobToken   = 0
local trainToken = 0
local lastAttackAt = 0
local lastSpecialAt = 0
local lastUltAt = 0
local lastRebirthAt = 0
local lastWarpAt = 0
local lastSellAt = 0
local isCollectingDrops = false
local pendingDrops = {}
local lastInstaKillStage = 0
local forgeInFlight = false
local forgeSentAt = 0
local lastForgeQual = nil

local FALLBACK_QUAL_RANK = {
    Common = 1,
    Uncommon = 2,
    Rare = 3,
    Epic = 4,
    Legendary = 5,
    Mythic = 6,
}

-- Character Helpers & Noclip
local function getCharParts()
    local char = LocalPlayer and LocalPlayer.Character
    if not char or not char.Parent then return nil, nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp or not hrp:IsA("BasePart") or hum.Health <= 0 then
        return nil, nil, nil
    end
    return char, hum, hrp
end

local function setNoclip(active)
    local char = LocalPlayer and LocalPlayer.Character
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if active then
                if p.CanCollide then p.CanCollide = false end
            elseif p.Name == "HumanoidRootPart" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Torso" or p.Name == "Head" then
                p.CanCollide = true
            end
        end
    end
end

if not Conns.bsfNoclip then
    Conns.bsfNoclip = RunService.Stepped:Connect(function()
        if not State.Alive then return end
        if State.NoClip and (State.AutoStageFarm or State.AutoMobFarm or State.AutoTrain) then
            setNoclip(true)
        end
    end)
end

local function buildTerrainRay()
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = { Workspace.Terrain }
    params.FilterType = Enum.RaycastFilterType.Include
    return params
end

local function getModelPos(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then
        local p = inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChildWhichIsA("BasePart")
        if p then return p.Position end
    end
    return nil
end

local function isAliveEnemy(m)
    if not m or not m.Parent then return false end
    if m:GetAttribute("Spawning") == true or m:GetAttribute("Down") == true then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    local pos = getModelPos(m)
    return hum ~= nil and hum.Health > 0 and pos ~= nil
end

local function moveStepToward(targetPos, stopDist, isCancelledFn)
    local char, hum, hrp = getCharParts()
    if not char or not hrp or not targetPos then return false end

    local terrainRay = buildTerrainRay()
    local lastTick = os.clock()

    while State.Alive do
        if isCancelledFn and isCancelledFn() then return false end
        char, hum, hrp = getCharParts()
        if not char or not hrp then return false end
        if State.NoClip then setNoclip(true) end

        local cur = hrp.Position
        local goal = Vector3.new(targetPos.X, targetPos.Y + 0.4, targetPos.Z)
        local delta = goal - cur
        local flatDist = Vector3.new(delta.X, 0, delta.Z).Magnitude
        if delta.Magnitude <= stopDist or (flatDist <= stopDist and math.abs(delta.Y) <= 6) then
            hrp.AssemblyLinearVelocity = Vector3.zero
            return true
        end

        local now = os.clock()
        local dt = math.clamp(now - lastTick, 0.01, 0.06)
        lastTick = now
        local speed = math.clamp(tonumber(State.MoveSpeed) or 68, 25, 110)
        local stepLen = speed * dt
        local nextPos = (stepLen >= delta.Magnitude) and goal or (cur + delta.Unit * stepLen)

        if Workspace.Terrain then
            local hit = Workspace:Raycast(Vector3.new(nextPos.X, nextPos.Y + 24, nextPos.Z), Vector3.new(0, -80, 0), terrainRay)
            if hit and nextPos.Y < (hit.Position.Y + 2.5) then
                nextPos = Vector3.new(nextPos.X, hit.Position.Y + 2.8, nextPos.Z)
            end
        end

        local lookAt = Vector3.new(goal.X, nextPos.Y, goal.Z)
        if hum and hum.SeatPart == nil then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        if (lookAt - nextPos).Magnitude > 0.05 then
            hrp.CFrame = CFrame.lookAt(nextPos, lookAt)
        else
            hrp.CFrame = CFrame.new(nextPos)
        end

        RunService.Heartbeat:Wait()
    end
    return false
end

-- ==========================================
-- 1. AUTO COLLECT RARE ITEMS & AUTO SELL
-- ==========================================
local function getFragmentMeta(fragId)
    local info = fragsCfg and fragsCfg.FRAGMENTS and fragsCfg.FRAGMENTS[fragId]
    local qual = (info and info.quality) or "Common"
    local qInfo = fragsCfg and fragsCfg.FRAGMENT_QUALITY_INFO and fragsCfg.FRAGMENT_QUALITY_INFO[qual]
    local rank = (qInfo and tonumber(qInfo.rank)) or FALLBACK_QUAL_RANK[qual] or 1
    local name = (info and info.name) or tostring(fragId)
    return name, qual, rank
end

local function pushDropLog(name, qual, rank, picked)
    table.insert(State.DropLog, 1, {
        name = name,
        quality = qual,
        rank = rank,
        picked = picked,
        timeStr = os.date("%H:%M:%S"),
    })
    while #State.DropLog > 14 do
        table.remove(State.DropLog)
    end
end

local function getBackpackStatus()
    local cData = Fn.getClientData()
    local carried = 0
    local worstRank = 0
    local cap = 10
    if backpackCfg and backpackCfg.getCarried then
        local ok, v = pcall(backpackCfg.getCarried, LocalPlayer)
        if ok and type(v) == "number" then carried = v end
    else
        carried = tonumber(LocalPlayer:GetAttribute("RunFragments")) or 0
    end
    if backpackCfg and backpackCfg.getWorstCarriedRank then
        local ok, v = pcall(backpackCfg.getWorstCarriedRank, LocalPlayer)
        if ok and type(v) == "number" then worstRank = v end
    end
    if upgradesCfg and upgradesCfg.getBackpackCapacity and cData then
        local ok, v = pcall(upgradesCfg.getBackpackCapacity, cData)
        if ok and type(v) == "number" and v > 0 then cap = v end
    end
    return carried, cap, worstRank, (carried >= cap)
end

local function triggerNearbyFragmentPrompt(nearPos, maxDist)
    local fpp = (S.env and S.env.fireproximityprompt) or fireproximityprompt
    if type(fpp) ~= "function" then return false end
    local fired = false
    local radius = maxDist or 12
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled and desc.Name ~= "LobbyChestPrompt" then
            if desc.Style == Enum.ProximityPromptStyle.Custom and desc.MaxActivationDistance <= 12 then
                local parentPos = getModelPos(desc.Parent)
                if parentPos and (parentPos - nearPos).Magnitude <= radius then
                    pcall(fpp, desc)
                    fired = true
                end
            end
        end
    end
    return fired
end

function Fn.collectPendingDropsNow(returnCFrame)
    if not State.Alive or not State.AutoCollectRare then return 0 end
    if isCollectingDrops then return 0 end

    local _, _, hrp = getCharParts()
    if not hrp then return 0 end

    local now = os.clock()
    local minRank = math.clamp(tonumber(State.MinCollectRank) or 3, 1, 6)

    -- Build sorted list of ready drops (highest rarity first!)
    local ready = {}
    for i = #pendingDrops, 1, -1 do
        local item = pendingDrops[i]
        if item.collected or item.tries >= 4 or (now - item.createdAt) > 35 then
            table.remove(pendingDrops, i)
        elseif item.rank >= minRank and now >= item.readyAt and item.pos then
            table.insert(ready, item)
        end
    end

    -- Also scan ground ProximityPrompts if MinCollectRank == 1 (All) or no queued drops found
    local groundPrompts = {}
    if #ready == 0 and minRank <= 1 then
        for _, desc in ipairs(Workspace:GetDescendants()) do
            if desc:IsA("ProximityPrompt") and desc.Enabled and desc.Name ~= "LobbyChestPrompt" then
                if desc.Style == Enum.ProximityPromptStyle.Custom and desc.MaxActivationDistance <= 10 then
                    local p = desc.Parent
                    local pPos = getModelPos(p)
                    if pPos and p and not p:IsDescendantOf(Workspace:FindFirstChild("TrainingYard") or Workspace) then
                        -- only pick prompts inside ClientFx / Effects / root parts near arena
                        table.insert(groundPrompts, { prompt = desc, pos = pPos })
                    elseif pPos and p and (p.Name == "Part" or string.find(string.lower(p:GetFullName()), "clientfx") or string.find(string.lower(p:GetFullName()), "effect")) then
                        table.insert(groundPrompts, { prompt = desc, pos = pPos })
                    end
                end
            end
        end
    end

    if #ready == 0 and #groundPrompts == 0 then return 0 end

    table.sort(ready, function(a, b)
        if a.rank ~= b.rank then return a.rank > b.rank end
        return a.createdAt < b.createdAt
    end)

    isCollectingDrops = true
    local pickedCount = 0
    local savedCF = returnCFrame or hrp.CFrame

    local okRun = pcall(function()
        local fpp = (S.env and S.env.fireproximityprompt) or fireproximityprompt
        for _, item in ipairs(ready) do
            if not State.Alive or not State.AutoCollectRare then break end
            local _, _, curHrp = getCharParts()
            if not curHrp then break end

            local carriedBefore, _, worstRank, isFull = getBackpackStatus()
            if isFull and (not State.CollectWhenFullSwap or item.rank <= worstRank) then
                item.collected = true
                continue
            end

            local ranksBefore = tostring(LocalPlayer:GetAttribute("RunFragmentRanks") or "")
            local snapPos = Vector3.new(item.pos.X, item.pos.Y + 2.5, item.pos.Z)
            setNoclip(true)
            curHrp.AssemblyLinearVelocity = Vector3.zero
            curHrp.AssemblyAngularVelocity = Vector3.zero
            curHrp.CFrame = CFrame.new(snapPos)
            task.wait(0.09)

            item.tries = item.tries + 1
            if Events and Events.stage and Events.stage.collectFragment then
                local dropId = item.id
                task.spawn(function()
                    pcall(function() Events.stage.collectFragment:fire(dropId) end)
                end)
            end
            triggerNearbyFragmentPrompt(item.pos, 12)
            task.wait(0.11)

            local carriedAfter = tonumber(LocalPlayer:GetAttribute("RunFragments")) or carriedBefore
            local ranksAfter = tostring(LocalPlayer:GetAttribute("RunFragmentRanks") or "")
            local confirmed = (carriedAfter > carriedBefore) or (isFull and ranksAfter ~= ranksBefore)

            if confirmed or item.tries >= 3 then
                item.collected = true
                if confirmed then
                    pickedCount = pickedCount + 1
                    State.SessionCollected = (State.SessionCollected or 0) + 1
                    if item.rank >= 5 then
                        Fn.notify("💎 Rare Fragment Collected!", string.format("%s [%s]", item.name, item.qual), 4.5)
                        if State.WebhookOnMythicLeg then
                            Fn.sendWebhook(
                                "💎 Collected " .. tostring(item.qual) .. " Fragment!",
                                string.format("**%s** (`%s`)", item.name, item.qual),
                                item.rank == 6 and 0xF43F5E or 0xF59E0B
                            )
                        end
                    end
                end
            else
                item.readyAt = os.clock() + 0.45
            end
        end

        for _, gp in ipairs(groundPrompts) do
            if not State.Alive or not State.AutoCollectRare then break end
            local _, _, curHrp = getCharParts()
            if not curHrp then break end
            local _, _, _, isFull = getBackpackStatus()
            if isFull then break end
            if gp.prompt and gp.prompt.Parent and gp.prompt.Enabled then
                curHrp.AssemblyLinearVelocity = Vector3.zero
                curHrp.CFrame = CFrame.new(gp.pos + Vector3.new(0, 2.5, 0))
                task.wait(0.08)
                if type(fpp) == "function" then
                    pcall(fpp, gp.prompt)
                end
                task.wait(0.08)
            end
        end
    end)

    local _, _, endHrp = getCharParts()
    if endHrp and savedCF then
        endHrp.AssemblyLinearVelocity = Vector3.zero
        endHrp.AssemblyAngularVelocity = Vector3.zero
        endHrp.CFrame = savedCF
    end
    isCollectingDrops = false
    if okRun and pickedCount > 0 and Fn.syncStatusUi then
        task.defer(Fn.syncStatusUi)
    end
    return pickedCount
end

if Events and Events.stage and Events.stage.fragmentsDropped and not Conns.bsfFragDrop then
    task.spawn(function()
        if Conns.bsfFragDrop then return end
        Conns.bsfFragDrop = Events.stage.fragmentsDropped:connect(function(drops, delaySec)
            if not State.Alive or type(drops) ~= "table" then return end
            local minRank = math.clamp(tonumber(State.MinCollectRank) or 3, 1, 6)
            local baseDelay = tonumber(delaySec) or 0.35
            local now = os.clock()

            for idx, drop in ipairs(drops) do
                if type(drop) == "table" and drop.id and drop.fragment then
                    local name, qual, rank = getFragmentMeta(drop.fragment)
                    local wantsPick = State.AutoCollectRare and (rank >= minRank)
                    pushDropLog(name, qual, rank, wantsPick)

                    if wantsPick then
                        table.insert(pendingDrops, {
                            id = drop.id,
                            fragment = drop.fragment,
                            name = name,
                            qual = qual,
                            rank = rank,
                            pos = drop.position,
                            createdAt = now,
                            readyAt = now + math.max(0.25, baseDelay + (idx - 1) * 0.22 + 0.18),
                            tries = 0,
                            collected = false,
                        })
                    end
                end
            end
            if Fn.syncStatusUi then task.defer(Fn.syncStatusUi) end
        end)

        if Events.stage.fragmentsLost and not Conns.bsfFragLost then
            Conns.bsfFragLost = Events.stage.fragmentsLost:connect(function(lostIds)
                if type(lostIds) ~= "table" then return end
                local lostSet = {}
                for _, id in ipairs(lostIds) do lostSet[id] = true end
                for i = #pendingDrops, 1, -1 do
                    if lostSet[pendingDrops[i].id] then
                        table.remove(pendingDrops, i)
                    end
                end
            end)
        end
    end)
end

-- Background collector loop (works both during AutoStageFarm and manual play!)
task.spawn(function()
    while State.Alive do
        task.wait(0.25)
        if not State.Alive then break end
        if State.AutoCollectRare and not isCollectingDrops and #pendingDrops > 0 then
            local now = os.clock()
            local hasReady = false
            for _, item in ipairs(pendingDrops) do
                if not item.collected and now >= item.readyAt then
                    hasReady = true
                    break
                end
            end
            if hasReady then
                Fn.collectPendingDropsNow(nil)
            end
        end
    end
end)

function Fn.sellLowRankFragments(silent)
    if not Events or not Events.shop or not Events.shop.sellFragments then return 0 end
    local cData = Fn.getClientData()
    local frags = cData and cData.fragments
    if type(frags) ~= "table" then return 0 end

    local minRank = math.clamp(tonumber(State.MinCollectRank) or 3, 1, 6)
    local soldKinds = 0
    for fragId, count in pairs(frags) do
        if type(count) == "number" and count > 0 then
            local _, _, rank = getFragmentMeta(fragId)
            if rank < minRank then
                pcall(function() Events.shop.sellFragments:fire(fragId, count) end)
                soldKinds = soldKinds + 1
                task.wait(0.05)
            end
        end
    end
    if not silent then
        Fn.notify("Auto Sell", soldKinds > 0 and ("Sold " .. soldKinds .. " low-rarity fragment types") or "No low-rarity fragments to sell", 3)
    end
    return soldKinds
end

function Fn.claimIndexRewards()
    if not Events or not Events.index then return end
    if Events.index.claimAll then
        pcall(function() Events.index.claimAll:fire("Stands") end)
        task.wait(0.1)
        pcall(function() Events.index.claimAll:fire("Fragments") end)
        task.wait(0.1)
    end
    if Events.index.claimReward then
        pcall(function() Events.index.claimReward:fire() end)
    end
    Fn.notify("Index Rewards", "Claimed Index rewards!", 2.5)
end

function Fn.claimFreeChest()
    local fpp = S.env and S.env.fireproximityprompt or fireproximityprompt
    local found = 0
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and (desc.Name == "LobbyChestPrompt" or (desc.Parent and desc.Parent.Name == "FreeChest") or desc.ActionText == "Claim Reward") then
            if type(fpp) == "function" then
                pcall(fpp, desc)
                found = found + 1
            else
                pcall(function() desc:InputHoldBegin(); task.wait(0.1); desc:InputHoldEnd() end)
                found = found + 1
            end
        end
    end
    Fn.notify("Free Chest", found > 0 and "Claimed the Free Chest in Lobby!" or "No claimable Free Chest found", 2.5)
end

-- ==========================================
-- 1B. AUTO INSTANT FORGE (SAME-RARITY 10 PIECES)
-- ==========================================
local FORGE_QUAL_ORDER = { "Mythic", "Legendary", "Epic", "Rare", "Uncommon", "Common" }

function Fn.getForgeReadiness()
    local cData = Fn.getClientData()
    local frags = (cData and cData.fragments) or {}
    local grouped = {}
    for _, q in ipairs(FORGE_QUAL_ORDER) do
        grouped[q] = {}
    end
    for fragId, count in pairs(frags) do
        if type(count) == "number" and count > 0 then
            local _, qual = getFragmentMeta(fragId)
            if grouped[qual] then
                table.insert(grouped[qual], { id = fragId, count = math.floor(count) })
            end
        end
    end

    local readiness = {}
    for _, q in ipairs(FORGE_QUAL_ORDER) do
        local arr = grouped[q]
        table.sort(arr, function(a, b) return a.count > b.count end)
        local top4, total = 0, 0
        for i, item in ipairs(arr) do
            total = total + item.count
            if i <= 4 then
                top4 = top4 + item.count
            end
        end
        readiness[q] = { top4 = top4, total = total, stacks = arr }
    end
    return readiness
end

function Fn.buildSameRarityForgeBatch(onlyQuality)
    local cData = Fn.getClientData()
    local frags = cData and cData.fragments
    if type(frags) ~= "table" then return nil, nil end

    local readiness = Fn.getForgeReadiness()
    local enabledMap = State.ForgeQualities or {}

    for _, qual in ipairs(FORGE_QUAL_ORDER) do
        local allowed = onlyQuality and (onlyQuality == qual) or (enabledMap[qual] == true)
        local info = readiness[qual]
        if allowed and info and info.top4 >= 10 then
            local batch = {}
            local maxSlots = (forgeCfg and tonumber(forgeCfg.FORGE_SLOTS)) or 4
            for i = 1, math.min(maxSlots, #info.stacks) do
                local stItem = info.stacks[i]
                local need = 10 - #batch
                if need <= 0 then break end
                local take = math.min(stItem.count, need)
                for _ = 1, take do
                    table.insert(batch, stItem.id)
                end
            end
            if #batch == 10 then
                if forgeCfg and forgeCfg.canForge then
                    local okC, can = pcall(forgeCfg.canForge, batch, frags)
                    if okC and can == false then
                        continue
                    end
                end
                return batch, qual
            end
        end
    end
    return nil, nil
end

function Fn.runInstantForgeOnce(silent)
    if not Events or not Events.forge or not Events.forge.forge then
        if not silent then Fn.notify("Instant Forge", "Forge remote not found", 3) end
        return false
    end
    if forgeInFlight and (os.clock() - forgeSentAt) < 2.0 then
        return false
    end

    local batch, qual = Fn.buildSameRarityForgeBatch(nil)
    if not batch or #batch ~= 10 then
        if not silent then
            Fn.notify("Instant Forge", "Need 10 same-rarity fragments (max 4 types) in a selected rarity", 3.5)
        end
        return false
    end

    forgeInFlight = true
    forgeSentAt = os.clock()
    lastForgeQual = qual
    task.spawn(function()
        pcall(function() Events.forge.forge:fire(batch, false) end)
    end)
    if not silent then
        Fn.notify("🔥 Instant Forge", string.format("Forging 10x %s fragments instantly!", tostring(qual)), 2.5)
    end
    return true
end

if Events and Events.forge and not Conns.bsfForged then
    task.spawn(function()
        if Events.forge.forged and not Conns.bsfForged then
            Conns.bsfForged = Events.forge.forged:connect(function(res)
                forgeInFlight = false
                if not State.Alive or type(res) ~= "table" then return end
                local standId = tostring(res.standId or "Unknown")
                local grade = tostring(res.grade or "?")
                local qual = tostring(lastForgeQual or "?")
                State.SessionForges = (State.SessionForges or 0) + 1
                State.ForgeLog = State.ForgeLog or {}
                table.insert(State.ForgeLog, 1, {
                    standId = standId,
                    grade = grade,
                    quality = qual,
                    timeStr = os.date("%H:%M:%S"),
                })
                while #State.ForgeLog > 12 do
                    table.remove(State.ForgeLog)
                end

                local isHigh = (grade == "S" or grade == "SS" or grade == "SSS")
                Fn.notify("⚡ Instant Forge Complete!", string.format("%s [Grade %s] (from 10x %s)", standId, grade, qual), isHigh and 5.0 or 3.0)
                if isHigh and State.WebhookOnMythicLeg then
                    Fn.sendWebhook(
                        "🔥 Instant Forge · Grade " .. grade .. " Stand!",
                        string.format("**%s** (`Grade %s`) · Used 10x `%s`", standId, grade, qual),
                        (grade == "SSS" and 0xF43F5E) or (grade == "SS" and 0xF59E0B) or 0xA855F7
                    )
                end
                if Fn.syncStatusUi then task.defer(Fn.syncStatusUi) end
            end)
        end
        if Events.forge.cancelled and not Conns.bsfForgeCancel then
            Conns.bsfForgeCancel = Events.forge.cancelled:connect(function()
                forgeInFlight = false
            end)
        end
    end)
end

-- Auto Instant Forge Loop (runs smoothly in background without cutscenes)
task.spawn(function()
    while State.Alive do
        task.wait(0.55)
        if not State.Alive then break end
        if forgeInFlight and (os.clock() - forgeSentAt) >= 2.2 then
            forgeInFlight = false
        end
        if State.AutoForge and not forgeInFlight then
            local batch = Fn.buildSameRarityForgeBatch(nil)
            if batch and #batch == 10 then
                Fn.runInstantForgeOnce(true)
            end
        end
    end
end)

-- ==========================================
-- 2. AUTO REBIRTH LOOP
-- ==========================================
task.spawn(function()
    while State.Alive do
        task.wait(0.6)
        if not State.Alive then break end
        if State.AutoRebirth and Events and Events.rebirth and Events.rebirth.rebirth then
            local st = Fn.getStats()
            if st.Level >= st.RequiredRebirthLevel and (os.clock() - lastRebirthAt) >= 1.5 then
                lastRebirthAt = os.clock()
                pcall(function() Events.rebirth.rebirth:fire() end)
                State.SessionRebirths = (State.SessionRebirths or 0) + 1
                Fn.notify("⚡ Auto Rebirth!", string.format("Rebirth #%d complete (Lv.%d/%d)", st.Rebirths + 1, st.Level, st.RequiredRebirthLevel), 3)
                if State.WebhookOnRebirth then
                    Fn.sendWebhook("⚡ Bizarre Stand Forge · Auto Rebirth", string.format("Rebirth -> **%d** (Level %d)", st.Rebirths + 1, st.Level), 0x38BDF8)
                end
            end
        end
        if State.AutoClaimIndex and (os.clock() % 12) < 0.7 then
            if Events and Events.index and Events.index.claimAll then
                pcall(function() Events.index.claimAll:fire("Stands") end)
                pcall(function() Events.index.claimAll:fire("Fragments") end)
            end
        end
    end
end)

-- ==========================================
-- 3. COMBAT HELPER (MOBS & ABILITIES)
-- ==========================================
local function findOwnedEnemy()
    local folder = Workspace:FindFirstChild("LiveEnemies")
    if not folder then return nil end
    local _, _, hrp = getCharParts()
    if not hrp then return nil end
    local myId = LocalPlayer and LocalPlayer.UserId

    local bestOwned, bestOwnedDist = nil, math.huge
    local bestOther, bestOtherDist = nil, math.huge

    for _, m in ipairs(folder:GetChildren()) do
        if m:IsA("Model") and isAliveEnemy(m) then
            local owner = m:GetAttribute("OwnerId")
            local pos = getModelPos(m)
            local dist = pos and (pos - hrp.Position).Magnitude or math.huge
            if owner == myId then
                if dist < bestOwnedDist then
                    bestOwned, bestOwnedDist = m, dist
                end
            elseif State.HuntNonOwnedMobs and dist < bestOtherDist then
                bestOther, bestOtherDist = m, dist
            end
        end
    end
    return bestOwned or bestOther
end

local function punchAndCast(targetModel, useAbilities)
    if not Events or not Events.stand then return end
    local _, _, hrp = getCharParts()
    local tPos = getModelPos(targetModel)
    if not hrp or not tPos then return end

    local now = os.clock()
    local atkCd = State.FastAttack and 0.06 or 0.14
    if Events.stand.attack and (now - lastAttackAt) >= atkCd then
        lastAttackAt = now
        task.spawn(function()
            pcall(function() Events.stand.attack:fire(targetModel) end)
        end)
    end

    if useAbilities and Events.stand.useAbility then
        local srvNow = Workspace:GetServerTimeNow()
        local flat = Vector3.new(tPos.X - hrp.Position.X, 0, tPos.Z - hrp.Position.Z)
        local flatDir = (flat.Magnitude > 0.05) and flat.Unit or hrp.CFrame.LookVector
        local specAt = tonumber(LocalPlayer:GetAttribute("SpecialReadyAt")) or 0
        local ultAt  = tonumber(LocalPlayer:GetAttribute("UltimateReadyAt")) or 0

        if State.UseSpecial and srvNow >= specAt and (now - lastSpecialAt) >= 0.45 then
            lastSpecialAt = now
            task.spawn(function()
                pcall(function() Events.stand.useAbility:fire("Special", targetModel, flatDir) end)
            end)
        end
        if State.UseUltimate and srvNow >= ultAt and (now - lastUltAt) >= 0.45 then
            lastUltAt = now
            task.spawn(function()
                pcall(function() Events.stand.useAbility:fire("Ultimate", targetModel, flatDir) end)
            end)
        end
    end
end

local function engageEnemy(enemyModel, isCancelledFn)
    local range = math.clamp(tonumber(State.AttackRange) or 4.2, 2.0, 9.0)
    local ePos = getModelPos(enemyModel)
    local _, _, hrp = getCharParts()
    if not ePos or not hrp then return false end

    if (hrp.Position - ePos).Magnitude > (range + 3) then
        moveStepToward(ePos, range, function()
            return (isCancelledFn and isCancelledFn()) or not isAliveEnemy(enemyModel)
        end)
    end

    local tStart = os.clock()
    while State.Alive and isAliveEnemy(enemyModel) do
        if isCancelledFn and isCancelledFn() then return false end
        if (os.clock() - tStart) > 45 then break end

        local _, _, curHrp = getCharParts()
        ePos = getModelPos(enemyModel)
        if not curHrp or not ePos then break end

        local delta = curHrp.Position - ePos
        local flat = Vector3.new(delta.X, 0, delta.Z)
        local flatDist = flat.Magnitude
        if flatDist > (range + 1.5) or math.abs(curHrp.Position.Y - ePos.Y) > 5 then
            if flatDist > 16 then
                moveStepToward(ePos, range, function()
                    return (isCancelledFn and isCancelledFn()) or not isAliveEnemy(enemyModel)
                end)
            else
                local dir = (flatDist > 0.1) and flat.Unit or Vector3.new(0, 0, 1)
                local standPos = Vector3.new(ePos.X, ePos.Y + 0.3, ePos.Z) + dir * range
                curHrp.AssemblyLinearVelocity = Vector3.zero
                curHrp.CFrame = CFrame.lookAt(standPos, Vector3.new(ePos.X, standPos.Y, ePos.Z))
            end
        else
            curHrp.AssemblyLinearVelocity = Vector3.zero
            curHrp.CFrame = CFrame.lookAt(curHrp.Position, Vector3.new(ePos.X, curHrp.Position.Y, ePos.Z))
        end

        punchAndCast(enemyModel, true)
        RunService.Heartbeat:Wait()
    end

    if not isAliveEnemy(enemyModel) then
        State.SessionKills = (State.SessionKills or 0) + 1
    end
    return true
end

-- ==========================================
-- 4. AUTO TRAIN (TRAINING YARD)
-- ==========================================
local function getTrainingStation()
    if tsUtils and tsUtils.getPlayerStation then
        local ok, st = pcall(tsUtils.getPlayerStation, LocalPlayer, "TrainingYard")
        if ok and st then return st end
    end
    return Workspace:FindFirstChild("TrainingYard")
end

local function findBestTrainer()
    local yard = getTrainingStation()
    if not yard then return nil end
    local st = Fn.getStats()
    local cData = Fn.getClientData()
    local ownedPasses = (cData and cData.gamepasses) or {}

    local bestModel, bestTier, bestMult = nil, 0, 0
    local wantMode = State.TrainMode or "BestUnlocked"
    local wantTier = math.clamp(tonumber(State.TargetTrainTier) or 1, 1, 10)

    for _, m in ipairs(yard:GetChildren()) do
        local tier = m:GetAttribute("Tier")
        local zone = m:GetAttribute("TrainerZone")
        local floorTop = m:GetAttribute("TrainerFloorTop")
        local bag = m:FindFirstChild("Bag")
        local okZone, zonePos = pcall(function() return zone and zone.Position end)
        if m:IsA("Model") and type(tier) == "number" and okZone and zonePos and type(floorTop) == "number" and bag then
            local info = trainCfg and trainCfg.getTrainerInfo and trainCfg.getTrainerInfo(tier)
            local unlocked = false
            if info then
                if info.gamepass then
                    unlocked = ownedPasses[info.gamepass] == true
                else
                    unlocked = st.Rebirths >= (tonumber(info.requiredRebirths) or 0)
                end
            else
                unlocked = true
            end

            if unlocked then
                local localTier = ((tier - 1) % 10) + 1
                if wantMode == "SpecificTier" and localTier == wantTier then
                    return { model = m, tier = tier, info = info, pos = Vector3.new(zonePos.X, floorTop + 3.0, zonePos.Z), bag = bag }
                elseif wantMode == "BestUnlocked" then
                    local mult = (info and info.multiplier) or tier
                    if mult > bestMult then
                        bestModel = m
                        bestTier = tier
                        bestMult = mult
                    end
                end
            end
        end
    end

    if bestModel then
        local zone = bestModel:GetAttribute("TrainerZone")
        local floorTop = bestModel:GetAttribute("TrainerFloorTop")
        return {
            model = bestModel,
            tier = bestTier,
            info = trainCfg and trainCfg.getTrainerInfo and trainCfg.getTrainerInfo(bestTier),
            pos = Vector3.new(zone.Position.X, floorTop + 3.0, zone.Position.Z),
            bag = bestModel:FindFirstChild("Bag"),
        }
    end
    return nil
end

function Fn.stopAutoTrain(silent)
    trainToken = trainToken + 1
    State.AutoTrain = false
    if not (State.AutoStageFarm or State.AutoMobFarm) then
        setNoclip(false)
        State.TaskText = "Training stopped"
    end
    if not silent then Fn.notify("Auto Train", "Auto Train disabled", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

function Fn.startAutoTrain(silent)
    if State.AutoStageFarm then Fn.stopAutoStageFarm(true) end
    if State.AutoMobFarm then Fn.stopAutoMobFarm(true) end
    trainToken = trainToken + 1
    local myTok = trainToken
    State.AutoTrain = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Auto Train", "Started Auto Train in Training Yard", 2.5) end
    if State.AutoEquipBestTitle and Fn.equipBestTitleFor then
        Fn.equipBestTitleFor("Power")
    end

    task.spawn(function()
        local lastTitleChk = 0
        while State.Alive and State.AutoTrain and trainToken == myTok do
            if State.AutoEquipBestTitle and (os.clock() - lastTitleChk) >= 3.0 then
                lastTitleChk = os.clock()
                Fn.equipBestTitleFor("Power")
            end
            local tr = findBestTrainer()
            if not tr or not tr.bag then
                State.TaskText = "No unlocked Trainer found in this World"
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                task.wait(0.8)
                continue
            end

            local mult = (tr.info and tr.info.multiplier) or tr.tier
            State.TaskText = string.format("Auto Train: Tier %d (x%s Power)", tr.tier, tostring(mult))
            if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

            local _, _, hrp = getCharParts()
            if hrp and (hrp.Position - tr.pos).Magnitude > 6 then
                moveStepToward(tr.pos, 3.5, function()
                    return not State.AutoTrain or trainToken ~= myTok
                end)
            end

            _, _, hrp = getCharParts()
            local bagPos = getModelPos(tr.bag)
            if hrp and bagPos then
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.lookAt(tr.pos, Vector3.new(bagPos.X, tr.pos.Y, bagPos.Z))
                punchAndCast(tr.bag, State.TrainUseAbilities)
            end
            RunService.Heartbeat:Wait()
        end
    end)
end

-- ==========================================
-- 5. AUTO MOB FARM ONLY (FREE HUNTING)
-- ==========================================
function Fn.stopAutoMobFarm(silent)
    mobToken = mobToken + 1
    State.AutoMobFarm = false
    if not (State.AutoStageFarm or State.AutoTrain) then
        setNoclip(false)
        State.TaskText = "Mob farm stopped"
    end
    if not silent then Fn.notify("Auto Mob", "Auto Mob Farm disabled", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

local function syncCombatTitle(st, mob)
    if not State.AutoEquipBestTitle or not Fn.equipBestTitleFor then return end
    local pref = State.CombatTitlePref or "Damage"
    if pref == "Gold" then
        Fn.equipBestTitleFor("Gold")
    elseif pref == "SmartDmgGold" then
        local nearEnd = false
        if st and st.StageActive > 0 and st.StageWaves > 0 and st.StageWave >= st.StageWaves and st.EnemiesLeft <= 1 and mob then
            local hum = mob:FindFirstChildOfClass("Humanoid")
            if hum and hum.MaxHealth > 0 and (hum.Health / hum.MaxHealth) <= 0.25 then
                nearEnd = true
            end
        end
        Fn.equipBestTitleFor(nearEnd and "Gold" or "Damage")
    else
        Fn.equipBestTitleFor("Damage")
    end
end

function Fn.startAutoMobFarm(silent)
    if State.AutoTrain then Fn.stopAutoTrain(true) end
    if State.AutoStageFarm then Fn.stopAutoStageFarm(true) end
    mobToken = mobToken + 1
    local myTok = mobToken
    State.AutoMobFarm = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Auto Mob", "Started Auto Mob Farm", 2.5) end
    syncCombatTitle(Fn.getStats(), nil)

    task.spawn(function()
        while State.Alive and State.AutoMobFarm and mobToken == myTok do
            local mob = findOwnedEnemy()
            if mob then
                syncCombatTitle(Fn.getStats(), mob)
                State.TaskText = "Attacking: " .. tostring(mob.Name)
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                engageEnemy(mob, function() return not State.AutoMobFarm or mobToken ~= myTok end)
            else
                State.TaskText = "Waiting for enemies to spawn..."
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                task.wait(0.35)
            end
        end
    end)
end

-- ==========================================
-- 6. AUTO STAGE WARP + DOOR CAMP FARM (N -> N+1 -> ...)
-- ==========================================
local function findStageGlassPart(stageNum)
    local folder = Workspace:FindFirstChild("Stages")
    if not folder then return nil end
    for _, p in ipairs(folder:GetChildren()) do
        if tonumber(p.Name) == stageNum and p:IsA("BasePart") then
            return p
        end
    end
    return nil
end

local function findWorldGatePart(stageNum)
    local folder = Workspace:FindFirstChild("Stages")
    if not folder then return nil end
    for _, p in ipairs(folder:GetChildren()) do
        if p:IsA("BasePart") and p:GetAttribute("WorldGate") == true and tonumber(p:GetAttribute("Stage")) == stageNum then
            return p
        end
    end
    return nil
end

local function getStageZonePart(stageNum)
    local szf = S.ReplicatedStorage and S.ReplicatedStorage:FindFirstChild("StageZones")
    if not szf then return nil end
    local z = szf:FindFirstChild(tostring(stageNum))
    return (z and z:IsA("BasePart")) and z or nil
end

local function getStageDoorLayout(stageNum)
    local nextStage = stageNum + 1
    local nextDoor = findStageGlassPart(nextStage) or findWorldGatePart(nextStage)
    local isWG = (nextDoor ~= nil and nextDoor:GetAttribute("WorldGate") == true) or (stageNum == 21) or (stageNum == 42)
    local zoneN = getStageZonePart(stageNum)
    local zoneNext = getStageZonePart(nextStage)

    local ec = nil
    if zoneN then
        local okEc, v = pcall(function() return zoneN:GetAttribute("EnemyCentre") end)
        if okEc and v then ec = v end
    end

    -- Compute forward arena direction (from stage N toward stage N+1)
    local arenaDir = Vector3.new(0, 0, 1)
    if nextDoor and ec then
        local lv = nextDoor.CFrame.LookVector
        local flatLv = Vector3.new(lv.X, 0, lv.Z)
        if flatLv.Magnitude > 0.05 then
            flatLv = flatLv.Unit
            arenaDir = ((nextDoor.Position - ec):Dot(flatLv) >= 0) and flatLv or -flatLv
        end
    elseif zoneN and zoneNext then
        local d = Vector3.new(zoneNext.Position.X - zoneN.Position.X, 0, zoneNext.Position.Z - zoneN.Position.Z)
        if d.Magnitude > 1 then arenaDir = d.Unit end
    elseif nextDoor then
        local lv = nextDoor.CFrame.LookVector
        local flatLv = Vector3.new(lv.X, 0, lv.Z)
        if flatLv.Magnitude > 0.05 then arenaDir = -flatLv.Unit end
    end

    -- Compute exact front door center (door of stage N+1)
    local doorPos = nil
    if nextDoor then
        doorPos = nextDoor.Position
    elseif zoneN then
        doorPos = zoneN.Position + arenaDir * (zoneN.Size.Z * 0.5 + 4.0)
    elseif ec then
        doorPos = ec + arenaDir * 24.0
    end
    if not doorPos then return nil end

    local groundY = (ec and ec.Y) or (doorPos.Y - 4.0)
    return {
        stageNum = stageNum,
        nextStage = nextStage,
        doorPart = nextDoor,
        isWorldGate = isWG,
        arenaDir = arenaDir,
        doorPos = Vector3.new(doorPos.X, groundY, doorPos.Z),
    }
end

local function tryUseInstaKillToken(activeStage)
    if not State.AutoUseInstaKillToken then return end
    if lastInstaKillStage == activeStage then return end
    local cData = Fn.getClientData()
    local tokens = (cData and tonumber(cData.instaKills)) or 0
    if tokens > 0 and Events and Events.stage and Events.stage.instaKill then
        lastInstaKillStage = activeStage
        task.spawn(function()
            pcall(function() Events.stage.instaKill:fire() end)
        end)
        Fn.notify("⚡ InstaKill Token", "Used Token to clear Stage " .. tostring(activeStage) .. " (" .. tostring(tokens - 1) .. " left)", 2.5)
    end
end

local function campBehindNextDoor(activeStage, isCancelledFn)
    local layout = getStageDoorLayout(activeStage)
    if not layout then return false end

    local offset = math.clamp(tonumber(State.DoorBehindOffset) or 4.5, 2.0, 12.0)
    local campPos = layout.doorPos + layout.arenaDir * offset
    local faceBackPos = layout.doorPos - layout.arenaDir * 12

    local _, _, hrp = getCharParts()
    if hrp and not isCollectingDrops then
        setNoclip(true)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = CFrame.lookAt(campPos, Vector3.new(faceBackPos.X, campPos.Y, faceBackPos.Z))
    end

    local lastCloseMobAt = os.clock()
    local lastMobRef = nil
    local lastStatusAt = 0

    while State.Alive and not (isCancelledFn and isCancelledFn()) do
        local st = Fn.getStats()
        if st.StageActive ~= activeStage then
            break
        end

        tryUseInstaKillToken(activeStage)

        if isCollectingDrops then
            RunService.Heartbeat:Wait()
            continue
        end

        local _, _, curHrp = getCharParts()
        if not curHrp then
            task.wait(0.25)
            break
        end

        -- Refresh offset live if user moves slider
        offset = math.clamp(tonumber(State.DoorBehindOffset) or 4.5, 2.0, 12.0)
        campPos = layout.doorPos + layout.arenaDir * offset

        local mob = findOwnedEnemy()
        local now = os.clock()

        if mob then
            syncCombatTitle(st, mob)
            if lastMobRef and lastMobRef ~= mob and not isAliveEnemy(lastMobRef) then
                State.SessionKills = (State.SessionKills or 0) + 1
            end
            lastMobRef = mob

            local mPos = getModelPos(mob)
            local dist = mPos and (mPos - campPos).Magnitude or 999
            if dist <= 22 then
                lastCloseMobAt = now
            end

            -- Hold position behind door N+1 facing the approaching mob
            setNoclip(true)
            curHrp.AssemblyLinearVelocity = Vector3.zero
            curHrp.AssemblyAngularVelocity = Vector3.zero
            local lookTgt = mPos and Vector3.new(mPos.X, campPos.Y, mPos.Z) or Vector3.new(faceBackPos.X, campPos.Y, faceBackPos.Z)
            if (lookTgt - campPos).Magnitude > 0.1 then
                curHrp.CFrame = CFrame.lookAt(campPos, lookTgt)
            else
                curHrp.CFrame = CFrame.new(campPos)
            end

            punchAndCast(mob, true)

            -- Safety anti-stuck: if a ranged/stuck mob refuses to approach door for >5.5s, lure it once then return
            if mPos and dist > 24 and (now - lastCloseMobAt) > 5.5 then
                local lurePos = Vector3.new(mPos.X, mPos.Y + 0.5, mPos.Z) + layout.arenaDir * 4.0
                curHrp.CFrame = CFrame.lookAt(lurePos, Vector3.new(mPos.X, lurePos.Y, mPos.Z))
                punchAndCast(mob, true)
                task.wait(0.22)
                lastCloseMobAt = os.clock()
            end

            if (now - lastStatusAt) >= 0.35 then
                lastStatusAt = now
                State.TaskText = string.format("Behind Door S%d (Stage %d · W%d/%d) · Attacking %s (%.0fm)",
                    layout.nextStage, activeStage, math.max(1, st.StageWave), math.max(1, st.StageWaves), tostring(mob.Name), dist)
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
            end
        else
            if lastMobRef and not isAliveEnemy(lastMobRef) then
                State.SessionKills = (State.SessionKills or 0) + 1
                lastMobRef = nil
            end
            -- Stay anchored behind door N+1 waiting for next wave
            setNoclip(true)
            curHrp.AssemblyLinearVelocity = Vector3.zero
            curHrp.AssemblyAngularVelocity = Vector3.zero
            curHrp.CFrame = CFrame.lookAt(campPos, Vector3.new(faceBackPos.X, campPos.Y, faceBackPos.Z))
            if (now - lastStatusAt) >= 0.45 then
                lastStatusAt = now
                State.TaskText = string.format("Waiting behind Door S%d (Stage %d · Next wave)", layout.nextStage, activeStage)
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
            end
        end

        RunService.Heartbeat:Wait()
    end

    if lastMobRef and not isAliveEnemy(lastMobRef) then
        State.SessionKills = (State.SessionKills or 0) + 1
    end
    return true
end

function Fn.stopAutoStageFarm(silent)
    stageToken = stageToken + 1
    State.AutoStageFarm = false
    if not (State.AutoMobFarm or State.AutoTrain) then
        setNoclip(false)
        State.TaskText = "Stage farm stopped"
    end
    if not silent then Fn.notify("Auto Stage", "Auto Stage Farm disabled", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

function Fn.startAutoStageFarm(silent)
    if State.AutoTrain then Fn.stopAutoTrain(true) end
    if State.AutoMobFarm then Fn.stopAutoMobFarm(true) end
    stageToken = stageToken + 1
    local myTok = stageToken
    State.AutoStageFarm = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Auto Stage", State.DoorCampFarm and "Started Door Camp Farm + Auto Next Stage" or "Started Auto Stage Warp Farm", 2.5) end
    syncCombatTitle(Fn.getStats(), nil)

    task.spawn(function()
        local advanceBlockedStage = 0
        while State.Alive and State.AutoStageFarm and stageToken == myTok do
            local char = getCharParts()
            if not char then
                State.TaskText = "Waiting for character respawn..."
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                task.wait(0.5)
                continue
            end

            local st = Fn.getStats()
            -- Inside an active stage -> Door Camp behind N+1 OR direct chase
            if st.StageActive > 0 then
                advanceBlockedStage = 0
                if State.DoorCampFarm then
                    campBehindNextDoor(st.StageActive, function()
                        return not State.AutoStageFarm or stageToken ~= myTok
                    end)
                else
                    tryUseInstaKillToken(st.StageActive)
                    local mob = findOwnedEnemy()
                    if mob then
                        syncCombatTitle(st, mob)
                        State.TaskText = string.format("Stage %d (Wave %d/%d) · Attacking %s",
                            st.StageActive, math.max(1, st.StageWave), math.max(1, st.StageWaves), tostring(mob.Name))
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        engageEnemy(mob, function() return not State.AutoStageFarm or stageToken ~= myTok end)
                    else
                        State.TaskText = string.format("Stage %d · Waiting for next wave...", st.StageActive)
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        task.wait(0.25)
                    end
                end
            else
                -- Wait briefly for any dropped fragments to register & collect them BEFORE advancing!
                if State.AutoCollectRare and #pendingDrops > 0 then
                    local waitUntil = os.clock() + 1.8
                    while State.Alive and State.AutoStageFarm and stageToken == myTok and #pendingDrops > 0 and os.clock() < waitUntil do
                        Fn.collectPendingDropsNow(nil)
                        task.wait(0.18)
                    end
                end

                -- Continuous push: if we just cleared stage N (StageCleared > 0), enter stage N+1 automatically!
                local nextAfterClear = st.StageCleared + 1
                if State.AutoAdvanceNextStage and st.StageCleared > 0 and nextAfterClear <= Fn.getStageCount() and advanceBlockedStage ~= nextAfterClear then
                    local layout = getStageDoorLayout(st.StageCleared)
                    local _, _, hrp = getCharParts()
                    State.TaskText = string.format("Cleared S%d -> Entering S%d!", st.StageCleared, nextAfterClear)
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

                    if layout and hrp then
                        local frontPos = layout.doorPos - layout.arenaDir * 1.6
                        setNoclip(true)
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.CFrame = CFrame.lookAt(frontPos, layout.doorPos + layout.arenaDir * 6)
                        task.wait(0.12)
                    end

                    if layout and layout.isWorldGate and Events and Events.stage and Events.stage.crossWorld then
                        task.spawn(function() pcall(function() Events.stage.crossWorld:fire(nextAfterClear) end) end)
                    elseif Events and Events.stage and Events.stage.enter then
                        task.spawn(function() pcall(function() Events.stage.enter:fire(nextAfterClear) end) end)
                    end

                    local tWait = os.clock()
                    local entered = false
                    while State.Alive and State.AutoStageFarm and stageToken == myTok and (os.clock() - tWait) < 2.6 do
                        if Fn.getStats().StageActive > 0 then
                            entered = true
                            break
                        end
                        task.wait(0.15)
                    end
                    if entered then
                        continue
                    else
                        -- Could not enter N+1 (e.g. rebirth/world gate locked) -> fall back to Gold warp
                        advanceBlockedStage = nextAfterClear
                    end
                end

                -- In Lobby / could not push further: sell junk if enabled, then pick target stage & warp!
                if State.AutoSellBelowRank and (os.clock() - lastSellAt) >= 4 then
                    lastSellAt = os.clock()
                    Fn.sellLowRankFragments(true)
                end

                local targetStage, cost, reason = Fn.pickWarpTarget()
                if not targetStage then
                    if State.FallbackAffordable and st.BestStage >= 1 then
                        local firstInWorld = ((math.max(1, st.CurWorld) - 1) * 21) + 1
                        targetStage = (firstInWorld <= st.BestStage) and firstInWorld or 1
                        cost = 0
                        reason = "Low Gold -> Free Entry Stage " .. tostring(targetStage)
                    else
                        State.TaskText = reason or "Waiting for Gold to warp..."
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        task.wait(0.8)
                        continue
                    end
                end

                local targetWorld = Fn.getStageWorld(targetStage)
                if State.AutoTravelWorld and targetWorld ~= st.CurWorld and Events and Events.world and Events.world.travel then
                    State.TaskText = string.format("Traveling World %d -> World %d...", st.CurWorld, targetWorld)
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                    task.spawn(function() pcall(function() Events.world.travel:fire(targetWorld) end) end)
                    task.wait(1.6)
                    continue
                end

                if State.StageMode == "PushNext" or cost == 0 then
                    State.TaskText = "Entering Stage " .. tostring(targetStage) .. " (Free)"
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                    local glass = findStageGlassPart(targetStage)
                    if glass then
                        moveStepToward(glass.Position, 3.0, function()
                            return not State.AutoStageFarm or stageToken ~= myTok or (Fn.getStats().StageActive > 0)
                        end)
                    end
                    if Events and Events.stage and Events.stage.enter and Fn.getStats().StageActive == 0 then
                        task.spawn(function() pcall(function() Events.stage.enter:fire(targetStage) end) end)
                    end
                    task.wait(0.8)
                else
                    -- Pay Gold & Warp to Stage!
                    if (os.clock() - lastWarpAt) >= 2.2 then
                        lastWarpAt = os.clock()
                        State.TaskText = string.format("%s (Cost: %s Gold)", reason, Fn.formatCompact(cost))
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        if Events and Events.stage and Events.stage.teleport then
                            task.spawn(function() pcall(function() Events.stage.teleport:fire(targetStage) end) end)
                        end
                    end
                    local tW = os.clock()
                    while State.Alive and State.AutoStageFarm and stageToken == myTok and (os.clock() - tW) < 3.2 do
                        if Fn.getStats().StageActive > 0 then break end
                        task.wait(0.15)
                    end
                end
            end

            task.wait(0.05)
        end
    end)
end

function Fn.resumeActiveFeatures()
    if State.AutoStageFarm then Fn.startAutoStageFarm(true)
    elseif State.AutoMobFarm then Fn.startAutoMobFarm(true)
    elseif State.AutoTrain then Fn.startAutoTrain(true)
    end
end
