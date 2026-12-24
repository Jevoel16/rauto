export type Status = "loading" | "playing" | "closed"
export type Event = "loaded" | "loadFailed" | "left"

local transitions: { [Status]: { [Event]: Status } } = {
	loading = { loaded = "playing", loadFailed = "closed", left = "closed" },
	playing = { left = "closed" },
	closed = {},
}

local Session = {}

function Session.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

return Session
