local roblox = require("@lune/roblox")

local Map = require("../lune/lib/map")

local function place(folderName: string): string
	local game = roblox.Instance.new("DataModel")
	local folder = roblox.Instance.new("Folder")
	folder.Name = folderName
	local part = roblox.Instance.new("Part")
	part.Name = "Tower"
	part.Parent = folder
	folder.Parent = game:GetService("Workspace")
	return roblox.serializePlace(game)
end

local model = roblox.deserializeModel(Map.extract(place("Map")))
assert(#model == 1 and model[1].Name == "Map", "keeps only the Map folder")
assert(model[1]:FindFirstChild("Tower"), "keeps the parts inside it")
assert(not pcall(Map.extract, place("Other")), "rejects a place without a Map")
