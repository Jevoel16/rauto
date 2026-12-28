local Kinds = require("./Kinds")
local Path = require("./Path")
local Signs = require("./Signs")

export type Status = "growing" | "held" | "gone"
export type Event = "picked" | "withered" | "used" | "dropped" | "lost" | "escaped"
export type Mushroom = {
	status: Status,
	kind: number,
	rarity: number,
	looks: Signs.Looks,
	warnings: { Signs.Kind },
	poisonous: boolean,
	-- Which set of warnings it grew under. What it teaches only fits mushrooms of the same day.
	day: number,
}

-- One in a basket, as it is saved. The rarity follows from the kind.
export type Saved = { kind: number, looks: Signs.Looks, warnings: { Signs.Kind }, poisonous: boolean }

local Mushroom = {}

Mushroom.POISON_PERCENT = 40
-- The place of the secret one in Rarities.
Mushroom.SECRET = 7

local transitions: { [Status]: { [Event]: Status } } = {
	growing = { picked = "held", withered = "gone" },
	-- "lost" is what a keeper does. Only the secret one escapes and hides again.
	held = { used = "gone", dropped = "gone", lost = "gone", escaped = "growing" },
	gone = {},
}

function Mushroom.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- Farther sections have better chances, and luck counts as extra sections.
function Mushroom.pickRarity(section: number, roll: Signs.Roll): number
	local weights = Path.SECTIONS[math.clamp(section, 1, #Path.SECTIONS)].weights
	local left = roll(1_000)
	for index, weight in weights do
		left -= weight
		if left <= 0 then
			return index
		end
	end
	error("the weights of a section don't add up to 1000")
end

function Mushroom.pickKind(rarity: number, roll: Signs.Roll): number
	local options = {}
	for number, kind in Kinds do
		if kind.rarity == rarity then
			table.insert(options, number)
		end
	end
	return options[roll(#options)]
end

function Mushroom.grow(section: number, warnings: Signs.Looks, roll: Signs.Roll, day: number): Mushroom
	local poisonous = roll(100) <= Mushroom.POISON_PERCENT
	local looks = Signs.lookFor(poisonous, warnings, roll)
	local rarity = Mushroom.pickRarity(section, roll)
	return {
		status = "growing",
		kind = Mushroom.pickKind(rarity, roll),
		rarity = rarity,
		looks = looks,
		warnings = Signs.found(looks, warnings),
		poisonous = poisonous,
		day = day,
	}
end

-- One that is never toxic: the secret one, and all in a secret world, because finding them is hard enough.
function Mushroom.growGood(rarity: number, warnings: Signs.Looks, roll: Signs.Roll, day: number): Mushroom
	local looks = Signs.lookFor(false, warnings, roll)
	return {
		status = "growing",
		kind = Mushroom.pickKind(rarity, roll),
		rarity = rarity,
		looks = looks,
		warnings = Signs.found(looks, warnings),
		poisonous = false,
		day = day,
	}
end

-- What a player may know. Never send the mushroom itself to a client.
function Mushroom.describe(mushroom: Mushroom, lensLevel: number, today: number)
	local marked = {}
	for index = 1, math.min(lensLevel, #mushroom.warnings) do
		marked[index] = mushroom.warnings[index]
	end
	return {
		kind = mushroom.kind,
		looks = table.clone(mushroom.looks),
		marked = marked,
		isToday = mushroom.day == today,
	}
end

function Mushroom.save(mushroom: Mushroom): Saved
	return {
		kind = mushroom.kind,
		looks = mushroom.looks,
		warnings = mushroom.warnings,
		poisonous = mushroom.poisonous,
	}
end

-- One from a save, back in a basket. Returns nil for a kind that no longer exists.
function Mushroom.load(raw: any): Mushroom?
	local kind = Kinds[raw.kind]
	if not kind then
		return nil
	end
	local warnings = {}
	for _, sign in Signs.KINDS do
		if table.find(raw.warnings, sign) then
			table.insert(warnings, sign)
		end
	end
	return {
		status = "held",
		kind = raw.kind,
		rarity = kind.rarity,
		looks = Signs.read(raw.looks),
		warnings = warnings,
		poisonous = raw.poisonous == true,
		-- Every server has its own warnings, so it teaches nothing about today's.
		day = 0,
	}
end

return Mushroom
