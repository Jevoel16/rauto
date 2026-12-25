local Rides = require("./Rides")
local Shapes = require("./Shapes")

type Paint = (number, number, number) -> Shapes.Color

-- Near-white colours can be tinted per copy, so one design gives many colours.
local WHITE = { 1, 1, 1 }
local SHADE = { 0.62, 0.66, 0.7 }
local BARK, BARK_DARK = { 0.52, 0.37, 0.26 }, { 0.36, 0.25, 0.19 }
local IRON, IRON_LIGHT = { 0.2, 0.21, 0.24 }, { 0.36, 0.37, 0.41 }

local function plain(color: Shapes.Color): Paint
	return function()
		return color
	end
end

-- Darker at the bottom, as if the light came from above.
local function shaded(low: number, high: number): Paint
	return function(y)
		return Shapes.mix(SHADE, WHITE, (y - low) / (high - low))
	end
end

local function bark(top: number): Paint
	return function(y, _, angle)
		local groove = math.sin(angle * 6 + y * 0.4) * 0.5 + 0.5
		return Shapes.mix(BARK_DARK, BARK, 0.35 * groove + 0.65 * math.min(1, y / top + 0.3))
	end
end

-- { x, y, z, width, height, seed } for each puff of leaves.
local function leaves(puffs: { { number } }): Shapes.Mesh
	local parts = {}
	local low, high = math.huge, -math.huge
	for _, puff in puffs do
		low = math.min(low, puff[2] - puff[5])
		high = math.max(high, puff[2] + puff[5])
	end
	for _, puff in puffs do
		local size = { puff[4], puff[5], puff[4] }
		local paint: Paint = function(y)
			return Shapes.mix(SHADE, WHITE, (y + puff[2] - low) / (high - low))
		end
		table.insert(parts, Shapes.move(Shapes.blob(size, puff[6], 0.12, 6, 10, paint), { puff[1], puff[2], puff[3] }))
	end
	return Shapes.join(parts)
end

local function trunk(height: number, width: number, lean: number): Shapes.Mesh
	local path = {}
	for step = 0, 5 do
		local up = 1 - step / 5
		-- Wide roots at the bottom, a soft bend on the way up.
		local radius = width * (0.62 + 0.38 * (1 - up)) * (if up < 0.15 then 1.55 else 1)
		table.insert(path, { math.sin(up * 2.4) * lean, height * up, math.cos(up * 2) * lean * 0.4, radius })
	end
	return Shapes.tube(path, 9, bark(height))
end

local function pine(): Shapes.Mesh
	local parts = {}
	for step = 0, 3 do
		local width, base = 6 - step * 1.25, 3.6 + step * 2.7
		local skirt = Shapes.surface(4, 14, function(ring, angle)
			-- The edge hangs in points, like loaded branches.
			local point = if ring > 0.7 then math.cos(angle * 7) * 0.1 else 0
			local radius = width * ring ^ 0.85 * (1 + point)
			return math.cos(angle) * radius, base + 4.2 * (1 - ring) - point * 3, math.sin(angle) * radius
		end, shaded(2, 15))
		local under = Shapes.surface(1, 14, function(ring, angle)
			local radius = width * (1 - ring) * (1 + math.cos(angle * 7) * 0.1 * (1 - ring))
			local y = base - math.cos(angle * 7) * 0.3 * (1 - ring) + ring * 0.9
			return math.cos(angle) * radius, y, math.sin(angle) * radius
		end, plain({ 0.5, 0.55, 0.6 }))
		table.insert(parts, skirt)
		table.insert(parts, under)
	end
	return Shapes.join(parts)
end

local function bareTree(): Shapes.Mesh
	local parts = { trunk(13, 1.25, 1.1) }
	for step = 1, 5 do
		local turn, length = step * 2.2, 5.5 - step * 0.5
		local path = { { 0, length, 0.8, 0.08 }, { 0, length * 0.55, 0.15, 0.24 }, { 0, 0, 0, 0.42 } }
		local limb = Shapes.tube(path, 6, bark(length))
		table.insert(parts, Shapes.move(limb, { 0.7, 5.5 + step * 1.4, 0 }, 0.95, turn))
	end
	return Shapes.join(parts)
end

local function mushroomCap(outline: { { number } }): Shapes.Mesh
	local top = outline[1][2]
	return Shapes.lathe(outline, 20, function(y, ring)
		return Shapes.mix({ 0.7, 0.66, 0.68 }, WHITE, (y - 2) / (top - 2) + (if ring > 0.8 then -0.3 else 0.25))
	end)
end

local function gills(color: Shapes.Color, stripe: Shapes.Color): Shapes.Mesh
	return Shapes.surface(3, 32, function(ring, angle)
		local ridge = if ring > 0 and ring < 1 then math.cos(angle * 16) * 0.05 else 0
		local radius = 1.22 * (1 - ring)
		return math.cos(angle) * radius, 2.06 + ring * 0.12 + ridge, math.sin(angle) * radius
	end, function(_, _, angle)
		return if math.floor(angle / math.pi * 8 + 0.01) % 2 == 0 then color else stripe
	end)
