local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Zones = require(ReplicatedStorage.Shared.Zones)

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
	ThimbleDell = Enum.Material.LeafyGrass,
	OldMill = Enum.Material.Ground,
	FoggyMarsh = Enum.Material.Mud,
	OwlHill = Enum.Material.LeafyGrass,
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
	-- Gardens get a short lawn with a path through the middle.
	for _, plot in map.Gardens:GetChildren() do
		local reach = Plot.HALF * 3
		editGround(flat(plot.Position), Vector3.new(reach, 8, reach), function(cell, old, amount)
			local place = plot.CFrame:PointToObjectSpace(cell)
			if amount <= 0 or math.abs(place.X) > Plot.HALF or math.abs(place.Z) > Plot.HALF then
				return old, amount
			end
			return if math.abs(place.X) < 2.5 then Enum.Material.Ground else Enum.Material.LeafyGrass, amount
		end)
	end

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
	local mesh = add(rock.Parent :: Instance, "rock", at, size * 0.62, rgb(152, 152, 146))
	mesh.Name = "RockMesh"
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

-- A cap whose flat top is exactly where the part's top is, so nobody floats or sinks.
local function dressCap(part: BasePart, color: Color3)
	-- The design is 0.52 thick.
	local wide, tall = part.Size.Y / 2 / 1.6, part.Size.X / 0.52
	local scale = Vector3.new(wide, tall, wide)
	local at = CFrame.new(part.Position + Vector3.new(0, part.Size.X / 2 - 2.55 * tall, 0))
	add(part.Parent :: Instance, "capFlat", at, scale, color)
	add(part.Parent :: Instance, "gillsPale", at, scale, nil)
	hide(part)
end

local MOSS = rgb(122, 168, 90)

-- A fallen log with cushions of moss. The simple parts stay as something solid to climb.
local function dressLog(log: BasePart, moss: BasePart)
	hide(log)
	hide(moss)
	local lying = CFrame.Angles(0, 0, math.pi / 2)
	add(map.Landmarks, "log", log.CFrame * lying, Vector3.new(8.6, log.Size.X, 8.6), nil)
	for step = -2, 2 do
		local size = Vector3.new(random:NextNumber(7, 9), random:NextNumber(1.8, 2.6), random:NextNumber(5, 6.5))
		add(map.Landmarks, "puff", log.CFrame * CFrame.new(step * 4.8, 3.9, step % 2 - 0.5), size, pick(BUSHES))
	end
end

