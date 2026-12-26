--====================================================================
--  KOYOX | RAREST THAI WORD v1.4.3 (Pin Best Verified Word + Turbo Harvest)
--  Build #10 | PlaceId: 119866158411639 | GameId: 10776383589
--  NEW: Always Pins Your Highest-Tier/Score Previously Answered Word at Slot #1!
--  NEW: Multi-Player Reveal Harvest + Turbo 6P Party / Busy Human Tables
--  Anti-Obvious Legend AI + Word Bank Viewer + Fast Random Timing + Mirrored JSON Bank
--  Hotkeys: [RightShift] Minimize Bubble | [End] Silent Stealth Hide
--====================================================================

local Players            = game:GetService("Players")
local RunService         = game:GetService("RunService")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local HttpService        = game:GetService("HttpService")
local UserInputService   = game:GetService("UserInputService")
local VirtualUser        = game:GetService("VirtualUser")
local RNG                = Random.new()

local LP  = Players.LocalPlayer or Players.PlayerAdded:Wait()
local WS  = workspace
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_RTW_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_RTW_SHUTDOWN, true)
    env.__KOYOX_RTW_SHUTDOWN = nil
    task.wait(0.05)
end

-- Load Shared Kuromi Velvet UI Engine
local KoYoXUI = nil
for _, up in ipairs({ "KoYoX/KoYoX_UI.lua", "KoYoX_UI.lua" }) do
    if loadfile and isfile and isfile(up) then
        local fn = loadfile(up)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
                KoYoXUI = res
                break
            end
        end
    end
end
if not KoYoXUI then
    warn("[KoYoX RarestThaiWord] Missing KoYoX/KoYoX_UI.lua!")
    return
end

-- Load 117-Topic Curated Thai Word Bank
local CURATED_BANK = {}
for _, bp in ipairs({ "KoYoX/RarestThaiWord/wordbank.lua", "RarestThaiWord/wordbank.lua" }) do
    if loadfile and isfile and isfile(bp) then
        local fn = loadfile(bp)
        if fn then
            local ok, res = pcall(fn)
            if ok and type(res) == "table" then
                CURATED_BANK = res
                break
            end
        end
    end
end

-- ====================================================================
-- Persistent Config & Auto-Learned Server-Verified Map Word Bank
-- ====================================================================
local CFG_FILE      = "KoYoX/rtw_cfg.json"
local LEARNED_FILE  = "KoYoX/rtw_learned_bank.json"
local LEARNED_MIRROR = "KoYoX/RarestThaiWord/learned_bank.json"
local REJECTED_FILE = "KoYoX/rtw_rejected_bank.json"
local KEY_FILE      = "KoYoX/ai_key.txt"

local CFG = {
    TargetTier       = 5,            -- 0=All | 5=Legend | 4=Epic | 3=Rare | 2=Good | 1=Common
    ClickMode        = "TYPE_GUIDE", -- TYPE_GUIDE | CLICK_TYPE | CLICK_SUBMIT
    ShowFloatingHUD  = true,
    UseGeminiAI      = true,
    AutoHarvest      = true,
    AFKHarvester     = true,         -- Remembered automatically! Auto Bot 1v1 Legend Harvester
    AFKStrategy      = "HARVEST_UNTESTED", -- HARVEST_UNTESTED | MAX_COINS_LEGEND
    AFKTableMode     = "bot",        -- bot (1v1 Solo Bot B1-B5, waits if full) | party_fill
    AFKDisable3D     = false,        -- Optional ultra-low CPU black screen while AFK
    AntiPrankInk     = true,
    AntiTrollFX      = false,
    AutoClaimRewards = true,
    AutoSnowFlakes   = true,
    FPSBoost         = false,
    AntiAFK          = true,
    HumanTypeSpeed   = 28,           -- ms per character for CLICK_TYPE (randomized +/-45%)
    FastAnswerMinMs  = 150,          -- min randomized reaction delay (ms) after answer box opens
    FastAnswerMaxMs  = 750,          -- max randomized reaction delay (ms) after answer box opens
}

local SAVE_KEYS = {
    "TargetTier", "ClickMode", "ShowFloatingHUD", "UseGeminiAI", "AutoHarvest",
    "AFKHarvester", "AFKStrategy", "AFKTableMode",
    "AntiPrankInk", "AntiTrollFX", "AutoClaimRewards", "AutoSnowFlakes",
    "FPSBoost", "AntiAFK", "HumanTypeSpeed", "FastAnswerMinMs", "FastAnswerMaxMs",
}

local function loadJsonFile(path)
    if not (isfile and readfile and isfile(path)) then return nil end
    local okR, raw = pcall(readfile, path)
    if not okR or type(raw) ~= "string" or raw == "" then return nil end
    local okD, tbl = pcall(HttpService.JSONDecode, HttpService, raw)
    return (okD and type(tbl) == "table") and tbl or nil
end

local function saveJsonFile(path, tbl)
    if not writefile then return end
    if makefolder and (not isfolder or not isfolder("KoYoX")) then pcall(makefolder, "KoYoX") end
    local okE, encoded = pcall(HttpService.JSONEncode, HttpService, tbl)
    if okE and type(encoded) == "string" then pcall(writefile, path, encoded) end
end

local function loadConfig()
    local tbl = loadJsonFile(CFG_FILE)
    if type(tbl) ~= "table" then return end
    for _, k in ipairs(SAVE_KEYS) do
        if tbl[k] ~= nil and type(tbl[k]) == type(CFG[k]) then
            CFG[k] = tbl[k]
        end
    end
end

local function saveConfig()
    local out = {}
    for _, k in ipairs(SAVE_KEYS) do out[k] = CFG[k] end
    saveJsonFile(CFG_FILE, out)
end

loadConfig()

-- Learned Bank: LEARNED[topicId] = { [word] = { tier = 1..5, share = num } }
-- Rejected Bank: persisted across sessions so the bot NEVER retries a 'missing' word twice!
local LEARNED_BANK   = loadJsonFile(LEARNED_FILE) or {}
local REJECTED_WORDS = loadJsonFile(REJECTED_FILE) or {}
local AI_CACHE       = {} -- [topicId .. "_" .. tier] = { word1, word2, ... }
local TOPIC_MISS_STREAK = {} -- [topicId] = consecutive missing count (for AI self-adaptation!)

local function saveLearnedBank()
    if makefolder and (not isfolder or not isfolder("KoYoX/RarestThaiWord")) then
        pcall(makefolder, "KoYoX/RarestThaiWord")
    end
    saveJsonFile(LEARNED_FILE, LEARNED_BANK)
    saveJsonFile(LEARNED_MIRROR, LEARNED_BANK)
end

local function saveRejectedBank()
    saveJsonFile(REJECTED_FILE, REJECTED_WORDS)
end

-- Sanitize any corrupted invalid-UTF8 entries from saved banks on load
local function sanitizeWordMap(tbl)
    local dirty = false
    for tid, map in pairs(tbl) do
        if type(map) == "table" then
            for w in pairs(map) do
                if type(w) ~= "string" or w == "" or utf8.len(w) == nil or string.find(w, "\239\191\189", 1, true) then
                    map[w] = nil
                    dirty = true
                end
            end
        end
    end
    return dirty
end
if sanitizeWordMap(LEARNED_BANK) or (isfile and not isfile(LEARNED_MIRROR) and next(LEARNED_BANK) ~= nil) then
    saveLearnedBank()
end
if sanitizeWordMap(REJECTED_WORDS) then saveRejectedBank() end

local function markWordRejected(topicId, word)
    if type(topicId) ~= "string" or topicId == "" or type(word) ~= "string" or word == "" then return end
    if utf8.len(word) == nil then return end
    if type(REJECTED_WORDS[topicId]) ~= "table" then REJECTED_WORDS[topicId] = {} end
    if not REJECTED_WORDS[topicId][word] then
        REJECTED_WORDS[topicId][word] = true
        saveRejectedBank()
    end
    TOPIC_MISS_STREAK[topicId] = (TOPIC_MISS_STREAK[topicId] or 0) + 1
end

local function countLearnedWords()
    local total, legends, epics = 0, 0, 0
    for _, map in pairs(LEARNED_BANK) do
        if type(map) == "table" then
            for _, meta in pairs(map) do
                total = total + 1
                local t = type(meta) == "table" and tonumber(meta.tier) or 0
                if t == 5 then legends = legends + 1
                elseif t == 4 then epics = epics + 1 end
            end
        end
    end
    return total, legends, epics
end

local function countCuratedWords()
    local total = 0
    for _, tiers in pairs(CURATED_BANK) do
        if type(tiers) == "table" then
            for _, arr in pairs(tiers) do
                if type(arr) == "table" then total = total + #arr end
            end
        end
    end
    return total
end

-- ====================================================================
-- Game Remotes, Tier Metadata & Topic Catalog (Synced from Book!)
-- ====================================================================
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local MsgRemote = Remotes and Remotes:FindFirstChild("Msg")
local ReqRemote = Remotes and Remotes:FindFirstChild("Request")

local GameConfig = nil
do
    local sh = ReplicatedStorage:FindFirstChild("Shared")
    local cm = sh and sh:FindFirstChild("Config")
    if cm and cm:IsA("ModuleScript") then
        local ok, res = pcall(require, cm)
        if ok and type(res) == "table" then GameConfig = res end
    end
end

local TIER_INFO = {
    [5] = { key = "legend", name = "Legend", thai = "ตำนาน",     pts = 120, col = Color3.fromRGB(255, 204, 72) },
    [4] = { key = "epic",   name = "Epic",   thai = "แรร์",       pts = 80,  col = Color3.fromRGB(205, 132, 255) },
    [3] = { key = "rare",   name = "Rare",   thai = "หายาก",     pts = 50,  col = Color3.fromRGB(108, 192, 255) },
    [2] = { key = "good",   name = "Good",   thai = "ไม่ธรรมดา", pts = 30,  col = Color3.fromRGB(128, 236, 168) },
    [1] = { key = "common", name = "Common", thai = "ธรรมดา",    pts = 10,  col = Color3.fromRGB(196, 200, 214) },
}

local TOPIC_LIST      = {} -- { { id, cat, prompt, total }, ... }
local TOPIC_BY_ID     = {}
local TOPIC_BY_PROMPT = {}

