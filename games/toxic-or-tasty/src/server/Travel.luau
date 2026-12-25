local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Pace = require(script.Parent.Pace)

-- After the server moves someone, their device may still send the old place for a moment.
local SETTLE_SECONDS = 3

type Trip = { pace: Pace.Pace, place: CFrame, at: number }

local Travel = {}

local trips: { [Player]: Trip } = {}
local settlesAt: { [Player]: number } = {}

-- Every move the server makes goes through here or calls settle, or it would look like cheating.
function Travel.settle(player: Player)
	trips[player] = nil
	settlesAt[player] = os.clock() + SETTLE_SECONDS
end

function Travel.move(player: Player, place: CFrame)
	if player.Character then
		Travel.settle(player)
		player.Character:PivotTo(place)
	end
end

function Travel.forget(player: Player)
	trips[player], settlesAt[player] = nil, nil
end

-- Whether the player could have got here at this speed. If not, they are put back.
function Travel.check(player: Player, speed: number): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if not character or not humanoid or humanoid.Health <= 0 or now < (settlesAt[player] or 0) then
		return true
	end
	-- For tests that move the character in Studio.
	if RunService:IsStudio() and Workspace:GetAttribute("AllowTeleport") then
		trips[player] = nil
		return true
	end
	local place = character:GetPivot()
	local trip = trips[player]
	if not trip then
		trips[player] = { pace = Pace.start(place.X, place.Z, speed), place = place, at = now }
		return true
	end
	local pace, isPossible = Pace.step(trip.pace, place.X, place.Z, speed, now - trip.at)
	trips[player] = { pace = pace, place = if isPossible then place else trip.place, at = now }
	if not isPossible then
		character:PivotTo(trip.place)
	end
	return isPossible
end

return Travel
