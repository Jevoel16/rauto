local Meshes = require("./Meshes")

local CREAM = Color3.fromRGB(246, 236, 212)
local WICKER = Color3.fromRGB(206, 158, 96)
local WOOD = Color3.fromRGB(140, 98, 66)
local LEATHER = Color3.fromRGB(134, 78, 50)
local STRAW = Color3.fromRGB(222, 188, 116)
local RED = Color3.fromRGB(214, 82, 70)
local GOLD = Color3.fromRGB(248, 200, 84)
local GLASS = Color3.fromRGB(186, 224, 232)
local GREEN = Color3.fromRGB(132, 206, 116)

-- So a bottle shows which stat it raises. The label next to it always says it too.
local POTIONS = {
	speed = Color3.fromRGB(240, 142, 74),
	jump = Color3.fromRGB(112, 176, 236),
	nose = Color3.fromRGB(190, 132, 222),
}

type Add = (design: string, at: CFrame, scale: Vector3, color: Color3) -> BasePart

local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function toadstool(add: Add, at: CFrame, size: number, color: Color3)
	add("rod", at, Vector3.new(0.22, 0.6, 0.22) * size, CREAM)
	add("dome", at * CFrame.new(0, 0.34 * size, 0), Vector3.new(0.8, 0.5, 0.8) * size, color)
end

-- The hand holds each one at the origin.
local shapes: { [string]: (Add) -> () } = {}

function shapes.basket(add)
	toadstool(add, CFrame.new(-0.22, -0.72, 0.1), 0.9, RED)
	toadstool(add, CFrame.new(0.28, -0.76, -0.12), 0.75, GOLD)
	add("basketBowl", CFrame.new(0, -1.05, 0), Vector3.new(1.5, 0.95, 1.5), WICKER)
	add("ring", CFrame.new(0, -0.68, 0) * turn(90, 0, 0), Vector3.new(1.35, 1.1, 1.35), WICKER)
end

local function bottle(add: Add, color: Color3)
	add("bottle", CFrame.new(0, 0.1, 0), Vector3.new(1, 1.35, 1), color)
	add("rod", CFrame.new(0, 0.82, 0), Vector3.new(0.3, 0.3, 0.3), WOOD)
	add("ring", CFrame.new(0, 0.5, 0), Vector3.new(0.5, 0.7, 0.5), GOLD)
end

function shapes.potions(add)
	bottle(add, GREEN)
end

for stat, color in POTIONS do
	shapes[`{stat}Potion`] = function(add)
		bottle(add, color)
	end
end

function shapes.notebook(add)
	add("signBoard", CFrame.new(0, 0.5, 0), Vector3.new(1.2, 1.5, 0.24), CREAM)
	for _, z in { -0.15, 0.15 } do
		add("signBoard", CFrame.new(0, 0.5, z), Vector3.new(1.35, 1.65, 0.08), LEATHER)
	end
	add("rod", CFrame.new(-0.62, 0.5, 0), Vector3.new(0.3, 1.66, 0.36), LEATHER)
	add("rod", CFrame.new(0.05, 0.35, 0.2), Vector3.new(0.2, 0.5, 0.08), CREAM)
	add("dome", CFrame.new(0.05, 0.68, 0.2), Vector3.new(0.72, 0.46, 0.12), RED)
end

function shapes.signs(add)
	add("rod", CFrame.new(0, 0.1, 0), Vector3.new(0.18, 1.9, 0.18), WOOD)
	add("signBoard", CFrame.new(0, 0.85, 0.08), Vector3.new(1.6, 1.05, 0.18), STRAW)
	-- A warning mark.
	add("cone", CFrame.new(0, 0.98, 0.2) * turn(180, 0, 0), Vector3.new(0.3, 0.6, 0.12), RED)
	add("ball", CFrame.new(0, 0.52, 0.2), Vector3.new(0.2, 0.2, 0.12), RED)
end

function shapes.rides(add)
	local tilt = turn(0, 0, -28)
	add("rod", tilt * CFrame.new(0, 0.2, 0), Vector3.new(0.17, 2.3, 0.17), WOOD)
	add("bristles", tilt * CFrame.new(0, -1.2, 0), Vector3.new(0.85, 1.15, 0.85), STRAW)
	add("ring", tilt * CFrame.new(0, -0.72, 0), Vector3.new(0.45, 0.8, 0.45), RED)
end

function shapes.quiz(add)
	add("rod", CFrame.new(0, -0.1, 0), Vector3.new(0.18, 1.4, 0.18), WOOD)
	add("ring", CFrame.new(0, 0.5, 0), Vector3.new(0.38, 0.8, 0.38), GOLD)
	add("star", CFrame.new(0, 1.15, 0), Vector3.new(1.4, 1.4, 1.2), GOLD)
end

