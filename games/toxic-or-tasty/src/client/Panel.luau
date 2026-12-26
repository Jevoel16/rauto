local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Chests = require(ReplicatedStorage.Shared.Chests)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Finder = require(ReplicatedStorage.Shared.Finder)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Products = require(ReplicatedStorage.Shared.Products)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Roles = require(ReplicatedStorage.Shared.Roles)
local Signs = require(ReplicatedStorage.Shared.Signs)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Trade = require(ReplicatedStorage.Shared.Trade)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)

local AwardsPage = require(script.Parent.AwardsPage)
local Chest = require(script.Parent.Chest)
local FindBar = require(script.Parent.FindBar)
local Pictures = require(script.Parent.Pictures)
local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
local PER_SHEET = 12
local RIDE_COUNT = 0
for _, chest in Chests do
	RIDE_COUNT += #chest.rides
end
local SHELVES = {
	{ name = "For the forest", items = { "basket", "gloves", "boots", "lens" } },
	{ name = "For gardens", items = { "can", "musicBox" } },
}
-- What a level gives. The music box has nothing to upgrade.
local EFFECTS: { [string]: string } = {
	basket = "%d slots",
	gloves = "+%d%% yellow zone",
	boots = "+%d speed",
	lens = "%d signs marked",
	can = "%d%% less to wait",
}
local USES = { { "Eat", "eat" }, { "Plant", "plant" }, { "Sell", "sell" }, { "Brew", "brew" }, { "Drop", "drop" } }
-- Where a player spends or earns, so the coins show at the top.
local COIN_PAGES = { basket = true, shop = true, stall = true, potions = true }
local ABOUT = {
	basket = "Carry more mushrooms.",
	boots = "Walk faster.",
	lens = "Marks warning signs on what you pick.",
	gloves = "Make careful pulls easier.",
	can = "Water sprouts so they wake up sooner. Helping in other gardens pays coins.",
	musicBox = "Stands in your garden. Anyone can press it, and every Capling dances.",
}
local TITLES = {
	basket = "Basket",
	potions = "Potions",
	notebook = "Notebook",
	signs = "Warning signs",
	shop = "Shop",
	rides = "Rides",
	wheel = "Ride Wheel",
	choose = "Choose your role",
	stats = "Your stats",
	awards = "Achievements",
}
local TOP = 46
local RARITY_FILTERS = { Finder.ALL }
for _, rarity in Rarities do
	table.insert(RARITY_FILTERS, rarity.name)
end
-- The pages with a search box, and what each can be filtered by.
local FILTERS: { [string]: { string } } = {
	basket = RARITY_FILTERS,
	notebook = RARITY_FILTERS,
	potions = { Finder.ALL, "Speed", "Jump", "Nose", "Yours", "Others'" },
	rides = { Finder.ALL, "Brooms", "Boars" },
	awards = { Finder.ALL, "To do", "Done" },
}

export type Page =
	"closed"
	| "basket"
	| "potions"
	| "stall"
	| "notebook"
	| "signs"
	| "shop"
	| "rides"
	| "wheel"
	| "choose"
	| "stats"
	| "awards"
export type Result = { looks: Signs.Looks, poisonous: boolean }

local Panel = {}

local player = Players.LocalPlayer
local page: Page = "closed"
local frame: Frame
local limit: UISizeConstraint
local isSmall = false
local title: TextLabel
local content: ScrollingFrame
local closeButton: TextButton
local purse: TextLabel
local latest: any
local latestResults: { Result } = {}
local stall: any = { sellerId = 0, sellerName = "", potions = {} }
local sheet = 1
local drawn = ""
-- The chest whose rides are shown on the wheel page. 0 is none.
local openChest = 0
-- The potion waiting for a second press, because it would end the running one.
local replacing: string? = nil

local function effects(number: number, entry: any): string
	local kind = Kinds[number]
	local eat = if entry and entry.eaten then `+{Rarities[kind.rarity].points} {kind.eatStat}` else "?"
	local brew = if entry and entry.brewed then `+{Rarities[kind.rarity].potion} {kind.brewStat}` else "?"
	return `Eat: {eat}   Brew: {brew}`
end

