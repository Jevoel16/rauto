local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Brew = require(ReplicatedStorage.Shared.Brew)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Items = require(ReplicatedStorage.Shared.Items)
local Pull = require(ReplicatedStorage.Shared.Pull)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local commas = require(ReplicatedStorage.Shared.commas)

local FightView = require(script.FightView)
local Flight = require(script.Flight)
local GardenView = require(script.GardenView)
local CaseStrip = require(script.CaseStrip)
local Gates = require(script.Gates)
local Guide = require(script.Guide)
local Hotbar = require(script.Hotbar)
local Hud = require(script.Hud)
local MapPanel = require(script.MapPanel)
local Motion = require(script.Motion)
local Panel = require(script.Panel)
local Poses = require(script.Poses)
local Prompts = require(script.Prompts)
local PullBar = require(script.PullBar)
local QuizPanel = require(script.QuizPanel)
local Sounds = require(script.Sounds)
local Ui = require(script.Ui)
local Wheel = require(script.Wheel)

local Remotes = ReplicatedStorage.Remotes
local MOST_RESULTS = 12
local WHERE = { ground = "in", tree = "up in a tree at", high = "high up on", cave = "underground in" }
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

Ui.setUp()

-- Above Roblox's touch controls, so the thumbstick can't take taps meant for a panel.
local gui = Ui.make(
	"ScreenGui",
	nil,
	{ Name = "Foraging", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
)

-- Only for things that can't wait: poison, a running potion and the time left in a portal.
local card = Ui.make("Frame", gui, {
	Name = "Warnings",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(190, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.WOOD,
	Visible = false,
})
Ui.corner(card, 10)
Ui.pad(card, 12, 8)
Ui.skin(card, "board", 3)
Ui.list(card, 3)
local health = Ui.text(card, "", { Name = "Health", LayoutOrder = 1, TextSize = 14, TextColor3 = Ui.TOXIC })
local boost = Ui.text(card, "", { Name = "Boost", LayoutOrder = 2, TextSize = 14, TextColor3 = Ui.AMBER })
local trip = Ui.text(card, "", { Name = "Trip", LayoutOrder = 3, TextSize = 14, TextColor3 = Ui.AMBER })

-- Announcements and messages stack up from the bottom, clear of the chat and the thumbstick.
local stack = Ui.make("Frame", gui, {
	Name = "Messages",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -92),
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
local award = line("Award", 3, 18)
for _, label in { toast, message, award } do
	label.BackgroundColor3 = Ui.WOOD
	label.BackgroundTransparency = 0
	label.TextStrokeTransparency = 1
	Ui.corner(label, 10)
	Ui.pad(label, 14, 8)
	Ui.skin(label, "plank", 2)
end
local sense = line("Sense", 4, 16)

Panel.setUp(gui)
CaseStrip.setUp(gui)
Flight.setUp(gui)
Sounds.setUp()
Poses.setUp()
Motion.setUp()
GardenView.setUp()
Ui.onClick = function()
	Sounds.play("click")
end
QuizPanel.setUp(gui, function()
	Panel.show("closed")
end)
PullBar.setUp(gui)
Prompts.setUp()
FightView.setUp(gui)
MapPanel.setUp(gui, function()
	Panel.show("closed")
	QuizPanel.hide()
end)

-- A new player sees only the garden and the pointer. So does everyone until their progress arrives.
local function isBeginning(): boolean
	return state == nil or Tutorial.isInGarden(state.tutorial)
end

-- The item in the hand is always the one whose page is open.
local function holdOpenItem()
	local open: string? = if QuizPanel.isOpen() then "quiz" elseif Panel.isInBook() then "notebook" else Panel.page()
	local isItem = false
	for _, item in Items do
		isItem = isItem or item.id == open
	end
	Hotbar.hold(if isItem then open else nil)
	-- On a phone there is only room for the open page.
	local isSmall = (Workspace.CurrentCamera :: Camera).ViewportSize.Y < 500
	local isCovered = isSmall and (Panel.isOpen() or QuizPanel.isOpen() or MapPanel.isOpen())
	Hotbar.show(not CaseStrip.isOpen() and not isCovered and not isBeginning())
	Panel.fit(isSmall)
	FightView.refresh(isSmall)
	Guide.cover(isCovered)
	local side = MapPanel.fit(isSmall)
	-- Portal worlds aren't on the map.
	local isAway = state ~= nil and state.tripSeconds ~= nil
	MapPanel.showMini(not isBeginning() and not isAway and not CaseStrip.isOpen() and not isCovered)
	Hud.fit(isSmall)
	-- A page needs this space on a narrow screen.
	local isInTheWay = (Panel.isOpen() or QuizPanel.isOpen() or MapPanel.isOpen()) and gui.AbsoluteSize.X < 1_000
	local mayGoHome = not isBeginning()
		and not isAway
		and not FightView.isOn()
		and state.hasGarden
		and not Stations.isInGarden(player)
	Hud.show(state ~= nil and not isCovered and not isInTheWay and not CaseStrip.isOpen(), mayGoHome)
	-- Above the small map, or beside it on a phone, where the right thumb needs the space below.
	if isSmall then
		card.AnchorPoint = Vector2.new(1, 0)
		card.Position = UDim2.new(1, if isAway then -12 else -side - 20, 0, 8)
	else
		card.AnchorPoint = Vector2.one
		card.Position = UDim2.new(1, -12, 1, if isAway then -12 else -side - 24)
	end
	if isCovered or FightView.isOn() or PullBar.isOn() then
		toast.Visible = false
	end
	-- Messages move down into the free space, clear of the signs and buttons of a page.
	-- In a low window a page reaches the item bar, so they cover the bar for a moment instead.
	local isLow = gui.AbsoluteSize.Y < 590 and Panel.isOpen()
	local up = if isCovered then 4 elseif isLow then 8 elseif CaseStrip.isOpen() then 24 else 92
	stack.Position = UDim2.new(0.5, 0, 1, -up)
end

local function chooseItem(id: string)
	-- Both hands are busy while pulling or fighting a mushroom.
	if isBeginning() or PullBar.isOn() or FightView.isOn() then
		return
	end
	if id == "quiz" then
		QuizPanel.toggle()
	elseif id == "rides" and state.riding ~= "walking" then
		Remotes.Act:FireServer("ride")
		Panel.show("closed")
	else
		QuizPanel.hide()
		Panel.toggle(if id == "notebook" and Panel.isInBook() then Panel.page() else id :: any)
	end
	holdOpenItem()
end
Hotbar.setUp(gui, chooseItem)
for _, name in { "Panel", "Quiz", "CaseStrip", "Map" } do
	gui[name]:GetPropertyChangedSignal("Visible"):Connect(function()
		-- An announcement from before would cover the page that just opened.
		if gui[name].Visible then
			toast.Visible = false
			gui.Banner.Visible = false
			if name ~= "Map" then
				MapPanel.hide()
			end
		end
		holdOpenItem()
	end)
end

local mapInput = Ui.make("InputContext", gui, { Name = "MapInput", Priority = 1_000 })
local mapAction = Ui.make("InputAction", mapInput, { Name = "Map" })
Ui.make("InputBinding", mapAction, { KeyCode = Enum.KeyCode.M })
mapAction.Pressed:Connect(function()
	local isBusy = PullBar.isOn() or CaseStrip.isOpen() or UserInputService:GetFocusedTextBox() ~= nil
	if not isBeginning() and not isBusy then
		MapPanel.toggle()
	end
end)
Hud.setUp(gui, function()
	Remotes.Act:FireServer("home")
end)
Guide.setUp(gui, function()
	Remotes.Act:FireServer("tutorial", "skipped")
end)

local function clock(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

local function draw()
	local poisoned = state.health.status == "poisoned"
	health.Visible = poisoned
	if poisoned then
		health.Text =
			`Poisoned: -{state.health.strength} all stats, {clock(state.health.secondsLeft)}\nAnother one is deadly.`
	end
	boost.Visible = state.boost ~= nil
	if state.boost then
		boost.Text = `Potion: +{state.boost.strength} {state.boost.stat}, {clock(state.boost.secondsLeft)}`
	end
	trip.Visible = state.tripSeconds ~= nil
	if state.tripSeconds then
		trip.Text = `Strange place: {clock(state.tripSeconds)} left`
	end
	card.Visible = health.Visible or boost.Visible or trip.Visible
	Hotbar.label("basket", "Basket", `{#state.basket}/{state.basketSize}`)
	Hotbar.label("potions", "Potions", if #state.potions > 0 then tostring(#state.potions) else "")
	Hotbar.label("rides", if state.riding == "walking" then "Rides" else "Get off", "")
	Hotbar.label("notebook", "Book", "")
	Hud.draw(state, isBeginning())
	Gates.show(state)
	MapPanel.setOpen(state.zones)
	Panel.draw(state, results)
	Guide.show(state.tutorial, -card.Position.Y.Offset + (if card.Visible then card.AbsoluteSize.Y + 8 else 0))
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

-- Bigger than any other message, and at the top, because this one is rare.
local banner = Ui.make("Frame", gui, {
	Name = "Banner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 14),
	Size = UDim2.fromScale(0.6, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.WOOD,
	Visible = false,
	ZIndex = 7,
})
Ui.make("UISizeConstraint", banner, { MaxSize = Vector2.new(520, math.huge) })
Ui.corner(banner, 14)
Ui.pad(banner, 18, 12)
Ui.skin(banner, "board", 0)
Ui.make("UIStroke", banner, {
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Color = Colors.rarities[7],
	Thickness = 4,
})
Ui.list(banner, 2)
local bannerTitle = Ui.text(banner, "", {
	LayoutOrder = 1,
	Font = Ui.TITLE,
	TextSize = 26,
	TextColor3 = Colors.rarities[7],
	TextXAlignment = Enum.TextXAlignment.Center,
})
local bannerText = Ui.text(banner, "", { LayoutOrder = 2, TextXAlignment = Enum.TextXAlignment.Center })
local bannerCount = 0

local function showBanner(heading: string, text: string)
	Sounds.play("secret")
	-- It would cover the top of an open page.
	if Panel.isOpen() or QuizPanel.isOpen() or MapPanel.isOpen() then
		showFor(toast, heading, Colors.rarities[7], 10)
		return
	end
	bannerCount += 1
	local turn = bannerCount
	bannerTitle.Text, bannerText.Text = heading, text
	bannerText.Visible = text ~= ""
	banner.Visible = true
	Ui.pop(banner, 0.7)
	task.delay(10, function()
		if bannerCount == turn then
			banner.Visible = false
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
		if isBeginning() or FightView.isOn() or Panel.isOpen() or QuizPanel.isOpen() or MapPanel.isOpen() then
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
	elseif notice.kind == "secret" then
		if isBeginning() then
			return
		elseif notice.news == "grew" then
			showBanner("A secret mushroom is hiding", "It has no smell and no light. Whoever finds it keeps it.")
		elseif notice.news == "found" then
			showBanner(`{notice.name} found the secret mushroom!`, "")
		else
			showBanner("The secret mushroom is gone", "Nobody found it this time.")
		end
	elseif notice.kind == "changed" then
		results, clues = {}, {}
		Panel.setClues(clues)
		Sounds.play("announce")
		showFor(toast, "The warning signs have changed. What you already picked keeps its old signs.", Ui.TOXIC, 10)
		if state then
			draw()
		end
	elseif notice.kind == "award" then
		Sounds.play("rare")
		-- A returning player can get many at once, for what they did before achievements existed.
		local many = #notice.names > 3
		local what = if many
			then `You earned {#notice.names} achievements`
			else `Achievement: {table.concat(notice.names, ", ")}`
		showFor(award, `{what}. +{commas(notice.coins)} coins`, Ui.AMBER, 7)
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
		MapPanel.hide()
		Panel.show("closed")
		PullBar.start({
			bars = { notice.pull },
			words = "Stop the marker in the yellow zone for a clue",
			press = "pull",
			limit = Pull.LIMIT,
			gap = 0,
		}, function(stops)
			Remotes.Act:FireServer("pull", stops[1])
		end)
	elseif notice.kind == "brew" then
		-- The page would cover the bar.
		Panel.show("closed")
		PullBar.start({
			bars = notice.bars,
			words = "Hit the yellow zones",
			press = "stir",
			limit = Brew.LIMIT,
			gap = Brew.GAP,
		}, function(stops)
			Remotes.Act:FireServer("stir", stops)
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
	elseif notice.kind == "choosePlant" then
		QuizPanel.hide()
		Panel.show("basket")
	elseif notice.kind == "planted" then
		Sounds.play("pull")
	elseif notice.kind == "collected" then
		GardenView.collected(notice.coins)
	elseif notice.kind == "built" then
		GardenView.built()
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

-- Studio's Ctrl+A and Ctrl+D also work while playing, and copy the whole world on this screen only.
-- The server doesn't know the copied mushrooms, so they could never be picked and never went away.
local originals = { Mushrooms = mushrooms, Map = Workspace:WaitForChild("Map") }
local function removeCopy(child: Instance)
	local original = originals[child.Name]
	if original and child ~= original then
		task.defer(child.Destroy, child)
	end
end
Workspace.ChildAdded:Connect(removeCopy)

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
	local character = player.Character
	local nearest, best = nil, if state then state.senseRange else 0
	if character then
		local position = character:GetPivot().Position
		for _, model in mushrooms:GetChildren() do
			local distance = (model:GetPivot().Position - position).Magnitude
			-- The secret one has no smell.
			if distance <= best and not model:GetAttribute("Secret") then
				nearest, best = model, distance
			end
		end
	end
	-- Below the health bars of a fight.
	banner.Position = UDim2.new(0.5, 0, 0, if FightView.isOn() then 104 else 14)
	Guide.point(mushrooms, if state then #state.basket else 0, PullBar.isOn() or FightView.isOn())
	GardenView.showPrices(if state then state.coins else 0)
	glow.Adornee = nearest
	glow.Enabled = nearest ~= nil
	sense.Text = if nearest
			and not Panel.isOpen()
			and not FightView.isOn()
			and not PullBar.isOn()
			and not isBeginning()
		then `You smell a mushroom, {math.round(best)} studs away`
		else ""
	sense.Visible = sense.Text ~= ""
end
