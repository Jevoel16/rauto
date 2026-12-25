local Kinds = require("../src/shared/Kinds")

assert(#Kinds == 200, "there are 200 kinds")
local names, looks, perRarity = {}, {}, { 0, 0, 0, 0, 0, 0 }
for _, kind in Kinds do
	local look = `{kind.palette} {kind.pattern}`
	assert(not names[kind.name], `two kinds are called {kind.name}`)
	assert(not looks[look], `two kinds look the same: {look}`)
	assert(kind.eatStat ~= kind.brewStat, "eating never gives away the potion")
	names[kind.name], looks[look] = true, true
	perRarity[kind.rarity] += 1
end
assert(table.concat(perRarity, " ") == "60 50 40 25 15 10", "rarer groups have fewer kinds")
