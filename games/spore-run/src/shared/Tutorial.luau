export type Step = "find" | "plant" | "wake" | "collect" | "grow" | "done"
export type Event = "picked" | "planted" | "woke" | "collected" | "bought" | "skipped"

local transitions: { [Step]: { [Event]: Step } } = {
	find = { picked = "plant", skipped = "done" },
	plant = { planted = "wake", skipped = "done" },
	wake = { woke = "collect", skipped = "done" },
	collect = { collected = "grow", skipped = "done" },
	grow = { bought = "done", skipped = "done" },
	done = {},
}

local Tutorial = {}

-- Waits in the garden when the first mushroom wakes up. It is enough for the first new pot.
Tutorial.REWARD = 25

function Tutorial.next(step: Step, event: Event): Step?
	return transitions[step][event]
end

function Tutorial.isStep(value: any): boolean
	return type(value) == "string" and (transitions :: any)[value] ~= nil
end

-- The steps before the rest of the game shows up.
function Tutorial.isOn(step: Step): boolean
	return step ~= "done"
end

return Tutorial
