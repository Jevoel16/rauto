local Pull = require("./Pull")
local Rarities = require("./Rarities")

-- Brewing plays one bar after another. Each hit makes the potion stronger.
local Brew = {}

type Bars = { crossing: number, width: number, zones: { number } }

-- Seconds between two bars, to show whether the last one was a hit.
Brew.GAP = 0.45
-- A bar that isn't stopped in time is a miss.
Brew.LIMIT = 6
-- A slow connection may add this many seconds to a whole brew.
local LAG = 3

-- In the same order as Rarities. Always the same, so players can learn them by heart.
-- crossing: seconds from one end to the other. width and zones: where the yellow part is, from 0 to 1.
local BARS: { Bars } = {
	{ crossing = 1.5, width = 0.24, zones = { 0.5, 0.25 } },
	{ crossing = 1.4, width = 0.22, zones = { 0.35, 0.65, 0.45 } },
	{ crossing = 1.25, width = 0.2, zones = { 0.6, 0.25, 0.7, 0.4 } },
	{ crossing = 1.1, width = 0.18, zones = { 0.3, 0.7, 0.45, 0.6, 0.2 } },
	{ crossing = 1, width = 0.16, zones = { 0.55, 0.2, 0.72, 0.35, 0.65, 0.45 } },
	{ crossing = 0.9, width = 0.14, zones = { 0.4, 0.74, 0.22, 0.6, 0.3, 0.7, 0.5 } },
	{ crossing = 0.8, width = 0.13, zones = { 0.7, 0.3, 0.55, 0.2, 0.75, 0.4, 0.62, 0.48 } },
}

function Brew.bars(rarity: number): { Pull.Pull }
	local look, bars = BARS[rarity], {}
	for index, start in look.zones do
		bars[index] = { crossing = look.crossing, zoneStart = start, zoneWidth = look.width }
	end
	return bars
end

-- How long a player may take for all of them.
function Brew.longest(rarity: number): number
	return #BARS[rarity].zones * (Brew.LIMIT + Brew.GAP) + LAG
end

-- The client says when it stopped each bar. Times that can't be true count as no hits at all.
function Brew.hits(rarity: number, stops: any, elapsed: number): number
	local bars = Brew.bars(rarity)
	if type(stops) ~= "table" or #stops ~= #bars then
		return 0
	end
	local hits, total = 0, (#bars - 1) * Brew.GAP
	for index, bar in bars do
		local seconds = stops[index]
		if type(seconds) ~= "number" or not (seconds >= 0 and seconds <= Brew.LIMIT) then
			return 0
		end
		total += seconds
		if Pull.isCareful(bar, seconds) then
			hits += 1
		end
	end
	return if total <= elapsed + 0.1 and total >= elapsed - LAG then hits else 0
end

-- Half the normal strength without a hit, one and a half times with all of them.
function Brew.strength(rarity: number, hits: number): number
	return math.round(Rarities[rarity].potion * (0.5 + hits / #BARS[rarity].zones))
end

-- The weakest and the strongest potion of a rarity.
function Brew.range(rarity: number): (number, number)
	return Brew.strength(rarity, 0), Brew.strength(rarity, #BARS[rarity].zones)
end

-- Points of a fight stat that a potion adds for good.
function Brew.gain(strength: number): number
	return math.max(1, math.round(strength / 5))
end

return Brew
