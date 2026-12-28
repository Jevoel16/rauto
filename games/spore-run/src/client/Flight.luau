local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Riding = require(ReplicatedStorage.Shared.Riding)

local Ui = require(script.Parent.Ui)

local SEAT_ANIMATION = "rbxassetid://2506281703"
-- How far the hooves of a boar in RideParts are below the middle of its rider.
local HOOVES = 4.32
-- Roblox keeps characters this much above their hip height.
local HOVER = 0.1
-- Straight up or down, compared to flying ahead.
local CLIMB = 0.7
-- The rider's middle stays this far above the ground, so the broom and the feet never touch it.
local LOWEST = 4.6
-- How many seconds ahead a broom looks for hills.
local AHEAD = 0.3
-- Rises and drops higher than this are cliffs, and a broom doesn't follow those.
local STEEPEST = 10

local Flight = {}

local player = Players.LocalPlayer

type Controls = { stop: () -> () }
local current: Controls? = nil

local function sit(humanoid: Humanoid): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = SEAT_ANIMATION
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0.15)
	return track
end

-- How fast the broom may still go down here. Above 0 means it has to rise.
local function floorSpeed(root: BasePart, velocity: Vector3, speed: number): number
	local filter = RaycastParams.new()
	filter.FilterDescendantsInstances = { root.Parent :: Instance }
	filter.RespectCanCollide = true
	local lowest = -math.huge
	-- Under the rider and a little ahead, so a hill lifts the broom before it gets there.
	for _, ahead in { 0, 0.15, 0.3 } do
		local from = root.Position + Vector3.new(velocity.X * ahead, 2, velocity.Z * ahead)
		local hit = Workspace:Raycast(from, Vector3.new(0, -24, 0), filter)
		if hit then
			lowest = math.max(lowest, (hit.Position.Y + LOWEST - root.Position.Y) * 6)
		end
	end
	return math.min(lowest, speed)
end

local onTerrain = RaycastParams.new()
onTerrain.FilterType = Enum.RaycastFilterType.Include
onTerrain.FilterDescendantsInstances = { Workspace.Terrain }

-- How high the land is at a place. The path and home are flat parts at 0, and the hills of a secret world are terrain.
local function landAt(place: Vector3): number
	local hit = Workspace:Raycast(place + Vector3.new(0, 60, 0), Vector3.new(0, -300, 0), onTerrain)
	return if hit then hit.Position.Y else 0
end

local input: InputContext
local up: InputAction
local down: InputAction
local pad: Frame

-- Two round buttons under the right thumb, small enough to stay clear of the map on a phone. The lower one covers Roblox's jump button.
local function addPad(gui: ScreenGui)
	pad = Ui.make("Frame", gui, {
		Name = "FlyButtons",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.fromOffset(78, 162),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 3,
	})
	for index, choice in { { name = "Up", action = up }, { name = "Down", action = down } } do
		local button = Ui.make("TextButton", pad, {
			Name = choice.name,
			Position = UDim2.fromOffset(0, (index - 1) * 84),
			Size = UDim2.fromOffset(78, 78),
			BackgroundColor3 = Ui.PANEL,
			BackgroundTransparency = 0.15,
			Font = Ui.BODY,
			TextSize = 18,
			TextColor3 = Ui.CREAM,
			Text = choice.name,
		})
		Ui.corner(button, 39)
		Ui.make("UIStroke", button, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Ui.AMBER,
			Thickness = 2,
		})
		Ui.make("InputBinding", choice.action, { UIButton = button })
	end
end

local function addInput(gui: ScreenGui)
	input = Ui.make("InputContext", gui, { Name = "FlyInput", Enabled = false, Priority = 2_000 })
	up = Ui.make("InputAction", input, { Name = "Up" })
	down = Ui.make("InputAction", input, { Name = "Down" })
	Ui.make("InputBinding", up, { KeyCode = Enum.KeyCode.Space })
	Ui.make("InputBinding", up, { KeyCode = Enum.KeyCode.ButtonA })
	Ui.make("InputBinding", down, { KeyCode = Enum.KeyCode.Q })
	Ui.make("InputBinding", down, { KeyCode = Enum.KeyCode.ButtonB })
	addPad(gui)
