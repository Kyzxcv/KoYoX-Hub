-- Shinobi Origins Complete Auto Farm, Smart Combat & Utility Engine (by KoYoX)
local S = ...

local Players = S.Players
local CollectionService = S.CollectionService
local RunService = S.RunService
local LocalPlayer = S.LocalPlayer
local State, Fn = S.State, S.Fn
local M = S.Modules or {}
local uiState = M.uiState
local questsCfg = M.quests
local modesCfg = M.modes
local knockbackMod = M.knockback
local networkMod = M.network
local combatClient = M.combatClient
local questNpcsClient = M.questNpcsClient
local chakraClient = M.chakraClient
local substitutionClient = M.substitutionClient
local aimClient = M.aimClient

local F = State.Farm
local farmToken = 0
local travelToken = 0
local lastAttackAt = 0
local lastDirectHitAt = 0
local comboStep = 1
local lastSkillAt = 0
local castLockUntil = 0
local pendingSkill = nil      -- { id = string, isClose = bool, wantedAt = number }
local lockedTarget = nil
local engagedTarget = nil
local engagedSince = 0
local lastStatAt = 0
local lastRewardAt = 0
local lastQuestActionAt = 0
local lastRepeatAt = 0
local lastModeAt = 0
local lastSubAt = 0
local lastQuestId = ""
local lastEnemyKillCounted = setmetatable({}, { __mode = "k" })

-- Pure mobility / utility skills to skip during auto-combat
local SKIP_SKILLS = {
    golden_fly = true,
    crow_teleport = true,
    body_flicker = true,
    shunshin = true,
    substitution = true,
}

-- Close-range / melee / point-blank AoE skill patterns
local CLOSE_SKILL_PATTERNS = {
    "onix_thunder", "chidori", "rasengan", "golden_spikes", "spikes",
    "punch", "kick", "slash", "slam", "impact", "explosion",
    "swamp", "palm", "claw", "strike", "burst", "stomp", "uppercut",
}

local function isCloseSkill(skillId)
    local low = string.lower(tostring(skillId or ""))
    for _, pat in ipairs(CLOSE_SKILL_PATTERNS) do
        if low:find(pat, 1, true) then
            return true
        end
    end
    return false
end

-- ==========================================
-- CHARACTER & GEOMETRY HELPERS
-- ==========================================
local function getChar()
    local c = LocalPlayer and LocalPlayer.Character
    if not c then return nil, nil, nil end
    local hrp = c:FindFirstChild("HumanoidRootPart")
    local hum = c:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return nil, nil, nil end
    return c, hrp, hum
end

local function getModelPos(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Attachment") then return inst.WorldPosition end
    if inst:IsA("Model") then
        local hrp = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart
        if hrp and hrp:IsA("BasePart") then return hrp.Position end
        local ok, cf = pcall(function() return inst:GetPivot() end)
        if ok and cf then return cf.Position end
    end
    return nil
end

local function isAliveModel(m)
    if not m or not m.Parent or not m:IsA("Model") then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if m:GetAttribute("died_at") ~= nil then return false end
    return true
end

local function getChakraPct()
    if not uiState or not uiState.player then return 1, 100, 100 end
    local cur = uiState.player.chakra and tonumber(uiState.player.chakra()) or 100
    local mx = uiState.player.chakra_max and tonumber(uiState.player.chakra_max()) or 100
    if mx <= 0 then mx = 100 end
    return math.clamp(cur / mx, 0, 1), cur, mx
end

local function getPlayerLevel()
    local prof = uiState and uiState.profile and uiState.profile()
    return (prof and tonumber(prof.level)) or 1
end

local function setTask(txt)
    F.TaskText = tostring(txt or "Ready to Farm")
end

-- ==========================================
-- AUTO LOCK-ON (SILENT AIM HOOK + VISUAL RETICLE)
-- ==========================================
local lockGui = nil
local origAimPoint = nil

if aimClient and type(aimClient.point) == "function" then
    if not aimClient.__koyoxOrigPoint then
        aimClient.__koyoxOrigPoint = aimClient.point
    end
    origAimPoint = aimClient.__koyoxOrigPoint
    aimClient.point = function(a1, a2, a3, a4)
        if State.Alive and F.Enabled and F.AutoLockOn and lockedTarget and isAliveModel(lockedTarget) then
            local tPos = getModelPos(lockedTarget)
            if tPos then
                return tPos
            end
        end
        return origAimPoint(a1, a2, a3, a4)
    end
end

local function updateLockVisual(target)
    lockedTarget = (target and isAliveModel(target)) and target or nil
    if not F.AutoLockOn or not lockedTarget then
        if lockGui then
            pcall(function() lockGui:Destroy() end)
            lockGui = nil
        end
        return
    end
    local adornee = lockedTarget:FindFirstChild("HumanoidRootPart") or lockedTarget.PrimaryPart
    if not adornee then return end
    if lockGui and lockGui.Parent and lockGui.Adornee == adornee then return end
    if lockGui then pcall(function() lockGui:Destroy() end) end

    local bb = Instance.new("BillboardGui")
    bb.Name = "KoYoX_LockOn"
    bb.Adornee = adornee
    bb.Size = UDim2.fromOffset(48, 48)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    local ring = Instance.new("Frame")
    ring.Size = UDim2.fromScale(1, 1)
    ring.BackgroundTransparency = 1
    ring.Parent = bb
    Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(56, 189, 248)
    st.Thickness = 2.5
    st.Parent = ring
    bb.Parent = S.guiParent
    lockGui = bb
end

-- ==========================================
-- BOSS & KUROMU ESP OVERLAY
-- ==========================================
local espGuis = {}

local function clearAllEsp()
    for m, bb in pairs(espGuis) do
        pcall(function() bb:Destroy() end)
        espGuis[m] = nil
    end
end

local function syncBossEsp()
    if not F.BossEsp or not State.Alive then
        clearAllEsp()
        return
    end
    local _, hrp = getChar()
    local myPos = hrp and hrp.Position
    local aliveNow = {}

    local function attachEsp(m, tagColor)
        if not isAliveModel(m) then return end
        local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
        if not root then return end
        aliveNow[m] = true
        local hum = m:FindFirstChildOfClass("Humanoid")
        local hpPct = (hum and hum.MaxHealth > 0) and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
        local distTxt = myPos and string.format("%dm", math.floor((root.Position - myPos).Magnitude)) or "?"
        local bb = espGuis[m]
        if not bb or not bb.Parent then
            bb = Instance.new("BillboardGui")
            bb.Name = "KoYoX_BossESP"
            bb.Adornee = root
            bb.Size = UDim2.fromOffset(160, 34)
            bb.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
            bb.AlwaysOnTop = true
            bb.LightInfluence = 0
            local lbl = Instance.new("TextLabel")
            lbl.Name = "Lbl"
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
            lbl.BackgroundTransparency = 0.25
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 11
            lbl.TextColor3 = tagColor
            lbl.Parent = bb
            Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 6)
            bb.Parent = S.guiParent
            espGuis[m] = bb
        end
        local lbl = bb:FindFirstChild("Lbl")
        if lbl and lbl:IsA("TextLabel") then
            lbl.Text = string.format("%s · %d%% (%s)", m.Name, hpPct, distTxt)
        end
    end

    for _, m in ipairs(CollectionService:GetTagged("boss")) do
        attachEsp(m, Color3.fromRGB(251, 113, 133))
    end
    local km = workspace:FindFirstChild("Kuromu")
    if km then
        attachEsp(km, Color3.fromRGB(251, 146, 60))
    end

    for m, bb in pairs(espGuis) do
        if not aliveNow[m] then
            pcall(function() bb:Destroy() end)
            espGuis[m] = nil
        end
    end
