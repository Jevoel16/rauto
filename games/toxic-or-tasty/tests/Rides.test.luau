local Rides = require("../src/shared/Rides")

local total = 0
for index, tier in Rides.TIERS do
	total += tier.odds
	local before = Rides.TIERS[index - 1]
	if before then
		assert(tier.broomSpeed > before.broomSpeed and tier.broomHeight > before.broomHeight, "a better broom")
		assert(tier.boarSpeed > before.boarSpeed and tier.boarSniff > before.boarSniff, "a better boar")
	end
end
assert(total == 100, "the odds shown to players add up to 100%")

-- Every possible roll, so the real odds match the ones on screen exactly.
local seen = {}
for value = 1, 100 do
	local tier = Rides.roll(function()
		return value
	end)
	seen[tier] = (seen[tier] or 0) + 1
end
for index, tier in Rides.TIERS do
	assert((seen[index] or 0) == tier.odds, `{tier.name} has the odds it shows`)
end

-- The wheel always stops on the slice of the tier that was won.
local edge = 0
for index, tier in Rides.TIERS do
	if tier.odds > 0 then
		for _, value in { 1, 50, 100 } do
			local landing = Rides.landing(index, function()
				return value
			end)
			assert(landing * 100 > edge and landing * 100 < edge + tier.odds, `{tier.name} stops on its own slice`)
		end
	end
	edge += tier.odds
end
