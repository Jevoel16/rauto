local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GardenView = require(script.Parent.GardenView)
local Ui = require(script.Parent.Ui)

-- The steps before these need no words, only the pointer.
local TEXT: { [string]: string } = {
	read = "Pick another one, then choose your Basket to read its signs.",
	decide = "Choose your Basket and decide: eat it, plant it at home, sell it at camp, or brew it in a cauldron.",
}

local PHONE_WIDTH = 900

local Guide = {}

local player = Players.LocalPlayer
local card: Frame
local label: TextLabel
local beam: Beam
local from: Attachment
local to: Attachment
local pointer: BillboardGui
local pointerText: TextLabel
local step = "done"
local isCovered = false
local hasAimed = false

function Guide.setUp(gui: ScreenGui, onSkip: () -> ())
	card = Ui.make("Frame", gui, {
		Name = "Guide",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 142),
		Size = UDim2.fromOffset(190, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.AMBER,
		Visible = false,
	})
	Ui.corner(card, 10)
	Ui.pad(card, 12, 8)
	Ui.skin(card, "plank", 2)
	Ui.list(card, 4)
	label = Ui.text(card, "", { LayoutOrder = 1, TextSize = 15, TextColor3 = Ui.MOSS })
	local skip = Ui.button(card, "Skip", Ui.CREAM, onSkip)
	skip.LayoutOrder = 2
	skip.TextSize = 14

	from = Ui.make("Attachment", Workspace.Terrain, { Name = "GuideFrom" })
	to = Ui.make("Attachment", Workspace.Terrain, { Name = "GuideTo" })
	beam = Ui.make("Beam", Workspace.Terrain, {
		Attachment0 = from,
		Attachment1 = to,
		Color = ColorSequence.new(Ui.AMBER),
		Transparency = NumberSequence.new(0.35),
		Width0 = 0.5,
		Width1 = 0.5,
		FaceCamera = true,
		LightEmission = 0.4,
		Enabled = false,
	})
	-- Not inside the ScreenGui, and not AlwaysOnTop: neither gets drawn.
	pointer = Ui.make("BillboardGui", gui.Parent or player:WaitForChild("PlayerGui"), {
		Name = "Pointer",
		Adornee = to,
		ResetOnSpawn = false,
		LightInfluence = 0,
		Size = UDim2.fromOffset(240, 76),
		StudsOffsetWorldSpace = Vector3.new(0, 3, 0),
		SizeOffset = Vector2.new(0, 0.5),
		Enabled = false,
	})
	pointerText = Ui.text(pointer, "", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 44),
		TextWrapped = false,
		TextSize = 26,
		Font = Ui.TITLE,
		TextColor3 = Ui.MOSS,
		BackgroundTransparency = 0,
		BackgroundColor3 = Ui.AMBER,
	})
	Ui.corner(pointerText, 10)
	Ui.pad(pointerText, 16, 0)
	local tip = Ui.text(pointer, "▼", {
		Position = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, 0, 0, 30),
		TextSize = 30,
		TextColor3 = Ui.AMBER,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	if not GuiService.ReducedMotionEnabled then
		local bob = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(tip, bob, { Position = UDim2.fromOffset(0, 46) }):Play()
	end
end

-- On a computer it stands above the small map.
function Guide.show(newStep: string, above: number)
	step = newStep
	card.Visible = step ~= "done" and not isCovered
	-- On a phone the right side is full, and the chat that fills the left on a computer is closed.
	if (Workspace.CurrentCamera :: Camera).ViewportSize.X < PHONE_WIDTH then
		card.AnchorPoint = Vector2.zero
		card.Position = UDim2.fromOffset(12, 8)
	else
		card.AnchorPoint = Vector2.one
		card.Position = UDim2.new(1, -12, 1, -above)
	end
	if card.Visible then
		label.Text = TEXT[step] or ""
		label.Visible = TEXT[step] ~= nil
		card.Size = UDim2.fromOffset(if label.Visible then 190 else 88, 0)
	end
end

-- On a phone an open page takes the space of the card.
function Guide.cover(covered: boolean)
	isCovered = covered
	card.Visible = step ~= "done" and not isCovered
end

-- The closest mushroom on open ground.
local function nearestMushroom(mushrooms: Instance, position: Vector3): Vector3?
	local nearest, best = nil, math.huge
	for _, model in mushrooms:GetChildren() do
		local place = (model :: Model):GetPivot().Position
		local distance = (place - position).Magnitude
		if math.abs(place.Y) < 3 and distance < best and not model:GetAttribute("Secret") then
			nearest, best = place, distance
		end
	end
	return nearest
end

local function placeOf(part: BasePart?): Vector3?
	return if part then part.Position else nil
end

-- The first mushroom can be on any side, and a new player shouldn't have to look for it.
local function aim(position: Vector3, target: Vector3)
	hasAimed = true
	local ahead = ((target - position) * Vector3.new(1, 0, 1)).Unit
	local camera = Workspace.CurrentCamera :: Camera
	camera.CFrame = CFrame.lookAt(position - ahead * 12 + Vector3.new(0, 6, 0), position + Vector3.new(0, 2, 0))
end

-- Draws a line to what comes next, with a word above it.
function Guide.point(mushrooms: Instance, basketCount: number, isBusy: boolean)
	local character = player.Character
	local position = if character then character:GetPivot().Position else Vector3.zero
	local target, words = nil, ""
	if not character or isBusy then
		target = nil
	elseif step == "find" or ((step == "plant" or step == "read") and basketCount == 0) then
		target, words = nearestMushroom(mushrooms, position), "Pick it!"
	elseif step == "plant" then
		target, words = placeOf(GardenView.bed("Plant")), "Plant it!"
	elseif step == "wake" then
		target, words = placeOf(GardenView.sprout()), "Wait..."
	elseif step == "collect" then
		target, words = placeOf(GardenView.basket()), "Step on the coins!"
	elseif step == "grow" then
		target, words = placeOf(GardenView.pad("beds")), "Step here!"
	end
	pointer.Enabled = target ~= nil and not isCovered
	-- Their own rank would sit right behind the pointer.
	local tag = character and character:FindFirstChild("RankTag", true) :: BillboardGui?
	if tag then
		tag.Enabled = not pointer.Enabled
	end
	-- Nowhere to go while it sprouts.
	beam.Enabled = target ~= nil and step ~= "wake"
	from.WorldPosition = position
	if target then
		if step == "find" and not hasAimed then
			aim(position, target)
		end
		to.WorldPosition = target + Vector3.new(0, 2, 0)
		pointerText.Text = words
	end
end

return Guide
