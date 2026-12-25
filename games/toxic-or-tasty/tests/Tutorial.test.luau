local Tutorial = require("../src/shared/Tutorial")

assert(Tutorial.next("find", "picked") == "read", "picking comes first")
assert(Tutorial.next("read", "opened") == "decide", "then reading the signs")
assert(Tutorial.next("decide", "used") == "done", "then deciding")
assert(Tutorial.next("read", "used") == "done", "using one early also finishes")
for _, step in { "find", "read", "decide" } :: { any } do
	assert(Tutorial.next(step, "skipped") == "done", "every step can be skipped")
end
assert(Tutorial.next("find", "opened") == nil, "an empty basket teaches nothing")
assert(Tutorial.next("done", "picked") == nil, "never starts again")
