--[=[
	@class evaluate
]=]

const NUMBER_PATTERNS = {
	"%d+%.?%d*[eE][%+%-]?%d+",
	"%.%d+[eE][%+%-]?%d+",
	"%d+%.?%d*",
	"%.%d+",
}

local function isFinite(value: number): boolean
	return value == value and math.abs(value) < math.huge
end

local function calculate(text: string): number
	local position = 1

	local function take(pattern: string): string?
		local first, last = string.find(text, `^%s*{pattern}`, position)
		if not first or not last then
			return nil
		end

		position = last + 1

		return string.match(string.sub(text, first, last), "%S+")
	end

	local parseSum: () -> number

	local function parseAtom(): number
		if take("%(") then
			local value = parseSum()
			assert(take("%)"), "missing parenthesis")

			return value
		end

		if take("pi") then
			return math.pi
		end

		for _, pattern in NUMBER_PATTERNS do
			local digits = take(pattern)
			if digits then
				return tonumber(digits) :: number
			end
		end

		error("expected a number")
	end

	local function parseSigned(): number
		if take("%-") then
			return -parseSigned()
		elseif take("%+") then
			return parseSigned()
		end

		local base = parseAtom()
		return if take("%^") then base ^ parseSigned() else base
	end

	local function parseProduct(): number
		local value = parseSigned()
		while true do
			if take("%*") then
				value *= parseSigned()
			elseif take("/") then
				value /= parseSigned()
			elseif take("%%") then
				value %= parseSigned()
			else
				return value
			end
		end
	end

	function parseSum(): number
		local value = parseProduct()
		while true do
			if take("%+") then
				value += parseProduct()
			elseif take("%-") then
				value -= parseProduct()
			else
				return value
			end
		end
	end

	local result = parseSum()
	assert(string.find(text, "^%s*$", position), "unexpected text")

	return result
end

--[=[
	@within evaluate

	Reads what is typed in a number field: a number, a calculation such as
	`16*2` or `(1+2)/4`, or a change of `current` such as `+=5` or `*=2`. A leading
	`=` is skipped. It knows `+ - * / % ^`, parentheses and `pi`. Returns `nil` for anything else, and for
	a result that is not a finite number.

	@param text string
	@param current number
	@return number?
]=]
local function evaluate(text: string, current: number): number?
	local operator, rest = string.match(text, "^%s*([%+%-%*/])=(.*)$")
	local formula = rest or string.gsub(text, "^%s*=", "")
	local ok, value = pcall(calculate, formula)

	if not ok then
		return nil
	end

	local result = if operator == "+" then current + value
		elseif operator == "-" then current - value
		elseif operator == "*" then current * value
		elseif operator == "/" then current / value
		else value

	return if isFinite(result) then result else nil
end

return evaluate
