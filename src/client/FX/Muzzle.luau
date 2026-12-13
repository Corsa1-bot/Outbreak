-- Textured muzzle flash for the box guns (layers: star flare, flame burst, fast sparks, flipbook smoke), tinted and sized by
-- style. Replaces the Neon block flash on the guns listed in STYLE.
local Fx = require(script.Parent.Fx)

local Muzzle = {}

local FIRE, WHITE = Color3.fromRGB(255, 176, 92), Color3.fromRGB(255, 238, 208)
local STYLE = {
	Rattler = { k = 0.6 },
	Brigand = { k = 0.8 },
	Warden = { k = 1.1, smoke = 5 },
	Mauler = { k = 1.25, sparks = 9, smoke = 5 },
	Hammer = { k = 1.1, sparks = 5 },
	Longbow = { k = 1.5, sparks = 8, smoke = 8 },
	Thumper = { k = 0.9, sparks = 4, smoke = 10 },
	-- THE LULLABY: a pneumatic pop, no fire: a small pale-green flash and a big puff of gas
	Lullaby = { k = 0.55, hot = Color3.fromRGB(120, 190, 140), pale = Color3.fromRGB(215, 240, 220), sparks = 0, smoke = 12 },
	Nova = { k = 1, hot = Color3.fromRGB(150, 84, 255), pale = Color3.fromRGB(236, 214, 255), crackle = true, smoke = 1 },
	ArcCoil = { k = 1.4, hot = Color3.fromRGB(60, 176, 255), pale = Color3.fromRGB(222, 244, 255), crackle = true, smoke = 1 },
}
Muzzle.STYLE = STYLE

local function seq(a, b, k)
	return NumberSequence.new(a * k, b * k)
end

-- emitters on the gun's muzzle attachment (gun.flashFx = { {emitter, count}, ... })
function Muzzle.setup(gun)
	local s = STYLE[gun.name]
	if not s or not gun.muzzle then
		return
	end
	local k, hot, pale = s.k, s.hot or FIRE, s.pale or WHITE
	local list = {}
	local function add(count, props)
		local e = Fx.emitter(props)
		e.LockedToPart = props.LockedToPart ~= false
		e.Parent = gun.muzzle
		table.insert(list, { e, count })
	end
	add(1, { Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(pale),
		Size = seq(1.1, 0.5, k), Transparency = NumberSequence.new(0.15, 1), Lifetime = NumberRange.new(0.04, 0.06), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360) })
	add(2, { Texture = "rbxassetid://89551661338530", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(pale, hot), Size = seq(0.45, 0.75, k), Transparency = NumberSequence.new(0.1, 0.9),
		Lifetime = NumberRange.new(0.035, 0.055), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360) })
	add(s.sparks or 4, { Texture = "rbxassetid://16171607099", LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(pale, hot),
		Size = seq(0.05, 0, k), Squash = NumberSequence.new(1.8), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.06, 0.16), Speed = NumberRange.new(10, 24), SpreadAngle = Vector2.new(22, 22), Drag = 4, LockedToPart = false })
	add(s.smoke or 2, { Texture = "rbxassetid://13013256540", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		LightInfluence = 0.8, Color = ColorSequence.new(s.crackle and pale:Lerp(Color3.fromRGB(90, 90, 96), 0.7) or Color3.fromRGB(170, 166, 158)),
		Size = seq(0.18, 0.85, k), Transparency = NumberSequence.new(0.62, 1), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(1.5, 4), SpreadAngle = Vector2.new(18, 18),
		Drag = 4, Acceleration = Vector3.new(0, 1.4, 0), Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Front, LockedToPart = false })
	if s.crackle then
		add(2, { Texture = "rbxassetid://15742179465", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(pale, hot), Size = seq(0.5, 0.9, k), Transparency = NumberSequence.new(0, 0.4),
			Lifetime = NumberRange.new(0.12, 0.22), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360) })
	end
	gun.flashFx, gun.flashColor = list, hot
end

function Muzzle.shot(gun)
	for _, item in gun.flashFx or {} do
		item[1]:Emit(item[2])
	end
end

-- a charging gun crackles at the muzzle, faster toward the shot
function Muzzle.charge(gun, time)
	local list = gun.flashFx
	if not list then
		return
	end
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < time do
			list[#list][1]:Emit(1)
			task.wait(0.04)
		end
	end)
end

return Muzzle
