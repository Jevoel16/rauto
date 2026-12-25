local Meshes = require("./Meshes")
local Rides = require("./Rides")

local STRAW = Color3.fromRGB(222, 188, 116)
local SNOUT = Color3.fromRGB(222, 160, 146)
local IVORY = Color3.fromRGB(246, 238, 218)
local INK = Color3.fromRGB(48, 36, 36)
local CREAM = Color3.fromRGB(246, 236, 212)

local RideParts = {}

-- Places are measured from the rider's middle, and forward is -Z.
type Add = (design: string, at: CFrame, scale: Vector3, color: Color3?, name: string?) -> BasePart
type Spots = {
	-- Where the decorations go: behind, on the front, and along the back.
	rear: CFrame,
	front: CFrame,
	back: CFrame,
	side: number,
}

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local extras: { [string]: (Add, Spots, Color3, Color3) -> () } = {}

function extras.leaves(add, spots, trim)
	for step = 0, 4 do
		local at = spots.rear * turn(0, 0, step * 72) * CFrame.new(0, 0.75, -0.8) * turn(50, 0, 0)
		add("leaf", at, Vector3.new(0.7, 1.4, 0.3), trim)
	end
end

function extras.tail(add, spots, trim)
	for step = -1, 1 do
		local at = spots.rear * turn(0, step * 16, 0) * CFrame.new(0, step * step * -0.2, 2.1) * turn(82, 0, 0)
		local ribbon = add("leaf", at, Vector3.new(0.6, 3.8 - math.abs(step), 0.4), trim)
		ribbon.Transparency = 0.25
	end
end

function extras.mud(add, spots, trim)
	for _, spot in { { 1, -0.6, -0.4 }, { -1, -0.9, -1.6 }, { 1, -1, -2.4 }, { -1, -0.4, -0.8 } } do
		local at = spots.rear * CFrame.new(spot[1] * spots.side, spot[2], spot[3])
		add("ball", at, Vector3.new(0.3, 0.8, 0.9), trim)
	end
end

function extras.bundle(add, spots, trim)
	for _, side in { -1, 1 } do
		local at = spots.rear * CFrame.new(side * 0.75, 0.1, 0.1) * turn(-90, 0, side * -16)
		add("bristles", at, Vector3.new(0.9, 1.7, 0.9), trim)
	end
end

function extras.acorns(add, spots, trim, body)
	for _, spot in { { 1, -0.9 }, { -1, -0.9 }, { 1, -1.8 }, { -1, -1.8 } } do
		local at = spots.back * CFrame.new(spot[1] * (spots.side + 0.15), -0.7, spot[2])
		add("ball", at, Vector3.new(0.5, 0.7, 0.5), trim)
		add("dome", at * CFrame.new(0, 0.28, 0), Vector3.new(0.62, 0.4, 0.62), body:Lerp(INK, 0.3))
	end
end

function extras.drops(add, spots, trim)
	for step = 0, 4 do
		local at = spots.front * CFrame.new(0, -0.55 - step % 2 * 0.25, 0.4 + step * 1.1)
		add("flame", at, Vector3.new(0.45, 0.7, 0.45), trim).Material = Enum.Material.Glass
	end
end

function extras.mound(add, spots, trim)
	for step = 0, 2 do
		add("puff", spots.back * CFrame.new(0, 0.1, -step * 0.75), Vector3.new(2.4, 1.3, 1.5), trim)
	end
end

function extras.mushrooms(add, spots, trim)
	for _, spot in { { 0, 0.1, 1 }, { 0.65, -0.7, 0.7 }, { -0.6, -0.5, 0.8 } } do
		local at = spots.back * CFrame.new(spot[1], 0.45 * spot[3], spot[2])
		add("rod", at, Vector3.new(0.35, 1.1, 0.35) * spot[3], IVORY)
		add("dome", at * CFrame.new(0, 0.6 * spot[3], 0), Vector3.new(1.3, 0.8, 1.3) * spot[3], trim)
	end
end

