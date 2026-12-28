local Hunt = require("../src/shared/Hunt")
local Portal = require("../src/shared/Portal")

assert(Portal.next("hidden", "entered") == "occupied", "one player steps in")
assert(Portal.next("occupied", "entered") == nil, "a second player can't")
assert(Portal.next("occupied", "finished") == "closed", "closes after the trip")
assert(Portal.next("hidden", "finished") == nil, "waits until somebody finds it")
assert(Portal.next("closed", "entered") == nil, "a closed portal stays closed")

local hour, left = Portal.at(7_200)
assert(hour == 2 and left == 3_600, "a new one at the full hour")
hour, left = Portal.at(7_199)
assert(hour == 1 and left == 1, "and not a second before")

assert(#Hunt.RARITIES == 10 and Hunt.SECONDS == 300, "ten mushrooms in five minutes")
assert(Hunt.next("searching", "filled") == "complete", "a full basket ends it")
assert(Hunt.most(3) == 3 and Hunt.most(17) == 10 and Hunt.most(-1) == 0, "no more than fits, or than there are")
assert(Hunt.next("searching", "left") == "home", "so does going home")
assert(Hunt.next("searching", "timeUp") == "late", "and the clock")
assert(Hunt.next("complete", "timeUp") == nil, "the clock can't take back a win")
assert(Hunt.next("late", "left") == nil and Hunt.next("home", "timeUp") == nil, "an end is final")
assert(Hunt.keeps("complete") and Hunt.keeps("home") and not Hunt.keeps("late"), "too late means empty hands")

assert(
	Hunt.bossSpeed(300, 300, 60) == 30 and Hunt.bossSpeed(0, 300, 60) == 72,
	"from half the speed to more than all of it"
)
local slower = 0
for rest = 300, 0, -20 do
	local speed = Hunt.bossSpeed(rest, 300, 18)
	assert(speed > slower, "faster and faster")
	slower = speed
end
