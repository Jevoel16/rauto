local Builds = require("../src/shared/Builds")
local Tycoon = require("../src/shared/Tycoon")

local fresh = Tycoon.newSave()
local first = assert(Tycoon.buyNext(fresh), "the first build is free")
assert(first.built == 1 and first.coins == 0, "builds the first one")
assert(fresh.built == 0, "leaves the old save alone")
assert(Tycoon.buyNext({ coins = 29, built = 1 }) == nil, "rejects a build the player can't afford")

local second = assert(Tycoon.buyNext({ coins = 31, built = 1 }), "buys the second build")
assert(second.coins == 1 and second.built == 2, "takes the price")
assert(Tycoon.buyNext({ coins = 1e9, built = #Builds }) == nil, "stops after the last build")

assert(Tycoon.income({ coins = 0, built = 0 }, true) == 0, "no builds, no income")
assert(Tycoon.income({ coins = 0, built = 3 }, false) == 10, "adds up the builds")
assert(Tycoon.income({ coins = 0, built = 3 }, true) == 20, "doubles with the pass")

assert(Tycoon.fill(0, 10) == 10, "fills by one second of income")
assert(Tycoon.fill(2_995, 10) == 3_000, "stops when the collector is full")
assert(Tycoon.fill(6_000, 10) == 6_000, "never takes waiting coins away")
assert(Tycoon.collect({ coins = 5, built = 2 }, 10).coins == 15, "collects waiting coins")

assert(Tycoon.readSave(nil).built == 0, "a new player starts fresh")
assert(Tycoon.readSave({ coins = 7, built = 99 }).built == #Builds, "caps the number of builds")
for _, bad in
	{ "text", {}, { coins = -1, built = 0 }, { coins = 0 / 0, built = 0 }, { coins = 1, built = 0.5 } } :: { any }
do
	assert(not pcall(Tycoon.readSave, bad), "rejects a broken save")
end

-- Plays the whole game, buying each build as soon as it is affordable.
local save, seconds, builtInFiveMinutes = Tycoon.newSave(), 0, 0
while save.built < #Builds do
	local bought = Tycoon.buyNext(save)
	if bought then
		save = bought
		if seconds <= 300 then
			builtInFiveMinutes = save.built
		end
	else
		save = Tycoon.collect(save, Tycoon.income(save, false))
		seconds += 1
	end
end
print(`{builtInFiveMinutes} builds in 5 minutes, all of them in {math.round(seconds / 60)} minutes`)
assert(builtInFiveMinutes >= 5, "the first five minutes are too slow")
assert(seconds >= 15 * 60 and seconds <= 30 * 60, "the whole game should take 15 to 30 minutes")
