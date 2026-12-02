-- The gun a player is holding, in their character's right hand, so teammates can see it (user 2026-12-02 co-op: "can't
-- see what players are holding gun wise ... it doesn't even feel like you're playing duo/quad"). Follows the Weapon
-- attribute; a copy of ReplicatedStorage.Models.Weapons[name], looks only (no collision, massless), welded to the hand
-- with its Grip in the palm and its barrel along the arm (client FX/Others raises the arms into a hold). The owner's own
-- client hides it (first person shows the viewmodel instead).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeldGun = {}

-- hand space: the barrel (-Z of the gun's Grip) runs down the hand (-Y), the gun's top (+Y) to the hand's front (-Z)
local HOLD = CFrame.fromMatrix(Vector3.new(0, -0.12, 0), Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)

local function clear(char)
	local old = char:FindFirstChild("HeldGun")
	if old then
		old:Destroy()
	end
end

local function build(player)
	local char = player.Character
	if not char then
		return
	end
	clear(char)
	local name = player:GetAttribute("Weapon")
	local hand = char:FindFirstChild("RightHand")
	local models = ReplicatedStorage:FindFirstChild("Models")
	local src = models and models:FindFirstChild("Weapons") and models.Weapons:FindFirstChild(name or "")
	if not (hand and src) then
		char:SetAttribute("Holding", nil)
		return
	end
	local m = src:Clone()
	m.Name = "HeldGun"
	local grip = m:FindFirstChild("Grip", true)
	local pivot = m:GetPivot()
	local gripLocal = grip and pivot:ToObjectSpace(grip.WorldCFrame) or CFrame.identity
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
	char:SetAttribute("Holding", name)
end

local function watch(player)
	player:GetAttributeChangedSignal("Weapon"):Connect(function()
		build(player)
	end)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("RightHand", 10)
		build(player)
	end)
	if player.Character then
		build(player)
	end
end

function HeldGun.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
end

return HeldGun
