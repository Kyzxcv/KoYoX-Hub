--[[
    Sniper Arena - game module for RVX Hub (main.lua -> core.lua UI)
    main.lua calls: Module.Init(Window, WindUI)
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local M = {}

if game.GameId ~= 9534705677 then
    warn("[RVX Hub] Sniper Arena module was loaded in another game")
    function M.Init() end
    return M
end

local environment = getgenv and getgenv() or _G
if type(environment.RVXSniperArenaUnload) == "function" then
    pcall(environment.RVXSniperArenaUnload)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local osClock = os.clock

local SA = {}
local WindUI
local Notify, T -- ฟังก์ชันจริงอยู่ในส่วน UI ด้านล่าง

SA.Config = {
    LoadTimeout = 10,
    RequireTimeout = 5,
    RequireBudget = 15,
    MaxFails = 5,
    FailWindow = 10,
    FovColor = Color3.fromRGB(232, 160, 76),
    EspEnemy = Color3.fromRGB(235, 70, 70),
    EspFriendly = Color3.fromRGB(60, 200, 110),
    CombatToggles = { "Aimbot", "SilentAim", "Ragebot", "TriggerBot", "NoRecoil", "NoSpread", "InstantScope" },
    ModuleFeatures = {
        EntityService = { "Aimbot", "SilentAim", "Ragebot", "TriggerBot" },
        CombatService = { "SilentAim", "Ragebot", "TriggerBot", "NoRecoil", "NoSpread", "InstantScope", "SkinChanger" },
        CameraController = { "SilentAim", "Ragebot" },
        WeaponConfig = { "SkinChanger" },
        GachaService = { "AutoOpenCases" },
        WeaponService = { "AutoSell" },
        QuestService = { "AutoClaimQuest" },
        GameService = { "FastRespawn" },
    },
    EconomyInterval = 1,
    JoinText = "Touch to Join",
    JoinRange = 400,
    JoinRetry = 3,
    StatusInterval = 1,
    OpenDelay = 0.6,
    ClaimDelay = 0.5,
    FireInterval = 0.12,
    LookSettle = 0.1,
    TriggerRange = 2000,
    EspInterval = 0.15,
    EspGrace = 1,
    ResultWait = 3,
    AimRenderPriority = Enum.RenderPriority.Camera.Value + 5,
}

SA.State = {
    Alive = true,
    Connections = {},
    Halted = {},
}

SA.Options = {
    AntiAfk = false,

    InfiniteDash = false,
    FastRespawn = false,
    AutoJoin = false,
    SkinChanger = false,
    SkinRarities = {},

    AutoOpenCases = false,
    OpenCount = 1,
    AutoSell = false,
    SellRarities = {},
    MaxSellPrice = 500,
    KeepPerRarity = 0,
    AutoClaimQuest = false,

    Esp = false,
    EspTeam = false,

    Aimbot = false,
    SilentAim = false,
    Ragebot = false,
    InstantScope = false,
    HitChance = 100,
    HeadChance = 100,
    TriggerBot = false,
    NoRecoil = false,
    NoSpread = false,
    AimTeamCheck = true,
    AimWallCheck = true,
    AimSmooth = 1,
    AimPrediction = 60,
    ShowFov = false,
    AimFov = 150,
    AimPriority = "Crosshair",
    AimMaxDistance = 1000,
    AimBone = "Head",
}

local Util = {}
SA.Util = Util

---@return function?  first argument that is callable
local function Resolve(...)
    for index = 1, select("#", ...) do
        local candidate = select(index, ...)
        if type(candidate) == "function" then
            return candidate
        end
    end
    return nil
end

Util.GetHui = Resolve(gethui, get_hidden_gui)
Util.GetUpvalue = Resolve(getupvalue, debug.getupvalue)
Util.GetUpvalues = Resolve(getupvalues, debug.getupvalues)
Util.GetRawMetatable = Resolve(getrawmetatable)

SA.Probes = {}

---@return boolean  getrawmetatable and getupvalues both answer for real
function SA.Probes.LookSpoof()
    if not (Util.GetRawMetatable and Util.GetUpvalues) then return false end
    local marker, meta = {}, { __metatable = "locked" }
    local proxy = setmetatable({}, meta)
    local function Holder() return marker end

    local ok, found = pcall(function()
        if Util.GetRawMetatable(proxy) ~= meta then return false end
        for _, value in pairs(Util.GetUpvalues(Holder)) do
            if value == marker then return true end
        end
        return false
    end)
    return ok and found == true
end

function SA.Probes.Upvalues()
    return Util.GetUpvalue ~= nil and Util.GetUpvalues ~= nil
end

function SA.Probes.Drawing()
    return type(Drawing) == "table" and type(Drawing.new) == "function"
end

function SA.Probes.Touch()
    return type(firetouchinterest) == "function"
end

SA.Caps = setmetatable({}, {
    __index = function(caps, name)
        local probe = SA.Probes[name]
        local has = probe ~= nil and probe() == true
        rawset(caps, name, has)
        return has
    end,
})

---@return boolean  false after warning with context
function Util.Try(label, callback, ...)
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[SniperArena] " .. label .. ": " .. tostring(err))
    end
    return ok
end

---@param instance Instance  parented to gethui, then CoreGui, then PlayerGui
function Util.Mount(instance)
    local ok, hui = pcall(function() return Util.GetHui and Util.GetHui() end)
    if ok and typeof(hui) == "Instance" and pcall(function() instance.Parent = hui end) then
        return
    end
    if pcall(function() instance.Parent = game:GetService("CoreGui") end) then
        return
    end
    instance.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", SA.Config.LoadTimeout)
end

---@return ScreenGui  script-owned layer, hidden gui first, PlayerGui last
function Util.Overlay()
    local screen = SA.State.Overlay
    if screen and screen.Parent then return screen end

    screen = Instance.new("ScreenGui")
    screen.Name = HttpService:GenerateGUID(false)
    screen.IgnoreGuiInset = true
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 50
    Util.Mount(screen)
    SA.State.Overlay = screen
    return screen
end

---@return string[]  sorted keys, stable dropdown order
function Util.SortedKeys(map)
    local keys = {}
    for key in pairs(map or {}) do
        keys[#keys + 1] = tostring(key)
    end
    table.sort(keys)
    return keys
end

function Util.SetFromList(list)
    local set = {}
    for key, value in pairs(list or {}) do
        if type(key) == "number" then
            set[value] = true
        elseif value then
            set[key] = true
        end
    end
    return set
end

function SA.Connect(signal, handler)
    local connection = signal:Connect(handler)
    table.insert(SA.State.Connections, connection)
    return connection
end

SA.GameLib = { Config = {}, Service = {}, Missing = {}, LoadEnds = nil }
local GameLib = SA.GameLib

---@param asGame boolean     retry from an identity-2 thread, skipped when the executor can't switch
---@return boolean, boolean, any  finished before the deadline, require ok, module
function GameLib.RequireWithin(module, asGame)
    local done, ok, loaded = false, false, nil
    task.spawn(function()
        if asGame then
            pcall(setthreadidentity, 2)
            local read, identity = pcall(getthreadidentity)
            if not (read and identity == 2) then
                done = true
                return
            end
        end
        ok, loaded = pcall(require, module)
        done = true
    end)

    local deadline = osClock() + SA.Config.RequireTimeout
    if GameLib.LoadEnds then deadline = math.min(deadline, GameLib.LoadEnds) end
    while not done and osClock() < deadline do
        task.wait()
    end
    return done, ok, loaded
end

---@return any  nil when this executor can't require it (never throws)
function GameLib.Require(module)
    if GameLib.LoadEnds and osClock() >= GameLib.LoadEnds then
        GameLib.Missing[module.Name] = true
        warn("[SniperArena] require " .. module.Name .. ": load budget spent")
        return nil
    end

    local finished, ok, loaded = GameLib.RequireWithin(module, false)
    if ok then return loaded end
    if finished then
        local _, again, retried = GameLib.RequireWithin(module, true)
        if again then return retried end
    end
    GameLib.Missing[module.Name] = true
    warn("[SniperArena] require " .. module.Name .. ": " .. (finished and tostring(loaded) or "timed out"))
    return nil
end

---@param parent Instance?  expected folder; a moved module is still found anywhere in ReplicatedStorage
local function RequireChild(parent, name)
    local child = parent and parent:FindFirstChild(name)
    if not (child and child:IsA("ModuleScript")) then
        child = ReplicatedStorage:FindFirstChild(name, true)
    end
    if not (child and child:IsA("ModuleScript")) then
        GameLib.Missing[name] = "Absent"
        warn("[SniperArena] module " .. name .. " not found, features that need it are blocked")
        return nil
    end
    return GameLib.Require(child)
end

do
    local configFolder = ReplicatedStorage:FindFirstChild("Config")
    local remoteFolder = ReplicatedStorage:FindFirstChild("Remote")
    local constantFolder = ReplicatedStorage:FindFirstChild("Constant")
    GameLib.LoadEnds = osClock() + SA.Config.RequireBudget

    for _, name in ipairs({ "WeaponConfig", "WrapConfig", "QuestConfig" }) do
        GameLib.Config[name] = RequireChild(configFolder, name)
    end

    local serviceNames = {
        "StatusService", "GachaService", "WeaponService", "QuestService", "EntityService",
        "CombatService", "GameService",
    }
    for _, name in ipairs(serviceNames) do
        GameLib.Service[name] = RequireChild(remoteFolder, name)
    end
    GameLib.CameraController = RequireChild(ReplicatedStorage:FindFirstChild("Client"), "CameraController")
    GameLib.WeaponController = RequireChild(ReplicatedStorage:FindFirstChild("Client"), "WeaponController")
    local gameService = remoteFolder and remoteFolder:FindFirstChild("GameService")
    GameLib.RoomManager = RequireChild(gameService, "RoomManager")
    GameLib.Status = RequireChild(constantFolder, "Status")
    GameLib.LoadEnds = nil
end

SA.Player = { Client = LocalPlayer }

function SA.Player:Bind(character)
    self.Character = character
    self.Humanoid = character:WaitForChild("Humanoid", SA.Config.LoadTimeout)
    self.Root = character:WaitForChild("HumanoidRootPart", SA.Config.LoadTimeout)
end

function SA.Player:IsAlive()
    return self.Humanoid ~= nil and self.Humanoid.Health > 0 and self.Root ~= nil and self.Root.Parent ~= nil
end

---@return number?  coin the server last replicated, nil when unreadable
function SA.Player:Coin()
    local service = GameLib.Service.StatusService
    if not service then return nil end
    local key = GameLib.Status and GameLib.Status.Eco_Coin or "Eco_Coin"
    local ok, value = pcall(function() return service.GetStatus(key) end)
    return ok and tonumber(value) or nil
end

SA.Entity = {}

function SA.Entity.Service()
    return GameLib.Service.EntityService
end

---@return table  focused combatant entities (empty in lobby / combat paused)
function SA.Entity.List()
    local service = SA.Entity.Service()
    if not service then return {} end
    local ok, focused = pcall(function() return service.WorldManager:GetFocusedEntities() end)
    if not ok or type(focused) ~= "table" then return {} end
    return focused._items or focused.Items or focused
end

function SA.Entity.Local()
    local service = SA.Entity.Service()
    if not service then return nil end
    local ok, entity = pcall(function() return service.GetLocalEntity() end)
    if ok and entity then return entity end
    ok, entity = pcall(function() return service:GetLocalEntity() end)
    return ok and entity or nil
end

local function TryCall(object, method)
    if type(object) ~= "table" and typeof(object) ~= "Instance" then return nil, false end
    local call = object[method]
    if type(call) ~= "function" then return nil, false end
    local ok, value = pcall(call, object)
    if ok then return value, true end
    return nil, false
end

function SA.Entity.IsLocal(entity)
    local value, called = TryCall(entity, "IsLocalEntity")
    if called then return value == true end
    return entity == SA.Entity.Local()
end

function SA.Entity.Character(entity)
    local humanoid = entity and entity.Humanoid
    if humanoid and humanoid.Parent then return humanoid.Parent end
    return entity and entity.Character or nil
end

---@return string?  per-round team tag, unique per player in FFA/Duel
function SA.Entity.Team(entity)
    local inst = entity and entity.Instance
    if typeof(inst) == "Instance" then
        local team = inst:GetAttribute("Team")
        if team ~= nil then return tostring(team) end
    end
    local char = SA.Entity.Character(entity)
    local team = char and char:GetAttribute("Team")
    return team ~= nil and tostring(team) or nil
end

function SA.Entity.Friendly(entity)
    local char = SA.Entity.Character(entity)
    local marks = Workspace:FindFirstChild("Highlight")
    if char and marks then
        local friendly = marks:FindFirstChild("Friendly")
        if friendly and char:IsDescendantOf(friendly) then return true end
        if char:IsDescendantOf(marks) then return false end
    end

    if SA.Match.ModeSet() ~= "TDM" then return false end
    local mine = SA.Entity.Team(SA.Entity.Local())
    local theirs = SA.Entity.Team(entity)
    return mine ~= nil and mine == theirs
end

function SA.Entity.Health(entity)
    if not entity then return 0, 0 end
    local health = entity.Health or select(1, TryCall(entity, "GetHealth")) or 0
    local maxHealth = entity.MaxHealth or select(1, TryCall(entity, "GetMaxHealth")) or 0
    return health, maxHealth
end

function SA.Entity.Root(entity)
    local character = SA.Entity.Character(entity)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head") or character.PrimaryPart
end

SA.Match = {}

---@return string?, string?  mode, map — nil outside a room
function SA.Match.Info()
    local rooms = GameLib.RoomManager
    local ok, room = pcall(function() return rooms and rooms.GetFocusedRoom() end)
    if not ok or type(room) ~= "table" then return nil, nil end
    return room.Mode, room.Map
end

---@return string?  FFA / TDM / Duel / Boss
function SA.Match.ModeSet()
    local rooms = GameLib.RoomManager
    local ok, room = pcall(function() return rooms and rooms.GetFocusedRoom() end)
    return ok and type(room) == "table" and room.ModeSet or nil
end

function SA.Match.InRound()
    return LocalPlayer:GetAttribute("combatPaused") == false
end

SA.Faults = { Streaks = {}, Said = {} }

---@param err any  the same error again stays quiet for FailWindow
function SA.Faults.Say(name, err)
    local text, now = tostring(err), osClock()
    local last = SA.Faults.Said[name]
    if last and last[1] == text and now - last[2] < SA.Config.FailWindow then return end
    SA.Faults.Said[name] = { text, now }
    warn("[SniperArena] " .. name .. ": " .. text)
end

function SA.Faults.Clear(name)
    SA.Faults.Streaks[name] = nil
end

function SA.Faults.Wanted(toggles)
    for _, key in ipairs(toggles) do
        if SA.Options[key] then return true end
    end
    return false
end

---@param restore function?  the feature's own off path
function SA.Faults.Stop(name, err, toggles, restore)
    warn("[SniperArena] " .. name .. " stopped: " .. tostring(err))
    for _, key in ipairs(toggles) do
        SA.Options[key] = false
    end
    if restore then Util.Try(name .. " restore", restore) end
    table.insert(SA.State.Halted, { name, tostring(err):match("^[^\n]*"), toggles })
end

---@param toggles string[]   switched off when the feature keeps failing; empty = never stops, warns once per streak
---@param restore function?  run once when the feature is stopped
---@return boolean           true while the feature is stopped
function SA.Faults.Report(name, err, toggles, restore)
    local now = osClock()
    local streak = SA.Faults.Streaks[name]
    if not streak or (streak.Halted and SA.Faults.Wanted(toggles)) then
        streak = { Count = 0, First = now, Warned = false, Halted = false }
        SA.Faults.Streaks[name] = streak
    end
    streak.Count += 1
    if streak.Count == 1 then SA.Faults.Say(name, err) end
    if streak.Warned then return streak.Halted end
    if streak.Count < SA.Config.MaxFails or now - streak.First < SA.Config.FailWindow then return false end

    streak.Warned = true
    if #toggles == 0 then
        warn("[SniperArena] " .. name .. " keeps failing: " .. tostring(err))
        return false
    end
    streak.Halted = true
    SA.Faults.Stop(name, err, toggles, restore)
    return true
end

SA.Scheduler = { Jobs = {}, Booted = false }

---@param toggles string[]?  options the job serves; turned off if it keeps failing
---@param restore function?  the job's off path, run once if it gets stopped
function SA.Scheduler.Every(name, interval, work, toggles, restore)
    SA.Scheduler.Jobs[name] = { Interval = interval, Fn = work, Last = 0, Running = false, Toggles = toggles or {}, Restore = restore }
end

---@return boolean  a stopped job comes back once one of its toggles is on again
function SA.Scheduler.Revive(name, job)
    if not SA.Faults.Wanted(job.Toggles) then return false end
    job.Halted = false
    SA.Faults.Clear(name)
    return true
end

function SA.Scheduler.Settle(name, job)
    local err = job.Error
    job.Error = nil
    if err then
        job.Halted = SA.Faults.Report(name, err, job.Toggles, job.Restore)
    else
        SA.Faults.Clear(name)
    end
end

function SA.Scheduler.Step()
    if not SA.State.Alive then return end
    local now = osClock()
    for name, job in pairs(SA.Scheduler.Jobs) do
        if job.Running then continue end
        if job.Error ~= nil then SA.Scheduler.Settle(name, job) end
        if job.Halted and not SA.Scheduler.Revive(name, job) then continue end
        if now - job.Last < job.Interval then continue end

        job.Last = now
        job.Running = true
        task.spawn(function()
            local ok, err = pcall(job.Fn)
            job.Error = (not ok) and tostring(err) or false
            job.Running = false
        end)
    end
end

function SA.Scheduler.Boot()
    if SA.Scheduler.Booted then return end
    SA.Scheduler.Booted = true
    SA.Connect(RunService.Heartbeat, SA.Scheduler.Step)
end

SA.Player.AntiAfk = { Connection = nil, Status = "Off" }

function SA.Player.AntiAfk.OnIdled()
    if not SA.Options.AntiAfk then return end
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.zero)
end

function SA.Player.AntiAfk.Start()
    SA.Options.AntiAfk = true
    if not SA.Player.AntiAfk.Connection then
        SA.Player.AntiAfk.Connection = SA.Connect(LocalPlayer.Idled, SA.Player.AntiAfk.OnIdled)
    end
    SA.Player.AntiAfk.Status = "Armed"
end

function SA.Player.AntiAfk.Stop()
    SA.Options.AntiAfk = false
    local conn = SA.Player.AntiAfk.Connection
    SA.Player.AntiAfk.Connection = nil
    if conn then conn:Disconnect() end
    SA.Player.AntiAfk.Status = "Off"
end

SA.Player.Respawn = { Status = "Off", Count = 0, Fired = false }

function SA.Player.Respawn.IsDead()
    local state = LocalPlayer:GetAttribute("State")
    if state == "Dead" or state == "Died" then return true end
    local hum = SA.Player.Humanoid
    return hum ~= nil and hum.Health <= 0
end

function SA.Player.Respawn.Fire()
    local gameService = GameLib.Service.GameService
    if gameService and gameService.CanFastRespawn and gameService.CanFastRespawn() then
        gameService.FastRespawn()
        return
    end
    local folder = ReplicatedStorage:FindFirstChild("Remote")
    local service = folder and folder:FindFirstChild("GameService")
    local remote = service and service:FindFirstChild("Respawn")
    if remote then remote:FireServer() end
end

function SA.Player.Respawn.Reset()
    SA.Player.Respawn.Fired = false
end

function SA.Player.Respawn.Step()
    local respawn = SA.Player.Respawn
    if not SA.Options.FastRespawn then
        respawn.Status = "Off"
        return
    end
    local gameService = GameLib.Service.GameService
    if not (gameService and gameService.IsJoined and gameService.IsJoined()) then
        respawn.Status = "Not in game"
        return
    end
    if not respawn.IsDead() then
        respawn.Fired = false
        respawn.Status = "Alive · respawns " .. respawn.Count
        return
    end

    respawn.Status = "Respawning"
    if respawn.Fired then return end
    respawn.Fired = true
    respawn.Count += 1
    respawn.Fire()
end

SA.Player.Join = { Status = "Off", LastTry = 0 }

---@return BasePart?  the lobby pad that puts you in a round, while it says the round can be joined
function SA.Player.Join.Pad()
    local lobby = Workspace:FindFirstChild("Lobby")
    local start = lobby and lobby:FindFirstChild("Start")
    local pad = start and start:FindFirstChild("Touch", true)
    if not (pad and pad:IsA("BasePart")) then return nil end
    for _, label in ipairs(start:GetDescendants()) do
        if label:IsA("TextLabel") and label.Text:find(SA.Config.JoinText, 1, true) then return pad end
    end
    return nil
end

---Touches the lobby pad from where you stand, so you drop into the next round without walking there.
function SA.Player.Join.Step()
    local join = SA.Player.Join
    if not SA.Options.AutoJoin then
        join.Status = "Off"
        return
    end
    local root = SA.Player.Root
    local pad = join.Pad()
    if not (root and root.Parent and pad) then
        join.Status = pad and "Waiting for character" or "In a round"
        return
    end
    if (root.Position - pad.Position).Magnitude > SA.Config.JoinRange then
        join.Status = "In a round"
        return
    end
    if osClock() - join.LastTry < SA.Config.JoinRetry then return end
    join.LastTry = osClock()
    join.Status = "Joining"
    firetouchinterest(root, pad, 0)
    task.wait(0.1)
    firetouchinterest(root, pad, 1)
end

SA.Movement = { Booted = false, Dash = nil, Resolving = false }

---@return ModuleScript?  dash helper, searched by name if CombatHelper moved
function SA.Movement.FindDash()
    local client = ReplicatedStorage:FindFirstChild("Client")
    local helper = client and client:FindFirstChild("CombatHelper")
    local dash = helper and helper:FindFirstChild("Dash")
    if dash and dash:IsA("ModuleScript") then return dash end
    helper = ReplicatedStorage:FindFirstChild("CombatHelper", true)
    dash = helper and helper:FindFirstChild("Dash")
    return dash and dash:IsA("ModuleScript") and dash or nil
end

function SA.Movement.ResolveDash()
    local found = SA.Movement.FindDash()
    SA.Movement.Dash = found and GameLib.Require(found) or false
    SA.Movement.Resolving = false
end

---@return table?  dash module once resolved, nil while the single require is still running
function SA.Movement.DashHelper()
    local dash = SA.Movement.Dash
    if dash ~= nil then return dash or nil end
    if SA.Movement.Resolving then return nil end
    SA.Movement.Resolving = true
    task.spawn(SA.Movement.ResolveDash)
    return nil
end

function SA.Movement.OnStepped()
    if not SA.Options.InfiniteDash then return end
    local dash = SA.Movement.DashHelper()
    if dash and dash.RefreshNextDashTime then pcall(dash.RefreshNextDashTime) end
end

function SA.Movement.Start()
    if SA.Movement.Booted then return end
    SA.Movement.Booted = true
    SA.Connect(RunService.Stepped, SA.Movement.OnStepped)
end

SA.Esp = { Count = 0, Entries = {}, Folder = nil }

function SA.Esp.Init()
    local folder = Instance.new("Folder")
    folder.Name = HttpService:GenerateGUID(false)
    Util.Mount(folder)
    SA.Esp.Folder = folder
end

---@return any  stays the same while the entity lives, even when its model streams out
function SA.Esp.KeyOf(entity, char)
    local inst = entity.Instance
    if typeof(inst) == "Instance" then return inst end
    return char or entity
end

---@return table?  row for the overlay, nil for dead, local or missing entities
function SA.Esp.Row(entity)
    if type(entity) ~= "table" or SA.Entity.IsLocal(entity) then return nil end
    local char = SA.Entity.Character(entity)
    local health, maxHealth = SA.Entity.Health(entity)
    if not char or health <= 0 then return nil end

    local player = Players:GetPlayerFromCharacter(char)
    return {
        Model = char,
        Name = player and player.DisplayName or char.Name,
        Health = health,
        MaxHealth = maxHealth > 0 and maxHealth or 100,
        Friendly = SA.Entity.Friendly(entity),
        Root = SA.Entity.Root(entity),
    }
end

function SA.Esp.Drop(entry)
    if not entry then return end
    pcall(function()
        entry.Highlight:Destroy()
        if entry.Gui then entry.Gui:Destroy() end
    end)
end

function SA.Esp.Make(row)
    local highlight = Instance.new("Highlight")
    highlight.FillTransparency = 0.65
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Adornee = row.Model
    highlight.Parent = SA.Esp.Folder

    local entry = { Model = row.Model, Highlight = highlight, Seen = osClock() }
    if row.Root then
        local gui = Instance.new("BillboardGui")
        gui.Size = UDim2.fromOffset(190, 34)
        gui.StudsOffset = Vector3.new(0, 3.5, 0)
        gui.AlwaysOnTop = true
        gui.Adornee = row.Root
        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromScale(1, 1)
        label.BackgroundTransparency = 1
        label.TextStrokeTransparency = 0.4
        label.Font = Enum.Font.GothamBold
        label.TextSize = 13
        label.Parent = gui
        gui.Parent = SA.Esp.Folder
        entry.Gui, entry.Label = gui, label
    end
    return entry
end

function SA.Esp.Clear()
    for key, entry in pairs(SA.Esp.Entries) do
        SA.Esp.Drop(entry)
        SA.Esp.Entries[key] = nil
    end
    SA.Esp.Count = 0
end

function SA.Esp.Step()
    if not SA.Options.Esp then
        if next(SA.Esp.Entries) ~= nil then SA.Esp.Clear() end
        SA.Esp.Count = 0
        return
    end

    local entries, seen, now = SA.Esp.Entries, {}, osClock()
    local mine = SA.Player.Root
    for _, entity in pairs(SA.Entity.List()) do
        local row = SA.Esp.Row(entity)
        if not row or (row.Friendly and not SA.Options.EspTeam) then continue end

        local key = SA.Esp.KeyOf(entity, row.Model)
        local entry = entries[key]
        if not entry or entry.Model ~= row.Model or not entry.Highlight.Parent then
            SA.Esp.Drop(entry)
            entry = SA.Esp.Make(row)
            entries[key] = entry
        end
        seen[key] = true
        entry.Seen = now

        local color = row.Friendly and SA.Config.EspFriendly or SA.Config.EspEnemy
        entry.Highlight.FillColor, entry.Highlight.OutlineColor = color, color
        if entry.Label then
            local distance = (mine and row.Root) and math.floor((row.Root.Position - mine.Position).Magnitude) or 0
            entry.Label.TextColor3 = color
            entry.Label.Text = string.format("%s [%d/%d] %dm", row.Name, math.floor(row.Health), math.floor(row.MaxHealth), distance)
        end
    end

    local count = 0
    for key, entry in pairs(entries) do
        if not seen[key] and (now - entry.Seen > SA.Config.EspGrace or not entry.Model.Parent) then
            SA.Esp.Drop(entry)
            entries[key] = nil
        else
            count += 1
        end
    end
    SA.Esp.Count = count
end

function SA.Esp.GetStatus()
    if not SA.Options.Esp then return "Off" end
    return SA.Esp.Count .. " targets"
end

---@param probe function  re-read until it differs from before or ResultWait runs out
---@return any             value after the wait
local function AwaitChange(before, probe)
    local deadline = osClock() + SA.Config.ResultWait
    local now = probe()
    while now == before and osClock() < deadline do
        task.wait(0.2)
        now = probe()
    end
    return now
end

SA.Shop = { Status = "Off", LastResult = "" }

---@return string[]  case keys the player actually owns (from the gacha store)
function SA.Shop.Cases()
    local service = GameLib.Service.GachaService
    local store = service and service.LocalGachaStore
    local cases = store and store.Data
    if type(cases) ~= "table" then return {} end
    local keys = {}
    for key, entry in pairs(cases) do
        local owned = type(entry) == "table" and entry.Owned or entry
        if tonumber(owned) and owned > 0 then keys[#keys + 1] = tostring(key) end
    end
    table.sort(keys)
    return keys
end

function SA.Shop.Owned(caseKey)
    local service = GameLib.Service.GachaService
    if not service then return 0 end
    local ok, owned = pcall(function() return service.GetGachaCount(caseKey) end)
    return ok and tonumber(owned) or 0
end

---@return number  cases the owned count really dropped by
function SA.Shop.Open(caseKey, count)
    local service = GameLib.Service.GachaService
    if not service then return 0 end
    local before = SA.Shop.Owned(caseKey)
    count = math.min(count, before)
    if count < 1 then return 0 end

    local ok, err = pcall(function() return service.Gacha(caseKey, count) end)
    if not ok then
        warn("[SniperArena] open " .. caseKey .. ": " .. tostring(err))
        return 0
    end
    local after = AwaitChange(before, function() return SA.Shop.Owned(caseKey) end)
    return math.max(before - after, 0)
end

function SA.Shop.OpenAllNow()
    local opened = 0
    for _, caseKey in ipairs(SA.Shop.Cases()) do
        local owned = SA.Shop.Owned(caseKey)
        if owned < 1 then continue end
        opened += SA.Shop.Open(caseKey, math.min(owned, math.max(SA.Options.OpenCount, 1)))
        task.wait(SA.Config.OpenDelay)
    end
    SA.Shop.LastResult = opened > 0 and (opened .. " cases opened") or "no case opened"
    return SA.Shop.LastResult
end

function SA.Shop.Step()
    if not SA.Options.AutoOpenCases then SA.Shop.Status = "Off" return end
    SA.Shop.Status = "Opening owned cases"
    SA.Shop.OpenAllNow()
end

function SA.Shop.GetStatus()
    return SA.Options.AutoOpenCases and SA.Shop.Status or "Off"
end

SA.Sell = { Status = "Off", LastResult = "" }

---@return string?  skin rarity from WrapConfig, nil for base/unknown skins
function SA.Sell.RarityOf(weaponName)
    local skin = tostring(weaponName):match("%.(.+)$")
    local wraps = GameLib.Config.WrapConfig
    local entry = skin and type(wraps) == "table" and wraps[skin]
    return type(entry) == "table" and entry.Rarity or nil
end

---@return string[]  rarity names present in WrapConfig
function SA.Sell.Rarities()
    local wraps = GameLib.Config.WrapConfig
    if type(wraps) ~= "table" then return {} end
    local seen = {}
    for _, entry in pairs(wraps) do
        if type(entry) == "table" and entry.Rarity then seen[tostring(entry.Rarity)] = true end
    end
    return Util.SortedKeys(seen)
end

---@return table[]  owned weapons with uid, rarity, price, wear
function SA.Sell.Inventory()
    local service = GameLib.Service.WeaponService
    local ok, content = pcall(function() return service and service.GetContent() end)
    if not ok or type(content) ~= "table" then return {} end

    local list = {}
    for uid, weapon in pairs(content) do
        if type(weapon) == "table" then
            list[#list + 1] = {
                Uid = uid,
                Name = weapon.Name or tostring(uid),
                Rarity = SA.Sell.RarityOf(weapon.Name),
                Price = tonumber(weapon.Price) or 0,
                Wear = tonumber(weapon.WearFactor) or 0,
            }
        end
    end
    return list
end

---@return table?  skin names of the weapons you hold (the loadout has no inventory id), nil when unknown
function SA.Sell.Equipped()
    local combat = GameLib.Service.CombatService
    if not combat then return nil end
    local ok, weapons = pcall(function() return combat.GetWeapons() end)
    if not ok or type(weapons) ~= "table" then return nil end

    local set, count = {}, 0
    for _, weapon in pairs(weapons) do
        if type(weapon) == "table" and type(weapon.Name) == "string" then
            set[weapon.Name] = true
            count += 1
        end
    end
    return count > 0 and set or nil
end

---@return string[]?  uids to sell, the priciest KeepPerRarity of each rarity stay; nil when equipped is unknown
function SA.Sell.Pick()
    local equipped = SA.Sell.Equipped()
    if not equipped then return nil end
    local wanted = Util.SetFromList(SA.Options.SellRarities)
    local ceiling = SA.Options.MaxSellPrice

    local owned = SA.Sell.Inventory()
    table.sort(owned, function(left, right) return left.Price > right.Price end)

    local kept, uids = {}, {}
    for _, weapon in ipairs(owned) do
        if not (weapon.Rarity and wanted[weapon.Rarity]) or equipped[weapon.Name] then continue end
        kept[weapon.Rarity] = (kept[weapon.Rarity] or 0) + 1
        if kept[weapon.Rarity] <= SA.Options.KeepPerRarity then continue end
        if ceiling <= 0 or weapon.Price <= ceiling then table.insert(uids, weapon.Uid) end
    end
    return uids
end

function SA.Sell.SellNow()
    local service = GameLib.Service.WeaponService
    if not service then SA.Sell.LastResult = "no service" return SA.Sell.LastResult end

    local uids = SA.Sell.Pick()
    if not uids then
        SA.Sell.LastResult = "equipped weapons unknown, nothing sold"
        return SA.Sell.LastResult
    end
    if #uids == 0 then
        SA.Sell.LastResult = "nothing to sell"
        return SA.Sell.LastResult
    end

    local countBefore, coinBefore = #SA.Sell.Inventory(), SA.Player:Coin()
    local ok, err = pcall(function() return service.Sell(uids) end)
    if not ok then
        SA.Sell.LastResult = "sell failed: " .. tostring(err)
        return SA.Sell.LastResult
    end

    local countAfter = AwaitChange(countBefore, function() return #SA.Sell.Inventory() end)
    local coinAfter = SA.Player:Coin()
    local gained = (coinBefore and coinAfter) and (" · +" .. (coinAfter - coinBefore) .. " coin") or ""
    SA.Sell.LastResult = math.max(countBefore - countAfter, 0) .. " sold" .. gained
    return SA.Sell.LastResult
end

function SA.Sell.Step()
    if not SA.Options.AutoSell then SA.Sell.Status = "Off" return end
    SA.Sell.Status = SA.Sell.SellNow()
end

function SA.Sell.GetStatus()
    return SA.Options.AutoSell and SA.Sell.Status or "Off"
end

SA.Collect = { Status = "Off", LastResult = "" }

---@return boolean  false when the game can't answer
function SA.Collect.IsClaimed(questId)
    local service = GameLib.Service.QuestService
    local ok, claimed = pcall(function() return service.IsClaimed(questId) end)
    return ok and claimed == true
end

---@return any[]  quest ids the game marks finished and not yet claimed
function SA.Collect.Claimable()
    local service = GameLib.Service.QuestService
    local quests = GameLib.Config.QuestConfig
    if not (service and type(quests) == "table") then return {} end

    local list = {}
    for questId in pairs(quests) do
        local asked, finished = pcall(function() return service.IsFinished(questId) end)
        if asked and finished and not SA.Collect.IsClaimed(questId) then
            list[#list + 1] = questId
        end
    end
    return list
end

function SA.Collect.ClaimNow()
    local service = GameLib.Service.QuestService
    if not service then SA.Collect.LastResult = "no service" return SA.Collect.LastResult end

    local ids = SA.Collect.Claimable()
    if #ids == 0 then
        SA.Collect.LastResult = "nothing to claim"
        return SA.Collect.LastResult
    end

    local claimed = 0
    for _, questId in ipairs(ids) do
        local ok, err = pcall(function() return service.ClaimReward(questId) end)
        if not ok then
            warn("[SniperArena] claim " .. tostring(questId) .. ": " .. tostring(err))
        elseif AwaitChange(false, function() return SA.Collect.IsClaimed(questId) end) then
            claimed += 1
        end
        task.wait(SA.Config.ClaimDelay)
    end
    SA.Collect.LastResult = claimed .. "/" .. #ids .. " quests claimed"
    return SA.Collect.LastResult
end

function SA.Collect.Step()
    if not SA.Options.AutoClaimQuest then SA.Collect.Status = "Off" return end
    SA.Collect.Status = SA.Collect.ClaimNow()
end

function SA.Collect.GetStatus()
    return SA.Options.AutoClaimQuest and SA.Collect.Status or "Off"
end

SA.Combat = { State = "Idle", Status = "Off", Target = nil, Part = nil, Look = nil, Bound = false, LastShot = 0, Circle = nil, OriginFn = nil, OriginParams = nil, LookSource = nil, LookHolders = nil, LockedSince = 0 }

local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude

function SA.Combat.AimActive()
    return SA.Options.Aimbot == true
end

function SA.Combat.SilentActive()
    return SA.Options.SilentAim == true or SA.Options.Ragebot == true
end

function SA.Combat.Active()
    local opts = SA.Options
    return opts.Aimbot or opts.SilentAim or opts.Ragebot or opts.TriggerBot or opts.ShowFov
end

---@return BasePart?  server hitbox for the chosen bone
function SA.Combat.BonePart(entity, bone)
    local char = SA.Entity.Character(entity)
    if not char then return nil end
    local collider = char:FindFirstChild("Collider")
    bone = bone or SA.Options.AimBone or "Head"
    return collider and (collider:FindFirstChild(bone) or collider:FindFirstChild("Head"))
        or char:FindFirstChild("Head")
        or SA.Entity.Root(entity)
end

function SA.Combat.Filter()
    local cam = Workspace.CurrentCamera
    aimParams.FilterDescendantsInstances = { cam, SA.Entity.Character(SA.Entity.Local()) }
    return cam
end

---@return CFrame, any  where the game fires bullets from, detect tag
function SA.Combat.Origin()
    local originFn = SA.Combat.OriginFn
    if not originFn then
        local camCtrl = GameLib.CameraController
        originFn = camCtrl and camCtrl.GetCombatOriginFn and camCtrl.GetCombatOriginFn()
        SA.Combat.OriginFn = originFn
    end
    if originFn then
        local ok, origin, detect = pcall(originFn)
        if ok and typeof(origin) == "CFrame" then return origin, detect end
    end
    return Workspace.CurrentCamera.CFrame, nil
end

function SA.Combat.Visible(part, char)
    SA.Combat.Filter()
    local origin = SA.Combat.Origin().Position
    local hit = Workspace:Raycast(origin, part.Position - origin, aimParams)
    return hit ~= nil and hit.Instance:IsDescendantOf(char)
end

function SA.Combat.IsEnemy(entity)
    if type(entity) ~= "table" or SA.Entity.IsLocal(entity) then return false end
    if SA.Options.AimTeamCheck and SA.Entity.Friendly(entity) then return false end
    local inst = entity.Instance
    if typeof(inst) == "Instance" and inst:GetAttribute("State") == "Dead" then return false end
    return SA.Entity.Health(entity) > 0
end

---@return Vector3  part position led by its velocity
function SA.Combat.Predict(part)
    local lead = (SA.Options.AimPrediction or 0) / 1000
    if lead <= 0 then return part.Position end
    return part.Position + part.AssemblyLinearVelocity * lead
end

---@return Vector2  screen point the FOV circle is centred on
function SA.Combat.AimCenter(cam)
    if SA.Options.AimPriority == "Mouse" then return UserInputService:GetMouseLocation() end
    return cam.ViewportSize / 2
end

function SA.Combat.UsesFov()
    if SA.Options.Ragebot then return false end
    local mode = SA.Options.AimPriority
    return mode == "Crosshair" or mode == "Mouse"
end

---@return number?  lower is better, nil when the target is filtered out
function SA.Combat.Score(entity, part, cam, center, origin)
    local dist = (part.Position - origin).Magnitude
    if dist > SA.Options.AimMaxDistance then return nil end

    if SA.Combat.UsesFov() then
        local screen, onScreen = cam:WorldToViewportPoint(part.Position)
        if not onScreen then return nil end
        local gap = (Vector2.new(screen.X, screen.Y) - center).Magnitude
        if gap > SA.Options.AimFov then return nil end
        return gap
    end
    if SA.Options.AimPriority == "Health" then
        return SA.Entity.Health(entity) * 10000 + dist
    end
    return dist
end

---@return table?, BasePart?  best target for the chosen priority mode
function SA.Combat.SelectTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local center = SA.Combat.AimCenter(cam)
    local origin = cam.CFrame.Position
    local best, bestPart, bestScore

    for _, entity in pairs(SA.Entity.List()) do
        if not SA.Combat.IsEnemy(entity) then continue end
        local part = SA.Combat.BonePart(entity)
        if not part then continue end
        local score = SA.Combat.Score(entity, part, cam, center, origin)
        if not score or (bestScore and score >= bestScore) then continue end
        if (SA.Options.AimWallCheck or SA.Options.Ragebot) and not SA.Combat.Visible(part, SA.Entity.Character(entity)) then continue end
        best, bestPart, bestScore = entity, part, score
    end
    return best, bestPart
end

local AIM_BIND_NAME = "RVXSniperAim"

function SA.Combat.BindCamera()
    if SA.Combat.Bound then return end
    SA.Combat.Bound = true
    RunService:BindToRenderStep(AIM_BIND_NAME, SA.Config.AimRenderPriority, function()
        local cam = Workspace.CurrentCamera
        local part = SA.Combat.Part
        if not (SA.Combat.AimActive() and part and part.Parent) then
            SA.Combat.Look = nil
            return
        end
        local origin = cam.CFrame.Position
        local want = (SA.Combat.Predict(part) - origin).Unit
        local smooth = math.max(SA.Options.AimSmooth or 1, 1)
        local look = SA.Combat.Look or cam.CFrame.LookVector
        look = smooth <= 1 and want or look:Lerp(want, 1 / smooth).Unit
        SA.Combat.Look = look
        cam.CFrame = CFrame.lookAt(origin, origin + look)
    end)
end

function SA.Combat.UnbindCamera()
    if not SA.Combat.Bound then return end
    SA.Combat.Bound = false
    pcall(function() RunService:UnbindFromRenderStep(AIM_BIND_NAME) end)
end

---@return boolean  crosshair currently on an enemy hitbox
function SA.Combat.CrosshairOnEnemy()
    SA.Combat.Filter()
    local origin = SA.Combat.Origin()
    local hit = Workspace:Raycast(origin.Position, origin.LookVector * SA.Config.TriggerRange, aimParams)
    if not hit then return false end
    for _, entity in pairs(SA.Entity.List()) do
        local char = SA.Entity.Character(entity)
        if char and hit.Instance:IsDescendantOf(char) then return SA.Combat.IsEnemy(entity) end
    end
    return false
end

function SA.Combat.Shooter()
    local combat = GameLib.Service.CombatService
    local weapon = combat and combat.GetCurrentWeapon()
    return weapon, weapon and weapon._Shootable
end

---@return boolean  true when the weapon accepted the shot
function SA.Combat.Fire()
    local now = os.clock()
    if now - SA.Combat.LastShot < SA.Config.FireInterval then return false end
    SA.Combat.LastShot = now

    local _, shooter = SA.Combat.Shooter()
    if not shooter then return false end

    local ok, fired = pcall(shooter.LocalShoot, shooter)
    if not ok then warn("[SniperArena] shoot:", fired) end
    return ok and fired ~= nil
end

SA.Combat.SilentSaved = setmetatable({}, { __mode = "k" })

---@return table?  the game's combat-origin override table
function SA.Combat.OriginOverride()
    if SA.Combat.OriginParams ~= nil then return SA.Combat.OriginParams or nil end
    if not SA.Caps.Upvalues then return nil end
    local camCtrl = GameLib.CameraController
    local ok, holder = pcall(function() return Util.GetUpvalue(camCtrl.GetCombatOriginFn(), 1) end)
    local params = ok and type(holder) == "table" and type(holder.TempParams) == "table" and holder.TempParams
    SA.Combat.OriginParams = params or false
    return params or nil
end

---@return any  what the game's Shoot returns
function SA.Combat.ShootAt(shooter, entity, part, opts)
    local params = SA.Combat.OriginOverride()
    local start = SA.Combat.Origin().Position
    local aim = SA.Combat.Predict(part)
    opts = type(opts) == "table" and opts or {}
    opts.Target = entity.Instance
    opts.TargetHeadshot = part.Name == "Head" or nil
    local ok, localPos = pcall(function() return entity:GetPivot(true):PointToObjectSpace(aim) end)
    if ok then opts.TargetPos = localPos end

    local saved = { params.CameraCFrame, params.SubjectDistance, params.MouseLockOffset }
    params.CameraCFrame, params.SubjectDistance, params.MouseLockOffset = CFrame.lookAt(start, aim), 0, Vector3.zero
    local fired, shot = pcall(shooter.Shoot, shooter, start, (aim - start).Unit, opts)
    params.CameraCFrame, params.SubjectDistance, params.MouseLockOffset = saved[1], saved[2], saved[3]
    if not fired then warn("[SniperArena] silent:", shot) end
    return fired and shot or nil
end

---@return any  same as the game's LocalShoot, bullet sent at the locked target
function SA.Combat.SilentShoot(shooter, opts)
    local saved = SA.Combat.SilentSaved[shooter]
    local entity = SA.Combat.Target
    if not (SA.Combat.SilentActive() and entity and SA.Combat.OriginOverride()) then return saved.Fn(shooter, opts) end
    if math.random(100) > SA.Options.HitChance then return saved.Fn(shooter, opts) end

    local bone = math.random(100) <= SA.Options.HeadChance and "Head" or "Body"
    local part = SA.Combat.BonePart(entity, bone)
    if not (part and part.Parent) then return saved.Fn(shooter, opts) end
    return SA.Combat.ShootAt(shooter, entity, part, opts)
end

---@return CFrame  camera the server is told we look through
function SA.Combat.ReportedLook(...)
    local look = SA.Combat.LookSource(...)
    local part = SA.Combat.Part
    if typeof(look) ~= "CFrame" or not (SA.Combat.SilentActive() and SA.Combat.Target and part and part.Parent) then return look end
    return CFrame.lookAt(look.Position, SA.Combat.Predict(part))
end

---@return table[]  tables that really hold CameraController's functions
function SA.Combat.LookTables()
    local camCtrl = GameLib.CameraController
    local tables = {}
    if type(camCtrl) ~= "table" then return tables end
    if rawget(camCtrl, "GetCFrame") and not table.isfrozen(camCtrl) then tables[1] = camCtrl end
    local meta = Util.GetRawMetatable and Util.GetRawMetatable(camCtrl)
    local index = type(meta) == "table" and rawget(meta, "__index")
    if type(index) == "table" then index = { index } elseif type(index) == "function" and Util.GetUpvalues then index = Util.GetUpvalues(index) else index = {} end
    for _, holder in pairs(index) do
        if type(holder) == "table" and type(rawget(holder, "GetCFrame")) == "function" and not table.isfrozen(holder) then
            tables[#tables + 1] = holder
        end
    end
    return tables
end

function SA.Combat.ApplyLook()
    if SA.Combat.LookSource ~= nil then return end
    local tables = SA.Combat.LookTables()
    if #tables == 0 then
        SA.Combat.LookSource = false
        return
    end
    SA.Combat.LookSource = rawget(tables[1], "GetCFrame")
    SA.Combat.LookHolders = tables
    for _, holder in ipairs(tables) do rawset(holder, "GetCFrame", SA.Combat.ReportedLook) end
end

function SA.Combat.RestoreLook()
    local source = SA.Combat.LookSource
    if not source then
        SA.Combat.LookSource = nil
        return
    end
    for _, holder in ipairs(SA.Combat.LookHolders or {}) do
        if rawget(holder, "GetCFrame") == SA.Combat.ReportedLook then rawset(holder, "GetCFrame", source) end
    end
    SA.Combat.LookSource, SA.Combat.LookHolders = nil, nil
end

function SA.Combat.ApplySilent()
    local _, shooter = SA.Combat.Shooter()
    if type(shooter) ~= "table" or rawget(shooter, "LocalShoot") == SA.Combat.SilentShoot then return end
    if type(shooter.Shoot) ~= "function" then return end
    SA.Combat.SilentSaved[shooter] = { Raw = rawget(shooter, "LocalShoot"), Fn = shooter.LocalShoot }
    rawset(shooter, "LocalShoot", SA.Combat.SilentShoot)
end

function SA.Combat.RestoreSilent()
    for shooter, saved in pairs(SA.Combat.SilentSaved) do
        rawset(shooter, "LocalShoot", saved.Raw)
    end
    table.clear(SA.Combat.SilentSaved)
end

SA.Combat.ScopeSaved = setmetatable({}, { __mode = "k" })

function SA.Combat.ApplyInstantScope()
    local weapon = SA.Combat.Shooter()
    local cfg = weapon and weapon.Config
    if type(cfg) ~= "table" or rawget(cfg, "AimTime") == 0 then return end
    if not SA.Combat.ScopeSaved[cfg] then
        SA.Combat.ScopeSaved[cfg] = { rawget(cfg, "AimTime"), rawget(cfg, "DelayTime") }
    end
    rawset(cfg, "AimTime", 0)
    rawset(cfg, "DelayTime", 0)
end

function SA.Combat.RestoreScope()
    for cfg, saved in pairs(SA.Combat.ScopeSaved) do
        rawset(cfg, "AimTime", saved[1])
        rawset(cfg, "DelayTime", saved[2])
    end
    table.clear(SA.Combat.ScopeSaved)
end

---@return table  { Drawing = circle }, or { Frame = ring } as a Gui circle when Drawing is missing
function SA.Combat.MakeCircle()
    local color = SA.Config.FovColor
    if SA.Caps.Drawing then
        local circle = Drawing.new("Circle")
        circle.Thickness, circle.NumSides, circle.Filled = 1.5, 64, false
        circle.Color = color
        return { Drawing = circle }
    end

    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.BackgroundTransparency = 1
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = ring
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 1.5
    stroke.Parent = ring
    ring.Parent = Util.Overlay()
    return { Frame = ring }
end

function SA.Combat.SetCircleVisible(visible)
    local circle = SA.Combat.Circle
    if not circle then return end
    if circle.Drawing then circle.Drawing.Visible = visible else circle.Frame.Visible = visible end
end

function SA.Combat.UpdateCircle()
    if not SA.Options.ShowFov then
        SA.Combat.SetCircleVisible(false)
        return
    end
    local circle = SA.Combat.Circle
    if not circle then
        circle = SA.Combat.MakeCircle()
        SA.Combat.Circle = circle
    end

    local center = SA.Combat.AimCenter(Workspace.CurrentCamera)
    local radius = SA.Options.AimFov
    if circle.Drawing then
        circle.Drawing.Position, circle.Drawing.Radius, circle.Drawing.Visible = center, radius, true
        return
    end
    circle.Frame.Position = UDim2.fromOffset(center.X, center.Y)
    circle.Frame.Size = UDim2.fromOffset(radius * 2, radius * 2)
    circle.Frame.Visible = true
end

function SA.Combat.DrawCircle()
    local ok, err = pcall(SA.Combat.UpdateCircle)
    if ok then
        SA.Faults.Clear("FOV circle")
    else
        SA.Faults.Report("FOV circle", err, { "ShowFov" })
    end
end

SA.Combat.RecoilSaved = setmetatable({}, { __mode = "k" })
SA.Combat.ZoomSaved = setmetatable({}, { __mode = "k" })

function SA.Combat.ApplyNoRecoil()
    local weapon = SA.Combat.Shooter()
    local cfg = weapon and weapon.Config
    if type(cfg) ~= "table" then return end
    if type(cfg.RecoilZoom) == "number" and cfg.RecoilZoom ~= 0 then
        SA.Combat.ZoomSaved[cfg] = SA.Combat.ZoomSaved[cfg] or cfg.RecoilZoom
        cfg.RecoilZoom = 0
    end
    for _, key in ipairs({ "Recoil", "RecoilAiming" }) do
        local recoil = cfg[key]
        if type(recoil) == "table" and recoil.Degree ~= 0 then
            if SA.Combat.RecoilSaved[recoil] == nil then SA.Combat.RecoilSaved[recoil] = recoil.Degree end
            recoil.Degree = 0
        end
    end
end

SA.Combat.SpreadSaved = setmetatable({}, { __mode = "k" })

function SA.Combat.ZeroSpread()
    return 0
end

function SA.Combat.ApplyNoSpread()
    local _, shooter = SA.Combat.Shooter()
    if type(shooter) ~= "table" or rawget(shooter, "GetCurrentSpread") == SA.Combat.ZeroSpread then return end
    SA.Combat.SpreadSaved[shooter] = { rawget(shooter, "GetCurrentSpread") }
    rawset(shooter, "GetCurrentSpread", SA.Combat.ZeroSpread)
end

function SA.Combat.RestoreSpread()
    for shooter, original in pairs(SA.Combat.SpreadSaved) do
        rawset(shooter, "GetCurrentSpread", original[1])
    end
    table.clear(SA.Combat.SpreadSaved)
end

function SA.Combat.RestoreRecoil()
    for recoil, degree in pairs(SA.Combat.RecoilSaved) do recoil.Degree = degree end
    for cfg, zoom in pairs(SA.Combat.ZoomSaved) do cfg.RecoilZoom = zoom end
    table.clear(SA.Combat.RecoilSaved)
    table.clear(SA.Combat.ZoomSaved)
end

function SA.Combat.Patches()
    if not SA.State.Alive then return end
    local opts = SA.Options

    if opts.NoRecoil then
        SA.Combat.ApplyNoRecoil()
    elseif next(SA.Combat.RecoilSaved) or next(SA.Combat.ZoomSaved) then
        SA.Combat.RestoreRecoil()
    end
    if opts.NoSpread then
        SA.Combat.ApplyNoSpread()
    elseif next(SA.Combat.SpreadSaved) then
        SA.Combat.RestoreSpread()
    end
    if opts.InstantScope or opts.Ragebot or opts.SilentAim then
        SA.Combat.ApplyInstantScope()
    elseif next(SA.Combat.ScopeSaved) then
        SA.Combat.RestoreScope()
    end

    if SA.Combat.SilentActive() then
        SA.Combat.ApplySilent()
        SA.Combat.ApplyLook()
        return
    end
    if next(SA.Combat.SilentSaved) then SA.Combat.RestoreSilent() end
    SA.Combat.RestoreLook()
end

function SA.Combat.Aim(mode)
    local target, part = SA.Combat.SelectTarget()
    if target ~= SA.Combat.Target then SA.Combat.LockedSince = os.clock() end
    SA.Combat.Target, SA.Combat.Part = target, part
    SA.Combat.State = target and "Locked" or "Acquire"
    local char = target and SA.Entity.Character(target)
    SA.Combat.Status = mode .. " · " .. (char and char.Name or "no target")
end

function SA.Combat.Stop()
    SA.Combat.UnbindCamera()
    SA.Combat.Target, SA.Combat.Part = nil, nil
    SA.Combat.State, SA.Combat.Status = "Idle", "Off"
end

function SA.Combat.Step()
    SA.Combat.Patches()
    if not SA.Combat.Active() then
        if SA.Combat.State ~= "Idle" then SA.Combat.Stop() end
        return
    end
    if not SA.Match.InRound() then
        SA.Combat.UnbindCamera()
        SA.Combat.Target, SA.Combat.Part = nil, nil
        SA.Combat.State, SA.Combat.Status = "Wait", "Waiting for round"
        return
    end

    local mode = SA.Match.Info() or "?"
    if SA.Combat.AimActive() then SA.Combat.BindCamera() else SA.Combat.UnbindCamera() end
    if SA.Combat.AimActive() or SA.Combat.SilentActive() then
        SA.Combat.Aim(mode)
    else
        SA.Combat.Target, SA.Combat.Part = nil, nil
        SA.Combat.State, SA.Combat.Status = "Ready", mode .. " · aim idle"
    end

    local settled = SA.Combat.Target ~= nil and os.clock() - SA.Combat.LockedSince >= SA.Config.LookSettle
    local shoot = (SA.Options.Ragebot and settled) or (SA.Options.TriggerBot and SA.Combat.CrosshairOnEnemy())
    if shoot and SA.Combat.Fire() then SA.Combat.State = "Fired" end
end

function SA.Combat.Rest()
    local undo = {
        SA.Combat.Stop, SA.Combat.RestoreRecoil, SA.Combat.RestoreSpread,
        SA.Combat.RestoreScope, SA.Combat.RestoreSilent, SA.Combat.RestoreLook,
    }
    for _, restore in ipairs(undo) do
        Util.Try("combat restore", restore)
    end
end

function SA.Combat.Unload()
    SA.Combat.Rest()
    local circle = SA.Combat.Circle
    SA.Combat.Circle = nil
    if not circle then return end
    if circle.Frame then
        circle.Frame:Destroy()
    else
        pcall(function() circle.Drawing:Remove() end)
    end
end

function SA.Combat.GetStatus()
    return SA.Combat.Status
end

SA.Skin = {
    Catalog = {},
    Types = {},
    Rarities = {},
    Labels = {},
    Chosen = {},
    Saved = setmetatable({}, { __mode = "k" }),
    Status = "Off",
    RarityRank = { Common = 1, UnCommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mystic = 6 },
    Hidden = { Charm = true },
}

---@return string?, string?  weapon type and family, nil for non-weapons
function SA.Skin.Classify(cfg)
    if type(cfg) ~= "table" then return nil end
    local ok, kind, family = pcall(function() return cfg.WeaponType, cfg.Family end)
    if not ok or type(kind) ~= "string" or type(family) ~= "string" then return nil end
    if SA.Skin.Hidden[kind] or family:find("^Base") then return nil end
    return kind, family
end

do
    local configs = GameLib.Config.WeaponConfig or {}
    for key, cfg in pairs(configs) do
        if type(key) ~= "string" then continue end
        local kind, family = SA.Skin.Classify(cfg)
        if not kind then continue end
        local byFamily = SA.Skin.Catalog[kind]
        if not byFamily then
            byFamily = {}
            SA.Skin.Catalog[kind] = byFamily
            table.insert(SA.Skin.Types, kind)
        end
        byFamily[family] = byFamily[family] or {}
        local rarity = tostring(cfg.Rarity or "Common")
        table.insert(byFamily[family], { key, rarity, type(cfg.Display) == "string" and cfg.Display or key })
        if not table.find(SA.Skin.Rarities, rarity) then table.insert(SA.Skin.Rarities, rarity) end
    end
    table.sort(SA.Skin.Types)
    table.sort(SA.Skin.Rarities, function(left, right)
        local rankLeft, rankRight = SA.Skin.RarityRank[left] or 0, SA.Skin.RarityRank[right] or 0
        if rankLeft ~= rankRight then return rankLeft > rankRight end
        return left < right
    end)
    for _, byFamily in pairs(SA.Skin.Catalog) do
        for _, list in pairs(byFamily) do
            table.sort(list, function(left, right)
                local rankLeft, rankRight = SA.Skin.RarityRank[left[2]] or 0, SA.Skin.RarityRank[right[2]] or 0
                if rankLeft ~= rankRight then return rankLeft > rankRight end
                return left[3] < right[3]
            end)
        end
    end
end

function SA.Skin.Families(kind)
    return Util.SortedKeys(SA.Skin.Catalog[kind])
end

---@param rarities table?  set of rarities to show, empty = all
---@return string[]  labels for the dropdown, best rarity first
function SA.Skin.List(kind, family, rarities)
    local list = SA.Skin.Catalog[kind] and SA.Skin.Catalog[kind][family]
    local names = {}
    if not list then return names end
    local filter = rarities and next(rarities) ~= nil and rarities or nil
    for _, skin in ipairs(list) do
        if filter and not filter[skin[2]] then continue end
        local label = string.format("[%s] %s", skin[2], skin[3])
        if SA.Skin.Labels[label] and SA.Skin.Labels[label] ~= skin[1] then label = label .. " · " .. skin[1] end
        SA.Skin.Labels[label] = skin[1]
        names[#names + 1] = label
    end
    return names
end

function SA.Skin.Choose(family, label)
    SA.Skin.Chosen[family] = label and SA.Skin.Labels[label] or nil
end

function SA.Skin.ClearAll()
    table.clear(SA.Skin.Chosen)
end

---@return table[]  every weapon the local player carries
function SA.Skin.Carried()
    local combat = GameLib.Service.CombatService
    local ok, weapons = pcall(function() return combat.GetWeapons() end)
    local list = {}
    if ok and type(weapons) == "table" then
        for _, weapon in pairs(weapons) do
            if type(weapon) == "table" and weapon.Name then list[#list + 1] = weapon end
        end
    end
    local held = combat and combat.GetCurrentWeapon()
    if held and not table.find(list, held) then list[#list + 1] = held end
    return list
end

function SA.Skin.Rebuild(weapon)
    local controllers = GameLib.WeaponController
    local entity = GameLib.Service.EntityService.LocalEntity
    if not (controllers and entity and weapon.Controller) then return end
    weapon.Controller:Destroy()
    controllers.Create(entity, weapon)
end

function SA.Skin.Apply(weapon, key)
    local cfg = GameLib.Config.WeaponConfig[key]
    if not cfg then return end
    if not SA.Skin.Saved[weapon] then SA.Skin.Saved[weapon] = { weapon.Name, weapon.Config } end
    weapon.Name, weapon.Config = key, cfg
    SA.Skin.Rebuild(weapon)
end

function SA.Skin.Revert(weapon)
    local saved = SA.Skin.Saved[weapon]
    if not saved then return end
    weapon.Name, weapon.Config = saved[1], saved[2]
    SA.Skin.Saved[weapon] = nil
    SA.Skin.Rebuild(weapon)
end

function SA.Skin.Restore()
    for weapon in pairs(SA.Skin.Saved) do SA.Skin.Revert(weapon) end
end

function SA.Skin.Step()
    if not SA.Options.SkinChanger then
        if next(SA.Skin.Saved) then SA.Skin.Restore() end
        SA.Skin.Status = "Off"
        return
    end

    local applied = 0
    for _, weapon in ipairs(SA.Skin.Carried()) do
        local saved = SA.Skin.Saved[weapon]
        local originalCfg = saved and saved[2] or weapon.Config
        local _, family = SA.Skin.Classify(originalCfg)
        local key = family and SA.Skin.Chosen[family]
        if key then
            if weapon.Name ~= key then SA.Skin.Apply(weapon, key) end
            applied += 1
        elseif saved then
            SA.Skin.Revert(weapon)
        end
    end
    SA.Skin.Status = applied > 0 and (applied .. " weapon(s) skinned") or "Pick a skin"
end

function SA.Skin.GetStatus()
    return SA.Skin.Status
end

-- ============================================================
-- UI: ยูไอของ core.lua (WindUI)
-- ส่วนนี้คือ "ตัวแปลง" เท่านั้น ถ้า API ของ core.lua ต่างจากนี้ แก้ที่ฟังก์ชันด้านบนสุดของส่วนนี้จุดเดียว
-- ============================================================

SA.UI = { Labels = {}, Shown = {}, Stats = { Cases = 0, Quests = 0 }, SkinRefill = {} }
local Controls, KeyBinds = {}, {}
SA.Controls = Controls

function Notify(text)
    if WindUI then
        pcall(function()
            WindUI:Notify({ Title = "Sniper Arena", Content = tostring(text), Duration = 5 })
        end)
    end
end

function T(en, th)
    return th
end

local function Tab(window, title, icon)
    -- แท็บของแมพต้องอยู่ในหมวด "แมพ" (Window.RVXGameSection) ไม่ใช่หมวด "การตั้งค่า"
    local parent = window.RVXGameSection or window
    return parent:Tab({ Title = title, Icon = icon })
end

local function Box(tab, title)
    return tab:Section({ Title = title })
end

---@param o table  Callback(value) runs after the matching SA.Options key is updated
local function NewControl(idx, default, o)
    local ctrl = { Idx = idx, Default = default, Value = default, Callback = o.Callback }
    Controls[idx] = ctrl

    ---@param fromWidget boolean?  true when the widget itself changed, so it must not be pushed back
    function ctrl.Set(v, fromWidget)
        if v == ctrl.Value and type(v) ~= "table" then
            return
        end
        ctrl.Value = v

        if ctrl.Blocked and v == true then
            Notify(ctrl.Blocked)
            task.defer(ctrl.Set, false)
            return
        end

        if SA.Options[idx] ~= nil then
            SA.Options[idx] = v
        end
        if ctrl.Push and not fromWidget then
            pcall(ctrl.Push, v)
        end
        if ctrl.Callback then
            local ok, err = pcall(ctrl.Callback, v)
            if not ok then warn("[SniperArena] " .. idx .. ":", err) end
        end
    end

    function ctrl.SetValue(_, v)
        ctrl.Set(v)
    end

    return ctrl
end

local function BindKey(section, idx, key, mode)
    local bind = { key = key, mode = mode }
    KeyBinds[idx] = bind
    pcall(function()
        section:Keybind({
            Title = "Keybind",
            Value = bind.key,
            Callback = function(k)
                bind.key = tostring(k)
            end,
        })
    end)
end

local function Toggle(section, idx, o)
    local ctrl = NewControl(idx, o.Default == true, o)
    local widget = section:Toggle({
        Title = o.Text,
        Desc = o.Description,
        Default = ctrl.Value,
        Callback = function(v)
            ctrl.Set(v, true)
        end,
    })
    ctrl.Push = function(v)
        widget:Set(v)
    end
    if o.Key then
        BindKey(section, idx, o.Key.Default, o.Key.Mode)
    end
    return ctrl
end

local function Dropdown(section, idx, o)
    local values = o.Values or {}
    local default = o.Default
    if default == nil and not o.NoDefault then
        default = o.Multi and {} or values[1]
    end
    local ctrl = NewControl(idx, default, o)
    local widget = section:Dropdown({
        Title = o.Text,
        Desc = o.Description,
        Values = values,
        Value = ctrl.Value,
        Multi = o.Multi == true,
        AllowNone = true,
        Callback = function(v)
            ctrl.Set(v, true)
        end,
    })
    ctrl.Push = function(v)
        widget:Select(v)
    end
    ctrl.Refresh = function(list)
        pcall(function()
            widget:Refresh(list)
        end)
    end
    return ctrl
end

local function Slider(section, idx, o)
    local ctrl = NewControl(idx, o.Default, o)
    local widget = section:Slider({
        Title = o.Text,
        Desc = o.Description,
        Step = o.Step or 1,
        Value = { Min = o.Min, Max = o.Max, Default = ctrl.Value },
        Callback = function(v)
            ctrl.Set(tonumber(v) or ctrl.Value, true)
        end,
    })
    ctrl.Push = function(v)
        widget:Set(v)
    end
    return ctrl
end

local function Button(section, o)
    section:Button({
        Title = o.Text,
        Callback = function()
            task.spawn(o.Func)
        end,
    })
end

local function Label(section, text)
    local p = section:Paragraph({ Title = text })
    return {
        SetText = function(_, t)
            pcall(function()
                p:SetTitle(t)
            end)
        end,
    }
end

---@param key string  entry in UI.Labels, only redrawn when the text changes
local function Show(key, text)
    local label = SA.UI.Labels[key]
    text = tostring(text)
    if not label or SA.UI.Shown[key] == text then return end
    SA.UI.Shown[key] = text
    label:SetText(text)
end

---@return table  rarities to sell: every known rarity not kept
function SA.UI.SellSet(keep)
    local kept, sell = Util.SetFromList(keep), {}
    for _, rarity in ipairs(SA.Sell.Rarities()) do
        if not kept[rarity] then sell[rarity] = true end
    end
    return sell
end

function SA.UI.SampleStats()
    local cases = 0
    for _, caseKey in ipairs(SA.Shop.Cases()) do
        cases += SA.Shop.Owned(caseKey)
    end
    SA.UI.Stats.Cases = cases
    SA.UI.Stats.Quests = #SA.Collect.Claimable()
end

local function BuildMainTab(window)
    local tab = Tab(window, T("Main", "หลัก"), "star")

    local status = Box(tab, T("Status", "สถานะ"))
    SA.UI.Labels.Esp = Label(status, "ESP: -")
    SA.UI.Labels.Combat = Label(status, "การต่อสู้: -")
    SA.UI.Labels.Skin = Label(status, "สกิน: -")
    SA.UI.Labels.Economy = Label(status, "เศรษฐกิจ: -")

    local live = Box(tab, T("Live", "ตัวเลขสด"))
    SA.UI.Labels.Targets = Label(live, "ศัตรูที่เห็น: 0")
    SA.UI.Labels.Cases = Label(live, "กล่องที่มี: 0")
    SA.UI.Labels.Quests = Label(live, "เควสต์รอรับ: 0")
end

local function BuildCombatTab(window)
    local tab = Tab(window, T("Combat", "ต่อสู้"), "crosshair")

    local aim = Box(tab, T("Aimbot", "เล็งอัตโนมัติ"))
    Toggle(aim, "Aimbot", {
        Text = T("Aimbot", "เล็งอัตโนมัติ"),
        Description = T("Locks onto the enemy nearest your crosshair", "ล็อกศัตรูที่ใกล้เป้าเล็งที่สุด"),
        Key = { Default = "None", Mode = "Hold" },
    })
    Dropdown(aim, "AimPriority", { Text = T("Target priority", "เลือกเป้าตาม"), Values = { "Crosshair", "Mouse", "Distance", "Health" }, Default = "Crosshair" })
    Slider(aim, "AimMaxDistance", { Text = T("Max aim distance", "ระยะเล็งสูงสุด"), Min = 50, Max = 2000, Default = 1000 })
    Dropdown(aim, "AimBone", { Text = T("Aim part", "จุดเล็ง"), Values = { "Head", "Body", "Arm", "Leg" }, Default = "Head" })
    Slider(aim, "AimSmooth", { Text = T("Smoothness", "ความนุ่ม"), Min = 1, Max = 20, Default = 1 })
    Slider(aim, "AimPrediction", { Text = T("Prediction (ms)", "เล็งดักหน้า (ms)"), Min = 0, Max = 200, Default = 60 })
    Slider(aim, "AimFov", { Text = T("FOV", "ระยะมอง (px)"), Min = 20, Max = 600, Default = 150 })
    Toggle(aim, "ShowFov", { Text = T("Show FOV circle", "แสดงวงระยะมอง") })
    Toggle(aim, "AimWallCheck", { Text = T("Visible only", "เฉพาะที่มองเห็น"), Default = true })
    Toggle(aim, "AimTeamCheck", { Text = T("Team check", "เช็คทีม"), Default = true })

    local rage = Box(tab, T("Rage", "เรจ"))
    Toggle(rage, "Ragebot", {
        Text = T("Ragebot", "เรจบอท"),
        Description = T("Shoots every visible enemy on its own, view stays still", "ยิงศัตรูทุกตัวที่มองเห็นเอง กล้องไม่ขยับ"),
        Key = { Default = "None", Mode = "Toggle" },
    })
    Toggle(rage, "SilentAim", {
        Text = T("Silent aim", "ไซเลนต์เอม"),
        Description = T("Shots land on the target inside the FOV, your view never moves", "กระสุนเข้าเป้าในวง FOV กล้องไม่ขยับเลย"),
        Key = { Default = "None", Mode = "Toggle" },
    })
    Slider(rage, "HitChance", { Text = T("Hit chance (%)", "โอกาสยิงโดน (%)"), Min = 0, Max = 100, Default = 100 })
    Slider(rage, "HeadChance", { Text = T("Headshot chance (%)", "โอกาสเข้าหัว (%)"), Min = 0, Max = 100, Default = 100 })
    Toggle(rage, "InstantScope", { Text = T("Fast scope", "เปิดสโคปเร็ว"), Description = T("Cuts the wait before the scope is ready", "ลดเวลารอก่อนสโคปพร้อมยิง") })

    local fire = Box(tab, T("Firing", "การยิง"))
    Toggle(fire, "TriggerBot", {
        Text = T("Trigger bot", "ยิงอัตโนมัติ"),
        Description = T("Fires the moment your crosshair is on an enemy", "ยิงทันทีเมื่อเป้าเล็งทับศัตรู"),
        Key = { Default = "None", Mode = "Toggle" },
    })
    Toggle(fire, "NoSpread", { Text = T("No spread", "ยิงไม่กระจาย"), Description = T("Shots stay accurate while moving or jumping", "ยิงแม่นแม้ตอนเดินหรือกระโดด") })
    Toggle(fire, "NoRecoil", { Text = T("No recoil", "ไม่มีแรงถีบ"), Description = T("Camera no longer kicks when firing", "กล้องไม่เด้งตอนยิง") })
end

local function BuildPlayerTab(window)
    local tab = Tab(window, T("Player", "ผู้เล่น"), "user")

    local util = Box(tab, T("Utility", "อรรถประโยชน์"))
    Toggle(util, "FastRespawn", { Text = T("Fast respawn", "เกิดใหม่เร็ว"), Description = T("Back in the fight the moment you die", "กลับเข้าสนามทันทีที่ตาย") })
    Toggle(util, "AutoJoin", { Text = T("Auto join round", "เข้ารอบอัตโนมัติ"), Description = T("Joins the next round from the lobby by itself", "เข้ารอบถัดไปจากล็อบบี้เอง") })
    Toggle(util, "AntiAfk", {
        Text = T("Anti AFK", "กันหลุด AFK"),
        Callback = function(on)
            if on then SA.Player.AntiAfk.Start() else SA.Player.AntiAfk.Stop() end
        end,
    })

    local move = Box(tab, T("Movement", "การเคลื่อนที่"))
    Toggle(move, "InfiniteDash", { Text = T("Infinite dash", "พุ่งไม่จำกัด"), Description = T("Dash again without waiting (FFA/TDM)", "พุ่งซ้ำได้ไม่ต้องรอ (FFA/TDM)") })
end

SA.UI.SkinKinds = {
    Sniper = { "Snipers", "สไนเปอร์" },
    Rifle = { "Rifles", "ไรเฟิล" },
    Melee = { "Knives", "มีด" },
    Glove = { "Gloves", "ถุงมือ" },
}

---@param kind string  WeaponType from the game config
local function BuildSkinGroup(tab, kind)
    local meta = SA.UI.SkinKinds[kind] or { kind, kind }
    local box = Box(tab, T(meta[1], meta[2]))
    local families = SA.Skin.Families(kind)
    local weaponIdx, skinIdx = "Skin" .. kind .. "Weapon", "Skin" .. kind .. "Pick"

    local function Family()
        local picker = Controls[weaponIdx]
        return picker and picker.Value
    end

    local function Refill()
        local picker = Controls[skinIdx]
        if picker then
            picker.Refresh(SA.Skin.List(kind, Family(), Util.SetFromList(SA.Options.SkinRarities)))
        end
    end
    table.insert(SA.UI.SkinRefill, Refill)

    Dropdown(box, weaponIdx, {
        Text = T("Weapon", "อาวุธ"),
        Values = families,
        Default = families[1],
        Callback = function() Refill() end,
    })
    Dropdown(box, skinIdx, {
        Text = T("Skin", "สกิน"),
        Values = SA.Skin.List(kind, families[1], {}),
        NoDefault = true,
        Callback = function(label)
            if Family() then SA.Skin.Choose(Family(), label) end
        end,
    })
    Button(box, { Text = T("Use default skin", "ใช้สกินเดิม"), Func = function()
        if Family() then SA.Skin.Choose(Family(), nil) end
        Controls[skinIdx].Set(nil)
    end })
end

local function BuildVisualsTab(window)
    local tab = Tab(window, T("Visuals", "ภาพ"), "eye")

    local esp = Box(tab, "ESP")
    Toggle(esp, "Esp", { Text = T("Enemy ESP", "มองเห็นศัตรู"), Description = T("Outline, name, health and distance", "เส้นขอบ ชื่อ เลือด และระยะ") })
    Toggle(esp, "EspTeam", { Text = T("Show teammates", "แสดงเพื่อนร่วมทีม") })
end

local function BuildSkinsTab(window)
    local tab = Tab(window, T("Skins", "สกิน"), "palette")

    local main = Box(tab, T("Skin Changer", "เปลี่ยนสกิน"))
    Toggle(main, "SkinChanger", { Text = T("Skin changer", "เปลี่ยนสกิน"), Description = T("Pick any skin per weapon, only you see it", "เลือกสกินรายอาวุธได้ทุกแบบ เห็นแค่ตัวเอง") })
    Dropdown(main, "SkinRarities", {
        Text = T("Show rarities", "แสดงเฉพาะ rarity"),
        Description = T("Empty shows everything", "ไม่เลือก = แสดงทั้งหมด"),
        Values = SA.Skin.Rarities,
        Multi = true,
        Callback = function()
            for _, refill in ipairs(SA.UI.SkinRefill) do refill() end
        end,
    })
    Button(main, { Text = T("Reset all skins", "คืนสกินเดิมทั้งหมด"), Func = function()
        SA.Skin.ClearAll()
        for _, kind in ipairs(SA.Skin.Types) do
            local picker = Controls["Skin" .. kind .. "Pick"]
            if picker then picker.Set(nil) end
        end
    end })

    for _, kind in ipairs(SA.Skin.Types) do
        Util.Try("skins " .. kind, BuildSkinGroup, tab, kind)
    end
end

local function BuildEconomyTab(window)
    local tab = Tab(window, T("Economy", "เศรษฐกิจ"), "shopping-cart")

    local cases = Box(tab, T("Cases", "กล่องสุ่ม"))
    Toggle(cases, "AutoOpenCases", { Text = T("Auto open owned cases", "เปิดกล่องที่มีอัตโนมัติ") })
    Slider(cases, "OpenCount", { Text = T("Open per case", "เปิดต่อกล่อง"), Min = 1, Max = 10, Default = 1 })
    Button(cases, { Text = T("Open All Now", "เปิดทั้งหมดตอนนี้"), Func = function()
        Notify(SA.Shop.OpenAllNow())
    end })

    local sell = Box(tab, T("Sell", "ขาย"))
    SA.Options.SellRarities = SA.UI.SellSet({})
    Dropdown(sell, "KeepRarities", {
        Text = T("Never sell", "ไม่ขาย"),
        Description = T("Selected rarities are always kept", "rarity ที่เลือกจะเก็บไว้เสมอ"),
        Values = SA.Sell.Rarities(),
        Multi = true,
        Callback = function(list)
            SA.Options.SellRarities = SA.UI.SellSet(list)
        end,
    })
    Toggle(sell, "AutoSell", { Text = T("Auto sell", "ขายอัตโนมัติ") })
    Slider(sell, "MaxSellPrice", { Text = T("Max price to sell", "ราคาสูงสุดที่ขาย (0 = ไม่จำกัด)"), Min = 0, Max = 100000, Default = 500, Step = 50 })
    Slider(sell, "KeepPerRarity", { Text = T("Keep per rarity", "เก็บต่อ rarity"), Min = 0, Max = 20, Default = 0 })
    Button(sell, { Text = T("Sell Now", "ขายตอนนี้"), Func = function()
        Notify(SA.Sell.SellNow())
    end })
    Button(sell, { Text = T("Refresh rarities", "รีเฟรช rarity"), Func = function()
        local keep = Controls.KeepRarities
        keep.Refresh(SA.Sell.Rarities())
        SA.Options.SellRarities = SA.UI.SellSet(keep.Value)
    end })

    local quest = Box(tab, T("Quests", "เควสต์"))
    Toggle(quest, "AutoClaimQuest", { Text = T("Auto claim quests", "รับรางวัลเควสต์อัตโนมัติ") })
    Button(quest, { Text = T("Claim Now", "รับตอนนี้"), Func = function()
        Notify(SA.Collect.ClaimNow())
    end })
end

local function BuildTabs(window)
    Util.Try("main tab", BuildMainTab, window)
    Util.Try("combat tab", BuildCombatTab, window)
    Util.Try("player tab", BuildPlayerTab, window)
    Util.Try("visuals tab", BuildVisualsTab, window)
    Util.Try("skins tab", BuildSkinsTab, window)
    Util.Try("economy tab", BuildEconomyTab, window)
end

---Switches that need something this executor or this game version does not have are blocked with the reason.
local function BlockUnavailable()
    local unsupported = T("Not available on this executor", "ใช้กับ executor นี้ไม่ได้")
    local outdated = T("Changed by a game update, wait for a script update", "เกมอัปเดตแล้ว รอสคริปต์อัปเดต")

    for module, features in pairs(SA.Config.ModuleFeatures) do
        local missing = GameLib.Missing[module]
        if not missing then continue end
        for _, idx in ipairs(features) do
            if Controls[idx] then Controls[idx].Blocked = missing == "Absent" and outdated or unsupported end
        end
    end

    for _, idx in ipairs({ "SilentAim", "Ragebot" }) do
        if Controls[idx] and not (SA.Caps.Upvalues and SA.Caps.LookSpoof) then Controls[idx].Blocked = unsupported end
    end
    if Controls.AutoJoin and not SA.Caps.Touch then Controls.AutoJoin.Blocked = unsupported end

    if not SA.Movement.FindDash() then
        warn("[SniperArena] module CombatHelper.Dash not found, Infinite dash is blocked")
        if Controls.InfiniteDash then Controls.InfiniteDash.Blocked = outdated end
    end
end

local function RefreshStatus()
    Show("Esp", "ESP: " .. SA.Esp.GetStatus())
    Show("Combat", "การต่อสู้: " .. SA.Combat.GetStatus())
    Show("Skin", "สกิน: " .. SA.Skin.GetStatus())
    Show("Economy", string.format("เศรษฐกิจ: %s | %s | %s", SA.Shop.GetStatus(), SA.Sell.GetStatus(), SA.Collect.GetStatus()))
    Show("Targets", "ศัตรูที่เห็น: " .. SA.Esp.Count)
    Show("Cases", "กล่องที่มี: " .. SA.UI.Stats.Cases)
    Show("Quests", "เควสต์รอรับ: " .. SA.UI.Stats.Quests)
end

local function ShowHalted()
    local queue = SA.State.Halted
    if #queue == 0 then return end
    local stopped = table.clone(queue)
    table.clear(queue)

    for _, halt in ipairs(stopped) do
        local name, reason, toggles = halt[1], halt[2], halt[3]
        for _, key in ipairs(toggles) do
            local control = Controls[key]
            if control and control.Value == true then
                control.Set(false)
            end
        end
        Notify(name .. " stopped: " .. reason)
    end
end

local function StartJobs()
    local cfg = SA.Config
    SA.Scheduler.Every("Combat", 0.03, SA.Combat.Step, cfg.CombatToggles, SA.Combat.Rest)
    SA.Scheduler.Every("ESP", cfg.EspInterval, SA.Esp.Step, { "Esp" }, SA.Esp.Clear)
    SA.Scheduler.Every("Fast Respawn", 0.1, SA.Player.Respawn.Step, { "FastRespawn" })
    SA.Scheduler.Every("Auto Join", 1, SA.Player.Join.Step, { "AutoJoin" })
    SA.Scheduler.Every("Skin Changer", 0.5, SA.Skin.Step, { "SkinChanger" }, SA.Skin.Restore)
    SA.Scheduler.Every("Auto Open Cases", cfg.EconomyInterval, SA.Shop.Step, { "AutoOpenCases" })
    SA.Scheduler.Every("Auto Sell", cfg.EconomyInterval, SA.Sell.Step, { "AutoSell" })
    SA.Scheduler.Every("Auto Claim Quests", cfg.EconomyInterval, SA.Collect.Step, { "AutoClaimQuest" })
    SA.Scheduler.Every("Live stats", cfg.EconomyInterval, SA.UI.SampleStats)
    Util.Try("scheduler", SA.Scheduler.Boot)
end

function SA.Unload()
    SA.State.Alive = false
    for key, value in pairs(SA.Options) do
        if value == true then SA.Options[key] = false end
    end
    SA.Combat.Unload()
    SA.Skin.Restore()
    SA.Esp.Clear()
    for _, connection in ipairs(SA.State.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(SA.State.Connections)

    if SA.Esp.Folder then pcall(function() SA.Esp.Folder:Destroy() end) end
    local overlay = SA.State.Overlay
    SA.State.Overlay = nil
    if overlay then overlay:Destroy() end
    if environment.RVXSniperArenaUnload == SA.Unload then environment.RVXSniperArenaUnload = nil end
end

---main.lua calls this with the core's Window and WindUI
function M.Init(Window, UI)
    WindUI = UI

    SA.Util.Try("esp", SA.Esp.Init)
    BuildTabs(Window)
    BlockUnavailable()

    SA.Connect(UserInputService.InputBegan, function(input, processed)
        if processed then return end
        for idx, bind in pairs(KeyBinds) do
            if bind.key and bind.key ~= "None" and input.KeyCode.Name == bind.key then
                local control = Controls[idx]
                if control then
                    if bind.mode == "Hold" then
                        if not bind.held then
                            bind.held = true
                            bind.prev = control.Value
                        end
                        control.Set(true)
                    else
                        control.Set(not control.Value)
                    end
                end
            end
        end
    end)
    SA.Connect(UserInputService.InputEnded, function(input)
        for idx, bind in pairs(KeyBinds) do
            local control = Controls[idx]
            if bind.mode == "Hold" and control and bind.held and input.KeyCode.Name == bind.key then
                bind.held = false
                control.Set(bind.prev == true)
            end
        end
    end)

    SA.Connect(LocalPlayer.CharacterAdded, function(character)
        SA.Player.Respawn.Reset()
        SA.Player:Bind(character)
    end)
    SA.Connect(RunService.RenderStepped, SA.Combat.DrawCircle)
    if LocalPlayer.Character then
        task.spawn(SA.Player.Bind, SA.Player, LocalPlayer.Character)
    end

    Util.Try("movement", SA.Movement.Start)
    StartJobs()

    task.spawn(function()
        while SA.State.Alive do
            Util.Try("status", RefreshStatus)
            Util.Try("halts", ShowHalted)
            task.wait(SA.Config.StatusInterval)
        end
    end)

    environment.RVXSniperArenaUnload = SA.Unload
    Notify(T("Loaded", "โหลดเรียบร้อย"))
end

return M
