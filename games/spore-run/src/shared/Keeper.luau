-- The big old mushroom that guards a section. Picking something there wakes it.
export type Status = "sleeping" | "waking" | "chasing" | "returning"
export type Event = "robbed" | "woke" | "lost" | "arrived"

local transitions: { [Status]: { [Event]: Status } } = {
	sleeping = { robbed = "waking" },
	waking = { woke = "chasing", lost = "returning" },
	chasing = { lost = "returning" },
	returning = { robbed = "chasing", arrived = "sleeping" },
}

local Keeper = {}

-- The moment to run before it starts moving.
Keeper.WAKE_SECONDS = 1.2
-- How close it has to get, in studs.
Keeper.REACH = 7
-- How long someone it caught can't move.
Keeper.STUN_SECONDS = 1.5
-- How much faster it goes back, so its section isn't empty for long.
Keeper.RETURN_PACE = 2.5

function Keeper.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- One step in a straight line. Returns the new place, and whether it got there.
function Keeper.step(x: number, z: number, toX: number, toZ: number, studs: number): (number, number, boolean)
	local dx, dz = toX - x, toZ - z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance <= studs then
		return toX, toZ, true
	end
	return x + dx / distance * studs, z + dz / distance * studs, false
end

return Keeper
