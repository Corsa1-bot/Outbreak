-- The one MarketplaceService.ProcessReceipt (Roblox allows one per server): services register a handler per developer
-- product id. A handler fn(player, info) -> boolean (info = the receipt: PurchaseId, ProductId...) only APPLIES the purchase (no saving); PlayerData.receipt runs it once
-- per PurchaseId (kept in the saved record) and saves. PurchaseGranted is returned only after that save landed;
-- anything else (player gone, data not loaded, save failed) = NotProcessedYet and Roblox retries later, which never
-- grants twice (the PurchaseId is already in the record).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerData = require(script.Parent.PlayerData)

local Receipts = {}
Receipts.DEV_PRODUCT = -1 -- Studio DevMockSave test product (PlayerData DevReceipt: 500 Credits)

local handlers = {} -- product id -> fn(player, info) -> boolean

function Receipts.on(productId: number, fn)
	if productId and productId ~= 0 then
		handlers[productId] = fn
	end
end

function Receipts.process(info)
	local fn = handlers[info.ProductId]
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not fn or not player or not player:GetAttribute("Loaded") then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, granted = pcall(PlayerData.receipt, player, tostring(info.PurchaseId), function(p)
		return fn(p, info)
	end)
	if ok and granted then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if not ok then
		warn("[Receipts] product", info.ProductId, granted)
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Receipts.start()
	MarketplaceService.ProcessReceipt = Receipts.process
	if RunService:IsStudio() and workspace:GetAttribute("DevMockSave") == true then
		Receipts.on(Receipts.DEV_PRODUCT, function(player)
			player:SetAttribute("Credits", (player:GetAttribute("Credits") or 0) + 500)
			return true
		end)
	end
end

return Receipts
