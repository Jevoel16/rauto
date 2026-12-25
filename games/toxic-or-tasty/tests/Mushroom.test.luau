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

assert(Mushroom.next("growing", "picked") == "held", "can be picked")
assert(Mushroom.next("growing", "withered") == "gone", "can wither")
assert(Mushroom.next("held", "used") == "gone", "can be used")
assert(Mushroom.next("held", "dropped") == "gone", "can be dropped")
assert(Mushroom.next("held", "picked") == nil, "can't be picked twice")
assert(Mushroom.next("gone", "used") == nil, "can't be used twice")
assert(Mushroom.next("growing", "used") == nil, "can't be used before it's picked")

local poisonous = 0
for _ = 1, 5000 do
	local warnings = Signs.newWarnings(roll)
	local mushroom = Mushroom.grow(warnings, roll)
	assert(mushroom.poisonous == Signs.isPoisonous(mushroom.looks, warnings), "the signs tell the truth")
	if mushroom.poisonous then
		poisonous += 1
	end
	local view: any = Mushroom.describe(mushroom, 1)
	assert(Kinds[mushroom.kind].rarity == mushroom.rarity, "the kind has the rolled rarity")
	assert(view.poisonous == nil and view.warnings == nil, "never tells the client the answer")
	assert(#view.marked <= 1, "a level 1 lens marks one warning at most")
end
assert(poisonous > 1800 and poisonous < 2200, "about 40% are poisonous")
