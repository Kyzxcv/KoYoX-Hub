--====================================================================
--  KOYOX WINDUI ADAPTER v2.0 | Kuromi Velvet Edition
--  Bridges WindUI / RVXWindow modules (Module.Init(Window, WindUI))
--  directly into KoYoX_UI.lua (4 Live Themes, Horizontal Scroll Tabs,
--  Music Player + Auto-Mute BGM, Animated Dropdowns, Restore Bubble)
--====================================================================

local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn, err = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            else
                warn("[KoYoX WindAdapter] KoYoX_UI load error: " .. tostring(res))
            end
        else
            warn("[KoYoX WindAdapter] KoYoX_UI compile error: " .. tostring(err))
        end
    end
end

local Adapter = {}

local ICON_MAP = {
    ship = "globe", boat = "globe", coins = "sparkle", farm = "bolt",
    fish = "sparkle", sword = "bolt", shield = "shield", eye = "eye",
    settings = "gear", gear = "gear", home = "home", user = "user",
    player = "user", map = "pin", pin = "pin", car = "bolt",
    music = "music", star = "star", zap = "bolt", target = "pin",
    flame = "bolt", heart = "heart", code = "code", info = "info",
    boss = "alert", shop = "star", gun = "bolt", combat = "bolt",
}

local function mapIcon(name)
    if type(name) ~= "string" then return "sparkle" end
    local lo = string.lower(name)
    if KoYoXUI and KoYoXUI.Icons and KoYoXUI.Icons[lo] then return lo end
    for k, v in pairs(ICON_MAP) do
        if lo:find(k, 1, true) then return v end
    end
    return "sparkle"
end

