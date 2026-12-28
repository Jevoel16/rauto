local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Capling = require(ReplicatedStorage.Shared.Capling)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Garden = require(ReplicatedStorage.Shared.Garden)
local ItemParts = require(ReplicatedStorage.Shared.ItemParts)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Plot = require(ReplicatedStorage.Shared.Plot)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Toadstool = require(ReplicatedStorage.Shared.Toadstool)
local shorten = require(ReplicatedStorage.Shared.shorten)

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

local WOOD = rgb(140, 100, 70)
local DARK_WOOD = rgb(96, 70, 52)
local SOIL = rgb(92, 64, 46)
local GOLD = rgb(246, 196, 72)
local WICKER = rgb(206, 158, 96)
local CREAM = rgb(246, 236, 212)
local LAWN = rgb(150, 206, 128)
-- The dark soil that mushrooms like.
local YARD = rgb(134, 104, 118)
local STEM = rgb(240, 226, 200)
-- The caps of a garden, so everyone finds theirs from far away.
local CAPS = {
	rgb(226, 72, 62),
	rgb(240, 146, 58),
	rgb(152, 104, 214),
	rgb(66, 148, 222),
	rgb(232, 104, 158),
	rgb(66, 172, 142),
	rgb(236, 188, 62),
	rgb(116, 122, 222),
}
-- Where the soil in a pot ends.
local POT_TOP = 1.9
local MOSS = rgb(116, 168, 86)
local MOST_COINS = 8
-- After a buy, someone who stays gets the next one after this pause.
local AGAIN_SECONDS = 1.4
-- How often a pad looks again whether there are enough coins by now.
local RETRY_SECONDS = 0.5
local COLLECT_EVERY = 3
-- As long as the music in client/Sounds.
local DANCE_SECONDS = 29

type View = {
	base: BasePart,
	-- The colour of its caps.
	color: Color3,
	owner: Player?,
	sign: TextLabel,
	things: Folder,
	soils: { BasePart },
	-- What stands in each pot, so it is only rebuilt when that changes.
	shownPots: { Garden.Pot },
	plants: { [number]: Model },
	-- The ones in the yard, by their number.
	walkers: { [number]: Model },
	-- Opens the list of everyone in the yard.
	yardPrompt: ProximityPrompt?,
	pads: { [string]: { part: BasePart, name: TextLabel, price: TextLabel } },
	decor: Folder,
	shownLevels: { [string]: number }?,
	coins: { BasePart },
	basketLabel: TextLabel,
	spawn: SpawnLocation,
	standing: string?,
	-- When the pad under the owner buys, and whether it already said that coins are missing.
	buysAt: number,
	hasRefused: boolean,
	collectsAt: number,
	-- Who already watered each sprout. Everyone may do it once.
	watered: { [number]: { [number]: boolean } },
	musicBox: Model?,
	cauldron: Model?,
	dancesUntil: number,
}

type Handlers = {
	plant: (Player, number) -> (),
	-- Returns whether it was bought. A quiet try says nothing when there are too few coins.
	buy: (Player, string, isQuiet: boolean) -> boolean,
	collect: (Player) -> (),
	-- Returns false when nothing was watered.
	water: (helper: Player, owner: Player, pot: number) -> boolean,
	watered: (Player) -> (),
	dance: (Player) -> (),
	stopDance: (Player) -> (),
}

local Gardens = {}

local views: { View } = {}
local waterings = 0
local handlers: Handlers

local function part(parent: Instance, name: string, size: Vector3, at: CFrame, color: Color3): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Size = size
	new.CFrame = at
	new.Color = color
	new.Material = Enum.Material.SmoothPlastic
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Anchored = true
	new.CanCollide = false
	new.CanTouch = false
	new.CanQuery = false
	new.Parent = parent
	return new
end

local function disc(parent: Instance, name: string, width: number, height: number, at: CFrame, color: Color3): Part
	local new = part(parent, name, Vector3.new(height, width, width), at * CFrame.Angles(0, 0, math.pi / 2), color)
	new.Shape = Enum.PartType.Cylinder
	return new
end

