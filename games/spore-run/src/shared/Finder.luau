-- What a page is searched by: the words on it, and the filters it belongs to.
export type Entry = { words: { string }, tags: { string } }
export type Find = { text: string, filter: string }

local Finder = {}

Finder.ALL = "All"

function Finder.new(): Find
	return { text = "", filter = Finder.ALL }
end

function Finder.isOn(find: Find): boolean
	return find.filter ~= Finder.ALL or string.match(find.text, "%S") ~= nil
end

-- Every typed word has to be somewhere, in any order: "speed moss" finds a Moss Crown that gives speed.
function Finder.keeps(find: Find, entry: Entry): boolean
	if find.filter ~= Finder.ALL and not table.find(entry.tags, find.filter) then
		return false
	end
	local all = string.lower(table.concat(entry.words, " "))
	for word in string.gmatch(string.lower(find.text), "%S+") do
		if not string.find(all, word, 1, true) then
			return false
		end
	end
	return true
end

return Finder
