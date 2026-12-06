-- Gun attachments, shared by client and server: what fits a gun, what a player has fitted, and the gun's Config/Weapons
-- table with those attachments' stats applied (Gunsmith.cfg). Data: Config/Attachments.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local A = require(ReplicatedStorage.Shared.Config.Attachments)

local Gunsmith = {}

local RELOAD = { "Reload", "ReloadEmpty", "ShellTime", "ReloadStart", "ReloadEnd" }

function Gunsmith.attr(gun: string, slot: string): string
	return "Att_" .. gun .. "_" .. slot
end

function Gunsmith.fits(gun: string, id: string): boolean
	local list = A.Guns[gun]
	return list ~= nil and table.find(list, id) ~= nil
end

-- the items a gun takes in one slot, in picker order
function Gunsmith.options(gun: string, slot: string): { string }
	local out = {}
	for _, id in A.Order do
		if A.Items[id].Slot == slot and Gunsmith.fits(gun, id) then
			table.insert(out, id)
		end
	end
	return out
end

-- slot -> item id fitted on this gun (only real, fitting items)
function Gunsmith.fitted(player: Player, gun: string): { [string]: string }
	local out = {}
	for _, slot in A.Slots do
		local id = player:GetAttribute(Gunsmith.attr(gun, slot))
		if type(id) == "string" and A.Items[id] and A.Items[id].Slot == slot and Gunsmith.fits(gun, id) then
			out[slot] = id
		end
	end
	return out
end

function Gunsmith.owned(player: Player, gun: string, id: string): boolean
	local list = player:GetAttribute("AttOwn_" .. gun)
	return type(list) == "string" and table.find(string.split(list, ","), id) ~= nil
end

-- the gun's config with these items' stats multiplied in (a fresh table; the base is never touched)
function Gunsmith.apply(base, ids: { [string]: string })
	local cfg = table.clone(base)
	for _, id in ids do
		local item = A.Items[id]
		for field, k in item and item.Stats or {} do
			if field == "Reload" then
				for _, f in RELOAD do
					if cfg[f] then
						cfg[f] *= k
					end
				end
			elseif field == "Pattern" and cfg.Pattern then
				local p = table.clone(cfg.Pattern)
				for i, v in p do
					p[i] = v * k
				end
				cfg.Pattern = p
			elseif field == "Falloff" and cfg.Falloff then
				local f = cfg.Falloff
				cfg.Falloff = { f[1] * k, f[2] * k, f[3] }
				cfg.Range = cfg.Range and math.max(cfg.Range, f[2] * k)
			elseif field == "Mag" and cfg.Mag then
				cfg.Mag = math.floor(cfg.Mag * k + 0.5)
			elseif type(cfg[field]) == "number" then
				cfg[field] *= k
			end
		end
		if item and item.Zoom then
			cfg.SightZoom = item.Zoom
		end
	end
	return cfg
end

local cache = {} -- "gun|ids" -> cfg (a handful of combos per match)
function Gunsmith.cfg(player: Player?, gun: string)
	local base = Weapons[gun]
	if not player or type(base) ~= "table" or not A.Guns[gun] then
		return base
	end
	local ids = Gunsmith.fitted(player, gun)
	if next(ids) == nil then
		return base
	end
	local key = gun
	for _, slot in A.Slots do
		key ..= "|" .. (ids[slot] or "")
	end
	local hit = cache[key]
	if not hit then
		hit = Gunsmith.apply(base, ids)
		cache[key] = hit
	end
	return hit
end

-- one item's stat changes as signed percentages for the bars (UI): { { label, pct, good } }, biggest first
function Gunsmith.bars(id: string, gun: string?)
	local item = A.Items[id]
	local out = {}
	local base = gun and Weapons[gun]
	for _, bar in A.Bars do
		local field, label, dir = bar[1], bar[2], bar[3]
		local k = item.Stats[field]
		if field == "Climb" then
			k = k or item.Stats.Kick
		elseif field == "Zoom" then
			k = item.Zoom and item.Zoom / 1.25 -- vs iron sights (Combat/Aim IRON_ZOOM)
		end
		if k and k ~= 1 and not (field == "Pattern" and base and not base.Pattern) then
			local pct = math.floor((k - 1) * 100 + (k > 1 and 0.5 or -0.5))
			table.insert(out, { label, pct, pct * dir > 0 })
		end
	end
	return out
end

return Gunsmith
