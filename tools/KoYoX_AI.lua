--====================================================================
--  KOYOX AI COMPANION v2.0 | Kuromi Velvet Edition
--  Hybrid Fast Chat (Gemini v1/interactions) + Dev Agent (Antigravity)
--  Hotkeys: [F6] Smooth Hide/Show | Drag edges/corner to resize
--  Zero external libs | Pure-Vector Icons | 4 Live Pastel Themes
--====================================================================

local Players            = game:GetService("Players")
local ReplicatedStorage  = game:GetService("ReplicatedStorage")
local HttpService        = game:GetService("HttpService")
local RunService         = game:GetService("RunService")
local UserInputService   = game:GetService("UserInputService")
local TweenService       = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local env = (getgenv and getgenv()) or _G

-- Clean up previous instance on re-execute
if env and type(env.__KOYOX_AI_SHUTDOWN) == "function" then
    pcall(env.__KOYOX_AI_SHUTDOWN, true)
    env.__KOYOX_AI_SHUTDOWN = nil
    task.wait(0.05)
end

local KEY_FILE    = "KoYoX/ai_key.txt"
local UI_CFG_FILE = "KoYoX/ai_ui.json"
local THEME_FILE  = "KoYoX/theme.txt"
local INBOX_FILE  = "AntigravityBridge/ai_inbox.json"
local OUTBOX_FILE = "AntigravityBridge/ai_outbox.json"

-- ====================================================================
-- 4 Cozy Dark-Purple Pastel Themes (Synced with KoYoX_UI.lua!)
-- ====================================================================
local Themes = {
    KuromiVelvet = {
        Name = "Kuromi Velvet",
        Glass = Color3.fromRGB(22, 18, 30), Side = Color3.fromRGB(24, 20, 31),
        Card = Color3.fromRGB(38, 32, 50), CardHov = Color3.fromRGB(48, 40, 64),
        Dark = Color3.fromRGB(16, 13, 22), UserBub = Color3.fromRGB(76, 46, 114),
        Accent = Color3.fromRGB(192, 155, 255), Accent2 = Color3.fromRGB(255, 143, 196),
        Border1 = Color3.fromRGB(214, 182, 255), Border2 = Color3.fromRGB(255, 164, 212),
        Text = Color3.fromRGB(247, 242, 255), Sub = Color3.fromRGB(194, 182, 214), Dim = Color3.fromRGB(132, 120, 154),
        Mint = Color3.fromRGB(134, 240, 196), Rose = Color3.fromRGB(244, 114, 142), Yellow = Color3.fromRGB(255, 224, 130),
    },
    TaroMilk = {
        Name = "Taro Milk Night",
        Glass = Color3.fromRGB(24, 21, 34), Side = Color3.fromRGB(27, 24, 38),
        Card = Color3.fromRGB(40, 36, 56), CardHov = Color3.fromRGB(52, 46, 72),
        Dark = Color3.fromRGB(18, 16, 26), UserBub = Color3.fromRGB(72, 56, 116),
        Accent = Color3.fromRGB(212, 186, 255), Accent2 = Color3.fromRGB(142, 242, 204),
        Border1 = Color3.fromRGB(224, 200, 255), Border2 = Color3.fromRGB(154, 246, 212),
        Text = Color3.fromRGB(248, 246, 255), Sub = Color3.fromRGB(196, 190, 220), Dim = Color3.fromRGB(134, 128, 160),
        Mint = Color3.fromRGB(142, 242, 204), Rose = Color3.fromRGB(244, 122, 152), Yellow = Color3.fromRGB(255, 226, 142),
    },
    MidnightSakura = {
        Name = "Midnight Sakura",
        Glass = Color3.fromRGB(26, 17, 28), Side = Color3.fromRGB(28, 19, 31),
        Card = Color3.fromRGB(44, 30, 48), CardHov = Color3.fromRGB(56, 38, 62),
        Dark = Color3.fromRGB(18, 12, 20), UserBub = Color3.fromRGB(98, 44, 88),
        Accent = Color3.fromRGB(255, 162, 206), Accent2 = Color3.fromRGB(210, 156, 255),
        Border1 = Color3.fromRGB(255, 176, 216), Border2 = Color3.fromRGB(218, 172, 255),
        Text = Color3.fromRGB(255, 244, 250), Sub = Color3.fromRGB(214, 184, 202), Dim = Color3.fromRGB(148, 118, 138),
        Mint = Color3.fromRGB(152, 240, 208), Rose = Color3.fromRGB(255, 120, 152), Yellow = Color3.fromRGB(255, 222, 146),
    },
    DreamyBerry = {
        Name = "Dreamy Berry",
        Glass = Color3.fromRGB(20, 17, 30), Side = Color3.fromRGB(23, 20, 35),
        Card = Color3.fromRGB(36, 32, 54), CardHov = Color3.fromRGB(46, 40, 68),
        Dark = Color3.fromRGB(15, 13, 24), UserBub = Color3.fromRGB(80, 46, 116),
        Accent = Color3.fromRGB(212, 152, 255), Accent2 = Color3.fromRGB(255, 180, 158),
        Border1 = Color3.fromRGB(220, 168, 255), Border2 = Color3.fromRGB(142, 222, 255),
        Text = Color3.fromRGB(246, 244, 255), Sub = Color3.fromRGB(190, 186, 216), Dim = Color3.fromRGB(128, 124, 156),
        Mint = Color3.fromRGB(142, 242, 206), Rose = Color3.fromRGB(248, 118, 148), Yellow = Color3.fromRGB(255, 224, 144),
    },
}

local function loadSavedThemeKey()
    if readfile and isfile and isfile(THEME_FILE) then
        local ok, raw = pcall(readfile, THEME_FILE)
        if ok and type(raw) == "string" then
            local k = raw:gsub("%s+", "")
            if Themes[k] then return k end
        end
    end
    return "KuromiVelvet"
end

local function saveThemeKey(k)
    if writefile then pcall(writefile, THEME_FILE, tostring(k)) end
end

local themeKey = loadSavedThemeKey()
local T = {}
for k, v in pairs(Themes[themeKey]) do T[k] = v end

local State = {
    Alive = true,
    Visible = true,
    Minimized = false,
    SettingsOpen = false,
    Mode = "Fast",                 -- "Fast" (Gemini API) | "Dev" (Antigravity Agent)
    Model = "gemini-3.5-flash-lite",
    Persona = "Buddy",             -- "Buddy" | "Coach" | "Dev"
    GameEye = true,
    Busy = false,
    ApiKey = "",
    PrevInteractionId = nil,
    LastDevReqId = "",
    FontSize = 15,
    WinW = 492,
    WinH = 572,
}

local function saveUiPrefs()
    if not writefile then return end
    pcall(function()
        writefile(UI_CFG_FILE, HttpService:JSONEncode({
            FontSize = State.FontSize,
            WinW = State.WinW,
            WinH = State.WinH,
            Model = State.Model,
            Persona = State.Persona,
        }))
    end)
end

if readfile and isfile and isfile(UI_CFG_FILE) then
    local okR, rawCfg = pcall(readfile, UI_CFG_FILE)
    if okR and type(rawCfg) == "string" then
        local okD, cfg = pcall(HttpService.JSONDecode, HttpService, rawCfg)
        if okD and type(cfg) == "table" then
            if type(cfg.FontSize) == "number" then State.FontSize = math.clamp(math.floor(cfg.FontSize), 12, 24) end
            if type(cfg.WinW) == "number" then State.WinW = math.clamp(math.floor(cfg.WinW), 410, 960) end
            if type(cfg.WinH) == "number" then State.WinH = math.clamp(math.floor(cfg.WinH), 390, 860) end
            if cfg.Model == "gemini-3.5-flash-lite" or cfg.Model == "gemini-3.1-flash-lite" or cfg.Model == "gemini-4-hydrogen" then State.Model = cfg.Model end
            if cfg.Persona == "Buddy" or cfg.Persona == "Coach" or cfg.Persona == "Dev" then State.Persona = cfg.Persona end
        end
    end
end

local PERSONAS = {
    Buddy = "You are KoYoX AI, a cute, witty, fun Roblox gaming buddy inside the player's HUD. Reply concisely (1-4 short sentences) in the SAME language the user writes in (Thai or English). React playfully to the live game context when relevant.",
    Coach = "You are KoYoX Tactical Coach inside the player's Roblox HUD. Give sharp, concise tactical advice (1-4 short sentences) based on the live game context in the same language the user writes in.",
    Dev   = "You are KoYoX Luau Assistant inside the player's Roblox HUD. Give concise, accurate Roblox Luau scripting help in the same language the user writes in.",
}

if readfile and isfile and isfile(KEY_FILE) then
    local okK, k = pcall(readfile, KEY_FILE)
    if okK and type(k) == "string" then State.ApiKey = k:gsub("%s+", "") end
end

local cachedGameName = nil
local function getGameName()
    if cachedGameName then return cachedGameName end
    local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
    if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        cachedGameName = info.Name
        return cachedGameName
    end
    return "Place " .. tostring(game.PlaceId)
end

