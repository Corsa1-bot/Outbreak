-- Dump every Blackwell prop part (full name, class, position, YXZ degrees, size) of a .rbxl to <file>.parts.tsv.
-- Used by tools/map/user_edits_diff.py.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local file = process.args[1]
local game = roblox.deserializePlace(fs.readFile(file))
local props = game:GetService("Workspace").Map.Level1.Structure.Blackwell.Props
local out = {}
for _, d in props:GetDescendants() do
  if d:IsA("BasePart") then
    local cf = d.CFrame
    local rx, ry, rz = cf:ToEulerAnglesYXZ()
    local p = cf.Position
    table.insert(out, string.format("%s\t%s\t%.3f\t%.3f\t%.3f\t%.2f\t%.2f\t%.2f\t%s", d:GetFullName(), d.ClassName, p.X, p.Y, p.Z, math.deg(rx), math.deg(ry), math.deg(rz), tostring(d.Size)))
  end
end
table.sort(out)
fs.writeFile(file .. ".parts.tsv", table.concat(out, "\n"))
print(file, #out)
