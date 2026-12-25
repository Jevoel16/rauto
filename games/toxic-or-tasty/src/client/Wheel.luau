local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Chests = require(ReplicatedStorage.Shared.Chests)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local RideParts = require(ReplicatedStorage.Shared.RideParts)
local Rides = require(ReplicatedStorage.Shared.Rides)

local Sounds = require(script.Parent.Sounds)

local TURNS = 6
local PEGS = 20
local HEARING_DISTANCE = 90
local FULL = math.pi * 2
local WOOD = Color3.fromRGB(150, 106, 72)
-- How long the ride floats above its chest.
local SHOW_SECONDS = 3

local Wheel = {}

local angle = Instance.new("NumberValue")

local function findFace(): BasePart?
	local camp = Workspace.Map:FindFirstChild("Camp")
	local stand = camp and camp:FindFirstChild("Wheel")
	return stand and stand:FindFirstChild("Face") :: BasePart?
end

local function isNear(place: Vector3): boolean
	return ((Workspace.CurrentCamera :: Camera).CFrame.Position - place).Magnitude < HEARING_DISTANCE
end

-- Calls the function with a value that goes from one number to another, and waits for it.
local function animate(seconds: number, style: Enum.EasingStyle, from: number, to: number, draw: (number) -> ())
	local value = Instance.new("NumberValue")
	value.Value = from
	draw(from)
	value.Changed:Connect(draw)
	local tween = TweenService:Create(value, TweenInfo.new(seconds, style), { Value = to })
	tween:Play()
	tween.Completed:Wait()
	value:Destroy()
end

-- Every part turns black, so only the shape shows.
function Wheel.hide(ride: Model)
	for _, part in ride:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = Color3.new()
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0
		end
	end
end

-- A chest rises in front of the wheel, opens, and shows the ride inside.
local function openChest(hub: CFrame, chest: number, ride: Rides.Ride, isKnown: boolean)
	local color = Color3.fromRGB(table.unpack(Chests[chest].color))
	local model = Instance.new("Model")
	model.Name = "Chest"
	local lid, body = {}, {}
	local function add(list: { BasePart }, design: string, tint: Color3)
		local part = Meshes.piece(design, CFrame.new(), Vector3.one, tint)
		part.Parent = model
		list[part] = part.CFrame
	end
	add(body :: any, "chestBody", WOOD:Lerp(color, 0.25))
	add(body :: any, "chestStraps", color)
	add(lid :: any, "chestLid", WOOD:Lerp(color, 0.25))
	add(lid :: any, "lidStraps", color)
	model.Parent = Workspace

	local ground = hub * CFrame.new(0, -hub.Position.Y, 4.2)
	local place, open = ground, 0
	local hinge = CFrame.new(0, 1.6, -1)
	local function draw()
		for part, offset in body :: any do
			part.CFrame = place * offset
		end
		for part, offset in lid :: any do
			part.CFrame = place * hinge * CFrame.Angles(-open, 0, 0) * CFrame.new(0, 0, 1) * offset
		end
	end
	animate(0.5, Enum.EasingStyle.Back, -3, 0, function(height)
		place = ground * CFrame.new(0, height, 0)
		draw()
	end)
	-- It rattles before it opens.
	animate(Rides.OPEN_SECONDS - 0.9, Enum.EasingStyle.Linear, 0, 1, function(time)
		place = ground * CFrame.Angles(0, 0, math.sin(time * 40) * 0.07 * time)
		draw()
	end)
	place = ground
	local heart = Instance.new("Attachment")
	heart.Position = Vector3.new(0, 0.6, 0)
	heart.Parent = next(body :: any) :: any
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 12
	glow.Brightness = 0.5 + chest * 0.1
	glow.Parent = heart
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission = 0.6
	sparks.Size = NumberSequence.new(0.5, 0)
	sparks.Speed = NumberRange.new(8, 14)
	sparks.SpreadAngle = Vector2.new(40, 40)
	sparks.Acceleration = Vector3.new(0, -16, 0)
	sparks.Lifetime = NumberRange.new(0.8, 1.4)
	sparks.Rate = 0
	sparks.Parent = heart
	sparks:Emit(12 + chest * 12)
	if isNear(hub.Position) then
		Sounds.play(if chest >= 4 then "rare" else "good")
	end
	animate(0.4, Enum.EasingStyle.Back, 0, math.rad(110), function(turn)
		open = turn
		draw()
	end)

	local prize = RideParts.build(ride)
	if not isKnown then
		Wheel.hide(prize)
	end
	prize.WorldPivot = CFrame.new(0, -1.5, 0)
	prize:ScaleTo(0.75)
	prize.Parent = Workspace
	Debris:AddItem(prize, SHOW_SECONDS + 1)
	animate(SHOW_SECONDS, Enum.EasingStyle.Linear, 0, 1, function(time)
		local rise = 1 - (1 - math.min(1, time * 4)) ^ 3
		prize:PivotTo(ground * CFrame.new(0, 1.5 + rise * 3, 0) * CFrame.Angles(0, math.pi / 2 + time * 5, 0))
	end)
	prize:Destroy()
	model:Destroy()
end

-- Turns the wheel until the winning slice is under the pointer, then opens its chest.
-- "landing" goes from 0 to 1 around the wheel. A ride this player hasn't won stays a silhouette.
function Wheel.spin(landing: number, chest: number, ride: Rides.Ride, isKnown: boolean)
	local face = findFace()
	if not face then
		return
	end
	local hub = face:GetAttribute("Hub") :: CFrame
	-- Undo the turn it already has, to get its place at angle 0.
	local base = CFrame.Angles(0, 0, -angle.Value) * hub:ToObjectSpace(face.CFrame)
	local isHeard = isNear(hub.Position)
	-- Slices run clockwise from the right, and the pointer is at the top.
	local goal = math.pi / 2 + landing * FULL
	angle.Value %= FULL
	local lastPeg = 0
	local change = angle.Changed:Connect(function(value)
		face.CFrame = hub * CFrame.Angles(0, 0, value) * base
		local peg = math.floor(value / FULL * PEGS)
		if peg ~= lastPeg and isHeard then
			lastPeg = peg
			Sounds.play("click")
		end
	end)
	local style = TweenInfo.new(Rides.SPIN_SECONDS, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local tween = TweenService:Create(angle, style, { Value = goal + TURNS * FULL })
	tween.Completed:Once(function()
		change:Disconnect()
		openChest(hub, chest, ride, isKnown)
	end)
	tween:Play()
end

return Wheel
