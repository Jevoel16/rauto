local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent.Ui)

-- Farther ones stand still, which keeps phones fast.
local MOVE_DISTANCE = 90
local GREET_DISTANCE = 20
local GREET_SECONDS = 4
-- How far they turn toward someone, so they never look through the wall.
local MOST_TURN = math.rad(50)

type Shopkeeper = {
	model: Model,
	home: CFrame,
	yaw: number,
	hands: { { part: BasePart, at: CFrame } },
	bubble: BillboardGui,
	words: TextLabel,
	lines: { string },
	line: number,
	isGreeting: boolean,
	greetedAt: number,
}

-- The people behind the counters: they breathe, look at whoever comes close, wave and say something.
local Shopkeepers = {}

local all: { [Model]: Shopkeeper } = {}

local function add(model: Model)
	local home = model:GetPivot()
	local hands = {}
	for _, part in model:GetChildren() do
		if part.Name == "Hand" then
			table.insert(hands, { part = part :: BasePart, at = home:ToObjectSpace((part :: BasePart).CFrame) })
		end
	end
	local bubble = Ui.make("BillboardGui", model, {
		Name = "Bubble",
		Adornee = model.PrimaryPart,
		Size = UDim2.fromOffset(210, 54),
		StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0),
		MaxDistance = 60,
		AlwaysOnTop = true,
		Enabled = false,
	})
	local words = Ui.text(bubble, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		BackgroundColor3 = Ui.CREAM,
		TextColor3 = Ui.INK,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Ui.corner(words, 12)
	Ui.pad(words, 10, 6)
	all[model] = {
		model = model,
		home = home,
		yaw = 0,
		hands = hands,
		bubble = bubble,
		words = words,
		lines = string.split(model:GetAttribute("Lines") :: string, "|"),
		line = 0,
		isGreeting = false,
		greetedAt = -GREET_SECONDS,
	}
end

local function step(one: Shopkeeper, at: Vector3?, delta: number)
	local place = if at then one.home:PointToObjectSpace(at) else nil
	local distance = if place then place.Magnitude else math.huge
	if distance > MOVE_DISTANCE then
		one.bubble.Enabled = false
		return
	end
	local now = os.clock()
	local isClose = distance <= GREET_DISTANCE
	if isClose and not one.isGreeting then
		one.greetedAt = now
		one.line = one.line % #one.lines + 1
		one.words.Text = one.lines[one.line]
	end
	one.isGreeting = isClose
	local since = now - one.greetedAt
	one.bubble.Enabled = since < GREET_SECONDS
	local goal = if isClose and place then math.clamp(math.atan2(-place.X, -place.Z), -MOST_TURN, MOST_TURN) else 0
	one.yaw += (goal - one.yaw) * math.min(1, delta * 6)
	local bob = math.sin(now * 2.2)
	local body = one.home * CFrame.new(0, 0.06 + bob * 0.06, 0) * CFrame.Angles(0, one.yaw, bob * 0.025)
	one.model:PivotTo(body)
	-- The last hand waves for a moment.
	local wave = if since < 1.6 then math.sin(since / 1.6 * math.pi) else 0
	local hand = one.hands[#one.hands]
	if hand and wave > 0 then
		hand.part.CFrame = body * hand.at * CFrame.new(math.sin(now * 14) * 0.45 * wave, 2.2 * wave, 0)
	end
end

function Shopkeepers.setUp()
	for _, model in CollectionService:GetTagged("Shopkeeper") do
		add(model :: Model)
	end
	CollectionService:GetInstanceAddedSignal("Shopkeeper"):Connect(function(model)
		add(model :: Model)
	end)
	CollectionService:GetInstanceRemovedSignal("Shopkeeper"):Connect(function(model)
		all[model :: Model] = nil
	end)
	RunService.PreRender:Connect(function(delta)
		local character = Players.LocalPlayer.Character
		local at = if character then character:GetPivot().Position else nil
		for _, one in all do
			step(one, at, delta)
		end
	end)
end

return Shopkeepers
