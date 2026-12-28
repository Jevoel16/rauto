export type Holiday = { name: string, month: number, from: number, to: number }

-- Portals open on these days, by UTC date. Change or add rows freely.
local LIST: { Holiday } = {
	{ name = "New Year", month = 1, from = 1, to = 2 },
	{ name = "Valentine's Day", month = 2, from = 13, to = 15 },
	{ name = "Labour Day", month = 5, from = 1, to = 1 },
	{ name = "Halloween", month = 10, from = 25, to = 31 },
	{ name = "Christmas", month = 12, from = 20, to = 26 },
	{ name = "New Year's Eve", month = 12, from = 30, to = 31 },
}

local Holidays = { LIST = LIST }

function Holidays.on(month: number, day: number): string?
	for _, holiday in LIST do
		if holiday.month == month and day >= holiday.from and day <= holiday.to then
			return holiday.name
		end
	end
	return nil
end

return Holidays
