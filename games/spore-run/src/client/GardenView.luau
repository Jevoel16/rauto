local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Plot = require(ReplicatedStorage.Shared.Plot)
local shorten = require(ReplicatedStorage.Shared.shorten)

local Events = require(script.Parent.Events)
local Motion = require(script.Parent.Motion)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

-- Farther ones stand still, which keeps phones fast.
local MOVE_DISTANCE = 70
local MOST_MOVING = 24
local HEAR_DISTANCE = 60
-- The others stay this far from a fight.
local WATCH_FROM = 9
local LEAF = Color3.fromRGB(116, 168, 86)
local DROPS = Color3.fromRGB(120, 200, 255)
local GOLD = Color3.fromRGB(214, 162, 60)
local DRY = Color3.fromRGB(158, 130, 98)

type Creature = {
	model: Model,
	id: number,
	base: CFrame,
	at: Vector3,
	born: number,
	yaw: number,
	plot: BasePart,
	-- How far it stepped away from a fight.
	aside: Vector3,
	names: BillboardGui?,
}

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

-- The first own pot whose prompt says this.
function GardenView.pot(action: string): BasePart?
	local plot = GardenView.plot()
	local things = plot and plot:FindFirstChild("Things")
	for _, soil in if things then things:GetChildren() else {} do
		local prompt = soil:FindFirstChild("Pot") :: ProximityPrompt?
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

