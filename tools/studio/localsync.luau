-- Rojo-less sync for a LOCAL place file (Map 3's Lab.rbxl, no Rojo connection): pull repo files into Studio Edit over
-- HTTP from your worktree. Start a server in the worktree root first:  python -m http.server 34990 --bind 127.0.0.1
-- (Studio blocks 127.0.0.1 but allows "localhost"). Paste this into ONE execute_luau (Edit) with FILES set; it creates
-- missing ModuleScripts/folders and replaces Source (same mapping as default.project.json / tools/studio/push.py).
-- Only repo content goes in (CLAUDE.md: never write scripts in Studio).
local FILES = { "src/server/Build/LabLayout.luau" } -- edit: repo-relative paths
local PORT = 34990
local Http = game:GetService("HttpService")
local ROOTS = {
	["src/shared"] = game:GetService("ReplicatedStorage"):WaitForChild("Shared"),
	["src/server"] = game:GetService("ServerScriptService"):WaitForChild("Server"),
	["src/client"] = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client"),
}
local out = {}
for _, rel in FILES do
	local src = Http:GetAsync(("http://localhost:%d/%s"):format(PORT, rel), true):gsub("\r\n", "\n")
	local top, rest = rel:match("^(src/%a+)/(.+)$")
	local node = ROOTS[top]
	local parts = string.split(rest, "/")
	local file = table.remove(parts)
	local name, cls = file:gsub("%.luau$", ""), "ModuleScript"
	if name:match("%.server$") then
		name, cls = name:gsub("%.server$", ""), "Script"
	elseif name:match("%.client$") then
		name, cls = name:gsub("%.client$", ""), "LocalScript"
	end
	for _, p in parts do
		node = node:FindFirstChild(p) or (function()
			local f = Instance.new("Folder")
			f.Name = p
			f.Parent = node
			return f
		end)()
	end
	local s = node:FindFirstChild(name)
	if not s then
		s = Instance.new(cls)
		s.Name = name
		s.Parent = node
	end
	s.Source = src
	table.insert(out, rel .. " " .. #src)
end
return table.concat(out, "; ")
