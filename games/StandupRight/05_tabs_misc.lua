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
-- TAB 6: ITEMS & TOOLS (Left: Item Collector & Quick Warps | Right: Whackyy Cash Market)
-- ==========================================
do
    local secItems = itemsL:Section({ Title = "Item Collector", Icon = "package-search", Opened = true, Box = true })
    UI.ItemToggle = wrapToggle(secItems:Toggle({
        Title = "Auto Collect Items",
        Desc = "Warp and pick up dropped items",
        Value = State.AutoCollectItems == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoCollectItems = on
            Fn.syncAllButtons()
        end,
    }))
    secItems:Toggle({
        Title = "Item ESP",
        Desc = "Highlight items across the map",
        Value = State.ItemESP == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.ItemESP = on
            Fn.updateItemESP(Fn.scanMapItems())
        end,
    })
    addSegmentedSelector(secItems, "Item Filter", "Collect all items or Rare items only", {
        { Key = "All",  Label = "All Items" },
        { Key = "Rare", Label = "Rare Only" },
    }, State.ItemFilterMode or "All", function(k)
        State.ItemFilterMode = k
        Fn.refreshItemList(true)
        Fn.scheduleAutoSave()
    end)
    local itemsPara = secItems:Paragraph({
        Title = "Dropped Items",
        Desc = "No Items Found",
    })
    local itemTitleToData = {}
    local selectedItemTitle = nil
    local itemsDropdown = secItems:Dropdown({
        Title = "Select Dropped Item",
        Desc = "Pick a specific dropped item to collect",
        Values = { "No Items Found" },
        Value = "No Items Found",
        MenuWidth = 260,
        Callback = function(val)
            if S.isSyncingUi then return end
            selectedItemTitle = extractDropdownKey(val)
        end,
    })
    secItems:Button({
        Title = "Collect Selected / Nearest Item",
        Icon = "hand",
        Callback = function()
            local it = selectedItemTitle and itemTitleToData[selectedItemTitle]
            if not it then
                local list = Fn.scanMapItems()
                it = list[1]
            end
            if it then
                task.spawn(function() Fn.collectItem(it); Fn.refreshItemList(true) end)
            end
        end,
    })
    secItems:Button({
        Title = "Refresh Dropped Items",
        Icon = "refresh-cw",
        Callback = function()
            Fn.refreshItemList(true)
        end,
    })

    -- Whackyy Cash Market Auto-Buy (Right Column)
    local secMarket = itemsR:Section({ Title = "Whackyy Cash Market Auto-Buy", Icon = "store", Opened = true, Box = true })
    UI.MarketBuyToggle = wrapToggle(secMarket:Toggle({
        Title = "Auto Buy Cash Market",
        Desc = "Auto-buy selected rare items using Cash",
        Value = State.AutoBuyMarket == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoBuyMarket = on
            Fn.syncAllButtons()
            if on and not State.MarketShopKey and Fn.syncMarketShop then
                Fn.syncMarketShop()
            end
        end,
    }))
    local marketPara = secMarket:Paragraph({
        Title = "Market: Not Synced",
        Desc = "Press Sync Cash Market to fetch offers",
    })
    secMarket:Button({
        Title = "Sync Cash Market",
        Icon = "refresh-cw",
        Callback = function()
            if Fn.syncMarketShop then Fn.syncMarketShop() end
        end,
    })
    secMarket:Button({
        Title = "Buy Now (Manual)",
        Desc = "Buy 1 affordable selected item now",
        Icon = "shopping-cart",
        Callback = function()
            if Fn.autoBuyMarketItems then Fn.autoBuyMarketItems(true) end
        end,
    })

    local marketTitleToName = {}
    local marketDropdown = secMarket:Dropdown({
        Title = "Select Cash Market Targets",
        Desc = "Multi-select rare items to auto-buy",
        Values = { "Dio's Diary", "Ultimate Diary", "Requiem Arrow", "Boosted Arrow", "Kar's Mask", "Enchanted Stand Token", "2x Server Drop Token" },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 280,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local newTargets = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local key = extractDropdownKey(item)
                local realName = marketTitleToName[key] or key
                if realName and realName ~= "" then
                    newTargets[realName] = true
                end
            end
            for name, on in pairs(newTargets) do
                if on and State.MarketSkippedItems then State.MarketSkippedItems[name] = nil end
            end
            State.MarketBuyTargets = newTargets
            Fn.scheduleAutoSave()
        end,
    })

    local customMarketInput
    customMarketInput = secMarket:Input({
        Title = "Add Custom Market Item",
        Desc = "Type exact item name and press Enter",
        Placeholder = "Item name...",
        Value = "",
        Callback = function(txt)
            if S.isSyncingUi then return end
            local raw = tostring(txt or ""):match("^%s*(.-)%s*$")
            if raw ~= "" then
                State.MarketBuyTargets[raw] = true
                if State.MarketSkippedItems then State.MarketSkippedItems[raw] = nil end
                setInputSafe(customMarketInput, "")
                Fn.scheduleAutoSave()
                if Fn.refreshMarketShop then Fn.refreshMarketShop(true) end
            end
        end,
    })

    -- Quick Warps Section (Left Column)
    local secWarps = itemsL:Section({ Title = "Quick Warps", Icon = "navigation", Opened = true, Box = true })
    for _, area in ipairs(Cfg.AREAS) do
        secWarps:Button({
            Title = "Warp: " .. area.Name,
            Icon = "map-pin",
            Callback = function() Fn.teleportTo(area.Pos, 2) end,
        })
    end
    secWarps:Button({
        Title = "Warp: Lucky Shop (Event)",
        Icon = "clover",
        Callback = function() Fn.teleportTo(Cfg.LUCKY_POS, 2) end,
    })
    secWarps:Button({
        Title = "Warp: Raid NPC (Cooki Hieu)",
        Icon = "skull",
        Callback = function() Fn.teleportTo(Cfg.COOKI_POS, 2) end,
    })

    local function getMyCash()
        local data = LocalPlayer:FindFirstChild("Data")
        local cashVal = data and data:FindFirstChild("Cash")
        return cashVal and tonumber(cashVal.Value) or 0
    end

    local function findMarketNpc()
        local map = workspace:FindFirstChild("Map")
        local roots = {}
        if map and map:FindFirstChild("NPCs") then table.insert(roots, map.NPCs) end
        if map then table.insert(roots, map) end
        for _, root in ipairs(roots) do
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChildWhichIsA("ProximityPrompt", true) then
                    local low = string.lower(obj.Name)
                    if string.find(low, "whackyy", 1, true) then
                        return obj
                    end
                    local pr = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local pTxt = pr and string.lower((pr.ObjectText or "") .. " " .. (pr.ActionText or "")) or ""
                    if string.find(pTxt, "whackyy", 1, true) or string.find(pTxt, "market", 1, true) then
                        return obj
                    end
                end
            end
        end
        return nil
    end

    local function buyMatchingMarketBatch(shamrockEvt, ignoreSkipped)
        local purchasedAny = false
        local failStreak = {}
        for _ = 1, 28 do
            if not (State.Alive and State.MarketShopOpen and State.MarketShopKey) then break end
            local cash = getMyCash()
            local picked = nil
            for _, offer in ipairs(State.MarketOffers) do
                local itemName = offer.Item
                local left = tonumber(offer.Left) or 0
                local price = tonumber(offer.Price) or math.huge
                local skipped = (not ignoreSkipped) and State.MarketSkippedItems and State.MarketSkippedItems[itemName]
                if itemName and State.MarketBuyTargets[itemName] and not skipped and left > 0 and cash >= price then
                    picked = { Item = itemName, Left = left }
                    break
                end
            end
            if not picked then break end
            local prevCash = cash
            local prevLeft = picked.Left
            State.MarketLastBuyAt = os.clock()
            pcall(function()
                shamrockEvt:FireServer("Buy", State.MarketShopKey, { Amount = 1, Item = picked.Item })
            end)
            local deadline = os.clock() + 0.55
            local changed = false
            while os.clock() < deadline and State.Alive do
                task.wait(0.06)
                local nowCash = getMyCash()
                local nowLeft = prevLeft
                for _, offer in ipairs(State.MarketOffers) do
                    if offer.Item == picked.Item then
                        nowLeft = tonumber(offer.Left) or 0
                        break
                    end
                end
                if nowCash < prevCash or nowLeft < prevLeft then
                    changed = true
                    break
                end
            end
            if changed then
                purchasedAny = true
                failStreak[picked.Item] = 0
                if ignoreSkipped then break end
            else
                failStreak[picked.Item] = (failStreak[picked.Item] or 0) + 1
                if failStreak[picked.Item] >= 2 then
                    State.MarketSkippedItems = State.MarketSkippedItems or {}
                    State.MarketSkippedItems[picked.Item] = true
                    if ignoreSkipped then break end
                end
            end
            task.wait(0.08)
        end
        return purchasedAny
    end

    function Fn.syncMarketShop(autoBuyAfter, forceSingle)
        if State.MarketShopSyncing then return end
        State.MarketShopSyncing = true
        if Fn.refreshMarketShop then task.defer(Fn.refreshMarketShop) end
        task.spawn(function()
            local prevTalking = State.TalkingToNpc
            local wasPotFarming = (State.CurrentPot ~= nil or State.LastPotPos ~= nil)
            State.TalkingToNpc = true
            State.CurrentPot = nil
            State.CurrentTarget = nil
            if State.LastPotPos then pcall(Fn.surfaceFromPot) end
            if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
            task.wait(0.05)

            State.MarketShopOpen = false
            local syncStartedAt = os.clock()
            local marketPos = Cfg.WHACKYY_POS or Vector3.new(-280, 292, -3543)
            local myChar = LocalPlayer.Character
            local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
            local prevCF = (not wasPotFarming and not State.AutoFarmPots and myHRP and (myHRP.Position - marketPos).Magnitude > 45) and myHRP.CFrame or nil
            pcall(function()
                Fn.teleportTo(marketPos, 2.5)
                if workspace.StreamingEnabled then
                    pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, marketPos, 2)
                end
                local targetNpc = nil
                for _ = 1, 10 do
                    targetNpc = findMarketNpc()
                    if targetNpc then break end
                    if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
                    local c = LocalPlayer.Character
                    local h = c and c:FindFirstChild("HumanoidRootPart")
                    if h then
                        h.CFrame = CFrame.new(marketPos + Vector3.new(0, 2.5, 0))
                        h.AssemblyLinearVelocity = Vector3.zero
                    end
                    task.wait(0.2)
                end
                if targetNpc then
                    local npcPos = targetNpc:GetPivot().Position
                    Fn.teleportTo(npcPos, 2.5)
                    task.wait(0.22)
                    local pr = targetNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if pr then Fn.triggerPrompt(pr, npcPos, true) end
                    local waitEnd = os.clock() + 3.8
                    local retried = false
                    while os.clock() < waitEnd and State.Alive do
                        local gotPacket = (State.MarketLastSyncPacketAt or 0) >= syncStartedAt
                        if State.MarketShopOpen or (gotPacket and #State.MarketOffers > 0) then
                            break
                        end
                        if not retried and (os.clock() - syncStartedAt) >= 1.3 and pr and pr.Parent then
                            retried = true
                            Fn.triggerPrompt(pr, npcPos, true)
                        end
                        local c = LocalPlayer.Character
                        local h = c and c:FindFirstChild("HumanoidRootPart")
                        if h then
                            h.CFrame = CFrame.new(npcPos + Vector3.new(0, 2.5, 0))
                            h.AssemblyLinearVelocity = Vector3.zero
                        end
                        task.wait(0.08)
                    end
                end
                if Fn.hideGameShopUi then Fn.hideGameShopUi() end
                if State.MarketShopOpen and (autoBuyAfter or State.AutoBuyMarket) then
                    local events = ReplicatedStorage:FindFirstChild("Events")
                    local shamrockEvt = events and events:FindFirstChild("Shamrock")
                    if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                        buyMatchingMarketBatch(shamrockEvt, forceSingle == true)
                    end
                end
                local events = ReplicatedStorage:FindFirstChild("Events")
                local shamrockEvt = events and events:FindFirstChild("Shamrock")
                if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                    shamrockEvt:FireServer("Close")
                end
                State.MarketShopOpen = false
                if Fn.hideGameShopUi then Fn.hideGameShopUi() end
                Fn.closeDialogueGuiIfOpen()
                if prevCF then
                    local cNow = LocalPlayer.Character
                    local hNow = cNow and cNow:FindFirstChild("HumanoidRootPart")
                    if hNow then
                        hNow.CFrame = prevCF
                        hNow.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end)
            State.CurrentPot = nil
            State.LastPotPos = nil
            State.TalkingToNpc = prevTalking
            State.MarketShopSyncing = false
            if Fn.refreshMarketShop then Fn.refreshMarketShop(true) end
        end)
    end

    function Fn.autoBuyMarketItems(force)
        if State.MarketShopSyncing or State.TalkingToNpc then return false end
        if not State.MarketShopKey or #State.MarketOffers == 0 then
            if force then
                Fn.syncMarketShop(true, true)
                return true
            end
            return false
        end
        local now = os.clock()
        if not force and (now - (State.MarketLastBuyAt or 0) < 4.0) then return false end

        local cash = getMyCash()
        local hasReady = false
        for _, offer in ipairs(State.MarketOffers) do
            local itemName = offer.Item
            local left = tonumber(offer.Left) or 0
            local price = tonumber(offer.Price) or math.huge
            local skipped = (not force) and State.MarketSkippedItems and State.MarketSkippedItems[itemName]
            if itemName and State.MarketBuyTargets[itemName] and not skipped and left > 0 and cash >= price then
                hasReady = true
                break
            end
        end
        if not hasReady then return false end

        local marketPos = Cfg.WHACKYY_POS or Vector3.new(-280, 292, -3543)
        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local nearMarket = myHRP and (myHRP.Position - marketPos).Magnitude <= 22
        if State.MarketShopOpen and nearMarket then
            local events = ReplicatedStorage:FindFirstChild("Events")
            local shamrockEvt = events and events:FindFirstChild("Shamrock")
            if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                State.MarketLastBuyAt = now
                task.spawn(function()
                    buyMatchingMarketBatch(shamrockEvt, force == true)
                end)
                return true
            end
        end

        State.MarketLastBuyAt = now
        Fn.syncMarketShop(true, force == true)
        return true
    end

    local lastMarketSig = ""
    function Fn.refreshMarketShop(forceRebuild)
        local cash = getMyCash()
        local tStr, sStr
        if State.MarketShopSyncing then
            tStr = "Syncing with Whackyy NPC..."
            sStr = string.format("Cash: $%d · Please wait...", cash)
        elseif State.MarketShopKey then
            local remSec = math.max(0, math.floor((State.MarketNextRestock or 0) - os.time()))
            tStr = string.format("Synced (%d offers)", #State.MarketOffers)
            sStr = string.format("Cash: $%d · Restock: %s", cash, remSec > 0 and Fn.formatMMSS(remSec) or "Ready")
        else
            tStr = "Market: Not Synced"
            sStr = string.format("Cash: $%d · Press Sync Cash Market first", cash)
        end
        if marketPara then
            pcall(function()
                marketPara:SetTitle(tStr)
                marketPara:SetDesc(sStr)
            end)
        end

        local sigParts = { tostring(State.MarketShopKey or ""), tostring(#State.MarketOffers) }
        for _, offer in ipairs(State.MarketOffers) do
            local skippedFlag = (State.MarketSkippedItems and State.MarketSkippedItems[offer.Item]) and "1" or "0"
            table.insert(sigParts, string.format("%s:%s:%s:%s:%s", tostring(offer.Item), tostring(offer.Price), tostring(offer.Left), tostring(State.MarketBuyTargets[offer.Item]), skippedFlag))
        end
        for name, enabled in pairs(State.MarketBuyTargets) do
            if enabled then table.insert(sigParts, "+" .. tostring(name)) end
        end
        local sig = table.concat(sigParts, "|")
        if not forceRebuild and sig == lastMarketSig then return end
        lastMarketSig = sig

        table.clear(marketTitleToName)
        local opts, sel, seen = {}, {}, {}
        for _, offer in ipairs(State.MarketOffers) do
            local name = tostring(offer.Item or "")
            if name ~= "" then
                seen[name] = true
                local price = tonumber(offer.Price) or 0
                local left = tonumber(offer.Left) or 0
                local stock = tonumber(offer.Stock) or 0
                local isSkipped = State.MarketSkippedItems and State.MarketSkippedItems[name] == true
                local sub = string.format("$%d · Stock: %d/%d%s", price, left, stock, isSkipped and " · Max/Skipped" or "")
                marketTitleToName[name] = name
                table.insert(opts, { Title = name, Desc = sub })
                if State.MarketBuyTargets[name] == true then table.insert(sel, name) end
            end
        end

        local extras = {}
        for name, enabled in pairs(State.MarketBuyTargets) do
            if not seen[name] and enabled then
                table.insert(extras, name)
            end
        end
        table.sort(extras)
        for _, name in ipairs(extras) do
            local sub = (#State.MarketOffers > 0) and "Custom target (not in current offers)" or "Saved target (sync to see price)"
            marketTitleToName[name] = name
            table.insert(opts, { Title = name, Desc = sub })
            table.insert(sel, name)
        end
        if #opts == 0 then opts = { "Sync Cash Market first" } end
        setDropdownSafe(marketDropdown, opts, sel)
    end

    function Fn.isRareOrWanted(itemName)
        if State.ItemFilterMode == "All" then return true end
        if Cfg.RARE_ITEMS[itemName] then return true end
        local lower = string.lower(itemName)
        return string.find(lower, "arrow") or string.find(lower, "mask")
            or string.find(lower, "diary") or string.find(lower, "roka")
            or string.find(lower, "orb") or string.find(lower, "saint")
    end

    local cachedMapItems, lastMapItemScanAt = nil, 0
    function Fn.scanMapItems(force)
        local nowScan = os.clock()
        if not force and cachedMapItems and (nowScan - lastMapItemScanAt) < 0.50 then
            return cachedMapItems
        end
        local list, seen = {}, {}
        local function addCandidate(obj, name, pos, handle, prompt)
            local key = prompt or obj
            if seen[key] or not pos then return end
            seen[key] = true
            if obj then seen[obj] = true end
            table.insert(list, { Obj = obj, Name = name or "Item", Pos = pos, Handle = handle, Prompt = prompt })
        end
        for _, obj in ipairs(VfxFolder:GetChildren()) do
            local isTool = obj:IsA("Tool")
            local prompt = isTool and obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                or (obj:IsA("BasePart") and obj:FindFirstChildOfClass("ProximityPrompt"))
                or ((obj:IsA("Model") or obj:IsA("Folder")) and obj:FindFirstChildWhichIsA("ProximityPrompt", true))
            if isTool or prompt then
                local handle = isTool and (obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart"))
                    or (obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart"))
                local pos = handle and handle.Position or (obj:IsA("Model") and obj:GetPivot().Position)
                if prompt or isTool then addCandidate(obj, obj.Name, pos, handle, prompt) end
            end
        end
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:IsA("Tool") then
                local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
                local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                if handle then addCandidate(obj, obj.Name, handle.Position, handle, prompt) end
            end
        end
        for key, info in pairs(TrackedItems) do
            if info.Prompt and info.Prompt.Parent then
                local pPart = info.Prompt:FindFirstAncestorWhichIsA("BasePart")
                local pos = (pPart and pPart.Position) or (info.CFrame and info.CFrame.Position)
                addCandidate(info.Obj or pPart or info.Prompt.Parent, info.Name, pos, pPart, info.Prompt)
            else
                TrackedItems[key] = nil
            end
        end
        cachedMapItems = list
        lastMapItemScanAt = nowScan
        return list
    end

    function Fn.collectItem(itemData)
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp or not itemData or not itemData.Pos then return false end
        State.CollectingItem = true
        pcall(function()
            Fn.teleportTo(itemData.Pos, 1.5)
            task.wait(0.22)
            local prompt = itemData.Prompt
            if (not prompt or not prompt.Parent) and itemData.Obj and itemData.Obj.Parent then
                prompt = itemData.Obj:FindFirstChildWhichIsA("ProximityPrompt", true)
            end
            if prompt and prompt.Parent then
                Fn.triggerPrompt(prompt, itemData.Pos)
            end
            if itemData.Handle and itemData.Handle.Parent and firetouchinterest then
                local touch = itemData.Handle:FindFirstChildOfClass("TouchTransmitter")
                if touch then
                    pcall(firetouchinterest, hrp, itemData.Handle, 0)
                    task.wait(0.05)
                    pcall(firetouchinterest, hrp, itemData.Handle, 1)
                end
            end
            local waitEnd = os.clock() + 0.35
            while os.clock() < waitEnd and prompt and prompt.Parent do task.wait(0.05) end
        end)
        State.CollectingItem = false
        return true
    end

    function Fn.updateItemESP(items)
        local activeSet = {}
        for _, it in ipairs(items or {}) do
            if it.Obj then activeSet[it.Obj] = true end
        end
        for _, folder in ipairs({ VfxFolder, workspace }) do
            for _, obj in ipairs(folder:GetChildren()) do
                if (folder == VfxFolder or obj:IsA("Tool")) and (not State.ItemESP or not activeSet[obj]) then
                    local hl = obj:FindFirstChild("SR_ItemHL")
                    local bb = obj:FindFirstChild("SR_ItemBB")
                    if hl then hl:Destroy() end
                    if bb then bb:Destroy() end
                end
            end
        end
        if not State.ItemESP then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        for _, it in ipairs(items) do
            if it.Obj and it.Obj.Parent and it.Handle then
                if not it.Obj:FindFirstChild("SR_ItemHL") then
                    local hl = Instance.new("Highlight")
                    hl.Name = "SR_ItemHL"
                    hl.Adornee = it.Obj
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillColor = Color3.fromRGB(255, 210, 75)
                    hl.FillTransparency = 0.4
                    hl.OutlineColor = Color3.new(1, 1, 1)
                    hl.Parent = it.Obj
                end
                local bb = it.Obj:FindFirstChild("SR_ItemBB")
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "SR_ItemBB"
                    bb.Adornee = it.Handle
                    bb.Size = UDim2.fromOffset(140, 32)
                    bb.StudsOffset = Vector3.new(0, 2.5, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = it.Obj
                    local tl = Instance.new("TextLabel", bb)
                    tl.Name = "Txt"
                    tl.Size = UDim2.fromScale(1, 1)
                    tl.BackgroundTransparency = 1
                    tl.Font = Enum.Font.GothamBold
                    tl.TextSize = 12
                    tl.TextColor3 = Color3.fromRGB(255, 225, 110)
                    tl.TextStrokeTransparency = 0.2
                end
                local dist = hrp and math.floor((it.Pos - hrp.Position).Magnitude) or 0
                bb.Txt.Text = string.format("%s [%dm]", it.Name, dist)
            end
        end
    end

    local lastItemSig = ""
    local currentItemsCache = {}
    function Fn.refreshItemList(force)
        local items = Fn.scanMapItems()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        table.sort(items, function(a, b)
            if not hrp then return a.Name < b.Name end
            return (a.Pos - hrp.Position).Magnitude < (b.Pos - hrp.Position).Magnitude
        end)

        local sigParts = { State.ItemFilterMode, tostring(#items) }
        for _, it in ipairs(items) do
            table.insert(sigParts, it.Name .. "@" .. math.floor(it.Pos.X) .. "," .. math.floor(it.Pos.Z))
        end
        local sig = table.concat(sigParts, "|")

        if not force and sig == lastItemSig then
            if #items > 0 then
                local lines = {}
                for _, it in ipairs(currentItemsCache) do
                    local dist = hrp and math.floor((it.Pos - hrp.Position).Magnitude) or 0
                    table.insert(lines, string.format("%s%s — %d studs", it.Name, Fn.isRareOrWanted(it.Name) and " ★" or "", dist))
                end
                if itemsPara and itemsPara.SetDesc then
                    pcall(function() itemsPara:SetDesc(table.concat(lines, "\n")) end)
                end
            end
            return
        end
        lastItemSig = sig
        currentItemsCache = items
        table.clear(itemTitleToData)

        if #items == 0 then
            if itemsPara and itemsPara.SetDesc then
                pcall(function() itemsPara:SetDesc("No Items Found (Enable Auto Collect to grab drops)") end)
            end
            setDropdownSafe(itemsDropdown, { "No Items Found" }, "No Items Found")
            selectedItemTitle = nil
            return
        end
        local lines, opts = {}, {}
        for idx, it in ipairs(items) do
            local dist = hrp and math.floor((it.Pos - hrp.Position).Magnitude) or 0
            local star = Fn.isRareOrWanted(it.Name) and " ★" or ""
            local title = string.format("#%d %s%s (%dm)", idx, it.Name, star, dist)
            table.insert(lines, title)
            itemTitleToData[title] = it
            table.insert(opts, { Title = title, Desc = string.format("%d studs", dist) })
        end
        if itemsPara and itemsPara.SetDesc then
            pcall(function() itemsPara:SetDesc(table.concat(lines, "\n")) end)
        end
        if not (selectedItemTitle and itemTitleToData[selectedItemTitle]) then
            selectedItemTitle = opts[1].Title
        end
        setDropdownSafe(itemsDropdown, opts, selectedItemTitle)
    end
end

-- ==========================================
-- TAB 8: PRIORITY SYSTEM (Single-Page Hold & Drag Animated Cards, ZERO Dropdowns)
-- ==========================================
do
    local PRIO_META = {
        CollectRare  = { Title = "Collect Items",           Desc = "Auto pick up dropped rare / map items",    Accent = Color3.fromRGB(56, 189, 248) },
        ShamrockPots = { Title = "Shamrock Pots",           Desc = "Hunt spawned Gold / Rainbow Shamrock Pots", Accent = Color3.fromRGB(52, 211, 153) },
        DailyQuests  = { Title = "Daily Quests",            Desc = "Auto complete doable Guide Book tasks",    Accent = Color3.fromRGB(251, 191, 36) },
        BossHunter   = { Title = "Boss Hunter",             Desc = "Hunt Over Heaven & Johnny world bosses",   Accent = Color3.fromRGB(248, 113, 113) },
        AutoRaid     = { Title = "Auto Raid",               Desc = "Enter & clear selected Lair automatically", Accent = Color3.fromRGB(168, 85, 247) },
        CharaQuest   = { Title = "Chara Quest",             Desc = "Run Determination questline steps",        Accent = Color3.fromRGB(244, 63, 94) },
        AutoFarm     = { Title = "Auto Farm (Quest / Mob)", Desc = "Farm active Quest or selected Mob list",   Accent = Color3.fromRGB(99, 102, 241) },
    }
    local DEFAULT_ORDER = { "CollectRare", "ShamrockPots", "DailyQuests", "BossHunter", "AutoRaid", "CharaQuest", "AutoFarm" }

    local origCF = priorityTab.UIElements.ContainerFrame
    origCF:SetAttribute("SR_NoCompact", true)
    origCF.ScrollingEnabled = false
    origCF.AutomaticCanvasSize = Enum.AutomaticSize.None
    origCF.CanvasSize = UDim2.new(0, 0, 0, 0)
    local cfPad = origCF:FindFirstChildOfClass("UIPadding")
    if cfPad then
        cfPad.PaddingTop = UDim.new(0, 10)
        cfPad.PaddingBottom = UDim.new(0, 10)
        cfPad.PaddingLeft = UDim.new(0, 12)
        cfPad.PaddingRight = UDim.new(0, 12)
    end
    local oldLayout = origCF:FindFirstChildOfClass("UIListLayout")
    if oldLayout then oldLayout:Destroy() end

    local prioHost = Instance.new("Frame")
    prioHost.Name = "PrioritySingleHost"
    prioHost.Size = UDim2.fromScale(1, 1)
    prioHost.BackgroundTransparency = 1
    prioHost.Parent = origCF
    task.defer(function()
        for _, ch in ipairs(origCF:GetChildren()) do
            if ch ~= prioHost and ch:IsA("GuiObject") then ch.Visible = false end
        end
    end)

    -- Compact Top Status Bar (1 clean bar, no clutter)
    local topBar = Instance.new("Frame")
    topBar.Name = "PrioStatusBar"
    topBar.Size = UDim2.new(1, 0, 0, 44)
    topBar.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    topBar.BackgroundTransparency = 0.08
    topBar.BorderSizePixel = 0
    topBar.Parent = prioHost
    Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)
    local tbStroke = Instance.new("UIStroke")
    tbStroke.Color = Color3.new(1, 1, 1)
    tbStroke.Transparency = 0.90
    tbStroke.Parent = topBar

    local statusDot = Instance.new("Frame")
    statusDot.Size = UDim2.fromOffset(10, 10)
    statusDot.Position = UDim2.new(0, 14, 0.5, -5)
    statusDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
    statusDot.BorderSizePixel = 0
    statusDot.Parent = topBar
    Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

    local statusTextLbl = Instance.new("TextLabel")
    statusTextLbl.Size = UDim2.new(1, -135, 0, 18)
    statusTextLbl.Position = UDim2.fromOffset(32, 6)
    statusTextLbl.BackgroundTransparency = 1
    statusTextLbl.Font = Enum.Font.GothamBold
    statusTextLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusTextLbl.TextTruncate = Enum.TextTruncate.AtEnd
    statusTextLbl.Text = "Status: Idle"
    statusTextLbl.TextColor3 = Color3.fromRGB(241, 245, 249)
    statusTextLbl.TextSize = 13
    statusTextLbl.Parent = topBar

    local hintLbl = Instance.new("TextLabel")
    hintLbl.Size = UDim2.new(1, -135, 0, 14)
    hintLbl.Position = UDim2.fromOffset(32, 24)
    hintLbl.BackgroundTransparency = 1
    hintLbl.Font = Enum.Font.Gotham
    hintLbl.TextXAlignment = Enum.TextXAlignment.Left
    hintLbl.Text = "Hold & drag cards up/down to reorder (#1 Highest) · Always active"
    hintLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
    hintLbl.TextSize = 11
    hintLbl.Parent = topBar

    local resetBtn = Instance.new("TextButton")
    resetBtn.Size = UDim2.fromOffset(82, 28)
    resetBtn.Position = UDim2.new(1, -92, 0.5, -14)
    resetBtn.BackgroundColor3 = Color3.fromRGB(33, 40, 56)
    resetBtn.BorderSizePixel = 0
    resetBtn.Font = Enum.Font.GothamSemibold
    resetBtn.Text = "Reset Order"
    resetBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
    resetBtn.TextSize = 11
    resetBtn.AutoButtonColor = false
    resetBtn.Parent = topBar
    Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0, 7)
    local rbStroke = Instance.new("UIStroke")
    rbStroke.Color = Color3.new(1, 1, 1)
    rbStroke.Transparency = 0.88
    rbStroke.Parent = resetBtn
    local rbScale = Instance.new("UIScale", resetBtn)

    resetBtn.MouseEnter:Connect(function()
        TweenService:Create(resetBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(48, 58, 82) }):Play()
    end)
    resetBtn.MouseLeave:Connect(function()
        TweenService:Create(resetBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(33, 40, 56) }):Play()
    end)
    resetBtn.MouseButton1Click:Connect(function()
        rbScale.Scale = 0.92
        TweenService:Create(rbScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        State.PriorityOrder = { table.unpack(DEFAULT_ORDER) }
        if Fn.refreshPriorityList then Fn.refreshPriorityList() end
        Fn.scheduleAutoSave()
    end)

    UI.PrioritySubLabel = makeTextProxy(function(s)
        statusTextLbl.Text = s
        local isIdle = string.find(string.lower(s), "idle", 1, true) ~= nil
        local dotCol = isIdle and Color3.fromRGB(100, 116, 139) or Color3.fromRGB(52, 211, 153)
        TweenService:Create(statusDot, TweenInfo.new(0.22), { BackgroundColor3 = dotCol }):Play()
    end, "Status: Idle")

    -- Single Draggable Cards Scroll Container
    local CARD_H = 44
    local CARD_GAP = 5
    local STEP_H = CARD_H + CARD_GAP

    local dragScroll = Instance.new("ScrollingFrame")
    dragScroll.Name = "PriorityDragScroll"
    dragScroll.Size = UDim2.new(1, 0, 1, -54)
    dragScroll.Position = UDim2.fromOffset(0, 54)
    dragScroll.BackgroundTransparency = 1
    dragScroll.BorderSizePixel = 0
    dragScroll.ScrollBarThickness = 3
    dragScroll.ScrollBarImageColor3 = Color3.fromRGB(148, 163, 184)
    dragScroll.ScrollBarImageTransparency = 0.45
    dragScroll.ElasticBehavior = Enum.ElasticBehavior.Never
    dragScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    dragScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    dragScroll.ScrollingDirection = Enum.ScrollingDirection.Y
    dragScroll.Parent = prioHost

    local cardsHost = Instance.new("Frame")
    cardsHost.Name = "PriorityCardsHost"
    cardsHost.Size = UDim2.new(1, -6, 0, 0)
    cardsHost.AutomaticSize = Enum.AutomaticSize.Y
    cardsHost.BackgroundTransparency = 1
    cardsHost.Parent = dragScroll
    local hostPad = Instance.new("UIPadding")
    hostPad.PaddingTop = UDim.new(0, 2)
    hostPad.PaddingBottom = UDim.new(0, 6)
    hostPad.PaddingLeft = UDim.new(0, 2)
    hostPad.PaddingRight = UDim.new(0, 2)
    hostPad.Parent = cardsHost
    local hostLayout = Instance.new("UIListLayout")
    hostLayout.SortOrder = Enum.SortOrder.LayoutOrder
    hostLayout.FillDirection = Enum.FillDirection.Vertical
    hostLayout.Padding = UDim.new(0, CARD_GAP)
    hostLayout.Parent = cardsHost

    local prioEntries = {}
    local draggingEntry = nil
    local dragPointerY = nil
    local dragGhost = nil

    local function destroyDragGhost()
        if dragGhost and dragGhost.Parent then dragGhost:Destroy() end
        dragGhost = nil
    end

    local function createDragGhost(rank, title, accentCol, pos)
        destroyDragGhost()
        local g = Instance.new("Frame")
        g.Name = "SR_PrioGhost"
        g.Size = UDim2.fromOffset(290, 42)
        g.AnchorPoint = Vector2.new(0.5, 0.5)
        g.Position = UDim2.fromOffset(pos.X, pos.Y)
        g.BackgroundColor3 = Color3.fromRGB(28, 35, 52)
        g.BackgroundTransparency = 0.06
        g.BorderSizePixel = 0
        g.ZIndex = 80
        Instance.new("UICorner", g).CornerRadius = UDim.new(0, 10)
        local gs = Instance.new("UIStroke")
        gs.Color = accentCol or Color3.fromRGB(96, 165, 250)
        gs.Thickness = 1.6
        gs.Transparency = 0.1
        gs.Parent = g
        local gl = Instance.new("TextLabel")
        gl.Size = UDim2.new(1, -20, 1, 0)
        gl.Position = UDim2.fromOffset(10, 0)
        gl.BackgroundTransparency = 1
        gl.Font = Enum.Font.GothamBold
        gl.Text = string.format("≡   #%d   %s", rank, title)
        gl.TextColor3 = Color3.fromRGB(248, 250, 252)
        gl.TextSize = 13
        gl.TextXAlignment = Enum.TextXAlignment.Left
        gl.ZIndex = 81
        gl.Parent = g
        local gsc = Instance.new("UIScale", g)
        gsc.Scale = 0.88
        TweenService:Create(gsc, TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
        g.Parent = UI.ScreenGui
        dragGhost = g
    end

    local function syncEntryRanks(movedEntry)
        for i, ent in ipairs(prioEntries) do
            local changed = (ent.Index ~= i)
            ent.Index = i
            ent.Row.LayoutOrder = i
            if ent.RankLbl then
                ent.RankLbl.Text = "#" .. tostring(i)
                local rankCol = (i == 1) and Color3.fromRGB(250, 204, 21)
                    or ((i <= 3) and Color3.fromRGB(96, 165, 250) or Color3.fromRGB(148, 163, 184))
                ent.RankLbl.TextColor3 = rankCol
            end
            if changed then
                if ent.RankScale then
                    ent.RankScale.Scale = 1.24
                    TweenService:Create(ent.RankScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
                if ent ~= movedEntry and ent.BodyWrap then
                    local origPos = ent.BodyWrap.Position
                    ent.BodyWrap.Position = UDim2.fromOffset(origPos.X.Offset + 12, origPos.Y.Offset)
                    TweenService:Create(ent.BodyWrap, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                        Position = origPos,
                    }):Play()
                end
            end
        end
        if dragGhost and movedEntry then
            local meta = PRIO_META[movedEntry.Key]
            local gl = dragGhost:FindFirstChildOfClass("TextLabel")
            if gl then
                gl.Text = string.format("≡   #%d   %s", movedEntry.Index, meta and meta.Title or movedEntry.Key)
            end
        end
    end

    local function reorderToPointerY(y)
        if not draggingEntry or #prioEntries < 2 then return end
        local listTopY = cardsHost.AbsolutePosition.Y + 2
        local targetIdx = math.clamp(math.floor((y - listTopY) / STEP_H) + 1, 1, #prioEntries)
        local curIdx = draggingEntry.Index
        if targetIdx == curIdx then return end
        local dir = (targetIdx > curIdx) and 1 or -1
        for i = curIdx, targetIdx - dir, dir do
            local j = i + dir
            State.PriorityOrder[i], State.PriorityOrder[j] = State.PriorityOrder[j], State.PriorityOrder[i]
            prioEntries[i], prioEntries[j] = prioEntries[j], prioEntries[i]
        end
        syncEntryRanks(draggingEntry)
    end

    local function stopPrioAutoScroll()
        if Conns.prioAutoScroll then
            Conns.prioAutoScroll:Disconnect()
            Conns.prioAutoScroll = nil
        end
    end

    local function startPrioAutoScroll()
        if Conns.prioAutoScroll then return end
        Conns.prioAutoScroll = RunService.RenderStepped:Connect(function(dt)
            if not draggingEntry or not dragPointerY or not dragScroll.Parent then
                stopPrioAutoScroll()
                return
            end
            local absY = dragScroll.AbsolutePosition.Y
            local winH = dragScroll.AbsoluteWindowSize.Y
            local maxCanvas = math.max(0, dragScroll.AbsoluteCanvasSize.Y - winH)
            if maxCanvas > 0 then
                local speed = 0
                if dragPointerY < absY + 34 then
                    speed = -340
                elseif dragPointerY > (absY + winH - 34) then
                    speed = 340
                end
                if speed ~= 0 then
                    local nextY = math.clamp(dragScroll.CanvasPosition.Y + speed * dt, 0, maxCanvas)
                    dragScroll.CanvasPosition = Vector2.new(0, nextY)
                    reorderToPointerY(dragPointerY)
                end
            end
        end)
    end

    if Conns.prioDragMove then Conns.prioDragMove:Disconnect() end
    stopPrioAutoScroll()
    if Conns.prioDragEnd then Conns.prioDragEnd:Disconnect() end

    Conns.prioDragMove = UserInputService.InputChanged:Connect(function(inp)
        if not draggingEntry then return end
        if inp.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        dragPointerY = inp.Position.Y
        if dragGhost then
            dragGhost.Position = UDim2.fromOffset(inp.Position.X, inp.Position.Y)
        end
        reorderToPointerY(inp.Position.Y)
    end)

    Conns.prioDragEnd = UserInputService.InputEnded:Connect(function(inp)
        if not draggingEntry then return end
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            local ent = draggingEntry
            draggingEntry = nil
            dragPointerY = nil
            stopPrioAutoScroll()
            dragScroll.ScrollingEnabled = true
            destroyDragGhost()
            if ent.Row and ent.Row.Parent then
                local isOn = (State.PriorityActive[ent.Key] == true)
                TweenService:Create(ent.Row, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundColor3 = isOn and Color3.fromRGB(22, 27, 39) or Color3.fromRGB(16, 19, 28),
                    BackgroundTransparency = isOn and 0.06 or 0.22,
                }):Play()
                if ent.Stroke then
                    TweenService:Create(ent.Stroke, TweenInfo.new(0.18), {
                        Transparency = isOn and 0.45 or 0.88,
                    }):Play()
                end
                if ent.Scale then
                    TweenService:Create(ent.Scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end
            Fn.scheduleAutoSave()
        end
    end)

    local function setCardToggleVisual(ent, on, animate)
        local meta = PRIO_META[ent.Key]
        local accent = (meta and meta.Accent) or Color3.fromRGB(59, 130, 246)
        local trackCol = on and Color3.fromRGB(37, 99, 235) or Color3.fromRGB(45, 52, 68)
        local thumbPos = on and UDim2.new(1, -20, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)
        local cardBg = on and Color3.fromRGB(22, 27, 39) or Color3.fromRGB(16, 19, 28)
        local cardTr = on and 0.06 or 0.25
        local strokeCol = on and accent or Color3.new(1, 1, 1)
        local strokeTr = on and 0.48 or 0.90
        local titleCol = on and Color3.fromRGB(248, 250, 252) or Color3.fromRGB(148, 163, 184)

        if animate then
            local ti = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            TweenService:Create(ent.ToggleTrack, ti, { BackgroundColor3 = trackCol }):Play()
            TweenService:Create(ent.ToggleThumb, ti, { Position = thumbPos }):Play()
            TweenService:Create(ent.Row, ti, { BackgroundColor3 = cardBg, BackgroundTransparency = cardTr }):Play()
            TweenService:Create(ent.Stroke, ti, { Color = strokeCol, Transparency = strokeTr }):Play()
            TweenService:Create(ent.TitleLbl, ti, { TextColor3 = titleCol }):Play()
        else
            ent.ToggleTrack.BackgroundColor3 = trackCol
            ent.ToggleThumb.Position = thumbPos
            ent.Row.BackgroundColor3 = cardBg
            ent.Row.BackgroundTransparency = cardTr
            ent.Stroke.Color = strokeCol
            ent.Stroke.Transparency = strokeTr
            ent.TitleLbl.TextColor3 = titleCol
        end
    end

    function Fn.refreshPriorityList()
        draggingEntry = nil
        dragPointerY = nil
        stopPrioAutoScroll()
        dragScroll.ScrollingEnabled = true
        destroyDragGhost()
        for _, ch in ipairs(cardsHost:GetChildren()) do
            if ch:IsA("GuiObject") then ch:Destroy() end
        end
        table.clear(prioEntries)

        if type(State.PriorityOrder) ~= "table" or #State.PriorityOrder == 0 then
            State.PriorityOrder = { table.unpack(DEFAULT_ORDER) }
        end
        if type(State.PriorityActive) ~= "table" then State.PriorityActive = {} end

        for idx, key in ipairs(State.PriorityOrder) do
            local meta = PRIO_META[key] or { Title = key, Desc = "Priority task", Accent = Color3.fromRGB(96, 165, 250) }
            local isOn = (State.PriorityActive[key] == true)

            local row = Instance.new("Frame")
            row.Name = "PrioCard_" .. key
            row.Size = UDim2.new(1, 0, 0, CARD_H)
            row.BackgroundColor3 = Color3.fromRGB(22, 27, 39)
            row.BackgroundTransparency = 0.06
            row.BorderSizePixel = 0
            row.LayoutOrder = idx
            row.Parent = cardsHost
            Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
            local rStroke = Instance.new("UIStroke")
            rStroke.Color = meta.Accent
            rStroke.Thickness = 1.2
            rStroke.Transparency = 0.5
            rStroke.Parent = row
            local rScale = Instance.new("UIScale", row)

            local accentStrip = Instance.new("Frame")
            accentStrip.Size = UDim2.new(0, 4, 1, -14)
            accentStrip.Position = UDim2.fromOffset(4, 7)
            accentStrip.BackgroundColor3 = meta.Accent
            accentStrip.BorderSizePixel = 0
            accentStrip.Parent = row
            Instance.new("UICorner", accentStrip).CornerRadius = UDim.new(0, 3)

            local bodyWrap = Instance.new("Frame")
            bodyWrap.Size = UDim2.new(1, -68, 1, 0)
            bodyWrap.Position = UDim2.fromOffset(10, 0)
            bodyWrap.BackgroundTransparency = 1
            bodyWrap.Parent = row

            local gripLbl = Instance.new("TextLabel")
            gripLbl.Size = UDim2.fromOffset(18, 28)
            gripLbl.Position = UDim2.new(0, 4, 0.5, -14)
            gripLbl.BackgroundTransparency = 1
            gripLbl.Font = Enum.Font.GothamBold
            gripLbl.Text = "≡"
            gripLbl.TextColor3 = Color3.fromRGB(120, 134, 158)
            gripLbl.TextSize = 15
            gripLbl.Parent = bodyWrap

            local rankBadge = Instance.new("Frame")
            rankBadge.Size = UDim2.fromOffset(30, 26)
            rankBadge.Position = UDim2.new(0, 24, 0.5, -13)
            rankBadge.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
            rankBadge.BorderSizePixel = 0
            rankBadge.Parent = bodyWrap
            Instance.new("UICorner", rankBadge).CornerRadius = UDim.new(0, 7)
            local rankScale = Instance.new("UIScale", rankBadge)

            local rankLbl = Instance.new("TextLabel")
            rankLbl.Size = UDim2.fromScale(1, 1)
            rankLbl.BackgroundTransparency = 1
            rankLbl.Font = Enum.Font.GothamBold
            rankLbl.Text = "#" .. tostring(idx)
            rankLbl.TextColor3 = (idx == 1) and Color3.fromRGB(250, 204, 21)
                or ((idx <= 3) and Color3.fromRGB(96, 165, 250) or Color3.fromRGB(148, 163, 184))
            rankLbl.TextSize = 12
            rankLbl.Parent = rankBadge

            local titleLbl = Instance.new("TextLabel")
            titleLbl.Size = UDim2.new(1, -68, 0, 18)
            titleLbl.Position = UDim2.fromOffset(62, 8)
            titleLbl.BackgroundTransparency = 1
            titleLbl.Font = Enum.Font.GothamBold
            titleLbl.TextXAlignment = Enum.TextXAlignment.Left
            titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
            titleLbl.Text = meta.Title
            titleLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
            titleLbl.TextSize = 13
            titleLbl.Parent = bodyWrap

            local descLbl = Instance.new("TextLabel")
            descLbl.Size = UDim2.new(1, -68, 0, 15)
            descLbl.Position = UDim2.fromOffset(62, 27)
            descLbl.BackgroundTransparency = 1
            descLbl.Font = Enum.Font.Gotham
            descLbl.TextXAlignment = Enum.TextXAlignment.Left
            descLbl.TextTruncate = Enum.TextTruncate.AtEnd
            descLbl.Text = meta.Desc
            descLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
            descLbl.TextSize = 11
            descLbl.Parent = bodyWrap

            -- Animated Toggle Switch on Right
            local tBtn = Instance.new("TextButton")
            tBtn.Size = UDim2.fromOffset(42, 22)
            tBtn.Position = UDim2.new(1, -54, 0.5, -11)
            tBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
            tBtn.BorderSizePixel = 0
            tBtn.Text = ""
            tBtn.AutoButtonColor = false
            tBtn.ZIndex = 4
            tBtn.Parent = row
            Instance.new("UICorner", tBtn).CornerRadius = UDim.new(1, 0)

            local thumb = Instance.new("Frame")
            thumb.Size = UDim2.fromOffset(18, 18)
            thumb.Position = UDim2.new(0, 2, 0.5, -8)
            thumb.AnchorPoint = Vector2.new(0, 0.06)
            thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            thumb.BorderSizePixel = 0
            thumb.ZIndex = 5
            thumb.Parent = tBtn
            Instance.new("UICorner", thumb).CornerRadius = UDim.new(1, 0)

            local entry = {
                Index = idx,
                Key = key,
                Row = row,
                Stroke = rStroke,
                Scale = rScale,
                BodyWrap = bodyWrap,
                RankLbl = rankLbl,
                RankScale = rankScale,
                TitleLbl = titleLbl,
                ToggleTrack = tBtn,
                ToggleThumb = thumb,
            }
            table.insert(prioEntries, entry)
            setCardToggleVisual(entry, isOn, false)

            tBtn.MouseButton1Click:Connect(function()
                if S.isSyncingUi then return end
                local nextState = not (State.PriorityActive[key] == true)
                State.PriorityActive[key] = nextState
                setCardToggleVisual(entry, nextState, true)
                Fn.scheduleAutoSave()
                if Fn.stepPrioritySystem then task.defer(Fn.stepPrioritySystem) end
            end)

            local dragHit = Instance.new("TextButton")
            dragHit.Size = UDim2.new(1, -64, 1, 0)
            dragHit.Position = UDim2.fromOffset(0, 0)
            dragHit.BackgroundTransparency = 1
            dragHit.Text = ""
            dragHit.ZIndex = 3
            dragHit.Parent = row

            dragHit.MouseEnter:Connect(function()
                if not draggingEntry then
                    TweenService:Create(rStroke, TweenInfo.new(0.14), { Transparency = 0.25 }):Play()
                end
            end)
            dragHit.MouseLeave:Connect(function()
                if not draggingEntry then
                    local onNow = (State.PriorityActive[key] == true)
                    TweenService:Create(rStroke, TweenInfo.new(0.14), { Transparency = onNow and 0.48 or 0.90 }):Play()
                end
            end)
            dragHit.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    draggingEntry = entry
                    dragPointerY = inp.Position.Y
                    dragScroll.ScrollingEnabled = false
                    startPrioAutoScroll()
                    TweenService:Create(row, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        BackgroundColor3 = Color3.fromRGB(32, 42, 68),
                        BackgroundTransparency = 0.04,
                    }):Play()
                    TweenService:Create(rStroke, TweenInfo.new(0.14), { Color = meta.Accent, Transparency = 0.1 }):Play()
                    TweenService:Create(rScale, TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.02 }):Play()
                    createDragGhost(entry.Index, meta.Title, meta.Accent, inp.Position)
                end
            end)
        end
    end
    Fn.refreshPriorityList()
end

-- ==========================================
-- TAB 8: CONFIG (Left: Private Server & Webhook | Right: System & Extras)
-- ==========================================
do
    -- Private Server (Left Column)
    local secPS = cfgL:Section({ Title = "Private Server & Webhook", Icon = "key", Opened = true, Box = true })
    local psStatusPara = secPS:Paragraph({
        Title = "Private Server Status",
        Desc = (game.PrivateServerId ~= "" and "Currently in a Private Server" or "Currently in a Public Server"),
    })
    local psKeyInput
    psKeyInput = secPS:Input({
        Title = "Private Server Key",
        Desc = "Case-sensitive 5-8 char code (e.g. PsnLH6)",
        Placeholder = "Enter Private Server Key...",
        Value = tostring(State.PrivateServerKey or ""),
        Callback = function(txt)
            if S.isSyncingUi then return end
            local cleaned = string.gsub(tostring(txt or ""), "%s+", "")
            if cleaned ~= State.PrivateServerKey then
                State.PrivateServerKey = cleaned
                Fn.scheduleAutoSave()
            end
        end,
    })

    function Fn.pressMainMenuPlay()
        local pg = LocalPlayer:FindFirstChild("PlayerGui")
        if pg then
            for _, sg in ipairs(pg:GetChildren()) do
                if sg:IsA("ScreenGui") and sg.Enabled then
                    local playBtn = sg:FindFirstChild("Play", true)
                    if playBtn and playBtn:IsA("GuiButton") and playBtn.Visible then
                        if Fn.clickGuiButton(playBtn) then return true end
                    end
                end
            end
        end
        local evs = ReplicatedStorage:FindFirstChild("Events")
        local pp = evs and evs:FindFirstChild("PressedPlay")
        if pp and pp:IsA("RemoteEvent") then
            pcall(function() pp:FireServer() end)
            return true
        end
        return false
    end

    local function setPsStatus(msg)
        if psStatusPara and psStatusPara.SetDesc then
            pcall(function() psStatusPara:SetDesc(tostring(msg)) end)
        end
    end

    function Fn.joinPrivateServer(codeOverride)
        local code = string.gsub(tostring(codeOverride or State.PrivateServerKey or ""), "%s+", "")
        if #code < 5 or #code > 8 then
            setPsStatus("Key must be 5-8 characters")
            return false
        end
        local evs = ReplicatedStorage:FindFirstChild("Events")
        local psRem = evs and evs:FindFirstChild("PrivateServer")
        if not (psRem and psRem:IsA("RemoteFunction")) then
            setPsStatus("Events.PrivateServer not found")
            return false
        end
        setPsStatus("Joining Private Server (" .. code .. ")...")
        local ok, res = pcall(psRem.InvokeServer, psRem, "Join", code)
        if ok and type(res) == "table" and res.Ok then
            setPsStatus("Teleporting to Private Server...")
            return true
        else
            local errMsg = (ok and type(res) == "table" and res.Error) or "Failed to join (invalid key / busy)"
            setPsStatus(tostring(errMsg))
            return false
        end
    end

    function Fn.getMyPrivateServerCode()
        local evs = ReplicatedStorage:FindFirstChild("Events")
        local psRem = evs and evs:FindFirstChild("PrivateServer")
        if not (psRem and psRem:IsA("RemoteFunction")) then
            setPsStatus("Events.PrivateServer not found")
            return nil
        end
        setPsStatus("Fetching your Private Server code...")
        local ok, res = pcall(psRem.InvokeServer, psRem, "Get", nil)
        if ok and type(res) == "table" and res.Code then
            State.PrivateServerKey = tostring(res.Code)
            setInputSafe(psKeyInput, State.PrivateServerKey)
            Fn.scheduleAutoSave()
            setPsStatus("Loaded your PS code: " .. State.PrivateServerKey)
            return State.PrivateServerKey
        else
            local errMsg = (ok and type(res) == "table" and res.Error) or "No owned Private Server code found"
            setPsStatus(tostring(errMsg))
            return nil
        end
    end

    secPS:Toggle({
        Title = "Auto Join Private Server",
        Desc = "Auto enter key on startup if in Public server",
        Value = State.AutoJoinPrivateServer == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoJoinPrivateServer = on
            Fn.scheduleAutoSave()
        end,
    })
    secPS:Toggle({
        Title = "Auto Press Play (Main Menu)",
        Desc = "Auto click PLAY after joining Private Server",
        Value = State.AutoPressPlay == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoPressPlay = on
            Fn.scheduleAutoSave()
        end,
    })
    secPS:Button({
        Title = "Join Private Server",
        Icon = "log-in",
        Callback = function() task.spawn(Fn.joinPrivateServer) end,
    })
    secPS:Button({
        Title = "Get My PS Code",
        Icon = "download",
        Callback = function() task.spawn(Fn.getMyPrivateServerCode) end,
    })

    task.delay(2.5, function()
        if not State.Alive then return end
        if State.AutoJoinPrivateServer and game.PrivateServerId == "" then
            local key = string.gsub(tostring(State.PrivateServerKey or ""), "%s+", "")
            if #key >= 5 and #key <= 8 then
                Fn.joinPrivateServer(key)
                return
            end
        end
        if State.AutoPressPlay and game.PrivateServerId ~= "" then
            Fn.pressMainMenuPlay()
        end
    end)

    -- Discord Webhook (Same Section for cleaner layout)
    local secWh = secPS
    local whStatusPara = secWh:Paragraph({
        Title = "Webhook Status",
        Desc = tostring(State.WebhookStatus or "Ready"),
    })
    UI.WebhookSubLabel = makeTextProxy(function(s)
        if whStatusPara and whStatusPara.SetDesc then
            pcall(function() whStatusPara:SetDesc(s) end)
        end
    end, tostring(State.WebhookStatus or "Ready"))

    local whUrlInput
    whUrlInput = secWh:Input({
        Title = "Discord Webhook URL",
        Desc = "Paste https://discord.com/api/webhooks/...",
        Placeholder = "https://discord.com/api/webhooks/...",
        Value = tostring(State.WebhookUrl or ""),
        Callback = function(txt)
            if S.isSyncingUi then return end
            local cleaned = tostring(txt or ""):match("^%s*(.-)%s*$")
            if cleaned ~= State.WebhookUrl then
                State.WebhookUrl = cleaned
                Fn.scheduleAutoSave()
            end
        end,
    })
    UI.WebhookToggle = wrapToggle(secWh:Toggle({
        Title = "Webhook Notify (Matched Roll)",
        Desc = "Only notifies when rolled Stand/Trait matches filter",
        Value = State.WebhookEnabled == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.WebhookEnabled = on
            Fn.syncAllButtons()
        end,
    }))
    secWh:Button({
        Title = "Test Webhook",
        Icon = "send",
        Callback = function()
            local data = LocalPlayer:FindFirstChild("Data")
            local stVal = data and data:FindFirstChild("Stand")
            local atVal = data and data:FindFirstChild("Attri")
            Fn.sendWebhookNotification(
                "Webhook Test",
                string.format("Connected from **StandUpRight**! Holding Stand: `%s` | Trait: `%s`",
                    tostring(stVal and stVal.Value or "None"),
                    tostring(atVal and atVal.Value or "None")),
                0x0A84FF
            )
        end,
    })
    secWh:Button({
        Title = "Clear Webhook URL",
        Icon = "trash-2",
        Callback = function()
            State.WebhookUrl = ""
            setInputSafe(whUrlInput, "")
            if UI.WebhookSubLabel then UI.WebhookSubLabel.Text = "Cleared URL" end
            Fn.scheduleAutoSave()
        end,
    })

    -- System & Extras (Right Column)
    local secSys = cfgR:Section({ Title = "System & Extras", Icon = "cpu", Opened = true, Box = true })

    local origGlobalShadows = nil
    function Fn.applyFpsBoost(enabled)
        local lighting = game:GetService("Lighting")
        pcall(function()
            if origGlobalShadows == nil then origGlobalShadows = lighting.GlobalShadows end
            lighting.GlobalShadows = enabled and false or (origGlobalShadows ~= false)
        end)
        local function muteObj(obj)
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")
                or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles")
                or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight")
                or obj:IsA("Highlight") then
                pcall(function()
                    obj.Enabled = not enabled
                    if obj:IsA("ParticleEmitter") then obj.Rate = enabled and 0 or 20 end
                end)
            elseif obj:IsA("Explosion") then
                pcall(function() obj.Visible = not enabled end)
            elseif enabled and obj:IsA("BasePart") then
                pcall(function() obj.CastShadow = false end)
            end
        end
        for _, ch in ipairs(VfxFolder:GetDescendants()) do muteObj(ch) end
    end

    function Fn.claimDailyLogin()
        local ok, res = pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local evs = ReplicatedStorage:FindFirstChild("Events")
            local rem = (mods and mods:FindFirstChild("DailyLogin")) or (evs and evs:FindFirstChild("DailyLogin"))
            if rem and rem:IsA("RemoteFunction") then
                return rem:InvokeServer("Claim")
            elseif rem and rem:IsA("RemoteEvent") then
                rem:FireServer("Claim")
                return true
            end
        end)
        UI.StatusBar.Text = ok and "Daily reward claimed!" or "Daily claim unavailable"
        return ok, res
    end

    function Fn.serverHop(lowPlayer)
        if not (game.HttpGet and TeleportService) then
            UI.StatusBar.Text = "HttpGet not supported"
            return
        end
        UI.StatusBar.Text = lowPlayer and "Searching low-player server..." or "Searching server..."
        local ok, err = pcall(function()
            local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
            local raw = game:HttpGet(url)
            local decoded = HttpService:JSONDecode(raw)
            local list = decoded and decoded.data
            if type(list) == "table" then
                local bestSrv = nil
                local bestPlayers = math.huge
                for _, srv in ipairs(list) do
                    local playing = tonumber(srv.playing or 0)
                    local maxP = tonumber(srv.maxPlayers or 0)
                    if srv.id ~= game.JobId and playing >= 1 and playing < maxP then
                        if not lowPlayer then
                            TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                            return
                        elseif playing < bestPlayers then
                            bestPlayers = playing
                            bestSrv = srv
                        end
                    end
                end
                if bestSrv then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, bestSrv.id, LocalPlayer)
                    return
                end
            end
            UI.StatusBar.Text = "No open server found"
        end)
        if not ok then UI.StatusBar.Text = "Hop failed: " .. tostring(err) end
    end

    local lastSkillTreeAt = 0
    function Fn.stepAutoSkillTree()
        if os.clock() - lastSkillTreeAt < 2.5 then return end
        lastSkillTreeAt = os.clock()
        pcall(function()
            local data = LocalPlayer:FindFirstChild("Data")
            local sp = data and data:FindFirstChild("SkillPoints")
            local folder = data and data:FindFirstChild("ChrSkillPointsFolder")
            local evs = ReplicatedStorage:FindFirstChild("Events")
            local rem = evs and evs:FindFirstChild("GetSkillTree")
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local cfgMod = mods and mods:FindFirstChild("SkillTreeConfig")
            if not (sp and tonumber(sp.Value) and sp.Value > 0 and folder and rem and cfgMod) then return end
            local cfg = require(cfgMod)
            if type(cfg) ~= "table" or type(cfg.Nodes) ~= "table" then return end
            for _, node in ipairs(cfg.Nodes) do
                if sp.Value <= 0 then break end
                if node.Key and node.Key ~= "SPTW" then
                    local owned = folder:FindFirstChild(node.Key)
                    if owned and owned.Value == false then
                        rem:FireServer(node.Key)
                        task.wait(0.08)
                    end
                end
            end
        end)
    end

    function Fn.updatePlayerESP()
        local myChar = LocalPlayer.Character
        local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local ch = plr.Character
                local hl = ch:FindFirstChild("SR_PlrHL")
                local bb = ch:FindFirstChild("SR_PlrBB")
                if not State.PlayerESP then
                    if hl then hl:Destroy() end
                    if bb then bb:Destroy() end
                else
                    local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head")
                    if hrp then
                        if not hl then
                            hl = Instance.new("Highlight")
                            hl.Name = "SR_PlrHL"
                            hl.Adornee = ch
                            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            hl.FillColor = Color3.fromRGB(255, 85, 85)
                            hl.FillTransparency = 0.65
                            hl.OutlineColor = Color3.fromRGB(255, 180, 180)
                            hl.Parent = ch
                        end
                        if not bb then
                            bb = Instance.new("BillboardGui")
                            bb.Name = "SR_PlrBB"
                            bb.Adornee = hrp
                            bb.Size = UDim2.fromOffset(140, 26)
                            bb.StudsOffset = Vector3.new(0, 3.8, 0)
                            bb.AlwaysOnTop = true
                            local lbl = Instance.new("TextLabel")
                            lbl.Name = "Lbl"
                            lbl.Size = UDim2.fromScale(1, 1)
                            lbl.BackgroundTransparency = 1
                            lbl.Font = Enum.Font.GothamBold
                            lbl.TextSize = 12
                            lbl.TextColor3 = Color3.fromRGB(255, 150, 150)
                            lbl.TextStrokeTransparency = 0.35
                            lbl.Parent = bb
                            bb.Parent = ch
                        end
                        local dist = myHrp and math.floor((hrp.Position - myHrp.Position).Magnitude) or 0
                        local lbl = bb:FindFirstChild("Lbl")
                        if lbl then lbl.Text = string.format("%s [%dm]", plr.DisplayName or plr.Name, dist) end
                    end
                end
            end
        end
    end

    function Fn.applyWalkSpeed(enabled)
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = enabled and (tonumber(State.WalkSpeed) or 32) or 16
        end
    end

    local ACC_SLOT_PRIORITY = {
        { "Lucky Shamrock Necklace", "Stand Arrow Pendant", "Autumn Leaf Scarf" },
        { "Golden Halo", "Clover Top Hat", "Pilgrim Hat", "Harvest Moon Crown" },
        { "Shamrock Cape", "Turkey Wings", "Turkey Feather Fan" },
        { "Clover Shades", "Retro Star Shades" },
        { "Leprechaun Belt" },
        { "Harvest Bracer" },
        { "Clover Spirit Pet" },
    }
    function Fn.autoEquipAccessories(force)
        local now = os.clock()
        if not force and (now - (State.LastAccEquipAt or 0)) < 2.5 then return end
        State.LastAccEquipAt = now

        local char = LocalPlayer.Character
        local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not char or not bp then return end

        local worn = {}
        for _, ch in ipairs(char:GetChildren()) do
            local accName = ch:GetAttribute("AccessoryItem")
            if accName then worn[tostring(accName)] = true end
        end

        for _, slotList in ipairs(ACC_SLOT_PRIORITY) do
            for _, itemName in ipairs(slotList) do
                if worn[itemName] then
                    break
                end
                local tool = bp:FindFirstChild(itemName)
                if tool and tool:IsA("Tool") then
                    Fn.useOwnedTool(itemName)
                    task.wait(0.15)
                    break
                end
            end
        end
    end

    local autoEquippedUmbrella = false
    function Fn.autoHoldVampireUmbrella(force)
        local now = os.clock()
        if not force and (now - (State.LastUmbrellaCheckAt or 0)) < 0.8 then return end
        State.LastUmbrellaCheckAt = now
        if State.PendingUseTool or State.AutoRoll or State.CollectingItem or State.TalkingToNpc then return end

        local data = LocalPlayer:FindFirstChild("Data")
        local specVal = data and data:FindFirstChild("Spec")
        local specStr = specVal and string.lower(tostring(specVal.Value or "")) or ""
        if not string.find(specStr, "vampire", 1, true) then
            autoEquippedUmbrella = false
            return
        end

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then return end

        local isFarmingNow = (State.PriorityWinner ~= nil)
            or State.Enabled or State.AutoLair or State.WantRaid150 or State.WantRaid250
            or State.AutoFarmPots or State.AutoDailyQuests or State.AutoCharaQuest or State.BossHunter
        local held = char:FindFirstChildOfClass("Tool")
        local holdingUmbrella = held and string.find(string.lower(held.Name), "umbrella", 1, true) ~= nil

        if not isFarmingNow then
            if autoEquippedUmbrella and holdingUmbrella then
                pcall(function() hum:UnequipTools() end)
            end
            autoEquippedUmbrella = false
            return
        end

        if holdingUmbrella then return end

        local bp = LocalPlayer:FindFirstChild("Backpack")
        if not bp then return end
        local umb = bp:FindFirstChild("Umbrella")
        if not umb then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") and string.find(string.lower(t.Name), "umbrella", 1, true) then
                    umb = t
                    break
                end
            end
        end
        if umb then
            pcall(function() hum:EquipTool(umb) end)
            autoEquippedUmbrella = true
        end
    end

    secSys:Paragraph({
        Title = "Script Version",
        Desc = string.format("%s · Build %s · by KoYoX", tostring(Cfg.VERSION or "v2.8.0"), tostring(Cfg.BUILD or "2026-12-13")),
    })
    local cfgStatusPara = secSys:Paragraph({
        Title = "Config (Auto-Save)",
        Desc = "Changes save automatically to " .. S.CONFIG_FILE,
    })
    secSys:Button({
        Title = "Save Config Now",
        Icon = "save",
        Callback = function()
            local ok = Fn.saveConfig()
            if cfgStatusPara and cfgStatusPara.SetDesc then
                pcall(function() cfgStatusPara:SetDesc(ok and "Saved!" or "Save not supported") end)
            end
        end,
    })
    secSys:Button({
        Title = "Reset Config File",
        Icon = "trash-2",
        Callback = function()
            if delfile and isfile and isfile(S.CONFIG_FILE) then pcall(delfile, S.CONFIG_FILE) end
            if cfgStatusPara and cfgStatusPara.SetDesc then
                pcall(function() cfgStatusPara:SetDesc("Reset done (re-run script)") end)
            end
        end,
    })

    UI.AfkToggle = wrapToggle(secSys:Toggle({
        Title = "Anti-AFK",
        Value = State.AntiAFK == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AntiAFK = on
            Fn.scheduleAutoSave()
        end,
    }))
    UI.FpsToggle = wrapToggle(secSys:Toggle({
        Title = "FPS Boost",
        Value = State.FpsBoost == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.FpsBoost = on
            Fn.applyFpsBoost(on)
            Fn.scheduleAutoSave()
        end,
    }))
    UI.QoLAllToggle = wrapToggle(secSys:Toggle({
        Title = "Auto QoL (All-in-One)",
        Desc = "Daily Login + Skill Tree + Open Gifts + Best Accessories + Vampire Umbrella",
        Value = (State.AutoClaimDaily == true and State.AutoSkillTree == true and State.AutoOpenGifts == true and State.AutoEquipAccessories == true and State.AutoVampireUmbrella == true),
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoClaimDaily = on
            State.AutoSkillTree = on
            State.AutoOpenGifts = on
            State.AutoEquipAccessories = on
            State.AutoVampireUmbrella = on
            Fn.scheduleAutoSave()
            if on then
                task.spawn(Fn.claimDailyLogin)
                task.spawn(Fn.stepAutoSkillTree)
                task.spawn(Fn.autoEquipAccessories, true)
                task.spawn(Fn.autoHoldVampireUmbrella, true)
            end
        end,
    }))
    secSys:Button({
        Title = "Buy Stand Storage Slot",
        Icon = "plus-circle",
        Callback = function()
            local evs = ReplicatedStorage:FindFirstChild("Events")
            local st = evs and evs:FindFirstChild("Storage")
            if st and st:IsA("RemoteEvent") then pcall(function() st:FireServer("Buy", "Stand") end) end
        end,
    })
    secSys:Button({
        Title = "Server Hop",
        Icon = "globe",
        Callback = function() task.spawn(Fn.serverHop, false) end,
    })
    secSys:Button({
        Title = "Low-Player Server Hop",
        Icon = "users",
        Callback = function() task.spawn(Fn.serverHop, true) end,
    })
    UI.PlayerESPToggle = wrapToggle(secSys:Toggle({
        Title = "Player ESP",
        Value = State.PlayerESP == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.PlayerESP = on
            Fn.scheduleAutoSave()
            Fn.updatePlayerESP()
        end,
    }))
    UI.SpeedToggle = wrapToggle(secSys:Toggle({
        Title = "WalkSpeed Boost",
        Value = State.SpeedEnabled == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.SpeedEnabled = on
            Fn.scheduleAutoSave()
            Fn.applyWalkSpeed(on)
        end,
    }))
    secSys:Slider({
        Title = "WalkSpeed Value",
        Step = 4,
        Value = { Min = 16, Max = 100, Default = tonumber(State.WalkSpeed) or 32 },
        Callback = function(v)
            if S.isSyncingUi then return end
            State.WalkSpeed = v
            Fn.scheduleAutoSave()
            if State.SpeedEnabled then Fn.applyWalkSpeed(true) end
        end,
    })
    secSys:Button({
        Title = "Unload / Destroy Script UI",
        Desc = "Cleanly disconnect listeners and close WindUI",
        Icon = "power",
        Color = Color3.fromHex("#EF4444"),
        Callback = function()
            shutdownScript()
        end,
    })
end

-- ==========================================
-- Sync All WindUI Controls With Live State
-- ==========================================
function Fn.syncAllButtons()
    withUiSync(function()
        if UI.FarmToggle then UI.FarmToggle.Set(State.Enabled, true) end
        if UI.QuestToggle then UI.QuestToggle.Set(State.QuestMode, true) end
        if UI.SkillToggle then UI.SkillToggle.Set(State.UseSkills, true) end
        if UI.HitboxToggle then UI.HitboxToggle.Set(State.HitboxEnabled, true) end
        if UI.LairToggle then UI.LairToggle.Set(State.AutoLair, true) end
        if UI.Raid150Toggle then UI.Raid150Toggle.Set((State.WantRaid150 == true) or (State.AutoLair and State.SelectedLairId == "halloween"), true) end
        if UI.Raid250Toggle then UI.Raid250Toggle.Set((State.WantRaid250 == true) or (State.AutoLair and State.SelectedLairId == "lich"), true) end
        if UI.LichMechToggle then UI.LichMechToggle.Set(State.AutoLichMechanics, true) end
        if UI.RaidSkillsToggle then UI.RaidSkillsToggle.Set(State.RaidUseSkills, true) end
        if UI.RaidQ525Toggle then UI.RaidQ525Toggle.Set(State.AutoRaidQuest525, true) end
        if UI.LifestealCToggle then UI.LifestealCToggle.Set(State.AutoLifestealC, true) end
        if UI.PotToggle then UI.PotToggle.Set(State.AutoFarmPots, true) end
        if UI.AutoStandSwitchToggle then UI.AutoStandSwitchToggle.Set(State.AutoStandSwitch, true) end
        if Fn.refreshStandSwitcherDropdowns then Fn.refreshStandSwitcherDropdowns() end
        if UI.ShamrockBuyToggle then UI.ShamrockBuyToggle.Set(State.AutoBuyShamrock, true) end
        if UI.ShamrockBuyToggleMain then UI.ShamrockBuyToggleMain.Set(State.AutoBuyShamrock, true) end
        if UI.RollToggle then UI.RollToggle.Set(State.AutoRoll, true) end
        if UI.RollStopChatToggle then UI.RollStopChatToggle.Set(State.AutoRollStopOnChat ~= false, true) end
        if UI.ItemToggle then UI.ItemToggle.Set(State.AutoCollectItems, true) end
        if UI.BossToggle then UI.BossToggle.Set(State.BossHunter, true) end
        if UI.EscapeToggle then UI.EscapeToggle.Set(State.LowHpEscape, true) end
        if UI.NoclipToggle then UI.NoclipToggle.Set(State.Noclip, true) end
        if UI.FreeNoclipToggle then UI.FreeNoclipToggle.Set(State.FreeNoclip, true) end
        if UI.CamNoclipToggle then UI.CamNoclipToggle.Set(State.CameraNoclip, true) end
        if UI.AfkToggle then UI.AfkToggle.Set(State.AntiAFK, true) end
        if UI.FpsToggle then UI.FpsToggle.Set(State.FpsBoost, true) end
        if UI.QoLAllToggle then UI.QoLAllToggle.Set(State.AutoClaimDaily and State.AutoSkillTree and State.AutoOpenGifts and State.AutoEquipAccessories and State.AutoVampireUmbrella, true) end
        if UI.AutoDailyQuestToggle then UI.AutoDailyQuestToggle.Set(State.AutoDailyQuests, true) end
        if UI.DeliveryToggle then UI.DeliveryToggle.Set(State.AutoDelivery, true) end
        if UI.CharaQuestToggle then UI.CharaQuestToggle.Set(State.AutoCharaQuest, true) end
        if UI.MarketBuyToggle then UI.MarketBuyToggle.Set(State.AutoBuyMarket, true) end
        if UI.AutoSkillTreeToggle then UI.AutoSkillTreeToggle.Set(State.AutoSkillTree, true) end
        if UI.AutoGiftToggle then UI.AutoGiftToggle.Set(State.AutoOpenGifts, true) end
        if UI.AutoAccToggle then UI.AutoAccToggle.Set(State.AutoEquipAccessories, true) end
        if UI.AutoVampireUmbrellaToggle then UI.AutoVampireUmbrellaToggle.Set(State.AutoVampireUmbrella, true) end
        if UI.PlayerESPToggle then UI.PlayerESPToggle.Set(State.PlayerESP, true) end
        if UI.SpeedToggle then UI.SpeedToggle.Set(State.SpeedEnabled, true) end
        if UI.WebhookToggle then UI.WebhookToggle.Set(State.WebhookEnabled, true) end
        if UI.RollWebhookToggle then UI.RollWebhookToggle.Set(State.WebhookEnabled, true) end

        if UI.TargetSubLabel then
            if State.QuestMode then
                local aq = Fn.getActiveKillQuest()
                UI.TargetSubLabel.Text = aq and string.format("Quest: %s (%d/%d)", aq.Primary, aq.Kills, aq.MaxKills) or "Quest Mode"
            else
                local mobs = Fn.getOrderedSelectedMobs and Fn.getOrderedSelectedMobs() or {}
                if #mobs == 0 then
                    UI.TargetSubLabel.Text = "Mob: All Mobs"
                elseif #mobs == 1 then
                    UI.TargetSubLabel.Text = "Mob: " .. mobs[1]
                else
                    UI.TargetSubLabel.Text = string.format("Multi-Mob (%d): %s", #mobs, table.concat(mobs, " -> "))
                end
            end
        end
    end)
    Fn.scheduleAutoSave()
end

-- Initial data population & live Stand/Slot change sync
pcall(function()
    local data = LocalPlayer:FindFirstChild("Data")
    if data then
        local st = data:FindFirstChild("Stand")
        local at = data:FindFirstChild("Attri")
        local storSyncSeq = 0
        local function onStorageDataChanged()
            if State.AutoRoll then
                if UI.RollPage and UI.RollPage.Visible and Fn.updateRollInfoBox then
                    task.defer(Fn.updateRollInfoBox)
                end
                return
            end
            storSyncSeq = storSyncSeq + 1
            local mySeq = storSyncSeq
            task.delay(0.30, function()
                if not State.Alive or mySeq ~= storSyncSeq or State.AutoRoll then return end
                if UI.StoragePage and UI.StoragePage.Visible and Fn.refreshStorageTab then
                    pcall(Fn.refreshStorageTab, false)
                end
                if UI.RollPage and UI.RollPage.Visible then
                    if Fn.updateRollInfoBox then pcall(Fn.updateRollInfoBox) end
                    if Fn.refreshRollStorage then pcall(Fn.refreshRollStorage) end
                end
                if UI.FarmPage and UI.FarmPage.Visible then
                    if Fn.refreshStandSwitcherDropdowns then pcall(Fn.refreshStandSwitcherDropdowns) end
                    if Fn.refreshMobList then pcall(Fn.refreshMobList) end
                end
                if UI.RaidPage and UI.RaidPage.Visible and Fn.refreshRaidSkills then
                    pcall(Fn.refreshRaidSkills)
                end
            end)
        end
        if st then Conns.storStand = st:GetPropertyChangedSignal("Value"):Connect(onStorageDataChanged) end
        if at then Conns.storAttri = at:GetPropertyChangedSignal("Value"):Connect(onStorageDataChanged) end
        for i = 1, 10 do
            local sObj = data:FindFirstChild("Slot" .. i .. "Stand")
            local aObj = data:FindFirstChild("Slot" .. i .. "Attri")
            if sObj then Conns["storS" .. i] = sObj:GetPropertyChangedSignal("Value"):Connect(onStorageDataChanged) end
            if aObj then Conns["storA" .. i] = aObj:GetPropertyChangedSignal("Value"):Connect(onStorageDataChanged) end
        end
    end
end)
if Fn.refreshStorageTab then task.defer(Fn.refreshStorageTab, true) end
if Fn.refreshMobList then task.defer(Fn.refreshMobList) end
if Fn.refreshRollStorage then task.defer(Fn.refreshRollStorage) end

-- Select first tab and unlock UI callbacks cleanly
pcall(function() farmTab:Select() end)
S.isSyncingUi = false