-- Live client diagnostics (2026-12-03 co-op desync: a teammate's gun stopped, shots didn't land, zombies hit them
-- unseen, and none of it reached us). Sends this client's script errors, warnings, our own notes (Diag.note: a stuck
-- reload cleared, a ragdoll call the server undid, a server resync) and a network sample when the link looks bad, on
-- remote ClientLog, throttled and de-duplicated. The server keeps the last lines per player (Services/ClientLog);
-- admins read them with /errors <player>.
-- Diag.call(label, fn, ...) runs fn protected: an error is logged here and the caller carries on (the combat loop must
-- never stop on one bad shot / frame).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Diag = {}

local SEND_GAP = 2 -- s between ClientLog events
local BATCH = 8 -- entries per event
local MAX_PENDING = 40
local MAX_LEN = 300
local STAT_GAP = 20 -- s between network checks
local STAT_FORCE = 180 -- s: a sample even when the link looks fine

local pending = {} -- { {kind, text, n} } oldest first
local byKey = {} -- kind .. text -> its pending entry
local dropped = 0
local started = false

local function push(kind: string, text: string)
	text = string.sub(tostring(text), 1, MAX_LEN)
	local key = kind .. "\0" .. text
	local e = byKey[key]
	if e then
		e.n += 1
		return
	end
	if #pending >= MAX_PENDING then
		local old = table.remove(pending, 1)
		byKey[old.kind .. "\0" .. old.text] = nil
		dropped += 1
	end
	e = { kind = kind, text = text, n = 1 }
	table.insert(pending, e)
	byKey[key] = e
end

-- one of our own diagnostics lines ("reload watchdog fired", "ragdoll call undone" ...)
function Diag.note(text: string)
	push("note", text)
end

-- fn(...) protected; on an error: logged (with where it came from) and false returned. Returns ok, results...
local function report(label: string)
	return function(err)
		local trace = debug.traceback("", 2) or ""
		-- the first two frames of our own code are enough to find it
		local lines = {}
		for line in string.gmatch(trace, "[^\n]+") do
			if string.find(line, "Client", 1, true) or string.find(line, "Shared", 1, true) then
				table.insert(lines, (string.gsub(line, "^%s+", "")))
				if #lines >= 2 then
					break
				end
			end
		end
		push("error", ("%s: %s | %s"):format(label, tostring(err), table.concat(lines, " < ")))
		return err
	end
end
function Diag.call(label: string, fn, ...)
	return xpcall(fn, report(label), ...)
end

local function flush(remote: RemoteEvent)
	if #pending == 0 and dropped == 0 then
		return
	end
	local batch = {}
	if dropped > 0 then
		table.insert(batch, { kind = "note", text = ("(%d log lines dropped: too many at once)"):format(dropped), n = 1 })
		dropped = 0
	end
	while #pending > 0 and #batch < BATCH do
		local e = table.remove(pending, 1)
		byKey[e.kind .. "\0" .. e.text] = nil
		table.insert(batch, e)
	end
	remote:FireServer(batch)
end

-- ping, data in/out and fps; sent when something looks wrong, or every STAT_FORCE s
local frames, statAt, forcedAt = 0, os.clock(), 0
local function sample(force: boolean)
	local now = os.clock()
	local fps = frames / math.max(now - statAt, 0.001)
	frames, statAt = 0, now
	local Stats = game:GetService("Stats")
	local ok1, recv = pcall(function()
		return Stats.DataReceiveKbps
	end)
	local ok2, send = pcall(function()
		return Stats.DataSendKbps
	end)
	local ping = Players.LocalPlayer:GetNetworkPing() * 1000
	recv, send = ok1 and recv or -1, ok2 and send or -1
	local bad = ping > 250 or fps < 25 or recv > 400 or send > 200
	if bad or force then
		push("stat", ("ping %d ms, in %.0f KB/s, out %.0f KB/s, fps %.0f%s"):format(ping, recv / 8, send / 8, fps, bad and " (BAD)" or ""))
	end
end

function Diag.start()
	if started then
		return
	end
	started = true
	local ScriptContext = game:GetService("ScriptContext")
	ScriptContext.Error:Connect(function(message, trace, script)
		local where = script and script:GetFullName() or "?"
		local first = string.match(trace or "", "[^\n]+") or ""
		push("error", ("%s | %s | %s"):format(tostring(message), where, first))
	end)
	local LogService = game:GetService("LogService")
	LogService.MessageOut:Connect(function(message, kind)
		if kind == Enum.MessageType.MessageWarning then
			push("warn", message)
		end
	end)
	RunService.Heartbeat:Connect(function()
		frames += 1
	end)
	task.spawn(function()
		local remote = require(ReplicatedStorage.Shared.Remotes).get("ClientLog")
		local acc = 0
		while true do
			task.wait(SEND_GAP)
			acc += SEND_GAP
			if acc >= STAT_GAP then
				acc = 0
				local now = os.clock()
				local force = now - forcedAt >= STAT_FORCE
				if force then
					forcedAt = now
				end
				pcall(sample, force)
			end
			pcall(flush, remote)
		end
	end)
end

return Diag
