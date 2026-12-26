local Chests = require("../src/shared/Chests")
local Kinds = require("../src/shared/Kinds")
local Profile = require("../src/shared/Profile")
local Rides = require("../src/shared/Rides")

local ME, FRIEND = 1, 2
local LOOKS = { cap = "round", spots = "none", gills = "pale", smell = "sweet" }

-- A kind that gives speed when eaten.
local SPEEDY = 0
for number, kind in Kinds do
	if kind.eatStat == "speed" then
		SPEEDY = number
		break
	end
end
local BREW_STAT = Kinds[SPEEDY].brewStat

local function mushroom(poisonous: boolean, rarity: number): any
	return { status = "held", kind = SPEEDY, rarity = rarity, looks = LOOKS, warnings = {}, poisonous = poisonous }
end

local beginner = Profile.new()
-- Everyone else here has finished the tutorial.
local new = Profile.learnStep(beginner, "skipped")

local fed = Profile.eat(new, mushroom(false, 3))
assert(fed.points.speed == 4 and new.points.speed == 0, "a valuable one adds points to a copy")
local full = new
for _ = 1, 10 do
	full = Profile.eat(full, mushroom(false, 6))
end
assert(full.points.speed == Profile.MAX_POINTS, "points stop at the maximum")

local sick = Profile.eat(fed, mushroom(true, 3))
assert(sick.points.speed == 4, "poison keeps permanent points")
assert(Profile.stat(sick, "speed") == -16, "poison lowers the stat")
assert(Profile.stat(sick, "jump") == -20, "poison lowers every stat")

assert(Profile.sell(new, mushroom(false, 2)).coins == 25, "sells a valuable one")
assert(Profile.sell(new, mushroom(true, 2)).coins == 0, "a poisonous one sells for nothing")