-- Only what the player knows can be searched, so a search never gives an effect away.
local function kindEntry(number: number, entry: any): Finder.Entry
	local rarity = Rarities[Kinds[number].rarity].name
	return { words = { Kinds[number].name, rarity, effects(number, entry) }, tags = { rarity } }
end

local function row(order: number, parent: Instance?): Frame
	local new = Ui.make("Frame", parent or content, {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Ui.BARK,
		BorderSizePixel = 0,
	})
	Ui.corner(new, 8)
	Ui.pad(new, 12, 10)
	Ui.skin(new, "moss", 1.5)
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

-- A picture on the left, and a column for the words and buttons next to it.
local function pictureLine(card: Frame, width: number, height: number): (Frame, Frame)
	local line = Ui.make("Frame", card, {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	local holder = Ui.make("Frame", line, { Size = UDim2.fromOffset(width, height), BackgroundTransparency = 1 })
	local column = Ui.make("Frame", line, {
		Position = UDim2.fromOffset(width + 12, 0),
		Size = UDim2.new(1, -width - 12, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	Ui.list(column, 5)
	return holder, column
end

local function sayNothingFound()
	Ui.text(content, "Nothing here matches that search.", { LayoutOrder = 1, TextColor3 = Ui.MUTED })
end

local clues: { [string]: boolean } = {}

-- A sign is marked by a lens or by a clue from a careful pull.
local function addSigns(parent: Frame, order: number, looks: Signs.Looks, marked: { Signs.Kind }, useClues: boolean)
	local signs = strip(parent, order)
	for index, kind in Signs.KINDS do
		local known = if useClues then clues[`{kind} {looks[kind]}`] else nil
		local note, color, ink = "", Ui.MOSS, Ui.CREAM
		if known or table.find(marked, kind) then
			note, color, ink = "  warning", Ui.TOXIC, Ui.MOSS
		elseif known == false then
			note, color, ink = "  safe", Ui.CREAM, Ui.MOSS
		end
		local chip = Ui.text(signs, `{kind}: {looks[kind]}{note}`, {
			LayoutOrder = index,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			TextWrapped = false,
			TextSize = 14,
			BackgroundTransparency = 0,
			BackgroundColor3 = color,
			TextColor3 = ink,
		})
		Ui.corner(chip, 5)
		Ui.pad(chip, 8, 4)
	end
end

local function drawBasket(state: any)
	if state.tutorial ~= "done" and #state.basket > 0 then
		Ui.text(
			content,
			"Two or more warning signs mean it's poisonous. Eat, plant or sell good ones, and brew poisonous ones. "
				.. "No clues yet? Take a guess.",
			{ TextColor3 = Ui.AMBER }
		)
	end
	local isRisky = state.health.status == "poisoned" and state.tutorial == "done"
	if isRisky then
		Ui.text(
			content,
			"You're still poisoned. Another poisonous mushroom will kill you and take a tenth of your stats for good. "
				.. "A potion from another player can cure you.",
			{ TextColor3 = Ui.RED }
		)
	end
	if #state.basket == 0 then
		Ui.text(content, "Nothing here yet. Listen for an announcement, then hold E or tap a mushroom to pick it.")
	end
	local isHome = Stations.isInGarden(player)
	local canBrew, canSell = Stations.isNear(player, "Cauldron"), Stations.isNear(player, "Merchant")
	-- Smaller on a phone, so the signs and the buttons fit without scrolling.
	local picture = if isSmall then 48 else 84
	local shown = 0
	for order, mushroom in state.basket do
		local kind, entry = Kinds[mushroom.kind], state.notebook[tostring(mushroom.kind)]
		if not Finder.keeps(FindBar.find(), kindEntry(mushroom.kind, entry)) then
			continue
		end
		shown += 1
		local card = row(order)
		local head = Ui.make("Frame", card, {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, picture),
			BackgroundTransparency = 1,
		})
		Pictures.mushroom(head, mushroom.kind, mushroom.looks, picture).Size = UDim2.fromOffset(96, picture)
		local words = Ui.make("Frame", head, {
			Position = UDim2.fromOffset(108, 0),
			Size = UDim2.new(1, -108, 1, 0),
			BackgroundTransparency = 1,
		})
		Ui.list(words, 4).VerticalAlignment = Enum.VerticalAlignment.Center
		Ui.text(words, kind.name, { LayoutOrder = 1, TextSize = 18 })
		Ui.text(words, `{Rarities[kind.rarity].name}. {effects(mushroom.kind, entry)}`, {
			LayoutOrder = 2,
			TextColor3 = Ui.MUTED,
		})
		addSigns(card, 3, mushroom.looks, mushroom.marked, mushroom.isToday)
		local buttons = strip(card, 4)
		for index, choice in USES do
			if choice[2] == "plant" and not state.hasGarden then
				continue
			end
			local color = if choice[2] == "drop" then Ui.MUTED else Ui.AMBER
			if choice[2] == "eat" and isRisky then
				color = Ui.RED
			end
			local label = choice[1]
			if choice[2] == "brew" and not canBrew then
				label, color = "Brew at the cauldron", Ui.MUTED
			elseif choice[2] == "sell" and not canSell then
				label, color = "Sell at the merchant", Ui.MUTED
			elseif choice[2] == "plant" and not isHome then
				label, color = "Plant in your garden", Ui.MUTED
			elseif choice[2] == "plant" and not state.hasFreeBed then
				label, color = "No free bed", Ui.MUTED
			end
			local button = Ui.button(buttons, label, color, function()
				Act:FireServer(choice[2], mushroom.id)
				if choice[2] == "eat" or (choice[2] == "plant" and isHome) then
					-- The page would cover what happens.
					Panel.show("closed")
				end
			end)
			button.LayoutOrder = index
		end
	end
	if shown == 0 and #state.basket > 0 then
		sayNothingFound()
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

local function recipeOf(potion: any): string?
	local kind = potion.kind and Kinds[potion.kind]
	return if kind then `Poisonous {kind.name} ({Rarities[kind.rarity].name})` else nil
end

local function potionEntry(potion: any): Finder.Entry
	local stat = string.upper(string.sub(potion.stat, 1, 1)) .. string.sub(potion.stat, 2)
	local maker = if potion.own then "Yours" else "Others'"
	local origin = if potion.fromMarket then "market" else maker
	return { words = { stat, origin, recipeOf(potion) or "" }, tags = { stat, maker } }
end

local function addPotion(order: number, potion: any): Frame
	local card = row(order)
	local holder, column = pictureLine(card, 84, 96)
	Pictures.item(holder, `{potion.stat}Potion`, 96)
	local time = `{potion.seconds // 60}:{string.format("%02d", potion.seconds % 60)}`
	Ui.text(column, `+{potion.strength} {potion.stat} for {time}`, { LayoutOrder = 1, TextSize = 18 })
	local note, color = "Brewed by someone else. Weakens poison.", Ui.TOXIC
	if potion.fromMarket then
		note, color = "From the market. It can't cure poison or be passed on.", Ui.MUTED
	elseif potion.own then
		note, color = "You brewed this. It can't cure your poison.", Ui.MUTED
	end
	Ui.text(column, note, { LayoutOrder = 2, TextColor3 = color })
	local recipe = recipeOf(potion)
	if recipe then
		local line = Ui.make("Frame", column, {
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundTransparency = 1,
		})
		Pictures.mushroom(line, potion.kind, MushroomModel.PORTRAIT_LOOKS, 44).Size = UDim2.fromOffset(52, 44)
		Ui.text(line, `Recipe: {recipe}`, {
			AutomaticSize = Enum.AutomaticSize.None,
			Position = UDim2.fromOffset(60, 0),
			Size = UDim2.new(1, -60, 1, 0),
			TextSize = 15,
		})
	elseif potion.own then
		Ui.text(column, "Brewed before recipes were written down.", {
			LayoutOrder = 3,
			TextSize = 14,
			TextColor3 = Ui.MUTED,
		})
	end
	return card
end

local function addPricing(card: Frame, potion: any)
	local line = strip(card, 5)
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
	local shown = 0
	for index, potion in state.potions do
		if not Finder.keeps(FindBar.find(), potionEntry(potion)) then
			continue
		end
		shown += 1
		local card = addPotion(index, potion)
		local isAsking = state.boost ~= nil and replacing == potion.id
		if isAsking then
			Ui.text(card, `This ends your +{state.boost.strength} {state.boost.stat} potion early.`, {
				LayoutOrder = 3,
				TextColor3 = Ui.RED,
			})
		end
		local buttons = strip(card, 4)
		Ui.button(buttons, if isAsking then "Drink anyway" else "Drink", Ui.AMBER, function()
			if latest.boost and replacing ~= potion.id then
				replacing = potion.id
				Panel.draw(latest, latestResults)
			else
				replacing = nil
				Act:FireServer("drink", potion.id)
			end
		end)
		if friend and not potion.fromMarket then
			Ui.button(buttons, `Give to {friend.DisplayName}`, Ui.CREAM, function()
				Act:FireServer("give", potion.id, friend.UserId)
			end)
		end
		if not potion.fromMarket then
			addPricing(card, potion)
		end
	end
	if shown == 0 and #state.potions > 0 then
		sayNothingFound()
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
	local known = {}
	for sign, isWarning in clues do
		table.insert(known, `{string.gsub(sign, " ", ": ")}, {if isWarning then "warning" else "safe"}`)
	end
	table.sort(known)
	local facts = row(0)
	Ui.text(facts, "Clues from careful pulls", { LayoutOrder = 1, TextSize = 18 })
	Ui.text(facts, if #known > 0 then table.concat(known, "\n") else "None yet. Stop the marker in the yellow zone.", {
		LayoutOrder = 2,
	})
	for index = #results, 1, -1 do
		local result = results[index]
		local card = row(#results - index + 1)
		Ui.text(card, if result.poisonous then "Poisonous" else "Valuable", {
			LayoutOrder = 1,
			TextSize = 18,
			TextColor3 = if result.poisonous then Ui.TOXIC else Ui.AMBER,
		})
		addSigns(card, 2, result.looks, {}, true)
	end
end

local function drawNotebook(state: any)
	local found, total = {}, 0
	for key, entry in state.notebook do
		local number = tonumber(key) :: number
		total += 1
		if Finder.keeps(FindBar.find(), kindEntry(number, entry)) then
			table.insert(found, number)
		end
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
		`Found {total} of {#Kinds}. Eat a good one to learn what eating does. Brew a poisonous one to learn its potion.`,
		{ TextColor3 = Ui.MUTED }
	)
	if #found == 0 and total > 0 then
		sayNothingFound()
	end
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
		Ui.skin(card, "moss", 1.5)
		Ui.list(card, 3)
		Pictures.mushroom(card, number, MushroomModel.PORTRAIT_LOOKS, 92)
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

local prices: { [string]: string } = {}

-- Asks Roblox for the real price once, so the button never shows an old one.
local function priceOf(name: string): string
	if not prices[name] then
		prices[name] = "Buy with Robux"
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(Products[name].id, Enum.InfoType.Product)
			end)
			if ok and info.PriceInRobux then
				prices[name] = `Buy for {info.PriceInRobux} Robux`
				drawn = ""
				Panel.draw(latest, latestResults)
			end
		end)
	end
	return prices[name]
end

-- A product without an ID only shows in Studio, where it can be tried for free.
local function addPurchase(card: Frame, order: number, name: string)
	local isTest = Products[name].id == 0
	local text = if isTest then "Try for free (Studio only)" else priceOf(name)
	local button = Ui.button(card, text, Ui.AMBER, function()
		if isTest then
			Act:FireServer("testPurchase", name)
		else
			MarketplaceService:PromptProductPurchase(player, Products[name].id)
		end
	end)
	button.LayoutOrder = order
end

local function isSold(name: string): boolean
	return Products[name].id ~= 0 or RunService:IsStudio()
end

-- Paid spins only count for players who may use them.
local function countSpins(state: any): number
	return state.rolls.free + (if state.mayBuyRolls then state.rolls.paid else 0)
end

local function addRide(card: Frame, ride: Rides.Ride, isRiding: boolean)
	local holder, column = pictureLine(card, 122, 100)
	Pictures.ride(holder, ride, true, 100)
	Ui.text(column, ride.name, { LayoutOrder = 1, TextSize = 18 })
	Ui.text(column, `{Rarities[ride.rarity].name}, {Chests[ride.chest].name} Chest`, {
		LayoutOrder = 2,
		TextSize = 14,
		TextColor3 = Colors.rarities[ride.rarity],
	})
	Ui.text(column, Rides.describe(ride), { LayoutOrder = 3, TextSize = 14, TextColor3 = Ui.MUTED })
	local button = Ui.button(column, if isRiding then "Get off" else "Ride", Ui.AMBER, function()
		Act:FireServer("ride", ride.name)
		Panel.show("closed")
	end)
	button.LayoutOrder = 4
end

local function drawRides(state: any)
	local shown = 0
	for order, name in state.rides do
		local ride = Rides.find(name) :: Rides.Ride
		local words = { name, ride.kind, Rarities[ride.rarity].name, Chests[ride.chest].name }
		local tag = if ride.kind == "broom" then "Brooms" else "Boars"
		if Finder.keeps(FindBar.find(), { words = words, tags = { tag } }) then
			shown += 1
			addRide(row(order + 1), ride, state.ride == name)
		end
	end
	if Finder.isOn(FindBar.find()) then
		if shown == 0 then
			sayNothingFound()
		end
		return
	end

	local wheel = row(1)
	Ui.text(
		wheel,
		`Rides won: {#state.rides} of {RIDE_COUNT}   Spins: {countSpins(state)}`,
		{ LayoutOrder = 1, TextSize = 18 }
	)
	Ui.text(
		wheel,
		"Spin the wheel in the middle of camp for chests with rides inside. Winning the daily quiz gives you a free spin.",
		{ LayoutOrder = 2, TextColor3 = Ui.MUTED }
	)
end

-- A ride that isn't won yet only shows its shape, its rarity and its chance.
local function addRideCard(parent: Frame, order: number, chest: number, look: Chests.Look, isWon: boolean)
	local card = Ui.make("Frame", parent, {
		LayoutOrder = order,
		Size = UDim2.fromOffset(118, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	Ui.list(card, 2)
	Pictures.ride(card, Rides.find(look.name) :: Rides.Ride, isWon, 84)
	Ui.text(card, Rarities[look.rarity].name, {
		LayoutOrder = 2,
		TextSize = 14,
		TextColor3 = Colors.rarities[look.rarity],
	})
	Ui.text(card, Rides.rideChance(chest, look), { LayoutOrder = 3, TextSize = 14 })
	if isWon then
		Ui.text(card, look.name, { LayoutOrder = 4, TextSize = 14, TextColor3 = Ui.MUTED })
	end
end

local function look(chest: number)
	openChest = chest
	content.CanvasPosition = Vector2.zero
	Panel.draw(latest, latestResults)
end

-- A chest to tap, with its chance under it.
local function addChestTile(parent: Frame, index: number, won: number)
	local chest = Chests[index]
	local tile = Ui.make("TextButton", parent, {
		Name = chest.name,
		LayoutOrder = index,
		Size = UDim2.fromOffset(94, 122),
		BackgroundColor3 = Ui.WOOD,
		AutoButtonColor = true,
		Text = "",
	})
	Ui.corner(tile, 8)
	Ui.make("UIStroke", tile, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Chest.color(index),
		Thickness = 2,
	})
	Pictures.chest(tile, index, 62)
	for line, text in { chest.name, Rides.chestChance(index), `{won} of {#chest.rides}` } do
		Ui.text(tile, text, {
			Position = UDim2.fromOffset(0, 46 + line * 18),
			Size = UDim2.new(1, 0, 0, 18),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = if line == 1 then Chest.color(index) elseif line == 2 then Ui.CREAM else Ui.MUTED,
		})
	end
	tile.Activated:Connect(function()
		Ui.onClick()
		look(index)
	end)
end

local function drawChest(state: any)
	local chest = Chests[openChest]
	local card = row(1)
	local back = Ui.button(card, "Back to the chests", Ui.CREAM, function()
		look(0)
	end)
	back.LayoutOrder = 1
	Ui.text(card, `{chest.name} Chest   {Rides.chestChance(openChest)}`, {
		LayoutOrder = 2,
		TextSize = 20,
		TextColor3 = Chest.color(openChest),
	})
	Ui.text(
		card,
		`One ride comes out. The chance under each is for one spin. A repeat gives {chest.coins} coins instead.`,
		{ LayoutOrder = 3, TextColor3 = Ui.MUTED }
	)
	local grid = strip(card, 4)
	for order, ride in chest.rides do
		addRideCard(grid, order, openChest, ride, table.find(state.rides, ride.name) ~= nil)
	end
end

local function drawWheel(state: any)
	if openChest > 0 then
		drawChest(state)
		return
	end
	local total = countSpins(state)
	local spins = row(1)
	local spin = Ui.button(spins, `Spin  ({total} left)`, if total > 0 then Ui.AMBER else Ui.MUTED, function()
		Act:FireServer("roll")
	end)
	spin.LayoutOrder = 1

	-- Above the buy button: Roblox requires the odds to be seen before paying.
	local chests = row(2)
	Ui.text(chests, "Tap a chest to see its rides and odds", { LayoutOrder = 1 })
	local grid = strip(chests, 2)
	for index, chest in Chests do
		local won = 0
		for _, ride in chest.rides do
			if table.find(state.rides, ride.name) then
				won += 1
			end
		end
		addChestTile(grid, index, won)
	end
	Ui.text(
		chests,
		`You get a free spin for every {Profile.FREE_ROLL_EVERY} potions brewed or good mushrooms eaten.`,
		{ LayoutOrder = 3, TextColor3 = Ui.MUTED }
	)
	if state.mayBuyRolls and isSold("rideRoll") then
		addPurchase(row(3), 1, "rideRoll")
	end
end

local STAT_ABOUT = { speed = "Walking speed", jump = "Jumping height", nose = "How far you smell mushrooms" }

local function clockText(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

local function switchWait(state: any): number
	return math.max(0, math.ceil(state.switchAt - Workspace:GetServerTimeNow()))
end

local function drawStats(state: any)
	local numbers = row(1)
	Ui.text(numbers, `{state.coins} coins`, { LayoutOrder = 1, Font = Ui.TITLE, TextSize = 22, TextColor3 = Ui.AMBER })
	for order, stat in { "speed", "jump", "nose" } do
		local name = string.upper(string.sub(stat, 1, 1)) .. string.sub(stat, 2)
		Ui.text(numbers, `{name}: {state.stats[stat]}`, { LayoutOrder = order * 2, TextSize = 18 })
		Ui.text(numbers, STAT_ABOUT[stat], { LayoutOrder = order * 2 + 1, TextSize = 14, TextColor3 = Ui.MUTED })
	end

	local role = row(2)
	local name = if state.role == "witch" then "Witch" else "Forager"
	local other = if state.role == "witch" then "Forager" else "Witch"
	Ui.text(role, `{name}, level {state.roleLevel}`, { LayoutOrder = 1, TextSize = 18 })
	if not state.canSwitch then
		Ui.text(role, `Reach level {Roles.SWITCH_LEVEL} to unlock the {other} too.`, {
			LayoutOrder = 2,
			TextColor3 = Ui.MUTED,
		})
		return
	end
	local wait = switchWait(state)
	local label = if wait > 0 then `Switch in {clockText(wait)}` else `Switch to {other}`
	local button = Ui.button(role, label, if wait > 0 then Ui.MUTED else Ui.CREAM, function()
		Act:FireServer("switchRole")
	end)
	button.LayoutOrder = 2
end

local CHOICES = {
	{
		id = "witch",
		name = "Witch",
		about = "Levels up by brewing poisonous mushrooms. Your potions last longer with each level.",
	},
	{
		id = "forager",
		name = "Forager",
		about = "Levels up by eating good mushrooms. Each level lets you smell farther.",
	},
}

local function drawChoices()
	-- Side by side, so a phone shows both without scrolling.
	local pair = Ui.make("Frame", content, {
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
	})
	Ui.list(pair, 8, true)
	for order, choice in CHOICES do
		local card = row(order, pair)
		card.Size = UDim2.new(0.5, -4, 0, 0)
		Ui.text(card, choice.name, { LayoutOrder = 1, TextSize = 20, Font = Ui.TITLE })
		Ui.text(card, choice.about, { LayoutOrder = 2 })
		local button = Ui.button(card, `Be a {choice.name}`, Ui.AMBER, function()
			Act:FireServer("chooseRole", choice.id)
		end)
		button.LayoutOrder = 3
	end
	Ui.text(
		content,
		`Both roles can eat, plant, sell and brew. Reach level {Roles.SWITCH_LEVEL} to unlock the other role. `
			.. "Each role keeps its own level and stats while you play the other.",
		{ LayoutOrder = 3, TextColor3 = Ui.MUTED }
	)
end

local function drawShop(state: any)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end
	for _, group in SHELVES do
		Ui.text(content, group.name, { LayoutOrder = nextOrder(), Font = Ui.TITLE, TextSize = 19 })
		for _, itemId in group.items do
			local item, level = Equipment[itemId], state.levels[itemId]
			local nextLevel = item.levels[level + 1]
			local holder, column = pictureLine(row(nextOrder()), 104, 104)
			Pictures.item(holder, itemId, 104)
			Ui.text(column, item.name, { LayoutOrder = 1, TextSize = 18 })
			Ui.text(column, ABOUT[itemId], { LayoutOrder = 2, TextColor3 = Ui.MUTED })
			local effect = EFFECTS[itemId]
			local now = if level == 0 then item.start else item.levels[level].value
			if effect and nextLevel then
				Ui.text(column, `Now {string.format(effect, now)}, next {string.format(effect, nextLevel.value)}`, {
					LayoutOrder = 3,
				})
			elseif effect then
				Ui.text(column, `Now {string.format(effect, now)}, the best there is`, { LayoutOrder = 3 })
			elseif not nextLevel then
				Ui.text(column, "You have it", { LayoutOrder = 3 })
			end
			if nextLevel then
				local canPay = state.coins >= nextLevel.price
				local text = `{if effect then "Upgrade" else "Buy"} for {nextLevel.price} coins`
				local button = Ui.button(column, text, if canPay then Ui.AMBER else Ui.MUTED, function()
					Act:FireServer("buy", itemId)
				end)
				button.LayoutOrder = 4
			end
		end
	end
	for _, name in { "speedPotion", "jumpPotion", "nosePotion" } do
		if isSold(name) then
			local holder, column = pictureLine(row(nextOrder()), 104, 104)
			Pictures.item(holder, name, 104)
			local minutes = Profile.MARKET_SECONDS // 60
			Ui.text(column, `Market potion: +{Profile.MARKET_STRENGTH} {Products[name].stat} for {minutes}:00`, {
				LayoutOrder = 1,
				TextSize = 18,
			})
			Ui.text(column, "Ready to drink. It can't cure poison: only another player's potion can.", {
				LayoutOrder = 2,
				TextColor3 = Ui.MUTED,
			})
			addPurchase(column, 3, name)
		end
	end
	if Passes.bigBasket ~= 0 and not state.hasBigBasket then
		local holder, column = pictureLine(row(nextOrder()), 104, 104)
		Pictures.item(holder, "basket", 104)
		Ui.text(column, "Big Basket pass", { LayoutOrder = 1, TextSize = 18 })
		Ui.text(
			column,
			`{Passes.bigBasketSlots} more basket slots, for good.`,
			{ LayoutOrder = 2, TextColor3 = Ui.MUTED }
		)
		local button = Ui.button(column, "See price in Robux", Ui.AMBER, function()
			MarketplaceService:PromptGamePassPurchase(player, Passes.bigBasket)
		end)
		button.LayoutOrder = 3
	end
end

function Panel.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.9, 0.8),
		BackgroundColor3 = Ui.WOOD,
		Active = true,
		ZIndex = 4,
		Visible = false,
	})
	limit = Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(520, 396) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 14, 12)
	Ui.skin(frame, "board", 3)
	Ui.sprig(frame)
	title = Ui.text(frame, "", { Font = Ui.TITLE, TextSize = 24, Size = UDim2.new(1, -90, 0, 36) })
	purse = Ui.text(frame, "", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -88, 0, 0),
		Size = UDim2.new(0.5, 0, 0, 40),
		TextSize = 16,
		TextColor3 = Ui.AMBER,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	closeButton = Ui.button(frame, "Close", Ui.CREAM, function()
		Panel.show("closed")
	end)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.fromScale(1, 0)
	content = Ui.make("ScrollingFrame", frame, {
		Name = "Content",
		Position = UDim2.fromOffset(0, TOP),
		Size = UDim2.new(1, 0, 1, -TOP),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Ui.MUTED,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	})
	Ui.list(content, 8)
	Ui.make("UIPadding", content, { PaddingRight = UDim.new(0, 10) })
	FindBar.setUp(frame, TOP, function()
		sheet = 1
		content.CanvasPosition = Vector2.zero
		Panel.draw(latest, latestResults)
	end)
