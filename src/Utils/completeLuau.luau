const robloxApi = require("@utils/robloxApi")
const tokenizeLuau = require("@utils/tokenizeLuau")

--[=[
	@class completeLuau

	Guesses what is being typed in a piece of Luau, and what its variables hold:
	`game:GetService`, `Instance.new`, the annotations and the types that the engine
	gives to its members are followed from one to the next.
]=]

--[=[
	@interface Completion
	@within completeLuau
	.From number
	.Prefix string
	.Items { robloxApi.Member }

	`From` is the position in the text of the first character to replace.
]=]
export type Completion = {
	From: number,
	Prefix: string,
	Items: { robloxApi.Member },
}

type Ranked = { Member: robloxApi.Member, Rank: number, Order: number }

type Part = { Name: string, Call: boolean, Arguments: string }

type Kind = {
	Kind: "Class" | "Library" | "Enums" | "Enum",
	Name: string,
}

const MAX_ITEMS = 60
const MAX_DEPTH = 6
const MAX_CHECKED = 200

const GLOBALS: { [string]: string } = {
	game = "DataModel",
	plugin = "Plugin",
	script = "LuaSourceContainer",
	workspace = "Workspace",
}

const TYPED_BY_ARGUMENT = {
	FindFirstAncestorOfClass = true,
	FindFirstAncestorWhichIsA = true,
	FindFirstChildOfClass = true,
	FindFirstChildWhichIsA = true,
	GetService = true,
}

const WORDS: { robloxApi.Member } = {}

for word in string.gmatch(
	"and break const continue do else elseif end export false for function if in local nil not or repeat return then true "
		.. "type until while",
	"%S+"
) do
	table.insert(WORDS, { Name = word, Kind = "Keyword" })
end

for word in string.gmatch(
	"assert error getmetatable ipairs next pairs pcall print rawequal rawget rawlen rawset require select setmetatable "
		.. "tonumber tostring type typeof unpack warn xpcall",
	"%S+"
) do
	table.insert(WORDS, { Name = word, Kind = "Function" })
end

for word in string.gmatch(
	"BrickColor CFrame Color3 ColorSequence ColorSequenceKeypoint DateTime Enum Font Instance NumberRange NumberSequence "
		.. "NumberSequenceKeypoint OverlapParams Random Ray RaycastParams Rect Region3 TweenInfo UDim UDim2 Vector2 "
		.. "Vector3 bit32 buffer coroutine debug game math os plugin script string table task utf8 vector workspace",
	"%S+"
) do
	table.insert(WORDS, { Name = word, Kind = "Class" })
end

const TYPES: { robloxApi.Member } = {}

for word in string.gmatch(
	"any boolean buffer never nil number string thread unknown BrickColor CFrame Color3 ColorSequence EnumItem NumberRange "
		.. "NumberSequence RBXScriptConnection RBXScriptSignal RaycastResult UDim UDim2 Vector2 Vector3",
	"%S+"
) do
	table.insert(TYPES, { Name = word, Kind = "Class" })
end

const completeLuau = {}

local function findOpening(source: string, position: number): number?
	local depth = 0
	for index = position, math.max(position - 2000, 1), -1 do
		local character = string.sub(source, index, index)
		if character == ")" then
			depth += 1
		elseif character == "(" then
			depth -= 1

			if depth == 0 then
				return index
			end
		end
	end

	return nil
end

