local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Chests = require(ReplicatedStorage.Shared.Chests)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)

local Chest = require(script.Parent.Chest)
local Pictures = require(script.Parent.Pictures)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local CARD, GAP, HEIGHT = 104, 8, 122
local STEP = CARD + GAP
-- The card that wins, and how many slide past in all.
local WINNER, COUNT = 32, 38
-- Time at the end of each strip to look at what it stopped on.
local REST = 0.7
local SHOW_SECONDS = 2.6
-- How long the prizes of a bundle stay, and how they are laid out.
local BUNDLE_SECONDS = 5
local PER_ROW, SMALL = 5, 84

local CaseStrip = {}

local random = Random.new()
local frame: Frame
local title: TextLabel
local window: Frame
local track: Frame
local marker: Frame
local playing = 0

export type Prize = { name: string, isNew: boolean }

local function roll(most: number): number
	return random:NextInteger(1, most)
end

local function addCard(index: number, color: Color3, label: string, draw: (Frame) -> ()): Frame
	local card = Ui.make("Frame", track, {
		Name = `Card{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, (index - 0.5) * STEP, 0.5, 0),
		Size = UDim2.fromOffset(CARD, HEIGHT),
		BackgroundColor3 = Ui.CARD,
		BorderSizePixel = 0,
	})
	Ui.corner(card, 8)
	Ui.make("UIStroke", card, { Color = color, Thickness = 2 })
	draw(card)
	Ui.text(card, label, {
		Position = UDim2.fromOffset(0, 92),
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 15,
		TextColor3 = color,
	})
	return card
end

-- Slides the cards past the marker and stops on the winner. Cards are made just before they come into view.
local function slide(seconds: number, id: number, makeCard: (number) -> Frame): Frame?
	track:ClearAllChildren()
	marker.Visible = true
	local cards: { [number]: Frame } = {}
	local reach = math.ceil(window.AbsoluteSize.X / STEP / 2) + 1
	local from = 3 * STEP
	-- Anywhere on the winning card. It says nothing about the cards next to it.
	local to = (WINNER - 0.5) * STEP + (random:NextNumber() - 0.5) * CARD * 0.8
	local startedAt, last = os.clock(), 0
	while playing == id do
		local time = math.min(1, (os.clock() - startedAt) / seconds)
		local spot = from + (to - from) * (1 - (1 - time) ^ 4)
		local now = math.floor(spot / STEP) + 1
		track.Position = UDim2.new(0.5, -spot, 0, 0)
		for index = math.max(1, now - reach), math.min(COUNT, now + reach) do
			if not cards[index] then
				cards[index] = makeCard(index)
			end
		end
		if now ~= last then
			local passed = cards[now - reach - 1]
			if passed then
				passed:Destroy()
			end
			last = now
			Sounds.play("click")
		end
		if time == 1 then
			break
		end
		RunService.PreRender:Wait()
	end
	if playing ~= id then
		return nil
	end
	-- Lines the winner up with the marker.
	local style = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	TweenService:Create(track, style, { Position = UDim2.new(0.5, -(WINNER - 0.5) * STEP, 0, 0) }):Play()
	Ui.pop(cards[WINNER], 1.14)
	return cards[WINNER]
end

-- The height of what is inside, and a place low enough for a phone.
local function fit(height: number)
	local isLow = (frame.Parent :: ScreenGui).AbsoluteSize.Y < 420
	frame.Size = UDim2.new(0.94, 0, 0, height + 78)
	frame.Position = UDim2.new(0.5, 0, 1, if isLow then -8 else -92)
end

-- First a strip of chests, then a strip of the rides inside the chest that was won.
-- The cards that slide past are drawn with the real odds, so the strip never pretends a rare one was close.
function CaseStrip.play(prize: Rides.Ride, owned: { string }, isFast: boolean)
	local pace = if isFast then Rides.FAST else 1
	playing += 1
	local id = playing
	local chest = Chests[prize.chest]
	fit(HEIGHT)
	frame.Visible = true
	Ui.pop(frame, 0.85)
	title.Text = "Which chest will it be?"
	title.TextColor3 = Ui.CREAM
	slide((Rides.SPIN_SECONDS - REST) / pace, id, function(index)
		local number = if index == WINNER then prize.chest else Rides.rollChest(roll)
		return addCard(index, Chest.color(number), Chests[number].name, function(card)
			Pictures.chest(card, number, 90)
		end)
	end)
	task.wait(REST)
	if playing ~= id then
		return
	end

	title.Text = `{chest.name} Chest! What's inside?`
	title.TextColor3 = Chest.color(prize.chest)
	Sounds.play("good")
	local winner = slide((Rides.OPEN_SECONDS - REST) / pace, id, function(index)
		local ride = if index == WINNER then prize else Rides.rollRide(prize.chest, roll)
		return addCard(index, Colors.rarities[ride.rarity], Rarities[ride.rarity].name, function(card)
			local isKnown = index ~= WINNER and table.find(owned, ride.name) ~= nil
			Pictures.ride(card, ride, isKnown, 90)
		end)
	end)
	if not winner then
		return
	end
	task.wait(REST)
	if playing ~= id then
		return
	end

	-- The silhouette turns into the real ride in a flash of light.
	title.Text = `{prize.name}  ({Rarities[prize.rarity].name})`
	title.TextColor3 = Colors.rarities[prize.rarity]
	local shadow = winner:FindFirstChildOfClass("ViewportFrame")
	if shadow then
		shadow:Destroy()
	end
	Pictures.ride(winner, prize, true, 90)
	marker.Visible = false
	local flash = Ui.make("Frame", winner, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 5,
	})
	Ui.corner(flash, 8)
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	winner.ZIndex = 3
	local scale = winner:FindFirstChildOfClass("UIScale") or Ui.make("UIScale", winner, {})
	TweenService:Create(scale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1.18 }):Play()
	for _, card in track:GetChildren() do
		if card ~= winner and card:IsA("Frame") then
			-- Dims the others.
			local shade = Ui.make("Frame", card, {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Ui.PANEL,
				BackgroundTransparency = 1,
				ZIndex = 4,
			})
			Ui.corner(shade, 8)
			TweenService:Create(shade, TweenInfo.new(0.4), { BackgroundTransparency = 0.35 }):Play()
		end
	end
	Sounds.play(if prize.chest >= 4 or prize.rarity >= 5 then "rare" else "good")
	task.wait(SHOW_SECONDS)
	if playing == id then
		frame.Visible = false
		track:ClearAllChildren()
	end
