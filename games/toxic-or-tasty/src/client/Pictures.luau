local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemParts = require(ReplicatedStorage.Shared.ItemParts)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local RideParts = require(ReplicatedStorage.Shared.RideParts)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Signs = require(ReplicatedStorage.Shared.Signs)

local Chest = require(script.Parent.Chest)
local Ui = require(script.Parent.Ui)

local SHADOW = Color3.fromRGB(164, 176, 140)

local Pictures = {}

-- Every part turns black, so only the shape shows.
function Pictures.hide(model: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = Color3.new()
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0
		end
	end
end

local function addView(parent: Instance, height: number, back: Color3, from: Vector3, to: Vector3): ViewportFrame
	local view = Ui.make("ViewportFrame", parent, {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = back,
		Ambient = Color3.fromRGB(170, 170, 170),
		LightColor = Color3.fromRGB(255, 246, 226),
		LightDirection = Vector3.new(1, -1.5, 1),
	})
	Ui.corner(view, 6)
	view.CurrentCamera = Ui.make("Camera", view, { FieldOfView = 30, CFrame = CFrame.lookAt(from, to) })
	return view
end

function Pictures.mushroom(parent: Instance, number: number, looks: Signs.Looks, height: number): ViewportFrame
	local view = addView(parent, height, Ui.MOSS, Vector3.new(3.9, 4.7, 8.9), Vector3.new(0.15, 2.2, 0))
	view.LightDirection = Vector3.new(-1, -1.5, -1)
	local model = MushroomModel.build(number, looks, Vector3.zero)
	model:ScaleTo(1)
	model.Parent = view
	return view
end

-- Puts an item from ItemParts in a view. The camera steps back until all of it fits.
function Pictures.fill(view: ViewportFrame, id: string)
	local model = ItemParts.build(id)
	model.Parent = view
	local place, size = model:GetBoundingBox()
	-- The size follows the axes of the first part, which can be turned, so any of them can be the longest.
	local away = math.max(size.X, size.Y, size.Z) * 2.25
	view.CurrentCamera = Ui.make("Camera", view, {
		FieldOfView = 30,
		CFrame = CFrame.lookAt(place.Position + Vector3.new(0.35, 0.35, 1).Unit * away, place.Position),
	})
end

function Pictures.item(parent: Instance, id: string, height: number): ViewportFrame
	local view = addView(parent, height, Ui.MOSS, Vector3.zAxis, Vector3.zero)
	view.LightDirection = Vector3.new(-0.6, -1, -1)
	Pictures.fill(view, id)
	return view
end

function Pictures.ride(parent: Instance, ride: Rides.Ride, isWon: boolean, height: number): ViewportFrame
	local back = if isWon then Ui.MOSS else SHADOW
	local view = addView(parent, height, back, Vector3.new(-13, 2.6, -11), Vector3.new(0, -1.4, -0.3))
	local model = RideParts.build(ride)
	if not isWon then
		Pictures.hide(model)
	end
	model.Parent = view
	return view
end

function Pictures.chest(parent: Instance, number: number, height: number): ViewportFrame
	local back = Ui.MOSS:Lerp(Chest.color(number), 0.25)
	local view = addView(parent, height, back, Vector3.new(-3, 4, 7), Vector3.new(0, 1.2, 0))
	view.LightDirection = Vector3.new(0.6, -1, -1)
	local chest = Chest.build(number)
	Chest.pose(chest, CFrame.new(), 0, 1)
	chest.model.Parent = view
	return view
end

return Pictures
