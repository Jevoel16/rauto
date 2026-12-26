local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Atlas = require(ReplicatedStorage.Shared.Atlas)
local Zones = require(ReplicatedStorage.Shared.Zones)

local GardenView = require(script.Parent.GardenView)
local Ui = require(script.Parent.Ui)

local PAPER = Color3.fromRGB(232, 215, 174)
local WOODS = Color3.fromRGB(190, 196, 140)
local TREE = Color3.fromRGB(142, 160, 104)
local WATER = Color3.fromRGB(122, 172, 182)
local TRAIL = Color3.fromRGB(150, 112, 74)
local INK = Ui.WOOD_EDGE
local YOU = Color3.fromRGB(196, 52, 44)
local PLACES = {
	{ place = "ground", text = "On the ground", color = Color3.fromRGB(176, 104, 28) },
	{ place = "tree", text = "Up high", color = Color3.fromRGB(58, 104, 52) },
	{ place = "cave", text = "Underground", color = Color3.fromRGB(96, 72, 130) },
}

-- How many studs the small map shows from side to side.
local MINI_STUDS = 380
local EDGE = 5
local SIDE_COLUMN = 156

local MapPanel = {}

local player = Players.LocalPlayer
local screen: ScreenGui
local onOpen: () -> ()
local mini: TextButton
local miniLand: Frame
local miniLabels: { TextLabel } = {}
local miniYou: TextLabel
local frame: Frame
local sheet: Frame
local you: TextLabel
local placeText: TextLabel
local hint: TextLabel
local homes: { Frame } = {}
local zoneLabels: { [string]: { TextLabel } } = {}

local function round(parent: Instance, x: number, z: number, radius: number, color: Color3, order: number): Frame
	local across, down = Atlas.point(x, z)
	local size = radius / Atlas.HALF
	local new = Ui.make("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(across, down),
		Size = UDim2.fromScale(size, size),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = order,
	})
	Ui.make("UICorner", new, { CornerRadius = UDim.new(0.5, 0) })
	return new
end

-- Each kind of place has its own shape too, so the colour isn't the only difference.
local function addMark(parent: Instance, place: string, position: UDim2)
	for _, look in PLACES do
		if look.place == place then
			local mark = Ui.make("Frame", parent, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = position,
				Size = UDim2.fromOffset(9, 9),
				Rotation = if place == "tree" then 45 else 0,
				BackgroundColor3 = look.color,
				BorderSizePixel = 0,
				ZIndex = 5,
			})
			if place == "ground" then
				Ui.corner(mark, 5)
			end
		end
	end
end

local LABELS = {
	left = { anchor = Vector2.new(1, 0.5), x = -8, y = 0 },
	right = { anchor = Vector2.new(0, 0.5), x = 8, y = 0 },
	below = { anchor = Vector2.new(0.5, 0), x = 0, y = 6 },
	-- Clear of the clearing and of the arrow of someone who just joined.
	camp = { anchor = Vector2.new(0, 0.5), x = 16, y = 5 },
}

local function addLabel(parent: Instance, text: string, x: number, z: number, side: string): TextLabel
	local across, down = Atlas.point(x, z)
	local look = LABELS[side]
	return Ui.text(parent, text, {
		AnchorPoint = look.anchor,
		Position = UDim2.new(across, look.x, down, look.y),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		TextWrapped = false,
		TextSize = 13,
		TextColor3 = INK,
		TextStrokeColor3 = PAPER,
		TextStrokeTransparency = 0.2,
		ZIndex = 6,
	})
end

