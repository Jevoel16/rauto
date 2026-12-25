local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Signs = require(ReplicatedStorage.Shared.Signs)
local Trade = require(ReplicatedStorage.Shared.Trade)

local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
local PER_SHEET = 12
local ITEMS = { "basket", "boots", "lens" }
local ABOUT = {
	basket = "Carry more mushrooms.",
	boots = "Walk faster.",
	lens = "Marks warning signs on what you pick.",
}
local TITLES = { basket = "Basket", potions = "Potions", notebook = "Notebook", signs = "Warning signs", shop = "Shop" }

export type Page = "closed" | "basket" | "potions" | "stall" | "notebook" | "signs" | "shop"
export type Result = { looks: Signs.Looks, poisonous: boolean }

local Panel = {}

local player = Players.LocalPlayer
local page: Page = "closed"
local frame: Frame
local title: TextLabel
local content: ScrollingFrame
local latest: any
local latestResults: { Result } = {}
local stall: any = { sellerId = 0, sellerName = "", potions = {} }
local sheet = 1
local drawn = ""

local function effects(number: number, entry: any): string
	local kind = Kinds[number]
	local eat = if entry and entry.eaten then `+{Rarities[kind.rarity].points} {kind.eatStat}` else "?"
	local brew = if entry and entry.brewed then `+{Rarities[kind.rarity].potion} {kind.brewStat}` else "?"
	return `Eat: {eat}   Brew: {brew}`
end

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
		local kind, entry = Kinds[mushroom.kind], state.notebook[tostring(mushroom.kind)]
		local card = row(order)
		Ui.text(card, kind.name, { LayoutOrder = 1, TextSize = 18 })
		Ui.text(card, `{Rarities[kind.rarity].name}. {effects(mushroom.kind, entry)}`, {
			LayoutOrder = 2,
			TextColor3 = Ui.MUTED,
		})
		addSigns(card, 3, mushroom.looks, mushroom.marked)
		local buttons = strip(card, 4)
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
	local nearest, best = nil, Trade.DISTANCE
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

local function addPotion(order: number, potion: any): Frame
	local card = row(order)
	local time = `{potion.seconds // 60}:{string.format("%02d", potion.seconds % 60)}`
	Ui.text(card, `+{potion.strength} {potion.stat} for {time}`, { LayoutOrder = 1, TextSize = 18 })
	Ui.text(
		card,
		if potion.own then "You brewed this. It can't cure your poison." else "Brewed by someone else. Weakens poison.",
		{ LayoutOrder = 2, TextColor3 = if potion.own then Ui.MUTED else Ui.TOXIC }
	)
	return card
end

local function addPricing(card: Frame, potion: any)
	local line = strip(card, 4)
	if potion.price > 0 then
		Ui.button(line, `Stop selling for {potion.price}`, Ui.MUTED, function()
			Act:FireServer("price", potion.id, 0)
		end)
		return
	end
	local box = Ui.make("TextBox", line, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(110, 36),
		BackgroundColor3 = Ui.MOSS,
		TextColor3 = Ui.CREAM,
		PlaceholderColor3 = Ui.MUTED,
		PlaceholderText = "Coins",
		Text = "",
		Font = Ui.BODY,
		TextSize = 16,
		ClearTextOnFocus = false,
	})
	Ui.corner(box, 6)
	local sell = Ui.button(line, "Offer for sale", Ui.CREAM, function()
		Act:FireServer("price", potion.id, tonumber(box.Text) or -1)
	end)
	sell.LayoutOrder = 2
end

local function drawPotions(state: any, friend: Player?)
	Ui.text(
		content,
		if #state.potions == 0
			then "No potions. Brew a poisonous mushroom at the cauldron to make one."
			else "Set a price and other players can press E on you to buy.",
		{ TextColor3 = Ui.MUTED }
	)
	for index, potion in state.potions do
		local card = addPotion(index, potion)
		local buttons = strip(card, 3)
		Ui.button(buttons, "Drink", Ui.AMBER, function()
			Act:FireServer("drink", potion.id)
		end)
		if friend then
			Ui.button(buttons, `Give to {friend.DisplayName}`, Ui.CREAM, function()
				Act:FireServer("give", potion.id, friend.UserId)
			end)
		end
		addPricing(card, potion)
	end
end

local function drawStall(state: any)
	if #stall.potions == 0 then
		Ui.text(content, "Nothing left for sale.")
	end
	for index, potion in stall.potions do
		local card = addPotion(index, potion)
		local color = if state.coins >= potion.price then Ui.AMBER else Ui.MUTED
		local button = Ui.button(card, `Buy for {potion.price} coins`, color, function()
			Act:FireServer("buyPotion", stall.sellerId, { id = potion.id, price = potion.price })
		end)
		button.LayoutOrder = 3
	end
end

local function drawSigns(state: any, results: { Result })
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

