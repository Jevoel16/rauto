local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Rarities = require("./Rarities")
local Signs = require("./Signs")

export type Status = "empty" | "sprouting" | "ready"
export type Event = "planted" | "woke" | "walkedOut"
export type Pot =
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
	-- Awake, but the yard has no room for it yet.
	| { status: "ready", kind: number, looks: Signs.Looks, poisonous: boolean, day: number? }
-- One that walks around in the yard. The id only has to be different from the others in this garden.
export type Walker = { id: number, kind: number, looks: Signs.Looks, poisonous: boolean }
export type Garden = {
	-- As many as the player has bought.
	pots: { Pot },
	yard: { Walker },
	nextId: number,
	levels: { [string]: number },
	-- Coins that wait at the basket until the player steps on it.
	waiting: number,
}
export type Woken = { id: number, kind: number, looks: Signs.Looks, poisonous: boolean, day: number? }
export type Upgrade = { name: string, prices: { number } }

local Garden = {}

Garden.START_POTS = 3
Garden.MOST_POTS = 9
Garden.START_ROOM = 6
-- Each yard level makes room for this many more.
Garden.ROOM_STEP = 3
-- The basket stops filling after this many hours of income, also while the player is away.
Garden.BASKET_HOURS = 8
-- The first one of a new player wakes up while they watch.
Garden.FIRST_SECONDS = 10

Garden.UPGRADES = {
	pots = { name = "Pots", prices = { 25, 400, 4_000, 40_000, 500_000, 5_000_000 } },
	yard = { name = "Yard room", prices = { 150, 1_500, 12_000, 100_000, 800_000, 6_000_000 } },
	water = { name = "Faster pots", prices = { 300, 8_000, 250_000 } },
	decor = { name = "Decoration", prices = { 100, 1_000, 10_000, 100_000, 1_000_000 } },
} :: { [string]: Upgrade }
-- Help from a neighbor is worth this much of their own can.
Garden.HELP_SHARE = 0.25
-- What each decoration level adds.
Garden.DECOR = {
	"a toadstool fence",
	"flowers in every corner",
	"glowing toadstool lamps",
	"two giant toadstools",
	"crystals and floating spores",
}

-- What is left of the time in a pot, from no water upgrade to the last one.
local WATER = { 1, 0.8, 0.6, 0.4 }

local transitions: { [Status]: { [Event]: Status } } = {
	empty = { planted = "sprouting" },
	sprouting = { woke = "ready" },
	ready = { walkedOut = "empty" },
}

function Garden.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

function Garden.new(): Garden
	local pots: { Pot } = {}
	for index = 1, Garden.START_POTS do
		pots[index] = { status = "empty" }
	end
	return {
		pots = pots,
		yard = {},
		nextId = 1,
		levels = { pots = 0, yard = 0, water = 0, decor = 0 },
		waiting = 0,
	}
end

local function with(garden: Garden, changes: { [string]: any }): Garden
	local copy: any = table.clone(garden)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

local function withPot(garden: Garden, index: number, pot: Pot): Garden
	local pots = table.clone(garden.pots)
	pots[index] = pot
	return with(garden, { pots = pots })
end

function Garden.room(garden: Garden): number
	return Garden.START_ROOM + garden.levels.yard * Garden.ROOM_STEP
end

function Garden.freePot(garden: Garden): number?
	for index, pot in garden.pots do
		if pot.status == "empty" then
			return index
		end
	end
	return nil
end

function Garden.waterShare(garden: Garden): number
	return WATER[garden.levels.water + 1]
end

function Garden.sproutSeconds(garden: Garden, rarity: number): number
	return math.ceil(Rarities[rarity].sprout * Garden.waterShare(garden))
end

-- Returns nil when the pot isn't there or isn't empty.
function Garden.plant(garden: Garden, index: number, mushroom: Mushroom.Mushroom, now: number, seconds: number): Garden?
	local pot = garden.pots[index]
	if not pot or not Garden.next(pot.status, "planted") then
		return nil
	end
	return withPot(garden, index, {
		status = "sprouting",
		kind = mushroom.kind,
		looks = mushroom.looks,
		poisonous = mushroom.poisonous,
		wakesAt = now + seconds,
		seconds = seconds,
		day = mushroom.day,
	})
end

-- What one watering takes off, in percent of the time that is left.
function Garden.waterPercent(can: number, isOwn: boolean): number
	return if isOwn then can else can * Garden.HELP_SHARE
end

-- Takes some percent off the time that is left. Only a sprout can be watered.
function Garden.water(garden: Garden, index: number, now: number, percent: number): Garden?
	local pot = garden.pots[index]
	if not pot or pot.status ~= "sprouting" then
		return nil
	end
	local watered = table.clone(pot)
	watered.wakesAt = now + math.ceil(math.max(0, pot.wakesAt - now) * (1 - percent / 100))
	return withPot(garden, index, watered)
end

local function placeOf(garden: Garden, id: number): number?
	for index, walker in garden.yard do
		if walker.id == id then
			return index
		end
	end
	return nil
end

-- One from the yard, as it would be in a basket.
function Garden.mushroomOf(garden: Garden, id: number): Mushroom.Mushroom?
	local walker = garden.yard[placeOf(garden, id) or 0]
	if not walker then
		return nil
	end
	return {
		status = "held",
		kind = walker.kind,
		rarity = Kinds[walker.kind].rarity,
		looks = walker.looks,
		warnings = {},
		poisonous = walker.poisonous,
		-- The warnings it grew under are gone, so it teaches nothing about today's.
		day = 0,
	}
end

