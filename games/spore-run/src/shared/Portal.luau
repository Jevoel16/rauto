export type Status = "hidden" | "occupied" | "closed"
export type Event = "entered" | "finished"

local transitions: { [Status]: { [Event]: Status } } = {
	hidden = { entered = "occupied" },
	occupied = { finished = "closed" },
	closed = {},
}

local Portal = {}

-- One opens at every full hour by UTC, so every server does it at the same moment.
Portal.EVERY = 3_600
-- Hidden and occupied ones together. No new one opens while there are this many.
Portal.MOST = 3

function Portal.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Which hour it is, and how many seconds until the next one.
function Portal.at(now: number): (number, number)
	return now // Portal.EVERY, Portal.EVERY - now % Portal.EVERY
end

return Portal
