local Brew = require("./Brew")
local Chests = require("./Chests")
local Equipment = require("./Equipment")
local Fight = require("./Fight")
local Garden = require("./Garden")
local Health = require("./Health")
local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Products = require("./Products")
local Quiz = require("./Quiz")
local Rarities = require("./Rarities")
local Rides = require("./Rides")
local Signs = require("./Signs")
local Tutorial = require("./Tutorial")
local Zones = require("./Zones")

export type Potion = {
	id: string,
	-- A fight stat, or a movement stat when it is from the market.
	stat: string,
	strength: number,
	-- Only for one from the market.
	seconds: number,
	brewer: number,
	-- What other players pay for it. 0 means it isn't for sale.
	price: number,
	-- Bought with Robux. It can't be passed on, and it can't cure poison.
	fromMarket: boolean,
	-- The kind of mushroom it was brewed from. Older saves don't have it.
	kind: number?,
}
export type Boost = { stat: Mushroom.Stat, strength: number, secondsLeft: number }
-- Whether the player has seen what a kind does.
export type Entry = { eaten: boolean, brewed: boolean }
export type Points = { [Mushroom.Stat]: number }
export type Profile = {
	coins: number,
	points: Points,
	-- Only potions raise these, and they are never lost.
	fight: Fight.Stats,
	levels: { [string]: number },
	potions: { Potion },
	health: Health.Health,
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
	-- The far zones that are open, by their id in Zones.
	zones: { [string]: boolean },
	-- Only as new as the last save. While playing, the basket is in the server's session.
	basket: { Mushroom.Saved },
}

local Profile = {}

-- Only counted for achievements. Saves use these names, so never rename one.
Profile.TALLIES = {
	"picked",
	"careful",
	"pickedTree",
	"pickedHigh",
	"pickedCave",
	"eaten",
	"poisoned",
	"deaths",
	"earned",
	"brewed",
	"soup",
	"cured",
	"given",
	"potionsSold",
	"portals",
	"quizzes",
	"quizWins",
	"helped",
}

Profile.MAX_POINTS = 100
Profile.MAX_COINS = 1_000_000_000
Profile.MAX_POTIONS = 10
Profile.MAX_PRICE = 100_000
Profile.SENSE_STUDS = 40
Profile.MIN_SENSE_STUDS = 10
Profile.MARKET_STRENGTH = 30
Profile.MARKET_SECONDS = 300
-- What a paid roll becomes for a player whose country bans paid random items.
Profile.COINS_FOR_ROLL = 1_500
Profile.MOST_RECEIPTS = 100
-- Dying from poison takes one part in this many of each stat.
Profile.DEATH_PART = 10

