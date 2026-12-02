-- The one MarketplaceService.ProcessReceipt (Roblox allows one per server): services register a handler per developer
-- product id. A handler returns true once the purchase is granted; false/nil (player gone, data not loaded) = Roblox
-- tries again later.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Receipts = {}

local handlers = {} -- product id -> fn(player) -> boolean

function Receipts.on(productId: number, fn)
	if productId and productId ~= 0 then
		handlers[productId] = fn
	end
end

function Receipts.start()
	MarketplaceService.ProcessReceipt = function(info)
		local fn = handlers[info.ProductId]
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if not fn or not player or not player:GetAttribute("Loaded") then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, granted = pcall(fn, player)
		if ok and granted then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		if not ok then
			warn("[Receipts] product", info.ProductId, granted)
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Receipts
