--[=[
	@class formatNumber
]=]

--[=[
	@within formatNumber

	Writes a number without the zeros it does not need: `0.5`, `12`.

	@param value number
	@param decimals number
	@return string
]=]
local function formatNumber(value: number, decimals: number): string
	local text = string.format(`%.{decimals}f`, value)
	if string.find(text, ".", 1, true) then
		text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	end

	return if text == "-0" then "0" else text
end

return formatNumber
