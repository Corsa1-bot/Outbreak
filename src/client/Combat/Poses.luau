-- Procedural viewmodel actions. Each takes progress u (0..1) and returns
-- grip offset, left-hand offset (both in grip space), mag drop (studs), mag hidden, slide locked,
-- and (pump guns) how far the pump is pulled back.
local Poses = {}

-- the Thumper's retime (hand-speed gate E22; poses kept, the rise arc from the shallower pocket reshaped): { new u, #381 u } knots, linear between. The trip below
-- the frame for the fresh round (#381 0.32-0.48, with a shallower pocket, thPocketDepth) a third more time, the load
-- and close after it 14 % quicker (in
-- 0.07 each way the hand crossed 0.42 of the screen per 0.05 s, the worst of every gun)
local THUMPER_TIME = { { 0, 0 }, { 0.31, 0.32 }, { 0.4, 0.375 }, { 0.435, 0.41 }, { 0.555, 0.48 }, { 1, 1 } }
local function retime(knots, u, from, to) -- from/to: 1 = new u, 2 = #381 u
	for i = 2, #knots do
		local a, b = knots[i - 1], knots[i]
		if u <= b[from] or i == #knots then
			return a[to] + (b[to] - a[to]) * (u - a[from]) / (b[from] - a[from])
		end
	end
	return u
end
local function thumperCues(cues)
	for _, c in cues do
		c[1] = math.floor(retime(THUMPER_TIME, c[1], 2, 1) * 1000 + 0.5) / 1000
	end
	return cues
end

-- Moments (u) where sounds/physics fire; Viewmodel calls GunFX.cue(name) when u crosses them.
Poses.cues = {
	reload = { { 0.12, "MagOut" }, { 0.68, "MagIn" } },
	reloadEmpty = { { 0.12, "MagOut" }, { 0.68, "MagIn" }, { 0.86, "Slide" } },
	pump = { { 0.05, "Pump" }, { 0.4, "Eject" } },
	reloadLong = { { 0.2, "MagOut" }, { 0.62, "MagIn" } },
	reloadLongEmpty = { { 0.2, "MagOut" }, { 0.62, "MagIn" }, { 0.82, "Slide" } },
	shellIn = { { 0.6, "ShellIn" } },
	revolver = { { 0.12, "CylinderOut" }, { 0.27, "RevolverEject" }, { 0.585, "ShellIn" }, { 0.71, "CylinderIn" } },
	-- Thumper (#381 keys): lever 0.03-0.07, barrel drops 0.08-0.12, rim hooked 0.18-0.2, flick 0.29, round thumbed in
	-- 0.565-0.61 and slides home by 0.635, snaps shut 0.67-0.695, palm back on the fore-end 0.86 (Lane A sound pass 3)
	breakSingle = thumperCues({ { 0.04, "Latch" }, { 0.1, "BreakOpen" }, { 0.2, "CaseOut" }, { 0.29, "CaseToss" }, { 0.565, "ShellIn" },
		{ 0.632, "Seat" }, { 0.69, "BreakClose" }, { 0.855, "Slap" } }), -- (#381 times, retimed: THUMPER_TIME)
	cell = { { 0.14, "Vent" }, { 0.185, "MagOut" }, { 0.59, "MagIn" }, { 0.76, "PowerUp" } },
	breakAction = { { 0.09, "BreakOpen" }, { 0.16, "ShellsOut" }, { 0.51, "ShellIn" }, { 0.64, "ShellIn" }, { 0.81, "BreakClose" } },
	slash = { { 0.3, "Swing" } },
}

local rad = math.rad
local ID = CFrame.identity

local function smooth(a, b, u)
	local t = math.clamp((u - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 0 before a, ramps to 1 by b, holds, back to 0 between c and d
local function window(u, a, b, c, d)
	return smooth(a, b, u) * (1 - smooth(c, d, u))
end

local TILT = CFrame.new(-0.05, 0.07, 0.04) * CFrame.Angles(rad(14), rad(10), rad(30))
-- left-hand moves are pure translations: rotating the arm here swings the elbow into the camera
local HAND_DOWN = CFrame.new(-0.1, -0.7, 0.15)
local HAND_MAG = CFrame.new(0.1, -0.22, 0.03)
local SLAM = CFrame.new(0, 0.03, 0.02) * CFrame.Angles(rad(-5), 0, 0)

function Poses.reload(u, empty)
	local grip = ID:Lerp(TILT, window(u, 0, 0.14, 0.84, 0.98))
	grip *= ID:Lerp(SLAM, window(u, 0.66, 0.69, 0.69, 0.78))

	local down = window(u, 0.16, 0.34, 0.5, 0.64)
	local toMag = window(u, 0.5, 0.64, 0.72, 0.84)
	local left = ID:Lerp(HAND_DOWN, down) * ID:Lerp(HAND_MAG, toMag)

	-- the old mag drops out as a physical part at the MagOut cue; the new one rides up with the hand
	local magY, magHidden = 0, u >= Poses.cues.reload[1][1]
	if u >= 0.5 then
		magY, magHidden = -0.3 * (1 - smooth(0.5, 0.68, u)), false
	end

	local locked = false
	if empty then
		locked = u < 0.86
		left *= ID:Lerp(CFrame.new(0.08, 0.25, 0.2), window(u, 0.8, 0.85, 0.86, 0.94))
		grip *= ID:Lerp(SLAM, window(u, 0.86, 0.88, 0.88, 0.95))
	end
	return grip, left, magY, magHidden, locked
end

-- Long guns (two-handed): the gun cants a little (right side down) so the mag well shows, the left hand
-- leaves the handguard for the mag, pulls it (it drops), dips out of view, comes back up with a fresh one,
-- seats it with a slap and returns; empty adds a bolt pull. arg = {empty, toMag, toBolt} (grip space,
-- from the handguard hold). The mag rides the hand while it's coming back.
local TILT_LONG = CFrame.new(-0.03, 0.05, 0.05) * CFrame.Angles(rad(8), rad(-5), rad(-12))
local DIP = Vector3.new(-0.06, -0.55, 0.12)
function Poses.reloadLong(u, arg)
	local grip = ID:Lerp(TILT_LONG, window(u, 0, 0.14, 0.86, 0.98))
	grip *= ID:Lerp(SLAM, window(u, 0.6, 0.63, 0.63, 0.72))
	local toMag = arg.toMag
	local atMag = window(u, 0.05, 0.17, 0.66, 0.78)
	-- sideways last on the way back: the hand clears the mag's front before it swings in under the gun
	local side = window(u, 0.05, 0.17, 0.74, 0.86)
	local mag = Vector3.new(toMag.X * side, toMag.Y * atMag, toMag.Z * atMag)
	local dip = window(u, 0.22, 0.34, 0.42, 0.58)
	local pos = mag + DIP * dip
	-- the old mag leaves with the hand's pull, the new one rides the hand up
	local magY, magHidden = 0, u >= Poses.cues.reloadLong[1][1] and u < 0.42
	if u >= 0.42 and u < 0.62 then
		magY = DIP.Y * dip
	end
	local locked = false
	if arg.empty then
		locked = u < 0.82
		pos += (arg.toBolt - mag) * window(u, 0.7, 0.78, 0.84, 0.92)
		grip *= ID:Lerp(SLAM, window(u, 0.82, 0.84, 0.84, 0.9))
	end
	return grip, CFrame.new(pos), magY, magHidden, locked, 0
end

-- keyframe tracks: { u, value } eased in-out between keys (numbers, Vector3s, CFrames)
local function keyed(u, keys)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if u <= b[1] then
			local t = smooth(a[1], b[1], u)
			return type(a[2]) == "number" and a[2] + (b[2] - a[2]) * t or a[2]:Lerp(b[2], t)
		end
	end
	return keys[#keys][2]
end

-- Feel pass (user 2026-11-27: "SMOOTH, MANY KEYFRAMES"): tracks that keep moving THROUGH their keys (cubic Hermite,
-- tangents from the neighbours) instead of stopping at each one; a key with stop = true is a real stop (a hit, a beat),
-- the first and last keys ease in/out. Overshoot-and-settle is written out as keys (past the spot, back onto it).
-- keys = { { u, value [, value2] }, ... }; f = which value (2 or 3); values: numbers or Vector3s.
local function tangent(keys, i, f)
	local k = keys[i]
	if k.stop or i == 1 or i == #keys then
		return k[f] * 0
	end
	local a, b = keys[i - 1], keys[i + 1]
	return (b[f] - a[f]) / (b[1] - a[1])
end
local function track(u, keys, f)
	f = f or 2
	local n = #keys
	if u <= keys[1][1] then
		return keys[1][f]
	elseif u >= keys[n][1] then
		return keys[n][f]
	end
	for i = 2, n do
		local b = keys[i]
		if u <= b[1] then
			local a = keys[i - 1]
			local h = b[1] - a[1]
			local s = (u - a[1]) / h
			local s2, s3 = s * s, s * s * s
			return a[f] * (2 * s3 - 3 * s2 + 1) + tangent(keys, i - 1, f) * (h * (s3 - 2 * s2 + s))
				+ b[f] * (3 * s2 - 2 * s3) + tangent(keys, i, f) * (h * (s3 - s2))
		end
	end
	return keys[n][f]
end
Poses.track = track
-- grip keys: { u, position (grip space, studs), rotation (degrees X/Y/Z) }
local function gripTrack(u, keys)
	local p, r = track(u, keys, 2), track(u, keys, 3)
	return CFrame.new(p) * CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z))
end
Poses.gripTrack = gripTrack
-- the last value whose key u has been reached (on/off states)
local function step(u, keys)
	local v = keys[1][2]
	for _, k in keys do
		if u >= k[1] then
			v = k[2]
		end
	end
	return v
end
local V = Vector3.new
local Z = Vector3.zero
local function key(u, p, r, stop)
	return { u, p, r, stop = stop }
end

-- Per-gun keyframed reloads (feel pass). Each builds its tracks from the gun's measured spots (arg) once per reload:
-- grip (the gun, about the elbow), hand (the block hand, grip space), slide / bolt (0..1 back), magAt windows, cues.
-- Poses.pistol / Poses.magSwap run them when arg.track is set, so every Viewmodel consumer of those poses still works.
Poses.RELOAD = {}

-- Pistol family (Pistol, Sovereign, Nova) v9, Anim Lab (vault/anim-study.md, sheets in assets/anim-review/pistol): the
-- user-approved v5 look (v8's profile turn on a straight arm was rejected 2026-11-28): a dip, the gun swings up a little
-- past its pose about the grip and settles, low and close; the old mag drops free; the block hand fetches the fresh one,
-- lines it up under the well (a beat), drives it home (the gun bucks), leaves; the right thumb clicks the slide release,
-- the slide snaps home (the gun jolts); back past the hold. Every reload plays this (the empty one). releaseSpec per gun.
do
	-- Pistol v9 (user 2026-11-28: v8's profile turn swung the gun out on a straight right arm; wanted the empty-mag reload
	-- with the slide-release click). Back to the approved v5 structure and pose (assets/anim-review/pistol/v5-vs-v8.png):
	-- close to the body, small angles. The old mag drops free (a small tip, no throw), the fresh one lines up under the well
	-- with a gap and goes straight up, the gun bucks; empty: the left hand leaves and the right thumb clicks the slide
	-- release: the gun twitches with the press, the slide snaps home, the gun jolts (a block fist on the slide stop ran into
	-- the right hand's fingers wrapping the grip, or covered the slide). Tac is the same minus the release.
	-- (Poses.PISTOL.load / loadTurn: v5's pose, turned about the grip, lower)
	-- o (per gun): load / loadTurn = the pose, line = the line-up depth (mag length + 0.05), buck / slam = the seat's and the
	-- slide's jolt (position, turn), settle = when the gun is back on the load pose after the slam
	local function releaseSpec(o)
		return function(arg, empty)
		local T5, TR5 = o.load or Poses.PISTOL.load, o.loadTurn or Poses.PISTOL.loadTurn
		-- (v5) the fist under the baseplate, a touch front-left (HOLD: right under it, it sat 0.07 in the right glove cuff
		-- while the mag went home; seatGap carries the same offset so the mag still moves only along the well)
		local HOLD = o.hold or V(-0.05, 0, -0.05)
		-- the posed hand only needs to get out of the frame (it hides behind the block fist from 0.18 * s): a shorter way down,
		-- eased, so it never crosses the screen bottom fast (hand-speed gate E22)
		local D = Poses.PISTOL.down * 0.7
		local S, O = arg.seat + arg.out * 0.055 + HOLD, arg.out
		local P = Poses.PISTOL.pocket
		-- every reload plays the empty reload's animation (user 2026-11-28); only the slide follows the real gun (a tac
		-- reload's slide is already forward: the thumb's click and the jolt still play)
		local s = 0.86 -- the mag in this share, then the release
		local grip = {
			key(0, Z, Z),
			key(0.05 * s, V(0.01, -0.02, 0.012), V(-3, 0, 4)), -- anticipation: dips and rolls the other way
			key(0.12 * s, T5 * 0.62, TR5 * 0.6),
			key(0.17 * s, T5 * 1.07, TR5 * 1.08), -- swings past the pose
			key(0.21 * s, T5, TR5, true),
			key(0.235 * s, T5 + V(0, 0.006, 0.004), TR5 + V(3, 0, 1)), -- a small tip as the release drops the mag free
			key(0.28 * s, T5, TR5, true),
			key(0.5 * s, T5 + V(0.004, -0.004, 0), TR5 + V(1, 0, -1)), -- a slow drift while the hand fetches
			key(0.59 * s, T5 + V(0, -0.012, 0), TR5 + V(-2.5, 0, 0)), -- braces for the push
			key(0.66 * s, T5 + o.buck[1], TR5 + o.buck[2]), -- the palm drives it home: the gun bucks up
			key(0.7 * s, T5 + V(0, -0.01, -0.004), TR5 + V(-2.5, 0, -0.8)),
			key(0.74 * s, T5, TR5, true),
		}
		-- lined up square under the well with a 0.05 gap (o.lineOff: a touch off the axis, out of the right forearm's
		-- silhouette; it slides onto the axis as it goes up)
		local under = S + O * o.line + (o.lineOff or Z)
		local hand = {
			{ 0, P }, { 0.28 * s, P, stop = true }, { 0.36 * s, P + (under + O * 0.12 + V(-0.14, 0, 0.04) - P) * 0.55 }, -- (below the frame fast, then into view slowly: E22)
			{ 0.43 * s, under + O * 0.12 + V(-0.14, 0, 0.04) },
			{ 0.52 * s, under, stop = true }, -- lined up under the well, a beat
			{ 0.6 * s, S + O * 0.1 }, { 0.645 * s, S - O * 0.008 }, { 0.665 * s, S, stop = true }, { 0.7 * s, S + (o.off or Z) },
		}
		local slide, fistOff, back, cues = { { 0, 0 }, { 1, 0 } }, 0.84, 0.84, {
			{ 0.17 * s, "MagRelease" }, { 0.24 * s, "MagOut" }, { 0.56 * s, "MagCatch" }, { 0.645 * s, "MagIn" },
		}
		do
			-- after the seat settles (0.74 * s = 0.636) and the hand has left: the thumb's press leads the snap (review: the
			-- snap came under the palm and read as its slap)
			for _, k in {
				key(0.665, T5 + V(0, -0.006, 0), TR5 + V(-1.5, 0, 1.5), true), -- the thumb presses the release: a twitch
				key(0.685, T5 + o.slam[1], TR5 + o.slam[2]), -- the slide slams home: the gun jolts back and up
				key(0.725, T5 + V(0, -0.004, -0.004), TR5 + V(-1.5, 0, -0.5)),
				key(0.685 + o.settle, T5, TR5),
				key(0.88, V(0.008, -0.006, 0.008), V(-2.2, 0.4, 1.6)), -- back to the hold, past it
				key(0.96, Z, Z),
			} do
				table.insert(grip, k)
			end
			-- (the on-screen first half of the way out slowly, the rest below the frame: hand-speed gate E22)
			local EXIT = S + V(-0.12, -0.04, -0.07)
			for _, k in { { 0.635, EXIT }, { 0.75, EXIT + (P - EXIT) * 0.62, stop = true }, { 0.8, P } } do -- the hand leaves down-left, forward, first
				table.insert(hand, k)
			end
			slide = empty and { { 0, 1 }, { 0.665, 1, stop = true }, { 0.685, 0 } } or slide
			fistOff, back = 0.82, 0.82
			table.insert(cues, { 0.665, "SlideRelease" })
		end
		return {
			grip = grip,
			hand = hand,
			fist = { { 0, false }, { 0.18 * s, true }, { fistOff, false } },
			slide = slide,
			seatGap = O * 0.055 + HOLD,
			magOut = 0.24 * s, -- the old mag drops free here (MagOut cue); the new one rides the hand from magTake until magHome
			-- the released mag first slides down the well (its fall was gone in 3 frames, review), then drops free
			drop = { 0.17 * s, 0.24 * s, O * 0.2 },
			magTake = 0.28 * s,
			magHome = 0.665 * s,
			-- the posed hand rises from below the frame and eases into the hold over the last stretch (hand-speed gate, review
			-- E22: straight up in 0.11 it crossed the bottom of the screen at 0.2-0.25 of the screen per 0.05 s)
			-- (the on-screen part of the way down / back up taken slowly, the rest below the frame: hand-speed gate E22)
			down = { { 0, Z }, { 0.02, Z, stop = true }, { 0.15, D, stop = true }, { back, D },
				{ back + 0.07, D * 0.4, stop = true }, { math.min(back + 0.17, 0.995), Z } }, -- (at the hold only the last 40 % shows)
			cues = cues,
		}
		end
	end
	Poses.RELOAD.Pistol = releaseSpec({
		line = 0.39, -- (the pose: Poses.PISTOL.load / loadTurn) the mags are 0.30-0.34 long
		buck = { V(0, 0.04, 0.01), V(6, 0, 2) }, slam = { V(0, 0.014, 0.018), V(5, 0, 2.5) }, settle = 0.075,
	})
	-- Sovereign (hand cannon) v9: the Pistol's reload with the weight of the Desert Eagle references (MWII 2022, CS2, BF4,
	-- Insurgency Sandstorm; vault/anim-study.md): the gun stays low and close, the heavy mag drops free, the palm SLAPS the
	-- fresh one home (a bigger buck), the heavy slide slams harder and the gun takes longer to settle
	Poses.RELOAD.Sovereign = releaseSpec({
		-- its own pose: lower and pitched less than the Pistol's (on the Pistol's, the long gun's muzzle rose to the crosshair
		-- and its locked-back slide filled the lower right, Play 2026-11-28)
		load = V(-0.17, -0.17, -0.26), loadTurn = V(26, 18, -45),
		line = 0.36, -- its mag is 0.30 long
		buck = { V(0, 0.055, 0.014), V(8, 0, 2.5) }, slam = { V(0, 0.02, 0.026), V(7, 0, 3.2) }, settle = 0.105,
	})
	-- Nova (wonder pistol: a power cell in the grip, no slide) v9: the Pistol's reload (user 2026-11-28: no wide profile turn,
	-- always the empty reload's animation) with our own beats: the dip is a vent (the spent cell hisses before it drops),
	-- the fresh cell lines up its own length + 0.05 under the well, and where the Pistol's slide clicks home the core
	-- powers up in the hand: a fine hum, then back past the hold
	-- its own pose, lower, closer and pitched less (on the Pistol's the long gun's muzzle rose to y +0.25 over the crosshair,
	-- Play 2026-11-28; now just under it, the grip no further out)
	local NOVA_LOAD, NOVA_TURN = V(-0.17, 0.06, -0.09), V(10, 18, -45)
	local novaBase = releaseSpec({
		load = NOVA_LOAD, loadTurn = NOVA_TURN,
		line = 0.13 + 0.05, -- the cell is 0.13 long
		-- the short cell seats high in the grip, among the right hand's ring and pinky: the fist palms its front-left corner
		-- (the Pistol's hold sat 0.07-0.09 in the right fingers/cuff at the seat, Play sweep 2026-11-28)
		hold = V(-0.11, 0, -0.08),
		lineOff = V(-0.05, 0, -0.06), -- the line-up beat forward-left of the right forearm (it hid the cell, review N1)
		off = V(-0.07, -0.05, -0.05), -- and eases off the base once it's home (the buck lifted the right cuff into it)
		buck = { V(0, 0.04, 0.01), V(6, 0, 2) }, slam = { V(0, 0.014, 0.018), V(5, 0, 2.5) }, settle = 0.075,
	})
	Poses.RELOAD.Nova = function(arg)
		local t = novaBase(arg, false) -- (no slide)
		local T, TR = NOVA_LOAD, NOVA_TURN
		local grip = {}
		for _, g in t.grip do
			if g[1] < 0.64 then -- up to the seat settling (0.636)
				table.insert(grip, g)
			end
		end
		for _, g in {
			key(0.665, T + V(0, 0.004, 0), TR + V(0.6, 0, 1.6)), -- the core powers up: the gun hums
			key(0.685, T + V(0, -0.003, 0), TR + V(-0.5, 0, -1.3)),
			key(0.705, T + V(0, 0.002, 0), TR + V(0.3, 0, 0.9)),
			key(0.725, T, TR + V(0, 0, -0.4)),
			key(0.75, T, TR, true),
			key(0.87, V(0.008, -0.006, 0.008), V(-2.2, 0.4, 1.6)), -- back to the hold, past it
			key(0.96, Z, Z),
		} do
			table.insert(grip, g)
		end
		t.grip = grip
		-- Vent on the dip (a hiss + a puff off the side vent); PowerUp swells the core (Viewmodel) as the gun hums
		t.cues = { { 0.05, "Vent" }, { 0.1462, "MagRelease" }, { 0.2064, "MagOut" }, { 0.5547, "MagIn" }, { 0.655, "PowerUp" } }
		return t
	end
end

-- Mag-fed long guns (feel pass): one builder, tuned per gun. The gun tilts in (past, settle), the block hand goes beside
-- the mag, takes it, thumbs the release (a tug), pulls it out and flicks it away, drops out of view, comes back with the
-- fresh one lined up under the well, enters it, drives it home past the seat (the gun bucks) and settles; empty: the
-- hand goes to the charging handle, hauls it back (the gun tugs), lets it fly (the gun jolts), returns. o (per gun):
--   tilt = { pos, rot } the reload tilt; pull = how far the mag slides out before the flick; seat = the gun's buck
--   { pos, rot }; charge = "bolt" (a handle on the Bolt group, pulled straight back) or "slide" (the top slide:
--   arg.slide); enter = extra offset of the fresh mag's line-up (a rock-in comes in nose-forward); early = the mag
--   share of the time on an empty reload.
local DROP = V(-0.04, -0.07, 0.03) -- off the grip, down and out, before the hand travels
local function swapSpec(o)
	return function(arg, empty)
		local s = empty and (o.early or 0.7) or 1
		-- the hand holds the mag gap lower than its spot (Play sweep: the fist sat 0.02-0.04 into the mag it carried)
		local out = arg.out
		local at = arg.mag - arg.rest + out * (o.magGap or 0.03) + (o.side or Z) -- o.side: the fist takes the mag from that side (clear of the right hand)
		local via = at + (o.via or V(-0.12, -0.06, -0.05))
		local pulled = at + out * (o.pull or 0.28)
		local pocket = Poses.SWAP.pocket - arg.rest
		local enter = at + out * 0.22 + (o.enter or V(-0.03, 0, 0.02))
		local T, TR = o.tilt[1], o.tilt[2]
		local SP, SR = o.seat and o.seat[1] or V(0, 0.035, 0.01), o.seat and o.seat[2] or V(7, 0, 2)
		local hand = {
			{ 0, Z }, { 0.05 * s, Z, stop = true }, { 0.085 * s, DROP }, { 0.12 * s, via }, { 0.17 * s, at, stop = true },
			{ 0.2 * s, at + out * 0.025 }, -- the thumb on the release: a little tug
			{ 0.27 * s, pulled }, { 0.315 * s, pulled + Poses.SWAP.toss }, { (o.pocketAt or 0.4) * s, pocket }, { (o.leaveAt or 0.47) * s, pocket, stop = true },
			{ 0.56 * s, enter }, { 0.62 * s, at + out * 0.07, stop = true }, -- in the well's mouth, a beat
			{ 0.655 * s, at - out * 0.014 }, { 0.69 * s, at, stop = true }, { (o.viaAt or 0.74) * s, via },
		}
		local grip = {
			key(0, Z, Z), key(0.07 * s, T * 0.5, TR * 0.45), key(0.13 * s, T * 1.08, TR * 1.1), key(0.18 * s, T, TR, true),
			key(0.21 * s, T + V(0, -0.015, 0.01), TR + V(-3, 0, 0)), key(0.25 * s, T, TR), -- the tug as it comes free
			key(0.3 * s, T + V(0.006, 0, 0), TR + V(0, 0, -2.5)), key(0.36 * s, T, TR), -- the flick
			key(0.62 * s, T, TR, true), key(0.66 * s, T + SP, TR + SR), -- driven home: the gun bucks up
			key(0.7 * s, T - SP * 0.25, TR - SR * 0.25), key(0.74 * s, T, TR, true),
		}
		local cues = { { 0.17 * s, "MagGrab" }, { 0.2 * s, "MagRelease" }, { 0.24 * s, "MagPull" }, { 0.3 * s, "MagToss" },
			{ 0.615 * s, "MagCatch" }, { 0.655 * s, "MagIn" }, { 0.69 * s, "Belt" } }
		local t = { magHand = at, hand = hand, grip = grip, cues = cues, magOff = 0.2 * s, tossAt = 0.3 * s, newAt = 0.45 * s, magHome = 0.66 * s,
			arm = empty and { { 0, 0 }, { 0.08 * s, 0 }, { 0.2 * s, 1 }, { 0.93, 1 }, { 1, 0 } } or { { 0, 0 }, { 0.08 * s, 0 }, { 0.2 * s, 1 }, { 0.72 * s, 1 }, { 0.9, 0 } } }
		if o.clear then
			-- Anim Lab path (CoD study, review E6), per gun via o.clear = how far out along the well the mag is clear of the
			-- gun (tools/anim/clipscan.py): a dip the other way first, the gun swings past its pose; the old mag comes STRAIGHT
			-- out along the well until it's clear, then the flick; the fresh one stops square under the well with a gap (a
			-- beat), goes straight up, a hair past the seat (the gun bucks) and settles. The gun drifts while the hand fetches.
			local clear = at + out * (o.clear + 0.03)
			local under = at + out * (o.clear + (o.lineup or 0.05)) -- o.lineup: a deeper beat where a big box hides the gap
			hand = {
				{ 0, Z }, { 0.05 * s, Z, stop = true }, { 0.085 * s, DROP }, { 0.12 * s, via }, { 0.17 * s, at, stop = true },
				{ 0.2 * s, at + out * 0.025 }, -- the thumb on the release: a little tug
				{ 0.25 * s, at + out * o.clear * 0.55 }, { 0.29 * s, clear }, { 0.31 * s, clear + out * 0.02 }, -- straight out
				{ 0.35 * s, clear + out * 0.02 + Poses.SWAP.toss }, { (o.pocketAt or 0.42) * s, pocket }, { (o.leaveAt or 0.48) * s, pocket, stop = true },
				{ ((o.lineAt or 0.6) - 0.04) * s, under + V(-0.1, -0.06, 0.02) }, { (o.lineAt or 0.6) * s, under, stop = true }, -- lined up under the well, a beat (o.lineAt: E22)
				{ 0.645 * s, at + out * 0.06 }, { 0.675 * s, at - out * 0.004 }, { 0.7 * s, at, stop = true }, { (o.viaAt or 0.74) * s, via },
			}
			grip = {
				key(0, Z, Z), key(0.05 * s, T * -0.08 + V(0, -0.01, 0), TR * -0.1), -- anticipation: a dip, a roll the other way
				key(0.12 * s, T * 0.6, TR * 0.6), key(0.17 * s, T * 1.08, TR * 1.1), key(0.21 * s, T, TR, true),
				key(0.24 * s, T + V(0, -0.015, 0.01), TR + V(-3, 0, 0)), key(0.29 * s, T, TR), -- the tug as it comes free
				key(0.35 * s, T + V(0.006, 0, 0), TR + V(0, 0, -2.5)), key(0.4 * s, T, TR), -- the flick
				key(0.55 * s, T + V(0.004, -0.004, 0), TR + V(1, 0, -1)), -- a slow drift while the hand fetches
				key(0.62 * s, T + V(0, -0.01, 0), TR + V(-2, 0, 0)), key(0.68 * s, T + SP, TR + SR), -- braces, driven home: the buck
				key(0.72 * s, T - SP * 0.25, TR - SR * 0.25), key(0.76 * s, T, TR, true),
			}
			if o.meet then
				-- o.meet = { pos, rot }: the gun comes up and tips to meet the fresh mag while the hand lines it up, then
				-- settles back into its low pose as the palm drives it home (a long grip mag low and close hung its
				-- line-up off the bottom of the screen, Play review 2026-11-28)
				local M, MR = o.meet[1], o.meet[2]
				local met = {}
				for _, k in grip do
					if k[1] < 0.42 * s or k[1] > 0.66 * s then -- (the fetch drift and the brace give way to the meet)
						table.insert(met, k)
					end
					if math.abs(k[1] - 0.4 * s) < 1e-6 then
						table.insert(met, key(0.5 * s, T + M * 0.75, TR + MR * 0.75)) -- up to meet it as the hand comes back
						table.insert(met, key(0.6 * s, T + M, TR + MR, true)) -- the line-up beat
						table.insert(met, key(0.645 * s, T + M * 0.35 + V(0, -0.01, 0), TR + MR * 0.35 + V(-2, 0, 0))) -- braces, down
					end
				end
				grip = met
			end
			cues = { { 0.17 * s, "MagGrab" }, { 0.2 * s, "MagRelease" }, { 0.25 * s, "MagPull" }, { 0.35 * s, "MagToss" },
				{ 0.62 * s, "MagCatch" }, { 0.675 * s, "MagIn" }, { 0.7 * s, "Belt" } }
			t.hand, t.grip, t.cues = hand, grip, cues
			t.magOff, t.tossAt, t.newAt, t.magHome = 0.2 * s, 0.35 * s, 0.45 * s, 0.7 * s
		end
		if empty and o.charge == "slap" then
			-- the bolt sat locked back the whole reload; the block hand comes up the receiver's side and slaps the release:
			-- the bolt slams home, the gun jolts (older rifles / MGs whose handle is out of the left hand's straight reach)
			local h = arg.bolt0 - arg.rest + (o.handle or Z)
			local wind = h + V(-0.09, -0.06, 0.05)
			local B, BR = o.boltTilt and o.boltTilt[1] or V(-0.03, 0.03, 0), o.boltTilt and o.boltTilt[2] or V(5, 4, -14)
			for _, k in { { 0.76, wind + V(-0.04, -0.05, 0) }, { 0.81, wind, stop = true }, { 0.835, h - V(-0.012, 0, 0) }, { 0.85, h, stop = true },
				{ 0.89, h + V(-0.17, 0.02, 0.04) }, { 0.94, V(-0.2, -0.12, 0.06) }, { 0.97, DROP }, { 1, Z } } do -- out left, round the mag well
				table.insert(hand, k)
			end
			for _, k in { key(0.79, B, BR, true), key(0.835, B, BR, true), key(0.85, B + V(0.012, 0.004, 0), BR + V(0, -2, -6)), -- the palm hits
				key(0.87, B + V(0, 0.016, -0.02), BR + V(5, 0, 1.5)), -- the bolt slams home
				key(0.91, B + V(0, -0.004, 0.004), BR + V(-1.5, 0, -0.5)), key(0.95, B * 0.3, BR * 0.3), key(1, Z, Z) } do
				table.insert(grip, k)
			end
			t.bolt = { { 0, 0 }, { 0.04, 1 }, { 0.846, 1, stop = true }, { 0.86, 0 } }
			table.insert(cues, { 0.846, "BoltRelease" })
		elseif empty then
			-- the charging handle: approach beside it, take it, haul it back, let it fly
			local h = arg.bolt0 - arg.rest + (o.handle or Z) -- (o.handle: off the receiver, Play sweep)
			local beside = h + (o.handleVia or V(-0.1, 0.02, 0))
			local back = h + V(0, 0, o.charge == "slide" and 0.12 or (arg.boltPull or 0.1))
			local B, BR = o.boltTilt and o.boltTilt[1] or V(-0.03, 0.03, 0), o.boltTilt and o.boltTilt[2] or V(5, 4, -14)
			local keys = { { 0.64, (via + beside) / 2 + (o.wrap or V(-0.12, -0.02, 0)) }, -- out round the seated mag (Mauler drum: 0.05 in)
				{ 0.76, beside }, { 0.8, h, stop = true }, { 0.86, back, stop = true }, { 0.885, back + V(-0.05, -0.02, 0.03) },
				{ 0.92, beside + V(0, -0.05, 0.05) }, { 0.96, DROP }, { 1, Z } }
			if o.chargeReturn then
				-- one smooth way from the let-go back to the hold (low past the gun) instead of beside-then-dip (a long way
				-- back, as on the bullpup Kestrel, dropped 0.25 of the screen in 0.05 s: hand-speed gate E22)
				keys[6], keys[7], keys[8] = { 0.935, beside + o.chargeReturn }, { 1, Z }, nil
			end
			if o.backVia then
				-- back round the seated mag too (Play gate: the Mauler's fist cut its drum's front corner 0.07 at u 0.94)
				table.insert(keys, 7, { 0.94, o.backVia })
			end
			for _, k in keys do
				table.insert(hand, k)
			end
			for _, k in { key(0.79, B, BR, true), key(0.855, B + V(0, -0.012, 0.018), BR + V(-3, 0, 0)), key(0.87, B + V(0, -0.01, 0.015), BR + V(-3, 0, 0), true),
				key(0.885, B + V(0, 0.02, -0.025), BR + V(6, 0, 2)), -- the bolt slams home: the gun jolts
				key(0.92, B + V(0, -0.004, 0.004), BR + V(-1.5, 0, -0.5)), key(0.95, B * 0.3, BR * 0.3), key(1, Z, Z) } do
				table.insert(grip, k)
			end
			local pull = { { 0, 0 }, { 0.8, 0, stop = true }, { 0.86, 1, stop = true }, { 0.871, 1, stop = true }, { 0.885, 0 } }
			if o.charge == "slide" then
				t.slide = pull
			else
				t.bolt = pull
			end
			table.insert(cues, { 0.8, "BoltGrab" })
			table.insert(cues, { 0.86, "BoltBack" })
			table.insert(cues, { 0.874, "BoltRelease" })
		else
			if o.tacVia then
				-- in front of a seated drum before rising to the hold (specials review: the Mauler's tac return cut its corner)
				table.insert(hand, { 0.775, o.tacVia })
			end
			table.insert(hand, { 0.81, DROP }) -- off the side and up under the grip again (not through the handguard)
			table.insert(hand, { 0.88, Z })
			table.insert(grip, key(0.86, T * -0.06, TR * -0.06)) -- back to the hold, past it
			table.insert(grip, key(0.96, Z, Z))
		end
		-- o.rightOff = { u, 0..1 } keys: the posed right arm gives way to a simple straight arm from the wide right shoulder,
		-- its fist still on the grip (Viewmodel gripHand), so the forearm no longer hangs over a mag well behind the grip
		-- (the bullpup Kestrel, user 2026-11-29: "arm in way of mag being reloaded in")
		t.rightOff = o.rightOff
		if o.viaAt == false then
			-- no stop beside the seated mag on the way to the charge: straight from the seat into the charge path (the
			-- Vandal's seat-to-via-to-wrap chain jerked 0.2 of the screen in 0.05 s, hand-speed gate E22)
			for i, k in t.hand do
				if k[2] == via and k[1] > 0.5 * s then
					table.remove(t.hand, i)
					break
				end
			end
		end
		if o.fetch then
			-- (last, after the charge keys: run before them, it dropped the whole bolt charge, #397)
			-- o.fetch = u (x s) the hand reaches the mag's side: it leaves the hold at once, dips (clear of the trigger guard) and
			-- reaches the mag's side over a longer stretch. A mag far
			-- from the hold (the Kestrel's, behind the grip) made the dip-then-reach a pop: 0.36 of the screen in 0.05 s
			local h = { { 0, Z }, { 0.05 * s, o.fetchDip or DROP }, { o.fetch * s, via }, { 0.17 * s, at, stop = true } } -- (the dip clears the trigger guard)
			for k = 6, #t.hand do
				table.insert(h, t.hand[k])
			end
			t.hand = h
		end
		return t
	end
end
Poses.swapSpec = swapSpec
-- the older arsenal (feel pass 2, 2026-11-27): the same builder by class; mag gaps start at the Armoury II values and
-- are tuned by the Play frame scan
local SMG_TILT = { V(-0.05, 0.12, 0.02), V(10, 4, -26) }
local RIFLE_TILT = { V(-0.05, 0.1, 0.02), V(8, 4, -22) }
local HEAVY_TILT = { V(-0.04, 0.08, 0.02), V(6, 3, -17) }
-- SMGs (Anim Lab: Hornet = MP5, Rattler = MAC/Vector-like, Speakeasy = Thompson-like; refs Lachmann Sub 8:03, MX9 4:08):
-- lifted and turned so the well faces the eye (Blender pick, arm cover ~8 %); early = the mag share of an empty reload, so
-- the charge follows the seat (a handle pull starts at 0.64, the slap at 0.76)
-- the charge / slap pose (Anim Lab): left side a touch down, low and out (the old one put 13-15 % of the screen under the arm)
local RIFLE_SLAP = { V(0, -0.05, -0.1), V(8, 0, 5) }
local SMG_LAB = { V(-0.08, 0.08, -0.06), V(24, 12, -34) }
Poses.RELOAD.SMG = swapSpec({ tilt = SMG_LAB, boltTilt = RIFLE_SLAP, wrap = V(-0.04, -0.14, 0.04), clear = 0.08, early = 0.82, charge = "bolt", magGap = 0.05, pocketAt = 0.45 }) -- (pocketAt: the toss-to-pocket exit eased, E22)
Poses.RELOAD.Rattler = swapSpec({ tilt = SMG_LAB, boltTilt = RIFLE_SLAP, wrap = V(-0.04, -0.14, 0.04), handleVia = V(-0.08, -0.07, 0.03), clear = 0.04, early = 0.82, charge = "bolt", magGap = 0.08, fetch = 0.13 }) -- (fetch: E22)
Poses.RELOAD.Speakeasy = swapSpec({ tilt = SMG_LAB, boltTilt = RIFLE_SLAP, clear = 0.1, early = 0.93, charge = "slap", magGap = 0.09, handle = V(-0.045, 0, 0) }) -- the box mag (BuildModels OVERRIDE)
-- rifles (Anim Lab, CoD M4 / M16 / EBR-14 study): lifted and turned so the mag well faces the eye (Blender pick, arm cover
-- 9-11 %, the hand at the well kept low and out); clear = the mag's way out of the well before it may move sideways (clipscan)
local RIFLE_LAB = { V(-0.06, 0.05, -0.1), V(20, 10, -30) }
Poses.RELOAD.Ranger = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, early = 0.93, clear = 0.115, charge = "slap", magGap = 0.06, handle = V(-0.04, 0, 0), seat = { V(0, 0.04, 0.012), V(8, 0, 2.5) } })
Poses.RELOAD.Patriot = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, early = 0.93, clear = 0.13, charge = "slap", magGap = 0.09, handle = V(-0.04, 0, 0) })
Poses.RELOAD.Brigand = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, early = 0.93, clear = 0.14, charge = "slap", magGap = 0.09, handle = V(-0.04, 0, 0) })
Poses.RELOAD.ArcCoil = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, clear = 0.05, early = 0.93, charge = "slap", magGap = 0.06, handle = V(-0.04, 0, 0) }) -- the cell (Anim Lab)
Poses.RELOAD.Mauler = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, clear = 0.07, early = 0.82, wrap = V(-0.08, -0.14, 0.04), backVia = V(-0.16, 0.205, 0.195), tacVia = V(0.01, -0.385, 0.185), handle = V(-0.03, -0.01, 0), charge = "bolt", magGap = 0.08, -- the drum shotgun (Anim Lab; ref KV Broadside 6:49)
	seat = { V(0, 0.045, 0.012), V(9, 0, 2.5) } })
