const numericCodecs = require("@utils/numericCodecs")

--[=[
	@class toLuau
]=]

local function call(name: string, values: { number }): string
	local texts: { string } = {}
	for _, value in values do
		table.insert(texts, string.format("%.6g", value))
	end

	return `{name}({table.concat(texts, ", ")})`
end

--[=[
	@within toLuau

	The Luau code that makes `value`, such as `Vector3.new(0, 4, 0)`. Returns `nil`
	for the types it does not write.

	@param value any
	@return string?
]=]
local function toLuau(value: any): string?
	local kind = typeof(value)
	if kind == "string" then
		local quoted = string.gsub(string.format("%q", value), "\\\n", "\\n")
		return quoted
	elseif kind == "boolean" or kind == "nil" or kind == "EnumItem" then
		return tostring(value)
	elseif kind == "number" then
		return string.format("%.14g", value)
	elseif kind == "Color3" then
		return call(
			"Color3.fromRGB",
			{ math.round(value.R * 255), math.round(value.G * 255), math.round(value.B * 255) }
		)
	elseif kind == "BrickColor" then
		return `BrickColor.new("{value.Name}")`
	elseif kind == "CFrame" then
		return call("CFrame.new", { value:GetComponents() })
	end

	local codec = numericCodecs[kind]
	return if codec then call(`{kind}.new`, codec.Unpack(value)) else nil
end

return toLuau
