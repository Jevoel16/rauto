local fs = require("@lune/fs")
local process = require("@lune/process")

local Games = require("./lib/games")
local Map = require("./lib/map")

local name = assert(process.args[1], "Which game? For example: lune run save-map my-game")
local target = `{Games.folder(name)}/map.rbxm`

fs.writeFile(target, Map.extract(fs.readFile(`build/{name}.rbxl`)))
print(`Saved the map to {target}`)
