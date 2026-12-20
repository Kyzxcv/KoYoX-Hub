-- KoYoX AI Companion v1.0 · Hybrid Fast Chat (Gemini) + Dev Agent (Antigravity)
-- Hotkey: [F6] = Smooth Hide/Show AI Chat | 100% English UI · Replies in User's Language
-- Zero external libraries · Fluid Spring Obsidian Glass UI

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
local INBOX_FILE  = "AntigravityBridge/ai_inbox.json"
local OUTBOX_FILE = "AntigravityBridge/ai_outbox.json"

local State = {
    Alive = true,
    Visible = true,
    Minimized = false,
    SettingsOpen = false,
    Mode = "Fast",                 -- "Fast" (Gemini API) | "Dev" (Antigravity Agent)
    Model = "gemini-3.5-flash-lite",
    Persona = "Buddy",             -- "Buddy" | "Coach" | "Dev"
    GameEye = true,                -- Attach live game context snapshot
    Busy = false,
    ApiKey = "",
    PrevInteractionId = nil,
    LastDevReqId = "",
    FontSize = 15,
    WinW = 480,
    WinH = 560,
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
            if type(cfg.WinW) == "number" then State.WinW = math.clamp(math.floor(cfg.WinW), 400, 960) end
            if type(cfg.WinH) == "number" then State.WinH = math.clamp(math.floor(cfg.WinH), 380, 860) end
            if cfg.Model == "gemini-3.5-flash-lite" or cfg.Model == "gemini-3.1-flash-lite" or cfg.Model == "gemini-4-hydrogen" then State.Model = cfg.Model end
            if cfg.Persona == "Buddy" or cfg.Persona == "Coach" or cfg.Persona == "Dev" then State.Persona = cfg.Persona end
        end
    end
end

local PERSONAS = {
    Buddy = "You are KoYoX AI, a witty, fun, chill Roblox gaming buddy inside the player's HUD. Reply concisely (1-4 short sentences) in the SAME language the user writes in (Thai or English). React playfully to the live game context when relevant.",
    Coach = "You are KoYoX Tactical Coach inside the player's Roblox HUD. Give sharp, concise tactical advice (1-4 short sentences) based on the live game context in the same language the user writes in.",
    Dev   = "You are KoYoX Luau Assistant inside the player's Roblox HUD. Give concise, accurate Roblox Luau scripting and reverse-engineering help in the same language the user writes in.",
}

-- Load saved Gemini API key locally (never hardcoded!)
if readfile and isfile and isfile(KEY_FILE) then
    local okK, k = pcall(readfile, KEY_FILE)
    if okK and type(k) == "string" then
        State.ApiKey = k:gsub("%s+", "")
    end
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
    -- Spin and Hide live state awareness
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

-- ==========================================
-- Gemini Interactions REST API (v1/interactions)
-- ==========================================
local function getHttpReqFn()
    return (env and (env.request or env.http_request or (env.syn and env.syn.request)))
        or request or http_request or (http and http.request)
end

local function extractTextFromInteraction(data)
    if type(data) ~= "table" then return nil end
    local chunks = {}

    local function collectContent(node)
        if type(node) ~= "table" then return end
        if type(node.text) == "string" and node.text ~= "" then
            table.insert(chunks, node.text)
        end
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
        if txt and txt ~= "" then
            return true, code, txt
        end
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

    -- Auto-fallback on temporary 503 (high demand) / 429 (rate limit) / timeout
    if code == 503 or code == 429 or code == 0 then
        local fallbacks = (State.Model == "gemini-3.5-flash-lite")
            and { "gemini-3.1-flash-lite" }
            or { "gemini-3.5-flash-lite", "gemini-3.1-flash-lite" }
        for _, fb in ipairs(fallbacks) do
            if fb ~= State.Model then
                State.PrevInteractionId = nil
                local ok2, _, res2 = callGeminiModel(reqFn, fb, inputStr)
                if ok2 then
                    return true, res2
                end
            end
        end
    end
    return false, res
end

-- ==========================================
-- Antigravity Dev Mode (File Bridge Inbox/Outbox · 0 Token at Idle)
-- ==========================================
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

-- ==========================================
-- Fluid Obsidian Glass UI (Zero External Lib)
-- ==========================================
local okGh, gh = pcall(function() return env and env.gethui and env.gethui() end)
local guiParent = (okGh and gh) or LocalPlayer:WaitForChild("PlayerGui")

local oldGui = guiParent:FindFirstChild("KoYoX_AI_Companion_UI")
if oldGui then pcall(function() oldGui:Destroy() end) end

local Conns = {}
local isClosing = false

local sg = Instance.new("ScreenGui")
sg.Name = "KoYoX_AI_Companion_UI"
sg.IgnoreGuiInset = true
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.DisplayOrder = 100050
sg.Parent = guiParent

local root, rootScale, miniPill

local function bindSpring(btn, scObj, hS, pS)
    local sc = scObj or btn:FindFirstChildOfClass("UIScale")
    if not sc then sc = Instance.new("UIScale"); sc.Scale = 1; sc.Parent = btn end
    local hovering = false
    btn.MouseEnter:Connect(function()
        hovering = true
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = hS or 1.05 }):Play()
    end)
    btn.MouseLeave:Connect(function()
        hovering = false
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
    end)
    btn.MouseButton1Down:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = pS or 0.94 }):Play()
    end)
    btn.MouseButton1Up:Connect(function()
        TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hovering and (hS or 1.05) or 1.0 }):Play()
    end)
    return sc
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
    TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
    TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
    task.delay(0.19, clean)
end
if env then env.__KOYOX_AI_SHUTDOWN = shutdown end

local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
local MIN_W, MIN_H = 400, 380
local MAX_W = math.max(MIN_W, math.min(960, math.floor(vp.X) - 40))
local MAX_H = math.max(MIN_H, math.min(860, math.floor(vp.Y) - 40))
local WIN_W = math.clamp(State.WinW, MIN_W, MAX_W)
local WIN_H = math.clamp(State.WinH, MIN_H, MAX_H)

root = Instance.new("Frame", sg)
root.Name = "AIWindow"
root.Size = UDim2.fromOffset(WIN_W, WIN_H)
root.Position = UDim2.new(1, -(WIN_W + 24), 0.5, -math.floor(WIN_H * 0.5) + 14)
root.BackgroundColor3 = Color3.fromRGB(11, 13, 22)
root.BackgroundTransparency = 0.04
root.BorderSizePixel = 0
root.ClipsDescendants = true
root.Active = true
Instance.new("UICorner", root).CornerRadius = UDim.new(0, 14)

rootScale = Instance.new("UIScale", root)
rootScale.Scale = 0.88
TweenService:Create(rootScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
TweenService:Create(root, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Position = UDim2.new(1, -(WIN_W + 24), 0.5, -math.floor(WIN_H * 0.5)),
}):Play()

local rStroke = Instance.new("UIStroke", root)
rStroke.Color = Color3.fromRGB(148, 163, 184)
rStroke.Transparency = 0.78
rStroke.Thickness = 1.2

-- Entrance neon border flash
rStroke.Color = Color3.fromRGB(168, 85, 247)
rStroke.Transparency = 0.25
TweenService:Create(rStroke, TweenInfo.new(0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
    Color = Color3.fromRGB(148, 163, 184),
    Transparency = 0.78,
}):Play()

