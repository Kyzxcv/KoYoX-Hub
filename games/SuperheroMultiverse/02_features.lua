-- Superhero Multiverse Features Engine (by KoYoX)
local S = ...

local RunService         = S.RunService
local PathfindingService = S.PathfindingService
local Workspace          = workspace
local LocalPlayer        = S.LocalPlayer
local Cfg, State, Conns, Fn = S.Cfg, S.State, S.Conns, S.Fn

local Mods               = S.Mods or {}
local RF                 = Mods.RF or {}
local ClassesData        = Mods.ClassesData
local PowersData         = Mods.PowersData
local BaseMoves          = Mods.BaseMoves
local ItemsData          = Mods.ItemsData
local MilestonesData     = Mods.MilestonesData
local CombatController   = Mods.CombatController
local MovementController = Mods.MovementController
local PowersShopCtrl     = Mods.PowersShopController
local DropsController    = Mods.DropsController

local HeldItems = nil
do
    local util = S.ReplicatedStorage and S.ReplicatedStorage:FindFirstChild("Utility")
    local hi = util and util:FindFirstChild("HeldItems")
    if hi then pcall(function() HeldItems = require(hi) end) end
end

local farmToken = 0
local spinToken = 0
local colorSpinToken = 0
local lastM1At = 0
local lastSkillAt = 0
local lastDashAt = 0
local lastQuestAcceptAt = 0
local lastDropScanAt = 0
local lastGiftClaimAt = 0
local lastMilestoneAt = 0
local lastStatAddAt = 0
local lastPowerBuyAt = 0

-- ==========================================
-- CHARACTER & MOVEMENT HELPERS
-- ==========================================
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

