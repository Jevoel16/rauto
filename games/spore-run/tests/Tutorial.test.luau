local Tutorial = require("../src/shared/Tutorial")

local step = "find"
for _, event in { "picked", "planted", "woke", "collected", "bought" } do
	assert(Tutorial.isOn(step :: any), "still learning")
	step = Tutorial.next(step :: any, event :: any) :: any
	assert(step, `{event} is the next step`)
end
assert(step == "done" and not Tutorial.isOn("done"), "ends after the first pot")
for _, from in { "find", "plant", "wake", "collect", "grow" } do
	assert(Tutorial.next(from :: any, "skipped") == "done", "can always be skipped")
end
assert(Tutorial.next("find", "planted") == nil and Tutorial.next("done", "picked") == nil, "nothing out of order")
assert(Tutorial.isStep("wake") and not Tutorial.isStep("read") and not Tutorial.isStep(5), "knows its steps")
