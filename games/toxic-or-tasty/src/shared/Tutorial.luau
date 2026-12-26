export type Step = "find" | "plant" | "wake" | "collect" | "grow" | "role" | "read" | "decide" | "done"
export type Event = "picked" | "planted" | "woke" | "collected" | "bought" | "chose" | "opened" | "used" | "skipped"

-- The garden comes first, because it needs no reading. The signs follow once a role is chosen.
local transitions: { [Step]: { [Event]: Step } } = {
	find = { picked = "plant", skipped = "done" },
	plant = { planted = "wake", skipped = "done" },
	wake = { woke = "collect", skipped = "done" },
	collect = { collected = "grow", skipped = "done" },
	grow = { bought = "role", skipped = "done" },
	role = { chose = "read", skipped = "done" },
	read = { opened = "decide", used = "done", skipped = "done" },
	decide = { used = "done", skipped = "done" },
	done = {},
}

local GARDEN_STEPS = { find = true, plant = true, wake = true, collect = true, grow = true }

local Tutorial = {}

-- Waits in the garden when the first mushroom wakes up. It is enough for the first new bed.
Tutorial.REWARD = 25
-- A new player's first mistake is a mild one.
Tutorial.MOST_POISON = 10

function Tutorial.next(step: Step, event: Event): Step?
	return transitions[step][event]
end

function Tutorial.isStep(value: any): boolean
	return type(value) == "string" and (transitions :: any)[value] ~= nil
end

-- The steps before a role has to be chosen.
function Tutorial.isInGarden(step: Step): boolean
	return GARDEN_STEPS[step] == true
end

return Tutorial
