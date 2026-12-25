local Chests = require("../src/shared/Chests")
local Rarities = require("../src/shared/Rarities")
local Rides = require("../src/shared/Rides")

local function always(value: number)
	return function()
		return value
	end
end

local total, names = 0, {}
local best = {}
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
		local last = best[ride.kind] or { speed = 0, chest = 0, smell = 1, height = 30 }
		assert(ride.speed >= last.speed and ride.chest >= last.chest, `{ride.name} is at least as fast`)
		assert(ride.kind == "broom" or ride.smell > last.smell, `{ride.name} smells farther`)
		assert(ride.kind == "boar" or ride.height > last.height, `{ride.name} flies higher`)
		best[ride.kind] = ride
	end
	assert(inside == 100, `the odds inside {chest.name} add up to 100%`)
	assert(kinds.broom and kinds.boar, `{chest.name} has both kinds`)
end
assert(total == 1_000_000, "the chest odds add up to 100%")
assert(best.broom.guard == 45 and best.broom.sale == 40 and best.broom.slots == 5, "the rarest chest has every bonus")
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

assert(Rides.chestChance(1) == "60%" and Rides.chestChance(3) == "10.9%", "whole and short odds")
assert(Rides.chestChance(7) == "0.0001%", "the rarest chest")
assert(Rides.rideChance(7, Chests[7].rides[10]) == "0.000002%", "tiny odds are not rounded away")
assert(Rides.rideChance(1, Chests[1].rides[1]) == "24%", "chest and ride odds multiply")
