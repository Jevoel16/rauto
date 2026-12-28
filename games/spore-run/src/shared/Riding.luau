local Rides = require("./Rides")

export type Status = "walking" | Rides.Type
export type Event = "mountBroom" | "mountBoar" | "dismount"

local transitions: { [Status]: { [Event]: Status } } = {
	walking = { mountBroom = "broom", mountBoar = "boar" },
	broom = { dismount = "walking" },
	boar = { dismount = "walking" },
}

local Riding = {}

function Riding.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Stops a broom from rising past its height limit, whether the rider steers up or something below lifts it.
function Riding.climbSpeed(wanted: number, y: number, ceiling: number): number
	return if y >= ceiling then math.min(wanted, 0) else wanted
end

return Riding
