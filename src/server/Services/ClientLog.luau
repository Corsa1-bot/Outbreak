-- Live diagnostics (2026-12-03 co-op desync: one player's gun stopped, shots didn't land, zombies they couldn't see hit
-- them, and nothing of it reached us). Each client sends its own script errors / warnings and a few health samples on
-- remote ClientLog (client Diag, throttled); the server keeps the last MAX lines per player in a ring buffer, next to
-- its own notes about that player (shots it rejected and why, ragdoll calls it undid...). Admin /errors <player> prints
-- them (Services/Admin). Nothing here is saved: it lives for this server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local ClientLog = {}

local MAX = 60 -- lines kept per player
local MAX_LEN = 400 -- chars per line
local STATS = 12 -- network samples kept per player
local BATCH = 10 -- lines per ClientLog event
local GAP = 0.5 -- s between accepted events per player
local PRINT_GAP = 2 -- s between server-console prints per player (the buffer still takes every line)

local logs = {} -- [userId] = { name, lines = { {t, kind, text, n} }, rejects = { [reason] = n }, at, printAt }

local function bookOf(player: Player)
	local b = logs[player.UserId]
	if not b then
		b = { name = player.Name, lines = {}, stats = {}, rejects = {}, rejectTotal = 0, at = 0, printAt = 0 }
		logs[player.UserId] = b
	end
	return b
end

local function stamp(): string
	local t = workspace.DistributedGameTime
	return ("%02d:%02d"):format(t // 60, t % 60)
end

-- one line into a player's ring buffer; the same text again right after just bumps its count
function ClientLog.add(player: Player, kind: string, text: string)
	local b = bookOf(player)
	text = string.sub(tostring(text), 1, MAX_LEN)
	if kind == "stat" then
		-- network samples keep their own short ring, so they never push the errors out
		table.insert(b.stats, ("[%s] %s"):format(stamp(), text))
		if #b.stats > STATS then
			table.remove(b.stats, 1)
		end
		return
	end
	local lastLine = b.lines[#b.lines]
	if lastLine and lastLine.kind == kind and lastLine.text == text then
		lastLine.n += 1
		lastLine.t = stamp()
		return
	end
	table.insert(b.lines, { t = stamp(), kind = kind, text = text, n = 1 })
	if #b.lines > MAX then
		table.remove(b.lines, 1)
	end
	local now = os.clock()
	if kind ~= "stat" and now - b.printAt >= PRINT_GAP then
		b.printAt = now
		warn(("[ClientLog] %s %s: %s"):format(player.Name, kind, text))
	end
end

-- a shot the server didn't take (Services/Combat): counted by reason, and a line now and then
function ClientLog.reject(player: Player, reason: string)
	local b = bookOf(player)
	b.rejects[reason] = (b.rejects[reason] or 0) + 1
	b.rejectTotal += 1
	-- one line per 25 rejects, so a stream of them shows up in time order without flooding the buffer
	if b.rejectTotal % 25 == 1 then
		ClientLog.add(player, "reject", ("shot rejected: %s (total %d)"):format(reason, b.rejectTotal))
	end
end

-- readable dump for /errors: lines, newest last
function ClientLog.dump(player: Player): { string }
	local b = logs[player.UserId]
	local out = {}
	if not b then
		table.insert(out, player.Name .. ": nothing logged")
		return out
	end
	local reasons = {}
	for reason, n in b.rejects do
		table.insert(reasons, reason .. "=" .. n)
	end
	table.sort(reasons)
	table.insert(out, ("%s: %d lines, rejected shots %d (%s)"):format(b.name, #b.lines, b.rejectTotal, table.concat(reasons, ", ")))
	for _, l in b.lines do
		table.insert(out, ("  [%s] %s%s: %s"):format(l.t, l.kind, l.n > 1 and (" x" .. l.n) or "", l.text))
	end
	for _, s in b.stats do
		table.insert(out, "  net " .. s)
	end
	return out
end

function ClientLog.summary(player: Player): string
	local b = logs[player.UserId]
	if not b then
		return player.Name .. ": clean"
	end
	local errors = 0
	for _, l in b.lines do
		if l.kind == "error" then
			errors += l.n
		end
	end
	return ("%s: %d errors, %d rejected shots"):format(b.name, errors, b.rejectTotal)
end

local KINDS = { error = true, warn = true, stat = true, note = true }

local function onLog(player: Player, batch)
	if type(batch) ~= "table" then
		return
	end
	local b = bookOf(player)
	local now = os.clock()
	if now - b.at < GAP then
		return
	end
	b.at = now
	local n = 0
	for _, e in batch do
		n += 1
		if n > BATCH then
			break
		end
		if type(e) == "table" and KINDS[e.kind] and type(e.text) == "string" then
			local text = e.text
			if type(e.n) == "number" and e.n > 1 then
				text = ("%s (x%d)"):format(text, math.min(math.floor(e.n), 99999))
			end
			ClientLog.add(player, e.kind, text)
		end
	end
end

function ClientLog.start()
	Remotes.get("ClientLog").OnServerEvent:Connect(onLog)
	-- a player who left keeps their log a while (they may come back after a crash): dropped after 10 min
	Players.PlayerRemoving:Connect(function(player)
		local id = player.UserId
		task.delay(600, function()
			if not Players:GetPlayerByUserId(id) then
				logs[id] = nil
			end
		end)
	end)
end

return ClientLog
