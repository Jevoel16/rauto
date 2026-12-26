local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Garden = require("../src/shared/Garden")
local Plot = require("../src/shared/Plot")

assert(#Plot.BEDS == Garden.MOST_BEDS, "a place for every bed")
local spots = {
	{ spot = Plot.BASKET, width = Plot.PAD_WIDTH + 0.6 },
	{ spot = Plot.SPAWN, width = 1 },
	{ spot = Plot.MUSIC, width = 3 },
	{ spot = Plot.CAULDRON, width = 3.6 },
}
for _, bed in Plot.BEDS do
	table.insert(spots, { spot = bed, width = Plot.BED_WIDTH })
end
for id in Garden.UPGRADES do
	table.insert(spots, { spot = Plot.PADS[id], width = Plot.PAD_WIDTH })
end
for index, a in spots do
	assert(math.abs(a.spot.x) + a.width / 2 <= Plot.HALF, "inside the fence")
	assert(math.abs(a.spot.z) + a.width / 2 <= Plot.HALF, "inside the fence")
	for other = index + 1, #spots do
		local b = spots[other]
		local gap = math.sqrt((a.spot.x - b.spot.x) ^ 2 + (a.spot.z - b.spot.z) ^ 2)
		assert(gap >= (a.width + b.width) / 2, "nothing in a garden overlaps")
	end
end
assert(Plot.isOn(0, -8, Plot.BASKET, 4) and not Plot.isOn(0, -4, Plot.BASKET, 4), "knows what someone stands on")

local map = roblox.deserializeModel(fs.readFile("games/toxic-or-tasty/map.rbxm"))[1]
local plots = map.Gardens:GetChildren()
assert(#plots == 8, "eight gardens in the map")

local function isClear(plot, position, room: number): boolean
	local place = plot.CFrame:PointToObjectSpace(position)
	return math.abs(place.X) >= Plot.HALF + room or math.abs(place.Z) >= Plot.HALF + room
end

for index = 1, 8 do
	local plot = map.Gardens[`Plot{index}`]
	for _, path in map.Ground:GetChildren() do
		if path.Name == "Path" then
			assert(isClear(plot, path.CFrame.Position, 0), `Plot{index} leaves the paths free`)
		end
	end
	for _, zone in map.Zones:GetChildren() do
		for _, spot in zone.Spots:GetChildren() do
			assert(isClear(plot, spot.CFrame.Position, 6), `no mushroom grows in Plot{index}`)
		end
	end
	for _, spot in map.PortalSpots:GetChildren() do
		assert(isClear(plot, spot.CFrame.Position, 12), `no secret portal opens at Plot{index}`)
	end
	for _, tree in map.Trees:GetChildren() do
		local trunk = if tree:IsA("BasePart") then tree else tree:FindFirstChildWhichIsA("BasePart")
		assert(isClear(plot, trunk.CFrame.Position, 3), `no tree stands in Plot{index}`)
	end
	for _, other in plots do
		if other ~= plot then
			for _, x in { -Plot.HALF, 0, Plot.HALF } do
				for _, z in { -Plot.HALF, 0, Plot.HALF } do
					local corner = (other.CFrame * roblox.CFrame.new(x, 0, z)).Position
					assert(isClear(plot, corner, 0), `Plot{index} doesn't touch {other.Name}`)
				end
			end
		end
	end
end
