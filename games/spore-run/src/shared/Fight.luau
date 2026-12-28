-- A grown mushroom fights to stay in its bed. Its owner has to beat it to take it out.
export type Stat = "attack" | "defense" | "health"
export type Stats = { [Stat]: number }
export type Status = "fighting" | "won" | "lost"
export type Event = "foeDown" | "playerDown" | "fled"
export type Foe = { health: number, hit: number, rest: number }
export type Fight = {
	status: Status,
	rarity: number,
	-- Health left, and what it was at the start.
	foe: number,
	foeMost: number,
	player: number,
	playerMost: number,
	attack: number,
	defense: number,
}

local Fight = {}

Fight.STATS = { "attack", "defense", "health" } :: { Stat }
Fight.MOST_POINTS = 100
-- The player has to be this close to bonk the mushroom, in studs.
Fight.REACH = 9
-- The mushroom leans back this long before it stomps, so players can step out of the ring.
Fight.WIND_UP = 0.8
Fight.RING = 7
Fight.BONK_GAP = 0.4
-- Farther from the bed than this counts as running away.
Fight.FLEE = 40
Fight.LIMIT = 90
-- How long the mushroom stays to fall over, or to jump for joy.
Fight.END_SECONDS = 1.1

-- In the same order as Rarities. rest: seconds between two stomps.
Fight.FOES = {
	{ health = 20, hit = 5, rest = 2 },
	{ health = 45, hit = 9, rest = 1.9 },
	{ health = 90, hit = 14, rest = 1.8 },
	{ health = 170, hit = 20, rest = 1.6 },
	{ health = 320, hit = 28, rest = 1.5 },
	{ health = 600, hit = 38, rest = 1.3 },
	{ health = 900, hit = 45, rest = 1.2 },
} :: { Foe }

local transitions: { [Status]: { [Event]: Status } } = {
	fighting = { foeDown = "won", playerDown = "lost", fled = "lost" },
	won = {},
	lost = {},
}

function Fight.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

function Fight.new(rarity: number, stats: Stats): Fight
	local foe = Fight.FOES[rarity].health
	local player = 100 + stats.health * 2
	return {
		status = "fighting",
		rarity = rarity,
		foe = foe,
		foeMost = foe,
		player = player,
		playerMost = player,
		attack = 10 + math.floor(stats.attack / 2),
		defense = stats.defense,
	}
end

local function after(fight: Fight, event: Event?): Fight
	local status = event and Fight.next(fight.status, event)
	local copy = table.clone(fight)
	copy.status = status or fight.status
	return copy
end

-- The player hits the mushroom.
function Fight.bonk(fight: Fight): Fight
	if fight.status ~= "fighting" then
		return fight
	end
	local left = math.max(0, fight.foe - fight.attack)
	local new = after(fight, if left == 0 then "foeDown" else nil)
	new.foe = left
	return new
end

-- 100 defense takes away two thirds of a hit.
function Fight.damage(fight: Fight): number
	return math.max(1, math.round(Fight.FOES[fight.rarity].hit * 50 / (50 + fight.defense)))
end

-- The mushroom hits the player.
function Fight.stomp(fight: Fight): Fight
	if fight.status ~= "fighting" then
		return fight
	end
	local left = math.max(0, fight.player - Fight.damage(fight))
	local new = after(fight, if left == 0 then "playerDown" else nil)
	new.player = left
	return new
end

function Fight.flee(fight: Fight): Fight
	return after(fight, "fled")
end

return Fight
