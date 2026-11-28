-- Anim Lab: samples a reload straight from Poses.luau, so Blender plays the game's own keys.
-- sample(Poses, job) -> { gun, empty, dur, cues, frames = { { u, grip (12 CFrame numbers), left (3), magHidden, hand (3),
-- fist, slide, magAt (3), arm, bolt }, ... }, rest }. job = { gun, kind = "pistol" | "magSwap" | "tracked", arg, empty, n, dur }.
-- Run: ~/.tools/bin/lune run tools/anim/sample_lune.luau <jobs.json> > samples.json (Lune 0.11.1, user-approved 2026-11-28).
local function r(x)
	return math.floor(x * 10000 + 0.5) / 10000
end
local function v3(v)
	return v and { r(v.X), r(v.Y), r(v.Z) } or false -- false, not nil: a nil would cut the row short
end
local function cf(c)
	local t = { c:GetComponents() }
	for i, x in t do
		t[i] = r(x)
	end
	return t
end

return function(Poses, job)
	local arg = job.arg
	arg.empty = job.empty
	local spec = Poses.RELOAD[job.gun]
	arg.track = spec and spec(arg, job.empty) or nil
	local frames = {}
	for i = 0, job.n do
		local u = i / job.n
		local grip, left, _, hidden = Poses[job.kind](u, arg)
		local row = { r(u), cf(grip), v3(left.Position), hidden == true, v3(arg.hand), arg.fist == true, r(arg.slide or 0), v3(arg.magAt), r(arg.arm or 0), r(arg.bolt or 0) }
		if job.kind == "breakAction" then -- open, straight, low, old, fresh, shellAt 1 / 2 (grip space), lever
			local sa = arg.shellAt or {}
			table.insert(row, { r(arg.open or 0), r(arg.straight or 0), r(arg.low or 0), arg.old == true, arg.fresh == true, v3(sa[1]), v3(sa[2]), r(arg.lever or 0) })
		end
		if job.kind == "magSwap" and arg.slip then -- the gun's slide in the loosened right hand (grip space)
			table.insert(row, cf(arg.slip))
		end
		if job.kind == "revolver" then -- cylinder swing, ejector, empty chambers, loader shown, loader offset (grip space)
			table.insert(row, { r(arg.swing or 0), r(arg.eject or 0), arg.empty == true, (arg.loader or 0) == 1, v3(arg.loaderOffset), arg.loaderFull ~= false })
		end
		table.insert(frames, row)
	end
	local cues = {}
	for _, c in (arg.track and arg.track.cues or {}) do
		table.insert(cues, { r(c[1]), c[2] })
	end
	return { gun = job.gun, kind = job.kind, empty = job.empty, dur = job.dur, rest = v3(arg.rest), out = v3(arg.out), frames = frames, cues = cues }
end