local function piece(parent: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local new = Meshes.piece(design, at, scale, color)
	new.Parent = parent
	return new
end

local function text(parent: Instance, size: UDim2, at: UDim2, words: string): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.BuilderSansBold
	label.TextScaled = true
	label.TextColor3 = CREAM
	label.TextStrokeColor3 = rgb(38, 26, 19)
	label.TextStrokeTransparency = 0
	label.Size = size
	label.Position = at
	label.Text = words
	label.Parent = parent
	return label
end

-- The offset follows the axes of what it hangs on, and round parts lie on their side. So it gets an upright holder.
local function billboard(parent: BasePart, width: number, height: number, up: number, distance: number): BillboardGui
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(width, height)
	board.StudsOffsetWorldSpace = Vector3.new(0, up, 0)
	board.MaxDistance = distance
	-- Or it fills the screen of someone who stands next to it.
	board.DistanceLowerLimit = 18
	local holder = Instance.new("Attachment")
	holder.CFrame = parent.CFrame.Rotation:Inverse()
	holder.Parent = parent
	board.Parent = holder
	return board
end

local function at(view: View, spot: Plot.Spot, height: number): CFrame
	return view.base.CFrame * CFrame.new(spot.x, height, spot.z)
end

-- Two toadstools hold the sign over the way in.
local function addSign(parent: Instance, base: BasePart, color: Color3): TextLabel
	local front = base.CFrame * CFrame.new(0, 0, -Plot.HALF)
	for _, side in { -1, 1 } do
		Toadstool.build(parent, front * CFrame.new(side * 6.1, 0, 0), {
			height = 9.4,
			stem = 2,
			cap = Vector3.new(1.9, 1.7, 1.9),
			fades = true,
			color = color,
			spots = 6,
		})
	end
	piece(parent, "signBoard", front * CFrame.new(0, 7.8, 0), Vector3.new(11.8, 2, 0.5), WOOD)
	local board = part(parent, "SignText", Vector3.new(11, 1.7, 0.7), front * CFrame.new(0, 7.8, 0), WOOD)
	board.Transparency = 1
	local label
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.4
		gui.Parent = board
		local side = text(gui, UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.03, 0.1), "Free garden")
		side.Font = Enum.Font.FredokaOne
		if label then
			local other = side
			label:GetPropertyChangedSignal("Text"):Connect(function()
				other.Text = (label :: TextLabel).Text
			end)
		else
			label = side
		end
	end
	return label :: TextLabel
end

local function isHere(view: View, player: Player): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - view.base.Position).Magnitude <= Plot.HALF * 2
end

local function water(view: View, player: Player, index: number)
	local helpers = view.watered[index] or {}
	view.watered[index] = helpers
	if helpers[player.UserId] then
		handlers.watered(player)
	elseif handlers.water(player, view.owner :: Player, index) then
		helpers[player.UserId] = true
		-- Every screen shows the drops on this pot.
		waterings += 1
		view.base:SetAttribute("Watered", `{index} {waterings}`)
	end
end

local function addPot(view: View, index: number)
	local spot = Plot.POTS[index]
	-- A cap turned upside down on its stem, with soil in it.
	disc(view.things, "Pot", Plot.POT_WIDTH - 1, 1.4, at(view, spot, 0.7), STEM)
	disc(view.things, "Rim", Plot.POT_WIDTH, 0.7, at(view, spot, 1.5), view.color)
	for step = 1, 7 do
		local turn = at(view, spot, 1.5) * CFrame.Angles(0, step * math.pi * 2 / 7, 0)
		local dot =
			part(view.things, "Spot", Vector3.one * 0.5, turn * CFrame.new(Plot.POT_WIDTH / 2 - 0.1, 0, 0), CREAM)
		dot.Shape = Enum.PartType.Ball
	end
	local soil = disc(view.things, "Soil", Plot.POT_WIDTH - 0.6, 0.2, at(view, spot, POT_TOP - 0.1), SOIL)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Pot"
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		-- A cheater can trigger a prompt from anywhere.
		local pot = view.shownPots[index]
		if not pot or not view.owner or not isHere(view, player) then
			return
		elseif pot.status == "sprouting" then
			-- Visitors can help.
			water(view, player, index)
		elseif pot.status == "empty" and view.owner == player then
			handlers.plant(player, index)
		end
	end)
	-- Other players' screens only show it for watering.
	prompt:SetAttribute("Owner", if view.owner then view.owner.UserId else 0)
	CollectionService:AddTag(prompt, "GardenPrompt")
	prompt.Parent = soil
	view.soils[index] = soil
end

