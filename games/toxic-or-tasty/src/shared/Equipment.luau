export type Level = { price: number, value: number }
export type Item = { name: string, start: number, levels: { Level } }

-- basket: slots. boots: extra walking speed. lens: warnings it marks.
local Equipment: { [string]: Item } = {
	basket = {
		name = "Basket",
		start = 3,
		levels = { { price = 60, value = 5 }, { price = 600, value = 8 }, { price = 3_000, value = 12 } },
	},
	boots = {
		name = "Boots",
		start = 0,
		levels = { { price = 150, value = 2 }, { price = 900, value = 4 }, { price = 4_500, value = 6 } },
	},
	-- Level 2 marks a second warning, which proves the mushroom is poisonous.
	lens = {
		name = "Lens",
		start = 0,
		levels = { { price = 400, value = 1 }, { price = 12_000, value = 2 } },
	},
}

return Equipment
