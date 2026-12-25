local QuizBank = require("../src/server/QuizBank")

-- No advice about real mushrooms, and none of the words Roblox's rules make risky.
local BANNED = {
	"eat",
	"eaten",
	"edible",
	"inedible",
	"poison",
	"poisonous",
	"toxic",
	"deadly",
	"safe",
	"taste",
	"tasty",
	"cook",
	"delicious",
	"shroom",
	"high",
	"trip",
	"magic",
	"drug",
}

local function check(text: string, most: number)
	assert(#text > 0 and #text <= most, `too long for a phone ({#text}): {text}`)
	for word in string.gmatch(string.lower(text), "%a+") do
		assert(not table.find(BANNED, word), `"{word}" isn't allowed: {text}`)
	end
end

local seen, used = {}, {}
for _, question in QuizBank.QUESTIONS :: { any } do
	assert(not seen[question.ask], `written twice: {question.ask}`)
	seen[question.ask] = true
	assert(not seen[question.fact], `the same fact twice: {question.fact}`)
	seen[question.fact] = true
	check(question.ask, 90)
	check(question.fact, 110)
	assert(#question.options == 4, `needs four options: {question.ask}`)
	local options = {}
	for _, option in question.options do
		check(option, 30)
		assert(not options[option], `the same option twice: {question.ask}`)
		options[option] = true
	end
	assert((question.photo == nil) == (question.askPhoto == nil), `needs both photo fields: {question.ask}`)
	if question.photo then
		assert(QuizBank.PHOTOS[question.photo], `unknown photo: {question.photo}`)
		check(question.askPhoto, 90)
		used[question.photo] = true
	end
end
for photo in QuizBank.PHOTOS do
	assert(used[photo], `no question uses {photo}`)
end
