local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Extras = require(ReplicatedStorage.Shared.Extras)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local shorten = require(ReplicatedStorage.Shared.shorten)

local Pictures = require(script.Parent.Pictures)
local Ui = require(script.Parent.Ui)

-- Shop and Index on the left, speed and coins below them, and the garden's buttons on the right.
local Hud = {}

export type Choices = {
	shop: () -> (),
	index: () -> (),
	stats: () -> (),
	home: () -> (),
	pots: () -> (),
	awards: () -> (),
	wheel: () -> (),
}

type Button = { button: TextButton, badge: TextLabel }

local left: Frame
local right: Frame
local numbers: Frame
local numbersList: UIListLayout
local shop: Button
local index: Button
local home: TextButton
local pots: Button
local speed: TextLabel
local coins: TextLabel
local income: TextLabel
local shownCoins = 0

local function addPicture(parent: Instance, id: string, at: UDim2, size: UDim2)
	local view = Ui.make("ViewportFrame", parent, {
		Position = at,
		Size = size,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 186, 180),
		LightColor = Color3.fromRGB(255, 246, 226),
		LightDirection = Vector3.new(-0.6, -1, -1),
	})
	task.spawn(function()
		Meshes.wait()
		Pictures.fill(view, id)
	end)
end

-- The red dot in the corner.
local function addBadge(button: Instance): TextLabel
	local badge = Ui.text(button, "", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(206, 40, 52),
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 15,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	})
	Ui.corner(badge, 12)
	Ui.edge(badge, 2)
	return badge
end

local function addButton(parent: Instance, order: number, size: Vector2, color: Color3, onPress: () -> ()): TextButton
	local button = Ui.make("TextButton", parent, {
		LayoutOrder = order,
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = color,
		Text = "",
	})
	Ui.corner(button, 8)
	Ui.edge(button, 3)
	Ui.make("UIGradient", button, {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 196, 206)),
	})
	button.Activated:Connect(function()
		Ui.onClick()
		Ui.pop(button, 0.9)
		onPress()
	end)
	return button
end

local function addWide(order: number, name: string, picture: string, color: Color3, onPress: () -> ()): Button
	local button = addButton(left, order, Vector2.new(136, 48), color, onPress)
	button.Name = name
	addPicture(button, picture, UDim2.fromOffset(4, 4), UDim2.fromOffset(40, 40))
	local label = Ui.text(button, name, {
		Position = UDim2.fromOffset(50, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -54, 1, 0),
		Font = Ui.TITLE,
		TextSize = 24,
		TextColor3 = Color3.new(1, 1, 1),
		TextWrapped = false,
	})
	Ui.outline(label, 2)
	return { button = button, badge = addBadge(button) }
end

local function addSquare(order: number, name: string, picture: string, color: Color3, onPress: () -> ()): Button
	local button = addButton(right, order, Vector2.new(62, 62), color, onPress)
	button.Name = name
	addPicture(button, picture, UDim2.fromOffset(8, 2), UDim2.fromOffset(46, 42))
	local label = Ui.text(button, name, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, 0, 0, 18),
		TextSize = 15,
		TextColor3 = Color3.new(1, 1, 1),
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	Ui.outline(label, 1.5)
	return { button = button, badge = addBadge(button) }
end

local function addNumber(order: number, picture: string, size: number, color: Color3): TextLabel
	local row = Ui.make("Frame", numbers, {
		LayoutOrder = order,
		Size = UDim2.fromOffset(260, 38),
		BackgroundTransparency = 1,
	})
	addPicture(row, picture, UDim2.new(), UDim2.fromOffset(38, 38))
	local label = Ui.text(row, "", {
		Position = UDim2.fromOffset(44, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -44, 1, 0),
		Font = Ui.TITLE,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = false,
	})
	Ui.outline(label, 2.5)
	return label
end