local function normPrompt(s)
    return tostring(s or ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
end

local function recordLearnedWord(topicId, word, tier, share, pts)
    if type(topicId) ~= "string" or topicId == "" then return false end
    local w = tostring(word or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local t = tonumber(tier) or 0
    if w == "" or utf8.len(w) == nil or t < 1 or t > 5 then return false end
    if type(LEARNED_BANK[topicId]) ~= "table" then LEARNED_BANK[topicId] = {} end
    local prev = LEARNED_BANK[topicId][w]
    local newShare = tonumber(share) or (prev and prev.share) or nil
    local pNum = tonumber(pts) or 0
    local prevPts = (prev and tonumber(prev.pts)) or 0
    local bestPts = math.max(pNum, prevPts)
    local changed = (prev == nil)
        or (prev.tier ~= t)
        or (tonumber(share) ~= nil and prev.share ~= tonumber(share))
        or (bestPts > prevPts)
    LEARNED_BANK[topicId][w] = {
        tier      = t,
        share     = newShare,
        pts       = bestPts > 0 and bestPts or nil,
        seen      = (prev and tonumber(prev.seen) or 0) + 1,
        updatedAt = os.time(),
    }
    -- If this word was ever mistakenly blacklisted, un-blacklist it now that server verified it!
    if type(REJECTED_WORDS[topicId]) == "table" and REJECTED_WORDS[topicId][w] then
        REJECTED_WORDS[topicId][w] = nil
        saveRejectedBank()
    end
    return changed, (prev == nil)
end

local function getBestVerifiedForTopic(topicId)
    local map = (topicId and type(LEARNED_BANK[topicId]) == "table") and LEARNED_BANK[topicId] or nil
    if not map then return {} end
    local list = {}
    for w, meta in pairs(map) do
        if type(meta) == "table" and tonumber(meta.tier) and tonumber(meta.tier) >= 1 then
            table.insert(list, {
                word  = w,
                tier  = tonumber(meta.tier),
                pts   = tonumber(meta.pts) or 0,
                share = tonumber(meta.share),
            })
        end
    end
    table.sort(list, function(a, b)
        if a.tier ~= b.tier then return a.tier > b.tier end
        if a.pts ~= b.pts then return a.pts > b.pts end
        local sa, sb = a.share or 999, b.share or 999
        if sa ~= sb then return sa < sb end
        return a.word < b.word
    end)
    return list
end

local function invokeGameReq(action, arg)
    if not (ReqRemote and ReqRemote:IsA("RemoteFunction")) then return nil end
    local ok, res = pcall(function() return ReqRemote:InvokeServer(action, arg) end)
    return ok and res or nil
end

local function resolveTopicId(promptStr, idHint)
    if idHint and TOPIC_BY_ID[tostring(idHint)] then return tostring(idHint) end
    local np = normPrompt(promptStr)
    if np == "" then return nil end
    local exact = TOPIC_BY_PROMPT[np]
    if exact then return exact.id end
    -- Fuzzy substring match fallback
    for _, rec in ipairs(TOPIC_LIST) do
        local rp = normPrompt(rec.prompt)
        if string.find(np, rp, 1, true) or string.find(rp, np, 1, true) then
            return rec.id
        end
    end
    return nil
end

local function syncBookCatalog()
    local book = invokeGameReq("book")
    if type(book) ~= "table" or type(book.list) ~= "table" then return 0, 0 end
    table.clear(TOPIC_LIST)
    table.clear(TOPIC_BY_ID)
    table.clear(TOPIC_BY_PROMPT)
    local imported = 0
    local dirty = false
    for _, item in ipairs(book.list) do
        if type(item) == "table" and item.id and item.prompt then
            local rec = {
                id     = tostring(item.id),
                cat    = tostring(item.cat or ""),
                prompt = tostring(item.prompt),
                total  = tonumber(item.total) or 0,
            }
            table.insert(TOPIC_LIST, rec)
            TOPIC_BY_ID[rec.id] = rec
            TOPIC_BY_PROMPT[normPrompt(rec.prompt)] = rec
            if type(item.words) == "table" then
                for _, pair in ipairs(item.words) do
                    if type(pair) == "table" and pair[1] and pair[2] then
                        imported = imported + 1
                        if recordLearnedWord(rec.id, pair[1], pair[2], nil) then
                            dirty = true
                        end
                    end
                end
            end
        end
    end
    if dirty then saveLearnedBank() end
    -- Also import past Match History (verified answers + real server tiers + shares!)
    local hist = invokeGameReq("history")
    if type(hist) == "table" and type(hist.items) == "table" then
        local hDirty = false
        for _, h in ipairs(hist.items) do
            if type(h) == "table" and type(h.a) == "string" and h.a ~= "" and tonumber(h.tier) and h.prompt then
                local tid = resolveTopicId(h.prompt, nil)
                if tid and recordLearnedWord(tid, h.a, h.tier, h.sh, h.p) then
                    hDirty = true
                    imported = imported + 1
                end
            end
        end
        if hDirty then saveLearnedBank() end
    end
    return #TOPIC_LIST, imported
end

-- ====================================================================
-- Gemini AI Live Everyday-Yet-Rare Thai Word Generator
-- ====================================================================
local function readGeminiKey()
    if isfile and readfile and isfile(KEY_FILE) then
        local ok, raw = pcall(readfile, KEY_FILE)
        if ok and type(raw) == "string" then
            local k = raw:gsub("%s+", "")
            if #k >= 15 then return k end
        end
    end
    return ""
end

local function getHttpReqFn()
    return (env and (env.request or env.http_request or (env.syn and env.syn.request)))
        or request or http_request or (http and http.request)
end

local function extractInteractionText(data)
    if type(data) ~= "table" then return nil end
    local chunks = {}
    local function collect(node)
        if type(node) ~= "table" then return end
        if type(node.text) == "string" and node.text ~= "" then table.insert(chunks, node.text) end
        if type(node.content) == "table" then
            for _, item in ipairs(node.content) do collect(item) end
        elseif type(node.content) == "string" and node.content ~= "" then
            table.insert(chunks, node.content)
        end
        if type(node.outputs) == "table" then
            for _, item in ipairs(node.outputs) do collect(item) end
        end
    end
    if type(data.steps) == "table" then
        for i = #data.steps, 1, -1 do
            local st = data.steps[i]
            if type(st) == "table" and (st.type == "model_output" or st.type == "MODEL_OUTPUT" or st.role == "model") then
                collect(st)
                if #chunks > 0 then break end
            end
        end
    end
    if #chunks == 0 and type(data.outputs) == "table" then collect(data) end
    if #chunks == 0 and type(data.output_text) == "string" then return data.output_text end
    return (#chunks > 0) and table.concat(chunks, "\n") or nil
end

local function fetchGeminiSuggestions(promptStr, topicId, targetTier)
    local apiKey = readGeminiKey()
    local reqFn  = getHttpReqFn()
    if apiKey == "" or type(reqFn) ~= "function" then
        return nil, "No Gemini key in KoYoX/ai_key.txt"
    end

    local tierNum = (targetTier == 0) and 5 or math.clamp(tonumber(targetTier) or 5, 1, 5)
    local tierDesc = {
        [5] = "ระดับตำนาน (Legend <0.5%): คำไทยจริงที่มีในคลังเกมแน่นอน แต่เป็นคำที่ 'คนมองข้าม / ไม่ค่อยนึกถึง' ห้ามตอบคำฮิต 30 อันดับแรกเด็ดขาด! เน้นสิ่งของ/ชื่อ/คำเฉพาะที่คนไทยรู้จักดีเมื่อได้ยิน แต่ไม่ใช่อันแรกที่ผุดในหัว",
        [4] = "ระดับแรร์ (Epic 0.5-1.5%): คำไทยจริงที่คนรู้จักดีแต่ไม่ค่อยนึกถึงเป็น 20 คำแรก ห้ามตอบคำยอดฮิต",
        [3] = "ระดับหายาก (Rare 1.5-4%): คำคุ้นเคยระดับกลางที่ผ่านคลังเกมชัวร์ ไม่ซ้ำคำอันดับ 1-10",
        [2] = "ระดับไม่ธรรมดา (4-10%): คำรู้จักทั่วไปที่ไม่ใช่คำอันดับ 1-5",
        [1] = "ระดับธรรมดา (คำยอดฮิตที่คนทั่วไปนึกถึงทันที)",
    }

    -- Build smart avoid-list:
    -- 1. ALL rejected words + ALL already-learned words for this topic
    -- 2. When targeting Legend (5) or Epic (4), AUTO-BAN all Common (Tier 1) & Uncommon (Tier 2) words from CURATED_BANK
    --    so Gemini can NEVER waste slots on obvious answers like ครีมกันแดด / แว่นกันแดด!
    local avoidList = {}
    local avoidSeen = {}
    local function addAvoid(w, includeInPrompt)
        if type(w) == "string" and w ~= "" and not avoidSeen[w] then
            avoidSeen[w] = true
            if includeInPrompt ~= false and #avoidList < 65 then
                table.insert(avoidList, w)
            end
        end
    end
    if topicId and type(REJECTED_WORDS[topicId]) == "table" then
        for w in pairs(REJECTED_WORDS[topicId]) do addAvoid(w, true) end
    end
    if topicId and type(LEARNED_BANK[topicId]) == "table" then
        for w in pairs(LEARNED_BANK[topicId]) do addAvoid(w, true) end
    end
    if tierNum >= 4 and topicId and type(CURATED_BANK[topicId]) == "table" then
        for _, badT in ipairs({ 1, 2 }) do
            local arr = CURATED_BANK[topicId][badT]
            if type(arr) == "table" then
                for _, w in ipairs(arr) do addAvoid(w, true) end
            end
        end
    end
    local avoidTxt = (#avoidList > 0) and ("\nคำต้องห้าม (ห้ามตอบซ้ำเด็ดขาด): " .. table.concat(avoidList, ", ")) or ""
    local rec = topicId and TOPIC_BY_ID[topicId]
    local poolNote = (rec and rec.total and rec.total > 0) and (" (คลังเกมนี้มี " .. tostring(rec.total) .. " คำ)") or ""

    -- Self-Adaptation: if recent guesses on this topic got 'missing', guide AI toward standard shorter in-dictionary Thai terms!
    local misses = (topicId and TOPIC_MISS_STREAK[topicId]) or 0
    local adaptNote = (misses >= 3)
        and "\n[ปรับโหมดแม่นยำ]: คำก่อนหน้าหลายคำไม่อยู่ในคลังเกม รอบนี้ใช้คำไทยมาตรฐานสั้นๆ ที่มีในคลังเกมชัวร์ แต่ยังเป็นคำที่คนมักมองข้าม"
        or ""

    local sysInst = "คุณคือเซียนเกม Rarest Thai Word (คำไทยหายาก) ใน Roblox งานของคุณคือคิดคำตอบภาษาไทยที่ 'มีอยู่จริงในพจนานุกรม/ชีวิตจริง' แต่ 'คนทั่วไปไม่ค่อยนึกถึง (<0.5%)'\nกฎเหล็ก:\n1) ก่อนตอบ ให้ตัดคำยอดฮิต 25 อันดับแรกที่คนนึกถึงทันทีทิ้งทั้งหมด!\n2) ห้ามแต่งคำประหลาดเอง ต้องเป็นคำไทยจริงที่คนไทยได้ยินแล้วร้องอ๋อว่ามีจริง\n3) ตอบเฉพาะคำสั้นๆ 6-8 คำ คั่นด้วยจุลภาค , เท่านั้น ห้ามใส่เลขลำดับ ห้ามใส่คำอธิบาย\nตัวอย่างของจริงที่ได้ระดับตำนาน (0%-0.1%):\n- ของในครัว: ❌ กระทะ, หม้อ, มีด -> ✅ กระปุกเกลือ (0%)\n- วันเกิด: ❌ เป่าเค้ก, ปาร์ตี้ -> ✅ ทำบุญ (0%)\n- อารมณ์: ❌ โกรธ, เศร้า, ดีใจ -> ✅ สังเวช (0%)\n- ปลา: ❌ ปลาทู, แซลมอน -> ✅ ปลาแขยง (0.1%)\n- ของไปทะเล: ❌ ครีมกันแดด, แว่นกันแดด, รองเท้าแตะ, ห่วงยาง -> ✅ น้ำส้มสายชู, ถุงกันน้ำ, แป้งเย็น, เกลือแร่"

    local userPrompt = string.format(
        "โจทย์%s: \"%s\"\nเป้าหมาย: %s%s%s\nตอบเฉพาะคำภาษาไทย 8 คำ (ห้ามคำยอดฮิต คั่นด้วย , เท่านั้น):",
        poolNote,
        tostring(promptStr),
        tierDesc[tierNum] or tierDesc[5],
        adaptNote,
        avoidTxt
    )

    for _, model in ipairs({ "gemini-3.5-flash-lite", "gemini-2.5-flash-lite" }) do
        local bodyTbl = {
            model = model,
            system_instruction = sysInst,
            input = userPrompt,
        }
        local okEnc, bodyJson = pcall(HttpService.JSONEncode, HttpService, bodyTbl)
        if okEnc then
            local okReq, resp = pcall(reqFn, {
                Url = "https://generativelanguage.googleapis.com/v1/interactions",
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json",
                    ["x-goog-api-key"] = apiKey,
                },
                Body = bodyJson,
            })
            if okReq and type(resp) == "table" and tonumber(resp.StatusCode) == 200 and type(resp.Body) == "string" then
                local okDec, dec = pcall(HttpService.JSONDecode, HttpService, resp.Body)
                local txt = okDec and extractInteractionText(dec) or nil
                if type(txt) == "string" and txt ~= "" then
                    local words = {}
                    local seen = {}
                    -- UTF-8 SAFE cleaning: NEVER put multi-byte UTF-8 chars inside Lua [...]!
                    for part in string.gmatch(txt:gsub("[\r\n]+", ","), "[^,]+") do
                        local clean = part
                            :gsub("^%s*%d+[%.)%-]%s*", "")
                            :gsub('"', "")
                            :gsub("'", "")
                            :gsub("\226\128\156", "")
                            :gsub("\226\128\157", "")
                            :gsub("^%s+", "")
                            :gsub("%s+$", "")
                        local charLen = utf8.len(clean)
                        if clean ~= "" and charLen and charLen >= 1 and charLen <= 30
                            and not string.find(clean, "\239\191\189", 1, true)
                            and not seen[clean] and not avoidSeen[clean] then
                            seen[clean] = true
                            table.insert(words, clean)
                        end
                    end
                    if #words > 0 then
                        return words, model
                    end
                end
            end
        end
    end
    return nil, "Gemini request failed (check KoYoX/ai_key.txt)"
end

-- ====================================================================
-- Build Merged Suggestion List (MAP Verified -> AI -> Curated Bank!)
-- Real server-verified tiers in LEARNED_BANK ALWAYS override curated guesses!
-- ====================================================================
local function getSuggestions(topicId, promptStr, targetTier)
    local out = {}
    local seen = {}
    local rej = (topicId and REJECTED_WORDS[topicId]) or {}
    local learnedForTopic = (topicId and type(LEARNED_BANK[topicId]) == "table") and LEARNED_BANK[topicId] or {}

    local function pushWord(word, tier, src, share, pts, isBest)
        local w = tostring(word or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if w == "" or seen[w] or rej[w] then return end
        -- If server ALREADY proved this word's real tier, NEVER mislabel it as a higher tier!
        if src ~= "MAP" and src ~= "BEST" and type(learnedForTopic[w]) == "table" and tonumber(learnedForTopic[w].tier) then
            local realT = tonumber(learnedForTopic[w].tier)
            if targetTier ~= 0 and realT ~= targetTier then
                return
            end
            tier  = realT
            src   = "MAP"
            share = learnedForTopic[w].share
            pts   = learnedForTopic[w].pts
        end
        seen[w] = true
        table.insert(out, { word = w, tier = tier, src = src, share = share, pts = pts, best = isBest == true })
    end

    -- 0. [BEST] ALWAYS pin our highest-tier / highest-score previously verified word(s) at Slot #1!
    local bestList = getBestVerifiedForTopic(topicId)
    if #bestList > 0 then
        local topTier = bestList[1].tier
        local pinned = 0
        for _, b in ipairs(bestList) do
            if pinned == 0 or (b.tier == topTier and pinned < 2) then
                pushWord(b.word, b.tier, "BEST", b.share, b.pts, true)
                pinned = pinned + 1
            else
                break
            end
        end
    end

    local tierOrder = {}
    if targetTier == 0 then
        tierOrder = { 5, 4, 3, 2, 1 }
    else
        local t = math.clamp(tonumber(targetTier) or 5, 1, 5)
        table.insert(tierOrder, t)
        if t < 5 then table.insert(tierOrder, t + 1) end
        if t > 1 then table.insert(tierOrder, t - 1) end
    end

    -- 1. [MAP] Server-Verified Learned Words matching exact targetTier NEXT!
    for idx, wantT in ipairs(tierOrder) do
        local bucket = {}
        for w, meta in pairs(learnedForTopic) do
            if type(meta) == "table" and tonumber(meta.tier) == wantT then
                table.insert(bucket, { w = w, pts = tonumber(meta.pts) or 0, share = tonumber(meta.share) or 99 })
            end
        end
        table.sort(bucket, function(a, b)
            if a.pts ~= b.pts then return a.pts > b.pts end
            return a.share < b.share
        end)
        for _, b in ipairs(bucket) do
            if targetTier == 0 or idx == 1 then
                pushWord(b.w, wantT, "MAP", b.share < 99 and b.share or nil, b.pts > 0 and b.pts or nil, false)
            end
        end
    end

    -- 2. [AI] Live Gemini 3.5 Flash Lite Suggestions for this exact Topic + Tier!
    local aiKey = tostring(topicId or normPrompt(promptStr)) .. "_" .. tostring(targetTier)
    if type(AI_CACHE[aiKey]) == "table" then
        local aiTier = (targetTier == 0) and 5 or targetTier
        for _, w in ipairs(AI_CACHE[aiKey]) do
            pushWord(w, aiTier, "AI", nil)
        end
    end

    -- 3. [BANK] 117-Topic Curated Everyday-Yet-Rare Thai Dictionary
    local bankEntry = topicId and CURATED_BANK[topicId]
    if type(bankEntry) == "table" then
        for idx, wantT in ipairs(tierOrder) do
            local arr = bankEntry[wantT]
            if type(arr) == "table" then
                for _, w in ipairs(arr) do
                    if idx == 1 or #out < 6 then
                        pushWord(w, wantT, "BANK", nil)
                    end
                end
            end
        end
    end

    return out
end

-- ====================================================================
-- Interaction Helpers: Copy / Human-Type into Answer Box / Direct Submit
-- ====================================================================
local function findAnswerTextBox()
    local pg = LP:FindFirstChild("PlayerGui")
    local mg = pg and pg:FindFirstChild("Match")
    if not mg then return nil end
    local root = mg:FindFirstChild("Root")
    local ans  = root and root:FindFirstChild("Answer")
    local bf   = ans and ans:FindFirstChild("BoxFrame")
    local box  = bf and bf:FindFirstChild("Box")
    if box and box:IsA("TextBox") then return box end
    for _, d in ipairs(mg:GetDescendants()) do
        if d:IsA("TextBox") then return d end
    end
    return nil
end

local isTypingNow = false
local function typeWordIntoBox(word)
    local box = findAnswerTextBox()
    if not box then return false, "Answer box not visible right now" end
    if isTypingNow then return false, "Already typing..." end
    isTypingNow = true
    task.spawn(function()
        pcall(function() box:CaptureFocus() end)
        pcall(function() box.Text = "" end)
        local cps = {}
        pcall(function()
            for _, cp in utf8.codes(word) do table.insert(cps, utf8.char(cp)) end
        end)
        local acc = ""
        local baseDelay = math.clamp((tonumber(CFG.HumanTypeSpeed) or 28) / 1000, 0.012, 0.15)
        for _, chStr in ipairs(cps) do
            acc = acc .. chStr
            pcall(function() box.Text = acc end)
            task.wait(baseDelay * RNG:NextNumber(0.55, 1.45))
        end
        isTypingNow = false
    end)
    return true, "Typing '" .. word .. "' into answer box!"
end

local function submitWordDirect(word, topicId)
    local res = invokeGameReq("submit", word)
    if type(res) ~= "table" then return false, "No server response (not in answer phase?)" end
    if res.ok then
        return true, "Locked answer: " .. tostring(res.answer or word)
    end
    if res.reason == "suggest" and res.suggest then
        return false, "Server suggests spelling: " .. tostring(res.suggest), tostring(res.suggest)
    end
    if res.reason == "missing" then
        markWordRejected(topicId, word)
        return false, "'" .. word .. "' not in server bank (saved to blacklist!)"
    end
    return false, "Server rejected (" .. tostring(res.reason or "unknown") .. ")"
end

-- ====================================================================
-- Create Kuromi Velvet Main Window
-- ====================================================================
local Alive = true
local Conns = {}
local function track(c) if c then table.insert(Conns, c) end; return c end

local Win = KoYoXUI.CreateWindow({
    GuiName   = "KoYoX_RarestThaiWord_UI",
    Title     = "RAREST WORD",
    Subtitle  = "VELVET EDITION",
    Version   = "v1.4.3",
    Badge     = "FAST AFK",
    BubbleTag = "WORD",
    Width     = 900,
    Height    = 590,
    Splash    = true,
})
if env then env.__KOYOX_RTW_SHUTDOWN = Win.Destroy end

local T = Win.Theme
local new, corner, stroke, mkLabel = KoYoXUI.New, KoYoXUI.Corner, KoYoXUI.Stroke, KoYoXUI.Label
local Bold, Medium = Enum.Font.GothamBold, Enum.Font.GothamMedium

local TabHelper = Win:AddTab("Word Helper", "Live Rare Thai Word Suggestions & Selectable Rarity Tier")
local TabBank   = Win:AddTab("Word Bank", "Browse 117 Map Topics & Auto-Harvested Verified Words")
local TabAuto   = Win:AddTab("Auto & Shield", "Anti-Prank Ink Shield, SnowFlakes & Auto Claim Rewards")
local TabThemes = Win:AddTab("Themes", "Kuromi Velvet appearance & UI controls")

Win:AddNavSection("sparkle", "Rarest Word", {
    { icon = "sparkle", label = "Word Helper",   tabIndex = 1, onClick = function() Win.SwitchTab(1) end },
    { icon = "layers",  label = "Word Bank",     tabIndex = 2, onClick = function() Win.SwitchTab(2) end },
    { icon = "shield",  label = "Auto & Shield", tabIndex = 3, onClick = function() Win.SwitchTab(3) end },
    { icon = "palette", label = "Themes",        tabIndex = 4, onClick = function() Win.SwitchTab(4) end },
})

Win.Tools.palette.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.Tools.gear.MouseButton1Click:Connect(function() Win.SwitchTab(4) end)
Win.BottomButtons.Cloud.MouseButton1Click:Connect(function()
    Win.Notify("Rarest Thai Word v1.4.0", "117 Map Topics + Word Bank Viewer + Fast Random AFK Ready!", T.Mint)
end)

-- Live Round & AFK Harvester State
local curTopicId  = nil
local curPrompt   = ""
local curCat      = ""
local curRoundTxt = "Waiting for round..."
local aiBusy      = false

local AFK = {
    seated        = false,
    seatedAt      = 0,
    inMatch       = false,
    roundToken    = 0,
    roundLocked   = false,
    lastAnswer    = "",
    status        = CFG.AFKHarvester and "Auto-AFK 1v1 Ready (Finding Bot Table...)" or "Idle (Toggle ON to start AFK Legend Harvesting)",
    sessHarvested  = 0,
    sessFromOthers = 0,
    sessLegends    = 0,
    sessEpics     = 0,
    sessRounds    = 0,
    sessMatches   = 0,
    lastJoinTry   = 0,
    lastFillTry   = 0,
    waitLoops     = 0,
}

local refreshAllSuggestions, triggerAIForCurrentTopic, updateAfkCard, refreshBankViewer -- forward decl

local function handleWordClick(item)
    if not item or not item.word then return end
    local w = item.word
    if CFG.ClickMode == "CLICK_SUBMIT" then
        task.spawn(function()
            local ok, msg, suggested = submitWordDirect(w, curTopicId)
            if suggested then
                Win.Notify("Spelling Tip", msg, T.Yellow)
                local sc = (env and env.setclipboard) or setclipboard
                if type(sc) == "function" then pcall(sc, suggested) end
            else
                Win.Notify("Submit", msg, ok and T.Mint or T.Rose)
            end
            if not ok then refreshAllSuggestions() end
        end)
    elseif CFG.ClickMode == "CLICK_TYPE" then
        local ok, msg = typeWordIntoBox(w)
        Win.Notify("Auto-Type", msg, ok and T.Mint or T.Yellow)
    else
        -- TYPE_GUIDE: Copy to clipboard & notify cleanly so player can read & type along!
        local sc = (env and env.setclipboard) or setclipboard
        if type(sc) == "function" then pcall(sc, w) end
        local ti = TIER_INFO[item.tier] or TIER_INFO[4]
        Win.Notify("Word Guide [" .. ti.thai .. "]", "Type: " .. w .. "  (Copied!)", ti.col)
    end
end

-- ====================================================================
-- FLOATING MINI SUGGESTION HUD (Draggable, Clean Above Answer Box!)
-- ====================================================================
local hudParent = (gethui and gethui()) or game:GetService("CoreGui")
local hudGui = Instance.new("ScreenGui")
hudGui.Name = "KoYoX_RTW_MiniHUD"
hudGui.ResetOnSpawn = false
hudGui.IgnoreGuiInset = true
hudGui.DisplayOrder = 120
hudGui.Enabled = CFG.ShowFloatingHUD
hudGui.Parent = hudParent

local miniFrame = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 74),
    Size = UDim2.fromOffset(540, 124),
    BackgroundColor3 = T.Glass,
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    Parent = hudGui,
}, { corner(14) })
local miniStroke = stroke(T.Accent, 1.5, 0.25)
miniStroke.Parent = miniFrame

local miniTopBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 30),
    BackgroundColor3 = T.Side,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
    Parent = miniFrame,
}, { corner(14) })

