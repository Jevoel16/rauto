local Finder = require("../src/shared/Finder")

local moss = { words = { "Moss Crown", "Rare", "Eat: +4 speed" }, tags = { "Rare" } }

local function keeps(text: string, filter: string?): boolean
	return Finder.keeps({ text = text, filter = filter or Finder.ALL }, moss)
end

assert(Finder.keeps(Finder.new(), moss), "an empty search keeps everything")
assert(keeps("moss") and keeps("MOSS") and keeps("cro"), "finds part of a name in any case")
assert(keeps("speed moss"), "words can be in any order")
assert(not keeps("moss jump"), "every word has to match")
assert(keeps("", "Rare") and not keeps("", "Epic"), "filters by tag")
assert(not keeps("moss", "Epic"), "the search and the filter both have to match")
assert(not keeps("m.ss") and not keeps("%") and not keeps("["), "typed symbols are plain text")
assert(
	not Finder.isOn(Finder.new()) and not Finder.isOn({ text = "  ", filter = Finder.ALL }),
	"spaces aren't a search"
)
assert(Finder.isOn({ text = "a", filter = Finder.ALL }), "a letter is")