local topStripe = Instance.new("Frame", root)
topStripe.Size = UDim2.new(1, 0, 0, 3)
topStripe.BorderSizePixel = 0
topStripe.BackgroundColor3 = Color3.new(1, 1, 1)
local stripeGrad = Instance.new("UIGradient", topStripe)
stripeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.0, Color3.fromRGB(56, 189, 248)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 85, 247)),
    ColorSequenceKeypoint.new(1.0, Color3.fromRGB(52, 211, 153)),
})

-- Header Bar (44px, Draggable)
local header = Instance.new("Frame", root)
header.Position = UDim2.fromOffset(0, 3)
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(16, 19, 31)
header.BorderSizePixel = 0

local brandX = 12
do
    local assetFn = env and (env.getcustomasset or env.getsynasset)
    if type(assetFn) == "function" and isfile then
        for _, lp in ipairs({ "KoYoX/koyox_logo.png", "KoYoX/ShinobiOrigins/koyox_logo.png" }) do
            if isfile(lp) then
                local okU, u = pcall(assetFn, lp)
                if okU and type(u) == "string" and u ~= "" then
                    local img = Instance.new("ImageLabel", header)
                    img.Position = UDim2.fromOffset(10, 7)
                    img.Size = UDim2.fromOffset(48, 28)
                    img.BackgroundTransparency = 1
                    img.Image = u
                    img.ScaleType = Enum.ScaleType.Fit
                    brandX = 64
                    break
                end
            end
        end
    end
end

local statusDot = Instance.new("Frame", header)
statusDot.AnchorPoint = Vector2.new(0, 0.5)
statusDot.Position = UDim2.new(0, brandX, 0.5, 0)
statusDot.Size = UDim2.fromOffset(8, 8)
statusDot.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
statusDot.BorderSizePixel = 0
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)
local statusDotGlow = Instance.new("UIStroke", statusDot)
statusDotGlow.Color = Color3.fromRGB(56, 189, 248)
statusDotGlow.Thickness = 2
statusDotGlow.Transparency = 0.55

local titleLbl = Instance.new("TextLabel", header)
titleLbl.BackgroundTransparency = 1
titleLbl.Position = UDim2.fromOffset(brandX + 14, 11)
titleLbl.Size = UDim2.fromOffset(92, 20)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.TextSize = 13
titleLbl.TextColor3 = Color3.fromRGB(244, 246, 255)
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Text = "KOYOX AI"

local animClock = 0
Conns.anim = RunService.RenderStepped:Connect(function(dt)
    if not State.Alive then return end
    animClock = animClock + dt
    if root.Visible then
        stripeGrad.Offset = Vector2.new(((stripeGrad.Offset.X + dt * 0.45 + 1) % 2) - 1, 0)
        local speed = State.Busy and 7.5 or 2.6
        local pulse = 0.5 + 0.5 * math.sin(animClock * speed)
        statusDotGlow.Transparency = 0.20 + pulse * 0.65
        statusDotGlow.Thickness = State.Busy and (1.8 + pulse * 2.0) or (1.2 + pulse * 1.1)
        if State.Busy then
            rStroke.Transparency = 0.30 + pulse * 0.40
        end
    end
end)

local fontDownBtn = Instance.new("TextButton", header)
fontDownBtn.AnchorPoint = Vector2.new(1, 0.5)
fontDownBtn.Position = UDim2.new(1, -196, 0.5, 0)
fontDownBtn.Size = UDim2.fromOffset(26, 22)
fontDownBtn.BackgroundColor3 = Color3.fromRGB(30, 35, 52)
fontDownBtn.Font = Enum.Font.GothamBold
fontDownBtn.TextSize = 10
fontDownBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
fontDownBtn.Text = "A-"
fontDownBtn.AutoButtonColor = false
fontDownBtn.BorderSizePixel = 0
Instance.new("UICorner", fontDownBtn).CornerRadius = UDim.new(0, 6)
bindSpring(fontDownBtn, nil, 1.08, 0.90)

local fontUpBtn = Instance.new("TextButton", header)
fontUpBtn.AnchorPoint = Vector2.new(1, 0.5)
fontUpBtn.Position = UDim2.new(1, -166, 0.5, 0)
fontUpBtn.Size = UDim2.fromOffset(26, 22)
fontUpBtn.BackgroundColor3 = Color3.fromRGB(30, 35, 52)
fontUpBtn.Font = Enum.Font.GothamBold
fontUpBtn.TextSize = 10
fontUpBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
fontUpBtn.Text = "A+"
fontUpBtn.AutoButtonColor = false
fontUpBtn.BorderSizePixel = 0
Instance.new("UICorner", fontUpBtn).CornerRadius = UDim.new(0, 6)
bindSpring(fontUpBtn, nil, 1.08, 0.90)

local eyeBtn = Instance.new("TextButton", header)
eyeBtn.AnchorPoint = Vector2.new(1, 0.5)
eyeBtn.Position = UDim2.new(1, -92, 0.5, 0)
eyeBtn.Size = UDim2.fromOffset(68, 22)
eyeBtn.BackgroundColor3 = Color3.fromRGB(20, 48, 42)
eyeBtn.Text = ""
eyeBtn.AutoButtonColor = false
eyeBtn.BorderSizePixel = 0
Instance.new("UICorner", eyeBtn).CornerRadius = UDim.new(1, 0)
bindSpring(eyeBtn, nil, 1.06, 0.92)

local eyeDot = Instance.new("Frame", eyeBtn)
eyeDot.AnchorPoint = Vector2.new(0, 0.5)
eyeDot.Position = UDim2.new(0, 8, 0.5, 0)
eyeDot.Size = UDim2.fromOffset(6, 6)
eyeDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
eyeDot.BorderSizePixel = 0
Instance.new("UICorner", eyeDot).CornerRadius = UDim.new(1, 0)

local eyeTxt = Instance.new("TextLabel", eyeBtn)
eyeTxt.Position = UDim2.fromOffset(18, 0)
eyeTxt.Size = UDim2.new(1, -22, 1, 0)
eyeTxt.BackgroundTransparency = 1
eyeTxt.Font = Enum.Font.GothamBold
eyeTxt.TextSize = 9
eyeTxt.TextColor3 = Color3.fromRGB(52, 211, 153)
eyeTxt.TextXAlignment = Enum.TextXAlignment.Left
eyeTxt.Text = "EYE: ON"

eyeBtn.MouseButton1Click:Connect(function()
    State.GameEye = not State.GameEye
    eyeTxt.Text = State.GameEye and "EYE: ON" or "EYE: OFF"
    TweenService:Create(eyeBtn, TweenInfo.new(0.15), {
        BackgroundColor3 = State.GameEye and Color3.fromRGB(20, 48, 42) or Color3.fromRGB(36, 40, 56),
    }):Play()
    TweenService:Create(eyeTxt, TweenInfo.new(0.15), {
        TextColor3 = State.GameEye and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(148, 163, 184),
    }):Play()
    TweenService:Create(eyeDot, TweenInfo.new(0.15), {
        BackgroundColor3 = State.GameEye and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(100, 116, 139),
    }):Play()
end)