end

-- ==========================================
-- NOCLIP & SAFE MOVEMENT
-- ==========================================
local noclipRestore = {}

local function applyNoClip(char, enable)
    if not char then return end
    if enable then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                noclipRestore[p] = true
                p.CanCollide = false
            end
        end
    else
        for p in pairs(noclipRestore) do
            if p and p.Parent and p:IsA("BasePart") then
                pcall(function() p.CanCollide = true end)
            end
        end
        table.clear(noclipRestore)
    end
end

local function clampAboveTerrain(pos)
    if not pos then return pos end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { workspace.Terrain }
    local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 120, pos.Z), Vector3.new(0, -260, 0), params)
    if hit and pos.Y < hit.Position.Y + 3.0 then
        return Vector3.new(pos.X, hit.Position.Y + 3.2, pos.Z)
    end
    return pos
end

local function stopMovement()
    local char, hrp, hum = getChar()
    if hrp then
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    if hum then
        pcall(function() hum.PlatformStand = false end)
    end
    applyNoClip(char, false)
end

local function isCastingOrCharging()
    local now = os.clock()
    if chakraClient and chakraClient.charging then
        local ok, ch = pcall(chakraClient.charging)
        if ok and ch == true then return true end
    end
    if now < castLockUntil then
        if combatClient and combatClient.casting then
            local ok, c = pcall(combatClient.casting)
            if ok and c == true then return true end
        end
    end
    return false
end

local function moveStepToward(targetPos, dt, stopDist, facePos, allowUnderTerrain)
    local char, hrp, hum = getChar()
    if not hrp or not targetPos then return math.huge end

    if F.NoClip then
        applyNoClip(char, true)
    end

    local curPos = hrp.Position
    local diff = targetPos - curPos
    local dist = diff.Magnitude
    local desiredStop = stopDist or 2.8

    local lookAt = facePos or targetPos
    local useFullLook = (F.AttackPosition == "Above" or F.AttackPosition == "Below") and facePos ~= nil
    local lookTarget = useFullLook and lookAt or Vector3.new(lookAt.X, curPos.Y, lookAt.Z)
    local hasLook = (lookTarget - curPos).Magnitude > 0.15

    if isCastingOrCharging() then
        hrp.AssemblyLinearVelocity = Vector3.zero
        if hasLook then hrp.CFrame = CFrame.lookAt(curPos, lookTarget) end
        return dist
    end

    if dist <= desiredStop then
        hrp.AssemblyLinearVelocity = Vector3.zero
        if hasLook then hrp.CFrame = CFrame.lookAt(curPos, lookTarget) end
        return dist
    end

    local speed = math.clamp(tonumber(F.MoveSpeed) or 72, 20, 84)
    local step = math.min(dist - desiredStop + 0.12, speed * math.clamp(dt, 0.008, 0.08))
    if step <= 0 then
        hrp.AssemblyLinearVelocity = Vector3.zero
        return dist
    end

    local nextPos = curPos + diff.Unit * step
    if F.NoClip and not allowUnderTerrain then
        nextPos = clampAboveTerrain(nextPos)
    end

    local nextLook = useFullLook and lookAt or Vector3.new(lookAt.X, nextPos.Y, lookAt.Z)
    if (nextLook - nextPos).Magnitude > 0.15 then
        hrp.CFrame = CFrame.lookAt(nextPos, nextLook)
    else
        hrp.CFrame = CFrame.new(nextPos)
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    if hum then hum.PlatformStand = false end
    return (targetPos - nextPos).Magnitude
end

