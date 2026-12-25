local Forager = require("../src/shared/Forager")

local ME, FRIEND = 1, 2

local function mushroom(poisonous: boolean, rarity: number): any
	return { status = "held", rarity = rarity, stat = "speed", looks = {}, warnings = {}, poisonous = poisonous }
end

local new = Forager.new()

local fed = Forager.eat(new, mushroom(false, 3))
assert(fed.points.speed == 4 and new.points.speed == 0, "a valuable one adds points to a copy")
local full = new
for _ = 1, 10 do
	full = Forager.eat(full, mushroom(false, 6))
end
assert(full.points.speed == Forager.MAX_POINTS, "points stop at the maximum")

local sick = Forager.eat(fed, mushroom(true, 3))
assert(sick.points.speed == 4, "poison keeps permanent points")
assert(Forager.stat(sick, "speed") == -16, "poison lowers the stat")
assert(Forager.stat(sick, "jump") == -20, "poison lowers every stat")

assert(Forager.sell(new, mushroom(false, 2)).coins == 25, "sells a valuable one")
assert(Forager.sell(new, mushroom(true, 2)).coins == 0, "a poisonous one sells for nothing")

assert(#Forager.brew(new, mushroom(false, 3), ME).potions == 0, "a valuable one makes no potion")
local brewer = Forager.brew(sick, mushroom(true, 3), ME)
assert(#brewer.potions == 1, "a poisonous one makes a potion")

local own, boost = Forager.drink(brewer, 1, ME)
assert(own and boost, "drinks a potion")
assert(own.health.status == "poisoned" and #own.potions == 0, "your own potion doesn't cure you")
assert(Forager.stat(own, "speed", boost) == 4, "your own potion still boosts")

local helper = Forager.brew(new, mushroom(true, 3), FRIEND)
local gave, got = Forager.give(helper, sick, 1)
assert(gave and got and #gave.potions == 0 and #got.potions == 1, "gives the potion away")
local cured = Forager.drink(got, 1, ME)
assert(cured and cured.health.status == "healthy", "a friend's potion cures")
assert(Forager.drink(new, 1, ME) == nil, "can't drink a potion you don't have")
assert(Forager.give(new, sick, 1) == nil, "can't give a potion you don't have")

local stocked = new
for _ = 1, Forager.MAX_POTIONS do
	stocked = Forager.brew(stocked, mushroom(true, 1), ME)
end
assert(not pcall(Forager.brew, stocked, mushroom(true, 1), ME), "rejects a potion with no room")
assert(Forager.give(helper, stocked, 1) == nil, "can't give to someone with no room")

assert(Forager.buy(new, "basket") == nil, "can't buy without coins")
assert(Forager.equipment(new, "basket") == 3, "starts with three slots")
local rich = table.clone(new)
rich.coins = 100
local bought = assert(Forager.buy(rich, "basket"), "buys the basket")
assert(bought.coins == 40 and Forager.equipment(bought, "basket") == 5, "takes the price and adds slots")
assert(Forager.buy(rich, "crown") == nil, "rejects an unknown item")
rich.coins, rich.levels = 1e6, { basket = 3, boots = 0, lens = 0 }
assert(Forager.buy(rich, "basket") == nil, "stops at the last level")
