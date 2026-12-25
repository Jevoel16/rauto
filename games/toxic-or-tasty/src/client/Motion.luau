local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SWAY_DISTANCE = 130
local MOST_SWAYING = 45
local BUTTERFLIES = 6
local WINGS = {
	Color3.fromRGB(250, 196, 92),
	Color3.fromRGB(150, 206, 244),
	Color3.fromRGB(244, 164, 184),
}

local Motion = {}

local player = Players.LocalPlayer
local random = Random.new()
local rest: { [BasePart]: CFrame } = {}
local swaying: { BasePart } = {}

local function place(): Vector3
	return if player.Character then player.Character:GetPivot().Position else Vector3.zero
end

local function puff(at: Vector3, color: Color3, count: number)
	local holder = Instance.new("Attachment")
	holder.WorldPosition = at
	holder.Parent = Workspace.Terrain
	local burst = Instance.new("ParticleEmitter")
	burst.Enabled = false
	burst.Color = ColorSequence.new(color)
	burst.Size = NumberSequence.new(0.5, 0)
	burst.Lifetime = NumberRange.new(0.4, 0.8)
	burst.Speed = NumberRange.new(5, 9)
	burst.SpreadAngle = Vector2.new(70, 70)
	burst.Acceleration = Vector3.new(0, -18, 0)
	burst.Parent = holder
	burst:Emit(count)
	task.delay(1.2, holder.Destroy, holder)
end

-- New mushrooms pop out of the ground, and leave a puff behind when they go.
local function watchMushrooms(folder: Instance)
	folder.ChildAdded:Connect(function(child)
		local model = child :: Model
		local full = model:GetScale()
		local size = Instance.new("NumberValue")
		size.Value = 0.05
		size.Changed:Connect(function(value)
			if model.Parent then
				model:ScaleTo(math.max(0.05, value * full))
			end
		end)
		local tween = TweenService:Create(size, TweenInfo.new(0.7, Enum.EasingStyle.Back), { Value = 1 })
		tween:Play()
		tween.Completed:Once(function()
			size:Destroy()
		end)
	end)
	folder.ChildRemoved:Connect(function(child)
		local at = (child :: Model):GetPivot().Position
		if (at - place()).Magnitude < 90 then
			puff(at + Vector3.new(0, 1, 0), Color3.fromRGB(250, 226, 170), 14)
		end
	end)
end