-- 1-Click Safe Glide Teleport
function Fn.travelToPoint(targetPos, label)
    if not targetPos then return false end
    travelToken = travelToken + 1
    local myToken = travelToken
    local dest = targetPos
    local prevNoClip = F.NoClip
    F.NoClip = true

    Fn.notify("Safe Travel", "Traveling to " .. tostring(label or "destination") .. "...", 2.5)
    task.spawn(function()
        local lastT = os.clock()
        local tStart = lastT
        while State.Alive and travelToken == myToken and (os.clock() - tStart) < 45 do
            local now = os.clock()
            local dt = math.clamp(now - lastT, 0.01, 0.06)
            lastT = now
            local dist = moveStepToward(dest, dt, 4.0, dest, false)
            if dist <= 4.5 then break end
            RunService.Heartbeat:Wait()
        end
        if travelToken == myToken then
            if not F.Enabled then
                F.NoClip = prevNoClip
                stopMovement()
            end
            Fn.notify("Safe Travel", "Arrived at " .. tostring(label or "destination") .. "!", 2.0)
        end
    end)
    return true
end

-- ==========================================
-- QUEST GIVER DISCOVERY (VIRTUALIZED + PHYSICAL)
-- ==========================================
local RANK_PRIORITY = { F = 1, E = 2, D = 3, C = 4, B = 5, A = 6, S = 7 }

local function collectAllQuestGivers()
    local list = {}
    local seenId = {}
    if questNpcsClient and type(questNpcsClient.list) == "function" then
        local ok, arr = pcall(questNpcsClient.list)
        if ok and type(arr) == "table" then
            for _, item in ipairs(arr) do
                if type(item) == "table" and item.id and item.quest and item.at then
                    seenId[item.id] = true
                    table.insert(list, { id = item.id, quest = item.quest, pos = item.at, model = nil })
                end
            end
        end
    end
    for _, m in ipairs(CollectionService:GetTagged("quest_giver")) do
        if m:IsA("Model") and m.Parent and not m:GetAttribute("leaving") then
            local gid = m:GetAttribute("giver_id")
            local qid = m:GetAttribute("quest")
            local pos = getModelPos(m)
            if gid and qid and pos then
                if seenId[gid] then
                    for _, entry in ipairs(list) do
                        if entry.id == gid then entry.model = m; entry.pos = pos; break end
                    end
                else
                    seenId[gid] = true
                    table.insert(list, { id = gid, quest = qid, pos = pos, model = m })
                end
            end
        end
    end
    return list
end

local function isCollectQuest(qi)
    if not qi then return false end
    local t = string.lower(tostring(qi.title or ""))
    local id = string.lower(tostring(qi.id or ""))
    if qi.enemy and qi.enemy ~= "" then return false end
    if qi.boss and qi.boss ~= "" then return false end
    return (t:find("kitten") or t:find("pup") or t:find("hound") or t:find("herb") or t:find("scroll") or t:find("suppl") or id:find("lost_") or id:find("medicinal")) ~= nil
end

local function findBestQuestGiver(myPos)
    local all = collectAllQuestGivers()
    if #all == 0 then return nil, nil end
    local myLvl = getPlayerLevel()
    local wantRank = F.QuestRank or "Best"
    local bestRankObj = questsCfg and questsCfg.best_rank and questsCfg.best_rank(myLvl)
    local gameBestRankId = bestRankObj and bestRankObj.id or "F"

    if F.FollowGamePointer and uiState and uiState.recommended then
        local okR, rec = pcall(uiState.recommended)
        if okR and type(rec) == "table" and rec.quest and rec.at then
            local qiRec = questsCfg and questsCfg.get and questsCfg.get(rec.quest)
            if not (F.SkipCollectQuests and isCollectQuest(qiRec)) then
                local bestMatch, bestDist = nil, math.huge
                for _, g in ipairs(all) do
                    if g.quest == rec.quest and g.pos then
                        local d = (g.pos - rec.at).Magnitude
                        if d < bestDist then bestDist = d; bestMatch = g end
                    end
                end
                if bestMatch then return bestMatch, qiRec end
            end
        end
    end

    local bestGiver, bestQi, bestScore = nil, nil, -math.huge
    for _, g in ipairs(all) do
        local qi = questsCfg and questsCfg.get and questsCfg.get(g.quest)
        if qi and g.pos and myLvl >= (tonumber(qi.level) or 1) then
            if not (F.SkipCollectQuests and isCollectQuest(qi)) then
                if (wantRank == "Best") or (qi.rank == wantRank) then
                    local rScore = (RANK_PRIORITY[qi.rank] or 1) * 10000
                    if wantRank == "Best" and qi.rank == gameBestRankId then rScore = rScore + 25000 end
                    if not isCollectQuest(qi) then rScore = rScore + 500 end
                    local score = rScore - (g.pos - myPos).Magnitude * 0.25
                    if score > bestScore then bestScore = score; bestGiver = g; bestQi = qi end
                end
            end
        end
    end

    if not bestGiver and wantRank ~= "Best" then
        for _, g in ipairs(all) do
            local qi = questsCfg and questsCfg.get and questsCfg.get(g.quest)
            if qi and g.pos and myLvl >= (tonumber(qi.level) or 1) then
                local score = (RANK_PRIORITY[qi.rank] or 1) * 10000 - (g.pos - myPos).Magnitude * 0.25
                if score > bestScore then bestScore = score; bestGiver = g; bestQi = qi end
            end
        end
    end
    return bestGiver, bestQi
end

local function acceptQuestFromGiver(giver)
    if not giver or not giver.id then return false end
    if (os.clock() - lastQuestActionAt) < 0.75 then return false end
    lastQuestActionAt = os.clock()
    if networkMod and networkMod.quest_talk and networkMod.quest_talk.Fire then
        pcall(networkMod.quest_talk.Fire, giver.id)
    end
    task.wait(0.08)
    if uiState and uiState.send and uiState.send.quest_accept then
        pcall(uiState.send.quest_accept, giver.id)
    end
    task.delay(0.18, function()
        if uiState and uiState.window and uiState.window() == "quest" and uiState.close_window then
            pcall(uiState.close_window)
        end
    end)
    return true
