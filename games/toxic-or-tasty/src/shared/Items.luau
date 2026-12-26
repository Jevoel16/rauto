export type Item = { id: string, name: string }

-- What every player carries, in the order of the bar at the bottom of the screen.
local Items: { Item } = {
	{ id = "basket", name = "Basket" },
	{ id = "potions", name = "Potions" },
	{ id = "rides", name = "Rides" },
	{ id = "quiz", name = "Quiz" },
	{ id = "notebook", name = "Book" },
}

return Items
