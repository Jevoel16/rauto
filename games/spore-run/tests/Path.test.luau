local Path = require("../src/shared/Path")

local last = { speed = 0, best = 0 }
for index, section in Path.SECTIONS do
	local total, better = 0, 0
	for rarity, weight in section.weights do
		total += weight
		better += rarity * weight
	end
	assert(total == 1_000, `{section.name} has chances that add up`)
	assert(better > last.best, `{section.name} grows better mushrooms than the one before`)
	assert(section.speed > last.speed, `{section.name} asks for more speed`)
	assert(section.slow > 0, `{section.name} has a debuff`)
	last = { speed = section.speed, best = better }

	local walk = section.speed * Path.pace(index, Path.CHILL_SECONDS, 1)
	assert(Path.keeperSpeed(index, index, 1) < walk, `the advised speed is enough in {section.name}`)
	local before = Path.SECTIONS[index - 1]
	if before then
		local slower = before.speed * Path.pace(index, Path.CHILL_SECONDS, 1)
		assert(Path.keeperSpeed(index, index, 1) > slower, `the speed for {before.name} is not`)
	end
	for here = 1, index do
		for _, strength in { 1, 0.6, 0.25 } do
			local wind = if Path.SECTIONS[here].effect == "windy"
				then Path.WIND * strength * Path.GUST.seconds / Path.GUST.every
				else 0
			local run = section.speed * Path.pace(here, Path.CHILL_SECONDS, strength) - wind
			assert(
				Path.keeperSpeed(index, here, strength) < run,
				`the speed for {section.name} is enough all the way home`
			)
		end
	end
	assert(Path.sectionAt(0, Path.startOf(index) - 1) == index, "a section starts at its line")
	assert(Path.sectionAt(0, Path.startOf(index) - Path.LENGTH + 1) == index, "and ends at the next")
end

assert(Path.sectionAt(0, 0) == nil and Path.sectionAt(0, 50) == nil, "home is no section")
assert(Path.sectionAt(0, Path.END - 1) == nil and Path.sectionAt(400, -20) == nil, "nor is anywhere off the path")
assert(Path.isHome(0, 10) and not Path.isHome(0, -1) and not Path.isHome(2_500, 3_000), "home starts at the line")

assert(Path.strength({}) == 1 and Path.strength({ 0, 0 }) == 1, "no protection, the whole debuff")
assert(math.abs(Path.strength({ 50, 50 }) - 0.25) < 1e-9, "protections multiply")
assert(Path.strength({ 100, 100, 100 }) > 0, "nothing removes a debuff completely")

assert(Path.pace(nil, 100, 1) == 1, "no debuff at home")
assert(Path.pace(4, 0, 1) == 1, "the cold starts at nothing")
assert(Path.pace(4, 1, 1) > Path.pace(4, 3, 1), "and grows")
assert(Path.pace(4, 3, 1) == Path.pace(4, 90, 1), "up to a limit")
assert(Path.pace(2, 0, 0.5) > Path.pace(2, 0, 1), "protection helps")

-- Every debuff has to be felt, also with the best charm.
for index, section in Path.SECTIONS do
	assert(Path.pace(index, 90, 1) <= 0.88, `{section.name} slows a new player down`)
	assert(
		Path.LENGTH / section.speed > Path.CHILL_SECONDS / 2,
		`nobody is through {section.name} before the cold is felt`
	)
	assert(Path.pace(index, 90, Path.strength({ 40 })) <= 0.93, `and {section.name} is felt with a charm`)
end
