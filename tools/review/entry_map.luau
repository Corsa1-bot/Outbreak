--!nocheck
-- Top-down walk map of a floor + every zombie entry, station and buyable (skill dawn-studio-test, "Zombie pathing").
-- Paste into execute_luau (Edit or Server). It returns text starting "-- ENTRYMAP"; save it and draw it:
--   python tools/studio/pull_return.py "-- ENTRYMAP" C:/.../scratchpad/entrymap.txt
--   python tools/review/entry_map.py C:/.../scratchpad/entrymap.txt maps/Blackwell/pathing_ground.png
-- Cells: '.' floor at the level, '#' blocked (something solid 0.6-5 over the floor), '^' floor 1.2-6 up (a step, a
-- stage, a stair), 'v' floor lower than the level, ' ' no floor. Markers: S spawn (Zone, Window/Kind), B buyable,
-- T station (gunsmith, box, perk, power, vault cell).
local FLOORS = {
	{ name = "ground", y = 0, x0 = -130, x1 = 190, z0 = -100, z1 = 140, step = 2 },
	{ name = "basement", y = -18, x0 = -44, x1 = 92, z0 = 40, z1 = 140, step = 2 },
}
local level = workspace.Map.Level1
local skip = { level:FindFirstChild("Spawns"), level:FindFirstChild("PlayerWalls"), level:FindFirstChild("Buyables"), workspace:FindFirstChild("Zombies") }
for _, p in game.Players:GetPlayers() do table.insert(skip, p.Character) end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances = skip
rp.RespectCanCollide = true
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
op.FilterDescendantsInstances = skip
op.RespectCanCollide = true
local probe = Instance.new("Part")
probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch = true, false, false, false
probe.Size = Vector3.new(0.8, 4.4, 0.8)

local out = { "-- ENTRYMAP" }
for _, F in FLOORS do
	table.insert(out, string.format("FLOOR %s y=%d x0=%d z0=%d step=%d", F.name, F.y, F.x0, F.z0, F.step))
	local n = 0
	for z = F.z0, F.z1, F.step do
		local row = table.create(math.floor((F.x1 - F.x0) / F.step) + 1, " ")
		local i = 0
		for x = F.x0, F.x1, F.step do
			i += 1
			local hit = workspace:Raycast(Vector3.new(x, F.y + 7, z), Vector3.new(0, -12, 0), rp)
			local c = " "
			if hit then
				local dy = hit.Position.Y - F.y
				if dy > 6 then
					c = " "
				elseif dy > 1.2 then
					c = "^"
				elseif dy < -1.2 then
					c = "v"
				else
					c = "."
				end
				if c ~= " " then
					probe.CFrame = CFrame.new(x, hit.Position.Y + 0.6 + 2.2, z)
					if #workspace:GetPartsInPart(probe, op) > 0 then
						c = "#"
					end
				end
			end
			row[i] = c
			n += 1
			if n % 2000 == 0 then
				task.wait()
			end
		end
		table.insert(out, table.concat(row))
	end
	table.insert(out, "END")
end
for _, s in level.Spawns:GetChildren() do
	table.insert(out, string.format("S %s %.1f %.1f %.1f zone=%s win=%s kind=%s via=%s", s.Name, s.Position.X, s.Position.Y, s.Position.Z,
		tostring(s:GetAttribute("Zone")), tostring(s:GetAttribute("Window")), tostring(s:GetAttribute("Entry") or (s:GetAttribute("Ground") and "ground") or "window"), tostring(s:GetAttribute("Via"))))
end
for _, b in level.Buyables:GetChildren() do
	if b:IsA("BasePart") then
		table.insert(out, string.format("B %s %.1f %.1f %.1f", b.Name, b.Position.X, b.Position.Y, b.Position.Z))
	end
end
local function station(name, pos)
	table.insert(out, string.format("T %s %.1f %.1f %.1f", name, pos.X, pos.Y, pos.Z))
end
for _, d in level:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "VaultCellSpot" or d.Name == "PowerSwitch" or d.Name == "PlayerSpawn") then
		station(d.Name, d.Position)
	elseif d:IsA("Model") and (string.match(d.Name, "^GunsmithBench") or string.match(d.Name, "^Perk") or string.match(d.Name, "^WallBuy")) then
		station(d.Name, d:GetPivot().Position)
	end
end
local ok, wb = pcall(require, game.ReplicatedStorage.Shared.Config:FindFirstChild("WallBuys" .. (level:GetAttribute("Map") or "")) or game.ReplicatedStorage.Shared.Config.WallBuys)
for _, w in ok and wb or {} do
	station("Wall_" .. w.Weapon, w.Pos)
end
local spots = workspace.Map:FindFirstChild("BoxSpots")
for _, b in spots and spots:GetChildren() or {} do
	station("Box_" .. b.Name, b:GetPivot().Position)
end
return table.concat(out, "\n")
