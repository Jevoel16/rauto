local Riding = require("../src/shared/Riding")

assert(Riding.next("walking", "mountBroom") == "broom", "gets on a broom")
assert(Riding.next("walking", "mountBoar") == "boar", "gets on a boar")
assert(Riding.next("broom", "dismount") == "walking", "gets off a broom")
assert(Riding.next("boar", "dismount") == "walking", "gets off a boar")
assert(Riding.next("broom", "mountBoar") == nil, "can't ride two things at once")
assert(Riding.next("walking", "dismount") == nil, "nothing to get off")

assert(Riding.climbSpeed(12, 20, 34) == 12, "a broom rises freely below its height limit")
assert(Riding.climbSpeed(12, 34, 34) == 0, "and stops at the limit, also over steps")
assert(Riding.climbSpeed(-6, 40, 34) == -6, "it can still go down from above it")