function Hud.setUp(gui: ScreenGui, choose: Choices)
	left = Ui.make("Frame", gui, {
		Name = "Left",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, -30),
		Size = UDim2.fromOffset(136, 207),
		BackgroundTransparency = 1,
	})
	Ui.list(left, 9)
	shop = addWide(1, "Shop", "boots", Ui.GREEN, choose.shop)
	index = addWide(2, "Index", "notebook", Ui.BLUE, choose.index)
	home = Ui.button(left, "Go home", Ui.CREAM, choose.home)
	home.LayoutOrder = 4
	addWide(3, "Stats", "attackPotion", Ui.PURPLE, choose.stats)

	numbers = Ui.make("Frame", gui, {
		Name = "Numbers",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(260, 104),
		BackgroundTransparency = 1,
	})
	numbersList = Ui.list(numbers, 0)
	numbersList.Wraps = true
	speed = addNumber(1, "boots", 26, Ui.AMBER)
	coins = addNumber(2, "stats", 32, Ui.TOXIC)
	income = Ui.text(numbers, "", { LayoutOrder = 3, TextSize = 17, TextWrapped = false })
	Ui.outline(income, 1.5)

	right = Ui.make("Frame", gui, {
		Name = "Right",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, -30),
		Size = UDim2.fromOffset(62, 210),
		BackgroundTransparency = 1,
	})
	Ui.list(right, 10)
	pots = addSquare(1, "Pots", "pot", Ui.RED, choose.pots)
	addSquare(2, "Awards", "quiz", Ui.PURPLE, choose.awards)
	if Extras.rides then
		addSquare(3, "Wheel", "rides", Ui.ORANGE, choose.wheel)
	end
end

local function setBadge(one: Button, text: string)
	one.badge.Text = text
	one.badge.Visible = text ~= ""
end

-- newKinds: what the player found since they last looked in the Index. canBuy: whether the shop has something.
function Hud.draw(state: any, newKinds: number, canBuy: boolean)
	speed.Text = tostring(state.speed)
	coins.Text = shorten(state.coins)
	if state.coins > shownCoins then
		Ui.pop(coins, 1.12)
	end
	shownCoins = state.coins
	income.Text = `+{shorten(state.income)} a second`
	income.Visible = state.income > 0
	setBadge(shop, if canBuy then "!" else "")
	setBadge(index, if newKinds > 0 then tostring(math.min(newKinds, 99)) else "")
	local free = 0
	for _, pot in state.pots do
		free += if pot.status == "empty" then 1 else 0
	end
	-- Only worth a dot when there is something to plant.
	setBadge(pots, if free > 0 and #state.basket > 0 then tostring(free) else "")
end

-- homeText: what the button says, or nil without one.
function Hud.show(isShown: boolean, hasButtons: boolean, homeText: string?)
	numbers.Visible = isShown
	left.Visible = isShown and hasButtons
	right.Visible = isShown and hasButtons
	home.Visible = homeText ~= nil
	home.Text = homeText or ""
end

-- Smaller on a phone. The numbers move to the top there, because the thumbstick needs the corner.
function Hud.fit(isSmall: boolean)
	local size = if isSmall then 0.8 else 1
	for _, frame in { left, right, numbers } do
		local scale = frame:FindFirstChild("Fit") or Ui.make("UIScale", frame, { Name = "Fit" })
		scale.Scale = size
	end
	numbers.AnchorPoint = Vector2.new(0, if isSmall then 0 else 1)
	numbers.Position = if isSmall then UDim2.fromOffset(12, 0) else UDim2.new(0, 12, 1, -12)
	-- Speed and coins share a line there, so all four buttons fit between them and the thumbstick.
	numbersList.FillDirection = if isSmall then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	numbersList.VerticalAlignment = if isSmall then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
	for label, width in { [speed] = 92, [coins] = 160 } do
		(label.Parent :: Frame).Size = UDim2.fromOffset(if isSmall then width else 260, 38)
	end
	left.AnchorPoint = Vector2.new(0, if isSmall then 0 else 0.5)
	left.Position = if isSmall then UDim2.fromOffset(14, 52) else UDim2.new(0, 14, 0.5, -30)
	right.Position = UDim2.new(1, -14, if isSmall then 0.34 else 0.5, if isSmall then 0 else -30)
end

return Hud
