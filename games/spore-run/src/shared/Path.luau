-- One straight path. Home is at z above 0, and the sections follow one after another toward -z.
export type Effect = "sticky" | "hazy" | "chilled" | "windy" | "dizzy" | "scorched" | "moonsick"
export type Section = {
	id: string,
	name: string,
	-- What the section does to everyone in it.
	debuff: string,
	about: string,
	effect: Effect,
	-- Percent of walking speed it takes away. "chilled" builds up to it.
	slow: number,
	-- The walking speed that is just enough to outrun the keeper. The best boots reach 63, and past that it takes a ride.
	speed: number,
	-- The chance of each rarity from Common to Mythic, out of 1000.
	weights: { number },
	ground: { number },
	wall: { number },
	keeper: { kind: number, scale: number },
}

local Path = {}

Path.LENGTH = 150
Path.HALF = 42
Path.HOME = 200
Path.WALL = 26
-- Seconds until "chilled" has its full strength. Crossing a section takes about 4.
Path.CHILL_SECONDS = 3
-- A gust pushes this many studs a second, for a part of every few seconds.
Path.WIND = 14
Path.GUST = { every = 5, seconds = 2 }
-- A keeper is this much slower than a player with exactly the right speed.
Path.HEAD_START = 0.94

Path.SECTIONS = {
	{
		id = "DewyMeadow",
		name = "Dewy Meadow",
		debuff = "Sticky",
		about = "Wet grass slows you down a little.",
		effect = "sticky",
		slow = 12,
		speed = 18,
		weights = { 699, 250, 45, 5, 1, 0 },
		ground = { 150, 212, 104 },
		wall = { 176, 128, 88 },
		keeper = { kind = 3, scale = 5 },
	},
	{
		id = "GluebellBog",
		name = "Gluebell Bog",
		debuff = "Stuck in mud",
		about = "Deep mud holds on to your feet.",
		effect = "sticky",
		slow = 30,
		speed = 23,
		weights = { 499, 370, 110, 19, 2, 0 },
		ground = { 146, 116, 84 },
		wall = { 122, 108, 78 },
		keeper = { kind = 91, scale = 5.4 },
	},
	{
		id = "HazeHollow",
		name = "Haze Hollow",
		debuff = "Hazy",
		about = "Spores hide everything that isn't close.",
		effect = "hazy",
		slow = 18,
		speed = 30,
		weights = { 300, 420, 220, 55, 5, 0 },
		ground = { 190, 168, 224 },
		wall = { 146, 122, 186 },
		keeper = { kind = 71, scale = 5.8 },
	},
	{
		id = "ShiverDell",
		name = "Shiver Dell",
		debuff = "Chilled",
		about = "The longer you stay, the slower you get.",
		effect = "chilled",
		slow = 45,
		speed = 39,
		weights = { 150, 350, 360, 120, 20, 0 },
		ground = { 226, 238, 246 },
		wall = { 168, 202, 230 },
		keeper = { kind = 11, scale = 6.3 },
	},
	{
		id = "GustyGap",
		name = "Gusty Gap",
		debuff = "Windy",
		about = "Gusts blow you away from home.",
		effect = "windy",
		slow = 18,
		speed = 50,
		weights = { 50, 250, 420, 220, 55, 5 },
		ground = { 186, 178, 134 },
		wall = { 204, 184, 140 },
		keeper = { kind = 131, scale = 6.8 },
	},
	{
		id = "TopsyGlade",
		name = "Topsy Glade",
		debuff = "Dizzy",
		about = "Left and right keep trading places.",
		effect = "dizzy",
		slow = 18,
		speed = 63,
		weights = { 0, 130, 400, 350, 110, 10 },
		ground = { 232, 156, 182 },
		wall = { 214, 116, 166 },
		keeper = { kind = 121, scale = 7.3 },
	},
	{
		id = "CinderField",
		name = "Cinder Field",
		debuff = "Scorched",
		about = "Too hot to jump, and heavy to walk.",
		effect = "scorched",
		slow = 35,
		speed = 71,
		weights = { 0, 50, 250, 450, 220, 30 },
		ground = { 128, 96, 90 },
		wall = { 168, 78, 54 },
		keeper = { kind = 1, scale = 7.8 },
	},
	{
		id = "MoonDeep",
		name = "Moon Deep",
		debuff = "Moonsick",
		about = "Almost no light, and heavy legs.",
		effect = "moonsick",
		slow = 35,
		speed = 80,
		weights = { 0, 0, 120, 400, 400, 80 },
		ground = { 52, 56, 98 },
		wall = { 62, 66, 124 },
		keeper = { kind = 201, scale = 8.4 },
	},
} :: { Section }

Path.END = -#Path.SECTIONS * Path.LENGTH

-- Where a section starts, on the side of home.
function Path.startOf(index: number): number
	return -(index - 1) * Path.LENGTH
end

-- The section at a place, or nil at home and anywhere off the path, such as a portal world.
function Path.sectionAt(x: number, z: number): number?
	if z >= 0 or z < Path.END or math.abs(x) > Path.HALF + 4 then
		return nil
	end
	return math.min(math.floor(-z / Path.LENGTH) + 1, #Path.SECTIONS)
end

function Path.isHome(x: number, z: number): boolean
	return z >= 0 and z <= Path.HOME + 10 and math.abs(x) <= 130
end

-- What is left of a debuff after everything that protects from it, from 0 to 1. Protections multiply.
function Path.strength(protections: { number }): number
	local left = 1
	for _, percent in protections do
		left *= 1 - math.clamp(percent, 0, 90) / 100
	end
	return left
end

-- What a section leaves of someone's walking speed, from 0 to 1.
function Path.pace(index: number?, seconds: number, strength: number): number
	local section = index and Path.SECTIONS[index]
	if not section then
		return 1
	end
	local grown = if section.effect == "chilled" then math.clamp(seconds / Path.CHILL_SECONDS, 0, 1) else 1
	return 1 - section.slow / 100 * grown * strength
end

-- Just slower than someone with the speed its own section asks for.
-- "here" is the section it runs through, and strength is how much of a debuff the thief feels. It feels the same,
-- so a charm makes the way easier but doesn't replace speed.
function Path.keeperSpeed(index: number, here: number, strength: number): number
	local speed = Path.SECTIONS[index].speed * Path.pace(here, Path.CHILL_SECONDS, strength) * Path.HEAD_START
	-- The wind doesn't push a keeper, so it walks slower instead.
	return if Path.SECTIONS[here].effect == "windy"
		then speed - Path.WIND * strength * Path.GUST.seconds / Path.GUST.every
		else speed
end

return Path
