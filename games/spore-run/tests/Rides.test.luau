local Chests = require("../src/shared/Chests")
local Rarities = require("../src/shared/Rarities")
local Rides = require("../src/shared/Rides")

local function always(value: number)
	return function()
		return value
	end
end

local total, names = 0, {}
local best, boosts = {}, {}
for index, chest in Chests do
	total += chest.odds
	local before = Chests[index - 1]
	if before then
		assert(chest.odds < before.odds, `{chest.name} is rarer than the one before`)
		assert(#chest.rides > #before.rides, `{chest.name} holds more rides`)
		assert(chest.coins > before.coins, `{chest.name} pays more for a repeat`)
	end
	local kinds, inside, rarity = {}, 0, 1
	for _, look in chest.rides do
		assert(not names[look.name], `{look.name} is used once`)
		names[look.name] = true
		kinds[look.kind] = true
		inside += look.odds
		assert(Rarities[look.rarity] and look.rarity >= rarity, `{look.name} is at least as rare`)
		rarity = look.rarity
		local ride = assert(Rides.find(look.name), "every ride can be found")
		local power = index * 2 + look.rarity
		assert(not boosts[power] or boosts[power] == ride.boost, `{ride.name} is as fast as its equals`)
		boosts[power] = ride.boost
		assert(ride.boost <= 25, `{ride.name} is no way to skip the path`)
		best[ride.kind] = ride
	end
	assert(inside == 100, `the odds inside {chest.name} add up to 100%`)
	assert(kinds.broom and kinds.boar, `{chest.name} has both kinds`)
end
local slower = 0
for power = 3, 20 do
	assert(boosts[power] > slower, "every step up is faster")
	slower = boosts[power]
end
assert(Rides.find("Frosty Snout").boost == Rides.find("Prism Sweeper").boost, "Silver Mythic equals Crystal Uncommon")
assert(total == 1_000_000, "the chest odds add up to 100%")
assert(best.broom.guard == 15 and best.broom.sale == 40 and best.broom.slots == 5, "the rarest chest has every bonus")
assert(Rides.find("Twig Sweeper").slots == 0, "the first chest has no bonus")
assert(Rides.find("Nothing") == nil and Rides.find(5) == nil, "unknown rides are not found")

-- Both edges of every range, so the real odds match the ones on screen exactly.
local edge = 0
for index, chest in Chests do
	assert(Rides.rollChest(always(edge + 1)) == index, `{chest.name} starts where it should`)
	assert(Rides.rollChest(always(edge + chest.odds)) == index, `{chest.name} ends where it should`)
	for _, value in { 1, 50, 100 } do
		local landing = Rides.landing(index, always(value)) * 1_000_000
		assert(landing > edge and landing < edge + chest.odds, `the wheel stops on {chest.name}`)
	end
	edge += chest.odds
	local seen = {}
	for value = 1, 100 do
		local name = Rides.rollRide(index, always(value)).name
		seen[name] = (seen[name] or 0) + 1
	end
	for _, look in chest.rides do
		assert(seen[look.name] == look.odds, `{look.name} has the odds it shows`)
	end
end

assert(Rides.chestChance(1) == "50%" and Rides.chestChance(4) == "7.2%", "whole and short odds")
assert(Rides.chestChance(6) == "0.19%" and Rides.chestChance(7) == "0.01%", "the rarest chest")
assert(Rides.rideChance(7, Chests[7].rides[10]) == "0.0002%", "tiny odds are not rounded away")
assert(Rides.rideChance(1, Chests[1].rides[1]) == "20%", "chest and ride odds multiply")

local first, last = Rides.find("Twig Sweeper"), Rides.find("The First Boar")
assert(Rides.best({ first, last, first }) == last, "a bundle shows off its rarest ride")
