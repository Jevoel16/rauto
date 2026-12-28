local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hunt = require(ReplicatedStorage.Shared.Hunt)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Toadstool = require(ReplicatedStorage.Shared.Toadstool)
local World = require(ReplicatedStorage.Shared.World)

-- The voxels of the terrain are this big, in studs.
local VOXEL = 4
-- How many voxels are written at once, so the server never stops for long.
local CHUNK = 34
-- Far from the path and from each other.
local FIRST, BETWEEN = Vector3.new(3_000, 0, 3_000), 1_200

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

type Prop = {
	design: string,
	count: number,
	-- The smallest and biggest.
	from: number,
	to: number,
	tall: number?,
	colors: { Color3 },
	isGlowing: boolean?,
	-- How wide the part is that nobody walks through, for size 1.
	solid: number?,
}
type Theme = { top: Enum.Material, steep: Enum.Material, props: { Prop } }

-- "tree" and "toadstool" are made of more than one design.
local THEMES: { [string]: Theme } = {
	SnowGlade = {
		top = Enum.Material.Snow,
		steep = Enum.Material.Glacier,
		props = {
			{ design = "tree", count = 150, from = 0.8, to = 1.7, colors = { rgb(214, 232, 240) }, solid = 2 },
			{ design = "rock", count = 40, from = 2, to = 6, colors = { rgb(196, 214, 228) }, solid = 1.5 },
			{ design = "crystal", count = 45, from = 2, to = 6, colors = { rgb(150, 206, 244), rgb(190, 176, 255) } },
			{ design = "bush", count = 45, from = 1.2, to = 2.4, colors = { rgb(232, 242, 248) } },
			{ design = "toadstool", count = 14, from = 4, to = 7, colors = { rgb(120, 176, 226) }, solid = 1 },
		},
	},
	EmberHollow = {
		top = Enum.Material.Basalt,
		steep = Enum.Material.CrackedLava,
		props = {
			{ design = "rock", count = 100, from = 3, to = 7, tall = 2.6, colors = { rgb(84, 62, 60) }, solid = 1.4 },
			{ design = "bareTree", count = 50, from = 0.8, to = 1.5, colors = { rgb(120, 92, 82) }, solid = 1.6 },
			{ design = "crystal", count = 50, from = 2, to = 6, colors = { rgb(255, 128, 66) }, isGlowing = true },
			{ design = "flame", count = 30, from = 1.6, to = 3.4, colors = { rgb(255, 168, 82) }, isGlowing = true },
			{ design = "toadstool", count = 14, from = 4, to = 7, colors = { rgb(196, 70, 48) }, solid = 1 },
		},
	},
	MoonGarden = {
		top = Enum.Material.Grass,
		steep = Enum.Material.Slate,
		props = {
			{
				design = "toadstool",
				count = 85,
				from = 2.6,
				to = 8,
				colors = { rgb(132, 104, 226), rgb(86, 148, 236), rgb(214, 108, 196) },
				solid = 1,
			},
			{ design = "puff", count = 40, from = 5, to = 9, tall = 0.5, colors = { rgb(92, 84, 156) } },
			{ design = "crystal", count = 45, from = 2, to = 5, colors = { rgb(132, 160, 255) }, isGlowing = true },
			{ design = "bush", count = 45, from = 1.4, to = 2.6, colors = { rgb(70, 96, 150) } },
		},
	},
}

export type Built = {
	slot: number,
	id: string,
	name: string,
	folder: Folder,
	start: CFrame,
	spots: { BasePart },
	origin: Vector3,
}

-- Builds the lands behind the portals. Every one is new, so nobody learns the hiding places.
local Worlds = {}

local random = Random.new()

local function roll(): number
	return random:NextNumber()
end

local function writeChunk(origin: Vector3, seed: number, theme: Theme, fromX: number, fromZ: number)
	local tall = (World.HIGH - World.LOW) / VOXEL
	local materials, fills = table.create(CHUNK), table.create(CHUNK)
	for x = 1, CHUNK do
		local slabs, amounts = table.create(tall), table.create(tall)
		for y = 1, tall do
			slabs[y] = table.create(CHUNK, Enum.Material.Air)
			amounts[y] = table.create(CHUNK, 0)
		end
		for z = 1, CHUNK do
			local atX, atZ = fromX + (x - 0.5) * VOXEL, fromZ + (z - 0.5) * VOXEL
			local far = math.sqrt(atX * atX + atZ * atZ)
			-- Nothing behind the cliffs.
			if far > World.RADIUS + World.CLIFF + VOXEL * 2 then
				continue
			end
			local material = if far > World.RADIUS + 6 then theme.steep else theme.top
			local cells = (World.height(seed, atX, atZ) - World.LOW) / VOXEL
			for y = 1, math.min(tall, math.ceil(cells)) do
				slabs[y][z] = material
				amounts[y][z] = math.clamp(cells - y + 1, 0, 1)
			end
		end
		materials[x], fills[x] = slabs, amounts
	end
	local size = CHUNK * VOXEL
	local corner = origin + Vector3.new(fromX, World.LOW, fromZ)
	local region = Region3.new(corner, corner + Vector3.new(size, World.HIGH - World.LOW, size))
	Workspace.Terrain:WriteVoxels(region, VOXEL, materials, fills)
end

