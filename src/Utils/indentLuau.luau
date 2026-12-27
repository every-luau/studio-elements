--[=[
	@class indentLuau

	The indentation `CodeEditor` keeps up while you type.
]=]

const CLOSERS = { ["end"] = true, ["else"] = true, ["elseif"] = true, ["until"] = true, ["}"] = true, [")"] = true }

const indentLuau = {}

local function getIndent(line: string): string
	return string.match(line, "^[ \t]*") :: string
end

local function opensBlock(line: string): boolean
	local code = string.gsub(string.gsub(line, "%-%-.*$", ""), "%s+$", "")
	if string.find(code, "[%({%[]$") then
		return true
	end

	local lastWord = string.match(code, "([%a_][%w_]*)$")
	if lastWord == "then" or lastWord == "do" or lastWord == "else" or lastWord == "repeat" then
		return true
	end

	return string.find(code, "%f[%w_]function%f[^%w_][^%(]*%b()") ~= nil and not string.find(code, "%f[%w_]end%f[^%w_]")
end

--[=[
	@within indentLuau

	What to put at the start of the line that follows `line`.

	@param line string
	@return string
]=]
function indentLuau.after(line: string): string
	return if opensBlock(line) then `{getIndent(line)}\t` else getIndent(line)
end

--[=[
	@within indentLuau

	Tells whether `line` only holds a word that closes a block, such as `end`, and
	sits one tab too far under `previous`, the line above it.

	@param line string
	@param previous string
	@return boolean
]=]
function indentLuau.isTooDeep(line: string, previous: string): boolean
	local word = string.match(line, "^[ \t]*(%S+)$")
	if not word or not CLOSERS[word] then
		return false
	end

	local indent = getIndent(line)
	return string.sub(indent, 1, 1) == "\t" and indent == indentLuau.after(previous)
end

return table.freeze(indentLuau)
