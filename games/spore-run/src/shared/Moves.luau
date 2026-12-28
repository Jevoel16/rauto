-- How a player fights, as joint angles in degrees. Every avatar has these joints, so nothing has to be uploaded.
export type Angles = { number }
export type Pose = { [string]: Angles }
type Key = { at: number, pose: Pose }
export type Move = { seconds: number, lift: number, keys: { Key } }

local Moves = {}

-- Three hits in a row, then the first again: over the head, from the side, and a spin.
Moves.COMBO = { "slam", "sweep", "spin" }
-- Someone who waits longer than this starts over.
Moves.COMBO_SECONDS = 1.1

-- lift: how high the body jumps, in studs.
Moves.MOVES = {
	slam = {
		seconds = 0.42,
		lift = 0.5,
		keys = {
			{
				at = 0,
				pose = {
					RightShoulder = { 150, 0, 8 },
					RightElbow = { 60 },
					RightWrist = { 20 },
					LeftShoulder = { 150, 0, -8 },
					LeftElbow = { 60 },
					Waist = { 16 },
					Neck = { 10 },
				},
			},
			{
				at = 0.08,
				pose = {
					RightShoulder = { 188, 0, 4 },
					RightElbow = { 35 },
					RightWrist = { 25 },
					LeftShoulder = { 188, 0, -4 },
					LeftElbow = { 35 },
					Waist = { 24 },
					Neck = { 14 },
				},
			},
			{
				at = 0.17,
				pose = {
					RightShoulder = { 66, 0, -8 },
					RightElbow = { 8 },
					RightWrist = { -72 },
					LeftShoulder = { 66, 0, 8 },
					LeftElbow = { 8 },
					Waist = { -38 },
					Neck = { 20 },
				},
			},
			{
				at = 0.42,
				pose = {
					RightShoulder = { 46, 0, 6 },
					RightElbow = { 60 },
					RightWrist = { -30 },
					LeftShoulder = { 48, 0, -4 },
					LeftElbow = { 60 },
					Waist = { -12 },
					Neck = { 6 },
				},
			},
		},
	},
	sweep = {
		seconds = 0.42,
		lift = 0,
		keys = {
			{
				at = 0,
				pose = {
					RightShoulder = { 80, 0, 40 },
					RightElbow = { 40 },
					RightWrist = { -40 },
					LeftShoulder = { 60, 0, 10 },
					LeftElbow = { 70 },
					Waist = { -4, -50, 0 },
					Neck = { 0, 40, 0 },
				},
			},
			{
				at = 0.08,
				pose = {
					RightShoulder = { 84, 0, 55 },
					RightElbow = { 30 },
					RightWrist = { -55 },
					LeftShoulder = { 40, 0, 10 },
					LeftElbow = { 80 },
					Waist = { -4, -75, 0 },
					Neck = { 0, 60, 0 },
				},
			},
			{
				at = 0.2,
				pose = {
					RightShoulder = { 88, 0, -20 },
					RightElbow = { 5 },
					RightWrist = { -70 },
					LeftShoulder = { -20, 0, -50 },
					LeftElbow = { 40 },
					Waist = { -14, 62, 0 },
					Neck = { 4, -50, 0 },
				},
			},
			{
				at = 0.42,
				pose = {
					RightShoulder = { 60, 0, 0 },
					RightElbow = { 60 },
					RightWrist = { -30 },
					LeftShoulder = { 30, 0, -20 },
					LeftElbow = { 60 },
					Waist = { -8, 10, 0 },
					Neck = { 2, -8, 0 },
				},
			},
		},
	},
	spin = {
		seconds = 0.46,
		lift = 1.6,
		keys = {
			{
				at = 0,
				pose = {
					Root = { 0, 0, 0 },
					RightShoulder = { 80, 0, 60 },
					RightElbow = { 20 },
					RightWrist = { -60 },
					LeftShoulder = { 40, 0, -60 },
					LeftElbow = { 20 },
					Waist = { -6, -30, 0 },
					RightHip = { 10 },
					RightKnee = { -20 },
					LeftHip = { 10 },
					LeftKnee = { -20 },
				},
			},
			{
				at = 0.24,
				pose = {
					Root = { 0, 300, 0 },
					RightShoulder = { 88, 0, 70 },
					RightElbow = { 0 },
					RightWrist = { -75 },
					LeftShoulder = { 60, 0, -80 },
					LeftElbow = { 10 },
					Waist = { -10, 30, 0 },
					RightHip = { 50 },
					RightKnee = { -80 },
					LeftHip = { 25 },
					LeftKnee = { -60 },
				},
			},
			{
				at = 0.46,
				-- All the way around, so it ends where it began.
				pose = {
					Root = { 0, 360, 0 },
					RightShoulder = { 60, 0, 10 },
					RightElbow = { 40 },
					RightWrist = { -30 },
					LeftShoulder = { 40, 0, -20 },
					LeftElbow = { 50 },
					Waist = { -12, 0, 0 },
					RightHip = { 0 },
					RightKnee = { 0 },
					LeftHip = { 0 },
					LeftKnee = { 0 },
				},
			},
		},
	},
	hurt = {
		seconds = 0.4,
		lift = 0,
		keys = {
			{
				at = 0,
				pose = { Waist = { 0 }, Neck = { 0 }, RightShoulder = { 30, 0, 20 }, LeftShoulder = { 30, 0, -20 } },
			},
			{
				at = 0.1,
				pose = {
					Waist = { 30, 0, 10 },
					Neck = { 26 },
					RightShoulder = { -30, 0, 60 },
					LeftShoulder = { -30, 0, -60 },
				},
			},
			{
				at = 0.4,
				pose = { Waist = { 0 }, Neck = { 0 }, RightShoulder = { 30, 0, 20 }, LeftShoulder = { 30, 0, -20 } },
			},
		},
	},
} :: { [string]: Move }

-- Between two hits: the mallet rests over the shoulder, and the other fist is up. The legs keep walking.
function Moves.guard(time: number): Pose
	local bob = math.sin(time * 6)
	return {
		RightShoulder = { 34 + bob * 4, 0, 30 },
		RightElbow = { 88 },
		RightWrist = { 14 },
		LeftShoulder = { 50 - bob * 4, 0, -4 },
		LeftElbow = { 78 },
		Waist = { -8 + bob * 2, -16, 0 },
		Neck = { 4, 14, 0 },
	}
end

-- The pose of a move at a moment.
function Moves.at(move: Move, time: number): Pose
	local before, after = move.keys[1], move.keys[#move.keys]
	for index = 2, #move.keys do
		if time <= move.keys[index].at then
			before, after = move.keys[index - 1], move.keys[index]
			break
		end
	end
	local share = math.clamp((time - before.at) / math.max(after.at - before.at, 1e-6), 0, 1)
	share = share * share * (3 - 2 * share)
	local pose: Pose = {}
	for joint, to in after.pose do
		local from = before.pose[joint]
		local angles = {}
		for axis = 1, 3 do
			local a, b = from[axis] or 0, to[axis] or 0
			angles[axis] = a + (b - a) * share
		end
		pose[joint] = angles
	end
	return pose
end

-- How high the body is at a moment. On the ground at the start and at the end.
function Moves.lift(move: Move, time: number): number
	return move.lift * math.sin(math.clamp(time / move.seconds, 0, 1) * math.pi)
end

-- The place in the combo of the next hit.
function Moves.nextHit(last: number, secondsSince: number): number
	return if secondsSince > Moves.COMBO_SECONDS then 1 else last % #Moves.COMBO + 1
end

return Moves
