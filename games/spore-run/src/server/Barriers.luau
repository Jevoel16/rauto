local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Path = require(ReplicatedStorage.Shared.Path)

-- High enough for anyone who climbs on a house, a wall or another player.
local TALL = 240
local THICK = 4
-- Where the walls of home stand, from the middle of the path.
local HOME_HALF = 105

local Barriers = {}

local function add(folder: Folder, fromX: number, toX: number, fromZ: number, toZ: number)
	local wall = Instance.new("Part")
	wall.Name = "Barrier"
	wall.Size = Vector3.new(toX - fromX, TALL, toZ - fromZ)
	wall.Position = Vector3.new((fromX + toX) / 2, TALL / 2 - 2, (fromZ + toZ) / 2)
	wall.Transparency = 1
	wall.Anchored = true
	-- Without this the camera would stop at them.
	wall.CanQuery = false
	wall.CanTouch = false
	wall.CastShadow = false
	wall.Parent = folder
end

-- Unseen walls on top of the ones players see, all the way around home and the path.
function Barriers.setUp()
	local folder = Instance.new("Folder")
	folder.Name = "Barriers"
	for _, side in { -1, 1 } do
		local function mirrored(near: number, far: number, fromZ: number, toZ: number)
			add(folder, math.min(side * near, side * far), math.max(side * near, side * far), fromZ, toZ)
		end
		-- In short pieces, so they stream in together with the ground next to them.
		for index = 1, #Path.SECTIONS do
			local start = Path.startOf(index)
			mirrored(Path.HALF, Path.HALF + THICK, start - Path.LENGTH, start)
		end
		mirrored(HOME_HALF, HOME_HALF + THICK, -THICK, Path.HOME + THICK)
		mirrored(Path.HALF, HOME_HALF + THICK, -THICK, 0)
	end
	add(folder, -HOME_HALF - THICK, HOME_HALF + THICK, Path.HOME, Path.HOME + THICK)
	add(folder, -Path.HALF - THICK, Path.HALF + THICK, Path.END - THICK, Path.END)
	folder.Parent = Workspace
end

return Barriers
