-- Touch controls (phone / tablet, no keyboard), the user-approved simple layout (2026-11-27, after a look at CoD Mobile's
-- simple mode, PUBG / Fortnite / Free Fire and Rivals): four buttons around Roblox's own jump button, the rest automatic.
--   FIRE   tap = a shot, hold = full auto (with the knife out: a slash)
--   AIM    tap = aim in / out
--   WEAPON tap = next weapon (gun 1 > gun 2 > knife), hold = reload (a dry mag reloads by itself, as on PC)
--   KNIFE  only while a zombie is within KNIFE_RANGE: a quick stab
--   CROUCH a small toggle, up and away from the fire thumb
--   gear   settings, beside the weapon card (top-right)
-- Automatic: sprint when the stick is pushed all the way forward (Movement.autoSprint); auto-fire while the crosshair
-- is on a zombie (setting TouchAutoFire, on by default). Movement + jump = Roblox's thumbstick and jump button;
-- looking = drag anywhere else. Sizes in real pixels (all >= 44), laid out around the jump button.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local Device = require(script.Parent.Device)
local Hud = require(script.Parent.Hud)
local Combat = script.Parent.Parent.Combat
local Loadout = require(Combat.Loadout)
local Aim = require(Combat.Aim)
local Movement = require(Combat.Movement)
local Settings = require(script.Parent.Parent.Settings)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Panel = require(script.Parent.Parent.Settings.Panel)

local player = Players.LocalPlayer
local KNIFE_RANGE = 7 -- studs from the player to a zombie's root
local HOLD_RELOAD = 0.45 -- s on WEAPON before it reloads instead of swapping
local AUTO_RANGE = 220 -- studs the auto-fire looks along the crosshair

local gui = new("ScreenGui", {
	Name = "Touch",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 7, -- over the HUD (6), under the menu (10)
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- below Roblox's top bar, inside the notch (only shown on touch)

local IDLE, PRESSED = 0.35, 0.1
local buttons = {}
-- a round button; onPress(input) when a finger lands, onRelease() when that finger lifts (even off the button)
local function button(id, label, onPress, onRelease)
	local b = new("TextButton", {
		Name = id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = IDLE,
		BorderSizePixel = 0,
		FontFace = Theme.Font,
		Text = label,
		TextColor3 = Theme.Text,
		TextScaled = true,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Color = Theme.Text, Transparency = 0.45, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		new("UIPadding", { PaddingLeft = UDim.new(0.18, 0), PaddingRight = UDim.new(0.18, 0), PaddingTop = UDim.new(0.3, 0), PaddingBottom = UDim.new(0.3, 0) }),
		new("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 22 }),
	})
	b.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		b.BackgroundTransparency = PRESSED
		onPress(input)
		local conn
		conn = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				conn:Disconnect()
				b.BackgroundTransparency = IDLE
				if onRelease then
					onRelease()
				end
			end
		end)
	end)
	buttons[id] = b
	return b
end

-- FIRE: the finger holds the trigger (auto-fire holds it too, see below)
local fingerFire = false
button("Fire", "FIRE", function()
	fingerFire = true
	Movement.firing = true
	Loadout.press()
end, function()
	fingerFire = false
	Movement.firing = false
	Loadout.release()
end)

button("Aim", "AIM", function()
	Aim.held = not Aim.held
end)

-- WEAPON: tap = swap, hold = reload (fires at the threshold while still held, so the reload starts at once)
local weaponDown, weaponReloaded = nil, false
local weapon = button("Weapon", "SWAP", function()
	weaponDown, weaponReloaded = os.clock(), false
end, function()
	if weaponDown and not weaponReloaded then
		Loadout.swap()
	end
	weaponDown = nil
end)
local fill = new("Frame", {
	Name = "Hold",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromScale(1, 0),
	BackgroundColor3 = Theme.Red,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ZIndex = 0,
	Parent = weapon,
}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
local hint = new("TextLabel", {
	Name = "Hint",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2),
	Size = UDim2.new(1.4, 0, 0, 14),
	BackgroundTransparency = 1,
	FontFace = Theme.Body,
	Text = "HOLD: RELOAD",
	TextColor3 = Theme.Text,
	TextTransparency = 0.35,
	TextStrokeTransparency = 0.6,
	TextScaled = true,
	Parent = weapon,
})

button("Knife", "KNIFE", function()
	Loadout.knife()
end)
button("Crouch", "CROUCH", Movement.toggleCrouch)
button("Settings", "⚙", function()
	Panel.open()
end)

-- Roblox's touch jump button (TouchGui): 70 px on a short side <= 500, else 120; its frame sits at
-- (1, -1.5 * size - 10, 1, -size - 20). The cluster goes left of and above it, in the safe area's pixels.
local function put(id, d, x, y)
	local b = buttons[id]
	b.Size = UDim2.fromOffset(d, d)
	b.Position = UDim2.fromOffset(x, y)
end
local function layout()
	local size = gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local J = math.min(size.X, size.Y) <= 500 and 70 or 120
	local jx, jy = size.X - J - 10, size.Y - J / 2 - 20 -- jump centre
	local F = math.clamp(J * 1.3, 88, 150)
	local gap = math.max(10, F * 0.12)
	-- FIRE left of jump, a little higher; AIM left of FIRE; WEAPON above jump
	local fx, fy = jx - J / 2 - F / 2 - gap, jy - F * 0.3
	put("Fire", F, fx, fy)
	local a = math.max(60, F * 0.7)
	local ax, ay = fx - F / 2 - a / 2 - gap, jy
	put("Aim", a, ax, ay)
	local w = math.max(60, F * 0.68)
	local wx, wy = jx, jy - J / 2 - w / 2 - gap - 6
	put("Weapon", w, wx, wy)
	-- KNIFE (contextual) above FIRE, where the thumb slides up to it
	local k = math.max(58, F * 0.66)
	put("Knife", k, fx, fy - F / 2 - k / 2 - gap)
	-- CROUCH small, above AIM: off the fire thumb's path
	local c = math.max(44, F * 0.5)
	put("Crouch", c, ax - a * 0.15, ay - a / 2 - c / 2 - gap * 3)
	-- gear beside the weapon card (top-right; the HUD shares this safe area)
	local card = Hud:FindFirstChild("Weapon")
	local g = 44
	if card then
		local p = card.AbsolutePosition - gui.AbsolutePosition
		put("Settings", g, p.X - g / 2 - 8, p.Y + g / 2 + 4)
	else
		put("Settings", g, size.X - 220, 34)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- the crosshair on a live zombie (auto-fire)
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local function onZombie()
	local cam = workspace.CurrentCamera
	params.FilterDescendantsInstances = { player.Character, cam }
	local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * AUTO_RANGE, params)
	local body = hit and Zombies.modelOf(hit.Instance)
	local hum = body and body:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

