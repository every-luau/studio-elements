--[=[
	@class Background

	Top-level container every plugin page is rooted in: fills its parent,
	paints the themed background, and lays out its direct children in a
	vertical stack using the shared `Constants.Padding`/`Spacing` tokens.

	```luau
	const fluid = require("fluid")
	const StudioComponents = require("StudioComponents")

    const create = fluid.create

	local background = StudioComponents.Background({
		Name = "Settings",

		create("TextLabel")({
			Text = "Hello, world!",
			Size = UDim2.fromScale(1, 0),
		}),
	})

	background.Parent = pluginGui
	```
]=]

const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const resolveProp = require("@utils/resolveProp")

--[=[
	@interface Props
	@within Background
	.Pattern CommonProps.UsedAs<boolean>?
	.PatternSize CommonProps.UsedAs<number>?
	.AutomaticSize CommonProps.UsedAs<Enum.AutomaticSize>?
	.Transparency CommonProps.UsedAs<number>?
	.Padding CommonProps.UsedAs<number>?
	.HorizontalAlignment CommonProps.UsedAs<Enum.HorizontalAlignment>?
	.VerticalAlignment CommonProps.UsedAs<Enum.VerticalAlignment>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps` with a tiled background pattern and a
	couple of Frame-specific knobs. `HorizontalAlignment`/`VerticalAlignment`
	control the internal UIListLayout (default Left/Top, like Roblox's own
	default) - previews center their content by passing Center/Center here
	rather than every real usage getting centered by default. `Theme` forces
	a specific palette instead of reading the ambient Studio theme - mainly
	for previews/stories that need to render Dark and Light side by side.
	`Padding` (defaults to `Constants.Padding`) insets the children.

	It is also where popups, dialogs and sheets opened from inside it are
	drawn: they cover this background, never what sits next to it.
]=]
export type Props = CommonProps.CommonProps & {
	Pattern: CommonProps.UsedAs<boolean>?,
	PatternSize: CommonProps.UsedAs<number>?,
	AutomaticSize: CommonProps.UsedAs<Enum.AutomaticSize>?,
	Transparency: CommonProps.UsedAs<number>?,
	Padding: CommonProps.UsedAs<number>?,
	HorizontalAlignment: CommonProps.UsedAs<Enum.HorizontalAlignment>?,
	VerticalAlignment: CommonProps.UsedAs<Enum.VerticalAlignment>?,
	Theme: Theme.Palette?,
}

const create = fluid.create

const PATTERN_IMAGE = "rbxassetid://128743901344755"
const PATTERN_SIZE = 64
const MAX_TILES_PER_AXIS = 256

--[=[
	@within Background

	@param props Background.Props
	@return ImageLabel
]=]
local function Background(props: Props)
	local palette = usePalette(props.Theme)

	local patternSize = resolveProp(props.PatternSize)
	local pattern = resolveProp(props.Pattern)
	local transparency = resolveProp(props.Transparency)
	local paddingProp = resolveProp(props.Padding)
	local absoluteSize = fluid.source(Vector2.new(0, 0))

	local targetTileSize = fluid.derive(function()
		local target = fluid.read(patternSize) or PATTERN_SIZE
		local size = absoluteSize()

		if size.X <= 0 or size.Y <= 0 then
			return UDim2.fromOffset(target, target)
		end

		local tilesX = math.max(1, size.X / target)
		local tilesY = math.max(1, size.Y / target)

		local scale = math.min(1, MAX_TILES_PER_AXIS / math.max(tilesX, tilesY))
		tilesX = math.max(1, math.floor(tilesX * scale + 0.5))
		tilesY = math.max(1, math.floor(tilesY * scale + 0.5))

		return UDim2.fromOffset(size.X / tilesX, size.Y / tilesY)
	end)

	local tileSize, tileSizeMotion = liquid.useMotion(targetTileSize(), { start = true })
	fluid.effect(function()
		tileSizeMotion:spring(targetTileSize())
	end)

	local function padding(): UDim
		return UDim.new(0, fluid.read(paddingProp) or Constants.Padding)
	end

	return create("ImageLabel")({
		Name = props.Name or "Background",
		Size = resolveProp(props.Size) or UDim2.fromScale(1, 1),
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		AutomaticSize = resolveProp(props.AutomaticSize),
		BackgroundColor3 = function()
			return palette().Background
		end,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Image = PATTERN_IMAGE,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = tileSize,
		ImageColor3 = function()
			return palette().Border
		end,
		ImageTransparency = function()
			if not fluid.read(pattern) then
				return 1
			end

			return fluid.read(transparency) or 0
		end,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				absoluteSize(size)
			end
		),
		create("Frame")({
			Name = "Content",
			Size = UDim2.fromScale(1, 1),
			AutomaticSize = resolveProp(props.AutomaticSize),
			BackgroundTransparency = 1,
			create("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, Constants.Spacing),
				HorizontalAlignment = resolveProp(props.HorizontalAlignment),
				VerticalAlignment = resolveProp(props.VerticalAlignment),
			}),
			create("UIPadding")({
				PaddingLeft = padding,
				PaddingRight = padding,
				PaddingTop = padding,
				PaddingBottom = padding,
			}),
			childrenOf(props),
		}),
		create("Frame")({
			Name = "Overlays",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 100,
		}),
	})
end

return Background
