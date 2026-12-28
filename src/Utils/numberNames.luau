--[=[
	@class numberNames
]=]

--[=[
	@within numberNames

	The names of `count` things renamed at once from what was typed:

	- `Door` gives `Door 1`, `Door 2`, and `Door_` gives `Door_1`, `Door_2`
	- `Door 5` starts from 5, and `Door 01` keeps its zeros
	- `Door # left` puts the number where the `#` is, and `##` makes it two digits long

	@param text string
	@param count number
	@return { string }
]=]
local function numberNames(text: string, count: number): { string }
	local names: { string } = {}
	local before, mark, after = string.match(text, "^(.-)(#+)(.*)$")
	local first = 1
	local width = 1

	if mark then
		width = #mark
	else
		local stem, digits = string.match(text, "^(.-)(%d+)$")
		after = ""

		if digits then
			before = stem
			first = tonumber(digits) or 1
			width = #digits
		else
			before = if string.match(text, "%w$") then `{text} ` else text
		end
	end

	for index = 1, count do
		names[index] = `{before}{string.format(`%0{width}d`, first + index - 1)}{after}`
	end

	return names
end

return numberNames
