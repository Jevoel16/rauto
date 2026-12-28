local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Capling = require(ReplicatedStorage.Shared.Capling)
local ItemParts = require(ReplicatedStorage.Shared.ItemParts)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)

local Lamps = require(script.Parent.Lamps)

local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end

local MOSS = rgb(122, 168, 90)
local WOOD = rgb(150, 108, 74)
local DARK_WOOD = rgb(112, 78, 54)
local CREAM = rgb(246, 236, 212)
local GOLD = rgb(248, 200, 84)
local WICKER = rgb(206, 158, 96)
local SACK = rgb(204, 178, 132)

type Stall = {
	awning: string,
	-- The rug, the banner and the scarf.
	color: Color3,
	-- A number in Kinds.
	keeper: number,
	name: string,
	-- One of them each time someone walks up.
	lines: { string },
}

local STALLS: { [string]: Stall } = {
	Shop = {
		awning = "awningBlue",
		color = rgb(74, 132, 206),
		keeper = 171,
		name = "Pip",
		lines = {
			"Hi there! New boots?",
			"Faster boots, farther trips!",
			"The far keepers are quick. Are you?",
			"Water your sprouts, they grow faster!",
		},
	},
	Merchant = {
		awning = "awningRed",
		color = rgb(202, 74, 62),
		keeper = 161,
		name = "Old Morel",
		lines = {
			"Show me what you found!",
			"Tasty ones only, please.",
			"I can smell a toxic one from here.",
			"Fresh from the path? I'll buy it!",
		},
	},
}

-- The market stalls at home. Each place is seen from its counter, with the customers toward -Z.
local Stalls = {}

local function add(stall: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local mesh = Meshes.piece(design, at, scale, color)
	mesh.Parent = stall
	return mesh
end

-- A plank with its long side along X.
local function plank(stall: Instance, at: CFrame, size: Vector3, color: Color3)
	add(stall, "signBoard", at, size, color)
end

-- Puts a whole model down, as big as asked, with its lowest point on the place.
local function put(stall: Instance, model: Model, at: CFrame, size: number)
	local _, full = model:GetBoundingBox()
	model:ScaleTo(model:GetScale() * size / math.max(full.X, full.Y, full.Z))
	local low, middle = math.huge, model:GetBoundingBox().Position
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			-- Half its height, however it is turned.
			local up = part.CFrame:VectorToObjectSpace(Vector3.yAxis)
			local half = (math.abs(up.X) * part.Size.X + math.abs(up.Y) * part.Size.Y + math.abs(up.Z) * part.Size.Z)
				/ 2
			low = math.min(low, part.Position.Y - half)
		end
	end
	model.WorldPivot = CFrame.new(middle.X, low, middle.Z)
	model:PivotTo(at)
	model.Parent = stall
end

local function mushroom(stall: Instance, kind: number, at: CFrame, size: number)
	put(stall, MushroomModel.build(kind, MushroomModel.PORTRAIT_LOOKS, Vector3.zero), at, size)
end

local function crate(stall: Instance, at: CFrame, color: Color3)
	for _, z in { -0.9, 0.9 } do
		for step = 0, 1 do
			plank(stall, at * CFrame.new(0, 0.42 + step * 0.72, z), Vector3.new(2.3, 0.62, 0.2), WOOD)
		end
	end
	for _, x in { -1.05, 1.05 } do
		local side = at * CFrame.new(x, 0.78, 0) * CFrame.Angles(0, math.pi / 2, 0)
		plank(stall, side, Vector3.new(1.8, 1.34, 0.2), DARK_WOOD)
	end
	add(stall, "puff", at * CFrame.new(0, 0.85, 0), Vector3.new(1.9, 0.9, 1.6), color)
end

local function sack(stall: Instance, at: CFrame, size: number)
	add(stall, "ball", at * CFrame.new(0, 0.7 * size, 0), Vector3.new(1.7, 1.6, 1.5) * size, SACK)
	add(
		stall,
		"bristles",
		at * CFrame.new(0, 1.6 * size, 0) * CFrame.Angles(math.pi, 0, 0),
		Vector3.new(0.9, 0.7, 0.9) * size,
		SACK
	)
	add(stall, "ring", at * CFrame.new(0, 1.4 * size, 0), Vector3.new(0.7, 1.2, 0.7) * size, DARK_WOOD)
end

local function coins(stall: Instance, at: CFrame, count: number)
	for step = 0, count - 1 do
		local place = at * CFrame.new(math.sin(step * 2.4) * 0.05, 0.06 + step * 0.12, math.cos(step * 1.7) * 0.05)
		add(stall, "rod", place, Vector3.new(0.62, 0.11, 0.62), GOLD)
	end
end

-- Weighs what players bring.
local function scales(stall: Instance, at: CFrame)
	add(stall, "rod", at * CFrame.new(0, 0.08, 0), Vector3.new(1, 0.16, 1), DARK_WOOD)
	add(stall, "rod", at * CFrame.new(0, 0.9, 0), Vector3.new(0.16, 1.7, 0.16), GOLD)
	add(
		stall,
		"rod",
		at * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.pi / 2 + 0.12),
		Vector3.new(0.12, 2.2, 0.12),
		GOLD
	)
	for _, side in { -1, 1 } do
		local x, y = side * 1.05, 1.7 + side * 0.13
		add(stall, "rod", at * CFrame.new(x, y - 0.4, 0), Vector3.new(0.05, 0.8, 0.05), GOLD)
		add(stall, "rod", at * CFrame.new(x, y - 0.82, 0), Vector3.new(0.9, 0.1, 0.9), GOLD)
	end
	mushroom(stall, 161, at * CFrame.new(-1.05, 0.8, 0), 0.75)