local gearBtn = Instance.new("TextButton", header)
gearBtn.AnchorPoint = Vector2.new(1, 0.5)
gearBtn.Position = UDim2.new(1, -64, 0.5, 0)
gearBtn.Size = UDim2.fromOffset(22, 22)
gearBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 54)
gearBtn.Text = ""
gearBtn.AutoButtonColor = false
gearBtn.BorderSizePixel = 0
Instance.new("UICorner", gearBtn).CornerRadius = UDim.new(0, 6)
bindSpring(gearBtn, nil, 1.08, 0.90)

-- Crisp pure-vector gear icon (no missing Unicode glyph!)
local gearIcon = Instance.new("Frame", gearBtn)
gearIcon.AnchorPoint = Vector2.new(0.5, 0.5)
gearIcon.Position = UDim2.fromScale(0.5, 0.5)
gearIcon.Size = UDim2.fromOffset(14, 14)
gearIcon.BackgroundTransparency = 1
for _, ang in ipairs({ 0, 45, 90, 135 }) do
    local tooth = Instance.new("Frame", gearIcon)
    tooth.AnchorPoint = Vector2.new(0.5, 0.5)
    tooth.Position = UDim2.fromScale(0.5, 0.5)
    tooth.Size = UDim2.fromOffset(2, 12)
    tooth.Rotation = ang
    tooth.BackgroundColor3 = Color3.fromRGB(203, 213, 225)
    tooth.BorderSizePixel = 0
    Instance.new("UICorner", tooth).CornerRadius = UDim.new(1, 0)
end
local gearCore = Instance.new("Frame", gearIcon)
gearCore.AnchorPoint = Vector2.new(0.5, 0.5)
gearCore.Position = UDim2.fromScale(0.5, 0.5)
gearCore.Size = UDim2.fromOffset(8, 8)
gearCore.BackgroundColor3 = Color3.fromRGB(203, 213, 225)
gearCore.BorderSizePixel = 0
gearCore.ZIndex = 2
Instance.new("UICorner", gearCore).CornerRadius = UDim.new(1, 0)
local gearHole = Instance.new("Frame", gearCore)
gearHole.AnchorPoint = Vector2.new(0.5, 0.5)
gearHole.Position = UDim2.fromScale(0.5, 0.5)
gearHole.Size = UDim2.fromOffset(4, 4)
gearHole.BackgroundColor3 = Color3.fromRGB(32, 37, 54)
gearHole.BorderSizePixel = 0
gearHole.ZIndex = 3
Instance.new("UICorner", gearHole).CornerRadius = UDim.new(1, 0)

local minBtn = Instance.new("TextButton", header)
minBtn.AnchorPoint = Vector2.new(1, 0.5)
minBtn.Position = UDim2.new(1, -36, 0.5, 0)
minBtn.Size = UDim2.fromOffset(22, 22)
minBtn.BackgroundColor3 = Color3.fromRGB(32, 37, 54)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.TextColor3 = Color3.fromRGB(203, 213, 225)
minBtn.Text = "-"
minBtn.AutoButtonColor = false
minBtn.BorderSizePixel = 0
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)
bindSpring(minBtn, nil, 1.08, 0.90)

local closeBtn = Instance.new("TextButton", header)
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.BackgroundColor3 = Color3.fromRGB(44, 32, 42)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.TextColor3 = Color3.fromRGB(248, 180, 180)
closeBtn.Text = "X"
closeBtn.AutoButtonColor = false
closeBtn.BorderSizePixel = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)
bindSpring(closeBtn, nil, 1.08, 0.90)
closeBtn.MouseEnter:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(220, 38, 38), TextColor3 = Color3.new(1, 1, 1) }):Play() end)
closeBtn.MouseLeave:Connect(function() TweenService:Create(closeBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(44, 32, 42), TextColor3 = Color3.fromRGB(248, 180, 180) }):Play() end)
closeBtn.MouseButton1Click:Connect(function() shutdown(false) end)

-- Draggable Header
do
    local drag, dStart, sPos
    header.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = true; dStart = inp.Position; sPos = root.Position
        end
    end)
    Conns.dragM = UserInputService.InputChanged:Connect(function(inp)
        if drag and inp.UserInputType == Enum.UserInputType.MouseMovement then
            local d = inp.Position - dStart
            root.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
        end
    end)
    Conns.dragE = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end)
end

-- Minimized Floating Pill
miniPill = Instance.new("TextButton", sg)
miniPill.AnchorPoint = Vector2.new(1, 0)
miniPill.Position = UDim2.new(1, -24, 0, 60)
miniPill.Size = UDim2.fromOffset(146, 30)
miniPill.BackgroundColor3 = Color3.fromRGB(14, 16, 28)
miniPill.BackgroundTransparency = 0.08
miniPill.Font = Enum.Font.GothamBold
miniPill.TextSize = 11
miniPill.TextColor3 = Color3.fromRGB(241, 245, 249)
miniPill.Text = "  KoYoX AI  [F6]"
miniPill.AutoButtonColor = false
miniPill.BorderSizePixel = 0
miniPill.Visible = false
Instance.new("UICorner", miniPill).CornerRadius = UDim.new(1, 0)
local miniPillScale = bindSpring(miniPill, nil, 1.06, 0.92)
local ps = Instance.new("UIStroke", miniPill)
ps.Color = Color3.fromRGB(56, 189, 248)
ps.Transparency = 0.25

local function setMinimized(m)
    State.Minimized = (m == true)
    if State.Minimized then
        TweenService:Create(rootScale, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.84 }):Play()
        TweenService:Create(root, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 0.65 }):Play()
        task.delay(0.20, function()
            if State.Minimized and State.Alive then
                root.Visible = false
                root.BackgroundTransparency = 0.04
                miniPill.Visible = State.Visible
                if State.Visible then
                    miniPillScale.Scale = 0.72
                    TweenService:Create(miniPillScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                end
            end
        end)
    else
        TweenService:Create(miniPillScale, TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.78 }):Play()
        task.delay(0.12, function()
            if not State.Minimized and State.Alive then
                miniPill.Visible = false
                root.Visible = State.Visible
                rootScale.Scale = 0.86
                root.BackgroundTransparency = 0.45
                TweenService:Create(rootScale, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
                TweenService:Create(root, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.04 }):Play()
            end
        end)
    end
end
minBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
miniPill.MouseButton1Click:Connect(function() setMinimized(false) end)

-- 2-Mode Sliding Switcher: Fast Chat (Gemini 1-2s) | Dev Agent (Antigravity Code)
local modeBar = Instance.new("Frame", root)
modeBar.Position = UDim2.fromOffset(12, 52)
modeBar.Size = UDim2.new(1, -24, 0, 36)
modeBar.BackgroundColor3 = Color3.fromRGB(17, 20, 32)
modeBar.BorderSizePixel = 0
Instance.new("UICorner", modeBar).CornerRadius = UDim.new(0, 9)
local mbInner = Instance.new("Frame", modeBar)
mbInner.Position = UDim2.fromOffset(3, 3)
mbInner.Size = UDim2.new(1, -6, 1, -6)
mbInner.BackgroundTransparency = 1

local modePill = Instance.new("Frame", mbInner)
modePill.Size = UDim2.new(0.5, -2, 1, 0)
modePill.Position = UDim2.new(0, 1, 0, 0)
modePill.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
modePill.BackgroundTransparency = 0.08
modePill.BorderSizePixel = 0
modePill.ZIndex = 1
Instance.new("UICorner", modePill).CornerRadius = UDim.new(0, 7)

