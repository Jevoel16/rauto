local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Rarities = require("./Rarities")
local Signs = require("./Signs")

export type Status = "empty" | "sprouting" | "earning" | "stinking"
export type Event = "planted" | "wokeGood" | "wokeBad" | "taken"
export type Bed =
	{ status: "empty" }
	| {
		status: "sprouting",
		kind: number,
		looks: Signs.Looks,
		-- Never sent to a player before it wakes up.
		poisonous: boolean,
		-- From os.time(), so it also grows while the player is away.
		wakesAt: number,
		seconds: number,
		-- The warnings it grew under. Not saved, because every server has its own.
		day: number?,
	}
	| { status: "earning", kind: number, rarity: number, looks: Signs.Looks }
	| { status: "stinking", kind: number, rarity: number, looks: Signs.Looks }
export type Garden = {
	-- As many as the player has bought.
	beds: { Bed },
	levels: { [string]: number },
	-- Coins that wait at the basket until the player steps on it.
	waiting: number,
}
export type Woken = { bed: number, kind: number, looks: Signs.Looks, poisonous: boolean, day: number? }
export type Upgrade = { name: string, prices: { number } }

local Garden = {}

Garden.START_BEDS = 4
Garden.MOST_BEDS = 12
-- The basket stops filling after this many minutes of income.
Garden.BASKET_MINUTES = 15
-- The first one of a new player wakes up while they watch.
Garden.FIRST_SECONDS = 10

Garden.UPGRADES = {
	beds = { name = "New bed", prices = { 25, 75, 200, 500, 1_200, 3_000, 8_000, 20_000 } },
	water = { name = "Faster sprouts", prices = { 100, 800, 6_000 } },
	decor = { name = "Decoration", prices = { 60, 150, 400, 1_500, 5_000 } },
} :: { [string]: Upgrade }

-- What is left of the sprouting time, from no water upgrade to the last one.
local WATER = { 1, 0.8, 0.6, 0.4 }

local transitions: { [Status]: { [Event]: Status } } = {
	empty = { planted = "sprouting" },
	sprouting = { wokeGood = "earning", wokeBad = "stinking" },
	earning = { taken = "empty" },
	stinking = { taken = "empty" },
}

function Garden.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

function Garden.new(): Garden
	local beds: { Bed } = {}
	for index = 1, Garden.START_BEDS do
		beds[index] = { status = "empty" }
	end
	return { beds = beds, levels = { beds = 0, water = 0, decor = 0 }, waiting = 0 }
end

local function withBed(garden: Garden, index: number, bed: Bed): Garden
	local copy, beds = table.clone(garden), table.clone(garden.beds)
	beds[index] = bed
	copy.beds = beds
	return copy
end

function Garden.freeBed(garden: Garden): number?
	for index, bed in garden.beds do
		if bed.status == "empty" then
			return index
		end
	end
	return nil
end

function Garden.sproutSeconds(garden: Garden, rarity: number): number
	return math.ceil(Rarities[rarity].sprout * WATER[garden.levels.water + 1])
end

-- Returns nil when the bed isn't there or isn't empty.
function Garden.plant(garden: Garden, index: number, mushroom: Mushroom.Mushroom, now: number, seconds: number): Garden?
	local bed = garden.beds[index]
	if not bed or not Garden.next(bed.status, "planted") then
		return nil
	end
	return withBed(garden, index, {
		status = "sprouting",
		kind = mushroom.kind,
		looks = mushroom.looks,
		poisonous = mushroom.poisonous,
		wakesAt = now + seconds,
		seconds = seconds,
		day = mushroom.day,
	})
end

-- Takes some percent off the time that is left. Only a sprout can be watered.
function Garden.water(garden: Garden, index: number, now: number, percent: number): Garden?
	local bed = garden.beds[index]
	if not bed or bed.status ~= "sprouting" then
		return nil
	end
	local watered = table.clone(bed)
	watered.wakesAt = now + math.ceil(math.max(0, bed.wakesAt - now) * (1 - percent / 100))
	return withBed(garden, index, watered)
end

-- The grown one in a bed, as it would be in a basket.
function Garden.mushroomIn(garden: Garden, index: number): Mushroom.Mushroom?
	local bed = garden.beds[index]
	if not bed or (bed.status ~= "earning" and bed.status ~= "stinking") then
		return nil
	end
	return {
		status = "held",
		kind = bed.kind,
		rarity = bed.rarity,
		looks = bed.looks,
		warnings = {},
		poisonous = bed.status == "stinking",
		-- The warnings it grew under are gone, so it teaches nothing about today's.
		day = 0,
	}
