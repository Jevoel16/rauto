local fs = require("@lune/fs")
local process = require("@lune/process")

local Games = require("./lib/games")

local names = if process.args[1] then { process.args[1] } else Games.all()

if not fs.isDir("build") then
	fs.writeDir("build")
end

for _, name in names do
	local folder = Games.folder(name)
	local place = `build/{name}.rbxl`
	-- The old place may hold map edits that were never saved with save-map.
	if fs.isFile(place) then
		fs.copy(place, `build/{name}.old.rbxl`, true)
	end
	local result = process.exec("rojo", { "build", folder, "--output", place })
	if not result.ok then
		print(result.stderr)
		process.exit(1)
	end
	print(`Built {place}`)
end
