local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Shared.Passes)
local shorten = require(ReplicatedStorage.Shared.shorten)

local INK = Color3.fromRGB(43, 32, 54)
local PAPER = Color3.fromRGB(255, 226, 168)

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Workshop"
gui.ResetOnSpawn = false

local function round(parent: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = parent
end

local status = Instance.new("TextLabel")
status.AnchorPoint = Vector2.new(0.5, 0)
status.Position = UDim2.new(0.5, 0, 0, 8)
status.Size = UDim2.fromOffset(300, 64)
status.BackgroundColor3 = INK
status.BackgroundTransparency = 0.15
status.TextColor3 = PAPER
status.Font = Enum.Font.GothamMedium
status.TextSize = 16
status.Text = "Loading your workshop"
round(status)
status.Parent = gui

local double = Instance.new("TextButton")
double.AnchorPoint = Vector2.new(0, 0.5)
double.Position = UDim2.new(0, 12, 0.5, 0)
double.Size = UDim2.fromOffset(112, 48)
double.BackgroundColor3 = PAPER
double.TextColor3 = INK
double.Font = Enum.Font.GothamBold
double.TextSize = 16
double.Text = "2x Coins"
double.Visible = false
round(double)
double.Parent = gui

local function draw()
	local coins = player:GetAttribute("Coins")
	if not coins then
		return
	end
	local name, price = player:GetAttribute("NextName"), player:GetAttribute("NextPrice")
	local goal = "Every lantern is lit!"
	if name then
		goal = if price == 0 then `Step on the {name} pad` else `Next: {name}, {shorten(price)} coins`
	end
	local income, waiting = player:GetAttribute("Income"), player:GetAttribute("Waiting")
	status.Text = `{shorten(coins)} coins  (+{shorten(income)}/s)\n{shorten(waiting)} to collect\n{goal}`
	double.Visible = Passes.doubleCoins ~= 0 and not player:GetAttribute("HasDouble")
end

double.Activated:Connect(function()
	MarketplaceService:PromptGamePassPurchase(player, Passes.doubleCoins)
end)

player.AttributeChanged:Connect(draw)
draw()
gui.Parent = player:WaitForChild("PlayerGui")
