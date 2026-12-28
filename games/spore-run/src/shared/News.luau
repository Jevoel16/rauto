local Path = require("./Path")
local Rarities = require("./Rarities")

export type Grown = { rarity: number, section: number }

-- What everyone hears about rare mushrooms. The secret one has its own news, without a place.
local News = {}

News.FROM, News.TO = 5, 6

function News.isWorthIt(rarity: number): boolean
	return rarity >= News.FROM and rarity <= News.TO
end

-- One line for all that grew since the last one, the rarest first. Also returns the rarest.
function News.line(grown: { Grown }): (string, number)
	local parts, best = {}, 0
	for rarity = News.TO, News.FROM, -1 do
		local names = {}
		for index, section in Path.SECTIONS do
			for _, one in grown do
				if one.rarity == rarity and one.section == index then
					table.insert(names, section.name)
					break
				end
			end
		end
		if #names > 0 then
			best = math.max(best, rarity)
			local last = table.remove(names) :: string
			local places = if #names > 0 then `{table.concat(names, ", ")} and {last}` else last
			table.insert(parts, `{Rarities[rarity].name} mushroom in {places}!`)
		end
	end
	return table.concat(parts, " "), best
end

return News
