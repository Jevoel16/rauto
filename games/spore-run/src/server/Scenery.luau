local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Path = require(ReplicatedStorage.Shared.Path)

local Scenery = {}

-- The same path on every server.
local random = Random.new(11)
local map: any

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

local MOSS = rgb(122, 168, 90)
local SIGN_WOOD = rgb(122, 86, 60)
local DARK_WOOD = rgb(74, 52, 40)
local CREAM = rgb(246, 236, 212)

local function add(parent: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): MeshPart
	local mesh = Meshes.place(design, at, scale, color) :: MeshPart
	mesh.Parent = parent
	return mesh
end

local function hide(part: BasePart)
	part.Transparency = 1
	part.CastShadow = false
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
				if post:IsA("BasePart") and post.Name == "Post" and post.Transparency == 0 then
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
		add(boards, "puff", (boards :: Model):GetPivot() * CFrame.new(x, 6.3, 0), Vector3.new(3, 0.9, 2.4), MOSS)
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
	-- Two rows of lanterns that lead to the path.
	for step = 0, 5 do
		for _, x in { -16, 16 } do
			local place = Vector3.new(x, 0, 14 + step * 28)
			add(camp, "log", CFrame.new(place + Vector3.new(0, 3.5, 0)), Vector3.new(0.75, 7.2, 0.75), nil)
			local lamp = add(camp, "lantern", CFrame.new(place + Vector3.new(0, 6.9, 0)), Vector3.one * 1.1, nil)
			light(lamp, 0.45, 14)
		end
	end
end

-- Giant toadstools by the walls, in the colour of what guards the section.
local function addToadstool(parent: Instance, at: CFrame, size: number, color: Color3)
	add(parent, "stem", at, Vector3.new(size, size * 1.3, size), CREAM)
	add(parent, "gillsPale", at * CFrame.new(0, size * 0.75, 0), Vector3.one * size, nil)
	add(parent, "capRound", at * CFrame.new(0, size * 0.75, 0), Vector3.one * size, color)
end

local FOREST = { rgb(226, 88, 72), rgb(240, 160, 74), rgb(160, 116, 214), rgb(88, 158, 220) }