local btnFast = Instance.new("TextButton", mbInner)
btnFast.Size = UDim2.new(0.5, 0, 1, 0)
btnFast.BackgroundTransparency = 1
btnFast.Font = Enum.Font.GothamBold
btnFast.TextSize = 12
btnFast.TextColor3 = Color3.new(1, 1, 1)
btnFast.Text = "Fast Chat (Gemini)"
btnFast.ZIndex = 2
bindSpring(btnFast, nil, 1.03, 0.95)

local btnDev = Instance.new("TextButton", mbInner)
btnDev.Position = UDim2.new(0.5, 0, 0, 0)
btnDev.Size = UDim2.new(0.5, 0, 1, 0)
btnDev.BackgroundTransparency = 1
btnDev.Font = Enum.Font.GothamBold
btnDev.TextSize = 12
btnDev.TextColor3 = Color3.fromRGB(156, 169, 192)
btnDev.Text = "Dev Agent (Antigravity)"
btnDev.ZIndex = 2
bindSpring(btnDev, nil, 1.03, 0.95)

local sendBtnRef, irStrokeRef
local function syncModeVisual()
    local isFast = (State.Mode == "Fast")
    local modeCol = isFast and Color3.fromRGB(14, 165, 233) or Color3.fromRGB(16, 185, 129)
    local dotCol  = isFast and Color3.fromRGB(56, 189, 248) or Color3.fromRGB(52, 211, 153)
    btnFast.TextColor3 = isFast and Color3.new(1, 1, 1) or Color3.fromRGB(156, 169, 192)
    btnDev.TextColor3  = (not isFast) and Color3.new(1, 1, 1) or Color3.fromRGB(156, 169, 192)
    TweenService:Create(modePill, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = isFast and UDim2.new(0, 1, 0, 0) or UDim2.new(0.5, 1, 0, 0),
        BackgroundColor3 = modeCol,
    }):Play()
    TweenService:Create(statusDot, TweenInfo.new(0.22), { BackgroundColor3 = dotCol }):Play()
    TweenService:Create(statusDotGlow, TweenInfo.new(0.22), { Color = dotCol }):Play()
    TweenService:Create(ps, TweenInfo.new(0.22), { Color = dotCol }):Play()
    if sendBtnRef then
        TweenService:Create(sendBtnRef, TweenInfo.new(0.22), {
            BackgroundColor3 = isFast and Color3.fromRGB(139, 92, 246) or Color3.fromRGB(16, 185, 129),
        }):Play()
    end
    if irStrokeRef then
        TweenService:Create(irStrokeRef, TweenInfo.new(0.22), { Color = modeCol }):Play()
    end
end

btnFast.MouseButton1Click:Connect(function() State.Mode = "Fast"; syncModeVisual() end)
btnDev.MouseButton1Click:Connect(function() State.Mode = "Dev"; syncModeVisual() end)

-- Collapsible Settings Panel (API Key + Model + Persona + Clear)
local settingsPanel = Instance.new("Frame", root)
settingsPanel.Position = UDim2.fromOffset(12, 96)
settingsPanel.Size = UDim2.new(1, -24, 0, 134)
settingsPanel.BackgroundColor3 = Color3.fromRGB(18, 21, 36)
settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false
settingsPanel.ZIndex = 20
Instance.new("UICorner", settingsPanel).CornerRadius = UDim.new(0, 10)
local spStroke = Instance.new("UIStroke", settingsPanel)
spStroke.Color = Color3.fromRGB(139, 92, 246)
spStroke.Transparency = 0.45

local keyLbl = Instance.new("TextLabel", settingsPanel)
keyLbl.Position = UDim2.fromOffset(10, 8)
keyLbl.Size = UDim2.new(1, -20, 0, 14)
keyLbl.BackgroundTransparency = 1
keyLbl.Font = Enum.Font.GothamBold
keyLbl.TextSize = 10
keyLbl.TextColor3 = Color3.fromRGB(196, 181, 253)
keyLbl.TextXAlignment = Enum.TextXAlignment.Left
keyLbl.Text = "GEMINI API KEY  |  HIDDEN (Saved locally to KoYoX/ai_key.txt)"
keyLbl.ZIndex = 21

local keyBox = Instance.new("TextBox", settingsPanel)
keyBox.Position = UDim2.fromOffset(10, 26)
keyBox.Size = UDim2.new(1, -86, 0, 26)
keyBox.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
keyBox.Font = Enum.Font.Code
keyBox.TextSize = 11
keyBox.TextColor3 = Color3.fromRGB(226, 232, 240)
keyBox.Text = ""
keyBox.ClearTextOnFocus = true
keyBox.TextTruncate = Enum.TextTruncate.AtEnd
keyBox.ZIndex = 21
Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 6)
local kbPad = Instance.new("UIPadding", keyBox)
kbPad.PaddingLeft = UDim.new(0, 8)
kbPad.PaddingRight = UDim.new(0, 8)

local function refreshKeyPlaceholder()
    if State.ApiKey ~= "" then
        keyBox.PlaceholderText = "****************  (Saved - Paste new to replace)"
        keyBox.PlaceholderColor3 = Color3.fromRGB(74, 222, 128)
    else
        keyBox.PlaceholderText = "Paste Gemini API key (hidden after save)"
        keyBox.PlaceholderColor3 = Color3.fromRGB(120, 134, 158)
    end
end
refreshKeyPlaceholder()

local saveKeyBtn = Instance.new("TextButton", settingsPanel)
saveKeyBtn.AnchorPoint = Vector2.new(1, 0)
saveKeyBtn.Position = UDim2.new(1, -10, 0, 26)
saveKeyBtn.Size = UDim2.fromOffset(60, 26)
saveKeyBtn.BackgroundColor3 = Color3.fromRGB(22, 163, 74)
saveKeyBtn.Font = Enum.Font.GothamBold
saveKeyBtn.TextSize = 10
saveKeyBtn.TextColor3 = Color3.new(1, 1, 1)
saveKeyBtn.Text = "Save"
saveKeyBtn.BorderSizePixel = 0
saveKeyBtn.ZIndex = 21
Instance.new("UICorner", saveKeyBtn).CornerRadius = UDim.new(0, 6)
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

