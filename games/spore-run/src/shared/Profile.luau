local Brew = require("./Brew")
local Chests = require("./Chests")
local Equipment = require("./Equipment")
local Fight = require("./Fight")
local Garden = require("./Garden")
local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Path = require("./Path")
local Products = require("./Products")
local Quiz = require("./Quiz")
local Rarities = require("./Rarities")
local Rides = require("./Rides")
local Signs = require("./Signs")
local Tutorial = require("./Tutorial")

export type Potion = {
	id: string,
	-- A fight stat, or "speed" when it is from the market.
	stat: string,
	strength: number,
	brewer: number,
	-- What other players pay for it. 0 means it isn't for sale.
	price: number,
	-- Bought with Robux. It can't be passed on.
	fromMarket: boolean,
	-- The kind of mushroom it was brewed from.
	kind: number?,
}
-- What a potion does for a while: "ward" makes debuffs weaker, "speed" is faster walking. One of each can run.
export type BoostName = "ward" | "speed"
export type Boost = { strength: number, secondsLeft: number }
export type Boosts = { [BoostName]: Boost }
-- Whether the player has seen what a kind does.
export type Entry = { grown: boolean, brewed: boolean }
export type Profile = {
	coins: number,
	-- Only potions raise these, and they are never lost.
	fight: Fight.Stats,
	levels: { [string]: number },
	potions: { Potion },
	-- Every kind picked so far, by its number as text.
	notebook: { [string]: Entry },
	-- The names of the rides won so far.
	rides: { [string]: boolean },
	rolls: { free: number, paid: number },
	-- Robux purchases already granted, so none is granted twice.
	receipts: { string },
	tutorial: Tutorial.Step,
	-- The UTC day of the last quiz prize, from Quiz.day().
	quizDay: number,
	-- How often each thing happened, by its name in Profile.TALLIES.
	tallies: { [string]: number },
	-- The achievements already paid out, by their id.
	awards: { [string]: boolean },
	garden: Garden.Garden,
	-- The farthest section that a mushroom was brought home from.
	farthest: number,
	-- When it was stored, from os.time(). The garden earned coins since then.
	savedAt: number,
	-- Only as new as the last save. While playing, the basket is in the server's session.
	basket: { Mushroom.Saved },
	-- Took something free as a tester. Never on a leaderboard again, also after the list of testers is empty.
	isTester: boolean,
}

local Profile = {}

-- Only counted for achievements. Saves use these names, so never rename one.
Profile.TALLIES = {
	"picked",
	"brought",
	"caught",
	"grown",
	"stinkers",
	"earned",
	"brewed",
	"soup",
	"given",
	"potionsSold",
	"portals",
	"quizzes",
	"quizWins",
	"helped",
}

Profile.MAX_COINS = 1e12
Profile.MAX_POTIONS = 10
Profile.MAX_PRICE = 10_000_000
Profile.WALK = 18
Profile.BOOST_SECONDS = 300
-- Extra walking speed from a market potion.
Profile.MARKET_SPEED = 6
-- What a paid roll becomes for a player whose country bans paid random items.
Profile.COINS_FOR_ROLL = 5_000
Profile.MOST_RECEIPTS = 100
-- What a tester gets with each press.
Profile.TESTER_COINS = 1_000_000
Profile.TESTER_ROLLS = 10
Profile.TESTER_STATS = 25

function Profile.new(): Profile
	return {
		coins = 0,
		fight = { attack = 0, defense = 0, health = 0 },
		levels = { boots = 0, charm = 0, basket = 0, lens = 0, cauldron = 0, can = 0, musicBox = 0 },
		potions = {},
		notebook = {},
		rides = {},
		rolls = { free = 0, paid = 0 },
		receipts = {},
		tutorial = "find",
		quizDay = 0,
		tallies = {},
		awards = {},
		garden = Garden.new(),
		farthest = 0,
		savedAt = 0,
		basket = {},
		isTester = false,
	}
end

local function with(profile: Profile, changes: { [string]: any }): Profile
	local copy: any = table.clone(profile)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

function Profile.tally(profile: Profile, name: string, by: number?): Profile
	assert(table.find(Profile.TALLIES, name), "unknown tally")
	local tallies = table.clone(profile.tallies)
	tallies[name] = (tallies[name] or 0) + (by or 1)
	return with(profile, { tallies = tallies })
end

