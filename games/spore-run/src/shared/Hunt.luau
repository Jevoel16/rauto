-- One player against the clock in a secret world. A full basket, or home early with some.
export type Status = "searching" | "complete" | "home" | "late"
export type Event = "filled" | "left" | "timeUp"

local transitions: { [Status]: { [Event]: Status } } = {
	searching = { filled = "complete", left = "home", timeUp = "late" },
	complete = {},
	home = {},
	late = {},
}

local Hunt = {}

Hunt.SECONDS = 300
-- What hides in every world: 6 Legendary, 3 Mythic and the Secret one. All of them are tasty.
Hunt.RARITIES = { 5, 5, 5, 5, 5, 5, 6, 6, 6, 7 }

-- How many someone can take: what still fits in the basket, and no more than there are.
function Hunt.most(room: number): number
	return math.clamp(room, 0, #Hunt.RARITIES)
end

function Hunt.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Whether the player takes home what they found.
function Hunt.keeps(status: Status): boolean
	return status == "complete" or status == "home"
end

return Hunt
