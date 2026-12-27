--[=[
	@class parseQuery

	Reads what is typed in a search field, with the syntax of the Explorer of
	Studio:

	- `door` looks for a name, and `"red door"` for one with a space
	- `is:Part` and `tag:Enemy` filter on something else than the name
	- `Transparency > 0.5`, `Color.R = 255`, `Size > "4, 1, 2"` compare a value
	- `Cart.Wheel`, `Cart.*` and `Cart.**` look inside a parent
	- a space means "and"; `or` and parentheses combine the rest

	What cannot be understood yet, because it is still being typed, is left out.
]=]

--[=[
	@type Operator "=" | "~=" | ">" | "<" | ">=" | "<="
	@within parseQuery
]=]
export type Operator = "=" | "~=" | ">" | "<" | ">=" | "<="

--[=[
	@type Query { Kind: "And" | "Or" | "Text" | "Filter" | "Compare", ... }
	@within parseQuery

	"And" and "Or" hold `Items`. "Text" holds the `Text` of a name. "Filter" holds
	the `Name` before the colon and the `Value` after it. "Compare" holds the
	`Path` of a property, empty for a bare `>10`, an `Operator` and a `Value`.
]=]
export type Query = { Kind: "And", Items: { Query } } | { Kind: "Or", Items: { Query } } | { Kind: "Text", Text: string, Quoted: boolean } | { Kind: "Filter", Name: string, Value: string } | {
	Kind: "Compare",
	Path: string,
	Operator: Operator,
	Value: string,
}

type Token = {
	Kind: "Word" | "Operator" | "Open" | "Close",
	Text: string,
	Quoted: boolean,
}

const OPERATORS = { "==", "~=", ">=", "<=", "=", ">", "<" }

local function readOperator(text: string, position: number): string?
	for _, operator in OPERATORS do
		if string.sub(text, position, position + #operator - 1) == operator then
			return operator
		end
	end

	return nil
end

local function tokenize(text: string): { Token }
	local tokens: { Token } = {}
	local position = 1

	while position <= #text do
		local character = string.sub(text, position, position)
		if string.find(character, "%s") then
			position += 1
			continue
		end

		if character == "(" or character == ")" then
			table.insert(
				tokens,
				{ Kind = if character == "(" then "Open" else "Close", Text = character, Quoted = false }
			)

			position += 1

			continue
		end

		local operator = readOperator(text, position)
		if operator then
			table.insert(
				tokens,
				{ Kind = "Operator", Text = if operator == "==" then "=" else operator, Quoted = false }
			)

			position += #operator

			continue
		end

		local pieces: { string } = {}
		local quoted = false

		while position <= #text do
			character = string.sub(text, position, position)

			if character == "\"" then
				local closing = string.find(text, "\"", position + 1, true) or #text + 1
				table.insert(pieces, string.sub(text, position + 1, closing - 1))
				quoted = true
				position = closing + 1
			elseif string.find(character, "[%s%(%)]") or readOperator(text, position) then
				break
			else
				table.insert(pieces, character)
				position += 1
			end
		end

		table.insert(tokens, { Kind = "Word", Text = table.concat(pieces), Quoted = quoted })
	end

	return tokens
end

local function join(kind: "And" | "Or", items: { Query }): Query?
	if #items <= 1 then
		return items[1]
	end

	return { Kind = kind, Items = items } :: any
end

--[=[
	@within parseQuery

	`filters` names the words that a colon can follow. Any other `a:b` is a name.
	Returns `nil` when there is nothing to look for.

	@param text string
	@param filters { string }
	@return Query?
]=]
local function parseQuery(text: string, filters: { string }): Query?
	local tokens = tokenize(text)
	local position = 1

	local function isWord(name: string): boolean
		local token = tokens[position]
		return token ~= nil and token.Kind == "Word" and not token.Quoted and string.lower(token.Text) == name
	end

	local function readComparison(path: string): Query?
		local operator = tokens[position]
		local value = tokens[position + 1]
		position += 1

		if not value or value.Kind ~= "Word" then
			return if path == "" then nil else { Kind = "Text", Text = path, Quoted = false }
		end

		position += 1

		return { Kind = "Compare", Path = path, Operator = operator.Text :: Operator, Value = value.Text }
	end

	local function readWord(): Query?
		local token = tokens[position]
		position += 1

		if tokens[position] and tokens[position].Kind == "Operator" then
			return readComparison(token.Text)
		end

		local name, value = string.match(token.Text, "^(%a+):(.*)$")
		if name and table.find(filters, string.lower(name)) then
			return if value == "" then nil else { Kind = "Filter", Name = string.lower(name), Value = value :: string }
		end

		return if token.Text == "" then nil else { Kind = "Text", Text = token.Text, Quoted = token.Quoted }
	end

	local readAny: () -> Query?

	local function readAll(): Query?
		local items: { Query } = {}
		while tokens[position] and tokens[position].Kind ~= "Close" and not isWord("or") do
			local token = tokens[position]
			local item: Query? = nil

			if isWord("and") then
				position += 1
			elseif token.Kind == "Open" then
				position += 1
				item = readAny()
				position += 1
			elseif token.Kind == "Operator" then
				item = readComparison("")
			else
				item = readWord()
			end

			if item then
				table.insert(items, item)
			end
		end

		return join("And", items)
	end

	function readAny(): Query?
		local items: { Query } = {}
		while true do
			local item = readAll()
			if item then
				table.insert(items, item)
			end

			if not isWord("or") then
				break
			end

			position += 1
		end

		return join("Or", items)
	end

	local items: { Query } = {}
	while position <= #tokens do
		local item = readAny()
		if item then
			table.insert(items, item)
		end

		if tokens[position] and tokens[position].Kind == "Close" then
			position += 1
		end
	end

	return join("And", items)
end

return parseQuery
