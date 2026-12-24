local UNITS = { { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

local function shorten(amount: number): string
	for _, unit in UNITS do
		local size, letter = unit[1], unit[2]
		if amount >= size then
			-- Rounds down, so it never shows more than the player has.
			local value = string.format("%.1f", math.floor(amount / size * 10) / 10)
			return string.gsub(value, "%.0$", "") .. letter
		end
	end
	return tostring(math.floor(amount))
end

return shorten
