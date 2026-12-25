export type Rarity = {
	name: string,
	weight: number,
	price: number,
	points: number,
	poison: number,
	potion: number,
}

-- Weights add up to 1000, so a weight of 5 is a 0.5% chance.
local Rarities: { Rarity } = {
	{ name = "Common", weight = 500, price = 10, points = 1, poison = 10, potion = 10 },
	{ name = "Uncommon", weight = 270, price = 25, points = 2, poison = 15, potion = 15 },
	{ name = "Rare", weight = 140, price = 80, points = 4, poison = 20, potion = 20 },
	{ name = "Epic", weight = 60, price = 250, points = 8, poison = 30, potion = 30 },
	{ name = "Legendary", weight = 25, price = 1_000, points = 15, poison = 40, potion = 40 },
	{ name = "Mythic", weight = 5, price = 5_000, points = 30, poison = 50, potion = 50 },
}

return Rarities
