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
-- Hitbox
-- ==========================================
do
    local hbOriginal = setmetatable({}, { __mode = "k" })
    local function restorePart(part)
        local orig = hbOriginal[part]
        if orig and part and part.Parent then
            pcall(function()
                part.Size = orig.Size
                part.Transparency = orig.Transparency
                part.CanCollide = orig.CanCollide
                part.Massless = orig.Massless
                part.Material = orig.Material
                part.Color = orig.Color
            end)
        end
        hbOriginal[part] = nil
    end
    local function expandPart(part, sz)
        if not part or not part:IsA("BasePart") then return end
        if not hbOriginal[part] then
            hbOriginal[part] = {
                Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide,
                Massless = part.Massless, Material = part.Material, Color = part.Color,
            }
        end
        pcall(function()
            local vec = Vector3.new(sz, sz, sz)
            if part.Size ~= vec then part.Size = vec end
            -- ��͹���ͧ Hitbox �������ʴ����������������
            part.Transparency = 1
            part.CanCollide = false
        end)
    end
    function Fn.updateMobHitboxes()
        if not State.HitboxEnabled then
            for part in pairs(hbOriginal) do restorePart(part) end
            return
        end
        local myChar = LocalPlayer.Character
        local sz = math.clamp(tonumber(State.HitboxSize) or 18, 6, 60)
        local vec = Vector3.new(sz, sz, sz)
        local activeParts = {}
        local containers = { Living }
        local lich = workspace:FindFirstChild("LichLair")
        local lichAlive = lich and lich:FindFirstChild("Alive")
        if lichAlive then table.insert(containers, lichAlive) end
        for _, folder in ipairs(containers) do
            for _, model in ipairs(folder:GetChildren()) do
                if model:IsA("Model") and model ~= myChar and not Players:GetPlayerFromCharacter(model) then
                    local hum = model:FindFirstChildOfClass("Humanoid")
                    local hrp = model:FindFirstChild("HumanoidRootPart")
                    if hum and hrp then
                        if hum.Health > 0 then
                            activeParts[hrp] = true
                            if not hbOriginal[hrp] then expandPart(hrp, sz) end
                            if hrp.Size ~= vec then pcall(function() hrp.Size = vec end) end
                            if hrp.Transparency ~= 1 then hrp.Transparency = 1 end
                            if hrp.CanCollide then hrp.CanCollide = false end
                        else
                            restorePart(hrp)
                        end
                    end
                end
            end
        end
        for part in pairs(hbOriginal) do
            if not activeParts[part] then restorePart(part) end
        end
    end
end

-- ==========================================
-- Game Event Listeners
-- ==========================================
pcall(function()
    local quests = LocalPlayer:WaitForChild("Data", 10):WaitForChild("Quests", 10)
    if quests then
        Conns.questAdd = quests.ChildAdded:Connect(function()
            task.wait(0.1)
            Fn.syncAllButtons()
            if UI.FarmPage.Visible and (State.FarmSubTab == "Quests" or State.FarmSubTab == "Guide") then Fn.refreshMobList() end
        end)
        Conns.questRem = quests.ChildRemoved:Connect(function()
            task.wait(0.1)
            Fn.syncAllButtons()
            if UI.FarmPage.Visible and (State.FarmSubTab == "Quests" or State.FarmSubTab == "Guide") then Fn.refreshMobList() end
        end)
    end
end)

pcall(function()
    local evs = ReplicatedStorage:FindFirstChild("Events")
    local gbUpdate = evs and evs:FindFirstChild("GuideBookUpdate")
    if gbUpdate and gbUpdate:IsA("RemoteEvent") then
        Conns.guideBook = gbUpdate.OnClientEvent:Connect(function(a1, a2)
            if type(a1) == "table" then
                State.GuideBookState = a1
                State.GuideBookLastSync = os.clock()
            elseif a1 ~= nil then
                if type(State.GuideBookState) ~= "table" then State.GuideBookState = { Quests = {} } end
                if type(State.GuideBookState.Quests) ~= "table" then State.GuideBookState.Quests = {} end
                State.GuideBookState.Quests[a1] = a2
            end
            if (State.AutoCollectGuideBook or State.AutoDailyQuests) and type(a2) == "table"
                and tonumber(a2.Count) and tonumber(a2.Goal) and a2.Count >= a2.Goal then
                task.spawn(Fn.collectGuideBookAll)
            end
            if UI.DailyPage and UI.DailyPage.Visible and Fn.refreshDailyList then
                task.defer(Fn.refreshDailyList)
            end
        end)
    end
end)

Conns.livingRem = Living.ChildRemoved:Connect(function(child)
    if child:IsA("Model") and not Players:GetPlayerFromCharacter(child) then
        RespawnData.LastDied[child.Name] = os.clock()
    end
end)
local hbAddPending = false
Conns.livingAdd = Living.ChildAdded:Connect(function(child)
    if child:IsA("Model") and not Players:GetPlayerFromCharacter(child) then
        local diedAt = RespawnData.LastDied[child.Name]
        if diedAt then
            local dt = math.floor(os.clock() - diedAt)
            if dt >= 1 and dt <= 600 then RespawnData.Duration[child.Name] = dt end
        end
        if State.HitboxEnabled and Fn.updateMobHitboxes and not hbAddPending then
            hbAddPending = true
            task.delay(0.08, function()
                hbAddPending = false
                if State.Alive and State.HitboxEnabled and Fn.updateMobHitboxes then
                    Fn.updateMobHitboxes()
                end
            end)
        end
    end
end)

pcall(function()
    local clientFolder = ReplicatedStorage:FindFirstChild("Client")
    local itemEvent = clientFolder and clientFolder:FindFirstChild("Item_Index")
    if itemEvent and itemEvent:IsA("RemoteEvent") then
        Conns.itemIndex = itemEvent.OnClientEvent:Connect(function(payload)
            if typeof(payload) == "table" and payload.ProximityPrompt then
                TrackedItems[payload.ProximityPrompt] = {
                    Name = payload.ItemName, Prompt = payload.ProximityPrompt, CFrame = payload.CFra,
                }
            end
        end)
    end

    local events = ReplicatedStorage:WaitForChild("Events", 10)
    if not events then return end

    local npcPrompt = events:FindFirstChild("NpcPrompt")
    if npcPrompt and npcPrompt:IsA("RemoteEvent") then
        Conns.npcPrompt = npcPrompt.OnClientEvent:Connect(function(payload)
            if not State.TalkingToNpc then return end
            State.LastDialogueAt = os.clock()
            if type(payload) == "table" and typeof(payload[2]) == "Instance" and payload[2]:IsA("RemoteEvent") then
                task.wait(0.12)
                pcall(function() payload[2]:FireServer() end)
                task.wait(0.25)
                if os.clock() - State.LastDialogueAt >= 0.22 then Fn.closeDialogueGuiIfOpen() end
            end
        end)
    end

    local dlgEv = events:FindFirstChild("Dialogue")
    if dlgEv and dlgEv:IsA("RemoteEvent") then
        Conns.dialogue = dlgEv.OnClientEvent:Connect(function(action, id, data)
            if not State.TalkingToNpc then return end
            if action == "Show" and type(data) == "table" then
                local stamp = os.clock()
                State.LastDialogueAt = stamp
                task.wait(0.12)
                if type(data.Choices) == "table" and #data.Choices > 0 then
                    local pickIdx = 1
                    local wantShop = (State.ShamrockShopSyncing or State.MarketShopSyncing)
                    for i, ch in ipairs(data.Choices) do
                        local txt = string.lower(tostring(ch))
                        if wantShop and (string.find(txt, "shop") or string.find(txt, "clover") or string.find(txt, "market")
                            or string.find(txt, "trade") or string.find(txt, "browse") or string.find(txt, "buy")
                            or string.find(txt, "open") or string.find(txt, "yes") or string.find(txt, "sure")) then
                            pickIdx = i; break
                        elseif string.find(txt, "accept") or string.find(txt, "yes") or string.find(txt, "sure")
                            or string.find(txt, "start") or string.find(txt, "complete") or string.find(txt, "turn")
                            or string.find(txt, "claim") or string.find(txt, "continue") or string.find(txt, "quest") then
                            pickIdx = i; break
                        end
                    end
                    pcall(function() dlgEv:FireServer("Pick", id, pickIdx) end)
                else
                    pcall(function() dlgEv:FireServer("Close", id) end)
                end
                task.wait(0.35)
                if State.LastDialogueAt == stamp then
                    Fn.closeDialogueGuiIfOpen()
                end
            end
        end)
    end

    local detEv = events:FindFirstChild("DeterminationQuest")
    if detEv and detEv:IsA("RemoteEvent") then
        Conns.detQuest = detEv.OnClientEvent:Connect(function(action, data)
            if action == "KnifeShow" then
                State.CharaStep = 4
                State.CharaKnifePending = true
                State.CharaStatusMsg = "Step 4: Knife spawned! Collecting..."
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            elseif action == "KnifeTaken" then
                State.CharaKnifePending = false
                State.CharaStatusMsg = "Step 4: Knife taken! Returning to Chara..."
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            elseif action == "Sacrificed" then
                State.CharaStep = 7
                State.CharaStatusMsg = "Step 6->7: Sacrifice accepted! Talk to Chara to fight"
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            elseif action == "Bell" then
                State.CharaStep = 5
                if (State.CharaSurviveUntil or 0) <= os.clock() then
                    State.CharaSurviveUntil = os.clock() + 185
                end
                State.CharaStatusMsg = "Step 5: Bell rang! Surviving 3 mins..."
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            elseif action == "Love" then
                State.CharaStatusMsg = "Step 2: LOVE increased!"
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            elseif action == "Reset" or action == "Jumpscare" then
                State.CharaKnifePending = false
                State.CharaSurviveUntil = 0
                State.CharaStep = 1
                State.CharaTalkCount = 0
                State.CharaStep3Kills = 0
                State.CharaStatusMsg = "Quest reset! Restarting Step 1..."
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                return
            end
            if not (State.TalkingToNpc or State.AutoCharaQuest) then return end
            if action == "Dialog" and type(data) == "table" and data.Id then
                local txt = string.lower(tostring(data.Text or ""))
                if string.find(txt, "lack determination", 1, true) or string.find(txt, "keep coming back", 1, true) then
                    State.CharaStep = 1
                    State.CharaTalkCount = (State.CharaTalkCount or 0) + 1
                    State.CharaStatusMsg = string.format("Step 1: Talked (%d/3)...", State.CharaTalkCount)
                elseif string.find(txt, "hands are too clean", 1, true) or string.find(txt, "earn love", 1, true) then
                    State.CharaStep = 2
                    State.CharaStatusMsg = "Step 2: Farming LOVE 20..."
                elseif string.find(txt, "every kind", 1, true) or string.find(txt, "match your strength", 1, true) then
                    State.CharaStep = 3
                    State.CharaStep3Kills = 0
                    State.CharaStatusMsg = "Step 3: Killing 15 Pillarmen / Unlucky Guest..."
                elseif string.find(txt, "left behind", 1, true) or string.find(txt, "red thread", 1, true) then
                    State.CharaStep = 4
                    State.CharaStatusMsg = "Step 4: Finding Chara's Knife..."
                elseif string.find(txt, "three minutes", 1, true) or string.find(txt, "bell tolls", 1, true) or string.find(txt, "sins will come", 1, true) then
                    State.CharaStep = 5
                    State.CharaSurviveUntil = os.clock() + 185
                    State.CharaStatusMsg = "Step 5: Surviving 180s..."
                elseif string.find(txt, "sacrifice", 1, true) or string.find(txt, "feed the fruit", 1, true) then
                    State.CharaStep = 6
                    State.CharaStatusMsg = "Step 6: Sacrifice Rare+ Stand with Rokakaka"
                elseif string.find(txt, "become my vessel", 1, true) then
                    State.CharaStep = 8
                    State.CharaStatusMsg = "Step 8: Use Determination Soul!"
                end
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end

                local bestIdx = 1
                if type(data.Options) == "table" and #data.Options > 0 then
                    for idx, opt in ipairs(data.Options) do
                        local low = string.lower(tostring(opt))
                        if string.find(low, "fight", 1, true) then
                            State.CharaStep = 7
                            State.CharaStatusMsg = "Step 7: Fighting Chara Boss!"
                            if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                            bestIdx = idx
                            break
                        elseif not string.find(low, "no", 1, true)
                            and not string.find(low, "refuse", 1, true)
                            and not string.find(low, "cancel", 1, true)
                            and not string.find(low, "leave", 1, true) then
                            bestIdx = idx
                        end
                    end
                end
                task.wait(0.15)
                detEv:FireServer("Choice", data.Id, bestIdx)
                task.delay(0.25, Fn.closeDialogueGuiIfOpen)
            end
        end)
    end

    local promptEv = events:FindFirstChild("PromptGui")
    if promptEv and promptEv:IsA("RemoteEvent") then
        Conns.promptGui = promptEv.OnClientEvent:Connect(function(itemName)
            if State.PendingUseTool and itemName == State.PendingUseTool then
                State.PendingPromptSeen = true
                task.wait(0.06)
                local char = LocalPlayer.Character
                local tool = char and char:FindFirstChild(itemName)
                local useRemote = tool and tool:FindFirstChild("Use")
                if useRemote and useRemote:IsA("RemoteEvent") then useRemote:FireServer() end
                task.delay(0.05, Fn.hidePromptUseGuis)
            end
        end)
    end

    local cdEv = events:FindFirstChild("CoolDownGUI")
    if cdEv and cdEv:IsA("RemoteEvent") then
        Conns.coolDownGui = cdEv.OnClientEvent:Connect(function(cdLabel, cdSec)
            local dur = tonumber(cdSec)
            if not dur or dur <= 0 then return end
            local nowCd = os.clock()
            local readyAt = nowCd + dur
            local norm = string.lower(tostring(cdLabel or ""))
            if norm ~= "" then
                State.RealSkillReadyAt["Label:" .. norm] = readyAt
            end
            local isPunchCd = (string.find(norm, "punch", 1, true) ~= nil)
                or (string.find(norm, "puch", 1, true) ~= nil)
                or (norm == "m1")
                or (norm == "knife" and dur <= 1.2)
            if isPunchCd then
                State.PunchReadyAt = readyAt
                if dur >= 0.30 or norm ~= "knife" then
                    State.PunchComboDoneAt = nowCd
                end
                return
            end
            local lastAtt = State.LastAttemptedSkill
            local lastBar = State.LastBarrageSkill
            if (State.BarragingUntil or 0) > nowCd and lastBar and (nowCd - lastBar.At) <= 6.5 then
                State.RealSkillReadyAt[lastBar.Id] = readyAt
                if (nowCd - lastBar.At) >= 0.25 or string.find(norm, "barrage", 1, true) then
                    State.BarragingUntil = 0
                end
            elseif lastBar and (nowCd - lastBar.At) <= 6.5 and (not lastAtt or lastAtt.Id == lastBar.Id or (nowCd - lastAtt.At) > 1.2) then
                State.RealSkillReadyAt[lastBar.Id] = readyAt
            elseif lastAtt and (nowCd - lastAtt.At) <= 3.5 then
                State.RealSkillReadyAt[lastAtt.Id] = readyAt
            end
            if string.find(norm, "barrage", 1, true) and (State.BarragingUntil or 0) > nowCd then
                State.BarragingUntil = 0
            end
        end)
    end

    local LAIR_CARD_PRIORITY = {
        -- Ultra (DMG + Lifesteal + CD)
        Requiem = 100,
        -- Mythical (World +35% DMG > Wind)
        World = 92, Wind = 80,
        -- Epic (Pact 7% Lifesteal > Spin 15% Crit > Skip 22% CD)
        Pact = 86, Spin = 74, Skip = 68,
        -- Rare (Aura +18% DMG > Execute > Iron)
        Aura = 60, Execute = 56, Iron = 50,
        -- Uncommon (Thirst 3% Lifesteal > Lucky 8% Crit > Hands)
        Thirst = 44, Lucky = 38, Hands = 32,
        -- Common (Will +8% DMG > Skin > Breath)
        Will = 24, Skin = 18, Breath = 12,
    }

    local lairRemote = events:FindFirstChild("Lair")
    if lairRemote and lairRemote:IsA("RemoteEvent") then
        Conns.lair = lairRemote.OnClientEvent:Connect(function(action, payload)
            if action == "Open" or action == "Party" then
                State.LairOpened = true
            elseif action == "Notice" then
                local msg = tostring(payload or "")
                State.LastLairNotice = { Text = msg, At = os.clock() }
                if State.WaitingLairStart then
                    local low = string.lower(msg)
                    if string.find(low, "cool", 1, true) or string.find(low, "wait", 1, true)
                        or string.find(low, "second", 1, true) or string.find(low, "minute", 1, true)
                        or string.find(low, "already", 1, true) or string.find(low, "active", 1, true)
                        or string.find(low, "busy", 1, true) or string.find(low, "level", 1, true) then
                        State.LairStartRejectedAt = os.clock()
                        local mins = tonumber(string.match(low, "(%d+)%s*m"))
                        local secs = tonumber(string.match(low, "(%d+)%s*s"))
                        local parsed = (mins and mins * 60 or 0) + (secs or 0)
                        if parsed > 0 then
                            State.LairStartNoticeCdSec = math.clamp(parsed, 5, 600)
                        end
                    end
                end
            elseif action == "Objective" and type(payload) == "table" then
                local newObj = tostring(payload.Text or "")
                if newObj ~= State.LairObjectiveText then
                    State.LichHoverPos = nil
                    State.LichStageHoverPos = nil
                    State.LichCarryingFlame = false
                    local ch = LocalPlayer.Character
                    local hrpNow = ch and ch:FindFirstChild("HumanoidRootPart")
                    if hrpNow and (hrpNow.Position - Cfg.COOKI_POS).Magnitude >= 80 then
                        State.LairAnchor = hrpNow.Position
                    end
                end
                State.LairObjectiveText = newObj
                State.LairObjectiveDanger = (payload.Danger == true)
                if State.AutoLair and State.LairObjectiveText ~= "" and Fn.setRaidStatus then
                    Fn.setRaidStatus(State.LairObjectiveText)
                end
            elseif action == "Cards" and State.AutoLairVote then
                task.wait(0.25)
                local bestIdx, bestScore = 1, -1
                if type(payload) == "table" and type(payload.Hand) == "table" then
                    for idx, cardId in ipairs(payload.Hand) do
                        local score = LAIR_CARD_PRIORITY[tostring(cardId)] or 0
                        if score > bestScore then
                            bestScore = score
                            bestIdx = idx
                        end
                    end
                end
                pcall(function() lairRemote:FireServer("Vote", bestIdx) end)
            elseif action == "Replay" then
                if not State.AutoLairReplay then
                    State.AutoLair = false
                    if Fn.setRaidStatus then Fn.setRaidStatus("Auto Replay OFF - stopped") end
                    Fn.syncAllButtons()
                elseif State.AutoLair then
                -- �������������Шش��ҧ�ԧ�÷�ѹ�� ����������ͧ�����͹���µ�
                State.CurrentTarget = nil
                State.LairAnchor = nil
                State.LairObjectiveText = ""
                State.LairObjectiveDanger = false
                State.Escaping = false
                State.EscapePos = nil
                State.LairWaitUntil = os.clock() + 4.5
                task.wait(0.25)
                -- ����Դ�Ѻ��� Lv.525 ���������稾���������� ����͡��������� EXP ��͹���Ǥ����������
                local shouldTurnIn525 = false
                if State.AutoRaidQuest525 and Fn.getMyLevel() >= 525 then
                    local data = LocalPlayer:FindFirstChild("Data")
                    local quests = data and data:FindFirstChild("Quests")
                    if quests then
                        for _, q in ipairs(quests:GetChildren()) do
                            local low = string.lower(q.Name)
                            local desObj = q:FindFirstChild("Des") or q:FindFirstChild("Title")
                            local dStr = desObj and string.lower(tostring(desObj.Value)) or ""
                            if string.find(low, "skanoco", 1, true) or string.find(low, "conqueror", 1, true)
                                or string.find(dStr, "lair", 1, true) or string.find(dStr, "200", 1, true) then
                                local comp = q:FindFirstChild("Completed")
                                if comp and comp.Value == true then
                                    shouldTurnIn525 = true
                                    break
                                end
                            end
                        end
                    end
                end
                local finishedLair = Fn.getEffectiveLairId()
                local switchToOther = false
                if State.WantRaid150 and State.WantRaid250 then
                    if finishedLair == "halloween" then
                        State.Raid150CooldownUntil = os.clock() + 300
                        switchToOther = true
                        if Fn.setRaidStatus then Fn.setRaidStatus("Raid 150 done -> switching to Raid 250!") end
                    elseif finishedLair == "lich" and os.clock() >= (State.Raid150CooldownUntil or 0) then
                        switchToOther = true
                        if Fn.setRaidStatus then Fn.setRaidStatus("Raid 150 ready -> switching back to Raid 150!") end
                    end
                end
                State.ActiveRunningLairId = nil
                pcall(function() lairRemote:FireServer("Replay", (not shouldTurnIn525) and (not switchToOther)) end)
                end
            end
        end)
    end

    local shamrockRemote = events:FindFirstChild("Shamrock")
    if shamrockRemote and shamrockRemote:IsA("RemoteEvent") then
        Conns.shamrock = shamrockRemote.OnClientEvent:Connect(function(action, a2, _, a4)
            if action == "Close" then
                State.ShamrockShopOpen = false
                State.MarketShopOpen = false
                return
            end
            if (action == "Open" or action == "Update") and type(a2) == "table" then
                if a2.Key == "Market" then
                    State.MarketShopKey = a2.Key
                    State.MarketLastSyncPacketAt = os.clock()
                    if action == "Open" then
                        State.MarketShopOpen = true
                        if State.MarketShopSyncing and Fn.hideGameShopUi then
                            task.defer(Fn.hideGameShopUi)
                        end
                    end
                    if a2.NextRestock then
                        local nr = tonumber(a2.NextRestock) or 0
                        if nr > 0 and nr ~= State.MarketSkippedRestock then
                            State.MarketSkippedRestock = nr
                            State.MarketSkippedItems = {}
                        end
                        if nr > 0 then State.MarketNextRestock = nr end
                    end
                    if type(a2.Offers) == "table" then
                        local copied = {}
                        for _, off in ipairs(a2.Offers) do
                            if type(off) == "table" and off.Item then
                                table.insert(copied, { Item = off.Item, Price = off.Price, Stock = off.Stock, Left = off.Left })
                            end
                        end
                        State.MarketOffers = copied
                    end
                    if UI.ItemsPage and UI.ItemsPage.Visible and Fn.refreshMarketShop then
                        task.defer(Fn.refreshMarketShop)
                    end
                else
                    if a2.Key then State.ShamrockShopKey = a2.Key end
                    State.ShamrockLastSyncPacketAt = os.clock()
                    if action == "Open" then
                        State.ShamrockShopOpen = true
                        if State.ShamrockShopSyncing and Fn.hideGameShopUi then
                            task.defer(Fn.hideGameShopUi)
                        end
                    end
                    if a2.NextRestock then
                        local nr = tonumber(a2.NextRestock) or 0
                        if nr > 0 and nr ~= State.ShamrockSkippedRestock then
                            State.ShamrockSkippedRestock = nr
                            State.ShamrockSkippedItems = {}
                        end
                        if nr > 0 then State.ShamrockNextRestock = nr end
                    end
                    if type(a2.Offers) == "table" then
                        local copied = {}
                        for _, off in ipairs(a2.Offers) do
                            if type(off) == "table" and off.Item then
                                table.insert(copied, {
                                    Item = off.Item,
                                    Price = off.Price,
                                    Stock = off.Stock,
                                    Left = off.Left,
                                })
                            end
                        end
                        State.ShamrockOffers = copied
                    end
                    if UI.EventPage and UI.EventPage.Visible and Fn.refreshShamrockShop then
                        task.defer(Fn.refreshShamrockShop)
                    end
                end
            elseif action == "PotSpawn" and typeof(a2) == "Vector3" then
                local k = string.format("%d,%d,%d", math.floor(a2.X), math.floor(a2.Y), math.floor(a2.Z))
                RespawnData.PotSpawns[k] = { Pos = a2, Born = os.clock() }
                if Fn.invalidatePotCache then Fn.invalidatePotCache() end
                if UI.EventPage.Visible then Fn.refreshPotList(true) end
            elseif action == "PotBroken" then
                if Fn.invalidatePotCache then Fn.invalidatePotCache() end
                local nowB = os.clock()
                local posList = {}
                if typeof(a2) == "Vector3" then table.insert(posList, a2) end
                if typeof(a4) == "Vector3" then table.insert(posList, a4) end
                for _, bp in ipairs(posList) do
                    table.insert(RespawnData.BrokenPos, { Pos = bp, At = nowB })
                    for k, sp in pairs(RespawnData.PotSpawns) do
                        if (sp.Pos - bp).Magnitude < 20 then RespawnData.PotSpawns[k] = nil end
                    end
                end
                if State.CurrentPot then
                    local _, curPos = Fn.getPotPartAndPos(State.CurrentPot)
                    local hitMatch = (typeof(State.CurrentPot) ~= "Instance" or not State.CurrentPot.Parent)
                    if not hitMatch and curPos then
                        for _, bp in ipairs(posList) do
                            if (curPos - bp).Magnitude < 18 then hitMatch = true; break end
                        end
                    end
                    if hitMatch then
                        if typeof(State.CurrentPot) == "Instance" then
                            RespawnData.BrokenPots[State.CurrentPot] = nowB
                        end
                        State.CurrentPot = nil
                    end
                end
                if UI.EventPage.Visible then Fn.refreshPotList(true) end
            end
        end)
    end
end)

