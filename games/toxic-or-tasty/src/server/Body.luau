local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Awards = require(ReplicatedStorage.Shared.Awards)
local Mushroom = require(ReplicatedStorage.Shared.Mushroom)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Rides = require(ReplicatedStorage.Shared.Rides)

local RideModel = require(script.Parent.RideModel)

local TITLES = { witch = "Witch", forager = "Forager" }

local Body = {}

-- How long the bites in Meals.luau take.
Body.EAT_SECONDS = 1.9

local function addTag(head: Instance): TextLabel
	local tag = Instance.new("BillboardGui")
	tag.Name = "RoleTag"
	tag.Size = UDim2.fromOffset(160, 40)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 70
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Merriweather
	label.TextSize = 18
	label.TextStrokeTransparency = 0.5
	label.Parent = tag
	tag.Parent = head
	return label
end

-- Makes the character match the profile: movement and the tag above the head.
function Body.update(player: Player, profile: Profile.Profile, boost: Profile.Boost?, ride: Rides.Ride?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or not head then
		return
	end
	humanoid.UseJumpPower = false
	humanoid.WalkSpeed = Profile.walkSpeed(profile, boost)
	-- The client moves its own character, so it reads the ride's limits from these.
	if ride then
		local speed = Profile.rideSpeed(profile, ride)
		character:SetAttribute("RideSpeed", speed)
		character:SetAttribute("RideHeight", ride.height)
		if character:GetAttribute("RideName") ~= ride.name then
			RideModel.add(character, ride)
		end
		if ride.kind == "boar" then
			humanoid.WalkSpeed = speed
		end
	else
		RideModel.remove(character)
	end
	character:SetAttribute("RideName", if ride then ride.name else nil)
	character:SetAttribute("Ride", if ride then ride.kind else nil)
	humanoid.JumpHeight = Profile.jumpHeight(profile, boost)

	local tag = head:FindFirstChild("RoleTag")
	local label = if tag then tag:FindFirstChild("Label") :: TextLabel else addTag(head)
	local title = if profile.role == "none" then "" else `{TITLES[profile.role]} {Profile.roleLevel(profile)}`
	local poisoned = profile.health.status == "poisoned"
	local done = 0
	for _ in profile.awards do
		done += 1
	end
	local rank = Awards.RANKS[Awards.rank(done)].name
	label.Text = `{title}\n{if poisoned then "Poisoned" else rank}`
	label.TextColor3 = if poisoned then Color3.fromRGB(164, 222, 92) else Color3.fromRGB(248, 236, 208)
end

local poseCount = 0

-- Plays a short movement on every player's screen. "none" stops the current one.
function Body.pose(player: Player, name: string)
	if player.Character then
		poseCount += 1
		player.Character:SetAttribute("Pose", `{name} {poseCount}`)
	end
end

-- Also tells every screen which mushroom to put in the hand. A bad one hurts once it is swallowed.
function Body.eat(player: Player, mushroom: Mushroom.Mushroom)
	local character = player.Character
	if not character then
		return
	end
	local looks = mushroom.looks
	character:SetAttribute("Meal", `{mushroom.kind} {looks.cap} {looks.spots} {looks.gills}`)
	Body.pose(player, "eat")
	local pose = character:GetAttribute("Pose")
	if mushroom.poisonous then
		task.delay(Body.EAT_SECONDS, function()
			if player.Character == character and character:GetAttribute("Pose") == pose then
				Body.pose(player, "sick")
			end
		end)
	end
end

-- Lets other players press E on this one to see the potions for sale.
function Body.addStall(player: Player, onOpen: (buyer: Player, seller: Player) -> ())
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Stall"
	prompt.ActionText = "See potions"
	prompt.ObjectText = player.DisplayName
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Triggered:Connect(function(buyer)
		onOpen(buyer, player)
	end)
	prompt.Parent = root
end

function Body.setSelling(player: Player, selling: boolean)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local prompt = root and root:FindFirstChild("Stall")
	if prompt then
		(prompt :: ProximityPrompt).Enabled = selling
	end
end

return Body
