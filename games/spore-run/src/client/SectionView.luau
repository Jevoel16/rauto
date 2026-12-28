local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Path = require(ReplicatedStorage.Shared.Path)

local Motion = require(script.Parent.Motion)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

-- What a section does on the player's own screen, and the signs at the top: its debuff, and RUN.
local SectionView = {}

local CHANGE = TweenInfo.new(1.2)
-- How long the big name stays.
local NAME_SECONDS = 3
-- Left and right trade places for a part of every few seconds.
local DIZZY = { every = 7, seconds = 3 }
local LOOKS = { "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient", "ClockTime", "FogEnd", "FogColor" }
-- The light in each secret world.
local WORLDS: { [string]: { [string]: any } } = {
	SnowGlade = {
		ClockTime = 9,
		Brightness = 2.2,
		FogEnd = 460,
		FogColor = Color3.fromRGB(206, 222, 238),
	},
	EmberHollow = {
		ClockTime = 16.4,
		Brightness = 3,
		Ambient = Color3.fromRGB(190, 130, 112),
		OutdoorAmbient = Color3.fromRGB(214, 146, 122),
		FogEnd = 460,
		FogColor = Color3.fromRGB(206, 112, 78),
	},
	MoonGarden = {
		ClockTime = 0,
		Brightness = 1.6,
		Ambient = Color3.fromRGB(110, 102, 170),
		OutdoorAmbient = Color3.fromRGB(130, 124, 200),
		FogEnd = 400,
		FogColor = Color3.fromRGB(52, 46, 108),
	},
}
local function rgb(red: number, green: number, blue: number): Color3
	return Color3.fromRGB(red, green, blue)
end
-- lift: studs a second faster every second, up or down.
local CLOUDS: { [Path.Effect]: { color: Color3, shine: number, lift: number } } = {
	sticky = { color = rgb(112, 92, 60), shine = 0, lift = -16 },
	hazy = { color = rgb(206, 184, 236), shine = 0.2, lift = 2 },
	chilled = { color = rgb(226, 244, 255), shine = 0.6, lift = -5 },
	windy = { color = rgb(238, 230, 196), shine = 0.1, lift = 3 },
	dizzy = { color = rgb(255, 214, 92), shine = 0.7, lift = 1 },
	scorched = { color = rgb(255, 140, 60), shine = 0.9, lift = 8 },
	moonsick = { color = rgb(140, 156, 255), shine = 0.8, lift = 1 },
}
-- How far players can see in the haze, with no protection and with all of it.
local FOG_NEAR, FOG_FAR = 48, 170

local player = Players.LocalPlayer
local chip: Frame
local chipName: TextLabel
local chipText: TextLabel
local run: Frame
local runText: TextLabel
local edges: Frame
local normal: { [string]: any } = {}
local atmosphere: Atmosphere?
local lamp: PointLight? = nil
local cloud: ParticleEmitter? = nil
local shown: number? = nil
local world: string? = nil
local shownAt = 0
local controls: any = nil

local function section(): Path.Section?
	local character = player.Character
	local index = character and character:GetAttribute("Section")
	return if index then Path.SECTIONS[index :: number] else nil
end

local function strength(): number
	local character = player.Character
	return (character and character:GetAttribute("Debuff") :: number?) or 1
end

-- Whether a gust or a dizzy spell is on right now. Protection makes them shorter.
local function isOn(beat: { every: number, seconds: number }): boolean
	return (os.clock() - shownAt) % beat.every > beat.every - beat.seconds * strength()
end

