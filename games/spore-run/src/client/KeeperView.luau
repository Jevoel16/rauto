local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Capling = require(ReplicatedStorage.Shared.Capling)
local Keeper = require(ReplicatedStorage.Shared.Keeper)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)

local Ui = require(script.Parent.Ui)

-- Farther ones stand still, which keeps phones fast.
local MOVE_DISTANCE = 320

type View = {
	marker: Instance,
	onHills: boolean,
	model: Model,
	at: Vector3,
	yaw: number,
	words: TextLabel,
	drawn: Vector3,
}

-- Draws the keepers. The server only says where each one is and what it does.
local KeeperView = {}

local player = Players.LocalPlayer
local views: { View } = {}

local function add(marker: Instance)
	local scale = marker:GetAttribute("Scale") :: number
	local at = marker:GetAttribute("At") :: Vector3
	local model =
		Capling.build(marker:GetAttribute("Kind") :: number, MushroomModel.PORTRAIT_LOOKS, "angry", CFrame.new())
	model.Name = "Keeper"
	model:ScaleTo(scale)
	model:PivotTo(CFrame.new(at))
	model.Parent = Workspace
	local stem = model.PrimaryPart :: BasePart
	local holder = Ui.make("Attachment", stem, { CFrame = stem.CFrame.Rotation:Inverse() })
	local board = Ui.make("BillboardGui", holder, {
		Size = UDim2.fromScale(12, 3.4),
		StudsOffsetWorldSpace = Vector3.new(0, 4.2 * scale, 0),
		MaxDistance = 260,
	})
	local words = Ui.text(board, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		Font = Ui.TITLE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Ui.outline(words, 2)
	table.insert(views, {
		marker = marker,
		onHills = marker:GetAttribute("OnHills") == true,
		model = model,
		at = at,
		yaw = math.pi,
		words = words,
		drawn = at,
	})
end

local WORDS: { [Keeper.Status]: string } =
	{ sleeping = "Zzz", waking = "!", chasing = "!!", sprinting = "!!!", returning = "Hmpf" }

local onTerrain = RaycastParams.new()
onTerrain.FilterType = Enum.RaycastFilterType.Include
onTerrain.FilterDescendantsInstances = { Workspace.Terrain }

-- The path is flat. In a secret world the boss walks over the hills.
local function groundUnder(view: View): Vector3
	if view.onHills then
		local hit = Workspace:Raycast(view.at + Vector3.new(0, 150, 0), Vector3.new(0, -300, 0), onTerrain)
		return if hit then hit.Position else view.at
	end
	return view.at
end

local function remove(marker: Instance)
	for index, view in views do
		if view.marker == marker then
			view.model:Destroy()
			table.remove(views, index)
			return
		end
	end
end

local function move(view: View, time: number, delta: number, here: Vector3)
	local goal = view.marker:GetAttribute("At") :: Vector3
	local status = view.marker:GetAttribute("Status") :: Keeper.Status
	local before = view.at
	view.at = view.at:Lerp(goal, math.min(1, delta * 12))
	view.words.Text = WORDS[status]
	view.words.TextColor3 = if status == "sleeping" or status == "returning" then Ui.CREAM else Ui.RED
	if (view.at - here).Magnitude > MOVE_DISTANCE then
		-- No hops from far away, but it still has to be where it really is. The last picture would stay behind.
		if (view.at - view.drawn).Magnitude > 0.5 then
			view.drawn, view.yaw = view.at, math.pi
			view.model:PivotTo(CFrame.new(view.at) * CFrame.Angles(0, math.pi, 0))
		end
		return
	end
	view.drawn = view.at
	local way = goal - before
	-- Asleep it looks toward home, so its face is what players see first.
	local turn = if status ~= "sleeping" and way.Magnitude > 0.2
		then math.atan2(-way.X, -way.Z)
		elseif status == "sleeping" then math.pi
		else view.yaw
	local left = (turn - view.yaw + math.pi) % (math.pi * 2) - math.pi
	view.yaw += left * math.min(1, delta * 8)
	local hop, lean, shake = 0, 0, 0
	if status == "sleeping" then
		-- Leans back and breathes.
		lean = 0.22 + math.sin(time * 1.4) * 0.05
	elseif status == "waking" then
		shake = math.sin(time * 45) * 0.12
	else
		hop = math.abs(math.sin(time * 9)) * 2.4
		lean = -0.16
		shake = math.sin(time * 9) * 0.12
	end
	local place = CFrame.new(groundUnder(view) + Vector3.new(0, hop, 0)) * CFrame.Angles(0, view.yaw, 0)
	view.model:PivotTo(place * CFrame.Angles(lean, 0, shake))
end

function KeeperView.setUp()
	task.spawn(function()
		Meshes.wait()
		local folder = Workspace:WaitForChild("Keepers")
		folder.ChildAdded:Connect(add)
		folder.ChildRemoved:Connect(remove)
		for _, marker in folder:GetChildren() do
			add(marker)
		end
	end)
	RunService.PreRender:Connect(function(delta)
		local character = player.Character
		local here = if character then character:GetPivot().Position else Vector3.zero
		local time = os.clock()
		for _, view in views do
			move(view, time, delta, here)
		end
	end)
end

return KeeperView
