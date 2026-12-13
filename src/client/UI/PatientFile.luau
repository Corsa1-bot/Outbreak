-- Map 2 Patient File note (server Services/Pickups via the Items remote: "file", n, fresh, have, total; lore
-- Config/PatientFiles). A typed sheet on a manila card in the middle of the screen; it never stops you moving. Closes
-- on E / Esc / Backspace, after Life s, or once you walk Away studs from where you read it. A fresh find adds
-- "FILE n/total FOUND" (all of them: "ALL FILES FOUND").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Files = require(ReplicatedStorage.Shared.Config.PatientFiles)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer

local LIFE, AWAY = 25, 10
local PAPER = Color3.fromRGB(228, 221, 200)
local MANILA = Color3.fromRGB(190, 162, 112)
local INK = Color3.fromRGB(38, 34, 28)
local STAMP = Color3.fromRGB(70, 96, 104) -- faded blue-grey ink (never red)
local TYPE = Font.new("rbxasset://fonts/families/SpecialElite.json")

local gui = new("ScreenGui", {
	Name = "PatientFile",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 12,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local holder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.47),
	Size = UDim2.fromOffset(760, 520),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(holder)
local card = new("Frame", { -- the manila folder behind the sheet
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(740, 500),
	Rotation = -2,
	BackgroundColor3 = MANILA,
	BorderSizePixel = 0,
	Parent = holder,
})
local sheet = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(680, 460),
	Rotation = 1,
	BackgroundColor3 = PAPER,
	BorderSizePixel = 0,
	Parent = holder,
}, { new("UIStroke", { Color = Color3.fromRGB(150, 140, 116), Thickness = 1 }) })
local stamp = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 20,
	TextColor3 = STAMP,
	TextTransparency = 0.15,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -28, 0, 22),
	Size = UDim2.fromOffset(330, 30),
	TextXAlignment = Enum.TextXAlignment.Right,
	Rotation = -4,
	Parent = sheet,
}, { new("UIStroke", { Color = STAMP, Thickness = 1.5, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
local title = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 30,
	TextColor3 = INK,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(36, 64),
	Size = UDim2.new(1, -72, 0, 40),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	Parent = sheet,
})
new("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.fromOffset(36, 110), Size = UDim2.new(1, -72, 0, 2), Parent = sheet })
local body = new("TextLabel", {
	FontFace = TYPE,
	TextSize = 23,
	LineHeight = 1.15,
	TextColor3 = INK,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(36, 126),
	Size = UDim2.new(1, -72, 1, -190),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	Parent = sheet,
})
local foot = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 20,
	TextColor3 = Color3.fromRGB(96, 88, 72),
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 36, 1, -52),
	Size = UDim2.new(1, -72, 0, 30),
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = sheet,
})
local found = new("TextLabel", { -- the find counter over the card
	FontFace = Theme.Font,
	TextSize = 28,
	TextColor3 = Theme.Khaki,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 0, -8),
	Size = UDim2.fromOffset(600, 36),
	Parent = holder,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.3 }) })

local PatientFile = {}
local openId, openAt, openPos = nil, 0, nil
local closedAt, closedId = 0, nil

local function close()
	if not gui.Enabled then
		return
	end
	closedAt, closedId = os.clock(), openId
	openId = nil
	gui.Enabled = false
end

function PatientFile.show(n: number, fresh: boolean, have: number, total: number)
	local f = Files[n]
	if not f or (closedId == n and os.clock() - closedAt < 1) then
		return -- (the E that closed it also re-triggers the prompt)
	end
	title.Text = f.Title
	stamp.Text = f.Stamp
	body.Text = f.Body
	foot.Text = ("PATIENT FILE %d   -   [E] CLOSE"):format(n)
	found.Text = if not fresh then ("FILES %d/%d"):format(have, total)
		elseif have >= total then ("ALL %d PATIENT FILES FOUND"):format(total)
		else ("PATIENT FILE FOUND  %d/%d"):format(have, total)
	found.TextColor3 = if fresh then Theme.Gold else Theme.Khaki
	openId, openAt = n, os.clock()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	openPos = root and root.Position
	holder.Position = UDim2.fromScale(0.5, 0.52)
	gui.Enabled = true
	TweenService:Create(holder, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.47) }):Play()
	Sfx.play(fresh and "PickupDing" or "MenuClick")
end

function PatientFile.start()
	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and os.clock() - openAt > 0.25 and (input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace) then
			close()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			if gui.Enabled then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if os.clock() - openAt > LIFE or player:GetAttribute("InMenu") or not root
					or (openPos and (root.Position - openPos).Magnitude > AWAY) then
					close()
				end
			end
		end
	end)
end

return PatientFile
