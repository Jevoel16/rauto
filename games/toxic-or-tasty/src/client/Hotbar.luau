local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ItemParts = require(ReplicatedStorage.Shared.ItemParts)
local Items = require(ReplicatedStorage.Shared.Items)
local Meshes = require(ReplicatedStorage.Shared.Meshes)

local Ui = require(script.Parent.Ui)

local KEYS = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
}
local SLOT = Vector2.new(60, 64)

local Hotbar = {}

type Slot = { button: TextButton, edge: UIStroke, name: TextLabel, badge: TextLabel, number: TextLabel }

local player = Players.LocalPlayer
local bar: Frame
local slots: { [string]: Slot } = {}
local held: string? = nil

-- Roblox's own bar shows the same items, so it is turned off.
local function hideRobloxBar()
	while not pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end) do
		task.wait(0.5)
	end
end

local function addPicture(parent: Instance, id: string)
	local view = Ui.make("ViewportFrame", parent, {
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -20),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(180, 176, 170),
		LightColor = Color3.fromRGB(255, 246, 226),
		LightDirection = Vector3.new(-0.6, -1, -1),
	})
	local model = ItemParts.build(id)
	model.Parent = view
	local place, size = model:GetBoundingBox()
	local middle = place.Position
	local away = math.max(size.X, size.Y) * 2.25
	view.CurrentCamera = Ui.make("Camera", view, {
		FieldOfView = 30,
		CFrame = CFrame.lookAt(middle + Vector3.new(0.35, 0.35, 1).Unit * away, middle),
	})
end

function Hotbar.setUp(gui: ScreenGui, onChoose: (string) -> ())
	bar = Ui.make("Frame", gui, {
		Name = "Hotbar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(#Items * (SLOT.X + 5) - 5, SLOT.Y),
		BackgroundTransparency = 1,
		ZIndex = 3,
	})
	Ui.list(bar, 5, true)
	local keys = Ui.make("InputContext", gui, { Name = "HotbarInput", Priority = 1_000 })
	for index, item in Items do
		local button = Ui.make("TextButton", bar, {
			Name = item.name,
			LayoutOrder = index,
			Size = UDim2.fromOffset(SLOT.X, SLOT.Y),
			BackgroundColor3 = Ui.WOOD,
			Text = "",
		})
		Ui.corner(button, 9)
		Ui.skin(button, "board", 0)
		local edge = Ui.make("UIStroke", button, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Ui.WOOD_EDGE,
			Thickness = 2,
		})
		task.spawn(function()
			Meshes.wait()
			addPicture(button, item.id)
		end)
		local function label(at: UDim2, align: Enum.TextXAlignment, size: number): TextLabel
			return Ui.text(button, "", {
				Position = at,
				Size = UDim2.new(1, -8, 0, 15),
				AutomaticSize = Enum.AutomaticSize.None,
				TextSize = size,
				TextWrapped = false,
				TextXAlignment = align,
				TextStrokeTransparency = 0.4,
				ZIndex = 2,
			})
		end
		local name = label(UDim2.new(0, 4, 1, -18), Enum.TextXAlignment.Center, 13)
		name.Text = item.name
		local number = label(UDim2.fromOffset(5, 3), Enum.TextXAlignment.Left, 12)
		number.Text = tostring(index)
		number.TextColor3 = Ui.MUTED
		local badge = label(UDim2.fromOffset(4, 3), Enum.TextXAlignment.Right, 13)
		badge.TextColor3 = Ui.AMBER
		slots[item.id] = { button = button, edge = edge, name = name, badge = badge, number = number }

		local action = Ui.make("InputAction", keys, { Name = item.name })
		Ui.make("InputBinding", action, { KeyCode = KEYS[index] })
		local function choose()
			if bar.Visible and not UserInputService:GetFocusedTextBox() then
				Ui.onClick()
				Ui.pop(button, 0.86)
				onChoose(item.id)
			end
		end
		action.Pressed:Connect(choose)
		button.Activated:Connect(choose)
	end
	task.spawn(hideRobloxBar)
end

-- Puts an item in the hand, or puts the last one away.
function Hotbar.hold(id: string?)
	if id == held then
		return
	end
	held = id
	for slotId, slot in slots do
		slot.edge.Color = if slotId == id then Ui.AMBER else Ui.WOOD_EDGE
		slot.edge.Thickness = if slotId == id then 3 else 2
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not humanoid or not backpack or humanoid.Health <= 0 then
		return
	end
	humanoid:UnequipTools()
	if id then
		for _, tool in backpack:GetChildren() do
			if tool:GetAttribute("Item") == id then
				humanoid:EquipTool(tool :: Tool)
				break
			end
		end
	end
end

function Hotbar.label(id: string, name: string, badge: string)
	slots[id].name.Text = name
	slots[id].badge.Text = badge
end

function Hotbar.glow(id: string, isOn: boolean)
	slots[id].name.TextColor3 = if isOn then Ui.AMBER else Ui.CREAM
end

function Hotbar.show(isShown: boolean)
	bar.Visible = isShown
	-- Numbers only help players who have the keys.
	local hasKeys = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	for _, slot in slots do
		slot.number.Visible = hasKeys
	end
end

return Hotbar
