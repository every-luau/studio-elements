const formatNumber = require("@utils/formatNumber")
const numericCodecs = require("@utils/numericCodecs")

--[=[
	@class describeValue
]=]

const DECIMALS = 3

--[=[
	@within describeValue

	A value of Roblox as a short text, the way a property shows it.

	@param value any
	@return string
]=]
local function describeValue(value: any): string
	if value == nil then
		return ""
	end

	local codec = numericCodecs[typeof(value)]
	if codec then
		local texts: { string } = {}
		for index, part in codec.Unpack(value) do
			texts[index] = formatNumber(part, DECIMALS)
		end

		return string.format(codec.Format, table.unpack(texts))
	end

	if typeof(value) == "EnumItem" then
		return value.Name
	elseif typeof(value) == "Color3" then
		return `#{string.upper(value:ToHex())}`
	end

	if typeof(value) == "Instance" then
		local ok, name = pcall(function()
			return value.Name
		end)

		return if ok then name else ""
	end

	return if typeof(value) == "Font" then string.match(value.Family, "([^/]+)%.json$") or value.Family
		else tostring(value)
end

return describeValue
