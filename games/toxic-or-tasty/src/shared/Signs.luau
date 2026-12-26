local Signs = {}

export type Kind = "cap" | "spots" | "gills" | "smell"
export type Looks = { [Kind]: string }

Signs.KINDS = { "cap", "spots", "gills", "smell" } :: { Kind }

Signs.LOOKS = {
	cap = { "round", "flat", "pointed" },
	spots = { "none", "small", "large" },
	gills = { "pale", "dark", "striped" },
	smell = { "sweet", "earthy", "sour" },
} :: { [Kind]: { string } }

-- Two warnings make a mushroom poisonous.
Signs.LIMIT = 2

-- roll(n) returns a whole number from 1 to n. Tests pass their own.
export type Roll = (number) -> number

-- "a flat cap", "small spots", "dark gills", "a sour smell"
function Signs.phrase(kind: Kind, look: string): string
	if kind == "cap" or kind == "smell" then
		return `{if string.match(look, "^[aeiou]") then "an" else "a"} {look} {kind}`
	end
	return `{if look == "none" then "no" else look} {kind}`
end

function Signs.newWarnings(roll: Roll): Looks
	local safeKind = Signs.KINDS[roll(#Signs.KINDS)]
	local warnings: Looks = {}
	for _, kind in Signs.KINDS do
		if kind ~= safeKind then
			local looks = Signs.LOOKS[kind]
			warnings[kind] = looks[roll(#looks)]
		end
	end
	return warnings
end

function Signs.found(looks: Looks, warnings: Looks): { Kind }
	local found = {}
	for _, kind in Signs.KINDS do
		if warnings[kind] and looks[kind] == warnings[kind] then
			table.insert(found, kind)
		end
	end
	return found
end

function Signs.isPoisonous(looks: Looks, warnings: Looks): boolean
	return #Signs.found(looks, warnings) >= Signs.LIMIT
end

function Signs.lookFor(poisonous: boolean, warnings: Looks, roll: Roll): Looks
	-- Listing every combination keeps the roll fair and always finishes.
	local options: { Looks } = {}
	for _, cap in Signs.LOOKS.cap do
		for _, spots in Signs.LOOKS.spots do
			for _, gills in Signs.LOOKS.gills do
				for _, smell in Signs.LOOKS.smell do
					local looks: Looks = { cap = cap, spots = spots, gills = gills, smell = smell }
					if Signs.isPoisonous(looks, warnings) == poisonous then
						table.insert(options, looks)
					end
				end
			end
		end
	end
	return options[roll(#options)]
end

-- Checks looks from a save.
function Signs.read(raw: any): Looks
	local looks: Looks = {}
	for _, sign in Signs.KINDS do
		assert(table.find(Signs.LOOKS[sign], raw[sign]), "save has an unknown look")
		looks[sign] = raw[sign]
	end
	return looks
end

return Signs