end

-- A phone needs nearly the whole screen for a page.
function Panel.fit(small: boolean)
	if small == isSmall then
		return
	end
	isSmall = small
	frame.Position = UDim2.fromScale(0.5, if small then 0.5 else 0.45)
	frame.Size = if small then UDim2.fromScale(0.94, 0.94) else UDim2.fromScale(0.9, 0.8)
	limit.MaxSize = Vector2.new(if small then 620 else 520, 396)
	Panel.draw(latest, latestResults)
end

-- Everything a page shows. Redrawing only when it changes keeps scrolling and typing smooth.
local function contents(state: any, friend: Player?): any
	if page == "basket" then
		return {
			state.basket,
			state.notebook,
			clues,
			state.tutorial,
			state.health.status,
			Stations.isNear(player, "Cauldron"),
			Stations.isNear(player, "Merchant"),
			Stations.isInGarden(player),
			state.hasFreeBed,
		}
	elseif page == "potions" then
		return { state.potions, if friend then friend.UserId else 0, state.boost ~= nil, replacing or "" }
	elseif page == "stall" then
		return { stall, state.coins }
	elseif page == "notebook" then
		return { state.notebook, sheet }
	elseif page == "signs" then
		return { latestResults, clues, math.ceil(state.secondsToChange / 60) }
	elseif page == "choose" then
		return {}
	elseif page == "stats" then
		return { state.coins, state.stats, state.role, state.roleLevel, state.canSwitch, switchWait(state) }
	elseif page == "wheel" then
		return { state.rolls, state.mayBuyRolls, state.rides, openChest }
	elseif page == "awards" then
		return { state.awards }
	elseif page == "rides" then
		return { state.rides, state.rolls, state.ride or "", state.mayBuyRolls }
	end
	return { state.levels, state.coins, state.hasBigBasket }
