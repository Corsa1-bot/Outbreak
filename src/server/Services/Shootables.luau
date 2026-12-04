-- Shootable map pieces: a Model tagged "Shootable" with attrs Health / MaxHealth / Armed (+ optional MaxHit = the most
-- of MaxHealth one hit may take). Bullets, melee and splash that land on any of its parts take health off while it is
-- Armed; at 0 the owner's onBroken handler runs once. First user: the bunker door (Services/Bunker).
local CollectionService = game:GetService("CollectionService")

local Shootables = {}
local handlers = {} -- [model] = fn(model, player?)

function Shootables.of(part: Instance?): Model?
	while part and part ~= workspace do
		if part:IsA("Model") and CollectionService:HasTag(part, "Shootable") then
			return part
		end
		part = part.Parent
	end
	return nil
end

function Shootables.onBroken(model: Model, fn)
	handlers[model] = fn
end

-- distance from a point to the nearest point of a part's box
function Shootables.reach(part: BasePart, from: Vector3): number
	local inside = part.CFrame:PointToObjectSpace(from)
	local half = part.Size / 2
	local nearest = Vector3.new(math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z))
	return (inside - nearest).Magnitude
end

-- takes amount off; true if the model was armed and still standing
function Shootables.damage(player: Player?, model: Model, amount: number): boolean
	local hp = model:GetAttribute("Health") or 0
	if not model:GetAttribute("Armed") or hp <= 0 or amount <= 0 then
		return false
	end
	local max = model:GetAttribute("MaxHealth") or hp
	amount = math.min(amount, max * (model:GetAttribute("MaxHit") or 1))
	hp = math.max(0, hp - amount)
	model:SetAttribute("Health", hp)
	if hp <= 0 then
		model:SetAttribute("Armed", false)
		local fn = handlers[model]
		if fn then
			task.spawn(fn, model, player)
		end
	end
	return true
end

-- a burst at pos: every armed shootable whose collider is within radius takes damage, falling to edge x at the rim
function Shootables.splash(player: Player?, pos: Vector3, radius: number, damage: number, edge: number?)
	for _, model in CollectionService:GetTagged("Shootable") do
		local part = model.PrimaryPart
		if part and model:GetAttribute("Armed") and model:IsDescendantOf(workspace) then
			local d = Shootables.reach(part, pos)
			if d <= radius then
				Shootables.damage(player, model, damage * (1 - (1 - (edge or 0.4)) * d / radius))
			end
		end
	end
end

return Shootables
