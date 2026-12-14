-- Skin coverage scan (Studio EDIT, Server datamodel, one execute_luau call; no Play). dawn-weapon-skins "Check".
-- Applies skins to a clone of every gun (the first skin on the LIFTed first-person copy) in ReplicatedStorage.Models.Weapons (melees: Skin.MELEE, skipped) and counts:
--   pattern  parts with the skin's Textures         tint  recoloured (Accent / Trim tier)
--   hw       left as hardware (metal, cloth, near-black / dark-grey polymer)   skip  glass, neon, see-through, named
--   PAINT    left in a painted bare colour (olive lines, brass trim): the "lines that don't get the skin" defect, want 0
--   thin     textured parts thinner than 0.006 studs   float  textured parts touching no other part (a loose sheet)
--   metal    bare-metal parts that took the Trim tone (want 0; the lifted first-person copy hides Metal)
--   clip     (full-ADS guns) stock pieces the aimed camera's near plane cuts; Viewmodel hides them while aimed
-- To test an unmerged Skin.luau: put a ModuleScript "Skin" with its Source in workspace.__SkinBench first (delete after).
-- After a Rojo sync the command bar's require still returns the OLD module: copy Skin there too, with
-- `Source:gsub("require%(ReplicatedStorage%.Shared%.Config%.Skins%)", "require(workspace.__SkinBench.Cfg)")` + a Cfg clone.
local SKINS = { "ArcticDigital", "Circuit", "Chrome" } -- a matte, a glow (Neon panels) and a Finish skin
local LIFT = true -- also scan the first-person copy (Combat/ViewLight.lift: Metal -> SmoothPlastic, value x1.3 + attrs)
local ONLY = nil -- e.g. { Kestrel = true, Brigand = true }
-- Viewmodel FEEL: ADS eye distance behind the rear sight for the full-ADS guns (keep in step with Combat/Viewmodel)
local FULL = { SMG = 0.62, Shotgun = 0.62, Coachgun = 0.62, Ranger = 0.62, Patriot = 0.62, Speakeasy = 0.62, ArcCoil = 0.62,
	Hammer = 0.62, Brigand = 0.62, Mauler = 0.62, Rattler = 0.62, Thumper = 0.62, Lullaby = 0.62, Vandal = 0.55, Bulwark = 0.62 }

local RS = game:GetService("ReplicatedStorage")
local bench = workspace:FindFirstChild("__SkinBench")
local custom = bench and bench:FindFirstChild("Skin")
-- (or fetch it: Skin.luau served from the worktree, `python -m http.server 8765 --bind 127.0.0.1 --directory src/shared/Modules`)
local SERVE = nil -- e.g. "http://127.0.0.1:8765/Skin.luau"
if SERVE then
	if custom then
		custom:Destroy()
	end
	custom = Instance.new("ModuleScript")
	custom.Name = "Skin"
	custom.Source = game:GetService("HttpService"):GetAsync(SERVE)
	custom.Parent = workspace:FindFirstChild("__SkinBench") or workspace
end
local Skin = require(custom or RS.Shared.Modules.Skin)
if not bench then
	bench = Instance.new("Folder")
	bench.Name = "__SkinBench"
	bench.Parent = workspace
end