local function readChain(source: string, last: number): { Part }?
	local parts: { Part } = {}
	local position = last

	while position > 0 do
		local before = string.sub(source, math.max(position - 2000, 1), position)
		local offset = position - #before
		position = offset + #(string.match(before, "^(.-)%s*$") :: string)

		local isCall = string.sub(source, position, position) == ")"
		local arguments = ""

		if isCall then
			local opening = findOpening(source, position)
			if not opening then
				return nil
			end

			arguments = string.sub(source, opening + 1, position - 1)
			position = opening - 1
		end

		local name = string.match(string.sub(source, math.max(position - 200, 1), position), "([%a_][%w_]*)$")
		if not name then
			return nil
		end

		table.insert(parts, 1, { Name = name, Call = isCall, Arguments = arguments })
		position -= #name

		local gap = string.match(string.sub(source, math.max(position - 200, 1), position), "%s*[%.:]%s*$")
		if not gap or string.find(string.sub(source, math.max(position - #gap, 1), position), "%.%.") then
			return parts
		end

		position -= #gap
	end

	return parts
end

local function toKind(name: string?): Kind?
	if name and (robloxApi.isClass(name) or robloxApi.isDatatype(name)) then
		return { Kind = "Class", Name = name }
	end

	return nil
end

local resolveChain: (source: string, parts: { Part }, position: number, depth: number) -> Kind?

local function resolveVariable(source: string, name: string, position: number, depth: number): Kind?
	local before = string.sub(source, 1, position)
	local found: Kind? = nil
	local foundAt = 0

	for at, typeName in string.gmatch(before, `()%f[%w_]{name}%s*:%s*([%a_][%w_]*)`) do
		local kind = toKind(typeName :: string)
		if kind then
			found = kind
			foundAt = at :: any
		end
	end

	for at, expression in string.gmatch(before, `()%f[%w_]{name}%s*=%s*([^\n=][^\n]*)\n`) do
		if (at :: any) < foundAt then
			continue
		end

		local code = string.gsub(string.gsub(expression :: string, "%s*%-%-.*$", ""), "[%s;]+$", "")
		local parts = readChain(code, #code)
		local kind: Kind? = nil

		if parts and string.find(code, `^{parts[1].Name}`) then
			kind = resolveChain(source, parts, (at :: any) - 1, depth + 1)
		end

		found = kind
		foundAt = at :: any
	end

	for at, list in string.gmatch(before, `()%f[%w_]for%s+[%w_]+%s*,%s*{name}%s+in%s+([^\n]+)`) do
		if (at :: any) > foundAt then
			found = if string.find(list :: string, ":GetPlayers%(") then toKind("Player")
				elseif string.find(list :: string, ":Get[CD][%a]+%(") then toKind("Instance")
				else nil
			foundAt = at :: any
		end
	end

	return found
end

function resolveChain(source: string, parts: { Part }, position: number, depth: number): Kind?
	if depth > MAX_DEPTH then
		return nil
	end

	local first = parts[1]
	local current: Kind? = nil

	if not first.Call then
		current = resolveVariable(source, first.Name, position, depth)

		if not current then
			current = if first.Name == "Enum" then { Kind = "Enums", Name = "Enum" }
				elseif GLOBALS[first.Name] then { Kind = "Class", Name = GLOBALS[first.Name] }
				elseif robloxApi.getLibrary(first.Name) then { Kind = "Library", Name = first.Name }
				else nil
		end
	end

	for index = 2, #parts do
		if not current then
			return nil
		end

		local part = parts[index]
		local argument = string.match(part.Arguments, "^%s*[\"']([%w_]+)[\"']")

		if current.Kind == "Enums" then
			current = if robloxApi.getEnumItems(part.Name) then { Kind = "Enum", Name = part.Name } else nil
		elseif current.Kind == "Enum" then
			current = { Kind = "Class", Name = "EnumItem" }
		elseif current.Kind == "Library" then
			if current.Name == "Instance" and part.Name == "new" then
				current = toKind(argument)
			else
				current = if robloxApi.isDatatype(current.Name) then { Kind = "Class", Name = current.Name } else nil
			end
		elseif argument and TYPED_BY_ARGUMENT[part.Name] then
			current = toKind(argument)
		elseif part.Name ~= "Clone" then
			local nextKind: Kind? = nil
			for _, member in robloxApi.getMembers(current.Name) or {} do
				if member.Name == part.Name then
					nextKind = toKind(member.Type)
					break
				end
			end

			current = nextKind
		end
	end

	return current
end

local function getMembers(kind: Kind, separator: string): { robloxApi.Member }
	if kind.Kind == "Enums" then
		return robloxApi.getEnums()
	elseif kind.Kind == "Enum" then
		return robloxApi.getEnumItems(kind.Name) or {}
	elseif kind.Kind == "Library" then
		return robloxApi.getLibrary(kind.Name) or {}
	end

	local list: { robloxApi.Member } = {}
	for _, member in robloxApi.getMembers(kind.Name) or {} do
		if not member.Deprecated and (member.Kind == "Method") == (separator == ":") then
			table.insert(list, member)
		end
	end

	return list
end

local function collectWords(source: string, pattern: string, skipped: number): { robloxApi.Member }
	local list: { robloxApi.Member } = {}
	local seen: { [string]: true } = {}

	for at, name in string.gmatch(source, pattern) do
		if at :: any ~= skipped and #(name :: string) > 1 and not seen[name :: string] then
			seen[name :: string] = true
			table.insert(list, { Name = name :: string, Kind = "Variable" })
		end
	end

	return list
end

local function collectNames(lines: { { tokenizeLuau.Token } }, skipped: string): { robloxApi.Member }
	local list: { robloxApi.Member } = {}
	local counts: { [string]: number } = {}

	for _, tokens in lines do
		for index, token in tokens do
			if token.Kind ~= "Text" and token.Kind ~= "Function" then
				continue
			end

			local before = if index > 1 then tokens[index - 1].Text else ""
			if token.Kind == "Function" and string.find(before, "[%.:]$") then
				continue
			end

			for name in string.gmatch(token.Text, "%f[%a_][%a_][%w_]+") do
				counts[name] = (counts[name] or 0) + 1

				if counts[name] == (if name == skipped then 2 else 1) then
					table.insert(
						list,
						{ Name = name, Kind = if token.Kind == "Function" then "Function" else "Variable" }
					)
				end
			end
		end
	end

	return list
end

local function rank(name: string, prefix: string): number?
	if prefix == "" or string.sub(name, 1, #prefix) == prefix then
		return 1
	end

	local lowered, search = string.lower(name), string.lower(prefix)
	if string.sub(lowered, 1, #search) == search then
		return 2
	end

	return if #search > 1 and string.find(lowered, search, 1, true) then 3 else nil
end

local function choose(from: number, prefix: string, lists: { { robloxApi.Member } }): Completion?
	local ranked: { Ranked } = {}

	local seen: { [string]: true } = {}
	for _, list in lists do
		for _, member in list do
			local score = if seen[member.Name] then nil else rank(member.Name, prefix)
			if score then
				seen[member.Name] = true
				table.insert(ranked, { Member = member, Rank = score, Order = #ranked })
			end
		end
	end

	table.sort(
		ranked,
		function(first, second)
			if first.Rank ~= second.Rank then
				return first.Rank < second.Rank
			end

			return first.Order < second.Order
		end
	)

	if #ranked == 0 or ranked[1].Member.Name == prefix then
		return nil
	end

	local items: { robloxApi.Member } = {}
	for index = 1, math.min(#ranked, MAX_ITEMS) do
		items[index] = ranked[index].Member
	end

	return { From = from, Prefix = prefix, Items = items }
end

local function getKindAt(tokens: { tokenizeLuau.Token }, column: number): tokenizeLuau.Kind
	local reached = 0
	for _, token in tokens do
		reached += #token.Text

		if column <= reached then
			return token.Kind
		end
	end

	return "Text"
end

local function completeString(source: string, line: string, position: number): Completion?
	local owner, method, prefix = string.match(line, "([%w_]*)[%.:]([%w_]+)%s*%(%s*[\"']([%w_]*)$")
	if not method then
		return nil
	end

	local list: { robloxApi.Member }? = nil

	if method == "GetService" then
		list = robloxApi.getServices()
	elseif method == "new" and owner == "Instance" then
		list = robloxApi.getCreatable()
	elseif method == "IsA" or string.find(method, "OfClass$") or string.find(method, "WhichIsA$") then
		list = robloxApi.getClasses()
	end

	return if list then choose(position - #prefix, prefix, { list }) else nil
end

--[=[
	@within completeLuau

	What could be typed at `position`, a position as `TextBox.CursorPosition` gives
	it. `lines` is the same code once through `tokenizeLuau`.

	@param source string
	@param lines { { tokenizeLuau.Token } }
	@param position number
	@return Completion?
]=]
function completeLuau.suggest(source: string, lines: { { tokenizeLuau.Token } }, position: number): Completion?
	local before = string.sub(source, 1, position - 1)
	local line = string.match(before, "[^\n]*$") :: string
	local _, newlines = string.gsub(before, "\n", "")
	local kind = getKindAt(lines[newlines + 1] or {}, #line)

	if kind == "Comment" then
		return nil
	end

	if kind == "String" then
		return completeString(source, line, position)
	end

	local prefix = string.match(line, "[%a_][%w_]*$") or ""
	local head = string.sub(line, 1, #line - #prefix)
	local from = position - #prefix

	if string.find(head, "%d$") or string.find(head, "%f[%w_]local%s+$") or string.find(head, "%f[%w_]function%s+$") then
		return nil
	end

	if string.find(head, ":%s+$") or string.find(head, "%f[%w_]local%s+[%w_]+%s*:$") or string.find(head, "::%s*$") then
		return choose(from, prefix, { TYPES, robloxApi.getClasses() })
	end

	local separator = string.match(head, "([%.:])$")
	if separator and not string.find(head, "%.%.$") then
		local parts = readChain(source, from - 2)
		local target = if parts then resolveChain(source, parts, from - 2, 0) else nil

		if target then
			return choose(from, prefix, { getMembers(target, separator) })
		end

		if parts and #parts == 1 then
			local pattern = `%f[%w_]{parts[1].Name}%{separator}()([%a_][%w_]*)`
			return choose(from, prefix, { collectWords(source, pattern, from) })
		end

		return nil
	end

	if prefix == "" then
		return nil
	end

	return choose(from, prefix, { collectNames(lines, prefix), WORDS })
end

--[=[
	@interface UnknownMethod
	@within completeLuau
	.Line number
	.From number
	.To number
	.Class string
	.Name string
]=]
export type UnknownMethod = {
	Line: number,
	From: number,
	To: number,
	Class: string,
	Name: string,
}

--[=[
	@within completeLuau

	The methods called on an instance whose class does not have them. A value only
	known to be an `Instance` is left alone.

	@param source string
	@param lines { { tokenizeLuau.Token } }
	@return { UnknownMethod }
]=]
function completeLuau.findUnknownMethods(source: string, lines: { { tokenizeLuau.Token } }): { UnknownMethod }
	local unknown: { UnknownMethod } = {}
	local position = 1
	local checked = 0

	for index, tokens in lines do
		local column = 1
		for tokenIndex, token in tokens do
			local before = if tokenIndex > 1 then tokens[tokenIndex - 1].Text else ""
			if token.Kind == "Function" and string.sub(before, -1) == ":" and checked < MAX_CHECKED then
				checked += 1

				local last = position + column - 3
				local parts = readChain(source, last)
				local target = if parts then resolveChain(source, parts, last, 0) else nil

				if target and target.Kind == "Class" and target.Name ~= "Instance" then
					local members = robloxApi.getMembers(target.Name)
					local exists = members == nil

					for _, member in members or {} do
						if member.Name == token.Text and member.Kind == "Method" then
							exists = true
							break
						end
					end

					if not exists then
						table.insert(
							unknown,
							{
								Line = index,
								From = column,
								To = column + #token.Text - 1,
								Class = target.Name,
								Name = token.Text,
							}
						)
					end
				end
			end

			column += #token.Text
		end

		position += column
	end

	return unknown
end

return table.freeze(completeLuau)
