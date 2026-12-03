-- The gun a player is holding, in their character's right hand, so teammates can see it (user 2026-12-02 co-op: "can't
-- see what players are holding gun wise ... it doesn't even feel like you're playing duo/quad"). Follows the Weapon
-- attribute; a copy of ReplicatedStorage.Models.Weapons[name], looks only (no collision, massless), welded to the hand
-- with its Grip in the palm and its barrel along the arm (client FX/Others raises the arms into a hold). The owner's own
-- client hides it (first person shows the viewmodel instead).
-- Also the teammate pose state (2026-12-03): the owner's client sends (flags, pitch) on remote Pose when they change
-- (sprint / crouch / slide / aim flags from FX/Others, look pitch in 3 deg steps, <= 10/s); stored as char attrs Pose +
-- Pitch so every other client can pose them (FX/Others).
-- Skins (2026-12-03): the model carries attr Weapon (its real name) and the owner's player attrs Skin_<name> say the
-- skin; every other client puts it on (FX/Others). The knife slot holds the player's own knife (StartKnife: the
-- Karambit / Hawk), not always the plain Knife.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)

local HeldGun = {}

-- hand space: the barrel (-Z of the gun's Grip) runs down the hand (-Y), the gun's top (+Y) to the hand's front (-Z)
local HOLD = CFrame.fromMatrix(Vector3.new(0, -0.12, 0), Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis)

local function clear(char)
	local old = char:FindFirstChild("HeldGun")
	if old then
		old:Destroy()
	end
end

-- the gun `name` into a character's right hand (also used by the Studio Dev teammates in workspace.DevMates)
function HeldGun.attach(char, name)
	clear(char)
	local hand = char:FindFirstChild("RightHand")
	local models = ReplicatedStorage:FindFirstChild("Models")
	local src = models and models:FindFirstChild("Weapons") and models.Weapons:FindFirstChild(name or "")
	if not (hand and src) then
		char:SetAttribute("Holding", nil)
		return
	end
	local m = src:Clone()
	m.Name = "HeldGun"
	m:SetAttribute("Weapon", name)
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

local function build(player)
	local char = player.Character
	if char then
		local name = player:GetAttribute("Weapon")
		HeldGun.attach(char, if name == "Knife" then KnifeSlot.key(player) else name)
	end
end

local poseAt = {} -- player -> os.clock() of the last accepted Pose
local function onPose(player, flags, pitch)
	if type(flags) ~= "number" or type(pitch) ~= "number" or flags ~= flags or pitch ~= pitch then
		return
	end
	local now = os.clock()
	if now - (poseAt[player] or 0) < 0.05 then
		return
	end
	poseAt[player] = now
	local char = player.Character
	if not char then
		return
	end
	char:SetAttribute("Pose", bit32.band(math.floor(flags), 15))
	char:SetAttribute("Pitch", math.clamp(math.floor(pitch + 0.5), -80, 80))
end

local function watch(player)
	player:GetAttributeChangedSignal("Weapon"):Connect(function()
		build(player)
	end)
	player:GetAttributeChangedSignal("StartKnife"):Connect(function()
		if player:GetAttribute("Weapon") == "Knife" then
			build(player)
		end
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
	Players.PlayerRemoving:Connect(function(p)
		poseAt[p] = nil
	end)
	require(ReplicatedStorage.Shared.Remotes).get("Pose").OnServerEvent:Connect(onPose)
end

return HeldGun