local function learn(profile: Profile, kind: number, seen: "picked" | "grown" | "brewed"): Profile
	local entry = profile.notebook[tostring(kind)]
	if entry and (seen == "picked" or entry[seen]) then
		return profile
	end
	local new: any = if entry then table.clone(entry) else { grown = false, brewed = false }
	if seen ~= "picked" then
		new[seen] = true
	end
	local notebook = table.clone(profile.notebook)
	notebook[tostring(kind)] = new
	return with(profile, { notebook = notebook })
end

function Profile.pick(profile: Profile, mushroom: Mushroom.Mushroom): Profile
	return learn(profile, mushroom.kind, "picked")
end

-- Everything carried past the line at home.
function Profile.bring(profile: Profile, count: number, section: number): Profile
	return with(Profile.tally(profile, "brought", count), { farthest = math.max(profile.farthest, section) })
end

function Profile.priceOf(mushroom: Mushroom.Mushroom, ride: Rides.Ride?): number
	return math.round(Rarities[mushroom.rarity].price * (1 + (if ride then ride.sale else 0) / 100))
end

function Profile.sell(profile: Profile, mushroom: Mushroom.Mushroom, ride: Rides.Ride?): Profile
	if mushroom.poisonous then
		return profile
	end
	local price = Profile.priceOf(mushroom, ride)
	return with(Profile.tally(profile, "earned", price), { coins = math.min(profile.coins + price, Profile.MAX_COINS) })
end

function Profile.canBrew(profile: Profile): boolean
	return #profile.potions < Profile.MAX_POTIONS
end

-- Whoever starts a brew needs room for the potion. It is added even when that changed on the way.
function Profile.brew(profile: Profile, mushroom: Mushroom.Mushroom, userId: number, id: string, hits: number): Profile
	if not mushroom.poisonous then
		return Profile.tally(profile, "soup")
	end
	local brewed = Profile.tally(profile, "brewed")
	local potions = table.clone(profile.potions)
	table.insert(potions, {
		id = id,
		stat = Kinds[mushroom.kind].brewStat,
		strength = Brew.strength(mushroom.rarity, hits),
		brewer = userId,
		price = 0,
		fromMarket = false,
		kind = mushroom.kind,
	})
	return learn(with(brewed, { potions = potions }), mushroom.kind, "brewed")
end

function Profile.learnStep(profile: Profile, event: Tutorial.Event): Profile
	local step = Tutorial.next(profile.tutorial, event)
	if not step then
		return profile
	end
	local after = with(profile, { tutorial = step })
	if event == "woke" then
		after.garden = table.clone(profile.garden)
		after.garden.waiting += Tutorial.REWARD
	end
	return after
end

function Profile.plant(profile: Profile, pot: number, mushroom: Mushroom.Mushroom, now: number): Profile?
	local seconds = if profile.tutorial == "plant"
		then Garden.FIRST_SECONDS
		else Garden.sproutSeconds(profile.garden, mushroom.rarity)
	local garden = Garden.plant(profile.garden, pot, mushroom, now, seconds)
	return if garden then Profile.learnStep(with(profile, { garden = garden }), "planted") else nil
end

function Profile.water(profile: Profile, pot: number, now: number, percent: number): Profile?
	local garden = Garden.water(profile.garden, pot, now, percent)
	return if garden then with(profile, { garden = garden }) else nil
end

-- The profile to store, with what the player carries right now.
function Profile.toStore(profile: Profile, carried: { Mushroom.Mushroom }, now: number): Profile
	local basket = {}
	for index, mushroom in carried do
		basket[index] = Mushroom.save(mushroom)
	end
	return with(profile, { basket = basket, savedAt = now })
end

-- What a visitor gets for watering someone else's sprout: a minute of what it will earn.
-- The same for a toxic one, so the coins give nothing away.
function Profile.thank(profile: Profile, kind: number): (Profile, number)
	local coins = Rarities[Kinds[kind].rarity].income * 60
	local after = Profile.tally(profile, "helped")
	return with(after, { coins = math.min(after.coins + coins, Profile.MAX_COINS) }), coins
end

function Profile.take(profile: Profile, id: number): Profile?
	local garden = Garden.take(profile.garden, id)
	return if garden then with(profile, { garden = garden }) else nil
end

-- Lets the garden grow. Also returns the ones that just walked out of their pot.
function Profile.tend(profile: Profile, now: number, seconds: number): (Profile, { Garden.Woken })
	local garden, woken = Garden.tick(profile.garden, now, seconds)
	if garden == profile.garden then
		return profile, woken
	end
	local after = with(profile, { garden = garden })
	for _, one in woken do
		after = learn(Profile.tally(after, if one.poisonous then "stinkers" else "grown"), one.kind, "grown")
	end
	return if #woken > 0 then Profile.learnStep(after, "woke") else after, woken
