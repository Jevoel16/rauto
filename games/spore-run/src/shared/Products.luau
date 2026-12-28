export type Product = { id: number, stat: string? }

-- Paste each product's ID here. 0 means it isn't on sale yet.
local Products: { [string]: Product } = {
	speedPotion = { id = 3754124282, stat = "speed" },
	rideRoll = { id = 3754124510 },
}

return Products