local function buildLiveGameContext()
    local parts = {
        "Game: " .. getGameName() .. " (PlaceId=" .. tostring(game.PlaceId) .. ")",
        "Player: " .. LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")",
        "PlayersInServer: " .. tostring(#Players:GetPlayers()),
    }
    local ch = LocalPlayer.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum then
        table.insert(parts, string.format("HP: %d/%d", math.floor(hum.Health), math.floor(hum.MaxHealth)))
    end
    local ss = ReplicatedStorage:FindFirstChild("SpinShared")
    local rs = ss and ss:FindFirstChild("RoundState")
    if rs then
        local sh = tostring(rs:GetAttribute("ShooterName") or "")
        local ph = tostring(rs:GetAttribute("Phase") or "")
        local md = tostring(rs:GetAttribute("Mode") or "")
        local al = tonumber(rs:GetAttribute("Alive")) or 0
        table.insert(parts, string.format("Round: Mode=%s, Phase=%s, Alive=%d, Shooter=%s", md, ph, al, sh ~= "" and sh or "None"))
    end
    return table.concat(parts, " | ")
end

-- ====================================================================
-- Gemini Interactions REST API (v1/interactions) + Auto-Fallback
-- ====================================================================
local function getHttpReqFn()
    return (env and (env.request or env.http_request or (env.syn and env.syn.request)))
        or request or http_request or (http and http.request)
end

local function extractTextFromInteraction(data)
    if type(data) ~= "table" then return nil end
    local chunks = {}

    local function collectContent(node)
        if type(node) ~= "table" then return end
        if type(node.text) == "string" and node.text ~= "" then table.insert(chunks, node.text) end
        if type(node.content) == "table" then
            for _, item in ipairs(node.content) do collectContent(item) end
        elseif type(node.content) == "string" and node.content ~= "" then
            table.insert(chunks, node.content)
        end
        if type(node.outputs) == "table" then
            for _, item in ipairs(node.outputs) do collectContent(item) end
        end
        if type(node.parts) == "table" then
            for _, item in ipairs(node.parts) do collectContent(item) end
        end
    end

    if type(data.steps) == "table" then
        for i = #data.steps, 1, -1 do
            local st = data.steps[i]
            if type(st) == "table" then
                local stType = tostring(st.type or st.step_type or "")
                if stType == "" or stType == "model_output" or stType == "MODEL_OUTPUT" or st.role == "model" then
                    collectContent(st)
                    if #chunks > 0 then break end
                end
            end
        end
        if #chunks == 0 then
            for _, st in ipairs(data.steps) do collectContent(st) end
        end
    end
    if #chunks == 0 and type(data.outputs) == "table" then
        for _, o in ipairs(data.outputs) do collectContent(o) end
    end
    if #chunks == 0 and type(data.output_text) == "string" then
        return data.output_text
    end
    return (#chunks > 0) and table.concat(chunks, "\n") or nil
end

local function callGeminiModel(reqFn, modelName, inputStr)
    local payload = {
        model = modelName,
        input = inputStr,
        system_instruction = PERSONAS[State.Persona] or PERSONAS.Buddy,
        store = true,
    }
    if State.PrevInteractionId and State.PrevInteractionId ~= "" then
        payload.previous_interaction_id = State.PrevInteractionId
    end

    local okEnc, bodyJson = pcall(HttpService.JSONEncode, HttpService, payload)
    if not okEnc then return false, 0, "JSON encode failed." end

    local okReq, resp = pcall(reqFn, {
        Url = "https://generativelanguage.googleapis.com/v1/interactions",
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
            ["x-goog-api-key"] = State.ApiKey,
        },
        Body = bodyJson,
    })
    if not okReq or type(resp) ~= "table" then
        return false, 0, "HTTP request failed: " .. tostring(resp)
    end

    local code = tonumber(resp.StatusCode or resp.status_code) or 0
    local rawBody = tostring(resp.Body or resp.body or "")
    local okDec, parsed = pcall(HttpService.JSONDecode, HttpService, rawBody)

    if code < 200 or code >= 300 then
        local errMsg = (okDec and type(parsed) == "table" and parsed.error and parsed.error.message) or string.sub(rawBody, 1, 180)
        if code == 400 or code == 404 then State.PrevInteractionId = nil end
        return false, code, string.format("Gemini API (%d): %s", code, tostring(errMsg))
    end

    if okDec and type(parsed) == "table" then
        if type(parsed.id) == "string" and parsed.id ~= "" then
            State.PrevInteractionId = parsed.id
        end
        local txt = extractTextFromInteraction(parsed)
        if txt and txt ~= "" then return true, code, txt end
    end
    return false, code, "Empty response from Gemini."
end

local function sendGeminiFastChat(userText)
    if State.ApiKey == "" then
        return false, "Missing Gemini API Key. Click the Gear icon (top-right) to paste your free Google AI Studio key."
    end
    local reqFn = getHttpReqFn()
    if type(reqFn) ~= "function" then
        return false, "Executor missing HTTP request() function."
    end

    local inputStr = userText
    if State.GameEye then
        inputStr = "[Live Roblox Context: " .. buildLiveGameContext() .. "]\nUser: " .. userText
    end

    local ok, code, res = callGeminiModel(reqFn, State.Model, inputStr)
    if ok then return true, res end

    if code == 503 or code == 429 or code == 0 then
        local fallbacks = (State.Model == "gemini-3.5-flash-lite")
            and { "gemini-3.1-flash-lite" }
            or { "gemini-3.5-flash-lite", "gemini-3.1-flash-lite" }
        for _, fb in ipairs(fallbacks) do
            if fb ~= State.Model then
                State.PrevInteractionId = nil
                local ok2, _, res2 = callGeminiModel(reqFn, fb, inputStr)
                if ok2 then return true, res2 end
            end
        end
    end
    return false, res
end

-- ====================================================================
-- Antigravity Dev Mode (File Bridge Inbox/Outbox | 0 Token at Idle)
-- ====================================================================
local function sendAntigravityDevPrompt(userText, onReply)
    if not writefile or not readfile then
        onReply(false, "Executor missing writefile/readfile.")
        return
    end
    local reqId = "ai_" .. tostring(math.floor(os.clock() * 1000)) .. "_" .. tostring(math.random(100, 999))
    State.LastDevReqId = reqId

    local reqPayload = {
        id = reqId,
        prompt = userText,
        game = getGameName(),
        placeId = game.PlaceId,
        gameId = game.GameId,
        context = State.GameEye and buildLiveGameContext() or "",
        timestamp = os.date("%Y-%m-%d %H:%M:%S"),
    }
    pcall(writefile, INBOX_FILE, HttpService:JSONEncode(reqPayload))

    task.spawn(function()
        local t0 = os.clock()
        local sawAck = false
        while State.Alive and State.LastDevReqId == reqId and (os.clock() - t0) < 180 do
            task.wait(0.5)
            if isfile and isfile(OUTBOX_FILE) then
                local okR, raw = pcall(readfile, OUTBOX_FILE)
                if okR and type(raw) == "string" and raw ~= "" then
                    local okD, data = pcall(HttpService.JSONDecode, HttpService, raw)
                    if okD and type(data) == "table" and tostring(data.id) == reqId then
                        if data.status == "working" then
                            sawAck = true
                        elseif data.status == "done" or data.status == "error" then
                            onReply(data.ok == true, tostring(data.text or data.error or "Done."))
                            return
                        end
                    end
                end
            end
            if not sawAck and (os.clock() - t0) > 8.0 then
                onReply(false, "KoYoX AI Watcher is not running on Windows. Ask Antigravity to start KoYoX_AI_Watcher.ps1!")
                return
            end
        end
        if State.Alive and State.LastDevReqId == reqId then
            onReply(false, "Antigravity request timed out (180s). Check Antigravity desktop app.")
        end
    end)
end

-- ====================================================================
-- Kuromi Velvet Frosted Glass UI (Pure-Vector, Zero Tofu, Live Themes)
-- ====================================================================
local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
local guiParent = (okGh and gh) or LocalPlayer:WaitForChild("PlayerGui")

local oldGui = guiParent:FindFirstChild("KoYoX_AI_Companion_UI")
if oldGui then pcall(function() oldGui:Destroy() end) end

local Conns = {}
local ThemeListeners = {}
local isClosing = false

local function tw(o, t, p, st, dr)
    local tr = TweenService:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quint, dr or Enum.EasingDirection.Out), p)
    tr:Play()
    return tr
end

local function onTheme(fn) table.insert(ThemeListeners, fn) end

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_AI_Companion_UI"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 100050
sg.Parent = guiParent

local root, rootScale, restoreBubble, restoreScale

local function bindSpring(btn, scObj, hS, pS)
    local sc = scObj or btn:FindFirstChildOfClass("UIScale")
    if not sc then sc = Instance.new("UIScale"); sc.Scale = 1; sc.Parent = btn end
    local hovering = false
    btn.MouseEnter:Connect(function() hovering = true; tw(sc, 0.16, { Scale = hS or 1.05 }) end)
    btn.MouseLeave:Connect(function() hovering = false; tw(sc, 0.16, { Scale = 1.0 }) end)
    btn.MouseButton1Down:Connect(function() tw(sc, 0.08, { Scale = pS or 0.92 }, Enum.EasingStyle.Quad) end)
    btn.MouseButton1Up:Connect(function() tw(sc, 0.22, { Scale = hovering and (hS or 1.05) or 1.0 }, Enum.EasingStyle.Back) end)
    return sc
end

local function velvetRipple(btn, col)
    local m = UserInputService:GetMouseLocation()
    local relX = math.clamp((m.X - btn.AbsolutePosition.X) / math.max(1, btn.AbsoluteSize.X), 0, 1)
    local relY = math.clamp((m.Y - btn.AbsolutePosition.Y) / math.max(1, btn.AbsoluteSize.Y), 0, 1)
    btn.ClipsDescendants = true
    local r = Instance.new("Frame", btn)
    r.AnchorPoint = Vector2.new(0.5, 0.5)
    r.Position = UDim2.fromScale(relX, relY)
    r.Size = UDim2.fromScale(0, 0)
    r.SizeConstraint = Enum.SizeConstraint.RelativeXX
    r.BackgroundColor3 = col or T.Accent
    r.BackgroundTransparency = 0.65
    r.BorderSizePixel = 0
    r.ZIndex = btn.ZIndex + 1
    Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
    tw(r, 0.52, { Size = UDim2.fromScale(2.4, 2.4), BackgroundTransparency = 1 }).Completed:Connect(function()
        if r and r.Parent then r:Destroy() end
    end)
