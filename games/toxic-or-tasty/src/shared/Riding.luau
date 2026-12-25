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

return Riding
