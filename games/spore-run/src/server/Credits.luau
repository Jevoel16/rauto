local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Meshes = require(ReplicatedStorage.Shared.Meshes)

local Testers = require(script.Parent.Testers)

-- Next to the leaderboards, turned a little toward the path.
local PLACE = CFrame.new(46.5, 0, 182) * CFrame.Angles(0, math.rad(-20), 0)
local WIDE, TALL = 9, 8
local CREAM = Color3.fromRGB(246, 236, 212)
local GOLD = Color3.fromRGB(255, 208, 92)
local DARK_WOOD = Color3.fromRGB(74, 52, 40)
local MOSS = Color3.fromRGB(122, 168, 90)

-- A board at home that thanks everyone who helped.
local Credits = {}

local function write(parent: Instance, text: string, place: UDim2, size: UDim2, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.Position = place
	label.Size = size
	label.Text = text
	label.Parent = parent
	return label
end

local function addPerson(gui: SurfaceGui, order: number, credit: { userId: number, title: string })
	local y = 0.24 + (order - 1) * 0.36
	local picture = Instance.new("ImageLabel")
	picture.BackgroundColor3 = MOSS
	picture.Image = `rbxthumb://type=AvatarHeadShot&id={credit.userId}&w=150&h=150`
	picture.Position = UDim2.fromScale(0.07, y)
	picture.Size = UDim2.fromScale(0.27, 0.3)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = picture
	picture.Parent = gui
	local name = write(gui, "...", UDim2.fromScale(0.39, y + 0.03), UDim2.fromScale(0.55, 0.13), CREAM)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local title = write(gui, credit.title, UDim2.fromScale(0.39, y + 0.17), UDim2.fromScale(0.55, 0.09), GOLD)
	title.TextXAlignment = Enum.TextXAlignment.Left
	-- Asked from Roblox, so a changed name stays right.
	task.spawn(function()
		local ok, found = pcall(function()
			return Players:GetNameFromUserIdAsync(credit.userId)
		end)
		name.Text = if ok then found else "A good friend"
	end)
end

function Credits.build()
	local model = Instance.new("Model")
	model.Name = "Credits"
	local function add(design: string, at: CFrame, scale: Vector3, color: Color3?)
		Meshes.piece(design, PLACE * at, scale, color).Parent = model
	end
	for _, side in { -1, 1 } do
		add("log", CFrame.new(side * (WIDE / 2 + 0.2), 5, 0.1), Vector3.new(0.7, 10, 0.7))
		add("bush", CFrame.new(side * WIDE / 2, 0, -0.6), Vector3.one * 0.8, MOSS)
	end
	add("signBoard", CFrame.new(0, 5.4, 0), Vector3.new(WIDE, TALL, 0.4), DARK_WOOD)
	add("puff", CFrame.new(-2.6, 9.6, 0), Vector3.new(3, 0.9, 1.6), MOSS)
	-- The words float just in front, because a mesh has no flat side to print on.
	local page = Instance.new("Part")
	page.Name = "Words"
	page.Anchored = true
	page.CanCollide, page.CanQuery, page.CanTouch = false, false, false
	page.Transparency = 1
	page.Size = Vector3.new(WIDE - 0.6, TALL - 0.5, 0.05)
	page.CFrame = PLACE * CFrame.new(0, 5.4, -0.26)
	page.Parent = model
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = page
	write(gui, "Thank you!", UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.16), CREAM)
	for order, credit in Testers.CREDITS do
		addPerson(gui, order, credit)
	end
	model.Parent = Workspace.Map.Camp
end

return Credits
