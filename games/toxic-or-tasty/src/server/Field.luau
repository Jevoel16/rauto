local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Signs = require(ReplicatedStorage.Shared.Signs)

local MOST = 30
local GROW_EVERY = 10
-- Long enough to cross the whole forest on foot.
local WITHER_AFTER = 300
local PICK_DISTANCE = 16
local CHANGE_WARNINGS_AFTER = 900
local WORLD_MOST = 20
local WORLD_GROW_EVERY = 4

type Growing = { mushroom: Mushroom.Mushroom, model: Model, spot: BasePart, withersAt: number }

local Field = {}

local random = Random.new()
local growing: { [BasePart]: Growing } = {}
local warnings: Signs.Looks
local zones: { { name: string, spots: { BasePart } } } = {}
local folder = Instance.new("Folder")
local growAt, changeAt, worldGrowAt = 0, 0, 0
local openWorlds: { { BasePart } } = {}

local onGrown: (rarity: number, zone: string, place: string) -> ()
local onPicked: (Player, Mushroom.Mushroom) -> boolean
local onChanged: () -> ()

local function roll(most: number): number
	return random:NextInteger(1, most)
end

local function send(entry: Growing, event: Mushroom.Event): boolean
	local status = Mushroom.next(entry.mushroom.status, event)
	if not status then
		return false
	end
	entry.mushroom.status = status
	growing[entry.spot] = nil
	entry.model:Destroy()
	return true
end

local function pick(player: Player, entry: Growing)
	local character = player.Character
	if not character or entry.mushroom.status ~= "growing" then
		return
	end
	-- A cheater can trigger a prompt from anywhere.
	if (character:GetPivot().Position - entry.spot.Position).Magnitude > PICK_DISTANCE then
		return
	end
	if onPicked(player, entry.mushroom) then
		send(entry, "picked")
	end
end

local function freeSpot(): (BasePart?, string)
	local zone = zones[roll(#zones)]
	local free = {}
	for _, spot in zone.spots do
		if not growing[spot] then
			table.insert(free, spot)
		end
	end
	return if #free > 0 then free[roll(#free)] else nil, zone.name
end

local function growAtSpot(spot: BasePart)
	local mushroom = Mushroom.grow(warnings, roll)
	local model = MushroomModel.build(mushroom.kind, mushroom.looks, spot.Position)
	local entry: Growing = {
		mushroom = mushroom,
		model = model,
		spot = spot,
		withersAt = os.clock() + WITHER_AFTER,
	}

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick"
	prompt.ObjectText = `{Kinds[mushroom.kind].name} ({Rarities[mushroom.rarity].name})`
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function(player)
		pick(player, entry)
	end)
	prompt.Parent = model.PrimaryPart

	if mushroom.rarity >= 3 then
		local light = Instance.new("PointLight")
		light.Color = Colors.rarities[mushroom.rarity]
		light.Range = 8 + mushroom.rarity * 2
		light.Brightness = 2
		light.Parent = model.PrimaryPart
	end

	-- Always sent to every player, so a good nose works past the streaming distance.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	growing[spot] = entry
	model.Parent = folder
end

local function grow()
	local spot, zone = freeSpot()
	if spot then
		growAtSpot(spot)
		-- Set in the map: "tree", "cave" or nothing for open ground.
		onGrown(growing[spot].mushroom.rarity, zone, spot:GetAttribute("Place") or "ground")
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
		growAtSpot(free[index])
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
			send(growing[spot], "withered")
		end
	end
end

local function changeWarnings()
	warnings = Signs.newWarnings(roll)
	changeAt = os.clock() + CHANGE_WARNINGS_AFTER
	for _, entry in table.clone(growing) do
		send(entry, "withered")
	end
end

function Field.setUp(grown: typeof(onGrown), picked: typeof(onPicked), changed: typeof(onChanged))
	onGrown, onPicked, onChanged = grown, picked, changed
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
		if now >= entry.withersAt then
			send(entry, "withered")
		end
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
		if count < MOST then
			grow()
		end
	end
end

return Field
