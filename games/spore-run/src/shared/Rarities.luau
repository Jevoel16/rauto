export type Rarity = {
	name: string,
	-- Coins from the merchant for a good one.
	price: number,
	-- How many percent weaker debuffs get from a normal potion.
	potion: number,
	-- Coins a second from one that walks around in a garden, and the seconds it needs in a pot.
	income: number,
	sprout: number,
}

-- How often each one grows depends on the section: see Path.
local Rarities: { Rarity } = {
	{ name = "Common", price = 20, potion = 12, income = 1, sprout = 30 },
	{ name = "Uncommon", price = 75, potion = 18, income = 3, sprout = 60 },
	{ name = "Rare", price = 300, potion = 25, income = 10, sprout = 150 },
	{ name = "Epic", price = 1_500, potion = 32, income = 40, sprout = 360 },
	{ name = "Legendary", price = 8_000, potion = 40, income = 180, sprout = 900 },
	{ name = "Mythic", price = 45_000, potion = 50, income = 900, sprout = 2_400 },
	{ name = "Secret", price = 200_000, potion = 50, income = 3_000, sprout = 3_600 },
}

return Rarities