end

local function ensureAutoRepeat(q)
    if not F.AutoRepeatQuest or not q or not q.id or q.id == "" then return end
    if q.repeat_on == true then return end
    if (os.clock() - lastRepeatAt) < 1.8 then return end
    if q.repeat_free == true or (tonumber(q.repeat_free_left) or 0) > 0 then
        lastRepeatAt = os.clock()
        if uiState and uiState.send and uiState.send.quest_repeat then
            pcall(uiState.send.quest_repeat, true)
        end
    end
end

-- ==========================================
-- TARGET FINDERS
-- ==========================================
local function findQuestItem(myPos)
    local folder = workspace:FindFirstChild("quest_items")
    if not folder then return nil, nil end
    local uid = LocalPlayer and LocalPlayer.UserId
    local best, bestPos, bestDist = nil, nil, math.huge
    for _, ch in ipairs(folder:GetChildren()) do
        local owner = ch:GetAttribute("owner") or ch:GetAttribute("mission_owner")
        if owner == nil or owner == uid then
            local p = getModelPos(ch)
            if p then
                local d = (p - myPos).Magnitude
                if d < bestDist then bestDist = d; best = ch; bestPos = p end
            end
        end
    end
    return best, bestPos
end

local function interactWithItem(item)
    if not item or not item.Parent then return end
    local pp = item:FindFirstChildOfClass("ProximityPrompt") or item:FindFirstChildWhichIsA("ProximityPrompt", true)
    if pp and fireproximityprompt then pcall(fireproximityprompt, pp) end
    local _, hrp = getChar()
    if hrp and firetouchinterest then
        local part = item:IsA("BasePart") and item or item:FindFirstChildWhichIsA("BasePart", true)
        if part then
            pcall(firetouchinterest, hrp, part, 0)
            pcall(firetouchinterest, hrp, part, 1)
        end
    end
end

local function findQuestEnemy(myPos, q, qi)
    local folder = workspace:FindFirstChild("quest_enemies")
    if not folder then return nil, nil end
    local uid = LocalPlayer and LocalPlayer.UserId
    local allyAttr = uid and ("mission_ally_" .. tostring(uid)) or ""
    local wantEnemy = qi and qi.enemy or nil
    local bestOwned, ownedDist = nil, math.huge
    local bestMatch, matchDist = nil, math.huge

    for _, m in ipairs(folder:GetChildren()) do
        if isAliveModel(m) then
            local pos = getModelPos(m)
            if pos then
                local d = (pos - myPos).Magnitude
                local isMine = (uid and (m:GetAttribute("mission_owner") == uid or m:GetAttribute("owner") == uid or m:GetAttribute(allyAttr) == true))
                if isMine then
                    if d < ownedDist then ownedDist = d; bestOwned = m end
                elseif wantEnemy and m:GetAttribute("enemy") == wantEnemy then
                    if d < matchDist then matchDist = d; bestMatch = m end
                end
            end
        end
    end
    local pick = bestOwned or bestMatch
    return pick, pick and getModelPos(pick) or nil
end

local function findQuestZonePos(q, qi)
    if q and q.area and tostring(typeof(q.area)) == "Vector3" then return q.area end
    local zones = workspace:FindFirstChild("quest_zones")
    if not zones or not qi then return nil end
    local qid = qi.id
    local qRank = string.lower(tostring(qi.rank or ""))
    local fallback = nil
    for _, p in ipairs(zones:GetChildren()) do
        if p:IsA("BasePart") then
            if qid and p:GetAttribute("quest") == qid then return p.Position end
            local ranks = string.lower(tostring(p:GetAttribute("ranks") or ""))
            if qRank ~= "" and ranks:find(qRank, 1, true) and not fallback then fallback = p.Position end
        end
    end
    return fallback
end

local function findBossTarget(myPos)
    local want = F.BossTarget or "Any"
    local candidates, seen = {}, {}
    for _, m in ipairs(CollectionService:GetTagged("boss")) do
        if isAliveModel(m) and not seen[m] then seen[m] = true; table.insert(candidates, m) end
    end
    local bFolder = workspace:FindFirstChild("bosses")
    if bFolder then
        for _, m in ipairs(bFolder:GetChildren()) do
            if isAliveModel(m) and not seen[m] then seen[m] = true; table.insert(candidates, m) end
        end
    end
    local best, bestPos, bestDist = nil, nil, math.huge
    for _, m in ipairs(candidates) do
        local bid = tostring(m:GetAttribute("boss") or "")
        if want == "Any" or bid == want or m.Name == want then
            local pos = getModelPos(m)
            if pos then
                local d = (pos - myPos).Magnitude
                if d < bestDist then bestDist = d; best = m; bestPos = pos end
            end
        end
    end
    return best, bestPos
end

local function findKuromuTarget()
    local km = workspace:FindFirstChild("Kuromu")
    if km and isAliveModel(km) then return km, getModelPos(km) end
    return nil, nil
end

local function getKuromuArenaPos()
    local km = workspace:FindFirstChild("Kuromu")
    if km then local p = getModelPos(km); if p then return p end end
    local kf = workspace:FindFirstChild("kuromu")
    if kf then
        for _, ch in ipairs(kf:GetChildren()) do
            local p = getModelPos(ch); if p then return p end
        end
    end
    return Vector3.new(3050, -248, -1020)
end

local function findTrainingPost(myPos)
    local best, bestPos, bestDist = nil, nil, math.huge
    for _, folderName in ipairs({ "training_posts", "dummies" }) do
        local f = workspace:FindFirstChild(folderName)
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if isAliveModel(m) then
                    local p = getModelPos(m)
                    if p then
                        local d = (p - myPos).Magnitude
                        if d < bestDist then bestDist = d; best = m; bestPos = p end
                    end
                end
            end
        end
    end
    return best, bestPos
