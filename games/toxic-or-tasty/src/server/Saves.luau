local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Profile = require(ReplicatedStorage.Shared.Profile)

local SaveLock = require(script.Parent.SaveLock)

local TRIES = 3
-- How long a new server waits for the last one to finish saving.
local CLAIM_TRIES = 8
local CLAIM_WAIT = 5

export type LoadResult = "loaded" | "busy" | "failed"
-- "lost" means another server has taken the save over.
export type SaveResult = "saved" | "lost" | "failed"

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

-- Changes the stored save. The second result is nil when the lock belongs to another session.
local function update(userId: number, tries: number, change: (raw: any) -> any?): (boolean, any)
	assert(store, "this place has no data stores")
	return retry(tries, function()
		local new
		store:UpdateAsync(key(userId), function(raw)
			new = change(raw)
			return new, { userId }
		end)
		return new
	end)
end

-- The token names this session. Every later save needs the same one.
function Saves.load(userId: number, token: string): (LoadResult, any)
	if not store then
		return "loaded", Profile.new()
	end
	for attempt = 1, CLAIM_TRIES do
		local ok, claimed = update(userId, TRIES, function(raw)
			return SaveLock.claim(raw or Profile.new(), token, os.time())
		end)
		if not ok then
			return "failed", claimed
		end
		if claimed then
			local isRead, profile = pcall(Profile.read, claimed)
			if not isRead then
				Saves.finish(userId, token)
			end
			return if isRead then "loaded" else "failed", profile
		end
		if attempt < CLAIM_TRIES then
			task.wait(CLAIM_WAIT)
		end
	end
	return "busy", nil
end

local function report(userId: number, ok: boolean, result: any): SaveResult
	if not ok then
		warn(`Couldn't save player {userId}: {result}`)
		return "failed"
	end
	return if result then "saved" else "lost"
end

local function write(userId: number, token: string, save: Profile.Profile, tries: number): SaveResult
	if not store then
		return "saved"
	end
	return report(
		userId,
		update(userId, tries, function(raw)
			return SaveLock.save(raw, token, save, os.time())
		end)
	)
end

function Saves.write(userId: number, token: string, save: Profile.Profile): SaveResult
	return write(userId, token, save, TRIES)
end

-- No retries: a late one could replace a newer save.
function Saves.autosave(userId: number, token: string, save: Profile.Profile): SaveResult
	return write(userId, token, save, 1)
end

-- Lets another server use the save. Without a profile, the stored progress stays as it is.
function Saves.finish(userId: number, token: string, save: Profile.Profile?): SaveResult
	if not store then
		return "saved"
	end
	return report(
		userId,
		update(userId, TRIES, function(raw)
			return SaveLock.release(raw, token, save)
		end)
	)
end

return Saves
