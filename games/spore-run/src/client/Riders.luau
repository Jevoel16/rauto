local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local RIDE_DISTANCE = 140
local NOSE_UP = 14
local HEAD = {}
for _, name in { "Head", "Snout", "Eye", "Pupil", "Glint", "Brow", "Nostril", "Tusk", "Ear", "Cheek" } do
	HEAD[name] = true
end

type Move = (name: string, home: CFrame) -> CFrame
type Rider = { ride: Instance, joints: { [string]: any }, stride: number, speed: number, lean: number }

local Riders = {}

local riders: { [Model]: Rider } = {}

local function bend(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Turns something around a point instead of around the rider.
local function around(x: number, y: number, z: number, turn: CFrame): CFrame
	return CFrame.new(x, y, z) * turn * CFrame.new(-x, -y, -z)
end

-- How the whole ride moves. The rider's body gets exactly the same, so the two can't drift apart.
local function boarBody(time: number, rider: Rider): CFrame
	local bob = math.abs(math.sin(rider.stride)) * 0.26 * rider.speed + math.sin(time * 2.1) * 0.03
	local rock = bend(math.sin(rider.stride) * 3.6 * rider.speed, 0, rider.lean * 5)
	return CFrame.new(0, bob, 0) * around(0, -2, 0, rock)
end

local function broomBody(time: number, rider: Rider, climb: number): CFrame
	local hover = math.sin(time * 2.4) * 0.12
	return CFrame.new(0, hover, 0) * around(0, -1.1, 0, bend(climb * 16, 0, rider.lean * 24))
end

local function boarMove(time: number, rider: Rider, body: CFrame): Move
	local stride, speed = rider.stride, rider.speed
	local nod =
		bend(math.sin(stride + 0.9) * 6 * speed + math.sin(time * 1.3) * 2, math.sin(time * 0.7) * 5 * (1 - speed))
	local head = body * around(0, -1.4, -1.9, nod)
	local tail = body * around(0, -1.3, 2.4, bend(0, math.sin(time * 8) * 23))
	-- Both ears twitch now and then.
	local twitch = math.sin(time * 26) * 17 * math.max(0, math.sin(time * 1.1) - 0.8) * 5
	return function(name, home)
		if name == "Leg" then
			-- Hind legs push off after the front ones, which makes it a gallop.
			local phase = (if home.Z > 0 then 2 else 0) + (if home.X > 0 then 0.6 else 0)
			return body * around(home.X, home.Y + 0.8, home.Z, bend(math.sin(stride + phase) * 46 * speed))
		elseif name == "Ear" then
			return head * around(home.X, home.Y - 0.5, home.Z, bend(0, 0, math.sign(home.X) * twitch))
		elseif name == "Tail" then
			return tail
		end
		return if HEAD[name] then head else body
	end
end

local function broomMove(time: number, rider: Rider, body: CFrame): Move
	local swish = math.sin(time * (5 + rider.speed * 9)) * (3 + rider.speed * 5)
	local brush = body * around(0, -1.1, 2, bend(0, swish))
	return function(name)
		return if name == "Brush" then brush else body
	end
end

-- Legs astride, giving with every jump of the boar.
local function boarPose(rider: Rider): { [string]: CFrame }
	local give = math.sin(rider.stride - 0.7) * 7 * rider.speed
	return {
		Waist = bend(-8 - 14 * rider.speed + give, 0, -rider.lean * 6),
		Neck = bend(6 + 10 * rider.speed - give * 0.7),
		RightHip = bend(66 + give * 0.5, 0, 28),
		LeftHip = bend(66 + give * 0.5, 0, -28),
		RightKnee = bend(-72 - give),
		LeftKnee = bend(-72 - give),
	}
end

-- Upright while hovering, and low over the handle at full speed.
local function broomPose(time: number, rider: Rider): { [string]: CFrame }
	local sway = math.sin(time * 2.4 + 0.6) * 3
	return {
		Waist = bend(-14 - 26 * rider.speed + sway * 0.4, 0, -rider.lean * 8),
		Neck = bend(8 + 22 * rider.speed),
		RightHip = bend(48 - 20 * rider.speed + sway, 0, 6),
		LeftHip = bend(48 - 20 * rider.speed - sway, 0, -6),
		RightKnee = bend(-76 - sway),
		LeftKnee = bend(-76 + sway),
	}
end

-- The farthest place for the hands, and the closest one, measured on the ride.
local function gripsOf(isBoar: boolean, rider: Rider): (Vector3, Vector3)
	if isBoar then
		return Vector3.new(0.3, -0.45, -1.9), Vector3.new(0.4, -0.6, -0.6)
	end
	-- The front end of the broom once it moves, and closer to the body while it hovers.
	return Vector3.new(0.24, -1, -1.4 - 0.8 * rider.speed), Vector3.new(0.24, -1, -0.6)
end

local function jointsOf(character: Model): { [string]: any }
	local joints = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			joints[item.Name] = item
		end
	end
	return joints
end

-- The two ends of a joint, for the old and the new kind.
local function ends(joint: any): (CFrame, CFrame)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	return joint.Attachment0.CFrame, joint.Attachment1.CFrame
end

-- Where the outer part of a joint is, measured from the inner one.
local function follow(joint: any, turn: CFrame): CFrame
	local inner, outer = ends(joint)
	return inner * turn * outer:Inverse()
end

local function moveBody(joint: any, change: CFrame)
	local base = ends(joint)
	joint.Transform = base:Inverse() * change * base * joint.Transform
end

local function turnBetween(from: Vector3, to: Vector3): CFrame
	local axis = from:Cross(to)
	if axis.Magnitude < 1e-4 then
		return CFrame.new()
	end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, from:Dot(to)))
