const fluid = require("@pkg/fluid")
const uiLabs = require("@pkg/ui-labs")

const Background = require("@components/Background")
const Theme = require("@config/Theme")
const PluginContext = require("@contexts/PluginContext")
const StudioThemeContext = require("@contexts/StudioThemeContext")

const create = fluid.create

local function mockStudioTheme(isDark: boolean): StudioTheme
	return {
		GetColor = function(_self, _styleGuideColor: Enum.StudioStyleGuideColor): Color3
			return if isDark then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
		end,
	} :: any
end

--[=[
	@class previewStory
]=]

--[=[
	@within previewStory

	Renders `build()`'s content twice, once forced to `Theme.Dark` and once
	to `Theme.Light`, each wrapped in a real `Background` centered via
	`HorizontalAlignment`/`VerticalAlignment`. Forcing the palette goes
	through `StudioThemeContext.Provide` (a stand-in `StudioTheme`, since
	`useTheme` reads that context) rather than `Background`'s own `Theme`
	prop, because Fluid builds instances eagerly - whatever `build()`
	constructs is already built by the time `Background` ever runs, so a
	prop on `Background` can't reach back into it. Also bridges ui-labs'
	own Plugin reference (`Environment.Plugin`, falling back to the ambient
	`plugin` global) into `PluginContext`, so components that call
	`useCursor` (which needs a real Plugin to fetch `:GetMouse()` from) have
	something to work with in a story instead of silently no-oping.

	@param props Background.Props?
	@param build () -> Instance
	@return Frame
]=]
local function StoryPreview(props: Background.Props?, build: () -> Instance): Frame
	local function half(palette: Theme.Palette): Frame
		return StudioThemeContext.Provide(
			mockStudioTheme(palette == Theme.Dark),
			function()
				local backgroundProps = if props then table.clone(props) else {}
				backgroundProps.Size = UDim2.fromScale(0.5, 1)
				backgroundProps.HorizontalAlignment = Enum.HorizontalAlignment.Center
				backgroundProps.VerticalAlignment = Enum.VerticalAlignment.Center

				table.insert(backgroundProps, build())

				return Background(backgroundProps)
			end
		)
	end

	return PluginContext.Provide(
		{ Plugin = uiLabs.Environment.Plugin } :: any,
		function()
			return create("Frame")({
				Name = "StoryPreview",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
				}),
				half(Theme.Dark),
				half(Theme.Light),
			})
		end
	)
end

return StoryPreview
