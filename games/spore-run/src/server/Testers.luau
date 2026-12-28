-- Who gets free things to try out in the real game. Only the server knows this list.
-- Empty it before the game opens to everyone.
local LIST = { 4068754690, 243415370 }

local Testers = {}

-- Thanked in the game for good, also when the list above is empty.
Testers.CREDITS = {
	{ userId = 4068754690, title = "Creator" },
	{ userId = 243415370, title = "Playtester" },
}

function Testers.has(userId: number): boolean
	return table.find(LIST, userId) ~= nil
end

-- What stands over the head of someone from the credits, or nil.
function Testers.titleOf(userId: number): string?
	for _, credit in Testers.CREDITS do
		if credit.userId == userId then
			return credit.title
		end
	end
	return nil
end

return Testers
