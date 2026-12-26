local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Fight = require(ReplicatedStorage.Shared.Fight)

local Motion = require(script.Parent.Motion)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
-- A little longer than the server allows, so no press is wasted.
local PRESS_GAP = Fight.BONK_GAP + 0.03

type Foe = { model: Model, at: Vector3, yaw: number, ring: BasePart, health: number, hitAt: number, fill: Frame }

-- Every screen draws every fight. Only the player in it gets the bars and the button.
local FightView = {}

local player = Players.LocalPlayer
local foes: { [Model]: Foe } = {}
local frame: Frame
local mine: { fill: Frame, words: TextLabel }
local theirs: { fill: Frame, words: TextLabel }
local button: TextButton
local context: InputContext
local flash: Frame
local lastHealth = 0
local bonkedAt = 0

local function addBar(parent: Instance, order: number, color: Color3): { fill: Frame, words: TextLabel }
	local back = Ui.make("Frame", parent, {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundColor3 = Ui.MOSS,
	})
	Ui.corner(back, 6)
	local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 })
	Ui.corner(fill, 6)
	local words = Ui.text(back, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.2,
		ZIndex = 2,
	})
	return { fill = fill, words = words }
end

local function myFoe(): Foe?
	for _, foe in foes do
		if foe.model:GetAttribute("Rival") == player.UserId then
			return foe
		end
	end
	return nil
end

local function bonk()
	local now = os.clock()
	if now - bonkedAt >= PRESS_GAP and myFoe() then
		bonkedAt = now
		Ui.pop(button, 0.85)
		Act:FireServer("bonk")
	end
end

