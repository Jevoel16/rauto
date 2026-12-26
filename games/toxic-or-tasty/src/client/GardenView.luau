local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Motion = require(script.Parent.Motion)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

-- Farther ones stand still, which keeps phones fast.
local MOVE_DISTANCE = 70
local MOST_MOVING = 14
local LOOK_DISTANCE = 22
local HEAR_DISTANCE = 60
local LEAF = Color3.fromRGB(116, 168, 86)
local DRY = Color3.fromRGB(158, 130, 98)

type Creature = { model: Model, home: CFrame, phase: number, born: number, yaw: number, plot: Instance? }

local GardenView = {}

local player = Players.LocalPlayer
local creatures: { [Model]: Creature } = {}
local moving: { Creature } = {}
local timers: { [Model]: TextLabel } = {}

-- The player's own plot, once it has streamed in.
function GardenView.plot(): BasePart?
	local gardens = Workspace.Map:FindFirstChild("Gardens")
	return gardens and gardens:FindFirstChild(`Plot{player:GetAttribute("Plot")}`) :: BasePart?
end

-- The first own bed whose prompt says this.
function GardenView.bed(action: string): BasePart?
	local plot = GardenView.plot()
	local things = plot and plot:FindFirstChild("Things")
	for _, soil in if things then things:GetChildren() else {} do
		local prompt = soil:FindFirstChild("Bed") :: ProximityPrompt?
		if prompt and prompt.Enabled and prompt.ActionText == action then
			return soil :: BasePart
		end
	end
	return nil
end

function GardenView.sprout(): BasePart?
	local plot = GardenView.plot()
	local things = plot and plot:FindFirstChild("Things")
	local sprout = things and things:FindFirstChild("Sprout") :: Model?
	return if sprout then sprout.PrimaryPart else nil
end

function GardenView.pad(id: string): BasePart?
	local plot = GardenView.plot()
	local things = plot and plot:FindFirstChild("Things")
	for _, pad in if things then things:GetChildren() else {} do
		if pad:GetAttribute("Pad") == id then
			return pad :: BasePart
		end
	end
	return nil
end

function GardenView.basket(): BasePart?
	local plot = GardenView.plot()
	local fixed = plot and plot:FindFirstChild("Fixed")
	return fixed and fixed:FindFirstChild("Basket") :: BasePart?
end

local function each(tag: string, added: (any) -> (), removed: ((any) -> ())?)
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	if removed then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	end
	for _, thing in CollectionService:GetTagged(tag) do
		task.spawn(added, thing)
	end
end

local function clock(seconds: number): string
	return `{seconds // 60}:{string.format("%02d", seconds % 60)}`
end

local function addTimer(model: Model)
	local stem = (model.PrimaryPart or model:WaitForChild("Stem")) :: BasePart
	-- The stem lies on its side, and so would the offset.
	local holder = Ui.make("Attachment", stem, { CFrame = stem.CFrame.Rotation:Inverse() })
	local board = Ui.make("BillboardGui", holder, {
		Size = UDim2.fromScale(3, 1),
		StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0),
		MaxDistance = 50,
		DistanceLowerLimit = 18,
	})
	timers[model] = Ui.text(board, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0,
	})
end

-- Grows with the time that has passed.
local function growSprouts()
	local now = Workspace:GetServerTimeNow()
	for model, label in timers do
		local seconds = model:GetAttribute("Seconds") :: number
		local left = math.max(0, (model:GetAttribute("WakesAt") :: number) - now)
		label.Text = clock(math.ceil(left))
		local size = 0.25 + 0.6 * (1 - math.clamp(left / seconds, 0, 1))
		-- Resizing a model is slow, so only when it shows.
		local scale = (model:GetAttribute("Full") :: number) * size
		if math.abs(scale - model:GetScale()) > 0.02 then
			model:ScaleTo(scale)
		end
	end
end

local function addCreature(model: Model)
	local home = model:GetPivot()
	local bornAt = model:GetAttribute("BornAt") :: number
	local isNew = Workspace:GetServerTimeNow() - bornAt < 4
	creatures[model] = {
		model = model,
		home = home,
		phase = (home.X * 1.7 + home.Z * 0.9) % 6.28,
		born = if isNew then os.clock() else 0,
		yaw = 0,
		plot = model:FindFirstAncestorOfClass("Folder") and (model.Parent :: Instance).Parent,
	}
	if isNew then
		Motion.puff(home.Position + Vector3.new(0, 1.5, 0), Ui.AMBER, 22)
	end
end

