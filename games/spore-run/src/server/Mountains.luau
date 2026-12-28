local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Land = require(ReplicatedStorage.Shared.Land)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Path = require(ReplicatedStorage.Shared.Path)
local Toadstool = require(ReplicatedStorage.Shared.Toadstool)

-- The voxels of the terrain are this big, in studs, and this many are written at once.
local VOXEL, CHUNK = 4, 32
local SIZE = VOXEL * CHUNK
-- Above these heights the ground turns to rock, then to snow.
local ROCK, SNOW = 58, 122

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

type Plant = { design: string, from: number, to: number, colors: { Color3 }, isGlowing: boolean? }
type Look = { ground: Enum.Material, rock: Enum.Material, peak: Enum.Material, plants: { Plant } }

local Material = Enum.Material
-- Close to the floors next to them.
local COLORS: { [Enum.Material]: Color3 } = {
	[Material.Grass] = rgb(116, 172, 82),
	[Material.Ground] = rgb(170, 148, 206),
	[Material.LeafyGrass] = rgb(208, 150, 170),
	[Material.Mud] = rgb(118, 100, 74),
	[Material.Rock] = rgb(122, 116, 118),
}
local GREENS = { rgb(104, 160, 82), rgb(126, 178, 88), rgb(92, 146, 92) }

-- "pine", "tree" and "toadstool" are made of more than one design. A plant that is listed twice grows twice as often.
local HOME: Look = {
	ground = Material.Grass,
	rock = Material.Rock,
	peak = Material.Snow,
	plants = {
		{ design = "tree", from = 1, to = 1.6, colors = GREENS },
		{ design = "pine", from = 1.1, to = 1.9, colors = GREENS },
		{ design = "toadstool", from = 3, to = 6, colors = { rgb(226, 88, 72), rgb(240, 160, 74) } },
	},
}
-- In the order of Path.SECTIONS.
local LOOKS: { Look } = {
	HOME,
	{
		ground = Material.Mud,
		rock = Material.Slate,
		peak = Material.Rock,
		plants = {
			{ design = "bareTree", from = 1, to = 1.7, colors = { rgb(112, 92, 70) } },
			{ design = "tree", from = 1, to = 1.5, colors = { rgb(110, 134, 70), rgb(92, 116, 64) } },
			{ design = "toadstool", from = 3, to = 6, colors = { rgb(158, 98, 60) } },
		},
	},
	{
		ground = Material.Ground,
		rock = Material.Slate,
		peak = Material.Slate,
		plants = {
			{ design = "tree", from = 1, to = 1.7, colors = { rgb(168, 140, 208), rgb(140, 116, 184) } },
			{ design = "toadstool", from = 3, to = 7, colors = { rgb(156, 104, 206) } },
		},
	},
	{
		ground = Material.Snow,
		rock = Material.Glacier,
		peak = Material.Snow,
		plants = {
			{ design = "pine", from = 1.1, to = 2, colors = { rgb(214, 232, 240), rgb(188, 214, 226) } },
			{ design = "pine", from = 0.9, to = 1.5, colors = { rgb(142, 178, 176) } },
			{ design = "crystal", from = 3, to = 6, colors = { rgb(150, 206, 244) } },
		},
	},
	{
		ground = Material.Sand,
		rock = Material.Sandstone,
		peak = Material.Sandstone,
		plants = {
			{ design = "standingStone", from = 2, to = 4, colors = { rgb(186, 172, 140) } },
			{ design = "tree", from = 0.9, to = 1.4, colors = { rgb(206, 180, 92) } },
			{ design = "bareTree", from = 0.9, to = 1.4, colors = { rgb(150, 124, 92) } },
		},
	},
	{
		ground = Material.LeafyGrass,
		rock = Material.Rock,
		peak = Material.Snow,
		plants = {
			{
				design = "tree",
				from = 1,
				to = 1.7,
				colors = { rgb(244, 158, 186), rgb(232, 126, 166), rgb(250, 190, 206) },
			},
			{ design = "toadstool", from = 3, to = 7, colors = { rgb(214, 96, 168), rgb(250, 200, 110) } },
		},
	},
	{
		ground = Material.Basalt,
		rock = Material.Basalt,
		peak = Material.CrackedLava,
		plants = {
			{ design = "bareTree", from = 1, to = 1.8, colors = { rgb(92, 70, 66) } },
			{ design = "rock", from = 3, to = 7, colors = { rgb(78, 58, 58) } },
			{ design = "crystal", from = 3, to = 6, colors = { rgb(255, 128, 66) }, isGlowing = true },
		},
	},
	{
		ground = Material.Slate,
		rock = Material.Slate,
		peak = Material.Glacier,
		plants = {
			{ design = "toadstool", from = 3, to = 8, colors = { rgb(92, 104, 214), rgb(132, 96, 206) } },
			{ design = "crystal", from = 3, to = 7, colors = { rgb(132, 160, 255) }, isGlowing = true },
			{ design = "pine", from = 1, to = 1.7, colors = { rgb(70, 82, 132) } },
		},
	},
}

-- The land around the map, so it doesn't float. Written by code like the secret worlds, to keep the map file small.
local Mountains = {}

-- The same forest on every server.
local random = Random.new(23)

