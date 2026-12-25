local Equipment = require("./Equipment")
local Health = require("./Health")
local Mushroom = require("./Mushroom")
local Rarities = require("./Rarities")

export type Potion = { stat: Mushroom.Stat, strength: number, brewer: number }
export type Boost = { stat: Mushroom.Stat, strength: number, secondsLeft: number }
export type Forager = {
	coins: number,
	points: { [Mushroom.Stat]: number },
	levels: { [string]: number },
	potions: { Potion },
	health: Health.Health,
}

local Forager = {}

Forager.MAX_POINTS = 100
Forager.MAX_COINS = 1_000_000_000
Forager.MAX_POTIONS = 10
Forager.BOOST_SECONDS = 180

function Forager.new(): Forager
	return {
		coins = 0,
		points = { speed = 0, jump = 0, nose = 0 },
		levels = { basket = 0, boots = 0, lens = 0 },
		potions = {},
		health = Health.healthy(),
	}
end

local function with(forager: Forager, changes: { [string]: any }): Forager
	local copy: any = table.clone(forager)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

function Forager.eat(forager: Forager, mushroom: Mushroom.Mushroom): Forager
	local rarity = Rarities[mushroom.rarity]
	if mushroom.poisonous then
		return with(forager, { health = Health.poison(forager.health, rarity.poison) })
	end
	local points = table.clone(forager.points)
	points[mushroom.stat] = math.min(points[mushroom.stat] + rarity.points, Forager.MAX_POINTS)
	return with(forager, { points = points })
end

function Forager.sell(forager: Forager, mushroom: Mushroom.Mushroom): Forager
	if mushroom.poisonous then
		return forager
	end
	local coins = math.min(forager.coins + Rarities[mushroom.rarity].price, Forager.MAX_COINS)
	return with(forager, { coins = coins })
end

function Forager.canBrew(forager: Forager): boolean
	return #forager.potions < Forager.MAX_POTIONS
end

function Forager.brew(forager: Forager, mushroom: Mushroom.Mushroom, userId: number): Forager
	assert(Forager.canBrew(forager), "no room for another potion")
	if not mushroom.poisonous then
		return forager
	end
	local potions = table.clone(forager.potions)
	table.insert(potions, {
		stat = mushroom.stat,
		strength = Rarities[mushroom.rarity].potion,
		brewer = userId,
	})
	return with(forager, { potions = potions })
end

function Forager.drink(forager: Forager, index: number, userId: number): (Forager?, Boost?)
	local potion = forager.potions[index]
	if not potion then
		return nil, nil
	end
	local potions = table.clone(forager.potions)
	table.remove(potions, index)
	local health = forager.health
	if potion.brewer ~= userId then
		health = Health.cure(health, potion.strength)
	end
	local boost = { stat = potion.stat, strength = potion.strength, secondsLeft = Forager.BOOST_SECONDS }
	return with(forager, { potions = potions, health = health }), boost
end

function Forager.give(from: Forager, to: Forager, index: number): (Forager?, Forager?)
	local potion = from.potions[index]
	if not potion or not Forager.canBrew(to) then
		return nil, nil
	end
	local left, right = table.clone(from.potions), table.clone(to.potions)
	table.insert(right, table.remove(left, index) :: Potion)
	return with(from, { potions = left }), with(to, { potions = right })
end

function Forager.buy(forager: Forager, itemId: string): Forager?
	local item = Equipment[itemId]
	local level = item and item.levels[forager.levels[itemId] + 1]
	if not level or forager.coins < level.price then
		return nil
	end
	local levels = table.clone(forager.levels)
	levels[itemId] += 1
	return with(forager, { coins = forager.coins - level.price, levels = levels })
end

function Forager.equipment(forager: Forager, itemId: string): number
	local item, level = Equipment[itemId], forager.levels[itemId]
	return if level == 0 then item.start else item.levels[level].value
end

-- Can go below 0 while poisoned, so a beginner feels it too.
function Forager.stat(forager: Forager, stat: Mushroom.Stat, boost: Boost?): number
	local value = forager.points[stat]
	if boost and boost.stat == stat then
		value += boost.strength
	end
	if forager.health.status == "poisoned" then
		value -= forager.health.strength
	end
	return value
end

return Forager