local function showPot(view: View, index: number, pot: Garden.Pot)
	if not view.soils[index] then
		addPot(view, index)
	end
	if view.plants[index] then
		view.plants[index]:Destroy()
		view.plants[index] = nil
	end
	view.shownPots[index] = pot
	local prompt = view.soils[index]:FindFirstChild("Pot") :: ProximityPrompt
	-- The very first one wakes up too soon to need water.
	prompt.Enabled = pot.status == "empty" or (pot.status == "sprouting" and pot.seconds > Garden.FIRST_SECONDS)
	prompt.ActionText = if pot.status == "sprouting" then "Water" else "Plant"
	if pot.status ~= "sprouting" then
		view.watered[index] = nil
	end
	prompt.ObjectText = if pot.status == "empty" then "" else Kinds[pot.kind].name
	if pot.status == "empty" then
		return
	end
	-- Nothing on it may tell whether it is toxic, also not while it waits for room.
	local plant = MushroomModel.build(pot.kind, pot.looks, Vector3.zero)
	plant.Name = "Sprout"
	plant:SetAttribute("WakesAt", if pot.status == "sprouting" then pot.wakesAt else 0)
	plant:SetAttribute("Seconds", if pot.status == "sprouting" then pot.seconds else 1)
	plant:SetAttribute("Full", plant:GetScale())
	plant:ScaleTo(plant:GetScale() * 0.25)
	plant:PivotTo(at(view, Plot.POTS[index], POT_TOP))
	CollectionService:AddTag(plant, "Sprout")
	plant.Parent = view.things
	view.plants[index] = plant
end

local function yardLevel(view: View): number
	return if view.shownLevels then view.shownLevels.yard else 0
end

-- One that walks in the yard. Every screen moves it by itself: see Plot.stroll.
local function addWalker(view: View, walker: Garden.Walker)
	local isGood = not walker.poisonous
	local x, z = Plot.stroll(walker.id, Workspace:GetServerTimeNow(), yardLevel(view))
	local place = view.base.CFrame * CFrame.new(x, 0.1, z)
	local model = Capling.build(walker.kind, MushroomModel.PORTRAIT_LOOKS, if isGood then "happy" else "grumpy", place)
	model:SetAttribute("Walker", walker.id)
	model:SetAttribute("BornAt", Workspace:GetServerTimeNow())
	local stem = model.PrimaryPart :: BasePart
	local rarity = Kinds[walker.kind].rarity
	local label = billboard(stem, 5.6, 1.7, 3.6 * model:GetScale(), 45)
	text(label, UDim2.fromScale(1, 0.5), UDim2.new(), Kinds[walker.kind].name).TextColor3 = Colors.rarities[rarity]
	local words = if isGood then `+{shorten(Rarities[rarity].income)}/s` else "Stinker"
	text(label, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.5), words).TextColor3 = if isGood
		then GOLD
		else rgb(166, 222, 94)
	CollectionService:AddTag(model, "Capling")
	model.Parent = view.things
	view.walkers[walker.id] = model
end

-- One for the whole yard, in the middle, so nobody has to run after a mushroom.
-- It only opens a page on the owner's screen. Taking one out is an action of its own.
local function addYardPrompt(view: View): ProximityPrompt
	local middle = part(view.things, "YardMiddle", Vector3.one, at(view, Plot.YARD, 2), CREAM)
	middle.Transparency = 1
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Yard"
	prompt.ActionText = "Take one out"
	prompt.ObjectText = "Your yard"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Owner", (view.owner :: Player).UserId)
	CollectionService:AddTag(prompt, "GardenPrompt")
	prompt.Parent = middle
	return prompt
end

local function showWalkers(view: View, yard: { Garden.Walker })
	local prompt = view.yardPrompt or addYardPrompt(view)
	view.yardPrompt = prompt
	prompt.Enabled = #yard > 0
	local here = {}
	for _, walker in yard do
		here[walker.id] = true
		if not view.walkers[walker.id] then
			addWalker(view, walker)
		end
	end
	for id, model in table.clone(view.walkers) do
		if not here[id] then
			model:Destroy()
			view.walkers[id] = nil
		end
	end
end

