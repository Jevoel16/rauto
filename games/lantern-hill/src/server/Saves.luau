local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Tycoon = require(ReplicatedStorage.Shared.Tycoon)

local TRIES = 3

-- An unpublished place has no data stores, so progress lasts one playtest.
local canSave = not (RunService:IsStudio() and game.GameId == 0)
local store = if canSave then DataStoreService:GetDataStore("Tycoon") else nil

local Saves = {}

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
		return true, Tycoon.newSave()
	end
	local ok, raw = retry(TRIES, function()
		return store:GetAsync(tostring(userId))
	end)
	if not ok then
		return false, raw
	end
	return pcall(Tycoon.readSave, raw)
end

local function write(userId: number, save: Tycoon.Save, tries: number)
	if not store then
		return
	end
	local ok, problem = retry(tries, function()
		return store:UpdateAsync(tostring(userId), function()
			return save, { userId }
		end)
	end)
	if not ok then
		warn(`Couldn't save player {userId}: {problem}`)
	end
end

function Saves.writeFinal(userId: number, save: Tycoon.Save)
	write(userId, save, TRIES)
end

-- No retries: a late one could replace the newer save made when the player leaves.
function Saves.autosave(userId: number, save: Tycoon.Save)
	write(userId, save, 1)
end

return Saves
