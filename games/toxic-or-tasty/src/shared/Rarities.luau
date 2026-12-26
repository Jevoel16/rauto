export type Rarity = {
	name: string,
	weight: number,
	price: number,
	points: number,
	poison: number,
	potion: number,
	-- Coins a minute from one that grew up in a garden, and the seconds it needs to sprout.
	income: number,
	sprout: number,
}

-- Weights add up to 1000, and the secret one has none because it never grows by chance.
-- So a weight of 5 is a 0.5% chance.
local Rarities: { Rarity } = {
	{ name = "Common", weight = 500, price = 10, points = 1, poison = 10, potion = 10, income = 2, sprout = 30 },
	{ name = "Uncommon", weight = 270, price = 25, points = 2, poison = 15, potion = 15, income = 4, sprout = 60 },
	{ name = "Rare", weight = 140, price = 80, points = 4, poison = 20, potion = 20, income = 10, sprout = 120 },
	{ name = "Epic", weight = 60, price = 250, points = 8, poison = 30, potion = 30, income = 25, sprout = 240 },
	{
		name = "Legendary",
		weight = 25,
		price = 1_000,
		points = 15,
		poison = 40,
		potion = 40,
		income = 80,
		sprout = 420,
	},
	{ name = "Mythic", weight = 5, price = 5_000, points = 30, poison = 50, potion = 50, income = 300, sprout = 600 },
	{
		name = "Secret",
		weight = 0,
		price = 25_000,
		points = 40,
		poison = 50,
		potion = 50,
		income = 600,
		sprout = 900,
	},
}

return Rarities
