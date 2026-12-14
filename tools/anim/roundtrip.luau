-- Review E26 (vault/review/anim.md): weapon round trips leave nothing behind on the right hand. Paste into the Client
-- execute_luau in Play with a gun out (Weapon = GUN) and the knife slot's pick in StartKnife (e.g. Karambit); set
-- Gloves on the server first to include the glove pieces. Prints, per trip, how many right-hand parts / Glove_ pieces
-- are off their gun-rest offset from the RightArm bone (> 0.005) and the worst ones. Expect off=0 everywhere.
local GUN, MELEE = "Pistol", "Knife"
local p = game.Players.LocalPlayer
local ra = workspace.CurrentCamera:FindFirstChild("Arms"):FindFirstChild("RightArm", true)
local bone = ra:FindFirstChild("Palm", true):FindFirstChildOfClass("Motor6D").Part0
local function snap()
	local s = {}
	for _, d in ra:GetDescendants() do
		if d:IsA("BasePart") then
			s[d] = { cf = bone.CFrame:ToObjectSpace(d.CFrame), size = d.Size }
		end
	end
	return s
end
local function diff(a, b)
	local n, g, list = 0, 0, {}
	for d, x in a do
		local y = b[d]
		local e = y and (x.cf.Position - y.cf.Position).Magnitude + (x.size - y.size).Magnitude or 1
		if e > 0.005 then
			n += 1
			g += if d.Name:match("^Glove_") then 1 else 0
			table.insert(list, { d.Name, e })
		end
	end
	table.sort(list, function(u, v)
		return u[2] > v[2]
	end)
	local t = {}
	for i = 1, math.min(5, #list) do
		table.insert(t, ("%s %.3f"):format(list[i][1], list[i][2]))
	end
	return ("off=%d (glove %d) %s"):format(n, g, table.concat(t, "; "))
end
local base, out = snap(), {}
for _, t in { 1.5, 0.1, 0.25, 0.4, 0.55 } do
	p:SetAttribute("Weapon", MELEE)
	task.wait(t)
	p:SetAttribute("Weapon", GUN)
	task.wait(0.6)
	table.insert(out, ("%s for %.2f s: %s"):format(MELEE, t, diff(base, snap())))
end
return table.concat(out, "\n")
