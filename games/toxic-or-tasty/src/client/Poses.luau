local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Meals = require(script.Parent.Meals)
local Riders = require(script.Parent.Riders)

type Turn = { [string]: CFrame }
type Pose = { seconds: number, turn: (time: number) -> Turn }

local function bend(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y or 0), math.rad(z or 0))
end

-- Each pose moves joints on top of the normal animation, so it works for every avatar.
local POSES: { [string]: Pose } = {
	pull = {
		seconds = 12,
		turn = function(time)
			local tug = math.sin(time * 16) * 4
			return {
				Waist = bend(-48 + tug),
				Neck = bend(18),
				RightShoulder = bend(62 + tug * 2, 0, 8),
				LeftShoulder = bend(62 - tug * 2, 0, -8),
			}
		end,
	},
	cheer = {
		seconds = 1.3,
		turn = function(time)
			local wave = math.sin(time * 14) * 12
			return {
				RightShoulder = bend(165, 0, 14 + wave),
				LeftShoulder = bend(165, 0, -14 - wave),
				Neck = bend(12),
			}
		end,
	},
	-- Lifts the mushroom up first, so the player sees it, then takes bites.
	eat = {
		seconds = 2.1,
		turn = function(time)
			local chew = math.sin(time * 18) * 6
			local near = math.clamp((time - 0.4) / 0.3, 0, 1)
			local lifted = { shoulder = bend(105, 0, 24), elbow = bend(30), neck = bend(8) }
			return {
				RightShoulder = lifted.shoulder:Lerp(bend(66, 34), near),
				RightElbow = lifted.elbow:Lerp(bend(104 + chew), near),
				Neck = lifted.neck:Lerp(bend(-8 + chew), near),
			}
		end,
	},
	drink = {
		seconds = 1.6,
		turn = function(time)
			local tilt = math.min(1, time * 2) * 26
			return { RightShoulder = bend(82 + tilt, 34), RightElbow = bend(92), Neck = bend(tilt) }
		end,
	},
	bonk = {
		seconds = 0.35,
		turn = function(time)
			local swing = math.clamp(time / 0.16, 0, 1)
			return { RightShoulder = bend(170 - swing * 120, 0, 8), RightElbow = bend(20), Waist = bend(8 - swing * 26) }
		end,
	},
	water = {
		seconds = 1.4,
		turn = function(time)
			local shake = math.sin(time * 16) * 5
			return { Waist = bend(-12), RightShoulder = bend(78 + shake, 0, 6), RightElbow = bend(18) }
		end,
	},
	dance = {
		seconds = 8,
		turn = function(time)
			local beat = time * math.pi * 2
			local swing = math.sin(beat)
			return {
				Waist = bend(0, swing * 16, swing * 8),
				Neck = bend(math.abs(swing) * 10),
				RightShoulder = bend(110 + swing * 45, 0, 14),
				LeftShoulder = bend(110 - swing * 45, 0, -14),
				RightElbow = bend(40),
				LeftElbow = bend(40),
			}
		end,
	},
	stir = {
		-- Until the brew is done, which sends the next pose.
		seconds = 60,
		turn = function(time)
			local x, y = math.sin(time * 6) * 20, math.cos(time * 6) * 24
			return {
				Waist = bend(-14, y * 0.4),
				RightShoulder = bend(72 + x, y),
				LeftShoulder = bend(72 + x, y),
			}
		end,
	},
	sick = {
		seconds = 1.9,
		turn = function()
			return {
				Waist = bend(-34),
				Neck = bend(-18),
				RightShoulder = bend(34, 40),
				RightElbow = bend(84),
				LeftShoulder = bend(34, -40),
				LeftElbow = bend(84),
			}
		end,
	},
}
local BLEND = 0.18

type Playing = { pose: Pose, startedAt: number, stopAt: number, joints: { [string]: any } }

local Poses = {}

local playing: { [Model]: Playing } = {}

local function jointsOf(character: Model): { [string]: any }
	local joints = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			joints[item.Name] = item
		end
	end
	return joints
end

local function follow(character: Model)
	character:GetAttributeChangedSignal("Pose"):Connect(function()
		-- "eat 3": the number makes the same pose twice in a row a new value.
		local name = string.match(character:GetAttribute("Pose") or "", "^%a+")
		local pose = name and POSES[name]
		local now = os.clock()
		if pose then
			local joints = jointsOf(character)
			playing[character] = { pose = pose, startedAt = now, stopAt = now + pose.seconds, joints = joints }
			if name == "eat" then
				Meals.start(character)
			end
		elseif playing[character] then
			playing[character].stopAt = now + BLEND
		end
	end)
end

local function step(delta: number)
	-- Riding comes first, so eating or cheering still shows on top of it.
	Riders.step(delta)
	local now = os.clock()
	for character, state in playing do
		if now >= state.stopAt or not character.Parent then
			playing[character] = nil
			continue
		end
		local strength = math.min(1, (now - state.startedAt) / BLEND, (state.stopAt - now) / BLEND)
		for name, turn in state.pose.turn(now - state.startedAt) do
			local joint = state.joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(turn, strength)
			end
		end
	end
end

function Poses.setUp()
	local function join(player: Player)
		player.CharacterAdded:Connect(follow)
		if player.Character then
			follow(player.Character)
		end
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	Meals.setUp()
	RunService.PreSimulation:Connect(step)
end

return Poses
