local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Awards = require(ReplicatedStorage.Shared.Awards)
local Finder = require(ReplicatedStorage.Shared.Finder)

local Ui = require(script.Parent.Ui)

local AwardsPage = {}

local function commas(value: number): string
	local text = string.reverse(tostring(value))
	text = string.gsub(text, "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(text), "^,", ""))
end

local function addBar(parent: Instance, order: number, share: number)
	local back = Ui.make("Frame", parent, {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = Ui.MOSS,
	})
	Ui.corner(back, 4)
	if share > 0 then
		Ui.corner(Ui.make("Frame", back, { Size = UDim2.fromScale(share, 1), BackgroundColor3 = Ui.AMBER }), 4)
	end
end

local function addRank(card: Frame, done: number)
	local place = Awards.rank(done)
	local rank, following = Awards.RANKS[place], Awards.RANKS[place + 1]
	Ui.text(card, rank.name, { LayoutOrder = 1, Font = Ui.TITLE, TextSize = 22, TextColor3 = Ui.AMBER })
	Ui.text(card, `{done} of {#Awards.LIST} achievements`, { LayoutOrder = 2, TextSize = 18 })
	addBar(card, 3, done / #Awards.LIST)
	if following then
		Ui.text(card, `{following.needs - done} more to become {following.name}`, {
			LayoutOrder = 4,
			TextColor3 = Ui.MUTED,
		})
	end
end

-- Returns how many cards are shown.
function AwardsPage.draw(row: (number) -> Frame, progress: { number }, find: Finder.Find): number
	if not Finder.isOn(find) then
		addRank(row(1), Awards.countDone(progress))
	end
	local shown = 0
	for index, award in Awards.LIST do
		local count = progress[index]
		local isDone = count >= award.goal
		local entry = { words = { award.name, award.about }, tags = { if isDone then "Done" else "To do" } }
		if not Finder.keeps(find, entry) then
			continue
		end
		shown += 1
		local card = row(index + 1)
		Ui.text(
			card,
			award.name,
			{ LayoutOrder = 1, TextSize = 18, TextColor3 = if isDone then Ui.AMBER else Ui.CREAM }
		)
		Ui.text(card, award.about, { LayoutOrder = 2 })
		if not isDone and award.goal > 1 then
			addBar(card, 3, count / award.goal)
		end
		local state = if isDone
			then "Done"
			elseif award.goal > 1 then `{commas(count)} of {commas(award.goal)}`
			else "Not yet"
		Ui.text(card, `{state}, {commas(award.coins)} coins`, { LayoutOrder = 4, TextSize = 14, TextColor3 = Ui.MUTED })
	end
	return shown
end

return AwardsPage
