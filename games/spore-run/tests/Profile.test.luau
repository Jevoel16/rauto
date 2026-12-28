local Garden = require("../src/shared/Garden")
local Kinds = require("../src/shared/Kinds")
local Path = require("../src/shared/Path")
local Profile = require("../src/shared/Profile")
local Rarities = require("../src/shared/Rarities")
local Rides = require("../src/shared/Rides")

local ME, FRIEND = 1, 2
local LOOKS = { cap = "flat", spots = "small", gills = "dark", smell = "sour" }

local function kindOf(rarity: number): number
	for number, kind in Kinds do
		if kind.rarity == rarity then
			return number
		end
	end
	error("no such rarity")
end
local function mushroom(poisonous: boolean, rarity: number): any
	return {
		status = "held",
		kind = kindOf(rarity),
		rarity = rarity,
		looks = LOOKS,
		warnings = if poisonous then { "cap", "gills" } else {},
		poisonous = poisonous,
		day = 1,
	}
end

local new = Profile.new()
new.tutorial = "done"
local STAT = Kinds[kindOf(3)].brewStat

-- Selling.
assert(Profile.sell(new, mushroom(false, 2)).coins == Rarities[2].price, "a tasty one sells")
assert(Profile.sell(new, mushroom(true, 2)) == new, "nobody pays for a toxic one")

