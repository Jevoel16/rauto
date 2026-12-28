local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Garden = require(ReplicatedStorage.Shared.Garden)
local Profile = require(ReplicatedStorage.Shared.Profile)
local shorten = require(ReplicatedStorage.Shared.shorten)

local Testers = require(script.Parent.Testers)

local ROWS = 8
-- Read a few more, because testers are left out.
local SPARE = 12

type Row = { userId: number, score: number }

local function kindsFound(profile: Profile.Profile): number
	local count = 0
	for _ in profile.notebook do
		count += 1
	end
	return count
end

-- "part" is the name of the board in the map.
local BOARDS = {
	{
		part = "Witches",
		title = "Top gardens",
		unit = "a second",
		store = "TopGardens",
		score = function(profile: Profile.Profile)
			return Garden.income(profile.garden)
		end,
	},
	{
		part = "Foragers",
		title = "Top brewers",
		unit = "potions",
		store = "TopBrewers",
		score = function(profile: Profile.Profile)
			return profile.tallies.brewed or 0
		end,
	},
	{ part = "Collectors", title = "Top collectors", unit = "kinds", store = "TopCollectors", score = kindsFound },
}

local canSave = not (RunService:IsStudio() and game.GameId == 0)
local names: { [number]: string } = {}
local sent: { [string]: number } = {}

local Boards = {}

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return player.Name
	end
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if not ok then
			return "Someone"
		end
		names[userId] = name
	end
	return names[userId]
end

local function saved(store: string): { Row }
	local rows = {}
	if not canSave then
		return rows
	end
	local ok, problem = pcall(function()
		local pages = DataStoreService:GetOrderedDataStore(store):GetSortedAsync(false, ROWS + SPARE)
		for _, entry in pages:GetCurrentPage() do
			table.insert(rows, { userId = tonumber(entry.key) :: number, score = entry.value })
		end
	end)
	if not ok then
		warn(`Couldn't read the {store} leaderboard: {problem}`)
	end
	return rows
end

-- Free coins would beat everyone who played for theirs.
local function isLeftOut(userId: number, profile: Profile.Profile?): boolean
	return Testers.has(userId) or (profile ~= nil and profile.isTester)
end

function Boards.write(userId: number, profile: Profile.Profile)
	if not canSave then
		return
	end
	if isLeftOut(userId, profile) then
		-- Also what they reached before they were a tester.
		for _, board in BOARDS do
			local key = `{board.store} {userId}`
			if
				sent[key] ~= 0
				and pcall(function()
					DataStoreService:GetOrderedDataStore(board.store):RemoveAsync(tostring(userId))
				end)
			then
				sent[key] = 0
			end
		end
		return
	end
	for _, board in BOARDS do
		local score, key = board.score(profile), `{board.store} {userId}`
		if sent[key] ~= score then
			local ok = pcall(function()
				DataStoreService:GetOrderedDataStore(board.store):SetAsync(tostring(userId), score)
			end)
			if ok then
				sent[key] = score
			end
		end
	end
end

local function label(parent: Instance, text: string, y: number, height: number, side: Enum.TextXAlignment): TextLabel
	local new = Instance.new("TextLabel")
	new.BackgroundTransparency = 1
	new.Position = UDim2.fromScale(0.06, y)
	new.Size = UDim2.fromScale(0.88, height)
	new.Font = Enum.Font.BuilderSansBold
	new.TextScaled = true
	new.TextColor3 = Color3.fromRGB(246, 236, 212)
	new.TextXAlignment = side
	new.Text = text
	new.Parent = parent
	return new
end

local function draw(board: typeof(BOARDS[1]), rows: { Row })
	local part = Workspace.Map.Camp.Leaderboards:FindFirstChild(board.part)
	if not part then
		return
	end
	local old = part:FindFirstChild("Scores")
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Scores"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	label(gui, board.title, 0.03, 0.12, Enum.TextXAlignment.Center).Font = Enum.Font.FredokaOne
	if #rows == 0 then
		label(gui, "Nobody yet", 0.45, 0.09, Enum.TextXAlignment.Center)
	end
	for place, row in rows do
		local y = 0.18 + (place - 1) * 0.1
		label(gui, `{place}. {nameOf(row.userId)}`, y, 0.075, Enum.TextXAlignment.Left)
		label(gui, `{shorten(row.score)} {board.unit}`, y, 0.075, Enum.TextXAlignment.Right)
	end
	gui.Parent = part
	if old then
		old:Destroy()
	end
end

-- Mixes the saved scores with the players here now, whose scores are newer.
function Boards.refresh(here: { [number]: Profile.Profile })
	for _, board in BOARDS do
		local scores: { [number]: number } = {}
		for _, row in saved(board.store) do
			if not isLeftOut(row.userId, here[row.userId]) then
				scores[row.userId] = row.score
			end
		end
		for userId, profile in here do
			if not isLeftOut(userId, profile) then
				scores[userId] = board.score(profile)
			end
		end
		local rows: { Row } = {}
		for userId, score in scores do
			if score > 0 then
				table.insert(rows, { userId = userId, score = score })
			end
		end
		table.sort(rows, function(a, b)
			return if a.score == b.score then a.userId < b.userId else a.score > b.score
		end)
		draw(board, table.move(rows, 1, math.min(#rows, ROWS), 1, {}))
	end
end

return Boards
