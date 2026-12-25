local TweenService = game:GetService("TweenService")

local Ui = {}

Ui.MOSS = Color3.fromRGB(33, 43, 36)
Ui.BARK = Color3.fromRGB(52, 63, 52)
Ui.CREAM = Color3.fromRGB(246, 236, 212)
Ui.MUTED = Color3.fromRGB(178, 184, 164)
Ui.AMBER = Color3.fromRGB(240, 178, 74)
Ui.TOXIC = Color3.fromRGB(166, 222, 94)
Ui.RED = Color3.fromRGB(236, 124, 108)

Ui.TITLE = Enum.Font.Merriweather
Ui.BODY = Enum.Font.Nunito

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

-- A quick bounce, for panels that open and messages that arrive.
function Ui.pop(target: GuiObject, from: number)
	local scale = target:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", target, {})
	scale.Scale = from
	TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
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
		Size = UDim2.fromOffset(44, 40),
		BackgroundColor3 = color,
		Font = Ui.BODY,
		TextSize = 16,
		TextColor3 = Ui.MOSS,
		Text = text,
	})
	Ui.corner(button, 6)
	Ui.make("UIPadding", button, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
	button.Activated:Connect(function()
		Ui.onClick()
		Ui.pop(button, 0.9)
		onPress()
	end)
	button.Parent = parent
	return button
end

return Ui