-- Motion.luau turns whatever is called "Sail" around the part called "Hub".
local function dressMill(tower: BasePart)
	local marks = map.Landmarks
	local foot = CFrame.new(flat(tower.Position))
	hide(tower)
	add(marks, "millTower", foot, Vector3.one, nil)
	add(marks, "roof", foot * CFrame.new(0, 25.5, 0), Vector3.one, nil)
	for _, sail in marks:GetChildren() do
		if sail.Name == "Sail" then
			add(marks, "millSail", sail.CFrame, Vector3.one, nil).Name = "Sail"
			sail:Destroy()
		end
	end
	local hub = marks.Hub
	hide(hub)
	local inward = if (tower.Position - hub.Position):Dot(hub.CFrame.RightVector) > 0 then 1 else -1
	local axle = hub.CFrame * CFrame.new(inward * 1.5, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
	add(marks, "rod", axle, Vector3.new(1.3, 5, 1.3), rgb(96, 70, 52))
	add(marks, "ball", hub.CFrame, Vector3.one * 2.8, rgb(140, 100, 70))
	local door = marks.Door
	hide(door)
	add(marks, "signBoard", door.CFrame, Vector3.new(4.6, 7.4, 0.8), rgb(74, 52, 40))
	add(marks, "signBoard", door.CFrame, Vector3.new(3.8, 6.8, 1.1), rgb(168, 116, 74))
	-- Both sides, because either one can be the outside.
	for _, side in { -1, 1 } do
		add(marks, "ball", door.CFrame * CFrame.new(1.2, -0.3, side * 0.65), Vector3.one * 0.5, rgb(240, 190, 84))
	end
end

-- The shelves in the giant trees are bracket mushrooms.
local SHELVES = { GiantTree = rgb(226, 160, 92), Redwood = rgb(240, 200, 146) }

local HEATHER = { rgb(255, 255, 255), rgb(255, 226, 236), rgb(226, 220, 255), rgb(255, 244, 224) }

-- Drifts of heather with open grass between them. Clear of the mushrooms, the trail and the stones.
local function plantHeather()
	local moor = assert(Zones.find("HeatherMoor"), "the moor is a zone")
	-- Clear of its hedge.
	local middle, reach = Vector3.new(moor.x, 0, moor.z), moor.radius - 8
	local keep: { { at: Vector3, room: number } } = {}
	for _, folder in { map.Zones.HeatherMoor.Spots, map.PortalSpots } do
		for _, spot in folder:GetChildren() do
			table.insert(keep, { at = flat(spot.Position), room = 7 })
		end
	end
	for _, stone in map.Landmarks:GetChildren() do
		if stone.Name == "Boulder2" then
			table.insert(keep, { at = flat(stone.Position), room = 7 })
		end
	end
	for _, path in map.Ground:GetChildren() do
		if path.Name == "Path" then
			table.insert(keep, { at = flat(path.Position), room = path.Size.Z / 2 + 2 })
		end
	end
	local planted = 0
	for _ = 1, 1_500 do
		local turn, away = random:NextNumber(0, math.pi * 2), math.sqrt(random:NextNumber()) * reach
		local place = middle + Vector3.new(math.cos(turn) * away, 0, math.sin(turn) * away)
		local isFree = planted < 260 and math.noise(place.X / 26, 11, place.Z / 26) > -0.08
		for _, one in keep do
			isFree = isFree and (place - one.at).Magnitude > one.room
		end
		if isFree then
			planted += 1
			local at = CFrame.new(place + Vector3.new(0, rise(place.X, place.Z), 0))
				* CFrame.Angles(0, random:NextNumber(0, 6), 0)
			add(map.Undergrowth, "heather", at, Vector3.one * random:NextNumber(1, 1.7), pick(HEATHER))
			-- They may touch, but not stand in each other.
			table.insert(keep, { at = place, room = 3 })
		end
	end
end

local function dressLandmarks()
	local tower = nil
	for _, thing in map.Landmarks:GetChildren() do
		if thing.Name == "Boulder" or thing.Name == "Stone" then
			dressRock(thing)
		elseif thing.Name == "Boulder2" then
			-- The stone circle on the moor.
			hide(thing)
			add(map.Landmarks, "standingStone", thing.CFrame, thing.Size * Vector3.new(0.9, 1, 0.7), rgb(150, 150, 146))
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
				elseif part.Name == "Shelf" then
					dressCap(part, SHELVES[thing.Name])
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
		dressMill(tower)
	end
	dressLog(map.Landmarks.Log, map.Landmarks.Moss)
end

-- Boards in the place of a flat square, for everyone who arrives there.
local function dressSpawn(spawn: BasePart)
	hide(spawn)
	local wide = spawn.Size.X / 6
	for step = 0, 5 do
		local at = spawn.CFrame
			* CFrame.new((step - 2.5) * wide, -0.02, 0)
			* CFrame.Angles(math.pi / 2, 0, random:NextNumber(-0.02, 0.02))
		local color = rgb(168, 124, 86):Lerp(rgb(140, 100, 70), random:NextNumber())
		add(
			spawn.Parent :: Instance,
			"signBoard",
			at,
			Vector3.new(wide * 0.96, spawn.Size.Z + random:NextNumber(-0.3, 0.5), 0.45),
			color
		)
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
				-- A little into the ground, because the rock gets narrower at the bottom.
				local at = part.CFrame - Vector3.new(0, part.Size.Y * 0.14, 0)
				add(world, "rock", at, part.Size * Vector3.new(0.9, 0.72, 0.9), rgb(84, 62, 60))
				hide(part)
			elseif part.Name == "Hill" then
				part.Material = Enum.Material.SmoothPlastic
			elseif part.Name == "Arrival" then
				dressSpawn(part)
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

local SIGN_WOOD = rgb(122, 86, 60)
local DARK_WOOD = rgb(74, 52, 40)

-- A soft board in the place of a flat one. The words stay on the hidden part.
local function dressBoard(sign: BasePart, color: Color3)
	hide(sign)
	-- Just thinner than the part, so the words sit in front of the wood.
	local size = Vector3.new(sign.Size.X + 0.3, sign.Size.Y + 0.3, sign.Size.Z * 0.85)
	add(sign.Parent :: Instance, "signBoard", sign.CFrame, size, color)
end

local function dressPost(post: BasePart)
	hide(post)
	local width = math.max(post.Size.X, post.Size.Z) * 1.7
	add(post.Parent :: Instance, "log", post.CFrame, Vector3.new(width, post.Size.Y + 0.2, width), nil)
end

local function dressSigns()
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Sign" then
			dressBoard(part, SIGN_WOOD)
			for _, post in (part.Parent :: Instance):GetChildren() do
				if not post:IsA("BasePart") or post.Transparency > 0 then
					continue
				end
				if post.Name == "Post" then
					dressPost(post)
				elseif post.Name == "SignPost" and (post.Position - part.Position).Magnitude < 9 then
					-- Ends just under the words instead of running through them.
					local bottom = post.Position.Y - post.Size.Y / 2
					local height = part.Position.Y - part.Size.Y / 2 + 0.2 - bottom
					post.Size = Vector3.new(post.Size.X, height, post.Size.Z)
					post.Position = Vector3.new(post.Position.X, bottom + height / 2, post.Position.Z)
					dressPost(post)
				end
			end
		end
	end
end

local function dressGoods(stall: Instance)
	for _, part in stall:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		-- The top of the counter is 3.2 high.
		local on = CFrame.new(part.Position.X, 3.15, part.Position.Z) * part.CFrame.Rotation
		if part.Name == "Goods" then
			local size = Vector3.one * part.Size.X * 0.42
			add(stall, "stem", on, size, rgb(246, 236, 212))
			add(stall, "capRound", on, size, part.Color)
		elseif part.Name == "Basket" then
			local upright = CFrame.new(on.Position)
			add(stall, "basketBowl", upright * CFrame.new(0, 0.6, 0), Vector3.new(1.8, 1.1, 1.8), rgb(206, 158, 96))
			add(
				stall,
				"ring",
				upright * CFrame.new(0, 1.1, 0) * CFrame.Angles(math.pi / 2, 0, 0),
				Vector3.new(1.6, 1.2, 1.6),
				rgb(206, 158, 96)
			)
		elseif part.Name == "Boot" then
			add(stall, "boot", on * CFrame.Angles(0, math.pi, 0), Vector3.one * 0.95, rgb(168, 104, 66))
		elseif part.Name == "Lens" then
			local stand = CFrame.new(on.Position) * CFrame.Angles(0, math.rad(95), 0)
			add(
				stall,
				"ring",
				stand * CFrame.new(0, 1.3, 0) * CFrame.Angles(math.pi / 2, 0, 0),
				Vector3.new(1.5, 1.6, 1.5),
				rgb(240, 190, 84)
			)
			local glass =
				add(stall, "ball", stand * CFrame.new(0, 1.3, 0), Vector3.new(1.25, 1.25, 0.14), rgb(188, 232, 244))
			glass.Transparency = 0.45
			add(stall, "rod", stand * CFrame.new(0, 0.3, 0), Vector3.new(0.24, 0.8, 0.24), SIGN_WOOD)
		else
			continue
		end
		part:Destroy()
	end
end

local function dressLeaderboards(boards: Instance)
	for _, part in boards:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		if part.Name == "Post" then
			dressPost(part)
		elseif part.Name == "Roof" then
			hide(part)
			-- Rows of soft shingles, each a little out of line.
			for step = 0, 8 do
				local at = part.CFrame
					* CFrame.new(-12 + step * 3, 0, 0)
					* CFrame.Angles(math.pi / 2, 0, random:NextNumber(-0.05, 0.05))
				local red = rgb(196, 88, 72):Lerp(rgb(166, 70, 60), random:NextNumber())
				add(boards, "signBoard", at, Vector3.new(3.15, 3, 0.5), red)
			end
		else
			dressBoard(part, DARK_WOOD)
		end
	end
	for _, x in { -11, 3.5, 10 } do
		add(boards, "puff", CFrame.new(x, 12.9, 32), Vector3.new(3, 0.9, 2.4), MOSS)
	end
end

local function dressCamp()
	local camp = map.Camp
	dressSpawn(camp.Spawn)
	dressLeaderboards(camp.Leaderboards)
	for name, design in { Merchant = "awningRed", Shop = "awningBlue" } do
		local stall = camp[name]
		local base = stall.Counter.CFrame * CFrame.new(0, -1.5, 0)
		hide(stall.Counter)
		add(stall, "counter", base, Vector3.one, nil)
		dressGoods(stall)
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
			add(stall, "bush", base * CFrame.new(x * 1.05, 0, -1.6), Vector3.one * 0.55, MOSS)
		end
		-- A crossbeam that carries the sign.
		local beam = base * CFrame.new(0, 8.5, -2) * CFrame.Angles(0, 0, math.pi / 2)
		add(stall, "log", beam, Vector3.new(0.55, 10.5, 0.55), nil)
	end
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
		post.Parent = camp
		dressPost(post)
		local lamp = add(camp, "lantern", CFrame.new(place + Vector3.new(0, 6.9, 0)), Vector3.one * 1.1, nil)
		light(lamp, 0.45, 14)
	end
end

local LAMP_DIM = 0.3

type Cave = { model: any, middle: Vector3, isCellar: boolean, keep: { Vector3 }, portals: { Vector3 } }

local function isClear(spots: { Vector3 }, place: Vector3, room: number): boolean
	for _, spot in spots do
		if (flat(place) - flat(spot)).Magnitude < room then
			return false
		end
	end
	return true
end

-- How far a place may be from the wall before the rock starts. Never closer than what players need.
local function isFree(cave: Cave, place: Vector3, room: number): boolean
	return isClear(cave.keep, place, room)
end

-- The height of the ramp under a place, or nil next to it.
local function rampAt(cave: Cave, place: Vector3): number?
	local ramp = cave.model.Ramp.Position
	if math.abs(place.Z - ramp.Z) > 10 then
		return nil
	end
	local along = (place.X - ramp.X)
	if math.abs(along) > 46 then
		return nil
	end
	return ramp.Y - along * 0.532
end

-- Turns the square room into a real cave: lumpy walls that lean into the ceiling, and rock under the ramp.
local function carveCave(cave: Cave)
	local wall = if cave.isCellar then Enum.Material.Ground else Enum.Material.Slate
	local patch = if cave.isCellar then Enum.Material.LeafyGrass else Enum.Material.Concrete
	local middle = cave.middle
	terrain:FillBlock(CFrame.new(middle.X, -50, middle.Z), Vector3.new(124, 8, 124), wall)
	editGround(Vector3.new(middle.X, -24, middle.Z), Vector3.new(124, 48, 124), function(cell, old, amount)
		local x, z = cell.X - middle.X, cell.Z - middle.Z
		local lump = math.noise(cell.X / 17, cell.Y / 13, cell.Z / 17)
		if cell.Y < -44 then
			-- Patches of another floor, with soft edges.
			local isPatch = amount > 0 and math.noise(cell.X / 21, 7, cell.Z / 21) > 0.12
			return if isPatch then patch else old, amount
		end
		local ramp = rampAt(cave, cell)
		if ramp then
			-- The ramp itself is rock, solid all the way down, with nothing above it.
			local under = math.clamp((ramp + 1 - cell.Y) / 4, 0, 1)
			return if under > 0 then wall else old, under
		end
		if cell.Y > -8 then
			return old, amount
		end
		local toWall = 61 - math.max(math.abs(x), math.abs(z))
		if cell.Y < -26 and not isFree(cave, cell, 8.5) then
			-- A thin layer hides the flat wall, except where a portal can open in it.
			local isBare = toWall < 5 and (cell.Y > -34 or isClear(cave.portals, cell, 6))
			return if isBare then wall else old, if isBare then 1 else amount
		end
		-- Corners fill up, so the room is no longer square.
		local corner = math.max(0, math.abs(x) + math.abs(z) - 88) * 0.8
		local lean = math.max(0, (cell.Y + 30) / 20) ^ 2 * 13
		local thick = 5 + lump * 7 + corner + lean
		local roof = 5 + math.noise(cell.X / 14, 3, cell.Z / 14) * 9
		local solid = math.max((thick - toWall) / 4, (roof - (-8 - cell.Y)) / 4)
		local filled = math.clamp(solid, 0, 1)
		return if filled > 0 then wall else old, math.max(filled, amount)
	end)
	cave.model.Floor:Destroy()
	hide(cave.model.Ramp)
end

local function hang(cave: Cave, tooth: BasePart, tint: Color3)
	local top = CFrame.new(tooth.Position.X, -8, tooth.Position.Z) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
	local length, width = tooth.Size.X + 5, tooth.Size.Y
	if rampAt(cave, tooth.Position) == nil then
		if cave.isCellar then
			-- Thin roots that come through the roof.
			local at = top * CFrame.new(0, -length / 2, 0)
			add(cave.model, "hangingRoot", at, Vector3.new(width * 1.6, length * 1.2, width * 1.6), tint)
		else
			local mesh = add(cave.model, "stalactite", top, Vector3.new(width * 1.7, length * 1.15, width * 1.7), tint)
			mesh.Material = Enum.Material.Slate
		end
	end
	tooth:Destroy()
end

local function dressCrystals(cave: Cave)
	local colors = { rgb(126, 214, 244), rgb(176, 150, 250), rgb(244, 156, 222) }
	for index, part in cave.model:GetChildren() do
		if part.Name == "Crystal" then
			local width = part.Size.X * random:NextNumber(1.5, 2.3)
			local size = Vector3.new(width, part.Size.Y * 1.15, width)
			local crystal = add(cave.model, "crystal", part.CFrame, size, colors[index % 3 + 1])
			-- A few glow by themselves, the rest catch the light on their sides.
			crystal.Material = if index % 4 == 0 then Enum.Material.Neon else Enum.Material.Glass
			crystal.CanCollide = true
			part:Destroy()
		elseif part.Name == "Lamp" then
			hide(part)
		end
	end
	-- Stone teeth that grow up from the floor, away from where mushrooms grow.
	for _ = 1, 60 do
		local x, z = random:NextNumber(-46, 46), random:NextNumber(-46, 46)
		local place = cave.middle + Vector3.new(x, -44.4, z)
		if isFree(cave, place, 9) and rampAt(cave, place) == nil then
			local height = random:NextNumber(2.5, 8)
			local at = CFrame.new(place) * CFrame.Angles(math.pi, random:NextNumber(0, 6), 0)
			local mesh =
				add(cave.model, "stalactite", at, Vector3.new(height * 0.7, height, height * 0.7), rgb(150, 144, 184))
			mesh.Material = Enum.Material.Slate
			table.insert(cave.keep, place)
		end
	end
end

-- Barrels, jars and lanterns, as if someone stores their mushrooms here.
local function dressCellar(cave: Cave)
	local count = 0
	for _, part in cave.model:GetChildren() do
		local floor = CFrame.new(part:GetPivot().Position.X, -44, part:GetPivot().Position.Z)
			* CFrame.Angles(0, random:NextNumber(0, 6), 0)
		if part.Name == "Crystal" then
			count += 1
			if count % 3 == 0 then
				add(cave.model, "barrel", floor, Vector3.one * random:NextNumber(1.2, 1.6), nil).CanCollide = true
			elseif count % 3 == 1 then
				local jar = add(
					cave.model,
					"bottle",
					floor * CFrame.new(1.4, 1, 0),
					Vector3.new(1.5, 2, 1.5),
					pick({ rgb(236, 176, 88), rgb(150, 206, 118), rgb(222, 112, 92) })
				)
				jar.Material = Enum.Material.Glass
			else
				add(
					cave.model,
					"rock",
					floor * CFrame.new(-1.5, 0.4, 1),
					Vector3.one * random:NextNumber(0.9, 1.6),
					rgb(176, 146, 116)
				)
			end
			part:Destroy()
		elseif part.Name == "Lamp" then
			hide(part)
			add(cave.model, "log", floor * CFrame.new(0, 2.7, 0), Vector3.new(0.6, 5.8, 0.6), nil)
			add(cave.model, "lantern", floor * CFrame.new(0, 5.5, 0), Vector3.one * 1.3, nil)
		elseif part.Name == "Root" then
			hide(part)
			local at = CFrame.new(part.Position) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
			add(cave.model, "twistedRoot", at, Vector3.new(part.Size.Y * 3.4, part.Size.X + 5, part.Size.Y * 3.4), nil)
		end
	end
end

-- An entrance like an old mine: piled stones, a beam across and two lanterns.
local function buildGate(cave: Cave, parts: { BasePart })
	local stone = if cave.isCellar then rgb(188, 168, 142) else rgb(158, 152, 188)
	for _, part in parts do
		if part.Size.Z > part.Size.Y then
			local beam = part.CFrame * CFrame.Angles(math.pi / 2, 0, 0)
			add(cave.model, "log", beam, Vector3.new(3, part.Size.Z + 3, 3), nil)
			for _, side in { -1, 1 } do
				local under = CFrame.new(part.Position) * CFrame.new(0, -4.4, side * 6)
				light(add(cave.model, "lantern", under, Vector3.one * 1.5, nil), 0.6, 18)
				add(
					cave.model,
					"puff",
					CFrame.new(part.Position) * CFrame.new(0, 1.3, side * 8),
					Vector3.new(3.4, 1.3, 7),
					MOSS
				)
			end
			if not cave.isCellar then
				for step = -1, 1 do
					local up = CFrame.new(part.Position)
						* CFrame.new(0, 2.6 - math.abs(step), step * 1.7)
						* CFrame.Angles(step * 0.4, 0, 0)
					add(cave.model, "crystal", up, Vector3.new(1.8, 5 - math.abs(step) * 1.6, 1.8), rgb(126, 214, 244)).Material =
						Enum.Material.Neon
				end
			end
		else
			local bottom = part.Position.Y - part.Size.Y / 2
			for step = 0, 5 do
				local size = 3.1 - step * 0.17
				local at = CFrame.new(part.Position.X, bottom + 0.6 + step * 2.7, part.Position.Z)
					* CFrame.Angles(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 6), 0)
				add(
					cave.model,
					"rock",
					at,
					Vector3.new(size, 2.6, size),
					stone:Lerp(rgb(120, 116, 120), random:NextNumber(0, 0.4))
				).Material =
					Enum.Material.Slate
			end
			add(
				cave.model,
				"bush",
				CFrame.new(part.Position.X + 2, 0, part.Position.Z),
				Vector3.one * 1.3,
				pick(BUSHES)
			)
		end
		hide(part)
	end
