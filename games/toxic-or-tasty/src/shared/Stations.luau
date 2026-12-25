local Workspace = game:GetService("Workspace")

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

return Stations
