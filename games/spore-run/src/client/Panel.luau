local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Brew = require(ReplicatedStorage.Shared.Brew)
local Chests = require(ReplicatedStorage.Shared.Chests)
local Colors = require(ReplicatedStorage.Shared.Colors)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Extras = require(ReplicatedStorage.Shared.Extras)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Finder = require(ReplicatedStorage.Shared.Finder)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Path = require(ReplicatedStorage.Shared.Path)
local Products = require(ReplicatedStorage.Shared.Products)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Signs = require(ReplicatedStorage.Shared.Signs)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Trade = require(ReplicatedStorage.Shared.Trade)
local shorten = require(ReplicatedStorage.Shared.shorten)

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
	{ name = "For the path", items = { "boots", "charm", "basket", "lens" } },
	{ name = "For your garden", items = { "cauldron", "can", "musicBox" } },
}
-- What a level gives. The cauldron and the music box have nothing to upgrade.
local EFFECTS: { [string]: string } = {
	boots = "+%d speed",
	charm = "debuffs %d%% weaker",
	basket = "%d slots",
	lens = "%d signs marked",
	can = "%d%% less to wait",
}
local USES = { { "Plant", "plant" }, { "Sell", "sell" }, { "Brew", "brew" }, { "Drop", "drop" } }
-- Where a player spends or earns, so the coins show at the top.
local COIN_PAGES = { basket = true, shop = true, stall = true, potions = true, tester = true }
local ABOUT = {
	boots = "Outrun the keepers of farther sections.",
	charm = "Mud, cold, wind and the rest bother you less.",
	basket = "Carry more mushrooms.",
	lens = "Marks warning signs on what you pick.",
	cauldron = "Stands in your garden. Turns toxic mushrooms into potions.",
	can = "Water sprouts so they wake up sooner. In other gardens it is a quarter as strong, but pays coins.",
	musicBox = "Stands in your garden. Anyone can press it, and every mushroom dances.",
}
local TITLES = {
	basket = "Basket",
	potions = "Potions",
	notebook = "Index",
	signs = "Warning signs",
	shop = "Shop",
	rides = "Rides",
	wheel = "Ride Wheel",
	awards = "Achievements",
	stats = "Your stats",
	yard = "Your yard",
	tester = "Tester",
}
local TOP = 52
-- The band behind the title of each page.
local BANDS = {
	shop = Ui.GREEN,
	notebook = Ui.BLUE,
	signs = Ui.BLUE,
	awards = Ui.PURPLE,
	stats = Ui.PURPLE,
	wheel = Ui.ORANGE,
	rides = Ui.ORANGE,
	basket = Ui.RED,
	yard = Ui.RED,
}
-- The pages of the book, next to each other at the top.
local TABS = {
	{ page = "notebook", name = "Mushrooms" },
	{ page = "signs", name = "Signs" },
	{ page = "awards", name = "Awards" },
}
local RARITY_FILTERS = { Finder.ALL }
for _, rarity in Rarities do
	table.insert(RARITY_FILTERS, rarity.name)
