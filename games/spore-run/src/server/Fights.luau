local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Capling = require(ReplicatedStorage.Shared.Capling)
local Fight = require(ReplicatedStorage.Shared.Fight)
local Kinds = require(ReplicatedStorage.Shared.Kinds)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)

local WALK_SPEED = 9
-- It stops this close to the player.
local CLOSE = 4
-- How far it goes from its place.
local ROAM = 16
local WINDS_UP_WITHIN = 11

type Entry = {
	fight: Fight.Fight,
	model: Model,
	home: Vector3,
	at: Vector3,
	startedAt: number,
	bonksAgainAt: number,
	-- When it leans back next, and when it stomps after that.
	windsUpAt: number,
	stompsAt: number?,
	onEnd: (isWon: boolean) -> (),
}

-- One mushroom against the player who wants it out of the garden. The server keeps the numbers and the places,
-- and every screen draws the movement from the attributes.
local Fights = {}

local entries: { [Player]: Entry } = {}
local folder = Instance.new("Folder")
folder.Name = "Foes"
folder.Parent = Workspace

local function show(player: Player, entry: Entry)
	local fight = entry.fight
	entry.model:SetAttribute("Health", fight.foe)
	entry.model:SetAttribute("At", entry.at)
	-- The owner's screen shows these.
	player:SetAttribute("FightHealth", fight.player)
	player:SetAttribute("FightMost", fight.playerMost)
end

local function finish(player: Player, entry: Entry)
	entries[player] = nil
	-- The fight is over. The model only stays for its last move.
	entry.model:SetAttribute("Ending", if entry.fight.status == "won" then "beaten" else "proud")
	task.delay(Fight.END_SECONDS, entry.model.Destroy, entry.model)
	player:SetAttribute("FightHealth", nil)
	player:SetAttribute("FightMost", nil)
	entry.onEnd(entry.fight.status == "won")
end

function Fights.start(
	player: Player,
	mushroom: Mushroom.Mushroom,
	home: Vector3,
	stats: Fight.Stats,
	onEnd: (isWon: boolean) -> ()
)
	local mood: Capling.Mood = if mushroom.poisonous then "grumpy" else "angry"
	local model = Capling.build(mushroom.kind, mushroom.looks, mood, CFrame.new(home))
	model.Name = "Foe"
	-- Screens bend every part of it, so it has to arrive in one piece.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:ScaleTo(model:GetScale() * 1.3)
	local fight = Fight.new(mushroom.rarity, stats)
	local now = os.clock()
	local entry: Entry = {
		fight = fight,
		model = model,
		home = home,
		at = home,
		startedAt = now,
		bonksAgainAt = 0,
		windsUpAt = now + Fight.FOES[mushroom.rarity].rest,
		stompsAt = nil,
		onEnd = onEnd,
	}
	entries[player] = entry
	model:SetAttribute("Rival", player.UserId)
	model:SetAttribute("Title", Kinds[mushroom.kind].name)
	model:SetAttribute("Most", fight.foeMost)
	model:SetAttribute("StompsAt", 0)
	show(player, entry)
	CollectionService:AddTag(model, "Foe")
	model.Parent = folder
end

function Fights.isOn(player: Player): boolean
	return entries[player] ~= nil
end

local function gap(player: Player, entry: Entry): number
	local character = player.Character
	return if character then (character:GetPivot().Position - entry.at).Magnitude else math.huge
end

-- Returns whether it was a hit.
function Fights.bonk(player: Player): boolean
	local entry = entries[player]
	local now = os.clock()
	if not entry or now < entry.bonksAgainAt then
		return false
	end
	entry.bonksAgainAt = now + Fight.BONK_GAP
	if gap(player, entry) > Fight.REACH + 2 then
		return false
	end
	entry.fight = Fight.bonk(entry.fight)
	show(player, entry)
	if entry.fight.status ~= "fighting" then
		finish(player, entry)
	end
	return true
end

function Fights.flee(player: Player)
	local entry = entries[player]
	if entry then
		entry.fight = Fight.flee(entry.fight)
		finish(player, entry)
	end
end

local function walk(player: Player, entry: Entry, delta: number)
	local character = player.Character
	if not character then
		return
	end
	local goal = character:GetPivot().Position
	local way = Vector3.new(goal.X - entry.at.X, 0, goal.Z - entry.at.Z)
	if way.Magnitude <= CLOSE then
		return
	end
	local new = entry.at + way.Unit * math.min(WALK_SPEED * delta, way.Magnitude - CLOSE)
	local fromHome = new - entry.home
	entry.at = if fromHome.Magnitude > ROAM then entry.home + fromHome.Unit * ROAM else new
end

local function step(player: Player, entry: Entry, delta: number)
	local now = os.clock()
	local character = player.Character
	local away = if character then (character:GetPivot().Position - entry.home).Magnitude else math.huge
	if away > Fight.FLEE or now - entry.startedAt > Fight.LIMIT then
		Fights.flee(player)
		return
	end
	if entry.stompsAt then
		if now >= entry.stompsAt then
			entry.stompsAt = nil
			entry.windsUpAt = now + Fight.FOES[entry.fight.rarity].rest
			if gap(player, entry) <= Fight.RING + 1.5 then
				entry.fight = Fight.stomp(entry.fight)
			end
		end
	else
		walk(player, entry, delta)
		if now >= entry.windsUpAt and gap(player, entry) <= WINDS_UP_WITHIN then
			entry.stompsAt = now + Fight.WIND_UP
			entry.model:SetAttribute("StompsAt", Workspace:GetServerTimeNow() + Fight.WIND_UP)
		end
	end
	show(player, entry)
	if entry.fight.status ~= "fighting" then
		finish(player, entry)
	end
end

function Fights.step(delta: number)
	for player, entry in table.clone(entries) do
		step(player, entry, delta)
	end
end

return Fights