-- Giant toadstools in the gaps between the houses, against the wall.
local function dressHome()
	for _, side in { -1, 1 } do
		-- The gardens are 38 studs apart.
		for step = 0, 4 do
			local z = 21 + step * 38
			for _, beside in { -4.5, 4.5 } do
				local x = side * random:NextNumber(93, 98)
				local at = CFrame.new(x, 0, z + beside) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
				addToadstool(map.Camp, at, random:NextNumber(1.8, 3.4), FOREST[random:NextInteger(1, #FOREST)])
				local bush = CFrame.new(x - side * random:NextNumber(5, 8), 0, z + beside * 0.5)
				add(map.Camp, "bush", bush, Vector3.one * random:NextNumber(0.8, 1.4), MOSS)
			end
		end
	end
end

type Prop = { design: string, size: number, tall: number?, color: Color3?, count: number, glow: boolean? }

-- What stands along the walls of each section, in the order of Path.SECTIONS.
local PROPS: { { Prop } } = {
	{
		{ design = "bush", size = 2, color = rgb(116, 178, 84), count = 14 },
		{ design = "bush", size = 1.5, color = rgb(236, 178, 82), count = 6 },
		{ design = "rock", size = 1.6, color = rgb(152, 152, 146), count = 5 },
	},
	{
		{ design = "twistedRoot", size = 1.6, color = rgb(92, 72, 54), count = 8 },
		{ design = "puff", size = 5, tall = 1.6, color = rgb(110, 140, 72), count = 10 },
		{ design = "rock", size = 2, color = rgb(96, 100, 82), count = 6 },
	},
	{
		{ design = "puff", size = 7, tall = 4, color = rgb(176, 152, 208), count = 12 },
		{ design = "bush", size = 2.2, color = rgb(134, 108, 172), count = 8 },
	},
	{
		{ design = "pine", size = 0.9, color = rgb(214, 232, 240), count = 10 },
		{ design = "rock", size = 2.4, color = rgb(196, 214, 228), count = 6 },
		{ design = "crystal", size = 2.6, color = rgb(150, 206, 244), count = 6 },
	},
	{
		{ design = "standingStone", size = 1.6, color = rgb(172, 164, 146), count = 9 },
		{ design = "bush", size = 1.5, color = rgb(214, 190, 110), count = 9 },
	},
	{
		{ design = "bush", size = 2.2, color = rgb(244, 164, 184), count = 8 },
		{ design = "bush", size = 1.7, color = rgb(178, 150, 226), count = 8 },
		{ design = "ball", size = 4, color = rgb(250, 214, 120), count = 5 },
	},
	{
		{ design = "rock", size = 3, color = rgb(66, 50, 50), count = 9 },
		{ design = "crystal", size = 2.8, color = rgb(255, 128, 66), count = 7, glow = true },
		{ design = "flame", size = 2.4, color = rgb(255, 168, 82), count = 6, glow = true },
	},
	{
		{ design = "crystal", size = 3.4, color = rgb(132, 160, 255), count = 9, glow = true },
		{ design = "rock", size = 2.6, color = rgb(56, 58, 96), count = 7 },
		{ design = "puff", size = 5, tall = 2.4, color = rgb(92, 84, 156), count = 7 },
	},
}

local function besideWall(index: number): CFrame
	local side = if random:NextInteger(1, 2) == 1 then -1 else 1
	local x = side * random:NextNumber(Path.HALF - 8, Path.HALF - 2)
	local z = Path.startOf(index) - random:NextNumber(8, Path.LENGTH - 8)
	return CFrame.new(x, 0, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
end

-- The name over the way in, readable from both sides.
local function writeSign(sign: BasePart, section: Path.Section)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0.2
		gui.Parent = sign
		local lines = {
			{ text = section.name, y = 0.06, height = 0.52, color = CREAM },
			{ text = `{section.debuff}  -  Speed {section.speed}`, y = 0.6, height = 0.32, color = rgb(255, 208, 92) },
		}
		for _, line in lines do
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextColor3 = line.color
			label.Position = UDim2.fromScale(0.04, line.y)
			label.Size = UDim2.fromScale(0.92, line.height)
			label.Text = line.text
			label.Parent = gui
		end
	end
end

local function dressSection(index: number, section: Path.Section)
	local folder = map.Sections[section.id]
	for _, prop in PROPS[index] do
		for _ = 1, prop.count do
			local size = prop.size * random:NextNumber(0.75, 1.25)
			local lift = if prop.design == "ball" then size * 0.4 else 0
			local scale = Vector3.new(size, if prop.tall then prop.tall else size, size)
			local mesh = add(folder, prop.design, besideWall(index) * CFrame.new(0, lift, 0), scale, prop.color)
			if prop.glow then
				mesh.Material = Enum.Material.Neon
			end
		end
	end
	local wall = rgb(section.wall[1], section.wall[2], section.wall[3])
	for _ = 1, 4 do
		addToadstool(folder, besideWall(index), random:NextNumber(2.4, 4), wall:Lerp(rgb(236, 96, 80), 0.55))
	end
	-- Soft moss hides the hard edge on top of the walls.
	for _, side in { -1, 1 } do
		for step = 0, 11 do
			local z = Path.startOf(index) - 6 - step * 12.5
			local at = CFrame.new(side * (Path.HALF + 2), Path.WALL + 0.3, z)
			local green = rgb(section.ground[1], section.ground[2], section.ground[3])
			add(folder, "puff", at, Vector3.new(6.5, 2.2, 14), green)
		end
	end
end

function Scenery.setUp(hasMeshes: boolean)
	map = Workspace:WaitForChild("Map")
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.52
	clouds.Density = 0.45
	clouds.Color = rgb(255, 238, 220)
	clouds.Parent = Workspace.Terrain
	for _, section in Path.SECTIONS do
		writeSign(map.Sections[section.id].Arch.Sign, section)
	end
	if not hasMeshes then
		return
	end
	dressCamp()
	dressHome()
	dressSigns()
	for index, section in Path.SECTIONS do
		dressSection(index, section)
		task.wait()
	end
	dressWorlds()
end

return Scenery
