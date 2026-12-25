local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Signs = require(ReplicatedStorage.Shared.Signs)

local MOST = 12
local GROW_EVERY = 15
local WITHER_AFTER = 150
local PICK_DISTANCE = 16
local CHANGE_WARNINGS_AFTER = 900

type Growing = { mushroom: Mushroom.Mushroom, model: Model, spot: BasePart, withersAt: number }

local Field = {}

local random = Random.new()
local growing: { [BasePart]: Growing } = {}
local warnings: Signs.Looks
local zones: { { name: string, spots: { BasePart } } } = {}
local folder = Instance.new("Folder")
local growAt, changeAt = 0, 0

local onGrown: (rarity: number, zone: string) -> ()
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

local function grow()
	local spot, zone = freeSpot()
	if not spot then
		return
	end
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

	growing[spot] = entry
	model.Parent = folder
	onGrown(mushroom.rarity, zone)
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
	local count = 0
	for _, entry in table.clone(growing) do
		if now >= entry.withersAt then
			send(entry, "withered")
		else
			count += 1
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