Conns.potAdd = CollectionService:GetInstanceAddedSignal("ShamrockRainbowPot"):Connect(function()
    if Fn.invalidatePotCache then Fn.invalidatePotCache() end
    if UI.EventPage.Visible then Fn.refreshPotList(true) end
end)
Conns.potRem = CollectionService:GetInstanceRemovedSignal("ShamrockRainbowPot"):Connect(function(inst)
    RespawnData.BrokenPots[inst] = os.clock()
    if Fn.invalidatePotCache then Fn.invalidatePotCache() end
    if State.CurrentPot == inst then State.CurrentPot = nil end
    if UI.EventPage.Visible then Fn.refreshPotList(true) end
end)

-- ==========================================
-- Combat / Quest / Raid Core Functions
-- ==========================================
local autoRotateLockHum = nil
local function restoreAutoRotate()
    if autoRotateLockHum then
        pcall(function()
            if autoRotateLockHum.Parent then
                autoRotateLockHum.AutoRotate = true
            end
        end)
        autoRotateLockHum = nil
    end
end

local function safeLookAt(eye, targetPos, refForward)
    local delta = targetPos - eye
    if delta.Magnitude < 0.05 then
        eye = targetPos + Vector3.new(0, 0, 2)
        delta = targetPos - eye
    end
    local horizMag = Vector2.new(delta.X, delta.Z).Magnitude
    if horizMag < 0.45 then
        local fwd = refForward and Vector3.new(refForward.X, 0, refForward.Z) or Vector3.new(0, 0, -1)
        if fwd.Magnitude > 0.01 then fwd = fwd.Unit else fwd = Vector3.new(0, 0, -1) end
        local upVec = (delta.Y < 0) and fwd or (-fwd)
        return CFrame.lookAt(eye, targetPos, upVec)
    end
    return CFrame.lookAt(eye, targetPos)
end

local function getEffectiveCombatOffset(isRaidCombat, target)
    local offsetCF, activeMode, distVal, yOff = Fn.getOffsetCFrame(isRaidCombat)
    if isRaidCombat and target and Fn.getEffectiveLairId() == "halloween" then
        local lowT = string.lower(target.Name)
        local isPumpkinBoss = (target:GetAttribute("GiantPumpkin") == true)
            or (string.find(lowT, "giant pumpkin", 1, true) ~= nil)
        if isPumpkinBoss then
            activeMode = "Above"
            yOff = math.max(yOff, 27)
            distVal = math.clamp(tonumber(State.RaidAboveDist) or 3.5, 0.0, 15.0)
            offsetCF = CFrame.new(0, yOff, distVal)
        end
    end
    return offsetCF, activeMode, distVal, yOff
end

local function getFastThiefDest(tHRP, tCF, tPos, distVal)
    local tVel = tHRP and tHRP.AssemblyLinearVelocity or Vector3.zero
    local horizVel = Vector3.new(tVel.X, 0, tVel.Z)
    local leadVec = (horizVel.Magnitude > 3) and (horizVel.Unit * math.min(horizVel.Magnitude * 0.16, 4.2)) or Vector3.zero
    local aimPos = tPos + leadVec
    local lookVec = tCF and tCF.LookVector or Vector3.new(0, 0, -1)
    local dirVec = (horizVel.Magnitude > 3) and horizVel.Unit or Vector3.new(lookVec.X, 0, lookVec.Z)
    if dirVec.Magnitude > 0.01 then dirVec = dirVec.Unit else dirVec = Vector3.new(0, 0, -1) end
    local frontDist = math.clamp(math.max(distVal, 6.0), 6.0, 8.5)
    local standPos = Vector3.new(aimPos.X + dirVec.X * frontDist, aimPos.Y + 12.5, aimPos.Z + dirVec.Z * frontDist)
    return standPos, aimPos
end

