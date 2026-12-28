local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local RideParts = require(ReplicatedStorage.Shared.RideParts)
local Rides = require(ReplicatedStorage.Shared.Rides)

local Chest = require(script.Parent.Chest)
local Pictures = require(script.Parent.Pictures)

local TURNS = 6
local PEGS = 20
local FULL = math.pi * 2
local WIND_UP = 0.45
-- How long the ride floats above its chest.
local SHOW_SECONDS = 3.2

local Wheel = {}

local angle = 0
local isBusy = false
-- 1, or Rides.FAST for a fast spin.
local pace = 1

-- Calls the function with the time from 0 to 1 on every frame, and waits until it is done.
local function animate(seconds: number, draw: (number) -> ())
	local startedAt = os.clock()
	local time = 0
	while time < 1 do
		time = math.min(1, (os.clock() - startedAt) * pace / seconds)
		draw(time)
		RunService.PreRender:Wait()
	end
end

local function ease(time: number, style: Enum.EasingStyle, direction: Enum.EasingDirection?): number
	return TweenService:GetValue(time, style, direction or Enum.EasingDirection.Out)
end

local function burst(parent: Instance, color: Color3, count: number)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission = 0.6
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Speed = NumberRange.new(8, 15)
	sparks.SpreadAngle = Vector2.new(45, 45)
	sparks.Acceleration = Vector3.new(0, -16, 0)
	sparks.Rotation = NumberRange.new(0, 360)
	sparks.RotSpeed = NumberRange.new(-180, 180)
	sparks.Lifetime = NumberRange.new(0.8, 1.5)
	sparks.Rate = 0
	sparks.Parent = parent
	sparks:Emit(count)
end

-- A soft pillar of light out of the open chest.
local function addPillar(ground: CFrame, color: Color3, parent: Instance): Beam
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = ground * CFrame.new(0, 1.2, 0)
	holder.Parent = parent
	local bottom, top = Instance.new("Attachment"), Instance.new("Attachment")
	top.Position = Vector3.new(0, 9, 0)
	bottom.Parent = holder
	top.Parent = holder
	local beam = Instance.new("Beam")
	beam.Attachment0 = bottom
	beam.Attachment1 = top
	beam.FaceCamera = true
	beam.LightEmission = 0.8
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(0.45, 1)
	beam.Width0 = 0
	beam.Width1 = 0
	beam.Parent = holder
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 12
	glow.Brightness = 0.8
	glow.Parent = holder
	return beam
end

-- A chest drops in front of the wheel, rattles until the case is settled, then opens.
local function openChest(hub: CFrame, ride: Rides.Ride, isKnown: boolean)
	local color = Chest.color(ride.chest)
	local chest = Chest.build(ride.chest)
	local ground = hub * CFrame.new(0, -hub.Position.Y, 4.2)
	Chest.pose(chest, ground * CFrame.new(0, 9, 0), 0, 1)
	chest.model.Parent = Workspace

	animate(0.4, function(time)
		Chest.pose(chest, ground * CFrame.new(0, 9 * (1 - time * time), 0), 0, 1 + time * 0.15)
	end)
	burst(chest.pieces[1].part, Color3.fromRGB(196, 170, 130), 10)
	animate(0.5, function(time)
		-- Lands flat like jelly, then springs back.
		Chest.pose(chest, ground, 0, 1 - math.cos(time * 13) * 0.32 * (1 - time))
	end)
	animate(Rides.OPEN_SECONDS - 0.9, function(time)
		-- Short shakes that come faster and stronger.
		local shake = math.max(0, math.sin(time * time * 34)) * (0.25 + time)
		local turn = CFrame.Angles(0, 0, math.sin(time * 90) * 0.07 * shake)
		Chest.pose(chest, ground * CFrame.new(0, shake * 0.25, 0) * turn, shake * 0.09, 1 + shake * 0.05)
	end)

	local pillar = addPillar(ground, color, chest.model)
	burst(chest.pieces[1].part, color, 14 + ride.chest * 10)
	local prize = RideParts.build(ride)
	if not isKnown then
		Pictures.hide(prize)
	end
	prize.WorldPivot = CFrame.new(0, -1.5, 0)
	prize.Parent = Workspace
	animate(SHOW_SECONDS, function(time)
		local seconds = time * SHOW_SECONDS
		local lid = ease(math.min(1, seconds / 0.45), Enum.EasingStyle.Back)
		local out = ease(math.min(1, seconds / 0.7), Enum.EasingStyle.Back)
		local gone = math.clamp((seconds - SHOW_SECONDS + 0.35) / 0.35, 0, 1)
		Chest.pose(
			chest,
			ground,
			lid * math.rad(112) * (1 - gone),
			1 + math.sin(math.min(1, seconds * 3) * math.pi) * 0.16
		)
		pillar.Width0 = 1.6 * out * (1 - gone)
		pillar.Width1 = 4.6 * out * (1 - gone)
		prize:ScaleTo(math.max(0.05, 0.75 * out * (1 - gone)))
		local height = 1 + 3.6 * out * (1 - gone) + math.sin(seconds * 3) * 0.18
		-- Bursts out turning fast, then slows down to be looked at.
		local turn = math.pi * 0.7 + 7 * (1 - math.exp(-seconds * 2.2)) + seconds * 0.7
		prize:PivotTo(ground * CFrame.new(0, height, 0) * CFrame.Angles(0, turn, 0))
	end)
	prize:Destroy()
	animate(0.3, function(time)
		Chest.pose(chest, ground * CFrame.new(0, -3.2 * time * time, 0), 0, 1 + time * 0.1)
	end)
	chest.model:Destroy()
