export type Status = "idle" | "lobby" | "asking" | "revealing" | "results"
export type Event = "opened" | "nobodyCame" | "started" | "closed" | "asked" | "finished" | "cleared"

-- How a question is written in the bank: the first option is the right one.
export type Written = { ask: string, askPhoto: string?, photo: string?, options: { string }, fact: string }
export type Question = { ask: string, photo: number, options: { string }, correct: number, fact: string }
-- `answer` is the option picked for the open question. It is counted when the question closes.
export type Entrant = { name: string, correct: number, answer: number? }
export type Entrants = { [number]: Entrant }
export type Prize = { coins: number, rolls: number }
export type Placing = { userId: number, name: string, correct: number, place: number, isWinner: boolean }
export type Show =
	{ status: "idle" }
	| { status: "lobby", endsAt: number, questions: { Question }, entrants: Entrants }
	| {
		status: "asking" | "revealing",
		endsAt: number,
		questions: { Question },
		entrants: Entrants,
		number: number,
	}
	| { status: "results", endsAt: number, placings: { Placing } }
type Roll = (most: number) -> number

local transitions: { [Status]: { [Event]: Status } } = {
	idle = { opened = "lobby" },
	lobby = { nobodyCame = "idle", started = "asking" },
	asking = { closed = "revealing" },
	revealing = { asked = "asking", finished = "results" },
	results = { cleared = "idle" },
}

local DAY = 86_400

local Quiz = {}

-- Every day at this UTC hour, on every server.
Quiz.HOUR = 12
Quiz.LOBBY_SECONDS = 300
Quiz.REMIND_SECONDS = 60
Quiz.ASK_SECONDS = 15
Quiz.REVEAL_SECONDS = 5
Quiz.RESULT_SECONDS = 25
Quiz.PHOTO_QUESTIONS = 8
Quiz.TEXT_QUESTIONS = 12
Quiz.QUESTIONS = Quiz.PHOTO_QUESTIONS + Quiz.TEXT_QUESTIONS
Quiz.COINS_EACH = 10
-- Without this, someone alone on a server wins with one right answer.
-- Passing gives a ride spin. The winner needs it too.
Quiz.LEAST_TO_PASS = 10
Quiz.TOP_PRIZE = { coins = 500, rolls = 1 }

function Quiz.next(status: Status, event: Event): Status?
	return transitions[status][event]
end

function Quiz.day(now: number): number
	return now // DAY
end

-- Seconds until the next daily start. 0 means right now.
function Quiz.startsIn(now: number): number
	return (Quiz.HOUR * 3_600 - now) % DAY
end

local function shuffle<T>(list: { T }, roll: Roll): { T }
	local new = table.clone(list)
	for index = #new, 2, -1 do
		local other = roll(index)
		new[index], new[other] = new[other], new[index]
	end
	return new
end

