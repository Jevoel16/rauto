local Profile = require("../src/shared/Profile")
local SaveLock = require("../src/server/SaveLock")

local NOW = 1_000
local function withCoins(coins: number): any
	local profile = Profile.new()
	profile.coins = coins
	return profile
end

local first = assert(SaveLock.claim(withCoins(5), "a", NOW), "claims a free save")
assert(Profile.read(first).coins == 5, "a locked save still reads as a profile")
assert(SaveLock.claim(first, "b", NOW + 60) == nil, "another session has to wait")
assert(SaveLock.claim(first, "a", NOW + 60), "a repeated claim of the same session works")

local saved = assert(SaveLock.save(first, "a", withCoins(9), NOW + 60), "the owner saves")
assert(saved.coins == 9 and saved.lock.renewedAt == NOW + 60, "saving renews the lock")
assert(SaveLock.save(saved, "b", withCoins(0), NOW + 61) == nil, "nobody else can save")
assert(SaveLock.claim(saved, "b", NOW + 60 + SaveLock.EXPIRES_AFTER - 1) == nil, "a renewed lock lasts")

local final = assert(SaveLock.release(saved, "a", withCoins(12)), "the owner lets go")
assert(final.coins == 12 and final.lock == nil, "keeps the last progress and drops the lock")
assert(SaveLock.save(final, "a", withCoins(9), NOW + 62) == nil, "a late autosave can't undo the last save")

local second = assert(SaveLock.claim(final, "b", NOW + 62), "the next server can start right away")
assert(second.coins == 12, "with the newest progress")
assert(SaveLock.release(second, "a", withCoins(9)) == nil, "the old server can't write over it")

local crashed = assert(SaveLock.claim(saved, "b", NOW + 60 + SaveLock.EXPIRES_AFTER), "an old lock runs out")
assert(crashed.coins == 9 and crashed.lock.token == "b", "and the save moves to the new session")
assert(SaveLock.save(crashed, "a", withCoins(1), NOW + 300) == nil, "a server that comes back is refused")

assert(assert(SaveLock.release(first, "a"), "lets go without progress").coins == 5, "leaves the save as it was")
assert(SaveLock.save(nil, "a", withCoins(1), NOW) == nil, "doesn't bring back a deleted save")