end

-- What the garden did since the last save. Also returns the coins it earned.
function Profile.comeBack(profile: Profile, now: number): (Profile, number)
	if profile.savedAt == 0 then
		return profile, 0
	end
	local after = Profile.tend(profile, now, math.max(0, now - profile.savedAt))
	return after, math.floor(after.garden.waiting - profile.garden.waiting)
end

function Profile.collect(profile: Profile): (Profile, number)
	local garden, coins = Garden.collect(profile.garden)
	if coins == 0 then
		return profile, 0
	end
	local total = math.min(profile.coins + coins, Profile.MAX_COINS)
	return Profile.learnStep(with(profile, { garden = garden, coins = total }), "collected"), coins
end

function Profile.buyForGarden(profile: Profile, id: string): Profile?
	local price = Garden.nextPrice(profile.garden, id)
	if not price or profile.coins < price then
		return nil
	end
	local garden = Garden.upgrade(profile.garden, id)
	return Profile.learnStep(with(profile, { garden = garden, coins = profile.coins - price }), "bought")
end

function Profile.findPotion(profile: Profile, id: string): (Potion?, number?)
	for index, potion in profile.potions do
		if potion.id == id then
			return potion, index
		end
	end
	return nil, nil
end

-- A brewed potion makes debuffs weaker for a while and adds to a fight stat for good.
-- One from the market makes its drinker faster for a while.
function Profile.drink(profile: Profile, id: string): (Profile?, BoostName?, Boost?)
	local potion, index = Profile.findPotion(profile, id)
	if not potion then
		return nil, nil, nil
	end
	local potions = table.clone(profile.potions)
	table.remove(potions, index)
	local boost = { strength = potion.strength, secondsLeft = Profile.BOOST_SECONDS }
	if potion.fromMarket then
		return with(profile, { potions = potions }), "speed", boost
	end
	local fight = table.clone(profile.fight) :: any
	fight[potion.stat] = math.min(fight[potion.stat] + Brew.gain(potion.strength), Fight.MOST_POINTS)
	return with(profile, { potions = potions, fight = fight }), "ward", boost
end

-- What is left of the running potions after some seconds.
function Profile.tickBoosts(boosts: Boosts, seconds: number): Boosts
	local left: Boosts = {}
	for name, boost in boosts do
		if boost.secondsLeft > seconds then
			left[name] = { strength = boost.strength, secondsLeft = boost.secondsLeft - seconds }
		end
	end
	return left
end

local function priced(potion: Potion, price: number): Potion
	local copy = table.clone(potion)
	copy.price = price
	return copy
end

local function pass(from: Profile, to: Profile, id: string): (Profile?, Profile?)
	local potion, index = Profile.findPotion(from, id)
	if not potion or potion.fromMarket or not Profile.canBrew(to) then
		return nil, nil
	end
	local left, right = table.clone(from.potions), table.clone(to.potions)
	table.remove(left, index)
	table.insert(right, priced(potion, 0))
	return with(from, { potions = left }), with(to, { potions = right })
end

function Profile.give(from: Profile, to: Profile, id: string): (Profile?, Profile?)
	local left, right = pass(from, to, id)
	return if left then Profile.tally(left, "given") else nil, right
end

function Profile.setPrice(profile: Profile, id: string, price: number): Profile?
	local potion, index = Profile.findPotion(profile, id)
	if not potion or not index or potion.fromMarket or price % 1 ~= 0 or price < 0 or price > Profile.MAX_PRICE then
		return nil
	end
	local potions = table.clone(profile.potions)
	potions[index] = priced(potion, price)
	return with(profile, { potions = potions })
end

-- The buyer says which price they saw, so it can't change while they decide.
function Profile.trade(seller: Profile, buyer: Profile, id: string, price: number): (Profile?, Profile?)
	local potion = Profile.findPotion(seller, id)
	if not potion or potion.price == 0 or potion.price ~= price or buyer.coins < price then
		return nil, nil
	end
	local left, right = pass(seller, buyer, id)
	if not left or not right then
		return nil, nil
	end
	return with(Profile.tally(left, "potionsSold"), { coins = math.min(left.coins + price, Profile.MAX_COINS) }),
		with(right, { coins = right.coins - price })
end

