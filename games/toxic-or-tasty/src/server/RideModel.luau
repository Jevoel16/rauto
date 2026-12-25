local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rides = require(ReplicatedStorage.Shared.Rides)

local WOOD = Color3.fromRGB(120, 84, 56)
local STRAW = Color3.fromRGB(214, 178, 104)
local HIDE = Color3.fromRGB(112, 78, 62)
local SNOUT = Color3.fromRGB(214, 150, 138)
local TUSK = Color3.fromRGB(244, 236, 216)

-- One colour for each tier in Rides.
local TRIM = {
	Color3.fromRGB(150, 130, 104),
	Color3.fromRGB(122, 178, 96),
	Color3.fromRGB(82, 142, 204),
	Color3.fromRGB(168, 98, 196),
	Color3.fromRGB(240, 164, 52),
	Color3.fromRGB(150, 236, 250),
}

local RideModel = {}

-- A joint each player's screen can swing, for legs that run.
local function makeSwing(part: Part, root: BasePart)
	part:FindFirstChildOfClass("WeldConstraint"):Destroy()
	local swing = Instance.new("Weld")
	swing.Name = "Swing"
	swing.Part0 = root
	swing.Part1 = part
	swing.C0 = root.CFrame:ToObjectSpace(part.CFrame)
	swing:SetAttribute("Home", swing.C0)
	swing.Parent = part
end

local function addPart(model: Model, root: BasePart, name: string, size: Vector3, place: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = root.CFrame * place
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

local ALONG = CFrame.Angles(0, math.rad(90), 0)

local function addBroom(model: Model, root: BasePart, trim: Color3)
	local handle = addPart(model, root, "Handle", Vector3.new(6, 0.3, 0.3), CFrame.new(0, -1.1, -0.6) * ALONG, WOOD)
	handle.Shape = Enum.PartType.Cylinder
	local brush = addPart(model, root, "Brush", Vector3.new(2.2, 1.2, 1.2), CFrame.new(0, -1.1, 3.2) * ALONG, STRAW)
	brush.Shape = Enum.PartType.Cylinder
	brush.Material = Enum.Material.Fabric
	for _, z in { 2.2, 2.7 } do
		local band = addPart(model, root, "Band", Vector3.new(0.25, 1.3, 1.3), CFrame.new(0, -1.1, z) * ALONG, trim)
		band.Shape = Enum.PartType.Cylinder
	end
end

local function addBoar(model: Model, root: BasePart, trim: Color3)
	addPart(model, root, "Body", Vector3.new(2.6, 2.2, 4.4), CFrame.new(0, -2, 0.2), HIDE)
	addPart(model, root, "Head", Vector3.new(1.9, 1.7, 1.6), CFrame.new(0, -1.7, -2.7), HIDE)
	addPart(model, root, "Snout", Vector3.new(1, 0.8, 0.7), CFrame.new(0, -2, -3.8), SNOUT)
	addPart(model, root, "Mane", Vector3.new(0.5, 0.7, 3), CFrame.new(0, -0.8, -1.6), trim)
	addPart(model, root, "Saddle", Vector3.new(2.8, 0.3, 1.8), CFrame.new(0, -0.85, 0.4), trim)
	for _, side in { -1, 1 } do
		addPart(model, root, "Eye", Vector3.new(0.3, 0.35, 0.1), CFrame.new(side * 0.55, -1.35, -3.52), TUSK)
		addPart(model, root, "Pupil", Vector3.new(0.16, 0.2, 0.1), CFrame.new(side * 0.52, -1.38, -3.57), WOOD)
		local tusk = CFrame.new(side * 0.65, -2, -3.9) * CFrame.Angles(math.rad(25), 0, 0)
		addPart(model, root, "Tusk", Vector3.new(0.22, 0.8, 0.22), tusk, TUSK)
		addPart(model, root, "Ear", Vector3.new(0.5, 0.7, 0.2), CFrame.new(side * 0.7, -0.7, -2.4), HIDE)
		for _, z in { -1.3, 1.7 } do
			local leg = addPart(model, root, "Leg", Vector3.new(0.7, 1.3, 0.7), CFrame.new(side * 0.85, -3.6, z), HIDE)
			makeSwing(leg, root)
		end
	end
end

function RideModel.remove(character: Model)
	local old = character:FindFirstChild("Ride")
	if old then
		old:Destroy()
	end
end

function RideModel.add(character: Model, ride: Rides.Type, tier: number)
	RideModel.remove(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Ride"
	if ride == "broom" then
		addBroom(model, root, TRIM[tier])
	else
		addBoar(model, root, TRIM[tier])
	end
	if tier >= 5 then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(TRIM[tier])
		sparkle.Size = NumberSequence.new(0.3, 0)
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Rate = 14
		sparkle.Speed = NumberRange.new(1)
		sparkle.Parent = model:FindFirstChild("Brush") or model:FindFirstChild("Body")
	end
	model.Parent = character
end

return RideModel