function Profile.new(): Profile
	return {
		coins = 0,
		points = { speed = 0, jump = 0, nose = 0 },
		fight = { attack = 0, defense = 0, health = 0 },
		levels = { basket = 0, boots = 0, lens = 0, gloves = 0, can = 0, musicBox = 0, cauldron = 0 },
		potions = {},
		health = Health.healthy(),
		notebook = {},
		rides = {},
		rolls = { free = 0, paid = 0 },
		receipts = {},
		tutorial = "find",
		quizDay = 0,
		tallies = {},
		awards = {},
		garden = Garden.new(),
		zones = {},
		basket = {},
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

local function learn(profile: Profile, kind: number, seen: "picked" | "eaten" | "brewed"): Profile
	local entry = profile.notebook[tostring(kind)]
	if entry and (seen == "picked" or entry[seen]) then
		return profile
	end
	local new: any = if entry then table.clone(entry) else { eaten = false, brewed = false }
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

function Profile.poisonFrom(profile: Profile, mushroom: Mushroom.Mushroom, ride: Rides.Ride?): number
	local guard = if ride then ride.guard else 0
	local strength = math.round(Rarities[mushroom.rarity].poison * (1 - guard / 100))
	return if profile.tutorial == "done" then strength else math.min(strength, Tutorial.MOST_POISON)
end

-- Beginners are safe from it until they finish the tutorial.
function Profile.wouldDie(profile: Profile, mushroom: Mushroom.Mushroom): boolean
	return mushroom.poisonous and profile.health.status == "poisoned" and profile.tutorial == "done"
end

-- A tenth of every stat is gone for good, and at least 1 of what there is.
local function die(profile: Profile): (Profile, Points)
	local left, lost = {}, {}
	for stat, value in profile.points do
		lost[stat] = math.ceil(value / Profile.DEATH_PART)
		left[stat] = value - lost[stat]
	end
	return with(profile, { points = left, health = Health.healthy() }), lost
end

-- Also returns the lost stats when it was deadly.
function Profile.eat(profile: Profile, mushroom: Mushroom.Mushroom, ride: Rides.Ride?): (Profile, Points?)
	local rarity = Rarities[mushroom.rarity]
	if Profile.wouldDie(profile, mushroom) then
		return die(Profile.tally(profile, "deaths"))
	elseif mushroom.poisonous then
		local health = Health.poison(profile.health, Profile.poisonFrom(profile, mushroom, ride))
		return with(Profile.tally(profile, "poisoned"), { health = health })
	end
	local points = table.clone(profile.points)
	local stat = Kinds[mushroom.kind].eatStat
	points[stat] = math.min(points[stat] + rarity.points, Profile.MAX_POINTS)
	return learn(with(Profile.tally(profile, "eaten"), { points = points }), mushroom.kind, "eaten")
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
		seconds = 0,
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

function Profile.plant(profile: Profile, bed: number, mushroom: Mushroom.Mushroom, now: number): Profile?
	local seconds = if profile.tutorial == "plant"
		then Garden.FIRST_SECONDS
		else Garden.sproutSeconds(profile.garden, mushroom.rarity)
	local garden = Garden.plant(profile.garden, bed, mushroom, now, seconds)
	return if garden then Profile.learnStep(with(profile, { garden = garden }), "planted") else nil
end

function Profile.water(profile: Profile, bed: number, now: number, percent: number): Profile?
	local garden = Garden.water(profile.garden, bed, now, percent)
	return if garden then with(profile, { garden = garden }) else nil
end

-- The profile to store, with what the player carries right now.
function Profile.withBasket(profile: Profile, carried: { Mushroom.Mushroom }): Profile
	local basket = {}
	for index, mushroom in carried do
		basket[index] = Mushroom.save(mushroom)
	end
	return with(profile, { basket = basket })
end

-- What a visitor gets for watering someone else's sprout: two minutes of what it will earn.
-- The same for a poisonous one, so the coins give nothing away.
function Profile.thank(profile: Profile, kind: number): (Profile, number)
	local coins = Rarities[Kinds[kind].rarity].income * 2
	local after = Profile.tally(profile, "helped")
	return with(after, { coins = math.min(after.coins + coins, Profile.MAX_COINS) }), coins
end

function Profile.take(profile: Profile, bed: number): Profile?
	local garden = Garden.take(profile.garden, bed)
	return if garden then with(profile, { garden = garden }) else nil
end

-- Lets the garden grow. Also returns the ones that just woke up.
function Profile.tend(profile: Profile, now: number, seconds: number): (Profile, { Garden.Woken })
	local garden, woken = Garden.tick(profile.garden, now, seconds)
	if garden == profile.garden then
		return profile, woken
	end
	local after = with(profile, { garden = garden })
	return if #woken > 0 then Profile.learnStep(after, "woke") else after, woken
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

function Profile.canOpen(profile: Profile, gate: Zones.Gate): boolean
	return profile.points[gate.stat] >= gate.need
end

-- A gate stays open for good, also when a stat drops later. The stat itself isn't used up.
function Profile.openGate(profile: Profile, id: string): Profile?
	local gate = Zones.find(id)
	if not gate or profile.zones[id] or not Profile.canOpen(profile, gate) or profile.coins < gate.price then
		return nil
	end
	local zones = table.clone(profile.zones)
	zones[id] = true
	return with(profile, { zones = zones, coins = profile.coins - gate.price })
end

function Profile.findPotion(profile: Profile, id: string): (Potion?, number?)
	for index, potion in profile.potions do
		if potion.id == id then
			return potion, index
		end
	end
	return nil, nil
end

-- A brewed potion adds to a fight stat for good, and the last result says how much.
-- One from the market boosts movement for a while instead.
function Profile.drink(profile: Profile, id: string, userId: number): (Profile?, Boost?, number?)
	local potion, index = Profile.findPotion(profile, id)
	if not potion then
		return nil, nil, nil
	end
	local potions = table.clone(profile.potions)
	table.remove(potions, index)
	if potion.fromMarket then
		local boost = { stat = potion.stat :: any, strength = potion.strength, secondsLeft = potion.seconds }
		return with(profile, { potions = potions }), boost, nil
	end
	local health = profile.health
	if potion.brewer ~= userId then
		health = Health.cure(health, potion.strength)
	end
	local isCured = profile.health.status == "poisoned" and health.status == "healthy"
	local after = if isCured then Profile.tally(profile, "cured") else profile
	local fight = table.clone(profile.fight) :: any
	local before = fight[potion.stat]
	fight[potion.stat] = math.min(before + Brew.gain(potion.strength), Fight.MOST_POINTS)
	return with(after, { potions = potions, health = health, fight = fight }), nil, fight[potion.stat] - before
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
	local potions = table.clone(profile.potions)
	table.insert(potions, {
		id = receipt,
		stat = stat,
		strength = Profile.MARKET_STRENGTH,
		seconds = Profile.MARKET_SECONDS,
		brewer = 0,
		price = 0,
		fromMarket = true,
	})
	return with(profile, { potions = potions, receipts = receipts })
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
		return if first.speed == second.speed then a < b else first.speed > second.speed
	end)
	return list
end