end

local function shutdown(instant)
    if not State.Alive or isClosing then return end
    isClosing = true
    local function clean()
        State.Alive = false
        for _, c in pairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns)
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
        if env and env.__KOYOX_AI_SHUTDOWN == shutdown then env.__KOYOX_AI_SHUTDOWN = nil end
    end
    if instant or not root or not rootScale then clean(); return end
    tw(rootScale, 0.20, { Scale = 0.86 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    tw(root, 0.20, { BackgroundTransparency = 1 })
    if restoreScale then tw(restoreScale, 0.16, { Scale = 0 }) end
    task.delay(0.22, clean)
end
if env then env.__KOYOX_AI_SHUTDOWN = shutdown end

local logoUri = nil
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/assets/koyox_logo.png", "KoYoX/ShinobiOrigins/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then logoUri = u; break end
            end
        end
    end
end

local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
local MIN_W, MIN_H = 410, 390
local MAX_W = math.max(MIN_W, math.min(960, math.floor(vp.X) - 40))
local MAX_H = math.max(MIN_H, math.min(860, math.floor(vp.Y) - 40))
local WIN_W = math.clamp(State.WinW, MIN_W, MAX_W)
local WIN_H = math.clamp(State.WinH, MIN_H, MAX_H)

root = Instance.new("Frame", sg)
root.Name = "AIWindow"
root.Size = UDim2.fromOffset(WIN_W, WIN_H)
root.Position = UDim2.new(1, -(WIN_W + 24), 0.5, -math.floor(WIN_H * 0.5) + 18)
root.BackgroundColor3 = Color3.new(1, 1, 1)
root.BackgroundTransparency = 0.06
root.BorderSizePixel = 0
root.ClipsDescendants = true
root.Active = true
Instance.new("UICorner", root).CornerRadius = UDim.new(0, 18)

local rootBgGrad = Instance.new("UIGradient", root)
rootBgGrad.Rotation = 125
rootBgGrad.Color = ColorSequence.new(T.Side, T.Glass)

rootScale = Instance.new("UIScale", root)
rootScale.Scale = 0.86
tw(rootScale, 0.38, { Scale = 1 }, Enum.EasingStyle.Back)
tw(root, 0.34, { Position = UDim2.new(1, -(WIN_W + 24), 0.5, -math.floor(WIN_H * 0.5)) })

-- Rotating Pastel Glowing Border (Matches KoYoX_UI.lua!)
local rStroke = Instance.new("UIStroke", root)
rStroke.Color = Color3.new(1, 1, 1)
rStroke.Thickness = 1.8
rStroke.Transparency = 0.18
rStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

local borderGrad = Instance.new("UIGradient", rStroke)
local function syncBorderGrad()
    borderGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, T.Border1),
        ColorSequenceKeypoint.new(0.5, T.Border2),
        ColorSequenceKeypoint.new(1, T.Border1),
    })
end
syncBorderGrad()

-- Header Bar (48px, Transparent so ZERO square corner bleed!)
local header = Instance.new("Frame", root)
header.Size = UDim2.new(1, 0, 0, 48)
header.BackgroundTransparency = 1
header.BorderSizePixel = 0
local hdrLine = Instance.new("Frame", header)
hdrLine.Position = UDim2.new(0, 14, 1, -1)
hdrLine.Size = UDim2.new(1, -28, 0, 1)
hdrLine.BackgroundColor3 = Color3.new(1, 1, 1)
hdrLine.BackgroundTransparency = 0.90
hdrLine.BorderSizePixel = 0

local brandX = 14
if logoUri then
    local img = Instance.new("ImageLabel", header)
    img.Position = UDim2.fromOffset(10, 8)
    img.Size = UDim2.fromOffset(46, 32)
    img.BackgroundTransparency = 1
    img.Image = logoUri
    img.ScaleType = Enum.ScaleType.Fit
    brandX = 62
end

local statusDot = Instance.new("Frame", header)
statusDot.AnchorPoint = Vector2.new(0, 0.5)
statusDot.Position = UDim2.new(0, brandX, 0.5, 0)
statusDot.Size = UDim2.fromOffset(8, 8)
statusDot.BackgroundColor3 = T.Accent2
statusDot.BorderSizePixel = 0
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)
local statusDotGlow = Instance.new("UIStroke", statusDot)
statusDotGlow.Color = T.Accent2
statusDotGlow.Thickness = 2
statusDotGlow.Transparency = 0.50

local titleLbl = Instance.new("TextLabel", header)
titleLbl.BackgroundTransparency = 1
titleLbl.Position = UDim2.fromOffset(brandX + 14, 14)
titleLbl.Size = UDim2.fromOffset(92, 20)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 14
titleLbl.TextColor3 = T.Text
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "KOYOX AI"

local animClock = 0
Conns.anim = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive then return end
    animClock = animClock + dt
    if root.Visible then
        borderGrad.Rotation = (borderGrad.Rotation + dt * (State.Busy and 160 or 65)) % 360
        local speed = State.Busy and 7.5 or 2.6
        local pulse = 0.5 + 0.5 * math.sin(animClock * speed)
        statusDotGlow.Transparency = 0.18 + pulse * 0.65
        statusDotGlow.Thickness = State.Busy and (1.8 + pulse * 2.0) or (1.2 + pulse * 1.1)
    end
end)

-- Header Controls: [A-] [A+] [EYE: ON] [Gear] [-] [X]
local function mkHdrBtn(rightOff, w, txt, col)
    local b = Instance.new("TextButton", header)
    b.AnchorPoint = Vector2.new(1, 0.5)
    b.Position = UDim2.new(1, rightOff, 0.5, 0)
    b.Size = UDim2.fromOffset(w, 26)
    b.BackgroundColor3 = T.Card
    b.Font = Enum.Font.GothamBold
    b.TextSize = 10
    b.TextColor3 = col or T.Text
    b.Text = txt or ""
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    bindSpring(b, nil, 1.08, 0.90)
    return b
end

local fontDownBtn = mkHdrBtn(-212, 26, "A-", T.Sub)
local fontUpBtn   = mkHdrBtn(-182, 26, "A+", T.Sub)

local eyeBtn = mkHdrBtn(-104, 72, "", T.Mint)
eyeBtn.BackgroundColor3 = T.Dark
local eyeStroke = Instance.new("UIStroke", eyeBtn)
eyeStroke.Color = T.Mint; eyeStroke.Transparency = 0.50; eyeStroke.Thickness = 1; eyeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
Instance.new("UICorner", eyeBtn).CornerRadius = UDim.new(1, 0)
local eyeDot = Instance.new("Frame", eyeBtn)
eyeDot.AnchorPoint = Vector2.new(0, 0.5)
eyeDot.Position = UDim2.new(0, 9, 0.5, 0)
eyeDot.Size = UDim2.fromOffset(6, 6)
eyeDot.BackgroundColor3 = T.Mint
eyeDot.BorderSizePixel = 0
Instance.new("UICorner", eyeDot).CornerRadius = UDim.new(1, 0)
local eyeTxt = Instance.new("TextLabel", eyeBtn)
eyeTxt.Position = UDim2.fromOffset(19, 0)
eyeTxt.Size = UDim2.new(1, -23, 1, 0)
eyeTxt.BackgroundTransparency = 1
eyeTxt.Font = Enum.Font.GothamBold
eyeTxt.TextSize = 9
eyeTxt.TextColor3 = T.Mint
eyeTxt.TextXAlignment = Enum.TextXAlignment.Left
eyeTxt.Text = "EYE: ON"

local function syncEyeVisual()
    eyeTxt.Text = State.GameEye and "EYE: ON" or "EYE: OFF"
    tw(eyeStroke, 0.16, { Color = State.GameEye and T.Mint or T.Dim, Transparency = State.GameEye and 0.45 or 0.72 })
    tw(eyeTxt, 0.16, { TextColor3 = State.GameEye and T.Mint or T.Dim })
    tw(eyeDot, 0.16, { BackgroundColor3 = State.GameEye and T.Mint or T.Dim })
end
eyeBtn.MouseButton1Click:Connect(function() State.GameEye = not State.GameEye; syncEyeVisual() end)

-- Pure-Vector Gear Button
local gearBtn = mkHdrBtn(-72, 26, "", T.Accent)
local gearIcon = Instance.new("Frame", gearBtn)
gearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
gearIcon.Position = UDim2.fromScale(0.5, 0.5)
gearIcon.Size = UDim2.fromOffset(14, 14)
gearIcon.BackgroundTransparency = 1
local gearParts = {}
for _, ang in ipairs({ 0, 45, 90, 135 }) do
    local tooth = Instance.new("Frame", gearIcon)
    tooth.AnchorPoint = Vector2.new(0.5, 0.5)
    tooth.Position = UDim2.fromScale(0.5, 0.5)
    tooth.Size = UDim2.fromOffset(2, 12)
    tooth.Rotation = ang
    tooth.BackgroundColor3 = T.Accent
    tooth.BorderSizePixel = 0
    Instance.new("UICorner", tooth).CornerRadius = UDim.new(1, 0)
    table.insert(gearParts, tooth)
end
local gearCore = Instance.new("Frame", gearIcon)
gearCore.AnchorPoint = Vector2.new(0.5, 0.5)
gearCore.Position = UDim2.fromScale(0.5, 0.5)
gearCore.Size = UDim2.fromOffset(8, 8)
gearCore.BackgroundColor3 = T.Accent
gearCore.BorderSizePixel = 0
gearCore.ZIndex = 2
Instance.new("UICorner", gearCore).CornerRadius = UDim.new(1, 0)
table.insert(gearParts, gearCore)
local gearHole = Instance.new("Frame", gearCore)
gearHole.AnchorPoint = Vector2.new(0.5, 0.5)
gearHole.Position = UDim2.fromScale(0.5, 0.5)
gearHole.Size = UDim2.fromOffset(4, 4)
gearHole.BackgroundColor3 = T.Card
gearHole.BorderSizePixel = 0
gearHole.ZIndex = 3
Instance.new("UICorner", gearHole).CornerRadius = UDim.new(1, 0)