end

-- The room behind the counter.
local function build(stall: Instance, base: CFrame, look: Stall)
	for step = 0, 5 do
		local floor = base * CFrame.new(0, 0.06, -1.6 + step * 1.25) * CFrame.Angles(math.pi / 2, 0, 0)
		plank(stall, floor, Vector3.new(11.2, 1.2, 0.24), if step % 2 == 0 then WOOD else DARK_WOOD)
	end
	for step = 0, 6 do
		local color = WOOD:Lerp(DARK_WOOD, step * 3 % 4 / 3)
		local tall = 8.4 - step * 2 % 3 * 0.12
		plank(stall, base * CFrame.new(-4.5 + step * 1.5, tall / 2, 4.4), Vector3.new(1.46, tall, 0.3), color)
	end
	for _, x in { -5.1, 5.1 } do
		local side = base * CFrame.new(x, 0, 2.9) * CFrame.Angles(0, math.pi / 2, 0)
		for step = 0, 2 do
			local color = if step % 2 == 0 then DARK_WOOD else WOOD
			plank(stall, side * CFrame.new(0, 0.75 + step * 1.45, 0), Vector3.new(3, 1.4, 0.28), color)
		end
		add(stall, "log", base * CFrame.new(x, 4.4, 4.2), Vector3.new(0.6, 8.8, 0.6), nil)
	end
	-- Two shelves on each side, with room for the shopkeeper in between.
	for _, x in { -3.6, 3.6 } do
		for _, y in { 3.6, 5.9 } do
			local shelf = base * CFrame.new(x, y, 3.7) * CFrame.Angles(math.pi / 2, 0, 0)
			plank(stall, shelf, Vector3.new(2.7, 1.3, 0.22), DARK_WOOD)
		end
	end
	-- A rug where the customers stand.
	for step, width in { 7, 6.3 } do
		local at = base * CFrame.new(0, 0.05 + step * 0.05, -3.9) * CFrame.Angles(math.pi / 2, 0, 0)
		plank(stall, at, Vector3.new(width, width * 0.46, 0.12), if step == 1 then CREAM else look.color)
	end
	-- Cloth over the front of the counter, with a toadstool on it.
	plank(stall, base * CFrame.new(0, 1.9, -1.35), Vector3.new(3.4, 2.2, 0.14), look.color)
	add(stall, "rod", base * CFrame.new(0, 1.55, -1.45), Vector3.new(0.36, 0.8, 0.1), CREAM)
	add(stall, "dome", base * CFrame.new(0, 1.98, -1.45), Vector3.new(1.35, 0.8, 0.14), CREAM)
	-- Nobody walks through the shopkeeper or the goods.
	local solid = Instance.new("Part")
	solid.Name = "Solid"
	solid.Size = Vector3.new(10.6, 9, 3.4)
	solid.CFrame = base * CFrame.new(0, 4.5, 3)
	solid.Transparency = 1
	solid.Anchored = true
	solid.CanQuery, solid.CanTouch = false, false
	solid.Parent = stall
