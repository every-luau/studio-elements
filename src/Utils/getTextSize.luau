local Constants = require("../Config/Constants")

local TextService = game:GetService("TextService")

--[=[
	@class getTextSize
]=]

--[=[
	@within getTextSize

	Measures rendered text size, defaulting to this library's shared
	font/size so components don't each repeat the same TextService call and
	defaults.

	@param text string
	@param textSize number? -- defaults to `Constants.TextSize`
	@param font Enum.Font? -- defaults to `Constants.Font`
	@param frameSize Vector2? -- defaults to unbounded (`Vector2.new(math.huge, math.huge)`)
	@return Vector2
]=]
local function getTextSize(text: string, textSize: number?, font: Enum.Font?, frameSize: Vector2?): Vector2
	return TextService:GetTextSize(
		text,
		textSize or Constants.TextSize,
		font or Constants.Font,
		frameSize or Vector2.new(math.huge, math.huge)
	)
end

return getTextSize
