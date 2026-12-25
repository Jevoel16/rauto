local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MushroomModel = require(ReplicatedStorage.Shared.MushroomModel)

-- When each bite lands, and how much of the mushroom is left after it.
local BITES = { { at = 0.8, left = 0.72 }, { at = 1.3, left = 0.45 }, { at = 1.8, left = 0 } }
local SIZE = 0.5

type Meal = { model: Model, startedAt: number }

local Meals = {}

local meals: { [Model]: Meal } = {}

local function stop(character: Model)
	if meals[character] then
		meals[character].model:Destroy()
		meals[character] = nil
	end
end

-- Puts the mushroom in the character's hand. The server writes "kind cap spots gills" on the character.
function Meals.start(character: Model)
	stop(character)
	local words = string.split(character:GetAttribute("Meal") or "", " ")
	local kind = tonumber(words[1])
	if not kind then
		return
	end
	local looks = { cap = words[2], spots = words[3], gills = words[4] }
	local model = MushroomModel.build(kind, looks, Vector3.zero)
	model:ScaleTo(SIZE)
	model.Parent = character
	meals[character] = { model = model, startedAt = os.clock() }
end

local function step()
	local now = os.clock()
	for character, meal in meals do
		local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
		local left = 1
		for _, bite in BITES do
			if now - meal.startedAt >= bite.at then
				left = bite.left
			end
		end
		if left == 0 or not hand or not character.Parent then
			stop(character)
			continue
		end
		if meal.model:GetScale() ~= SIZE * left then
			meal.model:ScaleTo(SIZE * left)
		end
		-- The fingers point along the arm, so the cap ends up on the thumb's side, facing the mouth.
		local grip = CFrame.new(0, -hand.Size.Y / 2, 0) * CFrame.Angles(math.rad(-90), 0, 0)
		meal.model:PivotTo(hand.CFrame * grip)
	end
end

function Meals.setUp()
	-- After the joints have moved, so the mushroom never trails behind the hand.
	RunService.PreRender:Connect(step)
end

return Meals
