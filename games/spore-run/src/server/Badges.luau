local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BadgeIds = require(ReplicatedStorage.Shared.BadgeIds)

-- Gives players the Roblox badges of what they achieved.
local Badges = {}

-- What each player got or already had since they joined, so Roblox is only asked once.
local given: { [Player]: { [string]: boolean } } = {}

local function award(player: Player, id: string)
	local ok, problem = pcall(function()
		if not BadgeService:UserHasBadgeAsync(player.UserId, BadgeIds[id]) then
			BadgeService:AwardBadgeAsync(player.UserId, BadgeIds[id])
		end
	end)
	if not ok then
		warn(`Couldn't give the {id} badge: {problem}`)
		-- Tried again with the next achievement or the next visit.
		if given[player] then
			given[player][id] = nil
		end
	end
end

-- Gives the badge of every achievement in the list that has one.
function Badges.give(player: Player, awards: { [string]: boolean })
	if RunService:IsStudio() then
		return
	end
	local known = given[player] or {}
	given[player] = known
	for id, badge in BadgeIds do
		if badge ~= 0 and awards[id] and not known[id] then
			known[id] = true
			task.spawn(award, player, id)
		end
	end
end

function Badges.forget(player: Player)
	given[player] = nil
end

return Badges