local miniTitleLbl = mkLabel(miniTopBar, "RAREST WORD  |  Waiting for round...", 11, T.Accent2, Bold, {
    Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -278, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
})

-- Quick Tier Switcher Pills + AI+ Button right on the Floating Mini HUD!
local miniTierRow = new("Frame", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -8, 0.5, 0),
    Size = UDim2.fromOffset(264, 22),
    BackgroundTransparency = 1,
    Parent = miniTopBar,
})
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = miniTierRow,
})

local miniTierBtns = {}
local MINI_TIER_SPECS = {
    { t = 5, lbl = "ตำนาน", col = TIER_INFO[5].col },
    { t = 4, lbl = "แรร์",   col = TIER_INFO[4].col },
    { t = 3, lbl = "หายาก", col = TIER_INFO[3].col },
    { t = 2, lbl = "ดี",     col = TIER_INFO[2].col },
    { t = 0, lbl = "ALL",    col = T.Accent2 },
}

local function syncMiniTierPills()
    for _, rec in ipairs(miniTierBtns) do
        local on = (CFG.TargetTier == rec.t)
        rec.btn.BackgroundColor3 = on and rec.col or T.Dark
        rec.btn.TextColor3 = on and Color3.fromRGB(16, 12, 24) or rec.col
    end
end

