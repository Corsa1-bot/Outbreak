-- Map2 place, Edit (execute_luau): turn the uploaded packs into ServerStorage.BlackwellKit, then build the map.
-- Packs come from pack_upload.py: MeshParts named <File>__<Part>; each part's Position must equal its centre in the
-- original file (REF rows from out/upload/pack.json check that the importer kept positions; any shift is undone).
local IDS = { 111810293357157, 128058198603704 }   -- BlackwellPack0/1 (lead/bw-prop-fixes: props assembled, columns on girders, one collapsed grand stair as a sloped fan; 2026-12-12)
local REF = {
	{ "Altar__Altar_C0", Vector3.new(0, 2.7, 0) }, { "IronBench_s2__IronBench_s2_C2", Vector3.new(0, 2.566, 0.086) },
	{ "Shell_cellS0_brick_0__Shell_cellS0_brick_0_C0", Vector3.new(0, 0, 0) },
}
local SS = game:GetService("ServerStorage")
local kit = SS:FindFirstChild("BlackwellKit") or Instance.new("Folder")
kit.Name = "BlackwellKit"; kit.Parent = SS
local log, moved = {}, 0
for k, id in IDS do
	local asset = game:GetService("InsertService"):LoadAsset(id)
	local parts = {}
	for _, d in asset:GetDescendants() do            -- the importer wraps each object in a Model <File>__<Part> holding MeshPart <Part>
		if d:IsA("MeshPart") and d.Parent and string.find(d.Parent.Name, "__", 1, true) then parts[d.Parent.Name] = d end
	end
	local shift
	for _, r in REF do
		local p = parts[r[1]]
		if p then
			local s = r[2] - p.Position
			if shift and (s - shift).Magnitude > 0.05 then table.insert(log, "pack " .. k .. " shift differs at " .. r[1]) end
			shift = shift or s
		end
	end
	shift = shift or Vector3.zero
	local n = 0
	for name, p in parts do
		local file, part = string.match(name, "^(.-)__(.+)$")
		if file then
			local m = kit:FindFirstChild(file)
			if not m then m = Instance.new("Model"); m.Name = file; m.Parent = kit end
			p.Name = part; p.Anchored = true; p.Position += shift; p.Parent = m
			n += 1
			if n % 300 == 0 then task.wait() end
		end
	end
	moved += n
	table.insert(log, ("pack %d: %d parts, shift %s"):format(k, n, tostring(shift)))
	asset:Destroy()
end
for _, m in kit:GetChildren() do if m:IsA("Model") then m.WorldPivot = CFrame.new() end end
table.insert(log, "kit models " .. #kit:GetChildren() .. ", parts " .. moved)
return table.concat(log, "\n")
