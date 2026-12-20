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
local WindUI = S.WindUI
local withUiSync = S.withUiSync
local makeTextProxy = S.makeTextProxy
local wrapToggle = S.wrapToggle
local setToggleSafe = S.setToggleSafe
local setSliderSafe = S.setSliderSafe
local setInputSafe = S.setInputSafe
local setDropdownSafe = S.setDropdownSafe
local extractDropdownKey = S.extractDropdownKey
local addSegmentedSelector = S.addSegmentedSelector
local TRAIT_INFO = S.TRAIT_INFO
local getTraitMeta = S.getTraitMeta
local findStoragePreviewTemplate = S.findStoragePreviewTemplate
local renderStandPortrait = S.renderStandPortrait
local shutdownScript = S.shutdownScript
local Window = S.Window
local farmTab, dailyTab, raidTab, eventTab = S.Tabs.farm, S.Tabs.daily, S.Tabs.raid, S.Tabs.event
local storageTab, rollTab, itemsTab, priorityTab, configTab = S.Tabs.storage, S.Tabs.roll, S.Tabs.items, S.Tabs.priority, S.Tabs.config
local farmL, farmR = S.Cols.farmL, S.Cols.farmR
local dailyL, dailyR = S.Cols.dailyL, S.Cols.dailyR
local raidL, raidR = S.Cols.raidL, S.Cols.raidR
local eventL, eventR = S.Cols.eventL, S.Cols.eventR
local storageL, storageR = S.Cols.storageL, S.Cols.storageR
local rollL, rollR = S.Cols.rollL, S.Cols.rollR
local itemsL, itemsR = S.Cols.itemsL, S.Cols.itemsR
local cfgL, cfgR = S.Cols.cfgL, S.Cols.cfgR
-- ==========================================
-- TAB 1: FARM & QUEST (Left: Status, Controls, Mobs, Quests, Guide | Right: Combat, Skills, Storage)
-- ==========================================
do
    local secFarmCtrl = farmL:Section({ Title = "Farm & Quests", Icon = "crosshair", Opened = true, Box = true })
    S.homeStatusPara = secFarmCtrl:Paragraph({
        Title = "Status",
        Desc = "Ready",
    })
    local targetStatusPara = secFarmCtrl:Paragraph({
        Title = "Target",
        Desc = "Quest Mode",
    })
    UI.TargetSubLabel = makeTextProxy(function(s)
        if targetStatusPara and targetStatusPara.SetDesc then
            pcall(function() targetStatusPara:SetDesc(s) end)
        end
    end, "Quest Mode")
    secFarmCtrl:Button({
        Title = "Stop All (Emergency Stop)",
        Icon = "octagon-x",
        Color = Color3.fromHex("#EF4444"),
        Callback = function()
            Fn.stopAll()
        end,
    })

    local farmToggle = secFarmCtrl:Toggle({
        Title = "Auto Farm",
        Value = State.Enabled == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.Enabled = on
            State.CurrentTarget = nil
            if on then
                Fn.activateCombatAssists()
            else
                State.Escaping = false
                State.EscapePos = nil
                Fn.surfaceFromPot()
            end
            Fn.syncAllButtons()
        end,
    })
    UI.FarmToggle = wrapToggle(farmToggle)

    local questToggle = secFarmCtrl:Toggle({
        Title = "Quest Mode",
        Value = State.QuestMode == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.QuestMode = on
            State.CurrentTarget = nil
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })
    UI.QuestToggle = wrapToggle(questToggle)

    UI.BossToggle = wrapToggle(secFarmCtrl:Toggle({
        Title = "Auto Boss (Boss Hunter)",
        Desc = "Jotaro Over Heaven & JohnnyJoestar",
        Value = State.BossHunter == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.BossHunter = on
            State.CurrentTarget = nil
            if on then Fn.activateCombatAssists() end
            Fn.scheduleAutoSave()
            Fn.syncAllButtons()
        end,
    }))

    secFarmCtrl:Button({
        Title = "Best Quest (1-Click)",
        Icon = "zap",
        Callback = function()
            task.spawn(function() Fn.acceptBestQuestAndSelect(true) end)
        end,
    })

    -- Auto Stand Switcher (Left Column - First Page)
    local secStandSwitch = farmL:Section({ Title = "Auto Stand Switcher", Icon = "repeat", Opened = true, Box = true })
    UI.AutoStandSwitchToggle = wrapToggle(secStandSwitch:Toggle({
        Title = "Auto Switch Stand",
        Desc = "Auto-swap Stand for Farm / Raid / Event Pots",
        Value = State.AutoStandSwitch == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoStandSwitch = on
            Fn.scheduleAutoSave()
            Fn.syncAllButtons()
        end,
    }))

    local standFarmDrop, standRaidDrop, standEventDrop
    local function findOptTitle(opts, key)
        for _, o in ipairs(opts) do
            if o.Key == key then return o.Title end
        end
        return opts[1] and opts[1].Title or "Off (No Auto Switch)"
    end
    function Fn.refreshStandSwitcherDropdowns()
        local optsNormal = Fn.getStandSwitcherOptions(false)
        local optsRaid = Fn.getStandSwitcherOptions(true)
        withUiSync(function()
            if standFarmDrop then setDropdownSafe(standFarmDrop, optsNormal, findOptTitle(optsNormal, State.StandForFarm or "None")) end
            if standRaidDrop then setDropdownSafe(standRaidDrop, optsRaid, findOptTitle(optsRaid, State.StandForRaid or "None")) end
            if standEventDrop then setDropdownSafe(standEventDrop, optsNormal, findOptTitle(optsNormal, State.StandForEvent or "None")) end
        end)
    end

    local initOptsNormal = Fn.getStandSwitcherOptions(false)
    local initOptsRaid = Fn.getStandSwitcherOptions(true)
    standFarmDrop = secStandSwitch:Dropdown({
        Title = "1. Farm Stand (Normal)",
        Values = initOptsNormal,
        Value = findOptTitle(initOptsNormal, State.StandForFarm or "None"),
        Callback = function(v)
            if S.isSyncingUi then return end
            State.StandForFarm = extractDropdownKey(v) or "None"
            Fn.scheduleAutoSave()
        end,
    })
    standRaidDrop = secStandSwitch:Dropdown({
        Title = "2. Raid Stand",
        Values = initOptsRaid,
        Value = findOptTitle(initOptsRaid, State.StandForRaid or "None"),
        Callback = function(v)
            if S.isSyncingUi then return end
            State.StandForRaid = extractDropdownKey(v) or "None"
            Fn.scheduleAutoSave()
        end,
    })
    standEventDrop = secStandSwitch:Dropdown({
        Title = "3. Event / Pots Stand (Luck ★)",
        Values = initOptsNormal,
        Value = findOptTitle(initOptsNormal, State.StandForEvent or "None"),
        Callback = function(v)
            if S.isSyncingUi then return end
            State.StandForEvent = extractDropdownKey(v) or "None"
            Fn.scheduleAutoSave()
        end,
    })
    secStandSwitch:Button({
        Title = "Refresh Stand List",
        Icon = "refresh-cw",
        Callback = function()
            Fn.refreshStandSwitcherDropdowns()
        end,
    })

    -- Combat Settings Section (Right Column)
    local secCombat = farmR:Section({ Title = "Combat Settings", Icon = "shield", Opened = true, Box = true })
    local farmHeightSlider
    addSegmentedSelector(secCombat, "Stand Position", "1-click attack orientation around target", {
        { Key = "Behind", Label = "Behind" },
        { Key = "Front",  Label = "Front" },
        { Key = "Above",  Label = "Above" },
        { Key = "Under",  Label = "Under" },
    }, State.OffsetMode or "Behind", function(name)
        local wasUnder = (State.OffsetMode == "Under")
        State.OffsetMode = name
        State.HoverAnchor = nil
        local presetH = (name == "Above" and 6.0) or (name == "Under" and -6.0) or 0.0
        State.FarmHeight = presetH
        setSliderSafe(farmHeightSlider, presetH)
        if wasUnder and name ~= "Under" then Fn.surfaceFromPot() end
        Fn.scheduleAutoSave()
    end)
    secCombat:Slider({
        Title = "Distance (studs)",
        Step = 0.5,
        Value = { Min = 0, Max = 15, Default = tonumber(State.FarmDistance) or 3.2 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.FarmDistance = v
            State.HoverAnchor = nil
            Fn.scheduleAutoSave()
        end,
    })
    farmHeightSlider = secCombat:Slider({
        Title = "Height (studs)",
        Step = 0.5,
        Value = { Min = -15, Max = 20, Default = tonumber(State.FarmHeight) or 0.0 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.FarmHeight = v
            State.HoverAnchor = nil
            Fn.scheduleAutoSave()
        end,
    })
    secCombat:Toggle({
        Title = "Pull Mobs",
        Value = State.PullMobs == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.PullMobs = on
            Fn.scheduleAutoSave()
        end,
    })
    UI.EscapeToggle = wrapToggle(secCombat:Toggle({
        Title = "Safe Escape (Low HP)",
        Value = State.LowHpEscape == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.LowHpEscape = on
            if not on then State.Escaping = false end
            Fn.scheduleAutoSave()
        end,
    }))
    secCombat:Slider({
        Title = "Escape HP %",
        Step = 5,
        Value = { Min = 15, Max = 70, Default = tonumber(State.LowHpPercent) or 35 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.LowHpPercent = v
            Fn.scheduleAutoSave()
        end,
    })
    UI.LifestealCToggle = wrapToggle(secCombat:Toggle({
        Title = "Auto Lifesteal [C]",
        Value = State.AutoLifestealC == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoLifestealC = on
            Fn.scheduleAutoSave()
        end,
    }))
    secCombat:Slider({
        Title = "Lifesteal HP %",
        Step = 5,
        Value = { Min = 20, Max = 80, Default = tonumber(State.LifestealHpPercent) or 50 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.LifestealHpPercent = v
            Fn.scheduleAutoSave()
        end,
    })
    UI.SkillToggle = wrapToggle(secCombat:Toggle({
        Title = "Auto Skills",
        Value = State.UseSkills == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.UseSkills = on
            Fn.syncAllButtons()
        end,
    }))
    UI.HitboxToggle = wrapToggle(secCombat:Toggle({
        Title = "Big Hitbox",
        Value = State.HitboxEnabled == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.HitboxEnabled = on
            Fn.syncAllButtons()
            if Fn.updateMobHitboxes then Fn.updateMobHitboxes() end
        end,
    }))
    secCombat:Slider({
        Title = "Hitbox Size",
        Step = 2,
        Value = { Min = 6, Max = 60, Default = tonumber(State.HitboxSize) or 18 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.HitboxSize = v
            if State.HitboxEnabled and Fn.updateMobHitboxes then Fn.updateMobHitboxes() end
            Fn.scheduleAutoSave()
        end,
    })
    UI.NoclipToggle = wrapToggle(secCombat:Toggle({
        Title = "Noclip (While Farming)",
        Value = State.Noclip == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.Noclip = on
            if not on and Fn.restoreNoclip then Fn.restoreNoclip() end
            Fn.syncAllButtons()
        end,
    }))
    UI.FreeNoclipToggle = wrapToggle(secCombat:Toggle({
        Title = "Noclip (Always On)",
        Value = State.FreeNoclip == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.FreeNoclip = on
            if not on and Fn.restoreNoclip then Fn.restoreNoclip() end
            Fn.syncAllButtons()
        end,
    }))
    UI.CamNoclipToggle = wrapToggle(secCombat:Toggle({
        Title = "Camera Noclip",
        Value = State.CameraNoclip == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.CameraNoclip = on
            if Fn.applyCameraNoclip then Fn.applyCameraNoclip(on) end
            Fn.syncAllButtons()
        end,
    }))

    -- Multi-Select Mobs Section (Left Column)
    local secMobs = farmL:Section({ Title = "Multi-Select Mobs", Icon = "users", Opened = false, Box = true })
    local mobSummaryPara = secMobs:Paragraph({
        Title = "Selected Mob Queue",
        Desc = "All Mobs (Nearest)",
    })
    local allMobsToggle = secMobs:Toggle({
        Title = "All Mobs (Nearest)",
        Desc = "Farm any nearby enemy (ignores specific filter)",
        Value = (#Fn.getOrderedSelectedMobs() == 0 and State.SelectedMob == nil),
        Callback = function(on)
            if S.isSyncingUi then return end
            if on then
                State.QuestMode = false
                State.Enabled = true
                Fn.activateCombatAssists()
                Fn.setSelectedMob(nil)
            else
                State.Enabled = false
                State.CurrentTarget = nil
            end
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })
    local mobOptToName = {}
    local mobDropdown = secMobs:Dropdown({
        Title = "Target Mobs (Multi-Select)",
        Desc = "Select one or more mobs to rotate between",
        Values = Cfg.KNOWN_MOBS,
        Value = Fn.getOrderedSelectedMobs(),
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 260,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local newMap = {}
            local newOrder = {}
            local prevOrder = type(State.SelectedMobOrder) == "table" and State.SelectedMobOrder or {}
            local pickedSet = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local name = mobOptToName[extractDropdownKey(item)] or extractDropdownKey(item)
                if name and name ~= "" and not pickedSet[name] then
                    pickedSet[name] = true
                end
            end
            for _, name in ipairs(prevOrder) do
                if pickedSet[name] then
                    newMap[name] = true
                    table.insert(newOrder, name)
                    pickedSet[name] = nil
                end
            end
            for name in pairs(pickedSet) do
                newMap[name] = true
                table.insert(newOrder, name)
            end
            State.SelectedMobs = newMap
            State.SelectedMobOrder = newOrder
            State.SelectedMob = newOrder[1]
            State.QuestMode = false
            if #newOrder > 0 then
                State.Enabled = true
                Fn.activateCombatAssists()
            else
                State.Enabled = false
                State.CurrentTarget = nil
            end
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })
    secMobs:Button({
        Title = "Clear Mobs & Farm Nearest",
        Icon = "trash-2",
        Callback = function()
            Fn.setSelectedMob(nil)
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })

    -- Active Quests & Chara Quest Section (Left Column)
    local secQuests = farmL:Section({ Title = "Active Quests & Chara Quest", Icon = "scroll-text", Opened = false, Box = true })
    local charaStatusPara = secQuests:Paragraph({
        Title = "Chara Determination Quest",
        Desc = State.CharaStatusMsg or "Full 8-step Chara questline",
    })
    UI.CharaSubLabel = makeTextProxy(function(s)
        if charaStatusPara and charaStatusPara.SetDesc then
            pcall(function() charaStatusPara:SetDesc(string.format("%s | Step: %d | Souls: %d", s, State.CharaStep or 0, Fn.countOwnedTool("Determination Soul"))) end)
        end
    end, State.CharaStatusMsg or "Ready")
    UI.CharaQuestToggle = wrapToggle(secQuests:Toggle({
        Title = "Auto Chara Quest (Determination)",
        Desc = "Full 8-step Chara questline automation",
        Value = State.AutoCharaQuest == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoCharaQuest = on
            if on then
                State.AutoLair = false
                State.AutoDelivery = false
                State.AutoDailyQuests = false
                State.CharaLastStepAt = 0
                State.CharaStatusMsg = "Detecting Chara NPC / Step..."
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
                Fn.activateCombatAssists()
            else
                State.Enabled = false
                State.CharaKnifePending = false
                State.CharaSurviveUntil = 0
                State.CharaStatusMsg = "Stopped"
                if UI.CharaSubLabel then UI.CharaSubLabel.Text = State.CharaStatusMsg end
            end
            Fn.syncAllButtons()
        end,
    }))
    secQuests:Toggle({
        Title = "Auto Sacrifice Rokakaka (Step 6)",
        Desc = "OFF = manual Rokakaka to protect your main Stand",
        Value = State.CharaAutoSacrifice == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.CharaAutoSacrifice = on
        end,
    })
    secQuests:Button({
        Title = "Warp to Chara NPC",
        Icon = "map-pin",
        Callback = function()
            local npc = Fn.findCharaNpc and Fn.findCharaNpc()
            if npc then Fn.teleportTo(npc:GetPivot().Position, 2) end
        end,
    })
    secQuests:Button({
        Title = "Use Determination Soul",
        Icon = "flame",
        Callback = function()
            task.spawn(function() Fn.useOwnedTool("Determination Soul") end)
        end,
    })
    secQuests:Toggle({
        Title = "Auto NPC Accept / Turn-in",
        Desc = "Warp to NPC automatically when quest completes",
        Value = State.AutoQuestAccept == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoQuestAccept = on
            Fn.scheduleAutoSave()
        end,
    })

    local activeQuestsPara = secQuests:Paragraph({
        Title = "Active Quests Overview",
        Desc = "No active quests",
    })
    local selectedQuestOptTitle = nil
    local questOptToName = {}
    local questDropdown = secQuests:Dropdown({
        Title = "Select Active Quest",
        Desc = "Choose an active quest to lock/farm or turn in",
        Values = { "No Active Quests" },
        Value = "No Active Quests",
        MenuWidth = 260,
        Callback = function(val)
            if S.isSyncingUi then return end
            selectedQuestOptTitle = extractDropdownKey(val)
        end,
    })
    secQuests:Button({
        Title = "Lock & Farm Selected Quest",
        Icon = "lock",
        Callback = function()
            local qName = selectedQuestOptTitle and questOptToName[selectedQuestOptTitle]
            if not qName then return end
            Fn.setSelectedQuest(qName)
            State.QuestMode = true
            State.Enabled = true
            Fn.activateCombatAssists()
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })
    secQuests:Button({
        Title = "Turn In Selected / Ready Quest",
        Icon = "check-circle",
        Callback = function()
            local qName = selectedQuestOptTitle and questOptToName[selectedQuestOptTitle]
            if not qName then
                local data = LocalPlayer:FindFirstChild("Data")
                local quests = data and data:FindFirstChild("Quests")
                if quests then
                    for _, q in ipairs(quests:GetChildren()) do
                        if S.parseQuestInfo(q).Done then qName = q.Name; break end
                    end
                end
            end
            if not qName then return end
            Fn.setSelectedQuest(qName)
            task.spawn(function()
                local npc = Fn.findQuestGiverFor(qName)
                if npc then
                    State.TalkingToNpc = true
                    Fn.teleportTo(npc:GetPivot().Position, 2)
                    task.wait(0.3)
                    local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if prompt then Fn.triggerPrompt(prompt) end
                    task.wait(0.4)
                    Fn.closeDialogueGuiIfOpen()
                    State.TalkingToNpc = false
                elseif State.SelectedQuestNpcPos then
                    Fn.teleportTo(State.SelectedQuestNpcPos, 2)
                end
                if Fn.refreshMobList then Fn.refreshMobList() end
            end)
        end,
    })
    secQuests:Button({
        Title = "Auto Quest Selection (Unlock)",
        Icon = "unlock",
        Callback = function()
            State.QuestMode = true
            Fn.setSelectedQuest(nil)
            Fn.syncAllButtons()
            if Fn.refreshMobList then Fn.refreshMobList() end
        end,
    })

    -- Leveling Guide Section (Left Column)
    local secGuide = farmL:Section({ Title = "Leveling Guide", Icon = "compass", Opened = false, Box = true })
    local guideOptToEntry = {}
    local selectedGuideTitle = nil
    local guideValues = {}
    for _, entry in ipairs(Cfg.LEVEL_GUIDE) do
        local t = string.format("Lv.%d+ · %s", entry.Level, entry.Note)
        guideOptToEntry[t] = entry
        table.insert(guideValues, { Title = t, Desc = entry.Area })
    end
    local guideDropdown = secGuide:Dropdown({
        Title = "Select Guide Entry",
        Desc = "Pick any level bracket quest or mob",
        Values = guideValues,
        Value = guideValues[1],
        SearchBarEnabled = true,
        MenuWidth = 270,
        Callback = function(val)
            if S.isSyncingUi then return end
            selectedGuideTitle = extractDropdownKey(val)
        end,
    })
    secGuide:Button({
        Title = "Accept Guide Quest & Start",
        Icon = "play",
        Callback = function()
            local entry = (selectedGuideTitle and guideOptToEntry[selectedGuideTitle]) or Cfg.LEVEL_GUIDE[1]
            if entry then
                task.spawn(function() Fn.acceptFromEntry(entry, true) end)
            end
        end,
    })
    secGuide:Button({
        Title = "Farm Guide Mob Only",
        Icon = "swords",
        Callback = function()
            local entry = (selectedGuideTitle and guideOptToEntry[selectedGuideTitle]) or Cfg.LEVEL_GUIDE[1]
            if entry and entry.Mob then
                State.QuestMode = false
                State.Enabled = true
                Fn.activateCombatAssists()
                Fn.setSelectedMob(entry.Mob)
                Fn.syncAllButtons()
                if Fn.refreshMobList then Fn.refreshMobList() end
            end
        end,
    })

    -- Stand Skills Section (Right Column)
    local secSkills = farmR:Section({ Title = "Stand Skills", Icon = "zap", Opened = false, Box = true })
    local farmSkillTitleToId = {}
    local farmSkillIdToTitle = {}
    local farmSkillDropdown = secSkills:Dropdown({
        Title = "Enabled Stand Skills",
        Desc = "Select which Stand skills Auto Skills will cast",
        Values = { "No StandEvents Found" },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 260,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local pickedIds = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local t = extractDropdownKey(item)
                local id = farmSkillTitleToId[t]
                if id then pickedIds[id] = true end
            end
            for _, sk in ipairs(Fn.getAvailableSkills()) do
                State.EnabledSkills[sk.Id] = (pickedIds[sk.Id] == true)
            end
            State.UseSkills = (next(pickedIds) ~= nil)
            Fn.scheduleAutoSave()
            Fn.syncAllButtons()
        end,
    })

    function Fn.buildStorageSnapshot(para)
        local data = LocalPlayer:FindFirstChild("Data")
        local curStand = data and data:FindFirstChild("Stand") and tostring(data.Stand.Value) or "None"
        local curAttri = data and data:FindFirstChild("Attri") and tostring(data.Attri.Value) or "None"
        if curStand == "" then curStand = "None" end
        if curAttri == "" then curAttri = "None" end

        local multStr = getTraitMeta(curAttri)
        local lines = {
            string.format("Equipped: %s (%s) · %s [%s]", Fn.getStandDisplay(curStand), Fn.getStandRarity(curStand), curAttri, multStr)
        }
        for _, slot in ipairs(Fn.getStandStorageSlots()) do
            if slot.Index <= 6 or not slot.LockReason or slot.HasValueObj then
                local isEmpty = (slot.Stand == "None")
                local isLocked = (slot.LockReason ~= nil)
                local label = string.format("Slot %d · %s", slot.Index,
                    isLocked and ("Locked (" .. slot.LockReason .. ")")
                    or (isEmpty and "Empty" or (slot.Display .. " [" .. slot.Rarity .. "] · " .. slot.Attri)))
                table.insert(lines, label)
            end
        end
        if para and para.SetDesc then
            pcall(function() para:SetDesc(table.concat(lines, "\n")) end)
        end
    end

    -- ==========================================
    -- Quest / Guide / Daily / Delivery Helpers (preserved 100%)
    -- ==========================================
    local function findExistingQuestMatch(hintName, mobName)
        local data = LocalPlayer:FindFirstChild("Data")
        local quests = data and data:FindFirstChild("Quests")
        if not quests then return nil end
        if hintName and hintName ~= "" then
            local exact = quests:FindFirstChild(hintName)
            if exact then return exact end
        end
        if mobName and mobName ~= "" then
            for _, q in ipairs(quests:GetChildren()) do
                local info = S.parseQuestInfo(q)
                if info.Primary == mobName or (info.Targets and info.Targets[mobName]) then
                    return q
                end
            end
        end
        return nil
    end

    local function talkNpcAndSelectQuest(npc, fallbackPos, hintName, mobName, autoStart)
        local npcPos = (npc and npc:GetPivot().Position) or fallbackPos
        local existing = findExistingQuestMatch(hintName, mobName)
        if existing then
            local exInfo = S.parseQuestInfo(existing)
            if not exInfo.Done then
                State.QuestMode = true
                if autoStart then State.Enabled = true; Fn.activateCombatAssists() end
                Fn.setSelectedQuest(existing.Name, npcPos)
                Fn.syncAllButtons()
                pcall(Fn.refreshMobList)
                return existing.Name
            end
        end

        local data = LocalPlayer:FindFirstChild("Data")
        local quests = data and data:FindFirstChild("Quests")
        local before = {}
        if quests then
            for _, q in ipairs(quests:GetChildren()) do before[q.Name] = true end
        end

        if npcPos then
            State.TalkingToNpc = true
            Fn.teleportTo(npcPos, 2)
            task.wait(0.35)
            if npc then
                local prompt = npc:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then Fn.triggerPrompt(prompt) end
            end
            local pickedName
            local deadline = os.clock() + 1.2
            while os.clock() < deadline do
                if quests then
                    for _, q in ipairs(quests:GetChildren()) do
                        if not before[q.Name] then
                            local info = S.parseQuestInfo(q)
                            pickedName = q.Name
                            if info.Type == "Kill" or next(info.Targets) then break end
                        end
                    end
                    if pickedName then break end
                end
                task.wait(0.1)
            end
            Fn.closeDialogueGuiIfOpen()
            State.TalkingToNpc = false

            if not pickedName then
                local matched = findExistingQuestMatch(hintName, mobName)
                pickedName = matched and matched.Name or hintName
            end
            if pickedName then
                State.QuestMode = true
                if autoStart then State.Enabled = true; Fn.activateCombatAssists() end
                Fn.setSelectedQuest(pickedName, npcPos)
            end
        end
        Fn.syncAllButtons()
        pcall(Fn.refreshMobList)
    end

    function Fn.acceptFromEntry(entry, autoStart)
        local map = workspace:FindFirstChild("Map")
        local npcs = map and map:FindFirstChild("NPCs")
        local npc
        if npcs then
            local bestD = math.huge
            for _, n in ipairs(npcs:GetChildren()) do
                if n.Name == entry.NpcModel or (entry.NpcAttr and n:GetAttribute("QuestName") == entry.NpcAttr) then
                    local d = (n:GetPivot().Position - entry.NpcPos).Magnitude
                    if d < bestD then bestD, npc = d, n end
                end
            end
        end
        local hint = (npc and npc:GetAttribute("QuestName")) or entry.NpcAttr
        talkNpcAndSelectQuest(npc, entry.NpcPos, hint, entry.Mob, autoStart)
    end

    function Fn.acceptBestQuestAndSelect(autoStart)
        local npc, fb = Fn.findBestQuestGiver()
        if npc then
            local hint = npc:GetAttribute("QuestName")
            local mobHint = fb and fb.Mob or nil
            for _, g in ipairs(Cfg.LEVEL_GUIDE) do
                if hint and g.NpcAttr == hint then mobHint = g.Mob; break end
            end
            talkNpcAndSelectQuest(npc, npc:GetPivot().Position, hint, mobHint, autoStart)
        elseif fb then
            Fn.acceptFromEntry(fb, autoStart)
        end
    end

    -- ==========================================
    -- Guide Book Daily Quests System
    -- ==========================================
    local cachedGuideBookCfg = nil
    function Fn.getGuideBookConfig()
        if cachedGuideBookCfg then return cachedGuideBookCfg end
        local ok, mod = pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local cfgMod = mods and mods:FindFirstChild("GuideBookConfig")
            return cfgMod and require(cfgMod) or nil
        end)
        if ok and type(mod) == "table" and type(mod.Quests) == "table" then
            cachedGuideBookCfg = mod
        end
        return cachedGuideBookCfg
    end

    function Fn.syncGuideBook()
        local ok, res = pcall(function()
            local evs = ReplicatedStorage:FindFirstChild("Events")
            local gb = evs and evs:FindFirstChild("GuideBook")
            if gb and gb:IsA("RemoteFunction") then
                return gb:InvokeServer("Get")
            end
        end)
        if ok and type(res) == "table" then
            State.GuideBookState = res
            State.GuideBookLastSync = os.clock()
        end
        return State.GuideBookState
    end

    local lastGbCollectAt = 0
    function Fn.collectGuideBookAll()
        local now = os.clock()
        if (now - lastGbCollectAt) < 1.2 then return false end
        lastGbCollectAt = now
        local evs = ReplicatedStorage:FindFirstChild("Events")
        local gb = evs and evs:FindFirstChild("GuideBook")
        if not (gb and gb:IsA("RemoteFunction")) then return false end

        local ok, res = pcall(function()
            return gb:InvokeServer("CollectAll")
        end)
        if ok and type(res) == "table" and type(res.State) == "table" then
            State.GuideBookState = res.State
            State.GuideBookLastSync = os.clock()
        else
            Fn.syncGuideBook()
        end

        local cfg = Fn.getGuideBookConfig()
        local stAll = State.GuideBookState
        if cfg and type(stAll) == "table" and type(stAll.Quests) == "table" then
            for _, q in ipairs(cfg.Quests) do
                local st = stAll.Quests[q.Id]
                local step = st and tonumber(st.Step) or 1
                local goal = st and tonumber(st.Goal) or (q.First and q.First[1] or 1)
                local cnt  = st and tonumber(st.Count) or 0
                local steps = tonumber(q.Steps) or 3
                if step <= steps and cnt >= goal then
                    local ok1, res1 = pcall(function() return gb:InvokeServer("Collect", q.Id) end)
                    if ok1 and type(res1) == "table" and type(res1.State) == "table" then
                        State.GuideBookState = res1.State
                        State.GuideBookLastSync = os.clock()
                        stAll = res1.State
                    end
                    task.wait(0.12)
                end
            end
        end
        return ok
    end

    function Fn.collectGuideBookOne(id)
        local ok, res = pcall(function()
            local evs = ReplicatedStorage:FindFirstChild("Events")
            local gb = evs and evs:FindFirstChild("GuideBook")
            if gb and gb:IsA("RemoteFunction") then
                return gb:InvokeServer("Collect", id)
            end
        end)
        if ok and type(res) == "table" and type(res.State) == "table" then
            State.GuideBookState = res.State
        else
            Fn.syncGuideBook()
        end
        return ok
    end

    function Fn.isGuideQuestDoable(id)
        if type(id) ~= "string" then return false end
        if string.sub(id, 1, 5) == "Kill:" then return true end
        if id == "Lair" or id == "Lair:100" or id == "Lair:200" then
            return not Cfg.LAIR_LOCKED
        end
        if id == "Daily" or id == "Summon" or id == "Pickup" or id == "Quest" or id == "Level" then
            return true
        end
        return false
    end

    function Fn.doGuideBookQuest(id, viaDailyAuto)
        if type(id) ~= "string" then return false end
        if Cfg.LAIR_LOCKED and (id == "Lair" or id == "Lair:100" or id == "Lair:200") then
            return false
        end
        if string.sub(id, 1, 5) == "Kill:" then
            local mobName = string.sub(id, 6)
            if viaDailyAuto then
                State.DailySingleMob = mobName
                State.DailyDriveMode = "Farm"
                Fn.activateCombatAssists()
            else
                State.DailyDriveMode = nil
                State.AutoLair = false
                State.AutoCollectItems = false
                State.QuestMode = false
                State.Enabled = true
                Fn.activateCombatAssists()
                Fn.setSelectedMob(mobName)
                Fn.syncAllButtons()
            end
            return true
        elseif id == "Pickup" then
            if viaDailyAuto then
                State.DailyDriveMode = "Pickup"
            else
                State.DailyDriveMode = nil
                State.AutoLair = false
                State.Enabled = false
                State.AutoCollectItems = true
                Fn.syncAllButtons()
            end
            return true
        elseif id == "Quest" or id == "Level" then
            if viaDailyAuto then
                State.AutoQuestAccept = true
                State.DailyDriveMode = "Quest"
                Fn.activateCombatAssists()
            else
                State.DailyDriveMode = nil
                State.AutoLair = false
                State.AutoCollectItems = false
                State.QuestMode = true
                State.AutoQuestAccept = true
                State.Enabled = true
                Fn.activateCombatAssists()
                Fn.syncAllButtons()
            end
            return true
        elseif id == "Lair" or id == "Lair:100" or id == "Lair:200" then
            local myLvl = Fn.getMyLevel()
            if myLvl >= 200 then
                State.DailyLairOverrideId = "lvl200"
            elseif myLvl >= 100 then
                if id == "Lair:200" then return false end
                State.DailyLairOverrideId = "lvl100"
            else
                if id == "Lair:100" or id == "Lair:200" then return false end
                if myLvl < 15 then return false end
                State.DailyLairOverrideId = "Lvl15"
            end
            if viaDailyAuto then
                State.DailyDriveMode = "Lair"
                Fn.activateCombatAssists()
            else
                State.DailyDriveMode = nil
                State.Enabled = false
                State.AutoCollectItems = false
                State.AutoLair = true
                Fn.activateCombatAssists()
                Fn.syncAllButtons()
            end
            return true
        elseif id == "Daily" then
            if Fn.claimDailyLogin then Fn.claimDailyLogin() end
            return true
        elseif id == "Summon" then
            local char = LocalPlayer.Character
            local evs = char and char:FindFirstChild("StandEvents")
            local sm = evs and evs:FindFirstChild("Summon")
            if sm and sm:IsA("RemoteEvent") then
                pcall(function() sm:FireServer() end)
            else
                Fn.ensureStandSummoned(char)
            end
            return true
        end
        return false
    end

    local skippedDailyIds = {}
    local dailyTryCount = {}
    function Fn.stepAutoDailyQuest()
        local now = os.clock()
        if (now - (State.GuideBookLastStepAt or 0)) < 1.5 then return end
        State.GuideBookLastStepAt = now

        local cfg = Fn.getGuideBookConfig()
        if not cfg then return end
        local gb = State.GuideBookState
        if not gb or (now - (State.GuideBookLastSync or 0)) > 4.0 then
            gb = Fn.syncGuideBook()
        end
        if type(gb) ~= "table" or type(gb.Quests) ~= "table" then return end

        local function scanQuests(stateTbl)
            local ready = 0
            local instantId, pickupReady, questId = nil, false, nil
            local hasLair, hasLair100, hasLair200 = false, false, false
            local killSet = {}
            local killCount = 0
            local myLvl = Fn.getMyLevel()
            for _, q in ipairs(cfg.Quests) do
                local st = stateTbl.Quests[q.Id]
                local step = st and tonumber(st.Step) or 1
                local goal = st and tonumber(st.Goal) or (q.First and q.First[1] or 1)
                local cnt  = st and tonumber(st.Count) or 0
                local steps = tonumber(q.Steps) or 3
                if step <= steps then
                    if cnt >= goal then
                        ready += 1
                    elseif not skippedDailyIds[q.Id] and Fn.isGuideQuestDoable(q.Id) then
                        if string.sub(q.Id, 1, 5) == "Kill:" then
                            local mobName = string.sub(q.Id, 6)
                            local meta = Fn.getMobMeta(mobName)
                            local reqLvl = meta and meta.Level or 0
                            if mobName == "Sewer Vampire" then reqLvl = math.max(reqLvl, 65) end
                            if myLvl >= reqLvl then
                                killSet[mobName] = true
                                killCount += 1
                            end
                        elseif q.Id == "Daily" or q.Id == "Summon" then
                            if not instantId then instantId = q.Id end
                        elseif q.Id == "Pickup" then
                            if Fn.scanMapItems and #Fn.scanMapItems() > 0 then pickupReady = true end
                        elseif q.Id == "Quest" or q.Id == "Level" then
                            if not questId then questId = q.Id end
                        elseif q.Id == "Lair" and myLvl >= 15 then
                            hasLair = true
                        elseif q.Id == "Lair:100" and myLvl >= 100 then
                            hasLair100 = true
                        elseif q.Id == "Lair:200" and myLvl >= 200 then
                            hasLair200 = true
                        end
                    end
                end
            end
            local nextId = nil
            if instantId then
                nextId = instantId
            elseif pickupReady then
                nextId = "Pickup"
            elseif killCount > 0 then
                nextId = "MultiKill"
            elseif questId then
                nextId = questId
            elseif hasLair200 or ((hasLair100 or hasLair) and myLvl >= 200) then
                nextId = "Lair:200"
            elseif hasLair100 or (hasLair and myLvl >= 100) then
                nextId = "Lair:100"
            elseif hasLair then
                nextId = "Lair"
            end
            return ready, nextId, killSet, killCount
        end

        local readyCount, nextDoableId, killSet, killCount = scanQuests(gb)
        if readyCount > 0 then
            Fn.collectGuideBookAll()
            if UI.DailyPage and UI.DailyPage.Visible and Fn.refreshDailyList then
                Fn.refreshDailyList()
            end
            gb = State.GuideBookState
            if type(gb) == "table" and type(gb.Quests) == "table" then
                readyCount, nextDoableId, killSet, killCount = scanQuests(gb)
            end
        end

        if nextDoableId == "MultiKill" and killCount > 0 then
            State.DailyKillMobSet = killSet
            State.DailySingleMob = nil
            State.DailyLairOverrideId = nil
            if State.CurrentTarget and not killSet[State.CurrentTarget.Name] then
                State.CurrentTarget = nil
            end
            if State.ActiveDailyQuestId ~= "MultiKill" or State.DailyDriveMode ~= "Farm" then
                State.ActiveDailyQuestId = "MultiKill"
                State.DailyDriveMode = "Farm"
                Fn.activateCombatAssists()
            end
            return
        else
            State.DailyKillMobSet = nil
        end

        if nextDoableId then
            if nextDoableId ~= "Lair" and nextDoableId ~= "Lair:100" and nextDoableId ~= "Lair:200" then
                State.DailyLairOverrideId = nil
            end
            if nextDoableId == "Daily" or nextDoableId == "Summon" then
                dailyTryCount[nextDoableId] = (dailyTryCount[nextDoableId] or 0) + 1
                if dailyTryCount[nextDoableId] > 3 then
                    skippedDailyIds[nextDoableId] = true
                    State.ActiveDailyQuestId = nil
                    return
                end
                Fn.doGuideBookQuest(nextDoableId, true)
                return
            end

            local needApply = (State.ActiveDailyQuestId ~= nextDoableId)
            if not needApply then
                if string.sub(nextDoableId, 1, 5) == "Kill:" then
                    local mobName = string.sub(nextDoableId, 6)
                    if State.DailyDriveMode ~= "Farm" or State.DailySingleMob ~= mobName then needApply = true end
                elseif nextDoableId == "Pickup" then
                    if State.DailyDriveMode ~= "Pickup" then needApply = true end
                elseif nextDoableId == "Quest" or nextDoableId == "Level" then
                    if State.DailyDriveMode ~= "Quest" or not State.AutoQuestAccept then needApply = true end
                elseif nextDoableId == "Lair" or nextDoableId == "Lair:100" or nextDoableId == "Lair:200" then
                    local wantOverride = (nextDoableId == "Lair:200" and "lvl200")
                        or (nextDoableId == "Lair:100" and "lvl100") or "Lvl15"
                    if State.DailyDriveMode ~= "Lair" or State.DailyLairOverrideId ~= wantOverride then needApply = true end
                end
            end
            if needApply then
                State.ActiveDailyQuestId = nextDoableId
                Fn.doGuideBookQuest(nextDoableId, true)
            end
        else
            State.ActiveDailyQuestId = nil
            State.DailyLairOverrideId = nil
            State.DailyKillMobSet = nil
            State.DailySingleMob = nil
            State.DailyDriveMode = nil
            State.AutoDailyQuests = false
            Fn.syncAllButtons()
            UI.StatusBar.Text = "All doable Daily Quests complete!"
        end
    end

    -- Delivery Quest Lv.475 (Mr. Knoon — 3 purple-marked recipients + turn-in)
    local function getDeliveryQuestObj()
        local data = LocalPlayer:FindFirstChild("Data")
        local quests = data and data:FindFirstChild("Quests")
        if not quests then return nil end
        for _, q in ipairs(quests:GetChildren()) do
            local qType = q:FindFirstChild("Type")
            local tStr = qType and string.lower(tostring(qType.Value)) or ""
            local nStr = string.lower(q.Name)
            local desObj = q:FindFirstChild("Des") or q:FindFirstChild("Title") or q:FindFirstChild("Enemy")
            local dStr = desObj and string.lower(tostring(desObj.Value)) or ""
            if tStr == "delivery"
                or string.find(nStr, "knoon", 1, true)
                or string.find(nStr, "deliver", 1, true)
                or string.find(nStr, "parcel", 1, true)
                or string.find(nStr, "hotdelivery", 1, true)
                or string.find(dStr, "deliver", 1, true)
                or string.find(dStr, "parcel", 1, true)
                or string.find(dStr, "knoon", 1, true) then
                return q
            end
        end
        return nil
    end

    local function isPurpleMarkerColor(c)
        if typeof(c) ~= "Color3" then return false end
        local r, g, b = c.R, c.G, c.B
        return b >= 0.45 and r >= 0.30 and (b - g) >= 0.14 and (r + b) > (g * 2.15)
    end

    local function hasPurpleColorSequence(seq)
        if typeof(seq) ~= "ColorSequence" then return false end
        for _, kp in ipairs(seq.Keypoints) do
            if isPurpleMarkerColor(kp.Value) then
                return true
            end
        end
        return false
    end

    local function isOwnScriptVisual(inst)
        local n = inst and inst.Name or ""
        return string.sub(n, 1, 3) == "SR_"
    end

    local function resolveNpcOrWorldTarget(inst)
        if not inst then return nil, nil end
        local cur = inst
        if cur:IsA("Attachment") then cur = cur.Parent end
        local char = LocalPlayer.Character
        if char and cur:IsDescendantOf(char) then return nil, nil end

        local map = workspace:FindFirstChild("Map")
        local npcs = map and map:FindFirstChild("NPCs")
        if npcs then
            local probe = cur
            while probe and probe ~= workspace do
                if probe.Parent == npcs then
                    if probe.Name == "Mr. Knoon" then return nil, nil end
                    return probe, npcs
                end
                probe = probe.Parent
            end
        end

        local probe = cur
        while probe and probe ~= workspace and not probe:IsA("Model") do
            probe = probe.Parent
        end
        if probe and probe ~= workspace and probe:IsA("Model") then
            if probe.Name == "Mr. Knoon" then return nil, nil end
            if Players:GetPlayerFromCharacter(probe) then return nil, nil end
            return probe, probe.Parent
        end
        if cur:IsA("BasePart") then
            return cur, cur.Parent
        end
        return nil, nil
    end

    local function findPromptNearOrIn(rootObj, pos)
        local bestPr, bestRank = nil, -1
        local function scorePrompt(pr)
            if not (pr and pr:IsA("ProximityPrompt") and pr.Enabled ~= false) then return -1 end
            local p = pr.Parent
            if p and p.Name == "Mr. Knoon" then return -1 end
            local txt = string.lower((pr.ActionText or "") .. " " .. (pr.ObjectText or "") .. " " .. (p and p.Name or ""))
            if string.find(txt, "deliver", 1, true) or string.find(txt, "parcel", 1, true)
                or string.find(txt, "package", 1, true) or string.find(txt, "give", 1, true)
                or string.find(txt, "hand", 1, true) or string.find(txt, "drop", 1, true) then
                return 3
            end
            return 1
        end
        if rootObj then
            for _, d in ipairs(rootObj:GetDescendants()) do
                if d:IsA("ProximityPrompt") then
                    local sc = scorePrompt(d)
                    if sc > bestRank then bestRank, bestPr = sc, d end
                end
            end
        end
        if not bestPr and pos then
            local map = workspace:FindFirstChild("Map")
            local npcs = map and map:FindFirstChild("NPCs")
            if npcs then
                for _, d in ipairs(npcs:GetDescendants()) do
                    if d:IsA("ProximityPrompt") and d.Enabled ~= false then
                        local p = d.Parent
                        local pPos = p and (p:IsA("BasePart") and p.Position or (p:IsA("Model") and p:GetPivot().Position))
                        if pPos and (pPos - pos).Magnitude <= 12 then
                            local sc = scorePrompt(d)
                            if sc > bestRank then bestRank, bestPr = sc, d end
                        end
                    end
                end
            end
        end
        return bestPr
    end

    local deliveryCooldowns = {}
    local function findDeliveryTargets(qFolder)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local myPos = hrp and hrp.Position or Vector3.new(0, 0, 0)
        local now = os.clock()
        local map = workspace:FindFirstChild("Map")
        local npcs = map and map:FindFirstChild("NPCs")

        local candidates = {}
        local seenKeys = {}
        local function addCandidate(targetObj, pos, prompt, score, tag)
            if not pos then return end
            -- Stay strictly inside Main map bounds so it never flies into void/raids
            local knoonCenter = Vector3.new(-515, 66, -157)
            if (pos - knoonCenter).Magnitude > 1800 or pos.Y < 20 or pos.Y > 300 then return end
            if targetObj and targetObj.Name == "Mr. Knoon" then return end
            if char and targetObj and targetObj:IsDescendantOf(char) then return end
            local pr = prompt or findPromptNearOrIn(targetObj, pos)
            local key = targetObj and (targetObj:GetFullName()) or string.format("%.0f_%.0f_%.0f", pos.X, pos.Y, pos.Z)
            if seenKeys[key] then
                local ex = candidates[seenKeys[key]]
                if score > ex.Score then
                    ex.Score = score
                    ex.Prompt = ex.Prompt or pr
                    ex.Tag = tag or ex.Tag
                end
                return
            end
            local dist = (pos - myPos).Magnitude
            local cdUntil = deliveryCooldowns[key] or 0
            local cdPen = (now < cdUntil) and -100 or 0
            table.insert(candidates, {
                Key = key,
                Obj = targetObj,
                Pos = pos,
                Prompt = pr,
                Dist = dist,
                Score = score + cdPen,
                Tag = tag or "Marker",
            })
            seenKeys[key] = #candidates
        end

        -- 1) Explicit Values inside Quest Folder (Vector3Value, CFrameValue, ObjectValue, ExtraData1 NPC names)
        if qFolder then
            for _, ch in ipairs(qFolder:GetDescendants()) do
                if ch:IsA("Vector3Value") and ch.Value.Magnitude > 1 then
                    addCandidate(nil, ch.Value, nil, 90, "QuestVec3")
                elseif ch:IsA("CFrameValue") and ch.Value.Position.Magnitude > 1 then
                    addCandidate(nil, ch.Value.Position, nil, 90, "QuestCF")
                elseif ch:IsA("ObjectValue") and ch.Value and ch.Value:IsDescendantOf(workspace) then
                    local obj = ch.Value
                    local p = obj:IsA("BasePart") and obj.Position or obj:GetPivot().Position
                    addCandidate(obj, p, obj:FindFirstChildWhichIsA("ProximityPrompt", true), 95, "QuestObj")
                elseif ch:IsA("StringValue") and (ch.Name == "ExtraData1" or ch.Name == "Target" or ch.Name == "Targets") and ch.Value ~= "" then
                    local raw = string.gsub(ch.Value, "^Targets:", "")
                    if npcs then
                        for token in string.gmatch(raw, "[^|,;]+") do
                            local trimmed = string.gsub(token, "^%s*(.-)%s*$", "%1")
                            if trimmed ~= "" and trimmed ~= "Mr. Knoon" then
                                local npc = npcs:FindFirstChild(trimmed)
                                if npc then
                                    addCandidate(npc, npc:GetPivot().Position, npc:FindFirstChildWhichIsA("ProximityPrompt", true), 92, "ExtraData1")
                                end
                            end
                        end
                    end
                end
            end
        end

        -- 2) PlayerGui Adorned BillboardGuis (purple / delivery icon / parcel markers attached to workspace NPCs/parts)
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, gui in ipairs(pg:GetDescendants()) do
                if (gui:IsA("BillboardGui") or gui:IsA("SurfaceGui")) and gui.Enabled ~= false and not isOwnScriptVisual(gui) then
                    local ad = gui.Adornee
                    if ad and ad:IsDescendantOf(workspace) then
                        local isDeliveryGui = false
                        for _, sub in ipairs(gui:GetDescendants()) do
                            if sub:IsA("GuiObject") and sub.Visible ~= false then
                                if isPurpleMarkerColor(sub.BackgroundColor3) then isDeliveryGui = true; break end
                                if (sub:IsA("ImageLabel") or sub:IsA("ImageButton")) and (isPurpleMarkerColor(sub.ImageColor3) or string.find(tostring(sub.Image), "113146341926613", 1, true)) then
                                    isDeliveryGui = true; break
                                end
                                if (sub:IsA("TextLabel") or sub:IsA("TextButton")) and (isPurpleMarkerColor(sub.TextColor3) or string.find(string.lower(sub.Text or ""), "deliver", 1, true) or string.find(string.lower(sub.Text or ""), "parcel", 1, true)) then
                                    isDeliveryGui = true; break
                                end
                            elseif sub:IsA("UIStroke") and isPurpleMarkerColor(sub.Color) then
                                isDeliveryGui = true; break
                            elseif sub:IsA("UIGradient") and hasPurpleColorSequence(sub.Color) then
                                isDeliveryGui = true; break
                            end
                        end
                        if isDeliveryGui then
                            local targetObj = resolveNpcOrWorldTarget(ad) or ad
                            local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                            addCandidate(targetObj, p, nil, 88, "PurpleGuiAdorn")
                        end
                    end
                end
            end
        end

        -- 3) Purple Highlight / SelectionBox / BillboardGui / Beam / ParticleEmitter / Light / Neon Marker in Workspace (esp. Map.NPCs & VfxFolder)
        local scanRoots = {}
        if npcs then table.insert(scanRoots, npcs) end
        if VfxFolder and VfxFolder ~= workspace then table.insert(scanRoots, VfxFolder) end
        if map then
            for _, ch in ipairs(map:GetChildren()) do
                if ch ~= npcs and ch.Name ~= "BaseMap" then
                    local low = string.lower(ch.Name)
                    if string.find(low, "deliver", 1, true) or string.find(low, "parcel", 1, true) or string.find(low, "quest", 1, true) or string.find(low, "marker", 1, true) or string.find(low, "drop", 1, true) then
                        table.insert(scanRoots, ch)
                    end
                end
            end
        end
        table.insert(scanRoots, workspace)

        local scannedSet = {}
        for idx, root in ipairs(scanRoots) do
            -- For full workspace fallback (last element), avoid re-checking Map.BaseMap giant static geometry unless it's a Highlight/BillboardGui/Beam/ProximityPrompt
            local isFullWs = (idx == #scanRoots)
            for _, d in ipairs(root:GetDescendants()) do
                if not scannedSet[d] and not isOwnScriptVisual(d) then
                    scannedSet[d] = true
                    if char and d:IsDescendantOf(char) then
                        -- skip player character
                    elseif d:IsA("Highlight") and d.Enabled ~= false then
                        if isPurpleMarkerColor(d.FillColor) or isPurpleMarkerColor(d.OutlineColor) then
                            local targetObj = resolveNpcOrWorldTarget(d.Adornee or d.Parent)
                            if targetObj then
                                local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                addCandidate(targetObj, p, nil, 85, "PurpleHighlight")
                            end
                        end
                    elseif d:IsA("SelectionBox") and d.Visible ~= false then
                        if isPurpleMarkerColor(d.Color3) or isPurpleMarkerColor(d.SurfaceColor3) then
                            local targetObj = resolveNpcOrWorldTarget(d.Adornee or d.Parent)
                            if targetObj then
                                local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                addCandidate(targetObj, p, nil, 83, "PurpleSelBox")
                            end
                        end
                    elseif (d:IsA("BillboardGui") or d:IsA("SurfaceGui")) and d.Enabled ~= false then
                        local hitPurple, isDeliverHere = false, false
                        for _, sub in ipairs(d:GetDescendants()) do
                            if sub:IsA("GuiObject") and sub.Visible ~= false then
                                local lowTxt = (sub:IsA("TextLabel") or sub:IsA("TextButton")) and string.lower(sub.Text or "") or ""
                                if string.find(lowTxt, "deliver here", 1, true) then
                                    hitPurple = true; isDeliverHere = true; break
                                elseif isPurpleMarkerColor(sub.BackgroundColor3)
                                    or ((sub:IsA("ImageLabel") or sub:IsA("ImageButton")) and (isPurpleMarkerColor(sub.ImageColor3) or string.find(tostring(sub.Image), "113146341926613", 1, true)))
                                    or ((sub:IsA("TextLabel") or sub:IsA("TextButton")) and (isPurpleMarkerColor(sub.TextColor3) or string.find(lowTxt, "deliver", 1, true) or string.find(lowTxt, "parcel", 1, true))) then
                                    hitPurple = true; break
                                end
                            elseif sub:IsA("UIStroke") and isPurpleMarkerColor(sub.Color) then
                                hitPurple = true; break
                            elseif sub:IsA("UIGradient") and hasPurpleColorSequence(sub.Color) then
                                hitPurple = true; break
                            end
                        end
                        if hitPurple then
                            local targetObj = resolveNpcOrWorldTarget(d.Adornee or d.Parent)
                            if targetObj then
                                local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                addCandidate(targetObj, p, nil, isDeliverHere and 105 or 84, isDeliverHere and "DeliverHere" or "PurpleBillboard")
                            end
                        end
                    elseif d:IsA("Beam") and d.Enabled ~= false and hasPurpleColorSequence(d.Color) then
                        for _, att in ipairs({ d.Attachment1, d.Attachment0 }) do
                            if att and att.Parent and not (char and att:IsDescendantOf(char)) then
                                local targetObj = resolveNpcOrWorldTarget(att.Parent)
                                if targetObj then
                                    local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                    addCandidate(targetObj, p, nil, 80, "PurpleBeam")
                                end
                            end
                        end
                    elseif d:IsA("ProximityPrompt") and d.Enabled ~= false then
                        local txt = string.lower((d.ActionText or "") .. " " .. (d.ObjectText or "") .. " " .. (d.Parent and d.Parent.Name or ""))
                        if string.find(txt, "deliver", 1, true) or string.find(txt, "parcel", 1, true)
                            or string.find(txt, "package", 1, true) or string.find(txt, "drop", 1, true) then
                            local targetObj = resolveNpcOrWorldTarget(d.Parent) or d.Parent
                            local p = targetObj and (targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position)
                            addCandidate(targetObj, p, d, 86, "DeliverPrompt")
                        end
                    elseif not isFullWs then
                        if ((d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight")) and d.Enabled ~= false and isPurpleMarkerColor(d.Color))
                            or (d:IsA("ParticleEmitter") and d.Enabled ~= false and hasPurpleColorSequence(d.Color)) then
                            local targetObj = resolveNpcOrWorldTarget(d.Parent)
                            if targetObj then
                                local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                addCandidate(targetObj, p, nil, 76, "PurpleEffect")
                            end
                        elseif d:IsA("BasePart") and isPurpleMarkerColor(d.Color) then
                            local lowN = string.lower(d.Name)
                            if d.Material == Enum.Material.Neon or string.find(lowN, "deliver", 1, true)
                                or string.find(lowN, "parcel", 1, true) or string.find(lowN, "marker", 1, true)
                                or string.find(lowN, "drop", 1, true) or string.find(lowN, "ring", 1, true) then
                                local targetObj = resolveNpcOrWorldTarget(d) or d
                                local p = targetObj:IsA("BasePart") and targetObj.Position or targetObj:GetPivot().Position
                                addCandidate(targetObj, p, nil, 74, "PurplePart")
                            end
                        end
                    end
                end
            end
        end

        table.sort(candidates, function(a, b)
            if a.Score ~= b.Score then return a.Score > b.Score end
            return a.Dist < b.Dist
        end)
        local deliverHereOnly = {}
        for _, c in ipairs(candidates) do
            if c.Tag == "DeliverHere" then table.insert(deliverHereOnly, c) end
        end
        if #deliverHereOnly > 0 then return deliverHereOnly end
        return candidates
    end

    local function autoAdvanceDeliveryDialogue(maxWait)
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        local dg = pg and pg:FindFirstChild("DialogueGui")
        if not dg then return false end
        local waitDeadline = os.clock() + (maxWait or 0.45)
        while not dg.Enabled and os.clock() < waitDeadline do
            task.wait(0.05)
        end
        if not dg.Enabled then return false end

        local acted = false
        for step = 1, 5 do
            if not dg.Enabled then break end
            -- Skip typewriter if clickable Box exists
            local box = dg:FindFirstChild("Box", true)
            if box and (box:IsA("GuiButton")) then
                Fn.clickGuiButton(box)
                task.wait(0.06)
            end
            local bestBtn, bestPriority = nil, -1
            for _, d in ipairs(dg:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible and d.Name ~= "Close" then
                    local txt = string.lower(d.Text or (d:FindFirstChildOfClass("TextLabel") and d:FindFirstChildOfClass("TextLabel").Text) or d.Name)
                    if not (string.find(txt, "cancel", 1, true) or string.find(txt, "nevermind", 1, true)
                        or string.find(txt, "leave", 1, true) or string.find(txt, "close", 1, true) or txt == "no") then
                        local prio = 1
                        if string.find(txt, "deliver", 1, true) or string.find(txt, "parcel", 1, true)
                            or string.find(txt, "accept", 1, true) or string.find(txt, "continue", 1, true)
                            or string.find(txt, "yes", 1, true) or string.find(txt, "give", 1, true)
                            or string.find(txt, "sure", 1, true) or string.find(txt, "confirm", 1, true) then
                            prio = 3
                        end
                        if prio > bestPriority then
                            bestPriority, bestBtn = prio, d
                        end
                    end
                end
            end
            if bestBtn then
                Fn.clickGuiButton(bestBtn)
                acted = true
                task.wait(0.18)
            else
                -- Fallback key '1' for DialogueClient choice #1 / Continue
                pcall(function()
                    local vim = game:GetService("VirtualInputManager")
                    vim:SendKeyEvent(true, Enum.KeyCode.One, false, game)
                    task.wait(0.03)
                    vim:SendKeyEvent(false, Enum.KeyCode.One, false, game)
                end)
                task.wait(0.15)
                break
            end
        end
        Fn.closeDialogueGuiIfOpen()
        return acted
    end

    function Fn.stepAutoDelivery()
        local now = os.clock()
        if now < (State.DeliveryNextAt or 0) then return end
        State.DeliveryNextAt = now + 0.6

        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum or hum.Health <= 0 then return end

        local function equipParcelTool()
            local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
            if bp then
                for _, t in ipairs(bp:GetChildren()) do
                    if t:IsA("Tool") then
                        local low = string.lower(t.Name)
                        if string.find(low, "parcel", 1, true) or string.find(low, "package", 1, true)
                            or string.find(low, "deliver", 1, true) or string.find(low, "box", 1, true)
                            or string.find(low, "cursed", 1, true) or string.find(low, "mail", 1, true) then
                            pcall(function() hum:EquipTool(t) end)
                            return t
                        end
                    end
                end
            end
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") then
                    local low = string.lower(t.Name)
                    if string.find(low, "parcel", 1, true) or string.find(low, "package", 1, true)
                        or string.find(low, "deliver", 1, true) or string.find(low, "box", 1, true)
                        or string.find(low, "cursed", 1, true) or string.find(low, "mail", 1, true) then
                        return t
                    end
                end
            end
            return nil
        end

        local parcelTool = equipParcelTool()
        local qFolder = getDeliveryQuestObj()
        local comp = qFolder and qFolder:FindFirstChild("Completed")
        local killsObj = qFolder and qFolder:FindFirstChild("Kills")
        local maxKillsObj = qFolder and qFolder:FindFirstChild("MaxKills")
        local killsNow = killsObj and tonumber(killsObj.Value) or 0
        local maxKills = maxKillsObj and tonumber(maxKillsObj.Value) or 3
        local isDone = (comp and comp.Value == true) or (qFolder and maxKills > 0 and killsNow >= maxKills)

        local function flyToDeliveryPos(destPos)
            local c = LocalPlayer.Character
            local h = c and c:FindFirstChild("HumanoidRootPart")
            if not h or not destPos then return end
            local flySpeed = 240
            local cruiseY = math.clamp(math.max(h.Position.Y, destPos.Y) + 18, 40, 260)
            local function stepMove(targetPos)
                local timeoutAt = os.clock() + 12
                while State.Alive and State.AutoDelivery and c.Parent and h.Parent and os.clock() < timeoutAt do
                    local dt = RunService.Heartbeat:Wait()
                    local cur = h.Position
                    local delta = targetPos - cur
                    local dist = delta.Magnitude
                    if dist <= 3.5 then
                        h.CFrame = CFrame.new(targetPos)
                        h.AssemblyLinearVelocity = Vector3.zero
                        break
                    end
                    for _, p in ipairs(c:GetChildren()) do
                        if p:IsA("BasePart") then p.CanCollide = false end
                    end
                    local step = math.min(dist, flySpeed * math.clamp(dt, 0.01, 0.05))
                    -- Keep character upright (no nose-down pitch that causes physics flings on landing)
                    h.CFrame = CFrame.new(cur + delta.Unit * step)
                    h.AssemblyLinearVelocity = Vector3.zero
                    h.AssemblyAngularVelocity = Vector3.zero
                end
            end
            if (Vector2.new(destPos.X - h.Position.X, destPos.Z - h.Position.Z)).Magnitude > 18 then
                stepMove(Vector3.new(h.Position.X, cruiseY, h.Position.Z))
                stepMove(Vector3.new(destPos.X, cruiseY, destPos.Z))
            end
            stepMove(destPos + Vector3.new(0, 2.5, 0))
        end

        if qFolder and not isDone then
            local targets = findDeliveryTargets(qFolder)
            local chosen = targets[1]
            if chosen and chosen.Pos then
                local killsAfter = killsNow
                State.TalkingToNpc = true
                pcall(function()
                    parcelTool = equipParcelTool() or parcelTool
                    UI.StatusBar.Text = string.format("Delivery (%d/%d): Flying to %s...", killsNow, maxKills, chosen.Obj and chosen.Obj.Name or chosen.Tag)
                    flyToDeliveryPos(chosen.Pos)
                    -- Stand close to the purple DELIVER HERE marker upright (no dialogue needed)
                    local waitUntil = os.clock() + 0.55
                    while State.Alive and State.AutoDelivery and os.clock() < waitUntil do
                        killsAfter = killsObj and tonumber(killsObj.Value) or killsNow
                        if killsAfter > killsNow then break end
                        hrp.CFrame = CFrame.new(chosen.Pos + Vector3.new(0, 2.5, 0))
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.AssemblyAngularVelocity = Vector3.zero
                        if chosen.Obj then
                            local touchPart = chosen.Obj:IsA("BasePart") and chosen.Obj or chosen.Obj:FindFirstChildWhichIsA("BasePart", true)
                            if touchPart and firetouchinterest and chosen.Obj:FindFirstChildWhichIsA("TouchTransmitter", true) then
                                pcall(firetouchinterest, hrp, touchPart, 0)
                                pcall(firetouchinterest, hrp, touchPart, 1)
                            end
                        end
                        RunService.Heartbeat:Wait()
                    end
                    killsAfter = killsObj and tonumber(killsObj.Value) or killsNow
                end)
                State.TalkingToNpc = false
                if killsAfter > killsNow then
                    deliveryCooldowns[chosen.Key] = nil
                    State.DeliveryNextAt = os.clock() + 0.05
                    UI.StatusBar.Text = string.format("Delivery (%s): %d/%d complete!", tostring(chosen.Tag), killsAfter, maxKills)
                else
                    deliveryCooldowns[chosen.Key] = os.clock() + 1.8
                    State.DeliveryNextAt = os.clock() + 0.15
                end
                return
            end
            UI.StatusBar.Text = string.format("Delivery (%d/%d): Searching purple marker...", killsNow, maxKills)
            State.DeliveryNextAt = os.clock() + 0.35
            return
        end

        -- Turn in completed quest OR accept new Delivery quest from Mr. Knoon
        table.clear(deliveryCooldowns)
        local knoonPos = Vector3.new(-515, 66, -157)
        for _, g in ipairs(Cfg.LEVEL_GUIDE) do
            if g.NpcModel == "Mr. Knoon" then knoonPos = g.NpcPos; break end
        end
        local map0 = workspace:FindFirstChild("Map")
        local npcs0 = map0 and map0:FindFirstChild("NPCs")
        local liveKnoon = npcs0 and npcs0:FindFirstChild("Mr. Knoon")
        if liveKnoon then knoonPos = liveKnoon:GetPivot().Position end
        local jitter = Vector3.new(math.random(-15, 15) / 10, 0, math.random(-15, 15) / 10)
        State.TalkingToNpc = true
        pcall(function()
            Fn.teleportTo(knoonPos + jitter, 2)
            task.wait(0.38)
            local map = workspace:FindFirstChild("Map")
            local npcs = map and map:FindFirstChild("NPCs")
            local knoon = npcs and npcs:FindFirstChild("Mr. Knoon")
            if knoon then
                local realPos = knoon:GetPivot().Position
                if (realPos - knoonPos).Magnitude > 8 then
                    Fn.teleportTo(realPos + jitter, 2)
                    task.wait(0.22)
                end
                local pr = knoon:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pr then
                    Fn.triggerPrompt(pr, realPos, true)
                    autoAdvanceDeliveryDialogue(0.55)
                end
            end
        end)
        State.TalkingToNpc = false
        State.DeliveryNextAt = os.clock() + 1.5
        UI.StatusBar.Text = isDone and "Delivery: Turning in to Mr. Knoon..." or "Delivery: Accepting quest from Mr. Knoon..."
    end

    -- Refresh Mobs, Quests, Guide, Skills, Storage inside Farm & Quest Tab
    local lastMobNamesSig = ""
    local lastSkillListSig = ""
    local lastQuestListSig = ""
    local lastStorageSig = ""
    function Fn.refreshMobList()
        -- 1) Mobs
        local counts, rewards = {}, {}
        for _, m in ipairs(Living:GetChildren()) do
            if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then
                local hum = m:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and (m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")) then
                    counts[m.Name] = (counts[m.Name] or 0) + 1
                    if not rewards[m.Name] then
                        local expV = m:FindFirstChild("ExpReward") and m.ExpReward.Value or 0
                        local cashV = m:FindFirstChild("CashReward") and m.CashReward.Value or 0
                        rewards[m.Name] = { Exp = expV, Cash = cashV }
                    end
                end
            end
        end

        local selList = Fn.getOrderedSelectedMobs()
        local allSel = (#selList == 0 and State.SelectedMob == nil)
        setToggleSafe(allMobsToggle, allSel)
        local summaryStr = (#selList > 0) and table.concat(selList, " -> ") or "All Mobs (Nearest)"
        if mobSummaryPara and mobSummaryPara.SetDesc then
            pcall(function() mobSummaryPara:SetDesc("Queue: " .. summaryStr) end)
        end

        local names, seen = {}, {}
        for name in pairs(counts) do seen[name] = true; table.insert(names, name) end
        for _, name in ipairs(Cfg.KNOWN_MOBS) do
            if not seen[name] then seen[name] = true; table.insert(names, name) end
        end
        table.sort(names, function(a, b)
            local ma, mb = Fn.getMobMeta(a), Fn.getMobMeta(b)
            if ma.Order ~= mb.Order then return ma.Order < mb.Order end
            return a < b
        end)

        local mobOpts, mobSigParts = {}, { table.concat(selList, ",") }
        local selectedTitles = {}
        table.clear(mobOptToName)
        for _, name in ipairs(names) do
            local c = counts[name] or 0
            local meta = Fn.getMobMeta(name)
            local r = rewards[name]
            local rText = (r and (r.Exp > 0 or r.Cash > 0)) and string.format(" · EXP %d · $%d", r.Exp, r.Cash) or ""
            local title = string.format("[%s] %s", meta.Tag, name)
            mobOptToName[title] = name
            table.insert(mobOpts, { Title = title, Desc = string.format("Alive: %d%s", c, rText) })
            table.insert(mobSigParts, title .. ":" .. c)
            if type(State.SelectedMobs) == "table" and State.SelectedMobs[name] == true then
                table.insert(selectedTitles, title)
            end
        end
        local mSig = table.concat(mobSigParts, "|")
        if mSig ~= lastMobNamesSig then
            lastMobNamesSig = mSig
            setDropdownSafe(mobDropdown, mobOpts, selectedTitles)
        end

        -- 2) Quests & Chara
        if UI.CharaSubLabel then
            UI.CharaSubLabel.Text = State.CharaStatusMsg or "Ready"
        end
        local data = LocalPlayer:FindFirstChild("Data")
        local quests = data and data:FindFirstChild("Quests")
        local activeList = quests and quests:GetChildren() or {}
        local qLines, qOpts, qSigParts = {}, {}, {}
        table.clear(questOptToName)
        local matchedSelectedTitle = nil
        for _, q in ipairs(activeList) do
            local info = S.parseQuestInfo(q)
            local isLocked = (State.SelectedQuestName == q.Name)
            local sub = string.format("%s (%d/%d)%s", tostring(info.Primary ~= "" and info.Primary or info.Type),
                info.Kills, info.MaxKills, info.Done and " · Ready" or "")
            local title = (isLocked and "[Locked] " or "") .. tostring(info.Title)
            table.insert(qLines, title .. " — " .. sub)
            questOptToName[title] = q.Name
            table.insert(qOpts, { Title = title, Desc = sub })
            table.insert(qSigParts, title .. ":" .. sub)
            if isLocked or title == selectedQuestOptTitle then
                matchedSelectedTitle = title
            end
        end
        if #qOpts == 0 then
            table.insert(qLines, "No Active Quests — Click 'Best Quest (1-Click)'")
            qOpts = { "No Active Quests" }
            selectedQuestOptTitle = nil
        else
            selectedQuestOptTitle = matchedSelectedTitle or qOpts[1].Title
        end
        local qSig = table.concat(qSigParts, "|")
        if qSig ~= lastQuestListSig then
            lastQuestListSig = qSig
            if activeQuestsPara and activeQuestsPara.SetDesc then
                pcall(function() activeQuestsPara:SetDesc(table.concat(qLines, "\n")) end)
            end
            setDropdownSafe(questDropdown, qOpts, selectedQuestOptTitle or qOpts[1])
        end

        -- 3) Skills
        local skills, skey = Fn.getAvailableSkills()
        if skey ~= lastSkillListSig then
            lastSkillListSig = skey
            table.clear(farmSkillTitleToId)
            table.clear(farmSkillIdToTitle)
            local skOpts, skSel = {}, {}
            for _, sk in ipairs(skills) do
                farmSkillTitleToId[sk.Label] = sk.Id
                farmSkillIdToTitle[sk.Id] = sk.Label
                table.insert(skOpts, { Title = sk.Label, Desc = sk.Kind })
                if Fn.isSkillEnabled(sk.Id) then
                    table.insert(skSel, sk.Label)
                end
            end
            if #skOpts == 0 then skOpts = { "No StandEvents Found" } end
            setDropdownSafe(farmSkillDropdown, skOpts, skSel)
        end

        -- 4) Stand Storage
        local stData = data and data:FindFirstChild("Stand") and tostring(data.Stand.Value) or "None"
        local atData = data and data:FindFirstChild("Attri") and tostring(data.Attri.Value) or "None"
        local stSig = stData .. "|" .. atData .. "|" .. tostring(#Fn.getStandStorageSlots())
        if stSig ~= lastStorageSig then
            lastStorageSig = stSig
            if Fn.refreshStorageTab then Fn.refreshStorageTab(false) end
        end
    end

    -- ==========================================
    -- TAB 2: DAILY (Left: Guide Book Daily Quests | Right: Delivery Lv.475)
    -- ==========================================
    local secDailyGb = dailyL:Section({ Title = "Daily Quests (Guide Book)", Icon = "book-open", Opened = true, Box = true })
    UI.AutoDailyQuestToggle = wrapToggle(secDailyGb:Toggle({
        Title = "Auto Daily Quests",
        Desc = "Auto complete doable Guide Book quests",
        Value = State.AutoDailyQuests == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoDailyQuests = on
            Fn.scheduleAutoSave()
            Fn.syncAllButtons()
            if on then task.spawn(Fn.stepAutoDailyQuest) end
        end,
    }))
    secDailyGb:Toggle({
        Title = "Auto Collect Rewards",
        Desc = "Auto claim completed quest steps",
        Value = State.AutoCollectGuideBook == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoCollectGuideBook = on
            Fn.scheduleAutoSave()
        end,
    })
    local dailyStatusPara = secDailyGb:Paragraph({
        Title = "Guide Book Status",
        Desc = "Daily Streak: 0x",
    })
    secDailyGb:Button({
        Title = "Sync & Claim All Ready",
        Icon = "gift",
        Callback = function()
            task.spawn(function()
                Fn.collectGuideBookAll()
                Fn.refreshDailyList()
            end)
        end,
    })

    local selectedDailyTitle = nil
    local dailyTitleToId = {}
    local dailyDropdown = secDailyGb:Dropdown({
        Title = "Select Guide Book Quest",
        Desc = "Pick a ready or doable daily quest",
        Values = { "Sync Guide Book first" },
        Value = "Sync Guide Book first",
        MenuWidth = 270,
        Callback = function(val)
            if S.isSyncingUi then return end
            selectedDailyTitle = extractDropdownKey(val)
        end,
    })
    secDailyGb:Button({
        Title = "Do Selected Daily Quest",
        Icon = "play",
        Callback = function()
            local qid = selectedDailyTitle and dailyTitleToId[selectedDailyTitle]
            if qid and Fn.isGuideQuestDoable(qid) then
                task.spawn(function() Fn.doGuideBookQuest(qid) end)
            end
        end,
    })
    secDailyGb:Button({
        Title = "Collect Selected Quest Reward",
        Icon = "award",
        Callback = function()
            local qid = selectedDailyTitle and dailyTitleToId[selectedDailyTitle]
            if qid then
                task.spawn(function()
                    Fn.collectGuideBookOne(qid)
                    Fn.refreshDailyList()
                end)
            end
        end,
    })

    function Fn.refreshDailyList()
        local gb = State.GuideBookState or Fn.syncGuideBook()
        local cfg = Fn.getGuideBookConfig()
        local streak = (type(gb) == "table" and tonumber(gb.Streak)) or 0
        if not cfg then
            if dailyStatusPara and dailyStatusPara.SetDesc then
                pcall(function() dailyStatusPara:SetDesc("GuideBookConfig not found (open Guide Book item once)") end)
            end
            return
        end

        local questsMap = (type(gb) == "table" and type(gb.Quests) == "table") and gb.Quests or {}
        local lines = { string.format("Daily Streak: %dx", streak) }
        local opts = {}
        table.clear(dailyTitleToId)
        for _, q in ipairs(cfg.Quests) do
            local st = questsMap[q.Id]
            local step = st and tonumber(st.Step) or 1
            local goal = st and tonumber(st.Goal) or (q.First and q.First[1] or 1)
            local cnt  = st and tonumber(st.Count) or 0
            local steps = tonumber(q.Steps) or 3
            local doneAll = (step > steps)
            local ready = (not doneAll and cnt >= goal)

            local okTxt, qText = pcall(cfg.Text, q, goal)
            if not okTxt or type(qText) ~= "string" then qText = tostring(q.Id) end
            local sub = doneAll and "Completed!" or string.format("Step %d/%d · %d/%d%s", step, steps, cnt, goal, ready and " [READY]" or "")
            table.insert(lines, string.format("%s: %s", qText, sub))
            if ready or (not doneAll and Fn.isGuideQuestDoable(q.Id)) then
                dailyTitleToId[qText] = q.Id
                table.insert(opts, { Title = qText, Desc = sub })
            end
        end
        if dailyStatusPara and dailyStatusPara.SetDesc then
            pcall(function() dailyStatusPara:SetDesc(table.concat(lines, "\n")) end)
        end
        if #opts == 0 then
            opts = { "No doable/ready quests remaining" }
            selectedDailyTitle = nil
        else
            if not (selectedDailyTitle and dailyTitleToId[selectedDailyTitle]) then
                selectedDailyTitle = opts[1].Title
            end
        end
        setDropdownSafe(dailyDropdown, opts, selectedDailyTitle or opts[1])
    end

    local secDelivery = dailyR:Section({ Title = "Delivery Quest (Lv.475)", Icon = "package", Opened = true, Box = true })
    UI.DeliveryToggle = wrapToggle(secDelivery:Toggle({
        Title = "Auto Delivery (Lv.475)",
        Desc = "Mr. Knoon parcel quest (random delay)",
        Value = State.AutoDelivery == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoDelivery = on
            if on then
                State.Enabled = false
                State.AutoLair = false
                State.DeliveryNextAt = 0
            end
            Fn.syncAllButtons()
        end,
    }))
    secDelivery:Button({
        Title = "Warp to Mr. Knoon",
        Desc = "Teleport to Delivery Quest NPC",
        Icon = "map-pin",
        Callback = function()
            local map = workspace:FindFirstChild("Map")
            local npcs = map and map:FindFirstChild("NPCs")
            local knoon = npcs and npcs:FindFirstChild("Mr. Knoon")
            local pos = knoon and knoon:GetPivot().Position or Vector3.new(-515, 66, -157)
            Fn.teleportTo(pos, 2)
        end,
    })
end

-- ==========================================
-- TAB 3: RAID / LAIR (Left: Setup & Options | Right: Raid 150, Raid 250, Raid Skills)
-- ==========================================
do
    local secRaidSetup = raidL:Section({ Title = "Raid Setup & Options", Icon = "skull", Opened = true, Box = true })
    local raidStatusPara = secRaidSetup:Paragraph({
        Title = "Raid Status",
        Desc = State.RaidStatusMsg or "Ready",
    })
    UI.LairSubLabel = makeTextProxy(function(s)
        if raidStatusPara and raidStatusPara.SetDesc then
            pcall(function() raidStatusPara:SetDesc(s) end)
        end
    end, State.RaidStatusMsg or "Ready")

    UI.LairToggle = wrapToggle(secRaidSetup:Toggle({
        Title = Cfg.LAIR_LOCKED and "Auto Raid [LOCKED]" or "Auto Raid",
        Desc = Cfg.LAIR_LOCKED and "Temporarily locked (Anti-Ban protection for Auto Lair)" or "Start and farm selected Raid automatically",
        Value = (not Cfg.LAIR_LOCKED) and (State.AutoLair == true) or false,
        Callback = function(on)
            if S.isSyncingUi then return end
            if Cfg.LAIR_LOCKED then
                State.AutoLair = false
                State.WantRaid150 = false
                State.WantRaid250 = false
                State.DailyLairOverrideId = nil
                if UI.LairToggle then UI.LairToggle.Set(false, true) end
                if Fn.setRaidStatus then Fn.setRaidStatus("LOCKED (Auto Lair Anti-Ban)") end
                return
            end
            State.AutoLair = on
            State.DailyLairOverrideId = nil
            State.CurrentTarget = nil
            State.LairAnchor = nil
            if on then
                State.ForceNextLairStart = true
                if Fn.setRaidStatus then Fn.setRaidStatus("Starting Auto Raid...") end
                Fn.activateCombatAssists()
            else
                State.Escaping = false
                State.EscapePos = nil
                if Fn.setRaidStatus then Fn.setRaidStatus("Stopped") end
                Fn.surfaceFromPot()
            end
            Fn.syncAllButtons()
        end,
    }))

    local diffOpts = {}
    for _, d in ipairs(Cfg.LAIR_DIFFS) do table.insert(diffOpts, { Key = d, Label = d }) end
    addSegmentedSelector(secRaidSetup, "Difficulty", "1-click General Raid difficulty", diffOpts, State.SelectedLairDiff or "Normal", function(k)
        State.SelectedLairDiff = k
        Fn.scheduleAutoSave()
    end)

    local lairSelector
    lairSelector = addSegmentedSelector(secRaidSetup, "Select Raid", "Boss: Bad Gi Boss · Drops: Arrows / Rokakaka / Boosted Arrow", {
        { Key = "Lvl15", Label = "Lv.15 Dojo" },
    }, State.SelectedLairId or "Lvl15", function(id)
        State.DailyLairOverrideId = nil
        State.SelectedLairId = id
        for _, l in ipairs(Cfg.LAIRS) do
            if l.Id == id and lairSelector and lairSelector.SetDesc then
                lairSelector:SetDesc(string.format("Boss: %s · %s", l.Boss, l.Drops))
                break
            end
        end
        Fn.syncAllButtons()
        Fn.scheduleAutoSave()
    end)

    function Fn.buildLairList()
        local myLvl = Fn.getMyLevel()
        local opts, selDesc = {}, ""
        for _, lair in ipairs(Cfg.LAIRS) do
            local unlocked = (myLvl >= lair.Level)
            local shortName = lair.Name:gsub("^The ", "")
            if #shortName > 12 then shortName = string.sub(shortName, 1, 11) .. "." end
            local lbl = string.format("Lv.%d %s%s", lair.Level, shortName, unlocked and "" or " [X]")
            table.insert(opts, { Key = lair.Id, Label = lbl })
            if State.SelectedLairId == lair.Id then
                selDesc = string.format("Boss: %s · %s%s", lair.Boss, lair.Drops, unlocked and "" or " (Level Locked)")
            end
        end
        if lairSelector then
            lairSelector:Refresh(opts, State.SelectedLairId or "Lvl15")
            if selDesc ~= "" then lairSelector:SetDesc(selDesc) end
        end
    end

    secRaidSetup:Button({
        Title = "Warp to Raid NPC (Cooki Hieu)",
        Desc = "Teleport to raid entrance",
        Icon = "map-pin",
        Callback = function()
            local map = workspace:FindFirstChild("Map")
            local npcs = map and map:FindFirstChild("NPCs")
            local cooki = npcs and npcs:FindFirstChild("Cooki_Hieu")
            Fn.teleportTo(cooki and cooki:GetPivot().Position or Cfg.COOKI_POS, 2)
        end,
    })

    local secRaidOpts = secRaidSetup
    local raidDistSlider, raidHeightSlider
    local raidHKey = { Above = "RaidAboveHeight", Under = "RaidUnderHeight", Behind = "RaidBehindHeight", Front = "RaidFrontHeight" }
    local raidDKey = { Above = "RaidAboveDist", Under = "RaidUnderDist", Behind = "RaidBehindDist", Front = "RaidFrontDist" }
    local raidDefH = { Above = 11.0, Under = -11.0, Behind = 0.0, Front = 0.0 }
    local initRaidMode = State.RaidOffsetMode or "Above"
    local initRaidDist = tonumber(State[raidDKey[initRaidMode]] or State.RaidDistance) or 3.5
    local initRaidHeight = tonumber(State[raidHKey[initRaidMode]]) or raidDefH[initRaidMode] or 11.0
    State.RaidDistance = initRaidDist
    State.RaidHeight = initRaidHeight

    addSegmentedSelector(secRaidOpts, "Raid Position", "Separate values saved per direction (Above +11 / Under -11)", {
        { Key = "Behind", Label = "Behind" },
        { Key = "Front",  Label = "Front" },
        { Key = "Above",  Label = "Above" },
        { Key = "Under",  Label = "Under" },
    }, initRaidMode, function(name)
        State.RaidOffsetMode = name
        State.HoverAnchor = nil
        local presetH = tonumber(State[raidHKey[name]])
        if presetH == nil then
            presetH = raidDefH[name] or 0.0
            State[raidHKey[name]] = presetH
        end
        local presetD = tonumber(State[raidDKey[name]])
        if presetD == nil then
            presetD = tonumber(State.RaidDistance) or 3.5
            State[raidDKey[name]] = presetD
        end
        State.RaidHeight = presetH
        State.RaidDistance = presetD
        setSliderSafe(raidHeightSlider, presetH)
        setSliderSafe(raidDistSlider, presetD)
        Fn.scheduleAutoSave()
    end)
    raidDistSlider = secRaidOpts:Slider({
        Title = "Raid Distance (studs)",
        Desc = "Horizontal distance for active Raid Position",
        Step = 0.5,
        Value = { Min = 0, Max = 15, Default = initRaidDist },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.RaidDistance = v
            local dk = raidDKey[State.RaidOffsetMode or "Above"]
            if dk then State[dk] = v end
            State.HoverAnchor = nil
            Fn.scheduleAutoSave()
        end,
    })
    raidHeightSlider = secRaidOpts:Slider({
        Title = "Raid Height (studs)",
        Desc = "Vertical height (+Above 11 / -Under -11)",
        Step = 0.5,
        Value = { Min = -20, Max = 20, Default = initRaidHeight },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.RaidHeight = v
            local hk = raidHKey[State.RaidOffsetMode or "Above"]
            if hk then State[hk] = v end
            State.HoverAnchor = nil
            Fn.scheduleAutoSave()
        end,
    })
    secRaidOpts:Toggle({
        Title = "Auto Pick Card",
        Value = State.AutoLairVote == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoLairVote = on
            Fn.scheduleAutoSave()
        end,
    })
    secRaidOpts:Toggle({
        Title = "Auto Replay",
        Value = State.AutoLairReplay == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoLairReplay = on
            Fn.scheduleAutoSave()
        end,
    })
    UI.RaidQ525Toggle = wrapToggle(secRaidOpts:Toggle({
        Title = "Auto Quest Lv.525 (SkanocoX)",
        Value = State.AutoRaidQuest525 == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoRaidQuest525 = on
            Fn.scheduleAutoSave()
        end,
    }))

    -- Raid 150 (Halloween - All-in-One, Priority 1 when both 150 & 250 are ON)
    local secR150 = raidR:Section({ Title = "Raid 150 - Pumpkinheart Vigil", Icon = "flame", Opened = true, Box = true })
    UI.Raid150Toggle = wrapToggle(secR150:Toggle({
        Title = Cfg.LAIR_LOCKED and "Auto Raid 150 [LOCKED]" or "Auto Raid 150 (All-in-One)",
        Desc = Cfg.LAIR_LOCKED and "Disabled for Auto Lair Anti-Ban protection" or "Primary raid: Auto Shelter + Prompts + Pull Mobs (runs 150 first)",
        Value = (not Cfg.LAIR_LOCKED) and ((State.WantRaid150 == true) or (State.AutoLair and State.SelectedLairId == "halloween")) or false,
        Callback = function(on)
            if S.isSyncingUi then return end
            if Cfg.LAIR_LOCKED then
                State.WantRaid150 = false
                State.AutoLair = false
                State.DailyLairOverrideId = nil
                if UI.Raid150Toggle then UI.Raid150Toggle.Set(false, true) end
                if Fn.setRaidStatus then Fn.setRaidStatus("LOCKED (Auto Lair Anti-Ban)") end
                return
            end
            State.DailyLairOverrideId = nil
            State.WantRaid150 = on
            if on then
                State.Raid150CooldownUntil = 0
                State.SelectedLairId = "halloween"
                State.HalloweenAutoShelter = true
                State.HalloweenAutoPrompts = true
                State.HalloweenPullMobs = false
                State.AutoLair = true
                State.ForceNextLairStart = true
                State.CurrentTarget = nil
                State.LairAnchor = nil
                Fn.activateCombatAssists()
            else
                if State.WantRaid250 then
                    State.SelectedLairId = "lich"
                    State.AutoLair = true
                else
                    State.AutoLair = false
                end
                State.CurrentTarget = nil
                State.HalloweenSafePos = nil
            end
            Fn.syncAllButtons()
            if Fn.buildLairList then Fn.buildLairList() end
        end,
    }))

    -- Raid 250 (The Lich - All-in-One, runs while 150 is on cooldown)
    local secR250 = raidR:Section({ Title = "Raid 250 - The Lich's Well", Icon = "ghost", Opened = true, Box = true })
    UI.Raid250Toggle = wrapToggle(secR250:Toggle({
        Title = Cfg.LAIR_LOCKED and "Auto Raid 250 [LOCKED]" or "Auto Raid 250 (All-in-One)",
        Desc = Cfg.LAIR_LOCKED and "Disabled for Auto Lair Anti-Ban protection" or "Auto Phase 1-2 & Fight Boss (auto-runs while 150 is on CD)",
        Value = (not Cfg.LAIR_LOCKED) and ((State.WantRaid250 == true) or (State.AutoLair and State.SelectedLairId == "lich")) or false,
        Callback = function(on)
            if S.isSyncingUi then return end
            if Cfg.LAIR_LOCKED then
                State.WantRaid250 = false
                State.AutoLair = false
                State.DailyLairOverrideId = nil
                if UI.Raid250Toggle then UI.Raid250Toggle.Set(false, true) end
                if Fn.setRaidStatus then Fn.setRaidStatus("LOCKED (Auto Lair Anti-Ban)") end
                return
            end
            State.DailyLairOverrideId = nil
            State.WantRaid250 = on
            if on then
                State.Raid250CooldownUntil = 0
                if not State.WantRaid150 then
                    State.SelectedLairId = "lich"
                    State.ForceNextLairStart = true
                end
                State.AutoLichMechanics = true
                State.AutoLichDodge = false
                State.AutoLair = true
                State.CurrentTarget = nil
                State.LairAnchor = nil
                Fn.activateCombatAssists()
            else
                if State.WantRaid150 then
                    State.SelectedLairId = "halloween"
                    State.AutoLair = true
                else
                    State.AutoLair = false
                end
                State.CurrentTarget = nil
                State.LichHoverPos = nil
                State.LichDodgeUntil = 0
            end
            Fn.syncAllButtons()
            if Fn.buildLairList then Fn.buildLairList() end
        end,
    }))
    secR250:Dropdown({
        Title = "Raid 250 Difficulty",
        Desc = "Separate difficulty for The Lich's Well",
        Values = Cfg.LAIR_DIFFS,
        Value = State.LichDiff or "Normal",
        Callback = function(val)
            if S.isSyncingUi then return end
            State.LichDiff = extractDropdownKey(val)
            Fn.scheduleAutoSave()
        end,
    })

    if Cfg.LAIR_LOCKED then
        for _, t in ipairs({ UI.LairToggle, UI.Raid150Toggle, UI.Raid250Toggle }) do
            pcall(function()
                if t and t._raw and t._raw.Lock then t._raw:Lock() end
            end)
        end
        if Fn.setRaidStatus then Fn.setRaidStatus("LOCKED (Auto Lair Anti-Ban)") end
    end

    -- Raid Skills (Right Column - Single Multi-Dropdown, auto-casts selected skills)
    local secRaidSkills = raidR:Section({ Title = "Raid Skills (Separate from Farm)", Icon = "zap", Opened = false, Box = true })
    local raidSkillTitleToId = {}
    local raidSkillDropdown = secRaidSkills:Dropdown({
        Title = "Enabled Raid Skills",
        Desc = "Checked skills cast automatically in Raids (none = M1 only)",
        Values = { "No StandEvents Found" },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 260,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local picked = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local id = raidSkillTitleToId[extractDropdownKey(item)]
                if id then picked[id] = true end
            end
            for _, sk in ipairs(Fn.getAvailableSkills()) do
                State.RaidEnabledSkills[sk.Id] = (picked[sk.Id] == true)
            end
            State.RaidUseSkills = (next(picked) ~= nil)
            Fn.scheduleAutoSave()
        end,
    })

    function Fn.refreshRaidSkills()
        table.clear(raidSkillTitleToId)
        local skills = Fn.getAvailableSkills()
        local opts, sel = {}, {}
        for _, sk in ipairs(skills) do
            raidSkillTitleToId[sk.Label] = sk.Id
            table.insert(opts, { Title = sk.Label, Desc = sk.Kind .. " (Raid)" })
            if Fn.isRaidSkillEnabled(sk.Id) then table.insert(sel, sk.Label) end
        end
        if #opts == 0 then opts = { "No StandEvents Found" } end
        setDropdownSafe(raidSkillDropdown, opts, sel)
    end
end

-- ==========================================
-- TOOL HELPERS (Event & Roll)
-- ==========================================
function Fn.countOwnedTool(toolName)
    local total = 0
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local char = LocalPlayer.Character
    for _, container in ipairs({ bp, char }) do
        if container then
            for _, ch in ipairs(container:GetChildren()) do
                if ch:IsA("Tool") and ch.Name == toolName then
                    local amt = ch:GetAttribute("Count") or ch:GetAttribute("Amount")
                        or (ch:FindFirstChild("Count") and ch.Count.Value)
                        or (ch:FindFirstChild("Amount") and ch.Amount.Value)
                    total = total + (tonumber(amt) or 1)
                end
            end
        end
    end
    return total
end

function Fn.findOwnedTool(toolName)
    local char = LocalPlayer.Character
    if char then
        local t = char:FindFirstChild(toolName)
        if t and t:IsA("Tool") then return t, true end
    end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        local t = bp:FindFirstChild(toolName)
        if t and t:IsA("Tool") then return t, false end
    end
    return nil, false
end

local function waitToolReady(char, maxWait)
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local deadline = os.clock() + (maxWait or 6)
    while State.Alive and os.clock() < deadline do
        local busy = (bp and (bp:FindFirstChild("Disabled") or bp:FindFirstChild("Disabled2")))
        if not busy and char then
            local mcd = char:FindFirstChild("MoveCD")
            if mcd and mcd.Value == true then busy = true end
        end
        if not busy then return true end
        task.wait(0.06)
    end
    return false
end

function Fn.hidePromptUseGuis()
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return end
    for _, gui in ipairs(pg:GetChildren()) do
        if gui:IsA("ScreenGui") and string.find(string.lower(gui.Name), "use") then
            local yesBtn = gui:FindFirstChild("Yes", true)
            if yesBtn and yesBtn:IsA("GuiButton") and yesBtn.Visible then
                Fn.clickGuiButton(yesBtn)
            end
        end
    end
end

function Fn.useOwnedTool(toolName)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health <= 0 then return false, "Character not ready" end

    local tool, inChar = Fn.findOwnedTool(toolName)
    if not tool then return false, "Missing " .. toolName end

    if not inChar then
        pcall(function() hum:EquipTool(tool) end)
        task.wait(0.18)
        if tool.Parent ~= char then
            pcall(function() tool.Parent = char end)
            task.wait(0.14)
        end
    end

    waitToolReady(char, 6)
    if not tool.Parent or tool.Parent ~= char then
        return false, "Equip failed"
    end

    State.PendingUseTool = toolName
    State.PendingPromptSeen = false
    pcall(function() tool:Activate() end)

    local pDeadline = os.clock() + 0.55
    while State.Alive and not State.PendingPromptSeen and os.clock() < pDeadline do
        task.wait(0.05)
    end

    local useRemote = tool:FindFirstChild("Use")
    if not State.PendingPromptSeen and tool.Parent == char and useRemote and useRemote:IsA("RemoteEvent") then
        pcall(function() useRemote:FireServer() end)
    end
    Fn.hidePromptUseGuis()
    State.PendingUseTool = nil
    return true, "Used " .. toolName
end
