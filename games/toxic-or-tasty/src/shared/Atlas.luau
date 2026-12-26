export type Place = "ground" | "tree" | "cave"
export type Zone =
	{ name: string, x: number, z: number, radius: number, place: Place, label: "left" | "right" | "below" }
type Water = { x: number, z: number, radius: number }

-- What the drawn map shows. The forest streams in around the player, so it can't be read from there.
local Atlas = {}

-- The map shows this many studs from camp to each edge.
Atlas.HALF = 740
-- Standing this close to the middle of a zone counts as being there.
local NEAR = 110

Atlas.ZONES = {
	{ name = "Thimble Dell", x = -10, z = -140, radius = 55, place = "ground", label = "right" },
	{ name = "Old Mill", x = 135, z = -48, radius = 55, place = "ground", label = "right" },
	{ name = "Foggy Marsh", x = 86, z = 121, radius = 55, place = "ground", label = "right" },
	{ name = "Owl Hill", x = -82, z = 117, radius = 55, place = "ground", label = "left" },
	{ name = "Stone Arch", x = -142, z = -45, radius = 55, place = "ground", label = "left" },
	{ name = "Giant Grove", x = -10, z = -480, radius = 95, place = "tree", label = "below" },
	{ name = "Cloudcap Climb", x = -220, z = -360, radius = 80, place = "tree", label = "below" },
	{ name = "Heather Moor", x = 480, z = -250, radius = 95, place = "ground", label = "below" },
	{ name = "Crystal Caves", x = 480, z = 260, radius = 75, place = "cave", label = "below" },
	{ name = "Lily Lake", x = 5, z = 540, radius = 95, place = "ground", label = "below" },
	{ name = "Root Cellar", x = -480, z = 260, radius = 75, place = "cave", label = "below" },
	{ name = "Redwood Heights", x = -478, z = -235, radius = 95, place = "tree", label = "below" },
} :: { Zone }

Atlas.WATER = {
	{ x = 0, z = 480, radius = 44 },
	{ x = 85, z = 117, radius = 15 },
	{ x = 101, z = 129, radius = 9 },
	{ x = 70, z = 127, radius = 8 },
} :: { Water }

-- Corners of each trail, as x and z.
Atlas.TRAILS = {
	{ { 0, -25 }, { 0, -84 }, { -5, -222 }, { 3, -264 }, { -3, -348 }, { 5, -390 }, { -5, -440 } },
	{ { 29, -8 }, { 81, -23 }, { 215, -93 }, { 288, -135 }, { 364, -171 }, { 440, -230 } },
	{ { 17, 25 }, { 47, 70 }, { 86, 121 }, { 174, 138 }, { 255, 160 }, { 334, 189 }, { 414, 214 }, { 450, 235 } },
	{ { 86, 121 }, { 68, 207 }, { 49, 289 }, { 24, 369 }, { 15, 430 } },
	{ { -19, 24 }, { -52, 66 }, { -82, 117 }, { -195, 138 }, { -319, 160 }, { -401, 181 }, { -450, 235 } },
	{ { -82, 117 }, { -61, 234 }, { -36, 314 }, { -15, 430 } },
	{ { -28, -10 }, { -79, -29 }, { -187, -72 }, { -257, -118 }, { -331, -158 }, { -430, -215 } },
	{ { -5, -222 }, { -95, -285 }, { -160, -325 } },
} :: { { { number } } }

-- Where a spot in the world is on the map, from 0 to 1 across and down. North, away from the spawn, is up.
function Atlas.point(x: number, z: number): (number, number)
	return (x + Atlas.HALF) / (Atlas.HALF * 2), (z + Atlas.HALF) / (Atlas.HALF * 2)
end

-- The portal worlds are far outside the forest.
function Atlas.isInForest(x: number, z: number): boolean
	return math.abs(x) <= 800 and math.abs(z) <= 800
end

-- What to call the place someone is standing in.
function Atlas.nameAt(x: number, z: number): string
	if not Atlas.isInForest(x, z) then
		return "a strange place"
	elseif x * x + z * z < 45 * 45 then
		return "camp"
	end
	local name, best = "the forest", NEAR
	for _, zone in Atlas.ZONES do
		local distance = math.sqrt((zone.x - x) ^ 2 + (zone.z - z) ^ 2)
		if distance < best then
			name, best = zone.name, distance
		end
	end
	return name
end

-- Evenly spaced dots along a trail.
function Atlas.dots(trail: { { number } }, gap: number): { { x: number, z: number } }
	local dots = {}
	local left = 0
	for index = 2, #trail do
		local from, to = trail[index - 1], trail[index]
		local x, z = to[1] - from[1], to[2] - from[2]
		local length = math.sqrt(x * x + z * z)
		local at = left
		while at < length do
			table.insert(dots, { x = from[1] + x * at / length, z = from[2] + z * at / length })
			at += gap
		end
		left = at - length
	end
	return dots
end

return Atlas
