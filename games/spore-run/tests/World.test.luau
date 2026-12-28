local Hunt = require("../src/shared/Hunt")
local World = require("../src/shared/World")

for seed = 1, 12 do
	local value = seed * 7_919
	local function random(): number
		value = (value * 16_807) % 2_147_483_647
		return value / 2_147_483_647
	end
	local places = World.hidingPlaces(random, #Hunt.RARITIES)
	assert(#places == #Hunt.RARITIES, "a place for every mushroom")
	for index, place in places do
		local far = math.sqrt(place.x ^ 2 + place.z ^ 2)
		assert(far >= World.FROM_START - 1e-6, "none by the start")
		assert(far <= World.RADIUS - World.FROM_CLIFF + 1e-6, "none in the cliffs")
		for other = 1, index - 1 do
			local dx, dz = place.x - places[other].x, place.z - places[other].z
			assert(math.sqrt(dx * dx + dz * dz) > 50, "spread out")
		end
	end
	assert(World.height(seed, 0, 0) == 0 and World.height(seed, 10, 10) == 0, "flat ground at the start")
	for x = -340, 340, 20 do
		for z = -340, 340, 20 do
			local high = World.height(seed, x, z)
			assert(high > World.LOW and high < World.HIGH, "stays inside the land that is written")
			if math.sqrt(x * x + z * z) < World.RADIUS - 5 then
				assert(math.abs(World.height(seed, x + 4, z) - high) < 4, "nothing too steep to walk")
			end
		end
	end
end
