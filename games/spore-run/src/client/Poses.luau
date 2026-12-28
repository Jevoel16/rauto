local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fighter = require(script.Parent.Fighter)
local Riders = require(script.Parent.Riders)
local WaterCan = require(script.Parent.WaterCan)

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
	drink = {
		seconds = 1.6,
		turn = function(time)
			local tilt = math.min(1, time * 2) * 26
			return { RightShoulder = bend(82 + tilt, 34), RightElbow = bend(92), Neck = bend(tilt) }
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
}
local BLEND = 0.18

type Playing = { pose: Pose, startedAt: number, stopAt: number, joints: { [string]: any }, can: WaterCan.Can? }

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

-- A new pose takes the place of the old one, and its can goes with it.
local function stop(character: Model)
	local state = playing[character]
	if state and state.can then
		WaterCan.stop(state.can)
	end
	playing[character] = nil
end

local function follow(character: Model)
	character:GetAttributeChangedSignal("Pose"):Connect(function()
		-- "pull 3": the number makes the same pose twice in a row a new value.
		local name = string.match(character:GetAttribute("Pose") or "", "^%a+")
		if name == "bonk" then
			-- The player's own swing started when they pressed, without waiting for the server.
			if character ~= Players.LocalPlayer.Character then
				Fighter.swing(character)
			end
			return
		end
		local pose = name and POSES[name]
		local now = os.clock()
		if pose then
			local joints = jointsOf(character)
			stop(character)
			playing[character] = {
				pose = pose,
				startedAt = now,
				stopAt = now + pose.seconds,
				joints = joints,
				can = if name == "water" then WaterCan.start(character) else nil,
			}
		elseif playing[character] then
			playing[character].stopAt = now + BLEND
		end
	end)
end

local function step(delta: number)
	-- Riding comes first, so cheering still shows on top of it.
	Riders.step(delta)
	Fighter.step()
	local now = os.clock()
	for character, state in playing do
		if now >= state.stopAt or not character.Parent then
			stop(character)
			continue
		end
		if state.can then
			WaterCan.move(state.can)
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
	RunService.PreSimulation:Connect(step)
end

return Poses
