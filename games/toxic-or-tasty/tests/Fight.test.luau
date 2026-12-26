local Fight = require("../src/shared/Fight")
local Rarities = require("../src/shared/Rarities")

local NOTHING = { attack = 0, defense = 0, health = 0 }
local FULL = { attack = 100, defense = 100, health = 100 }

-- Someone who bonks as fast as possible and never steps out of the ring.
local function standStill(rarity: number, stats: any)
	local fight = Fight.new(rarity, stats)
	local foe = Fight.FOES[rarity]
	local bonkAt, stompAt, now = 0, foe.rest + Fight.WIND_UP, 0
	while fight.status == "fighting" do
		if bonkAt <= stompAt then
			now, bonkAt = bonkAt, bonkAt + Fight.BONK_GAP + 0.1
			fight = Fight.bonk(fight)
		else
			now, stompAt = stompAt, stompAt + foe.rest + Fight.WIND_UP
			fight = Fight.stomp(fight)
		end
	end
	return fight, now
end

assert(#Fight.FOES == #Rarities, "every rarity can fight")
for rarity = 2, #Rarities do
	local lower, higher = Fight.FOES[rarity - 1], Fight.FOES[rarity]
	assert(
		higher.health > lower.health and higher.hit > lower.hit and higher.rest < lower.rest,
		"rarer ones are harder"
	)
end

local common, seconds = standStill(1, NOTHING)
assert(common.status == "won" and seconds < 2, "a common one takes a moment")
assert(standStill(3, NOTHING).status == "won", "a new player beats a rare one without dodging")
assert(standStill(5, NOTHING).status == "lost", "but not a legendary one")
assert(standStill(6, NOTHING).status == "lost", "or a mythic one")
local secret, long = standStill(7, FULL)
assert(secret.status == "won" and long < Fight.LIMIT, "full stats beat even the secret one in time")

local start = Fight.new(4, NOTHING)
local bonked = Fight.bonk(start)
assert(start.foe == 170 and bonked.foe == 160 and bonked.status == "fighting", "a bonk hurts a copy")
assert(Fight.new(4, FULL).attack == 60 and Fight.new(4, FULL).playerMost == 300, "stats make a player stronger")
assert(Fight.damage(Fight.new(4, FULL)) < Fight.damage(start) / 2, "defense softens a stomp")
assert(Fight.stomp(start).player == 80, "a stomp hurts the player")
local fled = Fight.flee(start)
assert(fled.status == "lost", "running away loses")
assert(Fight.bonk(fled) == fled and Fight.stomp(fled) == fled, "nothing happens after the end")
assert(Fight.next("won", "playerDown") == nil and Fight.next("lost", "foeDown") == nil, "an end is final")
