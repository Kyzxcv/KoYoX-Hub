--====================================================================
--  KOYOX RVX UI ADAPTER v1.0 | Kuromi Velvet Edition
--  Emulates hub.loadRemote("rvxui.lua") directly on top of
--  KoYoX_UI.lua (4 Live Themes, Scrollable Tabs, Music Player +
--  Auto-Mute BGM, Animated Dropdowns, Stepper, Keybind, Restore Bubble)
--====================================================================

local UserInputService = game:GetService("UserInputService")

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
                warn("[KoYoX RvxAdapter] KoYoX_UI load error: " .. tostring(res))
            end
        else
            warn("[KoYoX RvxAdapter] KoYoX_UI compile error: " .. tostring(err))
        end
    end
end

local Adapter = {}

local ICON_MAP = {
    target = "pin", crosshair = "pin", aim = "pin", pin = "pin",
    eye = "eye", esp = "eye", visual = "eye",
    activity = "pulse", pulse = "pulse", status = "pulse", info = "info",
    settings = "gear", gear = "gear", wrench = "gear",
    sword = "bolt", combat = "bolt", zap = "bolt", flame = "bolt", gun = "bolt",
    shield = "shield", protect = "shield",
    user = "user", player = "user", players = "user",
    home = "home", music = "music", star = "star", heart = "heart",
    globe = "globe", map = "pin", code = "code", alert = "alert",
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

local function pickText(val, preferLang)
    if type(val) == "table" then
        if preferLang and val[preferLang] ~= nil then return tostring(val[preferLang]) end
        if val.th ~= nil then return tostring(val.th) end
        if val.en ~= nil then return tostring(val.en) end
        if val.label ~= nil then return tostring(val.label) end
        if val.Name ~= nil then return tostring(val.Name) end
        if val.Title ~= nil then return tostring(val.Title) end
        if val.id ~= nil then return tostring(val.id) end
        return ""
    end
    return tostring(val or "")
end

local function normalizeOptions(rawOpts, lang)
    local out = {}
    if type(rawOpts) ~= "table" then return out end
    for _, it in ipairs(rawOpts) do
        if type(it) == "table" then
            local id = it.id
            if id == nil then id = it.value end
            if id == nil then id = it.Value end
            local lbl = pickText(it, lang)
            if id == nil then id = lbl end
            table.insert(out, { value = id, label = (lbl ~= "" and lbl or tostring(id)) })
        else
            local s = tostring(it)
            table.insert(out, { value = it, label = s })
        end
    end
    return out
end

function Adapter.CreateLibrary(opts)
    assert(KoYoXUI ~= nil, "[KoYoX RvxAdapter] Missing KoYoX/KoYoX_UI.lua!")
    opts = opts or {}

    local activeWin = nil
    local finalized = false
    local trackedFns = {}
    local keybindConns = {}
    local finalizeFn = nil

    local rvxLib = {}

    function rvxLib.new(cfg)
        cfg = cfg or {}
        local lang = tostring(cfg.Language or "th")
        local subTxt = pickText(cfg.Subtitle, lang)
        local titleTxt = tostring(opts.Title or (subTxt ~= "" and string.upper(subTxt)) or pickText(cfg.Title, lang) or "KOYOX SCRIPT")

        local Win = KoYoXUI.CreateWindow({
            GuiName      = opts.GuiName or "KoYoX_RvxAdapted_UI",
            Title        = titleTxt,
            Subtitle     = opts.Subtitle or "VELVET EDITION",
            Version      = tostring(opts.Version or cfg.Version or "v1.0"),
            Badge        = opts.Badge or "VELVET",
            BubbleTag    = opts.BubbleTag or titleTxt,
            Width        = opts.Width or 920,
            Height       = opts.Height or 596,
            Splash       = opts.Splash ~= false,
            DisplayOrder = opts.DisplayOrder or 100049,
        })
        activeWin = Win

        local T = Win.Theme
        local new, corner, stroke, tween, mkLabel =
            KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Tween, KoYoXUI.Label
        local Bold, Medium = Enum.Font.GothamBold, Enum.Font.GothamMedium

        local navItems = {}
        local tabCount = 0
        local RvxObj = {}

        local function buildSectionAPI(page)
            local SecAPI = {}

            function SecAPI:Toggle(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or "Toggle", lang)
                local def = (c.Default ~= nil) and (c.Default == true) or (c.Value == true)
                local cb = c.Callback
                local h = page:Toggle(lbl, def, function(v)
                    if type(cb) == "function" then cb(v) end
                end)
                local obj = { Value = def }
                function obj:Set(v) obj.Value = (v == true); h.Set(v) end
                function obj:SetValue(v) obj.Value = (v == true); h.Set(v) end
                function obj:Get() return h.Get() end
                return obj
            end

            function SecAPI:Slider(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or "Slider", lang)
                local minV = tonumber(c.Min) or 0
                local maxV = tonumber(c.Max) or 100
                local defV = tonumber(c.Default or c.Value or minV) or minV
                local suf  = tostring(c.Suffix or "")
                local cb   = c.Callback
                page:Slider(lbl, minV, maxV, defV, suf, function(v)
                    if type(cb) == "function" then cb(v) end
                end)
                return { Set = function() end, SetValue = function() end, Get = function() return defV end }
            end

            function SecAPI:Stepper(c)
                c = c or {}
                local lbl  = pickText(c.Name or c.Title or "Value", lang)
                local minV = tonumber(c.Min) or 0
                local maxV = tonumber(c.Max) or 100
                local step = tonumber(c.Step) or 1
                if step <= 0 then step = 1 end
                local suf  = tostring(c.Suffix or "")
                local cur  = math.clamp(tonumber(c.Default or c.Value or minV) or minV, minV, maxV)
                local cb   = c.Callback

                local card = page:Custom(44, true)
                mkLabel(card, lbl, 12, T.Text, Medium, {
                    Position = UDim2.fromOffset(14, 0),
                    Size = UDim2.new(1, -152, 1, 0),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })

                local minusBtn = new("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -104, 0.5, 0),
                    Size = UDim2.fromOffset(28, 26), BackgroundColor3 = T.Dark,
                    Font = Bold, TextSize = 14, TextColor3 = T.Text, Text = "-",
                    AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
                }, { corner(8), stroke(T.Accent, 1, 0.65) })

                local valLbl = new("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0),
                    Size = UDim2.fromOffset(56, 26), BackgroundColor3 = T.Dark,
                    Font = Bold, TextSize = 11, TextColor3 = T.Accent2,
                    Text = "", BorderSizePixel = 0, Parent = card,
                }, { corner(8) })

                local plusBtn = new("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(28, 26), BackgroundColor3 = T.Dark,
                    Font = Bold, TextSize = 14, TextColor3 = T.Text, Text = "+",
                    AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
                }, { corner(8), stroke(T.Accent2, 1, 0.65) })

                local function fmtNum(n)
                    if step < 1 then
                        return string.format("%.1f", n) .. suf
                    end
                    return tostring(math.floor(n + 0.5)) .. suf
                end

                local function applyVal(nv, fire)
                    local snapped = math.floor(((nv - minV) / step) + 0.5) * step + minV
                    cur = math.clamp(snapped, minV, maxV)
                    if math.abs(cur) < 1e-6 then cur = 0 end
                    valLbl.Text = fmtNum(cur)
                    if fire and type(cb) == "function" then task.spawn(cb, cur) end
                end
                applyVal(cur, false)

                minusBtn.MouseButton1Click:Connect(function()
                    Win.Ripple(minusBtn)
                    applyVal(cur - step, true)
                end)
                plusBtn.MouseButton1Click:Connect(function()
                    Win.Ripple(plusBtn)
                    applyVal(cur + step, true)
                end)

                Win.OnThemeChanged(function()
                    minusBtn.BackgroundColor3 = T.Dark
                    plusBtn.BackgroundColor3 = T.Dark
                    valLbl.BackgroundColor3 = T.Dark
                    valLbl.TextColor3 = T.Accent2
                end)

                return {
                    Set = function(_, v) applyVal(tonumber(v) or cur, false) end,
                    SetValue = function(_, v) applyVal(tonumber(v) or cur, false) end,
                    Get = function() return cur end,
                }
            end

            function SecAPI:Dropdown(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or "Select", lang)
                local norm = normalizeOptions(c.Options or c.Values or {}, lang)
                local def = c.Default
                if def == nil then def = c.Value end
                if type(def) == "table" then def = def[1] end
                if def == nil and norm[1] then def = norm[1].value end
                local cb = c.Callback
                local isMulti = (c.Multi == true)
                local h = page:Dropdown(lbl, norm, def, function(v)
                    if type(cb) == "function" then
                        cb(isMulti and { v } or v)
                    end
                end)
                local obj = {}
                function obj:Set(v) h.Set((type(v) == "table") and v[1] or v) end
                function obj:SetValue(v) h.Set((type(v) == "table") and v[1] or v) end
                function obj:Select(v) h.Set((type(v) == "table") and v[1] or v) end
                function obj:Get() return h.Get() end
                function obj:Refresh(newOpts) h.Refresh(normalizeOptions(newOpts, lang)) end
                function obj:SetOptions(newOpts) h.Refresh(normalizeOptions(newOpts, lang)) end
                return obj
            end

            function SecAPI:Segmented(c)
                return SecAPI:Dropdown(c)
            end

            function SecAPI:Button(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or c.Text or "Action", lang)
                local cb = c.Callback
                page:Button(lbl, mapIcon(c.Icon), function()
                    if type(cb) == "function" then cb() end
                end)
                return {}
            end

            function SecAPI:ButtonRow(c)
                local items = (type(c) == "table" and (c.Buttons or c.Items or c)) or {}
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
                            LayoutOrder = i, Text = pickText(it.Name or it.Title or it.Text or "Action", lang),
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

            function SecAPI:Input(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or "Input", lang)
                local ph  = pickText(c.Placeholder or c.PlaceholderText or "", lang)
                local def = tostring(c.Default or c.Value or "")
                local cb  = c.Callback
                local tb = page:TextInput(lbl, ph, def, function(txt)
                    if type(cb) == "function" then cb(txt) end
                end)
                return {
                    Set = function(_, v) tb.Text = tostring(v or "") end,
                    SetValue = function(_, v) tb.Text = tostring(v or "") end,
                    Get = function() return tb.Text end,
                }
            end

            function SecAPI:Paragraph(c)
                if type(c) == "string" then c = { Title = c, Text = "" } end
                c = c or {}
                local f = page:Custom(58, true)
                local tLbl = mkLabel(f, pickText(c.Title or c.Name or "Status", lang), 12, T.Text, Bold, {
                    Position = UDim2.fromOffset(14, 8),
                    Size = UDim2.new(1, -28, 0, 18),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local dLbl = mkLabel(f, pickText(c.Text or c.Desc or c.Content or "", lang), 11, T.Sub, Medium, {
                    Position = UDim2.fromOffset(14, 28),
                    Size = UDim2.new(1, -28, 0, 20),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local obj = {}
                function obj:SetTitle(s) tLbl.Text = pickText(s, lang) end
                function obj:SetDesc(s) dLbl.Text = pickText(s, lang) end
                function obj:SetText(s) dLbl.Text = pickText(s, lang) end
                function obj:SetContent(s) dLbl.Text = pickText(s, lang) end
                function obj:Set(a, b)
                    if b ~= nil then
                        tLbl.Text = pickText(a, lang)
                        dLbl.Text = pickText(b, lang)
                    else
                        dLbl.Text = pickText(a, lang)
                    end
                end
                return obj
            end

            function SecAPI:Label(c)
                if type(c) == "string" then return SecAPI:Paragraph({ Title = c, Text = "" }) end
                c = c or {}
                return SecAPI:Paragraph({ Title = c.Text or c.Title or c.Name or "", Text = c.Desc or "" })
            end

            function SecAPI:Info(c)
                return SecAPI:Paragraph(c)
            end

            function SecAPI:Keybind(c)
                c = c or {}
                local lbl = pickText(c.Name or c.Title or "Keybind", lang)
                local curKey = c.Default or c.Value
                if typeof(curKey) == "EnumItem" then curKey = curKey.Name end
                curKey = tostring(curKey or "None")
                local cb = c.Callback
                local listening = false

                local card = page:Custom(44, true)
                mkLabel(card, lbl, 12, T.Text, Medium, {
                    Position = UDim2.fromOffset(14, 0),
                    Size = UDim2.new(1, -110, 1, 0),
                    TextTruncate = Enum.TextTruncate.AtEnd,
                })
                local keyBtn = new("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(86, 26), BackgroundColor3 = T.Dark,
                    Font = Bold, TextSize = 11, TextColor3 = T.Accent2,
                    Text = curKey, AutoButtonColor = false, BorderSizePixel = 0, Parent = card,
                }, { corner(8), stroke(T.Accent, 1, 0.65) })

                keyBtn.MouseButton1Click:Connect(function()
                    listening = true
                    keyBtn.Text = "Press key..."
                    tween(keyBtn, 0.14, { BackgroundColor3 = T.Card2 })
                end)

                local conn = UserInputService.InputBegan:Connect(function(inp, gpe)
                    if listening then
                        if inp.UserInputType == Enum.UserInputType.Keyboard then
                            listening = false
                            if inp.KeyCode == Enum.KeyCode.Escape then
                                curKey = "None"
                            else
                                curKey = inp.KeyCode.Name
                            end
                            keyBtn.Text = curKey
                            tween(keyBtn, 0.14, { BackgroundColor3 = T.Dark })
                        end
                        return
                    end
                    if gpe then return end
                    if curKey ~= "None" and inp.KeyCode.Name == curKey then
                        if type(cb) == "function" then task.spawn(cb, inp.KeyCode) end
                    end
                end)
                table.insert(keybindConns, conn)

                Win.OnThemeChanged(function()
                    keyBtn.BackgroundColor3 = T.Dark
                    keyBtn.TextColor3 = T.Accent2
                end)

                return {
                    Set = function(_, k)
                        curKey = (typeof(k) == "EnumItem") and k.Name or tostring(k or "None")
                        keyBtn.Text = curKey
                    end,
                    Get = function() return curKey end,
                }
            end

            function SecAPI:SongPicker(c)
                c = c or {}
                return SecAPI:Input({
                    Name = c.Name or c.Title or "Audio ID",
                    Placeholder = "Paste Roblox Sound ID...",
                    Callback = c.Callback,
                })
            end

            function SecAPI:Custom(h, isCard)
                local ht = (type(h) == "table") and (h.Height or 48) or (tonumber(h) or 48)
                return page:Custom(ht, isCard ~= false)
            end

            function SecAPI:ColorPicker() return { Set = function() end } end
            function SecAPI:Colorpicker() return { Set = function() end } end
            function SecAPI:Divider() return SecAPI end

            SecAPI.TextBox = SecAPI.Input
            SecAPI.MultiDropdown = function(_, c)
                c = c or {}
                c.Multi = true
                return SecAPI:Dropdown(c)
            end
            return SecAPI
        end

        function RvxObj:Tab(titleArg, iconArg)
            local tTitle, tIcon
            if type(titleArg) == "table" and (titleArg.Title ~= nil or titleArg.Name ~= nil) and titleArg.en == nil and titleArg.th == nil then
                tTitle = pickText(titleArg.Title or titleArg.Name, lang)
                tIcon = titleArg.Icon or iconArg
            else
                tTitle = pickText(titleArg, lang)
                tIcon = iconArg
            end
            if tTitle == "" then tTitle = "Tab " .. tostring(tabCount + 1) end
            tabCount = tabCount + 1
            local myIdx = tabCount
            local page = Win:AddTab(tTitle, titleTxt)
            table.insert(navItems, {
                icon = mapIcon(tIcon),
                label = tTitle,
                tabIndex = myIdx,
                onClick = function() Win.SwitchTab(myIdx) end,
            })

            local TabObj = {}
            function TabObj:Section(secTitle, _, secIcon)
                local st
                if type(secTitle) == "table" and (secTitle.Title ~= nil or secTitle.Name ~= nil) and secTitle.en == nil and secTitle.th == nil then
                    st = pickText(secTitle.Title or secTitle.Name, lang)
                else
                    st = pickText(secTitle, lang)
                end
                if st ~= "" then
                    page:Section(string.upper(st))
                end
                return buildSectionAPI(page)
            end
            TabObj.Group = TabObj.Section
            return TabObj
        end

        function RvxObj:Group(titleArg, iconArg)
            return RvxObj:Tab(titleArg, iconArg)
        end

        function RvxObj:Notify(c, textArg, _, colArg)
            if type(c) == "string" then
                Win.Notify(c, tostring(textArg or ""), (typeof(colArg) == "Color3") and colArg or T.Accent2)
                return
            end
            c = c or {}
            local kind = string.lower(tostring(c.Type or "info"))
            local col = (kind == "error" or kind == "bad") and T.Rose
                or ((kind == "success" or kind == "good") and T.Mint
                or ((kind == "warn" or kind == "warning") and T.Yellow or T.Accent2))
            Win.Notify(
                pickText(c.Title or titleTxt, lang),
                pickText(c.Text or c.Content or c.Desc or "", lang),
                col
            )
        end

        local themePage = nil
        finalizeFn = function()
            if finalized then return themePage end
            finalized = true

            local TabTheme = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")
            themePage = TabTheme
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

            Win:AddNavSection(mapIcon(opts.NavIcon or "gamepad"), tostring(opts.NavTitle or titleTxt), navItems)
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
                Win.Notify(titleTxt, "Powered by KoYoX Velvet Engine", T.Mint)
            end)

            Win:Show()
            return TabTheme
        end

        function RvxObj:Settings()
            local tabTheme = finalizeFn()
            if tabTheme then
                local TabObj = {}
                function TabObj:Section(secTitle)
                    local st = pickText(secTitle, lang)
                    if st ~= "" then tabTheme:Section(string.upper(st)) end
                    return buildSectionAPI(tabTheme)
                end
                return TabObj
            end
            return RvxObj:Tab("Settings", "gear")
        end

        function RvxObj:Destroy()
            Win.Destroy(false)
        end
        function RvxObj:SetTitle() end
        function RvxObj:SetSubtitle() end
        function RvxObj:Open() Win.SetVisible(true) end
        function RvxObj:Close() Win.SetVisible(false) end
        function RvxObj:SelectTab(i) if type(i) == "number" then Win.SwitchTab(i) end end

        Win.OnDestroy(function()
            for _, c in ipairs(keybindConns) do pcall(function() c:Disconnect() end) end
            table.clear(keybindConns)
            for _, fn in ipairs(trackedFns) do pcall(fn) end
            table.clear(trackedFns)
            if type(opts.OnDestroy) == "function" then pcall(opts.OnDestroy) end
            local sdKey = opts.ShutdownKey
            local env = (getgenv and getgenv()) or _G
            if sdKey and env and env[sdKey] == Win.Destroy then env[sdKey] = nil end
        end)

        do
            local sdKey = opts.ShutdownKey
            local env = (getgenv and getgenv()) or _G
            if sdKey and env then env[sdKey] = Win.Destroy end
        end

        return RvxObj
    end

    local hubShim = {
        loadRemote = function(name)
            if tostring(name) == "rvxui.lua" then
                return rvxLib
            end
            warn("[KoYoX RvxAdapter] Unsupported loadRemote: " .. tostring(name))
            return nil
        end,
        Track = function(fn)
            if type(fn) == "function" then
                table.insert(trackedFns, fn)
            elseif typeof(fn) == "RBXScriptConnection" then
                table.insert(trackedFns, function() pcall(function() fn:Disconnect() end) end)
            end
        end,
        Destroy = function()
            if activeWin then pcall(activeWin.Destroy, false) end
        end,
    }

    return hubShim, function() return activeWin end, function() if finalizeFn then finalizeFn() end end
end

function Adapter.RunModule(opts)
    opts = opts or {}
    local env = (getgenv and getgenv()) or _G
    local sdKey = opts.ShutdownKey
    if sdKey and env and type(env[sdKey]) == "function" then
        pcall(env[sdKey], true)
        env[sdKey] = nil
        task.wait(0.05)
    end

    local hubShim, getWin, ensureShow = Adapter.CreateLibrary(opts)
    if env then
        env.RVX = hubShim
        env.RVX_MAP_VERSION = tostring(opts.Version or "1.0")
    end

    local modPath = nil
    for _, mp in ipairs(opts.ModulePaths or {}) do
        if isfile and isfile(mp) then modPath = mp; break end
    end
    if not modPath or not loadfile then
        warn("[KoYoX RvxAdapter] Module missing: " .. tostring((opts.ModulePaths or {})[1]))
        return nil
    end

    local fn, cErr = loadfile(modPath)
    if not fn then
        warn("[KoYoX RvxAdapter] Compile error in " .. modPath .. ": " .. tostring(cErr))
        return nil
    end

    local okRun, runErr = pcall(fn)
    if not okRun then
        warn("[KoYoX RvxAdapter] Runtime error in " .. modPath .. ": " .. tostring(runErr))
    end

    ensureShow()
    return getWin()
end

return Adapter
