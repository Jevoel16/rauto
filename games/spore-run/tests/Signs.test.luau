local Signs = require("../src/shared/Signs")

math.randomseed(1)
local roll = math.random

local warnings = { cap = "flat", gills = "dark", smell = "sour" }
local safe = { cap = "flat", spots = "none", gills = "pale", smell = "sweet" }
local bad = { cap = "flat", spots = "none", gills = "dark", smell = "sweet" }
assert(not Signs.isPoisonous(safe, warnings), "one warning is safe")
assert(Signs.isPoisonous(bad, warnings), "two warnings are poisonous")

for _ = 1, 200 do
	local today = Signs.newWarnings(roll)
	local count = 0
	for _ in today do
		count += 1
	end
	assert(count == 3, "three of the four signs carry a warning")
	assert(Signs.isPoisonous(Signs.lookFor(true, today, roll), today), "makes a poisonous one")
	assert(not Signs.isPoisonous(Signs.lookFor(false, today, roll), today), "makes a safe one")
end

assert(
	Signs.phrase("cap", "flat") == "a flat cap" and Signs.phrase("smell", "earthy") == "an earthy smell",
	"one thing"
)
assert(Signs.phrase("spots", "none") == "no spots" and Signs.phrase("gills", "dark") == "dark gills", "many things")