-- belt LMGs (Anim Lab: Grinder = M60/MG-style, Hammer = M60/MG42-like; refs RAAL MG 16:51, MG38 16:34): the box swap with the
-- clear path (the belt hides while the box is out), HEAVY_LAB pick (~7 %), the slap pose low and out
-- slap target (Play gate): MG on the receiver wall just behind the belt exit (it hit the belt rounds 0.022 deep, 0.056 short
-- of the receiver); Hammer 0.007 in so the fist lands on its feed guide (it stopped 0.005 short)
-- box carry (reviewer): the MG's tan box hid its 0.10 line-up gap from the eye -> lineup 0.1 (~0.15 under); the Hammer's
-- shorter box left the fist 0.03 under it -> magGap 0.05
local HEAVY_LAB = { V(-0.08, 0.04, -0.1), V(20, 12, -30) }
Poses.RELOAD.MG = swapSpec({ tilt = HEAVY_LAB, boltTilt = RIFLE_SLAP, clear = 0.05, lineup = 0.1, early = 0.93, charge = "slap", magGap = 0.08, handle = V(-0.036, 0.014, 0.03), seat = { V(0, 0.05, 0.015), V(9, 0, 3) } })
Poses.RELOAD.Hammer = swapSpec({ tilt = HEAVY_LAB, boltTilt = RIFLE_SLAP, clear = 0.05, early = 0.93, charge = "slap", magGap = 0.05, handle = V(-0.043, 0, 0), seat = { V(0, 0.05, 0.015), V(9, 0, 3) } })
-- Vandal: a long stick mag out of the raked grip, then the top slide hauled back from its left side (charging)
-- Vandal v3 (review V1: the line-up gap sat behind the right cuff): the pistol family's profile turn, muzzle left, so the
-- stick mag + its gap read beside the right forearm instead of under it
-- (user 2026-11-28: no wide profile turn. Its original small tilt (10, 4, -26) hid the mag going in and out of the
-- grip behind the right forearm, so it takes the pistol family's close turn about the grip (the user-approved pistol
-- look); the line-up, straight mag path and wrap stay; every reload plays the empty one)
-- (the tilt lower, closer and pitched less: the long receiver's muzzle rose to y +0.23 over the crosshair, Play 2026-11-28;
-- now just under it with the grip as close as before; the roll still shows the grip mag past the right forearm)
local vandal = swapSpec({ tilt = { V(-0.12, 0.14, 0.01), V(7, 18, -40) }, boltTilt = RIFLE_SLAP, fetch = 0.13, leaveAt = 0.44, viaAt = false, -- (fetch, leaveAt, viaAt: E22)
	 clear = 0.255, lineup = 0.05, meet = { V(0, 0.1, 0.04), V(12, 0, -4) }, early = 0.82, wrap = V(-0.04, -0.14, 0.04), charge = "slide", magGap = 0.03, -- (Anim Lab; ref X13 Auto 0:43)
	handle = V(-0.055, 0.01, 0), handleVia = V(-0.08, -0.05, 0.03), seat = { V(0, 0.03, 0.01), V(6, 0, 2) } })
