local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Atlas = require(ReplicatedStorage.Shared.Atlas)
local Awards = require(ReplicatedStorage.Shared.Awards)
local Brew = require(ReplicatedStorage.Shared.Brew)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Garden = require(ReplicatedStorage.Shared.Garden)
local Health = require(ReplicatedStorage.Shared.Health)
local Chests = require(ReplicatedStorage.Shared.Chests)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Portal = require(ReplicatedStorage.Shared.Portal)
local Products = require(ReplicatedStorage.Shared.Products)
local Pull = require(ReplicatedStorage.Shared.Pull)
local Quiz = require(ReplicatedStorage.Shared.Quiz)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Riding = require(ReplicatedStorage.Shared.Riding)
local Session = require(ReplicatedStorage.Shared.Session)
local Signs = require(ReplicatedStorage.Shared.Signs)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Trade = require(ReplicatedStorage.Shared.Trade)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local Zones = require(ReplicatedStorage.Shared.Zones)

local Boards = require(script.Boards)
local Body = require(script.Body)
local Carry = require(script.Carry)
local Field = require(script.Field)
local Fights = require(script.Fights)
local Gardens = require(script.Gardens)
local MeshMaker = require(script.MeshMaker)
local Portals = require(script.Portals)
local Quizzes = require(script.Quizzes)
local Receipts = require(script.Receipts)
local Saves = require(script.Saves)
local Scenery = require(script.Scenery)
local Travel = require(script.Travel)
local WheelStand = require(script.WheelStand)

local Remotes = ReplicatedStorage.Remotes

local AUTOSAVE_SECONDS = 60
local BOARD_SECONDS = 90
local ACTION_GAP = 0.15
local HOME_WAIT = 15
-- How close to a gate a player has to stand to open it.
local GATE_REACH = 24

type PlayerSession = {
	status: Session.Status,
	-- Proves to the data store that the save belongs to this session.
	token: string,
	profile: Profile.Profile,
	basket: { [number]: Mushroom.Mushroom },
	boost: Profile.Boost?,
	hasBigBasket: boolean,
	riding: Riding.Status,
	-- Only set while riding.
	ride: Rides.Ride?,
	rollPolicy: Receipts.RollPolicy,
	lastAction: number,
	-- One case at a time.
	spinsAgainAt: number,
	-- False when every plot on the server was taken.
	hasGarden: boolean,
	homeAgainAt: number,
	-- The notebook the client already has. It is big, so it is only sent when it changes.
	sentNotebook: { [string]: Profile.Entry }?,
}

local sessions: { [Player]: PlayerSession } = {}
local pulls: { [Player]: { grip: Field.Grip, pull: Pull.Pull, startedAt: number } } = {}
-- Mushrooms in a cauldron, while their brewer plays the bars.
local brews: { [Player]: { mushroom: Mushroom.Mushroom, startedAt: number } } = {}
local pendingSaves = 0
local nextMushroomId = 0

local function send(session: PlayerSession, event: Session.Event): boolean
	local status = Session.next(session.status, event)
	if not status then
		return false
	end
	session.status = status
	return true
end

local function playing(player: Player): PlayerSession?
	local session = sessions[player]
	return if session and session.status == "playing" then session else nil
end

local function say(player: Player, text: string, tone: "good" | "bad" | "plain", sound: string?)
	Remotes.Notice:FireClient(player, { kind = "text", text = text, tone = tone, sound = sound })
end

-- What to store: every save goes through here, so none of them brings back an old basket.
local function progress(player: Player, session: PlayerSession): Profile.Profile
	local carried = {}
	for _, mushroom in session.basket do
		table.insert(carried, mushroom)
	end
	-- Leaving in the middle of a brew gives the mushroom back.
	if brews[player] then
		table.insert(carried, brews[player].mushroom)
	end
	return Profile.withBasket(session.profile, carried)
end

local function save(player: Player, session: PlayerSession)
	local result = Saves.autosave(player.UserId, session.token, progress(player, session))
	if result == "lost" and playing(player) == session then
		player:Kick("Your progress was opened on another server. Please rejoin.")
	end
end

local function basketSize(player: Player, session: PlayerSession): number
	local extra = if Portals.tripOf(player) then Portal.EXTRA_SLOTS else 0
	return extra
		+ Profile.equipment(session.profile, "basket")
		+ (if session.hasBigBasket then Passes.bigBasketSlots else 0)
		+ (if session.ride then session.ride.slots else 0)
end

-- False for someone who teleported or moves too fast. They are put back where they were.
local function keepsPace(player: Player, session: PlayerSession): boolean
	local profile, ride = session.profile, session.ride
	local speed = Profile.walkSpeed(profile, session.boost)
	return Travel.check(player, if ride then math.max(speed, Profile.rideSpeed(profile, ride)) else speed)
end

local function getOff(session: PlayerSession)
	session.riding = Riding.next(session.riding, "dismount") or "walking"
	session.ride = nil
end

local function basketCount(session: PlayerSession): number
	local count = 0
	for _ in session.basket do
		count += 1
	end
	return count
end

local function forSale(profile: Profile.Profile): { Profile.Potion }
	local list = {}
	for _, potion in profile.potions do
		if potion.price > 0 then
			table.insert(list, potion)
		end
	end
	return list
end

local random = Random.new()

-- Every change ends in publish, so an achievement is noticed right after it is reached.
local function collectAwards(player: Player, session: PlayerSession)
	local new
	session.profile, new = Awards.collect(session.profile)
	if #new == 0 then
		return
	end
	local names, coins = {}, 0
	for index, award in new do
		names[index] = award.name
		coins += award.coins
	end
	Remotes.Notice:FireClient(player, { kind = "award", names = names, coins = coins })
