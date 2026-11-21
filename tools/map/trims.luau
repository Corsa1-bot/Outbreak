-- Edit-time: structure trims on Level1 (run once via Studio MCP execute_luau).
-- Wainscot + rail + skirting on every interior wall face (style picked by the zone floor it faces),
-- drop ceilings in the shop (with T-bar grid) and diner. Decor only: CanCollide off, nothing moved.

local structure = workspace.Map.Level1.Structure
local out = Instance.new("Model")
out.Name = "Trims"

local STYLES = {
	Zone1_Shop = { h = 2.8, panel = Color3.fromRGB(112, 128, 126), mat = Enum.Material.CeramicTiles, rail = Color3.fromRGB(200, 200, 192), skirt = Color3.fromRGB(60, 64, 66) },
	Zone4_Diner = { h = 3.2, panel = Color3.fromRGB(120, 48, 44), mat = Enum.Material.SmoothPlastic, rail = Color3.fromRGB(180, 182, 186), railMat = Enum.Material.Metal, skirt = Color3.fromRGB(40, 36, 36) },
	Zone2_Garage = { h = 3.0, panel = Color3.fromRGB(58, 60, 62), mat = Enum.Material.Concrete, rail = Color3.fromRGB(200, 160, 40), skirt = Color3.fromRGB(40, 40, 42) },
}

local function part(name, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = out
	return p
end

local floors = {}
for name in STYLES do
	local f = structure[name].Floor
	floors[name] = f
end
local function zoneAt(pos)
	for name, f in floors do
		local l = f.CFrame:PointToObjectSpace(pos)
		if math.abs(l.X) < f.Size.X / 2 - 0.3 and math.abs(l.Z) < f.Size.Z / 2 - 0.3 then return name end
	end
end

for name in STYLES do
	for _, w in structure[name]:GetChildren() do
		if w:IsA("BasePart") and w.Name:find("Wall") and w.Position.Y - w.Size.Y / 2 < 0.5 then
			local alongX = w.Size.X > w.Size.Z
			local len = alongX and w.Size.X or w.Size.Z
			local half = (alongX and w.Size.Z or w.Size.X) / 2
			for _, s in { 1, -1 } do
				local n = alongX and Vector3.new(0, 0, s) or Vector3.new(s, 0, 0)
				local zone = zoneAt(Vector3.new(w.Position.X, 1, w.Position.Z) + n * (half + 1))
				local st = zone and STYLES[zone]
				if st then
					local h = math.min(st.h, w.Size.Y)
					local function strip(nm, height, depth, y, color, mat)
						local size = alongX and Vector3.new(len, height, depth) or Vector3.new(depth, height, len)
						local pos = Vector3.new(w.Position.X, y, w.Position.Z) + n * (half + depth / 2)
						part(nm, size, CFrame.new(pos), color, mat)
					end
					strip("Wainscot", h, 0.08, h / 2, st.panel, st.mat)
					strip("Rail", 0.2, 0.18, h, st.rail, st.railMat)
					strip("Skirting", 0.35, 0.16, 0.175, st.skirt)
				end
			end
		end
	end
end

-- Drop ceilings
local shopRoof = structure.Zone1_Shop.Roof
local shopFloor = structure.Zone1_Shop.Floor
local y = shopRoof.Position.Y - shopRoof.Size.Y / 2 - 0.1
part("Ceiling", Vector3.new(shopFloor.Size.X, 0.1, shopFloor.Size.Z), CFrame.new(shopFloor.Position.X, y, shopFloor.Position.Z), Color3.fromRGB(150, 156, 152))
for x = -16, 16, 4 do
	part("TBar", Vector3.new(0.1, 0.06, shopFloor.Size.Z), CFrame.new(x, y - 0.07, shopFloor.Position.Z), Color3.fromRGB(104, 110, 108))
end
for z = shopFloor.Position.Z - 12, shopFloor.Position.Z + 12, 4 do
	part("TBar", Vector3.new(shopFloor.Size.X, 0.06, 0.1), CFrame.new(shopFloor.Position.X, y - 0.07, z), Color3.fromRGB(104, 110, 108))
end
local dinerRoof = structure.Zone4_Diner.Roof
local dinerFloor = structure.Zone4_Diner.Floor
part("Ceiling", Vector3.new(dinerFloor.Size.X, 0.1, dinerFloor.Size.Z), CFrame.new(dinerFloor.Position.X, dinerRoof.Position.Y - dinerRoof.Size.Y / 2 - 0.1, dinerFloor.Position.Z), Color3.fromRGB(120, 104, 92))

local old = workspace.Map.Level1.Props.Dressing:FindFirstChild("Trims")
if old then old:Destroy() end
out.Parent = workspace.Map.Level1.Props.Dressing
return #out:GetChildren() .. " trim parts"