end

local function turnTo(stand: Instance, face: BasePart, landing: number)
	local hub = face:GetAttribute("Hub") :: CFrame
	-- Undo the turn it already has, to get its place at angle 0.
	local base = CFrame.Angles(0, 0, -angle) * hub:ToObjectSpace(face.CFrame)
	local pointer = stand:FindFirstChild("Pointer") :: BasePart?
	local rest = if pointer then pointer:GetAttribute("Rest") or pointer.CFrame else CFrame.new()
	if pointer then
		pointer:SetAttribute("Rest", rest)
	end
	local function draw(value: number, kick: number)
		angle = value
		face.CFrame = hub * CFrame.Angles(0, 0, value) * base
		if pointer then
			-- It swings around its top, pushed by the pegs.
			pointer.CFrame = rest * CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, kick) * CFrame.new(0, 0.7, 0)
		end
	end
	angle %= FULL
	local from = angle
	-- Pulled back a little before it is let go.
	animate(WIND_UP, function(time)
		draw(from - 0.35 * ease(time, Enum.EasingStyle.Sine), 0)
	end)
	from = angle
	-- Slices run clockwise from the right, and the pointer is at the top.
	local goal = math.pi / 2 + landing * FULL + TURNS * FULL
	local kick, lastPeg = 0, 0
	animate(Rides.SPIN_SECONDS - WIND_UP, function(time)
		local value = from + (goal - from) * ease(time, Enum.EasingStyle.Quart)
		local peg = math.floor(value / FULL * PEGS)
		if peg ~= lastPeg then
			lastPeg = peg
			kick = 0.42
		end
		kick *= 0.86
		draw(value, kick)
	end)
	draw(goal, 0)
end

-- Turns the wheel until the winning slice is under the pointer, then opens its chest.
-- "landing" goes from 0 to 1 around the wheel. A ride this player hasn't won stays a silhouette.
-- When several players spin at once, the wheel shows the first one.
function Wheel.spin(landing: number, ride: Rides.Ride, isKnown: boolean, isFast: boolean)
	local camp = Workspace.Map:FindFirstChild("Camp")
	local stand = camp and camp:FindFirstChild("Wheel")
	local face = stand and stand:FindFirstChild("Face") :: BasePart?
	if isBusy or not stand or not face then
		return
	end
	isBusy = true
	pace = if isFast then Rides.FAST else 1
	turnTo(stand, face, landing)
	openChest(face:GetAttribute("Hub") :: CFrame, ride, isKnown)
	isBusy = false
end

return Wheel
