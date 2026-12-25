local Rarities = require("./Rarities")
local Signs = require("./Signs")

export type Stat = "speed" | "jump" | "nose"
export type Status = "growing" | "held" | "gone"
export type Event = "picked" | "withered" | "used" | "dropped"
export type Mushroom = {
	status: Status,
	rarity: number,
	stat: Stat,
	looks: Signs.Looks,
	warnings: { Signs.Kind },
	poisonous: boolean,
}

local Mushroom = {}

Mushroom.STATS = { "speed", "jump", "nose" } :: { Stat }
Mushroom.POISON_PERCENT = 40

local transitions: { [Status]: { [Event]: Status } } = {
	growing = { picked = "held", withered = "gone" },
	held = { used = "gone", dropped = "gone" },
	gone = {},
}

function Mushroom.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

function Mushroom.pickRarity(roll: Signs.Roll): number
	local total = 0
	for _, rarity in Rarities do
		total += rarity.weight
	end
	local left = roll(total)
	for index, rarity in Rarities do
		left -= rarity.weight
		if left <= 0 then
			return index
		end
	end
	error("the roll was higher than the total weight")
end

function Mushroom.grow(warnings: Signs.Looks, roll: Signs.Roll): Mushroom
	local poisonous = roll(100) <= Mushroom.POISON_PERCENT
	local looks = Signs.lookFor(poisonous, warnings, roll)
	return {
		status = "growing",
		rarity = Mushroom.pickRarity(roll),
		stat = Mushroom.STATS[roll(#Mushroom.STATS)],
		looks = looks,
		warnings = Signs.found(looks, warnings),
		poisonous = poisonous,
	}
end

-- What a player may know. Never send the mushroom itself to a client.
function Mushroom.describe(mushroom: Mushroom, lensLevel: number)
	local marked = {}
	for index = 1, math.min(lensLevel, #mushroom.warnings) do
		marked[index] = mushroom.warnings[index]
	end
	return {
		rarity = Rarities[mushroom.rarity].name,
		stat = mushroom.stat,
		looks = table.clone(mushroom.looks),
		marked = marked,
	}
end

return Mushroom
