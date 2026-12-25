local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Rarities = require(ReplicatedStorage.Shared.Rarities)

local Panel = require(script.Panel)
local Ui = require(script.Ui)

local Remotes = ReplicatedStorage.Remotes
local MOST_RESULTS = 12
local ROLE_NAMES = { none = "No role yet", witch = "Witch", forager = "Forager" }
local STATION_PAGES = { Merchant = "basket", Cauldron = "basket", Shop = "shop" }

local player = Players.LocalPlayer
local state: any = nil
local results: { Panel.Result } = {}

local gui = Ui.make("ScreenGui", nil, { Name = "Foraging", ResetOnSpawn = false })

local card = Ui.make("Frame", gui, {
	Name = "Stats",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.fromOffset(190, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Ui.MOSS,
	BackgroundTransparency = 0.12,
})
Ui.corner(card, 10)
Ui.pad(card, 12, 8)
Ui.list(card, 2)
local coins = Ui.text(card, "Loading", { Name = "Coins", LayoutOrder = 1, Font = Ui.TITLE, TextSize = 20 })
local stats = Ui.text(card, "", { Name = "Numbers", LayoutOrder = 2, TextSize = 14 })
local health = Ui.text(card, "", { Name = "Health", LayoutOrder = 3, TextSize = 14, TextColor3 = Ui.TOXIC })
local boost = Ui.text(card, "", { Name = "Boost", LayoutOrder = 4, TextSize = 14, TextColor3 = Ui.AMBER })
local role = Ui.text(card, "", { Name = "Role", LayoutOrder = 5, TextSize = 14 })
local switch = Ui.button(card, "Switch role", Ui.CREAM, function()
	Remotes.Act:FireServer("switchRole")
end)
switch.Name = "Switch"
switch.LayoutOrder = 6
switch.TextSize = 14
switch.Visible = false

local menu = Ui.make("Frame", gui, {
	Name = "Menu",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 8),
	Size = UDim2.fromOffset(116, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
})
Ui.list(menu, 6)
local buttons = {}
for order, page in { "basket", "potions", "notebook" } do
	local button = Ui.button(menu, "", Ui.CREAM, function()
		Panel.toggle(page :: any)
	end)
	button.Name = page
	button.LayoutOrder = order
	button.AutomaticSize = Enum.AutomaticSize.None
	button.Size = UDim2.new(1, 0, 0, 36)
	buttons[page] = button
end
buttons.notebook.Text = "Notebook"

local toast = Ui.text(gui, "", {
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(1, -350, 0, 0),
	BackgroundTransparency = 0.08,
	BackgroundColor3 = Ui.MOSS,
	Font = Ui.TITLE,
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Center,
	Visible = false,
})
Ui.corner(toast, 10)
Ui.pad(toast, 14, 10)
Ui.make("UISizeConstraint", toast, { MaxSize = Vector2.new(440, math.huge) })

local message = Ui.text(gui, "", {
	Name = "Message",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -92),
	Size = UDim2.fromScale(0.6, 0),
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.4,
	Visible = false,
	ZIndex = 5,
})

local sense = Ui.text(gui, "", {
	Name = "Sense",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -64),
	Size = UDim2.fromScale(0.6, 0),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeTransparency = 0.5,
})

Panel.setUp(gui)

local function clock(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

local function draw()
	coins.Text = `{state.coins} coins`
	stats.Text = `Speed {state.stats.speed}   Jump {state.stats.jump}   Nose {state.stats.nose}`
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
	role.Text = `{ROLE_NAMES[state.role]}{level}`
	switch.Visible = state.counts.witch > 0 and state.counts.forager > 0
	buttons.basket.Text = `Basket {#state.basket}/{state.basketSize}`
	buttons.potions.Text = `Potions {#state.potions}`
	Panel.draw(state, results)
end

local shown: { [TextLabel]: number } = {}

local function showFor(label: TextLabel, text: string, color: Color3, seconds: number)
	shown[label] = (shown[label] or 0) + 1
	local turn = shown[label]
	label.Text, label.TextColor3, label.Visible = text, color, true
	task.delay(seconds, function()
		if shown[label] == turn then
			label.Visible = false
		end
	end)
end

local TONES = { good = Ui.AMBER, bad = Ui.RED, plain = Ui.CREAM }

Remotes.State.OnClientEvent:Connect(function(newState)
	state = newState
	draw()
end)

Remotes.Notice.OnClientEvent:Connect(function(notice)
	if notice.kind == "grown" then
		local name = Rarities[notice.rarity].name
		local article = if string.match(name, "^[EU]") then "An" else "A"
		showFor(toast, `{article} {name} mushroom grew in {notice.zone}`, Colors.rarities[notice.rarity], 7)
	elseif notice.kind == "changed" then
		results = {}
		showFor(toast, "The warning signs have changed. What you already picked keeps its old signs.", Ui.TOXIC, 10)
		if state then
			draw()
		end
	else
		if notice.kind == "result" then
			table.insert(results, { looks = notice.looks, poisonous = notice.poisonous })
			if #results > MOST_RESULTS then
				table.remove(results, 1)
			end
		end
		showFor(message, notice.text, TONES[notice.tone], 4)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local station = prompt:FindFirstAncestorOfClass("Model")
	local page = station and STATION_PAGES[station.Name]
	if page then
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

while true do
	task.wait(0.2)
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
	glow.Adornee = nearest
	glow.Enabled = nearest ~= nil
	sense.Text = if nearest then `You smell a mushroom, {math.round(best)} studs away` else ""
end
