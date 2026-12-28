local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Brew = require(ReplicatedStorage.Shared.Brew)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Extras = require(ReplicatedStorage.Shared.Extras)
local Items = require(ReplicatedStorage.Shared.Items)
local Keeper = require(ReplicatedStorage.Shared.Keeper)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Path = require(ReplicatedStorage.Shared.Path)
local Portal = require(ReplicatedStorage.Shared.Portal)
local Rain = require(ReplicatedStorage.Shared.Rain)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local shorten = require(ReplicatedStorage.Shared.shorten)

local Events = require(script.Events)
local FightView = require(script.FightView)
local Flight = require(script.Flight)
local GardenView = require(script.GardenView)
local CaseStrip = require(script.CaseStrip)
local Guide = require(script.Guide)
local Hotbar = require(script.Hotbar)
local Hud = require(script.Hud)
local HuntView = require(script.HuntView)
local KeeperView = require(script.KeeperView)
local Motion = require(script.Motion)
local Panel = require(script.Panel)
local Poses = require(script.Poses)
local Prompts = require(script.Prompts)
local PotsList = require(script.PotsList)
local PullBar = require(script.PullBar)
local QuizPanel = require(script.QuizPanel)
local SectionView = require(script.SectionView)
local Shopkeepers = require(script.Shopkeepers)
local Sounds = require(script.Sounds)
local Ui = require(script.Ui)
local Wheel = require(script.Wheel)

local Remotes = ReplicatedStorage.Remotes
local MOST_RESULTS = 12
local BANNER_TOP = 80
local QUIZ_NEWS = {
	opened = "The mushroom quiz starts soon. Tap Quiz at the side to join.",
	reminder = "One minute until the mushroom quiz. Tap Quiz at the side to join.",
	started = "The mushroom quiz has started. You can still join.",
}
local STATION_PAGES = { Merchant = "basket", Cauldron = "basket", Shop = "shop", Wheel = "wheel" }

local player = Players.LocalPlayer
local state: any = nil
local results: { Panel.Result } = {}
-- How many kinds the player knew when they last looked in the Index.
local seenKinds: number? = nil

-- Above Roblox's touch controls, so the thumbstick can't take taps meant for a panel.
local gui = Ui.make(
	"ScreenGui",
	nil,
	{ Name = "Game", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }
)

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
	label.BackgroundColor3 = Ui.PANEL
	label.BackgroundTransparency = 0
	label.TextStrokeTransparency = 1
	Ui.corner(label, 10)
	Ui.pad(label, 14, 8)
	Ui.edge(label, 2)
end

Panel.setUp(gui)
CaseStrip.setUp(gui)
Flight.setUp(gui)
Sounds.setUp()
Poses.setUp()
Motion.setUp()
GardenView.setUp()
KeeperView.setUp()
Shopkeepers.setUp()
SectionView.setUp(gui)
HuntView.setUp(gui)
PotsList.setUp(gui)
Events.setUp(gui)
Ui.onClick = function()
	Sounds.play("click")
end
QuizPanel.setUp(gui, function()
	Panel.show("closed")
end)
PullBar.setUp(gui)
Prompts.setUp()
FightView.setUp(gui)
Events.add("ward", 1, Ui.TOXIC)
Events.add("speed", 2, Ui.TOXIC)
Events.add("rain", 4, Ui.AMBER)
Events.add("portal", 5, Ui.AMBER)
-- Filled in once pages can open. Only testers ever see this one.
local openTester: () -> ()
Events.add("tester", 0, Ui.TOXIC, function()
	openTester()
end)
Events.add("quiz", 6, Ui.AMBER, function()
	QuizPanel.toggle()
end)

-- A new player sees only the coins and the pointer. So does everyone until their progress arrives.
local function isBeginning(): boolean
	return state == nil or Tutorial.isOn(state.tutorial)
end

local function isPageOpen(): boolean
	return Panel.isOpen() or QuizPanel.isOpen()
end

