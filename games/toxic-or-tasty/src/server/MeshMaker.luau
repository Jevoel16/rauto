local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Designs = require(ReplicatedStorage.Shared.Designs)
local Shapes = require(ReplicatedStorage.Shared.Shapes)

local COLOR_STEPS = 24

local MeshMaker = {}

local function fill(mesh: Shapes.Mesh, middle: Shapes.Point): EditableMesh
	local editable = AssetService:CreateEditableMesh()
	local points, colors = {}, {}
	for index, point in mesh.points do
		points[index] =
			editable:AddVertex(Vector3.new(point[1] - middle[1], point[2] - middle[2], point[3] - middle[3]))
	end
	-- Close colours share one entry, which keeps the mesh small.
	local function colorId(color: Shapes.Color): number
		local red = math.round(color[1] * COLOR_STEPS)
		local green = math.round(color[2] * COLOR_STEPS)
		local blue = math.round(color[3] * COLOR_STEPS)
		local key = red * 10_000 + green * 100 + blue
		if not colors[key] then
			local shade = Color3.new(red / COLOR_STEPS, green / COLOR_STEPS, blue / COLOR_STEPS)
			colors[key] = editable:AddColor(shade, 1)
		end
		return colors[key]
	end
	for _, face in mesh.faces do
		local a, b, c = mesh.points[face[1]], mesh.points[face[2]], mesh.points[face[3]]
		-- The tips of a shape have triangles with no area, which the engine refuses.
		local first = Vector3.new(b[1] - a[1], b[2] - a[2], b[3] - a[3])
		local second = Vector3.new(c[1] - a[1], c[2] - a[2], c[3] - a[3])
		if first:Cross(second).Magnitude > 1e-5 then
			local id = editable:AddTriangle(points[face[1]], points[face[2]], points[face[3]])
			editable:SetFaceColors(id, {
				colorId(mesh.colors[face[1]]),
				colorId(mesh.colors[face[2]]),
				colorId(mesh.colors[face[3]]),
			})
		end
	end
	return editable
end

local function build(name: string): MeshPart
	local mesh = Designs[name]()
	-- A mesh part turns around its own middle, so the mesh has to sit around it too.
	local middle = Shapes.bounds(mesh)
	local editable = fill(mesh, middle)
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(editable))
	editable:Destroy()
	assert(result == Enum.CreateContentResult.Success, `{name}: {result}`)
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	-- The part's own middle isn't the design's origin, so remember the difference.
	part:SetAttribute("Middle", Vector3.new(middle[1], middle[2], middle[3]))
	return part
end

-- Builds every design once and shares them with all players. Returns false when meshes aren't allowed.
function MeshMaker.setUp(): boolean
	local folder = Instance.new("Folder")
	folder.Name = "Meshes"
	local ok, problem = pcall(function()
		for name in Designs do
			build(name).Parent = folder
		end
	end)
	if not ok then
		warn(`Using simple shapes. Turn on "Allow Mesh / Image APIs" in Experience Settings. {problem}`)
		folder:ClearAllChildren()
	end
	-- Lets a player's device know when all of them have arrived.
	folder:SetAttribute("Count", #folder:GetChildren())
	folder.Parent = ReplicatedStorage
	return ok
end

return MeshMaker
