-- Where everything stands in a garden, in studs from its middle. The way in is toward -Z.
-- Pots stand in a row at the back, the yard is the open middle, and the pads are at the front.
local Plot = {}

export type Spot = { x: number, z: number }

Plot.HALF = 16
Plot.GATE = 9
Plot.POT_WIDTH = 3
Plot.PAD_WIDTH = 4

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
-- The part of the yard where the mushrooms walk.
Plot.YARD = { x = 0, z = -1, halfX = 9, halfZ = 7 }

-- Whether a place in the garden is on a round pad.
function Plot.isOn(x: number, z: number, spot: Spot, width: number): boolean
	return (x - spot.x) ^ 2 + (z - spot.z) ^ 2 <= (width / 2) ^ 2
end

-- Where one walks at a moment. Every screen works this out for itself, so nothing has to be sent.
function Plot.stroll(id: number, seconds: number): (number, number)
	local yard = Plot.YARD
	local x = math.sin(seconds * 0.11 + id * 2.4) * 0.7 + math.sin(seconds * 0.23 + id * 1.3) * 0.3
	local z = math.sin(seconds * 0.13 + id * 3.7) * 0.7 + math.cos(seconds * 0.19 + id * 0.9) * 0.3
	return yard.x + x * yard.halfX, yard.z + z * yard.halfZ
end

return Plot
