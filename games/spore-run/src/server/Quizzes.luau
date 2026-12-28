local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quiz = require(ReplicatedStorage.Shared.Quiz)

local QuizBank = require(script.Parent.QuizBank)

local Notice = ReplicatedStorage.Remotes.Notice

local TEST_LOBBY_SECONDS = 30
-- A quiz for testers takes about 7 minutes, and the daily one comes first.
local KEEP_FREE_SECONDS = 720

local Quizzes = {}

local random = Random.new()
local show: Quiz.Show = { status = "idle" }
local isReminded = false
local onPrize: (Player, Quiz.Placing) -> ()

local function roll(most: number): number
	return random:NextInteger(1, most)
end

-- `news` marks the moments worth a message: the lobby opening, the reminder and the start.
function Quizzes.send(player: Player, news: string?)
	local view = Quiz.view(show, player.UserId, os.time())
	Notice:FireClient(player, { kind = "quiz", view = view, news = news })
end

local function sendAll(news: string?)
	for _, player in Players:GetPlayers() do
		Quizzes.send(player, news)
	end
end

local function open(seconds: number, day: number)
	local now = os.time()
	local questions = Quiz.pick(QuizBank.QUESTIONS, QuizBank.PHOTOS, day, roll)
	show = Quiz.open(show, questions, now + seconds)
	isReminded = seconds <= Quiz.REMIND_SECONDS
	sendAll("opened")
end

-- Starts one right away. Returns false while another runs or is about to.
function Quizzes.openTest(): boolean
	if show.status ~= "idle" or Quiz.startsIn(os.time()) <= KEEP_FREE_SECONDS then
		return false
	end
	-- Questions of another day, so it doesn't give away the ones of today.
	open(TEST_LOBBY_SECONDS, Quiz.day(os.time()) + roll(300))
	return true
end

function Quizzes.join(player: Player)
	if Quiz.join(show, player.UserId, player.DisplayName) then
		Quizzes.send(player)
	end
end

function Quizzes.answer(player: Player, number: any, choice: any)
	if Quiz.answer(show, player.UserId, number, choice) then
		Quizzes.send(player)
	end
end

function Quizzes.leave(player: Player)
	Quiz.leave(show, player.UserId)
end

function Quizzes.setUp(paid: typeof(onPrize))
	onPrize = paid
end

function Quizzes.tick()
	local now = os.time()
	if show.status == "idle" then
		local left = Quiz.startsIn(now)
		if left > 0 and left <= Quiz.LOBBY_SECONDS then
			open(left, Quiz.day(now))
		end
		return
	end
	if show.status == "lobby" and not isReminded and show.endsAt - now <= Quiz.REMIND_SECONDS then
		isReminded = true
		sendAll("reminder")
	end
	local before = show
	show = Quiz.tick(show, now)
	if show == before then
		return
	end
	sendAll(if before.status == "lobby" and show.status == "asking" then "started" else nil)
	if show.status == "results" then
		for _, placing in show.placings do
			local player = Players:GetPlayerByUserId(placing.userId)
			if player then
				-- Spawned, so a problem with one prize never costs the others theirs.
				task.spawn(onPrize, player, placing)
			end
		end
	end
end

return Quizzes