if not Conns.smNoclip then
    Conns.smNoclip = RunService.Stepped:Connect(function()
        if not State.Alive then return end
        if State.NoClip and State.AutoLevelFarm then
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
        local p = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
        if p then return p.Position end
        local ok, piv = pcall(function() return inst:GetPivot().Position end)
        if ok then return piv end
    end
    return nil
end

local function isAliveMob(m)
    if not m or not m.Parent then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    local pos = getModelPos(m)
    return hum ~= nil and hum.Health > 0 and pos ~= nil
end

local function buildObstacleRay()
    local params = RaycastParams.new()
    local excl = {}
    if LocalPlayer and LocalPlayer.Character then table.insert(excl, LocalPlayer.Character) end
    for _, name in ipairs({ "Mobs", "MobRigs", "Debris", "Zones", "Projectiles", "Drops", "NPCs" }) do
        local f = Workspace:FindFirstChild(name)
        if f then table.insert(excl, f) end
    end
    for _, p in ipairs(S.Players:GetPlayers()) do
        if p.Character then table.insert(excl, p.Character) end
    end
    params.FilterDescendantsInstances = excl
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.RespectCanCollide = true
    return params
end

local function setNativeSprint(on)
    if MovementController and type(MovementController.States) == "table" then
        MovementController.States.Running = (on == true)
    end
end

local function tryNativeDash()
    if not State.AutoDash or not CombatController or not CombatController.UseMove or not BaseMoves or not BaseMoves.Dash then
        return
    end
    local now = os.clock()
    if (now - lastDashAt) < 1.6 then return end
    lastDashAt = now
    pcall(function()
        CombatController:UseMove("Begin", { "Base", "Dash" }, nil, BaseMoves.Dash)
    end)
    task.delay(0.08, function()
        if State.Alive then
            pcall(function() CombatController:UseMove("End", { "Base", "Dash" }, nil, BaseMoves.Dash) end)
        end
    end)
end

-- 100% Legit Ground Pathfinding + Humanoid:MoveTo + Native Sprint & Dash (Zero Rubberband!)
local function walkLegitToward(targetPos, stopDist, isCancelledFn)
    local char, hum, hrp = getCharParts()
    if not char or not hum or not hrp or not targetPos then return false end

    setNativeSprint(true)
    local lastPathAt = 0
    local waypoints = nil
    local wpIdx = 1
    local lastProgressPos = hrp.Position
    local lastProgressAt = os.clock()

    while State.Alive do
        if isCancelledFn and isCancelledFn() then
            setNativeSprint(false)
            return false
        end
        char, hum, hrp = getCharParts()
        if not char or not hum or not hrp then
            setNativeSprint(false)
            return false
        end

        local cur = hrp.Position
        local flatDist = Vector3.new(targetPos.X - cur.X, 0, targetPos.Z - cur.Z).Magnitude
        if flatDist <= stopDist and math.abs(targetPos.Y - cur.Y) <= 10 then
            pcall(function() hum:MoveTo(cur) end)
            return true
        end

        setNativeSprint(true)
        local now = os.clock()

        -- Recompute path periodically or when far from target
        if flatDist > 24 and (not waypoints or wpIdx > #waypoints or (now - lastPathAt) >= 3.0) then
            lastPathAt = now
            local path = PathfindingService:CreatePath({
                AgentRadius = 2.5,
                AgentHeight = 5.5,
                AgentCanJump = true,
                AgentCanClimb = true,
                WaypointSpacing = 7,
            })
            local okP = pcall(function() path:ComputeAsync(cur, targetPos) end)
            if okP and path.Status == Enum.PathStatus.Success then
                local wps = path:GetWaypoints()
                if #wps >= 2 then
                    waypoints = wps
                    wpIdx = 2
                else
                    waypoints = nil
                end
            else
                waypoints = nil
            end
        end

        local moveGoal = targetPos
        local shouldJump = false
        if waypoints and wpIdx <= #waypoints then
            local wp = waypoints[wpIdx]
            local wpFlat = Vector3.new(wp.Position.X - cur.X, 0, wp.Position.Z - cur.Z).Magnitude
            if wpFlat <= 5.5 then
                wpIdx = wpIdx + 1
                if wpIdx <= #waypoints then
                    wp = waypoints[wpIdx]
                end
            end
            if wp then
                moveGoal = wp.Position
                if wp.Action == Enum.PathWaypointAction.Jump or (wp.Position.Y - cur.Y) > 2.2 then
                    shouldJump = true
                end
            end
        elseif (targetPos.Y - cur.Y) > 2.5 then
            shouldJump = true
        end

        pcall(function() hum:MoveTo(moveGoal) end)
        if shouldJump then
            hum.Jump = true
        end

        -- Stuck detection -> jump & refresh path
        if (cur - lastProgressPos).Magnitude >= 2.2 then
            lastProgressPos = cur
            lastProgressAt = now
        elseif (now - lastProgressAt) >= 0.75 then
            hum.Jump = true
            waypoints = nil
            lastProgressAt = now
        end

        -- Use legit game Dash on straight open segments
        if flatDist > 22 and not shouldJump then
            local moveDir = Vector3.new(moveGoal.X - cur.X, 0, moveGoal.Z - cur.Z)
            if moveDir.Magnitude > 6 and hrp.CFrame.LookVector:Dot(moveDir.Unit) > 0.82 then
                tryNativeDash()
            end
        end

        task.wait(0.08)
    end
    setNativeSprint(false)
    return false
end

local function moveStepToward(targetPos, stopDist, isCancelledFn)
    if (State.MoveMode or "LegitWalk") == "LegitWalk" then
        return walkLegitToward(targetPos, stopDist, isCancelledFn)
    end

    local char, hum, hrp = getCharParts()
    if not char or not hrp or not targetPos then return false end

    local terrainRay = buildTerrainRay()
    local obsRay = buildObstacleRay()
    local lastTick = os.clock()
    local lastSetPos = hrp.Position
    local throttleMult = 1.0
    local cruiseY = nil

    while State.Alive do
        if isCancelledFn and isCancelledFn() then return false end
        char, hum, hrp = getCharParts()
        if not char or not hrp then return false end
        if State.NoClip then setNoclip(true) end

        local cur = hrp.Position
        -- Detect server rubberband / AntiClip pull-back and auto-throttle smoothly
        if lastSetPos and (cur - lastSetPos).Magnitude > 14 then
            throttleMult = math.max(0.52, throttleMult * 0.78)
            cruiseY = math.max(cur.Y, targetPos.Y) + (tonumber(State.SkyArcHeight) or 52)
        else
            throttleMult = math.min(1.0, throttleMult + 0.015)
        end

        local finalGoal = Vector3.new(targetPos.X, targetPos.Y + 1.0, targetPos.Z)
        local flatVec = Vector3.new(finalGoal.X - cur.X, 0, finalGoal.Z - cur.Z)
        local flatDist = flatVec.Magnitude

        if (finalGoal - cur).Magnitude <= stopDist or (flatDist <= stopDist and math.abs(finalGoal.Y - cur.Y) <= 5.5) then
            hrp.AssemblyLinearVelocity = Vector3.zero
            return true
        end

        -- Sky-Arc routing: fly cleanly OVER buildings instead of clipping through walls (prevents AntiClip pullback!)
        local goal = finalGoal
        if flatDist > 22 then
            local probeDir = flatVec.Unit * math.min(flatDist, 28)
            local blockedAhead = Workspace:Raycast(cur + Vector3.new(0, 1.5, 0), probeDir, obsRay)
            if blockedAhead or cruiseY ~= nil then
                local wantY = math.max(cur.Y, finalGoal.Y + (tonumber(State.SkyArcHeight) or 52))
                if blockedAhead then
                    wantY = math.max(wantY, cur.Y + 18)
                end
                cruiseY = math.max(cruiseY or wantY, wantY)
                if cur.Y < (cruiseY - 3) then
                    -- Climb smoothly first so we don't scrape building facade
                    goal = Vector3.new(cur.X + flatVec.Unit.X * 6, cruiseY, cur.Z + flatVec.Unit.Z * 6)
                else
                    goal = Vector3.new(finalGoal.X, cruiseY, finalGoal.Z)
                end
            end
        else
            -- Close horizontally -> descend cleanly onto target
            cruiseY = nil
            goal = finalGoal
        end

        local delta = goal - cur
        local now = os.clock()
        local dt = math.clamp(now - lastTick, 0.01, 0.05)
        lastTick = now
        local baseSpeed = math.clamp(tonumber(State.MoveSpeed) or 48, 20, 100)
        local stepLen = (baseSpeed * throttleMult) * dt
        local nextPos = (stepLen >= delta.Magnitude) and goal or (cur + delta.Unit * stepLen)

        if Workspace.Terrain then
            local hit = Workspace:Raycast(Vector3.new(nextPos.X, nextPos.Y + 30, nextPos.Z), Vector3.new(0, -90, 0), terrainRay)
            if hit and nextPos.Y < (hit.Position.Y + 2.5) then
                nextPos = Vector3.new(nextPos.X, hit.Position.Y + 3.0, nextPos.Z)
            end
        end

        local lookAt = Vector3.new(finalGoal.X, nextPos.Y, finalGoal.Z)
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
        lastSetPos = nextPos
        RunService.Heartbeat:Wait()
    end
    return false
end

-- ==========================================
-- 1. QUEST & NPC HELPERS
-- ==========================================
local function findQuestNpc(npcName)
    local npcs = Workspace:FindFirstChild("NPCs")
    local qf = npcs and npcs:FindFirstChild("Quest")
    local found = qf and qf:FindFirstChild(npcName)
    if found then return found end
    if npcs then
        for _, sub in ipairs(npcs:GetDescendants()) do
            if sub:IsA("Model") and sub.Name == npcName then
                return sub
            end
        end
    end
    return nil
end

local function hasActiveQuestFor(questDef)
    local pd = Fn.getPlayerData()
    local qs = pd and pd.Quests
    if type(qs) ~= "table" then return false end
    for k, q in pairs(qs) do
        if type(q) == "table" then
            if q.NPC == questDef.Npc or q.Quest == questDef.Npc or q.Name == questDef.Npc or tostring(k) == questDef.Npc or tostring(k) == questDef.Key then
                return true
            end
            if type(q.Objectives) == "table" then
                for _, obj in pairs(q.Objectives) do
                    if type(obj) == "table" and obj.Name == questDef.Mob then
                        return true
                    end
                end
            end
        end
    end
    return false
end

local function getActiveQuestMobName()
    local pd = Fn.getPlayerData()
    local qs = pd and pd.Quests
    if type(qs) ~= "table" then return nil end
    for _, q in pairs(qs) do
        if type(q) == "table" and type(q.Objectives) == "table" then
            for _, obj in pairs(q.Objectives) do
                if type(obj) == "table" and obj.Type == "Eliminate" and type(obj.Name) == "string" then
                    local prog = tonumber(obj.Progress or obj.Current or 0) or 0
                    local tgt = tonumber(obj.Target or 1) or 1
                    if prog < tgt then
                        return obj.Name, prog, tgt
                    end
                end
            end
        end
    end
    return nil
end

function Fn.acceptQuest(questDef, isCancelledFn)
    if not questDef or not RF.NPC_Talk or not RF.NPC_Option then return false end
    if (os.clock() - lastQuestAcceptAt) < 2.2 then return false end
    lastQuestAcceptAt = os.clock()

    local npc = findQuestNpc(questDef.Npc)
    local npcPos = npc and getModelPos(npc)
    local _, _, hrp = getCharParts()
    if npcPos and hrp and (hrp.Position - npcPos).Magnitude > 14 then
        State.TaskText = "Traveling to accept quest: " .. tostring(questDef.Label)
        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
        moveStepToward(npcPos, 8.5, isCancelledFn)
    end

    local npcId = npc and npc:GetAttribute("ID") or nil
    pcall(function() RF.NPC_Talk:InvokeServer(questDef.Npc, npcId) end)
    task.wait(0.12)
    local okOpt = pcall(function() RF.NPC_Option:InvokeServer(questDef.Npc, questDef.Opt) end)
    task.wait(0.10)
    if RF.NPC_EndTalk then
        pcall(function() RF.NPC_EndTalk:InvokeServer(questDef.Npc) end)
    end
    if RF.Quest_AutoChoice then
        pcall(function() RF.Quest_AutoChoice:InvokeServer(true) end)
    end
    return okOpt
end

function Fn.teleportToNpc(npcName)
    local npc = findQuestNpc(npcName)
    local pos = npc and getModelPos(npc)
    if not pos then
        Fn.notify("Teleport", "NPC not found: " .. tostring(npcName), 2.5)
        return false
    end
    local _, _, hrp = getCharParts()
    if not hrp then return false end
    task.spawn(function()
        setNoclip(true)
        moveStepToward(pos + Vector3.new(0, 2, 4), 6.0, function() return not State.Alive end)
        if not State.AutoLevelFarm then setNoclip(false) end
        Fn.notify("Teleport", "Arrived at " .. tostring(npcName), 2.0)
    end)
    return true
end

-- ==========================================
-- 2. COMBAT ENGINE (NATIVE COMBAT CONTROLLER)
-- ==========================================
local function isMoveOnCooldown(ownerName, moveName)
    if not CombatController or type(CombatController.Cooldowns) ~= "table" then return false end
    local key = tostring(ownerName) .. "_" .. tostring(moveName)
    local cd = CombatController.Cooldowns[key]
    if type(cd) == "number" and cd > os.clock() then return true end
    return false
end

local function triggerMove(pathTbl, slotIdx, moveCfg)
    if not CombatController or not CombatController.UseMove then return end
    if not pathTbl or not moveCfg then return end
    if isMoveOnCooldown(pathTbl[1], pathTbl[2]) then return end
    pcall(function()
        CombatController:UseMove("Begin", pathTbl, slotIdx, moveCfg)
    end)
    task.delay(0.08, function()
        if not State.Alive then return end
        pcall(function()
            CombatController:UseMove("End", pathTbl, slotIdx, moveCfg)
        end)
    end)
end

local function castCombatMoves()
    local char = LocalPlayer and LocalPlayer.Character
    if not char or not CombatController then return end
    local now = os.clock()

    if State.UseM1 and BaseMoves and BaseMoves.LightAttack and (now - lastM1At) >= 0.16 then
        lastM1At = now
        triggerMove({ "Base", "LightAttack" }, nil, BaseMoves.LightAttack)
    end

    if (now - lastSkillAt) < 0.28 then return end

    -- Ability 1: Class Ability
    if State.UseClassSkill and ClassesData and ClassesData.Classes then
        local cVal = LocalPlayer:FindFirstChild("Class")
        local cName = cVal and tostring(cVal.Value) or nil
        local cInfo = cName and ClassesData.Classes[cName]
        if cInfo and cInfo.Ability and not isMoveOnCooldown(cName, cInfo.Ability.Name) then
            lastSkillAt = now
            triggerMove({ cName, cInfo.Ability.Name }, 1, cInfo.Ability)
            return
        end
    end

    -- Abilities 2..6: Weapon or Power Abilities
    if State.UsePowerSkills then
        local heldWep = HeldItems and HeldItems.Get and pcall(function() return HeldItems:Get(char, "Weapon") end) and HeldItems:Get(char, "Weapon") or nil
        if heldWep and ItemsData and ItemsData.Weapons then
            local wName = heldWep:GetAttribute("Name")
            local wInfo = wName and ItemsData.Weapons[wName]
            if wInfo and type(wInfo.Abilities) == "table" then
                for i, ab in ipairs(wInfo.Abilities) do
                    if ab and ab.Name and not isMoveOnCooldown(wName, ab.Name) then
                        lastSkillAt = now
                        triggerMove({ wName, ab.Name }, i + 1, ab)
                        return
                    end
                end
            end
        elseif PowersData and PowersData.Powers then
            local pVal = LocalPlayer:FindFirstChild("Power")
            local pName = pVal and tostring(pVal.Value) or nil
            local pInfo = pName and PowersData.Powers[pName]
            if pInfo and type(pInfo.Abilities) == "table" then
                for i, ab in ipairs(pInfo.Abilities) do
                    if ab and ab.Name and not isMoveOnCooldown(pName, ab.Name) then
                        lastSkillAt = now
                        triggerMove({ pName, ab.Name }, i + 1, ab)
                        return
                    end
                end
            end
        end
    end
end

local function findTargetMob(wantMobName, allowWorldEvent)
    local mobs = Workspace:FindFirstChild("Mobs")
    if not mobs then return nil end
    local _, _, hrp = getCharParts()
    if not hrp then return nil end

    -- Optional priority: World Event Bosses
    if allowWorldEvent then
        for _, m in ipairs(mobs:GetChildren()) do
            if m:IsA("Model") and isAliveMob(m) then
                local qm = tostring(m:GetAttribute("QuestMob") or m.Name)
                for _, evName in ipairs(Cfg.WorldEventMobs) do
                    if qm == evName or m.Name == evName then
                        return m, true
                    end
                end
            end
        end
    end

    local best, bestDist = nil, math.huge
    for _, m in ipairs(mobs:GetChildren()) do
        if m:IsA("Model") and isAliveMob(m) then
            local qm = tostring(m:GetAttribute("QuestMob") or m.Name)
            if qm ~= "Civilian" then
                local matches = (not wantMobName) or (qm == wantMobName) or (m.Name == wantMobName)
                if matches then
                    local pos = getModelPos(m)
                    local d = pos and (pos - hrp.Position).Magnitude or math.huge
                    if d < bestDist then
                        best, bestDist = m, d
                    end
                end
            end
        end
    end
    return best, false
end

local function engageMob(mob, isCancelledFn)
    local tStart = os.clock()
    local mPos = getModelPos(mob)
    local _, _, hrp = getCharParts()
    if not mPos or not hrp then return false end

    local isLegit = ((State.MoveMode or "LegitWalk") == "LegitWalk")

    if (hrp.Position - mPos).Magnitude > 14 then
        moveStepToward(mPos, isLegit and 6.5 or 8, function()
            return (isCancelledFn and isCancelledFn()) or not isAliveMob(mob)
        end)
    end

    local lastStepT = os.clock()
    while State.Alive and isAliveMob(mob) do
        if isCancelledFn and isCancelledFn() then return false end
        if (os.clock() - tStart) > 60 then break end

        local _, curHum, curHrp = getCharParts()
        local mHrp = mob:FindFirstChild("HumanoidRootPart") or mob.PrimaryPart
        mPos = mHrp and mHrp.Position or getModelPos(mob)
        if not curHum or not curHrp or not mPos then break end

        if isLegit then
            -- 100% Legit Ground Combat (Walk/Sprint behind mob with Humanoid:MoveTo, zero CFrame TP, zero rubberband!)
            local dist = math.clamp(tonumber(State.FarmDist) or 4.2, 2.0, 9.0)
            local backDir = mHrp and (-mHrp.CFrame.LookVector) or Vector3.new(0, 0, 1)
            local flatBack = Vector3.new(backDir.X, 0, backDir.Z)
            if flatBack.Magnitude > 0.05 then flatBack = flatBack.Unit else flatBack = Vector3.new(0, 0, 1) end
            local standPos = Vector3.new(mPos.X, curHrp.Position.Y, mPos.Z) + flatBack * dist

            local flatToMob = Vector3.new(mPos.X - curHrp.Position.X, 0, mPos.Z - curHrp.Position.Z).Magnitude
            if flatToMob > 24 then
                walkLegitToward(mPos, dist + 2, function()
                    return (isCancelledFn and isCancelledFn()) or not isAliveMob(mob)
                end)
                continue
            end

            setNativeSprint(flatToMob > (dist + 2.5))
            if (standPos - curHrp.Position).Magnitude > 2.2 then
                pcall(function() curHum:MoveTo(standPos) end)
                if (mPos.Y - curHrp.Position.Y) > 2.5 then curHum.Jump = true end
            else
                -- Already in melee range: face mob smoothly (yaw only, position untouched!)
                pcall(function() curHum:MoveTo(curHrp.Position) end)
                local lookFlat = Vector3.new(mPos.X, curHrp.Position.Y, mPos.Z)
                if (lookFlat - curHrp.Position).Magnitude > 0.2 then
                    curHrp.CFrame = CFrame.lookAt(curHrp.Position, lookFlat)
                end
            end

            if flatToMob <= 12 then
                castCombatMoves()
            end
            task.wait(0.06)
        else
            -- Optional SlowFly mode (only for classes with Flight or low speeds)
            if State.NoClip then setNoclip(true) end
            local standPos
            if State.FarmPosition == "Behind" and mHrp then
                local dist = math.clamp(tonumber(State.FarmDist) or 4.2, 2.0, 10.0)
                standPos = mPos - mHrp.CFrame.LookVector * dist + Vector3.new(0, 1.0, 0)
            else
                local h = math.clamp(tonumber(State.FarmHeight) or 6.5, 3.0, 14.0)
                standPos = mPos + Vector3.new(0, h, 0)
            end

            local curPos = curHrp.Position
            local delta = standPos - curPos
            local now = os.clock()
            local dt = math.clamp(now - lastStepT, 0.01, 0.05)
            lastStepT = now

            if delta.Magnitude > 18 then
                moveStepToward(standPos, 6, function()
                    return (isCancelledFn and isCancelledFn()) or not isAliveMob(mob)
                end)
                lastStepT = os.clock()
                continue
            end

            local maxStep = math.clamp(tonumber(State.MoveSpeed) or 34, 18, 80) * dt
            local nextPos = (delta.Magnitude > maxStep) and (curPos + delta.Unit * maxStep) or standPos

            curHrp.AssemblyLinearVelocity = Vector3.zero
            curHrp.AssemblyAngularVelocity = Vector3.zero
            if (mPos - nextPos).Magnitude > 0.2 then
                curHrp.CFrame = CFrame.lookAt(nextPos, mPos)
            else
                curHrp.CFrame = CFrame.new(nextPos)
            end

            if (mPos - nextPos).Magnitude <= 14 then
                castCombatMoves()
            end
            RunService.Heartbeat:Wait()
        end
    end

    setNativeSprint(false)
    if not isAliveMob(mob) then
        State.SessionKills = (State.SessionKills or 0) + 1
    end
    return true
end

-- ==========================================
-- 3. AUTO FARM BY LEVEL LOOP
-- ==========================================
function Fn.stopAutoLevelFarm(silent)
    farmToken = farmToken + 1
    State.AutoLevelFarm = false
    setNativeSprint(false)
    setNoclip(false)
    State.TaskText = "Auto Farm stopped"
    if not silent then Fn.notify("Auto Farm", "Auto Farm disabled", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

function Fn.startAutoLevelFarm(silent)
    farmToken = farmToken + 1
    local myTok = farmToken
    State.AutoLevelFarm = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Auto Farm", "Auto Level Farm started!", 2.5) end

    task.spawn(function()
        while State.Alive and State.AutoLevelFarm and farmToken == myTok do
            local char = getCharParts()
            if not char then
                State.TaskText = "Waiting for character respawn..."
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                task.wait(0.5)
                continue
            end

            local st = Fn.getStats()
            local questDef = (State.QuestMode ~= "NearestMob") and Fn.pickBestQuestForLevel(st.Level) or nil

            -- Step A: Auto Accept Quest if enabled & not active yet
            if State.AutoAcceptQuest and questDef and not hasActiveQuestFor(questDef) then
                Fn.acceptQuest(questDef, function() return not State.AutoLevelFarm or farmToken ~= myTok end)
                task.wait(0.25)
            end

            -- Step B: Decide which mob to hunt
            local activeMob, prog, tgt = getActiveQuestMobName()
            local wantMob = activeMob or (questDef and questDef.Mob) or nil
            local mob, isWorldEv = findTargetMob(wantMob, State.AutoWorldEvent)

            if mob then
                local qName = tostring(mob:GetAttribute("QuestMob") or mob.Name)
                if isWorldEv then
                    State.TaskText = "🔥 World Event Boss: " .. qName
                elseif activeMob then
                    State.TaskText = string.format("Lv.%d · Quest %s (%d/%d)", st.Level, qName, prog or 0, tgt or 1)
                else
                    State.TaskText = string.format("Lv.%d · Fighting %s", st.Level, qName)
                end
                if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                engageMob(mob, function() return not State.AutoLevelFarm or farmToken ~= myTok end)
            else
                -- Move near Quest NPC / area to load mob spawns
                if questDef then
                    local npc = findQuestNpc(questDef.Npc)
                    local nPos = npc and getModelPos(npc)
                    local _, _, hrp = getCharParts()
                    if nPos and hrp and (hrp.Position - nPos).Magnitude > 35 then
                        State.TaskText = "Moving to mob spawn: " .. tostring(questDef.Mob)
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        moveStepToward(nPos + Vector3.new(0, 6, 0), 22, function()
                            return not State.AutoLevelFarm or farmToken ~= myTok
                        end)
                    else
                        State.TaskText = "Waiting for mob spawn: " .. tostring(questDef.Mob)
                        if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                        task.wait(0.4)
                    end
                else
                    State.TaskText = "Searching for nearby mobs..."
                    if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end
                    task.wait(0.4)
                end
            end

            task.wait(0.06)
        end
    end)
end

-- ==========================================
-- 4. AUTO ROLL CLASS / COLOR & POWER SHOP
-- ==========================================
local function pushSpinLog(kind, resultName, rarity)
    State.SpinLog = State.SpinLog or {}
    table.insert(State.SpinLog, 1, {
        timeStr = os.date("%H:%M:%S"),
        kind = kind,
        name = tostring(resultName),
        rarity = tostring(rarity),
    })
    while #State.SpinLog > 12 do
        table.remove(State.SpinLog)
    end
end

function Fn.stopAutoClassSpin(silent)
    spinToken = spinToken + 1
    State.AutoClassSpin = false
    if not silent then Fn.notify("Auto Roll Class", "Stopped rolling Class", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

function Fn.startAutoClassSpin(silent)
    if not RF.Class_Spin then
        Fn.notify("Auto Roll Class", "Class spin remote not found", 3)
        return
    end
    spinToken = spinToken + 1
    local myTok = spinToken
    State.AutoClassSpin = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Auto Roll Class", "Auto Class rolling started...", 2.5) end

    task.spawn(function()
        while State.Alive and State.AutoClassSpin and spinToken == myTok do
            local st = Fn.getStats()
            local totalSpins = st.ClassSpins + st.LuckyClassSpins
            if totalSpins < 1 then
                Fn.notify("Auto Roll Class", "Out of Spins (Class: 0 / Lucky: 0)", 3.5)
                Fn.stopAutoClassSpin(true)
                break
            end

            local slot = math.clamp(tonumber(State.ClassSpinSlot) or st.ClassSlotIdx or 1, 1, math.max(1, st.ClassSlotCount))
            if st.ClassSlotIdx ~= slot and RF.Class_EquipSlot then
                pcall(function() RF.Class_EquipSlot:InvokeServer(slot) end)
                task.wait(0.2)
            end

            local okCall, okSpin, resultClass = pcall(function()
                return RF.Class_Spin:InvokeServer(slot)
            end)
            if not okCall or not okSpin then
                Fn.notify("Auto Roll Class", "Stopped: " .. tostring(resultClass or "Unable to spin (slot may be locked)"), 3.5)
                Fn.stopAutoClassSpin(true)
                break
            end

            local cName = tostring(resultClass)
            local cInfo = ClassesData and ClassesData.Classes and ClassesData.Classes[cName]
            local rarity = (cInfo and cInfo.Rarity) or "Common"
            local rank = Cfg.RarityRank[rarity] or 1

            State.SessionSpins = (State.SessionSpins or 0) + 1
            pushSpinLog("Class", cName, rarity)
            if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

            local hitTarget = (State.TargetClasses and State.TargetClasses[cName] == true)
            local hitRarity = rank >= (tonumber(State.ClassMinRarity) or 4)
            if hitTarget or hitRarity then
                Fn.notify("🎉 Target Class Rolled!", string.format("%s [%s] (%d total spins)", cName, rarity, State.SessionSpins), 6)
                if State.WebhookOnRareSpin then
                    Fn.sendWebhook(
                        "🎲 Rolled " .. rarity .. " Class!",
                        string.format("**%s** (`%s`) · %d spins used", cName, rarity, State.SessionSpins),
                        rank >= 5 and 0xF43F5E or 0xF59E0B
                    )
                end
                Fn.stopAutoClassSpin(true)
                break
            end

            task.wait(0.55)
        end
    end)
end

function Fn.stopAutoColorSpin(silent)
    colorSpinToken = colorSpinToken + 1
    State.AutoColorSpin = false
    if not silent then Fn.notify("Color Spin", "Stopped Class Color Spin", 2.5) end
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
end

function Fn.startAutoColorSpin(silent)
    if not RF.Class_EditColor then return end
    colorSpinToken = colorSpinToken + 1
    local myTok = colorSpinToken
    State.AutoColorSpin = true
    if Fn.syncAllToggles then pcall(Fn.syncAllToggles) end
    if not silent then Fn.notify("Color Spin", "Class Color Spin started...", 2.5) end

    task.spawn(function()
        while State.Alive and State.AutoColorSpin and colorSpinToken == myTok do
            local st = Fn.getStats()
            if st.ClassColorSpins < 1 then
                Fn.notify("Color Spin", "Out of Color Spins", 3)
                Fn.stopAutoColorSpin(true)
                break
            end
            local okCall, okSpin, colorCnt = pcall(function()
                return RF.Class_EditColor:InvokeServer("Spin")
            end)
            if not okCall or not okSpin then
                Fn.stopAutoColorSpin(true)
                break
            end
            local cntNum = tonumber(colorCnt) or 1
            pushSpinLog("Color", tostring(cntNum) .. "-Color", cntNum >= 3 and "Mythic" or (cntNum == 2 and "Epic" or "Common"))
            if Fn.syncStatusUi then pcall(Fn.syncStatusUi) end

            if cntNum >= (tonumber(State.TargetColorCount) or 3) then
                Fn.notify("🎨 Color Spin Complete!", "Rolled " .. tostring(cntNum) .. "-Color!", 5)
                Fn.stopAutoColorSpin(true)
                break
            end
            task.wait(0.45)
        end
    end)
end

function Fn.getPowerShopStock()
    local stock = PowersShopCtrl and PowersShopCtrl.Stock
    local inStock = (type(stock) == "table" and type(stock.InStock) == "table") and stock.InStock or {}
    local restockAt = (type(stock) == "table" and tonumber(stock.RestockAt)) or 0
    local remain = math.max(0, math.floor(restockAt - Workspace:GetServerTimeNow()))
    return inStock, remain
end

function Fn.buyPowerNow(powerName, silent)
    if not RF.Power_Buy then return false end
    local okCall, okBuy, msg = pcall(function() return RF.Power_Buy:InvokeServer(powerName) end)
    if okCall and okBuy then
        Fn.notify("⚡ Power Purchased!", "Successfully purchased " .. tostring(powerName) .. "!", 4)
        if State.WebhookOnRareSpin then
            Fn.sendWebhook("⚡ Power Purchased from Shop!", "**" .. tostring(powerName) .. "**", 0x38BDF8)
        end
        return true
    elseif not silent then
        Fn.notify("Power Shop", tostring(msg or "Purchase failed (insufficient funds or out of stock)"), 3)
    end
    return false
end

function Fn.equipOwnedPower(powerName)
    if not RF.Power_Equip then return false end
    local okCall, okEq, msg = pcall(function() return RF.Power_Equip:InvokeServer(powerName) end)
    if okCall and okEq then
        Fn.notify("Power", "Equipped " .. tostring(powerName) .. "!", 2.5)
        return true
    end
    Fn.notify("Power", tostring(msg or "Unable to equip power"), 2.5)
    return false
end

-- ==========================================
-- 5. BACKGROUND UTILITY LOOP (STATS, DROPS, GIFTS, MILESTONES, POWER SHOP)
-- ==========================================
function Fn.claimAllMilestones(silent)
    if not RF.Milestone_Claim or type(MilestonesData) ~= "table" or type(MilestonesData.Stages) ~= "table" then return 0 end
    local pd = Fn.getPlayerData()
    local ms = pd and pd.Milestones
    if type(ms) ~= "table" then return 0 end
    local st = Fn.getStats()
    local progress = ms.Progress or {}
    local claimed = ms.Claimed or {}
    local stagesClaimed = ms.Stages or {}
    local count = 0

    for stageIdx, stageInfo in ipairs(MilestonesData.Stages) do
        if type(stageInfo) == "table" and type(stageInfo.Milestones) == "table" then
            local unlocked = true
            if MilestonesData.Unlocked then
                local okU, u = pcall(function() return MilestonesData:Unlocked(stageIdx, st.Level) end)
                if okU then unlocked = (u == true) end
            end
            if unlocked then
                local allDone = true
                for mIdx, mInfo in ipairs(stageInfo.Milestones) do
                    local mName = mInfo.Name
                    local target = tonumber(mInfo.Target) or 0
                    local prog = tonumber(progress[mName]) or 0
                    if target > 0 and prog >= target and not claimed[mName] then
                        local okC = pcall(function() RF.Milestone_Claim:InvokeServer(stageIdx, mIdx) end)
                        if okC then count = count + 1 end
                        task.wait(0.12)
                    elseif target > 0 and prog < target and not claimed[mName] then
                        allDone = false
                    end
                end
                if allDone and not stageInfo.LevelRewards and stageInfo.DisplayName and not stagesClaimed[stageInfo.DisplayName] then
                    local okS = pcall(function() RF.Milestone_Claim:InvokeServer(stageIdx) end)
                    if okS then count = count + 1 end
                    task.wait(0.12)
                end
            end
        end
    end
    if not silent then
        Fn.notify("Milestones", count > 0 and ("Claimed " .. count .. " milestone reward(s)") or "No milestones ready to claim", 2.5)
    end
    return count
end

function Fn.claimAllGifts(silent)
    if not RF.Gift_ClaimAll then return false end
    local st = Fn.getStats()
    if st.GiftsCount <= 0 then
        if not silent then Fn.notify("Gifts", "No gifts available to claim", 2.5) end
        return false
    end
    local ok = pcall(function() RF.Gift_ClaimAll:InvokeServer() end)
    if not silent then
        Fn.notify("Gifts", ok and "Claimed all gifts" or "Failed to claim gifts", 2.5)
    end
    return ok
end

function Fn.collectAllDropsOnce()
    if not RF.Drops_Collect or not DropsController or type(DropsController.ActiveDrops) ~= "table" then return 0 end
    local picked = 0
    for dropName, entry in pairs(DropsController.ActiveDrops) do
        if type(dropName) == "string" and type(entry) == "table" and entry.Mine == true then
            local okC = pcall(function() RF.Drops_Collect:InvokeServer(dropName) end)
            if okC then
                picked = picked + 1
                State.SessionDrops = (State.SessionDrops or 0) + 1
            end
            task.wait(0.08)
        end
    end
    return picked
end

function Fn.redeemCode(codeStr)
    local clean = tostring(codeStr or ""):gsub("%s+", "")
    if clean == "" or not RF.Code_Redeem then return end
    local ok, res, msg = pcall(function() return RF.Code_Redeem:InvokeServer(clean) end)
    if ok and res then
        Fn.notify("Redeem Code", "✅ Redeemed code " .. clean .. "!", 3.5)
    else
        Fn.notify("Redeem Code", "❌ " .. tostring(msg or "Invalid or already redeemed code"), 3.5)
    end
end

task.spawn(function()
    while State.Alive do
        task.wait(0.8)
        if not State.Alive then break end
        local now = os.clock()
        local st = Fn.getStats()

        -- Auto Allocate Stat Points
        if State.AutoStats and RF.Stats_Add and st.AvailableStatPoints > 0 and (now - lastStatAddAt) >= 1.2 then
            lastStatAddAt = now
            local statName = State.PrimaryStat or "Strength"
            local addAmt = math.min(st.AvailableStatPoints, 50)
            pcall(function() RF.Stats_Add:InvokeServer(statName, addAmt) end)
        end

        -- Auto Collect Drops
        if State.AutoCollectDrops and (now - lastDropScanAt) >= 2.2 then
            lastDropScanAt = now
            Fn.collectAllDropsOnce()
        end

        -- Auto Claim Gifts
        if State.AutoClaimGifts and st.GiftsCount > 0 and (now - lastGiftClaimAt) >= 6.0 then
            lastGiftClaimAt = now
            Fn.claimAllGifts(true)
        end

        -- Auto Claim Milestones
        if State.AutoClaimMilestones and (now - lastMilestoneAt) >= 10.0 then
            lastMilestoneAt = now
            Fn.claimAllMilestones(true)
        end

        -- Auto Buy Power when InStock & enough Money
        if State.AutoBuyPower and RF.Power_Buy and (now - lastPowerBuyAt) >= 4.0 then
            lastPowerBuyAt = now
            local inStock = Fn.getPowerShopStock()
            local ownedSet = {}
            for _, p in ipairs(st.OwnedPowers or {}) do ownedSet[p] = true end
            ownedSet[st.CurrentPower] = true
            for _, pName in ipairs(inStock) do
                if State.TargetPowers and State.TargetPowers[pName] == true and not ownedSet[pName] then
                    local pInfo = PowersData and PowersData.Powers and PowersData.Powers[pName]
                    local price = (pInfo and tonumber(pInfo.Price)) or math.huge
                    if st.Money >= price then
                        Fn.buyPowerNow(pName, true)
                        break
                    end
                end
            end
        end
    end
end)

function Fn.resumeActiveFeatures()
    if State.AutoLevelFarm then Fn.startAutoLevelFarm(true) end
    if State.AutoClassSpin then Fn.startAutoClassSpin(true) end
    if State.AutoColorSpin then Fn.startAutoColorSpin(true) end
end
