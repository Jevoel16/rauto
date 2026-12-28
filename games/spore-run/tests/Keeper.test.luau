local Keeper = require("../src/shared/Keeper")

assert(Keeper.next("sleeping", "robbed") == "waking", "a pick wakes it")
assert(Keeper.next("waking", "woke") == "chasing", "then it runs")
assert(Keeper.next("waking", "lost") == "returning", "unless everyone already left")
assert(Keeper.next("chasing", "lost") == "returning", "it gives up when nobody is left on the path")
assert(Keeper.next("returning", "robbed") == "chasing", "it is still awake on the way back")
assert(Keeper.next("returning", "arrived") == "sleeping", "and lies down again")
assert(Keeper.next("sleeping", "woke") == nil, "it never wakes up by itself")
assert(Keeper.next("sleeping", "lost") == nil and Keeper.next("chasing", "robbed") == nil, "nothing else happens")

local x, z, arrived = Keeper.step(0, 0, 0, -10, 4)
assert(x == 0 and z == -4 and not arrived, "walks straight toward its goal")
x, z, arrived = Keeper.step(0, -8, 0, -10, 4)
assert(z == -10 and arrived, "and doesn't walk past it")
x, z, arrived = Keeper.step(3, 3, 3, 3, 0)
assert(x == 3 and z == 3 and arrived, "standing still is fine")

assert(Keeper.next("chasing", "fellBehind") == "sprinting", "it sprints when the thief gets away")
assert(Keeper.next("sprinting", "closedIn") == "chasing", "until it is close")
assert(Keeper.next("sprinting", "lost") == "returning" and Keeper.next("sleeping", "fellBehind") == nil, "nothing else")
assert(Keeper.hurry("chasing", 31) == "fellBehind" and Keeper.hurry("chasing", 25) == nil, "only from far away")
assert(Keeper.hurry("sprinting", 20) == "closedIn" and Keeper.hurry("sprinting", 25) == nil, "and up to close by")
assert(Keeper.studs("chasing", 20, 90, 50, 0.1) == 2, "its own speed when it chases")
assert(Keeper.studs("sprinting", 60, 40, 90, 0.1) == 12, "twice that in a sprint")
assert(Keeper.studs("sprinting", 20, 80, 90, 0.1) == 10, "or faster, to keep up with a fast thief")
assert(Keeper.studs("sprinting", 60, 40, 22, 0.1) == 3, "but a sprint never ends in a grab")

-- A whole chase in steps like on the server: the thief moves, the keeper steps, and only then it looks how close it is.
local function chase(own: number, thief: number, seconds: number): number
	local gap, status: Keeper.Status = 90, "chasing"
	for _ = 1, seconds * 10 do
		gap += thief * 0.1
		gap -= math.min(gap, Keeper.studs(status, own, thief, gap, 0.1))
		local change = Keeper.hurry(status, gap)
		status = if change then Keeper.next(status, change) :: Keeper.Status else status
		if gap <= Keeper.REACH then
			return gap
		end
	end
	return gap
end
assert(chase(50, 45, 12) <= Keeper.REACH, "it catches someone who is a bit too slow")
assert(chase(50, 53, 30) > Keeper.REACH, "but not someone who is just fast enough")
assert(chase(50, 90, 30) < Keeper.FAR + 10, "and it stays close behind anyone")
