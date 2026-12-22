--[[
    UrbanReload - โมดูลเกมสำหรับ RVX Hub
    ไฟล์: games/UrbanReload.lua (ชื่อไฟล์ต้องตรงกับที่ระบุใน maps.lua)
    เรียกใช้: M.Init(Window, UI) เมื่อเริ่ม / M.Unload() เมื่อปิดสคริปต์

    1) ออโต้ฟาม  : ยืนอยู่กับที่ ล็อกหัวเป้าหมายทีละตัว ยิงตัวละ 1 นัด แล้วเก็บของจากศพเอง
    2) ล็อกศีรษะ : ล็อกกล้องที่หัวเป้าหมายใกล้กลางจอภายในวง FOV
    3) ESP ตัวละคร : กรอบ / แถบเลือด / ไฮไลต์โมเดล / ป้ายข้อมูล
    4) ESP วัตถุในแมพ : ไอเทม / Airdrop / เงิน / หีบ / รถ แสดงเป็นป้ายข้อความและ/หรือไฮไลต์โมเดลจริง
    5) หมุนตัว   : ตัวละครหมุนเร็วในสายตาคนอื่น แต่ฝั่งเราเห็นปกติ (กล้อง/การเดินไม่เพี้ยน)
    6) เปิดกล่อง / สถิติ (HUD) / รีโหลดอัตโนมัติ

    การควบคุมเกม: จำลองเมาส์และคีย์บอร์ดเหมือนต่ออุปกรณ์จริง (คอมและมือถือใช้วิธีเดียวกัน)
      คลิกซ้าย = ยิง | คลิกขวา = เล็ง | R = รีโหลด | E = เก็บของ
    บนมือถือ เกมจะสลับเป็นโหมดคอมเองเมื่อรับอินพุตเมาส์ จึงไม่ต้องกดปุ่มบนจอ
]]

local M = {}
local UILib = nil

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local VIM        = game:GetService("VirtualInputManager")
local Workspace  = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer

-- ClientState ของเกม (ReplicatedStorage.Weapons.ClientState) ใช้อ่านค่าเท่านั้น เช่น CursorFree, Frozen, Reloading, Aiming
local CS = nil
task.spawn(function()
    local ok, m = pcall(function()
        local w = ReplicatedStorage:WaitForChild("Weapons", 15)
        return w and require(w:WaitForChild("ClientState", 15))
    end)
    if ok and type(m) == "table" then CS = m end
end)

-- ── STATE ──────────────────────────────────────────────────────────────────────
local State = {
    -- ออโต้ฟาม
    AutoFarm    = false,
    FarmMode    = "NPC",     -- NPC | Player | Both
    FarmRange   = 150,       -- ระยะยิงสูงสุด (studs) ตัวละครไม่เคลื่อนที่เอง
    GunName     = "",        -- ว่าง = ใช้ปืนแรกที่เจอ

    -- การเล็ง
    CamLock     = false,
    Priority    = "Near",    -- ลำดับเลือกเป้า: Near ใกล้ที่สุด | Far ไกลที่สุด (ใช้ตอนเลือกเป้าใหม่ ทั้งโหมดล็อกกล้องและล็อกเมื่อเล็ง)
    DangerFirst = false,     -- เปิด = เลือกคนอันตรายที่สุดก่อน (ทับตัวเลือกใกล้/ไกล) / ปิด = ใช้ตัวเลือกใกล้/ไกลตามปกติ
    AimLock     = false,     -- ล็อกเมื่อเล็ง (ADS): กดเล็งแล้วล็อกคนที่เล็งอยู่ ไม่หลุดจนกว่าจะตายหรือเลิกเล็ง (คอม/มือถือ)
    AimMode     = "Both",
    FOV         = 220,       -- รัศมีวงเล็งจากกลางหน้าจอ (พิกเซล) ล็อกเฉพาะเป้าหมายภายในวงนี้
    Smooth      = 100,       -- 100 = ล็อกทันที ค่าต่ำกว่านี้กล้องจะหมุนตามอย่างนุ่มนวล
    BreakAway   = true,      -- ปล่อยการล็อกเมื่อผู้เล่นหมุนกล้องออกจากเป้าหมาย แล้วเลือกเป้าหมายใหม่ตามทิศทางที่หัน
    BreakPx     = 70,        -- ระยะการเคลื่อนไหว (พิกเซล) ที่ถือว่าตั้งใจหมุนกล้องออก (ขยับเล็กน้อยไม่ปล่อย)
    WallCheck   = false,
    SkipSafe    = true,      -- ข้ามผู้เล่นที่อยู่ในเขตปลอดภัย
    ShowFOV     = true,

    -- การมองทะลุ (ESP)
    ESP         = false,
    ESPTargets  = "Player",  -- Player | NPC | Both
    ESPTeam     = false,     -- true = ไม่แสดงเพื่อนร่วมทีม
    ESPMaxDist  = 1500,
    ESPBox      = "Corner",  -- Corner | Box | Off
    ESPBar      = true,      -- แถบเลือดข้างกรอบ
    ESPHighlight = true,
    ESPOnTop    = true,      -- ไฮไลต์ทะลุกำแพง
    ESPFillT    = 0.6,
    ESPOutlineT = 0,
    ESPTracer   = false,
    ESPTracerFrom = "Bottom", -- Bottom | Center | Top
    ESPColorMode = "Team",   -- Team | Health | Distance | Single
    ESPColor    = Color3.fromRGB(255, 70, 70),
    ESPVisCheck = false,     -- เปลี่ยนสีเมื่อไม่มีสิ่งกีดขวาง
    ESPName     = true,
    ESPHealth   = true,
    ESPDist     = true,
    ESPWeapon   = false,
    ESPDeclutter = "Shift",  -- Shift | Hide | Off  (วิธีจัดการป้ายที่ทับกัน)
    ESPTextSize = 13,
    ESPScaleByDist = true,
    ESPLabelBG  = true,
    ESPLabelDist = 700,
    ESPMaxLabels = 25,

    -- หมุนตัว (Spin)
    Spin        = false,
    SpinSpeed   = 1200,      -- องศาต่อวินาที (ในสายตาคนอื่น)
    SpinDir     = "Right",   -- Right | Left | Random (สลับทิศเป็นช่วง ๆ)

    -- ออโต้รีโหลด / HUD สถิติ
    AutoReload  = true,      -- กดรีโหลดเองเมื่อกระสุนหมด (ทำงานได้แม้ไม่เปิดออโต้ฟาม)
    HUD         = false,

    -- ESP โลก
    WESP        = false,
    WELoot      = true,      -- ของตกพื้น / ของจากศพ
    WEAir       = true,      -- Airdrop (กล่อง + เครื่องบิน)
    WECash      = true,      -- ATM / ถุงเงิน
    WEChest     = true,      -- หีบ (Coffres)
    WECase      = false,     -- จุดเปิดกล่อง (CaseStations)
    WECar       = false,     -- รถ
    WECarMode   = "All",     -- All | Empty | Busy
    WEMaxDist   = 1500,
    WEStyle     = "Both",    -- Label (ป้ายข้อความ) | Model (ไฮไลต์โมเดล) | Both (ทั้งสองแบบ)
    WEModelMax  = 12,        -- จำนวนโมเดลที่ไฮไลต์สูงสุด (Roblox จำกัด Highlight รวมประมาณ 31 รายการ)
    WEFill      = 0.6,       -- ความโปร่งใสของสีบนโมเดล (0-1)
}

local function opt(th, en) return { id = th, th = th, en = en } end
local PRIO_LABEL = { opt("ใกล้ที่สุด", "Nearest"), opt("ไกลที่สุด", "Farthest") }
local function prioOf(label)
    if label == PRIO_LABEL[2].id then return "Far" end
    return "Near"
end
local MODE_LABEL = { opt("NPC (ซอมบี้/บอส)", "NPC (zombies/boss)"), opt("ผู้เล่น", "Players"), opt("ทั้งหมด", "All") }
local function modeOf(label)
    if label == MODE_LABEL[1].id then return "NPC" end
    if label == MODE_LABEL[2].id then return "Player" end
    return "Both"
end

local conns, runToken, alive = {}, nil, false
local Aim  = { Part = nil }         -- ศีรษะของเป้าหมายที่กล้องกำลังล็อกอยู่
local function weak() return setmetatable({}, { __mode = "k" }) end
-- Shot = เป้าหมายที่ยิงแล้ว 1 นัด / Hit = เป้าหมายที่โดนยิงจนเลือดลดหรือล้ม (ไม่เลือกซ้ำ) / Pend = นัดที่รอตรวจผล
local Farm = { Target = nil, LastPos = nil, PickT = 0, Skip = weak(), Shot = weak(), Hit = weak(), Pend = {},
               Firing = false, FireT = 0, FireModel = nil, AmmoBefore = nil, AimModel = nil, AimT = 0 }
local Cam  = { Rot = nil, Final = nil, T = 0 }    -- มุมกล้องที่สคริปต์กำหนด (ใช้กับออโต้ฟาม)
local npcCache = {}
local fovCircle = nil
local mouseDown = false
local adsDown, adsT, lastTargetT = false, 0, 0
local IS_MOBILE = UIS.TouchEnabled and not (UIS.KeyboardEnabled and UIS.MouseEnabled)

local function camera() return Workspace.CurrentCamera end

local function isMobile() return IS_MOBILE end

-- ── TARGET HELPERS ─────────────────────────────────────────────────────────────
-- สถานะ "ล้ม": เลือดยังไม่หมดแต่ไม่ควรยิงซ้ำ (ไม่ทราบชื่อ flag ของเกม จึงตรวจจาก attribute หลายรูปแบบ)
-- หากตรวจไม่พบ สามารถเพิ่มชื่อ attribute ที่เกมใช้ในรายการ DOWN_WORDS ด้านล่าง
local DOWN_WORDS = { "downed", "knocked", "ragdoll", "incapac", "unconscious", "isdown", "fallen" }
local function flagged(inst)
    if not inst then return false end
    for k, v in pairs(inst:GetAttributes()) do
        local name = string.lower(k)
        local hit = (name == "down")
        if not hit then
            for _, w in ipairs(DOWN_WORDS) do
                if string.find(name, w, 1, true) then hit = true break end
            end
        end
        if hit and (v == true or (type(v) == "number" and v ~= 0)) then return true end
    end
    return false
end

local downCache = setmetatable({}, { __mode = "k" })
local function isDowned(model, hum)
    local c = downCache[model]
    local now = os.clock()
    if c and now - c.t < 0.1 then return c.v end
    local v = false
    if flagged(model) or flagged(hum) or flagged(model:FindFirstChild("HumanoidRootPart")) then
        v = true
    else
    end
    downCache[model] = { t = now, v = v }
    return v
end

local function parts(model)
    if not model or not model.Parent then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end
    if not Players:GetPlayerFromCharacter(model) and isDowned(model, hum) then return end
    local head = model:FindFirstChild("Head")
    local root = model:FindFirstChild("HumanoidRootPart")
    if not (head and root) then return end
    return hum, head, root
end

local function inSafeZone(model)
    local hl = model:FindFirstChild("SafeZoneOutline")       -- Highlight ที่พบในข้อมูลของเกม (ถือว่าเปิดอยู่ = อยู่ในเขตปลอดภัย)
    if hl and hl:IsA("Highlight") and hl.Enabled then return true end
    if model:FindFirstChildOfClass("ForceField") then return true end
    return false
end

local function sameTeam(plr)
    return LP.Team ~= nil and plr.Team == LP.Team
end