function extras.fins(add, spots, trim)
	for _, side in { -1, 1 } do
		local at = spots.rear * CFrame.new(side * (spots.side + 0.5), 0.2, -0.7) * turn(40, 0, side * -65)
		add("leaf", at, Vector3.new(0.9, 2, 0.3), trim)
	end
end

function extras.spikes(add, spots, trim)
	for step = 0, 5 do
		local at = spots.back * CFrame.new(0, 0.45, 0.7 - step * 0.75) * turn(24, 0, 0)
		add("cone", at, Vector3.new(0.5, 1.4 - math.abs(step - 2) * 0.15, 0.5), trim)
	end
end

function extras.cloud(add, spots)
	add("puff", spots.rear * CFrame.new(0, -0.9, 0), Vector3.new(3.4, 1.9, 2.8), CREAM)
	add("puff", spots.front * CFrame.new(0, -0.9, 1), Vector3.new(2.2, 1.3, 1.8), CREAM)
end

function extras.plates(add, spots, trim)
	for step = 0, 3 do
		local size = 1.6 - math.abs(step - 1.5) * 0.3
		add(
			"leaf",
			spots.back * CFrame.new(0, 0.5, 0.6 - step * 0.9) * turn(12, 90, 0),
			Vector3.new(1.1, size, 0.5),
			trim
		)
	end
end

function extras.star(add, spots, trim)
	add("star", spots.front * CFrame.new(0, 1.1, 0.3), Vector3.new(1.5, 1.5, 1), trim).Material = Enum.Material.Neon
end

function extras.horns(add, spots, trim)
	for _, side in { -1, 1 } do
		local at = spots.front * CFrame.new(side * 0.6, 0.75, 0.5) * turn(0, 0, side * -32)
		add("horn", at, Vector3.new(1.2, 1.7, 1.4), trim)
	end
end

function extras.wings(add, spots, trim)
	for _, side in { -1, 1 } do
		for step = 0, 3 do
			local at = spots.back
				* CFrame.new(side * spots.side * 0.7, -0.1, -0.2)
				* turn(0, side * (6 + step * 17), side * -(50 + step * 14))
				* CFrame.new(0, 1.7 - step * 0.2, 0)
			add("leaf", at, Vector3.new(1.1, 3.4 - step * 0.45, 0.4), trim)
		end
	end
end

function extras.petals(add, spots, trim)
	for step = 0, 7 do
		local at = spots.rear * CFrame.new(0, 0, -0.9) * turn(0, 0, step * 45) * CFrame.new(0, 1.1, 0) * turn(24, 0, 0)
		add("leaf", at, Vector3.new(0.9, 1.5, 0.4), trim)
	end
end

function extras.lantern(add, spots)
	add("lantern", spots.front * CFrame.new(0, -1.5, 0.1), Vector3.one * 0.55, nil).Material = Enum.Material.Neon
end

function extras.halo(add, spots, trim)
	local at = spots.rear * CFrame.new(0, 0.3, 0.2) * turn(90, 0, 0)
	add("ring", at, Vector3.new(3.4, 1.4, 3.4), trim).Material = Enum.Material.Neon
end

function extras.banner(add, spots, trim, body)
	add("rod", spots.back * CFrame.new(0, 1.3, 0.8), Vector3.new(0.18, 3, 0.18), body)
	add("leaf", spots.back * CFrame.new(0, 2.2, 1.7) * turn(90, 0, 90), Vector3.new(1.1, 1.8, 0.3), trim)
end

function extras.crystals(add, spots, trim)
	for _, spot in { { 0, 0, 1.9 }, { 0.5, 24, 1.4 }, { -0.5, -24, 1.4 } } do
		local at = spots.back * CFrame.new(spot[1], 0.5, 0.5) * turn(28, 0, -spot[2])
		add("crystal", at, Vector3.new(0.8, spot[3], 0.8), trim)
	end
end

function extras.flame(add, spots, trim)
	for _, spot in { { 0, 0, 2.4 }, { 0.5, 14, 1.7 }, { -0.5, -14, 1.7 } } do
		local at = spots.rear * CFrame.new(spot[1], 0, 1) * turn(80, spot[2], 0)
		add("flame", at, Vector3.new(1.1, spot[3], 1.1), trim).Material = Enum.Material.Neon
	end
