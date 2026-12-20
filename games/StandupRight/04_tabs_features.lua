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
-- TAB 4: SHAMROCK EVENT & GOLD POTS & LUCKY SHOP
-- ==========================================
do
    local shamrockMod
    pcall(function()
        local m = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("ShamrockEvent")
        if m then shamrockMod = require(m) end
    end)

    function Fn.formatMMSS(sec)
        sec = math.max(0, math.floor(sec))
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
        return string.format("%02d:%02d", m, s)
    end
    local formatMMSS = Fn.formatMMSS

    function Fn.getShamrockStatus()
        local active, rem = false, 0
        if shamrockMod then
            local okA, isAct = pcall(shamrockMod.Active)
            if okA and isAct then
                active = true
                local okE, endsAt = pcall(shamrockMod.EndsAt)
                if okE and type(endsAt) == "number" then rem = endsAt - os.time() end
            else
                local okN, nextAt = pcall(shamrockMod.Next)
                if okN and type(nextAt) == "number" then rem = nextAt - os.time() end
            end
        else
            local now = os.time()
            local ov = workspace:GetAttribute("ShamrockOverride")
            local sumUntil = tonumber(workspace:GetAttribute("ShamrockSummonUntil")) or 0
            if ov == true or sumUntil > now then
                active = true
                rem = sumUntil > now and (sumUntil - now) or 0
            else
                local cr = workspace:FindFirstChild("CloverRain")
                local pe = cr and cr:FindFirstChildOfClass("ParticleEmitter")
                if pe and pe.Enabled then active = true end
            end
        end
        local data = LocalPlayer:FindFirstChild("Data")
        local clovers = data and data:FindFirstChild("Clovers") and math.floor(data.Clovers.Value) or 0
        local boostUntil = data and data:FindFirstChild("CloverBoostUntil") and data.CloverBoostUntil.Value or 0
        return active, rem, clovers, (boostUntil > os.time())
    end

    function Fn.getPotPartAndPos(pot)
        if not pot then return nil, nil end
        if type(pot) == "table" and pot.IsSpawnHint then return nil, pot.Pos end
        if typeof(pot) ~= "Instance" or not pot.Parent then return nil, nil end
        local body = pot:FindFirstChild("Body")
        if body and body:IsA("BasePart") then return body, body.Position end
        if pot:IsA("BasePart") then return pot, pot.Position end
        if pot:IsA("Model") then
            local part = pot.PrimaryPart or pot:FindFirstChildWhichIsA("BasePart", true)
            return part, pot:GetPivot().Position
        end
        local part = pot:FindFirstChildWhichIsA("BasePart", true)
        return part, part and part.Position or nil
    end

    local function isStaticOrVfxPot(inst)
        if not inst or not inst:IsDescendantOf(workspace) then return true end
        local nm = inst.Name
        if nm == "LuckyGoldPot" or nm == "Gold Pot Spawn" or nm == "ShamrockPotShard"
            or nm == "ShamrockPotImpact" or nm == "ShamrockFlyingCoin" or nm == "PotDamageVfx" then
            return true
        end
        local map = workspace:FindFirstChild("Map")
        if map then
            local baseMap = map:FindFirstChild("BaseMap")
            if baseMap and inst:IsDescendantOf(baseMap) then return true end
            local npcs = map:FindFirstChild("NPCs")
            if npcs and inst:IsDescendantOf(npcs) then return true end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Character and inst:IsDescendantOf(plr.Character) then return true end
        end
        return false
    end

    local function getPotHp(pot)
        local attrHp = pot:GetAttribute("Health") or pot:GetAttribute("HP") or pot:GetAttribute("PotHealth")
        local attrMax = pot:GetAttribute("MaxHealth") or pot:GetAttribute("MaxHP")
        if type(attrHp) == "number" then return attrHp, tonumber(attrMax) end
        local hv = pot:FindFirstChild("Health") or pot:FindFirstChild("HP")
        local mv = pot:FindFirstChild("MaxHealth") or pot:FindFirstChild("MaxHP")
        if hv and (hv:IsA("NumberValue") or hv:IsA("IntValue")) then
            return hv.Value, mv and (mv:IsA("NumberValue") or mv:IsA("IntValue")) and mv.Value or nil
        end
        local hum = pot:FindFirstChildOfClass("Humanoid")
        if hum then return hum.Health, hum.MaxHealth end
        return nil, nil
    end

    local cachedShamrockPots, lastPotScanAt = nil, 0
    function Fn.invalidatePotCache()
        lastPotScanAt = 0
        cachedShamrockPots = nil
    end

    function Fn.scanShamrockPots(force)
        local nowPot = os.clock()
        if not force and cachedShamrockPots and (nowPot - lastPotScanAt) < 0.35 then
            return cachedShamrockPots
        end
        local list, seen = {}, {}
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        for i = #RespawnData.BrokenPos, 1, -1 do
            if (nowPot - RespawnData.BrokenPos[i].At) > 8 then
                table.remove(RespawnData.BrokenPos, i)
            end
        end

        local function tryAddPot(pot)
            if not pot or seen[pot] or isStaticOrVfxPot(pot) then return end
            if RespawnData.BrokenPots[pot] and (nowPot - RespawnData.BrokenPots[pot]) < 8 then return end
            seen[pot] = true
            local hp, maxHp = getPotHp(pot)
            if hp and hp <= 0 then return end
            local part, pos = Fn.getPotPartAndPos(pot)
            local hasVisiblePart = false
            if pot:IsA("Model") then
                for _, d in ipairs(pot:GetDescendants()) do
                    if d:IsA("BasePart") and d.Transparency < 0.98 then
                        hasVisiblePart = true
                        break
                    end
                end
            elseif part and part.Transparency < 0.98 then
                hasVisiblePart = true
            end
            if not hasVisiblePart then return end
            if pos then
                for _, bp in ipairs(RespawnData.BrokenPos) do
                    if (pos - bp.Pos).Magnitude < 16 then return end
                end
                table.insert(list, {
                    Pot = pot, Part = part, Pos = pos, Name = pot.Name,
                    HP = hp, MaxHP = maxHp,
                    Dist = hrp and (pos - hrp.Position).Magnitude or 0,
                    IsHint = false,
                })
            end
        end

        for _, tagName in ipairs({ "ShamrockRainbowPot", "ShamrockPot", "GoldPot", "RainbowPot" }) do
            for _, pot in ipairs(CollectionService:GetTagged(tagName)) do tryAddPot(pot) end
        end

        local function scanContainer(container, allowAnyName)
            if not container then return end
            for _, obj in ipairs(container:GetChildren()) do
                if not isStaticOrVfxPot(obj) then
                    local low = string.lower(obj.Name)
                    if obj:IsA("Model") or obj:IsA("BasePart") then
                        if allowAnyName or (string.find(low, "pot", 1, true) and not string.find(low, "potion", 1, true)) then
                            tryAddPot(obj)
                        end
                    elseif obj:IsA("Folder") and (string.find(low, "pot", 1, true) or string.find(low, "shamrock", 1, true) or string.find(low, "event", 1, true)) then
                        scanContainer(obj, string.find(low, "pot", 1, true) ~= nil)
                    end
                end
            end
        end
        scanContainer(workspace, false)
        scanContainer(VfxFolder, false)
        scanContainer(Living, false)
        local map = workspace:FindFirstChild("Map")
        if map then
            for _, ch in ipairs(map:GetChildren()) do
                if ch.Name ~= "BaseMap" and ch.Name ~= "NPCs" then
                    if ch:IsA("Folder") then
                        local low = string.lower(ch.Name)
                        scanContainer(ch, string.find(low, "pot", 1, true) ~= nil)
                    elseif not isStaticOrVfxPot(ch) and string.find(string.lower(ch.Name), "pot", 1, true) then
                        tryAddPot(ch)
                    end
                end
            end
        end

        local now = os.clock()
        local eventActive = Fn.getShamrockStatus()
        for k, sp in pairs(RespawnData.PotSpawns) do
            local alreadyStreamed = false
            for _, item in ipairs(list) do
                if (item.Pos - sp.Pos).Magnitude < 14 then
                    alreadyStreamed = true
                    break
                end
            end
            if alreadyStreamed then
                RespawnData.PotSpawns[k] = nil
            else
                if hrp and (sp.Pos - hrp.Position).Magnitude <= 45 then
                    sp.NearSince = sp.NearSince or now
                else
                    sp.NearSince = nil
                end
                local expired = (now - sp.Born) > (eventActive and 300 or 5)
                    or (sp.NearSince and (now - sp.NearSince) >= 2.0)
                if expired then
                    RespawnData.PotSpawns[k] = nil
                else
                    table.insert(list, {
                        Pot = { IsSpawnHint = true, Key = k, Pos = sp.Pos },
                        Part = nil, Pos = sp.Pos, Name = "Gold Pot (Loading)",
                        Dist = hrp and (sp.Pos - hrp.Position).Magnitude or 0, IsHint = true,
                    })
                end
            end
        end

        table.sort(list, function(a, b)
            if a.IsHint ~= b.IsHint then return not a.IsHint end
            return a.Dist < b.Dist
        end)
        cachedShamrockPots = list
        lastPotScanAt = nowPot
        return list
    end

    local potEspCache = setmetatable({}, { __mode = "k" })
    function Fn.updatePotESP(pots)
        for obj in pairs(potEspCache) do
            if not State.PotESP or not obj.Parent or not obj:IsDescendantOf(workspace) then
                if obj:FindFirstChild("SR_PotHL") then obj.SR_PotHL:Destroy() end
                if obj:FindFirstChild("SR_PotBB") then obj.SR_PotBB:Destroy() end
                potEspCache[obj] = nil
            end
        end
        if not State.PotESP then return end
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        for _, p in ipairs(pots) do
            local obj = p.Pot
            if obj and obj.Parent and p.Part then
                potEspCache[obj] = true
                if not obj:FindFirstChild("SR_PotHL") then
                    local hl = Instance.new("Highlight")
                    hl.Name = "SR_PotHL"
                    hl.Adornee = obj
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillColor = Color3.fromRGB(96, 224, 120)
                    hl.FillTransparency = 0.35
                    hl.OutlineColor = Color3.fromRGB(255, 215, 70)
                    hl.Parent = obj
                end
                local bb = obj:FindFirstChild("SR_PotBB")
                if not bb then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "SR_PotBB"
                    bb.Adornee = p.Part
                    bb.Size = UDim2.fromOffset(145, 32)
                    bb.StudsOffset = Vector3.new(0, 3.2, 0)
                    bb.AlwaysOnTop = true
                    bb.Parent = obj
                    local tl = Instance.new("TextLabel", bb)
                    tl.Name = "Txt"
                    tl.Size = UDim2.fromScale(1, 1)
                    tl.BackgroundTransparency = 1
                    tl.Font = Enum.Font.GothamBold
                    tl.TextSize = 12
                    tl.TextColor3 = Color3.fromRGB(130, 255, 145)
                    tl.TextStrokeTransparency = 0.15
                end
                local dist = hrp and math.floor((p.Pos - hrp.Position).Magnitude) or 0
                bb.Txt.Text = string.format("Gold Pot [%dm]", dist)
            end
        end
    end

    local function findLuckyNpc()
        local map = workspace:FindFirstChild("Map")
        local roots = {}
        if map and map:FindFirstChild("NPCs") then table.insert(roots, map.NPCs) end
        if map then table.insert(roots, map) end
        local namedNpc, distNpc, bestD = nil, nil, 25
        for _, root in ipairs(roots) do
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChildWhichIsA("ProximityPrompt", true) then
                    local low = string.lower(obj.Name)
                    local dAttr = string.lower(tostring(obj:GetAttribute("DialogueNpc") or ""))
                    local pr = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    local pTxt = pr and string.lower((pr.ObjectText or "") .. " " .. (pr.ActionText or "")) or ""
                    if string.find(low, "lucky", 1, true) or string.find(low, "leprechaun", 1, true)
                        or string.find(low, "clover", 1, true) or string.find(dAttr, "lucky", 1, true)
                        or string.find(pTxt, "lucky", 1, true) or string.find(pTxt, "clover", 1, true) then
                        namedNpc = obj
                        break
                    end
                    local okP, pos = pcall(function() return obj:GetPivot().Position end)
                    if okP and pos then
                        local d = (pos - Cfg.LUCKY_POS).Magnitude
                        if d < bestD then
                            bestD, distNpc = d, obj
                        end
                    end
                end
            end
            if namedNpc then break end
        end
        return namedNpc or distNpc
    end

    -- Event UI Sections (Left: Weather, Items, Spawned Pots | Right: Lucky Shop Auto-Buy)
    local secWeather = eventL:Section({ Title = "Shamrock Event & Pots", Icon = "clover", Opened = true, Box = true })
    local weatherPara = secWeather:Paragraph({
        Title = "Checking status...",
        Desc = "Pots: 0 · Clovers: 0",
    })
    secWeather:Button({
        Title = "Refresh Event & Pots",
        Icon = "refresh-cw",
        Callback = function()
            Fn.updateEventBanner()
            Fn.refreshPotList(true)
        end,
    })
    UI.PotToggle = wrapToggle(secWeather:Toggle({
        Title = "Auto Farm Pots",
        Desc = "Hunt spawned gold pots automatically",
        Value = State.AutoFarmPots == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoFarmPots = on
            State.CurrentPot = nil
            if not on then Fn.surfaceFromPot() end
            Fn.syncAllButtons()
        end,
    }))
    UI.ShamrockBuyToggleMain = wrapToggle(secWeather:Toggle({
        Title = "Auto Buy Shamrock",
        Desc = "Auto-buy selected items from Lucky NPC",
        Value = State.AutoBuyShamrock == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoBuyShamrock = on
            Fn.syncAllButtons()
            if on and not State.ShamrockShopKey and Fn.syncShamrockShop then
                Fn.syncShamrockShop()
            end
        end,
    }))
    secWeather:Toggle({
        Title = "Pot ESP",
        Desc = "Highlight spawned pots",
        Value = State.PotESP == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.PotESP = on
            Fn.updatePotESP(Fn.scanShamrockPots())
        end,
    })
    secWeather:Button({
        Title = "Warp & Talk to Lucky Shop",
        Icon = "map-pin",
        Callback = function()
            task.spawn(function()
                State.TalkingToNpc = true
                State.CurrentPot = nil
                State.CurrentTarget = nil
                if State.LastPotPos then pcall(Fn.surfaceFromPot) end
                if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
                pcall(function()
                    Fn.teleportTo(Cfg.LUCKY_POS, 2.5)
                    if workspace.StreamingEnabled then
                        pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, Cfg.LUCKY_POS, 2)
                    end
                    task.wait(0.35)
                    local bestNpc = findLuckyNpc()
                    if bestNpc then
                        local pos = bestNpc:GetPivot().Position
                        Fn.teleportTo(pos, 2.5)
                        task.wait(0.15)
                        local pr = bestNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if pr then Fn.triggerPrompt(pr, pos, true) end
                    end
                end)
                State.TalkingToNpc = false
            end)
        end,
    })

    local secEventItems = secWeather
    local tokensPara = secEventItems:Paragraph({
        Title = "Owned Event Items",
        Desc = "Weather Token: 0 · Jade Turkey: 0",
    })
    secEventItems:Button({
        Title = "Use Shamrock Weather Token",
        Icon = "cloud-rain",
        Callback = function()
            task.spawn(function() Fn.useOwnedTool("Shamrock Weather Token"); Fn.updateEventBanner() end)
        end,
    })
    secEventItems:Button({
        Title = "Use Jade Turkey",
        Icon = "feather",
        Callback = function()
            task.spawn(function() Fn.useOwnedTool("Jade Turkey"); Fn.updateEventBanner() end)
        end,
    })

    local secSpawnedPots = eventL:Section({ Title = "Spawned Pots", Icon = "coins", Opened = true, Box = true })
    local potsPara = secSpawnedPots:Paragraph({
        Title = "Active Gold Pots",
        Desc = "No Pots Spawned",
    })
    local potTitleToData = {}
    local selectedPotTitle = nil
    local potDropdown = secSpawnedPots:Dropdown({
        Title = "Select Spawned Pot",
        Desc = "Pick a pot to warp & attack",
        Values = { "No Pots Spawned" },
        Value = "No Pots Spawned",
        MenuWidth = 260,
        Callback = function(val)
            if S.isSyncingUi then return end
            selectedPotTitle = extractDropdownKey(val)
        end,
    })
    secSpawnedPots:Button({
        Title = "Attack Selected / Nearest Pot",
        Icon = "swords",
        Callback = function()
            local p = selectedPotTitle and potTitleToData[selectedPotTitle]
            if not p then
                local all = Fn.scanShamrockPots()
                p = all[1]
            end
            if p then
                State.AutoFarmPots = true
                State.CurrentPot = p.Pot
                Fn.syncAllButtons()
                Fn.teleportTo(p.Pos, 1)
            end
        end,
    })

    local lastPotSig = ""
    local currentPotsCache = {}
    function Fn.refreshPotList(force)
        local pots = Fn.scanShamrockPots()
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        local sigParts = { tostring(#pots) }
        for _, p in ipairs(pots) do
            table.insert(sigParts, string.format("%d,%d", math.floor(p.Pos.X), math.floor(p.Pos.Z)))
        end
        local sig = table.concat(sigParts, "|")

        if not force and sig == lastPotSig then
            if #pots > 0 then
                local lines = {}
                for _, p in ipairs(currentPotsCache) do
                    local _, curPos = Fn.getPotPartAndPos(p.Pot)
                    local dist = curPos and hrp and math.floor((curPos - hrp.Position).Magnitude) or math.floor(p.Dist or 0)
                    local hpTxt = p.HP and string.format("HP %d · ", math.floor(p.HP)) or ""
                    table.insert(lines, string.format("%s — %s%d studs", tostring(p.Name or "Gold Pot"), hpTxt, dist))
                end
                if potsPara and potsPara.SetDesc then
                    pcall(function() potsPara:SetDesc(table.concat(lines, "\n")) end)
                end
            end
            return
        end
        lastPotSig = sig
        currentPotsCache = pots
        table.clear(potTitleToData)

        if #pots == 0 then
            if potsPara and potsPara.SetDesc then
                pcall(function() potsPara:SetDesc("No Pots Spawned (Spawns hourly or via Weather Token)") end)
            end
            setDropdownSafe(potDropdown, { "No Pots Spawned" }, "No Pots Spawned")
            selectedPotTitle = nil
            return
        end
        local lines, opts = {}, {}
        for idx, p in ipairs(pots) do
            local hpTxt = p.HP and string.format("HP %d · ", math.floor(p.HP)) or ""
            local dist = hrp and math.floor((p.Pos - hrp.Position).Magnitude) or math.floor(p.Dist or 0)
            local sub = string.format("%s%d studs", hpTxt, dist)
            local title = string.format("#%d %s (%dm)", idx, tostring(p.Name or "Gold Pot"), dist)
            table.insert(lines, title .. " · " .. sub)
            potTitleToData[title] = p
            table.insert(opts, { Title = title, Desc = sub })
        end
        if potsPara and potsPara.SetDesc then
            pcall(function() potsPara:SetDesc(table.concat(lines, "\n")) end)
        end
        if not (selectedPotTitle and potTitleToData[selectedPotTitle]) then
            selectedPotTitle = opts[1].Title
        end
        setDropdownSafe(potDropdown, opts, selectedPotTitle)
    end

    function Fn.updateEventBanner()
        local active, rem, clovers, x2Active = Fn.getShamrockStatus()
        local potCount = #Fn.scanShamrockPots()
        local boostStr = x2Active and " · 2x Clover" or ""
        local titleStr = active
            and ("Shamrock Active" .. (rem > 0 and (" (" .. formatMMSS(rem) .. ")") or ""))
            or ("Next Shamrock: " .. (rem > 0 and formatMMSS(rem) or "Waiting"))
        local subStr = string.format("Pots: %d · Clovers: %d%s", potCount, clovers, boostStr)
        if weatherPara then
            pcall(function()
                weatherPara:SetTitle(titleStr)
                weatherPara:SetDesc(subStr)
            end)
        end
        if tokensPara and tokensPara.SetDesc then
            pcall(function()
                tokensPara:SetDesc(string.format("Shamrock Weather Token: %d · Jade Turkey: %d",
                    Fn.countOwnedTool("Shamrock Weather Token"),
                    Fn.countOwnedTool("Jade Turkey")))
            end)
        end
    end

    -- ==========================================
    -- Lucky Shop (Right Column: Auto Buy Shamrock)
    -- ==========================================
    local secLuckyShop = eventR:Section({ Title = "Lucky Shop Auto-Buy", Icon = "shopping-bag", Opened = true, Box = true })
    UI.ShamrockBuyToggle = wrapToggle(secLuckyShop:Toggle({
        Title = "Auto Buy Shamrock",
        Desc = "Auto-buy selected items when in stock",
        Value = State.AutoBuyShamrock == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoBuyShamrock = on
            Fn.syncAllButtons()
            if on and not State.ShamrockShopKey and Fn.syncShamrockShop then
                Fn.syncShamrockShop()
            end
        end,
    }))
    local shamrockShopPara = secLuckyShop:Paragraph({
        Title = "Shop: Not Synced",
        Desc = "Press Sync Lucky Shop to fetch offers",
    })
    secLuckyShop:Button({
        Title = "Sync Lucky Shop",
        Icon = "refresh-cw",
        Callback = function()
            if Fn.syncShamrockShop then Fn.syncShamrockShop() end
        end,
    })
    secLuckyShop:Button({
        Title = "Buy Now (Manual)",
        Desc = "Buy 1 affordable selected item now",
        Icon = "shopping-cart",
        Callback = function()
            if Fn.autoBuyShamrockItems then Fn.autoBuyShamrockItems(true) end
        end,
    })

    local shamrockTitleToName = {}
    local shamrockOffersDropdown = secLuckyShop:Dropdown({
        Title = "Select Lucky Shop Targets",
        Desc = "Multi-select items to auto-buy",
        Values = { "Shamrock Arrow", "Shamrock Weather Token", "Jade Turkey" },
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
                local realName = shamrockTitleToName[key] or key
                if realName and realName ~= "" then
                    newTargets[realName] = true
                end
            end
            for name, on in pairs(newTargets) do
                if on and State.ShamrockSkippedItems then State.ShamrockSkippedItems[name] = nil end
            end
            State.ShamrockBuyTargets = newTargets
            Fn.scheduleAutoSave()
        end,
    })

    local customShamrockInput
    customShamrockInput = secLuckyShop:Input({
        Title = "Add Custom Lucky Item",
        Desc = "Type exact item name and press Enter",
        Placeholder = "Item name...",
        Value = "",
        Callback = function(txt)
            if S.isSyncingUi then return end
            local raw = tostring(txt or ""):match("^%s*(.-)%s*$")
            if raw ~= "" then
                State.ShamrockBuyTargets[raw] = true
                if State.ShamrockSkippedItems then State.ShamrockSkippedItems[raw] = nil end
                setInputSafe(customShamrockInput, "")
                Fn.scheduleAutoSave()
                if Fn.refreshShamrockShop then Fn.refreshShamrockShop(true) end
            end
        end,
    })

    local function buyMatchingShamrockBatch(shamrockEvt, ignoreSkipped)
        local purchasedAny = false
        local failStreak = {}
        for _ = 1, 28 do
            if not (State.Alive and State.ShamrockShopOpen and State.ShamrockShopKey) then break end
            local _, _, clovers = Fn.getShamrockStatus()
            local picked = nil
            for _, offer in ipairs(State.ShamrockOffers) do
                local itemName = offer.Item
                local left = tonumber(offer.Left) or 0
                local price = tonumber(offer.Price) or math.huge
                local skipped = (not ignoreSkipped) and State.ShamrockSkippedItems and State.ShamrockSkippedItems[itemName]
                if itemName and State.ShamrockBuyTargets[itemName] and not skipped and left > 0 and clovers >= price then
                    picked = { Item = itemName, Left = left }
                    break
                end
            end
            if not picked then break end
            local prevClovers = clovers
            local prevLeft = picked.Left
            State.ShamrockLastBuyAt = os.clock()
            pcall(function()
                shamrockEvt:FireServer("Buy", State.ShamrockShopKey, { Amount = 1, Item = picked.Item })
            end)
            local deadline = os.clock() + 0.55
            local changed = false
            while os.clock() < deadline and State.Alive do
                task.wait(0.06)
                local _, _, nowClovers = Fn.getShamrockStatus()
                local nowLeft = prevLeft
                for _, offer in ipairs(State.ShamrockOffers) do
                    if offer.Item == picked.Item then
                        nowLeft = tonumber(offer.Left) or 0
                        break
                    end
                end
                if nowClovers < prevClovers or nowLeft < prevLeft then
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
                    State.ShamrockSkippedItems = State.ShamrockSkippedItems or {}
                    State.ShamrockSkippedItems[picked.Item] = true
                    if ignoreSkipped then break end
                end
            end
            task.wait(0.08)
        end
        return purchasedAny
    end

    function Fn.syncShamrockShop(autoBuyAfter, forceSingle)
        if State.ShamrockShopSyncing then return end
        State.ShamrockShopSyncing = true
        if Fn.refreshShamrockShop then task.defer(Fn.refreshShamrockShop) end
        task.spawn(function()
            local prevTalking = State.TalkingToNpc
            local wasPotFarming = (State.CurrentPot ~= nil or State.LastPotPos ~= nil)
            State.TalkingToNpc = true
            State.CurrentPot = nil
            State.CurrentTarget = nil
            if State.LastPotPos then pcall(Fn.surfaceFromPot) end
            if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
            task.wait(0.05)

            State.ShamrockShopOpen = false
            local syncStartedAt = os.clock()
            local myChar = LocalPlayer.Character
            local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
            local prevCF = (not wasPotFarming and not State.AutoFarmPots and myHRP and (myHRP.Position - Cfg.LUCKY_POS).Magnitude > 45) and myHRP.CFrame or nil
            pcall(function()
                Fn.teleportTo(Cfg.LUCKY_POS, 2.5)
                if workspace.StreamingEnabled then
                    pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, Cfg.LUCKY_POS, 2)
                end
                local bestNpc = nil
                for _ = 1, 10 do
                    bestNpc = findLuckyNpc()
                    if bestNpc then break end
                    if Fn.restoreNoclip then pcall(Fn.restoreNoclip) end
                    local c = LocalPlayer.Character
                    local h = c and c:FindFirstChild("HumanoidRootPart")
                    if h then
                        h.CFrame = CFrame.new(Cfg.LUCKY_POS + Vector3.new(0, 2.5, 0))
                        h.AssemblyLinearVelocity = Vector3.zero
                    end
                    task.wait(0.2)
                end
                if bestNpc then
                    local npcPos = bestNpc:GetPivot().Position
                    Fn.teleportTo(npcPos, 2.5)
                    task.wait(0.22)
                    local pr = bestNpc:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if pr then Fn.triggerPrompt(pr, npcPos, true) end
                    local waitEnd = os.clock() + 3.8
                    local retried = false
                    while os.clock() < waitEnd and State.Alive do
                        local gotPacket = (State.ShamrockLastSyncPacketAt or 0) >= syncStartedAt
                        if State.ShamrockShopOpen or (gotPacket and #State.ShamrockOffers > 0) then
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
                if State.ShamrockShopOpen and (autoBuyAfter or State.AutoBuyShamrock) then
                    local events = ReplicatedStorage:FindFirstChild("Events")
                    local shamrockEvt = events and events:FindFirstChild("Shamrock")
                    if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                        buyMatchingShamrockBatch(shamrockEvt, forceSingle == true)
                    end
                end
                local events = ReplicatedStorage:FindFirstChild("Events")
                local shamrockEvt = events and events:FindFirstChild("Shamrock")
                if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                    shamrockEvt:FireServer("Close")
                end
                State.ShamrockShopOpen = false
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
            State.ShamrockShopSyncing = false
            if Fn.refreshShamrockShop then Fn.refreshShamrockShop(true) end
        end)
    end

    function Fn.autoBuyShamrockItems(force)
        if State.ShamrockShopSyncing or State.TalkingToNpc then return false end
        if not State.ShamrockShopKey or #State.ShamrockOffers == 0 then
            if force then
                Fn.syncShamrockShop(true, true)
                return true
            end
            return false
        end
        local now = os.clock()
        if not force and (now - (State.ShamrockLastBuyAt or 0) < 4.0) then return false end

        local _, _, clovers = Fn.getShamrockStatus()
        local hasReady = false
        for _, offer in ipairs(State.ShamrockOffers) do
            local itemName = offer.Item
            local left = tonumber(offer.Left) or 0
            local price = tonumber(offer.Price) or math.huge
            local skipped = (not force) and State.ShamrockSkippedItems and State.ShamrockSkippedItems[itemName]
            if itemName and State.ShamrockBuyTargets[itemName] and not skipped and left > 0 and clovers >= price then
                hasReady = true
                break
            end
        end
        if not hasReady then return false end

        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local nearLucky = myHRP and (myHRP.Position - Cfg.LUCKY_POS).Magnitude <= 22
        if State.ShamrockShopOpen and nearLucky then
            local events = ReplicatedStorage:FindFirstChild("Events")
            local shamrockEvt = events and events:FindFirstChild("Shamrock")
            if shamrockEvt and shamrockEvt:IsA("RemoteEvent") then
                State.ShamrockLastBuyAt = now
                task.spawn(function()
                    buyMatchingShamrockBatch(shamrockEvt, force == true)
                end)
                return true
            end
        end

        State.ShamrockLastBuyAt = now
        Fn.syncShamrockShop(true, force == true)
        return true
    end

    local lastShamrockSig = ""
    function Fn.refreshShamrockShop(forceRebuild)
        local _, _, clovers = Fn.getShamrockStatus()
        local tStr, sStr
        if State.ShamrockShopSyncing then
            tStr = "Syncing with Lucky NPC..."
            sStr = string.format("Clovers: %d · Please wait...", clovers)
        elseif State.ShamrockShopKey then
            local remSec = math.max(0, math.floor((State.ShamrockNextRestock or 0) - os.time()))
            tStr = string.format("Synced (%d offers)", #State.ShamrockOffers)
            sStr = string.format("Clovers: %d · Restock: %s", clovers, remSec > 0 and formatMMSS(remSec) or "Ready")
        else
            tStr = "Shop: Not Synced"
            sStr = string.format("Clovers: %d · Press Sync Lucky Shop first", clovers)
        end
        if shamrockShopPara then
            pcall(function()
                shamrockShopPara:SetTitle(tStr)
                shamrockShopPara:SetDesc(sStr)
            end)
        end

        local sigParts = { tostring(State.ShamrockShopKey or ""), tostring(#State.ShamrockOffers) }
        for _, offer in ipairs(State.ShamrockOffers) do
            local skippedFlag = (State.ShamrockSkippedItems and State.ShamrockSkippedItems[offer.Item]) and "1" or "0"
            table.insert(sigParts, string.format("%s:%s:%s:%s:%s", tostring(offer.Item), tostring(offer.Price), tostring(offer.Left), tostring(State.ShamrockBuyTargets[offer.Item]), skippedFlag))
        end
        for name, enabled in pairs(State.ShamrockBuyTargets) do
            if enabled then table.insert(sigParts, "+" .. tostring(name)) end
        end
        local sig = table.concat(sigParts, "|")
        if not forceRebuild and sig == lastShamrockSig then return end
        lastShamrockSig = sig

        table.clear(shamrockTitleToName)
        local opts, sel, seen = {}, {}, {}
        for _, offer in ipairs(State.ShamrockOffers) do
            local name = tostring(offer.Item or "")
            if name ~= "" then
                seen[name] = true
                local price = tonumber(offer.Price) or 0
                local left = tonumber(offer.Left) or 0
                local stock = tonumber(offer.Stock) or 0
                local isSkipped = State.ShamrockSkippedItems and State.ShamrockSkippedItems[name] == true
                local sub = string.format("%d Clovers · Stock: %d/%d%s", price, left, stock, isSkipped and " · Max/Skipped" or "")
                shamrockTitleToName[name] = name
                table.insert(opts, { Title = name, Desc = sub })
                if State.ShamrockBuyTargets[name] == true then table.insert(sel, name) end
            end
        end

        local extras = {}
        for name, enabled in pairs(State.ShamrockBuyTargets) do
            if not seen[name] and enabled then
                table.insert(extras, name)
            end
        end
        table.sort(extras)
        for _, name in ipairs(extras) do
            local sub = (#State.ShamrockOffers > 0) and "Custom target (not in current offers)" or "Saved target (sync to see price)"
            shamrockTitleToName[name] = name
            table.insert(opts, { Title = name, Desc = sub })
            table.insert(sel, name)
        end
        if #opts == 0 then opts = { "Sync Lucky Shop first" } end
        setDropdownSafe(shamrockOffersDropdown, opts, sel)
    end
end

-- ==========================================
-- TAB 5: STAND STORAGE (Visual Cards + 3D Portrait + Trait Abilities)
-- ==========================================
do
    local leftSF = storageL.ScrollFrame
    local rightSF = storageR.ScrollFrame

    -- Left Column: Equipped Stand Hero Card
    local heroCard = Instance.new("Frame")
    heroCard.Name = "EquippedStandHero"
    heroCard.Size = UDim2.new(1, -4, 0, 224)
    heroCard.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    heroCard.BackgroundTransparency = 0.08
    heroCard.BorderSizePixel = 0
    heroCard.LayoutOrder = 1
    heroCard.Parent = leftSF
    local heroCorner = Instance.new("UICorner")
    heroCorner.CornerRadius = UDim.new(0, 12)
    heroCorner.Parent = heroCard
    local heroStroke = Instance.new("UIStroke")
    heroStroke.Color = Color3.fromRGB(96, 165, 250)
    heroStroke.Thickness = 1.4
    heroStroke.Transparency = 0.35
    heroStroke.Parent = heroCard

    local heroPortraitBox = Instance.new("Frame")
    heroPortraitBox.Size = UDim2.fromOffset(112, 146)
    heroPortraitBox.Position = UDim2.fromOffset(12, 12)
    heroPortraitBox.BackgroundColor3 = Color3.fromRGB(13, 16, 24)
    heroPortraitBox.BorderSizePixel = 0
    heroPortraitBox.Parent = heroCard
    local hpCorner = Instance.new("UICorner")
    hpCorner.CornerRadius = UDim.new(0, 10)
    hpCorner.Parent = heroPortraitBox
    local hpStroke = Instance.new("UIStroke")
    hpStroke.Color = Color3.fromRGB(120, 140, 180)
    hpStroke.Thickness = 1.2
    hpStroke.Transparency = 0.45
    hpStroke.Parent = heroPortraitBox

    local heroBadge = Instance.new("TextLabel")
    heroBadge.Size = UDim2.fromOffset(78, 20)
    heroBadge.Position = UDim2.fromOffset(136, 12)
    heroBadge.BackgroundColor3 = Color3.fromRGB(37, 99, 235)
    heroBadge.BackgroundTransparency = 0.15
    heroBadge.Font = Enum.Font.GothamBold
    heroBadge.Text = "EQUIPPED"
    heroBadge.TextColor3 = Color3.fromRGB(239, 246, 255)
    heroBadge.TextSize = 10
    heroBadge.Parent = heroCard
    Instance.new("UICorner", heroBadge).CornerRadius = UDim.new(0, 6)

    local heroTierBadge = Instance.new("TextLabel")
    heroTierBadge.Size = UDim2.fromOffset(82, 20)
    heroTierBadge.Position = UDim2.fromOffset(220, 12)
    heroTierBadge.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
    heroTierBadge.Font = Enum.Font.GothamBold
    heroTierBadge.Text = "Tier —"
    heroTierBadge.TextColor3 = Color3.fromRGB(226, 232, 240)
    heroTierBadge.TextSize = 10
    heroTierBadge.Visible = false
    heroTierBadge.Parent = heroCard
    Instance.new("UICorner", heroTierBadge).CornerRadius = UDim.new(0, 6)

    local heroStandName = Instance.new("TextLabel")
    heroStandName.Size = UDim2.new(1, -148, 0, 26)
    heroStandName.Position = UDim2.fromOffset(136, 36)
    heroStandName.BackgroundTransparency = 1
    heroStandName.Font = Enum.Font.GothamBold
    heroStandName.TextXAlignment = Enum.TextXAlignment.Left
    heroStandName.TextTruncate = Enum.TextTruncate.AtEnd
    heroStandName.Text = "Loading..."
    heroStandName.TextColor3 = Color3.fromRGB(248, 250, 252)
    heroStandName.TextSize = 17
    heroStandName.Parent = heroCard

    local heroRarityLbl = Instance.new("TextLabel")
    heroRarityLbl.Size = UDim2.new(1, -148, 0, 18)
    heroRarityLbl.Position = UDim2.fromOffset(136, 62)
    heroRarityLbl.BackgroundTransparency = 1
    heroRarityLbl.Font = Enum.Font.GothamSemibold
    heroRarityLbl.TextXAlignment = Enum.TextXAlignment.Left
    heroRarityLbl.Text = "Rarity: Common"
    heroRarityLbl.TextColor3 = Color3.fromRGB(203, 213, 225)
    heroRarityLbl.TextSize = 12
    heroRarityLbl.Parent = heroCard

    local heroTraitChip = Instance.new("Frame")
    heroTraitChip.Size = UDim2.new(1, -148, 0, 44)
    heroTraitChip.Position = UDim2.fromOffset(136, 86)
    heroTraitChip.BackgroundColor3 = Color3.fromRGB(26, 31, 45)
    heroTraitChip.BorderSizePixel = 0
    heroTraitChip.Parent = heroCard
    Instance.new("UICorner", heroTraitChip).CornerRadius = UDim.new(0, 8)
    local htcStroke = Instance.new("UIStroke")
    htcStroke.Color = Color3.fromRGB(250, 204, 21)
    htcStroke.Thickness = 1
    htcStroke.Transparency = 0.55
    htcStroke.Parent = heroTraitChip

    local heroTraitName = Instance.new("TextLabel")
    heroTraitName.Size = UDim2.new(1, -14, 0, 18)
    heroTraitName.Position = UDim2.fromOffset(8, 4)
    heroTraitName.BackgroundTransparency = 1
    heroTraitName.Font = Enum.Font.GothamBold
    heroTraitName.TextXAlignment = Enum.TextXAlignment.Left
    heroTraitName.TextTruncate = Enum.TextTruncate.AtEnd
    heroTraitName.Text = "Trait: None"
    heroTraitName.TextColor3 = Color3.fromRGB(250, 204, 21)
    heroTraitName.TextSize = 13
    heroTraitName.Parent = heroTraitChip

    local heroTraitMult = Instance.new("TextLabel")
    heroTraitMult.Size = UDim2.new(1, -14, 0, 16)
    heroTraitMult.Position = UDim2.fromOffset(8, 23)
    heroTraitMult.BackgroundTransparency = 1
    heroTraitMult.Font = Enum.Font.GothamSemibold
    heroTraitMult.TextXAlignment = Enum.TextXAlignment.Left
    heroTraitMult.TextTruncate = Enum.TextTruncate.AtEnd
    heroTraitMult.Text = "x1 HP · x1 DMG"
    heroTraitMult.TextColor3 = Color3.fromRGB(148, 163, 184)
    heroTraitMult.TextSize = 11
    heroTraitMult.Parent = heroTraitChip

    local heroStatsLbl = Instance.new("TextLabel")
    heroStatsLbl.Size = UDim2.new(1, -148, 0, 18)
    heroStatsLbl.Position = UDim2.fromOffset(136, 136)
    heroStatsLbl.BackgroundTransparency = 1
    heroStatsLbl.Font = Enum.Font.GothamMedium
    heroStatsLbl.TextXAlignment = Enum.TextXAlignment.Left
    heroStatsLbl.TextTruncate = Enum.TextTruncate.AtEnd
    heroStatsLbl.Text = ""
    heroStatsLbl.TextColor3 = Color3.fromRGB(165, 180, 205)
    heroStatsLbl.TextSize = 11
    heroStatsLbl.Parent = heroCard

    local heroPassiveBox = Instance.new("Frame")
    heroPassiveBox.Size = UDim2.new(1, -24, 0, 46)
    heroPassiveBox.Position = UDim2.fromOffset(12, 166)
    heroPassiveBox.BackgroundColor3 = Color3.fromRGB(14, 17, 26)
    heroPassiveBox.BorderSizePixel = 0
    heroPassiveBox.Parent = heroCard
    Instance.new("UICorner", heroPassiveBox).CornerRadius = UDim.new(0, 8)
    local hpbStroke = Instance.new("UIStroke")
    hpbStroke.Color = Color3.new(1, 1, 1)
    hpbStroke.Transparency = 0.90
    hpbStroke.Parent = heroPassiveBox

    local heroPassiveLbl = Instance.new("TextLabel")
    heroPassiveLbl.Size = UDim2.new(1, -16, 1, -8)
    heroPassiveLbl.Position = UDim2.fromOffset(8, 4)
    heroPassiveLbl.BackgroundTransparency = 1
    heroPassiveLbl.Font = Enum.Font.Gotham
    heroPassiveLbl.TextXAlignment = Enum.TextXAlignment.Left
    heroPassiveLbl.TextYAlignment = Enum.TextYAlignment.Center
    heroPassiveLbl.TextWrapped = true
    heroPassiveLbl.Text = "Trait Ability: No Trait / No Passive."
    heroPassiveLbl.TextColor3 = Color3.fromRGB(203, 213, 225)
    heroPassiveLbl.TextSize = 11
    heroPassiveLbl.Parent = heroPassiveBox

    local secStorageCtrl = storageL:Section({ Title = "Storage Overview & Actions", Icon = "layers", Opened = true, Box = true })
    if secStorageCtrl._raw and secStorageCtrl._raw.ElementFrame then
        secStorageCtrl._raw.ElementFrame.LayoutOrder = 2
    end
    local storageOverviewPara = secStorageCtrl:Paragraph({
        Title = "Slots Status",
        Desc = "Loading slots...",
    })
    secStorageCtrl:Button({
        Title = "Refresh Stand Storage",
        Icon = "refresh-cw",
        Callback = function()
            if Fn.refreshStorageTab then Fn.refreshStorageTab(true) end
            if Fn.refreshMobList then Fn.refreshMobList() end
            if Fn.refreshRollStorage then Fn.refreshRollStorage() end
        end,
    })
    secStorageCtrl:Button({
        Title = "Open Stand Roll",
        Desc = "Jump to Auto Roll Stand & Trait tab",
        Icon = "dices",
        Callback = function()
            pcall(function() Window:SelectTab(rollTab.Index) end)
        end,
    })

    -- Right Column: Slot Cards List
    local rightHeader = Instance.new("Frame")
    rightHeader.Name = "StorageSlotsHeader"
    rightHeader.Size = UDim2.new(1, -4, 0, 34)
    rightHeader.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    rightHeader.BackgroundTransparency = 0.12
    rightHeader.BorderSizePixel = 0
    rightHeader.LayoutOrder = 1
    rightHeader.Parent = rightSF
    Instance.new("UICorner", rightHeader).CornerRadius = UDim.new(0, 9)
    local rhStroke = Instance.new("UIStroke")
    rhStroke.Color = Color3.new(1, 1, 1)
    rhStroke.Transparency = 0.90
    rhStroke.Parent = rightHeader

    local rhTitle = Instance.new("TextLabel")
    rhTitle.Size = UDim2.new(0.55, 0, 1, 0)
    rhTitle.Position = UDim2.fromOffset(12, 0)
    rhTitle.BackgroundTransparency = 1
    rhTitle.Font = Enum.Font.GothamBold
    rhTitle.TextXAlignment = Enum.TextXAlignment.Left
    rhTitle.Text = "STORAGE SLOTS"
    rhTitle.TextColor3 = Color3.fromRGB(241, 245, 249)
    rhTitle.TextSize = 12
    rhTitle.Parent = rightHeader

    local rhCount = Instance.new("TextLabel")
    rhCount.Size = UDim2.new(0.45, -12, 1, 0)
    rhCount.Position = UDim2.new(0.55, 0, 0, 0)
    rhCount.BackgroundTransparency = 1
    rhCount.Font = Enum.Font.GothamSemibold
    rhCount.TextXAlignment = Enum.TextXAlignment.Right
    rhCount.Text = "Click Swap / Store"
    rhCount.TextColor3 = Color3.fromRGB(148, 163, 184)
    rhCount.TextSize = 11
    rhCount.Parent = rightHeader

    local slotsHost = Instance.new("Frame")
    slotsHost.Name = "StandSlotCardsHost"
    slotsHost.Size = UDim2.new(1, -4, 0, 0)
    slotsHost.AutomaticSize = Enum.AutomaticSize.Y
    slotsHost.BackgroundTransparency = 1
    slotsHost.LayoutOrder = 2
    slotsHost.Parent = rightSF
    local shLayout = Instance.new("UIListLayout")
    shLayout.SortOrder = Enum.SortOrder.LayoutOrder
    shLayout.FillDirection = Enum.FillDirection.Vertical
    shLayout.Padding = UDim.new(0, 8)
    shLayout.Parent = slotsHost

    local slotCardCache = {}
    local lastHeroStandKey = "__INIT__"
    local lastStorageTabSig = ""

    local function readStandPreviewMeta(standKey)
        local tpl = findStoragePreviewTemplate(standKey)
        if not tpl then return nil, "" end
        local tier = tpl:GetAttribute("StorageStat_StandTier")
        local parts = {}
        for _, k in ipairs({ "DestructivePower", "Power", "Speed", "Range", "Durability", "Persistence" }) do
            local v = tpl:GetAttribute("StorageStat_" .. k)
            if v ~= nil and tostring(v) ~= "" then
                table.insert(parts, k:gsub("Destructive", "D.") .. ": " .. tostring(v))
            end
        end
        return tier and tostring(tier) or nil, table.concat(parts, " · ")
    end

    local function getOrBuildSlotCard(slotKey, orderIdx)
        local entry = slotCardCache[slotKey]
        if entry and entry.Frame and entry.Frame.Parent then
            entry.Frame.LayoutOrder = orderIdx
            entry.Frame.Visible = true
            return entry
        end

        local card = Instance.new("Frame")
        card.Name = "Card_" .. slotKey
        card:SetAttribute("SR_NoCompact", true)
        card.Size = UDim2.new(1, 0, 0, 114)
        card.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
        card.BackgroundTransparency = 0.08
        card.BorderSizePixel = 0
        card.LayoutOrder = orderIdx
        card.Parent = slotsHost
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

        local cStroke = Instance.new("UIStroke")
        cStroke.Color = Color3.fromRGB(71, 85, 105)
        cStroke.Thickness = 1.15
        cStroke.Transparency = 0.45
        cStroke.Parent = card

        local accentBar = Instance.new("Frame")
        accentBar.Size = UDim2.new(0, 4, 1, -16)
        accentBar.Position = UDim2.fromOffset(4, 8)
        accentBar.BackgroundColor3 = Color3.fromRGB(96, 165, 250)
        accentBar.BorderSizePixel = 0
        accentBar.Parent = card
        Instance.new("UICorner", accentBar).CornerRadius = UDim.new(0, 3)

        local vpBox = Instance.new("Frame")
        vpBox.Size = UDim2.fromOffset(74, 94)
        vpBox.Position = UDim2.fromOffset(14, 10)
        vpBox.BackgroundColor3 = Color3.fromRGB(13, 16, 24)
        vpBox.BorderSizePixel = 0
        vpBox.Parent = card
        Instance.new("UICorner", vpBox).CornerRadius = UDim.new(0, 8)
        local vpStroke = Instance.new("UIStroke")
        vpStroke.Color = Color3.fromRGB(71, 85, 105)
        vpStroke.Thickness = 1
        vpStroke.Transparency = 0.5
        vpStroke.Parent = vpBox

        local topMeta = Instance.new("TextLabel")
        topMeta.Size = UDim2.new(1, -172, 0, 16)
        topMeta.Position = UDim2.fromOffset(96, 9)
        topMeta.BackgroundTransparency = 1
        topMeta.Font = Enum.Font.GothamBold
        topMeta.TextXAlignment = Enum.TextXAlignment.Left
        topMeta.TextTruncate = Enum.TextTruncate.AtEnd
        topMeta.Text = "SLOT #1"
        topMeta.TextColor3 = Color3.fromRGB(148, 163, 184)
        topMeta.TextSize = 10
        topMeta.Parent = card

        local standTitle = Instance.new("TextLabel")
        standTitle.Size = UDim2.new(1, -172, 0, 21)
        standTitle.Position = UDim2.fromOffset(96, 25)
        standTitle.BackgroundTransparency = 1
        standTitle.Font = Enum.Font.GothamBold
        standTitle.TextXAlignment = Enum.TextXAlignment.Left
        standTitle.TextTruncate = Enum.TextTruncate.AtEnd
        standTitle.Text = "Empty Slot"
        standTitle.TextColor3 = Color3.fromRGB(248, 250, 252)
        standTitle.TextSize = 14
        standTitle.Parent = card

        local traitLine = Instance.new("TextLabel")
        traitLine.Size = UDim2.new(1, -172, 0, 17)
        traitLine.Position = UDim2.fromOffset(96, 47)
        traitLine.BackgroundTransparency = 1
        traitLine.Font = Enum.Font.GothamSemibold
        traitLine.TextXAlignment = Enum.TextXAlignment.Left
        traitLine.TextTruncate = Enum.TextTruncate.AtEnd
        traitLine.Text = "No Trait · x1 HP · x1 DMG"
        traitLine.TextColor3 = Color3.fromRGB(250, 204, 21)
        traitLine.TextSize = 11
        traitLine.Parent = card

        local abilityLine = Instance.new("TextLabel")
        abilityLine.Size = UDim2.new(1, -172, 0, 38)
        abilityLine.Position = UDim2.fromOffset(96, 66)
        abilityLine.BackgroundTransparency = 1
        abilityLine.Font = Enum.Font.Gotham
        abilityLine.TextXAlignment = Enum.TextXAlignment.Left
        abilityLine.TextYAlignment = Enum.TextYAlignment.Top
        abilityLine.TextWrapped = true
        abilityLine.TextTruncate = Enum.TextTruncate.AtEnd
        abilityLine.Text = ""
        abilityLine.TextColor3 = Color3.fromRGB(186, 198, 218)
        abilityLine.TextSize = 10
        abilityLine.Parent = card

        local actBtn = Instance.new("TextButton")
        actBtn.Size = UDim2.fromOffset(64, 34)
        actBtn.Position = UDim2.new(1, -74, 0.5, -17)
        actBtn.BackgroundColor3 = Color3.fromRGB(59, 130, 246)
        actBtn.BorderSizePixel = 0
        actBtn.Font = Enum.Font.GothamBold
        actBtn.Text = "Swap"
        actBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        actBtn.TextSize = 12
        actBtn.AutoButtonColor = true
        actBtn.Parent = card
        Instance.new("UICorner", actBtn).CornerRadius = UDim.new(0, 8)

        entry = {
            Frame = card,
            Stroke = cStroke,
            AccentBar = accentBar,
            VPBox = vpBox,
            VPStroke = vpStroke,
            TopMeta = topMeta,
            StandTitle = standTitle,
            TraitLine = traitLine,
            AbilityLine = abilityLine,
            ActBtn = actBtn,
            RenderedStand = "__NONE_YET__",
            SlotKey = slotKey,
            Locked = false,
            Busy = false,
        }

        actBtn.MouseButton1Click:Connect(function()
            if entry.Locked or entry.Busy then return end
            entry.Busy = true
            local prevTxt = actBtn.Text
            actBtn.Text = "..."
            actBtn.AutoButtonColor = false
            task.spawn(function()
                pcall(Fn.switchStandSlot, entry.SlotKey)
                entry.Busy = false
                actBtn.AutoButtonColor = true
                actBtn.Text = prevTxt
                if Fn.refreshStorageTab then Fn.refreshStorageTab(true) end
                if Fn.refreshMobList then Fn.refreshMobList() end
                if Fn.refreshRollStorage then Fn.refreshRollStorage() end
                if Fn.updateRollInfoBox then Fn.updateRollInfoBox() end
            end)
        end)

        slotCardCache[slotKey] = entry
        return entry
    end

    function Fn.refreshStorageTab(forceRedraw)
        local data = LocalPlayer:FindFirstChild("Data")
        local curStand = data and data:FindFirstChild("Stand") and tostring(data.Stand.Value) or "None"
        local curAttri = data and data:FindFirstChild("Attri") and tostring(data.Attri.Value) or "None"
        if curStand == "" then curStand = "None" end
        if curAttri == "" then curAttri = "None" end

        local slots = Fn.getStandStorageSlots()
        local sigParts = { curStand, curAttri, tostring(#slots) }
        for _, sl in ipairs(slots) do
            table.insert(sigParts, string.format("%s:%s:%s:%s", sl.Key, sl.Stand, sl.Attri, tostring(sl.LockReason or "")))
        end
        local sig = table.concat(sigParts, "|")
        if not forceRedraw and sig == lastStorageTabSig then return end
        lastStorageTabSig = sig

        -- Update Left Hero Card (Equipped Stand)
        local eqDisp = Fn.getStandDisplay(curStand)
        local eqRar = (curStand ~= "None") and Fn.getStandRarity(curStand) or "None"
        local eqCol = Cfg.RARITY_COLORS[eqRar] or Color3.fromRGB(148, 163, 184)
        local eqMult, eqPassive, eqTraitCol = getTraitMeta(curAttri)
        local eqTier, eqStatsStr = readStandPreviewMeta(curStand)

        heroStroke.Color = eqCol
        hpStroke.Color = eqCol
        heroStandName.Text = (curStand == "None") and "No Stand Equipped" or eqDisp
        heroRarityLbl.Text = (curStand == "None") and "Empty Stand" or (eqRar .. " Stand")
        heroRarityLbl.TextColor3 = eqCol
        if eqTier and curStand ~= "None" then
            heroTierBadge.Text = "Tier " .. eqTier
            heroTierBadge.Visible = true
        else
            heroTierBadge.Visible = false
        end
        heroTraitName.Text = "Trait: " .. curAttri
        heroTraitName.TextColor3 = eqTraitCol
        htcStroke.Color = eqTraitCol
        heroTraitMult.Text = eqMult
        heroStatsLbl.Text = (eqStatsStr ~= "") and eqStatsStr or ("Key: " .. curStand)
        heroPassiveLbl.Text = eqPassive

        local allowPortrait = (not State.AutoRoll) and (forceRedraw == true or (UI.StoragePage and UI.StoragePage.Visible == true))
        if allowPortrait and (lastHeroStandKey ~= curStand or forceRedraw) then
            lastHeroStandKey = curStand
            renderStandPortrait(heroPortraitBox, curStand, eqDisp, eqCol)
        end

        -- Update Right Column Cards
        local usedSlots, unlockedSlots = 0, 0
        local seenCardKeys = {}
        local orderIdx = 0
        for _, slot in ipairs(slots) do
            if slot.Index <= 6 or not slot.LockReason or slot.HasValueObj then
                local isLocked = (slot.LockReason ~= nil)
                local isEmpty = (slot.Stand == "None")
                if not isLocked then
                    unlockedSlots = unlockedSlots + 1
                    if not isEmpty then usedSlots = usedSlots + 1 end
                end

                orderIdx = orderIdx + 1
                seenCardKeys[slot.Key] = true
                local card = getOrBuildSlotCard(slot.Key, orderIdx)
                card.SlotKey = slot.Key
                card.Locked = isLocked

                local rCol = isLocked and Color3.fromRGB(71, 85, 105)
                    or (isEmpty and Color3.fromRGB(100, 116, 139) or (Cfg.RARITY_COLORS[slot.Rarity] or Color3.fromRGB(96, 165, 250)))
                local slTier = (not isEmpty and not isLocked) and readStandPreviewMeta(slot.Stand) or nil
                local tMult, tPassive, tCol = getTraitMeta(slot.Attri)

                card.Stroke.Color = rCol
                card.AccentBar.BackgroundColor3 = rCol
                card.VPStroke.Color = rCol

                if isLocked then
                    card.TopMeta.Text = string.format("SLOT #%d · LOCKED (%s)", slot.Index, tostring(slot.LockReason))
                    card.TopMeta.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.StandTitle.Text = "Locked Slot"
                    card.StandTitle.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.TraitLine.Text = "Requirement: " .. tostring(slot.LockReason)
                    card.TraitLine.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.AbilityLine.Text = "Unlock this slot by leveling up or owning the Stand Slot gamepass."
                    card.ActBtn.Text = "Locked"
                    card.ActBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
                    card.ActBtn.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.ActBtn.AutoButtonColor = false
                elseif isEmpty then
                    card.TopMeta.Text = string.format("SLOT #%d · EMPTY", slot.Index)
                    card.TopMeta.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.StandTitle.Text = "Empty Storage Slot"
                    card.StandTitle.TextColor3 = Color3.fromRGB(186, 198, 218)
                    card.TraitLine.Text = "Ready to store equipped Stand"
                    card.TraitLine.TextColor3 = Color3.fromRGB(148, 163, 184)
                    card.AbilityLine.Text = (curStand == "None")
                        and "Equip a Stand first before storing into this slot."
                        or string.format("Click Store to put %s (%s) into Slot #%d.", eqDisp, curAttri, slot.Index)
                    if curStand == "None" then
                        card.Locked = true
                        card.ActBtn.Text = "Empty"
                        card.ActBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
                        card.ActBtn.TextColor3 = Color3.fromRGB(148, 163, 184)
                        card.ActBtn.AutoButtonColor = false
                    else
                        card.ActBtn.Text = "Store"
                        card.ActBtn.BackgroundColor3 = Color3.fromRGB(13, 148, 136)
                        card.ActBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                        card.ActBtn.AutoButtonColor = true
                    end
                else
                    local metaStr = string.format("SLOT #%d · %s", slot.Index, string.upper(tostring(slot.Rarity)))
                    if slTier then metaStr = metaStr .. " · " .. tostring(slTier) end
                    card.TopMeta.Text = metaStr
                    card.TopMeta.TextColor3 = rCol
                    card.StandTitle.Text = slot.Display
                    card.StandTitle.TextColor3 = Color3.fromRGB(248, 250, 252)
                    card.TraitLine.Text = string.format("%s · %s", tostring(slot.Attri), tMult)
                    card.TraitLine.TextColor3 = tCol
                    card.AbilityLine.Text = tPassive
                    if curStand == "None" then
                        card.ActBtn.Text = "Equip"
                        card.ActBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
                    else
                        card.ActBtn.Text = "Swap"
                        card.ActBtn.BackgroundColor3 = Color3.fromRGB(59, 130, 246)
                    end
                    card.ActBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                    card.ActBtn.AutoButtonColor = true
                end

                local renderKey = isLocked and "LOCKED" or slot.Stand
                if allowPortrait and card.RenderedStand ~= renderKey then
                    card.RenderedStand = renderKey
                    renderStandPortrait(card.VPBox, isLocked and "None" or slot.Stand, slot.Display, rCol)
                end
            end
        end

        for key, entry in pairs(slotCardCache) do
            if not seenCardKeys[key] and entry.Frame then
                entry.Frame.Visible = false
            end
        end

        rhCount.Text = string.format("%d / %d Used · Click Swap / Store", usedSlots, unlockedSlots)
        pcall(function()
            storageOverviewPara:SetTitle(string.format("%s · %s", (curStand == "None") and "None" or eqDisp, curAttri))
            storageOverviewPara:SetDesc(string.format("Slots Used: %d / %d unlocked\n%s", usedSlots, unlockedSlots, eqPassive))
        end)
    end
end

-- ==========================================
-- TAB 6: AUTO ROLL STAND & TRAIT
-- ==========================================
do
    local getStandDisplay = Fn.getStandDisplay
    local getStandRarity  = Fn.getStandRarity
    local standConvertFolder = ReplicatedStorage:FindFirstChild("StandNameConvert")

    local ALL_STANDS = {}
    do
        local rank = {}
        for idx, r in ipairs(Cfg.RARITY_ORDER) do rank[r] = idx end
        local seen = {}
        local function addStand(k)
            if k and k ~= "" and k ~= "None" and not seen[k] then
                seen[k] = true
                local r = getStandRarity(k)
                table.insert(ALL_STANDS, { Key = k, Display = getStandDisplay(k), Rarity = r, Rank = rank[r] or 1 })
            end
        end
        for k in pairs(Cfg.STAND_RARITIES) do addStand(k) end
        if standConvertFolder then
            for _, ch in ipairs(standConvertFolder:GetChildren()) do
                if ch:IsA("StringValue") then addStand(ch.Name) end
            end
        end
        table.sort(ALL_STANDS, function(a, b)
            if a.Rank ~= b.Rank then return a.Rank > b.Rank end
            return a.Display < b.Display
        end)
    end

    local ALL_TRAITS = {}
    local traitSeen = {}
    local boardScanned = false
    local function registerTrait(name, color, isHalloween)
        if not name or name == "" or traitSeen[name] then return end
        traitSeen[name] = true
        table.insert(ALL_TRAITS, {
            Name = name,
            Color = color or Color3.fromRGB(220, 235, 255),
            Halloween = isHalloween == true,
            Order = #ALL_TRAITS + 1,
        })
    end

    local function scanTraitBoardsInWorkspace()
        boardScanned = true
        pcall(function()
            local containers = {}
            local map = workspace:FindFirstChild("Map")
            if map then
                local fz = map:FindFirstChild("FarmZone")
                if fz and fz:FindFirstChild("Chanceboards") then table.insert(containers, fz.Chanceboards) end
                if map:FindFirstChild("Chanceboards") then table.insert(containers, map.Chanceboards) end
                for _, ch in ipairs(map:GetChildren()) do
                    if ch.Name ~= "BaseMap" and ch.Name ~= "NPCs" and ch.Name ~= "Palace" and ch.Name ~= "Heaven" then
                        local low = string.lower(ch.Name)
                        if string.find(low, "board", 1, true) or string.find(low, "chance", 1, true) or string.find(low, "attr", 1, true) then
                            table.insert(containers, ch)
                        end
                    end
                end
            end
            for _, root in ipairs(containers) do
                for _, gui in ipairs(root:GetDescendants()) do
                    if gui:IsA("SurfaceGui") then
                        local labels, isAttrBoard = {}, false
                        for _, d in ipairs(gui:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Text ~= "" then
                                table.insert(labels, d)
                                local t = d.Text
                                if string.find(t, "Daemon") or string.find(t, "Godly") or string.find(t, "Berserker")
                                    or string.find(t, "Invincible") or string.find(t, "Attribute") then
                                    isAttrBoard = true
                                end
                            end
                        end
                        if isAttrBoard then
                            for _, lbl in ipairs(labels) do
                                local nm = string.match(lbl.Text, "^%s*(.-)%s+[%d%.]+%%")
                                if nm and nm ~= "" and #nm <= 36 and not string.find(nm, "Chance") and not string.find(nm, "Reroll") then
                                    registerTrait(nm, Color3.fromRGB(255, 225, 130))
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    local attriListenerConnected = false
    function Fn.syncLiveTraits(rescanBoards)
        for _, tr in ipairs(Cfg.TRAIT_LIST) do registerTrait(tr.Name, tr.Color, false) end
        for _, tr in ipairs(Cfg.HALLOWEEN_TRAIT_LIST) do registerTrait(tr.Name, tr.Color, true) end
        for k, v in pairs(State.TargetTraits) do
            if v then registerTrait(k, Color3.fromRGB(255, 225, 130), false) end
        end
        if rescanBoards or not boardScanned then scanTraitBoardsInWorkspace() end
        pcall(function()
            local mods = ReplicatedStorage:FindFirstChild("Modules")
            local scMod = mods and mods:FindFirstChild("SkipChoices")
            local sc = scMod and require(scMod)
            if sc and type(sc.Attributes) == "table" then
                for _, item in ipairs(sc.Attributes) do
                    if type(item) == "table" and item.Name then
                        registerTrait(tostring(item.Name), item.Color)
                    end
                end
            end
        end)
        pcall(function()
            local data = LocalPlayer:FindFirstChild("Data")
            if not data then return end
            for _, ch in ipairs(data:GetChildren()) do
                local nm = string.match(ch.Name, "^Setting_SkipAttr_(.+)$")
                if nm then registerTrait(nm) end
            end
            local cur = data:FindFirstChild("Attri")
            if cur then
                if cur.Value ~= "" then registerTrait(tostring(cur.Value)) end
                if not attriListenerConnected then
                    attriListenerConnected = true
                    Conns.attriChanged = cur:GetPropertyChangedSignal("Value"):Connect(function()
                        local v = tostring(cur.Value or "")
                        if v ~= "" and v ~= "None" and not traitSeen[v] then
                            registerTrait(v, Color3.fromRGB(120, 245, 155))
                            if Fn.refreshTraitPicker then pcall(Fn.refreshTraitPicker) end
                        end
                    end)
                end
            end
            for i = 1, 10 do
                local sAt = data:FindFirstChild("Slot" .. i .. "Attri")
                if sAt and sAt.Value ~= "" then registerTrait(tostring(sAt.Value)) end
            end
        end)
    end
    Fn.syncLiveTraits(false)
    local lastSelfChatRoll = nil
    local rollActionAt = 0
    local function escapeLuaPattern(s)
        return (tostring(s or ""):gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
    end
    local selfNamePat = "^" .. escapeLuaPattern(LocalPlayer.Name) .. "%s+rolled%s+an?%s+(.-)%s+with%s+(.-)!?%s*$"
    local anyRollPat = "^%S+%s+rolled%s+an?%s+(.-)%s+with%s+(.-)!?%s*$"

    pcall(function()
        local events = ReplicatedStorage:FindFirstChild("Events")
        local chatEv = events and events:FindFirstChild("ChatMessage")
        if chatEv and chatEv:IsA("RemoteEvent") then
            Conns.chatTraitListener = chatEv.OnClientEvent:Connect(function(msg, _, _, senderName)
                if type(msg) ~= "string" or msg == "" then return end
                local plain = string.gsub(msg, "<[^>]+>", "")
                plain = string.gsub(plain, "^%s*(.-)%s*$", "%1")

                local rolledStand, rolledTrait = string.match(plain, selfNamePat)
                local isSelfRoll = (rolledStand ~= nil)
                if not isSelfRoll and type(senderName) == "string" and senderName == LocalPlayer.Name then
                    rolledStand, rolledTrait = string.match(plain, anyRollPat)
                    if rolledStand then isSelfRoll = true end
                end

                local _, anyTrait = string.match(plain, anyRollPat)
                local found = rolledTrait or anyTrait
                    or string.match(plain, "[Ww]ith the (.-) [Aa]ttribute")
                    or string.match(plain, "[Ww]ith (.-) [Aa]ttribute")
                    or string.match(plain, "[Aa]ttribute:%s*([^|%]\r\n]+)")
                if found then
                    found = string.gsub(found, "^%s*(.-)%s*$", "%1")
                    found = string.gsub(found, "[!.]+$", "")
                    if found ~= "" and found ~= "None" and #found <= 36 and not traitSeen[found] then
                        registerTrait(found, Color3.fromRGB(120, 245, 155))
                        if Fn.refreshTraitPicker then pcall(Fn.refreshTraitPicker) end
                    end
                end

                if isSelfRoll and rolledTrait then
                    rolledTrait = string.gsub(rolledTrait, "^%s*(.-)%s*$", "%1")
                    rolledTrait = string.gsub(rolledTrait, "[!.]+$", "")
                    lastSelfChatRoll = {
                        Time = os.clock(),
                        Stand = rolledStand,
                        Trait = rolledTrait,
                        Raw = plain,
                    }
                end
            end)
        end
    end)

    -- Roll UI Sections (Left: Auto Roll Controls & Storage | Right: Searchable Target Filters)
    local secRollCtrl = rollL:Section({ Title = "Auto Roll Controls", Icon = "dices", Opened = true, Box = true })
    local rollInfoPara = secRollCtrl:Paragraph({
        Title = "Stand: None · None",
        Desc = "Arrow: 0 · Roka: 0 · AttrTk: 0 · Ready",
    })
    local confirmRerollPara = secRollCtrl:Paragraph({
        Title = "Confirm Reroll Guard",
        Desc = "Inactive (holding unmatched Stand/Trait)",
    })
    local pendingConfirmRoll = false

    local startRollLoop
    local function checkCurrentMatch()
        local data = LocalPlayer:FindFirstChild("Data")
        local standVal = data and data:FindFirstChild("Stand")
        local attriVal = data and data:FindFirstChild("Attri")
        if not standVal or not attriVal then return false, "None", "None" end
        local curStand, curAttri = standVal.Value, attriVal.Value
        local standOk = (curStand ~= "None") and (State.TargetStands[curStand] == true or State.TargetRarities[getStandRarity(curStand)] == true)
        local traitOk = false
        if curStand ~= "None" and curAttri and curAttri ~= "" then
            if State.TargetTraits[curAttri] == true then
                traitOk = true
            else
                local low = string.lower(curAttri)
                for k, v in pairs(State.TargetTraits) do
                    if v == true and string.lower(k) == low then traitOk = true; break end
                end
            end
        end
        if State.RollStopMode == "AndRoka" then
            return (standOk and traitOk), curStand, curAttri
        elseif State.RollStopMode == "AndToken" then
            return (standOk and (traitOk or not next(State.TargetTraits))), curStand, curAttri
        elseif State.RollStopMode == "OnlyStand" then
            return standOk, curStand, curAttri
        end
        return (standOk or traitOk), curStand, curAttri
    end

    local rollToggle = secRollCtrl:Toggle({
        Title = "Auto Roll",
        Desc = "Auto use Arrow + Rokakaka based on the Stop Condition below",
        Value = State.AutoRoll == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            if on then
                local matched, curStand, curAttri = checkCurrentMatch()
                if matched then
                    State.AutoRoll = false
                    pendingConfirmRoll = true
                    if confirmRerollPara then
                        pcall(function()
                            confirmRerollPara:SetTitle("Confirm Reroll? Holding Match!")
                            confirmRerollPara:SetDesc(string.format("Holding %s · %s — Click 'Confirm Reroll Anyway' below to proceed", getStandDisplay(curStand), tostring(curAttri)))
                        end)
                    end
                    State.RollStatusMsg = "Confirm reroll?"
                    Fn.syncAllButtons()
                    Fn.updateRollInfoBox()
                    return
                end
                pendingConfirmRoll = false
                if confirmRerollPara then
                    pcall(function()
                        confirmRerollPara:SetTitle("Confirm Reroll Guard")
                        confirmRerollPara:SetDesc("Rolling...")
                    end)
                end
                State.AutoRoll = true
                State.RollStatusMsg = "Starting..."
                Fn.syncAllButtons()
                Fn.updateRollInfoBox()
                startRollLoop()
            else
                pendingConfirmRoll = false
                if confirmRerollPara then
                    pcall(function()
                        confirmRerollPara:SetTitle("Confirm Reroll Guard")
                        confirmRerollPara:SetDesc("Stopped")
                    end)
                end
                State.AutoRoll = false
                State.RollStatusMsg = "Stopped"
                Fn.syncAllButtons()
                Fn.updateRollInfoBox()
            end
        end,
    })
    UI.RollToggle = wrapToggle(rollToggle)

    secRollCtrl:Button({
        Title = "Confirm Reroll Anyway",
        Desc = "Override match protection when Auto Roll asks confirmation",
        Icon = "alert-triangle",
        Callback = function()
            if not pendingConfirmRoll then return end
            pendingConfirmRoll = false
            if confirmRerollPara then
                pcall(function()
                    confirmRerollPara:SetTitle("Confirm Reroll Guard")
                    confirmRerollPara:SetDesc("Rerolling confirmed!")
                end)
            end
            State.AutoRoll = true
            State.RollStatusMsg = "Rerolling..."
            Fn.syncAllButtons()
            Fn.updateRollInfoBox()
            startRollLoop()
        end,
    })
    secRollCtrl:Button({
        Title = "Cancel Pending Reroll",
        Icon = "x-circle",
        Callback = function()
            pendingConfirmRoll = false
            State.AutoRoll = false
            State.RollStatusMsg = "Cancelled"
            if confirmRerollPara then
                pcall(function()
                    confirmRerollPara:SetTitle("Confirm Reroll Guard")
                    confirmRerollPara:SetDesc("Cancelled")
                end)
            end
            Fn.syncAllButtons()
            Fn.updateRollInfoBox()
        end,
    })

    local STOP_MODE_DESC = {
        Or        = "Stop immediately when either Stand OR Trait matches",
        AndRoka   = "Both Stand + Trait must match (auto-Rokakaka Mythical+ with wrong Trait)",
        AndToken  = "Keep target Stand, then roll Trait with Attr Token until matched",
        OnlyStand = "Match Stand / Rarity only (ignore Trait)",
    }
    local stopModeSel
    stopModeSel = addSegmentedSelector(secRollCtrl, "Stop Condition", STOP_MODE_DESC[State.RollStopMode or "Or"] or STOP_MODE_DESC.Or, {
        { Key = "Or",        Label = "Either (OR)" },
        { Key = "AndRoka",   Label = "Both (Auto Roka)" },
        { Key = "AndToken",  Label = "Stand + Roll Trait" },
        { Key = "OnlyStand", Label = "Stand Only" },
    }, State.RollStopMode or "Or", function(stopKey)
        State.RollStopMode = stopKey
        if stopModeSel and stopModeSel.SetDesc then
            stopModeSel:SetDesc(STOP_MODE_DESC[stopKey] or STOP_MODE_DESC.Or)
        end
        Fn.scheduleAutoSave()
    end)

    local arrowOpts = {}
    for _, arr in ipairs(Cfg.ARROW_CHOICES) do
        local short = arr:gsub(" Arrow", "")
        table.insert(arrowOpts, { Key = arr, Label = short })
    end
    addSegmentedSelector(secRollCtrl, "Arrow Type", "Select Arrow type used with Rokakaka", arrowOpts, State.SelectedArrow or Cfg.ARROW_CHOICES[1], function(arrKey)
        State.SelectedArrow = arrKey
        Fn.scheduleAutoSave()
        Fn.updateRollInfoBox()
    end)
    UI.RollStopChatToggle = wrapToggle(secRollCtrl:Toggle({
        Title = "Stop on Chat Broadcast",
        Desc = "Auto-stop when the game broadcasts a rare roll in chat (Either mode)",
        Value = State.AutoRollStopOnChat ~= false,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.AutoRollStopOnChat = (on == true)
            Fn.scheduleAutoSave()
            Fn.syncAllButtons()
        end,
    }))
    UI.RollWebhookToggle = wrapToggle(secRollCtrl:Toggle({
        Title = "Webhook Notify (On Match)",
        Desc = "Send Discord webhook when Stand/Trait matches",
        Value = State.WebhookEnabled == true,
        Callback = function(on)
            if S.isSyncingUi then return end
            State.WebhookEnabled = on
            Fn.syncAllButtons()
        end,
    }))

    -- Target Rarities / Stands / Traits (Right Column: Multi-Dropdowns with Search Bar)
    local secRollTargets = rollR:Section({ Title = "Target Filters (Searchable Multi-Select)", Icon = "filter", Opened = true, Box = true })

    local rarityDropdown = secRollTargets:Dropdown({
        Title = "Target Rarities",
        Desc = "Stop on any Stand matching these Rarities",
        Values = Cfg.RARITY_ORDER,
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 240,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local newMap = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local k = extractDropdownKey(item)
                if k and k ~= "" then newMap[k] = true end
            end
            State.TargetRarities = newMap
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    local standTitleToKey = {}
    local standDropdown = secRollTargets:Dropdown({
        Title = "Target Stands",
        Desc = "Search & multi-select target Stands",
        Values = { "Loading..." },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 280,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local newMap = {}
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local k = standTitleToKey[extractDropdownKey(item)] or extractDropdownKey(item)
                if k and k ~= "" then newMap[k] = true end
            end
            State.TargetStands = newMap
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    local defaultTraitDropdown = secRollTargets:Dropdown({
        Title = "Target Traits (Default + Live)",
        Desc = "Search & multi-select target Attributes/Traits",
        Values = { "Godly" },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 280,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local hwSet = {}
            for _, tr in ipairs(ALL_TRAITS) do
                if tr.Halloween then hwSet[tr.Name] = true end
            end
            local newMap = {}
            for name, v in pairs(State.TargetTraits) do
                if v and hwSet[name] then newMap[name] = true end
            end
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local nm = extractDropdownKey(item)
                if nm and nm ~= "" then newMap[nm] = true end
            end
            State.TargetTraits = newMap
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    local halloweenTraitDropdown = secRollTargets:Dropdown({
        Title = "Halloween Traits (Pumpkinheart Shard)",
        Desc = "Search & multi-select Halloween Shard traits",
        Values = { "Headless Horseman" },
        Value = {},
        Multi = true,
        AllowNone = true,
        SearchBarEnabled = true,
        MenuWidth = 280,
        Callback = function(selectedList)
            if S.isSyncingUi then return end
            local hwSet = {}
            for _, tr in ipairs(ALL_TRAITS) do
                if tr.Halloween then hwSet[tr.Name] = true end
            end
            local newMap = {}
            for name, v in pairs(State.TargetTraits) do
                if v and not hwSet[name] then newMap[name] = true end
            end
            for _, item in ipairs(type(selectedList) == "table" and selectedList or {}) do
                local nm = extractDropdownKey(item)
                if nm and nm ~= "" then newMap[nm] = true end
            end
            State.TargetTraits = newMap
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    secRollTargets:Button({
        Title = "Select Top Rare Traits",
        Desc = "Select all top passive / mythic traits (Default + Halloween)",
        Icon = "star",
        Callback = function()
            table.clear(State.TargetTraits)
            for _, nm in ipairs(Cfg.TOP_RARE_TRAITS) do
                State.TargetTraits[nm] = true
            end
            Fn.refreshTraitPicker()
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    local customTraitInput
    customTraitInput = secRollTargets:Input({
        Title = "Add Custom Trait",
        Desc = "Add any undiscovered trait name to targets",
        Placeholder = "Type trait name...",
        Value = "",
        Callback = function(txt)
            if S.isSyncingUi then return end
            local raw = string.gsub(tostring(txt or ""), "^%s*(.-)%s*$", "%1")
            if raw == "" then return end
            registerTrait(raw, Color3.fromRGB(255, 225, 130))
            State.TargetTraits[raw] = true
            setInputSafe(customTraitInput, "")
            Fn.refreshTraitPicker()
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    secRollTargets:Button({
        Title = "Clear All Stand/Rarity/Trait Targets",
        Icon = "trash-2",
        Callback = function()
            table.clear(State.TargetStands)
            table.clear(State.TargetRarities)
            table.clear(State.TargetTraits)
            Fn.refreshRarityChips()
            Fn.refreshStandPicker()
            Fn.refreshTraitPicker()
            Fn.updateRollInfoBox()
            Fn.scheduleAutoSave()
        end,
    })

    -- Stand Storage Quick Link (Left Column)
    local secRollStorage = rollL:Section({ Title = "Stand Storage", Icon = "archive", Opened = false, Box = true })
    local rollStoragePara = secRollStorage:Paragraph({
        Title = "Equipped Stand",
        Desc = "Loading...",
    })
    secRollStorage:Button({
        Title = "Open Stand Storage (Cards)",
        Desc = "View 3D previews, trait passives & swap slots",
        Icon = "external-link",
        Callback = function()
            pcall(function() Window:SelectTab(storageTab.Index) end)
            if Fn.refreshStorageTab then task.defer(Fn.refreshStorageTab, true) end
        end,
    })
    secRollStorage:Button({
        Title = "Refresh Storage",
        Icon = "refresh-cw",
        Callback = function()
            if Fn.refreshStorageTab then Fn.refreshStorageTab(true) end
            Fn.refreshRollStorage()
        end,
    })

    function Fn.refreshRarityChips()
        local sel = {}
        for _, r in ipairs(Cfg.RARITY_ORDER) do
            if State.TargetRarities[r] == true then table.insert(sel, r) end
        end
        setDropdownSafe(rarityDropdown, Cfg.RARITY_ORDER, sel)
    end

    function Fn.refreshStandPicker()
        table.clear(standTitleToKey)
        local opts, sel = {}, {}
        for _, st in ipairs(ALL_STANDS) do
            local title = string.format("%s [%s]", st.Display, st.Rarity)
            standTitleToKey[title] = st.Key
            table.insert(opts, title)
            if State.TargetStands[st.Key] == true then table.insert(sel, title) end
        end
        setDropdownSafe(standDropdown, opts, sel)
    end

    function Fn.refreshTraitPicker()
        local defOpts, defSel = {}, {}
        local hwOpts, hwSel = {}, {}
        for _, tr in ipairs(ALL_TRAITS) do
            if tr.Halloween == true then
                table.insert(hwOpts, tr.Name)
                if State.TargetTraits[tr.Name] == true then table.insert(hwSel, tr.Name) end
            else
                table.insert(defOpts, tr.Name)
                if State.TargetTraits[tr.Name] == true then table.insert(defSel, tr.Name) end
            end
        end
        setDropdownSafe(defaultTraitDropdown, defOpts, defSel)
        setDropdownSafe(halloweenTraitDropdown, hwOpts, hwSel)
    end

    local function rebuildStorageSection()
        Fn.buildStorageSnapshot(rollStoragePara)
        if UI.StoragePage and UI.StoragePage.Visible and Fn.refreshStorageTab then
            Fn.refreshStorageTab(false)
        end
    end
    Fn.refreshRollStorage = rebuildStorageSection

    function Fn.updateRollInfoBox()
        local data = LocalPlayer:FindFirstChild("Data")
        local stVal = data and data:FindFirstChild("Stand") and data.Stand.Value or "None"
        local atVal = data and data:FindFirstChild("Attri") and data.Attri.Value or "None"
        local stDisp = getStandDisplay(stVal)
        local stRar = (stVal ~= "None") and (" (" .. getStandRarity(stVal) .. ")") or ""
        if rollInfoPara then
            pcall(function()
                rollInfoPara:SetTitle(string.format("%s%s · %s", stDisp, stRar, tostring(atVal)))
                rollInfoPara:SetDesc(string.format("Arrow: %d · Roka: %d · AttrTk: %d · %s",
                    Fn.countOwnedTool(State.SelectedArrow), Fn.countOwnedTool("Rokakaka"),
                    Fn.countOwnedTool("Enchanted Attribute Token"), State.RollStatusMsg))
            end)
        end
    end

    local function hasAnyStandTarget()
        for _, v in pairs(State.TargetStands) do if v then return true end end
        for _, v in pairs(State.TargetRarities) do if v then return true end end
        return false
    end
    local function hasAnyTraitTarget()
        for _, v in pairs(State.TargetTraits) do if v then return true end end
        return false
    end
    local function isStandMatched(standKey)
        if not standKey or standKey == "" or standKey == "None" then return false end
        if State.TargetStands[standKey] then return true end
        return State.TargetRarities[getStandRarity(standKey)] == true
    end
    local function isTraitMatched(attri)
        if not attri or attri == "" then return false end
        if State.TargetTraits[attri] == true then return true end
        local low = string.lower(attri)
        for k, v in pairs(State.TargetTraits) do
            if v == true and string.lower(k) == low then return true end
        end
        return false
    end
    local function setAutoRollState(enabled, msg)
        local wasActive = (State.AutoRoll == true)
        State.AutoRoll = enabled
        if msg then State.RollStatusMsg = msg end
        Fn.syncAllButtons()
        Fn.updateRollInfoBox()
        if not enabled and wasActive then
            task.defer(function()
                if Fn.refreshRollStorage then pcall(Fn.refreshRollStorage) end
                if UI.StoragePage and UI.StoragePage.Visible and Fn.refreshStorageTab then pcall(Fn.refreshStorageTab, true) end
                if UI.FarmPage and UI.FarmPage.Visible and Fn.refreshStandSwitcherDropdowns then pcall(Fn.refreshStandSwitcherDropdowns) end
                if UI.RaidPage and UI.RaidPage.Visible and Fn.refreshRaidSkills then pcall(Fn.refreshRaidSkills) end
            end)
        end
    end
    local function waitValueChange(valObj, oldVal, timeout)
        local deadline = os.clock() + (timeout or 3.5)
        while State.Alive and State.AutoRoll and os.clock() < deadline do
            if valObj.Value ~= oldVal then return true end
            task.wait(0.08)
        end
        return valObj.Value ~= oldVal
    end

    local function waitRollReplication(standVal, oldStand, attriVal)
        local changed = waitValueChange(standVal, oldStand, 3.8)
        if not changed or not State.Alive or not State.AutoRoll then return changed end
        local attrDeadline = os.clock() + 0.65
        while State.Alive and State.AutoRoll and os.clock() < attrDeadline do
            local v = tostring(attriVal.Value or "")
            if v ~= "" then break end
            task.wait(0.06)
        end
        task.wait(0.25)
        return true
    end
    local function hasRecentChatRoll()
        if State.AutoRollStopOnChat == false or rollActionAt <= 0 or not lastSelfChatRoll then
            return nil
        end
        if lastSelfChatRoll.Time >= (rollActionAt - 0.1) then
            return lastSelfChatRoll
        end
        return nil
    end

    local function validateStandRollTargets()
        local mode = State.RollStopMode or "Or"
        if mode == "Or" then
            if not (hasAnyStandTarget() or hasAnyTraitTarget()) then
                return false, "Select Stand or Trait target"
            end
        elseif mode == "AndRoka" then
            if not hasAnyStandTarget() then
                return false, "Select Stand or Rarity target"
            end
            if not hasAnyTraitTarget() then
                return false, "Select Trait target (AND+Roka)"
            end
        else
            if not hasAnyStandTarget() then
                return false, "Select Stand or Rarity target"
            end
        end
        return true, nil
    end

    -- Returns: action ("stop" | "roll_trait" | "continue"), reason, statusText
    local function evaluateStandRollOutcome(curStand, curAttri, skipInitialMatch)
        if skipInitialMatch or not curStand or curStand == "None" then
            return "continue"
        end
        local mode = State.RollStopMode or "Or"
        local standOk = isStandMatched(curStand)
        local traitOk = isTraitMatched(curAttri)
        local disp = getStandDisplay(curStand)

        if mode == "Or" then
            if standOk or traitOk then
                local why = (standOk and traitOk and "OR: Stand + Trait") or (standOk and "OR: Stand / Rarity") or ("OR: Trait (" .. tostring(curAttri) .. ")")
                return "stop", why, string.format("Got %s / %s!", disp, tostring(curAttri))
            end
            local chatHit = hasRecentChatRoll()
            if chatHit then
                return "stop", "Chat Broadcast: " .. tostring(chatHit.Raw), string.format("Chat Roll: %s / %s!", disp, tostring(curAttri))
            end
            return "continue"
        elseif mode == "AndRoka" then
            if standOk and traitOk then
                return "stop", "Stand + Trait (AND+Roka)", string.format("Got %s · %s!", disp, tostring(curAttri))
            end
            return "continue"
        elseif mode == "AndToken" then
            if standOk then
                if hasAnyTraitTarget() and not traitOk then
                    return "roll_trait"
                end
                local why = hasAnyTraitTarget() and "Stand + Trait (AND)" or "Stand / Rarity"
                return "stop", why, string.format("Got %s / %s!", disp, tostring(curAttri))
            end
            return "continue"
        else -- "OnlyStand"
            if standOk then
                return "stop", "Stand Only", "Got " .. disp
            end
            return "continue"
        end
    end

    local rollLoopRunning = false
    startRollLoop = function()
        if rollLoopRunning then return end
        rollLoopRunning = true
        lastSelfChatRoll = nil
        rollActionAt = 0
        task.spawn(function()
            local skipInitialMatch = true
            while State.Alive and State.AutoRoll do
                local okR, errR = pcall(function()
                    if Fn.isInLair() then
                        State.RollStatusMsg = "Paused inside Raid"
                        skipInitialMatch = false
                        Fn.updateRollInfoBox()
                        task.wait(1)
                        return
                    end
                    local data = LocalPlayer:FindFirstChild("Data")
                    local standVal = data and data:FindFirstChild("Stand")
                    local attriVal = data and data:FindFirstChild("Attri")
                    if not standVal or not attriVal then
                        setAutoRollState(false, "Data Stand/Attri not found")
                        return
                    end
                    local curStand, curAttri = standVal.Value, attriVal.Value

                    local validT, targetErr = validateStandRollTargets()
                    if not validT then setAutoRollState(false, targetErr); return end
                    local outcome, why, statusTxt = evaluateStandRollOutcome(curStand, curAttri, skipInitialMatch)
                    if outcome == "stop" then
                        Fn.notifyMatchedStandRoll(curStand, getStandDisplay(curStand), getStandRarity(curStand), curAttri, tostring(State.SelectedArrow), why)
                        setAutoRollState(false, statusTxt); return
                    elseif outcome == "roll_trait" then
                        if Fn.countOwnedTool("Enchanted Attribute Token") == 0 then
                            setAutoRollState(false, "Got Stand (Out of Attr Token)"); return
                        end
                        State.RollStatusMsg = "Got Stand, rolling trait..."
                        skipInitialMatch = false
                        rollActionAt = os.clock()
                        Fn.updateRollInfoBox()
                        Fn.useOwnedTool("Enchanted Attribute Token")
                        waitValueChange(attriVal, curAttri, 3.2)
                        task.wait(0.4)
                    elseif curStand == "None" then
                        if Fn.countOwnedTool(State.SelectedArrow) == 0 then setAutoRollState(false, "Out of " .. State.SelectedArrow); return end
                        State.RollStatusMsg = "Using " .. State.SelectedArrow .. "..."
                        skipInitialMatch = false
                        rollActionAt = os.clock()
                        Fn.updateRollInfoBox()
                        Fn.useOwnedTool(State.SelectedArrow)
                        waitRollReplication(standVal, curStand, attriVal)
                        task.wait(0.2)
                    else
                        -- Final safety check right before consuming Rokakaka
                        curStand, curAttri = standVal.Value, attriVal.Value
                        local preOutcome, preWhy, preTxt = evaluateStandRollOutcome(curStand, curAttri, skipInitialMatch)
                        if preOutcome == "stop" or preOutcome == "roll_trait" then
                            if preOutcome == "stop" then
                                Fn.notifyMatchedStandRoll(curStand, getStandDisplay(curStand), getStandRarity(curStand), curAttri, tostring(State.SelectedArrow), preWhy or "Pre-Roka Guard")
                                setAutoRollState(false, preTxt or string.format("Saved %s / %s!", getStandDisplay(curStand), tostring(curAttri)))
                            end
                            return
                        end
                        if Fn.countOwnedTool("Rokakaka") == 0 then setAutoRollState(false, "Out of Rokakaka"); return end
                        State.RollStatusMsg = "Using Rokakaka..."
                        skipInitialMatch = false
                        Fn.updateRollInfoBox()
                        Fn.useOwnedTool("Rokakaka")
                        waitValueChange(standVal, curStand, 3.8)
                        task.wait(0.45)
                    end
                    skipInitialMatch = false
                    Fn.updateRollInfoBox()
                end)
                if not okR then
                    setAutoRollState(false, "Err: " .. tostring(errR))
                    break
                end
                task.wait(0.15)
            end
            rollLoopRunning = false
        end)
    end
end
