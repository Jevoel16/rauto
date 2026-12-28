-- Every few minutes it rains spores: for a minute, better mushrooms grow in every section.
local Rain = {}

Rain.EVERY = 480
Rain.SECONDS = 60
-- Mushrooms grow like they do this many sections farther on.
Rain.LUCK = 2

-- The same on every server, from the clock. Returns whether it rains and the seconds until that changes.
function Rain.at(now: number): (boolean, number)
	local into = now % Rain.EVERY
	if into < Rain.SECONDS then
		return true, Rain.SECONDS - into
	end
	return false, Rain.EVERY - into
end

return Rain
