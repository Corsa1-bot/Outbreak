-- Window barrier sounds, at the plank (server Windows fires "Plank" { pos, on, window } to everyone):
-- on = a plank nailed back (BarrierBoard thunk + BarrierNail tap), off = a zombie tore one off (BarrierBreak crack,
-- a bit louder: it is a warning). Through Sfx, so the SFX slider, voice caps and cleanup apply (#488).
-- (user 2026-12-03: "i dont like the sound for repairing barriers ... no noise at all when a zombie breaks down a
-- wood plank barrier piece")
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)

local GAP = 0.15 -- a boss rips every plank in one frame: one crack per window, not six stacked
local lastBreak = {} -- [window name] = os.clock()

local BarrierSounds = {}

function BarrierSounds.start()
	Net.on("Plank", function(info)
		if type(info) ~= "table" or typeof(info.pos) ~= "Vector3" then
			return
		end
		if info.on then
			Sfx.play("BarrierBoard", info.pos)
			Sfx.play("BarrierNail", info.pos)
			return
		end
		local key = tostring(info.window)
		local now = os.clock()
		if now - (lastBreak[key] or 0) < GAP then
			return
		end
		lastBreak[key] = now
		Sfx.play("BarrierBreak", info.pos)
		local at, dir = DustPuff.inward(info.pos)
		DustPuff.at(at, dir, "small") -- dust shaken out of the old board into the room (user pick 2026-12-14)
	end)
end

return BarrierSounds
