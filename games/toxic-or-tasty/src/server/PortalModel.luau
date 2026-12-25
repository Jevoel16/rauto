local Workspace = game:GetService("Workspace")

local BARK = Color3.fromRGB(108, 80, 56)
local PLANK = Color3.fromRGB(90, 64, 45)
local ROCK = Color3.fromRGB(128, 130, 124)
local MOSS = Color3.fromRGB(86, 124, 64)
local DARK = Color3.fromRGB(22, 22, 26)

export type Disguise = "door" | "well" | "log" | "burrow" | "crack"
type Look = { action: string, object: string, build: (Model, CFrame) -> BasePart }

local PortalModel = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local FACING = CFrame.Angles(0, math.rad(90), 0)

local function part(model: Model, size: Vector3, place: CFrame, color: Color3, material: Enum.Material): Part
	local new = Instance.new("Part")
	new.Anchored = true
	new.Size = size
	new.CFrame = place
	new.Color = color
	new.Material = material
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = model
	return new
end

local function disc(
	model: Model,
	width: number,
	depth: number,
	place: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local new = part(model, Vector3.new(depth, width, width), place, color, material)
	new.Shape = Enum.PartType.Cylinder
	return new
end

local function round(model: Model, size: Vector3, place: CFrame, color: Color3, material: Enum.Material): Part
	local new = part(model, size, place, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = new
	return new
end

-- The closest real tree, so a tree with a door matches the ones around it.
local function nearestTree(position: Vector3): Model?
	local nearest, best = nil, 80
	for _, name in { "Trees", "FarTrees" } do
		local folder = Workspace.Map:FindFirstChild(name)
		for _, tree in if folder then folder:GetChildren() else {} do
			local distance = (tree:GetPivot().Position - position).Magnitude
			if distance < best then
				nearest, best = tree, distance
			end
		end
	end
	return nearest
end

local looks: { [Disguise]: Look } = {
	door = {
		action = "Open",
		object = "Small door",
		build = function(model, place)
			local tree = nearestTree(place.Position)
			local trunk = tree and tree:FindFirstChild("Trunk") :: BasePart?
			local bark = if trunk then trunk.Color else BARK
			local center = place * CFrame.new(0, 0, -2)
			disc(model, 4.4, 15, center * CFrame.new(0, 7.5, 0) * UPRIGHT, bark, Enum.Material.Wood)
			local needles = tree and tree:FindFirstChild("Needles") :: BasePart?
			local leaves = tree and tree:FindFirstChild("Leaves") :: BasePart?
			if needles then
				for step = 0, 2 do
					local height = center * CFrame.new(0, 11 + step * 5, 0) * UPRIGHT
					disc(model, 17 - step * 5, 5, height, needles.Color, Enum.Material.LeafyGrass).CanCollide = false
				end
			elseif leaves then
				for step = 1, 3 do
					local offset = CFrame.new(math.cos(step * 2.1) * 3, 15 + step * 1.8, math.sin(step * 2.1) * 3)
					local crown =
						round(model, Vector3.new(17, 12, 17), center * offset, leaves.Color, Enum.Material.LeafyGrass)
					crown.CanCollide = false
				end
			else
				for step = 1, 4 do
					local reach = center * CFrame.new(0, 8 + step * 1.7, 0) * CFrame.Angles(0, step * 2.1, 1)
					local size = Vector3.new(1, 9, 1)
					part(model, size, reach * CFrame.new(0, 4.5, 0), bark, Enum.Material.Wood).CanCollide = false
				end
			end
			local door = part(
				model,
				Vector3.new(2, 3.4, 0.4),
				center * CFrame.new(0, 1.8, -2.15),
				PLANK,
				Enum.Material.WoodPlanks
			)
			disc(model, 2, 0.4, center * CFrame.new(0, 3.5, -2.15) * FACING, PLANK, Enum.Material.WoodPlanks)
			part(model, Vector3.one * 0.22, center * CFrame.new(0.65, 1.9, -2.4), DARK, Enum.Material.Metal)
			return door
		end,
	},
	well = {
		action = "Climb down",
		object = "Old well",
		build = function(model, place)
			for step = 1, 10 do
				local turn = place * CFrame.Angles(0, step / 10 * math.pi * 2, 0) * CFrame.new(0, 1.1, -2.3)
				part(model, Vector3.new(1.6, 2.2, 0.8), turn, ROCK, Enum.Material.Cobblestone)
			end
			local water =
				disc(model, 4, 0.2, place * CFrame.new(0, 0.5, 0) * UPRIGHT, DARK, Enum.Material.SmoothPlastic)
			for _, side in { -1, 1 } do
				part(model, Vector3.new(0.4, 6, 0.4), place * CFrame.new(side * 2.5, 3, 0), PLANK, Enum.Material.Wood)
				local tilt = place * CFrame.new(0, 6.4, side * 1.3) * CFrame.Angles(math.rad(side * 32), 0, 0)
				part(model, Vector3.new(6.2, 0.25, 3), tilt, PLANK, Enum.Material.WoodPlanks)
			end
			return water
		end,
	},
	log = {
		action = "Crawl in",
		object = "Hollow log",
		build = function(model, place)
			local lying = place * CFrame.new(0, 2, 0) * FACING
			disc(model, 4.4, 13, lying, BARK, Enum.Material.Wood)
			disc(model, 4.55, 7, lying * CFrame.new(1, 0.1, 0), MOSS, Enum.Material.Grass)
			return disc(model, 3.3, 0.2, lying * CFrame.new(6.5, 0, 0), DARK, Enum.Material.SmoothPlastic)
		end,
	},
	burrow = {
		action = "Crawl in",
		object = "Burrow",
		build = function(model, place)
			round(model, Vector3.new(13, 9, 12), place * CFrame.new(0, 0.6, 3), MOSS, Enum.Material.Grass)
			for _, side in { -1, 1 } do
				local rock = place * CFrame.new(side * 2, 1, -2.6) * CFrame.Angles(0.2, side, side * 0.3)
				part(model, Vector3.new(1.5, 2.4, 1.5), rock, ROCK, Enum.Material.Slate)
			end
			return disc(model, 3.4, 1.2, place * CFrame.new(0, 1.5, -2.3) * FACING, DARK, Enum.Material.SmoothPlastic)
		end,
	},
	crack = {
		action = "Squeeze through",
		object = "Crack in the wall",
		build = function(model, place)
			for step, width in { 1.5, 2, 1.7, 1 } do
				local lean = place * CFrame.new(math.sin(step * 2) * 0.35, step * 1.5 - 0.6, 0.1)
				part(
					model,
					Vector3.new(width, 1.8, 0.4),
					lean * CFrame.Angles(0, 0, 0.15),
					DARK,
					Enum.Material.SmoothPlastic
				)
			end
			for _, side in { -1, 1 } do
				local rock = place * CFrame.new(side * 1.9, 0.6, -0.3) * CFrame.Angles(0.3, side, 0.2)
				part(model, Vector3.new(1.4, 1.3, 1.2), rock, ROCK, Enum.Material.Slate)
			end
			return part(model, Vector3.new(1, 3, 0.2), place * CFrame.new(0, 2.4, 0), DARK, Enum.Material.SmoothPlastic)
		end,
	},
}

PortalModel.OUTDOORS = { "door", "well", "log", "burrow" } :: { Disguise }

-- No light and no sparkle: it should look like it was always there.
function PortalModel.build(disguise: Disguise, place: CFrame): (Model, ProximityPrompt)
	local look = looks[disguise]
	local model = Instance.new("Model")
	model.Name = "Scenery"
	model.PrimaryPart = look.build(model, place)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = look.action
	prompt.ObjectText = look.object
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	return model, prompt
end

return PortalModel