-- Model & Persona Animated Dropdown Row (Never click-to-cycle!)
local activeDropdownClose = nil
local function createDropdown(cfg)
    local open = false
    local currentVal = cfg.initial

    local holder = Instance.new("Frame", settingsPanel)
    holder.Position = cfg.position
    holder.Size = cfg.size
    holder.BackgroundTransparency = 1
    holder.ZIndex = 24

    local trigger = Instance.new("TextButton", holder)
    trigger.Size = UDim2.new(1, 0, 1, 0)
    trigger.BackgroundColor3 = Color3.fromRGB(26, 31, 49)
    trigger.AutoButtonColor = false
    trigger.BorderSizePixel = 0
    trigger.Text = ""
    trigger.ZIndex = 25
    Instance.new("UICorner", trigger).CornerRadius = UDim.new(0, 7)
    local tStroke = Instance.new("UIStroke", trigger)
    tStroke.Color = cfg.accent
    tStroke.Transparency = 0.65
    bindSpring(trigger, nil, 1.03, 0.96)

    local lbl = Instance.new("TextLabel", trigger)
    lbl.Position = UDim2.fromOffset(9, 0)
    lbl.Size = UDim2.new(1, -28, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextColor3 = cfg.accent
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 26

    -- Pure-vector rotating chevron (zero Unicode tofu!)
    local arrow = Instance.new("Frame", trigger)
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -8, 0.5, 0)
    arrow.Size = UDim2.fromOffset(14, 14)
    arrow.BackgroundTransparency = 1
    arrow.ZIndex = 26

    local chevL = Instance.new("Frame", arrow)
    chevL.AnchorPoint = Vector2.new(0.5, 0.5)
    chevL.Position = UDim2.new(0.5, -2.5, 0.5, 0)
    chevL.Size = UDim2.fromOffset(7, 2)
    chevL.Rotation = 45
    chevL.BackgroundColor3 = Color3.fromRGB(186, 198, 220)
    chevL.BorderSizePixel = 0
    chevL.ZIndex = 27
    Instance.new("UICorner", chevL).CornerRadius = UDim.new(1, 0)

    local chevR = Instance.new("Frame", arrow)
    chevR.AnchorPoint = Vector2.new(0.5, 0.5)
    chevR.Position = UDim2.new(0.5, 2.5, 0.5, 0)
    chevR.Size = UDim2.fromOffset(7, 2)
    chevR.Rotation = -45
    chevR.BackgroundColor3 = Color3.fromRGB(186, 198, 220)
    chevR.BorderSizePixel = 0
    chevR.ZIndex = 27
    Instance.new("UICorner", chevR).CornerRadius = UDim.new(1, 0)

    local rowH = 30
    local fullH = (#cfg.options * rowH) + 8
    local menu = Instance.new("Frame", holder)
    menu.Position = UDim2.new(0, 0, 1, 5)
    menu.Size = UDim2.new(1, 0, 0, 0)
    menu.BackgroundColor3 = Color3.fromRGB(16, 19, 34)
    menu.BackgroundTransparency = 0.02
    menu.BorderSizePixel = 0
    menu.ClipsDescendants = true
    menu.Visible = false
    menu.ZIndex = 45
    Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 8)
    local mStroke = Instance.new("UIStroke", menu)
    mStroke.Color = cfg.accent
    mStroke.Transparency = 0.35

    local mPad = Instance.new("UIPadding", menu)
    mPad.PaddingTop = UDim.new(0, 4)
    mPad.PaddingBottom = UDim.new(0, 4)
    mPad.PaddingLeft = UDim.new(0, 4)
    mPad.PaddingRight = UDim.new(0, 4)
    local mLay = Instance.new("UIListLayout", menu)
    mLay.SortOrder = Enum.SortOrder.LayoutOrder
    mLay.Padding = UDim.new(0, 2)

    local optBtns = {}

    local function findLabel(val)
        for _, o in ipairs(cfg.options) do
            if o.value == val then return o.short or o.label end
        end
        return tostring(val)
    end

    local function refreshOptionStyles()
        lbl.Text = cfg.prefix .. findLabel(currentVal)
        for _, item in ipairs(optBtns) do
            local isSel = (item.value == currentVal)
            item.pill.Visible = isSel
            item.dot.BackgroundTransparency = isSel and 0 or 0.78
            item.dot.BackgroundColor3 = isSel and cfg.accent or Color3.fromRGB(100, 116, 139)
            item.btn.BackgroundColor3 = isSel and Color3.fromRGB(36, 44, 72) or Color3.fromRGB(16, 19, 34)
            item.btn.BackgroundTransparency = isSel and 0.15 or 1
            item.txt.TextColor3 = isSel and cfg.accent or Color3.fromRGB(226, 232, 240)
        end
    end

    local function closeMenu()
        if not open then return end
        open = false
        if activeDropdownClose == closeMenu then activeDropdownClose = nil end
        TweenService:Create(arrow, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
        TweenService:Create(chevL, TweenInfo.new(0.18), { BackgroundColor3 = Color3.fromRGB(186, 198, 220) }):Play()
        TweenService:Create(chevR, TweenInfo.new(0.18), { BackgroundColor3 = Color3.fromRGB(186, 198, 220) }):Play()
        TweenService:Create(tStroke, TweenInfo.new(0.18), { Transparency = 0.65 }):Play()
        TweenService:Create(menu, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.new(1, 0, 0, 0),
        }):Play()
        task.delay(0.19, function()
            if not open and State.Alive then menu.Visible = false end
        end)
    end

    local function openMenu()
        if open then closeMenu(); return end
        if activeDropdownClose and activeDropdownClose ~= closeMenu then
            activeDropdownClose()
        end
        open = true
        activeDropdownClose = closeMenu
        menu.Visible = true
        menu.Size = UDim2.new(1, 0, 0, 0)
        TweenService:Create(arrow, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 180 }):Play()
        TweenService:Create(chevL, TweenInfo.new(0.18), { BackgroundColor3 = cfg.accent }):Play()
        TweenService:Create(chevR, TweenInfo.new(0.18), { BackgroundColor3 = cfg.accent }):Play()
        TweenService:Create(tStroke, TweenInfo.new(0.20), { Transparency = 0.10 }):Play()
        TweenService:Create(menu, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, 0, 0, fullH),
        }):Play()
    end

    for idx, opt in ipairs(cfg.options) do
        local ob = Instance.new("TextButton", menu)
        ob.LayoutOrder = idx
        ob.Size = UDim2.new(1, 0, 0, rowH - 2)
        ob.BackgroundColor3 = Color3.fromRGB(16, 19, 34)
        ob.BackgroundTransparency = 1
        ob.AutoButtonColor = false
        ob.BorderSizePixel = 0
        ob.Text = ""
        ob.ZIndex = 46
        Instance.new("UICorner", ob).CornerRadius = UDim.new(0, 6)

        local oPill = Instance.new("Frame", ob)
        oPill.AnchorPoint = Vector2.new(0, 0.5)
        oPill.Position = UDim2.new(0, 3, 0.5, 0)
        oPill.Size = UDim2.fromOffset(3, 14)
        oPill.BackgroundColor3 = cfg.accent
        oPill.BorderSizePixel = 0
        oPill.Visible = false
        oPill.ZIndex = 47
        Instance.new("UICorner", oPill).CornerRadius = UDim.new(1, 0)

        local oTxt = Instance.new("TextLabel", ob)
        oTxt.Position = UDim2.fromOffset(12, 0)
        oTxt.Size = UDim2.new(1, -30, 1, 0)
        oTxt.BackgroundTransparency = 1
        oTxt.Font = Enum.Font.GothamSemibold
        oTxt.TextSize = 11
        oTxt.TextXAlignment = Enum.TextXAlignment.Left
        oTxt.TextTruncate = Enum.TextTruncate.AtEnd
        oTxt.Text = opt.label
        oTxt.ZIndex = 47

        local oDot = Instance.new("Frame", ob)
        oDot.AnchorPoint = Vector2.new(1, 0.5)
        oDot.Position = UDim2.new(1, -9, 0.5, 0)
        oDot.Size = UDim2.fromOffset(6, 6)
        oDot.BackgroundColor3 = cfg.accent
        oDot.BorderSizePixel = 0
        oDot.ZIndex = 47
        Instance.new("UICorner", oDot).CornerRadius = UDim.new(1, 0)

        ob.MouseEnter:Connect(function()
            TweenService:Create(ob, TweenInfo.new(0.12), {
                BackgroundColor3 = Color3.fromRGB(40, 48, 78),
                BackgroundTransparency = 0.1,
            }):Play()
        end)
        ob.MouseLeave:Connect(function()
            local isSel = (opt.value == currentVal)
            TweenService:Create(ob, TweenInfo.new(0.14), {
                BackgroundColor3 = isSel and Color3.fromRGB(36, 44, 72) or Color3.fromRGB(16, 19, 34),
                BackgroundTransparency = isSel and 0.15 or 1,
            }):Play()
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
    return closeMenu
end

createDropdown({
    position = UDim2.fromOffset(10, 60),
    size = UDim2.new(0.5, -14, 0, 28),
    prefix = "Model: ",
    accent = Color3.fromRGB(125, 211, 252),
    initial = State.Model,
    options = {
        { value = "gemini-3.5-flash-lite", short = "3.5 Flash-Lite", label = "3.5 Flash-Lite  (Best / Fast)" },
        { value = "gemini-3.1-flash-lite", short = "3.1 Flash-Lite", label = "3.1 Flash-Lite  (Backup)" },
        { value = "gemini-4-hydrogen",     short = "4 Hydrogen",     label = "4 Hydrogen  (Auto-Fallback)" },
    },
    onSelect = function(v) State.Model = v end,
})

createDropdown({
    position = UDim2.new(0.5, 4, 0, 60),
    size = UDim2.new(0.5, -14, 0, 28),
    prefix = "Vibe: ",
    accent = Color3.fromRGB(196, 181, 253),
    initial = State.Persona,
    options = {
        { value = "Buddy", short = "Gamer Buddy",    label = "Gamer Buddy" },
        { value = "Coach", short = "Tactical Coach", label = "Tactical Coach" },
        { value = "Dev",   short = "Script Helper",  label = "Script Helper" },
    },
    onSelect = function(v) State.Persona = v end,
})

local clearBtn = Instance.new("TextButton", settingsPanel)
clearBtn.Position = UDim2.fromOffset(10, 96)
clearBtn.Size = UDim2.new(1, -20, 0, 28)
clearBtn.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
clearBtn.Font = Enum.Font.GothamBold
clearBtn.TextSize = 11
clearBtn.TextColor3 = Color3.new(1, 1, 1)
clearBtn.Text = "Clear Chat History & Reset Memory"
clearBtn.BorderSizePixel = 0
clearBtn.ZIndex = 21
Instance.new("UICorner", clearBtn).CornerRadius = UDim.new(0, 7)
bindSpring(clearBtn, nil, 1.02, 0.96)

local settingsScale = Instance.new("UIScale", settingsPanel)
settingsScale.Scale = 0.94

local function setSettingsOpen(openState)
    State.SettingsOpen = (openState == true)
    if not State.SettingsOpen and activeDropdownClose then
        activeDropdownClose()
    end
    TweenService:Create(gearIcon, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Rotation = State.SettingsOpen and 90 or 0,
    }):Play()
    TweenService:Create(gearBtn, TweenInfo.new(0.22), {
        BackgroundColor3 = State.SettingsOpen and Color3.fromRGB(99, 64, 185) or Color3.fromRGB(32, 37, 54),
    }):Play()
    TweenService:Create(gearHole, TweenInfo.new(0.22), {
        BackgroundColor3 = State.SettingsOpen and Color3.fromRGB(99, 64, 185) or Color3.fromRGB(32, 37, 54),
    }):Play()
    if State.SettingsOpen then
        settingsPanel.Visible = true
        settingsPanel.Position = UDim2.fromOffset(12, 86)
        settingsPanel.BackgroundTransparency = 0.65
        settingsScale.Scale = 0.93
        TweenService:Create(settingsPanel, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(12, 96),
            BackgroundTransparency = 0.02,
        }):Play()
        TweenService:Create(settingsScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    else
        TweenService:Create(settingsPanel, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Position = UDim2.fromOffset(12, 86),
            BackgroundTransparency = 0.80,
        }):Play()
        TweenService:Create(settingsScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.93 }):Play()
        task.delay(0.19, function()
            if not State.SettingsOpen and State.Alive then
                settingsPanel.Visible = false
            end
        end)
    end
