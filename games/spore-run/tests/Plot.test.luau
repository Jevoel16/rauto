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

local function all(): boolean
	return true
end
for id, spot in Plot.PADS do
	assert(Plot.padAt(spot.x, spot.z, all) == id, "stands on it")
	assert(Plot.padAt(spot.x, spot.z + (if spot.z > 4 then 2.9 else -2.9), all) == id, "and just past its rim")
end
assert(Plot.padAt(-12.5, 4.5, all) == "pots", "between two, the closer one")
assert(Plot.padAt(-12.5, 6.9, function(id)
	return id ~= "pots"
end) == nil, "a pad that is gone sells nothing")
assert(Plot.padAt(Plot.SPAWN.x, Plot.SPAWN.z, all) == nil, "nobody buys by arriving")
local before = 0
for level = 0, #Garden.UPGRADES.yard.prices do
	local halfX, halfZ = Plot.yardHalf(level)
	assert(halfX > before + 0.5, "every upgrade shows")
	before = halfX
	for id, spot in Plot.PADS do
		local gap = math.abs(spot.x) - Plot.PAD_WIDTH / 2 - (halfX + Plot.YARD_EDGE)
		assert(gap > 0, `the yard stays off the {id} pad`)
	end
	for id = 1, 24 do
		for seconds = 0, 600, 31 do
			local x, z = Plot.stroll(id, seconds, level)
			assert(math.abs(x - Plot.YARD.x) <= halfX + 1e-9, "walks inside the yard")
			assert(math.abs(z - Plot.YARD.z) <= halfZ + 1e-9, "walks inside the yard")
		end
		local x, z = Plot.stroll(id, 10, level)
		local laterX, laterZ = Plot.stroll(id, 10.1, level)
		assert(math.sqrt((x - laterX) ^ 2 + (z - laterZ) ^ 2) < 0.6, "and never jumps")
	end
end
