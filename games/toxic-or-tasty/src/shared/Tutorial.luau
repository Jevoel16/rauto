export type Step = "find" | "read" | "decide" | "done"
export type Event = "picked" | "opened" | "used" | "skipped"

local transitions: { [Step]: { [Event]: Step } } = {
	find = { picked = "read", skipped = "done" },
	read = { opened = "decide", used = "done", skipped = "done" },
	decide = { used = "done", skipped = "done" },
	done = {},
}

local Tutorial = {}

Tutorial.REWARD = 25
-- A new player's first mistake is a mild one.
Tutorial.MOST_POISON = 10

function Tutorial.next(step: Step, event: Event): Step?
	return transitions[step][event]
end

return Tutorial
