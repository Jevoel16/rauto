local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Signs = require(ReplicatedStorage.Shared.Signs)

local MOST = 30
-- Fewer while only a few zones are open, so those don't fill up.
local MOST_PER_ZONE = 4
-- What waits in a zone when its first visitor opens it.
local FIRST_IN_ZONE = 3
local GROW_EVERY = 10
-- Long enough to cross the whole forest on foot.
local WITHER_AFTER = 300
local PICK_DISTANCE = 16
local CHANGE_WARNINGS_AFTER = 900
local WORLD_MOST = 20
-- The secret mushroom: how long until the first one, the least and most time between them, and how long it stays.
local SECRET_FIRST = 480
local SECRET_EVERY = NumberRange.new(1_200, 2_100)
local SECRET_STAYS = 600
-- How close to their garden a new player finds the first one.
local NEAR_HOME = 75
local WORLD_GROW_EVERY = 4

type Growing = {
	mushroom: Mushroom.Mushroom,
	model: Model,
	prompt: ProximityPrompt,
	spot: BasePart,
	withersAt: number,
}

type Zone = { name: string, spots: { BasePart } }

local Field = {}

local random = Random.new()
local growing: { [BasePart]: Growing } = {}
local warnings: Signs.Looks
local day = 0
local zones: { Zone } = {}
local folder = Instance.new("Folder")
local growAt, changeAt, worldGrowAt = 0, 0, 0
local openWorlds: { { BasePart } } = {}

local onGrown: (rarity: number, zone: string, place: string) -> ()
local onGrabbed: (Player, any) -> boolean
local onChanged: () -> ()
local onSecret: (news: string) -> ()
local canReach: (zone: string) -> boolean
local secretAt = 0

local function roll(most: number): number
	return random:NextInteger(1, most)
end

local function send(entry: Growing, event: Mushroom.Event): boolean
	local status = Mushroom.next(entry.mushroom.status, event)
	if not status then
		return false
	end
	entry.mushroom.status = status
	entry.prompt.Enabled = status == "growing"
	if status == "held" or status == "gone" then
		growing[entry.spot] = nil
		entry.model:Destroy()
	end
	return true
end

local function isNear(player: Player, entry: Growing): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - entry.spot.Position).Magnitude <= PICK_DISTANCE
end

local function release(entry: Growing)
	if send(entry, "released") and entry.mushroom.day ~= day and entry.mushroom.rarity ~= Mushroom.SECRET then
		send(entry, "withered")
	end
end

-- What a pull can do with the mushroom it holds on to.
export type Grip = { mushroom: Mushroom.Mushroom, place: string, pick: () -> boolean, release: () -> () }

-- Set in the map: "tree", "high", "cave" or nothing for open ground.
local function placeOf(spot: BasePart): string
	return spot:GetAttribute("Place") or "ground"
end

local function grab(player: Player, entry: Growing)
	-- A cheater can trigger a prompt from anywhere.
	if entry.mushroom.status ~= "growing" or not isNear(player, entry) then
		return
	end
	local grip: Grip = {
		mushroom = entry.mushroom,
		place = placeOf(entry.spot),
		pick = function()
			if not isNear(player, entry) then
				release(entry)
				return false
			end
			return send(entry, "picked")
		end,
		release = function()
			release(entry)
		end,
	}
	if onGrabbed(player, grip) then
		send(entry, "grabbed")
	end
end

-- Where someone on this server can go. Nothing grows anywhere else.
local function openZones(): { Zone }
	local open = {}
	for _, zone in zones do
		if canReach(zone.name) then
			table.insert(open, zone)
		end
	end
	return open
end

local function freeSpot(zone: Zone): BasePart?
	local free = {}
	for _, spot in zone.spots do
		if not growing[spot] then
			table.insert(free, spot)
		end
	end
	return if #free > 0 then free[roll(#free)] else nil
end

local function growAtSpot(spot: BasePart, isInWorld: boolean?, secret: Mushroom.Mushroom?)
	local mushroom = secret or Mushroom.grow(warnings, roll, day)
	local model = MushroomModel.build(mushroom.kind, mushroom.looks, spot.Position)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick"
	-- A name from far away would give it away.
	prompt.ObjectText = if secret then "" else `{Kinds[mushroom.kind].name} ({Rarities[mushroom.rarity].name})`
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	local entry: Growing = {
		mushroom = mushroom,
		model = model,
		prompt = prompt,
		spot = spot,
		withersAt = os.clock() + (if secret then SECRET_STAYS else WITHER_AFTER),
	}
	prompt.Triggered:Connect(function(player)
		grab(player, entry)
	end)
	prompt.Parent = model.PrimaryPart

	if secret then
		-- Smaller than a common one, and players don't smell it.
		model:ScaleTo(0.7)
		model:SetAttribute("Secret", true)
		prompt.MaxActivationDistance = 7
	elseif mushroom.rarity >= 3 then
		local light = Instance.new("PointLight")
		light.Color = Colors.rarities[mushroom.rarity]
		light.Range = 8 + mushroom.rarity * 2
		light.Brightness = 2
		light.Parent = model.PrimaryPart
	end

	-- Sent to every player, so a good nose works past the streaming distance.
	-- Not from a portal world: that stays secret, also to someone looking out from high up.
	model.ModelStreamingMode = if isInWorld or secret
		then Enum.ModelStreamingMode.Atomic
		else Enum.ModelStreamingMode.Persistent
	growing[spot] = entry
	model.Parent = folder
end

