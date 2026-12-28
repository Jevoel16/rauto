local Pace = require("../src/server/Pace")

local WALK, RIDE = 16, 60

local pace, fine = Pace.start(0, 0, WALK), true
for second = 1, 120 do
	pace, fine = Pace.step(pace, second * WALK, 0, WALK, 1)
	assert(fine, "walking at full speed is always fine")
end

local stalled, caughtUp = Pace.step(Pace.start(0, 0, WALK), WALK * 5, 0, WALK, 5)
assert(caughtUp, "catching up after a stall of 5 seconds is fine")
assert(stalled.x == WALK * 5, "and moves the known place")

local jumped, allowed = Pace.step(Pace.start(0, 0, WALK), 400, 0, WALK, 1)
assert(not allowed, "a jump across the forest isn't")
assert(jumped.x == 0 and jumped.z == 0, "the known place stays")
assert(select(2, Pace.step(jumped, WALK, 0, WALK, 1)), "walking on from there is fine again")

local hopper, hops = Pace.start(0, 0, WALK), 0
for _ = 1, 60 do
	local ok
	hopper, ok = Pace.step(hopper, hopper.x + 60, 0, WALK, 1)
	hops += if ok then 1 else 0
end
assert(hopper.x <= WALK * Pace.SLACK * (60 + Pace.STALL), "small hops are no faster than running")
assert(hops < 25, "so most of them are refused")

local rider = Pace.step(Pace.start(0, 0, RIDE), RIDE, 0, RIDE, 1)
assert(select(2, Pace.step(rider, RIDE * 2, 0, WALK, 1)), "getting off a ride isn't a jump")
