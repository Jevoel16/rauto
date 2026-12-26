local MushroomModel = require("./MushroomModel")
local Signs = require("./Signs")

local WHITE = Color3.fromRGB(252, 248, 240)
local INK = Color3.fromRGB(34, 28, 30)
local BOOT = Color3.fromRGB(112, 78, 54)
local STINK = Color3.fromRGB(150, 196, 76)

-- "angry" has the same face as "grumpy", without the smell.
export type Mood = "happy" | "grumpy" | "angry"

-- A mushroom that woke up: the same model with a face and feet.
local Capling = {}

local function add(model: Model, name: string, size: Vector3, at: CFrame, color: Color3): BasePart
	local scale = model:GetScale()
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = size * scale
	part.CFrame = model:GetPivot() * CFrame.new(at.Position * scale) * at.Rotation
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = model
	return part
end

local function block(model: Model, name: string, size: Vector3, at: CFrame, color: Color3)
	(add(model, name, size, at, color) :: Part).Shape = Enum.PartType.Block
end

-- The face looks toward -Z of the place.
function Capling.build(kind: number, looks: Signs.Looks, mood: Mood, at: CFrame): Model
	local model = MushroomModel.build(kind, looks, Vector3.zero)
	model.Name = "Capling"
	for _, part in model:GetChildren() do
		if part.Name == "Skirt" then
			-- Around its waist, or it would hide the eyes.
			(part :: BasePart).Position -= Vector3.new(0, 0.75 * model:GetScale(), 0)
		end
	end
	for _, side in { -1, 1 } do
		add(model, "Eye", Vector3.one * 0.42, CFrame.new(side * 0.24, 1.35, -0.42), WHITE)
		add(model, "Pupil", Vector3.one * 0.24, CFrame.new(side * 0.22, 1.33, -0.6), INK)
		add(model, "Foot", Vector3.one * 0.6, CFrame.new(side * 0.36, 0.2, -0.2), BOOT)
		if mood ~= "happy" then
			local brow = CFrame.new(side * 0.25, 1.62, -0.6) * CFrame.Angles(0, 0, side * 0.45)
			block(model, "Brow", Vector3.new(0.42, 0.1, 0.1), brow, INK)
		else
			add(model, "Cheek", Vector3.one * 0.18, CFrame.new(side * 0.4, 1.08, -0.42), Color3.fromRGB(244, 140, 130))
		end
	end
	if mood == "happy" then
		-- Two halves with the corners up.
		for _, side in { -1, 1 } do
			local half = CFrame.new(side * 0.08, 1.02, -0.54) * CFrame.Angles(0, 0, side * 0.55)
			block(model, "Mouth", Vector3.new(0.2, 0.07, 0.1), half, INK)
		end
	else
		block(model, "Mouth", Vector3.new(0.26, 0.07, 0.1), CFrame.new(0, 1.02, -0.54), INK)
		local smell = Instance.new("ParticleEmitter")
		smell.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smell.Color = ColorSequence.new(STINK)
		smell.Size = NumberSequence.new(0.6, 1.8)
		smell.Transparency = NumberSequence.new(0.55, 1)
		smell.Lifetime = NumberRange.new(1.5, 2.2)
		smell.Speed = NumberRange.new(1.2)
		smell.Rate = 4
		smell.Parent = model.PrimaryPart
	end
	model:PivotTo(at)
	return model
end

return Capling