-- Decides what is on the screen. Called often, because most of it depends on more than one thing.
local function arrange()
	local open: string? = Panel.page()
	local isItem = false
	for _, item in Items do
		isItem = isItem or item.id == open
	end
	Hotbar.hold(if isItem then open else nil)
	local isSmall = (Workspace.CurrentCamera :: Camera).ViewportSize.Y < 500
	-- On a phone there is only room for the open page.
	local isCovered = CaseStrip.isOpen() or (isSmall and isPageOpen())
	local isPlaying = state ~= nil and not isBeginning()
	-- A page needs the sides on a narrow screen.
	local hasSides = not isPageOpen() or gui.AbsoluteSize.X >= 1_000
	local trip = if state then state.trip else nil
	local mayGoHome = isPlaying
		and not (trip and trip.isOver)
		and not FightView.isOn()
		and not SectionView.isChased()
		and (trip ~= nil or (state.hasGarden and not Stations.isInGarden(player)))
	local homeText = if trip then `Go home with {trip.found}` else "Go home"
	Hotbar.show(not isCovered and isPlaying)
	Hud.show(state ~= nil and not isCovered and hasSides, isPlaying, if mayGoHome then homeText else nil)
	SectionView.setWorld(if trip then trip.id else nil)
	-- Below the clock of a secret world.
	gui.Banner.Position = UDim2.new(0.5, 0, 0, if trip then 134 else BANNER_TOP)
	HuntView.draw(trip, not isPageOpen() and not CaseStrip.isOpen())
	Events.show(isPlaying and not isCovered and hasSides)
	PotsList.refresh(isPlaying and not isPageOpen() and not CaseStrip.isOpen() and not FightView.isOn())
	SectionView.refresh(if state then state.speed else 0, not isPageOpen() and not CaseStrip.isOpen(), isSmall)
	for _, one in { Panel, Hud, Events, PotsList } :: { any } do
		one.fit(isSmall)
	end
	FightView.refresh(isSmall)
	Guide.cover(isCovered)
	if isCovered or FightView.isOn() or PullBar.isOn() then
		toast.Visible = false
	end
	-- In a low window a page reaches the item bar, so messages cover the bar for a moment instead.
	local isLow = gui.AbsoluteSize.Y < 590 and Panel.isOpen()
	local up = if isCovered then 4 elseif isLow then 8 else 92
	stack.Position = UDim2.new(0.5, 0, 1, -up)
end

-- Both hands are busy while brewing or fighting.
local function isBusy(): boolean
	return isBeginning() or PullBar.isOn() or FightView.isOn()
end

local function openPage(page: Panel.Page)
	if not isBusy() then
		QuizPanel.hide()
		Panel.toggle(page)
		arrange()
	end
end

function openTester()
	openPage("tester")
end

local function chooseItem(id: string)
	if id == "rides" and state and state.riding ~= "walking" and not isBusy() then
		Remotes.Act:FireServer("ride")
		Panel.show("closed")
	else
		openPage(id :: any)
	end
end
Hotbar.setUp(gui, chooseItem)
for _, name in { "Panel", "Quiz", "CaseStrip" } do
	gui[name]:GetPropertyChangedSignal("Visible"):Connect(function()
		-- An announcement from before would cover the page that just opened.
		if gui[name].Visible then
			toast.Visible = false
			gui.Banner.Visible = false
		end
		arrange()
	end)
end

local function countKinds(): number
	local count = 0
	for _ in state.notebook do
		count += 1
	end
	return count
end

local function canBuy(): boolean
	for id, item in Equipment do
		local level = item.levels[state.levels[id] + 1]
		if level and state.coins >= level.price then
			return true
		end
	end
	return false
end

local function drawHud()
	Hud.draw(state, countKinds() - (seenKinds or 0), canBuy())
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

-- When the player pressed Go home in a secret world, and how long a second press counts.
local SURE_SECONDS = 4
local askedHomeAt = 0

