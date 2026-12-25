local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Signs = require(ReplicatedStorage.Shared.Signs)

local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
local GIVE_DISTANCE = 20
local ITEMS = { "basket", "boots", "lens" }
local ABOUT = {
	basket = "Carry more mushrooms.",
	boots = "Walk faster.",
	lens = "Marks warning signs on what you pick.",
}
local TITLES = { basket = "Basket", potions = "Potions", notebook = "Notebook", shop = "Shop" }

export type Page = "closed" | "basket" | "potions" | "notebook" | "shop"
export type Result = { looks: Signs.Looks, poisonous: boolean }

local Panel = {}

local player = Players.LocalPlayer
local page: Page = "closed"
local frame: Frame
local title: TextLabel
local content: ScrollingFrame

local function row(order: number): Frame
	local new = Ui.make("Frame", content, {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Ui.BARK,
		BorderSizePixel = 0,
	})
	Ui.corner(new, 8)
	Ui.pad(new, 12, 10)
	Ui.list(new, 8)
	return new
end

local function strip(parent: Frame, order: number): Frame
	local new = Ui.make("Frame", parent, {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
	})
	local layout = Ui.list(new, 6, true)
	layout.Wraps = true
	return new
end

local function addSigns(parent: Frame, order: number, looks: Signs.Looks, marked: { Signs.Kind })
	local signs = strip(parent, order)
	for index, kind in Signs.KINDS do
		local isMarked = table.find(marked, kind) ~= nil
		local chip = Ui.text(signs, `{kind}: {looks[kind]}{if isMarked then "  warning" else ""}`, {
			LayoutOrder = index,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			TextWrapped = false,
			TextSize = 14,
			BackgroundTransparency = 0,
			BackgroundColor3 = if isMarked then Ui.TOXIC else Ui.MOSS,
			TextColor3 = if isMarked then Ui.MOSS else Ui.CREAM,
		})
		Ui.corner(chip, 5)
		Ui.pad(chip, 8, 4)
	end
end

local function drawBasket(state: any)
	if #state.basket == 0 then
		Ui.text(content, "Nothing here yet. Listen for an announcement, then hold E or tap a mushroom to pick it.")
	end
	for order, mushroom in state.basket do
		local card = row(order)
		Ui.text(card, `{mushroom.rarity} mushroom, good for {mushroom.stat}`, { LayoutOrder = 1, TextSize = 18 })
		addSigns(card, 2, mushroom.looks, mushroom.marked)
		local buttons = strip(card, 3)
		for index, choice in { { "Eat", "eat" }, { "Sell", "sell" }, { "Brew", "brew" }, { "Drop", "drop" } } do
			local color = if choice[2] == "drop" then Ui.MUTED else Ui.AMBER
			local button = Ui.button(buttons, choice[1], color, function()
				Act:FireServer(choice[2], mushroom.id)
			end)
			button.LayoutOrder = index
		end
	end
end

local function nearestFriend(): Player?
	local character = player.Character
	local nearest, best = nil, GIVE_DISTANCE
	for _, other in Players:GetPlayers() do
		if other ~= player and character and other.Character then
			local distance = (other.Character:GetPivot().Position - character:GetPivot().Position).Magnitude
			if distance <= best then
				nearest, best = other, distance
			end
		end
	end
	return nearest
end

local function drawPotions(state: any)
	if #state.potions == 0 then
		Ui.text(content, "No potions. Brew a poisonous mushroom at the cauldron to make one.")
	end
	local friend = nearestFriend()
	for index, potion in state.potions do
		local card = row(index)
		local time = `{potion.seconds // 60}:{string.format("%02d", potion.seconds % 60)}`
		Ui.text(card, `+{potion.strength} {potion.stat} for {time}`, { LayoutOrder = 1, TextSize = 18 })
		Ui.text(
			card,
			if potion.own
				then "You brewed this. It can't cure your poison."
				else "Brewed by someone else. Weakens poison.",
			{ LayoutOrder = 2, TextColor3 = if potion.own then Ui.MUTED else Ui.TOXIC }
		)
		local buttons = strip(card, 3)
		Ui.button(buttons, "Drink", Ui.AMBER, function()
			Act:FireServer("drink", index)
		end)
		if friend then
			Ui.button(buttons, `Give to {friend.DisplayName}`, Ui.CREAM, function()
				Act:FireServer("give", index, friend.UserId)
			end)
		end
	end
	if #state.potions > 0 and not friend then
		Ui.text(content, "Stand next to another player to give them a potion.", {
			LayoutOrder = 100,
			TextColor3 = Ui.MUTED,
		})
	end
