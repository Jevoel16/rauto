local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Rides = require(ReplicatedStorage.Shared.Rides)

local WOOD = Color3.fromRGB(110, 78, 56)
local CREAM = Color3.fromRGB(246, 236, 212)
-- The middle of camp, facing the spawn.
local PLACE = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1))
local HUB_HEIGHT = 6.4

local WheelStand = {}

local function part(model: Model, name: string, size: Vector3, at: CFrame, color: Color3): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Anchored = true
	new.Size = size
	new.CFrame = PLACE * at
	new.Color = color
	new.Material = Enum.Material.WoodPlanks
	new.TopSurface = Enum.SurfaceType.Smooth
	new.BottomSurface = Enum.SurfaceType.Smooth
	new.Parent = model
	return new
end

local function write(board: Part, text: string)
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.RichText = true
		label.Font = Enum.Font.Merriweather
		label.TextScaled = true
		label.TextColor3 = CREAM
		label.Text = text
		label.Parent = gui
	end
end

-- The odds stand next to the wheel, in the colours of its slices.
local function oddsText(): string
	local lines = {}
	for _, tier in Rides.TIERS do
		if tier.odds > 0 then
			local color = `rgb({tier.color[1]},{tier.color[2]},{tier.color[3]})`
			table.insert(lines, `<font color="{color}">{tier.name} {tier.odds}%</font>`)
		end
	end
	return table.concat(lines, "<br/>")
end

function WheelStand.build()
	local model = Instance.new("Model")
	model.Name = "Wheel"
	for _, side in { -1, 1 } do
		local leg = CFrame.new(side * 2.2, 3.2, -0.9) * CFrame.Angles(0, 0, math.rad(side * 17))
		part(model, "Leg", Vector3.new(0.7, 7, 0.7), leg, WOOD)
	end
	model.PrimaryPart = part(model, "Base", Vector3.new(7, 0.6, 3), CFrame.new(0, 0.3, -0.4), WOOD)

	local hub = PLACE * CFrame.new(0, HUB_HEIGHT, 0)
	local face = Meshes.place("wheelFace", hub, Vector3.one, nil) :: BasePart?
	if not face then
		-- Without meshes the wheel is a plain disc, and the board still shows the odds.
		local disc = part(model, "Face", Vector3.new(0.6, 9, 9), CFrame.new(), CREAM)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = hub * CFrame.Angles(0, math.pi / 2, 0)
		face = disc
	end
	local wheel = face :: BasePart
	wheel.Name = "Face"
	wheel:SetAttribute("Hub", hub)
	-- Always sent to every player, so nobody misses a spin while the map loads.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	wheel.Parent = model

	local tip = CFrame.new(0, HUB_HEIGHT + 4.5, 0.7) * CFrame.Angles(0, 0, math.pi / 4)
	part(model, "Pointer", Vector3.new(0.9, 0.9, 0.3), tip, Color3.fromRGB(226, 74, 62)).Material =
		Enum.Material.SmoothPlastic
	write(part(model, "Title", Vector3.new(6.4, 1.5, 0.3), CFrame.new(0, HUB_HEIGHT + 6, 0), WOOD), "Ride Wheel")
	part(model, "BoardPost", Vector3.new(0.4, 4, 0.4), CFrame.new(6.6, 2, -0.36), WOOD)
	write(part(model, "Odds", Vector3.new(3.4, 3.6, 0.3), CFrame.new(6.6, 4.4, 0), WOOD), oddsText())

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Spin"
	prompt.ObjectText = "Ride Wheel"
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	model.Parent = Workspace.Map.Camp
end

return WheelStand
