local Designs = require("../src/shared/Designs")
local Shapes = require("../src/shared/Shapes")

local count = 0
for name, design in Designs do
	count += 1
	local mesh = design()
	assert(#mesh.points == #mesh.colors, `{name}: every point has a colour`)
	assert(#mesh.faces > 0 and #mesh.faces < 3_000, `{name} has {#mesh.faces} triangles, too many for a phone`)
	for _, point in mesh.points do
		for axis = 1, 3 do
			assert(point[axis] == point[axis] and math.abs(point[axis]) < 100, `{name} has a broken point`)
		end
	end
	for _, color in mesh.colors do
		for part = 1, 3 do
			assert(color[part] >= 0 and color[part] <= 1, `{name} has a colour out of range`)
		end
	end
	for _, face in mesh.faces do
		assert(mesh.points[face[1]] and mesh.points[face[2]] and mesh.points[face[3]], `{name} has a loose triangle`)
	end
end
assert(count >= 20, "all designs were built")

local ball = Shapes.blob({ 2, 1, 2 }, 1, 0, 8, 16, function()
	return { 1, 1, 1 }
end)
local middle, size = Shapes.bounds(ball)
assert(math.abs(size[1] - 4) < 1e-6 and math.abs(size[2] - 2) < 1e-6, "a ball has the size asked for")
assert(math.abs(middle[2]) < 1e-6, "and sits around the middle")
-- Seen from outside, the corners of each triangle go counterclockwise.
local out = 0
for _, face in ball.faces do
	local a, b, c = ball.points[face[1]], ball.points[face[2]], ball.points[face[3]]
	local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
	local dot = (uy * vz - uz * vy) * a[1] + (uz * vx - ux * vz) * a[2] + (ux * vy - uy * vx) * a[3]
	if dot > -1e-9 then
		out += 1
	end
end
assert(out == #ball.faces, "every triangle faces outward")
local moved = Shapes.move(ball, { 0, 10, 0 })
assert(math.abs(Shapes.bounds(moved)[2] - 10) < 1e-6, "moves")
assert(#Shapes.join({ ball, moved }).faces == #ball.faces * 2, "joins")