end

local function showGarden(player: Player, profile: Profile.Profile)
	Gardens.show(player, profile.garden, {
		musicBox = Profile.equipment(profile, "musicBox") > 0,
		cauldron = Profile.equipment(profile, "cauldron") > 0,
	})
end

local function publish(player: Player, session: PlayerSession)
	collectAwards(player, session)
	local profile, boost = session.profile, session.boost
	local basket = {}
	for id, mushroom in session.basket do
		local view: any = Mushroom.describe(mushroom, Profile.equipment(profile, "lens"), Field.today())
		view.id = id
		table.insert(basket, view)
	end
	table.sort(basket, function(a, b)
		return a.id < b.id
	end)
	local potions = {}
	for index, potion in profile.potions do
		potions[index] = {
			id = potion.id,
			price = potion.price,
			stat = potion.stat,
			strength = potion.strength,
			seconds = potion.seconds,
			own = potion.brewer == player.UserId,
			fromMarket = potion.fromMarket,
			-- The recipe is the brewer's to share.
			kind = if potion.brewer == player.UserId then potion.kind else nil,
		}
	end
	local stats = {}
	for _, stat in Mushroom.STATS do
		stats[stat] = Profile.stat(profile, stat, boost)
	end
	Remotes.State:FireClient(player, {
		coins = profile.coins,
		stats = stats,
		levels = profile.levels,
		basket = basket,
		basketSize = basketSize(player, session),
		tripSeconds = Portals.secondsLeft(player),
		potions = potions,
		health = profile.health,
		boost = boost,
		points = profile.points,
		fight = profile.fight,
		zones = profile.zones,
		income = Garden.income(profile.garden),
		hasCauldron = Profile.equipment(profile, "cauldron") > 0,
		tutorial = profile.tutorial,
		senseRange = Profile.senseRange(profile, boost, session.ride),
		secondsToChange = Field.secondsToChange(),
		hasBigBasket = session.hasBigBasket,
		rides = Profile.ridesOf(profile),
		ride = if session.ride then session.ride.name else nil,
		rolls = profile.rolls,
		riding = session.riding,
		awards = Awards.progress(profile),
		hasGarden = session.hasGarden,
		hasFreeBed = session.hasGarden and Garden.freeBed(profile.garden) ~= nil,
		mayBuyRolls = session.rollPolicy == "allowed",
		notebook = if session.sentNotebook ~= profile.notebook then profile.notebook else nil,
	})
	session.sentNotebook = profile.notebook
	showGarden(player, profile)
	Body.setSelling(player, #forSale(profile) > 0)
	Body.update(player, profile, boost, session.ride)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Coins.Value = profile.coins
	end
end

local function takeFromBasket(session: PlayerSession, id: any, event: Mushroom.Event): Mushroom.Mushroom?
	local mushroom = if type(id) == "number" then session.basket[id] else nil
	local status = mushroom and Mushroom.next(mushroom.status, event)
	if not mushroom or not status then
		return nil
	end
	mushroom.status = status
	session.basket[id] = nil
	return mushroom
end

type Revealed = { looks: Signs.Looks, poisonous: boolean, day: number? }

-- Using a mushroom reveals what it was, which is how players learn the signs.
local function reveal(player: Player, mushroom: Revealed, text: string, good: boolean, sound: string)
	Remotes.Notice:FireClient(player, {
		kind = "result",
		text = text,
		tone = if good then "good" else "bad",
		sound = sound,
		isToday = mushroom.day == Field.today(),
		looks = mushroom.looks,
		poisonous = mushroom.poisonous,
	})
end

local function showStall(buyer: Player, seller: Player)
	local session = playing(seller)
	if not session or buyer == seller then
		return
	end
	local potions = {}
	for index, potion in forSale(session.profile) do
		potions[index] = {
			id = potion.id,
			price = potion.price,
			stat = potion.stat,
			strength = potion.strength,
			seconds = potion.seconds,
			own = potion.brewer == buyer.UserId,
		}
	end
	Remotes.Notice:FireClient(buyer, {
		kind = "stall",
		sellerId = seller.UserId,
		sellerName = seller.DisplayName,
		potions = potions,
	})
end

-- Eating, selling, brewing and planting all finish the tutorial.
local function finishTutorial(session: PlayerSession)
	session.profile = Profile.learnStep(session.profile, "used")
end

local function roll(most: number): number
	return random:NextInteger(1, most)
end

-- An action returns true when it sends the new state itself, later.
local actions: { [string]: (Player, PlayerSession, any, any) -> boolean? } = {}

local function lossText(lost: Profile.Points): string
	local parts = {}
	for _, stat in Mushroom.STATS do
		if lost[stat] > 0 then
			table.insert(parts, `{lost[stat]} {stat}`)
		end
	end
	if #parts == 0 then
		return "You had no stats to lose yet."
	end
	return `You lost {table.concat(parts, ", ")} for good.`
end

-- After a moment, so the player sees why.
local function killSoon(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	task.delay(Body.EAT_SECONDS + 1.2, function()
		if humanoid then
			-- Ends a portal trip too, so everyone wakes up in the middle of camp.
			humanoid.Health = 0
			Portals.leave(player, true)
		end
	end)
end

function actions.eat(player, session, id)
	local mushroom = takeFromBasket(session, id, "used")
	if not mushroom then
		return
	end
	local rarity = Rarities[mushroom.rarity]
	local poison = Profile.poisonFrom(session.profile, mushroom, session.ride)
	local lost
	session.profile, lost = Profile.eat(session.profile, mushroom, session.ride)
	if lost then
		-- Saved right away, so leaving can't undo it.
		task.spawn(save, player, session)
		Body.eat(player, mushroom)
		reveal(player, mushroom, `Two poisons are deadly! {lossText(lost)}`, false, "poison")
		killSoon(player)
		return
	end
	Body.eat(player, mushroom)
	if mushroom.poisonous then
		reveal(player, mushroom, `Poisonous! All your stats drop by {poison}.`, false, "poison")
	else
		reveal(player, mushroom, `Tasty! +{rarity.points} {Kinds[mushroom.kind].eatStat}.`, true, "eat")
	end
	finishTutorial(session)
end

function actions.sell(player, session, id)
	if not Stations.isNear(player, "Merchant") then
		say(player, "Take it to the merchant at camp to sell it.", "plain")
		return
	end
	local mushroom = takeFromBasket(session, id, "used")
	if not mushroom then
		return
	end
	session.profile = Profile.sell(session.profile, mushroom, session.ride)
	if mushroom.poisonous then
		reveal(player, mushroom, "Poisonous! The merchant throws it out and pays nothing.", false, "bad")
	else
		reveal(player, mushroom, `Sold for {Profile.priceOf(mushroom, session.ride)} coins.`, true, "coins")
	end
	finishTutorial(session)
end

function actions.brew(player, session, id)
	if brews[player] or pulls[player] or Fights.isOn(player) then
		return
	elseif Profile.equipment(session.profile, "cauldron") == 0 then
		say(player, "Buy a cauldron in the shop first. It stands in your garden.", "plain")
		return
	elseif not Stations.isInGarden(player) then
		say(player, "Take it to the cauldron in your garden to brew it.", "plain")
		return
	end
	if not Profile.canBrew(session.profile) then
		say(player, "You can't carry more potions. Drink one or give one away.", "bad")
		return
	end
	local mushroom = takeFromBasket(session, id, "used")
	if not mushroom then
		return
	end
	brews[player] = { mushroom = mushroom, startedAt = os.clock() }
	Body.pose(player, "stir")
	Remotes.Notice:FireClient(player, { kind = "brew", bars = Brew.bars(mushroom.rarity) })
end

-- Also called without times, for someone who never finished.
function actions.stir(player, session, stops)
	local brew = brews[player]
	if not brew then
		return
	end
	brews[player] = nil
	local mushroom = brew.mushroom
	local hits, most = Brew.hits(mushroom.rarity, stops, os.clock() - brew.startedAt), #Brew.bars(mushroom.rarity)
	session.profile = Profile.brew(session.profile, mushroom, player.UserId, HttpService:GenerateGUID(false), hits)
	if mushroom.poisonous then
		Body.pose(player, if hits == most then "cheer" else "none")
		local strength = Brew.strength(mushroom.rarity, hits)
		local praise = if hits == most then "Perfect brew!" else `{hits} of {most} hits.`
		reveal(
			player,
			mushroom,
			`{praise} You made a potion: +{Brew.gain(strength)} {Kinds[mushroom.kind].brewStat}.`,
			true,
			"brew"
		)
	else
		Body.pose(player, "none")
		reveal(player, mushroom, "It wasn't poisonous. You made plain soup.", false, "bad")
	end
	finishTutorial(session)
end

function actions.tutorial(_, session, event)
	-- The other steps follow from what the player does.
	if event == "opened" or event == "skipped" then
		session.profile = Profile.learnStep(session.profile, event)
	end
end

local function plantInBed(player: Player, session: PlayerSession, id: number, bed: number)
	local mushroom = session.basket[id]
	local profile = mushroom and Profile.plant(session.profile, bed, mushroom, os.time())
	if profile and takeFromBasket(session, id, "used") then
		session.profile = profile
		Body.pose(player, "pull")
		task.delay(0.6, Body.pose, player, "none")
		finishTutorial(session)
		Remotes.Notice:FireClient(player, { kind = "planted" })
	end
end

function actions.plant(player, session, id)
	if type(id) ~= "number" or not session.basket[id] then
		return
	end
	if not Stations.isInGarden(player) then
		say(player, "Take it to your garden to plant it.", "plain")
		return
	end
	local bed = Garden.freeBed(session.profile.garden)
	if not bed then
		say(player, "Every bed is taken. Buy a new one, or take someone out.", "bad")
		return
	end
	plantInBed(player, session, id, bed)
end

function actions.drop(_, session, id)
	takeFromBasket(session, id, "dropped")
end

function actions.drink(player, session, id)
	if type(id) ~= "string" then
		return
	end
	local before = session.profile.health
	local potion = Profile.findPotion(session.profile, id)
	local profile, boost, gained = Profile.drink(session.profile, id, player.UserId)
	if not potion or not profile then
		return
	end
	session.profile = profile
	Body.pose(player, "drink")
	if boost then
		session.boost = boost
		say(player, `+{boost.strength} {boost.stat} for a while.`, "good", "drink")
		return
	end
	local gain = if gained == 0 then `Your {potion.stat} is already full.` else `+{gained} {potion.stat} for good.`
	if before.status == "poisoned" and potion.brewer == player.UserId then
		say(player, `{gain} Your own potion can't cure poison.`, "plain", "drink")
	elseif before.status == "poisoned" and profile.health.status == "healthy" then
		say(player, `Cured! {gain}`, "good", "drink")
	else
		say(player, gain, "good", "drink")
	end
end

-- The other player, when they are playing and close enough to trade.
local function partner(player: Player, userId: any): (Player?, PlayerSession?)
	local other = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local session = other and playing(other)
	if not other or not session or other == player then
		return nil, nil
	end
	local mine, theirs = player.Character, other.Character
	if not mine or not theirs then
		return nil, nil
	end
	if (mine:GetPivot().Position - theirs:GetPivot().Position).Magnitude > Trade.DISTANCE then
		say(player, `Stand closer to {other.DisplayName}.`, "plain")
		return nil, nil
	end
	return other, session
end

function actions.give(player, session, id, userId)
	local friend, friendSession = partner(player, userId)
	if type(id) ~= "string" or not friend or not friendSession then
		return
	end
	local mine, theirs = Profile.give(session.profile, friendSession.profile, id)
	if not mine or not theirs then
		say(player, `{friend.DisplayName} can't carry more potions.`, "bad")
		return
	end
	session.profile, friendSession.profile = mine, theirs
	say(player, `You gave {friend.DisplayName} a potion.`, "good")
	say(friend, `{player.DisplayName} gave you a potion.`, "good")
	publish(friend, friendSession)
end

function actions.price(player, session, id, price)
	if type(id) ~= "string" or type(price) ~= "number" then
		return
	end
	local profile = Profile.setPrice(session.profile, id, price)
	if not profile then
		say(player, `Set a whole price from 1 to {Profile.MAX_PRICE} coins.`, "bad")
		return
	end
	session.profile = profile
end

function actions.buyPotion(player, session, sellerId, offer)
	if type(offer) ~= "table" or type(offer.id) ~= "string" or type(offer.price) ~= "number" then
		return
	end
	local seller, sellerSession = partner(player, sellerId)
	if not seller or not sellerSession then
		return
	end
	local theirs, mine = Profile.trade(sellerSession.profile, session.profile, offer.id, offer.price)
	if not theirs or not mine then
		say(player, "You can't buy that. Check your coins, your potion space and the price.", "bad")
	else
		sellerSession.profile, session.profile = theirs, mine
		say(player, `You bought a potion for {offer.price} coins.`, "good", "coins")
		say(seller, `{player.DisplayName} bought your potion for {offer.price} coins.`, "good", "coins")
		publish(seller, sellerSession)
	end
	showStall(player, seller)
end

function actions.buy(player, session, itemId)
	if type(itemId) ~= "string" or not Equipment[itemId] then
		return
	end
	if not Stations.isNear(player, "Shop") then
		say(player, "Go to the shop at camp to buy equipment.", "plain")
		return
	end
	local profile = Profile.buy(session.profile, itemId)
	if not profile and session.profile.levels[itemId] >= #Equipment[itemId].levels then
		say(player, "You already have the best one.", "plain")
		return
	elseif not profile then
		say(player, "You don't have enough coins for that.", "bad")
		return
	end
	session.profile = profile
	local item = Equipment[itemId]
	if itemId == "cauldron" then
		say(player, "The cauldron is in your garden. Brew poisonous mushrooms in it.", "good")
	elseif itemId == "musicBox" then
		say(player, "The Music Box is in your garden. Anyone can start a dance.", "good")
	else
		say(player, `{item.name} upgraded to level {profile.levels[itemId]}.`, "good")
	end
end

local MOUNT: { [string]: Riding.Event } = { broom = "mountBroom", boar = "mountBoar" }

function actions.ride(player, session, name)
	if Fights.isOn(player) then
		return
	end
	if session.riding ~= "walking" then
		getOff(session)
		return
	end
	local ride = Rides.find(name)
	if not ride then
		return
	end
	if not Profile.mayRide(session.profile, ride) then
		say(player, "You don't have that ride.", "plain")
		return
	end
	local status = Riding.next(session.riding, MOUNT[ride.kind])
	if status then
		session.riding, session.ride = status, ride
	end
end

function actions.roll(player, session): boolean?
	if not Stations.isNear(player, "Wheel") then
		say(player, "Go to the wheel in the middle of camp to spin.", "plain")
		return nil
	end
	if os.clock() < session.spinsAgainAt then
		return nil
	end
	local profile, ride, isNew = Profile.roll(session.profile, session.rollPolicy == "allowed", roll)
	if not profile or not ride then
		say(player, "You don't have a spin to use.", "plain")
		return nil
	end
	-- Settled and saved before the wheel turns, so leaving halfway loses nothing.
	session.profile = profile
	task.spawn(save, player, session)
	local opensIn = Rides.SPIN_SECONDS + Rides.OPEN_SECONDS
	session.spinsAgainAt = os.clock() + opensIn + 1
	Remotes.Notice:FireAllClients({
		kind = "spin",
		userId = player.UserId,
		landing = Rides.landing(ride.chest, roll),
		ride = ride.name,
	})
	task.delay(opensIn, function()
		if playing(player) ~= session then
			return
		end
		local chest = Chests[ride.chest]
		local name = `{ride.name} ({Rarities[ride.rarity].name})`
		if isNew then
			Body.pose(player, "cheer")
			say(player, `{chest.name} Chest: you got {name}!`, "good")
		else
			say(
				player,
				`{chest.name} Chest: you already have {name}, so you got {chest.coins} coins.`,
				"plain",
				"coins"
			)
		end
		publish(player, session)
	end)
	-- The prize shows when the chest opens, not before.
	return true
end

-- Lets me try purchases in Studio before the products exist.
function actions.testPurchase(player, session, product)
	if RunService:IsStudio() and type(product) == "string" and Products[product] and Products[product].id == 0 then
		session.profile =
			Profile.grant(session.profile, product, HttpService:GenerateGUID(false), session.rollPolicy ~= "restricted")
		say(player, "Studio test: granted for free.", "plain")
	end
end

-- Lets me try the garden upgrades and the gates in Studio.
function actions.testCoins(_, session)
	if RunService:IsStudio() then
		session.profile = table.clone(session.profile)
		session.profile.coins = math.min(session.profile.coins + 100_000, Profile.MAX_COINS)
		session.profile.points = { speed = 50, jump = 50, nose = 50 }
	end
end

-- Lets me try fights with strong stats in Studio.
function actions.testFight(_, session)
	if RunService:IsStudio() then
		session.profile = table.clone(session.profile)
		session.profile.fight = { attack = 60, defense = 60, health = 60 }
	end
end

-- Lets me try the secret mushroom in Studio without waiting for it.
function actions.testSecret()
	if RunService:IsStudio() then
		Field.growSecret()
	end
end

-- Lets me try the portal in Studio without waiting for a holiday.
function actions.testPortal(_, _, disguise)
	if RunService:IsStudio() then
		Portals.open(disguise)
	end
end

function actions.quizJoin(player)
	Quizzes.join(player)
end

function actions.quizAnswer(player, _, number, choice)
	Quizzes.answer(player, number, choice)
end

-- Lets me try the quiz in Studio without waiting for the daily one.
function actions.testQuiz()
	if RunService:IsStudio() then
		Quizzes.openTest()
	end
end

function actions.unlock(player, session, id)
	local gate = Zones.find(id)
	local character = player.Character
	if not gate or not character then
		return
	end
	local x, z = Zones.entrance(gate, Atlas.TRAILS)
	local at = character:GetPivot().Position
	if (at.X - x) ^ 2 + (at.Z - z) ^ 2 > GATE_REACH ^ 2 then
		return
	end
	local profile = Profile.openGate(session.profile, gate.id)
	if profile then
		session.profile = profile
		Field.stock(gate.name)
		task.spawn(save, player, session)
		Body.pose(player, "cheer")
		say(player, `{gate.name} is open for good!`, "good", "rare")
	elseif session.profile.zones[gate.id] then
		return
	elseif not Profile.canOpen(session.profile, gate) then
		say(player, `You need {gate.need} {gate.stat}. Eat good mushrooms to raise it.`, "bad")
	else
		say(player, `You need {gate.price - session.profile.coins} more coins.`, "bad")
	end
end

-- A quick way back from anywhere in the forest.
function actions.home(player, session)
	local place = Gardens.position(player)
	if not place or Portals.tripOf(player) or pulls[player] or brews[player] or Fights.isOn(player) then
		return
	end
	local wait = math.ceil(session.homeAgainAt - os.clock())
	if wait > 0 then
		say(player, `You can go home again in {wait} s.`, "plain")
		return
	end
	session.homeAgainAt = os.clock() + HOME_WAIT
	if session.riding ~= "walking" then
		getOff(session)
	end
	pcall(function()
		player:RequestStreamAroundAsync(place, 5)
	end)
	Travel.move(player, CFrame.new(place + Vector3.new(0, 4, 0)))
end

Remotes.Act.OnServerEvent:Connect(function(player, name, first, second)
	local session = playing(player)
	local action = if type(name) == "string" then actions[name] else nil
	if not session or not action or os.clock() - session.lastAction < ACTION_GAP then
		return
	end
	-- At the very start, only the garden works.
	if Tutorial.isInGarden(session.profile.tutorial) and name ~= "tutorial" then
		return
	end
	session.lastAction = os.clock()
	if not keepsPace(player, session) then
		return
	end
	local isLater = action(player, session, first, second)
	if not isLater then
		publish(player, session)
	end
end)

local function onGrabbed(player: Player, grip: Field.Grip): boolean
	local session = playing(player)
	if not session or pulls[player] or brews[player] or Fights.isOn(player) or not keepsPace(player, session) then
		return false
	end
	local isFirst = session.profile.tutorial == "find"
	local at = player.Character and player.Character:GetPivot().Position
	if not at or Zones.closedAt(session.profile.zones, at.X, at.Z, 0) then
		return false
	end
	if basketCount(session) >= basketSize(player, session) then
		say(player, "Your basket is full.", "bad")
		return false
	end
	local pull = Pull.new(grip.mushroom.rarity, roll, Profile.equipment(session.profile, "gloves"))
	pulls[player] = { grip = grip, pull = pull, startedAt = os.clock() }
	Body.pose(player, "pull")
	-- Nobody has to learn the timing game before anything else.
	if Tutorial.isInGarden(session.profile.tutorial) then
		if isFirst then
			Field.makeSafe(grip.mushroom)
		end
		task.delay(0.5, function()
			if playing(player) == session then
				actions.pull(player, session)
				publish(player, session)
			end
		end)
		return true
	end
	Remotes.Notice:FireClient(player, { kind = "pull", pull = pull })
	return true
end

-- Everyone hears about the secret mushroom, but never where it is.
local function onSecret(news: string, finder: Player?)
	Remotes.Notice:FireAllClients({
		kind = "secret",
		news = news,
		name = if finder then finder.DisplayName else nil,
	})
end

-- Nothing grows where nobody here can go.
local function canAnyoneReach(zone: string): boolean
	for _, session in sessions do
		if session.status == "playing" and Zones.mayEnter(session.profile.zones, zone) then
			return true
		end
	end
	-- Before the first player arrives, only the zones without a gate.
	return Zones.mayEnter({}, zone)
end

local PLACE_TALLIES = { tree = "pickedTree", high = "pickedHigh", cave = "pickedCave" }

function actions.pull(player, session, seconds)
	local held = pulls[player]
	if not held then
		return
	end
	pulls[player] = nil
	local mushroom = held.grip.mushroom
	Body.pose(player, "none")
	if not held.grip.pick() then
		say(player, "You walked away from it.", "plain")
		return
	end
	nextMushroomId += 1
	session.basket[nextMushroomId] = mushroom
	local profile = Profile.tally(Profile.pick(session.profile, mushroom), "picked")
	local placeTally = PLACE_TALLIES[held.grip.place]
	if placeTally then
		profile = Profile.tally(profile, placeTally)
	end
	session.profile = Profile.learnStep(profile, "picked")
	local name = Kinds[mushroom.kind].name
	if mushroom.rarity == Mushroom.SECRET then
		onSecret("found", player)
		task.spawn(save, player, session)
	end
	if seconds == nil then
		say(player, `You got the {name}!`, "good", "pull")
		return
	end
	local believable = Pull.isBelievable(seconds, os.clock() - held.startedAt)
	if not believable or not Pull.isCareful(held.pull, seconds) then
		say(player, `You tore the {name} out. No clue this time.`, "plain", "pull")
		return
	end
	session.profile = Profile.tally(session.profile, "careful")
	if mushroom.day ~= Field.today() then
		say(player, `Careful pull! You got the {name}.`, "good", "pull")
	else
		Body.pose(player, "cheer")
		local clue = Mushroom.clue(mushroom, roll)
		Remotes.Notice:FireClient(player, {
			kind = "clue",
			clue = clue,
			text = `Careful pull! {if clue.isWarning then "Watch out for" else "Don't worry about"} mushrooms with {Signs.phrase(
				clue.kind,
				clue.look
			)}.`,
			tone = "good",
			sound = "pull",
		})
	end
end

-- The way out of a lost fight. Nothing is lost.
local function standUp(player: Player, session: PlayerSession)
	local home = Gardens.position(player)
	if home then
		getOff(session)
		Travel.move(player, CFrame.new(home + Vector3.new(0, 4, 0)))
	end
end

-- A grown mushroom doesn't want to leave its bed. Beating it puts it in the basket.
local function takeOut(player: Player, session: PlayerSession, bed: number)
	local mushroom = Garden.mushroomIn(session.profile.garden, bed)
	local at = Gardens.bedPosition(player, bed)
	if not mushroom or not at or Fights.isOn(player) or pulls[player] or brews[player] then
		return
	elseif basketCount(session) >= basketSize(player, session) then
		say(player, "Your basket is full.", "bad")
		return
	end
	getOff(session)
	local name = Kinds[mushroom.kind].name
	-- It stays in the save until it is beaten, so leaving halfway loses nothing.
	Gardens.hideBed(player, bed, true)
	Fights.start(player, mushroom, at, session.profile.fight, function(isWon)
		if playing(player) ~= session then
			return
		end
		Gardens.hideBed(player, bed, false)
		local profile = if isWon then Profile.take(session.profile, bed) else nil
		if profile then
			session.profile = profile
			nextMushroomId += 1
			session.basket[nextMushroomId] = mushroom
			Body.pose(player, "cheer")
			say(player, `You beat the {name}! It's in your basket.`, "good", "rare")
		else
			standUp(player, session)
			say(player, `The {name} won. It stays in its bed.`, "bad")
		end
		publish(player, session)
	end)
	publish(player, session)
end

function actions.bonk(player): boolean?
	if Fights.isOn(player) then
		Body.pose(player, "bonk")
		Fights.bonk(player)
		return true
	end
	return nil
end

local function onGrown(rarity: number, zone: string, place: string)
	for player, session in sessions do
		if session.status == "playing" and Zones.mayEnter(session.profile.zones, zone) then
			Remotes.Notice:FireClient(player, { kind = "grown", rarity = rarity, zone = zone, place = place })
		end
	end
end

local function onChanged()
	Remotes.Notice:FireAllClients({ kind = "changed" })
	for player, session in sessions do
		if session.status == "playing" then
			publish(player, session)
		end
	end
end

local function spawnCharacter(player: Player)
	local session = playing(player)
	if not session then
		return
	end
	-- Forgets where they died, or the new character would be put back there.
	Travel.settle(player)
	player:LoadCharacterAsync()
	local humanoid = player.Character and player.Character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	Portals.place(player)
	Travel.settle(player)
	Body.addStall(player, showStall)
	Carry.give(player)
	publish(player, session)
	humanoid.Died:Once(function()
		Fights.flee(player)
		getOff(session)
		task.wait(Players.RespawnTime)
		spawnCharacter(player)
	end)
end

local function ownsBigBasket(player: Player): boolean
	if Passes.bigBasket == 0 then
		return false
	end
	local ok, owned = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Passes.bigBasket)
	end)
	return ok and owned
