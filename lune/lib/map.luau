local roblox = require("@lune/roblox")

local Map = {}

function Map.extract(place: string): string
	local game = roblox.deserializePlace(place)
	local map = game:GetService("Workspace"):FindFirstChild("Map")
	assert(map, "The place has no Workspace.Map. Put everything you build inside it.")
	return roblox.serializeModel({ map })
end

return Map
