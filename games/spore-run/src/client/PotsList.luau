local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Garden = require(ReplicatedStorage.Shared.Garden)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)

local Events = require(script.Parent.Events)
local Pictures = require(script.Parent.Pictures)
local Ui = require(script.Parent.Ui)

-- What grows in each pot and how long it takes, next to the buttons on the right.
local PotsList = {}

type Bar = { fill: Frame, words: TextLabel, pot: any }

local frame: Frame
local content: ScrollingFrame
local yard: TextLabel
local bars: { Bar } = {}
local limits: { [string]: { fill: Frame, words: TextLabel } } = {}
local shownPots: { any } = {}
local isOpen = false

-- How far each upgrade is, and where it ends. Two in a row.
local function addLimits()
	local card = Ui.make("Frame", content, {
		Name = "Upgrades",
		LayoutOrder = 0,
		Size = UDim2.new(1, -6, 0, 58),
		BackgroundTransparency = 1,
	})
	Ui.make("UIGridLayout", card, {
		CellPadding = UDim2.fromOffset(6, 6),
		CellSize = UDim2.new(0.5, -3, 0, 26),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for order, id in { "pots", "yard", "water", "decor" } do
		local back = Ui.make("Frame", card, { LayoutOrder = order, BackgroundColor3 = Ui.INK })
		Ui.corner(back, 6)
		local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.ORANGE })
		Ui.corner(fill, 6)
		local words = Ui.text(back, "", {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
		})
		Ui.outline(words, 1.5)
		limits[id] = { fill = fill, words = words }
	end
end

function PotsList.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "PotsList",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -90, 0.5, -20),
		Size = UDim2.fromOffset(270, 300),
		BackgroundColor3 = Ui.PANEL,
		Active = true,
		Visible = false,
		ZIndex = 2,
	})
	Ui.corner(frame, 10)
	Ui.edge(frame, 3)
	local head = Ui.make("Frame", frame, { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Ui.RED })
	Ui.corner(head, 10)
	Ui.outline(
		Ui.text(head, "Pots", {
			Position = UDim2.fromOffset(12, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(0.5, 1),
			Font = Ui.TITLE,
			TextSize = 22,
			TextColor3 = Color3.new(1, 1, 1),
		}),
		2
	)
	yard = Ui.text(head, "", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(0.5, 1),
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	Ui.outline(yard, 1.5)
	content = Ui.make("ScrollingFrame", frame, {
		Position = UDim2.fromOffset(8, 50),
		Size = UDim2.new(1, -16, 1, -58),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	})
	Ui.list(content, 6)
	addLimits()
end

local function addRow(index: number, pot: any)
	local row = Ui.make("Frame", content, {
		LayoutOrder = index,
		Size = UDim2.new(1, -6, 0, 52),
		BackgroundColor3 = Ui.CARD,
	})
	Ui.corner(row, 7)
	if pot.status == "empty" then
		Ui.text(row, "Empty pot", {
			Position = UDim2.fromOffset(12, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, -20, 1, 0),
			TextColor3 = Ui.MUTED,
			TextSize = 15,
		})
		return
	end
	local kind = Kinds[pot.kind]
	local holder = Ui.make("Frame", row, {
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(48, 44),
		BackgroundTransparency = 1,
	})
	Pictures.mushroom(holder, pot.kind, MushroomModel.PORTRAIT_LOOKS, 44)
	Ui.text(row, kind.name, {
		Position = UDim2.fromOffset(60, 5),
		Size = UDim2.new(1, -66, 0, 18),
		TextColor3 = Colors.rarities[kind.rarity],
		TextWrapped = false,
	})
	local back = Ui.make("Frame", row, {
		Position = UDim2.fromOffset(60, 27),
		Size = UDim2.new(1, -70, 0, 18),
		BackgroundColor3 = Ui.INK,
	})
	Ui.corner(back, 6)
	local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GREEN })
	Ui.corner(fill, 6)
	local words = Ui.text(back, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	Ui.outline(words, 1)
	table.insert(bars, { fill = fill, words = words, pot = pot })
end

local function isSame(pots: { any }): boolean
	if #pots ~= #shownPots then
		return false
	end
	for index, pot in pots do
		local shown = shownPots[index]
		if shown.status ~= pot.status or shown.kind ~= pot.kind or shown.wakesAt ~= pot.wakesAt then
			return false
		end
	end
	return true
end

function PotsList.draw(state: any)
	if not isOpen then
		return
	end
	yard.Text = `Yard {state.yard.count}/{state.yard.room}`
	for id, limit in limits do
		local have, most = Garden.progress(state.gardenLevels, id)
		local isDone = have == most
		limit.words.Text = `{Garden.UPGRADES[id].name} {if isDone then "MAX" else `{have}/{most}`}`
		limit.fill.Size = UDim2.fromScale(have / most, 1)
		limit.fill.BackgroundColor3 = if isDone then Ui.GREEN else Ui.ORANGE
	end
	if isSame(state.pots) then
		return
	end
	shownPots, bars = state.pots, {}
	for _, child in content:GetChildren() do
		if child:IsA("GuiObject") and child.Name ~= "Upgrades" then
			child:Destroy()
		end
	end
	for index, pot in state.pots do
		addRow(index, pot)
	end
end

function PotsList.toggle(state: any)
	isOpen = not isOpen
	shownPots = {}
	if isOpen then
		PotsList.draw(state)
		Ui.pop(frame, 0.9)
	end
end

function PotsList.close()
	isOpen = false
end

-- Called often: the clocks run, and other pages take its place.
function PotsList.refresh(mayShow: boolean)
	frame.Visible = isOpen and mayShow
	if not frame.Visible then
		return
	end
	local now = Workspace:GetServerTimeNow()
	for _, bar in bars do
		if bar.pot.status == "ready" then
			bar.words.Text = "The yard is full"
			bar.fill.Size = UDim2.fromScale(1, 1)
			bar.fill.BackgroundColor3 = Ui.ORANGE
		else
			local left = math.max(0, bar.pot.wakesAt - now)
			bar.words.Text = Events.time(math.ceil(left))
			bar.fill.Size = UDim2.fromScale(1 - math.clamp(left / bar.pot.seconds, 0, 1), 1)
		end
	end
end

function PotsList.fit(isSmall: boolean)
	frame.Size = UDim2.fromOffset(270, if isSmall then 200 else 300)
	frame.Position = UDim2.new(1, if isSmall then -76 else -90, if isSmall then 0.42 else 0.5, -20)
end

return PotsList
