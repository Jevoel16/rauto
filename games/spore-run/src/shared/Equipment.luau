export type Level = { price: number, value: number }
export type Item = { name: string, start: number, levels: { Level } }

local BOOTS = { 2, 4, 7, 10, 14, 19, 24, 30, 37, 45 }
local BOOT_PRICES = { 60, 300, 1_200, 5_000, 20_000, 80_000, 300_000, 1_200_000, 5_000_000, 20_000_000 }
local boots: { Level } = {}
for index, value in BOOTS do
	boots[index] = { price = BOOT_PRICES[index], value = value }
end

-- basket: slots. boots: extra walking speed. charm: percent off every debuff. lens: warnings it marks.
-- can: percent of the time left that watering saves. cauldron and musicBox: 1 is owned.
local Equipment: { [string]: Item } = {
	boots = { name = "Boots", start = 0, levels = boots },
	charm = {
		name = "Leaf Charm",
		start = 0,
		levels = {
			{ price = 500, value = 15 },
			{ price = 15_000, value = 30 },
			{ price = 400_000, value = 45 },
			{ price = 8_000_000, value = 60 },
		},
	},
	basket = {
		name = "Basket",
		start = 3,
		levels = { { price = 250, value = 5 }, { price = 10_000, value = 8 }, { price = 500_000, value = 12 } },
	},
	-- Level 2 marks a second warning, which proves the mushroom is toxic.
	lens = {
		name = "Lens",
		start = 0,
		levels = { { price = 1_000, value = 1 }, { price = 100_000, value = 2 } },
	},
	cauldron = { name = "Cauldron", start = 0, levels = { { price = 150, value = 1 } } },
	-- Everyone starts with a small one, so friends can help from the first day.
	can = {
		name = "Watering Can",
		start = 10,
		levels = { { price = 200, value = 20 }, { price = 6_000, value = 35 }, { price = 250_000, value = 50 } },
	},
	musicBox = { name = "Music Box", start = 0, levels = { { price = 1_000, value = 1 } } },
}

return Equipment
