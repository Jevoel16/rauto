-- Only one session at a time may use a save. Its lock is stored next to the progress.
-- Each function returns what to store, or nil when the save belongs to another session.
local SaveLock = {}

-- Three missed autosaves: that server has crashed, so its lock no longer counts.
SaveLock.EXPIRES_AFTER = 180

function SaveLock.claim(raw: any, token: string, now: number): any?
	local lock = raw.lock
	if lock and lock.token ~= token and now - lock.renewedAt < SaveLock.EXPIRES_AFTER then
		return nil
	end
	local new = table.clone(raw)
	new.lock = { token = token, renewedAt = now }
	return new
end

local function isMine(raw: any, token: string): boolean
	return raw ~= nil and raw.lock ~= nil and raw.lock.token == token
end

function SaveLock.save(raw: any, token: string, progress: any, now: number): any?
	return if isMine(raw, token) then SaveLock.claim(progress, token, now) else nil
end

-- The last save of a session. Without progress, what is stored stays as it is.
function SaveLock.release(raw: any, token: string, progress: any?): any?
	if not isMine(raw, token) then
		return nil
	end
	local new = table.clone(progress or raw)
	new.lock = nil
	return new
end

return SaveLock
