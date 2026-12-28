local Fight = require("../src/shared/Fight")
local Kinds = require("../src/shared/Kinds")

assert(#Kinds == 201, "there are 200 kinds and a secret one")
local names, looks, perRarity = {}, {}, { 0, 0, 0, 0, 0, 0, 0 }
for _, kind in Kinds do
	local look = `{kind.palette} {kind.pattern}`
	assert(not names[kind.name], `two kinds are called {kind.name}`)
	assert(not looks[look], `two kinds look the same: {look}`)
	assert(table.find(Fight.STATS, kind.brewStat), "every potion gives a fight stat")
	names[kind.name], looks[look] = true, true
	perRarity[kind.rarity] += 1
end
assert(table.concat(perRarity, " ") == "60 50 40 25 15 10 1", "rarer groups have fewer kinds")
