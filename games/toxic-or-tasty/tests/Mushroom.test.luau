local Kinds = require("../src/shared/Kinds")
local Mushroom = require("../src/shared/Mushroom")
local Rarities = require("../src/shared/Rarities")
local Signs = require("../src/shared/Signs")

math.randomseed(2)
local roll = math.random

local total = 0
for _, rarity in Rarities do
	total += rarity.weight
end
assert(total == 1000, "weights add up to 1000")

local function always(value: number)
	return function()
		return value
	end
end
assert(Mushroom.pickRarity(always(500)) == 1, "500 is still common")
assert(Mushroom.pickRarity(always(501)) == 2, "501 is uncommon")
assert(Mushroom.pickRarity(always(1000)) == 6, "the last roll is mythic")

assert(Mushroom.next("growing", "grabbed") == "pulled", "can be grabbed")
assert(Mushroom.next("pulled", "picked") == "held", "can be picked")
assert(Mushroom.next("pulled", "released") == "growing", "keeps growing when let go")
assert(Mushroom.next("pulled", "grabbed") == nil, "two players can't pull the same one")
assert(Mushroom.next("pulled", "withered") == nil, "doesn't wither in someone's hand")
assert(Mushroom.next("growing", "withered") == "gone", "can wither")
assert(Mushroom.next("held", "used") == "gone", "can be used")
assert(Mushroom.next("held", "dropped") == "gone", "can be dropped")
assert(Mushroom.next("held", "picked") == nil, "can't be picked twice")
assert(Mushroom.next("gone", "used") == nil, "can't be used twice")
assert(Mushroom.next("growing", "used") == nil, "can't be used before it's picked")

local poisonous = 0
for _ = 1, 5000 do
	local warnings = Signs.newWarnings(roll)
	local mushroom = Mushroom.grow(warnings, roll, 1)
	assert(mushroom.poisonous == Signs.isPoisonous(mushroom.looks, warnings), "the signs tell the truth")
	if mushroom.poisonous then
		poisonous += 1
	end
	local view: any = Mushroom.describe(mushroom, 1, 1)
	assert(Kinds[mushroom.kind].rarity == mushroom.rarity, "the kind has the rolled rarity")
	assert(view.poisonous == nil and view.warnings == nil, "never tells the client the answer")
	local clue = Mushroom.clue(mushroom, roll)
	assert(mushroom.looks[clue.kind] == clue.look, "a clue is about the mushroom itself")
	assert(clue.isWarning == (warnings[clue.kind] == clue.look), "a clue is always true")
	assert(#view.marked <= 1, "a level 1 lens marks one warning at most")
end
assert(poisonous > 1800 and poisonous < 2200, "about 40% are poisonous")

-- What comes back from a save is what was in the basket.
local carried = Mushroom.grow(Signs.newWarnings(roll), roll, 5)
local back = assert(Mushroom.load(Mushroom.save(carried)), "comes back from a save")
assert(back.kind == carried.kind and back.rarity == carried.rarity, "as the same kind")
assert(back.poisonous == carried.poisonous and back.looks.cap == carried.looks.cap, "as good or bad as before")
assert(#back.warnings == #carried.warnings, "so a lens still marks it")
assert(back.status == "held" and back.day == 0, "in the basket, with nothing to say about today")
assert(Mushroom.load({ kind = 9_999 }) == nil, "drops a kind that no longer exists")

local secret = Mushroom.growSecret({ cap = "flat", spots = "large" }, function()
	return 1
end, 3)
assert(secret.rarity == Mushroom.SECRET and not secret.poisonous and secret.day == 3, "the secret one is always good")
assert(#secret.warnings < 2, "and its signs say so")
for rolled = 1, 1000 do
	assert(Mushroom.pickRarity(function()
		return rolled
	end) < Mushroom.SECRET, "it never grows by chance")
end
