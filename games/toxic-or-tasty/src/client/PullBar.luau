local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pull = require(ReplicatedStorage.Shared.Pull)

local Ui = require(script.Parent.Ui)

local PullBar = {}

local frame: Frame
local zone: Frame
local marker: Frame
local button: TextButton
local context: InputContext
local action: InputAction
local stop: (() -> ())? = nil

function PullBar.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "PullBar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.new(0.7, 0, 0, 130),
		BackgroundColor3 = Ui.WOOD,
		Visible = false,
		ZIndex = 6,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(380, 130) })
	Ui.corner(frame, 10)
	Ui.pad(frame, 14, 10)
	Ui.skin(frame, "board", 3)
	Ui.text(frame, "Stop the marker in the yellow zone for a clue", {
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local bar = Ui.make("Frame", frame, {
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = Ui.BARK,
	})
	Ui.corner(bar, 6)
	zone = Ui.make("Frame", bar, { BackgroundColor3 = Ui.AMBER, BorderSizePixel = 0 })
	Ui.corner(zone, 6)
	marker = Ui.make("Frame", bar, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 5, 1, 10),
		BackgroundColor3 = Ui.CREAM,
		BorderSizePixel = 0,
	})
	Ui.corner(marker, 3)
	button = Ui.button(frame, "", Ui.CREAM, function() end)
	button.AutomaticSize = Enum.AutomaticSize.None
	button.Position = UDim2.new(0, 0, 1, -44)
	button.Size = UDim2.new(1, 0, 0, 44)

	context = Ui.make("InputContext", gui, { Name = "PullInput", Enabled = false, Priority = 3_000, Sink = true })
	action = Ui.make("InputAction", context, { Name = "Pull" })
	Ui.make("InputBinding", action, { KeyCode = Enum.KeyCode.E })
	Ui.make("InputBinding", action, { KeyCode = Enum.KeyCode.ButtonX })
	Ui.make("InputBinding", action, { UIButton = button })
	action.Pressed:Connect(function()
		if stop then
			stop()
		end
	end)
end

function PullBar.isOn(): boolean
	return stop ~= nil
end

-- Runs the bar and calls back with the moment it was stopped.
function PullBar.start(pull: Pull.Pull, onStop: (seconds: number) -> ())
	if stop then
		return
	end
	local startedAt = os.clock()
	zone.Position = UDim2.fromScale(pull.zoneStart, 0)
	zone.Size = UDim2.fromScale(pull.zoneWidth, 1)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	button.Text = if touch then "Tap to pull" else "Press E to pull"
	frame.Visible = true
	context.Enabled = true
	-- The same key would also pick another mushroom next to this one.
	ProximityPromptService.Enabled = false

	local step = RunService.RenderStepped:Connect(function()
		local seconds = os.clock() - startedAt
		marker.Position = UDim2.fromScale(Pull.position(pull, seconds), 0.5)
		if seconds >= Pull.LIMIT and stop then
			stop()
		end
	end)
	stop = function()
		stop = nil
		step:Disconnect()
		context.Enabled = false
		frame.Visible = false
		-- Wait for the key to come up, so this press doesn't start the next pick.
		task.delay(0.3, function()
			ProximityPromptService.Enabled = true
		end)
		onStop(math.min(os.clock() - startedAt, Pull.LIMIT))
	end
end

return PullBar
