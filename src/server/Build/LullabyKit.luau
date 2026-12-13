-- THE LULLABY (Blackwell easter egg wonder weapon): Dr Hollis's tranquilliser cannon. INTERIM model, one file, so a
-- Claude Design version can replace it whole: return { Version, Assets = { Lullaby = { groups } } } in the same kit
-- format (BuildModels.buildProp) and keep the group names below.
-- Built on the Thumper's frame so it shares its break-open reload one to one (Viewmodel break setup reads Handle /
-- Barrels / Shell1 and the Hinge / Muzzle / LeftGrip / EjectionPort markers): same geometry, its own look -
--   two tones (near-black gunmetal, dark grey) + ONE warm accent (brass: the pressure gauge, the vial cage bands,
--   the CO2 valve) + the sedative glow (pale green, Neon Glow slot, <= 0.55 per channel)
--   added: a glass sedative vial in brass bands on the barrel's left side, a CO2 bottle under its front, a pressure
--   gauge on the left of the frame, a pale-green dart canister (Shell1) instead of the 40 mm shell.
local BoxKit = require(script.Parent.BoxKit)

local GUNMETAL, GREY, BRASS, GLASS, GLOW = "1e2124", "4a4e54", "8a6a36", "9fb5a8", "5a8c6b"

-- Thumper colour -> Lullaby colour (by slot + colour)
local RECOLOUR = {
	Steel = GREY, SteelDark = GUNMETAL, Polymer = "26282b", Furniture = "3a3e43", Bone = "3a3e43",
	Accent = BRASS, Brass = BRASS, GripPolymer = "34373b",
}

local function copy(t)
	local out = {}
	for k, v in t do
		out[k] = if type(v) == "table" then copy(v) else v
	end
	return out
end

local Y90 = { 0, 0.7071068, 0, 0.7071068 } -- a cylinder's axis (X) turned to run along the barrel (Z)
local Z90 = { 0, 0, 0.7071068, 0.7071068 } -- ... or standing up (Y)

local function p(name, shape, slot, color, size, pos, q, glow)
	q = q or { 0, 0, 0, 1 }
	return { name = name, shape = shape, slot = slot, color = color, glow = glow == true, size = size,
		cf = { pos[1], pos[2], pos[3], q[1], q[2], q[3], q[4] } }
end

-- on the barrel (breaks open with it). The ladder sight looks along the barrel top (y ~0.375) and the left hand holds
-- the fore-end at z -0.56, so the vial rides the barrel's LEFT side ahead of the hand, the CO2 bottle hangs under its
-- front (the barrel: radius 0.08 about y 0.2, z -0.95..-0.3; bands to 0.086; fore-end to z -0.73)
local function barrelAdds()
	local list = {}
	local vx, vy, vz, len = -0.132, 0.2, -0.77, 0.2
	-- bracket to the barrel + two brass clamp bands round the glass
	table.insert(list, p("VialBracket", "Block", "SteelDark", GUNMETAL, { 0.05, 0.035, len - 0.04 }, { vx + 0.03, vy, vz }))
	for i, dz in { -len / 2 + 0.025, len / 2 - 0.025 } do
		table.insert(list, p("VialBand" .. i, "Cylinder", "Brass", BRASS, { 0.022, 0.1, 0.1 }, { vx, vy, vz + dz }, Y90))
	end
	-- the vial: glass tube, the sedative inside (glows), a rubber stopper at the back, a feed line into the barrel
	table.insert(list, p("VialGlass", "Cylinder", "Glass", GLASS, { len, 0.085, 0.085 }, { vx, vy, vz }, Y90))
	table.insert(list, p("VialDose", "Cylinder", "Glow", GLOW, { len - 0.04, 0.06, 0.06 }, { vx, vy - 0.004, vz }, Y90, true))
	table.insert(list, p("VialStopper", "Cylinder", "Polymer", "26282b", { 0.03, 0.07, 0.07 }, { vx, vy, vz + len / 2 + 0.012 }, Y90))
	table.insert(list, p("FeedLine", "Cylinder", "SteelDark", GUNMETAL, { 0.06, 0.022, 0.022 }, { vx + 0.035, vy, vz + len / 2 + 0.03 }))
	-- CO2 bottle under the barrel front: grey body, rounded nose, brass valve at the back, a dark strap + hanger
	local cy, cz, clen = 0.055, -0.86, 0.2
	table.insert(list, p("CO2Bottle", "Cylinder", "Steel", GREY, { clen, 0.1, 0.1 }, { 0, cy, cz }, Y90))
	table.insert(list, p("CO2Nose", "Ball", "Steel", GREY, { 0.1, 0.1, 0.1 }, { 0, cy, cz - clen / 2 }))
	table.insert(list, p("CO2Valve", "Cylinder", "Brass", BRASS, { 0.03, 0.06, 0.06 }, { 0, cy, cz + clen / 2 + 0.012 }, Y90))
	table.insert(list, p("CO2Strap", "Cylinder", "SteelDark", GUNMETAL, { 0.02, 0.112, 0.112 }, { 0, cy, cz - 0.02 }, Y90))
	table.insert(list, p("CO2Hanger", "Block", "SteelDark", GUNMETAL, { 0.035, 0.05, 0.04 }, { 0, cy + 0.06, cz - 0.02 }))
	return list
end

-- on the frame (stays put): the pressure gauge on the left side
local function handleAdds()
	local list = {}
	local gx, gy, gz = -0.095, 0.22, -0.16
	table.insert(list, p("GaugeBody", "Cylinder", "SteelDark", GUNMETAL, { 0.04, 0.12, 0.12 }, { gx + 0.012, gy, gz }))
	table.insert(list, p("GaugeBezel", "Cylinder", "Brass", BRASS, { 0.018, 0.13, 0.13 }, { gx - 0.012, gy, gz }))
	table.insert(list, p("GaugeFace", "Cylinder", "Bone", "c9c3b0", { 0.004, 0.1, 0.1 }, { gx - 0.022, gy, gz }))
	table.insert(list, p("GaugeNeedle", "Block", "SteelDark", "1a1a1a", { 0.003, 0.004, 0.045 }, { gx - 0.025, gy + 0.01, gz - 0.008 },
		{ 0.3826834, 0, 0, 0.9238795 }))
	table.insert(list, p("GaugeStem", "Cylinder", "Brass", BRASS, { 0.03, 0.03, 0.03 }, { gx + 0.04, gy - 0.05, gz }, Z90))
	return list
end

local function build()
	local groups = copy(BoxKit.Assets.Thumper)
	for _, g in groups do
		for _, part in g.parts or {} do
			local to = RECOLOUR[part.slot]
			if to then
				part.color = to
			end
		end
		if g.group == "Barrels" then
			for _, a in barrelAdds() do
				table.insert(g.parts, a)
			end
		elseif g.group == "Handle" then
			for _, a in handleAdds() do
				table.insert(g.parts, a)
			end
		elseif g.group == "Shell1" then
			-- the round: a sedative dart canister (pale green body, brass base)
			for _, part in g.parts do
				if part.slot == "Furniture" then
					part.color = "6f8f7a"
				end
			end
		end
	end
	return groups
end

return {
	Version = "lull1",
	Assets = { Lullaby = build() },
}
