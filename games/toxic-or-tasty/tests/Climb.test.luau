local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Profile = require("../src/shared/Profile")
local Rides = require("../src/shared/Rides")

local GRAVITY = 196.2
-- The lowest a broom's rider can hover over a landing.
local HOVER = 4.6
-- Roblox lifts a character onto a ledge a little above its jump. Measured in Studio with caps 3 studs thick:
-- 1 stud always works, and the first rise of a part never gives 2.5. Thinner caps can be climbed, so that varies.
local THICKNESS, EASY_LEDGE, MOST_LEDGE = 3, 1, 2.5
-- The jump stat that is enough for each part of the course.
local STATS = { 0, 25, 50, 80 }

local map = roblox.deserializeModel(fs.readFile("games/toxic-or-tasty/map.rbxm"))[1]
local climb = map.Landmarks.Climb
local steps, landings = {}, {}
for _, part in climb:GetChildren() do
	local cap = { x = part.CFrame.X, z = part.CFrame.Z, y = part.CFrame.Y + part.Size.X / 2, radius = part.Size.Y / 2 }
	if part.Name == "Step" or part.Name == "Landing" then
		assert(part.Size.X == THICKNESS, "every cap is thick enough")
	end
	if part.Name == "Step" then
		cap.section = part:GetAttribute("Section")
		steps[part:GetAttribute("Order")] = cap
	elseif part.Name == "Landing" then
		landings[part:GetAttribute("Landing")] = cap
	end
end
assert(#landings == 4 and #steps == 20, "the whole course is in the map")

local function jumpHeight(stat: number): number
	local profile = Profile.new()
	profile.role = "witch"
	profile.points.witch.jump = stat
	return Profile.jumpHeight(profile)
end

-- Whether someone with no speed points gets from one cap to the next. Takes off 1 stud before the edge.
local function canJump(from, to, height: number, ledge: number): boolean
	local rise = to.y - from.y
	if rise > height + ledge then
		return false
	end
	local start = math.sqrt(2 * GRAVITY * height)
	local seconds = (start + math.sqrt(math.max(0, start * start - 2 * GRAVITY * rise))) / GRAVITY
	local gap = math.sqrt((to.x - from.x) ^ 2 + (to.z - from.z) ^ 2) - from.radius - to.radius
	return gap + 1 <= Profile.walkSpeed(Profile.new()) * seconds
end

local function canCross(section: number, stat: number, ledge: number): boolean
	local from = landings[section - 1] or { x = steps[1].x, z = steps[1].z, y = 0, radius = steps[1].radius }
	for _, step in steps do
		if step.section == section then
			if not canJump(from, step, jumpHeight(stat), ledge) then
				return false
			end
			from = step
		end
	end
	return canJump(from, landings[section], jumpHeight(stat), ledge)
end

for section, stat in STATS do
	assert(canCross(section, stat, EASY_LEDGE), `{stat} jump is enough for part {section}`)
	if stat > 0 then
		assert(
			not canCross(section, STATS[section - 1], MOST_LEDGE),
			`part {section} needs more jump than the one before`
		)
	end
end

local lowest, highest = math.huge, 0
for _, chest in require("../src/shared/Chests") do
	for _, look in chest.rides do
		if look.kind == "broom" then
			local height = Rides.find(look.name).height
			lowest, highest = math.min(lowest, height), math.max(highest, height)
		end
	end
end
assert(landings[1].y + HOVER <= lowest, "every broom reaches the first landing")
assert(landings[2].y + HOVER > lowest, "the first broom doesn't reach the second")
assert(landings[4].y + HOVER <= highest, "the best broom reaches the top")

-- A portal nearby would be easy to spot from up there.
for _, spot in map.PortalSpots:GetChildren() do
	for _, landing in landings do
		local distance = math.sqrt((spot.CFrame.X - landing.x) ^ 2 + (spot.CFrame.Z - landing.z) ^ 2)
		assert(distance > 120, "no secret portal opens near the climb")
	end
end