local function fence(folder: Instance, base: CFrame, color: Color3)
	local half, gate = Plot.HALF, Plot.GATE / 2
	-- Each stretch as a start and an end, in studs from the middle.
	local stretches = {}
	table.insert(stretches, { -half, -half, -gate - 1.2, -half })
	table.insert(stretches, { gate + 1.2, -half, half, -half })
	table.insert(stretches, { -half, half, half, half })
	for _, x in { -half, half } do
		table.insert(stretches, { x, -half, x, half })
	end
	for _, line in stretches do
		local from, to = Vector3.new(line[1], 0, line[2]), Vector3.new(line[3], 0, line[4])
		local length = (to - from).Magnitude
		local way = CFrame.lookAt(from:Lerp(to, 0.5), to)
		for _, height in { 1, 2 } do
			part(folder, "Rail", Vector3.new(0.25, 0.4, length), base * way * CFrame.new(0, height, 0), WOOD)
		end
		local wall = part(folder, "Wall", Vector3.new(0.4, 3, length), base * way * CFrame.new(0, 1.5, 0), WOOD)
		wall.Transparency = 1
		wall.CanCollide = true
		local steps = math.ceil(length / 3.4)
		for step = 0, steps do
			local place = from:Lerp(to, step / steps) + Vector3.new(0, 1.3, 0)
			part(folder, "Picket", Vector3.new(0.5, 2.6, 0.5), base * CFrame.new(place), STEM)
			local cap = base * CFrame.new(place + Vector3.new(0, 0.4, 0))
			piece(folder, "capRound", cap, Vector3.one * 0.42, color)
		end
	end
end

local GLOW = rgb(250, 168, 84)
local FLOWERS = { rgb(240, 130, 120), rgb(250, 196, 92), rgb(178, 150, 226) }

-- What each decoration level adds, on top of the ones before.
local DECOR: { (Instance, CFrame, Color3) -> () } = {
	fence,
	function(folder, base)
		for index, spot in { { -15, -15 }, { 15, -15 }, { -15, 9.8 }, { 15, 9.8 } } do
			local place = base * CFrame.new(spot[1], 0, spot[2])
			piece(folder, "bush", place, Vector3.one * 0.6, MOSS)
			for step = 1, 5 do
				local turn = place * CFrame.Angles(0, step * 1.256, 0) * CFrame.new(0.7, 1.3, 0)
				local flower = part(folder, "Flower", Vector3.one * 0.5, turn, FLOWERS[(index + step) % 3 + 1])
				flower.Shape = Enum.PartType.Ball
			end
		end
	end,
	function(folder, base)
		for _, spot in { { -9.6, -14.2 }, { 9.6, -14.2 }, { -15, 4.4 }, { 15, 4.4 } } do
			local lamp = Toadstool.build(folder, base * CFrame.new(spot[1], 0, spot[2]), {
				height = 3.6,
				stem = 0.7,
				cap = Vector3.one * 0.72,
				color = GLOW,
				noGills = true,
			})
			lamp.Material = Enum.Material.Neon
			local glow = Instance.new("PointLight")
			glow.Color = GLOW
			glow.Brightness = 0.7
			glow.Range = 14
			glow.Parent = lamp
		end
	end,
	function(folder, base, color)
		for _, side in { -1, 1 } do
			local place = base * CFrame.new(side * 14.8, 0, -5.4)
			Toadstool.build(folder, place, {
				height = 8.2,
				stem = 2.2,
				cap = Vector3.new(2.3, 2.2, 2.3),
				fades = true,
				color = color,
				spots = 7,
			})
			Toadstool.build(folder, place * CFrame.new(-side * 1.6, 0, 1.4), {
				height = 2.6,
				stem = 0.9,
				cap = Vector3.one * 0.8,
				color = color,
				spots = 5,
			})
		end
	end,
	function(folder, base)
		for index, spot in { { -15, -8.6 }, { 15, -8.6 }, { -15.2, 11.4 }, { 15.2, 11.4 } } do
			local place = base * CFrame.new(spot[1], 0, spot[2])
			local crystal =
				piece(folder, "crystal", place, Vector3.one * 2.2, if index % 2 == 0 then rgb(150, 206, 244) else GOLD)
			crystal.Material = Enum.Material.Glass
		end
		local cloud = part(folder, "Spores", Vector3.new(30, 0.2, 30), base * CFrame.new(0, 0.6, 0), GLOW)
		cloud.Transparency = 1
		local spores = Instance.new("ParticleEmitter")
		spores.Color = ColorSequence.new(GLOW, rgb(196, 160, 255))
		spores.Size = NumberSequence.new(0.28, 0)
		spores.Lifetime = NumberRange.new(4, 6)
		spores.Speed = NumberRange.new(0.8, 1.6)
		spores.SpreadAngle = Vector2.new(25, 25)
		spores.LightEmission = 0.6
		spores.Rate = 12
		spores.Parent = cloud
	end,
}

