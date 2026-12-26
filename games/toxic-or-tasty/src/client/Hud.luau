local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Zones = require(ReplicatedStorage.Shared.Zones)
local commas = require(ReplicatedStorage.Shared.commas)

local Pictures = require(script.Parent.Pictures)
local Ui = require(script.Parent.Ui)

-- Coins, income, stats and the next goal, always on the left side.
local Hud = {}

local STATS = { "speed", "jump", "nose" }

local frame: Frame
local coins: TextLabel
local income: TextLabel
local stats: TextLabel
local goal: TextLabel
local home: TextButton
local shownCoins = 0

function Hud.setUp(gui: ScreenGui, goHome: () -> ())
	frame = Ui.make("Frame", gui, {
		Name = "Hud",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(196, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.WOOD,
		Visible = false,
	})
	Ui.corner(frame, 12)
	Ui.pad(frame, 12, 10)
	Ui.skin(frame, "board", 3)
	Ui.list(frame, 3)
	local top = Ui.make("Frame", frame, {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundTransparency = 1,
	})
	local picture = Ui.make("ViewportFrame", top, {
		Size = UDim2.fromOffset(38, 38),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(180, 176, 170),
		LightColor = Color3.fromRGB(255, 246, 226),
		LightDirection = Vector3.new(-0.6, -1, -1),
	})
	task.spawn(function()
		Meshes.wait()
		Pictures.fill(picture, "stats")
	end)
	coins = Ui.text(top, "0", {
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -44, 1, 0),
		AutomaticSize = Enum.AutomaticSize.None,
		Font = Ui.TITLE,
		TextScaled = true,
		TextColor3 = Ui.AMBER,
	})
	Ui.make("UITextSizeConstraint", coins, { MaxTextSize = 30 })
	income = Ui.text(frame, "", { LayoutOrder = 2, TextSize = 15 })
	stats = Ui.text(frame, "", { LayoutOrder = 3, TextSize = 15 })
	goal = Ui.text(frame, "", { LayoutOrder = 4, TextSize = 15, TextColor3 = Ui.AMBER })
	home = Ui.button(frame, "Go home", Ui.CREAM, goHome)
	home.LayoutOrder = 5
end

function Hud.draw(state: any, isBeginning: boolean)
	coins.Text = commas(state.coins)
	if state.coins > shownCoins then
		Ui.pop(coins, 1.15)
	end
	shownCoins = state.coins
	income.Text = `+{commas(state.income)} a minute`
	income.Visible = state.income > 0
	local words = {}
	for index, stat in STATS do
		words[index] = `{Ui.capital(stat)} {state.stats[stat]}`
	end
	local fight = state.fight
	stats.Text = `{table.concat(words, "  ")}\nAttack {fight.attack}  Defense {fight.defense}  Health {fight.health}`
	stats.Visible = not isBeginning
	local gate = Zones.nextClosed(state.zones)
	goal.Visible = gate ~= nil and not isBeginning
	if gate then
		local have = math.min(state.points[gate.stat], gate.need)
		goal.Text = `Next: {gate.name}\n{Ui.capital(gate.stat)} {have}/{gate.need}, {commas(gate.price)} coins`
	end
end

function Hud.show(isShown: boolean, mayGoHome: boolean)
	frame.Visible = isShown
	home.Visible = mayGoHome
end

-- Narrower on a phone, clear of the thumbstick.
function Hud.fit(isSmall: boolean)
	frame.Size = UDim2.fromOffset(if isSmall then 184 else 196, 0)
	frame.Position = UDim2.new(0, 12, if isSmall then 0.42 else 0.5, 0)
	for _, label in { income, stats, goal } do
		label.TextSize = if isSmall then 13 else 15
	end
end

return Hud
