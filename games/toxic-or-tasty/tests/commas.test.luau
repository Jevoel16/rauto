local commas = require("../src/shared/commas")

for value, text in { [0] = "0", [999] = "999", [1_000] = "1,000", [123_456] = "123,456", [1_000_000] = "1,000,000" } do
	assert(commas(value) == text, `{value} is written as {text}`)
end