-- a zombie within knife reach of the player
local function zombieClose()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local folder = workspace:FindFirstChild("Zombies")
	if not (root and folder) then
		return false
	end
	for _, z in folder:GetChildren() do
		local r = z:FindFirstChild("HumanoidRootPart")
		local hum = z:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 and (r.Position - root.Position).Magnitude < KNIFE_RANGE then
			return true
		end
	end
	return false
end

local function playing()
	return Loadout.playing() and not player:GetAttribute("InMenu") and not player:GetAttribute("Choosing")
		and not player:GetAttribute("InSettings") and not player:GetAttribute("InAdmin")
end

local autoFiring = false
local nextScan, close = 0, false
RunService.RenderStepped:Connect(function()
	local touch = Device.touch()
	Movement.autoSprint = touch
	local on = touch and playing()
	if gui.Enabled ~= on then
		gui.Enabled = on
		if on then
			layout()
		else
			fingerFire, autoFiring, weaponDown = false, false, nil
			Movement.firing = false
			Loadout.release()
		end
	end
	if not on then
		return
	end
	local downed = player:GetAttribute("Downed") == true
	local name = player:GetAttribute("Weapon") or ""
	local knife = name == "Knife"

	-- the knife button only while a zombie is in reach (checked 10x a second)
	local now = os.clock()
	if now >= nextScan then
		nextScan = now + 0.1
		close = zombieClose()
	end
	buttons.Knife.Visible = close and not downed and not knife
	buttons.Crouch.Visible = not downed
	buttons.Aim.TextColor3 = Aim.held and Theme.Red or Theme.Text
	buttons.Crouch.TextColor3 = Movement.crouchOn() and Theme.Red or Theme.Text

	-- WEAPON: the held gun's name; the hold bar fills toward a reload
	weapon.Text = name ~= "" and name:upper() or "SWAP"
	hint.Visible = not knife
	if weaponDown and not weaponReloaded then
		local t = (now - weaponDown) / HOLD_RELOAD
		fill.Size = UDim2.fromScale(1, math.clamp(t, 0, 1))
		if t >= 1 then
			weaponReloaded = true
			Loadout.reload()
		end
	else
		fill.Size = UDim2.fromScale(1, 0)
	end

	-- auto-fire: hold the trigger while the crosshair is on a live zombie (guns only; the finger on FIRE wins)
	-- (guns only: melee swings + the knife stay on the finger; not while empty / reloading, or it dry-clicks)
	local cfg = Weapons[name]
	local gun = type(cfg) == "table" and cfg.Mag ~= nil and not knife
	local loaded = (player:GetAttribute("Mag") or 0) > 0 and not player:GetAttribute("Reloading")
	local want = Settings.get("TouchAutoFire") and gun and loaded and not fingerFire and onZombie()
	if want then
		Loadout.press() -- semi-autos re-fire at their own rate (the gun's cadence check), autos stay held
		autoFiring = true
		Movement.firing = true
	elseif autoFiring then
		autoFiring = false
		if not fingerFire then
			Movement.firing = false
			Loadout.release()
		end
	end
end)

return gui
