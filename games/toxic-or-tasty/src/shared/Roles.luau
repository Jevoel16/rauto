export type Role = "none" | "witch" | "forager"
export type Event = "choseWitch" | "choseForager" | "switched"

local Roles = {}

-- Reaching this level in either role unlocks switching for good.
Roles.SWITCH_LEVEL = 5
Roles.SWITCH_WAIT = 600

-- How many potions brewed or mushrooms eaten each level needs.
Roles.LEVELS = { 1, 5, 12, 25, 45, 70, 100, 140, 190, 250 }

local transitions: { [Role]: { [Event]: Role } } = {
	none = { choseWitch = "witch", choseForager = "forager" },
	witch = { switched = "forager" },
	forager = { switched = "witch" },
}

function Roles.next(role: Role, event: Event): Role?
	return transitions[role][event]
end

function Roles.level(count: number): number
	local level = 0
	for index, needed in Roles.LEVELS do
		if count >= needed then
			level = index
		end
	end
	return level
end

-- Each level adds 10% to the role's perk, so level 10 doubles it.
function Roles.perk(level: number): number
	return 1 + level / 10
end

return Roles
