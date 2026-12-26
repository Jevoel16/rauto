local Brew = require("../src/shared/Brew")
local Pull = require("../src/shared/Pull")
local Rarities = require("../src/shared/Rarities")

-- The first moment the marker is in the middle of each zone.
local function perfect(rarity: number): ({ number }, number)
	local stops, total = {}, 0
	for index, bar in Brew.bars(rarity) do
		stops[index] = (bar.zoneStart + bar.zoneWidth / 2) * bar.crossing
		total += stops[index] + (if index > 1 then Brew.GAP else 0)
	end
	return stops, total
end

local lastCount, lastBest = 0, 0
for rarity in Rarities do
	local bars = Brew.bars(rarity)
	assert(#bars > lastCount, "rarer ones have more bars")
	lastCount = #bars
	for index, bar in bars do
		assert(bar.zoneStart >= 0.15 and bar.zoneStart + bar.zoneWidth <= 0.92, "every zone is on the bar")
		assert(Pull.isCareful(bar, (bar.zoneStart + 0.01) * bar.crossing), "and can be hit")
		assert(Brew.bars(rarity)[index].zoneStart == bar.zoneStart, "the bars never change")
	end
	local stops, total = perfect(rarity)
	assert(Brew.hits(rarity, stops, total + 0.3) == #bars, "all of them can be hit")
	assert(total < Brew.longest(rarity), "in time")
	stops[1] = 0
	assert(Brew.hits(rarity, stops, total) == #bars - 1, "a miss costs one hit")
	for hits = 1, #bars do
		assert(Brew.strength(rarity, hits) > Brew.strength(rarity, hits - 1), "every hit makes it stronger")
	end
	local weakest, strongest = Brew.range(rarity)
	local normal = Rarities[rarity].potion
	assert(weakest == math.round(normal / 2) and strongest == math.round(normal * 1.5), "from half to 1.5")
	assert(strongest >= lastBest and strongest <= 100, "a save accepts the strongest one")
	lastBest = strongest
end

local good, seconds = perfect(1)
assert(Brew.hits(1, good, seconds - 1) == 0, "can't stop in the future")
assert(Brew.hits(1, good, seconds + 10) == 0, "can't take a break and send perfect times")
assert(Brew.hits(1, { good[1] }, seconds) == 0, "every bar needs a time")
assert(Brew.hits(1, { good[1], 0 / 0 }, seconds) == 0, "rejects a time that isn't a number")
for _, bad in { "1", 5, false } :: { any } do
	assert(Brew.hits(1, bad, seconds) == 0 and Brew.hits(1, { bad, bad }, seconds) == 0, "rejects nonsense")
end
assert(Brew.hits(1, nil, seconds) == 0, "no answer is no hits")
assert(Brew.gain(5) == 1 and Brew.gain(30) == 6 and Brew.gain(75) == 15, "stronger potions add more")