end

gearBtn.MouseButton1Click:Connect(function()
    setSettingsOpen(not State.SettingsOpen)
end)

-- Chat Messages Scroll Area
local chatScroll = Instance.new("ScrollingFrame", root)
chatScroll.Position = UDim2.fromOffset(12, 96)
chatScroll.Size = UDim2.new(1, -24, 1, -172)
chatScroll.BackgroundColor3 = Color3.fromRGB(15, 17, 28)
chatScroll.BorderSizePixel = 0
chatScroll.ScrollBarThickness = 5
chatScroll.ScrollBarImageColor3 = Color3.fromRGB(139, 92, 246)
chatScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
chatScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Instance.new("UICorner", chatScroll).CornerRadius = UDim.new(0, 10)
local csPad = Instance.new("UIPadding", chatScroll)
csPad.PaddingTop = UDim.new(0, 10)
csPad.PaddingBottom = UDim.new(0, 10)
csPad.PaddingLeft = UDim.new(0, 10)
csPad.PaddingRight = UDim.new(0, 12)
local csLay = Instance.new("UIListLayout", chatScroll)
csLay.SortOrder = Enum.SortOrder.LayoutOrder
csLay.Padding = UDim.new(0, 10)

local msgLabels = {}
local msgOrder = 0
local function applyFontSizeToAll()
    for i = #msgLabels, 1, -1 do
        local l = msgLabels[i]
        if l and l.Parent then
            l.TextSize = State.FontSize
        else
            table.remove(msgLabels, i)
        end
    end
end

fontDownBtn.MouseButton1Click:Connect(function()
    State.FontSize = math.clamp(State.FontSize - 1, 12, 24)
    applyFontSizeToAll()
    saveUiPrefs()
end)

fontUpBtn.MouseButton1Click:Connect(function()
    State.FontSize = math.clamp(State.FontSize + 1, 12, 24)
    applyFontSizeToAll()
    saveUiPrefs()
end)

local function smoothScrollBottom()
    task.defer(function()
        if chatScroll and chatScroll.Parent then
            local targetY = math.max(0, csLay.AbsoluteContentSize.Y)
            TweenService:Create(chatScroll, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                CanvasPosition = Vector2.new(0, targetY),
            }):Play()
        end
    end)
end

local function nowTimeStr()
    return os.date("%H:%M:%S")
end