end
-- The pages with a search box, and what each can be filtered by.
local FILTERS: { [string]: { string } } = {
	basket = RARITY_FILTERS,
	notebook = RARITY_FILTERS,
	potions = { Finder.ALL, "Attack", "Defense", "Health", "Yours", "Others'" },
	rides = { Finder.ALL, "Brooms", "Boars" },
	awards = { Finder.ALL, "To do", "Done" },
	yard = { Finder.ALL, "Tasty", "Stinkers" },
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
	| "awards"
	| "stats"
	| "yard"
	| "tester"
export type Result = { looks: Signs.Looks, poisonous: boolean }

local Panel = {}

local player = Players.LocalPlayer
local page: Page = "closed"
local frame: Frame
local limit: UISizeConstraint
local isSmall = false
local band: Frame
local title: TextLabel
local content: ScrollingFrame
local closeButton: TextButton
local purse: TextLabel
local tabs: { [string]: TextButton } = {}
local tabRow: Frame
local latest: any
local latestResults: { Result } = {}
local stall: any = { sellerId = 0, sellerName = "", potions = {} }
local sheet = 1
local drawn = ""
-- The chest whose rides are shown on the wheel page. 0 is none.
local openChest = 0
local isFast = false
-- The potion waiting for a second press, because it would end the running one.
local replacing: string? = nil

-- What a kind is good for. Each one can grow up tasty or toxic, except the secret one.
local function effects(number: number, entry: any): (string, string)
	local kind = Kinds[number]
	local rarity = Rarities[kind.rarity]
	local tasty = `Tasty: earns {shorten(rarity.income)}/s, sells for {shorten(rarity.price)}`
	if kind.rarity == #Rarities then
		return tasty, "Never toxic"
	elseif not entry or not entry.brewed then
		return tasty, "Toxic: brew one to find out"
	end
	local weakest, strongest = Brew.range(kind.rarity)
	return tasty, `Toxic: potion, debuffs {weakest}% to {strongest}% weaker`
end

-- Only what the player knows can be searched, so a search never gives an effect away.
local function kindEntry(number: number, entry: any): Finder.Entry
	local rarity = Rarities[Kinds[number].rarity].name
	local tasty, toxic = effects(number, entry)
	return { words = { Kinds[number].name, rarity, tasty, toxic }, tags = { rarity } }
end

local function row(order: number, parent: Instance?): Frame
	local new = Ui.make("Frame", parent or content, {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Ui.CARD,
		BorderSizePixel = 0,
	})
	Ui.corner(new, 8)
	Ui.pad(new, 12, 10)
	Ui.edge(new, 1.5)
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

-- A sign is marked by a lens.
local function addSigns(parent: Frame, order: number, looks: Signs.Looks, marked: { Signs.Kind })
	local signs = strip(parent, order)
	for index, kind in Signs.KINDS do
		local note, color, ink = "", Ui.INK, Ui.CREAM
		if table.find(marked, kind) then
			note, color, ink = "  warning", Ui.TOXIC, Ui.INK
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
	if #state.basket == 0 then
		Ui.text(content, "Nothing here yet. Run down the path, hold E or tap a mushroom, and bring it home.")
	end
	local isHome = Stations.isInGarden(player)
	local canBrew, canSell = isHome and state.hasCauldron, Stations.isNear(player, "Merchant")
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
		local tasty, toxic = effects(mushroom.kind, entry)
		Ui.text(words, `{Rarities[kind.rarity].name}. {tasty}. {toxic}.`, {
			LayoutOrder = 2,
			TextColor3 = Ui.MUTED,
		})
		addSigns(card, 3, mushroom.looks, mushroom.marked)
		if mushroom.isFresh then
			Ui.text(card, "Not yours yet. Bring it home first.", { LayoutOrder = 4, TextColor3 = Ui.RED })
			continue
		end
		local buttons = strip(card, 4)
		for index, choice in USES do
			if choice[2] == "plant" and not state.hasGarden then
				continue
			end
			-- Planting is the main choice, so only that one stands out.
			local color = if choice[2] == "plant" then Ui.AMBER elseif choice[2] == "drop" then Ui.MUTED else Ui.CREAM
			local label = choice[1]
			if choice[2] == "brew" and not canBrew then
				label, color = if state.hasCauldron then "Brew at home" else "Needs a cauldron", Ui.MUTED
			elseif choice[2] == "sell" and not canSell then
				label, color = "Sell at the merchant", Ui.MUTED
			elseif choice[2] == "plant" and not isHome then
				label, color = "Plant in your garden", Ui.MUTED
			elseif choice[2] == "plant" and not state.hasFreePot then
				label, color = "No empty pot", Ui.MUTED
			end
			local button = Ui.button(buttons, label, color, function()
				Act:FireServer(choice[2], mushroom.id)
				if choice[2] == "plant" and isHome then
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
	return if kind then `Toxic {kind.name} ({Rarities[kind.rarity].name})` else nil
end

local function potionEntry(potion: any): Finder.Entry
	local stat = Ui.capital(potion.stat)
	local maker = if potion.own then "Yours" else "Others'"
	local origin = if potion.fromMarket then "market" else maker
	return { words = { stat, origin, recipeOf(potion) or "" }, tags = { stat, maker } }
end

local function addPotion(order: number, potion: any): Frame
	local card = row(order)
	local holder, column = pictureLine(card, 84, 96)
	Pictures.item(holder, `{potion.stat}Potion`, 96)
	local minutes = Profile.BOOST_SECONDS // 60
	local text = if potion.fromMarket
		then `+{potion.strength} speed for {minutes} minutes`
		else `Debuffs {potion.strength}% weaker for {minutes} minutes`
	Ui.text(column, text, { LayoutOrder = 1, TextSize = 18 })
	if potion.fromMarket then
		Ui.text(column, "From the market. It can't be passed on.", { LayoutOrder = 2, TextColor3 = Ui.MUTED })
	elseif Extras.fights then
		Ui.text(column, `Also +{Brew.gain(potion.strength)} {potion.stat} in garden fights, for good.`, {
			LayoutOrder = 2,
			TextColor3 = Ui.TOXIC,
		})
	end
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
	end
	return card
end

local function addPricing(card: Frame, potion: any)
	local line = strip(card, 5)
	if potion.price > 0 then
		Ui.button(line, `Stop selling for {shorten(potion.price)}`, Ui.MUTED, function()
			Act:FireServer("price", potion.id, 0)
		end)
		return
	end
	local box = Ui.make("TextBox", line, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(110, 36),
		BackgroundColor3 = Ui.INK,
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

-- What the potions so far have added, and how far it goes.
local function addFightStats(order: number, stats: Fight.Stats)
	local card = row(order)
	Ui.text(card, "Your strength in garden fights", { LayoutOrder = 1, TextSize = 18 })
	local line = Ui.make("Frame", card, {
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
	})
	for index, stat in Fight.STATS do
		local back = Ui.make("Frame", line, {
			Position = UDim2.new((index - 1) / 3, if index == 1 then 0 else 4, 0, 0),
			Size = UDim2.new(1 / 3, -4, 1, 0),
			BackgroundColor3 = Ui.INK,
		})
		Ui.corner(back, 6)
		local fill = Ui.make("Frame", back, {
			Size = UDim2.fromScale(stats[stat] / Fight.MOST_POINTS, 1),
			BackgroundColor3 = Ui.ORANGE,
		})
		Ui.corner(fill, 6)
		local words = Ui.text(back, `{Ui.capital(stat)} {stats[stat]}/{Fight.MOST_POINTS}`, {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 2,
		})
		Ui.outline(words, 1.5)
	end
	Ui.text(card, "Drink brewed potions to raise it for good. Legendary, Mythic and Secret mushrooms fight hard.", {
		LayoutOrder = 3,
		TextColor3 = Ui.MUTED,
	})
end

-- How fast the player is, what adds to it, and how far that gets them.
local function addSpeed(order: number, state: any)
	local card = row(order)
	Ui.text(card, `Running speed: {state.speed}`, { LayoutOrder = 1, TextSize = 18 })
	local pace = state.pace
	local parts = { `You {Profile.WALK}`, `Boots +{pace.boots}` }
	if pace.potion > 0 then
		table.insert(parts, `Potion +{pace.potion}`)
	end
	if pace.ride > 0 then
		table.insert(parts, `Ride +{pace.ride}%`)
	end
	Ui.text(card, table.concat(parts, "   "), { LayoutOrder = 2, TextColor3 = Ui.AMBER })
	local boots = Equipment.boots.levels
	local most = Profile.WALK + boots[#boots].value
	local back = Ui.make("Frame", card, {
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = Ui.INK,
	})
	Ui.corner(back, 6)
	local own = Profile.WALK + pace.boots
	local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(own / most, 1), BackgroundColor3 = Ui.ORANGE })
	Ui.corner(fill, 6)
	local words = Ui.text(back, `{own}/{most} with the best boots`, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	Ui.outline(words, 1.5)
	local nextGoal = "You are fast enough for every section."
	for _, section in Path.SECTIONS do
		if section.speed > state.speed then
			nextGoal = `Next goal: speed {section.speed} for {section.name}.`
			break
		end
	end
	local help = if state.speed < most
		then "Boots are in the Shop."
		else "Past the best boots, only a ride or a potion helps."
	Ui.text(card, `{nextGoal} {help}`, { LayoutOrder = 4, TextColor3 = Ui.MUTED })
	local felt = math.round(pace.debuffs * 100)
	Ui.text(card, `You feel {felt}% of every debuff. A Leaf Charm or a brewed potion makes it less.`, {
		LayoutOrder = 5,
		TextColor3 = Ui.MUTED,
	})
end

-- Everyone who walks around in the yard. Stinkers first, because they only take up room, then the best ones.
local function drawYard(state: any)
	local isFull = #state.basket >= state.basketSize
	local note = if #state.yard.walkers == 0
		then "Nobody walks here right now."
		elseif isFull then "Your basket is full. Make room before you take one out."
		elseif Extras.fights then "Pick one to put in your basket. It wants to stay, so you have to win a fight first."
		else "Pick one to put in your basket."
	Ui.text(content, note, { TextColor3 = if isFull then Ui.RED else Ui.MUTED })
	local walkers = table.clone(state.yard.walkers)
	table.sort(walkers, function(a, b)
		local first, second = Kinds[a.kind].rarity, Kinds[b.kind].rarity
		if a.isToxic ~= b.isToxic then
			return a.isToxic
		elseif first ~= second then
			return first > second
		end
		return a.id < b.id
	end)
	local shown = 0
	for order, walker in walkers do
		local kind = Kinds[walker.kind]
		local rarity = Rarities[kind.rarity]
		local tag = if walker.isToxic then "Stinkers" else "Tasty"
		if not Finder.keeps(FindBar.find(), { words = { kind.name, rarity.name }, tags = { tag } }) then
			continue
		end
		shown += 1
		local holder, column = pictureLine(row(order), 84, 84)
		Pictures.mushroom(holder, walker.kind, MushroomModel.PORTRAIT_LOOKS, 84)
		Ui.text(column, kind.name, { LayoutOrder = 1, TextSize = 18, TextColor3 = Colors.rarities[kind.rarity] })
		local does = if walker.isToxic then "Stinker, earns nothing. Brew it!" else `+{shorten(rarity.income)}/s`
		Ui.text(column, `{rarity.name}. {does}`, {
			LayoutOrder = 2,
			TextColor3 = if walker.isToxic then Ui.TOXIC else Ui.CREAM,
		})
		Ui.button(column, "Take out", if isFull then Ui.MUTED else Ui.AMBER, function()
			Act:FireServer("takeOut", walker.id)
			if not isFull then
				-- The page would cover the fight.
				Panel.show("closed")
			end
		end).LayoutOrder =
			3
	end
	if shown == 0 and #walkers > 0 then
		sayNothingFound()
	end
end

local function drawStats(state: any)
	addSpeed(1, state)
	if Extras.fights then
		addFightStats(2, state.fight)
	end
end

local function drawPotions(state: any, friend: Player?)
	if Extras.fights then
		addFightStats(0, state.fight)
	end
	Ui.text(
		content,
		if #state.potions == 0
			then if state.hasCauldron
				then "No potions. Brew a toxic mushroom in the cauldron in your garden."
				else "No potions. Buy a cauldron for your garden and brew a toxic mushroom."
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
		local running = state.boosts[if potion.fromMarket then "speed" else "ward"]
		local isAsking = running ~= nil and replacing == potion.id
		if isAsking then
			Ui.text(card, "This takes the place of the same potion that still runs.", {
				LayoutOrder = 3,
				TextColor3 = Ui.RED,
			})
		end
		local buttons = strip(card, 4)
		Ui.button(buttons, if isAsking then "Drink anyway" else "Drink", Ui.AMBER, function()
			if running and replacing ~= potion.id then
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
		local button = Ui.button(card, `Buy for {shorten(potion.price)} coins`, color, function()
			Act:FireServer("buyPotion", stall.sellerId, { id = potion.id, price = potion.price })
		end)
		button.LayoutOrder = 3
	end
end

local function drawSigns(state: any, results: { Result })
	local minutes = math.ceil(state.secondsToChange / 60)
	Ui.text(
		content,
		"Three looks are warnings today. Two or more on one mushroom mean it is toxic, one is still safe. "
			.. `Compare what came out of your pots to work them out. They change in about {minutes} min.`,
		{ TextColor3 = Ui.MUTED }
	)
	if #results == 0 then
		Ui.text(row(0), "Nothing yet. Grow, sell or brew a mushroom and its signs show up here.")
	end
	for index = #results, 1, -1 do
		local result = results[index]
		local card = row(#results - index + 1)
		Ui.text(card, if result.poisonous then "Toxic" else "Tasty", {
			LayoutOrder = 1,
			TextSize = 18,
			TextColor3 = if result.poisonous then Ui.TOXIC else Ui.AMBER,
		})
		addSigns(card, 2, result.looks, {})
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
		`Found {total} of {#Kinds}. The same kind can grow up tasty or toxic, and its signs tell which.`,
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
		CellSize = UDim2.new(0.5, -4, 0, 226),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for place = (sheet - 1) * PER_SHEET + 1, math.min(sheet * PER_SHEET, #found) do
		local number = found[place]
		local kind = Kinds[number]
		local card = Ui.make("Frame", grid, { LayoutOrder = place, BackgroundColor3 = Ui.CARD })
		Ui.corner(card, 8)
		Ui.pad(card, 8, 8)
		Ui.edge(card, 1.5)
		Ui.list(card, 3)
		Pictures.mushroom(card, number, MushroomModel.PORTRAIT_LOOKS, 92)
		Ui.text(card, kind.name, { LayoutOrder = 2, TextSize = 17 })
		Ui.text(card, Rarities[kind.rarity].name, {
			LayoutOrder = 3,
			TextSize = 14,
			TextColor3 = Colors.rarities[kind.rarity],
		})
		local tasty, toxic = effects(number, state.notebook[tostring(number)])
		Ui.text(card, tasty, { LayoutOrder = 4, TextSize = 14 })
		Ui.text(card, toxic, { LayoutOrder = 5, TextSize = 14, TextColor3 = Ui.MUTED })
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

-- Only testers get here, and the server checks it again for every press.
local function drawTester(state: any)
	Ui.text(content, "Free things to try out. Your account stays off the leaderboards.", { TextColor3 = Ui.MUTED })
	local market = 0
	for _, potion in state.potions do
		market += if potion.fromMarket then 1 else 0
	end
	local choices = {
		{ id = "coins", button = `+{shorten(Profile.TESTER_COINS)} coins`, text = `You have {shorten(state.coins)}` },
		{
			id = "rolls",
			button = `+{Profile.TESTER_ROLLS} spins`,
			text = `{countSpins(state)} spins for the ride wheel`,
		},
		{
			id = "stats",
			button = `+{Profile.TESTER_STATS} to every fight stat`,
			text = `Attack {state.fight.attack}, defense {state.fight.defense}, health {state.fight.health}. `
				.. `The most is {Fight.MOST_POINTS}`,
		},
		{ id = "potion", button = "+1 Speed Potion", text = `{market} in your potions` },
		{
			id = "basket",
			button = if state.hasBigBasket then "Turn off" else "Turn on",
			text = `Big Basket is {if state.hasBigBasket then "on" else "off"}, until you leave`,
		},
	}
	if Extras.rides then
		table.insert(
			choices,
			{ id = "rides", button = "Get all rides", text = `You have {#state.rides} of {RIDE_COUNT} rides` }
		)
	end
	if Extras.quiz then
		table.insert(
			choices,
			{ id = "quiz", button = "Start the quiz now", text = "For everyone on this server, in 30 seconds" }
		)
	end
	if Extras.portals then
		table.insert(
			choices,
			{ id = "portal", button = "Open a portal", text = "It hides in a section, for anyone to find" }
		)
	end
	for order, choice in choices do
		local card = row(order)
		Ui.text(card, choice.text, { LayoutOrder = 1 })
		Ui.button(card, choice.button, Ui.AMBER, function()
			Act:FireServer("tester", choice.id)
		end).LayoutOrder =
			2
	end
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
		"Spin the wheel behind the gardens for chests with rides inside.",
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
		BackgroundColor3 = Ui.PANEL,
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
	Ui.text(spins, if total == 1 then "1 spin left" else `{total} spins left`, { LayoutOrder = 1, TextSize = 18 })
	local buttons = strip(spins, 2)
	for order, count in Rides.BUNDLES do
		local color = if total >= count then Ui.AMBER else Ui.MUTED
		Ui.button(buttons, if count == 1 then "Spin" else `Spin {count}x`, color, function()
			Act:FireServer("roll", count, isFast)
		end).LayoutOrder =
			order
	end
	Ui.button(buttons, if isFast then "Speed: 2x" else "Speed: 1x", if isFast then Ui.GREEN else Ui.CREAM, function()
		isFast = not isFast
		Panel.draw(latest, latestResults)
	end).LayoutOrder = #Rides.BUNDLES
		+ 1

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
	if Extras.quiz then
		Ui.text(
			chests,
			"Every right answer in the daily quiz is a free spin.",
			{ LayoutOrder = 3, TextColor3 = Ui.MUTED }
		)
	end
	if state.mayBuyRolls and isSold("rideRoll") then
		addPurchase(row(3), 1, "rideRoll")
	end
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
				local text = `{if effect then "Upgrade" else "Buy"} for {shorten(nextLevel.price)} coins`
				local button = Ui.button(column, text, if canPay then Ui.AMBER else Ui.MUTED, function()
					Act:FireServer("buy", itemId)
				end)
				button.LayoutOrder = 4
			end
		end
	end
	for _, name in { "speedPotion" } do
		if isSold(name) then
			local holder, column = pictureLine(row(nextOrder()), 104, 104)
			Pictures.item(holder, name, 104)
			local minutes = Profile.BOOST_SECONDS // 60
			Ui.text(column, `Speed potion: +{Profile.MARKET_SPEED} speed for {minutes} minutes`, {
				LayoutOrder = 1,
				TextSize = 18,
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
		BackgroundColor3 = Ui.PANEL,
		Active = true,
		ZIndex = 4,
		Visible = false,
	})
	limit = Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(520, 396) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 14, 12)
	Ui.edge(frame, 3)
	-- Over the whole width, past the padding of the panel.
	band = Ui.make("Frame", frame, {
		Name = "Band",
		Position = UDim2.fromOffset(-14, -12),
		Size = UDim2.new(1, 28, 0, 58),
		BorderSizePixel = 0,
	})
	Ui.corner(band, 12)
	title = Ui.text(frame, "", {
		Font = Ui.TITLE,
		TextSize = 26,
		TextColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -90, 0, 36),
	})
	Ui.outline(title, 2)
	purse = Ui.text(frame, "", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -88, 0, 0),
		Size = UDim2.new(0.5, 0, 0, 36),
		AutomaticSize = Enum.AutomaticSize.None,
		TextSize = 18,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	Ui.outline(purse, 1.5)
	tabRow = Ui.make("Frame", frame, { Size = UDim2.new(1, -90, 0, 40), BackgroundTransparency = 1, Visible = false })
	Ui.list(tabRow, 6, true)
	for index, tab in TABS do
		local button = Ui.button(tabRow, tab.name, Ui.MUTED, function()
			Panel.show(tab.page :: any)
		end)
		button.LayoutOrder = index
		tabs[tab.page] = button
	end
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
			state.hasCauldron,
			Stations.isNear(player, "Merchant"),
			Stations.isInGarden(player),
			state.hasFreePot,
		}
	elseif page == "potions" then
		return {
			state.potions,
			state.fight,
			if friend then friend.UserId else 0,
			state.boosts.ward ~= nil,
			state.boosts.speed ~= nil,
			replacing or "",
		}
	elseif page == "stats" then
		return { state.speed, state.pace, state.fight }
	elseif page == "yard" then
		return { state.yard.walkers, #state.basket, state.basketSize }
	elseif page == "tester" then
		return { state.coins, state.rolls, state.potions, state.hasBigBasket, state.fight, #state.rides }
	elseif page == "stall" then
		return { stall, state.coins }
	elseif page == "notebook" then
		return { state.notebook, sheet }
	elseif page == "signs" then
		return { latestResults, math.ceil(state.secondsToChange / 60) }
	elseif page == "wheel" then
		return { state.rolls, state.mayBuyRolls, state.rides, openChest, isFast }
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
	elseif page == "yard" then
		return #state.yard.walkers > 0
	end
	return FILTERS[page] ~= nil
end

function Panel.draw(state: any, results: { Result })
	latest, latestResults = state, results
	frame.Visible = page ~= "closed" and state ~= nil
	tabRow.Visible = tabs[page] ~= nil
	title.Visible = not tabRow.Visible
	band.BackgroundColor3 = BANDS[page] or Ui.TOXIC:Lerp(Ui.EDGE, 0.35)
	for name, button in tabs do
		button.BackgroundColor3 = if name == page then Ui.AMBER else Ui.MUTED
	end
	purse.Visible = COIN_PAGES[page] == true
	purse.Text = if state then `{shorten(state.coins)} coins` else ""
	if not frame.Visible then
		drawn = ""
		return
	end
	local isSearchable = hasSearch(state)
	FindBar.show(isSearchable)
	local top = TOP + (if isSearchable then FindBar.height() + 10 else 0)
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
	elseif page == "stats" then
		drawStats(state)
	elseif page == "yard" then
		drawYard(state)
	elseif page == "tester" then
		drawTester(state)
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
	else
		drawShop(state)
	end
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
	content.CanvasPosition = Vector2.zero
	Panel.draw(latest, latestResults)
end

-- Whether the page belongs to the book.
function Panel.isInBook(): boolean
	return tabs[page] ~= nil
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
	elseif page == "yard" and not Stations.isInGarden(player) then
		Panel.show("closed")
	elseif page == "potions" or page == "basket" then
		Panel.draw(latest, latestResults)
	end
end

return Panel