-- A coin purse.
function shapes.stats(add)
	add("ball", CFrame.new(0, -0.25, 0), Vector3.new(1.35, 1.2, 1.1), LEATHER)
	add("bristles", CFrame.new(0, 0.5, 0) * turn(180, 0, 0), Vector3.new(0.85, 0.6, 0.75), LEATHER)
	add("ring", CFrame.new(0, 0.28, 0), Vector3.new(0.62, 1, 0.56), GOLD)
	add("rod", CFrame.new(0, -0.25, 0.55) * turn(90, 0, 0), Vector3.new(0.62, 0.12, 0.62), GOLD)
	add("star", CFrame.new(0, -0.25, 0.62), Vector3.new(0.4, 0.4, 0.4), CREAM)
end

-- A cup on a foot, with a star.
function shapes.awards(add)
	add("basketBowl", CFrame.new(0, 0.2, 0), Vector3.new(1.3, 1.3, 1.3), GOLD)
	add("rod", CFrame.new(0, -0.35, 0), Vector3.new(0.24, 0.6, 0.24), GOLD)
	add("rod", CFrame.new(0, -0.7, 0), Vector3.new(0.85, 0.22, 0.85), WOOD)
	for _, side in { -1, 1 } do
		add("ring", CFrame.new(0.72 * side, 0.32, 0) * turn(90, 0, 0), Vector3.new(0.6, 0.6, 0.6), GOLD)
	end
	add("star", CFrame.new(0, 0.3, 0.66), Vector3.new(0.6, 0.6, 0.6), CREAM)
end

-- The rest are only sold in the shop, never carried.
function shapes.boots(add)
	for _, side in { -1, 1 } do
		add("boot", CFrame.new(0.48 * side, -0.7, 0.1 * side) * turn(0, 28, 0), Vector3.one, LEATHER)
	end
end

function shapes.lens(add)
	local tilt = turn(0, 0, -35)
	add("ball", tilt * CFrame.new(0, 0.45, 0), Vector3.new(1.25, 1.25, 0.14), GLASS)
	add("ring", tilt * CFrame.new(0, 0.45, 0) * turn(90, 0, 0), Vector3.new(1.45, 1.6, 1.45), GOLD)
	add("rod", tilt * CFrame.new(0, -0.8, 0), Vector3.new(0.26, 1.15, 0.26), WOOD)
end

function shapes.gloves(add)
	for _, side in { -1, 1 } do
		local hand = CFrame.new(0.45 * side, 0, 0) * turn(0, 0, -10 * side)
		add("ball", hand, Vector3.new(0.8, 0.85, 0.4), GREEN)
		for step = -1, 1 do
			add("ball", hand * CFrame.new(0.23 * step, 0.5, 0), Vector3.new(0.24, 0.62, 0.28), GREEN)
		end
		add(
			"ball",
			hand * CFrame.new(-0.42 * side, 0.1, 0) * turn(0, 0, 40 * side),
			Vector3.new(0.24, 0.55, 0.28),
			GREEN
		)
		add("rod", hand * CFrame.new(0, -0.48, 0), Vector3.new(0.68, 0.3, 0.42), CREAM)
	end
end

function shapes.can(add)
	add("rod", CFrame.new(0.1, 0, 0), Vector3.new(1, 0.9, 1), GLASS)
	add("rod", CFrame.new(-0.7, 0.15, 0) * turn(0, 0, 50), Vector3.new(0.2, 1.1, 0.2), GLASS)
	add("ball", CFrame.new(-1.15, 0.52, 0), Vector3.new(0.4, 0.4, 0.4), GOLD)
	add("ring", CFrame.new(0.62, 0.1, 0) * turn(90, 0, 0), Vector3.new(0.7, 0.8, 0.8), GOLD)
end

-- An old player with a horn.
function shapes.musicBox(add)
	add("signBoard", CFrame.new(0, -0.6, 0), Vector3.new(1.4, 0.6, 1.2), WOOD)
	add("rod", CFrame.new(0, -0.26, 0), Vector3.new(1.05, 0.08, 1.05), Color3.fromRGB(52, 44, 48))
	add("rod", CFrame.new(0, -0.21, 0), Vector3.new(0.34, 0.08, 0.34), RED)
	add("rod", CFrame.new(0.5, 0, 0.3), Vector3.new(0.12, 0.7, 0.12), GOLD)
	add("cone", CFrame.new(0.3, 0.55, 0.1) * turn(130, -30, 0), Vector3.new(1.2, 1.1, 1.2), GOLD)
end

local ItemParts = {}

function ItemParts.build(id: string): Model
	local model = Instance.new("Model")
	model.Name = id
	shapes[id](function(design, at, scale, color)
		local part = Meshes.piece(design, at, scale, color)
		part.Parent = model
		return part
	end)
	return model
end

return ItemParts
