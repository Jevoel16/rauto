local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)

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

local function part(model: Model, size: Vector3, place: CFrame, color: Color3): Part
	local new = Instance.new("Part")
	new.Anchored = true
	new.Size = size
	new.CFrame = place
	new.Color = color
	new.Material = Enum.Material.SmoothPlastic
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = model
	return new
end

local function disc(model: Model, width: number, depth: number, place: CFrame, color: Color3): Part
	local new = part(model, Vector3.new(depth, width, width), place, color)
	new.Shape = Enum.PartType.Cylinder
	return new
end

local function piece(model: Model, design: string, place: CFrame, scale: Vector3, color: Color3?)
	Meshes.piece(design, place, scale, color).Parent = model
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
			local trunkPart = disc(model, 4.4, 15, center * CFrame.new(0, 7.5, 0) * UPRIGHT, bark)
			local canopy = tree and tree:FindFirstChild("Canopy") :: BasePart?
			local design = canopy and canopy:GetAttribute("Design") :: string?
			local ground = center * CFrame.new(0, -0.2, 0)
			if design and canopy then
				-- The plain trunk stays as something solid under the detailed one.
				trunkPart.Transparency = 1
				trunkPart.CastShadow = false
				local bottom = Meshes.place("trunk", ground, Vector3.new(2, 1.3, 2), nil) :: MeshPart
				bottom.Parent = model
				local top = Meshes.place(design, ground, Vector3.one * 1.4, canopy.Color) :: MeshPart
				top.Parent = model
			elseif tree and tree:FindFirstChild("bareTree") then
				trunkPart.Transparency = 1
				trunkPart.CastShadow = false
				local bare = Meshes.place("bareTree", ground, Vector3.new(1.75, 1.25, 1.75), nil) :: MeshPart
				bare.Color = (tree:FindFirstChild("bareTree") :: BasePart).Color
				bare.Parent = model
			end
			local door = part(model, Vector3.new(2, 3.4, 0.4), center * CFrame.new(0, 1.8, -2.15), PLANK)
			disc(model, 2, 0.4, center * CFrame.new(0, 3.5, -2.15) * FACING, PLANK)
			part(model, Vector3.one * 0.22, center * CFrame.new(0.65, 1.9, -2.4), DARK)
			return door
		end,
	},
	well = {
		action = "Climb down",
		object = "Old well",
		build = function(model, place)
			for step = 1, 10 do
				local turn = place * CFrame.Angles(0, step / 10 * math.pi * 2, 0) * CFrame.new(0, 1.1, -2.3)
				part(model, Vector3.new(1.6, 2.2, 0.8), turn, ROCK).Transparency = 1
				for row = 0, 2 do
					local stone = turn * CFrame.new((row % 2 - 0.5) * 0.3, row * 0.75 - 0.75, 0)
					local shade = ROCK:Lerp(DARK, (step * 3 + row) % 4 * 0.07)
					piece(model, "signBoard", stone, Vector3.new(1.55, 0.8, 0.9), shade)
				end
			end
			local water = disc(model, 4, 0.2, place * CFrame.new(0, 0.5, 0) * UPRIGHT, DARK)
			for _, side in { -1, 1 } do
				piece(model, "log", place * CFrame.new(side * 2.5, 3, 0), Vector3.new(0.7, 6, 0.7), nil)
				local tilt = place * CFrame.new(0, 6.4, side * 1.3) * CFrame.Angles(math.rad(side * 32), 0, 0)
				for row = -1, 1 do
					local shingle = tilt * CFrame.new(0, 0, row) * CFrame.Angles(math.pi / 2, 0, 0)
					piece(model, "signBoard", shingle, Vector3.new(6.2, 1.05, 0.35), PLANK:Lerp(BARK, (row + 1) / 3))
				end
			end
			return water
		end,
	},
	log = {
		action = "Crawl in",
		object = "Hollow log",
		build = function(model, place)
			local lying = place * CFrame.new(0, 2, 0) * FACING
			disc(model, 4.4, 13, lying, BARK).Transparency = 1
			piece(model, "log", lying * UPRIGHT, Vector3.new(4.8, 13, 4.8), nil)
			for step = -1, 1 do
				piece(model, "puff", lying * CFrame.new(step * 3.4, 2.2, 0), Vector3.new(4.5, 1.2, 3.2), MOSS)
			end
			return disc(model, 3.3, 0.2, lying * CFrame.new(6.5, 0, 0), DARK)
		end,
	},
	burrow = {
		action = "Crawl in",
		object = "Burrow",
		build = function(model, place)
			piece(model, "ball", place * CFrame.new(0, 0.6, 3), Vector3.new(13, 9, 12), MOSS)
			for _, side in { -1, 1 } do
				local rock = place * CFrame.new(side * 2, 1, -2.6) * CFrame.Angles(0.2, side, side * 0.3)
				piece(model, "rock", rock, Vector3.new(0.9, 1.7, 0.9), ROCK)
			end
			return disc(model, 3.4, 1.2, place * CFrame.new(0, 1.5, -2.3) * FACING, DARK)
		end,
	},
	crack = {
		action = "Squeeze through",
		object = "Crack in the wall",
		build = function(model, place)
			for step, width in { 1.5, 2, 1.7, 1 } do
				local lean = place * CFrame.new(math.sin(step * 2) * 0.35, step * 1.5 - 0.6, 0.1)
				part(model, Vector3.new(width, 1.8, 0.4), lean * CFrame.Angles(0, 0, 0.15), DARK)
			end
			for _, side in { -1, 1 } do
				local rock = place * CFrame.new(side * 1.9, 0.6, -0.3) * CFrame.Angles(0.3, side, 0.2)
				piece(model, "rock", rock, Vector3.new(0.8, 0.9, 0.7), ROCK)
			end
			return part(model, Vector3.new(1, 3, 0.2), place * CFrame.new(0, 2.4, 0), DARK)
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
