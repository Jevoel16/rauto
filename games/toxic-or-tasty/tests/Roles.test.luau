local Roles = require("../src/shared/Roles")

assert(Roles.next("none", "brewed") == "witch", "brewing makes a witch")
assert(Roles.next("none", "ate") == "forager", "eating makes a forager")
assert(Roles.next("witch", "switched") == "forager", "a witch can switch")
assert(Roles.next("forager", "switched") == "witch", "a forager can switch")
assert(Roles.next("none", "switched") == nil, "nothing to switch from")
assert(Roles.next("witch", "ate") == nil, "eating doesn't change a witch")

assert(Roles.level(0) == 0, "no level yet")
assert(Roles.level(1) == 1, "level 1 at the first one")
assert(Roles.level(9) == 1 and Roles.level(10) == 2, "level 2 at 10")
assert(Roles.level(99_999) == #Roles.LEVELS, "stops at the last level")

assert(Roles.perk(0) == 1, "no perk without a level")
assert(Roles.perk(10) == 2, "level 10 doubles the perk")
