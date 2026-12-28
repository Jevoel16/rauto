local shorten = require("../src/shared/shorten")

local cases = {
	[0] = "0",
	[999] = "999",
	[1_000] = "1K",
	[2_499] = "2.4K",
	[999_999] = "999.9K",
	[1_500_000] = "1.5M",
}

for amount, expected in cases do
	assert(shorten(amount) == expected, `{amount} should show as {expected}, got {shorten(amount)}`)
end
