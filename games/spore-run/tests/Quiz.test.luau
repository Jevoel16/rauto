local Quiz = require("../src/shared/Quiz")
local QuizBank = require("../src/server/QuizBank")

local function roll(most: number): number
	return math.random(1, most)
end

local moves: { [string]: { [string]: string } } = {
	idle = { opened = "lobby" },
	lobby = { nobodyCame = "idle", started = "asking" },
	asking = { closed = "revealing" },
	revealing = { asked = "asking", finished = "results" },
	results = { cleared = "idle" },
}
for status in moves do
	for _, event in { "opened", "nobodyCame", "started", "closed", "asked", "finished", "cleared" } do
		assert(Quiz.next(status :: any, event :: any) == moves[status][event], `{status} by {event}`)
	end
end

local NOON = 20_000 * 86_400 + 12 * 3_600
assert(Quiz.startsIn(NOON) == 0, "starts at noon UTC")
assert(Quiz.startsIn(NOON - 300) == 300, "five minutes before")
assert(Quiz.startsIn(NOON + 1) == 86_399, "then waits a day")
assert(Quiz.day(NOON) == Quiz.day(NOON + 1_800), "the whole quiz is on one day")

-- By fact, because many photo questions ask the same thing.
local function facts(questions: { Quiz.Question }): { [string]: boolean }
	local set = {}
	for _, question in questions do
		set[question.fact] = true
	end
	return set
end

local rightAnswers = {}
for _, written in QuizBank.QUESTIONS do
	rightAnswers[written.fact] = written.options[1]