local function lookAt(x: number, z: number): Look
	local section = Land.sectionOf(x, z)
	return if section == 0 then HOME else LOOKS[section]
end

-- Returns false when there was nothing to write.
local function writeChunk(fromX: number, fromZ: number): boolean
	local heights, highest = table.create(CHUNK * CHUNK, Land.LOW), Land.LOW
	for x = 1, CHUNK do
		for z = 1, CHUNK do
			local atX, atZ = fromX + (x - 0.5) * VOXEL, fromZ + (z - 0.5) * VOXEL
			local away = Land.away(atX, atZ)
			if away > 0 and away <= Land.REACH then
				local high = Land.height(atX, atZ)
				heights[(x - 1) * CHUNK + z] = high
				highest = math.max(highest, high)
			end
		end
	end
	if highest == Land.LOW then
		return false
	end
	local tall = math.ceil((highest - Land.LOW) / VOXEL) + 1
	local materials, fills = table.create(CHUNK), table.create(CHUNK)
	for x = 1, CHUNK do
		local slabs, amounts = table.create(tall), table.create(tall)
		for y = 1, tall do
			slabs[y] = table.create(CHUNK, Material.Air)
			amounts[y] = table.create(CHUNK, 0)
		end
		for z = 1, CHUNK do
			local high = heights[(x - 1) * CHUNK + z]
			if high == Land.LOW then
				continue
			end
			local atX, atZ = fromX + (x - 0.5) * VOXEL, fromZ + (z - 0.5) * VOXEL
			local look = lookAt(atX, atZ)
			-- The lines between grass, rock and snow go up and down.
			local level = high + math.noise(atX / 24, atZ / 24, 2.3) * 22
			local material = if level > SNOW then look.peak elseif level > ROCK then look.rock else look.ground
			local cells = (high - Land.LOW) / VOXEL
			for y = 1, math.min(tall, math.ceil(cells)) do
				slabs[y][z] = material
				amounts[y][z] = math.clamp(cells - y + 1, 0, 1)
			end
		end
		materials[x], fills[x] = slabs, amounts
	end
	local corner = Vector3.new(fromX, Land.LOW, fromZ)
	local region = Region3.new(corner, corner + Vector3.new(SIZE, tall * VOXEL, SIZE))
	Workspace.Terrain:WriteVoxels(region, VOXEL, materials, fills)
	return true
end

local function writeLand()
	local side = math.ceil((Land.HOME_HALF + Land.REACH) / SIZE) * SIZE
	local far = math.floor((Path.END - Land.REACH) / SIZE) * SIZE
	-- From home outward, so new players see it first.
	for z = math.floor((Path.HOME + Land.REACH) / SIZE) * SIZE, far, -SIZE do
		for x = -side, side - SIZE, SIZE do
			if writeChunk(x, z) then
				task.wait()
			end
		end
	end
end

local function addPlant(folder: Folder, x: number, z: number)
	local plants = lookAt(x, z).plants
	local plant = plants[random:NextInteger(1, #plants)]
	local size = random:NextNumber(plant.from, plant.to)
	local color = plant.colors[random:NextInteger(1, #plant.colors)]
	local at = CFrame.new(x, Land.height(x, z) - 0.8, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	local function piece(design: string, scale: number, tint: Color3?)
		local new = Meshes.piece(design, at, Vector3.one * scale, tint)
		new.CastShadow = false
		if plant.isGlowing then
			new.Material = Material.Neon
		end
		new.Parent = folder
	end
	if plant.design == "pine" then
		piece("trunk", size * 0.85)
		piece("pine", size, color)
	elseif plant.design == "tree" then
		piece("trunk", size)
		piece(if random:NextInteger(1, 2) == 1 then "leavesA" else "leavesB", size, color)
	elseif plant.design == "toadstool" then
		Toadstool.build(folder, at, {
			height = size * random:NextNumber(2.2, 3.4),
			stem = size,
			cap = Vector3.one * size * 0.95,
			color = color,
		}).CastShadow =
			false
	else
		piece(plant.design, size, color)
	end
end

-- Close together at the edge and fewer toward the mountains.
local function plantForest()
	local folder = Instance.new("Folder")
	folder.Name = "Forest"
	folder.Parent = Workspace
	local planted = 0
	for z = Path.HOME + 110, Path.END - 110, -15 do
		for x = -230, 230, 15 do
			local atX, atZ = x + random:NextNumber(-6, 6), z + random:NextNumber(-6, 6)
			local away = Land.away(atX, atZ)
			if away < 7 or away > 125 or random:NextNumber() > 0.9 - away / 180 then
				continue
			end
			addPlant(folder, atX, atZ)
			planted += 1
			if planted % 20 == 0 then
				task.wait()
			end
		end
	end
end

-- The walls of the map still stop everyone, but the land takes their place for the eye.
local function hideWalls(map: Instance)
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and table.find({ "Wall", "HomeWall", "WallTop", "EndWall" }, part.Name) then
			part.Transparency = 1
			part.CastShadow = false
			part.CanQuery = false
		end
	end
end

-- Takes a few seconds, spread over many frames.
function Mountains.build()
	for material, color in COLORS do
		Workspace.Terrain:SetMaterialColor(material, color)
	end
	hideWalls(Workspace:WaitForChild("Map"))
	writeLand()
	plantForest()
end

return Mountains
