local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Fight = require(ReplicatedStorage.Shared.Fight)
local FoeMoves = require(ReplicatedStorage.Shared.FoeMoves)

local Fighter = require(script.Parent.Fighter)
local FoeRig = require(script.Parent.FoeRig)
local Motion = require(script.Parent.Motion)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
-- A little longer than the server allows, so no press is wasted.
local PRESS_GAP = Fight.BONK_GAP + 0.03

-- Farther ones stand still, which keeps phones fast.
local MOVE_DISTANCE = 140

type Foe = {
	model: Model,
	rig: FoeRig.Rig,
	at: Vector3,
	yaw: number,
	-- Where it is about to hit, and how soon.
	ring: BasePart,
	timer: BasePart,
	health: number,
	hitAt: number,
	-- The last hit of its own that already shook the ground.
	landedAt: number,
	rivalHealth: number,
	endedAt: number?,
	board: BillboardGui,
	fill: Frame,
}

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
		BackgroundColor3 = Ui.INK,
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

local function rivalOf(foe: Foe): Player?
	return Players:GetPlayerByUserId(foe.model:GetAttribute("Rival") or 0)
end

local function myFoe(): Foe?
	for _, foe in foes do
		if foe.model:GetAttribute("Rival") == player.UserId and not foe.model:GetAttribute("Ending") then
			return foe
		end
	end
	return nil
end

-- Turns toward the mushroom, so a swing never goes past it.
local function face(character: Model, foe: Foe)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local goal = Vector3.new(foe.at.X, root.Position.Y, foe.at.Z)
	local distance = (goal - root.Position).Magnitude
	if distance > 1 and distance < Fight.REACH + 4 then
		root.CFrame = CFrame.lookAt(root.Position, goal)
	end
end

local function bonk()
	local now = os.clock()
	local foe = myFoe()
	if now - bonkedAt >= PRESS_GAP and foe then
		bonkedAt = now
		local character = player.Character
		if character then
			face(character, foe)
			Fighter.swing(character)
		end
		Ui.pop(button, 0.85)
		Act:FireServer("bonk")
	end
end

local function addRing(name: string, color: Color3): BasePart
	return Ui.make("Part", Workspace, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		Size = Vector3.new(0.15, Fight.RING * 2, Fight.RING * 2),
		Transparency = 1,
	})
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2)

-- A wave that runs over the ground where it hit.
local function shakeGround(at: Vector3)
	local wave = addRing("Wave", Ui.CREAM)
	wave.Size = Vector3.new(0.12, 3, 3)
	wave.CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)) * FLAT
	wave.Transparency = 0.6
	local wide = Fight.RING * 2.3
	TweenService:Create(wave, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, wide, wide),
		Transparency = 1,
	}):Play()
	task.delay(0.4, wave.Destroy, wave)
	for step = 1, 6 do
		local turn = CFrame.Angles(0, step * math.pi / 3, 0) * Vector3.new(3, 0.4, 0)
		Motion.puff(at + turn, Ui.CREAM, 5)
	end
end

