local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)

local CREAM = Color3.fromRGB(240, 230, 208)
local GILLS = { pale = Color3.fromRGB(232, 216, 190), dark = Color3.fromRGB(62, 46, 44) }

local MushroomModel = {}

local function part(
	model: Model,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cframe: CFrame,
	color: Color3
): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Shape = shape
	new.Size = size
	new.CFrame = cframe
	new.Color = color
	new.Material = Enum.Material.SmoothPlastic
	new.Anchored = true
	new.CanCollide = false
	new.CanTouch = false
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = model
	return new
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function disc(model: Model, name: string, width: number, height: number, y: number, color: Color3): Part
	return part(
		model,
		name,
		Enum.PartType.Cylinder,
		Vector3.new(height, width, width),
		CFrame.new(0, y, 0) * UPRIGHT,
		color
	)
end

local function dome(model: Model, width: number, height: number, y: number, color: Color3)
	local cap = part(model, "Cap", Enum.PartType.Block, Vector3.new(width, height, width), CFrame.new(0, y, 0), color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = cap
end

-- Returns how high the top of the cap is at a distance from the middle.
local function addCap(model: Model, look: string, color: Color3): (number) -> number
	if look == "flat" then
		disc(model, "Cap", 3.2, 0.45, 2.3, color)
		return function()
			return 2.52
		end
	elseif look == "pointed" then
		for step = 0, 4 do
			disc(model, "Cap", 2.5 - step * 0.5, 0.45, 2.3 + step * 0.42, color)
		end
		return function(distance)
			return 2.52 + math.floor((1.25 - distance) / 0.25) * 0.42
		end
	end
	dome(model, 2.8, 2, 2.3, color)
	return function(distance)
		return 2.3 + math.sqrt(math.max(0, 1 - (distance / 1.4) ^ 2))
	end
end

local function addGills(model: Model, look: string)
	if look ~= "striped" then
		disc(model, "Gills", 2.3, 0.1, 2.02, GILLS[look])
		return
	end
	disc(model, "Gills", 2.3, 0.1, 2.02, GILLS.pale)
	for step = 0, 3 do
		local turn = CFrame.new(0, 1.96, 0) * CFrame.Angles(0, math.rad(step * 45), 0)
		part(model, "Stripe", Enum.PartType.Block, Vector3.new(2.2, 0.06, 0.2), turn, GILLS.dark)
	end
end

local function addSpots(model: Model, look: string, heightAt: (number) -> number)
	if look == "none" then
		return
	end
	local width = if look == "large" then 0.8 else 0.32
	local count = if look == "large" then 4 else 7
	for step = 1, count do
		local angle, distance = step / count * math.pi * 2, 0.8
		local place = CFrame.new(math.cos(angle) * distance, heightAt(distance), math.sin(angle) * distance)
		part(model, "Spot", Enum.PartType.Ball, Vector3.one * width, place, CREAM)
	end
end

function MushroomModel.build(mushroom: Mushroom.Mushroom, position: Vector3): Model
	local model = Instance.new("Model")
	model.Name = "Mushroom"
	local stem = disc(model, "Stem", 0.8, 2.2, 1.1, CREAM)
	model.PrimaryPart = stem
	addGills(model, mushroom.looks.gills)
	addSpots(model, mushroom.looks.spots, addCap(model, mushroom.looks.cap, Colors.rarities[mushroom.rarity]))
	model:ScaleTo(0.8 + mushroom.rarity * 0.15)
	model:PivotTo(CFrame.new(position) * stem.CFrame.Rotation)
	local base = stem.Position.Y - stem.Size.X / 2
	model:TranslateBy(Vector3.new(0, position.Y - base, 0))
	return model
end

return MushroomModel
