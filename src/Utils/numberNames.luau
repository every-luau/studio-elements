--[=[
	@class numberNames
]=]

--[=[
	@interface Options
	@within numberNames
	.IsNumbered boolean? -- `false` gives the same name to all of them, unless there is a `#`
	.Separator string? -- what goes before the number, a space by default
	.First number? -- 1 by default
]=]
export type Options = { IsNumbered: boolean?, Separator: string?, First: number? }

--[=[
	@within numberNames

	The names of `count` things renamed at once from what was typed:

	- `Door` gives `Door 1`, `Door 2`, and `Door_` gives `Door_1`, `Door_2`
	- `Door 5` starts from 5, and `Door 01` keeps its zeros
	- `Door # left` puts the number where the `#` is, and `##` makes it two digits long

	@param text string
	@param count number
	@param options Options?
	@return { string }
]=]
local function numberNames(text: string, count: number, options: Options?): { string }
	local settings: Options = options or {}
	local names: { string } = {}
	local before, mark, after = string.match(text, "^(.-)(#+)(.*)$")
	local first = settings.First or 1
	local width = 1

	if not mark and settings.IsNumbered == false then
		return table.create(count, text)
	end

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
			before = if string.match(text, "%w$") then text .. (settings.Separator or " ") else text
		end
	end

	for index = 1, count do
		names[index] = `{before}{string.format(`%0{width}d`, first + index - 1)}{after}`
	end

	return names
end

return numberNames