end

local function addDust(cave: Cave, color: Color3)
	local air = Instance.new("Part")
	air.Name = "Dust"
	air.Anchored = true
	air.CanCollide = false
	air.CanTouch = false
	air.CanQuery = false
	air.Transparency = 1
	air.Size = Vector3.new(100, 20, 100)
	air.Position = cave.middle + Vector3.new(0, -32, 0)
	local dust = Instance.new("ParticleEmitter")
	dust.Color = ColorSequence.new(color)
	dust.LightEmission = 0.8
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	dust.Lifetime = NumberRange.new(5, 9)
	dust.Speed = NumberRange.new(0.3, 0.9)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Rate = 16
	dust.Parent = air
	air.Parent = cave.model
end

local function dressCaves()
	terrain:SetMaterialColor(Enum.Material.Slate, rgb(128, 122, 164))
	terrain:SetMaterialColor(Enum.Material.Concrete, rgb(98, 92, 146))
	for _, model in map.Landmarks:GetChildren() do
		if model.Name ~= "Cave" then
			continue
		end
		local middle = flat(model.Floor.Position)
		local cave: Cave = { model = model, middle = middle, isCellar = middle.X < 0, keep = {}, portals = {} }
		for _, folder in { map.Zones, map.PortalSpots } do
			for _, spot in folder:GetDescendants() do
				if
					spot:IsA("BasePart")
					and spot:GetAttribute("Place") == "cave"
					and (spot.Position - middle).Magnitude < 130
				then
					table.insert(cave.keep, spot.Position)
					if folder == map.PortalSpots then
						table.insert(cave.portals, spot.Position)
					end
				end
			end
		end
		for _, part in model:GetChildren() do
			if part.Name == "Lamp" then
				table.insert(cave.keep, part.Position)
			end
		end
		carveCave(cave)
		local gate: { BasePart } = {}
		local tint = if cave.isCellar then rgb(255, 236, 214) else rgb(158, 150, 196)
		for _, part in model:GetChildren() do
			if part.Name == "Tooth" then
				hang(cave, part, tint)
			elseif part.Name == "Gate" then
				table.insert(gate, part)
			elseif part.Name == "Wall" or part.Name == "Ceiling" then
				-- Flat, but only a little of them shows.
				part.Material = if cave.isCellar then Enum.Material.Sand else Enum.Material.Slate
				part.Color = if cave.isCellar then rgb(176, 138, 92) else rgb(150, 156, 190)
			elseif part.Name == "Kerb" then
				part.Color = if cave.isCellar then rgb(150, 116, 88) else rgb(134, 130, 160)
				-- Loose stones hide the straight edge.
				local isLong = part.Size.X > part.Size.Z
				local length = math.max(part.Size.X, part.Size.Z)
				for step = 0, math.floor(length / 3.4) do
					local along = -length / 2 + step * 3.4
					local offset = if isLong then Vector3.new(along, 5.4, 0) else Vector3.new(0, 5.4, along)
					local at = CFrame.new(part.Position + offset) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
					add(model, "rock", at, Vector3.one * random:NextNumber(1.2, 2.8), part.Color).Material =
						Enum.Material.Slate
				end
			end
		end
		buildGate(cave, gate)
		-- The lamps were set for dark walls.
		for _, lamp in model:GetDescendants() do
			if lamp:IsA("PointLight") and lamp.Parent and lamp.Parent.Name == "Lamp" then
				lamp.Brightness *= LAMP_DIM
				lamp.Shadows = false
			end
		end
		if cave.isCellar then
			dressCellar(cave)
		else
			dressCrystals(cave)
		end
		addDust(cave, if cave.isCellar then rgb(255, 206, 130) else rgb(170, 220, 255))
	end