end

local function findNearestMob(myPos)
    local best, bestPos, bestDist = nil, nil, math.huge
    for _, folderName in ipairs({ "quest_enemies", "bosses" }) do
        local f = workspace:FindFirstChild(folderName)
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if isAliveModel(m) then
                    local p = getModelPos(m)
                    if p then
                        local d = (p - myPos).Magnitude
                        if d < bestDist then bestDist = d; best = m; bestPos = p end
                    end
                end
            end
        end
    end
    return best, bestPos
end

-- ==========================================
-- SMART COMBAT & BYPASS ENGINE
-- ==========================================
local function ensureCombatEquipped()
    if not uiState then return end
    local prof = uiState.profile and uiState.profile()
    local hasWeapon = prof and type(prof.weapon) == "string" and prof.weapon ~= ""
    if F.UseWeapon and hasWeapon then
        if not (uiState.weapon_equipped and uiState.weapon_equipped() == true) then
            if combatClient and combatClient.toggle_weapon then
                pcall(combatClient.toggle_weapon)
            elseif networkMod and networkMod.melee_equip and networkMod.melee_equip.Fire then
                pcall(networkMod.melee_equip.Fire, "weapon")
            end
        end
    else
        if not (uiState.melee_equipped and uiState.melee_equipped() == true) then
            if combatClient and combatClient.toggle then
                pcall(combatClient.toggle)
            elseif networkMod and networkMod.melee_equip and networkMod.melee_equip.Fire then
                pcall(networkMod.melee_equip.Fire, "fists")
            end
        end
    end
end

local function applyAntiStun(hrp, hum)
    if not F.AntiStun then return end
    if hrp and knockbackMod then
        if knockbackMod.stop_follow then pcall(knockbackMod.stop_follow, hrp) end
        if knockbackMod.stop then pcall(knockbackMod.stop, hrp) end
    end
    if hum then pcall(function() hum.PlatformStand = false end) end
end

local function tryAutoSubstitution()
    if not F.AutoSubstitute or not substitutionClient then return false end
    if (os.clock() - lastSubAt) < 0.8 then return false end
    local okW, wanted = pcall(substitutionClient.wanted)
    if okW and wanted == true then
        local okR, rem = pcall(substitutionClient.remaining)
        if okR and (tonumber(rem) or 0) <= 0 then
            lastSubAt = os.clock()
            pcall(substitutionClient.go)
            return true
        end
    end
    return false
end

local function tryAutoMode()
    if not F.AutoMode or not chakraClient or not uiState then return end
    if (os.clock() - lastModeAt) < 4.0 then return end
    local curMode = uiState.mode and tonumber(uiState.mode()) or 0
    if curMode > 0 then return end
    if getChakraPct() < 0.45 then return end

    lastModeAt = os.clock()
    local rs = uiState.rolls and uiState.rolls()
    local bl = rs and rs.bloodline
    local activeBl = bl and bl.slots and bl.slots[bl.selected]
    if activeBl and modesCfg and modesCfg.get then
        local mInfo = modesCfg.get(activeBl)
        if mInfo and mInfo.tomoe and chakraClient.go_level then
            pcall(chakraClient.go_level, 1)
        end
    end
end

local function handleAutoChakra()
    if not F.AutoChakra or not chakraClient then return false end
    local pct = getChakraPct()
    local isCh = chakraClient.charging and chakraClient.charging() == true
    if isCh then
        if pct >= 0.82 then
            pcall(chakraClient.hold, false)
            if chakraClient.stop then pcall(chakraClient.stop) end
            return false
        end
        setTask(string.format("Charging Chakra (%d%%)...", math.floor(pct * 100)))
        local _, hrp = getChar()
        if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
        return true
    end
    if pct < (tonumber(F.MinChakraPct) or 0.25) then
        setTask(string.format("Charging Chakra (%d%%)...", math.floor(pct * 100)))
        local _, hrp = getChar()
        if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
        pcall(chakraClient.hold, true)
        return true
    end
    return false
end

-- Pick next ready offensive skill (respects BypassSkillCD when ON)
local function pickReadySkill()
    if not F.UseSkills or not uiState or not uiState.skills then return nil end
    local now = os.clock()
    local minGap = F.BypassSkillCD and 0.90 or 0.70
    if (now - lastSkillAt) < minGap then return nil end
    if isCastingOrCharging() then return nil end

    -- Never cast skills immediately on startup before actually engaging target!
    if (now - engagedSince) < 0.45 then return nil end

    if F.BypassSkillCD and uiState.cooldowns then
        pcall(uiState.cooldowns, {})
    end

    local _, curChakra = getChakraPct()
    local skills = uiState.skills()
    if type(skills) ~= "table" then return nil end

    for _, sk in ipairs(skills) do
        if type(sk) == "table" and sk.id and not SKIP_SKILLS[sk.id] then
            local cost = tonumber(sk.cost) or 0
            local cd = (uiState.cooldown_left and tonumber(uiState.cooldown_left(sk.id))) or 0
            if (F.BypassSkillCD or cd <= 0) and curChakra >= cost then
                return {
                    id = sk.id,
                    name = sk.name or sk.id,
                    isClose = isCloseSkill(sk.id),
                    wantedAt = now,
                }
            end
        end
    end
    return nil
end