-- Standard Desktop Minimize (-) & Close (X) Pure-Vector Buttons
local minBtn = mkHdrBtn(-42, 26, "", T.Text)
local minBar = Instance.new("Frame", minBtn)
minBar.AnchorPoint = Vector2.new(0.5, 0.5)
minBar.Position = UDim2.fromScale(0.5, 0.5)
minBar.Size = UDim2.fromOffset(10, 2)
minBar.BackgroundColor3 = T.Text
minBar.BorderSizePixel = 0
Instance.new("UICorner", minBar).CornerRadius = UDim.new(1, 0)

local closeBtn = mkHdrBtn(-12, 26, "", T.Rose)
local closeX1 = Instance.new("Frame", closeBtn)
closeX1.AnchorPoint = Vector2.new(0.5, 0.5); closeX1.Position = UDim2.fromScale(0.5, 0.5)
closeX1.Size = UDim2.fromOffset(11, 2); closeX1.Rotation = 45
closeX1.BackgroundColor3 = T.Rose; closeX1.BorderSizePixel = 0
Instance.new("UICorner", closeX1).CornerRadius = UDim.new(1, 0)
local closeX2 = Instance.new("Frame", closeBtn)
closeX2.AnchorPoint = Vector2.new(0.5, 0.5); closeX2.Position = UDim2.fromScale(0.5, 0.5)
closeX2.Size = UDim2.fromOffset(11, 2); closeX2.Rotation = -45
closeX2.BackgroundColor3 = T.Rose; closeX2.BorderSizePixel = 0
Instance.new("UICorner", closeX2).CornerRadius = UDim.new(1, 0)

closeBtn.MouseEnter:Connect(function()
    tw(closeBtn, 0.14, { BackgroundColor3 = T.Rose })
    tw(closeX1, 0.14, { BackgroundColor3 = T.Card }); tw(closeX2, 0.14, { BackgroundColor3 = T.Card })
end)
closeBtn.MouseLeave:Connect(function()
    tw(closeBtn, 0.14, { BackgroundColor3 = T.Card })
    tw(closeX1, 0.14, { BackgroundColor3 = T.Rose }); tw(closeX2, 0.14, { BackgroundColor3 = T.Rose })
end)
closeBtn.MouseButton1Click:Connect(function() shutdown(false) end)

-- Draggable Header
do
    local drag, dStart, sPos = false, nil, nil
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            drag = true; dStart = inp.Position; sPos = root.Position
        end
    end)
    Conns.dragM = UserInputService.InputChanged:Connect(function(inp)
        if drag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local d = inp.Position - dStart
            tw(root, 0.08, { Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y) }, Enum.EasingStyle.Sine)
        end
    end)
    Conns.dragE = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then drag = false end
    end)
end

-- Draggable Circular Restore Bubble (Drag vs Click Separated!)
restoreBubble = Instance.new("TextButton", sg)
restoreBubble.Name = "AIRestoreBubble"
restoreBubble.AnchorPoint = Vector2.new(0.5, 0.5)
restoreBubble.Position = UDim2.new(1, -52, 0.5, 0)
restoreBubble.Size = UDim2.fromOffset(54, 54)
restoreBubble.BackgroundColor3 = T.Side
restoreBubble.Text = ""
restoreBubble.AutoButtonColor = false
restoreBubble.BorderSizePixel = 0
restoreBubble.Visible = false
Instance.new("UICorner", restoreBubble).CornerRadius = UDim.new(1, 0)
local restoreStroke = Instance.new("UIStroke", restoreBubble)
restoreStroke.Color = T.Accent2; restoreStroke.Thickness = 2; restoreStroke.Transparency = 0.15
restoreScale = Instance.new("UIScale", restoreBubble)
restoreScale.Scale = 0

if logoUri then
    local ri = Instance.new("ImageLabel", restoreBubble)
    ri.AnchorPoint = Vector2.new(0.5, 0.5); ri.Position = UDim2.fromScale(0.5, 0.5)
    ri.Size = UDim2.fromOffset(38, 32); ri.BackgroundTransparency = 1
    ri.Image = logoUri; ri.ScaleType = Enum.ScaleType.Fit
else
    local rl = Instance.new("TextLabel", restoreBubble)
    rl.Size = UDim2.fromScale(1, 1); rl.BackgroundTransparency = 1
    rl.Font = Enum.Font.GothamBlack; rl.TextSize = 14; rl.TextColor3 = T.Accent2; rl.Text = "AI"
end

local rDrag, rMoved, rStart, rPos = false, false, nil, nil
restoreBubble.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
        rDrag = true; rMoved = false; rStart = inp.Position; rPos = restoreBubble.Position
    end
end)
Conns.rDragM = UserInputService.InputChanged:Connect(function(inp)
    if rDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
        local d = inp.Position - rStart
        if d.Magnitude > 8 then rMoved = true end
        tw(restoreBubble, 0.08, { Position = UDim2.new(rPos.X.Scale, rPos.X.Offset + d.X, rPos.Y.Scale, rPos.Y.Offset + d.Y) }, Enum.EasingStyle.Sine)
    end
end)
Conns.rDragE = UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then rDrag = false end
end)

local function setMinimized(m)
    State.Minimized = (m == true)
    if State.Minimized then
        tw(rootScale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
        task.delay(0.22, function()
            if State.Minimized and State.Alive then
                root.Visible = false
                restoreBubble.Visible = State.Visible
                if State.Visible then tw(restoreScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back) end
            end
        end)
    else
        tw(restoreScale, 0.18, { Scale = 0 })
        task.delay(0.16, function()
            if not State.Minimized and State.Alive then
                restoreBubble.Visible = false
                root.Visible = State.Visible
                rootScale.Scale = 0.84
                tw(rootScale, 0.36, { Scale = 1 }, Enum.EasingStyle.Back)
            end
        end)
    end
end
minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
restoreBubble.MouseButton1Click:Connect(function() if not rMoved then setMinimized(false) end end)

-- 2-Mode Sliding Pill Bar: Fast Chat (Gemini) | Dev Agent (Antigravity)
local modeBar = Instance.new("Frame", root)
modeBar.Position = UDim2.fromOffset(12, 56)
modeBar.Size = UDim2.new(1, -24, 0, 36)
modeBar.BackgroundColor3 = T.Dark
modeBar.BorderSizePixel = 0
Instance.new("UICorner", modeBar).CornerRadius = UDim.new(0, 11)
local mbInner = Instance.new("Frame", modeBar)
mbInner.Position = UDim2.fromOffset(3, 3)
mbInner.Size = UDim2.new(1, -6, 1, -6)
mbInner.BackgroundTransparency = 1

local modePill = Instance.new("Frame", mbInner)
modePill.Size = UDim2.new(0.5, -2, 1, 0)
modePill.Position = UDim2.new(0, 1, 0, 0)
modePill.BackgroundColor3 = T.Accent2
modePill.BorderSizePixel = 0
modePill.ZIndex = 1
Instance.new("UICorner", modePill).CornerRadius = UDim.new(0, 9)

local btnFast = Instance.new("TextButton", mbInner)
btnFast.Size = UDim2.new(0.5, 0, 1, 0)
btnFast.BackgroundTransparency = 1
btnFast.Font = Enum.Font.GothamBlack
btnFast.TextSize = 12
btnFast.TextColor3 = T.Card
btnFast.Text = "Fast Chat (Gemini)"
btnFast.ZIndex = 2
bindSpring(btnFast, nil, 1.03, 0.95)

local btnDev = Instance.new("TextButton", mbInner)
btnDev.Position = UDim2.new(0.5, 0, 0, 0)
btnDev.Size = UDim2.new(0.5, 0, 1, 0)
btnDev.BackgroundTransparency = 1
btnDev.Font = Enum.Font.GothamBlack
btnDev.TextSize = 12
btnDev.TextColor3 = T.Sub
btnDev.Text = "Dev Agent (Antigravity)"
btnDev.ZIndex = 2
bindSpring(btnDev, nil, 1.03, 0.95)

local sendBtnRef, irStrokeRef
local function syncModeVisual()
    local isFast = (State.Mode == "Fast")
    local modeCol = isFast and T.Accent2 or T.Mint
    btnFast.TextColor3 = isFast and T.Card or T.Sub
    btnDev.TextColor3  = (not isFast) and T.Card or T.Sub
    tw(modePill, 0.30, {
        Position = isFast and UDim2.new(0, 1, 0, 0) or UDim2.new(0.5, 1, 0, 0),
        BackgroundColor3 = modeCol,
    }, Enum.EasingStyle.Back)
    tw(statusDot, 0.22, { BackgroundColor3 = modeCol })
    tw(statusDotGlow, 0.22, { Color = modeCol })
    tw(restoreStroke, 0.22, { Color = modeCol })
    if sendBtnRef then tw(sendBtnRef, 0.22, { BackgroundColor3 = modeCol }) end
    if irStrokeRef then tw(irStrokeRef, 0.22, { Color = isFast and T.Accent or T.Mint }) end
end
btnFast.MouseButton1Click:Connect(function() velvetRipple(btnFast, T.Card); State.Mode = "Fast"; syncModeVisual() end)
btnDev.MouseButton1Click:Connect(function() velvetRipple(btnDev, T.Card); State.Mode = "Dev"; syncModeVisual() end)

-- Collapsible Settings Panel (API Key + Model + Vibe + Theme + Clear)
local settingsPanel = Instance.new("Frame", root)
settingsPanel.Position = UDim2.fromOffset(12, 100)
settingsPanel.Size = UDim2.new(1, -24, 0, 174)
settingsPanel.BackgroundColor3 = T.Card
settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false
settingsPanel.ZIndex = 20
Instance.new("UICorner", settingsPanel).CornerRadius = UDim.new(0, 12)
local spStroke = Instance.new("UIStroke", settingsPanel)
spStroke.Color = T.Accent; spStroke.Transparency = 0.35; spStroke.Thickness = 1.2

local keyLbl = Instance.new("TextLabel", settingsPanel)
keyLbl.Position = UDim2.fromOffset(12, 8)
keyLbl.Size = UDim2.new(1, -24, 0, 14)
keyLbl.BackgroundTransparency = 1
keyLbl.Font = Enum.Font.GothamBold
keyLbl.TextSize = 10
keyLbl.TextColor3 = T.Accent
keyLbl.TextXAlignment = Enum.TextXAlignment.Left
keyLbl.Text = "GEMINI API KEY  |  HIDDEN (Saved locally to KoYoX/ai_key.txt)"
keyLbl.ZIndex = 21

local keyBox = Instance.new("TextBox", settingsPanel)
keyBox.Position = UDim2.fromOffset(12, 26)
keyBox.Size = UDim2.new(1, -90, 0, 28)
keyBox.BackgroundColor3 = T.Dark
keyBox.Font = Enum.Font.Code
keyBox.TextSize = 11
keyBox.TextColor3 = T.Text
keyBox.Text = ""
keyBox.ClearTextOnFocus = true
keyBox.TextTruncate = Enum.TextTruncate.AtEnd
keyBox.ZIndex = 21
Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 8)
local kbPad = Instance.new("UIPadding", keyBox)
kbPad.PaddingLeft = UDim.new(0, 9); kbPad.PaddingRight = UDim.new(0, 9)

