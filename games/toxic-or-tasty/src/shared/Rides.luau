local Chests = require("./Chests")
local Signs = require("./Signs")

export type Type = "broom" | "boar"
export type Ride = {
	name: string,
	kind: Type,
	-- Its place in Chests. 0 for the plain ride that comes with level 10.
	chest: number,
	speed: number,
	-- How high a broom flies, in studs.
	height: number,
	-- Multiplies how far a boar's rider senses mushrooms.
	smell: number,
	-- The rest only come from rarer chests, and work while riding.
	slots: number,
	-- Extra coins from the merchant, in percent.
	sale: number,
	-- How much weaker poison is, in percent.
	guard: number,
	body: { number },
	trim: { number },
	extras: { string },
	rarity: number,
}

local Rides = {}

Rides.LEVEL = 10
Rides.KINDS = { "broom", "boar" } :: { Type }
Rides.ROLES = { broom = "witch", boar = "forager" }
-- The strip of chests, then the strip of rides.
Rides.SPIN_SECONDS = 4.6
Rides.OPEN_SECONDS = 4.4

local function plain(name: string, kind: Type, speed: number, body: { number }): Ride
	return {
		name = name,
		kind = kind,
		chest = 0,
		speed = speed,
		height = 30,
		smell = if kind == "boar" then 1.5 else 1,
		slots = 0,
		sale = 0,
		guard = 0,
		body = body,
		trim = { 150, 130, 104 },
		extras = {},
		rarity = 1,
	}
end

Rides.PLAIN = {
	broom = plain("Plain Broom", "broom", 32, { 120, 84, 56 }),
	boar = plain("Plain Boar", "boar", 38, { 112, 78, 62 }),
} :: { [string]: Ride }

local all: { [string]: Ride } = {}
for _, ride in Rides.PLAIN do
	all[ride.name] = ride
end
for index, chest in Chests do
	for place, look in chest.rides do
		-- From 0 for the first wooden ride to nearly 1 for the last mythic one.
		local power = (index - 1 + (place - 1) / #chest.rides) / #Chests
		local isBroom = look.kind == "broom"
		all[look.name] = {
			name = look.name,
			kind = look.kind,
			chest = index,
			speed = math.round((if isBroom then 34 else 40) + power * 27),
			height = math.round(34 + power * 68),
			smell = if isBroom then 1 else math.round((1.6 + power * 3.5) * 100) / 100,
			slots = math.max(0, index - 2),
			sale = math.max(0, index - 3) * 10,
			guard = math.max(0, index - 4) * 15,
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

function Rides.describe(ride: Ride): string
	local parts = { `speed {ride.speed}` }
	if ride.kind == "broom" then
		table.insert(parts, `flies {ride.height} studs high`)
	else
		table.insert(parts, `smells {ride.smell}x as far`)
	end
	if ride.slots > 0 then
		table.insert(parts, `+{ride.slots} basket`)
	end
	if ride.sale > 0 then
		table.insert(parts, `+{ride.sale}% coins from the merchant`)
	end
	if ride.guard > 0 then
		table.insert(parts, `{ride.guard}% weaker poison`)
	end
	return table.concat(parts, ", ")
end

return Rides
