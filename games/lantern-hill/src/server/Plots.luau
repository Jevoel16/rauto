local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Builds = require(ReplicatedStorage.Shared.Builds)
local shorten = require(ReplicatedStorage.Shared.shorten)

export type Plot = {
	owner: Player?,
	spawn: BasePart,
	collector: BasePart,
	padFolder: Instance,
	buildFolder: Instance,
	pads: { BasePart },
	builds: { Instance },
}

local Plots = {}

local plots: { Plot } = {}

local function find(parent: Instance, name: string): any
	local child = parent:FindFirstChild(name)
	assert(child, `The map is missing {parent:GetFullName()}.{name}. The layout is in brief.md.`)
	return child
end

local function addSign(pad: BasePart, build: Builds.Build)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(8, 2.5)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	sign.MaxDistance = 80

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 226, 168)
	label.TextStrokeTransparency = 0.4
	label.Text = `{build.name}\n{if build.price == 0 then "Free" else `{shorten(build.price)} coins`}`
	label.Parent = sign

	sign.Parent = pad
end

local function onOwnerTouch(plot: Plot, part: BasePart, action: (Player) -> ())
	part.Touched:Connect(function(hit)
		local player = hit.Parent and Players:GetPlayerFromCharacter(hit.Parent)
		if player and player == plot.owner then
			action(player)
		end
	end)
end

function Plots.setUp(onBuy: (Player) -> (), onCollect: (Player) -> ())
	for _, model in find(find(Workspace, "Map"), "Plots"):GetChildren() do
		local plot: Plot = {
			owner = nil,
			spawn = find(model, "Spawn"),
			collector = find(model, "Collector"),
			padFolder = find(model, "Pads"),
			buildFolder = find(model, "Builds"),
			pads = {},
			builds = {},
		}
		for index, build in Builds do
			plot.pads[index] = find(plot.padFolder, build.id)
			plot.builds[index] = find(plot.buildFolder, build.id)
			addSign(plot.pads[index], build)
			onOwnerTouch(plot, plot.pads[index], onBuy)
		end
		onOwnerTouch(plot, plot.collector, onCollect)
		Plots.clear(plot)
		table.insert(plots, plot)
	end
end

function Plots.claim(player: Player): Plot?
	for _, plot in plots do
		if not plot.owner then
			plot.owner = player
			return plot
		end
	end
	return nil
end

function Plots.show(plot: Plot, built: number)
	for index in Builds do
		plot.builds[index].Parent = if index <= built then plot.buildFolder else nil
		plot.pads[index].Parent = if index == built + 1 then plot.padFolder else nil
	end
end

function Plots.clear(plot: Plot)
	plot.owner = nil
	for index in Builds do
		plot.builds[index].Parent = nil
		plot.pads[index].Parent = nil
	end
end

return Plots
