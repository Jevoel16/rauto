-- Builds 3D shapes from numbers, as plain lists of points and triangles.
export type Point = { number }
export type Color = { number }
export type Mesh = { points: { Point }, colors: { Color }, faces: { { number } } }

local Shapes = {}

local FULL = math.pi * 2

-- Smooth bumps between -1 and 1 that repeat around a circle.
function Shapes.bumps(seed: number, angle: number, height: number): number
	return (
		math.sin(angle * 2 + seed * 1.7 + height * 2.1)
		+ math.sin(angle * 3 - seed * 2.3 + height * 3.3)
		+ math.sin(angle * 5 + seed * 0.9 - height * 4.7) * 0.5
	) / 2.5
end

function Shapes.mix(a: Color, b: Color, amount: number): Color
	local t = math.clamp(amount, 0, 1)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

-- A closed skin made of rings, from the top ring down.
function Shapes.surface(
	rings: number,
	sides: number,
	place: (ring: number, angle: number) -> (number, number, number),
	paint: (y: number, ring: number, angle: number) -> Color
): Mesh
	local mesh: Mesh = { points = {}, colors = {}, faces = {} }
	for ring = 0, rings do
		for side = 0, sides - 1 do
			local angle = side / sides * FULL
			local x, y, z = place(ring / rings, angle)
			table.insert(mesh.points, { x, y, z })
			table.insert(mesh.colors, paint(y, ring / rings, angle))
		end
	end
	for ring = 0, rings - 1 do
		for side = 0, sides - 1 do
			local a, b = ring * sides + side + 1, ring * sides + (side + 1) % sides + 1
			local c, d = a + sides, b + sides
			table.insert(mesh.faces, { a, b, c })
			table.insert(mesh.faces, { b, d, c })
		end
	end
	return mesh
end

-- Spins an outline around the middle, like clay on a wheel. The outline is { radius, height } from the top down.
function Shapes.lathe(outline: { { number } }, sides: number, paint: (number, number, number) -> Color): Mesh
	local rings = #outline - 1
	return Shapes.surface(rings, sides, function(ring, angle)
		local step = outline[math.round(ring * rings) + 1]
		return math.cos(angle) * step[1], step[2], math.sin(angle) * step[1]
	end, paint)
end

-- A lumpy ball.
function Shapes.blob(
	size: Point,
	seed: number,
	rough: number,
	rings: number,
	sides: number,
	paint: (number, number, number) -> Color
): Mesh
	return Shapes.surface(rings, sides, function(ring, angle)
		local tilt = ring * math.pi
		local radius = 1 + Shapes.bumps(seed, angle, tilt) * rough * math.sin(tilt)
		local flat = math.sin(tilt) * radius
		return math.cos(angle) * flat * size[1], math.cos(tilt) * size[2], math.sin(angle) * flat * size[3]
	end, paint)
end

-- A tube that bends through a list of { x, y, z, radius }, from the top down.
function Shapes.tube(path: { Point }, sides: number, paint: (number, number, number) -> Color): Mesh
	local steps = #path - 1
	return Shapes.surface(steps, sides, function(ring, angle)
		local step = path[math.round(ring * steps) + 1]
		return step[1] + math.cos(angle) * step[4], step[2], step[3] + math.sin(angle) * step[4]
	end, paint)
end

-- Tilts around x, then turns around y, then moves.
function Shapes.move(mesh: Mesh, at: Point, tilt: number?, turn: number?): Mesh
	local ct, st = math.cos(tilt or 0), math.sin(tilt or 0)
	local cy, sy = math.cos(turn or 0), math.sin(turn or 0)
	local points = {}
	for index, point in mesh.points do
		local x, y, z = point[1], point[2] * ct - point[3] * st, point[2] * st + point[3] * ct
		points[index] = { x * cy + z * sy + at[1], y + at[2], -x * sy + z * cy + at[3] }
	end
	return { points = points, colors = mesh.colors, faces = mesh.faces }
end

function Shapes.join(meshes: { Mesh }): Mesh
	local all: Mesh = { points = {}, colors = {}, faces = {} }
	for _, mesh in meshes do
		local offset = #all.points
		table.move(mesh.points, 1, #mesh.points, offset + 1, all.points)
		table.move(mesh.colors, 1, #mesh.colors, offset + 1, all.colors)
		for _, face in mesh.faces do
			table.insert(all.faces, { face[1] + offset, face[2] + offset, face[3] + offset })
		end
	end
	return all
end

-- The middle and the size of the box around a mesh.
function Shapes.bounds(mesh: Mesh): (Point, Point)
	local low, high = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
	for _, point in mesh.points do
		for axis = 1, 3 do
			low[axis] = math.min(low[axis], point[axis])
			high[axis] = math.max(high[axis], point[axis])
		end
	end
	local middle, size = {}, {}
	for axis = 1, 3 do
		middle[axis] = (low[axis] + high[axis]) / 2
		size[axis] = high[axis] - low[axis]
	end
	return middle, size
end

return Shapes
