-- Map 2 (Blackwell) objective radio, client side: remote "Radio" { key } from server Services/Radio -> the line in
-- Config/Radio -> UI/RoundIntro.radio (walkie panel, "Radio:" subtitle, music ducked, queued one at a time).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Radio)
local RoundIntro = require(script.Parent.Parent.UI.RoundIntro)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer

local Radio = {}

function Radio.start()
	Net.on("Radio", function(data)
		local line = type(data) == "table" and Config.Lines[data.key]
		if line and not player:GetAttribute("InMenu") then
			RoundIntro.radio(line, data.key)
		end
	end)
end

return Radio
