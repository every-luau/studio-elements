const tokenizeLuau = require("@utils/tokenizeLuau")

--[=[
	@class checkLuau

	Finds what keeps a piece of Luau from running, while it is being typed: a
	bracket, a string or a block that nothing closes, or one closed twice.
]=]

--[=[
	@interface Problem
	@within checkLuau
	.Line number
	.From number
	.To number
	.Text string
	.Kind "Error" | "Warning"

	`From` and `To` are the first and the last character of the line to underline.
]=]
export type Problem = {
	Line: number,
	From: number,
	To: number,
	Text: string,
	Kind: "Error" | "Warning",
}

type Open = { Word: string, Line: number, From: number, To: number }

const CLOSED_BY = { ["("] = ")", ["["] = "]", ["{"] = "}" }
const OPENED_BY = { [")"] = "(", ["]"] = "[", ["}"] = "{" }
const MAX_PROBLEMS = 20
const EXPRESSION_ELSE = "expression else"

local function getCloser(word: string): string
	return CLOSED_BY[word] or (if word == "repeat" then "until" else "end")
end

local function findOpenString(text: string): boolean
	local quote = string.sub(text, 1, 1)
	if quote ~= "\"" and quote ~= "'" then
		return false
	end

	local index = 2
	while index <= #text do
		local character = string.sub(text, index, index)
		if character == "\\" then
			index += 1
		elseif character == quote then
			return index ~= #text
		end

		index += 1
	end

	return index == #text + 1
end

--[=[
	@within checkLuau

	@param lines { { tokenizeLuau.Token } }
	@return { Problem }
]=]
local function checkLuau(lines: { { tokenizeLuau.Token } }): { Problem }
	local problems: { Problem } = {}
	local open: { Open } = {}
	local pendingDo = 0
	local line, column = 1, 1

	local function report(from: number, to: number, text: string, at: number?)
		if #problems < MAX_PROBLEMS then
			table.insert(problems, { Line = at or line, From = from, To = to, Text = text, Kind = "Error" })
		end
	end

	local function push(word: string)
		table.insert(open, { Word = word, Line = line, From = column, To = column + #word - 1 })
	end

	local function close(word: string)
		local last = open[#open]
		if last and getCloser(last.Word) == word then
			table.remove(open)
			return
		end

		if not last then
			report(column, column + #word - 1, `Nothing to close with "{word}"`)
			return
		end

		for index = #open - 1, 1, -1 do
			if getCloser(open[index].Word) == word then
				report(last.From, last.To, `"{last.Word}" needs "{getCloser(last.Word)}"`, last.Line)

				for position = #open, index, -1 do
					table.remove(open, position)
				end

				return
			end
		end

		report(column, column + #word - 1, `Expected "{getCloser(last.Word)}" before "{word}"`)
	end

	local function readKeyword(word: string)
		if word == "then" or word == "elseif" or word == "else" then
			return
		end

		if word == "while" or word == "for" then
			pendingDo += 1
			push(word)
		elseif word == "do" then
			if pendingDo > 0 then
				pendingDo -= 1
			else
				push(word)
			end
		elseif word == "function" or word == "repeat" then
			push(word)
		elseif word == "end" or word == "until" then
			close(word)
		end
	end

	local lastWord = ""
	local expressionIfs: { number } = {}
	local longCloser: string? = nil

	local function isInLongString(text: string): boolean
		if longCloser then
			if string.find(text, longCloser, 1, true) then
				longCloser = nil
			end

			return true
		end

		local level = string.match(text, "^%[(=*)%[")
		if not level then
			return false
		end

		if not string.find(text, `]{level}]`, 1, true) then
			longCloser = `]{level}]`
		end

		return true
	end

	for index, tokens in lines do
		line = index
		column = 1

		for _, token in tokens do
			local text = token.Text
			local closesExpression = false

			if token.Kind == "Keyword" and text == "if" then
				local isExpression = string.find(lastWord, "^[=%(,{%[%+%-%*/%%%^]$") ~= nil
					or lastWord == "return"
					or lastWord == "if"
					or lastWord == "and"
					or lastWord == "or"
					or lastWord == "not"
					or lastWord == "in"
					or lastWord == EXPRESSION_ELSE
					or (#expressionIfs > 0 and lastWord == "then")

				if isExpression then
					table.insert(expressionIfs, #open)
				else
					push("if")
				end
			elseif token.Kind == "Keyword" then
				if text == "else" and #expressionIfs > 0 then
					table.remove(expressionIfs)
					closesExpression = true
				end

				readKeyword(text)
			elseif token.Kind == "String" and not isInLongString(text) and findOpenString(text) then
				report(column, column + #text - 1, "This string is not closed")
			elseif token.Kind == "Text" then
				local start = column
				for offset, character in string.gmatch(text, "()([%(%)%[%]{}])") do
					column = start + (offset :: any) - 1

					if CLOSED_BY[character :: string] then
						push(character :: string)
					elseif OPENED_BY[character :: string] then
						close(character :: string)
					end
				end

				column = start
			end

			if token.Kind ~= "Comment" then
				local word = string.match(text, "([%w_]+)%s*$") or string.match(text, "(%S)%s*$")
				lastWord = if closesExpression then EXPRESSION_ELSE else word or lastWord
			end

			column += #text
		end
	end

	for index = #open, 1, -1 do
		local entry = open[index]
		report(entry.From, entry.To, `"{entry.Word}" needs "{getCloser(entry.Word)}"`, entry.Line)
	end

	return problems
end

return checkLuau
