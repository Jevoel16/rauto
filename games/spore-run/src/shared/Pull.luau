-- A marker slides back and forth along a bar. Stopping it inside the zone is a hit. Brewing plays these.
export type Pull = { crossing: number, zoneStart: number, zoneWidth: number }

local Pull = {}

-- Where the marker is, from 0 to 1, some seconds after the start.
function Pull.position(pull: Pull, seconds: number): number
	return 1 - math.abs(seconds / pull.crossing % 2 - 1)
end

function Pull.isHit(pull: Pull, seconds: number): boolean
	local position = Pull.position(pull, seconds)
	return position >= pull.zoneStart and position <= pull.zoneStart + pull.zoneWidth
end

return Pull
