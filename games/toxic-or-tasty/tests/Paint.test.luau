local Paint = require("../src/shared/Paint")

local function alphas(picture: Paint.Picture): (number, number)
	local least, most = 255, 0
	for at = 3, buffer.len(picture.pixels) - 1, 4 do
		local alpha = buffer.readu8(picture.pixels, at)
		least, most = math.min(least, alpha), math.max(most, alpha)
	end
	return least, most
end

for _, name in { "board", "plank", "moss", "sprig" } do
	local picture = (Paint :: any)[name]()
	assert(buffer.len(picture.pixels) == picture.size ^ 2 * 4, `{name} fills its size`)
	local least, most = alphas(picture)
	assert(most > least, `{name} isn't one flat colour`)
	assert(
		buffer.tostring((Paint :: any)[name]().pixels) == buffer.tostring(picture.pixels),
		`{name} is the same each time`
	)
end

local _, strongest = alphas(Paint.plank())
assert(strongest < 80, `the grain over button text stays faint ({strongest})`)

-- Neighbours across the edge of a tile are as close as neighbours inside it.
local function gap(picture: Paint.Picture, first: number, second: number): number
	local total = 0
	for y = 0, picture.size - 1 do
		local a = buffer.readu8(picture.pixels, (y * picture.size + first) * 4 + 3)
		local b = buffer.readu8(picture.pixels, (y * picture.size + second) * 4 + 3)
		total += math.abs(a - b)
	end
	return total / picture.size
end
local plank = Paint.plank()
assert(gap(plank, 127, 0) < gap(plank, 63, 64) + 3, "tiles join without a seam")
