local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Items = require(ReplicatedStorage.Shared.Items)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Roles = require(ReplicatedStorage.Shared.Roles)

local Flight = require(script.Flight)
local CaseStrip = require(script.CaseStrip)
local Guide = require(script.Guide)
local Hotbar = require(script.Hotbar)
local Motion = require(script.Motion)
local Panel = require(script.Panel)
local Poses = require(script.Poses)
local PullBar = require(script.PullBar)
local QuizPanel = require(script.QuizPanel)
local Sounds = require(script.Sounds)
local Ui = require(script.Ui)
local Wheel = require(script.Wheel)

local Remotes = ReplicatedStorage.Remotes
local MOST_RESULTS = 12
local WHERE = { ground = "in", tree = "up in a tree at", cave = "underground in" }
local ROLE_NAMES = { none = "No role yet", witch = "Witch", forager = "Forager" }
local QUIZ_NEWS = {
	opened = "The mushroom quiz starts soon. Choose Quiz to join.",
	reminder = "One minute until the mushroom quiz. Choose Quiz to join.",
	started = "The mushroom quiz has started. You can still join.",
}
local STATION_PAGES = { Merchant = "basket", Cauldron = "basket", Shop = "shop", Wheel = "wheel" }

local player = Players.LocalPlayer
local state: any = nil
local results: { Panel.Result } = {}
local clues: { [string]: boolean } = {}
local drawStats: () -> ()

Ui.setUp()