local METAL = { [Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true,
	[Enum.Material.Foil] = true, [Enum.Material.Fabric] = true, [Enum.Material.Leather] = true }
-- (the same split as Skin.hardware since 2026-12-14, so a scan of the older module counts the same parts as PAINT)
local KEEP_NAME = { "^Shell%d", "^ShellBody", "^ShellCrimp", "RingShell", "TopShell", "^Round%d", "Bullet", "Insulator", "Winding",
	"Wind%d+$", "Gauge", "Dial", "Needle", "^Face$", "SelectorMark", "Safety", "Stencil", "Warning", "Hazard", "Tick%d", "Vial",
	"Indicator", "^Lead", "^Sling" }
local function hardware(p, col, mat)
	if METAL[mat] or p:GetAttribute("BareMetal") then
		return true
	end
	for _, pat in KEEP_NAME do
		if p.Name:match(pat) then
			return true
		end
	end
	local _, s, v = col:ToHSV()
	return v / (p:GetAttribute("Lift") or 1) < 0.3 and s < 0.2
end
local function skipped(p)
	if p.Material == Enum.Material.Glass or p.Material == Enum.Material.Neon or p.Material == Enum.Material.ForceField
		or p.Transparency >= 0.5 or p:GetAttribute("NoSkin") then
		return true
	end
	for _, pat in { "Lens", "Reticle", "Sight", "Dot", "Flash", "Muzzle", "Jar", "Glow", "Laser" } do
		if p.Name:find(pat) then
			return true
		end
	end
	return false
end

-- the aimed eye (Rig's sight pick + Viewmodel's gun.ads), and the near plane test (same as Viewmodel.nearClipped)
local function topOf(p)
	return (p.CFrame * CFrame.new(0, p.Size.Y / 2, 0)).Position
end
local function pick(m, sets)
	for _, set in sets do
		local sum, n = Vector3.zero, 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and table.find(set, p.Name) then
				sum += topOf(p)
				n += 1
			end
		end
		if n > 0 then
			return sum / n
		end
	end
	return nil
end
local function clipped(p, eye)
	local half = p.Size / 2 + Vector3.one * 0.012
	for i = -5, 5 do
		for j = -3, 3 do
			local q = p.CFrame:PointToObjectSpace(eye * Vector3.new(i / 5 * 0.13, j / 3 * 0.07, -0.1))
			if math.abs(q.X) <= half.X and math.abs(q.Y) <= half.Y and math.abs(q.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

local out = { "SCAN " .. (custom and "bench Skin" or "game Skin") .. "  gun: pattern/tint/hw/skip/PAINT thin float | clip" }
local totals = { PAINT = 0, thin = 0, float = 0, clip = 0, metal = 0 }
for _, src in RS.Models.Weapons:GetChildren() do
	local name = src.Name
	if not src:IsA("Model") or Skin.MELEE[name] or name == "Knife" or (ONLY and not ONLY[name]) then
		continue
	end
	local line = name .. ":"
	local paintNames = {}
	for si, key in SKINS do
		local m = src:Clone()
		if LIFT and si == 1 then -- (the matte pass runs on the lifted viewmodel copy)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
					if p.Material == Enum.Material.Metal then
						p.Material = Enum.Material.SmoothPlastic
						p:SetAttribute("BareMetal", true)
					end
					local h, s, v = p.Color:ToHSV()
					p.Color = Color3.fromHSV(h, s, math.min(1, v * 1.3))
					p:SetAttribute("Lift", 1.3)
				end
			end
		end
		m.Parent = bench
		m:PivotTo(CFrame.new(0, 800 + si * 10, 0))
		local before = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				before[p] = { p.Color, p.Material, skipped(p) } -- (skip read before the apply: glow skins turn panels Neon)
				p.CanQuery = true
			end
		end
		Skin.apply(m, key, name)
		local c = { pattern = 0, tint = 0, hw = 0, skip = 0, PAINT = 0, thin = 0, float = 0, metal = 0 }
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Include
		op.FilterDescendantsInstances = { m }
		for p, b in before do
			local tex = p:FindFirstChildOfClass("Texture")
			local bare = b[2] == Enum.Material.Metal or p:GetAttribute("BareMetal")
			local trim = Skin.byKey[key].Trim
			if not b[3] and bare and trim and not tex and p.Color == trim then
				c.metal += 1
				paintNames["metal:" .. p.Name] = true
			end
			if b[3] then
				c.skip += 1
			elseif tex and tex.Texture ~= "" then
				c.pattern += 1
				local s = p.Size
				if math.min(s.X, s.Y, s.Z) < 0.006 then
					c.thin += 1
				end
				local touch = false
				for _, q in workspace:GetPartBoundsInBox(p.CFrame, p.Size + Vector3.one * 0.006, op) do
					if q ~= p then
						touch = true
						break
					end
				end
				if not touch then
					c.float += 1
					paintNames["float:" .. p.Name] = true
				end
			elseif p.Color ~= b[1] or p.Material ~= b[2] then
				c.tint += 1
			elseif hardware(p, b[1], b[2]) then
				c.hw += 1
			else
				c.PAINT += 1
				paintNames[p.Name] = true
			end
		end
		line ..= string.format(" %s %d/%d/%d/%d/%d %d %d m%d |", key:sub(1, 3), c.pattern, c.tint, c.hw, c.skip, c.PAINT, c.thin, c.float, c.metal)
		totals.PAINT += c.PAINT
		totals.thin += c.thin
		totals.float += c.float
		totals.metal += c.metal
		if si == 1 and FULL[name] then
			local rear = pick(m, { { "RearSightLeft", "RearSightRight" }, { "RearSightDrumTop", "RearSightOptic", "RearSightNotch" }, { "RearSight", "RearSightDrum" } })
			local front = pick(m, { { "FrontSightPost", "FrontSightBlade", "FrontSightBead", "FrontSightDot", "FrontSight" } })
			if rear and front then
				local eye = CFrame.lookAt(rear, front, (m:GetPivot().UpVector)) * CFrame.new(0, 0, FULL[name])
				local cl = {}
				for p in before do
					if p.Transparency < 1 and clipped(p, eye) then
						table.insert(cl, p.Name)
					end
				end
				totals.clip += #cl
				line ..= " clip " .. #cl .. (#cl > 0 and (" (" .. table.concat(cl, ",") .. ")") or "")
			end
		end
		m:Destroy()
		task.wait()
	end
	local pn = {}
	for k in paintNames do
		table.insert(pn, k)
	end
	table.sort(pn)
	if #pn > 0 then
		line ..= "\n    left: " .. table.concat(pn, ","):sub(1, 400)
	end
	table.insert(out, line)
end
table.insert(out, string.format("TOTAL PAINT %d metal %d thin %d float %d clip %d (clip = pieces the full-ADS eye cuts; Viewmodel hides them aimed)", totals.PAINT, totals.metal, totals.thin, totals.float, totals.clip))
return table.concat(out, "\n")