Poses.RELOAD.Vandal = function(arg)
	return vandal(arg, true)
end
-- Kestrel (bullpup): the gun rolls further and lifts so the well behind the grip shows; the hand goes back under the stock.
-- (user 2026-11-28: likes this reload, but the right arm was in the way: tilted more (roll -30 -> -52, more yaw,
-- lifted), more of the flank shows; the pitch kept at 12 (18 lifted the muzzle further over the crosshair); every reload
-- plays the empty one)
local kestrel = swapSpec({ tilt = { V(-0.04, 0.2, 0.04), V(12, 12, -52) }, pull = 0.24, via = V(-0.12, -0.08, 0.03), fetch = 0.13, fetchDip = V(-0.07, -0.13, 0.05), leaveAt = 0.44, chargeReturn = V(0, -0.12, 0.08),
	rightOff = { { 0, 0 }, { 0.06, 0, stop = true }, { 0.16, 1, stop = true }, { 0.56, 1, stop = true }, { 0.66, 0 } }, -- (the right arm off the well for the mag)
	magGap = 0.1, charge = "bolt", seat = { V(0, 0.035, 0.015), V(7, 0, 2) } })
Poses.RELOAD.Kestrel = function(arg)
	return kestrel(arg, true)
end
-- Longbow (bolt-action, a box mag under the receiver; user 2026-12-03 "the arms are off the gun completely and its not
-- smooth", lead brief: "left on its grip, right doing the load"): the plain swap rolled the long rifle 26 deg about the
-- elbow, so it swung up and right off the screen while the left hand went to the pocket. Now the left hand stays on the
-- fore-end and the gun only tips a little about the grip; the right hand (the bolt cycle's R6 arm, Viewmodel boltHand)
-- leaves the grip for the mag, thumbs the release, draws it straight down out of the well, flicks it away off the bottom
-- right, comes back with the fresh one lined up under the well (a beat), drives it home (the gun bucks) and goes from the
-- mag straight onto the knob: the bolt cycle chambers a round (t.boltAt). t.right: the hand track is the right fist's
-- (arg.rightAt, arg.rightFade); the left keeps its hold. Spots in grip space from SIMPLE.Longbow.
do
	local SIDE = V(0.1, -0.02, 0.02) -- the fist off the mag's spot: on its right, so the mag rides in the hand's left
	local GRIP = V(0.14, 0.03, 0) -- the fist beside the grip (as the bolt cycle starts from)
	-- off the bottom right, just below the frame (fist at screen y ~1.15): deeper, at (0.55, -0.95, 0.35), the way back up
	-- moved 0.25 of the screen in 0.05 s (hand-speed gate E22, Play 2026-12-03)
	local POCKET = V(0.35, -0.6, 0)
	-- the tilt turns the gun about the elbow (0.6 behind, 0.35 under the grip): its offset keeps the grip near where it is
	-- (R * ELBOW - ELBOW), so the gun rolls in place instead of swinging off; pitched up 22 so the well and the right glove
	-- on the mag show above the frame's bottom edge (at 8 deg the glove sat at y 0.97, Play 2026-12-03)
	local T, TR = V(-0.025, -0.11, -0.184), V(22, 6, -14)
	local SP, SR = V(0, 0.03, 0.01), V(5, 0, 1.5) -- the buck as it seats
	Poses.RELOAD.Longbow = function(arg)
		local T, TR, SIDE = arg.devT or T, arg.devTR or TR, arg.devSide or SIDE -- (Studio: DevSwapT / DevSwapTR / DevSwapSide)
		local POCKET = arg.devPocket or POCKET -- (Studio: DevSwapPocket)
		local out = arg.out
		local at = arg.mag - arg.rest + out * 0.05 -- the hand's spot on the mag (0.05 under: the fist sat in the mag it carried)
		local home = GRIP - arg.rest - SIDE
		local clear = at + out * 0.13
		local pocket = POCKET - arg.rest - SIDE
		local under = at + out * 0.15
		local hand = {
			{ 0, home }, { 0.04, home, stop = true }, { 0.1, at + V(0.1, -0.1, 0.06) }, { 0.15, at, stop = true },
			{ 0.17, at + out * 0.025 }, -- the thumb on the release: a tug
			{ 0.22, clear }, { 0.25, clear + out * 0.02 }, -- straight out of the well
			{ 0.29, clear + out * 0.02 + V(0.18, -0.12, 0.04) }, -- the flick
			{ 0.35, pocket, stop = true }, { 0.4, pocket, stop = true },
			{ 0.46, under + V(0.1, -0.06, 0.02) }, { 0.5, under, stop = true }, -- lined up under the well, a beat
			{ 0.53, at + out * 0.06 }, { 0.555, at - out * 0.004 }, { 0.58, at, stop = true }, -- home, a hair past
		}
		local grip = {
			key(0, Z, Z), key(0.05, T * -0.08, TR * -0.1), key(0.12, T * 0.6, TR * 0.6), key(0.16, T * 1.06, TR * 1.08), key(0.19, T, TR, true),
			key(0.21, T + V(0, -0.012, 0.008), TR + V(-2.5, 0, 0)), key(0.25, T, TR), -- the tug as it comes free
			key(0.29, T + V(0.005, 0, 0), TR + V(0, 0, -2)), key(0.33, T, TR), -- the flick
			key(0.5, T, TR, true), key(0.555, T + SP, TR + SR), key(0.59, T - SP * 0.25, TR - SR * 0.25), -- driven home: the buck
			key(0.63, T * 0.7, TR * 0.7), key(0.69, T * 0.3, TR * 0.3), key(0.77, Z, Z), -- back to the hold as the bolt pose eases in
			-- (it rolls the other way: Play 2026-12-03, 11 deg/0.05 s at the handover with the bolt's 0.2 ramp and a 0.72 return)
		}
		return {
			right = true, side = SIDE, magHand = at, hand = hand, grip = grip,
			rightFade = { { 0, 0 }, { 0.02, 0, stop = true }, { 0.09, 1, stop = true }, { 1, 1 } },
			arm = { { 0, 0 }, { 1, 0 } }, -- the left keeps its hold
			cues = { { 0.15, "MagGrab" }, { 0.17, "MagRelease" }, { 0.21, "MagPull" }, { 0.29, "MagToss" }, { 0.5, "MagCatch" },
				{ 0.555, "MagIn" }, { 0.58, "Belt" } },
			magOff = 0.17, tossAt = 0.29, newAt = 0.4, magHome = 0.555,
			boltAt = 0.6, -- from the seated mag onto the knob: the bolt cycle
		}
	end
end
-- Bulwark (7.62): the fresh mag comes in nose-forward and rocks back into the well; a heavier buck; side charging handle
Poses.RELOAD.Bulwark = swapSpec({ tilt = RIFLE_LAB, boltTilt = RIFLE_SLAP, fetch = 0.13, clear = 0.065, lineup = 0.1, early = 0.82, wrap = V(-0.04, -0.14, 0.04),
	-- (Anim Lab: straight in, no rock-in (review E6); ref Lachmann-762 8:59. lineup 0.1 + a lighter mag: review B1, the gap was a
	-- dark-on-dark sliver)
	magGap = 0.12, handle = V(-0.07, 0, 0), charge = "bolt", seat = { V(0, 0.045, 0.012), V(9, 0, 2.5) } })

-- Quarrel (crossbow, always empty), recreated from the user's reference (MW2 crossbow reload, 0:10-0:14) with our own
-- twist (the spare comes off the bow's own quiver): the bow swings up and rolls right so the rail faces the player (past
-- it, settles), sitting low and left so the left arm stays off the crosshair; the left hand goes under the fore-end to
-- the quiver (front-right, under the rail), draws a spare bolt back out of its clips, swings it under and up the left
-- side, lays it on the rail and slides it into the latch (a click, the bow nods), goes back under the fore-end, and the
-- bow rolls back down (past the hold, settles). No string pull: it cocks itself. Review 2026-11-28: no bolt popping
-- in mid-screen, the hand clears the rail, an eased seat. Spots in grip space from the kit (bolt axis y 0.172, seated
-- shaft centre z -0.685; spare shafts at x 0.1 +-0.017, y +-0.017, centre z -0.425). Studio: player attrs
-- DevQuarrel_<name> (Vector3) override SPOTS on the next reload. Writes arg.arrow, arg.arrowAt, arg.arm, arg.spare.
do
	local SPOTS = {
		T = V(-0.17, -0.26, 0.02), TR = V(10, 10, -46), -- tipped up a little, rolled right, low: the rail toward the eye, limbs + arm under the crosshair
		SEAT = V(0, 0.172, -0.685), -- the loaded bolt's centre
		SPARE = V(0.117, 0.017, -0.425), -- the spare it takes (upper-outer of the four)
		HOLD_Q = V(0.03, -0.125, 0.05), -- the fist off the bolt at the quiver: under it, nock side
		-- the fist off the bolt on the rail: at its tail, above-left, BEHIND the cocked string's V (the forearm runs back
		-- from there, so it never crosses the string; review round 3: the string cut through the cuff)
		HOLD_R = V(-0.19, 0.08, 0.66),
		DRAW = V(0, -0.01, 0.24), -- drawn back out of the clips
		UNDER = V(-0.21, -0.48, 0.2), -- swung under the bow (below the grip)
		SIDE = V(-0.25, -0.06, 0.0), -- up the left side (outside the limb), level with the rail: the glove stays under the crosshair
		AHEAD = V(0, 0.035, -0.06), -- laid on the rail ahead of its seat, nose a touch high (the tail hold stays behind the string)
		FORE = V(0.01, -0.17, 0.02), -- the hand straight down off the fore-end (from its hold)
	}
	local player = game:GetService("Players").LocalPlayer
	local studio = game:GetService("RunService"):IsStudio()
	Poses.RELOAD.Quarrel = function(arg)
		local s = {}
		for k, v in SPOTS do
			s[k] = studio and player and player:GetAttribute("DevQuarrel_" .. k) or v
		end
		local T, TR = s.T, s.TR
		local r = arg.rest
		local take = s.SPARE - s.SEAT -- the bolt (offset from its seat) as it leaves the quiver
		local function hand(off, hold) -- the fist holding the bolt at seat offset `off`, from the hold point
			return s.SEAT + off + hold - r
		end
		local arrow = {
			{ 0.28, take }, { 0.36, take + s.DRAW, stop = true }, -- drawn back out of the clips
			{ 0.47, s.UNDER }, { 0.535, s.SIDE }, -- under the bow and up its left side (0.47 / 0.535: the carry under eased, E22)
			{ 0.57, s.AHEAD, stop = true }, { 0.63, V(0, 0, -0.012) }, { 0.67, Vector3.zero, stop = true }, -- on the rail, slid home
		}
		local function holdAt(u)
			return s.HOLD_Q:Lerp(s.HOLD_R, math.clamp((u - 0.38) / 0.14, 0, 1))
		end
		local handKeys = { { 0, Z }, { 0.04, Z, stop = true }, { 0.11, s.FORE }, { 0.19, hand(take + V(0.02, -0.12, 0.08), s.HOLD_Q) },
			{ 0.26, hand(take, s.HOLD_Q), stop = true } } -- on the spare: a beat to take it
		arrow[1].stop = true
		for _, k in arrow do
			table.insert(handKeys, { k[1], hand(k[2], holdAt(k[1])), stop = k.stop })
		end
		for _, k in { { 0.73, hand(V(-0.12, -0.06, 0.0), s.HOLD_R) }, { 0.79, s.FORE * 0.8 }, { 0.87, Z, stop = true } } do
			table.insert(handKeys, k)
		end
		return {
			grip = {
				key(0, Z, Z), key(0.07, T * 0.35, TR * 0.3), key(0.16, T * 1.06, TR * 1.08), key(0.23, T, TR, true), -- swung + rolled, past it, settles
				key(0.57, T, TR), key(0.6, T + V(0, -0.006, 0.004), TR + V(-2, 0, 1)), -- the bolt laid on the rail
				key(0.67, T, TR, true), key(0.7, T + V(0, 0.008, 0.006), TR + V(3, 0, 1.5)), -- clicked into the latch: a nod
				key(0.74, T, TR, true), key(0.89, T * 0.12, TR * 0.1), key(0.95, T * -0.04, TR * -0.04), key(1, Z, Z), -- rolled back down, past the hold
			},
			hand = handKeys,
			arrowTrack = arrow,
			arm = { { 0, 0 }, { 0.06, 0 }, { 0.2, 1 }, { 0.78, 1 }, { 0.92, 0 } },
			arrowIn = 0.28, -- the spare becomes the loaded bolt
			arrowHome = 0.67, -- seated
			cues = { { 0.12, "Tip" }, { 0.3, "BoltDraw" }, { 0.57, "BoltRail" }, { 0.66, "BoltSeat" }, { 0.84, "Latch" } },
		}
	end
end

-- a free keyframed reload (no mag machinery): the Quarrel
function Poses.tracked(u, arg)
	local t = arg.track
	local p = track(u, t.hand)
	arg.arm = track(u, t.arm)
	arg.arrow = u >= t.arrowIn
	arg.spare = u >= t.arrowIn -- the spare it took is gone from the quiver for the rest of the reload
	arg.arrowAt = (u >= t.arrowIn and u < t.arrowHome) and track(u, t.arrowTrack) or Vector3.zero
	return gripTrack(u, t.grip), CFrame.new(p), 0, false, false, 0
end

-- the mag-swap reload from its tracks (Poses.magSwap with arg.track)
local function swapTrack(u, arg)
	local t = arg.track
	local p = track(u, t.hand)
	arg.bolt = t.bolt and track(u, t.bolt) or 0
	arg.slide = t.slide and track(u, t.slide) or nil
	arg.out1 = u >= t.magOff and u < t.magHome
	local inHand = (u >= t.magOff and u < t.tossAt) or (u >= t.newAt and u < t.magHome)
	arg.magAt = inHand and p - t.magHand or Vector3.zero
	arg.arm = track(u, t.arm)
	arg.rightOff = t.rightOff and track(u, t.rightOff) or 0 -- (Viewmodel: the right hand's simple arm, 0..1)
	if t.right then
		-- the right hand does the load (Longbow): the track is its fist's, the left keeps its hold
		arg.rightAt, arg.rightFade = p + t.side, math.clamp(track(u, t.rightFade), 0, 1)
		return gripTrack(u, t.grip), ID, 0, u >= t.tossAt and u < t.newAt, false, 0
	end
	return gripTrack(u, t.grip), CFrame.new(p), 0, u >= t.tossAt and u < t.newAt, false, 0
end


-- a pistol-family reload from its tracks (Poses.pistol with arg.track)
local function pistolTrack(u, arg)
	local t = arg.track
	local hand = track(u, t.hand)
	arg.hand, arg.fist = hand, step(u, t.fist)
	arg.slide = track(u, t.slide)
	arg.magAt = (u >= t.magTake and u < t.magHome) and hand - arg.seat - (t.seatGap or Vector3.zero)
		or (t.drop and u >= t.drop[1] and u < t.magOut) and t.drop[3] * smooth(t.drop[1], t.drop[2], u)
		or Vector3.zero
	arg.arm = 1
	return gripTrack(u, t.grip), CFrame.new(track(u, t.down)), 0, u >= t.magOut and u < t.magTake, false
end

-- Revolver (Warden): tip the gun in, swing the cylinder out (crane), muzzle up to dump the empties, the left hand
-- brings a speed loader up from below, seats it, lets go, the cylinder swings shut. Writes arg.swing (0..1 of the
-- swing-out), arg.loader (0 hidden .. 1 seated, offset back/down while it travels), arg.eject (0..1 rod push).
-- The simple left arm (2026-11-25): the posed hand drops off screen, the block hand brings the loader in behind the swung-out
-- cylinder, pushes it home and leaves. arg.seat = the block hand with the loader seated (grip space).
-- Anim Lab pass (CoD Basilisk 1:30 + the pistol grammar): keyframed gun instead of tween windows: a dip first, tipped in past the
-- pose, a wrist flick as the cylinder swings out, muzzle up to dump the empties but pushed OUT (the old flip swung the gun into
-- the camera), back down for the loader, which is brought in low (the old route put 14 % of the screen under the arm), the gun
-- bucks as the loader seats, a flick shut, back past the hold and settle.
local RT, RR = V(-0.24, -0.06, -0.38), V(14, -14, -24) -- the tilt (was REVOLVER_TILT)
local REV_DROP = V(0, -1, 0.55) -- the posed hand, further down than the pistol's while the block hand works
local REV_POCKET = V(-0.1, -0.6, 0.3) -- the loader hand's pocket, below the frame (the muzzle-up dump lifts grip space)
function Poses.revolver(u, arg)
	local grip = gripTrack(u, {
		key(0, Z, Z), key(0.04, V(0.01, -0.015, 0.01), V(-3, 2, 3)), -- anticipation
		key(0.1, RT * 1.06, RR * 1.08), key(0.13, RT, RR, true),
		key(0.155, RT + V(0.004, 0, 0), RR + V(2, -3, -7)), key(0.19, RT, RR), -- the flick that throws the cylinder out
		key(0.24, RT + V(0, 0.02, -0.07), RR + V(28, 0, 0)), key(0.27, RT + V(0, 0.025, -0.08), RR + V(33, 0, 1)), -- muzzle up, out
		key(0.295, RT + V(0, 0.015, -0.06), RR + V(25, 0, -1)), -- the jolt that dumps the empties
		key(0.36, RT, RR, true), key(0.5, RT + V(0.003, -0.003, 0), RR + V(1, 0, -1)), -- a drift while the loader comes
		key(0.55, RT + V(0, -0.01, 0), RR + V(-2, 0, 0)), key(0.585, RT + V(0, 0.03, -0.03), RR + V(-5, 0, 4)), -- the loader goes home
		key(0.62, RT, RR, true), key(0.69, RT, RR),
		key(0.71, RT + V(0, 0, 0), RR + V(2, -6, -9)), key(0.74, RT + V(0, 0.004, 0), RR + V(-1, 1, 2)), key(0.77, RT, RR, true), -- flicked shut
		key(0.88, RT * -0.06, RR * -0.06), key(0.96, Z, Z),
	})
	arg.swing = smooth(0.1, 0.18, u) * (1 - smooth(0.69, 0.73, u))
	arg.eject = window(u, 0.25, 0.28, 0.3, 0.34)
	arg.empty = u > 0.265 and u < 0.6 -- empties dumped (just before the RevolverEject cue: no doubled rims) .. the loader seats
	-- below the frame (Warden review A2/#4: the pistol pocket rides up into view with the tipped gun, so the loader
	-- popped in and out in plain sight); the empty loader leaves with the hand, its rounds stay in the cylinder
	local pocket = Poses.PISTOL.pocket + REV_POCKET
	local seat = arg.seat or Vector3.zero
	local hand = track(u, {
		{ 0, pocket }, { 0.3, pocket, stop = true }, { 0.43, seat + Vector3.new(-0.1, -0.14, 0.12) }, { 0.5, seat + Vector3.new(0, -0.02, 0.1) },
		{ 0.565, seat - Vector3.new(0, 0, 0.012) }, { 0.585, seat, stop = true }, { 0.63, seat, stop = true }, -- driven home past the seat, settles
		-- (the on-screen first third of the way out slowly, the rest below the frame: hand-speed gate E22)
		{ 0.67, seat + Vector3.new(-0.05, -0.04, 0.12) },
		{ 0.73, seat + Vector3.new(-0.05, -0.04, 0.12) + (pocket - seat - Vector3.new(-0.05, -0.04, 0.12)) * 0.35, stop = true },
		{ 0.79, pocket },
	})
	-- the block hand + loader exist only from below the frame (u 0.33, Blender trace: fist y 1.12) until they're gone
	-- again (0.75+): the dump's muzzle-up tip carries the pocket into view before that
	arg.hand, arg.fist, arg.arm = hand, u > 0.33 and u < 0.8, 1
	arg.loader = (u > 0.33 and u < 0.8) and 1 or 0
	arg.loaderFull = u < 0.6 -- the rounds are the cylinder's from the seat on
	arg.loaderOffset = hand - seat
	local k = Poses.PISTOL
	-- the posed hand drops deeper than the pistol's (Warden review N1: the muzzle-up dump lifted it, fingers and all, into view)
	-- (down and back up eased, the way down done before the dump tips the gun up: straight down in 0.1 / up in 0.15 it
	-- crossed the screen bottom at 0.29 / 0.41 of the screen per 0.05 s, hand-speed gate E22)
	local down = track(u, { { 0, Vector3.zero }, { 0.02, Vector3.zero, stop = true }, { 0.12, (k.down + REV_DROP) * 0.55 }, { 0.2, k.down + REV_DROP, stop = true }, { 0.8, k.down + REV_DROP, stop = true }, { 0.88, (k.down + REV_DROP) * 0.3 }, { 0.985, Vector3.zero } })
	return grip, CFrame.new(down), 0, false, false, 0
end

-- Break-action (Coachgun, Thumper), keyframed. The gun tips muzzle-down and the flip drops the barrels open (they
-- bounce on the hinge stop), a jolt throws both hulls out, the left hand drops out of view for two shells, turns
-- palm-down and comes in over the top: it slides one shell into the right chamber, shifts across and slides the
-- other into the left, goes back round the left of the barrels to under the fore-end, and an upward wrist snap
-- swings the barrels shut.
-- arg (grip space): foreAt(open) = the fore-end hold at that break, hand = its rest point, seat = { each chamber's
-- seated shell (open) }, boreBack = the open bore's backward direction, drop = how far the hand sinks with the
-- fore-end, pivot = the held palm (what carries the shells; the Viewmodel closes the hand into a plain block), keys / tilt = Studio
-- overrides of Poses.BREAK. Writes arg.open (0..1, overshoots on the bounce), arg.lever (0..1 top lever thumbed over),
-- arg.old / arg.fresh (which shells show), arg.shellAt = { grip-space offset of each shell from seated }.
Poses.BREAK = {
	-- (grip space; the open bore runs back along (0, 0.62, 0.79), "up" off it is (0, 0.79, -0.62))
	-- squared up (only tipped down) for the load: turned side-on toward the eye the breech sat centre-left, so a left arm
	-- reaching it from the left covered both chambers; straight, the arm comes in from the left and the chambers read
	-- (Play search: right chamber 100% on every frame, the left one except while the hand is on it)
	tilt = CFrame.new(0, 0.127, -0.148) * CFrame.Angles(rad(-10), 0, 0),
	flip = CFrame.new(0, -0.03, -0.03) * CFrame.Angles(rad(-14), 0, rad(-4)), -- the flick down that drops the barrels
	jolt = CFrame.new(0, 0.015, 0.02) * CFrame.Angles(rad(4), 0, 0), -- throws the hulls out (halved: it popped the gun up 0.3, review A3)
	-- wrist snap that swings the barrels shut: 16 deg with a dip (22 deg about the elbow lifted the gun 0.12 above
	-- hip at u 0.8, review A2; this peaks 0.05 below it)
	snap = CFrame.new(0, -0.1, 0.03) * CFrame.Angles(rad(16), 0, 0),
	-- out of view below for the shells; forward too, since grip "down" leans back toward the face in the tilt
	pocket = Vector3.new(-0.35, -0.6, -0.35),
	over = Vector3.new(0, 0.07, 0.06), -- back up the bore from the lined-up spot: the hand comes in over the top
	lift = Vector3.new(0, 0.049, 0.063), -- back up the bore off the first chamber before shifting across
	-- round the left of the gun on the way up and back, LOW (review A1: higher, the forearm swept the screen centre,
	-- 13% of the screen at u 0.68; this route: <= 5% on the way in/out, 0 cells in the centre third, clip-free)
	beside = Vector3.new(-0.3, -0.25, -0.1),
	under = Vector3.new(-0.04, -0.2, 0), -- back under the fore-end before it takes hold
	hold = Vector3.new(0, -0.055, -0.071), -- first shell, from the hand: just down the bore from the palm
	gap = Vector3.new(-0.075, 0.031, 0.039), -- second shell, from the first: beside it in the fingers, a bit further back
	nudge = Vector3.new(-0.07, 0.05, 0.03), -- hand shift while it loads (grip space)
	-- the whole gun sits lower + further out for the reload (user: the loading arm got stuck at the screen edge; on
	-- the way in and out over the gun the forearm came within 0.14 of the eye and filled the screen). Position =
	-- camera-space shift, rotation = turn about the hip pose (a tip-down brought the forearm CLOSER: 0.12); blended
	-- in with the break, out after the snap. Play trace: nearest arm point 0.29+ through the whole reload
	-- 0.28 low (was 0.15): the loading hand stays under the crosshair (user: lower on screen)
	low = CFrame.new(0, -0.28, -0.04),
	-- Thumper (one fat 40 mm round, its own pass: Poses.thumper). Grip-space load pose about the elbow: the gun turns
	-- muzzle-left 35 and tips down a touch so its LEFT side faces the eye and the open breech stands beside the receiver,
	-- its bore up (Play 2026-11-28: canted muzzle-up, the bore pointed at the eye and the tall receiver hid the breech and
	-- the case behind it); thTP keeps the grip where it was (the turn is about the elbow)
	thTP = Vector3.new(0.32, 0.06, -0.12),
	thTR = Vector3.new(-6, 35, 0),
	thLow = CFrame.new(0.02, -0.12, -0.08), -- lowered: the eye looks down onto the breech (0.18 sank it off the screen while the hand fetched)
	-- the block fist holds / pushes a round from behind its rim's left edge: thRim back from the round's centre along the
	-- bore (the 40 mm case's rim is 0.125 behind its centre), thHold to the side (clear of the receiver's breech face)
	thRim = 0.2,
	thHold = Vector3.new(-0.1, 0.03, -0.045), -- (up and forward a touch: the corner grazed the receiver face)
	thExtract = 0.1, -- the extractor lifts the spent case this far as the barrel drops
	thShort = 0.08, -- the push stops with the round this far out
	thSide = Vector3.new(-0.1, 0.04, 0.02), -- the approach to the breech: in from the left (offsets from the target)
	thToss = Vector3.new(-0.2, -0.1, -0.14), -- the flick that throws the spent case away: camera left and down (grip left points at the eye in the turn)
	thClear = Vector3.new(-0.22, 0.02, 0.1), -- off the fore-end as the flick drops it, out to the left
	thPocket = Vector3.new(-0.3, -0.58, -0.05), -- off screen, lower left (offset from the resting fist)
	thPocketDepth = 0.5, -- (how deep: the fist still clears the frame, hand-speed gate E22)
	thPress = Vector3.new(0, 0.013, -0.05), -- the press on the breech end, along the open barrel's top (off the ladder sight)
}
local SHELL_OUT = 0.22 -- a fresh shell lines up this far back from seated
local PUSH = 0.1 -- how far the hand starts it in before letting go
local EXTRACT = 0.05 -- the extractor lifts the hulls this far before they fly

-- Thumper (one fat 40 mm round), Anim Lab pass from the CoD study (SPW 40MM / RPG-7, vault/anim-study.md): a dip, then
-- the gun swings muzzle-left to show its left side (past, settle) while the flick drops the barrel open; the block fist
-- hooks the spent case off the extractor, draws it out and flicks it away left (our twist: no ejector, the hand throws
-- it), drops for a fresh round, brings it up on an arc, lines it up behind the chamber (a beat), thumbs it home (the
-- gun gives), then presses the raised breech end down: it rides it part way and lets go, the barrel snaps shut (the
-- gun jolts up) and the hand goes back round the left to the fore-end (a slap from under played below the screen).
-- The fist works in one space here, offsets from its resting spot (arg.rest); arg.straight only moves the shoulder.
local function thumper(u, arg)
	u = retime(THUMPER_TIME, u, 1, 2) -- every track below is #381's, read at the retimed u
	local k = arg.keys or Poses.BREAK
	local bb, seat, R = arg.boreBack, arg.seat[1], arg.rest
	local TP, TR = k.thTP, k.thTR
	local grip = gripTrack(u, {
		key(0, Z, Z),
		key(0.04, V(0, -0.012, 0.01), V(-2.5, 0, -2)), -- anticipation: dips and rolls the other way
		key(0.09, TP * 0.6, TR * 0.55),
		key(0.14, TP * 1.08, TR * 1.1), -- swings past the pose (the flick that drops the barrel)
		key(0.19, TP, TR, true),
		key(0.23, TP + V(-0.006, 0.004, 0.004), TR + V(0, 0, 2)), -- the case comes out: the gun tugs toward the hand
		key(0.28, TP, TR),
		key(0.45, TP + V(0.004, -0.004, 0), TR + V(1, 0, -1)), -- a slow drift while the hand fetches
		key(0.55, TP + V(0, -0.006, 0), TR + V(-1.5, 0, 0)),
		key(0.59, TP + V(0.008, -0.014, -0.006), TR + V(-3, 0, -2)), -- the thumb drives it home: the gun gives
		key(0.635, TP, TR, true),
		key(0.67, TP + V(0, -0.012, 0.004), TR + V(-2.5, 0, -1)), -- the press on the breech pushes the gun down a touch
		key(0.7, TP + V(0, 0.02, 0.008), TR + V(5, 0, 1.5)), -- the barrel snaps shut: the gun jolts up
		key(0.75, TP * 0.6, TR * 0.55), -- straight on back up while the hand goes round to the fore-end
		key(0.88, V(0.006, -0.008, 0.008), V(-2.5, 0.4, -1.6)), -- back to the hold, past it
		key(0.96, Z, Z),
		key(0.97, Z, Z),
		key(1, Z, Z),
	})
	-- the barrel: the flick drops it open (it bounces off the stop); the press rides it half way, then it snaps shut
	local open
	if u < 0.635 then
		open = keyed(u, { { 0, 0 }, { 0.08, 0 }, { 0.12, 1.07 }, { 0.15, 1 }, { 0.635, 1 } })
	elseif u < 0.67 then
		open = 1 - 0.35 * smooth(0.635, 0.67, u)
	else
		open = 0.65 * math.max(0, 1 - (u - 0.67) / 0.025)
	end
	local o = math.min(open, 1)
	-- a spot held on the open barrel, carried as the barrel closes to o (the fist presses the breech end down)
	local angle = math.atan2(bb.Y, bb.Z)
	local function ride(spot, at)
		return arg.hinge + CFrame.Angles(angle * (1 - at), 0, 0):VectorToWorldSpace(R + spot - arg.hinge) - R
	end
	local function fore(at)
		return arg.foreAt(at) - arg.hand + arg.drop * at
	end
	-- spots, offsets from the resting fist: the fist sits k.thRim behind a round's base, along the bore
	local grab = seat + bb * (k.thExtract + k.thRim) + k.thHold - R -- on the spent case's rim (the extractor lifted it)
	local out = grab + bb * 0.14 -- the case drawn clear of the chamber
	-- the push stops with the round thShort out (the block fist can't follow it into the breech), it slides home itself
	local home = seat + bb * (k.thRim + k.thShort) + k.thHold - R
	local line = home + bb * 0.22 -- lined up behind the chamber, a clear gap before its mouth (0.16 left none, review)
	-- on the breech end, over the seated round; it rides only a third of the way (further, the fist ran into the ladder
	-- sight and the cuff into the breech as it neared the receiver)
	local press = home + bb * 0.06 + k.thPress
	local pos
	if u < 0.05 then
		pos = fore(o) -- on the fore-end until the flick
	elseif u >= 0.635 and u < 0.67 then
		pos = ride(press, o) -- presses the breech end down, riding it a third of the way
	elseif u >= 0.67 then -- lets go (the barrel snaps shut) and goes round the left of the gun to the fore-end
		local off = ride(press, 0.65)
		pos = track(u, {
			{ 0.67, off },
			{ 0.69, off + V(-0.1, 0.08, 0.04) }, -- off it, up and left
			{ 0.765, V(-0.22, 0, 0.02) }, -- beside the gun
			{ 0.81, V(-0.06, -0.05, 0.02) },
			{ 0.86, Z, stop = true }, -- the fore-end hold
			{ 1, Z },
		})
	else
		local keys = {
			{ 0.05, Z },
			{ 0.09, k.thClear }, -- lets go and steps out left before the flick drops the fore-end
			{ 0.15, grab + k.thSide },
			{ 0.18, grab, stop = true }, -- hooks the rim (a beat)
			{ 0.2, grab },
			{ 0.26, out },
			{ 0.29, out + k.thToss * 0.6 }, -- the flick: the case flies (CaseToss)
			{ 0.32, out + k.thToss },
			-- (the pocket shallower, still below the frame: a shorter way down and back up, hand-speed gate E22)
			{ 0.39, k.thPocket * (k.thPocketDepth or 1), stop = true },
			{ 0.41, k.thPocket * (k.thPocketDepth or 1) },
			{ 0.48, line + k.thSide * 1.6 + V(0, -0.06, 0.02) }, -- up on an arc from the lower left, the round shown (in at the line-up's height: lower, its nose swept the hinge)
			{ 0.53, line, stop = true }, -- lined up behind the chamber, a beat
			{ 0.565, line },
			{ 0.61, home, stop = true }, -- thumbed in (the round slides the last of the way)
			{ 0.635, press }, -- onto the breech end
		}
		pos = track(u, keys)
	end
	-- the round rides ahead of the fist along the bore: the spent case from the hook to the flick, the fresh one from the
	-- pocket until it's home (grip-space offset from seated)
	local function held(p)
		return R + p - bb * k.thRim - k.thHold - seat
	end
	local old = u < 0.29 -- hidden on the CaseToss frame (its flying copy spawns there: two cases showed for a frame)
	local shellAt = { Vector3.zero }
	if old then
		-- (lifted once the barrel is fully open: the open bore's direction mid-swing pushed it into the frame)
		shellAt[1] = u < 0.18 and bb * k.thExtract * smooth(0.145, 0.175, u) or held(pos)
	elseif u < 0.61 then
		shellAt[1] = held(pos)
	else -- let go: it slides the last of the way home
		shellAt[1] = bb * k.thShort * (1 - smooth(0.61, 0.635, u))
	end
	arg.open, arg.old, arg.fresh, arg.shellAt = open, old, u >= 0.4 and open > 0.02, shellAt
	arg.lever = keyed(u, { { 0, 0 }, { 0.03, 0 }, { 0.07, 1 }, { 0.7, 1 }, { 0.72, 0 } })
	-- the shoulder only: the high loading shoulder for the breech work, the normal one again as the hand goes under the
	-- fore-end (level from the high one, the cuff ran 0.04 into the fore-end's belly as it rode it shut)
	arg.straight = keyed(u, { { 0, 0 }, { 0.05, 0 }, { 0.13, 1 }, { 0.74, 1 }, { 0.84, 0 } })
	arg.low, arg.lowAt = keyed(u, { { 0, 0 }, { 0.1, 1 }, { 0.7, 1 }, { 0.86, 0 } }), k.thLow
	return grip, CFrame.new(pos), 0, false, false, 0
end

function Poses.breakAction(u, arg)
	if arg.single then
		return thumper(u, arg)
	end
	local k = arg.keys or Poses.BREAK
	local tilt = arg.tilt or k.tilt
	local grip = keyed(u, {
		{ 0, ID }, { 0.08, tilt }, { 0.11, tilt * k.flip }, { 0.16, tilt }, { 0.18, tilt * k.jolt }, { 0.23, tilt },
		{ 0.76, tilt }, { 0.8, tilt * k.snap }, { 0.84, k.snap:Lerp(ID, 0.6) * SLAM }, { 0.97, ID },
	})
	-- barrels: dropped by the flip with a bounce off the stop, held open, swung shut by the snap
	local open = keyed(u, { { 0, 0 }, { 0.09, 0 }, { 0.13, 1.07 }, { 0.16, 1 }, { 0.79, 1 }, { 0.82, 0 } })
	local o = math.min(open, 1)
	local fore = arg.foreAt(o) - arg.hand + arg.drop * o

	-- hand spots (offsets from its hold): shell i lined up behind its chamber, started in by the hand, then let go
	-- (muzzle down, it slides home on its own)
	local back = arg.boreBack * SHELL_OUT
	local seat2 = arg.seat[2] or arg.seat[1]
	local h1 = arg.seat[1] + back - k.hold - arg.pivot
	local h2 = seat2 + back - k.hold - k.gap - arg.pivot
	local push = arg.boreBack * PUSH
	local in1, in2 = h1 - push, h2 - push
	local pos = keyed(u, {
		{ 0, fore }, { 0.18, fore }, { 0.29, fore + k.pocket }, { 0.33, fore + k.pocket }, { 0.38, h1 + k.over + k.beside },
		{ 0.42, h1 + k.over }, { 0.45, h1 }, { 0.49, in1 }, { 0.52, in1 + k.lift }, { 0.56, h2 + k.lift }, { 0.58, h2 },
		{ 0.62, in2 }, { 0.65, h2 + k.over }, { 0.69, h2 + k.over + k.beside }, { 0.73, fore + k.beside },
		{ 0.76, fore + k.under }, { 0.79, fore }, { 1, fore },
	})
	local load = keyed(u, { { 0, 0 }, { 0.25, 0 }, { 0.35, 1 }, { 0.67, 1 }, { 0.75, 0 } })
	local left = CFrame.new(pos + k.nudge * load)
	-- the straight loading arm blends in and out while the hand is below the screen
	arg.straight = keyed(u, { { 0, 0 }, { 0.22, 0 }, { 0.31, 1 }, { 0.69, 1 }, { 0.745, 0 } })

	-- old hulls: lifted by the extractor, then flung (ShellsOut cue); fresh ones ride the hand from the pocket until
	-- each is pushed home
	local old = u < 0.16
	local shellAt = { Vector3.zero, Vector3.zero }
	if old then
		local lift = arg.boreBack * EXTRACT * smooth(0.12, 0.155, u)
		shellAt = { lift, lift }
	else
		local loose = back - push -- where a shell is when the hand lets go
		local let = 0.49
		shellAt[1] = u < let and pos - h1 + back or loose * (1 - smooth(let, let + 0.025, u))
		shellAt[2] = u < 0.62 and pos - h2 + back or loose * (1 - smooth(0.62, 0.64, u))
	end
	arg.open, arg.old, arg.fresh, arg.shellAt = open, old, u >= 0.3 and open > 0.02, shellAt
	arg.lever = keyed(u, { { 0, 0 }, { 0.03, 0 }, { 0.07, 1 }, { 0.8, 1 }, { 0.82, 0 } })
	-- held through the snap (blending out under it lifted the gun above hip, review A2)
	arg.low, arg.lowAt = keyed(u, { { 0, 0 }, { 0.1, 1 }, { 0.86, 1 }, { 0.97, 0 } }), k.low
	return grip, left, 0, false, false, 0
end

-- Knife: anticipation (slow wind-up) -> fast arc through the centre -> follow-through -> recover.
-- side 1 = forehand right-to-left, -1 = backhand, mirrored.
local SLASH = {
	{ u = 0, pos = Vector3.zero, rot = Vector3.zero },
	{ u = 0.3, pos = Vector3.new(0.12, 0.04, -0.12), rot = Vector3.new(12, -30, -35), ease = "inout" },
	{ u = 0.37, pos = Vector3.new(0, 0, -0.32), rot = Vector3.new(-5, 18, 10), ease = "in" },
	{ u = 0.45, pos = Vector3.new(-0.1, -0.1, -0.38), rot = Vector3.new(-25, 50, 45), ease = "out" },
	{ u = 0.6, pos = Vector3.new(-0.12, -0.14, -0.34), rot = Vector3.new(-30, 58, 50), ease = "out" },
	{ u = 1, pos = Vector3.zero, rot = Vector3.zero, ease = "inout" },
}

local EASE = {
	inout = function(t)
		return t * t * (3 - 2 * t)
	end,
	["in"] = function(t)
		return t * t
	end,
	out = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
}

local function slashKey(key, side)
	local p, r = key.pos, key.rot
	return CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
end

function Poses.slash(u, side)
	side = side or 1
	for i = 2, #SLASH do
		local a, b = SLASH[i - 1], SLASH[i]
		if u <= b.u then
			local t = EASE[b.ease]((u - a.u) / (b.u - a.u))
			return slashKey(a, side):Lerp(slashKey(b, side), t), ID, 0, false, false
		end
	end
	return ID, ID, 0, false, false
end

-- Pump-action: snap the fore-end back (the left hand rides with it), spent shell out, slam forward.
local PUMP_TRAVEL = 0.17
-- the hand rides 0.11 of the stroke (the fist slides along the fore-end) and dips: riding the full 0.17 put the glove cuff
-- 0.057 into the receiver and the watch strap into the saddle at pump-back (review E10)
local PUMP_HAND = Vector3.new(0, -0.015, PUMP_TRAVEL - 0.06)
function Poses.pump(u)
	local back = smooth(0, 0.38, u) * (1 - smooth(0.5, 0.82, u))
	local grip = ID:Lerp(CFrame.new(0, -0.02, 0.03) * CFrame.Angles(rad(4), 0, rad(-3)), window(u, 0, 0.3, 0.6, 1))
	return grip, CFrame.new(PUMP_HAND * back), 0, false, false, PUMP_TRAVEL * back
end
-- the shell reload's closing pump: the hand is still coming back from the belt, so the stroke waits for it to land (rest-
-- layer review S1: it racked with no hand on it, seen only at full speed)
function Poses.pumpLoad(u)
	local back = smooth(0.4, 0.62, u) * (1 - smooth(0.68, 0.9, u))
	local grip = ID:Lerp(CFrame.new(0, -0.02, 0.03) * CFrame.Angles(rad(4), 0, rad(-3)), window(u, 0.4, 0.58, 0.75, 1))
	return grip, CFrame.new(PUMP_HAND * back), 0, false, false, PUMP_TRAVEL * back
end
Poses.cues.pumpLoad = { { 0.42, "Pump" }, { 0.5, "Eject" } } -- the hull flies mid rear stroke (it showed ~0.1 s after the stroke, review v4)

-- The simple left arm (user rules 2026-11-25: every reload uses the LEFT hand; the left arm is the straight arm with the
-- block hand everywhere). These poses move the block hand only: `left` is its offset (grip space) from the gun's hold.
local TUG = CFrame.new(0, -0.015, 0.01) * CFrame.Angles(rad(-3), 0, 0)
Poses.SWAP = {
	tilt = CFrame.new(-0.05, 0.12, 0.02) * CFrame.Angles(rad(10), rad(4), rad(-26)), -- gun tilts right, mag well toward the hand
	boltTilt = CFrame.new(-0.03, 0.03, 0) * CFrame.Angles(rad(5), rad(4), rad(-14)),
	slap = CFrame.new(0.03, 0.005, 0) * CFrame.Angles(0, rad(-2), rad(-5)), -- the palm hits the receiver
	pocket = Vector3.new(-0.35, -0.95, -0.2), -- grip space: out of view, bottom left
	via = Vector3.new(-0.12, -0.06, -0.05), -- beside the mag on the way in and out
	toss = Vector3.new(-0.22, -0.12, -0.05), -- the flick that throws the old mag away
}
local PULL = 0.28 -- how far the mag slides before the hand swings away
local SWAP_EMPTY = 0.74 -- an empty reload does the mag in this share of its time, then the bolt

-- Mag-fed long guns: the hand leaves the handguard, takes the mag, pulls it out and away, comes back with a fresh one,
-- pushes it home; empty adds a bolt pull. arg (grip space): rest = the hold, mag = hand on the mag, bolt = hand on the
-- bolt, out = the mag's way out, empty. Writes arg.magAt (mag offset), arg.bolt (0..1 pulled), arg.arm (0..1 loading arm).
function Poses.magSwap(u, arg)
	if arg.track then
		return swapTrack(u, arg)
	end
	local k, s = Poses.SWAP, arg.empty and SWAP_EMPTY or 1
	local at, pocket = arg.mag - arg.rest, k.pocket - arg.rest
	local via, pulled = at + k.via, at + arg.out * PULL
	local pos = {
		{ 0, Vector3.zero }, { 0.04 * s, Vector3.zero }, { 0.11 * s, via }, { 0.16 * s, at }, { 0.19 * s, at }, { 0.26 * s, pulled },
		{ 0.31 * s, pulled + k.toss }, { 0.38 * s, pocket }, { 0.46 * s, pocket }, { 0.57 * s, pulled }, { 0.66 * s, at }, { 0.71 * s, at }, { 0.77 * s, via },
	}
	local grip = {
		{ 0, ID }, { 0.11 * s, k.tilt }, { 0.19 * s, k.tilt }, { 0.22 * s, k.tilt * TUG }, { 0.29 * s, k.tilt },
		{ 0.64 * s, k.tilt }, { 0.665 * s, k.tilt * SLAM }, { 0.73 * s, k.tilt },
	}
	arg.bolt = 0
	if arg.empty then
		-- a handle on the left is pulled back and let go; one on the right is out of the left hand's straight reach, so the
		-- bolt stays back until the hand slaps the receiver's left side and it runs home
		local bolt = arg.bolt0 - arg.rest
		local back = arg.slap and bolt or bolt + Vector3.new(0, 0, arg.boltPull)
		local over = bolt + arg.boltVia
		local jolt = arg.slap and k.slap or TUG
		for _, key in { { 0.65, over }, { arg.slap and 0.69 or 0.7, arg.slap and over or bolt }, { 0.73, bolt }, { 0.79, back }, { 0.82, arg.slap and over or back }, { 0.86, back + arg.boltVia }, { 0.95, Vector3.zero } } do
			table.insert(pos, key)
		end
		for _, key in { { 0.58, k.tilt }, { 0.67, k.boltTilt }, { 0.73, k.boltTilt }, { arg.slap and 0.755 or 0.79, k.boltTilt * jolt }, { 0.82, k.boltTilt * (arg.slap and ID or jolt) }, { 0.84, k.boltTilt * (arg.slap and ID or SLAM) }, { 0.89, k.boltTilt }, { 1, ID } } do
			table.insert(grip, key)
		end
		arg.bolt = keyed(u, arg.slap and { { 0, 0 }, { 0.04, 1 }, { 0.73, 1 }, { 0.75, 0 } } or { { 0, 0 }, { 0.73, 0 }, { 0.79, 1 }, { 0.82, 1 }, { 0.835, 0 } })
	else
		table.insert(pos, { 0.88, Vector3.zero })
		table.insert(grip, { 0.82, k.tilt })
		table.insert(grip, { 0.98, ID })
	end
	local p = keyed(u, pos)
	arg.out1 = u >= 0.19 * s and u < 0.7 * s -- the mag is out: the belt goes with the box
	arg.magAt = (u >= 0.19 * s and u < 0.66 * s) and p - at or Vector3.zero
	-- the old mag is thrown away (a falling copy, MagToss), the hand goes empty, and comes back up with a fresh one
	local gone = u >= 0.3 * s and u < 0.43 * s
	arg.arm = keyed(u, { { 0, 0 }, { 0.08 * s, 0 }, { 0.2 * s, 1 }, { 0.72 * s, 1 }, { 0.9, 0 } })
	return keyed(u, grip), CFrame.new(p), 0, gone, false, 0
end
Poses.cues.magSwap = { { 0.19, "MagPull" }, { 0.295, "MagToss" }, { 0.655, "MagIn" }, { 0.69, "Belt" } }
Poses.cues.magSwapEmpty = { { 0.19 * SWAP_EMPTY, "MagPull" }, { 0.295 * SWAP_EMPTY, "MagToss" }, { 0.655 * SWAP_EMPTY, "MagIn" }, { 0.69 * SWAP_EMPTY, "Belt" }, { 0.75, "Slide" } }

-- Pistol (user): the gun tilts right, the slide cocks back, the left hand brings the mag up and slides it in, the slide
-- clocks forward. The two-handed grip stays as it is: the posed hand drops off screen, the block hand does the loading,
-- the posed hand comes back. arg: seat = block hand with the mag home (grip space), out = the mag's way out, empty.
-- Writes arg.slide (0..1 back), arg.magAt, arg.fist (block hand shown), arg.hand (its grip-space spot).
Poses.PISTOL = {
	tilt = CFrame.new(-0.16, 0.1, -0.24) * CFrame.Angles(rad(14), rad(6), rad(-34)),
	cock = CFrame.new(0, 0.005, 0.03) * CFrame.Angles(rad(5), 0, 0), -- the slide hits its stop
	seat = CFrame.new(0, 0.085, 0.01) * CFrame.Angles(rad(9), 0, rad(3)), -- the palm drives the mag home and lifts the gun
	clock = CFrame.new(0, -0.008, -0.03) * CFrame.Angles(rad(-5), 0, 0), -- the slide runs forward
	pocket = Vector3.new(-0.6, -1.5, 0),
	down = Vector3.new(-0.2, -1, 0.3), -- where the posed hand goes
	-- Pistol v9 (Poses.RELOAD.Pistol): the load pose and the slide-stop spot
	-- v5's turn, lower: at v5's height the gun rose to the eye line (grip 0.09 under the crosshair) and the release
	-- brought the left fist to the crosshair, its forearm across the middle of the screen (Play 2026-11-28)
	load = Vector3.new(-0.17, -0.09, -0.26), -- (at -0.15 the fresh mag lined up at the bottom 5% of the screen, review H1)
	loadTurn = Vector3.new(32, 20, -45),
}
function Poses.pistol(u, arg)
	if arg.track then
		return pistolTrack(u, arg)
	end
	local k = Poses.PISTOL
	local tilt = k.tilt
	local grip = keyed(u, {
		{ 0, ID }, { 0.12, tilt }, { 0.15, tilt }, { 0.175, tilt * k.cock }, { 0.22, tilt }, { 0.56, tilt },
		{ 0.6, tilt * k.seat }, { 0.68, tilt * k.seat }, { 0.75, tilt }, { 0.78, tilt }, { 0.8, tilt * k.clock }, { 0.85, tilt }, { 0.98, ID },
	})
	local line = arg.seat + arg.out * 0.4
	local hand = keyed(u, {
		-- up to the well, then one straight push home (the struggle is out for now, user 2026-11-25)
		{ 0, k.pocket }, { 0.21, k.pocket }, { 0.38, line }, { 0.6, arg.seat }, { 0.67, arg.seat },
		{ 0.71, arg.seat + arg.out * 0.1 }, { 0.81, k.pocket },
	})
	arg.hand, arg.fist = hand, u > 0.14 and u < 0.84
	arg.slide = keyed(u, { { 0, arg.empty and 1 or 0 }, { 0.135, arg.empty and 1 or 0 }, { 0.175, 1 }, { 0.78, 1 }, { 0.8, 0 } })
	arg.magAt = (u > 0.21 and u < 0.6) and hand - arg.seat or Vector3.zero
	arg.arm = 1
	local down = keyed(u, { { 0, Vector3.zero }, { 0.03, Vector3.zero }, { 0.13, k.down }, { 0.84, k.down }, { 0.97, Vector3.zero } })
	return grip, CFrame.new(down), 0, u >= 0.185 and u < 0.23, false
end
Poses.cues.pistol = { { 0.14, "SlideBack" }, { 0.185, "MagOut" }, { 0.59, "MagIn" }, { 0.78, "Slide" } }

-- One shell into the tube: the block hand comes up from the belt with a shell, pushes it into the loading port and drops
-- back for the next. Offsets from the belt spot. arg: toPort = belt -> shell lined up behind the port. Writes
-- arg.shell (0 = hidden, else how far the shell still has to go, 1 = in the hand).
function Poses.shellIn(u, arg)
	-- Anim Lab (CoD Bryson 800 3:28): the hand arcs up from under the gun (not a straight line), lines the shell up behind
	-- the port (a beat), thumbs it a hair past home and back while the gun bobs down with the push and settles, then arcs
	-- down for the next one
	local lined, home = arg.toPort + Vector3.new(-0.02, -0.18, 0.05), arg.toPort -- lined up BELOW the port with a gap, a push long enough to read (review: 0.07 back butted the trigger guard; 0.12 back put the fist on the right pinky; 0.12 below moved 8 px)
	local push = (home - lined).Unit
	local p = track(u, {
		{ 0, Vector3.zero }, { 0.06, Vector3.zero, stop = true }, { 0.2, arg.toPort * 0.45 + Vector3.new(-0.03, -0.08, 0.04) },
		{ 0.38, lined }, { 0.45, lined + push * 0.01, stop = true }, -- lined up behind the port, a beat
		{ 0.57, home + push * 0.008 }, { 0.61, home, stop = true }, { 0.68, home, stop = true },
		{ 0.8, arg.toPort * 0.5 + Vector3.new(-0.05, -0.1, 0.05) }, { 0.95, Vector3.zero },
	})
	arg.shell = u > 0.05 and u < 0.6
	local grip = gripTrack(u, {
		key(0, Z, Z), key(0.3, V(0, 0.004, 0), V(0, 0, 1.5)), key(0.5, Z, Z),
		key(0.59, V(0, -0.014, 0.01), V(-3, 0, -1)), -- the push bobs the gun down
		key(0.67, V(0, 0.004, -0.003), V(0.8, 0, 0.3)), key(0.78, Z, Z),
	})
	return grip, CFrame.new(p), 0, false, false, 0
end

local LOWERED = CFrame.new(0.05, -0.55, 0.25) * CFrame.Angles(rad(-40), 0, rad(12))

function Poses.equip(u)
	return LOWERED:Lerp(ID, 1 - (1 - u) ^ 3), ID, 0, false, false
end

return Poses
