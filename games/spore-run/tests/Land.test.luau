local Land = require("../src/shared/Land")
local Path = require("../src/shared/Path")

assert(Land.away(0, -500) == 0 and Land.away(90, 100) == 0, "nothing on the path or at home")
assert(Land.away(90, -500) > 0 and Land.away(0, 260) > 0, "but beside and behind them")
assert(Land.away(0, Path.END - 50) == 50, "and past the end")

local highest = 0
for x = -440, 440, 11 do
	for z = Path.END - Land.REACH, Path.HOME + Land.REACH, 17 do
		local away, high = Land.away(x, z), Land.height(x, z)
		assert(high > Land.LOW and high < Land.HIGH, "stays inside the land that is written")
		assert(away > 8 or high < 7, "low next to the path, so it hides nothing")
		highest = math.max(highest, high)
		local section = Land.sectionOf(x, z)
		assert(section >= 0 and section <= #Path.SECTIONS, "belongs to a section or to home")
	end
end
assert(highest > 120, "real mountains")
assert(Land.height(200, -300) == Land.height(200, -300), "the same every time")
