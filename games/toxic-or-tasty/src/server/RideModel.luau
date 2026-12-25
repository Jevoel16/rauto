local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RideParts = require(ReplicatedStorage.Shared.RideParts)
local Rides = require(ReplicatedStorage.Shared.Rides)

local SPARKLE_CHEST = 4
local GLOW_CHEST = 6

local RideModel = {}

-- A joint each player's screen can swing, for legs that run.
local function addSwing(part: BasePart, root: BasePart)
	local swing = Instance.new("Weld")
	swing.Name = "Swing"
	swing.Part0 = root
	swing.Part1 = part
	swing.C0 = root.CFrame:ToObjectSpace(part.CFrame)
	swing:SetAttribute("Home", swing.C0)
	swing.Parent = part
end

function RideModel.remove(character: Model)
	local old = character:FindFirstChild("Ride")
	if old then
		old:Destroy()
	end
end

function RideModel.add(character: Model, ride: Rides.Ride)
	RideModel.remove(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local model = RideParts.build(ride)
	for _, child in model:GetChildren() do
		local part = child :: BasePart
		part.CFrame = root.CFrame * part.CFrame
		part.Massless = true
		if part.Name == "Leg" then
			addSwing(part, root)
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = part
			weld.Parent = part
		end
		part.Anchored = false
	end
	local middle = model:FindFirstChild("Brush") or model:FindFirstChild("Body")
	local trim = Color3.fromRGB(ride.trim[1], ride.trim[2], ride.trim[3])
	if ride.chest >= SPARKLE_CHEST then
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(trim)
		sparkle.Size = NumberSequence.new(0.3, 0)
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Rate = 5 * (ride.chest - SPARKLE_CHEST + 1)
		sparkle.Speed = NumberRange.new(1)
		sparkle.Parent = middle
	end
	if ride.chest >= GLOW_CHEST then
		local glow = Instance.new("PointLight")
		glow.Color = trim
		glow.Range = 14
		glow.Brightness = 0.8
		glow.Parent = middle
	end
	model.Parent = character
end

return RideModel
