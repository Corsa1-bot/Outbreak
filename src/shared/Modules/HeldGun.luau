-- The gun a character holds in its right hand, as other players see it (co-op). Built on EACH CLIENT from
-- ReplicatedStorage.Models.Weapons[char attr Holding] (client FX/Others), never on the server: a server copy is a
-- 100-380 part model + a weld per part replicated to every client on every weapon swap, queued in front of shots,
-- hits and new zombies on a slow link (co-op desync 2026-12-03). Looks only: no collision, massless, welded to the
-- hand with its Grip in the palm and its barrel along the arm (FX/Others raises the arms into a hold).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeldGun = {}

-- hand space: the barrel (-Z of the gun's Grip) runs down the hand (-Y), the gun's top (+Y) to the hand's front (-Z)
local HOLD = CFrame.fromMatrix(Vector3.new(0, -0.12, 0), Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)

function HeldGun.source(name: string?): Model?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local weapons = models and models:FindFirstChild("Weapons")
	local src = weapons and type(name) == "string" and weapons:FindFirstChild(name)
	return src and src:IsA("Model") and src or nil
end

-- a fresh "HeldGun" model of `name` welded into char's right hand, or nil (no hand / no such model)
function HeldGun.build(char: Model, name: string?): Model?
	local hand = char:FindFirstChild("RightHand")
	local src = HeldGun.source(name)
	if not (hand and hand:IsA("BasePart") and src) then
		return nil
	end
	local m = src:Clone()
	m.Name = "HeldGun"
	local grip = m:FindFirstChild("Grip", true)
	local pivot = m:GetPivot()
	local gripLocal = grip and grip:IsA("Attachment") and pivot:ToObjectSpace(grip.WorldCFrame) or CFrame.identity
	for _, d in m:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow, d.Massless = false, false, false, false, true
		end
	end
	m:PivotTo(hand.CFrame * HOLD * gripLocal:Inverse())
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hand, d
			w.Parent = d
		end
	end
	m.Parent = char
	return m
end

return HeldGun
