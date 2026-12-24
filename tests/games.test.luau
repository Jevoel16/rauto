local Games = require("../lune/lib/games")

assert(Games.folder("template") == "template", "finds the template")
assert(not pcall(Games.folder, "../secrets"), "rejects a path")
assert(not pcall(Games.folder, "no-such-game"), "rejects a game that doesn't exist")
assert(table.find(Games.all(), "template"), "lists the template")
