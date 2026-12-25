-- Paints small textures from numbers, the way Shapes builds models. Four bytes a pixel: red, green, blue, alpha.
export type Picture = { size: number, pixels: buffer }
type Shade = (x: number, y: number) -> (number, number, number, number)

local Paint = {}

-- A steady "random" number from 0 to 1 for each grid point.
local function hash(x: number, y: number): number
	local value = math.sin(x * 127.1 + y * 311.7) * 43_758.5453
	return value - math.floor(value)
end

local function smooth(amount: number): number
	return amount * amount * (3 - 2 * amount)
end

-- Soft noise that repeats after `across` and `down` cells, so tiles join without a seam.
local function noise(x: number, y: number, across: number, down: number): number
	local left, top = math.floor(x), math.floor(y)
	local tx, ty = smooth(x - left), smooth(y - top)
	local x0, x1 = left % across, (left + 1) % across
	local y0, y1 = top % down, (top + 1) % down
	local upper = hash(x0, y0) * (1 - tx) + hash(x1, y0) * tx
	local lower = hash(x0, y1) * (1 - tx) + hash(x1, y1) * tx
	return upper * (1 - ty) + lower * ty
end

local function paint(size: number, shade: Shade): Picture
	local pixels = buffer.create(size * size * 4)
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local red, green, blue, alpha = shade(x, y)
			local at = (y * size + x) * 4
			buffer.writeu8(pixels, at, red)
			buffer.writeu8(pixels, at + 1, green)
			buffer.writeu8(pixels, at + 2, blue)
			buffer.writeu8(pixels, at + 3, math.clamp(math.round(alpha), 0, 255))
		end
	end
	return { size = size, pixels = pixels }
end

local BOARD = 256
local PLANK = 64

-- Planks for panels: see-through dark grain, gaps between planks and one knot in each.
function Paint.board(): Picture
	return paint(BOARD, function(x, y)
		local row, inRow = y // PLANK, y % PLANK
		if inRow < 2 then
			return 0, 0, 0, 130
		elseif inRow == 2 then
			return 255, 226, 180, 34
		end
		local knotX, knotY = 40 + hash(row, 7) * 176, 22 + hash(row, 3) * 20
		local away = math.sqrt(((x - knotX) / 2.4) ^ 2 + (inRow - knotY) ^ 2)
		local bend = 9 * math.exp(-away / 9)
		local grain = noise(x / 32, (y + bend) / 4, BOARD // 32, BOARD // 4)
		local line = noise(x / 64, (y + bend) / 2, BOARD // 64, BOARD // 2)
		local knot = if away < 5 then 70 * (1 - away / 5) else 0
		return 0, 0, 0, 40 * grain + 80 * line ^ 3 + knot
	end)
end

-- Fine grain for buttons. It lies over their text, so it has to stay faint.
function Paint.plank(): Picture
	return paint(128, function(x, y)
		local line = noise(x / 32, y / 2, 4, 64)
		local grain = noise(x / 64, y / 8, 2, 16)
		return 74, 44, 16, 52 * line ^ 2 + 18 * grain
	end)
end

-- Soft green clumps for the cards inside a panel.
function Paint.moss(): Picture
	return paint(128, function(x, y)
		local clump = noise(x / 16, y / 16, 8, 8)
		local tuft = noise(x / 3.2, y / 4, 40, 32)
		local value = clump * 0.5 + tuft * 0.5
		if value > 0.5 then
			return 176, 214, 120, (value - 0.5) * 90
		end
		return 0, 0, 0, (0.5 - value) * 150
	end)
end

type Layer = { x: number, y: number, long: number, wide: number, turn: number, color: { number } }

-- A sprig for the corner of a panel: leaves behind a small mushroom.
local SPRIG: { Layer } = {
	{ x = 24, y = 60, long = 24, wide = 10, turn = 2.6, color = { 84, 132, 62 } },
	{ x = 70, y = 64, long = 24, wide = 10, turn = 0.5, color = { 104, 154, 72 } },
	{ x = 44, y = 76, long = 20, wide = 9, turn = 1.8, color = { 66, 108, 54 } },
}
local EDGE = { 44, 32, 24 }

local function mix(under: { number }, over: { number }, amount: number): { number }
	return {
		under[1] + (over[1] - under[1]) * amount,
		under[2] + (over[2] - under[2]) * amount,
		under[3] + (over[3] - under[3]) * amount,
	}
end

function Paint.sprig(): Picture
	return paint(96, function(x, y)
		local color, alpha = EDGE, 0
		-- `depth` is how far inside a shape the pixel is, in pixels. The outer 2.5 are the outline.
		local function add(depth: number, fill: { number })
			local cover = math.clamp(depth + 0.5, 0, 1)
			if cover > 0 then
				color = mix(color, mix(EDGE, fill, math.clamp(depth - 2, 0, 1)), cover)
				alpha = math.max(alpha, cover)
			end
		end
		for _, leaf in SPRIG do
			local dx, dy = x - leaf.x, y - leaf.y
			local along = dx * math.cos(leaf.turn) + dy * math.sin(leaf.turn)
			local side = math.abs(dy * math.cos(leaf.turn) - dx * math.sin(leaf.turn))
			local reach = 1 - (along / leaf.long) ^ 2
			if reach > 0 then
				local vein = if side < 1 then mix(leaf.color, EDGE, 0.4) else leaf.color
				add(leaf.wide * reach - side, vein)
			end
		end
		local stem = 7 - math.abs(x - 48) - (if y > 72 then (y - 72) else 0)
		if y > 40 then
			add(stem, { 246, 236, 212 })
		end
		local capX, capY = (x - 48) / 27, (y - 44) / 30
		if y <= 46 then
			local depth = math.min((1 - math.sqrt(capX ^ 2 + capY ^ 2)) * 27, 46 - y)
			local isSpot = (x - 38) ^ 2 + (y - 32) ^ 2 < 22
				or (x - 56) ^ 2 + (y - 27) ^ 2 < 16
				or (x - 62) ^ 2 + (y - 39) ^ 2 < 10
			add(depth, if isSpot then { 255, 238, 202 } else { 222, 138, 52 })
		end
		return math.round(color[1]), math.round(color[2]), math.round(color[3]), alpha * 255
	end)
end

return Paint
