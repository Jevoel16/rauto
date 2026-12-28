-- Where everything stands in a garden, in studs from its middle. The way in is toward -Z.
-- Pots stand in a row at the back, the yard is the open middle, and the pads are at the front.
local Plot = {}

export type Spot = { x: number, z: number }

Plot.HALF = 16
Plot.GATE = 9
Plot.POT_WIDTH = 3
Plot.PAD_WIDTH = 4
-- A pad works a little past its rim, because players stop as soon as their feet touch it.
Plot.PAD_REACH = 6
-- How long the owner has to stand on a pad to buy, so walking past costs nothing.
Plot.STAND_SECONDS = 0.6

-- In the order they are bought.
Plot.POTS = {
	{ x = 0, z = 13 },
	{ x = -3.4, z = 13 },
	{ x = 3.4, z = 13 },
	{ x = -6.8, z = 13 },
	{ x = 6.8, z = 13 },
	{ x = -10.2, z = 13 },
	{ x = 10.2, z = 13 },
	{ x = -13.6, z = 13 },
	{ x = 13.6, z = 13 },
} :: { Spot }

Plot.PADS = {
	pots = { x = -12.5, z = 7 },
	yard = { x = 12.5, z = 7 },
	water = { x = -12.5, z = 1.5 },
	decor = { x = 12.5, z = 1.5 },
} :: { [string]: Spot }
Plot.BASKET = { x = 0, z = -12 } :: Spot
-- Only there once they are bought.
Plot.CAULDRON = { x = -12, z = -11 } :: Spot
Plot.MUSIC = { x = 12, z = -11 } :: Spot
Plot.SPAWN = { x = 0, z = 6 } :: Spot
-- Where the mushrooms walk once every yard upgrade is bought.
Plot.YARD = { x = 0, z = -1, halfX = 8.6, halfZ = 7 }
-- The part of that a new garden has, and the most yard levels.
local YARD_START, YARD_LEVELS = 0.46, 6
-- The soil goes on a little past where they walk.
Plot.YARD_EDGE = 1.2

-- Whether a place in the garden is on a round pad.
function Plot.isOn(x: number, z: number, spot: Spot, width: number): boolean
	return (x - spot.x) ^ 2 + (z - spot.z) ^ 2 <= (width / 2) ^ 2
end

-- The closest pad that a place in the garden is on, of the ones still for sale.
function Plot.padAt(x: number, z: number, isForSale: (string) -> boolean): string?
	local nearest, best = nil, Plot.PAD_REACH / 2
	for id, spot in Plot.PADS do
		local distance = math.sqrt((x - spot.x) ^ 2 + (z - spot.z) ^ 2)
		if distance <= best and isForSale(id) then
			nearest, best = id, distance
		end
	end
	return nearest
end

-- Half the width and depth of the yard after some upgrades.
function Plot.yardHalf(level: number): (number, number)
	local share = YARD_START + (1 - YARD_START) * math.clamp(level / YARD_LEVELS, 0, 1)
	return Plot.YARD.halfX * share, Plot.YARD.halfZ * share
end

-- Where one walks at a moment. Every screen works this out for itself, so nothing has to be sent.
function Plot.stroll(id: number, seconds: number, level: number): (number, number)
	local halfX, halfZ = Plot.yardHalf(level)
	local x = math.sin(seconds * 0.11 + id * 2.4) * 0.7 + math.sin(seconds * 0.23 + id * 1.3) * 0.3
	local z = math.sin(seconds * 0.13 + id * 3.7) * 0.7 + math.cos(seconds * 0.19 + id * 0.9) * 0.3
	return Plot.YARD.x + x * halfX, Plot.YARD.z + z * halfZ
end

return Plot
