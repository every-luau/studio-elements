const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")

--[=[
	@class corner
]=]

--[=[
	@within corner

	A `UICorner` with the radius of the kit, or a given one in pixels.

	@param radius number?
	@return UICorner
]=]
local function corner(radius: number?): UICorner
	return fluid.create("UICorner")({
		CornerRadius = UDim.new(0, radius or Constants.CornerRadius),
	})
end

return corner
