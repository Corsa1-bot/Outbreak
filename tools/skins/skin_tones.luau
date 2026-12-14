-- Skin tones (Studio EDIT, one execute_luau call): reads every skin's uploaded tile (EditableImage) and prints its
-- tones by luminance band: mean, dark (5-30 % darkest opaque pixels = Config/Skins Trim), mid, light, and the share of
-- cut-out (alpha) pixels. A new skin: run this after the upload and put its dark tone in as Trim = rgb(...).
local AS = game:GetService("AssetService")
local Cfg = require(game:GetService("ReplicatedStorage").Shared.Config.Skins)
local out, done = {}, {}
for _, s in Cfg.List do
	if done[s.Texture] then
		table.insert(out, s.Key .. " = " .. done[s.Texture])
		continue
	end
	local ok, img = pcall(function()
		return AS:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. s.Texture))
	end)
	if not ok then
		table.insert(out, s.Key .. " FAIL " .. tostring(img))
		continue
	end
	local sz = img.Size
	local buf = img:ReadPixelsBuffer(Vector2.zero, sz)
	img:Destroy()
	local px, holes, n = {}, 0, 0
	for i = 0, sz.X * sz.Y - 1, 53 do
		local r, g, b, a = buffer.readu8(buf, i * 4), buffer.readu8(buf, i * 4 + 1), buffer.readu8(buf, i * 4 + 2), buffer.readu8(buf, i * 4 + 3)
		n += 1
		if a < 128 then
			holes += 1
		else
			table.insert(px, { 0.299 * r + 0.587 * g + 0.114 * b, r, g, b })
		end
	end
	table.sort(px, function(a, b)
		return a[1] < b[1]
	end)
	local function band(lo, hi)
		local r, g, b, c = 0, 0, 0, 0
		for i = math.max(1, math.floor(#px * lo)), math.floor(#px * hi) do
			r += px[i][2]
			g += px[i][3]
			b += px[i][4]
			c += 1
		end
		return string.format("%d,%d,%d", r / c, g / c, b / c)
	end
	local line = string.format("holes %.0f%% mean %s DARK(Trim) %s mid %s light %s", holes / n * 100, band(0, 1), band(0.05, 0.3), band(0.25, 0.6), band(0.7, 0.95))
	done[s.Texture] = line
	table.insert(out, s.Key .. " " .. line)
	task.wait()
end
return table.concat(out, "\n")
