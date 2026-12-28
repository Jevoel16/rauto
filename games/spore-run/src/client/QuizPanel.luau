local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Quiz = require(ReplicatedStorage.Shared.Quiz)

local Events = require(script.Parent.Events)
local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
local LETTERS = { "A", "B", "C", "D" }
local MOST_PLACINGS = 5

local QuizPanel = {}

local player = Players.LocalPlayer
local frame: Frame
local title: TextLabel
local clock: TextLabel
local body: Frame
local view: any = { status = "idle" }
local endsAt = 0
-- Set by the main script, which closes the other panel first.
local onOpen: () -> ()

local function secondsLeft(): number
	return math.max(0, math.ceil(endsAt - os.clock()))
end

local function time(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

-- The daily start in the player's own time zone.
local function localStart(): string
	local now = math.floor(Workspace:GetServerTimeNow())
	return (string.gsub(os.date("%I:%M %p", now + Quiz.startsIn(now)), "^0", ""))
end

local function column(parent: GuiObject, position: UDim2, size: UDim2): Frame
	local new = Ui.make("Frame", parent, { Position = position, Size = size, BackgroundTransparency = 1 })
	Ui.list(new, 8)
	return new
end

local function drawPrizes(parent: Frame)
	Ui.text(
		parent,
		`{Quiz.QUESTIONS} questions about real mushrooms, {Quiz.ASK_SECONDS} seconds each. `
			.. "You can keep playing until it starts.",
		{ LayoutOrder = 1, TextSize = 18 }
	)
	Ui.text(
		parent,
		`Get {Quiz.LEAST_TO_PASS} right to pass and win a free spin on the ride wheel.\n`
			.. `{Quiz.COINS_EACH} coins for each right answer, or {Quiz.TOP_PRIZE.coins} for first place. One prize a day.`,
		{ LayoutOrder = 2, TextSize = 18, TextColor3 = Ui.AMBER }
	)
end

local function addJoin(parent: Frame)
	local button = Ui.button(parent, "Join the quiz", Ui.AMBER, function()
		Act:FireServer("quizJoin")
	end)
	button.LayoutOrder = 3
	button.Size = UDim2.fromOffset(0, 44)
end

local function drawWaiting()
	local list = column(body, UDim2.new(), UDim2.fromScale(1, 1))
	drawPrizes(list)
	if view.status == "idle" then
		Ui.text(
			list,
			`It starts every day at {localStart()}. Doors open 5 minutes before.`,
			{ LayoutOrder = 3, TextSize = 18 }
		)
	elseif view.joined then
		Ui.text(
			list,
			"You're in. The first question opens by itself.",
			{ LayoutOrder = 3, TextSize = 18, TextColor3 = Ui.TOXIC }
		)
	else
		addJoin(list)
	end
end

local function drawLate()
	local list = column(body, UDim2.new(), UDim2.fromScale(1, 1))
	Ui.text(list, `Question {view.number} of {Quiz.QUESTIONS} is on now. The ones you missed count as wrong.`, {
		LayoutOrder = 1,
	})
	addJoin(list)
end

local function addPhoto(photo: number)
	local holder = Ui.make("Frame", body, { Size = UDim2.fromScale(0.38, 1), BackgroundColor3 = Ui.CARD })
	Ui.corner(holder, 8)
	Ui.text(holder, "Loading photo", {
		Size = UDim2.fromScale(1, 1),
		AutomaticSize = Enum.AutomaticSize.None,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Ui.MUTED,
	})
	local image = Ui.make("ImageLabel", holder, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = `rbxassetid://{photo}`,
		ScaleType = Enum.ScaleType.Crop,
	})
	Ui.corner(image, 8)
end

local function describePick(): (string, Color3)
	if view.answer == view.correct then
		return "Right!", Ui.TOXIC
	elseif view.answer then
		return `Not this time. It was {LETTERS[view.correct]}.`, Ui.RED
	end
	return `Time's up. It was {LETTERS[view.correct]}.`, Ui.CREAM
