--[[ Hit matrix: fires the REAL client weapon code at a zombie and checks every hit lands.

How to run (Studio, Play, a solo match running, your player an admin = always in Studio):
  execute_luau, datamodel Client, with this file's source. Edit the CONFIG block first.

What it does per case: teleports your character to a spot around the target, waits for replication, then sets
LocalPlayer attr DevShot / DevSlash (a CFrame). Combat/Gun + Combat/Knife pick that up in Studio and run their
normal trigger/slash (client raycast with the real params -> Fire/Knife remote -> server validation -> Damage).
It records: which part the server confirmed (HitConfirm = the hitmarker), the target's Humanoid.Health drop as
seen on this client, and for the boss the top bar Fill drop. A dead target is replaced by a fresh one.

Row: weapon | spot | aimed part -> confirmed part (zone hint) | damage | hitmarker | bar
  OK      = the target took damage and the hitmarker fired (and the bar dropped, boss)
  BLOCKED = the gun's own cast hit a wall/prop first (the target walked indoors; not a hitbox fault)
  OTHER   = the shot hit a different zombie in the way (not a hitbox fault)
  MISS    = the cast reached a zombie but nothing was confirmed: the bug this test exists for
]]

-- CONFIG ---------------------------------------------------------------------------------------------------
local TARGET = "Boss" -- "Boss" or a type name: Walker / Brute / Feral / Armoured / Bloater
local WEAPONS = { "Pistol", "Knife" }
local SPOTS = { "close", "far", "side", "behind", "under" } -- see SPOT below
local WAIT_FOR = nil -- e.g. "Slam" (boss Anim attr): fire only once he's in that move; "Rage": only when enraged
------------------------------------------------------------------------------------------------------------

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Admin = RS.Remotes.Admin

local AIM = { "Head", "WeakSpot", "UpperTorso", "LowerTorso", "LeftUpperArm", "RightLowerArm", "LeftUpperLeg", "RightLowerLeg" }
-- spot -> offset from the target root in its own frame (studs) and eye height
local SPOT = {
	close = Vector3.new(0, 0, -7),
	far = Vector3.new(0, 0, -45),
	side = Vector3.new(16, 0, 0),
	behind = Vector3.new(0, 0, 12),
	under = Vector3.new(0, 0, -4), -- right under his chin, aiming up at the head
}
local KNIFE_SPOT = Vector3.new(0, 0, -3.2)

local confirms = {}
local conn = RS.Remotes.HitConfirm.OnClientEvent:Connect(function(info)
	table.insert(confirms, info)
end)

local function isTarget(z)
	local h = z:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 then
		return false
	end
	if TARGET == "Boss" then
		return z:GetAttribute("Boss") ~= nil
	end
	return z.Name == TARGET and not z:GetAttribute("Boss")
end

local function find()
	for _, z in workspace.Zombies:GetChildren() do
		if isTarget(z) then
			return z
		end
	end
end

local function target()
	local z = find()
	if not z then
		Admin:FireServer("spawn", TARGET)
		for _ = 1, 40 do
			task.wait(0.25)
			z = find()
			if z then
				break
			end
		end
	end
	if not z then
		return nil
	end
	for _ = 1, 40 do -- boss intro roar = invulnerable
		if not z:GetAttribute("Invulnerable") then
			break
		end
		task.wait(0.25)
	end
	if WAIT_FOR then
		for _ = 1, 120 do
			if (WAIT_FOR == "Rage" and z:GetAttribute("Rage")) or z:GetAttribute("Anim") == WAIT_FOR then
				break
			end
			task.wait(0.05)
		end
	end
	return z
end

local function aimPart(z, name)
	if name == "WeakSpot" then
		for _, d in z:GetDescendants() do
			if d:IsA("BasePart") and d.Name:sub(1, 8) == "WeakSpot" then
				return d
			end
		end
		return nil
	end
	return z:FindFirstChild(name, true)
end

local function bar()
	local gui = player.PlayerGui:FindFirstChild("BossBar")
	local fill = gui and gui:FindFirstChild("Fill", true)
	return fill and fill.Size.X.Scale
end

