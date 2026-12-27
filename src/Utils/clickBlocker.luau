const fluid = require("@pkg/fluid")

const create = fluid.create

--[=[
	@class clickBlocker
]=]

--[=[
	@within clickBlocker

	An invisible button that fills a floating panel, behind its content. A Frame
	lets the clicks through to the buttons it covers, even with `Active` on; only
	another button stops them.

	@return TextButton
]=]
local function clickBlocker(): TextButton
	return create("TextButton")({
		Name = "ClickBlocker",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		ZIndex = 0,
	})
end

return clickBlocker