end

local function addOption(grid: Frame, index: number, option: string)
	local isOpen = view.status == "asking" and not view.answer
	local color = Ui.CREAM
	if view.status == "revealing" then
		color = if index == view.correct then Ui.TOXIC elseif index == view.answer then Ui.RED else Ui.MUTED
	elseif view.answer then
		color = if index == view.answer then Ui.AMBER else Ui.MUTED
	end
	local number = view.number
	local button = Ui.button(grid, `{LETTERS[index]}.  {option}`, color, function()
		if isOpen then
			Act:FireServer("quizAnswer", number, index)
		end
	end)
	button.Name = LETTERS[index]
	button.LayoutOrder = index
	button.AutoButtonColor = isOpen
	button.AutomaticSize = Enum.AutomaticSize.None
	button.TextWrapped = true
	button.TextXAlignment = Enum.TextXAlignment.Left
end

local function drawQuestion()
	local hasPhoto = view.photo ~= 0
	if hasPhoto then
		addPhoto(view.photo)
	end
	local left = if hasPhoto then 0.4 else 0
	local holder = Ui.make("Frame", body, {
		Position = UDim2.fromScale(left, 0),
		Size = UDim2.fromScale(1 - left, 1),
		BackgroundTransparency = 1,
	})
	local words = column(holder, UDim2.new(), UDim2.new(1, 0, 1, -108))
	words.ClipsDescendants = true
	if view.status == "revealing" then
		local result, color = describePick()
		Ui.text(words, result, { LayoutOrder = 1, TextSize = 19, TextColor3 = color })
		Ui.text(words, view.fact, { LayoutOrder = 2 })
	else
		Ui.text(words, view.ask, { LayoutOrder = 1, TextSize = 19 })
		if view.answer then
			Ui.text(words, "Answer locked in.", { LayoutOrder = 2, TextColor3 = Ui.AMBER })
		end
	end
	local grid = Ui.make("Frame", holder, {
		Name = "Options",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 100),
		BackgroundTransparency = 1,
	})
	Ui.make("UIGridLayout", grid, {
		CellSize = UDim2.new(0.5, -4, 0, 46),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for index, option in view.options do
		addOption(grid, index, option)
	end
end

local function describePlacing(placing: Quiz.Placing): string
	return `{placing.place}.  {placing.name}   {placing.correct} right`
end

local function drawResults()
	local list = column(body, UDim2.new(), UDim2.fromScale(1, 1))
	list.ClipsDescendants = true
	local mine: Quiz.Placing? = nil
	for index, placing in view.placings do
		if placing.userId == player.UserId then
			mine = placing
		end
		if index <= MOST_PLACINGS then
			Ui.text(list, describePlacing(placing), {
				LayoutOrder = index + 1,
				TextColor3 = if placing.isWinner then Ui.AMBER else Ui.CREAM,
			})
		end
	end
	if mine then
		local text = if mine.isWinner
			then `You won with {mine.correct} right answers!`
			elseif mine.correct >= Quiz.LEAST_TO_PASS then `You passed with {mine.correct} right. Spin the ride wheel!`
			else `You got {mine.correct} right. {Quiz.LEAST_TO_PASS} is a pass. Try again tomorrow.`
		Ui.text(list, text, { LayoutOrder = 1, TextSize = 19, TextColor3 = Ui.TOXIC })
	end
end

local function drawTitle()
	if view.status == "asking" or view.status == "revealing" then
		title.Text = `Question {view.number} of {Quiz.QUESTIONS}`
	else
		title.Text = if view.status == "results" then "Quiz results" else "Mushroom quiz"
	end
end

local function drawClock()
	if view.status == "asking" then
		clock.Text = if view.joined then `{secondsLeft()} s   {view.score} right` else `{secondsLeft()} s`
	elseif view.status == "revealing" and view.joined then
		clock.Text = `{view.score} right`
	elseif view.status == "lobby" then
		clock.Text = `Starts in {time(secondsLeft())}`
	else
		clock.Text = ""
	end
end

local function draw()
	if not frame.Visible then
		return
	end
	body:ClearAllChildren()
	drawTitle()
	drawClock()
	if view.status == "idle" or view.status == "lobby" then
		drawWaiting()
	elseif view.status == "results" then
		drawResults()
	elseif view.joined then
		drawQuestion()
	else
		drawLate()
	end
end

function QuizPanel.setUp(gui: ScreenGui, opened: typeof(onOpen))
	onOpen = opened
	frame = Ui.make("Frame", gui, {
		Name = "Quiz",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94),
		BackgroundColor3 = Ui.PANEL,
		Active = true,
		-- Over the messages, so none covers the answers.
		ZIndex = 6,
		Visible = false,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(660, 380) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 14, 10)
	Ui.edge(frame, 3)
	title = Ui.text(frame, "", { Font = Ui.TITLE, TextSize = 22, Size = UDim2.new(0.5, 0, 0, 40) })
	clock = Ui.text(frame, "", {
		Name = "Clock",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -84, 0, 0),
		Size = UDim2.new(0.5, -84, 0, 40),
		TextSize = 18,
		TextColor3 = Ui.AMBER,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local hide = Ui.button(frame, "Hide", Ui.CREAM, QuizPanel.hide)
	hide.AnchorPoint = Vector2.new(1, 0)
	hide.Position = UDim2.fromScale(1, 0)
	body = Ui.make("Frame", frame, {
		Name = "Body",
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -74),
		BackgroundTransparency = 1,
	})
	Ui.text(frame, "Just for fun facts. Never pick or eat a wild mushroom.", {
		Name = "Safety",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		TextSize = 14,
		TextColor3 = Ui.MUTED,
	})
end

function QuizPanel.hide()
	frame.Visible = false
end

function QuizPanel.show()
	onOpen()
	frame.Visible = true
	Ui.pop(frame, 0.92)
	draw()
end

function QuizPanel.toggle()
	if frame.Visible then
		QuizPanel.hide()
	else
		QuizPanel.show()
	end
end

function QuizPanel.isOpen(): boolean
	return frame.Visible
end

-- Whether this player is answering, which is when the quiz music plays.
function QuizPanel.isPlaying(): boolean
	return view.joined == true and (view.status == "asking" or view.status == "revealing")
end

local function preload(photos: { number })
	-- It only loads images that belong to an instance, not plain IDs.
	local images = {}
	for index, photo in photos do
		images[index] = Ui.make("ImageLabel", nil, { Image = `rbxassetid://{photo}` })
	end
	ContentProvider:PreloadAsync(images)
end

function QuizPanel.update(newView: any)
	if newView.photos then
		task.spawn(preload, newView.photos)
	end
	local wasPlaying = QuizPanel.isPlaying()
	view = newView
	endsAt = os.clock() + (newView.secondsLeft or 0)
	-- Opens by itself once. After that, a player who hides it stays out until they open it again.
	if QuizPanel.isPlaying() and not wasPlaying then
		QuizPanel.show()
	else
		draw()
	end
end

-- The name and the clock for the line at the bottom right.
function QuizPanel.label(): (string, string)
	if view.status == "lobby" then
		return "Quiz starts", time(secondsLeft())
	elseif QuizPanel.isOn() then
		return "Quiz", "On now"
	end
	return "Quiz", Events.time(Quiz.startsIn(math.floor(Workspace:GetServerTimeNow())))
end

function QuizPanel.isOn(): boolean
	return view.status == "lobby" or view.status == "asking" or view.status == "revealing"
end

function QuizPanel.refresh()
	if frame.Visible then
		drawClock()
	end
end

return QuizPanel
