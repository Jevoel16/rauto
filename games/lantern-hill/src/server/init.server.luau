local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passes = require(ReplicatedStorage.Shared.Passes)
local Session = require(ReplicatedStorage.Shared.Session)
local Tycoon = require(ReplicatedStorage.Shared.Tycoon)

local Plots = require(script.Plots)
local Saves = require(script.Saves)

local AUTOSAVE_SECONDS = 60

type PlayerSession = {
	status: Session.Status,
	save: Tycoon.Save,
	waiting: number,
	hasDouble: boolean,
	plot: Plots.Plot?,
}

local sessions: { [Player]: PlayerSession } = {}
local pendingSaves = 0

local function send(session: PlayerSession, event: Session.Event): boolean
	local status = Session.next(session.status, event)
	if not status then
		return false
	end
	session.status = status
	return true
end

local function playing(player: Player): PlayerSession?
	local session = sessions[player]
	return if session and session.status == "playing" then session else nil
end

-- The client reads these attributes to draw the UI.
local function publish(player: Player, session: PlayerSession)
	local build = Tycoon.nextBuild(session.save)
	player:SetAttribute("Coins", session.save.coins)
	player:SetAttribute("Waiting", session.waiting)
	player:SetAttribute("Income", Tycoon.income(session.save, session.hasDouble))
	player:SetAttribute("HasDouble", session.hasDouble)
	player:SetAttribute("NextName", if build then build.name else nil)
	player:SetAttribute("NextPrice", if build then build.price else nil)

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Coins.Value = session.save.coins
	end
end

local function addLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = leaderstats
	leaderstats.Parent = player
end

local function onBuy(player: Player)
	local session = playing(player)
	local save = session and Tycoon.buyNext(session.save)
	if session and save then
		session.save = save
		Plots.show(session.plot :: Plots.Plot, save.built)
		publish(player, session)
	end
end

local function onCollect(player: Player)
	local session = playing(player)
	if session and session.waiting > 0 then
		session.save = Tycoon.collect(session.save, session.waiting)
		session.waiting = 0
		publish(player, session)
	end
end

local function spawnOnPlot(player: Player, plot: Plots.Plot)
	player:LoadCharacterAsync()
	local character = player.Character
	if not character then
		return
	end
	character:PivotTo(plot.spawn.CFrame + Vector3.new(0, 4, 0))
	character:WaitForChild("Humanoid").Died:Once(function()
		task.wait(Players.RespawnTime)
		if playing(player) then
			spawnOnPlot(player, plot)
		end
	end)
end

local function ownsDouble(player: Player): boolean
	if Passes.doubleCoins == 0 then
		return false
	end
	local ok, owned = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Passes.doubleCoins)
	end)
	return ok and owned
end

local function onJoin(player: Player)
	if sessions[player] then
		return
	end
	local session: PlayerSession = {
		status = "loading",
		save = Tycoon.newSave(),
		waiting = 0,
		hasDouble = false,
		plot = nil,
	}
	sessions[player] = session

	local ok, result = Saves.load(player.UserId)
	local hasDouble = ownsDouble(player)
	if session.status ~= "loading" then
		return
	end
	if not ok then
		warn(`Couldn't load player {player.UserId}: {result}`)
		send(session, "loadFailed")
		player:Kick("Your progress couldn't be loaded. It's safe. Please rejoin in a minute.")
		return
	end
	local plot = Plots.claim(player)
	if not plot then
		send(session, "loadFailed")
		player:Kick("This server has no free plot. Please join another one.")
		return
	end

	session.save = result
	session.hasDouble = session.hasDouble or hasDouble
	session.plot = plot
	send(session, "loaded")
	addLeaderstats(player)
	Plots.show(plot, session.save.built)
	publish(player, session)
	spawnOnPlot(player, plot)
end

local function onLeave(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local wasPlaying = session.status == "playing"
	send(session, "left")
	sessions[player] = nil
	if session.plot then
		Plots.clear(session.plot)
	end
	if wasPlaying then
		pendingSaves += 1
		Saves.writeFinal(player.UserId, Tycoon.collect(session.save, session.waiting))
		pendingSaves -= 1
	end
end

Plots.setUp(onBuy, onCollect)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local session = sessions[player]
	if session and purchased and passId ~= 0 and passId == Passes.doubleCoins then
		session.hasDouble = true
		if session.status == "playing" then
			publish(player, session)
		end
	end
end)

Players.PlayerAdded:Connect(onJoin)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onJoin, player)
end

game:BindToClose(function()
	for _, player in Players:GetPlayers() do
		task.spawn(onLeave, player)
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)

local seconds = 0
while true do
	task.wait(1)
	seconds += 1
	for player, session in sessions do
		if session.status == "playing" then
			session.waiting = Tycoon.fill(session.waiting, Tycoon.income(session.save, session.hasDouble))
			publish(player, session)
			if seconds % AUTOSAVE_SECONDS == 0 then
				task.spawn(Saves.autosave, player.UserId, session.save)
			end
		end
	end
end
