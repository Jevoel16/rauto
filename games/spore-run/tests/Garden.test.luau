local Garden = require("../src/shared/Garden")
local Kinds = require("../src/shared/Kinds")
local Rarities = require("../src/shared/Rarities")

local LOOKS = { cap = "flat", spots = "small", gills = "dark", smell = "sour" }
local function kindOf(rarity: number): number
	for number, kind in Kinds do
		if kind.rarity == rarity then
			return number
		end
	end
	error("no such rarity")
end
local function mushroom(rarity: number, poisonous: boolean): any
	return { kind = kindOf(rarity), rarity = rarity, looks = LOOKS, poisonous = poisonous, day = 3 }
end

assert(Garden.next("empty", "planted") == "sprouting", "planting starts the timer")
assert(Garden.next("sprouting", "woke") == "ready", "the timer ends")
assert(Garden.next("ready", "walkedOut") == "empty", "it walks out and the pot is free")
assert(Garden.next("sprouting", "planted") == nil and Garden.next("empty", "woke") == nil, "nothing else")

local garden = Garden.new()
assert(#garden.pots == 3 and Garden.room(garden) == 6 and Garden.freePot(garden) == 1, "a new garden")
garden = Garden.plant(garden, 1, mushroom(1, false), 100, 30) :: any
assert(Garden.plant(garden, 1, mushroom(1, false), 100, 30) == nil, "a full pot takes no more")
assert(Garden.plant(garden, 9, mushroom(1, false), 100, 30) == nil, "nor does one that isn't bought")
assert(Garden.freePot(garden) == 2, "the next free one")

local early, nobody = Garden.tick(garden, 129, 1)
assert(#nobody == 0 and early.pots[1].status == "sprouting", "not before its time")
local after, woken = Garden.tick(garden, 130, 1)
assert(#woken == 1 and woken[1].day == 3, "it wakes up")
assert(after.pots[1].status == "empty" and #after.yard == 1, "and leaves an empty pot behind")
assert(Garden.income(after) == Rarities[1].income, "it earns")
after = Garden.tick(after, 140, 10)
assert(after.waiting == 10 * Rarities[1].income, "every second")
local emptied, coins = Garden.collect(after)
assert(coins == 10 and emptied.waiting == 0, "the basket gives it all")
assert(select(2, Garden.collect(emptied)) == 0, "once")

-- Watering.
local watered = Garden.water(garden, 1, 110, 50) :: any
assert(watered.pots[1].wakesAt == 120, "half the time that is left")
assert(
	Garden.waterPercent(50, true) == 50 and Garden.waterPercent(50, false) == 12.5,
	"a neighbor helps a quarter as much"
)
local later = Garden.water(garden, 1, 120, 50) :: any
assert(later.pots[1].wakesAt == 125, "less time left, less taken off")
assert(Garden.water(garden, 2, 110, 50) == nil, "nothing to water in an empty pot")

-- Toxic ones walk too, but earn nothing.
local bad = Garden.tick(Garden.plant(Garden.new(), 1, mushroom(5, true), 0, 10) :: any, 10, 1)
assert(#bad.yard == 1 and Garden.income(bad) == 0, "a Stinker only takes room")
assert((Garden.mushroomOf(bad, bad.yard[1].id) :: any).poisonous, "and is still toxic")
assert(Garden.mushroomOf(bad, 99) == nil and Garden.take(bad, 99) == nil, "nobody there")
assert(#(Garden.take(bad, bad.yard[1].id) :: any).yard == 0, "can be taken out")

-- A full yard.
local full = Garden.new()
for _ = 1, Garden.room(full) + 1 do
	full = Garden.tick(Garden.plant(full, 1, mushroom(2, false), 0, 10) :: any, 10, 0)
end
assert(#full.yard == 6 and full.pots[1].status == "ready", "waits in its pot when the yard is full")
assert(Garden.freePot(full) == 2, "so that pot stays taken")
local before = Garden.income(full)
local moved, out = Garden.tick(Garden.upgrade(full, "yard"), 20, 0)
assert(#out == 1 and #moved.yard == 7 and moved.pots[1].status == "empty", "walks out once there is room")
assert(Garden.income(moved) > before, "and starts to earn")
local ids = {}
for _, walker in moved.yard do
	assert(not ids[walker.id], "every one has its own number")
	ids[walker.id] = true
end

-- Away for a while: 100 seconds, of which it was awake for 70.
local away = Garden.tick(Garden.plant(Garden.new(), 1, mushroom(3, false), 0, 30) :: any, 100, 100)
assert(away.waiting == 70 * Rarities[3].income, "earns from the moment it woke up")
local long = Garden.tick(away, 1e7, 1e7)
assert(long.waiting == Rarities[3].income * 3_600 * Garden.BASKET_HOURS, "until the basket is full")
assert((Garden.tick(Garden.take(long, 1) :: any, 1e7, 5)).waiting == long.waiting, "taking one out costs no coins")

assert(#Garden.DECOR == #Garden.UPGRADES.decor.prices, "every decoration has a name")
for id, most in { pots = Garden.MOST_POTS, yard = 24, water = 3, decor = 5 } do
	local new = Garden.new()
	local first, last = Garden.progress(new.levels, id)
	assert(last == most and first < last, `{id} says how far it goes`)
	while Garden.nextPrice(new, id) do
		new = Garden.upgrade(new, id)
	end
	assert(Garden.progress(new.levels, id) == most, `and {id} gets there`)
end
for id, upgrade in Garden.UPGRADES do
	local bought = Garden.new()
	for index, price in upgrade.prices do
		assert(Garden.nextPrice(bought, id) == price, "prices in order")
		assert(index == 1 or price > upgrade.prices[index - 1], "each step costs more")
		bought = Garden.upgrade(bought, id)
	end
	assert(Garden.nextPrice(bought, id) == nil, "until nothing is left")
end
assert(#Garden.upgrade(Garden.new(), "pots").pots == 4, "a new pot")
assert(Garden.sproutSeconds(Garden.upgrade(Garden.new(), "water"), 1) == 24, "faster")

local read = Garden.read(moved)
assert(#read.yard == 7 and read.nextId == 8 and #read.pots == 3 and read.levels.yard == 1, "comes back from a save")
assert(Garden.read(full).pots[1].status == "ready", "also one that waits")
assert(#Garden.read(nil).pots == 3, "a new player gets a new garden")
assert(
	not pcall(Garden.read, { levels = {}, pots = { { status = "odd" } }, yard = {}, waiting = 0 }),
	"rejects nonsense"
)
