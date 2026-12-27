--[=[
	@class CardHeader

	Padded, tightly-spaced vertical stack for a `Card`'s title/description -
	drop a `CardTitle` and (optionally) a `CardDescription` directly inside.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")

const resolveProp = require("@utils/resolveProp")

const create = fluid.create

const HEADER_SPACING = 4

--[=[
	@interface Props
	@within CardHeader

	Extends `CommonProps.CommonProps`. No theme-specific styling of its own -
	background/border live on the parent `Card`.
]=]
export type Props = CommonProps.CommonProps

--[=[
	@within CardHeader

	@param props CardHeader.Props
	@return Frame
]=]
local function CardHeader(props: Props)
	return create("Frame")({
		Name = props.Name or "CardHeader",
		Size = resolveProp(props.Size) or UDim2.fromScale(1, 0),
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, HEADER_SPACING),
		}),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, Constants.Padding),
			PaddingRight = UDim.new(0, Constants.Padding),
			PaddingTop = UDim.new(0, Constants.Padding),
			PaddingBottom = UDim.new(0, Constants.Padding),
		}),
		table.unpack(props),
	})
end

return CardHeader
