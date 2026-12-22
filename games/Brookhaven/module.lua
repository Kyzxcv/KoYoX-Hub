local Brookhaven = {}

function Brookhaven.Init(Window, WindUI)

    local __origFallenHeight = workspace.FallenPartsDestroyHeight
    getgenv().BH_RestoreWorkspace = function()
        pcall(function() workspace.FallenPartsDestroyHeight = __origFallenHeight end)
    end

    local BH = {
        TabRefs = {}, Conns = {}, Tasks = {}, Created = {}, Closed = false,
        FILE = "BrookhavenHub_config.json",
        Defaults = {
            Debug = false,
            ExternalScripts = true,
            RestoreWorkspace = true,
            TidyOnClose = true,
        },
        Config = {},
    }

    pcall(function()
        if getgenv().BH_Cleanup then getgenv().BH_Cleanup() end
    end)

    function BH.Track(signal, fn)
        local conn = signal:Connect(fn)
        local list = BH.Conns
        if #list > 300 then
            for i = #list, 1, -1 do
                if not list[i].Connected then table.remove(list, i) end
            end
        end
        list[#list + 1] = conn
        return conn
    end

    function BH.OnClose(fn)
        BH.Tasks[#BH.Tasks + 1] = fn
    end

    function BH.LoadConfig()
        for k, v in pairs(BH.Defaults) do BH.Config[k] = v end
        pcall(function()
            if isfile and readfile and isfile(BH.FILE) then
                local data = game:GetService("HttpService"):JSONDecode(readfile(BH.FILE))
                for k, v in pairs(BH.Defaults) do
                    if type(data[k]) == type(v) then BH.Config[k] = data[k] end
                end
            end
        end)
    end

    function BH.SaveConfig()
        local ok = pcall(function()
            writefile(BH.FILE, game:GetService("HttpService"):JSONEncode(BH.Config))
        end)
        return ok
    end

    function BH.ResetConfig()
        for k, v in pairs(BH.Defaults) do BH.Config[k] = v end
        getgenv().BH_HITCH = BH.Config.Debug
    end

    function BH.Cleanup()
        if BH.Closed then return end
        BH.Closed = true
        for _, c in ipairs(BH.Conns) do pcall(function() c:Disconnect() end) end
        for _, c in pairs(BH.KeyedConns or {}) do pcall(function() c:Disconnect() end) end
        BH.Conns = {}
        if BH.Config.TidyOnClose and BH.Tidy then pcall(BH.Tidy, true) end
        for _, fn in ipairs(BH.Tasks) do pcall(fn) end
        if BH.Config.RestoreWorkspace then getgenv().BH_RestoreWorkspace() end
        getgenv().BH_HITCH = nil
        getgenv().BH_Cleanup = nil
    end
    getgenv().BH_Cleanup = BH.Cleanup

    BH.LoadConfig()

    do
        if getgenv().BH_HITCHCONN then pcall(function() getgenv().BH_HITCHCONN:Disconnect() end) end
        if getgenv().BH_HITCH == nil then getgenv().BH_HITCH = BH.Config.Debug end
        getgenv().BH_HITCHCONN = BH.Track(game:GetService("RunService").Heartbeat, function(dt)
            if getgenv().BH_HITCH and dt > 0.2 then
                local okS, mem, inst, ping = pcall(function()
                    local st = game:GetService("Stats")
                    return math.floor(st:GetTotalMemoryUsageMb()), st.InstanceCount, math.floor(st.Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                print(string.format("[HITCH] เฟรมค้าง %.2f วิ (เวลา %s) | แรม %s MB | Instance %s | ping %s ms", dt, os.date("%H:%M:%S"), tostring(okS and mem), tostring(okS and inst), tostring(okS and ping)))
            end
        end)
    end

    local function safeString(value, fallback)
        if value == nil then
            return fallback or ""
        end
        return tostring(value)
    end

    local function getDefTitle(def)
        if type(def) == "table" then
            return def.Title or def.Name or def[1] or "Tab"
        end
        return safeString(def, "Tab")
    end

    local function getDefIcon(def)
        local icon
        if type(def) == "table" then
            icon = def.Icon or def[2] or "gamepad-2"
        else
            icon = "gamepad-2"
        end

        if icon == "home" then
            icon = "house"
        end

        return icon
    end

    local function unwrapValue(value)
        if type(value) == "table" and value.Value ~= nil then
            return value.Value
        end
        return value
    end

    local function makeElementProxy(element)
        if not element then
            return element
        end

        local proxy = {}
        setmetatable(proxy, {
            __index = function(_, key)
                if key == "_element" then
                    return element
                end

                if key == "Refresh" then
                    return function(_, values, ...)
                        if type(element.Refresh) == "function" then
                            return element:Refresh(values, ...)
                        elseif type(element.SetValues) == "function" then
                            return element:SetValues(values)
                        elseif type(element.SetOptions) == "function" then
                            return element:SetOptions(values)
                        elseif type(element.Update) == "function" then
                            return element:Update({ Values = values })
                        end
                    end
                end

                if key == "Set" then
                    return function(_, values, ...)

                        if type(values) == "table" then
                            if type(element.Refresh) == "function" then
                                return element:Refresh(values, ...)
                            elseif type(element.SetValues) == "function" then
                                return element:SetValues(values)
                            elseif type(element.SetOptions) == "function" then
                                return element:SetOptions(values)
                            elseif type(element.Update) == "function" then
                                return element:Update({ Values = values })
                            end
                        end

                        if type(element.Set) == "function" then
                            return element:Set(values, ...)
                        elseif type(element.Refresh) == "function" then
                            return element:Refresh(values, ...)
                        elseif type(element.SetValues) == "function" then
                            return element:SetValues(values)
                        elseif type(element.SetOptions) == "function" then
                            return element:SetOptions(values)
                        elseif type(element.Update) == "function" then
                            return element:Update({ Values = values })
                        end
                    end
                end

                if key == "SetValue" then
                    return function(_, value, ...)
                        if type(element.SetValue) == "function" then
                            return element:SetValue(value, ...)
                        elseif type(element.Set) == "function" then
                            return element:Set(value, ...)
                        elseif type(element.Select) == "function" then
                            return element:Select(value, ...)
                        end
                    end
                end

                local value = element[key]
                if type(value) == "function" then
                    return function(_, ...)
                        return value(element, ...)
                    end
                end
                return value
            end,
        })
        return proxy
    end

    local function createTab(def)
        local tab = Window.RVXGameSection:Tab({
            Title = getDefTitle(def),
            Icon = getDefIcon(def),
            Desc = "Brookhaven",
        })

        local wrapper = {}
        wrapper._dropdowns = {}

        function wrapper:AddSection(definition)
            local title = "Section"
            if type(definition) == "table" then
                title = definition.Name or definition.Title or definition[1] or title
            elseif definition ~= nil then
                title = tostring(definition)
            end

            return tab:Section({
                Title = title,
                TextSize = 18,
                Icon = (type(definition) == "table" and definition.Icon) or nil,
            })
        end

        function wrapper:AddParagraph(definition)
            local title = "Info"
            local content = ""

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or title
                content = definition.Content or definition.Desc or definition.Description or definition[2] or ""
            end

            return tab:Paragraph({
                Title = safeString(title, "Info"),
                Desc = safeString(content),
                Image = (type(definition) == "table" and definition.Icon) or "info",
                ImageSize = 20,
            })
        end

        function wrapper:AddLabel(text)
            return tab:Paragraph({
                Title = "ข้อมูล",
                Desc = safeString(text),
                Image = "info",
                ImageSize = 18,
            })
        end

        -- การ์ดล็อคเบลอ "เร็วๆ นี้" ไว้บอกผู้ใช้ว่าจะมีฟังก์ชันเพิ่มอีก (กดไม่ได้)
        function wrapper:AddLocked(definition)
            definition = type(definition) == "table" and definition or { Name = definition }
            if type(tab.Locked) ~= "function" then return nil end
            return tab:Locked({
                Title = safeString(definition.Title or definition.Name or definition[1], "เร็วๆ นี้"),
                Rows = definition.Rows,
            })
        end

        function wrapper:AddButton(definition, callback)
            local title, desc, cb

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or "Button"
                desc = definition.Desc or definition.Description or ""
                cb = definition.Callback or definition[2]
            else
                title = safeString(definition, "Button")
                cb = callback
            end

            return makeElementProxy(tab:Button({
                Title = safeString(title, "Button"),
                Desc = safeString(desc),
                Icon = (type(definition) == "table" and definition.Icon) or "mouse-pointer",
                Primary = type(definition) == "table" and definition.Primary == true or nil,
                Callback = cb or function() end,
            }))
        end

        function wrapper:AddToggle(definition)
            local title, desc, defaultValue, cb

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or "Toggle"
                desc = definition.Desc or definition.Description or ""
                defaultValue = definition.Value
                if defaultValue == nil then
                    defaultValue = definition.Default
                end
                cb = definition.Callback or definition[2]
            end

            return makeElementProxy(tab:Toggle({
                Title = safeString(title, "Toggle"),
                Desc = safeString(desc),
                Value = defaultValue == true,
                Icon = type(definition) == "table" and definition.Icon or nil,
                Callback = cb or function() end,
            }))
        end

        function wrapper:AddDropdown(definition)
            local title, desc, values, defaultValue, cb

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or "Dropdown"
                desc = definition.Desc or definition.Description or ""
                values = definition.Values or definition.Options or {}
                defaultValue = definition.Value
                if defaultValue == nil then
                    defaultValue = definition.Default
                end
                cb = definition.Callback or definition[2]
            end

            local element = tab:Dropdown({
                Title = safeString(title, "Dropdown"),
                Desc = safeString(desc),
                Values = values or {},
                Value = defaultValue,
                SearchBarEnabled = true,
                Icon = type(definition) == "table" and definition.Icon or nil,
                Callback = cb or function() end,
            })

            local proxy = makeElementProxy(element)
            wrapper._dropdowns[safeString(title, "Dropdown")] = proxy
            return proxy
        end

        -- เลือกเพลงแบบการ์ด (ปก + ชื่อ + ไอดี) คืน nil ถ้า UI เวอร์ชันนี้ไม่รองรับ
        function wrapper:AddSongPicker(definition)
            definition = type(definition) == "table" and definition or {}
            if type(tab.SongPicker) ~= "function" then
                return nil
            end
            local element = tab:SongPicker({
                Title = safeString(definition.Title or definition.Name, "Songs"),
                Desc = safeString(definition.Desc or definition.Description),
                Options = definition.Options or {},
                Default = definition.Default,
                Placeholder = definition.Placeholder,
                PlaceholderSub = definition.PlaceholderSub,
                MaxVisible = definition.MaxVisible,
                Glyph = definition.Glyph,
                Round = definition.Round,
                OnCopy = definition.OnCopy,
                Callback = definition.Callback or function() end,
            })
            if not element then
                return nil
            end
            return makeElementProxy(element)
        end

        -- แถวปุ่มไอคอนล้วน คืน nil ถ้า UI เวอร์ชันนี้ไม่รองรับ
        -- หลายปุ่มข้อความในแถวเดียว ถ้า UI เวอร์ชันนี้ไม่รองรับจะแยกเป็นปุ่มเรียงลงมาแทน
        function wrapper:AddButtonRow(definition)
            definition = type(definition) == "table" and definition or {}
            local btns = definition.Buttons or {}
            if type(tab.ButtonRow) == "function" then
                local el = tab:ButtonRow({
                    Buttons = btns,
                    Desc = safeString(definition.Desc or definition.Description),
                })
                if el then
                    return el
                end
            end
            for i, d in ipairs(btns) do
                wrapper:AddButton({
                    Icon = d.Icon,
                    Name = d.Name,
                    Description = (i == #btns) and (definition.Desc or definition.Description) or nil,
                    Primary = d.Primary,
                    Callback = d.Callback,
                })
            end
            return nil
        end

        function wrapper:AddIconBar(definition)
            definition = type(definition) == "table" and definition or {}
            if type(tab.IconBar) ~= "function" then
                return nil
            end
            return tab:IconBar({ Buttons = definition.Buttons or {} })
        end

        function wrapper:AddSlider(definition)
            local title, desc, min, max, defaultValue, step, cb

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or "Slider"
                desc = definition.Desc or definition.Description or ""
                min = tonumber(definition.Min) or 0
                max = tonumber(definition.Max) or 100
                defaultValue = tonumber(definition.Value)
                if defaultValue == nil then
                    defaultValue = tonumber(definition.Default) or min
                end
                step = tonumber(definition.Step or definition.Increment) or 1
                cb = definition.Callback or definition[2]
            end

            return makeElementProxy(tab:Slider({
                Title = safeString(title, "Slider"),
                Desc = safeString(desc),
                Step = step,
                Suffix = type(definition) == "table" and definition.Suffix or nil,
                Icon = type(definition) == "table" and definition.Icon or nil,
                Value = {
                    Min = min,
                    Max = max,
                    Default = defaultValue,
                },
                Callback = cb or function() end,
            }))
        end

        function wrapper:AddTextBox(definition)
            local title, desc, placeholder, value, cb

            if type(definition) == "table" then
                title = definition.Title or definition.Name or definition[1] or "Input"
                desc = definition.Desc or definition.Description or ""
                placeholder = definition.Placeholder or definition.PlaceholderText or ""
                value = definition.Value or ""
                cb = definition.Callback or definition[2]
            end

            return makeElementProxy(tab:Input({
                Title = safeString(title, "Input"),
                Desc = safeString(desc),
                Placeholder = safeString(placeholder),
                Icon = type(definition) == "table" and definition.Icon or nil,
                Value = safeString(value),
                Stacked = type(definition) == "table" and definition.Stacked or nil,
                Callback = cb or function() end,
            }))
        end

        function wrapper:AddDiscordInvite(definition)
            local name = "Discord"
            local desc = ""
            local invite = ""

            if type(definition) == "table" then
                name = definition.Name or definition.Title or name
                desc = definition.Description or definition.Desc or ""
                invite = definition.Invite or ""
            end

            return tab:Button({
                Title = safeString(name, "Discord"),
                Desc = safeString(desc),
                Icon = "message-circle",
                Callback = function()
                    if setclipboard and invite ~= "" then
                        pcall(setclipboard, invite)
                    end
                end,
            })
        end

        local function tryNative(names, props)
            for _, n in ipairs(names) do
                if type(tab[n]) == "function" then
                    local ok, el = pcall(function() return tab[n](tab, props) end)
                    if ok and el ~= nil then return el end
                end
            end
            return nil
        end

        function wrapper:AddSegmented(definition)
            local title = definition.Title or definition.Name or "Segmented"
            local desc = definition.Desc or definition.Description or ""
            local opts = definition.Options or {}
            local default = definition.Default or opts[1]
            local cb = definition.Callback or function() end
            local el = tryNative({ "Segmented", "SegmentedControl" }, {
                Title = title, Name = title, Desc = desc, Icon = definition.Icon,
                Options = opts, Values = opts, Default = default, Callback = cb,
            })
            if el then return makeElementProxy(el) end
            return wrapper:AddDropdown({
                Name = title, Desc = desc, Options = opts, Default = default, Callback = cb,
            })
        end

        function wrapper:AddStepper(definition)
            local title = definition.Title or definition.Name or "Stepper"
            local desc = definition.Desc or definition.Description or ""
            local el = tryNative({ "Stepper" }, {
                Title = title, Name = title, Desc = desc, Icon = definition.Icon,
                Min = definition.Min, Max = definition.Max, Step = definition.Step or 1,
                Default = definition.Default, Suffix = definition.Suffix,
                Callback = definition.Callback or function() end,
            })
            if el then return makeElementProxy(el) end
            return wrapper:AddSlider(definition)
        end

        function wrapper:AddColorPicker(definition)
            local title = definition.Title or definition.Name or "Color"
            local desc = definition.Desc or definition.Description or ""
            local default = definition.Default or Color3.new(1, 1, 1)
            local el = tryNative({ "ColorPicker", "Colorpicker" }, {
                Title = title, Name = title, Desc = desc, Icon = definition.Icon,
                Default = default, Callback = definition.Callback or function() end,
            })
            if el then return makeElementProxy(el), true end
            return nil, false
        end

        function wrapper:AddProgress(definition)
            local title = definition.Title or definition.Name or "Progress"
            local el = tryNative({ "Progress", "ProgressBar" }, {
                Title = title, Name = title, Icon = definition.Icon,
                Min = definition.Min or 0, Max = definition.Max or 100, Default = definition.Default or 0,
            })
            if el then return makeElementProxy(el) end
            return { Set = function() end }
        end

        function wrapper:AddDivider()
            if type(tab.Divider) == "function" then
                pcall(function() tab:Divider() end)
            end
        end

        function wrapper:ClearDropdown(name)
            local dropdown = wrapper._dropdowns[safeString(name, "")]
            if dropdown and dropdown._element and type(dropdown._element.Destroy) == "function" then
                pcall(function()
                    dropdown._element:Destroy()
                end)
            end
            wrapper._dropdowns[safeString(name, "")] = nil
        end

        return wrapper
    end

    local TAB_DEFS = {
        Music     = { Title = "เพลง",          Icon = "music" },
        MusicGrab = { Title = "ดึงไอดีเพลง",    Icon = "download" },
        Player    = { Title = "ผู้เล่น",         Icon = "users" },
        Prank     = { Title = "แกล้งผู้เล่น",           Icon = "smile" },
        Protect   = { Title = "การป้องกัน",     Icon = "shield" },
        Tools     = { Title = "เครื่องมือ",       Icon = "wrench" },
    }

    local RVXWindow = {}
    function RVXWindow:MakeTab(definition)
        if type(definition) == "string" then
            definition = TAB_DEFS[definition] or { Title = definition, Icon = "box" }
        end
        return createTab(definition)
    end

    -- ใส่การ์ดล็อคเบลอหลายใบลงในแท็บ ให้ผู้ใช้เห็นว่ายังมีฟังก์ชันที่กำลังจะมา
    local function addComingSoon(tab, sectionName, list)
        if not tab or type(tab.AddLocked) ~= "function" then return end
        -- ทำเป็นการ์ดล็อคยาวๆ หลายใบ ให้ผู้ใช้เห็นว่ายังมีฟังก์ชันอีกเยอะที่กำลังจะมา
        local cards = math.max(2, math.ceil(#list / 2))
        pcall(function()
            for _ = 1, cards do
                tab:AddSection({ Name = " " })
                tab:AddLocked({ Name = "locked", Rows = 5 })
            end
        end)
    end

    local executor = "Unknown"
    pcall(function()
        if identifyexecutor then
            executor = identifyexecutor()
        end
    end)

    local BROOKHAVEN_TITLE = "RVX Hub× 128b!t Hub X"
    pcall(function()
        if Window and type(Window.SetTitle) == "function" then
            Window:SetTitle(BROOKHAVEN_TITLE)
        elseif Window and type(Window.SetName) == "function" then
            Window:SetName(BROOKHAVEN_TITLE)
        elseif Window and Window.RVXGameSection then
            if type(Window.RVXGameSection.SetTitle) == "function" then
                Window.RVXGameSection:SetTitle(BROOKHAVEN_TITLE)
            elseif type(Window.RVXGameSection.SetName) == "function" then
                Window.RVXGameSection:SetName(BROOKHAVEN_TITLE)
            else
                pcall(function()
                    Window.RVXGameSection.Title = BROOKHAVEN_TITLE
                end)
            end
        end
    end)

    local __RVXPlayers = game:GetService("Players")
    local pl = __RVXPlayers.LocalPlayer

    local RunService = game:GetService("RunService")
    local toggleHouseRGB, updatePlayerList, isUnbanActive

    local __bhConns = {}
    BH.KeyedConns = __bhConns
    local function __bhConn(key, conn)
        local old = __bhConns[key]
        if old then
            pcall(function() old:Disconnect() end)
        end
        __bhConns[key] = conn
        return conn
    end

    local __bhPendingRefresh, __bhLastSig = {}, {}
    local function __bhRefreshPlayers(key, getDropdown, getNames)
        if __bhPendingRefresh[key] then return end
        __bhPendingRefresh[key] = true
        task.delay(2, function()
            __bhPendingRefresh[key] = nil
            local ok, err = pcall(function()
                local dd = getDropdown()
                if not dd then return end
                local names = getNames()
                if type(names) ~= "table" then return end
                local sig = table.concat(names, "\n")
                if __bhLastSig[key] == sig then return end
                __bhLastSig[key] = sig
                dd:Refresh(names)
            end)
            if not ok then warn("[Brookhaven] refresh " .. key .. ": " .. tostring(err)) end
        end)
    end

    local function __bhChunked(list, fn, size, shouldStop)
        size = size or 250
        local n = 0
        for i = 1, #list do
            if shouldStop and shouldStop() then
                return false
            end
            pcall(fn, list[i])
            n = n + 1
            if n % size == 0 then
                task.wait()
            end
        end
        return true
    end

    BH.ToolNames = { "Click Fling Couch", "Click Fling Ball", "Click Kill Couch" }

    function BH.Make(inst)
        BH.Created[#BH.Created + 1] = inst
        return inst
    end

    function BH.Tidy(quiet)
        local removed = 0
        for i = #BH.Created, 1, -1 do
            local inst = BH.Created[i]
            if typeof(inst) == "Instance" and inst.Parent then
                pcall(function() inst:Destroy() end)
                removed = removed + 1
            end
            BH.Created[i] = nil
        end

        local char = pl and pl.Character
        local containers = { pl and pl:FindFirstChildOfClass("Backpack"), char }
        for _, box in ipairs(containers) do
            if box then
                for _, name in ipairs(BH.ToolNames) do
                    local t = box:FindFirstChild(name)
                    if t and t:IsA("Tool") then
                        pcall(function() t:Destroy() end)
                        removed = removed + 1
                    end
                end
            end
        end

        pcall(function()
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                hum:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                hum.PlatformStand = false
                workspace.CurrentCamera.CameraSubject = hum
            end
        end)

        if not quiet then
            pcall(function()
                WindUI:Notify({
                    Title = "จัดระเบียบแล้ว",
                    Content = "ลบสิ่งที่สคริปต์สร้างไว้ " .. removed .. " ชิ้น และคืนสถานะตัวละครแล้ว",
                    Duration = 3, Icon = "check",
                })
            end)
        end
        return removed
    end

    local function __bhLoad(url)
        if not BH.Config.ExternalScripts then
            pcall(function()
                WindUI:Notify({ Title = "ปิดการโหลดสคริปต์ภายนอก", Content = "เปิดได้ที่แท็บตั้งค่า", Duration = 4, Icon = "shield" })
            end)
            return
        end
        local ok, err = pcall(function()
            local src = game:HttpGet(url, true)
            local fn, compileErr = loadstring(src)
            if not fn then
                error(compileErr or "compile error")
            end
            return fn()
        end)
        if not ok then
            warn("[Brookhaven] โหลดสคริปต์ไม่สำเร็จ: " .. tostring(url) .. " | " .. tostring(err))
            pcall(function()
                WindUI:Notify({
                    Title = "โหลดสคริปต์ไม่สำเร็จ",
                    Content = "ลิงก์อาจเสียหรือสคริปต์ไม่ถูกต้อง",
                    Duration = 4,
                    Icon = "triangle-alert"
                })
            end)
        end
    end
    local Libary = {
        MakeNotification = function(_, opts)
            opts = opts or {}
            pcall(function()
                WindUI:Notify({
                    Title = tostring(opts.Name or "Brookhaven"),
                    Content = tostring(opts.Content or ""),
                    Duration = opts.Time or 3,
                    Icon = "bell"
                })
            end)
        end
    }

    local function getAllPlayerNames(includeLocalPlayer)
        local names = {}
        for _, player in ipairs(__RVXPlayers:GetPlayers()) do
            if includeLocalPlayer ~= false or player ~= pl then
                table.insert(names, player.Name)
            end
        end
        table.sort(names)
        return names
    end

    -- API ฟรีของเว็บไอดีเพลง (ไม่ต้องใช้คีย์) -> https://www.rvxhub.site/api/public/music
    -- เปลี่ยนโดเมนได้ด้วย getgenv().RVX_MUSIC_API ถ้าต้องการ
    local MUSIC_API_BASE = tostring((getgenv and getgenv().RVX_MUSIC_API) or "https://www.rvxhub.site"):gsub("/+$", "")

    local HttpService = game:GetService("HttpService")

    local function getRequestFunction()
        if typeof(request) == "function" then
            return request
        end
        if typeof(http_request) == "function" then
            return http_request
        end
        if typeof(syn) == "table" and typeof(syn.request) == "function" then
            return syn.request
        end
        if typeof(http) == "table" and typeof(http.request) == "function" then
            return http.request
        end
        return nil
    end

    local function requestMusicApi(url)
        local headers = {
            ["Accept"] = "application/json",
        }

        local requestFn = getRequestFunction()
        if requestFn then
            local ok, response = pcall(function()
                return requestFn({
                    Url = url,
                    Method = "GET",
                    Headers = headers,
                })
            end)
            if not ok then
                return nil, "request() error: " .. tostring(response)
            end
            if not response then
                return nil, "request() returned nothing"
            end

            local body = response.Body or response.body
            local status = tonumber(response.StatusCode or response.Status or 200) or 200
            if status < 200 or status >= 300 then
                return nil, "HTTP " .. tostring(status) .. ": " .. tostring(body or "")
            end
            if not body or body == "" then
                return nil, "response body ว่างเปล่า"
            end
            return body, nil
        end

        local ok2, response2 = pcall(function()
            return HttpService:RequestAsync({
                Url = url,
                Method = "GET",
                Headers = headers,
            })
        end)
        if not ok2 then
            return nil, "ไม่พบฟังก์ชัน request/http_request และ HttpService ก็ใช้ไม่ได้: " .. tostring(response2)
        end
        if response2 and response2.StatusCode and response2.StatusCode ~= 200 then
            return nil, "HTTP " .. tostring(response2.StatusCode) .. ": " .. tostring(response2.Body or "")
        end
        if response2 and response2.Body and response2.Body ~= "" then
            return response2.Body, nil
        end
        return nil, "ไม่พบฟังก์ชัน request/http_request ในตัวรันสคริปต์นี้"
    end

    local function decodeMusicResponse(body)
        local ok, data = pcall(function()
            return HttpService:JSONDecode(body)
        end)
        if not ok or type(data) ~= "table" then
            return nil
        end

        if #data > 0 then
            return data, nil
        end

        for _, key in ipairs({ "songs", "data", "results", "items" }) do
            if type(data[key]) == "table" then
                return data[key], data
            end
        end

        return {}, data
    end

    -- ล้างชื่อเพลง: ตัดไอดี/ตัวคั่น/เครื่องหมายถูกที่ติดมากับชื่อ (ใช้เฉพาะ pattern ASCII เพื่อไม่ทำลายตัวอักษรไทย)
    local function cleanSongTitle(name, id)
        local s = tostring(name or "")
        s = s:gsub("[%c]+", " ")
        s = s:gsub("\226\156\147", "")
        s = s:gsub("\226\156\148", "")
        if id and id ~= "" then
            s = s:gsub(id, "")
        end
        s = s:gsub("%d%d%d%d%d%d%d%d+", "")
        s = s:gsub("%s+", " ")
        s = s:gsub("^[%s|/%-:]+", "")
        s = s:gsub("[%s|/%-:]+$", "")
        if s == "" then
            s = "เพลง " .. tostring(id or "")
        end
        return s
    end

    local function coverFromSong(song)
        for _, key in ipairs({ "cover", "coverUrl", "cover_url", "coverImage", "image", "imageUrl", "image_url", "thumbnail", "thumbnailUrl", "thumb", "artwork", "art" }) do
            local v = song[key]
            if type(v) == "string" and v ~= "" then
                if v:sub(1, 1) == "/" and v:sub(2, 2) ~= "/" then
                    return MUSIC_API_BASE .. v
                end
                return v
            end
        end
        return nil
    end

    local function normalizeSong(song)
        if type(song) ~= "table" then
            return nil
        end

        local id = song.id or song.ID or song.songId or song.songID
        local name = song.name or song.Name or song.title or song.Title
        if id == nil then
            return nil
        end

        id = tostring(id)
        local votes = tonumber(song.votes or song.Votes) or 0
        local title = cleanSongTitle(name, id)
        local sub = "ID " .. id
        if votes > 0 then
            sub = sub .. "  ·  " .. tostring(votes) .. " โหวต"
        end

        return {
            ID = id,
            Name = title,
            RawName = tostring(name or ""),
            Sub = sub,
            Cover = coverFromSong(song),
            Votes = votes,
            Banned = song.banned == true or song.Banned == true,
            AddedAt = song.addedAt or song.AddedAt,
        }
    end

    local MUSIC_SAFETY_MAX_PAGES = 60
    local MUSIC_DROPDOWN_MAX = 300

    local function addedAtValue(song)
        local v = song.AddedAt
        if v == nil then
            return nil
        end
        if type(v) == "number" then
            return v
        end
        local s = tostring(v)
        return tonumber(s) or s
    end

    local function fetchAllMusicSongs(progressCb)
        local songs = {}
        local seen = {}

        local function fetchPage(limit, offset, cursor)
            -- API ใหม่: /api/public/music?limit=<=100&page=N&sort=new (limit สูงสุด 100 ต่อหน้า)
            limit = math.min(limit, 100)
            local url = MUSIC_API_BASE .. "/api/public/music?sort=new&limit=" .. tostring(limit)
            if offset > 0 then
                url = url .. "&page=" .. tostring(math.floor(offset / limit) + 1)
            end

            local body, err = requestMusicApi(url)
            if not body then
                return nil, err
            end

            local page, meta = decodeMusicResponse(body)
            if type(page) ~= "table" then
                return nil, "รูปแบบข้อมูลจาก API ไม่ถูกต้อง"
            end

            local added = 0
            for _, rawSong in ipairs(page) do
                local song = normalizeSong(rawSong)
                if song and not seen[song.ID] then
                    seen[song.ID] = true
                    song.Order = #songs + 1
                    table.insert(songs, song)
                    added = added + 1
                end
            end
            return #page, added, meta
        end

        local limit, got, added, meta, lastErr
        for _, tryLimit in ipairs({ 100 }) do
            local g, a, m = fetchPage(tryLimit, 0, nil)
            if g then
                limit, got, added, meta = tryLimit, g, a, m
                break
            end
            lastErr = a
        end
        if not got then
            local mine = BH.MySongs and BH.MySongs.Merge({}) or {}
            if #mine > 0 then
                return mine
            end
            return nil, lastErr or "โหลดรายการเพลงไม่สำเร็จ"
        end
        if progressCb then progressCb(#songs) end

        local pageSize = math.max(got, 1)
        local guard = 0
        while got > 0 and guard < MUSIC_SAFETY_MAX_PAGES do
            guard = guard + 1

            local total = meta and tonumber(meta.total or meta.count or meta.totalCount)
            if total and #songs >= total then
                break
            end
            local curPage, allPages = meta and tonumber(meta.page), meta and tonumber(meta.pages)
            if curPage and allPages and curPage >= allPages then
                break
            end

            local cursor = meta and (meta.nextCursor or meta.next_cursor or meta.cursor)
            if cursor == "" then cursor = nil end

            task.wait(0.35)
            local nextGot, nextAdded, nextMeta = fetchPage(pageSize, #songs, cursor)
            if not nextGot or nextAdded == 0 then
                break
            end
            got, meta = nextGot, nextMeta
            if progressCb then progressCb(#songs) end
        end

        local hasDates = false
        for _, s in ipairs(songs) do
            if s.AddedAt ~= nil then hasDates = true break end
        end

        if hasDates then
            table.sort(songs, function(x, y)
                local a, b = addedAtValue(x), addedAtValue(y)
                if a == nil and b ~= nil then return false end
                if a ~= nil and b == nil then return true end
                if a ~= nil and b ~= nil and a ~= b then
                    if type(a) == type(b) then
                        return a > b
                    end
                    return tostring(a) > tostring(b)
                end
                return x.Order > y.Order
            end)
        end

        return BH.MySongs and BH.MySongs.Merge(songs) or songs
    end


    -- ===== คลังเพลงของฉัน: เก็บในเครื่อง (ไฟล์ RVXHub_mysongs.json) =====
    do
        local FILE = "RVXHub_mysongs.json"
        local list = {}
        local shadow = {}
        local loaded = false
        local canFile = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
        local M = { CanSave = canFile }

        local function load()
            if loaded then return end
            loaded = true
            if not canFile then return end
            pcall(function()
                if isfile(FILE) then
                    local data = HttpService:JSONDecode(readfile(FILE))
                    if type(data) == "table" then
                        for _, e in ipairs(data) do
                            if type(e) == "table" and e.id and tostring(e.id):match("^%d+$") then
                                list[#list + 1] = { id = tostring(e.id), name = tostring(e.name or "") }
                            end
                        end
                    end
                end
            end)
        end

        local function save()
            if not canFile then return false end
            return (pcall(function()
                writefile(FILE, HttpService:JSONEncode(list))
            end))
        end

        local function find(id)
            for i, e in ipairs(list) do
                if e.id == id then return i, e end
            end
            return nil
        end

        local function toSong(e)
            local title = e.name ~= "" and e.name or ("เพลง " .. e.id)
            return {
                ID = e.id, Name = title, RawName = title,
                Sub = "ID " .. e.id .. "  ·  คลังของฉัน",
                Mine = true, Votes = 0, Order = 0,
            }
        end

        function M.Has(id) load() return find(tostring(id)) ~= nil end
        function M.GetName(id)
            load()
            local _, e = find(tostring(id))
            return e and e.name or nil
        end
        function M.Count() load() return #list end

        -- เพิ่มหรือเปลี่ยนชื่อ (ถ้ามีไอดีนี้อยู่แล้ว) คืน true, บันทึกลงไฟล์สำเร็จหรือไม่
        function M.Add(id, name)
            load()
            id = tostring(id)
            name = tostring(name or "")
            local i, e = find(id)
            if e then
                e.name = name
            else
                list[#list + 1] = { id = id, name = name }
            end
            return true, save()
        end

        -- คืน true, เพลงเดิมจากคลังหลักที่เคยถูกซ่อนไว้ (ถ้ามี)
        function M.Remove(id)
            load()
            id = tostring(id)
            local i = find(id)
            if not i then return false end
            table.remove(list, i)
            save()
            local back = shadow[id]
            shadow[id] = nil
            return true, back
        end

        -- เพลงของฉันขึ้นก่อน (ล่าสุดอยู่บนสุด) ตามด้วยเพลงจากคลังหลักที่ไอดีไม่ซ้ำ
        function M.Merge(songs)
            load()
            local out, seen = {}, {}
            for i = #list, 1, -1 do
                out[#out + 1] = toSong(list[i])
                seen[list[i].id] = true
            end
            for _, song in ipairs(songs or {}) do
                if not song.Mine then
                    if seen[song.ID] then
                        shadow[song.ID] = song
                    else
                        seen[song.ID] = true
                        out[#out + 1] = song
                    end
                end
            end
            return out
        end

        -- ดึงชื่อเพลงจาก Roblox จากไอดีเสียง (ไม่ได้คืน nil)
        function M.LookupName(id)
            local ok, info = pcall(function()
                return game:GetService("MarketplaceService"):GetProductInfo(tonumber(id), Enum.InfoType.Asset)
            end)
            if ok and type(info) == "table" and type(info.Name) == "string" then
                local n = info.Name:gsub("[%c]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
                if n ~= "" then return n end
            end
            return nil
        end

        BH.MySongs = M
    end

    -- ===== เล่นเพลงผ่านสเก็ตบอร์ด (ใช้ร่วมกันทั้งแท็บเพลงและหน้าต่างเล็ก) =====
    -- ข้อมูลจากดัมพ์ Player8Handler: remote = RE["1NoMoto1rVehicle1s"],
    -- คำสั่ง PickingScooterMusicText / PickingScooterMusicPlay / PickingScooterMusicStop
    -- เสียงเพลงอยู่ที่ Workspace.<ชื่อเรา>.NoMotorVehicleModel.Middle.PlayersChoice
    BH.MusicTarget = "boombox" -- "boombox" หรือ "skate"
    do
        local REMOTE = "1NoMoto1rVehicle1s"
        local SELECT, PLAY, STOP = "PickingScooterMusicText", "PickingScooterMusicPlay", "PickingScooterMusicStop"
        local variant = nil -- รูปแบบอาร์กิวเมนต์ที่ใช้ได้จริง จำไว้ใช้ครั้งต่อไป
        local S = {}

        local function getRemote()
            local RE = game:GetService("ReplicatedStorage"):FindFirstChild("RE")
            return RE and RE:FindFirstChild(REMOTE)
        end
        local function model()
            local char = game:GetService("Players").LocalPlayer.Character
            return char and char:FindFirstChild("NoMotorVehicleModel")
        end
        local function sound()
            local m = model()
            local mid = m and m:FindFirstChild("Middle")
            return mid and mid:FindFirstChild("PlayersChoice")
        end
        local function waitId(idStr, sec)
            local t0 = os.clock()
            while os.clock() - t0 < sec do
                local snd = sound()
                if snd and tostring(snd.SoundId):find(idStr, 1, true) then
                    return true
                end
                task.wait(0.1)
            end
            return false
        end

        -- [อัปเดตเกม] ลำดับจริงที่เกมยิงตอนกดเลือกเพลง (จับจากรายงาน BH_music_report):
        --   1) PickingScooterMusicPlay "" nil      (เปิดสถานะเล่น)
        --   2) สั่งหยุดแหล่งเพลงอื่นทั้งหมด 10 คำสั่ง
        --   3) PickingScooterMusicText <id> nil true  (เลือกเพลง -> SoundId เปลี่ยน + เริ่มเล่นเอง)
        local OTHER_STOPS = {
            { "1Player1sCa1r", "MusicStop" },
            { "PlayerToolEvent", "ToolMusicStop" },
            { "Props", "PropMusicStop" },
            { "1Player1sCa1r", "WickedGramophoneMusicStop" },
            { "1Player1sCa1r", "VehicleMusicStop" },
            { "1Hors1eRemot1e", "HorseMusicStop" },
            { "1Player1sCa1r", "CarMusicStop" },
            { "1Player1sCa1r", "CarMusicStop" },
            { "1Player1sCa1r", "MusicStop" },
            { "1Player1sHous1e", "PickingHouseMusicStop" },
        }
        local function stopOthers()
            local RE = game:GetService("ReplicatedStorage"):FindFirstChild("RE")
            if not RE then return end
            for _, e in ipairs(OTHER_STOPS) do
                local rem = RE:FindFirstChild(e[1])
                if rem then pcall(function() rem:FireServer(e[2], "", nil, true) end) end
            end
        end

        local VARIANTS = {
            -- 1) เหมือนเกมเป๊ะ: Play "" -> หยุดอย่างอื่น -> เลือกเพลง
            function(r, id)
                r:FireServer(PLAY, "", nil)
                task.wait(0.1)
                stopOthers()
                task.wait(0.1)
                r:FireServer(SELECT, id, nil, true)
            end,
            -- 2) Play "" แล้วเลือกเพลงเลย
            function(r, id) r:FireServer(PLAY, "", nil); task.wait(0.15); r:FireServer(SELECT, id, nil, true) end,
            -- 3) เลือกเพลงอย่างเดียว (ที่เกมใช้ตอนเปลี่ยนเพลงขณะเล่นอยู่)
            function(r, id) r:FireServer(SELECT, id, nil, true) end,
            -- 4) หยุดอย่างอื่นก่อนแล้วเลือกเพลง
            function(r, id) stopOthers(); task.wait(0.1); r:FireServer(SELECT, id, nil, true) end,
            -- วิธีเก่า (เผื่อเกมย้อนกลับ)
            function(r, id) r:FireServer(PLAY, id, nil, true) end,
            function(r, id) r:FireServer(SELECT, id); task.wait(0.15); r:FireServer(PLAY, id) end,
            function(r, id) r:FireServer(SELECT, id, nil, true); task.wait(0.15); r:FireServer(PLAY, id, nil, true) end,
        }

        function S.Has() return model() ~= nil end

        -- shouldCancel: ฟังก์ชันคืน true ถ้าผู้ใช้สั่งยกเลิกระหว่างรอ
        function S.Play(songId, shouldCancel)
            shouldCancel = shouldCancel or function() return false end
            local remote = getRemote()
            if not remote then
                return false, "ไม่พบ RE." .. REMOTE
            end
            if not model() then
                return false, "ยังไม่ได้เปิดสเก็ตบอร์ด (เสกจากเมนูเกมก่อน)"
            end
            local idStr = tostring(songId):gsub("%s+", "")
            -- [อัปเดตเกม] ไม่ยิง STOP นำหน้าแล้ว เพราะเกมเองไม่ทำ และมันรีเซ็ตสถานะเล่นจนเซิร์ฟเวอร์ไม่รับเพลง
            if shouldCancel() then return false, "ยกเลิกการเล่น" end

            local order = {}
            if variant then order[1] = variant end
            for i = 1, #VARIANTS do
                if i ~= variant then order[#order + 1] = i end
            end
            for _, v in ipairs(order) do
                if shouldCancel() then return false, "ยกเลิกการเล่น" end
                pcall(VARIANTS[v], remote, idStr)
                if waitId(idStr, 2) then
                    variant = v
                    print("[Skateboard] เล่นสำเร็จด้วยรูปแบบที่", v, idStr)
                    return true
                end
            end
            return false, "สเก็ตบอร์ดไม่ตอบรับคำสั่งเพลง"
        end

        function S.Stop()
            local remote = getRemote()
            if remote then
                pcall(function() remote:FireServer(STOP, "", nil, true) end)
            end
        end

        BH.Skate = S
    end

    local BHMode = (function()
        local TweenService = game:GetService("TweenService")
        local UserInputService = game:GetService("UserInputService")

        local T = {
            bg = Color3.fromRGB(28, 28, 30),
            card = Color3.fromRGB(44, 44, 46),
            card2 = Color3.fromRGB(62, 62, 66),
            text = Color3.fromRGB(245, 245, 247),
            sub = Color3.fromRGB(152, 152, 160),
            blue = Color3.fromRGB(10, 132, 255),
            green = Color3.fromRGB(48, 209, 88),
            red = Color3.fromRGB(255, 69, 58),
            white = Color3.fromRGB(255, 255, 255),
        }
        local F_REG, F_MED, F_BOLD = Enum.Font.Gotham, Enum.Font.GothamMedium, Enum.Font.GothamBold

        local function mk(class, props, parent)
            local inst = Instance.new(class)
            for k, v in pairs(props or {}) do
                inst[k] = v
            end
            if parent then
                inst.Parent = parent
            end
            return inst
        end

        local function corner(parent, r)
            return mk("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
        end

        local function stroke(parent, transparency)
            return mk("UIStroke", {
                Color = T.white,
                Transparency = transparency or 0.9,
                Thickness = 1,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }, parent)
        end

        local function tween(inst, t, props)
            pcall(function()
                TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
            end)
        end

        local function viewport()
            local cam = workspace.CurrentCamera
            return (cam and cam.ViewportSize) or Vector2.new(800, 600)
        end

        local function getHost()
            local host = nil
            pcall(function()
                if gethui then
                    host = gethui()
                end
            end)
            if not host then
                host = pl:FindFirstChildOfClass("PlayerGui") or pl:WaitForChild("PlayerGui")
            end
            return host
        end

        local function removeOld(name)
            local roots = {}
            pcall(function()
                if gethui then
                    table.insert(roots, gethui())
                end
            end)
            pcall(function()
                table.insert(roots, pl:FindFirstChildOfClass("PlayerGui"))
            end)
            for _, root in ipairs(roots) do
                pcall(function()
                    local old = root:FindFirstChild(name)
                    while old do
                        old:Destroy()
                        old = root:FindFirstChild(name)
                    end
                end)
            end
        end

        local function track(obj)
            pcall(function()
                local R = getgenv().RVX
                if R and R.Track then
                    R.Track(obj)
                end
            end)
        end

        local function pressable(btn, base, pressed)
            btn.MouseButton1Down:Connect(function()
                tween(btn, 0.08, { BackgroundColor3 = pressed })
            end)
            local function release()
                tween(btn, 0.18, { BackgroundColor3 = base })
            end
            btn.MouseButton1Up:Connect(release)
            btn.MouseLeave:Connect(release)
        end

        local function digitsOf(text)
            local d = tostring(text or ""):match("%d+")
            if d and #d >= 3 then
                return d
            end
            return nil
        end


        -- [FIX] หยุดเพลง: เช็กเฉพาะเสียงของลำโพง/เพลงที่เราเพิ่งสั่ง ไม่ยุ่งกับเสียงอื่นของตัวละคร
        local __rvxMuted = {}
        local __rvxLastId = nil

        local function __rvxIsBoomTool(inst)
            local tool = inst:FindFirstAncestorWhichIsA("Tool")
            return tool ~= nil and tool.Name:lower():find("boombox", 1, true) ~= nil
        end

        local function __rvxBoomSounds()
            local list = {}
            local char = pl.Character
            local backpack = pl:FindFirstChildOfClass("Backpack")
            for _, root in ipairs({ char, backpack }) do
                if root then
                    for _, d in ipairs(root:GetDescendants()) do
                        if d:IsA("Sound") then
                            local byId = __rvxLastId ~= nil and tostring(d.SoundId):find(__rvxLastId, 1, true) ~= nil
                            if byId or __rvxIsBoomTool(d) then
                                table.insert(list, d)
                            end
                        end
                    end
                end
            end
            return list
        end

        local function __rvxAnyPlaying()
            for _, snd in ipairs(__rvxBoomSounds()) do
                if snd.IsPlaying and snd.Volume > 0 then
                    return true
                end
            end
            return false
        end

        local function __rvxRestoreVolume()
            for snd, vol in pairs(__rvxMuted) do
                pcall(function()
                    if snd and snd.Parent then
                        snd.Volume = vol
                    end
                end)
            end
            __rvxMuted = {}
        end

        local function __rvxWaitSilent(sec)
            local t0 = os.clock()
            while os.clock() - t0 < sec do
                if not __rvxAnyPlaying() then
                    return true
                end
                task.wait(0.1)
            end
            return not __rvxAnyPlaying()
        end

        -- beforePlay = true: เรียกก่อนเล่นเพลงใหม่ จะไม่เก็บลำโพงและไม่ปิดเสียง (กันลำโพงหลุดมือ)
        local function __rvxHardStop(fireFn, beforePlay)
            local char = pl.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local RE = game:GetService("ReplicatedStorage"):FindFirstChild("RE")
            local toolEvent = RE and RE:FindFirstChild("PlayerToolEvent")

            pcall(fireFn)
            task.wait(0.1)

            local tool
            if char then
                tool = char:FindFirstChild("Boombox")
                if not tool then
                    for _, c in ipairs(char:GetChildren()) do
                        if c:IsA("Tool") and c.Name:lower():find("boombox", 1, true) then
                            tool = c
                        end
                    end
                end
                if not tool and not beforePlay then
                    local bp = pl:FindFirstChildOfClass("Backpack")
                    local inBag = bp and bp:FindFirstChild("Boombox")
                    if inBag and hum then
                        pcall(function() hum:EquipTool(inBag) end)
                        task.wait(0.25)
                        tool = char:FindFirstChild("Boombox")
                    end
                end
            end

            -- ลำโพงหยุดเพลงเมื่อส่งไอดีว่าง (ต้องถืออยู่)
            if tool and toolEvent then
                pcall(function()
                    toolEvent:FireServer("ToolMusicText", "", nil, true)
                end)
                task.wait(0.1)
            end

            if __rvxWaitSilent(0.8) or beforePlay then
                return
            end

            -- กดหยุดเองแล้วยังดังอยู่: เก็บลำโพง
            if hum then
                pcall(function() hum:UnequipTools() end)
            end
            if __rvxWaitSilent(0.8) then
                return
            end

            -- สุดท้าย: ปิดเสียงฝั่งเราเอง (คืนค่าตอนเล่นเพลงใหม่)
            for _, snd in ipairs(__rvxBoomSounds()) do
                if snd.IsPlaying and snd.Volume > 0 then
                    __rvxMuted[snd] = snd.Volume
                    pcall(function() snd.Volume = 0 end)
                end
            end
        end

        local MusicCore = {}
        do
            local TOOL = "Boombox"
            local STOPS = {
                { "1Player1sCa1r", "MusicStop" },
                { "Props", "PropMusicStop" },
                { "1Player1sCa1r", "WickedGramophoneMusicStop" },
                { "1NoMoto1rVehicle1s", "PickingScooterMusicStop" },
                { "1Player1sCa1r", "VehicleMusicStop" },
                { "1Hors1eRemot1e", "HorseMusicStop" },
                { "1Player1sCa1r", "CarMusicStop" },
                { "1Player1sHous1e", "PickingHouseMusicStop" },
            }

            local function getRE()
                return game:GetService("ReplicatedStorage"):FindFirstChild("RE")
            end

            local function find()
                local char = pl.Character
                local backpack = pl:FindFirstChildOfClass("Backpack")
                local exact = (char and char:FindFirstChild(TOOL)) or (backpack and backpack:FindFirstChild(TOOL))
                if exact then
                    return exact
                end
                for _, container in ipairs({ char, backpack }) do
                    if container then
                        for _, child in ipairs(container:GetChildren()) do
                            if child:IsA("Tool") and child.Name:lower():find("boombox", 1, true) then
                                return child
                            end
                        end
                    end
                end
                return nil
            end

            local function spawnTool()
                local tool = find()
                if tool then
                    return tool
                end
                local ok, err = pcall(function()
                    local RE = game:GetService("ReplicatedStorage"):WaitForChild("RE", 5)
                    RE:WaitForChild("1Too1l", 5):InvokeServer("PickingTools", TOOL)
                end)
                if not ok then
                    warn("[Boombox] spawn error:", err)
                    return nil
                end
                local backpack = pl:FindFirstChildOfClass("Backpack") or pl:WaitForChild("Backpack", 3)
                return find() or (backpack and backpack:WaitForChild(TOOL, 3))
            end

            local function equip(tool)
                local char = pl.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if not tool or not hum then
                    return false
                end
                if tool.Parent ~= char then
                    pcall(function()
                        hum:EquipTool(tool)
                    end)
                    if tool.Parent ~= char then
                        tool.Parent = char
                    end
                end
                return tool.Parent == char
            end

            function MusicCore.Stop()
                if BH.MusicTarget == "skate" then
                    BH.Skate.Stop()
                    return
                end
                local RE = getRE()
                if not RE then
                    return
                end
                for _, c in ipairs(STOPS) do
                    local r = RE:FindFirstChild(c[1])
                    if r then
                        pcall(function()
                            r:FireServer(c[2], "", nil, true)
                        end)
                    end
                end
            end

            function MusicCore.Play(songId)
                if BH.MusicTarget == "skate" then
                    return BH.Skate.Play(songId)
                end
                local RE = getRE()
                local toolEvent = RE and RE:FindFirstChild("PlayerToolEvent")
                if not toolEvent then
                    return false, "ไม่พบระบบลำโพงของเกม"
                end

                local tool = spawnTool()
                if not tool then
                    return false, "รับลำโพงไม่สำเร็จ ลองใหม่อีกครั้ง"
                end
                if not equip(tool) then
                    return false, "ถือลำโพงไม่สำเร็จ ลองใหม่อีกครั้ง"
                end
                task.wait(0.5)

                tool = find()
                if not tool then
                    return false, "ลำโพงหายก่อนส่งคำสั่ง ลองใหม่อีกครั้ง"
                end
                if tool.Parent ~= pl.Character then
                    equip(tool)
                    task.wait(0.3)
                end

                local idStr = tostring(songId):gsub("%s+", "")
                __rvxHardStop(MusicCore.Stop, true)
                task.wait(0.3)

                __rvxLastId = idStr
                __rvxRestoreVolume()
                local ok, err = pcall(function()
                    toolEvent:FireServer("ToolMusicText", idStr, nil, true)
                end)
                if not ok then
                    return false, "เล่นเพลงไม่สำเร็จ: " .. tostring(err)
                end
                return true
            end
        end

        -- ไอคอนจากแผ่นสไปรต์เดียวกับเมนูหลัก (ค่าตรงกับ STYLE.IconSheet / ICON_INDEX ใน rvxui.lua)
        local ICON_SHEET, ICON_CELL, ICON_COLS = "rbxassetid://104485999216177", 64, 16
        local ICON_IDX = {
            close = 0, plus = 3, minus = 4, search = 12, bolt = 13, minimize = 24, music = 25,
            ["chevron-right"] = 41, maximize = 49, refresh = 50, play = 83, stop = 85, volume = 86, bike = 141,
        }
        local function setIcon(img, name)
            local idx = ICON_IDX[name]
            if idx then
                img.ImageRectOffset = Vector2.new((idx % ICON_COLS) * ICON_CELL, math.floor(idx / ICON_COLS) * ICON_CELL)
            end
        end
        local function uiIcon(name, parent, px, color, inLayout)
            local img = mk("ImageLabel", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Image = ICON_SHEET,
                ImageColor3 = color or T.white,
                ImageRectSize = Vector2.new(ICON_CELL, ICON_CELL),
                Size = UDim2.fromOffset(px, px),
            }, parent)
            if not inLayout then
                img.AnchorPoint = Vector2.new(0.5, 0.5)
                img.Position = UDim2.fromScale(0.5, 0.5)
            end
            setIcon(img, name)
            return img
        end

        local BRAND_LOGO = "rbxassetid://105425268579832" -- โลโก้ค่าย (STYLE.Logo ใน rvxui.lua)
        local coverAssetCache = {}
        local function coverHash(str)
            local h = 5381
            for i = 1, #str do
                h = (h * 33 + string.byte(str, i)) % 4294967296
            end
            return h
        end
        -- แปลงลิงก์ปก (https) เป็น asset ที่ใช้ได้ แล้วเรียก cb(asset) หรือ cb(nil) ถ้าโหลดไม่ได้
        local function resolveCover(url, cb)
            if type(url) ~= "string" or url == "" then
                cb(nil)
                return
            end
            if url:match("^rbxassetid://") or url:match("^rbxthumb://") then
                cb(url)
                return
            end
            if not url:match("^https://") then
                cb(nil)
                return
            end
            local cached = coverAssetCache[url]
            if cached ~= nil then
                cb(cached or nil)
                return
            end
            task.spawn(function()
                local asset = false
                pcall(function()
                    local rq = (typeof(request) == "function" and request)
                        or (typeof(http_request) == "function" and http_request)
                        or (typeof(syn) == "table" and typeof(syn.request) == "function" and syn.request)
                    local getAsset = getcustomasset or getsynasset
                    if not (rq and writefile and getAsset) then
                        return
                    end
                    if makefolder and isfolder and not isfolder("RVXHub_covers") then
                        pcall(makefolder, "RVXHub_covers")
                    end
                    local file = "RVXHub_covers/c" .. string.format("%08x", coverHash(url)) .. ".png"
                    if not (isfile and isfile(file)) then
                        local res = rq({ Url = url, Method = "GET" })
                        local body = res and (res.Body or res.body)
                        local status = tonumber(res and (res.StatusCode or res.Status)) or 200
                        if status < 200 or status >= 300 or type(body) ~= "string" or #body < 64 or #body > 3 * 1024 * 1024 then
                            return
                        end
                        writefile(file, body)
                    end
                    asset = getAsset(file)
                end)
                coverAssetCache[url] = asset
                cb(asset or nil)
            end)
        end

        local currentMini = nil
        local function buildMini(opts)
            opts = opts or {}
            removeOld("RVXBHMusic")

            local RunService = game:GetService("RunService")
            local conns = {}
            local alive = true
            local function bind(conn)
                table.insert(conns, conn)
                return conn
            end

            -- โทนเดียวกับเมนูหลัก RVX: พื้นเข้มโปร่ง + ม่วง Violet
            local M = {
                bg = Color3.fromRGB(20, 20, 24),
                card = Color3.fromRGB(30, 30, 35),
                raised = Color3.fromRGB(44, 44, 50),
                field = Color3.fromRGB(11, 11, 14),
                accent = Color3.fromRGB(124, 92, 255),
                accentSoft = Color3.fromRGB(205, 196, 255),
                text = Color3.fromRGB(240, 240, 244),
                sub = Color3.fromRGB(160, 160, 174),
                green = Color3.fromRGB(48, 209, 162),
                red = Color3.fromRGB(255, 82, 100),
                white = Color3.fromRGB(255, 255, 255),
                barA = Color3.fromRGB(112, 72, 255), -- คลื่นเพลง: ม่วงน้ำเงิน
                barB = Color3.fromRGB(204, 44, 214), -- คลื่นเพลง: ม่วงชมพู
            }

            local gui = mk("ScreenGui", {
                Name = "RVXBHMusic",
                ResetOnSpawn = false,
                IgnoreGuiInset = true,
                DisplayOrder = 120,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            }, getHost())
            track(gui)

            -- ===== ขนาด: เกือบจัตุรัส ขนาดเดียวกันทั้งมือถือและคอม =====
            local HEAD_H, PILL_H, PAD = 30, 36, 8
            local W_FULL, H_FULL = 268, 176
            local function calcSize()
                local vp = viewport()
                return math.max(220, math.min(W_FULL, vp.X - 12)), math.max(150, math.min(H_FULL, vp.Y - 12))
            end
            local function calcPillW()
                return math.max(220, math.min(252, viewport().X - 12))
            end
            local W, H = calcSize()
            local PW = calcPillW()
            local collapsed = false
            local left, top
            do
                local vp = viewport()
                left = math.floor((vp.X - W) / 2)
                top = 26 -- ขยับลงจากเดิม (10) เพื่อไม่ให้ชิดขอบบน
            end

            local root = mk("Frame", {
                Name = "Root",
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(W, H),
                Position = UDim2.fromOffset(left, top),
            }, gui)
            local uiScale = mk("UIScale", { Scale = 0.92 }, root)

            local win = mk("Frame", {
                Name = "Window",
                BackgroundColor3 = M.bg,
                BackgroundTransparency = 0.1,
                BorderSizePixel = 0,
                ClipsDescendants = true,
                Size = UDim2.fromScale(1, 1),
            }, root)
            corner(win, 14)
            stroke(win, 0.86)

            local full = mk("Frame", { Name = "Full", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, win)
            local pill = mk("Frame", { Name = "Pill", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, win)

            local badgeCovers = {}
            local function iconBadge(parent, x, y)
                local b = mk("Frame", {
                    Position = UDim2.fromOffset(x, y),
                    Size = UDim2.fromOffset(24, 24),
                    BackgroundColor3 = M.accent,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                }, parent)
                corner(b, 7)
                local fallbackIco = uiIcon("music", b, 13, M.white)
                -- ปก: ไม่เล่น = โลโก้ค่าย / กำลังเล่น = ปกเพลง (ถ้าโหลดรูปไม่ได้จะเห็นไอคอนด้านล่างแทน)
                local cv = mk("ImageLabel", {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.fromScale(1, 1),
                    ScaleType = Enum.ScaleType.Crop,
                    Image = BRAND_LOGO,
                    ZIndex = 2,
                }, b)
                corner(cv, 7)
                badgeCovers[#badgeCovers + 1] = cv
                -- โลโก้มีพื้นโปร่งใส ไอคอนโน้ตเพลงด้านหลังเลยโผล่ทับ -> ซ่อนไว้ แสดงเฉพาะตอนรูปโหลดไม่ได้
                local function syncFallback()
                    fallbackIco.Visible = false
                    task.spawn(function()
                        local waited = 0
                        while cv.Parent and not cv.IsLoaded and waited < 3 do
                            task.wait(0.2)
                            waited = waited + 0.2
                        end
                        if cv.Parent then
                            fallbackIco.Visible = not cv.IsLoaded
                        end
                    end)
                end
                cv:GetPropertyChangedSignal("Image"):Connect(syncFallback)
                syncFallback()
                return b
            end

            local function smallBtn(parent, iconName, w, posX)
                local b = mk("TextButton", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, posX, 0.5, 0),
                    Size = UDim2.fromOffset(w, 22),
                    BackgroundColor3 = M.raised,
                    BackgroundTransparency = 0.35,
                    AutoButtonColor = false,
                    Text = "",
                    BorderSizePixel = 0,
                }, parent)
                corner(b, 7)
                uiIcon(iconName, b, 12, M.sub)
                return b
            end

            -- ===== หัวหน้าต่าง: ไอคอน + แท็บ (เล่น / รายการ / ของฉัน) + ย่อ + ปิด =====
            local header = mk("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD_H) }, full)
            iconBadge(header, 7, 3)
            local closeBtn = smallBtn(header, "close", 24, -6)
            local minBtn = smallBtn(header, "minus", 24, -34)

            local seg = mk("Frame", {
                Position = UDim2.fromOffset(38, 4),
                Size = UDim2.new(1, -(38 + 64), 0, 22),
                BackgroundColor3 = M.field,
                BorderSizePixel = 0,
            }, header)
            corner(seg, 8)
            local segPill = mk("Frame", {
                Position = UDim2.new(0, 2, 0, 2),
                Size = UDim2.new(1 / 3, -4, 1, -4),
                BackgroundColor3 = M.accent,
                BorderSizePixel = 0,
            }, seg)
            corner(segPill, 6)
            local TABS = { "play", "all", "mine" }
            local TAB_TEXT = { play = "เล่น", all = "รายการ", mine = "ของฉัน" }
            local tabBtns = {}
            for i, key in ipairs(TABS) do
                tabBtns[key] = mk("TextButton", {
                    Position = UDim2.new((i - 1) / 3, 0, 0, 0),
                    Size = UDim2.new(1 / 3, 0, 1, 0),
                    BackgroundTransparency = 1,
                    AutoButtonColor = false,
                    Font = F_BOLD,
                    Text = TAB_TEXT[key],
                    TextSize = 12,
                    TextColor3 = (key == "play") and M.white or M.sub,
                }, seg)
            end

            mk("Frame", {
                Position = UDim2.fromOffset(0, HEAD_H - 1),
                Size = UDim2.new(1, 0, 0, 1),
                BackgroundColor3 = M.white,
                BackgroundTransparency = 0.92,
                BorderSizePixel = 0,
            }, full)

            local body = mk("Frame", {
                Name = "Body",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, HEAD_H),
                Size = UDim2.new(1, 0, 1, -HEAD_H),
            }, full)

            -- ===== หน้า "เล่น": คลื่นเพลง + สถานะ + ช่องรหัส + ปุ่มเล่น =====
            local playPage = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, body)

            local visBox = mk("Frame", {
                Position = UDim2.fromOffset(PAD, PAD),
                Size = UDim2.new(1, -2 * PAD, 0, 64),
                BackgroundColor3 = M.field,
                BorderSizePixel = 0,
                ClipsDescendants = true,
            }, playPage)
            corner(visBox, 10)
            stroke(visBox, 0.9)
            local barHolder = mk("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(7, 7),
                Size = UDim2.new(1, -14, 1, -14),
            }, visBox)
            local BAR_N = 28
            local bars, barCur = {}, {}
            for i = 1, BAR_N do
                local b = mk("Frame", {
                    AnchorPoint = Vector2.new(0, 1),
                    Position = UDim2.new((i - 1) / BAR_N, 1, 1, 0),
                    Size = UDim2.new(1 / BAR_N, -2, 0.1, 0),
                    BackgroundColor3 = M.barA,
                    BorderSizePixel = 0,
                }, barHolder)
                corner(b, 99)
                bars[i] = b
                barCur[i] = 0.1
            end

            local statusRow = mk("Frame", {
                Position = UDim2.new(0, PAD, 0, PAD + 64 + 6),
                Size = UDim2.new(1, -2 * PAD, 0, 18),
                BackgroundTransparency = 1,
            }, playPage)
            local statusLabel = mk("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -(62 + 76), 1, 0),
                Font = F_MED,
                Text = "พร้อมใช้งาน",
                TextSize = 12,
                TextColor3 = M.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, statusRow)
            local fullBtn = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.fromOffset(62, 18),
                BackgroundTransparency = 1,
                Font = F_MED,
                Text = "ทั้งหมด",
                TextSize = 11,
                TextColor3 = M.accentSoft,
                TextXAlignment = Enum.TextXAlignment.Right,
            }, statusRow)
            mk("UIPadding", { PaddingRight = UDim.new(0, 13) }, fullBtn)
            do
                local chev = uiIcon("chevron-right", fullBtn, 12, M.accentSoft)
                chev.AnchorPoint = Vector2.new(1, 0.5)
                chev.Position = UDim2.new(1, 13, 0.5, 0)
            end
            -- ปุ่มเล็กสลับปลายทางเพลง: ลำโพง <-> สเก็ต (สีม่วง + ไอคอนของ UI เพื่อให้รู้ว่ากดได้)
            local function chipLabel() return BH.MusicTarget == "skate" and "สเก็ต" or "ลำโพง" end
            local function chipIcon() return BH.MusicTarget == "skate" and "bike" or "volume" end
            local targetChip = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -(62 + 4), 0, 0),
                Size = UDim2.fromOffset(68, 18),
                BackgroundColor3 = M.accent,
                BackgroundTransparency = 0.15,
                AutoButtonColor = false,
                Font = F_BOLD,
                Text = chipLabel(),
                TextSize = 11,
                TextColor3 = M.white,
                TextXAlignment = Enum.TextXAlignment.Left,
                BorderSizePixel = 0,
            }, statusRow)
            corner(targetChip, 6)
            mk("UIPadding", { PaddingLeft = UDim.new(0, 22) }, targetChip)
            local targetChipIco = uiIcon(chipIcon(), targetChip, 12, M.white)
            targetChipIco.Position = UDim2.new(0, -14, 0.5, 0) -- ชดเชย padding ซ้าย 22 ให้ไอคอนชิดซ้ายของปุ่ม
            targetChipIco.AnchorPoint = Vector2.new(0, 0.5)
            pressable(targetChip, M.accent, Color3.fromRGB(92, 66, 224))

            local ctrlRow = mk("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, PAD, 1, -PAD),
                Size = UDim2.new(1, -2 * PAD, 0, 32),
                BackgroundTransparency = 1,
            }, playPage)
            local idRow = mk("Frame", {
                Size = UDim2.new(1, -(88 + 6), 1, 0),
                BackgroundColor3 = M.field,
                BorderSizePixel = 0,
            }, ctrlRow)
            corner(idRow, 10)
            stroke(idRow, 0.92)
            local idBox = mk("TextBox", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, -34, 1, 0),
                Font = F_MED,
                Text = "",
                PlaceholderText = "รหัสเพลง (ID)",
                PlaceholderColor3 = M.sub,
                TextColor3 = M.text,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
            }, idRow)
            local clearBtn = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -6, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                BackgroundColor3 = M.raised,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, idRow)
            corner(clearBtn, 9)
            uiIcon("close", clearBtn, 9, M.text)
            local playBtn = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.new(0, 88, 1, 0),
                BackgroundColor3 = M.accent,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, ctrlRow)
            corner(playBtn, 10)
            mk("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 6),
            }, playBtn)
            local playIco = uiIcon("play", playBtn, 14, M.white, true)
            playIco.LayoutOrder = 1
            local playTxt = mk("TextLabel", {
                BackgroundTransparency = 1,
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                Font = F_BOLD,
                Text = "เล่นเพลง",
                TextSize = 13,
                TextColor3 = M.white,
                LayoutOrder = 2,
            }, playBtn)

            -- ===== หน้า "รายการ" / "ของฉัน": ค้นหา + รายการเพลง =====
            local listPage = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, body)
            local searchRow = mk("Frame", {
                Position = UDim2.fromOffset(PAD, PAD),
                Size = UDim2.new(1, -(2 * PAD + 30), 0, 26),
                BackgroundColor3 = M.field,
                BorderSizePixel = 0,
            }, listPage)
            corner(searchRow, 9)
            stroke(searchRow, 0.92)
            local searchBox = mk("TextBox", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(9, 0),
                Size = UDim2.new(1, -18, 1, 0),
                Font = F_REG,
                Text = "",
                PlaceholderText = "ค้นหาเพลง",
                PlaceholderColor3 = M.sub,
                TextColor3 = M.text,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ClearTextOnFocus = false,
                ClipsDescendants = true,
            }, searchRow)
            local refreshBtn = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -PAD, 0, PAD),
                Size = UDim2.fromOffset(26, 26),
                BackgroundColor3 = M.raised,
                BackgroundTransparency = 0.3,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, listPage)
            corner(refreshBtn, 9)
            uiIcon("refresh", refreshBtn, 14, M.text)

            local list = mk("ScrollingFrame", {
                Position = UDim2.fromOffset(PAD, PAD + 30),
                Size = UDim2.new(1, -2 * PAD, 1, -(PAD + 30 + PAD)),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = M.accent,
                CanvasSize = UDim2.new(0, 0, 0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
            }, listPage)
            mk("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)

            -- ===== โหมดย่อ (ปุ่มเปิด/ปิดเมนู): แถบเล็กมีปุ่มเล่น/หยุดและปุ่มขยาย =====
            iconBadge(pill, 7, 6)
            local pillHolder = mk("Frame", {
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                Position = UDim2.fromOffset(38, 0),
                Size = UDim2.new(1, -(38 + 100), 1, 0),
            }, pill)
            local pillLabel = mk("TextLabel", {
                BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(1, 0, 1, 0),
                Font = F_MED,
                Text = "เมนูเพลง",
                TextSize = 12,
                TextColor3 = M.text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, pillHolder)

            -- ข้อความยาวเกินช่อง = วิ่งไปทางซ้ายแบบต่อเนื่อง: หลุดขอบซ้ายแล้วโผล่กลับมาทางขวา (ใช้ป้ายสำเนาต่อท้าย)
            local pillLabel2 = pillLabel:Clone()
            pillLabel2.Visible = false
            pillLabel2.Parent = pillHolder
            pillLabel:GetPropertyChangedSignal("TextColor3"):Connect(function()
                pillLabel2.TextColor3 = pillLabel.TextColor3
            end)
            local pillToken, pillShown = 0, nil
            local pillTweens = {}
            local function setPillText(text)
                text = tostring(text)
                if pillShown == text then
                    return -- ข้อความเดิม ไม่ต้องรีเซ็ตการวิ่ง
                end
                pillShown = text
                pillToken = pillToken + 1
                local my = pillToken
                for _, t in ipairs(pillTweens) do
                    t:Cancel()
                end
                pillTweens = {}
                pillLabel2.Visible = false
                pillLabel.Text = text
                pillLabel.TextTruncate = Enum.TextTruncate.None
                pillLabel.Position = UDim2.new(0, 0, 0.5, 0)
                pillLabel.Size = UDim2.new(1, 0, 1, 0)
                task.spawn(function()
                    task.wait()
                    if not alive or my ~= pillToken then
                        return
                    end
                    -- วัดความกว้างด้วย TextService (TextBounds อาจยังเป็นค่าเก่าในเฟรมแรก ทำให้สำเนาซ้อนทับ)
                    local tw = pillLabel.TextBounds.X
                    local okMeasure, measured = pcall(function()
                        return game:GetService("TextService"):GetTextSize(
                            text,
                            pillLabel.TextSize,
                            pillLabel.Font,
                            Vector2.new(100000, 100)
                        ).X
                    end)
                    if okMeasure and measured then
                        tw = math.max(tw, measured)
                    end
                    tw = math.ceil(tw) + 2
                    local hw = math.max(40, PW - (38 + 100))
                    if tw <= hw then
                        return
                    end
                    local cycle = tw + 28 -- ความกว้างข้อความ + ช่องว่างก่อนวนกลับมา
                    pillLabel.Size = UDim2.new(0, tw + 4, 1, 0)
                    pillLabel2.Text = text
                    pillLabel2.TextTruncate = Enum.TextTruncate.None
                    pillLabel2.Size = UDim2.new(0, tw + 4, 1, 0)
                    pillLabel2.TextColor3 = pillLabel.TextColor3
                    pillLabel2.Visible = true
                    while alive and my == pillToken and pillLabel.Parent do
                        pillLabel.Position = UDim2.new(0, 0, 0.5, 0)
                        pillLabel2.Position = UDim2.new(0, cycle, 0.5, 0)
                        task.wait(1.2) -- หยุดอ่านต้นประโยคก่อนวิ่ง
                        if not alive or my ~= pillToken then
                            break
                        end
                        local info = TweenInfo.new(cycle / 32, Enum.EasingStyle.Linear)
                        local t1 = TweenService:Create(pillLabel, info, { Position = UDim2.new(0, -cycle, 0.5, 0) })
                        local t2 = TweenService:Create(pillLabel2, info, { Position = UDim2.new(0, 0, 0.5, 0) })
                        pillTweens = { t1, t2 }
                        t1:Play()
                        t2:Play()
                        t1.Completed:Wait()
                    end
                end)
            end
            local pillPlay = mk("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -36, 0.5, 0),
                Size = UDim2.fromOffset(34, 24),
                BackgroundColor3 = M.accent,
                AutoButtonColor = false,
                Text = "",
                BorderSizePixel = 0,
            }, pill)
            pillPlay.Visible = false -- ไม่มีปุ่มเล่น/หยุดบนแถบย่อ (เล่น/หยุดจากหน้าต่างเต็มผ่านปุ่ม +)
            corner(pillPlay, 8)
            mk("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 4),
            }, pillPlay)
            local pillIco = uiIcon("play", pillPlay, 14, M.white, true)
            pillIco.LayoutOrder = 1
            local pillTxt = mk("TextLabel", {
                BackgroundTransparency = 1,
                AutomaticSize = Enum.AutomaticSize.X,
                Size = UDim2.new(0, 0, 1, 0),
                Font = F_BOLD,
                Text = "",
                Visible = false,
                TextSize = 12,
                TextColor3 = M.white,
                LayoutOrder = 2,
            }, pillPlay)
            local expandBtn = smallBtn(pill, "plus", 26, -6)
            expandBtn.Size = UDim2.fromOffset(26, 24)

            -- คลื่นเพลงขนาดเล็กตรงกลางแถบย่อ
            local PBAR_N = 10
            local pillBars, pillCur = {}, {}
            do
                local holder = mk("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -38, 0.5, 0),
                    Size = UDim2.fromOffset(50, 20),
                    BackgroundTransparency = 1,
                }, pill)
                for i = 1, PBAR_N do
                    local b = mk("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = UDim2.new((i - 1) / PBAR_N, 1, 0.5, 0),
                        Size = UDim2.new(1 / PBAR_N, -2, 0.14, 0),
                        BackgroundColor3 = M.barA,
                        BorderSizePixel = 0,
                    }, holder)
                    corner(b, 99)
                    pillBars[i] = b
                    pillCur[i] = 0.14
                end
            end

            -- ปรับความสูงกล่องคลื่นเพลงตามความสูงหน้าต่าง
            local function relayout()
                local vh = math.max(34, H - HEAD_H - (PAD + 6 + 18 + 6 + 32 + PAD))
                visBox.Size = UDim2.new(1, -2 * PAD, 0, vh)
                statusRow.Position = UDim2.new(0, PAD, 0, PAD + vh + 6)
            end
            relayout()

            -- ===== สถานะ =====
            local allSongs, filtered = {}, {}
            local selId, playingId = nil, nil
            local playing, busy, loading = false, false, false
            local tab = "play" -- play / all / mine
            local view = "all" -- ใช้กรองรายการ: all หรือ mine
            local PAGE = 40
            local shown = PAGE
            local rowRefs = {}

            local function setCount(text)
                searchBox.PlaceholderText = "ค้นหาเพลง " .. tostring(text)
            end

            local pillSong = nil -- ชื่อเพลงที่กำลังเล่น (แสดงบนแถบย่อแทนข้อความสถานะ)
            local function setStatus(text, kind)
                local col = M.sub
                if kind == "ok" then
                    col = M.green
                elseif kind == "err" then
                    col = M.red
                elseif kind == "info" then
                    col = M.accentSoft
                end
                statusLabel.Text = tostring(text)
                statusLabel.TextColor3 = col
                if pillSong and kind ~= "err" then
                    setPillText(pillSong)
                    pillLabel.TextColor3 = M.text
                else
                    setPillText(text)
                    pillLabel.TextColor3 = (kind == "err" or kind == "ok") and col or M.text
                end
            end

            local function refreshPlayVisual()
                local text, color, miniText, ico = "เล่นเพลง", M.accent, "เล่น", "play"
                if busy then
                    text, color, miniText, ico = "รอสักครู่...", M.raised, "รอ", "refresh"
                elseif playing then
                    text, color, miniText, ico = "หยุดเพลง", M.red, "หยุด", "stop"
                end
                playTxt.Text = text
                pillTxt.Text = ""
                setIcon(playIco, ico)
                setIcon(pillIco, ico)
                tween(playBtn, 0.2, { BackgroundColor3 = color })
                tween(pillPlay, 0.2, { BackgroundColor3 = color })
            end

            local function findSong(id)
                for _, s in ipairs(allSongs) do
                    if s.ID == id then
                        return s
                    end
                end
                return nil
            end

            local coverToken = 0
            local function setBadgeImage(img)
                for _, cv in ipairs(badgeCovers) do
                    cv.Image = img
                end
            end
            local function refreshBadge()
                coverToken = coverToken + 1
                local my = coverToken
                if not (playing and playingId) then
                    setBadgeImage(BRAND_LOGO)
                    return
                end
                local id = playingId
                local thumb = (getgenv and getgenv().RVX_AUDIO_THUMB == false) and BRAND_LOGO
                    or ("rbxthumb://type=Asset&id=" .. tostring(id) .. "&w=150&h=150")
                local song = findSong(id)
                if song and song.Cover then
                    resolveCover(song.Cover, function(asset)
                        if alive and coverToken == my then
                            setBadgeImage(asset or thumb)
                        end
                    end)
                else
                    setBadgeImage(thumb)
                end
            end

            local function startPlay(id)
                if busy then
                    return
                end
                busy = true
                pillSong = nil
                refreshPlayVisual()
                setStatus(BH.MusicTarget == "skate" and "กำลังส่งเพลงเข้าสเก็ตบอร์ด..." or "กำลังเตรียมลำโพง...", "info")
                task.spawn(function()
                    local ok, success, msg = pcall(MusicCore.Play, id)
                    busy = false
                    if not alive then
                        return
                    end
                    if ok and success then
                        playing, playingId = true, id
                        local s = findSong(id)
                        pillSong = s and s.Name or ("ID " .. id)
                        setStatus("กำลังเล่น: " .. (s and s.Name or ("ID " .. id)), "ok")
                    else
                        playing, playingId = false, nil
                        pillSong = nil
                        warn("[Music]", ok and msg or success)
                        setStatus(ok and tostring(msg or "เปิดเพลงไม่สำเร็จ") or "เปิดเพลงไม่สำเร็จ ลองใหม่อีกครั้ง", "err")
                    end
                    refreshPlayVisual()
                    refreshBadge()
                end)
            end

            local function stopPlay()
                task.spawn(function()
                    if BH.MusicTarget == "skate" then
                        BH.Skate.Stop()
                    else
                        __rvxHardStop(MusicCore.Stop)
                    end
                end)
                playing, playingId = false, nil
                pillSong = nil
                setStatus("พร้อมใช้งาน")
                refreshPlayVisual()
                refreshBadge()
            end

            local function onToggle()
                if busy then
                    return
                end
                if playing then
                    stopPlay()
                    return
                end
                local id = digitsOf(idBox.Text) or selId
                if not id then
                    setStatus("เลือกเพลงหรือระบุรหัส (ID) ก่อน", "err")
                    return
                end
                selId = id
                startPlay(id)
            end

            local renderList
            local setTab

            local function paintSelection()
                for id, r in pairs(rowRefs) do
                    local on = (id == selId)
                    r.bg.BackgroundColor3 = on and M.accent or M.card
                    r.bg.BackgroundTransparency = on and 0.35 or 0.1
                    r.idLbl.TextColor3 = on and M.accentSoft or M.sub
                end
            end

            local function pick(song)
                selId = song.ID
                idBox.Text = song.ID
                paintSelection()
                if playing and not busy and playingId ~= song.ID then
                    startPlay(song.ID)
                else
                    setStatus("เลือก: " .. song.Name)
                end
                setTab("play") -- เลือกแล้วกลับหน้าเล่น เห็นคลื่นเพลงและปุ่มเล่นทันที
            end

            local function messageRow(text)
                mk("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 44),
                    BackgroundTransparency = 1,
                    Font = F_REG,
                    Text = text,
                    TextSize = 12,
                    TextColor3 = M.sub,
                    TextWrapped = true,
                    LayoutOrder = 1,
                }, list)
            end

            renderList = function()
                for _, c in ipairs(list:GetChildren()) do
                    if not c:IsA("UIListLayout") then
                        c:Destroy()
                    end
                end
                rowRefs = {}

                if view == "mine" and #filtered == 0 then
                    messageRow(searchBox.Text ~= "" and "ไม่พบเพลงที่ค้นหา" or "ยังไม่มีเพลงของฉัน\nบันทึกได้ที่เมนูหลัก > เพลง")
                    return
                end
                if #allSongs == 0 then
                    messageRow(loading and "กำลังโหลดคลังเพลง..." or "ยังไม่มีรายการเพลง แตะปุ่มรีเฟรชเพื่อโหลดใหม่")
                    return
                end
                if #filtered == 0 then
                    messageRow("ไม่พบเพลงที่ค้นหา")
                    return
                end

                local upto = math.min(shown, #filtered)
                for i = 1, upto do
                    local song = filtered[i]
                    local on = (song.ID == selId)
                    local row = mk("TextButton", {
                        Size = UDim2.new(1, -4, 0, 30),
                        BackgroundColor3 = on and M.accent or M.card,
                        BackgroundTransparency = on and 0.35 or 0.1,
                        AutoButtonColor = false,
                        Text = "",
                        BorderSizePixel = 0,
                        LayoutOrder = i,
                    }, list)
                    corner(row, 8)
                    mk("TextLabel", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(9, 2),
                        Size = UDim2.new(1, -(song.Mine and 28 or 18), 0, 15),
                        Font = F_MED,
                        Text = song.Name,
                        TextSize = 12,
                        TextColor3 = M.text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)
                    local idLbl = mk("TextLabel", {
                        BackgroundTransparency = 1,
                        Position = UDim2.fromOffset(9, 16),
                        Size = UDim2.new(1, -18, 0, 12),
                        Font = F_REG,
                        Text = "ID " .. song.ID,
                        TextSize = 10,
                        TextColor3 = on and M.accentSoft or M.sub,
                        TextXAlignment = Enum.TextXAlignment.Left,
                    }, row)
                    if song.Mine then
                        local dot = mk("Frame", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, -9, 0.5, 0),
                            Size = UDim2.fromOffset(7, 7),
                            BackgroundColor3 = M.accent,
                            BorderSizePixel = 0,
                        }, row)
                        corner(dot, 4)
                    end
                    rowRefs[song.ID] = { bg = row, idLbl = idLbl }
                    row.Activated:Connect(function()
                        pick(song)
                    end)
                end

                if upto < #filtered then
                    local more = mk("TextButton", {
                        Size = UDim2.new(1, -4, 0, 28),
                        BackgroundColor3 = M.card,
                        BackgroundTransparency = 0.1,
                        AutoButtonColor = false,
                        Font = F_MED,
                        Text = "แสดงเพิ่ม (เหลือ " .. tostring(#filtered - upto) .. ")",
                        TextSize = 12,
                        TextColor3 = M.accentSoft,
                        BorderSizePixel = 0,
                        LayoutOrder = upto + 1,
                    }, list)
                    corner(more, 8)
                    more.Activated:Connect(function()
                        local keep = list.CanvasPosition
                        shown = shown + PAGE
                        renderList()
                        list.CanvasPosition = keep
                    end)
                end
            end

            local function applyFilter(query)
                query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
                filtered = {}
                for _, song in ipairs(allSongs) do
                    if view ~= "mine" or song.Mine then
                        local hay = song.Hay
                        if not hay then
                            hay = (song.Name .. " " .. song.ID):lower()
                            song.Hay = hay
                        end
                        if query == "" or hay:find(query, 1, true) then
                            filtered[#filtered + 1] = song
                        end
                    end
                end
                shown = PAGE
                renderList()
            end

            setTab = function(key)
                if not tabBtns[key] then
                    return
                end
                tab = key
                local idx = 1
                for i, k in ipairs(TABS) do
                    if k == key then
                        idx = i
                    end
                    tabBtns[k].TextColor3 = (k == key) and M.white or M.sub
                end
                tween(segPill, 0.2, { Position = UDim2.new((idx - 1) / 3, 2, 0, 2) })
                playPage.Visible = (key == "play")
                listPage.Visible = (key ~= "play")
                if key ~= "play" then
                    view = key
                    list.CanvasPosition = Vector2.new(0, 0)
                    applyFilter(searchBox.Text)
                end
            end

            local function loadSongs()
                if loading then
                    return
                end
                loading = true
                setCount("(กำลังโหลด...)")
                renderList()
                task.spawn(function()
                    local songs, err = fetchAllMusicSongs(function(n)
                        if alive then
                            setCount("(กำลังโหลด " .. tostring(n) .. ")")
                        end
                    end)
                    loading = false
                    if not alive then
                        return
                    end
                    if not songs then
                        warn("[Music]", err)
                        setCount("(โหลดไม่สำเร็จ)")
                        setStatus("โหลดคลังเพลงไม่สำเร็จ กดรีเฟรชในหน้ารายการเพื่อลองใหม่", "err")
                        renderList()
                        return
                    end
                    allSongs = songs
                    setCount("(" .. tostring(#songs) .. " เพลง)")
                    applyFilter(searchBox.Text)
                    if not playing then
                        setStatus("พร้อมใช้งาน")
                    end
                end)
            end

            -- ===== คลื่นเพลง: ขยับตามความดังเสียงจริงของลำโพง =====
            do
                local level, tAcc, sndCache, sndNext = 0, 0, {}, 0
                bind(BH.Track(RunService.Heartbeat, function(dt)
                    local showFull = (not collapsed) and tab == "play"
                    if not alive or not (showFull or collapsed) then
                        return
                    end
                    tAcc = tAcc + dt
                    sndNext = sndNext - dt
                    if playing and sndNext <= 0 then
                        sndNext = 0.6
                        local okS, res = pcall(__rvxBoomSounds)
                        sndCache = okS and res or {}
                    end

                    local target = 0
                    if playing then
                        local best, found = 0, false
                        for _, snd in ipairs(sndCache) do
                            if snd.Parent and snd.IsPlaying then
                                found = true
                                local l = snd.PlaybackLoudness
                                if l > best then
                                    best = l
                                end
                            end
                        end
                        if found and best > 1 then
                            target = math.clamp(best / 350, 0.15, 1)
                        else
                            target = 0.32 + 0.12 * math.sin(tAcc * 4) -- ยังอ่านความดังไม่ได้: ขยับเบาๆ แทน
                        end
                    end
                    level = level + (target - level) * math.min(1, dt * (target > level and 14 or 5))

                    local function step(barList, curList, n, phase)
                        for i = 1, n do
                            local x = i / n
                            local env = 0.5 + 0.5 * math.sin(x * math.pi)
                            local nz = math.clamp(0.5 + math.noise(i * 0.53 + phase, tAcc * 2.2, 0), 0, 1)
                            local beat = 0.5 + 0.5 * math.sin(tAcc * 6 + i * 0.9 + phase)
                            local shape = env * (0.35 + 0.65 * (0.6 * nz + 0.4 * beat))
                            local goal = 0.1 + 0.05 * env + level * 0.85 * shape
                            local cur = curList[i] + (goal - curList[i]) * math.min(1, dt * 16)
                            curList[i] = cur
                            barList[i].Size = UDim2.new(1 / n, -2, math.clamp(cur, 0.1, 1), 0)
                            barList[i].BackgroundColor3 = M.barA:Lerp(M.barB, math.clamp((cur - 0.1) / 0.7, 0, 1))
                        end
                    end
                    if showFull then
                        step(bars, barCur, BAR_N, 0)
                    else
                        step(pillBars, pillCur, PBAR_N, 3.7)
                    end
                end))
            end

            -- ===== ตำแหน่ง: ลากวางตรงไหนก็ได้ แต่ไม่หลุดขอบจอ =====
            local function curW() return collapsed and PW or W end
            local function curH() return collapsed and PILL_H or H end

            local function clampPos()
                local vp = viewport()
                left = math.clamp(left, 4, math.max(4, vp.X - curW() - 4))
                top = math.clamp(top, 4, math.max(4, vp.Y - curH() - 4))
            end

            local function applyPos()
                root.Position = UDim2.fromOffset(left, top)
            end

            local function setCollapsed(on)
                collapsed = on
                full.Visible = not on
                pill.Visible = on
                clampPos()
                applyPos()
                tween(root, 0.25, { Size = UDim2.fromOffset(curW(), curH()) })
            end

            -- ลากได้จากพื้นที่ว่างของหน้าต่างทั้งหมด (ปุ่มและช่องพิมพ์ไม่ถูกลาก)
            local dragging, dragStart, dragInput, baseL, baseT = false, nil, nil, 0, 0
            bind(win.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging, dragStart, dragInput = true, input.Position, input
                    baseL, baseT = left, top
                    local c
                    c = input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then
                            dragging = false
                            c:Disconnect()
                        end
                    end)
                end
            end))
            bind(BH.Track(UserInputService.InputChanged, function(input)
                if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
                    local d = input.Position - dragStart
                    left, top = baseL + d.X, baseT + d.Y
                    clampPos()
                    applyPos()
                end
            end))

            local cam = workspace.CurrentCamera
            if cam then
                bind(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                    W, H = calcSize()
                    PW = calcPillW()
                    root.Size = UDim2.fromOffset(curW(), curH())
                    relayout()
                    clampPos()
                    applyPos()
                end))
            end

            local function destroy()
                if not alive then
                    return
                end
                alive = false
                if currentMini and currentMini.Gui == gui then
                    currentMini = nil
                end
                for _, c in ipairs(conns) do
                    pcall(function()
                        c:Disconnect()
                    end)
                end
                pcall(function()
                    gui:Destroy()
                end)
            end

            targetChip.Activated:Connect(function()
                if busy or playing then
                    setStatus("หยุดเพลงก่อนจึงจะสลับได้", "err")
                    return
                end
                BH.MusicTarget = (BH.MusicTarget == "skate") and "boombox" or "skate"
                targetChip.Text = chipLabel()
                setIcon(targetChipIco, chipIcon())
                setStatus(BH.MusicTarget == "skate" and "เล่นผ่านสเก็ตบอร์ด (เปิดจากเมนูเกมก่อน)" or "เล่นผ่านลำโพง")
            end)
            playBtn.Activated:Connect(onToggle)
            pillPlay.Activated:Connect(onToggle)
            clearBtn.Activated:Connect(function()
                idBox.Text = ""
                selId = nil
                paintSelection()
            end)
            refreshBtn.Activated:Connect(loadSongs)
            for _, key in ipairs(TABS) do
                tabBtns[key].Activated:Connect(function()
                    setTab(key)
                end)
            end
            minBtn.Activated:Connect(function() setCollapsed(true) end)
            expandBtn.Activated:Connect(function() setCollapsed(false) end)
            closeBtn.Activated:Connect(function()
                if opts.onClose then
                    opts.onClose()
                end
                destroy()
            end)
            fullBtn.Activated:Connect(function()
                if opts.onSwitchFull then
                    destroy()
                    opts.onSwitchFull()
                end
            end)

            idBox.FocusLost:Connect(function()
                local text = tostring(idBox.Text or "")
                if text:gsub("%s+", "") == "" then
                    return
                end
                local id = digitsOf(text)
                if not id then
                    setStatus("รหัสเพลง (ID) ต้องเป็นตัวเลขเท่านั้น", "err")
                    return
                end
                selId = id
                idBox.Text = id
                paintSelection()
                local s = findSong(id)
                setStatus("ใช้ ID: " .. id .. (s and (" · " .. s.Name) or ""))
            end)

            local searchToken = 0
            bind(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                searchToken = searchToken + 1
                local my = searchToken
                task.delay(0.25, function()
                    if alive and my == searchToken then
                        applyFilter(searchBox.Text)
                    end
                end)
            end))

            -- แสดงเพลงของฉันทันที แม้คลังหลักยังโหลดไม่เสร็จ
            if BH.MySongs and BH.MySongs.Count() > 0 then
                allSongs = BH.MySongs.Merge({})
            end
            applyFilter("")
            refreshPlayVisual()
            refreshBadge()
            tween(uiScale, 0.3, { Scale = 1 })
            loadSongs()

            if opts.hideFull then
                fullBtn.Visible = false
                statusLabel.Size = UDim2.new(1, 0, 1, 0)
            end
            currentMini = { Gui = gui, Destroy = destroy }
            return currentMini
        end

        local function showPicker(onPick, onCancel)
            removeOld("RVXBHMode")

            local gui = mk("ScreenGui", {
                Name = "RVXBHMode",
                ResetOnSpawn = false,
                IgnoreGuiInset = true,
                DisplayOrder = 130,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            }, getHost())
            track(gui)

            local dim = mk("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Active = true,
            }, gui)
            tween(dim, 0.3, { BackgroundTransparency = 0.45 })

            -- โทนเดียวกับยูไอหลัก RVX (AMOLED + ม่วง Violet)
            local P = {
                bg = Color3.fromRGB(8, 8, 10),
                card = Color3.fromRGB(16, 16, 19),
                raised = Color3.fromRGB(26, 26, 30),
                hover = Color3.fromRGB(40, 40, 46),
                text = Color3.fromRGB(242, 242, 246),
                sub = Color3.fromRGB(160, 160, 174),
                accent = Color3.fromRGB(124, 92, 255),
                accentSoft = Color3.fromRGB(205, 196, 255),
            }

            local vp = viewport()
            local PAD = 14
            local SW, SH = math.clamp(vp.X - 24, 250, 320), 262
            local target = math.min(1, (vp.Y - 16) / SH)

            local sheet = mk("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(SW, SH),
                BackgroundColor3 = P.bg,
                BackgroundTransparency = 0.08,
                BorderSizePixel = 0,
            }, dim)
            corner(sheet, 14)
            stroke(sheet, 0.86)
            local sc = mk("UIScale", { Scale = target * 0.92 }, sheet)
            tween(sc, 0.35, { Scale = target })

            -- หัว: โลโก้ค่าย + ชื่อ + คำอธิบาย
            do
                local logoBox = mk("Frame", {
                    Position = UDim2.fromOffset(PAD, PAD),
                    Size = UDim2.fromOffset(36, 36),
                    BackgroundColor3 = P.accent,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,
                }, sheet)
                corner(logoBox, 10)
                mk("ImageLabel", {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.fromScale(1, 1),
                    ScaleType = Enum.ScaleType.Crop,
                    Image = BRAND_LOGO,
                }, logoBox)
            end
            mk("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(PAD + 36 + 10, PAD - 1),
                Size = UDim2.new(1, -(PAD * 2 + 46), 0, 20),
                Font = F_BOLD,
                Text = "Brookhaven",
                TextSize = 16,
                TextColor3 = P.text,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, sheet)
            mk("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(PAD + 36 + 10, PAD + 19),
                Size = UDim2.new(1, -(PAD * 2 + 46), 0, 16),
                Font = F_REG,
                Text = "เลือกโหมดที่ต้องการใช้งาน",
                TextSize = 12,
                TextColor3 = P.sub,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, sheet)
            mk("Frame", {
                Position = UDim2.fromOffset(PAD, 60),
                Size = UDim2.new(1, -PAD * 2, 0, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 0.93,
                BorderSizePixel = 0,
            }, sheet)

            local chosen = false
            local function finish(fn)
                if chosen then
                    return
                end
                chosen = true
                tween(sc, 0.22, { Scale = target * 0.94 })
                tween(dim, 0.22, { BackgroundTransparency = 1 })
                task.delay(0.24, function()
                    pcall(function()
                        gui:Destroy()
                    end)
                end)
                fn()
            end

            local function card(y, icon, title, desc, mode)
                local btn = mk("TextButton", {
                    Position = UDim2.fromOffset(PAD, y),
                    Size = UDim2.new(1, -PAD * 2, 0, 64),
                    BackgroundColor3 = P.card,
                    BackgroundTransparency = 0.15,
                    AutoButtonColor = false,
                    Text = "",
                    BorderSizePixel = 0,
                }, sheet)
                corner(btn, 12)
                local edge = mk("UIStroke", {
                    Color = P.accent,
                    Transparency = 1,
                    Thickness = 1,
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                }, btn)
                local tile = mk("Frame", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 12, 0.5, 0),
                    Size = UDim2.fromOffset(38, 38),
                    BackgroundColor3 = P.accent,
                    BackgroundTransparency = 0.78,
                    BorderSizePixel = 0,
                }, btn)
                corner(tile, 10)
                uiIcon(icon, tile, 20, P.accentSoft)
                mk("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(60, 12),
                    Size = UDim2.new(1, -92, 0, 20),
                    Font = F_BOLD,
                    Text = title,
                    TextSize = 14,
                    TextColor3 = P.text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, btn)
                mk("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(60, 33),
                    Size = UDim2.new(1, -92, 0, 18),
                    Font = F_REG,
                    Text = desc,
                    TextSize = 12,
                    TextColor3 = P.sub,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, btn)
                local chev = uiIcon("chevron-right", btn, 16, P.sub)
                chev.AnchorPoint = Vector2.new(1, 0.5)
                chev.Position = UDim2.new(1, -12, 0.5, 0)

                local function over(on)
                    tween(btn, 0.15, { BackgroundColor3 = on and P.hover or P.card })
                    tween(edge, 0.15, { Transparency = on and 0.45 or 1 })
                    tween(tile, 0.15, { BackgroundTransparency = on and 0.6 or 0.78 })
                end
                btn.MouseEnter:Connect(function()
                    over(true)
                end)
                btn.MouseLeave:Connect(function()
                    over(false)
                end)
                btn.MouseButton1Down:Connect(function()
                    tween(btn, 0.08, { BackgroundColor3 = P.raised })
                end)
                btn.MouseButton1Up:Connect(function()
                    tween(btn, 0.15, { BackgroundColor3 = P.card })
                end)
                btn.Activated:Connect(function()
                    finish(function()
                        onPick(mode)
                    end)
                end)
            end

            card(72, "bolt", "ฟังก์ชันทั้งหมด", "เมนูเต็ม ครบทุกฟังก์ชัน", "full")
            card(144, "music", "เมนูเปิดเพลง", "หน้าต่างเล็ก เล่น/หยุดเพลง", "music")

            local cancel = mk("TextButton", {
                Position = UDim2.fromOffset(PAD, 216),
                Size = UDim2.new(1, -PAD * 2, 0, 32),
                BackgroundColor3 = P.raised,
                BackgroundTransparency = 0.3,
                AutoButtonColor = false,
                Font = F_MED,
                Text = "ยกเลิก",
                TextSize = 13,
                TextColor3 = P.sub,
                BorderSizePixel = 0,
            }, sheet)
            corner(cancel, 10)
            cancel.MouseEnter:Connect(function()
                tween(cancel, 0.15, { BackgroundColor3 = P.hover, TextColor3 = P.text })
            end)
            cancel.MouseLeave:Connect(function()
                tween(cancel, 0.15, { BackgroundColor3 = P.raised, TextColor3 = P.sub })
            end)
            cancel.Activated:Connect(function()
                finish(function()
                    if onCancel then
                        onCancel()
                    end
                end)
            end)

            return gui
        end

        return {
            BuildMini = buildMini,
            ShowPicker = showPicker,
            IsOpen = function()
                return currentMini ~= nil
            end,
        }
    end)()

    local __rvxTabQueue = {}
    table.insert(__rvxTabQueue, function()
        local MusicTab = RVXWindow:MakeTab("Music")
    BH.TabRefs.Music = MusicTab

        local BOOMBOX_TOOL_NAME = "Boombox"
        local BOOMBOX_PLAY_CMD  = "PlaySong"
        local BOOMBOX_STOP_CMD  = "StopSong"

        local function musicNotify(text, icon, duration)
            pcall(function()
                WindUI:Notify({
                    Title = "ระบบเพลง",
                    Content = tostring(text),
                    Duration = duration or 3,
                    Icon = icon or "music"
                })
            end)
        end


        MusicTab:AddSection({ Icon = "music", Name = "เลือกเพลง" })
        local musicCountLabel = MusicTab:AddParagraph({
            Icon = "database",
            Title = "คลังเพลง • กำลังโหลด...",
            Content = "เลือกจากรายการ หรือระบุรหัสเพลง (ID) ด้วยตนเอง"
        })

        local function updateMusicCount(n)
            local text = "คลังเพลง • " .. tostring(n) .. " เพลง"
            pcall(function()
                musicCountLabel:SetTitle(text)
            end)
        end

        local allMusicSongs = {}
        local filteredMusicSongs = {}
        local selectedMusicId = nil
        local selectedMusicSource = nil
        local musicDropdown = nil
        local musicPicker = nil
        local musicView = "all" -- "all" = รายการเพลง, "mine" = เพลงของฉัน
        local musicQuery = ""

        -- ข้อมูลสำหรับการ์ดเพลง: ปก + ชื่อที่ล้างแล้ว + ไอดีเป็นบรรทัดรอง
        local function buildSongCards(list)
            local cards = {}
            for i, song in ipairs(list or {}) do
                cards[#cards + 1] = {
                    id = song.ID,
                    title = song.Name,
                    sub = song.Sub or ("ID " .. song.ID),
                    -- ปกจาก API ก่อน ถ้าไม่มีลองดึงรูปของไอดีเสียงจาก Roblox ตรงๆ
                    -- (ปิดได้ด้วย getgenv().RVX_AUDIO_THUMB = false ก่อนรันสคริปต์)
                    image = song.Cover or ((getgenv and getgenv().RVX_AUDIO_THUMB == false) and nil
                        or ("rbxthumb://type=Asset&id=" .. song.ID .. "&w=150&h=150")),
                }
            end
            return cards
        end

        local function buildMusicOptions(list)
            local options = {}
            for i, song in ipairs(list or {}) do
                if i > MUSIC_DROPDOWN_MAX then break end
                options[#options + 1] = song.Name .. " | " .. song.ID
            end
            return options
        end

        local function findMusicByOption(value)
            if type(value) ~= "string" then
                return nil
            end
            for _, song in ipairs(allMusicSongs) do
                if value == song.Name .. " | " .. song.ID then
                    return song
                end
            end
            return nil
        end

        local function applyMusicFilter(query)
            query = tostring(query or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
            musicQuery = query
            filteredMusicSongs = {}

            for _, song in ipairs(allMusicSongs) do
                if musicView ~= "mine" or song.Mine then
                    local haystack = song.Hay
                    if not haystack then
                        haystack = (song.Name .. " " .. song.ID .. " " .. (song.RawName or "")):lower()
                        song.Hay = haystack
                    end
                    if query == "" or haystack:find(query, 1, true) then
                        table.insert(filteredMusicSongs, song)
                    end
                end
            end

            if musicPicker then
                pcall(function()
                    musicPicker:Refresh(buildSongCards(filteredMusicSongs))
                end)
            elseif musicDropdown then
                pcall(function()
                    musicDropdown:Refresh(buildMusicOptions(filteredMusicSongs))
                end)
            end
        end

        -- เลือกว่าจะเล่นผ่านอะไร: ลำโพง หรือ สเก็ตบอร์ด
        MusicTab:AddSegmented({
            Name = "เล่นผ่าน",
            Desc = "สเก็ตบอร์ดต้องเปิดจากเมนูเกมก่อน",
            Options = { "ลำโพง", "สเก็ตบอร์ด" },
            Default = "ลำโพง",
            Callback = function(value)
                local target = (value == "สเก็ตบอร์ด") and "skate" or "boombox"
                if BH.SetMusicTarget then BH.SetMusicTarget(target) end
            end
        })

        -- ปุ่มสลับมุมมอง: รายการเพลง <-> เพลงของฉัน (ปุ่มที่เลือกเปลี่ยนสี)
        MusicTab:AddSegmented({
            Name = "หมวดเพลง",
            Options = { "รายการเพลง", "เพลงของฉัน" },
            Default = "รายการเพลง",
            Callback = function(value)
                musicView = (value == "เพลงของฉัน") and "mine" or "all"
                if musicPicker then
                    pcall(function() musicPicker:Clear() end)
                end
                selectedMusicId = nil
                selectedMusicSource = nil
                applyMusicFilter(musicQuery)
            end
        })

        musicPicker = MusicTab:AddSongPicker({
            Name = "รายการเพลง",
            Options = {},
            Placeholder = "เลือกเพลงจากคลัง",
            PlaceholderSub = "เลือกเพื่อดูภาพปกและรหัสเพลง",
            MaxVisible = 5,
            OnCopy = function(id)
                if id and setclipboard then
                    pcall(setclipboard, tostring(id))
                    musicNotify("คัดลอกรหัสเพลงแล้ว: " .. tostring(id), "copy", 2)
                else
                    musicNotify("อุปกรณ์นี้ไม่รองรับการคัดลอก", "triangle-alert", 3)
                end
            end,
            Callback = function(id)
                if id then
                    selectedMusicId = tostring(id)
                    selectedMusicSource = "list"
                elseif selectedMusicSource == "list" then
                    selectedMusicId = nil
                    selectedMusicSource = nil
                end
            end
        })

        -- UI เวอร์ชันเก่าที่ไม่รองรับการ์ดเพลง: ใช้ Dropdown ข้อความเหมือนเดิม
        if not musicPicker then
            -- UI รุ่นเก่าไม่มีช่องค้นหาในการ์ดเพลง: คงช่องค้นหาแยกไว้ให้
            MusicTab:AddTextBox({
                Icon = "search",
                Name = "ค้นหาเพลง",
                PlaceholderText = "ชื่อเพลงหรือรหัสเพลง (ID)",
                Callback = function(value)
                    applyMusicFilter(value)
                end
            })
            musicDropdown = MusicTab:AddDropdown({
                Icon = "list",
                Name = "รายการเพลง",
                Options = {},
                Default = "",
                Callback = function(value)
                    local song = findMusicByOption(value)
                    if song then
                        selectedMusicId = song.ID
                        selectedMusicSource = "list"
                    elseif selectedMusicSource == "list" then
                        selectedMusicId = nil
                        selectedMusicSource = nil
                    end
                end
            })
        end

        MusicTab:AddTextBox({
            Icon = "pencil",
            Name = "ระบุรหัสเพลง (ID)",
            Stacked = true,
            PlaceholderText = "กรอกเฉพาะตัวเลข",
            Callback = function(value)
                local text = tostring(value or "")
                local digits = text:match("%d+")

                if text:gsub("%s+", "") == "" then

                    if selectedMusicSource == "custom" then
                        selectedMusicId = nil
                        selectedMusicSource = nil
                    end
                    return
                end

                if not digits or #digits < 3 then
                    musicNotify("รหัสเพลง (ID) ไม่ถูกต้อง กรุณากรอกเฉพาะตัวเลข", "triangle-alert", 3)
                    return
                end

                selectedMusicId = digits
                selectedMusicSource = "custom"
                musicNotify("ใช้รหัสเพลง (ID): " .. digits, "music", 2)
            end
        })


        local function findBoombox()
            local char = pl.Character
            local backpack = pl:FindFirstChildOfClass("Backpack")

            local exact = (char and char:FindFirstChild(BOOMBOX_TOOL_NAME))
                or (backpack and backpack:FindFirstChild(BOOMBOX_TOOL_NAME))
            if exact then
                return exact
            end

            for _, container in ipairs({ char, backpack }) do
                if container then
                    for _, child in ipairs(container:GetChildren()) do
                        if child:IsA("Tool") and child.Name:lower():find("boombox", 1, true) then
                            return child
                        end
                    end
                end
            end
            return nil
        end

        local function spawnBoombox()
            local tool = findBoombox()
            if tool then
                return tool
            end

            local ok, err = pcall(function()
                local RE = game:GetService("ReplicatedStorage"):WaitForChild("RE", 5)
                RE:WaitForChild("1Too1l", 5):InvokeServer("PickingTools", BOOMBOX_TOOL_NAME)
            end)
            if not ok then
                warn("[Boombox] spawn error:", err)
                return nil
            end

            local backpack = pl:FindFirstChildOfClass("Backpack") or pl:WaitForChild("Backpack", 3)
            return findBoombox() or (backpack and backpack:WaitForChild(BOOMBOX_TOOL_NAME, 3))
        end

        local function equipBoombox(tool)
            local char = pl.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not tool or not hum then
                return false
            end
            if tool.Parent ~= char then
                pcall(function()
                    hum:EquipTool(tool)
                end)
                if tool.Parent ~= char then
                    tool.Parent = char
                end
            end
            return tool.Parent == char
        end

        local function findBoomboxRemote(tool)
            for _, wanted in ipairs({ "Remote", "PlaySong", "Event" }) do
                local r = tool:FindFirstChild(wanted, true)
                if r and r:IsA("RemoteEvent") then
                    return r
                end
            end
            return nil
        end

        local function describeTool(tool)
            local lines = {}
            for _, d in ipairs(tool:GetDescendants()) do
                if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("BindableEvent") then
                    table.insert(lines, d.ClassName .. " : " .. d:GetFullName())
                end
            end
            return lines
        end

        local function prepareBoombox()
            local tool = spawnBoombox()
            if not tool then
                musicNotify("ไม่สามารถรับลำโพงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 4)
                return nil
            end
            if not equipBoombox(tool) then
                musicNotify("ไม่สามารถถือลำโพงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 4)
                return nil
            end
            return tool
        end

        local function grabSpeaker()
            local tool = prepareBoombox()
            if tool then
                musicNotify("ถือลำโพงเรียบร้อยแล้ว", "speaker", 2)
            end
        end

        local boomboxBusy = false

        local STOP_CALLS = {
            { "1Player1sCa1r", "MusicStop" },
            { "Props", "PropMusicStop" },
            { "1Player1sCa1r", "WickedGramophoneMusicStop" },
            { "1NoMoto1rVehicle1s", "PickingScooterMusicStop" },
            { "1Player1sCa1r", "VehicleMusicStop" },
            { "1Hors1eRemot1e", "HorseMusicStop" },
            { "1Player1sCa1r", "CarMusicStop" },
            { "1Player1sHous1e", "PickingHouseMusicStop" },
        }

        local function getGameRE()
            return game:GetService("ReplicatedStorage"):FindFirstChild("RE")
        end

        local function fireStopCalls()
            local RE = getGameRE()
            if not RE then
                return
            end
            for _, c in ipairs(STOP_CALLS) do
                local r = RE:FindFirstChild(c[1])
                if r then
                    pcall(function()
                        r:FireServer(c[2], "", nil, true)
                    end)
                end
            end
        end

        -- [FIX] หยุดเพลง: เช็กเฉพาะเสียงของลำโพง/เพลงที่เราเพิ่งสั่ง ไม่ยุ่งกับเสียงอื่นของตัวละคร
        local __rvxMuted = {}
        local __rvxLastId = nil

        local function __rvxIsBoomTool(inst)
            local tool = inst:FindFirstAncestorWhichIsA("Tool")
            return tool ~= nil and tool.Name:lower():find("boombox", 1, true) ~= nil
        end

        local function __rvxBoomSounds()
            local list = {}
            local char = pl.Character
            local backpack = pl:FindFirstChildOfClass("Backpack")
            for _, root in ipairs({ char, backpack }) do
                if root then
                    for _, d in ipairs(root:GetDescendants()) do
                        if d:IsA("Sound") then
                            local byId = __rvxLastId ~= nil and tostring(d.SoundId):find(__rvxLastId, 1, true) ~= nil
                            if byId or __rvxIsBoomTool(d) then
                                table.insert(list, d)
                            end
                        end
                    end
                end
            end
            return list
        end

        local function __rvxAnyPlaying()
            for _, snd in ipairs(__rvxBoomSounds()) do
                if snd.IsPlaying and snd.Volume > 0 then
                    return true
                end
            end
            return false
        end

        local function __rvxRestoreVolume()
            for snd, vol in pairs(__rvxMuted) do
                pcall(function()
                    if snd and snd.Parent then
                        snd.Volume = vol
                    end
                end)
            end
            __rvxMuted = {}
        end

        local function __rvxWaitSilent(sec)
            local t0 = os.clock()
            while os.clock() - t0 < sec do
                if not __rvxAnyPlaying() then
                    return true
                end
                task.wait(0.1)
            end
            return not __rvxAnyPlaying()
        end

        -- beforePlay = true: เรียกก่อนเล่นเพลงใหม่ จะไม่เก็บลำโพงและไม่ปิดเสียง (กันลำโพงหลุดมือ)
        local function __rvxHardStop(fireFn, beforePlay)
            local char = pl.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local RE = game:GetService("ReplicatedStorage"):FindFirstChild("RE")
            local toolEvent = RE and RE:FindFirstChild("PlayerToolEvent")

            pcall(fireFn)
            task.wait(0.1)

            local tool
            if char then
                tool = char:FindFirstChild("Boombox")
                if not tool then
                    for _, c in ipairs(char:GetChildren()) do
                        if c:IsA("Tool") and c.Name:lower():find("boombox", 1, true) then
                            tool = c
                        end
                    end
                end
                if not tool and not beforePlay then
                    local bp = pl:FindFirstChildOfClass("Backpack")
                    local inBag = bp and bp:FindFirstChild("Boombox")
                    if inBag and hum then
                        pcall(function() hum:EquipTool(inBag) end)
                        task.wait(0.25)
                        tool = char:FindFirstChild("Boombox")
                    end
                end
            end

            -- ลำโพงหยุดเพลงเมื่อส่งไอดีว่าง (ต้องถืออยู่)
            if tool and toolEvent then
                pcall(function()
                    toolEvent:FireServer("ToolMusicText", "", nil, true)
                end)
                task.wait(0.1)
            end

            if __rvxWaitSilent(0.8) or beforePlay then
                return
            end

            -- กดหยุดเองแล้วยังดังอยู่: เก็บลำโพง
            if hum then
                pcall(function() hum:UnequipTools() end)
            end
            if __rvxWaitSilent(0.8) then
                return
            end

            -- สุดท้าย: ปิดเสียงฝั่งเราเอง (คืนค่าตอนเล่นเพลงใหม่)
            for _, snd in ipairs(__rvxBoomSounds()) do
                if snd.IsPlaying and snd.Volume > 0 then
                    __rvxMuted[snd] = snd.Volume
                    pcall(function() snd.Volume = 0 end)
                end
            end
        end

        local cancelPlayToken = 0
        local function playOnBoombox(songId, myToken)
            local RE = getGameRE()
            local toolEvent = RE and RE:FindFirstChild("PlayerToolEvent")
            if not toolEvent then
                return false, "ไม่พบ RE.PlayerToolEvent"
            end

            local tool = prepareBoombox()
            if not tool then
                return false, "เสกหรือถือลำโพงไม่สำเร็จ"
            end
            task.wait(0.5)

            tool = findBoombox()
            if not tool then
                return false, "ลำโพงหายก่อนส่งคำสั่ง"
            end
            if tool.Parent ~= pl.Character then
                equipBoombox(tool)
                task.wait(0.3)
            end

            local idStr = tostring(songId):gsub("%s+", "")
            __rvxHardStop(fireStopCalls, true)
            task.wait(0.3)
            -- [FIX] ถ้าระหว่างรอผู้ใช้กดหยุด ให้ยกเลิกการเล่น
            if cancelPlayToken ~= myToken then
                return false, "ยกเลิกการเล่น"
            end

            __rvxLastId = idStr
            __rvxRestoreVolume()
            local ok, err = pcall(function()
                toolEvent:FireServer("ToolMusicText", idStr, nil, true)
            end)
            if not ok then
                return false, "เล่นเพลงไม่สำเร็จ: " .. tostring(err)
            end
            print("[Boombox] fired PlayerToolEvent ToolMusicText", idStr)
            return true
        end

        -- เล่นผ่านสเก็ตบอร์ด: ตรรกะอยู่ที่ BH.Skate (ใช้ร่วมกับหน้าต่างเล็ก)
        function BH.SetMusicTarget(target)
            BH.MusicTarget = target
        end

        local function playOnSkateboard(songId, myToken)
            return BH.Skate.Play(songId, function() return cancelPlayToken ~= myToken end)
        end

        local iconBar
        local songPlaying = false
        local PLAY_RED = Color3.fromRGB(255, 69, 58)

        -- ปุ่มเดียวสลับ เล่น/หยุด: ตอนเล่นเป็นไอคอนหยุดสีแดง ตอนหยุดเป็นไอคอนเล่นสีเน้นของธีม
        local function setPlayingVisual(on)
            songPlaying = on
            if iconBar then
                pcall(function()
                    iconBar:SetButton(2, { Icon = on and "stop" or "play", Color = on and PLAY_RED or false })
                end)
            end
        end

        local function playSelected()
            if not selectedMusicId then
                musicNotify("กรุณาเลือกเพลงก่อนดำเนินการ", "triangle-alert", 3)
                return
            end
            if boomboxBusy then
                musicNotify("กรุณารอสักครู่", "hourglass", 2)
                return
            end

            local id = selectedMusicId
            boomboxBusy = true
            cancelPlayToken = cancelPlayToken + 1
            local myToken = cancelPlayToken
            task.spawn(function()
                local ok, success, msg = pcall(BH.MusicTarget == "skate" and playOnSkateboard or playOnBoombox, id, myToken)
                boomboxBusy = false
                if cancelPlayToken ~= myToken then
                    return
                end

                if not ok then
                    warn("[Boombox] error:", success)
                    musicNotify("ไม่สามารถเล่นเพลงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 5)
                elseif success then
                    setPlayingVisual(true)
                    musicNotify("เริ่มเล่นเพลงเรียบร้อยแล้ว", "music", 3)
                else
                    warn("[Music]", msg)
                    musicNotify(BH.MusicTarget == "skate" and tostring(msg or "เล่นผ่านสเก็ตบอร์ดไม่สำเร็จ") or "ไม่สามารถเล่นเพลงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 5)
                end
            end)
        end

        local function stopSong()
            cancelPlayToken = cancelPlayToken + 1
            setPlayingVisual(false)
            task.spawn(function()
                if BH.MusicTarget == "skate" then
                    BH.Skate.Stop()
                else
                    __rvxHardStop(fireStopCalls)
                end
            end)
        end

        local function togglePlay()
            if songPlaying or boomboxBusy then
                stopSong()
            else
                playSelected()
            end
        end

        local refreshingSongs = false
        local function refreshSongs()
            if refreshingSongs then
                musicNotify("ระบบกำลังอัปเดตรายการ กรุณารอสักครู่", "hourglass", 2)
                return
            end
            refreshingSongs = true
            musicNotify("กำลังอัปเดตรายการเพลง กรุณารอสักครู่", "refresh", 2)
            local songs, err = fetchAllMusicSongs(function(n)
                pcall(function()
                    musicCountLabel:SetTitle("คลังเพลง • กำลังโหลด " .. tostring(n) .. " เพลง")
                end)
            end)
            refreshingSongs = false
            if not songs then
                warn("[Music]", err)
                musicNotify("ไม่สามารถโหลดรายการเพลงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 5)
                return
            end

            allMusicSongs = songs
            if selectedMusicSource ~= "custom" then
                selectedMusicId = nil
                selectedMusicSource = nil
                if musicPicker then
                    pcall(function() musicPicker:Clear() end)
                end
            end
            applyMusicFilter("")
            updateMusicCount(#allMusicSongs)
            musicNotify("อัปเดตรายการเพลงเรียบร้อยแล้ว ทั้งหมด " .. tostring(#allMusicSongs) .. " เพลง", "music", 3)
        end

        -- ปุ่มไอคอนล้วนอยู่การ์ดเดียวกับตัวเลือกเพลง (รับลำโพง / เล่น-หยุด / อัปเดต)
        iconBar = MusicTab:AddIconBar({
            Buttons = {
                { Icon = "volume", Callback = grabSpeaker },
                { Icon = "play", Primary = true, Callback = togglePlay },
                { Icon = "refresh", Callback = function() task.spawn(refreshSongs) end },
            },
        })

        -- UI เวอร์ชันเก่าที่ไม่รองรับแถบไอคอน: ใช้ปุ่มข้อความเหมือนเดิม
        if not iconBar then
            MusicTab:AddSection({ Icon = "volume", Name = "ลำโพง" })
            MusicTab:AddButton({ Icon = "hand", Name = "รับลำโพง", Description = "ถือลำโพงก่อนเริ่มเล่นเพลง", Callback = grabSpeaker })
            MusicTab:AddButton({ Icon = "play", Name = "เล่นเพลง", Primary = true, Callback = playSelected })
            MusicTab:AddButton({ Icon = "stop", Name = "หยุดเพลง", Callback = stopSong })
            MusicTab:AddButton({ Icon = "refresh", Name = "อัปเดตรายการเพลง", Callback = function() task.spawn(refreshSongs) end })
        end

        -- ===== คลังเพลงของฉัน (เก็บในเครื่อง) =====
        local MySongs = BH.MySongs
        local pendingSongName = ""
        local mySongNameBox
        local savingMySong = false

        local function reloadWithMine()
            allMusicSongs = MySongs.Merge(allMusicSongs)
            applyMusicFilter("")
            updateMusicCount(#allMusicSongs)
        end

        local function saveMySong()
            if savingMySong then
                musicNotify("ระบบกำลังบันทึก กรุณารอสักครู่", "hourglass", 2)
                return
            end
            local id = selectedMusicId and tostring(selectedMusicId) or nil
            if not id or not id:match("^%d+$") then
                musicNotify("กรุณาเลือกเพลงหรือระบุรหัสเพลง (ID) ก่อนบันทึก", "triangle-alert", 3)
                return
            end
            savingMySong = true
            local typed = tostring(pendingSongName or ""):gsub("^%s+", ""):gsub("%s+$", "")
            task.spawn(function()
                local name = typed
                if name == "" then
                    -- ไม่ตั้งชื่อ: ใช้ชื่อเดิมในคลังของฉัน -> ชื่อในคลังหลัก -> ชื่อจาก Roblox
                    name = MySongs.GetName(id) or ""
                    if name == "" then
                        for _, song in ipairs(allMusicSongs) do
                            if song.ID == id and not song.Mine then
                                name = song.Name
                                break
                            end
                        end
                    end
                    if name == "" then
                        musicNotify("กำลังดึงชื่อเพลง...", "refresh", 2)
                        name = MySongs.LookupName(id) or ""
                    end
                end
                if name == "" then
                    name = "เพลง " .. id
                end

                local ok, saved = MySongs.Add(id, name)
                savingMySong = false
                pendingSongName = ""
                if mySongNameBox then
                    pcall(function() mySongNameBox:Set("") end)
                end
                reloadWithMine()
                if musicPicker then
                    pcall(function() musicPicker:Set(id, true) end)
                end
                selectedMusicId = id
                selectedMusicSource = "list"
                if saved then
                    musicNotify("บันทึกลงคลังของฉันเรียบร้อยแล้ว: " .. name, "save", 3)
                else
                    musicNotify("บันทึกแล้ว แต่อุปกรณ์นี้ไม่รองรับการเก็บไฟล์ เพลงจะหายเมื่อปิดเกม", "triangle-alert", 5)
                end
            end)
        end

        local function removeMySong()
            local id = selectedMusicId and tostring(selectedMusicId) or nil
            if not id or not MySongs.Has(id) then
                musicNotify("เพลงที่เลือกไม่ได้อยู่ในคลังของฉัน", "triangle-alert", 3)
                return
            end
            local _, back = MySongs.Remove(id)
            local rest = {}
            for _, song in ipairs(allMusicSongs) do
                if not (song.Mine and song.ID == id) then
                    rest[#rest + 1] = song
                end
            end
            if back then
                rest[#rest + 1] = back
            end
            allMusicSongs = rest
            selectedMusicId = nil
            selectedMusicSource = nil
            if musicPicker then
                pcall(function() musicPicker:Clear() end)
            end
            applyMusicFilter("")
            updateMusicCount(#allMusicSongs)
            musicNotify("ลบออกจากคลังของฉันเรียบร้อยแล้ว", "trash", 3)
        end

        MusicTab:AddSection({ Icon = "folder", Name = "คลังเพลงของฉัน" })

        mySongNameBox = MusicTab:AddTextBox({
            Icon = "pencil",
            Name = "ชื่อเพลง (ไม่บังคับ)",
            Stacked = true,
            PlaceholderText = "ไม่ระบุ ระบบจะใช้ชื่อเดิมของเพลง",
            Callback = function(value)
                pendingSongName = tostring(value or "")
            end
        })

        MusicTab:AddButtonRow({
            Description = "บันทึกเพลงที่เลือกหรือรหัสที่ระบุไว้ด้านบน (ตั้งชื่อใหม่เพื่อเปลี่ยนชื่อได้) · ลบได้เฉพาะเพลงที่บันทึกไว้เอง ไม่กระทบคลังหลัก",
            Buttons = {
                { Icon = "save", Name = "บันทึก", Primary = true, Callback = saveMySong },
                { Icon = "trash", Name = "ลบออก", Danger = true, Callback = removeMySong },
            },
        })

        -- แสดงเพลงของฉันทันทีที่เปิดแท็บ แม้ยังไม่ได้โหลดคลังหลัก
        if #allMusicSongs == 0 and MySongs.Count() > 0 then
            reloadWithMine()
        end

        MusicTab:AddSection({ Icon = "wrench", Name = "ตัวช่วยเพลง" })

        -- UI รุ่นเก่าที่ไม่มีการ์ดเพลง (ไม่มีไอคอนคัดลอกในการ์ด): คงปุ่มข้อความไว้
        if not musicPicker then
            MusicTab:AddButton({
                Icon = "copy",
                Name = "คัดลอกรหัสเพลง (ID)",
                Callback = function()
                    if selectedMusicId and setclipboard then
                        pcall(setclipboard, tostring(selectedMusicId))
                        musicNotify("คัดลอกรหัสเพลงแล้ว: " .. tostring(selectedMusicId), "copy", 2)
                    end
                end
            })
        end

        MusicTab:AddButton({
            Icon = "external-link",
            Name = "เปิดหน้าต่างขนาดเล็ก",
            Description = "หน้าต่างควบคุมการเล่นเพลงแบบย่อ",
            Callback = function()
                if BHMode.OpenMini then
                    BHMode.OpenMini()
                end
            end
        })

        task.spawn(function()
            if not getgenv().BH_MUSIC_AUTOLOAD then return end
            task.wait(8)
            local songs, err = fetchAllMusicSongs(function(n)
                    pcall(function()
                        musicCountLabel:SetTitle("คลังเพลง • กำลังโหลด " .. tostring(n) .. " เพลง")
                    end)
                end)
            if not songs then
                warn("[Music]", err)
                    musicNotify("ไม่สามารถโหลดรายการเพลงได้ กรุณาลองใหม่อีกครั้ง", "triangle-alert", 5)
                return
            end

            allMusicSongs = songs
            applyMusicFilter("")
            updateMusicCount(#allMusicSongs)
        end)
    end)

    table.insert(__rvxTabQueue, function()
        local GrabTab = BH.TabRefs.Music or RVXWindow:MakeTab("MusicGrab")
    BH.TabRefs.MusicGrab = GrabTab

        local GRAB_NEAR_RADIUS = 80

        local function grabNotify(text, icon, duration)
            pcall(function()
                WindUI:Notify({
                    Title = "ดึงไอดีเพลง",
                    Content = tostring(text),
                    Duration = duration or 3,
                    Icon = icon or "download"
                })
            end)
        end

        local function getRootPos(player)
            local char = player and player.Character
            local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
            return hrp and hrp.Position or nil
        end

        local function getMyPos()
            return getRootPos(pl)
        end

        local function parseSoundId(soundId)
            if type(soundId) ~= "string" or soundId == "" then
                return nil
            end
            local digits = soundId:match("%d+")
            if digits and #digits >= 3 then
                return digits
            end
            return nil
        end

        local function findOwner(sound, playersByName, others)
            local node = sound.Parent
            while node and node ~= workspace do
                local p = __RVXPlayers:GetPlayerFromCharacter(node)
                if p then
                    return p
                end
                if playersByName[node.Name] then
                    return playersByName[node.Name]
                end
                local attr = node:GetAttribute("Owner") or node:GetAttribute("OwnerName")
                if type(attr) == "string" and playersByName[attr] then
                    return playersByName[attr]
                end
                node = node.Parent
            end

            local part = sound.Parent
            while part and not part:IsA("BasePart") do
                part = part.Parent
            end
            if part and part:IsA("BasePart") then
                local best, bestDist = nil, GRAB_NEAR_RADIUS
                for _, p in ipairs(others) do
                    local pos = getRootPos(p)
                    if pos then
                        local d = (pos - part.Position).Magnitude
                        if d < bestDist then
                            best, bestDist = p, d
                        end
                    end
                end
                return best
            end
            return nil
        end

        local function scanPlayerMusic()
            local results, seen = {}, {}
            local playersByName, others = {}, {}
            for _, p in ipairs(__RVXPlayers:GetPlayers()) do
                if p ~= pl then
                    playersByName[p.Name] = p
                    table.insert(others, p)
                end
            end

            local myPos = getMyPos()

            local function addSound(sound)
                if not sound:IsA("Sound") or not sound.IsPlaying then
                    return
                end
                -- เพลงบนสเก็ตบอร์ดอยู่ที่ NoMotorVehicleModel.Middle.PlayersChoice
                -- เสียงอื่นในโมเดลเดียวกัน (เช่น Engine) เป็นเสียงเครื่อง ไม่ใช่เพลง ข้ามไป
                local onSkate = sound:FindFirstAncestor("NoMotorVehicleModel") ~= nil
                if onSkate and sound.Name ~= "PlayersChoice" then
                    return
                end
                local id = parseSoundId(sound.SoundId)
                if not id then
                    return
                end
                local owner = findOwner(sound, playersByName, others)
                if not owner then
                    return
                end
                local key = owner.UserId .. ":" .. id
                if seen[key] then
                    return
                end
                seen[key] = true

                local dist = math.huge
                local ownerPos = getRootPos(owner)
                if myPos and ownerPos then
                    dist = (myPos - ownerPos).Magnitude
                end
                table.insert(results, { Player = owner, ID = id, Distance = dist, Skate = onSkate, Sound = sound })
            end

            __bhChunked(workspace:GetDescendants(), function(inst)
                if inst:IsA("Sound") then
                    addSound(inst)
                end
            end, 500)

            table.sort(results, function(a, b)
                return a.Distance < b.Distance
            end)
            return results
        end

        local function optionText(entry)
            return entry.Player.Name .. " | " .. entry.ID
        end

        local function entryKey(entry)
            return tostring(entry.Player.UserId) .. ":" .. entry.ID
        end

        -- ชื่อเพลงจากไอดี (ดึงพร้อมกัน รอไม่เกิน 4 วินาที ถ้าดึงไม่ได้จะแสดงเป็น ID แทน)
        local songNameCache = {}
        local function resolveSongNames(results)
            local pending, started = 0, {}
            for _, entry in ipairs(results) do
                local id = entry.ID
                if songNameCache[id] == nil and not started[id] then
                    started[id] = true
                    pending = pending + 1
                    task.spawn(function()
                        local ok, info = pcall(function()
                            return game:GetService("MarketplaceService"):GetProductInfo(tonumber(id))
                        end)
                        songNameCache[id] = (ok and type(info) == "table" and type(info.Name) == "string") and info.Name or ""
                        pending = pending - 1
                    end)
                end
            end
            local waited = 0
            while pending > 0 and waited < 4 do
                task.wait(0.1)
                waited = waited + 0.1
            end
        end

        local function songTitle(entry)
            local name = songNameCache[entry.ID]
            if type(name) == "string" and name ~= "" then
                return name
            end
            return "ID " .. entry.ID
        end

        -- การ์ดเพลง: ปกจากไอดี + ชื่อเพลง + (ไอดี · ชื่อผู้เล่น · ระยะ) เหมือนรายการเพลง
        local function buildGrabCards(results)
            local cards = {}
            local useThumb = not (getgenv and getgenv().RVX_AUDIO_THUMB == false)
            for _, entry in ipairs(results) do
                local dist = entry.Distance < math.huge and (" · " .. tostring(math.floor(entry.Distance)) .. " studs") or ""
                cards[#cards + 1] = {
                    id = entryKey(entry),
                    title = songTitle(entry),
                    sub = "ID " .. entry.ID .. " · " .. entry.Player.Name .. dist .. (entry.Skate and " · สเก็ตบอร์ด" or ""),
                    image = useThumb and ("rbxthumb://type=Asset&id=" .. entry.ID .. "&w=150&h=150") or nil,
                }
            end
            return cards
        end

        local grabbed = {}
        local selectedGrabId = nil
        local grabPicker = nil
        local grabDropdown = nil
        local grabCountLabel = nil

        local function copyId(id)
            if setclipboard then
                pcall(setclipboard, tostring(id))
                return true
            end
            return false
        end

        -- ===== กรองเพลงดักไอดี =====
        -- บางคนวางเสียงหลอกไว้ให้ระบบสแกนเจอ (เงียบหรือชื่อเพลงเป็นข้อความกันดัก) ขณะที่เพลงจริงเล่นอีกที่
        -- ตัดออกด้วย 3 เงื่อนไข: 1) ไอดีที่รู้ว่าเป็นตัวหลอก 2) ชื่อเพลงมีข้อความกันดัก
        -- 3) กำลังเล่นแต่ไม่มีเสียงออกมาเลย (PlaybackLoudness เป็นศูนย์ตลอดช่วงตรวจ)
        local TRAP_FILE = "BrookhavenMusicTraps.json"
        -- 82770992474380: ชื่อ "กันดักโดย 191 ..." พบจากภาพที่ผู้ใช้ส่งมา (เป็นเสียงหลอก)
        local trapIds = { ["82770992474380"] = true }
        local silentSeen = {}
        local trapFilterOn = true
        local TRAP_NAME_HINTS = { "กันดัก", "ดักไอดี", "anti grab", "anti-grab", "antigrab", "anti id" }

        pcall(function()
            if isfile and readfile and isfile(TRAP_FILE) then
                local data = game:GetService("HttpService"):JSONDecode(readfile(TRAP_FILE))
                if type(data) == "table" then
                    for _, id in ipairs(data) do
                        if type(id) == "string" and id:match("^%d+$") then trapIds[id] = true end
                    end
                end
            end
        end)

        local function saveTraps()
            pcall(function()
                local list = {}
                for id in pairs(trapIds) do list[#list + 1] = id end
                table.sort(list)
                writefile(TRAP_FILE, game:GetService("HttpService"):JSONEncode(list))
            end)
        end

        local function looksLikeTrapName(name)
            if type(name) ~= "string" or name == "" then return false end
            local low = name:lower()
            for _, hint in ipairs(TRAP_NAME_HINTS) do
                if low:find(hint, 1, true) then return true end
            end
            return false
        end

        -- คืน (รายการที่ผ่านการกรอง, จำนวนที่ตัดออก)
        local function filterTraps(results)
            if not trapFilterOn or #results == 0 then return results, 0 end
            resolveSongNames(results)

            local peak, startPos = {}, {}
            for _, e in ipairs(results) do
                peak[e] = 0
                startPos[e] = (e.Sound and e.Sound.TimePosition) or 0
            end
            for _ = 1, 24 do -- ตรวจประมาณ 1.2 วินาที
                for _, e in ipairs(results) do
                    local s = e.Sound
                    if s and s.Parent then
                        local ok, loud = pcall(function() return s.PlaybackLoudness end)
                        if ok and type(loud) == "number" and loud > peak[e] then peak[e] = loud end
                    end
                end
                task.wait(0.05)
            end

            local kept, dropped, dirty = {}, 0, false
            for _, e in ipairs(results) do
                local s = e.Sound
                local trap = trapIds[e.ID] == true

                if not trap and looksLikeTrapName(songNameCache[e.ID]) then
                    trap = true
                    trapIds[e.ID] = true
                    dirty = true
                end

                if not trap and s and s.Parent then
                    local advancing = math.abs(s.TimePosition - startPos[e]) > 0.1
                    if s.IsLoaded and s.TimeLength > 0 and s.Volume >= 0.1 and advancing and peak[e] < 1 then
                        trap = true
                        -- จำเป็นตัวหลอกถาวรเมื่อพบว่าเงียบอย่างน้อย 2 ครั้ง กันพลาดจากช่วงเงียบต้นเพลง
                        silentSeen[e.ID] = (silentSeen[e.ID] or 0) + 1
                        if silentSeen[e.ID] >= 2 then
                            trapIds[e.ID] = true
                            dirty = true
                        end
                    end
                end

                if trap then dropped = dropped + 1 else kept[#kept + 1] = e end
            end
            if dirty then saveTraps() end
            return kept, dropped
        end

        -- ===== รายงานเสียงทั้งหมดที่กำลังเล่น (ใช้หาสาเหตุเมื่อสแกนไม่พบเพลง) =====
        local function buildSoundReport()
            local playersByName, others = {}, {}
            for _, p in ipairs(__RVXPlayers:GetPlayers()) do
                if p ~= pl then
                    playersByName[p.Name] = p
                    others[#others + 1] = p
                end
            end

            local list = {}
            for _, root in ipairs({ workspace, game:GetService("SoundService") }) do
                __bhChunked(root:GetDescendants(), function(inst)
                    if inst:IsA("Sound") and inst.IsPlaying then list[#list + 1] = inst end
                end, 500)
            end

            local peak, startPos = {}, {}
            for _, s in ipairs(list) do
                peak[s] = 0
                startPos[s] = s.TimePosition
            end
            for _ = 1, 12 do
                for _, s in ipairs(list) do
                    pcall(function()
                        if s.PlaybackLoudness > peak[s] then peak[s] = s.PlaybackLoudness end
                    end)
                end
                task.wait(0.05)
            end

            local lines = { "จำนวนเสียงที่กำลังเล่น: " .. tostring(#list) }
            for i, s in ipairs(list) do
                if i > 60 then
                    lines[#lines + 1] = "... (แสดงเฉพาะ 60 รายการแรก)"
                    break
                end
                local id = parseSoundId(s.SoundId) or "-"
                local owner = nil
                pcall(function() owner = findOwner(s, playersByName, others) end)
                local verdict = "-"
                if trapIds[id] then
                    verdict = "ไอดีหลอกที่รู้จัก"
                elseif looksLikeTrapName(songNameCache[id]) then
                    verdict = "ชื่อมีข้อความกันดัก"
                elseif s.IsLoaded and s.Volume >= 0.1 and peak[s] < 1
                    and math.abs(s.TimePosition - startPos[s]) > 0.1 then
                    verdict = "เงียบ (ถูกตัดเป็นตัวหลอก)"
                end
                lines[#lines + 1] = string.format(
                    "%d) %s | ID %s | Volume %.2f | Loudness %.1f | เวลา %.1f/%.1f | เจ้าของ %s | ผลตัดสิน %s",
                    i, s:GetFullName(), id, s.Volume, peak[s], s.TimePosition, s.TimeLength,
                    owner and owner.Name or "-", verdict)
            end
            return table.concat(lines, "\n")
        end

        local function refreshGrabList(silent)
            local results = scanPlayerMusic()
            local droppedTraps
            results, droppedTraps = filterTraps(results)
            grabbed = {}
            local options = {}
            for _, entry in ipairs(results) do
                grabbed[entryKey(entry)] = entry
                table.insert(options, optionText(entry))
            end
            selectedGrabId = nil

            if grabPicker then
                if #results > 0 then
                    resolveSongNames(results)
                end
                pcall(function()
                    grabPicker:Clear()
                end)
                pcall(function()
                    grabPicker:Refresh(buildGrabCards(results))
                end)
            elseif grabDropdown then
                grabbed = {}
                for _, entry in ipairs(results) do
                    grabbed[optionText(entry)] = entry
                end
                pcall(function()
                    grabDropdown:Refresh(options)
                end)
            end
            pcall(function()
                grabCountLabel:SetTitle("เพลงจากผู้เล่น • พบ " .. tostring(#results) .. " รายการ"
                    .. (droppedTraps > 0 and (" (กรองเพลงดักไอดี " .. tostring(droppedTraps) .. ")") or ""))
            end)

            if silent and droppedTraps > 0 then
                grabNotify("กรองเพลงดักไอดีออก " .. tostring(droppedTraps) .. " รายการ", "shield-check", 2)
            end
            if not silent then
                if #results == 0 then
                    grabNotify(droppedTraps > 0 and ("ไม่พบเพลงจริง (กรองเพลงดักไอดีออก " .. tostring(droppedTraps) .. " รายการ)")
                        or "ยังไม่พบเพลงที่ผู้เล่นกำลังเล่นอยู่", "search", 3)
                else
                    grabNotify("พบ " .. tostring(#results) .. " รายการ"
                        .. (droppedTraps > 0 and (" (กรองเพลงดักไอดีออก " .. tostring(droppedTraps) .. ")") or ""), "music", 2)
                end
            end
            return results
        end

        local function grabNearest()
            if not getMyPos() then
                grabNotify("ไม่พบตำแหน่งตัวละครของคุณ", "triangle-alert", 3)
                return
            end

            local results = refreshGrabList(true)
            local nearest = results[1]
            if not nearest then
                grabNotify("ไม่พบผู้เล่นที่กำลังเล่นเพลงอยู่", "search", 3)
                return
            end

            selectedGrabId = nearest.ID
            if grabPicker then
                pcall(function()
                    grabPicker:Set(entryKey(nearest), true)
                end)
            elseif grabDropdown then
                pcall(function()
                    grabDropdown:Set(optionText(nearest))
                end)
            end

            local distText = nearest.Distance < math.huge
                and (" (" .. tostring(math.floor(nearest.Distance)) .. " studs)") or ""
            if copyId(nearest.ID) then
                grabNotify(nearest.Player.Name .. distText .. "\nID: " .. nearest.ID .. " (คัดลอกแล้ว)", "download", 4)
            else
                grabNotify(nearest.Player.Name .. distText .. "\nID: " .. nearest.ID, "download", 4)
            end
        end

        GrabTab:AddSection({ Icon = "radar", Name = "สแกนเพลงจากผู้เล่น" })
        grabCountLabel = GrabTab:AddParagraph({
            Icon = "radar",
            Title = "เพลงจากผู้เล่น • ยังไม่ได้สแกน",
            Content = "แสดงเพลงที่ผู้เล่นอื่นเปิดอยู่"
        })

        GrabTab:AddButtonRow({
            Description = "สแกนผู้เล่น: ค้นหาเพลงที่ทุกคนกำลังเปิด · ดึง ID ผู้เล่นใกล้สุด: คัดลอก ID ให้โดยอัตโนมัติ",
            Buttons = {
                { Icon = "scan", Name = "สแกนผู้เล่น", Primary = true, Callback = function() refreshGrabList(false) end },
                { Icon = "target", Name = "ดึง ID ผู้เล่นใกล้สุด", Callback = grabNearest },
            },
        })

        GrabTab:AddToggle({
            Icon = "shield-check",
            Name = "กรองเพลงดักไอดี",
            Description = "ตัดเสียงหลอกที่เงียบหรือตั้งชื่อกันดักออกจากรายการ เพื่อให้ได้ไอดีของเพลงที่เล่นอยู่จริง",
            Default = true,
            Callback = function(v)
                if type(v) == "table" and v.Value ~= nil then v = v.Value end
                trapFilterOn = v == true
            end,
        })

        GrabTab:AddButton({
            Icon = "clipboard-list",
            Name = "ตรวจสอบเสียงทั้งหมด",
            Description = "สร้างรายงานเสียงที่กำลังเล่นในเกมและคัดลอกไว้ ใช้ตรวจหาสาเหตุเมื่อสแกนไม่พบเพลง",
            Callback = function()
                grabNotify("กำลังตรวจสอบเสียงทั้งหมด กรุณารอสักครู่", "search", 2)
                task.spawn(function()
                    local ok, report = pcall(buildSoundReport)
                    if not ok then
                        grabNotify("สร้างรายงานไม่สำเร็จ: " .. tostring(report), "triangle-alert", 4)
                        return
                    end
                    print("[รายงานเสียง]\n" .. report)
                    if copyId and setclipboard then
                        pcall(setclipboard, report)
                        grabNotify("คัดลอกรายงานเสียงเรียบร้อยแล้ว นำไปวางในแชทได้", "clipboard-check", 4)
                    else
                        grabNotify("ตัวรันสคริปต์ไม่รองรับการคัดลอก ดูรายงานได้ในคอนโซล (F9)", "info", 5)
                    end
                end)
            end,
        })

        grabPicker = GrabTab:AddSongPicker({
            Name = "เพลงที่พบ",
            Options = {},
            Placeholder = "ยังไม่มีเพลง กดสแกนผู้เล่นก่อน",
            PlaceholderSub = "เลือกเพื่อดูภาพปกและรหัสเพลง",
            MaxVisible = 5,
            OnCopy = function(key)
                local entry = key and grabbed[key] or nil
                if entry and copyId(entry.ID) then
                    grabNotify("คัดลอกรหัสเพลงแล้ว: " .. tostring(entry.ID), "copy", 2)
                else
                    grabNotify("อุปกรณ์นี้ไม่รองรับการคัดลอก", "triangle-alert", 3)
                end
            end,
            Callback = function(key)
                local entry = key and grabbed[key] or nil
                selectedGrabId = entry and entry.ID or nil
            end
        })

        -- UI เวอร์ชันเก่าที่ไม่รองรับการ์ดเพลง: ใช้ Dropdown ข้อความเหมือนเดิม
        if not grabPicker then
            grabDropdown = GrabTab:AddDropdown({
                Icon = "layers",
                Name = "เพลงที่พบ",
                Options = {},
                Default = "",
                Callback = function(value)
                    local entry = type(value) == "string" and grabbed[value] or nil
                    if entry then
                        selectedGrabId = entry.ID
                    end
                end
            })
        end

        GrabTab:AddButton({
            Icon = "copy",
            Name = "คัดลอกรหัสเพลงที่พบ",
            Callback = function()
                if not selectedGrabId then
                    grabNotify("กรุณาเลือกเพลงจากรายการก่อน", "triangle-alert", 3)
                    return
                end
                if copyId(selectedGrabId) then
                    grabNotify("คัดลอกรหัสเพลงแล้ว: " .. tostring(selectedGrabId), "copy", 2)
                else
                    grabNotify("ตัวรันสคริปต์ไม่รองรับการคัดลอก", "triangle-alert", 3)
                end
            end
        })
    end)

    table.insert(__rvxTabQueue, function()
    local PlayerTab = RVXWindow:MakeTab("Player")
    BH.TabRefs.Player = PlayerTab
    local WarpTab = RVXWindow:MakeTab({ Title = "วาร์ป", Icon = "map-pin" })
    BH.TabRefs.Warp = WarpTab
    local PrankTab = RVXWindow:MakeTab("Prank")
    BH.TabRefs.Prank = PrankTab

    -- ===== ตัวควบคุมการส่องมุมมองกลาง: ใช้ร่วมกันทั้งแท็บผู้เล่นและแท็บแกล้ง (เปิดอันหนึ่ง อีกอันปิดเอง) =====
    local Spec = { conn = nil, owner = nil, release = nil }
    function Spec.stop()
        if Spec.conn then Spec.conn:Disconnect() Spec.conn = nil end
        local rel = Spec.release
        Spec.release, Spec.owner = nil, nil
        local cam, ch = workspace.CurrentCamera, pl.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if cam and hum then cam.CameraSubject = hum end
        if rel then pcall(rel) end
    end
    function Spec.start(owner, getTarget, release)
        if Spec.conn then Spec.stop() end
        Spec.owner, Spec.release = owner, release
        Spec.conn = BH.Track(RunService.RenderStepped, function()
            local cam = workspace.CurrentCamera
            local plr = getTarget()
            local th = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            if cam and th and cam.CameraSubject ~= th then
                cam.CameraSubject = th
            end
        end)
    end
    BH.OnClose(Spec.stop)

    -- ===== ตัวช่วยกลาง: เลือกผู้เล่นเป้าหมาย (การ์ดโปรไฟล์ + อัปเดตรายชื่ออัตโนมัติ) =====
    local function newTargetPicker(tab, title, placeholder)
        local P = __RVXPlayers
        local state = { name = nil }

        local function others()
            local list = {}
            for _, plr in ipairs(P:GetPlayers()) do
                if plr ~= pl then list[#list + 1] = plr end
            end
            table.sort(list, function(a, b) return a.DisplayName:lower() < b.DisplayName:lower() end)
            return list
        end
        local function names()
            local t = {}
            for _, plr in ipairs(others()) do t[#t + 1] = plr.Name end
            return t
        end
        local function cards()
            local c = {}
            for _, plr in ipairs(others()) do
                c[#c + 1] = {
                    id = plr.Name,
                    title = plr.DisplayName,
                    sub = "@" .. plr.Name .. " · " .. tostring(plr.UserId),
                    image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=150&h=150",
                }
            end
            return c
        end

        local picker = tab:AddSongPicker({
            Name = title,
            Options = cards(),
            Placeholder = placeholder or "เลือกผู้เล่น",
            PlaceholderSub = "แตะเพื่อดูโปรไฟล์ผู้เล่นในเซิร์ฟเวอร์",
            MaxVisible = 5,
            Glyph = "user",
            Round = true,
            Callback = function(id)
                state.name = id and tostring(id) or nil
            end,
        })
        local dropdown = nil
        if not picker then
            dropdown = tab:AddDropdown({
                Icon = "users", Name = title, Options = names(), AllowNone = true,
                Callback = function(v) state.name = v end,
            })
        end

        local sig, pending = nil, false
        local function refresh()
            if pending then return end
            pending = true
            task.delay(1.5, function()
                pending = false
                local list = names()
                local s2 = table.concat(list, ",")
                if s2 == sig then return end
                sig = s2
                if picker then
                    pcall(function() picker:Refresh(cards()) end)
                    if state.name and not P:FindFirstChild(state.name) then
                        state.name = nil
                        pcall(function() picker:Clear() end)
                    end
                elseif dropdown then
                    pcall(function() dropdown:Refresh(list) end)
                end
            end)
        end
        BH.Track(P.PlayerAdded, refresh)
        BH.Track(P.PlayerRemoving, refresh)

        -- คืน Player ที่เลือกอยู่ (ถ้าออกจากเกมแล้วคืน nil)
        function state.get()
            local plr = state.name and P:FindFirstChild(state.name)
            if plr and plr:IsA("Player") then return plr end
            return nil
        end
        return state
    end
    -- ===== การเคลื่อนไหวและการมองเห็น =====
    do
        local function getHRP()
            local c = pl.Character
            return c and c:FindFirstChild("HumanoidRootPart")
        end
        local function getHum()
            local c = pl.Character
            return c and c:FindFirstChildOfClass("Humanoid")
        end

        -- หมุนตัวละคร: หมุนที่ตำแหน่งจริงของตัวละคร ผู้เล่นอื่นจึงมองเห็นด้วย
        local spinSpeed, spinConn = 60, nil
        local function setSpin(on)
            if spinConn then spinConn:Disconnect() spinConn = nil end
            if on then
                spinConn = BH.Track(RunService.Heartbeat, function(dt)
                    local hrp, hum = getHRP(), getHum()
                    if not hrp then return end
                    if hum and hum.AutoRotate then hum.AutoRotate = false end
                    hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(spinSpeed * 60 * dt), 0)
                end)
            else
                local hum = getHum()
                if hum then hum.AutoRotate = true end
            end
        end

        BH.OnClose(function()
            setSpin(false)
        end)

        do
            local build = (function()
            return function(ctx)
                local BH, WindUI, Tab = ctx.BH, ctx.WindUI, ctx.Tab

                local Players = game:GetService("Players")
                local RunService = game:GetService("RunService")
                local UIS = game:GetService("UserInputService")
                local HttpService = game:GetService("HttpService")
                local TeleportService = game:GetService("TeleportService")
                local pl = Players.LocalPlayer


                -- ===== helpers =====
                local function note(text, icon, dur)
                    pcall(function()
                        WindUI:Notify({ Title = ctx.Title or "ระบบ", Content = tostring(text), Duration = dur or 3, Icon = icon or "info" })
                    end)
                end

                local function val(v)
                    if type(v) == "table" and v.Value ~= nil then return v.Value end
                    return v
                end

                local function str(v)
                    v = val(v)
                    if type(v) == "table" then v = v.Title or v.Name or v[1] end
                    if v == nil then return nil end
                    return tostring(v)
                end

                local function getChar() return pl.Character end
                local function getHum()
                    local c = getChar()
                    return c and c:FindFirstChildOfClass("Humanoid")
                end
                local function getRoot()
                    local c = getChar()
                    return c and c:FindFirstChild("HumanoidRootPart")
                end

                local function safeParent()
                    local ok, h = pcall(function() return gethui and gethui() end)
                    if ok and h then return h end
                    return game:GetService("CoreGui")
                end

                local function track(signal, fn)
                    if BH and BH.Track then return BH.Track(signal, fn) end
                    return signal:Connect(fn)
                end

                local function otherPlayerNames()
                    local t = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= pl then t[#t + 1] = p.Name end
                    end
                    table.sort(t, function(a, b) return a:lower() < b:lower() end)
                    return t
                end

                -- ======================================================
                -- 1) FLY + NOCLIP
                -- ======================================================
                local Fly = { on = false, speed = 70, smooth = 10, vel = Vector3.new(0, 0, 0), conn = nil }
                local Noclip = { on = false, conn = nil, touched = {} }

                local function flyStep(dt)
                    local root, hum = getRoot(), getHum()
                    local cam = workspace.CurrentCamera
                    if not (root and hum and cam) then return end

                    local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
                    local flatLook = Vector3.new(look.X, 0, look.Z)
                    local flatRight = Vector3.new(right.X, 0, right.Z)
                    local md = hum.MoveDirection
                    local dir = Vector3.new(0, 0, 0)

                    if md.Magnitude > 0.01 then
                        local f = flatLook.Magnitude > 0.001 and md:Dot(flatLook.Unit) or 0
                        local r = flatRight.Magnitude > 0.001 and md:Dot(flatRight.Unit) or 0
                        dir = look * f + right * r
                    end
                    if not UIS:GetFocusedTextBox() then
                        if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
                        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
                    end

                    local target = Vector3.new(0, 0, 0)
                    if dir.Magnitude > 0.01 then target = dir.Unit * Fly.speed end

                    local alpha = 1 - math.exp(-dt * Fly.smooth)
                    Fly.vel = Fly.vel:Lerp(target, alpha)

                    hum.PlatformStand = true
                    root.AssemblyLinearVelocity = Fly.vel
                    root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
                    if flatLook.Magnitude > 0.001 then
                        root.CFrame = CFrame.new(root.Position, root.Position + flatLook)
                    end
                end

                local function setFly(on)
                    on = val(on) == true
                    if on == Fly.on then return end
                    Fly.on = on
                    if Fly.conn then Fly.conn:Disconnect() Fly.conn = nil end
                    if on then
                        Fly.vel = Vector3.new(0, 0, 0)
                        Fly.conn = track(RunService.Heartbeat, flyStep)
                    else
                        local hum = getHum()
                        if hum then hum.PlatformStand = false end
                        local root = getRoot()
                        if root then root.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
                    end
                end

                local function noclipStep()
                    local c = getChar()
                    if not c then return end
                    for _, d in ipairs(c:GetDescendants()) do
                        if d:IsA("BasePart") and d.CanCollide then
                            Noclip.touched[d] = true
                            d.CanCollide = false
                        end
                    end
                end

                local function setNoclip(on)
                    on = val(on) == true
                    if on == Noclip.on then return end
                    Noclip.on = on
                    if Noclip.conn then Noclip.conn:Disconnect() Noclip.conn = nil end
                    if on then
                        Noclip.conn = track(RunService.Stepped, noclipStep)
                    else
                        for part in pairs(Noclip.touched) do
                            if part.Parent then part.CanCollide = true end
                        end
                        Noclip.touched = {}
                    end
                end

                Tab:AddSection({ Icon = "move", Name = "การเคลื่อนไหว" })
                if ctx.Spin then
                    Tab:AddToggle({ Icon = "refresh", Name = "หมุนตัวละคร", Description = "ผู้เล่นอื่นมองเห็นด้วย",
                        Default = false, Callback = function(v) ctx.Spin.set(val(v) == true) end })
                    Tab:AddSlider({ Name = "ความเร็วการหมุน", Min = 10, Max = 150, Default = 60, Step = 1,
                        Callback = function(v) ctx.Spin.setSpeed(tonumber(val(v)) or 60) end })
                end
                Tab:AddToggle({
                    Icon = "plane", Name = "บิน",
                    Description = "ควบคุมด้วยจอยหรือ WASD ตามทิศทางกล้อง | คอมพิวเตอร์: Space = ขึ้น, Ctrl = ลง | เมื่อปล่อยจะลอยนิ่ง",
                    Default = false, Callback = setFly,
                })
                Tab:AddSlider({ Name = "ความเร็วบิน", Min = 10, Max = 300, Default = 70, Step = 5,
                    Callback = function(v) Fly.speed = tonumber(val(v)) or 70 end })
                Tab:AddSlider({ Name = "ความไวในการตอบสนอง", Min = 2, Max = 25, Default = 10, Step = 1,
                    Callback = function(v) Fly.smooth = tonumber(val(v)) or 10 end })
                Tab:AddToggle({
                    Icon = "ghost", Name = "ทะลุกำแพง",
                    Description = "เมื่อปิด ระบบจะคืนค่าการชนเฉพาะชิ้นส่วนที่ปิดไว้เท่านั้น",
                    Default = false, Callback = setNoclip,
                })

                -- ======================================================
                -- 6) CHARACTER (speed / jump lock, infinite jump)
                -- ======================================================
                local Char = {
                    speedOn = false, speed = 40, jumpOn = false, jump = 80, inf = false,
                    conn = nil, origSpeed = nil, origJump = nil, origUseJP = nil, jumpConn = nil,
                }

                local function charEnsureLoop()
                    local need = Char.speedOn or Char.jumpOn
                    if need and not Char.conn then
                        Char.conn = track(RunService.Heartbeat, function()
                            local h = getHum()
                            if not h then return end
                            if Char.speedOn then h.WalkSpeed = Char.speed end
                            if Char.jumpOn then
                                h.UseJumpPower = true
                                h.JumpPower = Char.jump
                            end
                        end)
                    elseif (not need) and Char.conn then
                        Char.conn:Disconnect()
                        Char.conn = nil
                    end
                end

                Tab:AddSection({ Icon = "user", Name = "ตัวละคร" })
                Tab:AddToggle({ Icon = "zap", Name = "ล็อกความเร็ววิ่ง",
                    Description = "ตั้งค่าซ้ำทุกเฟรมเพื่อป้องกันไม่ให้เกมรีเซ็ตค่า",
                    Default = false,
                    Callback = function(v)
                        local on = val(v) == true
                        if on then
                            local h = getHum()
                            Char.origSpeed = h and h.WalkSpeed or 16
                        else
                            local h = getHum()
                            if h and Char.origSpeed then h.WalkSpeed = Char.origSpeed end
                        end
                        Char.speedOn = on
                        charEnsureLoop()
                    end })
                Tab:AddSlider({ Name = "ความเร็ววิ่ง (WalkSpeed)", Min = 16, Max = 300, Default = 40, Step = 2,
                    Callback = function(v) Char.speed = tonumber(val(v)) or 40 end })
                Tab:AddToggle({ Icon = "arrow-up", Name = "ล็อกแรงกระโดด", Default = false,
                    Callback = function(v)
                        local on = val(v) == true
                        local h = getHum()
                        if on then
                            Char.origJump = h and h.JumpPower or 50
                            Char.origUseJP = h and h.UseJumpPower
                        elseif h then
                            if Char.origUseJP ~= nil then h.UseJumpPower = Char.origUseJP end
                            if Char.origJump then h.JumpPower = Char.origJump end
                        end
                        Char.jumpOn = on
                        charEnsureLoop()
                    end })
                Tab:AddSlider({ Name = "แรงกระโดด (JumpPower)", Min = 50, Max = 300, Default = 80, Step = 5,
                    Callback = function(v) Char.jump = tonumber(val(v)) or 80 end })
                Tab:AddToggle({ Icon = "chevrons-up", Name = "กระโดดกลางอากาศไม่จำกัด", Default = false,
                    Callback = function(v)
                        Char.inf = val(v) == true
                        if Char.inf and not Char.jumpConn then
                            Char.jumpConn = track(UIS.JumpRequest, function()
                                if not Char.inf then return end
                                local h = getHum()
                                if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
                            end)
                        elseif (not Char.inf) and Char.jumpConn then
                            Char.jumpConn:Disconnect()
                            Char.jumpConn = nil
                        end
                    end })

                -- ======================================================
                -- 3) ESP
                -- ======================================================
                local ESP = {
                    on = false, maxDist = 600, who = "ทุกคน", highlight = true,
                    folder = nil, items = {}, friends = {}, acc = 0, conn = nil,
                }
                local HIGHLIGHT_CAP = 30 -- Roblox limits concurrently visible Highlights

                local function espFolder()
                    if not ESP.folder or not ESP.folder.Parent then
                        local f = Instance.new("Folder")
                        f.Name = "BHPro_ESP"
                        f.Parent = safeParent()
                        ESP.folder = f
                    end
                    return ESP.folder
                end

                local function isFriend(p)
                    local c = ESP.friends[p.UserId]
                    if c == nil then
                        ESP.friends[p.UserId] = false
                        task.spawn(function()
                            local ok, r = pcall(function() return pl:IsFriendsWith(p.UserId) end)
                            if ok then ESP.friends[p.UserId] = r == true end
                        end)
                        return false
                    end
                    return c
                end

                local function espDrop(p)
                    local it = ESP.items[p]
                    if not it then return end
                    ESP.items[p] = nil
                    pcall(function() it.gui:Destroy() end)
                    pcall(function() it.hl:Destroy() end)
                end

                local function espClear()
                    for p in pairs(ESP.items) do espDrop(p) end
                    if ESP.folder then pcall(function() ESP.folder:Destroy() end) ESP.folder = nil end
                end

                local function espMake(p)
                    local gui = Instance.new("BillboardGui")
                    gui.Name = "n_" .. p.UserId
                    gui.AlwaysOnTop = true
                    gui.Size = UDim2.new(0, 160, 0, 36)
                    gui.StudsOffset = Vector3.new(0, 3, 0)
                    gui.ResetOnSpawn = false
                    local lbl = Instance.new("TextLabel")
                    lbl.BackgroundTransparency = 1
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 13
                    lbl.TextStrokeTransparency = 0.4
                    lbl.TextColor3 = Color3.new(1, 1, 1)
                    lbl.Parent = gui
                    gui.Parent = espFolder()

                    local hl = Instance.new("Highlight")
                    hl.Name = "h_" .. p.UserId
                    hl.FillTransparency = 0.7
                    hl.OutlineTransparency = 0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Enabled = false
                    hl.Parent = espFolder()

                    ESP.items[p] = { gui = gui, label = lbl, hl = hl }
                    return ESP.items[p]
                end

                local function espStep()
                    local myRoot = getRoot()
                    local list = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= pl then
                            local c = p.Character
                            local head = c and c:FindFirstChild("Head")
                            local root = c and c:FindFirstChild("HumanoidRootPart")
                            local hum = c and c:FindFirstChildOfClass("Humanoid")
                            local fr = isFriend(p)
                            local pass = true
                            if ESP.who == "เฉพาะเพื่อน" and not fr then pass = false end
                            if ESP.who == "ไม่รวมเพื่อน" and fr then pass = false end
                            local dist = (myRoot and root) and (myRoot.Position - root.Position).Magnitude or math.huge
                            if pass and head and root and dist <= ESP.maxDist then
                                list[#list + 1] = { p = p, c = c, head = head, hum = hum, dist = dist, friend = fr }
                            else
                                espDrop(p)
                            end
                        end
                    end
                    table.sort(list, function(a, b) return a.dist < b.dist end)
                    for i, e in ipairs(list) do
                        local it = ESP.items[e.p] or espMake(e.p)
                        it.gui.Adornee = e.head
                        local hp = e.hum and math.floor(e.hum.Health) or 0
                        it.label.Text = string.format("%s\n%dm | HP %d", e.p.DisplayName, math.floor(e.dist), hp)
                        local col = e.friend and Color3.fromRGB(80, 255, 120) or Color3.fromRGB(255, 90, 90)
                        it.label.TextColor3 = col
                        it.hl.Adornee = e.c
                        it.hl.FillColor = col
                        it.hl.OutlineColor = col
                        it.hl.Enabled = ESP.highlight and i <= HIGHLIGHT_CAP
                    end
                end

                local function setESP(on)
                    on = val(on) == true
                    if on == ESP.on then return end
                    ESP.on = on
                    if ESP.conn then ESP.conn:Disconnect() ESP.conn = nil end
                    if on then
                        ESP.acc = 0
                        ESP.conn = track(RunService.Heartbeat, function(dt)
                            ESP.acc = ESP.acc + dt
                            if ESP.acc < 0.1 then return end
                            ESP.acc = 0
                            local ok, err = pcall(espStep)
                            if not ok then warn("[ESP] " .. tostring(err)) end
                        end)
                    else
                        espClear()
                    end
                end

                Tab:AddSection({ Icon = "scan-eye", Name = "การมองเห็นผู้เล่น (ESP)" })
                Tab:AddToggle({ Icon = "eye", Name = "เปิดใช้งาน ESP",
                    Description = "แสดงชื่อ ระยะ และพลังชีวิต พร้อมเรืองแสงทะลุกำแพง (เพื่อน = สีเขียว, ผู้อื่น = สีแดง)",
                    Default = false, Callback = setESP })
                Tab:AddDropdown({ Name = "กลุ่มที่แสดง", Values = { "ทุกคน", "เฉพาะเพื่อน", "ไม่รวมเพื่อน" }, Default = "ทุกคน",
                    Callback = function(v) ESP.who = str(v) or "ทุกคน" end })
                Tab:AddSlider({ Name = "ระยะสูงสุด", Min = 50, Max = 3000, Default = 600, Step = 50, Suffix = " studs",
                    Callback = function(v) ESP.maxDist = tonumber(val(v)) or 600 end })
                Tab:AddToggle({ Name = "เรืองแสงตัวละคร", Description = "จำกัดที่ 30 คนที่อยู่ใกล้ที่สุด (ข้อจำกัดของ Roblox)",
                    Default = true, Callback = function(v) ESP.highlight = val(v) == true end })

                -- ===== lifecycle =====
                track(Players.PlayerRemoving, function(p) espDrop(p) end)

                local function cleanup()
                    setFly(false)
                    setNoclip(false)
                    setESP(false)
                    local h = getHum()
                    if h then
                        if Char.speedOn and Char.origSpeed then h.WalkSpeed = Char.origSpeed end
                        if Char.jumpOn then
                            if Char.origUseJP ~= nil then h.UseJumpPower = Char.origUseJP end
                            if Char.origJump then h.JumpPower = Char.origJump end
                        end
                    end
                    Char.speedOn, Char.jumpOn, Char.inf = false, false, false
                    charEnsureLoop()
                end
                if BH and BH.OnClose then BH.OnClose(cleanup) end

                track(pl.CharacterAdded, function()
                    Fly.vel = Vector3.new(0, 0, 0)
                    Noclip.touched = {}
                end)
            end
            end)()
            build({ BH = BH, WindUI = WindUI, Tab = PlayerTab, Title = "ผู้เล่น", Spin = { set = setSpin, setSpeed = function(v) spinSpeed = tonumber(v) or 60 end } })
        end
    end

    -- ===== วาร์ป / ส่องผู้เล่น / กล้อง / คลิกวาร์ป =====
    do
        local UserInputService = game:GetService("UserInputService")
        local function note(text, icon, dur)
            pcall(function()
                WindUI:Notify({ Title = "ผู้เล่น", Content = tostring(text), Duration = dur or 3, Icon = icon or "users" })
            end)
        end
        local function getHRP()
            local c = pl.Character
            return c and c:FindFirstChild("HumanoidRootPart")
        end
        local function getHum()
            local c = pl.Character
            return c and c:FindFirstChildOfClass("Humanoid")
        end

        -- วาร์ปตัวเอง: ลุกจากที่นั่งก่อน แล้วบอกระบบกันถูกวาร์ปว่านี่คือเราวาร์ปเอง
        local function warpTo(cf)
            if not getHRP() then return false end
            local hum = getHum()
            if hum and hum.SeatPart then
                hum.Sit = false
                task.wait(0.15)
            end
            local hrp = getHRP()
            if not hrp then return false end
            BH.SelfTp = os.clock()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            hrp.CFrame = cf
            return true
        end

        WarpTab:AddSection({ Icon = "pin", Name = "วาร์ปและมุมมองผู้เล่น" })
        local pick = newTargetPicker(WarpTab, "ผู้เล่นเป้าหมาย", "เลือกผู้เล่น")
        BH.WarpTo = warpTo
        BH.PlayerPick = pick

        local function targetOrWarn()
            local plr = pick.get()
            if not plr then
                note("กรุณาเลือกผู้เล่นก่อน", "triangle-alert")
                return nil
            end
            return plr
        end

        WarpTab:AddButton({
            Icon = "navigation",
            Name = "วาร์ปไปยังผู้เล่น",
            Description = "ไปยังตำแหน่งด้านหลังผู้เล่นที่เลือก",
            Primary = true,
            Callback = function()
                local plr = targetOrWarn()
                if not plr then return end
                local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if not root then
                    note("ผู้เล่นนี้ยังไม่มีตัวละครในฉาก", "triangle-alert")
                    return
                end
                if warpTo(root.CFrame * CFrame.new(0, 0, 3)) then
                    note("วาร์ปไปยัง " .. plr.DisplayName, "navigation", 2)
                end
            end,
        })

        -- ส่องมุมมอง: ใช้ตัวควบคุมกลาง Spec (ร่วมกับแท็บแกล้ง)
        local specToggle = nil
        specToggle = WarpTab:AddToggle({
            Icon = "eye",
            Name = "ดูมุมมองผู้เล่น",
            Description = "แสดงมุมกล้องของผู้เล่นที่เลือก เมื่อปิดจะกลับสู่มุมมองของตนเอง",
            Default = false,
            Callback = function(on)
                if on then
                    if not targetOrWarn() then
                        if specToggle then pcall(function() specToggle:Set(false) end) end
                        return
                    end
                    Spec.start("player", pick.get, function()
                        if specToggle then pcall(function() specToggle:Set(false) end) end
                    end)
                elseif Spec.owner == "player" then
                    Spec.stop()
                end
            end,
        })

        -- ปุ่มคลิกวาร์ป: คลิก/แตะที่ไหนก็วาร์ปไปจุดนั้น (คลิกโดนปุ่มของเมนูไม่นับ)
        local ctpConns = {}
        local function rayPoint(x, y, viewport)
            local cam = workspace.CurrentCamera
            if not cam then return nil end
            local ray = viewport and cam:ViewportPointToRay(x, y) or cam:ScreenPointToRay(x, y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { pl.Character }
            local res = workspace:Raycast(ray.Origin, ray.Direction * 3000, params)
            return res and res.Position or nil
        end
        local function clickWarp(pos)
            local hrp = getHRP()
            if not (pos and hrp) then return end
            local look = hrp.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
            local dest = pos + Vector3.new(0, 4, 0)
            task.spawn(warpTo, CFrame.lookAt(dest, dest + flat.Unit))
        end
        local function setClickWarp(on)
            for _, c in ipairs(ctpConns) do pcall(function() c:Disconnect() end) end
            ctpConns = {}
            if not on then return end
            ctpConns[#ctpConns + 1] = BH.Track(UserInputService.InputBegan, function(input, processed)
                if processed then return end
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    local m = UserInputService:GetMouseLocation()
                    clickWarp((rayPoint(m.X, m.Y, true)))
                end
            end)
            ctpConns[#ctpConns + 1] = BH.Track(UserInputService.TouchTap, function(touches, processed)
                if processed then return end
                local t = touches[1]
                if t then clickWarp((rayPoint(t.X, t.Y, false))) end
            end)
        end
        WarpTab:AddToggle({
            Icon = "pin",
            Name = "วาร์ปด้วยการคลิก",
            Description = "เมื่อเปิด การคลิกหรือแตะที่พื้นจะวาร์ปไปยังตำแหน่งนั้น",
            Default = false,
            Callback = setClickWarp,
        })

        do
            local build = (function()
            return function(ctx)
                local BH, WindUI, Tab = ctx.BH, ctx.WindUI, ctx.Tab

                local Players = game:GetService("Players")
                local RunService = game:GetService("RunService")
                local UIS = game:GetService("UserInputService")
                local HttpService = game:GetService("HttpService")
                local TeleportService = game:GetService("TeleportService")
                local pl = Players.LocalPlayer


                -- ===== helpers =====
                local function note(text, icon, dur)
                    pcall(function()
                        WindUI:Notify({ Title = ctx.Title or "ระบบ", Content = tostring(text), Duration = dur or 3, Icon = icon or "info" })
                    end)
                end

                local function val(v)
                    if type(v) == "table" and v.Value ~= nil then return v.Value end
                    return v
                end

                local function str(v)
                    v = val(v)
                    if type(v) == "table" then v = v.Title or v.Name or v[1] end
                    if v == nil then return nil end
                    return tostring(v)
                end

                local function getChar() return pl.Character end
                local function getHum()
                    local c = getChar()
                    return c and c:FindFirstChildOfClass("Humanoid")
                end
                local function getRoot()
                    local c = getChar()
                    return c and c:FindFirstChild("HumanoidRootPart")
                end

                local function safeParent()
                    local ok, h = pcall(function() return gethui and gethui() end)
                    if ok and h then return h end
                    return game:GetService("CoreGui")
                end

                local function track(signal, fn)
                    if BH and BH.Track then return BH.Track(signal, fn) end
                    return signal:Connect(fn)
                end

                local function otherPlayerNames()
                    local t = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= pl then t[#t + 1] = p.Name end
                    end
                    table.sort(t, function(a, b) return a:lower() < b:lower() end)
                    return t
                end

                -- use the hub's own guarded warp (stands up from seats, marks BH.SelfTp)
                local function warpTo(cf)
                    if ctx.WarpTo or (BH and BH.WarpTo) then return (ctx.WarpTo or BH.WarpTo)(cf) end
                    local root = getRoot()
                    if not root then return false end
                    root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
                    root.CFrame = cf
                    return true
                end

                -- ======================================================
                -- 2) TELEPORT (saved points + to player)
                -- ======================================================
                local POINTS_FILE = "BrookhavenPro_points.json"
                local points = {}     -- name -> {x, y, z}
                local pointNames = {}
                local pointDropdown = nil
                local chosenPoint = nil
                local newPointName = ""

                local function savePoints()
                    local ok = pcall(function()
                        writefile(POINTS_FILE, HttpService:JSONEncode(points))
                    end)
                    return ok
                end

                local function loadPoints()
                    pcall(function()
                        if isfile and readfile and isfile(POINTS_FILE) then
                            local data = HttpService:JSONDecode(readfile(POINTS_FILE))
                            if type(data) == "table" then
                                for k, v in pairs(data) do
                                    if type(k) == "string" and type(v) == "table"
                                        and tonumber(v.x) and tonumber(v.y) and tonumber(v.z) then
                                        points[k] = { x = tonumber(v.x), y = tonumber(v.y), z = tonumber(v.z) }
                                    end
                                end
                            end
                        end
                    end)
                end

                local function rebuildPointNames()
                    pointNames = {}
                    for k in pairs(points) do pointNames[#pointNames + 1] = k end
                    table.sort(pointNames, function(a, b) return a:lower() < b:lower() end)
                    if pointDropdown then pcall(function() pointDropdown:Refresh(pointNames) end) end
                end
                loadPoints()
                rebuildPointNames()

                Tab:AddSection({ Icon = "bookmark", Name = "จุดวาร์ปที่บันทึกไว้" })
                Tab:AddTextBox({
                    Name = "ชื่อจุดใหม่", Placeholder = "เช่น บ้านของฉัน",
                    Callback = function(v) newPointName = str(v) or "" end,
                })
                pointDropdown = Tab:AddDropdown({
                    Name = "จุดที่บันทึกไว้", Values = pointNames,
                    Callback = function(v) chosenPoint = str(v) end,
                })
                Tab:AddButtonRow({
                    Desc = "บันทึกตำแหน่งปัจจุบัน วาร์ปไปยังจุดที่เลือก หรือลบจุดที่เลือก (เก็บในไฟล์ " .. POINTS_FILE .. ")",
                    Buttons = {
                        { Icon = "bookmark-plus", Name = "บันทึกตำแหน่ง", Callback = function()
                                    local root = getRoot()
                                    if not root then note("ไม่พบตัวละคร", "triangle-alert") return end
                                    local name = (newPointName or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    if name == "" then note("กรุณาระบุชื่อจุดก่อน", "triangle-alert") return end
                                    if #name > 40 then name = name:sub(1, 40) end
                                    local p = root.Position
                                    points[name] = { x = p.X, y = p.Y, z = p.Z }
                                    rebuildPointNames()
                                    if savePoints() then note("บันทึกจุด \"" .. name .. "\" เรียบร้อยแล้ว", "check", 2)
                                    else note("บันทึกในหน่วยความจำแล้ว แต่ไม่สามารถเขียนไฟล์ได้ (ตัวรันสคริปต์ไม่รองรับ writefile)", "triangle-alert", 4) end
                                end, },
                        { Icon = "map-pin", Name = "วาร์ปไปจุดนี้", Primary = true, Callback = function()
                                    local pt = chosenPoint and points[chosenPoint]
                                    if not pt then note("กรุณาเลือกจุดก่อน", "triangle-alert") return end
                                    if warpTo(CFrame.new(pt.x, pt.y + 3, pt.z)) then note("วาร์ปไปยัง " .. chosenPoint, "map-pin", 2) end
                                end, },
                        { Icon = "trash-2", Name = "ลบจุด", Callback = function()
                                    if not (chosenPoint and points[chosenPoint]) then note("กรุณาเลือกจุดก่อน", "triangle-alert") return end
                                    points[chosenPoint] = nil
                                    chosenPoint = nil
                                    rebuildPointNames()
                                    savePoints()
                                    note("ลบจุดเรียบร้อยแล้ว", "check", 2)
                                end, },
                    },
                })
            end
            end)()
            build({ BH = BH, WindUI = WindUI, Tab = WarpTab, Title = "วาร์ป", WarpTo = warpTo })
        end

        -- กล้อง: ซูมออกไกลกว่าที่เกมกำหนด และปรับ FOV
        PlayerTab:AddSection({ Icon = "crosshair", Name = "กล้อง" })
        local origZoom = pl.CameraMaxZoomDistance
        local zoomSet = nil
        PlayerTab:AddSlider({
            Name = "ระยะซูมกล้องสูงสุด",
            Description = "ขยายระยะซูมออกให้มากกว่าค่าปกติของเกม",
            Min = 20, Max = 2000, Step = 10,
            Default = math.clamp(math.floor(origZoom), 20, 2000),
            Callback = function(v)
                zoomSet = tonumber(v)
                if zoomSet then pl.CameraMaxZoomDistance = zoomSet end
            end,
        })
        BH.Track(pl.CharacterAdded, function()
            task.wait(1)
            if zoomSet then pl.CameraMaxZoomDistance = zoomSet end
        end)

        local fovVal, fovOrig, fovConn = 90, nil, nil
        local function setFov(on)
            if fovConn then fovConn:Disconnect() fovConn = nil end
            local cam = workspace.CurrentCamera
            if on then
                fovOrig = fovOrig or (cam and cam.FieldOfView) or 70
                fovConn = BH.Track(RunService.RenderStepped, function()
                    local c = workspace.CurrentCamera
                    if c and c.FieldOfView ~= fovVal then c.FieldOfView = fovVal end
                end)
            else
                if cam and fovOrig then cam.FieldOfView = fovOrig end
                fovOrig = nil
            end
        end
        PlayerTab:AddToggle({
            Icon = "eye",
            Name = "ปรับมุมมอง (FOV)",
            Description = "ตรึงมุมมองตามค่าที่กำหนด เมื่อปิดจะคืนค่าเดิม",
            Default = false,
            Callback = setFov,
        })
        PlayerTab:AddSlider({
            Name = "ค่ามุมมอง (FOV)", Min = 30, Max = 120, Default = 90, Step = 1,
            Callback = function(v) fovVal = tonumber(v) or 90 end,
        })

        BH.OnClose(function()
            setFov(false)
            setClickWarp(false)
            if zoomSet then pcall(function() pl.CameraMaxZoomDistance = origZoom end) end
        end)
    end

    PrankTab:AddSection({ Icon = "wind", Name = "การเหวี่ยง" })

    PrankTab:AddToggle({
      Icon = "door-open",
      Name = "เหวี่ยงประตูด้วยการคลิก",
      Description = "เมื่อเปิด ให้คลิกที่ผู้เล่นเป้าหมาย",
      Default = false,
      Callback = function(enabled)

    if getgenv().BH_DoorCleanup then
        pcall(getgenv().BH_DoorCleanup)
        getgenv().BH_DoorCleanup = nil
    end
    if not enabled then return end

    local Players = game:GetService("Players")
    local Workspace = game:GetService("Workspace")
    local UserInputService = game:GetService("UserInputService")

    local LocalPlayer = Players.LocalPlayer
    local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local HRP = Character:WaitForChild("HumanoidRootPart")

    if getgenv().BH_DoorCleanup then
        pcall(getgenv().BH_DoorCleanup)
        getgenv().BH_DoorCleanup = nil
    end
    local doorConns = {}
    local doorActive = true

    -- ทำให้เครื่องเราคุมฟิสิกส์ของแมพทั้งหมดได้ทันที ไม่ต้องรอบินเข้าใกล้ถึงจะดึงติด
    -- (ปกติ Roblox จะให้ฝั่งไหนคุมฟิสิกส์ชิ้นส่วนตามระยะใกล้ผู้เล่น ถ้าชิ้นส่วนอยู่ไกลเกินไป
    --  แรงดึงที่สั่งจากเครื่องเราจะไม่มีผลจนกว่าจะเข้าใกล้พอ)
    pcall(function()
        sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge)
    end)
    pcall(function()
        if Workspace.StreamingEnabled then
            Workspace.StreamingMinRadius = 1e8
            Workspace.StreamingTargetRadius = 1e8
        end
    end)

    local BlackHole = Instance.new("Part")
    BlackHole.Size = Vector3.new(100000, 100000, 100000)
    BlackHole.Transparency = 1
    BlackHole.Anchored = true
    BlackHole.CanCollide = false
    BlackHole.Name = "BlackHoleTarget"
    BlackHole.Parent = Workspace
    BH.Make(BlackHole)

    local baseAttachment = Instance.new("Attachment")
    baseAttachment.Name = "Luscaa_BlackHoleAttachment"
    baseAttachment.Parent = BlackHole

    table.insert(doorConns, BH.Track(RunService.Heartbeat, function()
        local ch = LocalPlayer.Character
        local r = ch and ch:FindFirstChild("HumanoidRootPart")
        if r then
            HRP = r
            BlackHole.CFrame = r.CFrame
        end
    end))

    local ControlledDoors = {}

    local function SetupPart(part)
        if not part:IsA("BasePart") or part.Anchored or not string.find(part.Name, "Door") then return end
        if part:FindFirstChild("Luscaa_Attached") then return end

        part.CanCollide = false

        for _, obj in ipairs(part:GetChildren()) do
            if obj:IsA("AlignPosition") or obj:IsA("Torque") or obj:IsA("Attachment") then
                obj:Destroy()
            end
        end

        local marker = Instance.new("BoolValue", part)
        marker.Name = "Luscaa_Attached"

        local a1 = Instance.new("Attachment", part)

        local align = Instance.new("AlignPosition", part)
        align.Attachment0 = a1
        align.Attachment1 = baseAttachment
        align.MaxForce = 1e20
        align.MaxVelocity = math.huge
        align.Responsiveness = 99999

        local torque = Instance.new("Torque", part)
        torque.Attachment0 = a1
        torque.RelativeTo = Enum.ActuatorRelativeTo.World
        torque.Torque = Vector3.new(
            math.random(-10e5, 10e5) * 10000,
            math.random(-10e5, 10e5) * 10000,
            math.random(-10e5, 10e5) * 10000
        )

        -- ขอให้เครื่องเราเป็นเจ้าของฟิสิกส์ของประตูบานนี้ทันที แทนที่จะรอให้เข้าใกล้
        pcall(function() part:SetNetworkOwner(LocalPlayer) end)

        table.insert(ControlledDoors, {Part = part, Align = align, Extras = {a1, torque, marker}})
    end

    table.insert(doorConns, BH.Track(Workspace.DescendantAdded, function(obj)
        if obj:IsA("BasePart") and string.find(obj.Name, "Door") then
            SetupPart(obj)
        end
    end))

    task.spawn(function()
        __bhChunked(Workspace:GetDescendants(), function(obj)
            if obj:IsA("BasePart") and string.find(obj.Name, "Door") then
                SetupPart(obj)
            end
        end, 200, function() return not doorActive end)
    end)

    -- คอยยึดสิทธิ์คุมฟิสิกส์ของประตูซ้ำเรื่อยๆ กันหลุดกลับไปเป็นของเซิร์ฟเวอร์/คนอื่น
    -- (สาเหตุหลักที่เคย "หลุดหาย ต้องบินไปเอาใหม่")
    task.spawn(function()
        while doorActive do
            for _, data in ipairs(ControlledDoors) do
                if data.Part and data.Part.Parent then
                    pcall(function() data.Part:SetNetworkOwner(LocalPlayer) end)
                end
            end
            task.wait(1)
        end
    end)

    local function FlingPlayer(player)
        local char = player.Character
        if not char then return end
        local targetHRP = char:FindFirstChild("HumanoidRootPart")
        if not targetHRP then return end

        local targetAttachment = targetHRP:FindFirstChild("SHNMAX_TargetAttachment")
        if not targetAttachment then
            targetAttachment = Instance.new("Attachment", targetHRP)
            targetAttachment.Name = "SHNMAX_TargetAttachment"
        end

        for _, data in ipairs(ControlledDoors) do
            if data.Align then
                data.Align.Attachment1 = targetAttachment
            end
        end

        local start = tick()
        local flingDetected = false

        while tick() - start < 5 and doorActive and targetHRP.Parent do
            if targetHRP.Velocity.Magnitude >= 20 then
                flingDetected = true
                break
            end
            RunService.Heartbeat:Wait()
        end

        for _, data in ipairs(ControlledDoors) do
            if data.Align then
                data.Align.Attachment1 = baseAttachment
            end
        end
    end

    local flinging = false

    local function pickPlayerAt(x, y, useViewport)
        local camera = Workspace.CurrentCamera
        if not camera then return nil end

        local ignore = { BlackHole }
        if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
        for _, data in ipairs(ControlledDoors) do
            if data.Part then table.insert(ignore, data.Part) end
        end

        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = ignore

        local unitRay = useViewport and camera:ViewportPointToRay(x, y) or camera:ScreenPointToRay(x, y)
        local result = Workspace:Raycast(unitRay.Origin, unitRay.Direction * 2000, params)
        if not (result and result.Instance) then return nil end

        local model = result.Instance:FindFirstAncestorOfClass("Model")
        local player = model and Players:GetPlayerFromCharacter(model)
        if player and player ~= LocalPlayer then return player end
        return nil
    end

    local function onPick(player)
        if not player or flinging or not doorActive then return end
        flinging = true
        pcall(FlingPlayer, player)
        flinging = false
    end

    table.insert(doorConns, BH.Track(UserInputService.InputBegan, function(input, processed)
        if processed or not doorActive then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local m = UserInputService:GetMouseLocation()
            onPick(pickPlayerAt(m.X, m.Y, true))
        end
    end))

    table.insert(doorConns, BH.Track(UserInputService.TouchTap, function(touchPositions, processed)
        if processed or not doorActive then return end
        local pos = touchPositions[1]
        if pos then onPick(pickPlayerAt(pos.X, pos.Y, false)) end
    end))

    getgenv().BH_DoorFling = onPick
    getgenv().BH_DoorCleanup = function()
        doorActive = false
        getgenv().BH_DoorFling = nil
        for _, c in ipairs(doorConns) do
            pcall(function() c:Disconnect() end)
        end
        for _, data in ipairs(ControlledDoors) do
            if data.Align then pcall(function() data.Align:Destroy() end) end
            for _, e in ipairs(data.Extras or {}) do
                pcall(function() e:Destroy() end)
            end
        end
        pcall(function() BlackHole:Destroy() end)
        pcall(function() baseAttachment:Destroy() end)
    end
      end
    })


    -- ===== เหวี่ยงผู้เล่นที่เลือก / ตามติดผู้เล่น =====
    do
        local function note(text, icon, dur)
            pcall(function()
                WindUI:Notify({ Title = "แกล้งผู้เล่น", Content = tostring(text), Duration = dur or 3, Icon = icon or "smile" })
            end)
        end
        local function getHRP()
            local c = pl.Character
            return c and c:FindFirstChild("HumanoidRootPart")
        end
        local function getHum()
            local c = pl.Character
            return c and c:FindFirstChildOfClass("Humanoid")
        end

        PrankTab:AddSection({ Icon = "crosshair", Name = "เลือกเป้าหมาย" })
        local pick = newTargetPicker(PrankTab, "ผู้เล่นเป้าหมาย", "เลือกผู้เล่น")

        PrankTab:AddButton({
            Icon = "wind",
            Name = "เหวี่ยงผู้เล่นที่เลือก",
            Description = "ใช้ระบบเดียวกับการเหวี่ยงประตู โปรดเปิดสวิตช์ “เหวี่ยงประตูด้วยการคลิก” ก่อน",
            Primary = true,
            Callback = function()
                local plr = pick.get()
                if not plr then
                    note("กรุณาเลือกผู้เล่นก่อน", "triangle-alert")
                    return
                end
                local fn = getgenv().BH_DoorFling
                if type(fn) ~= "function" then
                    note("โปรดเปิดสวิตช์ “เหวี่ยงประตูด้วยการคลิก” ด้านบนก่อน แล้วกดอีกครั้ง", "triangle-alert", 4)
                    return
                end
                task.spawn(fn, plr)
            end,
        })

        local prankSpec = nil
        prankSpec = PrankTab:AddToggle({
            Icon = "eye",
            Name = "ดูมุมมองผู้เล่น",
            Description = "แสดงมุมกล้องของเป้าหมาย เพื่อตรวจสอบผลโดยไม่ต้องสลับแท็บ",
            Default = false,
            Callback = function(on)
                if on then
                    if not pick.get() then
                        note("กรุณาเลือกผู้เล่นก่อน", "triangle-alert")
                        if prankSpec then pcall(function() prankSpec:Set(false) end) end
                        return
                    end
                    Spec.start("prank", pick.get, function()
                        if prankSpec then pcall(function() prankSpec:Set(false) end) end
                    end)
                elseif Spec.owner == "prank" then
                    Spec.stop()
                end
            end,
        })

        -- ตามติดผู้เล่น: แบบเดิน (เดินตามปกติ) หรือแบบวาร์ป (ติดตัวทุกเฟรม)
        local followMode, followConn, followDist = nil, nil, 6
        local walkToggle, warpToggle = nil, nil
        local function stopFollow()
            if followConn then followConn:Disconnect() followConn = nil end
            followMode = nil
        end
        local function startFollow(mode)
            if followConn then followConn:Disconnect() followConn = nil end
            followMode = mode
            local acc = 0
            followConn = BH.Track(RunService.Heartbeat, function(dt)
                local plr = pick.get()
                local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                local hrp, hum = getHRP(), getHum()
                if not (root and hrp and hum) then return end
                if mode == "warp" then
                    BH.SelfTp = os.clock()
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.CFrame = root.CFrame * CFrame.new(0, 0, followDist)
                else
                    acc = acc + dt
                    if acc < 0.12 then return end
                    acc = 0
                    local d = root.Position - hrp.Position
                    local flat = Vector3.new(d.X, 0, d.Z)
                    if d.Magnitude > 150 then
                        BH.SelfTp = os.clock()
                        hrp.CFrame = root.CFrame * CFrame.new(0, 0, followDist)
                    elseif flat.Magnitude > followDist + 1 then
                        hum:MoveTo(root.Position - flat.Unit * followDist)
                        if d.Y > 4 then hum.Jump = true end
                    end
                end
            end)
        end

        PrankTab:AddSection({ Icon = "users", Name = "ตามติดผู้เล่น" })
        PrankTab:AddSlider({
            Name = "ระยะห่างจากเป้าหมาย", Min = 2, Max = 30, Default = 6, Step = 1,
            Callback = function(v) followDist = tonumber(v) or 6 end,
        })
        walkToggle = PrankTab:AddToggle({
            Icon = "users",
            Name = "เดินตามผู้เล่น",
            Description = "เดินตามเป้าหมายตามปกติ หากอยู่ไกลมากจะวาร์ปเข้าไปหา",
            Default = false,
            Callback = function(on)
                if on then
                    if not pick.get() then
                        note("กรุณาเลือกผู้เล่นก่อน", "triangle-alert")
                        if walkToggle then pcall(function() walkToggle:Set(false) end) end
                        return
                    end
                    startFollow("walk")
                    if warpToggle then pcall(function() warpToggle:Set(false) end) end
                elseif followMode == "walk" then
                    stopFollow()
                end
            end,
        })
        warpToggle = PrankTab:AddToggle({
            Icon = "navigation",
            Name = "วาร์ปตามผู้เล่น",
            Description = "วาร์ปไปอยู่ด้านหลังเป้าหมายอย่างต่อเนื่อง",
            Default = false,
            Callback = function(on)
                if on then
                    if not pick.get() then
                        note("กรุณาเลือกผู้เล่นก่อน", "triangle-alert")
                        if warpToggle then pcall(function() warpToggle:Set(false) end) end
                        return
                    end
                    startFollow("warp")
                    if walkToggle then pcall(function() walkToggle:Set(false) end) end
                elseif followMode == "warp" then
                    stopFollow()
                end
            end,
        })

        BH.OnClose(stopFollow)
    end

    -- ===== คัดลอกชุด (ย้ายมาจากแท็บ "คัดลอกชุด" เดิม) =====
    do
    local AvatarTab = PlayerTab

    AvatarTab:AddSection({ Icon = "user-plus", Name = "คัดลอกชุด" })

    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Remotes = ReplicatedStorage:WaitForChild("Remotes", 5)

    local Target = nil

    -- เลือกผู้เล่นแบบโปรไฟล์: รูปโปรไฟล์ + ชื่อที่แสดง + @ชื่อผู้ใช้ + ไอดีบัญชี (ค้นหาได้จากทุกช่อง)
    local function GetPlayerList()
        local list = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= Players.LocalPlayer then
                table.insert(list, player)
            end
        end
        table.sort(list, function(x, y)
            return string.lower(x.DisplayName) < string.lower(y.DisplayName)
        end)
        return list
    end

    local function BuildPlayerCards()
        local cards = {}
        for _, player in ipairs(GetPlayerList()) do
            cards[#cards + 1] = {
                id = player.Name,
                title = player.DisplayName,
                sub = "@" .. player.Name .. " · " .. tostring(player.UserId),
                image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150",
            }
        end
        return cards
    end

    local function GetPlayerNames()
        local names = {}
        for _, player in ipairs(GetPlayerList()) do
            table.insert(names, player.Name)
        end
        return names
    end

    local PlayerPicker = AvatarTab:AddSongPicker({
        Name = "ผู้เล่นต้นแบบ",
        Options = BuildPlayerCards(),
        Placeholder = "เลือกผู้เล่นต้นแบบ",
        PlaceholderSub = "แตะเพื่อดูโปรไฟล์ผู้เล่นในเซิร์ฟเวอร์",
        MaxVisible = 5,
        Glyph = "user",
        Round = true,
        Callback = function(id)
            Target = id and tostring(id) or nil
        end
    })

    -- UI เวอร์ชันเก่าที่ไม่รองรับการ์ดโปรไฟล์: ใช้ Dropdown รายชื่อเหมือนเดิม
    local Dropdown = nil
    if not PlayerPicker then
        Dropdown = AvatarTab:AddDropdown({
            Icon = "smile",
            Name = "ผู้เล่นต้นแบบ",
            Options = GetPlayerNames(),
            Default = Target,
            AllowNone = true,
            Callback = function(Value)
                Target = Value
            end
        })
    end

    local pickerSig, pickerPending = nil, false
    local function UpdateDropdown()
        if pickerPending then return end
        pickerPending = true
        task.delay(1.5, function()
            pickerPending = false
            local names = GetPlayerNames()
            local sig = table.concat(names, "\n")
            if sig == pickerSig then return end
            pickerSig = sig
            if PlayerPicker then
                pcall(function() PlayerPicker:Refresh(BuildPlayerCards()) end)
                -- ผู้เล่นที่เลือกไว้ออกจากเซิร์ฟเวอร์แล้ว: ล้างตัวเลือก
                if Target and not Players:FindFirstChild(Target) then
                    Target = nil
                    pcall(function() PlayerPicker:Clear() end)
                end
            elseif Dropdown then
                pcall(function() Dropdown:Refresh(names) end)
            end
        end)
    end

    BH.Track(Players.PlayerAdded, UpdateDropdown)
    BH.Track(Players.PlayerRemoving, UpdateDropdown)

    local function refreshPlayerList()
        pickerSig = nil
        pickerPending = false
        UpdateDropdown()
    end

    -- คัดลอกชุดแบบตรวจซ้ำจนตรง: ระบบ Wear ของเกมสลับ ใส่/ถอด ถ้ายิงซ้ำชิ้นเดิม
    -- เลยไม่ยิงสุ่มสี่สุ่มห้า แต่เทียบชุดปัจจุบันกับชุดต้นแบบ แล้วยิงเฉพาะชิ้นที่ยังไม่ตรง
    -- วนตรวจใหม่ทุกรอบจนไม่มีอะไรต่างอีก (สูงสุด 6 รอบ)
    local copying = false
    local BODY_PARTS = { "Torso", "RightArm", "LeftArm", "RightLeg", "LeftLeg", "Head" }
    local SINGLE_SLOTS = { "Shirt", "Pants", "Face", "IdleAnimation" }

    local function outfitNote(text, icon, dur)
        pcall(function()
            WindUI:Notify({ Title = "คัดลอกชุด", Content = tostring(text), Duration = dur or 3, Icon = icon or "user-plus" })
        end)
    end

    local function myHumanoid()
        local c = Players.LocalPlayer.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end

    local function myDescription()
        local h = myHumanoid()
        if not h then return nil end
        local ok, d = pcall(function() return h:GetAppliedDescription() end)
        return ok and d or nil
    end

    -- รอให้ตัวละครพร้อมหลังเปลี่ยนร่าง (ตัวละครอาจถูกสร้างใหม่)
    local function waitMyDescription(sec)
        local t0 = os.clock()
        local d = myDescription()
        while not d and os.clock() - t0 < (sec or 6) do
            task.wait(0.2)
            d = myDescription()
        end
        return d
    end

    local function accessorySet(desc)
        local set = {}
        local ok, list = pcall(function() return desc:GetAccessories(true) end)
        if ok then
            for _, a in ipairs(list) do
                local id = tonumber(a.AssetId)
                if id and id ~= 0 then set[id] = true end
            end
        end
        return set
    end

    local function wearItem(id)
        pcall(function() Remotes.Wear:InvokeServer(id) end)
        task.wait(0.4)
    end

    -- ถ่ายภาพชุดต้นแบบไว้ก่อน เพื่อให้ทุกรอบเทียบกับของชุดเดียวกัน แม้ต้นแบบเปลี่ยนชุดหรือออกเกมกลางทาง
    local function snapshotTarget(TPlayer)
        local THum = TPlayer.Character and TPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not THum then return nil end
        local okD, PDesc = pcall(function() return THum:GetAppliedDescription() end)
        if not okD or not PDesc then return nil end
        local snap = { Desc = PDesc, Accessories = accessorySet(PDesc), Body = {}, Slots = {} }
        for _, k in ipairs(BODY_PARTS) do snap.Body[k] = PDesc[k] end
        for _, k in ipairs(SINGLE_SLOTS) do snap.Slots[k] = tonumber(PDesc[k]) or 0 end
        local bc = TPlayer.Character:FindFirstChild("Body Colors")
        snap.HeadColor = bc and bc.HeadColor or nil
        local Bag = TPlayer:FindFirstChild("PlayersBag")
        if Bag then
            local function val(name)
                local v = Bag:FindFirstChild(name)
                return v and v.Value or nil
            end
            snap.RP = { Name = val("RPName"), Bio = val("RPBio"), NameColor = val("RPNameColor"), BioColor = val("RPBioColor") }
        end
        return snap
    end

    -- ทำ 1 รอบ: คืนจำนวนสิ่งที่ต้องแก้ (0 = ตรงทุกอย่างแล้ว) และรายการที่ยังต่าง
    local function reconcileOnce(snap)
        local changes, diffs = 0, {}
        local D = waitMyDescription(6)
        if not D then return -1, { "ตัวละครของคุณ" } end

        -- 1) รูปร่าง (ทำก่อน เพราะอาจรีเซ็ตตัวละคร)
        local bodyDiff = false
        for _, k in ipairs(BODY_PARTS) do
            if D[k] ~= snap.Body[k] then bodyDiff = true end
        end
        if bodyDiff then
            changes = changes + 1
            diffs[#diffs + 1] = "รูปร่าง"
            pcall(function()
                Remotes.ChangeCharacterBody:InvokeServer({
                    snap.Body.Torso, snap.Body.RightArm, snap.Body.LeftArm,
                    snap.Body.RightLeg, snap.Body.LeftLeg, snap.Body.Head,
                })
            end)
            task.wait(1.0)
            D = waitMyDescription(6)
            if not D then return changes, diffs end
        end

        -- 2) ช่องเดี่ยว: เสื้อ กางเกง หน้า ท่ายืน
        for _, slot in ipairs(SINGLE_SLOTS) do
            local want = snap.Slots[slot]
            local cur = tonumber(D[slot]) or 0
            if cur ~= want then
                changes = changes + 1
                diffs[#diffs + 1] = slot
                if want ~= 0 then
                    wearItem(want)
                else
                    wearItem(cur) -- ต้นแบบไม่มีชิ้นนี้ ถอดของเราออก
                end
                D = waitMyDescription(6) or D
            end
        end

        -- 3) ของตกแต่ง: ถอดชิ้นที่เกิน ใส่ชิ้นที่ขาด
        local cur = accessorySet(D)
        for id in pairs(cur) do
            if not snap.Accessories[id] then
                changes = changes + 1
                diffs[#diffs + 1] = "ถอด " .. tostring(id)
                wearItem(id)
            end
        end
        for id in pairs(snap.Accessories) do
            if not cur[id] then
                changes = changes + 1
                diffs[#diffs + 1] = "ใส่ " .. tostring(id)
                wearItem(id)
            end
        end

        -- 4) สีผิว
        local myBC = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("Body Colors")
        if snap.HeadColor and myBC and myBC.HeadColor ~= snap.HeadColor then
            changes = changes + 1
            diffs[#diffs + 1] = "สีผิว"
            pcall(function() Remotes.ChangeBodyColor:FireServer(tostring(snap.HeadColor)) end)
            task.wait(0.4)
        end

        -- 5) ชื่อ/ไบโอ RP และสี
        local MyBag = Players.LocalPlayer:FindFirstChild("PlayersBag")
        if snap.RP and MyBag then
            local function mine(name)
                local v = MyBag:FindFirstChild(name)
                return v and v.Value or nil
            end
            local function sync(label, value, current, fire)
                if value ~= nil and value ~= "" and value ~= current then
                    changes = changes + 1
                    diffs[#diffs + 1] = label
                    pcall(fire)
                    task.wait(0.4)
                end
            end
            sync("ชื่อ RP", snap.RP.Name, mine("RPName"), function() Remotes.RPNameText:FireServer("RolePlayName", snap.RP.Name) end)
            sync("ไบโอ RP", snap.RP.Bio, mine("RPBio"), function() Remotes.RPNameText:FireServer("RolePlayBio", snap.RP.Bio) end)
            sync("สีชื่อ RP", snap.RP.NameColor, mine("RPNameColor"), function() Remotes.RPNameColor:FireServer("PickingRPNameColor", snap.RP.NameColor) end)
            sync("สีไบโอ RP", snap.RP.BioColor, mine("RPBioColor"), function() Remotes.RPNameColor:FireServer("PickingRPBioColor", snap.RP.BioColor) end)
        end

        return changes, diffs
    end

    local function copyOutfit()
        if copying then
            outfitNote("กำลังคัดลอกอยู่ กรุณารอสักครู่", "hourglass", 2)
            return
        end
        if not Target then
            outfitNote("กรุณาเลือกผู้เล่นต้นแบบก่อน", "triangle-alert", 3)
            return
        end
        local TPlayer = Players:FindFirstChild(Target)
        if not (TPlayer and TPlayer.Character) then
            outfitNote("ไม่พบตัวละครของผู้เล่นต้นแบบ", "triangle-alert", 3)
            return
        end
        local snap = snapshotTarget(TPlayer)
        if not snap then
            outfitNote("อ่านชุดของผู้เล่นต้นแบบไม่ได้", "triangle-alert", 3)
            return
        end

        copying = true
        outfitNote("เริ่มคัดลอก ใช้เวลาประมาณหลายสิบวินาที โปรดอย่ากดซ้ำ", "user-plus", 3)
        task.spawn(function()
            local MAX_PASS = 6
            local okAll, lastDiffs, passes = false, {}, 0
            for i = 1, MAX_PASS do
                passes = i
                local ok, changes, diffs = pcall(reconcileOnce, snap)
                if not ok then
                    warn("[คัดลอกชุด] error:", changes)
                    lastDiffs = { "เกิดข้อผิดพลาด" }
                    break
                end
                lastDiffs = diffs
                if changes == 0 then
                    okAll = true
                    break
                end
                task.wait(0.6)
            end
            copying = false
            if okAll then
                outfitNote("คัดลอกครบตรงกับต้นแบบแล้ว (ตรวจ " .. tostring(passes) .. " รอบ)", "check", 4)
            else
                outfitNote("ยังไม่ตรงบางส่วน: " .. table.concat(lastDiffs, ", ") .. "\nกดคัดลอกอีกครั้งเพื่อลองใหม่", "triangle-alert", 6)
            end
        end)
    end

    AvatarTab:AddButtonRow({
        Description = "ตรวจซ้ำจนตรงกับต้นแบบ ใช้เวลาประมาณหลายสิบวินาที โปรดอย่ากดซ้ำ",
        Buttons = {
            { Icon = "refresh", Name = "รีเฟรชรายชื่อ", Callback = refreshPlayerList },
            { Icon = "user-plus", Name = "คัดลอกชุด", Primary = true, Callback = copyOutfit },
        },
    })
    end

    addComingSoon(PrankTab, "เร็วๆ นี้ • แกล้ง", {
        { "ดึงผู้เล่นมาหา", "ดึงเป้าหมายมาอยู่ใกล้ตัว" },
        { "ส่งเป้าหมายขึ้นฟ้า", "เหวี่ยงขึ้นสูงสุดขอบแมพ" },
        { "ปั่นป่วนยานพาหนะ", "ทำรถผู้เล่นอื่นหมุนติ้ว" },
        { "รัวอีโมทหมู่", "เล่นท่าทางพร้อมกันทั้งเซิร์ฟ" },
        { "หมุนเป้าหมาย", "หมุนผู้เล่นอื่นแบบรัวๆ" },
        { "สับสนกล้อง", "ทำให้มุมกล้องเป้าหมายสั่น" },
    })
    end)

    table.insert(__rvxTabQueue, function()
    local ProtectTab = RVXWindow:MakeTab("Protect")
    BH.TabRefs.Protect = ProtectTab

    local SEATED = Enum.HumanoidStateType.Seated
    local antiSit = false
    local hbConn, sitConn

    local function getHum()
        local char = pl.Character
        return char and char:FindFirstChildOfClass("Humanoid")
    end

    -- ปิดสถานะนั่งตั้งแต่ต้น แล้วคอยกันไม่ให้ถูกเปิดกลับ (ไม่ให้เข้าสถานะนั่งเลย)
    local function lock(hum)
        if not hum then return end
        if hum:GetStateEnabled(SEATED) then
            hum:SetStateEnabled(SEATED, false)
        end
        if hum.Sit then hum.Sit = false end
    end

    local function hook()
        if sitConn then sitConn:Disconnect() sitConn = nil end
        local hum = getHum()
        if not hum then return end
        lock(hum)
        sitConn = hum:GetPropertyChangedSignal("Sit"):Connect(function()
            if antiSit and hum.Sit then hum.Sit = false end
        end)
    end

    local function setAntiSit(on)
        antiSit = on
        if hbConn then hbConn:Disconnect() hbConn = nil end
        if on then
            hook()
            hbConn = BH.Track(RunService.Heartbeat, function()
                lock(getHum())
            end)
        else
            if sitConn then sitConn:Disconnect() sitConn = nil end
            local hum = getHum()
            if hum then pcall(function() hum:SetStateEnabled(SEATED, true) end) end
        end
    end

    BH.Track(pl.CharacterAdded, function()
        if antiSit then
            task.wait(0.5)
            hook()
        end
    end)
    BH.OnClose(function() setAntiSit(false) end)

    ProtectTab:AddSection({ Icon = "shield-check", Name = "ที่นั่ง" })
    ProtectTab:AddToggle({
        Icon = "ban",
        Name = "ป้องกันการนั่ง",
        Description = "ป้องกันไม่ให้ตัวละครนั่งได้ (ไม่ใช่การนั่งแล้วลุกขึ้น)",
        Default = false,
        Callback = function(enabled)
            setAntiSit(enabled)
        end
    })

    -- ===== ป้องกันตัวเอง: กันถูกเหวี่ยง / กันถูกวาร์ป-ลาก / กันตกแมพ / กันนั่งรถคนอื่น / ตัดเสียงเพลงคนอื่น =====
    do
        local function getHRP()
            local c = pl.Character
            return c and c:FindFirstChild("HumanoidRootPart")
        end
        local lastWarn = {}
        local function warnOnce(key, text)
            if os.clock() - (lastWarn[key] or 0) < 4 then return end
            lastWarn[key] = os.clock()
            pcall(function()
                WindUI:Notify({ Title = "การป้องกัน", Content = tostring(text), Duration = 2, Icon = "shield-check" })
            end)
        end

        -- หาเจ้าของของสิ่งของ (รถ ตัวละคร ลำโพง) จากแอตทริบิวต์/ค่าที่เกมใส่ไว้ หรือจากชื่อโมเดลที่ขึ้นต้นด้วยชื่อผู้เล่น
        local OWNER_KEYS = { "Owner", "OwnerName", "Player", "PlayerName", "Creator" }
        local function ownerOf(inst)
            local players = __RVXPlayers:GetPlayers()
            local node = inst
            while node and node ~= workspace do
                for _, key in ipairs(OWNER_KEYS) do
                    local v = node:GetAttribute(key)
                    if type(v) == "string" and v ~= "" then
                        for _, plr in ipairs(players) do
                            if plr.Name:lower() == v:lower() or plr.DisplayName:lower() == v:lower() then return plr end
                        end
                    end
                    local child = node:FindFirstChild(key)
                    if child and child:IsA("ObjectValue") and child.Value and child.Value:IsA("Player") then
                        return child.Value
                    elseif child and child:IsA("StringValue") and child.Value ~= "" then
                        for _, plr in ipairs(players) do
                            if plr.Name:lower() == child.Value:lower() then return plr end
                        end
                    end
                end
                local nm = node.Name:lower()
                local best, bestLen = nil, 0
                for _, plr in ipairs(players) do
                    local pn = plr.Name:lower()
                    if #pn >= 3 and #pn > bestLen and nm:sub(1, #pn) == pn then
                        best, bestLen = plr, #pn
                    end
                end
                if best then return best end
                node = node.Parent
            end
            return nil
        end

        ProtectTab:AddSection({ Icon = "shield-check", Name = "ป้องกันการรบกวน" })

        -- กันถูกเหวี่ยง: ปิดการชนของผู้เล่นอื่นในเครื่องเรา + ตัดความเร็วที่พุ่งผิดปกติ
        local afLimit, afConn, afStep, afLastV = 100, nil, nil, nil
        local afTouched = {}
        local function setAntiFling(on)
            if afConn then afConn:Disconnect() afConn = nil end
            if afStep then afStep:Disconnect() afStep = nil end
            afLastV = nil
            if not on then
                for part in pairs(afTouched) do
                    if part.Parent then pcall(function() part.CanCollide = true end) end
                end
                afTouched = {}
                return
            end
            afStep = BH.Track(RunService.Stepped, function()
                for _, plr in ipairs(__RVXPlayers:GetPlayers()) do
                    if plr ~= pl and plr.Character then
                        for _, part in ipairs(plr.Character:GetChildren()) do
                            if part:IsA("BasePart") and part.CanCollide then
                                afTouched[part] = true
                                part.CanCollide = false
                            end
                        end
                    end
                end
            end)
            afConn = BH.Track(RunService.Heartbeat, function()
                local hrp, hum = getHRP(), getHum()
                if not (hrp and hum) then return end
                -- ข้ามตอนนั่งรถ หรือตอนใช้ระบบบินของเราเอง
                if hum.SeatPart or hrp:FindFirstChildOfClass("BodyVelocity") then
                    afLastV = nil
                    return
                end
                if hrp.AssemblyAngularVelocity.Magnitude > 40 then
                    hrp.AssemblyAngularVelocity = Vector3.zero
                end
                local v = hrp.AssemblyLinearVelocity
                local horiz = Vector3.new(v.X, 0, v.Z).Magnitude
                local cap = math.max(afLimit, hum.WalkSpeed * 1.6)
                if horiz > cap or v.Y > cap * 0.8 then
                    hrp.AssemblyLinearVelocity = afLastV or Vector3.zero
                    warnOnce("fling", "ป้องกันการถูกเหวี่ยงแล้ว")
                else
                    afLastV = v
                end
            end)
        end
        ProtectTab:AddToggle({
            Icon = "shield-check",
            Name = "ป้องกันการถูกเหวี่ยง",
            Description = "ผู้เล่นอื่นไม่สามารถชนตัวละครได้ และระบบจะตัดความเร็วที่พุ่งผิดปกติ",
            Default = false,
            Callback = setAntiFling,
        })
        ProtectTab:AddSlider({
            Name = "ความเร็วสูงสุดที่ยอมรับ", Min = 50, Max = 400, Default = 100, Step = 10,
            Callback = function(v) afLimit = tonumber(v) or 100 end,
        })

        -- กันถูกวาร์ป/ลาก: ตำแหน่งกระโดดผิดปกติในเฟรมเดียวแล้วดึงกลับ และกันไถลทั้งที่ไม่ได้เดิน
        local atConn, atLast, atChar = nil, nil, nil
        local function setAntiTeleport(on)
            if atConn then atConn:Disconnect() atConn = nil end
            atLast, atChar = nil, nil
            if not on then return end
            atConn = BH.Track(RunService.Heartbeat, function()
                local hrp, hum = getHRP(), getHum()
                if not (hrp and hum) or hum.Health <= 0 then atLast = nil return end
                local pos = hrp.Position
                if atChar ~= pl.Character then
                    atChar, atLast = pl.Character, pos
                    return
                end
                if hum.SeatPart or hrp:FindFirstChildOfClass("BodyVelocity") then
                    atLast = pos
                    return
                end
                local mine = os.clock() - (BH.SelfTp or 0) < 1.5
                if atLast and not mine then
                    if (pos - atLast).Magnitude > 30 then
                        hrp.AssemblyLinearVelocity = Vector3.zero
                        hrp.CFrame = CFrame.new(atLast) * (hrp.CFrame - hrp.CFrame.Position)
                        warnOnce("tp", "ป้องกันการถูกวาร์ป: ดึงกลับแล้ว")
                        return
                    end
                    local v = hrp.AssemblyLinearVelocity
                    if hum.MoveDirection.Magnitude < 0.1 and not hum.PlatformStand
                        and hum.FloorMaterial ~= Enum.Material.Air
                        and Vector3.new(v.X, 0, v.Z).Magnitude > 35 then
                        hrp.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
                        warnOnce("drag", "ป้องกันการถูกลากแล้ว")
                    end
                end
                atLast = hrp.Position
            end)
        end
        ProtectTab:AddToggle({
            Icon = "lock",
            Name = "ป้องกันการถูกวาร์ปหรือถูกลาก",
            Description = "ดึงกลับเมื่อตำแหน่งเปลี่ยนผิดปกติ (การวาร์ปของตนเองไม่ถูกนับ)",
            Default = false,
            Callback = setAntiTeleport,
        })

        -- กันตกแมพ: จำจุดที่เหยียบพื้นล่าสุด ถ้าดิ่งต่ำกว่าจุดนั้นมากเกินไปให้วาร์ปกลับ
        local avDepth, avConn, avSafe, avChar, avAcc = 120, nil, nil, nil, 0
        local function setAntiVoid(on)
            if avConn then avConn:Disconnect() avConn = nil end
            avSafe, avChar, avAcc = nil, nil, 0
            if not on then return end
            avConn = BH.Track(RunService.Heartbeat, function(dt)
                local hrp, hum = getHRP(), getHum()
                if not (hrp and hum) or hum.Health <= 0 then return end
                if avChar ~= pl.Character then
                    avChar, avSafe = pl.Character, nil
                end
                if hum.FloorMaterial ~= Enum.Material.Air and not hum.SeatPart and not hum.PlatformStand then
                    avAcc = avAcc + dt
                    if avAcc > 0.3 then
                        avAcc = 0
                        avSafe = hrp.CFrame
                    end
                end
                local y = hrp.Position.Y
                if (avSafe and y < avSafe.Position.Y - avDepth) or y < -250 then
                    BH.SelfTp = os.clock()
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    if avSafe then
                        hrp.CFrame = avSafe + Vector3.new(0, 3, 0)
                    else
                        local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
                        hrp.CFrame = spawn and (spawn.CFrame + Vector3.new(0, 5, 0)) or CFrame.new(0, 50, 0)
                    end
                    warnOnce("void", "ป้องกันการตกแผนที่: ดึงกลับแล้ว")
                end
            end)
        end
        ProtectTab:AddToggle({
            Icon = "navigation",
            Name = "ป้องกันการตกแผนที่",
            Description = "วาร์ปกลับอัตโนมัติเมื่อตกต่ำกว่าจุดที่ยืนล่าสุดมากเกินไป",
            Default = false,
            Callback = setAntiVoid,
        })
        ProtectTab:AddSlider({
            Name = "ความลึกที่จะดึงกลับ", Min = 40, Max = 500, Default = 120, Step = 10,
            Callback = function(v) avDepth = tonumber(v) or 120 end,
        })

        -- กันนั่งรถคนอื่น: ยืนใกล้รถของผู้เล่นอื่น (ใกล้กว่ารถคันอื่น) แล้วปิดสถานะ "นั่ง" ไปเลย
        -- นั่งไม่ติดตั้งแต่แรก ไม่ใช่นั่งแล้วลุก ส่วนรถของเราเองนั่งได้ปกติ
        local asConn, asBlocking, asAcc = nil, false, 0
        local asCache = setmetatable({}, { __mode = "k" })
        local function vehicleInfo(model)
            local now = os.clock()
            local c = asCache[model]
            if c and now - c.t < 5 then return c end
            local radius = 14
            local okS, size = pcall(function() return model:GetExtentsSize() end)
            if okS and size then radius = math.max(size.X, size.Z) / 2 + 8 end
            c = { owner = ownerOf(model), radius = radius, t = now }
            asCache[model] = c
            return c
        end
        local function releaseSeated(hum)
            if asBlocking then
                asBlocking = false
                if hum and not antiSit then
                    pcall(function() hum:SetStateEnabled(SEATED, true) end)
                end
            end
        end
        local function setAntiOthersCar(on)
            if asConn then asConn:Disconnect() asConn = nil end
            if not on then
                releaseSeated(getHum())
                return
            end
            asAcc = 0
            asConn = BH.Track(RunService.Heartbeat, function(dt)
                local hum, hrp = getHum(), getHRP()
                if not (hum and hrp) then return end

                -- ตาข่ายสำรอง: ถ้าหลุดเข้าไปนั่งรถคนอื่นได้ ให้ลุกทันที
                local seat = hum.SeatPart
                if seat and (seat:IsA("VehicleSeat") or seat:FindFirstAncestor("Vehicles")) then
                    local owner = ownerOf(seat)
                    if owner and owner ~= pl then
                        hum.Sit = false
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                        warnOnce("car", "ป้องกันการนั่งรถผู้อื่นแล้ว")
                    end
                end

                asAcc = asAcc + dt
                if asAcc < 0.05 then return end
                asAcc = 0

                -- หารถที่อยู่ใกล้ที่สุดที่เราอยู่ในระยะ ถ้าเป็นของคนอื่นให้ปิดสถานะนั่ง
                local block = false
                local folder = workspace:FindFirstChild("Vehicles")
                if folder then
                    local pos = hrp.Position
                    local bestD = math.huge
                    for _, model in ipairs(folder:GetChildren()) do
                        if model:IsA("Model") then
                            local info = vehicleInfo(model)
                            local okP, pv = pcall(function() return model:GetPivot().Position end)
                            if okP then
                                local d = (pv - pos).Magnitude - info.radius
                                if d < 0 and d < bestD then
                                    bestD = d
                                    block = info.owner ~= nil and info.owner ~= pl
                                end
                            end
                        end
                    end
                end

                if block then
                    asBlocking = true
                    if hum:GetStateEnabled(SEATED) then
                        hum:SetStateEnabled(SEATED, false)
                    end
                    if hum.Sit then
                        hum.Sit = false
                        warnOnce("car", "ป้องกันการนั่งรถผู้อื่นแล้ว")
                    end
                else
                    releaseSeated(hum)
                end
            end)
        end
        ProtectTab:AddToggle({
            Icon = "car",
            Name = "ป้องกันการนั่งรถผู้อื่น",
            Description = "ป้องกันไม่ให้นั่งรถของผู้เล่นอื่นเมื่ออยู่ใกล้ (รถของตนเองนั่งได้ตามปกติ)",
            Default = false,
            Callback = setAntiOthersCar,
        })

        -- ตัดเสียงเพลงคนอื่นเฉพาะในเครื่องเรา: ปรับเสียงของลำโพง/รถ/ตัวละครของผู้เล่นอื่นเป็น 0
        local muteOn, muteAdd = false, nil
        local muted = {}
        local function considerSound(snd)
            if muted[snd] or not snd:IsA("Sound") then return end
            local owner = ownerOf(snd)
            if owner and owner ~= pl then
                local rec = { vol = snd.Volume }
                muted[snd] = rec
                snd.Volume = 0
                rec.conn = snd:GetPropertyChangedSignal("Volume"):Connect(function()
                    if muteOn and snd.Volume ~= 0 then
                        rec.vol = snd.Volume
                        snd.Volume = 0
                    end
                end)
            end
        end
        local function setMuteOthers(on)
            muteOn = on
            if muteAdd then muteAdd:Disconnect() muteAdd = nil end
            if on then
                muteAdd = BH.Track(workspace.DescendantAdded, function(inst)
                    if inst:IsA("Sound") then task.defer(considerSound, inst) end
                end)
                task.spawn(function()
                    local n = 0
                    for _, inst in ipairs(workspace:GetDescendants()) do
                        if not muteOn then return end
                        if inst:IsA("Sound") then pcall(considerSound, inst) end
                        n = n + 1
                        if n % 300 == 0 then task.wait() end
                    end
                end)
            else
                for snd, rec in pairs(muted) do
                    if rec.conn then rec.conn:Disconnect() end
                    if snd.Parent then pcall(function() snd.Volume = rec.vol end) end
                end
                muted = {}
            end
        end
        ProtectTab:AddSection({ Icon = "music", Name = "เสียง" })
        ProtectTab:AddToggle({
            Icon = "music",
            Name = "ปิดเสียงเพลงของผู้อื่น",
            Description = "ไม่ได้ยินเพลงของผู้เล่นอื่น (เฉพาะในเครื่องของตน) เพลงของตนเองยังคงดังตามปกติ",
            Default = false,
            Callback = setMuteOthers,
        })

        BH.OnClose(function()
            setAntiFling(false) setAntiTeleport(false) setAntiVoid(false)
            setAntiOthersCar(false) setMuteOthers(false)
        end)
    end
    end)

    -- ===== แท็บเครื่องมือ: ที่สำหรับสคริปต์โหลดภายนอกของผู้ใช้เอง =====
    table.insert(__rvxTabQueue, function()
        local ToolsTab = RVXWindow:MakeTab("Tools")
        BH.TabRefs.Tools = ToolsTab

        local function toolsNotify(text, icon, dur)
            pcall(function()
                WindUI:Notify({ Title = "เครื่องมือ", Content = tostring(text), Duration = dur or 3, Icon = icon or "wrench" })
            end)
        end

        -- ===== ใส่สคริปต์ของคุณตรงนี้ =====
        -- เพิ่มบรรทัดละ 1 สคริปต์ ระบบสร้างปุ่มให้เอง ผู้ใช้แค่กดก็รัน
        --   Name = ชื่อปุ่ม, Desc = คำอธิบายสั้นๆ (ไม่ใส่ก็ได้), Icon = ชื่อไอคอนของ UI (ไม่ใส่ก็ได้)
        --   Url  = ลิงก์สคริปต์ (โหลดแล้วรัน)  หรือ  Run = function() ... end (รันโค้ดตรงๆ)
        local SCRIPTS = {
            -- { Name = "ชื่อสคริปต์", Desc = "ทำอะไร", Icon = "zap", Url = "https://example.com/script.lua" },
            -- { Name = "ตัวอย่างรันตรง", Run = function() print("hello") end },
            {
                Name = "ท่าเต้นฟรี (Emotes)",
                Desc = "เมนูท่าเต้นและอีโมททั้งหมด (โหลดจากลิงก์ภายนอก)",
                Icon = "smile",
                Url = "https://raw.githubusercontent.com/7yd7/Hub/refs/heads/Branch/GUIS/Emotes.lua",
            },
        }

        ToolsTab:AddSection({ Icon = "wrench", Name = "สคริปต์" })

        if #SCRIPTS == 0 then
            ToolsTab:AddParagraph({
                Icon = "info",
                Title = "ยังไม่มีสคริปต์",
                Content = "เพิ่มสคริปต์ในรายการ SCRIPTS ของแท็บนี้ภายในไฟล์ brookhaven.lua",
            })
        end

        for _, item in ipairs(SCRIPTS) do
            ToolsTab:AddButton({
                Icon = item.Icon or "play",
                Name = item.Name or "สคริปต์",
                Description = item.Desc,
                Callback = function()
                    if item.Run then
                        task.spawn(function()
                            local ok, err = pcall(item.Run)
                            if not ok then
                                warn("[เครื่องมือ] " .. tostring(item.Name) .. ": " .. tostring(err))
                                toolsNotify("สคริปต์ทำงานไม่สำเร็จ", "triangle-alert", 4)
                            end
                        end)
                    elseif item.Url then
                        task.spawn(function() __bhLoad(item.Url) end)
                    end
                end
            })
        end

        do
            local build = (function()
            return function(ctx)
                local BH, WindUI, Tab = ctx.BH, ctx.WindUI, ctx.Tab

                local Players = game:GetService("Players")
                local RunService = game:GetService("RunService")
                local UIS = game:GetService("UserInputService")
                local HttpService = game:GetService("HttpService")
                local TeleportService = game:GetService("TeleportService")
                local pl = Players.LocalPlayer


                -- ===== helpers =====
                local function note(text, icon, dur)
                    pcall(function()
                        WindUI:Notify({ Title = ctx.Title or "ระบบ", Content = tostring(text), Duration = dur or 3, Icon = icon or "info" })
                    end)
                end

                local function val(v)
                    if type(v) == "table" and v.Value ~= nil then return v.Value end
                    return v
                end

                local function str(v)
                    v = val(v)
                    if type(v) == "table" then v = v.Title or v.Name or v[1] end
                    if v == nil then return nil end
                    return tostring(v)
                end

                local function getChar() return pl.Character end
                local function getHum()
                    local c = getChar()
                    return c and c:FindFirstChildOfClass("Humanoid")
                end
                local function getRoot()
                    local c = getChar()
                    return c and c:FindFirstChild("HumanoidRootPart")
                end

                local function safeParent()
                    local ok, h = pcall(function() return gethui and gethui() end)
                    if ok and h then return h end
                    return game:GetService("CoreGui")
                end

                local function track(signal, fn)
                    if BH and BH.Track then return BH.Track(signal, fn) end
                    return signal:Connect(fn)
                end

                local function otherPlayerNames()
                    local t = {}
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= pl then t[#t + 1] = p.Name end
                    end
                    table.sort(t, function(a, b) return a:lower() < b:lower() end)
                    return t
                end

                -- ======================================================
                -- 14) SERVER HOP WITH FILTERS
                -- ======================================================
                local Hop = { sort = "Asc", minP = 0, maxP = math.max(1, Players.MaxPlayers - 1), busy = false }

                local function httpGetBody(url)
                    local body
                    local ok = pcall(function() body = game:HttpGet(url) end)
                    if (not ok) or type(body) ~= "string" or body == "" then
                        local req = request or http_request or (syn and syn.request)
                        if req then
                            local ok2, res = pcall(req, { Url = url, Method = "GET" })
                            if ok2 and type(res) == "table" then body = res.Body end
                        end
                    end
                    return type(body) == "string" and body or nil
                end

                local function findServers()
                    local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
                        .. "/servers/Public?sortOrder=" .. Hop.sort .. "&limit=100&excludeFullGames=true"
                    local body = httpGetBody(url)
                    if not body then return nil, "ไม่สามารถดึงรายชื่อเซิร์ฟเวอร์ได้ (ตัวรันสคริปต์ไม่รองรับ HttpGet/request หรือถูกจำกัดการเข้าถึง)" end
                    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
                    if not ok or type(data) ~= "table" or type(data.data) ~= "table" then
                        return nil, "ข้อมูลที่ได้รับไม่ถูกต้อง (อาจถูกจำกัดอัตราการเรียก โปรดลองใหม่ภายหลัง)"
                    end
                    local out = {}
                    for _, s in ipairs(data.data) do
                        local playing = tonumber(s.playing) or 0
                        if s.id and s.id ~= game.JobId and playing >= Hop.minP and playing <= Hop.maxP then
                            out[#out + 1] = s
                        end
                    end
                    return out
                end

                Tab:AddSection({ Icon = "server", Name = "เซิร์ฟเวอร์" })
                Tab:AddDropdown({ Name = "เรียงลำดับ", Values = { "ผู้เล่นน้อยไปมาก", "ผู้เล่นมากไปน้อย" }, Default = "ผู้เล่นน้อยไปมาก",
                    Callback = function(v) Hop.sort = (str(v) == "ผู้เล่นมากไปน้อย") and "Desc" or "Asc" end })
                Tab:AddSlider({ Name = "จำนวนผู้เล่นขั้นต่ำ", Min = 0, Max = math.max(1, Players.MaxPlayers - 1), Default = 0, Step = 1,
                    Callback = function(v)
                        Hop.minP = tonumber(val(v)) or 0
                        if Hop.minP > Hop.maxP then Hop.maxP = Hop.minP end
                    end })
                Tab:AddSlider({ Name = "จำนวนผู้เล่นสูงสุด", Min = 1, Max = math.max(1, Players.MaxPlayers - 1),
                    Default = math.max(1, Players.MaxPlayers - 1), Step = 1,
                    Callback = function(v)
                        Hop.maxP = tonumber(val(v)) or Hop.maxP
                        if Hop.maxP < Hop.minP then Hop.minP = Hop.maxP end
                    end })
                Tab:AddButtonRow({
                    Desc = "ย้ายไปยังเซิร์ฟเวอร์ที่ตรงเงื่อนไข (สุ่มจากรายการ) นับจำนวนเซิร์ฟเวอร์ที่ตรงเงื่อนไข หรือรีจอยเซิร์ฟเวอร์เดิม",
                    Buttons = {
                        { Icon = "shuffle", Name = "ย้ายเซิร์ฟเวอร์", Primary = true, Callback = function()
                                    if Hop.busy then return end
                                    Hop.busy = true
                                    task.spawn(function()
                                        local list, err = findServers()
                                        if not list then Hop.busy = false note(err, "triangle-alert", 4) return end
                                        if #list == 0 then Hop.busy = false note("ไม่พบเซิร์ฟเวอร์ที่ตรงเงื่อนไข โปรดขยายช่วงจำนวนผู้เล่น", "info", 4) return end
                                        local pick = list[math.random(1, #list)]
                                        note("กำลังย้ายไปยังเซิร์ฟเวอร์ที่มีผู้เล่น " .. tostring(pick.playing) .. " คน", "shuffle", 3)
                                        local ok, e2 = pcall(function()
                                            TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, pl)
                                        end)
                                        if not ok then
                                            Hop.busy = false
                                            note("ย้ายเซิร์ฟเวอร์ไม่สำเร็จ: " .. tostring(e2), "triangle-alert", 4)
                                        else
                                            task.delay(8, function() Hop.busy = false end)
                                        end
                                    end)
                                end },
                        { Icon = "search", Name = "นับเซิร์ฟเวอร์", Callback = function()
                                    if Hop.busy then return end
                                    Hop.busy = true
                                    task.spawn(function()
                                        local list, err = findServers()
                                        Hop.busy = false
                                        if not list then note(err, "triangle-alert", 4) return end
                                        note("พบเซิร์ฟเวอร์ที่ตรงเงื่อนไข " .. #list .. " แห่ง (จาก 100 เซิร์ฟเวอร์แรก)", "server", 4)
                                    end)
                                end },
                        { Icon = "refresh", Name = "รีจอย", Callback = function()
                                    if Hop.busy then return end
                                    Hop.busy = true
                                    task.delay(10, function() Hop.busy = false end)
                                    note("กำลังเข้าเซิร์ฟเวอร์นี้อีกครั้ง...", "refresh", 4)
                                    local ok, err = pcall(function()
                                        if #Players:GetPlayers() <= 1 then
                                            TeleportService:Teleport(game.PlaceId, pl)
                                        else
                                            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, pl)
                                        end
                                    end)
                                    if not ok then
                                        Hop.busy = false
                                        note("รีจอยไม่สำเร็จ: " .. tostring(err), "triangle-alert", 4)
                                    end
                                end },
                    },
                })
            end
            end)()
            build({ BH = BH, WindUI = WindUI, Tab = ToolsTab, Title = "เซิร์ฟเวอร์" })
        end

        addComingSoon(ToolsTab, "เร็วๆ นี้ • เครื่องมือ", {
            { "สคริปต์ที่ 2", "สคริปต์เสริมที่กำลังจะมา" },
            { "ตัวรันสคริปต์เอง", "วางโค้ดของคุณแล้วรันได้เลย" },
            { "คลังสคริปต์", "รวมสคริปต์ยอดนิยมให้กดใช้ทันที" },
            { "ตั้งค่าปุ่มลัด", "กำหนดคีย์ลัดให้ทุกฟังก์ชัน" },
        })
    end)

    pcall(function()
        for _, obj in ipairs({ Window, Window and Window.UI }) do
            if obj and type(obj.Destroy) == "function" then
                local orig = obj.Destroy
                obj.Destroy = function(self, ...)
                    BH.Cleanup()
                    return orig(self, ...)
                end
            end
        end
    end)

    do
        local fullStarted = false

        local mainShown = true

        -- ปิดเอฟเฟกต์เบลอพื้นหลังที่เมนูหลักสร้างไว้ (ใช้ตอนอยู่โหมดเมนูเล็ก)
        local function clearFrost()
            pcall(function()
                local ui = Window and Window.UI
                if ui and type(ui._frostBlur) == "function" then
                    ui:_frostBlur(false)
                end
                for _, c in ipairs(game:GetService("Lighting"):GetChildren()) do
                    if c:IsA("BlurEffect") and (c.Name == "RVXFrost" or c.Name == "RVXBlur") then
                        c.Size = 0
                    end
                end
            end)
        end

        local function setMainVisible(on)
            mainShown = on
            if not on then
                clearFrost()
                -- เมนูหลักอาจเปิดเอฟเฟกต์เบลออีกครั้งหลังจังหวะเริ่มต้น: เคลียร์ซ้ำ
                for _, d in ipairs({ 0.4, 1.2, 2.5 }) do
                    task.delay(d, function()
                        if not mainShown then
                            clearFrost()
                        end
                    end)
                end
            end
            pcall(function()
                local ui = Window and Window.UI
                if ui and ui.Gui then
                    ui.Gui.Enabled = on
                    if on and ui.visible == false and type(ui.SetVisible) == "function" then
                        ui:SetVisible(true)
                    elseif on and type(ui._frostBlur) == "function" then
                        ui:_frostBlur(ui.visible ~= false)
                    end
                elseif Window then
                    if on and type(Window.Open) == "function" then
                        Window:Open()
                    elseif not on and type(Window.Close) == "function" then
                        Window:Close()
                    end
                end
            end)
        end

        local function startFullMode()
            if fullStarted then
                return
            end
            fullStarted = true
            workspace.FallenPartsDestroyHeight = -math.huge
            setMainVisible(true)

            task.spawn(function()
                for index, __buildTab in ipairs(__rvxTabQueue) do
                    if BH.Closed then break end

                    local ok, err = pcall(__buildTab)
                    if not ok then
                        warn("[Brookhaven] สร้างแท็บที่ " .. tostring(index) .. " ไม่สำเร็จ: " .. tostring(err))
                    end
                    task.wait()
                end
            end)
        end

        local function closeAll()

            pcall(function()
                if Window and type(Window.Destroy) == "function" then
                    getgenv().BH_RestoreWorkspace(); Window:Destroy()
                end
            end)
        end

        local function startMusicMode()
            setMainVisible(false)
            BHMode.BuildMini({
                onSwitchFull = startFullMode,
                onClose = function()
                    if not fullStarted then
                        closeAll()
                    end
                end,
            })
        end

        BHMode.OpenMini = function()
            if BHMode.IsOpen() then
                return
            end
            BHMode.BuildMini({ hideFull = true })
        end

        local function pick(mode)
            if mode == "music" then
                startMusicMode()
            else
                startFullMode()
            end
        end

        local preset = getgenv().BH_MODE
        if preset == "full" or preset == "music" then
            pick(preset)
        else
            setMainVisible(false)
            local okPicker, errPicker = pcall(BHMode.ShowPicker, pick, closeAll)
            if not okPicker then
                warn("[Brookhaven] แสดงหน้าเลือกโหมดไม่สำเร็จ ใช้โหมดฟังก์ชันทั้งหมดแทน: " .. tostring(errPicker))
                startFullMode()
            end
        end
    end

    return true
end

return Brookhaven