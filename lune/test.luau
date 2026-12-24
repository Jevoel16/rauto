local fs = require("@lune/fs")
local process = require("@lune/process")

local Games = require("./lib/games")

local folders = { "tests" }
for _, name in Games.all() do
	table.insert(folders, `{Games.folder(name)}/tests`)
end

local passed, failed = 0, 0
for _, folder in folders do
	if not fs.isDir(folder) then
		continue
	end
	for _, file in fs.readDir(folder) do
		if not string.match(file, "%.test%.luau$") then
			continue
		end
		local path = `{folder}/{file}`
		local result = process.exec("lune", { "run", path })
		if result.ok then
			passed += 1
			print(`ok    {path}`)
		else
			failed += 1
			print(`FAIL  {path}\n{result.stderr}`)
		end
	end
end

print(`{passed} passed, {failed} failed`)
if failed > 0 or passed == 0 then
	process.exit(1)
end