for idx, sp in ipairs(MINI_TIER_SPECS) do
    local b = new("TextButton", {
        LayoutOrder = idx, Size = UDim2.fromOffset(40, 20),
        Text = sp.lbl, Font = Bold, TextSize = 10,
        BackgroundColor3 = T.Dark, TextColor3 = sp.col,
        AutoButtonColor = false, BorderSizePixel = 0, Parent = miniTierRow,
    }, { corner(6) })
    table.insert(miniTierBtns, { t = sp.t, btn = b, col = sp.col })
    b.MouseButton1Click:Connect(function()
        CFG.TargetTier = sp.t
        saveConfig()
        syncMiniTierPills()
        refreshAllSuggestions()
        if CFG.UseGeminiAI and curPrompt ~= "" then
            triggerAIForCurrentTopic(false)
        end
    end)
end
-- 1-Click Fresh AI Button right on the Mini HUD!
local miniAiBtn = new("TextButton", {
    LayoutOrder = 9, Size = UDim2.fromOffset(36, 20),
    Text = "AI+", Font = Bold, TextSize = 10,
    BackgroundColor3 = T.Accent, TextColor3 = Color3.fromRGB(16, 12, 24),
    AutoButtonColor = false, BorderSizePixel = 0, Parent = miniTierRow,
}, { corner(6) })
miniAiBtn.MouseButton1Click:Connect(function()
    triggerAIForCurrentTopic(true)
end)
syncMiniTierPills()

local miniChipContainer = new("Frame", {
    Position = UDim2.fromOffset(10, 36),
    Size = UDim2.new(1, -20, 1, -44),
    BackgroundTransparency = 1,
    Parent = miniFrame,
})
new("UIGridLayout", {
    CellSize = UDim2.new(0.25, -5, 0, 36),
    CellPadding = UDim2.fromOffset(6, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = miniChipContainer,
})

-- Make Floating Mini HUD Draggable
do
    local dragging, dragStart, startPos = false, nil, nil
    miniTopBar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = inp.Position; startPos = miniFrame.Position
        end
    end)
    track(UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            miniFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

Win.OnThemeChanged(function()
    miniFrame.BackgroundColor3 = T.Glass
    miniTopBar.BackgroundColor3 = T.Side
    miniStroke.Color = T.Accent
    miniTitleLbl.TextColor3 = T.Accent2
end)

-- ====================================================================
-- TAB 1: LIVE RARE THAI WORD HELPER
-- ====================================================================
local roundHero = TabHelper:Custom(68, true)
local roundTitleLbl = mkLabel(roundHero, "Current Topic: Waiting for match round...", 13, T.Accent2, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd,
})
local roundSubLbl = mkLabel(roundHero, "Sit at any table to get instant Everyday-Yet-Rare Thai word suggestions!", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function() roundTitleLbl.TextColor3 = T.Accent2 end)