-- Soft soil with a low rail around it. It gets bigger with every upgrade.
local function showYard(view: View, level: number)
	local halfX, halfZ = Plot.yardHalf(level)
	halfX, halfZ = halfX + Plot.YARD_EDGE, halfZ + Plot.YARD_EDGE
	local middle = view.base.CFrame * CFrame.new(Plot.YARD.x, 0, Plot.YARD.z)
	part(view.decor, "Yard", Vector3.new(halfX * 2, 0.1, halfZ * 2), middle * CFrame.new(0, 0.12, 0), YARD)
	for _, side in { -1, 1 } do
		local long = middle * CFrame.new(0, 0.55, side * halfZ)
		part(view.decor, "YardRail", Vector3.new(halfX * 2, 0.22, 0.22), long, CREAM)
		local short = middle * CFrame.new(side * halfX, 0.55, 0)
		part(view.decor, "YardRail", Vector3.new(0.22, 0.22, halfZ * 2), short, CREAM)
		for _, end_ in { -1, 1 } do
			Toadstool.build(view.decor, middle * CFrame.new(side * halfX, 0, end_ * halfZ), {
				height = 1.3,
				stem = 0.6,
				cap = Vector3.one * 0.46,
				color = view.color,
				noGills = true,
			})
		end
	end
	-- Every screen reads how far they walk from this.
	view.base:SetAttribute("YardLevel", level)
end

local function showLevels(view: View, garden: Garden.Garden)
	view.shownLevels = garden.levels
	view.decor:ClearAllChildren()
	showYard(view, garden.levels.yard)
	for level = 1, garden.levels.decor do
		DECOR[level](view.decor, view.base.CFrame, view.color)
	end
	-- One barrel for each water level, next to its pad.
	for level = 1, garden.levels.water do
		local place = view.base.CFrame * CFrame.new(-15, 0, -1.6 + (level - 1) * 1.7)
		piece(view.decor, "barrel", place, Vector3.one * 0.6, nil)
	end
	for id, pad in view.pads do
		local price = Garden.nextPrice(garden, id)
		local have, most = Garden.progress(garden.levels, id)
		pad.part.Parent = view.things
		-- None once everything is bought. The pad stays, to show that this was all of it.
		pad.part:SetAttribute("Price", price)
		pad.name.Text = `{Garden.UPGRADES[id].name} {have}/{most}`
		pad.price.Text = if price then `{shorten(price)} coins` else "MAX"
	end
end

local function stopDance(view: View)
	view.dancesUntil = 0
	view.base:SetAttribute("DancesUntil", 0)
	local prompt = view.musicBox and view.musicBox:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt.ActionText = "Dance"
	end
	for _, guest in Players:GetPlayers() do
		if isHere(view, guest) then
			handlers.stopDance(guest)
		end
	end
end

-- The first press starts the music, and the next one turns it off.
local function dance(view: View, player: Player, prompt: ProximityPrompt)
	local now = Workspace:GetServerTimeNow()
	if not isHere(view, player) then
		return
	elseif now < view.dancesUntil then
		stopDance(view)
		return
	end
	local untilThen = now + DANCE_SECONDS
	view.dancesUntil = untilThen
	prompt.ActionText = "Turn off"
	task.delay(DANCE_SECONDS, function()
		-- Someone may have turned it off and on again since.
		if view.dancesUntil == untilThen then
			stopDance(view)
		end
	end)
	-- Every screen makes the Caplings dance until then.
	view.base:SetAttribute("DancesUntil", view.dancesUntil)
	for _, guest in Players:GetPlayers() do
		if isHere(view, guest) then
			handlers.dance(guest)
		end
	end
end

local function addMusicBox(view: View)
	local model = ItemParts.build("musicBox")
	model.Name = "MusicBox"
	-- The bottom of the box. Without this it turns along with its tilted horn.
	model.WorldPivot = CFrame.new(0, -0.9, 0)
	model:ScaleTo(1.7)
	model:PivotTo(at(view, Plot.MUSIC, 0))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Dance"
	prompt.ObjectText = "Music Box"
	-- Less than the pots next to it, so it doesn't answer in their place.
	prompt.MaxActivationDistance = 5
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		dance(view, player, prompt)
	end)
	prompt.Parent = model:FindFirstChildWhichIsA("BasePart")
	model.Parent = view.things
	view.musicBox = model
end

