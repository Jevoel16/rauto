local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chests = require(ReplicatedStorage.Shared.Chests)
local Meshes = require(ReplicatedStorage.Shared.Meshes)

local WOOD = Color3.fromRGB(150, 106, 72)
local HINGE = CFrame.new(0, 1.6, -1)

type Piece = { part: BasePart, offset: CFrame, size: Vector3, isLid: boolean }
export type Chest = { model: Model, pieces: { Piece } }

local Chest = {}

function Chest.color(number: number): Color3
	return Color3.fromRGB(table.unpack(Chests[number].color))
end

function Chest.build(number: number): Chest
	local color = Chest.color(number)
	local model = Instance.new("Model")
	model.Name = "Chest"
	local pieces: { Piece } = {}
	local function add(design: string, tint: Color3, isLid: boolean)
		local offset = if isLid then CFrame.new(0, 1.6, 0) else CFrame.new()
		local part = Meshes.piece(design, offset, Vector3.one, tint)
		part.Parent = model
		table.insert(pieces, { part = part, offset = part.CFrame, size = part.Size, isLid = isLid })
	end
	add("chestBody", WOOD:Lerp(color, 0.25), false)
	add("chestStraps", color, false)
	add("chestLid", WOOD:Lerp(color, 0.25), true)
	add("lidStraps", color, true)
	return { model = model, pieces = pieces }
end

-- "open" is the angle of the lid. "tall" stretches it upward and squeezes the sides, like jelly.
function Chest.pose(chest: Chest, place: CFrame, open: number, tall: number)
	local stretch = Vector3.new(1 / math.sqrt(tall), tall, 1 / math.sqrt(tall))
	for _, piece in chest.pieces do
		local offset = piece.offset
		if piece.isLid then
			offset = HINGE * CFrame.Angles(-open, 0, 0) * HINGE:Inverse() * offset
		end
		piece.part.Size = piece.size * stretch
		piece.part.CFrame = place * (offset.Rotation + offset.Position * stretch)
	end
end

return Chest
