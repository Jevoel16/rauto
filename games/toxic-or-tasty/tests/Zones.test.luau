local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Atlas = require("../src/shared/Atlas")
local Profile = require("../src/shared/Profile")
local Zones = require("../src/shared/Zones")

local last = 0
for _, gate in Zones.GATES do
	assert(gate.price > last and gate.need <= Profile.MAX_POINTS, `{gate.name} costs more than the one before`)
	last = gate.price
end
assert(Zones.find("GiantGrove") and not Zones.find("Camp") and not Zones.find(5), "finds gates by id")
assert(assert(Zones.closedAt({}, -10, -480, 0)).id == "GiantGrove", "a closed zone is closed")
assert(Zones.closedAt({ GiantGrove = true }, -10, -480, 0) == nil, "an open one isn't")
assert(Zones.closedAt({}, 0, 0, 0) == nil, "camp is always open")
assert(Zones.mayEnter({}, "Old Mill") and not Zones.mayEnter({}, "Giant Grove"), "far zones need their gate")
assert(Zones.mayEnter({ GiantGrove = true }, "Giant Grove"), "and let in who opened it")
assert(assert(Zones.nextClosed({ GiantGrove = true })).id == "LilyLake", "knows the next goal")

local poor = Profile.new()
poor.coins = 299
poor.points.jump = 5
assert(Profile.openGate(poor, "GiantGrove") == nil, "needs the coins")
poor.coins, poor.points.jump = 300, 4
assert(Profile.openGate(poor, "GiantGrove") == nil, "and the stat")
poor.points.jump = 5
local open = assert(Profile.openGate(poor, "GiantGrove"), "opens with both")
assert(open.coins == 0 and open.points.jump == 5 and open.zones.GiantGrove, "only the coins are used up")
assert(Profile.openGate(open, "GiantGrove") == nil and not poor.zones.GiantGrove, "pays once, on a copy")
assert(Profile.openGate(open, "Camp") == nil, "rejects an unknown gate")
assert(Profile.read(open).zones.GiantGrove, "an open gate is saved")

local map = roblox.deserializeModel(fs.readFile("games/toxic-or-tasty/map.rbxm"))[1]
local function gap(gate, position): number
	return math.sqrt((position.X - gate.x) ^ 2 + (position.Z - gate.z) ^ 2) - gate.radius
end
for index, gate in Zones.GATES do
	assert(string.gsub(gate.id, "(%l)(%u)", "%1 %2") == gate.name, "the name fits the folder in the map")
	for _, spot in map.Zones[gate.id].Spots:GetChildren() do
		assert(gap(gate, spot.CFrame.Position) < -4, `every mushroom of {gate.name} is behind its hedge`)
	end
	for _, plot in map.Gardens:GetChildren() do
		assert(gap(gate, plot.CFrame.Position) > 40, `{gate.name} is far from the gardens`)
	end
	for other = index + 1, #Zones.GATES do
		local next = Zones.GATES[other]
		local distance = math.sqrt((gate.x - next.x) ^ 2 + (gate.z - next.z) ^ 2)
		assert(distance > gate.radius + next.radius, "hedges don't cross")
	end
	local x, z = Zones.entrance(gate, Atlas.TRAILS)
	assert(math.abs(math.sqrt((x - gate.x) ^ 2 + (z - gate.z) ^ 2) - gate.radius) < 0.01, "the gate is on the edge")
end
for _, zone in map.Zones:GetChildren() do
	if not Zones.find(zone.Name) then
		for _, spot in zone.Spots:GetChildren() do
			local p = spot.CFrame.Position
			assert(not Zones.closedAt({}, p.X, p.Z, -4), `{zone.Name} stays open for beginners`)
		end
	end
end
assert(not map.Camp:FindFirstChild("Cauldron"), "cauldrons stand in gardens now")
