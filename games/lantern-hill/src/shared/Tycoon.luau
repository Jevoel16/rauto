local Builds = require("./Builds")
local Coins = require("./Coins")

local Tycoon = {}

export type Save = { coins: number, built: number }

-- The collector stops filling after this many seconds of income.
Tycoon.COLLECTOR_SECONDS = 300

local function isWholeNumber(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0
end

function Tycoon.newSave(): Save
	return { coins = 0, built = 0 }
end

function Tycoon.readSave(raw: any): Save
	if raw == nil then
		return Tycoon.newSave()
	end
	assert(type(raw) == "table", "save is not a table")
	assert(isWholeNumber(raw.coins) and isWholeNumber(raw.built), "save has a bad number")
	return { coins = math.min(raw.coins, Coins.MAX), built = math.min(raw.built, #Builds) }
end

function Tycoon.nextBuild(save: Save): Builds.Build?
	return Builds[save.built + 1]
end

function Tycoon.buyNext(save: Save): Save?
	local build = Tycoon.nextBuild(save)
	if not build or save.coins < build.price then
		return nil
	end
	return { coins = save.coins - build.price, built = save.built + 1 }
end

function Tycoon.income(save: Save, hasDouble: boolean): number
	local total = 0
	for index = 1, save.built do
		total += Builds[index].income
	end
	return if hasDouble then total * 2 else total
end

function Tycoon.fill(waiting: number, income: number): number
	-- max: losing the pass must not take away coins already waiting.
	return math.max(waiting, math.min(waiting + income, income * Tycoon.COLLECTOR_SECONDS))
end

function Tycoon.collect(save: Save, waiting: number): Save
	return { coins = Coins.add(save.coins, waiting), built = save.built }
end

return Tycoon
