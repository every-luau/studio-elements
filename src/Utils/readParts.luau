const evaluate = require("@utils/evaluate")
const numericCodecs = require("@utils/numericCodecs")

--[=[
	@class readParts
]=]

local function trim(text: string): string
	return string.match(text, "^%s*(.-)%s*$") :: string
end

local function split(text: string): { string }
	const pieces = string.split(string.gsub(text, "[{}]", ""), ",")
	for index, piece in pieces do
		pieces[index] = trim(piece)
	end

	return pieces
end

local function splitAxes(text: string): { string }
	const axes: { string } = {}
	local depth = 0
	local first = 1

	for index = 1, #text do
		const character = string.sub(text, index, index)
		if character == "{" then
			depth += 1
		elseif character == "}" then
			depth -= 1
		elseif character == "," and depth == 0 then
			table.insert(axes, string.sub(text, first, index - 1))
			first = index + 1
		end
	end

	table.insert(axes, string.sub(text, first))

	return axes
end

local function readUDim(text: string, kept: string): { string }?
	const pieces = split(text)
	if #pieces ~= 1 then
		return if #pieces == 2 then pieces else nil
	end

	const piece = pieces[1]
	if piece == kept then
		return { kept, kept }
	end

	const operator, rest = string.match(piece, "^([%+%-%*/])=(.*)$")
	if operator == "*" or operator == "/" then
		return { piece, piece }
	end

	const formula = rest or piece
	const number = evaluate(formula, 0)
	if not number then
		return nil
	end

	const other = if operator then kept else "0"
	const isScale = string.find(formula, ".", 1, true) ~= nil or number % 1 ~= 0

	return if isScale then { piece, other } else { other, piece }
end

--[=[
	@within readParts

	Splits what is typed for a value into one text per number, for `evaluate`. Returns
	`nil` when there are not enough of them.

	On a vector, a single number is for every axis. A number alone for a `UDim` is its
	scale when it is written with a decimal point or is not whole, and its offset
	otherwise; the other one becomes 0. On a `UDim2` it is for both axes, and two numbers
	are for one axis each.

	```lua
	readParts(".5", "UDim2", "-") -- { ".5", "0", ".5", "0" }
	readParts("1.0, 24", "UDim2", "-") -- { "1.0", "0", "0", "24" }
	```

	A change such as `+=.1` gives `kept` for the other one, and `*=2` is for both.

	@param text string
	@param kind string -- a key of `numericCodecs`
	@param kept string -- the text of a number that stays as it is
	@return { string }?
]=]
local function readParts(text: string, kind: string, kept: string): { string }?
	const count = #numericCodecs[kind].Names
	const content = string.match(text, "^%s*[%a][%w]*%.new%s*%((.*)%)%s*$") or text
	const pieces = split(content)

	if #pieces == count then
		return pieces
	elseif kind == "Vector2" or kind == "Vector3" then
		return if #pieces == 1 then table.create(count, pieces[1]) else nil
	elseif kind == "UDim" then
		return readUDim(content, kept)
	elseif kind ~= "UDim2" then
		return nil
	end

	const axes = splitAxes(content)
	if #axes > 2 then
		return nil
	end

	const x = readUDim(axes[1], kept)
	const y = readUDim(axes[2] or axes[1], kept)

	return if x and y then { x[1], x[2], y[1], y[2] } else nil
end

return readParts