local function fireLockedSkill(sk, hrp, targetPos)
    if not sk or not uiState or not uiState.use_skill then return false end
    -- Clear any stuck aiming or corrupted cast state
    if uiState.aiming and uiState.aiming() ~= nil then
        pcall(uiState.aiming, nil)
    end
    if uiState.cast and type(uiState.cast()) ~= "table" and uiState.cast() ~= nil then
        pcall(uiState.cast, nil)
    end
    if hrp and targetPos then
        hrp.CFrame = CFrame.lookAt(hrp.Position, targetPos)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
    lastSkillAt = os.clock()
    castLockUntil = os.clock() + 1.35
    local okCast, casted = pcall(uiState.use_skill, sk.id, "now")
    -- Auto-release aim if skill entered aiming state
    task.delay(0.12, function()
        if uiState and uiState.aiming and uiState.aiming() ~= nil and uiState.release_aim then
            pcall(uiState.release_aim)
        end
    end)
    return okCast and casted == true
end

local function tryMeleeAttack(target, hrp, targetPos)
    if not F.AutoAttack then return end
    local now = os.clock()
    if (now - lastAttackAt) < 0.14 then return end
    if isCastingOrCharging() then return end

    ensureCombatEquipped()
    lastAttackAt = now
    if combatClient and combatClient.attack then
        pcall(combatClient.attack)
    end

    -- Extended Hit M1: ensures hits connect reliably from Above / Below / Behind (within REACH 20)
    if F.ExtendedHitM1 and target and hrp and targetPos and networkMod and networkMod.melee_hit and networkMod.melee_hit.Fire then
        local d = (targetPos - hrp.Position).Magnitude
        if d <= 15.5 and (now - lastDirectHitAt) >= 0.22 then
            lastDirectHitAt = now
            comboStep = (comboStep % 4) + 1
            pcall(networkMod.melee_hit.Fire, { step = comboStep, targets = { target } })
        end
    end
end

local function trackKillIfDead(target)
    if not target or lastEnemyKillCounted[target] then return end
    local hum = target:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then
        lastEnemyKillCounted[target] = true
        F.Kills = (F.Kills or 0) + 1
    end
end

local function computeCombatPosition(target, targetPos, desiredRange)
    local mode = F.AttackPosition or "Behind"
    local hOff = math.clamp(tonumber(F.HeightOffset) or 6.5, 3.0, 14.0)

    if mode == "Above" then
        return targetPos + Vector3.new(0, hOff, 0), false
    elseif mode == "Below" then
        return targetPos - Vector3.new(0, hOff, 0), true
    elseif mode == "Front" then
        local tRoot = target:FindFirstChild("HumanoidRootPart")
        if tRoot and tRoot:IsA("BasePart") then
            local fwd = Vector3.new(tRoot.CFrame.LookVector.X, 0, tRoot.CFrame.LookVector.Z)
            if fwd.Magnitude > 0.1 then
                return targetPos + fwd.Unit * desiredRange, false
            end
        end
        return targetPos + Vector3.new(0, 0, desiredRange), false
    else -- "Behind"
        local tRoot = target:FindFirstChild("HumanoidRootPart")
        if tRoot and tRoot:IsA("BasePart") then
            local back = Vector3.new(-tRoot.CFrame.LookVector.X, 0, -tRoot.CFrame.LookVector.Z)
            if back.Magnitude > 0.1 then
                return targetPos + back.Unit * desiredRange, false
            end
        end
        return targetPos - Vector3.new(0, 0, desiredRange), false
    end
end

local function engageTarget(target, targetPos, dt, extraRange)
    if not target or not targetPos then
        updateLockVisual(nil)
        return
    end
    local char, hrp, hum = getChar()
    if not char or not hrp then return end

    if engagedTarget ~= target then
        engagedTarget = target
        engagedSince = os.clock()
        pendingSkill = nil
    end

    updateLockVisual(target)
    applyAntiStun(hrp, hum)
    tryAutoSubstitution()
    tryAutoMode()

    if handleAutoChakra() then return end

    local desiredRange = (tonumber(F.AttackRange) or 3.4) + (extraRange or 0)
    local distToTarget = (targetPos - hrp.Position).Magnitude

    -- Smart Skill Spacing:
    -- Close skills dash IN (~4.2 studs), Ranged skills step BACK (~RangedDist studs), Lock-On target, then cast!
    if F.UseSkills and distToTarget <= 38 then
        if not pendingSkill or (os.clock() - pendingSkill.wantedAt) > 2.2 then
            pendingSkill = pickReadySkill()
        end
        if pendingSkill then
            local wantDist = F.SmartSkillSpacing
                and (pendingSkill.isClose and (desiredRange + 0.8) or math.clamp(tonumber(F.RangedDist) or 16, 10, 26))
                or desiredRange

            local dirFromTarget = hrp.Position - targetPos
            local flatDir = Vector3.new(dirFromTarget.X, 0, dirFromTarget.Z)
            if flatDir.Magnitude < 0.2 then flatDir = Vector3.new(0, 0, 1) end
            local skillSpot = pendingSkill.isClose
                and (targetPos + flatDir.Unit * wantDist)
                or (targetPos + flatDir.Unit * wantDist + Vector3.new(0, 2.0, 0))

            local dSpot = moveStepToward(skillSpot, dt, 2.2, targetPos, false)
            local curD = (targetPos - hrp.Position).Magnitude
            local readyToFire = pendingSkill.isClose
                and (curD <= wantDist + 3.0)
                or (curD >= wantDist - 3.5 and dSpot <= 3.0)

            if readyToFire then
                local skToFire = pendingSkill
                pendingSkill = nil
                fireLockedSkill(skToFire, hrp, targetPos)
                return
            else
                return
            end
        end
    end

    -- Standard Attack Position (Behind / Above / Below / Front)
    local standPos, allowUnder = computeCombatPosition(target, targetPos, desiredRange)
    local distToStand = moveStepToward(standPos, dt, 1.4, targetPos, allowUnder)

    if distToStand <= 3.0 or distToTarget <= desiredRange + (tonumber(F.HeightOffset) or 6.5) + 2.0 then
        local lookPt = (F.AttackPosition == "Above" or F.AttackPosition == "Below") and targetPos or Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z)
        if (lookPt - hrp.Position).Magnitude > 0.1 then
            hrp.CFrame = CFrame.lookAt(hrp.Position, lookPt)
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        tryMeleeAttack(target, hrp, targetPos)
    end

    trackKillIfDead(target)