do
    function Fn.setRaidStatus(msg)
        State.RaidStatusMsg = tostring(msg or "")
        if UI.LairSubLabel then UI.LairSubLabel.Text = State.RaidStatusMsg end
        if State.AutoLair and UI.StatusBar then
            UI.StatusBar.Text = "[Raid] " .. State.RaidStatusMsg
        end
    end

    local lastLairStart = 0
    function Fn.startSelectedLair(force)
        if Cfg.LAIR_LOCKED then
            State.AutoLair = false
            State.WantRaid150 = false
            State.WantRaid250 = false
            State.DailyLairOverrideId = nil
            if Fn.setRaidStatus then Fn.setRaidStatus("LOCKED (Auto Lair Anti-Ban)") end
            return
        end
        if State.ForceNextLairStart then
            force = true
            State.ForceNextLairStart = false
        end
        local elapsed = os.clock() - lastLairStart
        if not force and elapsed < 7 then
            Fn.setRaidStatus(string.format("Retry cooldown (%ds)...", math.max(1, math.ceil(7 - elapsed))))
            return
        end
        local targetLairId = Fn.getEffectiveLairId()
        local targetLairDiff = Fn.getEffectiveLairDiff()
        local myLvl = Fn.getMyLevel()
        for _, lair in ipairs(Cfg.LAIRS) do
            if lair.Id == targetLairId and myLvl < lair.Level then
                Fn.setRaidStatus(string.format("Level too low: %s requires Lv.%d+ (you: Lv.%d)", lair.Name, lair.Level, myLvl))
                return
            end
        end
        lastLairStart = os.clock()
        local events = ReplicatedStorage:FindFirstChild("Events")
        local lairRemote = events and events:FindFirstChild("Lair")
        if not lairRemote then
            Fn.setRaidStatus("Error: Events.Lair RemoteEvent not found")
            return
        end

        State.TalkingToNpc = true
        State.LairOpened = false
        local okStart, errStart = pcall(function()
            -- �Ѻ/����� Lv.525 (SkanocoX) �ѵ��ѵԡ�͹����÷ (��ͧ������ NPC ���� Server ������ Prompt)
            if State.AutoRaidQuest525 and myLvl >= 525 then
                local data = LocalPlayer:FindFirstChild("Data")
                local quests = data and data:FindFirstChild("Quests")
                local q525 = nil
                if quests then
                    for _, q in ipairs(quests:GetChildren()) do
                        local low = string.lower(q.Name)
                        local desObj = q:FindFirstChild("Des") or q:FindFirstChild("Title")
                        local dStr = desObj and string.lower(tostring(desObj.Value)) or ""
                        if string.find(low, "skanoco", 1, true) or string.find(low, "conqueror", 1, true)
                            or string.find(dStr, "lair", 1, true) or string.find(dStr, "200", 1, true) then
                            q525 = q
                            break
                        end
                    end
                end
                local comp = q525 and q525:FindFirstChild("Completed")
                if not q525 or (comp and comp.Value == true) then
                    local skPos = Vector3.new(-572, 66, -272)
                    for _, g in ipairs(Cfg.LEVEL_GUIDE) do
                        if g.NpcModel == "SkanocoX" then skPos = g.NpcPos; break end
                    end
                    local map = workspace:FindFirstChild("Map")
                    local npcs = map and map:FindFirstChild("NPCs")
                    local skNpc = npcs and npcs:FindFirstChild("SkanocoX")
                    Fn.teleportTo(skNpc and skNpc:GetPivot().Position or skPos, 2)
                    task.wait(0.35)
                    if not skNpc and npcs then skNpc = npcs:FindFirstChild("SkanocoX") end
                    local pr = skNpc and skNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if pr then Fn.triggerPrompt(pr); task.wait(0.55) end
                    Fn.closeDialogueGuiIfOpen()
                end
            end

            Fn.setRaidStatus("Warping to Cooki_Hieu...")
            Fn.teleportTo(Cfg.COOKI_POS, 2)
            task.wait(0.35)
            local map = workspace:FindFirstChild("Map")
            local npcs = map and map:FindFirstChild("NPCs")
            local cooki = npcs and npcs:FindFirstChild("Cooki_Hieu")
            local waitNpcUntil = os.clock() + 1.0
            while not cooki and os.clock() < waitNpcUntil do
                task.wait(0.1)
                map = workspace:FindFirstChild("Map")
                npcs = map and map:FindFirstChild("NPCs")
                cooki = npcs and npcs:FindFirstChild("Cooki_Hieu")
            end
            if not cooki then
                Fn.setRaidStatus("Failed: Cooki_Hieu NPC not found in Map.NPCs")
                return
            end
            local cookiPos = cooki:GetPivot().Position
            Fn.teleportTo(cookiPos, 2)
            task.wait(0.2)
            local prompt = cooki:FindFirstChildWhichIsA("ProximityPrompt", true)
            if not prompt then
                Fn.setRaidStatus("Failed: Cooki_Hieu has no ProximityPrompt")
                return
            end
            local pg = LocalPlayer:FindFirstChild("PlayerGui")
            local lg = pg and pg:FindFirstChild("LairGui")
            for attempt = 1, 2 do
                if State.LairOpened or (lg and lg.Enabled) then break end
                Fn.setRaidStatus(string.format("Opening LairGui (attempt %d/2)...", attempt))
                Fn.triggerPrompt(prompt, cookiPos)
                local openDeadline = os.clock() + 1.8
                while State.Alive and not State.LairOpened and not (lg and lg.Enabled) and os.clock() < openDeadline do
                    task.wait(0.1)
                end
            end
            if not State.LairOpened and not (lg and lg.Enabled) then
                State.RaidCooldownUntil = os.clock() + 20
                Fn.setRaidStatus("Failed: LairGui did not open (cooldown/retry in 20s)")
                return
            end
            Fn.setRaidStatus(string.format("Selecting %s (%s)...", tostring(targetLairId), tostring(targetLairDiff)))
            pcall(function() lairRemote:FireServer("Select", targetLairId, nil) end)
            if targetLairId ~= "halloween" then
                task.wait(0.15)
                pcall(function() lairRemote:FireServer("Select", nil, targetLairDiff) end)
            end
            task.wait(0.2)
            Fn.setRaidStatus("Firing Start -> waiting to enter Raid...")
            State.WaitingLairStart = true
            State.LairStartRejectedAt = 0
            State.LairStartNoticeCdSec = nil
            pcall(function() lairRemote:FireServer("Start") end)
            State.LairAnchor = nil
            State.LairWaitUntil = os.clock() + 2.5
            local joinDeadline = os.clock() + 6.0
            while State.Alive and not Fn.isInLair() and os.clock() < joinDeadline do
                if (State.LairStartRejectedAt or 0) > (lastLairStart - 0.1) then
                    task.wait(0.1)
                    break
                end
                task.wait(0.15)
            end
            State.WaitingLairStart = false
            if Fn.isInLair() then
                State.ActiveRunningLairId = targetLairId
                State.RaidCooldownUntil = 0
                if targetLairId == "halloween" then State.Raid150CooldownUntil = 0 end
                if targetLairId == "lich" then State.Raid250CooldownUntil = 0 end
                Fn.setRaidStatus("Entered Raid: " .. tostring(targetLairId))
            else
                State.ActiveRunningLairId = nil
                if lg and lg.Enabled then
                    pcall(function() lairRemote:FireServer("Close") end)
                    pcall(function() lg.Enabled = false end)
                end
                local nowFail = os.clock()
                local parsedCd = tonumber(State.LairStartNoticeCdSec)
                if State.WantRaid150 and State.WantRaid250 then
                    if targetLairId == "halloween" then
                        State.Raid150CooldownUntil = nowFail + (parsedCd or 180)
                        if nowFail >= (State.Raid250CooldownUntil or 0) then
                            State.RaidCooldownUntil = 0
                            lastLairStart = 0
                            Fn.setRaidStatus("Raid 150 on CD -> switching to Raid 250")
                        else
                            local nextTry = math.min(State.Raid150CooldownUntil, State.Raid250CooldownUntil)
                            State.RaidCooldownUntil = nowFail + math.clamp(nextTry - nowFail, 5, 25)
                            Fn.setRaidStatus("Both Raids on CD - yielding...")
                        end
                    elseif targetLairId == "lich" then
                        State.Raid250CooldownUntil = nowFail + (parsedCd or 30)
                        if nowFail >= (State.Raid150CooldownUntil or 0) then
                            State.RaidCooldownUntil = 0
                            lastLairStart = 0
                            Fn.setRaidStatus("Raid 250 busy -> checking Raid 150")
                        else
                            local nextTry = math.min(State.Raid150CooldownUntil, State.Raid250CooldownUntil)
                            State.RaidCooldownUntil = nowFail + math.clamp(nextTry - nowFail, 5, 25)
                            Fn.setRaidStatus("Both Raids on CD - yielding...")
                        end
                    else
                        State.RaidCooldownUntil = nowFail + 20
                    end
                else
                    State.RaidCooldownUntil = nowFail + math.clamp(parsedCd or 25, 10, 45)
                    Fn.setRaidStatus("Raid on cooldown/busy - yielding")
                end
            end
        end)
        if not okStart then
            Fn.setRaidStatus("Error: " .. tostring(errStart))
            warn("[SR_Raid]", errStart)
        end
        State.TalkingToNpc = false
    end

    local lastNpcInteract = 0
    function Fn.tryAcceptOrTurnInQuest()
        if os.clock() - lastNpcInteract < 3 then return end
        lastNpcInteract = os.clock()
        local done, doneQuest = Fn.hasCompletedQuest()
        local npc, fb, targetPos
        if State.SelectedQuestName then
            npc = Fn.findQuestGiverFor(State.SelectedQuestName)
            targetPos = (npc and npc:GetPivot().Position) or State.SelectedQuestNpcPos
        else
            if done and doneQuest then npc = Fn.findQuestGiverFor(doneQuest.Name) end
            if not npc then npc, fb = Fn.findBestQuestGiver() end
            targetPos = (npc and npc:GetPivot().Position) or (fb and fb.NpcPos)
        end
        if not targetPos then return end

        State.TalkingToNpc = true
        pcall(function()
            Fn.teleportTo(targetPos, 2)
            task.wait(0.35)
            if not npc then
                if State.SelectedQuestName then
                    npc = Fn.findQuestGiverFor(State.SelectedQuestName)
                    if not npc and targetPos then
                        local map = workspace:FindFirstChild("Map")
                        local npcs = map and map:FindFirstChild("NPCs")
                        if npcs then
                            local bestD = 25
                            for _, n in ipairs(npcs:GetChildren()) do
                                local d = (n:GetPivot().Position - targetPos).Magnitude
                                if d < bestD then bestD, npc = d, n end
                            end
                        end
                    end
                else
                    if done and doneQuest then npc = Fn.findQuestGiverFor(doneQuest.Name) end
                    if not npc then npc, _ = Fn.findBestQuestGiver() end
                end
            end
            if npc then
                local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then Fn.triggerPrompt(prompt); task.wait(0.6) end
            end
            Fn.closeDialogueGuiIfOpen()
        end)
        State.TalkingToNpc = false
    end

    local function pickFromCandidates(candidates, isMultiMob)
        if #candidates == 0 then return nil, false end

        -- Lock onto current target until it dies (never abandon a wounded mob to heal back to full!)
        local cur = State.CurrentTarget
        if cur and cur.Parent and not State.CurrentPulling then
            for _, c in ipairs(candidates) do
                if c.Model == cur then
                    return cur, false
                end
            end
        end

        -- Pick closest mob (preferring already-damaged mobs nearby)
        table.sort(candidates, function(a, b)
            if a.IsBoss ~= b.IsBoss then return a.IsBoss end
            if math.abs(a.Dist - b.Dist) > 35 then return a.Dist < b.Dist end
            if math.abs(a.HP - b.HP) > 5 then return a.HP < b.HP end
            return a.Dist < b.Dist
        end)

        -- Smart Cluster Pull: ONLY gather mobs when 2+ mobs of the SAME name are clustered within 65 studs
        if State.PullMobs and #candidates >= 2 then
            local anchor = candidates[1]
            local anchorName = anchor.Model.Name
            local anchorPos = anchor.Model:GetPivot().Position
            local cluster = {}
            for _, c in ipairs(candidates) do
                if c.Model.Name == anchorName and (c.Model:GetPivot().Position - anchorPos).Magnitude <= 65 then
                    table.insert(cluster, c)
                end
            end
            if #cluster >= 2 then
                local now = os.clock()
                local nearestUntagged, untaggedDist = nil, math.huge
                for _, c in ipairs(cluster) do
                    local tagTime = AggroedAt[c.Model]
                    if (not tagTime or (now - tagTime > 12)) and c.Dist < untaggedDist then
                        untaggedDist = c.Dist
                        nearestUntagged = c.Model
                    end
                end
                if nearestUntagged then return nearestUntagged, true end
            end
        end

        return candidates[1].Model, false
    end

    local LairPromptTriedAt = setmetatable({}, { __mode = "k" })
    local function isSafeLairPrompt(pr)
        if not pr or not pr.Parent or pr.Enabled == false then return false end
        local now = os.clock()
        local text = string.lower((pr.ActionText or "") .. " " .. (pr.ObjectText or "") .. " " .. pr.Parent.Name)
        local isCrystalPrompt = string.find(text, "crystal", 1, true) or string.find(text, "piece", 1, true)
            or string.find(text, "shard", 1, true) or string.find(text, "return", 1, true)
            or string.find(text, "restore", 1, true) or string.find(text, "deliver", 1, true)
        local cd = isCrystalPrompt and 0.9 or 4.5
        if (now - (LairPromptTriedAt[pr] or 0)) < cd then return false end
        for _, bad in ipairs({ "leave", "exit", "quit", "back", "cancel", "shop", "talk", "buy", "sell" }) do
            if string.find(text, bad, 1, true) then return false end
        end
        return true
    end

    local lastMoonScanAt, lastDeepMoonScanAt, cachedMoonPos, moonDumpedForRain = 0, 0, nil, false
    local function findHalloweenMoonlight(anchorPos)
        local nowM = os.clock()
        if (nowM - lastMoonScanAt) < 0.35 and cachedMoonPos then
            return cachedMoonPos
        end
        lastMoonScanAt = nowM
        local bestPos, bestScore = nil, math.huge
        local vfxFolder = workspace:FindFirstChild("Vfx")
        local function isLightColor(col)
            return (col.R + col.G + col.B) >= 1.70 and col.R >= 0.55
        end
        local function isMoonlightShape(obj)
            if not obj:IsA("BasePart") then return false end
            if obj.CanCollide or obj.Transparency <= 0.03 or obj.Transparency >= 0.98 then return false end
            local sz = obj.Size
            local mesh = obj:FindFirstChildOfClass("SpecialMesh") or obj:FindFirstChildOfClass("CylinderMesh")
            if mesh then
                local ms = mesh.Scale
                if ms.X >= 10 and ms.Z >= 10 then return true end
            end
            -- Tall & wide beam cylinder/box or large flat ground circle (avoid tiny 1x1 particles or flat 0.2 thin slam rings? Slam rings are <1s and dark/orange; Moonlight has white/pink color & persists)
            local isBeam = (sz.Y >= 20 and sz.X >= 8 and sz.Z >= 8) or (sz.X >= 20 and sz.Y >= 8 and sz.Z >= 8)
            local isDisc = (sz.X >= 12 and sz.Z >= 12) or (sz.Y >= 12 and sz.Z >= 12)
            return isBeam or isDisc
        end
        local function checkObj(obj, bonusBase)
            if obj:IsA("Beam") and obj.Enabled ~= false then
                local att = obj.Attachment0 or obj.Attachment1
                if att and att.Parent and not att:IsDescendantOf(Living) then
                    local rawPos = att.WorldPosition
                    local pos = Vector3.new(rawPos.X, anchorPos.Y, rawPos.Z)
                    local d = (pos - anchorPos).Magnitude
                    if d <= 260 and (d - 180 - (bonusBase or 0)) < bestScore then
                        bestScore = d - 180 - (bonusBase or 0)
                        bestPos = pos
                    end
                end
            elseif obj:IsA("BasePart") or obj:IsA("Model") then
                local low = string.lower(obj.Name)
                if low == "moonfill" or string.find(low, "moonfill", 1, true) or low == "halloweenbloodrain" then return end
                if (string.find(low, "moon", 1, true) or string.find(low, "shelter", 1, true) or string.find(low, "safezone", 1, true))
                    and (not obj:IsA("BasePart") or obj.Transparency < 0.98) then
                    local rawPos = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
                    local pos = Vector3.new(rawPos.X, anchorPos.Y, rawPos.Z)
                    local d = (pos - anchorPos).Magnitude
                    if d <= 260 and (d - 240 - (bonusBase or 0)) < bestScore then
                        bestScore = d - 240 - (bonusBase or 0)
                        bestPos = pos
                    end
                elseif isMoonlightShape(obj) and isLightColor(obj.Color) then
                    local rawPos = obj.Position
                    local pos = Vector3.new(rawPos.X, anchorPos.Y, rawPos.Z)
                    local d = (pos - anchorPos).Magnitude
                    if d <= 260 and (d - 140 - (bonusBase or 0)) < bestScore then
                        bestScore = d - 140 - (bonusBase or 0)
                        bestPos = pos
                    end
                end
            end
        end
        if vfxFolder then
            for _, obj in ipairs(vfxFolder:GetDescendants()) do
                checkObj(obj, 20)
            end
        end
        if not bestPos then
            for _, root in ipairs(workspace:GetChildren()) do
                if root ~= Living and root ~= VfxFolder and not Players:GetPlayerFromCharacter(root) then
                    checkObj(root, 15)
                    if root:IsA("Folder") or root:IsA("Model") then
                        local rLow = string.lower(root.Name)
                        if string.find(rLow, "halloween", 1, true) or string.find(rLow, "lair", 1, true)
                            or string.find(rLow, "moon", 1, true) or string.find(rLow, "arena", 1, true)
                            or string.find(rLow, "zone", 1, true) or string.find(rLow, "fx", 1, true) then
                            for _, obj in ipairs(root:GetDescendants()) do
                                checkObj(obj, 5)
                            end
                        end
                    end
                end
            end
        end
        if not bestPos and (nowM - lastDeepMoonScanAt) >= 1.5 then
            lastDeepMoonScanAt = nowM
            local town = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("HalloweenEvent") and workspace.Map.HalloweenEvent:FindFirstChild("Town")
            for _, obj in ipairs(workspace:GetDescendants()) do
                if not obj:IsDescendantOf(Living) and (not town or not obj:IsDescendantOf(town)) then
                    checkObj(obj, 0)
                end
            end
            if not bestPos and not moonDumpedForRain and writefile then
                moonDumpedForRain = true
                local dump = {}
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") and not obj:IsDescendantOf(Living) and (not town or not obj:IsDescendantOf(town)) then
                        local p = obj.Position
                        if (p - anchorPos).Magnitude <= 220 and obj.Transparency < 0.98 and (obj.Size.X >= 6 or obj.Size.Y >= 6 or obj.Size.Z >= 6) then
                            table.insert(dump, {
                                name = obj.Name,
                                full = obj:GetFullName(),
                                sz = { math.floor(obj.Size.X), math.floor(obj.Size.Y), math.floor(obj.Size.Z) },
                                col = { math.floor(obj.Color.R*255), math.floor(obj.Color.G*255), math.floor(obj.Color.B*255) },
                                tr = math.floor(obj.Transparency * 100) / 100,
                                pos = { math.floor(p.X), math.floor(p.Y), math.floor(p.Z) },
                            })
                        end
                    end
                end
                pcall(writefile, "AntigravityBridge/moonlight_dump.json", HttpService:JSONEncode(dump))
            end
        end
        cachedMoonPos = bestPos
        return bestPos
    end

    local function getPromptPos(pr)
        local p = pr and pr.Parent
        if not p then return nil end
        if p:IsA("Attachment") then return p.WorldPosition end
        if p:IsA("BasePart") then return p.Position end
        if p:IsA("Model") then return p:GetPivot().Position end
        local bp = p:FindFirstAncestorWhichIsA("BasePart")
        return bp and bp.Position or nil
    end

    function Fn.stepHalloweenLair(char)
        if not char or not char.Parent then return false end
        local myHRP = char:FindFirstChild("HumanoidRootPart")
        if not myHRP or (myHRP.Position - Cfg.COOKI_POS).Magnitude < 80 then
            cachedMoonPos = nil
            moonDumpedForRain = false
            State.HalloweenSafePos = nil
            return false
        end
        local anchor = State.LairAnchor or myHRP.Position
        local qState = ReplicatedStorage:FindFirstChild("HalloweenQueueState")
        local rain = qState and (qState:GetAttribute("RainState") or qState:GetAttribute("Rain"))
        local rainComing = (rain == true) or (type(rain) == "string" and rain ~= "")
        if State.HalloweenAutoShelter and rainComing then
            local safePos = findHalloweenMoonlight(anchor)
            if safePos and (safePos - anchor).Magnitude <= 250 then
                State.CurrentTarget = nil
                State.HalloweenSafePos = Vector3.new(safePos.X, anchor.Y + 18.0, safePos.Z)
                myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                myHRP.AssemblyLinearVelocity = Vector3.zero
                if Fn.setRaidStatus then Fn.setRaidStatus("Moonlight Shelter!") end
                return true
            end
        end
        if not rainComing then
            cachedMoonPos = nil
            moonDumpedForRain = false
        end
        State.HalloweenSafePos = nil

        if not State.HalloweenAutoPrompts then return false end

        local hwMap = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("HalloweenEvent")
        local function findHalloweenCenterAltar()
            if not hwMap then return nil end
            local markers = hwMap:FindFirstChild("Markers")
            local spot = markers and markers:FindFirstChild("CrystalSpot")
            if spot then return spot end
            local town = hwMap:FindFirstChild("Town")
            local crys = town and town:FindFirstChild("Crystal")
            if crys then return crys end
            local roads = town and town:FindFirstChild("Roads")
            local plaza = roads and roads:FindFirstChild("CrystalPlaza")
            if plaza then return plaza end
            return hwMap:FindFirstChild("CrystalSpot") or hwMap:FindFirstChild("Crystal") or hwMap:FindFirstChild("CrystalPlaza")
        end

        local function isPlayerCarryingCrystal()
            for _, attrName in ipairs({ "CarryingPiece", "HasPiece", "HasCrystal", "CarryingCrystal", "HasShard", "CarryingShard", "CrystalPiece", "Piece" }) do
                local v = LocalPlayer:GetAttribute(attrName)
                if v == nil then v = char:GetAttribute(attrName) end
                if v == true or (type(v) == "number" and v > 0) or (type(v) == "string" and v ~= "" and v ~= "None") then
                    return true
                end
            end
            if char:FindFirstChild("CrystalPiece") ~= nil or char:FindFirstChild("CrystalPiece", true) ~= nil then
                return true
            end
            return false
        end

        local now = os.clock()
        if isPlayerCarryingCrystal() then
            local centerCrystal = findHalloweenCenterAltar()
            if centerCrystal then
                local okP, altarPos = pcall(function() return centerCrystal:IsA("BasePart") and centerCrystal.Position or centerCrystal:GetPivot().Position end)
                if okP and altarPos and (altarPos - anchor).Magnitude <= 300 then
                    State.CurrentTarget = nil
                    State.HwHoldPos = Vector3.new(altarPos.X, altarPos.Y + 2.5, altarPos.Z)
                    State.HwHoldUntil = now + 0.15
                    State.HalloweenSafePos = State.HwHoldPos
                    myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    if firetouchinterest then
                        local markers = hwMap and hwMap:FindFirstChild("Markers")
                        local town = hwMap and hwMap:FindFirstChild("Town")
                        for _, subRoot in ipairs({ centerCrystal, markers, town and town:FindFirstChild("Crystal") }) do
                            if subRoot then
                                if subRoot:IsA("BasePart") then
                                    pcall(firetouchinterest, myHRP, subRoot, 0)
                                    pcall(firetouchinterest, myHRP, subRoot, 1)
                                else
                                    for _, d in ipairs(subRoot:GetDescendants()) do
                                        if d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") then
                                            pcall(firetouchinterest, myHRP, d.Parent, 0)
                                            pcall(firetouchinterest, myHRP, d.Parent, 1)
                                        end
                                    end
                                end
                            end
                        end
                    end
                    if fireproximityprompt and (now - (State.LastHwAltarPromptAt or 0)) >= 0.30 then
                        State.LastHwAltarPromptAt = now
                        local markers = hwMap and hwMap:FindFirstChild("Markers")
                        local town = hwMap and hwMap:FindFirstChild("Town")
                        for _, subRoot in ipairs({ centerCrystal, markers, town and town:FindFirstChild("Crystal") }) do
                            if subRoot then
                                for _, d in ipairs(subRoot:GetDescendants()) do
                                    if d:IsA("ProximityPrompt") and d.Enabled then
                                        pcall(fireproximityprompt, d)
                                    end
                                end
                            end
                        end
                    end
                    if Fn.setRaidStatus then Fn.setRaidStatus("Returning Crystal to Altar...") end
                    return true
                end
            end
        end

        if State.HwHoldPos and now < (State.HwHoldUntil or 0) then
            State.CurrentTarget = nil
            State.HalloweenSafePos = State.HwHoldPos
            myHRP.CFrame = CFrame.new(State.HwHoldPos)
            myHRP.AssemblyLinearVelocity = Vector3.zero
            return true
        end
        State.HwHoldPos = nil
        if (now - (State.LastHwPromptScanAt or 0)) < 0.45 then
            return false
        end
        State.LastHwPromptScanAt = now

        local hwRoots = {}
        if hwMap then
            local markers = hwMap:FindFirstChild("Markers")
            local town = hwMap:FindFirstChild("Town")
            if markers then table.insert(hwRoots, markers) end
            if town then
                local crys = town:FindFirstChild("Crystal")
                local roads = town:FindFirstChild("Roads")
                if crys then table.insert(hwRoots, crys) end
                if roads then table.insert(hwRoots, roads) end
            end
        end
        for _, ch in ipairs(workspace:GetChildren()) do
            if ch ~= Living and ch.Name ~= "Map" and ch.Name ~= "Terrain" and not ch:IsA("Camera") and not Players:GetPlayerFromCharacter(ch) then
                if ch:IsA("BasePart") then
                    if (ch.Position - anchor).Magnitude <= 350 then
                        table.insert(hwRoots, ch)
                    end
                elseif ch:IsA("Folder") or ch:IsA("Model") then
                    local cLow = string.lower(ch.Name)
                    if string.find(cLow, "halloween", 1, true) or string.find(cLow, "lair", 1, true)
                        or string.find(cLow, "vfx", 1, true) or string.find(cLow, "crystal", 1, true)
                        or string.find(cLow, "drop", 1, true) or string.find(cLow, "shard", 1, true)
                        or string.find(cLow, "piece", 1, true) then
                        table.insert(hwRoots, ch)
                    else
                        local okP, p = pcall(function() return ch:GetPivot().Position end)
                        if okP and (p - anchor).Magnitude <= 350 then
                            table.insert(hwRoots, ch)
                        end
                    end
                end
            end
        end
        local carryingCrystal = false
        for _, attrName in ipairs({ "HasCrystal", "HasPiece", "HasShard", "CarryingCrystal", "CarryingPiece", "CarryingShard", "CrystalPiece", "Piece" }) do
            local v = char:GetAttribute(attrName)
            if v == nil then v = LocalPlayer:GetAttribute(attrName) end
            if v == true or (type(v) == "number" and v > 0) or (type(v) == "string" and v ~= "" and v ~= "None") then
                carryingCrystal = true
                break
            end
        end
        if not carryingCrystal then
            for _, ch in ipairs(char:GetDescendants()) do
                if ch:IsA("Tool") or ch:IsA("Model") or ch:IsA("BasePart") or ch:IsA("Accessory") then
                    local low = string.lower(ch.Name)
                    if string.find(low, "crystal", 1, true) or string.find(low, "piece", 1, true)
                        or string.find(low, "shard", 1, true) or string.find(low, "fragment", 1, true) then
                        carryingCrystal = true
                        break
                    end
                end
            end
        end
        -- 1) Pick up dropped crystal/shard once thieves are cleared (hover +6.5 studs above shard & trigger ProximityPrompt)
        if not carryingCrystal then
            local activeThiefAlive = false
            for _, m in ipairs(Living:GetChildren()) do
                if m ~= char and m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
                    local th = m:FindFirstChildOfClass("Humanoid")
                    if th and th.Health > 0 and ((m:GetAttribute("ShardThief") == true) or string.find(string.lower(m.Name), "thief", 1, true) ~= nil or m:FindFirstChild("CrystalPiece") ~= nil) then
                        activeThiefAlive = true
                        break
                    end
                end
            end
            if activeThiefAlive then
                return false
            end

            local bestShardObj, bestShardPos, bestShardDist = nil, nil, math.huge
            for _, ch in ipairs(workspace:GetChildren()) do
                if (ch:IsA("BasePart") or ch:IsA("Model")) and ch ~= Living and not Players:GetPlayerFromCharacter(ch) then
                    local lowN = string.lower(ch.Name)
                    if ch.Name == "CrystalPiece" or string.find(lowN, "shard", 1, true) then
                        local okP, p = pcall(function() return ch:IsA("BasePart") and ch.Position or ch:GetPivot().Position end)
                        if okP and p and (p - anchor).Magnitude <= 250 then
                            local d = (p - myHRP.Position).Magnitude
                            if d < bestShardDist then bestShardObj, bestShardDist, bestShardPos = ch, d, p end
                        end
                    end
                end
            end
            if not bestShardPos and VfxFolder then
                for _, obj in ipairs(VfxFolder:GetChildren()) do
                    local lowN = string.lower(obj.Name)
                    if string.find(lowN, "shard", 1, true) or string.find(lowN, "crystal", 1, true) or string.find(lowN, "piece", 1, true) then
                        local okP, p = pcall(function() return obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position end)
                        if okP and p and (p - anchor).Magnitude <= 250 then
                            local d = (p - myHRP.Position).Magnitude
                            if d < bestShardDist then bestShardObj, bestShardDist, bestShardPos = obj, d, p end
                        end
                    end
                end
            end
            if bestShardPos then
                State.CurrentTarget = nil
                State.HwHoldPos = bestShardPos + Vector3.new(0, 6.5, 0)
                State.HwHoldUntil = now + 0.65
                State.HalloweenSafePos = State.HwHoldPos
                myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                myHRP.AssemblyLinearVelocity = Vector3.zero
                local shardPrompt = bestShardObj and (bestShardObj:FindFirstChildOfClass("ProximityPrompt") or bestShardObj:FindFirstChildWhichIsA("ProximityPrompt", true))
                if shardPrompt and isSafeLairPrompt(shardPrompt) and (now - (LairPromptTriedAt[shardPrompt] or 0)) >= 0.45 then
                    LairPromptTriedAt[shardPrompt] = now
                    task.spawn(Fn.triggerPrompt, shardPrompt, bestShardPos + Vector3.new(0, 5.0, 0))
                end
                if Fn.setRaidStatus then Fn.setRaidStatus("Collecting Crystal Shard...") end
                return true
            end
            for _, root in ipairs(hwRoots) do
                if root ~= hwMap then
                    for _, obj in ipairs(root:GetDescendants()) do
                        if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") and obj.Parent.CanTouch ~= false then
                            local pName = string.lower(obj.Parent.Name .. " " .. (obj.Parent.Parent and obj.Parent.Parent.Name or ""))
                            if string.find(pName, "piece", 1, true) or string.find(pName, "shard", 1, true) or string.find(pName, "crystal", 1, true) then
                                if (obj.Parent.Position - anchor).Magnitude <= 210 and not obj.Parent:IsDescendantOf(char) then
                                    if firetouchinterest then
                                        pcall(firetouchinterest, myHRP, obj.Parent, 0)
                                        pcall(firetouchinterest, myHRP, obj.Parent, 1)
                                    end
                                    State.HwHoldPos = obj.Parent.Position + Vector3.new(0, 6.0, 0)
                                    State.HwHoldUntil = now + 0.50
                                    State.HalloweenSafePos = State.HwHoldPos
                                    myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                                    myHRP.AssemblyLinearVelocity = Vector3.zero
                                    return true
                                end
                            end
                        end
                    end
                end
            end
        else
            -- Carrying crystal: fly/warp directly onto center altar (Markers.CrystalSpot / Town.Crystal / Town.Roads.CrystalPlaza)
            local centerCrystal = findHalloweenCenterAltar()
            if centerCrystal then
                local okP, altarPos = pcall(function() return centerCrystal:IsA("BasePart") and centerCrystal.Position or centerCrystal:GetPivot().Position end)
                if okP and altarPos and (altarPos - anchor).Magnitude <= 300 then
                    State.CurrentTarget = nil
                    State.HwHoldPos = altarPos + Vector3.new(0, 2.0, 0)
                    State.HwHoldUntil = now + 0.35
                    State.HalloweenSafePos = State.HwHoldPos
                    myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                    myHRP.AssemblyLinearVelocity = Vector3.zero
                    if Fn.setRaidStatus then Fn.setRaidStatus("Returning Crystal to Altar...") end
                    return true
                end
            end
        end

        -- 2) Interact with crystal pickup / center return prompts (prioritize return/altar when carrying)
        local bestPrompt, bestPos, bestPrio = nil, nil, -1
        for _, root in ipairs(hwRoots) do
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and isSafeLairPrompt(obj) then
                    local pPos = getPromptPos(obj)
                    if pPos and (pPos - anchor).Magnitude <= 250 then
                        local pLow = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. obj.Parent.Name)
                        local isDeposit = string.find(pLow, "return", 1, true) or string.find(pLow, "restore", 1, true)
                            or string.find(pLow, "deliver", 1, true) or string.find(pLow, "place", 1, true)
                            or string.find(pLow, "insert", 1, true) or string.find(pLow, "altar", 1, true)
                            or string.find(pLow, "deposit", 1, true) or string.find(pLow, "put", 1, true)
                            or string.find(pLow, "give", 1, true) or string.find(pLow, "pedestal", 1, true)
                            or string.find(pLow, "fountain", 1, true) or string.find(pLow, "socket", 1, true)
                        local isCrystal = isDeposit or string.find(pLow, "crystal", 1, true) or string.find(pLow, "piece", 1, true)
                            or string.find(pLow, "shard", 1, true) or string.find(pLow, "fire", 1, true)
                            or string.find(pLow, "light", 1, true) or string.find(pLow, "pumpkin", 1, true)
                        if isCrystal then
                            local prio = (carryingCrystal and (isDeposit or string.find(pLow, "crystal", 1, true))) and 3
                                or ((not carryingCrystal and not isDeposit) and 2 or 1)
                            if prio > bestPrio and (now - (LairPromptTriedAt[obj] or 0)) >= 0.6 then
                                bestPrio, bestPrompt, bestPos = prio, obj, pPos
                            end
                        end
                    end
                end
            end
        end
        if bestPrompt and bestPos then
            LairPromptTriedAt[bestPrompt] = now
            State.CurrentTarget = nil
            State.HwHoldPos = bestPos + Vector3.new(0, 2.5, 0)
            State.HwHoldUntil = now + 0.55
            State.HalloweenSafePos = State.HwHoldPos
            myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
            myHRP.AssemblyLinearVelocity = Vector3.zero
            task.spawn(Fn.triggerPrompt, bestPrompt, bestPos)
            return true
        end
        -- Fallback when carrying crystal: check center altar TouchTransmitter / ClickDetector
        if carryingCrystal then
            for _, root in ipairs(hwRoots) do
                for _, obj in ipairs(root:GetDescendants()) do
                    if (obj:IsA("TouchTransmitter") or obj:IsA("ClickDetector")) and obj.Parent and obj.Parent:IsA("BasePart") then
                        local pLow = string.lower(obj.Parent.Name .. " " .. (obj.Parent.Parent and obj.Parent.Parent.Name or ""))
                        if string.find(pLow, "crystal", 1, true) or string.find(pLow, "altar", 1, true)
                            or string.find(pLow, "pedestal", 1, true) or string.find(pLow, "fountain", 1, true) then
                            local pPos = obj.Parent.Position
                            if (pPos - anchor).Magnitude <= 250 and not obj.Parent:IsDescendantOf(char) then
                                State.CurrentTarget = nil
                                State.HalloweenSafePos = pPos + Vector3.new(0, 2.5, 0)
                                myHRP.CFrame = CFrame.new(State.HalloweenSafePos)
                                myHRP.AssemblyLinearVelocity = Vector3.zero
                                if obj:IsA("TouchTransmitter") and firetouchinterest then
                                    pcall(firetouchinterest, myHRP, obj.Parent, 0)
                                    pcall(firetouchinterest, myHRP, obj.Parent, 1)
                                elseif obj:IsA("ClickDetector") and fireclickdetector then
                                    pcall(fireclickdetector, obj)
                                end
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

    function Fn.stepLichLair(char)
        if not char or not char.Parent then return false end
        local myHRP = char:FindFirstChild("HumanoidRootPart")
        if not myHRP or (myHRP.Position - Cfg.COOKI_POS).Magnitude < 80 then
            State.LichHoverPos = nil
            State.LichHoverLook = nil
            return false
        end

        local anchor = State.LairAnchor or myHRP.Position
        local lichLair = workspace:FindFirstChild("LichLair")
        local searchRoots = {}
        if lichLair then table.insert(searchRoots, lichLair) end

        if State.LichPromptBusy then
            if (os.clock() - (State.LichPromptBusyAt or 0)) > 6.0 then
                State.LichPromptBusy = false
            else
                return true
            end
        end

        local function isCarryingLichItem()
            if State.LichCarryingFlame then return true end
            for _, attrName in ipairs({ "HasFire", "HasFlame", "CarryingFire", "CarryingFlame", "HasTorch", "Flame", "Fire", "Carry", "Carrying", "HasPage", "Pages" }) do
                local v = char:GetAttribute(attrName)
                if v == nil then v = LocalPlayer:GetAttribute(attrName) end
                if v == true or (type(v) == "string" and v ~= "" and v ~= "None") or (type(v) == "number" and v > 0) then
                    return true
                end
            end
            for _, container in ipairs({ char, LocalPlayer:FindFirstChild("Backpack") }) do
                if container then
                    for _, tool in ipairs(container:GetChildren()) do
                        if tool:IsA("Tool") then
                            local tl = string.lower(tool.Name)
                            if string.find(tl, "flame", 1, true) or string.find(tl, "torch", 1, true)
                                or string.find(tl, "relic", 1, true) or string.find(tl, "soul", 1, true)
                                or (string.find(tl, "page", 1, true) and not string.find(tl, "enchiridion", 1, true)) then
                                return true
                            end
                        end
                    end
                end
            end
            return false
        end

        local objLow = string.lower(tostring(State.LairObjectiveText or ""))
        local isRoom2Possessed = string.find(objLow, "possessed", 1, true)
            or string.find(objLow, "free", 1, true)
            or string.find(objLow, "defeat", 1, true)
            or string.find(objLow, "lich", 1, true)
            or string.find(objLow, "word", 1, true)
        local isBrazierPhase = (not isRoom2Possessed) and (
            string.find(objLow, "brazier", 1, true)
            or string.find(objLow, "flame", 1, true)
            or string.find(objLow, "light", 1, true)
            or string.find(objLow, "ignite", 1, true)
            or string.find(objLow, "kindle", 1, true)
        )

        local now = os.clock()
        local scanInterval = isBrazierPhase and 0.15 or 0.35
        if (now - (State.LastLichActionAt or 0)) >= scanInterval then
            State.LastLichActionAt = now
            local sources, targets, others = {}, {}, {}
            for _, root in ipairs(searchRoots) do
                for _, pr in ipairs(root:GetDescendants()) do
                    if pr:IsA("ProximityPrompt") and pr.Parent and pr.Enabled ~= false then
                        local txt = string.lower((pr.ActionText or "") .. " " .. (pr.ObjectText or "") .. " " .. pr.Parent.Name)
                        local isBad = false
                        for _, bad in ipairs({ "leave", "exit", "quit", "return", "back", "cancel", "shop", "talk", "buy", "sell" }) do
                            if string.find(txt, bad, 1, true) then isBad = true; break end
                        end
                        if not isBad then
                            local isTarget = string.find(txt, "brazier", 1, true) or string.find(txt, "light", 1, true)
                                or string.find(txt, "ignite", 1, true) or string.find(txt, "kindle", 1, true)
                                or string.find(txt, "place", 1, true) or string.find(txt, "insert", 1, true)
                                or string.find(txt, "deposit", 1, true) or string.find(txt, "altar", 1, true)
                                or string.find(txt, "fill", 1, true) or string.find(txt, "offer", 1, true)
                            local isSource = string.find(txt, "take", 1, true) or string.find(txt, "grab", 1, true)
                                or string.find(txt, "pick", 1, true) or string.find(txt, "collect", 1, true)
                                or string.find(txt, "source", 1, true) or string.find(txt, "torch", 1, true)
                                or string.find(txt, "flame", 1, true) or string.find(txt, "ember", 1, true)
                                or string.find(txt, "fire", 1, true) or string.find(txt, "relic", 1, true)
                                or string.find(txt, "drop", 1, true) or string.find(txt, "shard", 1, true)
                                or string.find(txt, "essence", 1, true) or string.find(txt, "orb", 1, true)
                                or string.find(txt, "page", 1, true) or string.find(txt, "book", 1, true)
                                or string.find(txt, "tome", 1, true)
                            local cdReq = (isSource and not isTarget) and 0.4 or (isRoom2Possessed and 1.8 or 1.1)
                            local lastTry = LairPromptTriedAt[pr] or 0
                            if (now - lastTry) >= cdReq then
                                local pPos = getPromptPos(pr)
                                if pPos then
                                    local d = (pPos - anchor).Magnitude
                                    if d <= 220 then
                                        local entry = { Prompt = pr, Pos = pPos, Dist = d, Txt = txt }
                                        if isTarget and not string.find(txt, "take", 1, true) and not string.find(txt, "grab", 1, true) and not string.find(txt, "pick", 1, true) then
                                            table.insert(targets, entry)
                                        elseif isSource then
                                            table.insert(sources, entry)
                                        else
                                            table.insert(others, entry)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            local carrying = isCarryingLichItem()
            local chosen, chosenRole = nil, nil
            if #sources > 0 and #targets > 0 then
                if not carrying then
                    table.sort(sources, function(a, b) return a.Dist < b.Dist end)
                    chosen, chosenRole = sources[1], "source"
                else
                    table.sort(targets, function(a, b) return a.Dist < b.Dist end)
                    chosen, chosenRole = targets[1], "target"
                end
            elseif #sources > 0 then
                table.sort(sources, function(a, b) return a.Dist < b.Dist end)
                chosen, chosenRole = sources[1], "source"
            elseif #targets > 0 then
                table.sort(targets, function(a, b) return a.Dist < b.Dist end)
                chosen, chosenRole = targets[1], "target"
            elseif #others > 0 then
                table.sort(others, function(a, b) return a.Dist < b.Dist end)
                chosen, chosenRole = others[1], "other"
            end

            if chosen then
                State.LichPromptBusy = true
                State.LichPromptBusyAt = now
                LairPromptTriedAt[chosen.Prompt] = now
                local safeHoverY = (chosenRole == "source") and 9.0 or 13.5
                State.LichStageHoverPos = Vector3.new(chosen.Pos.X, chosen.Pos.Y + 26, chosen.Pos.Z)
                State.LichHoverPos = chosen.Pos + Vector3.new(0, safeHoverY, 0)
                State.LichHoverLook = chosen.Pos
                myHRP.CFrame = CFrame.new(State.LichHoverPos)
                myHRP.AssemblyLinearVelocity = Vector3.zero
                task.spawn(function()
                    pcall(function()
                        task.wait(0.03)
                        local pr = chosen.Prompt
                        if pr and pr.Parent then
                            pcall(function()
                                pr.Enabled = true
                                pr.HoldDuration = 0
                                pr.RequiresLineOfSight = false
                                pr.MaxActivationDistance = math.max(pr.MaxActivationDistance, 30)
                            end)
                            if fireproximityprompt then
                                pcall(fireproximityprompt, pr)
                                task.wait(0.04)
                            end
                            if pr.Parent then
                                pcall(Fn.triggerPrompt, pr, chosen.Pos + Vector3.new(0, safeHoverY - 1.5, 0))
                            end
                        end
                        if chosenRole == "source" then
                            State.LichCarryingFlame = true
                        elseif chosenRole == "target" then
                            State.LichCarryingFlame = false
                        end
                    end)
                    State.LichPromptBusy = false
                end)
                return true
            end
        end

        -- Hover passively ONLY in Phase 1 (braziers); in Phase 2 (possessed) & Phase 3 (The Lich), return false so engageTarget fights directly!
        if isBrazierPhase then
            if not State.LichStageHoverPos or (Vector2.new(myHRP.Position.X - State.LichStageHoverPos.X, myHRP.Position.Z - State.LichStageHoverPos.Z)).Magnitude > 75 then
                State.LichStageHoverPos = Vector3.new(myHRP.Position.X, myHRP.Position.Y + 26, myHRP.Position.Z)
            end
            State.LichHoverPos = State.LichStageHoverPos
            State.LichHoverLook = State.LichStageHoverPos - Vector3.new(0, 26, 0)
            return true
        end

        State.LichStageHoverPos = nil
        State.LichHoverPos = nil
        State.LichHoverLook = nil
        return false
    end

    function Fn.getLairTarget()
        if os.clock() < State.LairWaitUntil then return nil, false end
        local char = LocalPlayer.Character
        local myHRP = char and char:FindFirstChild("HumanoidRootPart")
        if not myHRP then return nil, false end
        if (myHRP.Position - Cfg.COOKI_POS).Magnitude < 80 then
            State.LairAnchor = nil
            return nil, false
        end

        local runId = LocalPlayer:GetAttribute("LairRun")
        if not State.LairAnchor or (State.CurrentTarget == nil and (myHRP.Position - State.LairAnchor).Magnitude > 140) then
            State.LairAnchor = myHRP.Position
        end
        local containers = { Living }
        local lichLair = workspace:FindFirstChild("LichLair")
        if lichLair then
            table.insert(containers, lichLair)
            if lichLair:FindFirstChild("Alive") then
                table.insert(containers, lichLair.Alive)
            end
        end

        local effLair = Fn.getEffectiveLairId()
        local isHalloween = (effLair == "halloween")
        local hwQState = isHalloween and ReplicatedStorage:FindFirstChild("HalloweenQueueState")
        local hwBossShield = (hwQState and hwQState:GetAttribute("BossShield") == true) or false

        local candidates = {}
        local seenModels = {}
        local function checkModel(model)
            if model:IsA("Model") and not seenModels[model] and model ~= char and not Players:GetPlayerFromCharacter(model) then
                seenModels[model] = true
                local mobBossRun = model:GetAttribute("LairBossHighlight")
                local mobRun = model:GetAttribute("LairRun")
                local foreignRun = (runId ~= nil and mobBossRun ~= nil and mobBossRun ~= runId)
                    or (runId ~= nil and mobRun ~= nil and mobRun ~= runId)
                if not foreignRun then
                    local hum = model:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then
                        local pos = model:GetPivot().Position
                        local dist = (pos - myHRP.Position).Magnitude
                        local lowName = string.lower(model.Name)
                        local isShieldPumpkin = isHalloween and string.find(lowName, "pumpkin", 1, true) and not string.find(lowName, "giant", 1, true)
                        local isPillar = isShieldPumpkin
                            or string.find(lowName, "chain", 1, true)
                            or string.find(lowName, "pillar", 1, true)
                            or string.find(lowName, "crystal", 1, true)
                            or string.find(lowName, "totem", 1, true)
                        local isThief = (model:GetAttribute("ShardThief") == true)
                            or (string.find(lowName, "thief", 1, true) ~= nil)
                            or (model:FindFirstChild("CrystalPiece") ~= nil)
                        local isBoss = (runId ~= nil and mobBossRun == runId)
                            or (isHalloween and (string.find(lowName, "giant pumpkin", 1, true) ~= nil or string.find(lowName, "supreme vampire", 1, true) ~= nil))
                        local isInvuln = (model:GetAttribute("Invulnerable") == true or model:GetAttribute("Shielded") == true or (isBoss and hwBossShield))
                        -- �ӡѴ���� 350 studs �ͺ�ش����÷ ����������֧�͹�͡�÷
                            if isBoss or isThief or (pos - State.LairAnchor).Magnitude <= 260 then
                                table.insert(candidates, { Model = model, Dist = dist, HP = hum.Health, IsBoss = isBoss, IsPillar = isPillar, IsThief = isThief, IsInvuln = isInvuln })
                            end
                        end
                    end
                end
        end
        for _, folder in ipairs(containers) do
            for _, model in ipairs(folder:GetChildren()) do checkModel(model) end
        end
        if lichLair then
            local nowL = os.clock()
            if State.LichModelsCacheRoot ~= lichLair or (nowL - (State.LichModelsCacheAt or 0)) >= 0.40 then
                local mList = {}
                for _, desc in ipairs(lichLair:GetDescendants()) do
                    if desc:IsA("Model") then table.insert(mList, desc) end
                end
                State.LichModelsCache = mList
                State.LichModelsCacheRoot = lichLair
                State.LichModelsCacheAt = nowL
            end
            for _, desc in ipairs(State.LichModelsCache or {}) do
                if desc and desc.Parent then checkModel(desc) end
            end
        end
        if #candidates == 0 then return nil, false end

        local pillars = {}
        for _, c in ipairs(candidates) do
            if c.IsPillar and not c.IsInvuln then table.insert(pillars, c) end
        end
        if #pillars > 0 then
            table.sort(pillars, function(a, b) return a.Dist < b.Dist end)
            return pillars[1].Model, false
        end

        for _, c in ipairs(candidates) do
            if c.IsBoss and not c.IsInvuln then return c.Model, false end
        end

        local nowPick = os.clock()
        local stuckIgnored = State.StuckIgnoredUntil
        if not stuckIgnored then
            stuckIgnored = setmetatable({}, { __mode = "k" })
            State.StuckIgnoredUntil = stuckIgnored
        end

        local cur = State.CurrentTarget
        local function checkStickiness(entry)
            if not entry.IsBoss then
                local tr = State.TargetHpTrack
                if not tr or tr.Model ~= entry.Model then
                    State.TargetHpTrack = { Model = entry.Model, HP = entry.HP, ChangedAt = nowPick }
                elseif entry.HP < tr.HP - 0.5 then
                    tr.HP = entry.HP
                    tr.ChangedAt = nowPick
                elseif (nowPick - tr.ChangedAt) > 10 and #candidates > 1 then
                    stuckIgnored[entry.Model] = nowPick + 12
                    State.TargetHpTrack = nil
                    return false
                end
            end
            return true
        end

        -- Prioritize Shard Thief / crystal holders immediately over regular mobs
        local thieves = {}
        for _, c in ipairs(candidates) do
            if c.IsThief and (stuckIgnored[c.Model] or 0) <= nowPick then
                table.insert(thieves, c)
            end
        end
        if #thieves == 0 then
            for _, c in ipairs(candidates) do
                if c.IsThief then table.insert(thieves, c) end
            end
        end
        if #thieves > 0 then
            if cur and cur.Parent then
                for _, c in ipairs(thieves) do
                    if c.Model == cur and checkStickiness(c) then
                        return cur, false
                    end
                end
            end
            table.sort(thieves, function(a, b) return a.Dist < b.Dist end)
            return thieves[1].Model, false
        end

        if cur and cur.Parent then
            for _, c in ipairs(candidates) do
                if c.Model == cur then
                    if checkStickiness(c) then
                        return cur, false
                    end
                    break
                end
            end
        end

        local mobs = {}
        for _, c in ipairs(candidates) do
            if not c.IsBoss and (stuckIgnored[c.Model] or 0) <= nowPick then
                local hum = c.Model:FindFirstChildOfClass("Humanoid")
                c.HurtNear = (c.Dist <= 55 and hum and hum.MaxHealth > 0 and (c.HP / hum.MaxHealth) < 0.98) and true or false
                table.insert(mobs, c)
            end
        end
        if #mobs == 0 then
            for _, c in ipairs(candidates) do
                if not c.IsBoss then table.insert(mobs, c) end
            end
        end
        if #mobs > 0 then
            table.sort(mobs, function(a, b)
                if a.HurtNear ~= b.HurtNear then return a.HurtNear end
                return a.Dist < b.Dist
            end)
            return mobs[1].Model, false
        end

        for _, c in ipairs(candidates) do
            if c.IsBoss then return c.Model, false end
        end
        table.sort(candidates, function(a, b) return a.Dist < b.Dist end)
        return candidates[1].Model, false
    end

    local function setLabelSafe(lbl, txt)
        if lbl and lbl.Text ~= txt then lbl.Text = txt end
    end

    local lastTargetFullScanAt = 0
    local lastEmptyTargetScanAt = 0
    function Fn.getTarget()
        local char = LocalPlayer.Character
        local myHRP = char and char:FindFirstChild("HumanoidRootPart")
        if not myHRP then return nil, false end

        local nowScan = os.clock()
        local cur = State.CurrentTarget
        local dailyManagedFast = (State.PriorityWinner == "DailyQuests")
        local effQuestFast = (dailyManagedFast and State.DailyDriveMode == "Quest") or (not dailyManagedFast and State.QuestMode)
        local cacheWin = effQuestFast and 0.25 or 0.45
        if cur and cur.Parent == Living and not State.CurrentPulling and (nowScan - lastTargetFullScanAt) < cacheWin then
            local cHum = cur:FindFirstChildOfClass("Humanoid")
            if cHum and cHum.Health > 0 and (cur:FindFirstChild("HumanoidRootPart") or cur:FindFirstChild("Head")) then
                return cur, false
            end
        elseif not cur and (nowScan - lastEmptyTargetScanAt) < 0.20 then
            return nil, false
        end
        lastTargetFullScanAt = nowScan

        -- ����Դ Boss Hunter ����硺��������͹����
        if State.BossHunter and (not State.PriorityWinner or State.PriorityWinner == "BossHunter" or (State.PriorityWinner == "CharaQuest" and State.CharaStep == 2)) then
            local bossList = {}
            local bossHintPos = nil
            local bossHintName = nil
            local bossSet = {}
            for _, bName in ipairs(Cfg.WORLD_BOSSES or { "Jotaro Over Heaven", "JohnnyJoestar", "Johnny Joestar" }) do
                bossSet[bName] = true
            end
            for _, m in ipairs(Living:GetChildren()) do
                if m:IsA("Model") and bossSet[m.Name] and m ~= char then
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    local hasPart = (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")) ~= nil
                    if hum and hum.Health > 0 and hasPart then
                        table.insert(bossList, { Model = m, Dist = (m:GetPivot().Position - myHRP.Position).Magnitude, HP = hum.Health, IsBoss = true })
                    elseif (not hum or hum.Health > 0) and not bossHintPos then
                        local okP, piv = pcall(function() return m:GetPivot().Position end)
                        if okP and piv and piv.Magnitude > 5 then
                            bossHintPos = piv
                            bossHintName = m.Name
                        elseif m.Name == "Jotaro Over Heaven" then
                            bossHintPos = Vector3.new(-207, 295, -3550)
                            bossHintName = m.Name
                        end
                    end
                end
            end
            if #bossList == 0 and not bossHintPos then
                for _, tagObj in ipairs(CollectionService:GetTagged("BossBar")) do
                    local bNm = tostring(tagObj:GetAttribute("BossName") or tagObj.Name)
                    if bossSet[bNm] then
                        local hum = tagObj:FindFirstChildOfClass("Humanoid")
                        if not hum or hum.Health > 0 then
                            local okP, piv = pcall(function()
                                return tagObj:IsA("PVInstance") and tagObj:GetPivot().Position or nil
                            end)
                            if okP and piv and piv.Magnitude > 5 then
                                bossHintPos = piv
                                bossHintName = bNm
                                break
                            elseif bNm == "Jotaro Over Heaven" then
                                bossHintPos = Vector3.new(-207, 295, -3550)
                                bossHintName = bNm
                                break
                            end
                        end
                    end
                end
            end
            if #bossList > 0 then
                table.sort(bossList, function(a, b) return a.Dist < b.Dist end)
                setLabelSafe(UI.TargetSubLabel, "Boss Hunter: " .. bossList[1].Model.Name)
                return bossList[1].Model, false
            elseif bossHintPos then
                local nowB = os.clock()
                local distB = (myHRP.Position - bossHintPos).Magnitude
                if distB > 90 and (nowB - (State.LastZoneWarpAt or 0)) >= 2.2 then
                    State.LastZoneWarpAt = nowB
                    setLabelSafe(UI.TargetSubLabel, "Boss Hunter: Warping to " .. tostring(bossHintName))
                    Fn.teleportTo(bossHintPos, 16)
                elseif workspace.StreamingEnabled and (nowB - (State.LastZoneStreamAt or 0)) >= 2.5 then
                    State.LastZoneStreamAt = nowB
                    task.spawn(function() pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, bossHintPos, 2) end)
                end
                return nil, false
            end
        end

        local dailyManaged = (State.PriorityWinner == "DailyQuests")
        local effQuestMode = (dailyManaged and State.DailyDriveMode == "Quest") or (not dailyManaged and State.QuestMode)
        local questTargets = nil
        if effQuestMode then
            local aq = Fn.getActiveKillQuest()
            if aq then
                questTargets = aq.Targets
                setLabelSafe(UI.TargetSubLabel, string.format("Quest: %s (%d/%d)", aq.Primary, aq.Kills, aq.MaxKills))
            else
                setLabelSafe(UI.TargetSubLabel, State.AutoQuestAccept and "Accepting/turning in..." or "Waiting for repeat quest...")
                return nil, false
            end
        end

        local multiDailySet = (dailyManaged and State.ActiveDailyQuestId == "MultiKill"
            and type(State.DailyKillMobSet) == "table" and next(State.DailyKillMobSet) ~= nil) and State.DailyKillMobSet or nil
        local dailySingleMob = (dailyManaged and not multiDailySet and State.DailyDriveMode == "Farm") and State.DailySingleMob or nil
        if multiDailySet and UI.TargetSubLabel then
            local remCount = 0
            for _ in pairs(multiDailySet) do remCount += 1 end
            setLabelSafe(UI.TargetSubLabel, string.format("Daily Multi-Mob (%d types left)", remCount))
        elseif dailySingleMob and UI.TargetSubLabel then
            setLabelSafe(UI.TargetSubLabel, "Daily Mob: " .. tostring(dailySingleMob))
        end

        local orderedMobs = (not multiDailySet and not dailySingleMob and not questTargets)
            and (Fn.getOrderedSelectedMobs and Fn.getOrderedSelectedMobs() or {}) or {}
        local multiMobSet, multiMobRank = nil, nil
        if #orderedMobs > 0 then
            multiMobSet = {}
            multiMobRank = {}
            for idx, mName in ipairs(orderedMobs) do
                multiMobSet[mName] = true
                multiMobRank[mName] = idx
            end
        end

        local specific = (multiDailySet ~= nil) or (dailySingleMob ~= nil) or (questTargets ~= nil) or (multiMobSet ~= nil)
        local candidates = {}
        local streamedOutPos = nil
        for _, model in ipairs(Living:GetChildren()) do
            if model:IsA("Model") and model ~= char and not Players:GetPlayerFromCharacter(model) then
                local hasReward = specific or model:FindFirstChild("CashReward") or model:FindFirstChild("ExpReward") or model:FindFirstChild("AI")
                if hasReward then
                    local nameMatch = false
                    if multiDailySet then
                        nameMatch = (multiDailySet[model.Name] == true)
                    elseif questTargets then
                        nameMatch = (questTargets[model.Name] == true)
                    elseif dailySingleMob then
                        nameMatch = (model.Name == dailySingleMob)
                    elseif multiMobSet then
                        nameMatch = (multiMobSet[model.Name] == true)
                    else
                        nameMatch = true
                    end
                    if nameMatch then
                        local hum = model:FindFirstChildOfClass("Humanoid")
                        local hasPart = (model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")) ~= nil
                        if hum and hum.Health > 0 and hasPart then
                            local pos = model:GetPivot().Position
                            State.MobLastPos = State.MobLastPos or {}
                            State.MobLastPos[model.Name] = pos
                            local dist = (pos - myHRP.Position).Magnitude
                            table.insert(candidates, { Model = model, Dist = dist, HP = hum.Health, IsBoss = false })
                        elseif (not hum or hum.Health > 0) and not streamedOutPos then
                            local okP, piv = pcall(function() return model:GetPivot().Position end)
                            if okP and piv and piv.Magnitude > 5 then
                                streamedOutPos = piv
                            end
                        end
                    end
                end
            end
        end

        if #candidates == 0 then
            local wantedName = nil
            if multiDailySet then
                local listNames = {}
                for k in pairs(multiDailySet) do table.insert(listNames, k) end
                table.sort(listNames)
                if #listNames > 0 then
                    State.DailyMobRotateIdx = ((State.DailyMobRotateIdx or 0) % #listNames) + 1
                    wantedName = listNames[State.DailyMobRotateIdx]
                end
            elseif questTargets then
                for k in pairs(questTargets) do wantedName = k; break end
            elseif dailySingleMob then
                wantedName = dailySingleMob
            elseif #orderedMobs > 0 then
                State.MobRotateIdx = ((State.MobRotateIdx or 0) % #orderedMobs) + 1
                wantedName = orderedMobs[State.MobRotateIdx]
            end
            if wantedName then
                local hintPos = streamedOutPos or (State.MobLastPos and State.MobLastPos[wantedName])
                if not hintPos then
                    for _, g in ipairs(Cfg.LEVEL_GUIDE) do
                        if g.Mob == wantedName and g.NpcPos then
                            hintPos = g.NpcPos
                            break
                        end
                    end
                end
                if not hintPos then
                    if wantedName == "Jotaro Over Heaven" then
                        hintPos = Vector3.new(-207, 295, -3550)
                    elseif wantedName == "Boss" then
                        hintPos = Vector3.new(0, 206, 8000)
                    elseif wantedName == "Sewer Vampire" then
                        hintPos = Vector3.new(4192, -85, 0)
                    end
                end
                if hintPos then
                    local nowW = os.clock()
                    local distToZone = (myHRP.Position - hintPos).Magnitude
                    if distToZone > 90 and (nowW - (State.LastZoneWarpAt or 0)) >= 2.2 then
                        State.LastZoneWarpAt = nowW
                        if UI.TargetSubLabel then
                            UI.TargetSubLabel.Text = "Loading zone: " .. tostring(wantedName)
                        end
                        Fn.teleportTo(hintPos, 16)
                    elseif workspace.StreamingEnabled and (nowW - (State.LastZoneStreamAt or 0)) >= 2.5 then
                        State.LastZoneStreamAt = nowW
                        task.spawn(function()
                            pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, hintPos, 2)
                        end)
                    end
                end
            end
            lastEmptyTargetScanAt = os.clock()
            return nil, false
        end
        lastEmptyTargetScanAt = 0

        if multiMobRank and #orderedMobs > 1 then
            local cur = State.CurrentTarget
            local curAlive = nil
            if cur and cur.Parent and not State.CurrentPulling then
                for _, c in ipairs(candidates) do
                    if c.Model == cur then
                        curAlive = cur
                        break
                    end
                end
            end
            if curAlive then
                if UI.TargetSubLabel then
                    UI.TargetSubLabel.Text = string.format("Multi-Mob (%d): %s", #orderedMobs, curAlive.Name)
                end
                return curAlive, false
            end
            local bestRank = math.huge
            for _, c in ipairs(candidates) do
                local r = multiMobRank[c.Model.Name] or math.huge
                if r < bestRank then bestRank = r end
            end
            local tierCandidates = {}
            for _, c in ipairs(candidates) do
                if (multiMobRank[c.Model.Name] or math.huge) == bestRank then
                    table.insert(tierCandidates, c)
                end
            end
            local pickedName = orderedMobs[bestRank] or (tierCandidates[1] and tierCandidates[1].Model.Name) or "?"
            if UI.TargetSubLabel then
                UI.TargetSubLabel.Text = string.format("Multi-Mob (%d): %s", #orderedMobs, pickedName)
            end
            return pickFromCandidates(tierCandidates, true)
        elseif multiMobRank and #orderedMobs == 1 and UI.TargetSubLabel then
            UI.TargetSubLabel.Text = "Mob: " .. orderedMobs[1]
        end

        return pickFromCandidates(candidates, multiDailySet ~= nil)
    end

    function Fn.tapM1Only(char)
        local events = char:FindFirstChild("StandEvents")
        if events then
            local comms = events:FindFirstChild("Comms")
            if comms then
                pcall(function() comms:FireServer("Beg", Enum.UserInputType.MouseButton1) end)
                task.wait(0.04)
                pcall(function() comms:FireServer("End", Enum.UserInputType.MouseButton1) end)
                return
            elseif events:FindFirstChild("M1") then
                pcall(function() events.M1:FireServer() end)
                return
            end
        end
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then pcall(function() tool:Activate() end) end
    end

    local lastSummonTry = 0
    function Fn.ensureStandSummoned(char)
        if char:GetAttribute("Summoned") == true then return true end
        local stName = Fn.getCurrentStandName()
        if stName == "" or stName == "None" then return true end
        local events = char:FindFirstChild("StandEvents")
        if not events then return false end
        if os.clock() - lastSummonTry < 1.6 then return false end
        lastSummonTry = os.clock()

        local summon = events:FindFirstChild("Summon")
        if summon and summon:IsA("RemoteEvent") then
            pcall(function() summon:FireServer() end)
        else
            local comms = events:FindFirstChild("Comms")
            if comms then
                pcall(function() comms:FireServer("Beg", Enum.KeyCode.Q) end)
                task.wait(0.05)
                pcall(function() comms:FireServer("End", Enum.KeyCode.Q) end)
            end
        end
        local deadline = os.clock() + 1.2
        while char.Parent and os.clock() < deadline do
            if char:GetAttribute("Summoned") == true then return true end
            task.wait(0.05)
        end
        return char:GetAttribute("Summoned") == true
    end

    local cachedStandMoves
    local function getStandMovesTable()
        if cachedStandMoves ~= nil then return cachedStandMoves or nil end
        local ok, mod = pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local sm = mods and mods:FindFirstChild("StandMoves")
            return sm and require(sm) or false
        end)
        cachedStandMoves = (ok and type(mod) == "table") and mod or false
        return cachedStandMoves or nil
    end

    function Fn.getCurrentStandName()
        local data = LocalPlayer:FindFirstChild("Data")
        local st = data and data:FindFirstChild("Stand")
        return st and tostring(st.Value) or ""
    end

    function Fn.isSkillEnabled(skillId)
        local v = State.EnabledSkills[skillId]
        if v == nil then
            local rawName = string.match(skillId, "^Remote:(.+)$")
            v = not (rawName and Cfg.MOBILITY_SKILLS[rawName] == true)
            State.EnabledSkills[skillId] = v
        end
        return v
    end

    function Fn.isRaidSkillEnabled(skillId)
        local v = State.RaidEnabledSkills[skillId]
        if v == nil then
            local rawName = string.match(skillId, "^Remote:(.+)$")
            v = not (rawName and Cfg.MOBILITY_SKILLS[rawName] == true)
            State.RaidEnabledSkills[skillId] = v
        end
        return v
    end

    local cachedSkills = nil
    local cachedSkillsAt = 0
    local cachedSkillsChar = nil
    local cachedSkillsStand = nil
    local cachedSkillsCount = -1
    local cachedSkillsKey = "None"
    function Fn.getAvailableSkills()
        local char = LocalPlayer.Character
        local events = char and char:FindFirstChild("StandEvents")
        if not events then return {}, "None" end
        local standName = Fn.getCurrentStandName()
        local chCount = #events:GetChildren()
        local nowSk = os.clock()
        if cachedSkills and cachedSkillsChar == char and cachedSkillsStand == standName and cachedSkillsCount == chCount and (nowSk - cachedSkillsAt) < 1.0 then
            return cachedSkills, cachedSkillsKey
        end
        local list, seen = {}, {}
        local comms = events:FindFirstChild("Comms")
        local sm = getStandMovesTable()
        local moves = sm and sm[standName]

        local function normSkill(s)
            return string.lower((string.gsub(tostring(s or ""), "[^%w]", "")))
        end
        local moveByNorm = {}
        local moveList = {}
        if type(moves) == "table" then
            for _, entry in ipairs(moves) do
                local k = tostring(entry[1] or "")
                local m = tostring(entry[2] or "")
                if k ~= "" and m ~= "" then
                    local nk = normSkill(m)
                    moveByNorm[nk] = { Key = k, Name = m }
                    table.insert(moveList, { Norm = nk, Key = k, Name = m })
                end
            end
        end
        local remoteAliases = {
            barrage = "barrage",
            heavy = "heavypunch",
            ts = "timestop",
            timeskip = "timeskip",
            gun = "knifethrow",
            dough = "doughnut",
            jump = "standjump",
        }
        local function resolveRemoteLabel(rawName)
            local nr = normSkill(rawName)
            local hit = moveByNorm[nr] or (remoteAliases[nr] and moveByNorm[remoteAliases[nr]])
            if not hit and #nr >= 3 then
                for _, item in ipairs(moveList) do
                    if string.find(item.Norm, nr, 1, true) or string.find(nr, item.Norm, 1, true) then
                        hit = item
                        break
                    end
                end
            end
            if hit then
                return string.format("[%s] %s", hit.Key, hit.Name), hit.Key
            end
            local cfgLbl = Cfg.SKILL_LABELS[rawName]
            if cfgLbl then
                local k = string.match(cfgLbl, "^%[([^%]]+)%]") or ""
                return cfgLbl, k
            end
            if string.match(rawName, "^[ERTFZXHJYUOVCB]$") then
                return string.format("[%s] %s", rawName, rawName), rawName
            end
            return "[?] " .. rawName, "?"
        end

        for _, child in ipairs(events:GetChildren()) do
            if child:IsA("RemoteEvent") and not Cfg.IGNORED_STAND_EVENTS[child.Name] then
                local id = "Remote:" .. child.Name
                seen[id] = true
                if State.EnabledSkills[id] == nil then
                    State.EnabledSkills[id] = not Cfg.MOBILITY_SKILLS[child.Name]
                end
                local lbl, keyHint = resolveRemoteLabel(child.Name)
                table.insert(list, {
                    Id = id, Name = child.Name,
                    Label = lbl,
                    Key = keyHint,
                    Kind = (keyHint ~= "" and keyHint ~= "?") and ("Key: " .. keyHint .. " · Remote") or "Remote",
                    Order = Cfg.SKILL_ORDER[child.Name] or 20,
                })
            end
        end

        if comms then
            local addedFromMoves = false
            local hasBarrageRemote = events:FindFirstChild("Barrage") ~= nil
            if type(moves) == "table" then
                for i, entry in ipairs(moves) do
                    local keyStr = tostring(entry[1] or "")
                    local moveName = tostring(entry[2] or "")
                    local kc = Enum.KeyCode[keyStr]
                    if kc and keyStr ~= "Q" and keyStr ~= "G" and keyStr ~= "N" and keyStr ~= "P"
                        and not (keyStr == "E" and hasBarrageRemote) then
                        local id = "Comms:" .. keyStr
                        if not seen[id] then
                            seen[id] = true
                            addedFromMoves = true
                            if State.EnabledSkills[id] == nil then State.EnabledSkills[id] = true end
                            table.insert(list, {
                                Id = id, Name = keyStr, Label = string.format("[%s] %s", keyStr, moveName),
                                Key = keyStr,
                                Kind = "Key: " .. keyStr .. " · Comms", KeyCode = kc, Order = 40 + i,
                            })
                        end
                    end
                end
            end
            if not addedFromMoves and not hasBarrageRemote then
                for i, keyStr in ipairs(Cfg.COMMS_SKILLS) do
                    local kc = Enum.KeyCode[keyStr]
                    local id = "Comms:" .. keyStr
                    if kc and not seen[id] then
                        seen[id] = true
                        if State.EnabledSkills[id] == nil then State.EnabledSkills[id] = true end
                        table.insert(list, {
                            Id = id, Name = keyStr, Label = string.format("[%s] Skill %s", keyStr, keyStr),
                            Key = keyStr,
                            Kind = "Key: " .. keyStr .. " · Comms", KeyCode = kc, Order = 40 + i,
                        })
                    end
                end
            end
        end

        local secHandler = char:FindFirstChild("SecondaryHandler")
        if secHandler then
            local secKeyMap = { yasakani = "V", magatama = "V", yata = "C", kagami = "C", amaterasu = "B", kousou = "F" }
            for i, ch in ipairs(secHandler:GetChildren()) do
                if ch:IsA("RemoteEvent") then
                    local id = "Secondary:" .. ch.Name
                    if not seen[id] then
                        seen[id] = true
                        if State.EnabledSkills[id] == nil then State.EnabledSkills[id] = true end
                        local nch = normSkill(ch.Name)
                        local secKey = nil
                        for pat, k in pairs(secKeyMap) do
                            if string.find(nch, pat, 1, true) then secKey = k; break end
                        end
                        local lbl = secKey and string.format("[%s] %s", secKey, ch.Name) or string.format("Spec [%s]", ch.Name)
                        local kind = secKey and ("Key: " .. secKey .. " · Secondary") or "Secondary"
                        table.insert(list, {
                            Id = id, Name = ch.Name, Label = lbl, Key = secKey,
                            Kind = kind, KeyCode = nil, Order = 70 + i,
                        })
                    end
                end
            end
        end

        table.sort(list, function(a, b)
            if a.Order ~= b.Order then return a.Order < b.Order end
            return a.Name < b.Name
        end)
        local scanKey = Fn.getCurrentStandName() .. "|"
        for _, sk in ipairs(list) do scanKey = scanKey .. sk.Id .. "," end
        cachedSkills = list
        cachedSkillsKey = scanKey
        cachedSkillsAt = os.clock()
        cachedSkillsChar = char
        cachedSkillsStand = standName
        cachedSkillsCount = #events:GetChildren()
        return list, scanKey
    end

    local lastSkill, skillIndex = 0, 0
    local lastM1FiredAt = 0
    local m1PhaseStartedAt = 0
    local activeBarrageTarget, activeBarrageKind, activeBarrageEvents, activeBarrageComms = nil, nil, nil, nil
    function Fn.attack(char, target, onlyE, isPot)
        local events = char:FindFirstChild("StandEvents")
        if not events then
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end
            return
        end
        local now = os.clock()
        local comms = events:FindFirstChild("Comms")

        -- Early-stop Barrage if target died so we immediately move to next target
        if now < State.BarragingUntil then
            local bt = activeBarrageTarget
            local dead = false
            if bt and typeof(bt) == "Instance" then
                if not bt.Parent then
                    dead = true
                else
                    local bHum = bt:FindFirstChildOfClass("Humanoid")
                    if bHum and bHum.Health <= 0 then dead = true end
                end
            end
            if dead then
                State.BarragingUntil = 0
                if activeBarrageKind == "Remote" and activeBarrageEvents and activeBarrageEvents:FindFirstChild("Barrage") then
                    pcall(function() activeBarrageEvents.Barrage:FireServer(false) end)
                elseif activeBarrageKind == "Comms" and activeBarrageComms and activeBarrageComms.Parent then
                    pcall(function() activeBarrageComms:FireServer("End", Enum.KeyCode.E) end)
                end
                activeBarrageTarget = nil
            end
        end

        local isBarraging = now < State.BarragingUntil
        local isPumpkinBoss = false
        if typeof(target) == "Instance" then
            isPumpkinBoss = (target:GetAttribute("GiantPumpkin") == true)
                or (string.find(string.lower(target.Name), "giant pumpkin", 1, true) ~= nil)
        end

        local function fireM1Once()
            lastM1FiredAt = os.clock()
            if comms and comms.Parent then
                pcall(function() comms:FireServer("Beg", Enum.UserInputType.MouseButton1) end)
                task.delay(0.025, function()
                    if comms and comms.Parent then
                        pcall(function() comms:FireServer("End", Enum.UserInputType.MouseButton1) end)
                    end
                end)
            else
                local m1 = events and events:FindFirstChild("M1")
                if m1 then pcall(function() m1:FireServer() end) end
            end
        end

        local function doSteadyM1()
            if isBarraging then return end
            local t = os.clock()
            -- On normal/hard targets wait out combo cooldown; on Pots or Giant Pumpkin boss keep M1 rapid-fire
            if not isPot and not isPumpkinBoss and t < (State.PunchReadyAt or 0) then
                return
            end
            if m1PhaseStartedAt == 0 or (State.PunchComboDoneAt or 0) > m1PhaseStartedAt then
                m1PhaseStartedAt = t
            end
            local cadence = isPot and 0.08 or (isPumpkinBoss and 0.04 or 0.16)
            if (t - lastM1FiredAt) >= cadence then
                fireM1Once()
            end
        end

        -- Check actual distance to target before wasting skills
        local myHRP = char:FindFirstChild("HumanoidRootPart")
        local tDist = 0
        local tHum = (typeof(target) == "Instance") and target:FindFirstChildOfClass("Humanoid") or nil
        if myHRP and typeof(target) == "Instance" and target.Parent then
            local tHRP = target:FindFirstChild("HumanoidRootPart")
            local tPos = tHRP and tHRP.Position or target:GetPivot().Position
            tDist = (myHRP.Position - tPos).Magnitude
        end
    function Fn.isEffectiveFarm()
        local w = State.PriorityWinner
        return (w == "AutoFarm") or (w == "BossHunter") or (w == "DailyQuests" and (State.DailyDriveMode == "Farm" or State.DailyDriveMode == "Quest"))
    end
    function Fn.isEffectiveRaid()
        local w = State.PriorityWinner
        return (w == "AutoRaid") or (w == "DailyQuests" and State.DailyDriveMode == "Lair")
    end
    function Fn.isEffectivePots()
        return State.PriorityWinner == "ShamrockPots"
    end
    function Fn.isEffectiveChara()
        return State.PriorityWinner == "CharaQuest"
    end

        local inRaidNow = (Fn.isEffectiveRaid() and Fn.isInLair()) and true or false
        local activeH = math.abs(tonumber(inRaidNow and State.RaidHeight or State.FarmHeight) or 0)
        local activeD = tonumber(inRaidNow and State.RaidDistance or State.FarmDistance) or 4
        local maxSkillRange = math.max(inRaidNow and 42 or 24, activeD + activeH + 14)
        local inSkillRange = (tDist <= maxSkillRange)

        -- Focus on Full M1 combo first, then weave ready skills; prioritize E (Barrage) without spamming T (LvUp)
        local punchOnCd = (now < (State.PunchReadyAt or 0))
        local m1FallbackReady = (m1PhaseStartedAt > 0 and (now - m1PhaseStartedAt) >= 0.75)
        local canUseComboSkill = isPot or punchOnCd or m1FallbackReady

        local inRaid = inRaidNow
        local useSkillsNow = inRaid and State.RaidUseSkills or State.UseSkills
        if (not isPot and not useSkillsNow) or isBarraging or not inSkillRange or (now - lastSkill) < 0.20 then
            doSteadyM1()
            return
        end
        local skills = Fn.getAvailableSkills()
        if #skills == 0 then
            doSteadyM1()
            return
        end

        local barrageMaxHold = 4.5
        local barrageRepeat = 4.7
        local curStand = Fn.getCurrentStandName()
        if State.LastSkillStand ~= curStand then
            State.LastSkillStand = curStand
            State.RealSkillReadyAt = {}
            State.SkillCooldowns = {}
            State.BarragingUntil = 0
            State.PunchReadyAt = 0
            State.PunchComboDoneAt = 0
        end
        local moveCdVal = char:FindFirstChild("MoveCD")
        local function isCharMoveCd()
            if moveCdVal and moveCdVal:IsA("BoolValue") and moveCdVal.Value == true then
                return true
            end
            return char:GetAttribute("MoveCD") == true
        end
        local function isSkillCooldownPending(sk, tNow, fallbackSec)
            if State.RealSkillReadyAt then
                local realReady = State.RealSkillReadyAt[sk.Id]
                if realReady then
                    if tNow < realReady then return true end
                    return false
                end
                local nameKey = "Label:" .. string.lower(sk.Name or "")
                local labelReady = State.RealSkillReadyAt[nameKey]
                if labelReady and tNow < labelReady then return true end
            end
            return (tNow - (State.SkillCooldowns[sk.Id] or 0)) < fallbackSec
        end

        local function getSkillPriority(sk)
            local n = sk.Name
            if n == "Barrage" or n == "E" or sk.Key == "E" then return 200 end
            if n == "Heavy" or n == "R" or n == "PowerPunch" or n == "CutToDie" or sk.Key == "R" then return 95 end
            if n == "LvUp" or (curStand == "Chara" and sk.Key == "T") then return 45 end
            if Cfg.MOBILITY_SKILLS[n] then return 10 end
            return 70
        end

        local function skillAllowed(id)
            return inRaid and Fn.isRaidSkillEnabled(id) or Fn.isSkillEnabled(id)
        end
        local picked, pickedIdx, bestScore = nil, nil, -1
        for idx, sk in ipairs(skills) do
            local isBarrageSk = (sk.Name == "Barrage" or sk.Name == "E" or sk.Key == "E")
            local isCharaTSk = (sk.Name == "LvUp" or (curStand == "Chara" and sk.Key == "T"))
            local allowed = isPot and isBarrageSk or skillAllowed(sk.Id)
            if (not onlyE or isBarrageSk) and allowed then
                if canUseComboSkill or isBarrageSk then
                    local minRepeat = isBarrageSk and barrageRepeat or (isCharaTSk and 6.0 or 1.4)
                    if not isSkillCooldownPending(sk, now, minRepeat) then
                        local prio = getSkillPriority(sk)
                        local idleBonus = math.min(20, now - (State.SkillCooldowns[sk.Id] or 0))
                        local score = prio + idleBonus
                        if score > bestScore then
                            bestScore = score
                            picked, pickedIdx = sk, idx
                        end
                    end
                end
            end
        end
        if not picked then
            doSteadyM1()
            return
        end
        -- Wait cleanly for MoveCD (e.g. mid-M1/Knife) to drop before firing skill instead of resetting MoveCD with another M1
        if isCharMoveCd() then
            return
        end

        m1PhaseStartedAt = 0
        skillIndex = pickedIdx
        lastSkill = now
        State.SkillCooldowns[picked.Id] = now
        State.LastAttemptedSkill = { Id = picked.Id, At = now }

        local kindStr = tostring(picked.Kind or "")
        if string.find(kindStr, "Remote", 1, true) then
            local remote = events:FindFirstChild(picked.Name)
            if remote and remote:IsA("RemoteEvent") then
                if picked.Name == "Barrage" then
                    State.BarragingUntil = now + barrageMaxHold
                    State.LastBarrageSkill = { Id = picked.Id, At = now }
                    activeBarrageTarget = target
                    activeBarrageKind = "Remote"
                    activeBarrageEvents = events
                    activeBarrageComms = nil
                    pcall(function() remote:FireServer(true) end)
                    task.spawn(function()
                        local startedAt = os.clock()
                        local sawMoveCd = isCharMoveCd()
                        while (os.clock() - startedAt) < barrageMaxHold do
                            if not State.Alive or not target or not target.Parent or os.clock() >= (State.BarragingUntil or 0) then
                                break
                            end
                            local th = target:FindFirstChildOfClass("Humanoid")
                            if not th or th.Health <= 0 then break end
                            if isCharMoveCd() then
                                sawMoveCd = true
                            else
                                local elapsed = os.clock() - startedAt
                                if (sawMoveCd and elapsed >= 0.35) or (not sawMoveCd and elapsed >= 0.45) then
                                    break
                                end
                            end
                            task.wait(0.06)
                        end
                        if activeBarrageEvents == events and events and events:FindFirstChild("Barrage") then
                            pcall(function() events.Barrage:FireServer(false) end)
                        end
                        State.BarragingUntil = 0
                        if activeBarrageTarget == target then activeBarrageTarget = nil end
                        m1PhaseStartedAt = os.clock()
                    end)
                elseif picked.Name == "Timeskip" or picked.Name == "Wormhole" then
                    local tPos
                    if target and target.Parent then
                        local tHRP = target:FindFirstChild("HumanoidRootPart")
                        tPos = tHRP and tHRP.Position or target:GetPivot().Position
                    end
                    if not tPos then
                        local hrp = char:FindFirstChild("HumanoidRootPart")
                        tPos = hrp and (hrp.Position + hrp.CFrame.LookVector * 8) or Vector3.zero
                    end
                    pcall(function() remote:FireServer(tPos) end)
                    m1PhaseStartedAt = os.clock()
                else
                    pcall(function() remote:FireServer() end)
                    m1PhaseStartedAt = os.clock()
                end
            end
        elseif string.find(kindStr, "Comms", 1, true) and comms and picked.KeyCode then
            pcall(function() comms:FireServer("Beg", picked.KeyCode) end)
            if picked.KeyCode == Enum.KeyCode.E then
                State.BarragingUntil = now + barrageMaxHold
                State.LastBarrageSkill = { Id = picked.Id, At = now }
                activeBarrageTarget = target
                activeBarrageKind = "Comms"
                activeBarrageEvents = events
                activeBarrageComms = comms
                task.spawn(function()
                    local startedAt = os.clock()
                    local sawMoveCd = isCharMoveCd()
                    while (os.clock() - startedAt) < barrageMaxHold do
                        if not State.Alive or not target or not target.Parent or os.clock() >= (State.BarragingUntil or 0) then
                            break
                        end
                        local th = target:FindFirstChildOfClass("Humanoid")
                        if not th or th.Health <= 0 then break end
                        if isCharMoveCd() then
                            sawMoveCd = true
                        else
                            local elapsed = os.clock() - startedAt
                            if (sawMoveCd and elapsed >= 0.35) or (not sawMoveCd and elapsed >= 0.45) then
                                break
                            end
                        end
                        task.wait(0.06)
                    end
                    if comms and comms.Parent then pcall(function() comms:FireServer("End", picked.KeyCode) end) end
                    State.BarragingUntil = 0
                    if activeBarrageTarget == target then activeBarrageTarget = nil end
                    m1PhaseStartedAt = os.clock()
                end)
            else
                -- Hold briefly until server registers cooldown (tap skills fire CoolDownGUI fast; hold/charge skills get ~0.35s)
                local castAt = now
                task.spawn(function()
                    local deadline = os.clock() + 0.35
                    while os.clock() < deadline do
                        local rr = State.RealSkillReadyAt and State.RealSkillReadyAt[picked.Id]
                        if rr and rr > castAt then break end
                        task.wait(0.04)
                    end
                    if comms and comms.Parent then pcall(function() comms:FireServer("End", picked.KeyCode) end) end
                    m1PhaseStartedAt = os.clock()
                end)
            end
        elseif string.find(kindStr, "Secondary", 1, true) then
            local sec = char:FindFirstChild("SecondaryHandler")
            local rem = sec and sec:FindFirstChild(picked.Name)
            if rem and rem:IsA("RemoteEvent") then
                pcall(function() rem:FireServer() end)
            end
            m1PhaseStartedAt = os.clock()
        end
    end

    local pullingBusy = false
    local lastEngagedTarget = nil
    function Fn.resetEngagedTarget()
        lastEngagedTarget = nil
        restoreAutoRotate()
    end
    function Fn.engageTarget(char, target, isPulling)
        if not target or not target.Parent then return end
        if not Fn.ensureStandSummoned(char) then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local tHRP = target:FindFirstChild("HumanoidRootPart")
        local tCF = tHRP and tHRP.CFrame or target:GetPivot()
        local tPos = tCF.Position
        local isRaidCombat = (Fn.isEffectiveRaid and Fn.isEffectiveRaid() and Fn.isInLair())
        local offsetCF, activeMode, distVal, yOff = getEffectiveCombatOffset(isRaidCombat, target)
        local justSwitched = (target ~= lastEngagedTarget)
        lastEngagedTarget = target
        local isFastThief = (target:GetAttribute("ShardThief") == true)
            or (string.find(string.lower(target.Name), "thief", 1, true) ~= nil)
            or (target:FindFirstChild("CrystalPiece") ~= nil)
        local snapThreshold = isFastThief and 16.0 or (offsetCF.Position.Magnitude + 6)
        if hrp and (justSwitched or (hrp.Position - tPos).Magnitude > snapThreshold) then
            local dest
            if isFastThief then
                dest, tPos = getFastThiefDest(tHRP, tCF, tPos, distVal)
            elseif activeMode == "Above" or activeMode == "Under" then
                local backDir = -tCF.LookVector
                backDir = Vector3.new(backDir.X, 0, backDir.Z)
                if backDir.Magnitude > 0.01 then backDir = backDir.Unit else backDir = Vector3.new(0, 0, 1) end
                dest = Vector3.new(tPos.X + backDir.X * distVal, tPos.Y + yOff, tPos.Z + backDir.Z * distVal)
            else
                dest = (tCF * offsetCF).Position
            end
            hrp.CFrame = safeLookAt(dest, tPos, tCF.LookVector)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
        if isPulling then
            if pullingBusy then return end
            pullingBusy = true
            task.spawn(function()
                local tHum = target:FindFirstChildOfClass("Humanoid")
                local startHp = tHum and tHum.Health or 0
                local deadline = os.clock() + 0.55
                Fn.tapM1Only(char)
                task.wait(0.08)
                while State.Alive and target.Parent and tHum and tHum.Health > 0 and os.clock() < deadline do
                    Fn.tapM1Only(char)
                    if tHum.Health < startHp then break end
                    task.wait(0.10)
                end
                AggroedAt[target] = os.clock()
                State.CurrentTarget = nil
                pullingBusy = false
            end)
        else
            Fn.attack(char, target, false, false)
        end
    end

    local potPromptCd = setmetatable({}, { __mode = "k" })
    function Fn.attackPot(char, pot)
        if not pot then return end
        if type(pot) == "table" and pot.IsSpawnHint then
            if workspace.StreamingEnabled and pot.Pos then
                pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, pot.Pos, 2)
            end
            return
        end
        if typeof(pot) ~= "Instance" or not pot.Parent then return end
        local now = os.clock()
        local pr = pot:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pr and (now - (potPromptCd[pr] or 0)) >= 1.2 then
            potPromptCd[pr] = now
            -- ���¡Ẻ�����͡�ٻ��ѡ ����������˹�ǧ�ѧ��е� M1/ʡ��
            task.spawn(Fn.triggerPrompt, pr)
        end
        local cd = pot:FindFirstChildWhichIsA("ClickDetector", true)
        if cd and fireclickdetector then pcall(fireclickdetector, cd) end
        -- ���������� M1 �Ѻʡ�� E / Barrage ��ҹ���������ᵡ���ش
        Fn.attack(char, pot, true, true)
    end
end

-- ==========================================
-- Heartbeat Position Lock & Main Loop
-- ==========================================
local voidRayParams = RaycastParams.new()
voidRayParams.FilterType = Enum.RaycastFilterType.Exclude
local voidRayChar = nil
local lastHbErrAt = 0
local lastHbStreamReqAt = 0
local function requestStreamThrottled(pos, timeoutSec)
    if not workspace.StreamingEnabled or not pos then return end
    local nowS = os.clock()
    if (nowS - lastHbStreamReqAt) < 1.8 then return end
    lastHbStreamReqAt = nowS
    task.spawn(function()
        pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, pos, timeoutSec or 1.5)
    end)
end
Conns.hb = RunService.Heartbeat:Connect(function()
    if not State.Alive then
        restoreAutoRotate()
        if Conns.hb then Conns.hb:Disconnect() end
        return
    end
    local okHb, errHb = pcall(function()
    if State.CollectingItem or State.TalkingToNpc or State.AutoRoll or os.clock() < State.RespawnUntil then
        restoreAutoRotate()
        return
    end

    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then
        restoreAutoRotate()
        return
    end

    -- ˹բ�鹷���ʹ�����������ʹ��ӡ���ࡳ��
    if State.Escaping and State.EscapePos then
        restoreAutoRotate()
        hrp.CFrame = CFrame.new(State.EscapePos)
        hrp.AssemblyLinearVelocity = Vector3.zero
        return
    end

    local inLair = Fn.isInLair()
    local effRaid = Fn.isEffectiveRaid and Fn.isEffectiveRaid() or false
    local effPots = Fn.isEffectivePots and Fn.isEffectivePots() or false
    local effFarm = Fn.isEffectiveFarm and Fn.isEffectiveFarm() or false
    if effRaid and inLair then
        if State.HalloweenSafePos then
            restoreAutoRotate()
            hrp.CFrame = CFrame.new(State.HalloweenSafePos)
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            return
        end
        if State.LichHoverPos then
            restoreAutoRotate()
            if State.LichHoverLook and (State.LichHoverPos - State.LichHoverLook).Magnitude > 0.1 then
                hrp.CFrame = safeLookAt(State.LichHoverPos, State.LichHoverLook)
            else
                hrp.CFrame = CFrame.new(State.LichHoverPos)
            end
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            return
        end
    end
    if effPots and not effRaid and not inLair and State.CurrentPot then
        local pot = State.CurrentPot
        local invalidInst = (typeof(pot) == "Instance" and (not pot.Parent or not pot:IsDescendantOf(workspace)))
        local invalidHint = (type(pot) == "table" and pot.IsSpawnHint and pot.Key and RespawnData.PotSpawns[pot.Key] == nil)
        if invalidInst or invalidHint then
            State.CurrentPot = nil
        else
            local _, pPos = Fn.getPotPartAndPos(pot)
            if pPos then
                -- �ش��Թ������˹�ҵ����ͷͧ (�Դ Noclip ���Ǥ��ǡѹ�Դ���)
                for _, part in ipairs(char:GetChildren()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
                hum.AutoRotate = false
                autoRotateLockHum = hum
                local depth = math.clamp((tonumber(State.FarmDistance) or 3.5) + 5.0, 8.5, 13.0)
                State.LastPotPos = pPos
                local standPos = pPos - Vector3.new(0, depth, 0)
                hrp.CFrame = safeLookAt(standPos, pPos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                requestStreamThrottled(pPos, 1.5)
                return
            end
        end
    end

    local effChara = Fn.isEffectiveChara and Fn.isEffectiveChara() or false
    local farmingActive = effFarm or (effChara and State.CurrentTarget ~= nil) or (effRaid and inLair)
    if not farmingActive or not State.CurrentTarget then
        restoreAutoRotate()
        -- �ѹ���š��ѧ�� Raid / �����ҧ�� Replay ���������������������
        if effRaid and inLair and not State.CurrentTarget then
            if Fn.restoreNoclip then Fn.restoreNoclip() end
            if voidRayChar ~= char then
                voidRayChar = char
                voidRayParams.FilterDescendantsInstances = { char }
            end
            local downHit = workspace:Raycast(hrp.Position + Vector3.new(0, 4, 0), Vector3.new(0, -180, 0), voidRayParams)
            if not downHit then
                local upHit = workspace:Raycast(hrp.Position + Vector3.new(0, 75, 0), Vector3.new(0, -240, 0), voidRayParams)
                local safePos = (upHit and upHit.Position or State.LairAnchor or hrp.Position) + Vector3.new(0, 4, 0)
                hrp.CFrame = CFrame.new(safePos)
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            elseif hrp.AssemblyLinearVelocity.Y < -5 then
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
        end
        return
    end

    local target = State.CurrentTarget
    local tHum = target:FindFirstChildOfClass("Humanoid")
    if not target.Parent or not tHum or tHum.Health <= 0 then
        restoreAutoRotate()
        State.CurrentTarget = nil
        return
    end

    hum.AutoRotate = false
    autoRotateLockHum = hum
    local tHRP = target:FindFirstChild("HumanoidRootPart")
    local tCF = tHRP and tHRP.CFrame or target:GetPivot()
    local isRaidCombat = (effRaid and inLair)
    local offsetCF, activeMode, distVal, yOff = getEffectiveCombatOffset(isRaidCombat, target)
    do
        local tPos = tCF.Position
        local isFastThief = (target:GetAttribute("ShardThief") == true)
            or (string.find(string.lower(target.Name), "thief", 1, true) ~= nil)
            or (target:FindFirstChild("CrystalPiece") ~= nil)
        local orbitLich = false
        if isFastThief then
            -- Crystal/Shard Thief runs fast: position IN FRONT (6-8.5) and angled HIGH UP (+12.5 studs) above melee counter-hits
            State.HoverAnchor = nil
            local standPos, aimPos = getFastThiefDest(tHRP, tCF, tPos, distVal)
            hrp.CFrame = safeLookAt(standPos, aimPos, tCF.LookVector)
        elseif orbitLich then
            -- Orbit slightly higher & wider around The Lich so ground wells and close swings miss while Stand hits
            local ang = os.clock() * 2.8
            local orbitR = math.max(7.5, distVal)
            local orbitY = math.max(5.5, yOff)
            local orbitPos = Vector3.new(tPos.X + math.cos(ang) * orbitR, tPos.Y + orbitY, tPos.Z + math.sin(ang) * orbitR)
            hrp.CFrame = safeLookAt(orbitPos, tPos, tCF.LookVector)
        elseif activeMode == "Above" or activeMode == "Under" then
            -- ��¹�觺����/��Թ�᡹�š �����ع���������§����͹�͹����/���
            local backDir = -tCF.LookVector
            backDir = Vector3.new(backDir.X, 0, backDir.Z)
            if backDir.Magnitude > 0.01 then backDir = backDir.Unit else backDir = Vector3.new(0, 0, 1) end
            local desiredPos = Vector3.new(tPos.X + backDir.X * distVal, tPos.Y + yOff, tPos.Z + backDir.Z * distVal)
            local hoverPos = State.HoverAnchor
            local deadzone = math.max(2.0, math.min(4.0, distVal * 0.6))
            if State.HoverTarget ~= target or State.HoverMode ~= activeMode or State.HoverDist ~= distVal or State.HoverHeight ~= yOff or not hoverPos
                or (Vector2.new(desiredPos.X - hoverPos.X, desiredPos.Z - hoverPos.Z)).Magnitude > deadzone
                or math.abs(desiredPos.Y - hoverPos.Y) > 0.8 then
                hoverPos = desiredPos
                State.HoverAnchor = hoverPos
                State.HoverTarget = target
                State.HoverMode = activeMode
                State.HoverDist = distVal
                State.HoverHeight = yOff
            end
            hrp.CFrame = safeLookAt(hoverPos, tPos, tCF.LookVector)
        else
            State.HoverAnchor = nil
            local cf = tCF * offsetCF
            hrp.CFrame = safeLookAt(cf.Position, tPos, tCF.LookVector)
        end
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        if not tHRP then
            requestStreamThrottled(tPos, 1.5)
        end
    end
    end)
    if not okHb and (os.clock() - lastHbErrAt) >= 3 then
        lastHbErrAt = os.clock()
        warn("[SR_HB]", errHb)
    end
end)

Conns.charAdded = LocalPlayer.CharacterAdded:Connect(function()
    State.CurrentTarget = nil
    if Fn.resetEngagedTarget then Fn.resetEngagedTarget() end
    State.CurrentPot = nil
    State.LairAnchor = nil
    State.LichHoverPos = nil
    State.LichHoverLook = nil
    State.LichPromptBusy = false
    State.LichCarryingFlame = false
    State.LichDodgeUntil = 0
    State.LichDodgePos = nil
    State.HalloweenSafePos = nil
    State.HoverAnchor = nil
    State.HoverTarget = nil
    State.HoverMode = nil
    State.RealSkillReadyAt = {}
    State.LastAttemptedSkill = nil
    State.PunchReadyAt = 0
    State.PunchComboDoneAt = 0
    State.Escaping = false
    State.EscapePos = nil
    State.RespawnUntil = os.clock() + 2.5
    -- ����ҡ�õ�駤�������������ѧ�յ��/���ᵹ����
    task.delay(0.25, function()
        if not State.Alive then return end
        if Fn.applyCameraNoclip then pcall(Fn.applyCameraNoclip, State.CameraNoclip) end
        if State.SpeedEnabled and Fn.applyWalkSpeed then pcall(Fn.applyWalkSpeed, true) end
        if State.HitboxEnabled and Fn.updateMobHitboxes then pcall(Fn.updateMobHitboxes) end
        if State.AutoEquipAccessories and Fn.autoEquipAccessories then
            task.delay(0.35, function() if State.Alive and State.AutoEquipAccessories then pcall(Fn.autoEquipAccessories, true) end end)
            task.delay(1.35, function() if State.Alive and State.AutoEquipAccessories then pcall(Fn.autoEquipAccessories, true) end end)
        end
        if State.AutoVampireUmbrella and Fn.autoHoldVampireUmbrella then
            task.delay(0.45, function() if State.Alive and State.AutoVampireUmbrella then pcall(Fn.autoHoldVampireUmbrella, true) end end)
        end
        if Fn.syncAllButtons then pcall(Fn.syncAllButtons) end
    end)
end)

-- �к� Noclip �ӧҹ੾�е͹���ѧ����� ��Ф׹��� CanCollide �ѹ���������ش
do
    local noclipOrig = setmetatable({}, { __mode = "k" })
    function Fn.restoreNoclip()
        for part, orig in pairs(noclipOrig) do
            if part and part.Parent then
                pcall(function() part.CanCollide = orig end)
            end
            noclipOrig[part] = nil
        end
    end

    local origCamOcclusion
    function Fn.applyCameraNoclip(enabled)
        pcall(function()
            if origCamOcclusion == nil then
                origCamOcclusion = LocalPlayer.DevCameraOcclusionMode
            end
            LocalPlayer.DevCameraOcclusionMode = enabled
                and Enum.DevCameraOcclusionMode.Invisicam
                or (origCamOcclusion or Enum.DevCameraOcclusionMode.Zoom)
        end)
    end

    local noclipCachedChar, noclipCacheAt, noclipCharParts = nil, 0, {}
    Conns.noclip = RunService.Stepped:Connect(function()
        if not State.Alive then
            if Conns.noclip then Conns.noclip:Disconnect() end
            Fn.restoreNoclip()
            return
        end
        if not State.FreeNoclip and not State.Escaping and not State.CollectingItem and State.CurrentTarget == nil and State.CurrentPot == nil then
            if next(noclipOrig) then Fn.restoreNoclip() end
            return
        end
        local inLair = Fn.isInLair()
        local effFarm = Fn.isEffectiveFarm and Fn.isEffectiveFarm() or false
        local effRaid = Fn.isEffectiveRaid and Fn.isEffectiveRaid() or false
        local effPots = Fn.isEffectivePots and Fn.isEffectivePots() or false
        local pauseForNpc = (State.TalkingToNpc == true or State.ShamrockShopSyncing == true or State.MarketShopSyncing == true)
        local isFarming = (not pauseForNpc) and (
            (effFarm and State.CurrentTarget ~= nil)
            or (effRaid and inLair and State.CurrentTarget ~= nil)
            or (effPots and State.CurrentPot ~= nil)
            or State.Escaping or State.CollectingItem
        )
        local active = State.FreeNoclip or (isFarming and (State.Noclip or State.OffsetMode == "Under" or (effRaid and inLair and State.RaidAlternateOffset)))
        if not active then
            if next(noclipOrig) then Fn.restoreNoclip() end
            return
        end
        local char = LocalPlayer.Character
        if not char then return end
        if noclipCachedChar ~= char or (os.clock() - noclipCacheAt) > 1.5 then
            noclipCachedChar = char
            noclipCacheAt = os.clock()
            table.clear(noclipCharParts)
            for _, part in ipairs(char:GetChildren()) do
                if part:IsA("BasePart") then table.insert(noclipCharParts, part) end
            end
        end
        for _, part in ipairs(noclipCharParts) do
            if part.Parent then
                if noclipOrig[part] == nil then noclipOrig[part] = part.CanCollide end
                if part.CanCollide then part.CanCollide = false end
            end
        end
    end)
end

local lastAntiAfkAt = os.clock()
Conns.antiAfk = LocalPlayer.Idled:Connect(function()
    if not State.AntiAFK then return end
    lastAntiAfkAt = os.clock()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

Conns.fpsVfx = VfxFolder.DescendantAdded:Connect(function(obj)
    if not State.FpsBoost then return end
    if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
        or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles")
        or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight")
        or obj:IsA("Highlight") then
        pcall(function()
            obj.Enabled = false
            if obj:IsA("ParticleEmitter") then obj.Rate = 0 end
        end)
    elseif obj:IsA("Explosion") then
        pcall(function() obj.Visible = false end)
    elseif obj:IsA("BasePart") then
        pcall(function() obj.CastShadow = false end)
    end
end)

task.spawn(function()
    if State.FpsBoost and Fn.applyFpsBoost then pcall(Fn.applyFpsBoost, true) end
    if Fn.applyCameraNoclip then pcall(Fn.applyCameraNoclip, State.CameraNoclip) end
    if State.HitboxEnabled and Fn.updateMobHitboxes then pcall(Fn.updateMobHitboxes) end
    if State.AutoClaimDaily and Fn.claimDailyLogin then task.spawn(Fn.claimDailyLogin) end
    State.ConfigReady = true
    local okSync, errSync = pcall(Fn.syncAllButtons)
    if not okSync then
        warn("[SR_AutoFarmUI] syncAllButtons error:", errSync)
    end
    task.spawn(pcall, Fn.refreshMobList)
    task.spawn(pcall, Fn.refreshItemList, true)
    task.spawn(pcall, Fn.refreshMarketShop)
    task.spawn(pcall, Fn.buildLairList)
    task.spawn(pcall, Fn.refreshRarityChips)
    task.spawn(pcall, Fn.refreshStandPicker)
    task.spawn(pcall, Fn.refreshTraitPicker)
    task.spawn(pcall, Fn.updateEventBanner)
    task.spawn(pcall, Fn.refreshPotList, true)
    task.spawn(pcall, Fn.refreshShamrockShop)
    task.spawn(pcall, Fn.updateRollInfoBox)
end)

do
    function Fn.findCharaNpc()
        local map = workspace:FindFirstChild("Map")
        local npcs = map and map:FindFirstChild("NPCs")
        if npcs then
            for _, npc in ipairs(npcs:GetChildren()) do
                local low = string.lower(npc.Name)
                local dAttr = string.lower(tostring(npc:GetAttribute("DialogueNpc") or ""))
                local qAttr = string.lower(tostring(npc:GetAttribute("QuestName") or ""))
                if (string.find(low, "chara", 1, true) and not string.find(low, "character", 1, true))
                    or string.find(low, "determination", 1, true)
                    or string.find(dAttr, "chara", 1, true) or string.find(qAttr, "chara", 1, true) then
                    return npc
                end
                local pr = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pr then
                    local pTxt = string.lower((pr.ObjectText or "") .. " " .. (pr.ActionText or ""))
                    if string.find(pTxt, "chara", 1, true) or string.find(pTxt, "determination", 1, true) then
                        return npc
                    end
                end
            end
        end
        return nil
    end

    local function talkToCharaNpc(npc)
        if not npc then return false end
        local now = os.clock()
        if (now - (State.CharaLastTalkAt or 0)) < 2.2 then return false end
        State.CharaLastTalkAt = now
        State.TalkingToNpc = true
        pcall(function()
            local pos = npc:GetPivot().Position
            Fn.teleportTo(pos, 2)
            task.wait(0.35)
            local pr = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr then Fn.triggerPrompt(pr, pos) end
            task.wait(0.35)
            Fn.closeDialogueGuiIfOpen()
        end)
        State.TalkingToNpc = false
        return true
    end

    local function hasDeterminationHeart(char)
        for _, h in ipairs(CollectionService:GetTagged("DeterminationHeart")) do
            if h and h.Parent and char and h:IsDescendantOf(char) then
                return true
            end
        end
        if char and (char:FindFirstChild("DeterminationHeart", true) or char:GetAttribute("Love20") == true) then
            return true
        end
        local loveAttr = LocalPlayer:GetAttribute("LOVE") or LocalPlayer:GetAttribute("Love") or (char and (char:GetAttribute("LOVE") or char:GetAttribute("Love")))
        if tonumber(loveAttr) and tonumber(loveAttr) >= 20 then
            return true
        end
        return false
    end

    function Fn.stepAutoCharaQuest()
        local now = os.clock()
        if (now - (State.CharaLastStepAt or 0)) < 0.8 then return end
        State.CharaLastStepAt = now

        local function setCharaStatus(msg)
            State.CharaStatusMsg = msg
            if UI.CharaSubLabel then UI.CharaSubLabel.Text = msg end
        end

        if Fn.getCurrentStandName() == "Chara" then
            State.AutoCharaQuest = false
            State.Enabled = false
            State.CharaFarmingMobs = false
            State.CharaKnifePending = false
            State.CharaSurviveUntil = 0
            setCharaStatus("Chara obtained!")
            Fn.syncAllButtons()
            return
        end

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then return end

        -- Step 8: If we already received Determination Soul, use it and DO NOT talk to Chara again!
        if State.CharaStep == 8 or Fn.countOwnedTool("Determination Soul") > 0 then
            if Fn.countOwnedTool("Determination Soul") > 0 then
                State.Enabled = false
                State.CharaFarmingMobs = false
                setCharaStatus("Step 8: Using Determination Soul...")
                Fn.useOwnedTool("Determination Soul")
                return
            end
        end

        -- Step 4: Take Determination Knife when spawned
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local detKnifeGui = pg and pg:FindFirstChild("DeterminationKnife")
        local detKnifeLocal = workspace:FindFirstChild("DeterminationKnifeLocal")
        if State.CharaKnifePending or detKnifeGui or detKnifeLocal then
            State.CharaStep = 4
            State.CharaFarmingMobs = false
            setCharaStatus("Step 4: Taking Determination Knife...")
            State.TalkingToNpc = true
            pcall(function()
                if detKnifeLocal then
                    local kp = detKnifeLocal:FindFirstChildWhichIsA("BasePart", true)
                    if kp then
                        Fn.teleportTo(kp.Position, 2)
                        task.wait(0.25)
                        local pr = detKnifeLocal:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pr then Fn.triggerPrompt(pr, kp.Position) end
                    end
                end
                local evs = ReplicatedStorage:FindFirstChild("Events")
                local detEv = evs and evs:FindFirstChild("DeterminationQuest")
                if detEv and detEv:IsA("RemoteEvent") then
                    detEv:FireServer("Knife")
                end
            end)
            State.TalkingToNpc = false
            return
        end

        -- Step 7: Fight Chara Boss if spawned nearby
        local charaBoss = nil
        for _, m in ipairs(Living:GetChildren()) do
            if m:IsA("Model") and m ~= char and not Players:GetPlayerFromCharacter(m) and string.find(string.lower(m.Name), "chara", 1, true) then
                local bHum = m:FindFirstChildOfClass("Humanoid")
                if bHum and bHum.Health > 0 then
                    charaBoss = m
                    break
                end
            end
        end
        if charaBoss then
            State.CharaStep = 7
            State.CharaFarmingMobs = false
            setCharaStatus("Step 7: Fighting Chara Boss!")
            State.CurrentTarget = charaBoss
            Fn.activateCombatAssists()
            Fn.engageTarget(char, charaBoss, false)
            return
        end

        -- Step 5: 3-minute Survival sequence (stay outside safe-zone, fight/kite Shadows)
        if State.CharaStep == 5 and (State.CharaSurviveUntil or 0) > 0 then
            State.CharaFarmingMobs = false
            if now < State.CharaSurviveUntil then
                local rem = math.ceil(State.CharaSurviveUntil - now)
                setCharaStatus(string.format("Step 5: Survive Shadows (%ds left)", rem))
                local shadow = nil
                for _, m in ipairs(Living:GetChildren()) do
                    if m:IsA("Model") and m ~= char and not Players:GetPlayerFromCharacter(m) and string.find(string.lower(m.Name), "shadow", 1, true) then
                        local sHum = m:FindFirstChildOfClass("Humanoid")
                        if sHum and sHum.Health > 0 then shadow = m; break end
                    end
                end
                if shadow then
                    State.OffsetMode = "Above"
                    State.FarmHeight = 14
                    State.CurrentTarget = shadow
                    Fn.engageTarget(char, shadow, false)
                else
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    local npc = Fn.findCharaNpc()
                    local center = (npc and npc:GetPivot().Position) or Vector3.new(-330, 70, -560)
                    if hrp and (hrp.Position - center).Magnitude > 120 then
                        Fn.teleportTo(center, 22)
                    elseif hrp then
                        hrp.CFrame = CFrame.new(center + Vector3.new(math.cos(now * 2) * 18, 22, math.sin(now * 2) * 18))
                        hrp.AssemblyLinearVelocity = Vector3.zero
                    end
                end
                return
            else
                State.CharaSurviveUntil = 0
                local npc = Fn.findCharaNpc()
                if npc then talkToCharaNpc(npc) end
                return
            end
        end

        local npc = Fn.findCharaNpc()

        -- Step 0 or Step 1: Talk to Chara 3 times to start quest
        if (State.CharaStep or 0) <= 1 then
            State.CharaFarmingMobs = false
            if npc then
                setCharaStatus(string.format("Step 1: Talking to Chara (%d/3)...", State.CharaTalkCount or 0))
                talkToCharaNpc(npc)
            else
                setCharaStatus("Determination NPC not loaded (enter Palace via Anielicaa first)")
            end
            return
        end

        -- Step 2: Farm LOVE 20 until heart appears on chest, then return to Chara
        if State.CharaStep == 2 then
            if hasDeterminationHeart(char) then
                State.CharaFarmingMobs = false
                State.Enabled = false
                State.CurrentTarget = nil
                setCharaStatus("Step 2 complete (LOVE 20)! Returning to Chara...")
                if npc then talkToCharaNpc(npc) end
                return
            end
            setCharaStatus("Step 2: Farming LOVE 20 (Bosses / Unlucky Guest)...")
            State.QuestMode = false
            State.BossHunter = true
            if State.SelectedMob ~= "Unlucky Guest" then Fn.setSelectedMob("Unlucky Guest") end
            State.CharaFarmingMobs = true
            State.Enabled = true
            Fn.activateCombatAssists()
            return
        end

        -- Step 3: Kill 15 Pillarmen / Unlucky Guest (no assist)
        if State.CharaStep == 3 then
            setCharaStatus("Step 3: Farming Pillerman & Unlucky Guest (talk to Chara when 15 done)")
            State.QuestMode = false
            State.BossHunter = false
            local want = (math.floor(now / 15) % 2 == 0) and "Pillerman" or "Unlucky Guest"
            if State.SelectedMob ~= want then Fn.setSelectedMob(want) end
            State.CharaFarmingMobs = true
            State.Enabled = true
            Fn.activateCombatAssists()
            return
        end

        State.CharaFarmingMobs = false

        -- Step 4 fallback: return to Chara if knife already taken
        if State.CharaStep == 4 then
            if npc then talkToCharaNpc(npc) end
            return
        end

        -- Step 6: Sacrifice Stand with Rokakaka
        if State.CharaStep == 6 then
            State.Enabled = false
            if State.CharaAutoSacrifice then
                local st = Fn.getCurrentStandName()
                local rar = Fn.getStandRarity(st)
                local d = LocalPlayer:FindFirstChild("Data")
                local at = d and d:FindFirstChild("Attri") and tostring(d.Attri.Value) or "None"
                if st ~= "None" and at ~= "None" and at ~= "" and (rar == "Rare" or rar == "Epic" or rar == "Mythical" or rar == "Ultra" or rar == "Arcane") then
                    if Fn.countOwnedTool("Rokakaka") > 0 then
                        setCharaStatus("Step 6: Sacrificing " .. st .. " (" .. at .. ")...")
                        Fn.useOwnedTool("Rokakaka")
                        task.wait(0.8)
                        if npc then talkToCharaNpc(npc) end
                        return
                    end
                end
            end
            setCharaStatus("Step 6: Eat Rokakaka on a 2.5%+ Stand with Trait, then talk to Chara")
            return
        end

        -- Step 7 fallback: talk to Chara to start duel
        if State.CharaStep == 7 then
            if npc then talkToCharaNpc(npc) end
            return
        end
    end

    local lastPrioCheckAt = 0
    local lastPrioSig = nil
    local prioLastMode = nil
    function Fn.stepPrioritySystem()
        if Cfg.LAIR_LOCKED then
            if State.AutoLair then State.AutoLair = false end
            if State.WantRaid150 then State.WantRaid150 = false end
            if State.WantRaid250 then State.WantRaid250 = false end
            if State.DailyLairOverrideId then State.DailyLairOverrideId = nil end
            if State.DailyDriveMode == "Lair" then State.DailyDriveMode = nil end
        end
        if State.AutoRoll or State.CollectingItem or State.TalkingToNpc then return end
        local now = os.clock()
        local inLair = Fn.isInLair()
        local raidCdRem = math.max(0, (State.RaidCooldownUntil or 0) - now)
        local raidOnCd = (not inLair and raidCdRem > 0)
        local prioKeysSig = {}
        for _, key in ipairs(State.PriorityOrder or {}) do
            table.insert(prioKeysSig, key .. (State.PriorityActive and State.PriorityActive[key] == true and "1" or "0"))
        end
        local sig = table.concat({
            tostring(State.AutoCollectItems),
            tostring(State.AutoFarmPots),
            tostring(State.AutoDailyQuests),
            tostring(State.BossHunter),
            tostring(State.AutoLair),
            tostring(State.AutoCharaQuest),
            tostring(State.Enabled),
            tostring(inLair),
            tostring(raidOnCd),
            tostring(State.PriorityWinner),
            table.concat(prioKeysSig, ","),
        }, "|")
        if sig == lastPrioSig and (now - lastPrioCheckAt) < 0.75 then return end
        lastPrioSig = sig
        lastPrioCheckAt = now

        local chosen = nil
        local raidYielded = false
        for _, key in ipairs(State.PriorityOrder or {}) do
            if State.PriorityActive and State.PriorityActive[key] == true then
                if key == "CollectRare" then
                    if State.AutoCollectItems and not inLair and Fn.scanMapItems then
                        local hasWanted = false
                        for _, it in ipairs(Fn.scanMapItems()) do
                            local readyPrompt = (not it.Prompt) or (it.Prompt.Parent and it.Prompt.Enabled ~= false)
                            if readyPrompt and (not Fn.isRareOrWanted or Fn.isRareOrWanted(it.Name)) then
                                hasWanted = true
                                break
                            end
                        end
                        if hasWanted then chosen = key; break end
                    end
                elseif key == "ShamrockPots" then
                    if State.AutoFarmPots and not inLair and Fn.scanShamrockPots and #Fn.scanShamrockPots() > 0 then
                        chosen = key; break
                    end
                elseif key == "DailyQuests" then
                    if State.AutoDailyQuests then
                        if inLair and (State.DailyDriveMode == "Lair" or State.DailyLairOverrideId ~= nil) then
                            chosen = key; break
                        elseif inLair then
                            -- Yield Lair to AutoRaid if AutoDailyQuests did not initiate it
                        elseif Fn.getGuideBookConfig and Fn.getGuideBookConfig() then
                            local gb = State.GuideBookState or (Fn.syncGuideBook and Fn.syncGuideBook())
                            if type(gb) == "table" and type(gb.Quests) == "table" then
                                local hasNonLair, hasLairLeft = false, false
                                local myLvl = Fn.getMyLevel()
                                for _, q in ipairs(Fn.getGuideBookConfig().Quests) do
                                    local st = gb.Quests[q.Id]
                                    local step = st and tonumber(st.Step) or 1
                                    local steps = tonumber(q.Steps) or 3
                                    if step <= steps and Fn.isGuideQuestDoable and Fn.isGuideQuestDoable(q.Id) then
                                        if q.Id == "Lair" or q.Id == "Lair:100" or q.Id == "Lair:200" then
                                            local okLvl = (q.Id == "Lair" and myLvl >= 15)
                                                or (q.Id == "Lair:100" and myLvl >= 100)
                                                or (q.Id == "Lair:200" and myLvl >= 200)
                                            if okLvl then hasLairLeft = true end
                                        elseif q.Id == "Pickup" then
                                            if Fn.scanMapItems and #Fn.scanMapItems() > 0 then hasNonLair = true end
                                        else
                                            hasNonLair = true
                                        end
                                    end
                                end
                                if hasNonLair or (hasLairLeft and not raidOnCd) then
                                    chosen = key; break
                                elseif hasLairLeft and raidOnCd then
                                    raidYielded = true
                                end
                            else
                                chosen = key; break
                            end
                        end
                    end
                elseif key == "BossHunter" then
                    if State.BossHunter and not inLair then
                        local bossSpawned = false
                        local bossList = Cfg.WORLD_BOSSES or { "Jotaro Over Heaven", "JohnnyJoestar", "Johnny Joestar" }
                        for _, bName in ipairs(bossList) do
                            local bm = Living:FindFirstChild(bName)
                            if bm then
                                local bh = bm:FindFirstChildOfClass("Humanoid")
                                if (bh and bh.Health > 0) or (not bh) then
                                    bossSpawned = true; break
                                end
                            end
                        end
                        if not bossSpawned then
                            for _, tagObj in ipairs(CollectionService:GetTagged("BossBar")) do
                                local bNm = tostring(tagObj:GetAttribute("BossName") or tagObj.Name)
                                if table.find(bossList, bNm) then
                                    local bh = tagObj:FindFirstChildOfClass("Humanoid")
                                    if (not bh) or bh.Health > 0 then
                                        bossSpawned = true; break
                                    end
                                end
                            end
                        end
                        if bossSpawned then chosen = key; break end
                    end
                elseif key == "AutoRaid" then
                    if State.AutoLair then
                        if inLair or not raidOnCd then
                            chosen = key; break
                        else
                            raidYielded = true
                        end
                    end
                elseif key == "CharaQuest" then
                    if State.AutoCharaQuest and not inLair and State.CharaStep ~= 99 then
                        chosen = key; break
                    end
                elseif key == "AutoFarm" then
                    if State.Enabled and not inLair then
                        chosen = key; break
                    end
                end
            end
        end

        State.PriorityWinner = chosen
        if raidYielded and raidCdRem > 0 then
            State.PriorityStatus = string.format("Raid CD %ds -> %s", math.ceil(raidCdRem), chosen or "Waiting")
        else
            State.PriorityStatus = chosen and ("Running: " .. chosen) or "Idle (enable features to coordinate)"
        end
        local stText = "Status: " .. State.PriorityStatus
        if UI.PrioritySubLabel and UI.PrioritySubLabel.Text ~= stText then UI.PrioritySubLabel.Text = stText end
        if chosen == prioLastMode then return end
        prioLastMode = chosen

        State.CurrentTarget = nil
        if Fn.resetEngagedTarget then Fn.resetEngagedTarget() end
        if chosen ~= "DailyQuests" then
            State.DailyDriveMode = nil
            State.ActiveDailyQuestId = nil
            State.DailyLairOverrideId = nil
            State.DailyKillMobSet = nil
            State.DailySingleMob = nil
        end
        if chosen ~= "CharaQuest" then
            State.CharaFarmingMobs = false
        end
        if chosen == "AutoRaid" or chosen == "AutoFarm" or chosen == "BossHunter" or chosen == "DailyQuests" or chosen == "CharaQuest" then
            Fn.activateCombatAssists()
        end
        Fn.syncAllButtons()
    end

    task.spawn(function()
    local lastHudUpdate, lastItemScan, lastHbUpdate = 0, 0, 0
    local deliveryBusy, dailyQuestBusy, charaBusy = false, false, false
    local itemTryCooldown = setmetatable({}, { __mode = "k" })
    while State.Alive do
        local okLoop, errLoop = pcall(function()
            Fn.stepPrioritySystem()
            local winner = State.PriorityWinner
            local effCollect = (winner == "CollectRare") or (winner == "DailyQuests" and State.DailyDriveMode == "Pickup")
            local effPots = (winner == "ShamrockPots")
            local effDaily = (winner == "DailyQuests")
            local effRaid = (winner == "AutoRaid") or (winner == "DailyQuests" and State.DailyDriveMode == "Lair")
            local effChara = (winner == "CharaQuest")
            local effFarm = (winner == "AutoFarm") or (winner == "BossHunter")
                or (winner == "CharaQuest" and State.CharaFarmingMobs == true)
                or (winner == "DailyQuests" and (State.DailyDriveMode == "Farm" or State.DailyDriveMode == "Quest"))

            if State.HitboxEnabled and os.clock() - lastHbUpdate > 0.85 then
                lastHbUpdate = os.clock()
                Fn.updateMobHitboxes()
            end
            if os.clock() - lastHudUpdate > 1 then
                lastHudUpdate = os.clock()
                local lairTag = Fn.isInLair() and " | [RAID]" or ""
                local evtActive = Fn.getShamrockStatus()
                local evtTag = evtActive and " | [EVENT]" or ""
                local nextHud = (effRaid and State.RaidStatusMsg and State.RaidStatusMsg ~= "")
                    and ("[Raid] " .. State.RaidStatusMsg)
                    or string.format("Lv.%d | %s%s%s", Fn.getMyLevel(), Fn.getQuestSummary(), lairTag, evtTag)
                if UI.StatusBar.Text ~= nextHud then UI.StatusBar.Text = nextHud end
                if UI.EventPage.Visible then
                    Fn.updateEventBanner()
                    if Fn.refreshShamrockShop then Fn.refreshShamrockShop() end
                end
                if UI.RollPage.Visible then Fn.updateRollInfoBox() end
                if UI.FarmPage.Visible and State.FarmSubTab == "Skills" then
                    local _, skey = Fn.getAvailableSkills()
                    if skey ~= State.LastSkillScanKey then
                        State.LastSkillScanKey = skey
                        Fn.refreshMobList()
                    end
                end
            end

            if os.clock() - lastItemScan > 1.2 then
                lastItemScan = os.clock()
                local items = Fn.scanMapItems()
                if State.ItemESP then Fn.updateItemESP(items) end
                if State.PlayerESP and Fn.updatePlayerESP then Fn.updatePlayerESP() end
                if UI.ItemsPage.Visible then
                    Fn.refreshItemList(false)
                    if Fn.refreshMarketShop then Fn.refreshMarketShop() end
                end
                if State.PotESP or UI.EventPage.Visible then
                    local pots = Fn.scanShamrockPots()
                    if State.PotESP then Fn.updatePotESP(pots) end
                    if UI.EventPage.Visible then Fn.refreshPotList(false) end
                end
                if effCollect and not Fn.isInLair() and not State.AutoRoll then
                    local nowIt = os.clock()
                    local pickupDaily = (effDaily and State.DailyDriveMode == "Pickup")
                    for _, it in ipairs(items) do
                        local itemKey = it.Prompt or it.Obj
                        local readyPrompt = (not it.Prompt) or (it.Prompt.Parent and it.Prompt.Enabled ~= false)
                        if readyPrompt and (not itemKey or (nowIt - (itemTryCooldown[itemKey] or 0)) > 6) and (pickupDaily or Fn.isRareOrWanted(it.Name)) then
                            if itemKey then itemTryCooldown[itemKey] = nowIt end
                            Fn.collectItem(it)
                            break
                        end
                    end
                end
            end

            if State.AutoCollectGuideBook and not effDaily and not State.AutoRoll and (os.clock() - (State.LastGbAutoClaimCheck or 0)) >= 6.0 then
                State.LastGbAutoClaimCheck = os.clock()
                task.spawn(function()
                    local cfg = Fn.getGuideBookConfig()
                    local gb = State.GuideBookState
                    if not gb or (os.clock() - (State.GuideBookLastSync or 0)) > 12 then
                        gb = Fn.syncGuideBook()
                    end
                    if cfg and type(gb) == "table" and type(gb.Quests) == "table" then
                        for _, q in ipairs(cfg.Quests) do
                            local st = gb.Quests[q.Id]
                            local step = st and tonumber(st.Step) or 1
                            local goal = st and tonumber(st.Goal) or (q.First and q.First[1] or 1)
                            local cnt  = st and tonumber(st.Count) or 0
                            local steps = tonumber(q.Steps) or 3
                            if step <= steps and cnt >= goal then
                                Fn.collectGuideBookAll()
                                if UI.DailyPage and UI.DailyPage.Visible and Fn.refreshDailyList then
                                    task.defer(Fn.refreshDailyList)
                                end
                                break
                            end
                        end
                    end
                end)
            end

            if effChara and not charaBusy and not Fn.isInLair() and not State.AutoRoll and not State.CollectingItem and not State.TalkingToNpc and os.clock() >= State.RespawnUntil then
                charaBusy = true
                task.spawn(function()
                    pcall(Fn.stepAutoCharaQuest)
                    charaBusy = false
                end)
            end

            if State.AutoDelivery and not deliveryBusy and not Fn.isInLair() and not State.AutoRoll and not State.CollectingItem and not State.TalkingToNpc and os.clock() >= State.RespawnUntil then
                deliveryBusy = true
                task.spawn(function()
                    pcall(Fn.stepAutoDelivery)
                    deliveryBusy = false
                end)
            end

            if effDaily and not dailyQuestBusy and not State.AutoRoll then
                dailyQuestBusy = true
                task.spawn(function()
                    pcall(Fn.stepAutoDailyQuest)
                    dailyQuestBusy = false
                end)
            end

            if State.AutoBuyMarket and not Fn.isInLair() and not State.AutoRoll and not State.MarketShopSyncing then
                if not State.MarketShopKey or (State.MarketNextRestock > 0 and os.time() >= State.MarketNextRestock + 2) then
                    if os.clock() - (State.MarketLastSyncAt or 0) >= 30 then
                        State.MarketLastSyncAt = os.clock()
                        if Fn.syncMarketShop then Fn.syncMarketShop() end
                    end
                else
                    Fn.autoBuyMarketItems(false)
                end
            end

            if State.AutoSkillTree and not State.AutoRoll then
                Fn.stepAutoSkillTree()
            end

            if State.AutoOpenGifts and not State.AutoRoll and not State.CollectingItem and not State.TalkingToNpc then
                if Fn.countOwnedTool("Thanksgiving Gift") > 0 and (os.clock() - (State.LastGiftOpenAt or 0)) >= 1.8 then
                    State.LastGiftOpenAt = os.clock()
                    task.spawn(Fn.useOwnedTool, "Thanksgiving Gift")
                end
            end

            if State.AutoEquipAccessories and not State.AutoRoll and not State.CollectingItem and not State.TalkingToNpc then
                Fn.autoEquipAccessories(false)
            end
            if Fn.autoHoldVampireUmbrella and not State.AutoRoll and not State.CollectingItem and not State.TalkingToNpc then
                Fn.autoHoldVampireUmbrella(false)
            end

            if State.SpeedEnabled and Fn.applyWalkSpeed then
                Fn.applyWalkSpeed(true)
            end

            if State.AutoBuyShamrock and not Fn.isInLair() and not State.AutoRoll and not State.ShamrockShopSyncing then
                if not State.ShamrockShopKey or (State.ShamrockNextRestock > 0 and os.time() >= State.ShamrockNextRestock + 2) then
                    if os.clock() - (State.ShamrockLastSyncAt or 0) >= 30 then
                        State.ShamrockLastSyncAt = os.clock()
                        if Fn.syncShamrockShop then Fn.syncShamrockShop() end
                    end
                else
                    Fn.autoBuyShamrockItems(false)
                end
            end

            -- Auto Stand Switcher (1: Farm / 2: Raid / 3: Event & Pots — follows PriorityWinner)
            if State.AutoStandSwitch and not State.TalkingToNpc and not State.AutoRoll and not State.CollectingItem and Fn.ensureStandSignature then
                local eventActive = effPots
                local wantedSig = nil
                if eventActive and State.StandForEvent and State.StandForEvent ~= "None" then
                    wantedSig = State.StandForEvent
                elseif effRaid then
                    local rSig = State.StandForRaid
                    if rSig == "Same" then rSig = State.StandForFarm end
                    if rSig and rSig ~= "None" then wantedSig = rSig end
                elseif (effFarm or effChara) and State.StandForFarm and State.StandForFarm ~= "None" then
                    wantedSig = State.StandForFarm
                end
                if wantedSig then
                    Fn.ensureStandSignature(wantedSig)
                end
            end

            -- Overnight watchdogs for AFK kick & stuck async lock flags
            local nowWd = os.clock()
            if State.AntiAFK and (nowWd - lastAntiAfkAt) >= 600 then
                lastAntiAfkAt = nowWd
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
            end
            if State.TalkingToNpc then
                State.TalkingToNpcSince = State.TalkingToNpcSince or nowWd
                if (nowWd - State.TalkingToNpcSince) > 28 then
                    State.TalkingToNpc = false
                    State.TalkingToNpcSince = nil
                    pcall(Fn.closeDialogueGuiIfOpen)
                end
            else
                State.TalkingToNpcSince = nil
            end
            if State.CollectingItem then
                State.CollectingItemSince = State.CollectingItemSince or nowWd
                if (nowWd - State.CollectingItemSince) > 22 then
                    State.CollectingItem = false
                    State.CollectingItemSince = nil
                end
            else
                State.CollectingItemSince = nil
            end

            if effRaid then
                if State.AutoRoll then
                    Fn.setRaidStatus("Blocked: AutoRoll is ON")
                elseif State.CollectingItem then
                    Fn.setRaidStatus("Blocked: CollectingItem in progress")
                elseif State.TalkingToNpc then
                    -- startSelectedLair updates its own status
                elseif os.clock() < State.RespawnUntil then
                    Fn.setRaidStatus("Waiting: Respawn protection...")
                end
            end
            if not State.CollectingItem and not State.TalkingToNpc and not State.AutoRoll and os.clock() >= State.RespawnUntil then
                local char = LocalPlayer.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if char and hum and hum.Health > 0 then
                    -- �����ʹ����������˹բ�鹷���ʹ��� (��衴 Pose)
                    local hpPct = (hum.MaxHealth > 0) and (hum.Health / hum.MaxHealth * 100) or 100
                    local fighting = effFarm or (effRaid and Fn.isInLair())
                    if State.AutoLifestealC and fighting and not State.Escaping and hpPct < 50 then
                        local nowC = os.clock()
                        if (nowC - (State.LastLifestealAt or 0)) >= 4.0 then
                            local tgt = State.CurrentTarget
                            local hrpC = char:FindFirstChild("HumanoidRootPart")
                            local nearTgt = tgt and tgt.Parent and hrpC and (tgt:GetPivot().Position - hrpC.Position).Magnitude <= 35
                            if nearTgt then
                                State.LastLifestealAt = nowC
                                task.spawn(function()
                                    local stEv = char:FindFirstChild("StandEvents")
                                    local comms = stEv and stEv:FindFirstChild("Comms")
                                    if comms and comms:IsA("RemoteEvent") then
                                        pcall(function() comms:FireServer("Beg", Enum.KeyCode.C) end)
                                        task.wait(0.06)
                                        if comms.Parent then pcall(function() comms:FireServer("End", Enum.KeyCode.C) end) end
                                    else
                                        local okVim, vim = pcall(game.GetService, game, "VirtualInputManager")
                                        if okVim and vim then
                                            pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.C, false, game) end)
                                            task.wait(0.08)
                                            pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.C, false, game) end)
                                        elseif keypress and keyrelease then
                                            pcall(keypress, 0x43)
                                            task.wait(0.08)
                                            pcall(keyrelease, 0x43)
                                        end
                                    end
                                end)
                            end
                        end
                    end
                    if State.LowHpEscape and fighting then
                        if not State.Escaping and hpPct <= State.LowHpPercent then
                            local hrp = char:FindFirstChild("HumanoidRootPart")
                            State.Escaping = true
                            State.EscapePos = (hrp and hrp.Position or Vector3.new(0, 100, 0)) + Vector3.new(0, 48, 0)
                        elseif State.Escaping and hpPct >= math.min(88, State.LowHpPercent + 35) then
                            State.Escaping = false
                            State.EscapePos = nil
                        end
                    else
                        State.Escaping = false
                        State.EscapePos = nil
                    end

                    if not State.Escaping then
                        if effRaid then
                        State.CurrentPot = nil
                        if not Fn.isInLair() then
                            State.ActiveRunningLairId = nil
                            State.WasInLairId = nil
                            State.CurrentTarget = nil
                            State.LairAnchor = nil
                            State.LichHoverPos = nil
                            State.LichPromptBusy = false
                            State.LichCarryingFlame = false
                            State.LichDodgeUntil = 0
                            State.LichDodgePos = nil
                            State.HalloweenSafePos = nil
                            State.HwHoldPos = nil
                            Fn.startSelectedLair()
                        else
                            local mechBusy = false
                            local effLairId = Fn.getEffectiveLairId()
                            if State.WasInLairId ~= effLairId then
                                State.WasInLairId = effLairId
                                State.EnteredLairAt = os.clock()
                            end
                            if effLairId == "lich" and State.AutoLichMechanics then
                                mechBusy = Fn.stepLichLair(char)
                            elseif effLairId == "halloween" then
                                mechBusy = Fn.stepHalloweenLair(char)
                            end
                            local target, isPulling = nil, false
                            if not mechBusy then
                                target, isPulling = Fn.getLairTarget()
                            end
                            State.CurrentTarget = target
                            State.CurrentPulling = isPulling
                            local dodgingLich = (State.LichDodgeUntil and os.clock() < State.LichDodgeUntil)
                            if dodgingLich and target and target.Parent then
                                local lowT = string.lower(target.Name)
                                if string.find(lowT, "chain", 1, true) or string.find(lowT, "pillar", 1, true) or string.find(lowT, "crystal", 1, true) or string.find(lowT, "totem", 1, true) then
                                    dodgingLich = false
                                end
                            end
                            if target and not mechBusy and not dodgingLich then
                                Fn.engageTarget(char, target, isPulling)
                            end
                        end
                    else
                        local huntedPot = false
                        if effPots and not Fn.isInLair() then
                            local pots = Fn.scanShamrockPots()
                            if #pots > 0 then
                                huntedPot = true
                                State.CurrentTarget = nil
                                local nextPot = pots[1]
                                local switched = (State.CurrentPot ~= nextPot.Pot)
                                State.CurrentPot = nextPot.Pot
                                if switched and nextPot.Pos then
                                    State.LastPotPos = nextPot.Pos
                                    local hrp = char:FindFirstChild("HumanoidRootPart")
                                    if hrp then
                                        local depth = math.clamp((tonumber(State.FarmDistance) or 3.5) + 5.0, 8.5, 13.0)
                                        hrp.CFrame = CFrame.lookAt(nextPot.Pos - Vector3.new(0, depth, 0), nextPot.Pos)
                                        hrp.AssemblyLinearVelocity = Vector3.zero
                                    end
                                end
                                Fn.ensureStandSummoned(char)
                                Fn.attackPot(char, nextPot.Pot)
                            else
                                State.CurrentPot = nil
                                if State.LastPotPos then Fn.surfaceFromPot() end
                            end
                        else
                            State.CurrentPot = nil
                            if State.LastPotPos then Fn.surfaceFromPot() end
                        end

                        if not huntedPot and effFarm then
                            local effQuestMode = (effDaily and State.DailyDriveMode == "Quest") or (not effDaily and State.QuestMode)
                            if effQuestMode and State.AutoQuestAccept then
                                local aq = Fn.getActiveKillQuest()
                                local done = Fn.hasCompletedQuest()
                                if done or not aq then
                                    State.CurrentTarget = nil
                                    Fn.tryAcceptOrTurnInQuest()
                                end
                            end
                            local target, isPulling = Fn.getTarget()
                            State.CurrentTarget = target
                            State.CurrentPulling = isPulling
                            if target then Fn.engageTarget(char, target, isPulling) end
                        end
                    end
                    end
                end
            end
        end)
        if not okLoop then
            State.CollectingItem = false
            State.TalkingToNpc = false
            warn("[SR_AutoFarmUI]", errLoop)
            if UI and UI.StatusBar then
                pcall(function()
                    UI.StatusBar.Text = "Loop Err: " .. string.sub(tostring(errLoop), 1, 70)
                end)
            end
        end
        task.wait(0.045)
    end
    end)

    -- Auto Hot-Reload Watcher (checks StandupRight/build.txt every 1.5s)
    if readfile and isfile then
        local HOT_STATE_KEYS = {
            "Enabled", "AutoLair", "PriorityEnabled", "AutoFarmPots", "AutoCollectItems",
            "AutoDailyQuests", "AutoRoll", "AutoBuyShamrock", "AutoBuyMarket",
            "UseSkills", "RaidUseSkills", "HitboxEnabled", "Noclip", "FreeNoclip",
            "AutoCharaQuest", "AutoDailyQuests", "AutoDelivery", "AutoClaimDaily", "AntiAFK", "FpsBoost",
            "AutoVampireUmbrella", "PlayerESP", "ItemESP", "PotESP", "BossHunter",
            "LowHpEscape", "AutoLifestealC", "ForceNextLairStart",
            "SelectedLairId", "SelectedLairDiff", "LichDiff", "QuestMode",
            "WantRaid150", "WantRaid250", "Raid150CooldownUntil", "Raid250CooldownUntil", "ActiveRunningLairId",
            "DailyDriveMode", "ActiveDailyQuestId",
            "AutoStandSwitch", "StandForFarm", "StandForRaid", "StandForEvent",
        }
        task.spawn(function()
            local baseStamp = tostring(S.BuildStamp or "0")
            local srBase = S.BASE or ((isfile and isfile("KoYoX/StandupRight/build.txt")) and "KoYoX/StandupRight/" or "StandupRight/")
            while State.Alive do
                task.wait(1.5)
                if not State.Alive then break end
                if isfile(srBase .. "build.txt") then
                    local okB, rawB = pcall(readfile, srBase .. "build.txt")
                    local curStamp = (okB and type(rawB) == "string") and rawB:gsub("%s+", "") or ""
                    if curStamp ~= "" and curStamp ~= baseStamp then
                        local env = (getgenv and getgenv()) or _G
                        if env then
                            local snap = {}
                            for _, k in ipairs(HOT_STATE_KEYS) do
                                snap[k] = State[k]
                            end
                            env.__SR_HOT_STATE = snap
                        end
                        if Fn.saveConfig then pcall(Fn.saveConfig) end
                        local okSrc, lSrc = pcall(readfile, srBase .. "loader.lua")
                        if okSrc and type(lSrc) == "string" and lSrc ~= "" then
                            local lFn = loadstring(lSrc, "@" .. srBase .. "loader.lua")
                            if lFn then
                                task.spawn(lFn)
                                break
                            end
                        end
                    end
                end
            end
        end)
    end
end
