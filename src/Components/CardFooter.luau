--[=[
	@class CardFooter

	Padded horizontal row for a `Card`'s trailing actions (e.g. `Button`s).
	Padded on all four sides, same reasoning as `CardContent` - it needs to
	look right whether or not a `CardHeader`/`CardContent` precedes it.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")

const resolveProp = require("@utils/resolveProp")

const create = fluid.create

--[=[
	@interface Props
	@within CardFooter

	Extends `CommonProps.CommonProps`. No theme-specific styling of its own -
	background/border live on the parent `Card`.
]=]
export type Props = CommonProps.CommonProps

--[=[
	@within CardFooter

	@param props CardFooter.Props
	@return Frame
]=]
local function CardFooter(props: Props)
	return create("Frame")({
		Name = props.Name or "CardFooter",
		Size = resolveProp(props.Size) or UDim2.fromScale(1, 0),
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, Constants.Spacing),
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

return CardFooter