function Adapter.Create(opts)
    assert(KoYoXUI ~= nil, "[KoYoX WindAdapter] Missing KoYoX/KoYoX_UI.lua!")
    opts = opts or {}

    local Win = KoYoXUI.CreateWindow({
        GuiName      = opts.GuiName or "KoYoX_Adapted_UI",
        Title        = opts.Title or "KOYOX SCRIPT",
        Subtitle     = opts.Subtitle or "VELVET EDITION",
        Version      = opts.Version or "v1.0",
        Badge        = opts.Badge or "VELVET",
        BubbleTag    = opts.BubbleTag or opts.Title or "KOYOX",
        Width        = opts.Width or 920,
        Height       = opts.Height or 596,
        Splash       = opts.Splash ~= false,
        DisplayOrder = opts.DisplayOrder or 100048,
    })

    local T = Win.Theme
    local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
    local Bold, Medium, Black = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.GothamBlack

    local navItems = {}
    local tabCount = 0

    local function wrapTab(page, title, iconName)
        tabCount = tabCount + 1
        local myIdx = tabCount
        table.insert(navItems, {
            icon = mapIcon(iconName),
            label = tostring(title or ("Tab " .. tostring(myIdx))),
            tabIndex = myIdx,
            onClick = function() Win.SwitchTab(myIdx) end,
        })

        local TabAPI = {}

        function TabAPI:Section(cfg)
            local t = (type(cfg) == "table") and (cfg.Title or cfg.Name or "SECTION") or tostring(cfg or "SECTION")
            page:Section(string.upper(tostring(t)))
            return TabAPI
        end

        function TabAPI:Toggle(cfg)
            cfg = cfg or {}
            local titleTxt = tostring(cfg.Title or cfg.Name or "Toggle")
            local initVal = (cfg.Value ~= nil) and (cfg.Value == true) or (cfg.Default == true)
            local cb = cfg.Callback
            local h = page:Toggle(titleTxt, initVal, function(v)
                if type(cb) == "function" then cb(v) end
            end)
            local obj = { Value = initVal }
            function obj:Set(v) obj.Value = (v == true); h.Set(v) end
            function obj:SetValue(v) obj.Value = (v == true); h.Set(v) end
            function obj:Get() return h.Get() end
            return obj
        end

        function TabAPI:Slider(cfg)
            cfg = cfg or {}
            local titleTxt = tostring(cfg.Title or cfg.Name or "Slider")
            local valTbl = (type(cfg.Value) == "table") and cfg.Value or cfg
            local minV = tonumber(valTbl.Min or cfg.Min) or 0
            local maxV = tonumber(valTbl.Max or cfg.Max) or 100
            local defV = tonumber(valTbl.Default or cfg.Default or minV) or minV
            local suf  = tostring(cfg.Suffix or "")
            local cb   = cfg.Callback
            page:Slider(titleTxt, minV, maxV, defV, suf, function(v)
                if type(cb) == "function" then cb(v) end
            end)
            return { Set = function() end, SetValue = function() end }
        end

        function TabAPI:Dropdown(cfg)
            cfg = cfg or {}
            local titleTxt = tostring(cfg.Title or cfg.Name or "Select")
            local vals = cfg.Values or cfg.Options or {}
            local defV = cfg.Value or cfg.Default
            if type(defV) == "table" then defV = defV[1] end
            if defV == nil then defV = vals[1] end
            local cb = cfg.Callback
            local isMulti = (cfg.Multi == true)
            local h = page:Dropdown(titleTxt, vals, defV, function(v)
                if type(cb) == "function" then
                    cb(isMulti and { v } or v)
                end
            end)
            return {
                Set = function(_, v) h.Set((type(v) == "table") and v[1] or v) end,
                SetValue = function(_, v) h.Set((type(v) == "table") and v[1] or v) end,
                Select = function(_, v) h.Set((type(v) == "table") and v[1] or v) end,
                Get = function() return h.Get() end,
                Refresh = function(_, newVals) h.Refresh(newVals) end,
            }
        end

        function TabAPI:Button(cfg)
            cfg = cfg or {}
            local titleTxt = tostring(cfg.Title or cfg.Name or "Action")
            local cb = cfg.Callback
            page:Button(titleTxt, mapIcon(cfg.Icon), function()
                if type(cb) == "function" then cb() end
            end)
            return {}
        end

        function TabAPI:ButtonRow(cfg)
            local items = (type(cfg) == "table" and (cfg.Buttons or cfg)) or {}
            local row = page:Custom(40, false)
            local n = math.max(1, #items)
            new("UIGridLayout", {
                CellSize = UDim2.new(1 / n, -4, 1, 0),
                CellPadding = UDim2.fromOffset(6, 0),
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = row,
            })
            for i, it in ipairs(items) do
                if type(it) == "table" then
                    local b = new("TextButton", {
                        LayoutOrder = i, Text = tostring(it.Title or it.Text or "Action"),
                        Font = Bold, TextSize = 11, TextColor3 = T.Text, AutoButtonColor = false,
                        BackgroundColor3 = T.Card, BorderSizePixel = 0, Parent = row,
                    }, { corner(9), stroke(T.Accent, 1, 0.65) })
                    b.MouseButton1Click:Connect(function()
                        Win.Ripple(b)
                        if type(it.Callback) == "function" then task.spawn(it.Callback) end
                    end)
                    Win.OnThemeChanged(function() b.BackgroundColor3 = T.Card end)
                end
            end
            return {}
        end

        function TabAPI:Input(cfg)
            cfg = cfg or {}
            local titleTxt = tostring(cfg.Title or cfg.Name or "Input")
            local ph = tostring(cfg.Placeholder or cfg.PlaceholderText or "")
            local defV = tostring(cfg.Value or cfg.Default or "")
            local cb = cfg.Callback
            local tb = page:TextInput(titleTxt, ph, defV, function(txt)
                if type(cb) == "function" then cb(txt) end
            end)
            return {
                Set = function(_, v) tb.Text = tostring(v or "") end,
                SetValue = function(_, v) tb.Text = tostring(v or "") end,
                Get = function() return tb.Text end,
            }
        end

        function TabAPI:Paragraph(cfg)
            cfg = cfg or {}
            local f = page:Custom(56, true)
            local tLbl = mkLabel(f, tostring(cfg.Title or "Info"), 12, T.Text, Bold, {
                Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local dLbl = mkLabel(f, tostring(cfg.Desc or cfg.Content or ""), 11, T.Sub, Medium, {
                Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
            })
            local obj = {}
            function obj:SetTitle(s) tLbl.Text = tostring(s or "") end
            function obj:SetDesc(s) dLbl.Text = tostring(s or "") end
            function obj:SetContent(s) dLbl.Text = tostring(s or "") end
            function obj:SetText(s) dLbl.Text = tostring(s or "") end
            function obj:Set(a, b) if b ~= nil then tLbl.Text = tostring(a); dLbl.Text = tostring(b) else dLbl.Text = tostring(a or "") end end
            return obj
        end

        function TabAPI:Locked(cfg)
            cfg = cfg or {}
            return TabAPI:Paragraph({ Title = tostring(cfg.Title or "Locked"), Desc = tostring(cfg.Desc or "Feature locked") })
        end

        function TabAPI:Custom(height, isCard)
            local h = (type(height) == "table") and (height.Height or height.Size or 48) or (tonumber(height) or 48)
            return page:Custom(h, isCard ~= false)
        end

        function TabAPI:Segmented(cfg)
            cfg = cfg or {}
            return TabAPI:Dropdown({
                Title = cfg.Title or cfg.Name or "Mode",
                Values = cfg.Options or cfg.Values or {},
                Value = cfg.Default or cfg.Value,
                Callback = cfg.Callback,
            })
        end

        function TabAPI:SongPicker(cfg)
            cfg = cfg or {}
            return TabAPI:Input({
                Title = cfg.Title or "Audio ID",
                Placeholder = "Paste Roblox Sound ID...",
                Callback = cfg.Callback,
            })
        end

        function TabAPI:IconBar(cfg)
            return TabAPI:ButtonRow(cfg)
        end

        function TabAPI:Colorpicker() return { Set = function() end } end
        function TabAPI:Keybind() return { Set = function() end } end

        -- Common aliases across RVX / WindUI / Fluent modules
        TabAPI.AddSection    = TabAPI.Section
        TabAPI.AddToggle     = TabAPI.Toggle
        TabAPI.AddSlider     = TabAPI.Slider
        TabAPI.AddDropdown   = TabAPI.Dropdown
        TabAPI.AddButton     = TabAPI.Button
        TabAPI.AddButtonRow  = TabAPI.ButtonRow
        TabAPI.AddInput      = TabAPI.Input
        TabAPI.AddTextBox    = TabAPI.Input
        TabAPI.AddParagraph  = TabAPI.Paragraph
        TabAPI.AddLabel      = function(_, s) return TabAPI:Paragraph({ Title = tostring(s or ""), Desc = "" }) end
        TabAPI.AddLocked     = TabAPI.Locked
        TabAPI.AddSegmented  = TabAPI.Segmented
        TabAPI.AddSongPicker = TabAPI.SongPicker
        TabAPI.AddIconBar    = TabAPI.IconBar
        TabAPI.Divider       = function() return TabAPI end
        TabAPI.Space         = function() return TabAPI end

        return TabAPI
    end

    local WindowProxy = {}
    function WindowProxy:Tab(cfg)
        if type(cfg) == "string" then cfg = { Title = cfg } end
        cfg = cfg or {}
        local t = tostring(cfg.Title or cfg.Name or "Main")
        local sub = tostring(cfg.Desc or cfg.Subtitle or (opts.Title or "KoYoX Velvet"))
        local page = Win:AddTab(t, sub)
        return wrapTab(page, t, cfg.Icon)
    end
    WindowProxy.AddTab = WindowProxy.Tab
    WindowProxy.MakeTab = WindowProxy.Tab
    WindowProxy.Section = function() return WindowProxy end
    WindowProxy.RVXGameSection = WindowProxy
    WindowProxy.UI = WindowProxy
    WindowProxy.Gui = Win.Gui
    WindowProxy.Main = Win.Main
    WindowProxy.Notify = function(_, cfg, textArg, _, colArg)
        if type(cfg) == "string" then
            Win.Notify(cfg, tostring(textArg or ""), (typeof(colArg) == "Color3") and colArg or T.Accent2)
            return
        end
        cfg = cfg or {}
        local col = (cfg.Type == "error" or cfg.Type == "bad") and T.Rose
            or ((cfg.Type == "success" or cfg.Type == "good") and T.Mint or T.Accent2)
        Win.Notify(
            tostring(cfg.Title or opts.Title or "KoYoX"),
            tostring(cfg.Content or cfg.Text or cfg.Desc or ""),
            col
        )
    end
    WindowProxy.SetTitle = function() end
    WindowProxy.SetName = function() end
    WindowProxy.Open = function() Win.SetVisible(true) end
    WindowProxy.Close = function() Win.SetVisible(false) end
    WindowProxy.SelectTab = function(_, i) if type(i) == "number" then Win.SwitchTab(i) end end
    WindowProxy.Destroy = function() Win.Destroy(false) end
    WindowProxy.OnDestroy = function(_, fn) if type(fn) == "function" then Win.OnDestroy(fn) end end

    local WindUIProxy = {
        Notify = function(_, cfg) WindowProxy:Notify(cfg) end,
        Popup = function(_, cfg) WindowProxy:Notify(cfg) end,
    }

    local function finalizeAndShow()
        local TabTheme = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")
        tabCount = tabCount + 1
        local themeIdx = tabCount
        table.insert(navItems, {
            icon = "palette", label = "Themes", tabIndex = themeIdx,
            onClick = function() Win.SwitchTab(themeIdx) end,
        })

        TabTheme:Section("COZY PASTEL THEMES")
        TabTheme:Dropdown("Color Theme", {
            { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
            { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
            { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
            { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
        }, Win.GetThemeKey(), function(v)
            Win.ApplyTheme(v)
            Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
        end)
        TabTheme:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
        TabTheme:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
        TabTheme:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
        TabTheme:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

        Win:AddNavSection(mapIcon(opts.NavIcon or "gamepad"), tostring(opts.NavTitle or opts.Title or "Game"), navItems)
        Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(themeIdx) end)
        Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(themeIdx) end)
        Win.BottomButtons.AI.MouseButton1Click:Connect(function()
            for _, p in ipairs({ "KoYoX/Extras/KoYoX_AI.lua", "Extras/KoYoX_AI.lua" }) do
                if isfile and isfile(p) and loadfile then
                    local fn = loadfile(p)
                    if fn then task.spawn(function() pcall(fn) end); return end
                end
            end
        end)
        Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
            Win.Notify(tostring(opts.Title or "KoYoX"), "Powered by KoYoX Velvet Engine", T.Mint)
        end)

        Win:Show()
    end

    return Win, WindowProxy, WindUIProxy, finalizeAndShow, KoYoXUI
end

-- Convenience runner for any Init(Window, WindUI) module.lua!
function Adapter.RunModule(opts)
    opts = opts or {}
    local env = (getgenv and getgenv()) or _G
    local sdKey = opts.ShutdownKey
    if sdKey and env and type(env[sdKey]) == "function" then
        pcall(env[sdKey], true)
        env[sdKey] = nil
        task.wait(0.05)
    end

    local Win, Window, WindUI, finalizeAndShow = Adapter.Create(opts)
    if sdKey and env then env[sdKey] = Win.Destroy end

    local modPath = nil
    for _, mp in ipairs(opts.ModulePaths or {}) do
        if isfile and isfile(mp) then modPath = mp; break end
    end
    if not modPath or not loadfile then
        Win.Notify("Module Missing", tostring((opts.ModulePaths or {})[1] or "module.lua"), Win.Theme.Rose)
        finalizeAndShow()
        return Win
    end

    local fn, cErr = loadfile(modPath)
    if not fn then
        warn("[KoYoX Adapter] Compile error in " .. modPath .. ": " .. tostring(cErr))
        Win.Notify("Compile Error", tostring(cErr):sub(1, 100), Win.Theme.Rose)
        finalizeAndShow()
        return Win
    end

    local okLoad, mod = pcall(fn)
    if not okLoad or type(mod) ~= "table" or type(mod.Init) ~= "function" then
        warn("[KoYoX Adapter] Invalid module " .. modPath .. ": " .. tostring(mod))
        Win.Notify("Load Error", "Module missing Init(Window, WindUI)", Win.Theme.Rose)
        finalizeAndShow()
        return Win
    end

    if type(mod.Unload) == "function" then
        Win.OnDestroy(function() pcall(mod.Unload) end)
    end
    if type(mod.Cleanup) == "function" then
        Win.OnDestroy(function() pcall(mod.Cleanup) end)
    end
    if type(opts.OnDestroy) == "function" then
        Win.OnDestroy(function() pcall(opts.OnDestroy) end)
    end
    Win.OnDestroy(function()
        if sdKey and env and env[sdKey] == Win.Destroy then env[sdKey] = nil end
    end)

    local okInit, initErr = pcall(mod.Init, Window, WindUI)
    if not okInit then
        warn("[KoYoX Adapter] Init error in " .. modPath .. ": " .. tostring(initErr))
        Win.Notify("Init Warning", tostring(initErr):sub(1, 100), Win.Theme.Yellow)
    end

    finalizeAndShow()
    return Win
end

return Adapter