local function drawLand(parent: Frame): { TextLabel }
	-- The same trees every time.
	local random = Random.new(11)
	for _, zone in Atlas.ZONES do
		round(parent, zone.x, zone.z, zone.radius, WOODS, 2)
	end
	for _ = 1, 90 do
		local x = random:NextNumber(-Atlas.HALF, Atlas.HALF) * 0.96
		local z = random:NextNumber(-Atlas.HALF, Atlas.HALF) * 0.96
		if math.abs(x) + math.abs(z) > 70 then
			round(parent, x, z, random:NextNumber(7, 13), TREE, 1)
		end
	end
	for _, water in Atlas.WATER do
		round(parent, water.x, water.z, water.radius, WATER, 3)
	end
	for _, trail in Atlas.TRAILS do
		for _, dot in Atlas.dots(trail, 22) do
			round(parent, dot.x, dot.z, 4, TRAIL, 3)
		end
	end
	round(parent, 0, 0, 30, TRAIL, 3)
	local labels = { addLabel(parent, "Camp", 0, 0, "camp") }
	for _, zone in Atlas.ZONES do
		local across, down = Atlas.point(zone.x, zone.z)
		addMark(parent, zone.place, UDim2.fromScale(across, down))
		local label = addLabel(parent, zone.name, zone.x, zone.z, zone.label)
		zoneLabels[zone.name] = zoneLabels[zone.name] or {}
		table.insert(zoneLabels[zone.name], label)
		table.insert(labels, label)
	end
	return labels
end

local function addYou(parent: Instance, size: number): TextLabel
	return Ui.make("TextLabel", parent, {
		Name = "You",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = "▲",
		TextColor3 = YOU,
		TextSize = size,
		TextStrokeColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		ZIndex = 8,
	})
end

local function addPaper(parent: Instance, properties: { [string]: any }): Frame
	local paper = Ui.make("Frame", parent, { BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true })
	for name, value in properties do
		paper[name] = value
	end
	return paper
end

-- Shows the player's own garden on both maps.
local function addHome(parent: Frame)
	local mark = Ui.make("Frame", parent, {
		Name = "Home",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(13, 13),
		BackgroundColor3 = Ui.AMBER,
		BorderSizePixel = 0,
		ZIndex = 7,
		Visible = false,
	})
	Ui.corner(mark, 3)
	Ui.make("UIStroke", mark, { Color = INK, Thickness = 2 })
	table.insert(homes, mark)
end

local function placeHomes()
	local plot = GardenView.plot()
	if not plot then
		return
	end
	local across, down = Atlas.point(plot.Position.X, plot.Position.Z)
	for _, mark in homes do
		mark.Position = UDim2.fromScale(across, down)
		mark.Visible = true
	end
end

local function setUpMini()
	mini = Ui.make("TextButton", screen, {
		Name = "MiniMap",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		BackgroundColor3 = Ui.WOOD,
		Text = "",
		Visible = false,
	})
	Ui.corner(mini, 9)
	Ui.skin(mini, "board", 2)
	local paper = addPaper(mini, {
		Position = UDim2.fromOffset(EDGE, EDGE),
		Size = UDim2.new(1, -EDGE * 2, 1, -EDGE * 2),
	})
	miniLand = Ui.make("Frame", paper, {
		Size = UDim2.fromScale(Atlas.HALF * 2 / MINI_STUDS, Atlas.HALF * 2 / MINI_STUDS),
		BackgroundTransparency = 1,
	})
	miniLabels = drawLand(miniLand)
	addHome(miniLand)
	miniYou = addYou(paper, 26)
	mini.Activated:Connect(function()
		Ui.onClick()
		MapPanel.toggle()
	end)
end