local function pushMessage(sender, text, accentCol, metaText)
    msgOrder = msgOrder + 1
    local isUser = (sender == "user")
    local row = Instance.new("Frame", chatScroll)
    row.LayoutOrder = msgOrder
    row.Size = UDim2.new(1, 0, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundTransparency = 1

    local targetBgTrans = isUser and 0.12 or 0.03
    local bubble = Instance.new("Frame", row)
    bubble.Size = UDim2.new(0.90, 0, 0, 0)
    bubble.AutomaticSize = Enum.AutomaticSize.Y
    bubble.AnchorPoint = Vector2.new(isUser and 1 or 0, 0)
    bubble.Position = UDim2.new(isUser and 1 or 0, isUser and 26 or -26, 0, 0)
    bubble.BackgroundColor3 = isUser and Color3.fromRGB(88, 28, 135) or Color3.fromRGB(24, 29, 46)
    bubble.BackgroundTransparency = 1
    bubble.BorderSizePixel = 0
    Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 10)

    local bScale = Instance.new("UIScale", bubble)
    bScale.Scale = 0.90

    local bStroke = Instance.new("UIStroke", bubble)
    bStroke.Color = accentCol or (isUser and Color3.fromRGB(168, 85, 247) or Color3.fromRGB(56, 189, 248))
    bStroke.Transparency = 1

    local bp = Instance.new("UIPadding", bubble)
    bp.PaddingTop = UDim.new(0, 9)
    bp.PaddingBottom = UDim.new(0, 7)
    bp.PaddingLeft = UDim.new(0, 12)
    bp.PaddingRight = UDim.new(0, 12)

    local bLay = Instance.new("UIListLayout", bubble)
    bLay.SortOrder = Enum.SortOrder.LayoutOrder
    bLay.Padding = UDim.new(0, 4)

    local lbl = Instance.new("TextLabel", bubble)
    lbl.LayoutOrder = 1
    lbl.Size = UDim2.new(1, 0, 0, 0)
    lbl.AutomaticSize = Enum.AutomaticSize.Y
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = State.FontSize
    lbl.LineHeight = 1.18
    lbl.TextColor3 = Color3.fromRGB(248, 250, 252)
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
    metaLbl.TextColor3 = isUser and Color3.fromRGB(216, 180, 254) or Color3.fromRGB(130, 148, 178)
    metaLbl.TextTransparency = 1
    metaLbl.TextXAlignment = isUser and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    metaLbl.Text = metaText or ((isUser and "You  |  " or "KoYoX AI  |  ") .. nowTimeStr())

    -- Fluid slide + spring pop + fade-in entrance
    TweenService:Create(bubble, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = UDim2.fromScale(isUser and 1 or 0, 0),
        BackgroundTransparency = targetBgTrans,
    }):Play()
    TweenService:Create(bScale, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = 1,
    }):Play()
    TweenService:Create(bStroke, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Transparency = 0.56,
    }):Play()
    TweenService:Create(lbl, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        TextTransparency = 0,
    }):Play()
    TweenService:Create(metaLbl, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        TextTransparency = 0.15,
    }):Play()

    smoothScrollBottom()
    return lbl, row, bStroke, metaLbl
end

clearBtn.MouseButton1Click:Connect(function()
    State.PrevInteractionId = nil
    table.clear(msgLabels)
    for _, ch in ipairs(chatScroll:GetChildren()) do
        if ch:IsA("GuiObject") then ch:Destroy() end
    end
    pushMessage("ai", "Memory cleared! Ready to chat or code.", Color3.fromRGB(168, 85, 247))
    setSettingsOpen(false)
end)

-- Input Bar at Bottom
local inputRow = Instance.new("Frame", root)
inputRow.Position = UDim2.new(0, 12, 1, -66)
inputRow.Size = UDim2.new(1, -24, 0, 42)
inputRow.BackgroundColor3 = Color3.fromRGB(18, 21, 34)
inputRow.BorderSizePixel = 0
Instance.new("UICorner", inputRow).CornerRadius = UDim.new(0, 10)
local irStroke = Instance.new("UIStroke", inputRow)
irStroke.Color = Color3.fromRGB(14, 165, 233)
irStroke.Transparency = 0.55
irStroke.Thickness = 1.1
irStrokeRef = irStroke

local inputBox = Instance.new("TextBox", inputRow)
inputBox.Position = UDim2.fromOffset(12, 0)
inputBox.Size = UDim2.new(1, -88, 1, 0)
inputBox.BackgroundTransparency = 1
inputBox.Font = Enum.Font.GothamMedium
inputBox.TextSize = 14
inputBox.TextColor3 = Color3.fromRGB(248, 250, 252)
inputBox.PlaceholderText = "Talk to KoYoX AI or give a dev command..."
inputBox.PlaceholderColor3 = Color3.fromRGB(115, 128, 152)
inputBox.Text = ""
inputBox.TextXAlignment = Enum.TextXAlignment.Left
inputBox.ClearTextOnFocus = false

inputBox.Focused:Connect(function()
    TweenService:Create(irStroke, TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Transparency = 0.08,
        Thickness = 1.7,
    }):Play()
    TweenService:Create(inputRow, TweenInfo.new(0.20), {
        BackgroundColor3 = Color3.fromRGB(22, 26, 44),
    }):Play()
end)
inputBox.FocusLost:Connect(function()
    TweenService:Create(irStroke, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Transparency = 0.55,
        Thickness = 1.1,
    }):Play()
    TweenService:Create(inputRow, TweenInfo.new(0.22), {
        BackgroundColor3 = Color3.fromRGB(18, 21, 34),
    }):Play()
end)

local sendBtn = Instance.new("TextButton", inputRow)
sendBtn.AnchorPoint = Vector2.new(1, 0.5)
sendBtn.Position = UDim2.new(1, -5, 0.5, 0)
sendBtn.Size = UDim2.fromOffset(66, 32)
sendBtn.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
sendBtn.Font = Enum.Font.GothamBold
sendBtn.TextSize = 12
sendBtn.TextColor3 = Color3.new(1, 1, 1)
sendBtn.Text = "Send"
sendBtn.AutoButtonColor = false
sendBtn.BorderSizePixel = 0
Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 8)
bindSpring(sendBtn, nil, 1.07, 0.90)
sendBtnRef = sendBtn

local footerLbl = Instance.new("TextLabel", root)
footerLbl.Position = UDim2.new(0, 12, 1, -20)
footerLbl.Size = UDim2.new(1, -40, 0, 16)
footerLbl.BackgroundTransparency = 1
footerLbl.Font = Enum.Font.Gotham
footerLbl.TextSize = 10
footerLbl.TextColor3 = Color3.fromRGB(120, 134, 158)
footerLbl.TextXAlignment = Enum.TextXAlignment.Left
footerLbl.Text = "[F6] Hide  |  [A-/A+] Font Size  |  Drag corner/edges to resize"

-- ==========================================
-- Interactive Drag-to-Resize (Bottom-Right Corner + Right & Bottom Edges)
-- ==========================================
local resizeGrip = Instance.new("TextButton", root)
resizeGrip.Name = "ResizeCorner"
resizeGrip.AnchorPoint = Vector2.new(1, 1)
resizeGrip.Position = UDim2.new(1, -2, 1, -2)
resizeGrip.Size = UDim2.fromOffset(22, 22)
resizeGrip.BackgroundTransparency = 1
resizeGrip.Text = ""
resizeGrip.AutoButtonColor = false
resizeGrip.ZIndex = 30

-- Pure-vector diagonal corner grip bars (zero tofu!)
local gripBar1 = Instance.new("Frame", resizeGrip)
gripBar1.AnchorPoint = Vector2.new(0.5, 0.5)
gripBar1.Position = UDim2.new(0.5, 2, 0.5, 2)
gripBar1.Size = UDim2.fromOffset(11, 2)
gripBar1.Rotation = -45
gripBar1.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
gripBar1.BackgroundTransparency = 0.25
gripBar1.BorderSizePixel = 0
gripBar1.ZIndex = 31
Instance.new("UICorner", gripBar1).CornerRadius = UDim.new(1, 0)

local gripBar2 = Instance.new("Frame", resizeGrip)
gripBar2.AnchorPoint = Vector2.new(0.5, 0.5)
gripBar2.Position = UDim2.new(0.5, 5, 0.5, 5)
gripBar2.Size = UDim2.fromOffset(6, 2)
gripBar2.Rotation = -45
gripBar2.BackgroundColor3 = Color3.fromRGB(139, 92, 246)
gripBar2.BackgroundTransparency = 0.25
gripBar2.BorderSizePixel = 0
gripBar2.ZIndex = 31
Instance.new("UICorner", gripBar2).CornerRadius = UDim.new(1, 0)

