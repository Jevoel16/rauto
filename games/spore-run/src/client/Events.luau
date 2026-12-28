local Ui = require(script.Parent.Ui)

-- Short lines with a clock at the bottom right: the next Spore Rain, the quiz and running potions.
local Events = {}

type Row = { button: TextButton, name: TextLabel, clock: TextLabel }

local frame: Frame
local rows: { [string]: Row } = {}

function Events.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Events",
		AnchorPoint = Vector2.one,
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.fromOffset(196, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	Ui.list(frame, 6).HorizontalAlignment = Enum.HorizontalAlignment.Right
end

function Events.add(id: string, order: number, color: Color3, onPress: (() -> ())?)
	local button = Ui.make("TextButton", frame, {
		Name = id,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Ui.PANEL,
		BackgroundTransparency = 0.15,
		AutoButtonColor = onPress ~= nil,
		Active = onPress ~= nil,
		Text = "",
		Visible = false,
	})
	Ui.corner(button, 8)
	Ui.edge(button, 2)
	local function label(align: Enum.TextXAlignment, ink: Color3): TextLabel
		return Ui.text(button, "", {
			Position = UDim2.fromOffset(10, 0),
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(1, -20, 1, 0),
			TextColor3 = ink,
			TextWrapped = false,
			TextXAlignment = align,
		})
	end
	rows[id] = {
		button = button,
		name = label(Enum.TextXAlignment.Left, color),
		clock = label(Enum.TextXAlignment.Right, Ui.CREAM),
	}
	if onPress then
		button.Activated:Connect(function()
			Ui.onClick()
			onPress()
		end)
	end
end

function Events.time(seconds: number): string
	if seconds >= 3_600 then
		return `{seconds // 3_600}h {seconds % 3_600 // 60}m`
	end
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

-- Without a name the line is gone.
function Events.set(id: string, name: string?, clock: string?, isOn: boolean?)
	local row = rows[id]
	if not row then
		return
	end
	row.button.Visible = name ~= nil
	row.name.Text, row.clock.Text = name or "", clock or ""
	row.button.BackgroundColor3 = if isOn then Ui.PURPLE:Lerp(Ui.EDGE, 0.4) else Ui.PANEL
end

-- At the top on a phone, where the jump button needs the corner.
function Events.fit(isSmall: boolean)
	frame.AnchorPoint = Vector2.new(1, if isSmall then 0 else 1)
	frame.Position = if isSmall then UDim2.new(1, -78, 0, 6) else UDim2.new(1, -14, 1, -14)
	frame.Size = UDim2.fromOffset(if isSmall then 164 else 196, 0)
end

function Events.show(isShown: boolean)
	frame.Visible = isShown
end

return Events
