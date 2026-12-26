local Kinds = require("./Kinds")
local Rarities = require("./Rarities")
local Signs = require("./Signs")

export type Stat = Kinds.Stat
export type Status = "growing" | "pulled" | "held" | "gone"
export type Event = "grabbed" | "released" | "picked" | "withered" | "used" | "dropped"
export type Mushroom = {
	status: Status,
	kind: number,
	rarity: number,
	looks: Signs.Looks,
	warnings: { Signs.Kind },
	poisonous: boolean,
	-- Which set of warnings it grew under. Clues only fit mushrooms of the same day.
	day: number,
}

-- One in a basket, as it is saved. The rarity follows from the kind.
export type Saved = { kind: number, looks: Signs.Looks, warnings: { Signs.Kind }, poisonous: boolean }

export type Clue = { kind: Signs.Kind, look: string, isWarning: boolean }

local Mushroom = {}

Mushroom.STATS = { "speed", "jump", "nose" } :: { Stat }
Mushroom.POISON_PERCENT = 40
-- The place of the secret one in Rarities.
Mushroom.SECRET = 7

local transitions: { [Status]: { [Event]: Status } } = {
	growing = { grabbed = "pulled", withered = "gone" },
	pulled = { picked = "held", released = "growing" },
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

function Mushroom.pickKind(rarity: number, roll: Signs.Roll): number
	local options = {}
	for number, kind in Kinds do
		if kind.rarity == rarity then
			table.insert(options, number)
		end
	end
	return options[roll(#options)]
end

function Mushroom.grow(warnings: Signs.Looks, roll: Signs.Roll, day: number): Mushroom
	local poisonous = roll(100) <= Mushroom.POISON_PERCENT
	local looks = Signs.lookFor(poisonous, warnings, roll)
	local rarity = Mushroom.pickRarity(roll)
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

-- Always good, because finding it is hard enough.
function Mushroom.growSecret(warnings: Signs.Looks, roll: Signs.Roll, day: number): Mushroom
	local looks = Signs.lookFor(false, warnings, roll)
	return {
		status = "growing",
		kind = Mushroom.pickKind(Mushroom.SECRET, roll),
		rarity = Mushroom.SECRET,
		looks = looks,
		warnings = Signs.found(looks, warnings),
		poisonous = false,
		day = day,
	}
end

-- One true fact about one of its signs: the reward for a careful pull.
function Mushroom.clue(mushroom: Mushroom, roll: Signs.Roll): Clue
	local kind = Signs.KINDS[roll(#Signs.KINDS)]
	return {
		kind = kind,
		look = mushroom.looks[kind],
		isWarning = table.find(mushroom.warnings, kind) ~= nil,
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
