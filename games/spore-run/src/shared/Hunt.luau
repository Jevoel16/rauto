-- One player against the clock in a secret world. All of the mushrooms, or home early with some.
export type Status = "searching" | "complete" | "home" | "late"
export type Event = "foundAll" | "left" | "timeUp"

local transitions: { [Status]: { [Event]: Status } } = {
	searching = { foundAll = "complete", left = "home", timeUp = "late" },
	complete = {},
	home = {},
	late = {},
}

local Hunt = {}

Hunt.SECONDS = 300
-- What hides in every world: 6 Legendary, 3 Mythic and the Secret one. All of them are tasty.
Hunt.RARITIES = { 5, 5, 5, 5, 5, 5, 6, 6, 6, 7 }

function Hunt.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Whether the player takes home what they found.
function Hunt.keeps(status: Status): boolean
	return status == "complete" or status == "home"
end

return Hunt
