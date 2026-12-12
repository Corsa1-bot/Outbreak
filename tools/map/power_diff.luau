-- Edit or Play check of the shared power box (Build/PowerBox, kit from tools/map/power_dump.luau) on the open map:
-- builds the kit unparented at the map box's frame, matches it part-by-part (by name) against the map's PowerBox +
-- PowerLever, checks the prompt spot (Buyables.PowerSwitch) and returns the worst errors. Max offset must stay <= 0.0006.
-- Changes nothing in the place (the copy is never parented, then destroyed). Needs Rojo-synced Build modules.
local Build = game.ServerScriptService.Server.Build
local PowerBox = require(Build.PowerBox:Clone())
local level = workspace.Map.Level1
local box = level.Structure:FindFirstChild("PowerBox", true)
local lever = level.Structure:FindFirstChild("PowerLever", true)
assert(box and lever, "no PowerBox / PowerLever under Level1.Structure")
local frame = PowerBox.frameOf(box)
local cbox, clever = PowerBox.place(frame, nil)

local function corners(p: BasePart): { Vector3 }
	local h, out = p.Size / 2, {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(out, p.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
			end
		end
	end
	return out
end
local out = {}
local maxCorner, maxSize, other, matched = 0, 0, 0, 0
for _, pair in { { box, cbox }, { lever, clever } } do
	local a, b = pair[1], pair[2]
	if #a:GetDescendants() ~= #b:GetDescendants() then
		table.insert(out, ("COUNT %s map %d kit %d"):format(a.Name, #a:GetDescendants(), #b:GetDescendants()))
	end
	local pv = (a.WorldPivot.Position - b.WorldPivot.Position).Magnitude
	maxCorner = math.max(maxCorner, pv)
	for _, p in a:GetChildren() do
		local q = b:FindFirstChild(p.Name)
		if not (p:IsA("MeshPart") and q) then
			table.insert(out, "MISSING " .. p.Name)
			continue
		end
		matched += 1
		local ca, cb = corners(p), corners(q)
		for i = 1, 8 do
			maxCorner = math.max(maxCorner, (ca[i] - cb[i]).Magnitude)
		end
		maxSize = math.max(maxSize, (p.Size - q.Size).Magnitude)
		for _, prop in { "MeshId", "Material", "CanCollide", "CanQuery", "CastShadow", "CanTouch", "Anchored", "CollisionFidelity", "RenderFidelity", "Transparency", "Reflectance" } do
			if p[prop] ~= q[prop] then
				other += 1
				table.insert(out, ("PROP %s.%s map %s kit %s"):format(p.Name, prop, tostring(p[prop]), tostring(q[prop])))
			end
		end
		if p.Color:ToHex() ~= q.Color:ToHex() then
			other += 1
			table.insert(out, ("COLOUR %s map %s kit %s"):format(p.Name, p.Color:ToHex(), q.Color:ToHex()))
		end
	end
end
local sw = level.Buyables:FindFirstChild("PowerSwitch")
local spotCf, spotSize, reach = PowerBox.spot(frame)
local spotErr = sw and (sw.Position - spotCf.Position).Magnitude or -1
local pr = sw and sw:FindFirstChildOfClass("ProximityPrompt")
cbox:Destroy()
clever:Destroy()
return ("power diff (%s): %d parts matched, maxCorner %.4f, maxSize %.4f, %d prop/colour diffs, KitRebuilt %s | spot off %.4f size %s reach %s (kit %s) Kind %s Label %q | %s"):format(
	level:GetAttribute("Map") or "LastStop", matched, maxCorner, maxSize, other, tostring(box:GetAttribute("KitRebuilt")),
	spotErr, tostring(sw and sw.Size), tostring(pr and pr.MaxActivationDistance), tostring(reach),
	tostring(pr and pr:GetAttribute("Kind")), tostring(pr and pr:GetAttribute("Label")),
	if #out > 0 then table.concat(out, "; ") else "no diffs"
) .. " | frame " .. tostring(frame.Position) .. " look " .. tostring(frame.LookVector)