local function addCauldron(view: View)
	local model = Instance.new("Model")
	-- The client opens the basket at a station with this name.
	model.Name = "Cauldron"
	local base = at(view, Plot.CAULDRON, 0)
	local pot = piece(model, "cauldron", base * CFrame.new(0, 0.3, 0), Vector3.one * 0.46, nil)
	local brew = disc(model, "Brew", 2.2, 0.2, base * CFrame.new(0, 2.75, 0), rgb(150, 214, 96))
	brew.Material = Enum.Material.Neon
	for step = 1, 5 do
		local turn = base * CFrame.Angles(0, step * 1.256, 0) * CFrame.new(0.9, 0.35, 0)
		local color = if step % 2 == 0 then rgb(255, 190, 92) else rgb(255, 138, 66)
		piece(model, "flame", turn, Vector3.new(0.7, 1, 0.7), color).Material = Enum.Material.Neon
	end
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(rgb(196, 236, 150))
	steam.Size = NumberSequence.new(0.7, 2.2)
	steam.Transparency = NumberSequence.new(0.6, 1)
	steam.Lifetime = NumberRange.new(1.5, 2.5)
	steam.Speed = NumberRange.new(2)
	steam.Rate = 6
	-- The disc lies on its side.
	steam.EmissionDirection = Enum.NormalId.Right
	steam.Parent = brew
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Brew"
	prompt.ObjectText = "Cauldron"
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	-- Other players' screens hide it, because only the owner can brew here.
	prompt:SetAttribute("Owner", (view.owner :: Player).UserId)
	CollectionService:AddTag(prompt, "GardenPrompt")
	prompt.Parent = pot
	model.Parent = view.things
	view.cauldron = model
end

local function clear(view: View)
	view.watered, view.musicBox, view.cauldron, view.dancesUntil = {}, nil, nil, 0
	view.yardPrompt = nil
	view.base:SetAttribute("DancesUntil", 0)
	view.owner = nil
	view.base:SetAttribute("Owner", 0)
	view.sign.Text = "Free garden"
	view.shownLevels = nil
	view.shownPots, view.soils, view.plants, view.walkers = {}, {}, {}, {}
	view.decor:ClearAllChildren()
	for _, thing in view.things:GetChildren() do
		if thing.Name ~= "Pad" then
			thing:Destroy()
		end
	end
	for _, pad in view.pads do
		pad.part.Parent = nil
	end
	view.basketLabel.Text = ""
	for _, coin in view.coins do
		coin.Transparency = 1
	end
end

-- The house that every garden has, behind its pots, and small toadstools all around the lawn.
local function addHome(parent: Instance, base: CFrame, color: Color3)
	local house = base * CFrame.new(0, 0, 25)
	Toadstool.build(parent, house, {
		height = 8,
		stem = 11,
		cap = Vector3.new(6, 3.6, 6),
		fades = true,
		color = color,
		spots = 8,
	})
	-- Nobody walks through the wall.
	local wall = disc(parent, "HouseWall", 9.6, 8, house * CFrame.new(0, 4, 0), STEM)
	wall.Transparency = 1
	wall.CanCollide = true
	local front = house * CFrame.new(0, 0, -5)
	part(parent, "Door", Vector3.new(2.6, 3.2, 0.6), front * CFrame.new(0, 1.6, 0), WOOD)
	local arch = part(parent, "Door", Vector3.new(0.6, 2.6, 2.6), front * CFrame.new(0, 3.2, 0), WOOD)
	arch.Shape = Enum.PartType.Cylinder
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	part(parent, "Knob", Vector3.one * 0.4, front * CFrame.new(0.8, 1.9, -0.4), GOLD).Shape = Enum.PartType.Ball
	for _, side in { -1, 1 } do
		local window = house
			* CFrame.Angles(0, side * 0.72, 0)
			* CFrame.new(0, 5, -4.1)
			* CFrame.Angles(0, math.pi / 2, 0)
		for _, layer in { { 2.1, 0.5, WOOD }, { 1.6, 0.7, GLOW } } do
			local size = Vector3.new(layer[2], layer[1], layer[1])
			local pane = part(parent, "Window", size, window, layer[3])
			pane.Shape = Enum.PartType.Cylinder
			pane.Material = if layer[3] == GLOW then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
	-- Outside the line of the fence. Not in the way in.
	local function edge(x: number, z: number, step: number)
		local size = 0.5 + step * 7 % 5 * 0.09
		Toadstool.build(parent, base * CFrame.new(x, 0, z), {
			height = size * 2,
			stem = size,
			cap = Vector3.one * size,
			color = if step % 3 == 0 then STEM else color,
			noGills = true,
		})
	end
	local out = Plot.HALF + 1
	for step = 0, 7 do
		local along = -Plot.HALF + 1 + step * 4.3
		edge(-out, along, step)
		edge(out, along, step + 1)
		edge(along, out, step + 2)
		-- The front has a gap for the gate.
		if math.abs(along) > 8.5 then
			edge(along, -out, step + 3)
		end
	end
	for step = 0, 3 do
		local stone = base * CFrame.new(math.sin(step * 2) * 0.7, 0.1, -Plot.HALF - 2.4 - step * 3)
		disc(parent, "Step", 2.4, 0.16, stone, color:Lerp(CREAM, 0.35))
		disc(parent, "Step", 1.8, 0.2, stone, CREAM)
	end
