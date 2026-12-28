local Events = require(script.Parent.Events)
local Ui = require(script.Parent.Ui)

-- The clock at the top of a secret world, with a dot for every mushroom in it.
local HuntView = {}

local HURRY_SECONDS = 60

local frame: Frame
local name: TextLabel
local clock: TextLabel
local boss: TextLabel
local row: Frame
local dots: { Frame } = {}
local shownFound = 0

function HuntView.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Hunt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Ui.PANEL,
		BackgroundTransparency = 0.1,
		Visible = false,
	})
	Ui.corner(frame, 12)
	Ui.pad(frame, 16, 8)
	Ui.edge(frame, 3)
	Ui.list(frame, 4).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local function line(order: number, size: number): TextLabel
		return Ui.text(frame, "", {
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(),
			Font = Ui.TITLE,
			TextSize = size,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	name, clock = line(1, 18), line(2, 34)
	Ui.outline(clock, 2)
	boss = line(4, 15)
	row = Ui.make("Frame", frame, {
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	})
	local list = Ui.list(row, 5)
	list.FillDirection = Enum.FillDirection.Horizontal
end

-- hunt: what the server says about it, or nil at home. speed: how fast the player is.
function HuntView.draw(hunt: any, speed: number, mayShow: boolean)
	frame.Visible = hunt ~= nil and mayShow
	if not hunt then
		shownFound = 0
		return
	end
	name.Text = `{hunt.name}: {hunt.found} of {hunt.most} found`
	clock.Text = if hunt.isOver then "All found!" else Events.time(hunt.seconds)
	clock.TextColor3 = if hunt.isOver then Ui.TOXIC elseif hunt.seconds <= HURRY_SECONDS then Ui.RED else Ui.CREAM
	boss.Visible = not hunt.isOver
	if hunt.boss.sleeps > 0 then
		boss.Text, boss.TextColor3 = `The boss wakes up in {hunt.boss.sleeps}`, Ui.CREAM
	else
		boss.Text = `Boss speed {hunt.boss.speed}, yours {speed}`
		boss.TextColor3 = if hunt.boss.speed >= speed then Ui.RED else Ui.AMBER
	end
	for index = 1, hunt.most do
		local dot = dots[index]
		if not dot then
			dot = Ui.make("Frame", row, { LayoutOrder = index, Size = UDim2.fromOffset(16, 16) })
			Ui.corner(dot, 8)
			dots[index] = dot
		end
		dot.Visible = true
		dot.BackgroundColor3 = if index <= hunt.found then Ui.AMBER else Ui.INK
	end
	if hunt.found > shownFound then
		Ui.pop(dots[hunt.found], 1.8)
	end
	-- A dot goes dark again when the boss takes what was found.
	for index = hunt.most + 1, #dots do
		dots[index].Visible = false
	end
	shownFound = hunt.found
end

return HuntView
