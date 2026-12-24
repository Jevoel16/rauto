local Coins = {}

Coins.MAX = 1_000_000_000

function Coins.add(balance: number, amount: number): number
	assert(amount >= 0 and amount % 1 == 0, "amount must be a whole number, 0 or more")
	return math.min(balance + amount, Coins.MAX)
end

return Coins
