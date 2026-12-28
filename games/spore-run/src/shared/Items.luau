local Extras = require("./Extras")

export type Item = { id: string, name: string }

-- What every player carries, in the order of the bar at the bottom of the screen.
local Items: { Item } = { { id = "basket", name = "Basket" }, { id = "potions", name = "Potions" } }
if Extras.rides then
	table.insert(Items, { id = "rides", name = "Rides" })
end

return Items
