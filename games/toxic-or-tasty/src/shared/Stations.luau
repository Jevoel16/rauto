local Workspace = game:GetService("Workspace")

local Plot = require("./Plot")

-- How close, in studs, a player has to stand to use each one.
local DISTANCES = { Merchant = 18, Shop = 18, Wheel = 18, Cauldron = 13 }

local Stations = {}

-- The server decides with this. The client only uses it to show what would work.
function Stations.isNear(player: Player, station: string): boolean
	local character = player.Character
	local camp = Workspace.Map:FindFirstChild("Camp")
	local model = camp and camp:FindFirstChild(station)
	if not character or not model then
		return false
	end
	return (character:GetPivot().Position - model:GetPivot().Position).Magnitude <= DISTANCES[station]
end

-- Whether a player stands in their own garden, or right next to it.
function Stations.isInGarden(player: Player): boolean
	local character = player.Character
	local gardens = Workspace.Map:FindFirstChild("Gardens")
	local plot = gardens and gardens:FindFirstChild(`Plot{player:GetAttribute("Plot")}`) :: BasePart?
	if not character or not plot then
		return false
	end
	local place = plot.CFrame:PointToObjectSpace(character:GetPivot().Position)
	local reach = Plot.HALF + 4
	return math.abs(place.X) <= reach and math.abs(place.Z) <= reach and math.abs(place.Y) <= 12
end

return Stations
