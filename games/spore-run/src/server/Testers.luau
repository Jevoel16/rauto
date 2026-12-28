-- Who gets free things to try out in the real game. Only the server knows this list.
-- Empty since the game is for everyone. While testing: 4068754690, 243415370.
local LIST: { number } = {}

local Testers = {}

-- Thanked in the game for good, also when the list above is empty.
Testers.CREDITS = { { userId = 243415370, title = "Playtester" } }
-- What stands over their head.
local TITLES: { [number]: string } = { [4068754690] = "Creator", [243415370] = "Playtester" }

function Testers.has(userId: number): boolean
	return table.find(LIST, userId) ~= nil
end

function Testers.titleOf(userId: number): string?
	return TITLES[userId]
end

return Testers