local function chooseMoving()
	local character = player.Character
	local here = if character then character:GetPivot().Position else Vector3.zero
	local near = {}
	for _, creature in creatures do
		if (creature.home.Position - here).Magnitude < MOVE_DISTANCE then
			table.insert(near, creature)
		end
	end
	table.sort(near, function(a, b)
		return (a.home.Position - here).Magnitude < (b.home.Position - here).Magnitude
	end)
	moving = {}
	for index = 1, math.min(#near, MOST_MOVING) do
		moving[index] = near[index]
	end
end

-- Hops around its bed, looks at a player who comes close, and jumps for joy when it has just woken up.
local function moveCreatures(time: number, delta: number)
	local character = player.Character
	local here = if character then character:GetPivot().Position else nil
	local serverTime = Workspace:GetServerTimeNow()
	for _, creature in moving do
		if not creature.model.Parent then
			continue
		end
		local t = time * 0.5 + creature.phase
		local age = time - creature.born
		local hop = math.abs(math.sin(time * 5 + creature.phase)) * 0.35
		if age < 2.5 then
			hop = math.abs(math.sin(age * 6)) * 2.2 * (1 - age / 2.5)
		end
		local lean = hop * 0.12
		local isDancing = creature.plot and (creature.plot:GetAttribute("DancesUntil") or 0) > serverTime
		if isDancing then
			-- Two beats a second, like the music. All of them keep the same time.
			hop = math.abs(math.sin(serverTime * math.pi * 2)) * 0.8
			lean = math.sin(serverTime * math.pi * 2) * 0.3
		end
		-- A small figure eight, so it never leaves the bed.
		local x, z = math.sin(t) * 0.9, math.sin(t * 2) * 0.5
		local turn = math.sin(t * 0.7) * 0.9
		if here and (here - creature.home.Position).Magnitude < LOOK_DISTANCE then
			local place = creature.home:PointToObjectSpace(here)
			turn = math.atan2(-place.X, -place.Z)
		end
		-- The short way around.
		if isDancing then
			turn = serverTime * 3
		end
		local left = (turn - creature.yaw + math.pi) % (math.pi * 2) - math.pi
		creature.yaw += left * math.min(1, delta * 5)
		creature.model:PivotTo(creature.home * CFrame.new(x, hop, z) * CFrame.Angles(0, creature.yaw, lean))
	end
end

-- Other players see the pads but not the prices, and can't use the beds.
local function isMine(thing: Instance): boolean
	local plot = GardenView.plot()
	return plot ~= nil and thing:IsDescendantOf(plot)
end

-- Green means there are enough coins.
function GardenView.showPrices(coins: number)
	for _, thing in CollectionService:GetTagged("GardenPad") do
		local pad = thing :: BasePart
		local price = pad:GetAttribute("Price") :: number?
		local mine = isMine(pad)
		local board = pad:FindFirstChildWhichIsA("BillboardGui", true)
		if board then
			board.Enabled = mine
		end
		pad.Color = if mine and price and coins >= price then LEAF else DRY
	end
end

-- Coins fly up, with how many there were.
function GardenView.collected(coins: number)
	local basket = GardenView.basket()
	if not basket then
		return
	end
	Sounds.play("coins")
	Motion.puff(basket.Position + Vector3.new(0, 1, 0), Ui.AMBER, math.clamp(coins, 8, 40))
	local holder = Ui.make("Attachment", Workspace.Terrain, { WorldPosition = basket.Position + Vector3.new(0, 4, 0) })
	local board = Ui.make("BillboardGui", holder, { Size = UDim2.fromScale(6, 2) })
	Ui.text(board, `+{coins}`, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextScaled = true,
		Font = Ui.TITLE,
		TextColor3 = Ui.AMBER,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local rise = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(board, rise, { StudsOffsetWorldSpace = Vector3.new(0, 4, 0) }):Play()
	task.delay(1.2, holder.Destroy, holder)
end

function GardenView.built()
	local character = player.Character
	Sounds.play("rare")
	if character then
		Motion.puff(character:GetPivot().Position, LEAF, 26)
	end
end

function GardenView.setUp()
	each("BedPrompt", function(prompt: ProximityPrompt)
		if prompt:GetAttribute("Owner") == player.UserId then
			return
		end
		-- Visitors can only water.
		local function show()
			prompt.MaxActivationDistance = if prompt.ActionText == "Water" then 7 else 0
		end
		prompt:GetPropertyChangedSignal("ActionText"):Connect(show)
		show()
	end)
	each("Sprout", addTimer, function(model)
		timers[model] = nil
	end)
	each("Capling", addCreature, function(model)
		creatures[model] = nil
	end)
	task.spawn(function()
		for _, plot in Workspace:WaitForChild("Map"):WaitForChild("Gardens"):GetChildren() do
			plot:GetAttributeChangedSignal("DancesUntil"):Connect(function()
				local character = player.Character
				local isOn = (plot:GetAttribute("DancesUntil") or 0) > Workspace:GetServerTimeNow()
				local place = (plot :: BasePart).Position
				if isOn and character and (character:GetPivot().Position - place).Magnitude < HEAR_DISTANCE then
					Sounds.playDance()
				end
			end)
		end
	end)
	local nextLook = 0
	RunService.PreRender:Connect(function(delta)
		local time = os.clock()
		if time >= nextLook then
			nextLook = time + 0.5
			chooseMoving()
			growSprouts()
		end
		moveCreatures(time, delta)
	end)
end

return GardenView
