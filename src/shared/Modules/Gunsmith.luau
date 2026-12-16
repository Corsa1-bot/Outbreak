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

-- the perk picked at a Vault Cell time (2 / 3) on this gun (attr Perk<n>_<gun>), nil when none
function Gunsmith.perk(player: Player, gun: string, n: number): string?
	local tier = Gunsmith.vault(player, gun)
	local id = tier >= n and player:GetAttribute(("Perk%d_%s"):format(n, gun)) or nil
	return type(id) == "string" and id or nil
end

-- base stats per use (Config/VaultCell Tier1, then Tier2 / Tier3 on top) + Metal's extra pierce + the stat perks
-- (Tungsten, HeavyMag), onto a copy of cfg
function Gunsmith.vaultApply(cfg, gun: string, element: string?, tier: number?, perk2: string?)
	cfg = table.clone(cfg)
	tier = tier or 1
	local t = Vault.Tier1
	if cfg.Melee or cfg.KnifeSlot then
		local base, mm = cfg.Damage, Vault.Melee
		for n = 1, tier do
			cfg.Damage *= cfg.KnifeSlot and t.Knife.Damage or (n == 1 and t.Melee or Vault["Tier" .. n]).Damage
		end
		if perk2 == "HeavyMag" then
			cfg.Damage *= mm.HeavyMag.Damage
			cfg.Burn = cfg.Burn and cfg.Burn * mm.HeavyMag.Burn
		end
		-- the one-shot floor (share of max health) grows too, or it would hide the boost
		cfg.OneShot = if cfg.KnifeSlot then t.Knife.OneShot[math.min(tier, 3)] else cfg.OneShot and cfg.OneShot * cfg.Damage / base
		cfg.Cleave = (element == "Metal" and 1 or 0) + (perk2 == "Tungsten" and 1 or 0)
		cfg.CleaveShare = perk2 == "Tungsten" and 1 or mm.Cleave.Share
		return cfg
	end
	scale(cfg, t.All)
	scale(cfg, t.Guns[gun] or t.Default)
	for n = 2, tier do
		scale(cfg, Vault["Tier" .. n])
	end
	local pierce = not (cfg.Projectile or cfg.Chain or cfg.Cone)
	if element == "Metal" and pierce then
		local m = Vault.Effects.Metal
		cfg.Penetration = (cfg.Penetration or 0) + m.Pierce
		cfg.PenDamage = math.max(cfg.PenDamage or 0, m.PenDamage)
	end
	local p = Vault.Perk2
	if perk2 == "Tungsten" and pierce then
		cfg.Penetration = (cfg.Penetration or 0) + p.Tungsten.Pierce
		cfg.PenDamage = math.max(cfg.PenDamage or 0, p.Tungsten.PenDamage)
	elseif perk2 == "HeavyMag" then
		scale(cfg, { Mag = p.HeavyMag.Mag, Reload = p.HeavyMag.Reload, Damage = p.HeavyMag.Damage })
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
	local perk2 = Gunsmith.perk(player, gun, 2)
	local key = gun
	for _, slot in A.Slots do
		key ..= "|" .. (ids[slot] or "")
	end
	if tier >= 1 then
		key ..= "|V" .. tier .. element .. (perk2 or "")
	end
	local hit = cache[key]
	if not hit then
		hit = Gunsmith.apply(base, ids)
		if tier >= 1 then
			hit = Gunsmith.vaultApply(hit, gun, element, tier, perk2)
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
