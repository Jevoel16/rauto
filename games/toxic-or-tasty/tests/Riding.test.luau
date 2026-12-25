local Riding = require("../src/shared/Riding")

assert(Riding.next("walking", "mountBroom") == "broom", "gets on a broom")
assert(Riding.next("walking", "mountBoar") == "boar", "gets on a boar")
assert(Riding.next("broom", "dismount") == "walking", "gets off a broom")
assert(Riding.next("boar", "dismount") == "walking", "gets off a boar")
assert(Riding.next("broom", "mountBoar") == nil, "can't ride two things at once")
assert(Riding.next("walking", "dismount") == nil, "nothing to get off")