end

local function stock(stall: Instance, base: CFrame, name: string)
	-- Four places on the shelves, then the counter and the floor in front.
	local function shelf(index: number): CFrame
		local x, y = if index % 2 == 1 then -3.6 else 3.6, if index <= 2 then 3.72 else 6.02
		return base * CFrame.new(x, y, 3.6)
	end
	local counter = base * CFrame.new(0, 3.2, 0)
	if name == "Shop" then
		for index, items in
			{ { "lens", "charm" }, { "speedPotion", "can" }, { "basket", "boots" }, { "musicBox", "cauldron" } }
		do
			for side, item in items do
				put(
					stall,
					ItemParts.build(item),
					shelf(index) * CFrame.new(side * 1.3 - 1.95, 0, 0) * CFrame.Angles(0, math.pi, 0),
					1.25
				)
			end
		end
		put(
			stall,
			ItemParts.build("boots"),
			counter * CFrame.new(-3.4, 0, -0.2) * CFrame.Angles(0, math.pi - 0.3, 0),
			1.8
		)
		put(stall, ItemParts.build("can"), counter * CFrame.new(3.4, 0, -0.1) * CFrame.Angles(0, math.pi + 0.2, 0), 1.9)
		put(stall, ItemParts.build("lens"), counter * CFrame.new(2.1, 0, -0.6) * CFrame.Angles(0, math.pi, 0), 1.4)
		crate(stall, base * CFrame.new(-6.6, 0, -2.4) * CFrame.Angles(0, 0.2, 0), rgb(232, 196, 120))
		put(stall, ItemParts.build("boots"), base * CFrame.new(-6.6, 1.15, -2.4) * CFrame.Angles(0, 2.7, 0), 1.7)
		add(stall, "barrel", base * CFrame.new(6.7, 0, -2.2), Vector3.one * 0.75, nil)
		put(stall, ItemParts.build("rides"), base * CFrame.new(6.7, 1.9, -2.2) * CFrame.Angles(0, 0.6, 0), 3)
		return
	end
	-- Something of every colour, the rarest on top.
	for index, kinds in { { 21, 41 }, { 61, 131 }, { 11, 191 }, { 121, 31 } } do
		for side, kind in kinds do
			mushroom(stall, kind, shelf(index) * CFrame.new(side * 1.3 - 1.95, 0, 0), 1.25)
		end
	end
	scales(stall, counter * CFrame.new(3.1, 0, -0.1))
	coins(stall, counter * CFrame.new(1.3, 0, -0.7), 6)
	coins(stall, counter * CFrame.new(1.9, 0, -0.95), 3)
	add(stall, "basketBowl", counter * CFrame.new(-3.1, 0.5, 0), Vector3.new(2.3, 1, 2), WICKER)
	for step, kind in { 3, 101, 161 } do
		mushroom(stall, kind, counter * CFrame.new(-4.3 + step * 0.6, 0.55, step % 2 * 0.4 - 0.2), 1.1)
	end
	crate(stall, base * CFrame.new(6.7, 0, -2.4) * CFrame.Angles(0, -0.2, 0), MOSS)
	for step, kind in { 121, 41, 61 } do
		mushroom(stall, kind, base * CFrame.new(5.4 + step * 0.65, 1.05, -2.6 + step % 2 * 0.5), 1.2)
	end
	sack(stall, base * CFrame.new(-6.6, 0, -2.2), 1)
	sack(stall, base * CFrame.new(-7.9, 0, -1.4), 0.8)