end

local function awning(stripe: Shapes.Color): Shapes.Mesh
	local cream = { 0.97, 0.92, 0.82 }
	local parts = {}
	for step = 0, 5 do
		local x = -5 + step * 2
		-- One cloth strip that sags a little and ends in a rounded flap.
		local strip = Shapes.surface(6, 8, function(ring, angle)
			local across, thick = math.cos(angle) * 1.02, math.sin(angle) * 0.1
			local along = -4 + ring * 8
			local drop = if ring > 0.85 then (1 - (across / 1.02) ^ 2) * 0.9 + 0.5 else 0
			return x + 1 + across, 1.6 - ring * 1.5 - math.sin(ring * math.pi) * 0.35 + thick - drop, along
		end, plain(if step % 2 == 0 then stripe else cream))
		table.insert(parts, strip)
	end
	return Shapes.join(parts)
end

local function cauldron(): Shapes.Mesh
	local paint: Paint = function(y)
		return Shapes.mix(IRON, IRON_LIGHT, y / 6)
	end
	local pot = Shapes.lathe({
		{ 2.2, 5.1 },
		{ 2.5, 5.9 },
		{ 2.95, 6 },
		{ 3, 5.6 },
		{ 2.6, 5.2 },
		{ 3.1, 4 },
		{ 3.3, 2.8 },
		{ 2.8, 1.5 },
		{ 1.6, 0.8 },
		{ 0, 0.7 },
	}, 22, paint)
	local parts = { pot }
	for step = 0, 2 do
		local leg = Shapes.lathe({ { 0.35, 1.6 }, { 0.3, 0.6 }, { 0.45, 0 }, { 0, 0 } }, 7, paint)
		local turn = step / 3 * math.pi * 2
		table.insert(parts, Shapes.move(leg, { math.cos(turn) * 2, 0, math.sin(turn) * 2 }))
	end
	return Shapes.join(parts)
end

local function barrel(): Shapes.Mesh
	return Shapes.lathe(
		{ { 0, 3 }, { 0.95, 3 }, { 1.05, 2.9 }, { 1.22, 2.3 }, { 1.3, 1.5 }, { 1.22, 0.7 }, { 1.05, 0.05 }, { 0, 0 } },
		14,
		function(y)
			local isHoop = math.abs(y - 2.3) < 0.1 or math.abs(y - 0.7) < 0.1
			return if isHoop then IRON_LIGHT else { 0.62, 0.44, 0.29 }
		end
	)
end

local function lantern(): Shapes.Mesh
	return Shapes.lathe(
		{
			{ 0, 1.6 },
			{ 0.15, 1.5 },
			{ 0.55, 1.2 },
			{ 0.5, 1.15 },
			{ 0.55, 0.7 },
			{ 0.5, 0.25 },
			{ 0.55, 0.2 },
			{ 0, 0 },
		},
		10,
		function(y)
			return if y > 1.12 or y < 0.22 then IRON else { 1, 0.84, 0.5 }
		end
	)
end

local function roof(): Shapes.Mesh
	return Shapes.surface(6, 18, function(ring, angle)
		local radius = 9.6 * ring ^ 1.25
		local wave = if ring > 0.95 then math.cos(angle * 9) * 0.25 else 0
		return math.cos(angle) * radius, 11 * (1 - ring) + wave, math.sin(angle) * radius
	end, function(_, ring, angle)
		local tile = (math.floor(ring * 6) + math.floor(angle * 3)) % 2
		return if tile == 0 then { 0.72, 0.32, 0.26 } else { 0.64, 0.27, 0.23 }
	end)
end

-- The face of the prize wheel. Every slice is exactly as wide as its odds.
local function wheelFace(): Shapes.Mesh
	local slices = {}
	local start = 0
	for _, tier in Rides.TIERS do
		if tier.odds > 0 then
			local color = { tier.color[1] / 255, tier.color[2] / 255, tier.color[3] / 255 }
			local steps = math.max(1, math.ceil(tier.odds / 3))
			local slice: Shapes.Mesh = { points = { { 0, 0, 0.3 } }, colors = { color }, faces = {} }
			for step = 0, steps do
				-- Clockwise from the right, seen from the front.
				local angle = (start + tier.odds * step / steps) / 100 * math.pi * 2
				table.insert(slice.points, { math.cos(angle) * 4, -math.sin(angle) * 4, 0.3 })
				table.insert(slice.colors, color)
				if step > 0 then
					table.insert(slice.faces, { 1, step + 2, step + 1 })
				end
			end
			table.insert(slices, slice)
			start += tier.odds
		end
	end
	-- A round wooden back, tipped up to face the front.
	local back = Shapes.lathe(
		{ { 4, 0.2 }, { 4.05, 0.42 }, { 4.4, 0.42 }, { 4.5, 0.2 }, { 4.4, -0.3 }, { 0, -0.3 } },
		40,
		plain(BARK)
	)
	local hub = Shapes.lathe({ { 0, 0.75 }, { 0.4, 0.7 }, { 0.6, 0.5 }, { 0.62, 0.3 } }, 16, plain({ 0.95, 0.78, 0.4 }))
	table.insert(slices, Shapes.move(back, { 0, 0, 0 }, math.pi / 2))
	table.insert(slices, Shapes.move(hub, { 0, 0, 0 }, math.pi / 2))
	return Shapes.join(slices)