end

-- Players can still be loading or watching an ad when they join.
local function waitUntilConnected(player: Player)
	while player.Parent and player.Presence ~= Enum.PlayerPresence.Connected do
		task.wait(0.2)
	end
end

local function onJoin(player: Player)
	if sessions[player] then
		return
	end
	local session: PlayerSession = {
		status = "loading",
		token = HttpService:GenerateGUID(false),
		profile = Profile.new(),
		basket = {},
		boost = nil,
		hasBigBasket = false,
		riding = "walking",
		rollPolicy = "unknown",
		lastAction = 0,
		spinsAgainAt = 0,
		hasGarden = false,
		homeAgainAt = 0,
		sentNotebook = nil,
	}
	sessions[player] = session

	local result, loaded = Saves.load(player.UserId, session.token)
	if result ~= "loaded" then
		if send(session, "loadFailed") then
			warn(`Couldn't load player {player.UserId}: {loaded or "the save is in use"}`)
			player:Kick(
				if result == "busy"
					then "Your last server is still saving your progress. Please rejoin in a minute."
					else "Your progress couldn't be loaded. It's safe. Please rejoin in a minute."
			)
		end
		return
	end
	local owned = ownsBigBasket(player)
	session.rollPolicy = Receipts.rollPolicy(player)
	session.profile = loaded
	for _, one in loaded.basket do
		nextMushroomId += 1
		session.basket[nextMushroomId] = Mushroom.load(one) :: Mushroom.Mushroom
	end
	session.hasBigBasket = session.hasBigBasket or owned
	waitUntilConnected(player)
	if not send(session, "loaded") then
		-- They left while it loaded, so the next server shouldn't have to wait.
		Saves.finish(player.UserId, session.token)
		return
	end

	for id in session.profile.zones do
		local gate = Zones.find(id)
		if gate then
			Field.stock(gate.name)
		end
	end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	leaderstats.Parent = player
	Quizzes.send(player)
	session.hasGarden = Gardens.claim(player)
	if not session.hasGarden and Tutorial.isInGarden(session.profile.tutorial) then
		say(player, "Every garden here is taken. Join another server to get one.", "plain")
		session.profile = Profile.learnStep(session.profile, "skipped")
	end
	spawnCharacter(player)
