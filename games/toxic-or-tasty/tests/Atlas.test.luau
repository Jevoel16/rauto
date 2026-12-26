local Atlas = require("../src/shared/Atlas")

local x, y = Atlas.point(0, 0)
assert(x == 0.5 and y == 0.5, "camp is in the middle")
x, y = Atlas.point(Atlas.HALF, -Atlas.HALF)
assert(x == 1 and y == 0, "north east is the top right corner")

for _, zone in Atlas.ZONES do
	local across, down = Atlas.point(zone.x, zone.z)
	assert(across > 0 and across < 1 and down > 0 and down < 1, `{zone.name} is on the map`)
	assert(Atlas.nameAt(zone.x, zone.z) == zone.name, `standing in {zone.name} says so`)
end
assert(#Atlas.ZONES == 12, "every zone is on the map")
assert(Atlas.nameAt(0, 16) == "camp", "the spawn is in camp")
assert(Atlas.nameAt(300, 0) == "the forest", "between zones is the forest")
assert(Atlas.nameAt(1900, 0) == "a strange place", "a portal world is off the map")

local dots = Atlas.dots({ { 0, 0 }, { 30, 0 }, { 30, 30 } }, 20)
assert(#dots == 3 and dots[2].x == 20 and dots[3].x == 30 and dots[3].z == 10, "dots keep their gap around corners")
