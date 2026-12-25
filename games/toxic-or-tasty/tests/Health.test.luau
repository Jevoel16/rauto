local Health = require("../src/shared/Health")

local sick: any = Health.poison(Health.healthy(), 20)
assert(sick.status == "poisoned" and sick.strength == 20, "healthy to poisoned")
assert((Health.poison(sick, 10) :: any).strength == 20, "keeps the worse poison")
assert((Health.poison(sick, 50) :: any).strength == 50, "takes the worse poison")

assert((Health.cure(sick, 15) :: any).strength == 5, "a weak potion helps a little")
assert(Health.cure(sick, 20).status == "healthy", "a strong potion cures")
assert(Health.cure(Health.healthy(), 20).status == "healthy", "nothing to cure")

assert((Health.tick(sick, 1) :: any).secondsLeft == 599, "wears off over time")
assert(Health.tick(sick, 600).status == "healthy", "is gone after 10 minutes")
assert(Health.tick(Health.healthy(), 1).status == "healthy", "stays healthy")
