local Fight = require("./Fight")

export type Stat = "speed" | "jump" | "nose"
export type Kind = {
	name: string,
	palette: number,
	pattern: string,
	rarity: number,
	eatStat: Stat,
	-- What its potion adds, for good.
	brewStat: Fight.Stat,
}

local STATS: { Stat } = { "speed", "jump", "nose" }

-- In the same order as Colors.palettes. Saves store a kind's number, so never reorder either list.
local PALETTES = {
	"Ember",
	"Frost",
	"Moss",
	"Honey",
	"Dusk",
	"Coral",
	"Slate",
	"Plum",
	"Butter",
	"Rust",
	"Mint",
	"Ink",
	"Rose",
	"Sand",
	"Storm",
	"Lime",
	"Cherry",
	"Sky",
	"Copper",
	"Pearl",
}

local PATTERNS = {
	{ id = "rim", name = "Rimcap" },
	{ id = "ring", name = "Ringstem" },
	{ id = "skirt", name = "Skirt" },
	{ id = "crown", name = "Crown" },
	{ id = "ribs", name = "Parasol" },
	{ id = "firefly", name = "Firefly" },
	{ id = "lantern", name = "Lantern" },
	{ id = "twin", name = "Twin" },
	{ id = "drip", name = "Weeper" },
	{ id = "star", name = "Starcap" },
}

-- How many kinds each rarity has, from Common to Mythic.
local PER_RARITY = { 60, 50, 40, 25, 15, 10 }

local rarities = {}
for rarity, count in PER_RARITY do
	for _ = 1, count do
		table.insert(rarities, rarity)
	end
end

local Kinds: { Kind } = {}
for palette, first in PALETTES do
	for _, pattern in PATTERNS do
		local number = #Kinds
		-- 73 shares no factor with 200, so this shuffles the rarities without repeats.
		local place = number * 73 % #rarities
		local eat = place % 3
		table.insert(Kinds, {
			name = `{first} {pattern.name}`,
			palette = palette,
			pattern = pattern.id,
			rarity = rarities[place + 1],
			eatStat = STATS[eat + 1],
			-- Not in the same order as eating, so one doesn't give away the other.
			brewStat = Fight.STATS[(eat + 1 + place // 3 % 2) % 3 + 1],
		})
	end
end

-- Never grows by chance: see Field.growSecret.
table.insert(Kinds, {
	name = "Moonlit Whisper",
	palette = #PALETTES + 1,
	pattern = "star",
	rarity = 7,
	eatStat = "nose",
	brewStat = "attack",
})

return Kinds
