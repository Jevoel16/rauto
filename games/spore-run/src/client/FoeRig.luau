local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FoeMoves = require(ReplicatedStorage.Shared.FoeMoves)

local GLOVE = Color3.fromRGB(226, 72, 62)
-- The height of a mushroom of scale 1, for how much each part bends.
local TALL = 3.2

type Piece = { part: BasePart, place: Vector3, turn: CFrame, size: Vector3, upright: Vector3, foot: number? }
export type Rig = { pieces: { Piece }, fists: { BasePart }, scale: number, parts: { BasePart }, tall: number }

-- Bends and squashes a mushroom piece by piece, because it has no joints.
local FoeRig = {}

function FoeRig.new(model: Model): Rig
	local pivot, scale = model:GetPivot(), model:GetScale()
	local pieces: { Piece }, parts = {}, {}
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		local at = pivot:ToObjectSpace(child.CFrame)
		table.insert(pieces, {
			part = child,
			place = at.Position,
			turn = at.Rotation,
			size = child.Size,
			-- How much each side of the part points up.
			upright = Vector3.new(math.abs(at.XVector.Y), math.abs(at.YVector.Y), math.abs(at.ZVector.Y)),
			foot = if child.Name == "Foot" then (if at.X > 0 then 1 else 2) else nil,
		})
		table.insert(parts, child)
	end
	local fists = {}
	for index = 1, 2 do
		local fist = Instance.new("Part")
		fist.Name = "Fist"
		fist.Shape = Enum.PartType.Ball
		fist.Size = Vector3.one * 0.72 * scale
		fist.Color = GLOVE
		fist.Material = Enum.Material.SmoothPlastic
		fist.Anchored = true
		fist.CanCollide, fist.CanTouch, fist.CanQuery = false, false, false
		fist.Parent = model
		fists[index] = fist
		table.insert(parts, fist)
	end
	return { pieces = pieces, fists = fists, scale = scale, parts = parts, tall = 1 }
end

function FoeRig.show(rig: Rig, ground: CFrame, motion: FoeMoves.Motion)
	local scale = rig.scale
	local tall, wide = motion.tall, 1 / math.sqrt(motion.tall)
	local base = ground * CFrame.new(0, motion.up * scale, 0) * CFrame.Angles(0, motion.spin, 0)
	local stretch = Vector3.new(wide, tall, wide)
	-- The cap leans more than the foot of the stem.
	local function bent(place: Vector3): CFrame
		local high = 0.45 + 0.55 * math.clamp(place.Y / (TALL * scale), 0, 1)
		return base * CFrame.Angles(motion.lean * high, 0, motion.roll * high) * CFrame.new(place)
	end
	local isResized = math.abs(tall - rig.tall) > 0.01
	rig.tall = if isResized then tall else rig.tall
	local places = {}
	for index, piece in rig.pieces do
		if piece.foot then
			-- The feet stay flat, until the whole body falls over.
			local step = Vector3.new(0, motion.steps[piece.foot] * scale, 0)
			places[index] = bent(piece.place + step) * piece.turn
			continue
		end
		places[index] = bent(piece.place * stretch) * piece.turn
		if isResized then
			piece.part.Size = piece.size * (Vector3.one * wide + piece.upright * (tall - wide))
		end
	end
	for index in rig.fists do
		table.insert(places, bent(motion.fists[index] * scale))
	end
	Workspace:BulkMoveTo(rig.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return FoeRig
