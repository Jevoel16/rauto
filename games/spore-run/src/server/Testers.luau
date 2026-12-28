-- Who gets free things to try out in the real game. Only the server knows this list.
-- Empty it before the game opens to everyone.
local LIST = { 4068754690, 243415370 }

local Testers = {}

function Testers.has(userId: number): boolean
	return table.find(LIST, userId) ~= nil
end

return Testers