-- Walks through the list day by day, so nothing comes back until the rest has been used.
local function slice<T>(list: { T }, day: number, size: number): { T }
	local new = {}
	for index = 0, size - 1 do
		table.insert(new, list[(day * size + index) % #list + 1])
	end
	return new
end

function Quiz.pick(bank: { Written }, photos: { [string]: number }, day: number, roll: Roll): { Question }
	local withPhoto, textOnly = {}, {}
	for _, written in bank do
		table.insert(if written.photo then withPhoto else textOnly, written)
	end
	local picked = slice(withPhoto, day, Quiz.PHOTO_QUESTIONS)
	for _, written in slice(textOnly, day, Quiz.TEXT_QUESTIONS) do
		table.insert(picked, written)
	end
	local questions = {}
	for index, written in shuffle(picked, roll) do
		local options = shuffle(written.options, roll)
		-- 0 means the photo isn't uploaded yet, so the question describes it instead.
		local photo = if written.photo then photos[written.photo] else 0
		questions[index] = {
			ask = if photo ~= 0 and written.askPhoto then written.askPhoto else written.ask,
			photo = photo,
			options = options,
			correct = table.find(options, written.options[1]) :: number,
			fact = written.fact,
		}
	end
	return questions
end

local function enter(show: Show, event: Event, changes: { [string]: any }): Show
	local new: any = changes
	new.status = assert(Quiz.next(show.status, event), `a quiz can't go from {show.status} by {event}`)
	return new
end

function Quiz.open(show: Show, questions: { Question }, startsAt: number): Show
	return enter(show, "opened", { endsAt = startsAt, questions = questions, entrants = {} })
end

-- Joining late is fine. The questions already closed count as wrong.
function Quiz.join(show: Show, userId: number, name: string): boolean
	if show.status == "idle" or show.status == "results" or show.entrants[userId] then
		return false
	end
	show.entrants[userId] = { name = name, correct = 0, answer = nil }
	return true
end

function Quiz.leave(show: Show, userId: number)
	if show.status ~= "idle" and show.status ~= "results" then
		show.entrants[userId] = nil
	end
end

-- Takes one answer for each question. The number says which one the player was looking at.
function Quiz.answer(show: Show, userId: number, number: any, choice: any): boolean
	if show.status ~= "asking" or number ~= show.number then
		return false
	end
	local entrant = show.entrants[userId]
	if not entrant or entrant.answer or type(choice) ~= "number" or not show.questions[number].options[choice] then
		return false
	end
	entrant.answer = choice
	return true
end

-- Best first. Equal scores share a place. Everyone in first place wins, if they got enough right.
function Quiz.rank(entrants: Entrants): { Placing }
	local placings: { Placing } = {}
	for userId, entrant in entrants do
		table.insert(
			placings,
			{ userId = userId, name = entrant.name, correct = entrant.correct, place = 0, isWinner = false }
		)
	end
	table.sort(placings, function(a, b)
		if a.correct ~= b.correct then
			return a.correct > b.correct
		end
		return a.userId < b.userId
	end)
	for index, placing in placings do
		local above = placings[index - 1]
		placing.place = if above and above.correct == placing.correct then above.place else index
		placing.isWinner = placing.place == 1 and placing.correct >= Quiz.LEAST_TO_PASS
	end
	return placings
end

function Quiz.prize(placing: Placing): Prize
	if placing.isWinner then
		return Quiz.TOP_PRIZE
	end
	local rolls = if placing.correct >= Quiz.LEAST_TO_PASS then 1 else 0
	return { coins = placing.correct * Quiz.COINS_EACH, rolls = rolls }
end

local function everyoneAnswered(entrants: Entrants): boolean
	for _, entrant in entrants do
		if not entrant.answer then
			return false
		end
	end
	return next(entrants) ~= nil
end

local function ask(show: any, event: Event, number: number, now: number): Show
	for _, entrant in show.entrants do
		entrant.answer = nil
	end
	return enter(show, event, {
		endsAt = now + Quiz.ASK_SECONDS,
		questions = show.questions,
		entrants = show.entrants,
		number = number,
	})
end

-- Moves on when the time is up, or sooner once everyone has answered. Otherwise returns the same show.
function Quiz.tick(show: Show, now: number): Show
	if show.status == "idle" then
		return show
	end
	local isOver = now >= show.endsAt
	if show.status == "asking" then
		if not isOver and not everyoneAnswered(show.entrants) then
			return show
		end
		for _, entrant in show.entrants do
			if entrant.answer == show.questions[show.number].correct then
				entrant.correct += 1
			end
		end
		return enter(show, "closed", {
			endsAt = now + Quiz.REVEAL_SECONDS,
			questions = show.questions,
			entrants = show.entrants,
			number = show.number,
		})
	elseif not isOver then
		return show
	elseif show.status == "lobby" then
		if next(show.entrants) == nil then
			return enter(show, "nobodyCame", {})
		end
		return ask(show, "started", 1, now)
	elseif show.status == "revealing" then
		if show.number < #show.questions then
			return ask(show, "asked", show.number + 1, now)
		end
		return enter(show, "finished", { endsAt = now + Quiz.RESULT_SECONDS, placings = Quiz.rank(show.entrants) })
	end
	return enter(show, "cleared", {})
end

-- Sorted, so the list doesn't give away which question comes when.
local function photosIn(questions: { Question }): { number }
	local photos = {}
	for _, question in questions do
		if question.photo ~= 0 then
			table.insert(photos, question.photo)
		end
	end
	table.sort(photos)
	return photos
end

-- What one player's device may know. The right answer is only in it after the question closes.
function Quiz.view(show: Show, userId: number, now: number): any
	if show.status == "idle" then
		return { status = "idle" }
	end
	local view: any = { status = show.status, secondsLeft = math.max(0, show.endsAt - now) }
	if show.status == "results" then
		view.placings = show.placings
		return view
	end
	local entrant = show.entrants[userId]
	view.joined = entrant ~= nil
	if show.status == "lobby" then
		-- Loaded while they wait, so a slow connection doesn't cost answering time.
		view.photos = if entrant then photosIn(show.questions) else nil
		return view
	end
	view.number = show.number
	if entrant then
		local question = show.questions[show.number]
		view.score = entrant.correct
		view.answer = entrant.answer
		view.ask, view.photo, view.options = question.ask, question.photo, question.options
		if show.status == "revealing" then
			view.correct, view.fact = question.correct, question.fact
		end
	end
	return view
end

return Quiz
