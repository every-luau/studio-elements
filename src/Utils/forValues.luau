const fluid = require("@pkg/fluid")

const captureContexts = require("@utils/captureContexts")

--[=[
	@class forValues
]=]

--[=[
	@within forValues

	`fluid.for_values`, for a list that changes after it is built: the items added
	later still get the theme and the plugin of the place the list was declared in.

	@param input fluid.UsedAs<{ T }>
	@param transform (value: T, key: () -> number) -> any
	@return () -> { any }
]=]
local function forValues<T>(input: fluid.UsedAs<{ T }>, transform: (value: T, key: () -> number) -> any): () -> { any }
	local provide = captureContexts()
	return fluid.for_values(
		input :: any,
		function(value: T, key: () -> number)
			return provide(function()
				return transform(value, key)
			end)
		end
	) :: any
end

return forValues