function FightView.setUp(gui: ScreenGui)
	frame = Ui.make("Frame", gui, {
		Name = "Fight",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.PANEL,
		Visible = false,
		ZIndex = 3,
	})
	Ui.make("UISizeConstraint", frame, { MaxSize = Vector2.new(400, math.huge) })
	Ui.corner(frame, 12)
	Ui.pad(frame, 12, 10)
	Ui.edge(frame, 3)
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
		TextColor3 = Ui.INK,
		TextSize = 26,
		Visible = false,
		ZIndex = 3,
	})
	Ui.corner(button, 52)
	Ui.make("UIStroke", button, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Ui.EDGE,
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
		local ring, timer = addRing("StompRing", Ui.RED), addRing("StompTimer", Ui.ORANGE)
		local stem = (model.PrimaryPart or model:WaitForChild("Stem")) :: BasePart
		-- The stem lies on its side, and so would the offset.
		local holder = Ui.make("Attachment", stem, { CFrame = stem.CFrame.Rotation:Inverse() })
		local board = Ui.make("BillboardGui", holder, {
			Size = UDim2.fromScale(5, 0.6),
			StudsOffsetWorldSpace = Vector3.new(0, 4.2 * model:GetScale(), 0),
			MaxDistance = 90,
		})
		local back = Ui.make("Frame", board, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.EDGE })
		local fill =
			Ui.make("Frame", back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.RED, BorderSizePixel = 0 })
		local at = model:GetPivot().Position
		foes[model] = {
			model = model,
			rig = FoeRig.new(model),
			at = at,
			yaw = 0,
			ring = ring,
			timer = timer,
			health = model:GetAttribute("Health") or 0,
			hitAt = 0,
			landedAt = 0,
			rivalHealth = 0,
			endedAt = nil,
			board = board,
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
			foe.timer:Destroy()
			local rival = rivalOf(foe)
			if rival and rival.Character then
				Fighter.stop(rival.Character)
			end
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

-- Shows what a bonk did. The last one of a combo looks stronger, but does the same.
local function onBonked(foe: Foe, damage: number, rival: Player?)
	local character = rival and rival.Character
	local isLast = character ~= nil and Fighter.isLastHit(character)
	sayDamage(foe, damage)
	Motion.puff(foe.at + Vector3.new(0, 3, 0), Ui.AMBER, if isLast then 26 else 12)
	if isLast then
		shakeGround(foe.at)
	end
	if rival == player then
		Sounds.play("pull")
	end
end

-- The rival holds the mallet for as long as the fight goes on.
local function showRival(foe: Foe, rival: Player?)
	local character = rival and rival.Character
	if not rival or not character then
		return
	end
	if foe.endedAt then
		Fighter.stop(character)
		return
	end
	Fighter.start(character)
	local health = rival:GetAttribute("FightHealth") or 0
	if health < foe.rivalHealth then
		Fighter.hurt(character)
	end
	foe.rivalHealth = health
end

-- The red ring is where it will hit. The amber one fills it up, and then it does.
local function showRing(foe: Foe, wait: number)
	local isComing = wait > 0 and not foe.endedAt
	foe.ring.Transparency = if isComing then 0.72 else 1
	foe.timer.Transparency = if isComing then 0.55 else 1
	if not isComing then
		return
	end
	local width = math.max(0.5, (1 - math.clamp(wait / Fight.WIND_UP, 0, 1)) * Fight.RING * 2)
	foe.ring.CFrame = CFrame.new(foe.at + Vector3.new(0, 0.12, 0)) * FLAT
	foe.timer.Size = Vector3.new(0.15, width, width)
	foe.timer.CFrame = CFrame.new(foe.at + Vector3.new(0, 0.17, 0)) * FLAT
end

function FightView.move(foe: Foe, time: number, serverTime: number, delta: number)
	local model = foe.model
	local goal = model:GetAttribute("At") or foe.at
	local before = foe.at
	foe.at = foe.at:Lerp(goal, math.min(1, delta * 10))
	local rival = rivalOf(foe)
	local health = model:GetAttribute("Health") or 0
	if health < foe.health then
		foe.hitAt = time
		onBonked(foe, foe.health - health, rival)
	end
	foe.health = health
	foe.fill.Size = UDim2.fromScale(math.clamp(health / (model:GetAttribute("Most") or 1), 0, 1), 1)
	local ending = model:GetAttribute("Ending")
	if ending and not foe.endedAt then
		foe.endedAt = time
		foe.board.Enabled = false
	end
	showRival(foe, rival)

	local hitsAt = model:GetAttribute("StompsAt") or 0
	local wait = hitsAt - serverTime
	showRing(foe, wait)
	local here = (Workspace.CurrentCamera :: Camera).CFrame.Position
	if (foe.at - here).Magnitude > MOVE_DISTANCE then
		return
	end
	if wait <= 0 and wait > -0.3 and foe.landedAt ~= hitsAt and not ending then
		foe.landedAt = hitsAt
		shakeGround(foe.at)
	end
	local character = rival and rival.Character
	if character and not ending then
		local way = character:GetPivot().Position - foe.at
		local left = (math.atan2(-way.X, -way.Z) - foe.yaw + math.pi) % (math.pi * 2) - math.pi
		foe.yaw += left * math.min(1, delta * 8)
	end
	local motion = FoeMoves.at({
		time = time,
		wait = wait,
		windUp = Fight.WIND_UP,
		attack = FoeMoves.attackOf(hitsAt),
		sinceHurt = time - foe.hitAt,
		walking = math.clamp((foe.at - before).Magnitude / math.max(delta, 1e-3) / 6, 0, 1),
		ending = ending,
		sinceEnd = time - (foe.endedAt or time),
	})
	FoeRig.show(foe.rig, CFrame.new(foe.at) * CFrame.Angles(0, foe.yaw, 0), motion)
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