local function withMarketPotion(profile: Profile, id: string, stat: string): Profile
	local potions = table.clone(profile.potions)
	table.insert(potions, {
		id = id,
		stat = stat,
		strength = Profile.MARKET_SPEED,
		brewer = 0,
		price = 0,
		fromMarket = true,
	})
	return with(profile, { potions = potions })
end

-- Grants a Robux purchase once. A repeated receipt returns the same profile.
function Profile.grant(profile: Profile, product: string, receipt: string, mayRoll: boolean): Profile
	if table.find(profile.receipts, receipt) then
		return profile
	end
	local receipts = table.clone(profile.receipts)
	table.insert(receipts, receipt)
	if #receipts > Profile.MOST_RECEIPTS then
		table.remove(receipts, 1)
	end
	local stat = Products[product].stat
	if not stat and not mayRoll then
		local coins = math.min(profile.coins + Profile.COINS_FOR_ROLL, Profile.MAX_COINS)
		return with(profile, { coins = coins, receipts = receipts })
	elseif not stat then
		local rolls = { free = profile.rolls.free, paid = profile.rolls.paid + 1 }
		return with(profile, { rolls = rolls, receipts = receipts })
	end
	-- Paid for, so it is added even when there is no room left.
	return with(withMarketPotion(profile, receipt, stat), { receipts = receipts })
end

-- Something free for a tester. Returns nil when there is no room, or no such thing.
-- It isn't a purchase, so it stays out of the receipts.
function Profile.giveTester(profile: Profile, what: string, id: string): Profile?
	local after = with(profile, { isTester = true })
	if what == "coins" then
		return with(after, { coins = math.min(profile.coins + Profile.TESTER_COINS, Profile.MAX_COINS) })
	elseif what == "rolls" then
		return with(after, { rolls = { free = profile.rolls.free + Profile.TESTER_ROLLS, paid = profile.rolls.paid } })
	elseif what == "stats" then
		local fight = table.clone(profile.fight) :: any
		for _, name in Fight.STATS do
			fight[name] = math.min(fight[name] + Profile.TESTER_STATS, Fight.MOST_POINTS)
		end
		return with(after, { fight = fight })
	elseif what == "rides" then
		local rides = table.clone(profile.rides)
		for _, name in Rides.names() do
			rides[name] = true
		end
		return with(after, { rides = rides })
	elseif what == "quiz" then
		-- So the prize can be tried more than once a day.
		return with(after, { quizDay = 0 })
	elseif what == "potion" and Profile.canBrew(profile) then
		return withMarketPotion(after, id, Products.speedPotion.stat :: string)
	end
	return nil
end

-- One quiz prize a day, so changing servers can't pay twice. Returns nil when today's was already given.
function Profile.claimQuiz(profile: Profile, prize: Quiz.Prize, isWinner: boolean, now: number): Profile?
	local today = Quiz.day(now)
	if profile.quizDay >= today then
		return nil
	end
	local played = Profile.tally(profile, "quizzes")
	return with(if isWinner then Profile.tally(played, "quizWins") else played, {
		coins = math.min(profile.coins + prize.coins, Profile.MAX_COINS),
		rolls = { free = profile.rolls.free + prize.rolls, paid = profile.rolls.paid },
		quizDay = today,
	})
end

-- Uses a free roll first. Players who may not buy random items can only use free ones.
function Profile.roll(profile: Profile, mayUsePaid: boolean, roll: Signs.Roll): (Profile?, Rides.Ride?, boolean?)
	local rolls = table.clone(profile.rolls)
	if rolls.free > 0 then
		rolls.free -= 1
	elseif rolls.paid > 0 and mayUsePaid then
		rolls.paid -= 1
	else
		return nil, nil, nil
	end
	local chest = Rides.rollChest(roll)
	local ride = Rides.rollRide(chest, roll)
	if profile.rides[ride.name] then
		local coins = math.min(profile.coins + Chests[chest].coins, Profile.MAX_COINS)
		return with(profile, { rolls = rolls, coins = coins }), ride, false
	end
	local rides = table.clone(profile.rides)
	rides[ride.name] = true
	return with(profile, { rolls = rolls, rides = rides }), ride, true
end

function Profile.mayRide(profile: Profile, ride: Rides.Ride): boolean
	return profile.rides[ride.name] == true
end

