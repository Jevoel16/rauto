local Equipment = require("./Equipment")
local Health = require("./Health")
local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Rarities = require("./Rarities")
local Roles = require("./Roles")

export type Potion = {
	id: string,
	stat: Mushroom.Stat,
	strength: number,
	seconds: number,
	brewer: number,
	-- What other players pay for it. 0 means it isn't for sale.
	price: number,
}
export type Boost = { stat: Mushroom.Stat, strength: number, secondsLeft: number }
-- Whether the player has seen what a kind does.
export type Entry = { eaten: boolean, brewed: boolean }
export type Profile = {
	coins: number,
	points: { [Mushroom.Stat]: number },
	levels: { [string]: number },
	potions: { Potion },
	health: Health.Health,
	role: Roles.Role,
	-- Potions brewed and valuable mushrooms eaten.
	counts: { witch: number, forager: number },
	-- Every kind picked so far, by its number as text.
	notebook: { [string]: Entry },
}

local Profile = {}

Profile.MAX_POINTS = 100
Profile.MAX_COINS = 1_000_000_000
Profile.MAX_POTIONS = 10
Profile.MAX_PRICE = 100_000
Profile.BOOST_SECONDS = 180
Profile.SENSE_STUDS = 40
Profile.MIN_SENSE_STUDS = 10

function Profile.new(): Profile
	return {
		coins = 0,
		points = { speed = 0, jump = 0, nose = 0 },
		levels = { basket = 0, boots = 0, lens = 0 },
		potions = {},
		health = Health.healthy(),
		role = "none",
		counts = { witch = 0, forager = 0 },
		notebook = {},
	}
end

local function with(profile: Profile, changes: { [string]: any }): Profile
	local copy: any = table.clone(profile)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

local function practise(profile: Profile, event: Roles.Event): Profile
	local counts = table.clone(profile.counts)
	if event == "brewed" then
		counts.witch += 1
	else
		counts.forager += 1
	end
	return with(profile, { counts = counts, role = Roles.next(profile.role, event) or profile.role })
end

function Profile.switchRole(profile: Profile): Profile?
	local role = Roles.next(profile.role, "switched")
	if not role or profile.counts[role] == 0 then
		return nil
	end
	return with(profile, { role = role })
end

function Profile.roleLevel(profile: Profile): number
	return if profile.role == "none" then 0 else Roles.level(profile.counts[profile.role])
end

local function perk(profile: Profile, role: Roles.Role): number
	return if profile.role == role then Roles.perk(Profile.roleLevel(profile)) else 1
end

local function learn(profile: Profile, kind: number, seen: "picked" | "eaten" | "brewed"): Profile
	local entry = profile.notebook[tostring(kind)]
	if entry and (seen == "picked" or entry[seen]) then
		return profile
	end
	local new: any = if entry then table.clone(entry) else { eaten = false, brewed = false }
	if seen ~= "picked" then
		new[seen] = true
	end
	local notebook = table.clone(profile.notebook)
	notebook[tostring(kind)] = new
	return with(profile, { notebook = notebook })
end

function Profile.pick(profile: Profile, mushroom: Mushroom.Mushroom): Profile
	return learn(profile, mushroom.kind, "picked")
end

function Profile.eat(profile: Profile, mushroom: Mushroom.Mushroom): Profile
	local rarity = Rarities[mushroom.rarity]
	if mushroom.poisonous then
		return with(profile, { health = Health.poison(profile.health, rarity.poison) })
	end
	local points = table.clone(profile.points)
	local stat = Kinds[mushroom.kind].eatStat
	points[stat] = math.min(points[stat] + rarity.points, Profile.MAX_POINTS)
	return learn(practise(with(profile, { points = points }), "ate"), mushroom.kind, "eaten")
end

function Profile.sell(profile: Profile, mushroom: Mushroom.Mushroom): Profile
	if mushroom.poisonous then
		return profile
	end
	local coins = math.min(profile.coins + Rarities[mushroom.rarity].price, Profile.MAX_COINS)
	return with(profile, { coins = coins })
end

function Profile.canBrew(profile: Profile): boolean
	return #profile.potions < Profile.MAX_POTIONS
end

function Profile.brew(profile: Profile, mushroom: Mushroom.Mushroom, userId: number, id: string): Profile
	assert(Profile.canBrew(profile), "no room for another potion")
	if not mushroom.poisonous then
		return profile
	end
	local brewed = practise(profile, "brewed")
	local potions = table.clone(profile.potions)
	table.insert(potions, {
		id = id,
		stat = Kinds[mushroom.kind].brewStat,
		strength = Rarities[mushroom.rarity].potion,
		seconds = math.round(Profile.BOOST_SECONDS * perk(brewed, "witch")),
		brewer = userId,
		price = 0,
	})
	return learn(with(brewed, { potions = potions }), mushroom.kind, "brewed")
end

function Profile.findPotion(profile: Profile, id: string): (Potion?, number?)
	for index, potion in profile.potions do
		if potion.id == id then
			return potion, index
		end
	end
	return nil, nil
end

function Profile.drink(profile: Profile, id: string, userId: number): (Profile?, Boost?)
	local potion, index = Profile.findPotion(profile, id)
	if not potion then
		return nil, nil
	end
	local potions = table.clone(profile.potions)
	table.remove(potions, index)
	local health = profile.health
	if potion.brewer ~= userId then
		health = Health.cure(health, potion.strength)
	end
	local boost = { stat = potion.stat, strength = potion.strength, secondsLeft = potion.seconds }
	return with(profile, { potions = potions, health = health }), boost
