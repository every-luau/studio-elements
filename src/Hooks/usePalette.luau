const Theme = require("@config/Theme")
const useTheme = require("@hooks/useTheme")

--[=[
	@class usePalette
]=]

--[=[
	@within usePalette

	The palette a component paints with: the one forced through its `Theme` prop
	when there is one, the ambient Studio theme otherwise.

	@param forced Theme.Palette?
	@return () -> Theme.Palette
]=]
local function usePalette(forced: Theme.Palette?): () -> Theme.Palette
	if forced then
		return function()
			return forced
		end
	end

	return useTheme()
end

return usePalette