local function grow()
	local open = openZones()
	local zone = open[roll(#open)]
	local spot = freeSpot(zone)
	if spot then
		growAtSpot(spot)
		onGrown(growing[spot].mushroom.rarity, zone.name, placeOf(spot))
	end
end

-- So nobody pays for a gate and finds an empty zone behind it. Not announced.
function Field.stock(name: string)
	for _, zone in zones do
		if zone.name ~= name then
			continue
		end
		local count = 0
		for _, spot in zone.spots do
			count += if growing[spot] then 1 else 0
		end
		for _ = count + 1, FIRST_IN_ZONE do
			local spot = freeSpot(zone)
			if spot then
				growAtSpot(spot)
			end
		end
	end
end

local function growInWorld(spots: { BasePart }, most: number)
	local free = {}
	for _, spot in spots do
		if not growing[spot] then
			table.insert(free, spot)
		end
	end
	random:Shuffle(free)
	for index = 1, math.min(most, #free - (#spots - WORLD_MOST)) do
		growAtSpot(free[index], true)
	end
end

-- Fills a portal world with mushrooms. These are never announced.
function Field.openWorld(spots: { BasePart })
	table.insert(openWorlds, spots)
	growInWorld(spots, WORLD_MOST)
end

function Field.closeWorld(spots: { BasePart })
	local index = table.find(openWorlds, spots)
	if index then
		table.remove(openWorlds, index)
	end
	for _, spot in spots do
		if growing[spot] then
			send(growing[spot], "released")
			send(growing[spot], "withered")
		end
	end
end

local function changeWarnings()
	warnings = Signs.newWarnings(roll)
	day += 1
	changeAt = os.clock() + CHANGE_WARNINGS_AFTER
	for _, entry in table.clone(growing) do
		if entry.mushroom.rarity ~= Mushroom.SECRET then
			send(entry, "withered")
		end
	end
end

-- Grows in any zone that someone here can enter. Only one at a time.
function Field.growSecret()
	local free = {}
	for _, entry in growing do
		if entry.mushroom.rarity == Mushroom.SECRET then
			return
		end
	end
	for _, zone in openZones() do
		for _, spot in zone.spots do
			if not growing[spot] then
				table.insert(free, spot)
			end
		end
	end
	if #free > 0 then
		growAtSpot(free[roll(#free)], false, Mushroom.growSecret(warnings, roll, day))
		onSecret("grew")
	end
end

function Field.setUp(
	grown: typeof(onGrown),
	grabbed: typeof(onGrabbed),
	changed: typeof(onChanged),
	secret: typeof(onSecret),
	reach: typeof(canReach)
)
	onGrown, onGrabbed, onChanged, onSecret, canReach = grown, grabbed, changed, secret, reach
	secretAt = os.clock() + SECRET_FIRST
	local map = Workspace:WaitForChild("Map")
	for _, zone in map:WaitForChild("Zones"):GetChildren() do
		local spots = zone:WaitForChild("Spots"):GetChildren()
		assert(#spots > 0, `The map has no mushroom spots in {zone.Name}.`)
		-- "FoggyMarsh" becomes "Foggy Marsh".
		local name = string.gsub(zone.Name, "(%l)(%u)", "%1 %2")
		table.insert(zones, { name = name, spots = spots :: any })
	end
	assert(#zones > 0, "The map has no zones. The layout is in brief.md.")
	folder.Name = "Mushrooms"
	folder.Parent = Workspace
	changeWarnings()
	for _ = 1, MOST // 2 do
		grow()
	end
	growAt = os.clock() + GROW_EVERY
end

function Field.today(): number
	return day
end

-- The very first one a player picks is never poisonous. Its signs change too, so they stay true.
function Field.makeSafe(mushroom: Mushroom.Mushroom)
	if mushroom.poisonous then
		mushroom.poisonous = false
		mushroom.looks = Signs.lookFor(false, warnings, roll)
		mushroom.warnings = Signs.found(mushroom.looks, warnings)
		mushroom.day = day
	end
end

-- Makes sure a new player has something to find close by.
function Field.growNear(position: Vector3)
	local nearest, best = nil, math.huge
	for _, zone in zones do
		for _, spot in zone.spots do
			local distance = (spot.Position - position).Magnitude
			if growing[spot] and distance < NEAR_HOME and placeOf(spot) == "ground" then
				return
			elseif not growing[spot] and distance < best and placeOf(spot) == "ground" then
				nearest, best = spot, distance
			end
		end
	end
	if nearest then
		growAtSpot(nearest)
	end
end

function Field.secondsToChange(): number
	return math.max(0, math.ceil(changeAt - os.clock()))
end

function Field.tick()
	local now = os.clock()
	if now >= changeAt then
		changeWarnings()
		onChanged()
	end
	for _, entry in table.clone(growing) do
		if now >= entry.withersAt and send(entry, "withered") and entry.mushroom.rarity == Mushroom.SECRET then
			onSecret("gone")
		end
	end
	if now >= secretAt then
		secretAt = now + random:NextNumber(SECRET_EVERY.Min, SECRET_EVERY.Max)
		Field.growSecret()
	end
	if now >= worldGrowAt then
		worldGrowAt = now + WORLD_GROW_EVERY
		for _, spots in openWorlds do
			growInWorld(spots, 1)
		end
	end
	local count = 0
	for _, zone in zones do
		for _, spot in zone.spots do
			if growing[spot] then
				count += 1
			end
		end
	end
	if now >= growAt then
		growAt = now + GROW_EVERY
		if count < math.min(MOST, #openZones() * MOST_PER_ZONE) then
			grow()
		end
	end
end

return Field
