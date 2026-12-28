local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hunt = require(ReplicatedStorage.Shared.Hunt)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local Portal = require(ReplicatedStorage.Shared.Portal)

local Field = require(script.Parent.Field)
local Hunter = require(script.Parent.Hunter)
local PortalModel = require(script.Parent.PortalModel)
local Travel = require(script.Parent.Travel)
local Worlds = require(script.Parent.Worlds)

local ENTER_DISTANCE = 14
-- Beside the start.
local WAY_BACK = CFrame.new(-9, 0, -3)
-- Someone with a full basket has a moment to enjoy it.
local CHEER_SECONDS = 4

type Entry = {
	status: Portal.Status,
	spot: BasePart,
	model: Model,
	world: Worlds.Built,
	seconds: number,
	trip: Trip?,
}
type Trip = {
	player: Player,
	status: Hunt.Status,
	found: { Mushroom.Mushroom },
	most: number,
	endsAt: number,
	hunter: Hunter.Hunter,
}

export type Handlers = {
	opened: () -> (),
	-- Returns how many they can carry home, or nil for someone who may not go in now.
	entered: (Player) -> number?,
	-- The hunt is over. The player is still in the world, and what they found is in the list.
	ended: (Player, Hunt.Status, { Mushroom.Mushroom }, most: number) -> (),
	-- The boss got them. What they found so far is gone, and they can go on.
	caught: (Player, from: Vector3, count: number) -> (),
	-- How fast they are on foot.
	speed: (Player) -> number,
	bringHome: (Player) -> (),
}

-- Doors that look like scenery. Behind each one is a whole land for one player.
local Portals = {}

local random = Random.new()
local open: { [BasePart]: Entry } = {}
local spots: { BasePart } = {}
local usedSlots: { [number]: boolean } = {}
local handlers: Handlers
local lastHour = 0

-- Every screen shows how many wait to be found.
local function count()
	local hidden = 0
	for _, entry in open do
		hidden += if entry.status == "hidden" then 1 else 0
	end
	Workspace:SetAttribute("HiddenPortals", hidden)
end

local function entryOf(player: Player): Entry?
	for _, entry in open do
		if entry.trip and entry.trip.player == player then
			return entry
		end
	end
	return nil
end

local function close(entry: Entry)
	local status = Portal.next(entry.status, "finished")
	if not status then
		return
	end
	entry.status = status
	open[entry.spot] = nil
	local player = (entry.trip :: Trip).player
	-- Home may have to load first. The main loop can't wait for that, and the player still needs a floor.
	task.spawn(function()
		if player.Parent then
			handlers.bringHome(player)
		end
		Field.closeWorld(entry.world.spots)
		Worlds.clear(entry.world)
		usedSlots[entry.world.slot] = nil
	end)
end

local function finish(entry: Entry, event: Hunt.Event)
	local trip = entry.trip :: Trip
	local status = Hunt.next(trip.status, event)
	if not status then
		return
	end
	trip.status = status
	Hunter.stop(trip.hunter, trip.player)
	handlers.ended(trip.player, status, trip.found, trip.most)
	if status == "complete" then
		task.delay(CHEER_SECONDS, close, entry)
	else
		close(entry)
	end
end

local function enter(player: Player, entry: Entry)
	local character = player.Character
	if not character or entryOf(player) then
		return
	end
	if (character:GetPivot().Position - entry.spot.Position).Magnitude > ENTER_DISTANCE then
		return
	end
	local status = Portal.next(entry.status, "entered")
	local most = if status then handlers.entered(player) else nil
	if not status or not most then
		return
	end
	entry.status = status
	entry.model:Destroy()
	entry.trip = {
		player = player,
		status = "searching",
		found = {},
		most = most,
		endsAt = os.clock() + entry.seconds,
		hunter = Hunter.new(entry.world.id, entry.world.start.Position),
	}
	count()
	Portals.place(player)
	-- The clock starts when they can see something.
	local trip = entry.trip :: Trip
	trip.endsAt = os.clock() + entry.seconds
	trip.hunter.wakesAt = os.clock() + Hunt.WAKE_SECONDS
end

