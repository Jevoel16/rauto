local Kinds = require("./Kinds")

export type Gate = {
	-- Saved, so never change one.
	id: string,
	name: string,
	-- A circle around everything in the zone.
	x: number,
	z: number,
	radius: number,
	stat: Kinds.Stat,
	need: number,
	price: number,
}

-- The far zones are closed until a player is strong enough and pays once.
local Zones = {}

-- In the order most players open them.
Zones.GATES = {
	{ id = "GiantGrove", name = "Giant Grove", x = -10, z = -480, radius = 95, stat = "jump", need = 5, price = 300 },
	{ id = "LilyLake", name = "Lily Lake", x = 0, z = 520, radius = 112, stat = "speed", need = 8, price = 800 },
	{
		id = "HeatherMoor",
		name = "Heather Moor",
		x = 480,
		z = -250,
		radius = 95,
		stat = "nose",
		need = 12,
		price = 2_000,
	},
	{
		id = "CloudcapClimb",
		name = "Cloudcap Climb",
		x = -214,
		z = -355,
		radius = 98,
		stat = "jump",
		need = 18,
		price = 5_000,
	},
	{
		id = "CrystalCaves",
		name = "Crystal Caves",
		x = 480,
		z = 232,
		radius = 98,
		stat = "speed",
		need = 25,
		price = 12_000,
	},
	{
		id = "RootCellar",
		name = "Root Cellar",
		x = -480,
		z = 232,
		radius = 98,
		stat = "nose",
		need = 32,
		price = 25_000,
	},
	{
		id = "RedwoodHeights",
		name = "Redwood Heights",
		x = -478,
		z = -235,
		radius = 95,
		stat = "jump",
		need = 40,
		price = 60_000,
	},
} :: { Gate }

function Zones.find(id: any): Gate?
	for _, gate in Zones.GATES do
		if gate.id == id then
			return gate
		end
	end
	return nil
end

-- Whether someone with these zones open may enter one, by its name. Zones without a gate are for everyone.
function Zones.mayEnter(open: { [string]: boolean }, name: string): boolean
	for _, gate in Zones.GATES do
		if gate.name == name then
			return open[gate.id] == true
		end
	end
	return true
end

-- The closed zone around a place, if there is one. The slack lets someone lean on the hedge.
function Zones.closedAt(open: { [string]: boolean }, x: number, z: number, slack: number): Gate?
	for _, gate in Zones.GATES do
		if not open[gate.id] and (x - gate.x) ^ 2 + (z - gate.z) ^ 2 < (gate.radius - slack) ^ 2 then
			return gate
		end
	end
	return nil
end

-- The next one to work toward.
function Zones.nextClosed(open: { [string]: boolean }): Gate?
	for _, gate in Zones.GATES do
		if not open[gate.id] then
			return gate
		end
	end
	return nil
end

-- Where the gate stands on the edge: where the closest trail arrives.
function Zones.entrance(gate: Gate, trails: { { { number } } }): (number, number)
	local best, dx, dz = math.huge, 0, 0
	for _, trail in trails do
		for _, corner in trail do
			local x, z = corner[1] - gate.x, corner[2] - gate.z
			local distance = math.sqrt(x * x + z * z)
			local gap = math.abs(distance - gate.radius)
			if gap < best then
				best, dx, dz = gap, x / distance, z / distance
			end
		end
	end
	return gate.x + dx * gate.radius, gate.z + dz * gate.radius
end

return Zones
