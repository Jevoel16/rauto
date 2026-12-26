local Equipment = require("./Equipment")
local Kinds = require("./Kinds")
local Mushroom = require("./Mushroom")
local Profile = require("./Profile")
local Rides = require("./Rides")
local Roles = require("./Roles")

export type Award = {
	-- Saved, so never change one.
	id: string,
	name: string,
	about: string,
	goal: number,
	coins: number,
	count: (Profile.Profile) -> number,
}

local Awards = {}

local function tally(name: string): (Profile.Profile) -> number
	return function(profile)
		return profile.tallies[name] or 0
	end
end

local function kindsFound(rarity: number): (Profile.Profile) -> number
	return function(profile)
		local total = 0
		for key in profile.notebook do
			if Kinds[tonumber(key) :: number].rarity >= rarity then
				total += 1
			end
		end
		return total
	end
end

local function bestStat(profile: Profile.Profile): number
	local best = 0
	for _, stat in Mushroom.STATS do
		best = math.max(best, profile.points.witch[stat], profile.points.forager[stat])
	end
	return best
end

local function upgrades(profile: Profile.Profile): number
	local total = 0
	for _, level in profile.levels do
		total += level
	end
	return total
end

local allUpgrades = 0
for _, item in Equipment do
	allUpgrades += #item.levels
end

local function bestLevel(profile: Profile.Profile): number
	return math.max(Roles.level(profile.counts.witch), Roles.level(profile.counts.forager))
end

local function lowestLevel(profile: Profile.Profile): number
	return math.min(Roles.level(profile.counts.witch), Roles.level(profile.counts.forager))
end

local function ridesFrom(chest: number): (Profile.Profile) -> number
	return function(profile)
		local total = 0
		for name in profile.rides do
			local ride = Rides.find(name)
			if ride and ride.chest >= chest then
				total += 1
			end
		end
		return total
	end
end

local TOP_LEVEL = #Roles.LEVELS

