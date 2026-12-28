local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Keeper = require(ReplicatedStorage.Shared.Keeper)
local Path = require(ReplicatedStorage.Shared.Path)

type Entry = {
	section: number,
	status: Keeper.Status,
	x: number,
	z: number,
	homeZ: number,
	wakesAt: number,
	-- Who picked something here and isn't home yet.
	thieves: { [Player]: boolean },
	-- Every screen draws the keeper from the attributes of this.
	marker: Configuration,
}

local Keepers = {}

local entries: { Entry } = {}
local onCaught: (Player, from: Vector3) -> ()

local function show(entry: Entry)
	entry.marker:SetAttribute("At", Vector3.new(entry.x, 0, entry.z))
	entry.marker:SetAttribute("Status", entry.status)
end

local function send(entry: Entry, event: Keeper.Event)
	entry.status = Keeper.next(entry.status, event) or entry.status
end

function Keepers.setUp(caught: typeof(onCaught))
	onCaught = caught
	local folder = Instance.new("Folder")
	folder.Name = "Keepers"
	for index, section in Path.SECTIONS do
		local marker = Instance.new("Configuration")
		marker.Name = section.id
		marker:SetAttribute("Kind", section.keeper.kind)
		marker:SetAttribute("Scale", section.keeper.scale)
		marker.Parent = folder
		-- It sleeps at the far end, so everyone can get a head start.
		local z = Path.startOf(index) - Path.LENGTH + 14
		entries[index] = {
			section = index,
			status = "sleeping",
			x = 0,
			z = z,
			homeZ = z,
			wakesAt = 0,
			thieves = {},
			marker = marker,
		}
		show(entries[index])
	end
	folder.Parent = Workspace
end

function Keepers.rob(player: Player, section: number)
	local entry = entries[section]
	if not entry then
		return
	end
	if not entry.thieves[player] then
		entry.thieves[player] = true
		player:SetAttribute("ChasedIn", section)
	end
	if entry.status == "sleeping" then
		entry.wakesAt = os.clock() + Keeper.WAKE_SECONDS
	end
	send(entry, "robbed")
	show(entry)
end

local function letGo(entry: Entry, player: Player)
	entry.thieves[player] = nil
	if player:GetAttribute("ChasedIn") == entry.section then
		player:SetAttribute("ChasedIn", nil)
	end
end

function Keepers.forget(player: Player)
	for _, entry in entries do
		if entry.thieves[player] then
			letGo(entry, player)
		end
	end
end

-- The closest thief who is still on the path.
local function target(entry: Entry): (Player?, Vector3?)
	local best, nearest, place = math.huge, nil, nil
	for player in table.clone(entry.thieves) do
		local character = player.Character
		local at = if character then character:GetPivot().Position else nil
		if not at or not Path.sectionAt(at.X, at.Z) then
			letGo(entry, player)
			continue
		end
		local distance = math.sqrt((at.X - entry.x) ^ 2 + (at.Z - entry.z) ^ 2)
		if distance < best then
			best, nearest, place = distance, player, at
		end
	end
	return nearest, place
end

local function step(entry: Entry, delta: number)
	if entry.status == "sleeping" then
		return
	end
	local player, place = target(entry)
	if entry.status ~= "returning" and not player then
		send(entry, "lost")
	elseif entry.status == "waking" and os.clock() >= entry.wakesAt then
		send(entry, "woke")
	end
	local here = Path.sectionAt(entry.x, entry.z) or entry.section
	local isRunning = entry.status == "chasing" or entry.status == "sprinting"
	if isRunning and player and place then
		local character = player.Character :: Model
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local gap = math.sqrt((place.X - entry.x) ^ 2 + (place.Z - entry.z) ^ 2)
		local own = Path.keeperSpeed(entry.section, here, character:GetAttribute("Debuff") :: number? or 1)
		local studs = Keeper.studs(entry.status, own, if humanoid then humanoid.WalkSpeed else 0, gap, delta)
		entry.x, entry.z = Keeper.step(entry.x, entry.z, place.X, place.Z, studs)
		-- After the step. Before it, the thief has just moved on and a sprint would never count as over.
		local left = math.sqrt((place.X - entry.x) ^ 2 + (place.Z - entry.z) ^ 2)
		local change = Keeper.hurry(entry.status, left)
		if change then
			send(entry, change)
		end
		if left <= Keeper.REACH then
			-- Everything they carried is gone, so no other keeper wants them either.
			Keepers.forget(player)
			onCaught(player, Vector3.new(entry.x, 0, entry.z))
		end
	elseif entry.status == "returning" then
		local studs = Path.keeperSpeed(entry.section, here, 1) * delta
		local isHome
		entry.x, entry.z, isHome = Keeper.step(entry.x, entry.z, 0, entry.homeZ, studs * Keeper.RETURN_PACE)
		if isHome then
			send(entry, "arrived")
		end
	end
	show(entry)
end

function Keepers.step(delta: number)
	for _, entry in entries do
		step(entry, delta)
	end
end

return Keepers
