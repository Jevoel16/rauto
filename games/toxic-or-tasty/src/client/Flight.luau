local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SEAT_ANIMATION = "rbxassetid://2506281703"
local BOAR_LIFT = 1.9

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

local function fly(root: BasePart, humanoid: Humanoid): () -> ()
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
		local ceiling: number = character:GetAttribute("RideHeight") or 0
		local look = (Workspace.CurrentCamera :: Camera).CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local move = humanoid.MoveDirection
		-- Looking up while flying forward climbs, which works the same with keys, sticks and touch.
		local climb = if flat.Magnitude > 0.01 then move:Dot(flat.Unit) * look.Y * 1.4 else 0
		if humanoid.Jump then
			climb += 0.6
		end
		local wanted = Vector3.new(move.X, climb, move.Z)
		if wanted.Magnitude > 1 then
			wanted = wanted.Unit
		end
		wanted *= speed
		if root.Position.Y >= ceiling and wanted.Y > 0 then
			wanted = Vector3.new(wanted.X, 0, wanted.Z)
		elseif root.Position.Y > ceiling + 2 then
			wanted = Vector3.new(wanted.X, -8, wanted.Z)
		end
		velocity = velocity:Lerp(wanted, math.min(1, delta * 5))
		mover.VectorVelocity = velocity
		local heading = Vector3.new(velocity.X, 0, velocity.Z)
		if heading.Magnitude > 2 then
			turner.CFrame = CFrame.lookAt(Vector3.zero, heading)
		end
	end)
	return function()
		step:Disconnect()
		mover:Destroy()
		turner:Destroy()
		attachment:Destroy()
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function gallop(humanoid: Humanoid): () -> ()
	humanoid.HipHeight += BOAR_LIFT
	return function()
		humanoid.HipHeight -= BOAR_LIFT
	end
end

local function start(character: Model, ride: string)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return
	end
	local track = sit(humanoid)
	local stopMoving = if ride == "broom" then fly(root, humanoid) else gallop(humanoid)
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

function Flight.setUp()
	player.CharacterAdded:Connect(follow)
	if player.Character then
		task.spawn(follow, player.Character)
	end
end

return Flight