end

local function ball(model: Model, name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = size
	part.CFrame = at
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Parent = model
	return part
end

-- A big mushroom with a face. Every screen moves it on its own: see client/Shopkeepers.
local function addKeeper(stall: any, base: CFrame, look: Stall)
	-- On a box, or the counter would hide the face.
	local at = base * CFrame.new(0, 1.5, 2.75)
	plank(stall, base * CFrame.new(0, 0.75, 2.75), Vector3.new(3, 1.5, 1.6), DARK_WOOD)
	local model = Capling.build(look.keeper, MushroomModel.PORTRAIT_LOOKS, "happy", CFrame.new())
	model.Name = "Shopkeeper"
	model:ScaleTo(1.75)
	-- A scarf in the colour of the stall.
	local scarf = Meshes.piece("ring", CFrame.new(0, 1.25, 0), Vector3.new(1.75, 3.4, 1.75), look.color)
	scarf.Parent = model
	for _, side in { -1, 1 } do
		ball(model, "Hand", Vector3.one * 0.85, CFrame.new(side * 1.45, 1.9, -0.95), CREAM)
	end
	model:PivotTo(at)
	model:SetAttribute("Lines", table.concat(look.lines, "|"))
	-- Screens move every part of it, so it has to arrive in one piece.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local tag = Instance.new("BillboardGui")
	tag.Name = "NameTag"
	tag.Size = UDim2.fromOffset(160, 24)
	tag.MaxDistance = 45
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 18
	label.TextStrokeTransparency = 0.4
	label.TextColor3 = CREAM
	label.Text = look.name
	label.Parent = tag
	-- On the front of the counter, where neither the cap nor the goods hide it.
	local spot = Instance.new("Attachment")
	spot.CFrame = stall.Counter.CFrame:ToObjectSpace(base * CFrame.new(0, 3.35, -1.9))
	spot.Parent = stall.Counter
	tag.Parent = spot
	CollectionService:AddTag(model, "Shopkeeper")
	model.Parent = stall
end

function Stalls.dress(camp: any)
	for name, look in STALLS do
		local stall = camp[name]
		local base = stall.Counter.CFrame * CFrame.new(0, -1.5, 0)
		stall.Counter.Transparency = 1
		stall.Counter.CastShadow = false
		for _, part in stall:GetChildren() do
			-- The flat goods and cloth from the map make room for better ones.
			if table.find({ "Awning", "Goods", "Basket", "Boot", "Lens" }, part.Name) then
				part:Destroy()
			end
		end
		add(stall, "counter", base, Vector3.one, nil)
		local cloth = base * CFrame.new(0, 9.7, 1.2) * CFrame.Angles(0, math.pi, 0)
		add(stall, look.awning, cloth, Vector3.new(1.08, 1, 1.05), nil)
		for step, x in { -6.6, 6.8 } do
			add(stall, "barrel", base * CFrame.new(x, 0, 1.4), Vector3.one * (0.85 + step * 0.08), nil)
		end
		for _, side in { -1, 1 } do
			local outward = CFrame.Angles(0, if side > 0 then 0 else math.pi, 0)
			Lamps.bracket(stall, base * CFrame.new(side * 4.75, 7.3, -1.75) * outward, 1.5, 0.95)
		end
		-- A crossbeam that carries the sign.
		local beam = base * CFrame.new(0, 8.5, -2) * CFrame.Angles(0, 0, math.pi / 2)
		add(stall, "log", beam, Vector3.new(0.55, 10.5, 0.55), nil)
		build(stall, base, look)
		stock(stall, base, name)
		addKeeper(stall, base, look)
	end
end

return Stalls