local function refreshKeyPlaceholder()
    if State.ApiKey ~= "" then
        keyBox.PlaceholderText = "****************  (Saved - Paste new to replace)"
        keyBox.PlaceholderColor3 = T.Mint
    else
        keyBox.PlaceholderText = "Paste Gemini API key (hidden after save)"
        keyBox.PlaceholderColor3 = T.Dim
    end
end
refreshKeyPlaceholder()

local saveKeyBtn = Instance.new("TextButton", settingsPanel)
saveKeyBtn.AnchorPoint = Vector2.new(1, 0)
saveKeyBtn.Position = UDim2.new(1, -12, 0, 26)
saveKeyBtn.Size = UDim2.fromOffset(62, 28)
saveKeyBtn.BackgroundColor3 = T.Mint
saveKeyBtn.Font = Enum.Font.GothamBlack
saveKeyBtn.TextSize = 10
saveKeyBtn.TextColor3 = T.Card
saveKeyBtn.Text = "Save"
saveKeyBtn.BorderSizePixel = 0
saveKeyBtn.ZIndex = 21
Instance.new("UICorner", saveKeyBtn).CornerRadius = UDim.new(0, 8)
bindSpring(saveKeyBtn, nil, 1.05, 0.92)
saveKeyBtn.MouseButton1Click:Connect(function()
    local pasted = (keyBox.Text or ""):gsub("%s+", "")
    if pasted ~= "" then
        State.ApiKey = pasted
        if writefile then pcall(writefile, KEY_FILE, State.ApiKey) end
        keyBox.Text = ""
        refreshKeyPlaceholder()
        saveKeyBtn.Text = "Saved!"
        task.delay(1.4, function() if State.Alive then saveKeyBtn.Text = "Save" end end)
    end
end)

-- Reusable Animated Dropdown Builder (Never click-to-cycle!)
local activeDropdownClose = nil
local function createDropdown(cfg)
    local open = false
    local currentVal = cfg.initial

    local holder = Instance.new("Frame", settingsPanel)
    holder.Position = cfg.position
    holder.Size = cfg.size
    holder.BackgroundTransparency = 1
    holder.ZIndex = cfg.zIndex or 24

    local trigger = Instance.new("TextButton", holder)
    trigger.Size = UDim2.new(1, 0, 1, 0)
    trigger.BackgroundColor3 = T.Side
    trigger.AutoButtonColor = false
    trigger.BorderSizePixel = 0
    trigger.Text = ""
    trigger.ZIndex = (cfg.zIndex or 24) + 1
    Instance.new("UICorner", trigger).CornerRadius = UDim.new(0, 8)
    local tStroke = Instance.new("UIStroke", trigger)
    tStroke.Color = cfg.getAccent(); tStroke.Transparency = 0.58
    bindSpring(trigger, nil, 1.02, 0.96)

    local lbl = Instance.new("TextLabel", trigger)
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(1, -28, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextColor3 = cfg.getAccent()
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = (cfg.zIndex or 24) + 2

    -- Pure-vector chevron
    local arrow = Instance.new("Frame", trigger)
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -8, 0.5, 0)
    arrow.Size = UDim2.fromOffset(14, 14)
    arrow.BackgroundTransparency = 1
    arrow.ZIndex = (cfg.zIndex or 24) + 2

    local chevL = Instance.new("Frame", arrow)
    chevL.AnchorPoint = Vector2.new(0.5, 0.5); chevL.Position = UDim2.new(0.5, -2.5, 0.5, 0)
    chevL.Size = UDim2.fromOffset(7, 2); chevL.Rotation = 45
    chevL.BackgroundColor3 = T.Sub; chevL.BorderSizePixel = 0; chevL.ZIndex = (cfg.zIndex or 24) + 3
    Instance.new("UICorner", chevL).CornerRadius = UDim.new(1, 0)

    local chevR = Instance.new("Frame", arrow)
    chevR.AnchorPoint = Vector2.new(0.5, 0.5); chevR.Position = UDim2.new(0.5, 2.5, 0.5, 0)
    chevR.Size = UDim2.fromOffset(7, 2); chevR.Rotation = -45
    chevR.BackgroundColor3 = T.Sub; chevR.BorderSizePixel = 0; chevR.ZIndex = (cfg.zIndex or 24) + 3
    Instance.new("UICorner", chevR).CornerRadius = UDim.new(1, 0)

    local rowH = 30
    local fullH = (#cfg.options * rowH) + 8
    local menu = Instance.new("Frame", holder)
    menu.Position = UDim2.new(0, 0, 1, 5)
    menu.Size = UDim2.new(1, 0, 0, 0)
    menu.BackgroundColor3 = T.Dark
    menu.BackgroundTransparency = 0.02
    menu.BorderSizePixel = 0
    menu.ClipsDescendants = true
    menu.Visible = false
    menu.ZIndex = 55
    Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 9)
    local mStroke = Instance.new("UIStroke", menu)
    mStroke.Color = cfg.getAccent(); mStroke.Transparency = 0.30

    local mPad = Instance.new("UIPadding", menu)
    mPad.PaddingTop = UDim.new(0, 4); mPad.PaddingBottom = UDim.new(0, 4)
    mPad.PaddingLeft = UDim.new(0, 4); mPad.PaddingRight = UDim.new(0, 4)
    local mLay = Instance.new("UIListLayout", menu)
    mLay.SortOrder = Enum.SortOrder.LayoutOrder; mLay.Padding = UDim.new(0, 2)

    local optBtns = {}
    local function findLabel(val)
        for _, o in ipairs(cfg.options) do
            if o.value == val then return o.short or o.label end
        end
        return tostring(val)
    end

    local function refreshOptionStyles()
        local ac = cfg.getAccent()
        lbl.Text = cfg.prefix .. findLabel(currentVal)
        lbl.TextColor3 = ac
        tStroke.Color = ac
        mStroke.Color = ac
        trigger.BackgroundColor3 = T.Side
        menu.BackgroundColor3 = T.Dark
        for _, item in ipairs(optBtns) do
            local isSel = (item.value == currentVal)
            item.pill.Visible = isSel
            item.pill.BackgroundColor3 = ac
            item.dot.BackgroundTransparency = isSel and 0 or 0.78
            item.dot.BackgroundColor3 = isSel and ac or T.Dim
            item.btn.BackgroundColor3 = isSel and T.CardHov or T.Dark
            item.btn.BackgroundTransparency = isSel and 0.15 or 1
            item.txt.TextColor3 = isSel and ac or T.Text
        end
    end

    local function closeMenu()
        if not open then return end
        open = false
        if activeDropdownClose == closeMenu then activeDropdownClose = nil end
        tw(arrow, 0.22, { Rotation = 0 })
        tw(chevL, 0.18, { BackgroundColor3 = T.Sub }); tw(chevR, 0.18, { BackgroundColor3 = T.Sub })
        tw(tStroke, 0.18, { Transparency = 0.58 })
        tw(menu, 0.18, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.19, function() if not open and State.Alive then menu.Visible = false end end)
    end

    local function openMenu()
        if open then closeMenu(); return end
        if activeDropdownClose and activeDropdownClose ~= closeMenu then activeDropdownClose() end
        open = true
        activeDropdownClose = closeMenu
        menu.Visible = true
        menu.Size = UDim2.new(1, 0, 0, 0)
        local ac = cfg.getAccent()
        tw(arrow, 0.26, { Rotation = 180 }, Enum.EasingStyle.Back)
        tw(chevL, 0.18, { BackgroundColor3 = ac }); tw(chevR, 0.18, { BackgroundColor3 = ac })
        tw(tStroke, 0.20, { Transparency = 0.12 })
        tw(menu, 0.26, { Size = UDim2.new(1, 0, 0, fullH) })
    end

    for idx, opt in ipairs(cfg.options) do
        local ob = Instance.new("TextButton", menu)
        ob.LayoutOrder = idx; ob.Size = UDim2.new(1, 0, 0, rowH - 2)
        ob.BackgroundColor3 = T.Dark; ob.BackgroundTransparency = 1
        ob.AutoButtonColor = false; ob.BorderSizePixel = 0; ob.Text = ""; ob.ZIndex = 56
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 6)

        local oPill = Instance.new("Frame", ob)
        oPill.AnchorPoint = Vector2.new(0, 0.5); oPill.Position = UDim2.new(0, 3, 0.5, 0)
        oPill.Size = UDim2.fromOffset(3, 14); oPill.BackgroundColor3 = cfg.getAccent()
        oPill.BorderSizePixel = 0; oPill.Visible = false; oPill.ZIndex = 57
        Instance.new("UICorner", oPill).CornerRadius = UDim.new(1, 0)

        local oTxt = Instance.new("TextLabel", ob)
        oTxt.Position = UDim2.fromOffset(12, 0); oTxt.Size = UDim2.new(1, -30, 1, 0)
        oTxt.BackgroundTransparency = 1; oTxt.Font = Enum.Font.GothamSemibold; oTxt.TextSize = 11
        oTxt.TextXAlignment = Enum.TextXAlignment.Left; oTxt.TextTruncate = Enum.TextTruncate.AtEnd
        oTxt.Text = opt.label; oTxt.ZIndex = 57

        local oDot = Instance.new("Frame", ob)
        oDot.AnchorPoint = Vector2.new(1, 0.5); oDot.Position = UDim2.new(1, -9, 0.5, 0)
        oDot.Size = UDim2.fromOffset(6, 6); oDot.BackgroundColor3 = cfg.getAccent()
        oDot.BorderSizePixel = 0; oDot.ZIndex = 57
        Instance.new("UICorner", oDot).CornerRadius = UDim.new(1, 0)

        ob.MouseEnter:Connect(function() tw(ob, 0.12, { BackgroundColor3 = T.CardHov, BackgroundTransparency = 0.10 }) end)
        ob.MouseLeave:Connect(function()
            local isSel = (opt.value == currentVal)
            tw(ob, 0.14, { BackgroundColor3 = isSel and T.CardHov or T.Dark, BackgroundTransparency = isSel and 0.15 or 1 })
        end)
        ob.MouseButton1Click:Connect(function()
            currentVal = opt.value
            refreshOptionStyles()
            cfg.onSelect(opt.value)
            saveUiPrefs()
            closeMenu()
        end)
        table.insert(optBtns, { value = opt.value, btn = ob, txt = oTxt, pill = oPill, dot = oDot })
    end

    trigger.MouseButton1Click:Connect(openMenu)
    refreshOptionStyles()
    onTheme(refreshOptionStyles)
    return closeMenu
