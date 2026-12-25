local Signs = require("./Signs")

export type Type = "broom" | "boar"
export type Tier = {
	name: string,
	-- Red, green and blue, for the ride's trim and its slice of the wheel.
	color: { number },
	-- Chance in a roll, in percent. The first tier comes from reaching level 10 instead.
	odds: number,
	-- Given instead when the player already has this tier or a better one.
	coins: number,
	broomSpeed: number,
	broomHeight: number,
	boarSpeed: number,
	-- Multiplies how far the rider senses mushrooms.
	boarSniff: number,
}

local Rides = {}

Rides.LEVEL = 10
Rides.TYPES = { "broom", "boar" } :: { Type }
Rides.NAMES = { broom = "Broom", boar = "Truffle Boar" }
Rides.ROLES = { broom = "witch", boar = "forager" }

Rides.TIERS = {
	{
		name = "Plain",
		color = { 150, 130, 104 },
		odds = 0,
		coins = 0,
		broomSpeed = 32,
		broomHeight = 30,
		boarSpeed = 38,
		boarSniff = 1.5,
	},
	{
		name = "Sturdy",
		color = { 122, 178, 96 },
		odds = 50,
		coins = 150,
		broomSpeed = 35,
		broomHeight = 36,
		boarSpeed = 41,
		boarSniff = 1.75,
	},
	{
		name = "Swift",
		color = { 82, 142, 204 },
		odds = 30,
		coins = 400,
		broomSpeed = 38,
		broomHeight = 42,
		boarSpeed = 44,
		boarSniff = 2,
	},
	{
		name = "Grand",
		color = { 168, 98, 196 },
		odds = 14,
		coins = 1_200,
		broomSpeed = 42,
		broomHeight = 50,
		boarSpeed = 48,
		boarSniff = 2.5,
	},
	{
		name = "Royal",
		color = { 240, 164, 52 },
		odds = 5,
		coins = 4_000,
		broomSpeed = 46,
		broomHeight = 60,
		boarSpeed = 52,
		boarSniff = 3,
	},
	{
		name = "Starlit",
		color = { 150, 236, 250 },
		odds = 1,
		coins = 20_000,
		broomSpeed = 50,
		broomHeight = 70,
		boarSpeed = 58,
		boarSniff = 4,
	},
} :: { Tier }

function Rides.roll(roll: Signs.Roll): number
	local left = roll(100)
	for index, tier in Rides.TIERS do
		left -= tier.odds
		if tier.odds > 0 and left <= 0 then
			return index
		end
	end
	error("the odds don't add up to 100")
end

Rides.SPIN_SECONDS = 4

-- Where the wheel stops for a tier, from 0 to 1 around it. Slices are as wide as their odds.
function Rides.landing(tier: number, roll: Signs.Roll): number
	local start = 0
	for index = 1, tier - 1 do
		start += Rides.TIERS[index].odds
	end
	-- Stays off the edges, so nobody has to guess which slice it is.
	return (start + Rides.TIERS[tier].odds * (0.1 + 0.8 * roll(100) / 100)) / 100
end

return Rides
