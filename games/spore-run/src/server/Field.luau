local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Colors = require(ReplicatedStorage.Shared.Colors)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)
local News = require(ReplicatedStorage.Shared.News)
local Path = require(ReplicatedStorage.Shared.Path)
local Rain = require(ReplicatedStorage.Shared.Rain)
local Rarities = require(ReplicatedStorage.Shared.Rarities)
local Signs = require(ReplicatedStorage.Shared.Signs)

local PER_SECTION = 6
local WITHER_AFTER = 240
local PICK_DISTANCE = 16
local CHANGE_WARNINGS_AFTER = 900
-- The secret mushroom: how long until the first one, the least and most time between them, and how long it stays.
local SECRET_FIRST = 480
local SECRET_EVERY = NumberRange.new(1_200, 2_100)
local SECRET_STAYS = 600
-- It never hides in the first three sections.
local SECRET_FROM = 4
-- At most one line about rare mushrooms in this many seconds.
local NEWS_EVERY = 30
-- After other news, so that stays readable.
local NEWS_WAITS = 12

type Growing = {
	mushroom: Mushroom.Mushroom,
	model: Model,
	prompt: ProximityPrompt,
	spot: BasePart,
	-- 0 in a secret world.
	section: number,
	withersAt: number,
}

local Field = {}

local random = Random.new()
local growing: { [BasePart]: Growing } = {}
local warnings: Signs.Looks
local day = 0
local spots: { { BasePart } } = {}
local folder = Instance.new("Folder")
local changeAt, secretAt = 0, 0
local wasRaining = false
-- Rare ones that nobody heard about yet.
local unheard: { { mushroom: Mushroom.Mushroom, section: number } } = {}
local newsAt = 0

-- Returns whether the player may take it.
local onPick: (Player, Mushroom.Mushroom, section: number) -> boolean
local onChanged: () -> ()
local onSecret: (news: string) -> ()
local onRain: () -> ()
local onRare: (line: string, rarity: number) -> ()

local function roll(most: number): number
	return random:NextInteger(1, most)
end

local function remove(entry: Growing)
	growing[entry.spot] = nil
	entry.model:Destroy()
end

local function send(entry: Growing, event: Mushroom.Event): boolean
	local status = Mushroom.next(entry.mushroom.status, event)
	if not status then
		return false
	end
	entry.mushroom.status = status
	remove(entry)
	return true
end

local function isNear(player: Player, entry: Growing): boolean
	local character = player.Character
	return character ~= nil and (character:GetPivot().Position - entry.spot.Position).Magnitude <= PICK_DISTANCE
end

local function grow(spot: BasePart, section: number, mushroom: Mushroom.Mushroom, seconds: number)
	local isSecret = mushroom.rarity == Mushroom.SECRET
	local model = MushroomModel.build(mushroom.kind, mushroom.looks, spot.Position)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick"
	-- A name from far away would give it away.
	prompt.ObjectText = if isSecret then "" else `{Kinds[mushroom.kind].name} ({Rarities[mushroom.rarity].name})`
	prompt.HoldDuration = 0.4
	prompt.RequiresLineOfSight = false
	local entry: Growing = {
		mushroom = mushroom,
		model = model,
		prompt = prompt,
		spot = spot,
		section = section,
		withersAt = os.clock() + seconds,
	}
	prompt.Triggered:Connect(function(player)
		-- A cheater can trigger a prompt from anywhere.
		if mushroom.status ~= "growing" or growing[spot] ~= entry or not isNear(player, entry) then
			return
		end
		if onPick(player, mushroom, section) then
			send(entry, "picked")
		end
	end)
	prompt.Parent = model.PrimaryPart
	if isSecret then
		model:ScaleTo(0.7)
		model:SetAttribute("Secret", true)
	elseif section == 0 then
		-- Nothing shines in a secret world, or everyone would see them from afar.
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Material == Enum.Material.Neon then
				part.Material = Enum.Material.SmoothPlastic
			end
		end
	elseif mushroom.rarity >= 3 then
		local light = Instance.new("PointLight")
		light.Color = Colors.rarities[mushroom.rarity]
		light.Range = 8 + mushroom.rarity * 2
		light.Brightness = 2
		light.Parent = model.PrimaryPart
	end
	-- After the size is final, because scaling a model also scales how far its prompt reaches.
	prompt.MaxActivationDistance = if isSecret then 8 else 10
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	growing[spot] = entry
	model.Parent = folder
end

local function freeSpots(list: { BasePart }): { BasePart }
	local free = {}
	for _, spot in list do
		if not growing[spot] then
			table.insert(free, spot)
		end
	end
	return free
end