end

-- Every design, built from the numbers above. Sizes are in studs, with the bottom at height 0.
local Designs: { [string]: () -> Shapes.Mesh } = {
	trunk = function()
		return trunk(11, 1.15, 0.7)
	end,
	birchTrunk = function()
		return Shapes.tube(
			{ { 0.5, 13, 0, 0.35 }, { 0.6, 9, 0.2, 0.5 }, { 0.3, 5, 0.1, 0.6 }, { 0, 1, 0, 0.7 }, { 0, 0, 0, 1.05 } },
			8,
			function(y, _, angle)
				return if math.sin(y * 3.1 + angle * 2) > 0.75 then { 0.3, 0.28, 0.27 } else { 0.93, 0.9, 0.85 }
			end
		)
	end,
	leavesA = function()
		return leaves({
			{ 0, 13.6, 0, 5, 3.9, 1 },
			{ 3.4, 11.4, 1, 3.7, 2.9, 2 },
			{ -3, 11.8, 1.8, 3.8, 3, 3 },
			{ -0.6, 11.2, -3.2, 3.9, 2.9, 4 },
		})
	end,
	leavesB = function()
		return leaves({
			{ 0.6, 14.8, 0.3, 4.2, 3.5, 5 },
			{ -2.4, 12, -1.4, 4, 3.2, 6 },
			{ 2.7, 11.6, -1.2, 3.7, 2.9, 7 },
			{ 0.2, 11, 2.9, 3.9, 2.8, 8 },
		})
	end,
	birchLeaves = function()
		return leaves({
			{ 0.5, 15.6, 0, 3.2, 3.6, 9 },
			{ -1.5, 12.6, 1, 2.9, 2.7, 10 },
			{ 2.3, 12.4, -0.7, 2.8, 2.6, 11 },
		})
	end,
	pine = pine,
	bareTree = bareTree,
	bush = function()
		return leaves({
			{ 0, 0.9, 0, 1.5, 1.2, 12 },
			{ 1.2, 0.6, 0.4, 1.1, 0.8, 13 },
			{ -1.1, 0.6, -0.4, 1.2, 0.9, 14 },
		})
	end,
	rock = function()
		return Shapes.blob({ 1, 0.72, 0.85 }, 21, 0.24, 5, 8, shaded(-0.7, 0.6))
	end,
	stem = function()
		return Shapes.lathe(
			{ { 0.3, 2.3 }, { 0.32, 1.7 }, { 0.36, 1 }, { 0.46, 0.45 }, { 0.5, 0.12 }, { 0.36, 0 }, { 0, 0 } },
			12,
			shaded(-1, 2.3)
		)
	end,
	capRound = function()
		return mushroomCap({
			{ 0, 3.3 },
			{ 0.45, 3.25 },
			{ 0.85, 3.09 },
			{ 1.15, 2.87 },
			{ 1.35, 2.56 },
			{ 1.42, 2.28 },
			{ 1.36, 2.08 },
			{ 1.2, 2.04 },
		})
	end,
	capFlat = function()
		return mushroomCap({
			{ 0, 2.56 },
			{ 0.6, 2.55 },
			{ 1.15, 2.53 },
			{ 1.55, 2.44 },
			{ 1.68, 2.27 },
			{ 1.58, 2.11 },
			{ 1.2, 2.04 },
		})
	end,
	capPointed = function()
		return mushroomCap({
			{ 0, 4.65 },
			{ 0.14, 4.4 },
			{ 0.42, 3.86 },
			{ 0.78, 3.27 },
			{ 1.12, 2.7 },
			{ 1.32, 2.3 },
			{ 1.3, 2.1 },
			{ 1.2, 2.04 },
		})
	end,
	gillsPale = function()
		return gills({ 0.93, 0.86, 0.75 }, { 0.86, 0.78, 0.67 })
	end,
	gillsDark = function()
		return gills({ 0.26, 0.19, 0.19 }, { 0.19, 0.14, 0.15 })
	end,
	gillsStriped = function()
		return gills({ 0.95, 0.89, 0.78 }, { 0.24, 0.17, 0.18 })
	end,
	awningRed = function()
		return awning({ 0.78, 0.33, 0.28 })
	end,
	awningBlue = function()
		return awning({ 0.27, 0.5, 0.6 })
	end,
	cauldron = cauldron,
	barrel = barrel,
	lantern = lantern,
	roof = roof,
	wheelFace = wheelFace,
}

return Designs
