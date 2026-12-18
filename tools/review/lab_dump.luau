-- Map 3 (The Lab) preship dump, Edit mode, read-only: posts every visible BasePart under workspace.Map.Level1 (shape,
-- CFrame, Size, colour, material + variant, its mesh) and each unique mesh's triangles (EditableMesh) to
-- maps/Lab/lab_dump_recv.py (localhost:34993). Then maps/Lab/lab_scene.py builds maps/Lab/out/lab.blend for
-- maps/_gate/preship.py (config maps/Lab/preship.json). Returns "LAB_DUMP DONE parts n meshes m (failed k)".
local Http = game:GetService("HttpService")
local AssetService = game:GetService("AssetService")
local URL = "http://localhost:34993/" -- (Studio refuses a raw 127.0.0.1)
local level = workspace.Map.Level1
local SKIP = { Spawns = true, Lights = true, LabHooks = true, FX = true, PlayerSpawn = true, SafeSpawn = true }

local function post(name: string, data: any)
	Http:PostAsync(URL .. name, Http:JSONEncode(data), Enum.HttpContentType.ApplicationJson)
end
local function r3(v: number): number
	return math.round(v * 1000) / 1000
end

local parts, meshes, failed = {}, {}, 0
local chunk, nchunk = {}, 0
local function flush()
	if #chunk > 0 then
		nchunk += 1
		post(("parts_%03d.json"):format(nchunk), chunk)
		chunk = {}
	end
end
local function group(p: Instance): string
	return if p:IsDescendantOf(level.Structure:FindFirstChild("LabShell") or level) and p:FindFirstAncestor("LabShell") then "Static" else "Props"
end
local function owner(p: Instance): string -- the placed model it belongs to (a kit module / a polish group)
	local m = p:FindFirstAncestorWhichIsA("Model")
	return if m and m ~= level then m.Name else p.Name
end
local n = 0
for _, top in level:GetChildren() do
	if SKIP[top.Name] then
		continue
	end
	for _, p in top:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency >= 0.98 or p.Name == "Collider" then
			continue
		end
		local rec: any = {
			n = p.Name, o = owner(p), g = group(p), cf = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z },
			c = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
			m = p.Material.Name .. (if p.MaterialVariant ~= "" then "/" .. p.MaterialVariant else ""), t = r3(p.Transparency),
		}
		for i, v in rec.cf do
			rec.cf[i] = r3(v)
		end
		if p:IsA("MeshPart") then
			rec.mesh = p.MeshId
			if p.MeshId ~= "" and meshes[p.MeshId] == nil then
				meshes[p.MeshId] = false
			end
		elseif p:IsA("Part") then
			rec.shape = p.Shape.Name
		elseif p:IsA("WedgePart") then
			rec.shape = "Wedge"
		elseif p:IsA("CornerWedgePart") then
			rec.shape = "CornerWedge"
		else
			rec.shape = "Block"
		end
		table.insert(chunk, rec)
		n += 1
		if #chunk >= 2000 then
			flush()
			task.wait()
		end
	end
end
flush()
local nm = 0
for id in meshes do
	local ok, em = pcall(function()
		return AssetService:CreateEditableMeshAsync(Content.fromUri(id))
	end)
	if not ok or not em then
		failed += 1
		continue
	end
	local idx, v, f = {}, {}, {}
	for k, vid in em:GetVertices() do
		idx[vid] = k - 1
		local q = em:GetPosition(vid)
		table.insert(v, r3(q.X))
		table.insert(v, r3(q.Y))
		table.insert(v, r3(q.Z))
	end
	for _, fid in em:GetFaces() do
		local fv = em:GetFaceVertices(fid)
		if #fv == 3 then
			table.insert(f, idx[fv[1]])
			table.insert(f, idx[fv[2]])
			table.insert(f, idx[fv[3]])
		end
	end
	em:Destroy()
	nm += 1
	post(("mesh_%04d.json"):format(nm), { id = id, v = v, f = f })
	task.wait()
end
post("index.json", { parts = n, chunks = nchunk, meshes = nm, failed = failed })
return ("LAB_DUMP DONE parts %d meshes %d (failed %d)"):format(n, nm, failed)