TabHelper:Section("LIVE SUGGESTED WORDS  (READ & TYPE OR CLICK)")
local mainChipGrid = TabHelper:Custom(132, true)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = mainChipGrid })
new("UIGridLayout", {
    CellSize = UDim2.new(1 / 3, -6, 0, 36),
    CellPadding = UDim2.fromOffset(8, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = mainChipGrid,
})

local function renderChipsInto(parent, items, maxCount, compact)
    for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end
    if #items == 0 then
        mkLabel(parent, "Sit at a table or pick a topic in Word Bank to preview words", 11, T.Dim, Medium, {
            Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
        })
        return
    end
    local limit = math.min(#items, maxCount)
    for i = 1, limit do
        local it = items[i]
        local ti = TIER_INFO[it.tier] or TIER_INFO[4]
        local isBest = (it.best == true) or (it.src == "BEST")
        local ptsTag = (tonumber(it.pts) and tonumber(it.pts) > 0) and (" " .. tostring(it.pts) .. "p") or ""
        local srcTag = isBest and ("★" .. ti.thai .. ptsTag) or ((it.src == "MAP") and ("★" .. ti.thai) or ((it.src == "AI") and "AI" or ti.thai))
        local labelTxt
        if compact then
            if isBest then
                labelTxt = "★ " .. it.word .. " [" .. ti.thai .. "]"
            elseif it.src == "MAP" then
                labelTxt = "★ " .. it.word
            elseif it.src == "AI" then
                labelTxt = "+ " .. it.word
            else
                labelTxt = it.word
            end
        else
            labelTxt = it.word .. "  [" .. srcTag .. "]"
        end
        local b = new("TextButton", {
            LayoutOrder = i,
            Text = labelTxt,
            Font = Bold,
            TextSize = compact and (isBest and 12 or 13) or 12,
            TextColor3 = isBest and ti.col or T.Text,
            BackgroundColor3 = T.Card,
            AutoButtonColor = false,
            BorderSizePixel = 0,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = parent,
        }, { corner(9), stroke(ti.col, isBest and 2.0 or 1.3, isBest and 0.05 or 0.25) })

        -- Small colored tier dot / bar on the left
        new("Frame", {
            Position = UDim2.fromOffset(4, 6), Size = UDim2.new(0, 4, 1, -12),
            BackgroundColor3 = ti.col, BorderSizePixel = 0, Parent = b,
        }, { corner(2) })

        b.MouseButton1Click:Connect(function()
            Win.Ripple(b)
            handleWordClick(it)
        end)
    end
end

refreshAllSuggestions = function()
    local items = getSuggestions(curTopicId, curPrompt, CFG.TargetTier)
    local ti = TIER_INFO[CFG.TargetTier]
    local tierTxt = ti and (ti.name .. " (" .. ti.thai .. ")") or "All Tiers"
    if curPrompt ~= "" then
        local bestList = getBestVerifiedForTopic(curTopicId)
        local bestInfo = bestList[1]
        local bestBanner = ""
        if bestInfo then
            local bti = TIER_INFO[bestInfo.tier] or TIER_INFO[3]
            local bp = (bestInfo.pts and bestInfo.pts > 0) and (" " .. tostring(bestInfo.pts) .. "p") or ""
            bestBanner = string.format("  |  BEST: ★ %s [%s%s]", bestInfo.word, bti.thai, bp)
        end
        roundTitleLbl.Text = string.format("%s  |  %s", curRoundTxt, curPrompt)
        roundSubLbl.Text   = string.format("Tier: %s  |  Found: %d%s", tierTxt, #items, bestBanner)
        local afkTag = CFG.AFKHarvester and string.format("[AFK +%d] ", AFK.sessHarvested) or ""
        if bestInfo then
            local bti = TIER_INFO[bestInfo.tier] or TIER_INFO[3]
            miniTitleLbl.Text = string.format("%s★ %s [%s] | %s", afkTag, bestInfo.word, bti.thai, curPrompt)
        else
            miniTitleLbl.Text = string.format("%s%s | %s", afkTag, curCat ~= "" and curCat or "Topic", curPrompt)
        end
    else
        roundTitleLbl.Text = "Current Topic: Ready (Waiting for Round)"
        local learnedCnt = countLearnedWords()
        roundSubLbl.Text   = string.format("Tier: %s  |  Topics Loaded: %d  |  Map-Verified Words: %d", tierTxt, #TOPIC_LIST, learnedCnt)
        miniTitleLbl.Text  = CFG.AFKHarvester and string.format("AFK 1v1 | %s", AFK.status) or "RAREST WORD  |  Waiting for round..."
    end
    renderChipsInto(mainChipGrid, items, 9, false)
    renderChipsInto(miniChipContainer, items, 8, true)
end

triggerAIForCurrentTopic = function(forceRefresh)
    if curPrompt == "" then
        Win.Notify("AI Helper", "Wait for a round topic (or preview a topic in Word Bank)!", T.Yellow)
        return
    end
    local aiKey = tostring(curTopicId or normPrompt(curPrompt)) .. "_" .. tostring(CFG.TargetTier)
    if not forceRefresh and type(AI_CACHE[aiKey]) == "table" and #AI_CACHE[aiKey] > 0 then
        refreshAllSuggestions()
        return
    end
    if aiBusy then return end
    aiBusy = true
    refreshAllSuggestions()
    task.spawn(function()
        local words, note = fetchGeminiSuggestions(curPrompt, curTopicId, CFG.TargetTier)
        aiBusy = false
        if words and #words > 0 then
            AI_CACHE[aiKey] = words
            refreshAllSuggestions()
            if forceRefresh then
                Win.Notify("Gemini AI", "Loaded " .. tostring(#words) .. " fresh words via " .. tostring(note), T.Mint)
            end
        elseif forceRefresh then
            Win.Notify("Gemini AI", tostring(note or "Could not fetch AI words"), T.Yellow)
        end
    end)
end

TabHelper:Section("RARITY TIER & TYPING PREFERENCES")
TabHelper:Dropdown("Target Rarity Tier (Everyday Words)", {
    { value = "5", label = "Legend (ตำนาน 120 pts)  - Ultra Rare Yet Recognizable" },
    { value = "4", label = "Epic   (แรร์   80 pts)  - Recommended Sweet Spot!" },
    { value = "3", label = "Rare   (หายาก  50 pts)  - Safe Dictionary Words" },
    { value = "2", label = "Good   (ไม่ธรรมดา 30 pts) - Casual Non-Obvious" },
    { value = "1", label = "Common (ธรรมดา 10 pts)  - Familiar Everyday Words" },
    { value = "0", label = "All Tiers (Show Legend -> Common Sorted)" },
}, tostring(CFG.TargetTier), function(v)
    CFG.TargetTier = tonumber(v) or 4
    saveConfig()
    syncMiniTierPills()
    refreshAllSuggestions()
end)

TabHelper:Dropdown("Chip Click Behavior", {
    { value = "TYPE_GUIDE",   label = "Guide + Copy Only   (Read & Type Yourself - 100% Legit)" },
    { value = "CLICK_TYPE",   label = "Human Auto-Type     (Types Into Box Smoothly, You Hit Enter)" },
    { value = "CLICK_SUBMIT", label = "Direct 1-Click Send (Submits Straight To Server)" },
}, CFG.ClickMode, function(v)
    CFG.ClickMode = tostring(v)
    saveConfig()
end)

TabHelper:Toggle("Show Floating Mini Suggestion Bar (Above Game)", CFG.ShowFloatingHUD, function(v)
    CFG.ShowFloatingHUD = v
    hudGui.Enabled = v and not Win.IsStealthHidden()
    saveConfig()
end)

TabHelper:Toggle("Live Gemini AI Rare Word Booster (Uses KoYoX AI Key)", CFG.UseGeminiAI, function(v)
    CFG.UseGeminiAI = v
    saveConfig()
end)

TabHelper:Toggle("Auto-Harvest Verified Map Words From Every Reveal", CFG.AutoHarvest, function(v)
    CFG.AutoHarvest = v
    saveConfig()
end)

TabHelper:Slider("Human Auto-Type Speed", 15, 120, CFG.HumanTypeSpeed, " ms/char", function(v)
    CFG.HumanTypeSpeed = v
    saveConfig()
end)

TabHelper:Button("Ask Gemini AI For Fresh Everyday Rare Words Now", "sparkle", function()
    triggerAIForCurrentTopic(true)
end, T.Accent)

-- ====================================================================
-- TAB 2: 117-TOPIC MAP WORD BANK & VERIFIED WORDS VIEWER
-- ====================================================================
local bankHero = TabBank:Custom(60, true)
local bankTitleLbl = mkLabel(bankHero, "Map Topics: 0  |  Map-Verified Words: 0  |  Curated Bank: 0", 13, T.Mint, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local _bankSubLbl = mkLabel(bankHero, "Pick any topic below to browse all saved server-verified words by tier (independent of AFK)!", 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})

local bankViewTopicId = "fruit"
local bankViewTier    = 0 -- 0=ALL, 5..1

local function countVerifiedForTopic(tid)
    local map = tid and LEARNED_BANK[tid]
    if type(map) ~= "table" then return 0, 0, 0, 0, 0, 0 end
    local tot, t5, t4, t3, t2, t1 = 0, 0, 0, 0, 0, 0
    for _, meta in pairs(map) do
        local tier = type(meta) == "table" and tonumber(meta.tier) or 0
        if tier >= 1 and tier <= 5 then
            tot = tot + 1
            if tier == 5 then t5 = t5 + 1
            elseif tier == 4 then t4 = t4 + 1
            elseif tier == 3 then t3 = t3 + 1
            elseif tier == 2 then t2 = t2 + 1
            else t1 = t1 + 1 end
        end
    end
    return tot, t5, t4, t3, t2, t1
end

local function updateBankStats()
    local tot, leg, epi = countLearnedWords()
    bankTitleLbl.Text = string.format(
        "Topics: %d  |  Verified: %d (Legend: %d | Epic: %d)  |  Curated: %d",
        #TOPIC_LIST, tot, leg, epi, countCuratedWords()
    )
end

TabBank:Section("BROWSE SAVED WORDS BY TOPIC (117 OFFICIAL TOPICS)")
local previewTopicDrop
local function buildTopicDropdownOpts()
    local opts = {}
    for i, rec in ipairs(TOPIC_LIST) do
        local vCnt = countVerifiedForTopic(rec.id)
        local badge = vCnt > 0 and string.format("  [★%d]", vCnt) or ""
        table.insert(opts, {
            value = rec.id,
            label = string.format("%d. [%s] %s%s", i, rec.cat, rec.prompt, badge),
        })
    end
    if #opts == 0 then
        table.insert(opts, { value = "fruit", label = "1. [ของกิน] บอกชื่อผลไม้มา 1 อย่าง" })
    end
    return opts
end

previewTopicDrop = TabBank:Dropdown("Select Topic to View Words", buildTopicDropdownOpts(), "fruit", function(v)
    bankViewTopicId = tostring(v)
    if refreshBankViewer then refreshBankViewer() end
end)

-- Tier Filter Bar + Dedicated Scrollable Verified Words List (never overwritten by AFK rounds!)
local bankViewerPanel = TabBank:Custom(276, true)
local bankViewHeader = mkLabel(bankViewerPanel, "Select a topic above to view all saved verified words", 12, T.Accent2, Bold, {
    Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
})
local bankViewSub = mkLabel(bankViewerPanel, "★ Server-verified words sorted rarest first • Click any word to copy / use", 10, T.Sub, Medium, {
    Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 15), TextTruncate = Enum.TextTruncate.AtEnd,
})

local bankFilterRow = new("Frame", {
    Position = UDim2.fromOffset(10, 45),
    Size = UDim2.new(1, -20, 0, 24),
    BackgroundTransparency = 1,
    Parent = bankViewerPanel,
})
new("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = bankFilterRow,
})

local bankFilterBtns = {}
local BANK_FILTER_SPECS = {
    { t = 0, lbl = "ALL",        col = T.Accent2 },
    { t = 5, lbl = "ตำนาน",     col = TIER_INFO[5].col },
    { t = 4, lbl = "แรร์",       col = TIER_INFO[4].col },
    { t = 3, lbl = "หายาก",     col = TIER_INFO[3].col },
    { t = 2, lbl = "ไม่ธรรมดา", col = TIER_INFO[2].col },
    { t = 1, lbl = "ธรรมดา",    col = TIER_INFO[1].col },
}

local function syncBankFilterPills()
    for _, p in ipairs(bankFilterBtns) do
        local on = (bankViewTier == p.t)
        p.btn.BackgroundColor3 = on and p.col or T.Dark
        p.btn.BackgroundTransparency = on and 0.1 or 0.25
        p.btn.TextColor3 = on and Color3.fromRGB(16, 12, 24) or p.col
    end
end

for idx, sp in ipairs(BANK_FILTER_SPECS) do
    local b = new("TextButton", {
        Size = UDim2.fromOffset(sp.t == 2 and 72 or 58, 22),
        LayoutOrder = idx,
        BackgroundColor3 = T.Dark,
        BackgroundTransparency = 0.25,
        Text = sp.lbl,
        TextColor3 = sp.col,
        Font = Bold,
        TextSize = 10,
        AutoButtonColor = false,
        Parent = bankFilterRow,
    }, { corner(6) })
    b.MouseButton1Click:Connect(function()
        bankViewTier = sp.t
        syncBankFilterPills()
        if refreshBankViewer then refreshBankViewer() end
    end)
    table.insert(bankFilterBtns, { t = sp.t, col = sp.col, btn = b })
end
syncBankFilterPills()

local bankScroll = new("ScrollingFrame", {
    Position = UDim2.fromOffset(10, 74),
    Size = UDim2.new(1, -20, 1, -84),
    BackgroundColor3 = T.Side,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    ScrollBarImageColor3 = T.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    Parent = bankViewerPanel,
}, { corner(10) })
new("UIPadding", {
    PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    Parent = bankScroll,
})
new("UIGridLayout", {
    CellSize = UDim2.new(0.5, -5, 0, 30),
    CellPadding = UDim2.fromOffset(6, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = bankScroll,
})

refreshBankViewer = function()
    for _, c in ipairs(bankScroll:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
    end

    local rec = TOPIC_BY_ID[bankViewTopicId]
    local topicTitle = rec and string.format("[%s] %s", rec.cat, rec.prompt) or tostring(bankViewTopicId)
    local tot, t5, t4, t3, t2, t1 = countVerifiedForTopic(bankViewTopicId)
    bankViewHeader.Text = topicTitle
    bankViewSub.Text = string.format(
        "★ %d ยืนยันแล้ว  |  ตำนาน %d • แรร์ %d • หายาก %d • ดี %d • ธรรมดา %d",
        tot, t5, t4, t3, t2, t1
    )

    -- Collect server-verified words for this topic
    local rows = {}
    local seen = {}
    local map = LEARNED_BANK[bankViewTopicId]
    if type(map) == "table" then
        for w, meta in pairs(map) do
            if type(meta) == "table" and tonumber(meta.tier) then
                local tier = tonumber(meta.tier)
                if bankViewTier == 0 or tier == bankViewTier then
                    seen[w] = true
                    table.insert(rows, {
                        word = w, tier = tier, share = tonumber(meta.share), src = "MAP",
                    })
                end
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.tier ~= b.tier then return a.tier > b.tier end
        local sa, sb = a.share or 99, b.share or 99
        if sa ~= sb then return sa < sb end
        return a.word < b.word
    end)

    -- Also append curated words from wordbank.lua below verified words (labeled without ★)
    local curatedEntry = CURATED_BANK[bankViewTopicId]
    if type(curatedEntry) == "table" then
        local tiersToShow = (bankViewTier == 0) and { 5, 4, 3, 2, 1 } or { bankViewTier }
        for _, wt in ipairs(tiersToShow) do
            local arr = curatedEntry[wt]
            if type(arr) == "table" then
                for _, w in ipairs(arr) do
                    if not seen[w] then
                        seen[w] = true
                        table.insert(rows, { word = w, tier = wt, share = nil, src = "BANK" })
                    end
                end
            end
        end
    end

    if #rows == 0 then
        local empty = mkLabel(bankScroll, "ยังไม่มีคำในหมวด/ระดับนี้", 11, T.Sub, Medium, {
            Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center,
        })
        empty.LayoutOrder = 1
        return
    end

    for idx, it in ipairs(rows) do
        local ti = TIER_INFO[it.tier] or TIER_INFO[3]
        local isMap = (it.src == "MAP")
        local shareTxt = (isMap and it.share) and string.format(" %.1f%%", it.share) or ""
        local prefix = isMap and "★ " or ""
        local tagTxt = string.format("%s%s  [%s%s]", prefix, it.word, ti.thai, shareTxt)

        local b = new("TextButton", {
            LayoutOrder = idx,
            BackgroundColor3 = isMap and T.Card or T.Dark,
            BackgroundTransparency = isMap and 0.08 or 0.35,
            Text = tagTxt,
            TextColor3 = isMap and T.Text or T.Sub,
            Font = isMap and Bold or Medium,
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            Parent = bankScroll,
        }, {
            corner(7),
            stroke(ti.col, isMap and 1.2 or 0.8, isMap and 0.35 or 0.72),
            new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }),
        })
        new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -6, 0.5, 0),
            Size = UDim2.fromOffset(3, 18),
            BackgroundColor3 = ti.col,
            BorderSizePixel = 0,
            Parent = b,
        }, { corner(2) })
        b.MouseButton1Click:Connect(function()
            Win.Ripple(b)
            handleWordClick(it)
        end)
    end
end

TabBank:Button("Jump Viewer to Current Round Topic", "sparkle", function()
    if curTopicId and TOPIC_BY_ID[curTopicId] then
        bankViewTopicId = curTopicId
        refreshBankViewer()
        Win.Notify("Word Bank Viewer", "Showing saved words for: " .. tostring(TOPIC_BY_ID[curTopicId].prompt), T.Mint)
    else
        Win.Notify("Word Bank Viewer", "Wait for an active round topic first!", T.Yellow)
    end
end, T.Accent2)

TabBank:Button("Preview Selected Topic in Floating Mini HUD", "layers", function()
    local rec = TOPIC_BY_ID[bankViewTopicId]
    if rec then
        curTopicId  = rec.id
        curPrompt   = rec.prompt
        curCat      = rec.cat
        curRoundTxt = "Preview"
        refreshAllSuggestions()
        Win.Notify("Topic Preview", "Loaded words into Mini HUD: " .. rec.prompt, T.Mint)
    end
end)

TabBank:Button("Sync Official Book & Map Words From Server", "pulse", function()
    task.spawn(function()
        local tCnt, wCnt = syncBookCatalog()
        previewTopicDrop.Refresh(buildTopicDropdownOpts())
        updateBankStats()
        refreshBankViewer()
        refreshAllSuggestions()
        Win.Notify("Book Synced", string.format("Synced %d topics & %d verified words!", tCnt, wCnt), T.Mint)
    end)
end, T.Accent)

