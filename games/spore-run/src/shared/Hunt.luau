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

-- The boss sleeps this long, at the start and after it caught someone.
Hunt.WAKE_SECONDS = 10
-- How fast it runs compared to the player on foot, at the start and when the time is up.
Hunt.BOSS_FROM, Hunt.BOSS_TO = 0.5, 1.2

-- The longer someone stays, the faster it gets. It goes by their own speed, so it is as hard for everyone.
function Hunt.bossSpeed(left: number, seconds: number, walk: number): number
	local gone = math.clamp(1 - left / seconds, 0, 1)
	return walk * (Hunt.BOSS_FROM + (Hunt.BOSS_TO - Hunt.BOSS_FROM) * gone)
end

function Hunt.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Whether the player takes home what they found.
function Hunt.keeps(status: Status): boolean
	return status == "complete" or status == "home"
end

return Hunt
