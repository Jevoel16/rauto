local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Awards = require(ReplicatedStorage.Shared.Awards)
local Path = require(ReplicatedStorage.Shared.Path)
local Profile = require(ReplicatedStorage.Shared.Profile)
local Rides = require(ReplicatedStorage.Shared.Rides)

local RideModel = require(script.Parent.RideModel)
local Testers = require(script.Parent.Testers)

local JUMP = 7.2

local Body = {}

local function addTag(head: Instance): TextLabel
	local tag = Instance.new("BillboardGui")
	tag.Name = "RankTag"
	tag.Size = UDim2.fromOffset(180, 44)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0)
	tag.MaxDistance = 70
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 18
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.TextStrokeTransparency = 0.5
	label.Parent = tag
	tag.Parent = head
	return label
end

export type Section = { index: number, since: number }

-- What this player walks right now, after the section and the ride.
function Body.speed(profile: Profile.Profile, boosts: Profile.Boosts, ride: Rides.Ride?, section: Section?): number
	local strength = Profile.debuffStrength(profile, boosts, ride)
	local pace = if section then Path.pace(section.index, os.clock() - section.since, strength) else 1
	return Profile.walkSpeed(profile, boosts, ride) * pace
end

-- Makes the character match the profile: movement and the tag above the head.
function Body.update(
	player: Player,
	profile: Profile.Profile,
	boosts: Profile.Boosts,
	ride: Rides.Ride?,
	section: Section?,
	isStunned: boolean
)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	if not humanoid or not head then
		return
	end
	local speed = if isStunned then 0 else Body.speed(profile, boosts, ride, section)
	humanoid.UseJumpPower = false
	humanoid.WalkSpeed = speed
	local isScorched = section ~= nil and Path.SECTIONS[section.index].effect == "scorched"
	humanoid.JumpHeight = if isStunned or isScorched then 0 else JUMP
	-- The rest of a debuff happens on the player's own screen.
	character:SetAttribute("Section", if section then section.index else nil)
	character:SetAttribute("Debuff", Profile.debuffStrength(profile, boosts, ride))
	-- The client moves its own character, so it reads the ride's limits from these.
	if ride then
		character:SetAttribute("RideSpeed", speed)
		character:SetAttribute("RideHeight", Rides.HEIGHT)
		if character:GetAttribute("RideName") ~= ride.name then
			RideModel.add(character, ride)
		end
	else
		RideModel.remove(character)
	end
	character:SetAttribute("RideName", if ride then ride.name else nil)
	character:SetAttribute("Ride", if ride then ride.kind else nil)

	local tag = head:FindFirstChild("RankTag")
	local label = if tag then tag:FindFirstChild("Label") :: TextLabel else addTag(head)
	local rank = Awards.RANKS[Awards.rank(Awards.countDone(Awards.progress(profile)))].name
	local title = Testers.titleOf(player.UserId)
	label.Text = if title then `{title}\n{rank}` else rank
	label.TextColor3 = Color3.fromRGB(248, 236, 208)
end

local poseCount = 0

-- Plays a short movement on every player's screen. "none" stops the current one.
function Body.pose(player: Player, name: string)
	if player.Character then
		poseCount += 1
		player.Character:SetAttribute("Pose", `{name} {poseCount}`)
	end
end

-- The last pose that was asked for, or nil.
function Body.poseOf(player: Player): string?
	local pose = player.Character and player.Character:GetAttribute("Pose") :: string?
	return if pose then string.split(pose, " ")[1] else nil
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