end

local function drawNotebook(state: any, results: { Result })
	local minutes = math.ceil(state.secondsToChange / 60)
	Ui.text(
		content,
		"Two or more warning signs mean a mushroom is poisonous. One is still safe. "
			.. `Compare what you've used to work out the warnings. They change in about {minutes} min.`,
		{ TextColor3 = Ui.MUTED }
	)
	for index = #results, 1, -1 do
		local result = results[index]
		local card = row(#results - index + 1)
		Ui.text(card, if result.poisonous then "Poisonous" else "Valuable", {
			LayoutOrder = 1,
			TextSize = 18,
			TextColor3 = if result.poisonous then Ui.TOXIC else Ui.AMBER,
		})
		addSigns(card, 2, result.looks, {})
	end
end

local function drawShop(state: any)
	for order, itemId in ITEMS do
		local item, level = Equipment[itemId], state.levels[itemId]
		local nextLevel = item.levels[level + 1]
		local card = row(order)
		Ui.text(card, `{item.name}, level {level}`, { LayoutOrder = 1, TextSize = 18 })
		Ui.text(card, ABOUT[itemId], { LayoutOrder = 2, TextColor3 = Ui.MUTED })
		if nextLevel then
			local canPay = state.coins >= nextLevel.price
			local text = `Upgrade for {nextLevel.price} coins`
			local button = Ui.button(card, text, if canPay then Ui.AMBER else Ui.MUTED, function()
				Act:FireServer("buy", itemId)
			end)
			button.LayoutOrder = 3
		else
			Ui.text(card, "Fully upgraded", { LayoutOrder = 3 })
		end
	end
	if Passes.bigBasket ~= 0 and not state.hasBigBasket then
		local card = row(#ITEMS + 1)
		Ui.text(card, "Big Basket pass", { LayoutOrder = 1, TextSize = 18 })
		Ui.text(
			card,
			`{Passes.bigBasketSlots} more basket slots, for good.`,
			{ LayoutOrder = 2, TextColor3 = Ui.MUTED }
		)
		local button = Ui.button(card, "See price in Robux", Ui.AMBER, function()
			MarketplaceService:PromptGamePassPurchase(player, Passes.bigBasket)
		end)
		button.LayoutOrder = 3
	end
end

function Panel.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.9, 0.72),
		BackgroundColor3 = Ui.MOSS,
		Visible = false,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(460, 480) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 14, 12)
	title = Ui.text(frame, "", { Font = Ui.TITLE, TextSize = 24, Size = UDim2.new(1, -90, 0, 36) })
	local close = Ui.button(frame, "Close", Ui.CREAM, function()
		Panel.show("closed")
	end)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(1, 0)
	content = Ui.make("ScrollingFrame", frame, {
		Name = "Content",
		Position = UDim2.fromOffset(0, 46),
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Ui.MUTED,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	})
	Ui.list(content, 8)
	Ui.make("UIPadding", content, { PaddingRight = UDim.new(0, 10) })
end

local latest: any
local latestResults: { Result } = {}

function Panel.draw(state: any, results: { Result })
	latest, latestResults = state, results
	frame.Visible = page ~= "closed" and state ~= nil
	if not frame.Visible then
		return
	end
	for _, child in content:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	title.Text = TITLES[page]
	if page == "basket" then
		drawBasket(state)
	elseif page == "potions" then
		drawPotions(state)
	elseif page == "notebook" then
		drawNotebook(state, results)
	else
		drawShop(state)
	end
end

function Panel.show(newPage: Page)
	page = newPage
	content.CanvasPosition = Vector2.zero
	Panel.draw(latest, latestResults)
end

function Panel.toggle(newPage: Page)
	Panel.show(if page == newPage then "closed" else newPage)
end

return Panel
