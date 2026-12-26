local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

-- Keeps a prompt at the edge of the screen readable.
local MARGIN = 24
-- On a phone the messages and the item bar fill the bottom of the screen.
local PHONE_BOTTOM = 160
-- Above the thing itself, in studs, so it stays visible.
local LIFT = Vector3.new(0, 2, 0)

type Shown = { card: TextButton, fill: Frame, connections: { RBXScriptConnection } }

-- Draws every "press E" as a wooden sign. Roblox still decides which one shows and listens to the keys.
local Prompts = {}

local gui: ScreenGui
local shown: { [ProximityPrompt]: Shown } = {}

local function placeOf(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if not parent then
		return nil
	elseif parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return if parent:IsA("PVInstance") then parent:GetPivot().Position else nil
end

local function addKey(card: Instance, prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local isTouch = input == Enum.ProximityPromptInputType.Touch
	local key = Ui.make("Frame", card, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(if isTouch then 42 else 32, 32),
		BackgroundColor3 = Ui.CREAM,
	})
	Ui.corner(key, 6)
	Ui.skin(key, "plank", 1.5)
	if input == Enum.ProximityPromptInputType.Gamepad then
		Ui.make("ImageLabel", key, {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.new(1, -8, 1, -8),
			BackgroundTransparency = 1,
			Image = UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode),
			ImageColor3 = Ui.MOSS,
		})
		return
	end
	Ui.text(key, if isTouch then "Tap" else UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode), {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextColor3 = Ui.MOSS,
		TextSize = if isTouch then 16 else 19,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end

local function build(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): Shown
	local card = Ui.make("TextButton", gui, {
		Name = "Prompt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Ui.WOOD,
		Text = "",
		Visible = false,
	})
	Ui.corner(card, 10)
	Ui.pad(card, 10, 8)
	Ui.skin(card, "board", 2)
	Ui.list(card, 10, true).VerticalAlignment = Enum.VerticalAlignment.Center
	addKey(card, prompt, input)
	local words = Ui.make("Frame", card, {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
	})
	Ui.list(words, 0)
	local function line(order: number, size: number, color: Color3): TextLabel
		return Ui.text(words, "", {
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(),
			TextColor3 = color,
			TextSize = size,
			TextWrapped = false,
		})
	end
	local action, object = line(1, 18, Ui.CREAM), line(2, 14, Ui.MUTED)
	local function write()
		action.Text, object.Text = prompt.ActionText, prompt.ObjectText
		object.Visible = prompt.ObjectText ~= ""
	end
	write()
	-- Outside the padding, along the bottom edge. A folder keeps it out of the list.
	local fill = Ui.make("Frame", Ui.make("Folder", card, { Name = "Hold" }), {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 5),
		Size = UDim2.fromOffset(0, 4),
		BackgroundColor3 = Ui.AMBER,
		BorderSizePixel = 0,
	})
	Ui.corner(fill, 2)
	Ui.pop(card, 0.8)

	-- For fingers and the mouse. Keys and gamepads work by themselves.
	local connections = {
		card.InputBegan:Connect(function(press: InputObject)
			if
				press.UserInputType == Enum.UserInputType.Touch
				or press.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldBegin()
			end
		end),
		card.InputEnded:Connect(function(press: InputObject)
			if
				press.UserInputType == Enum.UserInputType.Touch
				or press.UserInputType == Enum.UserInputType.MouseButton1
			then
				prompt:InputHoldEnd()
			end
		end),
		prompt.PromptButtonHoldBegan:Connect(function()
			TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), {
				Size = UDim2.new(1, 0, 0, 4),
			}):Play()
		end),
		prompt.PromptButtonHoldEnded:Connect(function()
			TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromOffset(0, 4) }):Play()
		end),
		prompt:GetPropertyChangedSignal("ActionText"):Connect(write),
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(write),
	}
	return { card = card, fill = fill, connections = connections }
end

local function remove(prompt: ProximityPrompt)
	local one = shown[prompt]
	if one then
		shown[prompt] = nil
		for _, connection in one.connections do
			connection:Disconnect()
		end
		one.card:Destroy()
	end
end

local function restyle(thing: Instance)
	if thing:IsA("ProximityPrompt") then
		thing.Style = Enum.ProximityPromptStyle.Custom
	end
end

function Prompts.setUp()
	gui = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "Prompts",
		-- Under the panels, so an open page covers it.
		DisplayOrder = 5,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	Workspace.DescendantAdded:Connect(restyle)
	for _, thing in Workspace:GetDescendants() do
		restyle(thing)
	end
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		remove(prompt)
		shown[prompt] = build(prompt, input)
	end)
	ProximityPromptService.PromptHidden:Connect(remove)
	RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera :: Camera
		local screen = camera.ViewportSize
		for prompt, one in shown do
			local place = placeOf(prompt)
			if not place then
				one.card.Visible = false
				continue
			end
			local point = camera:WorldToViewportPoint(place + LIFT)
			local half = one.card.AbsoluteSize / 2 + Vector2.one * MARGIN
			local bottom = screen.Y - half.Y - (if screen.Y < 500 then PHONE_BOTTOM - MARGIN else 0)
			one.card.Visible = point.Z > 0
			one.card.Position = UDim2.fromOffset(
				math.clamp(point.X, half.X, math.max(half.X, screen.X - half.X)),
				math.clamp(point.Y, half.Y, math.max(half.Y, bottom))
			)
		end
	end)
end

return Prompts
