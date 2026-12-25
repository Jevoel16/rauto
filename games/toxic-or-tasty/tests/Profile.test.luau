local Kinds = require("../src/shared/Kinds")
local Profile = require("../src/shared/Profile")

local ME, FRIEND = 1, 2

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
	return { status = "held", kind = SPEEDY, rarity = rarity, looks = {}, warnings = {}, poisonous = poisonous }
end

local new = Profile.new()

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

assert(#Profile.brew(new, mushroom(false, 3), ME, "a").potions == 0, "a valuable one makes no potion")
local brewer = Profile.brew(sick, mushroom(true, 3), ME, "a")
assert(#brewer.potions == 1, "a poisonous one makes a potion")

local own, boost = Profile.drink(brewer, "a", ME)
assert(own and boost, "drinks a potion")
assert(own.health.status == "poisoned" and #own.potions == 0, "your own potion doesn't cure you")
assert(Profile.stat(own, BREW_STAT, boost) == 0, "your own potion still boosts")

local helper = Profile.brew(new, mushroom(true, 3), FRIEND, "a")
local gave, got = Profile.give(helper, sick, "a")
assert(gave and got and #gave.potions == 0 and #got.potions == 1, "gives the potion away")
local cured = Profile.drink(got, "a", ME)
assert(cured and cured.health.status == "healthy", "a friend's potion cures")
assert(Profile.drink(new, "a", ME) == nil, "can't drink a potion you don't have")
assert(Profile.give(new, sick, "a") == nil, "can't give a potion you don't have")

local stocked = new
for _ = 1, Profile.MAX_POTIONS do
	stocked = Profile.brew(stocked, mushroom(true, 1), ME, "a")
end
assert(not pcall(Profile.brew, stocked, mushroom(true, 1), ME, "a"), "rejects a potion with no room")
assert(Profile.give(helper, stocked, "a") == nil, "can't give to someone with no room")

assert(Profile.buy(new, "basket") == nil, "can't buy without coins")
assert(Profile.equipment(new, "basket") == 3, "starts with three slots")
local rich = table.clone(new)
rich.coins = 100
local bought = assert(Profile.buy(rich, "basket"), "buys the basket")
assert(bought.coins == 40 and Profile.equipment(bought, "basket") == 5, "takes the price and adds slots")
assert(Profile.buy(rich, "crown") == nil, "rejects an unknown item")
rich.coins, rich.levels = 1e6, { basket = 3, boots = 0, lens = 0 }
assert(Profile.buy(rich, "basket") == nil, "stops at the last level")

assert(new.role == "none" and Profile.roleLevel(new) == 0, "starts without a role")
assert(Profile.switchRole(new) == nil, "can't switch without a role")
assert(fed.role == "forager" and Profile.roleLevel(fed) == 1, "eating makes a forager")
assert(sick.counts.forager == 1, "a poisonous one doesn't count")
assert(helper.role == "witch" and helper.counts.witch == 1, "brewing makes a witch")
assert(Profile.brew(new, mushroom(false, 1), ME, "a").role == "none", "plain soup doesn't make a witch")
assert(Profile.switchRole(fed) == nil, "can't switch to a role that isn't earned")

assert(brewer.role == "forager" and brewer.counts.witch == 1, "a second role doesn't replace the first")
local witch = assert(Profile.switchRole(brewer), "switches once both are earned")
assert(witch.role == "witch" and witch.counts.forager == 1, "switching keeps the progress")
assert((Profile.switchRole(witch) :: any).role == "forager", "switches back")
assert(stocked.counts.witch == 10 and Profile.roleLevel(stocked) == 2, "levels up at 10 potions")

assert(helper.potions[1].seconds == 198, "a level 1 witch brews 10% longer potions")
assert(brewer.potions[1].seconds == 180, "a forager brews normal potions")
local _, long = Profile.drink(got, "a", ME)
assert(long and long.secondsLeft == 198, "the longer time stays after giving it away")
local master = table.clone(helper)
master.potions, master.counts = {}, { witch = 1_500, forager = 0 }
assert(Profile.brew(master, mushroom(true, 1), ME, "a").potions[1].seconds == 360, "level 10 doubles the time")

assert(Profile.senseRange(new) == 40, "senses 40 studs at the start")
assert(math.abs(Profile.senseRange(fed) - 44) < 1e-6, "a level 1 forager senses 10% farther")
assert(Profile.senseRange(witch) == 20, "the forager perk is off while a witch")
local nose: any = { stat = "nose", strength = 10, secondsLeft = 180 }
assert(Profile.senseRange(new, nose) == 50, "a nose potion adds range")
local poisoned = Profile.eat(new, mushroom(true, 6))
assert(Profile.senseRange(poisoned) == 10, "poison never takes the sense away completely")

assert(Profile.walkSpeed(new) == 16 and Profile.jumpHeight(new) == 7.2, "starts at Roblox's normal movement")
assert(Profile.walkSpeed(sick) < 16 and Profile.jumpHeight(sick) < 7.2, "poison slows and shortens jumps")
assert(Profile.walkSpeed(full) == 28, "full speed points add 12")

assert(Profile.read(nil).coins == 0, "a new player starts fresh")
local loaded: any = Profile.read(brewer)
assert(loaded.health.strength == 20 and loaded.counts.witch == 1, "keeps poison and progress")
assert(#loaded.potions == 1 and loaded.potions[1].brewer == ME, "keeps potions and who brewed them")
for key, bad in { coins = -1, role = "wizard", points = {} } :: any do
	local broken: any = table.clone(new)
	broken[key] = bad
	assert(not pcall(Profile.read, broken), `rejects a broken {key}`)
end
assert(not pcall(Profile.read, "text"), "rejects a save that isn't a table")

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