assert(#Profile.brew(new, mushroom(false, 3), ME, "a", 2).potions == 0, "a valuable one makes no potion")
local brewer = Profile.brew(sick, mushroom(true, 3), ME, "a", 2)
assert(#brewer.potions == 1, "a poisonous one makes a potion")

local own, boost, gained = Profile.drink(brewer, "a", ME)
assert(own and not boost and gained == 4, "drinks a potion")
assert(own.health.status == "poisoned" and #own.potions == 0, "your own potion doesn't cure you")
assert(own.fight[BREW_STAT] == 4 and brewer.fight[BREW_STAT] == 0, "it adds to a fight stat for good")
assert(Profile.read(own).fight[BREW_STAT] == 4, "and is saved")

local helper = Profile.brew(new, mushroom(true, 3), FRIEND, "a", 2)
local gave, got = Profile.give(helper, sick, "a")
assert(gave and got and #gave.potions == 0 and #got.potions == 1, "gives the potion away")
local cured = Profile.drink(got, "a", ME)
assert(cured and cured.health.status == "healthy", "a friend's potion cures")
assert(Profile.drink(new, "a", ME) == nil, "can't drink a potion you don't have")
assert(Profile.give(new, sick, "a") == nil, "can't give a potion you don't have")

local stocked = new
for _ = 1, Profile.MAX_POTIONS do
	stocked = Profile.brew(stocked, mushroom(true, 1), ME, "a", 2)
end
assert(not Profile.canBrew(stocked) and Profile.canBrew(new), "knows when there is no room")
assert(Profile.give(helper, stocked, "a") == nil, "can't give to someone with no room")

assert(Profile.buy(new, "basket") == nil, "can't buy without coins")
assert(Profile.equipment(new, "basket") == 3, "starts with three slots")
local rich = table.clone(new)
rich.coins = 100
local bought = assert(Profile.buy(rich, "basket"), "buys the basket")
assert(bought.coins == 40 and Profile.equipment(bought, "basket") == 5, "takes the price and adds slots")
assert(Profile.buy(rich, "crown") == nil, "rejects an unknown item")
rich.coins, rich.levels = 1e6, { basket = 3, boots = 0, lens = 0, gloves = 0, can = 0, musicBox = 0 }
assert(Profile.buy(rich, "basket") == nil, "stops at the last level")

assert(Profile.senseRange(new) == 40, "senses 40 studs at the start")
local nose: any = { stat = "nose", strength = 10, secondsLeft = 180 }
assert(Profile.senseRange(new, nose) == 50, "a nose potion adds range")
local poisoned = Profile.eat(new, mushroom(true, 6))
assert(Profile.senseRange(poisoned) == 10, "poison never takes the sense away completely")

assert(Profile.walkSpeed(new) == 16 and Profile.jumpHeight(new) == 7.2, "starts at Roblox's normal movement")
assert(Profile.walkSpeed(sick) < 16 and Profile.jumpHeight(sick) < 7.2, "poison slows and shortens jumps")
assert(Profile.walkSpeed(full) == 28, "full speed points add 12")

assert(Profile.read(nil).coins == 0, "a new player starts fresh")
local loaded: any = Profile.read(brewer)
assert(loaded.health.strength == 20 and loaded.points.speed == 4, "keeps poison and progress")
assert(#loaded.potions == 1 and loaded.potions[1].brewer == ME, "keeps potions and who brewed them")
for key, bad in { coins = -1, tutorial = "fly", points = {} } :: any do
	local broken: any = table.clone(new)
	broken[key] = bad
	assert(not pcall(Profile.read, broken), `rejects a broken {key}`)
end
assert(not pcall(Profile.read, "text"), "rejects a save that isn't a table")

-- Rides and kinds can be renamed or removed in an update. That must not lock anyone out.
local outdated: any = table.clone(brewer)
outdated.rides = { ["Old Name"] = true, [Chests[1].rides[1].name] = true }
outdated.notebook = table.clone(brewer.notebook)
outdated.notebook["9999"] = { eaten = true, brewed = false }
local updated = Profile.read(outdated)
assert(#Profile.ridesOf(updated) == 1, "hides a ride that no longer exists")
assert(Profile.read(updated).rides["Old Name"], "but keeps it in the save")
assert(updated.notebook["9999"] == nil, "drops a kind that no longer exists")
assert(updated.notebook[tostring(SPEEDY)], "and keeps the others")

local key = tostring(SPEEDY)
local picked = Profile.pick(new, mushroom(true, 1))
assert(picked.notebook[key] and not picked.notebook[key].eaten, "picking adds an unknown entry")
assert(Profile.pick(fed, mushroom(true, 1)) == fed, "picking a known kind changes nothing")
assert(fed.notebook[key].eaten and not fed.notebook[key].brewed, "eating shows only the eating stat")
assert(helper.notebook[key].brewed and not helper.notebook[key].eaten, "brewing shows only the brewing stat")
assert(brewer.notebook[key].eaten and brewer.notebook[key].brewed, "doing both shows both")
assert(Profile.eat(new, mushroom(true, 1)).notebook[key] == nil, "being poisoned teaches nothing about the kind")
assert(Profile.read(brewer).notebook[key].brewed, "keeps the notebook")

assert(Profile.setPrice(helper, "b", 50) == nil, "can't price a potion you don't have")
for _, bad in { -1, 0.5, 0 / 0, 1e9 } do
	assert(Profile.setPrice(helper, "a", bad) == nil, "rejects a bad price")
end
local selling = assert(Profile.setPrice(helper, "a", 50), "sets a price")
local buyer = table.clone(new)
buyer.coins = 60
local paid, bought2 = Profile.trade(selling, buyer, "a", 50)
assert(paid and bought2, "sells the potion")
assert(paid.coins == 50 and #paid.potions == 0, "the seller gets the coins")
assert(bought2.coins == 10 and #bought2.potions == 1, "the buyer gets the potion")
assert(bought2.potions[1].price == 0, "a bought potion isn't for sale")
assert(Profile.trade(selling, buyer, "a", 1) == nil, "rejects a price that changed")
assert(Profile.trade(helper, buyer, "a", 0) == nil, "can't take a potion that isn't for sale")
assert(Profile.trade(selling, new, "a", 50) == nil, "rejects a buyer without enough coins")
local fullBuyer = table.clone(stocked)
fullBuyer.coins = 60
assert(Profile.trade(selling, fullBuyer, "a", 50) == nil, "rejects a buyer with no room")

local market = Profile.grant(sick, "nosePotion", "r1", true)
assert(#market.potions == 1 and market.potions[1].stat == "nose", "grants the market potion")
assert(Profile.grant(market, "nosePotion", "r1", true) == market, "never grants a receipt twice")
assert(Profile.setPrice(market, "r1", 5) == nil, "a market potion can't be sold on")
assert(Profile.give(market, new, "r1") == nil, "a market potion can't be given away")
local still = Profile.drink(market, "r1", ME)
assert(still and still.health.status == "poisoned", "a market potion doesn't cure")
assert(
	#Profile.grant(stocked, "speedPotion", "r2", true).potions == Profile.MAX_POTIONS + 1,
	"a paid potion always arrives"
)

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
local again = Profile.grant(rolled, "rideRoll", "r4", true)
local repeated, _, newAgain = Profile.roll(again, true, rolls(1))
assert(repeated and not newAgain and repeated.coins == 100, "a repeat becomes coins")
local mythic = Profile.roll(paidRoll, true, function(most)
	return most
end)
assert(mythic and mythic.rides["The First Boar"], "the highest numbers win the rarest ride")

local best = Rides.find("The First Boar")
local expert = table.clone(new)
assert(Profile.senseRange(expert, nil, best) > Profile.senseRange(expert), "a boar smells farther")
assert(Profile.rideSpeed(Profile.eat(expert, mushroom(true, 3)), best) == best.speed - 4, "poison slows a ride")
local reloaded = Profile.read(rolled)
assert(
	Profile.priceOf(mushroom(false, 1), best) == math.round(Profile.priceOf(mushroom(false, 1)) * 1.4),
	"sells for more"
)
assert(
	Profile.poisonFrom(expert, mushroom(true, 3), best) < Profile.poisonFrom(expert, mushroom(true, 3)),
	"weaker poison"
)
expert.rides = { ["Twig Sweeper"] = true, ["The First Boar"] = true }
assert(table.concat(Profile.ridesOf(expert), ", ") == "The First Boar, Twig Sweeper", "best ride first")
assert(reloaded.rides["Twig Sweeper"] and reloaded.receipts[1] == "r3", "keeps rides and receipts")
local instead = Profile.grant(new, "rideRoll", "r5", false)
assert(instead.coins == 1_500 and instead.rolls.paid == 0, "a restricted player gets coins, not a roll")

local started = Profile.learnStep(beginner, "picked")
assert(beginner.tutorial == "find" and started.tutorial == "plant", "picking moves the tutorial on")
assert(Profile.learnStep(beginner, "skipped").garden.waiting == 0, "skipping pays nothing")
assert(Profile.read(started).tutorial == "plant", "keeps the tutorial step")

-- The first minute of a new player.
local first = Profile.learnStep(Profile.new(), "picked")
first = assert(Profile.plant(first, 1, mushroom(false, 1), 0), "plants the first one")
assert(first.tutorial == "wake" and #select(2, Profile.tend(first, 9, 1)) == 0, "it sprouts for a moment")
first = Profile.tend(first, 10, 1)
assert(first.tutorial == "collect" and first.garden.waiting >= 25, "coins wait when it wakes up")
assert(Profile.buyForGarden(first, "beds") == nil, "they have to be collected first")
local collected, paidOut = Profile.collect(first)
assert(paidOut == 25 and collected.coins == 25 and collected.tutorial == "grow", "stepping on them collects them")
local bigger = assert(Profile.buyForGarden(collected, "beds"), "and they pay for a new bed")
assert(bigger.coins == 0 and #bigger.garden.beds == 5 and bigger.tutorial == "read", "then come the signs")
local later = assert(Profile.plant(new, 1, mushroom(false, 1), 0), "plants after the tutorial")
assert(later.garden.beds[1].wakesAt == 30 and later.tutorial == "done", "with the normal time")
assert(Profile.read(bigger).garden.beds[1].status == "earning", "the garden is saved")
local homeless = assert(Profile.take(bigger, 1), "takes one out")
assert(homeless.garden.beds[1].status == "empty", "and has the bed back")
assert((Profile.eat(beginner, mushroom(true, 6)).health :: any).strength == 10, "a beginner's first poison is mild")
assert((Profile.eat(new, mushroom(true, 6)).health :: any).strength == 50, "later poison is not")

local NOON = 20_000 * 86_400 + 12 * 3_600
local winner = assert(Profile.claimQuiz(new, { coins = 500, rolls = 1 }, true, NOON), "pays the quiz prize")
assert(winner.coins == new.coins + 500 and winner.rolls.free == new.rolls.free + 1, "coins and a free roll")
assert(#Profile.ridesOf(Profile.roll(winner, false, rolls(1))) == 1, "the quiz spin wins a ride")
assert(Profile.claimQuiz(winner, { coins = 500, rolls = 1 }, true, NOON + 600) == nil, "once a day")
local passed = assert(Profile.claimQuiz(winner, { coins = 100, rolls = 1 }, false, NOON + 86_400), "again tomorrow")
assert(passed.rolls.free == winner.rolls.free + 1, "passing is enough for a spin")
assert(passed.tallies.quizWins == 1 and passed.tallies.quizzes == 2, "but it isn't a win")
assert(Profile.read(winner).quizDay == 20_000, "the day is saved")
local old: any = table.clone(winner)
old.quizDay = nil
assert(Profile.read(old).quizDay == 0, "reads a save from before the quiz")

-- The basket is saved with the rest.
local carrying = Profile.withBasket(winner, { mushroom(true, 6), mushroom(false, 1) })
local reread = Profile.read(carrying)
assert(#reread.basket == 2 and reread.coins == winner.coins, "carried mushrooms are saved")
assert(reread.basket[1].poisonous and not reread.basket[2].poisonous, "and stay what they were")
assert(#Profile.read(Profile.withBasket(carrying, {})).basket == 0, "a used one doesn't come back")
local before: any = table.clone(winner)
before.basket = nil
assert(#Profile.read(before).basket == 0, "reads a save from before the basket was kept")

-- A second poisonous mushroom while poisoned is deadly.
local strong = table.clone(new)
strong.tutorial = "done"
strong.points = { speed = 40, jump = 5, nose = 0 }
local once, nothing = Profile.eat(strong, mushroom(true, 2))
assert(once.health.status == "poisoned" and nothing == nil, "the first one only poisons")
assert(once.points.speed == 40, "and takes nothing for good")
assert(
	Profile.wouldDie(once, mushroom(true, 1)) and not Profile.wouldDie(once, mushroom(false, 1)),
	"only poison is deadly"
)
local dead, lost = Profile.eat(once, mushroom(true, 1))
assert(lost and lost.speed == 4 and lost.jump == 1 and lost.nose == 0, "loses a tenth, at least 1 of what there is")
assert(dead.points.speed == 36 and dead.points.jump == 4, "for good")
assert(dead.health.status == "healthy", "and comes back without poison")
assert(once.points.speed == 40, "the old profile isn't changed")
local fedAgain = dead
for _ = 1, 40 do
	fedAgain = Profile.eat(fedAgain, mushroom(false, 1))
end
local function sum(points: any): number
	return points.speed + points.jump + points.nose
end
assert(sum(fedAgain.points) == sum(dead.points) + 40, "good mushrooms raise the stats again")
local learner = table.clone(once)
learner.tutorial = "decide"
local spared, none = Profile.eat(learner, mushroom(true, 1))
assert(spared.health.status == "poisoned" and none == nil, "a beginner in the tutorial survives")

-- What achievements count.
assert(helper.potions[1].kind == SPEEDY, "a potion remembers its mushroom")
assert(got.potions[2] == nil and got.potions[1].kind == SPEEDY, "also after it is given away")
assert(Profile.read(helper).potions[1].kind == SPEEDY, "and after a save")
local early: any = table.clone(helper)
early.potions = { table.clone(helper.potions[1]) }
early.potions[1].kind = nil
early.tallies, early.awards, early.counts = nil, nil, { witch = 1, forager = 0 }
local upgraded = Profile.read(early)
assert(upgraded.potions[1].kind == nil and upgraded.tallies.brewed == 1, "reads a save from before achievements")
early.potions[1].kind = 9_999
assert(Profile.read(early).potions[1].kind == nil, "drops a kind that no longer exists")
assert(fed.tallies.eaten == 1 and sick.tallies.poisoned == 1 and dead.tallies.deaths == 1, "counts meals")
assert(dead.tallies.poisoned == 1, "a deadly one isn't survived")
assert(
	helper.tallies.brewed == 1 and Profile.brew(new, mushroom(false, 1), ME, "a", 2).tallies.soup == 1,
	"counts brews"
)
assert(cured.tallies.cured == 1 and own.tallies.cured == nil, "counts cures")
assert(gave.tallies.given == 1 and got.tallies.given == nil, "counts gifts for the giver")
assert(paid.tallies.potionsSold == 1 and paid.tallies.given == nil, "a sale isn't a gift")
assert(Profile.sell(new, mushroom(false, 2)).tallies.earned == 25, "counts coins from the merchant")
assert(winner.tallies.quizWins == 1 and winner.tallies.quizzes == 1, "counts quizzes")
assert(not pcall(Profile.tally, new, "typo"), "rejects an unknown tally")

local thanked, thanks = Profile.thank(new, SPEEDY)
assert(thanks > 0 and thanked.coins == new.coins + thanks and thanked.tallies.helped == 1, "thanks a helper")
assert(Profile.equipment(new, "can") == 10, "everyone can water a little")
local oldSave = table.clone(new) :: any
oldSave.levels = { basket = 1, boots = 0, lens = 0 }
assert(Profile.read(oldSave).levels.gloves == 0, "reads a save from before the new equipment")

-- A save from when there were roles.
local withRoles = table.clone(new) :: any
withRoles.points = { witch = { speed = 3, jump = 9, nose = 0 }, forager = { speed = 7, jump = 2, nose = 1 } }
withRoles.role, withRoles.switchedAt, withRoles.counts = "witch", 5, { witch = 2, forager = 3 }
withRoles.tutorial, withRoles.zones, withRoles.tallies = "role", nil, nil
local merged = Profile.read(withRoles)
assert(merged.points.speed == 7 and merged.points.jump == 9 and merged.points.nose == 1, "keeps the best stats")
assert(merged.tutorial == "read" and next(merged.zones) == nil, "goes on after the role step")
assert(merged.tallies.eaten == 3 and merged.tallies.brewed == 2, "keeps what was eaten and brewed")

local weak, best2 = Profile.brew(new, mushroom(true, 3), ME, "w", 0), Profile.brew(new, mushroom(true, 3), ME, "s", 4)
assert(weak.potions[1].strength == 10 and best2.potions[1].strength == 30, "more hits make a stronger potion")

local strongest = table.clone(brewer) :: any
strongest.fight = { attack = 99, defense = 99, health = 99 }
local topped, _, little = Profile.drink(strongest, "a", ME)
assert(topped and topped.fight[BREW_STAT] == 100 and little == 1, "fight stats stop at 100")
local oldPotion = table.clone(brewer) :: any
oldPotion.potions = { table.clone(brewer.potions[1]) }
oldPotion.potions[1].stat, oldPotion.fight = "jump", nil
local converted = Profile.read(oldPotion)
assert(converted.potions[1].stat == "defense" and converted.fight.attack == 0, "old potions become fight potions")