end

local applyTheme
createDropdown({
    position = UDim2.fromOffset(12, 62),
    size = UDim2.new(0.5, -16, 0, 28),
    prefix = "Model: ",
    zIndex = 30,
    getAccent = function() return T.Accent end,
    initial = State.Model,
    options = {
        { value = "gemini-3.5-flash-lite", short = "3.5 Flash-Lite", label = "3.5 Flash-Lite  (Best / Fast)" },
        { value = "gemini-3.1-flash-lite", short = "3.1 Flash-Lite", label = "3.1 Flash-Lite  (Backup)" },
        { value = "gemini-4-hydrogen",     short = "4 Hydrogen",     label = "4 Hydrogen  (Auto-Fallback)" },
    },
    onSelect = function(v) State.Model = v end,
})

createDropdown({
    position = UDim2.new(0.5, 4, 0, 62),
    size = UDim2.new(0.5, -16, 0, 28),
    prefix = "Vibe: ",
    zIndex = 30,
    getAccent = function() return T.Accent2 end,
    initial = State.Persona,
    options = {
        { value = "Buddy", short = "Gamer Buddy",    label = "Gamer Buddy" },
        { value = "Coach", short = "Tactical Coach", label = "Tactical Coach" },
        { value = "Dev",   short = "Script Helper",  label = "Script Helper" },
    },
    onSelect = function(v) State.Persona = v end,
})

createDropdown({
    position = UDim2.fromOffset(12, 98),
    size = UDim2.new(1, -24, 0, 28),
    prefix = "Theme: ",
    zIndex = 24,
    getAccent = function() return T.Accent2 end,
    initial = themeKey,
    options = {
        { value = "KuromiVelvet",   short = "Kuromi Velvet",   label = "Kuromi Velvet  (Plum + Lavender + Pink)" },
        { value = "TaroMilk",       short = "Taro Milk Night", label = "Taro Milk Night  (Taro + Mint)" },
        { value = "MidnightSakura", short = "Midnight Sakura", label = "Midnight Sakura  (Dark Plum + Sakura)" },
        { value = "DreamyBerry",    short = "Dreamy Berry",    label = "Dreamy Berry  (Berry + Peach)" },
    },
    onSelect = function(v) if applyTheme then applyTheme(v) end end,
})

local clearBtn = Instance.new("TextButton", settingsPanel)
clearBtn.Position = UDim2.fromOffset(12, 134)
clearBtn.Size = UDim2.new(1, -24, 0, 28)
clearBtn.BackgroundColor3 = Color3.fromRGB(120, 36, 60)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 11
clearBtn.TextColor3 = Color3.new(1, 1, 1)
clearBtn.Text = "Clear Chat History & Reset Memory"
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 21
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 8)
bindSpring(clearBtn, nil, 1.02, 0.96)

local settingsScale = Instance.new("UIScale", settingsPanel)
settingsScale.Scale = 0.94

