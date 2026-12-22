--====================================================================
--  KOYOX PURE-STREAM LAUNCHER v4.0 | Ultra-Light & Instant (~0.5s)
--  Run ONE line:
--    loadstring(game:HttpGet("https://raw.githubusercontent.com/Kyzxcv/KoYoX-Hub/main/Load.lua"))()
--  Zero disk bloat: streams ONLY KoYoX_UI + Hub.lua in parallel in RAM!
--  Every game & ESP runs on-demand via its own standalone run/<Name>.lua!
--====================================================================

local env = (getgenv and getgenv()) or _G

local REPO = (env and type(env.KOYOX_REPO) == "string" and env.KOYOX_REPO ~= "") and env.KOYOX_REPO
	or "Kyzxcv/KoYoX-Hub"
local BRANCH = (env and type(env.KOYOX_BRANCH) == "string" and env.KOYOX_BRANCH ~= "") and env.KOYOX_BRANCH or "main"
local RAW_BASE = string.format("https://raw.githubusercontent.com/%s/%s/", REPO, BRANCH)

if env then
	env.__KOYOX_REPO   = REPO
	env.__KOYOX_BRANCH = BRANCH
	env.__KOYOX_RAW    = RAW_BASE
	env.__KOYOX_MEM    = env.__KOYOX_MEM or {}
end

local MEM = (env and env.__KOYOX_MEM) or {}

local function normKey(p)
	return (tostring(p or ""):gsub("\\", "/"):gsub("^KoYoX/", ""))
end

local function httpGetRaw(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and #res > 0 then return true, res end
	local reqFn = (env and (env.request or env.http_request or (env.syn and env.syn.request)))
		or request or http_request
	if type(reqFn) == "function" then
		local okR, resp = pcall(reqFn, { Url = url, Method = "GET" })
		if okR and type(resp) == "table" and tonumber(resp.StatusCode) == 200 and type(resp.Body) == "string" then
			return true, resp.Body
		end
	end
	return false, tostring(res)
end

-- Shared RAM Stream Runner (used by Load.lua and every run/<Game>.lua!)
local function runStream(fileList, entryKey, forceRefresh)
	local bust = "?t=" .. tostring(os.time())
	local toFetch = {}
	for _, it in ipairs(fileList) do
		local k = normKey(it.key)
		if forceRefresh or MEM[k] == nil then
			table.insert(toFetch, { key = k, url = RAW_BASE .. it.remote })
		end
	end

	-- Fetch required files in parallel directly into RAM (zero writefile!)
	if #toFetch > 0 then
		local done, total = 0, #toFetch
		for _, f in ipairs(toFetch) do
			task.spawn(function()
				local ok, body = httpGetRaw(f.url .. bust)
				if ok then MEM[f.key] = body end
				done = done + 1
			end)
		end
		local deadline = os.clock() + 20
		while done < total and os.clock() < deadline do
			task.wait(0.03)
		end
	end

	local ek = normKey(entryKey)
	local src = MEM[ek]
	if type(src) ~= "string" or src == "" then
		warn("[KoYoX Stream] Failed to stream: " .. tostring(entryKey))
		return false
	end

	-- Sandboxed virtual file layer: checks RAM cache first, falls back to disk for user configs/JSON!
	local origIsfile   = isfile
	local origLoadfile = loadfile
	local origReadfile = readfile
	local baseEnv      = (getfenv and getfenv(0)) or _G
	local vEnv
	vEnv = setmetatable({
		isfile = function(p)
			if MEM[normKey(p)] ~= nil then return true end
			return origIsfile and origIsfile(p) or false
		end,
		readfile = function(p)
			local k = normKey(p)
			if MEM[k] ~= nil then return MEM[k] end
			return origReadfile and origReadfile(p)
		end,
		loadfile = function(p)
			local k = normKey(p)
			if MEM[k] ~= nil then
				local fn, err = loadstring(MEM[k], "@" .. tostring(p))
				if fn and setfenv then pcall(setfenv, fn, vEnv) end
				return fn, err
			end
			return origLoadfile and origLoadfile(p)
		end,
	}, { __index = baseEnv, __newindex = baseEnv })

	local mainFn, cErr = loadstring(src, "@" .. tostring(entryKey))
	if not mainFn then
		warn("[KoYoX Stream] Compile error in " .. tostring(entryKey) .. ": " .. tostring(cErr))
		return false
	end
	if setfenv then pcall(setfenv, mainFn, vEnv) end
	local okRun, rErr = pcall(mainFn)
	if not okRun then
		warn("[KoYoX Stream] Runtime error in " .. tostring(entryKey) .. ": " .. tostring(rErr))
		return false
	end
	return true
end

if env then
	env.__KOYOX_RUN_STREAM = runStream
end

-- Dev PC Local-First: if local Hub.lua + KoYoX_UI.lua exist on disk, launch instantly (0ms)!
if isfile and loadfile and isfile("KoYoX/Hub.lua") and isfile("KoYoX/KoYoX_UI.lua") and isfile("KoYoX/FileBridge.lua") then
	local fn, err = loadfile("KoYoX/Hub.lua")
	if fn then
		task.spawn(function() pcall(fn) end)
		return
	else
		warn("[KoYoX Local] Hub error: " .. tostring(err))
	end
end

-- Cloud Instant Boot: streams ONLY 2 files (KoYoX_UI.lua + Hub.lua) in parallel (~0.5s)!
runStream({
	{ key = "KoYoX_UI.lua", remote = "KoYoX_UI.lua" },
	{ key = "Hub.lua",      remote = "Hub.lua" },
}, "Hub.lua", true)
