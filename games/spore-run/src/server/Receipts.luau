local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Products = require(ReplicatedStorage.Shared.Products)
local Profile = require(ReplicatedStorage.Shared.Profile)

local Saves = require(script.Parent.Saves)

export type RollPolicy = "allowed" | "restricted" | "unknown"
type Buyer = { profile: Profile.Profile, rollPolicy: RollPolicy, token: string }

local Receipts = {}

-- Some countries ban random items bought with real money.
function Receipts.rollPolicy(player: Player): RollPolicy
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok then
		return "unknown"
	end
	return if policy.ArePaidRandomItemsRestricted then "restricted" else "allowed"
end

function Receipts.nameOf(productId: number): string?
	for name, product in Products do
		if product.id ~= 0 and product.id == productId then
			return name
		end
	end
	return nil
end

-- Roblox never refunds a purchase that isn't granted, so only say "granted" once it is saved.
function Receipts.setUp(
	findBuyer: (userId: number) -> Buyer?,
	onGranted: (userId: number, product: string) -> (),
	progress: (userId: number) -> Profile.Profile
)
	MarketplaceService.ProcessReceipt = function(receipt)
		local product = Receipts.nameOf(receipt.ProductId)
		local buyer = findBuyer(receipt.PlayerId)
		if not product or not buyer then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local before = buyer.profile
		buyer.profile = Profile.grant(before, product, receipt.PurchaseId, buyer.rollPolicy ~= "restricted")
		if buyer.profile ~= before then
			onGranted(receipt.PlayerId, product)
		end
		if Saves.write(receipt.PlayerId, buyer.token, progress(receipt.PlayerId)) == "saved" then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Receipts
