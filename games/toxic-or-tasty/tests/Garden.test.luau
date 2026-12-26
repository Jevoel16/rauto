local Garden = require("../src/shared/Garden")
local Kinds = require("../src/shared/Kinds")
local Rarities = require("../src/shared/Rarities")

local LOOKS = { cap = "round", spots = "none", gills = "pale", smell = "sweet" }
local COMMON, MYTHIC = 0, 0
for number, kind in Kinds do
	if kind.rarity == 1 then
		COMMON = number
	elseif kind.rarity == 6 then
		MYTHIC = number
	end
end

local function mushroom(kind: number, poisonous: boolean): any
	return { status = "used", kind = kind, looks = LOOKS, poisonous = poisonous, day = 1 }
end

local new = Garden.new()
assert(#new.beds == Garden.START_BEDS and Garden.freeBed(new) == 1, "starts with empty beds")
assert(Garden.START_BEDS + #Garden.UPGRADES.beds.prices == Garden.MOST_BEDS, "a price for every bed")

local planted = assert(Garden.plant(new, 1, mushroom(COMMON, false), 100, 30), "plants in an empty bed")
assert(new.beds[1].status == "empty", "the old garden isn't changed")
assert(planted.beds[1].status == "sprouting" and Garden.freeBed(planted) == 2, "it sprouts")
assert(Garden.plant(planted, 1, mushroom(COMMON, false), 100, 30) == nil, "a taken bed is refused")
assert(Garden.plant(planted, 9, mushroom(COMMON, false), 100, 30) == nil, "so is one that isn't bought")
assert(Garden.plant(planted, 0.5, mushroom(COMMON, false), 100, 30) == nil, "and one that can't exist")
assert(Garden.take(planted, 1) == nil, "a sprout can't be taken out")
assert(Garden.take(new, 1) == nil, "nor can an empty bed")

local watered = assert(Garden.water(planted, 1, 110, 50), "waters a sprout")
assert(watered.beds[1].wakesAt == 120 and planted.beds[1].wakesAt == 130, "half of the 20 seconds left are gone")
assert(assert(Garden.water(planted, 1, 500, 50)).beds[1].wakesAt == 500, "a late one just wakes up")
assert(Garden.water(new, 1, 0, 50) == nil and Garden.water(new, 99, 0, 50) == nil, "nothing else can be watered")

local early, nobody = Garden.tick(planted, 129, 1)
assert(#nobody == 0 and early.waiting == 0, "nothing happens too early")
local awake, woken = Garden.tick(planted, 130, 60)
assert(#woken == 1 and woken[1].bed == 1 and not woken[1].poisonous, "wakes on time")
assert(awake.beds[1].status == "earning" and awake.waiting == Rarities[1].income, "and earns by the minute")

local bad = Garden.tick(assert(Garden.plant(new, 2, mushroom(MYTHIC, true), 0, 5)), 5, 60)
assert(bad.beds[2].status == "stinking" and Garden.income(bad) == 0, "a poisonous one earns nothing")
assert(assert(Garden.take(bad, 2)).beds[2].status == "empty", "taking it out frees the bed")

local full = Garden.tick(awake, 200, 1e6)
assert(full.waiting == Rarities[1].income * Garden.BASKET_MINUTES, "the basket has a limit")
local rest = Garden.tick(assert(Garden.take(full, 1)), 201, 60)
assert(rest.waiting == full.waiting, "taking one out keeps the waiting coins")
local emptied, coins = Garden.collect(Garden.tick(awake, 131, 1))
assert(coins == 2 and emptied.waiting > 0 and emptied.waiting < 1, "collects whole coins and keeps the rest")
assert(select(2, Garden.collect(new)) == 0, "an empty basket gives nothing")

local grown = new
for id, upgrade in Garden.UPGRADES do
	for _, price in upgrade.prices do
		assert(Garden.nextPrice(grown, id) == price, "each level has its price")
		grown = Garden.upgrade(grown, id)
	end
	assert(Garden.nextPrice(grown, id) == nil, "and then there is nothing left")
end
assert(#grown.beds == Garden.MOST_BEDS, "every bed can be bought")
assert(not pcall(Garden.upgrade, grown, "beds"), "but not one more")
assert(Garden.sproutSeconds(grown, 6) == Rarities[6].sprout * 0.4, "water makes sprouts faster")

for index = 2, #Rarities do
	local lower, higher = Rarities[index - 1], Rarities[index]
	assert(higher.income > lower.income and higher.sprout > lower.sprout, "rarer ones earn more and need longer")
end

assert(#Garden.read(nil).beds == Garden.START_BEDS, "an old save gets a new garden")
local mixed = Garden.upgrade(assert(Garden.plant(bad, 1, mushroom(COMMON, true), 0, 30)), "beds")
local again = Garden.read(mixed)
assert(#again.beds == 5 and again.beds[2].status == "stinking" and again.beds[1].poisonous, "a save comes back")
assert(again.beds[1].day == nil, "but not the day, which only counts on one server")
local broken = table.clone(mixed)
broken.beds = { { status = "flying", kind = COMMON } }
assert(not pcall(Garden.read, broken), "a broken save is refused")

local stinker = assert(Garden.mushroomIn(bad, 2), "knows what is in a bed")
assert(stinker.poisonous and stinker.kind == MYTHIC and stinker.rarity == 6, "a Stinker is still poisonous")
assert(stinker.status == "held" and stinker.looks.cap == "round", "and ready for the basket")
assert(not assert(Garden.mushroomIn(awake, 1)).poisonous, "a Capling is still good")
assert(Garden.mushroomIn(planted, 1) == nil and Garden.mushroomIn(new, 1) == nil, "a sprout or nothing can't fight")
assert(Garden.mushroomIn(new, 99) == nil, "nor can a bed that isn't there")
local oldBed = table.clone(bad)
oldBed.beds = table.clone(bad.beds)
oldBed.beds[2] = { status = "stinking", kind = MYTHIC }
assert(assert(Garden.mushroomIn(Garden.read(oldBed), 2)).looks.cap, "reads a bed from before")
