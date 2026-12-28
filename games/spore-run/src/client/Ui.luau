local TweenService = game:GetService("TweenService")

local Ui = {}

-- INK is for words on light buttons and for the dark wells inside a card.
Ui.INK = Color3.fromRGB(30, 24, 38)
Ui.PANEL = Color3.fromRGB(56, 44, 72)
Ui.CARD = Color3.fromRGB(78, 63, 98)
Ui.EDGE = Color3.fromRGB(20, 15, 27)
Ui.CREAM = Color3.fromRGB(255, 244, 224)
Ui.MUTED = Color3.fromRGB(190, 178, 206)
Ui.AMBER = Color3.fromRGB(255, 200, 66)
Ui.TOXIC = Color3.fromRGB(172, 236, 84)
Ui.RED = Color3.fromRGB(240, 92, 92)
-- The colours of the big buttons.
Ui.GREEN = Color3.fromRGB(84, 190, 78)
Ui.BLUE = Color3.fromRGB(70, 150, 232)
Ui.PURPLE = Color3.fromRGB(158, 98, 220)
Ui.ORANGE = Color3.fromRGB(242, 142, 56)

Ui.TITLE = Enum.Font.FredokaOne
Ui.BODY = Enum.Font.BuilderSansBold

-- Set by the main script, so every button makes a sound.
Ui.onClick = function() end

function Ui.make(className: string, parent: Instance?, properties: { [string]: any }): any
	local new: any = Instance.new(className)
	for name, value in properties do
		new[name] = value
	end
	new.Parent = parent
	return new
end

-- The dark edge around everything that isn't flat on the panel. Call it after Ui.corner.
function Ui.edge(target: GuiObject, thickness: number): UIStroke
	return Ui.make("UIStroke", target, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Ui.EDGE,
		Thickness = thickness,
	})
end

-- A dark outline on the letters themselves, readable over any background.
function Ui.outline(label: GuiObject, thickness: number)
	Ui.make("UIStroke", label, { Color = Ui.EDGE, Thickness = thickness })
end

local function isLight(color: Color3): boolean
	return color.R * 0.3 + color.G * 0.59 + color.B * 0.11 > 0.5
end

-- A quick bounce, for panels that open and messages that arrive.
function Ui.pop(target: GuiObject, from: number)
	local scale = target:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", target, {})
	scale.Scale = from
	TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Ui.capital(word: string): string
	return string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2)
end

function Ui.corner(parent: GuiObject, radius: number)
	Ui.make("UICorner", parent, { CornerRadius = UDim.new(0, radius) })
end

function Ui.pad(parent: GuiObject, across: number, down: number)
	Ui.make("UIPadding", parent, {
		PaddingLeft = UDim.new(0, across),
		PaddingRight = UDim.new(0, across),
		PaddingTop = UDim.new(0, down),
		PaddingBottom = UDim.new(0, down),
	})
end

function Ui.list(parent: GuiObject, gap: number, across: boolean?): UIListLayout
	return Ui.make("UIListLayout", parent, {
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = if across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
	})
end

function Ui.text(parent: Instance, text: string, properties: { [string]: any }?): TextLabel
	local label = Ui.make("TextLabel", nil, {
		BackgroundTransparency = 1,
		Font = Ui.BODY,
		TextSize = 16,
		TextColor3 = Ui.CREAM,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		Text = text,
	})
	for name, value in properties or {} :: any do
		label[name] = value
	end
	label.Parent = parent
	return label
end

function Ui.button(parent: Instance, text: string, color: Color3, onPress: () -> ()): TextButton
	local button = Ui.make("TextButton", nil, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		BackgroundColor3 = color,
		Font = Ui.BODY,
		TextSize = 16,
		TextColor3 = if isLight(color) then Ui.INK else Color3.new(1, 1, 1),
		Text = text,
	})
	Ui.corner(button, 6)
	Ui.pad(button, 12, 0)
	Ui.make("UISizeConstraint", button, { MinSize = Vector2.new(44, 0) })
	Ui.edge(button, 1.5)
	button.Activated:Connect(function()
		Ui.onClick()
		Ui.pop(button, 0.9)
		onPress()
	end)
	button.Parent = parent
	return button
end

return Ui
