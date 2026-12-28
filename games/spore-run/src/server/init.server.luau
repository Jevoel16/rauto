local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Awards = require(ReplicatedStorage.Shared.Awards)
local Brew = require(ReplicatedStorage.Shared.Brew)
local Equipment = require(ReplicatedStorage.Shared.Equipment)
local Extras = require(ReplicatedStorage.Shared.Extras)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Garden = require(ReplicatedStorage.Shared.Garden)
local Hunt = require(ReplicatedStorage.Shared.Hunt)
local Chests = require(ReplicatedStorage.Shared.Chests)
local Keeper = require(ReplicatedStorage.Shared.Keeper)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local Passes = require(ReplicatedStorage.Shared.Passes)
local Path = require(ReplicatedStorage.Shared.Path)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Products = require(ReplicatedStorage.Shared.Products)
local Quiz = require(ReplicatedStorage.Shared.Quiz)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Rides = require(ReplicatedStorage.Shared.Rides)
local Riding = require(ReplicatedStorage.Shared.Riding)
local Session = require(ReplicatedStorage.Shared.Session)
local Signs = require(ReplicatedStorage.Shared.Signs)
local Stations = require(ReplicatedStorage.Shared.Stations)
local Trade = require(ReplicatedStorage.Shared.Trade)
local Tutorial = require(ReplicatedStorage.Shared.Tutorial)
local shorten = require(ReplicatedStorage.Shared.shorten)

local Badges = require(script.Badges)
local Barriers = require(script.Barriers)
local Boards = require(script.Boards)
local Body = require(script.Body)
local Carry = require(script.Carry)
local Credits = require(script.Credits)
local Field = require(script.Field)
local Fights = require(script.Fights)
local Gardens = require(script.Gardens)
local Keepers = require(script.Keepers)
local MeshMaker = require(script.MeshMaker)
local Mountains = require(script.Mountains)
local Portals = require(script.Portals)
local Quizzes = require(script.Quizzes)
local Receipts = require(script.Receipts)
local Saves = require(script.Saves)
local Scenery = require(script.Scenery)
local Testers = require(script.Testers)
local Travel = require(script.Travel)
local WheelStand = require(script.WheelStand)

local Remotes = ReplicatedStorage.Remotes

local AUTOSAVE_SECONDS = 60
local BOARD_SECONDS = 90
local ACTION_GAP = 0.15
local HOME_WAIT = 15