local function setSettingsOpen(openState)
    State.SettingsOpen = (openState == true)
    if not State.SettingsOpen and activeDropdownClose then activeDropdownClose() end
    tw(gearIcon, 0.28, { Rotation = State.SettingsOpen and 90 or 0 })
    tw(gearBtn, 0.22, { BackgroundColor3 = State.SettingsOpen and T.Accent or T.Card })
    tw(gearHole, 0.22, { BackgroundColor3 = State.SettingsOpen and T.Accent or T.Card })
    for _, gp in ipairs(gearParts) do tw(gp, 0.22, { BackgroundColor3 = State.SettingsOpen and T.Card or T.Accent }) end
    if State.SettingsOpen then
        settingsPanel.Visible = true
        settingsPanel.Position = UDim2.fromOffset(12, 90)
        settingsPanel.BackgroundTransparency = 0.65
        settingsScale.Scale = 0.93
        tw(settingsPanel, 0.24, { Position = UDim2.fromOffset(12, 100), BackgroundTransparency = 0.02 })
        tw(settingsScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
    else
        tw(settingsPanel, 0.18, { Position = UDim2.fromOffset(12, 90), BackgroundTransparency = 0.80 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        tw(settingsScale, 0.18, { Scale = 0.93 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.19, function() if not State.SettingsOpen and State.Alive then settingsPanel.Visible = false end end)
    end
end
gearBtn.MouseButton1Click:Connect(function() setSettingsOpen(not State.SettingsOpen) end)

-- Chat Messages Scroll Area
local chatScroll = Instance.new("ScrollingFrame", root)
chatScroll.Position = UDim2.fromOffset(12, 100)
chatScroll.Size = UDim2.new(1, -24, 1, -176)
chatScroll.BackgroundColor3 = T.Dark
chatScroll.BackgroundTransparency = 0.25
chatScroll.BorderSizePixel = 0
chatScroll.ScrollBarThickness = 4
chatScroll.ScrollBarImageColor3 = T.Accent
chatScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
chatScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", chatScroll).CornerRadius = UDim.new(0, 12)
local csPad = Instance.new("UIPadding", chatScroll)
csPad.PaddingTop = UDim.new(0, 10); csPad.PaddingBottom = UDim.new(0, 10)
csPad.PaddingLeft = UDim.new(0, 10); csPad.PaddingRight = UDim.new(0, 12)
local csLay = Instance.new("UIListLayout", chatScroll)
csLay.SortOrder = Enum.SortOrder.LayoutOrder
csLay.Padding = UDim.new(0, 10)

local msgLabels = {}
local msgBubbles = {}
local msgOrder = 0
local function applyFontSizeToAll()
    for i = #msgLabels, 1, -1 do
        local l = msgLabels[i]
        if l and l.Parent then l.TextSize = State.FontSize else table.remove(msgLabels, i) end
    end
end
fontDownBtn.MouseButton1Click:Connect(function() State.FontSize = math.clamp(State.FontSize - 1, 12, 24); applyFontSizeToAll(); saveUiPrefs() end)
fontUpBtn.MouseButton1Click:Connect(function() State.FontSize = math.clamp(State.FontSize + 1, 12, 24); applyFontSizeToAll(); saveUiPrefs() end)

local function smoothScrollBottom()
    task.defer(function()
        if chatScroll and chatScroll.Parent then
            tw(chatScroll, 0.24, { CanvasPosition = Vector2.new(0, math.max(0, csLay.AbsoluteContentSize.Y)) })
        end
    end)
end

local function nowTimeStr() return os.date("%H:%M:%S") end

local function pushMessage(sender, text, accentCol, metaText)
    msgOrder = msgOrder + 1
    local isUser = (sender == "user")
    local row = Instance.new("Frame", chatScroll)
    row.LayoutOrder = msgOrder
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundTransparency = 1

    local targetBgTrans = isUser and 0.08 or 0.03
    local bubble = Instance.new("Frame", row)
    bubble.Size = UDim2.new(0.88, 0, 0, 0)
    bubble.AutomaticSize = Enum.AutomaticSize.Y
    bubble.AnchorPoint = Vector2.new(isUser and 1 or 0, 0)
    bubble.Position = UDim2.new(isUser and 1 or 0, isUser and 26 or -26, 0, 0)
    bubble.BackgroundColor3 = isUser and T.UserBub or T.Card
    bubble.BackgroundTransparency = 1
    bubble.BorderSizePixel = 0
    Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 12)

    local bScale = Instance.new("UIScale", bubble)
    bScale.Scale = 0.90

    local bStroke = Instance.new("UIStroke", bubble)
    bStroke.Color = accentCol or (isUser and T.Accent2 or T.Accent)
    bStroke.Transparency = 1

    local bp = Instance.new("UIPadding", bubble)
    bp.PaddingTop = UDim.new(0, 9); bp.PaddingBottom = UDim.new(0, 7)
    bp.PaddingLeft = UDim.new(0, 12); bp.PaddingRight = UDim.new(0, 12)

    local bLay = Instance.new("UIListLayout", bubble)
    bLay.SortOrder = Enum.SortOrder.LayoutOrder; bLay.Padding = UDim.new(0, 4)

    local lbl = Instance.new("TextLabel", bubble)
    lbl.LayoutOrder = 1
    lbl.Size = UDim2.new(1, 0, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = State.FontSize
    lbl.LineHeight = 1.18
    lbl.TextColor3 = T.Text
    lbl.TextTransparency = 1
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = tostring(text)
    table.insert(msgLabels, lbl)

    local metaLbl = Instance.new("TextLabel", bubble)
    metaLbl.LayoutOrder = 2
    metaLbl.Size = UDim2.new(1, 0, 0, 13)
    metaLbl.BackgroundTransparency = 1
    metaLbl.Font = Enum.Font.Gotham
    metaLbl.TextSize = 10
    metaLbl.TextColor3 = isUser and T.Accent2 or T.Sub
    metaLbl.TextTransparency = 1
    metaLbl.TextXAlignment = isUser and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    metaLbl.Text = metaText or ((isUser and "You  |  " or "KoYoX AI  |  ") .. nowTimeStr())

    table.insert(msgBubbles, { bub = bubble, isUser = isUser, stroke = bStroke })

    tw(bubble, 0.28, { Position = UDim2.fromScale(isUser and 1 or 0, 0), BackgroundTransparency = targetBgTrans })
    tw(bScale, 0.30, { Scale = 1 }, Enum.EasingStyle.Back)
    tw(bStroke, 0.30, { Transparency = 0.50 })
    tw(lbl, 0.24, { TextTransparency = 0 })
    tw(metaLbl, 0.28, { TextTransparency = 0.15 })

    smoothScrollBottom()
    return lbl, row, bStroke, metaLbl
end

clearBtn.MouseButton1Click:Connect(function()
    State.PrevInteractionId = nil
    table.clear(msgLabels)
    table.clear(msgBubbles)
    for _, ch in ipairs(chatScroll:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end
    pushMessage("ai", "Memory cleared! Ready to chat or help you code.", T.Accent)
    setSettingsOpen(false)
end)

-- Input Bar at Bottom
local inputRow = Instance.new("Frame", root)
inputRow.Position = UDim2.new(0, 12, 1, -68)
inputRow.Size = UDim2.new(1, -24, 0, 42)
inputRow.BackgroundColor3 = T.Side
inputRow.BorderSizePixel = 0
Instance.new("UICorner", inputRow).CornerRadius = UDim.new(0, 11)
local irStroke = Instance.new("UIStroke", inputRow)
irStroke.Color = T.Accent; irStroke.Transparency = 0.45; irStroke.Thickness = 1.2
irStrokeRef = irStroke

local inputBox = Instance.new("TextBox", inputRow)
inputBox.Position = UDim2.fromOffset(12, 0)
inputBox.Size = UDim2.new(1, -90, 1, 0)
inputBox.BackgroundTransparency = 1
inputBox.Font = Enum.Font.GothamMedium
inputBox.TextSize = 14
inputBox.TextColor3 = T.Text
inputBox.PlaceholderText = "Talk to KoYoX AI or give a dev command..."
inputBox.PlaceholderColor3 = T.Dim
inputBox.Text = ""
inputBox.TextXAlignment = Enum.TextXAlignment.Left
inputBox.ClearTextOnFocus = false

inputBox.Focused:Connect(function()
    tw(irStroke, 0.20, { Transparency = 0.08, Thickness = 1.8 })
    tw(inputRow, 0.20, { BackgroundColor3 = T.Card })
end)
inputBox.FocusLost:Connect(function()
    tw(irStroke, 0.22, { Transparency = 0.45, Thickness = 1.2 })
    tw(inputRow, 0.22, { BackgroundColor3 = T.Side })
end)

local sendBtn = Instance.new("TextButton", inputRow)
sendBtn.AnchorPoint = Vector2.new(1, 0.5)
sendBtn.Position = UDim2.new(1, -5, 0.5, 0)
sendBtn.Size = UDim2.fromOffset(68, 32)
sendBtn.BackgroundColor3 = T.Accent2
sendBtn.Font = Enum.Font.GothamBlack
sendBtn.TextSize = 12
sendBtn.TextColor3 = T.Card
sendBtn.Text = "Send"
sendBtn.AutoButtonColor = false
sendBtn.BorderSizePixel = 0
Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 9)
bindSpring(sendBtn, nil, 1.07, 0.90)
sendBtnRef = sendBtn

local footerLbl = Instance.new("TextLabel", root)
footerLbl.Position = UDim2.new(0, 14, 1, -22)
footerLbl.Size = UDim2.new(1, -44, 0, 16)
footerLbl.BackgroundTransparency = 1
footerLbl.Font = Enum.Font.Gotham
footerLbl.TextSize = 10
footerLbl.TextColor3 = T.Dim
footerLbl.TextXAlignment = Enum.TextXAlignment.Left
footerLbl.Text = "[F6] Hide  |  [A-/A+] Font Size  |  Drag corner/edges to resize"

-- Interactive Drag-to-Resize (Pure-Vector Corner Grip + Right/Bottom Edges)
local resizeGrip = Instance.new("TextButton", root)
resizeGrip.Name = "ResizeCorner"
resizeGrip.AnchorPoint = Vector2.new(1, 1)
resizeGrip.Position = UDim2.new(1, -3, 1, -3)
resizeGrip.Size = UDim2.fromOffset(22, 22)
resizeGrip.BackgroundTransparency = 1
resizeGrip.Text = ""
resizeGrip.AutoButtonColor = false
resizeGrip.ZIndex = 30

local gripBar1 = Instance.new("Frame", resizeGrip)
gripBar1.AnchorPoint = Vector2.new(0.5, 0.5); gripBar1.Position = UDim2.new(0.5, 2, 0.5, 2)
gripBar1.Size = UDim2.fromOffset(11, 2); gripBar1.Rotation = -45
gripBar1.BackgroundColor3 = T.Accent2; gripBar1.BackgroundTransparency = 0.25; gripBar1.BorderSizePixel = 0; gripBar1.ZIndex = 31
Instance.new("UICorner", gripBar1).CornerRadius = UDim.new(1, 0)

local gripBar2 = Instance.new("Frame", resizeGrip)
gripBar2.AnchorPoint = Vector2.new(0.5, 0.5); gripBar2.Position = UDim2.new(0.5, 5, 0.5, 5)
gripBar2.Size = UDim2.fromOffset(6, 2); gripBar2.Rotation = -45
gripBar2.BackgroundColor3 = T.Accent; gripBar2.BackgroundTransparency = 0.25; gripBar2.BorderSizePixel = 0; gripBar2.ZIndex = 31
Instance.new("UICorner", gripBar2).CornerRadius = UDim.new(1, 0)

local resizeRight = Instance.new("TextButton", root)
resizeRight.AnchorPoint = Vector2.new(1, 0); resizeRight.Position = UDim2.new(1, 0, 0, 48)
resizeRight.Size = UDim2.new(0, 7, 1, -72); resizeRight.BackgroundTransparency = 1; resizeRight.Text = ""; resizeRight.AutoButtonColor = false; resizeRight.ZIndex = 25

local resizeBottom = Instance.new("TextButton", root)
resizeBottom.AnchorPoint = Vector2.new(0, 1); resizeBottom.Position = UDim2.new(0, 12, 1, 0)
resizeBottom.Size = UDim2.new(1, -36, 0, 7); resizeBottom.BackgroundTransparency = 1; resizeBottom.Text = ""; resizeBottom.AutoButtonColor = false; resizeBottom.ZIndex = 25

do
    local rMode, rStartMouse, rStartSize = nil, nil, nil
    local function beginResize(mode, inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            rMode = mode; rStartMouse = inp.Position; rStartSize = Vector2.new(root.AbsoluteSize.X, root.AbsoluteSize.Y)
        end
    end
    resizeGrip.MouseEnter:Connect(function() tw(gripBar1, 0.12, { BackgroundTransparency = 0 }); tw(gripBar2, 0.12, { BackgroundTransparency = 0 }) end)
    resizeGrip.MouseLeave:Connect(function() if not rMode then tw(gripBar1, 0.12, { BackgroundTransparency = 0.25 }); tw(gripBar2, 0.12, { BackgroundTransparency = 0.25 }) end end)
    resizeGrip.InputBegan:Connect(function(inp) beginResize("both", inp) end)
    resizeRight.InputBegan:Connect(function(inp) beginResize("right", inp) end)
    resizeBottom.InputBegan:Connect(function(inp) beginResize("bottom", inp) end)

    Conns.resizeMove = UserInputService.InputChanged:Connect(function(inp)
        if not rMode or inp.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local delta = inp.Position - rStartMouse
        local curCam = workspace.CurrentCamera
        local curVp = curCam and curCam.ViewportSize or Vector2.new(1280, 720)
        local maxW = math.max(MIN_W, math.min(960, math.floor(curVp.X) - 40))
        local maxH = math.max(MIN_H, math.min(860, math.floor(curVp.Y) - 40))
        local newW = (rMode == "both" or rMode == "right") and math.clamp(math.floor(rStartSize.X + delta.X), MIN_W, maxW) or rStartSize.X
        local newH = (rMode == "both" or rMode == "bottom") and math.clamp(math.floor(rStartSize.Y + delta.Y), MIN_H, maxH) or rStartSize.Y
        root.Size = UDim2.fromOffset(newW, newH)
        State.WinW = newW; State.WinH = newH
    end)
    Conns.resizeEnd = UserInputService.InputEnded:Connect(function(inp)
        if rMode and inp.UserInputType == Enum.UserInputType.MouseButton1 then
            rMode = nil; saveUiPrefs()
        end
    end)
end

-- Live Theme Switcher (Syncs entire AI Window + KoYoX/theme.txt!)
applyTheme = function(key)
    local src = Themes[key]
    if not src then return end
    themeKey = key
    for k, v in pairs(src) do T[k] = v end
    saveThemeKey(key)

    rootBgGrad.Color = ColorSequence.new(T.Side, T.Glass)
    tw(titleLbl, 0.25, { TextColor3 = T.Text })
    tw(fontDownBtn, 0.25, { BackgroundColor3 = T.Card, TextColor3 = T.Sub })
    tw(fontUpBtn, 0.25, { BackgroundColor3 = T.Card, TextColor3 = T.Sub })
    tw(eyeBtn, 0.25, { BackgroundColor3 = T.Dark })
    tw(gearBtn, 0.25, { BackgroundColor3 = State.SettingsOpen and T.Accent or T.Card })
    tw(gearHole, 0.25, { BackgroundColor3 = State.SettingsOpen and T.Accent or T.Card })
    for _, gp in ipairs(gearParts) do tw(gp, 0.25, { BackgroundColor3 = State.SettingsOpen and T.Card or T.Accent }) end
    tw(minBtn, 0.25, { BackgroundColor3 = T.Card }); tw(minBar, 0.25, { BackgroundColor3 = T.Text })
    tw(closeBtn, 0.25, { BackgroundColor3 = T.Card }); tw(closeX1, 0.25, { BackgroundColor3 = T.Rose }); tw(closeX2, 0.25, { BackgroundColor3 = T.Rose })
    tw(restoreBubble, 0.25, { BackgroundColor3 = T.Side })
    tw(modeBar, 0.25, { BackgroundColor3 = T.Dark })
    tw(settingsPanel, 0.25, { BackgroundColor3 = T.Card }); tw(spStroke, 0.25, { Color = T.Accent })
    tw(keyLbl, 0.25, { TextColor3 = T.Accent }); tw(keyBox, 0.25, { BackgroundColor3 = T.Dark, TextColor3 = T.Text })
    tw(saveKeyBtn, 0.25, { BackgroundColor3 = T.Mint, TextColor3 = T.Card })
    tw(chatScroll, 0.25, { BackgroundColor3 = T.Dark }); chatScroll.ScrollBarImageColor3 = T.Accent
    tw(inputRow, 0.25, { BackgroundColor3 = T.Side }); tw(inputBox, 0.25, { TextColor3 = T.Text })
    tw(sendBtn, 0.25, { TextColor3 = T.Card })
    tw(gripBar1, 0.25, { BackgroundColor3 = T.Accent2 }); tw(gripBar2, 0.25, { BackgroundColor3 = T.Accent })
    syncBorderGrad()
    syncEyeVisual()
    syncModeVisual()
    for _, mb in ipairs(msgBubbles) do
        if mb.bub and mb.bub.Parent then
            tw(mb.bub, 0.25, { BackgroundColor3 = mb.isUser and T.UserBub or T.Card })
        end
    end
    for _, fn in ipairs(ThemeListeners) do pcall(fn) end
end

-- UTF-8 Safe Streaming Reveal + Live Latency Thinking Animation
local function streamRevealText(lbl, fullText)
    local s = tostring(fullText or "")
    local okLen, charCount = pcall(utf8.len, s)
    if not okLen or type(charCount) ~= "number" or charCount <= 18 then
        lbl.Text = s; smoothScrollBottom(); return
    end
    local steps = math.clamp(math.floor(charCount / 6), 10, 28)
    local charsPerStep = math.max(1, math.ceil(charCount / steps))
    local cur = 0
    while cur < charCount and State.Alive and lbl and lbl.Parent do
        cur = math.min(charCount, cur + charsPerStep)
        local bytePos = utf8.offset(s, cur + 1)
        lbl.Text = bytePos and string.sub(s, 1, bytePos - 1) or s
        if chatScroll and chatScroll.Parent then
            chatScroll.CanvasPosition = Vector2.new(0, math.max(0, csLay.AbsoluteContentSize.Y))
        end
        task.wait(0.022)
    end
    if lbl and lbl.Parent then lbl.Text = s end
    smoothScrollBottom()
end

local function startThinkingAnim(lbl, bStroke, metaLbl, prefix, tagLabel)
    local active = true
    local tStart = os.clock()
    local startStamp = nowTimeStr()
    local frames = { prefix .. " .", prefix .. " ..", prefix .. " ..." }
    local btnFrames = { ".", "..", "..." }
    local idx = 1
    task.spawn(function()
        while active and State.Alive and lbl and lbl.Parent do
            local elapsed = os.clock() - tStart
            lbl.Text = frames[idx]
            sendBtn.Text = btnFrames[idx]
            if metaLbl and metaLbl.Parent then
                metaLbl.Text = string.format("%s  |  %s  |  %.1fs...", tagLabel, startStamp, elapsed)
                metaLbl.TextColor3 = (elapsed > 15) and T.Yellow or T.Accent
            end
            if bStroke and bStroke.Parent then
                tw(bStroke, 0.24, { Transparency = (idx % 2 == 1) and 0.12 or 0.68 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            end
            idx = (idx % #frames) + 1
            task.wait(0.25)
        end
    end)
    return function(okResult)
        active = false
        local elapsed = os.clock() - tStart
        if metaLbl and metaLbl.Parent then
            metaLbl.Text = string.format("%s  |  %s  |  %.1fs", tagLabel, nowTimeStr(), elapsed)
            if not okResult then metaLbl.TextColor3 = T.Rose
            elseif elapsed <= 3.5 then metaLbl.TextColor3 = T.Mint
            elseif elapsed <= 12.0 then metaLbl.TextColor3 = T.Accent
            else metaLbl.TextColor3 = T.Yellow end
        end
        if bStroke and bStroke.Parent then tw(bStroke, 0.25, { Transparency = 0.50 }) end
    end
end

local function submitCurrentPrompt()
    if State.Busy then return end
    local text = (inputBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    inputBox.Text = ""
    State.Busy = true

    pushMessage("user", text)

    if State.Mode == "Fast" then
        local tag = "Fast Chat"
        local thinkingLbl, _, bStroke, metaLbl = pushMessage("ai", "Thinking .", T.Accent2, tag .. "  |  " .. nowTimeStr() .. "  |  0.0s...")
        local stopAnim = startThinkingAnim(thinkingLbl, bStroke, metaLbl, "Thinking", tag)
        task.spawn(function()
            local ok, reply = sendGeminiFastChat(text)
            stopAnim(ok)
            if State.Alive then
                State.Busy = false
                sendBtn.Text = "Send"
                streamRevealText(thinkingLbl, ok and reply or ("[Error] " .. tostring(reply)))
            end
        end)
    else
        local tag = "Dev Agent"
        local thinkingLbl, _, bStroke, metaLbl = pushMessage("ai", "Antigravity working .", T.Mint, tag .. "  |  " .. nowTimeStr() .. "  |  0.0s...")
        local stopAnim = startThinkingAnim(thinkingLbl, bStroke, metaLbl, "Antigravity working", tag)
        sendAntigravityDevPrompt(text, function(ok, reply)
            stopAnim(ok)
            if State.Alive then
                State.Busy = false
                sendBtn.Text = "Send"
                task.spawn(function()
                    streamRevealText(thinkingLbl, ok and reply or ("[Error] " .. tostring(reply)))
                end)
            end
        end)
    end
end

sendBtn.MouseButton1Click:Connect(function() velvetRipple(sendBtn, T.Card); submitCurrentPrompt() end)
inputBox.FocusLost:Connect(function(enterPressed) if enterPressed then submitCurrentPrompt() end end)

-- Hotkey [F6]: Smooth Spring Hide/Show
Conns.hotkey = UserInputService.InputBegan:Connect(function(inp, gp)
    if gp or not State.Alive then return end
    if inp.KeyCode == Enum.KeyCode.F6 then
        State.Visible = not State.Visible
        if State.Minimized then
            if State.Visible then
                restoreBubble.Visible = true
                restoreScale.Scale = 0
                tw(restoreScale, 0.30, { Scale = 1 }, Enum.EasingStyle.Back)
            else
                tw(restoreScale, 0.18, { Scale = 0 })
                task.delay(0.18, function() if not State.Visible and State.Alive then restoreBubble.Visible = false end end)
            end
        elseif State.Visible then
            root.Visible = true
            rootScale.Scale = 0.84
            tw(rootScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
        else
            tw(rootScale, 0.20, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
            task.delay(0.20, function() if not State.Visible and State.Alive then root.Visible = false end end)
        end
    end
end)

pushMessage("ai", "KoYoX AI v2.0 Velvet is online! Switch between Fast Chat (Gemini 1-2s banter) and Dev Agent (Antigravity code tasks), or click the Gear icon to pick Model, Vibe, Theme, or API Key.", T.Accent2)