Hud.setUp(gui, {
	shop = function()
		openPage("shop")
	end,
	index = function()
		if Panel.isInBook() and Panel.page() ~= "awards" then
			Panel.show("closed")
		else
			openPage("notebook")
		end
		if state and not isBusy() then
			seenKinds = countKinds()
			drawHud()
		end
	end,
	stats = function()
		openPage("stats")
	end,
	home = function()
		local trip = state and state.trip
		-- There is no way back in, so it takes a second press.
		if trip and os.clock() - askedHomeAt > SURE_SECONDS then
			askedHomeAt = os.clock()
			local what = if trip.found == 0 then "nothing" else `your {trip.found}`
			showFor(message, `Leave now and take {what} home? Press again.`, Ui.AMBER, SURE_SECONDS)
			return
		end
		askedHomeAt = 0
		Remotes.Act:FireServer("home")
	end,
	pots = function()
		if state then
			PotsList.toggle(state)
		end
	end,
	awards = function()
		openPage("awards")
	end,
	wheel = function()
		openPage("wheel")
	end,
})
Guide.setUp(gui, function()
	Remotes.Act:FireServer("tutorial", "skipped")
end)

local function drawEvents()
	local isRaining, left = Rain.at(math.floor(Workspace:GetServerTimeNow()))
	Events.set("rain", "Spore Rain", Events.time(left), isRaining)
	if Extras.portals then
		local hidden = Workspace:GetAttribute("HiddenPortals") or 0
		local _, untilNext = Portal.at(math.floor(Workspace:GetServerTimeNow()))
		local label = if hidden > 0 then `Portals open: {hidden}` else "Secret portal"
		Events.set("portal", label, Events.time(untilNext), hidden > 0)
	end
	if Extras.quiz then
		local name, clock = QuizPanel.label()
		Events.set("quiz", name, clock, QuizPanel.isOn())
	end
	if not state then
		return
	end
	Events.set("tester", if state.isTester then "Tester" else nil, "Open")
	local ward, speed = state.boosts.ward, state.boosts.speed
	Events.set(
		"ward",
		if ward then `Ward {ward.strength}%` else nil,
		if ward then Events.time(ward.secondsLeft) else nil
	)
	Events.set(
		"speed",
		if speed then `Speed +{speed.strength}` else nil,
		if speed then Events.time(speed.secondsLeft) else nil
	)
end

