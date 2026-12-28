local Chests = require("./Chests")
local Signs = require("./Signs")

export type Type = "broom" | "boar"
export type Ride = {
	name: string,
	kind: Type,
	-- Its place in Chests.
	chest: number,
	-- Percent added to walking speed. Small, so no ride skips the path.
	boost: number,
	-- The rest only come from rarer chests, and work while riding.
	slots: number,
	-- Extra coins from the merchant, in percent.
	sale: number,
	-- How much weaker debuffs are, in percent.
	guard: number,
	body: { number },
	trim: { number },
	extras: { string },
	rarity: number,
}

local Rides = {}

-- The strip of chests, then the strip of rides.
Rides.SPIN_SECONDS = 4.6
Rides.OPEN_SECONDS = 4.4
-- How many spins one press can use.
Rides.BUNDLES = { 1, 5, 10 }
-- How much faster everything goes at double speed.
Rides.FAST = 2
-- How high a broom flies over the ground, in studs. Low enough for a keeper to reach.
Rides.HEIGHT = 8

-- Percent added by a Common ride from Wooden and a Mythic one from Mythic.
local SLOWEST, FASTEST = 6, 25
-- What the rarest ride of the rarest chest gets: two for each chest above the first, one for each rarity.
local BEST_POWER = (#Chests - 1) * 2 + 5

local all: { [string]: Ride } = {}
for index, chest in Chests do
	for _, look in chest.rides do
		-- One chest is worth two rarities: a Mythic ride from Silver is as fast as an Uncommon one from Crystal.
		local power = (index - 1) * 2 + look.rarity - 1
		all[look.name] = {
			name = look.name,
			kind = look.kind,
			chest = index,
			boost = math.round(SLOWEST + (FASTEST - SLOWEST) * power / BEST_POWER),
			slots = math.max(0, index - 2),
			sale = math.max(0, index - 3) * 10,
			guard = math.max(0, index - 4) * 5,
			body = look.body,
			trim = look.trim,
			extras = look.extras,
			rarity = look.rarity,
		}
	end
end

function Rides.find(name: any): Ride?
	return if type(name) == "string" then all[name] else nil
end

function Rides.rollChest(roll: Signs.Roll): number
	local left = roll(1_000_000)
	for index, chest in Chests do
		left -= chest.odds
		if left <= 0 then
			return index
		end
	end
	error("the chest odds don't add up to a million")
end

function Rides.rollRide(chest: number, roll: Signs.Roll): Ride
	local left = roll(100)
	for _, look in Chests[chest].rides do
		left -= look.odds
		if left <= 0 then
			return all[look.name]
		end
	end
	error("the odds in the chest don't add up to 100")
end

-- Where the wheel stops for a chest, from 0 to 1 around it. Slices are as wide as their odds.
function Rides.landing(chest: number, roll: Signs.Roll): number
	local start = 0
	for index = 1, chest - 1 do
		start += Chests[index].odds
	end
	-- Stays off the edges, so nobody has to guess which slice it is.
	return (start + Chests[chest].odds * (0.1 + 0.8 * roll(100) / 100)) / 1_000_000
end

-- Never rounded, because players must see the real odds: 0.000002, not 0.
local function percent(value: number): string
	local text = string.gsub(string.format("%.6f", value), "0+$", "")
	return `{(string.gsub(text, "%.$", ""))}%`
end

function Rides.chestChance(chest: number): string
	return percent(Chests[chest].odds / 10_000)
end

-- The chance of one ride from one spin: its chest first, then the ride inside.
function Rides.rideChance(chest: number, look: Chests.Look): string
	return percent(Chests[chest].odds * look.odds / 1_000_000)
end

-- The one to show off from a bundle: the rarest chest, then the rarest ride in it.
function Rides.best(rides: { Ride }): Ride
	local best = rides[1]
	for _, ride in rides do
		if ride.chest > best.chest or (ride.chest == best.chest and ride.rarity > best.rarity) then
			best = ride
		end
	end
	return best
end

-- Every ride there is.
function Rides.names(): { string }
	local names = {}
	for name in all do
		table.insert(names, name)
	end
	return names
end

function Rides.describe(ride: Ride): string
	local parts = { `+{ride.boost}% speed` }
	if ride.slots > 0 then
		table.insert(parts, `+{ride.slots} basket`)
	end
	if ride.sale > 0 then
		table.insert(parts, `+{ride.sale}% coins from the merchant`)
	end
	if ride.guard > 0 then
		table.insert(parts, `{ride.guard}% weaker debuffs`)
	end
	return table.concat(parts, ", ")
end

return Rides
