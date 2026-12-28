local Fight = require("../src/shared/Fight")
local Moves = require("../src/shared/Moves")

-- The joints of an R15 avatar. A typing mistake here would just not move.
local JOINTS = { Root = true, Waist = true, Neck = true }
for _, side in { "Left", "Right" } do
	for _, joint in { "Shoulder", "Elbow", "Wrist", "Hip", "Knee", "Ankle" } do
		JOINTS[side .. joint] = true
	end
end

for joint in Moves.guard(3) do
	assert(JOINTS[joint], `{joint} is a joint`)
end
for name, move in Moves.MOVES do
	assert(move.keys[1].at == 0 and move.keys[#move.keys].at == move.seconds, `{name} starts and ends on time`)
	for index, key in move.keys do
		assert(index == 1 or key.at > move.keys[index - 1].at, `{name} goes forward`)
		for joint in key.pose do
			assert(JOINTS[joint], `{joint} is a joint`)
			assert(move.keys[1].pose[joint], `{name} moves {joint} from the start`)
		end
	end
	assert(math.abs(Moves.lift(move, 0)) < 1e-9 and math.abs(Moves.lift(move, move.seconds)) < 1e-6, "lands again")
	for time = 0, move.seconds + 0.1, 0.01 do
		for joint, angles in Moves.at(move, time) do
			assert(#angles == 3 and angles[1] == angles[1], `{name} knows where {joint} is`)
		end
	end
end
for _, name in Moves.COMBO do
	assert(Moves.MOVES[name].seconds < Fight.BONK_GAP + 0.1, `{name} is as fast as the bonks`)
end

local spin = Moves.MOVES.spin
assert(Moves.at(spin, 0).Root[2] == 0 and Moves.at(spin, 9).Root[2] == 360, "a spin goes all the way around")
assert(Moves.nextHit(0, 99) == 1 and Moves.nextHit(1, 0.5) == 2, "hits follow each other")
assert(Moves.nextHit(3, 0.5) == 1 and Moves.nextHit(2, 5) == 1, "and start over at the end or after a break")