local function draw()
	seenKinds = seenKinds or countKinds()
	Hotbar.label("basket", "Basket", `{#state.basket}/{state.basketSize}`)
	Hotbar.label("potions", "Potions", if #state.potions > 0 then tostring(#state.potions) else "")
	if Extras.rides then
		Hotbar.label("rides", if state.riding == "walking" then "Rides" else "Get off", "")
	end
	drawHud()
	PotsList.draw(state)
	Panel.draw(state, results)
	Guide.show(state.tutorial)
end

-- Bigger than any other message, and at the top, because this one is rare.
local banner = Ui.make("Frame", gui, {
	Name = "Banner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, BANNER_TOP),
	Size = UDim2.fromScale(0.6, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.PANEL,
	Visible = false,
	ZIndex = 7,
})
Ui.make("UISizeConstraint", banner, { MaxSize = Vector2.new(520, math.huge) })
Ui.corner(banner, 14)
Ui.pad(banner, 18, 12)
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
	if isPageOpen() then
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

-- Everyone hears who found a portal, and how it went.
local function onPortal(notice: any)
	if isBeginning() then
		return
	end
	local isMine = notice.userId == player.UserId
	local news = notice.news
	if news == "opened" then
		local place = Path.SECTIONS[notice.section].name
		showBanner("A secret portal has opened!", `It is hidden in {place}, and only one player can go in.`)
	elseif news == "entered" then
		if isMine then
			local what = if notice.most == 1
				then "Your basket has room for 1"
				else `Your basket has room for {notice.most}`
			showBanner(
				`{what}. Choose well!`,
				"10 rare ones hide here, and none of them shine. Too late means empty hands, and you can go home early."
			)
		else
			local place = Path.SECTIONS[notice.section].name
			showFor(toast, `{notice.name} found the portal in {place}!`, Ui.CREAM, 8)
		end
	elseif news == "complete" then
		local what = if notice.found == 1 then "1 mushroom" else `{notice.found} mushrooms`
		if isMine then
			showBanner("Your basket is full!", `You take {what} home.`)
		else
			showFor(toast, `{notice.name} brought {what} home from a secret world!`, Ui.AMBER, 8)
		end
	elseif isMine then
		local isLate = news == "late"
		local what = if notice.found == 1 then "1 mushroom" else `{notice.found} mushrooms`
		Sounds.play(if isLate then "bad" else "rare")
		showFor(
			message,
			if isLate then "Time's up! The secret world kept everything." else `Home with {what}. Plant them!`,
			if isLate then Ui.RED else Ui.AMBER,
			8
		)
	else
		local how = if news == "late" then "ran out of time in" else `brought {notice.found} of {notice.most} home from`
		showFor(toast, `{notice.name} {how} a secret world.`, Ui.CREAM, 8)
	end
end

local TONES = { good = Ui.AMBER, bad = Ui.RED, plain = Ui.CREAM }

Remotes.State.OnClientEvent:Connect(function(newState)
	newState.notebook = newState.notebook or state.notebook
	state = newState
	draw()
end)

Remotes.Notice.OnClientEvent:Connect(function(notice)
	if notice.kind == "run" then
		showFor(message, `You have the {Kinds[notice.mushroom].name}! Run home!`, Ui.AMBER, 4)
	elseif notice.kind == "caught" then
		SectionView.knock(notice.from, Keeper.STUN_SECONDS)
		Sounds.play("bad")
		local what = if notice.count == 1 then "your mushroom" else `{notice.count} mushrooms`
		showFor(message, if notice.count > 0 then `Caught! You lost {what}.` else "Caught!", Ui.RED, 5)
	elseif notice.kind == "brought" then
		Sounds.play("rare")
		local what = if notice.count == 1 then "It's yours" else `All {notice.count} are yours`
		showFor(message, `Home! {what}. Plant it in a pot.`, Ui.AMBER, 5)
	elseif notice.kind == "rain" then
		if not isBeginning() then
			Sounds.play("announce")
			showFor(toast, "Spore Rain! Better mushrooms grow for a minute.", Ui.AMBER, 8)
		end
	elseif notice.kind == "rare" then
		if not isBeginning() then
			Sounds.play("announce")
			showFor(toast, notice.text, Colors.rarities[notice.rarity], 8)
		end
	elseif notice.kind == "secret" then
		if isBeginning() then
			return
		elseif notice.news == "grew" then
			showBanner("A secret mushroom is hiding", "It is small and has no light. Look beyond Haze Hollow.")
		elseif notice.news == "moved" then
			showBanner("The secret mushroom got away!", "It hides in a new place now. Look beyond Haze Hollow.")
		elseif notice.news == "found" then
			showBanner(`{notice.name} found the secret mushroom!`, "")
		else
			showBanner("The secret mushroom is gone", "Nobody found it this time.")
		end
	elseif notice.kind == "changed" then
		results = {}
		Sounds.play("announce")
		showFor(toast, "New warning signs, and fresh mushrooms everywhere.", Ui.TOXIC, 10)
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
		showFor(award, `{what}. +{shorten(notice.coins)} coins`, Ui.AMBER, 7)
	elseif notice.kind == "portal" then
		onPortal(notice)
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
				if #notice.prizes > 1 then
					task.spawn(CaseStrip.playMany, notice.prizes, notice.isFast)
				else
					task.spawn(CaseStrip.play, ride, if state then state.rides else {}, notice.isFast)
				end
			end
			task.spawn(Wheel.spin, notice.landing, ride, isKnown, notice.isFast)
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
	if prompt.Name == "Yard" then
		if not isBusy() then
			QuizPanel.hide()
			Panel.show("yard")
		end
		return
	end
	local station = prompt:FindFirstAncestorOfClass("Model")
	local page = station and STATION_PAGES[station.Name]
	if page then
		QuizPanel.hide()
		Panel.show(page :: any)
	end
end)

gui.Parent = player:WaitForChild("PlayerGui")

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
	drawEvents()
	arrange()
	Guide.point(mushrooms, if state then #state.basket else 0, PullBar.isOn() or FightView.isOn())
	GardenView.showPrices(if state then state.coins else 0)
end
