local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Holidays = require(ReplicatedStorage.Shared.Holidays)
local Portal = require(ReplicatedStorage.Shared.Portal)

local Field = require(script.Parent.Field)
local PortalModel = require(script.Parent.PortalModel)
local Travel = require(script.Parent.Travel)

local ENTER_DISTANCE = 14
-- Left of the start and a little ahead, clear of the trees in every world.
local WAY_BACK = CFrame.new(-12, 0, -3)

type Entry = {
	status: Portal.Status,
	spot: BasePart,
	model: Model,
	trip: Trip?,
	-- Opened by hand in Studio, so it stays on ordinary days.
	isTest: boolean,
}
type Trip = { player: Player, world: Model, slot: number, spots: { BasePart }, endsAt: number }

local Portals = {}

local random = Random.new()
local open: { [BasePart]: Entry } = {}
local spots: { BasePart } = {}
local usedSlots: { [number]: boolean } = {}
local worlds: Folder
local opensAt = 0
local onOpened: () -> ()
local onEntered: (Player) -> boolean
local onReturned: (Player) -> ()

local function hiddenCount(): number
	local count = 0
	for _, entry in open do
		if entry.status == "hidden" then
			count += 1
		end
	end
	return count
end

local function send(entry: Entry, event: Portal.Event): boolean
	local status = Portal.next(entry.status, event)
	if not status then
		return false
	end
	entry.status = status
	if status ~= "hidden" then
		entry.model:Destroy()
	end
	if status == "closed" then
		open[entry.spot] = nil
	end
	return true
end

-- Every trip gets its own copy of a world, so nobody ever meets anyone there.
local function openWorld(player: Player): Trip
	local slot = 1
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	local choices = worlds:GetChildren()
	local world = choices[random:NextInteger(1, #choices)]:Clone() :: Model
	world:PivotTo(CFrame.new(2_000 + slot * 500, 0, 3_000))
	world.Parent = Workspace
	local worldSpots = (world:FindFirstChild("Spots") :: Instance):GetChildren() :: any
	Field.openWorld(worldSpots)
	return {
		player = player,
		world = world,
		slot = slot,
		spots = worldSpots,
		endsAt = os.clock() + Portal.TRIP_SECONDS,
	}
end

local function closeWorld(trip: Trip)
	Field.closeWorld(trip.spots)
	trip.world:Destroy()
	usedSlots[trip.slot] = nil
end

local function finish(entry: Entry, isDead: boolean?)
	local trip = entry.trip :: Trip
	send(entry, "finished")
	-- Home may have to load first. The main loop can't wait for that, and the player still needs a floor.
	task.spawn(function()
		if trip.player.Parent and not isDead then
			onReturned(trip.player)
		end
		closeWorld(trip)
	end)
end

-- An old well by the start, for players who are done before the time is up.
local function addWayBack(entry: Entry, trip: Trip)
	local well, prompt = PortalModel.build("well", trip.world:GetPivot() * WAY_BACK)
	prompt.ActionText = "Go back home"
	prompt.Triggered:Connect(function(player)
		if player == trip.player and entry.status == "occupied" then
			finish(entry)
		end
	end)
	well.Parent = trip.world
end

local function enter(player: Player, entry: Entry)
	local character = player.Character
	if not character or Portals.tripOf(player) then
		return
	end
	if (character:GetPivot().Position - entry.spot.Position).Magnitude > ENTER_DISTANCE then
		return
	end
	if entry.status ~= "hidden" or not onEntered(player) then
		return
	end
	send(entry, "entered")
	local trip = openWorld(player)
	entry.trip = trip
	addWayBack(entry, trip)
	Portals.place(player)
end

function Portals.tripOf(player: Player): Trip?
	for _, entry in open do
		if entry.trip and entry.trip.player == player then
			return entry.trip
		end
	end
	return nil
end

function Portals.secondsLeft(player: Player): number?
	local trip = Portals.tripOf(player)
	return if trip then math.max(0, math.ceil(trip.endsAt - os.clock())) else nil
end

-- Moves someone on a trip to its start, also after they respawn.
function Portals.place(player: Player)
	local trip = Portals.tripOf(player)
	if not trip then
		return
	end
	local start = trip.world:GetPivot()
	-- The world is far away, so its ground has to load before anyone stands on it.
	pcall(function()
		player:RequestStreamAroundAsync(start.Position, 5)
	end)
	-- The player can leave or die while it loads.
	if Portals.tripOf(player) == trip then
		Travel.move(player, start + Vector3.new(0, 5, 0))
	end
end

function Portals.open(wanted: PortalModel.Disguise?, isTest: boolean?)
	if hiddenCount() >= Portal.MOST_HIDDEN then
		return
	end
	local free = {}
	for _, spot in spots do
		if not open[spot] then
			table.insert(free, spot)
		end
	end
	if #free == 0 then
		return
	end
	local spot = free[random:NextInteger(1, #free)]
	local outdoors = PortalModel.OUTDOORS
	local disguise = if spot:GetAttribute("Place") == "cave"
		then "crack"
		else wanted or outdoors[random:NextInteger(1, #outdoors)]
	local model, prompt = PortalModel.build(disguise, spot.CFrame)
	local entry: Entry = { status = "hidden", spot = spot, model = model, trip = nil, isTest = isTest == true }
	open[spot] = entry
	prompt.Triggered:Connect(function(player)
		enter(player, entry)
	end)
	entry.model.Parent = Workspace
	onOpened()
end

-- A dead player respawns at home on their own, so they aren't moved or told about it.
function Portals.leave(player: Player, isDead: boolean?)
	for _, entry in table.clone(open) do
		if entry.trip and entry.trip.player == player then
			finish(entry, isDead)
		end
	end
end

function Portals.setUp(opened: typeof(onOpened), entered: typeof(onEntered), returned: typeof(onReturned))
	onOpened, onEntered, onReturned = opened, entered, returned
	local map = Workspace:WaitForChild("Map")
	spots = map:WaitForChild("PortalSpots"):GetChildren() :: any
	worlds = map:WaitForChild("Worlds")
	-- Kept away from players until someone needs a copy.
	worlds.Parent = ServerStorage
	opensAt = os.clock() + Portal.FIRST_AFTER
end

function Portals.tick()
	local now = os.clock()
	local date = os.date("!*t") :: any
	local holiday = Holidays.on(date.month, date.day)
	for _, entry in table.clone(open) do
		if entry.trip and now >= entry.trip.endsAt then
			finish(entry)
		elseif not holiday and not entry.isTest then
			send(entry, "faded")
		end
	end
	if now >= opensAt then
		opensAt = now + Portal.EVERY
		if holiday then
			Portals.open()
		end
	end
end

return Portals
