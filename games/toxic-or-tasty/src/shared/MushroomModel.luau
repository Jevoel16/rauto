local Colors = require("./Colors")
local Kinds = require("./Kinds")
local Meshes = require("./Meshes")
local Signs = require("./Signs")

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

local CAPS = { round = "capRound", flat = "capFlat", pointed = "capPointed" }
local GILL_MESHES = { pale = "gillsPale", dark = "gillsDark", striped = "gillsStriped" }

local function addMesh(model: Model, name: string, design: string, color: Color3?): MeshPart?
	local mesh = Meshes.place(design, CFrame.new(), Vector3.one, color)
	if mesh then
		mesh.Name = name
		mesh.Parent = model
	end
	return mesh
end

-- Returns how high the top of the cap is at a distance from the middle.
local function addCap(model: Model, look: string, color: Color3): (number) -> number
	local hasMesh = addMesh(model, "Cap", CAPS[look], color) ~= nil
	if look == "flat" then
		if not hasMesh then
			disc(model, "Cap", 3.2, 0.45, 2.3, color)
		end
		return function()
			return 2.52
		end
	elseif look == "pointed" then
		for step = 0, if hasMesh then -1 else 4 do
			disc(model, "Cap", 2.5 - step * 0.5, 0.45, 2.3 + step * 0.42, color)
		end
		return function(distance)
			return 2.42 + (1.25 - distance) * 1.75
		end
	end
	if not hasMesh then
		dome(model, 2.8, 2, 2.3, color)
	end
	return function(distance)
		return 2.3 + math.sqrt(math.max(0, 1 - (distance / 1.4) ^ 2))
	end
end

local function addGills(model: Model, look: string)
	if addMesh(model, "Gills", GILL_MESHES[look], nil) then
		return
	end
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

type Palette = typeof(Colors.palettes[1])

local function around(count: number, distance: number, y: number, action: (CFrame) -> ())
	for step = 1, count do
		action(CFrame.Angles(0, step / count * math.pi * 2, 0) * CFrame.new(distance, y, 0))
	end
end

-- One function for each pattern in Kinds. None of them looks like a warning sign.
local patterns: { [string]: (Model, Palette, string, (number) -> number) -> () } = {}

function patterns.rim(model, palette, look)
	disc(model, "Rim", if look == "flat" then 3.5 else 2.95, 0.22, 2.2, palette.accent)
end

function patterns.ring(model, palette)
	for step = 0, 2 do
		disc(model, "Ring", 1.02, 0.2, 0.45 + step * 0.5, palette.accent)
	end
end

function patterns.skirt(model, palette)
	for step = 0, 2 do
		disc(model, "Skirt", 1.1 + step * 0.35, 0.16, 1.5 - step * 0.15, palette.accent)
	end
end

function patterns.crown(model, palette, _, heightAt)
	local top = heightAt(0)
	disc(model, "Crown", 1, 0.3, top + 0.05, palette.accent)
	part(model, "Knob", Enum.PartType.Ball, Vector3.one * 0.7, CFrame.new(0, top + 0.45, 0), palette.accent)
end

function patterns.ribs(model, palette, look, heightAt)
	around(6, 0, 0, function(turn)
		for _, distance in { 0.35, 0.75, 1.15 } do
			local y = heightAt(distance)
			local size = Vector3.new(if look == "flat" then 0.5 else 0.42, 0.16, 0.12)
			part(model, "Rib", Enum.PartType.Block, size, turn * CFrame.new(distance, y, 0), palette.accent)
		end
	end)
end

function patterns.firefly(model, palette)
	around(5, 1.8, 0, function(place)
		local y = 1.6 + (place.X + place.Z) * 0.35
		local fly =
			part(model, "Firefly", Enum.PartType.Ball, Vector3.one * 0.4, place + Vector3.new(0, y, 0), palette.accent)
		fly.Material = Enum.Material.Neon
	end)
end

function patterns.lantern(model, palette)
	disc(model, "Lantern", 0.86, 1.4, 1, palette.accent).Material = Enum.Material.Neon
end

function patterns.twin(model, palette)
	disc(model, "TwinStem", 0.4, 1.1, 0.55, palette.stem).CFrame += Vector3.new(1.25, 0, 0.3)
	local cap = part(
		model,
		"TwinCap",
		Enum.PartType.Block,
		Vector3.new(1.3, 0.9, 1.3),
		CFrame.new(1.25, 1.15, 0.3),
		palette.accent
	)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = cap
end

function patterns.drip(model, palette)
	around(7, 1.2, 0, function(place)
		local length = 0.5 + math.abs(place.Z) * 0.45
		local size = Vector3.new(0.18, length, 0.18)
		part(model, "Drip", Enum.PartType.Block, size, place + Vector3.new(0, 2.1 - length / 2, 0), palette.accent)
	end)
end

function patterns.star(model, palette, _, heightAt)
	local y = heightAt(0) + 0.08
	for step = 0, 2 do
		local turn = CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(step * 60), 0)
		part(model, "Star", Enum.PartType.Block, Vector3.new(1.7, 0.2, 0.28), turn, palette.accent)
	end
end

MushroomModel.PORTRAIT_LOOKS = { cap = "round", spots = "none", gills = "pale", smell = "sweet" } :: Signs.Looks

-- Builds one with the bottom of its stem at the position.
function MushroomModel.build(number: number, looks: Signs.Looks, position: Vector3): Model
	local kind = Kinds[number]
	local palette = Colors.palettes[kind.palette]
	local model = Instance.new("Model")
	model.Name = "Mushroom"
	local stem = disc(model, "Stem", 0.8, 2.2, 1.1, palette.stem)
	-- The simple stem stays as the hidden middle that everything else is placed around.
	if addMesh(model, "StemMesh", "stem", palette.stem) then
		stem.Transparency = 1
		stem.CastShadow = false
	end
	model.PrimaryPart = stem
	addGills(model, looks.gills)
	local heightAt = addCap(model, looks.cap, palette.cap)
	for _, child in model:GetChildren() do
		if child.Name == "Cap" then
			(child :: BasePart).Material = palette.material
		end
	end
	addSpots(model, looks.spots, heightAt)
	patterns[kind.pattern](model, palette, looks.cap, heightAt)
	-- The pivot is the bottom of the stem, so scaling keeps it on the ground.
	stem.PivotOffset = stem.CFrame:Inverse()
	model:ScaleTo(0.8 + kind.rarity * 0.15)
	model:PivotTo(CFrame.new(position))
	return model
end

return MushroomModel
