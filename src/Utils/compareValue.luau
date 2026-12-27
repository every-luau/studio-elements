const parseQuery = require("@utils/parseQuery")

--[=[
	@class compareValue

	Compares a value of the engine with what is typed in a search field.
]=]

const TOLERANCE = 0.0005

const FIELDS: { [string]: { string } } = {
	Vector2 = { "X", "Y" },
	Vector3 = { "X", "Y", "Z" },
	Color3 = { "R", "G", "B" },
	UDim = { "Scale", "Offset" },
	NumberRange = { "Min", "Max" },
}

const compareValue = {}

local function simplify(text: string): string
	return (string.gsub(string.lower(text), "%s+", ""))
end

local function getNumbers(value: any): { number }?
	local kind = typeof(value)
	if kind == "number" then
		return { value }
	elseif kind == "UDim2" then
		return { value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset }
	elseif kind == "CFrame" then
		return { value.Position.X, value.Position.Y, value.Position.Z }
	elseif kind == "BrickColor" then
		return getNumbers(value.Color)
	end

	if not FIELDS[kind] then
		return nil
	end

	local numbers = {}
	for _, field in FIELDS[kind] do
		table.insert(numbers, if kind == "Color3" then math.round(value[field] * 255) else value[field])
	end

	return numbers
end

local function parseNumbers(text: string): { number }?
	local numbers = {}
	for _, piece in string.split(text, ",") do
		local number = tonumber((string.gsub(piece, "[%s{}]", "")))
		if not number then
			return nil
		end

		table.insert(numbers, number)
	end

	return numbers
end

local function isOrdered(operator: string, left: number, right: number): boolean
	if operator == ">" then
		return left > right + TOLERANCE
	elseif operator == "<" then
		return left < right - TOLERANCE
	elseif operator == ">=" then
		return left >= right - TOLERANCE
	end

	return left <= right + TOLERANCE
end

local function describe(value: any): string
	if typeof(value) == "Instance" or typeof(value) == "EnumItem" then
		return value.Name
	end

	return tostring(value)
end

local function isEqual(value: any, text: string): boolean
	local numbers, wanted = getNumbers(value), parseNumbers(text)
	if numbers and wanted and #numbers == #wanted then
		for index, number in numbers do
			if math.abs(number - wanted[index]) > TOLERANCE then
				return false
			end
		end

		return true
	end

	if type(value) == "number" or type(value) == "boolean" then
		return simplify(tostring(value)) == simplify(text)
	end

	return string.find(simplify(describe(value)), simplify(text), 1, true) ~= nil
end

--[=[
	@within compareValue

	Tells whether `value` fits. A text or an enum only has to contain what is
	typed. A vector is compared to a list such as "4, 1, 2", and has to fit on
	every axis.

	@param value any
	@param operator parseQuery.Operator
	@param text string
	@return boolean
]=]
function compareValue.test(value: any, operator: parseQuery.Operator, text: string): boolean
	if operator == "=" then
		return isEqual(value, text)
	elseif operator == "~=" then
		return not isEqual(value, text)
	end

	local numbers, wanted = getNumbers(value), parseNumbers(text)
	if not numbers or not wanted or #numbers ~= #wanted then
		return false
	end

	for index, number in numbers do
		if not isOrdered(operator, number, wanted[index]) then
			return false
		end
	end

	return true
end

--[=[
	@within compareValue

	Like `test`, but one number of a vector is enough, for a comparison that names
	no axis.

	@param value any
	@param operator parseQuery.Operator
	@param text string
	@return boolean
]=]
function compareValue.testAny(value: any, operator: parseQuery.Operator, text: string): boolean
	local numbers = getNumbers(value)
	if not numbers or #numbers < 2 or not tonumber(text) then
		return compareValue.test(value, operator, text)
	end

	for _, number in numbers do
		if compareValue.test(number, operator, text) then
			return true
		end
	end

	return false
end

--[=[
	@within compareValue

	Follows the names after the first one of a path such as `Position.X`, whatever
	their case. The parts of a color go from 0 to 255.

	@param value any
	@param fields { string }
	@return any
]=]
function compareValue.follow(value: any, fields: { string }): any
	local current = value
	for _, field in fields do
		local name = string.upper(string.sub(field, 1, 1)) .. string.lower(string.sub(field, 2))
		local isColor = typeof(current) == "Color3"

		local ok, nextValue = pcall(function()
			return current[name]
		end)

		if not ok or nextValue == nil then
			return nil
		end

		current = if isColor and type(nextValue) == "number" then math.round(nextValue * 255) else nextValue
	end

	return current
end

return table.freeze(compareValue)
