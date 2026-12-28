local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meshes = require(ReplicatedStorage.Shared.Meshes)

local GLOW = Color3.fromRGB(255, 178, 84)
local IRON = Color3.fromRGB(74, 66, 74)
-- How high the frame is at size 1, and how far it hangs under its hook.
local TALL, CHAIN = 1.8, 0.35

-- Lanterns that hang free from an arm, so no post or wall ever cuts through one.
local Lamps = {}

local function add(parent: Instance, design: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local part = Meshes.piece(design, at, scale, color)
	part.Parent = parent
	return part
end

-- One lantern under a hook. The hook is the place where its chain starts.
function Lamps.hang(parent: Instance, hook: CFrame, size: number)
	add(parent, "rod", hook * CFrame.new(0, -CHAIN / 2, 0), Vector3.new(0.09, CHAIN + 0.1, 0.09), IRON)
	local bottom = hook * CFrame.new(0, -CHAIN - TALL * size, 0)
	add(parent, "lampFrame", bottom, Vector3.one * size, nil)
	local core = add(parent, "ball", bottom * CFrame.new(0, 0.68 * size, 0), Vector3.new(0.6, 0.78, 0.6) * size, GLOW)
	core.Material = Enum.Material.Neon
	core.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 196, 112)
	light.Brightness = 0.6
	light.Range = 14
	light.Parent = core
end

-- An arm that sticks out to +X of the place, with a lantern at its end.
function Lamps.bracket(parent: Instance, at: CFrame, reach: number, size: number)
	local lying = CFrame.Angles(0, 0, math.pi / 2)
	add(parent, "log", at * CFrame.new(reach / 2, 0, 0) * lying, Vector3.new(0.3, reach + 0.5, 0.3), nil)
	local brace = at * CFrame.new(reach * 0.25, -reach * 0.25, 0) * CFrame.Angles(0, 0, -math.pi / 4)
	add(parent, "log", brace, Vector3.new(0.2, reach * 0.72, 0.2), nil)
	Lamps.hang(parent, at * CFrame.new(reach - 0.1, -0.1, 0), size)
end

return Lamps