end

local function build(base: BasePart, color: Color3): View
	-- A lighter lawn, so every garden shows where it ends.
	base.Transparency = 0
	base.Color = LAWN
	local fixed = Instance.new("Folder")
	fixed.Name = "Fixed"
	fixed.Parent = base
	addHome(fixed, base.CFrame, color)
	local things, decor = Instance.new("Folder"), Instance.new("Folder")
	things.Name, decor.Name = "Things", "Decor"
	things.Parent, decor.Parent = base, base

	local basket = base.CFrame * CFrame.new(Plot.BASKET.x, 0, Plot.BASKET.z)
	local mat = disc(fixed, "Basket", Plot.PAD_WIDTH + 0.6, 0.3, basket * CFrame.new(0, 0.12, 0), DARK_WOOD)
	disc(fixed, "BasketTop", Plot.PAD_WIDTH, 0.3, basket * CFrame.new(0, 0.18, 0), WICKER)
	local coins = {}
	for index = 1, MOST_COINS do
		local turn = basket * CFrame.Angles(0, index * 2.4, 0) * CFrame.new(0.35 + index * 0.13, 0, 0)
		local coin = disc(fixed, "Coin", 1.1, 0.25, turn * CFrame.new(0, 0.5 + index % 3 * 0.22, 0), GOLD)
		coin.Transparency = 1
		coins[index] = coin
	end
	local label = billboard(mat, 6, 1.3, 2.6, 60)
	local basketLabel = text(label, UDim2.fromScale(1, 1), UDim2.new(), "")
	basketLabel.TextColor3 = GOLD

	local pads = {}
	for id, spot in Plot.PADS do
		local pad = disc(things, "Pad", Plot.PAD_WIDTH, 0.3, base.CFrame * CFrame.new(spot.x, 0.15, spot.z), MOSS)
		local rim = base.CFrame * CFrame.new(spot.x, 0.1, spot.z)
		disc(pad, "PadRim", Plot.PAD_WIDTH + 0.9, 0.3, rim, color)
		for step = 1, 8 do
			local turn = rim * CFrame.Angles(0, step * math.pi / 4, 0) * CFrame.new(Plot.PAD_WIDTH / 2 + 0.2, 0.06, 0)
			part(pad, "Spot", Vector3.one * 0.42, turn, CREAM).Shape = Enum.PartType.Ball
		end
		pad:SetAttribute("Pad", id)
		CollectionService:AddTag(pad, "GardenPad")
		local board = billboard(pad, 5.4, 1.8, 2, 45)
		local name = text(board, UDim2.fromScale(1, 0.5), UDim2.new(), Garden.UPGRADES[id].name)
		local price = text(board, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0.5), "")
		price.TextColor3 = GOLD
		pads[id] = { part = pad, name = name, price = price }
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "GardenSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Transparency = 1
	spawn.Duration = 0
	spawn.Size = Vector3.new(4, 0.4, 4)
	spawn.CFrame = base.CFrame * CFrame.new(Plot.SPAWN.x, 0.2, Plot.SPAWN.z)
	spawn.Parent = fixed

	local view: View = {
		base = base,
		color = color,
		owner = nil,
		sign = addSign(fixed, base, color),
		things = things,
		soils = {},
		shownPots = {},
		plants = {},
		walkers = {},
		pads = pads,
		decor = decor,
		shownLevels = nil,
		coins = coins,
		basketLabel = basketLabel,
		spawn = spawn,
		standing = nil,
		buysAt = 0,
		hasRefused = false,
		collectsAt = 0,
		watered = {},
		musicBox = nil,
		cauldron = nil,
		dancesUntil = 0,
	}
	clear(view)
	return view
