-- Local bullet/knife impact: dust + hole on the world, instant blood mist on zombies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local Surface = require(ReplicatedStorage.Shared.Modules.Surface)
local Fx = require(script.Parent.Fx)
local Blood = require(script.Parent.Blood)
local Sfx = require(script.Parent.Sfx)
local ElementFX = require(script.Parent.ElementFX)
local player = game:GetService("Players").LocalPlayer

local Impact = {}

local DUST = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(150, 146, 136)),
	Size = NumberSequence.new(0.15, 0.7),
	Transparency = NumberSequence.new(0.35, 1),
	Lifetime = NumberRange.new(0.3, 0.6),
	Speed = NumberRange.new(2, 6),
	SpreadAngle = Vector2.new(25, 25),
	Drag = 5,
	Acceleration = Vector3.new(0, -4, 0),
	Rotation = NumberRange.new(0, 360),
})
local SPARK = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 210, 150)),
	LightEmission = 1,
	Size = NumberSequence.new(0.08, 0),
	Lifetime = NumberRange.new(0.08, 0.18),
	Speed = NumberRange.new(10, 20),
	SpreadAngle = Vector2.new(40, 40),
})

-- the round landing, per gun (feel pass): world = the hit on walls / floor, body = a layer on top of the flesh hit
local SOUND = {
	Sovereign = { world = "HeavyImpact", body = "HeavyBodyHit" },
	Bulwark = { world = "HeavyImpact", body = "HeavyBodyHit" },
	Vandal = { world = "LightImpact" },
	Kestrel = { world = "LightImpact" },
}

-- gun = the firing gun's name (sound per gun), nil for knives / melee
function Impact.hit(result, melee, dir, gun)
	local sound = gun and SOUND[gun]
	local el = gun and ElementFX.of(player, gun) -- a Vault Cell element round: its own impact on top
	local body = Zombies.modelOf(result.Instance)
	if body then
		local pos, normal = Surface.body(body, result.Position, dir or -result.Normal)
		if el then
			ElementFX.impact(el, pos or result.Position, normal or result.Normal, true)
		end
		Blood.hit(pos or result.Position, normal or result.Normal, dir, (melee and 1.4 or 1) * (body:GetAttribute("Boss") and 2.2 or 1))
		if sound and sound.body then
			Sfx.play(sound.body, pos or result.Position)
		end
		return
	end
	if sound and sound.world then
		Sfx.play(sound.world, result.Position)
	end
	if el then
		ElementFX.impact(el, result.Position, result.Normal, false)
	end
	Fx.burst(DUST, result.Position, result.Normal, melee and 4 or 7)
	if not melee then
		Fx.burst(SPARK, result.Position, result.Normal, 3)
		if Surface.marks(result.Instance) then
			Fx.disc(result.Position, result.Normal, 0.14, Color3.fromRGB(20, 20, 20), 10, result.Instance)
		end
	end
end

return Impact