local function addPortrait(parent: Frame, number: number)
	local view = Ui.make("ViewportFrame", parent, {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 92),
		BackgroundColor3 = Ui.MOSS,
		Ambient = Color3.fromRGB(170, 170, 170),
		LightColor = Color3.fromRGB(255, 246, 226),
		LightDirection = Vector3.new(-1, -1.5, -1),
	})
	Ui.corner(view, 6)
	local model = MushroomModel.build(number, MushroomModel.PORTRAIT_LOOKS, Vector3.zero)
	model:ScaleTo(1)
	model.Parent = view
	local camera = Ui.make("Camera", view, {
		FieldOfView = 30,
		CFrame = CFrame.lookAt(Vector3.new(3.4, 4, 7.6), Vector3.new(0.15, 1.75, 0)),
	})
	view.CurrentCamera = camera
end

local function drawNotebook(state: any)
	local found = {}
	for key in state.notebook do
		table.insert(found, tonumber(key) :: number)
	end
	table.sort(found, function(a, b)
		if Kinds[a].rarity ~= Kinds[b].rarity then
			return Kinds[a].rarity > Kinds[b].rarity
		end
		return a < b
	end)
	local sheets = math.max(1, math.ceil(#found / PER_SHEET))
	sheet = math.clamp(sheet, 1, sheets)
	Ui.text(
		content,
		`Found {#found} of {#Kinds}. Eat a good one to learn what eating does. Brew a poisonous one to learn its potion.`,
		{ TextColor3 = Ui.MUTED }
	)
	local grid = Ui.make("Frame", content, {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
	})
	Ui.make("UIGridLayout", grid, {
		CellSize = UDim2.new(0.5, -4, 0, 176),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for place = (sheet - 1) * PER_SHEET + 1, math.min(sheet * PER_SHEET, #found) do
		local number = found[place]
		local kind = Kinds[number]
		local card = Ui.make("Frame", grid, { LayoutOrder = place, BackgroundColor3 = Ui.BARK })
		Ui.corner(card, 8)
		Ui.pad(card, 8, 8)
		Ui.list(card, 3)
		addPortrait(card, number)
		Ui.text(card, kind.name, { LayoutOrder = 2, TextSize = 17 })
		Ui.text(card, Rarities[kind.rarity].name, {
			LayoutOrder = 3,
			TextSize = 14,
			TextColor3 = Colors.rarities[kind.rarity],
		})
		Ui.text(card, effects(number, state.notebook[tostring(number)]), { LayoutOrder = 4, TextSize = 14 })
	end
	if sheets > 1 then
		local turner = strip(content :: any, 2)
		for order, step in { -1, 1 } do
			local button = Ui.button(turner, if step == 1 then "Next" else "Back", Ui.CREAM, function()
				sheet += step
				content.CanvasPosition = Vector2.zero
				Panel.draw(latest, latestResults)
			end)
			button.LayoutOrder = order
		end
		Ui.text(turner, `Page {sheet} of {sheets}`, { LayoutOrder = 3, Size = UDim2.fromOffset(110, 36) })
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
		Size = UDim2.fromScale(0.9, 0.8),
		BackgroundColor3 = Ui.MOSS,
		Active = true,
		ZIndex = 4,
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

-- Everything a page shows. Redrawing only when it changes keeps scrolling and typing smooth.
local function contents(state: any, friend: Player?): any
	if page == "basket" then
		return { state.basket, state.notebook }
	elseif page == "potions" then
		return { state.potions, if friend then friend.UserId else 0 }
	elseif page == "stall" then
		return { stall, state.coins }
	elseif page == "notebook" then
		return { state.notebook, sheet }
	elseif page == "signs" then
		return { latestResults, math.ceil(state.secondsToChange / 60) }
	end
	return { state.levels, state.coins, state.hasBigBasket }
end

function Panel.draw(state: any, results: { Result })
	latest, latestResults = state, results
	frame.Visible = page ~= "closed" and state ~= nil
	if not frame.Visible then
		drawn = ""
		return
	end
	local friend = nearestFriend()
	local now = page .. HttpService:JSONEncode(contents(state, friend))
	if now == drawn then
		return
	end
	drawn = now
	for _, child in content:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	title.Text = if page == "stall" then `{stall.sellerName}'s potions` else TITLES[page]
	if page == "basket" then
		drawBasket(state)
	elseif page == "potions" then
		drawPotions(state, friend)
	elseif page == "stall" then
		drawStall(state)
	elseif page == "notebook" then
		drawNotebook(state)
	elseif page == "signs" then
		drawSigns(state, results)
	else
		drawShop(state)
	end
end

function Panel.show(newPage: Page)
	page = newPage
	content.CanvasPosition = Vector2.zero
	Panel.draw(latest, latestResults)
end

function Panel.isOpen(): boolean
	return page ~= "closed"
end

function Panel.toggle(newPage: Page)
	Panel.show(if page == newPage then "closed" else newPage)
end

function Panel.openStall(newStall: any)
	stall = newStall
	Panel.show("stall")
end

-- Notices players walking up or away while a page is open.
function Panel.refresh()
	if page == "stall" then
		local seller = Players:GetPlayerByUserId(stall.sellerId)
		local mine, theirs = player.Character, seller and seller.Character
		if
			not mine
			or not theirs
			or (mine:GetPivot().Position - theirs:GetPivot().Position).Magnitude > Trade.DISTANCE
		then
			Panel.show("closed")
		end
	elseif page == "potions" then
		Panel.draw(latest, latestResults)
	end
end

return Panel
