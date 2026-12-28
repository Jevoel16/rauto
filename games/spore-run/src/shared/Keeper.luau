-- The big old mushroom that guards a section. Picking something there wakes it.
export type Status = "sleeping" | "waking" | "chasing" | "sprinting" | "returning"
export type Event = "robbed" | "woke" | "lost" | "fellBehind" | "closedIn" | "arrived"

local transitions: { [Status]: { [Event]: Status } } = {
	sleeping = { robbed = "waking" },
	waking = { woke = "chasing", lost = "returning" },
	chasing = { lost = "returning", fellBehind = "sprinting" },
	sprinting = { lost = "returning", closedIn = "chasing" },
	returning = { robbed = "chasing", arrived = "sleeping" },
}

local Keeper = {}

-- The moment to run before it starts moving.
Keeper.WAKE_SECONDS = 1.2
-- How close it has to get, in studs.
Keeper.REACH = 7
-- How long someone it caught can't move.
Keeper.STUN_SECONDS = 1.5
-- Farther behind than this it sprints, until it is this close. Near enough to feel it, too far to be grabbed.
Keeper.FAR, Keeper.CLOSE = 30, 20
-- A sprint is twice its own speed, and always a bit faster than whoever it is after.
Keeper.SPRINT, Keeper.OUTRUN = 2, 1.25
-- How much faster it goes back, so its section isn't empty for long.
Keeper.RETURN_PACE = 2.5

function Keeper.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

-- What the distance to the thief means for a keeper that runs, or nil when nothing changes.
function Keeper.hurry(status: Status, gap: number): Event?
	if status == "chasing" and gap > Keeper.FAR then
		return "fellBehind"
	elseif status == "sprinting" and gap <= Keeper.CLOSE then
		return "closedIn"
	end
	return nil
end

-- How far it gets in one step. A sprint ends next to the thief, never on top of them.
function Keeper.studs(status: Status, own: number, thief: number, gap: number, delta: number): number
	if status ~= "sprinting" then
		return own * delta
	end
	local speed = math.max(own * Keeper.SPRINT, thief * Keeper.OUTRUN)
	-- One stud past the line, or it would come ever closer to it and never arrive.
	return math.min(speed * delta, math.max(0, gap - Keeper.CLOSE + 1))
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