end

-- ==========================================
-- AUTO STATS & AUTO REWARDS
-- ==========================================
local function handleAutoStatsAndRewards()
    local now = os.clock()
    if F.AutoStat and (now - lastStatAt) >= 1.2 and uiState and uiState.profile and uiState.send and uiState.send.stats_add then
        local prof = uiState.profile()
        local pts = prof and tonumber(prof.stat_points) or 0
        if pts > 0 then
            lastStatAt = now
            pcall(uiState.send.stats_add, F.StatTarget or "strength", math.min(pts, 10))
        end
    end
    if F.AutoClaimRewards and (now - lastRewardAt) >= 30.0 then
        lastRewardAt = now
        if Fn.claimDailyReward then pcall(Fn.claimDailyReward, true) end
        if Fn.claimReadyPlaytimeRewards then pcall(Fn.claimReadyPlaytimeRewards, true) end
    end
end

-- ==========================================
-- TELEPORT & LIVE BOSS HELPERS
-- ==========================================
function Fn.getTeleportLocations()
    local locs = {}
    local function addLoc(key, label, pos)
        if pos then table.insert(locs, { Key = key, Label = label, Pos = pos }) end
    end
    local rankNpcs = workspace:FindFirstChild("rank_npcs")
    if rankNpcs then
        for _, m in ipairs(rankNpcs:GetChildren()) do
            local p = getModelPos(m)
            if p then addLoc("npc_" .. m.Name, m.Name, p + Vector3.new(0, 3, 4)) end
        end
    end
    local ramen = workspace:FindFirstChild("ramen_stand")
    if ramen then addLoc("ramen", "Ramen Stand", getModelPos(ramen)) end
    local cm = workspace:FindFirstChild("chakra_master")
    if cm then addLoc("chakra_master", "Chakra Master", getModelPos(cm)) end
    addLoc("kuromu_arena", "Kuromu Arena", getKuromuArenaPos() + Vector3.new(0, 4, 14))
    local tp = workspace:FindFirstChild("training_posts")
    if tp and #tp:GetChildren() > 0 then
        local p = getModelPos(tp:GetChildren()[1])
        if p then addLoc("training", "Training Posts", p + Vector3.new(0, 3, 5)) end
    end
    return locs
end