end

function Garden.take(garden: Garden, index: number): Garden?
	local bed = garden.beds[index]
	if not bed or not Garden.next(bed.status, "taken") then
		return nil
	end
	return withBed(garden, index, { status = "empty" })
end

-- Coins a minute.
function Garden.income(garden: Garden): number
	local total = 0
	for _, bed in garden.beds do
		if bed.status == "earning" then
			total += Rarities[bed.rarity].income
		end
	end
	return total
end

-- Wakes what is ready and fills the basket. Also returns who woke up.
function Garden.tick(garden: Garden, now: number, seconds: number): (Garden, { Woken })
	local after, woken: { Woken } = garden, {}
	for index, bed in garden.beds do
		if bed.status == "sprouting" and now >= bed.wakesAt then
			local rarity = Kinds[bed.kind].rarity
			local new: Bed = if bed.poisonous
				then { status = "stinking", kind = bed.kind, rarity = rarity, looks = bed.looks }
				else { status = "earning", kind = bed.kind, rarity = rarity, looks = bed.looks }
			after = withBed(after, index, new)
			table.insert(woken, {
				bed = index,
				kind = bed.kind,
				looks = bed.looks,
				poisonous = bed.poisonous,
				day = bed.day,
			})
		end
	end
	local income = Garden.income(after)
	if income > 0 then
		local full = income * Garden.BASKET_MINUTES
		-- max: taking one out must not take away coins that already wait.
		local waiting = math.max(after.waiting, math.min(after.waiting + income * seconds / 60, full))
		if waiting ~= after.waiting then
			after = table.clone(after)
			after.waiting = waiting
		end
	end
	return after, woken
end

-- Only whole coins leave the basket.
function Garden.collect(garden: Garden): (Garden, number)
	local coins = math.floor(garden.waiting)
	if coins == 0 then
		return garden, 0
	end
	local after = table.clone(garden)
	after.waiting -= coins
	return after, coins
end

function Garden.nextPrice(garden: Garden, id: string): number?
	return Garden.UPGRADES[id].prices[garden.levels[id] + 1]
end

function Garden.upgrade(garden: Garden, id: string): Garden
	assert(Garden.nextPrice(garden, id), "nothing left to buy")
	local after, levels = table.clone(garden), table.clone(garden.levels)
	levels[id] += 1
	after.levels = levels
	return if id == "beds" then withBed(after, #after.beds + 1, { status = "empty" }) else after
end

local function number(value: any, most: number): number
	assert(type(value) == "number" and value >= 0 and value <= most, "save has a bad garden number")
	return value
end

local function readLooks(raw: any): Signs.Looks
	local looks: Signs.Looks = {}
	for _, sign in Signs.KINDS do
		assert(table.find(Signs.LOOKS[sign], raw[sign]), "save has an unknown look")
		looks[sign] = raw[sign]
	end
	return looks
end

-- Beds from before mushrooms could be taken out don't know how theirs looked.
local PLAIN = { cap = "round", spots = "none", gills = "pale", smell = "sweet" }

local function readBed(raw: any): Bed
	if raw.status == "empty" then
		return { status = "empty" }
	end
	local kind = Kinds[raw.kind]
	assert(kind, "save has an unknown kind in a bed")
	if raw.status == "sprouting" then
		return {
			status = "sprouting",
			kind = raw.kind,
			looks = readLooks(raw.looks),
			poisonous = raw.poisonous == true,
			wakesAt = number(raw.wakesAt, 1e12),
			seconds = number(raw.seconds, 86_400),
		}
	elseif raw.status == "earning" then
		return {
			status = "earning",
			kind = raw.kind,
			rarity = kind.rarity,
			looks = readLooks(raw.looks or PLAIN),
		}
	end
	assert(raw.status == "stinking", "save has an unknown bed")
	return { status = "stinking", kind = raw.kind, rarity = kind.rarity, looks = readLooks(raw.looks or PLAIN) }
end

-- Saves from before the garden have none.
function Garden.read(raw: any): Garden
	local garden = Garden.new()
	if raw == nil then
		return garden
	end
	for id, upgrade in Garden.UPGRADES do
		garden.levels[id] = number(raw.levels[id] or 0, #upgrade.prices)
	end
	for index = 1, Garden.START_BEDS + garden.levels.beds do
		garden.beds[index] = readBed(raw.beds[index])
	end
	garden.waiting = number(raw.waiting, 1e9)
	return garden
end

return Garden
