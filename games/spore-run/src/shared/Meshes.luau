local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Meshes = {}

-- A copy of a design with its origin at the given place, or nil when meshes aren't available.
function Meshes.place(name: string, at: CFrame, scale: Vector3, color: Color3?): MeshPart?
	local folder = ReplicatedStorage:FindFirstChild("Meshes")
	local design = folder and folder:FindFirstChild(name) :: MeshPart?
	if not design then
		return nil
	end
	local copy = design:Clone()
	copy.Size = design.Size * scale
	copy.CFrame = at * CFrame.new((design:GetAttribute("Middle") :: Vector3) * scale)
	if color then
		copy.Color = color
	else
		copy.Color = Color3.new(1, 1, 1)
	end
	return copy
end

-- On a player's device the designs arrive one by one, a moment after joining.
function Meshes.wait()
	local folder = ReplicatedStorage:WaitForChild("Meshes")
	while #folder:GetChildren() < (folder:GetAttribute("Count") or 0) do
		task.wait(0.1)
	end
end

local BALLS = { ball = true, dome = true, puff = true, flame = true }

-- The same, but a plain ball or block when meshes aren't available.
function Meshes.piece(name: string, at: CFrame, scale: Vector3, color: Color3?): BasePart
	local mesh = Meshes.place(name, at, scale, color)
	if mesh then
		return mesh
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = if BALLS[name] then Enum.PartType.Ball else Enum.PartType.Block
	part.Size = scale
	part.CFrame = at
	part.Color = color or Color3.fromRGB(150, 110, 78)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	return part
end

return Meshes
