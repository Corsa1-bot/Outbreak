-- Shared logic for the ENTER CODE + JOIN GROUP boxes (death screen + menu corner).
-- Redeem.code(box, button, status) and Redeem.group(button, label) wire built widgets.
local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Social = require(ReplicatedStorage.Shared.Config.Social)
local Theme = require(script.Parent.Theme)
local Net = require(script.Parent.Parent.Net)

local Redeem = {}
local waiting -- status label of the box that sent the last code

Net.on("CodeResult", function(info)
	if type(info) ~= "table" or not waiting then
		return
	end
	waiting.status.Text = tostring(info.text)
	waiting.status.TextColor3 = info.ok and Theme.Money or Theme.Red
	if info.ok then
		waiting.box.Text = ""
	end
end)

function Redeem.code(box, button, status)
	local function send()
		if box.Text:match("%S") then
			waiting = { box = box, status = status }
			status.Text = "CHECKING..."
			status.TextColor3 = Theme.Dim
			Net.fire("RedeemCode", box.Text)
		end
	end
	button.Activated:Connect(send)
	box.FocusLost:Connect(function(enter)
		if enter then
			send()
		end
	end)
end

function Redeem.group(button, label)
	if Social.GroupId == 0 then
		button:SetAttribute("Disabled", true)
		label.Text = "COMING SOON"
		return
	end
	button.Activated:Connect(function()
		local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, Social.GroupId)
		if ok and status == Enum.GroupMembershipStatus.AlreadyMember then
			label.Text = "JOINED"
		end
	end)
end

return Redeem
