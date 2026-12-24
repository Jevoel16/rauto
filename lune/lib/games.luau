local fs = require("@lune/fs")

local Games = {}

function Games.folder(name: string): string
	if name == "template" then
		return "template"
	end
	assert(string.match(name, "^[a-z0-9][a-z0-9%-]*$"), "Use lowercase letters, numbers and hyphens in the game name.")
	local folder = `games/{name}`
	assert(fs.isDir(folder), `No game in {folder}. Copy template/ there first.`)
	return folder
end

function Games.all(): { string }
	local names = { "template" }
	for _, entry in fs.readDir("games") do
		if fs.isDir(`games/{entry}`) then
			table.insert(names, entry)
		end
	end
	return names
end

return Games