end

-- What stands on each landing of the climb, from the lowest up.
local LANDING_DECOR = {
	{ design = "bush", size = 1.6, color = rgb(116, 168, 86) },
	{ design = "bush", size = 1.4, color = rgb(226, 150, 74) },
	{ design = "crystal", size = 3, color = rgb(178, 150, 226) },
	{ design = "puff", size = 5, color = rgb(250, 240, 232) },
}

local function dressClimb()
	local climb = map.Landmarks.Climb
	for _, part in climb:GetChildren() do
		if part.Name == "Stem" then
			local base = CFrame.new(flat(part.Position))
			add(climb, "stem", base, Vector3.new(part.Size.Y * 1.4, part.Size.X / 2.3, part.Size.Y * 1.4), part.Color)
			hide(part)
		elseif part:GetAttribute("Landing") then
			local decor = LANDING_DECOR[part:GetAttribute("Landing")]
			local top = CFrame.new(part.Position + Vector3.new(0, part.Size.X / 2, 0))
			for index = 1, 5 do
				local at = top * CFrame.Angles(0, index * math.pi * 0.4, 0) * CFrame.new(0, 0, 15.5)
				local size = Vector3.one * decor.size * random:NextNumber(0.7, 1.2)
				add(climb, decor.design, at, size, decor.color)
			end
			dressCap(part, part.Color)
		elseif part.Name == "Step" then
			dressCap(part, part.Color)
		end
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
	plantHeather()
	dressCamp()
	dressSigns()
	dressCaves()
	dressClimb()
	dressWorlds()
end

return Scenery
