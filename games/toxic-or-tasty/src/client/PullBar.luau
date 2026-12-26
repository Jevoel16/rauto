local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pull = require(ReplicatedStorage.Shared.Pull)

local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

-- One bar after another. A pull has one, a brew has more.
export type Game = {
	bars: { Pull.Pull },
	words: string,
	press: string,
	limit: number,
	gap: number,
}

local PullBar = {}

local frame: Frame
local zone: Frame
local marker: Frame
local button: TextButton
local words: TextLabel
local score: TextLabel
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
	words = Ui.text(frame, "", { TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center })
	score = Ui.text(frame, "", {
		TextSize = 15,
		TextColor3 = Ui.AMBER,
		TextXAlignment = Enum.TextXAlignment.Right,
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

-- Runs the bars and calls back with the moment each was stopped.
function PullBar.start(game: Game, onDone: (stops: { number }) -> ())
	if stop then
		return
	end
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	button.Text = if touch then `Tap to {game.press}` else `Press E to {game.press}`
	words.Text = game.words
	-- The score needs the right side.
	words.TextXAlignment = if #game.bars > 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	frame.Visible = true
	context.Enabled = true
	-- The same key would also pick another mushroom next to this one.
	ProximityPromptService.Enabled = false

	local count = #game.bars
	local stops: { number } = {}
	local hits = 0
	local startedAt = os.clock()
	-- Between two bars the marker stands still, to show where it stopped.
	local isMoving = true
	local step: RBXScriptConnection

	local function setUpBar()
		local bar = game.bars[#stops + 1]
		zone.Position = UDim2.fromScale(bar.zoneStart, 0)
		zone.Size = UDim2.fromScale(bar.zoneWidth, 1)
		zone.BackgroundColor3 = Ui.AMBER
		score.Text = if count > 1 then `Hits: {hits}, bar {#stops + 1} of {count}` else ""
		startedAt = os.clock()
		isMoving = true
	end

	local function finish()
		stop = nil
		step:Disconnect()
		context.Enabled = false
		frame.Visible = false
		-- Wait for the key to come up, so this press doesn't start the next pick.
		task.delay(0.3, function()
			ProximityPromptService.Enabled = true
		end)
		onDone(stops)
	end

	step = RunService.RenderStepped:Connect(function()
		local seconds = os.clock() - startedAt
		if isMoving then
			marker.Position = UDim2.fromScale(Pull.position(game.bars[#stops + 1], seconds), 0.5)
			if seconds >= game.limit and stop then
				stop()
			end
		elseif seconds >= game.gap then
			setUpBar()
		end
	end)
	stop = function()
		if not isMoving then
			return
		end
		local bar, seconds = game.bars[#stops + 1], math.min(os.clock() - startedAt, game.limit)
		table.insert(stops, seconds)
		if #stops == count then
			finish()
			return
		end
		local isHit = Pull.isCareful(bar, seconds)
		hits += if isHit then 1 else 0
		Sounds.play(if isHit then "good" else "bad")
		zone.BackgroundColor3 = if isHit then Ui.TOXIC else Ui.RED
		score.Text = `{if isHit then "Hit" else "Miss"}! Hits: {hits}`
		-- Now counts the pause.
		startedAt = os.clock()
		isMoving = false
	end
	setUpBar()
end

return PullBar