local function writeLand(origin: Vector3, seed: number, theme: Theme)
	local size = CHUNK * VOXEL
	local reach = math.ceil((World.RADIUS + World.CLIFF) / size) * size
	for x = -reach, reach - size, size do
		for z = -reach, reach - size, size do
			writeChunk(origin, seed, theme, x, z)
			task.wait()
		end
	end
end

local onTerrain = RaycastParams.new()
onTerrain.FilterType = Enum.RaycastFilterType.Include
onTerrain.FilterDescendantsInstances = { Workspace.Terrain }

local function groundAt(origin: Vector3, place: World.Place): Vector3
	local above = origin + Vector3.new(place.x, World.HIGH + 20, place.z)
	local hit = Workspace:Raycast(above, Vector3.new(0, -200, 0), onTerrain)
	return if hit then hit.Position else origin + Vector3.new(place.x, 0, place.z)
end

local function piece(folder: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local new = Meshes.piece(design, at, scale, color)
	new.Parent = folder
	return new
end

local function addProp(folder: Instance, prop: Prop, ground: Vector3)
	local size = random:NextNumber(prop.from, prop.to)
	local color = prop.colors[random:NextInteger(1, #prop.colors)]
	-- A little into the ground, because hills aren't flat.
	local at = CFrame.new(ground - Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	if prop.design == "tree" then
		piece(folder, "trunk", at, Vector3.one * size * 0.75, nil)
		piece(folder, "pine", at, Vector3.one * size * 0.9, color)
	elseif prop.design == "toadstool" then
		local cap = Toadstool.build(folder, at, {
			height = size * random:NextNumber(2.2, 3.4),
			stem = size,
			cap = Vector3.one * size * 0.95,
			color = color,
			fades = true,
		})
		cap.CastShadow = size > 4
	else
		local new = piece(folder, prop.design, at, Vector3.new(size, size * (prop.tall or 1), size), color)
		if prop.isGlowing then
			new.Material = Enum.Material.Neon
			new.CastShadow = false
		end
	end
	if prop.solid then
		local width = size * prop.solid
		local wall = Instance.new("Part")
		wall.Name = "Solid"
		wall.Shape = Enum.PartType.Cylinder
		wall.Size = Vector3.new(16, width, width)
		wall.CFrame = CFrame.new(ground + Vector3.new(0, 6, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		wall.Transparency = 1
		wall.Anchored = true
		wall.CanQuery, wall.CanTouch = false, false
		wall.Parent = folder
	end
end

-- Players could climb the cliffs, so something they can't see stops them there.
local function addFence(folder: Instance, origin: Vector3)
	local count, far = 28, World.RADIUS + 14
	for step = 1, count do
		local turn = CFrame.new(origin) * CFrame.Angles(0, step / count * math.pi * 2, 0)
		local wall = Instance.new("Part")
		wall.Name = "Fence"
		wall.Size = Vector3.new(far * 2 * math.tan(math.pi / count) + 4, 260, 4)
		wall.CFrame = turn * CFrame.new(0, 80, -far)
		wall.Transparency = 1
		wall.Anchored = true
		wall.CanQuery, wall.CanTouch = false, false
		wall.Parent = folder
	end
end

-- Takes a few seconds, spread over many frames.
function Worlds.build(slot: number): Built
	local look = World.THEMES[random:NextInteger(1, #World.THEMES)]
	local theme = THEMES[look.id]
	local origin = FIRST + Vector3.new(BETWEEN * (slot - 1), 0, 0)
	local seed = random:NextNumber(0, 1_000)
	local folder = Instance.new("Folder")
	folder.Name = `World{slot}`
	folder.Parent = Workspace
	writeLand(origin, seed, theme)
	addFence(folder, origin)
	for step = 1, 9 do
		local angle = step / 9 * math.pi * 2
		local ground = groundAt(origin, { x = math.cos(angle) * 17, z = math.sin(angle) * 17 })
		local at = CFrame.new(ground) * CFrame.Angles(0, -angle, 0)
		piece(folder, "standingStone", at, Vector3.one * 1.7, rgb(150, 146, 150))
	end
	local built = 0
	for _, prop in theme.props do
		for _ = 1, prop.count do
			addProp(folder, prop, groundAt(origin, World.anywhere(roll, World.CLEARING + 8, World.RADIUS + 4)))
			built += 1
			if built % 25 == 0 then
				task.wait()
			end
		end
	end
	local spots = {}
	for index, place in World.hidingPlaces(roll, #Hunt.RARITIES) do
		local spot = Instance.new("Part")
		spot.Name = "Spot"
		spot.Size = Vector3.one
		spot.Position = groundAt(origin, place)
		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
		spot.Parent = folder
		spots[index] = spot
	end
	return {
		slot = slot,
		id = look.id,
		name = look.name,
		folder = folder,
		start = CFrame.new(groundAt(origin, { x = 0, z = 0 })),
		spots = spots,
		origin = origin,
	}
end

function Worlds.clear(world: Built)
	world.folder:Destroy()
	local size = (World.RADIUS + World.CLIFF) * 2 + 80
	local middle = CFrame.new(world.origin + Vector3.new(0, (World.HIGH + World.LOW) / 2, 0))
	local land = Vector3.new(size, World.HIGH - World.LOW + 8, size)
	Workspace.Terrain:FillBlock(middle, land, Enum.Material.Air)
end

return Worlds
