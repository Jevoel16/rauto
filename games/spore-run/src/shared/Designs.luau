local Chests = require("./Chests")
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

-- A cushion of stalks that lean out, green below and full of small flowers above.
local function heather(): Shapes.Mesh
	local green, flower = { 0.34, 0.46, 0.27 }, { 0.72, 0.42, 0.74 }
	local paint: Paint = function(y)
		return Shapes.mix(green, flower, (y - 0.55) * 2.2)
	end
	local parts = { Shapes.blob({ 1.25, 0.7, 1.25 }, 41, 0.1, 4, 8, plain(green)) }
	for step = 1, 15 do
		-- Spread evenly, like the seeds of a sunflower.
		local turn, out = step * 2.4, math.sqrt(step / 15)
		local x, z, height = math.cos(turn) * out, math.sin(turn) * out, 2.1 - out * 0.7 + step % 3 * 0.16
		table.insert(
			parts,
			Shapes.tube({
				{ x * 1.5, height, z * 1.5, 0.04 },
				{ x * 1.4, height * 0.8, z * 1.4, 0.2 },
				{ x * 1.15, height * 0.5, z * 1.15, 0.24 },
				{ x * 0.8, 0.1, z * 0.8, 0.1 },
			}, 5, paint)
		)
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
		-- Two rings at each edge of a hoop, or its colour would run into the wood.
		{
			{ 0, 3 },
			{ 0.95, 3 },
			{ 1.05, 2.9 },
			{ 1.17, 2.46 },
			{ 1.23, 2.44 },
			{ 1.25, 2.16 },
			{ 1.21, 2.14 },
			{ 1.3, 1.5 },
			{ 1.21, 0.86 },
			{ 1.25, 0.84 },
			{ 1.23, 0.56 },
			{ 1.17, 0.54 },
			{ 1.05, 0.05 },
			{ 0, 0 },
		},
		14,
		function(y)
			return if (y > 2.15 and y < 2.45) or (y > 0.55 and y < 0.85) then BARK_DARK else { 0.62, 0.44, 0.29 }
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

-- An iron cage with a pointed hat. What glows inside is a part of its own.
local function lampFrame(): Shapes.Mesh
	local iron = plain({ 0.29, 0.25, 0.28 })
	local light = plain({ 0.42, 0.36, 0.38 })
	local hat = { { 0, 1.8 }, { 0.1, 1.76 }, { 0.12, 1.6 }, { 0.3, 1.4 }, { 0.68, 1.24 }, { 0.68, 1.14 }, { 0, 1.14 } }
	local foot = { { 0, 0.26 }, { 0.54, 0.26 }, { 0.6, 0.18 }, { 0.6, 0.08 }, { 0.42, 0 }, { 0, 0 } }
	local parts = { Shapes.lathe(hat, 8, iron), Shapes.lathe(foot, 8, light) }
	for step = 0, 3 do
		local turn = step / 4 * math.pi * 2 + math.pi / 4
		local x, z = math.cos(turn) * 0.46, math.sin(turn) * 0.46
		table.insert(parts, Shapes.tube({ { x, 1.2, z, 0.055 }, { x, 0.2, z, 0.055 } }, 5, iron))
	end
	return Shapes.join(parts)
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