TabBank:Button("Clear Rejected Blacklist (Saved File)", "alert", function()
    table.clear(REJECTED_WORDS)
    table.clear(TOPIC_MISS_STREAK)
    saveRejectedBank()
    refreshAllSuggestions()
    Win.Notify("Blacklist Cleared", "Cleared saved rejected words list", T.Sub)
end)

-- ====================================================================
-- TAB 3: AFK LEGEND HARVESTER, ANTI-PRANK SHIELD, SNOWFLAKES & REWARDS
-- ====================================================================
local afkHero = TabAuto:Custom(66, true)
local afkHeroTitle = mkLabel(afkHero, "AFK Harvester: OFF  |  Session: +0 Words (0 Legend | 0 Epic)", 12, T.Yellow, Bold, {
    Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
local afkHeroSub = mkLabel(afkHero, AFK.status, 11, T.Sub, Medium, {
    Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd,
})
Win.OnThemeChanged(function() afkHeroTitle.TextColor3 = T.Yellow end)

updateAfkCard = function()
    local tot, leg, epi = countLearnedWords()
    afkHeroTitle.Text = string.format(
        "AFK: %s  |  +%d Words (+%d Legend | +%d Epic)  |  Total Legend: %d",
        CFG.AFKHarvester and "RUNNING" or "OFF",
        AFK.sessHarvested, AFK.sessLegends, AFK.sessEpics, leg
    )
    afkHeroSub.Text = string.format("Status: %s  |  Rounds: %d  |  Bank: %d (%d Epic)", AFK.status, AFK.sessRounds, tot, epi)
end

-- Build Smart AFK Candidate Queue (Untested Legend/AI words FIRST -> Fallback to Verified Best!)
local function buildAfkCandidates(topicId, promptStr)
    local learned = (topicId and type(LEARNED_BANK[topicId]) == "table") and LEARNED_BANK[topicId] or {}
    local rej = (topicId and REJECTED_WORDS[topicId]) or {}
    local out, seen = {}, {}
    local function push(w)
        local clean = tostring(w or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if clean == "" or seen[clean] or rej[clean] then return end
        seen[clean] = true
        table.insert(out, clean)
    end

    -- Count how many verified Legend (tier 5) words we already own for this topic
    local verifiedLegends, verifiedEpics, verifiedOther = {}, {}, {}
    for w, meta in pairs(learned) do
        if type(meta) == "table" and tonumber(meta.tier) then
            local t = tonumber(meta.tier)
            if t == 5 then table.insert(verifiedLegends, w)
            elseif t == 4 then table.insert(verifiedEpics, w)
            else table.insert(verifiedOther, w) end
        end
    end

    local aiKey5 = tostring(topicId or normPrompt(promptStr)) .. "_5"
    local aiKey4 = tostring(topicId or normPrompt(promptStr)) .. "_4"
    local bankEntry = topicId and CURATED_BANK[topicId]

    if CFG.AFKStrategy == "MAX_COINS_LEGEND" or #verifiedLegends >= 3 then
        -- Already stocked with 3+ verified Legends (or Max Coins mode): play verified Legends/Epics first!
        for _, w in ipairs(verifiedLegends) do push(w) end
        for _, w in ipairs(verifiedEpics) do push(w) end
    end

    -- Probe UNTESTED words (not yet in LEARNED_BANK) to discover brand-new server-verified Legend/Epic words!
    for _, aiList in ipairs({ AI_CACHE[aiKey5], AI_CACHE[aiKey4] }) do
        if type(aiList) == "table" then
            for _, w in ipairs(aiList) do
                if not learned[w] then push(w) end
            end
        end
    end
    if type(bankEntry) == "table" then
        for _, t in ipairs({ 5, 4, 3, 2, 1 }) do
            if type(bankEntry[t]) == "table" then
                for _, w in ipairs(bankEntry[t]) do
                    if not learned[w] then push(w) end
                end
            end
        end
    end

    -- Final fallback: any verified word we already know so we never time out with 0 points!
    for _, w in ipairs(verifiedLegends) do push(w) end
    for _, w in ipairs(verifiedEpics) do push(w) end
    for _, w in ipairs(verifiedOther) do push(w) end
    return out
end

local function runAfkRoundSolver(token, topicId, promptStr, startsAt)
    task.spawn(function()
        if not Alive or not CFG.AFKHarvester or AFK.roundToken ~= token then return end
        AFK.roundLocked = false
        AFK.status = "Waiting for answer phase..."
        updateAfkCard()

        -- Self-Adapting AI Refill: count how many untested AI words remain; if < 2, fetch 6 brand-new untested words from Gemini 3.5!
        local aiKey = tostring(topicId or normPrompt(promptStr)) .. "_5"
        local learnedNow = (topicId and type(LEARNED_BANK[topicId]) == "table") and LEARNED_BANK[topicId] or {}
        local rejNow = (topicId and type(REJECTED_WORDS[topicId]) == "table") and REJECTED_WORDS[topicId] or {}
        local freshAiLeft = 0
        if type(AI_CACHE[aiKey]) == "table" then
            for _, w in ipairs(AI_CACHE[aiKey]) do
                if not learnedNow[w] and not rejNow[w] then freshAiLeft = freshAiLeft + 1 end
            end
        end
        if CFG.UseGeminiAI and freshAiLeft < 2 then
            task.spawn(function()
                local wantT = ((topicId and (TOPIC_MISS_STREAK[topicId] or 0) >= 3) and 4) or 5
                local words = fetchGeminiSuggestions(promptStr, topicId, wantT)
                if words and #words > 0 then
                    AI_CACHE[aiKey] = words
                    refreshAllSuggestions()
                end
            end)
        end

        -- Fast poll (50ms) until Answer Box opens or startsAt arrives, then add non-uniform random jitter!
        local waitDeadline = os.clock() + 4.0
        local readyAt = os.clock() + 2.35
        if tonumber(startsAt) and tonumber(startsAt) > 0 then
            local delta = tonumber(startsAt) - WS:GetServerTimeNow()
            if delta > 0 and delta < 6 then
                readyAt = os.clock() + delta + 0.04
            elseif delta <= 0 then
                readyAt = os.clock()
            end
        end
        while Alive and CFG.AFKHarvester and AFK.roundToken == token and os.clock() < waitDeadline do
            local box = findAnswerTextBox()
            if (box and box.TextEditable) or os.clock() >= readyAt then
                break
            end
            task.wait(0.05)
        end
        if not Alive or not CFG.AFKHarvester or AFK.roundToken ~= token or AFK.roundLocked then return end

        local phaseStart = os.clock()
        local loMs = math.clamp(tonumber(CFG.FastAnswerMinMs) or 150, 50, 2500)
        local hiMs = math.clamp(tonumber(CFG.FastAnswerMaxMs) or 750, 50, 3000)
        if loMs > hiMs then loMs, hiMs = hiMs, loMs end
        local reactDelay = RNG:NextNumber(loMs / 1000, hiMs / 1000)
        task.wait(reactDelay)
        if not Alive or not CFG.AFKHarvester or AFK.roundToken ~= token or AFK.roundLocked then return end

        local cands = buildAfkCandidates(topicId, promptStr)
        if #cands == 0 then
            AFK.status = "No candidates for topic; waiting for Bot reveals..."
            updateAfkCard()
            return
        end

        local tried = 0
        local maxTries = math.min(#cands, 10)
        for i = 1, maxTries do
            if not Alive or not CFG.AFKHarvester or AFK.roundToken ~= token or AFK.roundLocked then break end
            local word = cands[i]
            tried = tried + 1
            AFK.status = string.format("Fast Probe [%d/%d]: %s", tried, maxTries, word)
            updateAfkCard()

            local res = invokeGameReq("submit", word)
            if type(res) == "table" then
                if res.ok then
                    AFK.roundLocked = true
                    AFK.lastAnswer = tostring(res.answer or word)
                    AFK.sessRounds = AFK.sessRounds + 1
                    if topicId then TOPIC_MISS_STREAK[topicId] = 0 end
                    AFK.status = string.format("Locked (%.2fs): %s", os.clock() - phaseStart, AFK.lastAnswer)
                    updateAfkCard()
                    return
                elseif res.reason == "suggest" and type(res.suggest) == "string" and res.suggest ~= "" then
                    -- Server handed us an exact valid spelling! Lock it with slight random delay!
                    task.wait(RNG:NextNumber(0.35, 0.46))
                    if not Alive or not CFG.AFKHarvester or AFK.roundToken ~= token or AFK.roundLocked then return end
                    local res2 = invokeGameReq("submit", res.suggest)
                    if type(res2) == "table" and res2.ok then
                        AFK.roundLocked = true
                        AFK.lastAnswer = tostring(res2.answer or res.suggest)
                        AFK.sessRounds = AFK.sessRounds + 1
                        if topicId then TOPIC_MISS_STREAK[topicId] = 0 end
                        AFK.status = string.format("Locked (%.2fs): %s", os.clock() - phaseStart, AFK.lastAnswer)
                        updateAfkCard()
                        return
                    end
                elseif res.reason == "missing" then
                    markWordRejected(topicId, word)
                elseif res.reason == "locked" then
                    AFK.roundLocked = true
                    return
                elseif res.reason == "phase" or res.reason == "fog" then
                    task.wait(RNG:NextNumber(0.45, 0.72))
                end
            end
            task.wait(RNG:NextNumber(0.36, 0.50)) -- Fast & varied retry within SubmitsPerSecond = 3!
        end
    end)
end

local function collectAllSnowFlakes()
    if not GameConfig or type(GameConfig.snowSpots) ~= "function" then
        return 0, "Snow config unavailable"
    end
    local phase = (type(GameConfig.snowPhase) == "function") and GameConfig.snowPhase() or "collect"
    if phase ~= "collect" then
        return 0, "Snow event phase is '" .. tostring(phase) .. "'"
    end
    local day = (type(GameConfig.snowDay) == "function") and GameConfig.snowDay() or 1
    local spots = GameConfig.snowSpots(LP.UserId, day) or {}
    local picked = 0
    for _, spotId in ipairs(spots) do
        local res = invokeGameReq("snowPick", spotId)
        if type(res) == "table" and res.ok then
            picked = picked + 1
        end
        task.wait(0.15)
    end
    return picked, picked > 0 and ("Collected " .. tostring(picked) .. " SnowFlakes!") or "All daily SnowFlakes already collected!"
end

local function claimAllMapRewards()
    local claimed = 0
    for _, act in ipairs({ "claimGift", "claimDaily", "claimBook", "claimFavorite", "claimRankReward", "claimQuestBonus" }) do
        local res = invokeGameReq(act)
        if type(res) == "table" and res.ok then claimed = claimed + 1 end
        task.wait(0.08)
    end
    -- Claim individual quests & weekly star tiers
    local qRes = invokeGameReq("quests")
    if type(qRes) == "table" then
        local qList = qRes.list or qRes.quests or qRes.daily
        if type(qList) == "table" then
            for idx, q in ipairs(qList) do
                if type(q) == "table" and not q.claimed and (tonumber(q.prog or q.p or 0) >= tonumber(q.goal or q.g or 1)) then
                    local cr = invokeGameReq("claimQuest", q.id or idx)
                    if type(cr) == "table" and cr.ok then claimed = claimed + 1 end
                    task.wait(0.08)
                end
            end
        end
        for wIdx = 1, 5 do
            local wr = invokeGameReq("claimWeek", wIdx)
            if type(wr) == "table" and wr.ok then claimed = claimed + 1 end
            task.wait(0.06)
        end
    end
    return claimed
end

local function isTableInProgress(tbl)
    local tp = tbl and tbl:FindFirstChild("TagPart")
    local tag = tp and tp:FindFirstChild("Tag")
    local fr = tag and tag:FindFirstChild("Frame")
    local st = fr and fr:FindFirstChild("State")
    if st and st:IsA("TextLabel") then
        local txt = tostring(st.Text or "")
        if string.find(txt, "กำลังเล่น", 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function sitAtTable(modeArg)
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local tables = WS:FindFirstChild("Tables")
    if not hrp or not tables then return false, "Tables not found" end

    local mode = (modeArg == true and "bot") or (modeArg == false and "any") or tostring(modeArg or "any")
    local bestSeat, bestScore = nil, -math.huge

    for _, tbl in ipairs(tables:GetChildren()) do
        if not isTableInProgress(tbl) then
            local modeAttr = tostring(tbl:GetAttribute("Mode") or tbl:GetAttribute("Kind") or ""):lower()
            local seatCap  = tonumber(tbl:GetAttribute("SeatCount")) or 0
            local isBot    = (modeAttr == "bot") or (string.find(string.lower(tbl.Name), "bot", 1, true) ~= nil)
            local isParty  = (modeAttr == "party") or (seatCap >= 3)

            local otherHumans = 0
            local totalOcc = 0
            local openSeats = {}
            for _, d in ipairs(tbl:GetDescendants()) do
                if d:IsA("Seat") or d:IsA("VehicleSeat") then
                    if d.Occupant == nil then
                        table.insert(openSeats, d)
                    else
                        totalOcc = totalOcc + 1
                        local occChar = d.Occupant.Parent
                        local occPlr = occChar and Players:GetPlayerFromCharacter(occChar)
                        if occPlr and occPlr ~= LP then
                            otherHumans = otherHumans + 1
                        end
                    end
                end
            end

            if #openSeats > 0 then
                local seat = openSeats[1]
                local dist = (seat.Position - hrp.Position).Magnitude
                local score = nil

                if mode == "bot" then
                    if isBot and otherHumans == 0 then
                        score = 10000 - dist
                    end
                elseif mode == "party_fill" then
                    -- Prefer LARGEST open Party table (P6 -> P5 -> Q4 -> R3) so FillBots harvests 5-6 words/round!
                    if isParty and not isBot then
                        local emptyBonus = (totalOcc == 0) and 200 or (otherHumans * 150)
                        score = (seatCap * 1000) + emptyBonus - (dist * 0.1)
                    end
                elseif mode == "public_crowd" then
                    -- Prefer tables with REAL human players already waiting (most humans + largest table first!)
                    if (not isBot) and otherHumans >= 1 then
                        score = (otherHumans * 2000) + (seatCap * 400) - (dist * 0.1)
                    end
                else
                    score = 10000 - dist
                end

                if score and score > bestScore then
                    bestScore = score
                    bestSeat = seat
                end
            end
        end
    end

    if bestSeat then
        hrp.CFrame = bestSeat.CFrame + Vector3.new(0, 2.5, 0)
        return true, "Warped to seat (" .. bestSeat.Parent.Name .. ")!"
    end
    if mode == "public_crowd" then
        -- Fallback to largest Party table + FillBots so we never sit idle!
        return sitAtTable("party_fill")
    end
    return false, (mode == "bot") and "All Bot 1v1 tables busy right now" or "No open table seat found"
end

TabAuto:Section("AFK BOT-TABLE LEGEND HARVESTER  (AUTO-SAVED 1V1 LOOP)")
TabAuto:Toggle("Enable AFK Legend Harvester (Remembered + Auto 1v1 Bot Loop)", CFG.AFKHarvester, function(v)
    CFG.AFKHarvester = v
    saveConfig()
    if v then
        CFG.AutoHarvest  = true
        CFG.AntiPrankInk = true
        CFG.AntiAFK      = true
        AFK.status = "Auto-AFK 1v1 Active (Joining/Waiting Bot Table...)"
        updateAfkCard()
        Win.Notify("AFK Harvester ON", "Saved ON! Looping 1v1 Bot tables & self-adapting word harvest!", T.Mint)
    else
        AFK.status = "Stopped by user (Saved OFF)"
        if CFG.AFKDisable3D then
            CFG.AFKDisable3D = false
            pcall(function() RunService:Set3dRenderingEnabled(true) end)
        end
        updateAfkCard()
        Win.Notify("AFK Harvester OFF", "Stopped & saved AFK Harvester OFF", T.Sub)
    end
end)

TabAuto:Dropdown("AFK Answer Strategy", {
    { value = "HARVEST_UNTESTED", label = "Discover New Legends  (Probe Untested Words Until 3+ Legends)" },
    { value = "MAX_COINS_LEGEND", label = "Max Coins & Wins      (Play Best Verified Legend/Epic First)" },
}, CFG.AFKStrategy, function(v)
    CFG.AFKStrategy = tostring(v)
    saveConfig()
end)

TabAuto:Dropdown("AFK Table Mode", {
    { value = "bot",          label = "Solo Bot 1v1 (B1-B6)         - Private (2 words/round)" },
    { value = "party_fill",   label = "Turbo 6P Party + FillBots    - 3x Faster (5-6 words/round!)" },
    { value = "public_crowd", label = "Busy Human Tables (3P-6P)    - Harvest Real Players' Words!" },
}, CFG.AFKTableMode, function(v)
    CFG.AFKTableMode = tostring(v)
    saveConfig()
end)

TabAuto:Slider("Fast Answer Min Delay (Random)", 50, 1500, CFG.FastAnswerMinMs, " ms", function(v)
    CFG.FastAnswerMinMs = v
    saveConfig()
end)

TabAuto:Slider("Fast Answer Max Delay (Random)", 150, 3000, CFG.FastAnswerMaxMs, " ms", function(v)
    CFG.FastAnswerMaxMs = v
    saveConfig()
end)

TabAuto:Toggle("Ultra-Low CPU Black Screen (Disable 3D While AFK)", false, function(v)
    CFG.AFKDisable3D = v
    pcall(function() RunService:Set3dRenderingEnabled(not v) end)
    Win.Notify("3D Rendering", v and "Disabled 3D for ultra-low AFK CPU!" or "Restored 3D rendering", T.Mint)
end)

TabAuto:Section("ANTI-PRANK & ANTI-TROLL SHIELD")
TabAuto:Toggle("Anti-Prank Shield (Block Ink Splat & Screen Fog)", CFG.AntiPrankInk, function(v)
    CFG.AntiPrankInk = v
    saveConfig()
end)
TabAuto:Toggle("Anti-Troll Visual Shield (Clear Egg/Chicken/Rain FX)", CFG.AntiTrollFX, function(v)
    CFG.AntiTrollFX = v
    saveConfig()
end)

TabAuto:Section("SNOWFLAKES & REWARDS COLLECTOR")
TabAuto:Button("Collect All Daily SnowFlakes Now", "sparkle", function()
    task.spawn(function()
        local n, msg = collectAllSnowFlakes()
        Win.Notify("SnowFlakes", msg, n > 0 and T.Mint or T.Sub)
    end)
end, T.Accent)

TabAuto:Button("Claim All Rewards Now (Daily / Gifts / Quests / Book / Rank)", "star", function()
    task.spawn(function()
        local n = claimAllMapRewards()
        Win.Notify("Auto Claim", n > 0 and ("Claimed " .. tostring(n) .. " rewards!") or "No pending rewards right now", n > 0 and T.Mint or T.Sub)
    end)
end, T.Accent2)

TabAuto:Toggle("Auto Claim Gifts & Rewards Loop (Every 30s)", CFG.AutoClaimRewards, function(v)
    CFG.AutoClaimRewards = v
    saveConfig()
end)

TabAuto:Toggle("Auto Collect Daily SnowFlakes Loop", CFG.AutoSnowFlakes, function(v)
    CFG.AutoSnowFlakes = v
    saveConfig()
end)

TabAuto:Section("QUICK TABLE & PERFORMANCE")
TabAuto:Button("Warp to Open Bot Table (Solo Fast Play)", "pin", function()
    local ok, msg = sitAtTable(true)
    Win.Notify("Quick Table", msg, ok and T.Mint or T.Yellow)
end, T.Accent)

TabAuto:Button("Warp to Nearest Open Table (Any Mode)", "pin", function()
    local ok, msg = sitAtTable(false)
    Win.Notify("Quick Table", msg, ok and T.Mint or T.Yellow)
end)

local function applyFPSBoost(on)
    local ps = LP:FindFirstChild("PlayerScripts")
    if ps then
        for _, nm in ipairs({ "SnowFall", "CloudDrift", "BirdFlight" }) do
            local sc = ps:FindFirstChild(nm)
            if sc and sc:IsA("LocalScript") then pcall(function() sc.Disabled = on end) end
        end
    end
end

TabAuto:Toggle("FPS Booster (Disable Falling Snow / Clouds / Birds)", CFG.FPSBoost, function(v)
    CFG.FPSBoost = v
    applyFPSBoost(v)
    saveConfig()
end)
if CFG.FPSBoost then applyFPSBoost(true) end

TabAuto:Toggle("Anti-AFK Shield (Prevent 20m Kick)", CFG.AntiAFK, function(v)
    CFG.AntiAFK = v
    saveConfig()
end)

-- ====================================================================
-- TAB 4: KUROMI VELVET THEMES
-- ====================================================================
TabThemes:Section("COZY PASTEL THEMES")
TabThemes:Dropdown("Color Theme", {
    { value = "KuromiVelvet",   label = "Kuromi Velvet  (Soft Plum + Lavender + Pink)" },
    { value = "TaroMilk",       label = "Taro Milk Night  (Taro Cream + Mint)" },
    { value = "MidnightSakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
    { value = "DreamyBerry",    label = "Dreamy Berry  (Berry + Peach + Sky)" },
}, Win.GetThemeKey(), function(v)
    Win.ApplyTheme(v)
    Win.Notify("Theme Applied", tostring(KoYoXUI.Themes[v].Name), T.Accent2)
end)
TabThemes:Toggle("Pastel Rainbow Border", false, function(v) Win.SetRainbow(v) end)
TabThemes:Slider("UI Scale", 75, 125, 100, "%", function(v) Win.SetScale(v) end)
TabThemes:Slider("Border Glow Speed", 0, 300, 80, " deg/s", function(v) Win.SetBorderSpeed(v) end)
TabThemes:Button("Reset Window Position", "expand", function() Win.ResetPosition() end)

-- ====================================================================
-- LIVE GAME EVENT HOOKS (Exact Msg(a1) a1.t Format + Live Match UI Sync!)
-- ====================================================================
local function readLiveQuestionFromGui()
    local pg = LP:FindFirstChild("PlayerGui")
    local mg = pg and pg:FindFirstChild("Match")
    local root = mg and mg:FindFirstChild("Root")
    local q = root and root:FindFirstChild("Question")
    if not (q and q.Visible) then return nil, nil end
    -- Pick the primary prompt TextLabel (largest TextSize / matches a known prompt)
    local bestTxt, bestSize = nil, -1
    for _, c in ipairs(q:GetChildren()) do
        if c:IsA("TextLabel") and c.Visible and c.Text ~= "" then
            if resolveTopicId(c.Text, nil) then
                return c.Text, nil
            end
            if c.TextSize > bestSize then
                bestSize = c.TextSize
                bestTxt = c.Text
            end
        end
    end
    return bestTxt, nil
end

local function applyRoundTopic(promptStr, catStr, idHint, roundLbl)
    local p = tostring(promptStr or "")
    if p == "" then return end
    local changed = (normPrompt(p) ~= normPrompt(curPrompt))
    curPrompt   = p
    if catStr and catStr ~= "" then curCat = tostring(catStr) end
    curTopicId  = resolveTopicId(curPrompt, idHint)
    if roundLbl and roundLbl ~= "" then curRoundTxt = tostring(roundLbl) end
    refreshAllSuggestions()
    if changed and CFG.UseGeminiAI then
        triggerAIForCurrentTopic(false)
    end
end

if MsgRemote and MsgRemote:IsA("RemoteEvent") then
    track(MsgRemote.OnClientEvent:Connect(function(data, extra)
        if not Alive then return end
        -- Support both single-table { t = "round", ... } (exact game protocol) AND (kind, tbl)
        local kind, payload
        if type(data) == "table" then
            kind = tostring(data.t or "")
            payload = data
        elseif type(data) == "string" and type(extra) == "table" then
            kind = data
            payload = extra
        else
            return
        end

        if kind == "seated" then
            AFK.seated = true
            AFK.seatedAt = os.clock()
            AFK.waitLoops = 0
            AFK.status = "Seated at Bot 1v1 table (starting match...)"
            updateAfkCard()
        elseif kind == "start" then
            AFK.seated = true
            AFK.inMatch = true
            AFK.status = "Match started!"
            updateAfkCard()
        elseif kind == "round" then
            AFK.seated = true
            AFK.inMatch = true
            AFK.roundToken = AFK.roundToken + 1
            AFK.roundLocked = false
            applyRoundTopic(
                payload.prompt,
                payload.cat,
                payload.id,
                string.format("Round %s/%s", tostring(payload.n or "?"), tostring(payload.rounds or "?"))
            )
            if CFG.AFKHarvester then
                runAfkRoundSolver(AFK.roundToken, curTopicId, curPrompt, payload.startsAt)
            end
        elseif kind == "reveal" and (CFG.AutoHarvest or CFG.AFKHarvester) then
            local revPrompt = tostring(payload.prompt or curPrompt or "")
            local revTopicId = resolveTopicId(revPrompt, payload.id or curTopicId)
            local myKey = "u" .. tostring(LP.UserId)
            if revTopicId and type(payload.items) == "table" then
                local changedAny, newWords, fromOthers, legAdd, epiAdd = false, 0, 0, 0, 0
                for _, item in ipairs(payload.items) do
                    local t = type(item) == "table" and tonumber(item.tier) or 0
                    if type(item) == "table" and type(item.text) == "string" and item.text ~= "" and t >= 1 and t <= 5 then
                        local changed, isBrandNew = recordLearnedWord(revTopicId, item.text, t, item.share, item.points)
                        if changed then changedAny = true end
                        if isBrandNew then
                            newWords = newWords + 1
                            if tostring(item.key or "") ~= myKey then
                                fromOthers = fromOthers + 1
                            end
                            if t == 5 then legAdd = legAdd + 1
                            elseif t == 4 then epiAdd = epiAdd + 1 end
                        end
                    end
                end
                if changedAny then
                    saveLearnedBank()
                    updateBankStats()
                    if revTopicId == bankViewTopicId and refreshBankViewer then
                        refreshBankViewer()
                    end
                    refreshAllSuggestions()
                end
                if newWords > 0 then
                    AFK.sessHarvested  = AFK.sessHarvested + newWords
                    AFK.sessFromOthers = AFK.sessFromOthers + fromOthers
                    AFK.sessLegends    = AFK.sessLegends + legAdd
                    AFK.sessEpics      = AFK.sessEpics + epiAdd
                    updateAfkCard()
                    if not Win.IsStealthHidden() then
                        local otherNote = (fromOthers > 0) and (" [+" .. fromOthers .. " from others]") or ""
                        local legNote   = (legAdd > 0) and (" (+" .. legAdd .. " LEGEND!)") or ""
                        Win.Notify("Word Bank Updated", "+" .. tostring(newWords) .. " verified" .. otherNote .. legNote, legAdd > 0 and TIER_INFO[5].col or T.Mint)
                    end
                end
            end
        elseif kind == "results" then
            AFK.inMatch = false
            AFK.seatedAt = os.clock()
            AFK.sessMatches = AFK.sessMatches + 1
            AFK.status = "Match finished! Collecting rewards & starting next..."
            updateAfkCard()
            if CFG.AFKHarvester then
                task.spawn(function()
                    task.wait(1.5)
                    pcall(claimAllMapRewards)
                end)
            end
        elseif kind == "unseated" or kind == "abort" then
            AFK.seated = false
            AFK.inMatch = false
            AFK.roundLocked = true
            curRoundTxt = "Waiting for round..."
            AFK.status = CFG.AFKHarvester and "Unseated - rejoining Bot table..." or "Idle"
            updateAfkCard()
        end
    end))
end

-- ====================================================================
-- BACKGROUND LOOPS: ANTI-PRANK SHIELD, LIVE UI SYNC, AUTO CLAIM, ANTI-AFK
-- ====================================================================
task.spawn(function()
    -- Initial Book sync on startup!
    local tCnt, wCnt = syncBookCatalog()
    previewTopicDrop.Refresh(buildTopicDropdownOpts())
    updateBankStats()
    -- Auto-select first topic that already has verified words for the Word Bank viewer
    for _, rec in ipairs(TOPIC_LIST) do
        if countVerifiedForTopic(rec.id) > 0 then
            bankViewTopicId = rec.id
            break
        end
    end
    if refreshBankViewer then refreshBankViewer() end
    -- Immediately detect active round if user loaded mid-match!
    local liveQ = readLiveQuestionFromGui()
    if liveQ and liveQ ~= "" then
        applyRoundTopic(liveQ, "", nil, "Live Round")
    else
        refreshAllSuggestions()
    end
    if tCnt > 0 then
        Win.Notify("Rarest Word Ready", string.format("Loaded %d Map Topics (%d verified + %d curated words)!", tCnt, wCnt, countCuratedWords()), T.Mint)
    end
end)

-- Lightweight fallback poll of PlayerGui.Match.Root.Question (0.5s) + AFK Bot-Table Auto-Join Loop!
task.spawn(function()
    while Alive do
        local liveQ = readLiveQuestionFromGui()
        if liveQ and liveQ ~= "" then
            AFK.inMatch = true
            if normPrompt(liveQ) ~= normPrompt(curPrompt) then
                applyRoundTopic(liveQ, "", nil, "Live Round")
                if CFG.AFKHarvester and not AFK.roundLocked then
                    AFK.roundToken = AFK.roundToken + 1
                    runAfkRoundSolver(AFK.roundToken, curTopicId, curPrompt, nil)
                end
            end
        end

        -- AFK Auto-Join, Full-Table Wait Loop & Stuck-Seat Self-Recovery Watchdog!
        if CFG.AFKHarvester then
            local ch = LP.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local seatPart = hum and hum.SeatPart or nil
            local actuallySeated = (seatPart ~= nil) or AFK.seated
            local now = os.clock()

            if not actuallySeated and (now - AFK.lastJoinTry) >= 2.6 then
                AFK.lastJoinTry = now
                if CFG.AFKTableMode == "party_fill" or CFG.AFKTableMode == "public_crowd" then
                    AFK.status = (CFG.AFKTableMode == "public_crowd")
                        and "Finding busy Human table (3P-6P) to harvest real words..."
                        or "Finding 6-Seat Party table for Turbo Bot fill..."
                    updateAfkCard()
                    local okS, sMsg = sitAtTable(CFG.AFKTableMode)
                    if okS then
                        AFK.seatedAt = now
                        AFK.status = sMsg
                        updateAfkCard()
                    else
                        invokeGameReq("quickPlay", { cat = "bot" })
                    end
                else
                    -- Strict 1v1 Bot Table mode: if all B1-B5 are full, wait & loop cleanly without joining human tables!
                    local res = invokeGameReq("quickPlay", { cat = "bot" })
                    if type(res) == "table" and res.ok then
                        AFK.waitLoops = 0
                        AFK.seatedAt = now
                        AFK.status = "Joined 1v1 Bot table!"
                        updateAfkCard()
                    else
                        local okBotSeat = sitAtTable(true)
                        if okBotSeat then
                            AFK.waitLoops = 0
                            AFK.seatedAt = now
                            AFK.status = "Sat at open 1v1 Bot table!"
                        else
                            AFK.waitLoops = AFK.waitLoops + 1
                            AFK.status = string.format("Bot 1v1 tables full - waiting & retrying (#%d)...", AFK.waitLoops)
                        end
                        updateAfkCard()
                        if curPrompt == "" then miniTitleLbl.Text = "AFK 1v1 | " .. AFK.status end
                    end
                end
            elseif actuallySeated and not AFK.inMatch then
                if AFK.seatedAt == 0 then AFK.seatedAt = now end
                -- Guard: if somehow on a non-bot table while in strict 1v1 Bot mode, leave & rejoin Bot!
                if CFG.AFKTableMode == "bot" and seatPart and seatPart.Parent then
                    local tbl = seatPart.Parent
                    local modeAttr = tostring(tbl:GetAttribute("Mode") or tbl:GetAttribute("Kind") or ""):lower()
                    if modeAttr ~= "" and modeAttr ~= "bot" then
                        AFK.status = "Wrong table mode (" .. modeAttr .. ") -> switching to 1v1 Bot..."
                        updateAfkCard()
                        invokeGameReq("leave")
                        AFK.seated = false
                    end
                end
                -- Watchdog: if stuck seated > 24s without match starting (e.g. post-results stall), leave & rejoin fresh Bot table!
                if AFK.seatedAt > 0 and (now - AFK.seatedAt) >= 24 then
                    AFK.status = "Seat stalled >24s -> self-recovering & rejoining Bot 1v1..."
                    updateAfkCard()
                    invokeGameReq("leave")
                    if hum then pcall(function() hum.Sit = false; hum.Jump = true end) end
                    AFK.seated = false
                    AFK.seatedAt = 0
                elseif (CFG.AFKTableMode == "party_fill" or CFG.AFKTableMode == "public_crowd") and (now - AFK.lastFillTry) >= 2.2 then
                    AFK.lastFillTry = now
                    invokeGameReq("fillBots")
                end
            end
        end

        task.wait(0.6)
    end
end)

-- Fast Anti-Prank Ink / Anti-Troll FX Shield Loop
task.spawn(function()
    while Alive do
        if CFG.AntiPrankInk then
            local pg = LP:FindFirstChild("PlayerGui")
            local ink = pg and pg:FindFirstChild("Ink")
            if ink then
                for _, c in ipairs(ink:GetChildren()) do
                    pcall(function() c:Destroy() end)
                end
            end
        end
        if CFG.AntiTrollFX then
            local tfx = WS:FindFirstChild("TrollFx")
            if tfx then
                for _, c in ipairs(tfx:GetChildren()) do
                    pcall(function() c:Destroy() end)
                end
            end
        end
        task.wait(0.25)
    end
end)

-- Auto Claim & SnowFlakes Background Loop (skips mid-round probing so it never touches submit rate-limit!)
task.spawn(function()
    local lastClaimAt = 0
    local lastSnowAt  = 0
    while Alive do
        local now = os.clock()
        local safeToClaim = (not CFG.AFKHarvester) or (not AFK.inMatch) or AFK.roundLocked
        if safeToClaim and CFG.AutoClaimRewards and (now - lastClaimAt) >= 35 then
            lastClaimAt = now
            pcall(claimAllMapRewards)
        end
        if safeToClaim and CFG.AutoSnowFlakes and (now - lastSnowAt) >= 60 then
            lastSnowAt = now
            pcall(collectAllSnowFlakes)
        end
        task.wait(2.0)
    end
end)

-- Anti-AFK Shield
track(LP.Idled:Connect(function()
    if Alive and CFG.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end))

-- Stealth Hook: hide Floating Mini HUD too on [End]
Win.OnStealthChanged(function(hidden)
    hudGui.Enabled = (not hidden) and CFG.ShowFloatingHUD
end)

-- Clean Shutdown
Win.OnDestroy(function()
    Alive = false
    CFG.AFKHarvester = false
    if CFG.AFKDisable3D then
        pcall(function() RunService:Set3dRenderingEnabled(true) end)
    end
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    pcall(function() hudGui:Destroy() end)
    if env and env.__KOYOX_RTW_SHUTDOWN == Win.Destroy then
        env.__KOYOX_RTW_SHUTDOWN = nil
    end
end)

Win:Show()