-- What a screen shows about the hunt, or nil at home.
function Portals.view(player: Player): any
	local entry = entryOf(player)
	local trip = entry and entry.trip
	if not entry or not trip then
		return nil
	end
	return {
		id = entry.world.id,
		name = entry.world.name,
		found = #trip.found,
		most = trip.most,
		seconds = math.max(0, math.ceil(trip.endsAt - os.clock())),
		isOver = trip.status ~= "searching",
		boss = { speed = math.round(trip.hunter.speed), sleeps = Hunter.sleepsFor(trip.hunter) },
	}
end

function Portals.isAway(player: Player): boolean
	return entryOf(player) ~= nil
end

-- Returns false when the hunt is over already.
function Portals.found(player: Player, mushroom: Mushroom.Mushroom): boolean
	local entry = entryOf(player)
	local trip = entry and entry.trip
	if not entry or not trip or trip.status ~= "searching" then
		return false
	end
	table.insert(trip.found, mushroom)
	if #trip.found >= trip.most then
		finish(entry, "filled")
	end
	return true
end

function Portals.goHome(player: Player)
	local entry = entryOf(player)
	if entry then
		finish(entry, "left")
	end
end

-- Moves someone on a trip to its start, also after they respawn.
function Portals.place(player: Player)
	local entry = entryOf(player)
	if not entry then
		return
	end
	local start = entry.world.start
	-- The world is far away, so its ground has to load before anyone stands on it.
	pcall(function()
		player:RequestStreamAroundAsync(start.Position, 5)
	end)
	-- The player can leave or die while it loads.
	if entryOf(player) == entry then
		Travel.move(player, start + Vector3.new(0, 5, 0))
	end
end

function Portals.isFull(): boolean
	for slot = 1, Portal.MOST do
		if not usedSlots[slot] then
			return false
		end
	end
	return true
end

-- Builds a world and hides the door to it. Does nothing while there are enough.
function Portals.open(wanted: PortalModel.Disguise?, seconds: number?)
	local slot = 1
	while usedSlots[slot] do
		slot += 1
	end
	if slot > Portal.MOST then
		return
	end
	usedSlots[slot] = true
	local world = Worlds.build(slot)
	local free = {}
	for _, spot in spots do
		if not open[spot] then
			table.insert(free, spot)
		end
	end
	local spot = free[random:NextInteger(1, #free)]
	Field.openWorld(world.spots, Hunt.RARITIES)
	local well, wayBack = PortalModel.build("well", world.start * WAY_BACK)
	wayBack.ActionText = "Go home"
	wayBack.Triggered:Connect(Portals.goHome)
	well.Parent = world.folder

	local outdoors = PortalModel.OUTDOORS
	local model, prompt = PortalModel.build(wanted or outdoors[random:NextInteger(1, #outdoors)], spot.CFrame)
	local entry: Entry = {
		status = "hidden",
		spot = spot,
		model = model,
		world = world,
		seconds = seconds or Hunt.SECONDS,
		trip = nil,
	}
	open[spot] = entry
	prompt.Triggered:Connect(function(player)
		enter(player, entry)
	end)
	model.Parent = Workspace
	count()
	handlers.opened()
end

-- For someone who left the game. What they found stays behind.
function Portals.leave(player: Player)
	local entry = entryOf(player)
	if entry then
		Hunter.stop((entry.trip :: Trip).hunter, player)
		close(entry)
	end
end

function Portals.setUp(newHandlers: Handlers)
	handlers = newHandlers
	spots = Workspace:WaitForChild("Map"):WaitForChild("PortalSpots"):GetChildren() :: any
	lastHour = Portal.at(os.time())
	count()
end

-- Moves the boss of every world that someone is in.
function Portals.step(delta: number)
	for _, entry in table.clone(open) do
		local trip = entry.trip
		if not trip or trip.status ~= "searching" then
			continue
		end
		local player = trip.player
		local speed = Hunt.bossSpeed(trip.endsAt - os.clock(), entry.seconds, handlers.speed(player))
		if Hunter.step(trip.hunter, player, speed, delta) then
			local lost = #trip.found
			trip.found = {}
			handlers.caught(player, Vector3.new(trip.hunter.x, 0, trip.hunter.z), lost)
		end
	end
end

function Portals.tick()
	local now = os.clock()
	for _, entry in table.clone(open) do
		if entry.trip and now >= entry.trip.endsAt then
			finish(entry, "timeUp")
		end
	end
	local hour = Portal.at(os.time())
	if hour ~= lastHour then
		lastHour = hour
		-- Building takes a few seconds, and the main loop has other things to do.
		task.spawn(Portals.open)
	end
end

return Portals