-- Best first.
function Profile.ridesOf(profile: Profile): { string }
	local list = {}
	for name in profile.rides do
		if Rides.find(name) then
			table.insert(list, name)
		end
	end
	table.sort(list, function(a, b)
		local first, second = Rides.find(a) :: Rides.Ride, Rides.find(b) :: Rides.Ride
		if first.chest ~= second.chest then
			return first.chest > second.chest
		end
		return if first.boost == second.boost then a < b else first.boost > second.boost
	end)
	return list
end

function Profile.buy(profile: Profile, itemId: string): Profile?
	local item = Equipment[itemId]
	local level = item and item.levels[profile.levels[itemId] + 1]
	if not level or profile.coins < level.price then
		return nil
	end
	local levels = table.clone(profile.levels)
	levels[itemId] += 1
	return with(profile, { coins = profile.coins - level.price, levels = levels })
end

function Profile.equipment(profile: Profile, itemId: string): number
	local item, level = Equipment[itemId], profile.levels[itemId]
	return if level == 0 then item.start else item.levels[level].value
end

-- Before the section takes its part.
function Profile.walkSpeed(profile: Profile, boosts: Boosts, ride: Rides.Ride?): number
	local speed = Profile.WALK + Profile.equipment(profile, "boots")
	if boosts.speed then
		speed += boosts.speed.strength
	end
	return speed * (1 + (if ride then ride.boost else 0) / 100)
end

-- How much of a debuff this player feels, from 0 to 1.
function Profile.debuffStrength(profile: Profile, boosts: Boosts, ride: Rides.Ride?): number
	return Path.strength({
		Profile.equipment(profile, "charm"),
		if boosts.ward then boosts.ward.strength else 0,
		if ride then ride.guard else 0,
	})
end

local function number(value: any, max: number): number
	assert(type(value) == "number" and value >= 0 and value < math.huge, "save has a bad number")
	return math.min(value, max)
end

local function potionStat(value: any, fromMarket: boolean): string
	assert(if fromMarket then value == "speed" else table.find(Fight.STATS, value), "save has an unknown stat")
	return value
end

-- Checks a saved profile. An error means it must not be used or saved over.
function Profile.read(raw: any): Profile
	local profile = Profile.new()
	if raw == nil then
		return profile
	end
	profile.coins = number(raw.coins, Profile.MAX_COINS)
	for _, name in Fight.STATS do
		profile.fight[name] = number(raw.fight[name] or 0, Fight.MOST_POINTS)
	end
	for itemId, item in Equipment do
		profile.levels[itemId] = number(raw.levels[itemId] or 0, #item.levels)
	end
	for _, potion in raw.potions do
		assert(type(potion.id) == "string", "save has a potion without an id")
		table.insert(profile.potions, {
			id = potion.id,
			stat = potionStat(potion.stat, potion.fromMarket == true),
			strength = number(potion.strength, 100),
			-- Studio's test players have negative ids.
			brewer = assert(tonumber(potion.brewer), "save has a bad brewer"),
			price = number(potion.price, Profile.MAX_PRICE),
			fromMarket = potion.fromMarket == true,
			kind = if Kinds[potion.kind] then potion.kind else nil,
		})
	end
	for key, entry in raw.notebook do
		if Kinds[tonumber(key)] then
			profile.notebook[key] = { grown = entry.grown == true, brewed = entry.brewed == true }
		end
	end
	-- A ride that no longer exists stays saved but hidden, so it comes back with its name.
	for name in raw.rides do
		profile.rides[name] = true
	end
	profile.rolls.free = number(raw.rolls.free, math.huge)
	profile.rolls.paid = number(raw.rolls.paid, math.huge)
	assert(Tutorial.isStep(raw.tutorial), "save has an unknown tutorial step")
	profile.tutorial = raw.tutorial
	profile.quizDay = number(raw.quizDay, math.huge)
	for _, name in Profile.TALLIES do
		profile.tallies[name] = number(raw.tallies[name] or 0, math.huge)
	end
	for id in raw.awards do
		profile.awards[id] = true
	end
	profile.garden = Garden.read(raw.garden)
	profile.farthest = number(raw.farthest, #Path.SECTIONS)
	profile.savedAt = number(raw.savedAt, 1e12)
	for _, one in raw.basket do
		local mushroom = Mushroom.load(one)
		if mushroom then
			table.insert(profile.basket, Mushroom.save(mushroom))
		end
	end
	profile.isTester = raw.isTester == true
	for _, receipt in raw.receipts do
		assert(type(receipt) == "string", "save has a bad receipt")
		table.insert(profile.receipts, receipt)
	end
	return profile
end

return Profile