local function setUpFull()
	frame = Ui.make("Frame", screen, {
		Name = "Map",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Ui.WOOD,
		Active = true,
		-- Over the messages, so none covers the south.
		ZIndex = 6,
		Visible = false,
	})
	Ui.corner(frame, 12)
	Ui.pad(frame, 12, 12)
	Ui.skin(frame, "board", 3)
	Ui.sprig(frame)
	sheet = addPaper(frame, { Name = "Sheet", SizeConstraint = Enum.SizeConstraint.RelativeYY })
	sheet.Size = UDim2.fromScale(1, 1)
	drawLand(sheet)
	addHome(sheet)
	you = addYou(sheet, 30)

	local column = Ui.make("Frame", frame, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, SIDE_COLUMN - 12, 1, 0),
		BackgroundTransparency = 1,
	})
	Ui.list(column, 6)
	Ui.text(column, "Map", { LayoutOrder = 1, Font = Ui.TITLE, TextSize = 24 })
	placeText = Ui.text(column, "", { LayoutOrder = 2, TextColor3 = Ui.AMBER })
	for order, look in PLACES do
		local line = Ui.make("Frame", column, {
			LayoutOrder = 2 + order,
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
		})
		-- On paper, because the marks are too dark for the wood.
		local chip = addPaper(line, { Size = UDim2.fromOffset(20, 20) })
		Ui.corner(chip, 4)
		addMark(chip, look.place, UDim2.fromScale(0.5, 0.5))
		Ui.text(line, look.text, { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 0, 20), TextSize = 14 })
	end
	local homeLine = Ui.make("Frame", column, {
		LayoutOrder = 9,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
	})
	local homeChip = Ui.make("Frame", homeLine, {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Ui.AMBER,
		BorderSizePixel = 0,
	})
	Ui.corner(homeChip, 3)
	Ui.make("UIStroke", homeChip, { Color = INK, Thickness = 2 })
	Ui.text(
		homeLine,
		"Your garden",
		{ Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 0, 20), TextSize = 14 }
	)
	local close = Ui.button(column, "Close", Ui.CREAM, function()
		MapPanel.hide()
	end)
	close.LayoutOrder = 10
	hint = Ui.text(column, "Press M to open or close it.", { LayoutOrder = 11, TextSize = 14, TextColor3 = Ui.MUTED })
end

local function step()
	if not mini.Visible and not frame.Visible then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	placeHomes()
	local at = character:GetPivot()
	local x, z = at.X, at.Z
	local isShown = Atlas.isInForest(x, z)
	local across, down = Atlas.point(x, z)
	local turn = math.deg(math.atan2(at.LookVector.X, -at.LookVector.Z))
	miniYou.Rotation, you.Rotation = turn, turn
	miniLand.Visible, you.Visible = isShown, isShown
	local zoom = miniLand.Size.X.Scale
	miniLand.Position = UDim2.fromScale(0.5 - across * zoom, 0.5 - down * zoom)
	-- The edge of the forest is a little past the edge of the paper.
	you.Position = UDim2.fromScale(math.clamp(across, 0.02, 0.98), math.clamp(down, 0.02, 0.98))
	local text = `You're in {Atlas.nameAt(x, z)}.`
	if placeText.Text ~= text then
		placeText.Text = text
	end
end

function MapPanel.setUp(gui: ScreenGui, opened: () -> ())
	screen, onOpen = gui, opened
	setUpMini()
	setUpFull()
	RunService.PreRender:Connect(step)
end

-- Sizes both maps for the screen. Returns how wide the small one is.
function MapPanel.fit(isSmall: boolean): number
	local side = if isSmall then 80 else 150
	-- On a computer it sits at the bottom, clear of Roblox's player list. On a phone the jump button is there.
	mini.AnchorPoint = Vector2.new(1, if isSmall then 0 else 1)
	mini.Position = if isSmall then UDim2.new(1, -12, 0, 8) else UDim2.new(1, -12, 1, -12)
	mini.Size = UDim2.fromOffset(side, side)
	for _, label in miniLabels do
		label.Visible = not isSmall
	end
	local room = screen.AbsoluteSize
	-- On a computer the item bar stays under it.
	local height = math.min(room.Y - (if isSmall then 16 else 100), room.X - SIDE_COLUMN - 40, 500)
	frame.Size = UDim2.fromOffset(height + SIDE_COLUMN, height)
	frame.Position = UDim2.new(0.5, 0, 0, if isSmall then 8 else (room.Y - 84 - height) / 2)
	hint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	return side
end

function MapPanel.setOpen(open: { [string]: boolean })
	for _, gate in Zones.GATES do
		for _, label in zoneLabels[gate.name] do
			label.Text = if open[gate.id] then gate.name else `{gate.name} (closed)`
		end
	end
end

function MapPanel.showMini(isShown: boolean)
	mini.Visible = isShown
end

function MapPanel.hide()
	frame.Visible = false
end

function MapPanel.toggle()
	if frame.Visible then
		MapPanel.hide()
		return
	end
	onOpen()
	frame.Visible = true
	Ui.pop(frame, 0.92)
end

function MapPanel.isOpen(): boolean
	return frame.Visible
end

return MapPanel