end
for day = 0, 60 do
	local questions = Quiz.pick(QuizBank.QUESTIONS :: any, QuizBank.PHOTOS, day, roll)
	assert(#questions == 20, "twenty questions")
	local today, count = facts(questions), 0
	for _ in today do
		count += 1
	end
	assert(count == 20, "no question twice in one quiz")
	for fact in facts(Quiz.pick(QuizBank.QUESTIONS :: any, QuizBank.PHOTOS, day + 1, roll)) do
		assert(not today[fact], `asked two days in a row: {fact}`)
	end
	local photos = 0
	for _, question in questions do
		photos += if question.photo ~= 0 then 1 else 0
		assert(question.options[question.correct] == rightAnswers[question.fact], "shuffling keeps the right answer")
	end
	assert(photos == Quiz.PHOTO_QUESTIONS, "every photo question has its photo")
end

local one = { { ask = "text", askPhoto = "photo", photo = "a", options = { "1", "2", "3", "4" }, fact = "" } }
one[2] = { ask = "plain", options = { "1", "2", "3", "4" }, fact = "" } :: any
local sawPhoto = false
for _, question in Quiz.pick(one :: any, { a = 77 }, 0, roll) do
	if question.photo == 77 then
		sawPhoto = true
		assert(question.ask == "photo", "asks about the photo when there is one")
	else
		assert(question.ask == "plain", "a text question stays text")
	end
end
assert(sawPhoto, "uses the uploaded photo")
for _, question in Quiz.pick(one :: any, { a = 0 }, 0, roll) do
	assert(question.photo == 0 and question.ask ~= "photo", "describes it in words without a photo")
end

local function question(): Quiz.Question
	return { ask = "?", photo = 0, options = { "a", "b", "c", "d" }, correct = 2, fact = "f" }
end
local IDLE: Quiz.Show = { status = "idle" }

local empty = Quiz.open(IDLE, { question() }, 100)
assert(Quiz.tick(empty, 99) == empty, "waits for the start")
assert(Quiz.tick(empty, 100).status == "idle", "nobody came")
assert(not pcall(Quiz.open, empty, { question() }, 100), "can't open twice")
assert(not Quiz.join(IDLE, 1, "A"), "can't join without a quiz")

local pictured = { question(), question(), question() }
pictured[1].photo, pictured[3].photo = 9, 4
local waiting = Quiz.open(IDLE, pictured, 100)
assert(Quiz.view(waiting, 1, 50).photos == nil, "no photos before joining")
Quiz.join(waiting, 1, "A")
local early = Quiz.view(waiting, 1, 50)
assert(#early.photos == 2 and early.photos[1] == 4 and early.photos[2] == 9, "photos to load, not in question order")
assert(early.questions == nil and early.ask == nil, "but no questions")

local show = Quiz.open(IDLE, { question(), question() }, 100)
assert(Quiz.join(show, 1, "A") and Quiz.join(show, 2, "B") and Quiz.join(show, 3, "C"), "three join")
assert(not Quiz.join(show, 1, "A"), "can't join twice")
assert(not Quiz.answer(show, 1, 1, 2), "can't answer in the lobby")
show = Quiz.tick(show, 100)
assert(show.status == "asking" and show.endsAt == 100 + Quiz.ASK_SECONDS, "asks the first question")

for _, bad in { 0, 5, 1.5, -1, "2", 0 / 0, {}, true } :: { any } do
	assert(not Quiz.answer(show, 1, 1, bad), "rejects a strange choice")
end
assert(not Quiz.answer(show, 1, nil, 2), "rejects a missing choice")
assert(not Quiz.answer(show, 1, 2, 2), "rejects an answer to another question")
assert(not Quiz.answer(show, 9, 1, 2), "rejects someone who didn't join")
assert(Quiz.answer(show, 1, 1, 2), "takes an answer")
assert(not Quiz.answer(show, 1, 1, 3), "only one answer each")

local secret = Quiz.view(show, 1, 101)
assert(secret.answer == 2 and secret.score == 0, "shows the pick, not whether it was right")
assert(secret.correct == nil and secret.fact == nil and secret.questions == nil, "the answer stays on the server")
assert(Quiz.view(show, 9, 101).ask == nil, "watchers get no question")

Quiz.answer(show, 2, 1, 1)
assert(Quiz.tick(show, 101) == show, "waits for the third player")
Quiz.leave(show, 3)
show = Quiz.tick(show, 102)
assert(show.status == "revealing", "closes early once everyone still here has answered")
assert(Quiz.view(show, 1, 102).correct == 2 and Quiz.view(show, 1, 102).score == 1, "then shows the answer")
assert(not Quiz.answer(show, 2, 1, 2), "too late to answer")

show = Quiz.tick(show, 102 + Quiz.REVEAL_SECONDS)
assert(show.status == "asking" and show.number == 2, "asks the second question")
assert(Quiz.view(show, 1, 110).answer == nil, "with a fresh answer")
assert(Quiz.join(show, 4, "D"), "late players can still join")
Quiz.answer(show, 1, 2, 2)
show = Quiz.tick(show, 200)
assert(show.status == "revealing", "closes when the time is up")
show = Quiz.tick(show, 300)
assert(show.status == "results" and #show.placings == 3, "finishes")
assert(show.placings[1].userId == 1 and show.placings[1].correct == 2, "the best score is first")
assert(Quiz.tick(show, 400).status == "idle", "clears the results")

local function entrant(name: string, correct: number): Quiz.Entrant
	return { name = name, correct = correct, answer = nil }
end
local tied = Quiz.rank({ entrant("A", 7), entrant("B", 12), entrant("C", 12), entrant("D", 0) })
assert(tied[1].place == 1 and tied[2].place == 1 and tied[1].isWinner and tied[2].isWinner, "a tie shares first place")
assert(tied[3].place == 3 and not tied[3].isWinner, "the next one is third")
assert(Quiz.prize(tied[2]).rolls == 1 and Quiz.prize(tied[2]).coins == 500, "both get the whole top prize")
assert(Quiz.prize(tied[3]).coins == 70 and Quiz.prize(tied[3]).rolls == 0, "others are paid for each right answer")
assert(Quiz.rank({ entrant("A", Quiz.LEAST_TO_PASS) })[1].isWinner, "enough right answers win alone")
local short = Quiz.rank({ entrant("A", Quiz.LEAST_TO_PASS - 1) })[1]
assert(short.place == 1 and not short.isWinner, "first place with too few doesn't win")
assert(Quiz.prize(short).coins == 90 and Quiz.prize(short).rolls == 0, "but is still paid for each right answer")
assert(Quiz.COINS_EACH * Quiz.QUESTIONS < Quiz.TOP_PRIZE.coins, "winning always pays more")
local passed = Quiz.prize({ userId = 1, name = "A", correct = Quiz.LEAST_TO_PASS, place = 2, isWinner = false })
assert(passed.rolls == 1 and passed.coins == 100, "everyone who passes gets a spin")