-- A soft box with rounded corners. The outline is { scale, height } from the top down.
local function box(outline: { { number } }, width: number, depth: number, paint: Paint, sides: number?): Shapes.Mesh
	return Shapes.surface(#outline - 1, sides or 28, function(ring, angle)
		local step = outline[math.round(ring * (#outline - 1)) + 1]
		local x, z = math.cos(angle), math.sin(angle)
		-- A power below 1 pushes a circle out toward the corners.
		x, z = math.sign(x) * math.abs(x) ^ 0.35, math.sign(z) * math.abs(z) ^ 0.35
		return x * step[1] * width / 2, step[2], z * step[1] * depth / 2
	end, paint)
end

local function planks(y: number, _: number, _: number): Shapes.Color
	return if (y * 2.2) % 1 < 0.14 then SHADE else WHITE
end

local CHEST_BODY =
	{ { 0, 1.6 }, { 1, 1.6 }, { 1, 1.2 }, { 1, 0.8 }, { 0.98, 0.4 }, { 0.94, 0.1 }, { 0.86, 0 }, { 0, 0 } }
local CHEST_LID = {
	{ 0, 1.1 },
	{ 0.42, 1.06 },
	{ 0.72, 0.9 },
	{ 0.92, 0.6 },
	{ 1, 0.28 },
	{ 1.02, 0 },
	{ 0.96, -0.04 },
	{ 0, -0.04 },
}

-- Metal straps just outside the wood, and a round lock.
local function straps(outline: { { number } }, lock: number): Shapes.Mesh
	local parts = { Shapes.move(Shapes.blob({ 0.3, 0.32, 0.16 }, 1, 0, 6, 10, shaded(-0.3, 0.3)), { 0, lock, 1.04 }) }
	for _, x in { -0.95, 0.95 } do
		table.insert(parts, Shapes.move(box(outline, 0.34, 2.12, shaded(-0.4, 1.6)), { x, 0.02, 0 }))
	end
	return Shapes.join(parts)
end

-- A flat star that faces the front.
local function star(): Shapes.Mesh
	local mesh = Shapes.surface(3, 10, function(ring, angle)
		local edge = if ring > 0.1 and ring < 0.9 then 1 else 0
		local radius = if math.round(angle / math.pi * 5) % 2 == 0 then 0.5 else 0.25
		local y = if ring < 0.1 then 0.16 elseif ring > 0.9 then -0.16 elseif ring < 0.5 then 0.05 else -0.05
		return math.cos(angle) * radius * edge, y, math.sin(angle) * radius * edge
	end, plain(WHITE))
	return Shapes.move(mesh, { 0, 0, 0 }, math.pi / 2)
end

local function hoop(): Shapes.Mesh
	local outline = {}
	for step = 0, 8 do
		local angle = step / 8 * math.pi * 2
		table.insert(outline, { 0.44 + math.sin(angle) * 0.06, math.cos(angle) * 0.06 })
	end
	return Shapes.lathe(outline, 24, plain(WHITE))
end

local function bristles(): Shapes.Mesh
	local outline =
		{ { 0, 0.5 }, { 0.16, 0.5 }, { 0.24, 0.34 }, { 0.42, 0.08 }, { 0.5, -0.2 }, { 0.44, -0.46 }, { 0, -0.38 } }
	return Shapes.surface(#outline - 1, 24, function(ring, angle)
		local step = outline[math.round(ring * (#outline - 1)) + 1]
		local radius = step[1] * (1 + math.cos(angle * 8) * 0.07)
		return math.cos(angle) * radius, step[2], math.sin(angle) * radius
	end, function(y, _, angle)
		return Shapes.mix(SHADE, WHITE, 0.55 + math.cos(angle * 8) * 0.3 + y * 0.3)
	end)
end

-- A soft body along Z, through a list of { z, height, half width, half height } from back to front.
-- It comes out 1 stud big on every side, so its size is set where it is used.
local function loft(keys: { { number } }, sides: number, paint: Paint): Shapes.Mesh
	local steps = (#keys - 1) * 3
	local mesh = Shapes.surface(steps, sides, function(ring, angle)
		local spot = ring * (#keys - 1)
		local index = math.min(math.floor(spot), #keys - 2)
		local t = spot - index
		local before, from = keys[math.max(index, 1)], keys[index + 1]
		local to, after = keys[index + 2], keys[math.min(index + 3, #keys)]
		local now = {}
		for part = 1, 4 do
			-- A curve through every key, instead of straight lines between them.
			local a, b, c, d = before[part], from[part], to[part], after[part]
			now[part] = b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)))
		end
		return math.cos(angle) * math.max(now[3], 0.01), now[1], math.sin(angle) * math.max(now[4], 0.01) - now[2]
	end, paint)
	mesh = Shapes.move(mesh, { 0, 0, 0 }, math.pi / 2)
	local middle, size = Shapes.bounds(mesh)
	for _, point in mesh.points do
		for axis = 1, 3 do
			point[axis] = (point[axis] - middle[axis]) / size[axis]
		end
	end
	return mesh
end

-- Dark along the back and lighter below, with a few streaks like brushed fur.
local function fur(y: number, _: number, angle: number): Shapes.Color
	local streak = math.sin(angle * 11 + y * 5) * 0.12
	return Shapes.mix(SHADE, WHITE, 0.62 + math.sin(angle) * 0.42 + streak)
end

-- One soft wooden board, standing up with its bottom at height 0.
local function board(width: number, height: number, depth: number, at: Shapes.Point, shade: number): Shapes.Mesh
	local soft = math.min(0.12, height / 3)
	local outline = { { 0, height }, { 0.94, height }, { 1, height - soft }, { 1, soft }, { 0.94, 0 }, { 0, 0 } }
	local color = Shapes.mix(BARK_DARK, { 0.68, 0.49, 0.33 }, shade)
	return Shapes.move(box(outline, width, depth, plain(color), 12), at)
end

-- A market counter: uneven boards with a thick top.
local function counter(): Shapes.Mesh
	local parts = { board(9.6, 0.45, 3, { 0, 2.75, 0 }, 1) }
	for step = 0, 6 do
		local shade = 0.62 + (step * 3 % 4) * 0.09
		table.insert(parts, board(1.24, 2.75 - (step * 5 % 3) * 0.05, 0.3, { -3.84 + step * 1.28, 0, 1.05 }, shade))
		table.insert(parts, board(1.24, 2.75, 0.3, { -3.84 + step * 1.28, 0, -1.05 }, shade - 0.1))
	end
	for _, x in { -4.35, 4.35 } do
		table.insert(parts, board(0.35, 2.75, 2.3, { x, 0, 0 }, 0.6))
	end
	return Shapes.join(parts)
end

-- A plastered tower that gets narrower toward the top, with a stone foot and a wooden band under the roof.
local function millTower(): Shapes.Mesh
	return Shapes.lathe(
		{
			{ 0, 26 },
			{ 6.3, 26 },
			{ 6.5, 25.9 },
			{ 6.5, 24.7 },
			{ 6.2, 24.6 },
			{ 6.45, 20 },
			{ 6.75, 14 },
			{ 7.05, 8 },
			{ 7.2, 3.2 },
			{ 7.5, 3.1 },
			{ 7.5, 0 },
			{ 0, 0 },
		},
		28,
		function(y, _, angle)
			if y > 24.65 then
				return BARK
			elseif y < 3.15 then
				return Shapes.mix(
					{ 0.62, 0.58, 0.54 },
					{ 0.72, 0.68, 0.62 },
					math.floor(angle / math.pi * 7 + 0.01) % 2
				)
			end
			return Shapes.mix({ 0.68, 0.59, 0.46 }, { 0.84, 0.75, 0.6 }, y / 20)
		end
	)
end

-- Cream cloth on a wooden frame. The middle of the sail is the origin.
local function millSail(): Shapes.Mesh
	local cloth = { { 0, 6.6 }, { 0.96, 6.6 }, { 1, 6.3 }, { 1, -6.3 }, { 0.96, -6.6 }, { 0, -6.6 } }
	local parts = { box(cloth, 3, 0.14, plain({ 0.88, 0.8, 0.66 }), 12), board(0.5, 15, 0.42, { 0, -7.5, 0 }, 0.35) }
	for step = -3, 3 do
		table.insert(parts, board(3.4, 0.28, 0.32, { 0, step * 2.15 - 0.14, 0 }, 0.5))
	end
	return Shapes.join(parts)
end

local function boot(): Shapes.Mesh
	local leg = Shapes.tube(
		{
			{ 0, 1.5, -0.1, 0.02 },
			{ 0, 1.5, -0.1, 0.4 },
			{ 0, 1.32, -0.1, 0.42 },
			{ 0, 0.8, -0.1, 0.33 },
			{ 0, 0.3, -0.05, 0.38 },
			{ 0, 0.1, 0, 0.36 },
		},
		12,
		function(y)
			return if y > 1.3 then WHITE else { 0.8, 0.76, 0.72 }
		end
	)
	local foot =
		Shapes.move(Shapes.blob({ 0.4, 0.34, 0.68 }, 3, 0, 7, 12, plain({ 0.8, 0.76, 0.72 })), { 0, 0.3, 0.32 })
	local sole = Shapes.move(
		box({ { 0, 0.14 }, { 1, 0.12 }, { 1, 0 }, { 0, 0 } }, 0.86, 1.4, plain({ 0.35, 0.28, 0.25 }), 14),
		{ 0, 0, 0.22 }
	)
	return Shapes.join({ leg, foot, sole })
end

-- A stone tooth that hangs down from 0 to -1, with rings where water ran.
local function stalactite(): Shapes.Mesh
	return Shapes.surface(9, 11, function(ring, angle)
		local bump = 1 + Shapes.bumps(4, angle, ring * 5) * 0.12 + math.sin(ring * 22) * 0.05
		local radius = 0.5 * (1 - ring) ^ 1.35 * bump
		return math.cos(angle) * radius, -ring, math.sin(angle) * radius
	end, function(y)
		return Shapes.mix(WHITE, SHADE, y + 1)
	end)
end

-- Roots that twist around each other, 1 high. A pillar spreads into the floor, the others hang free.
local function roots(strands: number, isPillar: boolean): Shapes.Mesh
	local parts = {}
	for strand = 1, strands do
		local path = {}
		-- Hanging roots end at different heights.
		local length = if isPillar then 1 else 1 - (strand * 3 % strands) / strands * 0.55
		for step = 0, 12 do
			local down = step / 12
			local turn = strand / strands * math.pi * 2 + down * 5.5
			local atTop, atBottom = math.max(0, 0.3 - down) / 0.3, math.max(0, down - 0.7) / 0.3
			local spread = 0.13 + 0.3 * atTop ^ 2 + (if isPillar then 0.34 * atBottom ^ 2 else 0.12 * down)
			local thick = 0.085
				* (1 - 0.6 * (if isPillar then atTop else 0))
				* (1 - 0.85 * (if isPillar then atBottom * 0.7 else down))
			table.insert(path, { math.cos(turn) * spread, 0.5 - down * length, math.sin(turn) * spread, thick })
		end
		table.insert(
			parts,
			Shapes.tube(path, 6, function(y, _, angle)
				return Shapes.mix(BARK_DARK, BARK, 0.55 + math.sin(angle * 2 + y * 24) * 0.35)
			end)
		)
	end
	return Shapes.join(parts)
end

-- The face of the prize wheel. Every slice is exactly as wide as its odds.
local function wheelFace(): Shapes.Mesh
	local slices = {}
	local start = 0
	for _, chest in Chests do
		local color = { chest.color[1] / 255, chest.color[2] / 255, chest.color[3] / 255 }
		local width = chest.odds / 1_000_000
		local steps = math.max(1, math.ceil(width * 34))
		local slice: Shapes.Mesh = { points = { { 0, 0, 0.3 } }, colors = { color }, faces = {} }
		for step = 0, steps do
			-- Clockwise from the right, seen from the front.
			local angle = (start + width * step / steps) * math.pi * 2
			table.insert(slice.points, { math.cos(angle) * 4, -math.sin(angle) * 4, 0.3 })
			table.insert(slice.colors, color)
			if step > 0 then
				table.insert(slice.faces, { 1, step + 2, step + 1 })
			end
		end
		table.insert(slices, slice)
		start += width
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
	-- Its own two colours, so the stalks stay green when the flowers are tinted a little.
	heather = heather,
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
	lampFrame = lampFrame,
	roof = roof,
	wheelFace = wheelFace,
	-- The board of a sign, 1 wide and 1 high, facing the front.
	signBoard = function()
		local outline = { { 0, 0.5 }, { 0.97, 0.5 }, { 1, 0.35 }, { 1, -0.35 }, { 0.97, -0.5 }, { 0, -0.5 } }
		return Shapes.move(box(outline, 1, 1, plain(WHITE)), { 0, 0, 0 }, math.pi / 2)
	end,
	log = function()
		return Shapes.tube({
			{ 0.1, 0.5, 0, 0.02 },
			{ 0.1, 0.49, 0, 0.42 },
			{ -0.04, 0.1, 0, 0.44 },
			{ 0.03, -0.42, 0, 0.5 },
			{ 0, -0.5, 0, 0.44 },
			{ 0, -0.5, 0, 0.02 },
		}, 10, bark(0.5))
	end,
	chestBody = function()
		return box(CHEST_BODY, 3, 2, planks)
	end,
	chestLid = function()
		return box(CHEST_LID, 3, 2, planks)
	end,
	chestStraps = function()
		return straps(CHEST_BODY, 1.35)
	end,
	lidStraps = function()
		return straps(CHEST_LID, 0.1)
	end,
	-- Parts of the rides, each about 1 stud big so they can be stretched.
	ball = function()
		return Shapes.blob({ 0.5, 0.5, 0.5 }, 1, 0, 8, 14, shaded(-0.5, 0.3))
	end,
	rod = function()
		return Shapes.lathe(
			{ { 0, 0.5 }, { 0.36, 0.48 }, { 0.5, 0.4 }, { 0.46, 0 }, { 0.5, -0.4 }, { 0.36, -0.48 }, { 0, -0.5 } },
			10,
			shaded(-1.2, 0.5)
		)
	end,
	cone = function()
		return Shapes.lathe(
			{ { 0, 0.5 }, { 0.12, 0.3 }, { 0.32, -0.15 }, { 0.46, -0.42 }, { 0.36, -0.5 }, { 0, -0.5 } },
			10,
			shaded(-0.6, 0.4)
		)
	end,
	horn = function()
		return Shapes.tube({
			{ 0, 0.5, -0.45, 0.01 },
			{ 0, 0.3, -0.3, 0.08 },
			{ 0, 0.02, 0, 0.14 },
			{ 0, -0.28, 0.1, 0.18 },
			{ 0, -0.5, 0, 0.2 },
			{ 0, -0.5, 0, 0.01 },
		}, 8, shaded(-0.7, 0.4))
	end,
	leaf = function()
		return Shapes.surface(8, 10, function(ring, angle)
			local width = math.sin(ring * math.pi) ^ 0.8 * (1.15 - ring * 0.3)
			return math.cos(angle) * width * 0.46, 0.5 - ring, math.sin(angle) * width * 0.3
		end, function(_, _, angle)
			return if math.abs(math.cos(angle)) < 0.2 then SHADE else WHITE
		end)
	end,
	crystal = function()
		return Shapes.lathe({ { 0, 0.5 }, { 0.3, 0.2 }, { 0.36, -0.35 }, { 0, -0.5 } }, 6, function(_, _, angle)
			return if math.round(angle / math.pi * 3) % 2 == 0 then WHITE else SHADE
		end)
	end,
	dome = function()
		return Shapes.lathe(
			{ { 0, 0.5 }, { 0.26, 0.44 }, { 0.44, 0.2 }, { 0.5, -0.15 }, { 0.42, -0.4 }, { 0, -0.3 } },
			14,
			shaded(-0.6, 0.3)
		)
	end,
	flame = function()
		return Shapes.tube({
			{ 0.12, 0.5, 0, 0.01 },
			{ 0.04, 0.25, 0, 0.13 },
			{ -0.03, 0, 0, 0.27 },
			{ 0, -0.25, 0, 0.36 },
			{ 0, -0.42, 0, 0.26 },
			{ 0, -0.5, 0, 0.01 },
		}, 10, plain(WHITE))
	end,
	puff = function()
		return leaves({
			{ 0, 0.08, 0, 0.3, 0.3, 31 },
			{ 0.3, -0.06, 0.04, 0.2, 0.2, 32 },
			{ -0.3, -0.08, 0, 0.21, 0.2, 33 },
			{ 0.05, -0.1, 0.22, 0.22, 0.18, 34 },
		})
	end,
	boarBody = function()
		return loft({
			{ 2.35, 0.2, 0.01, 0.01 },
			{ 2.2, 0.18, 0.55, 0.6 },
			{ 1.6, 0.1, 1.06, 1.1 },
			{ 0.6, -0.05, 1.2, 1.18 },
			{ -0.5, 0.08, 1.3, 1.36 },
			{ -1.4, 0.3, 1.2, 1.4 },
			{ -2.1, 0.24, 0.9, 1.1 },
			{ -2.65, 0.12, 0.5, 0.7 },
			{ -2.75, 0.12, 0.01, 0.01 },
		}, 18, fur)
	end,
	boarHead = function()
		return loft({
			{ 0.95, 0.1, 0.01, 0.01 },
			{ 0.8, 0.1, 0.72, 0.75 },
			{ 0.2, 0.1, 1, 0.96 },
			{ -0.4, 0, 0.86, 0.8 },
			{ -0.95, -0.16, 0.56, 0.54 },
			{ -1.5, -0.24, 0.45, 0.41 },
			{ -1.66, -0.24, 0.42, 0.38 },
			{ -1.7, -0.24, 0.01, 0.01 },
		}, 16, fur)
	end,
	boarLeg = function()
		return Shapes.tube(
			{
				{ 0, 0.5, 0, 0.02 },
				{ 0, 0.46, 0, 0.36 },
				{ 0, 0.25, 0.04, 0.46 },
				{ 0, 0.02, 0.08, 0.32 },
				{ 0, -0.2, 0, 0.23 },
				{ 0, -0.31, -0.02, 0.25 },
				{ 0, -0.32, -0.04, 0.3 },
				{ 0, -0.5, -0.08, 0.34 },
				{ 0, -0.5, -0.08, 0.02 },
			},
			12,
			function(y)
				return if y < -0.31 then { 0.24, 0.19, 0.18 } else Shapes.mix(SHADE, WHITE, y + 0.6)
			end
		)
	end,
	-- 1 stud big, so it can be stretched. It gets thinner toward a crooked top.
	standingStone = function()
		return Shapes.surface(6, 9, function(ring, angle)
			local down = math.clamp((ring - 0.12) / 0.76, 0, 1)
			local width = if ring == 0 or ring == 1 then 0 else 0.3 + 0.18 * down
			local radius = width * (1 + Shapes.bumps(5, angle, down * 2) * 0.16)
			local tilt = math.cos(angle) * 0.09 * (1 - down)
			return math.cos(angle) * radius, 0.5 - down - tilt * (if ring == 0 then 0 else 1), math.sin(angle) * radius
		end, shaded(-0.7, 0.4))
	end,
	counter = counter,
	millTower = millTower,
	millSail = millSail,
	boot = boot,
	stalactite = stalactite,
	twistedRoot = function()
		return roots(6, true)
	end,
	hangingRoot = function()
		return roots(5, false)
	end,
	basketBowl = function()
		return Shapes.lathe(
			{
				{ 0, 0.28 },
				{ 0.42, 0.3 },
				{ 0.44, 0.5 },
				{ 0.5, 0.5 },
				{ 0.5, 0.38 },
				{ 0.47, 0.1 },
				{ 0.42, -0.2 },
				{ 0.34, -0.5 },
				{ 0, -0.5 },
			},
			20,
			function(y, ring, angle)
				-- Woven: light and dark take turns around and up.
				local weave = (math.floor(angle / math.pi * 10) + math.floor(y * 8)) % 2
				return if ring < 0.2 then { 0.45, 0.42, 0.4 } elseif weave == 0 then WHITE else SHADE
			end
		)
	end,
	bottle = function()
		return Shapes.lathe(
			{
				{ 0, 0.5 },
				{ 0.17, 0.5 },
				{ 0.14, 0.42 },
				{ 0.14, 0.24 },
				{ 0.3, 0.1 },
				{ 0.46, -0.1 },
				{ 0.5, -0.28 },
				{ 0.42, -0.45 },
				{ 0.28, -0.5 },
				{ 0, -0.5 },
			},
			18,
			function(y, _, angle)
				-- A bright streak, like light on glass.
				local shine = if math.abs(angle - 1) < 0.25 and y < 0.05 then 0.25 else 0
				return Shapes.mix(SHADE, WHITE, 0.35 + (0.5 - y) * 0.5 + shine)
			end
		)
	end,
	star = star,
	ring = hoop,
	bristles = bristles,
}

return Designs
