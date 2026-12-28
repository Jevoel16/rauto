local Mushroom = require("../src/shared/Mushroom")
local Path = require("../src/shared/Path")
local Signs = require("../src/shared/Signs")

local random = 7
local function roll(most: number): number
	random = (random * 16_807) % 2_147_483_647
	return random % most + 1
end
local function always(value: number)
	return function(most: number)
		return math.min(value, most)
	end
end

assert(Mushroom.next("growing", "picked") == "held", "a pick puts it in the basket")
assert(Mushroom.next("held", "lost") == "gone", "a keeper leaves nothing of it")
assert(Mushroom.next("held", "escaped") == "growing", "but the secret one hides again")
assert(Mushroom.next("gone", "escaped") == nil, "and only out of a basket")
assert(Mushroom.next("held", "used") == "gone" and Mushroom.next("held", "dropped") == "gone", "used up")
assert(Mushroom.next("growing", "withered") == "gone", "withers")
assert(Mushroom.next("gone", "picked") == nil and Mushroom.next("held", "picked") == nil, "only one can have it")

assert(
	Mushroom.pickRarity(1, always(1)) == 1 and Mushroom.pickRarity(1, always(1_000)) == 5,
	"from common to a lucky one"
)
assert(
	Mushroom.pickRarity(8, always(1)) == 3 and Mushroom.pickRarity(8, always(1_000)) == 6,
	"nothing common in the end"
)
assert(Mushroom.pickRarity(#Path.SECTIONS + 2, always(1_000)) == 6, "luck past the last section is fine")

local warnings = Signs.newWarnings(roll)
local toxic = 0
for index = 1, 600 do
	local one = Mushroom.grow(index % 8 + 1, warnings, roll, 1)
	assert(one.poisonous == Signs.isPoisonous(one.looks, warnings), "the signs are true")
	assert(one.rarity ~= Mushroom.SECRET, "the secret one never grows by chance")
	toxic += if one.poisonous then 1 else 0
end
assert(toxic > 180 and toxic < 300, "about 4 in 10 are toxic")
assert(not Mushroom.growGood(Mushroom.SECRET, warnings, roll, 1).poisonous, "the secret one is always good")

local mushroom = Mushroom.grow(3, warnings, roll, 4)
local view: any = Mushroom.describe(mushroom, 0, 4)
assert(view.poisonous == nil and view.warnings == nil and #view.marked == 0, "a player's device isn't told")
assert(view.isToday and not (Mushroom.describe(mushroom, 0, 5) :: any).isToday, "knows if it teaches about today")

local back = assert(Mushroom.load(Mushroom.save(mushroom)), "comes back from a save")
assert(back.kind == mushroom.kind and back.poisonous == mushroom.poisonous and back.status == "held", "the same")
assert(back.day == 0, "but teaches nothing about another server")
assert(Mushroom.load({ kind = 999 }) == nil, "a kind that is gone is skipped")
