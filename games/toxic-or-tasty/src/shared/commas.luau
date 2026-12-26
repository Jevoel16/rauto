-- 12345 becomes "12,345".
return function(value: number): string
	local text = string.reverse(tostring(value))
	text = string.gsub(text, "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(text), "^,", ""))
end
