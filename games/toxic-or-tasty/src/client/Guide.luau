local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local TEXT = {
	find = "Follow the line to a mushroom and hold E, or tap it, to pick it.",
	read = "You have a mushroom. Choose your Basket to read its signs.",
	decide = "Choose your Basket and decide: eat it, or take it to camp to sell or brew it.",
}

local PHONE_WIDTH = 900

local Guide = {}

local player = Players.LocalPlayer
local card: Frame
local label: TextLabel
local beam: Beam
local from: Attachment
local to: Attachment
local step = "done"
local isCovered = false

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
end

function Guide.show(newStep: string, below: number)
	step = newStep
	card.Visible = step ~= "done" and not isCovered
	-- On a phone the right side is full, and the chat that fills the left on a computer is closed.
	if (Workspace.CurrentCamera :: Camera).ViewportSize.X < PHONE_WIDTH then
		card.AnchorPoint = Vector2.zero
		card.Position = UDim2.fromOffset(12, 8)
	else
		card.AnchorPoint = Vector2.new(1, 0)
		card.Position = UDim2.new(1, -12, 0, below)
	end
	if card.Visible then
		label.Text = TEXT[step]
	end
end

-- On a phone an open page takes the space of the card.
function Guide.cover(covered: boolean)
	isCovered = covered
	card.Visible = step ~= "done" and not isCovered
end

-- Points a new player at the closest mushroom on open ground.
function Guide.point(mushrooms: Instance)
	local character = player.Character
	local nearest, best = nil, math.huge
	if step == "find" and character then
		local position = character:GetPivot().Position
		for _, model in mushrooms:GetChildren() do
			local place = (model :: Model):GetPivot().Position
			local distance = (place - position).Magnitude
			if math.abs(place.Y) < 3 and distance < best then
				nearest, best = place, distance
			end
		end
		from.WorldPosition = position
	end
	beam.Enabled = nearest ~= nil
	if nearest then
		to.WorldPosition = nearest + Vector3.new(0, 2, 0)
	end
end

return Guide
