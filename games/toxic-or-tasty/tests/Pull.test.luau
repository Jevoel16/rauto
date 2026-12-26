local Pull = require("../src/shared/Pull")

local pull = { crossing = 1, zoneStart = 0.4, zoneWidth = 0.2 }
assert(Pull.position(pull, 0) == 0 and Pull.position(pull, 1) == 1, "slides from one end to the other")
assert(Pull.position(pull, 1.5) == 0.5 and Pull.position(pull, 2) == 0, "and back again")
assert(Pull.isCareful(pull, 0.5) and Pull.isCareful(pull, 1.5), "careful inside the zone, both ways")
assert(not Pull.isCareful(pull, 0.1) and not Pull.isCareful(pull, 0.9), "rough outside the zone")

assert(Pull.isBelievable(2, 2.3), "a normal delay is fine")
assert(not Pull.isBelievable(3, 2), "can't stop in the future")
assert(not Pull.isBelievable(0.5, 5), "can't pick an old moment")
assert(not Pull.isBelievable(9, 9), "too late")
for _, bad in { "2", -1, 0 / 0, false } :: { any } do
	assert(not Pull.isBelievable(bad, 2), "rejects a bad time")
end

for rarity = 1, 6 do
	for _, rolled in { 1, 100 } do
		local function roll()
			return rolled
		end
		local made, gloved = Pull.new(rarity, roll, 0), Pull.new(rarity, roll, 80)
		assert(gloved.zoneWidth > made.zoneWidth and gloved.zoneWidth < 0.5, "gloves make it easier, not free")
		assert(gloved.zoneStart + gloved.zoneWidth <= 0.9 + 1e-9, "the wide zone stays on the bar too")
		assert(made.crossing > 0.5 and made.zoneWidth > 0.1, "every rarity can be done")
		assert(made.zoneStart >= 0.2 and made.zoneStart + made.zoneWidth <= 0.9 + 1e-9, "the zone stays on the bar")
	end
end
