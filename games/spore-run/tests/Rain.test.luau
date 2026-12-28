local Rain = require("../src/shared/Rain")

local isOn, left = Rain.at(0)
assert(isOn and left == Rain.SECONDS, "starts on the clock")
isOn, left = Rain.at(Rain.SECONDS)
assert(not isOn and left == Rain.EVERY - Rain.SECONDS, "stops after a minute")
isOn, left = Rain.at(Rain.EVERY - 1)
assert(not isOn and left == 1, "counts down to the next one")
assert(Rain.at(Rain.EVERY * 12_345 + 5), "every time again")
