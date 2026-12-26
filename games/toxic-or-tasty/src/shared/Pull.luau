local Signs = require("./Signs")

-- A marker slides back and forth along a bar. Stopping it inside the zone is a careful pull.
export type Pull = { crossing: number, zoneStart: number, zoneWidth: number }

local Pull = {}

Pull.LIMIT = 8
-- How far the client's clock may lag behind the server's, in seconds.
Pull.LAG = 1.5

-- Rarer mushrooms have a faster marker and a smaller zone. Gloves widen it by some percent.
function Pull.new(rarity: number, roll: Signs.Roll, gloves: number): Pull
	local width = (0.26 - rarity * 0.025) * (1 + gloves / 100)
	return {
		crossing = 1.5 - rarity * 0.12,
		zoneWidth = width,
		zoneStart = 0.2 + roll(100) / 100 * (0.7 - width),
	}
end

-- Where the marker is, from 0 to 1, some seconds after the start.
function Pull.position(pull: Pull, seconds: number): number
	return 1 - math.abs(seconds / pull.crossing % 2 - 1)
end

function Pull.isCareful(pull: Pull, seconds: number): boolean
	local position = Pull.position(pull, seconds)
	return position >= pull.zoneStart and position <= pull.zoneStart + pull.zoneWidth
end

-- The client says when it stopped. The server only accepts a time that could be true.
function Pull.isBelievable(claimed: any, actual: number): boolean
	return type(claimed) == "number"
		and claimed >= 0
		and claimed <= actual + 0.1
		and claimed >= actual - Pull.LAG
		and claimed <= Pull.LIMIT
end

return Pull
