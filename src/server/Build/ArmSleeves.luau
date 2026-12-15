--!strict
-- Puts the first-person sleeve meshes (tools/arms, asset in assets/ids.md) in ReplicatedStorage.Models.ArmSleeves, where
-- client Combat/SleeveKit reads them. Run by hand in Edit, once per place: require(Build.ArmSleeves).apply(). Idempotent.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArmSleeves = {}
ArmSleeves.ASSET = 138272720541903

function ArmSleeves.apply(): string
	local models = ReplicatedStorage:FindFirstChild("Models")
	assert(models, "no ReplicatedStorage.Models")
	local from = AssetService:LoadAssetAsync(ArmSleeves.ASSET)
	local set = Instance.new("Folder")
	set.Name = "ArmSleeves"
	local out = {}
	for _, p in from:GetDescendants() do
		if p:IsA("MeshPart") and p.Name:match("^Sleeve") then
			local c = p:Clone()
			c.CFrame, c.Anchored, c.Material = CFrame.identity, true, Enum.Material.Fabric
			c.Parent = set
			table.insert(out, ("%s %.3f %.3f %.3f %s"):format(c.Name, c.Size.X, c.Size.Y, c.Size.Z, if c:FindFirstChildOfClass("SurfaceAppearance") then "pbr" else "plain"))
		end
	end
	from:Destroy()
	assert(#out == 3, "expected 3 sleeves, got " .. #out)
	local old = models:FindFirstChild("ArmSleeves")
	if old then
		old:Destroy()
	end
	set.Parent = models
	return table.concat(out, " | ")
end

return ArmSleeves
