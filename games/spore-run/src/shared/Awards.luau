local Equipment = require("./Equipment")
local Extras = require("./Extras")
local Kinds = require("./Kinds")
local Profile = require("./Profile")
local Rides = require("./Rides")

export type Award = {
	-- Saved, so never change one.
	id: string,
	name: string,
	about: string,
	goal: number,
	coins: number,
	-- The extra it belongs to. It is left out along with that.
	extra: string?,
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

local function farthest(profile: Profile.Profile): number
	return profile.farthest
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

local ALL: { Award } = {
	{ id = "pick1", name = "First Find", about = "Pick a mushroom", goal = 1, coins = 25, count = tally("picked") },
	{
		id = "bring10",
		name = "Home Run",
		about = "Bring home 10 mushrooms",
		goal = 10,
		coins = 150,
		count = tally("brought"),
	},
	{
		id = "bring100",
		name = "Regular Route",
		about = "Bring home 100 mushrooms",
		goal = 100,
		coins = 3_000,
		count = tally("brought"),
	},
	{
		id = "bring1000",
		name = "Worn-out Boots",
		about = "Bring home 1,000 mushrooms",
		goal = 1_000,
		coins = 150_000,
		count = tally("brought"),
	},
	{
		id = "caught1",
		name = "Rude Awakening",
		about = "Get caught by a keeper",
		goal = 1,
		coins = 50,
		count = tally("caught"),
	},
	{
		id = "caught50",
		name = "It Knows Your Name",
		about = "Get caught by a keeper 50 times",
		goal = 50,
		coins = 2_500,
		count = tally("caught"),
	},
	{
		id = "grow1",
		name = "It Has a Face",
		about = "Grow a tasty mushroom",
		goal = 1,
		coins = 25,
		count = tally("grown"),
	},
	{
		id = "grow50",
		name = "Full House",
		about = "Grow 50 tasty mushrooms",
		goal = 50,
		coins = 2_500,
		count = tally("grown"),
	},
	{
		id = "grow500",
		name = "Mushroom Parent",
		about = "Grow 500 tasty mushrooms",
		goal = 500,
		coins = 100_000,
		count = tally("grown"),
	},
	{
		id = "stink1",
		name = "What's That Smell",
		about = "Grow a toxic mushroom",
		goal = 1,
		coins = 50,
		count = tally("stinkers"),
	},
	{
		id = "stink50",
		name = "Still Smells",
		about = "Grow 50 toxic mushrooms",
		goal = 50,
		coins = 5_000,
		count = tally("stinkers"),
	},
	{
		id = "helped10",
		name = "Good Neighbor",
		about = "Water 10 sprouts in other gardens",
		goal = 10,
		coins = 500,
		count = tally("helped"),
	},
	{
		id = "bog",
		name = "Muddy Shoes",
		about = "Bring one home from Gluebell Bog",
		goal = 2,
		coins = 150,
		count = farthest,
	},
	{
		id = "dell",
		name = "Cold Feet",
		about = "Bring one home from Shiver Dell",
		goal = 4,
		coins = 2_000,
		count = farthest,
	},
	{
		id = "glade",
		name = "Which Way Is Left",
		about = "Bring one home from Topsy Glade",
		goal = 6,
		coins = 40_000,
		count = farthest,
	},
	{
		id = "deep",
		name = "To the Moon and Back",
		about = "Bring one home from Moon Deep",
		goal = 8,
		coins = 1_000_000,
		count = farthest,
	},
	{ id = "kinds10", name = "Note Taker", about = "Find 10 kinds", goal = 10, coins = 100, count = kindsFound(1) },
	{
		id = "kinds50",
		name = "Second Notebook",
		about = "Find 50 kinds",
		goal = 50,
		coins = 5_000,
		count = kindsFound(1),
	},
	{
		id = "kinds100",
		name = "Halfway There",
		about = "Find 100 kinds",
		goal = 100,
		coins = 50_000,
		count = kindsFound(1),
	},
	{
		id = "kinds200",
		name = "The Whole Path",
		about = `Find {#Kinds - 1} kinds`,
		goal = #Kinds - 1,
		coins = 2_000_000,
		count = kindsFound(1),
	},
	{
		id = "epic1",
		name = "Worth the Walk",
		about = "Find an Epic kind or better",
		goal = 1,
		coins = 1_000,
		count = kindsFound(4),
	},
	{
		id = "legendary1",
		name = "Living Legend",
		about = "Find a Legendary kind or better",
		goal = 1,
		coins = 10_000,
		count = kindsFound(5),
	},
	{
		id = "mythic1",
		name = "Nobody Will Believe It",
		about = "Find a Mythic kind",
		goal = 1,
		coins = 100_000,
		count = kindsFound(6),
	},
	{
		id = "secret1",
		name = "Our Little Secret",
		about = "Find the secret mushroom",
		goal = 1,
		coins = 250_000,
		count = kindsFound(7),
	},
	{ id = "brew1", name = "First Batch", about = "Brew a potion", goal = 1, coins = 50, count = tally("brewed") },
	{
		id = "brew100",
		name = "Bottomless Cauldron",
		about = "Brew 100 potions",
		goal = 100,
		coins = 50_000,
		count = tally("brewed"),
	},
	{
		id = "soup5",
		name = "Soup Again",
		about = "Make plain soup 5 times",
		goal = 5,
		coins = 300,
		count = tally("soup"),
	},
	{
		id = "give5",
		name = "Pass It On",
		about = "Give away 5 potions",
		goal = 5,
		coins = 1_000,
		count = tally("given"),
	},
	{
		id = "sell1",
		name = "Open for Business",
		about = "Sell a potion to another player",
		goal = 1,
		coins = 500,
		count = tally("potionsSold"),
	},
	{
		id = "earn1",
		name = "Regular Customer",
		about = "Earn 10,000 coins from the merchant",
		goal = 10_000,
		coins = 1_000,
		count = tally("earned"),
	},
	{
		id = "earn2",
		name = "The Merchant's Favorite",
		about = "Earn 1,000,000 coins from the merchant",
		goal = 1_000_000,
		coins = 50_000,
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
		coins = 5_000_000,
		count = upgrades,
	},
	{
		id = "ride1",
		name = "Off Your Feet",
		about = "Win a ride",
		goal = 1,
		coins = 250,
		extra = "rides",
		count = ridesFrom(1),
	},
	{
		id = "ride10",
		name = "Full Stable",
		about = "Win 10 different rides",
		goal = 10,
		coins = 20_000,
		extra = "rides",
		count = ridesFrom(1),
	},
	{
		id = "golden1",
		name = "Something Shiny",
		about = "Win a ride from a Golden chest or better",
		goal = 1,
		coins = 15_000,
		extra = "rides",
		count = ridesFrom(4),
	},
	{
		id = "portal1",
		name = "Wrong Door",
		about = "Step through a holiday portal",
		goal = 1,
		coins = 1_000,
		extra = "portals",
		count = tally("portals"),
	},
	{
		id = "quiz1",
		name = "Pencils Ready",
		about = "Score in the daily quiz",
		goal = 1,
		coins = 250,
		extra = "quiz",
		count = tally("quizzes"),
	},
	{
		id = "quizWin1",
		name = "Top of the Class",
		about = "Win the daily quiz",
		goal = 1,
		coins = 2_500,
		extra = "quiz",
		count = tally("quizWins"),
	},
}

local LIST: { Award } = {}
for _, award in ALL do
	if not award.extra or (Extras :: any)[award.extra] then
		table.insert(LIST, award)
	end
end
Awards.LIST = LIST

-- The long-term goal: the last rank needs every achievement.
Awards.RANKS = {
	{ name = "Newcomer", needs = 0 },
	{ name = "Runner", needs = 5 },
	{ name = "Pathfinder", needs = 11 },
	{ name = "Mushroom Scholar", needs = 18 },
	{ name = "Path Elder", needs = 26 },
	{ name = "Keeper of the Path", needs = #LIST },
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

-- How far each one is, in the order of the list.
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