local function growIn(section: number, luck: number)
	local free = freeSpots(spots[section])
	if #free > 0 then
		local mushroom = Mushroom.grow(section + luck, warnings, roll, day)
		grow(free[roll(#free)], section, mushroom, WITHER_AFTER)
		if News.isWorthIt(mushroom.rarity) then
			table.insert(unheard, { mushroom = mushroom, section = section })
		end
	end
end

local function fill(section: number, most: number)
	for _ = #spots[section] - #freeSpots(spots[section]) + 1, most do
		growIn(section, 0)
	end
end

-- The secret mushroom slips away from whoever lost it, to a new place somewhere past Haze Hollow.
function Field.hideAgain(mushroom: Mushroom.Mushroom)
	local status = Mushroom.next(mushroom.status, "escaped")
	if not status then
		return
	end
	local places = {}
	for section = SECRET_FROM, #spots do
		for _, spot in spots[section] do
			local entry = growing[spot]
			if not entry or entry.mushroom.rarity ~= Mushroom.SECRET then
				table.insert(places, { spot = spot, section = section })
			end
		end
	end
	local place = places[roll(#places)]
	-- An ordinary one makes room, so it can hide even while Spore Rain fills every spot.
	if growing[place.spot] then
		send(growing[place.spot], "withered")
	end
	mushroom.status = status
	grow(place.spot, place.section, mushroom, SECRET_STAYS)
	onSecret("moved")
end

-- Hides one mushroom of each rarity in a secret world, each at its own spot. They stay until it closes.
function Field.openWorld(list: { BasePart }, rarities: { number })
	for index, rarity in rarities do
		grow(list[index], 0, Mushroom.growGood(rarity, warnings, roll, day), math.huge)
	end
end

function Field.closeWorld(list: { BasePart })
	for _, spot in list do
		if growing[spot] then
			send(growing[spot], "withered")
		end
	end
end

local function changeWarnings()
	warnings = Signs.newWarnings(roll)
	day += 1
	changeAt = os.clock() + CHANGE_WARNINGS_AFTER
	newsAt = math.max(newsAt, os.clock() + NEWS_WAITS)
	for _, entry in table.clone(growing) do
		if entry.section > 0 and entry.mushroom.rarity ~= Mushroom.SECRET then
			send(entry, "withered")
		end
	end
	for section in spots do
		fill(section, PER_SECTION)
	end
end

-- Only one at a time.
function Field.growSecret()
	for _, entry in growing do
		if entry.section > 0 and entry.mushroom.rarity == Mushroom.SECRET then
			return
		end
	end
	local section = random:NextInteger(SECRET_FROM, #spots)
	local free = freeSpots(spots[section])
	if #free > 0 then
		grow(free[roll(#free)], section, Mushroom.growGood(Mushroom.SECRET, warnings, roll, day), SECRET_STAYS)
		onSecret("grew")
	end
end

function Field.setUp(
	picked: typeof(onPick),
	changed: typeof(onChanged),
	secret: typeof(onSecret),
	rained: typeof(onRain),
	rare: typeof(onRare)
)
	onPick, onChanged, onSecret, onRain, onRare = picked, changed, secret, rained, rare
	secretAt = os.clock() + SECRET_FIRST
	local sections = Workspace:WaitForChild("Map"):WaitForChild("Sections")
	for index, section in Path.SECTIONS do
		spots[index] = sections:WaitForChild(section.id):WaitForChild("Spots"):GetChildren() :: any
		assert(#spots[index] >= PER_SECTION, `The map has too few mushroom spots in {section.id}.`)
	end
	folder.Name = "Mushrooms"
	folder.Parent = Workspace
	changeWarnings()
end

function Field.today(): number
	return day
end

-- The very first one a player picks is never toxic. Its signs change too, so they stay true.
function Field.makeSafe(mushroom: Mushroom.Mushroom)
	if mushroom.poisonous then
		mushroom.poisonous = false
		mushroom.looks = Signs.lookFor(false, warnings, roll)
		mushroom.warnings = Signs.found(mushroom.looks, warnings)
		mushroom.day = day
	end
end

function Field.secondsToChange(): number
	return math.max(0, math.ceil(changeAt - os.clock()))
end

local function tellNews(now: number)
	if #unheard == 0 or now < newsAt then
		return
	end
	local grown = {}
	for _, one in unheard do
		-- Someone may already have it.
		if one.mushroom.status == "growing" then
			table.insert(grown, { rarity = one.mushroom.rarity, section = one.section })
		end
	end
	unheard = {}
	if #grown > 0 then
		newsAt = now + NEWS_EVERY
		onRare(News.line(grown))
	end
end

function Field.tick()
	local now = os.clock()
	tellNews(now)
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
	local isRaining = Rain.at(os.time())
	if isRaining and not wasRaining then
		onRain()
		newsAt = math.max(newsAt, now + NEWS_WAITS)
	end
	wasRaining = isRaining
	for section, list in spots do
		if isRaining then
			-- Fills every spot, two seconds or so apart.
			if roll(2) == 1 then
				growIn(section, Rain.LUCK)
			end
		elseif #list - #freeSpots(list) < PER_SECTION then
			growIn(section, 0)
		end
	end
end

return Field
