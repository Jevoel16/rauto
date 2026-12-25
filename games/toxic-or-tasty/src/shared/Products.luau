export type Product = { id: number, stat: string? }

-- Paste each product's ID here. 0 means it isn't on sale yet.
local Products: { [string]: Product } = {
	speedPotion = { id = 0, stat = "speed" },
	jumpPotion = { id = 0, stat = "jump" },
	nosePotion = { id = 0, stat = "nose" },
	rideRoll = { id = 0 },
}

return Products
