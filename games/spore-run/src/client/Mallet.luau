local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Toadstool = require(ReplicatedStorage.Shared.Toadstool)

local RED = Color3.fromRGB(226, 72, 62)
local TRAIL = Color3.fromRGB(255, 226, 150)
-- From the hand along the stem.
local GRIP = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -0.5, 0)

export type Mallet = { model: Model, trail: Trail }

-- A toadstool in the hand of someone who fights, held by its stem.
local Mallet = {}

function Mallet.start(character: Model): Mallet?
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Mallet"
	local place = hand.CFrame * GRIP
	local cap = Toadstool.build(model, place, {
		height = 2.7,
		stem = 0.62,
		cap = Vector3.new(0.95, 1.05, 0.95),
		color = RED,
		spots = 5,
	})
	local ends = {}
	for index, high in { 2.6, 3.7 } do
		local attachment = Instance.new("Attachment")
		attachment.CFrame = cap.CFrame:ToObjectSpace(place * CFrame.new(0, high, 0))
		attachment.Parent = cap
		ends[index] = attachment
	end
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
	trail.Color = ColorSequence.new(TRAIL)
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.LightEmission = 0.4
	trail.Lifetime = 0.16
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = cap
	for _, part in model:GetChildren() do
		local piece = part :: BasePart
		piece.Massless = true
		piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = hand, piece
		weld.C0 = hand.CFrame:ToObjectSpace(piece.CFrame)
		weld.Parent = piece
		piece.Anchored = false
	end
	model.Parent = character
	return { model = model, trail = trail }
end

function Mallet.stop(mallet: Mallet)
	mallet.model:Destroy()
end

return Mallet