local function setLight(effect: Path.Effect?)
	local goal = table.clone(normal)
	if effect == "moonsick" then
		local power = strength()
		goal.ClockTime = 0
		goal.Brightness = normal.Brightness * (1 - 0.8 * power)
		goal.Ambient = (normal.Ambient :: Color3):Lerp(Color3.fromRGB(16, 18, 40), power)
		goal.OutdoorAmbient = (normal.OutdoorAmbient :: Color3):Lerp(Color3.fromRGB(16, 18, 40), power)
		goal.ExposureCompensation = -0.5 * power
	elseif effect == "hazy" then
		goal.FogEnd = FOG_FAR + (FOG_NEAR - FOG_FAR) * strength()
	elseif world then
		for name, value in WORLDS[world] do
			goal[name] = value
		end
	end
	TweenService:Create(Lighting, CHANGE, goal):Play()
	-- Plain fog only shows without an atmosphere.
	if atmosphere then
		atmosphere.Parent = if effect == "hazy" or world then nil else Lighting
	end
	if lamp then
		lamp:Destroy()
		lamp = nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if (effect == "moonsick" or world == "MoonGarden") and root then
		lamp = Ui.make("PointLight", root, {
			Color = Color3.fromRGB(190, 206, 255),
			Brightness = 1.6,
			Range = 26,
		})
	end
end

-- Mud, frost, sparks or dust around the feet, so a debuff also shows on the player.
local function addCloud(now: Path.Section?)
	if cloud then
		cloud:Destroy()
		cloud = nil
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not now or not root then
		return
	end
	local look = CLOUDS[now.effect]
	cloud = Ui.make("ParticleEmitter", root, {
		Name = "Debuff",
		Color = ColorSequence.new(look.color),
		LightEmission = look.shine,
		Size = NumberSequence.new(0.55, 0),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, look.lift, 0),
		Rate = 26,
	})
end

local function enter(now: Path.Section?)
	shownAt = os.clock()
	addCloud(now)
	setLight(if now then now.effect else nil)
	chip.Visible = now ~= nil
	if now then
		chipName.Text = now.name
		Ui.pop(chip, 0.8)
	end
end

-- What the section leaves of the player's speed, such as "speed 63 down to 47".
local function slowed(speed: number): string
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return `speed {speed} down to {if humanoid then math.round(humanoid.WalkSpeed) else speed}`
end

local function drawChip(now: Path.Section, speed: number)
	local isNew = os.clock() - shownAt < NAME_SECONDS
	chipName.TextSize = if isNew then 26 else 18
	if now.effect == "dizzy" and isOn(DIZZY) then
		chipText.Text, chipText.TextColor3 = "Left and right are swapped!", Ui.RED
	elseif now.effect == "windy" and isOn(Path.GUST) then
		chipText.Text, chipText.TextColor3 = "Gust!", Ui.RED
	elseif speed < now.speed then
		chipText.Text, chipText.TextColor3 = `{now.debuff}: {slowed(speed)}. You need {now.speed} here.`, Ui.RED
	else
		chipText.Text, chipText.TextColor3 = if isNew then now.about else `{now.debuff}: {slowed(speed)}`, Ui.AMBER
	end
end

-- Pushed over by a keeper: the player flies back and lies down for a moment.
function SectionView.knock(from: Vector3, seconds: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local away = (root.Position - from) * Vector3.new(1, 0, 1)
	local way = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
	Motion.puff(root.Position, Ui.CREAM, 30)
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = way * 36 + Vector3.new(0, 34, 0)
	root.AssemblyAngularVelocity = way:Cross(Vector3.yAxis) * -9
	task.delay(seconds, function()
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

-- The secret world the player is in, or nil.
function SectionView.setWorld(id: string?)
	if id ~= world then
		world = id
		setLight(nil)
	end
end

function SectionView.isChased(): boolean
	return player:GetAttribute("ChasedIn") ~= nil
end

local function addSigns(gui: ScreenGui)
	chip = Ui.make("Frame", gui, {
		Name = "Section",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Ui.PANEL,
		BackgroundTransparency = 0.1,
		Visible = false,
	})
	Ui.corner(chip, 10)
	Ui.pad(chip, 18, 6)
	Ui.edge(chip, 2)
	Ui.list(chip, 0).HorizontalAlignment = Enum.HorizontalAlignment.Center
	local function line(order: number): TextLabel
		return Ui.text(chip, "", {
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.new(),
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
	chipName, chipText = line(1), line(2)
	chipName.Font = Ui.TITLE

	run = Ui.make("Frame", gui, {
		Name = "Run",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 74),
		Size = UDim2.fromOffset(236, 60),
		BackgroundColor3 = Color3.fromRGB(150, 22, 36),
		Visible = false,
	})
	Ui.corner(run, 14)
	Ui.edge(run, 3).Color = Color3.fromRGB(255, 84, 84)
	runText = Ui.text(run, "RUN!", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		Font = Ui.TITLE,
		TextSize = 42,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Ui.outline(runText, 2.5)
	-- Red along the left and right side of the whole screen, also behind the top bar.
	local back = Ui.make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "Danger",
		DisplayOrder = 1,
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
	})
	edges = Ui.make("Frame", back, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(220, 30, 40),
		BorderSizePixel = 0,
		Active = false,
		Visible = false,
	})
	Ui.make("UIGradient", edges, {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.14, 1),
			NumberSequenceKeypoint.new(0.86, 1),
			NumberSequenceKeypoint.new(1, 0.55),
		}),
	})