end

-- An empty basket has nothing to search.
local function hasSearch(state: any): boolean
	if page == "basket" or page == "potions" or page == "rides" then
		return #state[page] > 0
	elseif page == "notebook" then
		return next(state.notebook) ~= nil
	end
	return FILTERS[page] ~= nil
end

function Panel.draw(state: any, results: { Result })
	latest, latestResults = state, results
	-- After the garden, a new player has to choose before anything else opens.
	if state and state.role == "none" and not Tutorial.isInGarden(state.tutorial) then
		page = "choose"
	elseif page == "choose" then
		page = "closed"
	end
	closeButton.Visible = page ~= "choose"
	frame.Visible = page ~= "closed" and state ~= nil
	purse.Visible = COIN_PAGES[page] == true
	purse.Text = if state then `{state.coins} coins` else ""
	if not frame.Visible then
		drawn = ""
		return
	end
	local isSearchable = hasSearch(state)
	FindBar.show(isSearchable)
	local top = TOP + (if isSearchable then FindBar.HEIGHT + 10 else 0)
	content.Position = UDim2.fromOffset(0, top)
	content.Size = UDim2.new(1, 0, 1, -top)
	local friend = nearestFriend()
	local now = page .. tostring(isSmall) .. HttpService:JSONEncode({ contents(state, friend), FindBar.find() })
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
	elseif page == "rides" then
		drawRides(state)
	elseif page == "awards" then
		if AwardsPage.draw(row, state.awards, FindBar.find()) == 0 then
			sayNothingFound()
		end
	elseif page == "wheel" then
		drawWheel(state)
	elseif page == "stats" then
		drawStats(state)
	elseif page == "choose" then
		drawChoices()
	else
		drawShop(state)
	end
end

function Panel.setClues(newClues: { [string]: boolean })
	clues = newClues
end

function Panel.show(newPage: Page)
	if newPage ~= "closed" and page ~= newPage then
		Ui.pop(frame, 0.92)
	end
	if page ~= newPage then
		FindBar.reset(FILTERS[newPage])
		sheet = 1
	end
	page = newPage
	openChest = 0
	replacing = nil
	if newPage == "basket" and latest and latest.tutorial == "read" and #latest.basket > 0 then
		Act:FireServer("tutorial", "opened")
	end
	content.CanvasPosition = Vector2.zero
	Panel.draw(latest, latestResults)
end

function Panel.page(): Page
	return page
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
	elseif page == "potions" or page == "stats" or page == "basket" then
		Panel.draw(latest, latestResults)
	end
end

return Panel
