local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)

local Scenery = {}

-- Roblox draws the ground 2 studs above the top of a filled block.
local SURFACE = -2

local random = Random.new(5)
local terrain = Workspace.Terrain
local map: any
-- Low rises between the paths: { x, z, radius, height }.
local mounds: { { number } } = {}

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

local GREENS = { rgb(132, 184, 88), rgb(112, 168, 82), rgb(150, 192, 96) }
local GOLDS = { rgb(236, 178, 82), rgb(226, 150, 74), rgb(240, 200, 104) }
local PINES = { rgb(92, 150, 112), rgb(80, 136, 104), rgb(108, 162, 112) }
local BUSHES = { rgb(116, 168, 86), rgb(98, 152, 82), rgb(142, 178, 92) }

local function pick(list: { any }): any
	return list[random:NextInteger(1, #list)]
end

local function add(parent: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): MeshPart
	local mesh = Meshes.place(design, at, scale, color) :: MeshPart
	mesh.Parent = parent
	return mesh
end

-- Tagged so each player's screen can sway it, and named so a door tree can copy it.
local function addCanopy(tree: Instance, design: string, at: CFrame, scale: Vector3, color: Color3)
	local canopy = add(tree, design, at, scale, color)
	canopy.Name = "Canopy"
	canopy:SetAttribute("Design", design)
	CollectionService:AddTag(canopy, "Canopy")
end

local function hide(part: BasePart)
	part.Transparency = 1
	part.CastShadow = false
end

local function flat(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

-- How much the ground rises here.
local function rise(x: number, z: number): number
	local most = 0
	for _, mound in mounds do
		local dx, dz, radius, height = x - mound[1], z - mound[2], mound[3], mound[4]
		local distance = (dx * dx + dz * dz) / (radius * radius)
		if distance < 1 then
			-- The top of a big ball that sticks out of the ground by "height".
			local ball = (radius * radius + height * height) / (2 * height)
			most = math.max(most, math.sqrt(ball * ball - dx * dx - dz * dz) - ball + height)
		end
	end
	return most
end

-- Goes through every 4-stud cell of ground in a box, and lets "change" edit it.
local function editGround(middle: Vector3, size: Vector3, change: (Vector3, any, number) -> (any, number))
	local region = Region3.new(middle - size / 2, middle + size / 2):ExpandToGrid(4)
	local materials, amounts = terrain:ReadVoxels(region, 4)
	local corner = region.CFrame.Position - region.Size / 2
	for x = 1, materials.Size.X do
		for y = 1, materials.Size.Y do
			for z = 1, materials.Size.Z do
				local cell = corner + Vector3.new(x - 0.5, y - 0.5, z - 0.5) * 4
				materials[x][y][z], amounts[x][y][z] = change(cell, materials[x][y][z], amounts[x][y][z])
			end
		end
	end
	terrain:WriteVoxels(region, 4, materials, amounts)
end

-- Changes what the ground is made of in a circle, without changing its height.
local function paint(part: BasePart, material: Enum.Material)
	local radius, middle = part.Size.Y / 2, flat(part.Position)
	editGround(middle, Vector3.new(radius * 2 + 4, 8, radius * 2 + 4), function(cell, old, amount)
		local isInside = (flat(cell) - middle).Magnitude <= radius and amount > 0
		return if isInside then material else old, amount
	end)
	part:Destroy()
end

-- Digs a round hole and fills it with water, a little below the grass.
local function digPond(middle: Vector3, radius: number)
	local size = Vector3.new(radius * 2 + 4, 24, radius * 2 + 4)
	local region = Region3.new(middle - size / 2, middle + size / 2):ExpandToGrid(4)
	local cells = terrain:ReadVoxelChannels(region, 4, { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" })
	local corner = region.CFrame.Position - region.Size / 2
	for x, slice in cells.SolidOccupancy do
		for y, row in slice do
			for z in row do
				local cell = corner + Vector3.new(x - 0.5, y - 0.5, z - 0.5) * 4
				if (flat(cell) - middle).Magnitude <= radius then
					local isBed = cell.Y < -8
					cells.SolidMaterial[x][y][z] = if isBed then Enum.Material.Mud else Enum.Material.Air
					row[z] = if isBed then 1 else 0
					local water = if cell.Y > 0 then 0 elseif cell.Y > -4 then 0.4 else 1
					cells.LiquidOccupancy[x][y][z] = if isBed then 0 else water
				end
			end
		end
	end
	-- Reading adds the size, which writing refuses.
	cells.Size = nil
	terrain:WriteVoxelChannels(region, 4, cells)
end

local FLOORS = {
	MossyHollow = Enum.Material.LeafyGrass,
	OldMill = Enum.Material.Ground,
	FoggyMarsh = Enum.Material.Mud,
	PineRidge = Enum.Material.LeafyGrass,
	StoneArch = Enum.Material.Limestone,
	GiantGrove = Enum.Material.LeafyGrass,
	HeatherMoor = Enum.Material.Grass,
	LilyLake = Enum.Material.Grass,
	RedwoodHeights = Enum.Material.Ground,
}

local function buildGround()
	terrain:SetMaterialColor(Enum.Material.Grass, rgb(126, 172, 78))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, rgb(98, 146, 70))
	terrain:SetMaterialColor(Enum.Material.Ground, rgb(186, 150, 104))
	terrain:SetMaterialColor(Enum.Material.Mud, rgb(112, 104, 82))
	terrain:SetMaterialColor(Enum.Material.Limestone, rgb(186, 182, 160))
	Workspace.GlobalWind = Vector3.new(7, 0, 4)

	for _, part in map.Ground:GetChildren() do
		if part.Name == "Grass" then
			-- The ground above and around a cave is thin, so it doesn't show inside.
			local isWhole = part.Size.X == 120 and part.Size.Z == 120
			for _, cave in map.Landmarks:GetChildren() do
				if cave.Name == "Cave" and (flat(cave.Floor.Position) - flat(part.Position)).Magnitude < 180 then
					isWhole = false
				end
			end
			local depth = if isWhole then 14 else 2
			local place = CFrame.new(part.Position.X, SURFACE - depth / 2, part.Position.Z)
			terrain:FillBlock(place, Vector3.new(part.Size.X, depth, part.Size.Z), Enum.Material.Grass)
			part:Destroy()
		end
	end

	-- Keep rises away from anything that needs flat ground.
	local keep: { Vector3 } = {}
	for _, zone in map.Zones:GetChildren() do
		for _, spot in zone.Spots:GetChildren() do
			table.insert(keep, flat(spot.Position))
		end
	end
	for _, spot in map.PortalSpots:GetChildren() do
		table.insert(keep, flat(spot.Position))
	end
	for _, path in map.Ground:GetChildren() do
		if path.Name == "Path" then
			table.insert(keep, flat(path.Position))
		end
	end
	for _ = 1, 700 do
		local x, z = random:NextNumber(-730, 730), random:NextNumber(-730, 730)
		local radius = random:NextNumber(26, 60)
		local fits = math.abs(x) > 230 or math.abs(z) > 230
		for _, place in keep do
			if (place - Vector3.new(x, 0, z)).Magnitude < radius + 12 then
				fits = false
				break
			end
		end
		if fits and #mounds < 110 then
			local height = radius * random:NextNumber(0.07, 0.13)
			table.insert(mounds, { x, z, radius, height })
			local ball = (radius * radius + height * height) / (2 * height)
			-- Only the top of the ball is needed.
			local size = Vector3.new(radius * 2, height + 8, radius * 2)
			editGround(Vector3.new(x, height / 2, z), size, function(cell, old, amount)
				local depth = ball - (cell - Vector3.new(x, height - ball, z)).Magnitude
				local wanted = math.clamp(depth / 4, 0, 1)
				if wanted > amount then
					return Enum.Material.Grass, wanted
				end
				return old, amount
			end)
		end
	end
	task.wait()

	for _, zone in map.Zones:GetChildren() do
		local floor = zone:FindFirstChild("Floor")
		if floor then
			paint(floor, FLOORS[zone.Name] or Enum.Material.Grass)
		end
	end
	for _, path in map.Ground:GetChildren() do
		if path.Name == "Path" then
			paint(path, Enum.Material.Ground)
		end
	end
	paint(map.Camp.Clearing, Enum.Material.Ground)

	-- Ponds and the lake become real water.
	for _, pond in map.Landmarks:GetChildren() do
		if (pond.Name == "Pond" or pond.Name == "Lily") and pond:IsA("BasePart") and pond.Size.Y > 10 then
			local radius = pond.Size.Y / 2
			local middle = flat(pond.Position)
			digPond(middle, radius)
			pond:Destroy()
		end
	end
end

local function dressTree(tree: Model)
	local trunk = tree:FindFirstChild("Trunk") :: BasePart
	local base = flat(trunk.Position)
	base += Vector3.new(0, rise(base.X, base.Z) - 0.3, 0)
	local at = CFrame.new(base) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	local height = trunk.Size.X
	local color = tree:FindFirstChild("Leaves") and (tree:FindFirstChild("Leaves") :: BasePart).Color
	local isPine, isBare = tree:FindFirstChild("Needles") ~= nil, tree:FindFirstChild("Branch") ~= nil
	local isBirch = trunk.Color.R > 0.8
	for _, part in tree:GetChildren() do
		if part ~= trunk then
			part:Destroy()
		end
	end
	hide(trunk)
	trunk.CFrame += Vector3.new(0, base.Y, 0)
	local scale = Vector3.one * (height / 10)
	if isBare then
		add(tree, "bareTree", at, scale * Vector3.new(0.6, 0.85, 0.6), rgb(214, 208, 214))
	elseif isPine then
		add(tree, "trunk", at, scale, nil)
		addCanopy(tree, "pine", at, scale * 1.15, pick(PINES))
	elseif isBirch then
		add(tree, "birchTrunk", at, scale * 0.9, nil)
		addCanopy(tree, "birchLeaves", at, scale * 0.9, pick(GOLDS))
	else
		add(tree, "trunk", at, scale, nil)
		local isGold = color and color.R > 0.7
		local design = if random:NextInteger(1, 2) == 1 then "leavesA" else "leavesB"
		addCanopy(tree, design, at, scale, pick(if isGold then GOLDS else GREENS))
	end
end

local function dressRock(rock: BasePart)
	local size = rock.Size
	hide(rock)
	local at = CFrame.new(rock.Position + Vector3.new(0, rise(rock.Position.X, rock.Position.Z), 0))
		* rock.CFrame.Rotation
	local mesh = add(rock.Parent :: Instance, "rock", at, size * 0.62, rgb(206, 206, 198))
	mesh.Name = "RockMesh"
	mesh.Material = Enum.Material.Slate
end

local function dressUndergrowth(folder: Instance)
	for _, part in folder:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local lift = Vector3.new(0, rise(part.Position.X, part.Position.Z), 0)
		if part.Name == "Grass" then
			-- Real terrain grass replaces these.
			part:Destroy()
		elseif part.Name == "Bush" then
			local at = CFrame.new(flat(part.Position) + lift) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
			add(folder, "bush", at, Vector3.one * (part.Size.X * 0.32), pick(BUSHES))
			part:Destroy()
		elseif part.Name == "Rock" then
			dressRock(part)
			part:Destroy()
		else
			part.CFrame += lift
		end
	end
end

local function dressLandmarks()
	local tower = nil
	for _, thing in map.Landmarks:GetChildren() do
		if thing.Name == "Boulder" or thing.Name == "Boulder2" or thing.Name == "Stone" then
			dressRock(thing)
		elseif thing.Name == "Roof" then
			thing:Destroy()
		elseif thing.Name == "Tower" then
			tower = thing
		elseif thing.Name == "GiantTree" or thing.Name == "Redwood" then
			local trunk = thing.Trunk
			for _, part in thing:GetChildren() do
				if part.Name == "Leaves" then
					local at = CFrame.new(part.Position) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
					local color = if thing.Name == "Redwood" then pick(PINES) else pick(GREENS)
					-- The design's leaves float 12 studs above its origin.
					local scale = part.Size.X / 11
					add(
						thing,
						"leavesA",
						at * CFrame.new(0, -12 * scale * 0.8, 0),
						Vector3.new(scale, scale * 0.8, scale),
						color
					)
					part:Destroy()
				elseif part.Name == "Root" then
					part.Color = trunk.Color
				end
			end
		end
	end
	-- The far hills caught no light, so they get the same soft shape and a brighter green.
	for _, hill in map.Ground:GetChildren() do
		if hill.Name == "Hill" then
			hill.Material = Enum.Material.SmoothPlastic
			hill.Color = rgb(132, 176, 108):Lerp(rgb(150, 186, 150), random:NextNumber())
			hill.CastShadow = false
		end
	end
	if tower then
		local top = flat(tower.Position) + Vector3.new(0, 25.5, 0)
		add(map.Landmarks, "roof", CFrame.new(top), Vector3.one, nil)
	end
end

-- The portal worlds: snowy pines, tall embers of rock and giant toadstools.
local function dressWorlds()
	for _, world in map.Worlds:GetChildren() do
		for _, part in world:GetChildren() do
			if not part:IsA("BasePart") then
				continue
			end
			local base = part.Position - Vector3.new(0, part.Size.X / 2, 0)
			local turn = CFrame.Angles(0, random:NextNumber(0, 6), 0)
			if part.Name == "Trunk" then
				local scale = Vector3.one * (part.Size.X / 5)
				add(world, "trunk", CFrame.new(base) * turn, scale * 0.75, nil)
				add(world, "pine", CFrame.new(base) * turn, scale * 0.9, rgb(214, 232, 240))
				hide(part)
			elseif part.Name == "Needles" then
				part:Destroy()
			elseif part.Name == "Spire" then
				local mesh = add(world, "rock", part.CFrame, part.Size * Vector3.new(0.9, 0.72, 0.9), rgb(120, 92, 92))
				mesh.Material = Enum.Material.Basalt
				hide(part)
			elseif part.Name == "Stalk" then
				local height = part.Size.X
				local width = part.Size.Y
				add(world, "stem", CFrame.new(base), Vector3.new(width * 1.4, height / 2.3, width * 1.4), part.Color)
				hide(part)
			elseif part.Name == "Lamp" then
				local scale = part.Size.X / 2.6
				local under = CFrame.new(part.Position - Vector3.new(0, 2.5 * scale, 0))
				add(world, "capRound", under, Vector3.one * scale, part.Color)
				add(world, "gillsPale", under, Vector3.one * scale, nil)
				part:Destroy()
			end
		end
	end
end

local function light(parent: Instance, brightness: number, range: number)
	local glow = Instance.new("PointLight")
	glow.Color = rgb(255, 196, 112)
	glow.Brightness = brightness
	glow.Range = range
	glow.Parent = parent
end

local function dressCamp()
	local camp = map.Camp
	for name, design in { Merchant = "awningRed", Shop = "awningBlue" } do
		local stall = camp[name]
		local base = stall.Counter.CFrame * CFrame.new(0, -1.5, 0)
		for _, part in stall:GetChildren() do
			if part.Name == "Awning" then
				part:Destroy()
			end
		end
		add(
			stall,
			design,
			base * CFrame.new(0, 9.7, 1.2) * CFrame.Angles(0, math.pi, 0),
			Vector3.new(1.08, 1, 1.05),
			nil
		)
		for step, x in { -6.4, -7.9, 6.6 } do
			local place = base * CFrame.new(x, 0, 0.6 + step * 0.5)
			add(stall, "barrel", place, Vector3.one * (0.85 + step * 0.08), nil)
		end
		for _, x in { -4.6, 4.6 } do
			local lamp = add(stall, "lantern", base * CFrame.new(x, 5.4, -2.3), Vector3.one * 0.9, nil)
			light(lamp, 0.5, 11)
		end
	end
	local cauldron = camp.Cauldron
	local pot = cauldron.Pot
	hide(pot)
	cauldron.Rim:Destroy()
	add(cauldron, "cauldron", CFrame.new(flat(pot.Position) + Vector3.new(0, 0.6, 0)), Vector3.one, nil)
	cauldron.Brew.CFrame = CFrame.new(flat(pot.Position) + Vector3.new(0, 6, 0)) * cauldron.Brew.CFrame.Rotation
	-- Steam and bubbles, so the cauldron looks like it's cooking.
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(rgb(196, 236, 150))
	steam.Size = NumberSequence.new(1.2, 4)
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Lifetime = NumberRange.new(2, 3.5)
	steam.Speed = NumberRange.new(2.5)
	steam.Rate = 9
	steam.EmissionDirection = Enum.NormalId.Right
	steam.Parent = cauldron.Brew

	-- A ring of lanterns on posts around camp.
	for step = 1, 8 do
		local turn = step / 8 * math.pi * 2 + 0.2
		local place = Vector3.new(math.cos(turn) * 35, 0, math.sin(turn) * 35)
		local post = Instance.new("Part")
		post.Name = "LampPost"
		post.Anchored = true
		post.Size = Vector3.new(0.45, 7, 0.45)
		post.Position = place + Vector3.new(0, 3.5, 0)
		post.Color = rgb(96, 70, 52)
		post.Material = Enum.Material.Wood
		post.Parent = camp
		local lamp = add(camp, "lantern", CFrame.new(place + Vector3.new(0, 6.9, 0)), Vector3.one * 1.1, nil)
		light(lamp, 0.45, 14)
	end
end

local function addClouds()
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.52
	clouds.Density = 0.45
	clouds.Color = rgb(255, 238, 220)
	clouds.Parent = terrain
end

-- Turns the simple map into the storybook one. Without meshes only the ground and the sky change.
function Scenery.setUp(hasMeshes: boolean)
	map = Workspace:WaitForChild("Map")
	buildGround()
	addClouds()
	if not hasMeshes then
		return
	end
	for _, name in { "Trees", "FarTrees" } do
		for index, tree in map[name]:GetChildren() do
			dressTree(tree)
			if index % 150 == 0 then
				task.wait()
			end
		end
	end
	dressUndergrowth(map.Undergrowth)
	dressUndergrowth(map.FarUndergrowth)
	dressLandmarks()
	dressCamp()
	dressWorlds()
end

return Scenery
