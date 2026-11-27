-- Party invite card (top-right of the menu): ACCEPT joins by the invite's code, DECLINE or timeout hides it.
local TweenService = game:GetService("TweenService")

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local fit = require(UI.Scale)
local W = require(UI.Widgets)
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local Invite = {}

-- onAccept(code)
function Invite.build(gui, onAccept)
	local corner = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(600, 260),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	fit(corner)
	local card = W.panel({
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.05,
		Position = UDim2.fromOffset(640, 40),
		Size = UDim2.fromOffset(540, 170),
		Visible = false, -- hidden while parked off-screen (on a phone the menu draws past the safe area, so it peeked in)
		Parent = corner,
	})
	new("Frame", { Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = card })
	local avatar = W.avatar(0, { Position = UDim2.fromOffset(24, 22), Size = UDim2.fromOffset(64, 64), Parent = card })
	local who = W.text({ TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(104, 20), Size = UDim2.fromOffset(420, 36), Parent = card })
	local what = W.text({ TextSize = 20, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(104, 56), Size = UDim2.fromOffset(420, 26), Parent = card })
	local accept = W.button({ Text = "ACCEPT", Primary = true, Size = UDim2.fromOffset(200, 52), Position = UDim2.fromOffset(104, 100), Parent = card })
	local decline = W.button({ Text = "DECLINE", Size = UDim2.fromOffset(200, 52), Position = UDim2.fromOffset(318, 100), Parent = card })
	local timer = new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = card })

	local current
	local function hide(id)
		if current == id then
			current = nil
			local out = TweenService:Create(card, Theme.Fade, { Position = UDim2.fromOffset(640, 40) })
			out.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed and not current then
					card.Visible = false
				end
			end)
			out:Play()
		end
	end
	accept.Activated:Connect(function()
		if current then
			onAccept(current.code)
			hide(current)
		end
	end)
	decline.Activated:Connect(function()
		hide(current)
	end)

	function Invite.show(data)
		current = data
		who.Text = (data.from or "?"):upper() .. " INVITED YOU"
		what.Text = if data.mode == "Coop" then "CO-OP PARTY" else "PARTY"
		avatar.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(data.fromId or 0)
		card.Visible = true
		TweenService:Create(card, Theme.Fade, { Position = UDim2.fromOffset(36, 40) }):Play()
		timer.Size = UDim2.new(1, 0, 0, 3)
		TweenService:Create(timer, TweenInfo.new(Play.InviteTime, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 3) }):Play()
		task.delay(Play.InviteTime, hide, data)
	end
end

return Invite
