--!strict
-- Blackwell polish, run once after BlackwellSetup.Build (Edit mode, then save the place):
--   require(game.ServerScriptService.Server.Build.BlackwellPolish:Clone()).apply(workspace.Blackwell)
-- 1. Room shells + ground are render only: their mesh collision came out 0.7-2.4 off the floor (decomposition
--    plates), so players walk on invisible boxes measured from the build (BlackwellColliders, bw_colliders.py).
--    The boxes also take raycasts (bullets, line of sight) and the shells don't: a shell's rough collision shape
--    stretched across corridors and doorways and stopped bullets in mid-air (review 2026-12-09). Map 1 works the same.
-- 2. True colours: the exporter rounds part colours to a 28 grid (cream plaster came out pink), BlackwellColours
--    holds each part's real palette colour (bw_colours.py).
-- Idempotent: the Colliders folder is rebuilt every run.
-- run as a :Clone() (fresh require), so siblings are found from the Build folder, not script.Parent
local Build = script.Parent or game:GetService("ServerScriptService").Server.Build
-- clones too: a plain require returns the cached copy from an earlier run in the same Studio session (stale rows)
local Colliders = require((Build :: any).BlackwellColliders:Clone())
local Colours = require((Build :: any).BlackwellColours:Clone())

local M = {}

-- shells that keep their own precise collision: the sloped chute + stair halls, the stair hall's outer skin
local KEEP = { "^Shell_chA_", "^Shell_chB_", "^Shell_stA_", "^Shell_hallskin_" }

local function renderOnly(name: string): boolean
	if string.find(name, "^Ground") then return true end
	if not string.find(name, "^Shell_") then return false end
	for _, pat in KEEP do
		if string.find(name, pat) then return false end
	end
	return true
end

function M.apply(root: Instance): { colliders: number, recoloured: number, renderOnly: number }
	local col: { [string]: Color3 } = {}
	for name, hex in string.gmatch(Colours, "(%S+)=(%x%x%x%x%x%x)") do
		col[name] = Color3.fromHex(hex)
	end

	local recoloured, shells = 0, 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and not string.find(p.Name, "_Glow_") then
			local c = col[p.Name]
			if c then
				p.Color = c
				recoloured += 1
			end
			local model = p.Parent
			local owner = if model and model:IsA("Model") then model.Name else p.Name
			if renderOnly(owner) or renderOnly(p.Name) then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				shells += 1
			end
		end
	end

	local old = root:FindFirstChild("Colliders")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, r in Colliders do
		local b = Instance.new("Part")
		b.Name = r[1] :: any
		b.Anchored = true
		b.Size = Vector3.new(r[5] :: any, r[6] :: any, r[7] :: any)
		b.CFrame = CFrame.new(r[2] :: any, r[3] :: any, r[4] :: any)
		b.Transparency = 1
		b.CanQuery = true
		b.CanTouch = false
		b.CastShadow = false
		b.Material = Enum.Material.Concrete
		b.Parent = folder
	end
	folder.Parent = root
	return { colliders = #Colliders, recoloured = recoloured, renderOnly = shells }
end

return M