function Profile.rideSpeed(profile: Profile, ride: Rides.Ride): number
	local poison = if profile.health.status == "poisoned" then profile.health.strength else 0
	return ride.speed - poison * 0.2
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

-- Can go below 0 while poisoned, so a beginner feels it too.
function Profile.stat(profile: Profile, stat: Mushroom.Stat, boost: Boost?): number
	local value = profile.points[stat]
	if boost and boost.stat == stat then
		value += boost.strength
	end
	if profile.health.status == "poisoned" then
		value -= profile.health.strength
	end
	return value
end

-- How far away, in studs, the player can sense a mushroom.
function Profile.senseRange(profile: Profile, boost: Boost?, ride: Rides.Ride?): number
	local studs = Profile.SENSE_STUDS + Profile.stat(profile, "nose", boost)
	return math.max(studs, Profile.MIN_SENSE_STUDS) * (if ride then ride.smell else 1)
end

function Profile.walkSpeed(profile: Profile, boost: Boost?): number
	local speed = 16 + Profile.stat(profile, "speed", boost) * 0.12 + Profile.equipment(profile, "boots")
	return math.clamp(speed, 8, 36)
end

function Profile.jumpHeight(profile: Profile, boost: Boost?): number
	return math.clamp(7.2 + Profile.stat(profile, "jump", boost) * 0.08, 3, 20)
end

local function number(value: any, max: number): number
	assert(type(value) == "number" and value >= 0 and value < math.huge, "save has a bad number")
	return math.min(value, max)
end

-- Potions brewed before there were fights raised a movement stat.
local OLD_STATS = { speed = "attack", jump = "defense", nose = "health" }

local function potionStat(value: any, fromMarket: boolean): string
	if fromMarket then
		assert(table.find(Mushroom.STATS, value), "save has an unknown stat")
		return value
	end
	local new = OLD_STATS[value] or value
	assert(table.find(Fight.STATS, new), "save has an unknown stat")
	return new
end

-- Checks a saved profile. An error means it must not be used or saved over.
function Profile.read(raw: any): Profile
	local profile = Profile.new()
	if raw == nil then
		return profile
	end
	profile.coins = number(raw.coins, Profile.MAX_COINS)
	for _, name in Mushroom.STATS do
		local points = raw.points[name]
		if raw.points.witch then
			-- From when each role had its own stats. The better one stays.
			points = math.max(raw.points.witch[name], raw.points.forager[name])
		end
		profile.points[name] = number(points, Profile.MAX_POINTS)
	end
	for _, name in Fight.STATS do
		profile.fight[name] = number((raw.fight or {})[name] or 0, Fight.MOST_POINTS)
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
			seconds = number(potion.seconds, 3_600),
			-- Studio's test players have negative ids.
			brewer = assert(tonumber(potion.brewer), "save has a bad brewer"),
			price = number(potion.price, Profile.MAX_PRICE),
			fromMarket = potion.fromMarket == true,
			kind = if Kinds[potion.kind] then potion.kind else nil,
		})
	end
	if raw.health.status == "poisoned" then
		profile.health = {
			status = "poisoned",
			strength = number(raw.health.strength, 100),
			secondsLeft = number(raw.health.secondsLeft, Health.POISON_SECONDS),
		}
	end
	for key, entry in raw.notebook do
		if Kinds[tonumber(key)] then
			profile.notebook[key] = { eaten = entry.eaten == true, brewed = entry.brewed == true }
		end
	end
	-- A ride that no longer exists stays saved but hidden, so it comes back with its name.
	for name in raw.rides do
		profile.rides[name] = true
	end
	profile.rolls.free = number(raw.rolls.free, math.huge)
	profile.rolls.paid = number(raw.rolls.paid, math.huge)
	-- Choosing a role used to be a step.
	local step = if raw.tutorial == "role" then "read" else raw.tutorial
	assert(Tutorial.isStep(step), "save has an unknown tutorial step")
	profile.tutorial = step
	-- Saves from before the quiz don't have it.
	profile.quizDay = number(raw.quizDay or 0, math.huge)
	-- Saves from before the achievements don't have these, but do know how much was eaten and brewed.
	local tallies: any = raw.tallies or { eaten = raw.counts.forager, brewed = raw.counts.witch }
	for _, name in Profile.TALLIES do
		profile.tallies[name] = number(tallies[name] or 0, math.huge)
	end
	for id in raw.awards or {} do
		profile.awards[id] = true
	end
	profile.garden = Garden.read(raw.garden)
	for id in raw.zones or {} do
		profile.zones[id] = true
	end
	-- Saves from before the basket was kept have none.
	for _, one in raw.basket or {} do
		local mushroom = Mushroom.load(one)
		if mushroom then
			table.insert(profile.basket, Mushroom.save(mushroom))
		end
	end
	for _, receipt in raw.receipts do
		assert(type(receipt) == "string", "save has a bad receipt")
		table.insert(profile.receipts, receipt)
	end
	return profile
end

return Profile