function Fn.getAliveBossSummary()
    local names, seen = {}, {}
    for _, m in ipairs(CollectionService:GetTagged("boss")) do
        if isAliveModel(m) and not seen[m] then
            seen[m] = true
            local hum = m:FindFirstChildOfClass("Humanoid")
            local hpPct = hum and hum.MaxHealth > 0 and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
            table.insert(names, string.format("%s (%d%%)", m.Name, hpPct))
        end
    end
    local km = workspace:FindFirstChild("Kuromu")
    if km and isAliveModel(km) then
        local hum = km:FindFirstChildOfClass("Humanoid")
        local hpPct = hum and hum.MaxHealth > 0 and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
        table.insert(names, string.format("Kuromu (%d%%)", hpPct))
    end
    return (#names > 0) and table.concat(names, " · ") or "No bosses currently active"
end

-- ==========================================
-- MAIN FARM MODES
-- ==========================================
local function stepQuestMode(hrp, dt)
    local q = uiState and uiState.quest and uiState.quest()
    local curQId = (type(q) == "table" and type(q.id) == "string") and q.id or ""

    if lastQuestId ~= "" and curQId == "" then
        F.QuestsDone = (F.QuestsDone or 0) + 1
    end
    lastQuestId = curQId

    if curQId ~= "" then
        ensureAutoRepeat(q)
        local qi = questsCfg and questsCfg.get and questsCfg.get(curQId)
        local qTitle = (qi and qi.title) or curQId

        local item, itemPos = findQuestItem(hrp.Position)
        if item and itemPos then
            updateLockVisual(nil)
            setTask("Collecting Quest Item: " .. qTitle)
            local dist = moveStepToward(itemPos, dt, 4.0, itemPos, false)
            if dist <= 6.5 then interactWithItem(item) end
            return
        end

        local enemy, enemyPos = findQuestEnemy(hrp.Position, q, qi)
        if enemy and enemyPos then
            setTask(string.format("Fighting %s (%s/%s)", enemy.Name, tostring(q.progress or 0), tostring((qi and qi.count) or "?")))
            engageTarget(enemy, enemyPos, dt, 0)
            return
        end

        if qi and qi.boss then
            local boss, bossPos = findBossTarget(hrp.Position)
            if boss and bossPos then
                setTask("Fighting Quest Boss: " .. boss.Name)
                engageTarget(boss, bossPos, dt, 1.2)
                return
            end
        end

        updateLockVisual(nil)
        local zPos = findQuestZonePos(q, qi)
        if zPos then
            setTask("Traveling to Quest Zone: " .. qTitle)
            moveStepToward(zPos, dt, 6.0, zPos, false)
            return
        end
        setTask("Waiting for Quest Enemies: " .. qTitle)
        return
    end

    updateLockVisual(nil)
    local giver, qi = findBestQuestGiver(hrp.Position)
    if giver and giver.pos then
        local title = (qi and qi.title) or giver.quest
        local rank = (qi and qi.rank) or "?"
        local talkDist = (questsCfg and tonumber(questsCfg.TALK_DISTANCE)) or 12
        local dist = moveStepToward(giver.pos, dt, math.max(5.0, talkDist - 4.0), giver.pos, false)
        if dist <= talkDist - 1.5 then
            setTask(string.format("Accepting Quest [%s] %s", rank, title))
            acceptQuestFromGiver(giver)
        else
            setTask(string.format("Moving to Quest Giver [%s] %s (%dm)", rank, title, math.floor(dist)))
        end
    else
        setTask("Scanning for Quest NPC...")
    end
end

local function stepBossMode(hrp, dt)
    local boss, bossPos = findBossTarget(hrp.Position)
    if boss and bossPos then
        local hum = boss:FindFirstChildOfClass("Humanoid")
        local hpPct = (hum and hum.MaxHealth > 0) and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
        setTask(string.format("Hunting Boss: %s (%d%%)", boss.Name, hpPct))
        engageTarget(boss, bossPos, dt, 1.5)
    else
        updateLockVisual(nil)
        setTask("Waiting for Boss Spawn (Auto-Scanning)...")
        handleAutoChakra()
    end
end

local function stepKuromuMode(hrp, dt)
    local km, kmPos = findKuromuTarget()
    if km and kmPos then
        local hum = km:FindFirstChildOfClass("Humanoid")
        local hpPct = (hum and hum.MaxHealth > 0) and math.floor((hum.Health / hum.MaxHealth) * 100) or 100
        setTask(string.format("Fighting Kuromu (%d%%)", hpPct))
        engageTarget(km, kmPos, dt, 5.5)
    else
        updateLockVisual(nil)
        local arenaPos = getKuromuArenaPos() + Vector3.new(0, 4, 16)
        local dist = (arenaPos - hrp.Position).Magnitude
        if dist > 20 then
            setTask(string.format("Traveling to Kuromu Arena (%dm)", math.floor(dist)))
            moveStepToward(arenaPos, dt, 12.0, arenaPos, false)
        else
            setTask("Waiting for Kuromu Spawn...")
            handleAutoChakra()
        end
    end
end

local function stepTrainingMode(hrp, dt)
    local post, postPos = findTrainingPost(hrp.Position)
    if post and postPos then
        setTask("Attacking Training Post")
        engageTarget(post, postPos, dt, 0.2)
    else
        updateLockVisual(nil)
        setTask("No Training Posts nearby")
    end
end

local function stepNearestMobMode(hrp, dt)
    local mob, mobPos = findNearestMob(hrp.Position)
    if mob and mobPos then
        setTask("Fighting: " .. mob.Name)
        engageTarget(mob, mobPos, dt, 0)
    else
        updateLockVisual(nil)
        setTask("No enemies nearby")
    end
end

function Fn.stopAutoFarm(reason, silent)
    farmToken = farmToken + 1
    F.Enabled = false
    F.IsRunning = false
    pendingSkill = nil
    engagedTarget = nil
    updateLockVisual(nil)
    if chakraClient and chakraClient.charging and chakraClient.charging() then
        pcall(chakraClient.hold, false)
        if chakraClient.stop then pcall(chakraClient.stop) end
    end
    stopMovement()
    setTask(reason or "Farm Stopped")
    if not silent and reason and reason ~= "" then
        Fn.notify("Auto Farm", reason, 2.5)
    end
    if Fn.syncFarmUi then pcall(Fn.syncFarmUi) end
end

function Fn.startAutoFarm(silent)
    if F.IsRunning then return end
    farmToken = farmToken + 1
    local myToken = farmToken
    F.Enabled = true
    F.IsRunning = true
    pendingSkill = nil
    engagedTarget = nil
    engagedSince = os.clock()
    setTask("Starting Auto Farm...")
    if not silent then
        Fn.notify("Auto Farm", "Started Auto Farm (" .. tostring(F.Mode) .. " mode)!", 2.5)
    end
    if Fn.syncFarmUi then pcall(Fn.syncFarmUi) end

    task.spawn(function()
        local lastTick = os.clock()
        while State.Alive and F.Enabled and farmToken == myToken do
            local now = os.clock()
            local dt = math.clamp(now - lastTick, 0.01, 0.08)
            lastTick = now

            handleAutoStatsAndRewards()

            local char, hrp = getChar()
            if not char or not hrp then
                updateLockVisual(nil)
                setTask("Waiting for character respawn...")
                task.wait(0.4)
            else
                local mode = F.Mode or "Quest"
                local okStep, errStep = pcall(function()
                    if mode == "Quest" then
                        stepQuestMode(hrp, dt)
                    elseif mode == "Boss" then
                        stepBossMode(hrp, dt)
                    elseif mode == "Kuromu" then
                        stepKuromuMode(hrp, dt)
                    elseif mode == "Training" then
                        stepTrainingMode(hrp, dt)
                    else
                        stepNearestMobMode(hrp, dt)
                    end
                end)
                if not okStep then
                    warn("[ShinobiOrigins Farm]", errStep)
                    task.wait(0.25)
                end
            end

            RunService.Heartbeat:Wait()
        end

        if farmToken == myToken then
            F.IsRunning = false
            updateLockVisual(nil)
            stopMovement()
        end
    end)
end

-- Background ESP & cleanup watcher
task.spawn(function()
    while State.Alive do
        pcall(syncBossEsp)
        task.wait(0.6)
    end
    clearAllEsp()
    updateLockVisual(nil)
    if aimClient and origAimPoint then
        aimClient.point = origAimPoint
    end
end)

-- Heal any corrupted uiState.cast on load
if uiState and uiState.cast then
    local okC, cv = pcall(uiState.cast)
    if okC and cv ~= nil and type(cv) ~= "table" then
        pcall(uiState.cast, nil)
    end
end

-- Auto-resume if hot-reloaded while running
if F.Enabled then
    task.defer(function()
        if State.Alive and F.Enabled then
            Fn.startAutoFarm(true)
        end
    end)
end
