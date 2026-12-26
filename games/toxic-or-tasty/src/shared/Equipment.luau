export type Level = { price: number, value: number }
export type Item = { name: string, start: number, levels: { Level } }

-- basket: slots. boots: extra walking speed. lens: warnings it marks.
-- gloves: percent added to the yellow zone. can: percent of the time left that watering saves. cauldron and musicBox: 1 is owned.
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
	gloves = {
		name = "Gloves",
		start = 0,
		levels = { { price = 200, value = 25 }, { price = 1_500, value = 50 }, { price = 8_000, value = 80 } },
	},
	-- Everyone starts with a small one, so friends can help from the first day.
	can = {
		name = "Watering Can",
		start = 10,
		levels = { { price = 100, value = 20 }, { price = 900, value = 35 }, { price = 5_000, value = 50 } },
	},
	cauldron = {
		name = "Cauldron",
		start = 0,
		levels = { { price = 150, value = 1 } },
	},
	musicBox = {
		name = "Music Box",
		start = 0,
		levels = { { price = 500, value = 1 } },
	},
}

return Equipment
