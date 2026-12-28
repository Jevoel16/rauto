local CollectionService = game:GetService("CollectionService")

local Meshes = require("./Meshes")

local CREAM = Color3.fromRGB(246, 236, 212)
-- How high the cap of the design starts, and how far from the middle its spots sit.
local CAP_AT = 2.2
local STEM_TALL = 2.3
local TOP = 3.24
local SPOTS_AT, SPOTS_HIGH = 0.86, 3.04

export type Shape = {
	-- Studs from the ground to the cap.
	height: number,
	-- How wide the stem is. 1 is one stud at the bottom.
	stem: number,
	-- The cap is 2.84 studs wide for each 1 of this.
	cap: Vector3,
	color: Color3,
	-- Around the one on top. None at all without this.
	spots: number?,
	noGills: boolean?,
	-- So big that it can hide the player. Screens fade it then.
	fades: boolean?,
}

-- One toadstool of the design in Designs, for the houses, gates, posts and the mallet.
local Toadstool = {}

function Toadstool.build(parent: Instance, at: CFrame, shape: Shape): BasePart
	local pieces: { [Instance]: boolean } = {}
	local function piece(design: string, place: CFrame, scale: Vector3, color: Color3?): BasePart
		local new = Meshes.piece(design, place, scale, color)
		new.Parent = parent
		pieces[new] = true
		return new
	end
	piece("stem", at, Vector3.new(shape.stem, shape.height / STEM_TALL, shape.stem), CREAM)
	local under = at * CFrame.new(0, shape.height - CAP_AT * shape.cap.Y, 0)
	if not shape.noGills then
		piece("gillsPale", under, shape.cap, nil)
	end
	local cap = piece("capRound", under, shape.cap, shape.color)
	local function spot(place: Vector3, width: number)
		local size = Vector3.new(width, width * 0.4, width) * shape.cap
		-- Along the slope of the cap.
		local slope = CFrame.lookAt(Vector3.zero, Vector3.new(place.X, 0, place.Z) + Vector3.new(0, 0, 1e-4))
		local tilt = if place.X == 0 and place.Z == 0 then CFrame.new() else slope * CFrame.Angles(-0.42, 0, 0)
		piece("ball", under * CFrame.new(place * shape.cap) * tilt, size, CREAM).Name = "Spot"
	end
	if shape.spots then
		spot(Vector3.new(0, TOP, 0), 0.62)
		for step = 1, shape.spots do
			local angle = step / shape.spots * math.pi * 2
			spot(Vector3.new(math.cos(angle) * SPOTS_AT, SPOTS_HIGH, math.sin(angle) * SPOTS_AT), 0.46)
		end
	end
	if shape.fades then
		for _, child in parent:GetChildren() do
			if child ~= cap and pieces[child] and child.Name ~= "stem" then
				child.Parent = cap
			end
		end
		CollectionService:AddTag(cap, "BigCap")
	end
	return cap
end

return Toadstool
