local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Paint = require(ReplicatedStorage.Shared.Paint)

local Ui = {}

Ui.MOSS = Color3.fromRGB(33, 43, 36)
Ui.BARK = Color3.fromRGB(52, 63, 52)
-- Panels and popups. MOSS is the ink on buttons and BARK the cards inside a panel.
Ui.WOOD = Color3.fromRGB(70, 49, 36)
Ui.WOOD_EDGE = Color3.fromRGB(38, 26, 19)
Ui.CREAM = Color3.fromRGB(246, 236, 212)
Ui.MUTED = Color3.fromRGB(178, 184, 164)
Ui.AMBER = Color3.fromRGB(240, 178, 74)
Ui.TOXIC = Color3.fromRGB(166, 222, 94)
Ui.RED = Color3.fromRGB(236, 124, 108)

Ui.TITLE = Enum.Font.Merriweather
Ui.BODY = Enum.Font.Nunito

local TILES = { board = 256, plank = 128, moss = 128 }
local pictures: { [string]: Content } = {}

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

-- Paints the textures once. When the game may not make images, everything keeps its plain colour.
function Ui.setUp()
	local ok, problem = pcall(function()
		for _, name in { "board", "plank", "moss", "sprig" } do
			local picture = (Paint :: any)[name]()
			local size = Vector2.new(picture.size, picture.size)
			local editable = AssetService:CreateEditableImage({ Size = size })
			editable:WritePixelsBuffer(Vector2.zero, size, picture.pixels)
			-- A finished picture uses far less memory than one that can still change.
			local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
			editable:Destroy()
			assert(result == Enum.CreateContentResult.Success, `{name}: {result}`)
			pictures[name] = content
		end
	end)
	if not ok then
		warn(`The buttons and popups stay plain: {problem}`)
	end
end

-- Lays a texture and an edge over something. Call it after Ui.corner and Ui.pad.
function Ui.skin(target: GuiObject, look: "board" | "plank" | "moss", edge: number)
	if edge > 0 then
		Ui.make("UIStroke", target, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Ui.WOOD_EDGE,
			Thickness = edge,
		})
	end
	if not pictures[look] then
		return
	end
	local padding = target:FindFirstChildOfClass("UIPadding")
	local across = if padding then padding.PaddingLeft.Offset else 0
	local down = if padding then padding.PaddingTop.Offset else 0
	local corner = target:FindFirstChildOfClass("UICorner")
	-- List layouts skip what is inside a folder.
	local folder = Ui.make("Folder", target, { Name = "Skin" })
	local image = Ui.make("ImageLabel", folder, {
		Position = UDim2.fromOffset(-across, -down),
		Size = UDim2.new(1, across * 2, 1, down * 2),
		BackgroundTransparency = 1,
		ImageContent = pictures[look],
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(TILES[look], TILES[look]),
		ZIndex = -1,
	})
	if corner then
		Ui.make("UICorner", image, { CornerRadius = corner.CornerRadius })
	end
end

-- The mushroom that sits on the corner of a big panel.
function Ui.sprig(target: GuiObject)
	if not pictures.sprig then
		return
	end
	Ui.make("ImageLabel", target, {
		Name = "Sprig",
		Position = UDim2.fromOffset(-42, -38),
		Size = UDim2.fromOffset(44, 44),
		BackgroundTransparency = 1,
		ImageContent = pictures.sprig,
	})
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
		TextColor3 = Ui.MOSS,
		Text = text,
	})
	Ui.corner(button, 6)
	Ui.pad(button, 12, 0)
	-- Not in Size: the texture would add its padding to it again.
	Ui.make("UISizeConstraint", button, { MinSize = Vector2.new(44, 0) })
	Ui.skin(button, "plank", 1.5)
	button.Activated:Connect(function()
		Ui.onClick()
		Ui.pop(button, 0.9)
		onPress()
	end)
	button.Parent = parent
	return button
end

return Ui
