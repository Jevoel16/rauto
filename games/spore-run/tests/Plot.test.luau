local Garden = require("../src/shared/Garden")
local Plot = require("../src/shared/Plot")

assert(#Plot.POTS == Garden.MOST_POTS, "every pot has a place")
assert(Garden.START_POTS + #Garden.UPGRADES.pots.prices == Garden.MOST_POTS, "and can be bought")

local things = {}
for index, spot in Plot.POTS do
	things[`pot {index}`] = { spot = spot, width = Plot.POT_WIDTH }
end
for id, spot in Plot.PADS do
	assert(Garden.UPGRADES[id], `{id} is something to buy`)
	things[id] = { spot = spot, width = Plot.PAD_WIDTH }
end
things.basket = { spot = Plot.BASKET, width = Plot.PAD_WIDTH }
things.cauldron = { spot = Plot.CAULDRON, width = 3 }
things.music = { spot = Plot.MUSIC, width = 3 }
for name, thing in things do
	local reach = thing.width / 2
	assert(math.abs(thing.spot.x) + reach <= Plot.HALF, `{name} is inside`)
	assert(math.abs(thing.spot.z) + reach <= Plot.HALF, `{name} is inside`)
	for other, second in things do
		if name ~= other then
			local dx, dz = thing.spot.x - second.spot.x, thing.spot.z - second.spot.z
			assert(math.sqrt(dx * dx + dz * dz) >= (thing.width + second.width) / 2, `{name} and {other} overlap`)
		end
	end
end
assert(not Plot.isOn(Plot.SPAWN.x, Plot.SPAWN.z, Plot.BASKET, Plot.PAD_WIDTH), "nobody spawns on the coins")

for id = 1, 24 do
	for seconds = 0, 600, 7 do
		local x, z = Plot.stroll(id, seconds)
		assert(math.abs(x - Plot.YARD.x) <= Plot.YARD.halfX + 1e-9, "walks inside the yard")
		assert(math.abs(z - Plot.YARD.z) <= Plot.YARD.halfZ + 1e-9, "walks inside the yard")
	end
	local x, z = Plot.stroll(id, 10)
	local laterX, laterZ = Plot.stroll(id, 10.1)
	assert(math.sqrt((x - laterX) ^ 2 + (z - laterZ) ^ 2) < 0.6, "and never jumps")
end
