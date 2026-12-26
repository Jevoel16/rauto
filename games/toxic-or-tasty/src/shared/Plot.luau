-- Where everything stands in a garden, in studs from its middle. Camp is toward -Z.
-- A straight path runs through the middle, so players can walk out on both sides.
local Plot = {}

export type Spot = { x: number, z: number }

Plot.HALF = 13
Plot.GATE = 7
Plot.BED_WIDTH = 4
Plot.PAD_WIDTH = 4

-- In the order they are bought.
Plot.BEDS = {
	{ x = -5, z = -3 },
	{ x = 5, z = -3 },
	{ x = -5, z = 2 },
	{ x = 5, z = 2 },
	{ x = -5, z = 7 },
	{ x = 5, z = 7 },
	{ x = -10, z = -3 },
	{ x = 10, z = -3 },
	{ x = -10, z = 2 },
	{ x = 10, z = 2 },
	{ x = -10, z = 7 },
	{ x = 10, z = 7 },
} :: { Spot }

Plot.PADS = { beds = { x = -5, z = -9 }, water = { x = -10, z = -9 }, decor = { x = 5, z = -9 } } :: { [string]: Spot }
Plot.BASKET = { x = 0, z = -7 } :: Spot
-- Only there once they are bought.
Plot.CAULDRON = { x = -6, z = 11 } :: Spot
Plot.MUSIC = { x = 10, z = -9 } :: Spot
Plot.SPAWN = { x = 0, z = 3 } :: Spot

-- Whether a place in the garden is on a round pad.
function Plot.isOn(x: number, z: number, spot: Spot, width: number): boolean
	return (x - spot.x) ^ 2 + (z - spot.z) ^ 2 <= (width / 2) ^ 2
end

return Plot
