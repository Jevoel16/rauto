local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemParts = require(ReplicatedStorage.Shared.ItemParts)
local Items = require(ReplicatedStorage.Shared.Items)

local Carry = {}

local function build(item: Items.Item): Tool
	local tool = Instance.new("Tool")
	tool.Name = item.name
	tool.CanBeDropped = false
	tool.ManualActivationOnly = true
	tool:SetAttribute("Item", item.id)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.one * 0.3
	handle.Transparency = 1
	handle.CanCollide = false
	handle.CanTouch = false
	handle.CanQuery = false
	handle.Massless = true
	handle.Parent = tool
	for _, child in ItemParts.build(item.id):GetChildren() do
		local part = child :: BasePart
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = part
		part.Anchored = false
		part.Parent = tool
	end
	return tool
end

-- The items are only for show in the hand. Everything they open is checked by the server on its own.
function Carry.give(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	for _, item in Items do
		if not backpack:FindFirstChild(item.name) then
			build(item).Parent = backpack
		end
	end
end

return Carry
