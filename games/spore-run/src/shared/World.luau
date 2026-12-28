-- The shape of a secret world: a round valley with hills in it and cliffs all around.
export type Place = { x: number, z: number }

local World = {}

-- boss: the kind of mushroom that hunts there, by its number in Kinds.
World.THEMES = {
	{ id = "SnowGlade", name = "Snow Glade", boss = 191 },
	{ id = "EmberHollow", name = "Ember Hollow", boss = 161 },
	{ id = "MoonGarden", name = "Moon Garden", boss = 111 },
}

World.BOSS_SCALE = 7

-- From the middle to the foot of the cliffs. The path is 84 wide, so this feels huge.
World.RADIUS = 300
World.CLIFF = 40
World.CLIFF_HEIGHT = 70
-- Flat ground around the start.
World.CLEARING = 22
-- The lowest and highest ground, with room to spare.
World.LOW, World.HIGH = -24, 104
-- Mushrooms stay this far from the start, from the cliffs and from each other.
World.FROM_START, World.FROM_CLIFF, World.APART = 80, 24, 90

-- How high the ground is, in studs, at a place seen from the middle.
function World.height(seed: number, x: number, z: number): number
	local far = math.sqrt(x * x + z * z)
	local hills = math.noise(x / 95, z / 95, seed) * 22 + math.noise(x / 34, z / 34, seed + 50) * 5
	local open = math.clamp((far - World.CLEARING) / 45, 0, 1)
	local cliff = math.clamp((far - World.RADIUS) / World.CLIFF, 0, 1)
	return math.clamp(hills, -18, 24) * open + cliff * cliff * World.CLIFF_HEIGHT
end

-- Anywhere in the valley, spread evenly.
function World.anywhere(random: () -> number, from: number, to: number): Place
	local angle = random() * math.pi * 2
	local far = math.sqrt(from * from + random() * (to * to - from * from))
	return { x = math.cos(angle) * far, z = math.sin(angle) * far }
end

-- Hiding places all over the valley, never two close together.
function World.hidingPlaces(random: () -> number, count: number): { Place }
	local places: { Place } = {}
	local apart = World.APART
	local misses = 0
	while #places < count do
		local place = World.anywhere(random, World.FROM_START, World.RADIUS - World.FROM_CLIFF)
		local isFree = true
		for _, other in places do
			if math.sqrt((place.x - other.x) ^ 2 + (place.z - other.z) ^ 2) < apart then
				isFree = false
				break
			end
		end
		if isFree then
			table.insert(places, place)
		else
			misses += 1
			-- Bad luck must not keep the server busy.
			if misses % 200 == 0 then
				apart *= 0.9
			end
		end
	end
	return places
end

return World
