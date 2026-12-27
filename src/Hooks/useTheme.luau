const fluid = require("@pkg/fluid")

const Theme = require("@config/Theme")
const StudioThemeContext = require("@contexts/StudioThemeContext")

const Studio = settings():GetService("Studio")

local function getPalette(studioTheme: StudioTheme?): Theme.Palette
	local theme = studioTheme or Studio.Theme
	local background = theme:GetColor(Enum.StudioStyleGuideColor.MainBackground)
	local isDark = (background.R + background.G + background.B) / 3 < 0.5

	return if isDark then Theme.Dark else Theme.Light
end

--[=[
	@class useTheme
]=]

--[=[
	@within useTheme

	Maps the ambient `StudioThemeContext` to one of `Theme`'s Dark/Light
	palettes. Without a context it reads the user's Studio theme, and follows it
	live when they switch. The context is read once, when the component is built.

	@return fluid.Source<Theme.Palette>
]=]
local function useTheme(): fluid.Source<Theme.Palette>
	local provided = StudioThemeContext.Consume()
	local palette = fluid.source(getPalette(provided))

	fluid.cleanup(
		Studio.ThemeChanged:Connect(function()
			palette(getPalette(provided))
		end)
	)

	return palette
end

return useTheme
