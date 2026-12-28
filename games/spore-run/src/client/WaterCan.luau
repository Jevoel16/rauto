local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ItemParts = require(ReplicatedStorage.Shared.ItemParts)

local DROPS = Color3.fromRGB(120, 200, 255)
-- The spout of the can in ItemParts, and how far the can tips over to pour.
local SPOUT = Vector3.new(-1.15, 0.52, 0)
local TIP = math.rad(38)

-- A can in the hand of someone who waters, with drops coming out.
local WaterCan = {}

export type Can = { model: Model, hand: BasePart, root: BasePart }

function WaterCan.start(character: Model): Can?
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not hand or not root then
		return nil
	end
	local model = ItemParts.build("can")
	model.WorldPivot = CFrame.new()
	local spout = Instance.new("Part")
	spout.Name = "Spout"
	spout.Anchored = true
	spout.CanCollide = false
	spout.CanQuery = false
	spout.CanTouch = false
	spout.Transparency = 1
	spout.Size = Vector3.one * 0.2
	spout.Position = SPOUT
	local drops = Instance.new("ParticleEmitter")
	drops.Color = ColorSequence.new(DROPS)
	drops.Size = NumberSequence.new(0.28, 0.12)
	drops.Lifetime = NumberRange.new(0.5, 0.7)
	drops.Speed = NumberRange.new(3, 5)
	drops.SpreadAngle = Vector2.new(14, 14)
	drops.Acceleration = Vector3.new(0, -26, 0)
	drops.Rate = 60
	drops.EmissionDirection = Enum.NormalId.Left
	drops.Parent = spout
	spout.Parent = model
	model.Parent = Workspace
	return { model = model, hand = hand :: BasePart, root = root :: BasePart }
end

-- Follows the hand. The spout points where the player looks.
function WaterCan.move(can: Can)
	local facing = CFrame.new(can.hand.Position) * can.root.CFrame.Rotation
	can.model:PivotTo(facing * CFrame.new(0, 0.1, -0.7) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, TIP))
end

function WaterCan.stop(can: Can)
	can.model:Destroy()
end

return WaterCan
