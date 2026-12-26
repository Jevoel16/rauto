local Garden = require("../src/shared/Garden")
local Tutorial = require("../src/shared/Tutorial")

local ORDER = { "picked", "planted", "woke", "collected", "bought", "chose", "opened", "used" }
local step: any = "find"
for _, event in ORDER :: { any } do
	if step ~= "done" then
		assert(Tutorial.next(step, "skipped") == "done", "every step can be skipped")
	end
	step = assert(Tutorial.next(step, event), `{event} moves on from {step}`)
end
assert(step == "done", "the last one finishes it")
assert(Tutorial.next("read", "used") == "done", "using one early also finishes")
assert(Tutorial.next("find", "opened") == nil, "an empty basket teaches nothing")
assert(Tutorial.next("plant", "used") == nil, "eating the first one doesn't skip the garden")
assert(Tutorial.next("done", "picked") == nil, "never starts again")

assert(Tutorial.isInGarden("grow") and not Tutorial.isInGarden("role"), "the role comes after the garden")
assert(Tutorial.isStep("find") and not Tutorial.isStep("fly") and not Tutorial.isStep(nil), "knows its steps")
assert(Tutorial.REWARD >= assert(Garden.nextPrice(Garden.new(), "beds")), "the reward pays for the first bed")