function Garden.take(garden: Garden, id: number): Garden?
	local place = placeOf(garden, id)
	if not place then
		return nil
	end
	local yard = table.clone(garden.yard)
	table.remove(yard, place)
	return with(garden, { yard = yard })
end

local function incomeOf(walker: Walker): number
	return if walker.poisonous then 0 else Rarities[Kinds[walker.kind].rarity].income
end

-- Coins a second.
function Garden.income(garden: Garden): number
	local total = 0
	for _, walker in garden.yard do
		total += incomeOf(walker)
	end
	return total
end

local function fill(garden: Garden, coins: number): Garden
	if coins <= 0 then
		return garden
	end
	local full = Garden.income(garden) * Garden.BASKET_HOURS * 3_600
	-- max: taking one out must not take away coins that already wait.
	return with(garden, { waiting = math.max(garden.waiting, math.min(garden.waiting + coins, full)) })
end

-- Wakes what is ready, lets it walk out while there is room, and fills the basket for the seconds that passed.
-- Someone who was away gets the same: each one earns from the moment it woke up. Also returns who walked out.
function Garden.tick(garden: Garden, now: number, seconds: number): (Garden, { Woken })
	local after = garden
	local earned = Garden.income(garden) * seconds
	local out: { Woken } = {}
	local order = {}
	for index, pot in garden.pots do
		if pot.status == "ready" or (pot.status == "sprouting" and now >= pot.wakesAt) then
			table.insert(order, index)
		end
	end
	-- Whoever woke up first goes first.
	table.sort(order, function(a, b)
		local first: any, second: any = garden.pots[a], garden.pots[b]
		local early, late = first.wakesAt or 0, second.wakesAt or 0
		return if early == late then a < b else early < late
	end)
	for _, index in order do
		local pot = garden.pots[index] :: any
		if #after.yard >= Garden.room(after) then
			if pot.status == "sprouting" then
				after = withPot(after, index, {
					status = "ready",
					kind = pot.kind,
					looks = pot.looks,
					poisonous = pot.poisonous,
					day = pot.day,
				})
			end
			continue
		end
		local walker = { id = after.nextId, kind = pot.kind, looks = pot.looks, poisonous = pot.poisonous }
		local yard = table.clone(after.yard)
		table.insert(yard, walker)
		after = with(withPot(after, index, { status = "empty" }), { yard = yard, nextId = after.nextId + 1 })
		earned += incomeOf(walker) * math.clamp(now - (pot.wakesAt or now), 0, seconds)
		table.insert(out, {
			id = walker.id,
			kind = pot.kind,
			looks = pot.looks,
			poisonous = pot.poisonous,
			day = pot.day,
		})
	end
	return fill(after, earned), out
end

-- Only whole coins leave the basket.
function Garden.collect(garden: Garden): (Garden, number)
	local coins = math.floor(garden.waiting)
	if coins == 0 then
		return garden, 0
	end
	return with(garden, { waiting = garden.waiting - coins }), coins
end

-- What an upgrade counts, now and once everything is bought.
function Garden.progress(levels: { [string]: number }, id: string): (number, number)
	local level, most = levels[id], #Garden.UPGRADES[id].prices
	if id == "pots" then
		return Garden.START_POTS + level, Garden.START_POTS + most
	elseif id == "yard" then
		return Garden.START_ROOM + level * Garden.ROOM_STEP, Garden.START_ROOM + most * Garden.ROOM_STEP
	end
	return level, most
end

function Garden.nextPrice(garden: Garden, id: string): number?
	return Garden.UPGRADES[id].prices[garden.levels[id] + 1]
end

function Garden.upgrade(garden: Garden, id: string): Garden
	assert(Garden.nextPrice(garden, id), "nothing left to buy")
	local levels = table.clone(garden.levels)
	levels[id] += 1
	local after = with(garden, { levels = levels })
	return if id == "pots" then withPot(after, #after.pots + 1, { status = "empty" }) else after
end

local function number(value: any, most: number): number
	assert(type(value) == "number" and value >= 0 and value <= most, "save has a bad garden number")
	return value
end

local function readPot(raw: any): Pot
	if raw.status == "empty" then
		return { status = "empty" }
	end
	assert(Kinds[raw.kind], "save has an unknown kind in a pot")
	if raw.status == "sprouting" then
		return {
			status = "sprouting",
			kind = raw.kind,
			looks = Signs.read(raw.looks),
			poisonous = raw.poisonous == true,
			wakesAt = number(raw.wakesAt, 1e12),
			seconds = number(raw.seconds, 86_400),
		}
	end
	assert(raw.status == "ready", "save has an unknown pot")
	return {
		status = "ready",
		kind = raw.kind,
		looks = Signs.read(raw.looks),
		poisonous = raw.poisonous == true,
	}
end

-- A new player has no garden saved yet.
function Garden.read(raw: any): Garden
	local garden = Garden.new()
	if raw == nil then
		return garden
	end
	for id, upgrade in Garden.UPGRADES do
		garden.levels[id] = number(raw.levels[id] or 0, #upgrade.prices)
	end
	for index = 1, Garden.START_POTS + garden.levels.pots do
		garden.pots[index] = readPot(raw.pots[index])
	end
	for index, one in raw.yard do
		assert(Kinds[one.kind], "save has an unknown kind in the yard")
		-- Numbered again, so ids stay small.
		garden.yard[index] = {
			id = index,
			kind = one.kind,
			looks = Signs.read(one.looks),
			poisonous = one.poisonous == true,
		}
	end
	garden.nextId = #garden.yard + 1
	garden.waiting = number(raw.waiting, 1e12)
	return garden
end

return Garden
