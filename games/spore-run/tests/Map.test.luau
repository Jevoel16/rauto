local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Path = require("../src/shared/Path")

-- The real map, so a change in Studio can't break the path without a failing test.
local map: any = roblox.deserializeModel(fs.readFile("games/spore-run/map.rbxm"))[1]

for index, section in Path.SECTIONS do
	local folder = map.Sections:FindFirstChild(section.id)
	assert(folder, `the map has {section.name}`)
	assert(folder.Arch.Sign, "with a sign over the way in")
	local spots = folder.Spots:GetChildren()
	assert(#spots >= 6, `{section.name} has room for its mushrooms`)
	for _, spot in spots do
		local at = spot.CFrame.Position
		assert(Path.sectionAt(at.X, at.Z) == index, `{spot.Name} stands in {section.name}`)
		assert(math.abs(at.X) <= Path.HALF - 5, `{spot.Name} is clear of the wall`)
	end
end

local plots = map.Gardens:GetChildren()
assert(#plots == 8, "a garden for everyone")
for _, plot in plots do
	assert(
		Path.isHome(plot.CFrame.Position.X, plot.CFrame.Position.Z - 16),
		`{plot.Name} is on the safe side of the line`
	)
end
for _, station in { "Shop", "Merchant", "Spawn", "Leaderboards" } do
	assert(map.Camp:FindFirstChild(station), `home has the {station}`)
end
for _, spot in map.PortalSpots:GetChildren() do
	assert(Path.sectionAt(spot.CFrame.Position.X, spot.CFrame.Position.Z), "portals hide along the path")
end
