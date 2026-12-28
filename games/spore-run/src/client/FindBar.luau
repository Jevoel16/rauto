local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Finder = require(ReplicatedStorage.Shared.Finder)

local Ui = require(script.Parent.Ui)

local HEIGHT = 40
local BOX_WIDTH = 170
local CHIP_HEIGHT = 34

-- A search box with filters next to it. It sits outside the page, so a redraw never interrupts typing.
local FindBar = {}

local bar: Frame
local box: TextBox
local chips: Frame
local layout: UIListLayout
local find = Finder.new()
local filters: { string } = {}
local onChange: () -> ()

local function drawChips()
	for _, child in chips:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for order, name in filters do
		local isChosen = name == find.filter
		local chip = Ui.button(chips, name, if isChosen then Ui.AMBER else Ui.MUTED, function()
			find.filter = name
			drawChips()
			onChange()
		end)
		chip.Name = name
		chip.LayoutOrder = order
		chip.TextSize = 14
		chip.Size = UDim2.fromOffset(0, CHIP_HEIGHT)
		local padding = chip:FindFirstChildOfClass("UIPadding") :: UIPadding
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
	end
end

function FindBar.setUp(parent: Instance, top: number, changed: () -> ())
	onChange = changed
	bar = Ui.make("Frame", parent, {
		Name = "Find",
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 0, HEIGHT),
		BackgroundTransparency = 1,
		Visible = false,
	})
	box = Ui.make("TextBox", bar, {
		Name = "Search",
		Size = UDim2.fromOffset(BOX_WIDTH, HEIGHT),
		BackgroundColor3 = Ui.INK,
		TextColor3 = Ui.CREAM,
		PlaceholderColor3 = Ui.MUTED,
		PlaceholderText = "Search",
		Text = "",
		Font = Ui.BODY,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
	})
	Ui.corner(box, 6)
	Ui.pad(box, 10, 0)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if box.Text ~= find.text then
			find.text = box.Text
			onChange()
		end
	end)
	-- In as many rows as they need, so none is out of sight.
	chips = Ui.make("Frame", bar, {
		Name = "Filters",
		Position = UDim2.fromOffset(BOX_WIDTH + 8, 0),
		Size = UDim2.new(1, -BOX_WIDTH - 8, 1, 0),
		BackgroundTransparency = 1,
	})
	layout = Ui.list(chips, 6, true)
	layout.Wraps = true
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		bar.Size = UDim2.new(1, 0, 0, FindBar.height())
		onChange()
	end)
end

-- Starts over for a page. A search from another page would hide things for no clear reason.
function FindBar.reset(newFilters: { string }?)
	find = Finder.new()
	box.Text = ""
	filters = newFilters or {}
	drawChips()
end

function FindBar.height(): number
	return math.max(HEIGHT, layout.AbsoluteContentSize.Y)
end

function FindBar.show(isShown: boolean)
	bar.Visible = isShown
end

function FindBar.find(): Finder.Find
	return find
end

return FindBar
