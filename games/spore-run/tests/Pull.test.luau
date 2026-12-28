local Pull = require("../src/shared/Pull")

local pull = { crossing = 1, zoneStart = 0.4, zoneWidth = 0.2 }
assert(Pull.position(pull, 0) == 0 and Pull.position(pull, 1) == 1, "slides from one end to the other")
assert(Pull.position(pull, 1.5) == 0.5 and Pull.position(pull, 2) == 0, "and back again")
assert(Pull.isHit(pull, 0.5) and Pull.isHit(pull, 1.5), "a hit inside the zone, both ways")
assert(not Pull.isHit(pull, 0.1) and not Pull.isHit(pull, 0.9), "a miss outside the zone")
