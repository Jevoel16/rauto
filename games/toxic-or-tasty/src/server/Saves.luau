local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Profile = require(ReplicatedStorage.Shared.Profile)

local TRIES = 3

-- An unpublished place has no data stores, so progress lasts one playtest.
local canSave = not (RunService:IsStudio() and game.GameId == 0)
local store = if canSave then DataStoreService:GetDataStore("Profiles") else nil

local Saves = {}

-- This exact pattern lets Roblox delete a player's data when they ask for it.
local function key(userId: number): string
	return `User_{userId}`
end

local function retry(tries: number, action: () -> any): (boolean, any)
	local ok, result
	for attempt = 1, tries do
		ok, result = pcall(action)
		if ok then
			break
		end
		if attempt < tries then
			task.wait(attempt)
		end
	end
	return ok, result
end

function Saves.load(userId: number): (boolean, any)
	if not store then
		return true, Profile.new()
	end
	local ok, raw = retry(TRIES, function()
		return store:GetAsync(key(userId))
	end)
	if not ok then
		return false, raw
	end
	return pcall(Profile.read, raw)
end

local function write(userId: number, save: Profile.Profile, tries: number): boolean
	if not store then
		return true
	end
	local ok, problem = retry(tries, function()
		return store:UpdateAsync(key(userId), function()
			return save, { userId }
		end)
	end)
	if not ok then
		warn(`Couldn't save player {userId}: {problem}`)
	end
	return ok
end

-- Returns whether it was saved.
function Saves.writeFinal(userId: number, save: Profile.Profile): boolean
	return write(userId, save, TRIES)
end

-- No retries: a late one could replace the newer save made when the player leaves.
function Saves.autosave(userId: number, save: Profile.Profile)
	write(userId, save, 1)
end

return Saves
