--[=[
	@class Toolbar

	The strip at the top of a panel: a search field, a few `IconButton`s, a
	`Separator`. Children line up from left to right, in `LayoutOrder`.

	Give a child a `UIFlexItem` with `FlexMode = Enum.UIFlexMode.Fill` to make it
	take the room that is left.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")

const create = fluid.create

const PADDING = 4

--[=[
	@interface Props
	@within Toolbar
	.Spacing number?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`.
]=]
export type Props = CommonProps.CommonProps & { Spacing: number?, Theme: Theme.Palette? }

--[=[
	@within Toolbar

	@param props Toolbar.Props
	@return Frame
]=]
local function Toolbar(props: Props)
	local palette = usePalette(props.Theme)
	return create("Frame")({
		layoutProps(props, "Toolbar", UDim2.new(1, 0, 0, Constants.ToolbarHeight)),
		BackgroundColor3 = function()
			return palette().Surface
		end,
		BorderSizePixel = 0,
		create("Frame")({
			Name = "Line",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = function()
				return palette().Border
			end,
			BorderSizePixel = 0,
		}),
		create("Frame")({
			Name = "Items",
			Size = UDim2.new(1, 0, 1, -1),
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, PADDING),
				PaddingRight = UDim.new(0, PADDING),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, props.Spacing or PADDING),
			}),
			childrenOf(props),
		}),
	})
end

return Toolbar