local function chooseSwaying()
	local here = place()
	local near = {}
	for _, canopy in CollectionService:GetTagged("Canopy") do
		local part = canopy :: BasePart
		rest[part] = rest[part] or part.CFrame
		local distance = (rest[part].Position - here).Magnitude
		if distance < SWAY_DISTANCE then
			table.insert(near, { part = part, distance = distance })
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	swaying = {}
	for index = 1, math.min(MOST_SWAYING, #near) do
		swaying[index] = near[index].part
	end
end

local function sway(time: number)
	local parts, places = {}, {}
	for index, part in swaying do
		local home = rest[part]
		if home then
			local phase = home.X * 0.13 + home.Z * 0.09
			local lean = math.sin(time * 1.1 + phase) * 0.6 + math.sin(time * 2.3 + phase * 2) * 0.25
			parts[index] = part
			places[index] = CFrame.new(lean * 0.45, 0, lean * 0.25) * home * CFrame.Angles(lean * 0.02, 0, lean * 0.03)
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local sails: { { part: BasePart, offset: CFrame } } = {}
local hub: CFrame? = nil

-- The map streams in, so the windmill may arrive late or leave again.
local function findWindmill()
	local marks = Workspace.Map:FindFirstChild("Landmarks")
	local center = marks and marks:FindFirstChild("Hub") :: BasePart?
	if not center then
		sails, hub = {}, nil
		return
	end
	if hub then
		return
	end
	hub = center.CFrame
	for _, part in marks:GetChildren() do
		if part.Name == "Sail" then
			table.insert(sails, { part = part, offset = center.CFrame:ToObjectSpace((part :: BasePart).CFrame) })
		end
	end
end

type Butterfly = { wings: { BasePart }, home: Vector3, phase: number }
local butterflies: { Butterfly } = {}

local function addButterflies()
	for index = 1, BUTTERFLIES do
		local wings = {}
		for side = 1, 2 do
			local wing = Instance.new("Part")
			wing.Name = "Wing"
			wing.Anchored = true
			wing.CanCollide = false
			wing.CanQuery = false
			wing.CanTouch = false
			wing.CastShadow = false
			wing.Size = Vector3.new(0.3, 0.03, 0.26)
			wing.Color = WINGS[index % #WINGS + 1]
			wing.Material = Enum.Material.SmoothPlastic
			wing.Parent = Workspace
			wings[side] = wing
		end
		butterflies[index] = { wings = wings, home = Vector3.new(0, -500, 0), phase = index * 1.7 }
	end
end

local function flyButterflies(time: number)
	local here = place()
	for _, butterfly in butterflies do
		if (butterfly.home - here).Magnitude > 60 then
			butterfly.home = here + Vector3.new(random:NextNumber(-35, 35), 2, random:NextNumber(-35, 35))
		end
		local t = time * 0.6 + butterfly.phase
		local offset = Vector3.new(math.sin(t) * 6, 1.5 + math.sin(t * 3.1) * 1.2, math.cos(t * 0.8) * 6)
		local ahead = Vector3.new(math.cos(t), 0, -math.sin(t * 0.8))
		local body = CFrame.lookAlong(butterfly.home + offset, ahead)
		local flap = math.sin(time * 18 + butterfly.phase) * 0.9 + 0.3
		butterfly.wings[1].CFrame = body * CFrame.Angles(0, 0, flap) * CFrame.new(0.16, 0, 0)
		butterfly.wings[2].CFrame = body * CFrame.Angles(0, 0, -flap) * CFrame.new(-0.16, 0, 0)
	end
end

-- Bits of pollen that float in the sunlight around the camera.
local function addPollen(): BasePart
	local cloud = Instance.new("Part")
	cloud.Name = "Pollen"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(70, 24, 70)
	local motes = Instance.new("ParticleEmitter")
	motes.Color = ColorSequence.new(Color3.fromRGB(255, 232, 166))
	motes.Size = NumberSequence.new(0.14)
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Lifetime = NumberRange.new(5, 8)
	motes.Speed = NumberRange.new(0.6)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.WindAffectsDrag = true
	motes.Drag = 0.4
	motes.Rate = 14
	motes.LightEmission = 0.5
	motes.Parent = cloud
	cloud.Parent = Workspace
	return cloud
end

local RIDE_DISTANCE = 140
local HEAD = {}
for _, name in { "Head", "Snout", "Eye", "Pupil", "Glint", "Brow", "Nostril", "Tusk", "Ear", "Cheek" } do
	HEAD[name] = true
end

-- Turns something around a point instead of around the rider.
local function around(x: number, y: number, z: number, turn: CFrame): CFrame
	return CFrame.new(x, y, z) * turn * CFrame.new(-x, -y, -z)
end

-- Where each part of a boar goes. The home is its place when standing still.
local function boarMove(time: number, speed: number): (string, CFrame) -> CFrame
	local stride = time * 15
	local bob = math.abs(math.sin(stride)) * 0.24 * speed + math.sin(time * 2.1) * 0.03
	local body = CFrame.new(0, bob, 0) * around(0, -2, 0, CFrame.Angles(math.sin(stride) * 0.06 * speed, 0, 0))
	local nod = math.sin(stride + 0.9) * 0.11 * speed + math.sin(time * 1.3) * 0.04
	local head = body * around(0, -1.4, -1.9, CFrame.Angles(nod, math.sin(time * 0.7) * 0.09 * (1 - speed), 0))
	local tail = body * around(0, -1.3, 2.4, CFrame.Angles(0, math.sin(time * 8) * 0.4, 0))
	-- Both ears twitch now and then.
	local twitch = math.sin(time * 26) * 0.3 * math.max(0, math.sin(time * 1.1) - 0.8) * 5
	return function(name, home)
		if name == "Leg" then
			-- Hind legs push off after the front ones, which makes it a gallop.
			local phase = (if home.Z > 0 then 2 else 0) + (if home.X > 0 then 0.6 else 0)
			local swing = CFrame.Angles(math.sin(stride + phase) * 0.8 * speed, 0, 0)
			return CFrame.new(0, bob * 0.6, 0) * around(home.X, home.Y + 0.8, home.Z, swing)
		elseif name == "Ear" then
			return head * around(home.X, home.Y - 0.5, home.Z, CFrame.Angles(0, 0, math.sign(home.X) * twitch))
		elseif name == "Tail" then
			return tail
		end
		return if HEAD[name] then head else body
	end
end

local function broomMove(time: number, speed: number, turning: number): (string, CFrame) -> CFrame
	-- Leans into turns and never hangs quite still.
	local lean = around(0, -1.1, 0, CFrame.Angles(0, 0, math.clamp(turning * 0.16, -0.45, 0.45)))
	local body = CFrame.new(0, math.sin(time * 2.4) * 0.1, 0) * lean
	local swish = math.sin(time * (5 + speed * 9)) * (0.05 + speed * 0.09)
	local brush = body * around(0, -1.1, 2, CFrame.Angles(0, swish, 0))
	return function(name)
		return if name == "Brush" then brush else body
	end
end

-- Moves every ride near the camera. Only this player's screen changes, so it costs the server nothing.
local function moveRides(time: number)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	for _, rider in Players:GetPlayers() do
		local character = rider.Character
		local ride = character and character:FindFirstChild("Ride")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not ride or not root or (root.Position - eye).Magnitude > RIDE_DISTANCE then
			continue
		end
		local isBoar = ride:FindFirstChild("Leg") ~= nil
		local speed = math.min(1, root.AssemblyLinearVelocity.Magnitude / 24)
		local move = if isBoar then boarMove(time, speed) else broomMove(time, speed, root.AssemblyAngularVelocity.Y)
		local flap = math.sin(time * (6 + speed * 5)) * 0.32
		local wave = math.sin(time * 6) * 0.14
		for _, part in ride:GetChildren() do
			local joint = part:FindFirstChild("Swing") :: Weld?
			if not joint then
				continue
			end
			local home = joint:GetAttribute("Home") :: CFrame
			local change = move(part.Name, home)
			if part.Name == "Wing" then
				change *= around(0, -0.9, home.Z, CFrame.Angles(0, 0, math.sign(home.X) * flap))
			elseif part.Name == "Ribbon" then
				change *= around(0, -1.3, 2.6, CFrame.Angles(wave, wave * 0.8, 0))
			end
			joint.C0 = change * home
		end
	end
end

function Motion.setUp()
	task.spawn(function()
		watchMushrooms(Workspace:WaitForChild("Mushrooms"))
	end)
	addButterflies()
	local pollen = addPollen()
	local nextLook = 0
	RunService.PreRender:Connect(function(delta)
		local time = os.clock()
		if time >= nextLook then
			nextLook = time + 1
			chooseSwaying()
			findWindmill()
		end
		sway(time)
		flyButterflies(time)
		moveRides(time)
		pollen.Position = (Workspace.CurrentCamera :: Camera).CFrame.Position
		if hub then
			hub *= CFrame.Angles(delta * 0.35, 0, 0)
			for _, sail in sails do
				sail.part.CFrame = hub * sail.offset
			end
		end
	end)
end

return Motion
