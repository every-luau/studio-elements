const fluid = require("@pkg/fluid")

--[=[
	@class colorFormat

	How the color pickers write a color: `RGB`, `Hex`, `HSV`, `HSL` or `Color3`. They all
	share this source, so a plugin can save what the user picks and put it back.

	```lua
	colorFormat(plugin:GetSetting("color_format") or "RGB")
	```
]=]
return fluid.source("RGB")