-- โฟลเดอร์ที่มีโมเดลโชว์/พรีวิว (มี Humanoid แต่ไม่ใช่เป้าหมายจริง) เช่น โครงกระดูกในตู้โชว์ ตู้เสื้อผ้า ห้องลองของ
local NPC_SKIP_FOLDERS = {
    EssaiSkeleton = true, ApercusGardeRobe = true, WardrobeFocus = true, EssaiGiftFocus = true,
    Cameras = true, ClientHitboxes = true, CarryVisuals = true,
}
local function scanNPCs()
    local list = {}
    local function check(m)
        if m:IsA("Model") and m ~= LP.Character and m:FindFirstChildOfClass("Humanoid")
            and not Players:GetPlayerFromCharacter(m) then
            list[#list + 1] = m
        end
    end
    for _, c in ipairs(Workspace:GetChildren()) do
        if c:IsA("Folder") then
            if not NPC_SKIP_FOLDERS[c.Name] then
                for _, d in ipairs(c:GetChildren()) do check(d) end
            end
        else
            check(c)
        end
    end
    npcCache = list
end

local function listTargets(mode)
    local out = {}
    if mode ~= "NPC" then
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            if p ~= LP and ch and not sameTeam(p) and not (State.SkipSafe and inSafeZone(ch)) then
                out[#out + 1] = ch
            end
        end
    end
    if mode ~= "Player" then
        for _, m in ipairs(npcCache) do
            if m.Parent and not (State.SkipSafe and inSafeZone(m)) then out[#out + 1] = m end
        end
    end
    return out
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- ยานพาหนะที่ผู้เล่นนั่งอยู่: ไม่นับว่าเป็นสิ่งกีดขวาง ไม่งั้นคนขับ/คนนั่งรถจะถูกตัดสินว่า "หลังกำแพง" เพราะตัวรถบัง
-- จากไฟล์ดั้มของเกม: ที่นั่งอยู่ที่ Workspace.Cars.<รุ่นรถ>.VehicleSeats.Driver และ VehicleSeats เป็น "โฟลเดอร์" ไม่ใช่โมเดล
-- โค้ดเดิมหยุดที่โฟลเดอร์ จึงข้ามได้แค่ตัวที่นั่ง (ที่ CanQuery=false อยู่แล้ว) ส่วนตัวถังรถยังบังเส้นเล็ง = ล็อกคนขับไม่ติด
-- แก้: ไต่ขึ้นข้ามโฟลเดอร์ได้ แล้วเลือกโมเดลรถ (Workspace.Cars.<รุ่นรถ>) / หยุดที่โฟลเดอร์ที่เก็บรถหลายคัน (Cars/Vehicles) หรือ Workspace
-- (จำกัดไม่เกิน 3000 ชิ้นส่วนต่อโมเดล กันไปตัดทั้งแมพ / แคช 3 วินาที)
local vehCache = setmetatable({}, { __mode = "k" })
local CAR_CONTAINERS = { Cars = true, Vehicles = true, CarsFolder = true, VehicleFolder = true, Car = true }
local function vehicleOf(hum)
    local seat = hum and hum.SeatPart
    if not seat then return nil end
    local now = os.clock()
    local c = vehCache[seat]
    if c and now - c.t < 3 then return c.m end
    local res = seat
    local cur = seat.Parent
    local steps = 0
    while cur and cur ~= Workspace and steps < 6 do
        steps = steps + 1
        if cur:IsA("Model") then
            if #cur:GetDescendants() <= 3000 then res = cur else break end
        elseif cur:IsA("Folder") then
            if CAR_CONTAINERS[cur.Name] then break end -- ที่เก็บรถทุกคัน: ห้ามขึ้นไปอีก
        else
            break
        end
        cur = cur.Parent
    end
    vehCache[seat] = { t = now, m = res }
    return res
end

local function visible(model, part)
    local cam = camera()
    local ign = { cam, model }
    local me = LP.Character
    if me then
        ign[#ign + 1] = me
        local v = vehicleOf(me:FindFirstChildOfClass("Humanoid"))   -- รถที่เรานั่งอยู่
        if v then ign[#ign + 1] = v end
    end
    local v2 = vehicleOf(model:FindFirstChildOfClass("Humanoid"))   -- รถที่เป้าหมายนั่งอยู่
    if v2 then ign[#ign + 1] = v2 end
    rayParams.FilterDescendantsInstances = ign
    local o = cam.CFrame.Position
    return Workspace:Raycast(o, part.Position - o, rayParams) == nil
end

-- เลือกเป้าหมายล็อกศีรษะ
--   1) ล็อกเหนียว: เป้าเดิมยังมีชีวิต/ยังอยู่ในวงขยาย/ไม่ถูกบัง = ล็อกต่อ ไม่สลับเองระหว่างล็อก
--   2) เป้าใหม่ = คนที่ "ใกล้ตัวที่สุด" ในวง FOV
--   3) คนที่เพิ่งปล่อยล็อก (หมุนกล้องหนี) จะถูกข้าม 1 วินาที ถ้ายังมีคนอื่นให้เลือก -> หันไปหาอีกฝั่งแล้วล็อกคนใหม่ได้ทันที
local Lock = { RelModel = nil, RelT = 0 }

-- ── ความอันตรายของเป้าหมาย ──────────────────────────────────────────────────────
-- คะแนนรวม (สูง = อันตรายกว่า): ใกล้ตัวเรา (สูงสุด 30) + หันหน้าหาเรา (สูงสุด 30) + ถือปืนอยู่ (25)
--   + เพิ่งยิงโดนเรา ภายใน 10 วินาที (50) + KillStreak (สูงสุด 30) + K/D (สูงสุด 20) + กำลังต่อสู้อยู่ (10) / NPC เลือดเยอะแบบบอส (20)
-- ใช้ค่าที่เกมเก็บไว้ (KillStreak, CombatUntil เป็น Attribute ที่ผู้เล่น / Kills, Morts จาก leaderstats / LastAttackerChar ที่ Humanoid / Weapon ที่ปืน)
local HitMe = { id = nil, t = 0, last = nil }
local function noteAttacker()
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local at = hum:GetAttribute("LastAttackTime")
    if at ~= nil and at ~= HitMe.last then
        HitMe.last = at
        HitMe.id = tonumber(hum:GetAttribute("LastAttacker"))
        HitMe.t = os.clock()
        return
    end
    -- เกมเวอร์ชันใหม่: เก็บเป็น ObjectValue "LastAttackerChar" ใต้ Humanoid (ค่า = ตัวละครของคนที่ยิงเรา) ไม่มี Attribute เดิมแล้ว
    local ov = hum:FindFirstChild("LastAttackerChar")
    if ov and ov:IsA("ObjectValue") then
        if HitMe.hum ~= hum then
            HitMe.hum = hum                -- ตัวละครใหม่ (เกิดใหม่): จำค่าเริ่มต้นไว้ ไม่นับเป็นการโดนยิงใหม่
            HitMe.lastChar = ov.Value
            return
        end
        local c = ov.Value
        if c ~= HitMe.lastChar then
            HitMe.lastChar = c
            local plr = c and Players:GetPlayerFromCharacter(c)
            if plr then
                HitMe.id = plr.UserId
                HitMe.t = os.clock()
            end
        end
    end
end

-- kills/deaths: เกมเวอร์ชันใหม่ไม่ได้เก็บเป็น Attribute Stat_Kills/Stat_Deaths แล้ว ใช้ leaderstats (Kills / Morts) แทน
local function statOf(plr, attr, lsName)
    local v = tonumber(plr:GetAttribute(attr))
    if v then return v end
    local ls = plr:FindFirstChild("leaderstats")
    local o = ls and ls:FindFirstChild(lsName)
    return o and tonumber(o.Value) or 0
end
local function dangerScore(model, root)
    local ch = LP.Character
    local myRoot = ch and ch:FindFirstChild("HumanoidRootPart")
    if not (myRoot and root) then return 0 end
    local score = 0
    local d = (root.Position - myRoot.Position).Magnitude
    score = score + math.clamp(1 - d / 200, 0, 1) * 30
    local toMe = myRoot.Position - root.Position
    local flat = Vector3.new(toMe.X, 0, toMe.Z)
    local lv = root.CFrame.LookVector
    local look = Vector3.new(lv.X, 0, lv.Z)
    if flat.Magnitude > 1 and look.Magnitude > 0.1 then
        local dot = flat.Unit:Dot(look.Unit)
        if dot > 0 then score = score + dot * 30 end
    end
    local tool = model:FindFirstChildOfClass("Tool")
    if tool and tool:GetAttribute("Weapon") ~= nil then score = score + 25 end
    local plr = Players:GetPlayerFromCharacter(model)
    if plr then
        if HitMe.id and HitMe.id == plr.UserId and os.clock() - HitMe.t < 10 then score = score + 50 end
        score = score + math.min(tonumber(plr:GetAttribute("KillStreak")) or 0, 10) * 3
        local k, dth = statOf(plr, "Stat_Kills", "Kills"), statOf(plr, "Stat_Deaths", "Morts")
        score = score + math.min(k / (dth + 1), 5) * 4
        local cu = tonumber(plr:GetAttribute("CombatUntil"))
        if cu and cu > workspace:GetServerTimeNow() then score = score + 10 end
    else
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum and hum.MaxHealth >= 300 then score = score + 20 end
    end
    return score
end
local function betterCand(a, b) -- a ควรถูกเลือกก่อน b หรือไม่ ตามลำดับเลือกเป้า
    if State.DangerFirst then return a.score > b.score end
    if State.Priority == "Far" then return a.dist > b.dist end
    return a.dist < b.dist
end

local function pickAimPart()
    local cam = camera()
    if not cam then return nil end
    local center = cam.ViewportSize / 2
    local now = os.clock()
    local list = listTargets(State.AimMode)

    local cur = Aim.Part
    if cur and cur.Parent then
        local inList = false
        for _, m in ipairs(list) do
            if m == cur.Parent then inList = true break end
        end
        if inList then
            local hum, head = parts(cur.Parent)
            if hum and head == cur then
                local v, on = cam:WorldToViewportPoint(head.Position)
                if on and (Vector2.new(v.X, v.Y) - center).Magnitude <= State.FOV * 1.6
                    and (not State.WallCheck or visible(cur.Parent, head)) then
                    return head
                end
            end
        end
    end

    local camPos = cam.CFrame.Position
    local cands = {}
    for _, model in ipairs(list) do
        local hum, head, root = parts(model)
        if hum then
            local v, on = cam:WorldToViewportPoint(head.Position)
            if on and (Vector2.new(v.X, v.Y) - center).Magnitude <= State.FOV
                and (not State.WallCheck or visible(model, head)) then
                local c = { head = head, model = model, dist = (head.Position - camPos).Magnitude, score = 0 }
                if State.DangerFirst then c.score = dangerScore(model, root) end
                cands[#cands + 1] = c
            end
        end
    end
    if #cands == 0 then return nil end

    local rel = (now - Lock.RelT < 1.0) and Lock.RelModel or nil
    local best, any = nil, nil
    for _, c in ipairs(cands) do
        if not any or betterCand(c, any) then any = c end
        if c.model ~= rel and (not best or betterCand(c, best)) then best = c end
    end
    return (best or any).head
end

-- ── ล็อกเมื่อเล็ง (ADS) ────────────────────────────────────────────────────────
-- กดเล็ง -> เลือกเป้าหมายในวง FOV (ใกล้ที่สุด) แล้วล็อกคนนั้นเหนียว: ไม่สนวง FOV / กำแพง / การหมุนกล้องของผู้เล่น
-- ปล่อยการล็อกเมื่อ: เป้าหมายตาย/ล้ม/หายไป หรือผู้เล่นเลิกเล็ง (ตายแล้วต้องเลิกเล็งแล้วกดเล็งใหม่เพื่อล็อกคนต่อไป)
-- ตรวจการเล็งจาก ClientState.Aiming ของเกม (ใช้ได้ทั้งปุ่มเมาส์ขวา และปุ่มเล็งบนมือถือ ทั้งแบบกดค้างและแบบกดสลับ) ถ้าอ่านไม่ได้ใช้เมาส์ขวา
local AL = { Model = nil, Dead = false }
local function isAiming()
    if CS and CS.Aiming ~= nil then return CS.Aiming == true or CS.Scoped == true end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end
local function aimLockPart()
    if not State.AimLock or not isAiming() or (CS and CS.CursorFree) then
        AL.Model, AL.Dead = nil, false
        return nil
    end
    if AL.Model then
        local hum, head = parts(AL.Model)
        if hum and head then return head end
        AL.Model, AL.Dead = nil, true      -- เป้าหมายตายแล้ว: ปล่อย
    end
    if AL.Dead then return nil end         -- ยังเล็งอยู่หลังฆ่า: ไม่ล็อกคนใหม่เอง (ต้องเลิกเล็งแล้วเล็งใหม่)
    local part = pickAimPart()             -- ยังไม่มีเป้า: หาคนในวง FOV (หาทุกเฟรมที่เล็งอยู่ เล็งผ่านใครก็ล็อกคนนั้น)
    if part then AL.Model = part.Parent return part end
    return nil
end

-- ── TOOL / SHOOT ───────────────────────────────────────────────────────────────
-- อาวุธปืนของเกมคือ Tool ที่มี Attribute "Weapon" (ไอเท็มอื่น เช่น เกราะ ชุดปฐมพยาบาล เครื่องดื่ม ยานพาหนะ ไม่ใช่ปืน)
local function isGun(t)
    if not (t and t:IsA("Tool")) then return false end
    if t:GetAttribute("Weapon") == nil or t:GetAttribute("Vehicle") then return false end
    local dur = t:GetAttribute("Durability")
    if type(dur) == "number" and dur <= 0 then return false end    -- อาวุธชำรุด เกมไม่อนุญาตให้ถือ
    return true
end

local function toolNames()
    local names, seen = {}, {}
    local function scan(c)
        if not c then return end
        for _, t in ipairs(c:GetChildren()) do
            if isGun(t) and not seen[t.Name] then
                seen[t.Name] = true
                names[#names + 1] = t.Name
            end
        end
    end
    scan(LP:FindFirstChildOfClass("Backpack"))
    scan(LP.Character)
    return names
end

local function currentTool()
    local ch = LP.Character
    if not ch then return nil end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if State.GunName ~= "" then
        local t = ch:FindFirstChild(State.GunName) or (bp and bp:FindFirstChild(State.GunName))
        return isGun(t) and t or nil
    end
    for _, t in ipairs(ch:GetChildren()) do         -- อาวุธที่ถืออยู่ในมือก่อน
        if isGun(t) then return t end
    end
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if isGun(t) then return t end
        end
    end
    return nil
end

-- หยิบอาวุธอัตโนมัติ: เฉพาะอาวุธปืน ไม่ทำถี่เกินไป และไม่ทำขณะนั่งยานพาหนะ
local lastEquip = 0
local function ensureEquipped()
    if os.clock() - lastEquip < 1.5 then return end
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or hum.SeatPart or hum.Sit then return end
    local tool = currentTool()
    if tool and tool.Parent ~= ch then
        lastEquip = os.clock()
        pcall(function() hum:EquipTool(tool) end)
    end
end

-- ── จำลองเมาส์ / คีย์บอร์ด ─────────────────────────────────────────────────────
-- ส่งอินพุตผ่าน VirtualInputManager เหมือนต่อเมาส์และคีย์บอร์ดจริง ไม่มีวิธีสำรอง
local function screenCenter()
    local cam = camera()
    return cam and cam.ViewportSize / 2
end

local function click(btn, down)                 -- btn: 0 = ซ้าย (ยิง), 1 = ขวา (เล็ง)
    local c = screenCenter()
    if c then pcall(function() VIM:SendMouseButtonEvent(c.X, c.Y, btn, down, game, 0) end) end
end

local function tapKey(key, hold)
    task.spawn(function()
        pcall(function()
            VIM:SendKeyEvent(true, key, false, game)
            task.wait(hold)
            VIM:SendKeyEvent(false, key, false, game)
        end)
    end)
end

-- ขยับเมาส์ 1 ครั้ง: ให้เกมรู้ว่ามีเมาส์ (มือถือจะสลับเป็นโหมดคอมทันที)
local function wakeMouse()
    local c = screenCenter()
    if c then pcall(function() VIM:SendMouseMoveEvent(c.X, c.Y, game) end) end
end

local function setMouse(down)
    if down == mouseDown then return end
    mouseDown = down
    click(0, down)
end

local function setAds(down)
    if down == adsDown then return end
    adsDown = down
    if down then adsT = os.clock() end
    click(1, down)
end

local function wantAds(want)
    if not want then setAds(false) return end
    if not adsDown then setAds(true) return end
    -- ท่าเล็งหลุด (เช่น หลังรีโหลด): เล็งใหม่
    if CS and CS.Aiming == false and not CS.Reloading and os.clock() - adsT > 0.8 then
        setAds(false)
        setAds(true)
    end
end

local function adsReady()
    if CS and CS.Aiming ~= nil then
        return CS.Aiming == true or os.clock() - adsT > 0.6
    end
    return os.clock() - adsT > 0.35
end

-- สาเหตุที่เกมไม่ให้ยิง: เคอร์เซอร์ถูกปลดล็อก (เปิดเมนู) หรืออยู่ในเขตปลอดภัย
local lastWarn = 0
local function fireBlockedReason()
    if not isMobile() and CS and CS.CursorFree then return "cursor" end
    local ch = LP.Character
    if ch and ch:GetAttribute("InSafeZone") then return "safe" end
    return nil
end
local function warnOnce(msg)
    if os.clock() - lastWarn < 6 then return end
    lastWarn = os.clock()
    if UILib and UILib.Notify then
        pcall(function() UILib:Notify({ Title = { th = "ออโต้ฟาม", en = "Auto Farm" }, Content = msg, Duration = 5 }) end)
    end
end

local function heldGun()
    local ch = LP.Character
    if not ch then return nil end
    for _, t in ipairs(ch:GetChildren()) do
        if isGun(t) then return t end
    end
    return nil
end

-- ── วง FOV แบบ UI (ใช้เมื่อไม่มี Drawing เช่น มือถือ) ─────────────────────────────
local Fov = { gui = nil, frame = nil, stroke = nil }

function Fov.draw(show, cam)
    if not show or not cam then
        if Fov.frame then Fov.frame.Visible = false end
        return
    end
    if not (Fov.gui and Fov.gui.Parent and Fov.frame) then
        local ok, host = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
        if not (ok and host) then host = LP:FindFirstChildOfClass("PlayerGui") end
        if not host then return end
        local g = Instance.new("ScreenGui")
        g.Name = "RVX_FOV"
        g.IgnoreGuiInset = true
        g.ResetOnSpawn = false
        g.DisplayOrder = 9
        g.Parent = host
        local f = Instance.new("Frame")
        f.BackgroundTransparency = 1
        f.BorderSizePixel = 0
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Parent = g
        local cr = Instance.new("UICorner")
        cr.CornerRadius = UDim.new(0.5, 0)
        cr.Parent = f
        local st = Instance.new("UIStroke")
        st.Thickness = 1.5
        st.Parent = f
        Fov.gui, Fov.frame, Fov.stroke = g, f, st
    end
    local vp = cam.ViewportSize
    Fov.frame.Position = UDim2.fromOffset(vp.X / 2, vp.Y / 2)
    Fov.frame.Size = UDim2.fromOffset(State.FOV * 2, State.FOV * 2)
    Fov.stroke.Color = Aim.Part and Color3.fromRGB(80, 255, 120) or Color3.fromRGB(255, 80, 80)
    Fov.frame.Visible = true
end

-- ── LOOPS ──────────────────────────────────────────────────────────────────────
local function drawFOV()
    local show = State.ShowFOV and (State.CamLock or State.AimLock) and not State.AutoFarm
    local cam = camera()
    if fovCircle == nil then
        local ok, c = false, nil
        if not isMobile() and Drawing then
            ok, c = pcall(function() return Drawing.new("Circle") end)
        end
        fovCircle = ok and c or false
        if fovCircle then
            fovCircle.Thickness = 1
            fovCircle.NumSides = 64
            fovCircle.Filled = false
            fovCircle.Color = Color3.fromRGB(255, 80, 80)
            fovCircle.Transparency = 1
        end
    end
    if fovCircle then
        fovCircle.Visible = show
        if show and cam then
            fovCircle.Position = cam.ViewportSize / 2
            fovCircle.Radius = State.FOV
            fovCircle.Color = Aim.Part and Color3.fromRGB(80, 255, 120) or Color3.fromRGB(255, 80, 80) -- สีเขียว = กำลังล็อกเป้าหมาย
        end
    else
        Fov.draw(show, cam)      -- ไม่มี Drawing / มือถือ: ใช้วง UI แทน
    end
end

-- ── เก็บของจากศพ ───────────────────────────────────────────────────────────────
-- เกมนี้แสดงป้าย "Press [E] to loot" ใน PlayerGui.LootGui เมื่อป้ายขึ้นให้กด E (ทำพร้อมการยิงได้)
local function lootLabelShown()
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    local gui = pg and pg:FindFirstChild("LootGui")
    if not gui then return false end
    local cam = camera()
    local vp = cam and cam.ViewportSize
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") and string.find(string.lower(d.Text), "loot", 1, true) then
            local ok = d.Visible and d.TextTransparency < 0.9 and d.AbsoluteSize.X > 0
            local a = d.Parent
            while ok and a and a ~= pg do
                if a:IsA("GuiObject") and not a.Visible then ok = false end
                if a:IsA("ScreenGui") and not a.Enabled then ok = false end
                a = a.Parent
            end
            if ok and vp then
                local pos = d.AbsolutePosition
                ok = pos.X >= 0 and pos.Y >= 0 and pos.X <= vp.X and pos.Y <= vp.Y
            end
            if ok then return true end
        end
    end
    return false
end

local lootNext = 0
local function lootStep()
    local now = os.clock()
    if now < lootNext then return end
    lootNext = now + 0.2
    if UIS:GetFocusedTextBox() then return end            -- กำลังพิมพ์: ไม่กด E
    if lootLabelShown() then tapKey(Enum.KeyCode.E, 0.04) end
end

-- ── รีโหลด ─────────────────────────────────────────────────────────────────────
local lastReload = 0
local function ammoOf(tool)
    local a = tool and tool:GetAttribute("Ammo")
    return type(a) == "number" and a or nil
end

-- ── ออโต้รีโหลดฉลาด ─────────────────────────────────────────────────────────────
-- กดรีโหลดเฉพาะเมื่อ: ถือปืนอยู่ (ClientState.Equipped) / กระสุนหมด / เกมยังไม่ได้รีโหลดอยู่ (ClientState.Reloading)
-- เมื่อกดแล้วรอให้เกมเริ่มและจบการรีโหลดก่อน ไม่กดซ้ำรัว ๆ / ถ้ากดแล้วกระสุนยังเป็น 0 ติดกัน 3 ครั้ง (เช่น ไม่มีกระสุนสำรอง) พัก 15 วินาที
local Reload = { pressT = 0, seen = false, tries = 0, pause = 0 }

local function autoReload()
    if not State.AutoReload then return end
    local now = os.clock()
    if now < Reload.pause then return end
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 or hum.SeatPart or hum.Sit then return end
    local gun = heldGun()
    if not gun then Reload.seen = false return end
    if CS and CS.Equipped == false then return end
    if CS and CS.Reloading then Reload.seen = true return end      -- เกมกำลังรีโหลดอยู่ รอให้จบก่อน
    if UIS:GetFocusedTextBox() then return end
    if not isMobile() and CS and CS.CursorFree then return end

    local ammo = ammoOf(gun)
    if not (ammo and ammo <= 0) then                               -- มีกระสุนแล้ว: ล้างสถานะ
        Reload.tries, Reload.pressT, Reload.seen = 0, 0, false
        return
    end
    if Reload.seen then                                            -- เพิ่งรีโหลดจบแต่กระสุนยังเป็น 0
        Reload.seen = false
        Reload.tries = Reload.tries + 1
        Reload.pressT = 0
    elseif Reload.pressT > 0 and now - Reload.pressT >= 1.2 then   -- กดไปแล้วแต่เกมไม่เริ่มรีโหลดเลย
        Reload.tries = Reload.tries + 1
    elseif Reload.pressT > 0 then
        return
    end
    if Reload.tries >= 3 then
        Reload.tries, Reload.pressT, Reload.pause = 0, 0, now + 15
        return
    end
    Reload.pressT, lastReload = now, now
    tapKey(Enum.KeyCode.R, 0.06)
end

-- ── HUD สถิติการฟาม ─────────────────────────────────────────────────────────────
-- เวลา / Kills (จาก leaderstats.Kills ที่เพิ่มขึ้น) / เงินที่ได้ (นับเฉพาะเงินที่เพิ่มขึ้น ไม่หักตอนใช้จ่าย) พร้อมค่าเฉลี่ยต่อชั่วโมง
local Stat = { t0 = os.clock(), kills = 0, killLast = nil, money = nil, earned = 0, nextT = 0, gui = nil, lbl = nil, frame = nil }

local function killsNow()
    local ls = LP:FindFirstChild("leaderstats")
    local o = ls and ls:FindFirstChild("Kills")
    return o and tonumber(o.Value) or nil
end

local function statReset()
    Stat.t0, Stat.kills, Stat.earned = os.clock(), 0, 0
    Stat.killLast = killsNow()
    Stat.money = tonumber(LP:GetAttribute("Money"))
    Stat.nextT = 0
end

local function fmtNum(n)
    local s = tostring(math.floor(n + 0.5))
    local neg = string.sub(s, 1, 1) == "-"
    if neg then s = string.sub(s, 2) end
    s = string.reverse(string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))
    if string.sub(s, 1, 1) == "," then s = string.sub(s, 2) end
    return (neg and "-" or "") .. s
end

local function hudDestroy()
    pcall(function() if Stat.gui then Stat.gui:Destroy() end end)
    Stat.gui, Stat.lbl, Stat.frame = nil, nil, nil
end

local function hudCreate()
    if Stat.gui and Stat.gui.Parent then return end
    local ok, host = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    if not (ok and host) then host = LP:FindFirstChildOfClass("PlayerGui") end
    if not host then return end
    local g = Instance.new("ScreenGui")
    g.Name = "RVX_HUD"
    g.ResetOnSpawn = false
    g.DisplayOrder = 11
    g.IgnoreGuiInset = true
    g.Parent = host
    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(220, 74)
    f.Position = UDim2.new(0, 14, 0.5, -37)
    f.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    f.BackgroundTransparency = 0.25
    f.BorderSizePixel = 0
    f.Active = true
    f.Parent = g
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = f
    local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(255, 255, 255); s.Transparency = 0.8; s.Parent = f
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = UDim2.new(1, -16, 1, -10)
    l.Position = UDim2.fromOffset(8, 5)
    l.Font = Enum.Font.GothamMedium
    l.TextSize = 13
    l.TextColor3 = Color3.fromRGB(240, 240, 245)
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.Text = ""
    l.Parent = f
    -- ลากย้ายตำแหน่งได้ (เมาส์ / นิ้ว)
    local dragging, dStart, fStart = false, nil, nil
    f.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dStart, fStart = true, i.Position, f.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dStart
            f.Position = UDim2.new(fStart.X.Scale, fStart.X.Offset + d.X, fStart.Y.Scale, fStart.Y.Offset + d.Y)
        end
    end)
    Stat.gui, Stat.lbl, Stat.frame = g, l, f
end

local function statStep(now)
    if now < Stat.nextT then return end
    Stat.nextT = now + 0.5
    local k = killsNow()
    if k then
        if Stat.killLast and k > Stat.killLast then Stat.kills = Stat.kills + (k - Stat.killLast) end
        Stat.killLast = k
    end
    local m = tonumber(LP:GetAttribute("Money"))
    if m then
        if Stat.money and m > Stat.money then Stat.earned = Stat.earned + (m - Stat.money) end
        Stat.money = m
    end
    if not State.HUD then
        if Stat.gui then hudDestroy() end
        return
    end
    hudCreate()
    if not Stat.lbl then return end
    local el = math.max(now - Stat.t0, 1)
    local hrs = el / 3600
    local h, mi, s = math.floor(el / 3600), math.floor(el / 60) % 60, math.floor(el) % 60
    Stat.lbl.Text = string.format("เวลา  %02d:%02d:%02d\nสังหาร  %s  (%s/ชม.)\nเงินที่ได้รับ  +%s  (%s/ชม.)",
        h, mi, s, k and fmtNum(Stat.kills) or "-", k and fmtNum(Stat.kills / hrs) or "-",
        fmtNum(Stat.earned), fmtNum(Stat.earned / hrs))
end

-- ── ESP โลก (ของตก / Airdrop / เงิน-ตู้ / รถ) ─────────────────────────────────────
-- แสดงป้ายชื่อ + ระยะทางเหนือวัตถุ และ/หรือไฮไลต์โมเดลจริงให้มองเห็นทะลุสิ่งกีดขวาง (จำกัดจำนวนด้วย State.WEModelMax เพราะ Roblox จำกัดจำนวน Highlight)
local CollectionService = game:GetService("CollectionService")
local WE = { gui = nil, hlf = nil, list = {}, labels = {}, hls = {}, nextScan = 0, air = {} }
local WE_MAX_LABELS = 80
local WE_COL = {
    Loot = Color3.fromRGB(255, 190, 60), Air = Color3.fromRGB(255, 70, 90), Cash = Color3.fromRGB(90, 230, 120),
    Chest = Color3.fromRGB(80, 170, 255), Case = Color3.fromRGB(190, 120, 255),
    CarFree = Color3.fromRGB(90, 230, 120), CarBusy = Color3.fromRGB(255, 90, 90),
}

local function weClear()
    pcall(function() if WE.gui then WE.gui:Destroy() end end)
    pcall(function() if WE.hlf then WE.hlf:Destroy() end end)
    WE.gui, WE.hlf, WE.labels, WE.hls, WE.list = nil, nil, {}, {}, {}
end

local function weGui()
    if WE.gui and WE.gui.Parent and WE.hlf and WE.hlf.Parent then return WE.gui end
    weClear()
    local ok, host = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    if not (ok and host) then host = LP:FindFirstChildOfClass("PlayerGui") end
    if not host then return nil end
    local g = Instance.new("ScreenGui")
    g.Name = "RVX_WESP"
    g.IgnoreGuiInset = true
    g.ResetOnSpawn = false
    g.DisplayOrder = 9
    g.ZIndexBehavior = Enum.ZIndexBehavior.Global
    g.Parent = host
    local f = Instance.new("Folder")
    f.Name = "RVX_WESP_HL"
    f.Parent = host
    WE.gui, WE.hlf = g, f
    return g
end

local function weAnchor(inst)
    if inst:IsA("PVInstance") then return inst end
    return inst:FindFirstChildWhichIsA("BasePart", true)
end

local function wePos(a)
    local ok, cf = pcall(function() return a:GetPivot() end)
    return ok and cf and cf.Position or nil
end

local function clip(s, n)
    s = tostring(s or "")
    if (utf8.len(s) or #s) <= n then return s end
    local o = utf8.offset(s, n + 1)
    return (o and string.sub(s, 1, o - 1) or string.sub(s, 1, n)) .. "…"
end

local function weAdd(out, seen, inst, kind, text, col)
    if not inst or seen[inst] then return end
    local p = inst.Parent
    for _ = 1, 4 do                                                -- ถ้าตัวแม่ถูกเพิ่มไปแล้ว ไม่เพิ่มซ้ำ
        if not p or p == Workspace then break end
        if seen[p] then return end
        p = p.Parent
    end
    local a = weAnchor(inst)
    if not a then return end
    seen[inst] = true
    out[#out + 1] = { inst = inst, a = a, kind = kind, text = text, col = col }
end

local function carInfo(m)
    local seats = m:FindFirstChild("VehicleSeats")
    local driver, other = nil, false
    if seats then
        for _, s in ipairs(seats:GetChildren()) do
            if (s:IsA("Seat") or s:IsA("VehicleSeat")) and s.Occupant then
                local plr = Players:GetPlayerFromCharacter(s.Occupant.Parent)
                if s.Name == "Driver" or s:IsA("VehicleSeat") then driver = plr and plr.Name or "NPC" else other = true end
            end
        end
    end
    return driver, other
end

local function airMatch(inst)
    if not (inst:IsA("Model") or inst:IsA("BasePart")) then return nil end
    local n = string.lower(inst.Name)
    if string.find(n, "airdrop", 1, true) then
        return string.find(n, "plane", 1, true) and "plane" or "crate"
    end
    if inst.Name == "Crate" and inst.Parent and inst.Parent:FindFirstChild("Parachute") then return "crate" end
    return nil
end

local function weScan()
    weGui()                                                        -- สร้าง GUI ก่อนคำนวณรายการ (weGui อาจล้างรายการเก่า)
    local out, seen = {}, {}
    local S = State

    -- เงิน: ATM (Workspace.AtmCash) และถุงเงินที่ตกพื้น (CashBag*)
    if S.WECash then
        local f = Workspace:FindFirstChild("AtmCash")
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if m:IsA("Model") then
                    local lbl = m:FindFirstChild("Montant", true)
                    local tl = lbl and lbl:FindFirstChildWhichIsA("TextLabel", true)
                    local amt = (tl and tl.Text ~= "") and (" " .. clip(tl.Text, 14)) or ""
                    weAdd(out, seen, m, "Cash", "ATM" .. amt, WE_COL.Cash)
                end
            end
        end
    end

    -- ของตกพื้น: แท็ก "GroundLoot" (LootShared.TAG) + โฟลเดอร์ Workspace.GroundLoot / LootLocal
    if S.WELoot or S.WECash then
        local function lootItem(it)
            local nm = it.Name
            for _, a in ipairs({ "Item", "ItemName", "Weapon", "Kind" }) do
                local v = it:GetAttribute(a)
                if type(v) == "string" and v ~= "" then nm = v break end
            end
            if string.sub(it.Name, 1, 7) == "CashBag" or string.sub(nm, 1, 7) == "CashBag" then
                if S.WECash then weAdd(out, seen, it, "Cash", clip(nm, 22), WE_COL.Cash) end
            elseif S.WELoot then
                weAdd(out, seen, it, "Loot", clip(nm, 22), WE_COL.Loot)
            end
        end
        for _, it in ipairs(CollectionService:GetTagged("GroundLoot")) do
            if it:IsDescendantOf(Workspace) then lootItem(it) end
        end
        for _, fn in ipairs({ "GroundLoot", "LootLocal" }) do
            local f = Workspace:FindFirstChild(fn)
            if f then
                for _, it in ipairs(f:GetChildren()) do lootItem(it) end
            end
        end
    end

    -- Airdrop: จับจากชื่อ (Airdrop* / Crate ที่มี Parachute อยู่ข้างกัน) ที่เพิ่มเข้ามาใน Workspace
    if S.WEAir then
        for inst in pairs(WE.air) do
            if inst.Parent and inst:IsDescendantOf(Workspace) then
                local kind = airMatch(inst)
                if kind then
                    weAdd(out, seen, inst, "Air", kind == "plane" and "Airdrop (plane)" or "Airdrop", WE_COL.Air)
                end
            else
                WE.air[inst] = nil
            end
        end
    end

    -- หีบ: Workspace.Coffres
    if S.WEChest then
        local f = Workspace:FindFirstChild("Coffres")
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if m:IsA("Model") then
                    local sign = m:FindFirstChild("Sign")
                    local parts = {}
                    if sign then
                        for _, d in ipairs(sign:GetDescendants()) do
                            if d:IsA("TextLabel") and d.Text ~= "" then parts[#parts + 1] = d.Text end
                        end
                    end
                    local extra = #parts > 0 and (" · " .. clip(table.concat(parts, " "), 24)) or ""
                    weAdd(out, seen, m, "Chest", clip((string.gsub(m.Name, "_", " ")), 24) .. extra, WE_COL.Chest)
                end
            end
        end
    end

    -- จุดเปิดกล่อง: Workspace.CaseStations
    if S.WECase then
        local f = Workspace:FindFirstChild("CaseStations")
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if m:IsA("Model") then weAdd(out, seen, m, "Case", clip(m.Name, 24), WE_COL.Case) end
            end
        end
    end

    -- รถ: Workspace.Cars (ว่าง = เขียว / มีคนขับ = แดง)
    if S.WECar then
        local f = Workspace:FindFirstChild("Cars")
        if f then
            for _, m in ipairs(f:GetChildren()) do
                if m:IsA("Model") then
                    local driver, other = carInfo(m)
                    local mode = S.WECarMode
                    if (mode == "Empty" and (driver or other)) or (mode == "Busy" and not (driver or other)) then
                        -- ถูกกรองออก
                    elseif driver then
                        weAdd(out, seen, m, "Car", clip(m.Name, 20) .. " · " .. clip(driver, 14), WE_COL.CarBusy)
                    elseif other then
                        weAdd(out, seen, m, "Car", clip(m.Name, 20) .. " · +1", WE_COL.CarBusy)
                    else
                        weAdd(out, seen, m, "Car", clip(m.Name, 20), WE_COL.CarFree)
                    end
                end
            end
        end
    end

    -- เรียงตามระยะ ตัดตามระยะสูงสุด
    local cam = camera()
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local origin = hrp and hrp.Position or (cam and cam.CFrame.Position)
    local list = {}
    if origin then
        for _, it in ipairs(out) do
            local p = wePos(it.a)
            if p then
                it.d = (p - origin).Magnitude
                if it.d <= S.WEMaxDist then list[#list + 1] = it end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
    end
    WE.list = list

    -- ไฮไลต์โมเดลของวัตถุที่ใกล้ที่สุด (เมื่อเลือกรูปแบบ "โมเดล" หรือ "ป้ายข้อความและโมเดล")
    local want = {}
    if S.WEStyle ~= "Label" and weGui() then
        for i = 1, math.min(S.WEModelMax, #list) do want[list[i].inst] = list[i] end
    end
    for inst, hl in pairs(WE.hls) do
        if not want[inst] or not inst.Parent then
            pcall(function() hl:Destroy() end)
            WE.hls[inst] = nil
        end
    end
    for inst, it in pairs(want) do
        local hl = WE.hls[inst]
        if not (hl and hl.Parent) then
            hl = Instance.new("Highlight")
            hl.Adornee = inst:IsA("Tool") and (inst:FindFirstChild("Handle") or inst) or inst
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.OutlineTransparency = 0
            hl.Parent = WE.hlf
            WE.hls[inst] = hl
        end
        hl.FillTransparency = S.WEFill
        hl.FillColor, hl.OutlineColor = it.col, it.col
    end
end

local function weStep()
    local cam = camera()
    local g = weGui()
    if not (cam and g) then return end
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local origin = hrp and hrp.Position or cam.CFrame.Position
    local n = (State.WEStyle == "Model") and 0 or math.min(#WE.list, WE_MAX_LABELS)
    for i = 1, n do
        local it = WE.list[i]
        local lbl = WE.labels[i]
        if not lbl then
            lbl = Instance.new("TextLabel")
            lbl.AnchorPoint = Vector2.new(0.5, 0.5)
            lbl.AutomaticSize = Enum.AutomaticSize.XY
            lbl.Size = UDim2.fromOffset(0, 0)
            lbl.BackgroundColor3 = Color3.new(0, 0, 0)
            lbl.BackgroundTransparency = 0.55
            lbl.BorderSizePixel = 0
            lbl.Font = Enum.Font.GothamBold
            lbl.TextSize = 12
            lbl.TextStrokeTransparency = 0.5
            lbl.ZIndex = 4
            lbl.Visible = false
            local pad = Instance.new("UIPadding")
            pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 4), UDim.new(0, 4)
            pad.Parent = lbl
            lbl.Parent = g
            WE.labels[i] = lbl
        end
        local p = it.a.Parent and wePos(it.a)
        if p then
            local v, on = cam:WorldToViewportPoint(p)
            if on and v.Z > 0 then
                local txt = it.text .. "  " .. math.floor((p - origin).Magnitude) .. "m"
                if lbl.Text ~= txt then lbl.Text = txt end
                lbl.TextColor3 = it.col
                lbl.Position = UDim2.fromOffset(v.X, v.Y)
                lbl.Visible = true
            else
                lbl.Visible = false
            end
        else
            lbl.Visible = false
        end
    end
    for i = n + 1, #WE.labels do WE.labels[i].Visible = false end
end

local function weInitialAir()
    local function chk(i)
        if airMatch(i) then WE.air[i] = true end
    end
    for _, c in ipairs(Workspace:GetChildren()) do
        chk(c)
        if c:IsA("Folder") and c.Name ~= "Map" then
            for _, d in ipairs(c:GetChildren()) do chk(d) end
        end
    end
end

-- ── การเลือกเป้าหมายฟาม ───────────────────────────────────────────────────────
local function farmOk(model, hrp, allowRetry)
    if Farm.Hit[model] then return false end                -- โดนยิงหรือล้มแล้ว: ไม่เลือกซ้ำ
    local hum, head, root = parts(model)
    if not hum then return false end
    local now = os.clock()
    local sk = Farm.Skip[model]
    if sk and sk > now then return false end
    local st = Farm.Shot[model]                             -- ยิงไปแล้ว 1 นัด: ข้ามไปเป้าหมายอื่น (หากไม่เหลือเป้าหมายอื่นจึงลองซ้ำหลังผ่านไป 1.5 วินาที)
    if st and (not allowRetry or now - st < 1.5) then return false end
    local dist = (root.Position - hrp.Position).Magnitude
    if dist > State.FarmRange then return false end
    if not visible(model, head) then return false end       -- ยิงเฉพาะเป้าที่ไม่มีสิ่งบังศีรษะ
    local score = dist
    local cam = camera()
    if cam then
        local dir = root.Position - cam.CFrame.Position
        if dir.Magnitude > 0.01 then
            local ang = math.deg(math.acos(math.clamp(dir.Unit:Dot(cam.CFrame.LookVector), -1, 1)))
            score += ang * 0.4
        end
    end
    return true, score
end

local function pickFarmTarget(hrp)
    local list = listTargets(State.FarmMode)
    local function best(allowRetry)
        local b, bd
        for _, m in ipairs(list) do
            local ok, d = farmOk(m, hrp, allowRetry)
            if ok and (not bd or d < bd) then b, bd = m, d end
        end
        return b, bd
    end
    local b, bd = best(false)
    local retry = false
    if not b then b, bd = best(true) retry = true end
    local cur = Farm.Target
    if cur and cur ~= b then
        local ok, d = farmOk(cur, hrp, retry)
        if ok and (os.clock() - Farm.PickT < 0.6 or (bd and d <= bd * 1.6 + 6)) then return cur end
    end
    if b ~= cur then Farm.PickT = os.clock() end
    return b
end

-- ตรวจว่ากล้องที่สคริปต์กำหนดชี้ไปที่ศีรษะเป้าหมายแล้วหรือไม่ (ต้องชี้ตรงก่อนยิง)
local function aimedAt(part)
    local cam = camera()
    if not (cam and Cam.Final) or os.clock() - Cam.T > 0.15 then return false end
    local dir = part.Position - cam.CFrame.Position
    if dir.Magnitude < 0.1 then return true end
    return math.deg(math.acos(math.clamp(dir.Unit:Dot(Cam.Final.LookVector), -1, 1))) < 2.5
end

-- ยิงครบ 1 นัด: บันทึกสถานะ แล้วเปลี่ยนไปเป้าหมายถัดไปทันที (ตรวจผลการยิงภายหลังใน processPend)
local function finishShot(model, pos)
    local th = model:FindFirstChildOfClass("Humanoid")
    Farm.Pend[#Farm.Pend + 1] = { model = model, hp = th and th.Health or 0, t = os.clock(), pos = pos }
    Farm.Shot[model] = os.clock()
    Farm.Firing, Farm.FireModel, Farm.AmmoBefore = false, nil, nil
    Farm.Target, Farm.AimModel = nil, nil
    Aim.Part = nil
end

local function processPend(now)
    for i = #Farm.Pend, 1, -1 do
        local e = Farm.Pend[i]
        local m = e.model
        local th = m.Parent and m:FindFirstChildOfClass("Humanoid")
        local root = m.Parent and m:FindFirstChild("HumanoidRootPart")
        if root then e.pos = root.Position end
        local done = false
        if not th or th.Health <= 0 then
            done = true                                  -- ตายแล้ว
        elseif th.Health < e.hp - 0.01 or isDowned(m, th) then
            Farm.Hit[m] = true                           -- โดนยิงหรือล้ม: ไม่เลือกซ้ำ
            done = true
        elseif now - e.t > 1.5 then
            done = true                                  -- ยิงพลาด: คงสถานะ Shot ไว้ และลองซ้ำได้ภายหลังหากไม่มีเป้าหมายอื่น
        end
        if done then table.remove(Farm.Pend, i) end
    end
end

local function farmStep(dt)
    local now = os.clock()
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum and hum.Health > 0) or hum.SeatPart or hum.Sit then
        Farm.Target, Farm.AimModel, Farm.Firing = nil, nil, false
        Aim.Part = nil
        setMouse(false)
        wantAds(false)
        return
    end

    lootStep()              -- เก็บของไปพร้อมการยิง ไม่ต้องหยุดยิง
    processPend(now)

    -- เป้าหมายที่กำลังเล็งหรือยิงอยู่ ตาย ล้ม หรือหายไประหว่างทาง
    local cur = Farm.Target
    if cur and not parts(cur) then
        if Farm.Firing and Farm.FireModel == cur then
            setMouse(false)
            finishShot(cur, Farm.LastPos)
        end
        Farm.Target, Farm.LastPos, Farm.AimModel = nil, nil, nil
        Aim.Part = nil
        setMouse(false)
        Farm.Firing = false
    end

    local target = (Farm.Firing and Farm.FireModel) or pickFarmTarget(hrp)
    Farm.Target = target
    if not target then
        Aim.Part = nil
        Farm.LastPos = nil
        Farm.AimModel = nil
        setMouse(false)
        if now - lastTargetT > 0.8 then wantAds(false) end
        return
    end
    lastTargetT = now

    local _, head, troot = parts(target)
    if not head then return end
    Farm.LastPos = troot.Position
    Aim.Part = head

    ensureEquipped()
    local why = fireBlockedReason()
    if why then
        setMouse(false)
        Farm.Firing = false
        wantAds(false)
        if why == "cursor" then
            warnOnce({ th = "ไม่สามารถยิงได้ขณะเคอร์เซอร์ถูกปลดล็อก (เปิดเมนูหรือกดปุ่ม Alt ค้างไว้) กรุณาปิดเมนูแล้วคลิกในเกมอีกครั้ง", en = "Can't shoot while the cursor is unlocked (menu open or Alt held). Close the menu and click in the game again." })
        else
            warnOnce({ th = "ตัวละครอยู่ในเขตปลอดภัย ไม่สามารถยิงได้ กรุณาออกจากเขตปลอดภัยก่อน", en = "Your character is in a safe zone and can't shoot. Leave the safe zone first." })
        end
        return
    end

    local ammo = ammoOf(heldGun())
    if (ammo and ammo <= 0) or (CS and CS.Reloading) then
        setMouse(false)
        Farm.Firing = false
        return
    end

    wantAds(true)

    -- กำลังยิง 1 นัด: เมื่อกระสุนลดลง (หรือครบเวลา) ให้ปล่อยปุ่มแล้วเปลี่ยนเป้าหมาย
    if Farm.Firing then
        local a = ammoOf(heldGun())
        if (a and Farm.AmmoBefore and a < Farm.AmmoBefore) or now - Farm.FireT > 0.25 then
            setMouse(false)
            finishShot(target, troot.Position)
        end
        return
    end

    -- ขั้นเล็ง: ยิงเมื่อกล้องชี้ที่ศีรษะและท่าเล็งพร้อมแล้วเท่านั้น
    if Farm.AimModel ~= target then Farm.AimModel, Farm.AimT = target, now end
    if now - Farm.AimT > 3 then                         -- เล็งนานเกินไปแต่ยังยิงไม่ได้: ข้ามไปเป้าหมายอื่น
        Farm.Skip[target] = now + 5
        Farm.AimModel = nil
        return
    end
    if heldGun() and adsReady() and now - Farm.AimT >= 0.15 and aimedAt(head) then
        Farm.Firing, Farm.FireT, Farm.FireModel = true, now, target
        Farm.AmmoBefore = ammoOf(heldGun())
        setMouse(true)
    end
end

-- ── เส้นกระสุน (ยิงแล้วมีเส้นแดงจากปลายปืนไปจุดที่เล็ง) ────────────────────────
-- ตรวจจากกระสุนในปืน (Attribute Ammo) ที่ลดลง จึงใช้ได้ทั้งตอนยิงเองและตอนออโต้ฟาม ไม่มีปุ่มตั้งค่า (ทำงานตลอด)
-- เส้นแสดงทิศที่เล็ง (กลางจอ) ไปถึงสิ่งแรกที่ชน ไม่ใช่วิถีจริงของกระสุนในเกม (กระสุนอาจกระจายเล็กน้อย)
local Shot = { gui = nil, list = {}, lastAmmo = nil, lastTool = nil }
local SHOT_LIFE = 0.45
local SHOT_COL = Color3.fromRGB(255, 40, 40)

local function shotGui()
    if Shot.gui and Shot.gui.Parent then return Shot.gui end
    local ok, host = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    if not (ok and host) then host = LP:FindFirstChildOfClass("PlayerGui") end
    if not host then return nil end
    local g = Instance.new("ScreenGui")
    g.Name = "RVX_Shot"
    g.IgnoreGuiInset = true
    g.ResetOnSpawn = false
    g.DisplayOrder = 11
    g.Parent = host
    Shot.gui = g
    return g
end

-- ปลายปืน: Muzzle / FirePoint ถ้ามี ไม่มีใช้ Handle ของปืน ไม่มีอีกใช้ตัวเรา
local function muzzlePos(tool)
    local m = tool and (tool:FindFirstChild("Muzzle", true) or tool:FindFirstChild("FirePoint", true) or tool:FindFirstChild("Handle"))
    if m then
        if m:IsA("Attachment") then return m.WorldPosition end
        if m:IsA("BasePart") then return m.Position end
    end
    local ch = LP.Character
    local r = ch and ch:FindFirstChild("HumanoidRootPart")
    return r and r.Position
end

local function spawnShot(tool)
    local cam = camera()
    local g = shotGui()
    if not (cam and g) then return end
    local a = muzzlePos(tool)
    if not a then return end
    local vp = cam.ViewportSize
    local ray = cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
    local ign = { cam }
    if LP.Character then ign[2] = LP.Character end
    rayParams.FilterDescendantsInstances = ign
    local res = Workspace:Raycast(ray.Origin, ray.Direction * 600, rayParams)
    local b = res and res.Position or (ray.Origin + ray.Direction * 600)
    local f = Instance.new("Frame")
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.BorderSizePixel = 0
    f.BackgroundColor3 = SHOT_COL
    f.Visible = false
    f.Parent = g
    if #Shot.list >= 12 then
        local old = table.remove(Shot.list, 1)
        pcall(function() old.f:Destroy() end)
    end
    Shot.list[#Shot.list + 1] = { f = f, a = a, b = b, t0 = os.clock() }
end

local function shotClear()
    for _, s in ipairs(Shot.list) do pcall(function() s.f:Destroy() end) end
    table.clear(Shot.list)
    pcall(function() if Shot.gui then Shot.gui:Destroy() end end)
    Shot.gui, Shot.lastTool, Shot.lastAmmo = nil, nil, nil
end

local function shotStep(now)
    local tool = heldGun()
    local ammo = tool and ammoOf(tool) or nil
    if tool and ammo and Shot.lastTool == tool and Shot.lastAmmo and ammo < Shot.lastAmmo then
        spawnShot(tool)
    end
    Shot.lastTool, Shot.lastAmmo = tool, ammo

    local cam = camera()
    for i = #Shot.list, 1, -1 do
        local s = Shot.list[i]
        local age = now - s.t0
        if age >= SHOT_LIFE or not cam then
            pcall(function() s.f:Destroy() end)
            table.remove(Shot.list, i)
        else
            local va = cam:WorldToViewportPoint(s.a)
            local vb = cam:WorldToViewportPoint(s.b)
            if va.Z > 0 and vb.Z > 0 then
                local pa, pb = Vector2.new(va.X, va.Y), Vector2.new(vb.X, vb.Y)
                local d = pb - pa
                local f = s.f
                f.Position = UDim2.fromOffset((pa.X + pb.X) / 2, (pa.Y + pb.Y) / 2)
                f.Size = UDim2.fromOffset(math.max(1, d.Magnitude), 2)
                f.Rotation = math.deg(math.atan2(d.Y, d.X))
                f.BackgroundTransparency = age / SHOT_LIFE
                f.Visible = true
            else
                s.f.Visible = false
            end
        end
    end
end

-- ── การมองทะลุ (ESP) ──────────────────────────────────────────────────────────
-- วาดด้วย ScreenGui + Frame (ไม่ใช้ Drawing จึงรองรับมือถือ) คำนวณตำแหน่งใหม่ทุกเฟรม
--   • กรอบ (เต็ม / มุม) แถบเลือด เส้นนำทาง และ Highlight (ทะลุกำแพง) เลือกเปิดแยกกันได้
--   • ป้ายข้อความ: วัดความกว้างจริง ขยับหลบป้ายที่ทับกัน (หรือซ่อนป้ายของเป้าหมายที่ไกลกว่า) และย่อขนาดตามระยะ
-- หมายเหตุ: Roblox แสดง Highlight พร้อมกันได้ประมาณ 31 รายการ ระบบจึงเปิดให้เฉพาะ 30 ตัวที่ใกล้ที่สุด
local TextService = game:GetService("TextService")

local espObjs = {}            -- Model -> item
local espHolder = nil         -- ScreenGui
local espHLFolder = nil       -- Folder เก็บ Highlight
local espList, espListNext, espVisNext = {}, 0, 0

local ESP_FONT    = Enum.Font.GothamBold
local COL_VISIBLE = Color3.fromRGB(255, 235, 60)    -- สีเมื่อมองเห็นเป้าหมายตรง ๆ (เปิด "เปลี่ยนสีเมื่อไม่มีสิ่งกีดขวาง")
local COL_TEAM    = Color3.fromRGB(80, 255, 120)
local COL_ENEMY   = Color3.fromRGB(255, 70, 70)
local COL_NPC     = Color3.fromRGB(255, 170, 40)
local COL_NEAR    = Color3.fromRGB(255, 60, 60)
local COL_FAR     = Color3.fromRGB(90, 200, 255)
-- สถานะการมองเห็น (0 = หลังกำแพง, 1 = โผล่บางส่วน, 2 = เห็นเต็ม)
local STATE_COL = {
    [0] = Color3.fromRGB(150, 150, 160),
    [1] = Color3.fromRGB(255, 205, 60),
    [2] = Color3.fromRGB(255, 60, 60),
}
local STATE_TXT = { [0] = "หลังกำแพง", [1] = "โผล่บางส่วน", [2] = "เห็นเต็ม" }
local ESP_LOS_DIST   = 600   -- ไกลกว่านี้ไม่ตรวจการมองเห็น (ถือว่าหลังกำแพง)
local ESP_NEAR       = 60    -- ใกล้กว่านี้แสดงป้ายเต็มแม้อยู่หลังกำแพง
local ESP_FULL_DIST  = 500   -- ป้ายเต็มแสดงไม่เกินระยะนี้
local ESP_MAX_FULL   = 8     -- ป้ายเต็มสูงสุด (ชื่อ + ระยะ + สถานะ + เลือด)
local ESP_MAX_COMPACT = 20   -- ป้ายย่อสูงสุด (ระยะอย่างเดียว)
local ESP_FADE_DIST  = 120   -- ไกลกว่านี้และอยู่หลังกำแพง = จางลง

local function espParent()
    if espHolder and espHolder.Parent and espHLFolder and espHLFolder.Parent then return espHolder end
    pcall(function() if espHolder then espHolder:Destroy() end end)
    pcall(function() if espHLFolder then espHLFolder:Destroy() end end)
    espHolder, espHLFolder = nil, nil
    for m in pairs(espObjs) do espObjs[m] = nil end
    local ok, host = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
    if not (ok and host) then host = LP:FindFirstChildOfClass("PlayerGui") end
    if not host then return nil end
    local g = Instance.new("ScreenGui")
    g.Name = "RVX_ESP"
    g.IgnoreGuiInset = true
    g.ResetOnSpawn = false
    g.DisplayOrder = 10
    g.ZIndexBehavior = Enum.ZIndexBehavior.Global
    g.Parent = host
    local f = Instance.new("Folder")
    f.Name = "RVX_ESP_HL"
    f.Parent = host
    espHolder, espHLFolder = g, f
    return g
end

local function espRemove(model)
    local it = espObjs[model]
    if not it then return end
    pcall(function() it.hl:Destroy() end)
    pcall(function() it.root:Destroy() end)
    espObjs[model] = nil
end

local function espClearAll()
    for m in pairs(espObjs) do espRemove(m) end
    pcall(function() if espHolder then espHolder:Destroy() end end)
    pcall(function() if espHLFolder then espHLFolder:Destroy() end end)
    espHolder, espHLFolder = nil, nil
    espList, espListNext = {}, 0
end

local function mkFrame(parent, z)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0
    f.BackgroundColor3 = Color3.new(1, 1, 1)
    f.ZIndex = z or 1
    f.Visible = false
    f.Parent = parent
    return f
end

local function espCreate(model, isPlayer)
    local g = espParent()
    if not g then return nil end
    local root = Instance.new("Folder")
    root.Name = "E"
    root.Parent = g
    local it = { model = model, player = isPlayer, root = root, corners = {}, shown = false, rich = "", mKey = nil }

    -- กรอบเต็ม
    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.ZIndex = 2
    box.Visible = false
    box.Parent = root
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Parent = box
    it.box, it.stroke = box, stroke

    -- กรอบมุม (8 ชิ้น)
    for i = 1, 8 do it.corners[i] = mkFrame(root, 2) end

    -- แถบเลือด
    it.barBack = mkFrame(root, 2)
    it.barBack.BackgroundColor3 = Color3.new(0, 0, 0)
    it.barBack.BackgroundTransparency = 0.35
    it.barFill = mkFrame(root, 3)

    -- เส้นนำทาง
    it.tracer = mkFrame(root, 1)
    it.tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    it.tracer.BackgroundTransparency = 0.2

    -- ป้ายข้อความ
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Font = ESP_FONT
    label.RichText = true
    label.TextWrapped = false
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextColor3 = Color3.new(1, 1, 1)
    label.ZIndex = 5
    label.Visible = false
    label.Parent = root
    it.label = label

    -- Highlight (ทะลุกำแพง)
    local hl = Instance.new("Highlight")
    hl.Name = "H"
    hl.Adornee = model
    hl.Enabled = false
    hl.Parent = espHLFolder
    it.hl = hl

    espObjs[model] = it
    return it
end

local function espHide(it)
    if not it.shown then return end
    it.shown = false
    it.box.Visible = false
    for _, f in ipairs(it.corners) do f.Visible = false end
    it.barBack.Visible = false
    it.barFill.Visible = false
    it.tracer.Visible = false
    it.label.Visible = false
end

local function espRect(f, x, y, w, h)
    f.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
    f.Size = UDim2.fromOffset(math.max(1, math.floor(w + 0.5)), math.max(1, math.floor(h + 0.5)))
    f.Visible = true
end

local function esc(s)
    return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function hpColor(frac)
    return Color3.fromHSV(math.clamp(frac, 0, 1) * 0.33, 0.85, 1)
end

local function espColor(c)
    local m = State.ESPColorMode
    if m == "Health" then
        return hpColor(c.hum.Health / math.max(c.hum.MaxHealth, 1))
    elseif m == "Distance" then
        return COL_NEAR:Lerp(COL_FAR, math.clamp(c.dist / math.max(State.ESPMaxDist, 1), 0, 1))
    elseif m == "Single" then
        return State.ESPColor
    end
    if c.plr then return c.team and COL_TEAM or COL_ENEMY end
    return COL_NPC
end

-- สร้างข้อความป้าย: คืนค่า (ข้อความ RichText, ข้อความล้วนสำหรับวัดขนาด, จำนวนบรรทัด)
--   ป้ายเต็ม: บรรทัด 1 = ชื่อ + ระยะ (สีตามช่วงระยะ) / บรรทัด 2 = สถานะการมองเห็น + เลือด
--   ป้ายย่อ : ระยะอย่างเดียว
local function buildText(c, col, full)
    local d = math.floor(c.dist)
    local dc = (c.dist <= 40 and "FF7A3C") or (c.dist <= 120 and "FFE66E") or "8CC8FF"   -- ใกล้ / กลาง / ไกล
    if not full then
        local s = d .. " m"
        return '<font color="#' .. dc .. '">' .. s .. "</font>", s, 1
    end
    local nm = c.plr and (c.plr.DisplayName ~= "" and c.plr.DisplayName or c.plr.Name) or c.model.Name
    local len = utf8.len(nm)
    if len and len > 14 then nm = string.sub(nm, 1, utf8.offset(nm, 14) - 1) .. "…" end
    local hp = math.max(0, math.floor(c.hum.Health))
    local hc = hpColor(c.hum.Health / math.max(c.hum.MaxHealth, 1)):ToHex()
    local st = c.team and "เพื่อนร่วมทีม" or STATE_TXT[c.vis or 0]
    local rich = '<font color="#FFFFFF">' .. esc(nm) .. '</font>  <font color="#' .. dc .. '">' .. d .. " m</font>\n"
        .. '<font color="#' .. col:ToHex() .. '">' .. st .. '</font>  <font color="#' .. hc .. '">♥ ' .. hp .. "</font>"
    local plain = nm .. "  " .. d .. " m\n" .. st .. "  ♥ " .. hp
    return rich, plain, 2
end

local function overlaps(placed, x, y, w, h)
    for _, r in ipairs(placed) do
        if x < r[1] + r[3] and x + w > r[1] and y < r[2] + r[4] and y + h > r[2] then return true end
    end
    return false
end

local function losState(model, head, root)
    local h = visible(model, head)
    local r = visible(model, root)
    if h and r then return 2 end
    if h or r then return 1 end
    return 0
end

local function espStep()
    local now = os.clock()
    local cam = camera()
    if not cam then return end
    if not espParent() then return end
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize

    -- รีเฟรชรายชื่อเป้าหมาย 4 ครั้งต่อวินาที
    if now >= espListNext then
        espListNext = now + 0.25
        local list = {}
        local mode = State.ESPTargets
        if mode ~= "NPC" then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then list[#list + 1] = { m = p.Character, p = p } end
            end
        end
        if mode ~= "Player" then
            for _, m in ipairs(npcCache) do
                if m.Parent then list[#list + 1] = { m = m } end
            end
        end
        espList = list
    end

    local cands = {}
    for _, e in ipairs(espList) do
        local model = e.m
        local hum = model.Parent and model:FindFirstChildOfClass("Humanoid")
        local head = model:FindFirstChild("Head")
        local root = model:FindFirstChild("HumanoidRootPart")
        if hum and head and root and hum.Health > 0 then
            local dist = (root.Position - camPos).Magnitude
            local team = e.p ~= nil and sameTeam(e.p)
            if dist <= State.ESPMaxDist and not (State.ESPTeam and team) then
                cands[#cands + 1] = { model = model, plr = e.p, hum = hum, head = head, root = root, dist = dist, team = team }
            end
        end
    end
    table.sort(cands, function(a, b) return a.dist < b.dist end)
    for i = #cands, 61, -1 do cands[i] = nil end          -- จำกัดไม่เกิน 60 เป้าหมาย (ใกล้สุดก่อน)

    local seen = {}
    for _, c in ipairs(cands) do seen[c.model] = true end
    for model in pairs(espObjs) do
        if not seen[model] then espRemove(model) end
    end

    -- [LOS] สถานะการมองเห็น: ตรวจหัวและลำตัวแยกกัน ทุก ~0.25 วินาทีต่อเป้าหมาย (สูงสุด 4 ตัวต่อเฟรม ใกล้สุดก่อน)
    -- เปลี่ยนจาก "หลังกำแพง" เป็นเห็น = กระพริบสั้น ๆ ให้รู้ว่าเพิ่งโผล่
    local budget = 4
    for _, c in ipairs(cands) do
        local it = espObjs[c.model] or espCreate(c.model, c.plr ~= nil)
        c.it = it
        c.vis = 0
        if it then
            if c.dist > ESP_LOS_DIST then
                it.vis, it.visAt = 0, now
            elseif it.vis == nil or (now - (it.visAt or 0) >= 0.25 and budget > 0) then
                if it.vis ~= nil then budget -= 1 end
                local nv = losState(c.model, c.head, c.root)
                if it.vis == 0 and nv > 0 then it.flashUntil = now + 0.7 end
                it.vis, it.visAt = nv, now
            end
            c.vis = it.vis or 0
        end
    end

    -- ลำดับป้ายเต็ม: คนที่เห็นแล้วก่อน แล้วคนที่อยู่ใกล้ (ไม่เกิน ESP_MAX_FULL)
    local order = {}
    for _, c in ipairs(cands) do
        if c.it and c.dist <= ESP_FULL_DIST and (c.vis > 0 or c.dist <= ESP_NEAR) then
            order[#order + 1] = c
        end
    end
    table.sort(order, function(a, b)
        local av, bv = a.vis > 0, b.vis > 0
        if av ~= bv then return av end
        return a.dist < b.dist
    end)
    for i = 1, math.min(#order, ESP_MAX_FULL) do order[i].full = true end

    local placed, compactCount, hlCount = {}, 0, 0

    for _, c in ipairs(cands) do
        local it = c.it
        if it then
            local faded = c.vis == 0 and c.dist > ESP_FADE_DIST and not c.team
            local col = c.team and COL_TEAM or STATE_COL[c.vis]
            local flashing = now < (it.flashUntil or 0)
            local blink = flashing and (math.floor(now * 10) % 2 == 0)
            if blink then col = Color3.new(1, 1, 1) end

            -- Highlight
            if State.ESPHighlight and hlCount < 30 then
                hlCount += 1
                local hl = it.hl
                hl.Enabled = true
                hl.FillColor, hl.OutlineColor = col, col
                hl.FillTransparency = faded and 0.85 or State.ESPFillT
                hl.OutlineTransparency = faded and 0.5 or State.ESPOutlineT
                hl.DepthMode = State.ESPOnTop and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
            else
                it.hl.Enabled = false
            end

            -- ตำแหน่งบนหน้าจอ (จากศีรษะถึงเท้า)
            local tv = cam:WorldToViewportPoint(c.head.Position + Vector3.new(0, 0.9, 0))
            local bv = cam:WorldToViewportPoint(c.root.Position - Vector3.new(0, 3.1, 0))
            local h = math.abs(bv.Y - tv.Y)
            local cx = (tv.X + bv.X) / 2
            local topY = math.min(tv.Y, bv.Y)
            local onScreen = tv.Z > 0 and bv.Z > 0
                and cx > -150 and cx < vp.X + 150 and topY + h > -150 and topY < vp.Y + 150

            if not onScreen then
                espHide(it)
            else
                it.shown = true
                h = math.max(h, 6)
                local w = h * 0.55
                local l, r, b = cx - w / 2, cx + w / 2, topY + h
                local style = State.ESPBox
                local boxT = faded and 0.5 or 0

                -- กรอบ
                it.stroke.Color = col
                it.stroke.Transparency = boxT
                if style == "Box" then
                    espRect(it.box, l, topY, w, h)
                else
                    it.box.Visible = false
                end
                if style == "Corner" then
                    local len = math.max(3, math.min(w, h) * 0.3)
                    local th = 2
                    local cs = it.corners
                    espRect(cs[1], l, topY, len, th)
                    espRect(cs[2], l, topY, th, len)
                    espRect(cs[3], r - len, topY, len, th)
                    espRect(cs[4], r - th, topY, th, len)
                    espRect(cs[5], l, b - th, len, th)
                    espRect(cs[6], l, b - len, th, len)
                    espRect(cs[7], r - len, b - th, len, th)
                    espRect(cs[8], r - th, b - len, th, len)
                    for i = 1, 8 do
                        cs[i].BackgroundColor3 = col
                        cs[i].BackgroundTransparency = boxT
                    end
                else
                    for i = 1, 8 do it.corners[i].Visible = false end
                end

                -- แถบเลือด
                if State.ESPBar then
                    local frac = math.clamp(c.hum.Health / math.max(c.hum.MaxHealth, 1), 0, 1)
                    local fh = math.max(1, h * frac)
                    espRect(it.barBack, l - 6, topY - 1, 4, h + 2)
                    espRect(it.barFill, l - 5, topY + h - fh, 2, fh)
                    it.barFill.BackgroundColor3 = hpColor(frac)
                else
                    it.barBack.Visible = false
                    it.barFill.Visible = false
                end

                -- เส้นนำทาง (ไม่มีปุ่มตั้งค่าแล้ว ปิดอยู่เสมอ ยกเว้นไฟล์ตั้งค่าเดิมเปิดไว้)
                if State.ESPTracer then
                    local from
                    if State.ESPTracerFrom == "Top" then
                        from = Vector2.new(vp.X / 2, 0)
                    elseif State.ESPTracerFrom == "Center" then
                        from = vp / 2
                    else
                        from = Vector2.new(vp.X / 2, vp.Y)
                    end
                    local to = Vector2.new(cx, b)
                    local d = to - from
                    local t = it.tracer
                    t.Size = UDim2.fromOffset(math.max(1, d.Magnitude), 1.5)
                    t.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
                    t.Rotation = math.deg(math.atan2(d.Y, d.X))
                    t.BackgroundColor3 = col
                    t.Visible = true
                else
                    it.tracer.Visible = false
                end

                -- ป้ายข้อความ (ไม่มีกรอบพื้นหลัง ใช้ขอบตัวอักษรบาง ๆ แทน)
                local showLabel = false
                local isFull = c.full == true
                if isFull or compactCount < ESP_MAX_COMPACT then
                    local rich, plain, nLines = buildText(c, col, isFull)
                    local ts = isFull and State.ESPTextSize or 11
                    if isFull then
                        local t = math.clamp(c.dist / ESP_FULL_DIST, 0, 1)
                        ts = ts * (1.1 - 0.3 * t)
                    end
                    ts = math.max(9, math.floor(ts + 0.5))

                    -- วัดขนาดข้อความจริง (เก็บแคชไว้ คำนวณใหม่เมื่อข้อความหรือขนาดเปลี่ยน)
                    local key = plain .. "|" .. ts
                    if it.mKey ~= key then
                        it.mKey = key
                        local okm, sz = pcall(function()
                            return TextService:GetTextSize(plain, ts, ESP_FONT, Vector2.new(1000, 1000))
                        end)
                        it.mSize = okm and sz or Vector2.new(ts * 8, nLines * (ts + 2))
                    end
                    local lw = it.mSize.X + 8
                    local lh = it.mSize.Y + 2
                    local lx = math.clamp(cx - lw / 2, 2, math.max(2, vp.X - lw - 2))
                    local ly = topY - lh - 4
                    if ly < 2 then ly = b + 4 end

                    -- ป้ายทับกัน: ขยับหลบ
                    local ok = true
                    if overlaps(placed, lx, ly, lw, lh) then
                        ok = false
                        local dir = (ly < topY) and -1 or 1
                        for i = 1, 6 do
                            local ny = ly + dir * i * (lh + 2)
                            if ny < 0 or ny + lh > vp.Y then break end
                            if not overlaps(placed, lx, ny, lw, lh) then
                                ly = ny
                                ok = true
                                break
                            end
                        end
                    end

                    if ok then
                        placed[#placed + 1] = { lx, ly, lw, lh }
                        if not isFull then compactCount += 1 end
                        local lb = it.label
                        lb.Position = UDim2.fromOffset(math.floor(lx), math.floor(ly))
                        lb.Size = UDim2.fromOffset(math.ceil(lw), math.ceil(lh))
                        lb.TextSize = ts
                        if it.rich ~= rich then
                            it.rich = rich
                            lb.Text = rich
                        end
                        lb.BackgroundTransparency = 1
                        lb.TextStrokeColor3 = Color3.new(0, 0, 0)
                        lb.TextStrokeTransparency = isFull and 0.3 or 0.45
                        lb.TextTransparency = blink and 0.75 or (faded and 0.45 or 0)
                        lb.Visible = true
                        showLabel = true
                    end
                end
                if not showLabel then it.label.Visible = false end
            end
        end
    end
end

-- ── หมุนตัว (Spin) ───────────────────────────────────────────────────────────
-- หลักการ: ท้ายเฟรม (RenderStepped ลำดับท้ายสุด หลังเกมและกล้องทำงานเสร็จ) หมุนทั้งตัวละครรอบ HumanoidRootPart
--   ฝั่งเราเห็นตัวเองหมุน คนอื่นเห็นหมุน (ตำแหน่งส่งขึ้นเซิร์ฟเวอร์หลังจากนั้น) กล้องไม่หมุนตาม
-- ต้นเฟรมถัดไป (RenderStepped ลำดับแรกสุด) คืนมุมจริงก่อน เกมจึงคำนวณการหันตัว/กล้อง/ยิงจากมุมจริงเสมอ
-- คืนเฉพาะมุม (คงตำแหน่งปัจจุบันไว้) การเดินจึงไม่เพี้ยน / ไม่หมุนขณะนั่งรถหรือตาย
local SPIN_BIND = "RVX_UrbanReload_SpinFix"
local Spin = { saved = nil, hrp = nil, ch = nil, angle = 0, dir = 1, flipT = 0 }

-- ตัวละครเกมนี้ใช้ AnimationConstraint (HumanoidRootPart -> LowerTorso) ไม่ใช่ Motor6D จึงเป็นคนละ assembly:
-- การตั้ง CFrame ให้ HRP ตัวเดียวไม่พาชิ้นส่วนที่มองเห็นไปด้วย คนอื่นจึงไม่เห็นหมุน
-- ต้องหมุน "ทั้งตัว" (PivotTo) โดยให้ HRP ไปอยู่ที่ CFrame ที่ต้องการ แล้วคืนทั้งตัวแบบเดียวกัน
local function setRootCF(ch, hrp, newCF)
    local k = hrp.CFrame:ToObjectSpace(ch:GetPivot())
    ch:PivotTo(newCF * k)
end

local function spinRestore()
    local ch, hrp, rot = Spin.ch, Spin.hrp, Spin.saved
    Spin.saved = nil
    if rot and ch and hrp and hrp.Parent and hrp:IsDescendantOf(ch) then
        setRootCF(ch, hrp, CFrame.new(hrp.Position) * rot)
    end
end

local function spinApply(dt)
    Spin.saved = nil
    if not State.Spin then return end
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) or hum.Health <= 0 or hum.SeatPart or hum.Sit then return end

    local now = os.clock()
    local sign = 1
    if State.SpinDir == "Left" then
        sign = -1
    elseif State.SpinDir == "Random" then
        if now >= Spin.flipT then
            Spin.dir = -Spin.dir
            Spin.flipT = now + 0.15 + math.random() * 0.35
        end
        sign = Spin.dir
    end
    Spin.angle = (Spin.angle + sign * State.SpinSpeed * dt) % 360

    local base = hrp.CFrame.Rotation
    Spin.ch, Spin.hrp, Spin.saved = ch, hrp, base
    setRootCF(ch, hrp, CFrame.new(hrp.Position) * base * CFrame.Angles(0, math.rad(Spin.angle), 0))
end

local AIM_BIND = "RVX_UrbanReload_Aim"

-- ตั้งกล้องไปที่ศีรษะเป้าหมาย: เกมกำหนดกล้องเองทุกเฟรม (CameraType = Scriptable) จึงต้องตั้งซ้ำทุกเฟรม
local function applyFarmCam(cam, step)
    local part = Aim.Part
    if not (part and part.Parent) then
        Cam.Rot, Cam.Final = nil, nil
        return
    end
    local pos = cam.CFrame.Position
    if step then
        local d = part.Position - pos
        if d.Magnitude > 0.5 then
            local flatV = Vector3.new(d.X, 0, d.Z)
            local pitch = math.deg(math.atan2(d.Y, flatV.Magnitude))
            local aimDir = d
            if math.abs(pitch) > 70 then
                local pr = math.rad(70 * (pitch > 0 and 1 or -1))
                local fl = flatV.Magnitude > 0.001 and flatV.Unit or cam.CFrame.LookVector
                aimDir = fl * math.cos(pr) + Vector3.new(0, math.sin(pr), 0)
            end
            local goal = CFrame.lookAt(Vector3.zero, aimDir)
            Cam.Rot, Cam.Final, Cam.T = goal, goal, os.clock()
        end
    end
    if Cam.Final then cam.CFrame = CFrame.new(pos) * Cam.Final end
end

-- ตรวจจับการหมุนกล้องของผู้เล่น: สะสมระยะการเคลื่อนไหว (ลดลงภายใน ~0.1 วินาที) หากเกินค่าที่ตั้งไว้ = กำลังหมุนกล้องออก
local steerAcc, steerT, lastSteer = 0, 0, 0
local function noteSteer(mag)
    if mag < 2 then return end                 -- ขยับเล็กน้อย/มือสั่น ไม่นับเป็นการหมุนกล้อง
    local now = os.clock()
    steerAcc = math.max(0, steerAcc * (1 - math.min(1, (now - steerT) * 6))) + mag
    steerT = now
    if steerAcc >= State.BreakPx then lastSteer = now end
end

local function startLoops(token)
    -- หมุนตัว: ต้นเฟรมคืนมุมจริงก่อน (เกมจะได้คำนวณทิศ/กล้อง/การยิงจากมุมจริง) แล้วท้ายเฟรมหมุนทับ
    pcall(function() RunService:UnbindFromRenderStep(SPIN_BIND) end)
    RunService:BindToRenderStep(SPIN_BIND, Enum.RenderPriority.First.Value, function()
        if runToken ~= token then return end
        pcall(spinRestore)
    end)
    -- หมุนทับท้ายเฟรม (หลังเกม/กล้องคำนวณเสร็จ ก่อนแสดงผล) ฝั่งเราจึงเห็นตัวเองหมุน กล้องไม่ขยับ
    pcall(function() RunService:UnbindFromRenderStep(SPIN_BIND .. "_Apply") end)
    RunService:BindToRenderStep(SPIN_BIND .. "_Apply", Enum.RenderPriority.Last.Value + 10, function(dt)
        if runToken ~= token then return end
        local ok, err = pcall(spinApply, math.min(dt, 0.1))
        if not ok then warn("[RVX] spin: " .. tostring(err)) end
    end)

    -- เริ่มนับสถิติ HUD / ดักของที่เกิดใหม่ใน Workspace (Airdrop)
    statReset()
    weInitialAir()
    conns[#conns + 1] = Workspace.DescendantAdded:Connect(function(i)
        if runToken ~= token then return end
        if airMatch(i) then WE.air[i] = true end
    end)

    -- สแกน NPC ทุก 1 วินาที
    task.spawn(function()
        while runToken == token do
            pcall(scanNPCs)
            task.wait(1)
        end
    end)

    local last = os.clock()
    conns[#conns + 1] = RunService.RenderStepped:Connect(function()
        if runToken ~= token then return end
        local now = os.clock()
        local dt = math.min(now - last, 0.1)
        last = now

        pcall(drawFOV)
        pcall(noteAttacker)
        pcall(shotStep, now)
        pcall(autoReload)
        pcall(statStep, now)
        if State.WESP then
            if now >= WE.nextScan then
                WE.nextScan = now + 1
                pcall(weScan)
            end
            pcall(weStep)
        elseif WE.gui or next(WE.hls) ~= nil then
            weClear()
        end
        if State.ESP then
            pcall(espStep)
        elseif next(espObjs) ~= nil or espHolder then
            espClearAll()
        end

        if State.AutoFarm then
            local ok, err = pcall(farmStep, dt)
            if not ok then warn("[RVX] farmStep: " .. tostring(err)) end
        else
            Farm.Target, Farm.AimModel, Farm.Firing = nil, nil, false
            Cam.Rot, Cam.Final = nil, nil
            if mouseDown then setMouse(false) end
            if adsDown then setAds(false) end
            if not State.CamLock then Aim.Part = nil end
        end
    end)

    -- ตรวจว่าผู้เล่นกำลังหมุนกล้องเอง (เมาส์ / นิ้ว / จอยสติ๊กขวา) เพื่อปล่อยการล็อก
    conns[#conns + 1] = UIS.InputChanged:Connect(function(input, gp)
        if runToken ~= token or not State.CamLock or State.AutoFarm then return end
        local ty = input.UserInputType
        if ty == Enum.UserInputType.MouseMovement then
            noteSteer(input.Delta.Magnitude)
        elseif ty == Enum.UserInputType.Touch then
            if not gp then noteSteer(input.Delta.Magnitude) end
        elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
            if input.Position.Magnitude > 0.25 then lastSteer = os.clock() end
        end
    end)

    -- ล็อกกล้องที่ศีรษะ (ใช้ทั้งออโต้ฟามและโหมดล็อกกล้อง)
    -- ผูกลำดับหลัง GTACamera (Camera) และ Movement (Camera+1) ของเกม จึงใช้ Camera+2 เพื่อไม่ให้ลำดับชนกัน
    -- โหมดล็อกกล้อง: เลือกเป้าหมายในฟังก์ชันนี้ (หลังเกมตั้งกล้องแล้ว) เพื่อให้ได้ทิศทางที่ผู้เล่นหันจริง
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND .. "_Last") end)
    RunService:BindToRenderStep(AIM_BIND .. "_Last", Enum.RenderPriority.Last.Value, function()
        -- ย้ำมุมกล้องอีกครั้งท้ายเฟรม เพื่อป้องกันสคริปต์กล้องของเกมตั้งทับ
        if runToken ~= token or not State.AutoFarm then return end
        local cam = camera()
        if cam then applyFarmCam(cam, false) end
    end)
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
    RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 2, function()
        if runToken ~= token then return end
        local cam = camera()
        if not cam then return end

        if State.AutoFarm then
            applyFarmCam(cam, true)
            return
        end

        if State.AimLock then
            local lp = aimLockPart()
            if lp then
                Aim.Part = lp
                local goal = CFrame.new(cam.CFrame.Position, lp.Position)
                local a = math.clamp(State.Smooth / 100, 0.05, 1)
                cam.CFrame = cam.CFrame:Lerp(goal, a)
                return
            end
        end

        if not State.CamLock then
            Aim.Part = nil
            return
        end

        -- ผู้เล่นกำลังหมุนกล้องเองหรือเคอร์เซอร์ถูกปลดล็อก (เปิดเมนู): ไม่ปรับกล้อง และเลือกเป้าหมายใหม่ตามทิศทางที่หัน
        local steering = State.BreakAway and (os.clock() - lastSteer) < 0.15
        if steering or (CS and CS.CursorFree) then
            if steering then
                -- จำคนที่เพิ่งปล่อยล็อก: เลือกเป้าใหม่จะข้ามคนนี้ 1 วินาที (ถ้ายังมีคนอื่น)
                if Aim.Part and Aim.Part.Parent then Lock.RelModel = Aim.Part.Parent end
                if Lock.RelModel then Lock.RelT = os.clock() end
            end
            Aim.Part = nil
            return
        end

        local part = pickAimPart()
        Aim.Part = part
        if part then
            local goal = CFrame.new(cam.CFrame.Position, part.Position)
            local a = math.clamp(State.Smooth / 100, 0.05, 1)
            cam.CFrame = cam.CFrame:Lerp(goal, a)
        end
    end)
end

-- ── ออโต้เปิดกล่อง ────────────────────────────────────────────────────────────
-- เกมเรียก ReplicatedStorage.Remotes.OpenCase:InvokeServer("<รหัสกล่อง>") เซิร์ฟเวอร์เป็นคนสุ่มและหักเงินเอง
-- เซิร์ฟเวอร์ตอบ {ok, refund, already, kind, weapon, ...} ถ้าเปิดซ้อนจะตอบ "busy" (ระหว่างกล่องก่อนหน้ายังสุ่มอยู่)
local CASES = {
    { id = "Basic",     cost = 5000,  label = opt("กล่องพื้นฐาน Basic (5,000)",  "Basic Case (5,000)") },
    { id = "Normal",    cost = 15000, label = opt("กล่องปกติ Normal (15,000)",   "Normal Case (15,000)") },
    { id = "Legendary", cost = 30000, label = opt("กล่องตำนาน Legendary (30,000)", "Legendary Case (30,000)") },
    { id = "AttUnder",  cost = 40000, label = opt("กล่องอุปกรณ์เสริม AttUnder (~40,000)", "Attachment case AttUnder (~40,000)") },
}
local CASE_RARE = { DRAGON = true, RPG = true, AWP = true, Eagle = true, RiotShield = true, MK14 = true }

local Case = { on = false, gen = 0, id = "Legendary", custom = "", delay = 3, reserve = 0, max = 0, stopRare = true }
local caseStats
local caseLearned = {}   -- ราคาจริงที่เรียนรู้จากเงินที่ลด (ก่อนหักค่าคืน)
local caseGap = {}       -- วินาทีที่เซิร์ฟเวอร์ใช้ต่อกล่อง (เรียนรู้จากการตอบ busy)
local caseToggle, casePara = nil, nil

local function caseReset()
    caseStats = { opens = 0, spent = 0, refund = 0, items = {}, lastTh = "-", lastEn = "-",
        note = { th = "ยังไม่เริ่ม", en = "Not started" } }
end
caseReset()

local function caseOfLabel(label)
    for _, c in ipairs(CASES) do if c.label.id == label then return c.id end end
    return "Legendary"
end
local function caseCurrentId() return Case.custom ~= "" and Case.custom or Case.id end
local function caseCost(id)
    if caseLearned[id] then return caseLearned[id] end
    for _, c in ipairs(CASES) do if c.id == id then return c.cost end end
    return nil
end
local function caseMoney() return tonumber(LP:GetAttribute("Money")) or 0 end
local function caseRemote()
    local rem = ReplicatedStorage:FindFirstChild("Remotes")
    return (rem and rem:FindFirstChild("OpenCase")) or ReplicatedStorage:FindFirstChild("OpenCase", true)
end

local function caseNotify(th, en)
    if UILib and UILib.Notify then
        pcall(function() UILib:Notify({ Title = { th = "เปิดกล่อง", en = "Auto Case" }, Content = { th = th, en = en }, Duration = 5 }) end)
    end
end

local function caseStatus()
    local tally = {}
    for k, v in pairs(caseStats.items) do tally[#tally + 1] = k .. "×" .. v end
    table.sort(tally)
    local got = #tally > 0 and table.concat(tally, "  ") or "-"
    local n = caseStats
    local th = ("%s\nเปิดแล้ว %d | จ่ายสุทธิ %d | คืนเงิน %d\nล่าสุด: %s\nได้รับ: %s\nเงินปัจจุบัน: %d")
        :format(n.note.th, n.opens, n.spent, n.refund, n.lastTh, got, caseMoney())
    local en = ("%s\nOpened %d | Net spent %d | Refunded %d\nLast: %s\nGot: %s\nMoney now: %d")
        :format(n.note.en, n.opens, n.spent, n.refund, n.lastEn, got, caseMoney())
    local gap = caseGap[caseCurrentId()]
    if gap then
        th = th .. ("\nเซิร์ฟเวอร์อนุญาตให้เปิดได้ทุก ~%d วินาที (ระบบเรียนรู้อัตโนมัติ)"):format(math.floor(gap + 0.5))
        en = en .. ("\nServer allows one open every ~%d s (learned)"):format(math.floor(gap + 0.5))
    end
    return { th = th, en = en }
end
local function caseRefresh()
    if casePara then pcall(function() casePara:SetDesc(caseStatus()) end) end
end
local function caseNote(th, en)
    caseStats.note = { th = th, en = en }
    caseRefresh()
end
local function caseStop(th, en, toast)
    Case.on = false
    caseNote(th, en)
    if toast then caseNotify(th, en) end
    if caseToggle then pcall(function() caseToggle:Set(false) end) end
end

local function caseIsSoft(why)
    local w = tostring(why):lower()
    return w:find("busy", 1, true) or w:find("cooldown", 1, true) or w:find("rolling", 1, true) or w:find("wait", 1, true)
end

local function caseLoop(gen, token)
    local function live() return Case.on and Case.gen == gen and runToken == token end
    local function sleep(sec, th, en)
        local t0 = os.clock()
        while live() and os.clock() - t0 < sec do
            local left = math.max(0, sec - (os.clock() - t0))
            caseNote(("%s (%d วินาที)"):format(th, math.ceil(left)), ("%s (%d s)"):format(en, math.ceil(left)))
            task.wait(0.5)
        end
    end

    local remote = caseRemote()
    if not remote then
        caseStop("ไม่พบ remote OpenCase ในเกมนี้", "OpenCase remote not found in this game", true)
        return
    end

    local POLL, BUSY_LIMIT = 2, 90
    local fails, lastOk, sawBusy, fakeRef = 0, nil, false, false

    while live() do
        local id = caseCurrentId()
        local before = caseMoney()
        local cost = caseCost(id)

        if cost and before < cost + Case.reserve then
            caseStop(("หยุด: เงินไม่พอ (ต้องการ %d + เก็บไว้ %d)"):format(cost, Case.reserve),
                ("Stopped: not enough money (need %d + reserve %d)"):format(cost, Case.reserve), true)
            break
        end
        if Case.max > 0 and caseStats.opens >= Case.max then
            caseStop(("หยุด: เปิดครบ %d กล่อง"):format(Case.max), ("Stopped: opened %d cases"):format(Case.max), true)
            break
        end

        local g = caseGap[id]
        if g and lastOk then
            local w = lastOk + g - os.clock()
            if w > 0 then sleep(w, "รอเซิร์ฟเวอร์ว่าง", "Waiting for the server") end
            if not live() then break end
        end

        caseNote("กำลังเปิด " .. id, "Opening " .. id)
        local ok, res = pcall(function() return remote:InvokeServer(id) end)
        local skipDelay = false

        if ok and type(res) == "table" and res.ok == true then
            fails = 0
            local now = os.clock()
            if sawBusy and lastOk and not fakeRef then
                caseGap[id] = math.max(1, now - lastOk - POLL * 0.5)
            end
            sawBusy, fakeRef, lastOk = false, false, now

            caseStats.opens = caseStats.opens + 1
            local refund = tonumber(res.refund) or 0
            local item = tostring(res.weapon or res.item or "?")
            caseStats.refund = caseStats.refund + refund
            caseStats.items[item] = (caseStats.items[item] or 0) + 1
            if res.already then
                caseStats.lastTh = ("%s (ซ้ำ คืน %d)"):format(item, refund)
                caseStats.lastEn = ("%s (duplicate, refund %d)"):format(item, refund)
            else
                caseStats.lastTh, caseStats.lastEn = item .. " (ใหม่!)", item .. " (new!)"
            end

            task.wait(0.25)  -- รอ attribute Money อัปเดต
            local delta = before - caseMoney()
            if delta > 0 then
                caseStats.spent = caseStats.spent + delta
                caseLearned[id] = delta + refund
            end
            if Case.stopRare and CASE_RARE[item] then
                caseStop("หยุด: ได้ของหายาก " .. item, "Stopped: got a rare item " .. item, true)
                break
            end
            caseNote("เปิดสำเร็จ รอการเปิดรอบถัดไป", "Opened, waiting for the next one")
        else
            local why
            if not ok then why = tostring(res)
            elseif type(res) == "table" then why = tostring(res.err or res.error or res.msg or res.reason or "ok=false")
            else why = "reply: " .. tostring(res) end

            if caseIsSoft(why) and (not lastOk or os.clock() - lastOk < BUSY_LIMIT) then
                -- เซิร์ฟเวอร์ยังไม่ว่าง: ไม่นับเป็นความล้มเหลว รอแล้วลองใหม่
                if not lastOk then lastOk, fakeRef = os.clock() - POLL, true end
                sawBusy, skipDelay = true, true
                caseNote(("เซิร์ฟเวอร์ตอบ \"%s\" รอแล้วลองใหม่"):format(why), ("Server replied \"%s\", retrying"):format(why))
                task.wait(POLL)
            else
                fails = fails + 1
                caseNote(("ล้มเหลว %d/5: %s"):format(fails, why), ("Failed %d/5: %s"):format(fails, why))
                if fails >= 5 then
                    caseStop("หยุด: ล้มเหลวติดกัน 5 ครั้ง (" .. why .. ")", "Stopped: failed 5 times in a row (" .. why .. ")", true)
                    break
                end
                task.wait(4)
            end
        end
        caseRefresh()
        if not skipDelay and live() then
            task.wait(math.max(1, Case.delay) + math.random() * 0.4)
        end
    end
end

-- ── UI ─────────────────────────────────────────────────────────────────────────
local gunDropdown = nil

local function buildUI(Window)
    local parent = Window.RVXGameSection or Window
    local token = runToken
    local function L(th, en) return { th = th, en = en } end
    local function sec(tab, th, en) tab:Section({ Title = L(th, en), TextSize = 18 }) end

    -- ═════════════════════════════════════════════════════════════════════════
    -- 1) แท็บ: ออโต้ฟาม
    -- ═════════════════════════════════════════════════════════════════════════
    local FarmTab = parent:Tab({ Title = L("ออโต้ฟาม", "Auto Farm"), Icon = "bolt" })

    sec(FarmTab, "การทำงานหลัก", "Main")
    FarmTab:Toggle({
        Title = L("เปิดใช้งานออโต้ฟาม", "Enable Auto Farm"),
        Desc = L("ตัวละครยืนประจำที่ ล็อกศีรษะและยิงเป้าหมายทีละราย พร้อมเก็บไอเทมจากศพโดยอัตโนมัติ",
                 "Stands still, locks the head, shoots one target at a time and loots corpses automatically"),
        Value = false,
        Flag = "SC_AUTOFARM",
        Callback = function(v)
            State.AutoFarm = v
            if v then wakeMouse() else setMouse(false) setAds(false) end
        end,
    })

    sec(FarmTab, "เป้าหมายและอาวุธ", "Targets & weapon")
    FarmTab:Dropdown({
        Title = L("ประเภทเป้าหมาย", "Target type"),
        Values = MODE_LABEL,
        Value = MODE_LABEL[1].id,
        Flag = "SC_FARMMODE",
        Callback = function(v) if type(v) == "string" then State.FarmMode = modeOf(v) end end,
    })
    FarmTab:Slider({
        Title = L("ระยะยิง (studs)", "Shoot range (studs)"),
        Desc = L("ระบบจะไม่ยิงเป้าหมายที่อยู่ไกลกว่าระยะนี้", "Targets beyond this distance are not shot"),
        Step = 10,
        Value = { Min = 30, Max = 300, Default = 150 },
        Flag = "SC_FARMRANGE",
        Callback = function(v) State.FarmRange = tonumber(v) or 150 end,
    })

    local initialGuns = toolNames()
    gunDropdown = FarmTab:Dropdown({
        Title = L("อาวุธ", "Weapon"),
        Desc = L("หากไม่เลือก ระบบจะใช้ปืนชิ้นแรกที่พบ", "If none is selected, the first gun found is used"),
        Values = initialGuns,
        Flag = "SC_GUN",
        Callback = function(v) if type(v) == "string" then State.GunName = v end end,
    })

    -- อัปเดตรายชื่ออาวุธเมื่อมีการเปลี่ยนแปลง
    task.spawn(function()
        local last = table.concat(initialGuns, "|")
        while runToken == token do
            task.wait(5)
            local names = toolNames()
            local key = table.concat(names, "|")
            if key ~= last and gunDropdown then
                last = key
                pcall(function() gunDropdown:Refresh(names) end)
            end
        end
    end)

    -- ═════════════════════════════════════════════════════════════════════════
    -- 2) แท็บ: ล็อกศีรษะ
    -- ═════════════════════════════════════════════════════════════════════════
    local AimTab = parent:Tab({ Title = L("ล็อกศีรษะ", "Head Lock"), Icon = "crosshair" })

    sec(AimTab, "โหมดการล็อก", "Lock modes")
    AimTab:Toggle({
        Title = L("ล็อกกล้องที่ศีรษะ", "Camera head lock"),
        Desc = L("ล็อกกล้องที่ศีรษะของเป้าหมายที่อยู่ใกล้ที่สุดภายในวง FOV การล็อกต่อเนื่องแม้ขยับเล็กน้อย และเมื่อหมุนกล้องไปทางเป้าหมายอื่น ระบบจะเปลี่ยนไปล็อกเป้าหมายใหม่ทันที",
                 "Locks onto the nearest head inside the FOV circle. Stays locked through small movements; turn the camera toward someone else to lock them instantly"),
        Value = false,
        Flag = "SC_CAMLOCK",
        Callback = function(v) State.CamLock = v end,
    })
    AimTab:Toggle({
        Title = L("ล็อกเมื่อเล็ง (ADS)", "Lock when aiming (ADS)"),
        Desc = L("เมื่อกดเล็ง ระบบจะล็อกศีรษะของเป้าหมายที่กำลังเล็งอยู่ และคงการล็อกแม้หมุนกล้อง จนกว่าเป้าหมายจะตายหรือเลิกเล็ง รองรับทั้งคอมพิวเตอร์ (เมาส์ขวา) และมือถือ (ปุ่มเล็ง)",
                 "Aim down sights to lock the head you are aiming at. Stays locked even if you turn the camera, until the target dies or you stop aiming. Works on PC (right mouse) and mobile (aim button)"),
        Value = false,
        Flag = "SC_AIMLOCK",
        Callback = function(v) State.AimLock = v if not v then AL.Model, AL.Dead = nil, false end end,
    })

    sec(AimTab, "การเลือกเป้าหมาย", "Target selection")
    AimTab:Dropdown({
        Title = L("ประเภทเป้าหมาย", "Target type"),
        Values = MODE_LABEL,
        Value = MODE_LABEL[3].id,
        Flag = "SC_AIMMODE",
        Callback = function(v) if type(v) == "string" then State.AimMode = modeOf(v) end end,
    })
    AimTab:Toggle({
        Title = L("ล็อกเป้าหมายที่อันตรายที่สุดก่อน", "Lock the most dangerous first"),
        Desc = L("เมื่อเปิด ระบบจะเลือกเป้าหมายในวง FOV ที่มีคะแนนความอันตรายสูงสุด โดยพิจารณาจากระยะ ทิศทางที่หันเข้าหาผู้ใช้ การถือปืน การยิงโดนผู้ใช้ล่าสุด KillStreak K/D และสถานะการต่อสู้ และมีผลเหนือลำดับการเลือกด้านล่าง ทั้งนี้มีผลเฉพาะตอนเลือกเป้าหมายใหม่ การล็อกที่มีอยู่แล้วจะไม่เปลี่ยน",
                 "On = picks the highest-threat target in the FOV circle (distance, facing you, holding a gun, just shot you, killstreak, K/D, combat state), overriding the order below. Applies only when choosing a new target; an existing lock does not change"),
        Value = false,
        Flag = "SC_DANGER",
        Callback = function(v) State.DangerFirst = v end,
    })
    AimTab:Dropdown({
        Title = L("ลำดับการเลือกเป้าหมาย", "Target order"),
        Desc = L("ใช้เมื่อปิดโหมดอันตราย ใกล้ที่สุด = เป้าหมายที่อยู่ใกล้ผู้ใช้มากที่สุดในวง / ไกลที่สุด = เป้าหมายที่อยู่ไกลที่สุดในวง",
                 "Used when danger mode is off. Nearest = closest target in the circle / Farthest = furthest target in the circle"),
        Values = PRIO_LABEL,
        Value = PRIO_LABEL[1].id,
        Flag = "SC_PRIO",
        Callback = function(v) if type(v) == "string" then State.Priority = prioOf(v) end end,
    })

    sec(AimTab, "วง FOV", "FOV circle")
    AimTab:Slider({
        Title = L("ขนาดวง FOV", "FOV circle size"),
        Step = 5,
        Value = { Min = 50, Max = 600, Default = 220 },
        Flag = "SC_FOV",
        Callback = function(v) State.FOV = tonumber(v) or 220 end,
    })
    AimTab:Toggle({
        Title = L("ไม่เล็งทะลุสิ่งกีดขวาง", "Do not aim through walls"),
        Value = false,
        Flag = "SC_WALL",
        Callback = function(v) State.WallCheck = v end,
    })

    -- ═════════════════════════════════════════════════════════════════════════
    -- 3) แท็บ: ESP ตัวละคร (ผู้เล่น / NPC)
    -- ═════════════════════════════════════════════════════════════════════════
    local EspTab = parent:Tab({ Title = L("ESP ตัวละคร", "Character ESP"), Icon = "eye" })

    local function pick(labels, values, label, default)
        for i, l in ipairs(labels) do
            if (type(l) == "table" and l.id or l) == label then return values[i] end
        end
        return default
    end
    local function espToggle(title, desc, flag, key, default)
        EspTab:Toggle({
            Title = title, Desc = desc, Value = default, Flag = flag,
            Callback = function(v) State[key] = v end,
        })
    end
    local function espSlider(title, desc, flag, key, min, max, default, step, scale)
        EspTab:Slider({
            Title = title, Desc = desc, Step = step,
            Value = { Min = min, Max = max, Default = default },
            Flag = flag,
            Callback = function(v) State[key] = (tonumber(v) or default) * (scale or 1) end,
        })
    end
    local function espDropdown(title, desc, flag, key, labels, values, defaultIdx)
        EspTab:Dropdown({
            Title = title, Desc = desc, Values = labels, Value = type(labels[defaultIdx]) == "table" and labels[defaultIdx].id or labels[defaultIdx], Flag = flag,
            Callback = function(v)
                if type(v) == "string" then State[key] = pick(labels, values, v, values[defaultIdx]) end
            end,
        })
    end

    local T_LABELS = { opt("ผู้เล่น", "Players"), opt("NPC (ซอมบี้/บอส)", "NPC (zombies/boss)"), opt("ทั้งหมด", "All") }
    local BOX_LABELS = { opt("มุมกล่อง (Corner)", "Corner box"), opt("กล่องเต็ม (Box)", "Full box"), opt("ปิด", "Off") }

    sec(EspTab, "การทำงานหลัก", "Main")
    espToggle(L("เปิดมองทะลุ (ESP)", "Enable ESP"),
        L("แสดงสถานะ (หลังกำแพง / โผล่บางส่วน / เห็นเต็ม) พร้อมระยะทาง", "Shows status (behind wall / partly visible / fully visible) with distance"),
        "SC_ESP", "ESP", false)
    espDropdown(L("เป้าหมายที่แสดง", "Targets to show"), nil, "SC_ESPTARGET", "ESPTargets", T_LABELS, { "Player", "NPC", "Both" }, 1)
    espToggle(L("ซ่อนเพื่อนร่วมทีม", "Hide teammates"), nil, "SC_ESPTEAM", "ESPTeam", false)
    espSlider(L("ระยะแสดงผลสูงสุด (studs)", "Max display range (studs)"),
        L("เป้าหมายที่อยู่ไกลกว่านี้จะไม่ถูกแสดง", "Targets beyond this distance are hidden"),
        "SC_ESPDIST_MAX", "ESPMaxDist", 100, 3000, 1500, 50)

    sec(EspTab, "รูปแบบการแสดงผล", "Display style")
    espToggle(L("ไฮไลต์โมเดลตัวละคร", "Highlight character models"),
        L("ไฮไลต์โมเดลตัวละครจริงให้มองเห็นทะลุสิ่งกีดขวาง สูงสุด 30 ตัวที่อยู่ใกล้ที่สุด", "Highlights the real character model through walls, up to the 30 nearest"),
        "SC_ESPHL", "ESPHighlight", true)
    espDropdown(L("กรอบตัวละคร", "Character box"), nil, "SC_ESPBOX", "ESPBox", BOX_LABELS, { "Corner", "Box", "Off" }, 1)
    espToggle(L("แถบเลือดข้างกรอบ", "Health bar beside box"), nil, "SC_ESPBAR", "ESPBar", true)

    -- ═════════════════════════════════════════════════════════════════════════
    -- 4) แท็บ: ESP วัตถุในแมพ (ไอเทม / Airdrop / เงิน / หีบ / รถ)
    -- ═════════════════════════════════════════════════════════════════════════
    local okW, WorldTab = pcall(function()
        return parent:Tab({ Title = L("ESP วัตถุในแมพ", "World ESP"), Icon = "map-pin" })
    end)
    if not okW then WorldTab = parent:Tab({ Title = L("ESP วัตถุในแมพ", "World ESP"), Icon = "eye" }) end

    sec(WorldTab, "การทำงานหลัก", "Main")
    WorldTab:Toggle({
        Title = L("เปิด ESP วัตถุในแมพ", "Enable world ESP"),
        Desc = L("แสดงชื่อและระยะทางของวัตถุที่เลือกด้านล่าง", "Shows the name and distance of the objects selected below"),
        Value = false,
        Flag = "SC_WESP",
        Callback = function(v) State.WESP = v WE.nextScan = 0 end,
    })
    WorldTab:Slider({
        Title = L("ระยะแสดงผลสูงสุด (studs)", "Max display range (studs)"),
        Desc = L("วัตถุที่อยู่ไกลกว่านี้จะไม่ถูกแสดง", "Objects beyond this distance are hidden"),
        Step = 50,
        Value = { Min = 100, Max = 3000, Default = 1500 },
        Flag = "SC_WEDIST",
        Callback = function(v) State.WEMaxDist = tonumber(v) or 1500 WE.nextScan = 0 end,
    })

    sec(WorldTab, "รูปแบบการแสดงผล", "Display style")
    local WE_STYLE_LABELS = {
        opt("ป้ายข้อความและโมเดล", "Label and model"),
        opt("ป้ายข้อความเท่านั้น", "Label only"),
        opt("โมเดลเท่านั้น", "Model only"),
    }
    WorldTab:Dropdown({
        Title = L("รูปแบบการแสดง", "Display mode"),
        Desc = L("โมเดล = ไฮไลต์โมเดลจริงของวัตถุให้มองเห็นทะลุสิ่งกีดขวาง / ป้ายข้อความ = แสดงชื่อและระยะทางเหนือวัตถุ",
                 "Model = highlights the object's real model through walls / Label = name and distance above the object"),
        Values = WE_STYLE_LABELS,
        Value = WE_STYLE_LABELS[1].id,
        Flag = "SC_WESTYLE",
        Callback = function(v)
            if v == WE_STYLE_LABELS[2].id then State.WEStyle = "Label"
            elseif v == WE_STYLE_LABELS[3].id then State.WEStyle = "Model"
            elseif type(v) == "string" then State.WEStyle = "Both" end
            WE.nextScan = 0
        end,
    })
    WorldTab:Slider({
        Title = L("จำนวนโมเดลสูงสุด", "Max models"),
        Desc = L("ระบบไฮไลต์เฉพาะวัตถุที่อยู่ใกล้ที่สุด เนื่องจาก Roblox จำกัดจำนวนไฮไลต์ที่แสดงได้พร้อมกัน (รวมกับ ESP ตัวละคร)",
                 "Only the nearest objects are highlighted because Roblox limits simultaneous highlights (shared with character ESP)"),
        Step = 1,
        Value = { Min = 5, Max = 20, Default = 12 },
        Flag = "SC_WEMODELMAX",
        Callback = function(v) State.WEModelMax = math.clamp(math.floor(tonumber(v) or 12), 1, 30) WE.nextScan = 0 end,
    })
    WorldTab:Slider({
        Title = L("ความโปร่งใสของสีบนโมเดล (%)", "Model fill transparency (%)"),
        Desc = L("ค่าสูง = มองเห็นโมเดลเดิมชัดเจนขึ้น ค่าต่ำ = สีเข้มขึ้น", "Higher = original model more visible, lower = stronger color"),
        Step = 5,
        Value = { Min = 0, Max = 95, Default = 60 },
        Flag = "SC_WEFILL",
        Callback = function(v) State.WEFill = math.clamp((tonumber(v) or 60) / 100, 0, 1) WE.nextScan = 0 end,
    })

    sec(WorldTab, "วัตถุที่แสดง", "Objects to show")
    local function weToggle(title, desc, flag, key, default)
        WorldTab:Toggle({
            Title = title, Desc = desc, Value = default, Flag = flag,
            Callback = function(v) State[key] = v WE.nextScan = 0 end,
        })
    end
    weToggle(L("ไอเทมบนพื้นและไอเทมจากศพ", "Ground loot / corpse loot"),
        L("ไอเทมที่ตกอยู่บนพื้นและไอเทมที่ดรอปจากศพ (แท็ก GroundLoot)", "Items on the ground and dropped from corpses (GroundLoot tag)"),
        "SC_WELOOT", "WELoot", true)
    weToggle(L("Airdrop (กล่องและเครื่องบิน)", "Airdrop (crate and plane)"),
        L("ตรวจจับจากชื่อวัตถุที่ปรากฏในแมพ จึงแสดงเฉพาะ Airdrop ที่ลงหลังเปิดสคริปต์ หรือที่มีอยู่แล้วตอนเปิดสคริปต์",
          "Detected by object name when it appears in the map, so it shows airdrops that spawn after the script starts (or already present at start)"),
        "SC_WEAIR", "WEAir", true)
    weToggle(L("เงิน (ATM และถุงเงิน)", "Cash (ATM and cash bags)"),
        L("ATM (แสดงยอดเงินหากอ่านค่าได้) และถุงเงิน CashBag ที่ตกอยู่บนพื้น", "ATMs (shows the amount when readable) and dropped CashBag items"),
        "SC_WECASH", "WECash", true)
    weToggle(L("หีบ (Coffres)", "Chests (Coffres)"),
        L("แสดงชื่อหีบและข้อความบนป้ายของหีบ", "Shows the chest name and the text on its sign"),
        "SC_WECHEST", "WEChest", true)
    weToggle(L("จุดเปิดกล่อง (CaseStations)", "Case stations"), nil, "SC_WECASEST", "WECase", false)
    weToggle(L("รถ", "Cars"),
        L("สีเขียว = ว่าง / สีแดง = มีผู้ขับหรือผู้โดยสาร", "Green = empty / Red = driver or passenger inside"),
        "SC_WECAR", "WECar", false)

    local CAR_LABELS = { opt("ทุกคัน", "All cars"), opt("เฉพาะรถว่าง", "Empty only"), opt("เฉพาะรถที่มีผู้ใช้งาน", "Occupied only") }
    WorldTab:Dropdown({
        Title = L("รถที่แสดง", "Cars to show"),
        Values = CAR_LABELS,
        Value = CAR_LABELS[1].id,
        Flag = "SC_WECARMODE",
        Callback = function(v)
            if v == CAR_LABELS[2].id then State.WECarMode = "Empty"
            elseif v == CAR_LABELS[3].id then State.WECarMode = "Busy"
            elseif type(v) == "string" then State.WECarMode = "All" end
            WE.nextScan = 0
        end,
    })

    -- ═════════════════════════════════════════════════════════════════════════
    -- 5) แท็บ: ตัวละคร (หมุนตัว)
    -- ═════════════════════════════════════════════════════════════════════════
    local CharTab = parent:Tab({ Title = L("ตัวละคร", "Character"), Icon = "user" })

    sec(CharTab, "หมุนตัว", "Spin")
    CharTab:Toggle({
        Title = L("หมุนตัวละครด้วยความเร็วสูง", "Fast spin"),
        Desc = L("ผู้เล่นอื่นจะเห็นตัวละครของผู้ใช้หมุนด้วยความเร็วสูง ขณะที่กล้องและการเดินของผู้ใช้ยังคงเป็นปกติ",
                 "Others see your character spinning fast, while your own camera and movement stay normal"),
        Value = false,
        Flag = "SC_SPIN",
        Callback = function(v)
            State.Spin = v
            if not v then spinRestore() end
        end,
    })
    local SPIN_LABELS = { opt("หมุนขวา", "Spin right"), opt("หมุนซ้าย", "Spin left"), opt("สลับทิศทางแบบสุ่ม", "Random direction") }
    CharTab:Dropdown({
        Title = L("ทิศทางการหมุน", "Spin direction"),
        Values = SPIN_LABELS,
        Value = SPIN_LABELS[1].id,
        Flag = "SC_SPINDIR",
        Callback = function(v)
            if v == SPIN_LABELS[2].id then State.SpinDir = "Left"
            elseif v == SPIN_LABELS[3].id then State.SpinDir = "Random"
            elseif type(v) == "string" then State.SpinDir = "Right" end
        end,
    })
    CharTab:Slider({
        Title = L("ความเร็วในการหมุน (องศา/วินาที)", "Spin speed (deg/s)"),
        Desc = L("ค่าสูง = ตัวละครหมุนเร็วขึ้นในสายตาผู้เล่นอื่น", "Higher = faster spin as seen by others"),
        Step = 50,
        Value = { Min = 200, Max = 3000, Default = 1200 },
        Flag = "SC_SPINSPEED",
        Callback = function(v) State.SpinSpeed = tonumber(v) or 1200 end,
    })

    -- ═════════════════════════════════════════════════════════════════════════
    -- 6) แท็บ: เปิดกล่อง
    -- ═════════════════════════════════════════════════════════════════════════
    local CaseTab = parent:Tab({ Title = L("เปิดกล่อง", "Auto Case"), Icon = "box" })

    sec(CaseTab, "การทำงานหลัก", "Main")
    caseToggle = CaseTab:Toggle({
        Title = L("ออโต้เปิดกล่อง", "Auto open cases"),
        Desc = L("เปิดกล่องที่เลือกซ้ำโดยอัตโนมัติ โดยไม่แสดงแอนิเมชันสุ่มบนหน้าจอ (เซิร์ฟเวอร์ยังคงสุ่มรางวัลและหักเงินตามปกติ) สามารถดูไอเทมที่ได้รับในช่องสถานะด้านล่าง",
                 "Opens the selected case repeatedly. No roll animation on screen (the server still rolls and charges as usual). See what you received in the status box below"),
        Value = false,
        Flag = "SC_CASE",
        Callback = function(v)
            if v then
                if Case.on then return end
                Case.gen = Case.gen + 1
                Case.on = true
                caseReset()
                task.spawn(caseLoop, Case.gen, runToken)
            else
                if Case.on then
                    Case.on = false
                    caseNote("หยุดโดยผู้ใช้", "Stopped by user")
                end
            end
        end,
    })

    local caseLabels = {}
    for i, c in ipairs(CASES) do caseLabels[i] = c.label end
    CaseTab:Dropdown({
        Title = L("ประเภทกล่อง", "Case"),
        Desc = L("ราคาของกล่อง AttUnder เป็นค่าประมาณจากบันทึก ระบบจะเรียนรู้ราคาจริงหลังการเปิดกล่อง",
                 "AttUnder's price is an estimate from logs; the script learns the real price after opening"),
        Values = caseLabels,
        Value = CASES[3].label.id,
        Flag = "SC_CASEID",
        Callback = function(v) if type(v) == "string" then Case.id = caseOfLabel(v) end end,
    })
    pcall(function()
        CaseTab:Input({
            Title = L("รหัสกล่องกำหนดเอง (ไม่บังคับ)", "Custom case ID (optional)"),
            Desc = L("หากทราบรหัสของกล่องอื่นจากบันทึก สามารถกรอกที่นี่ได้ หากเว้นว่างไว้ ระบบจะใช้กล่องที่เลือกด้านบน",
                     "If you know another case ID from logs, enter it here. Empty = use the case selected above"),
            Value = "",
            Placeholder = "Legendary",
            Flag = "SC_CASECUSTOM",
            Callback = function(t) Case.custom = (tostring(t or ""):gsub("%s", "")) end,
        })
    end)

    sec(CaseTab, "การตั้งค่า", "Settings")
    CaseTab:Slider({
        Title = L("ระยะหน่วงระหว่างกล่อง (วินาที)", "Delay between cases (seconds)"),
        Desc = L("หากเซิร์ฟเวอร์ตอบกลับว่ายังไม่ว่าง ระบบจะรอและจดจำช่วงเวลาที่ต้องรอ สามารถตั้งค่าให้นานขึ้นเพื่อให้ใกล้เคียงการเล่นจริง (แอนิเมชันในเกมใช้เวลาประมาณ 17–19 วินาที)",
                 "If the server says it is busy the script waits and remembers the interval. Raise it to look closer to a real player (the in-game animation is about 17-19 s)"),
        Step = 1,
        Value = { Min = 1, Max = 30, Default = 3 },
        Flag = "SC_CASEDELAY",
        Callback = function(v) Case.delay = tonumber(v) or 3 end,
    })
    CaseTab:Slider({
        Title = L("เงินสำรองขั้นต่ำ", "Minimum money to keep"),
        Desc = L("ระบบจะหยุดเมื่อเงินคงเหลือจะต่ำกว่าราคากล่องรวมกับค่านี้", "Stops when money would drop below the case price plus this value"),
        Step = 5000,
        Value = { Min = 0, Max = 500000, Default = 0 },
        Flag = "SC_CASERESERVE",
        Callback = function(v) Case.reserve = math.max(0, math.floor(tonumber(v) or 0)) end,
    })
    CaseTab:Slider({
        Title = L("จำนวนกล่องสูงสุด", "Maximum cases"),
        Desc = L("0 = ไม่จำกัดจำนวน", "0 = unlimited"),
        Step = 1,
        Value = { Min = 0, Max = 200, Default = 0 },
        Flag = "SC_CASEMAX",
        Callback = function(v) Case.max = math.max(0, math.floor(tonumber(v) or 0)) end,
    })
    CaseTab:Toggle({
        Title = L("หยุดเมื่อได้ไอเทมหายาก", "Stop on a rare item"),
        Desc = L("DRAGON, RPG, AWP, Eagle, RiotShield, MK14", "DRAGON, RPG, AWP, Eagle, RiotShield, MK14"),
        Value = true,
        Flag = "SC_CASERARE",
        Callback = function(v) Case.stopRare = v end,
    })

    sec(CaseTab, "สถานะ", "Status")
    pcall(function()
        casePara = CaseTab:Paragraph({
            Title = L("สถานะการเปิดกล่อง", "Case status"),
            Desc = L("ยังไม่เริ่มทำงาน", "Not started"),
        })
    end)
    task.spawn(function()
        while runToken == token do
            caseRefresh()
            task.wait(1)
        end
    end)

    -- ═════════════════════════════════════════════════════════════════════════
    -- 7) แท็บ: สถิติและรีโหลด
    -- ═════════════════════════════════════════════════════════════════════════
    local okT, SupTab = pcall(function()
        return parent:Tab({ Title = L("สถิติและรีโหลด", "Stats & Reload"), Icon = "activity" })
    end)
    if not okT then SupTab = parent:Tab({ Title = L("สถิติและรีโหลด", "Stats & Reload"), Icon = "bolt" }) end

    sec(SupTab, "สถิติการฟาม", "Farm stats")
    SupTab:Toggle({
        Title = L("แสดงสถิติบนหน้าจอ (HUD)", "Show stats HUD"),
        Desc = L("แสดงเวลา จำนวนการสังหาร และเงินที่ได้รับ พร้อมค่าเฉลี่ยต่อชั่วโมง สามารถลากเพื่อย้ายตำแหน่งได้ จำนวนการสังหารอ้างอิงจาก leaderstats หากเกมไม่นับการสังหาร NPC จะไม่แสดงในช่องนี้ ส่วนเงินนับเฉพาะยอดที่เพิ่มขึ้น และไม่หักเมื่อมีการใช้จ่าย",
                 "Shows time, kills and money earned with per-hour rates. Draggable. Kills come from leaderstats (NPC kills may not count if the game does not count them). Money counts only increases; spending is not subtracted"),
        Value = false,
        Flag = "SC_HUD",
        Callback = function(v) State.HUD = v Stat.nextT = 0 end,
    })
    pcall(function()
        SupTab:Button({
            Title = L("รีเซ็ตสถิติ", "Reset stats"),
            Callback = function() statReset() end,
        })
    end)

    sec(SupTab, "รีโหลดอัตโนมัติ", "Auto reload")
    SupTab:Toggle({
        Title = L("ออโต้รีโหลดอัจฉริยะ", "Smart auto reload"),
        Desc = L("กดปุ่ม R เฉพาะเมื่อกระสุนหมด และรอให้เกมรีโหลดเสร็จก่อนจึงกดซ้ำ ระบบจะไม่กดขณะเปิดเมนู พิมพ์แชท หรือนั่งอยู่บนรถ หากกดแล้วกระสุนยังคงเป็น 0 ติดต่อกัน 3 ครั้ง (ไม่มีกระสุนสำรอง) ระบบจะหยุดพัก 15 วินาที ทำงานได้โดยไม่ต้องเปิดออโต้ฟาม",
                 "Presses R only when empty and waits for the reload to finish. No presses while a menu or chat is open or in a vehicle. If ammo is still 0 after 3 tries (no reserve) it pauses for 15 s. Works without Auto Farm"),
        Value = true,
        Flag = "SC_AUTORELOAD",
        Callback = function(v) State.AutoReload = v end,
    })
end

-- ── PUBLIC API ─────────────────────────────────────────────────────────────────
function M.Init(Window, UI)
    M.Unload()
    UILib = UI
    alive = true
    runToken = HttpService:GenerateGUID(false)
    buildUI(Window)
    startLoops(runToken)
end

function M.Unload()
    runToken = nil
    alive = false
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND) end)
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND .. "_Last") end)
    pcall(function() RunService:UnbindFromRenderStep(SPIN_BIND) end)
    pcall(function() RunService:UnbindFromRenderStep(SPIN_BIND .. "_Apply") end)
    State.Spin = false
    pcall(spinRestore)
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(conns)
    setMouse(false)
    setAds(false)
    Aim.Part, Farm.Target = nil, nil
    State.AutoFarm, State.CamLock, State.ESP = false, false, false
    State.WESP, State.HUD = false, false
    pcall(weClear)
    WE.air = {}
    pcall(hudDestroy)
    Case.on = false
    Case.gen = Case.gen + 1
    casePara, caseToggle = nil, nil
    pcall(espClearAll)
    pcall(shotClear)
    pcall(function() if Fov.gui then Fov.gui:Destroy() end end)
    Fov.gui, Fov.frame, Fov.stroke = nil, nil, nil
    if fovCircle then
        pcall(function() fovCircle:Remove() end)
        fovCircle = nil
    end
end

return M