local Path = require("./Path")

-- The land around home and the path: a forest that rises into mountains. Nobody can walk there.
local Land = {}

-- Half the width of what players walk on, a little past the edge so no gap shows.
Land.PATH_HALF, Land.HOME_HALF = Path.HALF + 2, 105
-- How far it goes on. Behind the mountains nobody sees that it ends.
Land.REACH = 330
-- The lowest and highest ground that is written.
Land.LOW, Land.HIGH = -8, 200
-- Where the forest ends and the mountains begin, and where they are at their highest.
Land.FOOT, Land.PEAK = 60, 230

local function outside(value: number, from: number, to: number): number
	return math.max(from - value, value - to, 0)
end

-- How far a place is from where players walk. 0 is on the path or at home.
function Land.away(x: number, z: number): number
	local side = math.abs(x)
	local fromPath = math.sqrt(math.max(side - Land.PATH_HALF, 0) ^ 2 + outside(z, Path.END, 0) ^ 2)
	local fromHome = math.sqrt(math.max(side - Land.HOME_HALF, 0) ^ 2 + outside(z, 0, Path.HOME) ^ 2)
	return math.min(fromPath, fromHome)
end

-- How high the ground is. The noise makes it look grown, and it is the same on every server.
function Land.height(x: number, z: number): number
	local away = Land.away(x, z)
	local near = math.clamp(away / 50, 0, 1)
	local hills = 1.5 + near * (7 + math.noise(x / 46, z / 46, 3.7) * 9)
	local rise = math.clamp((away - Land.FOOT) / (Land.PEAK - Land.FOOT), 0, 1)
	-- Sharp ridges with valleys in between.
	local ridge = 1 - math.abs(math.noise(x / 130, z / 130, 8.2)) * 2
	local rough = math.noise(x / 40, z / 40, 1.9) * 16
	local mountain = rise * rise * (3 - 2 * rise) * (52 + ridge * 92 + rough)
	return math.clamp(math.max(hills, 1) + math.max(mountain, 0), 1, Land.HIGH - 8)
end

-- The section whose land this is, or 0 for home. The border between two of them winds a little.
function Land.sectionOf(x: number, z: number): number
	local at = z + math.noise(x / 50, z / 50, 5.1) * 36
	return if at > 0 then 0 else math.clamp(math.floor(-at / Path.LENGTH) + 1, 1, #Path.SECTIONS)
end

return Land
