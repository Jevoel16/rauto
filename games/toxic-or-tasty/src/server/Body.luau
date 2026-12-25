local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Profile = require(ReplicatedStorage.Shared.Profile)

local TITLES = { witch = "Witch", forager = "Forager" }

local Body = {}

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
function Body.update(player: Player, profile: Profile.Profile, boost: Profile.Boost?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or not head then
		return
	end
	humanoid.UseJumpPower = false
	humanoid.WalkSpeed = Profile.walkSpeed(profile, boost)
	humanoid.JumpHeight = Profile.jumpHeight(profile, boost)

	local tag = head:FindFirstChild("RoleTag")
	local label = if tag then tag:FindFirstChild("Label") :: TextLabel else addTag(head)
	local title = if profile.role == "none" then "" else `{TITLES[profile.role]} {Profile.roleLevel(profile)}`
	local poisoned = profile.health.status == "poisoned"
	label.Text = if poisoned then `{title}\nPoisoned` else title
	label.TextColor3 = if poisoned then Color3.fromRGB(164, 222, 92) else Color3.fromRGB(248, 236, 208)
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