end

local function addBroom(add: Add, body: Color3, trim: Color3): Spots
	local along = turn(-90, 0, 0)
	add("rod", CFrame.new(0, -1.1, -0.6) * along, Vector3.new(0.36, 6.2, 0.36), body, "Handle")
	add("bristles", CFrame.new(0, -1.1, 3.2) * along, Vector3.new(1.7, 2.8, 1.7), STRAW:Lerp(trim, 0.35), "Brush")
	for _, z in { 2.05, 2.4 } do
		add("ring", CFrame.new(0, -1.1, z) * along, Vector3.new(0.85, 1.6, 0.85), trim, "Band")
	end
	return {
		rear = CFrame.new(0, -1.1, 3.2),
		front = CFrame.new(0, -1.1, -3.4),
		back = CFrame.new(0, -0.9, 2.2),
		side = 0.5,
	}
end

local function addBoar(add: Add, body: Color3, trim: Color3): Spots
	add("ball", CFrame.new(0, -2, 0.3), Vector3.new(2.9, 2.6, 4.9), body, "Body")
	add("ball", CFrame.new(0, -1.75, -2.4), Vector3.new(2.1, 2, 2.2), body, "Head")
	add("rod", CFrame.new(0, -2, -3.5) * turn(90, 0, 0), Vector3.new(1, 0.9, 0.85), SNOUT, "Snout")
	for step = 0, 3 do
		local at = CFrame.new(0, -0.75 + step * 0.03, -2.5 + step * 0.65) * turn(20, 0, 0)
		add("cone", at, Vector3.new(0.7, 0.9, 0.9), trim, "Mane")
	end
	add("dome", CFrame.new(0, -0.95, 0.5), Vector3.new(2.3, 0.8, 1.9), trim, "Saddle")
	add("horn", CFrame.new(0, -1.5, 2.8) * turn(-70, 0, 0), Vector3.new(0.6, 1, 1), body, "Tail")
	for _, side in { -1, 1 } do
		add("ball", CFrame.new(side * 0.58, -1.4, -3.2), Vector3.new(0.42, 0.48, 0.3), IVORY, "Eye")
		add("ball", CFrame.new(side * 0.6, -1.42, -3.33), Vector3.new(0.22, 0.28, 0.16), INK, "Pupil")
		add(
			"horn",
			CFrame.new(side * 0.6, -1.85, -3.65) * turn(0, 0, side * -14),
			Vector3.new(0.8, 0.9, 0.7),
			IVORY,
			"Tusk"
		)
		add(
			"leaf",
			CFrame.new(side * 0.8, -0.75, -2.3) * turn(-10, 0, side * -28),
			Vector3.new(0.75, 1, 0.5),
			body,
			"Ear"
		)
		for _, z in { -1.2, 1.7 } do
			add("rod", CFrame.new(side * 0.8, -3.5, z), Vector3.new(0.75, 1.6, 0.75), body:Lerp(INK, 0.18), "Leg")
		end
	end
	return {
		rear = CFrame.new(0, -1.6, 2.4),
		front = CFrame.new(0, -1.2, -3),
		back = CFrame.new(0, -0.8, 1.7),
		side = 1.25,
	}
end

local function color(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

-- Every part is anchored, with the rider's middle at the origin.
function RideParts.build(ride: Rides.Ride): Model
	local model = Instance.new("Model")
	model.Name = "Ride"
	local function add(design: string, at: CFrame, scale: Vector3, tint: Color3?, name: string?): BasePart
		local part = Meshes.piece(design, at, scale, tint)
		part.Name = name or design
		part.Parent = model
		return part
	end
	local body, trim = color(ride.body), color(ride.trim)
	local spots = if ride.kind == "broom" then addBroom(add, body, trim) else addBoar(add, body, trim)
	for _, name in ride.extras do
		extras[name](add, spots, trim, body)
	end
	return model
end

return RideParts
