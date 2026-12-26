local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Atlas = require(ReplicatedStorage.Shared.Atlas)
local Meshes = require(ReplicatedStorage.Shared.Meshes)
local Zones = require(ReplicatedStorage.Shared.Zones)
local commas = require(ReplicatedStorage.Shared.commas)

local Motion = require(script.Parent.Motion)
local Ui = require(script.Parent.Ui)

local Act = ReplicatedStorage.Remotes.Act
local PIECES = 36
local HEDGE_HEIGHT = 8
-- Higher than any broom flies.
local WALL_HEIGHT = 240
local GREENS = { Color3.fromRGB(104, 158, 80), Color3.fromRGB(116, 168, 86), Color3.fromRGB(94, 146, 76) }
-- Behind the leaves, so nobody looks through a gap.
local SHADE = Color3.fromRGB(52, 88, 48)
local WOOD = Color3.fromRGB(140, 100, 70)

type Closed = { folder: Folder, words: TextLabel, prompt: ProximityPrompt, at: Vector3 }

-- Hedges around the zones this player hasn't opened. They only exist on this screen.
local Gates = {}

local closed: { [string]: Closed } = {}

local function part(folder: Instance, size: Vector3, at: CFrame, color: Color3): Part
	return Ui.make("Part", folder, {
		Anchored = true,
		Size = size,
		CFrame = at,
		Color = color,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	})
end

local function build(gate: Zones.Gate): Closed
	local folder = Instance.new("Folder")
	folder.Name = `Gate{gate.id}`
	local x, z = Zones.entrance(gate, Atlas.TRAILS)
	local middle = Vector3.new(gate.x, 0, gate.z)
	local start = math.atan2(z - gate.z, x - gate.x)
	local length = 2 * gate.radius * math.sin(math.pi / PIECES) + 1.6
	for index = 0, PIECES - 1 do
		local angle = start + index / PIECES * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local at = CFrame.lookAt(middle + out * gate.radius, middle + out * (gate.radius + 1))
		local wall =
			part(folder, Vector3.new(length, WALL_HEIGHT, 3), at * CFrame.new(0, WALL_HEIGHT / 2 - 10, 0), WOOD)
		wall.Transparency = 1
		wall.CanQuery = false
		-- The first piece is the gate itself.
		if index > 0 then
			local hedge =
				part(folder, Vector3.new(length, HEDGE_HEIGHT, 2), at * CFrame.new(0, HEDGE_HEIGHT / 2 - 2, 0), SHADE)
			hedge.Material = Enum.Material.SmoothPlastic
			hedge.CanCollide = false
			-- One long bush each. It is wider than its stretch, so they grow into each other.
			local leaves = Vector3.new(length / 3.4, 6 + index % 3 * 0.6, 2.6)
			Meshes.piece("bush", at * CFrame.new(0, -1.5, 0), leaves, GREENS[index % 3 + 1]).Parent = folder
		end
	end
	local front = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(x * 2 - gate.x, 0, z * 2 - gate.z))
	for side = -1, 1, 2 do
		local post = Meshes.piece("log", front * CFrame.new(side * 5.5, 5, 0), Vector3.new(2, 11, 2), nil)
		post.Parent = folder
	end
	for row = 0, 4 do
		local plank =
			Meshes.piece("signBoard", front * CFrame.new(0, 1.2 + row * 1.7, 0), Vector3.new(11, 1.5, 0.7), WOOD)
		plank.Parent = folder
	end
	local holder = part(folder, Vector3.one, front * CFrame.new(0, 13.5, 0), WOOD)
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	local board = Ui.make("BillboardGui", holder, { Size = UDim2.fromScale(15, 6), MaxDistance = 170 })
	local words = Ui.text(board, "", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromScale(1, 1),
		Font = Ui.TITLE,
		TextScaled = true,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	local base = part(folder, Vector3.one, front * CFrame.new(0, 3, -2), WOOD)
	base.Transparency = 1
	base.CanCollide = false
	base.CanQuery = false
	local prompt = Ui.make("ProximityPrompt", base, {
		ActionText = "Open",
		ObjectText = gate.name,
		HoldDuration = 0.5,
		MaxActivationDistance = 14,
		RequiresLineOfSight = false,
	})
	prompt.Triggered:Connect(function()
		Act:FireServer("unlock", gate.id)
	end)
	folder.Parent = Workspace
	return { folder = folder, words = words, prompt = prompt, at = Vector3.new(x, 4, z) }
end

-- Builds the hedges that are missing and takes away the ones that were opened.
function Gates.show(state: any)
	for _, gate in Zones.GATES do
		local one = closed[gate.id]
		if state.zones[gate.id] then
			if one then
				closed[gate.id] = nil
				one.folder:Destroy()
				Motion.puff(one.at, GREENS[2], 60)
			end
			continue
		end
		if not one then
			one = build(gate)
			closed[gate.id] = one
		end
		local have, need = state.points[gate.stat], gate.need
		local isReady = have >= need and state.coins >= gate.price
		one.words.Text =
			`{gate.name}\n{Ui.capital(gate.stat)} {math.min(have, need)}/{need}\n{commas(gate.price)} coins`
		one.words.TextColor3 = if isReady then Ui.TOXIC else Ui.CREAM
	end
end

return Gates
