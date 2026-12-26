export type Item = { id: string, name: string }

-- What every player carries, in the order of the bar at the bottom of the screen.
local Items: { Item } = {
	{ id = "basket", name = "Basket" },
	{ id = "potions", name = "Potions" },
	{ id = "notebook", name = "Notebook" },
	{ id = "signs", name = "Signs" },
	{ id = "rides", name = "Rides" },
	{ id = "quiz", name = "Quiz" },
	{ id = "stats", name = "Stats" },
	{ id = "awards", name = "Awards" },
}

return Items
