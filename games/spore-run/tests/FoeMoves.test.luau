local FoeMoves = require("../src/shared/FoeMoves")

local function at(changes: { [string]: any }): any
	local input: any =
		{ time = 1, wait = -9, windUp = 0.8, attack = "stomp", sinceHurt = 9, walking = 0, ending = nil, sinceEnd = 0 }
	for key, value in changes do
		input[key] = value
	end
	return FoeMoves.at(input)
end

for _, attack in FoeMoves.ATTACKS do
	local highest = 0
	for wait = -0.6, 0.8, 0.01 do
		local motion = at({ attack = attack, wait = wait })
		assert(motion.tall > 0.4 and motion.tall < 1.6, `a {attack} never squashes it flat`)
		assert(motion.up >= 0, `a {attack} stays above the ground`)
		assert(#motion.fists == 2 and #motion.steps == 2, "two of each")
		highest = math.max(highest, motion.up)
	end
	assert(at({ attack = attack, wait = 1e-4 }).up < 0.05, `a {attack} is on the ground when it hits`)
	local start = at({ attack = attack, wait = 0.8 })
	assert(math.abs(start.lean) < 0.1 and math.abs(start.spin) < 0.1, `a {attack} starts from standing`)
	assert(attack ~= "stomp" or highest > 3, "a stomp jumps high")
end
assert(math.abs(at({ attack = "spin", wait = 1e-6 }).spin / (math.pi * 2) % 1 - 1) < 0.01, "a spin ends facing forward")
assert(at({ attack = "headbutt", wait = 0.2 }).lean > 0.6, "leans back first")
assert(at({ attack = "headbutt", wait = 1e-6 }).lean < -1, "then slams forward")

assert(at({ sinceHurt = 0.16 }).lean > at({}).lean + 0.3, "a bonk pushes it back")
assert(at({ ending = "beaten", sinceEnd = 1 }).lean > 1.5, "a beaten one ends on its back")
assert(at({ ending = "proud", sinceEnd = 1 }).lean == 0, "a proud one doesn't")

local seen = {}
for hitsAt = 0, 30, 0.37 do
	seen[FoeMoves.attackOf(hitsAt)] = true
	assert(FoeMoves.attackOf(hitsAt) == FoeMoves.attackOf(hitsAt), "the same on every screen")
end
assert(seen.stomp and seen.headbutt and seen.spin, "all three happen")
