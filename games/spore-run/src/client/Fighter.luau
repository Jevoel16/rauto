local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moves = require(ReplicatedStorage.Shared.Moves)

local Mallet = require(script.Parent.Mallet)

local BLEND = 0.05
local ARRIVE = 0.25

type State = {
	joints: { [string]: any },
	mallet: Mallet.Mallet?,
	since: number,
	move: Moves.Move?,
	movedAt: number,
	hit: number,
	hitAt: number,
}

-- The moves of everyone who is in a fight, on top of the normal walk.
local Fighter = {}

local states: { [Model]: State } = {}

local function turnOf(angles: Moves.Angles): CFrame
	return CFrame.Angles(math.rad(angles[1] or 0), math.rad(angles[2] or 0), math.rad(angles[3] or 0))
end

function Fighter.start(character: Model)
	if states[character] or not character:FindFirstChild("RightHand") then
		return
	end
	local joints = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			joints[item.Name] = item
		end
	end
	states[character] = {
		joints = joints,
		mallet = Mallet.start(character),
		since = os.clock(),
		move = nil,
		movedAt = 0,
		hit = 0,
		hitAt = 0,
	}
end

function Fighter.stop(character: Model)
	local state = states[character]
	if state then
		states[character] = nil
		if state.mallet then
			Mallet.stop(state.mallet)
		end
	end
end

-- Returns whether it was the last hit of the combo.
function Fighter.swing(character: Model): boolean
	local state = states[character]
	if not state then
		return false
	end
	local now = os.clock()
	state.hit = Moves.nextHit(state.hit, now - state.hitAt)
	state.hitAt, state.movedAt = now, now
	state.move = Moves.MOVES[Moves.COMBO[state.hit]]
	return state.hit == #Moves.COMBO
end

function Fighter.isLastHit(character: Model): boolean
	local state = states[character]
	return state ~= nil and state.hit == #Moves.COMBO
end

-- A swing goes on, so being hit never takes one away.
function Fighter.hurt(character: Model)
	local state = states[character]
	if state and not state.move then
		state.move, state.movedAt = Moves.MOVES.hurt, os.clock()
	end
end

function Fighter.step()
	local now = os.clock()
	for character, state in states do
		if not character.Parent then
			Fighter.stop(character)
			continue
		end
		local arrived = math.min(1, (now - state.since) / ARRIVE)
		for name, angles in Moves.guard(now) do
			local joint = state.joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(turnOf(angles), arrived)
			end
		end
		local move = state.move
		local time = now - state.movedAt
		if move and time >= move.seconds then
			state.move, move = nil, nil
		end
		if state.mallet then
			state.mallet.trail.Enabled = move ~= nil and move ~= Moves.MOVES.hurt
		end
		if not move then
			continue
		end
		local strength = math.min(1, time / BLEND, (move.seconds - time) / (BLEND * 2))
		for name, angles in Moves.at(move, time) do
			local joint = state.joints[name]
			if joint then
				joint.Transform = joint.Transform:Lerp(turnOf(angles), if name == "Root" then 1 else strength)
			end
		end
		local root = state.joints.Root
		if root then
			root.Transform = CFrame.new(0, Moves.lift(move, time), 0) * root.Transform
		end
	end
end

return Fighter
