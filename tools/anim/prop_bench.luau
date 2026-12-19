-- Held-prop bench (lune, no Studio): every prop part of a Map 3 boss vs his own body parts + the floor over every clip
-- he plays, from the kit geometry (Build/LabBossKit) on his rig (boss_rigs.luau) - the offline twin of the Play scan
-- (review E38). Points = 27 per prop part (+-0.45 of its size), "in" = deeper than 0.08 into a body part of a limb that
-- does not hold the prop; floor = lower than 0.1 under it.
-- lune run tools/anim/prop_bench.luau src/shared/Modules/BossPose.luau <Kind> [clip] [step]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local src = fs.readFile(process.args[1])
-- (clubOf only reads a real Instance: the bench hands it a table with the kit's markers)
src = src:gsub('local part = typeof%(km%) == "Instance" and km.Part1', "local part = km.Part1", 1)
local BossPose = luau.load(src, { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3 }, { __index = _G }) })()
local kind, only, step = process.args[2], process.args[3], tonumber(process.args[4]) or 1 / 30
local dir = debug.info(1, "s"):match("^(.*[/\\])") or "tools/anim/"
local RIGS = luau.load(fs.readFile(dir .. "boss_rigs.luau"))()(CFrame)
local KIT = luau.load(fs.readFile(dir .. "../../src/server/Build/LabBossKit.luau"))()
local rig = RIGS[kind] or error("no rig " .. tostring(kind))
local lift = rig.hip + rig.rootY / 2
local floor = -lift
local function cf(t)
	return CFrame.new(t[1], t[2], t[3], t[4], t[5], t[6], t[7])
end
-- what each boss holds: prop parts (group + name pattern) and the limbs allowed to touch it
local PROPS = {
	-- (the baton is hidden from the release until the lunge has landed + 0.5: Orderly.Throw `back`)
	NightGuard = { { name = "Baton", group = "Baton", hold = { RightHand = 1, RightLowerArm = 1 }, hidden = { ThrowBaton = { 2.75, 9 }, Lunge = { 0, 1.55 } } },
		{ name = "Torch", group = "LeftHand", hold = { LeftHand = 1, LeftLowerArm = 1 } } },
	ContainmentChief = { { name = "Prod", group = "Prod", hold = { RightHand = 1, RightLowerArm = 1 } } },
	Director = { { name = "KeyClub", group = "KeyClub", hold = { RightHand = 1, RightLowerArm = 1, LeftHand = 1 } },
		{ name = "KeyRing", group = "KeyRing", hold = { LowerTorso = 1 } } },
}
local CLIPS = {
	NightGuard = { Move = 2, Smash = 2, Slam = 2.4, ThrowBaton = 4, Lunge = 1.9, Roar = 3, Hit = 0.6, Stun = 2 }, -- (no Sweep: Orderly brain)
	-- (their own ability clips since 2026-12-19, Zombie/Bosses/Chief + Director; Ground buries the cable tip on purpose)
	ContainmentChief = { Move = 2, Smash = 2, Sweep = 1.8, ChiefDeploy = 1.6, ChiefSpray = 3.1, ChiefVent = 1.9, ChiefRupture = 2.4,
		Roar = 3, Hit = 0.6, Stun = 2 },
	Director = { Move = 2, Smash = 2, Sweep = 1.8, Command = 1.4, Ground = 1.2, Rise = 0.8, Record = 1.3, Rip = 2.6, Roar = 3, Hit = 0.6 },
}
local asset = KIT.Assets[rig.model] or error("no kit " .. rig.model)
local groups = {}
for _, g in asset do
	groups[g.group] = g
end
local motors = {}
for n, r in rig do
	if type(r) == "table" then
		motors[n] = { Name = n, P0 = r[1], P1 = r[2], C0 = r[3], C1 = r[4] }
	end
end
local function rest(name)
	local g = groups[name]
	local c = cf(g.at)
	return c - Vector3.new(0, lift, 0)
