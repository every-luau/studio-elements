--[=[
	@class tokenizeLuau

	Splits Luau code into colored pieces, for `CodeEditor`.
]=]

--[=[
	@type Kind "Text" | "Keyword" | "String" | "Number" | "Comment" | "Function" | "Property" | "Builtin"
	@within tokenizeLuau
]=]
export type Kind = "Text" | "Keyword" | "String" | "Number" | "Comment" | "Function" | "Property" | "Builtin"

--[=[
	@interface Token
	@within tokenizeLuau
	.Kind Kind
	.Text string
]=]
export type Token = { Kind: Kind, Text: string }

local function set(names: string): { [string]: true }
	const result = {}
	for name in string.gmatch(names, "%S+") do
		result[name] = true
	end

	return result
end

const KEYWORDS = set("and break do else elseif end for function if in local not or repeat return then until while self")

const SOFT_KEYWORDS = set("const export type")

const CONSTANTS = set("true false nil")

const BUILTINS = set(
	"game workspace script plugin shared Enum Instance Vector2 Vector3 UDim UDim2 CFrame Color3 BrickColor Ray Rect "
		.. "Region3 TweenInfo NumberSequence NumberSequenceKeypoint ColorSequence ColorSequenceKeypoint NumberRange "
		.. "Random Font RaycastParams OverlapParams DateTime math string table task coroutine os debug utf8 bit32 "
		.. "buffer vector assert error getmetatable ipairs next pairs pcall print rawequal rawget rawlen rawset "
		.. "require select setmetatable tonumber tostring type typeof unpack warn xpcall _G"
)

const NUMBER_PATTERNS = {
	"^0[xX][%x_]+",
	"^0[bB][01_]+",
	"^%d[%d_]*%.?[%d_]*[eE][%+%-]?%d+",
	"^%d[%d_]*%.[%d_]+",
	"^%d[%d_]*",
	"^%.%d[%d_]*",
}

--[=[
	@within tokenizeLuau

	Returns one list of tokens per line. The texts of a line put end to end give
	that line back. Code that does not parse still gets its colors.

	@param source string
	@return { { Token } }
]=]
local function tokenizeLuau(source: string): { { Token } }
	local lines: { { Token } } = { {} }
	local position = 1
	local length = #source
	local previous = ""
	local braces: { number } = {}

	local function push(kind: Kind, text: string)
		for index, piece in string.split(text, "\n") do
			if index > 1 then
				table.insert(lines, {})
			end

			local line = lines[#lines]
			local last = line[#line]

			if last and last.Kind == kind and kind == "Text" then
				last.Text ..= piece
			elseif piece ~= "" then
				table.insert(line, { Kind = kind, Text = piece })
			end
		end
	end

	local function take(kind: Kind, last: number)
		push(kind, string.sub(source, position, last))
		position = last + 1
	end

	local function findLongEnd(start: number): number?
		local level = string.match(source, "^%[(=*)%[", start)
		if not level then
			return nil
		end

		local _, last = string.find(source, `]{level}]`, start, true)
		return last or length
	end

	local function findQuoteEnd(quote: string): number
		local index = position + 1
		while index <= length do
			local character = string.sub(source, index, index)
			if character == "\\" then
				index += 1
			elseif character == quote then
				return index
			elseif character == "\n" then
				return index - 1
			end

			index += 1
		end

		return length
	end

	local function takeTemplate()
		local index = position + 1
		while index <= length do
			local character = string.sub(source, index, index)
			if character == "\\" then
				index += 1
			elseif character == "`" then
				break
			elseif character == "{" then
				table.insert(braces, 0)
				break
			end

			index += 1
		end

		take("String", math.min(index, length))
	end

	local function isKeyword(word: string, last: number, after: string): boolean
		if SOFT_KEYWORDS[word] then
			return string.find(source, "^[ \t]+[%a_]", last + 1) ~= nil
		end

		if word == "continue" then
			return not string.find(after, "[%(=%.:,]")
		end

		return KEYWORDS[word] == true
	end

	local function takeWord(last: number)
		local word = string.sub(source, position, last)
		local after = string.match(source, "^%s*(.?)", last + 1)
		local dots = string.match(string.sub(source, math.max(position - 200, 1), position - 1), "%.*%s*$") :: string
		local isMember = previous == ":" or (previous == "." and string.sub(dots, 1, 2) ~= "..")
		local isCall = after == "("

		if isMember then
			take(if isCall then "Function" else "Property", last)
		elseif isKeyword(word, last, after) then
			take("Keyword", last)
		elseif CONSTANTS[word] then
			take("Number", last)
		elseif BUILTINS[word] then
			take("Builtin", last)
		else
			take(if isCall then "Function" else "Text", last)
		end

		previous = word
	end

	local function takeNumber(): boolean
		for _, pattern in NUMBER_PATTERNS do
			local _, last = string.find(source, pattern, position)
			if last then
				take("Number", last)
				return true
			end
		end

		return false
	end

	while position <= length do
		local character = string.sub(source, position, position)
		if string.find(character, "%s") then
			local _, last = string.find(source, "^%s+", position)
			take("Text", last :: number)

			continue
		end

		if string.sub(source, position, position + 1) == "--" then
			local _, lineEnd = string.find(source, "^[^\n]*", position)
			take("Comment", findLongEnd(position + 2) or lineEnd :: number)

			continue
		end

		local _, wordEnd = string.find(source, "^[%a_][%w_]*", position)
		if wordEnd then
			takeWord(wordEnd)
			continue
		end

		if string.find(character, "[%d%.]") and takeNumber() then
			previous = "0"
			continue
		end

		previous = character

		if character == "\"" or character == "'" then
			take("String", findQuoteEnd(character))
			continue
		end

		if character == "`" then
			takeTemplate()
			continue
		end

		local longEnd = findLongEnd(position)
		if longEnd then
			take("String", longEnd)
			continue
		end

		local depth = braces[#braces]
		if depth and character == "}" and depth == 0 then
			table.remove(braces)
			takeTemplate()

			continue
		end

		if depth and character == "{" then
			braces[#braces] += 1
		elseif depth and character == "}" then
			braces[#braces] -= 1
		end

		take("Text", position)
	end

	return lines
end

return tokenizeLuau