-- Above Roblox's touch controls, so the thumbstick can't take taps meant for a panel.
local gui = Ui.make(
	"ScreenGui",
	nil,
	{ Name = "Foraging", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
)

-- Coins and warnings always show. Stats and the role open with E, or with a tap.
local card = Ui.make("Frame", gui, {
	Name = "Stats",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(190, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.WOOD,
	Active = true,
})
Ui.corner(card, 10)
Ui.pad(card, 12, 8)
Ui.skin(card, "board", 3)
Ui.list(card, 3)
local coins = Ui.text(card, "Loading", { Name = "Coins", LayoutOrder = 1, Font = Ui.TITLE, TextSize = 20 })
local health = Ui.text(card, "", { Name = "Health", LayoutOrder = 2, TextSize = 14, TextColor3 = Ui.TOXIC })
local boost = Ui.text(card, "", { Name = "Boost", LayoutOrder = 3, TextSize = 14, TextColor3 = Ui.AMBER })
local trip = Ui.text(card, "", { Name = "Trip", LayoutOrder = 4, TextSize = 14, TextColor3 = Ui.AMBER })
local hint = Ui.text(card, "", { Name = "Hint", LayoutOrder = 5, TextSize = 13, TextColor3 = Ui.MUTED })
local stats = Ui.text(card, "", { Name = "Numbers", LayoutOrder = 6, TextSize = 15, Visible = false })
local role = Ui.text(card, "", { Name = "Role", LayoutOrder = 7, TextSize = 15, Visible = false })
local switch = Ui.button(card, "Switch role", Ui.CREAM, function()
	Remotes.Act:FireServer("switchRole")
end)
switch.Name = "Switch"
switch.LayoutOrder = 8
switch.TextSize = 14
switch.Visible = false

-- Announcements and messages stack up from the bottom, clear of the chat and the thumbstick.
local stack = Ui.make("Frame", gui, {
	Name = "Messages",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -82),
	Size = UDim2.fromScale(0.46, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	ZIndex = 5,
})
Ui.list(stack, 6).HorizontalAlignment = Enum.HorizontalAlignment.Center
Ui.make("UISizeConstraint", stack, { MaxSize = Vector2.new(460, math.huge) })

local function line(name: string, order: number, size: number): TextLabel
	return Ui.text(stack, "", {
		Name = name,
		LayoutOrder = order,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.4,
		Visible = false,
	})
end

local toast = line("Toast", 1, 18)
toast.Font = Ui.TITLE
local message = line("Message", 2, 18)
for _, label in { toast, message } do
	label.BackgroundColor3 = Ui.WOOD
	label.BackgroundTransparency = 0
	label.TextStrokeTransparency = 1
	Ui.corner(label, 10)
	Ui.pad(label, 14, 8)
	Ui.skin(label, "plank", 2)
end
local sense = line("Sense", 3, 16)
sense.Visible = true

Panel.setUp(gui)
CaseStrip.setUp(gui)
Flight.setUp(gui)
Sounds.setUp()
Poses.setUp()
Motion.setUp()
Ui.onClick = function()
	Sounds.play("click")
end
QuizPanel.setUp(gui, function()
	Panel.show("closed")
end)
PullBar.setUp(gui)

-- The item in the hand is always the one whose page is open.
local function holdOpenItem()
	local open: string? = if QuizPanel.isOpen() then "quiz" else Panel.page()
	local isItem = false
	for _, item in Items do
		isItem = isItem or item.id == open
	end
	Hotbar.hold(if isItem then open else nil)
	-- On a phone there is only room for the open page.
	local isSmall = (Workspace.CurrentCamera :: Camera).ViewportSize.Y < 500
	local isCovered = isSmall and (Panel.isOpen() or QuizPanel.isOpen())
	Hotbar.show(not CaseStrip.isOpen() and not isCovered)
	if isCovered then
		toast.Visible = false
	end
	-- Messages move down into the free space.
	stack.Position = UDim2.new(0.5, 0, 1, if CaseStrip.isOpen() then -24 else -82)
end

Hotbar.setUp(gui, function(id)
	if not state or state.role == "none" then
		return
	end
	if id == "quiz" then
		QuizPanel.toggle()
	elseif id == "rides" and state.riding ~= "walking" then
		Remotes.Act:FireServer("ride")
		Panel.show("closed")
	else
		QuizPanel.hide()
		Panel.toggle(id :: any)
	end
	holdOpenItem()
end)
for _, name in { "Panel", "Quiz", "CaseStrip" } do
	gui[name]:GetPropertyChangedSignal("Visible"):Connect(holdOpenItem)
end

local areStatsOpen = false
local function toggleStats()
	areStatsOpen = not areStatsOpen
	Ui.onClick()
	Ui.pop(card, 0.95)
	if state then
		drawStats()
	end
end
card.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		toggleStats()
	end
end)
-- E also picks, spins and buys, so it only opens the stats when there is nothing to use nearby.
local prompts = 0
ProximityPromptService.PromptShown:Connect(function()
	prompts += 1
end)
ProximityPromptService.PromptHidden:Connect(function()
	prompts = math.max(0, prompts - 1)
end)
local statsInput = Ui.make("InputContext", gui, { Name = "StatsInput", Priority = 1_000 })
local statsAction = Ui.make("InputAction", statsInput, { Name = "Stats" })
Ui.make("InputBinding", statsAction, { KeyCode = Enum.KeyCode.E })
Ui.make("InputBinding", statsAction, { KeyCode = Enum.KeyCode.ButtonY })
statsAction.Pressed:Connect(function()
	if prompts == 0 and not UserInputService:GetFocusedTextBox() then
		toggleStats()
	end
end)
Guide.setUp(gui, function()
	Remotes.Act:FireServer("tutorial", "skipped")
end)

local function clock(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

-- Coins count up or down instead of jumping.
local purse = Instance.new("NumberValue")
purse.Changed:Connect(function(value)
	coins.Text = `{math.round(value)} coins`
end)
local function countTo(amount: number)
	if purse.Value == amount then
		coins.Text = `{amount} coins`
		return
	end
	TweenService:Create(purse, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Value = amount }):Play()
end

local function drawSwitch()
	local wait = math.ceil(state.switchAt - Workspace:GetServerTimeNow())
	if wait > 0 then
		switch.Text = `Switch in {clock(wait)}`
	else
		switch.Text = `Switch to {if state.role == "witch" then "Forager" else "Witch"}`
	end
	switch.BackgroundColor3 = if wait <= 0 then Ui.CREAM else Ui.MUTED
end

function drawStats()
	stats.Text = `Speed {state.stats.speed}\nJump {state.stats.jump}\nNose {state.stats.nose}`
	stats.Visible, role.Visible = areStatsOpen, areStatsOpen
	switch.Visible = areStatsOpen and state.role ~= "none" and state.canSwitch
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local how = if isTouch then "Tap" else "Press E"
	hint.Text = if areStatsOpen then `{how} to close` else `{how} for your stats`
end

local function draw()
	countTo(state.coins)
	local poisoned = state.health.status == "poisoned"
	health.Visible = poisoned
	if poisoned then
		health.Text = `Poisoned: -{state.health.strength} all stats, {clock(state.health.secondsLeft)}`
	end
	boost.Visible = state.boost ~= nil
	if state.boost then
		boost.Text = `Potion: +{state.boost.strength} {state.boost.stat}, {clock(state.boost.secondsLeft)}`
	end
	local level = if state.role == "none" then "" else ` {state.roleLevel}`
	local locked = if state.role ~= "none" and not state.canSwitch then ` (switch at {Roles.SWITCH_LEVEL})` else ""
	role.Text = `{ROLE_NAMES[state.role]}{level}{locked}`
	trip.Visible = state.tripSeconds ~= nil
	if state.tripSeconds then
		trip.Text = `Strange place: {clock(state.tripSeconds)} left`
	end
	drawStats()
	drawSwitch()
	Hotbar.label("basket", "Basket", `{#state.basket}/{state.basketSize}`)
	Hotbar.label("potions", "Potions", if #state.potions > 0 then tostring(#state.potions) else "")
	Hotbar.label("rides", if state.riding == "walking" then "Rides" else "Get off", "")
	Panel.draw(state, results)
	Guide.show(if state.role == "none" then "done" else state.tutorial, card.AbsoluteSize.Y + 16)
end

local shown: { [TextLabel]: number } = {}

local function showFor(label: TextLabel, text: string, color: Color3, seconds: number)
	shown[label] = (shown[label] or 0) + 1
	local turn = shown[label]
	label.Text, label.TextColor3, label.Visible = text, color, true
	Ui.pop(label, 0.85)
	task.delay(seconds, function()
		if shown[label] == turn then
			label.Visible = false
		end
	end)
end

local TONES = { good = Ui.AMBER, bad = Ui.RED, plain = Ui.CREAM }

Remotes.State.OnClientEvent:Connect(function(newState)
	newState.notebook = newState.notebook or state.notebook
	state = newState
	draw()
end)

Remotes.Notice.OnClientEvent:Connect(function(notice)
	if notice.kind == "grown" then
		-- On a phone the announcement would cover the open panel.
		if Panel.isOpen() or QuizPanel.isOpen() then
			return
		end
		Sounds.play(if notice.rarity >= 4 then "rare" else "announce")
		local name = Rarities[notice.rarity].name
		local article = if string.match(name, "^[EU]") then "An" else "A"
		showFor(
			toast,
			`{article} {name} mushroom grew {WHERE[notice.place]} {notice.zone}`,
			Colors.rarities[notice.rarity],
			7
		)
	elseif notice.kind == "changed" then
		results, clues = {}, {}
		Panel.setClues(clues)
		Sounds.play("announce")
		showFor(toast, "The warning signs have changed. What you already picked keeps its old signs.", Ui.TOXIC, 10)
		if state then
			draw()
		end
	elseif notice.kind == "portal" then
		Sounds.play("rare")
		showFor(toast, "Something strange has opened, somewhere in the forest.", Ui.CREAM, 10)
	elseif notice.kind == "quiz" then
		QuizPanel.update(notice.view)
		Sounds.playQuizMusic(QuizPanel.isPlaying())
		if notice.news == "opened" then
			Sounds.play("quizJingle")
		end
		if QUIZ_NEWS[notice.news] and not notice.view.joined then
			Sounds.play("announce")
			showFor(toast, QUIZ_NEWS[notice.news], Ui.AMBER, 10)
		end
	elseif notice.kind == "pull" then
		QuizPanel.hide()
		Panel.show("closed")
		PullBar.start(notice.pull, function(seconds)
			Remotes.Act:FireServer("pull", seconds)
		end)
	elseif notice.kind == "spin" then
		if notice.userId == player.UserId then
			Panel.show("closed")
		end
		local ride = Rides.find(notice.ride)
		if ride then
			local isMine = notice.userId == player.UserId
			local isKnown = isMine or (state ~= nil and table.find(state.rides, ride.name) ~= nil)
			if isMine then
				task.spawn(CaseStrip.play, ride, if state then state.rides else {})
			end
			task.spawn(Wheel.spin, notice.landing, ride, isKnown)
		end
	elseif notice.kind == "stall" then
		QuizPanel.hide()
		Panel.openStall(notice)
	else
		if notice.kind == "clue" then
			clues[`{notice.clue.kind} {notice.clue.look}`] = notice.clue.isWarning
			Panel.setClues(clues)
			Sounds.play("good")
		end
		if notice.kind == "result" and notice.isToday then
			table.insert(results, { looks = notice.looks, poisonous = notice.poisonous })
			if #results > MOST_RESULTS then
				table.remove(results, 1)
			end
		end
		Sounds.play(notice.sound or notice.tone)
		showFor(message, notice.text, TONES[notice.tone], 5)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local station = prompt:FindFirstAncestorOfClass("Model")
	local page = station and STATION_PAGES[station.Name]
	if page then
		QuizPanel.hide()
		Panel.show(page :: any)
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")

local glow = Ui.make("Highlight", gui, {
	FillTransparency = 0.7,
	FillColor = Ui.AMBER,
	OutlineColor = Ui.CREAM,
	Enabled = false,
})
local mushrooms = Workspace:WaitForChild("Mushrooms")

-- Hides your own "See potions" prompt from yourself.
local function hideOwnStall(character: Model)
	local prompt = character:WaitForChild("HumanoidRootPart"):WaitForChild("Stall") :: ProximityPrompt
	prompt.MaxActivationDistance = 0
end
player.CharacterAdded:Connect(hideOwnStall)
if player.Character then
	task.spawn(hideOwnStall, player.Character)
end

while true do
	task.wait(0.2)
	Panel.refresh()
	QuizPanel.refresh()
	Hotbar.label("quiz", QuizPanel.label(), "")
	Hotbar.glow("quiz", QuizPanel.isOn())
	holdOpenItem()
	if state then
		drawSwitch()
	end
	local character = player.Character
	local nearest, best = nil, if state then state.senseRange else 0
	if character then
		local position = character:GetPivot().Position
		for _, model in mushrooms:GetChildren() do
			local distance = (model:GetPivot().Position - position).Magnitude
			if distance <= best then
				nearest, best = model, distance
			end
		end
	end
	Guide.point(mushrooms)
	glow.Adornee = nearest
	glow.Enabled = nearest ~= nil
	sense.Text = if nearest and not Panel.isOpen() then `You smell a mushroom, {math.round(best)} studs away` else ""
end