end
for _, pr in PROPS[kind] or {} do
	if pr.group ~= "LeftHand" and groups[pr.group] then
		local p0 = rest(({ KeyClub = "RightHand", KeyRing = "LowerTorso", Baton = "RightHand", Prod = "RightHand" })[pr.group])
		local p1 = rest(pr.group)
		local frame = CFrame.new(p1.Position)
		local m = { Name = pr.group, P0 = ({ KeyClub = "RightHand", KeyRing = "LowerTorso", Baton = "RightHand", Prod = "RightHand" })[pr.group],
			P1 = pr.group, C0 = p0:ToObjectSpace(frame), C1 = p1:ToObjectSpace(frame) }
		if pr.group == "KeyClub" then
			local mk = {}
			for _, k in groups.KeyClub.markers or {} do
				mk[k.name] = { Position = Vector3.new(k.pos[1], k.pos[2], k.pos[3]), IsA = function()
					return true
				end }
			end
			m.Part1 = { FindFirstChild = function(_, n)
				return mk[n]
			end }
		end
		motors[pr.group] = m
	end
end
-- body boxes: every kit part of the 15 limbs, in its limb's space
local body = {}
for _, name in { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" } do
	for _, p in groups[name].parts do
		local half = Vector3.new(p.size[1], p.size[2], p.size[3]) / 2
		table.insert(body, { limb = name, cf = cf(p.cf), half = half, r = half.Magnitude, name = p.name })
	end
end
local function propParts(pr)
	local out = {}
	for _, p in groups[pr.group].parts do
		if pr.group ~= "LeftHand" or p.name:match("^Torch") then
			local size = Vector3.new(p.size[1], p.size[2], p.size[3])
			table.insert(out, { cf = cf(p.cf), size = size, r = size.Magnitude / 2, name = p.name })
		end
	end
	return out
end
local OFF = { -0.45, 0, 0.45 }
local total = 0
for anim, len in CLIPS[kind] do
	if not only or only == anim then
		for _, pr in PROPS[kind] do
			local parts = propParts(pr)
			local frames, hits, floors, wd, wi, wf, wfi = 0, 0, 0, 0, "", 0, ""
			for i = 0, math.floor(len / step) do
				local t = i * step
				local hid = pr.hidden and pr.hidden[anim]
				if hid and t >= hid[1] and t < hid[2] then
					continue
				end
				local ctx = { kind = kind, rage = 0, duck = 0, shake = 0, roof = 0, phase = t * 0.9 % 1, move = anim == "Move" and 1 or 0, run = 0 }
				local pose = BossPose.get(anim == "Move" and "Move" or anim, anim == "Move" and 0 or t, ctx)
				BossPose.solve(motors, pose, anim, t)
				local memo = {}
				local gf = BossPose.partFrame(motors, pose, pr.group, memo)
				local limbF = {}
				for _, b in body do
					limbF[b.limb] = limbF[b.limb] or BossPose.partFrame(motors, pose, b.limb, memo)
				end
				frames += 1
				local hitThis, floorThis = false, false
				local bw = {}
				for i, b in body do
					bw[i] = limbF[b.limb] and not pr.hold[b.limb] and limbF[b.limb] * b.cf or false
				end
				for _, pp in parts do
					local pcf = gf * pp.cf
					local near = {}
					for i, b in body do
						local w = bw[i]
						if w and (w.Position - pcf.Position).Magnitude < b.r + pp.r then
							table.insert(near, i)
						end
					end
					for _, sx in OFF do
						for _, sy in OFF do
							for _, sz in OFF do
								local pt = pcf * Vector3.new(sx * pp.size.X, sy * pp.size.Y, sz * pp.size.Z)
								if pt.Y < floor - 0.1 then
									floorThis = true
									if floor - pt.Y > wf then
										wf, wfi = floor - pt.Y, string.format("%s t=%.2f", pp.name, t)
									end
								end
								for _, i in near do
									local b = body[i]
									do
										local l = bw[i]:PointToObjectSpace(pt)
										local h = b.half
										local dep = math.min(h.X - math.abs(l.X), h.Y - math.abs(l.Y), h.Z - math.abs(l.Z))
										if dep > 0.08 then
											hitThis = true
											if dep > wd then
												wd, wi = dep, string.format("%s in %s/%s t=%.2f", pp.name, b.limb, b.name, t)
											end
										end
									end
								end
							end
						end
					end
				end
				hits += hitThis and 1 or 0
				floors += floorThis and 1 or 0
			end
			total += hits + floors
			print(string.format("%-8s %-10s body %3d/%d (worst %.2f %s)  floor %3d (worst %.2f %s)", pr.name, anim, hits, frames, wd, wi, floors, wf, wfi))
		end
	end
end
print("total bad frames " .. total)
