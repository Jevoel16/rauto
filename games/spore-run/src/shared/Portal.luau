export type Status = "hidden" | "occupied" | "closed"
export type Event = "entered" | "finished" | "faded"

local transitions: { [Status]: { [Event]: Status } } = {
	hidden = { entered = "occupied", faded = "closed" },
	occupied = { finished = "closed" },
	closed = {},
}

local Portal = {}

Portal.FIRST_AFTER = 600
Portal.EVERY = 1_800
Portal.TRIP_SECONDS = 600
-- Portals nobody has found yet. No new one opens while there are this many.
Portal.MOST_HIDDEN = 10
-- Extra basket slots inside, because the merchant is far away.
Portal.EXTRA_SLOTS = 12

function Portal.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

return Portal
