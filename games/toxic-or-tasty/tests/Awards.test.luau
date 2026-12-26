local Awards = require("../src/shared/Awards")
local Kinds = require("../src/shared/Kinds")
local Profile = require("../src/shared/Profile")
local Zones = require("../src/shared/Zones")

assert(#Awards.LIST >= 30, "at least 30 achievements")
local ids, names = {}, {}
for _, award in Awards.LIST do
	assert(not ids[award.id] and not names[award.name], `{award.id} is used twice`)
	ids[award.id], names[award.name] = true, true
	assert(award.goal >= 1 and award.coins > 0, `{award.id} has a goal and a reward`)
	assert(award.count(Profile.new()) == 0, `{award.id} starts at 0`)
end

local new = Profile.new()
local same, none = Awards.collect(new)
assert(same == new and #none == 0, "a new player has none")

local picked = Profile.tally(new, "picked")
local paid, first = Awards.collect(picked)
assert(#first == 1 and first[1].id == "pick1" and paid.coins == first[1].coins, "pays for the first mushroom")
assert(picked.coins == 0 and next(picked.awards) == nil, "the old profile isn't changed")
local again, second = Awards.collect(paid)
assert(again == paid and #second == 0, "pays once")
assert(#select(2, Awards.collect(Profile.read(paid))) == 0, "and not again after rejoining")

-- Everything at its highest, to prove that each achievement can be reached.
local full = Profile.new()
for _, name in Profile.TALLIES do
	full = Profile.tally(full, name, 1_000_000)
end
for _, gate in Zones.GATES do
	full.zones[gate.id] = true
end
full.points.speed = Profile.MAX_POINTS
full.levels = { basket = 3, boots = 3, lens = 2, gloves = 3, can = 3, musicBox = 1, cauldron = 1 }
for number in Kinds do
	full.notebook[tostring(number)] = { eaten = false, brewed = false }
end
math.randomseed(1)
while #Profile.ridesOf(full) < 10 do
	full.rolls = { free = 1, paid = 0 }
	full = assert(Profile.roll(full, false, function(most)
		return math.random(1, most)
	end))
end
full.rides["The First Boar"] = true
local done, all = Awards.collect(full)
assert(#all == #Awards.LIST, `only {#all} of {#Awards.LIST} can be reached`)
assert(Awards.countDone(Awards.progress(done)) == #Awards.LIST, "all count as done")

-- Dying can take a stat below its goal again.
done.points.speed = 0
assert(Awards.countDone(Awards.progress(done)) == #Awards.LIST, "a finished one stays finished")
assert(Awards.countDone(Awards.progress(full)) == 0, "nothing counts as done before it is paid")

assert(Awards.rank(0) == 1 and Awards.rank(4) == 1 and Awards.rank(5) == 2, "ranks go up with achievements")
assert(Awards.rank(#Awards.LIST) == #Awards.RANKS, "the last rank needs all of them")
assert(Awards.rank(#Awards.LIST - 1) < #Awards.RANKS, "and not one less")
