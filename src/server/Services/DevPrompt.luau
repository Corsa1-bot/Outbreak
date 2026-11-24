-- Studio test hook (like the client's DevShot): Workspace attr DevPrompt = "<name of the prompt's parent>" runs that
-- prompt's real server handler for the first player, exactly as if they pressed E there. Studio only; services
-- register their prompts with DevPrompt.register(prompt, handler). Optional attr DevPromptPlayer = player name.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DevPrompt = {}
local handlers = {} -- [prompt] = fn(player)

function DevPrompt.register(prompt: ProximityPrompt, fn)
	handlers[prompt] = fn
end

function DevPrompt.start()
	if not RunService:IsStudio() then
		return
	end
	workspace:GetAttributeChangedSignal("DevPrompt"):Connect(function()
		local name = workspace:GetAttribute("DevPrompt")
		if not name or name == "" then
			return
		end
		workspace:SetAttribute("DevPrompt", nil)
		local who = workspace:GetAttribute("DevPromptPlayer")
		local player = who and Players:FindFirstChild(who) or Players:GetPlayers()[1]
		for prompt, fn in handlers do
			if prompt.Parent and (prompt.Parent.Name == name or prompt.Parent.Parent and prompt.Parent.Parent.Name == name) and prompt:IsDescendantOf(workspace) then
				workspace:SetAttribute("DevPromptResult", "ran " .. prompt:GetFullName())
				fn(player)
				return
			end
		end
		workspace:SetAttribute("DevPromptResult", "no prompt for " .. name)
	end)
end

return DevPrompt
