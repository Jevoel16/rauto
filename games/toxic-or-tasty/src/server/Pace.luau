-- How far a player may still move, in studs. It refills at their speed, so a slow connection is fine
-- but a jump across the forest isn't.
export type Pace = { x: number, z: number, speed: number, budget: number }

local Pace = {}

-- A little more than the real speed, for slopes and uneven clocks.
Pace.SLACK = 1.25
-- A player whose connection stalls this long, in seconds, still catches up.
Pace.STALL = 6

local function most(speed: number): number
	return speed * Pace.SLACK * Pace.STALL
end

function Pace.start(x: number, z: number, speed: number): Pace
	return { x = x, z = z, speed = speed, budget = most(speed) }
end

-- Returns the new pace, and whether the move was possible. If not, the old place stays the right one.
function Pace.step(pace: Pace, x: number, z: number, speed: number, seconds: number): (Pace, boolean)
	-- Someone who just got off a ride moved at the speed of the ride.
	local top = math.max(speed, pace.speed)
	local budget = math.min(pace.budget + top * Pace.SLACK * seconds, most(top))
	local moved = math.sqrt((x - pace.x) ^ 2 + (z - pace.z) ^ 2)
	if moved > budget then
		return { x = pace.x, z = pace.z, speed = speed, budget = budget }, false
	end
	return { x = x, z = z, speed = speed, budget = budget - moved }, true
end

return Pace
