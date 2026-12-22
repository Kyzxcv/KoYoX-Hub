--[[
    RVX Hub | Lineage I (สายอาชีวะ)
    Module pattern: return table with Init(Window, WindUI)

    โมดูลนี้ใช้ UI หลักของฮับ (ไม่ใช่ UI แยก) เขียนด้วยคำสั่งแบบ WindUI
    ใช้ได้ทั้ง UI เดิม (core.lua) และ RVX UI v5 (core_rvx.lua ตัวแปลงจะแปลงคำสั่งให้เอง)
    เลือก UI ที่ uiconfig.lua ไม่ต้องแก้ไฟล์นี้
    เพิ่มแท็บ "ออโต้ฟาร์ม", "ล่ามอน", "ESP / มองทะลุ" และ "วิ่ง / เดินทะลุ" ในหมวดแมพ (Window.RVXGameSection)
    ไฟล์นี้ไม่อยู่ใน STANDALONE_MODULES ของ main.lua แล้ว
    เพิ่มใน maps.lua:  [PLACE_ID] = "games/lineage.lua", -- Lineage I
--]]

local Module = {}

-- [PATCH-CLEANUP] เอาออก: ออโต้ Mixue / งานขายยา / เควสปืน / คุ้ยขยะ / แท็บการมองเห็น (ESP + หา NPC) / แท็บสคริปต์ / วง FOV ในแท็บการต่อสู้ / แท็บการต่อสู้ทั้งหมด (กระสุนติดตาม)

-- [PATCH-CLEANUP] เอาออก: ออโต้งานกวาดขยะ (CreateCleanEngine / BuildCleanSection)
-- [PATCH-2026-10-28] แก้ไขรอบนี้:
--   1) มือถือกดเพี้ยน: RVXM.offY บวกแถบบนเสมอบนมือถือ (เดิมคืน 0 กับ ScreenGui แบบ IgnoreGuiInset ทำให้แตะลอยเหนือปุ่ม)
--      + RVXM.tapPoint แตะกลาง "ส่วนที่เห็นจริง" ของปุ่ม (ไม่แตะส่วนที่ถูกกรอบเลื่อนบัง) + RVXM.click แตะด้วยนิ้วจำลองบนมือถือ
--   2) งานขายยา: เลือกชนิดถุงที่จะซื้อได้ (ถุงใหญ่/กลาง/เล็ก) แยกจากการเลือกยา
--   3) งานก่อสร้าง: ทำไม่ได้/มินิเกมพลาด = ข้ามจุดนั้นไปจุดถัดไปทันที (ไม่ค้างรอ 90 วิ) + กัน error ทำให้ออโต้ดับ
--   4) งานขายยา: ตัดจุดทางเลี้ยวที่ไม่จำเป็น (smoothWaypoints) เดินตรงลื่นขึ้น

-- ============================================================
-- [MOBILE-FIX] ตัวช่วยมือถือ: ตรวจอุปกรณ์ + หาค่าชดเชย GuiInset ตามจริงของ ScreenGui นั้น ๆ + ขอบจอตามขนาดจริง
-- ============================================================
local RVXM = {}
do
    local UIS0 = game:GetService("UserInputService")
    local GS0 = game:GetService("GuiService")
    -- มือถือ/อีมูเลเตอร์: มีทัช และไม่ได้มีทั้งคีย์บอร์ด+เมาส์ครบ (กัน BlueStacks/LDPlayer ที่รายงานว่ามีคีย์บอร์ด)
    RVXM.IS_MOBILE = UIS0.TouchEnabled and not (UIS0.KeyboardEnabled and UIS0.MouseEnabled)
    -- ค่า Y ที่ต้องบวกให้พิกัด UI (AbsolutePosition) เป็นพิกัดจอสำหรับ VirtualInputManager
    -- ScreenGui ที่ IgnoreGuiInset=true = 0 / ไม่งั้น = ความสูงแถบบน (บนมือถือ/เครื่อง PC ต่างกัน จึงอ่านสดทุกครั้ง)
    -- [TAP-FIX] AbsolutePosition วัดจากใต้แถบบนเสมอ แม้ ScreenGui จะเป็น IgnoreGuiInset (ดั้ม SaleUI วางที่ y=-58)
    -- พิกัดจอจริงของ VirtualInputManager = AbsolutePosition + ความสูงแถบบน -> มือถือบวกเสมอ
    -- (ตั้ง RVXM.AlwaysInsetOnMobile = false ถ้าเครื่องไหนแตะเลื่อนลงไปแทน จะกลับไปใช้ค่าเดิม)
    RVXM.AlwaysInsetOnMobile = true
    RVXM.REAL_MOBILE = RVXM.IS_MOBILE

    -- [AUTO-CALIBRATE] ตัววัดตำแหน่งจอจริง: ScreenGui เต็มจอ (IgnoreGuiInset, ไม่เว้นขอบ) ที่มุมซ้ายบนของจอพอดี
    -- AbsolutePosition ของมัน = ที่ตั้งของ "ขอบบนซ้ายของจอจริง" ในระบบพิกัด UI -> ใช้แปลงพิกัด UI เป็นพิกัดจอ (VIM) ได้ตรงทุกเครื่อง/ทุกขนาดจอ/จอหมุน
    -- ไม่ต้องเดาความสูงแถบบนเอง (มือถือ/PC/อีมูเลเตอร์ต่างกัน) อ่านสดทุกครั้งที่คลิก
    local probeGui, probeFrame
    local function probeHost()
        local ok, h = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
        if ok and h then return h end
        return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end
    function RVXM.probe()
        if probeFrame and probeFrame.Parent and probeGui and probeGui.Parent then return probeFrame end
        pcall(function() if probeGui then probeGui:Destroy() end end)
        probeGui, probeFrame = nil, nil
        local ok = pcall(function()
            local g = Instance.new("ScreenGui")
            g.Name = "RVX_ScreenProbe"
            g.IgnoreGuiInset = true
            g.ResetOnSpawn = false
            g.DisplayOrder = -1000
            pcall(function() g.ScreenInsets = Enum.ScreenInsets.None end)
            local f = Instance.new("Frame")
            f.BackgroundTransparency = 1
            f.BorderSizePixel = 0
            f.Active = false
            f.Position = UDim2.fromOffset(0, 0)
            f.Size = UDim2.fromScale(1, 1)
            f.Parent = g
            g.Parent = probeHost()
            probeGui, probeFrame = g, f
            RVXM._probeGui = g
        end)
        if not ok then return nil end
        return probeFrame
    end
    -- คืน ox, oy = ค่าที่ต้อง "บวก" ให้ AbsolutePosition เพื่อเป็นพิกัดจอ / คืน nil ถ้าวัดไม่ได้
    function RVXM.calib()
        local m = RVXM._meas
        if m and os.clock() - m.t < 60 then
            local vp0 = RVXM.viewport()
            if math.abs(vp0.X - m.vx) < 1 and math.abs(vp0.Y - m.vy) < 1 then
                RVXM._calibSrc = "measure"
                return m.ox, m.oy
            end
        end
        RVXM._calibSrc = "probe"
        local f = RVXM.probe()
        if not f then return nil end
        local p = f.AbsolutePosition
        if p.Y < -0.5 then return -p.X, -p.Y end
        return nil
    end
    function RVXM.toScreen(gui, ax, ay)
        local ox, oy = RVXM.calib()
        if ox then return ax + ox, ay + oy end
        return ax, ay + RVXM.offY(gui)
    end

    function RVXM.offY(gui)
        local _, cy = RVXM.calib()
        if cy then return cy end
        local ok, i = pcall(function() return GS0:GetGuiInset() end)
        local inset = (ok and i) and i.Y or 0
        if RVXM.IS_MOBILE and RVXM.AlwaysInsetOnMobile then return inset end
        local sg = gui
        while sg and not sg:IsA("ScreenGui") do sg = sg.Parent end
        if sg and sg.IgnoreGuiInset then return 0 end
        return inset
    end
    function RVXM.viewport()
        local pf = probeFrame
        if pf and pf.Parent and pf.AbsoluteSize.X > 10 and pf.AbsoluteSize.Y > 10 then return pf.AbsoluteSize end
        local cam = workspace.CurrentCamera
        return cam and cam.ViewportSize or Vector2.new(1920, 1080)
    end
    function RVXM.hasTouchVIM(vim)
        if not vim then return false end
        local ok, f = pcall(function() return vim.SendTouchEvent end)
        return ok and f ~= nil
    end

    -- [TAP-FIX] จุดแตะ = กึ่งกลางของ "ส่วนที่มองเห็นจริง" ของ GUI (ตัดส่วนที่ถูก ScrollingFrame/ClipsDescendants บังออก)
    -- คืน x, y เป็นพิกัดจอ (รวมแถบบนแล้ว) / คืน nil ถ้าปุ่มซ่อนอยู่หรือถูกบังจนหมด (ผู้เรียกควรใช้ firesignal แทน ไม่แตะมั่ว)
    function RVXM.tapPoint(obj, fx, fy)
        if not (obj and obj.Parent) then return nil end
        if obj:IsA("GuiObject") and obj.Visible == false then return nil end
        local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
        local l, t, r, b = pos.X, pos.Y, pos.X + size.X, pos.Y + size.Y
        local p = obj.Parent
        while p and not p:IsA("LayerCollector") do
            if p:IsA("GuiObject") then
                if p.Visible == false then return nil end
                if p.ClipsDescendants or p:IsA("ScrollingFrame") then
                    local pp, ps = p.AbsolutePosition, p.AbsoluteSize
                    l, t = math.max(l, pp.X), math.max(t, pp.Y)
                    r, b = math.min(r, pp.X + ps.X), math.min(b, pp.Y + ps.Y)
                end
            end
            p = p.Parent
        end
        if r - l < 2 or b - t < 2 then return nil end
        local vp = RVXM.viewport()
        -- [FIND-BTN] เลือกจุดแตะ: ถ้าระบุสัดส่วน (fx, fy) ใช้ตามนั้น / ไม่งั้นไล่ลองจุดในปุ่มจนเจอจุดที่ "ปุ่มอยู่บนสุดจริง" (ไม่มีกรอบอื่นทับ)
        local ux, uy = (l + r) / 2, (t + b) / 2
        local hitOk = nil
        if fx and fy then
            ux, uy = l + (r - l) * fx, t + (b - t) * fy
        else
            hitOk = false
            for _, f in ipairs(RVXM.SAMPLES) do
                local px, py = l + (r - l) * f[1], t + (b - t) * f[2]
                if RVXM.hitOk(obj, px, py) then ux, uy, hitOk = px, py, true break end
            end
        end
        local sx, sy = RVXM.toScreen(obj, ux, uy)
        local x = math.clamp(sx, 1, math.max(2, vp.X - 1))
        local y = math.clamp(sy, 1, math.max(2, vp.Y - 1))
        RVXM.last = { x = x, y = y, ux = ux, uy = uy, hit = hitOk, src = RVXM._calibSrc }
        return x, y
    end

    -- แตะที่พิกัดจอ (x, y): นิ้วจำลองถ้าเป็นมือถือจริงและไม่ได้อยู่โหมดคอม / ไม่งั้นใช้เมาส์จำลอง
    function RVXM.clickAt(vim, x, y, hold)
        if not (vim and x and y) then return false end
        hold = hold or 0.04
        if RVXM.IS_MOBILE and RVXM.hasTouchVIM(vim) then
            RVXM._tapId += 1
            local id = RVXM._tapId
            pcall(function() vim:SendTouchEvent(id, 0, x, y) end)
            task.wait(hold)
            pcall(function() vim:SendTouchEvent(id, 2, x, y) end)
            return true
        end
        pcall(function()
            vim:SendMouseMoveEvent(x, y, game)
            task.wait(0.05)
            vim:SendMouseButtonEvent(x, y, 0, true, game, 1)
            task.wait(hold)
            vim:SendMouseButtonEvent(x, y, 0, false, game, 1)
        end)
        return true
    end

    -- [PC-MODE] ตอนออโต้ที่ใช้เมาส์จำลองทำงานบนมือถือ: เข้าโหมดคอม (ใช้เมาส์จำลองแทนนิ้ว) + ปิด/ล็อคปุ่มทัชของ Roblox (จอยเดิน/ปุ่มกระโดด)
    -- ไว้จนกว่าจะปิดออโต้ทั้งหมด แล้วคืนค่าเดิมอัตโนมัติ / เรียกซ้ำได้ (ใช้บังคับทุกรอบกันเกมเปิดปุ่มทัชกลับ)
    RVXM._pcLock = false
    RVXM._touchGui, RVXM._touchWas, RVXM._touchConn = nil, nil, nil
    function RVXM.pcLock(on)
        if not RVXM.REAL_MOBILE then return false end
        on = on and true or false
        local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
        local tg = pg and pg:FindFirstChild("TouchGui")
        if on then
            RVXM.IS_MOBILE = false
            if tg then
                if RVXM._touchGui ~= tg then
                    RVXM._touchGui = tg
                    RVXM._touchWas = tg.Enabled
                    pcall(function() if RVXM._touchConn then RVXM._touchConn:Disconnect() end end)
                    RVXM._touchConn = tg:GetPropertyChangedSignal("Enabled"):Connect(function()
                        if RVXM._pcLock and tg.Enabled then tg.Enabled = false end
                    end)
                end
                if tg.Enabled then tg.Enabled = false end
            end
            RVXM._pcLock = true
        elseif RVXM._pcLock then
            RVXM._pcLock = false
            RVXM.IS_MOBILE = RVXM.REAL_MOBILE
            pcall(function() if RVXM._touchConn then RVXM._touchConn:Disconnect() end end)
            RVXM._touchConn = nil
            local t0 = RVXM._touchGui
            if t0 and t0.Parent and RVXM._touchWas ~= false then t0.Enabled = true end
            RVXM._touchGui, RVXM._touchWas = nil, nil
        end
        return RVXM._pcLock
    end

    -- [TAP-FIX] แตะปุ่มด้วยนิ้วจำลอง (มือถือ) หรือเมาส์จำลอง (PC) ที่จุดกลางส่วนที่เห็น / คืน true ถ้าส่งอินพุตแล้ว
    RVXM._tapId = 200
    function RVXM.click(vim, obj, hold)
        if not (vim and obj and obj.Parent) then return false end
        local x, y = RVXM.tapPoint(obj)
        if not x then return false end
        return RVXM.clickAt(vim, x, y, hold)
    end

    -- [FIND-BTN] จุดตัวอย่างในปุ่ม (สัดส่วนกว้าง, สูง) เรียงจากกลางออกไป
    RVXM.SAMPLES = {
        { 0.5, 0.5 }, { 0.5, 0.35 }, { 0.5, 0.65 }, { 0.3, 0.5 }, { 0.7, 0.5 },
        { 0.3, 0.35 }, { 0.7, 0.35 }, { 0.3, 0.65 }, { 0.7, 0.65 }, { 0.15, 0.5 }, { 0.85, 0.5 },
    }
    -- เช็กว่า ณ จุด UI (ux, uy) ปุ่ม obj (หรือลูกของมัน) อยู่บนสุด ไม่มีปุ่ม/กรอบรับเมาส์อื่นทับ
    function RVXM.hitOk(obj, ux, uy)
        local pg = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if not pg then return false end
        local ok, list = pcall(function() return pg:GetGuiObjectsAtPosition(ux, uy) end)
        if not ok or type(list) ~= "table" then return false end
        RVXM._blocker = nil
        for _, h in ipairs(list) do
            if h == obj or h:IsDescendantOf(obj) then return true end
            if h:IsA("GuiButton") or h.Active then
                RVXM._blocker = (h:GetFullName():gsub("^.*PlayerGui%.", ""))
                return false
            end
        end
        return false
    end
    -- [AUTO-MEASURE] วัดความต่างระหว่างพิกัดจอ (VIM) กับพิกัด UI จากเมาส์จริงของเกม: ขยับเมาส์จำลอง 2 จุดแล้วอ่าน Mouse.X/Y
    -- ได้ค่าที่ "บวกให้ AbsolutePosition" ตรงของเครื่องนั้น ๆ ทุกขนาดจอ/ทุกอีมูเลเตอร์ (ไม่ต้องเดาแถบบน/ขอบจอเว้า) / วัดไม่ได้ก็ใช้ probe เดิม
    function RVXM.measure(vim, force)
        if not vim then return nil end
        local vp = RVXM.viewport()
        local m = RVXM._meas
        if m and not force and os.clock() - m.t < 4 and math.abs(vp.X - m.vx) < 1 and math.abs(vp.Y - m.vy) < 1 then
            return m.ox, m.oy
        end
        local okM, mouse = pcall(function() return game:GetService("Players").LocalPlayer:GetMouse() end)
        if not (okM and mouse) then return nil end
        local function probeAt(px, py)
            local ok = pcall(function() vim:SendMouseMoveEvent(px, py, game) end)
            if not ok then return nil end
            task.wait(0.06)
            return px - mouse.X, py - mouse.Y
        end
        local ax, ay = probeAt(240, 240)
        local bx, by = probeAt(320, 300)
        if not (ax and bx) then return nil end
        if math.abs(ax - bx) > 1.5 or math.abs(ay - by) > 1.5 then return nil end
        if math.abs(ax) > 150 or math.abs(ay) > 150 then return nil end
        RVXM._meas = { ox = ax, oy = ay, t = os.clock(), vx = vp.X, vy = vp.Y }
        return ax, ay
    end
    -- รอจนปุ่มหยุดขยับ/หยุดขยายขนาด (ป๊อปอัปที่กำลังเด้ง) แล้วค่อยแตะ
    function RVXM.waitStable(obj, timeout)
        local t0, since, lp, ls = os.clock(), os.clock(), nil, nil
        while os.clock() - t0 < (timeout or 1) do
            if not (obj and obj.Parent) then return false end
            local p, sz = obj.AbsolutePosition, obj.AbsoluteSize
            if lp and (p - lp).Magnitude < 0.5 and (sz - ls).Magnitude < 0.5 then
                if os.clock() - since >= 0.15 then return true end
            else
                since = os.clock()
            end
            lp, ls = p, sz
            task.wait(0.03)
        end
        return false
    end
    -- [ACTIVATE] กดปุ่มตรง ๆ โดยไม่ต้องใช้พิกัดเลย: เรียกตัวรับสัญญาณของปุ่ม (Down -> Up -> Click -> Activated) เหมือนคลิกจริง
    -- คืนรายชื่อสัญญาณที่มีตัวรับและถูกเรียก / nil ถ้าไม่มี (executor ไม่รองรับ getconnections หรือปุ่มไม่มีตัวรับ)
    function RVXM.activate(btn)
        if not (btn and btn.Parent) then return nil end
        local hit = {}
        if getconnections then
            for _, name in ipairs({ "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "Activated" }) do
                local okS, sig = pcall(function() return btn[name] end)
                if okS and sig then
                    local ok, list = pcall(getconnections, sig)
                    if ok and type(list) == "table" and #list > 0 then
                        for _, c in ipairs(list) do pcall(function() c:Fire() end) end
                        hit[#hit + 1] = name
                    end
                end
            end
        end
        if #hit == 0 and firesignal then
            local ok = pcall(function() firesignal(btn.MouseButton1Click) firesignal(btn.Activated) end)
            if ok then hit[1] = "firesignal" end
        end
        if #hit == 0 then return nil end
        return table.concat(hit, "+")
    end
    -- [DOT] วาดจุดแดง + กรอบแดงบนจอตรงจุดที่สคริปต์จะกดจริง ให้เห็นด้วยตาว่าตรงปุ่มไหม (ปิดได้: RVXM.ShowClickDot = false)
    RVXM.ShowClickDot = true
    function RVXM.mark(obj, x, y)
        if not RVXM.ShowClickDot then return end
        pcall(function()
            local f = RVXM.probe()
            if not f then return end
            local ox, oy = RVXM.calib()
            local dot = Instance.new("Frame")
            dot.Name = "RVX_ClickDot"
            dot.AnchorPoint = Vector2.new(0.5, 0.5)
            dot.Size = UDim2.fromOffset(14, 14)
            dot.Position = UDim2.fromOffset(x, y)
            dot.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
            dot.BorderSizePixel = 0
            dot.ZIndex = 100
            dot.Active = false
            local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = dot
            dot.Parent = f
            if ox and obj and obj.Parent then
                local p, sz = obj.AbsolutePosition, obj.AbsoluteSize
                local box = Instance.new("Frame")
                box.Name = "RVX_ClickBox"
                box.Position = UDim2.fromOffset(p.X + ox, p.Y + oy)
                box.Size = UDim2.fromOffset(sz.X, sz.Y)
                box.BackgroundTransparency = 1
                box.BorderSizePixel = 0
                box.ZIndex = 99
                box.Active = false
                local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 40, 40) st.Thickness = 2 st.Parent = box
                box.Parent = f
                task.delay(1.2, function() pcall(function() box:Destroy() end) end)
            end
            task.delay(1.2, function() pcall(function() dot:Destroy() end) end)
        end)
    end
    -- กดปุ่มแบบตรวจผล: (directFirst = เรียกตัวรับสัญญาณของปุ่มก่อน ไม่พึ่งพิกัด) -> รอปุ่มนิ่ง -> วัดออฟเซ็ต -> แตะจุดที่ปุ่มอยู่บนสุด
    -- -> ถ้าผลยังไม่เกิดลองจุดอื่นในปุ่มอีก 4 จุด -> สุดท้ายเรียกตัวรับสัญญาณของปุ่มตรง ๆ / doneFn() = เงื่อนไขว่ากดสำเร็จ (เช่น ปุ่มหาย)
    function RVXM.press(vim, obj, doneFn, secs, directFirst)
        if not (obj and obj.Parent) then return false end
        secs = secs or 2
        RVXM.last = nil
        RVXM.how = nil
        local function waitDone(t)
            if not doneFn then return true end
            local t0 = os.clock()
            while os.clock() - t0 < t do
                if doneFn() then return true end
                task.wait(0.05)
            end
            return false
        end
        RVXM.waitStable(obj, 1.5)
        if directFirst then
            local how = RVXM.activate(obj)
            if how then
                RVXM.how = "direct:" .. how
                if waitDone(1.5) then return true end
            end
        end
        if vim then
            RVXM.measure(vim)
            local tries = { false, { 0.5, 0.35 }, { 0.5, 0.65 }, { 0.3, 0.5 }, { 0.7, 0.5 } }
            for i, f in ipairs(tries) do
                if not (obj and obj.Parent) then return doneFn and doneFn() or true end
                local x, y
                if f then x, y = RVXM.tapPoint(obj, f[1], f[2]) else x, y = RVXM.tapPoint(obj) end
                if not x then break end
                RVXM.mark(obj, x, y)
                RVXM.clickAt(vim, x, y, 0.06)
                RVXM.how = "tap" .. i
                if not doneFn then return true end
                if waitDone(i == 1 and secs or 1.2) then return true end
            end
        end
        if obj and obj.Parent then
            local how = RVXM.activate(obj)
            if how then
                RVXM.how = "direct:" .. how
                if waitDone(secs) then return true end
            end
        end
        return false
    end
end

-- ============================================================
-- [TARGET-MARK] เรืองแสงทะลุกำแพงที่ "เป้าหมายที่ออโต้กำลังเดินไปทำ" (NPC / ชิ้นส่วน / จุดขาย) + ป้ายชื่อและระยะ
-- ปิดได้ที่ ตั้งค่า > ไฮไลต์เป้าหมาย (เปิดเป็นค่าเริ่มต้น) / ตัววาดเป็นฝั่งเราเท่านั้น เกมไม่เห็น
-- ============================================================
do
    local Players0 = game:GetService("Players")
    local holder, beacon, token = nil, nil, 0
    local GOLD = Color3.fromRGB(255, 220, 60)
    RVXM.Mark = { Enabled = true }
    local function hostGui()
        local ok, h = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
        if ok and h then return h end
        return Players0.LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end
    function RVXM.markClear()
        token = token + 1
        if holder then pcall(function() holder:Destroy() end) holder = nil end
        if beacon then pcall(function() beacon:Destroy() end) beacon = nil end
    end
    -- target = ProximityPrompt / BasePart / Model / Vector3
    function RVXM.markSet(target, label)
        RVXM.markClear()
        if not RVXM.Mark.Enabled or target == nil then return end
        local my = token
        local ok = pcall(function()
            local pos, adornee, hlTarget
            if typeof(target) == "Vector3" then
                beacon = Instance.new("Part")
                beacon.Name = "RVX_TargetBeacon"
                beacon.Shape = Enum.PartType.Ball
                beacon.Size = Vector3.new(1.5, 1.5, 1.5)
                beacon.Anchored = true
                beacon.CanCollide = false
                beacon.CanTouch = false
                beacon.CanQuery = false
                beacon.CastShadow = false
                beacon.Material = Enum.Material.Neon
                beacon.Color = GOLD
                beacon.Position = target + Vector3.new(0, 2, 0)
                beacon.Parent = workspace
                pos, adornee, hlTarget = target, beacon, beacon
            else
                local part, model = target, nil
                if target:IsA("ProximityPrompt") then
                    part = target.Parent
                    if part and part:IsA("Attachment") then part = part.Parent end
                    model = target:FindFirstAncestorOfClass("Model")
                elseif target:IsA("Model") then
                    model = target
                    part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
                else
                    model = target:FindFirstAncestorOfClass("Model")
                end
                if not (part and part:IsA("BasePart")) and model then
                    part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
                end
                if not (part and part:IsA("BasePart")) then error("no part") end
                hlTarget = part
                if model then
                    local okS, sz = pcall(function() return model:GetExtentsSize() end)
                    if okS and sz.Magnitude <= 40 then hlTarget = model end -- โมเดลใหญ่เกินไปจะไม่ไฮไลต์ทั้งหลัง
                end
                pos, adornee = part.Position, part
            end
            holder = Instance.new("Folder")
            holder.Name = "RVX_TargetMark"
            holder.Parent = hostGui()
            local hl = Instance.new("Highlight")
            hl.Adornee = hlTarget
            hl.FillColor = GOLD
            hl.FillTransparency = 0.45
            hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            hl.OutlineTransparency = 0
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = holder
            local bb = Instance.new("BillboardGui")
            bb.Name = "RVX_TargetTag"
            bb.Adornee = adornee
            bb.AlwaysOnTop = true
            bb.Size = UDim2.fromOffset(220, 46)
            bb.StudsOffset = Vector3.new(0, 4, 0)
            bb.MaxDistance = math.huge
            bb.Parent = holder
            local lbl = Instance.new("TextLabel")
            lbl.BackgroundTransparency = 1
            lbl.Size = UDim2.fromScale(1, 1)
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 15
            lbl.TextColor3 = GOLD
            lbl.TextStrokeTransparency = 0.2
            lbl.Text = tostring(label or "")
            lbl.Parent = bb
            task.spawn(function()
                local t0 = os.clock()
                while token == my and holder and os.clock() - t0 < 180 do
                    pcall(function()
                        local c = Players0.LocalPlayer.Character
                        local r = c and c:FindFirstChild("HumanoidRootPart")
                        local d = r and (r.Position - pos).Magnitude or 0
                        lbl.Text = string.format("🎯 %s\n%d m", tostring(label or ""), math.floor(d))
                    end)
                    task.wait(0.2)
                end
            end)
        end)
        if not ok then RVXM.markClear() end
    end
end

-- ============================================================
-- [NAV-ASSIST] เส้นทางเรืองแสงให้เห็นล่วงหน้า + แผนสำรองเดินแบบกริด (A*) ตรวจกำแพงจริงทีละช่อง
-- ใช้กับ navigate() ของออโต้ก่อสร้าง (ครอบฟังก์ชันเดิมด้วย NavAssist.wrap)
-- สี: เขียวมิ้นต์ = เส้นทาง Pathfinding / ส้ม = แผนสำรองกริด / แดง = จุดที่ติดจริง (กากบาท) / ทองมีแท่งแสง+เพชร = ปลายทาง
-- (ตัววาดสร้างฝั่งเราเท่านั้น เซิร์ฟเวอร์ไม่เห็น และเป็น CanQuery=false เรย์/Pathfinding ไม่นับ)
-- ============================================================
local NavOpts = { ShowPath = true, GridFallback = true }
local NavHitStamp = 0 -- เวลาล่าสุดที่ระบบเดินรายงานว่าชน/ติด

-- ============================================================
-- [HOLD-CAP] จำกัดเวลากดค้าง ProximityPrompt (ปุ่ม E) ไม่ให้เกินจำนวนวินาทีที่ตั้ง (ค่าเริ่มต้น 0.4 วิ)
-- ปรับเฉพาะ HoldDuration ฝั่งเรา (ไม่แตะรีโมต/เซิร์ฟเวอร์) เฉพาะ prompt ที่ออโต้ฟาร์มกดจริง
-- prompt ที่ตั้งสั้นกว่าค่าจำกัดอยู่แล้วจะไม่ถูกแก้ / ปิดสวิตช์หรือ Cleanup แล้วคืนค่าเดิมให้ทั้งหมด
-- เซิร์ฟเวอร์ของเกมอาจตรวจเวลาเองและปฏิเสธการกดที่เร็วเกินได้ ซึ่งเป็นสิ่งที่ฝั่งเราควบคุมไม่ได้
-- ============================================================
local RVXHold = { Enabled = true, Seconds = 0.4, PickupSeconds = 2.5 }
local HoldRec = setmetatable({}, { __mode = "k" }) -- prompt -> { orig = ค่าเดิม, set = ค่าที่เราตั้ง }

-- ตั้ง HoldDuration ของ prompt ตามสวิตช์ แล้วคืนค่าเวลากดค้างที่ต้องรอจริง (เรียกก่อน InputHoldBegin เสมอ)
-- [HOLD-EXCLUDE] prompt จุดงานใต้ "งานก่อสร้าง" ไม่ถูกลดเวลากดค้าง (ทั้งออโต้และกดมือ) ใช้เวลาเดิมของเกม
-- ยกเว้น NPC รับงาน (อยู่ใต้ NPC/JobNPC) ที่ยังใช้เวลาตามการตั้งค่าเหมือนเดิม
function RVXHold.isExcluded(p)
    local q, n = p, 0
    while q and n < 12 do
        if q.Name == "NPC" or q.Name == "JobNPC" then return false end
        if q.Name == "งานก่อสร้าง" then return true end
        q = q.Parent
        n += 1
    end
    return false
end

function RVXHold.apply(p, cap)
    local ok, cur = pcall(function() return p.HoldDuration end)
    if not ok or type(cur) ~= "number" then return 0 end
    local rec = HoldRec[p]
    if RVXHold.isExcluded(p) then
        if rec and cur == rec.set then
            pcall(function() p.HoldDuration = rec.orig end)
            cur = rec.orig
        end
        HoldRec[p] = nil
        return cur
    end
    -- ถ้าเกมแก้ค่าเองหลังเราตั้ง ถือว่าค่าปัจจุบันคือค่าเดิมใหม่
    local base = (rec and cur == rec.set) and rec.orig or cur
    local on
    if cap then on = RVXHold.Manual else on = RVXHold.Enabled end
    if not on then
        if rec and cur == rec.set then pcall(function() p.HoldDuration = base end) end
        HoldRec[p] = nil
        return base
    end
    local target = math.min(base, cap or RVXHold.Seconds)
    if target < base then
        HoldRec[p] = { orig = base, set = target }
        pcall(function() p.HoldDuration = target end)
        return target
    end
    HoldRec[p] = nil
    return base
end

-- [HOLD-CAP/มือ] ให้ prompt ทุกตัวที่แสดงขึ้นบนจอ (กด E เอง) ถูกจำกัดเวลาด้วย ทำงานเมื่อเปิดทั้งสองสวิตช์
-- ต่อ Event เดียวเท่านั้น (กันซ้ำด้วยเช็ค HoldConn) และตัดการเชื่อมต่อเมื่อปิดสวิตช์หรือ Cleanup
-- prompt ที่แสดงอยู่ก่อนเปิดสวิตช์จะถูกปรับเมื่อมันแสดงขึ้นอีกครั้ง (เดินออกแล้วเข้าใหม่)
-- [PICKUP-CAP] สวิตช์ "เก็บของเร็ว" (ปิดเป็นค่าเริ่มต้น = ความเร็วปกติของเกม)
-- เปิด: จำกัดเวลากดค้าง "เฉพาะตอนเก็บของ" ไม่เกิน PickupSeconds (ค่าเริ่มต้น 2.5 วิ) / ไม่ขึ้นกับสวิตช์ออโต้ฟาร์ม
-- prompt อื่นที่ไม่ใช่การเก็บของจะไม่ถูกแตะ / prompt ที่สั้นกว่า 2.5 วิอยู่แล้วก็ไม่ถูกแก้
RVXHold.Manual = false
local HoldConn = nil
local HoldShown = setmetatable({}, { __mode = "k" }) -- prompt ที่เคยแสดง (เอาไว้ปรับใหม่ตอนเลื่อนแถบ)

-- prompt นี้คือ "การเก็บของ" ไหม: ติดอยู่กับ Tool ที่ตกอยู่ในแมพ หรือข้อความ/ชื่อมีคำว่าเก็บ/หยิบ/pick ฯลฯ
local PICK_WORDS = { "เก็บ", "หยิบ", "pick", "take", "collect", "grab", "loot" }
function RVXHold.isPickup(p)
    local okT, tool = pcall(function() return p:FindFirstAncestorOfClass("Tool") end)
    if okT and tool then return true end
    local ok, text = pcall(function()
        return string.lower(tostring(p.ActionText) .. " " .. tostring(p.ObjectText) .. " " .. tostring(p.Name))
    end)
    if not ok then return false end
    for _, w in ipairs(PICK_WORDS) do
        if string.find(text, w, 1, true) then return true end
    end
    return false
end

-- ต่อ/ตัดการเชื่อมต่อ PromptShown ให้ตรงกับสวิตช์ปัจจุบัน
function RVXHold.sync()
    local want = RVXHold.Manual
    if want and not HoldConn then
        local ok, c = pcall(function()
            return game:GetService("ProximityPromptService").PromptShown:Connect(function(p)
                if RVXHold.isPickup(p) then
                    HoldShown[p] = true
                    RVXHold.apply(p, RVXHold.PickupSeconds)
                end
            end)
        end)
        if ok then HoldConn = c end
    elseif not want and HoldConn then
        pcall(function() HoldConn:Disconnect() end)
        HoldConn = nil
    end
end

-- ปรับ prompt ที่เคยแสดงใหม่ตามค่าวินาทีล่าสุด (เรียกตอนเลื่อนแถบ)
function RVXHold.refresh()
    if not RVXHold.Manual then return end
    for p in pairs(HoldShown) do
        if p.Parent then RVXHold.apply(p, RVXHold.PickupSeconds) else HoldShown[p] = nil end
    end
end

-- คืนค่า HoldDuration เดิมให้ prompt ทุกตัวที่เคยถูกปรับ
function RVXHold.restore()
    for p, rec in pairs(HoldRec) do
        pcall(function()
            if p.Parent and p.HoldDuration == rec.set then p.HoldDuration = rec.orig end
        end)
        HoldRec[p] = nil
    end
end

-- ===== [CORNER-ESCAPE] ตัวช่วยหาทางออกเมื่อติดมุม/ชิดกำแพง =====
-- cornerBlocked: ยิงเรย์ 8 ทิศระยะ 2.4 หน่วย (3 ระดับความสูง) นับว่ามีกี่ทิศที่ถูกกำแพงบัง
-- bestOpenDirection: ยิงเรย์ 16 ทิศ + เรย์ไหล่ซ้ายขวา + เช็คว่ามีพื้นข้างหน้า เลือกทิศที่โล่งไกลที่สุด (ถ่วงเล็กน้อยให้ใกล้ทิศเป้าหมาย)
-- สร้างพารามิเตอร์ Raycast ที่ละเว้นตัวละครของผู้เล่นและน้ำ ใช้ตรวจสิ่งกีดขวางรอบตัว
local function _navRayParams()
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = { game:GetService("Players").LocalPlayer.Character }
    pcall(function() rp.RespectCanCollide = true end)
    pcall(function() rp.IgnoreWater = true end)
    return rp
end

-- นับจำนวนทิศ (จาก 8 ทิศ) ที่ถูกสิ่งกีดขวางบัง เพื่อประเมินว่าตัวละครติดมุมหรือไม่
local function cornerBlocked(root)
    local rp = _navRayParams()
    local pos = root.Position
    local n = 0
    for k = 0, 7 do
        local a = k * math.pi / 4
        local dir = Vector3.new(math.cos(a), 0, math.sin(a))
        local hit = false
        for _, h in ipairs({ -1.8, 0, 1.6 }) do
            if workspace:Raycast(pos + Vector3.new(0, h, 0), dir * 2.4, rp) then hit = true break end
        end
        if hit then n += 1 end
    end
    return n
end

-- เลือกทิศที่โล่งที่สุดสำหรับเคลื่อนที่ โดยให้น้ำหนักทิศใกล้เป้าหมาย คืนค่าทิศและระยะที่โล่ง
local function bestOpenDirection(root, toward, reach)
    reach = reach or 12
    local rp = _navRayParams()
    local pos = root.Position
    local tdir
    if toward then
        local v = Vector3.new(toward.X - pos.X, 0, toward.Z - pos.Z)
        if v.Magnitude > 0.1 then tdir = v.Unit end
    end
    local best, bs, bfree
    for k = 0, 15 do
        local a = k * math.pi / 8
        local dir = Vector3.new(math.cos(a), 0, math.sin(a))
        local free = reach
        for _, h in ipairs({ -1.8, 0, 1.6 }) do
            local res = workspace:Raycast(pos + Vector3.new(0, h, 0), dir * reach, rp)
            if res then free = math.min(free, res.Distance) end
        end
        -- ไหล่ซ้าย/ขวา: กันเลือกทางแคบที่ตัวไม่ผ่าน
        local right = Vector3.new(-dir.Z, 0, dir.X)
        for _, sd in ipairs({ -1.3, 1.3 }) do
            local res = workspace:Raycast(pos + right * sd, dir * math.min(reach, 6), rp)
            if res then free = math.min(free, res.Distance + 0.5) end
        end
        -- ต้องมีพื้นข้างหน้า (กันเดินตกขอบ)
        local ahead = pos + dir * math.min(free, 4)
        if not workspace:Raycast(ahead + Vector3.new(0, 1, 0), Vector3.new(0, -9, 0), rp) then free = math.min(free, 1) end
        local sc = free
        if tdir then sc += dir:Dot(tdir) * 3 end
        if free >= 3.5 and (not bs or sc > bs) then best, bs, bfree = dir, sc, free end
    end
    return best, bfree
end

-- ============================================================
-- [NAV-PRO] ระบบนำทางใหม่ ใช้ร่วมกันทุกออโต้ (ก่อสร้าง / ฮัลโลวีน / ขยะ)
--  1) วางเส้นด้วย Pathfinding รัศมีตัวละครใหญ่ก่อน (ห่างกำแพง) แล้วค่อยลดรัศมีถ้าผ่านไม่ได้
--  2) ดันทุกจุดทางเลี้ยวให้ห่างกำแพง >= 3 หน่วย (ตรวจจริงด้วยเรย์ 8 ทิศ) และเช็กว่าช่วงที่ขยับไม่ชนอะไร
--  3) เดินตามเส้นเป๊ะ: ฉายตำแหน่งลงบนเส้น มองล่วงหน้า 4.5 หน่วย ถ้าหลุดเส้น >3 หน่วย เดินกลับเข้าเส้นก่อน
--  4) กระโดดเมื่อเจอสิ่งกีดขวางเตี้ย / จุด Jump ของเส้น / ติด (ขยับไม่ถึง 0.3 หน่วยใน 0.45 วิ) แล้วไล่ขั้น: กระโดด -> เลี่ยงข้างตามผนัง -> ถอยแล้ววางใหม่ -> ถ่วงต้นทุนจุดนั้น
--  5) จำช่อง 4x4 ที่เคยเดินผ่าน ถ้ากลับเข้าช่องเดิมครบ 3 รอบ = เดินวน -> ถ่วงต้นทุนบริเวณนั้นแล้ววางเส้นใหม่ด้วยรัศมีอื่น
--  6) ปลายทางผ่านไม่ได้ (อยู่ในผนัง/วัตถุ) -> หาจุดใกล้เป้าที่ไปถึงได้ แล้วค่อยเข้าหาเป้าตรง ๆ ช่วงสั้น
-- ล้มเหลวจะคืน false/"error" ให้ผู้เรียกใช้ระบบเดิมต่อ (ไม่ทำให้ออโต้พัง) / ปิดทั้งระบบได้ด้วย RVXNAV.Enabled = false
-- ============================================================
-- OnlyPro = true: ทุกงานใช้ NAV-PRO ตัวเดียว (ล้มเหลวแล้วไปแผนสำรองกริดที่ใช้ร่วมกัน) ไม่ใช้ระบบเดินเก่าของแต่ละงานอีก
-- (ถ้า NAV-PRO พังด้วย error จริง ๆ ยังถอยไปใช้ระบบเก่าได้) / ตั้ง false เพื่อกลับไปทำงานแบบเดิม
local RVXNAV = { Enabled = true, OnlyPro = true }
do
    local PFS = game:GetService("PathfindingService")
    local Players = game:GetService("Players")
    local JUMP = Enum.PathWaypointAction.Jump
    local CLEAR = 3.0               -- ระยะห่างกำแพงที่ต้องการ (หน่วย)
    local RADII = { 3, 2.2, 1.6 }   -- รัศมีตัวละครที่ลองวางเส้น: ห่างกำแพงมาก -> น้อย
    local CELL = 4                  -- ขนาดช่องที่ใช้จับการเดินวน

    local function flat(a, b) return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
    local function flatV(v) return Vector3.new(v.X, 0, v.Z) end
    local function cellKey(p) return math.floor(p.X / CELL) .. ":" .. math.floor(p.Z / CELL) end

    local DIRS = {}
    for k = 0, 7 do
        local a = k * math.pi / 4
        DIRS[k + 1] = Vector3.new(math.cos(a), 0, math.sin(a))
    end

    -- พารามิเตอร์เรย์: ละเว้นตัวละครทุกคน + ภาพเส้นทาง + โซนถ่วงต้นทุนของเรา (รีเฟรชทุก 2 วิ)
    local rpCache, rpAt = nil, 0
    local function getRP()
        local now = os.clock()
        if rpCache and now - rpAt < 2 then return rpCache end
        local list = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl.Character then list[#list + 1] = pl.Character end
        end
        for _, n in ipairs({ "RVX_PathVis", "RVX_NavMods" }) do
            local f = workspace:FindFirstChild(n)
            if f then list[#list + 1] = f end
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = list
        pcall(function() rp.RespectCanCollide = true end)
        pcall(function() rp.IgnoreWater = true end)
        rpCache, rpAt = rp, now
        return rp
    end

    -- เรย์แนวนอน: นับเฉพาะกำแพงจริง (ทางลาดที่เดินขึ้นได้ไม่นับ)
    local function wallCast(rp, origin, dir, dist)
        local res = workspace:Raycast(origin, dir * dist, rp)
        if res and res.Normal.Y > 0.65 then return nil end
        return res
    end

    -- เวกเตอร์ผลักออกจากกำแพงรอบตัวในรัศมี clear และจำนวนทิศที่ชน
    local function wallPush(rp, origin, clear)
        local push, hits = Vector3.new(0, 0, 0), 0
        for _, d in ipairs(DIRS) do
            local r = wallCast(rp, origin, d, clear)
            if r then
                push -= d * (clear - r.Distance)
                hits += 1
            end
        end
        return push, hits
    end

    local function groundAt(rp, p)
        local r = workspace:Raycast(Vector3.new(p.X, p.Y + 4, p.Z), Vector3.new(0, -14, 0), rp)
        return r and r.Position or nil
    end

    -- ดันจุดทางเลี้ยวให้ห่างกำแพง (ต้องมีพื้นรองรับ + ช่วงที่ขยับไม่ชน + ห่างกำแพงขึ้นจริงจึงใช้)
    local function refine(rp, pts)
        for i = 2, #pts - 1 do
            local q = pts[i]
            if not q.jump and not pts[i + 1].jump and not pts[i - 1].jump then
                local push, hits = wallPush(rp, q.p + Vector3.new(0, 2.2, 0), CLEAR)
                if hits > 0 and push.Magnitude > 0.2 then
                    local np = q.p + push.Unit * math.min(push.Magnitude, 2.4)
                    local g = groundAt(rp, np)
                    if g and math.abs(g.Y - q.p.Y) < 2.5 then
                        local prev = pts[i - 1].p
                        local seg = flatV(np - prev)
                        local okSeg = seg.Magnitude < 0.1
                            or not wallCast(rp, prev + Vector3.new(0, 2.2, 0), seg.Unit, seg.Magnitude)
                        if okSeg then
                            local p2 = wallPush(rp, Vector3.new(np.X, q.p.Y + 2.2, np.Z), CLEAR)
                            if p2.Magnitude <= push.Magnitude then
                                q.p = Vector3.new(np.X, g.Y, np.Z)
                            end
                        end
                    end
                end
            end
        end
    end

    -- จุดบนเส้นห่างไปข้างหน้า L หน่วย (ไม่ข้ามจุดกระโดด / ไม่เลยปลายทาง)
    local function carrotAt(pts, idx, proj, L)
        local cur, remain, i = proj, L, idx
        while i <= #pts do
            local b = pts[i].p
            local d = flat(cur, b)
            if d >= remain and d > 0.01 then
                local v = flatV(b - cur).Unit * remain
                return Vector3.new(cur.X + v.X, b.Y, cur.Z + v.Z), i
            end
            remain -= d
            cur = b
            if pts[i].jump or i == #pts then return b, i end
            i += 1
        end
        return pts[#pts].p, #pts
    end

    -- ตัวถ่วงต้นทุน: ติดโมดิฟายเออร์ที่ชิ้นส่วนที่ขวางจริง (หมดอายุเมื่อจบการเดินรอบนี้)
    local function markPart(st, inst)
        if not inst or not inst:IsA("BasePart") or inst:IsA("Terrain") or st.marked[inst] then return end
        if inst.Size.Magnitude > 60 then return end
        local ok, m = pcall(function()
            local mod = Instance.new("PathfindingModifier")
            mod.Label = "RVXBlocked"
            mod.PassThrough = false
            mod.Parent = inst
            return mod
        end)
        if ok and m then st.marked[inst] = m end
    end

    -- โซนถ่วงต้นทุน (ไม่ขวางทางเดิน แต่ Pathfinding จะเลี่ยงถ้ามีทางอื่น)
    local function addAvoid(st, pos, size)
        if #st.avoid >= 8 then return end
        pcall(function()
            local f = workspace:FindFirstChild("RVX_NavMods")
            if not f then
                f = Instance.new("Folder")
                f.Name = "RVX_NavMods"
                f.Parent = workspace
                rpAt = 0
            end
            local p = Instance.new("Part")
            p.Name = "RVXAvoid"
            p.Anchored = true
            p.CanCollide = false
            p.CanTouch = false
            p.Transparency = 1
            p.Size = size or Vector3.new(7, 10, 7)
            p.Position = pos - Vector3.new(0, 1, 0)
            local m = Instance.new("PathfindingModifier")
            m.Label = "RVXAvoid"
            m.PassThrough = true
            m.Parent = p
            p.Parent = f
            st.avoid[#st.avoid + 1] = p
        end)
    end

    local function run(o, st)
        local alive, getChar = o.alive, o.getChar
        local log = o.log or function() end
        local goal, tol, timeout, isDone = o.goal, o.tol or 2, o.timeout or 40, o.isDone
        local t0 = os.clock()

        local function reached(pos)
            if isDone then return isDone(pos) and true or false end
            return flat(pos, goal) <= tol
        end

        local radIdx = 1
        local stuckTotal, loopN, noProg, noPathN = 0, 0, 0, 0
        local stuckCells = {}
        local cells, curCell = {}, nil

        -- เดินไปจุดหนึ่งช่วงสั้น ๆ (ใช้ตอนหลบ/ถอยจากผนัง)
        local function moveFor(tgt, secs, jump)
            local ts = os.clock()
            local h0 = getChar()
            if jump and h0 then h0.Jump = true end
            while alive() and os.clock() - ts < secs do
                local h, r = getChar()
                if not h then return end
                if reached(r.Position) then return end
                h:MoveTo(tgt)
                task.wait(0.05)
            end
        end

        -- สิ่งกีดขวางเตี้ย: ระดับเท้าชน แต่ระดับหัวโล่ง = กระโดดข้ามได้
        -- [FENCE-JUMP] เดิมต้องให้ระดับหัวโล่งเลย ทำให้รั้ว/ลูกกรงที่มีราวหลายชั้นไม่ถูกนับว่ากระโดดได้ (เดินชนรั้ว)
        -- ตอนนี้: ถ้าขาชนสิ่งกีดขวาง และมีช่องโล่งอยู่เหนือมันในระดับที่กระโดดข้ามได้ (ตัวละครกระโดดสูงราว 7 หน่วย) = กระโดด
        local function lowObstacle(rp, pos, fu)
            local lowHit = workspace:Raycast(pos + Vector3.new(0, -1.7, 0), fu * 2.6, rp)
            if not lowHit or lowHit.Normal.Y > 0.65 then return false end
            -- ต้องมีช่องโล่งทั้งระดับ "กลาง" และ "หัว" เพื่อให้ตัวผ่านได้ (ช่องแค่ระหว่างลูกกรงไม่พอ)
            local midClear = workspace:Raycast(pos + Vector3.new(0, 2.4, 0), fu * 2.6, rp) == nil
            if not midClear then return false end
            -- ช่องโล่งที่ระดับหัว หรือโล่งสูงขึ้นไปอีก (รั้วสูงกว่าหัวแต่ยังต่ำกว่าเพดานกระโดด)
            local headClear = workspace:Raycast(pos + Vector3.new(0, 3.6, 0), fu * 2.6, rp) == nil
            local topClear = workspace:Raycast(pos + Vector3.new(0, 4.6, 0), fu * 2.6, rp) == nil
            return headClear or topClear
        end

        local function tryPath(from, target, rad)
            local p = PFS:CreatePath({
                AgentRadius = rad, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
                Costs = { RVXBlocked = math.huge, RVXAvoid = 18 },
            })
            local ok = pcall(function() p:ComputeAsync(from, target) end)
            if ok and p.Status == Enum.PathStatus.Success then return p end
            return nil
        end

        -- [PATH-CHECK] ตรวจเส้นทางทั้งเส้น "ก่อนเดิน" ด้วยเรย์จริง
        --   ชนกำแพง = ช่วงที่ตัวละครผ่านไม่ได้ (เรย์ระดับเอวและระดับหัวชนพร้อมกัน ที่ตำแหน่งซ้าย/กลาง/ขวาของตัว) -> คืนชิ้นส่วนที่ขวาง
        --   เดินแนบกำแพง = นับจุดตัวอย่างทุก 3 หน่วยที่มีกำแพงอยู่ใกล้ตัวไม่เกิน 2 หน่วย (ยิ่งน้อยยิ่งดี)
        -- คืน: ชิ้นส่วนที่ขวาง (หรือ nil), จำนวนจุดแนบกำแพง, ความยาวเส้น
        local function inspectPath(path)
            local okW, wps = pcall(function() return path:GetWaypoints() end)
            if not okW or not wps or #wps < 2 then return nil, 0, 0 end
            local rp = getRP()
            local hug, len = 0, 0
            for i = 2, #wps do
                local a, b = wps[i - 1].Position, wps[i].Position
                local seg = flatV(b - a)
                local L = seg.Magnitude
                len += L
                if L > 0.3 then
                    local dir = seg.Unit
                    local right = Vector3.new(-dir.Z, 0, dir.X)
                    for _, sd in ipairs({ 0, -1.1, 1.1 }) do
                        local base = right * sd
                        local waist = wallCast(rp, a + Vector3.new(0, 2.5, 0) + base, dir, L)
                        if waist then
                            local head = wallCast(rp, a + Vector3.new(0, 4.2, 0) + base, dir, L)
                            if head and waist.Instance then return waist.Instance, hug, len end
                        end
                    end
                    local n = math.max(1, math.floor(L / 3))
                    for k = 0, n - 1 do
                        local p = a + seg.Unit * (k * 3)
                        local _, hits = wallPush(rp, p + Vector3.new(0, 2.5, 0), 2.0)
                        if hits > 0 then hug += 1 end
                    end
                end
            end
            return nil, hug, len
        end

        -- วางเส้น: เส้นที่คำนวณรอไว้ -> รัศมีต่าง ๆ ไปเป้าตรง ๆ -> จุดใกล้เป้าที่ไปถึงได้
        local firstTry = true
        local function plan(from)
            if firstTry and o.firstPath then
                firstTry = false
                local fp = o.firstPath
                o.firstPath = nil
                local ok, wps = pcall(function() return fp:GetWaypoints() end)
                if ok and fp.Status == Enum.PathStatus.Success and wps and #wps >= 2 then return fp, goal end
            end
            firstTry = false
            -- [PATH-CHECK] ลองทุกรัศมี ตรวจทุกเส้นก่อนเดิน: เส้นที่ชนกำแพง = ถ่วงกำแพงนั้น (PathfindingModifier) แล้ววางใหม่ให้อ้อมทางไกลขึ้น
            -- ในบรรดาเส้นที่ไม่ชน เลือกเส้นที่ไม่แนบกำแพงที่สุด (เส้นสั้นพอ ๆ กัน เลือกเส้นที่ห่างกำแพงกว่า)
            for _ = 1, 4 do
                local bestP, bestSc, bestRi, anyBlocked = nil, math.huge, nil, false
                for k = 0, #RADII - 1 do
                    local ri = (radIdx - 1 + k) % #RADII + 1
                    local p = tryPath(from, goal, RADII[ri])
                    if p then
                        local inst, hug, len = inspectPath(p)
                        if inst then
                            anyBlocked = true
                            log("navpro", "เส้นทางทะลุกำแพง/รั้ว -> ถ่วงแล้ววางใหม่ (อ้อม)", tostring(inst.Name))
                            markPart(st, inst)
                        else
                            local sc = hug * 6 + len * 0.05
                            if sc < bestSc then bestP, bestSc, bestRi = p, sc, ri end
                        end
                    end
                end
                if bestP then radIdx = bestRi return bestP, goal end
                if not anyBlocked then break end
            end
            local rp = getRP()
            local cands = {}
            for _, rad in ipairs({ 4, 7, 11 }) do
                for k = 0, 7 do
                    local a = k * math.pi / 4
                    local q = goal + Vector3.new(math.cos(a) * rad, 0, math.sin(a) * rad)
                    local g = groundAt(rp, q)
                    if g then
                        local gp = g + Vector3.new(0, 3, 0)
                        cands[#cands + 1] = { p = gp, d = flat(gp, goal), ok = isDone and reached(gp) or false }
                    end
                end
            end
            table.sort(cands, function(a, b)
                if a.ok ~= b.ok then return a.ok end
                return a.d < b.d
            end)
            for i = 1, math.min(#cands, 6) do
                for _, ri in ipairs({ 2, 3 }) do
                    local p = tryPath(from, cands[i].p, RADII[ri])
                    if p and not inspectPath(p) then
                        log("navpro", "เป้าหมายผ่านตรง ๆ ไม่ได้ -> ไปจุดใกล้เป้า", string.format("(%.0f,%.0f)", cands[i].p.X, cands[i].p.Z))
                        return p, cands[i].p
                    end
                end
            end
            return nil
        end

        -- เข้าหาเป้าตรง ๆ ช่วงสั้น (มีกระโดดเมื่อติด)
        local function finalApproach(maxT)
            local ts = os.clock()
            local lastP, lastT = nil, ts
            while alive() and os.clock() - ts < maxT and os.clock() - t0 < timeout do
                local h, r = getChar()
                if not h then return false end
                local pos = r.Position
                if reached(pos) then return true end
                local fu = flatV(goal - pos)
                if fu.Magnitude > 0.1 then
                    fu = fu.Unit
                    if lowObstacle(getRP(), pos, fu) then h.Jump = true end
                end
                h:MoveTo(goal)
                local now = os.clock()
                if not lastP then lastP, lastT = pos, now
                elseif now - lastT > 0.4 then
                    if flat(pos, lastP) < 0.2 then h.Jump = true end
                    lastP, lastT = pos, now
                end
                task.wait(0.05)
            end
            local _, r2 = getChar()
            return r2 ~= nil and reached(r2.Position)
        end

        -- เดินตามเส้นหนึ่งเส้น คืน: reached / end / blocked / stuck / loop / noprog / offpath / giveup / dead / timeout
        local function follow(path)
            local okW, wps = pcall(function() return path:GetWaypoints() end)
            if not okW or not wps or #wps < 2 then return "stuck" end
            if o.draw then pcall(o.draw, wps) end
            local pts = {}
            for i, w in ipairs(wps) do pts[i] = { p = w.Position, jump = (w.Action == JUMP) } end
            refine(getRP(), pts)

            local idx = 2
            local blockedAt = nil
            local conn = path.Blocked:Connect(function(bi) if bi >= idx - 1 then blockedAt = bi end end)
            st.conns[#st.conns + 1] = conn

            local lastP, lastT = nil, os.clock()
            local lastIdx, lastIdxT = idx, os.clock()
            local drawIdx, drawT = 0, 0
            local bestD, bestDT = math.huge, os.clock()
            local stuckLvl, lastJumpT, lastCellT = 0, 0, 0
            local result = "noprog"

            while true do
                if not alive() then result = "dead" break end
                if os.clock() - t0 > timeout then result = "timeout" break end
                local hum, root = getChar()
                if not hum then result = "dead" break end
                local pos = root.Position
                if reached(pos) then result = "reached" break end
                if blockedAt then result = "blocked" break end
                local now = os.clock()
                local rp = getRP()
                local chest = pos + Vector3.new(0, -0.8, 0)
                if o.sprint then pcall(o.sprint, flat(pos, goal)) end

                -- จับเดินวน: กลับเข้าช่อง 4x4 เดิมครบ 3 รอบ (ห่างกันเกิน 2.5 วิ)
                if now - lastCellT > 0.2 then
                    lastCellT = now
                    local k = cellKey(pos)
                    if k ~= curCell then
                        curCell = k
                        local e = cells[k]
                        if e then
                            if now - e.last > 2.5 then e.n += 1 end
                            e.last = now
                        else
                            e = { n = 1, last = now }
                            cells[k] = e
                        end
                        if e.n >= 3 then
                            loopN += 1
                            log("navpro", "เดินวน ครั้งที่", loopN, string.format("(%.0f,%.0f)", pos.X, pos.Z))
                            addAvoid(st, pos, Vector3.new(8, 10, 8))
                            cells, curCell = {}, nil
                            radIdx = radIdx % #RADII + 1
                            result = loopN >= 3 and "giveup" or "loop"
                            break
                        end
                    end
                end

                -- ไล่จุดทางเลี้ยวที่ผ่านแล้ว
                while idx < #pts do
                    local wp = pts[idx]
                    local A = pts[idx - 1].p
                    local ab = flatV(wp.p - A)
                    local d = flat(pos, wp.p)
                    local passed = false
                    if ab.Magnitude > 0.1 then
                        passed = (flatV(pos - A):Dot(ab) / (ab.Magnitude * ab.Magnitude)) >= 1 and d < 5
                    end
                    if d <= (wp.jump and 2.0 or 2.4) or passed then idx += 1 else break end
                end
                if idx > lastIdx then lastIdx, lastIdxT = idx, now end
                local wp = pts[idx]
                if idx == #pts and flat(pos, wp.p) <= 1.5 then result = "end" break end
                -- วาดเส้นที่เหลือใหม่แบบเรียลไทม์ (เริ่มจากตัวละคร) เมื่อไปถึงจุดถัดไปหรือทุก 0.25 วิ
                if o.draw and (idx ~= drawIdx or now - drawT > 0.25) then
                    drawIdx, drawT = idx, now
                    local rem = { pos }
                    for k = idx, #pts do rem[#rem + 1] = pts[k].p end
                    pcall(o.draw, rem)
                end

                local A = pts[idx - 1].p
                local ab = flatV(wp.p - A)
                local abLen = ab.Magnitude
                local t = 0
                local proj = A
                if abLen > 0.1 then
                    t = math.clamp(flatV(pos - A):Dot(ab) / (abLen * abLen), 0, 1)
                    proj = A + ab * t
                end
                local dev = flat(pos, proj)
                if dev > 4.5 then
                    log("navpro", "หลุดเส้น", string.format("%.1f", dev), "-> วางใหม่")
                    result = "offpath"
                    break
                end

                -- จุดนำ (carrot) บนเส้น: หลุดเส้นมาก = เดินกลับเข้าเส้นก่อน
                local carrot, ci
                if dev > 3.2 and abLen > 0.1 then
                    carrot = proj + ab.Unit * math.min(2.5, abLen * (1 - t))
                    ci = idx
                else
                    carrot, ci = carrotAt(pts, idx, proj, dev > 1.5 and 2.0 or 3.0)
                end
                -- เส้นสายตาไปจุดนำต้องโล่ง ไม่งั้นเดินไปจุดทางเลี้ยวถัดไปตรง ๆ / เกาะเส้นแทน
                local function clearTo(tp)
                    local v = flatV(tp - pos)
                    if v.Magnitude < 0.5 then return true end
                    return wallCast(rp, chest, v.Unit, math.min(v.Magnitude, 7) + 0.5) == nil
                end
                if not (pts[ci] and pts[ci].jump) and not clearTo(carrot) then
                    if abLen > 0.1 then
                        carrot = proj + ab.Unit * math.min(2, abLen)
                    end
                end

                -- ดันออกจากกำแพงเล็กน้อย (ปิดช่วงใกล้เป้า/จุดกระโดด)
                local target = carrot
                local nearEnd = flat(pos, goal) < 6 or flat(pos, pts[#pts].p) < 4
                local nearJump = wp.jump and flat(pos, wp.p) < 6
                if not nearEnd and not nearJump then
                    local push, hits = wallPush(rp, chest, CLEAR)
                    -- ดันออกจากกำแพงได้ไม่เกิน 1 หน่วย และเฉพาะตอนยังอยู่บนเส้น (กันเดินออกนอกเส้น)
                    if hits > 0 and push.Magnitude > 0.25 and dev < 1.5 then
                        local t2 = carrot + push.Unit * math.min(push.Magnitude, 1.0)
                        local g = groundAt(rp, t2)
                        if g and math.abs(g.Y - carrot.Y) < 3 then
                            target = Vector3.new(t2.X, carrot.Y, t2.Z)
                        end
                    end
                end

                -- กระโดด: จุด Jump ของเส้น / สิ่งกีดขวางเตี้ยข้างหน้า
                local fwd = flatV(target - pos)
                local fu = fwd.Magnitude > 0.2 and fwd.Unit or root.CFrame.LookVector
                local needJump = wp.jump and flat(pos, wp.p) < 4.5
                if not needJump and lowObstacle(rp, pos, fu) then needJump = true end
                if needJump and now - lastJumpT > 0.5 then
                    hum.Jump = true
                    lastJumpT = now
                end
                hum:MoveTo(target)

                -- ตรวจติด: 0.45 วิขยับไม่ถึง 0.3 หน่วย (ยังไม่ถึงจุดทางเลี้ยว)
                if not lastP then
                    lastP, lastT = pos, now
                elseif now - lastT >= 0.45 then
                    local moved = flat(pos, lastP)
                    if moved < 0.3 and flat(pos, wp.p) > 1.5 then
                        stuckLvl += 1
                        stuckTotal += 1
                        local ck = cellKey(pos)
                        stuckCells[ck] = (stuckCells[ck] or 0) + 1
                        local lvl = math.max(stuckLvl, stuckCells[ck])
                        log("navpro", "ติด ระดับ", lvl, "รวม", stuckTotal, string.format("(%.0f,%.0f)", pos.X, pos.Z))
                        if stuckTotal > 10 then result = "giveup" break end
                        local res = wallCast(rp, chest, fu, 3)
                        local nrm = res and flatV(res.Normal) or Vector3.new(0, 0, 0)
                        if lvl <= 1 then
                            hum.Jump = true
                            lastJumpT = now
                        elseif lvl == 2 and nrm.Magnitude > 0.1 then
                            -- เลี่ยงข้างตามแนวผนัง ไปทางที่โล่งและใกล้ทิศไปต่อ
                            local tg = Vector3.new(-nrm.Unit.Z, 0, nrm.Unit.X)
                            if tg:Dot(fu) < 0 then tg = -tg end
                            if wallCast(rp, chest, tg, 3) then tg = -tg end
                            moveFor(pos + tg * 6, 0.55, true)
                        elseif lvl <= 4 then
                            markPart(st, res and res.Instance)
                            local back = nrm.Magnitude > 0.1 and nrm.Unit or -fu
                            moveFor(pos + back * (2.5 + lvl), 0.7, true)
                            radIdx = radIdx % #RADII + 1
                            result = "stuck"
                            break
                        else
                            markPart(st, res and res.Instance)
                            addAvoid(st, pos, Vector3.new(7, 10, 7))
                            radIdx = radIdx % #RADII + 1
                            result = "stuck"
                            break
                        end
                    elseif moved > 1.2 then
                        stuckLvl = 0
                    end
                    lastP, lastT = pos, now
                end

                -- ไม่คืบหน้า: 6 วิไม่ขยับจุดทางเลี้ยวและไม่เข้าใกล้เป้า
                local dg = flat(pos, goal)
                if dg < bestD - 1.5 then bestD, bestDT = dg, now end
                if now - lastIdxT > 6 and now - bestDT > 6 then
                    noProg += 1
                    log("navpro", "ไม่คืบหน้า ครั้งที่", noProg)
                    radIdx = radIdx % #RADII + 1
                    result = noProg >= 3 and "giveup" or "noprog"
                    break
                end
                task.wait(0.04)
            end
            pcall(function() conn:Disconnect() end)
            return result
        end

        pcall(function()
            local h = getChar()
            if h then h.AutoJumpEnabled = true end
        end)

        local plans = 0
        while alive() and os.clock() - t0 < timeout do
            local hum, root = getChar()
            if not hum then return false end
            if reached(root.Position) then return true end
            plans += 1
            if plans > 14 then break end
            local path, tgt = plan(root.Position)
            if not path then
                noPathN += 1
                log("navpro", "หาเส้นทางไม่ได้ ครั้งที่", noPathN)
                if noPathN >= 3 then return false end
                local od = bestOpenDirection(root, goal, 10)
                if od then moveFor(root.Position + od * 5, 0.8, true) end
            else
                noPathN = 0
                local res = follow(path)
                if res == "reached" then return true end
                if res == "dead" or res == "timeout" or res == "giveup" then return false end
                if res == "end" then
                    if finalApproach(2.5) then return true end
                end
            end
        end
        local _, r = getChar()
        return r ~= nil and reached(r.Position)
    end

    -- o: goal, tol, timeout, isDone, alive, getChar, log, sprint(dist), stop(), draw(wps), firstPath
    -- คืน true = ถึงเป้าหมาย / false = ยอมแพ้ / "error" = โค้ดพัง (ผู้เรียกควรใช้ระบบเดิมต่อ)
    function RVXNAV.go(o)
        local st = { conns = {}, marked = {}, avoid = {} }
        local ok, res = pcall(run, o, st)
        for _, c in ipairs(st.conns) do pcall(function() c:Disconnect() end) end
        for _, m in pairs(st.marked) do pcall(function() m:Destroy() end) end
        for _, p in ipairs(st.avoid) do pcall(function() p:Destroy() end) end
        if o.sprint then pcall(o.sprint, 0) end
        if not ok then
            if o.log then pcall(o.log, "navpro", "error", tostring(res)) end
            if o.stop then pcall(o.stop) end
            return "error"
        end
        if res ~= true and o.stop then pcall(o.stop) end
        return res
    end
end

-- สร้างโมดูลช่วยนำทาง (NavAssist) ประกอบด้วยการวาดเส้นทาง แผนสำรองแบบกริด และการเดินตามเส้นทาง
local function CreateNavAssist(deps)
    local Players = game:GetService("Players")
    local PathfindingService = game:GetService("PathfindingService")
    local alive, getChar = deps.alive, deps.getChar
    local log = deps.log or function() end
    local NA = {}

    local GREEN = Color3.fromRGB(150, 225, 255) -- เส้นทาง: ฟ้าอ่อนบาง ๆ (มินิมอล)
    local ORANGE = Color3.fromRGB(255, 160, 60)
    local RED = Color3.fromRGB(255, 70, 90)
    local YELLOW = Color3.fromRGB(255, 215, 90)

    -- คำนวณระยะห่างบนระนาบแนวราบ (ไม่นับความสูง)
    local function flat(a, b)
        return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
    end

    -- ===== วาดเส้นทาง (สไตล์ใหม่: ริบบิ้นเรืองแสง + ลูกศรชี้ทาง + แสงวิ่งตามเส้น + ป้ายปลายทาง) =====
    local RunService = game:GetService("RunService")
    local folder
    local gen = {} -- กลุ่ม -> เลขรุ่น (เพิ่มเมื่อล้าง เพื่อหยุดแอนิเมชันของกลุ่มนั้น)
    -- คืนโฟลเดอร์เก็บชิ้นส่วนที่ใช้วาดเส้นทาง และสร้างใหม่หากยังไม่มี
    local function getFolder()
        if folder and folder.Parent then return folder end
        folder = Instance.new("Folder")
        folder.Name = "RVX_PathVis"
        folder.Parent = workspace
        return folder
    end

    -- สร้างชิ้นส่วนสำหรับวาดภาพประกอบตามขนาด ตำแหน่ง สี และรูปทรงที่กำหนด
    local function mk(group, size, cf, color, shape, transp, mat)
        local p = Instance.new("Part")
        p.Name = group
        p.Anchored = true
        p.CanCollide = false
        p.CanTouch = false
        p.CanQuery = false
        p.CastShadow = false
        p.Material = mat or Enum.Material.Neon
        p.Color = color
        p.Transparency = transp or 0.2
        p.Size = size
        if shape then p.Shape = shape end
        p.CFrame = cf
        p.Parent = getFolder()
        return p
    end

    -- ล้างชิ้นส่วนทั้งหมดในกลุ่มที่ระบุ และเพิ่มเลขรุ่นเพื่อหยุดแอนิเมชันของกลุ่มนั้น
    local function clearGroup(group)
        gen[group] = (gen[group] or 0) + 1
        if not (folder and folder.Parent) then return end
        for _, c in ipairs(folder:GetChildren()) do
            if c.Name == group then c:Destroy() end
        end
    end

    -- ล้างภาพประกอบทั้งหมดและหยุดแอนิเมชันทุกกลุ่ม
    function NA.clear()
        for k in pairs(gen) do gen[k] += 1 end
        if folder then pcall(function() folder:ClearAllChildren() end) end
    end

    -- ลบโฟลเดอร์ภาพประกอบทิ้งเมื่อเลิกใช้งาน
    function NA.destroy()
        for k in pairs(gen) do gen[k] += 1 end
        if folder then
            pcall(function() folder:Destroy() end)
            folder = nil
        end
    end

    -- วนแอนิเมชันจนกว่ากลุ่มจะถูกล้าง (เช็คเลขรุ่น)
    local function animate(group, fn)
        local my = gen[group]
        task.spawn(function()
            local t0 = os.clock()
            while gen[group] == my and folder and folder.Parent do
                if not pcall(fn, os.clock() - t0) then break end
                RunService.Heartbeat:Wait()
            end
        end)
    end

    -- ผสมค่าสองค่าด้วยการสอดแทรกเชิงเส้น
    local function mix(a, b, t) return a:Lerp(b, t) end

    -- วาดเส้นทางจากรายการจุดที่กำหนด พร้อมลูกศรชี้ทางและแสงที่เคลื่อนตามเส้น
    local function drawPath(pts, color, group)
        if not NavOpts.ShowPath or #pts == 0 then return end
        clearGroup(group)
        local lift = Vector3.new(0, 0.3, 0)
        local step = #pts > 120 and 2 or 1
        local idx = {}
        for i = 1, #pts, step do idx[#idx + 1] = i end
        if idx[#idx] ~= #pts then idx[#idx + 1] = #pts end

        local P = {}
        for _, i in ipairs(idx) do P[#P + 1] = pts[i] + lift end
        local total = 0
        local cum = { 0 }
        for i = 2, #P do
            total += (P[i] - P[i - 1]).Magnitude
            cum[i] = total
        end
        if total < 0.1 then return end

        local white = Color3.new(1, 1, 1)
        -- เส้นคู่ขนานบาง ๆ ที่ต่อเนื่องเรียบ ไม่มีลูกบอล/ลูกศรต่อข้อ (ดูมินิมอลและลื่นตา)
        for i = 2, #P do
            local a, prev = P[i], P[i - 1]
            local len = (a - prev).Magnitude
            if len > 0.15 then
                local cf = CFrame.lookAt((a + prev) / 2, a)
                local t = cum[i] / total
                local tr = 0.15 + 0.35 * t
                local rail = mix(color, white, 0.3)
                mk(group, Vector3.new(0.12, 0.06, len + 0.05), cf * CFrame.new(-0.32, 0, 0), rail, nil, tr)
                mk(group, Vector3.new(0.12, 0.06, len + 0.05), cf * CFrame.new(0.32, 0, 0), rail, nil, tr)
            end
        end
        -- จุดเริ่มและจุดหมายเท่านั้นที่มีลูกกลม
        mk(group, Vector3.new(0.4, 0.4, 0.4), CFrame.new(P[1]), white, Enum.PartType.Ball, 0.2)
        mk(group, Vector3.new(0.4, 0.4, 0.4), CFrame.new(P[#P]), color, Enum.PartType.Ball, 0.3)

        -- จุดแสงวิ่งตามเส้นทางจากตัวละครไปเป้าหมาย (มีฮาโลรอบ)
        local core = mk(group, Vector3.new(0.7, 0.7, 0.7), CFrame.new(P[1]), white, Enum.PartType.Ball, 0.05)
        local halo = mk(group, Vector3.new(1.8, 1.8, 1.8), CFrame.new(P[1]), color, Enum.PartType.Ball, 0.8)
        local speed = 26
        -- คืนตำแหน่งบนเส้นทาง ณ ระยะสะสมที่กำหนด
        local function at(d)
            for i = 2, #P do
                if d <= cum[i] then
                    local seg = cum[i] - cum[i - 1]
                    return P[i - 1]:Lerp(P[i], seg > 0 and (d - cum[i - 1]) / seg or 0)
                end
            end
            return P[#P]
        end
        animate(group, function(t)
            local d = (t * speed) % (total + 6)
            local pos = at(math.min(d, total))
            local fade = d > total and math.clamp((d - total) / 6, 0, 1) or 0
            core.CFrame = CFrame.new(pos)
            halo.CFrame = CFrame.new(pos)
            core.Transparency = 0.05 + fade * 0.95
            halo.Transparency = 0.8 + fade * 0.2
            halo.Size = Vector3.one * (1.6 + math.sin(t * 8) * 0.25)
        end)
    end

    -- ป้ายปลายทาง: วงแหวนที่พื้นแผ่ขยายเป็นระลอก + แท่งแสงบาง + เพชรหมุนลอย
    local function pillar(pos, color, group, h)
        if not NavOpts.ShowPath then return end
        clearGroup(group)
        h = math.min(h or 10, 12)
        local ground = pos - Vector3.new(0, 2.8, 0)
        pcall(function()
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            rp.FilterDescendantsInstances = { getFolder(), Players.LocalPlayer.Character }
            local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -40, 0), rp)
            if hit then ground = hit.Position end
        end)
        local g = ground + Vector3.new(0, 0.12, 0)
        local flatRot = CFrame.Angles(0, 0, math.pi / 2)
        local white = Color3.new(1, 1, 1)

        -- สร้างวงแหวนทรงกระบอกที่พื้นตามขนาด ความโปร่งใส และสีที่กำหนด
        local function ringPart(d, tr, col)
            return mk(group, Vector3.new(0.1, d, d), CFrame.new(g) * flatRot, col, Enum.PartType.Cylinder, tr)
        end
        local base = ringPart(4.2, 0.55, color)
        local inner = ringPart(1.6, 0.25, white)
        local ripple = ringPart(1, 0.5, color)
        local beam = mk(group, Vector3.new(0.35, h, 0.35), CFrame.new(g + Vector3.new(0, h / 2, 0)), color, nil, 0.7)
        local gem = mk(group, Vector3.new(1.1, 1.1, 1.1), CFrame.new(g + Vector3.new(0, h * 0.45, 0)), white, nil, 0.1)

        animate(group, function(t)
            local k = (t * 0.9) % 1
            local d = 1.5 + k * 7
            ripple.Size = Vector3.new(0.1, d, d)
            ripple.CFrame = CFrame.new(g) * flatRot
            ripple.Transparency = 0.35 + k * 0.65
            base.Transparency = 0.5 + math.sin(t * 3) * 0.08
            local y = g.Y + h * 0.45 + math.sin(t * 2.2) * 0.5
            gem.CFrame = CFrame.new(g.X, y, g.Z) * CFrame.Angles(t * 1.4, t * 2.2, math.rad(45))
            beam.Transparency = 0.7 + math.sin(t * 4) * 0.1
        end)
    end

    -- จุดที่ติดจริง: กากบาท X สีแดงเรืองแสง + จุดกลางเต้นเป็นจังหวะ
    local function markSpot(p)
        if not NavOpts.ShowPath then return end
        local c = p + Vector3.new(0, 0.5, 0)
        local base = CFrame.new(c)
        local x1 = mk("bad", Vector3.new(0.3, 0.12, 2.2), base * CFrame.Angles(0, math.rad(45), 0), RED, nil, 0.1)
        local x2 = mk("bad", Vector3.new(0.3, 0.12, 2.2), base * CFrame.Angles(0, math.rad(-45), 0), RED, nil, 0.1)
        local dot = mk("bad", Vector3.new(0.7, 0.7, 0.7), base, Color3.fromRGB(255, 190, 190), Enum.PartType.Ball, 0.15)
        local my = gen["bad"] or 0
        task.spawn(function()
            local t0 = os.clock()
            while dot.Parent and (gen["bad"] or 0) == my do
                local t = os.clock() - t0
                dot.Size = Vector3.one * (0.6 + math.abs(math.sin(t * 5)) * 0.35)
                x1.Transparency = 0.1 + math.abs(math.sin(t * 5)) * 0.3
                x2.Transparency = x1.Transparency
                RunService.Heartbeat:Wait()
            end
        end)
    end

    -- วาดเส้นทาง Pathfinding ปกติล่วงหน้า (เขียว) ถ้าหาเส้นไม่ได้วาดเส้นแดงตรงไปเป้าหมาย
    function NA.preview(root, goal)
        if not NavOpts.ShowPath then return end
        -- ลองรัศมีตัวละครเหมือนที่ระบบเดินจริงลอง (2 / 1.2 / 2.8 / 3.6) เอาอันแรกที่หาทางได้
        for _, rad in ipairs({ 2, 1.2, 2.8, 3.6 }) do
            local ok, path = pcall(function()
                local p = PathfindingService:CreatePath({
                    AgentRadius = rad, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
                })
                p:ComputeAsync(root.Position, goal)
                return p
            end)
            if ok and path and path.Status == Enum.PathStatus.Success then
                local pts = {}
                for _, w in ipairs(path:GetWaypoints()) do pts[#pts + 1] = w.Position end
                drawPath(pts, GREEN, "pf")
                return
            end
        end
        -- หาทางล่วงหน้าไม่ได้: ไม่วาดเส้นตรงทะลุกำแพง (ของจริงจะวาดตอนระบบเดินคำนวณเส้นทางได้เอง)
        clearGroup("pf")
    end

    -- เส้นทางที่ระบบเดินใช้จริง: ระบบเดินเรียกทุกครั้งที่คำนวณเส้นทางใหม่สำเร็จ -> วาดทับเส้นพรีวิวให้ตรงกับที่เดินจริง
    function NA.live(wps)
        if not NavOpts.ShowPath or type(wps) ~= "table" or #wps < 2 then return end
        local pts = {}
        for _, w in ipairs(wps) do
            pts[#pts + 1] = typeof(w) == "Vector3" and w or w.Position
        end
        drawPath(pts, GREEN, "pf")
    end

    -- ===== ตรวจสิ่งกีดขวางจริง =====
    local BODY = Vector3.new(2.4, 4.0, 2.4)

    -- รวบรวมวัตถุที่ต้องละเว้นในการตรวจชน ได้แก่ โฟลเดอร์ภาพประกอบและตัวละครของผู้เล่นทุกคน
    local function ignoreList()
        local t = { getFolder() }
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl.Character then t[#t + 1] = pl.Character end
        end
        return t
    end

    -- สร้างพารามิเตอร์ Raycast จากรายการที่ละเว้น (กรณีตรวจพื้นจะนับเฉพาะวัตถุที่ชนได้)
    local function newParams(ign, forGround)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ign
        if forGround then
            pcall(function() rp.RespectCanCollide = true end)
            pcall(function() rp.IgnoreWater = true end)
        end
        return rp
    end

    -- ชนของแข็งไหม (ใช้ Blockcast ขนาดตัวจริง ข้ามของที่ CanCollide=false และตัวละคร/NPC)
    local function solidHit(origin, vec, ign)
        local list = table.clone(ign)
        local rp = newParams(list, false)
        for _ = 1, 5 do
            local res
            local ok = pcall(function() res = workspace:Blockcast(CFrame.new(origin), BODY, vec, rp) end)
            if not ok then res = workspace:Raycast(origin, vec, rp) end
            if not res then return nil end
            local inst = res.Instance
            local m = inst and inst:FindFirstAncestorOfClass("Model")
            local isChar = m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
            if inst and inst.CanCollide and not isChar then return res end
            list[#list + 1] = isChar and m or inst
            rp.FilterDescendantsInstances = list
        end
        return nil
    end

    -- ความสูงพื้นที่ (x,z) : ยิงลงจากเหนือจุดอ้างอิง 6 หน่วย ไม่นับพื้นที่ชันเกิน
    local function groundAt(x, z, refY, rp)
        local res = workspace:Raycast(Vector3.new(x, refY + 6, z), Vector3.new(0, -30, 0), rp)
        if res and res.Normal.Y > 0.55 then return res.Position.Y end
        return nil
    end

    -- ===== A* บนกริด =====
    local DIRS = {
        { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 },
        { 1, 1, 1.4142 }, { 1, -1, 1.4142 }, { -1, 1, 1.4142 }, { -1, -1, 1.4142 },
    }

    local Heap = {}
    Heap.__index = Heap
    -- สร้างกองลำดับความสำคัญ (Min-Heap) ว่าง สำหรับอัลกอริทึม A*
    local function newHeap() return setmetatable({ n = 0, a = {} }, Heap) end
    -- เพิ่มสมาชิกเข้ากองและจัดลำดับขึ้นตามค่า
    function Heap:push(e)
        self.n += 1
        local a, i = self.a, self.n
        a[i] = e
        while i > 1 do
            local p = math.floor(i / 2)
            if a[p].f <= a[i].f then break end
            a[p], a[i] = a[i], a[p]
            i = p
        end
    end
    -- นำสมาชิกที่มีค่าต่ำสุดออกจากกองและจัดลำดับใหม่
    function Heap:pop()
        local a = self.a
        local top = a[1]
        if not top then return nil end
        local last = a[self.n]
        a[self.n] = nil
        self.n -= 1
        if self.n > 0 then
            a[1] = last
            local i, n = 1, self.n
            while true do
                local l, r, s = i * 2, i * 2 + 1, i
                if l <= n and a[l].f < a[s].f then s = l end
                if r <= n and a[r].f < a[s].f then s = r end
                if s == i then break end
                a[s], a[i] = a[i], a[s]
                i = s
            end
        end
        return top
    end

    -- คืน: เส้นทาง (ตำแหน่งที่พื้น), ถึงเป้าหมายจริงไหม, จำนวนช่องที่ตรวจ  / nil ถ้าวางไม่ได้
    -- กริดอิงตำแหน่งเริ่ม ช่อง 3 หน่วย (4 ถ้าไกลเกิน 120) ตรวจทุกขอบด้วยการกวาดขนาดตัวจริง
    -- bad = จุดที่เคยติดจริง (เลี่ยงรัศมี 3.5 หน่วย)
    function NA.plan(startPos, goal, tol, isDone, bad)
        local ign = ignoreList()
        local gRP = newParams(ign, true)
        local dist = flat(startPos, goal)
        local cs = dist > 120 and 4 or 3
        local pad = math.clamp(dist * 0.8, 50, 150)
        local ox, oz = startPos.X, startPos.Z
        local iMin = math.floor((math.min(ox, goal.X) - pad - ox) / cs)
        local iMax = math.ceil((math.max(ox, goal.X) + pad - ox) / cs)
        local jMin = math.floor((math.min(oz, goal.Z) - pad - oz) / cs)
        local jMax = math.ceil((math.max(oz, goal.Z) + pad - oz) / cs)
        local goalTol = math.max(tol or 2, cs * 0.8)

        -- สร้างรหัสเฉพาะของช่องกริดจากดัชนี (i, j)
        local function key(i, j) return (i + 20000) * 40000 + (j + 20000) end
        -- แปลงดัชนีกริดแนว X เป็นพิกัดโลก
        local function cx(i) return ox + i * cs end
        -- แปลงดัชนีกริดแนว Z เป็นพิกัดโลก
        local function cz(j) return oz + j * cs end
        -- ตรวจว่าพิกัดอยู่ใกล้จุดที่เคยติดหรือไม่
        local function isBad(x, z)
            for _, b in ipairs(bad) do
                if flat(b.p, Vector3.new(x, 0, z)) < 3.5 then return true end
            end
            return false
        end

        local sy = groundAt(ox, oz, startPos.Y, gRP) or (startPos.Y - 3)
        local nodes, gcache, heap = {}, {}, newHeap()
        local start = { i = 0, j = 0, y = sy, g = 0, closed = false }
        nodes[key(0, 0)] = start
        heap:push({ f = flat(startPos, goal), n = start })
        local best, bestH = start, flat(startPos, goal)
        local found
        local expanded, evals = 0, 0
        local tStart = os.clock()
        local slice = os.clock() -- [FAST-PLAN] ยอมให้คำนวณต่อเนื่องได้ทีละ ~6ms แล้วค่อยพักเฟรม (เดิมพักทุก 40 ช่อง ทำให้ใช้เวลาหลายวินาทีตัวละครยืนนิ่ง)

        while heap.n > 0 and expanded < 4500 and os.clock() - tStart < 6 do
            if not alive() then return nil end
            local e = heap:pop()
            local cur = e.n
            if not cur.closed then
                cur.closed = true
                expanded += 1
                local px, pz = cx(cur.i), cz(cur.j)
                local hip = Vector3.new(px, cur.y + 3, pz)
                local hd = flat(hip, goal)
                if (isDone and isDone(hip)) or hd <= goalTol then
                    found = cur
                    break
                end
                if hd < bestH then best, bestH = cur, hd end
                for _, d in ipairs(DIRS) do
                    local ni, nj = cur.i + d[1], cur.j + d[2]
                    if ni >= iMin and ni <= iMax and nj >= jMin and nj <= jMax then
                        local nk = key(ni, nj)
                        local nn = nodes[nk]
                        if not (nn and nn.closed) then
                            local nx, nz = cx(ni), cz(nj)
                            if not isBad(nx, nz) then
                                local ny = gcache[nk]
                                if ny == nil then
                                    ny = groundAt(nx, nz, cur.y, gRP) or false
                                    gcache[nk] = ny
                                end
                                if ny and math.abs(ny - cur.y) <= 3 then
                                    evals += 1
                                    if os.clock() - slice > 0.006 then
                                        task.wait()
                                        slice = os.clock()
                                        if not alive() then return nil end
                                    end
                                    local base = math.max(cur.y, ny) + 3
                                    local hit = solidHit(Vector3.new(px, base, pz), Vector3.new(nx - px, 0, nz - pz), ign)
                                    if not hit then
                                        local ng = cur.g + d[3] * cs + math.abs(ny - cur.y) * 0.6
                                        if not nn then
                                            nn = { i = ni, j = nj, y = ny, g = math.huge, closed = false }
                                            nodes[nk] = nn
                                        end
                                        if ng < nn.g then
                                            nn.g, nn.parent = ng, cur
                                            heap:push({ f = ng + flat(Vector3.new(nx, 0, nz), goal), n = nn })
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        local endNode = found or best
        if endNode == start then return nil, false, expanded end
        local pts = {}
        local n = endNode
        while n do
            pts[#pts + 1] = Vector3.new(cx(n.i), n.y, cz(n.j))
            n = n.parent
        end
        for a = 1, math.floor(#pts / 2) do pts[a], pts[#pts - a + 1] = pts[#pts - a + 1], pts[a] end

        -- ลดจุด: ข้ามไปจุดไกลสุด (ไม่เกิน 12 จุดข้างหน้า) ที่เดินตรงถึงได้จริง พื้นเสมอ ไม่ชนอะไร
        local function lineFree(a, b)
            if math.abs(a.Y - b.Y) > 1.2 then return false end
            local len = flat(a, b)
            local steps = math.ceil(len / 3)
            for k = 1, steps - 1 do
                local t = k / steps
                local gy = groundAt(a.X + (b.X - a.X) * t, a.Z + (b.Z - a.Z) * t, a.Y, gRP)
                if not gy or math.abs(gy - a.Y) > 1.6 then return false end
            end
            return solidHit(Vector3.new(a.X, a.Y + 3, a.Z), Vector3.new(b.X - a.X, 0, b.Z - a.Z), ign) == nil
        end
        local out = { pts[1] }
        local i, checks = 1, 0
        while i < #pts do
            local j = math.min(#pts, i + 12)
            while j > i + 1 do
                checks += 1
                if os.clock() - slice > 0.006 then task.wait() slice = os.clock() end
                if lineFree(pts[i], pts[j]) then break end
                j -= 1
            end
            out[#out + 1] = pts[j]
            i = j
        end
        return out, found ~= nil, expanded
    end

    -- เดินตามจุดของกริด: "ok" ถึงแล้ว / "replan" ติดจริง (ทำเครื่องหมายแดงไว้แล้ว) / "end" หมดเส้นแต่ยังไม่ถึงระยะ / "fail"
    function NA.follow(wps, goal, tol, isDone, deadline, bad)
        -- ตรวจว่าตัวละครถึงเป้าหมายแล้วหรือไม่
        local function reached(pos)
            if isDone then return isDone(pos) end
            return flat(pos, goal) <= tol
        end
        for idx = 2, #wps do
            local wp = wps[idx]
            local lastP, lastT, stuckN, wt = nil, os.clock(), 0, os.clock()
            while alive() and os.clock() < deadline do
                local hum, root = getChar()
                if not hum then return "fail" end
                local pos = root.Position
                if reached(pos) then return "ok" end
                local d = flat(pos, wp)
                if d <= (idx == #wps and 1.2 or 2.2) then break end
                if deps.sprint then pcall(deps.sprint, flat(pos, goal)) end
                hum:MoveTo(Vector3.new(wp.X, wp.Y + 3, wp.Z))
                if deps.autoJump then pcall(deps.autoJump, hum, root, wp) end
                local now = os.clock()
                -- บันทึกจุดที่ติดจริงลงรายการ bad และทำเครื่องหมายบนภาพประกอบ
                local function blockedHere()
                    local v = Vector3.new(wp.X - pos.X, 0, wp.Z - pos.Z)
                    local ahead = v.Magnitude > 0.1 and (pos + v.Unit * 2.6) or pos
                    bad[#bad + 1] = { p = ahead }
                    markSpot(ahead - Vector3.new(0, 3, 0))
                end
                if now - lastT > 0.5 then
                    if lastP and flat(pos, lastP) < 0.3 then
                        stuckN += 1
                        if stuckN == 1 then
                            hum.Jump = true
                        else
                            log("grid", "ติดระหว่างเดินตามกริด -> ทำเครื่องหมาย + วางใหม่", string.format("(%.0f,%.0f)", pos.X, pos.Z))
                            blockedHere()
                            return "replan"
                        end
                    else
                        stuckN = 0
                    end
                    lastP, lastT = pos, now
                end
                if now - wt > 5 then
                    log("grid", "ไปจุดนี้ไม่คืบหน้า -> วางใหม่")
                    blockedHere()
                    return "replan"
                end
                task.wait(0.05)
            end
            if not alive() or os.clock() >= deadline then break end
        end
        local _, root = getChar()
        if root and reached(root.Position) then return "ok" end
        return "end"
    end

    -- ติดมุม/ชิดกำแพง: เดินออกไปทางที่โล่งที่สุดก่อน (ไม่ดันเข้ากำแพงซ้ำ) แล้วค่อยวางเส้นทาง
    function NA.escape(goal)
        local hum, root = getChar()
        if not hum then return false end
        local dir, free = bestOpenDirection(root, goal, 12)
        if not dir then
            log("escape", "ไม่เจอทิศโล่งเลย")
            return false
        end
        local dist = math.clamp((free or 6) - 2, 3, 9)
        local p0 = root.Position
        local tgt = p0 + dir * dist
        log("escape", "ติดมุม -> เดินออกทางโล่ง", string.format("ทิศ(%.1f,%.1f) ระยะ %.1f", dir.X, dir.Z, dist))
        local t0 = os.clock()
        while alive() and os.clock() - t0 < 1.8 do
            local h, r = getChar()
            if not h then return false end
            if flat(r.Position, tgt) < 1.5 then break end
            h:MoveTo(tgt)
            task.wait(0.05)
        end
        local _, r2 = getChar()
        return r2 ~= nil and flat(r2.Position, p0) > 1.5
    end

    -- เดินไปยังเป้าหมายด้วยแผนสำรองแบบกริด โดยวางแผนใหม่ได้สูงสุด 4 รอบภายในเวลาที่กำหนด
    function NA.walk(goal, tol, budget, isDone)
        local deadline = os.clock() + budget
        local bad = {}
        -- ตรวจว่าตัวละครถึงเป้าหมายแล้วหรือไม่
        local function reached(pos)
            if isDone then return isDone(pos) end
            return flat(pos, goal) <= tol
        end
        for attempt = 1, 4 do
            if not alive() or os.clock() >= deadline then break end
            local hum, root = getChar()
            if not hum then return false end
            if reached(root.Position) then return true end
            if cornerBlocked(root) >= 3 then
                NA.escape(goal)
                local h2, r2 = getChar()
                if not h2 then return false end
                root = r2
            end
            local wps, found, expanded = NA.plan(root.Position, goal, tol, isDone, bad)
            if not wps or #wps < 2 then
                log("grid", "วางเส้นทางกริดไม่ได้", "ครั้งที่", attempt)
                -- ลองออกจากจุดที่ติดก่อนแล้ววางใหม่ (ถ้าขยับได้)
                if attempt < 4 and NA.escape(goal) then continue end
                return false
            end
            log("grid", "วางเส้นทางแล้ว จุด", #wps, "ช่องที่ตรวจ", expanded,
                found and "ถึงเป้าหมายได้" or "ไปได้ใกล้สุดเท่านี้", "ครั้งที่", attempt)
            drawPath(wps, ORANGE, "grid")
            local r = NA.follow(wps, goal, tol, isDone, deadline, bad)
            if r == "ok" then return true end
            if r == "fail" then return false end
            if r == "end" then
                local ts = os.clock()
                while alive() and os.clock() - ts < 1.5 do
                    local h, r2 = getChar()
                    if not h then return false end
                    if reached(r2.Position) then return true end
                    h:MoveTo(goal)
                    task.wait(0.1)
                end
                local _, r3 = getChar()
                return r3 ~= nil and reached(r3.Position)
            end
        end
        return false
    end

    -- ครอบ navigate เดิม: วาดเส้นล่วงหน้า -> ให้ Pathfinding เดินก่อน (มีตัวจับเดินวน/ติดที่เดิม) -> ถ้าติดใช้แผนสำรองกริด
    function NA.wrap(navPF)
        return function(goal, tol, timeout, assist, isDone)
            tol = tol or 2
            timeout = timeout or 40
            NA.token = (NA.token or 0) + 1
            local myTok = NA.token
            -- ล้มเหลว: คงเส้น/แท่งปลายทางไว้ให้ดูสักครู่ (6 วิ) ไม่ให้หายวับ ถ้าไม่มีการเดินรอบใหม่มาทับค่อยล้าง
            local function lingerClear()
                task.delay(6, function()
                    if NA.token == myTok then NA.clear() end
                end)
            end
            local _, root0 = getChar()
            if not root0 then return navPF(goal, tol, timeout, assist, isDone) end
            local gridOn = NavOpts.GridFallback and timeout >= 8
            local t0 = os.clock()

            if NavOpts.ShowPath then
                NA.clear()
                pillar(goal, YELLOW, "goal", 10)
                NA.preview(root0, goal)
                if timeout >= 30 then task.wait(0.8) end
            end

            -- ตรวจว่าตัวละครถึงเป้าหมายแล้วหรือไม่
            local function reached(pos)
                if isDone then return isDone(pos) end
                return flat(pos, goal) <= tol
            end

            -- [NAV-PRO] ระบบนำทางใหม่ทำก่อน (ตามเส้นเป๊ะ/ห่างกำแพง/กระโดดเมื่อติด/กันวน) ถ้าไม่สำเร็จค่อยใช้ระบบเดิมต่อ (ไม่ทะลุ)
            local proErr = false
            if RVXNAV.Enabled then
                local rN = RVXNAV.go({
                    goal = goal, tol = tol, timeout = timeout * 0.7, isDone = isDone,
                    alive = alive, getChar = getChar, log = log,
                    sprint = deps.sprint, stop = deps.stop,
                    draw = function(w) NA.live(w) end,
                })
                if rN == true then NA.clear() return true end
                if not alive() then NA.clear() return false end
                local _, rr = getChar()
                if rr and reached(rr.Position) then NA.clear() return true end
                proErr = (rN == "error")
                log("nav-assist", "NAV-PRO ไม่สำเร็จ ->", tostring(rN), (RVXNAV.OnlyPro and gridOn and not proErr) and "ไปแผนสำรองกริดที่ใช้ร่วมกัน" or "ใช้ระบบเดิมต่อ")
                timeout = math.max(6, timeout - (os.clock() - t0))
                t0 = os.clock()
            end

            -- ตอนเริ่มเดินแล้วชิดมุมอยู่ -> ออกจากมุมก่อน ไม่ให้ Pathfinding ดันกำแพงตั้งแต่ต้น
            if gridOn and cornerBlocked(root0) >= 3 then NA.escape(goal) end

            local bail, why = false, nil
            NavHitStamp = 0
            local pfIsDone = isDone
            if gridOn then
                local samples, lastS = {}, 0
                local hitP, hitT = nil, 0
                local startT = os.clock()
                local bestD, bestT = flat(root0.Position, goal), startT
                -- ตัดสินว่าควรหยุดเดินด้วย Pathfinding หรือไม่ (ถึงเป้าหมาย ชน หรือไม่คืบหน้า) เพื่อสลับไปใช้แผนสำรอง
                pfIsDone = function(pos)
                    if reached(pos) then return true end
                    local now = os.clock()
                    -- ชนตามที่ระบบเดินรายงาน (ติด/หลบสิ่งกีดขวาง/เดินวน) -> สลับทันที
                    if NavHitStamp > startT then
                        bail, why = true, "เดินชน"
                        return true
                    end
                    if now - startT < 1.0 then return false end
                    -- เดินชน: สั่งเดินอยู่ (MoveDirection) แต่ตัวไม่ขยับ ~1.2 วิ -> สลับแผนสำรองกริดทันที
                    local hC, rC = getChar()
                    if hC and rC then
                        if hC.MoveDirection.Magnitude > 0.1 then
                            if not hitP or flat(rC.Position, hitP) > 1.5 then
                                hitP, hitT = rC.Position, now
                            elseif now - hitT >= 1.0 then
                                bail, why = true, "เดินชน"
                                return true
                            end
                        else
                            hitP = nil
                        end
                    end
                    if now - lastS < 0.2 then return false end
                    lastS = now
                    samples[#samples + 1] = { now, pos }
                    while #samples > 1 and now - samples[1][1] > 5 do table.remove(samples, 1) end
                    -- ติดที่เดิม: 4 วิที่ผ่านมาตัวละครอยู่ในกรอบไม่ถึง 4.5 หน่วย
                    if now - samples[1][1] >= 4 then
                        local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
                        for _, s in ipairs(samples) do
                            x0, x1 = math.min(x0, s[2].X), math.max(x1, s[2].X)
                            z0, z1 = math.min(z0, s[2].Z), math.max(z1, s[2].Z)
                        end
                        if math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) < 4.5 then
                            bail, why = true, "ติดอยู่จุดเดิม"
                            return true
                        end
                    end
                    -- เดินวนไกล ๆ แต่ 12 วิไม่เข้าใกล้เป้าหมายขึ้นเลย
                    local d = flat(pos, goal)
                    if d < bestD - 3 then bestD, bestT = d, now end
                    if now - bestT > 12 then
                        bail, why = true, "ไม่เข้าใกล้เป้าหมาย"
                        return true
                    end
                    return false
                end
            end

            local pfTimeout = timeout
            if gridOn then pfTimeout = math.min(timeout, timeout >= 30 and 22 or timeout * 0.55) end
            -- [ONE-NAV] ทุกงานใช้ NAV-PRO ตัวเดียว: NAV-PRO ล้มเหลวแล้ว (ไม่ใช่ error) ข้ามระบบเดินเก่าของงานนั้น ไปแผนสำรองกริดเลย
            local skipLegacy = RVXNAV.Enabled and RVXNAV.OnlyPro and gridOn and not proErr and not bail
            local ok = false
            if not skipLegacy then ok = navPF(goal, tol, pfTimeout, assist, pfIsDone) end
            if ok and not bail then
                NA.clear()
                return true
            end
            if not alive() then
                NA.clear()
                return false
            end
            if gridOn then
                local _, r = getChar()
                if r and reached(r.Position) then
                    NA.clear()
                    return true
                end
                log("nav-assist", bail and ("Pathfinding " .. tostring(why) .. " -> ใช้แผนสำรองกริด") or "Pathfinding ไม่สำเร็จ -> ใช้แผนสำรองกริด")
                if r then markSpot(r.Position - Vector3.new(0, 3, 0)) end
                if deps.stop then pcall(deps.stop) end
                local left = math.clamp(timeout - (os.clock() - t0), 6, 40)
                local ok2 = NA.walk(goal, tol, left, isDone)
                if ok2 then
                    NA.clear()
                else
                    local _, rf = getChar()
                    log("nav-assist", "เดินไม่ถึงเป้าหมาย (ทั้ง Pathfinding และกริด) เหลือ",
                        rf and string.format("%.1f", flat(rf.Position, goal)) or "?")
                    lingerClear()
                end
                return ok2
            end
            if ok then
                NA.clear()
            else
                local _, rf = getChar()
                log("nav-assist", "เดินไม่ถึงเป้าหมาย (Pathfinding) เหลือ",
                    rf and string.format("%.1f", flat(rf.Position, goal)) or "?")
                lingerClear()
            end
            return ok
        end
    end

    return NA
end

-- ============================================================
-- ESP engine (Drawing API สำหรับกรอบ/เส้น/ข้อความ + Highlight สำหรับ Chams)
-- ============================================================
-- สร้างระบบ ESP (กรอบ ป้ายชื่อ เส้นโยง ไฮไลต์) และระบบล็อคเป้า
local function CreateESP()
    local Players = game:GetService("Players")
    local Teams = game:GetService("Teams")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Lighting = game:GetService("Lighting")
    local lp = Players.LocalPlayer
    local hasDrawing = type(Drawing) == "table" or type(Drawing) == "userdata"
    -- [RVX-FIX reload] รันซ้ำ/โหลดรอบสอง: ล้างของรอบก่อนทิ้งก่อน (ไฮไลท์/ป้าย/Drawing/ปุ่มล็อคเก่าที่ค้าง)
    do
        local G0 = (getgenv and getgenv()) or _G
        if type(G0.RVX_ESPDestroy) == "function" then pcall(G0.RVX_ESPDestroy) end
        G0.RVX_ESPDestroy = nil
        G0.RVX_ESPGen = (G0.RVX_ESPGen or 0) + 1
        for _, root in ipairs({ (gethui and gethui()) or nil, game:GetService("CoreGui"), lp:FindFirstChild("PlayerGui") }) do
            if root then
                pcall(function()
                    for _, ch in ipairs(root:GetChildren()) do
                        if ch.Name == "RVX_ESP" or ch.Name == "RVX_ESP_Lines" then ch:Destroy() end
                    end
                end)
            end
        end
    end

    local S = {
        Enabled = false,
        ShowAllies = true,        -- แสดงคนในทีมเดียวกัน
        Box = true,
        Name = true,
        Distance = true,
        Health = true,
        HealthBar = true,
        Tracer = false,
        TracerOrigin = "ล่าง",    -- ล่าง / กลาง / บน
        Chams = false,
        RenderMode = "Drawing", -- [RVX-SAFE] ค่าเริ่มต้น Drawing (ไม่สร้าง Instance ในเกม) / ไฮไลท์+ป้ายชื่อ (ใช้ Instance)  [RVX-FIX] ไฮไลท์+ป้ายชื่อ (ใช้ได้ทุก executor) / Drawing (กรอบ-เส้น)
        FillTransparency = 0.6,
        OutlineTransparency = 0,
        MaxDistance = 1500,
        TextSize = 14,
        Thickness = 1,
        ColorMode = "ตามทีมในเกม", -- สีทีมของเกม / ศัตรู-พวกเดียวกัน / สีเดียว
        EnemyColor = Color3.fromRGB(255, 70, 70),
        AllyColor = Color3.fromRGB(80, 255, 120),
        NeutralColor = Color3.fromRGB(255, 255, 255), -- คนไม่มีทีม
        SingleColor = Color3.fromRGB(255, 255, 0),
        -- ฟังก์ชันเสริม
        Fullbright = false,
        FOVOn = false, FOV = 90,
        InfJump = false,
        SpeedOn = false, Speed = 32,
        Noclip = false,
    }

    local objects = {}
    local conns = {}
    local alive = true
    local api
    local myGen = ((getgenv and getgenv()) or _G).RVX_ESPGen
    warn("[RVX] ESP v2 (compat box/tracer) โหลดแล้ว gen=" .. tostring(myGen))

    -- โฟลเดอร์เก็บ Highlight
    local holder = Instance.new("Folder")
    holder.Name = "RVX_ESP"
    do
        local ok = pcall(function()
            holder.Parent = (gethui and gethui()) or game:GetService("CoreGui")
        end)
        if not ok or not holder.Parent then
            holder.Parent = lp:WaitForChild("PlayerGui")
        end
        pcall(function()
            local msg = "[RVX] ESP holder อยู่ที่: " .. holder.Parent:GetFullName() .. " | gethui=" .. tostring(gethui ~= nil)
            print(msg)
            if writefile then writefile("esp_log.txt", msg .. "\n") end
        end)
    end

    -- เลเยอร์เส้นโยงแบบ GUI (ไม่ใช้ Drawing)
    local lines = Instance.new("ScreenGui")
    lines.Name = "RVX_ESP_Lines"
    lines.IgnoreGuiInset = true
    lines.ResetOnSpawn = false
    lines.DisplayOrder = 50
    do
        local ok = pcall(function() lines.Parent = holder.Parent end)
        if not ok or not lines.Parent then lines.Parent = lp:WaitForChild("PlayerGui") end
    end

    -- สร้างวัตถุ Drawing ตามชนิดและกำหนดคุณสมบัติ
    local function newDrawing(kind, props)
        local d = Drawing.new(kind)
        for k, v in pairs(props) do d[k] = v end
        return d
    end

    local drawOK = hasDrawing -- กลายเป็น false ถ้าสร้างวัตถุ Drawing ไม่ได้ (executor ไม่รองรับ) -> ใช้ Highlight + ป้ายชื่อแทน
    local lastErr
    local ensureInst
    -- สร้างชุดองค์ประกอบ ESP ของผู้เล่นหนึ่งคน
    local function create(p)
        if objects[p] then return end
        local o = { d = {} }
        local okD = drawOK and pcall(function()
            o.d.boxOut = newDrawing("Square", { Thickness = 3, Filled = false, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.box = newDrawing("Square", { Thickness = 1, Filled = false, ZIndex = 2, Visible = false })
            o.d.hpBg = newDrawing("Square", { Filled = true, Color = Color3.new(0, 0, 0), ZIndex = 1, Visible = false })
            o.d.hpBar = newDrawing("Square", { Filled = true, ZIndex = 2, Visible = false })
            o.d.name = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.info = newDrawing("Text", { Center = true, Outline = true, ZIndex = 3, Visible = false })
            o.d.tracer = newDrawing("Line", { ZIndex = 1, Visible = false })
        end)
        if drawOK and not okD then
            drawOK = false
            for _, d in pairs(o.d) do pcall(function() d:Remove() end) end
            o.d = {}
            warn("[RVX] ESP: Drawing API ใช้ไม่ได้ -> ใช้ Highlight/ป้ายชื่อแทน")
        end
        objects[p] = o
        if not drawOK or S.RenderMode ~= "Drawing" then ensureInst(o) end
    end

    -- [RVX-SAFE] สร้าง Highlight/Billboard เฉพาะตอนต้องใช้จริง (โหมด Drawing ล้วนไม่แตะ Instance)
    ensureInst = function(o)
        if o.hl then return end
        local bb = Instance.new("BillboardGui")
        bb.AlwaysOnTop = true
        bb.Size = UDim2.fromOffset(190, 34)
        bb.StudsOffset = Vector3.new(0, 3.8, 0)
        bb.Enabled = false
        bb.ResetOnSpawn = false
        bb.Parent = holder
        local tl = Instance.new("TextLabel")
        tl.BackgroundTransparency = 1
        tl.Size = UDim2.fromScale(1, 1)
        tl.Font = Enum.Font.GothamBold
        tl.TextSize = 14
        tl.TextStrokeTransparency = 0
        tl.Text = ""
        tl.Parent = bb
        o.bb, o.tl = bb, tl
        -- [RVX-FIX compat] กรอบ + หลอดเลือด + เส้นโยง แบบไม่ใช้ Drawing (ใช้ได้ทุก executor)
        local bx = Instance.new("BillboardGui")
        bx.AlwaysOnTop = true
        bx.Size = UDim2.new(3.6, 0, 6, 0)
        bx.StudsOffset = Vector3.new(0, -0.2, 0)
        bx.ResetOnSpawn = false
        bx.Enabled = false
        bx.Parent = holder
        local boxF = Instance.new("Frame")
        boxF.BackgroundTransparency = 1
        boxF.Size = UDim2.fromScale(1, 1)
        boxF.Parent = bx
        local boxS = Instance.new("UIStroke")
        boxS.Thickness = 1
        boxS.Parent = boxF
        local hpBg = Instance.new("Frame")
        hpBg.BackgroundColor3 = Color3.new(0, 0, 0)
        hpBg.BorderSizePixel = 0
        hpBg.AnchorPoint = Vector2.new(1, 0)
        hpBg.Position = UDim2.new(0, -3, 0, 0)
        hpBg.Size = UDim2.new(0, 4, 1, 0)
        hpBg.Parent = boxF
        local hpFill = Instance.new("Frame")
        hpFill.BorderSizePixel = 0
        hpFill.AnchorPoint = Vector2.new(0, 1)
        hpFill.Position = UDim2.new(0, 1, 1, -1)
        hpFill.Size = UDim2.new(1, -2, 1, -2)
        hpFill.Parent = hpBg
        o.bx, o.boxS, o.hpBg, o.hpFill = bx, boxS, hpBg, hpFill
        local tr = Instance.new("Frame")
        tr.BorderSizePixel = 0
        tr.AnchorPoint = Vector2.new(0.5, 0.5)
        tr.Visible = false
        tr.Parent = lines
        o.tr = tr
        local hl = Instance.new("Highlight")
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = holder
        o.hl = hl
    end

    -- ซ่อนองค์ประกอบ ESP ทั้งหมดของผู้เล่นหนึ่งคน
    local function hide(o)
        for _, d in pairs(o.d) do d.Visible = false end
        if o.hl then o.hl.Enabled = false end
        if o.bb then o.bb.Enabled = false end
        if o.bx then o.bx.Enabled = false end
        if o.tr then o.tr.Visible = false end
    end

    -- ลบองค์ประกอบ ESP ของผู้เล่นและคืนทรัพยากร
    local function remove(p)
        local o = objects[p]
        if not o then return end
        for _, d in pairs(o.d) do pcall(function() d:Remove() end) end
        if o.hl then pcall(function() o.hl:Destroy() end) end
        if o.bb then pcall(function() o.bb:Destroy() end) end
        if o.bx then pcall(function() o.bx:Destroy() end) end
        if o.tr then pcall(function() o.tr:Destroy() end) end
        objects[p] = nil
    end

    -- ตรวจว่าเป็นผู้เล่นทีมเดียวกันหรือไม่
    local function isAlly(p)
        return lp.Team ~= nil and p.Team == lp.Team
    end

    -- เลือกสีของผู้เล่นตามโหมดสีที่ตั้งไว้
    local function colorOf(p)
        if S.ColorMode == "สีเดียว" then
            return S.SingleColor
        elseif S.ColorMode == "ศัตรู / ฝ่ายเดียวกัน" or S.ColorMode == "ศัตรู-พวกเดียวกัน" then
            return isAlly(p) and S.AllyColor or S.EnemyColor
        end
        if p.Team then return p.Team.TeamColor.Color end
        return S.NeutralColor
    end

    -- สรุปทีม: "ชื่อทีม: N คน" (+ ชื่อผู้เล่น)
    local function S_TeamSummary()
        local groups, order = {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            local key = p.Team and p.Team.Name or "ไม่มีทีม"
            if not groups[key] then groups[key] = {} order[#order + 1] = key end
            local g = groups[key]
            g[#g + 1] = p.DisplayName
        end
        table.sort(order)
        local lines = {}
        for _, k in ipairs(order) do
            local g = groups[k]
            local names = table.concat(g, ", ", 1, math.min(#g, 8))
            if #g > 8 then names ..= " ..." end
            lines[#lines + 1] = string.format("%s (%d): %s", k, #g, names)
        end
        return table.concat(lines, "\n")
    end

    -- ===== ฟังก์ชันเสริม =====
    local lightBackup
    -- เปิดหรือปิดโหมดสว่างเต็มที่ โดยสำรองและคืนค่าแสงเดิม
    local function setFullbright(on)
        if on and not lightBackup then
            lightBackup = {}
            for _, k in ipairs({ "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "Ambient", "OutdoorAmbient" }) do
                local ok, v = pcall(function() return Lighting[k] end)
                if ok then lightBackup[k] = v end
            end
        elseif not on and lightBackup then
            for k, v in pairs(lightBackup) do pcall(function() Lighting[k] = v end) end
            lightBackup = nil
        end
    end

    -- กำหนดค่าแสงของฉากให้สว่างสูงสุด
    local function applyFullbright()
        -- ตั้งค่าคุณสมบัติของ Lighting อย่างปลอดภัย
        local function set(k, v) pcall(function() Lighting[k] = v end) end
        set("Brightness", 2)
        set("ClockTime", 14)
        set("FogEnd", 1e6)
        set("GlobalShadows", false)
        set("Ambient", Color3.new(1, 1, 1))
        set("OutdoorAmbient", Color3.new(1, 1, 1))
    end

    conns[#conns + 1] = UIS.JumpRequest:Connect(function()
        if not (alive and S.InfJump) then return end
        local c = lp.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)

    conns[#conns + 1] = RunService.Stepped:Connect(function()
        if not (alive and S.Noclip) then return end
        local c = lp.Character
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end)

    -- ===== วาด ESP ทุกเฟรม =====
    local function update(p, o, cam)
        local char = p.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not (S.Enabled and hum and root and hum.Health > 0) or (not S.ShowAllies and isAlly(p)) then
            return hide(o)
        end
        local dist = (cam.CFrame.Position - root.Position).Magnitude
        if dist > S.MaxDistance then return hide(o) end

        local col = colorOf(p)

        local useDraw = drawOK and S.RenderMode == "Drawing"
        if not useDraw then
            ensureInst(o)
            for _, dd in pairs(o.d) do dd.Visible = false end
        elseif o.bb then
            o.bb.Enabled = false
            o.bx.Enabled = false
            o.tr.Visible = false
        end

        -- Chams (ถ้าไม่ได้ใช้ Drawing บังคับเปิดเป็นตัวแสดงหลัก)
        if S.Chams or not useDraw then
            ensureInst(o)
            if o.hl.Adornee ~= char then o.hl.Adornee = char end
            o.hl.FillColor = col
            o.hl.OutlineColor = col
            o.hl.FillTransparency = S.FillTransparency
            o.hl.OutlineTransparency = S.OutlineTransparency
            o.hl.Enabled = true
        elseif o.hl then
            o.hl.Enabled = false
        end

        if not useDraw then
            local parts = {}
            if S.Name then parts[#parts + 1] = p.DisplayName end
            local info = {}
            if S.Distance then info[#info + 1] = string.format("%dm", math.floor(dist)) end
            if S.Health then info[#info + 1] = string.format("HP %d", math.floor(hum.Health)) end
            if #info > 0 then parts[#parts + 1] = table.concat(info, " | ") end
            o.bb.Adornee = root
            o.tl.Text = table.concat(parts, "\n")
            o.tl.TextColor3 = col
            o.tl.TextSize = S.TextSize
            o.bb.Enabled = #parts > 0
            -- กรอบ + หลอดเลือด
            o.bx.Adornee = root
            o.bx.Enabled = S.Box or S.HealthBar
            o.boxS.Enabled = S.Box
            o.boxS.Color = col
            o.boxS.Thickness = S.Thickness
            o.hpBg.Visible = S.HealthBar
            local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            o.hpFill.Size = UDim2.new(1, -2, ratio, -2)
            o.hpFill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 1, 1)
            -- เส้นโยง
            local tp, tOn = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
            if S.Tracer and tOn and tp.Z > 0 then
                local vs = cam.ViewportSize
                local oy = S.TracerOrigin == "บน" and 0 or (S.TracerOrigin == "กลาง" and vs.Y / 2 or vs.Y)
                local a, b = Vector2.new(vs.X / 2, oy), Vector2.new(tp.X, tp.Y)
                local d = b - a
                o.tr.Size = UDim2.fromOffset(d.Magnitude, S.Thickness)
                o.tr.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
                o.tr.Rotation = math.deg(math.atan2(d.Y, d.X))
                o.tr.BackgroundColor3 = col
                o.tr.Visible = true
            else
                o.tr.Visible = false
            end
            return
        end

        local top, topOn = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 2.8, 0))
        local bot = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
        if not topOn or top.Z <= 0 then
            for _, d in pairs(o.d) do d.Visible = false end
            return
        end

        local h = math.abs(bot.Y - top.Y)
        local w = h * 0.55
        local x, y = top.X - w / 2, top.Y
        local d = o.d

        d.boxOut.Visible = S.Box
        d.box.Visible = S.Box
        if S.Box then
            d.boxOut.Position, d.boxOut.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Position, d.box.Size = Vector2.new(x, y), Vector2.new(w, h)
            d.box.Color, d.box.Thickness = col, S.Thickness
        end

        local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.hpBg.Visible = S.HealthBar
        d.hpBar.Visible = S.HealthBar
        if S.HealthBar then
            d.hpBg.Position, d.hpBg.Size = Vector2.new(x - 6, y - 1), Vector2.new(4, h + 2)
            d.hpBar.Position = Vector2.new(x - 5, y + h * (1 - ratio))
            d.hpBar.Size = Vector2.new(2, h * ratio)
            d.hpBar.Color = Color3.fromHSV(ratio * 0.33, 1, 1)
        end

        d.name.Visible = S.Name
        if S.Name then
            d.name.Text = p.DisplayName
            d.name.Size, d.name.Color = S.TextSize, col
            d.name.Position = Vector2.new(top.X, y - S.TextSize - 3)
        end

        local parts = {}
        if S.Distance then parts[#parts + 1] = string.format("%dm", math.floor(dist)) end
        if S.Health then parts[#parts + 1] = string.format("HP %d", math.floor(hum.Health)) end
        d.info.Visible = #parts > 0
        if #parts > 0 then
            d.info.Text = table.concat(parts, " | ")
            d.info.Size, d.info.Color = S.TextSize - 1, col
            d.info.Position = Vector2.new(top.X, y + h + 2)
        end

        d.tracer.Visible = S.Tracer
        if S.Tracer then
            local vs = cam.ViewportSize
            local oy = S.TracerOrigin == "บน" and 0 or (S.TracerOrigin == "กลาง" and vs.Y / 2 or vs.Y)
            d.tracer.From = Vector2.new(vs.X / 2, oy)
            d.tracer.To = Vector2.new(top.X, y + h)
            d.tracer.Color, d.tracer.Thickness = col, S.Thickness
        end
    end

    conns[#conns + 1] = RunService.RenderStepped:Connect(function()
        if not alive then return end
        -- ถ้ามีรอบใหม่ถูกโหลดทับ รอบนี้ปิดตัวเอง (กันป้าย/เส้นซ้อนกัน)
        if ((getgenv and getgenv()) or _G).RVX_ESPGen ~= myGen then
            if api and api.Destroy then pcall(api.Destroy) end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local okC, errC = pcall(create, p)
                if not okC and lastErr ~= tostring(errC) then
                    lastErr = tostring(errC)
                    warn("[RVX] ESP create error:", errC)
                end
            end
        end
        for p, o in pairs(objects) do
            if p.Parent == nil then
                remove(p)
            else
                local ok, err = pcall(update, p, o, cam)
                if not ok then
                    hide(o)
                    if lastErr ~= tostring(err) then
                        lastErr = tostring(err)
                        warn("[RVX] ESP update error:", err)
                    end
                end
            end
        end

        pcall(function()
            if S.Fullbright then
                setFullbright(true)
                applyFullbright()
            elseif lightBackup then
                setFullbright(false)
            end
        end)
        if S.FOVOn then cam.FieldOfView = S.FOV end
        if S.SpeedOn then
            local c = lp.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = S.Speed end
        end
    end)

    conns[#conns + 1] = Players.PlayerRemoving:Connect(remove)

    api = { S = S, hasDrawing = hasDrawing, DrawOK = function() return drawOK end, TeamSummary = S_TeamSummary }
    -- ยกเลิกการทำงานของ ESP และล้างการเชื่อมต่อกับองค์ประกอบทั้งหมด
    function api.Destroy()
        alive = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        for p in pairs(objects) do remove(p) end
        setFullbright(false)
        pcall(function() holder:Destroy() end)
        pcall(function() lines:Destroy() end)
    end
    do
        local G1 = (getgenv and getgenv()) or _G
        G1.RVX_ESPDestroy = api.Destroy
    end
    return api
end

-- ============================================================
-- สร้างแท็บ ESP ใน WindUI (คืนฟังก์ชัน cleanup)
-- ============================================================
-- สร้างแท็บตั้งค่า ESP และการล็อคเป้าใน UI
local function BuildESPTab(Window, WindUI, Parent, Notify)
    -- [REMOVED] แท็บ "การมองเห็น" (ESP) ถูกเอาออกแล้ว: เหลือเอนจินเบื้องหลังไว้ให้ส่วน "ภาพและมุมมอง" (Fullbright / FOV) ในแท็บผู้เล่นเท่านั้น
    local okEsp, esp = pcall(CreateESP)
    if not okEsp then
        warn("[RVX] ESP error:", esp)
        return function() end
    end
    local S = esp.S

    -- สร้างสวิตช์ใน UI ที่ผูกกับค่าตั้งของ ESP
    local function toggle(tab, title, desc, key, after)
        tab:Toggle({
            Title = title, Desc = desc, Value = S[key],
            Callback = function(v) S[key] = v if after then after(v) end end,
        })
    end
    -- สร้างแถบเลื่อนใน UI ที่ผูกกับค่าตั้งของ ESP
    local function slider(tab, title, key, min, max, step, desc)
        tab:Slider({
            Title = title, Desc = desc, Step = step or 1,
            Value = { Min = min, Max = max, Default = S[key] },
            Callback = function(v) S[key] = v end,
        })
    end

    local running = true


    -- ส่วน "ภาพและมุมมอง" ถูกเพิ่มเข้าแท็บ ผู้เล่น (เรียกจาก BuildRunTab)
    local function addPlayerVisuals(PTab)
        PTab:Section({ Title = "ภาพและมุมมอง" })
        toggle(PTab, "Fullbright", "เพิ่มความสว่างทั้งแมพ ไม่มีเงามืด", "Fullbright")
        toggle(PTab, "ปรับมุมกล้อง (FOV)", nil, "FOVOn")
        slider(PTab, "ค่ามุมกล้อง (FOV)", "FOV", 40, 120, 1)
    end

    return function()
        running = false
        pcall(esp.Destroy)
    end, addPlayerVisuals
end

-- ============================================================
-- [A] เอนจินวิ่ง / เดินทะลุ (ล็อคหลอดพลังผ่าน upvalue ของ RunSystem)
-- ============================================================
-- สร้างเอนจินวิ่งไม่เหนื่อย โดยอ่านและปรับตัวแปรของสคริปต์วิ่งในเกม
local function CreateRunEngine()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local lp = Players.LocalPlayer
    local E = {}
    local ctx, locked, lockConn, active, abort = nil, false, nil, false, false
    local status = "พร้อมใช้งาน"

    -- คืน Humanoid และตัวละครของผู้เล่น
    local function getHum()
        local c = lp.Character
        return c and c:FindFirstChildOfClass("Humanoid"), c
    end
    -- อ่านค่าหลอดกำลังจาก GUI เป็นเปอร์เซ็นต์
    local function barPct()
        local ok, v = pcall(function()
            return lp.PlayerGui.StaminaGui.StaminaContainer.BarBg.StaminaBar.Size.X.Scale * 100
        end)
        return ok and v or nil
    end

    -- หา upvalue ของ RunSystem (หลอด=#10, วิ่ง=#3, หมดแรง=#5, ฟื้น=#11, ลด=#12)
    local function tryBind()
        local hum = getHum()
        local rs = lp.PlayerGui:FindFirstChild("RunSystem")
        if not (hum and rs and getconnections and debug and debug.getupvalues and debug.setupvalue) then return false end
        local ok, conns = pcall(getconnections, RunService.RenderStepped)
        if not ok then return false end
        for _, c in ipairs(conns) do
            local fn = c.Function
            if fn and (not islclosure or islclosure(fn)) then
                local okE, env = pcall(getfenv, fn)
                if okE and env and env.script == rs then
                    local okU, ups = pcall(debug.getupvalues, fn)
                    if okU and type(ups) == "table" then
                        local pct = barPct()
                        local cands = { 10 }
                        for i, v in pairs(ups) do
                            if type(v) == "number" and v >= 0 and v <= 100 and i ~= 10 then cands[#cands + 1] = i end
                        end
                        for _, i in ipairs(cands) do
                            local v, regen, drain = ups[i], ups[i + 1], ups[i + 2]
                            if type(v) == "number" and type(ups[i - 7]) == "boolean" and type(ups[i - 5]) == "boolean"
                                and (regen == 2.5 or regen == 3.5) and (drain == 1.5 or drain == 0.9)
                                and (pct == nil or math.abs(pct - v) < 3) then
                                ctx = { fn = fn, hum = hum, rs = rs, s = i, run = i - 7, exh = i - 5, drain = i + 2 }
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end
    -- ตรวจว่ายังผูกกับสคริปต์วิ่งของเกมอยู่ (หากหลุดจะพยายามผูกใหม่)
    local function bound()
        if ctx and ctx.hum == getHum() and ctx.rs.Parent then return true end
        ctx = nil
        return tryBind()
    end
    -- อ่านค่า upvalue ลำดับที่กำหนด
    local function up(i)
        local ok, a, b = pcall(debug.getupvalue, ctx.fn, i)
        if not ok then return nil end
        if b ~= nil then return b end
        return a
    end
    -- ตั้งค่า upvalue ลำดับที่กำหนด
    local function setUp(i, v) return pcall(debug.setupvalue, ctx.fn, i, v) end

    -- ตรวจว่าเกมบล็อกหลอดกำลังอยู่หรือไม่
    local function blocked()
        local rs = lp.PlayerGui:FindFirstChild("RunSystem")
        return rs ~= nil and rs:GetAttribute("BlockStamina") == true
    end
    -- อ่านค่าหลอดกำลังปัจจุบัน
    local function getStamina() if bound() then return up(ctx.s) end end
    -- ตรวจว่าตัวละครอยู่ในสถานะหมดแรงหรือไม่
    local function exhausted() return bound() and up(ctx.exh) == true end

    -- เปิดหรือปิดการวิ่ง พร้อมปรับความเร็วเดิน
    local function setRun(on)
        if not bound() then return false end
        if on then
            if blocked() or exhausted() or (up(ctx.s) or 0) <= 0 then return false end
            setUp(ctx.run, true)
            ctx.hum.WalkSpeed = (up(ctx.drain) == 0.9) and 22 or 18
            return true
        elseif up(ctx.run) then
            setUp(ctx.run, false)
            ctx.hum.WalkSpeed = 8
        end
        return true
    end

    -- ล็อกหลอดกำลังให้เต็มและยกเลิกสถานะหมดแรงทุกเฟรม
    function E.Lock(on)
        locked = on and true or false
        if lockConn then lockConn:Disconnect() lockConn = nil end
        if not locked then return end
        lockConn = RunService.Heartbeat:Connect(function()
            if not bound() then return end
            local v = up(ctx.s)
            if type(v) == "number" and v < 100 then setUp(ctx.s, 100) end
            if up(ctx.exh) == true then setUp(ctx.exh, false) end
        end)
    end
    -- ตรวจว่าผูกกับสคริปต์วิ่งของเกมสำเร็จหรือไม่
    function E.IsBound() return bound() end
    -- เปิดหรือปิดการวิ่ง
    function E.SetRun(on) return setRun(on) end
    -- คืนค่าหลอดกำลังปัจจุบัน
    function E.Stamina() return getStamina() end

    -- สั่งหยุดการเดินที่กำลังทำงานอยู่
    function E.Stop() abort = true end
    -- คืนข้อความสถานะปัจจุบัน
    function E.Status() return status end

    -- เดินทะลุตรงไปจุดหมาย: วิ่งเมื่อหลอดพอ / หลอดต่ำ (<=18) เดินแทน จนฟื้นถึง 55 แล้ววิ่งต่อ
    function E.Go(target, stopDist)
        stopDist = stopDist or 3
        if active then return false end
        local hum, char = getHum()
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) then return false end
        active, abort = true, false
        bound()

        local saved = {}
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then saved[p] = p.CanCollide end
        end
        local step = RunService.Stepped:Connect(function()
            for p in pairs(saved) do if p.Parent then p.CanCollide = false end end
        end)

        local d0 = Vector3.new(target.X - hrp.Position.X, 0, target.Z - hrp.Position.Z).Magnitude
        local timeout = d0 / 8 + 10
        local t0, reached, running = os.clock(), false, true
        local prev = hrp.Position

        while not abort do
            hum, char = getHum()
            hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not (hum and hrp) or hum.Health <= 0 then break end
            local pos = hrp.Position
            local d = target - pos
            local flat = Vector3.new(d.X, 0, d.Z)
            if flat.Magnitude <= stopDist then reached = true break end
            if os.clock() - t0 > timeout then status = "หมดเวลา" break end
            -- โดนเซิร์ฟเวอร์ดึงกลับ -> หยุด
            if (pos - prev).Magnitude > 7 and (target - pos).Magnitude > (target - prev).Magnitude + 5 then
                status = "ถูกดึงกลับ ระบบหยุดเดินทะลุ"
                break
            end
            prev = pos

            local s = getStamina()
            if locked or s == nil then running = true
            elseif running and (s <= 18 or exhausted()) then running = false
            elseif not running and s >= 55 then running = true end
            setRun(running)
            status = string.format("%s เหลืออีก %.0f", running and "กำลังวิ่งทะลุ" or "กำลังเดินทะลุ (พลังงานต่ำ)", flat.Magnitude)

            hum:MoveTo(pos + flat.Unit * 40 + Vector3.new(0, d.Y, 0))
            task.wait()
        end

        local h, c = getHum()
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if h and r then pcall(function() h:MoveTo(r.Position) end) end
        step:Disconnect()
        for p, v in pairs(saved) do if p.Parent then p.CanCollide = v end end
        if not locked then setRun(false) end
        active = false
        if reached then status = "ถึงจุดหมายแล้ว" elseif abort then status = "หยุดทำงานแล้ว" end
        return reached
    end

    -- หยุดการทำงานและปลดล็อกหลอดกำลัง
    function E.Destroy()
        abort = true
        E.Lock(false)
    end
    return E
end

-- สร้างแท็บวิ่งใน UI
local function BuildRunTab(Parent, Notify, eng, addVisuals)
    local Tab = Parent:Tab({ Title = "ผู้เล่น", Icon = "user" })

    Tab:Section({ Title = "การเคลื่อนที่" })
    Tab:Toggle({
        Title = "วิ่งไม่จำกัดพลังงาน",
        Desc = "คงค่าพลังงานการวิ่งไว้ ไม่ให้ลดลงขณะวิ่ง",
        Value = false,
        Callback = function(v)
            eng.Lock(v)
        end,
    })
    if addVisuals then pcall(addVisuals, Tab) end

    return function()
        pcall(eng.Destroy)
    end
end

-- ============================================================
-- ออโต้งานก่อสร้าง (ตอกตะปู 22 จุด) : เดินหาจุดว่าง -> กดค้าง -> เล่นมินิเกมผ่าน UI ของเกมเอง
-- ไม่ส่ง MiniGameInput / MiniGameDone เอง (เกมเป็นคนส่งเองจากการกดปุ่มจริงบน UI)
-- deps.on(key) / deps.turnOff() / deps.notify(t, msg) / deps.run (เอนจินวิ่ง ไม่บังคับ)
-- ล็อกไฟล์: construction_auto_log.txt
-- ============================================================
-- สร้างเอนจินออโต้ฟาร์มงานก่อสร้าง (ตอกตะปู เชื่อม เจาะ)
local function CreateConstructionEngine(deps)
    local Players = game:GetService("Players")
    local RS = game:GetService("ReplicatedStorage")
    local PPS = game:GetService("ProximityPromptService")
    local PathfindingService = game:GetService("PathfindingService")
    local RunService = game:GetService("RunService")
    local GuiService = game:GetService("GuiService")
    local VIM
    do
        local okV, svc = pcall(function() return game:GetService("VirtualInputManager") end)
        if okV then VIM = svc end
    end
    local lp = Players.LocalPlayer
    local on, turnOff, notify, runEng = deps.on, deps.turnOff, deps.notify, deps.run

    local CFG = {
        LogFile = "construction_auto_log.txt",
        CollectEveryJobs = 3,
        MaxFails = 8,          -- พลาดติดกันเท่านี้ครั้ง -> ปิดออโต้เอง
        HireMaxFails = 3,
        SiteCooldown = 6,      -- วินาที: พักจุดที่เพิ่งทำเสร็จ กันวนทำจุดเดิม
        BlockTime = 25,        -- วินาที: พักจุดที่ไปไม่ถึง/ใช้ไม่ได้
        WalkTimeout = 20,
        MiniTimeout = 18,        -- LoadBar ของเกมนับ 15 วิ
        ClickGap = 0.1,        -- ช่องว่างขั้นต่ำระหว่างการกดปุ่มมินิเกม
    }
    local RADII = { 2, 1.2, 3 }

    local running, manual, ready = true, false, false
    local statusText = "รอโหลดข้อมูลเกม"
    local cons, mgui, gui
    local conns = {}
    local state = {
        employed = false, earnings = 0, jobs = 0,
        miniCount = 0, miniSite = nil, miniDone = 0, triggered = 0, loadStart = 0,
        openGui = nil, zoneWarn = false, lastNotif = "",
        bySpot = {}, orderKnown = false, hired = nil, order = nil, goCount = 0, goAt = 0,
    }
    local siteBlock = setmetatable({}, { __mode = "k" }) -- prompt -> เวลาที่หมดโทษ
    local lastDone = setmetatable({}, { __mode = "k" })  -- prompt -> เวลาที่ทำเสร็จล่าสุด
    local diagDumped = false
    local sprinting = true

    -- ตรวจว่าระบบยังทำงานอยู่ (เปิดออโต้หรือถูกสั่งด้วยตนเอง)
    local function alive() return running and (manual or on("ConstFarm")) end

    pcall(writefile, CFG.LogFile, "")
    -- บันทึกข้อความลงล็อก และแจ้ง NavAssist เมื่อระบบเดินรายงานว่าติดหรือเดินวน
    local function log(...)
        local a = table.pack(...)
        -- [HIT-HOOK] ระบบเดินรายงานว่าติด/หลบสิ่งกีดขวาง -> บอก NavAssist ให้สลับแผนสำรองทันที
        if (a[1] == "nav" or a[1] == "nav2") and type(a[2]) == "string"
            and (a[2]:find("ติด", 1, true) or a[2]:find("หลบ", 1, true) or a[2]:find("เดินวน", 1, true) or a[2]:find("ไม่คืบหน้า", 1, true)) then
            NavHitStamp = os.clock()
        end
        local p = {}
        for i = 1, a.n do p[i] = tostring(a[i]) end
        local line = string.format("[%0.1f] %s", os.clock(), table.concat(p, " | "))
        if appendfile then pcall(appendfile, CFG.LogFile, line .. "\n") end
    end

    -- ===== ตัวช่วย =====
    -- รอจนเงื่อนไขเป็นจริงหรือหมดเวลา คืน true เมื่อเงื่อนไขสำเร็จ
    local function waitFor(cond, timeout)
        local t0 = os.clock()
        while os.clock() - t0 < timeout do
            if not alive() then return false end
            if cond() then return true end
            task.wait(0.05)
        end
        return false
    end

    -- เรียกใช้การเชื่อมต่อทั้งหมดของสัญญาณที่กำหนด เพื่อจำลองการกดปุ่ม
    local function fire(signal)
        if not getconnections then return false end
        local ok, list = pcall(getconnections, signal)
        if not ok then return false end
        local n = 0
        for _, c in ipairs(list) do
            pcall(function() c:Fire() end)
            n += 1
        end
        return n > 0
    end

    -- คืน Humanoid และ HumanoidRootPart ของตัวละครที่ยังมีชีวิต
    local function getChar()
        local c = lp.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 then return hum, root end
    end

    -- คำนวณระยะห่างบนระนาบแนวราบ
    local function flatDist(a, b)
        return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
    end

    -- คืนตำแหน่งในโลกของวัตถุ (Part, Attachment หรือ Model)
    local function posOf(inst)
        if not inst then return nil end
        if inst:IsA("BasePart") then return inst.Position end
        if inst:IsA("Attachment") then return inst.WorldPosition end
        if inst:IsA("Model") then return inst:GetPivot().Position end
    end
    -- คืนตำแหน่งของ ProximityPrompt จากวัตถุแม่
    local function promptPos(p)
        return posOf(p.Parent) or posOf(p:FindFirstAncestorOfClass("Model"))
    end

    -- หยุดการเคลื่อนที่ของตัวละคร
    local function stopMoving()
        local h, r = getChar()
        if h and r then pcall(function() h:MoveTo(r.Position) end) end
    end

    -- หันตัวละครไปทางตำแหน่งที่กำหนด
    local function faceTo(pos)
        local _, root = getChar()
        if root then
            pcall(function()
                root.CFrame = CFrame.lookAt(root.Position, Vector3.new(pos.X, root.Position.Y, pos.Z))
            end)
        end
    end

    -- เปิดหรือปิดการวิ่งผ่านเอนจินวิ่ง (หากมี)
    local function runSet(v)
        if runEng and runEng.SetRun then pcall(runEng.SetRun, v) end
    end
    -- ควบคุมการวิ่งตามระยะทางและหลอดกำลัง
    local function sprintTick(dist)
        if not (runEng and runEng.Stamina) then return end
        if dist < 15 then runSet(false) return end
        local okS, s = pcall(runEng.Stamina)
        if not okS or type(s) ~= "number" then return end -- ผูกระบบวิ่งไม่ได้ -> เดินปกติ
        if sprinting and s <= 18 then sprinting = false
        elseif not sprinting and s >= 55 then sprinting = true end
        runSet(sprinting)
    end

    -- ===== [NEW-MAP 2026-12-06] จุดงานก่อสร้างแบบใหม่ =====
    -- แมพใหม่: Workspace.BuildJobPreviewSite.<ชนิด>_<จุด>.PromptHolder.ProximityPrompt
    --   ชนิด: mix(ผสมปูน) paint(ทาสี) brick(ก่ออิฐ) nail(ตะปู) weld(เชื่อม) drill(เจาะ)
    -- ใบงานมาจาก Remote ReplicatedStorage.Job.Construction.CrewState ("state" = รายการงานในใบงาน / "go" = เริ่มมินิเกม)
    local KIND_KEY = {
        mix = "ConstMix", paint = "ConstPaint", brick = "ConstBrick",
        nail = "ConstNail", weld = "ConstWeld", drill = "ConstDrill",
    }
    -- ชนิดที่ออโต้เล่นได้ (ครบทั้ง 6 ชนิด)
    local SUPPORTED = { mix = true, paint = true, brick = true, nail = true, weld = true, drill = true }

    local function siteFolder()
        return workspace:FindFirstChild("BuildJobPreviewSite")
    end

    -- รวบรวมจุดงานทั้งหมดในแมพใหม่
    local function allSites()
        local list = {}
        local f = siteFolder()
        if not f then return list end
        for _, m in ipairs(f:GetChildren()) do
            local kind, spot = m.Name:match("^(%a+)_(.+)$")
            if kind and KIND_KEY[kind] then
                local ph = m:FindFirstChild("PromptHolder")
                local prompt = (ph and ph:FindFirstChildWhichIsA("ProximityPrompt", true))
                    or m:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt then
                    local pos = promptPos(prompt) or posOf(m)
                    if pos then
                        list[#list + 1] = { prompt = prompt, pos = pos, kind = kind, spot = spot, model = m }
                    end
                end
            end
        end
        return list
    end

    -- จุดที่ทำได้ตอนนี้ เรียงจากใกล้ไปไกล (จุดที่เพิ่งทำเสร็จถูกถ่วงให้ไปท้ายแถว)
    -- ถ้าอ่านใบงานจากเซิร์ฟเวอร์ได้แล้ว: ทำเฉพาะจุดที่ยังไม่เสร็จและไม่มีคนอื่นกำลังทำอยู่
    local function candidates()
        local _, root = getChar()
        local list = {}
        if not root then return list end
        local now = os.clock()
        local haveTasks = next(state.bySpot) ~= nil
        if state.orderKnown and not haveTasks then return list end -- ไม่มีใบงาน รอใบใหม่
        for _, s in ipairs(allSites()) do
            local p = s.prompt
            local usable
            if haveTasks then
                local t = state.bySpot[s.spot]
                usable = t ~= nil and not t.done and (t.busy == nil or t.busy == lp.UserId)
            else
                usable = p.Enabled
            end
            if usable and SUPPORTED[s.kind] and on(KIND_KEY[s.kind]) and (siteBlock[p] or 0) < now then
                local cost = (root.Position - s.pos).Magnitude
                if (lastDone[p] or -1e9) + CFG.SiteCooldown > now then cost += 500 end
                s.cost = cost
                list[#list + 1] = s
            end
        end
        table.sort(list, function(a, b) return a.cost < b.cost end)
        return list
    end

    -- อ่านข้อมูลจาก CrewState (ใช้ในตอนผูกสัญญาณ)
    local function onCrewState(kind, data, ...)
        if kind == "state" and type(data) == "table" then
            state.orderKnown = true
            state.hired = data.hired
            if data.hired ~= nil then state.employed = (data.hired == true) end
            local by = {}
            local o = data.order
            if type(o) == "table" and type(o.tasks) == "table" then
                for _, t in pairs(o.tasks) do
                    if type(t) == "table" and t.spot ~= nil then by[tostring(t.spot)] = t end
                end
            end
            state.bySpot = by
            state.order = o
        elseif kind == "go" then
            state.goCount += 1
            state.goAt = os.clock()
            log("CrewState", "go", tostring(data))
        end
    end

    -- ===== เดิน =====
    -- ปรับตำแหน่งเป้าหมายให้อยู่ที่ระดับพื้น
    local function groundGoal(pos)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character }
        local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -40, 0), rp)
        if hit then return hit.Position + Vector3.new(0, 3, 0) end
        return pos
    end

    -- ===== นำทางแบบเดียวกับออโต้ก่อสร้าง: Pathfinding + กระโดดข้ามของเตี้ย + ถอยหลบเมื่อติด + เดินวนก็ยอมแพ้ =====
    -- สร้างพารามิเตอร์ Raycast ที่ละเว้นตัวละครของผู้เล่น
    local function rayParams()
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character }
        return rp
    end

    local liveDraw = function() end -- ถูกตั้งเป็น NavAssist.live หลังสร้าง NavAssist
    local unstick
    -- เดินเข้าหาเป้าหมายโดยตรงและเบี่ยงเมื่อมีสิ่งกีดขวาง (ใช้เมื่อไม่มีเส้นทาง)
    local function steerTo(goal, tol, secs)
        local t0 = os.clock()
        local rp = rayParams()
        local sLastP, sLastT, sStuck = nil, os.clock(), 0
        while alive() and os.clock() - t0 < secs do
            local hum, root = getChar()
            if not hum then return end
            local d = flatDist(root.Position, goal)
            if d <= tol then return end
            sprintTick(d)
            if os.clock() - sLastT > 0.6 then
                if sLastP and flatDist(root.Position, sLastP) < 0.4 then
                    sStuck += 1
                    unstick(hum, root, goal, math.min(2 + sStuck, 4))
                end
                sLastP, sLastT = root.Position, os.clock()
            end
            local dir = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
            if dir.Magnitude < 0.05 then return end
            dir = dir.Unit
            local origin = root.Position - Vector3.new(0, 1, 0)
            local chosen = dir
            for _, ang in ipairs({ 0, 40, -40, 80, -80, 130, -130 }) do
                local try = CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(dir)
                if not workspace:Raycast(origin, try * 5, rp) then chosen = try break end
            end
            hum:MoveTo(root.Position + chosen * 6)
            task.wait(0.1)
        end
    end

    local lastJump = 0
    -- กระโดดอัตโนมัติเมื่อตรวจพบสิ่งกีดขวางด้านหน้า (เว้นระยะอย่างน้อย 0.5 วินาที)
    local function autoJump(hum, r, toward)
        if os.clock() - lastJump < 0.5 then return end
        local md = hum.MoveDirection
        local dir
        if md.Magnitude > 0.1 then
            dir = Vector3.new(md.X, 0, md.Z).Unit
        elseif toward then
            local v = Vector3.new(toward.X - r.Position.X, 0, toward.Z - r.Position.Z)
            if v.Magnitude > 0.1 then dir = v.Unit end
        end
        if not dir then return end
        local rp = rayParams()
        local lowO = r.Position - Vector3.new(0, 2.2, 0)
        local highO = r.Position + Vector3.new(0, 2.5, 0)
        for _, ang in ipairs({ 0, 25, -25 }) do
            local dv = CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(dir)
            if workspace:Raycast(lowO, dv * 3.5, rp) and not workspace:Raycast(highO, dv * 3.5, rp) then
                hum.Jump = true
                lastJump = os.clock()
                return
            end
        end
    end

    -- ถอยออกจากจุดที่ติดไปยังทิศที่โล่ง ยิ่งติดซ้ำยิ่งถอยไกล
    unstick = function(hum, r, toward, level)
        local rp = rayParams()
        local d = Vector3.new(toward.X - r.Position.X, 0, toward.Z - r.Position.Z)
        d = d.Magnitude > 0.1 and d.Unit or r.CFrame.LookVector
        local right = Vector3.new(-d.Z, 0, d.X)
        local dist = level >= 4 and 7 or (level >= 3 and 5.5 or 4)
        local cands = { right, -right, -d, (right - d).Unit, (-right - d).Unit }
        if math.random() < 0.5 then cands[1], cands[2] = cands[2], cands[1] end
        local pick
        for _, cd in ipairs(cands) do
            if not workspace:Raycast(r.Position - Vector3.new(0, 2, 0), cd * (dist + 1), rp)
                and not workspace:Raycast(r.Position, cd * (dist + 1), rp) then
                pick = cd
                break
            end
        end
        -- [CORNER-ESCAPE] เลือกทิศที่โล่งจริงที่สุดแทนการเดาซ้ายขวา (ติดมุมสองด้านจะไม่ถอยเข้ากำแพงอีก)
        local od, ofree = bestOpenDirection(r, toward, 12)
        if od then
            pick = od
            dist = math.clamp((ofree or dist) - 2, dist, 9)
        end
        pick = pick or -d
        log("nav", "หลบสิ่งกีดขวาง ระดับ", level)
        hum.Jump = true
        hum:MoveTo(r.Position + pick * dist)
        local t0, p0 = os.clock(), r.Position
        while alive() and os.clock() - t0 < 0.9 and flatDist(r.Position, p0) < dist * 0.7 do task.wait(0.05) end
    end

    -- ระบบนำทางเดิม (ใช้เป็นระบบสำรองเมื่อระบบนำทางใหม่เกิดข้อผิดพลาด)
    local function navigateLegacy(goal, tol, timeout, assist, isDone)
        tol = tol or 2
        -- ตรวจว่าตัวละครถึงเป้าหมายแล้วหรือไม่
        local function reached(pos)
            if isDone then return isDone(pos) end
            return flatDist(pos, goal) <= tol
        end
        timeout = timeout or 40
        local t0 = os.clock()
        local attempt = 0
        local anchorP, anchorT = nil, os.clock()
        local stuckN, stuckAnchor, circleN, noPathN = 0, nil, 0, 0
        -- ตรวจว่าตัวละครวนอยู่บริเวณเดิมนานเกิน 4 วินาทีหรือไม่
        local function circling(pos)
            if not anchorP or flatDist(pos, anchorP) > 3 then anchorP, anchorT = pos, os.clock() return false end
            return assist and os.clock() - anchorT > 4
        end
        while alive() and os.clock() - t0 < timeout do
            local hum, root = getChar()
            if not hum then return false end
            if reached(root.Position) then return true end
            pcall(function() hum.AutoJumpEnabled = true end)
            attempt += 1

            local path = PathfindingService:CreatePath({
                AgentRadius = RADII[(attempt - 1) % #RADII + 1],
                AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
            })
            local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
            if assist then
                log("nav", "path", ok and tostring(path.Status) or "error", "ครั้งที่", attempt,
                    "เหลือ", string.format("%.1f", flatDist(root.Position, goal)))
            end
            local replan, giveUp = false, false

            if ok and path.Status == Enum.PathStatus.Success then
                noPathN = 0
                local blocked = false
                local conn = path.Blocked:Connect(function() blocked = true end)
                local wps = path:GetWaypoints()
                pcall(liveDraw, wps)
                for i = 2, #wps do
                    if not alive() or blocked then break end
                    local wp = wps[i]
                    if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
                    hum:MoveTo(wp.Position)
                    local tw, lastP, lastT = os.clock(), root.Position, os.clock()
                    while alive() and not blocked and os.clock() - tw < 3 do
                        local _, r = getChar()
                        if not r then break end
                        sprintTick(flatDist(r.Position, goal))
                        autoJump(hum, r, wp.Position)
                        if circling(r.Position) then
                            circleN += 1
                            if circleN >= 2 then
                                log("nav", "เดินวนไม่เข้าใกล้เป้าหมาย -> ยอมแพ้จุดนี้", string.format("(%.0f,%.0f)", r.Position.X, r.Position.Z))
                                hum.Jump = true
                                giveUp = true
                                break
                            end
                            log("nav", "เดินวน -> ลองหลบแรง ๆ ก่อน")
                            unstick(hum, r, wp.Position, 4)
                            anchorP = nil
                            replan = true
                            break
                        end
                        if flatDist(r.Position, wp.Position) <= 2.5 then break end
                        if reached(r.Position) then break end
                        if os.clock() - lastT > 0.45 then
                            if flatDist(r.Position, lastP) < 0.25 and flatDist(r.Position, wp.Position) > 2.5 then
                                if not stuckAnchor or flatDist(r.Position, stuckAnchor) > 4 then stuckN = 0 end
                                stuckAnchor = r.Position
                                stuckN += 1
                                log("nav", "ติด ครั้งที่", stuckN, string.format("(%.0f,%.0f)", r.Position.X, r.Position.Z))
                                if stuckN == 1 then
                                    hum.Jump = true
                                    hum:MoveTo(wp.Position)
                                else
                                    unstick(hum, r, wp.Position, stuckN)
                                    replan = true
                                    break
                                end
                            end
                            lastP, lastT = r.Position, os.clock()
                        end
                        task.wait(0.05)
                    end
                    if replan or giveUp then break end
                    local _, r = getChar()
                    if r and reached(r.Position) then break end
                end
                conn:Disconnect()
                if giveUp then runSet(false) return false end
                if blocked then log("nav", "เส้นทางถูกขวาง -> คำนวณใหม่") end
            else
                noPathN += 1
                log("nav", "หาเส้นทางไม่ได้ ครั้งที่", attempt)
                if noPathN >= 2 then
                    stopMoving()
                    runSet(false)
                    return false
                end
                steerTo(goal, isDone and 1.5 or tol, 1.5)
            end
        end
        runSet(false)
        local _, root = getChar()
        return root ~= nil and reached(root.Position)
    end

    -- ===== [RVX-PATCH smart-nav] ระบบเดินแบบฉลาด =====
    -- 1) Pathfinding วางเส้นทางหลัก  2) มองหน้าด้วย Blockcast ขนาดตัวจริง (ไม่ใช่เส้นเดียว) เห็นของที่แผนที่นำทางไม่รู้
    -- 3) เจอของขวางก็เลี้ยวเลี่ยง/ไถลตามกำแพง/กระโดดข้ามของเตี้ย  4) ติดแล้วไล่ระดับ: กระโดด > ไถล > ถอย+วางใหม่ > เปลี่ยนรัศมี
    -- 5) จำจุดที่เคยติด + ทำเครื่องหมายสิ่งกีดขวางให้ Pathfinding เลี่ยง  6) ถ้าไม่คืบหน้าจริงจะยอมแพ้ ไม่ชนกำแพงซ้ำไปเรื่อย ๆ
    local BODY = Vector3.new(2.6, 4.2, 2.6)

    -- ยิงทดสอบด้านหน้าด้วยขนาดตัว: ข้ามของที่ชนไม่ได้ (CanCollide=false) และตัวผู้เล่นคนอื่น
    local function castSolid(origin, dir, dist)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        local ign = { lp.Character }
        rp.FilterDescendantsInstances = ign
        for _ = 1, 4 do
            local res
            local ok = pcall(function() res = workspace:Blockcast(CFrame.new(origin), BODY, dir * dist, rp) end)
            if not ok then res = workspace:Raycast(origin, dir * dist, rp) end
            if not res then return nil end
            local inst = res.Instance
            local m = inst and inst:FindFirstAncestorOfClass("Model")
            local isChar = m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
            if inst and inst.CanCollide and not isChar then return res end
            ign[#ign + 1] = isChar and m or inst
            rp.FilterDescendantsInstances = ign
        end
        return nil
    end

    local badSpots = {}
    local lastHeading = nil
    -- ตรวจว่าตำแหน่งอยู่ใกล้จุดที่เคยติดในช่วงที่ผ่านมาหรือไม่
    local function nearBad(p)
        local now = os.clock()
        for i = #badSpots, 1, -1 do
            local b = badSpots[i]
            if now - b.t > 60 then
                table.remove(badSpots, i)
            elseif flatDist(p, b.p) < 4 then
                return true
            end
        end
        return false
    end

    -- เลือกทิศที่โล่งและใกล้ทิศเป้าหมายที่สุด (ให้คะแนน: ระยะโล่ง + ตรงเป้า + ต่อเนื่อง - เคยติดแถวนั้น)
    local function pickHeading(root, target)
        local d = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
        if d.Magnitude < 0.05 then return nil end
        d = d.Unit
        local origin = root.Position + Vector3.new(0, 0.6, 0)
        local best, bs = nil, -1e9
        for _, ang in ipairs({ 0, 25, -25, 50, -50, 80, -80, 110, -110, 145, -145, 180 }) do
            local dir = CFrame.Angles(0, math.rad(ang), 0):VectorToWorldSpace(d)
            local hit = castSolid(origin, dir, 7)
            local free = hit and hit.Distance or 7
            if free >= 2.2 then
                local sc = free / 7 + dir:Dot(d) * 1.2
                if lastHeading then sc += math.max(dir:Dot(lastHeading), 0) * 0.35 end
                if nearBad(root.Position + dir * 4) then sc -= 1.0 end
                if sc > bs then bs, best = sc, dir end
            end
        end
        lastHeading = best
        return best
    end

    -- ทำเครื่องหมายสิ่งกีดขวางที่ติดจริง ให้ Pathfinding คิดต้นทุนสูงสุด (หมดอายุเองใน 90 วิ)
    local markedParts = {}
    -- ทำเครื่องหมายชิ้นส่วนที่ขวางทาง (ไม่ซ้ำ) จากผลการตรวจชน
    local function markBlocked(res)
        local inst = res and res.Instance
        if not inst or markedParts[inst] or not inst:IsA("BasePart") or inst:IsA("Terrain") then return end
        if res.Normal.Y > 0.3 or inst.Size.Magnitude > 60 then return end
        markedParts[inst] = true
        local ok, m = pcall(function()
            local mod = Instance.new("PathfindingModifier")
            mod.Label = "RVXBlocked"
            mod.PassThrough = false
            mod.Parent = inst
            return mod
        end)
        task.delay(90, function()
            markedParts[inst] = nil
            if ok and m then pcall(function() m:Destroy() end) end
        end)
    end

    -- ระบบนำทางใหม่ ใช้ Pathfinding ร่วมกับการตรวจสิ่งกีดขวางและการเลือกทิศ
    local function navigateSmart(goal, tol, timeout, assist, isDone)
        tol = tol or 2
        timeout = timeout or 40
        local JUMP = Enum.PathWaypointAction.Jump
        -- ตรวจว่าตัวละครถึงเป้าหมายแล้วหรือไม่
        local function reached(pos)
            if isDone then return isDone(pos) end
            return flatDist(pos, goal) <= tol
        end
        local RADS = { 2, 2.8, 1.5, 3.6 }
        local t0 = os.clock()
        local plans, noPathN, noProgN = 0, 0, 0
        lastHeading = nil

        while alive() and os.clock() - t0 < timeout do
            local hum, root = getChar()
            if not hum then return false end
            if reached(root.Position) then runSet(false) return true end
            pcall(function() hum.AutoJumpEnabled = true end)
            plans += 1
            local radius = RADS[(plans - 1) % #RADS + 1]
            local path = PathfindingService:CreatePath({
                AgentRadius = radius, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
                Costs = { RVXBlocked = math.huge },
            })
            local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
            local status = ok and path.Status or nil
            if assist then
                log("nav2", "path", tostring(status), "ครั้งที่", plans, "รัศมี", radius,
                    "เหลือ", string.format("%.1f", flatDist(root.Position, goal)))
            end
            local replan, giveUp = false, false

            if ok and status == Enum.PathStatus.Success then
                noPathN = 0
                local blocked = false
                local conn = path.Blocked:Connect(function() blocked = true end)
                local wps = path:GetWaypoints()
                pcall(liveDraw, wps)
                local idx = 2
                local stuckN = 0
                local lastP, lastT = root.Position, os.clock()
                local lastIdx, lastIdxT = idx, os.clock()

                while alive() and os.clock() - t0 < timeout and idx <= #wps and not blocked do
                    local h, r = getChar()
                    if not h then break end
                    local pos = r.Position
                    if reached(pos) then conn:Disconnect() runSet(false) return true end
                    sprintTick(flatDist(pos, goal))
                    local wp = wps[idx]
                    local dWp = flatDist(pos, wp.Position)
                    if dWp <= 2.4 then
                        idx += 1
                        continue
                    end
                    -- ตัดมุม: ถ้ามองเห็นจุดถัดไปโล่งและไม่ต้องกระโดด ข้ามจุดนี้ไปเลย (เดินลื่นไม่สะดุดทุกจุด)
                    local nxt = wps[idx + 1]
                    if nxt and wp.Action ~= JUMP and dWp < 6 and math.abs(nxt.Position.Y - pos.Y) < 2.5 then
                        local v = Vector3.new(nxt.Position.X - pos.X, 0, nxt.Position.Z - pos.Z)
                        if v.Magnitude > 0.5 and v.Magnitude < 9 and not castSolid(pos + Vector3.new(0, 0.6, 0), v.Unit, v.Magnitude) then
                            idx += 1
                            continue
                        end
                    end
                    if idx ~= lastIdx then lastIdx, lastIdxT = idx, os.clock() end

                    local toWp = Vector3.new(wp.Position.X - pos.X, 0, wp.Position.Z - pos.Z)
                    local dirWp = toWp.Magnitude > 0.05 and toWp.Unit or r.CFrame.LookVector
                    local origin = pos + Vector3.new(0, 0.6, 0)
                    if wp.Action == JUMP and dWp < 4.5 then h.Jump = true end
                    local ahead = castSolid(origin, dirWp, math.min(dWp, 4) + 1)
                    if ahead and wp.Action ~= JUMP then
                        autoJump(h, r, wp.Position)
                        local hd = pickHeading(r, wp.Position)
                        if hd then h:MoveTo(pos + hd * 5) else h:MoveTo(wp.Position) end
                    else
                        lastHeading = nil
                        autoJump(h, r, wp.Position)
                        h:MoveTo(wp.Position)
                    end

                    local now = os.clock()
                    if now - lastT > 0.45 then
                        local moved = flatDist(pos, lastP)
                        if moved < 0.3 and dWp > 2.4 then
                            stuckN += 1
                            badSpots[#badSpots + 1] = { p = pos, t = now }
                            if #badSpots > 30 then table.remove(badSpots, 1) end
                            log("nav2", "ติด ครั้งที่", stuckN, string.format("(%.0f,%.0f)", pos.X, pos.Z))
                            local res = castSolid(origin, dirWp, 3)
                            local n = res and Vector3.new(res.Normal.X, 0, res.Normal.Z) or Vector3.zero
                            if stuckN == 1 then
                                h.Jump = true
                                h:MoveTo(wp.Position)
                            elseif cornerBlocked(r) >= 3 then
                                -- ติดมุม/กำแพงสองด้าน: เดินออกทางที่โล่งที่สุด ไม่ไถลตามกำแพง
                                local od, ofr = bestOpenDirection(r, goal, 12)
                                markBlocked(res)
                                if od then
                                    h.Jump = true
                                    h:MoveTo(pos + od * math.clamp((ofr or 6) - 2, 3, 9))
                                    task.wait(0.8)
                                end
                                replan = true
                            elseif stuckN == 2 and n.Magnitude > 0.1 then
                                -- ไถลตามผนัง: เดินเฉียงไปตามแนวกำแพงฝั่งที่ใกล้ทิศเป้าหมาย
                                local tg = Vector3.new(-n.Unit.Z, 0, n.Unit.X)
                                if tg:Dot(dirWp) < 0 then tg = -tg end
                                if castSolid(origin, tg, 3) then tg = -tg end
                                h.Jump = true
                                h:MoveTo(pos + tg * 7)
                                task.wait(0.6)
                            elseif stuckN <= 4 then
                                -- ถอยออกจากผนัง ทำเครื่องหมาย แล้ววางเส้นทางใหม่
                                markBlocked(res)
                                local back = n.Magnitude > 0.1 and n.Unit or -dirWp
                                h.Jump = true
                                h:MoveTo(pos + back * (3 + stuckN))
                                task.wait(0.7)
                                replan = true
                            elseif stuckN <= 6 then
                                local hd = pickHeading(r, goal)
                                if hd then
                                    h.Jump = true
                                    h:MoveTo(pos + hd * 8)
                                    task.wait(0.8)
                                end
                                replan = true
                            else
                                giveUp = true
                            end
                        elseif moved >= 1.2 then
                            stuckN = 0
                        end
                        lastP, lastT = pos, now
                    end
                    if replan or giveUp then break end
                    -- จุดเดิมนานเกิน 7 วิ = ไม่คืบหน้า / หลุดทางไกล -> วางใหม่ (ครบ 3 ครั้งยอมแพ้)
                    if os.clock() - lastIdxT > 7 or dWp > 14 then
                        noProgN += 1
                        log("nav2", "ไม่คืบหน้า/หลุดเส้นทาง ครั้งที่", noProgN)
                        if noProgN >= 3 then giveUp = true else replan = true end
                        break
                    end
                    task.wait(0.05)
                end
                conn:Disconnect()
                if giveUp then
                    log("nav2", "ยอมแพ้จุดนี้", string.format("(%.0f,%.0f)", root.Position.X, root.Position.Z))
                    stopMoving()
                    runSet(false)
                    return false
                end
                if blocked then log("nav2", "เส้นทางถูกขวาง -> คำนวณใหม่") end
                if not replan and not blocked then
                    -- เดินครบทุกจุดแล้วแต่ยังไม่ถึงระยะ: เดินเข้าเป้าตรง ๆ ช่วงสั้น ๆ
                    local ts = os.clock()
                    while alive() and os.clock() - ts < 1.5 do
                        local h, r = getChar()
                        if not h then return false end
                        if reached(r.Position) then runSet(false) return true end
                        h:MoveTo(goal)
                        autoJump(h, r, goal)
                        task.wait(0.1)
                    end
                end
            else
                noPathN += 1
                log("nav2", "หาเส้นทางไม่ได้ ครั้งที่", noPathN)
                if noPathN >= 3 then
                    stopMoving()
                    runSet(false)
                    return false
                end
                local ts = os.clock()
                while alive() and os.clock() - ts < 2 do
                    local h, r = getChar()
                    if not h then return false end
                    if reached(r.Position) then runSet(false) return true end
                    local hd = pickHeading(r, goal)
                    h:MoveTo(hd and (r.Position + hd * 6) or goal)
                    autoJump(h, r, goal)
                    task.wait(0.1)
                end
            end
        end
        runSet(false)
        local _, root = getChar()
        return root ~= nil and reached(root.Position)
    end

    -- ใช้ระบบเดินใหม่ ถ้าพังด้วย error ค่อยถอยกลับไปใช้ระบบเดิม
    local function navigate(goal, tol, timeout, assist, isDone)
        local ok, res = pcall(navigateSmart, goal, tol, timeout, assist, isDone)
        if ok then return res end
        log("nav2", "error", tostring(res), "-> ใช้ระบบเดินเดิม")
        runSet(false)
        return navigateLegacy(goal, tol, timeout, assist, isDone)
    end

    -- [NAV-ASSIST] ครอบ navigate ด้วยตัวแสดงเส้นทาง + แผนสำรองกริด
    local NavAssist = CreateNavAssist({
        alive = alive, getChar = getChar, log = log,
        sprint = sprintTick, autoJump = autoJump,
        stop = stopMoving,
    })
    navigate = NavAssist.wrap(navigate)
    liveDraw = NavAssist.live

    -- เดินไปยังจุดงานและปล่อยปุ่มวิ่งเมื่อสิ้นสุด
    local function walkTo(goal, inRange, timeout)
        local r = navigate(goal, 1.5, timeout, true, inRange)
        runSet(false)
        return r
    end

    -- ===== กดค้าง prompt =====
    -- กดค้าง ProximityPrompt และตรวจว่าเกิดการทริกเกอร์สำเร็จหรือไม่
    local function holdPrompt(p)
        local before = state.triggered
        pcall(function() p.RequiresLineOfSight = false end)
        -- [CONSTRUCTION-HOLD] จุดงานก่อสร้างใช้เวลาเดิมของเกม / NPC รับงานใช้เวลาตามการตั้งค่า (จัดการใน RVXHold.apply)
        local holdT = RVXHold.apply(p)
        log("hold", "[v-hold-orig]", (p.Parent and p.Parent.Name) or "?", "กดค้าง", holdT)
        p:InputHoldBegin()
        task.wait(holdT + 0.15 + math.random() * 0.1)
        p:InputHoldEnd()
        if waitFor(function() return state.triggered > before end, 1.5) then return true end
        if fireproximityprompt then
            pcall(fireproximityprompt, p)
            return waitFor(function() return state.triggered > before end, 1.5)
        end
        return false
    end

    -- ===== UI สมัครงาน =====
    -- คืนองค์ประกอบใน ConstructionUI ตามลำดับชื่อที่ระบุ
    local function ui(...)
        local o = gui and gui:FindFirstChild("ConstructionUI")
        for _, n in ipairs({ ... }) do o = o and o:FindFirstChild(n) end
        return o
    end
    -- ค้นหา ProximityPrompt ของ NPC สมัครงานก่อสร้าง (ถ้าที่อยู่เดิมไม่เจอ ค้นทั้งโลกแล้วเลือกตัวที่ใกล้สุด)
    local npcLogged = false
    local function npcPrompt()
        local o = workspace:FindFirstChild("Job")
        for _, n in ipairs({ "งานก่อสร้าง", "NPC", "JobNPC", "HumanoidRootPart" }) do
            o = o and o:FindFirstChild(n)
        end
        local p0 = o and o:FindFirstChildWhichIsA("ProximityPrompt")
        if p0 then return p0 end
        local _, root = getChar()
        local best, bd = nil, math.huge
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") and not d:FindFirstAncestor("BuildJobPreviewSite") then
                local full = d:GetFullName()
                local at = tostring(d.ActionText) .. tostring(d.ObjectText)
                if not full:find("งานก่อสร้าง.งาน.", 1, true)
                    and (full:find("NPC", 1, true) or full:find("ก่อสร้าง", 1, true) or at:find("สมัคร", 1, true) or at:find("ก่อสร้าง", 1, true)) then
                    local pos = promptPos(d)
                    local dd = (root and pos) and (root.Position - pos).Magnitude or 1e6
                    if dd < bd then best, bd = d, dd end
                end
            end
        end
        if best and not npcLogged then
            npcLogged = true
            log("hire", "หา NPC เอง", best:GetFullName(), tostring(best.ActionText))
        end
        return best
    end

    -- เรียกรับค่าตอบแทนจากเซิร์ฟเวอร์ (Collect) และบันทึกผลลงล็อก
    local function collect()
        if not on("ConstCollect") then return end -- [COLLECT-SW] ปิดปุ่ม "รับเงินออโต้" = ไม่เก็บเงินให้เอง
        local ok, r1, r2 = pcall(function() return cons.Collect:InvokeServer() end)
        log("Collect", ok, r1, r2)
    end

    -- ===== หน้าต่างสมัครงาน (ไม่รู้โครงสร้างแน่ชัดในแมพใหม่: สแกนปุ่มที่มองเห็นจริงแล้วเลือกตามข้อความ) =====
    local UI_IGNORE = { BuildMiniUI = true, TeleportTransition = true, GachaUI = true, BackpackGui = true, UpdateCutsceneUI = true }
    local HIRE_W = { "สมัคร", "รับงาน", "เริ่มงาน", "เข้าทำงาน", "เข้าร่วม", "Hire", "Join", "Apply" }
    local DIFF_W = { "งานยาก", "งานกลาง", "งานง่าย" }
    local CLOSE_T = { ["✕"] = true, ["×"] = true, ["X"] = true, ["x"] = true, ["ปิด"] = true, ["✖"] = true }
    local function hasWord(s, words)
        for _, w in ipairs(words) do if s:find(w, 1, true) then return true end end
        return false
    end
    local function enabledGuis()
        local t = {}
        if gui then
            for _, g in ipairs(gui:GetChildren()) do
                if g:IsA("ScreenGui") and g.Enabled then t[g.Name] = true end
            end
        end
        return t
    end
    local function visibleUp(o)
        local a = o
        while a and a ~= gui do
            if a:IsA("GuiObject") and not a.Visible then return false end
            a = a.Parent
        end
        return true
    end
    local function btnText(b)
        local ok, t = pcall(function() return b.Text end)
        local s = (ok and type(t) == "string") and t or ""
        if s == "" then
            for _, c in ipairs(b:GetDescendants()) do
                if c:IsA("TextLabel") or c:IsA("TextButton") then
                    local ok2, t2 = pcall(function() return c.Text end)
                    if ok2 and type(t2) == "string" and t2 ~= "" then s = s .. " " .. t2 end
                end
            end
        end
        return s
    end
    -- รายการปุ่มที่มองเห็นในหน้าต่างที่เพิ่งเปิด (หรือ ConstructionUI) / wide = ทุกหน้าต่างที่ไม่ใช่ HUD
    local function scanButtons(before, wide)
        local out = {}
        if not gui then return out end
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled and not UI_IGNORE[g.Name]
                and (wide or g.Name == "ConstructionUI" or not before[g.Name]) then
                for _, d in ipairs(g:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("ImageButton")) and visibleUp(d) and d.AbsoluteSize.X > 4 then
                        out[#out + 1] = { btn = d, text = btnText(d), path = (d:GetFullName():gsub("^.*PlayerGui%.", "")) }
                    end
                end
            end
        end
        return out
    end
    local function clickBtn(b)
        local ok = false
        if RVXM and RVXM.click then
            local okc, r = pcall(RVXM.click, VIM, b)
            ok = okc and r and true or false
        end
        if not ok then
            fire(b.MouseButton1Click)
            fire(b.Activated)
        end
    end
    -- ปิดหน้าต่างสมัครงาน
    local function closeJobGui()
        local c = ui("MainFrame", "Header", "CloseBtn")
        if c then fire(c.MouseButton1Click) return end
    end
    local hireLogged = {}

    local function trimS(t) return (tostring(t):gsub("^%s+", ""):gsub("%s+$", "")) end
    -- หา "สมัครงาน" ปุ่มจริงบนจอ: ข้อความตรงตัว (ไม่ใช่หัวข้อ "สมัครงานก่อสร้าง") ในทุกหน้าต่างที่ไม่ใช่ HUD
    local function findHireTarget()
        if not gui then return nil end
        local labelHit
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled and not UI_IGNORE[g.Name] then
                for _, d in ipairs(g:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("TextLabel")) and visibleUp(d) and d.AbsoluteSize.X > 4 then
                        local okT, t = pcall(function() return d.Text end)
                        if okT and trimS(t) == "สมัครงาน" then
                            if d:IsA("TextButton") then return d end
                            labelHit = labelHit or d
                        end
                    end
                end
            end
        end
        if labelHit then
            local a = labelHit
            while a and a ~= gui do
                if a:IsA("GuiButton") then return a end
                a = a.Parent
            end
            return labelHit
        end
    end
    -- คลิกเมาส์จำลองที่กลางวัตถุ GUI
    -- [FIX 2026-12-07] AbsolutePosition เริ่มนับใต้แถบบนสุดของ Roblox เสมอ (หน้าต่างที่ IgnoreGuiInset ก็ติดลบ เช่น y=-58)
    -- แต่พิกัดเมาส์จำลอง (VIM) นับจากขอบบนของจอ จึงต้องบวกความสูงแถบบน "ทุกครั้ง" ไม่ว่า IgnoreGuiInset จะเป็นอะไร
    -- (ของเดิมบวกเฉพาะหน้าต่างที่ไม่ IgnoreGuiInset ทำให้ BuildJobPreviewUI คลิกสูงไป 58px ไม่โดนปุ่ม "รับงานนี้")
    local lastClickLog = 0
    local function physClick(o)
        if not VIM then return end
        -- จุดกลางของส่วนที่มองเห็นจริง แปลงเป็นพิกัดจอด้วยตัววัดจอจริง (ตรงทุกขนาดจอ/ทุกเครื่อง)
        local x, y = RVXM.tapPoint(o)
        local ox, oy = RVXM.calib()
        if not x then
            local p, sz = o.AbsolutePosition, o.AbsoluteSize
            x, y = RVXM.toScreen(o, p.X + sz.X / 2, p.Y + sz.Y / 2)
        end
        if os.clock() - lastClickLog > 1 then
            lastClickLog = os.clock()
            local okT, tx = pcall(function() return o.Text end)
            local vp = RVXM.viewport()
            log("click", "คลิกที่", math.floor(x), math.floor(y), "ปุ่ม", okT and tostring(tx) or o.Name, "offset", ox and math.floor(ox) or "-", oy and math.floor(oy) or "-", "จอ", math.floor(vp.X), math.floor(vp.Y), "โหมด", RVXM.IS_MOBILE and "ทัช" or "เมาส์")
        end
        RVXM.clickAt(VIM, x, y, 0.06)
    end

    -- หน้าต่างสมัครงาน/ใบงานคือ BuildJobPreviewUI (จาก dump): หน้า 1 ปุ่ม "สมัครงาน" -> หน้า 2 เลือกระดับ ปุ่ม "รับงานนี้" ในการ์ดงานง่าย/กลาง/ยาก
    local function visBtn(exact)
        for _, e in ipairs(scanButtons(nil, true)) do
            if trimS(e.text) == exact then return e.btn end
        end
    end
    local function visBtnLike(words)
        for _, e in ipairs(scanButtons(nil, true)) do
            local t = trimS(e.text)
            if not t:find("ลาออก", 1, true) and hasWord(t, words) then return e.btn, t end
        end
    end
    -- ปุ่ม "รับงานนี้" ของการ์ดระดับที่ต้องการ (หาจากป้ายชื่อระดับ แล้วไล่ขึ้นไปหาการ์ดที่มีปุ่มนั้น)
    local function cardButton(title)
        if not gui then return nil end
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled and not UI_IGNORE[g.Name] then
                for _, d in ipairs(g:GetDescendants()) do
                    if d:IsA("TextLabel") and visibleUp(d) then
                        local okT, t = pcall(function() return d.Text end)
                        if okT and trimS(t) == title then
                            local a = d.Parent
                            while a and a ~= g do
                                for _, x in ipairs(a:GetDescendants()) do
                                    if x:IsA("TextButton") and trimS(x.Text) == "รับงานนี้" and visibleUp(x) then return x end
                                end
                                a = a.Parent
                            end
                        end
                    end
                end
            end
        end
    end
    local function pressBtn(b, doneFn, secs, directFirst)
        if RVXM.press then
            local okT, tx = pcall(function() return b.Text end)
            local p0, s0 = b.AbsolutePosition, b.AbsoluteSize
            local okP = RVXM.press(VIM, b, doneFn, secs, directFirst)
            local L = RVXM.last
            local vp = RVXM.viewport()
            log("click", "กดปุ่ม", okT and tostring(tx) or b.Name, okP and "สำเร็จ" or "ไม่ตอบสนอง", "วิธี", tostring(RVXM.how),
                "ปุ่ม abs", math.floor(p0.X), math.floor(p0.Y), math.floor(s0.X), math.floor(s0.Y),
                L and ("จุด " .. math.floor(L.x) .. "," .. math.floor(L.y) .. " ui " .. math.floor(L.ux) .. "," .. math.floor(L.uy) .. " บนสุด " .. tostring(L.hit) .. " ออฟเซ็ตจาก " .. tostring(L.src)) or "-",
                "บังโดย", tostring(RVXM._blocker), "จอ", math.floor(vp.X), math.floor(vp.Y))
            return okP or (doneFn and doneFn()) or false
        end
        if b:IsA("GuiButton") and not b:IsA("ImageButton") or true then
            physClick(b)
            if waitFor(doneFn, secs or 2) then return true end
            if b.Parent then
                clickBtn(b)
                if waitFor(doneFn, secs or 2) then return true end
            end
        end
        return doneFn()
    end
    local function pendingTasks()
        for _, t in pairs(state.bySpot) do
            if not t.done and SUPPORTED[t.kind] and on(KIND_KEY[t.kind]) and (t.busy == nil or t.busy == lp.UserId) then return true end
        end
        return false
    end
    local DELIVER_W = { "ส่งงาน", "ส่งใบงาน", "ส่งมอบ", "รับเงิน", "รับค่าจ้าง" }
    local PICK_ORDER = { "งานยาก", "งานกลาง", "งานง่าย" }
    -- [FIND-BTN] หาปุ่ม \"ส่งงาน รับเงิน\" ให้แน่ ๆ: ข้อความมีทั้ง \"ส่งงาน\"+\"รับเงิน\" ได้คะแนนสูงสุด แล้วเลือกปุ่มที่ใหญ่สุดที่อยู่ในจอ (ไม่เอาปุ่มลาออก/ปุ่มเล็กที่บังเอิญมีคำว่าส่งงาน)
    -- [FIND-BTN v2] หาจาก \"ข้อความบนปุ่ม\" ที่เห็นจริง (ส่งงาน รับเงิน) ไม่สนว่าเป็นปุ่มหรือกรอบธรรมดา แล้วไล่ขึ้นไปหาตัวที่กดได้
    -- (ของเดิมไปจับแถบ HUD งานที่มีข้อความ \"กลับไปส่งงาน...\" เพราะเป็นปุ่มใหญ่กว่า เลยกดผิด UI)
    local DELIVER_BAD = { "ลาออก", "กลับไป", "ครบแล้ว", "ขั้นตอน", "หัวหน้า" }
    local function badText(t)
        for _, w in ipairs(DELIVER_BAD) do if t:find(w, 1, true) then return true end end
        return false
    end
    local function findDeliverTarget()
        if not gui then return nil end
        local vp = RVXM.viewport()
        local best, bestScore, bestTxt
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Enabled and not UI_IGNORE[g.Name] then
                for _, d in ipairs(g:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.AbsoluteSize.X > 40 and d.AbsoluteSize.Y > 15 and visibleUp(d) then
                        local okT, raw = pcall(function() return d.Text end)
                        local t = okT and trimS(raw) or ""
                        if t:find("ส่งงาน", 1, true) and t:find("รับเงิน", 1, true)
                            and (utf8.len(t) or #t) <= 30 and not badText(t) then
                            local p, sz = d.AbsolutePosition, d.AbsoluteSize
                            local cx, cy = p.X + sz.X / 2, p.Y + sz.Y / 2
                            if cx > 0 and cy > 0 and cx < vp.X and cy < vp.Y then
                                -- ตัวที่กดได้ = ตัวมันเอง ถ้าเป็นปุ่ม / ไม่งั้นปุ่มแม่ที่ไม่ใหญ่กว่าข้อความเกิน 3 เท่า / ไม่งั้นกรอบข้อความเอง
                                local target = d
                                if not d:IsA("GuiButton") then
                                    local a = d.Parent
                                    while a and a ~= g do
                                        if a:IsA("GuiButton") and a.AbsoluteSize.X * a.AbsoluteSize.Y <= sz.X * sz.Y * 3 then target = a break end
                                        a = a.Parent
                                    end
                                end
                                local score = (target:IsA("GuiButton") and 100 or 0) + (g.DisplayOrder or 0) * 0.001 - sz.X * sz.Y * 1e-6
                                if not bestScore or score > bestScore then best, bestScore, bestTxt = target, score, t end
                            end
                        end
                    end
                end
            end
        end
        return best, bestTxt
    end
    local function bestDeliverBtn()
        local t0b, t0t = findDeliverTarget()
        if t0b then return t0b, t0t end
        local vp = RVXM.viewport()
        local best, bestScore, bestTxt
        for _, e in ipairs(scanButtons(nil, true)) do
            local t = trimS(e.text)
            if not badText(t) and (utf8.len(t) or #t) <= 30 and hasWord(t, DELIVER_W) then
                local b = e.btn
                local p, sz = b.AbsolutePosition, b.AbsoluteSize
                local cx, cy = p.X + sz.X / 2, p.Y + sz.Y / 2
                if sz.X > 60 and sz.Y > 20 and cx > 0 and cy > 0 and cx < vp.X and cy < vp.Y then
                    local score = sz.X * sz.Y
                    if t:find("ส่งงาน", 1, true) and t:find("รับเงิน", 1, true) then score = score + 1e7 end
                    if not bestScore or score > bestScore then best, bestScore, bestTxt = b, score, t end
                end
            end
        end
        if best then return best, bestTxt end
        return nil
    end

    -- เดินไปหา NPC กด E แล้วทำตามหน้าต่างที่เห็นจริง: สมัครงาน -> (ส่งงานถ้ามี) -> รับใบงานใหม่ -> ปิด
    local function hireFlow()
        local p = npcPrompt()
        if not p then log("hire", "ไม่พบ NPC สมัครงานก่อสร้าง") return false end
        local npcPos = promptPos(p)
        local range = p.MaxActivationDistance
        state.openGui = nil
        local opened = false
        local function windowOpen() return visBtn("ปิด") ~= nil or visBtn("สมัครงาน") ~= nil end
        for attempt = 1, 2 do
            if not alive() or opened then break end
            statusText = "กำลังเดินไปหาหัวหน้าคนงาน"
            local goal = groundGoal(npcPos)
            local reached = walkTo(goal, function(pos) return (pos - npcPos).Magnitude <= math.max(2, range - 1.5) end, 45)
            log("hire", "เดินไปหา NPC", reached, "ครั้งที่", attempt)
            if not alive() then break end
            statusText = "กำลังคุยกับหัวหน้าคนงาน"
            faceTo(npcPos)
            local trig = holdPrompt(p)
            opened = trig and waitFor(windowOpen, 4)
            log("hire", "prompt NPC", trig, "เปิดหน้าต่าง", opened)
        end
        if not alive() or not opened then return false end

        for round = 1, 10 do
            if not alive() then break end
            task.wait(0.5)
            -- [DUMP 2026-12-07] หน้าสรุปหลังส่งงาน: ปุ่ม "เยี่ยม!" (และ "ปิด") -> กดแล้วรีเซ็ตตัวจับเวลาเพื่อไปรับใบงานใหม่ทันที
            local niceBtn = visBtnLike({ "เยี่ยม" })
            if niceBtn then
                statusText = "ส่งงานเสร็จ กำลังปิดหน้าสรุป"
                log("hire", "กดเยี่ยม (หน้าสรุปหลังส่งงาน)")
                pressBtn(niceBtn, function() return not niceBtn.Parent or not visibleUp(niceBtn) end, 2.5)
                state.orderTry = nil
                task.wait(0.8)
                continue
            end
            local list = scanButtons(nil, true)
            local parts = {}
            for _, e in ipairs(list) do parts[#parts + 1] = trimS(e.text) end
            local sig = table.concat(parts, "|")
            if not hireLogged[sig] then
                hireLogged[sig] = true
                for i, e in ipairs(list) do if i <= 30 then log("hire", "ปุ่มบนหน้าจอ", e.path, trimS(e.text)) end end
            end
            local hb = visBtn("สมัครงาน")
            local needOrder = state.orderKnown and not pendingTasks()
            local sendBtn, sendTxt = bestDeliverBtn()
            local card
            if needOrder then
                for _, t in ipairs(PICK_ORDER) do
                    card = cardButton(t)
                    if card then log("hire", "เลือกใบงาน", t) break end
                end
            end
            if hb and state.hired ~= true then
                statusText = "กำลังสมัครงาน"
                log("hire", "กดสมัครงาน")
                pressBtn(hb, function() return state.hired == true or not hb.Parent or not visibleUp(hb) end, 2.5)
                waitFor(function() return state.hired == true end, 4)
                if state.hired == true then state.employed = true end
            elseif sendBtn and not card then
                statusText = "กำลังส่งงาน"
                log("hire", "กดส่งงาน", sendTxt, (sendBtn:GetFullName():gsub("^.*PlayerGui%.", "")), sendBtn.ClassName)
                pressBtn(sendBtn, function() return not sendBtn.Parent or not visibleUp(sendBtn) end, 2.5, true)
                state.orderTry = nil -- [DUMP 2026-12-07] ส่งงานแล้ว ไม่ต้องรอ 12 วิก่อนรับใบงานใหม่
                task.wait(1)
            elseif card then
                statusText = "กำลังรับใบงาน"
                pressBtn(card, function() return pendingTasks() or not card.Parent or not visibleUp(card) end, 2.5)
                waitFor(function() return pendingTasks() end, 3)
                if pendingTasks() then break end
            else
                break
            end
        end

        -- ปิดหน้าต่าง (ไม่แตะปุ่ม "ลาออก")
        local cb = visBtn("ปิด")
        if cb then pressBtn(cb, function() return not cb.Parent or not visibleUp(cb) end, 1.5) end
        if state.employed and state.earnings > 0 then collect() end
        return state.employed
    end

    -- ============================================================
    -- [NEW-MINI 2026-12-06] มินิเกมแบบใหม่ (หน้าจอ BuildMiniUI) ทำผ่านเมาส์จำลอง (VirtualInputManager)
    -- เหมือนผู้เล่นกด/ลากเอง ไม่ส่งรีโมตของเกมเอง / ตำแหน่งวัตถุ 3 มิติแปลงเป็นพิกัดจอด้วย WorldToViewportPoint
    -- ผสมปูน / ทาสี / ตอกตะปู ทำตามที่เห็นในไฟล์ dump ครบ
    -- ก่ออิฐ / เชื่อม ใช้การเดาจากโครงสร้างที่เห็น (ไม่มีรายละเอียดครบใน dump) ถ้าพลาดมินิเกมก็ยังจบเองได้ แต่ดาวอาจน้อย
    -- ============================================================
    local function miniGui() return gui and gui:FindFirstChild("BuildMiniUI") end
    local function txt(o)
        if not o then return "" end
        local ok, t = pcall(function() return o.Text end)
        return (ok and type(t) == "string") and t or ""
    end
    -- ลูก Frame (ตามลำดับ) ของวัตถุหนึ่ง
    local function frameKids(o)
        local t = {}
        if o then
            for _, c in ipairs(o:GetChildren()) do
                if c:IsA("Frame") then t[#t + 1] = c end
            end
        end
        return t
    end
    -- ข้อความหัวเรื่อง / ข้อความย่อย (ความคืบหน้า) / ข้อความคำแนะนำด้านล่าง
    local function miniLabels()
        local g = miniGui()
        if not g then return "", "", "" end
        local fr = frameKids(g)
        local title, sub, hint = "", "", ""
        if fr[2] then
            local n = 0
            for _, c in ipairs(fr[2]:GetChildren()) do
                if c:IsA("TextLabel") then
                    n += 1
                    if n == 1 then title = c.Text elseif n == 2 then sub = c.Text end
                end
            end
        end
        if fr[4] then
            hint = txt(fr[4]:FindFirstChildWhichIsA("TextLabel", true))
        end
        return title, sub, hint
    end
    local function subPercent()
        local _, s = miniLabels()
        local n = s:match("(%d+)%%")
        return n and tonumber(n) or nil
    end

    -- ----- พิกัดจอ -----
    local function insetY()
        return RVXM.offY(nil)
    end
    -- กึ่งกลางของ GUI เป็นพิกัดจอ (บวกแถบบน)
    local function guiMid(o)
        local p, s = o.AbsolutePosition, o.AbsoluteSize
        return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2 + insetY())
    end
    local function toScreen(pos)
        local cam = workspace.CurrentCamera
        if not (cam and pos) then return nil end
        local v = cam:WorldToViewportPoint(pos)
        if v.Z <= 0 then return nil end
        return Vector2.new(v.X, v.Y)
    end
    -- กรอบสี่เหลี่ยมบนจอของ Part (ฉายมุมทั้ง 8) pad บวก = ขยาย / ลบ = หดเข้า
    local function rectOf(part, pad)
        if not (part and part:IsA("BasePart")) then return nil end
        local cf, sz = part.CFrame, part.Size
        local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                for _, sw in ipairs({ -1, 1 }) do
                    local s = toScreen(cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sw * sz.Z / 2)))
                    if s then
                        x0, y0 = math.min(x0, s.X), math.min(y0, s.Y)
                        x1, y1 = math.max(x1, s.X), math.max(y1, s.Y)
                    end
                end
            end
        end
        if x0 == math.huge then return nil end
        pad = pad or 0
        return { x0 = x0 - pad, y0 = y0 - pad, x1 = x1 + pad, y1 = y1 + pad }
    end

    -- ----- เมาส์ / นิ้วจำลอง -----
    local held = false
    local touchId = 7000
    local function useTouch() return RVXM.IS_MOBILE and RVXM.hasTouchVIM(VIM) end
    local function mMove(v)
        if not VIM then return end
        if useTouch() then
            if held then pcall(function() VIM:SendTouchEvent(touchId, 1, v.X, v.Y) end) end
        else
            pcall(function() VIM:SendMouseMoveEvent(v.X, v.Y, game) end)
        end
    end
    -- fast = ไม่รอก่อนกด (ใช้กับจังหวะตะปู)
    local function mDown(v, fast)
        if not VIM then return end
        if useTouch() then
            touchId += 1
            pcall(function() VIM:SendTouchEvent(touchId, 0, v.X, v.Y) end)
        else
            pcall(function() VIM:SendMouseMoveEvent(v.X, v.Y, game) end)
            if not fast then task.wait(0.03) end
            pcall(function() VIM:SendMouseButtonEvent(v.X, v.Y, 0, true, game, 1) end)
        end
        held = true
    end
    local function mUp(v)
        if not VIM then return end
        if useTouch() then
            if held then pcall(function() VIM:SendTouchEvent(touchId, 2, v.X, v.Y) end) end
        else
            pcall(function() VIM:SendMouseButtonEvent(v.X, v.Y, 0, false, game, 1) end)
        end
        held = false
    end
    local lastPoint = Vector2.new(0, 0)
    local function releaseMouse() if held then mUp(lastPoint) end end
    local function tapAt(v, hold)
        lastPoint = v
        mDown(v)
        task.wait(hold or 0.05)
        mUp(v)
    end
    -- ลากเมาส์จาก a ไป b ในเวลา dur วินาที (ต้องกดอยู่แล้ว)
    local function glide(a, b, dur)
        local t0 = os.clock()
        while alive() do
            local t = (os.clock() - t0) / math.max(dur, 0.03)
            if t >= 1 then break end
            lastPoint = a:Lerp(b, t)
            mMove(lastPoint)
            task.wait(0.016)
        end
        lastPoint = b
        mMove(b)
    end
    -- กดที่ a ลากไป b ปล่อย
    local function dragTo(a, b, dur)
        lastPoint = a
        mDown(a)
        task.wait(0.04)
        glide(a, b, dur or 0.5)
        task.wait(0.05)
        mUp(b)
    end

    -- ปุ่ม "ออก" ของมินิเกม (ใช้เมื่อพลาดหนักหรือเกินเวลา)
    local function exitMini()
        local g = miniGui()
        if not g then return end
        for _, d in ipairs(g:GetDescendants()) do
            if d:IsA("TextButton") and d.Text == "ออก" then
                if not (RVXM and RVXM.click and RVXM.click(VIM, d)) then
                    fire(d.MouseButton1Click)
                end
                break
            end
        end
    end

    local function findPart(model, name)
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == name then return d end
        end
    end
    -- บันทึกรายชื่อชิ้นส่วนลงล็อก ไว้ปรับจูนรอบถัดไปเมื่อเดาโครงสร้างไม่ได้
    local diagDone = {}
    local function diagModel(model, tag)
        if diagDone[tag] then return end
        diagDone[tag] = true
        local n = 0
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") then
                n += 1
                if n > 60 then break end
                local c = d.Color
                log("diag", tag, (d:GetFullName():gsub("^.*BuildJobPreviewSite%.", "")),
                    string.format("pos=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) tr=%.2f col=%d,%d,%d",
                        d.Position.X, d.Position.Y, d.Position.Z, d.Size.X, d.Size.Y, d.Size.Z, d.Transparency,
                        c.R * 255, c.G * 255, c.B * 255))
            end
        end
    end

    -- รอจนข้อความย่อย (ความคืบหน้า) เปลี่ยนจากค่า prev หรือมินิเกมปิด
    local function waitSubChange(prev, timeout)
        return waitFor(function()
            if not miniGui() then return true end
            local _, s = miniLabels()
            return s ~= prev
        end, timeout)
    end

    -- ============================================================
    -- ผสมปูน: เทปูน(ลากถุงลงกระบะ) -> ตักทราย(ลากจากกอง) -> เติมน้ำ(กดค้างปล่อยตอนถึงขีดเขียว) -> คลุกปูน(ลากวนในกระบะ)
    -- ============================================================
    local function mixTub(model)
        local box = findPart(model, "BoxBase") or findPart(model, "Bed")
        if not box then return nil end
        local c = toScreen(box.Position + Vector3.new(0, 0.6, 0))
        return c, rectOf(box, 0)
    end

    local function mixPour(model, tried)
        local bags = {}
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and (d.Name == "Bag" or d.Name == "TopBag")
                and d.Transparency < 0.95 and d.Parent and not d.Parent:IsA("BasePart") then
                bags[#bags + 1] = d
            end
        end
        table.sort(bags, function(a, b) return a.Position.Y > b.Position.Y end)
        local bag = bags[(tried % math.max(#bags, 1)) + 1]
        local tub = mixTub(model)
        if not (bag and tub) then task.wait(0.3) return end
        -- [DUMP 2026-12-07] เกมนับแค่ "คลิกถุงปูน" (ถุงบินลงกระบะเอง) ไม่ต้องลาก / คลิกถุงบนสุดก่อน แล้วรอ ~2 วิให้ถุงบินจบ
        local a = toScreen(bag.Position + Vector3.new(0, bag.Size.Y * 0.5, 0))
        if not a then task.wait(0.3) return end
        local _, before = miniLabels()
        tapAt(a, 0.09)
        waitSubChange(before, 4.5)
        task.wait(0.2)
    end

    local function mixSand(model, tried)
        local piles = {}
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Sand" and d.Transparency < 0.95 then piles[#piles + 1] = d end
        end
        table.sort(piles, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
        local pile = piles[(tried % math.max(#piles, 1)) + 1]
        local tub = mixTub(model)
        if not (pile and tub) then task.wait(0.3) return end
        -- [DUMP 2026-12-07] ตักทราย = คลิกกองทราย 1 ครั้ง/พลั่ว (มีคูลดาวน์ ~1.1 วิ) ไม่ต้องลาก
        local a = toScreen(pile.Position + Vector3.new(0, pile.Size.Y * 0.3, 0))
        if not a then task.wait(0.3) return end
        local _, before = miniLabels()
        tapAt(a, 0.08)
        waitSubChange(before, 2.4)
        task.wait(0.15)
    end

    -- หาหลอดวัดจากข้อความป้าย: ป้าย(TextLabel) และหลอด(Frame) อยู่ใต้กรอบเดียวกัน / คืน หลอด, ลูก Frame ของหลอด, ป้าย
    local function findGauge(g, labels)
        for _, d in ipairs(g:GetDescendants()) do
            if d:IsA("TextLabel") and labels[d.Text] and d.Parent then
                local bar = frameKids(d.Parent)[1]
                if bar then return bar, frameKids(bar), d end
            end
        end
    end

    local function mixWater(model)
        local g = miniGui()
        if not g then return end
        local bucket = findPart(model, "Body")
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Body" and d.Parent and d.Parent.Name == "WaterBucket" then bucket = d break end
        end
        local ins = model:FindFirstChild("Inside", true)
        if ins and ins:IsA("BasePart") then bucket = ins end -- [DUMP] ผู้เล่นกดที่ WaterBucket.Inside
        local tub, rect = mixTub(model)
        if not (bucket and tub) then task.wait(0.3) return end
        local a = toScreen(bucket.Position)
        if not a then task.wait(0.3) return end
        local w = rect and (rect.x1 - rect.x0) or 500
        local target = tub + Vector2.new(-0.25 * w, 10)
        local bar, inner = findGauge(g, { ["น้ำ"] = true })
        local zone, fill = inner and inner[1], inner and inner[2]
        if not (bar and zone and fill) then task.wait(0.3) return end
        lastPoint = a
        mDown(a)
        task.wait(0.04)
        -- [DUMP 2026-12-07] กดค้างอยู่กับที่ที่ถังน้ำ (ไม่ต้องลากไปกระบะ) หลอดเต็มขึ้น ~105px/วิ ปล่อยเมื่อถึงขีดเขียว
        target = a
        local t0 = os.clock()
        while alive() and miniGui() and os.clock() - t0 < 9 do
            local barW = math.max(bar.AbsoluteSize.X, 1)
            local zL = zone.AbsolutePosition.X - bar.AbsolutePosition.X
            local zW = zone.AbsoluteSize.X
            local f = fill.AbsoluteSize.X
            if f >= zL + zW * 0.45 or f >= barW - 2 then break end
            mMove(target + Vector2.new(math.sin(os.clock() * 5) * 2, 0))
            task.wait(0.016)
        end
        mUp(target)
        task.wait(0.8)
    end

    -- [FIX2] คลุกปูนแบบรู้ว่าตรงไหนยังไม่โดน: แบ่งกระบะเป็นตาราง จำว่าเมาส์ผ่านช่องไหนแล้ว
    -- และอ่าน % ความคืบหน้าของเกม (subPercent) ว่าตอนอยู่ช่องไหน % ขึ้น => ช่องนั้นยังมีผล
    -- ลำดับ: 1) ช่องที่ยังไม่เคยผ่าน (ใกล้สุดก่อน) 2) ช่องที่เคยทำให้ % ขึ้นและยังไม่ถูกผ่านซ้ำ
    -- ช่องที่ผ่านแล้วแต่ % ไม่ขึ้นเลย = ถือว่าเสร็จ ข้าม  3) ถ้า % ค้างเกิน 2.5 วิ ล้างความจำแล้วกวาดทั้งกระบะใหม่
    -- (ระบบไม่รู้พิกัดที่เกมนับจริง ใช้ % ที่เกมแสดงเป็นตัวบอก ถ้า % ไม่แสดง จะกวาดครบทุกช่องซ้ำเรื่อย ๆ)
    local STIR_GX, STIR_GY, STIR_SPEED, STIR_STALL = 9, 6, 600, 2.5
    local function mixStirGrid(model)
        local tub, rect = mixTub(model)
        if not (tub and rect) then task.wait(0.3) return end
        local w, h = rect.x1 - rect.x0, rect.y1 - rect.y0
        local ix0, iy0 = rect.x0 + w * 0.07, rect.y0 + h * 0.10
        local iw, ih = w * 0.86, h * 0.80
        local cw, ch = iw / STIR_GX, ih / STIR_GY
        local cells = {}
        local function resetCells()
            for i = 1, STIR_GX do
                cells[i] = cells[i] or {}
                for j = 1, STIR_GY do cells[i][j] = { visits = 0, gain = 0 } end
            end
        end
        resetCells()
        local function center(i, j) return Vector2.new(ix0 + (i - 0.5) * cw, iy0 + (j - 0.5) * ch) end
        local function cellAt(p)
            local i, j = math.floor((p.X - ix0) / cw) + 1, math.floor((p.Y - iy0) / ch) + 1
            if i < 1 or j < 1 or i > STIR_GX or j > STIR_GY then return nil end
            return i, j
        end
        local function pickTarget(from)
            local best, bd = nil, math.huge
            -- 1) ยังไม่เคยผ่าน
            for i = 1, STIR_GX do for j = 1, STIR_GY do
                local c = cells[i][j]
                if c.visits == 0 then
                    local d = (center(i, j) - from).Magnitude
                    if d < bd then best, bd = center(i, j), d end
                end
            end end
            if best then return best, "new" end
            -- 2) ช่องที่เคยทำให้ % ขึ้น: เลือกที่ gain ต่อการผ่านสูงสุด
            local bs = 0
            for i = 1, STIR_GX do for j = 1, STIR_GY do
                local c = cells[i][j]
                local sc = c.gain / math.max(c.visits, 1)
                if sc > bs then best, bs = center(i, j), sc end
            end end
            if best then return best, "gain" end
            return nil
        end

        local pos = center(math.ceil(STIR_GX / 2), math.ceil(STIR_GY / 2))
        lastPoint = pos
        mDown(pos)
        local t0, last = os.clock(), os.clock()
        local tgt, why = pickTarget(pos)
        local lastP = subPercent()
        local lastGainT, lastLog, chk = os.clock(), os.clock(), 0
        local passes = 0
        while alive() and miniGui() and os.clock() - t0 < 45 do
            local now = os.clock()
            local dt = math.min(now - last, 0.05)
            last = now
            chk += 1
            if chk % 4 == 0 then
                local _, s = miniLabels()
                if not s:find("คลุกปูน", 1, true) then break end
            end
            -- ขยับไปทางเป้าหมายด้วยความเร็วคงที่ (เกมเตือนถ้าลากเร็วเกิน)
            if tgt then
                local d = tgt - pos
                local step = STIR_SPEED * dt
                if d.Magnitude <= step then pos, tgt = tgt, nil
                else pos = pos + d.Unit * step end
            end
            lastPoint = pos
            mMove(pos)
            -- ช่องที่เมาส์อยู่ตอนนี้: นับว่าผ่าน + ให้เครดิต % ที่เพิ่งขึ้น
            local ci, cj = cellAt(pos)
            if ci then
                local c = cells[ci][cj]
                local p = subPercent()
                if p and lastP and p > lastP then
                    c.gain += p - lastP
                    lastGainT = now
                end
                if p then lastP = p end
                if (center(ci, cj) - pos).Magnitude < math.max(cw, ch) * 0.7 then c.visits = math.max(c.visits, 1) end
                if not tgt then c.visits += 1 end
            end
            if not tgt then
                tgt, why = pickTarget(pos)
                if not tgt or now - lastGainT > STIR_STALL then
                    -- % ค้าง หรือไม่เหลือช่องให้ไป: ล้างความจำ กวาดทั้งกระบะใหม่
                    resetCells(); passes += 1; lastGainT = now
                    tgt, why = pickTarget(pos)
                    log("stir", "กวาดใหม่ทั้งกระบะ", "pass=" .. passes, "%=" .. tostring(lastP))
                end
            end
            if now - lastLog > 3 then
                lastLog = now
                local nv = 0
                for i = 1, STIR_GX do for j = 1, STIR_GY do if cells[i][j].visits > 0 then nv += 1 end end end
                log("stir", "สถานะ", string.format("%%=%s ช่องที่ผ่านแล้ว=%d/%d เป้า=%s", tostring(lastP), nv, STIR_GX * STIR_GY, why or "-"))
            end
            task.wait(0.016)
        end
        mUp(lastPoint)
    end

    -- [DUMP 2026-12-07] คลุกปูน: เกมสร้างก้อน "Lump" ~60 ก้อนใน Camera.BuildMiniView (เป็น Part จริง อ่านพิกัดสดได้)
    -- ลากเมาส์ผ่านก้อนไหน ก้อนนั้นหาย % = สัดส่วนก้อนที่หาย -> ไล่ไปหาก้อนที่ "ยังเหลือ" ใกล้สุดทีละก้อน ไม่กวาดมั่ว
    local function stirLumps()
        local cam = workspace.CurrentCamera
        local view = cam and cam:FindFirstChild("BuildMiniView")
        local out = {}
        if view then
            for _, d in ipairs(view:GetDescendants()) do
                if d:IsA("BasePart") and d.Name == "Lump" and d.Parent and d.Transparency < 0.95 then out[#out + 1] = d end
            end
        end
        return out
    end
    local function mixStir(model)
        local lumps = stirLumps()
        if #lumps == 0 then task.wait(0.3) lumps = stirLumps() end
        if #lumps == 0 then log("stir", "ไม่พบก้อน Lump ใช้วิธีกวาดตาราง") return mixStirGrid(model) end
        -- [FIX 2026-12-07b] dump: % นับจากระยะที่ลากเมาส์ค้างบนกระบะ (~40 หน่วยโลกครบ 100%) ก้อนเป็นตัวบอกจุดที่ควรผ่าน
        -- เก็บพิกัดโลกของก้อนตอนเริ่มไว้ แล้ววิ่งทัวร์ผ่านจุดเหล่านั้นต่อเนื่อง "ไม่หยุดรอให้ก้อนหาย" (ก้อนหายต่อเมื่อเมาส์ขยับผ่าน)
        -- ครบทุกจุดแล้วเริ่มทัวร์ใหม่จนกว่ามินิเกมจะจบ
        local pts = {}
        for _, l in ipairs(lumps) do pts[#pts + 1] = l.Position end
        local visited = {}
        local ARRIVE, SPEED = 14, 800
        local tub = mixTub(model)
        local pos = toScreen(pts[1]) or tub
        if not pos then task.wait(0.3) return end
        lastPoint = pos
        mDown(pos)
        task.wait(0.05)
        log("stir", "เริ่มคลุก จุดทัวร์", #pts, "%=" .. tostring(subPercent()), "โหมด", useTouch() and "ทัช" or "เมาส์")
        local t0, last, lastLog, chk = os.clock(), os.clock(), os.clock(), 0
        local lastP, lastGainT, passes, tgtIdx = subPercent(), os.clock(), 0, nil
        while alive() and miniGui() and os.clock() - t0 < 50 do
            local now = os.clock()
            local dt = math.min(now - last, 0.05)
            last = now
            chk += 1
            if chk % 4 == 0 then
                local _, sub = miniLabels()
                if not sub:find("คลุกปูน", 1, true) then break end
            end
            if not tgtIdx then
                local bd
                for i, wp in ipairs(pts) do
                    if not visited[i] then
                        local sp = toScreen(wp)
                        if sp then
                            local d = (sp - pos).Magnitude
                            if not bd or d < bd then bd, tgtIdx = d, i end
                        end
                    end
                end
                if not tgtIdx then
                    visited = {}
                    passes += 1
                    log("stir", "ครบทัวร์ เริ่มรอบใหม่", passes, "%=" .. tostring(lastP))
                end
            end
            local tp = tgtIdx and toScreen(pts[tgtIdx])
            if tp then
                local d = tp - pos
                local step = SPEED * dt
                if d.Magnitude <= math.max(step, ARRIVE) then
                    pos = tp
                    visited[tgtIdx] = true
                    tgtIdx = nil
                else
                    pos = pos + d.Unit * step
                end
            else
                tgtIdx = nil
            end
            lastPoint = pos
            mMove(pos)
            local p = subPercent()
            if p and lastP and p > lastP then lastGainT = now end
            if p then lastP = p end
            -- % ไม่ขึ้นเลย 3.5 วิ = ทัวร์นี้ไม่ได้ผล (เช่นเมาส์ไม่ขยับจริง) ปล่อยแล้วใช้วิธีกวาดตารางแทน
            if now - lastGainT > 3.5 then
                log("stir", "% ไม่ขึ้น 3.5 วิ เปลี่ยนไปกวาดตาราง", "pos=" .. string.format("(%d,%d)", pos.X, pos.Y))
                mUp(lastPoint)
                return mixStirGrid(model)
            end
            if now - lastLog > 3 then
                lastLog = now
                log("stir", "สถานะ", "%=" .. tostring(lastP), "รอบ", passes, "pos=" .. string.format("(%d,%d)", pos.X, pos.Y))
            end
            task.wait(0.016)
        end
        mUp(lastPoint)
        task.wait(0.3)
    end

    local function playMix(site)
        local model = site.model
        local t0 = os.clock()
        local tried = 0
        local lastSub, same = "", 0
        while alive() and miniGui() and os.clock() - t0 < 140 do
            local _, sub = miniLabels()
            if sub == lastSub then same += 1 else same, lastSub = 0, sub end
            if same >= 3 then tried += 1 same = 0 end -- ไม่คืบหน้า: ลองชิ้นอื่น
            if sub:find("เทปูน", 1, true) then mixPour(model, tried)
            elseif sub:find("ตักทราย", 1, true) then mixSand(model, tried)
            elseif sub:find("เติมน้ำ", 1, true) then mixWater(model)
            elseif sub:find("คลุกปูน", 1, true) then mixStir(model)
            else task.wait(0.2) end
        end
        releaseMouse()
        return miniGui() == nil, "ผสมปูนไม่จบ"
    end

    -- ============================================================
    -- ทาสี: ลากลูกกลิ้งทาผนังทั้งหมด เว้นกระดาษปิดประตู/หน้าต่าง / สีหมดให้ไปจุ่มที่ถาด (กดค้างจนหลอดเต็ม)
    -- ============================================================
    local function playPaint(site)
        local model = site.model
        task.wait(0.5) -- รอ UI/กล้องมินิเกมนิ่งก่อนคำนวณพิกัดจอ
        -- พื้นที่ทาจริง = OldPaint (ในกรอบเทปใหญ่) ไม่ใช่ทั้งผนัง
        local area = findPart(model, "OldPaint") or findPart(model, "Wall")
        local tray = findPart(model, "TrayPaint") or findPart(model, "Tray")
        local function areaRect()
            return area and rectOf(area, -26)
        end
        if not areaRect() then return false, "ไม่พบพื้นที่ทาสี" end
        local function masksNow()
            local ms = {}
            for _, d in ipairs(model:GetDescendants()) do
                if d:IsA("BasePart") and d.Name == "Paper" then
                    local r = rectOf(d, 40) -- เผื่อเทปรอบกระดาษ + รัศมีแปรง
                    if r then ms[#ms + 1] = r end
                end
            end
            return ms
        end
        local function paintFrac()
            local g = miniGui()
            if not g then return nil end
            local bar, inner = findGauge(g, { ["สี"] = true, ["จุ่มสีตรงนี้"] = true })
            local fill = inner and inner[1]
            if not (bar and fill) then return nil end
            return fill.AbsoluteSize.X / math.max(bar.AbsoluteSize.X, 1)
        end
        local function paintLow()
            local g = miniGui()
            if not g then return false end
            local _, _, h = miniLabels()
            if h:find("สีหมด", 1, true) then return true end
            local bar, _, lbl = findGauge(g, { ["สี"] = true, ["จุ่มสีตรงนี้"] = true })
            if lbl and lbl.Text == "จุ่มสีตรงนี้" then return true end
            local f = paintFrac()
            return f ~= nil and f < 0.06
        end
        local function trayPoint()
            if not tray then return nil end
            local r = rectOf(tray, 0)
            if r then return Vector2.new((r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2) end
            return toScreen(tray.Position)
        end
        local function dip()
            local tp = trayPoint()
            if not tp then return end
            releaseMouse()
            -- เริ่มกดข้างนอกถาดเล็กน้อยแล้วลากเข้าไปกลางถาด แล้วขยับเบา ๆ จนหลอดเต็ม
            local from = tp + Vector2.new(30, -20)
            lastPoint = from
            mDown(from)
            task.wait(0.05)
            glide(from, tp, 0.25)
            local t0 = os.clock()
            while alive() and miniGui() and os.clock() - t0 < 6 do
                local f = paintFrac()
                if f and f >= 0.9 then break end
                lastPoint = tp + Vector2.new(math.sin(os.clock() * 7) * 10, math.cos(os.clock() * 5) * 6)
                mMove(lastPoint)
                task.wait(0.02)
            end
            mUp(lastPoint)
            task.wait(0.15)
        end
        local SPEED = 700
        local function stroke(a, b)
            local dur = math.max(0.12, (b - a).Magnitude / SPEED)
            lastPoint = a
            mDown(a)
            local t0 = os.clock()
            while true do
                if not (alive() and miniGui()) then mUp(lastPoint) return end
                local t = (os.clock() - t0) / dur
                if t >= 1 then break end
                lastPoint = a:Lerp(b, t)
                mMove(lastPoint)
                if paintLow() then
                    local here = lastPoint
                    mUp(here)
                    dip()
                    if miniGui() then stroke(here, b) end
                    return
                end
                task.wait(0.016)
            end
            lastPoint = b
            mMove(b)
            mUp(b)
        end
        -- แถวแนวนอนสลับซ้ายขวา ตัดช่วงที่ชนกระดาษ+เทปออก
        local function segments(wr, masks, offset, step)
            local segs, dir = {}, 1
            local y = wr.y0 + offset
            while y <= wr.y1 do
                local ranges = { { wr.x0, wr.x1 } }
                for _, m in ipairs(masks) do
                    if y >= m.y0 and y <= m.y1 then
                        local nr = {}
                        for _, r in ipairs(ranges) do
                            if m.x1 <= r[1] or m.x0 >= r[2] then
                                nr[#nr + 1] = r
                            else
                                if m.x0 > r[1] then nr[#nr + 1] = { r[1], m.x0 } end
                                if m.x1 < r[2] then nr[#nr + 1] = { m.x1, r[2] } end
                            end
                        end
                        ranges = nr
                    end
                end
                table.sort(ranges, function(p, q) return p[1] < q[1] end)
                if dir < 0 then
                    local rev = {}
                    for i = #ranges, 1, -1 do rev[#rev + 1] = { ranges[i][2], ranges[i][1] } end
                    ranges = rev
                end
                for _, r in ipairs(ranges) do
                    if math.abs(r[2] - r[1]) > 6 then
                        segs[#segs + 1] = { Vector2.new(r[1], y), Vector2.new(r[2], y) }
                    end
                end
                dir = -dir
                y += step
            end
            return segs
        end
        local t0 = os.clock()
        for _, off in ipairs({ 0, 14, 7, 21, 3, 17, 10 }) do
            local wr, masks = areaRect(), masksNow()
            if not wr then break end
            for _, sg in ipairs(segments(wr, masks, off, 28)) do
                if not (alive() and miniGui()) or os.clock() - t0 > 150 then
                    releaseMouse()
                    return miniGui() == nil, "ทาสีไม่จบ"
                end
                local pct = subPercent()
                if pct and pct >= 100 then break end
                if paintLow() then dip() end
                stroke(sg[1], sg[2])
                task.wait(0.02)
            end
            if not miniGui() then break end
            local pct = subPercent()
            if pct and pct >= 100 then break end
        end
        releaseMouse()
        waitFor(function() return miniGui() == nil end, 4)
        return miniGui() == nil, "ทาสีไม่ครบ"
    end

    -- ============================================================
    -- ตอกตะปู: วงสีหดเข้าหาวงขาว คลิกตอนวงสีหดมาพอดีวงขาว
    -- ============================================================
    local function playNail(site)
        local t0 = os.clock()
        local lastClick, hover = 0, nil
        while alive() and miniGui() and os.clock() - t0 < 120 do
            local g = miniGui()
            local root = frameKids(g)[1]
            local fk = frameKids(root)
            local target, ring = fk[1], fk[2]
            if target and ring and target.Visible and ring.Visible then
                local ts, rs = target.AbsoluteSize.X, ring.AbsoluteSize.X
                if ts > 20 then
                    local c = guiMid(target)
                    if not hover or (hover - c).Magnitude > 3 then hover = c mMove(c) end
                    if rs <= ts * 1.07 + 3 and os.clock() - lastClick > 0.3 then
                        lastPoint = c
                        mDown(c, true)
                        task.wait(0.03)
                        mUp(c)
                        lastClick = os.clock()
                    end
                end
            else
                hover = nil
            end
            RunService.Heartbeat:Wait()
        end
        releaseMouse()
        return miniGui() == nil, "ตะปูไม่จบ"
    end

    -- ============================================================
    -- ก่ออิฐ (เดาโครงสร้าง): ขั้น1 ปาดปูนช่องสีทอง / ขั้น2 กดตอนอิฐตรงเงาขาว / ขั้น3 คลิกฝั่งที่สูงกว่าตามลูกน้ำ
    -- ============================================================
    local function isGold(c) return c.R > 0.85 and c.G > 0.6 and c.B < 0.5 and c.G > c.B + 0.25 end
    local function isBrickCol(c) return c.R > 0.55 and c.R < 0.85 and c.G > 0.25 and c.G < 0.42 and c.B > 0.15 and c.B < 0.3 end

    -- ===== ก่ออิฐ (ข้อมูลจาก dump) =====
    -- 3 ขั้นต่อก้อน x 4 ก้อน: 1 ปาดปูน (กดค้างลากเกรียงตามช่องทอง) -> 2 วางอิฐ (กดตอนอิฐทับเงาขาว) -> 3 เคาะระดับ (คลิกฝั่งที่ลูกน้ำอยู่)
    -- กล้องเลื่อนตามช่องที่กำลังทำ ดังนั้นคำนวณพิกัดจอใหม่จากพิกัดโลกทุกเฟรม ไม่ใช้พิกัดจอเก่า
    local brickTarget -- พิกัดโลกของช่องวางอิฐล่าสุด (ใช้ตอนเคาะระดับ)
    local brickSkip = { Marker = true, PromptHolder = true }

    -- ช่องที่กำลังทำ = Bed ชิ้นเล็กสุด (Bed ยาว 6.5 คือฐานทั้งแถว)
    local function brickSlot(model)
        local live, best = nil, math.huge
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Bed" then
                local m = d.Size.X * d.Size.Z
                if m < best then live, best = d, m end
            end
        end
        return live and live.Position or nil
    end

    -- ทิศของแถวอิฐ (ซ้าย -> ขวาบนจอ) หาจาก Course ที่ไกลกันที่สุด
    local function brickRowDir(model, slot)
        local cs, minY = {}, math.huge
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Course" then
                cs[#cs + 1] = d
                minY = math.min(minY, d.Position.Y)
            end
        end
        local a, b, bd = nil, nil, 0
        for i = 1, #cs do
            for j = i + 1, #cs do
                if cs[i].Position.Y <= minY + 0.15 and cs[j].Position.Y <= minY + 0.15 then
                    local dd = (cs[i].Position - cs[j].Position).Magnitude
                    if dd > bd then a, b, bd = cs[i], cs[j], dd end
                end
            end
        end
        local dir
        if a and bd > 1.5 then
            local v = b.Position - a.Position
            dir = Vector3.new(v.X, 0, v.Z).Unit
        else
            local bed = findPart(model, "Bed")
            local cf = bed and bed.CFrame
            dir = cf and Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit or Vector3.new(0, 0, -1)
        end
        local s1, s2 = toScreen(slot), toScreen(slot + dir * 0.5)
        if s1 and s2 and s2.X < s1.X then dir = -dir end
        return dir
    end

    -- ช่องสีทอง/เหลืองที่เกมวาดบนปูน (ชิ้นส่วน 3 มิติสีเหลืองสว่าง): หาในโมเดลก่อน แล้วค่อยหารอบช่องวาง / ใต้กล้อง
    local goldPart, goldScanAt = nil, -1e9
    local function goldOk(d)
        return d and d.Parent and d:IsA("BasePart") and d.Transparency < 0.95 and isGold(d.Color)
    end
    local function scanGold(model)
        local best, bestA = nil, 400
        local function consider(d)
            if d:IsA("BasePart") and d.Transparency < 0.95 and not brickSkip[d.Name] and isGold(d.Color) then
                local r = rectOf(d, 0)
                if r then
                    local a = (r.x1 - r.x0) * (r.y1 - r.y0)
                    if a > bestA then best, bestA = d, a end
                end
            end
        end
        for _, d in ipairs(model:GetDescendants()) do consider(d) end
        if not best then
            local cam = workspace.CurrentCamera
            if cam then for _, d in ipairs(cam:GetDescendants()) do consider(d) end end
        end
        if not best then
            local sl = brickSlot(model)
            if sl then
                for _, d in ipairs(workspace:GetDescendants()) do
                    if d:IsA("BasePart") and (d.Position - sl).Magnitude < 5 then consider(d) end
                end
            end
        end
        if best then
            log("brick", "พบช่องทอง", best:GetFullName(), string.format("size=(%.1f,%.1f,%.1f)", best.Size.X, best.Size.Y, best.Size.Z))
        end
        return best
    end
    local function brickGold(model)
        if not goldOk(goldPart) then
            goldPart = nil
            if os.clock() - goldScanAt > 0.4 then
                goldScanAt = os.clock()
                goldPart = scanGold(model)
            end
        end
        if goldPart then
            local r = rectOf(goldPart, 0)
            if r then return r end
        end
        local g = miniGui()
        if g then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("Frame") and d.Visible and d.BackgroundTransparency < 0.9 and isGold(d.BackgroundColor3)
                    and d.AbsoluteSize.X > 60 and d.AbsoluteSize.Y > 20 and d.AbsolutePosition.Y > 150 then
                    local p, sz = d.AbsolutePosition, d.AbsoluteSize
                    return { x0 = p.X, x1 = p.X + sz.X, y0 = p.Y + insetY(), y1 = p.Y + sz.Y + insetY() }
                end
            end
        end
    end

    local function trowelDone(h0)
        if not miniGui() then return true end
        local _, s, h = miniLabels()
        return not (h:find("ปาดปูน", 1, true) or h:find("เกรียง", 1, true) or s:find("ปาดปูน", 1, true))
    end

    local function brickTrowel(model)
        task.wait(0.35)
        goldPart, goldScanAt = nil, -1e9
        local slot = brickSlot(model)
        local rd = slot and brickRowDir(model, slot)
        local perp = rd and Vector3.new(-rd.Z, 0, rd.X)
        local offs = { 0, 0.13, -0.13, 0 }
        local function ends(k)
            local o = offs[(k - 1) % #offs + 1]
            do
                local c0 = workspace.CurrentCamera
                local mv = c0 and c0:FindFirstChild("BuildMiniView")
                local gp = mv and mv:FindFirstChild("Guide")
                if gp and gp:IsA("BasePart") then
                    local cf = gp.CFrame
                    local c = gp.Position + Vector3.new(0, gp.Size.Y / 2, 0) + cf.LookVector * (o * 0.6)
                    local half = gp.Size.X / 2 - 0.04
                    local ga, gb = toScreen(c - cf.RightVector * half), toScreen(c + cf.RightVector * half)
                    if ga and gb then return ga, gb end
                end
            end
            local r = brickGold(model)
            if r then
                local h = r.y1 - r.y0
                local ym = (r.y0 + r.y1) / 2 + (h > 14 and o * h * 2 or 0)
                return Vector2.new(r.x0 + 5, ym), Vector2.new(r.x1 - 5, ym)
            end
            local sl = brickSlot(model)
            if sl and rd then
                brickTarget = sl
                local c = sl + perp * o
                local a, b = toScreen(c - rd * 0.64), toScreen(c + rd * 0.64)
                if a and b then return a, b end
            end
            local vp = RVXM.viewport()
            return Vector2.new(vp.X * 0.38, vp.Y * 0.62), Vector2.new(vp.X * 0.62, vp.Y * 0.64)
        end
        diagModel(model, "brick-trowel")
        local a0 = ends(1)
        log("brick", "ปาดปูน เริ่ม", string.format("(%d,%d)", a0.X, a0.Y), rd and string.format("dir=(%.2f,%.2f)", rd.X, rd.Z) or "no-dir")
        local k, t0 = 0, os.clock()
        while alive() and miniGui() and os.clock() - t0 < 25 and not trowelDone() do
            local a = ends(k + 1)
            lastPoint = a
            mDown(a)
            task.wait(0.12)
            for _ = 1, 3 do
                k += 1
                local fwd = (k % 2 == 1)
                local ts = os.clock()
                local dur = 0.62
                while alive() and miniGui() and os.clock() - ts < dur do
                    local p, q = ends(k)
                    local t = (os.clock() - ts) / dur
                    lastPoint = fwd and p:Lerp(q, t) or q:Lerp(p, t)
                    mMove(lastPoint)
                    RunService.Heartbeat:Wait()
                end
                local p, q = ends(k)
                lastPoint = fwd and q or p
                mMove(lastPoint)
                if trowelDone() then break end
                -- ขยับไปแถวถัดไป (ยังกดค้าง)
                local n1, n2 = ends(k + 1)
                glide(lastPoint, (k % 2 == 1) and n2 or n1, 0.12)
            end
            mUp(lastPoint)
            task.wait(0.25)
        end
        releaseMouse()
        task.wait(0.25)
    end

    local function brickFindShadow(model)
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and not brickSkip[d.Name] then
                local c, n = d.Color, d.Name:lower()
                if n:find("shadow") or n:find("ghost") or n:find("outline") or n:find("silhouette") or n:find("target")
                    or (d.Transparency > 0.1 and d.Transparency < 0.98 and c.R > 0.85 and c.G > 0.85 and c.B > 0.85) then
                    return d
                end
            end
        end
    end

    local placingCache = { t = -1, v = false }
    local function placingNow()
        local g = miniGui()
        if not g then return false end
        local nowT = os.clock()
        if nowT - placingCache.t < 0.1 then return placingCache.v end
        local v = false
        local _, s, h = miniLabels()
        if (h:find("เงาสีขาว", 1, true) or s:find("วางอิฐ", 1, true)) then v = true end
        if not v then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible then
                    local t = d.Text
                    if t:find("เงาสีขาว", 1, true) or t:find("วางอิฐ", 1, true) then v = true break end
                end
            end
        end
        placingCache.t, placingCache.v = nowT, v
        return v
    end

    -- อ่านป้ายผลลัพธ์ใหม่ (เบี้ยว/เป๊ะ/ดี/ผิดฝั่ง/ได้ระดับ) ที่เกิดหลังจากจุดที่ snapshot ไว้
    local function fbSnap()
        local set = {}
        local g = miniGui()
        if g then for _, d in ipairs(g:GetDescendants()) do if d:IsA("TextLabel") then set[d] = d.Text end end end
        return set
    end
    local function fbNew(set)
        local g = miniGui()
        local out = ""
        if g then
            for _, d in ipairs(g:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible and (set[d] == nil or set[d] ~= d.Text) then out = out .. d.Text .. "|" end
            end
        end
        return out
    end
    local placeLat = 0.05 -- วินาทีที่ต้องคลิกก่อนอิฐถึงเงา (ชดเชยดีเลย์) เรียนรู้เองจากผลเบี้ยว/เป๊ะ
    local placeDir, placeStep, placeFails = -1, 0.03, 0 -- ปีนเขาหาค่าที่ดี: เบี้ยวติดกัน 2 ครั้ง -> กลับทิศ + ลดก้าว

    local function brickPlaceLegacy(model)
        local t0 = os.clock()
        local prev, prevT = {}, os.clock()
        local mover, lastMove = nil, os.clock()
        local lastPos, vel = nil, nil
        local lastClick, logged = -1e9, false
        local parts, shadow, slot, refreshAt = {}, nil, nil, -1e9
        local chkAt = -1e9
        local lastAlong = 0
        local vp0 = RVXM.viewport()
        local safeP = Vector2.new(vp0.X * 0.5, vp0.Y * 0.6)
        pcall(mMove, safeP)
        diagModel(model, "brick-place")
        -- คลิกเร็ว: กดลง-ปล่อยภายใน 1 เฟรม ณ จุดที่วางเมาส์ไว้แล้ว
        local function quickClick(p)
            lastPoint = p
            mDown(p, true)
            RunService.Heartbeat:Wait()
            mUp(p)
        end
        while alive() and miniGui() and os.clock() - t0 < 20 do
            RunService.Heartbeat:Wait()
            local now = os.clock()
            local dt = math.max(now - prevT, 1e-3)
            prevT = now
            if now - chkAt > 0.1 then
                chkAt = now
                if not placingNow() then break end
            end
            if now - refreshAt > 0.25 then
                refreshAt = now
                parts = {}
                for _, d in ipairs(model:GetDescendants()) do
                    if d:IsA("BasePart") and not brickSkip[d.Name] and d.Transparency < 0.95 then parts[#parts + 1] = d end
                end
                shadow = brickFindShadow(model)
                slot = brickSlot(model)
            end
            -- วัดการเคลื่อนที่ของทุกชิ้น (อัปเดต prev ทุกเฟรม) แล้วเลือกชิ้นที่ขยับ โดยยึดชิ้นเดิมไว้ถ้ายังขยับอยู่ (ไม่สลับไปมา)
            local best, bestMv = nil, 0.004
            local moverMv = 0
            for i = 1, #parts do
                local d = parts[i]
                if d.Parent and d ~= shadow then
                    local p0 = prev[d]
                    local p1 = d.Position
                    prev[d] = p1
                    if p0 then
                        local mv = (p1 - p0).Magnitude
                        if d == mover then moverMv = mv end
                        if mv > bestMv then best, bestMv = d, mv end
                    end
                end
            end
            if mover and mover.Parent and (moverMv > 0.002 or now - lastMove < 0.25) then
                if moverMv > 0.002 then lastMove = now end
            elseif best then
                mover, lastMove, lastPos, vel = best, now, nil, nil
            else
                mover = nil
            end
            local target = shadow and shadow.Position or slot
            if mover and target then
                if not logged then
                    logged = true
                    log("brick", "วางอิฐ", "mover=" .. mover.Name, "target=" .. (shadow and shadow.Name or "slot"))
                end
                brickTarget = target
                local pos = mover.Position
                if lastPos then
                    local v = (pos - lastPos) / dt
                    vel = vel and vel:Lerp(v, 0.5) or v
                end
                lastPos = pos
                local rel = target - pos
                local sp = vel and vel.Magnitude or 0
                local go = false
                if sp > 0.3 then
                    -- คิดตามแนวเคลื่อนที่: ระยะที่เหลือถึงเงาตามทิศวิ่ง / ระยะเฉียงจากแนววิ่ง
                    local u = vel.Unit
                    local along = rel:Dot(u)
                    local lateral = (rel - u * along).Magnitude
                    if lateral < 1.2 then
                        -- [FIX] คลิกตรงเวลา: คำนวณเวลาที่เหลือก่อนถึงจุดคลิก (along = sp*lat) แทนรอเฟรมถัดไป (เฟรมละ ~0.17 stud ที่ความเร็ว 10)
                        local tLeft = (along - sp * placeLat) / sp
                        go = tLeft <= dt * 1.2 and along > -0.6; lastAlong = along
                        if go and tLeft > 0.002 then
                            local tk = os.clock() + math.min(tLeft, 0.03)
                            while os.clock() < tk do end -- spin สั้น ๆ (<30ms) ให้คลิกตรงเวลา
                        end
                    else
                        go = rel.Magnitude <= math.max(0.12, sp * placeLat)
                    end
                else
                    go = rel.Magnitude <= 0.12
                end
                if go and now - lastClick > 0.6 then
                    lastClick = now
                    local snap = fbSnap()
                    quickClick(safeP)
                    -- [FIX] รอผลแบบโพลล์ ออกทันทีที่ป้ายขึ้น (เดิมหน่วงตายตัว 0.3 วิ)
                    local fb, tw = "", os.clock()
                    while os.clock() - tw < 0.35 do
                        RunService.Heartbeat:Wait()
                        fb = fbNew(snap)
                        if fb ~= "" then break end
                    end
                    -- เรียนรู้แบบปีนเขา: เบี้ยว -> ขยับ lat ไปทางเดิม ถ้าเบี้ยวติดกัน 2 ครั้งให้กลับทิศและลดก้าว
                    if fb:find("เบี้ยว", 1, true) then
                        placeFails = placeFails + 1
                        if placeFails >= 2 then
                            placeDir, placeStep, placeFails = -placeDir, math.max(0.01, placeStep * 0.7), 0
                        end
                        placeLat = math.clamp(placeLat + placeDir * placeStep, -0.05, 0.4)
                    elseif fb:find("เป๊ะ", 1, true) or fb:find("ดี", 1, true) then
                        placeFails = 0
                    end
                    log("brick", "คลิกวาง", string.format("along=%.2f speed=%.2f lat=%.2f ผล=%s", lastAlong, sp, placeLat, fb))
                    vel, lastPos = nil, nil
                    prevT = os.clock()
                end
            elseif now - t0 > 3 and now - lastClick > 1.2 then
                -- ไม่เจอชิ้นส่วนที่ขยับ: คลิกเป็นจังหวะ (สำรอง)
                lastClick = now
                quickClick(safeP)
            end
        end
    end

    -- [FIX brick 2026-12-07] วางอิฐ: ตามดั้ม อิฐ/เงา/ช่องทอง อยู่ใน Camera.BuildMiniView (ไม่ใช่ในโมเดลไซต์)
    -- อิฐแกว่งแบบไซน์ตามแกนแถว กว้าง +-0.449 รอบเงา (Ghost) เร็วขึ้นทุกก้อน -> ทำนายจังหวะผ่านกลางแล้วคลิก
    local function brickPlace(model)
        local cam = workspace.CurrentCamera
        local folder = cam and cam:FindFirstChild("BuildMiniView")
        local tw0 = os.clock()
        while not folder and miniGui() and os.clock() - tw0 < 2 do
            task.wait(0.1)
            cam = workspace.CurrentCamera
            folder = cam and cam:FindFirstChild("BuildMiniView")
        end
        if not folder then return brickPlaceLegacy(model) end
        brickSkip.__placed = brickSkip.__placed or setmetatable({}, { __mode = "k" })
        local placed = brickSkip.__placed
        local vp0 = RVXM.viewport()
        local safeP = Vector2.new(vp0.X * 0.5, vp0.Y * 0.62)
        pcall(mMove, safeP)
        local brick, ghost, lastS, lastT, v
        local peak, lastClick, clickedBrick = 0, -1e9, nil
        local tStart, lastLog = os.clock(), 0
        while alive() and miniGui() and os.clock() - tStart < 20 do
            RunService.Heartbeat:Wait()
            if not placingNow() then break end
            ghost = folder:FindFirstChild("Ghost") or ghost
            local b
            for _, d in ipairs(folder:GetChildren()) do
                if d.Name == "Brick" and d:IsA("BasePart") and not placed[d] then b = d end
            end
            if b ~= brick then brick, lastS, v, peak = b, nil, nil, 0 end
            if not brick and os.clock() - tStart > 5 then return brickPlaceLegacy(model) end
            if brick and brick.Parent and ghost and ghost.Parent then
                local now = os.clock()
                -- [FIX 2026-12-07] วัดเฉพาะบนระนาบแนวราบ: อิฐลอยสูงกว่าเงา ~0.7 ตลอด ถ้ารวมแกนสูงด้วย lateral จะเกิน 0.4 เสมอ
                -- แล้ว peak ไม่เคยขึ้น ทำให้ไม่คลิกเลย (เงียบนิ่งอย่างที่เห็น)
                local rel = brick.Position - ghost.Position
                rel = Vector3.new(rel.X, 0, rel.Z)
                local right = ghost.CFrame.RightVector
                right = Vector3.new(right.X, 0, right.Z)
                if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) else right = right.Unit end
                local s = rel:Dot(right)
                local lateral = (rel - right * s).Magnitude
                brickTarget = ghost.Position
                if lastS then
                    local vv = (s - lastS) / math.max(now - lastT, 1e-3)
                    v = v and (v * 0.4 + vv * 0.6) or vv
                end
                lastS, lastT = s, now
                if math.abs(s) < 0.7 and lateral < 0.4 then peak = math.max(peak, math.abs(s)) end
                if now - lastLog > 1 then
                    lastLog = now
                    log("brick", "ติดตามอิฐ", string.format("s=%.3f lat=%.3f peak=%.3f v=%s lat0=%.3f", s, lateral, peak, v and string.format("%.2f", v) or "-", placeLat))
                end
                if v and peak >= 0.35 and math.abs(s) < 0.35 and s * v < 0 and math.abs(v) > 0.3 and now - lastClick > 0.6 then
                    local tc = -s / v
                    if tc <= placeLat + 0.016 then
                        local wait = tc - placeLat
                        if wait > 0.001 then
                            local tk = os.clock() + math.min(wait, 0.03)
                            while os.clock() < tk do end
                        end
                        lastClick = os.clock()
                        clickedBrick = brick
                        local snap = fbSnap()
                        lastPoint = safeP
                        mDown(safeP, true)
                        RunService.Heartbeat:Wait()
                        mUp(safeP)
                        local fb, tw = "", os.clock()
                        while os.clock() - tw < 0.35 do
                            RunService.Heartbeat:Wait()
                            fb = fbNew(snap)
                            if fb ~= "" then break end
                        end
                        if fb:find("เบี้ยว", 1, true) then
                            placeFails = placeFails + 1
                            if placeFails >= 2 then
                                placeDir, placeStep, placeFails = -placeDir, math.max(0.01, placeStep * 0.7), 0
                            end
                            placeLat = math.clamp(placeLat + placeDir * placeStep, -0.05, 0.4)
                        elseif fb ~= "" then
                            placeFails = 0
                        end
                        log("brick", "คลิกวาง", string.format("s=%.3f v=%.2f tc=%.3f lat=%.3f ผล=%s", s, v, tc, placeLat, fb))
                        v, lastS = nil, nil
                    end
                end
            end
        end
        if clickedBrick then placed[clickedBrick] = true end
    end

    -- ก้อนอิฐที่วางแล้ว (อยู่ใกล้ช่องเป้าหมายที่สุด สีอิฐ) ใช้หาตำแหน่งจริงของก้อนบนจอตอนเคาะระดับ
    local function brickPiece(model)
        local cands = {}
        local s1 = brickSlot(model)
        if s1 then cands[#cands + 1] = s1 end
        if brickTarget then cands[#cands + 1] = brickTarget end
        if #cands == 0 then return nil end
        local best, by = nil, -math.huge
        for _, d in ipairs(model:GetDescendants()) do
            if d:IsA("BasePart") and d.Transparency < 0.5 and isBrickCol(d.Color) and not brickSkip[d.Name] then
                for _, sl in ipairs(cands) do
                    local fd = Vector3.new(d.Position.X - sl.X, 0, d.Position.Z - sl.Z).Magnitude
                    if fd < 1.0 and d.Position.Y > by then best, by = d, d.Position.Y break end
                end
            end
        end
        return best
    end

    local levelRule, levelPrevOff = 1, nil
    local levelInSince = nil
    local function brickGauge()
        local g = miniGui()
        if not g then return end
        local tk, bb = {}, nil
        for _, d in ipairs(g:GetDescendants()) do
            if d:IsA("Frame") and d.Visible then
                local sz = d.AbsoluteSize
                if sz.X <= 8 and sz.Y >= 25 and sz.Y <= 60 then tk[#tk + 1] = d
                elseif sz.X >= 30 and sz.X <= 70 and sz.Y >= 14 and sz.Y <= 32 then bb = d end
            end
        end
        if not bb or #tk < 2 then return end
        -- เลือกขีดสองอันที่อยู่แถวเดียวกับลูกน้ำ (Y ใกล้กัน) และใกล้ที่สุด
        local by = bb.AbsolutePosition.Y + bb.AbsoluteSize.Y / 2
        local c = {}
        for _, t in ipairs(tk) do
            if math.abs(t.AbsolutePosition.Y + t.AbsoluteSize.Y / 2 - by) < 30 then c[#c + 1] = t end
        end
        if #c < 2 then return end
        table.sort(c, function(p, q) return p.AbsolutePosition.X < q.AbsolutePosition.X end)
        return { c[1], c[#c] }, bb
    end

    -- อ่านตำแหน่งลูกน้ำเทียบกลางโซน: คืน off (ลบ = ซ้าย / บวก = ขวา), ครึ่งความกว้างโซน
    local function bubbleOff()
        local ticks, bubble = brickGauge()
        if not ticks then return nil end
        local x1, x2 = ticks[1].AbsolutePosition.X + 2, ticks[2].AbsolutePosition.X + 2
        local mid, half = (x1 + x2) / 2, math.abs(x2 - x1) / 2
        return (bubble.AbsolutePosition.X + bubble.AbsoluteSize.X / 2) - mid, half
    end

    -- หาฝั่งที่สูงกว่าจากตัวก้อนอิฐจริงใน 3D แล้วคืนจุดบนจอที่ต้องคลิก
    local function higherPoint(model)
        local piece = brickPiece(model)
        if not piece then return nil end
        local cf, sz = piece.CFrame, piece.Size
        local axis, len
        if sz.X >= sz.Z then axis, len = cf.RightVector, sz.X else axis, len = cf.LookVector, sz.Z end
        local diff = math.abs(axis.Y) * len
        local dir = (axis.Y >= 0) and axis or -axis
        if levelRule < 0 then dir = -dir end
        local pt = piece.Position + dir * (len * 0.3) + cf.UpVector * (sz.Y / 2)
        local sp = toScreen(pt)
        return sp, diff, dir, piece
    end

    -- [FIX 2026-12-06] กติกาเคาะระดับ ยืนยันจากดั้มมือเล่น 18/18 ครั้ง:
    --   ลูกน้ำอยู่ขวาของโซน -> คลิกฝั่งขวาของก้อนอิฐ (ดันลูกน้ำกลับเข้ากลาง) / ลูกน้ำอยู่ซ้าย -> คลิกฝั่งซ้าย
    --   คลิกฝั่งตรงข้ามเมื่อไหร่ได้ "ผิดฝั่ง!" และลูกน้ำเลื่อนหนีโซนไปอีก
    -- โหมด "bubble" = ใช้ลูกน้ำเป็นตัวตัดสิน (ค่าเริ่มต้น), โหมด "3d" = ใช้ปลายก้อนอิฐที่สูงกว่า (สำรอง)
    -- สลับโหมดเมื่อ "ผิดฝั่ง" ติดกัน 2 ครั้ง (ไม่พลิกตั้งแต่ครั้งแรกเหมือนเดิม เพราะครั้งเดียวอาจแค่คลิกช้าตอนลูกน้ำเลื่อน)
    local levelClickAt, levelSnap, levelFlipT = -1e9, nil, -1e9
    -- [FIX2] ผิดฝั่ง = ลองวิธีถัดไปทันที (ไม่รอ 2 ครั้ง): bubble+ -> bubble- -> 3d+ -> 3d- แล้ววนใหม่
    -- วิธีที่ใช้ได้ผล (ไม่ขึ้นผิดฝั่ง) จะค้างไว้ใช้ต่อทุกก้อน
    local LEVEL_VARIANTS = { { "bubble", 1 }, { "bubble", -1 }, { "3d", 1 }, { "3d", -1 } }
    local levelVar, levelMode, levelFails = 1, "bubble", 0
    local LEVEL_OFFSET = 120 -- px จากกลางก้อนอิฐ
    local LEVEL_LOOKAHEAD, LEVEL_DEAD, levelHist = 0.2, 0.3, nil -- วินาทีล่วงหน้า / ช่องกลางที่ไม่เคาะ (สัดส่วนครึ่งโซน)
    local function brickLevel(model)
        local now = os.clock()
        if levelSnap then
            if now - levelClickAt > 0.18 then
                local t = fbNew(levelSnap)
                levelSnap = nil
                if t:find("ผิดฝั่ง", 1, true) then
                    levelFails = levelFails + 1
                    if now - levelFlipT > 0.8 then
                        levelVar = levelVar % #LEVEL_VARIANTS + 1
                        levelMode, levelRule = LEVEL_VARIANTS[levelVar][1], LEVEL_VARIANTS[levelVar][2]
                        levelFlipT = now
                        log("brick", "ผิดฝั่ง -> ลองวิธีถัดไป", string.format("mode=%s sign=%d", levelMode, levelRule))
                    end
                elseif t ~= "" then
                    levelFails = 0
                end
            else
                RunService.Heartbeat:Wait()
                return
            end
        end
        local off, half = bubbleOff()
        -- [FIX] เล็งให้ลูกน้ำอยู่ "กลาง" ไม่ใช่แค่ในโซน: ประมาณตำแหน่งล่วงหน้าจากความเร็วลูกน้ำ
        -- ถ้าเคาะเกินไปอีกฝั่ง ค่า off จะเปลี่ยนเครื่องหมาย แล้วรอบถัดไปจะเคาะอีกฝั่งเอง
        if off then
            local t = os.clock()
            local vel = 0
            if levelHist and t - levelHist.t < 0.5 and t > levelHist.t then
                vel = (off - levelHist.off) / (t - levelHist.t)
            end
            levelHist = { off = off, t = t }
            local pred = off + vel * LEVEL_LOOKAHEAD
            local dead = math.max(6, (half or 27) * LEVEL_DEAD)
            if math.abs(pred) <= dead and math.abs(off) <= (half or 27) then
                RunService.Heartbeat:Wait()
                return -- ใกล้กลางแล้ว/กำลังไหลเข้ากลาง: ยังไม่เคาะ
            end
            off = pred -- ใช้ค่าที่ทำนายตัดสินใจฝั่ง
        end
        local sp, diff, how
        if levelMode == "bubble" and off then
            -- จุดอ้างอิง = กลางก้อนอิฐบนจอ (ดั้มชี้ว่าอยู่ราว x≈965-985 กลางจอ)
            local vp = RVXM.viewport()
            local ref, rc
            local piece = brickPiece(model)
            if piece then
                local r = rectOf(piece, 0)
                if r then rc = r; ref = Vector2.new((r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2) end
                ref = ref or toScreen(piece.Position)
            end
            if not ref then
                local sl = brickSlot(model)
                ref = sl and toScreen(sl)
            end
            if not ref then ref = Vector2.new(vp.X / 2, vp.Y * 0.68) end
            -- [FIX3] แถบลูกน้ำลอยอยู่เหนือก้อนที่กำลังเคาะ => กลางแถบ (กึ่งกลางขีดสองอัน) = กลางก้อนบนจอ
            -- เชื่อถือได้กว่า brickPiece (ซึ่งอาจหยิบก้อนอื่นในแถว ทำให้คลิกผิดฝั่งทั้งที่ตรรกะถูก)
            local gt = brickGauge()
            if gt then
                local gx = (gt[1].AbsolutePosition.X + gt[2].AbsolutePosition.X) / 2 + 2
                ref = Vector2.new(gx, ref.Y)
                rc = nil
            end
            local side = ((off < 0) and -1 or 1) * LEVEL_VARIANTS[levelVar][2]
            -- ระยะคลิกจากกลาง: ไม่เกินครึ่งความกว้างก้อนบนจอ เพื่อให้ตกบนตัวก้อนเสมอ
            local off2 = LEVEL_OFFSET
            if rc then off2 = math.clamp((rc.x1 - rc.x0) * 0.35, 30, LEVEL_OFFSET) end
            local refY = ref.Y
            if brickTarget then
                local ts = toScreen(brickTarget)
                if ts then refY = ts.Y end
            end
            refY = math.clamp(refY, vp.Y * 0.3, vp.Y * 0.85)
            sp = Vector2.new(math.clamp(ref.X + side * off2, 40, vp.X - 40), refY)
            how = "bubble" .. (gt and ":gauge" or ":piece") .. string.format(" ref=(%d,%d)", ref.X, ref.Y)
        else
            local dir
            sp, diff, dir = higherPoint(model)
            how = "3d"
            if not sp or (diff or 0) < 0.02 then
                if not off then task.wait(0.05) return end
                local vp = RVXM.viewport()
                local base = (brickSlot(model) and toScreen(brickSlot(model))) or Vector2.new(vp.X / 2, vp.Y * 0.68)
                sp = base + Vector2.new((off < 0 and -1 or 1) * LEVEL_OFFSET, 0)
                how = "3d-fallback"
            end
        end
        levelSnap = fbSnap()
        levelClickAt = os.clock()
        log("brick", "เคาะระดับ", string.format("mode=%s bubbleOff=%s at=(%d,%d)", how, off and string.format("%.0f", off) or "nil", sp.X, sp.Y))
        tapAt(sp, 0.04)
    end

    local function playBrick(site)
        local model = site.model
        local t0 = os.clock()
        levelPrevOff, brickTarget = nil, nil
        while alive() and miniGui() and os.clock() - t0 < 150 do
            local _, s, h = miniLabels()
            if h:find("เงาสีขาว", 1, true) or s:find("วางอิฐ", 1, true) then local ok, e = pcall(brickPlace, model) if not ok then warn("[brick place]", e) task.wait(0.1) end
            elseif h:find("ลูกน้ำ", 1, true) or s:find("เคาะระดับ", 1, true) then local ok, e = pcall(brickLevel, model) if not ok then warn("[brick level]", e) task.wait(0.1) end
            elseif h:find("เกรียง", 1, true) or h:find("ปาดปูน", 1, true) or s:find("ปาดปูน", 1, true) then
                levelPrevOff = nil
                brickTrowel(model)
            else task.wait(0.12) end
        end
        releaseMouse()
        return miniGui() == nil, "ก่ออิฐไม่จบ"
    end

    -- ============================================================
    -- เชื่อมเหล็ก (เดาโครงสร้าง): กดค้างที่จุดเริ่ม ลากตามรอยต่อ คุมความเร็วให้ตัวชี้อยู่ช่องเขียว
    -- ============================================================
    -- แนวเชื่อม = ขอบยาว 2 ด้านของแผ่นต่อคาน (Splice) / edge 1 = ขอบไกลบนจอ, edge 2 = ขอบใกล้
    -- คืน pointAt(edge, u) = พิกัดโลกที่ระยะ u สตั๊ดจากปลายซ้ายบนจอ, ความยาวแผ่น
    local function weldGeom(model)
        local sp = findPart(model, "Splice")
        if not sp then return nil end
        local cf, sz = sp.CFrame, sp.Size
        local ax, len, wd, wid
        if sz.X >= sz.Z then
            ax, len, wd, wid = cf.RightVector, sz.X, cf.LookVector, sz.Z
        else
            ax, len, wd, wid = cf.LookVector, sz.Z, cf.RightVector, sz.X
        end
        local top = sp.Position + Vector3.new(0, sz.Y / 2, 0)
        local off = math.max(wid / 2 - 0.05, 0.05)
        local e1, e2 = top - wd * off, top + wd * off
        local s1, s2 = toScreen(e1), toScreen(e2)
        if not (s1 and s2) then return nil end
        local far, near = e1, e2
        if s1.Y > s2.Y then far, near = e2, e1 end
        local pa, pb = toScreen(far - ax * len / 2), toScreen(far + ax * len / 2)
        if not (pa and pb) then return nil end
        local dirv = ax
        if pa.X > pb.X then dirv = -ax end
        local bases = { far, near }
        local function pointAt(edge, u)
            return bases[edge] - dirv * (len / 2 - 0.05) + dirv * u
        end
        return pointAt, len
    end

    -- หาจุดเขียว "จริง" ที่เกมวาดไว้ (GUI วงกลมเขียว หรือชิ้นส่วน 3 มิติสีเขียวขนาดเล็ก) คืนพิกัดจอ
    local function isGreenCol(c) return c.G > 0.55 and c.R < 0.42 and c.B < 0.5 and c.G - c.R > 0.25 end
    local function findGreenDot(model)
        -- 1) GUI: วัตถุสี่เหลี่ยมจัตุรัสเล็ก ๆ สีเขียว (ไม่ใช่แถบความเร็วที่เป็นแท่งยาว)
        local pg = gui
        if pg then
            for _, sg in ipairs(pg:GetChildren()) do
                if sg:IsA("ScreenGui") and sg.Enabled then
                    for _, d in ipairs(sg:GetDescendants()) do
                        if d:IsA("GuiObject") and d.Visible then
                            local s = d.AbsoluteSize
                            if s.X >= 14 and s.X <= 90 and math.abs(s.X - s.Y) <= 8 then
                                local okc = false
                                if d.BackgroundTransparency < 0.6 and isGreenCol(d.BackgroundColor3) then okc = true end
                                if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.ImageTransparency < 0.6 and isGreenCol(d.ImageColor3) then okc = true end
                                if okc then
                                    local p = d.AbsolutePosition
                                    return Vector2.new(p.X + s.X / 2, p.Y + s.Y / 2 + insetY()), "gui:" .. d:GetFullName()
                                end
                            end
                        end
                    end
                end
            end
        end
        -- 2) 3 มิติ: ชิ้นส่วนเล็กสีเขียวในจุดงาน / กล้อง / ชั้นบนสุดของ workspace
        local roots = { model, workspace.CurrentCamera }
        for _, ch in ipairs(workspace:GetChildren()) do
            if ch:IsA("BasePart") or ch:IsA("Model") or ch:IsA("Folder") then
                if ch ~= model and ch.Name ~= "Terrain" and #ch:GetChildren() < 40 then roots[#roots + 1] = ch end
            end
        end
        for _, r in ipairs(roots) do
            if r then
                local list = r:IsA("BasePart") and { r } or r:GetDescendants()
                for _, d in ipairs(list) do
                    if d:IsA("BasePart") and d.Transparency < 0.9 and d.Size.Magnitude < 1.6 and isGreenCol(d.Color)
                        and not (d.Name == "Gas" or d.Name == "GasCap") then
                        local sp = toScreen(d.Position)
                        if sp then return sp, "part:" .. d:GetFullName() end
                    end
                end
            end
        end
    end

    local function weldInfo()
        local _, s = miniLabels()
        local k, n = s:match("(%d+)/(%d+)")
        local pct = s:match("(%d+)%%")
        return tonumber(k) or 1, tonumber(n) or 2, tonumber(pct) or 0
    end

    -- เลือกแนว (edge) และระยะเริ่ม u ที่ใกล้จุดเขียวที่สุดบนจอ
    local function locateOnSeam(pointAt, len, dot)
        local bestE, bestU, bestD, bestP = 1, 0, math.huge, nil
        for e = 1, 2 do
            local u = 0
            while u <= len * 0.98 do
                local p = toScreen(pointAt(e, u))
                if p then
                    local d = (p - dot).Magnitude
                    if d < bestD then bestE, bestU, bestD, bestP = e, u, d, p end
                end
                u += 0.04
            end
        end
        return bestE, bestU, bestD, bestP
    end

    local function playWeld(site)
        local model = site.model
        task.wait(0.4)
        local speedLabels = { ["เร็วไป"] = true, ["ความเร็วพอดี"] = true, ["ช้าไป"] = true }
        local v = 0.75 -- สตั๊ด/วินาที
        local t0 = os.clock()
        local lastK = nil
        local noDot = 0
        while alive() and miniGui() and os.clock() - t0 < 150 do
            local k, n, pct = weldInfo()
            if lastK and k ~= lastK then task.wait(1.0) end -- เปลี่ยนแนวใหม่ รอให้จุดเขียวย้าย
            lastK = k
            local pointAt, len = weldGeom(model)
            if not pointAt then
                diagModel(model, "weld")
                task.wait(0.3)
            else
                local dot, why = findGreenDot(model)
                local edge, u, offset
                if dot then
                    local e, u0, dd, gp = locateOnSeam(pointAt, len, dot)
                    edge, u = e, u0
                    offset = dot - gp -- ชดเชยให้เริ่มตรงจุดเขียวเป๊ะ
                    log("weld", "จุดเขียว", why, string.format("(%.0f,%.0f)", dot.X, dot.Y), "แนว", edge, "u", string.format("%.2f", u), "ห่าง", string.format("%.0f", dd))
                    noDot = 0
                else
                    noDot += 1
                    log("weld", "ไม่พบจุดเขียว ครั้งที่", noDot, "k", k, "pct", pct)
                    if noDot < 3 then
                        task.wait(0.4)
                    else
                        edge = (k % 2 == 1) and 1 or 2
                        u = math.clamp(pct / 100, 0, 0.98) * len * 0.74
                        offset = Vector2.new(0, 0)
                    end
                end
                local sc = edge and toScreen(pointAt(edge, u))
                if sc then
                    sc = sc + offset
                    lastPoint = sc
                    mDown(sc)
                    task.wait(0.12)
                    local last = os.clock()
                    local lastChange, lastPct = os.clock(), pct
                    while alive() and miniGui() do
                        local now = os.clock()
                        local dt = math.min(now - last, 0.05)
                        last = now
                        local g = miniGui()
                        local bar, inner = findGauge(g, speedLabels)
                        local zone, marker = inner and inner[1], inner and inner[2]
                        if bar and zone and marker then
                            local barW = math.max(bar.AbsoluteSize.X, 1)
                            local zc = (zone.AbsolutePosition.X + zone.AbsoluteSize.X / 2 - bar.AbsolutePosition.X) / barW
                            local mc = (marker.AbsolutePosition.X + marker.AbsoluteSize.X / 2 - bar.AbsolutePosition.X) / barW
                            local e = math.clamp(mc - zc, -0.5, 0.5)
                            v = math.clamp(v * (1 - 1.6 * e * dt * 3), 0.25, 1.6)
                        end
                        local k2, _, p2 = weldInfo()
                        if k2 ~= k or p2 >= 100 then break end
                        if p2 > lastPct then lastPct, lastChange = p2, now end
                        if now - lastChange > 2.5 then break end -- ไม่คืบหน้า -> ปล่อยแล้วหาจุดเขียวใหม่
                        u = math.min(u + v * dt, len * 0.98) -- ลากให้สุดแนวจนกว่าจะ 100%
                        local p = toScreen(pointAt(edge, u))
                        if p then lastPoint = p + offset mMove(lastPoint) end
                        RunService.Heartbeat:Wait()
                    end
                    mUp(lastPoint)
                    task.wait(0.6)
                end
            end
        end
        releaseMouse()
        waitFor(function() return miniGui() == nil end, 4)
        return miniGui() == nil, "เชื่อมไม่จบ"
    end

    -- ============================================================
    -- เจาะพื้นปูน / ทุบหิน (kind = drill): กดค้างเมาส์ ดูแถบความร้อน ปล่อยพักก่อนร้อนเกิน ถ้า % จุดนี้ไม่ขึ้นให้ขยับหาตำแหน่ง
    -- ป้ายความคืบหน้า "จุดเจาะ n/5 · จุดนี้ p%" / "จุดทุบ n/4 · จุดนี้ p%" (พอร์ตจากสคริปต์ทดลองของผู้ใช้)
    -- ============================================================
    -- [DRILL-3STAR] ปล่อยเร็วขึ้นก่อนร้อนเกิน (HOT_MARGIN 0.05->0.10 + ทำนายด้วยความเร็วที่หลอดขึ้น LOOKAHEAD)
    -- และอยู่ที่จุดเดิมนานขึ้นก่อนขยับหาจุดใหม่ (PROBE_TIME 0.55->1.2) เพื่อไม่ให้เมาส์หลุดจากจุดที่กำลังเจาะอยู่
    local DRILL = { HOT_MARGIN = 0.10, COOL_TO = 0.30, PROBE_TIME = 1.2, AFTER_SPOT = 0.95, START_X = 0.49, START_Y = 0.50,
        LOOKAHEAD = 0.14, REPRESS_GRACE = 0.8 }
    local DRILL_PROBES = {
        { 0, 0 }, { -40, 0 }, { 40, 0 }, { 0, -30 }, { 0, 30 },
        { -80, 0 }, { 80, 0 }, { -40, -30 }, { 40, 30 }, { -40, 30 }, { 40, -30 },
        { -120, 0 }, { 120, 0 }, { 0, -60 }, { 0, 60 },
        { -160, 0 }, { 160, 0 }, { -80, -50 }, { 80, 50 }, { -80, 50 }, { 80, -50 },
        { -220, 0 }, { 220, 0 }, { -300, 0 }, { 300, 0 },
    }
    local function drillParts(root)
        local prog, heatLabel
        for _, o in ipairs(root:GetDescendants()) do
            if o:IsA("TextLabel") then
                local tx = o.Text
                if not heatLabel and (tx == "ความร้อน" or tx == "พักเครื่อง") then heatLabel = o end
                if not prog and tx:find("จุด", 1, true) == 1 and tx:find("%d+/%d+") then prog = o end
            end
        end
        if not (prog and heatLabel) then return nil end
        local track
        for _, c in ipairs(heatLabel.Parent:GetChildren()) do
            if c:IsA("Frame") then track = c break end
        end
        if not track then return nil end
        local zone, fill
        for _, c in ipairs(track:GetChildren()) do
            if c:IsA("Frame") then
                if not zone then zone = c
                elseif c.ZIndex > zone.ZIndex then fill = c
                else fill, zone = zone, c end
            end
        end
        if not (zone and fill) then return nil end
        return { prog = prog, heat = heatLabel, track = track, zone = zone, fill = fill }
    end
    local function drillState(parts)
        local tw = parts.track.AbsoluteSize.X
        if tw < 1 then return nil end
        local st = {}
        st.ratio = parts.fill.AbsoluteSize.X / tw
        st.zoneStart = (parts.zone.AbsolutePosition.X - parts.track.AbsolutePosition.X) / tw
        st.overheat = (parts.heat.Text == "พักเครื่อง")
        local tx = parts.prog.Text
        local k, n = tx:match("(%d+)/(%d+)")
        st.k, st.n = tonumber(k) or 0, tonumber(n) or 0
        st.pct = tonumber(tx:match("(%d+)%%"))
        st.text = tx
        return st
    end
    local function drillFinished(root)
        for _, o in ipairs(root:GetDescendants()) do
            if o:IsA("TextLabel") and o.Visible and o.Text:find("เสร็จ!", 1, true) then return true end
        end
        return false
    end

    -- [DRILL-3STAR] หาตัวชี้จุดเจาะบนหน้าจอ (ถ้ามี) เพื่อเล็งให้ตรง / เดาจากชื่อ GuiObject (spot/target/hole/crack/point/mark/aim)
    local function drillMarker(root, parts)
        local best
        for _, o in ipairs(root:GetDescendants()) do
            if o:IsA("GuiObject") and o.Visible and not o:IsA("TextLabel") and not o:IsA("TextButton")
                and not o:IsDescendantOf(parts.track) and o ~= parts.track then
                local n = string.lower(o.Name)
                if n:find("spot", 1, true) or n:find("target", 1, true) or n:find("hole", 1, true)
                    or n:find("crack", 1, true) or n:find("point", 1, true) or n:find("mark", 1, true)
                    or n:find("aim", 1, true) or n:find("cursor", 1, true) then
                    local sz = o.AbsoluteSize
                    if sz.X > 4 and sz.Y > 4 then best = o break end
                end
            end
        end
        if not best then return nil end
        local c = best.AbsolutePosition + best.AbsoluteSize / 2
        return Vector2.new(c.X, c.Y), best
    end
    -- บันทึกโครงสร้าง GUI ของมินิเกมเจาะลงล็อกครั้งเดียว (ไว้ปรับจูนให้แม่นขึ้นอีก)
    local drillDumped = false
    local function drillDump(root)
        if drillDumped then return end
        drillDumped = true
        local n = 0
        for _, o in ipairs(root:GetDescendants()) do
            if o:IsA("GuiObject") then
                n += 1
                if n > 80 then break end
                log("diag", "drillgui", (o:GetFullName():gsub("^.*BuildMiniUI", "BuildMiniUI")),
                    o.ClassName, string.format("pos=(%.0f,%.0f) size=(%.0f,%.0f) vis=%s", o.AbsolutePosition.X, o.AbsolutePosition.Y,
                        o.AbsoluteSize.X, o.AbsoluteSize.Y, tostring(o.Visible)),
                    (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text or "")
            end
        end
    end

    local function playDrill(site)
        task.wait(0.5) -- รอ UI เปิดเสร็จ
        local root = miniGui()
        if not root then return false, "ไม่มีมินิเกม" end
        local parts = drillParts(root)
        if not parts then
            diagModel(site.model, "drill")
            return false, "ไม่พบแถบความร้อน (ไม่ใช่มินิเกมเจาะ/ทุบ)"
        end
        local function pt(x, y)
            local cam = workspace.CurrentCamera
            local v = cam and cam.ViewportSize or Vector2.new(1920, 1017)
            return Vector2.new(math.clamp(x, 5, v.X - 5), math.clamp(y, 5, v.Y - 5) + insetY())
        end
        local cam = workspace.CurrentCamera
        local v = cam and cam.ViewportSize or Vector2.new(1920, 1017)
        local baseX, baseY = v.X * DRILL.START_X, v.Y * DRILL.START_Y
        local probeIdx, holdStart, basePct, lastK, pausedUntil = 1, 0, nil, nil, 0
        local curX, curY = baseX, baseY
        local t0, reason = os.clock(), "เสร็จ"
        log("drill", "เริ่ม", parts.prog.Text)
        pcall(drillDump, root)
        local useMarker, lastRatio, lastRT, rate = false, nil, nil, 0
        local function aimMarker()
            local ok, mp, mo = pcall(drillMarker, root, parts)
            if ok and mp then
                useMarker = true
                curX, curY = mp.X, mp.Y
                log("drill", "พบตัวชี้เป้า", mo.Name, string.format("%.0f,%.0f", mp.X, mp.Y))
                return true
            end
            return false
        end
        aimMarker()
        while alive() and miniGui() do
            local now = os.clock()
            if now - t0 > 180 then reason = "หมดเวลา" break end
            root = miniGui()
            if not root or drillFinished(root) then break end
            if not (parts.prog.Parent and parts.fill.Parent) then
                parts = drillParts(root)
                if not parts then break end
            end
            local st = drillState(parts)
            if st then
                local hi = math.clamp(st.zoneStart - DRILL.HOT_MARGIN, 0.25, 0.9)
                -- ความเร็วที่หลอดความร้อนขึ้น (ต่อวินาที) เอาไว้ทำนายล่วงหน้า
                if lastRatio and lastRT and now > lastRT then
                    local r = (st.ratio - lastRatio) / (now - lastRT)
                    rate = (r > 0) and (rate * 0.6 + r * 0.4) or 0
                end
                lastRatio, lastRT = st.ratio, now
                if lastK ~= nil and st.k > lastK then
                    if held then mUp(pt(curX, curY)) end
                    pausedUntil = now + DRILL.AFTER_SPOT
                    probeIdx, basePct = 1, nil
                    log("drill", "จบจุด", st.text)
                    task.wait(DRILL.AFTER_SPOT * 0.6)
                    root = miniGui() or root
                    if root and not aimMarker() then useMarker = false end
                end
                lastK = st.k
                if now < pausedUntil then
                    -- รอแอนิเมชัน
                elseif held then
                    if st.overheat or st.ratio + rate * DRILL.LOOKAHEAD >= hi then
                        mUp(pt(curX, curY))
                    elseif st.pct and (basePct == nil or st.pct > basePct) then
                        basePct = st.pct
                        holdStart = now
                        if useMarker then
                            baseX, baseY = curX, curY
                            useMarker = false
                        else
                            baseX, baseY = curX - DRILL_PROBES[probeIdx][1], curY - DRILL_PROBES[probeIdx][2]
                        end
                    elseif now - holdStart > DRILL.PROBE_TIME then
                        if useMarker then
                            -- เล็งตามตัวชี้แล้วไม่ขึ้น % -> เลิกเชื่อตัวชี้ กลับไปใช้ตำแหน่งสำรอง
                            useMarker = false
                            curX, curY = baseX + DRILL_PROBES[probeIdx][1], baseY + DRILL_PROBES[probeIdx][2]
                            log("drill", "ตัวชี้เป้าไม่ขึ้น % -> ใช้ตำแหน่งสำรอง")
                        else
                            probeIdx = probeIdx % #DRILL_PROBES + 1
                            local p = DRILL_PROBES[probeIdx]
                            curX, curY = baseX + p[1], baseY + p[2]
                        end
                        mMove(pt(curX, curY))
                        holdStart = now
                    end
                else
                    if (not st.overheat) and st.ratio <= DRILL.COOL_TO then
                        if not useMarker then
                            local p = DRILL_PROBES[probeIdx]
                            curX, curY = baseX + p[1], baseY + p[2]
                        end
                        lastPoint = pt(curX, curY)
                        mDown(lastPoint)
                        holdStart = now + DRILL.REPRESS_GRACE -- กดซ้ำหลังพัก: ให้เวลา % ขยับก่อนค่อยขยับหาจุดใหม่
                        basePct = st.pct
                    end
                end
            end
            task.wait(0.03)
        end
        if held then mUp(pt(curX, curY)) end
        releaseMouse()
        local done = (miniGui() == nil) or (miniGui() and drillFinished(miniGui())) or false
        return done, done and "เสร็จ" or reason
    end

    local function playMini(site)
        local k = site.kind
        if k == "mix" then return playMix(site)
        elseif k == "paint" then return playPaint(site)
        elseif k == "nail" then return playNail(site)
        elseif k == "brick" then return playBrick(site)
        elseif k == "weld" then return playWeld(site)
        elseif k == "drill" then return playDrill(site)
        end
        return false, "ยังไม่รองรับมินิเกม " .. tostring(k)
    end

    local function pickGoal(s, rootPos, range)
        local base = s.pos
        local toMe = Vector3.new(rootPos.X - base.X, 0, rootPos.Z - base.Z)
        local d0 = toMe.Magnitude > 0.1 and toMe.Unit or Vector3.new(-1, 0, 0)
        local baseAng = math.atan2(d0.Z, d0.X)
        local tries = 0
        for _, r in ipairs({ 2.5, 3.8 }) do
            for _, off in ipairs({ 0, 45, -45, 90, -90, 135, -135, 180 }) do
                local ang = baseAng + math.rad(off)
                local cand = groundGoal(Vector3.new(base.X + math.cos(ang) * r, base.Y, base.Z + math.sin(ang) * r))
                if (cand - base).Magnitude <= range - 0.8 then
                    tries += 1
                    local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
                    local ok = pcall(function() path:ComputeAsync(rootPos, cand) end)
                    if ok and path.Status == Enum.PathStatus.Success then return cand end
                end
            end
        end
        log("nav", "ไม่มีจุดยืนที่เดินถึงได้รอบจุดนี้ ลองไป", tries, "จุด")
        return nil
    end

    -- [RVX-PATCH construction-wait]
    -- ตัวละครถูกเกมล็อคอยู่ไหม (ระหว่างแถบโหลด/มินิเกม): สั่งเดินสั้น ๆ แล้วดูว่าขยับจริงหรือเปล่า
    -- ใช้หลังมินิเกมพลาด ไม่ให้สคริปต์วิ่งหาจุดใหม่ทั้งที่ตัวยังถูกล็อค
    local function waitFree(maxSecs)
        local t0 = os.clock()
        while alive() and os.clock() - t0 < maxSecs do
            local hum, root = getChar()
            if not (hum and root) then return false end
            local p0 = root.Position
            pcall(function() hum:MoveTo(p0 + root.CFrame.LookVector * 4) end)
            task.wait(0.6)
            local _, r = getChar()
            if r and (r.Position - p0).Magnitude > 1.2 then
                stopMoving()
                return true
            end
            statusText = "รอตัวละครว่าง (ถูกเกมล็อกอยู่)"
            task.wait(1.4)
        end
        stopMoving()
        return false
    end

    -- ===== ทำ 1 งาน =====
    -- เลือกจุดงานในใบงาน เดินไป กด E แล้วเล่นมินิเกมตามชนิดของจุด (แมพใหม่ BuildJobPreviewSite)
    local function doJob()
        local list = candidates()
        if #list == 0 then return false, "NOSITE" end
        local lastFail = nil -- เหตุผลที่จุดล่าสุดล้มเหลว (ข้ามไปจุดถัดไปแทนที่จะหยุดทั้งรอบ)
        for idx, s in ipairs(list) do
            if not alive() then return false, "หยุด" end
            local p = s.prompt
            if p.Parent then
                local range = p.MaxActivationDistance
                -- ตรวจว่าตำแหน่งอยู่ในระยะกระตุ้นของจุดงานหรือไม่
                local function inRange(pos) return (pos - s.pos).Magnitude <= range - 0.8 end
                statusText = string.format("กำลังเดินไปจุด %s_%s (%d/%d)", s.kind, s.spot, idx, #list)
                local _, r0 = getChar()
                if not r0 then return false, "ตัวละครไม่พร้อม" end
                local arrived = inRange(r0.Position)
                if not arrived then
                    local aimGoal = pickGoal(s, r0.Position, range)
                    if aimGoal then
                        arrived = walkTo(aimGoal, inRange, CFG.WalkTimeout)
                    else
                        siteBlock[p] = os.clock() + 60
                    end
                end
                stopMoving()
                if not arrived then
                    log("diag", "ไปไม่ถึงจุด", s.kind, s.spot, string.format("(%.0f,%.0f,%.0f)", s.pos.X, s.pos.Y, s.pos.Z))
                    siteBlock[p] = math.max(siteBlock[p] or 0, os.clock() + CFG.BlockTime)
                else
                    local started = false
                    for attempt = 1, 3 do
                        if not alive() then return false, "หยุด" end
                        faceTo(s.pos)
                        statusText = "กำลังกด E (" .. s.kind .. "_" .. s.spot .. ")"
                        if holdPrompt(p) then
                            started = waitFor(function() return miniGui() ~= nil end, 6)
                            if started then break end
                        end
                        log("diag", "กดแล้วไม่เห็นมินิเกม ครั้งที่", attempt, "enabled", p.Enabled, "notif", state.lastNotif)
                        walkTo(groundGoal(s.pos), function(pos) return (pos - s.pos).Magnitude <= 2.8 end, 4)
                        stopMoving()
                    end
                    if not started then
                        siteBlock[p] = os.clock() + 12
                        lastFail = "กดแล้วไม่มีมินิเกม"
                    else
                        statusText = "กำลังเล่นมินิเกม " .. s.kind
                        log("game", "เริ่มมินิเกม", s.kind, s.spot)
                        local okP, rOk, rWhy = pcall(playMini, s)
                        releaseMouse()
                        if not okP then
                            rOk, rWhy = false, "error: " .. tostring(rOk)
                            log("diag", "มินิเกม error", tostring(rWhy))
                        end
                        waitFor(function() return miniGui() == nil end, 5)
                        if rOk then
                            lastDone[p] = os.clock()
                            state.miniDone += 1
                            log("game", "จบมินิเกม", s.kind, s.spot)
                            task.wait(0.6) -- รอเซิร์ฟเวอร์อัปเดตใบงาน
                            return true
                        end
                        log("diag", "มินิเกมไม่สำเร็จ -> ออก แล้วไปจุดถัดไป", tostring(rWhy))
                        siteBlock[p] = os.clock() + 30
                        lastFail = rWhy
                        if miniGui() then exitMini() waitFor(function() return miniGui() == nil end, 4) end
                        if not waitFree(15) then return false, rWhy end
                    end
                end
            end
        end
        if lastFail then return false, lastFail end
        return false, "ไม่สามารถเข้าถึงจุดได้"
    end

    -- เดินกลับเข้าเขตพื้นที่ทำงาน
    local function goWorkArea()
        local list = allSites()
        local _, root = getChar()
        if not root or #list == 0 then return end
        table.sort(list, function(a, b) return (root.Position - a.pos).Magnitude < (root.Position - b.pos).Magnitude end)
        local s = list[1]
        statusText = "กำลังกลับเข้าเขตงาน"
        walkTo(groundGoal(s.pos), function(pos) return (pos - s.pos).Magnitude <= 6 end, 20)
        stopMoving()
    end

    local api = {}
    -- คืนข้อความสถานะปัจจุบัน
    function api.status() return statusText end
    -- คืนข้อมูลตัวนับงาน
    function api.jobs() return state.jobs end
    -- สมัครงานก่อสร้างด้วยตนเองหนึ่งครั้ง
    function api.hire()
        if not ready or manual then return end
        manual = true
        local ok, err = pcall(hireFlow)
        manual = false
        if not ok then log("hire", "manual error", err) end
    end
    -- หยุดการทำงานของเอนจิน และยกเลิกการเชื่อมต่อสัญญาณทั้งหมด
    function api.stop()
        running = false
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        conns = {}
        runSet(false)
        pcall(stopMoving)
    end

    task.spawn(function()
        local Job = RS:WaitForChild("Job")
        cons = Job:WaitForChild("Construction")
        gui = lp:WaitForChild("PlayerGui")
        mgui = gui:FindFirstChild("MiniGameUI")
        if not running then return end

        -- ผูกฟังก์ชันเข้ากับสัญญาณ OnClientEvent ของ Remote (ถ้า Remote นั้นยังมีอยู่)
        local function hook(name, fn)
            local remote = cons:FindFirstChild(name)
            if not remote then return end
            local ok, sig2 = pcall(function() return remote.OnClientEvent end)
            if ok and sig2 then conns[#conns + 1] = sig2:Connect(fn) end
        end
        hook("CrewState", function(...)
            local ok, err = pcall(onCrewState, ...)
            if not ok then log("diag", "CrewState error", tostring(err)) end
        end)
        hook("UpdateEarnings", function(n) state.earnings = tonumber(n) or state.earnings end)
        hook("ShowNotif", function(text)
            if type(text) ~= "string" then return end
            state.lastNotif = text
            log("notif", text)
        end)
        hook("OpenJobGUI", function(emp, earn) state.openGui = { emp = emp, earn = earn } end)
        conns[#conns + 1] = PPS.PromptTriggered:Connect(function(_, who)
            if who == lp then state.triggered += 1 end
        end)
        ready = true
        statusText = "หยุดทำงาน"
        log("Construction engine (แมพใหม่) พร้อม จุดทั้งหมด", #allSites(), "CrewState", cons:FindFirstChild("CrewState") ~= nil)

        local fails, hireFails, wasOn = 0, 0, false
        while running do
            task.wait(0.4)
            if not on("ConstFarm") then
                if wasOn then
                    runSet(false)
                    stopMoving()
                    releaseMouse()
                    statusText = "หยุดทำงาน"
                end
                wasOn = false
                fails, hireFails = 0, 0
                if not manual then statusText = "หยุดทำงาน" end
            else
                if not wasOn then
                    -- เปิดออโต้ตอนมินิเกมค้างอยู่: ออกจากมินิเกมนั้นก่อน (ไม่รู้ว่าเป็นชนิดไหน) แล้วเริ่มรอบปกติ
                    if miniGui() then pcall(exitMini) task.wait(1) end
                end
                wasOn = true
                if not getChar() then
                    statusText = "รอตัวละครเกิดใหม่"
                    task.wait(1)
                elseif state.hired ~= true and not state.employed then
                    -- ระบบใหม่ส่งสถานะ hired=false ถึงจะต้องไปสมัครกับ NPC
                    if hireFlow() then
                        hireFails = 0
                    elseif on("ConstFarm") then
                        hireFails += 1
                        log("hire", "สมัครไม่สำเร็จ ครั้งที่", hireFails)
                        if hireFails >= CFG.HireMaxFails then
                            statusText = "สมัครงานไม่สำเร็จ รอสักครู่แล้วลองใหม่"
                            hireFails = 0
                            task.wait(5)
                        end
                    end
                else
                    local ok, why = doJob()
                    if ok then
                        fails = 0
                        state.jobs += 1
                        log("job", "สำเร็จ", state.jobs)
                        if state.jobs % CFG.CollectEveryJobs == 0 and cons:FindFirstChild("Collect") then collect() end
                    elseif why == "หยุด" then
                        statusText = "หยุดทำงาน"
                    elseif why == "NOSITE" then
                        statusText = state.orderKnown and "ไม่มีงานค้างในใบงาน รอใบงานใหม่" or "รอจุดว่าง"
                        if state.orderKnown and state.hired == true and not (function()
                            for _, t in pairs(state.bySpot) do
                                if not t.done and SUPPORTED[t.kind] and on(KIND_KEY[t.kind]) and (t.busy == nil or t.busy == lp.UserId) then return true end
                            end
                            return false
                        end)() and os.clock() - (state.orderTry or -1e9) > 12 then
                            -- สมัครแล้วแต่ไม่มีใบงาน: ไปคุย NPC เพื่อรับ/เลือกงาน
                            state.orderTry = os.clock()
                            log("auto", "ใบงานหมด/ไม่มี -> ไปหาหัวหน้าคนงาน ส่งงานและรับใบใหม่")
                            pcall(hireFlow)
                        end
                        task.wait(1.5)
                    else
                        fails += 1
                        log("job", "ล้มเหลว", why, "ครั้งที่", fails)
                        statusText = "ไม่สำเร็จ: " .. tostring(why)
                        if fails == 4 then
                            log("auto", "พลาด 4 ครั้ง -> กลับเขตงาน")
                            goWorkArea()
                        elseif fails >= CFG.MaxFails then
                            -- ไม่ปิดออโต้: พักสั้น ๆ แล้วทำต่อ
                            statusText = "ไม่สำเร็จหลายครั้ง รอสักครู่แล้วดำเนินการต่อ"
                            log("auto", "พลาดติดกัน", fails, "ครั้ง พักแล้วทำต่อ")
                            fails = 0
                            task.wait(3)
                        end
                    end
                end
                task.wait(0.15)
            end
        end
    end)

    return api
end

-- ============================================================
-- [FPS-BOOST] บูสเฟรมเรต: ลดกราฟิก + ลบเอฟเฟกต์/ของตกแต่ง + ภาพดินน้ำมัน + ซ่อนผู้เล่นอื่น (ทำฝั่งเราเท่านั้น)
-- ห้ามแตะ: NPC/ตัวละคร (มี Humanoid/AnimationController), prompt (ปุ่ม E) และโมเดลที่มันอยู่, พื้นที่ชน (CanCollide=true),
--          Terrain, พื้นที่ทริกเกอร์ที่มองไม่เห็น (Transparency สูง), ป้าย/จอ (SurfaceGui/BillboardGui), ภาพเส้นทางของสคริปต์นี้
-- ส่วนที่ย้อนกลับได้เมื่อปิด: คุณภาพกราฟิก แสง/เงา โพสต์เอฟเฟกต์ น้ำ ซ่อนผู้เล่นอื่น โหมดโล่ง
-- [STRIP] โหมดโล่ง: ถอดทุกชิ้นที่ไม่ใช่ "พื้น" ออกจากแมพ (กำแพง ต้นไม้ เสา กล่อง ก้อนหิน ฯลฯ) ด้วยการตั้ง Parent = nil แล้วจดไว้ ใส่คืนได้ตอนปิด
--   พื้น = ชิ้นแบนที่ด้านบางชี้ขึ้น (พื้น/แผ่น/ขั้นบันได) + WedgePart (ทางลาด) + Terrain  / เก็บไว้ทั้งหมด
--   ห้ามถอด: ชิ้นที่มี ProximityPrompt/ClickDetector/Gui/Script ลูก, ที่นั่ง, NPC/ตัวละคร, ของที่มองไม่เห็น, ของของสคริปต์นี้ (ชื่อขึ้นต้น RVX), พื้นที่ยืนอยู่ตอนเริ่ม
-- ส่วนที่ย้อนกลับไม่ได้จนกว่าจะเข้าเกมใหม่: ลบเอฟเฟกต์, ลบ Decal/Texture, ลบของตกแต่ง, เปลี่ยนวัสดุเป็นดินน้ำมัน
-- ============================================================
local function BuildBoostTab(Parent, Notify)
    local Players = game:GetService("Players")
    local Lighting = game:GetService("Lighting")
    local lp = Players.LocalPlayer
    local Tab = Parent:Tab({ Title = "ปรับปรุงเฟรมเรต", Icon = "zap" })

    local S = {
        Quality = true, -- กราฟิกต่ำสุด ปิดเงา/โพสต์เอฟเฟกต์/น้ำ
        Effects = true, -- ลบ Particle/Trail/Beam/Smoke/Fire/Sparkles/Explosion
        Clay = true, -- ภาพดินน้ำมัน: วัสดุเรียบ ไม่มี Texture/Decal/ลายพื้นผิว
        Decor = true, -- ลบของตกแต่งที่ไม่มีการชน (ไม่ใช่ของใช้งาน)
        HideOthers = true, -- เห็นแค่ตัวเรา
        Strip = true, -- โหมดโล่ง: ถอดทุกอย่างยกเว้นพื้น/ของที่มีปุ่ม (ใส่คืนได้ตอนปิด)
    }
    local EFFECT = {
        ParticleEmitter = true, Trail = true, Beam = true, Smoke = true,
        Fire = true, Sparkles = true, Explosion = true,
    }
    local BLOCKER = { -- ถ้าโมเดลมีของพวกนี้ ถือว่ามีหน้าที่ ห้ามลบ
        Humanoid = true, AnimationController = true, ProximityPrompt = true, ClickDetector = true,
        Seat = true, VehicleSeat = true, Script = true, LocalScript = true, ModuleScript = true,
        Tool = true, SurfaceGui = true, BillboardGui = true,
    }

    local active, token, scanToken = false, 0, 0
    local saved = nil -- ค่าเดิมของกราฟิก (เอาไว้คืนตอนปิด)
    local keep = setmetatable({}, { __mode = "k" }) -- วัตถุที่ห้ามลบ (ที่อยู่ของ prompt)
    local fxHidden = setmetatable({}, { __mode = "k" }) -- เอฟเฟกต์/ป้ายของผู้เล่นอื่นที่เราปิดไว้ -> ค่าเดิม
    local conn = nil
    local qI, qT, qHead, qTail = {}, {}, 1, 0 -- คิวของใหม่ (เก็บเวลาที่พร้อมประมวลผลไว้คู่กัน)
    local stripped = {} -- โหมดโล่ง: { ชิ้นที่ถอดออก, ที่อยู่เดิม } เอาไว้ใส่คืนตอนปิด
    local keepS = setmetatable({}, { __mode = "k" }) -- โหมดโล่ง: ของที่ห้ามถอด
    local modSize = setmetatable({}, { __mode = "k" }) -- จำจำนวนชิ้นของโมเดล ไม่ต้องนับซ้ำ
    local status -- [BOOST-ALL] ประกาศไว้ก่อน fullScan จะได้อัปเดตสถานะหลังสแกนจบได้
    local stat = { fx = 0, clay = 0, decor = 0, strip = 0, scanned = 0, scanning = false }

    -- ===== ตัวช่วยตรวจว่าแตะได้ไหม =====
    -- ตัวละคร/NPC: เป็น Model ที่มี Humanoid หรือ AnimationController หรือเป็นตัวละครของผู้เล่น
    local function inActor(inst)
        local p = inst
        while p and p ~= workspace do
            if p:IsA("Model") then
                if p:FindFirstChildOfClass("Humanoid") or p:FindFirstChildOfClass("AnimationController") then return true end
                if Players:GetPlayerFromCharacter(p) then return true end
            end
            p = p.Parent
        end
        return false
    end
    local function isKept(inst)
        local p = inst
        while p and p ~= workspace do
            if keep[p] then return true end
            p = p.Parent
        end
        return false
    end
    local function excluded(inst)
        local cam = workspace.CurrentCamera
        if cam and inst:IsDescendantOf(cam) then return true end
        if inst.Name == "RVX_PathVis" or inst:FindFirstAncestor("RVX_PathVis") then return true end
        return false
    end
    -- จดว่า prompt นี้ (และโมเดลเล็กที่มันอยู่) ห้ามลบ
    local function descCount(m)
        local n = modSize[m]
        if n == nil then
            local ok, c = pcall(function() return #m:GetDescendants() end)
            n = ok and c or math.huge
            modSize[m] = n
        end
        return n
    end
    local function markKeep(prompt)
        local par = prompt.Parent
        if par then keep[par] = true end
        local m = prompt:FindFirstAncestorOfClass("Model")
        if m and m ~= workspace and descCount(m) <= 1500 then keep[m] = true end
    end
    -- โมเดลที่เป็นของตกแต่งล้วน: ไม่มีชิ้นไหนชน ไม่มีของที่มีหน้าที่ และไม่ใหญ่เกินไป
    local function isDecorModel(m)
        if keep[m] or isKept(m) then return false end
        local n, parts = 0, 0
        for _, d in ipairs(m:GetDescendants()) do
            n += 1
            if n > 300 then return false end
            if BLOCKER[d.ClassName] then return false end
            if d:IsA("BasePart") then
                if d:IsA("Terrain") or d.CanCollide then return false end
                parts += 1
            end
        end
        if parts == 0 then return false end
        local ok, ext = pcall(function() return m:GetExtentsSize() end)
        if not ok or ext.Magnitude > 80 then return false end
        return true
    end
    local function decorPart(p)
        if p:IsA("Terrain") or p.CanCollide or p.Transparency >= 0.95 then return false end
        local s = p.Size
        if math.max(s.X, s.Y, s.Z) > 6 then return false end
        if keep[p] or isKept(p) then return false end
        if p:FindFirstChildWhichIsA("ProximityPrompt") or p:FindFirstChildWhichIsA("ClickDetector") then return false end
        if p:FindFirstChildWhichIsA("GuiBase3d") then return false end
        return true
    end


    -- ===== [STRIP] โหมดโล่ง: ถอดทุกอย่างยกเว้นพื้นและของที่มีปุ่ม =====
    local STRIP_KEEP_MODEL = 120 -- โมเดลที่มีปุ่มอยู่ ถ้าเล็กกว่านี้เก็บทั้งโมเดล ถ้าใหญ่กว่า (เช่นบ้านทั้งหลัง) เก็บแค่ชิ้นที่มีปุ่ม
    local function rvxOwned(inst)
        local p = inst
        while p and p ~= workspace do
            if string.sub(p.Name, 1, 3) == "RVX" then return true end
            p = p.Parent
        end
        return false
    end
    local function isKeptS(inst)
        local p = inst
        while p and p ~= workspace do
            if keepS[p] then return true end
            p = p.Parent
        end
        return false
    end
    -- จดว่าของนี้ (ปุ่ม/ที่นั่ง) ห้ามถอด: ชิ้นที่มันอยู่ + โมเดลเล็กรอบมัน (limit = ขนาดโมเดลสูงสุดที่เก็บทั้งโมเดล)
    local function markKeepS(inst, limit)
        local base = inst
        if inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector") then base = inst.Parent end
        if base and base:IsA("Attachment") then base = base.Parent end
        if base and base:IsA("BasePart") then keepS[base] = true end
        local m = inst:FindFirstAncestorOfClass("Model")
        if m and m ~= workspace and descCount(m) <= limit then keepS[m] = true end
    end
    -- "พื้น" = ชิ้นแบน: ด้านที่บางที่สุดชี้ขึ้น/ลงเป็นหลัก และบางกว่าด้านกลางอย่างน้อย 1.5 เท่า
    -- (ผนัง/เสา/ลำต้นไม้ ด้านบางชี้ไปด้านข้าง, ก้อนทึบ/พุ่ม/หินไม่แบน -> ไม่นับเป็นพื้น)
    local function isFlat(p)
        local s, cf = p.Size, p.CFrame
        local axis, thick, mid
        if s.X <= s.Y and s.X <= s.Z then
            axis, thick, mid = cf.RightVector, s.X, math.min(s.Y, s.Z)
        elseif s.Y <= s.X and s.Y <= s.Z then
            axis, thick, mid = cf.UpVector, s.Y, math.min(s.X, s.Z)
        else
            axis, thick, mid = cf.LookVector, s.Z, math.min(s.X, s.Y)
        end
        return math.abs(axis.Y) >= 0.7 and thick <= 0.67 * mid
    end
    -- ถอดชิ้นนี้ออกถ้าไม่ใช่พื้น/ของสำคัญ (Parent = nil แล้วจดไว้) คืน true ถ้าถอดแล้ว
    local function stripPart(p)
        if p:IsA("Terrain") or p:IsA("Seat") or p:IsA("VehicleSeat") then return false end
        if p:IsA("WedgePart") or p:IsA("CornerWedgePart") then return false end -- ทางลาด/บันไดเฉียง
        if p.Transparency >= 0.95 then return false end -- มองไม่เห็น: ไม่กินเฟรมอยู่แล้ว มักเป็นโซนทริกเกอร์
        if keepS[p] or isKeptS(p) or rvxOwned(p) then return false end
        for _, c in ipairs(p:GetChildren()) do
            if BLOCKER[c.ClassName] then return false end -- ปุ่ม/ClickDetector/Gui/สคริปต์ที่ติดชิ้นนี้
        end
        if isFlat(p) then return false end
        local par = p.Parent
        if not par then return false end
        if not pcall(function() p.Parent = nil end) then return false end
        stripped[#stripped + 1] = { p, par }
        stat.strip += 1
        return true
    end
    -- กันตกโลก: จดพื้นที่ยืนอยู่ตอนนี้ไว้ ห้ามถอด
    local function keepFloorUnderMe()
        local ch = lp.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { ch }
        local res = workspace:Raycast(root.Position, Vector3.new(0, -25, 0), rp)
        if res and res.Instance and not res.Instance:IsA("Terrain") then keepS[res.Instance] = true end
    end
    -- ใส่ของที่ถอดไว้คืนที่เดิม (ทยอยทีละชุด ไม่ให้เฟรมสะดุด)
    local function restoreStripped()
        local list = stripped
        stripped = {}
        stat.strip = 0
        if #list == 0 then return end
        task.spawn(function()
            for i = #list, 1, -1 do
                local e = list[i]
                pcall(function()
                    local par = e[2]
                    if par and par.Parent then e[1].Parent = par end
                end)
                if i % 300 == 0 then task.wait() end
            end
        end)
    end

    -- ===== คิวของใหม่: ประมวลผลทีละเฟรมแบบจำกัดเวลา (กันเฟรมสะดุดตอนเดินแล้วของสตรีมเข้ามา) =====
    local function qReset()
        qI, qT, qHead, qTail = {}, {}, 1, 0
    end
    local function qPush(d)
        if qTail - qHead >= 8000 then return end
        qTail += 1
        qI[qTail] = d
        qT[qTail] = os.clock() + 0.3 -- รอให้ตัวละคร/NPC ประกอบเสร็จก่อน
    end

    -- ===== ประมวลผลทีละชิ้น (ใช้ทั้งตอนสแกนครั้งแรกและตอนมีของใหม่เข้ามา) =====
    local function processInst(d)
        if not d.Parent or not d:IsDescendantOf(workspace) or d:IsA("Terrain") then return end
        if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
            markKeep(d)
            markKeepS(d, STRIP_KEEP_MODEL)
            return
        end
        if d:IsA("Seat") or d:IsA("VehicleSeat") then markKeepS(d, 1500) end
        if excluded(d) or inActor(d) then return end
        if EFFECT[d.ClassName] then
            if S.Effects and pcall(d.Destroy, d) then stat.fx += 1 end
            return
        end
        if S.Strip and d:IsA("BasePart") and stripPart(d) then return end
        if S.Clay then
            if d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
                if pcall(d.Destroy, d) then stat.clay += 1 end
                return
            elseif d:IsA("BasePart") then
                pcall(function()
                    if d.Material ~= Enum.Material.SmoothPlastic then d.Material = Enum.Material.SmoothPlastic end
                    if d.Reflectance ~= 0 then d.Reflectance = 0 end
                    if d.CastShadow then d.CastShadow = false end
                    if d:IsA("MeshPart") and d.TextureID ~= "" then d.TextureID = "" end
                end)
                stat.clay += 1
            elseif d:IsA("SpecialMesh") then
                pcall(function() if d.TextureId ~= "" then d.TextureId = "" end end)
            end
        end
        if S.Decor then
            if d:IsA("Model") then
                if d ~= workspace and isDecorModel(d) and pcall(d.Destroy, d) then stat.decor += 1 end
            elseif d:IsA("BasePart") and d.Parent and decorPart(d) then
                if pcall(d.Destroy, d) then stat.decor += 1 end
            end
        end
    end

    local function qPump(budget)
        local t0 = os.clock()
        while qHead <= qTail do
            if qT[qHead] > t0 then break end
            local d = qI[qHead]
            qI[qHead], qT[qHead] = nil, nil
            qHead += 1
            pcall(processInst, d)
            if os.clock() - t0 > budget then break end
        end
        if qHead > qTail then qI, qT, qHead, qTail = {}, {}, 1, 0 end
    end
    local function statusLine(head)
        return string.format("%s\nเอฟเฟกต์ที่ลบ: %d | พื้นผิวที่ปรับ: %d | ของตกแต่งที่ลบ: %d | วัตถุอื่นที่ถอด: %d",
            head, stat.fx, stat.clay, stat.decor, stat.strip)
    end

    -- [BOOST-ALL] สแกนทั้งแมพ: ทำเป็นชุดละ ~10ms แล้วพักเฟรม (เดิมรวดเดียวจอค้าง/กระตุก)
    -- เริ่มใหม่ทุกครั้งที่เรียก ตัวเก่าจะหยุดเอง
    local SLICE = 0.010
    local function fullScan()
        scanToken += 1
        local my, myTok = scanToken, token
        stat.scanning = true
        table.clear(modSize)
        task.spawn(function()
            if S.Strip then pcall(keepFloorUnderMe) end
            local list = workspace:GetDescendants()
            local t0 = os.clock()
            -- รอบแรก: จดตำแหน่งปุ่ม/ที่นั่งทั้งหมดก่อน เพื่อไม่ให้ลบของที่เกี่ยวข้องไปก่อน
            for _, d in ipairs(list) do
                if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
                    pcall(markKeep, d)
                    pcall(markKeepS, d, STRIP_KEEP_MODEL)
                elseif d:IsA("Seat") or d:IsA("VehicleSeat") then
                    pcall(markKeepS, d, 1500)
                end
                if os.clock() - t0 > 0.02 then
                    task.wait()
                    t0 = os.clock()
                    if my ~= scanToken or myTok ~= token then return end
                end
            end
            -- รอบสอง: ประมวลผลทุกชิ้นเป็นชุดๆ
            t0 = os.clock()
            for i, d in ipairs(list) do
                if my ~= scanToken or myTok ~= token then return end
                pcall(processInst, d)
                stat.scanned = i
                if os.clock() - t0 > SLICE then
                    task.wait()
                    t0 = os.clock()
                end
            end
            if my == scanToken then stat.scanning = false end
            if status then
                pcall(function()
                    status:SetDesc(statusLine(string.format("พร้อมใช้งาน (สแกนแล้ว %d ชิ้น)", stat.scanned)))
                end)
            end
        end)
    end

    -- ===== กราฟิก (ย้อนกลับได้) =====
    local function applyQuality()
        if not saved then
            saved = { post = setmetatable({}, { __mode = "k" }) }
            pcall(function() saved.level = settings().Rendering.QualityLevel end)
            pcall(function() saved.shadows = Lighting.GlobalShadows end)
            pcall(function() saved.soft = Lighting.ShadowSoftness end)
            for _, c in ipairs(Lighting:GetChildren()) do
                if c:IsA("PostEffect") then saved.post[c] = c.Enabled end
            end
            local t = workspace:FindFirstChildOfClass("Terrain")
            if t then
                saved.terrain = t
                pcall(function() saved.wsz = t.WaterWaveSize end)
                pcall(function() saved.wsp = t.WaterWaveSpeed end)
                pcall(function() saved.wrf = t.WaterReflectance end)
                pcall(function() saved.deco = t.Decoration end)
                local cl = t:FindFirstChildOfClass("Clouds")
                if cl then saved.clouds = cl; saved.cloudsOn = cl.Enabled end
            end
        end
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        pcall(function() Lighting.GlobalShadows = false end)
        pcall(function() Lighting.ShadowSoftness = 0 end)
        for c in pairs(saved.post) do pcall(function() c.Enabled = false end) end
        local t = saved.terrain
        if t then
            pcall(function() t.WaterWaveSize = 0 end)
            pcall(function() t.WaterWaveSpeed = 0 end)
            pcall(function() t.WaterReflectance = 0 end)
            if not pcall(function() t.Decoration = false end) and sethiddenproperty then
                pcall(sethiddenproperty, t, "Decoration", false)
            end
            if saved.clouds then pcall(function() saved.clouds.Enabled = false end) end
        end
    end
    local function restoreQuality()
        local q = saved
        if not q then return end
        saved = nil
        if q.level ~= nil then pcall(function() settings().Rendering.QualityLevel = q.level end) end
        if q.shadows ~= nil then pcall(function() Lighting.GlobalShadows = q.shadows end) end
        if q.soft ~= nil then pcall(function() Lighting.ShadowSoftness = q.soft end) end
        for c, on in pairs(q.post) do pcall(function() c.Enabled = on end) end
        local t = q.terrain
        if t then
            if q.wsz ~= nil then pcall(function() t.WaterWaveSize = q.wsz end) end
            if q.wsp ~= nil then pcall(function() t.WaterWaveSpeed = q.wsp end) end
            if q.wrf ~= nil then pcall(function() t.WaterReflectance = q.wrf end) end
            if q.deco ~= nil then
                if not pcall(function() t.Decoration = q.deco end) and sethiddenproperty then
                    pcall(sethiddenproperty, t, "Decoration", q.deco)
                end
            end
            if q.clouds then pcall(function() q.clouds.Enabled = q.cloudsOn end) end
        end
    end

    -- ===== ซ่อนผู้เล่นอื่น (ฝั่งเราเท่านั้น ไม่ลบอะไร: ใช้ LocalTransparencyModifier) =====
    local function hideStep(on)
        for _, pl in ipairs(Players:GetPlayers()) do
            local ch = pl ~= lp and pl.Character
            if ch then
                local v = on and 1 or 0
                for _, d in ipairs(ch:GetDescendants()) do
                    if d:IsA("BasePart") then
                        if d.LocalTransparencyModifier ~= v then d.LocalTransparencyModifier = v end
                    elseif EFFECT[d.ClassName] or d:IsA("BillboardGui") then
                        pcall(function()
                            if on then
                                if fxHidden[d] == nil then fxHidden[d] = d.Enabled end
                                d.Enabled = false
                            elseif fxHidden[d] ~= nil then
                                d.Enabled = fxHidden[d]
                                fxHidden[d] = nil
                            end
                        end)
                    end
                end
                local hum = ch:FindFirstChildOfClass("Humanoid")
                if hum then
                    local want = on and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
                    if hum.DisplayDistanceType ~= want then hum.DisplayDistanceType = want end
                end
            end
        end
    end

    -- ===== เริ่ม/หยุด =====
    local function start()
        if active then return end
        active = true
        token += 1
        local my = token
        stat.fx, stat.clay, stat.decor, stat.strip, stat.scanned = 0, 0, 0, 0, 0
        if S.Quality then applyQuality() end
        fullScan()
        -- ของใหม่ที่โผล่เข้ามาในแมพ: ปุ่ม/ที่นั่งจดห้ามถอดทันที ส่วนที่เหลือเข้าคิวรอ 0.3 วิ แล้วทยอยทำทีละเฟรม (งบ 3ms ต่อเฟรม)
        conn = workspace.DescendantAdded:Connect(function(d)
            if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
                pcall(markKeep, d)
                pcall(markKeepS, d, STRIP_KEEP_MODEL)
            elseif d:IsA("Seat") or d:IsA("VehicleSeat") then
                pcall(markKeepS, d, 1500)
            end
            qPush(d)
        end)
        task.spawn(function()
            local tick, last = 0, os.clock()
            while active and token == my and not Module.Dead do
                task.wait()
                qPump(0.003)
                local now = os.clock()
                if now - last >= 0.3 then
                    last = now
                    tick += 1
                    if S.HideOthers and tick % 2 == 0 then pcall(hideStep, true) end
                    if tick % 3 == 0 and status then
                        pcall(function()
                            status:SetDesc(statusLine(stat.scanning and ("กำลังสแกน " .. stat.scanned) or "พร้อม"))
                        end)
                    end
                end
            end
        end)
        Notify("ปรับปรุงเฟรมเรต", "เริ่มทำงานแล้ว ระบบจะล้างแมพทีละเฟรม")
    end
    local function stop()
        if not active then return end
        active = false
        token += 1
        scanToken += 1
        if conn then pcall(function() conn:Disconnect() end) conn = nil end
        qReset()
        pcall(hideStep, false)
        restoreQuality()
        restoreStripped()
        if status then pcall(function() status:SetDesc("ปิดใช้งาน (วัตถุที่ถอดในโหมดโล่งถูกคืนแล้ว ส่วนเอฟเฟกต์และวัตถุที่ลบถาวรจะกลับมาเมื่อเข้าเกมใหม่)") end) end
    end

    -- ===== UI =====
    Tab:Section({ Title = "ปรับปรุงประสิทธิภาพ (FPS)" })
    Tab:Toggle({
        Title = "เปิดใช้งานการปรับปรุง FPS",
        Desc = "มีผลเฉพาะในเครื่องของคุณ ไม่ส่งผลต่อเซิร์ฟเวอร์หรือผู้เล่นอื่น",
        Value = false,
        Callback = function(v)
            if v then start() else stop() end
        end,
    })
    status = Tab:Paragraph({ Title = "สถานะ", Desc = "ปิดใช้งาน" })
    Tab:Section({ Title = "ตัวเลือก" })
    Tab:Toggle({
        Title = "กราฟิกต่ำสุด",
        Desc = "ลดคุณภาพกราฟิก ปิดเงา โพสต์เอฟเฟกต์ คลื่นน้ำ และหญ้า เมื่อปิดใช้งานจะคืนค่าเดิม",
        Value = S.Quality,
        Callback = function(v)
            S.Quality = v
            if active then
                if v then applyQuality() else restoreQuality() end
            end
        end,
    })
    Tab:Toggle({
        Title = "ลบเอฟเฟกต์",
        Desc = "ลบควัน ไฟ ประกาย อนุภาค และรอยลาก ไม่สามารถย้อนกลับได้จนกว่าจะเข้าเกมใหม่",
        Value = S.Effects,
        Callback = function(v)
            S.Effects = v
            if active and v then fullScan() end
        end,
    })
    Tab:Toggle({
        Title = "พื้นผิวแบบเรียบ",
        Desc = "ใช้วัสดุแบบเรียบ ไม่มีลายพื้นผิวและ Decal ไม่สามารถย้อนกลับได้จนกว่าจะเข้าเกมใหม่",
        Value = S.Clay,
        Callback = function(v)
            S.Clay = v
            if active and v then fullScan() end
        end,
    })
    Tab:Toggle({
        Title = "ลบของตกแต่งในแมพ",
        Desc = "ลบเฉพาะวัตถุที่ไม่มีการชนและไม่มีหน้าที่ (ไม่ลบ NPC จุดกด E พื้น และกำแพง) ไม่สามารถย้อนกลับได้จนกว่าจะเข้าเกมใหม่",
        Value = S.Decor,
        Callback = function(v)
            S.Decor = v
            if active and v then fullScan() end
        end,
    })
    Tab:Toggle({
        Title = "โหมดโล่ง (ลบทุกอย่างยกเว้นพื้น)",
        Desc = "ถอดกำแพง ต้นไม้ เสา กล่อง และวัตถุอื่นในแมพออกทั้งหมด เหลือเพียงพื้น บันได ทางลาด และวัตถุที่มีปุ่ม E, NPC, ที่นั่ง และป้าย เมื่อปิดใช้งานวัตถุจะกลับมาเอง หากเดินทะลุผนังแล้วถูกดึงกลับ ให้ปิดตัวเลือกนี้",
        Value = S.Strip,
        Callback = function(v)
            S.Strip = v
            if active then
                if v then fullScan() else restoreStripped() end
            end
        end,
    })
    Tab:Toggle({
        Title = "ซ่อนผู้เล่นอื่น",
        Desc = "ซ่อนตัวละครและป้ายชื่อของผู้เล่นอื่นในเครื่องของคุณ เมื่อปิดใช้งานจะแสดงตามปกติ",
        Value = S.HideOthers,
        Callback = function(v)
            S.HideOthers = v
            if active and not v then pcall(hideStep, false) end
        end,
    })
    Tab:Button({
        Title = "สแกนและล้างแมพอีกครั้ง",
        Callback = function()
            if active then fullScan() else Notify("ปรับปรุงเฟรมเรต", "กรุณาเปิดใช้งานการปรับปรุง FPS ก่อน") end
        end,
    })

    return function()
        stop()
    end
end

function Module.Init(Window, WindUI)
    -- แสดงการแจ้งเตือนผ่าน WindUI
    local function Notify(title, content)
        pcall(function()
            WindUI:Notify({ Title = title, Content = content, Duration = 4 })
        end)
    end

    Module.Dead = false
    local realParent = Window.RVXGameSection or Window
    -- [RELOAD-UI] จำแท็บและทุกปุ่มที่สร้างไว้ในตัวแปรกลาง: รีโหลดแล้ว "ใช้แท็บเดิมซ้ำ" ล้างปุ่มเก่าทิ้ง แท็บจะไม่เพิ่ม
    local G = (getgenv and getgenv()) or _G
    G.RVX_LineageUI = G.RVX_LineageUI or { gen = 0, tabs = {} }
    local UI = G.RVX_LineageUI
    -- [RERUN-FIX] รันซ้ำหลังปิดหน้าต่าง: ปิดการทำงานของรอบก่อน และทิ้งแท็บเดิมที่ผูกกับหน้าต่างเก่า
    -- (ถ้าไม่ทิ้ง ระบบจะนำแท็บของหน้าต่างที่ถูกทำลายไปใช้ซ้ำ ทำให้หมวดแมพว่างเปล่า)
    if UI.cleanup then
        pcall(UI.cleanup)
        UI.cleanup = nil
    end
    if UI.window ~= Window then UI.tabs = {} end
    UI.window = Window
    UI.gen += 1
    local myGen = UI.gen

    -- ทำลายองค์ประกอบ UI และ Instance ที่เกี่ยวข้อง
    local function kill(o)
        if o == nil then return end
        for _, m in ipairs({ "Destroy", "Remove" }) do
            local f = nil
            pcall(function() f = o[m] end)
            if type(f) == "function" then
                if pcall(f, o) then break end
            end
        end
        for _, field in ipairs({ "ElementFrame", "Frame", "Instance" }) do
            pcall(function()
                local v = o[field]
                if typeof(v) == "Instance" then v:Destroy() end
            end)
        end
        pcall(function()
            local ue = o.UIElements
            if type(ue) == "table" then
                for _, v in pairs(ue) do
                    if typeof(v) == "Instance" then pcall(function() v:Destroy() end) end
                end
            end
        end)
    end

    -- [PERSIST] ชนิดองค์ประกอบที่เก็บค่าได้ และชื่อที่ไม่ต้องจำ
    local FLAG_METHODS = { Toggle = true, Slider = true, Dropdown = true, Input = true, Colorpicker = true, Keybind = true }
    local NO_FLAG = { ["ลิงก์สคริปต์ (raw)"] = true }
    -- [PERSIST-COMPAT] ชื่อหัวข้อ/แท็บใหม่ -> ชื่อเดิม ใช้สร้างคีย์ Flag ให้ตรงกับค่าที่เคยบันทึกไว้ (ปรับข้อความแล้วค่าที่เซฟไว้ไม่หาย)
    local LEGACY_TITLE = {
        ["Chams (ไฮไลต์ตัวละคร)"] = "Chams (ไฮไลท์ตัว)",
        ["กระสุนติดตามเป้าหมาย"] = "กระสุนติดตาม",
        ["กระสุนวิถีตรงและความเร็วสูง"] = "กระสุนวิ่งตรงและเร็ว",
        ["กำลังสแกน"] = "กำลังสแกน...",
        ["ความนุ่มนวล"] = "ความเนียน",
        ["ความนุ่มนวลในการเล็ง"] = "ความนุ่มนวลของการเล็ง",
        ["คัดลอกรายชื่อและพิกัดทั้งหมด"] = "คัดลอกรายชื่อ + พิกัดทั้งหมด",
        ["คืนค่าอาวุธเป็นค่าเดิมทั้งหมด"] = "คืนค่าปืนเดิมทั้งหมด",
        ["คุ้ยขยะอัตโนมัติ"] = "ออโต้คุ้ยขยะ",
        ["ค่าพลังชีวิต (ตัวเลข)"] = "ตัวเลขเลือด",
        ["ค้นหา NPC"] = "หา NPC",
        ["งานก่อสร้างอัตโนมัติ"] = "ออโต้งานก่อสร้าง",
        ["ชดเชยการเคลื่อนที่ของเป้าหมาย"] = "ดักทางเป้าที่วิ่ง",
        ["ซ่อนผู้เล่นอื่น"] = "เห็นแค่ตัวเรา (ซ่อนผู้เล่นอื่น)",
        ["ตำแหน่งที่เล็ง"] = "จุดที่เล็ง",
        ["ตำแหน่งเริ่มต้นของเส้นโยง"] = "จุดเริ่มเส้นโยง",
        ["ทดสอบการเคาะ 1 หลัง"] = "ทดสอบเคาะ 1 หลัง",
        ["ทำภารกิจที่รับได้ในขณะนี้"] = "ทำภารกิจที่รับได้ตอนนี้",
        ["ทำเควสปืนทั้งหมดต่อเนื่อง (ลูกซอง, Glock, Speed Loader, Kimber)"] = "ทำเควสปืนทั้งหมดให้ครบ (ลูกซอง + Glock + Speed Loader + Kimber)",
        ["ทีมในเซิร์ฟเวอร์"] = "ทีมในเซิร์ฟ",
        ["ปรับปรุงประสิทธิภาพ (FPS)"] = "บูส FPS",
        ["ปรับปรุงเฟรมเรต"] = "บูสเฟรมเรต",
        ["ปิดแรงผลักขณะยิง"] = "ปิดแรงผลักตอนยิง",
        ["พื้นผิวแบบเรียบ"] = "ภาพดินน้ำมัน",
        ["ฟาร์มอัตโนมัติ"] = "ออโต้ฟาร์ม",
        ["ยิงต่อเนื่องแบบอัตโนมัติ"] = "ยิงค้างได้ (ออโต้)",
        ["รวมบ้านที่ปิดการเคาะอยู่"] = "ไปบ้านที่ prompt ปิดอยู่ด้วย",
        ["ระดับการลดการกระจาย (%)"] = "ลดกระสุนกระจาย (%)",
        ["ระบบเดินสำรองแบบกริด"] = "แผนสำรองเดินแบบกริด",
        ["ระยะล็อกสูงสุด"] = "ระยะล็อคสูงสุด",
        ["รายการแสดงผล"] = "สิ่งที่แสดง",
        ["รายชื่อ NPC (เรียงตามระยะใกล้สุด)"] = "รายชื่อ NPC (ใกล้สุดก่อน)",
        ["รูปแบบการแสดงผล"] = "โหมดแสดงผล",
        ["รูปแบบสี"] = "โหมดสี",
        ["ลดการกระจายของกระสุน"] = "ลดกระสุนกระจาย",
        ["ลดเวลากดค้างของระบบฟาร์มอัตโนมัติ"] = "ลดเวลากดค้างของออโต้ฟาร์ม",
        ["ล็อกเฉพาะผู้เล่นในวง FOV"] = "ล็อคเฉพาะคนในวง FOV",
        ["วง FOV และเส้นนำเล็ง"] = "วง FOV และเส้นเล็ง",
        ["วิ่งไม่จำกัดพลังงาน"] = "วิ่งไม่เหนื่อย",
        ["สถานะงานก่อสร้าง"] = "สถานะก่อสร้าง",
        ["สมัครงานก่อสร้างทันที"] = "สมัครงานก่อสร้างตอนนี้",
        ["สีผู้เล่นไม่มีทีม"] = "สีคนไม่มีทีม",
        ["สีฝ่ายเดียวกัน"] = "สีพวกเดียวกัน",
        ["สุ่มจังหวะการยิง"] = "ยิงรัวไม่เป๊ะ (สุ่มจังหวะ)",
        ["สแกนและล้างแมพอีกครั้ง"] = "สแกนล้างแมพอีกครั้ง",
        ["หน่วงเวลาเมื่อพบเป้าหมายใหม่ (มิลลิวินาที)"] = "หน่วงตอนเจอเป้าใหม่ (มิลลิวินาที)",
        ["หาวัตถุดิบและเงินอัตโนมัติ"] = "ช่วยหาวัตถุดิบและเงินเอง",
        ["อัตราการโดนเป้าหมาย (%)"] = "โอกาสโดน (%)",
        ["เก็บของรวดเร็ว"] = "เก็บของเร็ว",
        ["เควส Glock อัตโนมัติ"] = "ออโต้เควส Glock",
        ["เควส M1911 Kimber อัตโนมัติ"] = "ออโต้เควส M1911 Kimber",
        ["เควส Speed Loader อัตโนมัติ"] = "ออโต้เควส Speed Loader",
        ["เควสปืนอัตโนมัติ"] = "เควสปืน (ออโต้)",
        ["เควสลูกซองอัตโนมัติ"] = "ออโต้เควสลูกซอง",
        ["เควสอัตโนมัติ (ทดลอง)"] = "ออโต้เควส (ทดลอง)",
        ["เดินทางไปยัง NPC"] = "เดินไปหา",
        ["เดินทางไปยัง NPC ที่เลือก (Pathfinding)"] = "เดินไปหา NPC ที่เลือก (Pathfinding)",
        ["เปิดใช้งานกระสุนติดตาม"] = "เปิดกระสุนติดตาม",
        ["เปิดใช้งานการปรับปรุง FPS"] = "เปิดบูส FPS",
        ["เพิ่มความเร็วในการรีโหลด"] = "รีโหลดไว",
        ["เพิ่มความเร็วในการหยิบอาวุธ"] = "หยิบปืนไว",
        ["เพิ่มอัตราการยิง"] = "ยิงรัวขึ้น",
        ["เล่นมินิเกมขุดอัตโนมัติ"] = "เล่นมินิเกมขุดให้เอง (ลาก + กดสู้ผี)",
        ["เวลากดค้างสูงสุดขณะเก็บของ (วินาที)"] = "เวลากดค้างตอนเก็บของสูงสุด (วินาที)",
        ["เส้นเชื่อมไปยังเป้าหมาย"] = "เส้นไปหาเป้า",
        ["แถบพลังชีวิต"] = "หลอดเลือด",
        ["แสดงชื่อ NPC ทะลุสิ่งกีดขวาง"] = "แสดงชื่อ NPC ทะลุกำแพง",
        ["แสดงผู้เล่นในทีมเดียวกัน"] = "แสดงคนทีมเดียวกัน",
        ["โหมดโล่ง (ลบทุกอย่างยกเว้นพื้น)"] = "โหมดโล่ง: ลบทุกอย่างยกเว้นพื้น",
        ["ไม่สามารถเริ่มระบบ ESP ได้"] = "ESP เริ่มไม่ได้",
        ["ไม่สามารถเริ่มระบบคุ้ยขยะอัตโนมัติได้"] = "ออโต้คุ้ยขยะเริ่มไม่ได้",
        ["ไฮไลต์เป้าหมายของระบบอัตโนมัติ"] = "เรืองแสงเป้าหมายที่ออโต้กำลังเดินไปทำ",
    }
    Window.RVXFlagged = {}

    -- [TAB-MERGE] ชื่อแท็บเดิม -> แท็บที่รวมแล้ว (รวมแท็บ)
    --   ผู้เล่น            = การเคลื่อนที่ + ภาพและมุมมอง + ปรับปรุงเฟรมเรต (ทุกอย่างที่ปรับ "ตัวเรา/เครื่องเรา")
    local TAB_MERGE = {
        ["ผู้เล่น"] = { Title = "ผู้เล่น", Icon = "user" },
        ["ปรับปรุงเฟรมเรต"] = { Title = "ผู้เล่น", Icon = "user" },
    }

    -- ห่อแท็บเพื่อเก็บรายการองค์ประกอบที่สร้าง สำหรับล้างเมื่อรีโหลด
    local function wrapTab(rec, flagTitle)
        flagTitle = flagTitle or rec.title
        return setmetatable({}, {
            __index = function(_, k)
                local v = rec.tab[k]
                if type(v) ~= "function" then return v end
                return function(_, ...)
                    -- [PERSIST] ใส่ Flag ให้ทุกสวิตช์/สไลเดอร์/ดรอปดาวน์ อัตโนมัติ -> WindUI Config จะเซฟ/โหลดค่าให้
                    local flag
                    if FLAG_METHODS[k] then
                        local c = ...
                        if type(c) == "table" and c.Flag == nil and not NO_FLAG[c.Title] then
                            rec.seen = rec.seen or {}
                            local base = "LN|" .. tostring(LEGACY_TITLE[flagTitle] or flagTitle) .. "|" .. tostring(c.Title and (LEGACY_TITLE[c.Title] or c.Title) or k)
                            local n = (rec.seen[base] or 0) + 1
                            rec.seen[base] = n
                            flag = n == 1 and base or (base .. "#" .. n)
                            c.Flag = flag
                        end
                    end
                    local r = v(rec.tab, ...)
                    if type(r) == "table" or typeof(r) == "Instance" then
                        rec.items[#rec.items + 1] = r
                        if flag and type(r) == "table" then
                            Window.RVXFlagged = Window.RVXFlagged or {}
                            Window.RVXFlagged[flag] = r
                        end
                    end
                    return r
                end
            end,
        })
    end

    local Parent = setmetatable({
        -- ใช้แท็บเดิมซ้ำ (ล้างองค์ประกอบเก่า) หรือสร้างแท็บใหม่หากยังไม่มี
        Tab = function(_, cfg)
            -- [TAB-MERGE] รวมหลายแท็บเดิมเป็นแท็บเดียว: Build*Tab ยังเรียก Parent:Tab({Title = ชื่อเดิม}) เหมือนเดิม
            -- แต่ได้แท็บที่รวมแล้วกลับไป  flagTitle = ชื่อแท็บเดิม เพื่อให้คีย์ Flag ของค่าที่เคยบันทึกไว้ยังตรงกัน
            local mg = TAB_MERGE[cfg.Title]
            local key = mg and mg.Title or cfg.Title
            local realCfg = mg or cfg
            local rec = UI.tabs[key]
            -- แท็บเดิมถูกทำลายไปแล้ว (หน้าต่างเก่าถูกปิด) ให้สร้างแท็บใหม่แทนการใช้ซ้ำ
            if rec then
                local okA, dead = pcall(function()
                    local main = rec.tab and rec.tab.UIElements and rec.tab.UIElements.Main
                    return typeof(main) == "Instance" and not main:IsDescendantOf(game)
                end)
                if okA and dead then
                    UI.tabs[key] = nil
                    rec = nil
                end
            end
            if rec then
                -- ล้างองค์ประกอบเก่าเฉพาะครั้งแรกของรอบนี้ (แท็บที่รวมกันถูกเรียกหลายครั้งในรอบเดียว ห้ามล้างซ้ำ)
                if rec.gen ~= myGen then
                    for _, it in ipairs(rec.items) do kill(it) end
                    rec.items = {}
                    rec.seen = {}
                end
            else
                rec = { tab = realParent:Tab(realCfg), items = {}, seen = {} }
                UI.tabs[key] = rec
            end
            rec.gen = myGen
            rec.title = key
            return wrapTab(rec, cfg.Title)
        end,
    }, { __index = realParent })
    local Tab = Parent:Tab({ Title = "ฟาร์มอัตโนมัติ", Icon = "tractor" })

    -- สถานะสวิตช์ (อ่านโดย engine ผ่าน deps.on)
    local switches = {
        ConstFarm = false,
        ConstMix = true,
        ConstPaint = true,
        ConstBrick = true,
        ConstNail = true,
        ConstWeld = true,
        ConstDrill = true,
        ConstCollect = false, -- เกมอัปเดตแล้ว ไม่ต้องเก็บเงินเอง (ปิดถาวร ไม่มีปุ่มใน UI)
    }
    local ConstToggle
    -- [PC-MODE] ออโต้ (ก่อสร้าง) ทำงานบนมือถือ -> เข้าโหมดคอม ล็อคปุ่มทัชไว้จนกว่าจะปิดออโต้
    task.spawn(function()
        local prev = false
        while not Module.Dead do
            local act = (switches.ConstFarm == true)
            if act ~= prev then
                prev = act
                if RVXM.REAL_MOBILE then
                    pcall(Notify, act and "โหมดคอม (มือถือ)" or "กลับโหมดมือถือ", act and "ล็อคปุ่มทัชไว้ จนกว่าจะปิดออโต้ฟาร์ม" or "ปลดล็อคปุ่มทัชแล้ว")
                end
            end
            pcall(RVXM.pcLock, act)
            task.wait(0.25)
        end
        pcall(RVXM.pcLock, false)
    end)
    local runEng = select(2, pcall(CreateRunEngine))
    if type(runEng) ~= "table" then runEng = nil end

    -- ออโต้งานก่อสร้าง
    local okC, cEngine = pcall(CreateConstructionEngine, {
        on = function(key) return switches[key] == true end,
        turnOff = function()
            switches.ConstFarm = false
            if ConstToggle then pcall(function() ConstToggle:Set(false) end) end
        end,
        notify = Notify,
        run = runEng,
    })
    if okC then
        Tab:Section({ Title = "งานก่อสร้าง" })
        ConstToggle = Tab:Toggle({
            Title = "งานก่อสร้างอัตโนมัติ",
            Value = false,
            Callback = function(v)
                switches.ConstFarm = v
            end,
        })
        local cPara = Tab:Paragraph({ Title = "สถานะงานก่อสร้าง", Desc = "หยุดทำงาน" })
        task.spawn(function()
            while okC and cEngine and not Module.Dead do
                pcall(function()
                    cPara:SetDesc(string.format("%s | จำนวนงานที่ทำ: %d", cEngine.status(), cEngine.jobs()))
                end)
                task.wait(0.5)
            end
        end)
        Tab:Button({
            Title = "สมัครงานก่อสร้างทันที",
            Callback = function() task.spawn(cEngine.hire) end,
        })
    else
        warn("[RVX] ConstructionEngine error:", cEngine)
        Notify("ข้อผิดพลาด: งานก่อสร้างอัตโนมัติ", tostring(cEngine))
        cEngine = nil
    end

    -- เอนจินภาพของแท็บผู้เล่น (Fullbright / FOV)
    local okTab, espCleanup, addVisuals = pcall(BuildESPTab, Window, WindUI, Parent, Notify)
    if not okTab then
        addVisuals = nil
        warn("[RVX] BuildESPTab error:", espCleanup)
        Notify("ข้อผิดพลาด: ESP", tostring(espCleanup))
        espCleanup = function() end
    end

    -- แท็บ ผู้เล่น (วิ่งไม่เหนื่อย + ภาพและมุมมอง)
    local okRun, runCleanup = pcall(BuildRunTab, Parent, Notify, runEng or CreateRunEngine(), addVisuals)
    if not okRun then
        warn("[RVX] BuildRunTab error:", runCleanup)
        Notify("ข้อผิดพลาด: ผู้เล่น", tostring(runCleanup))
        runCleanup = function() end
    end

    -- แท็บ บูสเฟรมเรต
    local okBO, boCleanup = pcall(BuildBoostTab, Parent, Notify)
    if not okBO then
        warn("[RVX] BuildBoostTab error:", boCleanup)
        Notify("ข้อผิดพลาด: ปรับปรุงเฟรมเรต", tostring(boCleanup))
        boCleanup = function() end
    end

    -- [NAV] ระบบนำทางทำงานตลอด (ShowPath / GridFallback เปิดตามค่าเริ่มต้น ไม่มีปุ่มเปิดปิดแล้ว)

    for title, rec in pairs(UI.tabs) do
        if rec.gen ~= myGen then
            -- แท็บที่เลิกใช้แล้ว: ลบเฉพาะปุ่มข้างในออก แล้วซ่อนปุ่มแท็บ (ไม่ Destroy ตัวแท็บ)
            -- ห้ามทำลายส่วนในของแท็บ (kill) เพราะ WindUI SelectTab ยังวนอ่าน Frame ของทุกแท็บ จะ error ทุกครั้งที่กดแท็บ
            for _, it in ipairs(rec.items) do kill(it) end
            rec.items = {}
            pcall(function()
                local main = rec.tab.UIElements and rec.tab.UIElements.Main
                if main then main.Visible = false end
            end)
            UI.tabs[title] = nil
        end
    end

    -- ปิดการทำงานและล้างทรัพยากรทั้งหมดของโมดูล
    Module.Cleanup = function()
        Module.Dead = true
        pcall(espCleanup)
        pcall(runCleanup)
        pcall(boCleanup)
        pcall(RVXM.markClear)
        pcall(RVXM.pcLock, false)
        pcall(function() if RVXM._probeGui then RVXM._probeGui:Destroy() end end)
        RVXHold.Enabled = false
        RVXHold.Manual = false
        pcall(RVXHold.sync)
        pcall(RVXHold.restore)
        if cEngine then pcall(cEngine.stop) end
    end
    UI.cleanup = Module.Cleanup -- ให้การรันรอบถัดไปปิดรอบนี้ก่อนเริ่มทำงาน

    -- [PERSIST] โหลดค่าที่ "ผู้ใช้กดบันทึกเอง" ไว้ใน ตั้งค่า > บันทึก Config กลับเข้าสวิตช์ทุกตัว (Set -> เรียก Callback)
    -- ไม่มีการบันทึกอัตโนมัติ: ถ้าไม่ได้กดบันทึก ออกแล้วเข้าใหม่จะเป็นค่าเริ่มต้น
    do
        local cfg = Window.CurrentConfig
        if cfg and cfg.Load then
            task.spawn(function()
                task.wait(1) -- รอให้ UI ทุกตัวสร้างและลงทะเบียนครบก่อน
                if Module.Dead or UI.gen ~= myGen then return end
                pcall(cfg.Load, cfg)
            end)
        end
    end

    return true
end

return Module