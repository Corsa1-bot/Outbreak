-- Gun attachments, shared by client and server: what fits a gun, what a player has fitted, and the gun's Config/Weapons
-- table with those attachments' stats applied (Gunsmith.cfg). Data: Config/Attachments.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local A = require(ReplicatedStorage.Shared.Config.Attachments)
local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)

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
-- one stat table (field -> multiplier) onto cfg, in place
local function scale(cfg, stats)
	for field, k in stats do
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
		elseif (field == "Mag" or field == "Pellets" or field == "Reserve") and cfg[field] then -- (whole rounds: Reserve 1.25 showed "262.5")
			cfg[field] = math.floor(cfg[field] * k + 0.5)
		elseif field == "Spread" and cfg.Spread then
			cfg.Spread *= k
			cfg.MaxSpread = cfg.MaxSpread and cfg.MaxSpread * k
		elseif type(cfg[field]) == "number" then
			cfg[field] *= k
		end
	end
end

function Gunsmith.apply(base, ids: { [string]: string })
	local cfg = table.clone(base)
	for _, id in ids do
		local item = A.Items[id]
		scale(cfg, item and item.Stats or {})
		if item and item.Zoom then
			cfg.SightZoom = item.Zoom
		end
	end
	return cfg
end

-- the Vault Cell on this gun (attrs Cell_<gun> = times done, Element_<gun>): tier, element (0, nil when never in)
function Gunsmith.vault(player: Player, gun: string): (number, string?)
	local tier = player:GetAttribute("Cell_" .. gun)
	local el = player:GetAttribute("Element_" .. gun)
	if type(tier) ~= "number" or tier < 1 or type(el) ~= "string" or not Vault.Elements[el] then
		return 0, nil
	end
	return tier, el
end

-- tier I base stats (Config/VaultCell Tier1) + Metal's extra pierce, onto a copy of cfg
function Gunsmith.vaultApply(cfg, gun: string, element: string?)
	cfg = table.clone(cfg)
	local t = Vault.Tier1
	if cfg.Melee then
		scale(cfg, t.Melee)
		return cfg
	end
	scale(cfg, t.All)
	scale(cfg, t.Guns[gun] or t.Default)
	if element == "Metal" and not (cfg.Projectile or cfg.Chain or cfg.Cone) then
		local m = Vault.Effects.Metal
		cfg.Penetration = (cfg.Penetration or 0) + m.Pierce
		cfg.PenDamage = math.max(cfg.PenDamage or 0, m.PenDamage)
	end
	return cfg
end

local cache = {} -- "gun|ids|V<tier><element>" -> cfg (a handful of combos per match)
function Gunsmith.cfg(player: Player?, gun: string)
	local base = Weapons[gun]
	if not player or type(base) ~= "table" then
		return base
	end
	local ids = if A.Guns[gun] then Gunsmith.fitted(player, gun) else {}
	local tier, element = Gunsmith.vault(player, gun)
	if next(ids) == nil and tier < 1 then
		return base
	end
	local key = gun
	for _, slot in A.Slots do
		key ..= "|" .. (ids[slot] or "")
	end
	if tier >= 1 then
		key ..= "|V" .. tier .. element
	end
	local hit = cache[key]
	if not hit then
		hit = Gunsmith.apply(base, ids)
		if tier >= 1 then
			hit = Gunsmith.vaultApply(hit, gun, element)
		end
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