end

local function onLeave(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local wasPlaying = session.status == "playing"
	-- Before the brew is forgotten.
	local final = progress(player, session)
	send(session, "left")
	sessions[player] = nil
	Portals.leave(player)
	Gardens.free(player)
	Quizzes.leave(player)
	Travel.forget(player)
	if pulls[player] then
		pulls[player].grip.release()
		pulls[player] = nil
	end
	brews[player] = nil
	Fights.flee(player)
	if wasPlaying then
		pendingSaves += 1
		Saves.finish(player.UserId, session.token, final)
		pendingSaves -= 1
	end
end

local hasMeshes = MeshMaker.setUp()
-- Looks must never stop the game from starting.
local isDressed, problem = pcall(Scenery.setUp, hasMeshes)
if not isDressed then
	warn(`The scenery is unfinished: {problem}`)
end
WheelStand.build()

Gardens.setUp({
	plant = function(player, bed)
		local session = playing(player)
		if not session then
			return
		end
		local first, count = math.huge, 0
		for id in session.basket do
			first, count = math.min(first, id), count + 1
		end
		if count == 0 then
			say(player, "Pick a mushroom first, then plant it here.", "plain")
			return
		elseif count > 1 and not Tutorial.isInGarden(session.profile.tutorial) then
			-- Which one to plant is the player's choice.
			Remotes.Notice:FireClient(player, { kind = "choosePlant" })
			return
		end
		plantInBed(player, session, first, bed)
		publish(player, session)
	end,
	takeOut = function(player, bed)
		local session = playing(player)
		if session then
			takeOut(player, session, bed)
		end
	end,
	water = function(helper, owner, bed)
		local session, theirs = playing(helper), playing(owner)
		local one = theirs and theirs.profile.garden.beds[bed]
		if not session or not theirs or not one or one.status ~= "sprouting" then
			return false
		end
		local percent = Profile.equipment(session.profile, "can")
		local profile = Profile.water(theirs.profile, bed, os.time(), percent)
		if not profile then
			return false
		end
		theirs.profile = profile
		Body.pose(helper, "water")
		if helper == owner then
			say(helper, `Watered: {percent}% less to wait.`, "good", "drink")
		else
			local thanked, coins = Profile.thank(session.profile, one.kind)
			session.profile = thanked
			say(helper, `You helped {owner.DisplayName}. +{coins} coins.`, "good", "coins")
			say(
				owner,
				`{helper.DisplayName} watered your {Kinds[one.kind].name}: {percent}% less to wait.`,
				"good",
				"drink"
			)
			publish(helper, session)
		end
		publish(owner, theirs)
		return true
	end,
	watered = function(player)
		say(player, "You already watered this one.", "plain")
	end,
	dance = function(player)
		if playing(player) then
			Body.pose(player, "dance")
		end
	end,
	buy = function(player, id)
		local session = playing(player)
		-- Dodging over a pad must not cost coins.
		if not session or Fights.isOn(player) then
			return
		end
		local profile = Profile.buyForGarden(session.profile, id)
		if profile then
			session.profile = profile
			Remotes.Notice:FireClient(player, { kind = "built" })
			publish(player, session)
		else
			local missing = (Garden.nextPrice(session.profile.garden, id) or 0) - session.profile.coins
			say(player, `You need {missing} more {if missing == 1 then "coin" else "coins"}.`, "bad")
		end
	end,
	collect = function(player)
		local session = playing(player)
		if not session then
			return
		end
		local profile, coins = Profile.collect(session.profile)
		if coins > 0 then
			session.profile = profile
			Remotes.Notice:FireClient(player, { kind = "collected", coins = coins })
			publish(player, session)
		end
	end,
})
Field.setUp(onGrown, onGrabbed, onChanged, onSecret, canAnyoneReach)

Portals.setUp(function()
	Remotes.Notice:FireAllClients({ kind = "portal" })
end, function(player)
	local session = playing(player)
	if session then
		session.profile = Profile.tally(session.profile, "portals")
	end
	return session ~= nil
end, function(player)
	local session = playing(player)
	if session then
		say(player, "The stones let you go. You're back in the forest.", "plain")
		pcall(function()
			player:RequestStreamAroundAsync(Workspace.Map.Camp.Spawn.Position, 5)
		end)
		Travel.move(player, Workspace.Map.Camp.Spawn.CFrame + Vector3.new(0, 5, 0))
		publish(player, session)
	end
end)

Quizzes.setUp(function(player, placing)
	local session = playing(player)
	if not session then
		return
	end
	local prize = Quiz.prize(placing)
	local profile = Profile.claimQuiz(session.profile, prize, placing.isWinner, os.time())
	if not profile then
		say(player, "You already had today's quiz prize. This one was for fun.", "plain")
		return
	end
	session.profile = profile
	if placing.isWinner then
		Body.pose(player, "cheer")
		say(player, `You won the quiz! +{prize.coins} coins and a free spin on the ride wheel.`, "good", "coins")
	elseif prize.rolls > 0 then
		Body.pose(player, "cheer")
		say(player, `You passed! +{prize.coins} coins and a free spin on the ride wheel.`, "good", "coins")
	elseif prize.coins > 0 then
		say(player, `{placing.correct} right: +{prize.coins} coins.`, "good", "coins")
	end
	publish(player, session)
	task.spawn(save, player, session)
end)

Receipts.setUp(function(userId)
	local player = Players:GetPlayerByUserId(userId)
	return if player then playing(player) else nil
end, function(userId, product)
	local player = Players:GetPlayerByUserId(userId)
	local session = player and playing(player)
	if player and session then
		local text = if product == "rideRoll"
			then "Thanks! Your spin is ready at the wheel in camp."
			else "Thanks! Your potion is ready."
		say(player, text, "good")
		publish(player, session)
	end
end, function(userId)
	local player = Players:GetPlayerByUserId(userId) :: Player
	return progress(player, sessions[player])
end)

local function refreshBoards()
	local here = {}
	for player, session in sessions do
		if session.status == "playing" then
			here[player.UserId] = session.profile
			Boards.write(player.UserId, session.profile)
		end
	end
	Boards.refresh(here)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local session = sessions[player]
	if session and purchased and passId ~= 0 and passId == Passes.bigBasket then
		session.hasBigBasket = true
		if session.status == "playing" then
			publish(player, session)
		end
	end
end)

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(onLeave, player)
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)