local resizeRight = Instance.new("TextButton", root)
resizeRight.Name = "ResizeRight"
resizeRight.AnchorPoint = Vector2.new(1, 0)
resizeRight.Position = UDim2.new(1, 0, 0, 46)
resizeRight.Size = UDim2.new(0, 7, 1, -70)
resizeRight.BackgroundTransparency = 1
resizeRight.Text = ""
resizeRight.AutoButtonColor = false
resizeRight.ZIndex = 25

local resizeBottom = Instance.new("TextButton", root)
resizeBottom.Name = "ResizeBottom"
resizeBottom.AnchorPoint = Vector2.new(0, 1)
resizeBottom.Position = UDim2.new(0, 12, 1, 0)
resizeBottom.Size = UDim2.new(1, -36, 0, 7)
resizeBottom.BackgroundTransparency = 1
resizeBottom.Text = ""
resizeBottom.AutoButtonColor = false
resizeBottom.ZIndex = 25

do
    local rMode = nil -- "both" | "right" | "bottom"
    local rStartMouse, rStartSize

    local function beginResize(mode, inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 then
            rMode = mode
            rStartMouse = inp.Position
            rStartSize = Vector2.new(root.AbsoluteSize.X, root.AbsoluteSize.Y)
            TweenService:Create(rStroke, TweenInfo.new(0.12), { Color = Color3.fromRGB(168, 85, 247), Transparency = 0.25 }):Play()
        end
    end

    resizeGrip.MouseEnter:Connect(function()
        TweenService:Create(gripBar1, TweenInfo.new(0.12), { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(196, 181, 253) }):Play()
        TweenService:Create(gripBar2, TweenInfo.new(0.12), { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(196, 181, 253) }):Play()
    end)
    resizeGrip.MouseLeave:Connect(function()
        if not rMode then
            TweenService:Create(gripBar1, TweenInfo.new(0.12), { BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(139, 92, 246) }):Play()
            TweenService:Create(gripBar2, TweenInfo.new(0.12), { BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(139, 92, 246) }):Play()
        end
    end)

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

        local newW = rStartSize.X
        local newH = rStartSize.Y
        if rMode == "both" or rMode == "right" then
            newW = math.clamp(math.floor(rStartSize.X + delta.X), MIN_W, maxW)
        end
        if rMode == "both" or rMode == "bottom" then
            newH = math.clamp(math.floor(rStartSize.Y + delta.Y), MIN_H, maxH)
        end
        root.Size = UDim2.fromOffset(newW, newH)
        State.WinW = newW
        State.WinH = newH
    end)

    Conns.resizeEnd = UserInputService.InputEnded:Connect(function(inp)
        if rMode and inp.UserInputType == Enum.UserInputType.MouseButton1 then
            rMode = nil
            TweenService:Create(rStroke, TweenInfo.new(0.15), { Color = Color3.fromRGB(148, 163, 184), Transparency = 0.78 }):Play()
            TweenService:Create(gripBar1, TweenInfo.new(0.15), { BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(139, 92, 246) }):Play()
            TweenService:Create(gripBar2, TweenInfo.new(0.15), { BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(139, 92, 246) }):Play()
            saveUiPrefs()
        end
    end)
end

-- Smooth UTF-8 safe typewriter streaming reveal (works cleanly with Thai & Emoji)
local function streamRevealText(lbl, fullText)
    local s = tostring(fullText or "")
    local okLen, charCount = pcall(utf8.len, s)
    if not okLen or type(charCount) ~= "number" or charCount <= 18 then
        lbl.Text = s
        smoothScrollBottom()
        return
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
                metaLbl.TextColor3 = (elapsed > 15) and Color3.fromRGB(251, 191, 36) or Color3.fromRGB(125, 211, 252)
            end
            if bStroke and bStroke.Parent then
                TweenService:Create(bStroke, TweenInfo.new(0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                    Transparency = (idx % 2 == 1) and 0.15 or 0.70,
                }):Play()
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
            if not okResult then
                metaLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
            elseif elapsed <= 3.5 then
                metaLbl.TextColor3 = Color3.fromRGB(74, 222, 128)
            elseif elapsed <= 12.0 then
                metaLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
            else
                metaLbl.TextColor3 = Color3.fromRGB(251, 191, 36)
            end
        end
        if bStroke and bStroke.Parent then
            TweenService:Create(bStroke, TweenInfo.new(0.25), { Transparency = 0.56 }):Play()
        end
        TweenService:Create(rStroke, TweenInfo.new(0.30), {
            Color = Color3.fromRGB(148, 163, 184),
            Transparency = 0.78,
        }):Play()
    end
end

local function submitCurrentPrompt()
    if State.Busy then return end
    local text = (inputBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return end
    inputBox.Text = ""
    State.Busy = true
    rStroke.Color = (State.Mode == "Fast") and Color3.fromRGB(56, 189, 248) or Color3.fromRGB(52, 211, 153)

    pushMessage("user", text)

    if State.Mode == "Fast" then
        local tag = "Fast Chat"
        local thinkingLbl, _, bStroke, metaLbl = pushMessage("ai", "Thinking .", Color3.fromRGB(56, 189, 248), tag .. "  |  " .. nowTimeStr() .. "  |  0.0s...")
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
        local thinkingLbl, _, bStroke, metaLbl = pushMessage("ai", "Antigravity working .", Color3.fromRGB(16, 185, 129), tag .. "  |  " .. nowTimeStr() .. "  |  0.0s...")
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

sendBtn.MouseButton1Click:Connect(submitCurrentPrompt)
inputBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then submitCurrentPrompt() end
end)

-- Hotkey [F6]: Smooth Slide + Spring Hide/Show AI Chat
Conns.hotkey = UserInputService.InputBegan:Connect(function(inp, gp)
    if gp or not State.Alive then return end
    if inp.KeyCode == Enum.KeyCode.F6 then
        State.Visible = not State.Visible
        if State.Minimized then
            if State.Visible then
                miniPill.Visible = true
                miniPillScale.Scale = 0.72
                TweenService:Create(miniPillScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            else
                TweenService:Create(miniPillScale, TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.72 }):Play()
                task.delay(0.16, function() if not State.Visible and State.Alive then miniPill.Visible = false end end)
            end
        elseif State.Visible then
            root.Visible = true
            rootScale.Scale = 0.86
            root.BackgroundTransparency = 0.55
            TweenService:Create(rootScale, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
            TweenService:Create(root, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { BackgroundTransparency = 0.04 }):Play()
        else
            TweenService:Create(rootScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Scale = 0.86 }):Play()
            TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { BackgroundTransparency = 0.80 }):Play()
            task.delay(0.19, function()
                if not State.Visible and State.Alive then
                    root.Visible = false
                    root.BackgroundTransparency = 0.04
                end
            end)
        end
    end
end)

pushMessage("ai", "KoYoX AI online! Switch between Fast Chat (Gemini 1-2s banter) and Dev Agent (Antigravity code tasks). Click the gear icon to configure Model, Vibe, or API Key.", Color3.fromRGB(56, 189, 248))
