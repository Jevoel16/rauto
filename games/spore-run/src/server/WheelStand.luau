local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Chests = require(ReplicatedStorage.Shared.Chests)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Rides = require(ReplicatedStorage.Shared.Rides)

local WOOD = Color3.fromRGB(122, 86, 60)
local DARK_WOOD = Color3.fromRGB(58, 42, 34)
local CREAM = Color3.fromRGB(246, 236, 212)
local MOSS = Color3.fromRGB(122, 168, 90)
-- Next to the path, facing the spawn.
local PLACE = CFrame.new(-46, 0, 176) * CFrame.Angles(0, math.rad(155), 0)
local HUB_HEIGHT = 6.4

local WheelStand = {}

local function add(model: Model, name: string, design: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local part = Meshes.piece(design, PLACE * at, scale, color)
	part.Name = name
	part.Parent = model
	return part
end

-- The words float just in front of the wood, because a mesh has no flat side to print on.
local function write(model: Model, text: string, at: CFrame, width: number, height: number)
	local page = Instance.new("Part")
	page.Name = "Words"
	page.Anchored = true
	page.CanCollide = false
	page.CanTouch = false
	page.CanQuery = false
	page.CastShadow = false
	page.Transparency = 1
	page.Size = Vector3.new(width, height, 0.05)
	page.CFrame = PLACE * at
	page.Parent = model
	local gui = Instance.new("SurfaceGui")
	-- The stand's front is the part's back.
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = page
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = CREAM
	label.Text = text
	label.Parent = gui
end

-- The odds stand next to the wheel, in the colours of its slices.
local function oddsText(): string
	local lines = {}
	for index, chest in Chests do
		local color = `rgb({chest.color[1]},{chest.color[2]},{chest.color[3]})`
		table.insert(lines, `<font color="{color}">{chest.name} {Rides.chestChance(index)}</font>`)
	end
	return table.concat(lines, "<br/>")
end

local function hangLantern(model: Model, at: CFrame)
	local lamp = add(model, "Lantern", "lantern", at, Vector3.one * 0.7)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 206, 128)
	light.Brightness = 0.5
	light.Range = 12
	light.Parent = lamp
end

function WheelStand.build()
	local model = Instance.new("Model")
	model.Name = "Wheel"
	-- Always sent to every player, so nobody misses a spin while the map loads.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Transparency = 1
	base.Size = Vector3.new(7, 3, 2)
	base.CFrame = PLACE * CFrame.new(0, 1.5, -0.9)
	base.Parent = model
	model.PrimaryPart = base

	for _, side in { -1, 1 } do
		local leg = CFrame.new(side * 2.5, 3.1, -0.9) * CFrame.Angles(0, 0, math.rad(side * 17))
		add(model, "Leg", "log", leg, Vector3.new(0.9, 7.4, 0.9))
		add(model, "Post", "log", CFrame.new(side * 2.6, 9, -0.9), Vector3.new(0.7, 8.4, 0.7))
		add(model, "Bush", "bush", CFrame.new(side * 3.7, 0, -1), Vector3.one * 0.75, MOSS)
		hangLantern(model, CFrame.new(side * 4.1, HUB_HEIGHT + 3.9, -0.6))
		add(
			model,
			"Arm",
			"log",
			CFrame.new(side * 3.4, HUB_HEIGHT + 5.7, -0.8) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(0.35, 2.4, 0.35)
		)
	end
	add(model, "Beam", "log", CFrame.new(0, 0.5, -0.9) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(1, 7, 1))
	for _, toadstool in { { -2.2, 0.75 }, { 1.6, 0.6 }, { 2.4, 0.45 } } do
		local at = CFrame.new(toadstool[1], 0, 0.5)
		local size = Vector3.one * toadstool[2] * 0.6
		add(model, "Toadstool", "stem", at, size, CREAM)
		add(model, "Toadstool", "capRound", at, size, Color3.fromRGB(206, 84, 72))
	end

	local hub = PLACE * CFrame.new(0, HUB_HEIGHT, 0)
	local face = Meshes.place("wheelFace", hub, Vector3.one, nil) :: BasePart?
	if not face then
		-- Without meshes the wheel is a plain disc, and the board still shows the odds.
		local disc = Instance.new("Part")
		disc.Anchored = true
		disc.Shape = Enum.PartType.Cylinder
		disc.Size = Vector3.new(0.6, 9, 9)
		disc.Color = CREAM
		disc.CFrame = hub * CFrame.Angles(0, math.pi / 2, 0)
		face = disc
	end
	local wheel = face :: BasePart
	wheel.Name = "Face"
	wheel:SetAttribute("Hub", hub)
	wheel.Parent = model

	local tip = CFrame.new(0, HUB_HEIGHT + 4.3, 0.75) * CFrame.Angles(math.pi, 0, 0)
	add(model, "Pointer", "cone", tip, Vector3.new(1, 1.5, 0.7), Color3.fromRGB(226, 84, 68))

	add(model, "Title", "signBoard", CFrame.new(0, HUB_HEIGHT + 6, -0.1), Vector3.new(6.8, 1.9, 0.4), WOOD)
	write(model, "Ride Wheel", CFrame.new(0, HUB_HEIGHT + 6, 0.16), 5.8, 1.3)
	add(model, "Moss", "puff", CFrame.new(-2.5, HUB_HEIGHT + 7, -0.1), Vector3.new(2, 0.7, 0.9), MOSS)

	add(model, "BoardPost", "log", CFrame.new(7.2, 2, -0.5), Vector3.new(0.6, 4.4, 0.6))
	add(model, "Odds", "signBoard", CFrame.new(7.2, 4.6, 0), Vector3.new(4.4, 4.8, 0.4), DARK_WOOD)
	write(model, oddsText(), CFrame.new(7.2, 4.6, 0.26), 3.7, 4.1)
	add(model, "Moss", "puff", CFrame.new(8.4, 7, 0), Vector3.new(1.8, 0.6, 0.9), MOSS)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Spin"
	prompt.ObjectText = "Ride Wheel"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	model.Parent = Workspace.Map.Camp
end

return WheelStand
