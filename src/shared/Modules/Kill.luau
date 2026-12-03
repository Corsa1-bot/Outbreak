-- Hit maths both sides share: the hit zone (server Zombie/Damage), a gun's head share, and how hard a killing blow
-- knocks the body (Shared/Modules/Ragdoll). The client uses them to call a kill on its own hit (World/Ragdolls) so the
-- body goes limp the frame you hit it; the server's numbers stay the truth.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)

local Kill = {}

local TORSO = { UpperTorso = true, LowerTorso = true, HumanoidRootPart = true }
local CORE = { Core = true, CoreSac = true } -- boss cores (the Behemoth's chest, the new bosses' glowing hearts)

-- hit part -> the body piece a killing / worn-out hit cuts off (its own Motor6D is the one that breaks): Zombie/Gore
Kill.PIECE = {
	Head = "Head",
	LeftUpperArm = "LeftUpperArm", LeftLowerArm = "LeftLowerArm", LeftHand = "LeftLowerArm",
	RightUpperArm = "RightUpperArm", RightLowerArm = "RightLowerArm", RightHand = "RightLowerArm",
	LeftUpperLeg = "LeftUpperLeg", LeftLowerLeg = "LeftLowerLeg", LeftFoot = "LeftLowerLeg",
	RightUpperLeg = "RightUpperLeg", RightLowerLeg = "RightLowerLeg", RightFoot = "RightLowerLeg",
}

function Kill.zone(part: BasePart, pos: Vector3): string
	-- user 2026-11-26: every boss's glowing core (the middle of the chest) is its weak point: x WeakMult on top of a headshot
	if part.Name:sub(1, 8) == "WeakSpot" or CORE[part.Name] then
		return "Weak"
	elseif part.Name == "Head" then
		return "Head"
	end
	-- kit-built bosses: the core is cosmetic (no query) inside the chest box, so test the hit point against it
	if part.Name == "UpperTorso" then
		for _, c in part:GetChildren() do
			if CORE[c.Name] and c:IsA("BasePart") then
				local p = c.CFrame:PointToObjectSpace(pos)
				local h = c.Size / 2 + Vector3.new(0.6, 0.6, 0.6)
				-- front half only, any depth (the ray stops on the chest box, in front of the core)
				if math.abs(p.X) < h.X and math.abs(p.Y) < h.Y and part.CFrame:PointToObjectSpace(pos).Z < 0 then
					return "Weak"
				end
			end
		end
	end
	local localPos = part.CFrame:PointToObjectSpace(pos)
	if part.Name == "UpperTorso" and localPos.Y > part.Size.Y / 2 - 0.5 and math.abs(localPos.X) < part.Size.X * 0.3 then
		return "Head" -- the top of the neck line, right under the jaw
	elseif part.Name == "UpperTorso" and localPos.Y > part.Size.Y * 0.3 then
		return "Neck"
	elseif TORSO[part.Name] then
		return "Torso"
	end
	return "Limb"
end

-- A gun's head share on top of HitMult.Head (Config/Weapons HeadMult, floored at Zombies.GunHeadMultMin).
function Kill.gunHead(cfg): number
	return math.max(type(cfg) == "table" and cfg.HeadMult or 1, Zombies.GunHeadMultMin)
end

-- How hard a killing blow throws the body (x Ragdoll.push's base shove), by weapon (user 2026-12-03: "shotgun / heavy
-- melee knock harder"): buckshot and heavy swings throw it, a pistol drops it, a chainsaw lets it slump.
function Kill.knock(cfg, big: boolean?): number
	if type(cfg) ~= "table" then
		return 1
	elseif cfg.Melee then
		if cfg.Hold then
			return 0.7
		end
		return if big then 2.2 elseif (cfg.Damage or 0) >= 1000 then 1.8 else 1.3
	elseif cfg.KnifeSlot then
		return if (cfg.Damage or 0) >= 250 then 1.4 else 0.9
	elseif cfg.Pellets then
		return 2.2
	end
	return math.clamp(0.8 + (cfg.Damage or 30) / 150, 0.9, 1.9)
end

return Kill