end

local function priced(potion: Potion, price: number): Potion
	local copy = table.clone(potion)
	copy.price = price
	return copy
end

function Profile.give(from: Profile, to: Profile, id: string): (Profile?, Profile?)
	local potion, index = Profile.findPotion(from, id)
	if not potion or not Profile.canBrew(to) then
		return nil, nil
	end
	local left, right = table.clone(from.potions), table.clone(to.potions)
	table.remove(left, index)
	table.insert(right, priced(potion, 0))
	return with(from, { potions = left }), with(to, { potions = right })
end

function Profile.setPrice(profile: Profile, id: string, price: number): Profile?
	local potion, index = Profile.findPotion(profile, id)
	if not potion or not index or price % 1 ~= 0 or price < 0 or price > Profile.MAX_PRICE then
		return nil
	end
	local potions = table.clone(profile.potions)
	potions[index] = priced(potion, price)
	return with(profile, { potions = potions })
end

-- The buyer says which price they saw, so it can't change while they decide.
function Profile.trade(seller: Profile, buyer: Profile, id: string, price: number): (Profile?, Profile?)
	local potion = Profile.findPotion(seller, id)
	if not potion or potion.price == 0 or potion.price ~= price or buyer.coins < price then
		return nil, nil
	end
	local left, right = Profile.give(seller, buyer, id)
	if not left or not right then
		return nil, nil
	end
	return with(left, { coins = math.min(left.coins + price, Profile.MAX_COINS) }),
		with(right, { coins = right.coins - price })
end

function Profile.buy(profile: Profile, itemId: string): Profile?
	local item = Equipment[itemId]
	local level = item and item.levels[profile.levels[itemId] + 1]
	if not level or profile.coins < level.price then
		return nil
	end
	local levels = table.clone(profile.levels)
	levels[itemId] += 1
	return with(profile, { coins = profile.coins - level.price, levels = levels })
end

function Profile.equipment(profile: Profile, itemId: string): number
	local item, level = Equipment[itemId], profile.levels[itemId]
	return if level == 0 then item.start else item.levels[level].value
end

-- Can go below 0 while poisoned, so a beginner feels it too.
function Profile.stat(profile: Profile, stat: Mushroom.Stat, boost: Boost?): number
	local value = profile.points[stat]
	if boost and boost.stat == stat then
		value += boost.strength
	end
	if profile.health.status == "poisoned" then
		value -= profile.health.strength
	end
	return value
end

-- How far away, in studs, the player can sense a mushroom.
function Profile.senseRange(profile: Profile, boost: Boost?): number
	local studs = Profile.SENSE_STUDS + Profile.stat(profile, "nose", boost)
	return math.max(studs, Profile.MIN_SENSE_STUDS) * perk(profile, "forager")
end

function Profile.walkSpeed(profile: Profile, boost: Boost?): number
	local speed = 16 + Profile.stat(profile, "speed", boost) * 0.12 + Profile.equipment(profile, "boots")
	return math.clamp(speed, 8, 36)
end

function Profile.jumpHeight(profile: Profile, boost: Boost?): number
	return math.clamp(7.2 + Profile.stat(profile, "jump", boost) * 0.08, 3, 20)
end

local function number(value: any, max: number): number
	assert(type(value) == "number" and value >= 0 and value < math.huge, "save has a bad number")
	return math.min(value, max)
end

local function stat(value: any): Mushroom.Stat
	assert(table.find(Mushroom.STATS, value), "save has an unknown stat")
	return value
end

-- Checks a saved profile. An error means it must not be used or saved over.
function Profile.read(raw: any): Profile
	local profile = Profile.new()
	if raw == nil then
		return profile
	end
	profile.coins = number(raw.coins, Profile.MAX_COINS)
	for _, name in Mushroom.STATS do
		profile.points[name] = number(raw.points[name], Profile.MAX_POINTS)
	end
	for itemId, item in Equipment do
		profile.levels[itemId] = number(raw.levels[itemId] or 0, #item.levels)
	end
	for _, potion in raw.potions do
		assert(type(potion.id) == "string", "save has a potion without an id")
		table.insert(profile.potions, {
			id = potion.id,
			stat = stat(potion.stat),
			strength = number(potion.strength, 100),
			seconds = number(potion.seconds, 3_600),
			-- Studio's test players have negative ids.
			brewer = assert(tonumber(potion.brewer), "save has a bad brewer"),
			price = number(potion.price, Profile.MAX_PRICE),
		})
	end
	if raw.health.status == "poisoned" then
		profile.health = {
			status = "poisoned",
			strength = number(raw.health.strength, 100),
			secondsLeft = number(raw.health.secondsLeft, Health.POISON_SECONDS),
		}
	end
	assert(raw.role == "none" or raw.role == "witch" or raw.role == "forager", "save has an unknown role")
	profile.role = raw.role
	profile.counts.witch = number(raw.counts.witch, math.huge)
	profile.counts.forager = number(raw.counts.forager, math.huge)
	for key, entry in raw.notebook do
		assert(Kinds[tonumber(key)], "save has an unknown mushroom")
		profile.notebook[key] = { eaten = entry.eaten == true, brewed = entry.brewed == true }
	end
	return profile
end

return Profile