end

-- One card for each spin of a bundle. They turn over one by one until the wheel is done.
function CaseStrip.playMany(prizes: { Prize }, isFast: boolean)
	playing += 1
	local id = playing
	local rows = math.ceil(#prizes / PER_ROW)
	fit(rows * (SMALL + GAP) + GAP - 24)
	frame.Visible = true
	Ui.pop(frame, 0.85)
	title.Text = `{#prizes} spins!`
	title.TextColor3 = Ui.CREAM
	track:ClearAllChildren()
	track.Position = UDim2.new()
	marker.Visible = false
	local cards = {}
	for index = 1, #prizes do
		local column, row = (index - 1) % PER_ROW, (index - 1) // PER_ROW
		local card = Ui.make("Frame", track, {
			Name = `Card{index}`,
			Position = UDim2.new(column / PER_ROW, GAP / 2, 0, GAP + row * (SMALL + GAP)),
			Size = UDim2.new(1 / PER_ROW, -GAP, 0, SMALL),
			BackgroundColor3 = Ui.CARD,
			BorderSizePixel = 0,
		})
		Ui.corner(card, 8)
		Ui.make("UIStroke", card, { Color = Ui.MUTED, Thickness = 2 })
		Ui.text(card, "?", {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			Font = Ui.TITLE,
			TextSize = 34,
			TextColor3 = Ui.MUTED,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		cards[index] = card
	end
	local gap = (Rides.SPIN_SECONDS + Rides.OPEN_SECONDS) / (if isFast then Rides.FAST else 1) / (#prizes + 1)
	for index, prize in prizes do
		task.wait(gap)
		if playing ~= id then
			return
		end
		local ride, card = Rides.find(prize.name) :: Rides.Ride, cards[index]
		local color = Colors.rarities[ride.rarity]
		for _, child in card:GetChildren() do
			if child:IsA("TextLabel") then
				child:Destroy()
			elseif child:IsA("UIStroke") then
				child.Color = color
			end
		end
		Pictures.ride(card, ride, true, SMALL - 22)
		Ui.text(
			card,
			if prize.isNew then `New! {Rarities[ride.rarity].name}` else `+{Chests[ride.chest].coins} coins`,
			{
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.new(0, 0, 1, -21),
				Size = UDim2.new(1, 0, 0, 20),
				TextSize = 14,
				TextWrapped = false,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = if prize.isNew then color else Ui.MUTED,
			}
		)
		title.Text = `{prize.name}  ({Chests[ride.chest].name} Chest)`
		title.TextColor3 = Chest.color(ride.chest)
		Ui.pop(card, 1.15)
		Sounds.play(if ride.chest >= 4 then "rare" else "click")
	end
	task.wait(BUNDLE_SECONDS)
	if playing == id then
		frame.Visible = false
		track:ClearAllChildren()
	end
end

function CaseStrip.isOpen(): boolean
	return frame.Visible
end

function CaseStrip.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "CaseStrip",
		AnchorPoint = Vector2.new(0.5, 1),
		-- Leaves room for the messages below it.
		Position = UDim2.new(0.5, 0, 1, -92),
		Size = UDim2.new(0.94, 0, 0, HEIGHT + 78),
		BackgroundColor3 = Ui.PANEL,
		Visible = false,
		ZIndex = 5,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(640, math.huge) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 12, 10)
	Ui.edge(frame, 3)
	title = Ui.text(frame, "", {
		Font = Ui.TITLE,
		TextSize = 22,
		Size = UDim2.new(1, 0, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	window = Ui.make("Frame", frame, {
		Position = UDim2.fromOffset(0, 34),
		Size = UDim2.new(1, 0, 1, -34),
		BackgroundColor3 = Ui.INK,
		ClipsDescendants = true,
		BorderSizePixel = 0,
	})
	Ui.corner(window, 8)
	track = Ui.make("Frame", window, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	marker = Ui.make("Frame", window, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = Ui.AMBER,
		BorderSizePixel = 0,
		ZIndex = 2,
	})
	for _, y in { 0, 1 } do
		Ui.make("Frame", marker, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromOffset(16, 16),
			Rotation = 45,
			BackgroundColor3 = Ui.AMBER,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
	end
end

return CaseStrip