-- Brewing and drinking.
local brewer = Profile.brew(new, mushroom(true, 3), ME, "a", 4)
assert(#brewer.potions == 1 and brewer.potions[1].strength == 38, "a perfect brew is half as strong again")
assert(brewer.notebook[tostring(kindOf(3))].brewed, "and is written down")
local soup = Profile.brew(new, mushroom(false, 3), ME, "a", 4)
assert(#soup.potions == 0 and soup.tallies.soup == 1, "a tasty one becomes soup")
local drunk, name, boost = Profile.drink(brewer, "a")
assert(drunk and boost and name == "ward" and boost.strength == 38, "it protects for a while")
assert(#drunk.potions == 0 and drunk.fight[STAT] == 8, "and adds to a fight stat for good")
assert(Profile.drink(new, "a") == nil, "can't drink what isn't there")
local strongest = table.clone(brewer)
strongest.fight = { attack = 99, defense = 99, health = 99 }
assert((Profile.drink(strongest, "a") :: any).fight[STAT] == 100, "fight stats stop at 100")

-- Speed and protection.
local walk = Profile.walkSpeed(new, {})
assert(walk == Path.SECTIONS[1].speed, "a new player is just fast enough for the first section")
assert(Profile.walkSpeed(new, { speed = { strength = 6, secondsLeft = 1 } }) == walk + 6, "a market potion helps")
local booted = table.clone(new)
booted.levels = table.clone(new.levels)
booted.levels.boots, booted.levels.charm = 10, 4
local LAST = #Path.SECTIONS
assert(Profile.walkSpeed(booted, {}) == Path.SECTIONS[LAST - 2].speed, "the best boots reach the third to last section")
local run = Profile.walkSpeed(booted, {})
assert(run < Path.SECTIONS[LAST].speed * Path.HEAD_START, "but not the last one")
local ridden = Profile.walkSpeed(booted, {}, Rides.find("The First Boar"))
assert(ridden > Path.SECTIONS[LAST].speed * Path.HEAD_START, "for that it takes a good ride")
assert(Profile.debuffStrength(new, {}) == 1, "no protection")
assert(math.abs(Profile.debuffStrength(booted, {}) - 0.6) < 1e-9, "a charm takes its part")
local warded = Profile.debuffStrength(booted, { ward = { strength = 50, secondsLeft = 9 } })
assert(math.abs(warded - 0.3) < 1e-9, "and a potion half of the rest")
local best = assert(Rides.find("The First Boar"))
assert(
	Profile.walkSpeed(new, {}, best) > walk and Profile.walkSpeed(new, {}, best) <= walk * 1.25,
	"a ride helps a bit"
)
assert(Profile.debuffStrength(new, {}, best) < 1, "the best rides protect")
assert(Profile.priceOf(mushroom(false, 1), best) == math.round(Rarities[1].price * 1.4), "and sell for more")

local left =
	Profile.tickBoosts({ ward = { strength = 5, secondsLeft = 3 }, speed = { strength = 6, secondsLeft = 1 } }, 1)
assert(left.ward.secondsLeft == 2 and left.speed == nil, "potions run out one by one")

-- Trading.
local helper = Profile.brew(new, mushroom(true, 3), FRIEND, "a", 4)
local gave, got = Profile.give(helper, new, "a")
assert(gave and got and #gave.potions == 0 and #got.potions == 1, "gives a potion away")
assert(gave.tallies.given == 1 and got.tallies.given == nil, "counts gifts for the giver")
assert(got.potions[1].kind == kindOf(3), "a potion remembers its mushroom")
local stocked = new
for index = 1, Profile.MAX_POTIONS do
	stocked = Profile.brew(stocked, mushroom(true, 1), ME, `s{index}`, 1)
end
assert(not Profile.canBrew(stocked) and Profile.give(helper, stocked, "a") == nil, "no room for more")
assert(Profile.setPrice(helper, "b", 50) == nil, "can't price a potion you don't have")
for _, bad in { -1, 0.5, 0 / 0, 1e9 } do
	assert(Profile.setPrice(helper, "a", bad) == nil, "rejects a bad price")
end
local selling = assert(Profile.setPrice(helper, "a", 50), "sets a price")
local buyer = table.clone(new)
buyer.coins = 60
local paid, bought = Profile.trade(selling, buyer, "a", 50)
assert(paid and bought and paid.coins == 50 and bought.coins == 10, "the seller gets the coins")
assert(#paid.potions == 0 and bought.potions[1].price == 0, "the buyer gets the potion, not for sale")
assert(paid.tallies.potionsSold == 1 and paid.tallies.given == nil, "a sale isn't a gift")
assert(Profile.trade(selling, buyer, "a", 1) == nil, "rejects a price that changed")
assert(Profile.trade(helper, buyer, "a", 0) == nil, "can't take a potion that isn't for sale")
assert(Profile.trade(selling, new, "a", 50) == nil, "rejects a buyer without enough coins")

-- Robux.
local market = Profile.grant(new, "speedPotion", "r1", true)
assert(#market.potions == 1 and market.potions[1].stat == "speed", "grants the market potion")
assert(Profile.grant(market, "speedPotion", "r1", true) == market, "never grants a receipt twice")
assert(Profile.setPrice(market, "r1", 5) == nil and Profile.give(market, new, "r1") == nil, "it can't be passed on")
assert(select(2, Profile.drink(market, "r1")) == "speed", "it makes you faster")
assert(#Profile.grant(stocked, "speedPotion", "r2", true).potions == Profile.MAX_POTIONS + 1, "it always arrives")
local paidRoll = Profile.grant(new, "rideRoll", "r3", true)
assert(paidRoll.rolls.paid == 1, "grants a roll")
local function rolls(value: number)
	return function()
		return value
	end
end
assert(Profile.roll(new, true, rolls(1)) == nil, "can't spin without a spin")
assert(Profile.roll(paidRoll, false, rolls(1)) == nil, "a restricted player can't use a paid spin")
local rolled, won, isNew = Profile.roll(paidRoll, true, rolls(1))
assert(rolled and won and won.name == "Twig Sweeper" and isNew and rolled.rides["Twig Sweeper"], "wins a ride")
assert(Profile.mayRide(rolled, won) and not Profile.mayRide(new, won), "only a won ride can be used")
local repeated, _, newAgain = Profile.roll(Profile.grant(rolled, "rideRoll", "r4", true), true, rolls(1))
assert(repeated and not newAgain and repeated.coins > 0, "a repeat becomes coins")
local instead = Profile.grant(new, "rideRoll", "r5", false)
assert(instead.coins == Profile.COINS_FOR_ROLL and instead.rolls.paid == 0, "a restricted player gets coins")

-- The first minutes of a new player.
local first = Profile.learnStep(Profile.new(), "picked")
assert(first.tutorial == "plant", "picking moves the tutorial on")
first = assert(Profile.plant(first, 1, mushroom(false, 1), 0), "plants the first one")
assert(first.tutorial == "wake" and #select(2, Profile.tend(first, 9, 1)) == 0, "it sprouts for a moment")
first = Profile.tend(first, 10, 1)
assert(first.tutorial == "collect" and first.garden.waiting >= 25, "coins wait when it wakes up")
assert(first.garden.pots[1].status == "empty" and #first.garden.yard == 1, "and it has left its pot")
assert(first.tallies.grown == 1 and first.notebook[tostring(kindOf(1))].grown, "written down")
assert(Profile.buyForGarden(first, "pots") == nil, "the coins have to be collected first")
local collected, paidOut = Profile.collect(first)
assert(paidOut >= 25 and collected.coins == paidOut and collected.tutorial == "grow", "stepping on them collects them")
local bigger = assert(Profile.buyForGarden(collected, "pots"), "and they pay for a new pot")
assert(#bigger.garden.pots == 4 and bigger.tutorial == "done", "then the whole game opens")
assert(#(Profile.take(bigger, bigger.garden.yard[1].id) :: any).garden.yard == 0, "takes one out")
assert(Profile.take(bigger, 99) == nil, "but not one that isn't there")

local brought = Profile.bring(Profile.bring(new, 2, 5), 1, 3)
assert(brought.tallies.brought == 3 and brought.farthest == 5, "remembers the farthest section")

-- Leaving and coming back.
local stored = Profile.toStore(bigger, { mushroom(true, 6), mushroom(false, 1) }, 1_000)
local reread = Profile.read(stored)
assert(#reread.basket == 2 and reread.basket[1].poisonous and not reread.basket[2].poisonous, "the basket is saved")
local back, earned = Profile.comeBack(reread, 1_600)
assert(earned == 600 * Rarities[1].income and back.garden.waiting > reread.garden.waiting, "earns while away")
assert(select(2, Profile.comeBack(reread, 500)) == 0, "a clock that went back costs nothing")
assert(select(2, Profile.comeBack(Profile.new(), 1e9)) == 0, "a new player was never away")
local _, most = Profile.comeBack(reread, 1e9)
assert(most <= Rarities[1].income * Garden.BASKET_HOURS * 3_600, "until the basket is full")

-- The quiz.
local NOON = 20_000 * 86_400 + 12 * 3_600
local winner = assert(Profile.claimQuiz(new, { coins = 500, rolls = 1 }, true, NOON), "pays the quiz prize")
assert(winner.coins == 500 and winner.rolls.free == 1, "coins and a free roll")
assert(Profile.claimQuiz(winner, { coins = 500, rolls = 1 }, true, NOON + 600) == nil, "once a day")
assert(Profile.claimQuiz(winner, { coins = 500, rolls = 1 }, true, NOON + 86_400), "again tomorrow")
assert(Profile.read(winner).quizDay == 20_000, "the day is saved")

local thanked, thanks = Profile.thank(new, kindOf(1))
assert(thanks > 0 and thanked.coins == thanks and thanked.tallies.helped == 1, "thanks a helper")
assert(not pcall(Profile.tally, new, "typo"), "rejects an unknown tally")

-- Testers.
local rich = assert(Profile.giveTester(new, "coins", "t1"), "a tester gets coins")
assert(rich.coins == Profile.TESTER_COINS and rich.isTester and not new.isTester, "and is marked for it")
assert((Profile.giveTester(new, "rolls", "t2") :: any).rolls.free == Profile.TESTER_ROLLS, "and spins")
local supplied: any = new
for index = 1, Profile.MAX_POTIONS do
	supplied = assert(Profile.giveTester(supplied, "potion", `t{index}`), "and potions")
end
assert(supplied.potions[1].fromMarket and #supplied.receipts == 0, "which aren't purchases")
assert(Profile.giveTester(supplied, "potion", "more") == nil, "until there is no room")
local strong = Profile.giveTester(Profile.giveTester(new, "stats", "t4") :: any, "stats", "t5") :: any
assert(strong.fight.attack == 50 and new.fight.attack == 0, "and fight stats")
for _ = 1, 9 do
	strong = Profile.giveTester(strong, "stats", "t6")
end
assert(strong.fight.health == 100, "up to the most there is")
local stable: any = Profile.giveTester(new, "rides", "t7")
assert(#Profile.ridesOf(stable) == #Rides.names() and stable.isTester, "and every ride")
assert((Profile.giveTester(winner, "quiz", "t8") :: any).quizDay == 0, "and another quiz prize")
assert(Profile.giveTester(new, "typo", "t3") == nil, "nothing else is free")
assert(Profile.read(rich).isTester and not Profile.read(new).isTester, "the mark is saved")
local before: any = table.clone(new)
before.isTester = nil
assert(Profile.read(before).isTester == false, "older saves have no mark")

-- Saves.
assert(Profile.read(nil).tutorial == "find", "a new player starts at the beginning")
local again = Profile.read(brewer)
assert(again.potions[1].strength == 38 and again.potions[1].kind == kindOf(3), "potions are saved")
local broken: any = table.clone(brewer)
broken.coins = "many"
assert(not pcall(Profile.read, broken), "a broken save is never used")
