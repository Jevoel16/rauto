local Holidays = require("../src/shared/Holidays")
local Portal = require("../src/shared/Portal")

assert(Portal.next("hidden", "entered") == "occupied", "one player steps in")
assert(Portal.next("occupied", "entered") == nil, "a second player can't")
assert(Portal.next("occupied", "finished") == "closed", "closes after the trip")
assert(Portal.next("hidden", "faded") == "closed", "fades when the holiday ends")
assert(Portal.next("occupied", "faded") == nil, "never fades with someone inside")
assert(Portal.next("closed", "entered") == nil, "a closed portal stays closed")

assert(Holidays.on(12, 25) == "Christmas", "Christmas Day is a holiday")
assert(Holidays.on(12, 27) == nil, "the day after the range isn't")
assert(Holidays.on(10, 31) == "Halloween", "the last day counts")
assert(Holidays.on(6, 25) == nil, "a normal day")