end

function Gardens.setUp(newHandlers: Handlers)
	handlers = newHandlers
	local folder = Workspace:WaitForChild("Map"):WaitForChild("Gardens")
	for index = 1, #folder:GetChildren() do
		views[index] = build(folder:WaitForChild(`Plot{index}`) :: any, CAPS[(index - 1) % #CAPS + 1])
	end
	if Players.MaxPlayers > #views then
		warn(`There are {#views} gardens for {Players.MaxPlayers} players. Set the server size to {#views}.`)
	end
end

local function viewOf(player: Player): View?
	for _, view in views do
		if view.owner == player then
			return view
		end
	end
	return nil
end

-- Returns false when every garden is taken.
function Gardens.claim(player: Player): boolean
	for index, view in views do
		if not view.owner then
			view.owner = player
			view.base:SetAttribute("Owner", player.UserId)
			view.sign.Text = `{player.DisplayName}'s garden`
			player:SetAttribute("Plot", index)
			player.RespawnLocation = view.spawn
			return true
		end
	end
	return false
end

function Gardens.free(player: Player)
	local view = viewOf(player)
	if view then
		clear(view)
	end
end

function Gardens.position(player: Player): Vector3?
	local view = viewOf(player)
	return if view then view.base.Position else nil
end

-- Where one of the yard walks right now.
function Gardens.walkerPosition(player: Player, id: number): Vector3?
	local view = viewOf(player)
	if not view or not view.walkers[id] then
		return nil
	end
	local x, z = Plot.stroll(id, Workspace:GetServerTimeNow(), yardLevel(view))
	return at(view, { x = x, z = z }, 0).Position
end

-- While it fights, it isn't in the yard.
function Gardens.hide(player: Player, id: number, isHidden: boolean)
	local view = viewOf(player)
	local model = view and view.walkers[id]
	if view and model then
		model.Parent = if isHidden then nil else view.things
	end
end

-- Makes the plot match the garden. Only what changed is rebuilt.
function Gardens.show(player: Player, garden: Garden.Garden, has: { musicBox: boolean, cauldron: boolean })
	local view = viewOf(player)
	if not view then
		return
	end
	if has.musicBox and not view.musicBox then
		addMusicBox(view)
	end
	if has.cauldron and not view.cauldron then
		addCauldron(view)
	end
	if view.shownLevels ~= garden.levels then
		showLevels(view, garden)
	end
	for index, pot in garden.pots do
		if view.shownPots[index] ~= pot then
			showPot(view, index, pot)
		end
	end
	showWalkers(view, garden.yard)
	local waiting = math.floor(garden.waiting)
	view.basketLabel.Text = if waiting > 0 then `{shorten(waiting)} {if waiting == 1 then "coin" else "coins"}` else ""
	-- The pile is full after ten minutes, long before the basket is.
	local pile = math.max(Garden.income(garden) * 600, 1)
	local shown = if waiting > 0 then math.clamp(math.ceil(waiting / pile * MOST_COINS), 1, MOST_COINS) else 0
	for index, coin in view.coins do
		coin.Transparency = if index <= shown then 0 else 1
	end
end

-- The server looks at where owners stand, so nobody can buy or collect from afar.
function Gardens.step()
	local now = os.clock()
	for _, view in views do
		local character = view.owner and view.owner.Character
		if not character then
			continue
		end
		local place = view.base.CFrame:PointToObjectSpace(character:GetPivot().Position)
		local standing: string? = nil
		if math.abs(place.Y) < 8 then
			if Plot.isOn(place.X, place.Z, Plot.BASKET, Plot.PAD_REACH) then
				standing = "basket"
			end
			standing = standing
				or Plot.padAt(place.X, place.Z, function(id)
					return view.pads[id].part:GetAttribute("Price") ~= nil
				end)
		end
		if standing ~= view.standing then
			view.standing, view.collectsAt = standing, now
			view.buysAt, view.hasRefused = now + Plot.STAND_SECONDS, false
		end
		local owner = view.owner :: Player
		if standing == "basket" then
			if now >= view.collectsAt then
				view.collectsAt = now + COLLECT_EVERY
				handlers.collect(owner)
			end
		elseif standing and now >= view.buysAt then
			local isBought = handlers.buy(owner, standing, view.hasRefused)
			view.hasRefused = not isBought
			view.buysAt = now + (if isBought then AGAIN_SECONDS else RETRY_SECONDS)
		end
	end
end

return Gardens