end

local function fly(root: BasePart, humanoid: Humanoid): () -> ()
	input.Enabled = true
	pad.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local watch = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		pad.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end)
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.MaxForce = math.huge
	mover.VectorVelocity = Vector3.zero
	mover.Parent = root
	local turner = Instance.new("AlignOrientation")
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = attachment
	turner.MaxTorque = math.huge
	turner.Responsiveness = 18
	turner.CFrame = root.CFrame.Rotation
	turner.Parent = root
	humanoid.PlatformStand = true

	local velocity = Vector3.zero
	local step = RunService.PreSimulation:Connect(function(delta)
		local character = root.Parent :: Instance
		local speed: number = character:GetAttribute("RideSpeed") or 0
		local land = landAt(root.Position)
		-- Where it really goes. Against a wall that is nowhere, whatever the rider presses.
		local real = root.AssemblyLinearVelocity
		local soon = landAt(root.Position + Vector3.new(real.X, 0, real.Z) * AHEAD)
		soon = math.clamp(soon, land - STEEPEST, land + STEEPEST)
		-- Over the land and not over 0, so a broom can cross the hills of a secret world.
		local ceiling: number = math.max(land, soon) + (character:GetAttribute("RideHeight") or 0)
		-- Keys and the stick only steer. Going up and down has its own keys and buttons.
		local move = humanoid.MoveDirection
		local climb = (if up:GetState() then 1 else 0) - (if down:GetState() then 1 else 0)
		local wanted = Vector3.new(move.X, climb * CLIMB, move.Z)
		if wanted.Magnitude > 1 then
			wanted = wanted.Unit
		end
		-- Follows the slope, so the rider only presses up and down to change the height.
		wanted = wanted * speed + Vector3.new(0, (soon - land) / AHEAD, 0)
		-- Too high after a jump or a bump: sinks, whatever the rider presses.
		if root.Position.Y > ceiling + 2 then
			wanted = Vector3.new(wanted.X, math.min(-8, (ceiling - root.Position.Y) * 2), wanted.Z)
		end
		velocity = velocity:Lerp(wanted, math.min(1, delta * 5))
		local slowest = floorSpeed(root, velocity, speed)
		if velocity.Y < slowest then
			velocity = Vector3.new(velocity.X, slowest, velocity.Z)
		end
		velocity = Vector3.new(velocity.X, Riding.climbSpeed(velocity.Y, root.Position.Y, ceiling), velocity.Z)
		mover.VectorVelocity = velocity
		local heading = Vector3.new(velocity.X, 0, velocity.Z)
		if heading.Magnitude > 2 then
			turner.CFrame = CFrame.lookAt(Vector3.zero, heading)
		end
	end)
	return function()
		step:Disconnect()
		watch:Disconnect()
		input.Enabled = false
		pad.Visible = false
		mover:Destroy()
		turner:Destroy()
		attachment:Destroy()
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

-- Lifts the rider until the hooves are on the ground. Tall and small avatars need a different lift.
local function gallop(root: BasePart, humanoid: Humanoid): () -> ()
	local before = humanoid.HipHeight
	-- In the older rig, the legs count too.
	local below = root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0)
	humanoid.HipHeight = HOOVES - HOVER - below
	return function()
		humanoid.HipHeight = before
	end
end

local function start(character: Model, ride: string)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return
	end
	local track = sit(humanoid)
	local stopMoving = if ride == "broom" then fly(root, humanoid) else gallop(root, humanoid)
	current = {
		stop = function()
			if track then
				track:Stop(0.15)
			end
			stopMoving()
		end,
	}
end

local function follow(character: Model)
	local function change()
		if current then
			current.stop()
			current = nil
		end
		local ride = character:GetAttribute("Ride")
		if ride then
			start(character, ride)
		end
	end
	character:GetAttributeChangedSignal("Ride"):Connect(change)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		if current then
			current.stop()
			current = nil
		end
	end)
	change()
end

function Flight.setUp(gui: ScreenGui)
	addInput(gui)
	player.CharacterAdded:Connect(follow)
	if player.Character then
		task.spawn(follow, player.Character)
	end
end

return Flight