-- One error here would otherwise stop growth, timers and saving for everyone.
local function try(action: (...any) -> ...any, ...: any)
	local ok, trace = xpcall(action, debug.traceback, ...)
	if not ok then
		warn(`Skipped a step of the main loop: {trace}`)
	end
end

local function tickPulls()
	for player, held in table.clone(pulls) do
		if os.clock() - held.startedAt > Pull.LIMIT + Pull.LAG then
			pulls[player] = nil
			held.grip.release()
			Body.pose(player, "none")
		end
	end
end

-- Without a plot there is nothing to see or collect, so nothing grows either.
local function tickGarden(player: Player, session: PlayerSession)
	if not session.hasGarden then
		return
	end
	local isFirst = Tutorial.isInGarden(session.profile.tutorial)
	local profile, woken = Profile.tend(session.profile, os.time(), 1)
	session.profile = profile
	for _, one in woken do
		local name = Kinds[one.kind].name
		if isFirst then
			say(player, `Your {name} woke up!`, "good", "rare")
		else
			reveal(
				player,
				one,
				if one.poisonous
					then `Poisonous! {name} is a Stinker. It takes up a bed and earns nothing.`
					else `{name} woke up! +{Rarities[Kinds[one.kind].rarity].income} coins a minute.`,
				not one.poisonous,
				if one.poisonous then "poison" else "rare"
			)
		end
	end
	if #woken > 0 then
		publish(player, session)
	else
		showGarden(player, profile)
	end
	if profile.tutorial == "find" or (profile.tutorial == "plant" and basketCount(session) == 0) then
		local home = Gardens.position(player)
		if home then
			Field.growNear(home)
		end
	end