end

-- Roblox's own movement, with left and right swapped. Runs right after it.
local function swapSteering()
	local now = section()
	if not now or now.effect ~= "dizzy" or not isOn(DIZZY) or not controls then
		return
	end
	local move = controls:GetMoveVector()
	player:Move(Vector3.new(-move.X, move.Y, move.Z), true)
end

-- The floor carries the player like a belt. Moving the player instead would stop their feet.
local function blow(delta: number)
	local now = section()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local isGust = now ~= nil and now.effect == "windy" and isOn(Path.GUST)
	local push = if isGust then Vector3.new(0, 0, -Path.WIND * strength()) else Vector3.zero
	local sections = Workspace.Map:FindFirstChild("Sections")
	local folder = sections and sections:FindFirstChild("GustyGap")
	local floor = folder and folder:FindFirstChild("Floor") :: BasePart?
	if floor and floor.AssemblyLinearVelocity ~= push then
		floor.AssemblyLinearVelocity = push
	end
	-- A broom doesn't touch the floor.
	if isGust and root and humanoid and humanoid.PlatformStand then
		root.CFrame += push * delta
	end
end

function SectionView.setUp(gui: ScreenGui)
	for _, name in LOOKS do
		normal[name] = (Lighting :: any)[name]
	end
	atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	Lighting.FogColor = Color3.fromRGB(206, 188, 232)
	Lighting.FogStart = 0
	Lighting.FogEnd = 1_200
	normal.FogEnd, normal.FogColor = 1_200, Lighting.FogColor
	addSigns(gui)
	task.spawn(function()
		local scripts = player:WaitForChild("PlayerScripts")
		controls = require(scripts:WaitForChild("PlayerModule") :: any):GetControls()
	end)
	RunService:BindToRenderStep("Dizzy", Enum.RenderPriority.Input.Value + 1, swapSteering)
	RunService.PreSimulation:Connect(blow)
	player:GetAttributeChangedSignal("ChasedIn"):Connect(function()
		local isChased = SectionView.isChased()
		run.Visible, edges.Visible = isChased, isChased
		if isChased then
			Sounds.play("run")
			Ui.pop(run, 0.6)
		end
	end)
end

-- Called often. A page or a small screen can take its place.
function SectionView.refresh(speed: number, mayShow: boolean, isSmall: boolean)
	local now = section()
	local index = if now then table.find(Path.SECTIONS, now) else nil
	if index ~= shown then
		shown = index
		enter(now)
	end
	if now then
		drawChip(now, speed)
	end
	chip.Visible = now ~= nil and mayShow
	-- On a phone the path behind it matters more than its size.
	run.Size = UDim2.fromOffset(if isSmall then 150 else 236, if isSmall then 40 else 60)
	runText.TextSize = if isSmall then 28 else 42
	run.Position = UDim2.new(0.5, 0, 0, if world then 158 elseif isSmall then 62 else 74)
end

return SectionView
