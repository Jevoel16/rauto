local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Hunt = require(ReplicatedStorage.Shared.Hunt)
local Keeper = require(ReplicatedStorage.Shared.Keeper)
local World = require(ReplicatedStorage.Shared.World)

-- How far from the start it sleeps.
local LAIR = 170
-- The screen warns when it is this close.
local NEAR = 70

export type Hunter = {
	status: Keeper.Status,
	x: number,
	z: number,
	homeX: number,
	homeZ: number,
	-- When it wakes up, from os.clock().
	wakesAt: number,
	speed: number,
	-- Every screen draws it from the attributes of this, like the keepers of the path.
	marker: Configuration,
}

-- The boss of a secret world. It sleeps for a moment, then hunts the only player there, faster and faster.
local Hunter = {}

local random = Random.new()

local function show(hunter: Hunter)
	hunter.marker:SetAttribute("At", Vector3.new(hunter.x, 0, hunter.z))
	hunter.marker:SetAttribute("Status", hunter.status)
end

local function send(hunter: Hunter, event: Keeper.Event)
	hunter.status = Keeper.next(hunter.status, event) or hunter.status
end

function Hunter.new(worldId: string, start: Vector3): Hunter
	local look = World.THEMES[1]
	for _, theme in World.THEMES do
		if theme.id == worldId then
			look = theme
		end
	end
	local angle = random:NextNumber(0, math.pi * 2)
	local x, z = start.X + math.cos(angle) * LAIR, start.Z + math.sin(angle) * LAIR
	local marker = Instance.new("Configuration")
	marker.Name = worldId
	marker:SetAttribute("Kind", look.boss)
	marker:SetAttribute("Scale", World.BOSS_SCALE)
	marker:SetAttribute("OnHills", true)
	local hunter: Hunter = {
		status = "sleeping",
		x = x,
		z = z,
		homeX = x,
		homeZ = z,
		wakesAt = os.clock() + Hunt.WAKE_SECONDS,
		speed = 0,
		marker = marker,
	}
	show(hunter)
	marker.Parent = Workspace:WaitForChild("Keepers")
	return hunter
end

-- Seconds until it wakes up, or 0 when it is awake.
function Hunter.sleepsFor(hunter: Hunter): number
	return if hunter.status == "sleeping" then math.max(0, math.ceil(hunter.wakesAt - os.clock())) else 0
end

function Hunter.stop(hunter: Hunter, player: Player)
	hunter.marker:Destroy()
	player:SetAttribute("ChasedIn", nil)
end

-- One step. Returns whether it caught the player.
function Hunter.step(hunter: Hunter, player: Player, speed: number, delta: number): boolean
	hunter.speed = speed
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local at = if character and humanoid and humanoid.Health > 0 then character:GetPivot().Position else nil
	local now, isCaught, gap = os.clock(), false, math.huge
	if hunter.status == "sleeping" and now >= hunter.wakesAt then
		hunter.wakesAt = now + Keeper.WAKE_SECONDS
		send(hunter, "robbed")
	elseif hunter.status == "waking" and now >= hunter.wakesAt then
		send(hunter, "woke")
	elseif hunter.status == "chasing" and at then
		hunter.x, hunter.z = Keeper.step(hunter.x, hunter.z, at.X, at.Z, speed * delta)
		gap = math.sqrt((at.X - hunter.x) ^ 2 + (at.Z - hunter.z) ^ 2)
		if gap <= Keeper.REACH then
			isCaught = true
			send(hunter, "lost")
		end
	elseif hunter.status == "returning" then
		local isHome
		hunter.x, hunter.z, isHome =
			Keeper.step(hunter.x, hunter.z, hunter.homeX, hunter.homeZ, speed * Keeper.RETURN_PACE * delta)
		if isHome then
			hunter.wakesAt = now + Hunt.WAKE_SECONDS
			send(hunter, "arrived")
		end
	end
	-- 0 stands for a secret world.
	player:SetAttribute("ChasedIn", if gap <= NEAR and not isCaught then 0 else nil)
	show(hunter)
	return isCaught
end

return Hunter