type PlayerSession = {
	status: Session.Status,
	-- Proves to the data store that the save belongs to this session.
	token: string,
	profile: Profile.Profile,
	basket: { [number]: Mushroom.Mushroom },
	-- Picked on the path and not brought home yet, with the section they grew in. A keeper takes these.
	fresh: { [number]: number },
	boosts: Profile.Boosts,
	section: Body.Section?,
	stunnedUntil: number,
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
-- What isn't home yet stays out, or leaving would be a way past the keepers.
local function progress(player: Player, session: PlayerSession): Profile.Profile
	local carried = {}
	for id, mushroom in session.basket do
		if not session.fresh[id] then
			table.insert(carried, mushroom)
		end
	end
	-- Leaving in the middle of a brew gives the mushroom back.
	if brews[player] then
		table.insert(carried, brews[player].mushroom)
	end
	return Profile.toStore(session.profile, carried, os.time())
end

local function save(player: Player, session: PlayerSession)
	local result = Saves.autosave(player.UserId, session.token, progress(player, session))
	if result == "lost" and playing(player) == session then
		player:Kick("Your progress was opened on another server. Please rejoin.")
	end
end

local function basketSize(session: PlayerSession): number
	return Profile.equipment(session.profile, "basket")
		+ (if session.hasBigBasket then Passes.bigBasketSlots else 0)
		+ (if session.ride then session.ride.slots else 0)
end

-- False for someone who teleported or moves too fast. They are put back where they were.
local function keepsPace(player: Player, session: PlayerSession): boolean
	return Travel.check(player, Profile.walkSpeed(session.profile, session.boosts, session.ride) + Path.WIND)
end

local function refreshBody(player: Player, session: PlayerSession)
	local isStunned = os.clock() < session.stunnedUntil
	Body.update(player, session.profile, session.boosts, session.ride, session.section, isStunned)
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
	Badges.give(player, session.profile.awards)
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
	local profile = session.profile
	local basket = {}
	for id, mushroom in session.basket do
		local view: any = Mushroom.describe(mushroom, Profile.equipment(profile, "lens"), Field.today())
		view.id = id
		view.isFresh = session.fresh[id] ~= nil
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
			own = potion.brewer == player.UserId,
			fromMarket = potion.fromMarket,
			-- The recipe is the brewer's to share.
			kind = if potion.brewer == player.UserId then potion.kind else nil,
		}
	end
	-- Never whether one is toxic.
	local pots = {}
	for index, pot in profile.garden.pots do
		pots[index] = if pot.status == "empty"
			then { status = "empty" }
			else {
				status = pot.status,
				kind = pot.kind,
				wakesAt = if pot.status == "sprouting" then pot.wakesAt else 0,
				seconds = if pot.status == "sprouting" then pot.seconds else 1,
			}
	end
	local walkers = {}
	for index, walker in profile.garden.yard do
		walkers[index] = { id = walker.id, kind = walker.kind, isToxic = walker.poisonous }
	end
	Remotes.State:FireClient(player, {
		coins = profile.coins,
		speed = math.floor(Profile.walkSpeed(profile, session.boosts, session.ride) + 0.5),
		levels = profile.levels,
		basket = basket,
		basketSize = basketSize(session),
		trip = Portals.view(player),
		pace = {
			boots = Profile.equipment(profile, "boots"),
			potion = if session.boosts.speed then session.boosts.speed.strength else 0,
			ride = if session.ride then session.ride.boost else 0,
			debuffs = Profile.debuffStrength(profile, session.boosts, session.ride),
		},
		potions = potions,
		boosts = session.boosts,
		fight = profile.fight,
		pots = pots,
		yard = { count = #profile.garden.yard, room = Garden.room(profile.garden), walkers = walkers },
		gardenLevels = profile.garden.levels,
		income = Garden.income(profile.garden),
		hasCauldron = Profile.equipment(profile, "cauldron") > 0,
		tutorial = profile.tutorial,
		secondsToChange = Field.secondsToChange(),
		hasBigBasket = session.hasBigBasket,
		rides = Profile.ridesOf(profile),
		ride = if session.ride then session.ride.name else nil,
		rolls = profile.rolls,
		riding = session.riding,
		awards = Awards.progress(profile),
		hasGarden = session.hasGarden,
		hasFreePot = session.hasGarden and Garden.freePot(profile.garden) ~= nil,
		mayBuyRolls = session.rollPolicy == "allowed",
		isTester = Testers.has(player.UserId),
		notebook = if session.sentNotebook ~= profile.notebook then profile.notebook else nil,
	})
	session.sentNotebook = profile.notebook
	showGarden(player, profile)
	Body.setSelling(player, #forSale(profile) > 0)
	refreshBody(player, session)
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
	session.basket[id], session.fresh[id] = nil, nil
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

local function roll(most: number): number
	return random:NextInteger(1, most)
end

-- An action returns true when it sends the new state itself, later.
local actions: { [string]: (Player, PlayerSession, any, any) -> boolean? } = {}

function actions.sell(player, session, id)
	if not Stations.isNear(player, "Merchant") then
		say(player, "Take it to the merchant at home to sell it.", "plain")
		return
	end
	local mushroom = takeFromBasket(session, id, "used")
	if not mushroom then
		return
	end
	session.profile = Profile.sell(session.profile, mushroom, session.ride)
	if mushroom.poisonous then
		reveal(player, mushroom, "Toxic! The merchant throws it out and pays nothing.", false, "bad")
	else
		reveal(
			player,
			mushroom,
			`Tasty! Sold for {shorten(Profile.priceOf(mushroom, session.ride))} coins.`,
			true,
			"coins"
		)
	end
end

function actions.brew(player, session, id)
	if brews[player] or Fights.isOn(player) then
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
		reveal(player, mushroom, `{praise} You made a potion: debuffs {strength}% weaker for a while.`, true, "brew")
	else
		Body.pose(player, "none")
		reveal(player, mushroom, "It wasn't toxic. You made plain soup.", false, "bad")
	end
end

function actions.tutorial(_, session, event)
	-- The other steps follow from what the player does.
	if event == "skipped" then
		session.profile = Profile.learnStep(session.profile, event)
	end
end

local function plantInPot(player: Player, session: PlayerSession, id: number, pot: number)
	local mushroom = session.basket[id]
	local profile = mushroom and Profile.plant(session.profile, pot, mushroom, os.time())
	if profile and takeFromBasket(session, id, "used") then
		session.profile = profile
		Body.pose(player, "pull")
		task.delay(0.6, Body.pose, player, "none")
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
	local pot = Garden.freePot(session.profile.garden)
	if not pot then
		say(player, "Every pot is taken. Wait for one to wake up, or buy a new pot.", "bad")
		return
	end
	plantInPot(player, session, id, pot)
end

function actions.drop(_, session, id)
	takeFromBasket(session, id, "dropped")
end

function actions.drink(player, session, id)
	if type(id) ~= "string" then
		return
	end
	local potion = Profile.findPotion(session.profile, id)
	local profile, name, boost = Profile.drink(session.profile, id)
	if not potion or not profile or not name or not boost then
		return
	end
	local before = session.profile.fight
	session.profile = profile
	session.boosts = table.clone(session.boosts)
	session.boosts[name] = boost
	Body.pose(player, "drink")
	local minutes = boost.secondsLeft // 60
	if name == "speed" then
		say(player, `+{boost.strength} speed for {minutes} minutes.`, "good", "drink")
		return
	end
	local text = `Debuffs are {boost.strength}% weaker for {minutes} minutes.`
	local gained = profile.fight[potion.stat :: any] - before[potion.stat :: any]
	if Extras.fights and gained > 0 then
		text ..= ` +{gained} {potion.stat} in fights, for good.`
	end
	say(player, text, "good", "drink")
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
		say(player, `You bought a potion for {shorten(offer.price)} coins.`, "good", "coins")
		say(seller, `{player.DisplayName} bought your potion for {shorten(offer.price)} coins.`, "good", "coins")
		publish(seller, sellerSession)
	end
	showStall(player, seller)
end

function actions.buy(player, session, itemId)
	if type(itemId) ~= "string" or not Equipment[itemId] then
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
		say(player, "The cauldron is in your garden. Brew toxic mushrooms in it.", "good")
	elseif itemId == "musicBox" then
		say(player, "The Music Box is in your garden. Anyone can start a dance.", "good")
	else
		say(player, `{item.name} upgraded to level {profile.levels[itemId]}.`, "good")
	end
end

local MOUNT: { [string]: Riding.Event } = { broom = "mountBroom", boar = "mountBoar" }

function actions.ride(player, session, name)
	if not Extras.rides or Fights.isOn(player) or os.clock() < session.stunnedUntil then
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

-- count: one of Rides.BUNDLES. isFast: at double speed.
function actions.roll(player, session, count, isFast): boolean?
	if not table.find(Rides.BUNDLES, count) then
		return nil
	end
	if not Extras.rides or not Stations.isNear(player, "Wheel") then
		say(player, "Go to the wheel behind the gardens to spin.", "plain")
		return nil
	end
	if os.clock() < session.spinsAgainAt then
		return nil
	end
	local mayUsePaid = session.rollPolicy == "allowed"
	local rolls = session.profile.rolls
	if rolls.free + (if mayUsePaid then rolls.paid else 0) < count then
		say(player, if count == 1 then "You don't have a spin to use." else `You need {count} spins for that.`, "plain")
		return nil
	end
	local profile = session.profile
	local rides, prizes, newCount, coins = {}, {}, 0, 0
	for index = 1, count do
		local after, ride, isNew = Profile.roll(profile, mayUsePaid, roll)
		assert(after and ride, "the spins were counted before")
		profile, rides[index] = after, ride
		prizes[index] = { name = ride.name, isNew = isNew }
		if isNew then
			newCount += 1
		else
			coins += Chests[ride.chest].coins
		end
	end
	local best = Rides.best(rides)
	-- Settled and saved before the wheel turns, so leaving halfway loses nothing.
	session.profile = profile
	task.spawn(save, player, session)
	local opensIn = (Rides.SPIN_SECONDS + Rides.OPEN_SECONDS) / (if isFast == true then Rides.FAST else 1)
	session.spinsAgainAt = os.clock() + opensIn + 1
	-- Only their own screen turns the wheel, so nobody sees someone else's chest.
	Remotes.Notice:FireClient(player, {
		kind = "spin",
		landing = Rides.landing(best.chest, roll),
		ride = best.name,
		prizes = prizes,
		isFast = isFast == true,
	})
	task.delay(opensIn, function()
		if playing(player) ~= session then
			return
		end
		local chest = Chests[best.chest]
		local name = `{best.name} ({Rarities[best.rarity].name})`
		if count > 1 then
			Body.pose(player, if newCount > 0 then "cheer" else "none")
			local what = if newCount == 1 then "1 new ride" else `{newCount} new rides`
			say(player, `{count} spins: {what} and {shorten(coins)} coins. The best was {name}.`, "good")
		elseif newCount > 0 then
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

-- Free things to try out, also in the real game. Only for the accounts in Testers.
function actions.tester(player, session, what)
	if not Testers.has(player.UserId) or type(what) ~= "string" then
		return
	end
	if what == "basket" then
		-- Lasts until they leave. Nobody loses a pass they paid for by this.
		session.hasBigBasket = not session.hasBigBasket
		say(player, if session.hasBigBasket then "Big Basket is on." else "Big Basket is off.", "good")
	elseif what == "portal" then
		if Extras.portals and not Portals.isFull() then
			say(player, "A portal is opening somewhere on the path.", "good")
			task.spawn(Portals.open)
		else
			say(player, "There are already as many portals as can be open.", "plain")
		end
	elseif what == "quiz" then
		if Extras.quiz and Quizzes.openTest() then
			session.profile = Profile.giveTester(session.profile, what, "") or session.profile
			say(player, "The quiz starts in 30 seconds. Tap Quiz to join.", "good")
		else
			say(player, "A quiz is on already, or the daily one starts soon.", "plain")
		end
	else
		local profile = Profile.giveTester(session.profile, what, HttpService:GenerateGUID(false))
		if profile then
			session.profile = profile
			say(player, "Here you go!", "good", "coins")
		else
			say(player, "There is no room for more potions.", "plain")
		end
	end
end

-- Lets me try purchases in Studio before the products exist.
function actions.testPurchase(player, session, product)
	if RunService:IsStudio() and type(product) == "string" and Products[product] and Products[product].id == 0 then
		session.profile =
			Profile.grant(session.profile, product, HttpService:GenerateGUID(false), session.rollPolicy ~= "restricted")
		say(player, "Studio test: granted for free.", "plain")
	end
end

-- Lets me try the upgrades in Studio.
function actions.testCoins(_, session)
	if RunService:IsStudio() then
		session.profile = table.clone(session.profile)
		session.profile.coins = math.min(session.profile.coins + 10_000_000, Profile.MAX_COINS)
	end
end

-- Lets me try fights with strong stats in Studio.
function actions.testFight(_, session)
	if RunService:IsStudio() then
		session.profile = table.clone(session.profile)
		session.profile.fight = { attack = 60, defense = 60, health = 60 }
	end
end

-- Plants one of every rarity in Studio, awake after a second.
function actions.testYard(_, session)
	if not RunService:IsStudio() then
		return
	end
	for rarity = 1, #Rarities do
		local pot = Garden.freePot(session.profile.garden)
		local garden = pot
			and Garden.plant(session.profile.garden, pot, {
				status = "held",
				kind = Mushroom.pickKind(rarity, function(most)
					return math.random(most)
				end),
				rarity = rarity,
				looks = { cap = "round", spots = "none", gills = "pale", smell = "sweet" },
				warnings = {},
				poisonous = false,
				day = Field.today(),
			}, os.time(), 1)
		if garden then
			session.profile = table.clone(session.profile)
			session.profile.garden = garden
		end
	end
end

-- Lets me try the secret mushroom in Studio without waiting for it.
function actions.testSecret()
	if RunService:IsStudio() then
		Field.growSecret()
	end
end

-- Lets me try a portal in Studio without waiting for the full hour, also with less time in it.
function actions.testPortal(_, _, disguise, seconds)
	if RunService:IsStudio() and Extras.portals then
		task.spawn(Portals.open, disguise, seconds)
	end
end

function actions.quizJoin(player)
	if Extras.quiz then
		Quizzes.join(player)
	end
end

function actions.quizAnswer(player, _, number, choice)
	Quizzes.answer(player, number, choice)
end

-- Lets me try the quiz in Studio without waiting for the daily one.
function actions.testQuiz()
	if RunService:IsStudio() and Extras.quiz then
		Quizzes.openTest()
	end
end

-- A quick way back. Not with something in the basket that a keeper still wants.
function actions.home(player, session)
	if Portals.isAway(player) then
		Portals.goHome(player)
		return
	end
	local place = Gardens.position(player)
	if not place or brews[player] or Fights.isOn(player) then
		return
	end
	if next(session.fresh) then
		say(player, "Carry it home on foot. It isn't yours until you cross the line.", "plain")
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
	if Tutorial.isOn(session.profile.tutorial) and name ~= "tutorial" then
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

-- Everyone hears about the secret mushroom, but never where it is.
local function onSecret(news: string, finder: Player?)
	Remotes.Notice:FireAllClients({
		kind = "secret",
		news = news,
		name = if finder then finder.DisplayName else nil,
	})
end

-- Nothing in a secret world is theirs yet. The portal knows how much they can carry home.
local function pickInWorld(player: Player, session: PlayerSession, mushroom: Mushroom.Mushroom): boolean
	if not Portals.found(player, mushroom) then
		return false
	end
	session.profile = Profile.tally(Profile.pick(session.profile, mushroom), "picked")
	Body.pose(player, "pull")
	task.delay(0.4, Body.pose, player, "none")
	local view = Portals.view(player)
	if not view.isOver then
		say(player, `{Kinds[mushroom.kind].name}! That's {view.found} of {view.most}.`, "good", "rare")
	end
	publish(player, session)
	return true
end

-- Everything on the path has a keeper. Only in a secret world and for the very first one is a pick just a pick.
local function onPick(player: Player, mushroom: Mushroom.Mushroom, section: number): boolean
	local session = playing(player)
	if not session or brews[player] or Fights.isOn(player) or os.clock() < session.stunnedUntil then
		return false
	elseif not keepsPace(player, session) then
		return false
	elseif section == 0 then
		return pickInWorld(player, session, mushroom)
	elseif basketCount(session) >= basketSize(session) then
		say(player, "Your basket is full.", "bad")
		return false
	end
	local isFirst = session.profile.tutorial == "find"
	if isFirst then
		Field.makeSafe(mushroom)
	end
	nextMushroomId += 1
	session.basket[nextMushroomId] = mushroom
	session.profile = Profile.learnStep(Profile.tally(Profile.pick(session.profile, mushroom), "picked"), "picked")
	Body.pose(player, "pull")
	task.delay(0.4, Body.pose, player, "none")
	if mushroom.rarity == Mushroom.SECRET then
		onSecret("found", player)
	end
	if section > 0 and not isFirst then
		session.fresh[nextMushroomId] = section
		Keepers.rob(player, section)
		Remotes.Notice:FireClient(player, { kind = "run", mushroom = mushroom.kind })
	else
		say(player, `You got the {Kinds[mushroom.kind].name}!`, "good", "pull")
	end
	publish(player, session)
	return true
end

-- Everything that isn't home yet is gone. Only the secret one hides again. Returns how many there were.
local function loseFresh(session: PlayerSession): number
	local count = 0
	for id in table.clone(session.fresh) do
		local mushroom = session.basket[id]
		if mushroom and mushroom.rarity == Mushroom.SECRET then
			session.basket[id], session.fresh[id] = nil, nil
			Field.hideAgain(mushroom)
		else
			takeFromBasket(session, id, "lost")
		end
		count += 1
	end
	return count
end

-- Knocked over by a keeper or by the boss of a secret world.
local function knockOver(player: Player, session: PlayerSession, from: Vector3, count: number)
	getOff(session)
	session.stunnedUntil = os.clock() + Keeper.STUN_SECONDS
	session.profile = Profile.tally(session.profile, "caught")
	-- The knock moves them faster than they can walk.
	Travel.settle(player)
	Remotes.Notice:FireClient(player, { kind = "caught", from = from, count = count })
	publish(player, session)
	task.delay(Keeper.STUN_SECONDS + 0.05, function()
		if playing(player) == session then
			refreshBody(player, session)
		end
	end)
end

local function onCaught(player: Player, from: Vector3)
	local session = playing(player)
	if session then
		knockOver(player, session, from, loseFresh(session))
	end
end

-- Home: what they carried is theirs now.
local function bringHome(player: Player, session: PlayerSession)
	local count, farthest = 0, 0
	for _, section in session.fresh do
		count, farthest = count + 1, math.max(farthest, section)
	end
	session.fresh = {}
	session.profile = Profile.bring(session.profile, count, farthest)
	Body.pose(player, "cheer")
	Remotes.Notice:FireClient(player, { kind = "brought", count = count })
	publish(player, session)
end

-- Which section everyone is in. Often, so a debuff starts at the line.
local function trackSections()
	for player, session in sessions do
		local character = player.Character
		if session.status ~= "playing" or not character then
			continue
		end
		local at = character:GetPivot().Position
		local index = Path.sectionAt(at.X, at.Z)
		if (if session.section then session.section.index else nil) ~= index then
			session.section = if index then { index = index, since = os.clock() } else nil
			refreshBody(player, session)
		end
		if Path.isHome(at.X, at.Z) and next(session.fresh) then
			bringHome(player, session)
		end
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

-- Puts one from the yard in the basket. When fights are on, it has to be beaten first.
local function takeOut(player: Player, session: PlayerSession, id: number)
	local mushroom = Garden.mushroomOf(session.profile.garden, id)
	local at = Gardens.walkerPosition(player, id)
	if not mushroom or not at or Fights.isOn(player) or brews[player] then
		return
	elseif basketCount(session) >= basketSize(session) then
		say(player, "Your basket is full.", "bad")
		return
	end
	local name = Kinds[mushroom.kind].name
	local function finish(isWon: boolean)
		if playing(player) ~= session then
			return
		end
		local profile = if isWon then Profile.take(session.profile, id) else nil
		if profile then
			Gardens.hide(player, id, false)
		else
			-- Back in the yard once it is done jumping for joy.
			task.delay(if Extras.fights then Fight.END_SECONDS else 0, Gardens.hide, player, id, false)
		end
		if profile then
			session.profile = profile
			nextMushroomId += 1
			session.basket[nextMushroomId] = mushroom
			say(player, `{name} is in your basket.`, "good", "rare")
		else
			standUp(player, session)
			say(player, `The {name} won. It stays in your garden.`, "bad")
		end
		publish(player, session)
	end
	if not Extras.fights then
		finish(true)
		return
	end
	getOff(session)
	-- It stays in the save until it is beaten, so leaving halfway loses nothing.
	Gardens.hide(player, id, true)
	Fights.start(player, mushroom, at, session.profile.fight, function(isWon)
		if isWon then
			Body.pose(player, "cheer")
		end
		finish(isWon)
	end)
	publish(player, session)
end

function actions.takeOut(player, session, id)
	if type(id) ~= "number" then
		return
	elseif not Stations.isInGarden(player) then
		say(player, "Stand in your garden to take one out.", "plain")
		return
	end
	takeOut(player, session, id)
end

function actions.bonk(player): boolean?
	if Fights.isOn(player) then
		Body.pose(player, "bonk")
		Fights.bonk(player)
		return true
	end
	return nil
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
		-- Or a reset would be the fastest way home.
		loseFresh(session)
		Keepers.forget(player)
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
		fresh = {},
		boosts = {},
		section = nil,
		stunnedUntil = 0,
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
	local earned
	session.profile, earned = Profile.comeBack(loaded, os.time())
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

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	leaderstats.Parent = player
	if Extras.quiz then
		Quizzes.send(player)
	end
	session.hasGarden = Gardens.claim(player)
	if not session.hasGarden and Tutorial.isOn(session.profile.tutorial) then
		say(player, "Every garden here is taken. Join another server to get one.", "plain")
		session.profile = Profile.learnStep(session.profile, "skipped")
	end
	-- Also what they reached before a badge existed.
	Badges.give(player, session.profile.awards)
	spawnCharacter(player)
	if earned > 0 then
		say(player, `Welcome back! Your garden earned {shorten(earned)} coins while you were away.`, "good", "coins")
	end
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
	Keepers.forget(player)
	brews[player] = nil
	Badges.forget(player)
	Fights.flee(player)
	loseFresh(session)
	if wasPlaying then
		pendingSaves += 1
		Saves.finish(player.UserId, session.token, final)
		pendingSaves -= 1
	end
end

Barriers.setUp()
local hasMeshes = MeshMaker.setUp()
-- Looks must never stop the game from starting.
local isDressed, problem = pcall(Scenery.setUp, hasMeshes)
if not isDressed then
	warn(`The scenery is unfinished: {problem}`)
end
Credits.build()
-- On its own, so nobody waits for the land before they can play.
task.spawn(Mountains.build)
if Extras.rides then
	WheelStand.build()
end

local function builtText(garden: Garden.Garden, id: string): string
	local have, most = Garden.progress(garden.levels, id)
	if id == "yard" then
		return `Bigger yard! Room for {have} mushrooms. The most is {most}.`
	elseif id == "pots" then
		return `New pot! You have {have} of {most}.`
	elseif id == "water" then
		local less = math.round((1 - Garden.waterShare(garden)) * 100)
		return `Pots take {less}% less time now. That's {have} of {most}.`
	end
	return `Decoration {have} of {most}: {Garden.DECOR[have]}.`
end

Gardens.setUp({
	plant = function(player, pot)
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
		elseif count > 1 and not Tutorial.isOn(session.profile.tutorial) then
			-- Which one to plant is the player's choice.
			Remotes.Notice:FireClient(player, { kind = "choosePlant" })
			return
		end
		plantInPot(player, session, first, pot)
		publish(player, session)
	end,
	water = function(helper, owner, pot)
		local session, theirs = playing(helper), playing(owner)
		local one = theirs and theirs.profile.garden.pots[pot]
		if not session or not theirs or not one or one.status ~= "sprouting" then
			return false
		end
		local percent = Garden.waterPercent(Profile.equipment(session.profile, "can"), helper == owner)
		local profile = Profile.water(theirs.profile, pot, os.time(), percent)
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
			say(
				helper,
				`You helped {owner.DisplayName}: {percent}% less to wait. +{shorten(coins)} coins.`,
				"good",
				"coins"
			)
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
	stopDance = function(player)
		-- Any other pose, such as stirring, goes on.
		if Body.poseOf(player) == "dance" then
			Body.pose(player, "none")
		end
	end,
	buy = function(player, id, isQuiet)
		local session = playing(player)
		-- Dodging over a pad must not cost coins.
		if not session or Fights.isOn(player) then
			return false
		end
		local profile = Profile.buyForGarden(session.profile, id)
		if profile then
			session.profile = profile
			Remotes.Notice:FireClient(player, { kind = "built" })
			say(player, builtText(profile.garden, id), "good")
			publish(player, session)
			return true
		elseif not isQuiet then
			local missing = (Garden.nextPrice(session.profile.garden, id) or 0) - session.profile.coins
			say(player, `You need {shorten(missing)} more {if missing == 1 then "coin" else "coins"}.`, "bad")
		end
		return false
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
Keepers.setUp(onCaught)
Field.setUp(onPick, onChanged, onSecret, function()
	Remotes.Notice:FireAllClients({ kind = "rain" })
end, function(line, rarity)
	Remotes.Notice:FireAllClients({ kind = "rare", text = line, rarity = rarity })
end)

local function tellPortal(news: string, player: Player?, details: { [string]: any })
	details.kind, details.news = "portal", news
	details.name = if player then player.DisplayName else nil
	Remotes.Notice:FireAllClients(details)
end

local function onHuntEnded(player: Player, status: Hunt.Status, found: { Mushroom.Mushroom }, most: number)
	local session = playing(player)
	if not session then
		return
	end
	tellPortal(status, player, { userId = player.UserId, found = #found, most = most })
	if Hunt.keeps(status) then
		for _, mushroom in found do
			nextMushroomId += 1
			session.basket[nextMushroomId] = mushroom
		end
	end
	if status == "complete" then
		Body.pose(player, "cheer")
	end
	publish(player, session)
end

if Extras.portals then
	Portals.setUp({
		-- Nobody's device is told where, or a cheater could read it.
		opened = function()
			tellPortal("opened", nil, {})
		end,
		entered = function(player)
			local session = playing(player)
			if not session or brews[player] or Tutorial.isOn(session.profile.tutorial) then
				return nil
			elseif next(session.fresh) then
				-- Whoever runs from a keeper can't slip out through a door.
				say(player, "Bring your mushroom home first. The portal waits.", "plain")
				return nil
			end
			-- First, because a ride can have its own basket slots.
			getOff(session)
			local most = Hunt.most(basketSize(session) - basketCount(session))
			if most == 0 then
				say(player, "Your basket is full. Make room first, the portal waits.", "bad")
				publish(player, session)
				return nil
			end
			session.profile = Profile.tally(session.profile, "portals")
			tellPortal("entered", player, { userId = player.UserId, most = most })
			return most
		end,
		ended = onHuntEnded,
		caught = function(player, from, count)
			local session = playing(player)
			if session then
				knockOver(player, session, from, count)
			end
		end,
		speed = function(player)
			local session = playing(player)
			return if session then Profile.walkSpeed(session.profile, session.boosts) else Profile.WALK
		end,
		bringHome = function(player)
			local session = playing(player)
			local home = Gardens.position(player) or Workspace.Map.Camp.Spawn.Position
			if session then
				pcall(function()
					player:RequestStreamAroundAsync(home, 5)
				end)
				Travel.move(player, CFrame.new(home + Vector3.new(0, 4, 0)))
				publish(player, session)
			end
		end,
	})
end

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
	local spins = if prize.rolls == 1 then "1 wheel spin" else `{prize.rolls} wheel spins`
	if placing.isWinner then
		Body.pose(player, "cheer")
		say(player, `You won the quiz! +{prize.coins} coins and {spins}.`, "good", "coins")
	elseif prize.rolls > 0 then
		Body.pose(player, "cheer")
		say(player, `{placing.correct} right: +{prize.coins} coins and {spins}.`, "good", "coins")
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
			then "Thanks! Your spin is ready at the wheel."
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

-- Without a plot there is nothing to see or collect, so nothing grows either.
local function tickGarden(player: Player, session: PlayerSession)
	if not session.hasGarden then
		return
	end
	local isFirst = Tutorial.isOn(session.profile.tutorial)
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
					then `Toxic! {name} is a Stinker and earns nothing. Take it out and brew it.`
					else `Tasty! {name} walked out of its pot. +{shorten(Rarities[Kinds[one.kind].rarity].income)} a second.`,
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
	tickGarden(player, session)
	-- The cold grows every second.
	if session.section then
		refreshBody(player, session)
	end
	if next(session.boosts) then
		session.boosts = Profile.tickBoosts(session.boosts, 1)
		publish(player, session)
	elseif Portals.isAway(player) then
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
		local delta = task.wait(0.1)
		try(Fights.step, delta)
		try(trackSections)
		try(Keepers.step, delta)
		if Extras.portals then
			try(Portals.step, delta)
		end
	end
end)

local ticks = { Field.tick, tickBrews }
if Extras.portals then
	table.insert(ticks, Portals.tick)
end
if Extras.quiz then
	table.insert(ticks, Quizzes.tick)
end

local seconds = 0
while true do
	task.wait(1)
	seconds += 1
	if seconds % BOARD_SECONDS == 5 then
		task.spawn(refreshBoards)
	end
	for _, tick in ticks do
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
