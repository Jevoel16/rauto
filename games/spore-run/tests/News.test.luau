local Mushroom = require("../src/shared/Mushroom")
local News = require("../src/shared/News")

assert(News.isWorthIt(5) and News.isWorthIt(6), "Legendary and Mythic are news")
assert(not News.isWorthIt(4) and not News.isWorthIt(Mushroom.SECRET), "the secret one never tells where it is")

local line, best = News.line({ { rarity = 5, section = 7 } })
assert(line == "Legendary mushroom in Cinder Field!" and best == 5, "says what and where")
line, best = News.line({
	{ rarity = 5, section = 8 },
	{ rarity = 6, section = 8 },
	{ rarity = 5, section = 6 },
	{ rarity = 5, section = 8 },
	{ rarity = 5, section = 5 },
})
assert(
	line == "Mythic mushroom in Moon Deep! Legendary mushroom in Gusty Gap, Topsy Glade and Moon Deep!" and best == 6,
	"the rarest first, and each place once"
)