local LIST: { Award } = {
	{ id = "pick1", name = "First Find", about = "Pick a mushroom", goal = 1, coins = 25, count = tally("picked") },
	{
		id = "pick50",
		name = "Basket Case",
		about = "Pick 50 mushrooms",
		goal = 50,
		coins = 150,
		count = tally("picked"),
	},
	{
		id = "pick500",
		name = "Forest Regular",
		about = "Pick 500 mushrooms",
		goal = 500,
		coins = 1_500,
		count = tally("picked"),
	},
	{
		id = "helped10",
		name = "Good Neighbor",
		about = "Water 10 sprouts in other gardens",
		goal = 10,
		coins = 150,
		count = tally("helped"),
	},
	{
		id = "careful10",
		name = "Steady Hands",
		about = "Make 10 careful pulls",
		goal = 10,
		coins = 100,
		count = tally("careful"),
	},
	{
		id = "careful100",
		name = "Never Torn",
		about = "Make 100 careful pulls",
		goal = 100,
		coins = 750,
		count = tally("careful"),
	},
	{
		id = "tree10",
		name = "Branch Manager",
		about = "Pick 10 mushrooms up in trees",
		goal = 10,
		coins = 300,
		count = tally("pickedTree"),
	},
	{
		id = "cave10",
		name = "Mind Your Head",
		about = "Pick 10 mushrooms underground",
		goal = 10,
		coins = 300,
		count = tally("pickedCave"),
	},
	{
		id = "high5",
		name = "Head in the Clouds",
		about = "Pick 5 mushrooms on Cloudcap Climb",
		goal = 5,
		coins = 400,
		count = tally("pickedHigh"),
	},
	{ id = "kinds10", name = "Note Taker", about = "Find 10 kinds", goal = 10, coins = 100, count = kindsFound(1) },
	{
		id = "kinds50",
		name = "Second Notebook",
		about = "Find 50 kinds",
		goal = 50,
		coins = 500,
		count = kindsFound(1),
	},
	{
		id = "kinds100",
		name = "Halfway There",
		about = "Find 100 kinds",
		goal = 100,
		coins = 2_000,
		count = kindsFound(1),
	},
	{
		id = "kinds200",
		name = "The Whole Forest",
		about = `Find all {#Kinds} kinds`,
		goal = #Kinds,
		coins = 20_000,
		count = kindsFound(1),
	},
	{
		id = "epic1",
		name = "Worth the Walk",
		about = "Find an Epic kind or better",
		goal = 1,
		coins = 200,
		count = kindsFound(4),
	},
	{
		id = "legendary1",
		name = "Living Legend",
		about = "Find a Legendary kind or better",
		goal = 1,
		coins = 750,
		count = kindsFound(5),
	},
	{
		id = "mythic1",
		name = "Nobody Will Believe It",
		about = "Find a Mythic kind",
		goal = 1,
		coins = 3_000,
		count = kindsFound(6),
	},
	{ id = "eat1", name = "Tasty", about = "Eat a good mushroom", goal = 1, coins = 25, count = tally("eaten") },
	{
		id = "eat100",
		name = "Second Helpings",
		about = "Eat 100 good mushrooms",
		goal = 100,
		coins = 1_000,
		count = tally("eaten"),
	},
	{
		id = "poison1",
		name = "Toxic",
		about = "Eat a poisonous mushroom",
		goal = 1,
		coins = 25,
		count = tally("poisoned"),
	},
	{
		id = "poison25",
		name = "Iron Stomach",
		about = "Eat 25 poisonous mushrooms and live",
		goal = 25,
		coins = 400,
		count = tally("poisoned"),
	},
	{
		id = "death1",
		name = "Should Have Waited",
		about = "Eat a second poisonous one while poisoned",
		goal = 1,
		coins = 50,
		count = tally("deaths"),
	},
	{ id = "stat50", name = "Growing Up", about = "Reach 50 in any stat", goal = 50, coins = 500, count = bestStat },
	{
		id = "stat100",
		name = "Fully Grown",
		about = "Reach 100 in any stat",
		goal = 100,
		coins = 2_000,
		count = bestStat,
	},
	{ id = "brew1", name = "First Batch", about = "Brew a potion", goal = 1, coins = 25, count = tally("brewed") },
	{
		id = "brew100",
		name = "Bottomless Cauldron",
		about = "Brew 100 potions",
		goal = 100,
		coins = 1_000,
		count = tally("brewed"),
	},
	{
		id = "soup5",
		name = "Soup Again",
		about = "Make plain soup 5 times",
		goal = 5,
		coins = 75,
		count = tally("soup"),
	},
	{
		id = "cured1",
		name = "Good Neighbours",
		about = "Get cured by another player's potion",
		goal = 1,
		coins = 150,
		count = tally("cured"),
	},
	{ id = "give5", name = "Pass It On", about = "Give away 5 potions", goal = 5, coins = 200, count = tally("given") },
	{
		id = "sell1",
		name = "Open for Business",
		about = "Sell a potion to another player",
		goal = 1,
		coins = 150,
		count = tally("potionsSold"),
	},
	{
		id = "earn1000",
		name = "Regular Customer",
		about = "Earn 1,000 coins from the merchant",
		goal = 1_000,
		coins = 200,
		count = tally("earned"),
	},
	{
		id = "earn50000",
		name = "The Merchant's Favourite",
		about = "Earn 50,000 coins from the merchant",
		goal = 50_000,
		coins = 5_000,
		count = tally("earned"),
	},
	{
		id = "upgrade1",
		name = "Better Gear",
		about = "Buy an upgrade in the shop",
		goal = 1,
		coins = 50,
		count = upgrades,
	},
	{
		id = "upgradeAll",
		name = "Nothing Left to Buy",
		about = "Buy every upgrade in the shop",
		goal = allUpgrades,
		coins = 3_000,
		count = upgrades,
	},
	{
		id = "level5",
		name = "Knows the Trade",
		about = "Reach level 5 in a role",
		goal = 5,
		coins = 500,
		count = bestLevel,
	},
	{
		id = "level10",
		name = "Master of One",
		about = "Reach level 10 in a role",
		goal = TOP_LEVEL,
		coins = 2_500,
		count = bestLevel,
	},
	{
		id = "bothLevel10",
		name = "Two Hats",
		about = "Reach level 10 as Witch and as Forager",
		goal = TOP_LEVEL,
		coins = 10_000,
		count = lowestLevel,
	},
	{ id = "ride1", name = "Off Your Feet", about = "Win a ride", goal = 1, coins = 100, count = ridesFrom(1) },
	{
		id = "ride10",
		name = "Full Stable",
		about = "Win 10 different rides",
		goal = 10,
		coins = 2_000,
		count = ridesFrom(1),
	},
	{
		id = "golden1",
		name = "Something Shiny",
		about = "Win a ride from a Golden chest or better",
		goal = 1,
		coins = 1_500,
		count = ridesFrom(4),
	},
	{
		id = "portal1",
		name = "Wrong Door",
		about = "Step through a holiday portal",
		goal = 1,
		coins = 500,
		count = tally("portals"),
	},
	{
		id = "quiz1",
		name = "Pencils Ready",
		about = "Score in the daily quiz",
		goal = 1,
		coins = 100,
		count = tally("quizzes"),
	},
	{
		id = "quizWin1",
		name = "Top of the Class",
		about = "Win the daily quiz",
		goal = 1,
		coins = 750,
		count = tally("quizWins"),
	},
}
Awards.LIST = LIST

-- The long-term goal: the last rank needs every achievement.
Awards.RANKS = {
	{ name = "Newcomer", needs = 0 },
	{ name = "Picker", needs = 5 },
	{ name = "Pathfinder", needs = 12 },
	{ name = "Mushroom Scholar", needs = 20 },
	{ name = "Forest Elder", needs = 30 },
	{ name = "Keeper of the Forest", needs = #LIST },
}

-- Pays every achievement that was just reached. Returns the same profile when there is none.
function Awards.collect(profile: Profile.Profile): (Profile.Profile, { Award })
	local new = {}
	for _, award in LIST do
		if not profile.awards[award.id] and award.count(profile) >= award.goal then
			table.insert(new, award)
		end
	end
	if #new == 0 then
		return profile, new
	end
	local after, awards = table.clone(profile), table.clone(profile.awards)
	for _, award in new do
		awards[award.id] = true
		after.coins = math.min(after.coins + award.coins, Profile.MAX_COINS)
	end
	after.awards = awards
	return after, new
end

-- How far each one is, in the order of the list. A finished one stays full, also when a stat drops later.
function Awards.progress(profile: Profile.Profile): { number }
	local progress = {}
	for index, award in LIST do
		progress[index] = if profile.awards[award.id]
			then award.goal
			else math.min(award.count(profile), award.goal - 1)
	end
	return progress
end

function Awards.countDone(progress: { number }): number
	local done = 0
	for index, award in LIST do
		if progress[index] >= award.goal then
			done += 1
		end
	end
	return done
end

-- The place in Awards.RANKS for a number of finished achievements.
function Awards.rank(done: number): number
	local rank = 1
	for index, step in Awards.RANKS do
		if done >= step.needs then
			rank = index
		end
	end
	return rank
end

return Awards
