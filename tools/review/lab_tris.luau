-- Map 3 The Lab: triangles + draw calls in view from the 7 main spots (Client execute_luau in Play, after joining).
-- Prints one row per spot: scene tris / draws, shadow tris / draws. Same spots before and after any perf change
-- (skill dawn-build fps.md). The camera is held Scriptable at each spot for 2 s, then handed back.
local Stats = game:GetService("Stats")
local RunService = game:GetService("RunService")
local cam = workspace.CurrentCamera
local SPOTS = {
	{ "Spawn->window", Vector3.new(0, -40, 140), Vector3.new(0, -44, 300) },
	{ "Wing floor", Vector3.new(-60, -60, 210), Vector3.new(20, -52, 268) },
	{ "Cafeteria", Vector3.new(158, -40, 296), Vector3.new(100, -42, 380) },
	{ "Server room", Vector3.new(120, -38, 440), Vector3.new(0, -40, 486) },
	{ "Core ring0", Vector3.new(-34, -40, 318), Vector3.new(0, -36, 354) },
	{ "Observatory", Vector3.new(0, 6, 430), Vector3.new(0, -20, 354) },
	{ "East hall", Vector3.new(-89, -40, 320), Vector3.new(-89, -40, 440) },
}
local prevType = cam.CameraType
local out = {}
local hold: CFrame? = nil
RunService:BindToRenderStep("LabTris", Enum.RenderPriority.Last.Value + 1, function()
	if hold then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = hold
	end
end)
for _, s in SPOTS do
	hold = CFrame.lookAt(s[2], s[3])
	task.wait(2)
	local st, sd, ht, hd = 0, 0, 0, 0
	for _ = 1, 5 do
		RunService.RenderStepped:Wait()
		st += Stats.SceneTriangleCount
		sd += Stats.SceneDrawcallCount
		ht += Stats.ShadowsTriangleCount
		hd += Stats.ShadowsDrawcallCount
	end
	table.insert(out, ("%-14s tris %7d draws %5d | shadow tris %7d draws %5d"):format(s[1], st / 5, sd / 5, ht / 5, hd / 5))
end
hold = nil
RunService:UnbindFromRenderStep("LabTris")
cam.CameraType = prevType
return table.concat(out, "\n")