end

-- Bends the elbow and turns the shoulder until the hand is on the ride. Works for every avatar size.
local function reach(joints: { [string]: any }, side: string, chest: CFrame, far: Vector3, near: Vector3)
	local shoulder, elbow, wrist = joints[side .. "Shoulder"], joints[side .. "Elbow"], joints[side .. "Wrist"]
	if not shoulder or not elbow or not wrist then
		return
	end
	local socket, upper = ends(shoulder)
	local hand = ends(wrist).Position
	local target = (chest * socket):PointToObjectSpace(far)
	local closest = (chest * socket):PointToObjectSpace(near)
	local function handAt(angle: number): Vector3
		return (upper:Inverse() * follow(elbow, CFrame.Angles(angle, 0, 0)) * hand)
	end
	-- Short arms take the farthest place they can get to.
	local longest = handAt(0.12).Magnitude
	for step = 1, 10 do
		if target.Magnitude <= longest then
			break
		end
		target = target:Lerp(closest, step / 10)
	end
	-- The more the elbow bends, the closer the hand comes, so halving the range finds the angle.
	local low, high = 0.05, 2.5
	for _ = 1, 10 do
		local middle = (low + high) / 2
		if handAt(middle).Magnitude > target.Magnitude then
			low = middle
		else
			high = middle
		end
	end
	elbow.Transform = CFrame.Angles(low, 0, 0)
	shoulder.Transform = turnBetween(handAt(low), target)
end

-- Runs after the animations and before anything is drawn. Only this player's screen changes.
function Riders.step(delta: number)
	local time = os.clock()
	local eye = (Workspace.CurrentCamera :: Camera).CFrame.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local ride = character and character:FindFirstChild("Ride")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not ride or not root or (root.Position - eye).Magnitude > RIDE_DISTANCE then
			continue
		end
		local rider = riders[character]
		if not rider or rider.ride ~= ride then
			rider = { ride = ride, joints = jointsOf(character), stride = 0, speed = 0, lean = 0 }
			riders[character] = rider
			character.Destroying:Once(function()
				riders[character] = nil
			end)
		end
		local velocity = root.AssemblyLinearVelocity
		local isBoar = character:GetAttribute("Ride") == "boar"
		local pace = if isBoar then Vector3.new(velocity.X, 0, velocity.Z).Magnitude else velocity.Magnitude
		local soft = math.min(1, delta * 8)
		rider.speed += (math.min(1, pace / 24) - rider.speed) * soft
		rider.lean += (math.clamp(root.AssemblyAngularVelocity.Y * 0.3, -1, 1) - rider.lean) * soft
		-- Steps follow the speed, so the legs never slide or jump ahead.
		rider.stride += delta * (4 + 11 * rider.speed) * math.min(1, rider.speed * 4)

		local body = if isBoar
			then boarBody(time, rider)
			else broomBody(time, rider, math.clamp(velocity.Y / 30, -1, 1))
		-- The nose of a broom points up a little, so the hands can get to it.
		local seat = if isBoar then body else body * around(0, -1.1, 0.3, bend(NOSE_UP))
		local move = if isBoar then boarMove(time, rider, seat) else broomMove(time, rider, seat)
		local flap = math.sin(time * (6 + rider.speed * 5)) * 18
		local wave = math.sin(time * 6) * 8
		for _, part in ride:GetChildren() do
			local joint = part:FindFirstChild("Swing") :: Weld?
			if not joint then
				continue
			end
			local home = joint:GetAttribute("Home") :: CFrame
			local change = move(part.Name, home)
			if part.Name == "Wing" then
				change *= around(0, -0.9, home.Z, bend(0, 0, math.sign(home.X) * flap))
			elseif part.Name == "Ribbon" then
				change *= around(0, -1.3, 2.6, bend(wave, wave * 0.8))
			end
			joint.C0 = change * home
		end

		local joints = rider.joints
		-- Old avatars with six parts have no waist, and keep the plain sitting pose.
		if not joints.Root or not joints.Waist then
			continue
		end
		moveBody(joints.Root, body)
		for name, turn in if isBoar then boarPose(rider) else broomPose(time, rider) do
			if joints[name] then
				joints[name].Transform = turn
			end
		end
		local chest = follow(joints.Root, joints.Root.Transform) * follow(joints.Waist, joints.Waist.Transform)
		local far, near = gripsOf(isBoar, rider)
		-- One hand sits a little behind the other.
		local flip, behind = Vector3.new(-1, 1, 1), Vector3.new(0, 0, 0.25)
		reach(joints, "Left", chest, seat * (far * flip + behind), seat * (near * flip))
		-- An item in the right hand keeps that arm.
		if not character:FindFirstChildOfClass("Tool") then
			reach(joints, "Right", chest, seat * far, seat * near)
		end
	end
end

return Riders
