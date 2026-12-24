local Coins = require("../src/shared/Coins")

assert(Coins.add(5, 10) == 15, "adds the amount")
assert(Coins.add(Coins.MAX, 1) == Coins.MAX, "stops at the maximum")
assert(not pcall(Coins.add, 5, -1), "rejects a negative amount")
assert(not pcall(Coins.add, 5, 0.5), "rejects a fraction")
assert(not pcall(Coins.add, 5, 0 / 0), "rejects NaN")
