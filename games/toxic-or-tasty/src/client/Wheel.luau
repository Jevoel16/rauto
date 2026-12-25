local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Rides = require(ReplicatedStorage.Shared.Rides)

local Sounds = require(script.Parent.Sounds)

local TURNS = 6
local PEGS = 20
local HEARING_DISTANCE = 90
local FULL = math.pi * 2

local Wheel = {}

local angle = Instance.new("NumberValue")

local function findFace(): BasePart?
	local camp = Workspace.Map:FindFirstChild("Camp")
	local stand = camp and camp:FindFirstChild("Wheel")
	return stand and stand:FindFirstChild("Face") :: BasePart?
end

-- Turns the wheel until the winning slice is under the pointer. "landing" goes from 0 to 1 around it.
function Wheel.spin(landing: number)
	local face = findFace()
	if not face then
		return
	end
	local hub = face:GetAttribute("Hub") :: CFrame
	local rest = hub:ToObjectSpace(face.CFrame) * CFrame.new()
	-- Undo the turn it already has, to get its place at angle 0.
	local base = CFrame.Angles(0, 0, -angle.Value) * rest
	local isHeard = ((Workspace.CurrentCamera :: Camera).CFrame.Position - hub.Position).Magnitude < HEARING_DISTANCE
	-- Slices run clockwise from the right, and the pointer is at the top.
	local goal = math.pi / 2 + landing * FULL
	local start = angle.Value % FULL
	angle.Value = start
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
	end)
	tween:Play()
end

return Wheel
