const PluginContext = require("@contexts/PluginContext")
const ResizableContext = require("@contexts/ResizableContext")
const StudioThemeContext = require("@contexts/StudioThemeContext")

--[=[
	@class captureContexts
]=]

--[=[
	@within captureContexts

	Remembers the ambient contexts so that something built later, such as the
	content of a popup on its first opening, still gets the theme and the plugin
	of the place it was declared in.

	@return <T>(build: () -> T) -> T
]=]
local function captureContexts(): <T>(build: () -> T) -> T
	local studioTheme = StudioThemeContext.Consume()
	local plugin = PluginContext.Consume()
	local edges = ResizableContext.Consume()

	return function(build)
		return StudioThemeContext.Provide(
			studioTheme,
			function()
				return PluginContext.Provide(
					plugin,
					function()
						return ResizableContext.Provide(edges, build)
					end
				)
			end
		)
	end
end

return captureContexts