local function standAt(z, offset: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local zr = z:FindFirstChild("HumanoidRootPart")
	if not root or not zr then
		return nil
	end
	local flat = CFrame.new(zr.Position) * CFrame.Angles(0, select(2, zr.CFrame:ToEulerAnglesYXZ()), 0)
	local at = flat:PointToWorldSpace(offset)
	-- stand on whatever floor is there
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, workspace.Zombies }
	-- the floor at the target's own level (starting high would land you on a roof above an indoor target)
	local floor = workspace:Raycast(Vector3.new(at.X, zr.Position.Y + 2, at.Z), Vector3.new(0, -20, 0), params)
	local y = floor and floor.Position.Y + 3 or zr.Position.Y
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(Vector3.new(at.X, y, at.Z), Vector3.new(zr.Position.X, y, zr.Position.Z))
	task.wait(0.3) -- let the server see where we are (shot origin is checked against the root)
	return root
end

local rows, tally = {}, { OK = 0, BLOCKED = 0, OTHER = 0, MISS = 0, SKIP = 0 }

-- what the gun's own cast sees right now (same params as Combat/Gun), so a wall in the way isn't a hitbox fault
local function sees(eye: Vector3, aimAt: Vector3, range: number)
	local ignore = game:GetService("CollectionService"):GetTagged("Barricade")
	table.insert(ignore, player.Character)
	table.insert(ignore, workspace.CurrentCamera)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.CollisionGroup = "Shot"
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(eye, (aimAt - eye).Unit * range, params)
end

local function one(weapon, spotName, partName)
	local z = target()
	if not z then
		table.insert(rows, "no target")
		tally.SKIP += 1
		return
	end
	local hum = z:FindFirstChildOfClass("Humanoid")
	local root = standAt(z, weapon == "Knife" and KNIFE_SPOT or SPOT[spotName])
	local part = aimPart(z, partName)
	if not root or not part then
		tally.SKIP += 1
		return
	end
	-- ammo: the client predicts Mag locally; keep it full so it never auto-reloads mid-test (the server drops
	-- shots while Reloading - that once looked like a hitbox miss)
	Admin:FireServer("ammo")
	player:SetAttribute("Mag", 8)
	for _ = 1, 30 do
		if not player:GetAttribute("Reloading") then
			break
		end
		task.wait(0.1)
	end
	task.wait(0.1)
	local eye = root.Position + Vector3.new(0, 1.5, 0)
	local aimAt = part.Position
	local seen = sees(eye, aimAt, weapon == "Knife" and 8 or 500)
	local hp0, bar0 = hum.Health, bar()
	table.clear(confirms)
	player:SetAttribute(weapon == "Knife" and "DevSlash" or "DevShot", CFrame.lookAt(eye, aimAt))
	task.wait(weapon == "Knife" and 0.6 or 0.45)
	local info = confirms[1]
	local dealt = hp0 - math.max(0, hum.Health)
	local bar1 = bar()
	local result
	if info and info.zombie == z and dealt > 0 then
		result = "OK"
	elseif info and info.zombie ~= z then
		result = "OTHER"
	elseif seen and not seen.Instance:IsDescendantOf(workspace.Zombies) then
		result = "BLOCKED" -- a wall/prop really is in the way
	else
		result = "MISS" -- the cast reached a zombie (or the knife had it in reach) and nothing landed: a real fault
	end
	tally[result] += 1
	table.insert(rows, string.format("%-6s %-6s %-13s -> %-16s dmg %5.0f  marker %-5s %s %s%s",
		weapon, weapon == "Knife" and "knife" or spotName, partName,
		info and info.part and info.part.Name or "-", dealt, info and info.kind or "no",
		TARGET == "Boss" and string.format("bar %.3f->%.3f", bar0 or -1, bar1 or -1) or "",
		result, result ~= "OK" and (" (saw " .. (seen and seen.Instance.Name or "nothing") .. ")") or ""))
end

for _, weapon in WEAPONS do
	local spots = weapon == "Knife" and { "knife" } or SPOTS
	for _, spotName in spots do
		local parts = AIM
		if spotName == "under" then
			parts = { "Head", "WeakSpot" }
		elseif weapon == "Knife" then
			parts = { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightLowerArm", "LeftUpperLeg", "RightLowerLeg", "Head" }
		end
		for _, partName in parts do
			one(weapon, spotName, partName)
		end
	end
end
conn:Disconnect()
return string.format("%s  OK %d  BLOCKED %d  OTHER %d  MISS %d  SKIP %d\n%s", TARGET .. (WAIT_FOR and (" @" .. WAIT_FOR) or ""),
	tally.OK, tally.BLOCKED, tally.OTHER, tally.MISS, tally.SKIP, table.concat(rows, "\n"))
