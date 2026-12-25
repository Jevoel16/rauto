export type Role = "none" | "witch" | "forager"
export type Event = "brewed" | "ate" | "switched"

local Roles = {}

-- How many potions brewed or mushrooms eaten each level needs.
Roles.LEVELS = { 1, 10, 30, 75, 150, 300, 500, 750, 1_000, 1_500 }

local transitions: { [Role]: { [Event]: Role } } = {
	none = { brewed = "witch", ate = "forager" },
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
