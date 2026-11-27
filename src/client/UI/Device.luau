-- What the player is holding: touch-only (phone / tablet) or not, and whether the screen is phone-sized.
-- Device.changed(fn) fires when that flips (a tablet with a keyboard plugged in, Studio's device emulator).
local UserInputService = game:GetService("UserInputService")

local Device = {}

local listeners = {}

-- touch with no keyboard; the last input decides on hybrids (a touch laptop typing on its keyboard is a PC)
function Device.touch()
	if not UserInputService.TouchEnabled then
		return false
	end
	-- (Studio's device simulator reports touch AND a keyboard; a real phone has no keyboard)
	if not UserInputService.KeyboardEnabled or game:GetService("RunService"):IsStudio() then
		return true
	end
	return UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

-- a phone: touch and a short side under 600 px (landscape phones are ~360-430 tall; tablets 700+)
function Device.phone()
	local size = workspace.CurrentCamera.ViewportSize
	return Device.touch() and math.min(size.X, size.Y) < 600
end

local last
local function check()
	local now = Device.touch() and (Device.phone() and "phone" or "tablet") or "pc"
	if now ~= last then
		last = now
		for _, fn in listeners do
			task.spawn(fn)
		end
	end
end
UserInputService.LastInputTypeChanged:Connect(check)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(check)
check()

function Device.changed(fn)
	table.insert(listeners, fn)
end

return Device