local function addTimer(model: Model)
	local stem = (model.PrimaryPart or model:WaitForChild("Stem")) :: BasePart
	-- The stem lies on its side, and so would the offset.
	local holder = Ui.make("Attachment", stem, { CFrame = stem.CFrame.Rotation:Inverse() })
	local board = Ui.make("BillboardGui", holder, {
		Size = UDim2.fromScale(2.4, 0.8),
		StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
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
		local isWaiting = model:GetAttribute("WakesAt") == 0
		label.Text = if isWaiting then "Yard is full" else Events.time(math.ceil(left))
		local size = 0.25 + 0.6 * (1 - math.clamp(left / seconds, 0, 1))
		-- Resizing a model is slow, so only when it shows.
		local scale = (model:GetAttribute("Full") :: number) * size
		if math.abs(scale - model:GetScale()) > 0.02 then
			model:ScaleTo(scale)
		end
	end
end

local function addCreature(model: Model)
	local things = model.Parent
	local plot = things and things.Parent
	local id = model:GetAttribute("Walker")
	if not id or not plot or not plot:IsA("BasePart") then
		return
	end
	local place = model:GetPivot().Position
	local bornAt = model:GetAttribute("BornAt") :: number
	local isNew = Workspace:GetServerTimeNow() - bornAt < 4
	creatures[model] = {
		model = model,
		id = id,
		base = plot.CFrame,
		at = place,
		born = if isNew then os.clock() else 0,
		yaw = 0,
		plot = plot,
		aside = Vector3.zero,
	}
	if isNew then
		Motion.puff(place + Vector3.new(0, 1.5, 0), Ui.AMBER, 22)
	end
end

local function chooseMoving()
	local character = player.Character
	local here = if character then character:GetPivot().Position else Vector3.zero
	local near = {}
	for _, creature in creatures do
		if (creature.at - here).Magnitude < MOVE_DISTANCE then
			table.insert(near, creature)
		end
	end
	table.sort(near, function(a, b)
		return (a.at - here).Magnitude < (b.at - here).Magnitude
	end)
	moving = {}
	for index = 1, math.min(#near, MOST_MOVING) do
		moving[index] = near[index]
	end
end

-- Where the fight in a garden is, if there is one.
local function fightIn(plot: BasePart): Vector3?
	local foes = Workspace:FindFirstChild("Foes")
	for _, foe in if foes then foes:GetChildren() else {} do
		local at = foe:GetAttribute("At") :: Vector3?
		if at and (at - plot.Position).Magnitude < Plot.HALF * 1.6 then
			return at
		end
	end
	return nil
end

-- Walks around the yard, and jumps for joy when it has just left its pot.
local function moveCreatures(time: number, delta: number)
	local serverTime = Workspace:GetServerTimeNow()
	for _, creature in moving do
		if not creature.model.Parent then
			continue
		end
		local age = time - creature.born
		local hop = math.abs(math.sin(time * 5 + creature.id)) * 0.35
		if age < 2.5 then
			hop = math.abs(math.sin(age * 6)) * 2.2 * (1 - age / 2.5)
		end
		local lean = hop * 0.12
		local level = creature.plot:GetAttribute("YardLevel") or 0
		local x, z = Plot.stroll(creature.id, serverTime, level)
		local nextX, nextZ = Plot.stroll(creature.id, serverTime + 0.2, level)
		local turn = math.atan2(-(nextX - x), -(nextZ - z))
		if (creature.plot:GetAttribute("DancesUntil") or 0) > serverTime then
			-- Two beats a second, like the music. All of them keep the same time.
			hop = math.abs(math.sin(serverTime * math.pi * 2)) * 0.8
			lean = math.sin(serverTime * math.pi * 2) * 0.3
			turn = serverTime * 3
		end
		local place = creature.base * CFrame.new(x, 0.1, z)
		local fight = fightIn(creature.plot)
		if fight then
			-- Everyone else steps back, looks on and cheers.
			local way = (place.Position - fight) * Vector3.new(1, 0, 1)
			local away = if way.Magnitude > 0.1 then way.Unit else Vector3.xAxis
			local spot = fight + away * math.max(way.Magnitude, WATCH_FROM)
			place = CFrame.new(spot.X, place.Y, spot.Z) * creature.base.Rotation
			local look = creature.base:VectorToObjectSpace(-away)
			turn = math.atan2(-look.X, -look.Z)
			hop = math.abs(math.sin(time * 8 + creature.id)) * 0.9
		end
		-- Steps aside instead of jumping there.
		creature.aside = creature.aside:Lerp(
			if fight then place.Position - (creature.base * CFrame.new(x, 0.1, z)).Position else Vector3.zero,
			math.min(1, delta * 5)
		)
		-- It can arrive later than the mushroom itself.
		local names = creature.names or creature.model:FindFirstChildWhichIsA("BillboardGui", true)
		creature.names = names
		if names then
			names.Enabled = fight == nil
		end
		-- The short way around.
		local left = (turn - creature.yaw + math.pi) % (math.pi * 2) - math.pi
		creature.yaw += left * math.min(1, delta * 5)
		place = creature.base * CFrame.new(x, 0.1 + hop, z) + creature.aside
		creature.at = place.Position
		creature.model:PivotTo(place * CFrame.Angles(0, creature.yaw, lean))
	end
end

-- Other players see the pads but not the prices, and can't use the pots.
local function isMine(thing: Instance): boolean
	local plot = GardenView.plot()
	return plot ~= nil and thing:IsDescendantOf(plot)
end

-- Green means there are enough coins, gold that nothing is left to buy.
function GardenView.showPrices(coins: number)
	for _, thing in CollectionService:GetTagged("GardenPad") do
		local pad = thing :: BasePart
		local price = pad:GetAttribute("Price") :: number?
		local mine = isMine(pad)
		local board = pad:FindFirstChildWhichIsA("BillboardGui", true)
		if board then
			board.Enabled = mine
		end
		pad.Color = if mine and not price then GOLD elseif mine and price and coins >= price then LEAF else DRY
	end
end

local caps: { [BasePart]: boolean } = {}

-- Big caps turn to glass while they are between the camera and the player.
local function fadeCaps()
	local character, camera = player.Character, Workspace.CurrentCamera
	if not character or not camera then
		return
	end
	local from = camera.CFrame.Position
	local way = character:GetPivot().Position - from
	for cap in caps do
		local toCap = cap.Position - from
		local share = math.clamp(toCap:Dot(way) / math.max(way:Dot(way), 1e-3), 0, 1)
		local isInTheWay = (toCap - way * share).Magnitude < cap.Size.X / 2 + 0.5
		local fade = if isInTheWay then 0.85 else 0
		if cap.LocalTransparencyModifier ~= fade then
			cap.LocalTransparencyModifier = fade
			for _, piece in cap:GetChildren() do
				if piece:IsA("BasePart") then
					piece.LocalTransparencyModifier = fade
				end
			end
		end
	end
end

local fill: Part? = nil
local fillPad: string? = nil
local fillSince = 0

-- A light disc grows on the pad under the player until it buys, so they know it works.
local function fillPads(time: number)
	local plot, character = GardenView.plot(), player.Character
	local standing: BasePart? = nil
	if plot and character then
		local place = plot.CFrame:PointToObjectSpace(character:GetPivot().Position)
		local id = Plot.padAt(place.X, place.Z, function(one)
			local pad = GardenView.pad(one)
			return pad ~= nil and pad:GetAttribute("Price") ~= nil
		end)
		local pad = if id then GardenView.pad(id) else nil
		standing = if pad and pad.Color == LEAF then pad else nil
	end
	local id = if standing then standing:GetAttribute("Pad") :: string else nil
	if id ~= fillPad then
		fillPad, fillSince = id, time
	end
	if not standing then
		if fill then
			fill:Destroy()
			fill = nil
		end
		return
	end
	local disc = fill
		or Ui.make("Part", Workspace, {
			Name = "PadFill",
			Shape = Enum.PartType.Cylinder,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Color = Ui.AMBER,
			Material = Enum.Material.SmoothPlastic,
		})
	fill = disc
	local width = math.max(0.2, math.clamp((time - fillSince) / Plot.STAND_SECONDS, 0, 1) * Plot.PAD_WIDTH)
	disc.Size = Vector3.new(0.34, width, width)
	disc.CFrame = standing.CFrame * CFrame.new(0.05, 0, 0)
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
	Ui.text(board, `+{shorten(coins)}`, {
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
	-- Starts over, for someone who stays to buy the next one.
	fillSince = os.clock() + 0.8
	local character = player.Character
	Sounds.play("rare")
	if character then
		Motion.puff(character:GetPivot().Position, LEAF, 26)
	end
end

-- Drops over a pot that somebody watered, and the music while a garden dances.
local function watchPlot(child: Instance)
	local plot = child :: BasePart
	plot:GetAttributeChangedSignal("Watered"):Connect(function()
		local index = tonumber(string.match(plot:GetAttribute("Watered") or "", "^%d+"))
		local spot = index and Plot.POTS[index]
		if spot then
			local at = plot.CFrame * CFrame.new(spot.x, 2.6, spot.z)
			for delay = 0.3, 1.1, 0.4 do
				task.delay(delay, Motion.puff, at.Position, DROPS, 10)
			end
		end
	end)
	plot:GetAttributeChangedSignal("DancesUntil"):Connect(function()
		local character = player.Character
		local isOn = (plot:GetAttribute("DancesUntil") or 0) > Workspace:GetServerTimeNow()
		if isOn and character and (character:GetPivot().Position - plot.Position).Magnitude < HEAR_DISTANCE then
			Sounds.playDance(plot)
		elseif not isOn then
			Sounds.stopDance(plot)
		end
	end)
end

function GardenView.setUp()
	each("GardenPrompt", function(prompt: ProximityPrompt)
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
	each("BigCap", function(cap)
		caps[cap] = true
	end, function(cap)
		caps[cap] = nil
	end)
	each("Capling", addCreature, function(model)
		creatures[model] = nil
	end)
	task.spawn(function()
		local gardens = Workspace:WaitForChild("Map"):WaitForChild("Gardens")
		-- They arrive one by one, and often after this runs.
		gardens.ChildAdded:Connect(watchPlot)
		for _, plot in gardens:GetChildren() do
			watchPlot(plot)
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
		fillPads(time)
		fadeCaps()
	end)
end

return GardenView
