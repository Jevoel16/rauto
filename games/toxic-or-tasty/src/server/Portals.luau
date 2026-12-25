local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Holidays = require(ReplicatedStorage.Shared.Holidays)
local Portal = require(ReplicatedStorage.Shared.Portal)

local Field = require(script.Parent.Field)

local STONE = Color3.fromRGB(94, 98, 92)
local DARK = Color3.fromRGB(30, 32, 38)
local ENTER_DISTANCE = 14

type Entry = {
	status: Portal.Status,
	spot: BasePart,
	model: Model,
	trip: Trip?,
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

-- Dull stone with no light or sparkle, so nobody spots it from far away.
local function build(spot: BasePart): Model
	local model = Instance.new("Model")
	model.Name = "OldStones"
	local function stone(size: Vector3, place: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.Material = Enum.Material.Slate
		part.Color = color
		part.Size = size
		part.CFrame = spot.CFrame * place
		part.Parent = model
		return part
	end
	stone(Vector3.new(1, 5, 1), CFrame.new(-1.8, 2.3, 0) * CFrame.Angles(0, 0, 0.08), STONE)
	stone(Vector3.new(1, 5, 1), CFrame.new(1.8, 2.3, 0) * CFrame.Angles(0, 0, -0.06), STONE)
	stone(Vector3.new(4.8, 0.9, 1.1), CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, 0.04), STONE)
	model.PrimaryPart = stone(Vector3.new(2.7, 4.6, 0.3), CFrame.new(0, 2.4, 0), DARK)
	return model
end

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
	if player.Character and Portals.tripOf(player) == trip then
		player.Character:PivotTo(start + Vector3.new(0, 5, 0))
	end
end

function Portals.open()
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
	local entry: Entry = { status = "hidden", spot = spot, model = build(spot), trip = nil }
	open[spot] = entry
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Step through"
	prompt.ObjectText = "Old stones"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		enter(player, entry)
	end)
	prompt.Parent = entry.model.PrimaryPart
	entry.model.Parent = Workspace
	onOpened()
end

local function finish(entry: Entry)
	local trip = entry.trip :: Trip
	closeWorld(trip)
	send(entry, "finished")
	if trip.player.Parent then
		onReturned(trip.player)
	end
end

function Portals.leave(player: Player)
	for _, entry in table.clone(open) do
		if entry.trip and entry.trip.player == player then
			finish(entry)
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
		elseif not holiday then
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