function FightView.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Fight",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.WOOD,
		Visible = false,
		ZIndex = 3,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(400, math.huge) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 12, 10)
	Ui.skin(frame, "board", 3)
	Ui.list(frame, 6)
	theirs = addBar(frame, 1, Ui.RED)
	mine = addBar(frame, 2, Color3.fromRGB(112, 176, 84))
	button = Ui.make("TextButton", gui, {
		Name = "Bonk",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(104, 104),
		BackgroundColor3 = Ui.AMBER,
		Font = Ui.TITLE,
		Text = "Bonk!",
		TextColor3 = Ui.MOSS,
		TextSize = 26,
		Visible = false,
		ZIndex = 3,
	})
	Ui.corner(button, 52)
	Ui.make("UIStroke", button, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Ui.WOOD_EDGE,
		Thickness = 4,
	})
	flash = Ui.make("Frame", gui, {
		Name = "Hurt",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.RED,
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 1,
	})
	context = Ui.make("InputContext", gui, { Name = "FightInput", Enabled = false, Priority = 3_000, Sink = true })
	local action = Ui.make("InputAction", context, { Name = "Bonk" })
	Ui.make("InputBinding", action, { KeyCode = Enum.KeyCode.E })
	Ui.make("InputBinding", action, { KeyCode = Enum.KeyCode.ButtonX })
	Ui.make("InputBinding", action, { UIButton = button })
	action.Pressed:Connect(bonk)

	local function add(model: Model)
		local ring = Ui.make("Part", Workspace, {
			Name = "StompRing",
			Shape = Enum.PartType.Cylinder,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Color = Ui.RED,
			Material = Enum.Material.Neon,
			Size = Vector3.new(0.15, Fight.RING * 2, Fight.RING * 2),
			Transparency = 1,
		})
		local stem = (model.PrimaryPart or model:WaitForChild("Stem")) :: BasePart
		-- The stem lies on its side, and so would the offset.
		local holder = Ui.make("Attachment", stem, { CFrame = stem.CFrame.Rotation:Inverse() })
		local board = Ui.make("BillboardGui", holder, {
			Size = UDim2.fromScale(5, 0.6),
			StudsOffsetWorldSpace = Vector3.new(0, 4.2 * model:GetScale(), 0),
			MaxDistance = 90,
		})
		local back = Ui.make("Frame", board, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.WOOD_EDGE })
		local fill =
			Ui.make("Frame", back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.RED, BorderSizePixel = 0 })
		local at = model:GetPivot().Position
		foes[model] = {
			model = model,
			at = at,
			yaw = 0,
			ring = ring,
			health = model:GetAttribute("Health") or 0,
			hitAt = 0,
			fill = fill,
		}
		Motion.puff(at + Vector3.new(0, 2, 0), Ui.AMBER, 24)
	end
	CollectionService:GetInstanceAddedSignal("Foe"):Connect(add)
	for _, model in CollectionService:GetTagged("Foe") do
		task.spawn(add, model)
	end
	CollectionService:GetInstanceRemovedSignal("Foe"):Connect(function(model)
		local foe = foes[model :: any]
		if foe then
			foes[model :: any] = nil
			foe.ring:Destroy()
			Motion.puff(foe.at + Vector3.new(0, 2, 0), Ui.CREAM, 30)
		end
	end)
	player:GetAttributeChangedSignal("FightHealth"):Connect(function()
		local health = player:GetAttribute("FightHealth") or 0
		if health > 0 and health < lastHealth then
			Sounds.play("bad")
			flash.BackgroundTransparency = 0.55
			TweenService:Create(flash, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		end
		lastHealth = health
	end)
	RunService.PreRender:Connect(function(delta)
		local time, serverTime = os.clock(), Workspace:GetServerTimeNow()
		for _, foe in foes do
			FightView.move(foe, time, serverTime, delta)
		end
	end)
end

local function sayDamage(foe: Foe, damage: number)
	local holder = Ui.make("Attachment", Workspace.Terrain, { WorldPosition = foe.at + Vector3.new(0, 5, 0) })
	local board = Ui.make("BillboardGui", holder, { Size = UDim2.fromScale(4, 1.6) })
	Ui.text(board, `-{damage}`, {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		TextScaled = true,
		Font = Ui.TITLE,
		TextColor3 = Ui.AMBER,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	TweenService:Create(board, TweenInfo.new(0.6), { StudsOffsetWorldSpace = Vector3.new(0, 3, 0) }):Play()
	task.delay(0.7, holder.Destroy, holder)
end

function FightView.move(foe: Foe, time: number, serverTime: number, delta: number)
	local model = foe.model
	local goal = model:GetAttribute("At") or foe.at
	foe.at = foe.at:Lerp(goal, math.min(1, delta * 10))
	local health = model:GetAttribute("Health") or 0
	if health < foe.health then
		foe.hitAt = time
		sayDamage(foe, foe.health - health)
		Motion.puff(foe.at + Vector3.new(0, 2.5, 0), Ui.CREAM, 8)
		if model:GetAttribute("Rival") == player.UserId then
			Sounds.play("pull")
		end
	end
	foe.health = health
	foe.fill.Size = UDim2.fromScale(math.clamp(health / (model:GetAttribute("Most") or 1), 0, 1), 1)

	local rival = Players:GetPlayerByUserId(model:GetAttribute("Rival") or 0)
	local character = rival and rival.Character
	if character then
		local way = character:GetPivot().Position - foe.at
		local left = (math.atan2(-way.X, -way.Z) - foe.yaw + math.pi) % (math.pi * 2) - math.pi
		foe.yaw += left * math.min(1, delta * 8)
	end
	local hop = math.abs(math.sin(time * 9)) * 0.5
	-- Leans back and rises before a stomp, and shakes when it was hit.
	local wait = (model:GetAttribute("StompsAt") or 0) - serverTime
	local lean = 0
	if wait > 0 then
		local share = 1 - math.clamp(wait / Fight.WIND_UP, 0, 1)
		hop, lean = share * 3, share * 0.5
		foe.ring.Transparency = 0.75 - share * 0.35
		foe.ring.CFrame = CFrame.new(foe.at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	else
		foe.ring.Transparency = 1
		if wait > -0.15 then
			Motion.puff(foe.at, Ui.RED, 4)
		end
	end
	local shake = if time - foe.hitAt < 0.18 then math.sin(time * 90) * 0.25 else 0
	model:PivotTo(
		CFrame.new(foe.at + Vector3.new(0, hop, 0)) * CFrame.Angles(0, foe.yaw, 0) * CFrame.Angles(lean, 0, shake)
	)
end

function FightView.isOn(): boolean
	return frame.Visible
end

-- Called often. Every press is one bonk.
function FightView.refresh(isSmall: boolean)
	local foe = myFoe()
	local isOn = foe ~= nil
	if isOn ~= frame.Visible then
		frame.Visible, button.Visible, context.Enabled = isOn, isOn, isOn
		-- The same key would pick the mushroom next to this one.
		ProximityPromptService.Enabled = not isOn
	end
	if not foe then
		return
	end
	-- On a phone above the jump button, for the right thumb. On a computer next to the character.
	button.Position = if isSmall then UDim2.new(1, -72, 1, -170) else UDim2.new(0.5, 260, 1, -170)
	button.Text = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then "Bonk!\n(E)"
		else "Bonk!"
	local most = foe.model:GetAttribute("Most") or 1
	theirs.words.Text = `{foe.model:GetAttribute("Title")}  {foe.health}/{most}`
	theirs.fill.Size = UDim2.fromScale(math.clamp(foe.health / most, 0, 1), 1)
	local health, all = player:GetAttribute("FightHealth") or 0, player:GetAttribute("FightMost") or 1
	mine.words.Text = `You  {health}/{all}`
	mine.fill.Size = UDim2.fromScale(math.clamp(health / all, 0, 1), 1)
end

return FightView