end

-- The hedge only exists on the player's own screen, so this stops someone who gets past it.
local function keepOut(player: Player, session: PlayerSession)
	local character = player.Character
	local at = character and character:GetPivot().Position
	local gate = at and Zones.closedAt(session.profile.zones, at.X, at.Z, 6)
	if not at or not gate then
		return
	end
	local away = Vector3.new(at.X - gate.x, 0, at.Z - gate.z)
	local side = if away.Magnitude > 1 then away.Unit else Vector3.xAxis
	local edge = Vector3.new(gate.x, 12, gate.z) + side * (gate.radius + 8)
	getOff(session)
	Travel.move(player, CFrame.new(edge))
	say(player, `The gate to {gate.name} is still closed.`, "plain")
	publish(player, session)
end

-- A brew that nobody finished counts as all misses.
local function tickBrews()
	for player, brew in table.clone(brews) do
		local session = playing(player)
		if session and os.clock() - brew.startedAt > Brew.longest(brew.mushroom.rarity) then
			actions.stir(player, session)
			publish(player, session)
		end
	end
end

local function tickPlayer(player: Player, session: PlayerSession)
	keepsPace(player, session)
	keepOut(player, session)
	tickGarden(player, session)
	local boost = session.boost
	if boost or session.profile.health.status == "poisoned" or Portals.tripOf(player) then
		local profile = table.clone(session.profile)
		profile.health = Health.tick(profile.health, 1)
		session.profile = profile
		if boost then
			boost.secondsLeft -= 1
			session.boost = if boost.secondsLeft > 0 then boost else nil
		end
		publish(player, session)
	end
end

-- Faster than the main loop, so a pad feels like it reacts at once.
task.spawn(function()
	while true do
		task.wait(0.2)
		try(Gardens.step)
	end
end)

task.spawn(function()
	while true do
		try(Fights.step, task.wait(0.1))
	end
end)

local seconds = 0
while true do
	task.wait(1)
	seconds += 1
	if seconds % BOARD_SECONDS == 5 then
		task.spawn(refreshBoards)
	end
	for _, tick in { Field.tick, Portals.tick, Quizzes.tick, tickPulls, tickBrews } do
		try(tick)
	end
	for player, session in table.clone(sessions) do
		if session.status == "playing" then
			try(tickPlayer, player, session)
			if seconds % AUTOSAVE_SECONDS == 0 then
				task.spawn(save, player, session)
			end
		end
	end
end
